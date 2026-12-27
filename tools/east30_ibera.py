"""Ibera. Independent 4 m survey of the southwestern peninsula.
Coordinates and elevations refer to the same world metres as the Marches.
"""
from pathlib import Path
import json
import math
import struct
import zlib
import numpy as np
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter,map_coordinates,distance_transform_edt
from east30_marches import ASSETS,fade,mix,box,trace
from east30_ibera_relief import weather

DEST=ASSETS/'east30_ibera'
W,E,N,S=-4096,0,4096,7168
NX,NZ=(E-W)//4+1,(S-N)//4+1
SEA=-8.
PADS=[
    (-2936,4936,156,113,2.0),(-3296,5920,147,112,23.),
    (-1984,4936,145,114,95.),(-1200,5264,142,110,45.),
    (-768,6128,151,117,2.0),
]
VERTICAL=[1,4]
AIR=[(-1112,6608,232,30,2.6),(-994,6556,41,25,2.6)]
SUMMIT=(-2104,4544,12,12,266.)
DOME=(-3648,6080)
STOPS=[(-2936,4712),(-480,6128)]
SAILING=[(-1664,3744),(-1736,3968),(-2184,4184),(-2784,4384),(-2936,4512),(-2936,4712)]
# Road alignment, deck, lift, footprint, support spacing.
BRIDGES=[
    (-2544,6320,-1584,6320,32.,32.,12.4,13.,80.),
    (-1648,5040,-1536,5152,81.,63.,.676,12.,39.6),
    (-3296,5472,-3296,5680,34.,31.5,3.6,12.,52.)
]
LINKS={
'port':[
    (-3296,5472,34),(-3296,5396,36),(-3392,5224,22),(-3384,5096,16),
    (-3256,4960,9),(-3160,4936,3),(-3116,4936,2),(-2936,4936,2),(-2760,4936,2),
    (-2664,4936,10),(-2528,4848,26),(-2436,4864,36),(-2360,4960,48),
    (-2432,5100,62),(-2400,5168,68),(-2316,5160,75),(-2208,4976,92),(-2160,4936,95),
    (-1984,4936,95),(-1816,4936,95),(-1744,4952,91),(-1648,5040,81)],
'oasis':[
    (-1536,5152,63),(-1456,5232,52),(-1364,5264,45),(-1200,5264,45),
    (-1036,5264,45),(-964,5264,49),(-856,5176,61),(-732,5196,68),
    (-680,5344,56),(-756,5508,39),(-664,5648,23),(-568,5704,14),
    (-608,5824,8),(-744,5880,5),(-768,5944,2),(-768,6128,2),
    (-768,6268,2),(-808,6336,2),(-920,6384,2.4),(-994,6384,2.6),
    (-1116,6384,6),(-1288,6432,17),(-1432,6352,28),(-1484,6320,31),(-1584,6320,32)],
'headland':[
    (-2544,6320,32),(-2664,6320,31),(-2808,6432,24),(-2896,6576,14),(-3024,6624,9),
    (-3152,6528,12),(-3088,6384,19),(-3128,6264,27),(-3264,6192,27),
    (-3296,6120,23),(-3296,5920,23),(-3296,5796,23),(-3296,5740,26),(-3296,5680,31.5)],
'air':[
    (-994,6384,2.6),(-994,6472,2.6),(-994,6532,2.6)]
}
# Source, shelf lagoons, open estuary. End knots outside the beach.
RIVERS=[
    [(-1432,4536,148.,4.1),(-1572,4620,119.,4.7),(-1504,4756,84.,6.3),
     (-1564,4868,63.,8.),(-1516,4984,42.,9.),(-1592,5096,27.,12.),
     (-1728,5164,18.,14.),(-1696,5264,9.,17.),(-1776,5392,5.,21.),
     (-1904,5480,4.,23.),(-1860,5576,1.,19.),(-1992,5672,-3.8,25.),
     (-2000,5752,-8.,37.),(-2104,5856,-8.,57.)],
    [(-2776,5176,158.,4.),(-2704,5336,130.,5.),(-2808,5376,101.,5.8),
     (-2920,5336,83.,6.),(-3032,5376,59.,7.7),(-3072,5496,31.,9.),
     (-3152,5556,17.,13.),(-3296,5576,7.,18.),(-3424,5644,2.,16.),
     (-3512,5628,-2.,19.),(-3608,5580,-5.,25.),(-3728,5640,-8.,37.),
     (-3856,5704,-8.,66.)]
]

