"""Survey projecting bedrock and broad relief for the East roads.

Inputs are the playable 4 m terrain, road chart and service reservations.
Dimensions in BOUNDS include the largest horizontal span of every model
made by east29_crops_outcrops.gd. World transforms use uniform scale.
"""
from collections import defaultdict
from pathlib import Path
import math
import struct
import numpy as np
from scipy.ndimage import gaussian_filter

BOUNDS = [(21,15),(25,15),(16,13),(28,20),(22,17),(19,14),(29,18),(22,20),(20,13)]
BASE = [13,19,19,13,17,14,13,22,11]
FAMILIES = [(0,1,1,2,3,4,6), (3,3,4,5,5,7), (3,5,6,6,7,8)]
SITES = [(4880,-709,175.),(5472,-667,117.),(6168,-813,153.),(6416,-591,194.),
         (8952,-361,141.),(7176,-687,183.),(6876,5460,165.),(2012,5104,182.),
         (8668,4792,163.),(3214,5235,96.),(9184,72,194.),(2096,6208,196.),
         (10112,-380,185.),(11350,-783,198.),(11918,-291,158.),(12731,524,206.),
         (12856,2567,269.),(13250,2212,132.),(13243,3653,158.),(11398,5011,171.)]

def relief(height):
    # Shading of gullies left in the 4 m grid. A signed, long wavelength
    # curvature holds some colour even when individual trees fade out.
    h=height[::2,::2].astype('f')*4.
    short=gaussian_filter(h,1.31)
    long=gaussian_filter(h,5.8)
    angle=.41*(h-short)+.084*(h-long)
    exposure=.5+.411*np.tanh(angle)
    return np.rint(np.clip(exposure,.03,.97)*255.).astype('u1')

