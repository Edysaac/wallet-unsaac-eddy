"""Credenciales efímeras, firma y artefactos de CI. Nunca imprime secretos.

Solo biblioteca estándar y herramientas instaladas (JDK/GnuPG).
prepare rehúsa sobrescribir archivos; cleanup requiere su marca de propiedad.
"""

import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import ssl
import subprocess
import sys
import tarfile
import tempfile


class CiError(Exception):
    pass


def required(name):
    value = os.environ.get(name, '')
    if not value:
        raise CiError(f'Falta configurar {name}.')
    return value


def java_value(value):
    """Properties.load(InputStream) requiere escapes Unicode/espacios explícitos."""
    result = []
    for char in value:
        if char in '\\ =:#!':
            result.append('\\' + char)
        elif ord(char) < 32 or ord(char) > 126:
            encoded = char.encode('utf-16-be')
            result.extend('\\u' + encoded[i:i + 2].hex() for i in range(0, len(encoded), 2))
        else:
            result.append(char)
    return ''.join(result)


def signing_dir():
    return Path(required('CI_SIGNING_DIR')).resolve()


def generated_paths(root, directory):
    return [root / 'android/key.properties', root / 'android/app/google-services.json',
            directory / 'upload.jks']


def prepare(root):
    directory = signing_dir()
    if directory.exists():
        raise CiError('La carpeta temporal de firma ya existe; no se sobrescribe.')
    paths = generated_paths(root, directory)
    if any(path.exists() or path.is_symlink() for path in paths):
        raise CiError('Existen credenciales locales; prepare solo se ejecuta en un checkout limpio.')
    # Validar todo antes de crear archivos. Los valores nunca se interpolan en shell.
    store = base64.b64decode(required('ANDROID_KEYSTORE_BASE64'), validate=True)
    services = base64.b64decode(required('GOOGLE_SERVICES_JSON_BASE64'), validate=True)
    config = json.loads(services)
    expected = os.environ.get('ANDROID_APPLICATION_ID', 'pe.edu.unsaac.wallet_unsaac')
    clients = config.get('client', [])
    if not any(c.get('client_info', {}).get('android_client_info', {}).get('package_name')
               == expected for c in clients):
        raise CiError('La configuración Firebase no corresponde al applicationId esperado.')
    if not store:
        raise CiError('El almacén decodificado está vacío.')
    properties = {
        'storeFile': paths[2].as_posix(),
        'storePassword': required('ANDROID_STORE_PASSWORD'),
        'keyPassword': required('ANDROID_KEY_PASSWORD'),
        'keyAlias': required('ANDROID_KEY_ALIAS'),
    }
    directory.mkdir(parents=True, mode=0o700)
    # La marca permite limpiar solo archivos propios incluso si prepare falla después.
    (directory / 'owner.json').write_text(json.dumps({'workspace': str(root)}), encoding='utf-8')
    for path, data in zip(paths, [
        ''.join(f'{key}={java_value(value)}\n' for key, value in properties.items()).encode('ascii'),
        services, store,
    ]):
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('xb') as output:
            output.write(data)
        path.chmod(0o600)
    print('Credenciales de CI preparadas; valores omitidos.')


def jdk_tool(name):
    suffix = '.exe' if os.name == 'nt' else ''
    if os.environ.get('JAVA_HOME'):
        path = Path(os.environ['JAVA_HOME']) / 'bin' / (name + suffix)
        if path.is_file():
            return str(path)
    path = shutil.which(name)
    if not path:
        raise CiError(f'No se encontró la herramienta JDK {name}.')
    return path


def bundle(root):
    return root / 'build/app/outputs/bundle/prodRelease/app-prod-release.aab'


def symbols(root):
    found = sorted((root / 'build/symbols/prod').glob('*.symbols'))
    if not found or any(path.stat().st_size == 0 for path in found):
        raise CiError('Faltan los símbolos de la compilación.')
    return found


def verify(root):
    aab = bundle(root)
    if not aab.is_file() or not aab.stat().st_size:
        raise CiError('No se generó el AAB.')
    expected = required('RELEASE_CERT_SHA256').replace(':', '').lower()
    if not re.fullmatch(r'[0-9a-f]{64}', expected):
        raise CiError('La huella release esperada no tiene formato SHA-256.')
    checked = subprocess.run([jdk_tool('jarsigner'), '-J-Duser.language=en', '-verify', str(aab)],
                             capture_output=True)
    if checked.returncode or b'jar verified.' not in checked.stdout.lower():
        raise CiError('La verificación de integridad/firma del AAB falló.')
    cert = subprocess.run([jdk_tool('keytool'), '-printcert', '-rfc', '-jarfile', str(aab)],
                          capture_output=True)
    matches = re.findall(rb'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----',
                         cert.stdout, re.S)
    if cert.returncode or len(matches) != 1:
        raise CiError('No se pudo identificar un único certificado firmante.')
    fingerprint = hashlib.sha256(ssl.PEM_cert_to_DER_cert(matches[0].decode('ascii'))).hexdigest()
    if fingerprint != expected:
        raise CiError('El AAB no tiene el certificado release esperado; no se publicarán artefactos.')
    found = symbols(root)
    print(f'AAB firmado verificado; certificado SHA-256: {fingerprint}.')
    print(f'Símbolos presentes: {len(found)}. No es una validación funcional ni de Play.')


