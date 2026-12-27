"""Bake the eastern hill-country landmarks into native Godot meshes."""
import argparse
import east29_buildings as exporter
from east30_landmarks_base import SITES
from east30_landmarks_porcelain import Porcelain

from east30_landmarks_observatory import Observatory
from east30_landmarks_kiln import Kiln
from east30_landmarks_onsen import Onsen
GROUPS={
    'porcelain':lambda:[Porcelain()],
    'observatory':lambda:[Observatory()],
    'kiln':lambda:[Kiln()],
    'onsen':lambda:[Onsen()],
}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--group',choices=list(GROUPS),action='append')
    args=parser.parse_args()
    exporter.DST=exporter.ROOT/'assets'/'east30_landmarks'
    output=exporter.ROOT/'scripts'/'east30_landmarks_data.gd'
    exporter.bake(args.godot,args.group,groups=GROUPS,sites=SITES,destination=output)
