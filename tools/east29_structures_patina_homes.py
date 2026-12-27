"""Additional low-floor fittings for occupied homes and civic lobbies."""
from east29_structures_patina_base import *
from east29_structures_city import Residential
from east29_structures_variants import Apartment

class Readback:
    """Observe the original builder's frames without changing its random sequence."""
    def __init__(self,*args):
        self.machines=[]
        self.clothes=[]
        self.planters=[]
        self.bays=[]
        self.door=None
        super().__init__(*args)

    def locate(self,p=O):return self.point(p),atan2(self.z[0],self.z[2])

    def condenser(self,p,c='b7b6a7',fan=True):
        self.machines.append(self.locate(p))
        super().condenser(p,c,fan)

    def laundry(self,p,width):
        self.clothes.append((self.locate(p),width))
        super().laundry(p,width)

    def flowerbox(self,p):
        self.planters.append(self.locate(p))
        super().flowerbox(p)

    def bay(self,x,width,depth,enclosed,index):
        self.bays.append((x,width,depth,enclosed,index))
        super().bay(x,width,depth,enclosed,index)

    def podium(self,w,side):
        if not side:self.door=self.locate()
        super().podium(w,side)

class TraceStandard(Readback,Residential):pass
class TraceAlternative(Readback,Apartment):pass

