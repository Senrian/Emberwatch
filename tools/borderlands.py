"""Composite 4 m playable survey, extending one kilometre on each side.

Usage: python tools/borderlands.py cache.npy
cache.npy is the 3DEP field from terrain_survey.py. Existing surveys remain
the authority for their protected roads, homes and mission footprints.
The outer four strips are sculpted using rotated patches of measured relief.
"""
import sys
import struct
import re
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
BASE=Path(__file__).resolve().parents[1]
ASSETS=BASE/'assets'
OUT=ASSETS/'highroad'
N=2049
MID=1024
C=1537
def fade(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

def historic():
    h=np.fromfile(ASSETS/'north/coast.land','<f4').reshape(C,C)
    road=np.fromfile(ASSETS/'north/coast.trail','u1').reshape(C,C)
    # The raised snow town and the three winter stations.
    for a,b,r in [(648,-1560,13),(1296,-1832,7),(1024,-1192,7),(-680,-1740,7)]:
        ix=a//4+768
        iz=b//4+768
        r0=r+17
        dz,dx=np.mgrid[-r0:r0+1,-r0:r0+1]
        window=h[iz-r0:iz+r0+1,ix-r0:ix+r0+1]
        window+=(h[iz,ix]-window)*fade(r0,r,np.hypot(dx,dz))
    for name,left,top,cols,rows in [('south/south',278,960,1003,577),
        ('west/west',0,0,273,C),('highroad/rim',0,0,C,256),
        ('highroad/cape',1281,256,256,1281)]:
        with (ASSETS/(name+'.land')).open('rb') as f:
            p=np.s_[top:top+rows,left:left+cols]
            h[p]=np.fromfile(f,'<f4',cols*rows).reshape(rows,cols)
            road[p]=np.fromfile(f,'u1',cols*rows).reshape(rows,cols)
    with (ASSETS/'south/airfields.land').open('rb') as f:
        for _ in range(4):
            ix,iz,w,l=struct.unpack('<4i',f.read(16))
            h[iz:iz+l,ix:ix+w]=np.fromfile(f,'<f4',w*l).reshape(l,w)
    return h,road

def read_sites():
    src=(BASE/'scripts/landscape.gd').read_text('utf8')
    rr=re.findall(r'Vector2\((-?\d+),(-?\d+)\)',src.split('const SITES=[')[1].split(']')[0])
    radii=src.split('const RADII=[')[1].split(']')[0].split(',')
    return [(int(x),int(z),int(r)) for (x,z),r in zip(rr,radii)]

# Stable index order. Height and protected radius of the new settlement pads.
villages=[
    (-3540,-708,302,70),(-3620,1056,163,75),     # 43 44
    (-2328,-3576,356,61),(1144,-3516,284,62),    # 45 46
    (3504,-848,158,68),(3656,876,23,70),          # 47 48
    (-1480,3548,7,60),(1608,3616,12,65)]         # 49 50

def roads(h):
    def tie(x,z):
        return (x,z,float(h[z//4+768,x//4+768]))
    # Protect a continuous route to each of the six mainland sites. The
    # pilgrimage islands are reached by aircraft or boat, not a land bridge.
    routes=[
      [tie(-2692,-760),(-2876,-776,300),(-3040,-845,305),(-3216,-856,316),0,
       (-3456,-272,256),(-3468,160,222),(-3580,624,189),1,(-3428,1432,93),(-3372,1744,-3)],
      [1,(-3360,936,155),(-3116,1016,142),(-2812,1136,86),tie(-2500,1020)],
      [tie(-2828,-2404),(-3004,-2620,274),(-3160,-2860,295),(-3112,-3112,317),
       (-2820,-3376,343),2,(-1720,-3676,416),(-1196,-3440,392),(-568,-3528,335),
       (0,-3712,311),(564,-3620,300),3,(1624,-3352,243),(2028,-3356,204),(2176,-3012,177),
       (2160,-2728,196),tie(1800,-2416)],
      [tie(2496,-796),(2728,-762,101),(2968,-856,112),(3220,-912,144),4,
       (3620,-520,127),(3392,-168,98),(3396,184,76),(3620,532,54),5,(3560,1132,-4)],
      [tie(2496,636),(2732,688,46),(3092,550,56),(3340,684,46),5],
      [(-1684,3632,-3),(-1580,3668,5),6,(-1356,3476,19),(-1176,3540,5)],
      [(1424,3700,-3),(1512,3656,8),7,(1804,3520,28),(2016,3524,15)]]
    curves=[]
    for row in routes:
        a=np.array([villages[v][:3] if isinstance(v,int) else v for v in row],float)
        t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a[:,:2],axis=0),axis=1))]
        curves.append(CubicSpline(t,a,bc_type='natural')(np.arange(0,t[-1],1.)))
    p=np.vstack(curves)
    p.astype('<f4').tofile(OUT/'silkroad.trail')
    print('additional road km',round(len(p)*.001,2),'steepest section',max(abs(np.diff(c[:,2])).max() for c in curves))
    return p

