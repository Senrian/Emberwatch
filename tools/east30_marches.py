"""Independent 4 m Alpine border survey, exported in world metres.

The last row touches the river delta. The first column touches the old
western cordillera. The first row uses the distant watershed elevation,
and the non-traversable skyline is stitched to each of these samples.
"""
from pathlib import Path
import json
import math
import struct
import zlib
import numpy as np
from scipy.interpolate import PchipInterpolator, CubicHermiteSpline
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates,distance_transform_edt
from scipy.spatial import cKDTree

ASSETS=Path(__file__).resolve().parents[1]/'assets'
DEST=ASSETS/'east30_marches'
W,E,N,S=4096,14336,-4096,-1024
NX,NZ=(E-W)//4+1,(S-N)//4+1
SEA=-8.
PADS=[
    (11872,-1424,162,130,224.),
    (10016,-2096,186,136,185.),
    (8192,-1952,173,139,242.),
    (6904,-3096,165,124,208.),
    (5440,-2208,151,116,343.),
    (11168,-3248,165,133,316.),
    (13136,-2560,184,149,188.),
    (4552,-2320,114,97,300.)
]
VERTICAL=[0,5]
# The bridge surface follows a half-cosine hump. Heights outside a bridge
# are sampled on the terrain. Actual width includes both footways.
BRIDGES=[
    (8640,-1984,8960,-1984,219.,211.,4.8,12.,64.),
    (6640,-2456,6640,-2744,224.,224.,5.6,11.,48.),
    (11984,-2192,12208,-2192,226.,226.,4.4,12.,56.)
]
LINKS={
 'west':[
    (4160,-2320,274),(4272,-2320,285.7),(4400,-2320,298.1),(4428,-2320,300),
    (4552,-2320,300),(4696,-2320,300),(4856,-2396,311),(5060,-2300,333),
    (5184,-2208,343),(5440,-2208,343),(5624,-2208,343),(5828,-2112,325),
    (6012,-1988,303),(6152,-2024,290),(6336,-2132,267),(6496,-2176,250),
    (6640,-2176,238),(6784,-2176,232),(6952,-2080,221),(7220,-2136,214),
    (7428,-2040,217),(7620,-1892,225),(7856,-1952,240),(7996,-1952,242),
    (8192,-1952,242),(8384,-1952,242),(8512,-1984,231.5),(8640,-1984,219)],
 'lake':[
    (8960,-1984,211),(9064,-1984,207),(9240,-2052,197),(9384,-2096,194),
    (9600,-2096,188),(9808,-2096,185),(10016,-2096,185),(10232,-2096,185),
    (10416,-2096,194),(10602,-1936,203),(10844,-1852,207),(11052,-1992,211),
    (11168,-1992,214),(11304,-1992,215),(11512,-2028,213),(11688,-1992,219),
    (11872,-1992,224)],
 'pass':[
    (11872,-1088,232),(11872,-1148,230),(11872,-1272,224),(11872,-1424,224),
    (11872,-1576,224),(11872,-1776,224),(11872,-1992,224),(11872,-2096,225),
    (11912,-2164,226),(11950,-2192,226),(11984,-2192,226)],
 'vine':[
    (12208,-2192,226),(12360,-2192,221),(12548,-2224,209),(12672,-2368,196),
    (12816,-2560,188),(12928,-2560,188),(13136,-2560,188),(13344,-2560,188),
    (13444,-2560,185),(13511,-2664,175),(13431,-2838,160),(13476,-3004,147),
    (13604,-3048,136),(13672,-2920,121),(13608,-2732,107),(13614,-2528,91),
    (13732,-2372,77),(13603,-2128,55),(13568,-1976,42)],
 'canyon':[(6640,-2176,238),(6640,-2292,232),(6640,-2380,225),(6640,-2456,224)],
 'pastures':[
    (6640,-2744,224),(6640,-2824,218),(6532,-2968,211),(6568,-3060,209),
    (6632,-3096,208),(6712,-3096,208),(6904,-3096,208),(7104,-3096,208),
    (7316,-3152,214),(7544,-3056,227),(7780,-2924,242),(7856,-2816,251),
    (8096,-2740,259),(8316,-2724,268),(8516,-2756,263),(8676,-2664,252),
    (8792,-2472,239),(8988,-2412,223),(9188,-2344,211),(9384,-2176,197),
    (9384,-2096,194)],
 'bells':[
    (11168,-1992,214),(11168,-2164,221),(11036,-2348,241),(10964,-2548,256),
    (11084,-2676,271),(11136,-2828,288),(11168,-2984,306),(11168,-3100,316),
    (11168,-3248,316),(11168,-3400,316),(11168,-3492,322),(11068,-3568,333),
    (10876,-3692,346),(10664,-3628,360),(10556,-3696,371)],
}
# River knots use x, z, surface elevation, half width. Wider reaches and
# gravel shoals alternate. The western snowmelt river feeds the main lake.
RIVERS=[
 [(5444,-3420,548,5),(5512,-3230,417,6),(5660,-3114,355,7),
  (5848,-2848,298,9),(6040,-2824,247,11),(6180,-2712,226,14),
  (6416,-2696,214,16),(6504,-2592,208,15),(6640,-2600,205,17),
  (6800,-2616,201,20),(6976,-2540,197,16),(7176,-2572,195,24),
  (7300,-2424,192,27),(7516,-2356,190,16),(7812,-2472,187,26),
  (7992,-2356,185,34),(8160,-2392,184,22),(8368,-2336,183,20),
  (8552,-2264,182,27),(8716,-2120,181.7,25),(8800,-1984,181.1,27),
  (8912,-1812,181,41),(9056,-1748,181,74),(9344,-1672,181,98)],
 [(12240,-3656,443,6),(12160,-3480,342,8),(11960,-3384,291,11),
  (11904,-3152,247,13),(12024,-2976,232,18),(11980,-2736,213,19),
  (12108,-2572,198,24),(12000,-2380,182,16),(12096,-2192,168,17),
  (12252,-2016,159,20),(12416,-2064,146,14),(12560,-1908,124,22),
  (12736,-1912,112,19),(12920,-1780,94,27),(13052,-1820,89,21),
  (13288,-1652,71,18),(13352,-1472,50,21),(13512,-1548,31,33),
  (13696,-1512,11,35),(13984,-1680,-8,44),(14200,-1888,-8,84)]
]

