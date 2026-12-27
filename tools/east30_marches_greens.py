"""Woody margins, meadow gaps, subalpine forest and broken rock spurs.

Run after east30_marches.py. The binary layout matches east29_canopy,
allowing both maps to use the same staged renderer and collision pool.
"""
import json
import math
import struct
import zlib
from collections import Counter
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, maximum_filter
from east30_marches import W,E,N,S,NX,NZ,DEST,box,fade
from east29_crops_relief import BOUNDS,BASE,FAMILIES

info=json.loads((DEST/'roads.trail').read_text())
terrain=np.memmap(DEST/'alps.land',mode='r',dtype='<f4',shape=(NZ,NX))
track=np.memmap(DEST/'alps.land',mode='r',dtype='u1',shape=(NZ,NX),offset=terrain.nbytes).astype('f')*.25
with (DEST/'paint.land').open('rb') as f:
    f.seek(40*12*12)
    f.seek(struct.unpack('<I',f.read(4))[0],1)
    def read(dtype):
        return np.frombuffer(zlib.decompress(f.read(struct.unpack('<I',f.read(4))[0])),dtype=dtype).reshape(NZ,NX)
    flood=read('<f4')
    banks=read('u1').astype('f')
buffers=list(info['pads'])+[
    (10016,-1890,14,77,0), # village pier
    (11872,-1060,20,40,0),(4128,-2320,42,20,0)
]
for x,z in [(6640,-2222),(9384,-2142),(11872,-2038),(11168,-2038),
            (6668,-2176),(9412,-2096),(11844,-1992),(11196,-1992),
            (6640,-2196),(9384,-2116),(11872,-2012),(11168,-2012)]:
    buffers.append((x,z,6.,6.,0.))
for x,z,i,j,*data in info['bridges']:
    buffers.append(((x+i)*.5,(z+j)*.5,abs(i-x)*.5+12.,abs(j-z)*.5+12.,0))
rng=np.random.default_rng(1082147)

def sample(grid,x,z,order=1):
    return map_coordinates(grid,[(z-N)*.25,(x-W)*.25],order=order,mode='nearest')

def ground(x,z):
    return sample(terrain,x,z)

def margin(x,z):
    result=np.minimum.reduce([x-W,E-x,z-N,S-z]).astype('f')
    for pad in buffers:
        result=np.minimum(result,box(x,z,pad)-7.)
    return result