def routes():
    records=[]
    pieces=[]
    for name,knots in LINKS.items():
        data=trace(knots)
        path=data[:,:2]
        u=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
        tangents=np.gradient(path,axis=0)
        tangents/=np.linalg.norm(tangents,axis=1)[:,None]
        ids=np.r_[np.arange(0,len(path)-1,4),len(path)-1]
        records.append(dict(id=name,kind=0,points=data[ids][:,[0,2,1]].round(4).tolist()))
        pieces.append(np.column_stack([data,tangents,u]))
    report=dict(pads=PADS,vertical=VERTICAL,bridges=BRIDGES,roads=records,
                air=AIR,summit=SUMMIT,cave=DOME,ports=STOPS)
    all_data=np.concatenate(pieces)
    return report,(all_data,cKDTree(all_data[:,:2]))

def nearest(x,z,pack,width=840.):
    points,index=pack
    dist,which=index.query(np.stack([x.ravel(),z.ravel()],axis=1),distance_upper_bound=width)
    nearest=points[which%len(points)].reshape((*x.shape,-1)).astype('f')
    return dist.reshape(x.shape).astype('f'),np.moveaxis(nearest,2,0)

def field_noise(x,z,rng,span):
    a=rng.standard_normal((int((S-N)/span)+35,int((E-W)/span)+35),dtype='f')
    return map_coordinates(a,[(z-N)/span+17.,(x-W)/span+17.],order=3,mode='reflect')

def ellipse(x,z,a,b,u,v,angle=.0):
    dx=x-a
    dz=z-b
    c,s=math.cos(angle),math.sin(angle)
    return (1.-np.hypot((dx*c+dz*s)/u,(-dx*s+dz*c)/v))*min(u,v)

def merge(a,b,m):
    q=np.clip(.5+.5*(a-b)/m,.0,1.)
    return b+q*(a-b)+m*q*(1.-q)

def coastline(x,z,dust,broad,wind):
    # Independent coves cut into both shoulders. Positive means land.
    u=x+13.4*wind+19.6*broad
    v=z+11.9*dust-14.4*wind
    body=ellipse(u,v,-3032.,5584.,752.,1220.,.187)
    for shape in [
        (-2072.,5064.,1312.,741.,-.139),(-1096.,5552.,692.,1056.,-.394),
        (-1040.,6192.,614.,739.,.168),(-3016.,6384.,482.,516.,-.336),
        (-3384.,6152.,409.,376.,.17),(-2240.,4680.,391.,460.,-.603),
        (-1616.,4592.,519.,312.,.11),(-3536.,5192.,319.,403.,-.26),
        (-2776.,6168.,509.,432.,-.036),(-1304.,6288.,396.,514.,-.39),
        (-752.,6456.,394.,368.,-.31)
    ]:body=merge(body,ellipse(u,v,*shape),93.)
    for bay in [
        (-2088.,6512.,619.,881.,.019),(-2152.,6000.,362.,497.,-.237),
        (-2512.,6496.,111.,267.,-.417),(-3920.,5512.,261.,143.,.377),
        (-3512.,6712.,283.,223.,-.531),(-208.,5544.,329.,307.,-.911),
        (-96.,6296.,371.,251.,.769),(-640.,4496.,233.,513.,-.651)
    ]:body=-merge(-body,ellipse(u,v,*bay),46.)
    # The ferry port and fishing quay open into sheltered water. Blend
    # back to the natural promontories beyond the two harbour walls.
    cut=fade(431.,119.,abs(x+2936.))*fade(4992.,4704.,z)
    body=mix(body,z-4780.,cut)
    cut=fade(411.,98.,abs(z-6128.))*fade(-771.,-553.,x)
    body=mix(body,-560.-x,cut)
    # Detached rocky stacks, a lighthouse islet and the outer sand spit.
    for stack in [
        (-3888.,4912.,85.,176.,-.417),(-3968.,5124.,48.,83.,.338),
        (-3588.,4432.,111.,167.,.736),(-3368.,4524.,61.,121.,.94),
        (-3912.,6280.,84.,147.,.391),(-3764.,6464.,46.,54.,.361),
        (-2464.,6780.,83.,173.,-.296),(-2392.,6896.,66.,105.,.527),
        (-1888.,6888.,147.,93.,-.29),(-1792.,6772.,74.,111.,.63),
        (-296.,6552.,127.,167.,-.63),(-688.,6972.,157.,76.,-.19),
        (-584.,4836.,94.,201.,-.38),(-204.,5356.,68.,117.,.534),
        (-2416.,5848.,69.,94.,.174),(-1832.,5960.,71.,181.,.738),
    ]:body=merge(body,ellipse(x+wind*8.,z+dust*7.,*stack),26.)
    return body+3.1*dust+1.6*wind

