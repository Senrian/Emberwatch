"""Chengwan, the delta and the South Sea. One continuous metre grid.
Run tools/borderlands.py first and supply its 3DEP cache here too.
Only four-metre elevations, road offsets and the field atlas ship.
"""
from pathlib import Path
import json, sys
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from borderlands import fade
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'east29'
OLD=ROOT/'assets'/'highroad'
N=2049
NX=3585
OUT.mkdir(exist_ok=True)
# Each entry is centre, half-width, half-depth, ground. Store buildings
# inside these extents only. The shoreline is carved after grading.
PADS=[
 (4800,160,144,121,71.),    # tea terraces
 (5096,1152,235,256,2.5),  # canal village
 (5952,1440,331,608,2.5),  # paddy panorama
 (5408,2096,173,140,2.5),  # reed wharf
 (7008,1440,729,623,2.5),  # Chengwan centre
 (7008,252,215,157,8.),    # lake station
 (6000,-304,123,91,54.),   # reservoir
 (8896,1440,285,234,5.),   # industrial estate
 (9136,2368,286,197,2.5),  # freight docks
 (9360,3008,136,116,9.),   # wind cape
 (8456,232,185,163,14.),   # citrus terraces
 (2144,4800,152,114,6.),   # south bridgehead
 (2784,5088,220,178,3.),   # old ferry / arcades
 (3600,5280,161,110,2.),   # fish market
 (5120,5440,146,136,9.),   # south hill lane
 (6928,4880,245,164,2.5),  # palm beach
 (8464,5032,180,134,3.),   # south coast
 (9008,4256,109,101,15.),  # lighthouse
 (4260,5336,60,42,3.),
 (7560,5024,126,78,2.5),
 (10112,1440,232,181,28.), # Jinjiang river town
 (11360,1440,244,188,12.), # silkworm co-op
 (12560,1440,244,247,16.), # porcelain district
 (10112,120,154,167,105.), # pine pass
 (11664,-264,156,147,186.), # observatory
 (12832,784,152,130,54.), # hot spring
 (13568,3016,146,187,31.), # climbing kiln
 (12416,5136,215,141,3.), # tidal port
 (11136,4768,163,134,4.)]
# Bridges have continuous decks with boat clearance. Each span starts on a
# level abutment and continues the same centre line at the far side.
# x1,z1,x2,z2,ground at each end, deck lift, full width, pier spacing.
BRIDGES=[
 (5456,1152,5616,1152,2.5,2.5,2.6,12,32),
 (7008,464,7008,776,2.5,2.5,7.5,17,52),
 (7744,1440,8064,1440,2.5,2.5,7.,17,53),
 (2144,3712,2144,4640,8.,6.,22.,13,72),
 (3840,5336,4208,5336,3.,3.,7.,12,46),
 (5464,5112,6344,5112,4.,4.,20.,14,68),
 (7576,5024,8136,5024,3.,3.,11.,13,56),
 (9008,3296,9008,4096,11.,15.,15.,13,64),
 (13040,4064,13040,4500,9.,6.,11.,13,54)]
