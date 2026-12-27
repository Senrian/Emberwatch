"""Coastal square furnishings. Dimensions are metres, +Z faces the buyer."""
from math import radians
from east29_structures_patina_base import *
from east29_structures_specs import Lot

PLOT=Lot(4.,3.2,3.51,(.0,.0,1.66),counter=(0.,1.09,.683),
                   visitor=(0.,.0,1.66),npc=(0.,.0,-.56))
METHODS=dict(TECHNIQUES,canopy=0,gild=1,spruce=2,ink=3,scales=4,canvas=5,glaze=6,
                       pith=7,grape=8,wicker=9,crumb=10,loaf=11,dial=12,
                       check=13,cheese=14,peel=15,chalk=16,linen=17,flake=18,
                       rind=19,pebble=20,plate=21,thread=22,coffee=23,leaf=24,ink_line=25)
for key in METHODS:SCALE.setdefault(key,1.)
OYSTER='eee1c8'
BRONZE='af8442'
CHALK='1e302e'
PACIFIC='2a5566'
CRETE='b35a30'
FOREST='3b6f5d'
BAGUETTE='cf8434'
FLOUR='f1d9ae'
CHESTNUT='855334'
WALNUT='574138'
WICKER='be925d'
COD='a7b4b3'
TAU=2*pi
PRICES=('海鱼  10 / 份','葡萄   9 / 份','面包   6 / 份')
CAPTIONS=(('冰鲜 海鲷','海港早市','晨捕 青花鱼'),('紫葡萄','当季 鲜果','青橄榄'),('手作法棍','今日现烤','熟成奶酪'))
SEAT_ANGLES=(.122,2.198,4.292)

def spoke(t,r,y=.0):return (sin(t)*r,y,cos(t)*r)

class PlateMask(Letterpress):
    def __init__(self,path=None):
        super().__init__(path)
        self.w=512
        self.h=256
        self.rows=bytearray(self.w*self.h)

class Piazza(Trim):
    methods=METHODS
    def __init__(self,kind,variant,press):
        # This group uses the common primitive writer but does not register
        # a new building. That keeps unrelated lot seeds import-independent.
        Model.__init__(self,'piazza',36169+variant)
        self.kind='piazza'
        self.variant=variant
        self.spec=PLOT
        self.geometry=[]
        self.press=press
        self.key=kind
        self.fine=False
        self.c=variant%3
        self.etalon=[PACIFIC,FOREST,CRETE][self.c]
        self.twist=[-.021,.063,.029][self.c]

    def face(self,pts,n,mat,c,uv=None,axes=None):
        layer=self.near if self.fine else self.base
        self.decals=layer['awning'if mat=='canopy'else 'objects']
        # Keep the clockwise winding correction used by the street details.
        # A single two-sided fabric surface transmits light through the canopy.
        super().face(pts,n,mat,c,uv,axes)

    def placard(self,p,w,h,words,small=False):
        x,y,z=p
        self.blister(x,y,z,w,h,.033,WALNUT,'spruce')
        self.blister(x,y,z+.009,w-.031,h-.029,.015,CHALK,'chalk')
        self.rail((x,y,z+.014),w-.022,h-.018,.009,.017,BRONZE,'gild')
        self.text(x,y+(0. if small else .012),z+.011,w-.067,h*(.578 if small else .44),
                  words,CHALK,'ink')
        if not small:
            self.plane(x,y-.083,z+.013,w*.718,.004,OYSTER,'ink_line')
        for s in [-1.,1.]:
            self.disc(x+s*(w-.018)*.5,y+h*.327,z+.024,.008,BRONZE,'gild',6)

    def ellipsoid(self,p,r,colour,mat='grape',n=7,m=4,tilt=.0):
        # Continuous highlights on the grape skins and polished olives.
        def coord(i,j):
            t=TAU*j/n
            h=pi*(i/m-.5)
            d=(cos(t)*cos(h),sin(h),sin(t)*cos(h))
            def rotate(q):return (q[0]*cos(tilt)-q[1]*sin(tilt),q[1]*cos(tilt)+q[0]*sin(tilt),q[2])
            pt=add(p,rotate(tuple(x*y for x,y in zip(r,d))))
            normal=unit(rotate(tuple(x/y for x,y in zip(d,r))))
            return pt,normal,(j/n,.5-.5*sin(h))
        rows=[[coord(i,j)for j in range(n+1)]for i in range(m+1)]
        for i in range(m):
            for j in range(n):
                q=[rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]]
                if i==0:q.pop()
                elif i==m-1:q.pop(2)
                a,b,d=zip(*q)
                self.face(a,b,mat,colour,uv=d)

    def citrus(self,p,r=.053):
        self.ellipsoid(p,(r*1.251,r,r*.916),'e0b334','peel',8,4,.174)
        self.rod(add(p,(-r,0,0)),add(p,(-1.382*r,.023,0)),.008,CHESTNUT,'spruce',5)
        self.sprig(add(p,(-1.314*r,.019,.0)),(.061,.037,-.079))

    def sprig(self,p,v,col='637747',width=.018):
        lateral=unit(cross(UP,v)) if abs(v[0])+abs(v[2])>.001 else FWD
        a=mid(p,add(p,v))
        crest=add(a,(0,width*.411,.0))
        for s in [-1.,1.]:
            corner=add(a,mul(lateral,s*width))
            shade=tint(col,.813 if s<0 else 1.113)
            self.face([p,corner,crest],UP,'leaf',shade)
            self.face([crest,corner,add(p,v)],UP,'leaf',shade)

    def taper(self,base,height,profile,c,mat='glaze',n=14):
        turning(self,base,[(a*height,b*height)for a,b in profile],mat,c,n)

    def bent(self,points,r,c,mat='gild',n=6):
        self.curved(points,r,c,mat,n)

    def loop(self,p,rx,ry,rz,radius,col,mat='gild',n=8,segments=18):
        self.bent([add(p,(rx*cos(j*TAU/segments),ry*sin(j*TAU/segments),
                          rz*sin(j*TAU/segments)))for j in range(segments+1)],radius,col,mat,n)

    def verify(self):
        triangles=[]
        for meshes in (self.base,self.near):
            count=0
            for mat,b in meshes.items():
                assert b.ids and b.v
                pts=[b.v[i::3]for i in range(3)]
                for j,v in enumerate(pts):
                    lo,hi=min(v),max(v)
                    lim=(1.5,1.45,1.5)[j]if self.key=='table'else(2.,3.51,1.6)[j]
                    assert hi<=lim+.001 and lo>=(-.085 if j==1 else -lim-.001),(self.key,j,lo,hi)
                if self.key!='table':
                    for x,y,z in zip(*pts):
                        if .06<y<2.069:
                            assert x*x+(z+.56)**2>.455**2,(self.key,'vendor',x,y,z)
                            assert x*x+(z-1.66)**2>.455**2,(self.key,'guest',x,y,z)
                count+=len(b.ids)//3
            triangles.append(count)
        assert 8<triangles[0]<8500 and 8<triangles[1]<26700, (self.key,triangles)
        return tuple(triangles)
