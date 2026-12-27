"""CPU-only sightline, reach and headroom checks against generated geometry.

Run with Python 3, NumPy and Pillow. Uses the same local frames as the game.
"""
from os import environ
environ['OPENBLAS_NUM_THREADS']='1'
import numpy as np
from east30_landmarks import GROUPS
import east30_alpine_kit as alpine
import east30_isle_kit as coast
from east29_structures_specs import HOME
from east29_structures_rural import House
from east29_structures_commerce import Store,FRONT
from east29_structures_patina_retail import ShopTrim
from east29_structures_patina_print import Letterpress
from east30_piazza import MENU,PlateMask

def triangles(buff):
    return np.asarray(buff.v).reshape(-1,3)[np.asarray(buff.ids)].reshape(-1,3,3)

def disjoint(tri,axis,half):
    """Separating axis test from each triangle's frame to a standing AABB."""
    radius=np.abs(axis*half).sum(axis=1)
    projection=(tri*axis[:,None,:]).sum(axis=2)
    return (projection.min(axis=1)>radius)|(projection.max(axis=1)<-radius)

class Inspection:
    def __init__(self,lot,extra=None):
        shapes=[triangles(piece)for detail in lot.geometry for piece in detail.values()]
        if extra is not None:shapes.append(triangles(extra))
        if lot.kind=='piazza':
            shapes=[triangles(buf)for view in (lot.base,lot.near)for buf in view.values()]
        self.mesh=np.concatenate(shapes)
        self.lo=self.mesh.min(axis=1)
        self.hi=self.mesh.max(axis=1)
        self.errors=0
        self.count=0
        self.label=f"{lot.kind} {lot.variant}"

    def inside(self,a,b):
        low=np.minimum(a,b)
        high=np.maximum(a,b)
        fit=(self.lo<high)&(self.hi>low)
        return self.mesh[fit[:,0]&fit[:,1]&fit[:,2]]

    def check(self,a,b,what):
        self.count+=1
        tri=self.inside(a,b)
        if not tri.size:return
        middle=(np.asarray(a)+b)*.5
        half=(np.asarray(b)-a)*.5
        q=tri-middle
        edge=np.roll(q,-1,axis=1)-q
        miss=disjoint(q,np.cross(edge[:,0],edge[:,1]),half)
        for v in np.eye(3):
            for j in range(3):
                if np.all(miss):return
                miss|=disjoint(q,np.cross(edge[:,j],v),half)
        if np.all(miss):return
        trapped=tri[~miss]
        self.errors+=1
        print('BLOCKED',self.label,what,len(trapped),trapped.min(axis=(0,1)),
              trapped.max(axis=(0,1)),flush=True)

    def clearance(self,p,desc='origin'):
        x,y,z=p
        self.check((x-.34,y+.071,z-.34),(x+.34,y+1.842,z+.34),desc)

    def placard(self,anchor,width,h):
        x,y,z=anchor
        hidden=0
        total=0
        for u in [-.488,-.21,.0,.21,.488]:
            for v in [-.29,.0,.29]:
                total+=1
                eye=np.asarray([x,1.689,z+5.451])
                label=np.asarray([x+width*u,y+v*h,z])
                tri=self.inside(np.minimum(eye,label)-.001,np.maximum(eye,label)+.001)
                if not tri.size:continue
                a,b,c=tri[:,0],tri[:,1],tri[:,2]
                d=eye-label
                cross=np.cross(d,c-a)
                det=(cross*(b-a)).sum(axis=1)
                inv=1./np.where(abs(det)>.0000001,det,np.inf)
                rel=label-a
                q=np.cross(rel,b-a)
                w=(rel*cross).sum(axis=1)*inv
                v2=(q*d).sum(axis=1)*inv
                t=(q*(c-a)).sum(axis=1)*inv
                hit=(w>-.0001)&(v2>-.0001)&(v2+w<=1.0001)&(t>.001)&(t<.999)
                hidden+=int(hit.any())
        self.count+=total
        if hidden:
            self.errors+=1
            print('SIGN',self.label,hidden,'of',total,anchor,flush=True)

def verify(lot,spots,extra=None):
    scan=Inspection(lot,extra)
    spec=lot.spec
    for key,p in [('visitor',spec.visitor),('keeper',spec.npc)]:
        if any(p):scan.clearance(p,key)
    for key,p in spots.items():
        if key.endswith('_spot'):scan.clearance(p,key)
    z=spec.sign[2]
    if lot.kind=='home':z=HOME['door'][2]
    if z>0.:
        scan.check((-.34,.182,z-.656),(.34,1.938,lot.d*.5+.8),'front passage')
    if spec.sign_w>0:
        span=min(spec.sign_w,{'church':3.392,'arcade':4.173}.get(lot.kind,spec.sign_w))
        scan.placard(spec.sign,span,spec.letter_h)
    return scan.count,scan.errors

def suite(tag):
    if tag=='stands':
        mask=PlateMask()
        for j,(key,cls)in enumerate(MENU[:3]):
            stand=cls(key,j,mask)
            scan=Inspection(stand)
            for name,p in [('buyer',stand.spec.visitor),('seller',stand.spec.npc)]:
                scan.clearance(p,name)
            scan.check((-.38,.087,-1.61),(.38,1.912,-.291),'rear access')
            scan.check((-.38,.087,1.257),(.38,1.912,2.057),'front access')
            scan.placard((.121,.616,1.108),1.126,.234)
            yield scan.count,scan.errors
    elif tag=='city':
        labels=Letterpress()
        for i in range(3):yield verify(House('home',i),HOME)
        for kind in FRONT:
            for index in range(3 if kind=='arcade'else 1):
                extra=ShopTrim(kind,0,labels)
                yield verify(Store(kind,index),{},extra.decals)
    elif tag=='hills':
        for group in GROUPS.values():
            for lot in group():yield verify(lot,{})
    else:
        kit=alpine if tag=='alpine'else coast
        for kind,(cls,n)in kit.DESIGNS.items():
            for i in range(n):
                yield verify(cls(i),kit.INTERIOR.get(kind,{}))

if __name__=='__main__':
    from sys import argv
    np.set_printoptions(precision=4,suppress=True)
    tally=0
    for group in (argv[1:]or ['stands','city','hills','alpine','isles']):
        items=list(suite(group))
        errors=sum(j for i,j in items)
        print('HEADROOM',group,len(items),'plots',sum(i for i,j in items),'checks',errors,
              'obstructions',flush=True)
        tally+=errors
    raise SystemExit(1 if tally else 0)
