"""Bake two non-overlapping strips on the 4 m Godot grid and colour its relief.
Run after land.py, southern.py, west and airregion.py. No external map service.
The baked files ship in the game, Python is not a runtime dependency.
"""
import struct
from pathlib import Path
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[1] / "assets"
OUT = ROOT / "highroad"
OUT.mkdir(exist_ok=True)
N = 1537
h = np.fromfile(ROOT/'north/coast.land','<f4').reshape(N,N)
road = np.fromfile(ROOT/'north/coast.trail','u1').reshape(N,N)
for name,left,top,width,rows in [('south',278,960,1003,577),('west',0,0,273,N)]:
    with open(ROOT/name/(name+'.land'),'rb') as f:
        p = np.s_[top:top+rows,left:left+width]
        h[p]=np.fromfile(f,'<f4',width*rows).reshape(rows,width)
        road[p]=np.fromfile(f,'u1',width*rows).reshape(rows,width)
with open(ROOT/'south/airfields.land','rb') as f:
    for i in range(4):
        x0,z0,sx,sz = struct.unpack('<4i',f.read(16))
        h[z0:z0+sz,x0:x0+sx] = np.fromfile(f,'<f4',sx*sz).reshape(sz,sx)
# x, z, floor height, sheltered clearing radius
towns = [(-1856,-2544,277,57),(-548,-2328,184,54),(632,-2620,224,56),
         (1800,-2416,182,60),(2496,-1644,202,52),(2496,-796,81,65),
         (2496,636,52,70),(2596,1856,-1,51)]
def fade(a,b,r):
    t=np.clip((r-a)/(b-a),0,1)
    return t*t*(3-2*t)
# Waypoints bend around the glacial bowl, pass under the new gate and
# descend to the harbour. The two connectors meet existing land at grade.
paths=[
 [(-2828,-2404,245),(-2412,-2516,252),0,(-1476,-2472,242),(-1020,-2560,208),1,
  (-184,-2264,191),(177,-2366,204),2,(965,-2690,221),(1220,-2432,196),3,
  (2148,-2272,225),(2340,-1876,219),4],
 [4,(2494,-1416,163),(2494,-1309,142),(2494,-1180,117),(2372,-950,99),5,
  (2592,-452,77),(2432,-128,65),(2632,202,72),6,(2612,842,26),(2764,968,-3)],
 [(1248,-2048,float(h[256,1080])),(1316,-2184,162),(1512,-2276,177),3],
 [(2048,496,float(h[892,1280])),(2196,595,56),(2336,566,54),6],
 [(2456,1788,-4),(2530,1824,-1),7,(2640,1952,-5)]]
curves=[]
for row in paths:
    pts=np.array([towns[v][:3] if isinstance(v,int) else v for v in row])
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1))]
    curve=CubicSpline(t,pts,bc_type='natural')(np.arange(0,t[-1],1.))
    curves.append(curve)
path=np.vstack(curves)
path.astype('<f4').tofile(OUT/'postroad.trail')
tree=cKDTree(path[:,:2])
z,x=np.mgrid[-3072:3073:4,-3072:3073:4].astype('f')
margin=np.maximum(-z-2048,x-2048)
active=margin>0
u,v=x[active],z[active]
r,nearest=tree.query(np.c_[u,v],workers=2)
rng=np.random.default_rng(290411)
grain=gaussian_filter(rng.normal(size=h.shape).astype('f'),1.5)[active]
surface=h[active].copy()
def mound(a,b,wide,high):
    return np.exp(-((u-a)/wide)**2-((v-b)/high)**2)
# Carve a glacial cirque and exposed granite teeth, with a rolling
# eastern slope, a stepped lavender district and a chain of tidal skerries.
surface-=74*mound(-1816,-2690,242,115)
surface+=119*mound(-1488,-2820,99,170)+98*mound(-2268,-2702,87,160)
ice=np.hypot((u-632)/1.84,v+2832)+grain*4+np.sin(u*.064)*2
surface+=fade(210,136,ice)*(219.8+.013*grain-surface)
span=np.abs(u-(1726+40*np.cos(v*.02)))
surface-=fade(175,17,span)*fade(-2442,-2696,v)*108
surface+=109*mound(2096,-2564,105,210)+93*mound(2856,-1704,110,108)
surface+=57*mound(2792,-840,178,71)
terrace=fade(346,118,np.hypot(u-2420,v-690))
rise=44+(678-v)*.078+6*np.sin(u*.016+v*.01)
steps=4*(np.floor(rise/4)+fade(.46,.98,rise/4%1))
surface+=terrace*(steps-surface)
for a,b,wx,wz,peak in [(2596,1856,260,204,38),(2456,1696,93,84,31),(2840,1820,78,117,58),
 (2730,2200,161,106,93),(2514,2316,88,50,26),(2224,2472,134,171,67),(2332,2540,120,60,42),
 (2736,2692,164,92,30),(2280,1416,48,33,22),(2356,1370,49,56,45)]:
    reef=np.hypot((u-a)/wx,(v-b)/wz)
    dome=-23+(peak+23)*(1-np.minimum(1,reef+grain*.095+.056*np.sin(u*.065+v*.018)))**1.15
    surface=np.maximum(surface,dome)
# Continuous height across the two seams. Keep the same random order on all machines.
grade=path[nearest,2]
surface+=(grade+grain*.2-surface)*fade(104.,7.,r)
for a,b,y,radius in towns:
    dist=np.hypot(u-a,v-b)
    surface+=(y-surface)*fade(radius+(42 if y<0 else 82),radius,dist)
# Smooth the saddle through the eastern curtain wall to maintain clearance.
gate=np.hypot(u-2494,(v+1309)*.55)
surface+=(142-surface)*fade(47,14,gate)
w=fade(0,95,margin[active])
h[active]+=(surface-h[active])*w
road[active]=np.minimum(road[active],np.clip(r*4,0,255).astype('u1'))
for name,tile in [('rim',np.s_[:256,:]),('cape',np.s_[256:,1281:])]:
    with open(OUT/(name+'.land'),'wb') as f:
        h[tile].astype('<f4').tofile(f)
        road[tile].tofile(f)
# Encode a relief layer for the in-game atlas from the same elevations.
dz,dx=np.gradient(h,4)
light=(.6+.62*dx+.41*dz)/np.sqrt(1+dx*dx+dz*dz)
pal=np.array([[13,43,66],[29,90,112],[53,135,142],[231,211,163],[123,149,98],
 [57,109,79],[76,111,87],[125,120,92],[95,109,119],[170,187,188],[221,231,231],[244,248,251]])
ys=[-53,-18,-8.08,-8,1,20,45,78,132,155,225,510]
rgb=np.stack([np.interp(h,ys,v).astype('f') for v in pal.T],axis=2)
rgb+=((np.array([175,204,220])-rgb)*(.49*fade(-950,-2020,z)*(h>=0))[:,:,None]).astype('f')
rgb*=np.where(h<-8,1.,.72+.52*light)[:,:,None]
rgb[(h>8)&((h%32)<1.25)]*=.87
rgb[(h>=-8)&(h<-5)]=[118,183,177]
rgb[road<15]=[226,190,136]
rgb[:1536,:1536].clip(0,255).astype('u1').tofile(OUT/'relief.land')
print('Surface',h.min(),h.max(),'road metres',len(path),'raised islands',int(((h>=-8)&active).sum())*16)
