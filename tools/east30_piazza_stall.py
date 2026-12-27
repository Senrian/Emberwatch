"""Shaded timber counters with brass fittings and a hanging dial scale."""
from east30_piazza_base import *

class Stall(Piazza):
    stations=(-.607,.237,1.081)
    def __init__(self,kind,variant,press):
        super().__init__(kind,variant,press)
        self.parasol()
        self.counter()
        self.counter_scale()
        self.contents()
        self.fine=True
        self.placard((.121,.606,1.097),1.216,.314,PRICES[self.c])
        for j,x in enumerate(self.stations):
            self.placard((x,.921,.997),.476,.159,CAPTIONS[self.c][j],True)
        for side in (-1,1):
            self.rod((.121+side*.421,.713,1.047),(.121+side*.421,.817,1.041),.011,BRONZE,'gild',6)
        self.apron_detail()

    def parasol(self):
        self.fine=False
        with self.frame((-.007,.0,.037),self.twist):
            # Twelve radial seams, with scalloped hems and dips between ribs.
            def point(t,h):
                a=t*TAU/12.
                u=t%1.
                droop=sin(pi*u)
                r=.068+1.411*h-.017*droop*h
                y=3.139-.693*h**.782-.047*droop*(.312+.688*h)*h
                return spoke(a,r,y)
            def normal(t,h):
                a=t*TAU/12.
                d=.443-.083*h
                crease=.184*cos(pi*(t%1.))
                return unit((d*sin(a)+crease*cos(a),1.,d*cos(a)-crease*sin(a)))
            for i in range(12):
                colour=tint(self.etalon,1.14)if i%2 else OYSTER
                a=TAU*i/12.
                q=point(i,1.)
                # From hub to slide collar. Forged brass spreader ends.
                self.rod((.0,3.152,.0),add(q,(.0,-.017,.0)),.016,WALNUT,'spruce',6)
                self.rod((0.,2.319,.0),add(point(i,.578),(.0,-.018,.0)),.011,BRONZE,'gild',5)
                for j in range(5):
                    u=i+j*.2;v=u+.2
                    for h,k in [(.0,.343),(.343,.692),(.692,.964),(.964,1.)]:
                        pairs=[(u,h),(v,h),(v,k),(u,k)]
                        tint0=colour if h!=.964 else OYSTER if i%2 else self.etalon
                        self.face([point(*p)for p in pairs],[normal(*p)for p in pairs],
                                  'canopy',tint0,uv=[(t-i,w)for t,w in pairs])
                    def edge(t,k):
                        p=point(t,1.)
                        a=t*TAU/12.
                        flap=.121+.083*sin((t-i)*pi)+.004*cos(7.1*t)
                        return add(p,spoke(a,.017*k,-k*flap))
                    for h,k in [(.0,.883),(.883,1.)]:
                        pairs=[(u,h),(v,h),(v,k),(u,k)]
                        self.face([edge(*p)for p in pairs],[spoke(t*TAU/12.,1.,.073)for t,w in pairs],
                                  'canopy',colour if h==0 else BRONZE,uv=[(t-i,1.+w*.16)for t,w in pairs])
                self.fine=True
                self.rod(add(q,(.0,-.039,.0)),add(q,(.0,.017,.0)),.021,BRONZE,'gild',8,True)
                for s,t in [(.0,.343),(.343,.692),(.692,1.)]:
                    self.rod(add(point(i,s),(.0,.006,.0)),add(point(i,t),(.0,.006,.0)),.007,
                             tint(self.etalon,.773),'canvas',4)
                self.fine=False
            turning(self,(0.,3.092,0.),[(.0,.218),(.041,.207),(.112,.106),(.141,.083),
                    (.156,.04),(.193,.039)],'gild',BRONZE,16)
            self.rod((.0,2.247,.0),(.0,3.124,.0),.038,BRONZE,'gild',10,True)
            self.pipe((.0,2.283,.0),(.0,2.367,.0),.073,'gild',WALNUT,12,.082)
            self.rod((.0,2.219,.0),(.0,2.281,.0),.054,OYSTER,'glaze',10,True)
            # Cantilever. The post sits to the vendor's left, outside the
            # trading position and the three display trays.
            x=-1.511;z=-.164
            self.box((x,.059,z),(.577,.25,.597),'606158','stone')
            self.box((x,.201,z),(.519,.052,.539),WALNUT,'gild')
            self.rod((x,.19,z),(x,3.246,z),.058,'a56e40','spruce',11,True)
            self.beam((x,3.243,z),(0.,3.259,.0),.09,.083,'spruce',CHESTNUT)
            self.beam((x,2.444,z),(-.723,3.23,-.086),.067,.068,'spruce',CHESTNUT)
            for h in [.29,1.297,2.441,3.219]:
                self.pipe((x,h-.061,z),(x,h+.061,z),.072,'gild',BRONZE,10)
            self.fine=True
            for t in range(4):
                q=add((x,.228,z),spoke(t*pi*.5+.785,.239))
                self.rod(q,add(q,(0.,.027,.0)),.024,BRONZE,'gild',6,True)
            self.rod((x+.057,1.301,z),(x+.134,1.301,z),.018,BRONZE,'gild',7)
            self.rod((x+.137,1.301,z),(x+.139,1.176,z),.019,WALNUT,'spruce',8,True)
            self.bent([(x+.066,1.289,z),(x+.078,2.881,z),(x+.141,3.308,z),(-.318,3.327,-.06),
                       (.0,3.292,.0)],.009,'d4b787','canvas',5)

    def counter(self):
        self.fine=False
        # Distressed painted aprons and hand-cut floorboards.
        self.box((0.,.382,.593),(3.024,.616,.739),tint(self.etalon,.841),'spruce')
        for s in (-1,1):
            for t in (-1,1):
                self.box((s*1.537,.431,.581+t*.341),(.106,.862,.103),CHESTNUT,'spruce')
                self.box((s*1.537,.021,.581+t*.341),(.113,.174,.11),SLATE,'gild')
            self.box((s*1.534,.427,.581),(.061,.603,.608),self.etalon,'spruce')
        for y in [.128,.718]:
            self.box((0.,y,.989),(3.17,.084,.074),WALNUT,'spruce')
        for j in range(7):
            self.box((0.,.812,.571+.135*(j-3)),(3.264,.088,.132),
                     tint(MAPLE,.869+.241*self.rng.random()),'spruce')
        self.box((0.,.763,.111),(3.244,.068,.043),self.etalon,'spruce')
        self.box((0.,.77,1.036),(3.248,.063,.038),self.etalon,'spruce')
        self.fine=True
        for j in range(18):
            self.blister((j-8.5)*.16,.427,.974,.153,.528,.039,
                         tint(self.etalon,.927+.156*self.rng.random()),'spruce')
        for s in (-1,1):
            self.box((1.537*s,.817,.575),(.091,.103,.937),WALNUT,'spruce')
            self.box((1.496*s,.833,1.047),(.108,.083,.052),BRONZE,'gild')
            self.disc(s*1.492,.841,1.077,.016,SLATE,'gild',7)

    def apron_detail(self):
        for s in [-1.,1.]:
            self.slot((s*1.072,.407,1.014),(.741,.062,.069),CHESTNUT,'spruce',s*.691)
            for j in range(2):self.disc(s*(.819+.51*j),.194+j*.426,1.052,.014,BRONZE,'gild',8)
        # Thin cotton apron hanging from a metal rail, one folded corner.
        self.rod((-1.481,.743,1.089),(-.833,.743,1.089),.013,BRONZE,'gild',7)
        for x in [-1.481,-.833]:self.rod((x,.743,1.018),(x,.743,1.111),.019,BRONZE,'gild',8,True)
        def fold(t,v):
            return (-1.368+t*.409,.75-v*(.443+.07*t+.028*sin(11.*t)),
                    1.112+.029*v*sin(20.*t)+.029*v)
        for a,b in pair(14):
            for u,v in [(.0,.817),(.817,.911),(.911,1.)]:
                pairs=[(a,u),(b,u),(b,v),(a,v)]
                self.face([fold(*v)for v in pairs],FWD,'check',OYSTER if u!=.817 else self.etalon,
                          uv=pairs)

    def crate(self,x,y,z,w=.796,d=.673,h=.184,c=WICKER):
        self.fine=False
        self.box((x,y+.023,z),(w,.044,d),WALNUT,'spruce')
        for s in [-1,1]:
            self.box((x+s*(w-.027)*.5,y+.111,z),(.027,h-.039,d),c,'spruce')
            for i in range(2):
                self.box((x,y+.072+i*.071,z+s*(d-.023)*.5),(w,.063,.023),tint(c,.957+.079*i),'spruce')
            for t in [-1,1]:
                self.box((x+s*(w*.5-.051),y+.117,z+t*(d*.5-.034)),(.053,h+.014,.048),CHESTNUT,'spruce')
        self.fine=True
        for s in [-1,1]:
            for i in range(2):self.disc(x+s*(w*.5-.054),y+.073+.069*i,z+d*.5+.003,.007,SLATE,'gild',6)
            self.blister(x+s*(w*.5-.059),y+.189,z+d*.5+.011,.071,.031,.062,BRONZE,'gild')
        self.box((x,y+.169,z-d*.5-.003),(w,.031,.021),tint(c,.826),'spruce')

    def counter_scale(self):
        x=-1.296;y=.858;z=.538
        self.fine=False
        self.softbox((x,y+.047,z),(.393,.094,.403),.026,self.etalon,'gild')
        self.pipe((x,y+.043,z),(x,y+.353,z),.119,'gild',self.etalon,12,.077)
        self.pipe((x,y+.231,z-.066),(x,y+.231,z+.151),.181,'gild',self.etalon,17,.196)
        self.pipe((x,y+.231,z+.149),(x,y+.231,z+.183),.193,'gild',BRONZE,21,.181)
        self.disc(x,y+.231,z+.187,.172,OYSTER,'glaze',24)
        turning(self,(x,y+.392,z),[(0.,.077),(.042,.079),(.054,.139),(.091,.221),
                (.096,.221),(.089,.197),(.069,.143)],'gild','b8b4a1',19)
        self.fine=True
        self.surface(x,y+.231,z+.188,.239,.239,OYSTER,'dial')
        for j in range(41):
            a=(j*.042-.84)*pi
            r=.141 if j%5 else .118
            p=(x+sin(a)*r,y+.231+cos(a)*r,z+.193)
            q=(x+sin(a)*.156,y+.231+cos(a)*.156,z+.193)
            self.rod(p,q,.0021 if j%5 else .0037,CHAR,'gild',4)
        self.rod((x,y+.231,z+.202),(x-.036,y+.37,z+.202),.006,CRIMSON,'gild',5)
        self.disc(x,y+.231,z+.205,.016,BRONZE,'gild',8)
        self.text(x,y+.153,z+.191,.128,.023,'公斤',OYSTER,'ink')
        for s in [-1.,1.]:self.disc(x+.157*s,y+.043,z+.207,.01,BRONZE,'gild',8)
