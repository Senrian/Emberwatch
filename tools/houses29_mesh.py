"""Indexed village mesh primitives. +Y is up, +Z is the street side."""
from array import array
from collections import defaultdict
from math import sin, cos, pi, sqrt
from random import Random
from struct import pack

RIGHT,UP,FWD=(1,0,0),(0,1,0),(0,0,1)
O=(0,0,0)
DARK='633f27'
BARK='a67852'
OAK='d7ab76'
WASH='fff1d1'
SLATE='9bacae'
IRON='423f39'
BRASS='d39445'
SNOW='e3ebf2'
BURLAP='d9c8aa'
SHADOW='292524'
RED='9f4133'
GREEN='487247'

def add(a,b):return (a[0]+b[0],a[1]+b[1],a[2]+b[2])
def sub(a,b):return (a[0]-b[0],a[1]-b[1],a[2]-b[2])
def mul(a,n):return (n*a[0],n*a[1],n*a[2])
def dot(a,b):return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def length(v):return sqrt(dot(v,v))
def unit(v):return mul(v,1./length(v))
def mid(a,b,t=.5):return add(a,mul(sub(b,a),t))
def rgb(hexcode):
    if type(hexcode)!=str:return hexcode
    return tuple(i/255. for i in bytes.fromhex(hexcode))
def tint(c,a):
    return tuple(min(1.,max(.002,x*a)) for x in rgb(c))
def seq(n):return range(n+1)
def pair(n):
    return ((i/n,(i+1)/n) for i in range(n))
def write_s(f,label):
    b=label.encode('ascii')
    f.write(pack('<I',len(b))+b)

# UV scale in metres. Preserve real wood grain direction for timbers,
# world-up alignment for masonry, slope direction for slate shingles.
SCALE={'boards':2.35,'paint':1.98,'stone':2.72,'tile':2.7,'wall':2.2,
 'oak':1.46,'plaster':3.1,'roof':3.15,'iron':.97,'snow':1.56,
 'copper':1.,'ceramic':.74,'char':1.1,'soft':.53,'room':1.45,'pane':1.,
 'leaf':1.,'bulb':1.,'fabric':.72,'cloth':1.,'sail':1.,'shoji':1.,'glass':1.,'brick':1.72}

