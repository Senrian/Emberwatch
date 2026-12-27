"""Dairy shop, inn and covered loggia. Commercial anchors are +Z facing."""
from east30_alpine_kit_houses import *

GOLDEN='e5aa4f'
RIND='c58437'
PALE_YELLOW='f2c267'
CHEESE_RED='9b3425'

class Trade(House):
    def archway(self,x,y,z,r,w,depth,c=LIMESTONE,n=21):
        # Separate radial voussoirs with a proud keystone.
        for i in range(n):
            a=(i+.026)*pi/n;b=(i+.974)*pi/n
            keystone=i==n//2
            high=r+w*(1.312 if keystone else 1.)
            tip=z+(.058 if keystone else 0.)
            def p(t,rad,d):return (x+rad*cos(t),y+rad*sin(t),d)
            tint0=tint(c,.921+.089*cos(i*3.817))
            pts=[p(a,r,tip),p(b,r,tip),p(b,high,tip),p(a,high,tip)]
            self.face(pts,FWD,'stone',tint0)
            for rad,sign in [(r,-1),(high,1)]:
                self.face([p(a,rad,tip),p(b,rad,tip),p(b,rad,z-depth),p(a,rad,z-depth)],
                          (sign*cos(a),sign*sin(a),0.),'stone',tint0)
            if keystone or self.lod==NEAR:
                for t,side in [(a,-1),(b,1)]:
                    self.face([p(t,r,tip),p(t,high,tip),p(t,high,z-depth),p(t,r,z-depth)],
                              (-side*sin(t),side*cos(t),.0),'stone',tint(c,.716))

    def arched_window(self,x,y,z,w,h,col=POST):
        self.lod=MID
        r=w*.5
        top=y+h-r
        self.surface(x,y+(h-r)*.5,z,w,h-r,'4e6467','glass')
        self.face([(x,top,z)]+[(x+r*cos(i*pi/14),top+r*sin(i*pi/14),z)for i in range(15)],FWD,'glass',GLASS)
        for s in [-1.,1.]:
            self.box((x+s*(r+.043),y+(h-r)*.5,z),(.117,h-r+.114,.168),col,'wood')
        self.box((x,top,z+.049),(w,.067,.116),col,'wood')
        self.box((x,y+h*.5,z+.046),(.051,h,.103),col,'wood')
        self.box((x,y-.073,z+.081),(w+.417,.171,.373),LIMESTONE,'stone')
        self.archway(x,top,z+.124,r,.141,.164,LIMESTONE,13)
        self.lod=NEAR
        for t in [.25,.75]:
            self.beam((x,top,z+.114),(x+r*cos(t*pi),top+r*sin(t*pi),z+.114),.039,.043,'wood',col,FWD)

    def barrel(self,x,z,scale=1.,logo=False,collision=True):
        p=(x,Y,z)
        self.lod=MID
        turning(self,p,[(h*scale,r*scale) for h,r in [(0,.301),(.071,.324),(.241,.365),(.451,.376),(.652,.356),(.863,.319),(.89,.312)]],
                'wood',CHESTNUT,14)
        if collision:self.solid(add(p,(.0,.434*scale,.0)),(.689*scale,.889*scale,.689*scale))
        for y,r in [(.069,.336),(.207,.379),(.691,.369),(.838,.339)]:
            self.cornice(add(p,(.0,y*scale,0.)),r*scale,.028*scale,.059*scale,IRON,'steel',14)
        self.lod=NEAR
        for i in range(14):
            a=TAU*i/14.
            self.tube([radial_point(p,r*scale,a,h*scale)for h,r in [(.0,.308),(.207,.367),(.462,.377),(.71,.357),(.884,.317)]],.007,POST,'wood',4)
        if logo:
            self.disc(x,Y+.451*scale,z+.391*scale,.134*scale,BIRCH,'wood',11)
            self.disc(x,Y+.451*scale,z+.399*scale,.072*scale,RUSSET,'wood',10)

    def crock(self,p,s=.9,col=IVORY):
        profile=[(.0,.094),(.023,.101),(.081,.126),(.177,.136),(.231,.091),(.284,.061),(.312,.084),(.329,.079)]
        turning(self,p,[(h*s,r*s)for h,r in profile],'porcelain',col,11,lid=False)
        self.pipe(add(p,(0,.304*s,0)),add(p,(0,.31*s,0)),.066*s,'shade',SHADOW,11)
        self.cornice(add(p,(0,.126*s,0)),.139*s,.013,.031*s,TEAL,'porcelain',11)
        self.tube([add(p,(s*(.097+.096*sin(j*pi/8)),s*(.173+.099*cos(j*pi/8)),0.))for j in range(9)],.016*s,col,'porcelain',6)

    def chalk(self,x,z,top=1.218):
        self.lod=MID
        self.solid((x,top*.49,z),(.841,top,.611))
        self.box((x,top-.451,z+.053),(.847,.92,.063),'25352f','paper')
        self.trim((x,top-.451,z+.073),.906,.964,.066,.083,ACACIA)
        for s in [-1.,1.]:
            self.beam((x+.39*s,top-.068,z-.037),(x+.39*s,.084,z-.331),.066,.066,'wood',ACACIA,RIGHT)
            self.beam((x+.39*s,top-.196,z+.064),(x+.39*s,.083,z+.221),.064,.072,'wood',ACACIA,RIGHT)
        self.lod=NEAR
        self.rod((x-.461,top+.039,z),(x+.461,top+.039,z),.031,BRASS)
        for y in [top-.318,top-.736]:
            self.plane(x,y,z+.138,.677,.018,IVORY,'paper')
        for s in [-1.,1.]:self.disc(x+s*.32,top-.148,z+.138,.031,BIRCH,'paper',6)

