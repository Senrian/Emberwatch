"""Common mesh primitives for the contemporary east. No scene imports."""
from collections import defaultdict
from math import sin,cos,pi,sqrt
from houses29_mesh import Buffer,Model,O,RIGHT,UP,FWD,add,sub,mul,unit,mid,tint,pair,dot,cross,length,rgb,SCALE
from east29_structures_specs import LOTS,LANDMARKS,STREET

FAR,MID,NEAR=range(3)
# One indexed surface per LOD. Preserve real RGB tints and pack the
# per-face finish in alpha (the opaque shader never writes ALPHA).
FINISH={'steel':0,'plaster':1,'tile':2,'stone':3,'paper':4,'roof':5,
        'cloth':6,'glass':7,'flats':8,'tower':9,'bulb':10,'lamp':11,'red':12,
        'wood':13,'brick':14,'shade':15,'leaf':16,'front':17,'clear':18,'windscreen':18,'water':19,'corrugated':20,'loggia':21,'maple':22,'porcelain':23,'woven':6,'marble':24,'basketball':25,'indoor':26,'outdoor':27,'paintwork':28,'canopy':29,'rattan':30,'enamel':31,'fascia':32}
for _key in FINISH:SCALE.setdefault(_key,1.)
WHITE='efeede'
COOL='a8c0c2'
CREAM='cec5ab'
STONE='a5a69f'
SILVER='a8b1ad'
ALU='8a918d'
INK='272e31'
SLATE='434f56'
CHAR='3e4141'
GREY='6d756e'
BLUE='366386'
AQUA='3d766e'
RED='a83c29'
BRICK='8f472d'
RUST='884e37'
GOLD='d0a159'
ORANGE='df713a'
GREEN='517340'
YELLOW='dfad39'
WARM='ffdeb1'
GLASS='4a656b'
PINE='745135'
OAK='bf9267'
BROWN='48372b'

