"""Rebuild the independent street detailing pass for existing city lots.

The normal game build already contains these small compressed resources.
For a fresh art bake use Python 3 with Pillow, a Noto Sans SC variable
font and Godot 4. The engine consumes only the native meshes and ink mask.
"""
from tempfile import TemporaryDirectory,gettempdir
from pathlib import Path
from struct import pack
from subprocess import run
import argparse
from east29_structures_patina_print import Letterpress
from east29_structures_patina_retail import ShopTrim
from east29_structures_patina_homes import HomeTrim
from east29_structures_patina_civic import CivicTrim

ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'assets'/'east29_buildings'

def build(press):
    for kind in ['mart','noodle','arcade','garage','shop','clinic']:
        yield ShopTrim(kind,0,press)
    for kind in ['slab','highrise']:
        for i in range(4):yield HomeTrim(kind,i,press)
    for kind in ['office','school','estate_gate','garage_ramp']:
        yield CivicTrim(kind,0,press)

def export(path,atlas,press):
    total=0
    count=0
    with path.open('wb')as fp:
        fp.write(pack('<I',0))
        for part in build(press):
            label='patina_'+part.key
            tris=part.verify()
            assert part.dump(fp,label,False)==tris
            print(part.key,tris,flush=True)
            total+=tris
            count+=1
        fp.seek(0)
        fp.write(pack('<I',count))
    press.write(atlas)
    print('STREET_DETAIL',count,'meshes',total,'triangles')

def bake(godot,font=None,verify=False,destination=DEST):
    press=Letterpress(font)
    with TemporaryDirectory(prefix='street_detail_')as tmp:
        staging=Path(tmp)
        models=staging/'street.bin'
        ink=staging/'ink.bin'
        export(models,ink,press)
        if verify:return
        destination.mkdir(exist_ok=True,parents=True)
        def convert(script,src,dst):
            log=Path(gettempdir())/('facades30_'+script+'.log')
            run([str(godot),'--headless','--log-file',str(log),'--path',str(ROOT/'tools'),
                 '--script',str(ROOT/'tools'/(script+'.gd')),'--',str(src),str(dst)],check=True)
        convert('houses29_bake',models,destination)
        convert('east29_structures_patina_bake',ink,destination/'patina_ink.res')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--font',type=Path)
    parser.add_argument('--verify',action='store_true')
    parser.add_argument('--out',type=Path,default=DEST)
    options=parser.parse_args()
    bake(options.godot,options.font,options.verify,options.out)
