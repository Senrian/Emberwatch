"""Neighbourhood bicycles, cargo trikes and utility vehicles."""
from east29_structures_street_base import *

class Rolling(Fixture):
    def basket(self,p,w,d,h):
        x,y,z=p
        self.lod=MID
        self.box((x,y,z),(w*.873,.022,d*.811),RUBBER,'shade')
        for s in (-1,1):
            self.rod((x+s*w*.5,y+h,z-.5*d),(x+s*w*.5,y+h,z+.5*d),.013,CHAR,'steel',6)
            self.rod((x-w*.5,y+h,z+.5*d*s),(x+w*.5,y+h,z+.5*d*s),.013,CHAR,'steel',6)
            for t in (-1,1):
                self.rod((x+s*w*.434,y,z+t*d*.398),(x+s*w*.5,y+h,z+t*d*.5),.014,CHAR,'steel',5)
        self.lod=NEAR
        for j in range(7):
            f=j/6.-.5
            for s in (-1,1):
                self.rod((x+w*.852*f,y,z+s*d*.398),(x+w*f,y+h,z+s*d*.5),.005,SLATE,'steel',4)
                self.rod((x+s*w*.433,y,z+d*.788*f),(x+s*w*.5,y+h,z+d*f),.005,SLATE,'steel',4)
        for j in range(3):
            t=(j+1)*.235
            hh=y+t*h
            hw=w*(.434+.066*t)
            hd=d*(.398+.102*t)
            for s in (-1,1):
                self.rod((x+hw*s,hh,z-hd),(x+hw*s,hh,z+hd),.005,SLATE,'steel',4)
                self.rod((x-hw,hh,z+hd*s),(x+hw,hh,z+hd*s),.005,SLATE,'steel',4)
        self.blister(x,y+h*.626,z+d*.5,.178,.105,.024,'65756d','paintwork')
        self.plane(x,y+h*.634,z+d*.5+.006,.116,.033,CREAM,'paper')

    def handlebar(self,y,z,gap=.291):
        self.lod=MID
        for s in (-1,1):
            x=s*gap
            self.curve([(0,y,z),(x*.448,y+.014,z),(x*.73,y+.064,z-.091),(x,y+.071,z-.137)],.017,HUB)
            self.rod((x*.641,y+.05,z-.088),(x*1.111,y+.076,z-.153),.024,RUBBER,'shade',9,True)
            self.rod((x*.582,y+.072,z-.062),(x*.871,y+.012,z-.064),.01,TRIM,'steel',6,True)
            self.rod((x*.889,y+.013,z-.063),(x*1.032,y+.024,z-.071),.01,TRIM,'steel',6,True)
            self.lod=NEAR
            self.wire((x*.648,y+.04,z-.091),(0,y-.188,z+.027),.091,.005,CHAR,7,.088)
            self.lod=MID
        self.softbox((0,y+.011,z),(.098,.064,.057),.024,TRIM,'steel')
        self.pipe((-.137,y+.044,z-.069),(-.137,y+.09,z-.069),.038,'steel',ALU,10)
        self.pipe((-.137,y+.069,z-.069),(-.137,y+.101,z-.069),.042,'steel',RUBBER,10)

    def fork(self,front,r,top,half_gap):
        self.lod=FAR
        for side in (-1,1):
            a=(side*half_gap,r,front)
            b=(side*half_gap,r+.137,front-.043)
            c=(side*half_gap,r+.309,front-.079)
            self.rod(a,b,.025,ALU,'steel',7)
            self.rod(b,c,.027,PAINT,'paintwork',7)
            self.rod(c,(0,top-.183,front-.12),.019,PAINT,'paintwork',7)
        self.pipe((0,top-.317,front-.094),(0,top-.101,front-.132),.041,'paintwork',PAINT,8)
        self.pipe((0,top-.152,front-.126),(0,top,front-.151),.023,'steel',ALU,8)
        self.handlebar(top,front-.151)

    def bike(self):
        self.solid((0,.522,0),(.321,.944,1.667))
        self.axle((0,.322,.555),.322,.048,True,True)
        self.axle((0,.322,-.555),.322,.048,True,True)
        self.fork(.555,.322,1.051,.057)
        self.lod=FAR
        # A swept step-through frame with paired seat and chain stays.
        bottom=(0,.293,-.074)
        seat=(0,.803,-.183)
        self.pipe(bottom,seat,.037,'paintwork',PAINT,8,.029)
        self.curve([bottom,(0,.316,.091),(0,.386,.207),(0,.587,.344),(0,.858,.436)],.041,PAINT,'paintwork',8)
        for s in (-1,1):
            joint=(s*.056,.322,-.555)
            self.rod(joint,(s*.034,.3,-.073),.019,PAINT,'paintwork',6)
            self.rod(joint,(s*.029,.643,-.151),.018,PAINT,'paintwork',6)
        self.softbox((0,.891,-.199),(.187,.076,.239),.026,'433b33','shade')
        self.pipe(seat,(0,.868,-.199),.021,'steel',SILVER,8)
        self.lod=MID
        self.softbox((.066,.329,-.314),(.068,.137,.562),.031,PAINT,'paintwork')
        self.pipe((-.028,.292,-.074),(.103,.292,-.074),.102,'steel',ALU,12)
        self.pipe((-.047,.292,-.074),(.119,.292,-.074),.079,'steel',TRIM,12)
        for s in (-1,1):
            self.rod((s*.117,.292,-.074),(s*.125,.292+s*.084,-.074+s*.121),.018,TRIM,'steel',7)
            q=(s*.174,.292+s*.084,-.074+s*.121)
            self.softbox(q,(.139,.042,.078),.016,RUBBER)
            self.box(add(q,(0,.0,.042)),(.087,.017,.012),ORANGE,'paper')
            self.rod((s*.047,.348,-.552),(s*.079,.694,-.799),.012,ALU,'steel',5)
            self.rod((s*.072,.674,-.778),(s*.072,.674,-.346),.011,ALU,'steel',5)
            self.rod((s*.071,.675,-.362),(s*.046,.674,-.164),.011,ALU,'steel',5)
            self.rod((s*.042,.366,.55),(s*.112,.723,.839),.011,TRIM,'steel',5)
        self.softbox((0,.691,-.454),(.157,.131,.161),.026,TRIM)
        self.blister(0,.728,-.364,.101,.052,.015,CREAM)
        self.pipe((0,.696,-.848),(0,.696,-.818),.044,'steel',RED,9)
        self.pipe((0,.699,.738),(0,.699,.779),.049,'lamp',WARM,11)
        self.rod((-.052,.32,-.513),(-.237,.014,-.54),.013,TRIM)
        self.box((-.239,.017,-.546),(.05,.031,.076),RUBBER,'shade')
        self.basket((0,.752,.701),.396,.343,.213)
        self.lod=NEAR
        for j in range(4):
            self.rod((-.077,.677,-.737+.094*j),(.077,.677,-.737+.094*j),.008,TRIM,'steel',5)
        self.rod((-.043,.391,-.109),(-.043,.631,-.161),.008,'f7e7b1','paper')
        self.pipe((0,.753,-.176),(0,.789,-.184),.036,'steel',TRIM,9)

    def trike(self):
        self.solid((0,.617,-.528),(1.22,1.126,2.038))
        self.solid((0,.622,.875),(.623,1.093,1.053))
        self.axle((0,.312,1.258),.312,.114,False,True)
        self.fork(1.258,.312,1.193,.103)
        self.lod=FAR
        for s in (-1,1):
            self.axle((s*.596,.304,-.781),.304,.147)
            self.box((s*.318,.341,-.186),(.09,.137,2.71),SLATE,'steel')
            self.box((s*.617,.641,-.781),(.312,.071,.877),PAINT,'paintwork')
        self.box((0,.656,-.803),(1.187,.127,1.631),ALU,'steel')
        self.box((0,.403,.541),(.764,.124,1.047),PAINT,'paintwork')
        self.softbox((0,.598,.219),(.713,.422,.469),.046,PAINT,'paintwork')
        self.softbox((0,.827,.245),(.766,.124,.413),.052,'4e4940','shade')
        self.softbox((0,1.032,.022),(.759,.301,.129),.057,'403b33','shade')
        for s in (-1,1):
            self.box((s*.572,.93,-.806),(.047,.51,1.593),PAINT,'paintwork')
            self.box((0,.928,-.801+s*.784),(1.156,.498,.059),PAINT,'paintwork')
        self.lod=MID
        self.pipe((-.612,.309,-.79),(.612,.309,-.79),.059,'steel',CHAR,9)
        self.box((.0,.418,-.738),(.683,.22,.668),SLATE,'steel')
        self.pipe((0,1.018,1.134),(0,1.018,1.262),.144,'paintwork',PAINT,11)
        self.pipe((0,1.018,1.253),(0,1.018,1.273),.102,'lamp',WARM,12)
        self.rod((0,.361,.962),(0,.983,1.121),.068,PAINT,'paintwork',9)
        self.softbox((0,.798,1.129),(.477,.315,.128),.042,PAINT,'paintwork')
        self.box((0,.844,1.199),(.224,.062,.023),CREAM,'paper')
        for s in (-1,1):
            self.rod((s*.211,1.238,.993),(s*.417,1.421,1.068),.016,SLATE,'steel',6)
            self.softbox((s*.448,1.44,1.071),(.168,.113,.073),.033,SLATE)
            self.box((s*.449,1.444,1.03),(.136,.091,.016),HUB,'steel')
            self.box((s*.171,.964,1.155),(.076,.069,.041),ORANGE,'steel')
            self.box((s*.574,1.187,-.806),(.077,.063,1.646),PAINT,'paintwork')
            self.box((s*.483,.676,-1.637),(.144,.066,.058),RED,'steel')
            for j in range(5):
                self.box((s*.607,.923,-1.544+j*.369),(.046,.503,.047),'b6b9b9','paintwork')
            for j in range(3):
                self.box((s*.597,.861+j*.079,-.814),(.031,.043,1.454),'b8c4bc','paintwork')
        self.box((0,.733,-1.632),(.326,.132,.021),BLUE,'paper')
        self.crate((-.291,.733,-.449),.478,.714,.438,'ac883f')
        self.crate((.253,.733,-.446),.501,.681,.42,'527967')
        self.lod=NEAR
        for j in range(2):
            p=(-.267+j*.518,.971,-1.151)
            self.box(p,(.479,.487,.504),'b7814f','paper')
            self.box(add(p,(0,.003,0)),(.087,.495,.508),'d4ac72','paper')
            self.box(add(p,(0,.248,0)),(.476,.008,.052),'d6b37c','paper')
        for side in (-1,1):
            self.rod((side*.619,1.191,-1.386),(-side*.621,1.192,-.423),.014,'745333','cloth',5)
            self.box((side*.531,.812,-1.631),(.058,.164,.039),SILVER,'steel')
            self.box((side*.189,.472,.764),(.27,.026,.517),TRIM,'steel')
            for i in range(6):
                self.box((side*.192,.489,.553+i*.083),(.253,.019,.017),RUBBER,'shade')
        self.rod((-.582,1.203,-1.601),(.582,1.203,-1.601),.032,HUB)


    def cab(self,shift=0.):
        """A press-formed cab, separate wheel wells and a raked windshield."""
        self.set_frame((0,0,shift))
        self.lod=FAR
        self.softbox((0,.874,1.411),(1.717,.822,1.489),.12,PAINT,'enamel')
        self.softbox((0,.984,2.176),(1.653,.497,.22),.073,PAINT,'enamel')
        self.softbox((0,1.997,1.294),(1.699,.159,1.307),.079,PAINT,'enamel')
        self.box((0,1.514,.744),(1.652,.917,.114),PAINT,'enamel')
        # Dark reflective safety glass with static seals, kept opaque.
        wind=[(-.753,1.241,2.128),(.753,1.241,2.128),(.734,1.945,1.84),(-.734,1.945,1.84)]
        self.face(wind,unit((0,.406,1.)),'windscreen','365366',uv=((0,1),(1,1),(1,0),(0,0)))
        for s in (-1,1):
            self.beam((s*.788,1.194,2.116),(s*.777,1.949,1.837),.109,.082,'enamel',PAINT,RIGHT)
            self.box((s*.803,1.579,.83),(.117,.762,.152),PAINT,'enamel')
            self.face([(s*.826,1.266,.886),(s*.826,1.911,.886),
                       (s*.826,1.911,1.786),(s*.826,1.26,2.04)],(s,0,0),'windscreen','37556b',uv=((0,1),(0,0),(1,0),(1,1)))
        self.lod=MID
        self.softbox((0,.565,2.156),(1.751,.204,.213),.046,TRIM)
        self.blister(0,.927,2.302,.747,.329,.053,SLATE)
        self.blister(0,.747,2.316,.937,.179,.081,RUBBER)
        self.blister(0,.747,2.326,.49,.144,.022,'31538a')
        self.blister(0,.994,2.321,.094,.104,.039,HUB)
        self.box((0,1.252,2.129),(1.608,.053,.094),TRIM,'steel')
        self.box((0,1.937,1.846),(1.562,.058,.048),CHAR,'steel')
        for i in range(3):
            self.blister(0,.891+i*.073,2.315,.688,.029,.052,HUB)
        for s in (-1,1):
            xx=s*.629
            self.softbox((xx,.995,2.256),(.366,.269,.113),.04,'8d9993')
            self.blister(xx,.984,2.318,.293,.211,.048,'decfaf','paper')
            self.blister(s*.762,1.017,2.319,.062,.189,.04,'e38f3e')
            self.blister(s*.622,.584,2.276,.167,.087,.023,CREAM)
            self.box((s*.842,1.244,1.436),(.048,.073,1.329),TRIM,'steel')
            self.box((s*.851,1.892,1.371),(.028,.053,1.039),CHAR,'steel')
            self.box((s*.848,1.583,.904),(.036,.661,.043),TRIM,'steel')
            self.box((s*.847,1.57,1.683),(.041,.641,.034),TRIM,'steel')
            self.beam((s*.852,1.244,2.0),(s*.852,1.91,1.721),.034,.034,'steel',TRIM)
            self.softbox((s*.87,1.131,1.038),(.057,.076,.181),.023,TRIM)
            self.box((s*.866,.899,.843),(.033,.69,.019),GREY,'steel')
            self.rod((s*.806,1.328,1.851),(s*.986,1.498,1.884),.032,CHAR)
            self.softbox((s*.998,1.54,1.884),(.161,.244,.105),.049,TRIM)
            self.box((s*.999,1.531,1.826),(.112,.197,.013),HUB,'steel')
        self.lod=NEAR
        for s in (-1,1):
            self.rod((s*.498,1.227,2.161),(s*.292,1.351,2.098),.013,CHAR)
            self.rod((s*.021,1.342,2.104),(s*.62,1.368,2.088),.012,RUBBER)
            self.pipe((s*.577,.987,2.316),(s*.577,.987,2.327),.088,'lamp',WARM,12)
            self.pipe((s*.689,.992,2.316),(s*.689,.992,2.331),.053,'steel',SILVER,11)
            self.rod((s*.721,1.263,2.139),(s*.733,1.948,1.846),.012,TRIM)
        self.rod((-.627,2.072,1.124),(-.631,2.279,.977),.009,CHAR,'steel',5)
        self.blister(0,.74,2.33,.027,.101,.008,CREAM)
        for side in (-1,1):
            self.pipe((side*.213,.791,2.325),(side*.213,.791,2.334),.009,'steel',HUB,6)
            self.rod((side*.157,1.936,1.851),(side*.173,1.814,1.91),.01,TRIM)
        self.blister(0,1.814,1.921,.352,.068,.042,TRIM)
        self.rod((-.522,1.841,1.918),(-.649,1.839,1.923),.028,'9cb195','paper',9)
        self.rod((-.519,1.766,1.954),(-.651,1.764,1.956),.024,'b2c4cb','paper',9)
        self.set_frame()

    def wheel_arch(self,x,y,z,front):
        # Rolled outer lip folds back into the painted arch. The black
        # inner panel keeps the radial gap visible above the tyre.
        side=1. if x>0 else -1.
        def q(t,u,v):
            angle=t*pi
            return (x+side*v,y+u*sin(angle),z+u*cos(angle))
        def normal(t):
            return (0,sin(t*pi),cos(t*pi))
        for l,r in pair(15):
            a=normal(l);b=normal(r)
            out=mul(RIGHT,side)
            self.face([q(l,.279,.064),q(l,.404,.064),q(r,.404,.064),q(r,.279,.064)],
                      out,'shade','151617')
            self.face([q(l,.378,.056),q(l,.378,.151),q(r,.378,.151),q(r,.378,.056)],
                      [mul(a,-1),mul(a,-1),mul(b,-1),mul(b,-1)],'shade',RUBBER)
            self.face([q(l,.38,.149),q(l,.422,.149),q(r,.422,.149),q(r,.38,.149)],
                      out,'steel',TRIM)
            self.face([q(l,.422,.036),q(l,.422,.149),q(r,.422,.149),q(r,.422,.036)],
                      [a,a,b,b],'enamel' if front else 'steel',PAINT if front else TRIM)
        self.box((x,y-.096,z-.403),(.256,.274,.028),RUBBER,'shade')

    def chassis(self,shift,back):
        self.lod=FAR
        for s in (-1,1):
            self.box((s*.42,.512,(2.115+shift+back)*.5),(.166,.183,2.117+shift-back),SLATE,'steel')
            for z in (1.534+shift,-1.444+shift):
                self.axle((s*.799,.369,z),.369,.242)
        self.lod=MID
        self.box((0,.511,-.283),(.789,.277,1.571),CHAR,'steel')
        self.pipe((-.726,.376,-1.451+shift),(.726,.376,-1.451+shift),.087,'steel',TRIM,8)
        self.pipe((-.719,.376,1.551+shift),(.719,.376,1.551+shift),.087,'steel',TRIM,8)
        for s in (-1,1):
            self.wheel_arch(s*.799,.369,1.534+shift,True)
            self.wheel_arch(s*.799,.369,-1.444+shift,False)
            self.box((s*.661,.518,-.283),(.366,.319,1.116),SLATE,'steel')
            for z in (-.781,.21):
                self.box((s*.706,.521,z),(.307,.324,.061),ALU,'steel')
        self.softbox((0,.498,back+.046),(1.786,.156,.167),.04,TRIM)
        self.box((0,.534,back-.053),(.531,.159,.026),BLUE,'paper')
        for side in (-1,1):
            self.softbox((side*.689,.604,back-.029),(.278,.121,.098),.029,RED)
            self.box((side*.763,.604,back-.083),(.101,.103,.017),ORANGE,'steel')

    def van(self):
        self.solid((0,1.279,-.871),(1.839,2.381,2.902))
        self.solid((0,1.041,1.396),(1.723,1.862,1.753))
        self.cab()
        self.chassis(0.,-2.254)
        self.lod=FAR
        self.softbox((0,1.734,-.869),(1.866,1.929,2.837),.052,PAINT,'enamel')
        self.box((0,.718,-.875),(1.89,.139,2.891),SLATE,'steel')
        self.lod=MID
        for side in (-1,1):
            x=side*.945
            for h in (.792,2.673):
                self.box((x,h,-.866),(.064,.093,2.89),SILVER,'steel')
            for z in (-2.263,.543):self.box((x,1.748,z),(.068,1.926,.092),ALU,'steel')
            self.box((x,1.634,-.869),(.029,.432,2.737),PAINT,'paintwork')
            self.box((x,1.302,-.867),(.029,.089,2.729),PAINT,'paintwork')
            self.box((side*.462,1.714,-2.297),(.891,1.814,.029),CREAM,'enamel')
            self.rod((side*.151,.859,-2.322),(side*.151,2.559,-2.322),.017,HUB)
            self.box((side*.926,.744,-.872),(.058,.079,2.792),CREAM,'paper')
        self.lod=NEAR
        for s in (-1,1):
            for j in range(9):
                zz=-2.12+j*.312
                self.box((s*.965,.756,zz),(.034,.062,.158),RED,'paper')
            for j in range(13):
                zz=-2.126+j*.211
                for yy,hh in ((2.227,.716),(1.043,.347)):
                    self.box((s*.943,yy,zz),(.019,hh,.033),'bfc4bc','enamel')
            for j in range(4):
                h=.975+j*.491
                self.box((s*.151,h,-2.331),(.057,.063,.027),GREY,'steel')
                self.box((s*.872,h,-2.318),(.116,.061,.047),SLATE,'steel')
            self.box((s*.211,1.457,-2.329),(.143,.038,.041),TRIM,'steel')
            for j in range(4):
                self.box((s*(.294+j*.121),1.141,-2.313),(.079,.039,.009),RED,'paper')
