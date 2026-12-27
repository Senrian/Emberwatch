"""Bake shared native meshes and per-plot coordinates for the Alpine towns."""
import argparse
import east29_buildings as exporter
from east30_alpine_kit_base import LOTS_ALPINE,INTERIOR
from east30_alpine_kit_houses import Chalet,Hut
from east30_alpine_kit_lodge import Cheese,Inn
from east30_alpine_kit_church import Church
from east30_alpine_kit_rural import Barn,Pergola

DESIGNS={
    'chalet':(Chalet,3),
    'hut':(Hut,2),
    'cheese':(Cheese,2),
    'inn':(Inn,2),
    'church':(Church,2),
    'barn':(Barn,2),
    'pergola':(Pergola,2),
}
GROUPS={name:(lambda c=cls,n=count:(c(i)for i in range(n)))for name,(cls,count)in DESIGNS.items()}

def bake(godot,groups=None):
    exporter.DST=exporter.ROOT/'assets'/'east30_alpine_kit'
    dest=exporter.ROOT/'scripts'/'east30_alpine_kit_data.gd'
    exporter.bake(godot,groups,groups=GROUPS,sites=LOTS_ALPINE,destination=dest)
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
