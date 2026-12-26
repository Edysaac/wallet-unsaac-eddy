"""Resume LCOV sin dependencias externas ni exclusiones de archivos."""
from collections import defaultdict
from pathlib import Path
import sys


def main():
    root = Path(__file__).resolve().parents[1]
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else root / 'coverage/lcov.info'
    if not source.is_file():
        raise SystemExit('Primero ejecuta flutter test --coverage.')
    files = defaultdict(dict)
    current = None
    for line in source.read_text(encoding='utf-8').splitlines():
        if line.startswith('SF:'):
            current = line[3:].replace('\\', '/')
            candidate = Path(current)
            if candidate.is_absolute():
                try:
                    current = candidate.relative_to(root).as_posix()
                except ValueError:
                    pass
        elif line.startswith('DA:') and current is not None:
            number, hits, *_ = line[3:].split(',')
            # Una línea repetida se cuenta una sola vez y basta una ejecución.
            covered = int(hits) > 0
            files[current][int(number)] = files[current].get(int(number), False) or covered
        elif line == 'end_of_record':
            current = None
    if not files:
        raise SystemExit('El LCOV no contiene líneas DA para resumir.')

    def stats(entries):
        total = sum(len(lines) for lines in entries)
        hits = sum(sum(lines.values()) for lines in entries)
        return f'{hits}/{total} líneas ({hits / total * 100:.2f} %)' if total else 'Sin líneas registradas'

    print('Cobertura de líneas: ' + stats(files.values()))
    print(f'Archivos registrados: {len(files)}; sin exclusiones manuales')
    groups = defaultdict(list)
    for name, lines in files.items():
        group = next((part for part in ('domain', 'data', 'presentation') if f'/{part}/' in name), 'core / raíz')
        groups[group].append(lines)
    for name, entries in sorted(groups.items()):
        print(f'  {name}: {stats(entries)}')
    print('\nArchivos registrados con menor cobertura:')
    for name, lines in sorted(files.items(), key=lambda entry: sum(entry[1].values()) / max(1, len(entry[1])))[:12]:
        print(f'  {name}: {stats([lines])}')
    absent = sorted(p.relative_to(root).as_posix() for p in (root / 'lib').rglob('*.dart') if p.relative_to(root).as_posix() not in files)
    print(f'\nArchivos Dart de lib ausentes del LCOV: {len(absent)}')
    for name in absent:
        print('  ' + name)
    print('Ausente no significa cubierto: estas líneas no forman parte del denominador registrado.')


if __name__ == '__main__':
    main()
