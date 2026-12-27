"""Prueba de preflight: cifra/descifra un fixture, sin claves de firma ni red."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile

sys.dont_write_bytecode = True
import ci_android_release as ci


def main():
    gpg = shutil.which('gpg')
    if not gpg:
        raise ci.CiError('El runner no dispone de GnuPG.')
    # Frase pública para datos ficticios: no es una credencial de producción.
    phrase = 'Public fixture only - no production credentials'
    previous = os.environ.get('RELEASE_ARTIFACT_PASSPHRASE')
    try:
        os.environ['RELEASE_ARTIFACT_PASSPHRASE'] = phrase
        with tempfile.TemporaryDirectory(prefix='wallet-artifact-check-') as folder, \
                tempfile.TemporaryDirectory(prefix='wallet-check-gpg-',
                                            dir=Path.home() if os.name == 'nt' else None) as home:
            root = Path(folder)
            aab = root / 'fixture.aab'; aab.write_bytes(b'Fixture only: not an installable app')
            syms = []
            for arch in ['arm', 'arm64', 'x64']:
                path = root / ('app.android-' + arch + '.symbols')
                path.write_bytes(('Fixture symbol ' + arch).encode('ascii')); syms.append(path)
            ci.bundle = lambda _: aab
            ci.symbols = lambda _: syms
            ci.package(root)
            encrypted = root / 'build/ci-artifacts/wallet-release.tar.gz.gpg'
            assert encrypted.is_file()
            output = root / 'verified.tar.gz'
            env = os.environ.copy(); env['GNUPGHOME'] = ci.gpg_path(home, gpg)
            try:
                p = subprocess.run([
                    gpg, '--no-options', '--batch', '--no-tty', '--pinentry-mode', 'loopback',
                    '--no-symkey-cache', '--passphrase-fd', '0', '--output', ci.gpg_path(output, gpg),
                    '--decrypt', ci.gpg_path(encrypted, gpg),
                ], input=(phrase + '\n').encode('utf-8'), capture_output=True, env=env)
                if p.returncode:
                    raise ci.CiError('El fixture cifrado no se pudo descifrar/verificar.')
            finally:
                gpgconf = shutil.which('gpgconf')
                if gpgconf:
                    subprocess.run([gpgconf, '--homedir', ci.gpg_path(home, gpg), '--kill', 'gpg-agent'],
                                   capture_output=True, env=env)
            with tarfile.open(output) as archive:
                names = set(archive.getnames())
                expected = {'app-release.aab', 'build-info.json', *['symbols/' + p.name for p in syms]}
                assert names == expected
                info = json.load(archive.extractfile('build-info.json'))
                for name in names - {'build-info.json'}:
                    assert hashlib.sha256(archive.extractfile(name).read()).hexdigest() == info['sha256'][name]
        print('PREFLIGHT_ARTEFACTOS_OK: fixture cifrado, descifrado y hashes verificados; sin credenciales reales.')
    finally:
        if previous is None:
            os.environ.pop('RELEASE_ARTIFACT_PASSPHRASE', None)
        else:
            os.environ['RELEASE_ARTIFACT_PASSPHRASE'] = previous


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        print('ERROR PREFLIGHT:', str(error) if isinstance(error, ci.CiError)
              else type(error).__name__, file=sys.stderr)
        sys.exit(1)
