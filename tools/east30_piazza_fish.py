"""Sea bream on ice, silver mackerel, lemons and a weighing basket."""
from east30_piazza_stall import *

class Pescheria(Stall):
    def contents(self):
        for i,x in enumerate(self.stations):
            self.crate(x,.858,.618,c=('91a5a6','739090','789999')[i])
            self.fine=False
            self.box((x,.979,.618),(.719,.129,.601),'cddade','flake')
            for s in [-1,1]:
                self.box((x+(.354*s),1.028,.621),(.016,.069,.616),OYSTER,'glaze')
            for j in range(3):
                strand=(.901,1.067,.876)[j] if i==0 else (.92,1.011,.881)[j]
                vec=(x+.043*sin(j*1.37),1.087+.013*j,.62+(j-1)*.177)
                self.fish(vec,strand,.117*sin(i*1.241+j*1.37)+(.0 if (i+j)%2 else pi),i)
            self.fine=True
            for j in range(48):
                t=j*2.399
                # Uneven facets of crushed ice clustered around each fish.
                rx=.329 if j%3==0 else self.rng.uniform(.133,.34)
                dx=rx*(1 if j%2 else -1)
                dz=.26*sin(t)
                p=(x+dx,1.031+self.rng.uniform(.0,.033),.612+dz)
                self.chip(p,self.rng.uniform(.024,.059),t)
            self.citrus((x-.281,1.111,.773),.051)
            self.citrus((x+.278,1.089,.432),.043)
            for j in range(4):
                self.sprig((x-.311,1.054,.757),(.059+.047*sin(2.91*j),.066,.097*cos(j*1.743)),'4e764d')
        self.fine=False
        with self.frame((1.186,.0,-.293),-.274):
            for h in [.013,.21,.407]:
                self.crate(.0,h,.0,.754,.587,.176,'aab9b9')
            self.fine=True
            self.box((.0,.019,.0),(.736,.17,.566),'516971','gild')
            self.box((.0,.521,.0),(.637,.091,.51),'6e8379','canvas')
            self.rod((-.391,.283,.147),(.386,.648,-.164),.021,CHESTNUT,'spruce',9,True)
            self.hook((.204,.603,.071))
        self.basket((1.682,-.065,-.101))

    def chip(self,p,r,rot):
        ring=[add(p,(sin(rot+j*pi*.5)*r*self.rng.uniform(.791,1.266),
                     r*self.rng.uniform(-.31,.21),cos(rot+j*pi*.5)*r))for j in range(4)]
        top=add(p,(.007,r*.876,-.009))
        for j in range(4):
            a=ring[j-1];b=ring[j]
            n=unit(cross(sub(a,top),sub(b,top)))
            if n[1]<0:n=mul(n,-1.)
            self.face([a,b,top],n,'flake',self.rng.choice(('c6d5d5','e7eded','abc3c6')))

    def fish(self,p,scale,heading,kind):
        # Side-lying fish. Dorsal edge faces -Z and the visible flank is up.
        scale*=1.058 if kind==2 else 1.
        spread=(1.046,.938,.739)[kind]
        dorsal=('5f6976','ad645a','3c5365')[kind]
        belly=('edebd9','f0d3bc','d1ded9')[kind]
        side=('aeb9b1','d98b74','6c9ba7')[kind]
        fin=('877561','b55743','50646a')[kind]
        self.fine=False
        with self.frame(p,heading):
            def f(x,y,z):return (x*scale,y*scale,z*scale*spread)
            profile=[(-.239,.019),(-.196,.028),(-.131,.061),(-.023,.087),
                     (.063,.092),(.131,.079),(.179,.056),(.216,.033),(.244,.008)]
            def point(j,a):
                x,r=profile[j]
                return f(x,.657*r*sin(a),r*cos(a))
            def normal(j,a):
                lo,l=profile[max(0,j-1)]
                hi,h=profile[min(len(profile)-1,j+1)]
                return unit(((l-h)/(hi-lo),sin(a)/.657,cos(a)/spread))
            # Only the upper seven-twelfths are visible above the ice.
            for i in range(len(profile)-1):
                for j in range(-1,7):
                    a=j*pi/6.;b=(j+1)*pi/6.
                    q=[(i,a),(i+1,a),(i+1,b),(i,b)]
                    colour=belly if j<1 else (dorsal if j>=4 else side)
                    if j==1:colour=tint(belly,.921)
                    if j==4:colour=tint(dorsal,1.131)
                    if i>5:colour=tint(colour,.891)
                    self.face([point(*k)for k in q],[normal(*k)for k in q],'scales',colour,
                              uv=[(profile[k][0],v*.0831)for k,v in q])
            self.face([point(8,j*pi/6.)for j in range(-1,8)],RIGHT,'scales',belly)
            for s in [-1,1]:
                self.face([f(-.221,.004,-s*.008),f(-.211,.018,s*.023),f(-.304,.034,s*.083),
                           f(-.267,.021,s*.003)],UP,'scales',fin)
            self.face([f(.042,.002,-.074),f(-.031,.022,-.12),f(-.113,.026,-.098),f(-.14,.011,-.053)],
                      UP,'scales',fin)
            self.fine=True
            # Glazed eye and cornea, an operculum and the fine pectoral rays.
            self.ellipsoid(f(.176,.039,-.023),f(.017,.008,.018),'c39b55','glaze',9,4)
            self.ellipsoid(f(.178,.045,-.023),f(.012,.006,.011),'131e20','glaze',9,4)
            self.ellipsoid(f(.181,.051,-.025),f(.004,.002,.004),OYSTER,'glaze',5,3)
            self.bent([f(.139,.025,-.059),f(.12,.047,-.034),f(.104,.058,.005),
                       f(.109,.053,.042),f(.127,.032,.066)],.0038*scale,'7a5149','gild',5)
            self.rod(f(.233,.013,.017),f(.208,.014,.036),.0031,CHAR,'spruce',4,True)
            for k in range(4):
                a=f(.092,.061,.011+k*.006)
                b=f(.008+.011*k,.069,.023+.009*k)
                self.rod(a,b,.0032,fin,'scales',4)
            for k in range(6):
                q=f(-.139+.032*k,.024,-.049-.008*min(k,3))
                t=f(-.121+.032*k,.036,-.093-.007*sin(k))
                self.rod(q,t,.0026,tint(fin,1.13),'scales',4)

    def hook(self,p):
        x,y,z=p
        self.bent([(x-.03,y+.03,z),(x+.01,y+.079,z),(x+.066,y+.03,z),
                   (x+.061,y-.017,z),(x+.016,y-.059,z)],.009,BRONZE,'gild',5)
        self.rod((x+.016,y-.059,z),(x+.019,y-.239,z),.007,BRONZE,'gild',5)

    def basket(self,p):
        x,y,z=p
        self.fine=False
        turning(self,p,[(.0,.142),(.116,.168),(.392,.216),(.401,.223),(.414,.222),
                (.411,.204),(.112,.138)],'gild','8c9897',13)
        self.fine=True
        path=[(x+.213*cos(k*pi/12),y+.369+.231*sin(k*pi/12),z+.014)for k in range(13)]
        self.bent(path,.008,CHAR,'gild',5)
        self.pipe((x,y+.248,z),(x,y+.254,z),.182,'glaze','496669',16)
        self.loop((x,y+.299,z),.206,.0,.206,.008,BRONZE,'gild',5,13)
