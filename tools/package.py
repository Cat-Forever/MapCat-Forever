"""Package only TOC entries, known documents and SHA-verified textures from this tree."""
import argparse
import hashlib
import re
import zipfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'MapCat'
HAND_ART = {'MapDungeonDrawn', 'MapGapFill', 'MapChart'}
HAND_TABLES = {f'Atlas/Data/Forever/{name}.lua' for name in ('DungeonDrawn', 'GapFills', 'Chart')}
NOTICE = 'Media/NOTICE.md'
SOURCES = 'Media/Textures/Forever/NOTICE.md'


def local_file(name):
    file = ADDON / name
    if not file.resolve().is_relative_to(ADDON) or file.is_symlink():
        raise ValueError(f'External file: {name}')
    return file


def media_files(review):
    manifest = ROOT / 'tools/media.sha256'
    media = {}
    for row in manifest.read_text(encoding='utf-8-sig').splitlines():
        digest, name = row.split('  ', 1)
        path = PurePosixPath(name)
        if not (re.fullmatch('[a-f0-9]{64}', digest) and re.fullmatch(
                r'Media/Textures/(GroupRing\.tga|Forever/(?:[\w-]+/)*[\w-]+\.(?:tga|blp))', name)):
            raise ValueError(f'Unexpected media entry: {name}')
        if path.parent.name in HAND_ART and review:
            continue
        if 'MapZones' in path.parts or name in media:
            raise ValueError(f'Unwanted or duplicate media entry: {name}')
        media[name] = digest
    if len(media) != (1206 if review else 1574):
        raise ValueError('Missing or extra media in manifest')
    return media


def build(review=False):
    toc = local_file('MapCat.toc').read_text(encoding='utf-8-sig')
    version = re.search(r'^## Version: (\d+(?:\.\d+)+(?:-test\d+)?)$', toc, re.M)[1]
    entries = {'MapCat.toc', 'MapCat.tga', 'README.md', 'Atlas/LICENSE.txt', NOTICE, SOURCES}
    lines = []
    for line in toc.splitlines():
        if line.strip() and not line.lstrip().startswith('#'):
            name = line.split()[0].replace('\\', '/')
            if not re.fullmatch(r'(?:[\w-]+/)*[\w-]+\.lua', name) or PurePosixPath(name).name.lower() == 'flightseed.lua':
                raise ValueError(f'Unexpected TOC entry: {name}')
            if review and name in HAND_TABLES:
                continue  # All three layers already handle absent data natively.
            entries.add(name)
        lines.append(line)
    toc = '\n'.join(lines) + '\n'
    media = media_files(review)
    entries.update(media)
    suffix = '-review' if review else ''
    output = ROOT / 'dist' / f'MapCat-{version}-Forever{suffix}.zip'
    output.parent.mkdir(exist_ok=True)
    temp = output.with_suffix('.tmp')
    with zipfile.ZipFile(temp, 'w') as archive:
        for name in sorted(entries):
            data = toc.encode() if name == 'MapCat.toc' else local_file(name).read_bytes()
            if review and name == NOTICE:
                data += ('\nReview build: no hand-drawn dungeon floors, ocean chart or terrain fills.\n'
                         '候选版：不含手绘副本楼层、外围海图或区域补图。\n').encode()
            if name in media:
                if hashlib.sha256(data).hexdigest() != media[name]:
                    raise ValueError(f'Unexpected media bytes: {name}')
            elif not name.endswith('.tga'):
                data = data.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
                if name.endswith('.lua') and b'addOns\\\\OpenMap\\\\'.lower() in data.lower():
                    raise ValueError(f'External texture path in {name}')
            item = zipfile.ZipInfo(f'MapCat/{name}')
            item.create_system = 3
            item.external_attr = 0o100644 << 16
            archive.writestr(item, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)
    with zipfile.ZipFile(temp) as archive:
        if archive.testzip() or set(archive.namelist()) != {'MapCat/' + n for n in entries}:
            raise ValueError('ZIP validation failed')
    temp.replace(output)
    print(output.name, len(entries), 'files', hashlib.sha256(output.read_bytes()).hexdigest())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--review', action='store_true', help='Omit the hand-drawn layers for comparison.')
    build(review=parser.parse_args().review)
