"""Coastal woodland, headland limestone and sheltered lagoon vegetation.

Pines follow the exposed coast, cork oaks shelter in the low passes.
Tended olive rows, cypress allées and the orchard slope share clearance
with the marked walks. Pack negative tile coordinates as signed shorts.
"""
import json
import math
import struct
import zlib
from collections import Counter
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, maximum_filter
from scipy.spatial import cKDTree
from east30_ibera import W,E,N,S,NX,NZ,DEST,SEA,PADS,AIR,SUMMIT,BRIDGES,box,fade
from east29_crops_relief import BOUNDS,BASE,FAMILIES
from east30_marches_cache import woodland
from east30_ibera_relief import SIDES

terrain=np.memmap(DEST/'ibera.land',mode='r',dtype='<f4',shape=(NZ,NX))
track=np.memmap(DEST/'ibera.land',mode='r',dtype='u1',shape=(NZ,NX),offset=terrain.nbytes).astype('f')*.25
with (DEST/'paint.land').open('rb') as f:
    f.seek(16*12*12)
    f.seek(struct.unpack('<I',f.read(4))[0],1)
    def read(dtype):
        return np.frombuffer(zlib.decompress(f.read(struct.unpack('<I',f.read(4))[0])),dtype=dtype).reshape(NZ,NX)
    flood=read('<f4')
    banks=read('u1').astype('f')
trails=json.loads((DEST/'trails.land').read_text(encoding='utf-8'))
paths=cKDTree(np.concatenate([np.asarray(v)[:,[0,2]] for v in trails.values()]))
# Keep the farm crest, harbour works, cave entrance and hangar aprons clear.
sheltered=[
    (-2936,4744,29,82,0),(-556,6128,82,32,0),(-3640,6081,47,32,0),
    (-994,6514,17,46,0),(-1543,5158,9,9,0)
]
vineyards=[
    (-1985,5084,152,26,0),(-1808,4863,23,52,0),(-1808,4993,26,35,0)
]
orchards=[
    (-2183,5068,39,31,0),(-1883,4795,47,15,0),
    (-1104,5406,64,19,0),(-3024,5076,61,16,0)
]
buffers=PADS+AIR+[SUMMIT]+sheltered
rng=np.random.default_rng(82411637)

def sample(grid,x,z,order=1):
    return map_coordinates(grid,[(z-N)*.25,(x-W)*.25],order=order,mode='nearest')