def gpg_path(path, executable):
    # GnuPG de Git para Windows es MSYS y no admite rutas C:\\... como absolutas.
    path = Path(path).resolve()
    if os.name == 'nt' and Path(executable).parent.parent.name.lower() == 'usr':
        return '/' + path.drive[0].lower() + path.as_posix()[2:]
    return str(path)


def package(root):
    passphrase = required('RELEASE_ARTIFACT_PASSPHRASE')
    if '\n' in passphrase or '\r' in passphrase or len(passphrase) < 20:
        raise CiError('Usa una frase de cifrado de al menos 20 caracteres, sin saltos de línea.')
    gpg = shutil.which('gpg')
    if not gpg:
        raise CiError('No está instalado GnuPG.')
    files = [bundle(root), *symbols(root)]
    if any(not path.is_file() for path in files):
        raise CiError('Faltan archivos para empaquetar.')
    destination = root / 'build/ci-artifacts/wallet-release.tar.gz.gpg'
    if destination.exists():
        raise CiError('Ya existe un artefacto cifrado; no se sobrescribe.')
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='wallet-ci-package-') as temp, \
            tempfile.TemporaryDirectory(prefix='wallet-ci-gpg-',
                                        dir=Path.home() if os.name == 'nt' else None) as home:
        archive = Path(temp) / 'wallet-release.tar.gz'
        manifest = Path(temp) / 'build-info.json'
        manifest.write_text(json.dumps({
            'commit': os.environ.get('GITHUB_SHA', 'local-validation'),
            'run': os.environ.get('GITHUB_RUN_ID', 'local'),
            'sha256': {
                ('app-release.aab' if index == 0 else 'symbols/' + path.name):
                    hashlib.sha256(path.read_bytes()).hexdigest()
                for index, path in enumerate(files)
            },
        }, indent=2), encoding='utf-8')
        with tarfile.open(archive, 'w:gz') as output:
            output.add(files[0], arcname='app-release.aab')
            for path in files[1:]:
                output.add(path, arcname='symbols/' + path.name)
            output.add(manifest, arcname='build-info.json')
        gpg_env = os.environ.copy()
        # No depender de agentes, opciones ni llaveros preexistentes del runner.
        gpg_env['GNUPGHOME'] = gpg_path(home, gpg)
        try:
            encrypted = subprocess.run([
                gpg, '--no-options', '--batch', '--no-tty', '--pinentry-mode', 'loopback',
                '--no-symkey-cache', '--passphrase-fd', '0', '--symmetric', '--cipher-algo', 'AES256',
                '--output', gpg_path(destination, gpg), gpg_path(archive, gpg),
            ], input=(passphrase + '\n').encode('utf-8'), capture_output=True, env=gpg_env)
            if encrypted.returncode:
                destination.unlink(missing_ok=True)
                lines = encrypted.stderr.decode('utf-8', errors='replace').replace(passphrase, '[OMITIDO]').splitlines()
                diagnostic = ' | '.join(line for line in lines
                                        if not re.search(r'passphrase|password', line, re.I))[:900]
                raise CiError(f'GnuPG falló (código {encrypted.returncode}); no se sube texto claro. {diagnostic}')
        finally:
            gpgconf = shutil.which('gpgconf')
            if gpgconf:
                subprocess.run([gpgconf, '--homedir', gpg_path(home, gpg), '--kill', 'gpg-agent'],
                               capture_output=True, env=gpg_env)
    print('Artefacto cifrado preparado; AAB, símbolos y trazabilidad incluidos.')


def cleanup(root):
    directory = signing_dir()
    marker = directory / 'owner.json'
    if not marker.is_file():
        print('Sin credenciales propias que limpiar.')
        return
    if json.loads(marker.read_text(encoding='utf-8')).get('workspace') != str(root):
        raise CiError('La marca pertenece a otro workspace; limpieza rechazada.')
    for path in generated_paths(root, directory):
        path.unlink(missing_ok=True)
    marker.unlink()
    directory.rmdir()
    print('Credenciales temporales eliminadas.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('operation', choices=['prepare', 'verify', 'package', 'cleanup'])
    parser.add_argument('--workspace', type=Path, default=Path.cwd())
    args = parser.parse_args()
    try:
        globals()[args.operation](args.workspace.resolve())
    except CiError as error:
        print(f'ERROR CI: {error}', file=sys.stderr)
        return 1
    except Exception as error:
        # No volcar JSON, errores de decodificación ni valores de credenciales.
        print(f'ERROR CI: operación fallida ({type(error).__name__}); valores omitidos.', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
