"""Survey the southern coastal range without moving the old sailing channel.

The two floats in south_grade.gd and the arrays below use the same 50 m
parabolic transition at either end. Rebuild coast.land before running this.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[1] / 'assets'
DEST = ROOT / 'south'
DEST.mkdir(exist_ok=True)
rng = np.random.default_rng(20261226)
X, Z = -1960, 768
x, z = np.meshgrid(np.arange(X, 2049, 4, dtype='f'), np.arange(Z, 3073, 4, dtype='f'))
def read(ext, fmt):
    full = np.fromfile(ROOT / 'north' / ('coast.' + ext), fmt).reshape(1537, 1537)
    return full[960:, 278:1281].astype('f')

def mix(a,b,t): return a+(b-a)*t
def step(a,b,t):
    f = np.clip((t-a)/(b-a), 0, 1)
    return f*f*(3.-2.*f)
def noise(size):
    a, b = (z-Z)/size, (x-X)/size
    lattice = rng.standard_normal((int(a.max())+4, int(b.max())+4)).astype('f')
    return map_coordinates(lattice, [a+1,b+1], order=3)
def radial(xx,zz,rx,rz): return np.hypot((x-xx)/rx, (z-zz)/rz)

prior=read('land','<f4')
road=read('trail','uint8')*.25
b,c,d,e,f = [noise(t) for t in (207.,86.,37.,17.,7.)]
rough = c*2.8+d*1.43+e*.72+f*.26
woods = 14+b*6+c*5+d*2+e*.82+f*.28
for u,v,rx,rz,h in [(-1570,2240,447,438,116),(-999,2410,355,467,88),(-502,2525,345,351,69),
                    (-341,2211,404,176,67),(33,2247,279,189,53),(448,2272,291,162,86),
                    (814,2344,429,260,98),(1211,2460,510,231,128),(1299,2378,242,305,65)]:
    r = radial(u,v,rx,rz)+.048*c+.021*d+.008*e
    woods += h*np.maximum(1-r,0)**1.23
shore = 2760+66*np.sin(x/114)+56*np.sin(x/241)+34*c+14*d+7*e+3*f
shore = mix(shore,2684+20*np.sin((x-136)/119)+3*e,step(276,52,abs(x-136)))
north = 2103+52*np.sin(x/375)+23*c+12*d+4*f
width = np.minimum(shore-z, z-north)
width = np.minimum(width,1656-x-abs(z-2380)*.42+67*b+17*d)
width = np.minimum(width,x+1817+46*c+23*d)
# The old islands become the inner passage. Preserve the charted deep fairway.
mass=step(-82,69,width)*step(1986,2109,z)
h=mix(prior,woods,mass)
# Join to the old cape with a continuous walkable spine.
neck=-1787+np.sin(z*.007)*58+np.sin(z*.019)*17
a=step(170,-5,abs(x-neck)+14*d-88*step(1940,2350,z))*step(804,1040,z)*step(2640,2184,z)
h=mix(h, np.maximum(h,31+14*b+7*c+rough),a)
# Tidal skerries break the outer silhouette.
for u,v,rx,rz,h0 in [(716,2912,130,70,43),(999,2816,87,64,33),(540,2870,86,107,62),
                     (-540,2798,197,103,54),(-1436,2975,182,124,68),(-1360,2870,71,75,45),
                     (-246,2964,83,44,8),(1468,2816,168,89,39),(1664,2195,127,88,39)]:
    hill=h0-(h0+43)*np.clip(radial(u,v,rx,rz)+.07*d+.04*e,0,1)
    h=np.where(hill> -43,np.maximum(h,hill+rough),h)

itinerary=[(-1840,920,48),(-1834,1032,25),(-1796,1236,21),(-1736,1408,16),
           (-1798,1600,23),(-1808,1844,18),(-1716,2088,24),(-1536,2228,40),
           (-1336,2316,51),(-1152,2268,42),(-944,2228,38),(-774,2252,34),(-536,2304,35)]
def footpath(points, bank):
    global h,road
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    pts=CubicSpline(t,points,bc_type='natural')(np.arange(0,t[-1],1.2)).astype('f')
    r,index=cKDTree(pts[:,:2]).query(np.column_stack([x.ravel(),z.ravel()]),workers=2,distance_upper_bound=bank+1)
    r=r.reshape(x.shape).astype('f')
    alt=pts[np.minimum(len(pts)-1,index),2].reshape(x.shape)
    h=mix(h,alt+.1*f,step(bank,4,r))
    road=np.minimum(road,r)
footpath(itinerary,86.)
footpath([(136,2544,9),(169,2615,5),(216,2662,-3)],35)
footpath([(748,2348,68),(910,2423,72),(1060,2510,66),(1280,2586,54),(1492,2512,26)],59)
for cx,cz,alt,r in [(-536,2304,35,70),(136,2544,9,59),(748,2348,68,61)]:
    h=mix(h,alt,step(r+75,r+4,np.hypot(x-cx,z-cz)))
def grade(xx,x0,x1,z0,z1,y0,y1,l0,l1):
    rail_z=mix(z0,z1,step(x0,x1,xx))
    length=x1-l1-x0-l0
    s=np.clip(xx-x0-l0,0,length)
    run=np.where(s<50,s*s*.01,np.where(s>length-50,length-50-(length-s)**2*.01,s-25))
    return rail_z,mix(y0,y1,run/(length-50))
za,ya=grade(x,-536,136,2304,2544,35,9,78,67)
zb,yb=grade(x,136,748,2544,2348,9,68,67,69)
rail=np.where(x<136,za,zb)
level=np.where(x<136,ya,yb)
delta=np.hypot(z-rail, x-np.clip(x,-592,804))
h=mix(h,level,step(51,11,delta))
road=np.minimum(road,delta)
blend=step(X,X+36,x)*step(Z,Z+40,z)*step(2048,1875,x)
h=mix(prior,h,blend)
road=mix(read('trail','uint8')*.25,road,blend)
assert h.shape==(577,1003) and np.isfinite(h).all()
assert np.allclose(h[delta<9],level[delta<9],atol=.0001)
assert np.allclose(prior[(z<1984)&(x> -1400)],h[(z<1984)&(x> -1400)])
with (DEST/'south.land').open('wb') as file:
    h.astype('<f4').tofile(file)
    np.clip(np.rint(road*4.),0,255).astype('uint8').tofile(file)
print('South',h.shape,'min/max',h.min(),h.max(),'new land km2',((h>=-8)&(prior< -8)).sum()*16e-6)
