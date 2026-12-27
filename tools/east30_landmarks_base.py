"""Original eastern hill-country landmarks, modelled in metres, +Z south."""
from east29_structures import *
from east29_structures_furnishings import turning
from east29_structures_specs import Lot
from math import atan2

SITES={
    'porcelain':Lot(60.,42.,18.7,(0.,.1,21.7),(0.,5.629,16.013),13.4,.948,
                    (0.,1.43,-4.),(8.49,.1,5.971),(0.,.1,-1.74),True),
    'observatory':Lot(32.,27.,17.92,(0.,.1,14.2),(.0,4.316,11.647),10.47,.668,
                      (-4.,1.52,1.04),(5.12,.1,4.527),(-4.,.1,2.24),True),
    'kiln':Lot(22.,42.,17.4,(0.,.1,21.7),(.0,3.416,17.848),6.21,.521,
               (.0,.97,14.62),(4.447,.1,11.544),(.0,.1,16.16),True),
    'onsen':Lot(30.,27.,11.1,(0.,.1,14.2),(.0,3.19,12.653),5.32,.399,
                (.0,.46,-1.8),(8.27,.1,7.124),(.0,.1,5.67),True),
}
# Expand the coordinate registry in this standalone, offline process only.
LANDMARKS.update(SITES)
FROST='dfdfd9'
MILK='efeee8'
JADE='31575b'
CINNABAR='a94430'
INK_BLUE='1e3d5e'
BASALT='494e50'
BRONZE='9f7847'
STEEL='929b9b'
SMOKE='262b2d'
TERRACOTTA='914834'
PALE='ddb17d'
LIGHT='ffdb99'
MOSS='6d7844'
TAU=2*pi
Y=0.06

def radial(a):
    return (sin(a),0,cos(a))

def radial_point(p,r,angle,dy=.0):
    return add(p,(r*sin(angle),dy,r*cos(angle)))

def ground_rect(p,span,depth):
    x,y,z=p
    return [(x+a*span*.5,y,z+b*depth*.5) for a,b in [(-1,-1),(-1,1),(1,1),(1,-1)]]

