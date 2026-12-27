"""Community entrances, school grounds and a covered parking approach."""
from east29_structures import *

class Civic(Structure):
    def booth(self,p,w,d,colour):
        x,y,z=p
        self.lod=FAR
        self.box((x,y+1.461,z),(w,2.853,d),colour,'steel',True)
        self.box((x,y+2.863,z),(w+.308,.223,d+.313),ALU,'steel')
        self.lod=MID
        self.box((x,y+.204,z),(w+.087,.438,d+.113),STONE,'stone')
        self.box((x,y+.909,z),(w+.148,.143,d+.146),SILVER,'steel')
        for j in range(4):
            a=j*pi*.5
            depth=(d if j%2==0 else w)*.5
            span=w if j%2==0 else d
            self.set_frame((x+sin(a)*depth,y,z+cos(a)*depth),a)
            self.surface(0,1.734,.026,span-.152,1.446,'42616a','glass')
            self.rail((0,1.733,.039),span-.109,1.492,.077,.104,CHAR)
            for s in (-1,1):
                self.blister(s*span*.25,1.733,.104,.052,1.402,.084,ALU)
            if j==0:
                self.blister(0,2.522,.222,span-.231,.091,.261,SLATE)
                self.blister(0,2.497,.241,span*.711,.063,.041,WARM,'bulb')
            if j==1:
                self.blister(0,1.243,.089,.937,2.391,.121,SLATE)
                self.surface(0,1.69,.111,.774,1.143,'3c565a','glass')
                self.blister(-.314,1.031,.186,.161,.048,.086,ALU)
        self.set_frame()
        self.lod=NEAR
        self.blister(x,y+.693,z+d*.5+.037,w-.119,.107,.051,CREAM)
        self.blister(x+.16,y+1.209,z+d*.5+.079,.643,.366,.074,CREAM,'paper')
        for j in range(5):self.plane(x+.111,y+1.097+j*.049,z+d*.5+.093,.383+.103*sin(j),.014,CHAR)
        self.rod((x-.752,y+2.932,z-.316),(x-.752,y+3.677,z-.316),.019,ALU)

    def bollard(self,x,z,y=.06):
        self.lod=MID
        self.pipe((x,y,z),(x,y+.711,z),.084,'steel',ALU,9)
        for d in (.349,.574):
            self.pipe((x,y+d,z),(x,y+d+.099,z),.087,'steel',YELLOW,9)
        self.pipe((x,y,z),(x,y+.084,z),.149,'steel',GREY,10)
        self.solid((x,y+.352,z),(.196,.706,.198))

    def camera(self,p):
        x,y,z=p
        self.lod=MID
        self.rod((x,y+.452,z-.263),(x,y+.452,z),.043,CHAR)
        self.rod((x,y+.452,z),(x,y+.193,z),.029,ALU)
        self.beam((x,y+.241,z-.127),(x,y+.108,z+.268),.174,.226,'steel',SILVER,RIGHT)
        self.beam((x,y+.362,z-.211),(x,y+.214,z+.357),.073,.278,'steel',WHITE,RIGHT)
        self.pipe((x,y+.134,z+.248),(x,y+.088,z+.319),.089,'steel',INK,9)
        self.blister(x+.097,y+.089,z+.291,.025,.037,.046,RED,'red')
        self.lod=NEAR
        self.wire((x,y+.484,z-.241),(x,y+.219,z-.155),.118,.012,INK,6,.179)
        self.pipe((x,y+.108,z+.299),(x,y+.073,z+.323),.048,'steel','345660',9)

    def reader(self,x,z):
        self.lod=MID
        self.box((x,.596,z),(.297,1.137,.274),SLATE,'steel',True)
        self.blister(x,1.121,z+.253,.434,.597,.211,'394447')
        self.plane(x,1.155,z+.265,.339,.389,'477577','lamp')
        self.plane(x,1.381,z+.265,.198,.023,'a1e2af','bulb')
        self.lod=NEAR
        self.disc(x,1.187,z+.272,.086,CHAR)
        self.disc(x,1.185,z+.274,.041,'64767c')
        for j in range(3):self.plane(x,1.025+.021*j,z+.272,.163,.009,'d2ebd2','lamp')

    def marking(self,x,z,colour=WHITE):
        self.patio(x,.064,z,.131,2.034,colour)
        for s in (-1,1):
            self.patio(x+s*.298,.067,z-.714,.123,.881,colour,angle=.727*s)