def survey(dem):
    h0,r0=historic()
    h=np.pad(h0,256,mode='edge')
    road=np.pad(r0,256,mode='constant',constant_values=255)
    paths=roads(h0)
    nearest=cKDTree(paths[:,:2])
    coords=np.arange(-4096,4097,4,dtype='f')
    # Four octaves, each from the same measured rock and drift formations.
    # Limit the strength of the roughest rock on low slopes and broad saddles.
    mean=gaussian_filter(dem,31)
    low=gaussian_filter(dem,8)
    small=gaussian_filter(dem,1.8)
    accent=(dem-small)*1.04+(small-low)*.85+(low-mean)*.52
    accent=43*np.tanh(accent/43)
    roughness=gaussian_filter(np.hypot(*np.gradient(h,4)),3.5)
    def pick(tile,a,b):
        return map_coordinates(tile,[b,a],order=1,mode='reflect',prefilter=False)
    sites=read_sites()[:43]
    for iz in range(0,N,112):
        part=np.s_[iz:iz+112,:]
        x,z=np.meshgrid(coords,coords[iz:iz+112])
        old=h[part].copy()
        y=h[part]
        r=road[part]
        margin=np.maximum(abs(x),abs(z))-3072
        blend=fade(0,289,margin)
        u=1250+(x*.221-z*.069)
        v=1250+(x*.069+z*.221)
        fragments=pick(accent,u,v)
        slope=roughness[part]
        # Natural fluting in the existing mountains. Guard walkable ground,
        # roads, ridge defences, runways, lift approaches and lake basins.
        mask=fade(48,156,y)*fade(41,132,r.astype('f'))*fade(.115,.604,slope)
        mask*=fade(101,215,abs(z+1460))+(abs(x)>1580)*(1-fade(101,215,abs(z+1460)))
        mask*=fade(251,355,np.hypot(x-632,(z+2832)*1.83))
        mask*=fade(138,305,np.hypot(x+2620,(z-1044)*.68))
        mask*=fade(375,500,np.hypot((x+1220)*1.38,(z-330)*.55))
        mask*=fade(124,200,np.hypot(x+2700,(z+248)*.13))
        for a,b,radius in sites:
            if not (z.min()-360<b<z.max()+360):continue
            pad=max(69,radius+13)
            if -2120<b<1980:pad=max(pad,98)
            if (a,b) in [(-1112,2504),(-2312,-1368),(-792,-1080),(1824,212)]:pad=239
            mask*=fade(pad,pad+54,np.hypot(x-a,z-b)+np.minimum(13,fragments*.31))
        # Work fractured granite into the shoulders, with an especially
        # broken up lip beyond the tree line. Stronger glacial grooves at
        # the exposed wall avoid smooth artificial volumes over the passes.
        structure=pick(accent,858+.198*x+.17*z,1840+.12*z-.149*x)
        comb=pick(accent,872+(x+fragments)*.588+z*.46,2023+z*.355-x*.319)
        f=fragments*.65+structure*1.06+.42*comb
        y+=np.clip(f,-45,45)*mask
        # Above the glacier pull a hanging ridge out from under snow.
        ridge=fade(65,244,np.hypot((x-632)*.736,z+2860))*fade(-2780,-3240,z)
        y+=ridge*fade(633,162,abs(x-632))*np.maximum(0,35+f)*.93
        # A second independent ridge cuts across the existing rounded crowns.
        y+=fade(159,294,old)*fade(93,204,r.astype('f'))*mask*pick(accent,1540-z*.348,766+x*.348)*.68
        if np.all(margin<-460):continue
        # The northern mountain rim uses two different folded glacial fields.
        west=pick(dem,836+(x+3700)*.214-z*.057,1844+(z+1060)*.131)
        north=pick(dem,1270+x*.257,1740+(z+3800)*.309+x*.054)
        east=pick(dem,2183+(x-3450)*.339+z*.042,1034+z*.21)
        alpine=318+(north-1844)*.368
        alpine=np.maximum(238+fragments*.49,alpine)
        crags=265+(west-2040)*.322
        crags=np.maximum(118+fragments,crags)
        cape=133+(east-1800)*.27
        cape=np.maximum(16+fragments*.73,cape)
        shelf=np.where(x<0,crags,cape)
        shelf+=fade(-1024,-2852,z)*(185+fragments*.62)
        shelf*=1-.84*fade(518,1520,z)
        sea=-47+fragments*.55
        shelf+=(sea-shelf)*fade(np.where(x>0,974,1560),np.where(x>0,1360,1990),z+fragments*2.2)
        outer=shelf+(alpine-shelf)*fade(-2730,-3512,z)
        # Granitic stacks, narrow bays, shallow turquoise shelves, two
        # inhabited islands and a string of smaller coves between them.
        for a,b,wx,wz,peak in [(-1480,3548,412,235,113),(-1800,3380,234,90,56),
           (-1216,3560,254,172,69),(1608,3616,376,265,135),(1932,3524,273,186,63),
           (2204,3452,142,102,31),(1292,3756,136,131,42),(-756,3672,109,93,26),
           (174,3544,207,142,72),(564,3388,114,142,98),(-2776,3504,203,115,44),
           (3344,2936,130,212,66),(3528,2048,151,196,79),(-3452,2720,141,346,71)]:
            if abs(z.mean()-b)>690:continue
            island=np.hypot((x-a+.55*fragments)/wx,(z-b+.81*fragments)/wz)
            bank=-35+(peak+35)*fade(1.42,.0,island)+fragments*.7
            outer=np.maximum(outer,bank)
        y+=(outer-y)*blend
        pad=margin>-510
        d,k=nearest.query(np.column_stack((x[pad],z[pad])),workers=2)
        corridor=fade(-515,-120,margin[pad])
        # Never knot an existing road. The branch lanes are fitted to the
        # height of the old street surface close to their shared end.
        corridor*=fade(17,107,r[pad].astype('f'))+(margin[pad]>35)*(1-fade(17,107,r[pad].astype('f')))
        corridor*=fade(214,12,d)
        y[pad]+=((paths[k,2]+.011*fragments[pad])-y[pad])*corridor
        r[pad]=np.minimum(r[pad],np.clip(d*4,0,255).astype('u1'))
        for a,b,alt,radius in villages:
            if abs(z.mean()-b)>590:continue
            dist=np.hypot(x-a,z-b)
            y+=(alt-y)*fade(radius+(86 if alt<20 else 121),radius,dist)
        # Cut three curved coves, opening away from the houses. Preserve a
        # dry central terrace and the landing steps that join the road.
        for a,b,azimuth,shore,depth,half,alt,radius in [
             (-1480,3548,-.44,111,342,122,7,60),
             (3656,876,.857,154,402,151,23,70),
             (1608,3616,.398,127,491,167,12,65)]:
            if abs(z.mean()-b)>731:continue
            forward=(x-a)*np.sin(azimuth)+(z-b)*np.cos(azimuth)
            transverse=(x-a)*np.cos(azimuth)-(z-b)*np.sin(azimuth)
            bank=transverse+np.sin(forward*.021)*16+fragments*.63
            arc=forward-.0026*bank*bank+fragments*.24
            w=fade(radius-4,radius+17,forward)*fade(half+147,half-12,abs(bank))*fade(depth+177,depth,forward)
            promenade=(alt+8.)*np.maximum(0.,1.-(arc-radius)/(shore-radius)) - 8.
            seabed=np.maximum(-19.,-8.-(arc-shore)*.106+fragments*.11)
            desired=np.where(arc>=shore,seabed,promenade)
            gap=fade(1.,11.,r.astype('f')*.25)*fade(radius,radius+12,np.hypot(x-a,z-b))
            y+=(np.minimum(desired,y)-y)*w*gap
        # Portals through the existing mountain passes stay perfectly level.
        for a,b,alt in [(2494,-1309,142)]:
            if z.min()-94<b<z.max()+94:
                y+=(old-y)*fade(99,19,np.hypot(x-a,(z-b)*.72))
    fit_fells(h,road,dem,accent)
    import graded_valleys
    _,influence=graded_valleys.fit(h,road,read_sites())
    graded_valleys.talus(h,road,accent,read_sites())
    carve_pass(h,accent)
    graded_valleys.check(h)
    return h,road