def noise(x,z,width):
    a=rng.standard_normal((int((S-N)//width)+5,int((E-W)//width)+5)).astype('f')
    return map_coordinates(a,[1.+(z-N)/width,1.+(x-W)/width],order=3,mode='mirror')

def scarps():
    # Broken lines follow the strike of each bluff. Choose the most
    # prominent crest within each lobe rather than filling every slope.
    z,x=np.indices((NZ//3,NX//3),dtype='f')
    x=W+x*12.+rng.uniform(-5.,5.,x.shape)
    z=N+z*12.+rng.uniform(-5.,5.,z.shape)
    h=ground(x,z)
    n,s,w,e=ground(x,z-8.),ground(x,z+8.),ground(x-8.,z),ground(x+8.,z)
    slope=np.hypot(e-w,s-n)*.0625
    bearing=np.arctan2(w-e,n-s)
    outcrop=h-(w+e+n+s)*.25
    shoulder=h-sample(gaussian_filter(terrain,6.7),x,z)
    free=np.minimum(margin(x,z),sample(track,x,z)-12.)
    free=np.minimum(free,(sample(banks,x,z)-129.)*.333+8.)
    ready=(h>24.)&(free>16.)&(slope<1.69)&(shoulder>.39)&(outcrop>-.27)&(slope>.483)
    high=fade(277.,627.,h)
    exposed=fade(.34,1.13,slope)+np.clip(outcrop*.187,-.16,.49)
    score=exposed+.239*high+np.clip(.051*shoulder,.0,.472)+.173*noise(x,z,175.)+rng.uniform(-.193,.22,x.shape)
    score[~ready]=-.1
    keep=(score>1.1)&(score>=maximum_filter(score,size=5))
    jj,ii=np.nonzero(keep)
    chosen=[]
    coverage=np.zeros_like(terrain,dtype='u1')
    for k in np.argsort(-score[jj,ii]):
        j,i=jj[k],ii[k]
        a,b,y=x[j,i],z[j,i],h[j,i]
        if coverage[3*j,3*i]:continue
        district=math.floor(a/384.)*147+math.floor(b/384.)*73
        family=FAMILIES[0 if y<390. else 2]
        kind=family[(district+int(rng.integers(0,3)))%len(family)]
        rx,rz=BOUNDS[kind]
        size=(.87+.419*high[j,i])*rng.uniform(.62,1.21)
        spin=bearing[j,i]+rng.uniform(-.21,.21)
        extent=math.hypot(rx,rz)*size
        if free[j,i]<extent+1.:continue
        cs,sn=math.cos(spin),math.sin(spin)
        dx,dz=np.meshgrid(np.linspace(-rx,rx,6)*size,np.linspace(-rz,rz,5)*size)
        bed=ground(a+dx*cs+dz*sn,b+dz*cs-dx*sn)
        if y-bed.min()>33.*size:continue
        root=y-BASE[kind]*size*rng.uniform(.114,.213)
        chosen.append((a,root,b,spin,size,kind,rng.random()))
        radius=int(extent*.25)+4
        top=slice(max(0,3*j-radius),min(NZ,3*j+radius+1))
        side=slice(max(0,3*i-radius),min(NX,3*i+radius+1))
        xx=W+np.arange(side.start,side.stop)*4.-a
        zz=N+np.arange(top.start,top.stop)[:,None]*4.-b
        along=(xx*cs-zz*sn)/(size*rx+1.7)
        across=(xx*sn+zz*cs)/(size*rz+1.4)
        coverage[top,side]|=((along*along+across*across)<.937).astype('u1')
    with (DEST/'strata.staging').open('wb') as f:
        f.write(struct.pack('<4sII',b'ROCK',1,len(chosen)))
        f.write(np.asarray(chosen,dtype='<f4').tobytes())
    print('Cliff shoulders',len(chosen))
    return coverage

def groves(coverage):
    # A jittered 6.4 m lattice bounds work in each 64 m streaming cell.
    z,x=np.indices((480,1600),dtype='f')
    x=W+(x.ravel()+rng.uniform(.103,.897,x.size))*6.4
    z=N+(z.ravel()+rng.uniform(.103,.897,z.size))*6.4
    h=ground(x,z)
    bank=(sample(banks,x,z)-128.)*.3333
    road=sample(track,x,z)
    keep=(h>-5.6)&(margin(x,z)>1.1)&(road>10.6)&(h>sample(flood,x,z)+.179)
    keep&=(sample(coverage,x,z,0)==0)
    x,z,h,road,bank=x[keep],z[keep],h[keep],road[keep],bank[keep]
    east=(ground(x+2.,z)-ground(x-2.,z))*.25
    south=(ground(x,z+2.)-ground(x,z-2.))*.25
    gradient=np.hypot(east,south)
    massif=noise(x,z,274.)
    cloud=noise(x,z,105.)
    branch=noise(x,z,35.)
    warmth=noise(x,z,73.)
    scatter=rng.random(len(x))
    tall=fade(211.,406.,h)
    grove=np.clip(.291*massif+.317*cloud+.149*branch,-.671,.602)
    slope=fade(.08,.431,gradient)
    pasture=(1.-slope)*(1.-tall*.523)
    moisture=1.-fade(1.5,42.,bank)
    pockets=.551+.183*tall-.296*pasture+.196*moisture
    cut=np.clip(pockets+grove,.021,.967)
    cut*=1.-.866*fade(.51,1.09,gradient)
    cut*=1.-fade(473.,677.,h+23.*massif)
    cut*=fade(-5.2,5.7,h)
    cut*=fade(.34,3.8,bank)
    # The meadow side of the white lake and the eastern reach are open.
    fan=np.hypot((x-10016.)*.61,z+1948.)
    cut*=.176+.824*fade(39.,182.,fan)
    bend=np.hypot((x-6904.)*.77,z+3096.)
    cut*=.241+.759*fade(181.,355.,bend)
    trees=(scatter<cut)&(gradient<1.139)
    # Valley larch stands, cool north-facing firs and alder bands.
    light=.31*warmth+.21*massif+.21*branch+.303*moisture-.187*south
    tone=light+(rng.random(len(x))-.5)*1.18
    cold=.73*tall+.119*cloud
    kind=np.where(tone<-.49+cold,3,0)
    hardwood=(tone>.119+cold)&(h<465.)
    kind=np.where(hardwood,np.where(warmth+.316*branch>.678,2,1),kind)
    scale=rng.uniform(.571,1.201,len(x))+.099*np.clip(branch,-1.,1.)
    scale*=1.+.119*tall-.497*fade(455.,673.,h)
    scale*=1.-.153*fade(.4,1.,gradient)
    scale*=np.where((kind==0)|(kind==3),1.063,.951)
    # Small debris transfers with trunks, outcrops have their own reach.
    talus=.019+.113*fade(.182,.739,gradient)+.153*moisture+.053*tall
    rubble=(~trees)&(gradient<1.23)&(rng.random(len(x))<talus)
    stone=np.where(branch>.33,12,11)
    stone=np.where((gradient<.399)&(h<481.)&(scatter>.88)&(h>52.),13,stone)
    kind=np.where(rubble,stone,kind)
    scale=np.where(rubble,.493+rng.random(len(x))**1.87*1.396,scale)
    keep=trees|rubble
    # Floating aircraft landing, sheltered walkway and boarding deck.
    keep&=~((x>9710.)&(x<9748.)&(z>-1964.)&(z<-1840.))
    keep&=~((abs(x-9728.)<6.4)&(z>-2103.)&(z<-1951.))
    # Preserve the view up the eastern iron bridge and over the grape
    # coast. Cut small fans, leaving trees to frame each side.
    for cx,cz,bearing,length,half in [(11912,-2124,-68.,86.,.61),(13524,-2336,-101.,32.,.92)]:
        theta=np.deg2rad(bearing)
        depth=-(x-cx)*np.sin(theta)-(z-cz)*np.cos(theta)
        flank=(x-cx)*np.cos(theta)-(z-cz)*np.sin(theta)
        keep&=~((depth>-2.)&(depth<length)&(abs(flank)<4.3+depth*half))
        keep&=np.hypot(x-cx,z-cz)>4.22
    trees&=keep
    rubble&=keep
    print("Stems",trees.sum(),"boulders and logs",rubble.sum())
    print('Species',dict(sorted(Counter(kind[keep]).items())))
    return [q[keep] for q in (x,z,h,kind,scale,gradient)]

def bake():
    coverage=scarps()
    x,z,h,k,s,slope=groves(coverage)
    assert np.min(margin(x,z))>1.
    assert np.min(sample(track,x,z))>10.
    from east30_marches_cache import woodland
    woodland(DEST,terrain,rng,W,N,x,z,h,k,s,slope)

if __name__=='__main__':
    bake()