# Road family: town connector, two-lane rural, coast with red cycle strip,
# divided boulevard. Smooth centre lines sampled at one metre, no runtime
# splines in the rider or vehicle code.
LINKS=[
 ('east',0,[(3656,820,23),(3764,812,24),(3892,817,29),(4096,828,52),
   (4260,856,49),(4416,948,32),(4656,1108,7),(4800,1152,2.5),(5096,1152,2.5),(5352,1152,2.5),(5456,1152,2.5)]),
 ('grain',0,[(5616,1152,2.5),(5952,1152,2.5),(6336,1152,2.5)]),
 ('tea',1,[(4416,948,32),(4556,747,45),(4752,682,54),(4860,476,58),
    (4800,278,71),(4800,160,71),(4848,-104,78),(5136,-248,87),(5532,-132,66),(6000,-304,54)]),
 ('lake',1,[(6000,-304,54),(6288,-300,58),(6536,-161,26),(6692,122,19),
    (6880,252,8),(7008,252,8),(7232,173,12),(7652,0,23),(7996,92,24),(8456,232,14)]),
 ('embank',1,[(5096,948,2.5),(5096,1152,2.5),(5212,1456,4.),
    (5168,1748,8),(5276,2012,2.5),(5408,2096,2.5),(5496,2096,2.5)]),
 ('seeds',1,[(5952,888,2.5),(5952,1152,2.5),(5952,1440,2.5),(5952,1920,2.5)]),
 ('combine',1,[(5680,1440,2.5),(5952,1440,2.5),(6336,1440,2.5)]),
 ('ferry',1,[(5952,1920,2.5),(6150,1984,2.5),(6336,2016,2.5)]),
 ('station',3,[(7008,252,8),(7008,413,2.5),(7008,464,2.5)]),
 ('north',3,[(7008,776,2.5),(7008,864,2.5)]),
 ('west_bank',3,[(7680,1440,2.5),(7744,1440,2.5)]),
 ('river',3,[(8064,1440,2.5),(8264,1440,2.5),(8584,1440,5),(8896,1440,5),(9192,1440,5)]),
 ('citrus',1,[(8456,232,14),(8592,460,12),(8732,788,18),(8880,1078,9),(8896,1268,5),(8896,1440,5)]),
 ('harbour',0,[(8896,1440,5),(8894,1700,5),(9088,1992,4),(9136,2216,2.5),(9136,2368,2.5),
    (9272,2636,6),(9360,2896,9),(9360,3008,9)]),
 ('wind',2,[(9360,3008,9),(9132,3104,15),(9008,3220,11),(9008,3296,11)]),
 ('chord',0,[(2016,3524,15),(2112,3576,9),(2144,3640,8),(2144,3712,8)]),
 ('south',2,[(2144,4640,6),(2144,4800,6),(2288,5008,9),(2556,5092,3),(2784,5088,3),
    (3196,5172,14),(3424,5280,2),(3600,5280,2),(3734,5336,3),(3840,5336,3)]),
 ('bay',1,[(2144,4800,6),(1884,5168,16),(1952,5372,6),(2304,5576,4),
    (2632,5512,12),(2784,5376,5),(2784,5088,3)]),
 ('reef',2,[(4208,5336,3),(4304,5336,3),(4488,5444,7),(4688,5504,4),(4940,5472,8),
    (5120,5440,9),(5248,5216,15),(5352,5112,4),(5464,5112,4)]),
 ('palm',2,[(6344,5112,4),(6484,5112,4),(6700,4992,2.5),(6840,4880,2.5),
    (6928,4880,2.5),(7140,4880,2.5),(7336,4984,4),(7464,5024,3),(7576,5024,3)]),
 ('cove',1,[(6484,5112,4),(6628,5456,9),(6916,5608,5),(7192,5556,6),(7328,5292,16),(7464,5024,3)]),
 ('light',2,[(8136,5024,3),(8384,5024,3),(8464,5032,3),(8752,4800,16),(8952,4556,19),
    (9008,4256,15),(9008,4096,15)]),
 ('silk',0,[(9192,1440,5),(9380,1440,5),(9780,1440,24),(10112,1440,28),(10400,1440,28),
    (10808,1440,12),(11360,1440,12),(11800,1440,12),(12168,1440,16),(12560,1440,16),(12800,1440,16)]),
 ('serow',0,[(10112,1440,28),(10112,1232,28),(10064,1000,51),(9880,776,78),(9924,578,95),
    (10112,332,105),(10112,120,105),(10112,-68,105),(10282,-240,118),(10512,-136,139),
    (10744,-94,152),(11052,-356,178),(11322,-294,186),(11480,-264,186),(11664,-264,186),
    (11836,-264,186),(12040,-144,169),(12272,36,141),(12640,172,110),(12828,438,75),
    (12832,637,54),(12832,784,54),(12832,942,54),(12600,1056,30),(12560,1208,16),(12560,1440,16)]),
 ('kiln',0,[(12560,1440,16),(12560,1680,16),(12652,1935,28),(13080,2064,63),
    (13234,2300,71),(13496,2464,53),(13568,2760,31),(13568,3016,31),(13568,3240,31),
    (13454,3522,22),(13100,3764,13),(13040,3920,9),(13040,4064,9)]),
 ('oyster',0,[(13040,4500,6),(13040,4676,6),(12808,4976,11),(12656,5104,3),(12536,5136,3),
    (12416,5136,3),(12212,5136,3),(11980,5280,14),(11652,5054,21),(11420,4774,4),
    (11292,4768,4),(11136,4768,4),(10944,4768,4)])]