def topography(x,z,rng):
    region=field_noise(x,z,rng,246.)
    landform=field_noise(x,z,rng,98.)
    wind=field_noise(x,z,rng,41.)
    dust=field_noise(x,z,rng,15.)
    split=field_noise(x,z,rng,7.9)
    shore=coastline(x,z,dust,landform,wind)
    u=x+48.*region+21.*landform+4.4*wind
    v=z-39.*landform+13.*wind+4.8*dust
    crest=np.zeros_like(x)
    for a,b,w,d,angle,height in [
        (-2860.,5264.,417.,173.,-.859,179.),(-2656.,5616.,241.,502.,-.326,249.),
        (-3016.,5896.,159.,327.,-.287,151.),(-3368.,6344.,122.,236.,-.371,73.),
        (-3416.,4880.,218.,212.,-.713,84.),(-2168.,4536.,413.,218.,-.016,261.),
        (-1848.,4728.,251.,397.,.914,141.),(-1512.,4544.,271.,168.,-.332,153.),
        (-1104.,4832.,127.,419.,-.844,326.),(-960.,5592.,239.,379.,.619,138.),
        (-1436.,5732.,154.,358.,.366,257.),(-1420.,6128.,177.,127.,-.37,88.),
        (-2520.,4752.,41.,123.,-.548,89.),(-3776.,5328.,55.,149.,.736,47.)
    ]:
        r=1.-ellipse(u,v,a,b,w,d,angle)/min(w,d)
        crest=merge(crest,height*np.exp(-r*r),16.)
    skyline=fade(13.,211.,crest)
    fault=field_noise(u,v,rng,67.)
    gullies=.53-np.abs(.74*fault+.27*wind)
    spur=.56-np.abs(.813*wind+.176*dust)
    crest+=18.4+11.1*region+(9.7+6.4*skyline)*landform
    crest+=(13.6+31.9*skyline)*gullies+(6.2+6.4*skyline)*spur
    crest+=(2.4+1.8*skyline)*dust+(.7+1.1*skyline)*split
    beach=fade(-.67,.86,.57*region+.49*landform+.43*wind)
    headland=fade(-1208.,-3488.,x)
    clay=shore*(.169+.53*beach+.37*headland)
    interior=np.maximum(2.1,.0+crest)
    relief=SEA+np.maximum(.0,np.minimum(interior,clay))
    relief=mix(relief,interior,fade(13.,134.,shore))
    seabed=SEA+np.maximum(-38.+2.4*region,shore*(.289+.53*beach+.312*headland))
    relief=np.where(shore>0.,relief,seabed)
    return relief,shore,.46*landform+.27*wind+.21*dust+.06*split