class Cheese(Trade):
    def __init__(self,variant=0):super().__init__('cheese',variant)

    def model(self):
        self.shopfront()
        self.display()
        self.craft()
        self.provisions()
        self.pendant((-.332,2.637,-.734),3.83,5)

    def shopfront(self):
        k=self.variant
        z=-.814;d=7.883;w=11.281
        c=['e6b05e','dca387'][k];shutter=[FERN,'784639'][k]
        self.footing(11.774,8.335,z)
        self.lod=MID
        self.patio(.0,.078,z,w-.169,d-.123,'b59e7f','stone')
        for i in [-1,1]:
            with self.frame((.0,.0,z+i*d*.5),.0 if i>0. else pi):
                if i>0:
                    self.section(-w*.5,w*.5,3.911,[(-3.444,2.977,.626,2.578),
                                  (.0,2.167,.0,3.199),(3.444,2.977,.626,2.578)],c,LIME)
                    self.gate(2.173,2.217,shutter)
                    self.lod=MID
                    self.surface(.0,2.769,-.081,2.165,.896,'9bbfbd','clear')
                    self.archway(.0,2.081,.197,1.063,.214,.267,LIMESTONE)
                    for j in range(7):
                        a=(j+1)*pi/8.
                        self.beam((0.,2.146,-.027),(1.049*cos(a),2.089+1.028*sin(a),-.027),.039,.064,'wood',shutter,FWD)
                    for side in [-1.,1.]:
                        x=side*3.444
                        self.sash(x,1.602,2.977,1.952,shutter,panes=3)
                        self.sconce(1.624*side,2.161)
                        self.lod=MID
                        self.awning((x,2.884,.109),3.536,1.474,.614,VINO if k==0 else FERN,11)
                        self.box((x,2.926,.067),(3.776,.147,.286),POST,'wood')
                        self.blister(x,.331,.086,4.006,.476,.098,QUOIN,'stone')
                        self.finish_panel((x,.329,.098),4.001,.469,STONEWORK,QUOIN)
                else:
                    self.section(-w*.5,w*.5,3.911,[(.0,1.911,1.529,3.011)],c,LIME)
                    self.sash(.0,2.27,1.911,1.482,POST,shutter)
            with self.frame((i*w*.5,.0,z),i*pi*.5):
                self.section(-d*.5+.248,d*.5-.248,3.911,[(-1.517,1.378,.997,2.526),(1.612,1.449,.997,2.526)],c,LIME)
                for x0 in [-1.517,1.612]:self.sash(x0,1.7615,1.378 if x0<0 else 1.449,1.529,POST,shutter)
                self.blister(.0,.332,.061,d-.218,.534,.091,QUOIN,'stone')
                self.finish_panel((0.,.331,.078),d-.227,.527,STONEWORK,LIMESTONE)
        self.corners(w,d,z,.063,3.886,True)
        self.upper_floor(w,d,z,3.891,2.977,c)
        self.lod=MID
        self.box((.0,3.88,z),(w+.318,.191,d+.282),IVORY,'plaster')
        for side in [-1.,1.]:
            with self.frame((.0,.0,z+side*d*.5),pi if side<0 else .0):
                self.finish_panel((.0,5.378,.018),w,2.951,LIME,c)
                self.finish_panel((.0,6.493,.037),w,.307,FOLK,shutter,(14.,1.))
                for x0 in [-3.493,.0,3.493]:
                    if k==0:self.arched_window(x0,4.337,.047,1.596,1.786,shutter)
                    else:self.sash(x0,5.188,1.491,1.604,POST,shutter,True,2,2 if x0 else 0)
                if side>0:
                    self.balcony(3.876,4.069,.951,.994,True,shutter,2)
            with self.frame((side*w*.5,.0,z),pi*.5*side):
                self.finish_panel((.0,5.377,.018),d,2.938,LIME,c)
                for x0 in [-1.78,1.78]:self.sash(x0,5.19,1.484,1.53,POST,shutter,True)
        self.corners(w,d,z,3.978,2.853,True)
        if k==0:
            with self.frame((0.,.0,-.613)):
                self.hip(12.893,9.54,6.947,2.167,'ac4f2d',5.133)
        else:
            with self.frame((0.,.0,-.437),pi*.5):
                self.roof(9.893,12.871,6.927,2.57,'975135',True,False)
            for s in [-1,1]:
                with self.frame((s*w*.5,.0,-.442),s*pi*.5):self.gable(6.801,8.576,2.443,IVORY,LIME)
        self.flue(-3.932,-2.077,6.36,9.782,.721,LIMESTONE)
        self.title_board(self.spec.sign,self.spec.sign_w,.456,shutter)
        self.downspouts(w,d,z,6.881,.781)
        self.chalk(-1.914,4.983)
        self.barrel(4.397,4.041,1.081,True)
        self.barrel(-4.468,3.948,.947,True)
        self.lod=NEAR
        self.plant((4.396,1.042,4.043),.747,.211,FERN,'b66537','d1523d')
        self.plant((-4.461,.917,3.947),.714,.236,FERN,'a77442','f1d891')

    def wheel(self,p,r,h,col=GOLDEN,cut=False,stamp=True):
        # True circular cuts expose a porous, buttery paste beneath the rind.
        x,y,z=p
        start=.441 if cut else 0.
        end=TAU-.731 if cut else TAU
        n=18 if r>.2 else 13
        self.arc(p,r,.014,h-.019,'woven',col,n,start,end)
        for low,up,r1,r2 in [(0.,.015,.933,1.),(h-.021,h,1.,.944)]:
            for t,u in pair(n):
                a=start+(end-start)*t;b=start+(end-start)*u
                self.face([radial_point(p,r*r1,a,low),radial_point(p,r*r1,b,low),
                           radial_point(p,r*r2,b,up),radial_point(p,r*r2,a,up)],
                          unit(add(radial((a+b)*.5),(0.,1. if up==h else -1.,0.))),'woven',col)
        q=[(x,y+h,z)]+[radial_point(p,r*.944,start+(end-start)*i/n,h)for i in range(n+1)]
        self.face(q,UP,'woven',tint(col,1.034))
        if stamp:
            self.halo(add(p,(.0,h+.004,.0)),r*.441,r*.618,VINO if col!=CHEESE_RED else IVORY,'paper',n,(start,end))
            self.patio(x,y+h+.006,z,r*.641,r*.183,IVORY,'paper')
        if cut:
            for angle,sign in [(start,-1.),(end,1.)]:
                q=[p,radial_point(p,r,angle),radial_point(p,r,angle,h),add(p,(0,h,0))]
                normal=mul(radial(angle+pi*.5),sign)
                self.finish(q,normal,[(0,0),(r,0),(r,h),(0,h)],CHEESE,PALE_YELLOW)
                for j in range(8):
                    at=radial_point(p,self.rng.uniform(.161,.849)*r,angle,h*self.rng.uniform(.194,.818))
                    at=add(at,mul(normal,.002))
                    self.face([add(at,add(mul(radial(angle),.012*cos(i*TAU/8)),(0.,.008*sin(i*TAU/8),0.)))for i in range(8)],normal,'woven',RIND)

    def wedge(self,p,rot,col):
        with self.frame(p,rot):
            lo=[(-.147,.0,-.094),(.147,.0,-.094),(.0,.0,.197)]
            hi=[add(q,(0,.157,0))for q in lo]
            self.face(hi,UP,'woven',col)
            self.face([lo[0],lo[1],hi[1],hi[0]],(0,0,-1),'woven',RIND)
            for i in range(2):
                q=[lo[i],lo[2],hi[2],hi[i]]
                self.finish(q,unit((2*i-1,0.,.474)),[(0,0),(.332,0),(.332,.157),(0,.157)],CHEESE,col)


    def display(self):
        x,y,z=self.spec.counter
        self.service(4.053,False)
        self.lod=MID
        # Curved deli case on the left, cutting block on the right and a
        # 94 cm open section in the middle for the shopkeeper's hands.
        cx=x-1.041
        self.softbox((cx,y+.091,z),(1.917,.097,.773),.033,QUOIN,'stone')
        path=[(.422,.08),(.419,.34),(.344,.491),(.226,.637),(-.051,.694),(-.411,.694)]
        for a,b in zip(path,path[1:]):
            u=(cx-.974,y+a[1],z+a[0]);v=(cx-.974,y+b[1],z+b[0])
            self.face([u,v,add(v,(1.948,0.,0.)),add(u,(1.948,0.,0.))],
                      unit((.0,a[0]-b[0],b[1]-a[1])),'clear','b8cccb')
        for sign in (-1.,1.):
            xx=cx+sign*.973
            self.tube([(xx,y+h,z+d)for d,h in path],.024,BRONZE,'steel',7)
            self.rod((xx,y+.093,z-.414),(xx,y+.694,z-.411),.022,SLATE)
            q=[(xx,y+h,z+d)for d,h in path]+[(xx,y+.078,z-.411)]
            self.face(q,(sign,.0,.0),'clear','c5d5d2')
        self.blister(cx,y+.093,z+.441,1.991,.117,.071,FERN)
        self.blister(cx,y+.627,z+.269,1.947,.044,.044,BRASS)
        self.rod((cx-.923,y+.61,z-.038),(cx+.923,y+.61,z-.038),.018,'fbcd8b','lamp',8)
        self.rod((cx-.997,y+.702,z-.411),(cx+.997,y+.702,z-.411),.027,SLATE)
        self.lod=NEAR
        for i in range(4):
            px=cx-.677+.449*i
            self.softbox((px,y+.164,z+.026),(.411,.039,.616),.017,ALU,'steel')
            self.wheel((px,y+.189,z-.068),.172,.133,[RIND,IVORY,CHEESE_RED,PALE_YELLOW][i],i%2==1,i%2==0)
            self.blister(px,y+.244,z+.247,.264,.108,.014,'f5e9cf','paper')
            self.plane(px,y+.26,z+.258,.184,.017,VINO,'paper')
            self.plane(px,y+.222,z+.258,.073,.013,IRON,'paper')
        # Laminated butcher's block and a triangular cut wheel.
        xx=x+1.154
        self.softbox((xx,y+.108,z),(1.531,.12,.694),.039,OAK,'wood')
        for j in range(13):self.patio(xx-.674+.11*j,y+.173,z,.056,.621,tint(SILL,.857+.281*cos(j*1.387)),'wood')
        self.wheel((xx-.347,y+.186,z-.064),.301,.176,GOLDEN,True,True)
        self.wedge((xx+.184,y+.177,z+.103),-.311,PALE_YELLOW)
        self.wedge((xx+.228,y+.185,z-.157),1.447,GOLDEN)
        self.softbox((xx+.546,y+.192,z-.039),(.096,.031,.373),.011,SILVER,'steel')
        self.softbox((xx+.549,y+.197,z+.181),(.073,.063,.189),.017,POST,'wood')
        self.disc(xx+.549,y+.193,z+.279,.012,BRASS,'steel',6)
        # Mechanical counter scale with dial, needle and shallow brass pan.
        sx=x+.213
        self.softbox((sx,y+.149,z+.063),(.401,.171,.439),.038,TEAL,'steel')
        self.pipe((sx,y+.332,z-.039),(sx,y+.332,z+.235),.173,'steel',TEAL,15)
        self.disc(sx,y+.332,z+.244,.157,IVORY,'paper',18)
        for j in range(13):
            a=(j-6)*.327
            self.rod((sx+.117*sin(a),y+.332+.117*cos(a),z+.249),
                     (sx+.142*sin(a),y+.332+.142*cos(a),z+.249),.006,IRON,'steel',4)
        self.rod((sx,y+.332,z+.258),(sx-.069,y+.439,z+.258),.008,VINO,'steel',5)
        self.pipe((sx,y+.487,z+.027),(sx,y+.537,z+.027),.166,'steel',BRASS,14,.267)

    def provisions(self):
        # Wooden maturation shelves behind the counter.
        self.lod=MID
        for side in [-1,1]:
            x=3.112*side
            self.solid((x,1.247,-3.972),(3.451,2.347,.971))
            for d in [-1,0,1]:
                self.box((x+1.627*d,1.432,-3.984),(.137,2.681,.819),POST,'wood')
            self.box((x,2.833,-3.972),(3.713,.188,.904),CHESTNUT,'wood')
            self.blister(x,2.724,-3.429,2.673,.282,.163,FERN,'wood')
            for i in range(4):
                y=.269+i*.599
                self.box((x,y,-3.967),(3.416,.087,.875),ACACIA,'wood')
                self.lod=NEAR
                for j in range(5):
                    xx=x+(j-2)*.634+.056*cos(i+j)
                    if i==3 and side<0:
                        self.crock((xx,y+.047,-3.863),1.183,IVORY if j%2 else OAK)
                        continue
                    if j==2:continue
                    r=.199+.046*cos(i*3.69+j*.834)
                    self.wheel((xx,y+.046,-3.857),r,.19,[PALE_YELLOW,IVORY,RIND,GOLDEN,CHEESE_RED][(i+j)%5],False,False)
                    if (j+i)%3:self.wheel((xx+.014,y+.236,-3.891),r*.913,.163,GOLDEN,False,False)
                self.lod=MID
        for s in (-1.,1.):
            x=s*3.481
            self.softbox((x,.516,2.373),(2.783,.706,.739),.056,POST,'wood')
            self.solid((x,.511,2.371),(2.787,.737,.781))
            self.softbox((x,.872,2.384),(2.906,.111,.791),.033,MAPLE,'wood')
            self.lod=NEAR
            for i in range(4):
                px=x-.979+.657*i
                if i==1 and s>0:
                    self.crock((px,.93,2.399),1.287)
                else:
                    self.wheel((px,.936,2.401),.233,.197,GOLDEN if i%2 else CHEESE_RED,False,True)
                    if i%3:self.wheel((px,1.136,2.395),.216,.184,PALE_YELLOW if i==1 else IVORY,False,True)
                self.blister(px,1.033,2.75,.381,.163,.037,PLASTER,'paper')
                self.plane(px,1.053,2.773,.194,.029,IRON,'paper')
            self.lod=MID
        self.rug((0.,.086,.299),1.223,2.336,FERN)
        self.lod=NEAR
        for s in (-1.,1.):
            self.rod((s*1.674,3.693,-3.324),(s*1.674,3.121,-3.324),.026,BRASS)
        self.rod((-1.824,3.114,-3.324),(1.824,3.114,-3.324),.037,POST)
        # Paired hanging curds bound in string, away from food prep.
        for i in range(5):
            x=(i-2)*.648
            y=2.28+.179*cos(i*2.141)
            p=(x,y,-3.327)
            turning(self,p,[(0,.04),(.055,.132),(.167,.149),(.227,.124),(.314,.056),(.391,.081),(.444,.023)],'woven',CANVAS,10)
            self.pipe(add(p,(0,.269,0)),add(p,(0,.321,0)),.088,'woven',ACACIA,8)
            self.rod((x,y+.348,-3.327),(x,3.114,-3.326),.012,ACACIA)

    def craft(self):
        # Churn wheel and copper milk vat on the opposite side of the shop.
        self.barrel(-3.042,.018,1.291,True)
        self.lod=MID
        self.pipe((-3.041,1.211,.017),(-3.041,1.311,.017),.651,'wood',OAK,20,.633)
        self.solid((-3.041,1.173,.017),(1.274,.287,1.197))
        self.lod=NEAR
        self.wheel((-3.042,1.313,.017),.47,.261,GOLDEN,True)
        self.wedge((-2.661,1.315,.351),-.31,GOLDEN)
        self.barrel(-4.637,-1.923,1.161)
        x=-4.638;z=-1.927
        self.pipe((x,1.087,z),(x,1.224,z),.381,'steel',BRONZE,15,.462)
        self.arc((x,.0,z),.442,1.22,1.424,'steel',BRONZE,17)
        self.arc((x,.0,z),.431,1.223,1.425,'steel',BRASS,17,inner=True)
        self.cornice((x,1.412,z),.467,.039,.042,BRONZE,'steel',17)
        self.pipe((x,1.241,z),(x,1.29,z),.439,'porcelain',MILK,18)
        self.rod((x+.018,1.272,z),(x+.267,1.843,z-.102),.024,ACACIA,'wood',7)
        self.softbox((x+.023,1.344,z),(.109,.184,.034),.018,OAK,'wood')
        self.lod=MID
        self.box((-2.494,.58,4.003),(1.682,.921,.767),POST,'wood',True)
        self.softbox((-2.494,1.087,4.003),(1.804,.13,.837),.038,OAK,'wood')
        self.lod=NEAR
        for j in range(3):
            x=-3.031+j*.541
            p=(x,1.154,3.98)
            s=.741+.159*sin(j*1.531)
            turning(self,p,[(h*s,r*s)for h,r in [(0,.196),(.039,.217),(.517,.218),(.639,.126),(.731,.128),(.783,.163)]],
                    'steel',STEEL,15)
            self.pipe(add(p,(0,.776*s,0)),add(p,(0,.838*s,0)),.166*s,'steel',SLATE,13,.132*s)
            self.tube([add(p,(.204*s*cos(i*pi/12),s*(.518+.227*sin(i*pi/12)),.163*s))for i in range(13)],.014,IRON,'steel',5)
        self.crate(2.977,4.121,.934)
        self.crate(3.121,4.937,.796)


