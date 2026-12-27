"""Build the eastern civic landmarks, sports grounds, market and harbour."""
import argparse
from east29_buildings import bake,ROOT
from east29_structures_specs import LANDMARKS
from east29_structures_public import Market,Court
from east29_structures_port import Crane,Containers,Warehouse
from east29_structures_monuments import Twins,Culture,Arena

def icons():
    yield Twins()
    yield Culture()
    yield Arena()

def public():
    yield Court()
    yield Market()

def port():
    yield Crane()
    yield Containers()
    yield Warehouse()

GROUPS={'icons':icons,'public':public,'port':port}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--group',choices=list(GROUPS),action='append')
    args=parser.parse_args()
    bake(args.godot,args.group,GROUPS,LANDMARKS,ROOT/'scripts'/'east29_structures_mark_data.gd')
