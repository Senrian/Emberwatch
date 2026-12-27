"""Contemporary residential and civic architecture for the eastern plain."""
from east29_structures import *

class Residential(Structure):
    def __init__(self,kind,variant=0):
        super().__init__(kind,variant)
        self.tall=kind=='highrise'
        if self.tall:
            self.n=23
            self.pitch=3.17
            self.level=4.32
            self.width,self.depth=21.28,18.56
            self.columns=7
            self.inside='d4cdbd'
            self.trim='776451'
            self.band='464f52'
        else:
            self.n=6
            self.pitch=3.06
            self.level=3.51
            self.width,self.depth=33.79,11.26
            self.columns=11
            self.inside='dcd8cb'
            self.trim='876353'
            self.band='515f62'
        self.top=self.n*self.pitch+self.level
        self.cz=-.56
        h=self.top
        self.box((0,(h-.76)*.5,self.cz),(self.width,h+.76,self.depth),self.inside,'plaster',True)
        self.box((0,self.level*.5,self.cz),(self.width+.052,self.level,self.depth+.058),self.trim,'stone')
        self.box((0,self.level+.053,self.cz),(self.width+.341,.29,self.depth+.321),self.band,'steel')
        self.box((0,h+.192,self.cz),(self.width+.388,.394,self.depth+.372),self.band,'stone')
        for side in range(4):
            xlength=side%2==0
            w=self.width if xlength else self.depth
            d=self.depth if xlength else self.width
            a=side*pi*.5
            self.set_frame((sin(a)*d*.5,0,self.cz+cos(a)*d*.5),a)
            self.lod=FAR
            count=self.columns if xlength else (5 if self.tall else 3)
            self.surface(0,(self.top+self.level)*.5,.039,w-.262,h-self.level,self.inside,'flats',count,self.n)
            if side==0:self.street(w)
            if side==2:self.service(w)
            if not xlength:self.end(w,side)
            self.podium(w,side)
        self.set_frame()
        self.roof()
        self.validate()

    def street(self,w):
        pitch=(w-.262)/self.columns
        vertical=(self.level+self.top)*.5
        height=self.top-self.level
        for s in (-1,1):
            self.lod=FAR
            self.blister(s*w*.471,vertical,.321,.488,height+.411,.373,self.trim,'stone')
            bays=(2.,) if self.tall else (2.,4.)
            for j,k in enumerate(bays):
                x=s*k*pitch
                width=pitch*1.247
                self.blister(x,vertical,.989,width,height+.036,1.028,self.band,'stone')
                self.surface(x,vertical,1.016,width-.229,height,'657e82','tower',4.,self.n)
                self.blister(x,self.top+.127,1.235,width+.341,.421,1.352,self.band,'steel')
                self.lod=MID
                for a in (-1,1):
                    self.blister(x+a*(width*.5-.042),vertical,1.091,.147,height,.214,self.inside,'plaster')
                for level in range(self.n):
                    y=self.level+level*self.pitch
                    self.blister(x,y+.04,1.197,width+.202,.218,.341,self.inside,'stone')
                    if level%3==0:self.plane(x,y+.224,1.029,width-.211,.103,self.trim)
                self.lod=NEAR
                for level in range(min(self.n,6)):
                    y=self.level+level*self.pitch
                    if (s+level+j)%3==0:
                        self.laundry((x,y+2.221,1.223),width-.348)
                    elif (level+j)%3==1:
                        self.flowerbox((x+s*.461,y+.373,1.262))
                    for d in (-1,1):
                        self.block((x+d*width*.436,y+.559,1.281),(.046,1.013,.049),'steel',ALU)
                    for dy in (.39,.682,1.056):
                        self.block((x,y+dy,1.275),(width*.879,.036,.043),'steel',SILVER)
                self.lod=FAR
            self.lod=MID
            x=s*pitch
            self.blister(x,vertical,.104,.27,height,.139,'c8c7b6','stone')
            for j in range(min(7,self.n)):
                y=self.level+j*self.pitch
                if (j+s)%2==0:self.condenser((x+s*.382,y+.372,.029),fan=False)
            self.lod=NEAR
            self.downpipe(x-.248*s,self.level,.133,min(height,23.))
        self.lod=FAR
        if self.tall:
            # A paired service core rises beyond the roofline.
            self.blister(0,vertical,.381,1.691,height+.041,.443,self.band,'steel')
            self.surface(0,vertical,.396,.957,height,'48686a','tower',2.,self.n)
            for s in (-1,1):
                self.blister(s*.686,vertical,.485,.231,height,.151,CREAM,'stone')

    def service(self,w):
        middle=.5*(self.top+self.level)
        height=self.top-self.level
        for s in (-1,1):
            x=s*w*(.248 if self.tall else .269)
            self.blister(x,middle,.871,2.311,height+.492,.951,self.trim,'stone')
            self.surface(x,middle,.885,1.412,height,self.band,'flats',1.,self.n)
            self.blister(x,self.top+.234,1.084,2.631,.379,1.115,self.band,'steel')
            self.lod=MID
            self.block((x+s*1.279,middle,.233),(.149,height+.141,.479),'steel',ALU)
            for j in range(1,self.n):
                y=self.level+j*self.pitch
                self.plane(x,y,.894,2.293,.113,CREAM)
            self.lod=NEAR
            for j in range(4):
                dx=x+s*(2.813 if self.tall else 2.259)
                self.condenser((dx,self.level+j*self.pitch+.423,.06))
            self.downpipe(x+s*1.493,self.level,.196,min(height,21.))
            self.lod=FAR

    def end(self,w,side):
        height=self.top-self.level
        middle=.5*(self.top+self.level)
        self.blister(0,middle,.112,w*.342,height+.072,.164,self.inside,'tile')
        self.blister(0,middle,.181,w*.079,height+.148,.136,self.band,'stone')
        for s in (-1,1):
            self.lod=MID
            self.blister(s*(w*.5-.337),middle,.207,.293,height,.281,self.trim,'plaster')
            for j in range(1,self.n,3 if self.tall else 2):
                y=self.level+j*self.pitch
                self.blister(s*.296*w,y,.236,w*.401,.173,.273,self.band,'stone')
            self.lod=NEAR
            self.downpipe(w*.19*s,.347,.198,min(self.top-.374,22.))
            for j in range(3):
                self.window((s*.312*w,self.level+j*self.pitch+1.574,.049),1.873,1.613,2,
                            CHAR,False,(side+j)%2==0)
            self.lod=FAR

    def podium(self,w,side):
        self.lod=MID
        self.blister(0,.336,.116,w,.672,.18,'67665c','stone')
        self.blister(0,self.level-.22,.191,w,.114,.207,CREAM,'stone')
        n=int(w/3.2)
        for j in range(n):
            x=(j-(n-1)*.5)*(w-.86)/n
            if side==0 and abs(x)<3.:continue
            if side==2 and abs(x)<2.4:continue
            self.surface(x,1.878,.114,2.297,1.792,GLASS,'glass')
            self.rail((x,1.883,.144),2.361,1.859,.069,.173,'686965')
            self.lod=NEAR
            for v in range(11):
                self.plane(x+(v-5)*.201,1.881,.257,.027,1.725,SILVER)
            self.block((x,1.752,.253),(2.306,.042,.068),'steel',ALU)
            self.lod=MID
        if side not in (0,2):return
        self.lod=FAR
        depth=2.485 if side==0 else .778
        self.blister(0,3.179,depth,5.841,.367,depth+.118,self.band,'stone')
        self.lod=MID
        self.blister(0,3.144,depth+.055,5.686,.059,.104,GOLD)
        self.blister(0,1.545,.124,4.517,3.057,.161,CHAR,'stone')
        self.surface(0,1.604,.157,3.787,2.634,GLASS,'glass')
        for s in (-1,1):
            x=s*2.43
            self.blister(x,1.576,.317,.418,3.074,.399,CREAM,'stone')
            self.rail((s*.616,1.284,.199),1.246,2.446,.082,.074,ALU)
            self.rod((s*.143,1.053,.263),(s*.143,1.662,.263),.029,GOLD)
            self.blister(s*1.793,1.471,.324,.337,.514,.19,SLATE)
            self.plane(s*1.799,1.616,.339,.194,.048,'8ddcb7','bulb')
            self.blister(s*2.359,2.111,.417,.113,.779,.148,WARM,'bulb')
        if side==0:
            self.box((0,.032,depth*.487),(5.722,.074,depth+.113),'90958c','stone')
            self.lod=NEAR
            for j in range(6):
                self.patio(0,.076,.452+j*.218,3.823,.067,CHAR)
            self.plane(-1.79,1.449,.337,.226,.078,CHAR)
            self.plane(1.795,1.437,.34,.161,.048,SILVER)
            for k in range(8):self.plane(1.69+(k%4)*.067,1.366-(k//4)*.057,.34,.039,.027,ALU)
            self.street_details()
        self.lod=FAR

    def downpipe(self,x,y,z,h):
        self.rod((x,y,z),(x,y+h,z),.051,SILVER)
        for j in range(max(1,int(h/2.48))):
            self.block((x,y+.613+j*2.48,z-.052),(.121,.051,.22),'steel',SLATE)

    def laundry(self,p,width):
        x,y,z=p
        line=self.wire((x-width*.41,y,z),(x+width*.41,y+.026,z),.089,.011,ALU)
        pieces=max(2,min(4,round(width*.871)))
        palette=['99b0b3','d2ae9d','3d656e','e2d9be','844a3f','dbcfaf','48617e']
        for j in range(pieces):
            start=line((j+.09)/pieces)
            end=line((j+.91)/pieces)
            center=mid(start,end)
            hue=self.rng.choice(palette)
            length=self.rng.uniform(.547,.867)
            spread=min(.631,width*.662/pieces)
            kind=self.rng.randrange(3)
            phase=self.rng.uniform(.0,6.283)
            def at(t,u):
                fold=.022*sin(13.*t+phase+u*.574)
                offset=(spread*t+.026*u*u,-length*u-.03*sin(pi*(t+.5)),
                        .028+fold+.064*u*u+.012*sin(t*21.-u*2.71))
                return add(center,offset)
            def cloth(a,b,c,d,tone):
                q=[at(*v) for v in (a,b,c,d)]
                n=unit(cross(sub(q[3],q[0]),sub(q[1],q[0])))
                self.face(q,n,'cloth',tone)
            if kind==0:
                # Cotton shirt. The shoulder seam follows a wire hanger.
                self.rod(center,at(.0,.124),.009,ALU,'steel',5)
                for side in (-1,1):
                    self.rod(at(.0,.124),at(side*.391,.202),.01,ALU,'steel',5)
                    cloth((side*.132,.103),(side*.347,.161),(side*.294,.441),(0,.417),hue)
                    cloth((side*.347,.161),(side*.567,.371),(side*.46,.546),(side*.217,.352),hue)
                cloth((-.131,.121),(.128,.121),(.274,.422),(-.244,.422),hue)
                for a,b in pair(4):
                    cloth(((a-.5)*.583,.421),((b-.5)*.583,.421),((b-.5)*.666,.958),
                          ((a-.5)*.666,.958),hue)
            elif kind==1:
                # Denim folds and a split hem distinguish the two legs.
                hue=self.rng.choice(['2d4157','45536a','5c6170','705744'])
                cloth((-.421,.021),(.421,.021),(.399,.344),(-.393,.344),hue)
                for side in (-1,1):
                    cloth((side*.396,.341),(.0,.317),(side*.069,1.23),(side*.391,1.218),hue)
                    self.block(at(side*.297,.038),(.021,.084,.053),'steel',ORANGE)
            else:
                for a,b in pair(4):
                    cloth((a-.5,.0),(b-.5,.0),(b-.5,.816),(a-.5,.816),hue)
                    cloth((a-.5,.816),(b-.5,.816),(b-.5,.883),(a-.5,.883),tint(hue,.731))
                    cloth((a-.5,.883),(b-.5,.883),(b-.5,.98),(a-.5,.98),hue)
                for side in (-1,1):self.block(at(side*.421,.031),(.02,.09,.041),'steel',ORANGE)

    def street_details(self):
        self.lod=NEAR
        # Proud sidecaps, brass hinge pins, an intercom grille and textured
        # anti-slip strips help the entrance hold up at eye level.
        for s in (-1,1):
            self.rod((s*1.221,.089,.247),(s*1.221,2.167,.247),.029,SILVER,'steel',6)
            self.blister(s*2.479,.218,.371,.429,.373,.151,SLATE,'stone')
            self.blister(s*2.471,2.914,.376,.446,.088,.182,ALU)
        self.blister(-1.77,1.726,.341,.387,.119,.058,SLATE)
        for j in range(4):
            self.plane(-1.782,1.679+j*.027,.353,.275,.012,ALU)
        self.blister(0,2.823,.193,2.728,.137,.113,SLATE)
        self.blister(0,2.767,.232,2.393,.055,.108,WARM,'lamp')
        self.box((0,2.867,1.943),(2.161,.087,.211),SILVER,'steel')
        self.box((0,2.813,1.943),(1.973,.039,.177),WARM,'lamp')
        # Recessed group of horizontal post boxes under the portico.
        x=-3.133
        self.blister(x,1.362,.299,.847,1.093,.257,'606968')
        for j in range(5):
            for k in (-1,1):
                xx=x+k*.197
                yy=.96+.199*j
                self.plane(xx,yy,.311,.37,.178,'adb1a3')
                self.plane(xx,yy+.046,.32,.297,.026,CHAR)
                self.plane(xx+.092,yy-.029,.319,.067,.032,CREAM)
                self.disc(xx-.116,yy-.034,.32,.018,'7e6b46','steel',6)
        # A residents' noticeboard with individual sheets and pins.
        self.blister(3.171,1.541,.288,.939,1.153,.246,'3e645f')
        self.rail((3.171,1.541,.297),.962,1.184,.046,.088,ALU)
        self.blister(3.17,2.129,.493,1.057,.059,.49,'66716f')
        for i in range(4):
            xx=3.171+(.201 if i%2 else -.201)
            yy=1.749-.452*(i//2)
            self.plane(xx,yy,.297,.334,.412,['d7ceae','a6bcbb','c6c6b5','be9179'][i],'paper')
            self.plane(xx,yy+.118,.304,.247,.043,'9b3b27','paper')
            for row in range(4):
                self.plane(xx,yy+.036-row*.047,.304,.264-.02*row,.014,'43433b','paper')
        self.lod=FAR

    def flowerbox(self,p):
        self.block(p,(1.047,.236,.273),'steel','88583c')
        self.block(add(p,(0,.117,0)),(1.082,.042,.283),'steel',CREAM)
        self.block(add(p,(0,.138,0)),(.987,.039,.254),'shade',BROWN)
        for j in range(13):
            a=add(p,(self.rng.uniform(-.431,.443),.149,self.rng.uniform(-.061,.075)))
            u=add(a,(self.rng.uniform(-.151,.148),self.rng.uniform(.119,.379),self.rng.uniform(-.08,.137)))
            c=self.rng.choice(['4a691f','788744','506e34'])
            for d in [(.097,.0,.0),(.0,.0,.096)]:
                q=mid(a,u)
                n=unit(cross(sub(u,a),d))
                self.face([a,add(q,d),u,sub(q,d)],n,'leaf',c)
            if j%4==0:self.block(u,(.078,.047,.059),'paper',self.rng.choice([YELLOW,'da8862','dd7266']))

    def roof(self):
        self.lod=FAR
        h=self.top
        a=4.39 if self.tall else 2.61
        centres=[0.] if self.tall else [-9.2,9.21]
        for x in centres:
            self.box((x,h+a*.5,-1.737),(7.12,a,4.73),self.trim,'plaster')
            self.box((x,h+a+.068,-1.737),(7.48,.207,5.11),self.band,'stone')
            self.lod=MID
            self.blister(x,h+a*.593,.721,3.991,a*.514,.167,SLATE)
            for j in range(6):
                self.plane(x,h+a*.389+j*a*.076,.737,3.847,.073,ALU)
            self.lod=FAR
        for s in (-1,1):
            self.box((s*self.width*.482,h+.782,self.cz),(.251,1.379,self.depth-.15),self.inside,'stone')
            self.box((0,h+.828,self.cz+s*self.depth*.475),(self.width-.391,1.219,.207),self.inside,'stone')
            self.lod=MID
            self.box((0,h+1.449,self.cz+s*self.depth*.475),(self.width-.356,.144,.283),self.band,'steel')
            if self.tall:
                x=s*6.761
                self.box((x,h+1.626,-1.326),(2.807,2.64,4.73),'87877a','steel')
                self.box((x,h+2.946,-1.326),(2.922,.133,4.972),ALU,'steel')
                self.plane(x,h+1.781,1.049,2.636,1.183,SLATE)
                for j in range(6):self.plane(x,h+1.291+.173*j,1.067,2.523,.077,ALU)
            else:
                # Roof-mounted vacuum tube solar heaters, water tank over a
                # bank of dark tubes propped on galvanised angle brackets.
                for j in range(3):
                    x=(2.153+j*5.032)*s
                    self.rod((x-.981,h+1.81,1.716),(x+.981,h+1.81,1.716),.226,SILVER,'steel',10,True)
                    self.beam((x,h+1.749,1.643),(x,h+.583,3.001),.081,1.781,'steel','273f51',RIGHT)
                    for d in (-1,1):
                        self.rod((x+d*.776,h+.36,1.79),(x+d*.776,h+1.77,1.763),.033,ALU)
                    for k in range(8):
                        dx=x+(k-3.5)*.206
                        self.beam((dx,h+1.799,1.681),(dx,h+.631,3.039),.043,.063,'steel','4f6c77',RIGHT)
            self.lod=FAR
        if self.tall:
            self.pipe((2.813,h+4.403,-2.108),(2.813,h+5.737,-2.108),.054,'steel',SLATE,6)
            self.pipe((2.813,h+5.713,-2.108),(2.813,h+6.017,-2.108),.089,'red','ff4831',7)

class Office(Structure):
    def __init__(self,variant=0):
        super().__init__('office',variant)
        # Two unequal curtain-wall volumes above a broad retail podium.
        self.box((0,2.874,-.731),(27.139,7.311,22.604),['837865','778d83','947968','544f46'][variant],'stone',True)
        self.box((0,6.554,-.731),(27.711,.401,23.118),CHAR,'stone')
        self.box((0,5.731,10.983),(19.42,1.514,1.45),[SLATE,'30594e','645242','33404d'][variant],'steel')
        self.box((0,4.802,11.504),(21.361,.328,2.467),GREY,'steel')
        self.box((0,4.444,11.553),(21.379,.104,2.253),COOL,'bulb')
        self.towers()
        for a in range(4):
            ang=a*pi*.5
            w=27.139 if a%2==0 else 22.604
            d=11.302 if a%2==0 else 13.5695
            self.set_frame((sin(ang)*d,0,-.731+cos(ang)*d),ang)
            self.surface(0,2.519,.042,w-.238,4.634,['435a64','346958','4c605c','44566c'][variant],'tower',round(w/2.428),1)
            self.lod=MID
            for j in range(-4,5):
                if a==0 and j==0:continue
                self.blister(w*.101*j,2.478,.387,.43,4.97,.526,'adab9d','stone')
            if a==0:
                self.blister(0,2.274,.261,4.436,4.434,.317,CHAR)
                self.surface(0,2.18,.284,3.912,3.866,'4f666c','glass')
                self.lod=NEAR
                for s in (-1,1):
                    self.rail((s*.681,1.739,.349),1.349,3.163,.083,.098,SILVER)
                    self.rod((s*.195,1.167,.427),(s*.195,2.337,.427),.037,GOLD)
                    self.blister(s*2.014,2.144,.433,.243,.497,.139,SLATE)
                    self.plane(s*2.014,2.177,.447,.141,.043,COOL,'bulb')
                self.box((0,.028,1.126),(7.73,.081,2.173),'8f928e','stone')
            self.lod=FAR
        self.set_frame()
        self.validate()


    def towers(self):
        for i,(x,z,w,d,h,num) in enumerate([(-3.294,-2.041,18.119,18.954,88.43,22),(8.863,1.802,6.814,15.441,68.978,17)]):
            self.lod=FAR
            self.box((x,6.65+h*.5,z),(w,h,d),'39566a','steel',True)
            for a in range(4):
                if a==3 and i==1:continue
                theta=a*pi*.5
                span=w if a%2==0 else d
                offset=(d if a%2==0 else w)*.5
                self.set_frame((x+sin(theta)*offset,0,z+cos(theta)*offset),theta)
                self.lod=FAR
                self.surface(0,6.65+h*.5,.053,span-.104,h,'33566b','tower',round(span/1.661),num)
                self.blister(0,6.607+h,.273,span+.348,.604,.454,'90a29e')
                self.lod=MID
                for j in range(1,num):
                    self.blister(0,6.612+j*h/num,.132,span,.091,.166,ALU)
                for j in range(round(span/1.661)+1):
                    px=(j/round(span/1.661)-.5)*span
                    self.blister(px,6.714+h*.5,.181,.095,h,.207,'bac5b9')
                for j in range(5,num,6):
                    self.blister(0,6.662+j*h/num,.267,span+.198,.377,.342,'657573')
                    self.plane(0,6.753+j*h/num,.293,span,.072,COOL,'lamp')
            self.set_frame()
        self.lod=FAR
        self.box((-3.241,96.107,-2.038),(12.678,2.239,12.341),'657371','steel')
        self.box((-3.241,97.252,-2.038),(12.912,.181,12.581),'adb2a7','steel')
