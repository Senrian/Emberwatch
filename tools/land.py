import numpy as np, math
from scipy.ndimage import zoom, gaussian_filter, map_coordinates
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from pathlib import Path
from PIL import Image
dest=Path(__file__).resolve().parents[1]/'assets'/'north'
rng=np.random.default_rng(1214)
N=1537
p=np.linspace(-3072,3072,N,dtype=np.float32)
x,z=np.meshgrid(p,p)
def noise(g):
 raw=rng.standard_normal((g,g),dtype=np.float32)
 return zoom(raw,N/g,order=3)
def sm(a,b,t):
 u=np.clip((t-a)/(b-a),0.,1.)
 return u*u*(3.-2.*u)
def mix(a,b,r):return a+(b-a)*r
a=noise(16);b=noise(38);c=noise(115);d=noise(328); e=noise(652)
macro=noise(10)
ridge=abs(noise(16)+b*.15+c*.036+d*.011+e*.004)
detail=b*5+c*2.1+d*.62+e*.25
mount=sm(430,1640,-z)*.87+sm(680,1850,-x)*.86+sm(1030,1920,x)*.73+sm(1840,2570,-z)
m=np.maximum(0.,mount+.12*macro)*sm(1420,420,z)
hillshape=(.34+1.08*np.exp(-.98*ridge))*(1.+a*.21)*m
h=26+14*a+detail+hillshape*111+m*(detail*1.15+a*16)+sm(880,1890,-z)*50
h=gaussian_filter(h,1.48)+m*(c*2.5+d+e*.53)
for u,v,dx,dz,alt in [(1820,-1260,360,360,285),(2970,-1510,430,660,360),(-1015,-1970,370,540,303),(-2380,-1120,652,734,380),(-1820,-310,395,441,240),(-50,-2490,779,860,155),(763,-2080,443,524,218),(-1980,730,398,360,310)]:
 dist=np.hypot((x-u)/dx,(z-v)/dz)
 h+=alt*np.clip(1.-dist,0,1)**1.35
h=mix(h,21+detail+b*4,sm(500,200,np.hypot(x,z)))
# A long, broken shoreline and two inland lakes
coast=z-1090+104*np.sin(x*.005)+74*np.sin(x*.011)+a*114+b*48+c*21+d*6
h=mix(h,-44+a*7+b*3+detail*.22,sm(-107,144,coast))
for cx,cz,rx,rz in [(1090,507,454,353),(-755,490,277,184),(-1680,1040,340,313),(1810,-285,170,423)]:
 r=np.hypot((x-cx)/rx,(z-cz)/rz)+.07*b+.024*c+.02*d
 h=mix(h,-34+detail,sm(1.14,.58,r))
for cx,cz,rx,rz,lift in [(1380,1690,265,215,59),(1810,1470,107,144,82),(965,1480,119,87,58),(-1120,1740,203,161,74),(-210,1540,134,107,57),(60,1840,90,114,52),(1120,544,82,96,46)]:
 r=np.hypot((x-cx)/rx,(z-cz)/rz)+.1*b+.047*c+.018*d
 h=np.maximum(h,-48+lift*sm(1.37,.05,r)+detail*.9)
# control points: x,z,height and radius of each building footprint
points=[(0,0,0,190),(330,108,0,70),(660,-470,33,44),(1230,-835,117,42),(1280,135,3,46),(1580,920,54,34),(190,855,9,55),(-540,1170,19,48),(-1150,625,31,45),(-1350,0,178,46),(-840,-620,81,50),(-300,-895,90,43),(0,-1312,84,51),(-1280,-1630,219,46),(0,-1805,130,40),(1700,-1460,215,40),(1380,1690,19,47),(1120,544,9,21),(-1120,1740,18,27)]
paths=[
 [(178,0,0),(275,0,0),1,(474,-116,8),2,(917,-490,52),3,(1443,-989,143),15],
 [(350,-233,0),(442,-416,17),2,(768,-260,26),(1070,-150,21),4,(1620,305,22),(1720,604,27),5],
 [1,(495,320,20),(368,644,14),6,(-125,898,7),(-397,976,9),7,(-875,836,16),8],
 [(-180,0,0),(-340,0,8),(-480,195,16),(-800,88,37),(-1095,248,78),9],
 [8,(-1240,372,79),9,(-1045,-405,106),10,(-650,-835,84),11,(-133,-1117,93),(0,-1230,84),12],
 [(0,-179,0),(0,-295,4),(-142,-564,32),(-124,-729,58),11],
 [10,(-1198,-860,123),(-1375,-1250,175),13],
 [(0,-1545,84),14,(413,-1760,152),(936,-1720,154),(1362,-1510,204),15],
 [(0,174,0),(0,343,9),(128,538,23),6],
 ]
