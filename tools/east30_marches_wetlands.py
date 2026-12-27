"""Narrow riparian planting bands for the two Alpine rivers and lakes.

Root heights follow the measured depth at the displaced position. Each
144 m shoreline tile is compressed independently, sorted by plant mesh.
"""
from collections import defaultdict,Counter
import math
import struct
import zlib
import numpy as np
from east30_marches_greens import terrain,flood,track,info,ground,sample,box,W,N,DEST

rng=np.random.default_rng(525119)
CELL=144
ROWS=6
SHELF,ROCK,IRIS,SEDGE,CANE,HERB=range(ROWS)

def crossings():
    depth=flood-terrain
    water=depth>0
    dz,dx=np.gradient(depth,4.)
    rivers=[]
    for dim in range(2):
        flip=(water!=np.roll(water,-1,axis=dim))
        flip&=(flood>0.)&(np.roll(flood,-1,axis=dim)>0.)
        flip[-1,:]=False
        flip[:,-1]=False
        j,i=np.nonzero(flip)
        a=depth[j,i]
        b=depth[j+(dim==0),i+(dim==1)]
        u=a/(a-b)
        x=W+4.*(i+u*(dim==1))
        z=N+4.*(j+u*(dim==0))
        # Local Z lies on the dry side. Local X runs along the shore.
        angle=np.arctan2(-sample(dx,x,z),-sample(dz,x,z))
        h=sample(flood,x,z)
        slope=np.hypot(sample(dx,x,z),sample(dz,x,z))
        rapid=np.hypot(sample(flood,x+2.,z)-sample(flood,x-2.,z),
                       sample(flood,x,z+2.)-sample(flood,x,z-2.))*.25
        rivers.append(np.column_stack([x,z,h,angle,slope,rapid]))
    coords=np.concatenate(rivers)
    x,z,h,angle,slope,rapid=coords.T
    # Remove paired crossings very close to a shared corner.
    order=np.lexsort((x,z))
    keep=np.ones(len(x),dtype=bool)
    points=defaultdict(list)
    for i in order:
        a,b=x[i],z[i]
        u,v=int(a//2),int(b//2)
        for j in range(v-1,v+2):
            for k in range(u-1,u+2):
                for p,q in points.get((k,j),[]):
                    if (p-a)**2+(q-b)**2<2.21:keep[i]=False
        if keep[i]:points[(u,v)].append((a,b))
    return coords[keep]

def planting():
    coords=crossings()
    result=[]
    for x,z,y,theta,slope,rapid in coords:
        if slope>1.19:continue
        rapid=min(1.,rapid*6.7)
        shelter=math.sin(.038*x-.088*z)+.473*math.cos(.091*x+.017*z)+.279*math.sin(.43*x+.167*z)
        meadow=shelter+1.16*(.37-rapid)
        # A riverbank alternates swept gravel, projecting boulders and
        # the softer, more sheltered sedge side of the bend.
        local=math.sin(.61*x+.377*z)+math.cos(.281*x-.944*z)
        sparse=local<-.69
        if not sparse and shelter>-.7 and slope<.349:
            result.append((SHELF,x,z,theta,rng.uniform(2.27,4.41),.913,rng.uniform(.692,.947),.143,.531))
        density=rng.integers(3,8)
        if sparse:density=rng.integers(1,4)
        for j in range(density):
            side=rng.uniform(-1.96,1.96)
            along=rng.uniform(-1.531,1.631)
            tone=rng.random()
            life=rng.random()
            size=rng.uniform(.71,1.263)
            if meadow<-.48 or life<.171+.316*rapid:
                kind=ROCK
                sw=size*rng.uniform(.376,1.913)
                sy=sw*rng.uniform(.443,.741)
                sy=min(1.31,sy)
                sd=sw*rng.uniform(.61,1.078)
            elif meadow>.491 and life>.79:
                kind=IRIS if local>.117 and y>197. else CANE
                side*=.64
                sw=size*.94
                sy=size*rng.uniform(.541,1.07)
                sd=sw
            elif meadow<.418 and side>1.:
                kind=HERB
                sw=size*.931
                sy=size*rng.uniform(.663,1.121)
                sd=sw
            else:
                kind=SEDGE
                sw=size*rng.uniform(.549,1.553)
                sy=size*rng.uniform(.739,1.516)
                sd=sw
                side=side*.73+.419
            a=x+along*math.cos(theta)+side*math.sin(theta)
            b=z-along*math.sin(theta)+side*math.cos(theta)
            result.append((kind,a,b,rng.uniform(-math.pi,math.pi),sw,sy,sd,.0,tone))
    kind,x,z,spin,sw,sy,sd,offset,tone=np.array(result).T
    water=sample(flood,x,z)
    y=ground(x,z)
    above=y-water
    near=(water>3.)&(above>-.314)&(above<.866)&(sample(track,x,z)>12.)
    near&=(kind==ROCK)|(above>-.097)
    near&=~((abs(x-10016.)<12.)&(z< -1814.)&(z> -1984.))
    near&=~((x>9710.)&(x<9748.)&(z>-1964.)&(z<-1840.))
    near&=~((x>9496.)&(x<10304.)&(abs(z+1844.)<26.))
    for pad in info['pads']:near&=box(x,z,pad)>4.
    tall=sy>.89
    sy=np.where((z< -1920.)&(abs(x-10016.)<88.)&tall&(kind!=SHELF),.826,sy)
    y=np.where(kind==SHELF,water-.068,y-.026)
    y=np.where(kind==ROCK,y-sy*.048,y)
    # A negative offset places the high-water mark below dry rocks.
    # Plants use the same channel for stem colour, never for height.
    submersion=np.where((kind==ROCK)|(kind==SHELF),water-y,.151)
    tone2=.317+.197*np.sin(x*.129+z*.031)+.31*rng.random(len(x))
    return [v[near] for v in (kind,x,y,z,spin,sw,sy,sd,tone,tone2,submersion)]

def pack():
    kind,x,y,z,spin,sw,sy,sd,tone,tone2,wet=planting()
    from east30_marches_cache import wetlands
    wetlands(DEST,CELL,ROWS,kind,x,y,z,spin,sw,sy,sd,tone,tone2,wet)

if __name__=='__main__':
    pack()