def fade(lo,hi,a):
    t=np.clip((a-lo)/(hi-lo),0.,1.)
    return t*t*(3.-2.*t)

def sample(im,x,z,order=1):
    return map_coordinates(im,[z,x],order=order,mode='reflect')

def mix(a,b,t):
    return a+t*(b-a)

def box(x,z,pad):
    a,b,w,d,_=pad
    return np.hypot(np.maximum(abs(x-a)-w,0.),np.maximum(abs(z-b)-d,0.))

def trace(knots,spacing=1.):
    v=np.asarray(knots,dtype='d')
    xy=v[:,:2]
    u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(xy,axis=0),axis=1))]
    t=np.linspace(0,u[-1],int(u[-1]/spacing)+1)
    d=np.gradient(xy,u,axis=0)
    # Horizontal and vertical town traverses keep exact rectangular axes.
    for i in range(len(v)-1):
        d[i:i+2,np.isclose(xy[i+1]-xy[i],.0)]=.0
    line=CubicHermiteSpline(u,xy,d)(t)
    profile=PchipInterpolator(u,v[:,2:],axis=0)(t)
    return np.column_stack((line,profile))

def roads():
    out=[]
    paths=[]
    for name,knots in LINKS.items():
        data=trace(knots)
        line=data[:,:2]
        s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
        tangents=np.gradient(line,axis=0)
        tangents/=np.maximum(.00001,np.linalg.norm(tangents,axis=1))[:,None]
        ids=np.r_[np.arange(0,len(data)-1,4),len(data)-1]
        out.append(dict(id=name,kind=0,points=data[ids][:,[0,2,1]].round(4).tolist()))
        paths.append(np.column_stack((data,tangents,s)))
    packed=dict(pads=PADS,vertical=VERTICAL,bridges=BRIDGES,roads=out)
    all_rows=np.concatenate(paths)
    return all_rows,cKDTree(all_rows[:,:2]),packed