def fit_fells(h,road,dem,accent):
    # Use separate measured buttresses, tongues and shadowed flanks. Keep
    # the near meadow broad and let a granite rib rise on the *far* side
    # of the tree line. The old radial pads produced circular quarry walls.
    # dx, dz to crest, summit rise, source sample, radians of rotation,
    # horizontal and vertical scales, relative feather distance.
    spurs={
      35:[(-211,-401,200,2300,930,1.75,.24,.5,243),
          (-466,-286,239,953,2206,-.27,.296,.589,263),
          (162,-487,236,1111,1820,2.59,.29,.67,334)],
      36:[(-142,-396,178,2116,504,1.25,.22,.46,281),
          (297,-430,236,943,2019,2.68,.238,.604,293)],
      37:[(430,316,206,1615,636,-1.79,.284,.688,325)],
      38:[(295,-404,234,967,1917,.143,.275,.59,302),
          (-127,-427,143,317,2319,-1.16,.31,.47,264),
          (487,-113,195,1443,541,2.38,.245,.617,275),
          (159,343,149,2300,930,-2.2,.168,.474,214)],
      39:[(396,-344,225,1552,916,1.66,.28,.74,312)],
      43:[(-331,-405,177,1615,636,2.9,.291,.571,324)],
      45:[(-261,-370,225,1236,1821,2.19,.351,.833,368),
          (-539,-154,189,2262,1211,2.64,.18,.531,303)],
      46:[(186,-424,196,953,2206,.66,.347,.817,262),
          (456,-242,239,1111,1820,.871,.291,.922,334),
          (-338,-441,282,967,1917,2.445,.231,.728,382),
          (-58,386,191,2116,504,-.75,.228,.528,241)]}
    def softmax(a,b,width):
        return .5*(a+b+np.sqrt((a-b)**2+width*width))
    for i,peaks in spurs.items():
        x0,z0,radius=read_sites()[i]
        base=h[MID+z0//4,MID+x0//4]
        s=np.s_[max(0,MID+z0//4-248):MID+z0//4+248,max(0,MID+x0//4-248):MID+x0//4+248]
        y=h[s]
        z,x=np.mgrid[s[0].start:min(s[0].stop,N),s[1].start:min(s[1].stop,N)].astype('f')
        z=(z-MID)*4-z0
        x=(x-MID)*4-x0
        d=np.hypot(x,z)
        # The glacial flats and shore shallows, including all trekking
        # routes around the ice, retain their measured elevations.
        mask=fade(radius-2,radius+11,d)*fade(7.5,33,road[s].astype('f')*.25)
        mask*=fade(831,565,d)
        if i==37:mask*=fade(-84,4,z)*fade(12,74,x)
        if i==45:mask*=fade(195,-82,z)
        if i==43:mask*=fade(230,-83,z)
        if i==36:mask*=fade(221,-197,z)*fade(-1829,-2008,z+z0)
        if i==35:mask*=fade(-1957,-2160,z+z0)
        if i==39:mask*=fade(134,-101,z)*fade(-47,106,x)
        if i==38:mask*=fade(-1695,-1949,z+z0)
        # A mountain depression should end well above the valley floor,
        # and the apron lies in the same drainage system as the next pass.
        a=map_coordinates(accent,[1502+z*.222+x*.137,1024+x*.279-z*.187],order=1,mode='reflect')
        b=map_coordinates(accent,[1835+z*.568-x*.182,926-x*.431-z*.031],order=1,mode='reflect')
        debris=map_coordinates(accent,[860+z*.868+x*.481,1537-x*.162+z*.943],order=1,mode='reflect')
        face=(a*.689+b*.58+debris*.264)
        # Let the valley open in front of the player. Fluted ridges enter
        # from the sides, without a continuous raised lip on the horizon.
        extent=np.maximum(0,d-radius-9.)
        rise=(.064+fade(31,592,extent)*.307)*extent
        rise+=extent*(.064*np.sin(x*.0091+z*.005)+.047*np.cos(z*.0186-x*.00245))
        bank=rise+face*(.12+.37*fade(42,167,extent))
        if i in [38,46]:bank*=.887
        relief=y-base
        v=bank
        for a0,b0,alt,u0,v0,angle,zoom,ratio,reach in peaks:
            u=(x-a0)*np.cos(angle)-(z-b0)*np.sin(angle)
            t=(x-a0)*np.sin(angle)+(z-b0)*np.cos(angle)
            sample=map_coordinates(dem,[v0+t*zoom,u0+u*zoom],order=1,mode='reflect')
            dist=np.hypot(u,t)
            height=alt+np.minimum(1.,sample-dem[v0,u0])*ratio
            height+=face*.127-dist*.083
            prominence=fade(reach,reach*.326,dist)
            v=softmax(v,height*prominence-17*(1.-prominence),7.2)
        # Very distant faces should fall away between peaks instead of
        # forming a single plateau. Preserve low shoulders and road links.
        crest=fade(2.,21.,relief)
        if i in [45,43]:crest=fade(21,154,d)
        v*=fade(radius+1,radius+56,d)
        v+=np.minimum(0.,relief)*.776
        exaggerate=fade(29,165,v-bank)
        if i not in [43,45]:mask*=np.maximum(.38+.62*crest,exaggerate)
        if i in [35,36,37,38,39,46]:mask*=fade(-38,0,relief)
        y+=mask*(v-relief)

def carve_pass(h,accent):
    # Fit the road on top of the fort to the land, and not the far side
    # of a gorge. Preserve the old gate sills and the two fighting yards.
    # In each direction the final chain is bounded by both downhill limits.
    from scipy.ndimage import gaussian_filter1d
    def line(a,side):
        if side<0:
            return -1420.-48*fade(630,1100,a)-393*fade(1450,2100,a)+39*fade(2480,2930,a)
        return -1420.+61*fade(625,965,a)+108*fade(1200,1640,a)-58*fade(1700,1980,a)
    def envelope(y):
        a=y.copy()
        for u in (a,a[::-1]):
            for i in range(1,len(u)):u[i]=min(u[i],u[i-1]+1.48)
        return a
    for side,gates in [(-1,[1386]),(1,[1034,2494])]:
        r=np.arange(548,4097,4,dtype=float)
        x=r*side
        z=line(r,side)
        bed=map_coordinates(h,(z/4+MID,x/4+MID),order=1)
        slope=gaussian_filter1d(bed,13)
        smooth=.5*(envelope(slope)-envelope(-slope))
        marks=[(550,84.)]+[(a,float(np.interp(a,r,bed))) for a in gates]
        for a,level in marks:
            cap=.335*np.maximum(abs(r-a)-16,0)
            smooth=np.clip(smooth,level-cap,level+cap)
        smooth=gaussian_filter1d(smooth,2.05)
        # Build up the rock shelf on the valley side and feather cuttings
        # back into open country. No changes cross into the survey pads.
        zz=np.arange(-2052,-1043,4,dtype='f')[:,None]
        q=np.ix_((MID+zz[:,0]/4).astype(int),(MID+x/4).astype(int))
        off=abs(zz-z)
        source=h[q]
        rough=map_coordinates(accent,[np.broadcast_to(1260+zz*.294,off.shape),np.broadcast_to(1034+x*.347,off.shape)],order=1)
        span=np.minimum(193,102+np.abs(smooth-source)*.296)
        mask=fade(span,13,off)*fade(550,620,r)
        for a,b,radius in read_sites():
            if a*side<475 or not -2130<b<-950:continue
            protect=max(radius+11,73)
            if (a,b) in [(-2312,-1368),(-792,-1080)]:protect=202
            mask*=fade(protect,protect+45,np.hypot(x-a,zz-b))
        fitted=smooth-1.74*fade(8,23,off)+rough*fade(20,69,off)*.334
        h[q]=source+(fitted-source)*mask
        print("rampart side",side,"mean cut",round(float(np.mean(abs(smooth-bed))),1))

def chart(h,road):
    # Keep the entire walked road in one layer, including the new switchbacks.
    dz,dx=np.gradient(h,4)
    light=(.6+.62*dx+.41*dz)/np.sqrt(1+dx*dx+dz*dz)
    pal=np.array([[13,43,66],[29,90,112],[53,135,142],[231,211,163],[123,149,98],
      [57,109,79],[76,111,87],[125,120,92],[95,109,119],[170,187,188],[221,231,231],[244,248,251]])
    ys=[-53,-18,-8.08,-8,1,20,45,78,132,155,225,510]
    rgb=np.empty((N,N,3),'f')
    for i,v in enumerate(pal.T):
        rgb[:,:,i]=np.interp(h,ys,v)
    z=np.arange(-4096,4097,4,dtype='f')[:,None]
    rgb+=((np.array([175,204,220],'f')-rgb)*(.49*fade(-950,-2020,z)*(h>=0))[:,:,None])
    rgb*=np.where(h<-8,1.,.72+.52*light)[:,:,None]
    rgb[(h>8)&((h%32)<1.03)]*=.82
    rgb[(h>=-8)&(h<-5)]=[118,183,177]
    rgb[road<15]=[226,190,136]
    rgb[:-1,:-1].clip(0,255).astype('u1').tofile(OUT/'relief.land')

if __name__=='__main__':
    dem=np.load(sys.argv[1])
    h,road=survey(dem)
    if not np.isfinite(h).all():raise ValueError('invalid elevations')
    for x,z,y,r in villages:
        assert abs(h[z//4+MID,x//4+MID]-y)<.05
    with (OUT/'cordillera.land').open('wb') as f:
        h.astype('<f4').tofile(f)
        road.astype('u1').tofile(f)
    chart(h,road)
    land=(h[10:-11,10:-11]>=-8).sum()*16.e-6
    print('meters',h.min(),h.max(),'land km2',land,'sea km2',8.112**2-land)

def rock_exposure(h):
    # Horizon openness, curvature and stored moisture. At 4 m spacing a
    # 72-cell probe can see across a narrow hanging valley without a ray
    # march in the pixel shader. The broad cavity term tints slate creases.
    ambient=np.zeros_like(h)
    drip=np.zeros_like(h)
    for dx,dz in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,1),(-1,-1),(1,-1)]:
        horizon=np.zeros_like(h)
        for distance in [2,5,10,19,37,72]:
            rise=np.roll(h,(dz*distance,dx*distance),(0,1))-h
            slope=rise/(distance*4*np.hypot(dx,dz))
            if dx>0:slope[:,:distance]=0
            if dx<0:slope[:,-distance:]=0
            if dz>0:slope[:distance,:]=0
            if dz<0:slope[-distance:,:]=0
            np.maximum(horizon,slope,out=horizon)
        ambient+=horizon/np.sqrt(1+horizon*horizon)
        drip+=fade(.01,1.6,horizon)
    local=gaussian_filter(h,1.2)-h
    wide=gaussian_filter(h,6.5)-h
    shade=1-(ambient/8.).clip(0,1)
    seam=np.tanh(.51*local+.046*wide)
    channel=fade(-.96,.72,seam)*np.minimum(1.,drip/4.7)
    pixels=np.stack([shade,seam*.5+.5,channel],axis=2)
    np.clip(pixels*255+.5,0,255).astype('u1').tofile(OUT/'exposure.land')

if __name__=='__main__':
    rock_exposure(h)
