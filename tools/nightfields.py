"""Seeded survey fields for the north sky. Generated entirely from equations.
The values are optical densities and grey lunar reflectance, not source photos."""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
D=Path("assets/atmosphere")
rng=np.random.default_rng(1283097)

def smooth(a,b,t):
    u=np.clip((t-a)/(b-a),0.,1.)
    return u*u*(3.-2.*u)

def n2(x,y,sx=1.,sy=None):
    sy=sy or sx
    w=max(5,round(x.shape[1]/sx))
    h=max(5,round(x.shape[0]/sy))
    field=rng.standard_normal((h,w)).astype(np.float32)
    return map_coordinates(field,(y*h/x.shape[0],x*w/x.shape[1]),order=1,mode="grid-wrap")*1.41

def noise(x,y,cells=(80,43,22,11,6,3,1.5),gain=.67,ratio=1.):
    z=np.zeros_like(x)
    e=0.
    for i,cell in enumerate(cells):
        amp=gain**i
        z+=n2(x,y,cell,cell*ratio)*amp
        e+=amp*amp
    return z/np.sqrt(e)

def band():
    w,h=2048,512
    iy,ix=np.mgrid[0:h,0:w].astype(np.float32)+.5
    lon=(ix/w-.5)*np.float32(np.pi*2)
    lat=(iy/h-.5)*np.float32(np.pi*.5)
    # Large meanders are periodic in right ascension and taper well before
    # either edge in latitude. Two disjoint dusty lanes split the inner bulge.
    x=ix+14.*noise(ix,iy,cells=(127,62,33,15),gain=.543)
    y=iy+9.*noise(ix,iy,cells=(111,53,26,13,5),gain=.644)
    arm_noise=noise(x,y,cells=(186,73,31,16,8,4,2,1),gain=.746,ratio=.72)
    n=noise(x,y,cells=(97,48,19,13,7,4,2,1),gain=.852,ratio=.697)
    fibres=noise(x,iy+.23*(y-iy),cells=(22,14,9,6,3,2,1),gain=.903,ratio=.481)
    dust=noise(x,y,cells=(67,39,18,10,5,3,1.431),gain=.836,ratio=.613)
    mid=(y/h-.5)*np.float32(np.pi*.5)+.033*np.sin(lon*3.0)+.011*np.cos(7.*lon+.31)
    core=np.exp(-lon*lon*.689)
    central=np.exp(-(lon/.39)**2-(mid/.162)**2)
    arms=(.353+core*.573+.183*np.sin(3.*lon+1.4)+.065*np.sin(6.*lon))
    depth=(.136+.065*core+.039*np.cos(4.*lon))
    pale=.494*np.exp(-mid*mid/(depth*depth))+.215*np.exp(-(mid/.342)**2)
    d1=mid+.014 - .044*np.sin(1.541+lon*4)-.017*np.sin(8.*lon+.936)+.009*fibres
    d2=mid-.077+.023*np.sin(5.*lon)+.017*np.cos(lon*11.1)
    dusty=(1.081*np.exp(-(d1/.038)**2)+.735*np.exp(-(d2/.013)**2))*(.287+.713*core)
    dusty*=.751+.249*np.cos(6.*lon)+.34*n+.1*fibres
    # Compact star clouds rise behind the winding dark dust.
    lum=(pale*arms+.439*central+np.exp(-mid*mid/.0048)*.218)
    lum*=np.exp(.208*arm_noise+.148*n+.089*fibres)
    lum*=np.exp(-np.maximum(0.,dust*.264+dusty)*1.37)
    lum+=np.exp(-(mid/.223)**2)*smooth(.498,1.64,n)*.146
    # Star groups integrated beneath the visible point-star distribution.
    clump=np.zeros_like(ix)
    for j in range(308):
        rad=round(rng.uniform(3,14))
        a=rng.integers(0,w)
        b=int(h/2+rng.normal()*43)
        dy,dx=np.mgrid[-rad:rad+1,-rad:rad+1]
        signal=np.exp(-(dx*dx+dy*dy)/(rad*rad*.183))
        clump[(b+dy)%h,(a+dx)%w]+=signal*rng.uniform(.045,.144)
    lum+=clump
    lum+=np.maximum(.0,rng.standard_normal(ix.shape)-1.5)**2*.219*lum
    taper=1.-smooth(.559,.759,np.abs(lat))
    lum*=taper
    red=lum/(.531+lum)
    green=(.514+.097*arm_noise+.086*fibres+.107*dust-.209*n+.144*core)*taper
    field=np.stack((red,green),axis=-1)
    data=np.uint8(np.round(np.clip(field,0.,1.)*255))
    data.tofile(D/'milky_way.land')
    print('band',data.shape,np.percentile(data[:,:,0],[10,50,75,90,95,99,100]))