class Entrance(Civic):
    def __init__(self):
        super().__init__('estate_gate')
        self.box((0,-.291,0),(19.84,.678,6.865),'918f83','stone',True)
        self.box((0,5.972,0),(19.764,.408,6.017),'61594a','stone')
        self.box((0,6.277,0),(19.938,.184,6.289),'867051','steel')
        self.box((0,6.511,.0),(17.114,.334,4.113),CHAR,'steel')
        self.box((0,5.204,2.461),(13.342,1.213,.621),'4c514a','stone')
        self.box((0,5.173,-2.536),(11.393,1.079,.518),'726b58','stone')
        for s in (-1,1):
            for depth in (-2.048,2.069):
                x=s*8.982
                self.box((x,2.932,depth),(1.182,5.872,1.616),'afa695','stone',True)
                self.box((x,.499,depth),(1.516,.947,1.956),'776f64','stone')
                self.box((x,5.636,depth),(1.491,.584,1.871),'807057','stone')
            self.box((s*6.117,3.074,-1.361),(.481,5.799,.657),SLATE,'steel',True)
        self.lod=MID
        self.blister(0,4.616,2.831,13.393,.081,.746,'b8a171')
        self.blister(0,5.716,2.831,13.393,.066,.733,'b8a171')
        self.blister(0,6.031,3.057,19.689,.067,.137,GOLD)
        self.blister(0,5.871,3.063,19.556,.054,.164,'f7d292','bulb')
        for s in (-1,1):
            self.blister(s*8.98,3.124,2.899,.661,3.896,.107,CHAR)
            self.blister(s*8.98,3.124,2.976,.117,3.571,.057,WARM,'bulb')
            for j in range(6):
                x=s*(6.981+.208*j)
                self.box((x,5.296,2.357),(.09,1.483,.362),'997446','steel')
            for j in range(13):
                z=-2.415+j*.39
                self.box((s*5.116,5.724,z),(7.317,.126,.063),PINE,'wood')
            self.box((s*2.711,5.581,0),(.132,.123,4.827),WARM,'lamp')
        self.booth((-4.571,.043,.011),2.546,3.337,'685f52')
        self.reader(-2.696,1.296)
        self.reader(5.411,1.249)
        for x in (-7.827,-6.734,3.284,7.815):
            self.bollard(x,2.463)
        for x in (3.034,5.241,7.439):
            self.lod=MID
            self.box((x,.553,0),(.282,1.009,1.979),'827b69','steel',True)
            self.blister(x,.98,1.045,.231,.091,.096,'7bebb4','bulb')
            self.box((x,1.083,0),(.294,.089,1.997),CHAR,'steel')
            for s in (-1,1):
                self.box((x+.191*s,.676,0),(.048,.522,.829),'909fa0','clear')
        # Barrier pole is raised and mounted on the reader's left.
        self.box((-2.588,.736,-.317),(.448,1.387,.434),ORANGE,'steel',True)
        self.beam((-2.584,1.117,-.312),(-2.082,4.213,-.312),.118,.143,'steel',WHITE)
        for j in range(5):
            self.slot((-2.528+.096*j,1.478+.599*j,-.307),(.14,.255,.166),RED,'steel',-.161)
        self.marking(.0,.071,CREAM)
        self.camera((1.646,4.209,2.58))
        self.camera((-4.281,4.197,2.583))
        self.lod=NEAR
        for j in range(8):
            x=-4.616+j*1.238
            self.patio(x,.049,-2.971,.961,.273,CHAR)
            for k in range(9):self.patio(x-.417+k*.104,.051,-2.971,.037,.288,ALU)
        self.validate()