def road_grade(x,z,h,pack):
    d,(a,b,y,u,v,s)=nearest(x,z,pack,301.)
    tail=(x-a)*u+(z-b)*v
    signed=(z-b)*u-(x-a)*v
    beyond=abs(tail)>1.53
    distance=np.where(beyond,d,np.abs(signed))
    phase=(s+tail)*(np.pi/6.)
    # Smooth cuts follow the road shoulder while preserving the ground
    # between neighbouring switchbacks. Actual tyre lanes remain level.
    gain=fade(29.+np.clip(abs(y-h)*1.23,0.,69.),8.6,distance)
    result=mix(h,y,gain)
    for pad in PADS+AIR:
        edge=box(x,z,pad)
        factor=fade(127.,7.,edge)*fade(6.,22.,distance)
        result=mix(result,pad[4],factor)
        result=np.where(edge<7.,pad[4],result)
    encoded=np.where(beyond,d*np.sign(signed+.00001),signed)
    ink=np.zeros(x.shape+(4,),dtype='u1')
    line=(distance<16.)&(abs(tail)<2.43)
    ink[...,0]=np.where(distance<21.,np.clip(128.5+encoded*8.,1.,255.),0.)
    ink[...,1]=np.where(line,255,0)
    ink[...,2]=np.where(line,128+126.*np.cos(phase),128)
    ink[...,3]=np.where(line,128+126.*np.sin(phase),128)
    return result,distance,ink

def crossings(x,z,h):
    for x0,z0,x1,z1,y0,y1,lift,width,span in BRIDGES:
        length=math.hypot(x1-x0,z1-z0)
        along=((x-x0)*(x1-x0)+(z-z0)*(z1-z0))/length
        cross=abs((z-z0)*(x1-x0)-(x-x0)*(z1-z0))/length
        from_edge=np.minimum(along,length-along)
        t=np.clip(along/length,0.,1.)
        deck=y0+(y1-y0)*t+lift*np.sin(t*np.pi)**2
        trough=fade(0.,26.,from_edge)*(3.3+6.31*fade(10.,49.,from_edge))
        weight=fade(69.,10.,cross)*fade(0.,4.,from_edge)
        h+=np.minimum(.0,deck-trough-h)*weight
        if x0==-2544:
            gap=fade(45.,177.,from_edge)*fade(329.,11.,cross)
            h=mix(h,np.minimum(h,-28.7),gap)
            # The two deck ends overlap a short engineered abutment.
            base=deck-.113*np.maximum(.0,from_edge)
            h=mix(h,base,fade(24.,11.,cross)*fade(16.,2.,from_edge)*fade(-2.,.0,from_edge))
    return h

def rivers(x,z,h,road,grit):
    all_data=np.concatenate([trace(k) for k in RIVERS])
    d,(px,pz,level,width)=nearest(x,z,(all_data,cKDTree(all_data[:,:2])),568.)
    edge=np.minimum(d,627.)-width*(1.+.086*grit)
    pool=np.hypot((x+1776.)*.753,z-5384.)-62.+7.*grit+9.*np.sin(x*.056+.034*z)
    lip=fade(47.,-1.,pool)
    level=mix(level,5.,lip*fade(15.,-21.,pool-edge))
    edge=np.minimum(edge,pool)
    bank=np.maximum(.0,edge)
    valley=level+6.2+bank*(.126+.911*fade(17.,244.,bank))+2.1*grit
    floor=level+3.7+.033*bank+grit
    cut=fade(167.,18.,bank)*fade(8.6,39.,road)
    interior=mix(h,np.maximum(floor,np.minimum(valley,h)),cut)
    bed=level+.237*edge+.116*grit
    close=fade(41.,7.,edge)*fade(8.6,24.,road)
    interior=mix(interior,bed,close)
    interior=mix(interior,np.minimum(interior,h),fade(2.,-7.93,level))
    for pad in PADS:
        interior=mix(h,interior,fade(9.,91.,box(x,z,pad)))
    level=np.where(edge<16.,level,-64.)
    return interior,level,edge