def moon():
    n=256
    j,i=np.mgrid[0:n,0:n].astype(np.float32)+.5
    x=(i/n-.5)*2
    y=(j/n-.5)*2
    r=x*x+y*y
    z=np.sqrt(np.maximum(.0,1.-r))
    # Surface patches, with rough boundaries and a few overlapping basins.
    u=x+.069*noise(i,j,cells=(34,19,10,4,2),gain=.65)
    v=y+.074*noise(i,j,cells=(43,21,11,5,2),gain=.67)
    seas=np.zeros_like(i)
    for a,b,w,h in [
        (-.565,-.359,.315,.487),(-.175,-.496,.239,.276),(.261,-.404,.211,.185),
        (.435,-.158,.224,.18),(.719,-.256,.115,.145),(.31,.13,.154,.157),(.083,.048,.197,.116),
        (-.512,.141,.142,.126),(-.709,.066,.134,.297),(-.112,-.027,.112,.164),
        (-.569,.388,.075,.103),(.677,.081,.127,.139),(.861,-.398,.128,.196),
    ]:
        basin=smooth(1.257,.544,np.sqrt(((u-a)/w)**2+((v-b)/h)**2))
        seas=np.maximum(seas,basin)
    stone=noise(i,j,cells=(26,19,9,5,2,1),gain=.842)
    reflectance=.779-.328*seas+stone*.075
    # Rim, penumbra, sunward wall and central peak of each impact.
    for k in range(322):
        radius=.131*rng.power(.427)+.005
        if k>24:radius*=.451
        a=rng.uniform(-.941,.92); b=rng.uniform(-.926,.934)
        if a*a+b*b>.923:continue
        cx=int((a*.5+.5)*n);cy=int((b*.5+.5)*n)
        ax=round(radius*n*.711)+1
        lo=max(0,cx-ax); hi=min(n,cx+ax+1)
        up=max(0,cy-ax); dn=min(n,cy+ax+1)
        sl=np.s_[up:dn,lo:hi]
        xx=(x[sl]-a)/radius
        yy=(y[sl]-b)/radius
        d=np.sqrt(xx*xx+yy*yy)
        rim=np.exp(-((d-1.)/.109)**2)
        wall=np.exp(-((d-.791)/.155)**2)
        interior=1.-smooth(.641,.964,d)
        impact=(.093*rim+.154*wall*(.71*xx+.576*yy)-.046*interior+.069*np.exp(-(d/.15)**2))
        reflectance[sl]+=impact*(1.-seas[sl]*.554)
    # A long-rayed southern crater and a second smaller impact to the west.
    for a,b,rad in [(-.177,.671,.049),(-.397,-.194,.063)]:
        dx=x-a;dy=y-b;dist=np.sqrt(dx*dx+dy*dy)
        az=np.arctan2(dy,dx)
        streak=(np.maximum(0.,np.sin(13.*az+.63)+np.cos(21.*az+1.7)*.697+np.cos(47.*az)*.418)**2)*.046
        streak*=np.exp(-dist*4.859)*(.658+.096*stone)
        reflectance+=streak+.147*np.exp(-((dist-rad)/.011)**2)
    reflectance=gaussian_filter(reflectance,.449)
    data=np.uint8(np.round(np.clip(reflectance,.0,1.)*255))
    data.tofile(D/'basalt.land')
    print("moon",data.shape,np.percentile(data,[0,5,50,75,100]))
band()
moon()
