"""Escaneo conservador y redactado: Git completo y árbol no ignorado."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--work-dir', type=Path, default=Path(tempfile.gettempdir()))
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    scanner = root / '.tools/gitleaks/gitleaks.exe'
    if not scanner.is_file():
        found = shutil.which('gitleaks')
        if not found:
            raise SystemExit('Instala Gitleaks o coloca su ejecutable oficial en .tools/gitleaks/.')
        scanner = Path(found)
    # Ninguna variable heredada puede reemplazar silenciosamente las reglas.
    environment = dict(os.environ)
    environment.pop('GITLEAKS_CONFIG', None)
    environment.pop('GITLEAKS_CONFIG_TOML', None)
    version = subprocess.check_output([str(scanner), 'version'], text=True).strip()
    print(f'Gitleaks {version} | resultados sin valores de credenciales', flush=True)
    args.work_dir.mkdir(parents=True, exist_ok=True)
    temp_parent = args.work_dir.resolve()
    with tempfile.TemporaryDirectory(prefix='wallet-secret-scan-', dir=temp_parent) as temp:
        work = Path(temp).resolve()
        if not work.is_relative_to(temp_parent) or work == temp_parent:
            raise RuntimeError('Directorio temporal inesperado')
        snapshot = work / 'tree'
        snapshot.mkdir()
        names = subprocess.check_output(
            ['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'],
            cwd=root,
        ).decode('utf-8').split('\0')
        included = 0
        for name in sorted(set(filter(None, names))):
            source = root / name
            if not source.is_file():
                continue
            if not source.resolve().is_relative_to(root):
                raise RuntimeError('Se encontró un enlace fuera del proyecto; revisar antes de escanear.')
            target = snapshot / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, target)
            included += 1
        # Sin comentarios gitleaks:allow ni fingerprints de exclusión.
        # El cwd temporal evita heredar .gitleaksignore del proyecto.
        total_findings = 0
        for label, command in [
            ('HISTORIAL', ['git', str(root), '--log-opts=--all --full-history --no-textconv -m']),
            ('ARBOL ACTUAL', ['dir', str(snapshot), '--max-archive-depth=2']),
        ]:
            report = work / ('history.json' if label == 'HISTORIAL' else 'tree.json')
            process = subprocess.run([
                str(scanner), *command, '--redact=100', '--no-banner', '--no-color',
                '--ignore-gitleaks-allow', '--gitleaks-ignore-path', str(work / 'no-ignore'),
                '--report-format=json', '--report-path', str(report),
            ], cwd=work, env=environment, text=True, encoding='utf-8', errors='replace',
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            # Un fallo operativo no puede confundirse con detecciones normales.
            if process.returncode not in (0, 1) or ' ERR ' in process.stdout or not report.exists():
                raise RuntimeError(f'{label}: error operativo; no se declara un escaneo completo.')
            findings = json.loads(report.read_text(encoding='utf-8')) or []
            if process.returncode == 1 and not findings:
                raise RuntimeError(f'{label}: código 1 sin hallazgos; revisar ejecución.')
            total_findings += len(findings)
            print(f'\n{label}: {len(findings)} detecciones | código {process.returncode}', flush=True)
            print('Reglas: ' + (str(dict(Counter(f['RuleID'] for f in findings))) if findings else 'sin detecciones'))
            metadata = set()
            for finding in findings:
                filename = finding['File'].replace('\\', '/')
                if label == 'ARBOL ACTUAL':
                    filename = Path(filename).relative_to(snapshot).as_posix()
                metadata.add((finding['RuleID'], filename))
            for rule, filename in sorted(metadata):
                print(f'  {rule}: {filename}')
            # No se imprime Match, Secret, líneas de contenido ni JSON crudo.
        print(f'\nÁrbol: {included} archivos versionados o no ignorados existentes.')
        print('Excluye credenciales locales ignoradas, cachés, dependencias y objetos Git no alcanzables.')
        print('Los reportes temporales se eliminan al terminar; no se generan .log del proyecto.')
        if total_findings:
            print('RESULTADO: HAY AVISOS. Consultar la clasificación en docs/escaneo_secretos.md; no se declara cero secretos.')
            return 1
        print('RESULTADO: SIN DETECCIONES en el alcance y reglas utilizados; no es garantía absoluta.')
        return 0


if __name__ == '__main__':
    raise SystemExit(main())