def shore_works(x,z,h):
    profile=PchipInterpolator([-176.,-68.,-20.,.0,8.,16.,24.,32.,61.],
                              [-36.,-26.,-17.,-8.,-6.,-3.4,-.4,2.,2.])
    for across,along in [(abs(x+2936.),z-4780.),(abs(z-6128.),-560.-x)]:
        reach=fade(168.,18.,across)*fade(-253.,-136.,along)*fade(55.,33.,along)
        grade=profile(np.clip(along,-176.,61.)).astype('f')
        h=mix(h,grade,reach)
    # The northern launch and eastern approach both have a deep channel.
    for a,b in zip(SAILING[:-1],SAILING[1:]):
        delta=np.subtract(b,a).astype('f')
        t=np.clip(((x-a[0])*delta[0]+(z-a[1])*delta[1])/np.dot(delta,delta),0.,1.)
        clearance=np.hypot(x-a[0]-t*delta[0],z-a[1]-t*delta[1])
        h=mix(h,np.minimum(h,-23.),fade(121.,36.,clearance)*fade(4681.,4628.,z))
    h=mix(h,np.minimum(h,-24.),fade(-501.,-426.,x)*fade(151.,73.,abs(z-6128.)))
    # Flat rocky summit with a clear boundary and an approach from the
    # vineyard ridge. A separate sea-cave shell rests on the western shelf.
    h=mix(h,SUMMIT[4],fade(68.,1.,box(x,z,SUMMIT)))
    return h

def grotto(x,z,h):
    a,b=DOME
    dx=x-a
    dz=z-b
    # Walkable ledge under a freestanding arch. It widens on the south
    # side into a shell beach and drops away on the north side.
    coast=SEA+np.clip((dx+22.)*.25,-19.,36.)
    h=mix(h,coast,fade(128.,45.,abs(dz))*fade(104.,38.,dx))
    room=box(x,z,(a+13,b,26,13,0.))
    floor=-4.31+.026*dx+.087*np.sin(dx*.681+dz*.303)
    floor-=.41*fade(-.0,11.,-dz)
    h=mix(h,floor,fade(19.,1.,room))
    # A footpath across the sunward shelf leads to the village side.
    t=np.clip(dx/204.,0.,1.)
    center=6110.+37.*np.sin(t*math.pi)-103.*t
    level=-2.9+25.9*t
    weight=fade(38.,4.,abs(z-center))*fade(-13.,1.,dx)*fade(217.,201.,dx)
    h=mix(h,level,weight)
    return h

def airstrip(x,z,h):
    # Clear the low approach and the two lateral sectors of the runway.
    foot=np.maximum(abs(x+1112.)-232.,.0)
    side=np.maximum(abs(z-6608.)-30.,.0)
    surface=fade(44.,.01,np.hypot(foot,side))
    h=mix(h,2.6,surface)
    h=mix(h,2.6,fade(29.,4.,box(x,z,AIR[1])))
    clear=5.4+1.31*np.sin(x*.039)+.94*np.sin(z*.069)
    h=mix(h,np.minimum(h,clear),fade(134.,64.,abs(z-6608.))*fade(684.,590.,abs(x+1112.)))
    western=fade(-1460.,-1512.,x)*fade(241.,112.,abs(z-6608.))
    h=mix(h,np.minimum(h,37.),western)
    eastern=fade(-631.,-548.,x)*fade(293.,219.,abs(z-6650.))
    h=mix(h,np.minimum(h,67.),eastern)
    return h