class HomeTrim(Trim):
    def __init__(self,kind,variant,press):
        super().__init__(kind,variant,press)
        data=(TraceStandard if not variant else TraceAlternative)(kind,variant)
        with self.frame(*data.door):
            self.landing(data)
            self.sill_grilles(data)
        for i,(p,angle)in enumerate(data.machines):
            if p[1]>17.683:continue
            # This plan has a stepped rear bay. Wrap the old chassis at
            # the corner so the grille and the label clear the masonry.
            elbow=self.key=='highrise_v2' and p[2]<-8. and abs(p[0])<7.247
            offset=max(.0,7.247-abs(p[0]))*(1. if p[0]>0 else -1.)if elbow else .0
            front=(p[0]+offset,p[1],p[2]-(.028 if elbow else .0))
            with self.frame(front,angle):
                if elbow:
                    self.blister(.0,.0,.386,.873,.548,.397,'b7b6a7')
                    self.blister(.0,.242,.397,.917,.067,.421,ALU)
                    self.blister(.0,-.293,.39,.888,.047,.397,GREY)
                self.ac_face(.0,.0,.0,i%2==0)
                self.plane(.211,-.101,.409,.019,.107,CHAR,'shade')
                self.disc(-.334,.169,.409,.012,ALU,'steel',5)
        for i,((p,angle),width) in enumerate(data.clothes):
            if p[1]>17.5:continue
            with self.frame(p,angle):
                self.drying_rack(width)
        for i,(p,angle)in enumerate(data.planters):
            if p[1]>14.113:continue
            with self.frame(p,angle):
                self.rail((.0,.031,.151),1.108,.249,.033,.032,SLATE)
                self.rod((-.481,-.129,.131),(-.481,.06,-.227),.019,GREY)
                self.rod((.481,-.129,.131),(.481,.06,-.227),.019,GREY)
                for j in range(5):
                    self.disc((j-2)*.214,.419+.074*cos(j*1.911),.04,.053,
                              ['c9502e','c05257','e7bc4e','cf642e','a5382a'][j],'paper',6)
        self.terraces(data)
        self.service_side(data)

    def landing(self,data):
        # Maintain a consistent access centre for all facade silhouettes.
        trim='32494c'if data.tall else '734933'
        self.blister(.0,3.209,2.573,1.682,.279,.106,trim)
        self.text(.0,3.209,2.584,1.483,.201,'单 元 入 口',trim,'led')
        self.rail((.0,3.209,2.599),1.633,.264,.018,.022,BRASS)
        self.blister(.0,2.591,.273,1.682,.217,.104,'354344')
        self.text(.0,2.591,.279,1.541,.151,'进出请随手关门','354344')
        for s in (-1.,1.):
            self.blister(s*.731,1.241,.243,.764,.076,.042,trim,'paper')
            self.text(s*.731,1.241,.25,.659,.059,'当心玻璃',trim)
            for h in [1.173,1.571]:
                self.rod((s*.147,h,.198),(s*.147,h,.277),.031,BRASS,'steel',7)
            for h in (.319,1.997,2.384):
                self.blister(s*1.196,h,.262,.113,.174,.047,'8f8574')
                self.plane(s*1.196,h,.267,.008,.139,CHAR,'shade')
            self.blister(s*2.403,1.224,.369,.313,.128,.057,trim)
            self.text(s*2.403,1.224,.373,.282,.072,'门禁',trim)
        self.blister(-1.792,1.521,.348,.311,.223,.067,SLATE)
        self.disc(-1.792,1.529,.351,.079,'172328','steel',15)
        self.disc(-1.792,1.529,.354,.058,'375c62','steel',15)
        self.disc(-1.769,1.554,.358,.016,'ffe3be','lamp',9)
        self.ticket(-1.791,1.339,.355,.279,.072,'呼叫',BLUE_SLIP)
        self.ticket(1.791,1.613,.358,.289,.103,'请刷卡','265d54','led')
        self.plane(1.795,1.458,.351,.231,.054,'b6ccca','steel')
        for j in range(8):
            x=1.686+(j%4)*.067;y=1.375-.062*(j//4)
            self.ticket(x,y,.362,.059,.047,str(j+1),MIST,'carbon_ink')
        # Horizontal letter slots, shallow key cylinders and enamel room numbers.
        self.ticket(-3.136,1.997,.313,.829,.161,'信报箱',trim)
        for j in range(5):
            for k in (-1,1):
                xx=-3.133+k*.197;yy=.96+.199*j
                self.blister(xx,yy+.071,.336,.303,.018,.043,SLATE)
                self.ticket(xx+.059,yy-.039,.329,.149,.069,str((j+1)*100+(1 if k<0 else 2)),BONE,'carbon_ink')
                self.plane(xx-.118,yy-.034,.333,.017,.005,CHAR)
                if (k+j+self.variant)%4==0:
                    self.plane(xx+.028,yy+.021,.337,.184,.069,'f0dcac','paper',.016)
                    self.plane(xx+.033,yy+.024,.339,.116,.008,'946b47','paper',.011)
        self.notices()
        # Conduit and small drain cover sit against the plinth.
        self.curved([(-2.783,1.562,.149),(-2.739,1.464,.146),(-2.746,.201,.184),
                     (-2.729,.139,.249),(-2.504,.108,.274)],.021,GREY)
        self.surface(2.149,.316,.148,.714,.341,'7a7c72','guard')
        self.patio(.0,.079,1.977,2.467,.573,'504d41','tread')
        self.box((.0,2.971,2.192),(5.023,.073,.106),SLATE,'steel')
        for j in [-1,1]:
            self.box((j*1.733,2.917,2.189),(1.269,.028,.083),'ffcc8b','lamp')

    def notices(self):
        items=[
            ('维修通知','明早检修水管','请提前储水'),
            ('失物招领','捡到钥匙一串','请到值班室认领'),
            ('社区公约','楼道保持整洁','杂物请勿堆放'),
            ('温馨提示','夜间请勿喧哗','多谢邻里配合'),
        ]
        for i,(title,row1,row2) in enumerate(items):
            x=3.171+(.201 if i%2 else -.201)
            y=1.749-.452*(i//2)
            base=['e8dbb6','bbd4d1','dadbc7','e8b892'][i]
            self.plane(x,y,.311,.347,.407,base,'paper')
            self.ticket(x,y+.113,.315,.291,.067,title,'a14328'if i%2==0 else '305355')
            self.text(x,y+.024,.318,.298,.053,row1,base,'carbon_ink')
            self.text(x,y-.047,.318,.303,.053,row2,base,'carbon_ink')
            self.plane(x-.053,y-.143,.318,.149,.008,'967548','paper')
            self.disc(x+.098,y-.13,.317,.032,'bb634b','paper',9)
            self.disc(x+.098,y-.13,.319,.027,base,'paper',9)
            self.disc(x,y+.166,.321,.013,RED,'steel',7)
        self.box((3.174,.947,.331),(.939,.037,.071),ALU,'steel')
        self.ticket(3.172,2.012,.329,.74,.083,'社区公告栏','34594c')

    def sill_grilles(self,data):
        w=21.28 if data.tall else 33.79
        n=int(w/3.2)
        for j in range(n):
            x=(j-(n-1)*.5)*(w-.86)/n
            if abs(x)<3.98:continue
            # Extend a handful of protective screens into real projecting cages.
            if (j+self.variant)%3:
                self.box((x,1.029,.343),(2.474,.073,.617),'8c8c80','steel')
                self.box((x,2.816,.337),(2.486,.067,.63),SLATE,'steel')
                for s in [-1.,1.]:
                    self.box((x+s*1.187,1.929,.469),(.057,1.796,.271),ALU,'steel')
                    for y in [1.098,1.671,2.766]:
                        self.box((x+s*1.163,y,.416),(.047,.054,.509),SLATE,'steel')
                for y in [1.083,1.673,2.773]:
                    self.blister(x,y,.641,2.414,.038,.061,'999f99')
                for k in range(10):
                    self.blister(x+(k-4.5)*.227,1.925,.619,.019,1.684,.027,'b7b6a6')
                if (j+self.variant)%2==0:
                    self.leaves((x-.594,1.069,.419),.667,.157,ALGAE)
                    self.leaves((x-.251,1.069,.419),.431,.119,'517243')
            else:
                self.blister(x,2.907,.403,2.562,.091,.373,'7b8885')
                self.blister(x,2.877,.411,2.591,.021,.027,'637076')
                for s in [-1.,1.]:
                    self.beam((x+s*1.011,2.68,.221),(x+s*1.011,2.874,.394),.047,.043,'steel',SLATE,RIGHT)

    def drying_rack(self,width):
        for s in [-1,1]:
            x=s*width*.407
            self.beam((x,.163,-.337),(x,.027,.048),.037,.037,'steel',GREY,RIGHT)
            self.rod((x,.027,.048),(x,.004,-.04),.022,SLATE,'steel',5)
            self.box((x,.096,-.319),(.067,.245,.059),SILVER,'steel')
        self.rod((-.401*width,.121,-.14),(.401*width,.12,-.14),.013,ALU,'steel',5)

    def terraces(self,data):
        if self.variant:
            bays=data.bays
        else:
            pitch=(data.width-.262)/data.columns
            bays=[(side*j*pitch,pitch*1.247,1.016,False,i)for side in [-1.,1.]
                  for i,j in enumerate((2.,) if data.tall else (2.,4.))]
        with self.frame((.0,.0,data.cz+data.depth*.5)):
            for x,width,d,enclosed,i in bays:
                if width<2.42:continue
                s=1 if x>0 else -1
                for j in range(min(data.n,4)):
                    y=data.level+j*data.pitch
                    if enclosed:
                        self.blister(x,y+2.819,d+.12,width-.22,.042,.089,ALU)
                        self.blister(x,y+.326,d+.126,width-.26,.067,.097,SLATE)
                        for t in [-1,1]:
                            self.blister(x+t*width*.232,y+1.597,d+.108,.034,2.449,.089,'83898a')
                        if (j+i+(x>0))%3==0:
                            self.blister(x-s*.211*width,y+1.496,d+.156,.126,.038,.077,GREY)
                        continue
                    front=d+(.326 if self.variant else .242)
                    if not self.variant:
                        for v in [-1,1]:
                            self.blister(x+v*.223*width,y+1.521,d+.084,.036,2.816,.062,ALU)
                    hit=any(abs(q[0]-x)<.974 and y<q[1]<y+data.pitch for (q,_),_ in data.clothes)
                    pots=any(abs(q[0]-x)<1.14 and y<q[1]<y+data.pitch for q,_ in data.planters)
                    if hit or pots:continue
                    t=(j+i+self.variant+(1 if x>0 else 0))%3
                    if t==0:
                        xx=x+s*width*.234
                        self.box((xx,y+.932,front+.037),(.936,.043,.371),SLATE,'steel')
                        self.leaves((xx+.189,y+.961,front+.047),.581,.144,ALGAE)
                        self.leaves((xx-.166,y+.961,front+.047),.419,.134,'678049')
                        for sign in [-1,1]:
                            self.beam((xx+.32*sign,y+.673,front-.064),(xx+.32*sign,y+.927,front+.147),
                                      .033,.036,'steel',SLATE,RIGHT)
                    elif t==1:self.quilt(x,y+(1.169 if self.variant else 1.089),front,width*.375,i+j)

    def quilt(self,x,y,z,w,choice):
        colour=['789a9d','bc7563','5d7482','d9be8c'][choice%4]
        def p(t,v):
            sag=.619*v+.032*sin(9.27*t)*v+.061*(t-.43)**2
            return (x+(t-.5)*w,y-sag,z+.082+.036*sin(t*18.644)+.015*cos(t*7.251+v))
        for i,j in pair(8):
            for a,b in [(.0,.752),(.752,.848),(.848,1.)]:
                self.face([p(i,a),p(j,a),p(j,b),p(i,b)],FWD,'cloth',colour if a!=.752 else BONE)
            self.face([p(i,.0),p(j,.0),(x+(j-.5)*w,y-.011,z-.079),
                       (x+(i-.5)*w,y-.021,z-.078)],UP,'cloth',colour)
        for s in [-1,1]:self.box((x+s*.293*w,y+.023,z+.042),(.029,.037,.109),PUMPKIN,'steel')

    def service_side(self,data):
        with self.frame((.0,.0,-.56-(9.28 if data.tall else 5.63)),pi):
            for t in [-1,1]:
                x=t*2.191
                self.blister(x,.513,.447,.449,.716,.284,ALU)
                self.surface(x,.597,.489,.364,.366,'718080','guard')
                self.ticket(x,.273,.469,.342,.092,'配电',BLUE_SLIP)
                self.curved([(x,.827,.326),(x,.916,.314),(x+t*.087,.977,.314),
                             (x+t*.137,1.133,.309)],.018,CHAR,'shade',5)
            self.ticket(.0,2.703,.293,1.274,.251,'请随手关门','46544e')