# Southern coves are elongated basalt islands. Main islands merge under
# the roads. The minor skerries give parallax when sailing along the coast.
ISLANDS=[
 (2172,5080,471,531,79), (2464,5220,506,355,63), (2812,5128,453,324,41),
 (3160,5168,487,236,68), (3528,5276,332,227,37),(3796,5336,86,91,18),
 (4270,5336,103,117,21),(4544,5408,332,216,27),(4792,5416,236,192,18),
 (5112,5328,296,295,116),(5360,5152,155,163,23),
 (6488,5140,227,251,26),(6784,5216,400,399,43),(6940,5004,358,215,23),
 (6984,5372,380,336,136),(7220,5272,317,357,50),(7440,5032,174,125,28),
 (8280,5024,206,165,29),(8480,4984,247,241,40),(8724,4812,292,245,61),
 (8928,4480,187,342,67),(9000,4212,156,214,77),
 (730,5371,171,197,62),(1416,4976,102,187,49),(1600,6064,228,314,98),
 (2212,6317,460,184,73),(3074,6076,334,271,105),(3736,6316,150,108,38),
 (4048,5728,244,63,32),(4592,4576,201,304,94),(5128,6316,274,262,67),
 (5596,4688,174,129,28),(6280,3904,358,174,41),(6912,3428,192,280,91),
 (7416,4336,123,162,43),(8388,5604,174,256,41),(7532,6356,244,204,62),
 (8604,6432,347,147,51),(9508,5528,340,212,69),(9552,4396,328,82,46)]
# Geometry used by both the survey and kerb/bridge constructors.
def sample_paths():
    lines=[]
    samples=[]
    for name,kind,nodes in LINKS:
        p=np.asarray(nodes,dtype=np.float64)
        t=np.r_[0,np.cumsum(np.hypot(*np.diff(p[:,:2],axis=0).T))]
        q=np.linspace(0,t[-1],int(np.ceil(t[-1]))+1)
        line=CubicSpline(t,p[:,:2],bc_type="natural")(q)
        y=PchipInterpolator(t,p[:,2])(q)
        dist=np.r_[0,np.cumsum(np.hypot(*np.diff(line,axis=0).T))]
        d=np.gradient(line,axis=0)
        d/=np.hypot(*d.T)[:,None]
        samples.append(np.column_stack((line,y,d,np.full(len(d),kind),dist)))
        keep=np.r_[np.arange(0,len(q)-1,4),len(q)-1]
        lines.append(dict(id=name,kind=kind,points=np.round(np.column_stack((line[:,0],y,line[:,1]))[keep],3).tolist()))
    (OUT/"roads.trail").write_text(json.dumps(dict(roads=lines,bridges=BRIDGES,pads=PADS),separators=(',',':')))
    points=np.concatenate(samples).astype('f')
    print("Road length %.2f km (plus %.2f km bridges and 32.448 km city)"%(
        len(points)/1000,sum(np.hypot(a-c,b-d) for a,b,c,d,*_ in BRIDGES)/1000))
    return (points,cKDTree(points[:,:2]))

def square(x,z,a,b,dx,dz):
    return np.hypot(np.maximum(abs(x-a)-dx,0),np.maximum(abs(z-b)-dz,0))