def channels():
    combined=np.concatenate([trace(a,1.91) for a in RIVERS])
    return combined,cKDTree(combined[:,:2])

def closest(x,z,pack,radius):
    data,tree=pack
    d,i=tree.query(np.stack((x,z),axis=-1),distance_upper_bound=radius)
    return d.astype('f'),np.moveaxis(data[i%len(data)].astype('f'),2,0)
def hydrology(x,z,base,noise,brook):
    d,(tx,tz,level,width)=closest(x,z,brook,676.)
    d=np.minimum(d,676.)
    distance=d-width*(1.+.107*noise)
    # Lake margins contain smaller coves, spurs, and a more accessible
    # gravel fan on the north shore at the base of the village square.
    dx=x-9704.
    dz=z+1629.
    lip=(np.hypot(dx*.296,dz)-295.)+11.*np.sin(x*.018)+4.8*noise
    lip+=29.*np.sin(dx*.009+dz*.005)*fade(152.,376.,abs(dx-312.))
    lip+=15.*np.sin(z*.028+.0056*x)
    lip=mix(lip,-1941.-z+noise*1.63,fade(196.,60.,abs(dx-312.))*fade(-22.,-248.,dz))
    # A peninsula across the big lake and a small wooded islet.
    lip=np.maximum(lip,71.-np.hypot((x-9871.)*.541,z+1368.+17.*np.sin(.02*x)))
    lip=np.maximum(lip,39.-np.hypot((x-9432.)*.63,z+1662.)+3.*noise)
    high=(np.hypot((x-6976.)*.469,z+3558.)-181.+11.47*noise+19.*np.sin(.016*x+.005*z))
    level=np.where(lip<distance,181.,level)
    distance=np.minimum(distance,lip)
    level=np.where(high<distance,202.,level)
    distance=np.minimum(distance,high)
    safe=np.clip(distance,.0,655.)
    # The carved valley floor rises slowly through alluvium before it
    # reaches the steep footslope. Keep the clouds of the original DEM
    # far from the watercourses.
    floor=level+5.+safe*.019+1.14*noise
    ceiling=level+9.+safe*(.089+.391*fade(18.,289.,safe))+.51*noise
    valley=np.maximum(floor,np.minimum(base,ceiling))
    ground=mix(base,valley,fade(498.,126.,safe))
    beach=level+.177*distance+noise*.27
    ground=mix(ground,beach,fade(62.,14.,distance))
    level=np.where(distance<18.,level,-64.)
    return ground,distance,level