class Structure(Model):
    def __init__(self,kind,variant=0):
        super().__init__(kind,32509+list({**LOTS,**LANDMARKS,**STREET}).index(kind)*244+variant)
        self.kind=kind
        self.spec=LOTS.get(kind) or LANDMARKS.get(kind) or STREET[kind]
        self.geometry=[defaultdict(Buffer) for _ in range(3)]
        self.lod=FAR
        self.solids=[]
        self.pins={}
        self.variant=variant
        self.w=self.spec.w
        self.d=self.spec.d
        self.h=self.spec.h

    def face(self,pts,n,mat,c,uv=None,axes=None):
        # The front-facing surface uses the retained RGB per-vertex tint.
        if not uv:
            scale={'steel':1.62,'cloth':.7,'tile':1.,'plaster':2.82,'stone':2.16,'wood':1.86,'roof':1.,'brick':1.}.get(mat,1.)
            if not axes:
                normal=n if isinstance(n[0],(int,float)) else n[0]
                if abs(normal[1])>.72:axes=(RIGHT,FWD)
                elif abs(normal[2])>.49:axes=(RIGHT,UP)
                else:axes=(FWD,UP)
            uv=[(dot(q,axes[0])/scale,-dot(q,axes[1])/scale) for q in pts]
        normal=self.axis(n) if isinstance(n[0],(float,int)) else [self.axis(v) for v in n]
        target=self.geometry[self.lod]['clear' if mat=='clear' else 'skin']
        pts=[self.point(q) for q in pts]
        # Store four corner indices around the original finish code.
        # With the tiny bias, both truncation and round-to-nearest formats
        # preserve the same eight-bit word. No second UV stream is needed.
        index=FINISH[mat]
        corners=(len(pts)==4 and index<32 and isinstance(normal[0],(float,int))
                 and index in (0,1,2,3,5,6,8,13,14,20,28,29,31))
        base=int(index*255./32.+.5)
        def push(norm):
            count=len(target.tint)
            target.emit(pts,norm,uv,c)
            for k,i in enumerate(range(count+3,len(target.tint),4)):
                target.tint[i]=min(1.,(base+.34+(k if corners else 0))/255.)
        push(normal)
        if mat in ('leaf','cloth'):
            push(mul(normal,-1) if isinstance(normal[0],(int,float)) else [mul(v,-1) for v in normal])

    def slot(self,p,size,c,mat='steel',angle=.0):
        self.block(p,size,mat,c,(unit((cos(angle),sin(angle),0)),unit((-sin(angle),cos(angle),0)),FWD))

    def solid(self,p,dimensions):
        # Static collision shapes stay axis-aligned in the lot frame.
        ex=[self.axis((dimensions[0],0,0)),self.axis((0,0,dimensions[2]))]
        d=(abs(ex[0][0])+abs(ex[1][0]),dimensions[1],abs(ex[0][2])+abs(ex[1][2]))
        self.solids.append(tuple(round(v,5) for v in self.point(p)+d))

    def box(self,p,dimensions,c,mat='plaster',solid=False):
        self.block(p,dimensions,mat,c)
        if solid:self.solid(p,dimensions)

    def rod(self,a,b,r,c=ALU,mat='steel',n=7,cap=False):
        self.pipe(a,b,r,mat,c,n,cap=cap)

    def rail(self,p,w,h,g,d,c,mat='steel'):
        for s in (-1,1):
            self.block(add(p,(s*(w-g)*.5,0,0)),(g,h,d),mat,c)
            self.block(add(p,(0,s*(h-g)*.5,0)),(w-2*g,g,d),mat,c)

    def surface(self,x,y,z,w,h,c,mat='steel',columns=1.,rows=1.,u=0.,v=0.):
        if mat in ('glass','flats','tower','front','loggia'):
            # An integral UV shift preserves sash positions but gives each
            # window bank its own occupants, fabrics and light switches.
            a,b,depth=self.point((x,y,z))
            u+=round(a*3.78+b*1.33+depth*5.97)%43
            v+=round(a*8.21-b*4.11+depth*1.49)%37
        self.face([(x-w*.5,y+h*.5,z),(x+w*.5,y+h*.5,z),(x+w*.5,y-h*.5,z),(x-w*.5,y-h*.5,z)],
                  FWD,mat,c,uv=[(u,v),(u+columns,v),(u+columns,v+rows),(u,v+rows)])

    def plane(self,x,y,z,w,h,c,mat='steel',slope=0.):
        self.face([(x-w*.5,y+h*.5-slope*.5,z),(x+w*.5,y+h*.5+slope*.5,z),
                   (x+w*.5,y-h*.5+slope*.5,z),(x-w*.5,y-h*.5-slope*.5,z)],FWD,mat,c)

    def patio(self,x,y,z,w,d,c,mat='steel',angle=.0):
        xaxis=(cos(angle),0,-sin(angle));zaxis=(sin(angle),0,cos(angle))
        self.face([add(add((x,y,z),mul(xaxis,u*w*.5)),mul(zaxis,v*d*.5)) for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]],UP,mat,c)

    def disc(self,x,y,z,r,c,mat='steel',n=12):
        self.face([(x+r*cos(j*2*pi/n),y+r*sin(j*2*pi/n),z) for j in range(n)],FWD,mat,c)

    def blister(self,x,y,z,w,h,d,c,mat='steel',bottom=True):
        # A shallow projecting component can omit the hidden back face.
        self.plane(x,y,z,w,h,c,mat)
        for s in (-1,1):
            a=x+s*w*.5
            self.face([(a,y+h*.5,z-d),(a,y+h*.5,z),(a,y-h*.5,z),(a,y-h*.5,z-d)],mul(RIGHT,s),mat,tint(c,.913))
            if s<0 and not bottom:continue
            b=y+s*h*.5
            self.face([(x-w*.5,b,z-d),(x+w*.5,b,z-d),(x+w*.5,b,z),(x-w*.5,b,z)],mul(UP,s),mat,c)

    def wire(self,a,b,sag,r=.015,c=CHAR,n=9,wind=0):
        def at(t):
            return add(mid(a,b,t),(0,-sag*4*t*(1.-t),wind*sin(pi*t)))
        for u,v in pair(n):self.rod(at(u),at(v),r,c,'steel',5)
        return at

    def awning(self,p,w,d,drop,c,stripes=0):
        x,y,z=p
        count=stripes or int(w/.384)
        def at(t,v):
            return (x+(t-.5)*w,y-v*drop-.058*sin(pi*v),z+d*v)
        for j in range(count):
            l=j/count;r=(j+1)/count
            ink=c if not stripes or j%2==0 else 'f2e7ca'
            for u,v in pair(3):
                q=[at(l,u),at(r,u),at(r,v),at(l,v)]
                self.face(q,unit(cross(sub(q[3],q[0]),sub(q[1],q[0]))),'cloth',ink)
            def hem(t,s):
                return add(at((j+t)/count,1.),(0,-s*(.151+.039*sin(pi*t)),.011*s))
            for a,b in pair(3):
                self.face([hem(a,0),hem(b,0),hem(b,1),hem(a,1)],FWD,'cloth',ink)
        self.rod(at(0.,1.),at(1.,1.),.027,SILVER)
        for d0 in (.0,1.):
            self.rod(at(d0,0.),at(d0,1.),.022,ALU)
            self.rod(add(at(d0,0.),(0,-drop-.316,0)),at(d0,.916),.026,CHAR)

    def window(self,p,w,h,cols=2,c=SLATE,lintel=False,guard=False):
        x,y,z=p
        self.surface(x,y,z+.039,w,h,GLASS,'glass')
        self.rail((x,y,z+.072),w+.122,h+.114,.064,.139,c)
        for j in range(1,cols):
            self.block((x+(j/cols-.5)*w,y,z+.095),(.048,h,.097),'steel',c)
        self.block((x,y+.257*h,z+.087),(w,.044,.099),'steel',c)
        self.block((x,y-h*.5-.058,z+.103),(w+.229,.116,.275),'stone','85857b')
        if lintel:self.block((x,y+h*.5+.101,z+.073),(w+.311,.136,.194),'plaster',CREAM)
        if guard:
            for j in (-1,1):
                self.block((x,y+j*.397*h,z+.219),(w+.127,.042,.06),'steel',ALU)
            count=max(4,int(w/.158))
            for j in range(count+1):
                self.block((x+(j/count-.5)*w,y,z+.217),(.018,h,.023),'steel',SILVER)

    def condenser(self,p,c='b7b6a7',fan=True):
        x,y,z=p
        self.blister(x,y,z+.376,.873,.548,.367,c)
        self.blister(x,y+.242,z+.397,.917,.067,.421,ALU)
        self.plane(x+.237,y,z+.391,.046,.434,SILVER)
        self.plane(x+.319,y+.145,z+.392,.127,.058,BLUE)
        if fan:
            self.disc(x-.116,y,z+.387,.216,CHAR)
            for j in range(-4,5):
                self.plane(x-.116,y+j*.044,z+.398,.414*sqrt(1.-(j*.191)**2),.014,SILVER)
            self.disc(x-.116,y,z+.401,.046,ALU)
        else:
            for j in range(5):self.plane(x-.123,y+(j-2)*.073,z+.391,.51,.046,CHAR)
        for s in (-1,1):
            self.block((x+.298*s,y-.311,z+.179),(.047,.064,.41),'steel',GREY)
            self.beam((x+.298*s,y-.515,z),(x+.298*s,y-.336,z+.263),.048,.037,'steel',ALU,RIGHT)

    def chunks(self,fp):
        result=[]
        for lod,g in enumerate(self.geometry):
            if not g:continue
            self.base=g
            label=self.kind+('_v'+str(self.variant) if self.variant else '')+['_far','_mid','_near'][lod]
            result.append((label,self.dump(fp,label,False),len(g)))
        return result

    def validate(self):
        assert self.solids and self.geometry[FAR]
        for lod,g in enumerate(self.geometry):
            assert len(g)<=2
            for m,a in g.items():
                for v,size in [(0,self.spec.w),(2,self.spec.d)]:
                    lo=min(a.v[v::3]);hi=max(a.v[v::3])
                    assert max(abs(lo),abs(hi))<=size*.5+.0005,(self.kind,lod,m,v,lo,hi,size)
                top=max(a.v[1::3])
                assert top<self.spec.h+.001,(self.kind,lod,m,'height',top,self.spec.h)
        for x,y,z,w,h,d in self.solids:
            assert min(w,h,d)>0 and abs(x)+w*.5<=self.w*.5+.0001 and abs(z)+d*.5<=self.d*.5+.0001,(self.kind,x,z,w,d)
            spec=self.spec
            for px,py,pz in [spec.entry,spec.visitor,spec.npc]:
                if py<=0 or y+h*.5<.126 or y-h*.5>2.23:continue
                assert abs(px-x)>w*.5+.362 or abs(pz-z)>d*.5+.362,(self.kind,'blocked',px,pz,x,z,w,d)


    def softbox(self,p,size,r,c,mat='steel'):
        """Six panels, bevelled arrises and smooth corner normals."""
        axes=[RIGHT,UP,FWD]
        extent=[v*.5 for v in size]
        r=min(r,min(extent)*.936)
        half=[v-r for v in extent]
        for i in range(3):
            j=(i+1)%3;k=(i+2)%3
            for d in (-1,1):
                center=add(p,mul(axes[i],extent[i]*d))
                q=[add(add(center,mul(axes[j],s*half[j])),mul(axes[k],u*half[k])) for s,u in [(-1,-1),(1,-1),(1,1),(-1,1)]]
                self.face(q,mul(axes[i],d),mat,c)
                for u in (-1,1):
                    v=mul(axes[j],d)
                    w=mul(axes[k],u)
                    center=add(add(p,mul(v,half[j])),mul(w,half[k]))
                    q=[add(add(center,mul(normal,r)),mul(axes[i],sgn*half[i])) for normal,sgn in [(v,-1),(v,1),(w,1),(w,-1)]]
                    self.face(q,[v,v,w,w],mat,c,axes=(axes[i],unit(sub(w,v))))
        for x in (-1,1):
            for y in (-1,1):
                for z in (-1,1):
                    center=add(p,(x*half[0],y*half[1],z*half[2]))
                    n=[(x,0,0),(0,y,0),(0,0,z)]
                    self.face([add(center,mul(v,r)) for v in n],n,mat,c,uv=[(0.,0.),(r,.0),(.0,r)])

    def plant(self,p,h=.61,r=.185,tone=GREEN,clay='a86442',flowers=0):
        # One flared, turned ceramic pot, then swept lanceolate leaves.
        self.lathe(p,[(0,r*.651),(.075*h,r*.72),(.339*h,r*.918),(.351*h,r),(.401*h,r)],'stone',clay,9)
        self.pipe(add(p,(0,.392*h,0)),add(p,(0,.414*h,0)),.913*r,'shade',BROWN,9)
        for j in range(10):
            a=j*2.399
            span=(.183+.149*sin(j*.861))*h+.111*r
            hh=(.84+.163*sin(j*2.318))*h
            d=(cos(a),0,sin(a))
            side=(-sin(a),0,cos(a))
            def point(t,v):
                u=.084*h*sin(pi*t)
                y=.38*h+(hh-.38*h)*t+.14*h*sin(pi*t)-abs(v)*u*.376
                return add(add(add(p,mul(d,span*t*t+.086*r)),mul(side,u*v)),(0,y,0))
            green=tint(tone,.839+.247*sin(j*2.816))
            for t,u in pair(3):
                for k in (-1,1):
                    q=[point(t,.0),point(u,.0),point(u,k),point(t,k)]
                    if t==0:q=q[:3]
                    elif u==1:q=[q[0],q[1],q[3]]
                    n=unit(cross(sub(q[1],q[0]),sub(q[2],q[0])))
                    self.face(q,n,'leaf',green,axes=(UP,side))
            if flowers and j%3==0:
                q=point(1,.0)
                for k in range(5):
                    b=k*1.256
                    d=(cos(b)*.126*h,.044*h,sin(b)*.126*h)
                    n=(-sin(b)*.041*h,.031*h,cos(b)*.041*h)
                    self.face([q,add(q,n),add(q,d),sub(q,n)],UP,'leaf',flowers)
