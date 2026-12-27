"""Offline build of three market stands and a three-seat bistro table.

Run with Python, Pillow, a local Noto Sans SC variable font, and Godot 4.
The shipped compressed meshes and text coverage have no build dependencies.
"""
from pathlib import Path
from struct import pack
from subprocess import run
from tempfile import TemporaryDirectory,gettempdir
import argparse
from east30_piazza_base import PlateMask
from east30_piazza_fish import Pescheria
from east30_piazza_grapes import Frutta
from east30_piazza_bread import Pane
from east30_piazza_table import Cafe

ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'assets'/'east30_piazza'
MENU=(('fish',Pescheria),('grapes',Frutta),('bread',Pane),('table',Cafe))

def bake(godot,font=None,verify=False,destination=DEST):
    press=PlateMask(font)
    with TemporaryDirectory(prefix='piazza_')as tmp:
        staging=Path(tmp)
        models=staging/'stands.bin'
        ink=staging/'captions.bin'
        with models.open('wb')as fp:
            fp.write(pack('<I',len(MENU)*2))
            for i,(name,cls) in enumerate(MENU):
                part=cls(name,i,press)
                m,n=part.verify()
                assert part.dump(fp,name,False)==m
                assert part.dump(fp,name+'_close',True)==n
                print(name,m,n,'triangles',flush=True)
        press.write(ink)
        if verify:return
        destination.mkdir(exist_ok=True,parents=True)
        def convert(script,src,dst):
            path=ROOT/'tools'
            log=Path(gettempdir())/('facades30_piazza_'+script+'.log')
            run([str(godot),'--headless','--log-file',str(log),'--path',str(path),'--script',
                 str(path/(script+'.gd')),'--',str(src),str(dst)],check=True)
        convert('houses29_bake',models,destination)
        convert('east29_structures_patina_bake',ink,destination/'cards.res')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--font',type=Path)
    parser.add_argument('--verify',action='store_true')
    parser.add_argument('--out',type=Path,default=DEST)
    args=parser.parse_args()
    bake(args.godot,args.font,args.verify,args.out)