class Ramp(Civic):
    """A covered but closed garage entrance. The road grade stays intact."""
    def __init__(self):
        super().__init__('garage_ramp')
        self.box((0,-.346,0),(10.715,.786,12.917),'575953','stone',True)
        self.box((0,1.881,-3.711),(9.608,3.861,4.706),SLATE,'stone',True)
        self.box((0,3.376,5.585),(10.241,1.012,.668),'385974','steel')
        self.box((0,4.022,.0),(10.679,.287,12.122),'4a565e','steel')
        for s in (-1,1):
            x=s*4.625
            self.box((x,.722,.0),(.668,1.435,12.334),STONE,'stone',True)
            for j in range(4):
                self.box((x,2.106,5.373-3.614*j),(.462,3.924,.471),SLATE,'steel',True)
            self.box((x,1.529,.0),(.767,.201,12.382),'6c7473','steel')
        self.lod=MID
        self.box((0,4.172,.0),(10.711,.092,12.068),'668a94','steel')
        for j in range(7):
            self.box((0,4.214,-5.792+j*1.938),(10.77,.113,.118),SILVER,'steel')
        self.blister(0,3.797,5.964,10.22,.071,.118,ALU)
        self.blister(0,2.944,5.962,10.219,.063,.131,COOL,'bulb')
        self.blister(0,1.796,-1.313,8.942,3.499,.094,'363e40')
        for j in range(19):
            self.blister(0,.166+j*.174,-1.255,8.722,.118,.073,tint('626765',.793+.161*sin(j*1.534)))
        self.blister(0,1.644,-1.191,2.168,.798,.111,'2d4148')
        self.disc(0,1.641,-1.127,.338,RED)
        self.plane(0,1.647,-1.107,.474,.129,WHITE,'lamp')
        for s in (-1,1):
            self.blister(s*4.277,3.382,5.962,1.216,.903,.273,'294368')
            self.plane(s*4.277-.132,3.388,5.967,.086,.607,WHITE,'lamp')
            self.arch((s*4.27,3.502,5.994),.171,.081,.059,'lamp',WHITE,9,-pi*.5,pi*.5)
            self.patio(s*3.684,.058,2.349,.112,7.716,YELLOW)
            self.patio(s*.149,.058,2.349,.089,7.713,YELLOW)
            for j in range(7):
                self.patio(s*1.853,.062,-.668+.599*j,2.716,.133,'898b7e')
            self.marking(1.88*s,4.317,'bfbaa4')
            self.box((s*2.832,3.839,1.754),(.186,.089,4.111),WARM,'bulb')
            self.rod((s*2.977,3.816,4.478),(s*2.977,2.584,4.478),.021,SLATE)
        self.rod((-3.63,2.622,4.478),(3.636,2.622,4.478),.088,YELLOW,'steel',9,True)
        for j in range(8):
            x=-3.261+j*.888
            self.rod((x,2.623,4.477),(x+.371,2.623,4.477),.093,CHAR,'steel',9,True)
        self.reader(-3.714,4.759)
        self.camera((2.743,3.199,4.614))
        self.lod=NEAR
        for s in (-1,1):
            for j in range(3):
                self.blister(s*4.611,.45+j*.267,6.176,.688,.137,.117,YELLOW)
            self.wire((s*4.614,3.926,5.351),(s*3.923,3.574,3.226),.441,.021,CHAR,8)
        self.validate()

