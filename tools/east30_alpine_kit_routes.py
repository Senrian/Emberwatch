"""Verify independent bed, fire, seating and trading positions."""
from east30_landmarks_routes import walk
from east30_alpine_kit import DESIGNS,INTERIOR

def test():
    passed=0
    for kind,(cls,count)in DESIGNS.items():
        sites=INTERIOR.get(kind,{})
        spots=[(p[0],p[2])for key,p in sites.items()if key.endswith('_spot')]
        base=cls()
        expected=base.solids
        total=walk(base,spots)
        for variant in range(1,count):
            lot=cls(variant)
            assert lot.solids==expected,(kind,variant,'physical layout')
            total+=walk(lot,spots)
        print(kind,count,'plans',total,'approaches')
        passed+=total
    print('ALPINE_ACCESS',passed,'reachable')
if __name__=='__main__':test()
