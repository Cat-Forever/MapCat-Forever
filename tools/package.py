"""Build an installable, deterministic MapCat archive from the repository only."""
import hashlib
import re
import zipfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'MapCat'


def build():
    toc = (ADDON / 'MapCat.toc').read_text(encoding='utf-8-sig')
    version = re.search(r'^## Version: (\d+(?:\.\d+)+)$', toc, re.M)[1]
    entries = {'MapCat.toc', 'MapCat.tga', 'README.md', 'Atlas/LICENSE.txt'}
    for line in toc.splitlines():
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        name = line.split()[0].replace('\\', '/')
        path = PurePosixPath(name)
        if not re.fullmatch(r'[\w/-]+\.lua', name) or path.is_absolute() or path.name.lower() == 'flightseed.lua':
            raise ValueError(f'Unexpected TOC entry: {name}')
        entries.add(name)
    payload = {}
    for name in sorted(entries):
        path = ADDON / name
        if not path.resolve().is_relative_to(ADDON) or path.is_symlink():
            raise ValueError(f'External file: {name}')
        raw = path.read_bytes()
        if path.suffix != '.tga':
            raw = raw.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
        payload[f'MapCat/{name}'] = raw
    output = ROOT / 'dist' / f'MapCat-{version}-Forever.zip'
    output.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(output, 'w') as archive:
        for name, data in payload.items():
            info = zipfile.ZipInfo(name)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(output) as archive:
        if archive.testzip() or set(archive.namelist()) != set(payload):
            raise ValueError('ZIP validation failed')
    print(output.name, len(payload), 'files', hashlib.sha256(output.read_bytes()).hexdigest())


if __name__ == '__main__':
    build()