allpts=[]
for curve in paths:
 pts=np.array([points[v][:3] if isinstance(v,int) else v for v in curve],float)
 t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
 interp=CubicSpline(t,pts,bc_type="natural")
 allpts.append(interp(np.arange(0,t[-1],1.5)))
path=np.vstack(allpts)
tree=cKDTree(path[:,:2])
r,idx=tree.query(np.c_[x.ravel(),z.ravel()],workers=5,distance_upper_bound=132)
r=r.reshape(x.shape).astype('f')
y=path[np.minimum(idx.reshape(x.shape),len(path)-1),2].astype('f')
h=mix(h,y+.17*d+.1*e,sm(123,6,r))
for i,(cx,cz,lev,R) in enumerate(points):
 rad=np.hypot(x-cx,z-cz)
 h=mix(h,lev,sm(R+(107 if lev>77 else 60),R,rad))
# Narrow peninsulas on the southern tips
for cx,cz,level,wide in [(1280,225,-18,10),(-540,1268,-22,14),(1580,1065,-27,40)]:
 h=mix(h,level,sm(wide+63,wide,np.hypot(x-cx,z-cz)))
def rect(x1,x2,z1,z2,height,feather):
 global h
 dist=np.hypot(np.maximum(np.maximum(x1-x,0.),x-x2),np.maximum(np.maximum(z1-z,0.),z-z2))
 h=mix(h,height,sm(feather,0,dist))
rect(-235,235,-235,235,-.058,103)
rect(286,416,-265,225,0,92)
rect(295,365,-440,286,0,82)
rect(-578,578,-1576,-1255,84,199)
h=h.astype('<f4')
h.tofile(dest/'coast.land')
# Keep the continuous road signed distance for the landscape shader and vegetation.
road=(np.clip(np.minimum(r,63.5)*4,0,255)).astype('uint8')
road.tofile(dest/'coast.trail')
# Draw a relief chart directly from the same survey points used by collision and rendering.
dz,dx=np.gradient(h,4)
norm=1/np.sqrt(1+dx*dx+dz*dz)
illum=(.63+.55*dx+.42*dz)*norm
raw=np.dstack([x,z,h])
pal=np.array([[11,42,64],[23,86,112],[53,135,142],[211,185,124],[104,138,100],[53,109,79],[67,103,83],[117,110,80],[98,111,122],[173,188,191],[221,231,231],[240,245,247]])
yvals=np.array([-53,-18,-8.08,-8,1,20,45,78,132,155,225,396])
cols=np.stack([np.interp(h,yvals,v) for v in pal.T],axis=2)
cols=mix(cols,np.array([175,202,219]),(.47*sm(980,1480,-z)*sm(0,35,h))[:,:,None])
shade=np.where(h<-8,1.,(.73+.48*illum))
shade-=np.where(((h+1)%24<1.3)&(h>6),.12,0)
cols=cols*shade[:,:,None]
cols[(h>=-8)&(h<-5)]=[118,183,177]
cols[r<3.9]=[210,185,136]
# make the city walls and street grid readable
city=np.maximum(abs(x),abs(z))<192
cols[city]=[76,87,87]
cols[city&(((x%40)<5)|((z%40)<5))]=[118,129,117]
cols[city&(abs(np.maximum(abs(x),abs(z))-80)<5)]=[191,176,143]
cols[(abs(x-330)<16)&(abs(z)<184)]=[45,60,66]
cols[(abs(x)<548)&(abs(z+1420)<11)]=[46,58,69]
Image.fromarray(np.clip(cols[256:1280,256:1280],0,255).astype('uint8')).save(dest/'atlas.png')
print([(i,round(h[int((cz+3072)/4),int((cx+3072)/4)],1)) for i,(cx,cz,lev,R) in enumerate(points)])
print(h.min(),h.max(),r.min(),len(path))