def grade(x,z,ground,ways,warp):
    d,(a,b,y,u,v,s)=closest(x,z,ways,267.)
    dot=(x-a)*u+(z-b)*v
    signed=(z-b)*u-(x-a)*v
    # A road remains at its actual width through long gentle curves.
    beyond=abs(dot)>1.55
    distance=np.where(beyond,d,np.abs(signed))
    phase=(s+dot)*(np.pi/6.)
    rise=np.minimum(205.,abs(y-ground)*1.99+16.)
    weight=fade(18.+rise+warp*.96,11.,distance)
    h=mix(ground,y,weight)
    # No sudden cut into a town foundation at a corner, and enough
    # plateau beyond each house for the approach to its front steps.
    for pad in PADS:
        edge=box(x,z,pad)
        width=178. if pad[1]!=-1424 else 121.
        gain=fade(width,8.,edge)*fade(7.,34.,distance)
        if pad==PADS[1]:
            # Keep the lakeshore below the windows of the waterfront.
            gain*=1.-fade(-1954.,-1942.,z)
        h=mix(h,pad[4],gain)
        h=np.where(edge<12.,pad[4],h)
    # End gravel and narrow maintenance access beyond the guardrails.
    for x0,z0,x1,z1,y0,y1,lift,width,gap in BRIDGES:
        length=np.hypot(x1-x0,z1-z0)
        along=((x-x0)*(x1-x0)+(z-z0)*(z1-z0))/length
        cross=abs((z-z0)*(x1-x0)-(x-x0)*(z1-z0))/length
        under=np.minimum(along,length-along)
        t=np.clip(along/length,0.,1.)
        deck=y0+(y1-y0)*t+lift*np.sin(t*np.pi)**2
        ditch=fade(0.,19.,under)*(1.6+3.8*fade(15.,61.,under))
        weight=fade(60.,9.,cross)*fade(0.,4.,under)
        # Bridge-end grading only reaches the adjoining ramp. The river
        # below the arch and its towpaths must remain uninterrupted.
        h+=np.minimum(.0,deck-ditch-h)*weight
        h=mix(h,ground,fade(19.,61.,under)*fade(78.,9.,cross))
    actual=np.where(beyond,d*np.sign(signed+.00001),signed)
    index=np.zeros(ground.shape+(4,),dtype='u1')
    ink=(distance<16.) & (abs(dot)<2.33)
    index[...,0]=np.where(distance<21.,np.clip(128.5+actual*8.,1.,255.),0.)
    index[...,1]=np.where(ink,255,0)
    index[...,2]=np.where(ink,128+126.*np.cos(phase),128)
    index[...,3]=np.where(ink,128+126.*np.sin(phase),128)
    return h,np.clip(distance*4.+.5,0.,255.).astype('u1'),index

def condition(h,trail,water,banks):
    # Fit a smooth valley from sparse hard constraints at the roads, lakes
    # and building foundations. Coarse-to-fine, normalized convolution
    # avoids the sharp Voronoi ridges between adjacent switchbacks.
    x=np.arange(NX,dtype='f')[None,:]*4.+W
    z=np.arange(NZ,dtype='f')[:,None]*4.+N
    fixed=(trail<41)|(banks<161)
    for pad in PADS:fixed|=box(x,z,pad)<12.
    fixed[:1,:]=True
    fixed[:,-1]=True
    fixed[:,0]=True
    fixed[-1,:]=True
    fixed|=(abs(x-11872.)<=8)&(z>=-1088)
    fixed|=(abs(z+2320.)<=8)&(x<=4160)
    for a,b,c,d,*other in BRIDGES:
        # Preserve the abutments and the hydraulic freeboard.
        fixed|=(x>=min(a,c)-8.)&(x<=max(a,c)+8.)&(z>=min(b,d)-8.)&(z<=max(b,d)+8.)
    pin=fixed.astype('f')
    core=gaussian_filter(h,12.6)
    middle=gaussian_filter(h,2.7)
    terrain=core+(middle-core)*.374+(h-middle)*.137
    terrain-=.153*np.maximum(terrain-391.,.0)
    for radius in [24.,12.,6.,3.,1.52,.8]:
        weight=gaussian_filter(pin,radius)
        correction=gaussian_filter((h-terrain)*pin,radius)
        terrain+=correction/np.maximum(weight,.017)
        terrain[fixed]=h[fixed]
        softened=gaussian_filter(terrain,.897)
        terrain=mix(terrain,softened,.63)
        terrain[fixed]=h[fixed]
    # Calm the steepest ridges without ironing out exposed rock textures.
    for _ in range(18):
        core=terrain[1:-1,1:-1]
        l,r,n,s=terrain[1:-1,:-2],terrain[1:-1,2:],terrain[:-2,1:-1],terrain[2:,1:-1]
        a=np.minimum(np.minimum(l,r),np.minimum(n,s))+4.71
        b=np.maximum(np.maximum(l,r),np.maximum(n,s))-4.71
        target=np.where(b>a,.5*(b+a),np.minimum(a,np.maximum(b,core)))
        core+=.68*(target-core)
        terrain[fixed]=h[fixed]
    h[:]=terrain

