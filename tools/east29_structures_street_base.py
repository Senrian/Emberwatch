"""Low-overhead street props with three additive indexed render levels."""
from east29_structures import *
from east29_structures_furnishings import turning,upholstered

TYRE='272929'
TRIM='515658'
HUB='b0b5ab'
WICKER='bf8e51'
CANVAS='d0c6a5'
PAINT='e4e3df'
ENAMEL='ece7dc'
NIGHT='292e2d'
RUBBER='343633'

class Fixture(Structure):
    def __init__(self,kind,variant=0):
        super().__init__(kind,variant)
        getattr(self,kind)()
        self.set_frame()
        self.validate()
        assert all(len(d)==1 and 'skin' in d for d in self.geometry)

    def curve(self,points,r,c,mat='steel',n=6):
        for a,b in zip(points,points[1:]):
            self.pipe(a,b,r,mat,c,n,cap=False)

    def drape(self,point,t0,t1,u0,u1,tone,offset=.0):
        coords=((t0,u0),(t1,u0),(t1,u1),(t0,u1))
        eps=.0001
        def normal(t,u):
            v=sub(point(t,u+eps),point(t,u-eps))
            w=sub(point(t+eps,u),point(t-eps,u))
            return unit(cross(v,w))
        normals=[normal(t,u) for t,u in coords]
        vertices=[add(point(t,u),(0,0,offset)) for t,u in coords]
        self.face(vertices,normals,'cloth',tone,uv=coords)

    def hose(self,points,r,c,mat='shade',steps=4):
        # Interpolating spline with a common ring at each joint; caps hidden
        # inside the hose connectors. Short spans prevent polygonal corners.
        rings=[]
        segments=6
        for j in range(len(points)-1):
            a,b=points[max(j-1,0)],points[j]
            d,e=points[j+1],points[min(len(points)-1,j+2)]
            m=mul(sub(d,a),.5);k=mul(sub(e,b),.5)
            for i in range(steps+(j==len(points)-2)):
                t=i/steps
                blend=t*t*(3.-2.*t)
                q=add(mid(b,d,blend),add(mul(m,t*(1-t)**2),mul(k,(t-1)*t*t)))
                axis=unit(add(mul(sub(d,b),6.*t*(1.-t)),add(mul(m,(1.-t)*(1.-3.*t)),mul(k,t*(3.*t-2.)))))
                hint=rings[-1][0][1] if rings else min((RIGHT,FWD,UP),key=lambda v:abs(dot(v,axis)))
                north=unit(cross(axis,hint));east=unit(cross(north,axis))
                ring=[]
                for edge in range(segments+1):
                    angle=edge*2.*pi/segments
                    n=add(mul(north,sin(angle)),mul(east,cos(angle)))
                    ring.append((add(q,mul(n,r)),n,(edge/segments,(j+t)/len(points))))
                if rings:
                    for edge in range(segments):
                        vertices,normals,tex=zip(rings[-1][edge],rings[-1][edge+1],ring[edge+1],ring[edge])
                        self.face(vertices,normals,mat,c,uv=tex)
                rings.append(ring)

    def wheel_band(self,p,radius,profile,n,mat,c):
        """Revolve a true tread profile across the axle, around local X."""
        x,y,z=p
        rows=[]
        for i,(u,v) in enumerate(profile):
            a,b=profile[max(0,i-1)],profile[min(i+1,len(profile)-1)]
            du=b[0]-a[0]
            dv=b[1]-a[1]
            points=[]
            for k in range(n+1):
                angle=2*pi*k/n
                sy=sin(angle);cz=cos(angle)
                q=(x+u,y+sy*radius*v,z+cz*radius*v)
                normal=unit((-dv*radius,du*sy,du*cz))
                points.append((q,normal,(k/n,i*.078)))
            rows.append(points)
        for edge,following in zip(rows,rows[1:]):
            for i in range(n):
                vertices,normals,tex=zip(edge[i],edge[i+1],following[i+1],following[i])
                self.face(vertices,normals,mat,c,uv=tex)

    def axle(self,p,r,w,spokes=False,fender=False):
        x,y,z=p
        half=w*.5
        previous=self.lod
        self.lod=FAR
        if spokes:
            self.wheel_band(p,r,[(-half,.892),(-half,1.),(half,1.),(half,.892),(0,.887)],20,'shade',TYRE)
        else:
            self.wheel_band(p,r,[(-half,.535),(-half,.852),(-half*.847,.976),(half*.847,.976),
                                 (half,.852),(half,.535)],14,'shade',TYRE)
            self.pipe((x-half,y,z),(x+half,y,z),.571*r,'steel',TRIM,12)
        self.lod=MID
        if spokes:
            self.wheel_band(p,r,[(-.73*half,.87),(-.73*half,.916),(.73*half,.916),(.73*half,.87)],21,'steel',HUB)
            self.pipe((x-.063,y,z),(x+.063,y,z),.041,'steel',CHAR,9)
            self.lod=NEAR
            for j in range(20):
                a=2*pi*j/20.
                direction=(0,sin(a),cos(a))
                p0=(x+(-1)**j*.042,y,z)
                q=add(p,mul(direction,.894*r))
                t=(0,.0024*cos(a),-.0024*sin(a))
                vertices=[add(p0,t),sub(p0,t),sub(q,t),add(q,t)]
                for side in (-1,1):self.face(vertices,(side,0,0),'steel',SILVER)
        else:
            for s in (-1,1):
                x0=x+s*half
                self.pipe((x0,y,z),(x0+.023*s,y,z),.519*r,'steel',HUB,12)
                self.pipe((x0+.02*s,y,z),(x0+.038*s,y,z),.279*r,'steel',ALU,10)
                self.lod=NEAR
                for k in range(6):
                    yy=y+.389*r*sin(pi*k/3)
                    zz=z+.389*r*cos(pi*k/3)
                    self.pipe((x0+.019*s,yy,zz),(x0+.039*s,yy,zz),.045*r,'steel',CHAR,5)
                self.lod=MID
        if fender:
            for a,b in pair(14):
                def q(t,u):
                    ang=-.183+t*3.272
                    return (x+u*(half+.027),y+1.09*r*sin(ang),z+1.09*r*cos(ang))
                pts=[q(a,-1),q(b,-1),q(b,1),q(a,1)]
                normal=(0,sin(-.183+1.636*(a+b)),cos(-.183+1.636*(a+b)))
                self.face(pts,normal,'paintwork',PAINT)
                self.face(pts,mul(normal,-1),'steel',GREY)
        self.lod=previous

    def parasol(self,x,z,y,r,c='e8e3d9',height=.594,segments=12):
        # Alternating triangular panels with bowing rods and scalloped valance.
        self.lod=FAR
        self.pipe((x,.011,z),(x,y+.083,z),.031,'steel',ALU,8)
        self.pipe((x,y,z),(x,y+.106,z),.089,'steel',TRIM,9)
        for i in range(segments):
            a=2*pi*i/segments
            b=2*pi*(i+1)/segments
            d=(sin(a),0,cos(a));e=(sin(b),0,cos(b))
            tone=c if i%2==0 else CREAM
            mat='canopy' if i%2==0 else 'woven'
            def q(u,v):
                t=mid(d,e,u)
                h=y-height*v*(.706+.294*v)-.038*sin(u*pi)*v
                return add((x,h,z),mul(t,r*v))
            for u,v in pair(3):
                for t,w in ((.0,.573),(.573,1.)):
                    seq=[q(u,t),q(u,w),q(v,w),q(v,t)] if t>0 else [q(u,t),q(u,w),q(v,w)]
                    n=unit(cross(sub(seq[1],seq[0]),sub(seq[2],seq[0])))
                    if n[1]<0:n=mul(n,-1)
                    self.face(seq,n,mat,tone)
                    self.face(seq,mul(n,-1),mat,tint(tone,.85))
                hem=lambda t:add(q(t,1.),(.0,-.089-.031*sin(pi*t),.0))
                pts=[q(u,1.),q(v,1.),hem(v),hem(u)]
                n=unit(add(d,e))
                self.face(pts,n,mat,tone)
                self.face(pts,mul(n,-1),mat,tint(tone,.76))
            self.lod=MID
            self.rod((x,y-.028,z),q(.0,.577),.012,ALU,'steel',5)
            self.rod(q(.0,.577),q(.0,1.),.012,ALU,'steel',5)
            self.rod((x,y-.563,z),q(.0,.537),.011,SLATE,'steel',5)
            self.lod=FAR

    def crate(self,p,w,d,h,c='ae6947',mat='steel',slats=True):
        x,y,z=p
        self.box((x,y+.034,z),(w-.053,.067,d-.042),tint(c,.61),mat)
        for s in (-1,1):
            self.box((x+s*(w*.5-.027),y+h*.5,z),(.052,h,d),c,mat)
            self.box((x,y+h*.5,z+s*(d*.5-.027)),(w-.045,h,.052),c,mat)
            self.box((x+s*(w*.5-.022),y+h,z),(.067,.032,d+.014),tint(c,1.126),mat)
            self.box((x,y+h,z+s*(d*.5-.021)),(w,.031,.066),tint(c,1.126),mat)
        if not slats:return
        self.plane(x,y+h*.718,z+d*.5+.004,w*.37,min(.032,h*.173),'342e2b','shade')
        for j in range(6):
            self.plane(x+w*(j-2.5)*.146,y+h*.357,z+d*.5+.005,w*.092,.081,tint(c,.44),'shade')

    def canopy(self,w,d,y,c='e6ddd2'):
        self.lod=FAR
        for s in (-1,1):
            for t in (-1,1):
                self.pipe((s*w*.453,.013,t*d*.419),(s*w*.453,y,t*d*.419),.029,'steel',ALU,7)
            self.box((0,y,s*d*.453),(w,.077,.062),SLATE,'steel')
            self.box((s*w*.457,y,.0),(.061,.067,d),ALU,'steel')
        self.box((0,y,.0),(w-.021,.053,d-.03),TRIM,'steel')
        for j in range(10):
            xa=(j/10.-.5)*w;xb=xa+.1*w
            m='canopy' if j%2==0 else 'woven'
            colour=c if j%2==0 else CREAM
            for s in (-1,1):
                pts=[(xa,y+.29,0),(xb,y+.29,0),(xb,y+.027,s*d*.5),(xa,y+.027,s*d*.5)]
                self.face(pts,unit((0,1,s*.261)),m,colour)
                self.rod((xa,y+.013,s*d*.453),(xa,y+.257,0),.01,ALU,'steel',4)
            self.lod=MID
            self.box(((xa+xb)*.5,y-.085,-.488*d),(xb-xa,.193,.029),colour,m)
            self.lod=FAR
        self.box((0,y-.092,d*.5-.015),(w-.007,.231,.034),c,'paintwork')
        for sign in (-1,1):
            x=sign*w*.5
            panel=[(x,y+.289,.0),(x,y+.025,d*.5),(x,y+.024,-d*.5)]
            self.face(panel,mul(RIGHT,sign),'canopy',c)
            self.face(panel,mul(RIGHT,-sign),'woven',CREAM)
            self.rod((x,y+.298,.0),(x,y+.022,d*.495),.011,SILVER,'steel',5)
            self.rod((x,y+.298,.0),(x,y+.022,-d*.495),.011,SILVER,'steel',5)
        self.lod=MID
        for sign in (-1,1):
            for end in (-1,1):
                x=sign*w*.453;z=end*d*.419
                self.rod((x,y-.415,z),(x-sign*.269,y-.031,z),.017,ALU,'steel',6)
                self.pipe((x,y-.446,z),(x,y-.384,z),.038,'steel',SLATE,9)
                self.pipe((x,.002,z),(x,.051,z),.061,'steel',TRIM,9,.046)
        self.blister(0,y-.201,d*.5+.004,w-.032,.016,.018,'c9b497','steel')
        self.lod=NEAR
        for j in range(3):
            xx=w*.314*(j-1)
            self.rod((xx,y-.01,d*.311),(xx,y-.289,d*.311),.008,CHAR)
            turning(self,(xx,y-.476,d*.311),[(0,.021),(.014,.048),(.037,.067),(.069,.074),(.097,.069),(.126,.051),(.164,.029)],'bulb','ffdfb9',15)
            self.pipe((xx,y-.326,d*.311),(xx,y-.278,d*.311),.042,'steel',CHAR,12)
            self.pipe((xx,y-.305,d*.311),(xx,y-.297,d*.311),.043,'steel',GREY,11)