class Inn(Trade):
    def __init__(self,variant=0):super().__init__('inn',variant)

    def model(self):
        self.loggia()
        self.galleries()
        self.hearth()
        self.guestroom()
        self.reception()
        self.terrace()
        self.pendant((.0,2.938,.613),3.941,8)
        self.pendant((-5.719,2.813,1.414),3.941,4)
        self.pendant((4.761,2.792,.477),3.941,4)

    def loggia(self):
        w=17.055;d=10.881;z=-1.036
        self.footing(w+.581,d+.664,z)
        self.lod=FAR
        self.box((.0,.006,5.812),(17.84,.121,2.717),'978876','stone')
        self.solid((.0,-.061,5.813),(17.83,.25,2.719))
        for s in (-1,1):
            with self.frame((.0,.0,z+d*.5*s),.0 if s>0 else pi):
                if s>0:
                    self.section(-w*.5,w*.5,3.983,[(-5.627,3.476,.667,2.973),
                        (.0,2.546,.0,2.861),(5.627,3.476,.667,2.973)],IVORY,LIME)
                    self.gate(2.542,2.874,CHESTNUT)
                    for side in [-1.,1.]:
                        x=5.627*side
                        self.sash(x,1.82,3.476,2.306,POST,None,False,4)
                        self.sconce(1.937*side,2.133)
                        self.lod=MID
                        self.blister(x,.394,.123,5.536,.544,.18,QUOIN,'stone')
                        self.finish_panel((x,.394,.14),5.536,.54,STONEWORK,LIMESTONE)
                else:
                    self.section(-w*.5,w*.5,3.983,[(-5.461,2.094,.891,2.644),
                                  (5.631,2.094,.891,2.644)],'d4bf9e',STONEWORK)
                    for x0 in [5.631,-5.461]:self.sash(x0,1.7675,2.094,1.753,POST,SHUTTER,False,3)
            with self.frame((w*.5*s,.0,z),s*pi*.5):
                self.section(-d*.5+.244,d*.5-.244,3.983,[(-2.81,1.764,.919,2.611),(2.713,1.764,.919,2.611)],IVORY,LIME)
                for x0 in [-2.81,2.713]:self.sash(x0,1.765,1.764,1.692,POST,SHUTTER,False,3)
                self.blister(.0,.347,.066,d-.107,.516,.097,QUOIN,'stone')
                self.finish_panel((.0,.346,.074),d-.111,.512,STONEWORK,QUOIN)
        self.corners(w,d,z,.086,3.844,True)
        # Carriage porch. The two segmental arches remain open along
        # their full width, with a protected flat crossing at the centre.
        self.lod=MID
        self.box((.0,3.812,5.246),(17.881,.327,2.863),POST,'wood')
        self.box((.0,3.657,5.736),(17.41,.254,.268),CHESTNUT,'wood')
        for s in [-1,1]:
            for i,x0 in enumerate([3.573,8.043]):
                x=s*x0
                self.solid((x,1.908,5.713),(.533,3.663,.576))
                self.box((x,1.871,5.713),(.441,3.617,.46),POST,'wood')
                self.softbox((x,.419,5.721),(.738,.709,.763),.089,QUOIN,'stone')
                for h,w0 in [(3.536,1.011),(3.416,.752),(3.301,.579),(.827,.597)]:
                    self.box((x,h,5.713),(w0,.133,.591),SILL,'wood')
                self.beam((x,2.596,5.713),(x+s*(.963 if i==0 else -.963),3.571,5.713),.211,.199,'wood',ACACIA,FWD)
                self.beam((x,2.374,5.713),(x,3.591,4.497),.138,.168,'wood',CHESTNUT,RIGHT)
                self.lod=NEAR
                self.blister(x,2.21,5.983,.307,1.454,.107,ACACIA,'wood')
                self.finish_panel((x,2.208,5.996),.296,1.418,FOLK,VINO,(1.,4.))
                self.lod=MID
            x=5.812*s
            for j in range(19):
                a=j*pi/19;b=(j+1)*pi/19
                def arch(t,front=True):return (x+2.096*cos(t),2.384+1.112*sin(t),5.866 if front else 5.573)
                p=arch(a);q=arch(b)
                self.beam(p,q,.147,.314,'wood',POST,FWD)
                self.beam(add(p,(0.,-.016,.171)),add(q,(0.,-.016,.171)),.041,.049,'wood',MAPLE,FWD)
                self.face([p,q,(q[0],3.671,q[2]),(p[0],3.671,p[2])],FWD,'wood',CHESTNUT)
        self.title_board(self.spec.sign,self.spec.sign_w,.576,VINO)
        for x in (-2.637,2.637):self.rod((x,3.491,5.713),(x,3.692,5.713),.051,BRASS)

    def galleries(self):
        k=self.variant
        w=17.8;d=12.716;z=-.274
        a=[CHESTNUT,'8b5332'][k]
        c=['ead7af','e9d9bd'][k];accent=[FERN,VINO][k]
        self.upper_floor(w,d,z,3.988,6.649,c)
        for side in [-1.,1.]:
            with self.frame((.0,.0,z+d*.5*side),pi if side<0 else .0):
                self.finish_panel((.0,7.306,.014),w,6.626,LIME,c)
                for j in [0,1]:
                    y=4.079+j*3.183
                    for i in range(5):
                        x=(i-2)*3.421
                        if i==2 and j==1 and not k:self.arched_window(x,y+.571,.059,1.79,2.319,accent)
                        else:self.sash(x,y+1.567,1.587,1.762,POST,accent,True)
                    self.lod=MID
                    self.box((0.,y+.083,.095),(w+.246,.23,.219),a,'wood')
                    self.finish_panel((.0,y+2.861,.042),w-.137,.433,FOLK,accent,(22.,1.))
                    if side>0:
                        if j==0:self.balcony(w-.396,y+.16,1.334,1.39,True,a,1)
                        else:
                            for s in [-1,1]:
                                with self.frame((s*5.724,0.,0.)):
                                    self.balcony(5.719,y+.119,1.228,1.28,True,a,2 if k else 0)
                if not k:
                    self.gable(10.612,w,3.739,a)
                    self.sash(0.,11.837,1.633,1.667,MAPLE,accent,True,3)
                    self.balcony(4.417,10.797,1.079,1.161,True,POST,2)
                for s in [-1.,1.]:
                    self.lod=MID
                    self.box((s*(w*.5-.248),7.284,.089),(.193,6.506,.211),a,'wood')
                    self.box((s*2.161,8.894,.077),(.147,3.138,.183),a,'wood')
            with self.frame((w*.5*side,.0,z),side*pi*.5):
                self.finish_panel((.0,7.308,.017),d,6.613,LIME,c)
                for y in [4.079,7.262]:
                    for i in range(3):
                        x=(i-1)*3.729
                        self.sash(x,y+1.529,1.464,1.613,POST,accent,True,2,2 if i==1 else 0)
                    self.lod=MID
                    self.box((.0,y+.123,.117),(d+.221,.239,.249),POST,'wood')
                    self.finish_panel((.0,y+2.892,.044),d-.117,.321,FOLK,VINO,(17.,1.))
                for s in [-1.,1.]:
                    self.box(((d*.5-.248)*s,7.264,.077),(.186,6.491,.237),a,'wood')
        self.corners(w,d,z,4.171,6.397,False)
        with self.frame((0.,.0,.0)):
            if k==0:self.roof(20.49,16.164,10.271,4.249,BLUE_SLATE,False,True)
            else:self.hip(20.386,15.881,10.763,3.913,'93432b',7.139)
        self.downspouts(w,d,z,10.366,1.311)
        self.flue(-5.917,-2.718,10.711,13.893,.946,c)
        self.flue(5.447,-3.163,10.314,13.567,.882,LIMESTONE)
        self.lod=MID
        # Two hipped roof dormers carry the warm light of the attic.
        if k==1:
            for side in [-1,1]:
                with self.frame((side*4.291,.0,4.39)):
                    self.lod=FAR
                    self.box((0.,12.608,.0),(3.356,1.812,3.728),a,'wood')
                    self.lod=MID
                    with self.frame((.0,0.,1.866)):
                        self.sash(.0,12.718,1.594,1.085,MAPLE,None,True)
                        self.gable(13.471,3.36,.963,a)
                    self.roof(4.089,4.337,13.449,1.184,BLUE_SLATE,False,False)
        else:
            self.rod((0.,14.31,6.978),(0.,16.193,6.978),.028,BRASS)
            self.rod((-.747,15.512,6.978),(.774,15.512,6.978),.037,BRASS)
            self.face([(.627,15.271,6.998),(.997,15.523,6.998),(.627,15.751,6.998)],FWD,'steel',BRASS)
            self.pipe((.0,16.087,6.978),(.0,16.266,6.978),.071,'steel',BRASS,9,.021)


    def hearth(self):
        x=-.417;z=-5.731
        self.lod=MID
        self.softbox((x,.147,z+.671),(3.721,.179,1.653),.043,'806e58','stone')
        self.solid((x,1.043,z+.272),(3.157,2.067,1.68))
        self.box((x,1.134,z),(2.947,2.173,.816),'594432','stone')
        self.blister(x,1.041,z+.492,2.614,1.711,.313,'221c17','shade')
        self.box((x,2.811,z),(2.347,2.123,.941),QUOIN,'stone')
        self.finish_panel((x,2.763,z+.488),2.341,2.074,STONEWORK,LIMESTONE)
        for s in [-1.,1.]:
            self.box((x+s*1.291,1.061,z+.571),(.514,1.926,.757),QUOIN,'stone')
            self.finish_panel((x+s*1.291,1.061,z+.961),.507,1.91,STONEWORK,'aa9679')
        self.box((x,1.87,z+.564),(3.078,.599,.722),QUOIN,'stone')
        self.finish_panel((x,1.871,z+.946),3.07,.596,STONEWORK,LIMESTONE)
        self.box((x,2.222,z+.641),(3.489,.207,.991),POST,'wood')
        self.blister(x,2.938,z+.616,1.847,.962,.138,POST,'wood')
        self.finish_panel((x,2.932,z+.634),1.722,.824,FOLK,VINO,(2.,1.))
        self.lod=NEAR
        self.crock((x-1.336,2.333,z+.79),1.287)
        self.crock((x+1.248,2.336,z+.787),1.416,FERN)
        self.rod((x-.929,.39,z+.963),(x+.919,.39,z+.963),.046,IRON,'steel',8)
        for j in range(9):
            xx=x+(j-4)*.181
            self.rod((xx,.237,z+.913),(xx,.527,z+.963),.024,IRON,'steel',6)
        for j in range(4):
            zz=z+.611+.059*j
            self.rod((x-.692,.283+j*.092,zz),(x+.659,.331+j*.041,zz+.214),.093,SHADOW,'wood',9,True)
        for j in range(19):
            xx=x+(j-9)*.074
            zz=z+.563+.136*self.rng.random()
            h=self.rng.uniform(.229,.737)
            q=[(xx-.107,.377,zz),(xx+.113,.377,zz),(xx+.089,.493,zz),
               (xx+.102*sin(j*2.73),.381+h,zz),(xx-.06,.571,zz)]
            self.face(q,FWD,'lamp','f27632' if j%3 else DAY)
        self.rug((x,.083,-3.478),3.464,1.948,VINO)

    def guestroom(self):
        self.lod=MID
        # The small guest room connects to the hearth through a 1.47 m
        # opening, independent of the tables in the dining room.
        self.box((-3.273,1.946,-5.431),(.216,3.812,1.941),IVORY,'plaster',True)
        self.box((-3.273,1.946,-2.288),(.216,3.811,1.406),IVORY,'plaster',True)
        self.box((-3.273,3.138,-3.711),(.239,1.389,1.649),IVORY,'plaster')
        self.box((-5.904,1.924,-1.649),(5.211,3.771,.229),IVORY,'plaster',True)
        for z0 in [-4.492,-2.974]:
            self.box((-3.273,1.248,z0),(.281,2.401,.119),POST,'wood')
        self.box((-3.273,2.449,-3.741),(.281,.149,1.847),POST,'wood')
        self.bed(-5.871,-4.731)
        self.rug((-5.896,.082,-2.731),3.847,1.028,TEAL)
        self.lod=MID
        self.blister(-5.759,2.111,-1.459,3.173,1.474,.216,POST,'wood')
        self.blister(-5.759,2.112,-1.436,3.029,1.327,.07,CANVAS,'paper')
        self.lod=NEAR
        self.finish_panel((-5.757,2.113,-1.417),2.977,1.263,FOLK,'457453',(3.,1.))
        # Guest slippers, overnight luggage and a dining table.
        for i in [-1,1]:
            x=-6.964+i*.142
            self.softbox((x,.129,-3.367),(.191,.096,.351),.041,'974733','woven')
            self.softbox((x,.204,-3.422),(.201,.113,.181),.046,'ccab73','woven')
        self.bench((-7.223,.078,-2.347),1.268)
        self.lod=NEAR
        self.softbox((-7.239,.713,-2.329),(.941,.477,.471),.057,CHESTNUT,'woven')
        for x in [-7.549,-6.939]:self.box((x,.719,-2.329),(.059,.493,.498),BRONZE,'steel')
        self.tube([(-7.374,.925,-2.329),(-7.374,1.037,-2.329),(-7.139,1.037,-2.329),(-7.139,.925,-2.329)],.021,POST,'wood',5)
        self.lod=MID
        self.solid((-5.781,.473,1.391),(1.621,.796,1.162))
        tea_table(self,-5.781,.89,1.391,0)
        self.lod=NEAR
        tea_service(self,-5.781,.891,1.391)
        for i in [-1,1]:
            x=-5.781+i*1.213
            chair(self,x,1.391,-i*pi*.5,0)
            self.solid((x,.493,1.391),(.631,.871,.543))

    def reception(self):
        self.service(4.171)
        self.lod=MID
        self.box((5.238,1.837,-2.241),(5.34,3.561,.274),IVORY,'plaster',True)
        self.softbox((4.623,1.854,-2.013),(3.366,1.714,.274),.067,POST,'wood')
        self.blister(4.624,1.854,-1.848,3.217,1.594,.083,ACACIA,'wood')
        self.blister(4.624,2.983,-2.033,3.321,.512,.16,FERN,'wood')
        self.lod=NEAR
        # An oak key board, occupied rooms leave an empty brass hook.
        for i in range(8):
            x=3.264+i*.391
            for j in range(3):
                y=1.381+j*.501
                self.blister(x,y+.116,-1.818,.293,.108,.041,'dbbd88','paper')
                self.disc(x,y-.019,-1.774,.034,BRASS,'steel',7)
                if (i+j)%4:
                    self.rod((x,y-.019,-1.786),(x+.016,y-.108,-1.73),.011,IRON,'steel',5)
                    self.disc(x+.018,y-.161,-1.728,.068,BRONZE,'steel',9)
                    self.rod((x+.023,y-.173,-1.717),(x+.026,y-.27,-1.704),.011,IRON)
        self.lod=MID
        self.box((7.843,1.272,1.179),(.444,2.414,1.33),POST,'wood',True)
        with self.frame((7.612,.0,1.178),-pi*.5):
            self.blister(0.,1.323,.029,1.123,1.964,.134,SHADOW,'wood')
            for j in range(5):
                self.box((.0,.43+.457*j,.121),(1.301,.087,.398),CHESTNUT,'wood')
                self.lod=NEAR
                if j<4:
                    for i in range(7):
                        x=(i-3)*.137
                        colour=[VINO,FERN,'9f633b',TEAL,'b09058'][(i+j*3)%5]
                        self.blister(x,.641+.457*j,.294,.13,.311,.194,colour,'paper')
                        self.plane(x,.692+.457*j,.297,.097,.023,BIRCH,'paper')
                self.lod=MID
        # Luggage trolley and empty service shelves behind the desk.
        self.box((6.276,.236,-4.467),(2.011,.264,1.129),POST,'wood',True)
        for side in [-1.,1.]:
            x=6.269+side*.89
            self.rod((x,.296,-4.483),(x,1.52,-4.483),.047,BRASS)
            self.pipe((x,.187,-4.993),(x,.187,-4.856),.153,'steel',IRON,11)
        self.rod((5.381,1.521,-4.483),(7.165,1.521,-4.483),.041,BRASS)
        self.softbox((5.952,.704,-4.431),(.93,.663,.559),.069,'93623f','woven')
        self.softbox((6.672,.661,-4.331),(.399,.613,.597),.063,'657660','woven')
        self.solid((6.261,.723,-4.441),(1.899,.747,.834))

    def terrace(self):
        self.barrel(8.008,6.588,.977,True)
        self.barrel(-8.007,6.578,.979,True)
        for s in [-1,1]:
            self.lod=NEAR
            self.plant((s*8.013,.948,6.576),.887,.277,FERN,'935e41','d84632')
            self.bench((s*5.611,.078,5.884),2.419)
        self.chalk(2.338,6.37,1.377)
        self.crate(-2.961,6.514)
        self.lod=NEAR
        for i in [-1,1]:
            p=(-2.817+.221*i,.111,5.637)
            q=(-2.964+.239*i,2.528,4.501)
            self.beam(p,q,.053,.166,'wood',RUSSET if i>0 else TEAL,RIGHT)
            self.beam(q,add(q,(.0,.147,.076)),.045,.138,'wood',OAK,RIGHT)
            h=mid(p,q,.387)
            self.softbox(h,(.123,.129,.282),.031,IRON)