class Place(Structure):
    def __init__(self,kind,variant=0):
        super().__init__(kind,variant)
        self.model()
        self.set_frame()
        for g in self.geometry:assert g and 'skin' in g
        self.validate()

    def arc(self,p,r,y0,y1,mat,col,n=32,a0=0.,a1=TAU,inner=False):
        x,y,z=p
        xz=lambda a,h:(x+r*sin(a),y+h,z+r*cos(a))
        sign=-1 if inner else 1
        for u,v in pair(n):
            a=a0+(a1-a0)*u;b=a0+(a1-a0)*v
            left=mul(radial(a),sign);right=mul(radial(b),sign)
            pts=[xz(a,y0),xz(a,y1),xz(b,y1),xz(b,y0)]
            self.face(pts,[left,left,right,right],mat,col,uv=[(r*a,-y0),(r*a,-y1),(r*b,-y1),(r*b,-y0)])

    def halo(self,p,inner,outer,col,mat='steel',n=32,span=(0,TAU),ceiling=False):
        for i,j in pair(n):
            a=span[0]+i*(span[1]-span[0])
            b=span[0]+j*(span[1]-span[0])
            q=[radial_point(p,inner,a),radial_point(p,outer,a),
               radial_point(p,outer,b),radial_point(p,inner,b)]
            self.face(q,mul(UP,-1) if ceiling else UP,mat,col,axes=(RIGHT,FWD))

    def cornice(self,p,r,width,h,c,mat='steel',n=32,start=.0,end=TAU):
        """A curved, hollow member with horizontal return edges."""
        self.arc(p,r,-h*.5,h*.5,mat,c,n,start,end)
        self.arc(p,r-width,-h*.5,h*.5,mat,c,n,start,end,True)
        self.halo(add(p,(0,h*.5,0)),r-width,r,c,mat,n,(start,end))
        self.halo(add(p,(0,-h*.5,0)),r-width,r,c,mat,n,(start,end),True)

    def tube(self,path,r,c,mat='steel',segments=7):
        """Continuous round stock with smooth joins along an arbitrary line."""
        prev=None
        for j,p in enumerate(path):
            a=path[max(j-1,0)];b=path[min(j+1,len(path)-1)]
            axis=unit(sub(b,a))
            hint=prev[0][1] if prev else min((RIGHT,UP,FWD),key=lambda d:abs(dot(d,axis)))
            north=unit(cross(axis,hint))
            east=unit(cross(north,axis))
            points=[]
            for k in range(segments+1):
                t=TAU*k/segments
                normal=add(mul(east,cos(t)),mul(north,sin(t)))
                points.append((add(p,mul(normal,r)),normal,(k/segments,j/len(path))))
            if prev:
                for k in range(segments):
                    q,n,uv=zip(prev[k],prev[k+1],points[k+1],points[k])
                    self.face(q,n,mat,c,uv=uv)
            prev=points

    def glazed(self,points,normals,uv,style):
        # The second near surface uses a dedicated pattern in UV space.
        layer=self.geometry[self.lod]['craft']
        normals=[self.axis(n) for n in normals]
        points=[self.point(q) for q in points]
        layer.emit(points,normals,uv,(style/16.,.5,.5))

    def vase(self,p,profile,style=0,n=36):
        # Revolve a ceramic vessel around Y. Coordinates are measured from
        # the foot, so the painted patterns register precisely with the lip.
        rows=[]
        for i,(y,r) in enumerate(profile):
            left=profile[max(0,i-1)];right=profile[min(len(profile)-1,i+1)]
            dy=right[0]-left[0];dr=right[1]-left[1]
            ring=[]
            for j in range(n+1):
                a=TAU*j/n-pi
                q=radial_point(p,r,a,y)
                normal=unit(add(mul(radial(a),dy),(0,-dr,0)))
                ring.append((q,normal,(j/n,y/profile[-1][0])))
            rows.append(ring)
        for i in range(1,len(rows)):
            for j in range(n):
                points,normals,uv=zip(rows[i-1][j],rows[i-1][j+1],rows[i][j+1],rows[i][j])
                self.glazed(points,normals,uv,style)
        top,radius=profile[-1]
        depth=min(top*.34,radius*1.18)
        self.halo(add(p,(0,top,0)),radius*.894,radius,MILK,'porcelain',n)
        self.arc(p,.894*radius,top-depth,top,'porcelain','adafa8',n,inner=True)
        self.pipe(add(p,(0,top-depth-.01,0)),add(p,(0,top-depth,0)),.894*radius,'shade','454e55',n)

    def counter(self,x,z,w=3.26):
        self.lod=MID
        self.box((x,.627,z),(w,1.124,.887),BASALT,'steel',True)
        self.softbox((x,1.21,z),(w+.14,.109,1.076),.034,FROST,'marble')
        self.blister(x,.673,z+.467,w-.113,.833,.074,JADE)
        self.blister(x,1.116,z+.485,w-.196,.026,.042,LIGHT,'lamp')
        self.lod=NEAR
        self.blister(x+.617,1.553,z+.01,.683,.393,.069,SMOKE)
        self.box((x+.617,1.414,z),(.061,.321,.068),SILVER,'steel')
        self.box((x+.617,1.282,z),(.387,.028,.21),GREY,'steel')
        self.disc(x+.613,1.551,z+.015,.031,ALU,'steel',12)
        self.softbox((x-.697,1.319,z+.021),(.513,.117,.374),.018,'bcaa8c','paper')
        self.patio(x-.697,1.378,z+.021,.417,.296,'e0ded0','paper')
        self.patio(x-.729,1.381,z-.066,.293,.032,JADE,'paper')
        for k in range(3):self.patio(x-.711,1.382,z+.014+k*.032,.317-.027*k,.009,GREY,'paper')

    def bench(self,p,w=2.98):
        x,y,z=p
        self.lod=MID
        self.solid((x,y+.212,z),(w,.44,.598))
        self.softbox((x,y+.367,z),(w,.141,.614),.052,'8b6544','wood')
        self.lod=NEAR
        for side in (-1,1):
            self.softbox((x+side*(w*.5-.293),y+.18,z),(.184,.347,.539),.053,SLATE)
        for i in range(5):self.patio(x,y+.44,z+(i-2)*.112,w-.127,.016,BROWN,'wood')
