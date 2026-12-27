"""Optional CPU-only, geometric readability test (NumPy).

Shoot short rays from the printed part of each sign, label and air grille.
Find buried faces without rendering a full scene or loading game resources.
"""
from os import environ
environ['OPENBLAS_NUM_THREADS']='1'
import numpy as np
from east29_structures_patina import build,Letterpress
from east29_structures_city import Residential,Office
from east29_structures_variants import Apartment,Commercial
from east29_structures_civic import Entrance,Ramp,School
from east29_structures_commerce import Store

def original(part):
    key=part.kind
    if key in ('slab','highrise'):
        return (Apartment if part.variant else Residential)(key,part.variant)
    if key=='office':return Office()
    if key=='school':return School()
    if key=='estate_gate':return Entrance()
    if key=='garage_ramp':return Ramp()
    return Store(key,part.variant)

def prompts(part):
    shapes=part.decals
    codes=np.rint(np.asarray(shapes.tint).reshape(-1,4)[:,3]*32).astype(int)
    pos=np.asarray(shapes.v).reshape(-1,3)
    uv=np.asarray(shapes.uv).reshape(-1,2)
    n=np.asarray(shapes.norm).reshape(-1,3)
    index={(round(u*1536),round(v*1024)):words for words,(u,v,*_) in part.press.plates.items()}
    picks=np.flatnonzero(np.isin(codes,[8,9,10,11,22,24,25,26,27]))
    assert len(picks)%4==0
    for i in picks[::4]:
        code=codes[i]
        label=str(code)
        if code in (8,9,10,22):label=index[round(uv[i,0]*1536),round(uv[i,1]*1024)]
        yield label,pos[i:i+4],n[i]

def triangles(buff):
    return np.asarray(buff.v).reshape(-1,3)[np.asarray(buff.ids)].reshape(-1,3,3)

def signs(part,base):
    mesh=np.concatenate([triangles(view['skin']) for view in base.geometry]+[triangles(part.decals)])
    bounds=(mesh.min(axis=1),mesh.max(axis=1))
    fractions=(.163,.5,.837)
    for label,sign,n in prompts(part):
        lo=sign.min(axis=0)+np.minimum(-.0001,.24*n)
        hi=sign.max(axis=0)+np.maximum(.0001,.24*n)
        pick=(bounds[0]<=hi)&(bounds[1]>=lo)
        ids=np.flatnonzero(pick[:,0]&pick[:,1]&pick[:,2])
        tri=mesh[ids]
        a,b,c=tri[:,0],tri[:,1],tri[:,2]
        u=b-a
        v=c-a
        cross=np.cross(n,v)
        det=(cross*u).sum(axis=1)
        inv=1./np.where(abs(det)>.0000001,det,np.inf)
        p=np.asarray([sign[0]+x*(sign[1]-sign[0])+y*(sign[3]-sign[0])for x in fractions for y in fractions])
        rel=p[:,None]-a
        h=np.cross(rel,u)
        t=(rel*cross).sum(axis=2)*inv
        w=(h*n).sum(axis=2)*inv
        dist=(h*v).sum(axis=2)*inv
        hit=(t>-.00001)&(w>-.00001)&(t+w<=1.00001)&(dist>.00037)&(dist<.24)
        count=int(hit.any(axis=1).sum())
        if count>=3:
            yield label,sign.mean(axis=0),count,dist[hit].max()

if __name__=='__main__':
    from sys import argv
    count=0
    issues=0
    np.set_printoptions(precision=4,suppress=True)
    for part in build(Letterpress()):
        if len(argv)>1 and part.key not in argv[1:]:continue
        count+=len(list(prompts(part)))
        for text,p,n,depth in signs(part,original(part)):
            print(part.key,text,p,n,round(float(depth),4))
            issues+=1
    print('PANELS',count,'rays',9*count,'occluded',issues)
    raise SystemExit(1 if issues else 0)
