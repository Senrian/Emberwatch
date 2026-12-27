"""Bake native coastal meshes and their collision/interaction tables."""
import argparse
import east29_buildings as exporter
from east30_isle_kit_base import ISLES,INTERIOR
from east30_isle_kit_houses import Casa,Azulejo
from east30_isle_kit_farol import Farol
from east30_isle_kit_tasca import Tasca
from east30_isle_kit_moinho import Moinho
from east30_isle_kit_bodega import Bodega
from east30_isle_kit_capela import Capela

DESIGNS={
    'capela':(Capela,2),
    'bodega':(Bodega,2),
    'moinho':(Moinho,2),
    'tasca':(Tasca,2),
    'farol':(Farol,2),
    'casa':(Casa,3),
    'azulejo':(Azulejo,4),
}
GROUPS={name:(lambda c=cls,n=count:(c(i)for i in range(n)))for name,(cls,count)in DESIGNS.items()}

def bake(godot,groups=None):
    exporter.DST=exporter.ROOT/'assets'/'east30_isle_kit'
    dest=exporter.ROOT/'scripts'/'east30_isle_kit_data.gd'
    exporter.bake(godot,groups,groups=GROUPS,sites=ISLES,destination=dest)
    rows=['const DESIGNS={']
    for name,(_,n)in DESIGNS.items():rows.append(f'\t"{name}":{n},')
    rows+=['}','const INTERIOR={']
    for name,fixtures in INTERIOR.items():
        entries=','.join(f'"{key}":{exporter.vector(value)}' for key,value in fixtures.items())
        rows.append(f'\t"{name}":'+'{'+entries+'},')
    rows+=['}','']
    with dest.open('a',encoding='utf-8',newline='\n')as fp:fp.write('\n'.join(rows))

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--group',choices=list(GROUPS),action='append')
    args=parser.parse_args()
    bake(args.godot,args.group)
