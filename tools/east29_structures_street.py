"""Build grouped street props. See east29_buildings.py for the packer."""
import argparse
from east29_buildings import bake,ROOT
from east29_structures_specs import STREET
from east29_structures_street_vehicles import Rolling
from east29_structures_street_gather import Gathering
from east29_structures_street_vendor import Vendor,MERCHANDISE
from east29_structures_street_shore import Shore
from east29_structures_street_utility import Utility
from east29_structures_street_misc import Daily

def vehicles():
    for k in ('bike','trike','van'):yield Rolling(k)

def social():
    for k in ('tea','xiangqi','weiqi','dining'):yield Gathering(k)

def retail():
    for k in ('grill','produce','locker','freezer','booth'):yield Vendor(k)
    for i in range(1,len(MERCHANDISE)):yield Vendor('produce',i)

def waterfront():
    for k in ('fish','drying','sorting','beach'):yield Shore(k)

def industry():
    for k in ('tractor','forklift','logger','timber'):yield Utility(k)

def life():
    for k in ('laundry','recycling','bottles','pallet','repair','folding'):yield Daily(k)

GROUPS={'vehicles':vehicles,'social':social,'retail':retail,'waterfront':waterfront,'industry':industry,'life':life}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--group',choices=list(GROUPS),action='append')
    args=parser.parse_args()
    bake(args.godot,args.group,GROUPS,STREET,ROOT/'scripts'/'east29_structures_street_data.gd')