def restore(h,x,z,road,canal,banks):
    # A mild cut-and-fill relaxation is bounded by the separately pinned
    # survey. It rounds the apron edges without levelling the rock faces.
    fixed=(road<=9.)|(canal>SEA)|(banks<8.)
    for pad in PADS+AIR+[SUMMIT]:
        fixed|=box(x,z,pad)<5.
    fixed|=(abs(x+2936.)<=18.)&(z<=4812.)
    fixed|=(abs(z-6128.)<=18.)&(x>=-592.)
    fixed|=(abs(x+3648.)<62.)&(abs(z-6080.)<31.)
    blurred=gaussian_filter(h,.831)
    h=mix(h,blurred,.491*(~fixed))
    # Smooth the scarps at road cuts over a limited distance on either
    # side. Hold the top of the coastal bluffs beyond this short strip.
    distance=distance_transform_edt(~fixed).astype('f')*4.
    gain=.49+.29*fade(92.,7.,distance)
    gain[fixed]=.0
    for i in range(31):
        a=h[1:-1,1:-1]
        west,east,north,south=h[1:-1,:-2],h[1:-1,2:],h[:-2,1:-1],h[2:,1:-1]
        lower=np.minimum.reduce([west,east,north,south])+3.71
        upper=np.maximum.reduce([west,east,north,south])-3.71
        target=np.where(upper>lower,(lower+upper)*.5,np.maximum(upper,np.minimum(lower,a)))
        a+=gain[1:-1,1:-1]*(target-a)
    return h

def sample(h,x,z):
    return map_coordinates(h,[(z-N)*.25,(x-W)*.25],order=1,mode='nearest')

def survey():
    north=np.memmap(ASSETS/'highroad/cordillera.land',dtype='<f4',mode='r',shape=(2049,2049))[-1,:NX]
    east=np.memmap(ASSETS/'east29/delta.land',dtype='<f4',mode='r',shape=(2049,3585),offset=14336)[1280:,0]*4.
    assert abs(north[-1]-east[0])<.001
    rng=np.random.default_rng(354821)
    z,x=np.indices((NZ,NX),dtype='f')
    x=x*4.+W
    z=z*4.+N
    raw,shore,grit=topography(x,z,rng)
    info,roads=routes()
    h,distance,ink=road_grade(x,z,raw,roads)
    h,river,lip=rivers(x,z,h,distance,grit)
    h=shore_works(x,z,h)
    h=grotto(x,z,h)
    h=airstrip(x,z,h)
    h=crossings(x,z,h)
    h=restore(h,x,z,distance,river,lip)
    h=crossings(x,z,h)
    # Keep all edges below a shelf of open sea, reintroducing the
    # neighbouring data at its exact sample resolution.
    h=mix(h,-43.,fade(92.,.0,x-W))
    h=mix(h,-43.,fade(97.,.0,S-z))
    h=mix(h,north[None,:],fade(91.,.0,z-N))
    h=mix(h,east[:,None],fade(91.,.0,E-x))
    h[0,:]=north
    h[:,-1]=east
    h=h.astype('<f4')
    assert np.isfinite(h).all()
    assert np.array_equal(h[0,:],north) and np.array_equal(h[:,-1],east)
    track=np.clip(distance*4.+.5,0.,255.).astype('u1')
    banks=np.clip(128.+np.minimum(lip,(h-SEA)*3.04)*3.,0.,255.).astype('u1')
    h=weather(x,z,h,distance,lip,river,PADS+AIR+[SUMMIT])
    return h,track,ink,river.astype('<f4'),banks,info