def paved(x,z,h,paths):
    # Only search to the grading distance. Nearest on the curve + dot
    # with tangent gives sub-pixel precision without a high-res stencil.
    pts,tree=paths
    q=np.stack((x,z),axis=-1)
    d,i=tree.query(q,distance_upper_bound=153)
    d=d.astype('f')
    a,b,y,u,v,k,s=np.moveaxis(pts[i%len(pts)],2,0)
    along=(x-a)*u+(z-b)*v
    border=(z-b)*u-(x-a)*v
    bd=np.where(np.abs(along)>1.08,d*np.sign(border+.00001),border)
    # Offset computed on the projected tangent preserves road width
    # across bends. The radius beyond a junction uses its exact endpoint.
    width=np.choose(k.astype('i'),[5.,3.2,5.2,7.]).astype('f')
    dist=np.where(abs(along)>1.08,d,np.abs(border))
    rise=np.minimum(104.,np.abs(h-y)*2.6+14.)
    weight=fade(width+rise+7.,width+5.8,dist)
    h+=(y-h)*weight
    for x1,z1,x2,z2,y1,y2,lift,w,step in BRIDGES:
        for a0,b0,c0 in ((x1,z1,y1),(x2,z2,y2)):
            if b0<z[0,0]-94 or b0>z[-1,0]+94:continue
            radius=np.hypot(x-a0,z-b0)
            r=fade(max(46.,w*3.2),w*.5+5,radius)
            h+=(c0-h)*r
        if z1>z[-1,0]+110 or z2<z[0,0]-110:continue
        length=np.hypot(x2-x1,z2-z1)
        axis=((x-x1)*(x2-x1)+(z-z1)*(z2-z1))/length
        cross=abs((x-x1)*(z2-z1)-(z-z1)*(x2-x1))/length
        end=np.minimum(axis,length-axis)
        # Cut a drainage gap below bridge abutments, including the four
        # terrain pixels beyond either guardrail. Never raise the riverbed.
        t=np.clip(axis/length,0.,1.)
        deck=y1+(y2-y1)*t+lift*fade(0.,1.,1.-abs(t*2-1.))
        desired=deck-fade(0.,22.,end)*(1.7+2.3*fade(17.,74.,end))
        blend=fade(w*.5+64.,w*.5+5.3,cross)*fade(0.,5.,end)
        h+=np.minimum(0.,desired-h)*blend
    # x = signed cross-track m / 8; y = road class; zw = continuous
    # cosine/sine of the 12 m paint repeat, so bilinear samples wrap.
    ink=np.zeros(h.shape+(4,),dtype='u1')
    good=(dist<width+12.)&(abs(along)<3.1)
    ink[...,0]=np.where(dist<width+19.,np.clip(bd*8+128.5,1,255),0)
    ink[...,1]=np.where(good,k*48+64,0)
    phase=(s+along)*(np.pi/6)
    ink[...,2]=np.where(good,128+126*np.cos(phase),128)
    ink[...,3]=np.where(good,128+126*np.sin(phase),128)
    return np.clip(dist*4+.5,0,255).astype('u1'),ink

