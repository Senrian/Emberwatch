"""Baguettes in cane baskets, scored country loaves and a wheel of cheese."""
from east30_piazza_stall import *

class Pane(Stall):
    def contents(self):
        x=self.stations[0]
        self.basket(x,.862,.612)
        for j in range(7):
            a=j*2.391
            q=(x+.179*cos(a),.939+.019*sin(a),.592+.162*sin(a))
            self.baton(q,.567+.123*sin(a+1.741),a-.44)
        x=self.stations[1]
        self.crate(x,.858,.618,c='cfa065')
        for j in range(4):
            a=x+(.167 if j%2 else -.166)
            z=.607+(.141 if j>1 else -.141)
            self.cob((a,.917,z),.162,.091,.128,sin(2.711*j)*.32)
        self.cob((x,1.082,.637),.186,.115,.156,-.566)
        self.cheeseboard()
        # Crate of spare baked loaves and a paper bag tied at the neck.
        with self.frame((1.303,.0,-.262),.18):
            self.crate(.0,.023,.0,.842,.611,.192)
            self.crate(.0,.244,.0,.842,.611,.192)
            self.fine=False
            self.box((.0,-.009,.0),(.827,.114,.564),CHESTNUT,'spruce')
            self.cob((.097,.378,.087),.214,.138,.142,.017)
            self.cob((-.118,.479,-.103),.189,.119,.145,-.19)
            self.fine=True
            self.bag((.236,.332,-.109))
        self.bag((1.478,.857,.269))

    def basket(self,x,y,z):
        self.fine=False
        turning(self,(x,y,z),[(.0,.197),(.034,.244),(.166,.279),(.29,.336),
                        (.311,.344),(.324,.342),(.333,.304),(.046,.194)],'wicker',WICKER,19)
        self.pipe((x,y+.134,z),(x,y+.136,z),.261,'spruce',WALNUT,18)
        self.fine=True
        for j in range(17):
            t=TAU*j/17.
            self.bent([add((x,y,z),spoke(t,.234,.027)),add((x,y,z),spoke(t,.287,.164)),
                       add((x,y,z),spoke(t,.342,.308))],.011,tint(WICKER,.831),'wicker',5)
        self.loop((x,y+.311,z),.341,.0,.341,.014,CHESTNUT,'spruce',5,18)
        self.loop((x,y+.122,z),.274,.0,.274,.013,CRETE,'spruce',5,18)

    def baton(self,p,h,angle):
        with self.frame(p,angle):
            self.fine=False
            radii=[(.0,.041),(.09,.062),(.68,.063),(.889,.055),(.963,.039),(1.,.01)]
            def point(t,r,a):
                return (t*.111+r*cos(a),h*t-.017*cos(a)*r,t*.059+r*sin(a))
            for k in range(len(radii)-1):
                for a,b in pair(11):
                    q=[(*radii[i],j*TAU)for i,j in [(k,a),(k,b),(k+1,b),(k+1,a)]]
                    n=[]
                    for t,r,u in q:
                        n.append(unit((cos(u),-.168*cos(u)+.592*max(.0,t-.86)*12.,sin(u))))
                    self.face([point(*v)for v in q],n,'loaf',tint(BAGUETTE,1.024-.063*k),
                              uv=[(u/TAU,t)for t,r,u in q])
            self.fine=True
            for i in range(3):
                t=.548+i*.137
                self.bent([point(t+(j-3)*.009,.065-.003*(i>.0),.71+j*.281)for j in range(7)],
                          .006,FLOUR,'crumb',4)

    def cob(self,p,s,h,d,angle=.0):
        self.fine=False
        with self.frame(p,angle):
            self.ellipsoid((.0,h,.0),(s,h,d),tint(BAGUETTE,self.rng.uniform(.812,1.103)),'crumb',13,7)
            self.fine=True
            for j in [-1.,.0,1.]:
                line=[]
                for i in range(9):
                    t=(i-4)*.163
                    v=j*.373+t*.19
                    y=1.+sqrt(max(.001,1.-v*v-t*t))
                    line.append((s*v,h*y,d*t))
                self.bent(line,.009,FLOUR,'crumb',5)
                self.bent([(a+.004,b+.007,c)for a,b,c in line],.003,'a26027','crumb',4)

    def cheese(self,p,h,r,cut,alpha=.0):
        # The two exposed faces of a removed wedge show curd and air pockets.
        self.fine=False
        with self.frame(p,alpha):
            def at(t,y):return spoke(t,r,y)
            focus=TAU-cut
            for i in range(21):
                a,b=(i/21.)*focus,((i+1)/21.)*focus
                self.face([O,at(a,.0),at(b,.0)],(0,-1,0),'rind','b17b31')
                self.face([(.0,h,.0),at(a,h),at(b,h)],UP,'rind','e4b250')
                e=[(a,.0),(b,.0),(b,h),(a,h)]
                self.face([at(*q)for q in e],[spoke(t,1.)for t,y in e],'rind','d4a344',
                        uv=[(t*r,y)for t,y in e])
            for t,s in [(0.,-1.),(focus,1.)]:
                self.face([O,at(t,.0),at(t,h),(.0,h,.0)],(s*cos(t),.0,-s*sin(t)),'cheese',
                          'f8dc93',uv=[(0.,0.),(r,0.),(r,h),(0.,h)])
            self.fine=True
            for edge in [.02,h-.016]:
                self.bent([spoke((j/21.)*focus,r+.001,edge)for j in range(22)],.0041,
                          'b5652c','rind',4)

    def cheeseboard(self):
        x=self.stations[-1]
        self.fine=False
        self.softbox((x,.902,.612),(.784,.084,.692),.022,WICKER,'spruce')
        self.cheese((x-.051,.952,.521),.176,.246,1.141,.364)
        self.cheese((x+.112,.951,.836),.111,.153,4.958,.619)
        self.fine=True
        self.rod((x+.288,.963,.426),(x+.277,.961,.61),.023,CHESTNUT,'spruce',7,True)
        self.box((x+.272,.952,.711),(.049,.012,.207),'aeb9b2','gild')
        for n in [0,1,2]:self.disc(x+.287,.963,.431+n*.038,.006,BRONZE,'gild',6)

    def bag(self,p):
        self.fine=True
        turning(self,p,[(0.,.062),(.061,.079),(.202,.078),(.237,.033),(.279,.023),(.33,.068)],
                'linen','d6b579',8)
        self.pipe(add(p,(.0,.263,.0)),add(p,(.0,.276,.0)),.031,'spruce',CRETE,9)