def carve(h,trail,water,banks):
    """Rock spurs and hanging gullies behind the working valley.

    Freeze the exact source survey on both shared edges, lake margins,
    all village foundations and highway corridors, plus an 80 m buffer.
    The eroded ridge profile and its collision surface remain identical.
    """
    fixed=(trail<40)|(water>-8.)|(banks<147)
    fixed[[0,-1],:]=True
    fixed[:,[0,-1]]=True
    for x,z,w,d,_ in PADS:
        fixed[(z-d-N)//4:(z+d-N)//4+2,(x-w-W)//4:(x+w-W)//4+2]=True
    for x,z,u,v,*_ in BRIDGES:
        fixed[(min(z,v)-N)//4-3:(max(z,v)-N)//4+4,(min(x,u)-W)//4-3:(max(x,u)-W)//4+4]=True
    clearance=distance_transform_edt(~fixed).astype('f')*4.
    reach=fade(80.,183.,clearance)*fade(169.,341.,h)
    sz,sx=np.gradient(gaussian_filter(h,4.1),4.)
    slope=np.hypot(sx,sz)
    strength=reach*(.16+.84*fade(.07,.65,slope)+.43*fade(493.,737.,h))
    rng=np.random.default_rng(1900414)
    v,u=np.indices(h.shape,dtype='f')
    def weather(width,a,b):
        grid=rng.standard_normal((int(4224./width)+7,int(12096./width)+7),dtype='f')
        return sample(grid,4.*a/width+3.,4.*b/width+3.,3)
    across=weather(131.,u,v)
    along=weather(151.,u,v)
    x=u+6.7*across+1.53*weather(41.,u,v)
    z=v+6.1*along+1.57*weather(53.,u,v)
    # A rock rib will often run for several hundred metres. Distort its
    # strike on the spurs, with narrower secondary couloirs feeding it.
    a=.885*x+.466*z
    b=.885*z-.466*x
    broad=weather(149.,x,z)
    spur=weather(67.,a,b*.673)
    cliff=weather(38.,a*.93,b)
    rubble=weather(19.,x,z)
    seams=weather(9.,x,z)
    skew=np.tanh(.73*across+.43*along)
    uplift=sample(h,x,z)-h
    uplift=42.*np.tanh(uplift/42.)*.763
    uplift+=17.7*broad+6.3*spur
    uplift+=21.8*(.51-np.abs(.79*spur+.17*cliff))
    uplift+=8.41*(.497-np.abs(.83*cliff+.218*rubble))
    uplift+=3.27*(.51-np.abs(.8*rubble+.181*seams))
    uplift+=1.71*seams+.73*skew
    rock=h+strength*uplift
    # Route runoff onto existing gullies. A drop descends along the
    # locally steepest direction. Cliff faces retain larger shelf steps.
    flow=np.zeros_like(h)
    best=np.zeros_like(h)
    flat=np.arange(h.size,dtype=np.int32).reshape(h.shape)
    target=flat.copy()
    for i,j in ((1,0),(0,1),(-1,0),(0,-1),(1,1),(-1,-1),(-1,1),(1,-1)):
        fall=(rock-np.roll(rock,(-i,-j),(0,1)))/np.hypot(float(i),float(j))
        downhill=fall>best
        target[downhill]=flat[downhill]+NX*i+j
        np.maximum(best,fall,out=best)
    active=(best>.017)&(strength>.01)
    drops=flat[active].copy()
    into=target.ravel()
    for i in range(31):
        drops=into[drops]
        drops=drops[active.ravel()[drops]]
        if not len(drops):break
        flow+=np.bincount(drops,minlength=h.size).reshape(h.shape)
    channels=np.log1p(gaussian_filter(flow,.764)*.219)
    rock-=strength*(2.73*channels+3.08*gaussian_filter(channels,2.4))
    # Keep rock shoulders visible between talus shelves. Lower valley
    # scree is softened more than the broken crest.
    soften=.17+.47*fade(.56,.14,slope)
    rock=mix(rock,gaussian_filter(rock,.79),soften)
    h[:]=mix(h,rock,fade(80.,124.,clearance)*fade(169.,193.,h))

def make():
    # A measured watershed carries through the northern skyline. Broad
    # post-glacial shoulders are separated from a finer layer of talus.
    land=np.memmap(ASSETS/'east29/delta.land',dtype='<f4',mode='r',offset=14336,shape=(2049,3585))
    old=np.memmap(ASSETS/'highroad/cordillera.land',dtype='<f4',mode='r',shape=(2049,2049))
    west=old[:NZ,-1].copy()
    south=land[0,W//4:].copy()*4.
    assert abs(west[-1]-south[0])<.001
    far=np.fromfile(ASSETS/'east29_fields/far_range.land',dtype='<f2').reshape(769,1281).astype('f')
    far=far[384:,:]
    long=gaussian_filter(far,2.38)
    broad=gaussian_filter(far,6.31)
    grit=far-gaussian_filter(far,1.17)
    ridge=gaussian_filter(far,.87)
    green=np.random.default_rng(276139).standard_normal((384,1024),dtype='f')
    ways,tree,meta=roads()
    rivers=channels()
    h=np.zeros((NZ,NX),'f')
    channel=np.zeros_like(h)
    trail=np.full_like(h,255,dtype='u1')
    ink=np.zeros((NZ,NX,4),dtype='u1')
    water=np.zeros_like(h)
    banks=np.zeros_like(h,dtype='u1')
    north_line=far[0].copy()
    north_line=mix(north_line,west[0],fade(430.,.0,np.arange(1281,dtype='f')*8.))
    land_edge=gaussian_filter1d(south,4.24)
    for top in range(0,NZ,64):
        end=min(NZ,top+64)
        x,z=np.meshgrid(np.arange(NX,dtype='f')*4.+W,np.arange(top,end,dtype='f')*4.+N)
        u=(x-W)*.125
        v=(z-N)*.125
        relief=sample(long,u,v,3)
        crag=sample(ridge,u,v,3)-relief
        plateau=sample(broad,u,v,3)
        rough=sample(grit,x*.117+z*.089,z*.117-x*.089)
        light=sample(green,(x-W)*.041,148.+(z-N)*.041)
        woodland=sample(green,47.+(x-W)*.008,81.+(z-N)*.008)
        warp=.69*woodland+.31*light
        outcrop=fade(250.,508.,plateau)
        h0=mix(plateau,relief,.583+.31*outcrop)+crag*(.391+.442*outcrop)
        h0+=rough*(.131+.338*outcrop)+warp*(2.87+2.11*outcrop)
        h0+=.18*sample(green,(x-W)*.226,(z-N)*.226)
        h0=mix(h0,land_edge,fade(-1344.,-1040.,z))
        h0=mix(h0,west[top:end,None],fade(4378.,4096.,x))
        # A broad sunny corridor of pastures follows the northern highway.
        bowl=np.hypot((x-8112.)*.48,z+2856.+72.*woodland)
        h0=mix(h0,np.maximum(np.minimum(h0,284.+bowl*.18),228.+.12*bowl),.87*fade(563.,102.,bowl))
        h0,coast,wet=hydrology(x,z,h0,warp,rivers)
        channel[top:end]=h0
        h1,r,color=grade(x,z,h0,(ways,tree),warp)
        # The final metre of a bridge meets a surveyed abutment; outside
        # the playable road use a smooth natural gully under the approach.
        portal=fade(69.,7.,abs(x-11872.))*fade(-1088.,-1048.,z)
        h1=mix(h1,np.minimum(224.,h1-5.),portal)
        portal=fade(67.,7.,abs(z+2320.))*fade(4160.,4117.,x)
        h1=mix(h1,np.minimum(261.,h1-6.),portal)
        h1=mix(h1,west[top:end,None],fade(4156.,4096.,x))
        h1=mix(h1,south,fade(-1080.,-1024.,z))
        n=sample(far,u,v,3)
        n=mix(n,west[top:end,None],fade(4526.,4096.,x))
        h1=mix(h1,n,fade(-3902.,-4096.,z))
        # Underwater tiles at the eastern marine edge remain submerged.
        h1=mix(h1,-41.,fade(14214.,14336.,x))
        h[top:end]=h1
        water[top:end]=wet
        banks[top:end]=np.clip(128.+coast*3.0,0.,255.).astype('u1')
        trail[top:end]=r
        ink[top:end]=color
    h[:,-1]=-41.
    h[:,0]=west
    h[-1]=south
    condition(h,trail,water,banks)
    carve(h,trail,water,banks)
    # On the eastern bend, deep road cuts on both sides of the gorge
    # would otherwise leave three bars across the alpine river. Reapply
    # its original longitudinal profile clear of the graded abutments.
    x=(np.arange(NX,dtype='f')*4.+W)[None,:]
    z=(np.arange(NZ,dtype='f')*4.+N)[:,None]
    clear=fade(38.,61.,trail.astype('f')*.25)
    clear*=fade(11920.,11981.,x)*fade(12552.,12484.,x)
    clear*=fade(-2376.,-2317.,z)*fade(-1952.,-2008.,z)
    clear*=fade(254.,141.,banks.astype('f'))
    h[:]=mix(h,np.minimum(channel,h),clear)
    for knots in RIVERS:
        x,z,y,_=trace(knots).T
        riverbed=sample(h,(x-W)*.25,(z-N)*.25)
        assert np.all(riverbed[y>SEA]<y[y>SEA]),"obstructed river"
    assert np.array_equal(h[:,0],west) and np.array_equal(h[-1],south)
    assert np.isfinite(h).all()
    print('alpine survey',h.shape,'range',round(float(h.min()),2),round(float(h.max()),2))
    print('Road kilometres',round(len(ways)/1000,2),'plus three bridges')
    verify(h,trail,water,meta)
    DEST.mkdir(exist_ok=True)
    lo=[]
    for z in range(0,NZ-1,64):
        for x in range(0,NX-1,64):
            block=h[z:z+65,x:x+65]
            pool=water[z:z+65,x:x+65]
            flooded=pool>block-.31
            lo.extend((block.min(),block.max(),float(np.any(flooded))))
    with (DEST/'alps.staging').open('wb') as f:
        h.astype('<f4').tofile(f)
        trail.tofile(f)
    with (DEST/'paint.staging').open('wb') as f:
        np.asarray(lo,dtype='<f4').tofile(f)
        for field in [ink,water.astype('<f4'),banks]:
            packed=zlib.compress(field.tobytes(),5)
            f.write(struct.pack('<I',len(packed)))
            f.write(packed)
    (DEST/'roads.staging').write_text(json.dumps(meta,separators=(',',':')),encoding='utf-8')
    for name in ['paint.land','alps.land','roads.trail']:
        (DEST/name).with_suffix('.staging').replace(DEST/name)
    print('Survey bytes',sum((DEST/q).stat().st_size for q in ('roads.trail','paint.land','alps.land')))

def verify(h,trail,water,meta):
    for n,pad in enumerate(PADS):
        x,z,w,d,y=pad
        patch=h[(z-d-N-4)//4:(z+d-N+8)//4,(x-w-W-4)//4:(x+w-W+8)//4]
        assert abs(patch-y).max()<.001,'pad %d'%(n+1)
    for road in meta['roads']:
        x,y,z=np.array(road['points']).T
        high=sample(h,(x-W)*.25,(z-N)*.25)
        grade=abs(np.diff(high))/np.maximum(.01,np.hypot(np.diff(x),np.diff(z)))
        gap=abs(high-y)
        k=grade.argmax()
        i=gap.argmax()
        print('%10s'%road['id'],'grade %.3f at %d,%d. fit %.3f at %d,%d'%(grade[k],x[k],z[k],gap[i],x[i],z[i]))
    level=water>h
    print('Wet surface %.3f km²'%(np.count_nonzero(level)*16e-6))
    for x,z in ((11872,-1088),(4160,-2320),(10016,-1944),(9872,-1516)):
        i,j=(z-N)//4,(x-W)//4
        print(x,z,'grade %.2f pool %.2f'%(h[i,j],water[i,j]))
    sx,sz=np.gradient(h,4.)
    print('gradient',np.round(np.percentile(np.hypot(sx,sz),[25,50,75,95,99,100]),3))

if __name__=='__main__':
    make()