class School(Civic):
    def __init__(self):
        super().__init__('school')
        self.box((0,-.363,.0),(53.462,.796,33.621),'a7a19a','stone',True)
        self.academic()
        self.sport()
        self.gates()
        self.validate()

    def academic(self):
        # Four classroom levels and glazed stairwell, concrete bands,
        # open-air canopies and covered circulation between both wings.
        self.lod=FAR
        self.box((0,7.739,-9.161),(50.811,15.587,13.129),'dacbb4','plaster',True)
        self.box((0,15.591,-9.161),(51.43,.398,13.751),'816956','stone')
        self.box((0,8.766,-2.276),(6.933,17.539,3.064),'88503b','brick',True)
        self.box((0,17.669,-2.236),(7.462,.356,3.503),'78594b','stone')
        self.box((-20.921,4.021,3.821),(8.823,8.039,12.979),'b37456','brick',True)
        self.box((-20.926,8.112,3.822),(9.372,.363,13.33),'7b5743','stone')
        self.surface(-20.931,4.149,10.331,8.671,7.43,'d9ceb9','flats',3,2)
        self.set_frame((-16.491,0,3.821),pi*.5)
        self.surface(0,4.112,.036,12.764,7.488,'d9ceb9','flats',4,2)
        self.set_frame()
        for s in (-1,1):
            x=14.324*s
            self.surface(x,7.858,-2.551,21.384,15.051,'dcc7aa','flats',6,4)
            self.blister(s*24.527,7.734,-2.18,1.439,15.518,.588,'9f5337','brick')
            for j in range(4):
                self.blister(x,3.99+j*3.746,-1.924,21.583,.368,.797,'d3be99','stone')
            self.lod=MID
            for j in range(7):
                self.blister(x+(j-3)*3.45,7.697,-2.174,.183,15.481,.513,'a17a59','stone')
            self.blister(x,1.029,-2.091,20.133,.141,.617,'d2c4b0','stone')
            self.lod=NEAR
            for j in range(4):
                self.condenser((s*(5.195+4.428*j),4.669,-2.47),fan=False)
            for level in range(2):
                for j in range(6):
                    dx=s*(5.452+j*3.561)
                    self.rail((dx,2.012+level*3.764,-2.431),2.452,2.424,.074,.188,ALU)
                    self.block((dx,2.008+level*3.764,-2.328),(.053,2.338,.083),'steel',GREY)
            self.lod=FAR
        self.set_frame((0,0,-15.729),pi)
        self.surface(0,7.849,.059,50.369,15.073,'d3c6aa','flats',15,4)
        self.set_frame()
        self.surface(0,8.49,-.699,4.623,12.761,'405f6e','tower',4,6)
        self.box((0,3.682,.173),(8.114,.446,2.669),'745748','stone')
        self.lod=MID
        self.blister(0,1.757,-.604,5.813,3.421,.197,SLATE)
        for d in (-1,1):
            self.surface(d*1.398,1.712,-.541,2.671,3.087,GLASS,'glass')
            self.rail((d*1.39,1.734,-.473),2.702,3.166,.087,.154,ALU)
            self.blister(d*1.388,1.734,-.391,.078,3.081,.13,SILVER)
            self.blister(d*2.964,9.081,-.473,.157,16.092,.419,'e2caa0','stone')
        self.box((0,3.469,1.33),(5.953,.057,.161),WARM,'bulb')
        self.disc(0,15.704,-.522,1.248,CREAM,'stone',27)
        self.disc(0,15.704,-.506,1.094,SLATE,'steel',27)
        self.disc(0,15.704,-.496,1.017,'e8dcc2','tile',27)
        for j in range(12):
            a=j*pi/6.
            self.slot((.861*cos(a),15.704+.861*sin(a),-.476),(.119,.046,.039),CHAR,'steel',a)
        self.beam((0,15.704,-.418),(.319,16.354,-.418),.048,.051,'steel',SLATE)
        self.beam((0,15.704,-.414),(-.461,15.996,-.414),.067,.062,'steel',CHAR)
        self.lod=FAR
        self.pipe((0,15.727,-10.437),(0,21.832,-10.437),.078,'steel',SLATE,9)
        for h in range(4):
            self.rod((-1.131+.216*h,19.974+h*.466,-10.437),(1.131-.216*h,19.974+h*.466,-10.437),.028,SILVER)

    def sport(self):
        # A nine-metre half court on the east side of the yard.
        self.lod=MID
        self.patio(13.617,.044,6.612,20.129,13.786,'9c5b46','plaster')
        self.patio(13.617,.048,6.612,18.912,12.637,'4d807a','plaster')
        for s in (-1,1):
            self.patio(13.617,.053,6.612+s*6.248,18.932,.089,WHITE)
            self.patio(13.617+9.376*s,.053,6.612,.093,12.631,WHITE)
            self.patio(20.354,.054,6.612+s*1.769,5.322,.063,WHITE)
        self.patio(17.727,.054,6.612,.093,3.562,WHITE)
        for t,u in pair(19):
            a=pi*.5+pi*(t+u)*.5
            self.patio(21.558+5.646*cos(a),.055,6.612+5.646*sin(a),.947,.069,WHITE,angle=pi*.5-a)
        self.patio(4.168,.053,6.622,.093,12.22,WHITE)
        self.lod=FAR
        self.box((24.815,.387,6.621),(1.681,.684,1.443),'355f58','steel',True)
        self.beam((24.701,.631,6.618),(23.739,3.429,6.618),.228,.181,'steel',AQUA)
        self.beam((23.772,3.396,6.618),(21.821,3.576,6.618),.177,.173,'steel',AQUA)
        self.set_frame((21.815,0,6.614),-pi*.5)
        self.box((0,3.542,.0),(1.805,1.107,.098),ALU,'steel')
        self.lod=MID
        self.rail((0,3.545,.069),1.802,1.121,.061,.063,WHITE)
        self.rail((0,3.384,.063),.77,.596,.035,.059,RED)
        self.lod=NEAR
        for a,b in pair(14):
            def hoop(q,h):
                return (.226*cos(q*2*pi)*(1.-h*.19),3.127-h*.359,.343+.226*sin(q*2*pi)*(1.-h*.19))
            self.rod(hoop(a,0),hoop(b,0),.016,ORANGE,'steel',6)
            self.rod(hoop(a,0),hoop(b,1),.006,WHITE,'steel',5)
            self.rod(hoop(a,1),hoop(b,1),.006,WHITE,'steel',5)
        self.set_frame()
        self.solid((24.278,1.717,6.62),(.411,2.887,.351))
        # Bench planks just beyond the play area.
        self.lod=MID
        for j in range(3):
            x=-12.344+j*3.33
            self.solid((x,.373,7.761),(2.249,.69,.643))
            for d in (-1,1):
                self.box((x+d*.907,.243,7.737),(.156,.47,.614),GREY,'steel')
                self.box((x,.498,7.773+.143*d),(2.371,.083,.237),OAK,'wood')
            self.box((x,.837,8.041),(2.37,.544,.089),PINE,'wood')

    def gates(self):
        self.lod=FAR
        x,y,z=self.spec.sign
        self.box((x,1.449,z-.477),(11.371,2.906,.86),'7e4937','brick',True)
        self.box((x,2.944,z-.446),(11.723,.23,1.069),'c5b59d','stone')
        self.blister(x,y,z-.023,9.566,1.324,.133,'734936','stone')
        self.booth((5.407,.037,13.933),3.176,3.621,'4a685e')
        self.lod=FAR
        for s in (-1,1):
            self.box((26.294*s,.572,0),(.553,1.038,32.386),'b38364','brick')
            self.solid((26.282*s,1.043,.0),(.531,2.053,32.482))
            self.box((s*3.594,2.082,15.536),(.726,4.083,.73),'a76649','brick',True)
            self.box((s*3.597,4.099,15.538),(.966,.251,.94),CREAM,'stone')
            self.box((s*3.595,4.383,15.536),(.511,.351,.493),WARM,'bulb')
            edge=15.514 if s<0 else 7.098
            width=26.573-edge
            self.box((s*(edge+width*.5),.482,15.536),(width,.931,.486),'945b40','brick')
            self.solid((s*(edge+width*.5),1.111,15.536),(width,2.103,.489))
            self.lod=MID
            for h in (1.247,2.021):
                self.box((26.293*s,h,.0),(.093,.073,32.248),CHAR,'steel')
                self.box((s*(edge+width*.5),h,15.53),(width,.079,.083),CHAR,'steel')
            for j in range(int(width/.293)):
                self.box((s*(edge+j*.293),1.541,15.53),(.043,1.199,.048),CHAR,'steel')
            for j in range(111):
                self.box((26.292*s,1.491,-16.05+j*.292),(.041,1.217,.059),CHAR,'steel')
            self.lod=FAR
        self.reader(2.899,15.529)
        for d in (-1,1):self.bollard(d*2.07,16.11)
        self.camera((5.693,2.507,15.949))
