"""Street-level businesses. Metric floor plans with actual doors, counter
clearance and matching visitor, cashier and entry anchors in the game."""
from east29_structures import *
from east29_structures_services import back_of_shop
from east29_structures_furnishings import turning

# inside wall width, rear, front, clear height, flat roof and door half-width
FRONT={
    'mart':(16.14,-6.142,4.243,3.236,5.074,1.532),
    'garage':(15.18,-6.53,4.644,3.799,5.871,2.662),
    'noodle':(11.24,-5.04,3.492,3.178,5.069,1.311),
    'shop':(11.29,-5.53,3.955,3.196,5.197,1.321),
    'arcade':(11.66,-7.679,3.968,3.111,4.423,1.338),
    'clinic':(25.597,-9.337,6.596,3.793,5.213,1.842)
}
COLOURS={
    'mart':('277265','e5983d','ddd9c2'),
    'garage':('3d5772','e6a34d','aaa89b'),
    'noodle':('913928','e1aa65','e2d2ad'),
    'shop':('2e6574','dda04e','d7d5c2'),
    'arcade':('335e5a','e4ba79','eee2bd'),
    'clinic':('387774','aacac2','e0e2d7')
}

class Store(Structure):
    def __init__(self,kind,variant=0):
        super().__init__(kind,variant)
        self.width,self.back,self.front,self.ceil,self.up,self.door=FRONT[kind]
        self.paint,self.trim,self.porcelain=COLOURS[kind]
        if variant==1:self.paint,self.trim,self.porcelain='814334','c1a476','ece0c9'
        if variant==2:self.paint,self.trim,self.porcelain='396776','d4ab6a','d3dbc9'
        self.room_z=(self.back+self.front)*.5
        self.depth=self.front-self.back
        self.frame_colour=ALU if kind in ('clinic','garage','mart') else ('595448' if kind=='shop' else BROWN)
        self.shell()
        self.shopfront()
        self.checkstand()
        if kind=='garage':self.repair()
        if kind in ('mart','shop'):self.retail()
        if kind in ('noodle','arcade'):self.cafe()
        if kind=='clinic':self.health()
        if kind=='arcade':self.colonnade()
        if kind in ('mart','garage','noodle','clinic'):self.bike()
        self.set_frame()
        self.storefront_detail()
        back_of_shop(self)
        self.validate()

    def shell(self):
        w=self.width
        full=self.depth
        cz=self.room_z
        y=self.ceil
        z=self.front
        # Foundations extend below grade, with just a 55 mm step at the
        # shopfront. No collision shape spans the door or the arcade itself.
        self.lod=FAR
        self.box((0,-.288,cz),(w+.16,.686,full+.198),'a4a296','stone',True)
        self.box((0,y+.164,cz),(w+.204,.314,full+.249),self.porcelain,'plaster',True)
        self.box((0,(self.up+y+.25)*.5,cz),(w+.047,self.up-y-.25,full+.086),self.porcelain,'tile')
        self.box((0,y*.5,self.back),(w,y,.236),self.porcelain,'plaster',True)
        for s in (-1,1):
            self.box((s*(w*.5-.112),y*.5,cz),(.227,y,full),self.porcelain,'plaster',True)
            self.box((s*(w*.5-.042),.353,cz),(.232,.741,full+.174),self.paint,'tile')
        if self.kind not in ('arcade','clinic'):
            self.box((0,self.up+.027,cz),(w+.316,.158,full+.322),CHAR,'steel')
            for s in (-1,1):
                self.box((0,self.up+.241,cz+s*full*.477),(w-.123,.491,.123),self.porcelain,'plaster')
                self.box((s*w*.486,self.up+.241,cz),(.167,.491,full-.047),self.porcelain,'plaster')
        self.lod=MID
        self.patio(0,.061,cz,w-.277,full-.24,'bcb9aa','tile' if self.kind!='garage' else 'stone')
        self.box((0,.017,z+.419),(self.door*2+.173,.082,.896),STONE,'stone')
        for j in range(5):self.patio(0,.063,z+.194+j*.129,self.door*1.981,.039,ALU)
        for s in (-1,1):
            self.block((s*(w*.5-.224),.161,cz),(.068,.201,full-.291),'tile',self.paint)
            self.block((s*(w*.5-.233),y-.237,cz),(.086,.216,full-.291),'steel',self.frame_colour)
            self.block((s*(w*.5-.292),y-.44,cz),(.092,.06,full-.359),'lamp',WARM)
        self.block((0,.176,self.back+.147),(w-.371,.231,.063),'tile',self.paint)
        for side in (-1,1):
            # Ventilation slots and slim water pipes stay inside the lot.
            x=w*.5*side
            self.set_frame((x,0,cz),side*pi*.5)
            for j in range(3):
                cx=(j-1)*full*.286
                self.blister(cx,2.422,.089,full*.209,.809,.117,self.frame_colour)
                self.surface(cx,2.422,.104,full*.191,.693,'48626a','glass')
                self.blister(cx,2.001,.134,full*.219,.099,.198,STONE,'stone')
            self.rod((full*.42,.212,.091),(full*.42,self.up,.091),.049,GREY)
            self.set_frame()
        self.lod=NEAR
        # Comfortable warm pools without adding a shadow-casting light.
        for j in range(3):
            zz=self.back+(.196+.307*j)*full
            self.block((0,y-.048,zz),(w-.407,.106,.086),'steel','adae9b')
            for s in (-1,1):
                self.blister(s*w*.193,y-.119,zz+.128,1.389,.093,.251,SLATE)
                self.block((s*w*.193,y-.173,zz),(1.263,.036,.185),'bulb','ffedc9')
        self.block((0,y-.138,self.back+.222),(w-.411,.169,.164),'steel','6a716b')
        self.block((0,y-.427,self.back+.123),(w-.452,.191,.033),'tile',self.paint)

    def shopfront(self):
        w=self.width
        z=self.front
        y=self.ceil
        a=self.door
        board=self.spec.sign
        tint1=self.paint
        garage=self.kind=='garage'
        arcade=self.kind=='arcade'
        # Weatherproof enamel fascia and an extruded letter rail. Text is
        # applied by the game, so each store can retain its own name.
        self.lod=FAR
        fascia=w-.38 if not arcade else 10.647
        board_h=self.spec.letter_h*1.504
        self.blister(0,board[1],board[2]-.046,fascia,board_h,board[2]-z+.037,tint1)
        self.surface(.0,board[1],board[2]-.041,fascia,board_h,tint1,'fascia')
        for s in (-1,1):
            self.blister(0,board[1]+s*board_h*.474,board[2]-.012,fascia+.043,.068,.103,self.trim)
            # Closed shop window either side of an open entrance.
            left=a
            right=w*.5-.068
            span=right-left
            midx=s*(left+right)*.5
            plinth=.457 if not garage else 1.293
            self.box((midx,plinth*.5,z),(span,plinth,.164),self.paint,'tile')
            self.box((midx,y-.164,z),(span,.371,.232),self.frame_colour,'steel')
            self.solid((midx,y*.5,z),(span,y,.168))
            for q in (left+.07,right-.073):
                self.box((q*s,y*.5,z),(.18,y,.239),self.frame_colour,'steel')
            self.lod=MID
            glass_y=.5*(plinth+y-.313)
            self.surface(midx,glass_y,z+.013,span-.187,y-.321-plinth,'93b0ad','clear')
            for j in range(1,max(2,int(span/1.19))):
                xx=(left+span*j/max(2,int(span/1.19)))*s
                self.blister(xx,glass_y,z+.098,.064,y-.363-plinth,.184,self.frame_colour)
            self.blister(midx,y-.887,z+.066,span,.059,.147,self.frame_colour)
            self.blister(midx,plinth+.039,z+.102,span,.081,.22,self.frame_colour)
            self.plane(midx,1.166,z+.106,span-.152,.096,self.paint)
            self.plane(midx,1.106,z+.107,span-.152,.022,self.trim)
            if not garage:
                for j in range(max(2,int(span/.594))):
                    self.plane((left+.258+.568*j)*s,1.164,z+.114,.131,.038,WHITE)
            self.lod=NEAR
            if garage:
                for j in range(int(span/.2)):
                    self.block(((left+.083+j*.2)*s,glass_y,z+.139),(.025,y-.387-plinth,.031),'steel',ALU)
                self.blister(midx,.689,z+.143,span-.454,.676,.112,'49565e')
                for j in range(6):self.plane(midx,.437+j*.101,z+.152,span-.575,.054,SILVER)
            else:
                # Folded leaves are parked behind the jambs, clear of the
                # player's swept capsule and of the shopkeeper.
                x=(left+.575)*s
                self.rail((x,1.416,z+.153),1.043,2.691,.046,.069,self.frame_colour)
                self.rod((x+s*.392,1.137,z+.221),(x+s*.392,1.646,z+.221),.021,SILVER,'steel',7,True)
                self.blister(x,1.609,z+.192,.284,.424,.036,'e4d6b3','paper')
                self.plane(x,1.718,z+.195,.227,.053,RED)
                for k in range(4):self.plane(x,1.497+.043*k,z+.196,.171+.034*sin(k),.012,SLATE)
            # Glazed door guide rollers and metal outer channel.
            self.block(((left+.047)*s,1.557,z+.123),(.051,2.866,.103),'steel',ALU)
            self.lod=FAR
        self.blister(0,y-.163,z+.168,2*a+.207,.364,.347,'4d5452')
        self.lod=MID
        self.blister(0,y-.174,z+.223,a*1.693,.051,.057,WARM,'bulb')
        if not arcade:
            projection=min(self.d*.5-z-.133,1.814)
            if self.kind in ('noodle','shop'):
                ink='a74228' if self.kind=='noodle' else self.paint
                for s in (-1,1):
                    span=w*.5-a-.351
                    self.awning(((a+span*.5+.132)*s,y+.151,z+.211),span,projection-.219,.461,ink,9)
            else:
                projection=min(projection,1.012)
                canopy_h=board[1]-board_h*.5-.22
                self.box((0,canopy_h,z+projection*.499),(w-.151,.144,projection),'565e5c','steel')
                self.box((0,canopy_h-.083,z+projection-.043),(w-.156,.055,.087),self.trim,'steel')
                for s in (-1,1):
                    self.beam((s*(w*.5-.288),canopy_h-.746,z+.122),(s*(w*.5-.288),canopy_h-.081,z+projection*.831),
                              .078,.099,'steel',GREY,RIGHT)
                self.box((0,canopy_h-.101,z+projection*.617),(a*2.13,.048,.069),WARM,'bulb')
        self.lod=NEAR
        # Real fixing caps, drainage slots and cable covers along the casing.
        n=int(fascia*.711)
        for j in range(-n//2+1,n//2+1):
            px=(j-.5)*1.342
            if abs(px)>fascia*.481:continue
            for s in (-1,1):
                self.disc(px,board[1]+s*board_h*.451,board[2]-.008,.019,'6b573b','steel',7)
                self.disc(px,board[1]+s*board_h*.451,board[2]-.002,.011,SILVER,'steel',6)
            self.plane(px,board[1]-board_h*.412,board[2]-.033,.162,.013,CHAR,'shade')
        for s in (-1,1):
            xx=s*(fascia+self.spec.sign_w)*.25
            self.disc(xx,board[1],board[2]-.027,.323,'eadbb4','steel',24)
            self.disc(xx,board[1],board[2]-.023,.246,tint1,'steel',21)
            if self.kind=='clinic':
                self.plane(xx,board[1],board[2]-.016,.355,.117,'dfebe2','bulb')
                self.plane(xx,board[1],board[2]-.012,.111,.373,'dfebe2','bulb')
            elif self.kind=='garage':
                for angle in (-.741,.741):
                    self.slot((xx,board[1],board[2]-.013),(.384,.072,.018),WHITE,'steel',angle)
            elif self.kind in ('noodle','arcade'):
                self.plane(xx,board[1]-.056,board[2]-.013,.313,.094,WARM,'lamp')
                for j in (-1,0,1):
                    self.slot((xx+.087*j,board[1]+.079,board[2]-.013),(.038,.093,.011),WARM,'lamp',-.316)
            else:
                for j in (-1,0,1):
                    self.plane(xx+.099*j,board[1]-.006,board[2]-.016,.057,.212+.046*j,WARM,'lamp')
            self.rod((s*fascia*.474,y+.177,z+.505),(s*fascia*.474,y+.442,z+.2),.028,CHAR)


    def checkstand(self):
        x,height,z=self.spec.counter
        width=2.412 if self.kind not in ('clinic','garage') else 3.436
        self.lod=MID
        self.box((x,.508,z),(width,.923,.808),self.paint,'tile',True)
        self.box((x,height-.061,z),(width+.107,.122,.938),CREAM,'stone')
        self.blister(x,.503,z+.438,width-.178,.688,.051,self.porcelain,'tile')
        self.plane(x,.427,z+.446,width-.383,.046,self.trim)
        self.plane(x,.558,z+.446,width-.362,.117,self.paint)
        self.lod=NEAR
        # Receipt printer, point-of-sale screen and suspended cable slack.
        self.box((x+.457,height+.028,z-.116),(.332,.052,.217),CHAR,'steel')
        self.rod((x+.463,height-.014,z-.12),(x+.468,height+.328,z-.119),.041,SLATE)
        self.box((x+.453,height+.312,z-.113),(.522,.327,.084),CHAR,'steel')
        self.plane(x+.457,height+.316,z-.067,.446,.253,'5b7a84','lamp')
        for j in range(4):
            self.plane(x+.431,height+.248+j*.041,z-.062,.223+.063*cos(j),.016,'bbd7d3','bulb')
        self.wire((x+.371,height+.264,z-.176),(x+.613,height+.025,z-.356),.062,.011,INK,6)
        self.box((x-.426,height+.057,z+.009),(.259,.126,.293),GREY,'steel')
        self.box((x-.426,height+.129,z+.057),(.18,.022,.067),INK,'steel')
        self.plane(x-.43,height+.19,z+.057,.133,.169,WHITE,'paper')
        self.box((x-.687,height+.18,z+.336),(.206,.354,.041),self.trim,'paper')
        self.plane(x-.687,height+.182,z+.361,.167,.287,CREAM,'paper')
        self.plane(x-.687,height+.271,z+.364,.137,.046,'436e71')
        # A stack of forms and the counter trim, open along both ends.
        for j in range(3):
            self.box((x+.158,height+.011+j*.017,z+.259),(.241,.018,.166),
                     ('9b5337','b8aa91','f0e4c2')[j],'paper')
        for d in (-1,1):self.block((x+d*(width*.5-.048),.529,z+.428),(.055,.934,.034),'steel',ALU)

    def shelf(self,p,w=2.257,bottles=False):
        x,y,z=p
        self.lod=MID
        self.box((x,y+1.043,z),(w,2.078,.464),'62675e','steel',True)
        self.blister(x,y+1.121,z+.258,w-.117,1.777,.026,'3f403a','shade')
        for j in range(5):
            base=y+.227+.447*j
            self.box((x,base,z+.283),(w+.029,.059,.186),SILVER,'steel')
            if j==4:continue
            self.lod=NEAR
            qty=8 if w>1.82 else 6
            for k in range(qty):
                cx=x+((k+.5)/qty-.5)*(w-.133)
                h=self.rng.uniform(.194,.371)
                tone=self.rng.choice(['c59644','a75236','cec7a5','538074','be8843','717c43','466687'])
                if bottles and j%2==0:
                    self.lathe((cx,base+.026,z+.293),[(0,.071),(.184,.073),(.225,.039),(.282,.034)],'steel',tone,6)
                    self.plane(cx,base+.166,z+.369,.101,.068,WHITE,'paper')
                else:
                    self.blister(cx,base+.029+h*.5,z+.339,(w-.144)/qty-.023,h,.113,tone,'paper',False)
                    self.plane(cx,base+.059+h*.438,z+.345,(w-.201)/qty-.047,.046,'dcca9e','paper')
                self.plane(cx+.011,base,z+.381,.087,.037,'ebdfbe','paper')
            self.lod=MID
        self.block((x,y+2.166,z+.044),(w+.061,.176,.692),'steel',self.paint)
        self.blister(x,y+2.088,z+.394,w-.196,.034,.068,WARM,'lamp')

    def retail(self):
        grocery=self.kind=='mart'
        self.set_frame((0,.062,self.back+.599),.0)
        for j in range(5 if grocery else 4):
            x=(j-(2 if grocery else 1.5))*2.422
            self.shelf((x,0,.0),2.293,grocery and j==3)
        self.set_frame()
        w=self.width
        self.lod=NEAR
        # Fridges backed up against the side wall, opening inwards.
        self.set_frame((-w*.5+.654,.061,-2.42),pi*.5)
        self.lod=MID
        self.box((0,1.104,.0),(3.943,2.193,.789),WHITE,'steel',True)
        self.blister(0,2.119,.421,3.904,.307,.119,self.paint)
        self.plane(0,2.127,.427,3.427,.061,self.trim,'lamp')
        for j in (-1,0,1):
            x=1.274*j
            self.surface(x,1.087,.417,1.151,1.711,'385055','glass')
            self.rail((x,1.108,.429),1.257,1.784,.068,.127,CHAR)
            self.lod=NEAR
            self.block((x+.537,1.178,.542),(.044,.501,.073),'steel',SILVER)
            for h in range(3):
                self.plane(x,.622+h*.489,.452,1.119,.042,CREAM)
                for d in range(6):
                    self.plane(x-.467+.187*d,.776+h*.489,.45,.139,.226,
                               self.rng.choice([RED,COOL,'a59150','477870','60878b']))
            self.lod=MID
        self.set_frame()
        self.lod=NEAR
        # Produce bins and small boxed goods behind the display window.
        for j in range(3 if grocery else 2):
            x=-2.713-1.489*j
            z=1.614
            self.lod=MID
            self.box((x,.523,z),(1.383,.907,1.093),PINE,'wood',True)
            self.box((x,.971,z),(1.386,.067,1.086),BROWN,'shade')
            self.lod=NEAR
            for d in (-1,1):
                self.box((x,.976,z+d*.529),(1.378,.211,.047),OAK,'wood')
                self.box((x+d*.676,.973,z),(.041,.216,1.049),OAK,'wood')
            for k in range(13):
                cx=x+self.rng.uniform(-.524,.547)
                cz=z+self.rng.uniform(-.392,.374)
                tone=self.rng.choice([['a9b347','7b9f42'],['d68a30','edb949'],['b34c2b','a83e27']][j])
                if grocery:
                    self.lathe((cx,1.083,cz),[(-.084,.056),(.0,.112),(.082,.076)],'paper',tone,6)
                else:self.box((cx,1.139,cz),(.154,.294,.162),tone,'paper')
            self.blister(x,.794,z+.563,.411,.174,.025,'dfc779','paper')
            self.plane(x,.813,z+.578,.266,.03,RED)
        # Keep the clear approach down the centre aisle.
        self.set_frame((w*.5-.619,.063,-2.756),-pi*.5)
        self.shelf((0,0,0),2.377)
        self.set_frame()

    def repair(self):
        # Two-post lift in the west service bay; walk-in lane is still open.
        self.lod=MID
        for x in (-6.046,-2.267):
            self.box((x,1.801,-.937),(.362,3.512,.472),self.paint,'steel',True)
            self.box((x,.204,-.937),(.587,.287,.713),CHAR,'steel')
            self.blister(x,1.074,-.672,.361,.793,.112,'4b5975')
            self.blister(x,.529,-.641,.282,.073,.077,YELLOW)
            self.blister(x,1.318,-.61,.194,.087,.068,'bf8943')
            self.lod=NEAR
            for j in (0,1,2):self.disc(x+(j-1)*.063,1.179,-.601,.022,[AQUA,RED,YELLOW][j])
            for d in (-1,1):
                dx=x+.719*(1 if x< -4 else -1)
                self.beam((x,.458,-.941),(dx,.383,-.948+d*1.327),.139,.219,'steel','c5a044')
                self.pipe((dx,.316,-.948+d*1.327),(dx,.513,-.948+d*1.327),.124,'steel',INK,8)
            self.lod=MID
        self.box((-4.157,3.541,-.947),(4.121,.189,.301),self.paint,'steel')
        for s in (-1,1):
            self.patio(-4.167+s*1.492,.068,-.953,.09,7.927,YELLOW)
            for j in range(5):self.patio(-4.171+s*1.123,.069,2.271+j*.391,.398,.116,YELLOW,angle=pi*.226*s)
        self.box((-.426,.614,self.back+.827),(9.388,1.116,1.294),RED,'steel',True)
        self.blister(-.426,1.139,self.back+1.537,9.509,.126,1.434,ALU)
        for j in range(6):
            x=-4.312+j*1.569
            self.blister(x,2.118,self.back+.247,1.449,1.614,.154,'444846')
            self.lod=NEAR
            for d in range(4):
                self.blister(x,.302+d*.206,self.back+1.515,1.457,.183,.161,'8d382c')
                self.blister(x,.326+d*.206,self.back+1.549,.639,.043,.071,SILVER)
            for d in range(6):
                dx=x+(d-2.5)*.199
                self.rod((dx,2.471,self.back+.279),(dx,2.043-.057*d,self.back+.283),.021,SILVER)
                self.disc(dx,2.516,self.back+.284,.064,ALU)
                self.disc(dx,2.522,self.back+.288,.035,CHAR)
            self.lod=MID
        # Tyre pile and compressed-air tank by the side wall.
        self.solid((6.338,.717,-3.773),(1.183,1.354,1.132))
        for j in range(5):
            p=(6.336,.199+j*.246,-3.773)
            self.lathe(p,[(-.126,.398),(-.097,.471),(.093,.471),(.133,.387)],'steel','292d2c',13)
            self.pipe(add(p,(0,.127,0)),add(p,(0,.138,0)),.268,'shade','171c1c',12)
        self.rod((5.316,.612,-5.197),(6.951,.612,-5.197),.372,RED,'steel',13,True)
        self.solid((6.134,.533,-5.197),(1.627,.981,.873))
        self.lod=NEAR
        self.box((6.387,1.072,-5.187),(.529,.32,.447),CHAR,'steel')
        self.wire((6.576,1.128,-4.957),(6.897,.481,-3.819),.391,.032,INK,13,-.172)
        for d in (-1,1):self.box((6.103+d*.599,.243,-5.212),(.137,.407,.764),CHAR,'steel')


    def cafe(self):
        tropical=self.kind=='arcade'
        z=self.back
        self.lod=MID
        # White splashback, service top, warming cabinet and sink drain.
        self.box((.0,.531,z+.743),(self.width-.623,.93,1.126),SILVER,'steel',True)
        self.box((.0,1.039,z+.743),(self.width-.552,.09,1.164),'bcb6a2','stone')
        self.blister(0,1.623,z+.151,self.width-.429,1.126,.038,WHITE,'tile')
        self.blister(1.591,2.294,z+.938,5.567,.411,.802,ALU)
        self.blister(1.596,2.407,z+.702,5.301,.649,.624,SLATE)
        self.plane(1.586,2.294,z+.951,5.078,.068,WARM,'bulb')
        for j in range(4):
            x=-3.737+2.489*j
            self.blister(x,.543,z+1.351,2.339,.683,.143,'80867e')
            self.blister(x,.747,z+1.38,.611,.059,.054,SILVER)
        self.lod=NEAR
        self.box((-2.771,1.086,z+.69),(1.437,.066,.758),CHAR,'steel')
        self.box((-2.79,1.12,z+.672),(1.351,.021,.674),INK,'shade')
        self.rod((-2.899,1.047,z+.314),(-2.899,1.523,z+.314),.031,SILVER)
        self.rod((-2.899,1.529,z+.314),(-2.899,1.527,z+.716),.031,SILVER)
        self.rod((-2.899,1.529,z+.716),(-2.899,1.424,z+.719),.028,SILVER)
        for d in range(4):
            x=.292+d*.952
            if d%2==0:
                for j in range(3 if d==0 else 2):
                    self.lathe((x,1.092+j*.154,z+.858),[(0,.246),(.018,.269),(.139,.258),(.152,.251)],'wood',OAK,12)
            else:
                self.lathe((x,1.127,z+.887),[(0,.197),(.292,.253),(.327,.26),(.373,.069)],'steel',SILVER,13)
                self.rod((x,1.495,z+.887),(x,1.59,z+.887),.034,CHAR,'steel',7,True)
            self.rod((x,1.776,z+.197),(x,2.021,z+.197),.018,ALU)
            self.disc(x,1.739,z+.212,.119,SLATE)
        # Small paper menus on a brushed aluminium menu rail.
        for j in range(6):
            x=-4.55+.586*j
            self.blister(x,2.357,z+.265,.516,.873,.093,'712e27' if j%3 else 'd0ba88','paper')
            self.plane(x,2.597,z+.274,.313,.056,WARM,'paper')
            for k in range(5):self.plane(x,2.077+k*.087,z+.274,.273+.082*sin(j*k),.021,CREAM,'paper')
        # Preserve the central path to the front counter.
        locations=[(-3.354,1.548),(-3.331,-1.16)]
        if tropical:locations.extend([(-3.338,-3.831),(2.816,-3.519)])
        for i,(x,z) in enumerate(locations):
            self.lod=MID
            self.box((x,.864,z),(1.464,.087,1.048),OAK if not tropical else 'b99a75','wood')
            self.box((x,.433,z),(.273,.779,.278),SLATE,'steel')
            self.box((x,.11,z),(.741,.087,.661),CHAR,'steel')
            self.solid((x,.47,z),(1.467,.873,1.043))
            for s in (-1,1):
                cx=x+s*.996
                self.solid((cx,.406,z),(.568,.676,.547))
                self.softbox((cx,.498,z),(.526,.096,.498),.026,BROWN if not tropical else self.paint,'wood')
                self.softbox((cx+s*.232,.757,z),(.062,.491,.488),.022,PINE,'wood')
                self.lod=NEAR
                for d in (-1,1):
                    for k in (-1,1):
                        self.beam((cx+d*.211,.067,z+k*.213),(cx+d*.19,.471,z+k*.187),.051,.048,'wood',PINE)
                self.lod=MID
            self.lod=NEAR
            turning(self,(x-.182,.913,z),[(0,.051),(.041,.119),(.102,.141),(.117,.142),(.119,.134),(.09,.125)],'porcelain',WHITE,15)
            self.pipe((x-.182,1.015,z),(x-.182,1.022,z),.129,'porcelain','573b2a',14)
            self.pipe((x-.182,1.017,z),(x-.182,1.021,z),.143,'porcelain','486c87',16,cap=False)
            for j in range(7):
                p=(x-.185+.067*cos(j*2.399),1.024,z+.061*sin(j*2.399))
                self.rod(p,add(p,(.011,.001,.016)),.004,'79a039','paper',4)
            for s in (-1,1):self.rod((x+.151,.917,z+.121+s*.016),(x+.387,.917,z-.111+s*.016),.007,BROWN)
            turning(self,(x+.218,.911,z-.308),[(.0,.052),(.138,.051),(.171,.028),(.211,.027)],'steel',RED,10)
            self.pipe((x+.218,1.104,z-.308),(x+.218,1.124,z-.308),.031,'steel',SILVER,10)
            self.box((x,.964,z+.289),(.154,.115,.127),'c0ad8b','wood')
            self.plane(x,1.039,z+.295,.102,.104,WHITE,'paper')
            self.rod((x,self.ceil-.019,z),(x,2.51,z),.014,CHAR)
            self.lantern((x,2.199,z))
        if not tropical:
            for s in (-1,1):self.lantern((s*1.963,2.227,self.front+1.143),True)

    def lantern(self,p,outer=False):
        # Ribbed washi diffuser with two hardwood end rings. In the close
        # mesh, stitched hoops cast a warm shadow on the translucent paper.
        x,y,z=p
        if outer:
            silk='f8622a'
            profile=[(-.293,.121),(-.273,.155),(-.213,.207),(-.133,.236),(-.041,.249),
                     (.041,.249),(.137,.232),(.211,.201),(.26,.154),(.297,.12)]
            rings=profile[1:-1:2]
        else:
            silk='ffc682' if self.kind=='arcade' else 'ffac66'
            profile=[(.0,.129),(.023,.177),(.087,.215),(.157,.217),(.24,.196),(.311,.151),(.347,.093)]
            rings=profile[1:-1:2]
        turning(self,p,profile,'lamp' if outer else 'bulb',silk,19,False,False)
        for h,r in (profile[0],profile[-1]):
            self.pipe((x,y+h-.026,z),(x,y+h+.023,z),r+.012,'wood','684020',17)
            self.pipe((x,y+h-.013,z),(x,y+h+.001,z),r+.014,'steel','d3a264',17,cap=False)
        for h,r in rings:
            self.pipe((x,y+h-.004,z),(x,y+h+.003,z),r+.003,'lamp','b65729' if outer else 'a57747',19,cap=False)
        if not outer:return
        self.rod(add(p,(0,.281,0)),add(p,(0,.818,0)),.014,CHAR)
        # A small hand-knotted fringe hangs below each of the two lamps.
        bottom=y-.332
        turning(self,(x,bottom,z),[(-.124,.045),(-.048,.019),(-.037,.024),(-.021,.029),(.009,.024)],'woven','ac271c',11)
        self.pipe((x,bottom-.049,z),(x,bottom-.039,z),.024,'steel',GOLD,10)
        for j in range(5):
            v=j*2*pi/5.
            self.rod((x+.018*sin(v),bottom-.061,z+.018*cos(v)),
                     (x+.039*sin(v),bottom-.152+.016*sin(v*2.),z+.039*cos(v)),.007,'af331b','woven',4)

    def health(self):
        # Two closed clinical wings flank a sheltered, walk-in dispensary.
        self.lod=FAR
        for s in (-1,1):
            self.box((s*9.511,1.869,self.room_z),(5.94,3.741,self.depth-.457),WHITE,'tile',True)
        w=self.width
        depth=self.depth
        for a in range(4):
            c=cos(a*pi*.5)
            s=sin(a*pi*.5)
            width=w if a%2==0 else depth
            offset=(depth if a%2==0 else w)*.5
            self.set_frame((s*offset,0,self.room_z+c*offset),a*pi*.5)
            self.surface(0,10.011,.051,width-.097,9.59,'e3e3d9','flats',8 if a%2==0 else 5,3)
            for d in (-1,1):
                self.blister(d*width*.441,9.983,.271,.477,9.648,.312,'419289')
            self.lod=MID
            for j in range(3):
                self.blister(0,5.552+j*3.174,.46,width+.23,.218,.521,self.paint)
                self.blister(0,5.761+j*3.174,.301,width+.217,.143,.382,WHITE)
            if a==0:
                self.blister(0,10.36,.488,3.721,9.883,.572,'427879')
                self.surface(0,10.138,.521,3.262,9.087,GLASS,'tower',3,4)
                self.blister(0,13.657,.71,1.956,1.905,.408,'f1ebd7')
                self.plane(0,13.657,.745,1.304,.419,RED,'lamp')
                self.plane(0,13.657,.746,.419,1.302,RED,'lamp')
                for k in (-3,-2,2,3):self.condenser((k*2.824,9.264,.081),fan=False)
            self.lod=FAR
        self.set_frame()
        self.box((0,9.986,self.room_z),(w,9.599,depth),WHITE,'tile')
        self.box((0,14.918,self.room_z),(w+.731,.316,depth+.754),self.paint,'steel')
        self.box((0,16.316,-2.668),(5.827,2.687,5.984),self.porcelain,'plaster')
        self.box((0,17.672,-2.668),(6.155,.239,6.27),SLATE,'steel')
        self.lod=MID
        for s in (-1,1):
            self.set_frame((s*6.528,0,self.room_z),-s*pi*.5)
            for j in (-1,0,1):
                x=j*4.106
                self.blister(x,1.259,.097,1.684,2.539,.124,SLATE)
                self.blister(x,1.198,.151,1.529,2.273,.068,'b8c9b9')
                self.surface(x,1.722,.169,.913,.559,GLASS,'glass')
                self.blister(x+.536,1.038,.227,.188,.096,.073,ALU)
            self.set_frame()
        for j in range(5):self.shelf(((j-2)*2.211,.061,self.back+.752),2.133,False)
        for s in (-1,1):
            self.lod=MID
            # Waiting-room bench seats with curved backs and arms.
            for row in range(2):
                x=4.016*s
                z=1.351+row*2.306
                self.solid((x,.559,z),(2.803,1.081,.672))
                self.box((x,.423,z),(2.734,.121,.533),GREY,'steel')
                for d in (-1,1):
                    self.box((x+d*1.034,.24,z),(.12,.389,.447),SILVER,'steel')
                for seat in range(4):
                    xx=x+(seat-1.5)*.69
                    self.box((xx,.548,z),(.612,.131,.664),self.paint,'steel')
                    self.beam((xx,.597,z+.287),(xx,1.142,z+.402),.093,.608,'steel','548386',RIGHT)
                    self.blister(xx,1.044,z+.454,.544,.099,.099,'8baba5')
        self.lod=NEAR
        # Medical trolley, bottles, examination light, IV hooks.
        self.box((-3.577,.865,-4.028),(1.976,.357,.796),COOL,'cloth',True)
        self.box((-4.212,1.067,-4.025),(.412,.192,.711),WHITE,'cloth')
        self.rod((-4.643,.156,-4.325),(-4.643,2.414,-4.325),.018,ALU)
        self.rod((-4.823,2.41,-4.325),(-4.409,2.41,-4.325),.017,SILVER)
        for s in (-1,1):
            self.box((-3.577+s*.767,.421,-4.025),(.094,.541,.571),SILVER)
            self.rod((-4.611,.919,-4.034+s*.436),(-2.549,.919,-4.034+s*.436),.027,ALU)
            for d in (-1,1):
                self.rod((-3.577+s*.782,.163,-4.025+d*.262),(-3.577+s*.705,.163,-4.025+d*.262),.099,CHAR,'steel',9,True)
        self.box((-3.587,.477,-4.026),(1.769,.792,.686),ALU,'steel')
        self.solid((-3.587,.484,-4.026),(1.861,.87,.729))


    def breezeway_arch(self,x,y,z,r,rise):
        # Curved soffits carry all the way through to the inside of the
        # gallery. The shell stays out of the clear pedestrian path.
        crown=y+rise+.164
        def point(t,d,offset=0.):
            a=pi*t
            return (x+cos(a)*(r+offset),y+sin(a)*(rise+offset),z+d)
        for t,u in pair(14):
            a=point(t,0)
            b=point(u,0)
            self.face([a,b,(b[0],crown,z),(a[0],crown,z)],FWD,'plaster',self.porcelain)
            a=point(t,-.526)
            b=point(u,-.526)
            self.face([a,b,(b[0],crown,a[2]),(a[0],crown,b[2])],mul(FWD,-1),'plaster',CREAM)
            n=unit((-cos(pi*.5*(t+u)),-sin(pi*.5*(t+u)),0))
            self.face([point(t,0),point(t,-.526),point(u,-.526),point(u,0)],n,'plaster','b4aa91')
            self.face([point(t,.034),point(u,.034),point(u,.034,.117),point(t,.034,.117)],FWD,
                      'stone',self.trim if self.variant==1 else 'e9e0c7')
        self.blister(x,y+rise+.037,z+.106,.227,.294,.131,'eee5cd','stone')

    def colonnade(self):
        self.lod=FAR
        p=self.porcelain
        # The upper storeys shelter a continuous sidewalk. Adjacent lots
        # touch only on their common boundary. No side mesh blocks the walk.
        self.box((0,8.733,-.339),(11.764,8.631,14.634),p,'plaster')
        self.box((0,4.523,5.859),(11.821,.289,3.711),p,'stone')
        self.box((0,4.699,7.529),(11.912,.217,.583),self.trim,'stone')
        self.box((0,13.162,-.212),(11.931,.273,15.317),p,'stone')
        self.box((0,13.422,7.14),(11.883,.377,.434),self.paint,'steel')
        self.box((0,.018,5.846),(11.857,.068,3.854),CREAM,'tile')
        for j in range(4):
            x=(j-1.5)*3.649
            self.box((x,1.94,7.279),(.523,3.837,.519),p,'plaster',True)
            self.box((x,.483,7.283),(.748,.873,.795),'9d9686','stone')
            self.box((x,.959,7.277),(.698,.144,.726),self.trim,'stone')
            self.box((x,3.084,7.276),(.763,.201,.78),p,'stone')
            self.box((x,3.27,7.275),(.941,.151,.914),self.trim,'stone')
            self.block((x,2.048,7.576),(.249,1.691,.098),'plaster','d7ccaf')
        for j in range(3):
            x=(j-1)*3.649
            self.breezeway_arch(x,3.271,7.538,1.57,[1.116,.766,.971][self.variant])
        self.lod=MID
        self.blister(0,4.837,7.682,11.83,.146,.761,'f4ecd5','stone')
        self.blister(0,8.818,7.491,11.874,.233,.617,self.trim,'stone')
        self.blister(0,12.739,7.437,11.858,.224,.611,self.trim,'stone')
        self.blister(0,12.967,7.641,11.891,.118,.762,'f0e5c5','stone')
        for j in range(4):
            x=(j-1.5)*3.649
            self.blister(x,8.804,7.202,.387,7.996,.28,p,'plaster')
            self.blister(x,8.839,7.239,.134,7.41,.131,'d4c19d','stone')
            for y in (5.115,8.566,9.081,12.39):
                self.blister(x,y,7.326,.578,.241,.451,'dfd0af','stone')
        for j in range(-1,2):
            x=j*3.649
            for k in (0,1):
                y=6.824+k*3.947
                self.window((x,y,6.978),1.717,2.491,3,self.paint)
                if self.variant==1:
                    self.arch((x,y+1.273,7.153),.916,.124,.147,'stone',self.trim,11)
                    self.face([(x+.821*cos(j*pi/12.),y+1.303+.697*sin(j*pi/12.),7.077)
                               for j in range(13)],FWD,'steel','708989')
                else:
                    self.blister(x,y+1.407,7.249,2.33,.171,.267,'f2e4c3','stone')
                    for d in (-1,1):
                        self.beam((x+.987*d,y+1.486,7.239),(x,y+1.722,7.239),.097,.116,'stone',p)
                for s in (-1,1):
                    dx=x+s*1.202
                    self.blister(dx,y,7.133,.464,2.515,.198,self.paint)
                    for m in range(11):self.plane(dx,y-.989+m*.189,7.144,.349,.091,tint(self.paint,1.411))
                if (k==0 or j==0) and self.variant!=2:
                    self.blister(x,y-1.382,7.775,2.429,.181,.897,'e7d8b9','stone')
                    self.blister(x,y-.571,7.702,2.397,.103,.12,p,'stone')
                    for m in range(10):
                        dx=x+(m-4.5)*.242
                        self.blister(dx,y-1.012,7.717,.084,.792,.141,p,'stone')
                        self.blister(dx,y-1.143,7.746,.141,.149,.171,p,'stone')
                elif k==0:
                    self.awning((x,y+.891,7.069),2.667,.783,.337,self.paint,9)
                if j!=0 and k==0:
                    self.lod=NEAR
                    for d in (-1,1):
                        self.lathe((x+d*.611,y-1.279,7.437),[(0,.161),(.329,.236),(.376,.248)],'stone','935234',9)
                        for n in range(7):
                            angle=n*pi*2./7.
                            a=(x+d*.611,y-.943,7.438)
                            b=add(a,(.276*cos(angle),.543,.199*sin(angle)))
                            side=(.072*sin(angle),.0,-.074*cos(angle))
                            c=mid(a,b,.617)
                            self.face([a,add(c,side),b,sub(c,side)],unit(cross(sub(b,a),side)),'leaf','57804b')
                    self.lod=MID
        for side in (1,2,3):
            theta=side*pi*.5
            d=7.317 if side==2 else 5.882
            self.set_frame((sin(theta)*d,0,-.339+cos(theta)*d),theta)
            self.surface(0,8.816,.018,11.674 if side==2 else 14.44,7.84,p,'flats',4,2)
        self.set_frame()
        # The crest and pilasters differ along the row of shophouses.
        self.lod=FAR
        for s in (-1,1):
            self.box((s*5.492,13.823,7.184),(.591,1.117,.64),p,'stone')
            self.box((s*5.492,14.417,7.181),(.69,.137,.71),self.trim,'stone')
        if self.variant==0:
            for j in range(4):
                self.box((0,13.677+j*.289,7.117),(6.927-j*1.074,.336,.496),p,'plaster')
            self.disc(0,14.227,7.392,.412,self.trim)
            self.disc(0,14.227,7.409,.323,self.paint)
        elif self.variant==1:
            for s in (-1,1):
                self.beam((4.251*s,13.419,7.162),(0,15.101,7.162),.271,.574,'stone',p)
                self.face([(4.171*s,13.461,7.222),(0,15.123,7.222),(0,13.462,7.222)],FWD,'stone',p)
            self.disc(0,14.118,7.254,.433,self.paint)
        else:
            self.blister(0,13.868,7.349,10.21,.657,.476,p,'plaster')
            for j in range(11):
                self.blister((j-5)*.914,13.937,7.404,.241,.773,.599,self.trim,'stone')
        self.lod=NEAR
        for s in (-1,1):
            self.rod((s*3.651,4.419,5.882),(s*3.651,3.179,5.882),.017,CHAR)
            self.lathe((s*3.651,3.142,5.882),[(-.229,.047),(-.109,.167),(.106,.22),(.227,.064)],
                       'bulb',WARM,11)
            self.wire((s*.291,4.349,5.771),(s*5.299,4.231,5.806),.414,.014,CHAR,11)


    def bike(self):
        # Step-through electric moped, parked parallel to the pavement.
        # The wide footboard and leg shield sit between the two axles.
        x=-self.width*.335
        z=self.front+1.274
        self.set_frame((x,.012,z),0.)
        self.solid((0,.594,0),(1.863,1.127,.729))
        self.lod=MID
        colour={'mart':'8d4836','garage':'6a7980','noodle':'a4bbb4','clinic':'678e91'}[self.kind]
        for s in (-1,1):
            dx=s*.614
            def at(t,v):
                phi=2*pi*v
                r=.223+.054*cos(phi)
                return (dx+r*cos(t*2*pi),.28+r*sin(t*2*pi),.066*sin(phi))
            def normal(a,b):
                a*=2.*pi;b*=2.*pi
                return (cos(a)*cos(b),sin(a)*cos(b),sin(b))
            for t,u in pair(21):
                for v,q in pair(6):
                    pts=[at(t,v),at(t,q),at(u,q),at(u,v)]
                    uv=[(t,v),(t,q),(u,q),(u,v)]
                    self.face(pts,[normal(*coord) for coord in uv],'shade','262625',uv=uv)
            self.rod((dx,.279,-.086),(dx,.279,.086),.109 if s<0 else .061,ALU,'steel',11,True)
            self.lod=NEAR
            for k in range(7):
                a=k*pi*2./7.
                self.rod((dx,.279,.0),(dx+.192*cos(a),.279+.192*sin(a),0),.011,SILVER,'steel',5)
            self.lod=MID
            self.beam((dx,.281,.088),(dx*.676,.681,.083),.061,.053,'steel',ALU)
            self.beam((dx,.281,-.088),(dx*.676,.681,-.083),.061,.053,'steel',ALU)
            self.arch((dx,.279,.0),.297,.051,.156,'steel',colour,14,.371,2.771)
        self.softbox((-.427,.564,-.002),(.508,.288,.427),.091,colour)
        self.softbox((-.116,.283,.003),(.722,.163,.391),.041,'4f5452')
        self.blister(-.147,.236,.184,.586,.131,.367,colour)
        self.beam((.22,.29,.0),(.487,.888,.0),.139,.329,'steel',colour)
        self.beam((.493,.641,.0),(.396,1.101,.0),.083,.126,'steel',ALU)
        self.softbox((-.394,.759,0),(.791,.139,.351),.067,'373839','shade')
        self.rod((.374,1.091,-.345),(.374,1.091,.346),.023,SILVER,'steel',7,True)
        self.rod((.422,1.075,0),(.56,1.077,0),.096,CHAR,'steel',9,True)
        self.rod((.543,1.074,0),(.568,1.074,0),.078,CREAM,'steel',9,True)
        self.lod=NEAR
        for s in (-1,1):
            self.rod((.373,1.091,.239*s),(.373,1.091,.371*s),.029,INK,'steel',7,True)
            self.rod((.353,1.081,.209*s),(.4,1.277,.312*s),.012,ALU,'steel',5)
            self.rod((.392,1.281,.327*s),(.433,1.281,.326*s),.071,CHAR,'steel',8,True)
        self.rod((-.739,.672,.022),(-.809,.691,.022),.061,RED,'steel',8,True)
        self.rod((-.327,.339,.033),(-.41,.015,.168),.013,CHAR)
        self.blister(-.238,.33,.221,.219,.043,.019,'d7d6bb')
        if self.kind in ('noodle','clinic'):
            # Bent rain shield over the handlebar. Sewn hem hangs farther
            # on the side facing the street. Side folds clear the axle.
            def fabric(t,v):
                a=(t-.5)*2.
                spread=.348+.092*v
                fold=.023*sin(t*26.47+v*2.379)*v-.016*sin(11.621*t-v*3.524)
                x=.537-.646*v-.058*(1.-a*a)+.027*v*v*sin(3.756*a)
                top=1.174-.466*v-.246*a*a+.037*sin(t*16.+v)*v
                return (x,top+fold,a*spread+.015*sin(8.1*t+v))
            def weave(t,u):
                dt=sub(fabric(t+.001,u),fabric(t-.001,u))
                du=sub(fabric(t,u+.001),fabric(t,u-.001))
                return unit(cross(dt,du))
            colour='7e94ab' if self.kind=='clinic' else '97634d'
            for u,v in pair(7):
                for t,r in pair(14):
                    uv=[(t,u),(r,u),(r,v),(t,v)]
                    pts=[fabric(*coord) for coord in uv]
                    self.face(pts,[weave(*coord) for coord in uv],'cloth',colour,uv=uv)
                    if v==1:self.rod(pts[2],pts[3],.008,CREAM,'woven',5)
                    if t==0:self.rod(pts[0],pts[3],.007,CREAM,'woven',5)
                    if r==1:self.rod(pts[1],pts[2],.007,CREAM,'woven',5)
            # Two narrow reflective tapes follow the sewn side seams.
            for t in (.114,.852):
                for u,v in pair(7):
                    uv=[(t,u),(t+.031,u),(t+.031,v),(t,v)]
                    ns=[weave(*coord) for coord in uv]
                    pts=[add(fabric(*coord),mul(n,-.005 if n[1]<0 else .005)) for coord,n in zip(uv,ns)]
                    self.face(pts,ns,'cloth','e4dec8',uv=uv)
        else:
            # Wire front basket with a folded shopping bag.
            self.box((.674,.721,0),(.303,.041,.336),INK,'steel')
            for s in (-1,1):
                self.rod((.52,.718,.153*s),(.511,.941,.191*s),.009,CHAR)
                self.rod((.842,.718,.153*s),(.883,.941,.193*s),.009,CHAR)
                for j in range(4):self.block((.69,.756+j*.061,.17*s),(.356,.016,.019),'steel',INK)
            self.box((.634,.857,.014),(.204,.234,.188),'c8b78b','paper')
        self.set_frame()


    def display_pot(self,p,h=.61,r=.185,tone=GREEN,clay='a86442',flowers=0):
        # Potted cannas with a curved blade, midrib and drooping leaf tip.
        # Kept on the near mesh, all dimensions follow the original planter.
        shell=[(0,.612),(.014,.713),(.061,.733),(.304,.898),(.312,.966),
               (.356,.992),(.371,.947),(.369,.86),(.324,.83)]
        turning(self,p,[(a*h,b*r) for a,b in shell],'porcelain',clay,18,False,False)
        self.pipe(add(p,(0,.298*h,0)),add(p,(0,.346*h,0)),.856*r,'shade','443327',16)
        self.pipe(add(p,(0,.286*h,0)),add(p,(0,.297*h,0)),.899*r,'porcelain',tint(clay,.613),17,cap=False)
        for j in range(12):
            angle=j*2.399963+.547*h
            axis=(sin(angle),.0,cos(angle))
            side=(cos(angle),.0,-sin(angle))
            life=.5+.5*sin(1.25*j+1.804)
            stalk=.349*h
            length_=.23+.434*life
            reach=.074+.27*(1.-life)
            seed=add(p,mul(axis,.199*r))
            def blade(t,u):
                s=t*pi
                width=max(.0,sin(s))**.83*(.029+.035*life)
                rise=length_*t+.156*sin(s)-.332*width*abs(u)
                lateral=.019*t*sin(angle+t*3.641)+width*u
                bend=reach*t*t+.023*sin(s)
                return add(seed,add(mul(add(mul(side,lateral),mul(axis,bend)),h),(0,stalk+rise*h,0)))
            def normal(t,u):
                v=max(.028,min(.972,t))
                dt=sub(blade(v+.001,u),blade(v-.001,u))
                du=sub(blade(v,u+.001),blade(v,u-.001))
                return unit(cross(dt,du))
            green=tint(tone,.771+.317*life)
            edge=tint(green,.742)
            for a,b in pair(5):
                for sign in (-1.,1.):
                    samples=[(a,0),(b,0),(b,sign),(a,sign)]
                    if a==0.:samples=samples[:3]
                    if b==1.:samples=samples[:2]+samples[-1:]
                    self.face([blade(*q) for q in samples],[normal(*q) for q in samples],
                              'leaf',green if sign==1. else edge,uv=samples)
            if flowers and j%4==1:
                root=blade(.696,.0)
                head=add(root,mul(axis,.083*h))
                self.rod(root,head,.007,GREEN,'steel',5)
                for k in range(6):
                    a=k*1.04719755
                    spread=mul(add(mul(side,cos(a)),mul(UP,sin(a))),.057*h)
                    width=mul(add(mul(side,-sin(a)),mul(UP,cos(a))),.024*h)
                    tip=add(add(head,spread),mul(axis,.021*h))
                    q=mid(head,tip)
                    self.face([head,add(q,width),tip,sub(q,width)],axis,'leaf',flowers,axes=(side,UP))
                self.rod(head,add(head,mul(axis,.029*h)),.009,'e6af47','steel',7)

    def storefront_detail(self):
        z=self.front
        w=self.width
        self.lod=NEAR
        # Different door-side displays for each business. Place only items
        # that sit outside the porch's open part and the cashier approach.
        if self.kind in ('mart','shop','noodle','arcade'):
            self.display_pot((w*.5-.724,.073,z+.474),1.236,.316,'4e7a46','a66239','cf7d52')
            self.display_pot((w*.5-1.331,.064,z+.507),.649,.198,'6a8540','b08051')
            self.blister(w*.35,1.679,z+.137,.931,.986,.067,'ddc192','paper')
            self.plane(w*.35,2.006,z+.142,.887,.197,self.paint,'paper')
            self.disc(w*.35-.168,1.682,z+.147,.167,'c18b43','paper')
            self.disc(w*.35-.143,1.708,z+.151,.077,'af5d28','paper')
            for j in range(5):self.plane(w*.35+.21,1.593+.059*j,z+.152,.232+.073*cos(j),.021,'785c37','paper')
            self.plane(w*.35,1.308,z+.146,.706,.069,self.paint)
        if self.kind=='clinic':
            for s in (-1,1):
                self.display_pot((s*5.943,.074,z-1.214),1.471,.39,'52713c','a8b19e')
                self.display_pot((s*4.271,.068,z+.627),1.036,.279,'567945','b6c8b8')
        if self.kind not in ('arcade','clinic'):
            # Exposed service boxes and roof heat exchangers seen from the air.
            self.lod=MID
            y=min(self.up+.11,self.h-.843)
            for j in (0,1):
                x=w*.273-1.327*j
                self.box((x,y+.395,-1.067),(1.022,.672,.872),'9ba39a','steel')
                self.box((x,y+.742,-1.067),(1.083,.078,.917),SILVER,'steel')
                self.blister(x,y+.418,-.621,.716,.401,.066,SLATE)
                for d in range(4):self.plane(x,y+.273+.089*d,-.612,.704,.038,ALU)
            if self.kind not in ('clinic','garage'):
                self.box((-w*.286,y+.131,self.room_z),(1.713,.254,1.551),CHAR,'steel')
                for j in range(7):
                    self.patio(-w*.286,y+.267,self.room_z+(j-3)*.184,1.481,.122,ALU)
        self.lod=NEAR
        self.patio(0,.067,z-.739,self.door*1.363,.904,'605d56','cloth')
        for j in range(7):self.patio(0,.071,z-.737+(j-3)*.108,self.door*1.271,.028,'494841','paper')
        if self.kind in ('mart','shop'):
            self.gondola()
        elif self.kind in ('noodle','arcade'):
            self.condiments()
        elif self.kind=='garage':
            self.mechanic()

    def gondola(self):
        # Freestanding dry-goods shelving leaves a direct central aisle.
        large=self.kind=='mart'
        w=3.038 if large else 2.294
        for s in ((-1,1) if large else (-1,)):
            x=s*(2.318 if large else 1.956)
            z=-2.063
            self.set_frame((x,0,z),-s*pi*.5)
            self.lod=MID
            self.solid((0,.786,0),(w,1.383,.957))
            self.box((0,.758,0),(w,1.387,.122),ALU,'steel')
            self.box((0,.173,0),(w,.217,.997),self.paint,'tile')
            for j in range(4):
                base=.368+.324*j
                self.box((0,base,0),(w+.107,.042,1.018),CREAM,'steel')
                self.blister(0,base-.016,.531,w+.096,.078,.046,'bf9c56')
                self.lod=NEAR
                count=int(w/.186)
                for k in range(count):
                    cx=((k+.5)/count-.5)*w
                    h=self.rng.uniform(.158,.253) if j!=3 else self.rng.uniform(.204,.319)
                    c=self.rng.choice(['c77142','527866','8d5536','8ea05a','d5c084','a44531','336977','c49252'])
                    self.blister(cx,base+.026+h*.5,.43,w/count-.027,h,.358,c,'paper',False)
                    self.plane(cx,base+.073,.435,.123,.032,'e1ce9b','paper')
                    if k%3==0:self.plane(cx,base,.556,.179,.048,WHITE,'paper')
                self.lod=MID
            self.lod=NEAR
            for a in (-1,1):
                self.box((a*w*.498,.733,.0),(.044,1.271,.962),self.paint,'steel')
            self.set_frame()
        # Merchandising end cap with baskets, produce and a sale card.
        for j in range(2):
            z=self.front-1.014
            x=-1.791-.777*j
            self.box((x,.271,z),(.631,.339,.512),'4e6659','steel')
            for k in range(4):self.blister(x,.171+k*.072,z+.26,.588,.029,.044,'264944')
            for k in range(6):
                self.softbox((x+(k%3-1)*.184,.481,z+(k//3-.5)*.186),(.163,.142,.165),.062,
                             self.rng.choice(['c3893e','94a358','ad6036']),'paper')
        self.lod=NEAR
        self.trolley()

    def trolley(self):
        x=self.width*.381
        z=self.front-1.284
        self.lod=NEAR
        self.solid((x,.519,z),(.611,.921,.927))
        self.box((x,.468,z),(.587,.054,.853),ALU,'steel')
        for s in (-1,1):
            self.rod((x+s*.261,.171,z+.33),(x+s*.261,.941,z+.421),.021,ALU)
            self.rod((x+s*.268,.453,z-.417),(x+s*.294,.826,z-.44),.019,SILVER)
            for d in (-1,1):
                self.rod((x+s*.275,.161,z+d*.329),(x+s*.196,.161,z+d*.329),.082,CHAR,'steel',8,True)
                self.rod((x+s*.227,.192,z+d*.334),(x+s*.246,.436,z+d*.351),.016,ALU)
            for j in range(5):
                self.rod((x+s*.284,.493+j*.079,z-.417),(x+s*.284,.493+j*.079,z+.421),.011,ALU)
                self.rod((x-.268,.493+j*.079,z+s*.417),(x+.268,.493+j*.079,z+s*.417),.011,ALU)
        self.rod((x-.291,.944,z+.408),(x+.293,.944,z+.408),.034,RED,'steel',8,True)

    def condiments(self):
        z=self.back+1.537
        self.lod=NEAR
        # Wicker steamers, a rack of bowls and printed menu boards.
        for j in range(5):
            x=-2.964+.416*j
            for k in range(3):
                self.lathe((x,1.107+k*.052,self.back+1.079),[(.0,.067),(.066,.114),(.109,.142)],'tile','e1e7d5',8)
        self.set_frame((-self.width*.5+.224,0,.0),pi*.5)
        for j in range(4):
            xx=-2.08+j*1.251
            self.blister(xx,1.893,.14,.976,1.426,.138,BROWN,'wood')
            self.plane(xx,1.891,.157,.881,1.317,'e2cb98','paper')
            self.disc(xx,2.139,.165,.331,'bd8953','paper')
            self.disc(xx,2.134,.171,.277,'8d4f2b','paper')
            for m in range(11):
                a=m*pi*2./11.
                self.disc(xx+.187*cos(a),2.136+.188*sin(a),.18,.047,
                          ['7a9d4b','c88343','f5ca76'][m%3],'paper',6)
            for k in range(5):
                self.plane(xx-.019,1.386+.069*k,.174,.411+.119*sin(k),.022,'974926','paper')
        self.set_frame()
        for j in (0,1,2):
            self.rod((-2.213+j*1.728,3.127,2.617),(-2.213+j*1.728,2.884,2.617),.011,CHAR)
            self.blister(-2.213+j*1.728,2.774,2.661,1.221,.294,.092,'884333')
            self.plane(-2.213+j*1.728,2.826,2.672,.621,.067,CREAM)
            self.plane(-2.213+j*1.728,2.699,2.672,.941,.027,ORANGE)
        for j in (-1,0,1):
            xx=3.482+j*.182
            self.lathe((xx,1.106,self.back+.419),[(0,.066),(.188,.072),(.242,.039),(.273,.036)],'steel',
                       ['a34d2e','5e6736','d6a954'][j+1],8)
        self.display_pot((self.width*.34,.068,-2.119),.843,.242,'4d713d','a97a49')
        self.rod((self.width*.328,.153,-2.021),(self.width*.323,1.968,-2.021),.026,ALU)
        self.rod((self.width*.327,1.959,-2.021),(self.width*.218,1.874,-2.021),.026,ALU)

    def mechanic(self):
        self.lod=NEAR
        # Lubricant marks, a wheeled toolbox, hoses and a partly dismantled
        # spare rim. The western hoist remains clear of the centre aisle.
        for j in range(21):
            x=self.rng.uniform(-5.53,-2.913)
            z=self.rng.uniform(-3.937,2.871)
            r=self.rng.uniform(.042,.157)
            pts=[]
            for k in range(8):
                a=k*pi*.25
                scale=self.rng.uniform(.719,1.239)
                pts.append((x+r*scale*cos(a),.075+j*.00021,z+r*scale*1.238*sin(a)))
            self.face(pts,UP,'steel',self.rng.choice(['756d62','655e52','555650']))
        for j in range(6):
            base=.287+j*.243
            x=5.643
            z=3.217
            self.lathe((x,base,z),[(-.11,.369),(-.079,.42),(.083,.422),(.111,.379)],'steel','313330',13)
            self.pipe((x,base+.106,z),(x,base+.117,z),.244,'shade',INK,12)
        self.solid((5.643,.784,3.217),(.816,1.523,.826))
        self.set_frame((-7.321,0,0),pi*.5)
        self.box((.921,.627,.519),(1.637,.953,.741),RED,'steel',True)
        self.box((.924,1.156,.521),(1.689,.108,.832),CHAR,'steel')
        for j in range(4):
            self.blister(.921,.342+j*.193,.947,1.494,.171,.073,'8a3226')
            self.blister(.921,.374+j*.193,.996,.722,.042,.054,ALU)
        self.wire((.296,1.206,.619),(1.921,.376,.336),.26,.027,INK,13,.314)
        for j in (0,1):
            x=.556+.321*j
            self.softbox((x,1.376,.53),(.287,.394,.184),.029,YELLOW)
            self.pipe((x+.051,1.556,.534),(x+.051,1.617,.534),.048,'steel',CHAR,8)
        self.set_frame()
