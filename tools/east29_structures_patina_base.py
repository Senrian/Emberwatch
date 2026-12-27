"""Shared street-level details. No support surface, door or collision changes."""
from contextlib import contextmanager
from math import atan2
from east29_structures import *
from east29_structures_furnishings import turning
from east29_structures_commerce import FRONT,COLOURS
from east29_structures_patina_print import Letterpress

INK_PRESS=Letterpress
BONE='eadfc7'
CANARY='e1ad39'
PUMPKIN='d96533'
PORCELAIN='e9e6df'
ALGAE='4c7854'
CRIMSON='9e3329'
CARBON='262924'
CABLE='343535'
TURQUOISE='347474'
OIL='5b613e'
BRASS='b98e4a'
BLUE_SLIP='234b6f'
FROST='bec8c9'
MIST='e1dfd3'
MAPLE='ae7751'
SALMON='d48166'
LEMON='d9a538'
CLAY='995d41'
SILK='e68c3e'
TILE='c1b39d'
TAU=2*pi

TECHNIQUES={
    'steel':0,'stone':1,'wood':2,'paper':3,'shade':4,'cloth':5,'porcelain':6,
    'lamp':7,'white_ink':8,'carbon_ink':9,'led':10,'condensers':11,
    'silk':12,'display':13,'tin':14,'guard':15,'leaf':16,'end_grain':17,
    'air':18,'heater':19,'product':20,'tread':21,'ticker':22,'drop':23,'noodles':24,'steamed':25,'fruit':26,'coffee':27,'fan_blade':28,'barcode':29,'signal':30,
}

