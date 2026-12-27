"""Furniture and handwork for Alpine houses. Shared placements never vary."""
from east30_alpine_kit_base import *
from east29_structures_furnishings import couch_pad,chair,tea_table

class Room(Alpine):
    def upper_floor(self,w,d,z,y,h,c=CHESTNUT):
        self.lod=FAR
        self.box((0.,y+h*.5,z),(w,h,d),c,'wood')
        self.lod=MID
        self.box((0.,y-.031,z),(w+.061,.158,d+.064),POST,'wood')
        for i in range(int(d/1.348)):
            zz=z-d*.5+.671+i*1.348
            self.box((.0,y-.156,zz),(w-.237,.176,.171),CHESTNUT,'wood')

    def rug(self,p,w,d,c=VINO):
        x,y,z=p
        self.lod=MID
        self.patio(x,y,z,w,d,tint(c,.833),'woven')
        self.lod=NEAR
        for s in (-1,1):
            self.patio(x+s*(w*.5-.116),y+.004,z,.028,d-.181,BIRCH,'woven')
            self.patio(x,y+.004,z+s*(d*.5-.113),w-.217,.028,BIRCH,'woven')
            for i in range(int(w/.093)):
                xx=x-w*.5+.063+i*.093
                self.patio(xx,y,z+s*(d*.5+.057),.034,.132,'d7c9a5','woven')
        for i in range(5):
            cx=x+(i-2)*w*.173
            self.patio(cx,y+.006,z,.147*w,.147*w,'d4a361','woven',pi*.25)
            self.patio(cx,y+.009,z,.112*w,.112*w,tint(c,.942),'woven',pi*.25)
            self.patio(cx,y+.012,z,.063*w,.063*w,BIRCH,'woven',pi*.25)

    def bed(self,x,z,wide=True):
        w=1.948 if wide else 1.591
        self.lod=MID
        self.solid((x,.368,z),(w+.157,.606,2.32))
        self.softbox((x,.313,z),(w+.098,.238,2.33),.063,POST,'wood')
        self.softbox((x,.516,z),(w,.223,2.264),.108,'e8dcc0','woven')
        self.softbox((x,.618,z-1.138),(w+.031,1.04,.129),.057,ACACIA,'wood')
        for side in (-1.,1.):
            self.softbox((x+side*w*.492,.673,z-1.119),(.187,1.231,.17),.044,CHESTNUT,'wood')
            self.box((x+side*w*.492,.158,z+1.057),(.154,.192,.161),POST,'wood')
        self.lod=NEAR
        self.trim((x,.903,z-1.057),w-.174,.351,.034,.039,SILL)
        self.finish_panel((x,.903,z-1.028),w-.271,.311,FOLK,VINO,(4.,1.))
        for i in [-1.,1.]:
            couch_pad(self,(x+i*w*.237,.689,z-.742),(w*.451,.213,.471),IVORY,.019*i,.461,.071,.381,16)
        # A woollen cover with a rolled end. Rows and folds follow the
        # mattress even where the blanket drops beyond the footboard.
        rows=[]
        for j in range(12):
            v=j/11.
            yy=.651+.038*sin(pi*v)
            zz=z-.464+1.571*v
            if j==11:yy=.407;zz=z+1.181
            if j==10:zz=z+1.146
            row=[]
            for i in range(19):
                u=(i-9)/9.
                sag=abs(u)**8
                edge=w*.522*u
                y=yy-.133*sag+.017*cos(6.23*u+v*1.71)+.008*sin(19.1*u+v*6.1)
                if j in [0,1]:y+=.031
                q=(x+edge,y,zz+.014*cos(4.176*u))
                n=unit((u*sag,.11 if j==11 else 1.,1. if j==11 else (.6 if j==10 else 0.)))
                row.append((q,n,(edge,v*1.654)))
            rows.append(row)
        for j in range(len(rows)-1):
            for i in range(18):
                q,n,uv=zip(rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i])
                if j<2:self.finish(q,n,uv,GINGHAM,VINO)
                else:self.face(q,n,'woven',VINO if j in (7,8) else ('dcc698'if j==9 else 'ac8e69'))
        for side in (-1.,1.):
            px=x+side*w*.49
            turning(self,(px,1.267,z-1.118),[(0,.081),(.063,.098),(.141,.086),(.193,.037)],'wood',OAK,10)
        tx=x+w*.5+.497
        self.softbox((tx,.359,z-.727),(.727,.581,.718),.039,CHESTNUT,'wood')
        self.solid((tx,.364,z-.727),(.728,.606,.724))
        self.blister(tx,.481,z-.348,.61,.173,.053,SILL,'wood')
        self.disc(tx,.478,z-.31,.026,BRASS)
        self.rod((tx,.653,z-.834),(tx,1.022,z-.834),.041,BRASS)
        self.pipe((tx,.649,z-.834),(tx,.69,z-.834),.149,'steel',BRASS,13,.11)
        turning(self,(tx,.918,z-.834),[(0.,.187),(.029,.193),(.276,.129),(.284,.138)],'lamp',DAY,15)
        self.softbox((tx,.684,z-.514),(.411,.069,.187),.01,VINO,'paper')
        self.patio(tx,.722,z-.505,.148,.073,BRASS,'paper')

    def stove(self,x,z,roof_height=3.35):
        self.lod=MID
        self.solid((x,.584,z),(1.269,1.058,.857))
        self.softbox((x,.118,z),(1.554,.116,1.103),.041,'7e7061','stone')
        self.softbox((x,.602,z),(1.186,.719,.82),.061,'38483f','steel')
        self.softbox((x,.983,z),(1.29,.084,.916),.031,IRON,'steel')
        self.pipe((x+.413,1.011,z-.254),(x+.413,roof_height,z-.254),.11,'steel',IRON,13,.103)
        for y in [1.143,1.667,2.241,roof_height-.269]:
            self.pipe((x+.413,y,z-.254),(x+.413,y+.079,z-.254),.127,'steel',SLATE,13)
        self.blister(x-.075,.628,z+.453,.743,.457,.091,IRON)
        self.blister(x-.075,.628,z+.464,.638,.356,.057,'541c10','paper')
        self.lod=NEAR
        for s in [-1.,1.]:
            self.rod((x+s*.441,.163,z+.291),(x+s*.417,.347,z+.291),.056,BRASS)
        self.trim((x-.074,.63,z+.48),.706,.412,.031,.043,BRASS,'steel')
        for j in range(7):
            xx=x-.317+j*.08
            a=(xx-.061,.469,z+.477);b=(xx+.069,.47,z+.477)
            peak=(xx+.046*sin(j*3.367),.616+.081*cos(j*2.713),z+.479)
            self.face([a,b,(xx+.041,.556,z+.477),peak,(xx-.049,.559,z+.478)],FWD,'lamp','ee6c26')
            self.face([a,b,(xx+.022,.537+.036*sin(j),z+.486)],FWD,'lamp','f4ad43')
            self.blister(xx,.632,z+.498,.016,.376,.027,IRON)
        self.rod((x+.431,.497,z+.501),(x+.431,.794,z+.501),.026,BRASS)
        for j in range(4):
            self.disc(x-.41+j*.253,.907,z+.417,.041,BRASS,'steel',9)
        self.pipe((x-.257,1.022,z+.041),(x-.254,1.041,z+.041),.231,'steel',SLATE,18)
        # Stovetop kettle with rolled brass belly and lacquered handle.
        p=(x-.261,1.042,z+.038)
        turning(self,p,[(0,.149),(.04,.186),(.069,.192),(.191,.176),(.244,.142),(.252,.128)],'steel',BRONZE,18)
        turning(self,p,[(.251,.136),(.271,.148),(.284,.081),(.307,.037),(.322,.048)],'steel',BRASS,17)
        self.tube([add(p,(.153*cos(i*pi/12),.197+.236*sin(i*pi/12),0.))for i in range(13)],.022,IRON,'steel',6)
        self.pipe(add(p,(-.136,.084,.0)),add(p,(-.298,.288,.0)),.067,'steel',BRONZE,11,.041)
        self.pipe(add(p,(-.3,.287,.0)),add(p,(-.311,.303,.0)),.041,'shade',INK,11)
        self.rod((x+.471,1.237,z-.179),(x+.473,1.238,z+.248),.015,BRONZE)

    def sofa(self,x,z):
        self.lod=MID
        self.softbox((x,.306,z),(2.534,.227,.843),.053,POST,'wood')
        self.solid((x,.479,z),(2.516,.84,.867))
        for s in (-1,1):
            self.softbox((x+s*1.158,.533,z),(.214,.497,.831),.081,OAK,'wood')
            for t in [-1,1]:self.box((x+s*1.011,.159,z+.279*t),(.117,.18,.117),POST,'wood')
        self.lod=NEAR
        for s in (-1,1):
            couch_pad(self,(x+s*.513,.468,z+.037),(1.012,.203,.776),'596856',n=16)
            with self.frame((x+s*.513,.781,z-.326),pi*.5):
                couch_pad(self,O,(.197,.681,1.076),'768064',.147,.382,.049,.176,16)
                if s<0:couch_pad(self,(-.19,-.017,-.158),(.191,.529,.505),'a14c31',.297,.469,.211,.716,16)

    def service(self,w=2.684,ledger=True):
        x,y,z=self.spec.counter
        self.lod=MID
        self.box((x,(y+.067)*.5,z),(w,y-.067,.774),CHESTNUT,'wood',True)
        self.softbox((x,y,z),(w+.147,.092,.921),.036,MAPLE,'wood')
        self.blister(x,.201,z+.431,w+.014,.216,.133,POST,'wood')
        for i in range(3):
            xx=x+(i-1)*w*.316
            self.trim((xx,y*.613,z+.414),w*.306,.511,.042,.039,SILL)
        self.lod=NEAR
        self.finish_panel((x,y*.613,z+.452),w*.263,.322,FOLK,VINO,(2.,1.))
        if ledger:
            self.softbox((x-.479,y+.108,z+.081),(.721,.111,.469),.023,'6f3e22','wood')
            for s in [-1.,1.]:
                self.softbox((x-.48+s*.161,y+.161,z+.073),(.316,.048,.424),.018,'e9dfc6','paper')
                for j in range(8):self.patio(x-.48+s*.161,y+.186,z-.061+.041*j,.234,.006,IRON,'paper')
            self.rod((x-.308,y+.197,z+.198),(x-.176,y+.198,z-.04),.013,POST)
            p=(x+.581,y+.061,z+.116)
            turning(self,p,[(0.,.123),(.027,.139),(.047,.136),(.058,.119),(.097,.102),(.128,.061),(.137,.026)],'steel',BRASS,15)
            self.rod(add(p,(0.,.136,.0)),add(p,(0.,.193,.0)),.016,IRON)
            self.pipe(add(p,(0.,.179,.0)),add(p,(0.,.193,.0)),.043,'steel',BRONZE,12)
            if w>2.1:self.plant((x+w*.396,y+.046,z-.091),.464,.147,FERN,'887436','d96849')

    def pendant(self,p,top=3.376,n=5):
        self.lod=MID
        x,y,z=p
        self.rod((x,top,z),p,.022,IRON,'steel',7)
        self.cornice(p,.481,.051,.081,IRON,'steel',17)
        for j in range(n):
            a=j*TAU/n
            q=radial_point(p,.461,a)
            self.rod(add(p,(0.,.277,0.)),q,.014,IRON,'steel',5)
            self.pipe(q,add(q,(0.,.043,0.)),.098,'steel',BRONZE,10,.087)
            turning(self,q,[(.04,.073),(.146,.083),(.213,.061),(.239,.03)],'lamp',DAY,10)
        turning(self,p,[(-.131,.029),(-.047,.087),(.149,.051),(.277,.086),(.321,.029)],'wood',SILL,11)

    def crate(self,x,z,s=.97):
        self.lod=MID
        self.box((x,.41*s,z),(.782*s,.627*s,.651*s),POST,'wood',True)
        self.lod=NEAR
        for k in range(4):
            self.blister(x,(.201+k*.143)*s,z+.376*s,.844*s,.117*s,.079*s,tint(MAPLE,.724+.091*k),'wood')
        for t in [-1,1]:
            self.box((x+t*.334*s,.407*s,z+.386*s),(.086*s,.692*s,.091*s),ACACIA,'wood')
        self.beam((x-.314*s,.13*s,z+.409*s),(x+.316*s,.697*s,z+.409*s),.084*s,.054*s,'wood',ACACIA,FWD)

    def stack(self,p,w=1.727):
        x,y,z=p
        self.lod=MID
        self.box((x,y+.079,z),(w+.114,.166,.758),POST,'wood')
        self.solid((x,y+.581,z),(w,1.146,.828))
        for s in [-1,1]:
            self.box((x+s*w*.5,y+.651,z),(.118,1.241,.747),CHESTNUT,'wood')
        n=max(4,int(w/.231))
        self.lod=NEAR
        for j in range(5):
            k=n-(j//3)
            for i in range(k):
                xx=x+(i-(k-1)*.5)*w/n
                yy=y+.276+j*.18
                end=z+self.rng.uniform(.354,.479)
                r=self.rng.uniform(.089,.119)
                self.pipe((xx,yy,z-.361),(xx,yy,end),r,'wood',POST,7,r*.947)
                self.disc(xx,yy,end+.007,r*.839,tint(MAPLE,self.rng.uniform(.796,1.121)),'wood',7)
                if (i+j)%2==0:self.disc(xx+.011,yy+.008,end+.013,r*.324,SILL,'wood',6)
