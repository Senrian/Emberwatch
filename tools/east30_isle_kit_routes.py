"""Validate routes and clearances at every shop, fixture and destination."""
from math import cos,sin,pi
from east30_landmarks_routes import walk
from east30_isle_kit import DESIGNS,INTERIOR

def gallery(lot,site):
    # Sweep the destination and an entire circuit of the public gallery.
    cx,_,cz=site['lantern']
    x,y,z=site['deck_spot']
    r=z-cz
    for j in range(72):
        angle=j*pi/36.
        at=(cx+r*sin(angle),y,cz+r*cos(angle))
        x,_,z=at
        floor=False
        for px,py,pz,w,h,d in lot.solids:
            if py+h*.5>y+.045 and py-h*.5<y+1.89:
                assert abs(x-px)>w*.5+.36 or abs(z-pz)>d*.5+.36,('gallery',j,at)
            if y-.106<py+h*.5<y and abs(x-px)<=w*.5 and abs(z-pz)<=d*.5:
                floor=True
        assert floor,('missing deck',at)
    return 1

def test():
    total=0
    for kind,(cls,count) in DESIGNS.items():
        site=INTERIOR[kind]
        spots=[(p[0],p[2])for key,p in site.items()if key.endswith('_spot') and p[1]<1.]
        successes=0
        for i in range(count):
            lot=cls(i)
            if i==0:solids=lot.solids
            assert solids==lot.solids,(kind,i,'new obstruction')
            successes+=walk(lot,spots)
            if kind=='farol':successes+=gallery(lot,site)
        print(kind,count,'plans',successes,'approaches')
        total+=successes
    print('ISLAND_ACCESS',total,'reachable')

if __name__=='__main__':test()