def ground(x,z):return sample(terrain,x,z)
def noise(x,z,width):
    a=rng.standard_normal((int((S-N)//width)+5,int((E-W)//width)+5)).astype('f')
    return map_coordinates(a,[1.+(z-N)/width,1.+(x-W)/width],order=3,mode='mirror')

def margin(x,z,planted=False):
    edge=np.minimum.reduce([x-W,E-x,z-N,S-z]).astype('f')
    for pad in buffers:
        edge=np.minimum(edge,box(x,z,pad)-6.)
    for pad in vineyards+([] if planted else orchards):
        edge=np.minimum(edge,box(x,z,pad)-2.5)
    for x0,z0,x1,z1,h0,h1,rise,width,span in BRIDGES:
        dx,dz=x1-x0,z1-z0
        t=np.clip(((x-x0)*dx+(z-z0)*dz)/(dx*dx+dz*dz),0.,1.)
        edge=np.minimum(edge,np.hypot(x-x0-t*dx,z-z0-t*dz)-width*.5-6.)
    d=paths.query(np.c_[x.ravel(),z.ravel()],distance_upper_bound=84.)[0].reshape(x.shape)
    edge=np.minimum(edge,d-3.2)
    # View corridors from the river bridge and peak, tapering out after
    # the first drop. Standing trees at their margins frame the slope.
    for cx,cz,bearing,length,half in [(-1543,5158,66.,99.,.72),(-2104,4544,-33.,127.,1.07)]:
        theta=np.deg2rad(bearing)
        depth=-(x-cx)*np.sin(theta)-(z-cz)*np.cos(theta)
        flank=(x-cx)*np.cos(theta)-(z-cz)*np.sin(theta)
        section=np.maximum(np.maximum(-depth-2.,depth-length),abs(flank)-7.-depth*half)
        edge=np.minimum(edge,section)
    return edge

def aircraft(x,z,high):
    runway=(abs(x+1112.)<587.)&(abs(z-6608.)<=66.)
    west=(x< -1499.)&(abs(z-6608.)<=116.)
    east=(x> -573.)&(abs(z-6650.)<=223.)
    return ~((runway&(high>=24.))|(west&(high>=63.))|(east&(high>=97.)))

def belts(x,z):
    # Moist, shaded ridges overlooking the four villages. Feather into the
    # open pasture below and keep the same exclusions as the main forest.
    amount=np.zeros_like(x)
    for left,right,north,south,*_ in SIDES:
        room=np.minimum(np.minimum(x-left,right-x),np.minimum(z-north,south-z))
        amount=np.maximum(amount,fade(-73.,31.,room))
    return amount

def scarps():
    z,x=np.indices((NZ//3,NX//3),dtype='f')
    x=W+x*12.+rng.uniform(-4.6,4.6,x.shape)
    z=N+z*12.+rng.uniform(-4.6,4.6,z.shape)
    h=ground(x,z)
    n,s,w,e=ground(x,z-8.),ground(x,z+8.),ground(x-8.,z),ground(x+8.,z)
    slope=np.hypot(e-w,s-n)*.0625
    bearing=np.arctan2(w-e,n-s)
    lip=h-(n+s+w+e)*.25
    bulge=h-sample(gaussian_filter(terrain,5.4),x,z)
    free=np.minimum(margin(x,z),sample(track,x,z)-13.)
    free=np.minimum(free,(sample(banks,x,z)-128.)*.333+11.)
    seaside=fade(39.,-5.,h)
    belt=belts(x,z)
    ready=(h>-.69)&(free>9.)&(slope<1.69+.223*belt)&(bulge>-.34)&(lip>-.449)&(slope>.32)
    ready&=aircraft(x,z,h+37.)
    score=fade(.27,1.14,slope)+np.clip(lip*.13,-.16,.347)+.241*seaside
    score+=np.clip(.049*bulge,-.06,.39)+.187*noise(x,z,158.)+rng.uniform(-.12,.197,x.shape)
    score[~ready]=-.1
    district=np.where(belt>.64,maximum_filter(score,size=3),maximum_filter(score,size=4))
    keep=(score>.867-.131*belt)&(score>=district)
    jj,ii=np.nonzero(keep)
    chosen=[]
    coverage=np.zeros_like(terrain,dtype='u1')
    for k in np.argsort(-score[jj,ii]):
        j,i=jj[k],ii[k]
        a,b,y=x[j,i],z[j,i],h[j,i]
        if coverage[3*j,3*i]:continue
        district=math.floor(a/384.)*73+math.floor(b/384.)*113
        family=FAMILIES[1 if y<74. else 0]
        kind=family[(district+int(rng.integers(0,3)))%len(family)]
        rx,rz=BOUNDS[kind]
        size=(.81+.166*seaside[j,i])*rng.uniform(.551,1.18)
        spin=bearing[j,i]+rng.uniform(-.216,.234)
        size=min(size,(free[j,i]-1.14)/math.hypot(rx,rz))
        if size<.486:continue
        cs,sn=math.cos(spin),math.sin(spin)
        dx,dz=np.meshgrid(np.linspace(-rx,rx,6)*size,np.linspace(-rz,rz,5)*size)
        bed=ground(a+dx*cs+dz*sn,b+dz*cs-dx*sn)
        if y-bed.min()>31.*size:continue
        root=y-BASE[kind]*size*rng.uniform(.141,.334)
        chosen.append((a,root,b,spin,size,kind,rng.random()))
        radius=int(math.hypot(rx,rz)*size*.25)+4
        top=slice(max(0,3*j-radius),min(NZ,3*j+radius+1))
        side=slice(max(0,3*i-radius),min(NX,3*i+radius+1))
        xx=W+np.arange(side.start,side.stop)*4.-a
        zz=N+np.arange(top.start,top.stop)[:,None]*4.-b
        along=(xx*cs-zz*sn)/(size*rx+2.7)
        across=(xx*sn+zz*cs)/(size*rz+2.4)
        coverage[top,side]|=((along*along+across*across)<1.033).astype('u1')
    with (DEST/'strata.staging').open('wb') as f:
        f.write(struct.pack('<4sII',b'ROCK',1,len(chosen)))
        f.write(np.asarray(chosen,dtype='<f4').tobytes())
    print('Headland rocks',len(chosen))
    return coverage

def groves(coverage):
    z,x=np.indices((480,640),dtype='f')
    x=W+(x.ravel()+rng.uniform(.11,.89,x.size))*6.4
    z=N+(z.ravel()+rng.uniform(.11,.89,z.size))*6.4
    h=ground(x,z)
    bank=(sample(banks,x,z)-128.)*.33333
    road=sample(track,x,z)
    keep=(h>-6.1)&(margin(x,z)>1.1)&(road>11.2)&(h>sample(flood,x,z)+.177)
    keep&=(sample(coverage,x,z,0)==0)
    x,z,h,road,bank=x[keep],z[keep],h[keep],road[keep],bank[keep]
    east=(ground(x+2.,z)-ground(x-2.,z))*.25
    south=(ground(x,z+2.)-ground(x,z-2.))*.25
    slope=np.hypot(east,south)
    headland=noise(x,z,217.)
    grove=noise(x,z,88.)
    branch=noise(x,z,31.)
    warmth=noise(x,z,142.)
    roll=rng.random(len(x))
    high=fade(89.,207.,h)
    arid=fade(-.793,.92,.39*headland+.63*warmth-.284*south)
    coast=fade(51.,-1.,h)
    humid=fade(36.,1.,bank)*(1.-coast*.25)
    refuge=np.clip(.477+.177*headland+.263*grove+.157*branch-.217*arid,.03,.897)
    cover=refuge*(1.-fade(.39,1.17,slope))*(1.-.391*high)+humid*.269
    cover*=fade(-5.1,4.1,h)*fade(.93,4.4,bank)
    cover*=1.-.43*fade(15.,34.,abs(x+2936.))*fade(4800.,4716.,z)
    belt=belts(x,z)*fade(2.,17.,h)*fade(2.83,8.43,bank)
    evergreen=np.clip(.773+.171*headland+.209*grove+.221*branch,.23,.963)
    evergreen*=1.-fade(.619,1.517,slope)
    evergreen*=1.-.354*high
    cover=np.maximum(cover,belt*evergreen)
    trees=(roll<cover)&(slope<1.02+.39*belt)
    # The three shelter levels have independently correlated colours.
    # Small oak copse, columnar windbreak, or silver wild olive thickets.
    key=.47*warmth-.261*headland+.173*branch+rng.uniform(-.42,.42,len(x))
    kind=np.where(key<-.097,0,np.where(key<.295,1,2))
    kind=np.where((key>.899)&(h>27.),3,kind)
    kind=np.where((slope>.426)&(key<.419),0,kind)
    kind=np.where((belt>.57)&(grove>.174)&(branch<.14)&(slope>.49),1,kind)
    kind=np.where((belt>.47)&(grove<-.57)&(h>72.)&(branch>.21),3,kind)
    gulf=fade(-3277.,-911.,x)*.617+.384
    warmth=coast*(.467+.533*arid)*gulf+.732*humid
    tropical=warmth+rng.uniform(-.199,.243,len(x))>.597
    kind=np.where(tropical,np.where(key<-.37,5,4),kind)
    kind=np.where(tropical&(slope<.279)&(h<28.)&(branch>.736)&(x>-2108.),10,kind)
    scale=rng.uniform(.62,1.147,len(x))+.087*np.clip(branch,-1.,1.)
    scale*=1.-.271*fade(.39,.986,slope)
    scale*=np.where(kind==2,1.119,.937)
    scale*=1.+belt*(.134-.243*fade(.37,1.097,slope))
    talus=.031+.171*fade(.183,.871,slope)+.053*humid+.081*coast
    rubble=(~trees)&(slope<1.19)&(rng.random(len(x))<talus)
    stone=np.where(branch>.681,12,11)
    stone=np.where((slope<.29)&(h<111.)&(roll>.763)&(grove>.016),13,stone)
    kind=np.where(rubble,stone,kind)
    scale=np.where(rubble,.442+rng.random(len(x))**1.681*1.319,scale)
    keep=(trees|rubble)&aircraft(x,z,h+21.9*scale)
    extra=[]
    for a,b,w,d,_ in orchards:
        for j in range(-int(d/7.2),int(d/7.2)+1):
            for i in range(-int(w/6.4),int(w/6.4)+1):
                xx=a+i*6.4+rng.uniform(-.31,.33)+j%2*1.93
                zz=b+j*7.2+1.31*math.sin(.026*xx+.17*j)
                kind_id=3 if abs(i)==int(w/6.4) and j%2 else 2
                extra.append((xx,zz,kind_id,rng.uniform(.719,1.048)))
    # Cypress pairs at vineyard gates and the last road bends.
    for a,b,u,v in [(-1868,5061,6.,.71),(-1823,4884,.31,6.),(-1823,4963,.24,6.)]:
        for i in range(7):extra.append((a+i*u,b+i*v,3,rng.uniform(.67,.97)))
    ax,az,category,gain=np.asarray(extra).T
    elevation=ground(ax,az)
    slope_farm=np.hypot(ground(ax+1.,az)-elevation,ground(ax,az+1.)-elevation)
    prepared=(slope_farm<.624)&(sample(track,ax,az)>10.71)
    prepared&=((margin(ax,az,True)>.137)|(category==3))&(elevation>.3)
    prepared&=sample(coverage,ax,az,0)==0
    for pad in PADS:prepared&=box(ax,az,pad)>6.3
    print('Fruit terrace stems',prepared.sum())
    result=[]
    for wild,lined in zip((x,z,h,kind,scale,slope),(ax,az,elevation,category,gain,slope_farm)):
        result.append(np.r_[wild[keep],lined[prepared]])
    result[3]=result[3].astype(int)
    print('Species',np.bincount(result[3]))
    return result

def bake():
    coverage=scarps()
    x,z,h,k,s,slope=groves(coverage)
    assert np.min(sample(track,x,z))>10.
    for pad in PADS+AIR: assert np.min(box(x,z,pad))>6.
    assert paths.query(np.c_[x,z])[0].min()>3.71
    assert np.all(aircraft(x,z,h+21.9*s))
    woodland(DEST,terrain,rng,W,N,x,z,h,k,s,slope)

if __name__=='__main__':
    bake()