class Buffer:
    def __init__(self):
        self.v=array('f');self.norm=array('f');self.uv=array('f');self.tint=array('f');self.ids=array('i')

    def emit(self,pts,normal,uvs,c):
        i=len(self.v)//3
        for idx,p in enumerate(pts):
            n=normal if len(normal)==3 and isinstance(normal[0],(float,int)) else normal[idx]
            self.v.extend(p)
            self.norm.extend(n)
            self.uv.extend(uvs[idx])
            self.tint.extend(rgb(c));self.tint.append(1.)
        for v in range(1,len(pts)-1):
            # Engines use clockwise front faces. Keep all user-specified
            # normals facing out, even on the mirrored side of a roof.
            n=cross(sub(pts[v],pts[0]),sub(pts[v+1],pts[0]))
            if dot(n,n)<1e-14:continue
            target=normal if isinstance(normal[0],(int,float)) else normal[0]
            if dot(n,target)>0:self.ids.extend([i,i+v+1,i+v])
            else:self.ids.extend([i,i+v,i+v+1])
    def dump(self,f):
        assert min(self.ids)>=0 and max(self.ids)<len(self.v)//3
        f.write(pack('<II',len(self.v)//3,len(self.ids)))
        for a in [self.v,self.norm,self.uv,self.tint,self.ids]:a.tofile(f)

class Model:
    def __init__(self,style,seed):
        self.style=style
        self.rng=Random(seed)
        self.base=defaultdict(Buffer)
        self.near=defaultdict(Buffer)
        self.set_frame()
        self.fine=False

    def set_frame(self,p=O,rot=0.):
        self.p=p
        self.x=(cos(rot),0,-sin(rot))
        self.z=(sin(rot),0,cos(rot))

    def axis(self,v):
        return (v[0]*self.x[0]+v[2]*self.z[0],v[1],v[0]*self.x[2]+v[2]*self.z[2])
    def point(self,p):
        return add(self.p,self.axis(p))

    def face(self,pts,n,mat,c,uv=None,axes=None):
        target=self.near if self.fine else self.base
        if not uv:
            s=SCALE[mat]
            if not axes:
                if abs(n[1])>.72:axes=(RIGHT,FWD)
                elif abs(n[2])>.49:axes=(RIGHT,UP)
                else:axes=(FWD,UP)
            uv=[(dot(q,axes[0])/s,-dot(q,axes[1])/s) for q in pts]
        normal=self.axis(n) if type(n[0]) in [float,int] else [self.axis(v) for v in n]
        target[mat].emit([self.point(q) for q in pts],normal,uv,c)

    def plane(self,a,b,c,d,n,mat,colour):
        self.face((a,b,c,d),n,mat,colour)

    def block(self,p,extent,mat='oak',c=BARK,axes=(RIGHT,UP,FWD),grain=False):
        basis=[mul(v,d*.5) for v,d in zip(axes,extent)]
        for i in range(3):
            u,v=(i+1)%3,(i+2)%3
            for sign in (-1,1):
                q=add(p,mul(basis[i],sign))
                pts=[add(add(q,mul(basis[u],a)),mul(basis[v],b)) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
                # Grain runs along the beam's local X axis.
                orient=(axes[v],axes[u]) if (v==0 or (not grain and abs(axes[u][1])>.5)) else (axes[u],axes[v])
                self.face(pts,mul(axes[i],sign),mat,c,axes=orient)

    def beam(self,a,b,h,w=None,mat='oak',c=BARK,normal=FWD):
        x=unit(sub(b,a))
        if abs(dot(x,normal))>.98:normal=UP
        y=unit(cross(normal,x));z=cross(x,y)
        self.block(mid(a,b),(length(sub(a,b)),h,w or h),mat,c,(x,y,z),True)

    def pipe(self,a,b,r,mat='iron',c=IRON,n=8,end=None,cap=True):
        v=unit(sub(b,a))
        x=unit(cross(v,UP if abs(v[1])<.94 else FWD))
        z=unit(cross(x,v))
        ra=r
        rb=r if end is None else end
        u=length(sub(b,a))/SCALE[mat]
        ring=[add(mul(x,cos(2*pi*i/n)),mul(z,sin(2*pi*i/n))) for i in seq(n)]
        row0=[add(a,mul(d,ra)) for d in ring]
        row1=[add(b,mul(d,rb)) for d in ring]
        for i in range(n):
            j=i+1
            self.face((row0[i],row0[j],row1[j],row1[i]),(ring[i],ring[j],ring[j],ring[i]),mat,c,
                      [(0.,i*.15),(0.,j*.15),(u,j*.15),(u,i*.15)])
        if cap:
            self.face(row0[:-1],mul(v,-1),mat,c,axes=(x,z))
            self.face(row1[:-1],v,mat,c,axes=(x,z))

    def arch(self,p,r,thickness,depth,mat,c,count=16,first=0.,last=pi):
        for a,b in pair(count):
            angles=[first+(last-first)*t for t in [a,b]]
            q=[add(p,(r*cos(t),r*sin(t),0)) for t in angles]
            self.beam(q[0],q[1],thickness,depth,mat,c)

    def lathe(self,p,profile,mat,c,n=10):
        for (h0,r0),(h1,r1) in zip(profile,profile[1:]):
            self.pipe(add(p,(0,h0,0)),add(p,(0,h1,0)),r0,mat,c,n,r1,False)
        for idx,sign in [(0,-1),(-1,1)]:
            h,r=profile[idx]
            self.face([add(p,(r*cos(2*pi*j/n),h,r*sin(2*pi*j/n))) for j in range(n)],mul(UP,sign),mat,c,axes=(RIGHT,FWD))

    def dump(self,fp,name,near):
        write_s(fp,name)
        mats=self.near if near else self.base
        fp.write(pack('<I',len(mats)))
        for m,buf in mats.items():
            write_s(fp,m)
            buf.dump(fp)
        return sum(len(s.ids)//3 for s in mats.values())
