"""Working stables and a grape-covered courtyard for the hill towns."""
from east30_alpine_kit_lodge import *

DRY='c49946'
FIBRE='b58b4a'
FERRO='3b3734'
RUSSET_RED='913d2a'
BROWN_OAK='6e472e'
VINE='557832'
PURPLE='4c3248'

class Vines(Trade):
    def vine_leaf(self,p,direction,normal,length,c):
        axis=unit(direction)
        right=unit(cross(normal,axis))
        n=unit(cross(axis,right))
        def point(t,u):
            q=add(add(p,mul(axis,length*t)),mul(right,length*u))
            return add(q,mul(n,length*(.14*sin(t*pi)-abs(u)*.216)))
        shape=[(0.,.0),(-.039,-.349),(.258,-.411),(.371,-.293),(.589,-.502),(.693,-.242),
               (.628,-.116),(1.,.0),(.683,.132),(.556,.437),(.381,.299),(.066,.386)]
        self.face([point(*q)for q in shape],n,'leaf',c,axes=(right,axis))

    def grape_cluster(self,p,h=.321,c=PURPLE):
        self.lod=NEAR
        self.rod(p,add(p,(0.,-.577*h,.0)),.008,'63482b','wood',4)
        for i in range(13):
            t=i/13.
            radius=h*(.136-.051*t)
            q=radial_point(p,h*.226*(1.-t),i*2.398,-(.241+.729*t)*h)
            col=tint(c,.821+.311*self.rng.random())
            # Low-polygon berries share a smooth normal field on the skin.
            ring=[]
            for j in range(5):
                a=j*TAU/5.
                ring.append(radial_point(q,radius,a))
            for sign in [-1.,1.]:
                pole=add(q,(0.,sign*radius*1.239,.0))
                for j in range(5):
                    knots=[ring[j-1],ring[j],pole]
                    self.face(knots,[unit(sub(v,q))for v in knots],'porcelain',col,uv=[(0,0),(1,0),(.5,1)])

    def grapevine(self,path,width=.31,leaf=.221,fruit=False,c=VINE):
        self.lod=MID
        self.tube(path,.029,'5e3f27','wood',5)
        self.lod=NEAR
        for j in range(1,len(path)):
            p=path[j]
            a=path[j-1]
            direction=unit(sub(p,a))
            normal=UP if abs(direction[1])<.84 else FWD
            left=unit(cross(normal,direction))
            side=1 if j%2==0 else -1
            v=add(mul(left,side*.911),mul(direction,.424))
            q=add(add(mid(p,a),mul(v,width*self.rng.uniform(.581,1.12))),(.0,.037*sin(j*1.631),.0))
            self.rod(mid(p,a),q,.011,'697041','wood',4)
            if fruit and j%5==0:
                self.grape_cluster(q,.341,'4b334d' if (j//5)%2 else '7c8e41')
            for k in range(3):
                growth=add(v,mul(direction,k-1))
                growth=add(growth,(.0,-self.rng.uniform(.117,.92),.0))
                tint0=tint(c,self.rng.uniform(.747,1.32))
                self.vine_leaf(q,growth,normal,leaf*self.rng.uniform(.661,1.353),tint0)
            self.vine_leaf(p,add(direction,mul(left,-side*.711)),normal,leaf*.944,tint(c,.841))

    def espalier(self,p,h,side=1.,c=VINE):
        self.lod=MID
        x,y,z=p
        trunk=[(x+.061*sin(i*1.87),y+h*i/10.,z+.047*cos(i*.81)) for i in range(11)]
        self.tube(trunk,.073,POST,'wood',6)
        for i in range(4):
            start=trunk[3+i*2]
            path=[]
            for j in range(7):
                q=add(start,(j*.201*side,.118*j+.101*sin(j*2.417),.076*sin(j*.751)))
                path.append(q)
            self.grapevine(path,.162,.182,False,c)

    def amphora(self,p,s=1.,col='ba6544'):
        self.lod=NEAR
        profile=[(.0,.144),(.041,.167),(.127,.174),(.326,.248),(.501,.264),
                 (.587,.231),(.687,.111),(.767,.096),(.809,.139),(.839,.137)]
        turning(self,p,[(h*s,r*s)for h,r in profile],'stone',col,14,lid=False)
        self.arc(p,.119*s,.711*s,.836*s,'stone',RIDGE,14,inner=True)
        self.halo(add(p,(0.,.839*s,0.)),.114*s,.141*s,IVORY,'stone',14)
        self.pipe(add(p,(0,.708*s,0)),add(p,(0,.718*s,0)),.119*s,'shade',SHADOW,12)
        for turn in (-1,1):
            chain=[add(p,(turn*s*x,s*y,.0))for x,y in [(.091,.742),(.192,.767),(.271,.716),(.281,.617),(.228,.493)]]
            self.tube(chain,.027*s,col,'stone',6)
        for h,r,w in [(.491,.273,.047),(.431,.269,.022),(.162,.194,.019)]:
            self.cornice(add(p,(0.,h*s,.0)),r*s,.017*s,w*s,IVORY,'stone',14)

    def goblet(self,p,s=.917,col=VINO):
        self.lod=NEAR
        profile=[(0.,.049),(.009,.051),(.016,.023),(.023,.008),(.11,.007),(.118,.017),
                 (.131,.044),(.157,.057),(.212,.054),(.241,.044)]
        with self.layer(MID):turning(self,p,[(h*s,r*s)for h,r in profile],'clear','b9b7a9',10,lid=False)
        self.pipe(add(p,(0.,.144*s,0.)),add(p,(0.,.189*s,0.)),.043*s,'porcelain',col,10,.051*s)

    def bottle(self,p,s=.979,c='3d5333',label='edcd8d'):
        profile=[(.0,.067),(.018,.073),(.247,.071),(.291,.057),(.333,.026),(.426,.024),(.447,.031)]
        turning(self,p,[(h*s,r*s)for h,r in profile],'porcelain',c,10)
        self.pipe(add(p,(0,.414*s,0)),add(p,(0,.457*s,0)),.031*s,'steel',BRONZE,9)
        self.arc(p,.073*s,.076*s,.208*s,'paper',label,7,-1.29,1.29)
        x,y,z=p
        self.disc(x,y+.151*s,z+.078*s,.027*s,VINO,'paper',9)
        self.plane(x,y+.106*s,z+.079*s,.063*s,.009*s,POST,'paper')

class Barn(Vines):
    def __init__(self,variant=0):super().__init__('barn',variant)

    def model(self):
        self.shell()
        self.loft()
        self.stalls()
        self.forage()
        self.wagon()
        self.tack()
        self.service(2.193)
        self.pendant((.0,3.267,3.419),5.191,4)

    def shell(self):
        w=11.976;d=14.758;z=-.318
        c=RUSSET_RED if not self.variant else CHESTNUT
        timber='d8c3a1' if not self.variant else POST
        self.footing(w+.49,d+.537,z)
        self.lod=MID
        self.patio(0.,.077,z,w-.071,d-.07,'9a8464','stone')
        for side in [-1.,1.]:
            with self.frame((0.,.0,z+side*d*.5),.0 if side>0. else pi):
                if side>0.:
                    self.section(-w*.5,w*.5,5.973,[(.0,4.011,.0,4.032)],c,BOARD,inside='836145')
                    self.lod=MID
                    self.box((.0,4.132,.208),(9.037,.184,.179),FERRO,'steel')
                    self.box((.0,4.191,.151),(9.247,.137,.277),IRON,'steel')
                    for s in [-1.,1.]:
                        x=s*3.212
                        self.box((x,2.041,.197),(2.301,3.889,.188),c,'wood')
                        self.finish_panel((x,2.047,.302),2.266,3.823,BOARD,tint(c,.841))
                        self.trim((x,2.047,.341),2.29,3.91,.147,.091,timber)
                        for sign in [-1.,1.]:
                            self.beam((x-.987,2.053+1.741*sign,.376),(x+.987,2.053-1.741*sign,.376),
                                      .143,.076,'wood',timber,FWD)
                            self.box((x+sign*.717,4.016,.291),(.086,.384,.079),IRON,'steel')
                            self.disc(x+sign*.718,4.161,.336,.121,IRON,'steel',11)
                        self.rod((x-s*.997,1.214,.491),(x-s*.997,1.617,.491),.039,IRON,'steel',7)
                        self.box((1.997*s,2.038,.009),(.197,4.047,.387),POST,'wood')
                        self.sconce(4.969*s,2.736)
                        self.lod=MID
                        self.blister(4.367*s,.432,.114,3.169,.761,.149,QUOIN,'stone')
                        self.finish_panel((4.367*s,.427,.127),3.168,.754,STONEWORK,LIMESTONE)
                else:
                    self.section(-w*.5,w*.5,5.973,[(-3.511,1.774,2.594,3.997),(3.511,1.774,2.594,3.997)],c,BOARD,inside='826046')
                    for x in [-3.511,3.511]:self.sash(x,3.2955,1.774,1.403,timber,POST)
                self.lod=MID
                self.box((.0,5.746,.138),(w+.413,.233,.233),timber,'wood')
                for j in [-1.,1.]:
                    self.box((j*(w*.5-.059),2.976,.066),(.26,5.824,.184),timber,'wood')
            with self.frame((w*.5*side,.0,z),side*pi*.5):
                windows=[-4.981,.0,4.981]
                self.section(-d*.5+.247,d*.5-.247,5.974,[(x,2.428,2.123,3.734)for x in windows],c,BOARD,inside='856346')
                for x in windows:self.sash(x,2.9285,2.428,1.611,timber,None,False,4)
                self.lod=MID
                for j in [-1.,1.]:
                    xx=j*2.417
                    self.box((xx,3.07,.072),(.173,5.89,.191),timber,'wood')
                    for sign in [-1.,1.]:
                        self.beam((xx,4.137,.106),(xx+sign*1.304,5.711,.106),.171,.134,'wood',timber,FWD)
                self.box((.0,.539,.094),(d,.986,.217),QUOIN,'stone')
                self.finish_panel((.0,.537,.218),d,.971,STONEWORK,LIMESTONE)
                self.box((.0,5.703,.059),(d,.223,.297),POST,'wood')
        self.title_board(self.spec.sign,self.spec.sign_w,.532,POST)
        self.downspouts(w,d,z,5.831,.989)
        self.crate(4.669,8.214)
        self.crate(5.652,8.197,.817)
        self.barrel(-4.874,8.136,1.299,True)

    def loft(self):
        k=self.variant
        front=7.061;back=-7.697
        self.lod=MID
        # Open truss roof. Tie beams carry a pulley with a low hook.
        for i in range(5):
            z=6.732-i*3.541
            self.box((0.,5.633,z),(11.871,.344,.327),POST,'wood')
            for s in [-1.,1.]:
                x=s*5.584
                self.box((x,2.879,z),(.28,5.711,.277),CHESTNUT,'wood')
                self.solid((x,2.882,z),(.273,5.726,.274))
                self.beam((x,4.271,z),(x-s*1.367,5.64,z),.217,.271,'wood',OAK,FWD)
                self.beam((x,5.576,z),(.0,9.638,z),.227,.264,'wood',POST,FWD)
                self.beam((x*.681,5.674,z),(.0,8.238,z),.197,.166,'wood',SILL,FWD)
            self.box((.0,7.779,z),(.227,4.184,.24),POST,'wood')
        for side,loc in [(1.,front),(-1.,back)]:
            with self.frame((.0,.0,loc),pi if side<0. else .0):
                c=RUSSET_RED if not k else SILL
                self.lod=FAR
                if not k:
                    q=[(-5.987,5.884,.0),(-4.147,8.678,.0),(0.,10.572,.0),
                       (4.147,8.678,.0),(5.987,5.884,.0)]
                    self.face(q,FWD,'wood',c)
                    self.face([sub(v,(.0,.0,.139))for v in q],(0,0,-1),'wood',CHESTNUT)
                    self.finish([add(v,(0.,.0,.013))for v in q],FWD,[(x,-y)for x,y,_ in q],BOARD,c)
                else:self.gable(5.883,11.976,4.694,c)
                self.lod=MID
                self.blister(.0,7.194,.136,3.187,2.14,.201,'2a211b','shade')
                self.trim((.0,7.194,.177),3.356,2.291,.137,.174,MAPLE)
                for j in range(11):
                    x=(j-5)*.274
                    self.box((x,7.161,.218),(.171,1.979,.111),POST,'wood')
                self.box((.0,6.827,.269),(3.203,.099,.122),ACACIA,'wood')
        if k:
            with self.frame((.0,0.,-.239)):
                self.roof(14.097,16.954,5.327,5.418,'6e5948',False,False)
        else:
            with self.frame((.0,.0,-.233)):self.gambrel()
        self.lod=MID
        self.box((0.,9.228,7.712),(.233,.246,2.63),CHESTNUT,'wood')
        self.beam((0.,8.41,7.178),(0.,9.209,8.611),.136,.148,'wood',POST,RIGHT)
        self.rod((.0,9.213,8.801),(.0,8.778,8.802),.036,IRON)
        self.pipe((-.119,8.558,8.819),(.119,8.558,8.819),.246,'steel',FERRO,12)
        self.rod((.016,8.534,9.027),(.016,5.477,9.027),.029,'a87943','wood',7)
        self.rod((.0,8.596,8.618),(.0,6.081,7.179),.029,'a87943','wood',7)
        self.tube([(.016,5.517,9.027),(.0,5.318,9.041),(.144,5.231,9.043),(.251,5.329,9.029),(.213,5.417,9.024)],.031,IRON,'steel',6)
        self.lod=FAR
        self.box((0.,10.714,-.718),(1.569,1.37,1.886),'b1966c','wood')
        self.lod=MID
        for side in [-1.,1.]:
            for i in range(4):
                self.box((side*.803,10.839+.147*i,-.717),(.047,.093,1.763),SHADOW,'wood')
                self.box((0.,10.838+.147*i,-.713+side*.959),(1.477,.093,.051),SHADOW,'wood')
        with self.frame((.0,.0,-.714)):self.roof(2.117,2.307,11.436,.751,BLUE_SLATE,False,False)

    def gambrel(self):
        self.lod=FAR
        for s in [-1.,1.]:
            profile=[(.0,10.771),(4.261,8.833),(6.881,5.163)]
            for (xa,ya),(xb,yb) in zip(profile,profile[1:]):
                pts=[(s*xa,ya,-8.391),(s*xb,yb,-8.391),(s*xb,yb,8.391),(s*xa,ya,8.391)]
                n=unit((s*(ya-yb),xb-xa,.0))
                self.face(pts,n,'roof',BLUE_SLATE)
                self.face([sub(p,(.0,.14,.0))for p in pts],mul(n,-1),'wood',POST)
                v=length(sub(pts[1],pts[0]))
                self.finish([add(p,mul(n,.017))for p in pts],n,[(0.,0.),(0.,v),(16.782,v),(16.782,.0)],SHINGLE,'555659')
                self.beam(pts[1],pts[2],.233,.259,'wood',RIDGE,RIGHT)
                self.lod=MID
                for i in (0,2):
                    self.beam(pts[i],pts[i+1],.228,.229,'wood',PLASTER,FWD)
                self.lod=NEAR
                for i in range(18):
                    z=-8.196+.953*i
                    self.beam((xa*s,ya-.193,z),(xb*s,yb-.193,z),.131,.147,'wood',CHESTNUT,FWD)
                self.lod=FAR
        self.rod((.0,10.791,-8.516),(.0,10.791,8.516),.161,SLATE,'steel',8,True)


    def stalls(self):
        self.lod=MID
        for side in [-1.,1.]:
            x=side*3.964
            for j in range(3):
                z=-6.51+3.144*j
                self.solid((x,.791,z),(3.117,1.386,.206))
                for k in range(4):
                    self.box((x,.31+.293*k,z),(3.171,.201,.116),ACACIA,'wood')
                self.box((x,1.423,z),(3.272,.154,.184),POST,'wood')
                self.box((x-side*1.516,.912,z),(.227,1.617,.214),POST,'wood')
                self.beam((x+1.278,.237,z+.077),(x-1.269,1.317,z+.078),.13,.108,'wood',CHESTNUT,FWD)
                self.lod=NEAR
                for y in [.297,1.113]:
                    self.blister(x-side*1.343,y,z+.118,.441,.108,.059,IRON)
                    self.disc(x-side*1.357,y,z+.159,.031,BRONZE,'steel',7)
                self.lod=MID
            # A shallow feed box hung by the inner rail.
            self.softbox((side*2.519,.753,-1.644),(.584,.107,1.538),.043,ACACIA,'wood')
            self.solid((side*2.514,.583,-1.646),(.613,.957,1.548))
            for s in [-1.,1.]:
                self.box((side*2.519+s*.259,.922,-1.644),(.067,.374,1.577),MAPLE,'wood')
                self.box((side*2.519,.922,-1.644+s*.732),(.563,.378,.097),ACACIA,'wood')
            self.lod=NEAR
            for i in range(17):
                p=(side*2.521,.947+.039*cos(i*1.347),-2.211+i*.066)
                self.rod(add(p,(-.167,-.069,.081)),add(p,(.181,.137,-.054)),.018,DRY,'wood',5)
            self.lod=MID
        self.box((0.,3.161,-5.719),(11.537,.236,3.511),CHESTNUT,'wood')
        for j in range(5):
            self.box((-4.662+2.304*j,2.981,-5.741),(.141,.207,3.751),POST,'wood')
        # Splayed ladder, leaning on the edge of the hayloft.
        a=(-1.524,.124,-2.876);b=(-1.524,3.437,-4.236)
        for s in [-1.,1.]:self.rod(add(a,(s*.317,0.,0.)),add(b,(s*.317,0.,0.)),.056,ACACIA,'wood',8)
        for j in range(11):
            p=mid(a,b,.041+.086*j)
            self.rod(add(p,(-.333,.0,.012)),add(p,(.333,.0,.012)),.041,ACACIA,'wood',8,True)
        self.solid((-1.516,1.418,-3.444),(.711,2.741,1.123))

    def bale(self,p,spin=.0,solid=True):
        x,y,z=p
        self.lod=MID
        with self.frame((x,y,z),spin):
            self.softbox((0.,.289,0.),(1.264,.569,.762),.084,DRY,'woven')
            if solid:self.solid((0.,.283,.0),(1.251,.556,.756))
            for side in (-1.,1.):
                self.finish_panel((.0,.283,.389),1.168,.479,HAY,DRY)
                self.box((side*.364,.288,.0),(.029,.584,.793),SHADOW,'wood')
            self.lod=NEAR
            self.finish([(-.617,.58,-.354),(.617,.58,-.354),(.617,.58,.354),(-.617,.58,.354)],UP,
                        [(0.,0.),(1.23,.0),(1.23,.709),(0.,.709)],HAY,DRY)
            for i in range(12):
                q=(self.rng.uniform(-.615,.615),self.rng.uniform(.107,.481),.381)
                self.rod(q,add(q,(.113*sin(i),.156*cos(i*.713),.133)),.006,DRY,'wood',4)

    def forage(self):
        for j in range(3):
            for i in range(3-j):
                self.bale((-3.721+.731*j+1.393*i,3.289+j*.58,-4.714),.037*sin(j*1.43+i),False)
        for i in range(4):
            self.bale((1.739+i*.971,3.289,-5.367),.853,False)
        self.bale((3.621,.079,-5.792),.216)
        self.bale((4.447,.079,-4.516),.043)
        self.bale((4.366,.667,-4.479),-.173)
        self.bale((-4.117,.079,-1.317),-.127)
        self.bale((-4.683,.078,4.349),.291)
        self.bale((-3.189,.079,4.437),-.223)
        self.bale((-4.09,.669,4.402),.073)
        self.lod=NEAR
        for j in range(87):
            p=(-3.741+self.rng.uniform(-1.041,1.267),.086,4.913+self.rng.uniform(-.297,.917))
            self.rod(p,radial_point(p,.19+.226*self.rng.random(),j*2.41,.011),.006,
                     tint(DRY,.776+.339*self.rng.random()),'wood',4)
        self.lod=MID
        for j in range(2):
            x=-4.863+j*.551
            self.pipe((x,.647,3.651),(x+.461,3.024,4.176),.029,'wood',MAPLE,7)
            self.rod((x+.197,2.964,4.123),(x+.718,2.878,4.136),.026,IRON)
            for k in range(5):
                q=(x+.233+.116*k,2.944-.022*k,4.115)
                self.rod(q,add(q,(.067,.443,.071)),.017,IRON,'steel',6)

    def wheel_rim(self,p,r):
        x,y,z=p
        self.lod=MID
        self.pipe((x,y,z-.147),(x,y,z+.16),.091,'wood',POST,9)
        self.pipe((x,y,z+.124),(x,y,z+.171),.069,'steel',BRONZE,11)
        for j in range(20):
            a=TAU*j/20;b=TAU*(j+1)/20
            def at(t,v):return (x+v*cos(t),y+v*sin(t),z)
            self.beam(at(a,r),at(b,r),.074,.127,'wood',CHESTNUT,FWD)
            if j%2==0:self.rod(p,at(a,r-.018),.027,SILL,'wood',6)
            self.lod=NEAR
            self.beam(at(a,r+.037),at(b,r+.037),.023,.142,'steel',IRON,FWD)
            self.lod=MID

    def wagon(self):
        with self.frame((3.59,.0,4.721),.0):
            self.lod=MID
            self.rod((0.,.581,-.976),(0.,.581,.977),.064,IRON)
            self.wheel_rim((0.,.581,.843),.471)
            self.wheel_rim((0.,.581,-.843),.471)
            self.softbox((0.,.68,.0),(2.391,.162,1.54),.053,POST,'wood')
            self.solid((.0,.738,.0),(2.361,1.327,1.767))
            for s in (-1,1):
                for j in range(4):
                    self.box((.0,.842+.178*j,.689*s),(2.171,.149,.081),SILL,'wood')
                    self.box((1.124*s,.842+.178*j,.0),(.079,.149,1.437),OAK,'wood')
                for d in (-1,1):
                    self.box((1.111*s,1.043,.717*d),(.111,.843,.124),POST,'wood')
                self.beam((-.981,.669,s*.52),(-2.199,1.098,s*.467),.103,.101,'wood',POST,FWD)
            self.bale((.0,.782,.0),-.051,False)
            self.lod=NEAR
            self.tube([(-.977,1.387,-.547),(-1.046,1.507,-.317),(-1.117,1.603,.017),
                       (-1.19,1.513,.264),(-1.217,1.306,.417)],.029,DRY,'woven',6)

    def tack(self):
        self.lod=MID
        # Leather tack and brass buckles on the inside of the east gate.
        self.box((3.702,1.94,6.751),(2.717,.221,.183),ACACIA,'wood')
        for i in range(3):
            x=2.884+i*.823
            self.rod((x,1.923,6.713),(x,1.923,6.484),.041,BRASS,'steel',6)
            self.lod=NEAR
            self.tube([(x+.221*cos(k*TAU/18),1.431+.491*sin(k*TAU/18),6.541)for k in range(19)],
                      .033,RIDGE,'wood',6)
            self.tube([(x+.131*cos(k*TAU/12),1.527+.393*sin(k*TAU/12),6.491)for k in range(13)],
                      .024,SILL,'wood',5)
            self.trim((x+.211,1.504,6.511),.126,.168,.027,.043,BRASS,'steel')
        self.barrel(-4.884,1.432,1.017)
        self.barrel(-3.942,.737,1.164,True)
        self.lod=NEAR
        self.bottle((3.239,1.138,1.86),.867,FERN)
        self.crock((4.083,1.132,1.596),1.119)


class Pergola(Vines):
    def __init__(self,variant=0):super().__init__('pergola',variant)

    def model(self):
        k=self.variant
        self.footing(8.736,7.521,-.013,'7e735e')
        self.lod=MID
        self.patio(.0,.079,.0,8.679,7.443,'ac9b7d','stone')
        for j in range(8):
            for i in range(9):
                x=(i-4)*.933+.041*sin(j*2.117)
                z=(j-3.5)*.886
                self.patio(x,.084,z,.907,.862,tint(LIMESTONE,.837+.174*cos(i*1.191+j)),'stone')
        self.portico()
        self.green()
        self.tables()
        self.service(2.957)
        self.rear()
        self.title_board(self.spec.sign,self.spec.sign_w,.316,FERN if not k else VINO)

    def portico(self):
        k=self.variant
        self.lod=FAR
        for s in [-1,1]:
            for j in [-1,0,1]:
                x=s*3.613;z=j*3.047
                self.lod=FAR
                self.box((x,1.631,z),(.27,3.143,.27),POST,'wood')
                self.solid((x,1.551,z),(.471,2.973,.482))
                self.lod=MID
                self.softbox((x,.331,z),(.581,.531,.581),.073,QUOIN,'stone')
                self.softbox((x,.694,z),(.489,.21,.491),.056,'c6a980','stone')
                self.box((x,2.811,z),(.487,.236,.394),OAK,'wood')
                for t in (-1,1):
                    self.box((x,1.211+.762*t,z),(.292,.069,.297),BRONZE,'steel')
                self.beam((x,2.297,z),(x-s*.727,2.982,z),.136,.164,'wood',POST,FWD)
                if j>-1:self.beam((x,2.393,z),(x,3.061,z-.706),.127,.173,'wood',CHESTNUT,RIGHT)
                if j<1:self.beam((x,2.393,z),(x,3.061,z+.706),.127,.173,'wood',CHESTNUT,RIGHT)
            self.lod=FAR
            self.box((s*3.618,3.056,.0),(.249,.259,7.029),POST,'wood')
            self.box((.0,3.071,s*3.037),(8.321,.237,.261),CHESTNUT,'wood')
            self.lod=MID
            for j in [-1,1]:
                self.box((s*3.613,2.92,3.057*j),(.733,.133,.791),ACACIA,'wood')
        self.lod=FAR
        for i in range(12):
            x=(i-5.5)*.713
            self.box((x,3.219,.0),(.133,.184,7.376),CHESTNUT,'wood')
            self.lod=MID
            for s in (-1,1):
                self.box((x,3.193,3.599*s),(.166,.257,.221),OAK,'wood')
            self.lod=FAR
        for j in range(7):self.box((.0,3.348,(j-3)*1.04),(8.449,.076,.126),POST,'wood')
        self.lod=MID
        for x in (-1.337,1.337):self.box((x,2.909,3.312),(.084,.536,.097),IRON,'steel')
        if k:
            # Woven shade strips sag gently between the cross slats.
            for j in range(4):
                x=(j-1.5)*1.712
                def point(s,t):return (x+s*.614,3.267-.253*sin(pi*t)**2,-3.098+t*6.193)
                for u,v in pair(14):
                    q=[point(-1.,u),point(1.,u),point(1.,v),point(-1.,v)]
                    self.face(q,UP,'cloth',CANVAS if j%2==0 else 'b66448')
        for j in range(3):
            z=(j-1)*2.37
            path=self.wire((-3.512,3.169,z),(3.516,3.169,z),.466,.014,IRON,15)
            self.lod=NEAR
            for i in range(7):
                x,y,z=path((i+.5)/7)
                self.pipe((x,y,z),(x,y-.087,z),.031,'steel',IRON,7)
                turning(self,(x,y-.111,z),[(-.067,.017),(-.044,.061),(.027,.061),(.058,.027)],'lamp',DAY,8)
            self.lod=MID

    def green(self):
        k=self.variant
        self.lod=MID
        for side in [-1.,1.]:
            for j in (-1,1):
                x=side*3.607;z=j*3.046
                points=[(x+.213*sin(i*1.1),.191+.271*i,z+.216*cos(i*1.103))for i in range(13)]
                self.tube(points,.049,'5d452c','wood',6)
                self.grapevine(points,.219,.179,False)
        for j in range(7):
            z=(j-3)*.981
            points=[(-3.726+i*.414,3.501+.083*cos(i*2.196-j*.317),z+.234*sin(i*1.742+j))for i in range(19)]
            self.grapevine(points,.403,.388,j%2==0,'5e8536' if (j+k)%2 else '7d9239')
        for side in [-1.,1.]:
            points=[(-3.618+i*.414,3.211+.156*sin(i*2.381),3.254*side)for i in range(18)]
            self.grapevine(points,.261,.249,True,'637e3a')
        self.lod=NEAR
        for s in [-1,1]:
            self.plant((s*3.881,.086,1.731),1.123,.364,VINE,'a5633e','cc7b47')
            self.plant((s*3.833,.089,-1.75),1.277,.383,'597133','9d6441','eee4bd')

    def tables(self):
        x=-1.904;z=.946
        self.lod=MID
        self.solid((x,.479,z),(1.667,.734,1.055))
        tea_table(self,x,.893,z,0)
        self.softbox((x,.923,z),(1.561,.031,1.104),.011,IVORY,'woven')
        q=[(x+a,.947,z+b)for a,b in [(-.787,-.559),(.787,-.559),(.787,.559),(-.787,.559)]]
        self.finish(q,UP,[(0.,0.),(1.574,.0),(1.574,1.118),(.0,1.118)],GINGHAM,FERN if self.variant else VINO)
        self.lod=NEAR
        for s in (-1.,1.):
            xx=x+.261*s;zz=z+.979*s
            chair(self,xx,zz,pi if s>0. else .0,self.variant)
            self.solid((xx,.479,zz),(.529,.763,.533))
            self.pipe((xx,.949,z+s*.263),(xx,.974,z+s*.263),.172,'porcelain',IVORY,12,.191)
            self.pipe((xx,.975,z+s*.263),(xx,.991,z+s*.263),.11,'porcelain','d3b479',12)
            self.rod((xx+.239*s,.969,z+.131*s),(xx+.239*s,.969,z+.417*s),.016,STEEL)
            self.goblet((xx+.267*s,.947,z+.029*s),.911)
        self.bottle((x-.603,.947,z+.147),1.067)
        self.crock((x+.557,.947,z-.123),.768)
        self.barrel(2.727,1.487,1.013,True)
        self.lod=NEAR
        self.amphora((2.727,.982,1.49),.666)
        self.goblet((2.547,.991,1.379))
        self.bench((2.39,.083,2.632),1.87)

    def rear(self):
        self.lod=MID
        self.box((.0,1.059,-3.047),(7.248,1.943,.161),LIMESTONE,'stone',True)
        self.finish_panel((.0,1.062,-2.946),7.191,1.89,STONEWORK,LIMESTONE)
        self.box((.0,2.054,-3.037),(7.36,.171,.446),QUOIN,'stone')
        for i in range(3):
            self.arched_window(-2.273+i*2.237,.569,-2.896,1.633,1.147,FERN)
        self.lod=NEAR
        self.crock((1.897,1.116,-1.034),.773)
        self.bottle((.083,1.118,-1.143),.946)
        self.barrel(-2.443,-1.628,.947)
        self.amphora((-2.46,.914,-1.642),.773)
        self.barrel(-1.14,-2.431,1.06,True)