def survey(terrain,ground,valid,road_distance,path,retain=0):
    rng=np.random.default_rng(248867)
    z,x=np.where(terrain[::3,::3]>.75)
    x=x.astype('f')*12.+rng.uniform(-5.8,5.8,len(x))
    z=z.astype('f')*12.-1024.+rng.uniform(-5.8,5.8,len(z))
    selected=x>=retain
    x,z=x[selected],z[selected]
    margin=12.
    slots=valid(x,z,margin) & (road_distance(x,z)>23.)
    x,z=x[slots],z[slots]
    h=ground(x,z)
    margins=road_distance(x,z)
    # Use the average descent over sixteen metres. A crag's exposed side
    # faces down the slope, with joints following each headland's strike.
    n=ground(x,z-8.)
    s=ground(x,z+8.)
    e=ground(x+8.,z)
    w=ground(x-8.,z)
    slope=np.hypot(e-w,s-n)/16.
    theta=np.arctan2(w-e,n-s)
    shoulder=h-(w+e+n+s)*.25
    averaged=np.zeros_like(h)
    for u in np.arange(8)*math.tau/8.:
        averaged+=ground(x+math.cos(u)*39.,z+math.sin(u)*39.)*.125
    crest=h-averaged
    tropic=z>3310.
    upland=(h>29.) | ((h>7.) & tropic)
    convex=(slope>.39)&(shoulder>-.2)&(crest>.51)
    ledge=(slope>.67)&(shoulder>-.41)&(crest>-.17)
    crown=(crest>8.71)&(shoulder>.73)
    chosen=upland&(convex|ledge|crown)&(slope<1.84)
    # Prioritise a few landmarks, preserving most of the forested slopes.
    priority=np.zeros_like(h)
    for x0,z0,d in SITES:
        priority=np.maximum(priority,np.exp(-((x-x0)**2+(z-z0)**2)/d**2))
    raw=np.minimum(slope,1.33)+np.clip(crest*.031,-.07,.46)+np.clip(shoulder*.172,.0,.32)
    val=raw*(1.+.37*priority)+rng.uniform(-.24,.207,len(h))
    order=np.where(chosen & (val>1.06-.29*tropic))[0]
    order=order[np.argsort(-val[order])]
    occupants=defaultdict(list)
    coverage=np.zeros(terrain.shape,'u1')
    chosen=[]
    spacing=96.
    counts=[0]*len(BOUNDS)
    if retain:
        with (Path(path)/'strata.land').open('rb') as previous:
            magic,version,n=struct.unpack('<4sII',previous.read(12))
            assert magic==b'ROCK' and version==1
            old=np.frombuffer(previous.read(),dtype='<f4').reshape(n,7)
            for sample in old[old[:,0]<retain]:
                chosen.append(sample)
                i,root,j,spin,size,kind,seed=sample
                tile=(int(i//spacing),int(j//spacing))
                occupants[tile].append((i,j,root,76.))
                counts[int(kind)]+=1
    for idx in order:
        i=x[idx]
        j=z[idx]
        y=h[idx]
        tile=(int(i//spacing),int(j//spacing))
        island=tropic[idx]
        place=priority[idx]
        size=rng.uniform(.58,1.09)*(.73+.53*place+.191*min(1.,slope[idx]))
        if y>179.:size*=1.13
        if island and y<43.:size*=.76
        if y<25. and not island:continue
        radius=max(26.,(84.-37.*place)*(.84 if island else 1.))*rng.uniform(.739,1.031)
        # Ellipsoidal exclusion radii break up rows across tall scarps.
        too_close=False
        nearby=0
        for tx in range(tile[0]-1,tile[0]+2):
            for tz in range(tile[1]-1,tile[1]+2):
                for a,b,c,d in occupants.get((tx,tz),[]):
                    if (a-i)**2+(b-j)**2+.17*(c-y)**2<(radius+d)**2*.25:too_close=True
                    nearby+=1
        if too_close or nearby>16:continue
        group=0
        if island:group=1 if int(i*.0006+j*.00039)%2 else 2
        if h[idx]>310. or slope[idx]>.96:group=2
        kind=int(rng.choice(FAMILIES[group]))
        if island and y<39. and kind in (7,1,2):kind=3
        rx,rz=BOUNDS[kind]
        extent=math.hypot(rx,rz)*size
        if margins[idx]<extent+13. or not valid(i,j,extent):continue
        if j-extent<-1017. or i+extent>(terrain.shape[1]-1)*4.-8. or (i-extent<4109 and j-extent<4109):continue
        # No portion of the bounding rectangle may encroach on navigable
        # water. Even a tall outcrop on a seaward side stops above the tide.
        spin=theta[idx]+rng.uniform(-.21,.21)
        cs=math.cos(spin)
        sn=math.sin(spin)
        box_x,box_z=np.meshgrid(np.linspace(-rx,rx,6)*size,np.linspace(-rz,rz,5)*size)
        bed=ground(i+cs*box_x+sn*box_z,j-sn*box_x+cs*box_z)
        if bed.min()< -3.28 or y-bed.min()>size*34.:continue
        root=y-(.117+.071*rng.random())*BASE[kind]*size
        if root<1.89:continue
        if i-extent<retain:continue
        chosen.append((i,root,j,spin,size,kind,rng.random()))
        occupants[tile].append((i,j,y,radius))
        counts[kind]+=1
    for i,root,j,spin,size,kind,seed in chosen:
        rx,rz=BOUNDS[int(kind)]
        extent=math.hypot(rx,rz)*size
        cs=math.cos(spin)
        sn=math.sin(spin)
        xx=int(round(i/4.))
        zz=int(round((j+1024.)/4.))
        pad=int(math.ceil(extent/4.))+2
        top=slice(max(0,zz-pad),min(terrain.shape[0],zz+pad+1))
        side=slice(max(0,xx-pad),min(terrain.shape[1],xx+pad+1))
        dz,dx=np.mgrid[top,side]
        dx=dx*4.-i
        dz=dz*4.-1024.-j
        px=(cs*dx-sn*dz)/size
        pz=(sn*dx+cs*dz)/size
        along=(px/(rx*.81))**2+(pz/(rz*.747))**2
        coverage[top,side][along<1.]=1
    data=np.array(chosen,dtype='<f4')
    with (Path(path)/'strata.staging').open('wb') as f:
        f.write(struct.pack('<4sII',b'ROCK',1,len(chosen)))
        f.write(data.tobytes())
    print("Strata",len(chosen),"formations",counts,"hulls. Covered area",round(np.count_nonzero(coverage)*16e-6,3),"km²")
    return coverage
