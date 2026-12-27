"""Rebake the North Bank city additions, not required for playing the game.

python tools/city29.py --godot /path/to/godot
Use --group plaza, for example, to rebuild only a subset. No downloads or
Python packages are needed. The Godot script packs the generated normals,
vertex tints, UVs, winding and tangents into compressed native ArrayMesh files.
"""
import argparse
import json
from pathlib import Path
from struct import pack
from subprocess import run,PIPE
from tempfile import NamedTemporaryFile,gettempdir
from city29_plaza import Counter,Canteen
from city29_security import Shutter,Portal,Gatehouse
from city29_walls import Watch,Rampart,Breakwater
from city29_command import HQ,Sweep
from city29_street import Apartments

ROOT=Path(__file__).resolve().parents[1]
DST=ROOT/'assets/city29'

def layout(godot):
    proc=run([str(godot),'--headless','--log-file',str(Path(gettempdir())/'facades29_layout.log'),
              '--path',str(ROOT),'--script','res://tools/city29_layout.gd','--quit-after','100'],
             stdout=PIPE,encoding='utf-8',check=True)
    blocks=[json.loads(line[13:]) for line in proc.stdout.splitlines() if line.startswith('CITY29_BLOCK ')]
    assert len(blocks)==12 and all(len(b['labels'])==2 for b in blocks)
    return blocks

def plaza():
    for index in range(4):yield Counter(index)
    yield Canteen()

def security():
    yield Shutter(True)
    yield Shutter(False)
    yield Portal()
    yield Gatehouse()

def walls():
    yield Watch()
    yield Rampart()
    yield Breakwater()

def command():
    yield HQ()
    yield Sweep()

def apartments(buildings):
    for b in buildings:yield Apartments(b)

GROUPS={'plaza':plaza,'security':security,'walls':walls,'command':command,'apartments':apartments}

def bake(godot,subset=None):
    DST.mkdir(exist_ok=True)
    script=ROOT/'tools'/'houses29_bake.gd'
    files={}
    blocks=layout(godot) if not subset or 'apartments' in subset else None
    fp=NamedTemporaryFile(mode='wb',suffix='.tmp',delete=False,dir=ROOT/'tools',prefix='city29_')
    try:
        with fp:
            fp.write(pack('<I',0))
            for group,builder in GROUPS.items():
                if subset and group not in subset:continue
                collection=builder(blocks) if group=='apartments' else builder()
                for part in collection:
                    records=part.chunks(fp)
                    for key,tris,surfaces in records:
                        assert key not in files and tris>0 and 0<surfaces<=15
                        files[key]=tris
                    print(group,part.style,[(r[1],r[2]) for r in records],flush=True)
            fp.seek(0)
            fp.write(pack('<I',len(files)))
        run([str(godot),'--headless','--log-file',str(Path(gettempdir())/'facades29_pack.log'),'--path',str(ROOT/'tools'),'--script',str(script),'--',fp.name,str(DST)],check=True)
    finally:
        Path(fp.name).unlink(missing_ok=True)
    print('CITY_BAKE',len(files),'meshes,',sum(files.values()),'triangles')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--group',choices=list(GROUPS),action='append')
    args=parser.parse_args()
    bake(args.godot,args.group)
