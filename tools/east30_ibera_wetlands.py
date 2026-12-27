"""Tidal shingle, sand grass, lagoon reeds and river iris colonies.
Keep the cave walk, landing strips, ferry approaches and river view clear.
"""
import math
import numpy as np
from scipy.spatial import cKDTree
from east30_ibera_greens import (W,N,NX,NZ,SEA,PADS,AIR,DEST,BRIDGES,ground,
    terrain,sample,flood,track,box,sheltered,paths)
from east30_marches_cache import wetlands

rng=np.random.default_rng(89013736)
SHELF,ROCK,IRIS,SEDGE,CANE,GRASS=range(6)

def edges():
    water=np.maximum(flood,SEA)
    depth=water-terrain
    dz,dx=np.gradient(depth,4.)
    a=depth>.0
    pieces=[]
    for axis in range(2):
        rim=a!=np.roll(a,-1,axis=axis)
        rim[-1,:]=False
        rim[:,-1]=False
        z,x=np.nonzero(rim)
        u=depth[z,x]
        v=depth[z+(axis==0),x+(axis==1)]
        t=u/(u-v)
        x=W+(x+t*(axis==1))*4.
        z=N+(z+t*(axis==0))*4.
        high=sample(water,x,z)
        slope_x=-sample(dx,x,z)
        slope_z=-sample(dz,x,z)
        theta=np.arctan2(slope_x,slope_z)
        grade=np.hypot(slope_x,slope_z)
        flow=np.hypot(sample(water,x+1.,z)-sample(water,x-1.,z),
                      sample(water,x,z+1.)-sample(water,x,z-1.))*.5
        pieces.append(np.column_stack([x,z,high,theta,grade,flow]))
    edges=np.concatenate(pieces)
    separation=cKDTree(edges[:,:2]).query_pairs(1.48,output_type='ndarray')
    keep=np.ones(len(edges),dtype=bool)
    keep[separation[:,1]]=False
    return edges[keep]

def plant():
    items=[]
    for x,z,high,theta,slope,speed in edges():
        if slope>1.427:continue
        river=high>SEA+.1
        flow=min(1.,speed*6.)
        bay=math.cos(.047*x-.023*z)+.86*math.sin(.059*x+.056*z)+.25*math.cos(.37*x)
        patch=math.sin(.17*z+.27*x)+math.sin(.399*z+.037*x)+.91*bay
        rocky=patch<.14 or slope>.471
        if river and slope<.413 and patch>-.63:
            items.append((SHELF,x,z,theta,rng.uniform(2.19,4.36),.941,rng.uniform(.739,1.11),.53))
        if river:
            count=rng.integers(3,8) if patch>-.46 else rng.integers(1,4)
        else:
            if bay<-.89 or patch>1.27 and slope<.31:continue
            count=rng.integers(1,4) if rocky else rng.integers(2,5)
        for j in range(count):
            along=rng.uniform(-1.827,1.88)
            side=rng.uniform(-1.536,2.03)
            tone=rng.random()
            chance=rng.random()
            if rocky or chance<(.24+.39*flow if river else .51):
                kind=ROCK
                scale=rng.uniform(.417,1.917)
                height=scale*rng.uniform(.39,.733)
                depth=scale*rng.uniform(.63,1.14)
                if not river:
                    height=min(height,.827)
                    side=max(side,-.36)
            elif river and chance>.71:
                kind=IRIS if patch>.87 and x>-2680. else CANE
                side*=.61
                scale=rng.uniform(.617,1.241)
                height=scale*rng.uniform(.679,1.257)
                depth=scale
            elif side>1.34 or not river:
                kind=GRASS
                side=abs(side)+(.86 if not river else .39)
                scale=rng.uniform(.717,1.31)
                height=scale*rng.uniform(.621,.971)
                depth=scale
            else:
                kind=SEDGE
                side=.674*side+.319
                scale=rng.uniform(.697,1.524)
                height=scale*rng.uniform(.777,1.183)
                depth=scale
            a=x+along*math.cos(theta)+side*math.sin(theta)
            b=z-along*math.sin(theta)+side*math.cos(theta)
            items.append((kind,a,b,rng.uniform(-math.pi,math.pi),scale,height,depth,tone))
    kind,x,z,spin,sw,sy,sd,tone=np.asarray(items).T
    water=sample(np.maximum(flood,SEA),x,z)
    h=ground(x,z)
    shore=water<SEA+.17
    gap=h-water
    keep=(sample(track,x,z)>12.)&(gap<1.483)&(gap>-.29)
    keep&=(kind==ROCK)|(gap>-.071)
    keep&=(~shore)|(gap>-.146)
    keep&=(x< -5.)&(z>N+5.)&(z<N+3068.)
    for p in PADS+AIR+sheltered:keep&=box(x,z,p)>5.1
    for a,b,u,v,*rest in BRIDGES:
        t=np.clip(((x-a)*(u-a)+(z-b)*(v-b))/((u-a)**2+(v-b)**2),0.,1.)
        keep&=np.hypot(x-a-(u-a)*t,z-b-(v-b)*t)>12.
    keep&=paths.query(np.c_[x,z],distance_upper_bound=6.)[0]>2.7
    y=np.where(kind==SHELF,water-.07,h-.027)
    y=np.where(kind==ROCK,y-sy*.078,y)
    tone2=.539+.195*np.sin(x*.156+z*.037)+.24*rng.random(len(x))
    # Plant placement uses the coast envelope. The wet mark follows the
    # actual river sampler, which clamps *after* interpolating a mouth.
    level=np.maximum(sample(flood,x,z),SEA)
    wet=np.where((kind==ROCK)|(kind==SHELF),level-y,.133)
    return [value[keep] for value in (kind,x,y,z,spin,sw,sy,sd,tone,tone2,wet)]

if __name__=='__main__':
    wetlands(DEST,144,6,*plant())