def verify(h,track,water,info,strict=True):
    errors=[]
    for i,pad in enumerate(PADS+AIR+[SUMMIT]):
        x,z,w,d,y=pad
        xx,zz=np.meshgrid(np.linspace(x-w,x+w,43),np.linspace(z-d,z+d,41))
        err=abs(sample(h,xx,zz)-y)
        if err.max()>.001:
            k=err.argmax()
            errors.append('Footing %d fit %.3f at %d,%d'%(i,err.max(),xx.ravel()[k],zz.ravel()[k]))
    for road in info['roads']:
        x,y,z=np.array(road['points']).T
        actual=sample(h,x,z)
        gap=np.abs(actual-y)
        grade=np.abs(np.diff(actual))/np.maximum(.01,np.hypot(np.diff(x),np.diff(z)))
        m=grade.argmax()
        j=gap.argmax()
        print(road['id'],'profile %.4f at %d,%d peak grade %.3f at %d,%d'%(gap[j],x[j],z[j],grade[m],x[m],z[m]))
        if gap.max()>.112:errors.append('centre mismatch '+road['id'])
        if grade.max()>.149:errors.append('steep '+road['id'])
    for j,b in enumerate(BRIDGES):
        x,z,u,v,y0,y1,rise,width,module=b
        t=np.arange(1,2048)/2048.
        along=x+t*(u-x)
        across=z+t*(v-z)
        deck=y0+(y1-y0)*t+rise*np.sin(np.pi*t)**2
        delta=deck-sample(h,along,across)
        print('Bridge',j,'least clearance',round(float(delta.min()),3),'mid',round(float(delta[1023]),2))
        if delta.min()<-.054:errors.append('bridge deck '+str(j))
    for coords in RIVERS:
        x,z,y,w=trace(coords).T
        wet=y>SEA
        depth=(y-sample(h,x,z))[wet]
        if depth.min()<.05:
            j=depth.argmin()
            errors.append('River blocked at %d,%d depth %.3f'%(x[j],z[j],depth[j]))
        print('River depth min %.3f mean %.3f'%(depth.min(),depth.mean()))
    for x,z,y in [(-2936,4712,-26.),(-2936,4760,-17.),(-2936,4780,-8.),(-2936,4788,-6.),
                  (-2936,4796,-3.4),(-2936,4804,-.4),(-2936,4812,2.),(-560,6128,-8.),(-568,6128,-6.)]:
        y0=h[(z-N)//4,(x-W)//4]
        if abs(y0-y)>.01:errors.append('Quay %d,%d %.3f'%(x,z,y0))
    for a,b in zip(SAILING,SAILING[1:]):
        t=np.linspace(0.,1.,501)
        x=a[0]+t*(b[0]-a[0])
        z=a[1]+t*(b[1]-a[1])
        wet=z>=N
        if wet.any() and sample(h,x[wet],z[wet]).max()>-15.:errors.append('shallow ferry')
    print('Land %.3f km² wet %.3f km² high %.2f m'%(np.count_nonzero(h>SEA)*.000016,
          np.count_nonzero((water>h)&(water>SEA))*.000016,h.max()))
    print('Gradient',np.percentile(np.hypot(*np.gradient(h,4.)),[50,90,99,99.99,100]).round(3))
    for error in errors:print('FAIL',error)
    if strict and errors:raise RuntimeError('Invalid terrain')
    return errors

def write(h,track,ink,water,banks,info):
    DEST.mkdir(exist_ok=True)
    limits=[]
    for z in range(0,NZ-1,64):
        for x in range(0,NX-1,64):
            block=h[z:z+65,x:x+65]
            wet=water[z:z+65,x:x+65]
            limits.extend((block.min(),block.max(),float(np.any((wet>block-.31)&(wet>SEA)))))
    with (DEST/'ibera.staging').open('wb') as f:
        h.tofile(f)
        track.tofile(f)
    with (DEST/'paint.staging').open('wb') as f:
        f.write(np.asarray(limits,dtype='<f4').tobytes())
        for field in [ink,water,banks]:
            packed=zlib.compress(field.tobytes(),5)
            f.write(struct.pack('<I',len(packed)))
            f.write(packed)
    (DEST/'roads.staging').write_text(json.dumps(info,separators=(',',':')),encoding='utf-8')
    for name in ['ibera.land','paint.land','roads.trail']:
        (DEST/name).with_suffix('.staging').replace(DEST/name)

if __name__=='__main__':
    h,track,ink,water,banks,info=survey()
    verify(h,track,water,info)
    write(h,track,ink,water,banks,info)
