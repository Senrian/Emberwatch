"""Jiangnan self-built family houses and a fully furnished walk-in home.
The courtyard, kitchen and bedroom are all at the same accessible grade."""
from east29_structures import *
from east29_structures_specs import HOME
from east29_structures_prints import print_scene
from east29_structures_furnishings import tea_table,tea_service,couch_pad,blossom_vase,upholstered
from east29_structures_services import family_roof,front_hood,house_services,Residential

class House(Structure):
    def __init__(self,kind,variant=0):
        super().__init__(kind,variant)
        self.compact=kind=='farm'
        self.inside=kind=='home'
        self.width=11.871 if self.compact else 15.513
        self.front=1.684 if self.compact else 1.798
        self.back=-6.146 if self.compact else -9.476
        self.floor=3.326
        self.top=6.822
        self.z0=(self.front+self.back)*.5
        self.depth=self.front-self.back
        self.porcelain='ecece1' if not self.compact else 'dadcd2'
        self.ink='40505b' if self.inside else '4a504d'
        self.terra='aa4a30' if not self.inside else 'a65337'
        self.cladding='tile' if self.kind!='courtyard' else 'plaster'
        if variant==1:
            self.porcelain='e2e1d2'
            self.terra='505659'
            self.ink='454c49'
            self.cladding='plaster'
        if variant==2:
            self.porcelain='e0cfaf'
            self.ink='477078'
            self.cladding='tile'
        self.ground()
        self.upper()
        self.arcade()
        self.yard()
        self.yardlife()
        house_services(self)
        if self.inside:
            self.home()
            self.homelife()
        self.validate()

    def ground(self):
        w=self.width
        d=self.depth
        z=self.z0
        self.lod=FAR
        self.box((0,-.379,.0),(self.w-.313,.843,self.d-.374),'9b9c90','stone',True)
        self.box((0,.019,z),(w+.181,.092,d+.282),'bcb4a1','stone')
        self.box((0,3.394,z),(w+.366,.236,d+.364),'c7bfa8','stone',True)
        self.box((0,3.412,z),(w+.508,.096,d+.517),self.ink,'steel')
        if not self.inside:self.solid((0,1.613,z),(w,3.226,d))
        for a in range(4):
            angle=a*pi*.5
            span=w if a%2==0 else d
            offset=(d if a%2==0 else w)*.5
            self.set_frame((sin(angle)*offset,0,z+cos(angle)*offset),angle)
            self.lod=FAR
            openings=[]
            if a==0:
                openings.append((0,2.667,.046,2.874,'door'))
                for s in (-1,1):openings.append((s*w*.337,w*.157,.931,2.667,'side'))
            elif a%2==0:
                for s in (-1,1):
                    if self.inside and s<0:continue
                    openings.append((s*w*.325,w*.141,1.443,2.633,'rear'))
            else:
                for s in (-1,1):
                    if self.inside and a==1 and s>0:continue
                    openings.append((s*span*.259,1.607,1.128,2.658,'side'))
            self.wall_side=a
            self.cut_wall(span,sorted(openings),a==0)
        self.set_frame()
        self.lod=MID
        self.patio(.0,.073,z,w-.178,d-.141,'baa98a','marble')

    def inside_finish(self,left,right,bottom,top):
        if not self.inside:return
        if self.wall_side==2:left=max(-2.769,left)
        if self.wall_side==0:right=min(2.769,right)
        if right-left<.001 or top-bottom<.001:return
        self.face([(left,bottom,-.118),(left,top,-.118),(right,top,-.118),(right,bottom,-.118)],
                  mul(FWD,-1),'paper','d9cdb9')

    def cut_wall(self,w,openings,street):
        lo=-w*.5
        cap=3.294
        for x,span,bottom,top,which in openings:
            left=x-span*.5
            right=x+span*.5
            self.lod=FAR
            if left>lo+.02:
                self.inside_finish(lo,left,.036,cap)
                self.box(((lo+left)*.5,cap*.5,0),(left-lo,cap,.209),self.porcelain,self.cladding)
                self.blister((lo+left)*.5,.293,.139,left-lo,.529,.117,'847e72','stone')
            if bottom>.14:
                self.inside_finish(left,right,.036,bottom)
                self.box((x,bottom*.5,0),(span,bottom,.209),self.porcelain,self.cladding)
                self.blister(x,.293,.139,span,.529,.117,'847e72','stone')
            self.inside_finish(left,right,top,cap)
            self.box((x,(cap+top)*.5,0),(span,cap-top,.209),self.porcelain,self.cladding)
            if which=='door':
                if not self.inside:
                    self.box((x,1.462,0),(span,2.914,.149),BROWN,'wood')
                    self.lod=MID
                    for s in (-1,1):
                        self.blister(x+s*.606,1.437,.141,1.132,2.611,.077,'734131','wood')
                        self.rail((x+s*.614,1.436,.176),.931,2.377,.069,.068,'633927','wood')
                        self.surface(x+s*.616,1.941,.198,.671,.721,'576965','glass')
                        self.rod((x+s*.174,1.116,.257),(x+s*.174,1.724,.257),.032,GOLD)
                self.lod=MID
                self.rail((x,1.444,.083),span+.122,2.878,.107,.346,self.ink)
                if self.inside:
                    # Fixed hinge sockets. The two actual leaves move.
                    self.rail((0,1.444,-.132),span+.203,2.897,.153,.077,'583822','wood')
                    for side in (-1,1):
                        self.box((side*1.264,1.444,.028),(.066,2.656,.097),BROWN,'wood')
                        for h in (.347,1.461,2.541):
                            self.box((side*1.278,h,-.029),(.068,.162,.034),GOLD,'steel')
            else:
                if not self.inside:
                    self.surface(x,(bottom+top)*.5,.063,span,top-bottom,GLASS,'glass')
                self.lod=MID
                y=(bottom+top)*.5
                height=top-bottom
                if self.inside:self.surface(x,y,.017,span,height,COOL,'clear')
                self.rail((x,y,.061),span+.086,height+.05,.068,.181,self.ink)
                self.block((x,y,.067),(.048,height,.166),'steel',SILVER)
                self.block((x,y+.272*height,.065),(span,.058,.159),'steel',ALU)
                self.blister(x,bottom-.057,.257,span+.219,.127,.267,'89857e','stone')
                self.blister(x,top+.057,.19,span+.221,.113,.212,'b9bdad','stone')
                self.lod=NEAR
                if not self.inside:
                    for s in (-1,1):self.block((x,y+s*height*.312,.247),(span+.151,.039,.049),'steel',ALU)
                    for j in range(12):
                        self.block((x+(j/11.-.5)*span,y,.244),(.017,height,.026),'steel',SILVER)
                else:
                    self.rod((x-span*.5-.073,top+.072,-.169),(x+span*.5+.073,top+.072,-.169),.017,GOLD)
                    for s in (-1,1):self.curtain(x+s*span*.419,bottom-.365,top+.084,s)
            lo=right
        self.lod=FAR
        self.inside_finish(lo,w*.5,.036,cap)
        self.box(((lo+w*.5)*.5,cap*.5,0),(w*.5-lo,cap,.209),self.porcelain,self.cladding)
        self.blister((lo+w*.5)*.5,.293,.139,w*.5-lo,.529,.117,'847e72','stone')
        if not self.inside:return
        if street:
            for s in (-1,1):
                length=w*.5-1.308
                self.solid((s*(1.308+length*.5),1.669,0),(length,3.319,.219))
            self.solid((0,3.072,0),(2.617,.391,.215))
        else:self.solid((0,1.663,0),(w,3.284,.219))

    def curtain(self,x,bottom,top,s):
        def point(t,v):
            pull=sin(v*pi)
            return (x+(t-.5)*(.481-.179*pull)+s*pull*.094,
                    top+(bottom-top)*v+.026*sin(16.*t)*v,-.197-.067*sin(t*23.1+.359*v)-.054*v*v)
        for a,b in pair(11):
            for c,d in pair(4):
                q=[point(a,c),point(b,c),point(b,d),point(a,d)]
                self.face(q,unit(cross(sub(q[1],q[0]),sub(q[3],q[0]))),'cloth',self.rng.choice(['b3a78a','b8ac91']))
        self.box((x+s*.087,(top+bottom)*.5,-.25),(.292,.079,.109),'967147','cloth')

    def hip(self,p,w,d,rise,hip,c,barrels=False):
        x,y,z=p
        old=self.lod
        self.lod=FAR
        self.box((x,y-.115,z),(w,.207,d),'d4cebc','stone')
        for s in (-1,1):
            q=[(x-w*.5,y,z+s*d*.5),(x+w*.5,y,z+s*d*.5),
               (x+w*.5-hip,y+rise,z),(x-w*.5+hip,y+rise,z)]
            self.face(q,unit((0,d*.5,rise*s)),'roof',c,axes=(RIGHT,unit((0,-rise,d*.5*s))))
            # Triangular end slope and two physical half-round hip caps.
            q=[(x+s*w*.5,y,z-d*.5),(x+s*w*.5,y,z+d*.5),(x+s*(w*.5-hip),y+rise,z)]
            self.face(q,unit((rise*s,hip,0)),'roof',tint(c,.917),axes=(FWD,unit((hip*s,-rise,0))))
            for end in (-1,1):
                self.rod((x+w*.5*end,y+.056,z+s*d*.5),(x+(w*.5-hip)*end,y+rise+.041,z),
                         .129,tint(c,.713),'steel',8,True)
            self.lod=MID
            self.box((x,y-.158,z+d*.5*s),(w+.087,.164,.131),self.ink,'steel')
            self.rod((x-w*.5,y-.057,z+d*.5*s),(x+w*.5,y-.057,z+d*.5*s),.077,ALU)
            self.lod=FAR
        self.rod((x-w*.5+hip-.141,y+rise+.091,z),(x+w*.5-hip+.141,y+rise+.091,z),
                 .131,tint(c,.771),'steel',10,True)
        if barrels:
            self.lod=NEAR
            n=int(w/.217)
            for j in range(n):
                xj=x+(j/n-.5)*w+.097
                self.rod((xj,y-.017,z+d*.5+.031),(xj,y+.193,z+d*.5-d*.091),
                         .053,tint(c,.816+.164*self.rng.random()),'roof',6,True)
        self.lod=old

    def upper(self):
        w=self.width
        y0=self.floor+.107
        h=self.top-y0
        self.lod=FAR
        self.box((0,y0+h*.5,self.z0),(w,h,self.depth),self.porcelain,self.cladding)
        for j in range(4):
            side=j%2
            span=self.depth if side else w
            d=(w if side else self.depth)*.5
            angle=j*pi*.5
            self.set_frame((sin(angle)*d,0,self.z0+cos(angle)*d),angle)
            for index in ((-1,1) if side else (-1,0,1)):
                x=index*span*(.247 if side else .323)
                width=1.813 if side else (2.296 if index!=0 else 2.66)
                self.lod=FAR
                self.surface(x,5.011,.041,width,1.962,'466364','glass')
                self.lod=MID
                self.rail((x,5.012,.109),width+.187,2.124,.097,.194,self.ink)
                self.block((x,5.427,.172),(width,.051,.096),'steel',SILVER)
                for s in (-1,1):self.block((x+s*.163*width,5.012,.114),(.056,1.966,.118),'steel',ALU)
                self.blister(x,3.963,.203,width+.251,.116,.287,STONE,'stone')
                if j%2:
                    self.lod=NEAR
                    self.condenser((x-.833,3.797,.139),fan=True)
            self.lod=MID
            for s in (-1,1):
                x=s*(span*.5-.131)
                self.blister(x,4.928,.128,.199,3.274,.194,CREAM,'stone')
            self.rod((span*.5-.346,.316,.207),(span*.5-.346,6.708,.207),.067,'afb5ae')
            for y in (.737,2.751,4.063,6.371):
                self.block((span*.5-.346,y,.137),(.164,.069,.234),'steel',ALU)
        self.set_frame()
        self.lod=FAR
        if self.variant:return family_roof(self)
        rise=2.388 if self.compact else 3.196
        self.hip((0,self.top,self.z0),w+1.216,self.depth+1.284,rise,2.32,self.terra,True)
        # A small stepped stairhouse with a matching roof and attic vents.
        x=-2.81 if self.compact else -3.712
        self.box((x,8.556,self.z0-.471),(3.268,1.942,2.738),self.porcelain,'tile')
        self.hip((x,9.531,self.z0-.471),4.074,3.414,1.446,1.017,self.terra)
        self.lod=MID
        self.blister(x,9.066,self.z0+1.012,1.726,.437,.157,self.ink)
        for j in range(4):self.plane(x,8.899+j*.097,self.z0+1.027,1.586,.039,ALU)
        self.rod((x+1.408,9.07,self.z0-.617),(x+1.408,11.599,self.z0-.617),.023,ALU)
        for j in range(3):
            self.rod((x+1.093,11.164+.149*j,self.z0-.618),(x+1.723,11.164+.149*j,self.z0-.618),.019,ALU)

    def arcade(self):
        z=self.front
        self.lod=FAR
        # A covered entrance with a usable balcony and glazed upstairs door.
        self.box((0,3.316,z+1.014),(5.494,.284,2.188),self.porcelain,'stone')
        self.box((0,6.631,z+1.002),(5.381,.204,2.133),self.porcelain,'stone')
        front_hood(self)
        for s in (-1,1):
            x=2.427*s
            self.box((x,.331,z+1.824),(.538,.568,.538),'857b70','stone')
            self.box((x,3.471,z+1.824),(.371,6.258,.376),CREAM,'tile',True)
            for h in (.676,3.046,4.201,6.404):
                self.box((x,h,z+1.826),(.489,.183,.491),self.ink,'stone')
        self.lod=MID
        self.blister(0,3.324,z+2.171,5.411,.086,.127,'635753')
        self.rod((-2.338,4.439,z+1.928),(2.338,4.439,z+1.928),.046,SILVER)
        self.box((0,3.721,z+1.922),(4.633,.061,.051),ALU,'steel')
        for i in range(24):
            self.block(((i-11.5)*.194,3.997,z+1.924),(.021,.941,.037),'steel',SILVER)
        for s in (-1,1):
            self.rod((2.403*s,4.432,z+.044),(2.403*s,4.432,z+1.833),.049,ALU)
            self.box((2.441*s,3.921,z+.912),(.089,1.041,1.829),COOL,'clear')
            # Threaded paper lanterns and protective porch lamps.
            x=1.862*s
            self.rod((x,3.218,z+1.562),(x,2.868,z+1.562),.019,CHAR)
            self.lathe((x,2.657,z+1.562),[(-.24,.081),(-.166,.191),(-.036,.242),(.121,.216),(.261,.089)],
                       'bulb','e65d2a',13)
            self.pipe((x,2.391,z+1.562),(x,2.451,z+1.562),.117,'steel',GOLD,11)
            self.pipe((x,2.168,z+1.562),(x,2.394,z+1.562),.027,'cloth','aa4525',7)
            self.blister(x,1.612,z+.179,.289,2.284,.064,'992c1d','paper')
            for k in (0,1):self.plane(x,.563+k*2.102,z+.184,.187,.063,GOLD,'paper')
        self.lod=NEAR
        self.blister(0,3.024,z+.241,1.758,.294,.214,'7b281c','wood')
        self.rail((0,3.03,z+.248),1.696,.277,.033,.051,GOLD)
        self.patio(0,.074,z+.651,2.041,.747,'614635','paper')
        for s in (-1,1):
            self.patio(0,.078,z+.651+s*.284,1.906,.029,'ad8758','paper')
        Residential.laundry(self,(.0,5.671,z+1.287),4.146)

    def clothesline(self,a,b):
        line=self.wire(a,b,.13,.012,GREY,11)
        tones=['416773','cc9e74','c8b791','8d4936','828a87']
        for j in range(5):
            first=line(.046+j*.196)
            end=line(.187+j*.196)
            drop=self.rng.uniform(.361,.847)
            def point(t,v):
                return add(mid(first,end,t),(.019*v,-v*drop+.031*sin(t*pi),.038*sin(t*11.3+v)+.062*v*v))
            for k0,k1 in pair(5):
                q=[point(k0,.0),point(k1,.0),point(k1,1.),point(k0,1.)]
                self.face(q,unit(cross(sub(q[3],q[0]),sub(q[1],q[0]))),'cloth',tones[j])
            for p in (first,end):self.box(p,(.026,.092,.061),OAK,'wood')

    def yard(self):
        self.lod=FAR
        half=self.w*.5
        depth=self.d*.5
        z=depth-.977
        x=half-.33
        edge=2.152
        # Glazed screen blocks above masonry and paired gateposts. A flat
        # path keeps the entire route from the road to the house traversable.
        self.box((0,.671,-depth+.322),(self.w-.547,1.259,.287),'c3bbab','plaster',True)
        for s in (-1,1):
            self.box((s*x,.686,-.246),(.282,1.349,self.d-1.312),'b8b1a1','plaster',True)
            self.box((s*x,1.414,-.246),(.336,.117,self.d-1.248),SLATE,'stone')
            span=x-edge
            self.box((s*(x+edge)*.5,.684,z),(span,1.312,.289),'cac3ad','plaster',True)
            self.box((s*(x+edge)*.5,1.393,z),(span,.153,.382),SLATE,'stone')
            self.box((s*edge,1.423,z),(.533,2.811,.574),'938777','stone',True)
            self.box((s*edge,.481,z),(.687,.893,.751),'756e64','stone')
            self.box((s*edge,2.696,z),(.726,.178,.724),SLATE,'stone')
            self.box((s*edge,2.923,z),(.289,.33,.285),WARM,'bulb')
            self.box((s*edge,3.143,z),(.454,.126,.449),self.ink,'steel')
            self.lod=MID
            for j in range(3 if self.compact else 4):
                dx=s*(edge+(j+.54)*span/(3 if self.compact else 4))
                self.blister(dx,.919,z+.167,1.007,.497,.096,'6d7167')
                for k in range(5):
                    self.slot((dx+(k-2)*.182,.921,z+.198),(.078,.437,.098),CREAM,'stone',.351)
            self.blister(s*edge,1.883,z+.313,.361,.906,.128,'6c625a')
            self.blister(s*edge,1.902,z+.38,.204,.663,.118,WARM,'lamp')
            self.lod=FAR
        self.lod=MID
        self.patio(0,.054,z-(z-self.front)*.5,3.921,z-self.front+.47,'b7b4a8','stone')
        for j in range(6 if self.compact else 9):
            zz=z-j*.913
            self.patio(.0,.059,zz,3.731,.017,'817a6c','stone')
        self.garden()
        self.potager()
        self.utilities()
        self.lod=NEAR
        # Narrow drying racks, bushel baskets, enamel washbasin.
        bx=3.848
        bz=z-1.027
        self.lathe((bx,.053,bz),[(.0,.221),(.318,.361),(.367,.386),(.407,.411)],'wood',OAK,13)
        self.pipe((bx,.452,bz),(bx,.464,bz),.361,'shade',PINE,13)
        for j in range(8):
            a=j*pi*.25
            dx=bx+.224*cos(a)
            dz=bz+.212*sin(a)
            self.lathe((dx,.531,dz),[(-.091,.053),(.014,.112),(.094,.058)],'paper',
                       self.rng.choice(['c69337','e49632','d9bd52']),7)
        self.lathe((bx+.784,.061,bz-.187),[(0,.189),(.151,.341),(.183,.352)],'steel','dbddcf',14)
        self.pipe((bx+.784,.228,bz-.187),(bx+.784,.244,bz-.187),.321,'steel',AQUA,14)
        for s in (-1,1):
            self.box((s*(x-.34),.35,z-.579),(.349,.567,.31),GREY,'stone')
            self.rod((s*(x-.34),.269,z-.533),(s*(x-.34),2.046,z-.541),.044,ALU)

    def utilities(self):
        # An aluminium sunroom / tool shelter along the east edge.
        x=5.677 if self.compact else 7.318
        z=4.169 if self.compact else 5.547
        w=2.969 if self.compact else 4.548
        d=2.281 if self.compact else 4.477
        self.lod=FAR
        self.box((x,2.673,z),(w,.144,d),self.ink,'steel')
        self.lod=MID
        for s in (-1,1):
            for j in (-1,1):
                dx=x+s*(w*.5-.161)
                dz=z+j*(d*.5-.143)
                self.box((dx,1.357,dz),(.104,2.662,.137),ALU,'steel',True)
                self.beam((dx,2.113,dz),(dx-s*.338,2.574,dz),.081,.097,'steel',GREY)
            self.box((x,2.541,z+s*(d*.5-.143)),(w-.058,.174,.159),SILVER,'steel')
        for j in range(9):
            self.box((x+(j-4)*w*.113,2.741,z),(.057,.077,d+.022),SILVER,'steel')
        self.box((x,.521,z-d*.18),(w-.657,.853,.857),PINE,'wood',True)
        self.block((x,.987,z-d*.18),(w-.548,.122,.946),'stone','9d988c')
        self.lod=NEAR
        self.box((x+.389,1.078,z-d*.18),(.936,.067,.637),SLATE,'steel')
        self.rod((x+.16,1.061,z-d*.18-.311),(x+.164,1.438,z-d*.18-.311),.031,SILVER)
        self.rod((x+.164,1.438,z-d*.18-.311),(x+.166,1.437,z-d*.18+.064),.031,SILVER)
        self.lathe((x-.517,1.055,z-d*.18),[(0,.198),(.316,.247),(.368,.239)],'steel',AQUA,11)
        if not self.compact:self.clothesline((x-w*.5+.113,2.333,z+d*.416),(x+w*.5-.117,2.386,z+d*.417))

    def garden(self):
        x=-5.347 if self.compact else -6.364
        z=4.681 if self.compact else 6.156
        w=3.089 if self.compact else 5.348
        d=1.998 if self.compact else 3.786
        self.lod=MID
        self.box((x,.186,z),(w,.263,d),'64452e','stone',True)
        for s in (-1,1):
            self.box((x,.241,z+s*d*.481),(w+.192,.344,.122),'ac694c','brick')
            self.box((x+s*w*.497,.24,z),(.141,.359,d+.143),'ac694c','brick')
        self.lod=NEAR
        for j in range(3 if self.compact else 4):
            for k in range(5 if self.compact else 8):
                dx=x+(k+(.473 if j%2 else .526)-(2.5 if self.compact else 4.))*w/(5 if self.compact else 8)
                dz=z+(j-(1 if self.compact else 1.5))*d*.222
                p=(dx,.308,dz)
                color=self.rng.choice(['5e7a38','649139','87984c','536331'])
                for n in range(6):
                    a=n*pi/3.+.53*k
                    q=add(p,(.254*cos(a),self.rng.uniform(.173,.447),.245*sin(a)))
                    ribbon=(.121*sin(a),.0,-.121*cos(a))
                    c=add(mid(p,q),(.0,.127,.0))
                    self.face([p,add(c,ribbon),q,sub(c,ribbon)],unit(cross(sub(q,p),ribbon)),'leaf',color)


    def potager(self):
        x=-5.347 if self.compact else -6.364
        z=4.681 if self.compact else 6.156
        w=3.089 if self.compact else 5.348
        d=1.998 if self.compact else 3.786
        if self.variant==1:
            # Sloping bamboo bean trellis, tied at the apex with two runs
            # of string. It stays entirely on the raised vegetable bed.
            self.lod=MID
            a=z-.293*d
            for j in range(6):
                px=x+w*(j-2.5)*.173
                top=(px,1.947,a+.076)
                self.rod((px-.164,.313,a+.532),top,.031,'958459','wood',6)
                self.rod((px+.167,.34,a-.236),top,.029,'ac985e','wood',6)
                for v in range(6):
                    t=self.rng.uniform(.193,.878)
                    c=mid((px-.164,.313,a+.532),top,t)
                    angle=self.rng.uniform(0,6.283)
                    q=(cos(angle)*.189,.107,sin(angle)*.173)
                    b=(-sin(angle)*.097,.027,cos(angle)*.101)
                    self.face([c,add(c,b),add(c,q),sub(c,b)],UP,'leaf',self.rng.choice(['567437','859046','59752e']))
            self.rod((x-w*.492,1.919,a+.072),(x+w*.488,1.921,a+.073),.043,'b4976b','wood',7)
            self.wire((x-w*.431,1.351,a+.236),(x+w*.431,1.366,a+.237),.128,.011,'a38c61',7)
        elif self.variant==2:
            self.lod=NEAR
            for j in range(7):
                px=x+w*(j-3)*.133
                pz=z-.236*d
                self.rod((px,.31,pz),(px,1.239,pz),.023,OAK,'wood',5)
                for s in (-1,1):
                    p=(px+s*.103,.837+s*.087,pz+.061)
                    self.lathe(p,[(-.079,.042),(0,.111),(.096,.069)],'plaster',
                               'c55930' if (s+j)%3 else '84a044',6)
                    self.rod((px,p[1]+.147,pz),add(p,(0,.072,0)),.014,GREEN,'wood',5)
        else:
            self.lod=MID
            self.box((x,.412,z-d*.413),(w-.113,.096,.13),PINE,'wood')
            for s in (-1,1):
                self.box((x+w*.441*s,.604,z-d*.413),(.106,.551,.117),OAK,'wood')

    def home(self):
        # Three ground-floor rooms and two 2.1 m internal openings.
        self.lod=FAR
        for s in (-1,1):
            x=s*2.764
            for a,b in [(self.back,-4.537),(-2.316,self.front)]:
                self.box((x,1.698,(a+b)*.5),(.163,3.339,b-a),'d8cab1','paper',True)
            self.box((x,2.872,-3.423),(.164,.891,2.264),CREAM,'plaster',True)
            self.lod=MID
            for edge in (-4.512,-2.341):
                self.box((x,1.263,edge),(.244,2.427,.079),PINE,'wood')
            self.box((x,2.451,-3.426),(.231,.086,2.351),PINE,'wood')
            for lo,hi in [(self.back+.153,-4.528),(-2.298,self.front-.144)]:
                self.box((x,.192,(lo+hi)*.5),(.237,.244,hi-lo),BROWN,'wood')
            self.box((x,3.137,self.z0),(.272,.173,self.depth-.146),OAK,'wood')
            self.lod=FAR
        self.lod=MID
        self.box((0,3.268,self.z0),(self.width-.221,.017,self.depth-.219),'ccc5b3','paper')
        self.living()
        self.bedroom()
        self.kitchen()
        # Flush switches and outlets sit at reachable heights in each room.
        self.lod=NEAR
        for x in (-2.361,2.148,3.469,-3.361):
            self.box((x,1.317,self.front-.116),(.127,.173,.023),WHITE,'steel')
            self.box((x,1.313,self.front-.151),(.068,.113,.053),'c1bdaf','steel')

    def shade(self,x,z,bottom,large=True):
        self.rod((x,3.282,z),(x,bottom+.263,z),.013,BROWN)
        self.pipe((x,3.191,z),(x,3.269,z),.138,'steel',GOLD,11)
        r=.394 if large else .274
        # Diffusers are independently switched runtime meshes.
        self.pipe((x,bottom+.289,z),(x,bottom+.381,z),r*.246,'steel',PINE,16)
        self.pipe((x,bottom-.013,z),(x,bottom+.017,z),r*.891,'steel',GOLD,32)
        self.pipe((x,bottom+.274,z),(x,bottom+.299,z),r*.66,'steel',GOLD,32)

    def living(self):
        self.lod=MID
        x,y,z=HOME['table']
        self.solid((x,.451,z),(1.49,.732,1.036))
        for cx,cz in ((x,z-1.088),(x+1.16,z+.193)):
            self.solid((cx,.513,cz),(.491,.862,.462))
        tea_table(self,x,y,z,self.variant)
        self.shade(x,z,2.271)
        self.box((0,.491,-8.973),(3.904,.843,.698),'8a603f','wood',True)
        self.box((0,.913,-8.961),(4.081,.104,.801),OAK,'wood')
        self.blister(0,1.689,-8.977,2.052,1.168,.196,INK)
        self.blister(0,1.683,-8.937,1.947,1.078,.058,'1a262a','shade')
        self.box((0,1.069,-9.038),(.29,.274,.129),CHAR,'steel')
        self.box((0,.981,-9.058),(.636,.059,.211),CHAR,'steel')
        self.lod=NEAR
        for j in range(5):
            x0=(j-2)*.759
            self.blister(x0,.496,-8.581,.722,.636,.074,'734328','wood')
            self.blister(x0,.696,-8.548,.231,.046,.043,GOLD)
        self.blister(.939,1.212,-8.907,.047,.026,.012,RED,'red')
        tea_service(self,x,y,z)
        # Woven runner and low shoe storage by the entrance.
        self.patio(.0,.082,-.378,1.968,1.929,['914e35','3f6d69','9c7547'][self.variant],'cloth')
        for d in (-1,1):
            self.patio(.0,.087,-.378+.811*d,1.819,.052,'d1ae79','cloth')
        self.box((-2.331,.517,.654),(.584,.911,1.522),BROWN,'wood',True)
        self.box((-2.331,.999,.646),(.632,.074,1.589),OAK,'wood')
        for j in range(3):
            self.box((-2.028,.391+j*.192,.653),(.073,.059,1.458),OAK,'wood')
        for s in (-1,1):
            self.box((-1.612,.137,.661+s*.151),(.31,.099,.144),'566070','cloth')
            self.box((-1.574,.194,.661+s*.151),(.158,.061,.147),'7a8995','cloth')
        # Upholstered bench against the east side of the hall.
        upholstered(self,(2.076,.374,-6.932),(.989,.616,2.377),.106,['a79576','61867b','a77e6a'][self.variant])
        self.solid((2.076,.547,-6.932),(.993,.932,2.377))
        upholstered(self,(2.462,.898,-6.927),(.243,.781,2.448),.087,['857151','517169','966b55'][self.variant])
        for d in (-1,1):
            upholstered(self,(2.053,.753,-6.926+1.113*d),(.913,.453,.176),.079,['846f55','587c76','996c58'][self.variant])
            upholstered(self,(1.919,.714,-6.93+.523*d),(.833,.16,.964),.074,['b8aa8a','80a59a','c99873'][self.variant])

    def bedroom(self):
        self.lod=MID
        x,y,z=HOME['bed']
        self.box((x,.281,z),(2.173,.401,2.481),'745038','wood',True)
        self.softbox((x,.523,z),(2.133,.203,2.476),.071,'ebe1c8','cloth')
        self.box((x,.683,z-1.197),(2.276,1.132,.147),'815538','wood',True)
        self.blister(x,.889,z-1.096,1.841,.443,.079,'9b7553','wood')
        self.patio(x,.079,z+1.719,2.724,.741,'86624d','cloth')
        for s in (-1,1):
            bx=x+s*1.447
            self.box((bx,.356,z-.789),(.574,.546,.578),PINE,'wood',True)
            self.box((bx,.644,z-.786),(.621,.073,.624),OAK,'wood')
            self.blister(bx,.482,z-.479,.502,.161,.042,'835c38','wood')
            self.blister(bx,.487,z-.438,.087,.033,.048,GOLD)
        self.pipe((x-1.43,.661,z-.781),(x-1.43,.749,z-.781),.132,'steel',GOLD,11)
        self.rod((x-1.43,.691,z-.781),(x-1.43,.982,z-.781),.029,CHAR)
        self.lathe((x-1.43,.922,z-.781),[(0,.196),(.22,.127),(.244,.114)],'bulb','ffc47e',13)
        self.lod=NEAR
        # The duvet drapes down the side and has stitched baffles. The
        # pillows use a separate convex patch instead of painted shadows.
        def duvet(u,v):
            r=2*u-1.
            dx=max(-1.067,min(1.067,r*1.193))
            dz=-.623+1.947*v
            k=max(0,abs(r)-.887)*1.61
            t=max(0,v-.931)*1.776
            yy=.741+.014*sin(38.*u+.441*sin(v*8.))+.019*sin(31.*v+.61*sin(7.*u))-k-t
            return (x+dx,yy+.042*(1.-r*r),z+dz)
        for u,v in pair(20):
            for a,b in pair(14):
                q=[duvet(u,a),duvet(u,b),duvet(v,b),duvet(v,a)]
                n=unit(cross(sub(q[1],q[0]),sub(q[3],q[0])))
                self.face(q,n,'cloth','597575' if a>.12 else 'd7c396')
        for s in (-1,1):
            def pillow(u,v):
                return (x+.511*s+(u-.5)*.877,.636+sin(pi*u)*sin(pi*v)*.166,z-.842+(v-.5)*.517)
            for u,v in pair(8):
                for a,b in pair(6):
                    q=[pillow(u,a),pillow(u,b),pillow(v,b),pillow(v,a)]
                    self.face(q,unit(cross(sub(q[1],q[0]),sub(q[3],q[0]))),'cloth','e4d7bc')
        self.set_frame((-3.233,0,-.579),pi*.5)
        self.box((0,1.338,.0),(2.914,2.539,.708),'895938','wood',True)
        self.box((0,2.646,.0),(3.027,.117,.836),BROWN,'wood')
        for j in range(4):
            xx=(j-1.5)*.716
            self.box((xx,1.389,-.378),(.693,2.307,.049),'926840','wood')
            self.box((xx+.231,1.337,-.441),(.061,.317,.071),GOLD,'steel')
        self.set_frame()
        self.shade(-4.701,-3.684,2.453,False)

    def kitchen(self):
        self.lod=MID
        x,y,z=HOME['stove']
        self.box((6.727,.513,z),(1.547,.838,3.706),'8a6341','wood',True)
        self.box((6.744,y-.053,z),(1.69,.109,3.752),'dbd3ba','stone')
        self.box((5.334,.537,-8.752),(4.29,.904,1.143),'a67b58','wood',True)
        self.box((5.334,y-.057,-8.765),(4.407,.119,1.267),CREAM,'stone')
        self.softbox((3.639,1.137,-7.433),(1.009,2.059,1.127),.051,'bfc5bd')
        self.solid((3.639,1.137,-7.433),(1.009,2.059,1.127))
        self.softbox((3.639,1.476,-6.859),(.951,1.248,.083),.039,'d3d5cb')
        self.softbox((3.639,.468,-6.857),(.952,.669,.09),.037,'c8cbc5')
        self.blister(3.267,1.416,-6.732,.063,.919,.137,SLATE)
        self.blister(3.267,.479,-6.732,.063,.489,.137,SLATE)
        self.blister(5.709,2.288,-8.797,3.61,1.199,.593,'a77b55','wood')
        self.blister(5.709,1.691,-8.694,3.694,.059,.686,ALU)
        for j in range(5):
            xx=4.337+j*.689
            self.blister(xx,2.319,-8.728,.653,1.084,.119,'bd976b','wood')
            self.blister(xx,1.918,-8.66,.144,.038,.079,GOLD)
            self.blister(xx,.513,-8.153,.636,.68,.116,'956744','wood')
            self.blister(xx,.726,-8.12,.146,.047,.074,ALU)
        self.lod=NEAR
        self.patio(5.078,y+.01,-8.723,1.233,.726,ALU)
        self.patio(5.079,y+.014,-8.724,1.126,.641,SLATE)
        self.patio(5.079,y+.023,-8.721,.977,.519,'757f7e')
        self.rod((5.08,y,-9.141),(5.08,y+.421,-9.141),.034,SILVER)
        self.rod((5.08,y+.419,-9.141),(5.08,y+.426,-8.878),.034,SILVER)
        self.rod((5.08,y+.425,-8.878),(5.08,y+.314,-8.878),.037,ALU)
        for j in range(5):
            dx=5.921+j*.199
            self.lathe((dx,y+.013,-8.977),[(0,.078),(.119,.084),(.211,.046),(.267,.042)],
                       'steel',self.rng.choice([RED,'536a49','846235']),9)
            self.pipe((dx,y+.233,-8.977),(dx,y+.308,-8.977),.047,'steel',GOLD,9)
        # Glazed backsplash, hood and stove with wok and stockpot.
        self.box((7.577,1.677,z),(.078,1.34,3.923),'e7e3ce','tile')
        self.box((7.185,2.307,z),(.813,.316,2.169),ALU,'steel')
        self.box((7.34,2.736,z),(.546,.826,.964),SILVER,'steel')
        self.box((6.741,2.18,z),(.134,.154,2.314),CHAR,'steel')
        self.box((6.821,2.097,z),(.193,.033,1.783),WARM,'bulb')
        self.box((6.497,y+.039,z),(.985,.061,2.176),CHAR,'steel')
        for s in (-1,1):
            dz=z+s*.544
            self.pipe((6.457,y+.068,dz),(6.457,y+.139,dz),.307,'steel',INK,14)
            self.box((6.113,y+.091,dz+.217),(.097,.072,.122),ALU,'steel')
        self.lathe((6.448,y+.153,z-.546),[(0,.113),(.076,.213),(.162,.313),(.202,.34)],'steel',INK,14)
        self.rod((6.312,y+.26,z-.554),(5.936,y+.374,z-.623),.037,PINE,'wood',8,True)
        self.lathe((6.457,y+.147,z+.559),[(0,.222),(.309,.227),(.361,.249),(.411,.041)],'steel',SILVER,14)
        self.pipe((6.457,y+.541,z+.559),(6.457,y+.611,z+.559),.047,'steel',CHAR,9)
        for j in range(4):
            dz=z-1.376+j*.912
            self.box((5.926,.512,dz),(.067,.739,.863),PINE,'wood')
            self.box((5.862,.714,dz),(.073,.049,.244),ALU,'steel')
        self.box((6.572,y+.022,z+1.437),(.629,.046,.447),OAK,'wood')
        self.box((6.21,.553,-.147),(1.544,.95,1.09),'c09e71','wood',True)
        self.box((6.198,1.046,-.136),(1.597,.092,1.137),'d1c3a1','stone')
        self.lathe((6.119,1.1,-.117),[(0,.13),(.131,.166),(.182,.218)],'tile',WHITE,11)
        for j in range(4):
            self.lathe((6.119+.121*cos(j*1.7),1.316,-.117+.117*sin(j*1.7)),[(-.048,.031),(.0,.102),(.065,.077)],'paper',
                       ('c5a837','aa773a','898d41','bf6236')[j],7)
        self.shade(4.928,-4.827,2.418,False)
        # A reminder note fixed to the fridge, with a few coloured magnets.
        self.plane(3.667,1.527,-6.802,.294,.408,'e7d7b3','paper',.023)
        for j in range(4):
            self.plane(3.667,1.614-.058*j,-6.796,.202-j*.017,.013,'715947','paper',.017)
        self.disc(3.666,1.724,-6.776,.041,RED,'steel',9)
        self.disc(3.896,1.809,-6.776,.046,GREEN,'steel',9)
        self.disc(3.449,1.344,-6.776,.033,BLUE,'steel',9)


    def framed(self,x,y,z,w,h,scene=0):
        # Each print is built from layered polygons and can be sampled at
        # close range. The frame, mount and painting all have separate depth.
        self.blister(x,y,z,w,h,.053,BROWN,'wood')
        self.rail((x,y,z+.019),w-.016,h-.016,.031,.048,'986b3c','wood')
        self.plane(x,y,z+.006,w-.088,h-.084,'d8cdb3','paper')
        ww=w*.817
        hh=h*.789
        print_scene(self,(x,y,z+.011),ww,hh,(scene+self.variant*2)%6,.021)

    def mat(self,x,z,w,d,y,c):
        self.patio(x,y,z,w,d,c,'cloth')
        for s in (-1,1):
            for i,k in enumerate((.065,.094)):
                self.patio(x,y+.002,z+s*(d*.5-k),w-.108,.017 if i else .031,CREAM,'paper')
                self.patio(x+s*(w*.5-k),y+.003,z,.016,d-.123,CREAM,'paper')
            for j in range(9):
                self.patio(x+(j-4)*.083*w,y+.005,z+s*d*.298,.056,.058,'c0a57d','paper',.785)

    def homelife(self):
        self.lod=NEAR
        self.set_frame((-7.614,0,-3.839),pi*.5)
        self.framed(.127,1.954,.071,1.57,.967)
        self.set_frame()
        # Two framed river prints, one round wall clock, picture shelf.
        self.set_frame((-2.67,0,-5.811),pi*.5)
        self.framed(.641,1.837,.063,1.391,.876,3)
        self.framed(2.034,2.04,.063,.853,1.248,2 if self.variant!=2 else 0)
        self.blister(1.49,1.19,.249,3.286,.089,.289,PINE,'wood')
        for j in range(5):
            self.blister(1.853+j*.121,1.391,.214,.107,.294+.063*sin(j),.137,
                         ['546566','984833','ad865a','344e51','75854a'][j],'paper')
        self.plant((.428,1.239,.128),.386,.112,'53713e','a57149')
        self.set_frame((2.666,0,-6.877),-pi*.5)
        self.framed(0,1.967,.067,2.371,1.164,1)
        self.set_frame()
        self.disc(-1.791,2.265,-9.263,.368,'754832','wood',23)
        self.disc(-1.791,2.265,-9.25,.321,'f5e5c1','paper',23)
        for j in range(12):
            a=j*pi/6.
            self.slot((-1.791+.273*cos(a),2.265+.273*sin(a),-9.242),(.061,.023,.018),CHAR,'steel',a)
        self.beam((-1.79,2.268,-9.213),(-1.602,2.376,-9.213),.017,.019,'steel',CHAR)
        self.beam((-1.79,2.264,-9.21),(-1.889,2.391,-9.21),.027,.018,'steel',CHAR)
        self.plant((-1.481,.967,-8.944),.73,.19,'538242','9f6843','ddac5a')
        self.plant((1.519,.967,-8.938),.513,.134,'629247','d9dbbc')
        blossom_vase(self)
        couch_pad(self,(2.124,1.008,-7.578),(.309,.509,.533),'728877',.203,.614,.123,1.)
        couch_pad(self,(2.091,1.022,-6.262),(.314,.514,.566),'bc7858',.256,.58,.117,-1.)
        self.mat(.0,-.446,1.971,1.884,.096,'885345')
        self.mat(-4.798,-4.915,2.828,.916,.097,'9b7158')
        # Bedside reading and a low chair away from the walking route.
        for j,c in enumerate(['58605a','d8c29a','9a5c42']):
            self.softbox((-3.344,.697+.042*j,-7.432),(.31,.041,.221),.015,c,'paper')
        self.plant((-6.914,.081,-1.876),1.281,.349,'4d753d','a46337')
        self.box((-6.873,.311,-1.89),(.558,.445,.471),'895739','wood')
        self.set_frame((2.662,0,-.117),-pi*.5)
        self.framed(.0,1.994,.062,1.583,.869,5)
        self.blister(0,.876,.217,1.892,.078,.247,PINE,'wood')
        self.plant((.537,.92,.113),.439,.101,'57733b','b88051','c76d61')
        self.set_frame()
        # Chopping board, utensils, holder, hanging towels, appliance seal.
        self.box((3.638,.835,-6.814),(.943,.041,.057),CHAR,'steel')
        self.blister(3.807,1.794,-6.794,.391,.298,.047,'dacea9','paper')
        self.plane(3.817,1.887,-6.784,.294,.041,'9b4937','paper')
        for j in range(5):self.plane(3.79,1.681+j*.033,-6.784,.216+.068*sin(j),.011,'6f5e4b','paper')
        self.disc(3.922,1.919,-6.771,.029,RED)
        self.lathe((6.859,1.058,-4.549),[(.0,.14),(.327,.128),(.344,.139)],'tile','779386',9)
        for j in range(6):
            self.rod((6.821,1.33,-4.559),(6.847+.093*sin(j),1.633+.049*cos(j),-4.573+.113*cos(j)),.013,BROWN,'wood',5)
        for j in range(3):
            self.softbox((6.313+j*.192,1.089,-4.814),(.119,.084,.093),.04,['b54023','727d31','d6a839'][j],'paper')
        self.plant((4.106,.969,-8.863),.51,.122,'637943','c38558')
        self.rod((4.492,.762,-8.061),(5.149,.762,-8.061),.014,GOLD)
        for t,u in pair(6):
            def point(k,v):return (4.548+.293*k,.768-.427*v,-8.032+.023*cos(k*14.312+.596*v))
            self.face([point(t,0),point(u,0),point(u,1),point(t,1)],FWD,'cloth','70908c')

    def yardlife(self):
        self.set_frame()
        z=self.front
        self.lod=NEAR
        # Pots at the foot of the porch, rough path and an outdoor meter.
        for s in (-1,1):
            self.plant((s*1.968,.061,z+1.043),.773,.218,'536e37','a76443','d68c64')
            self.plant((s*2.638,.061,z+.618),1.028,.24,'648642','bf8857')
            self.box((s*1.929,.191,z+.749),(.527,.24,.442),self.ink,'stone')
            self.blister(s*2.377,3.628,z+.18,.211,.443,.241,'97714c','wood')
        self.blister(3.221,1.793,z+.23,.429,.624,.167,'697e71')
        self.blister(3.221,1.874,z+.254,.294,.177,.068,'4d5750')
        self.plane(3.229,1.882,z+.263,.234,.063,'b9c8ab','lamp')
        self.rod((3.102,1.458,z+.167),(3.104,.167,z+.169),.021,SLATE)
        self.rod((3.291,2.093,z+.162),(3.299,3.211,z+.165),.017,ALU)
        self.wire((-2.483,3.08,z+.193),(-5.621,2.967,z+.226),.236,.014,CHAR,11)
        self.blister(-3.166,2.051,z+.169,.732,.367,.103,'225168')
        self.rail((-3.166,2.051,z+.183),.731,.366,.024,.03,WHITE)
        # A water cistern and solar collector on one side of the stairhouse.
        self.lod=MID
        x=2.858 if self.compact else 3.481
        h=7.609 if self.variant==2 else (9.11 if self.compact else 9.941)
        base=self.z0
        for s in (-1,1):
            self.rod((x+s*.668,h-.416,base-.033),(x+s*.668,h+.891,base-.082),.044,ALU)
            self.beam((x+s*.697,h+.873,base),(x+s*.697,h-.158,base+1.434),.047,.067,'steel',ALU,RIGHT)
        self.rod((x-.944,h+.912,base),(x+.944,h+.912,base),.221,SILVER,'steel',13,True)
        self.beam((x,h+.872,base),(x,h-.155,base+1.418),.052,1.581,'steel','25414c',RIGHT)
        for j in range(11):
            dx=x+(j-5)*.144
            self.rod((dx,h+.892,base+.024),(dx,h-.106,base+1.447),.044,'486a7d','steel',6)
        self.rod((x+.769,h-.494,base+1.514),(x+.769,h-.167,base+1.432),.039,ALU)