def approach(paths):
    # Small patches leave the old survey reproducible, including its
    # survey-based reforestation. Bake the same road mouth on both banks.
    import struct
    p=OLD/"cordillera.land"
    h=np.memmap(p,dtype='<f4',mode='r',shape=(N,N))
    old=np.memmap(p,dtype='u1',mode='r',shape=(N,N),offset=N*N*4)
    edge=h[:,-1].copy()
    with (OUT/'approach.land').open('wb') as f:
        for left,top,w,l in ((3560,692,135,92),(1888,3396,107,121)):
            x,z=np.meshgrid(np.arange(w,dtype='f')*4+left,np.arange(l,dtype='f')*4+top)
            v=np.s_[1024+top//4:1024+top//4+l,1024+left//4:1024+left//4+w]
            q=h[v].copy()
            trail,ink=paved(x,z,q,paths)
            f.write(struct.pack('<4i',left,top,w,l))
            q.astype('<f4').tofile(f)
            np.minimum(trail,old[v]).tofile(f)
            if left+w*4==4100:edge[1024+top//4:1024+top//4+l]=q[:,-1]
    return edge,h[-1,:].copy()

def pick(field,u,v):
    return map_coordinates(field,[v,u],order=1,mode='reflect',prefilter=False)

def sculpt(x,z,dem,scree,noise):
    # Low hills in tea country and a separate ridge chain beyond the dam.
    # Resample measured, non-periodic strata in two different orientations.
    a=pick(dem,1120+x*.223-z*.12,290+z*.223+x*.12)
    b=pick(scree,x*.146+z*.287,2112+z*.146-x*.287)
    c=pick(scree,-188+x*.374+z*.61,714+z*.374-x*.61)
    def clouds(scale):
        return pick(noise,130+x/scale,260+z/scale)
    warp=clouds(141)*.74+clouds(68)*.45+clouds(28)*.15+clouds(10)*.048
    chop=clouds(64)*.42+clouds(29)*.22+clouds(7)*.069
    high=fade(522,-844,z+warp*155)
    shoulder=fade(5928,4110,x+112*warp)*fade(1472,128,z)
    upland=fade(8480,9856,x)*fade(2512,192,z+warp*194)
    hills=high*.84+shoulder*.76+upland*.8
    rock=15*np.tanh(a*.0032)+.74*b+.31*c
    h=4.7+2.2*warp+.13*rock+1.9*chop+high*7.4
    h+=hills*(85+45*np.tanh(a*.0029)+17*warp+rock)+high**3*(89+2*rock)
    h+=fade(4440,4096,x)*fade(1304,340,z)*38.
    # Tidal mud to the west, the city and river delta, then the freight peninsula.
    coast=2176.+95*np.sin(x*.0059)-56*np.cos(x*.0148)+64*warp
    coast+=830*fade(8330.,9250.,x)+124*fade(5840.,4960.,x)
    coast-=1120*fade(5096,4088,x)
    cape=np.hypot((x-9260)*.81,z-2816)
    shelf=np.maximum(coast-z,535-cape)
    shelf+=19*chop
    h=-36+fade(-186.,94.,shelf)*(36+h)
    h+=np.clip(1-abs(shelf)*.008,0,1)*(chop+b*.11)
    # Salt-weathered islands cut into multiple scales of measured relief.
    q=np.full_like(h,-80.)
    for X,Z,W,L,Y in ISLANDS:
        if Z-L*1.85>z[-1,0] or Z+L*1.85<z[0,0]:continue
        t=np.hypot((x-X)/W,(z-Z)/L)
        d=t-.11*warp-.103*chop
        profile=fade(1.12,.88,d)*9+fade(.99,.12,d)*(Y-4)+fade(1.46,1.04,d)*29-37.
        profile+=fade(1.32,.52,d)*(warp*5.+chop*4.+rock*.74)*min(Y*.021,1.41)
        q=np.maximum(q,profile)
    h=np.maximum(h,q)
    h+=fade(-15,-34,h)*(warp*3+chop*2.5)
    # Water level -8. The steep, reinforced bank on the city side gives
    # way to a wild, wooded bank on the far side.
    thalweg=7904+76*np.sin((z-1440)*.0051)+42*warp
    river=np.abs(x-thalweg)-(64.+34*fade(500,2392,z))
    river=np.maximum(river,np.maximum(262-z,z-2580))
    branch=np.maximum(np.abs(z-612-52*np.sin(x*.00445)-24*warp)-67,
                      np.maximum(5072-x,x-7952))
    canal=np.maximum(np.abs(x-5540-13*np.sin(z*.008)-8*warp)-24,np.maximum(601-z,z-2490))
    lake=np.hypot((x-6430)*.66,(z-154)*1.12)-243-56*warp
    dam=np.hypot((x-5870)*.56,z+634)-194-42*warp
    mud=np.minimum.reduce([river,branch,canal,lake,dam])
    h=np.minimum(h,-23+fade(-18.,86.,mud)*(45+high*82)+np.maximum(mud-68,0)*.57)
    h=np.minimum(h,-7.6+np.maximum(mud,-39)*.35+np.clip(mud*.0016,0,2.)*np.maximum(h,0))
    h=np.maximum(h,-38+warp*3)
    # Inland folded ridges and alluvial shelves in the new prefecture.
    # Two headlands cradle a deep, navigable cove. A narrow tidal inlet
    # extends east from its head under the ninth road bridge.
    if x[0,-1]>9300:
        limit=13902+104*np.sin(z*.0034)+102*warp+53*chop
        flank=fade(9332.,10200.,x)
        bay=11840+510*np.sin((z-2485)*.002)+179*warp
        coastal=3200+445*fade(9500.,10480.,x)+760*fade(11900.,13230.,x)
        coastal+=144*np.sin(x*.0038)+93*warp+41*chop
        peninsula=5488+88*np.sin(x*.0067)+138*warp
        shore=np.maximum(coastal-z,np.minimum.reduce([peninsula-z,x-10604-159*warp,z-4480-154*warp]))
        shore=np.minimum(shore,np.maximum(x-bay,3570+100*warp-z))
        shore=np.minimum(shore,limit-x)
        # Western fishermen's peninsula joins the mainland across the
        # orchard causeway to the east. The channel flows out to sea.
        arm=np.minimum.reduce([peninsula-z,x-10644-130*warp,z-4528-115*warp,13444+188*warp-x])
        shore=np.maximum(shore,arm)
        inlet=np.maximum(np.abs(z-4280-58*np.sin((x-13040)*.0052)-51*warp)-139,11832-x)
        inlet=np.minimum(inlet,np.maximum(4250-z,13413-x))
        shore=np.minimum(shore,inlet)
        relief=pick(dem,x*.086+z*.214-300,4088.-x*.17+z*.143)
        crinkle=pick(scree,x*.314-z*.199,1200+z*.314+x*.199)
        backbone=fade(1260.,-930.,z+241*warp)
        crease=fade(491.,83.,np.abs(x-12830+255*np.sin(z*.0036)+110*warp))*fade(1400,2610,z)
        spine=fade(4926.,3144.,z)*(.42+.58*backbone)
        plain=1.-.92*fade(870.,191.,abs(z-1440+111*warp))
        rock_y=91+29*warp+rock*.69+crinkle*.81+65*np.tanh(relief*.00236)
        m=13+3*warp+3*chop+plain*(spine*rock_y+backbone*(144+rock*.76+47*warp)+crease*(70+.94*rock_y))
        m+=fade(4380,5030,z)*(.21*rock_y+21*chop)
        m=-35+fade(-175.,161.,shore)*(m+35)
        m+=fade(-12.,-34.,m)*(warp*2+chop*2.3)
        pool=np.hypot((x-10988)*.67,(z-2120)*.86)-249-92*warp
        valley=np.maximum(abs(x-10703-152*np.sin(.0032*z)-81*warp)-46,np.maximum(1918-z,z-3854))
        flow=np.minimum(pool,valley)
        m=np.minimum(m,-8+np.maximum(flow,-98)*.295+np.maximum(m,0)*fade(49.,235.,flow))
        h+=flank*(m-h)
    for X,Z,W,L,Y in PADS:
        if Z-L-248>z[-1,0] or Z+L+248<z[0,0]:continue
        d=square(x,z,X,Z,W,L)
        if X>9800:
            # Eroded shoulders of the terraces. Do not warp the occupied
            # core, which is also the foundation footprint in the game.
            d=np.maximum(0.,d-(39+23*warp+24*chop)*fade(.0,88.,d))
        r=fade(np.minimum(np.abs(h-Y)*2.45+43.,198.),0,d)
        h+=r*(Y-h)
    # Dredged basin, opening westwards into the river. The last four
    # metres are a retaining wall; freight traffic stays on the east quay.
    if z[0,0] < 2668 and z[-1,0] > 2076:
        edge=abs(z-2368.)
        width=190.+42.*fade(8840.,8520.,x)
        d=np.maximum(edge-width,8316.-x)
        trench=-22.-4.*fade(8880.,8440.,x)+1.4*chop
        weight=fade(63.,0.,d)*fade(8876.,8872.,x)
        h+=weight*np.minimum(0.,trench-h)
    if z[-1,0]>=4430:
        # Typhoon shelter, steps down to the oyster beds, and a shallow
        # crescent behind the outer spit. Preserve actual navigable water.
        port=np.maximum(5244-z,np.abs(x-12416)-121-(z-5244)*.44)
        port=np.maximum(port,11800-x)
        cove=np.maximum(4872-z,np.abs(x-11144)-91-(z-4872)*.39)
        cove=np.maximum(cove,x-11748)
        d=np.minimum(port,cove)
        shore=-19+chop+fade(98.,.0,z-5244)*.88
        h+=fade(8.,-.5,d)*np.minimum(.0,shore-h)
        # Extend each basin past the local surf. Keep the far outcrops.
    return h.astype('f')
def chart(h,trail):
    # 8 metre atlas with hillshade, aerial relief and bathymetry.
    q=h[::2,::2]
    dz,dx=np.gradient(q,8)
    shake=np.clip((dz*1.8+dx)*.54,-.34,.32)
    out=np.empty(q.shape+(3,),dtype='f')
    cut=[-50,-25,-12,-8,-7,0,24,75,185,410]
    colours=np.array([(17,41,58),(25,61,78),(36,89,102),(73,123,128),
                      (154,157,127),(101,128,103),(72,101,84),(94,113,90),
                      (152,149,122),(192,180,157)])
    for j in range(3):out[:,:,j]=np.interp(q,cut,colours[:,j])*(1+shake)
    weight=fade(39.,5.,trail[::2,::2].astype('f'))[:,:,None]
    out+=(np.asarray([232.,212.,149.])-out)*weight
    out[0:640,:512]=[15,30,38]
    out[:-1,:-1].clip(0,255).astype('u1').tofile(OUT/'estuary.land')

def survey(filename):
    dem=np.load(filename).astype('f')
    dem-=dem.mean()
    scree=dem-gaussian_filter(dem,8.5)
    dem=gaussian_filter(dem,14)
    noise=gaussian_filter(np.random.default_rng(73294).standard_normal((940,1632),dtype='f'),.68)
    noise/=noise.std()
    paths=sample_paths()
    edge,coast=approach(paths)
    s=(N,NX)
    h=np.full(s,-38.,dtype='<f4')
    trail=np.full(s,255,dtype='u1')
    ink=np.zeros(s+(4,),dtype='u1')
    for row in range(0,N,64):
        end=min(N,row+64)
        col=1024 if row<1280 else 0
        x,z=np.meshgrid(np.arange(col,NX,dtype='f')*4,np.arange(row,end,dtype='f')*4-1024)
        f=sculpt(x,z,dem,scree,noise)
        old=coast[np.minimum(x/4+1024,2048).astype('i')]
        north=edge[np.minimum(z/4+1024,2048).astype('i')]
        f+=(old-f)*fade(4336,4096,z)*(x<=4096)
        f+=(north-f)*fade(4372,4096,x)*(x>=4096)*fade(4336,4096,z)
        r,color=paved(x,z,f,paths)
        if row<1280:f[:,0]=edge[768+row:768+end]
        if row==1280:f[0,:1025]=coast[1024:]
        h[row:end,col:]=f
        trail[row:end,col:]=r
        ink[row:end,col:]=color
    # No deck may be buried inside a bank even at the outer edge.
    for a,b,c,d,y,v,u,w,*_ in BRIDGES:
        length=np.hypot(c-a,d-b)
        t=np.linspace(0,1,int(length)+1)
        arch=y+(v-y)*t+u*fade(0.,1.,1.-abs(t*2-1.))
        for offset in np.linspace(-w*.5,w*.5,9):
            x=a+(c-a)*t+(d-b)*offset/length
            z=b+(d-b)*t-(c-a)*offset/length
            keep=(x>=4096)|(z>=4096)
            covered=pick(h,x[keep]*.25,(z[keep]+1024)*.25)-arch[keep]
            assert covered.max()<.02,(a,b,offset,covered.max())
    assert np.allclose(h[:1281,1024],edge[768:])
    assert np.allclose(h[1280,:1025],coast[1024:])
    lo=[]
    for row in range(32):
        for col in range((NX-1)//64):
            patch=h[row*64:row*64+65,col*64:col*64+65]
            lo.extend([float(patch.min()),float(patch.max())])
    with (OUT/'delta.land').open('wb') as f:
        np.array(lo,dtype='<f4').tofile(f)
        (h*.25).astype('<f4').tofile(f)
        trail.tofile(f)
        ink.tofile(f)
    chart(h,trail)
    print('elevation %.2f to %.2f m, joins exact'%(h.min(),h.max()))
    # Numerical check for a vehicle crossing every new road, using the
    # same interpolation as navigation. Do not ship a ramp that ends in air.
    for k,kind,_ in LINKS:
        pts=next(a["points"] for a in json.loads((OUT/"roads.trail").read_text())["roads"] if a["id"]==k)
        x,y,z=np.array(pts).T
        keep=(x>=4096)|(z>=4096)
        if not keep.any():continue
        a=pick(h,x[keep]*.25,(z[keep]+1024)*.25)
        b=np.abs(a-y[keep])
        print("%s error %.2f at (%.0f,%.0f) grade %.3f"%(k,b.max(),x[keep][b.argmax()],z[keep][b.argmax()],np.max(np.abs(np.diff(a))/np.maximum(.01,np.hypot(np.diff(x[keep]),np.diff(z[keep]))))))
if __name__=="__main__":
    survey(sys.argv[1])
