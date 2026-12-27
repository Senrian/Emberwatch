"""Vine fruit, olives, oil bottles and stacked wooden field crates."""
from east30_piazza_stall import *

class Frutta(Stall):
    def contents(self):
        for i,x in enumerate(self.stations[:2]):
            c='70425d'if i==0 else 'a3ab51'
            self.crate(x,.858,.618,c=WICKER)
            self.fine=False
            self.box((x,.959,.618),(.713,.069,.588),'63573b','spruce')
            # Shape a dark mass below the individual close-up berries.
            for j in range(6):
                self.fine=False
                t=j*2.368
                p=(x+(j%3-1)*.207+.012*cos(t),1.013,.618+(j//3-.5)*.264)
                self.ellipsoid(p,(.099,.057,.134),tint(c,.762),'grape',7,3)
                self.fine=True
                self.bunch(add(p,(.0,.026,.0)),c,.266+(.05 if j%2 else .0),.467*sin(t)+i*pi)
            self.branch((x-.312,1.046,.384),(x+.291,1.121,.7))
            self.bunch((x+.066,1.133,.674),c,.318,i*.71-.863)
            self.bunch((x-.133,1.103,.529),tint(c,1.21),.253,1.674)
        x=self.stations[-1]
        self.tub((x,.859,.613))
        self.fine=True
        # Two stoppered bottles and a wooden spoon on the right hand rim.
        for j in range(2):
            self.oil((1.413-j*.165,.861,.216+.031*j),.73+j*.236)
        self.bent([(x+.104,1.186,.457),(x+.257,1.233,.633),(x+.376,1.327,.817)],
                  .016,BAGUETTE,'spruce',7)
        self.ellipsoid((x+.099,1.192,.451),(.076,.021,.048),WICKER,'spruce',9,4)
        with self.frame((1.287,.0,-.311),.087):
            for j in range(2):self.crate(.0,.045+.218*j,.0,.809,.612,.2)
            self.fine=False
            self.box((.0,.003,.0),(.786,.138,.568),WALNUT,'spruce')
            for j in range(5):
                self.fine=True
                self.oil(((j%3-1)*.188,.31,(j//3-.5)*.211),.96)
        self.fine=True
        self.vine_sign()

    def bunch(self,p,c,h=.262,heading=.0):
        with self.frame(p,heading):
            for j in range(16):
                a=j*2.4
                v=j/16.
                r=h*(.119-.017*v)*self.rng.uniform(.881,1.109)
                side=h*.251*(1.-v*.775)
                pt=(cos(a)*side,sin(a)*side*.76,(v-.48)*h*.846)
                tone=tint(c,self.rng.uniform(.83,1.294))
                self.ellipsoid(pt,(r,r*1.074,r*1.186),tone,'grape',6,3,.129*cos(j))
            self.bent([(.0,.0,.111),(-.028,.042,-.036),(.005,.068,-.096),(.037,.076,-.151)],
                      .0061,OIL,'spruce',4)
            self.sprig((.019,.068,-.116),(-.121,.026,-.055),'5f7a38',.043)
            self.sprig((.019,.068,-.116),(.107,-.017,-.039),'608249',.047)

    def branch(self,p,q):
        self.bent([p,add(mid(p,q),(.0,.037,.0)),q],.008,CHESTNUT,'spruce',5)
        tangent=unit(sub(q,p))
        side=unit(cross(tangent,UP))
        for j in range(7):
            v=(j+.25)/7.5
            a=add(mid(p,q,v),(.0,.028*sin(v*pi),.0))
            d=add(mul(tangent,.03),mul(side,.138 if j%2 else -.143))
            for k in [-1,0,1]:
                growth=add(d,mul(tangent,.048*k))
                self.sprig(a,add(growth,(.0,.032+.027*cos(j*4.),.0)),
                           self.rng.choice(('5b763a','718440','416534')),.021)

    def tub(self,p):
        x,y,z=p
        self.fine=False
        turning(self,p,[(0.,.226),(.041,.252),(.233,.309),(.242,.313),
                (.26,.311),(.261,.282),(.212,.273)],'wicker',WICKER,21)
        self.pipe((x,y+.211,z),(x,y+.217,z),.272,'grape','464824',19)
        self.fine=True
        for j in range(81):
            t=j*2.398
            r=.247*sqrt(j/81)
            h=.061*(1.-r/.259)
            a=(x+sin(t)*r,y+.243+h+self.rng.uniform(-.007,.01),z+cos(t)*r)
            self.ellipsoid(a,(.026,.034,.021),self.rng.choice(('747439','989346','606535','828741')),
                           'grape',6,3,.97*cos(t))
        self.loop((x,y+.161,z),.291,.0,.291,.013,tint(CHESTNUT,.81),'spruce',5,23)
        for side in [-1.,1.]:
            self.rod((x-.056,y+.257,z+side*.256),(x+.053,y+.257,z+side*.257),.009,CHESTNUT,'spruce',5)
            for j in range(5):
                self.sprig((x+(j-2)*.034,y+.271,z+side*.243),
                           (.073*cos(2.411*j),.036,-side*.081),'749052',.023)

    def oil(self,p,s=1.):
        x,y,z=p
        turning(self,p,[(u*s,r*s)for u,r in[(.0,.051),(.017,.061),(.233,.059),(.267,.035),
                (.273,.021),(.339,.021)]],'glaze','495722',10)
        self.pipe((x,y+.312*s,z),(x,y+.357*s,z),.025*s,'gild',BRONZE,11)
        self.pipe((x,y+.069*s,z),(x,y+.209*s,z),.062*s,'linen',OYSTER,11,cap=False)
        self.disc(x,y+.144*s,z+.064*s,.033*s,FOREST,'spruce',9)
        self.disc(x,y+.145*s,z+.066*s,.021*s,BRONZE,'gild',9)

    def vine_sign(self):
        # A trailing cutting on the front corner.
        points=[(1.486,1.038,.681),(1.593,.993,.801),(1.641,.891,.847),
                (1.636,.656,.893),(1.658,.558,.967),(1.653,.377,.911)]
        self.bent(points,.008,CHESTNUT,'spruce',5)
        for i,p in enumerate(points[1:]):
            for j in range(3):
                self.sprig(p,(.071+.073*j,.036*sin(i+1),.081*cos(i*2.73+j*1.76)),FOREST,.055)