class Trim(Structure):
    methods=TECHNIQUES
    def __init__(self,kind,variant,press):
        super().__init__(kind,variant)
        self.lod=NEAR
        self.press=press
        self.key=kind+('_v'+str(variant)if variant else '')
        self.decals=self.base['detail']

    @contextmanager
    def frame(self,p=O,angle=.0):
        saved=(self.p,self.x,self.z)
        self.set_frame(self.point(p),atan2(self.z[0],self.z[2])+angle)
        try:yield
        finally:self.p,self.x,self.z=saved

    def face(self,pts,n,mat,c,uv=None,axes=None):
        if not uv:
            if not axes:
                v=n if isinstance(n[0],(int,float)) else n[0]
                if abs(v[1])>.73:axes=(RIGHT,FWD)
                elif abs(v[2])>.468:axes=(RIGHT,UP)
                else:axes=(FWD,UP)
            uv=[(dot(a,axes[0]),-dot(a,axes[1]))for a in pts]
        q=[self.point(v)for v in pts]
        normal=self.axis(n)if isinstance(n[0],(int,float))else [self.axis(v)for v in n]
        def push(norm):
            start=len(self.decals.tint)
            ids=self.decals.ids
            begin=len(ids)
            self.decals.emit(q,norm,uv,c)
            if not isinstance(norm[0],(int,float)):
                # At short cable elbows the first corner can be nearly
                # tangent to the face. Follow all three shading normals.
                for i in range(begin,len(ids),3):
                    a,b,d=(idx-start//4 for idx in ids[i:i+3])
                    n=add(norm[a],add(norm[b],norm[d]))
                    if dot(cross(sub(q[b],q[a]),sub(q[d],q[a])),n)>0.:
                        ids[i+1],ids[i+2]=ids[i+2],ids[i+1]
            for k in range(start+3,len(self.decals.tint),4):self.decals.tint[k]=(self.methods[mat]+.03125)/32.
        push(normal)
        if mat in ('leaf','cloth'):
            push(mul(normal,-1.) if isinstance(normal[0],(int,float)) else [mul(t,-1.)for t in normal])

    def text(self,x,y,z,max_w,h,words,bg,mode='white_ink',slope=.0):
        u0,v0,u1,v1,aspect=self.press.plate(words)
        h=min(h,max_w/aspect)
        w=min(max_w,h*aspect)
        q=[(x-w*.5,y+h*.5-slope*.5,z),(x+w*.5,y+h*.5+slope*.5,z),
           (x+w*.5,y-h*.5+slope*.5,z),(x-w*.5,y-h*.5-slope*.5,z)]
        self.face(q,FWD,mode,bg,uv=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)])

    def ticket(self,x,y,z,w,h,word,bg=CRIMSON,mode='white_ink'):
        self.plane(x,y,z,w,h,bg,'paper')
        self.text(x,y,z+.003,w*.887,h*.708,word,bg,mode)

    def curved(self,path,radius,c,mat='steel',n=6):
        # Rolled copper and insulated cable with a shared cross-section.
        prev=None
        for i,v in enumerate(path):
            t=unit(sub(path[min(i+1,len(path)-1)],path[max(i-1,0)]))
            e=prev[0][1]if prev else min((UP,FWD,RIGHT),key=lambda axis:abs(dot(t,axis)))
            b=unit(cross(t,e))
            a=unit(cross(b,t))
            current=[]
            for j in range(n+1):
                k=TAU*j/n
                norm=add(mul(a,cos(k)),mul(b,sin(k)))
                current.append((add(v,mul(norm,radius)),norm,(j/n,i/(len(path)-1))))
            if prev is not None:
                for j in range(n):
                    q,nrm,uv=zip(prev[j],prev[j+1],current[j+1],current[j])
                    self.face(q,nrm,mat,c,uv=uv)
            prev=current

    def ac_face(self,x,y,z,variant=0):
        # A single panel on the original punched case. The shader draws the
        # grille, bearing, shaded rotating blades and age in one sample.
        self.surface(x-.116,y,z+.403,.537,.427,'d5d1b8','condensers')
        self.blister(x+.312,y+.144,z+.404,.163,.079,.022,BLUE_SLIP)
        self.text(x+.312,y+.146,z+.408,.139,.044,'清风',BLUE_SLIP)
        self.blister(x+.316,y-.081,z+.396,.084,.177,.014,'c3c4b7')
        for j in range(4):
            self.plane(x+.317,y-.046-j*.028,z+.402,.066,.009,SLATE)
        # A rubber elbow clears the side of the unit. A second hose is
        # wrapped in off-white insulation and held by a wall cleat.
        if variant:
            self.curved([(x+.392,y-.092,z+.134),(x+.571,y-.141,z+.181),
                         (x+.637,y-.093,z+.176),(x+.712,y+.084,z+.117),
                         (x+.784,y+.146,z-.014)],.029,'c5c5b4','steel',5)
            self.curved([(x+.392,y-.133,z+.133),(x+.529,y-.211,z+.154),
                         (x+.668,y-.176,z+.127),(x+.792,y+.133,z-.014)],.014,CHAR,'shade',4)
            self.blister(x+.737,y+.064,z+.156,.077,.044,.127,SLATE)

    def leaves(self,p,h=.447,r=.164,c=ALGAE):
        turning(self,p,[(.0,r*.627),(.337*h,r),(.379*h,r*.944)],'porcelain',CLAY,7)
        self.pipe(add(p,(0,.363*h,.0)),add(p,(0,.393*h,.0)),r*.864,'shade',BROWN,7)
        for j in range(7):
            t=2.397*j
            q=add(p,(.0,h*.379,.0))
            d=(cos(t),0.,sin(t))
            lateral=mul((sin(t),0.,-cos(t)),.102*h)
            b=add(q,add(mul(d,.431*h),(0.,h*(.398+.211*cos(j*1.759)),.0)))
            m=add(mid(q,b),(.0,.134*h,.0))
            self.face([q,add(m,lateral),b,sub(m,lateral)],UP,'leaf',tint(c,.892+.271*sin(j*2.149)))

    def verify(self):
        assert len(self.base)==1 and not self.solids
        for i,size in [(0,self.w),(2,self.d)]:
            values=self.decals.v[i::3]
            lo=min(values)
            hi=max(values)
            assert max(abs(lo),abs(hi))<=size*.5+.0005,(self.key,i,lo,hi,size)
        assert min(self.decals.v[1::3])>-.1
        assert max(self.decals.v[1::3])<=self.h+.001
        # Corner checks for every added triangle entering body height.
        for p in [self.spec.visitor,self.spec.npc,self.spec.entry]:
            if p[1]<=.0:continue
            for i in range(0,len(self.decals.v),3):
                x,y,z=self.decals.v[i:i+3]
                assert y>.0
                if y<.141 or y>2.127:continue
                assert (p[0]-x)**2+(p[2]-z)**2>.422**2,(self.kind,p,x,y,z)
        n=len(self.decals.ids)//3
        assert n>0 and n<16000,(self.kind,n)
        return n
