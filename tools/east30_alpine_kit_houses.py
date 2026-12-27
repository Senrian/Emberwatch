"""Carved balconies, timber ranch houses and a low shepherd's cottage."""
from east30_alpine_kit_rooms import *

class House(Room):
    def corners(self,w,d,z,y,h,stone=True):
        self.lod=MID
        for a in (-1.,1.):
            for b in (-1.,1.):
                x=a*(w*.5-.087);zz=z+b*(d*.5-.093)
                self.box((x,y+h*.5,zz),(.294,h,.293),QUOIN if stone else POST,'stone' if stone else 'wood')
                self.lod=NEAR
                if stone:
                    n=int(h/.337)
                    for j in range(n):
                        size=.51 if j%2==0 else .316
                        surf=.316 if j%2==0 else .513
                        self.box((a*(w*.5+.083-size*.5),y+(j+.51)*h/n,z+b*(d*.5+.083-surf*.5)),
                                 (size,h/n-.016,surf),tint(LIMESTONE,.827+.164*sin(j*2.48+a)),'stone')
                else:
                    for j in range(int(h/.261)):
                        self.box((x,y+.141+j*.261,zz),(.34 if j%2 else .517,.239,.534 if j%2 else .347),
                                 tint(CHESTNUT,.912+.114*sin(j*1.41)),'wood')
                self.lod=MID

    def downspouts(self,w,d,z,eave,overhang):
        self.lod=NEAR
        for side in (-1.,1.):
            x=side*(w*.5+.111);zz=z+d*.5-.618
            self.tube([(side*(w*.5+overhang+.059),eave-.119,zz),
                       (side*(w*.5+overhang+.059),eave-.29,zz),(x,eave-.693,zz),
                       (x,.41,zz),(x+side*.233,.17,zz)],.051,'5c4c3b','steel',8)
            for y in [.716,2.483,4.211]:
                if y>eave-.69:continue
                self.pipe((x,y,zz),(x,y+.062,zz),.064,'steel',BRONZE,9)
                self.box((x-side*.077,y+.036,zz),(.139,.047,.038),IRON,'steel')

    def ground(self,w,d,z,top,gate,front,back,sides,col,mat,trim,shutters):
        self.footing(w+.426,d+.493,z,'796856')
        for side in [-1.,1.]:
            with self.frame((.0,.0,z+d*.5*side),pi if side<0. else .0):
                windows=front if side>0 else back
                voids=[(x,span,.923,2.245)for x,span in windows]
                if side>0:voids.append((.0,gate,0.,2.334))
                self.section(-w*.5,w*.5,top,voids,col,mat)
                if side>0:
                    self.gate(gate,2.334,trim)
                    for s in (-1,1):
                        self.sconce(s*(gate*.5+.577),1.971)
                for i,(x,span) in enumerate(windows):
                    self.sash(x,1.584,span,1.322,trim,shutters,flower=1+i if side>0 else 0)
                self.lod=MID
                for a,b in ([(-w*.5,-gate*.5),(gate*.5,w*.5)] if side>0 else [(-w*.5,w*.5)]):
                    self.blister((a+b)*.5,.336,.076,b-a,.517,.091,QUOIN,'stone')
                    self.finish_panel(((a+b)*.5,.337,.089),b-a,.507,STONEWORK,QUOIN)
                self.box((0.,top-.079,.047),(w+.134,.18,.18),POST,'wood')
            with self.frame((side*w*.5,0.,z),side*pi*.5):
                voids=[(x,1.301,.964,2.244)for x in sides]
                self.section(-d*.5+.247,d*.5-.247,top,voids,col,mat)
                for x in sides:self.sash(x,1.604,1.301,1.28,trim,shutters)
                self.blister(.0,.311,.069,d-.114,.431,.084,QUOIN,'stone')
                self.finish_panel((.0,.311,.082),d-.114,.421,STONEWORK,QUOIN)
                self.box((0.,top-.079,.047),(d+.141,.18,.18),POST,'wood')
        self.corners(w,d,z,.091,top-.15,mat!=BOARD)
        self.lod=MID
        self.box((0.,top-.011,z),(w+.042,.113,d+.031),POST,'wood')
        for j in range(int(d/1.617)):
            self.box((0.,top-.157,z-d*.5+.741+j*1.617),(w-.431,.193,.163),CHESTNUT,'wood')

    def second(self,w,d,z,base,eave,rise,skin,col,trim,shutter,balcony,style=0):
        if style==1:
            skin=LIME
            col='efcf9a'
        self.upper_floor(w,d,z,base,eave-base,col)
        for side in (-1,1):
            with self.frame((0.,0.,z+side*d*.5),pi if side<0 else .0):
                self.finish_panel((.0,(eave+base)*.5,.016),w,eave-base,skin,col)
                if style!=1:self.gable(eave,w,rise,CHESTNUT if side>0 else col)
                self.lod=MID
                # A shallow cross-brace runs behind the little attic window.
                if style!=1:self.sash(.0,eave+.917,1.112,1.039,SILL,shutter,True)
                if side>0:
                    self.sash(.0,base+1.421,1.461,2.224,trim,None,True,3)
                else:self.sash(.0,base+1.647,1.541,1.456,trim,shutter,True)
                for sign in (-1,1):
                    self.sash(sign*w*.276,base+1.558,1.481,1.421,trim,shutter,True)
                self.lod=MID
                self.box((0.,base+.163,.11),(w+.23,.163,.297),POST,'wood')
                if side>0:
                    self.balcony(w-.511,base+.157,balcony,balcony+.077,True,trim,style)
                elif style==1:
                    self.balcony(w*.581,base+.166,.824,.878,False,trim,2)
                self.finish_panel((0.,eave-.218,.043),w-.08,.351,FOLK,VINO,(round(w/.664),1.))
            with self.frame((side*w*.5,.0,z),side*pi*.5):
                self.finish_panel((.0,(eave+base)*.5,.017),d,eave-base,skin,col)
                self.lod=MID
                for j in [-1,0,1]:
                    self.sash(j*d*.311,base+1.534,1.421,1.454,trim,shutter,True,2,1 if j==0 else 0)
                self.box((.0,base+.161,.104),(d+.227,.181,.284),POST,'wood')
                if style==2:
                    self.balcony(d*.604,base+.151,.871,.936,True,trim,0)
        self.corners(w,d,z,base+.183,eave-base-.15,style==1)

    def antiques(self,x,z,span):
        self.lod=NEAR
        self.softbox((x,1.447,z),(span,.169,.283),.039,ACACIA,'wood')
        for s in [-1,1]:
            xx=x+(span*.5-.16)*s
            self.beam((xx,1.196,z-.106),(xx,1.407,z+.086),.078,.064,'wood',SILL,RIGHT)
        for j in range(7):
            xx=x-.687+j*.124
            c=[VINO,FERN,MUSTARD,SHUTTER,TEAL][j%5]
            self.blister(xx,1.697,z+.131,.119,.329,.23,c,'paper')
            self.blister(xx,1.779,z+.139,.119,.026,.012,BRASS)
        self.plant((x+.386,1.535,z),.636,.177,FERN,PLASTER,'ebcc91')
        for k in range(4):
            self.blister(x-.683+k*.217,1.758,z+.143,.058,.074,.017,BIRCH,'paper')

class Chalet(House):
    def __init__(self,variant=0):super().__init__('chalet',variant)

    def model(self):
        k=self.variant
        colour,mat,trim,shutter,upper,tile=[
            (IVORY,LIME,CHESTNUT,FERN,'8a5333',BLUE_SLATE),
            ('d7b679',LIME,POST,VINO,'815133','9d4b31'),
            ('ac9a83',STONEWORK,RIDGE,SHUTTER,'ad7447','57544e')][k]
        w=12.604;d=9.62;z=-.543
        self.ground(w,d,z,3.193,1.978,[(-3.937,1.671),(3.937,1.671)],
                    [(3.737,1.314),(-2.662,1.448)],[-2.166,2.116],
                    colour,mat,trim,shutter)
        # Align gable top with roof pitch at the face of the wall.
        rise=[3.129,3.476,2.922][k]
        wall_top=6.818
        self.second(12.82,9.771,z,3.193,wall_top,rise*.834+.171,BOARD,upper,trim,shutter,1.468,k)
        with self.frame((.0,.0,-.221 if k==2 else .121)):
            if k==1:self.hip(15.312,13.039,6.741,2.57,tile,3.87)
            else:self.roof(15.312,12.378 if k==2 else 13.039,wall_top+.218-rise*.166,rise,tile,False,True)
        self.downspouts(w,d,z,6.741 if k==1 else wall_top+.218-rise*.166,1.354)
        if k==2:self.turret()
        if k==1:self.flue(-3.822,.688,6.331,9.337,.769,PLASTER)
        self.flue(4.961,-3.735,6.617,10.161,.832,LIMESTONE)
        self.title_board(self.spec.sign,self.spec.sign_w,.421,POST)
        self.stack((-4.589,.086,5.039),1.654)
        self.crate(4.817,5.276)
        self.bench((3.064,.082,5.01),1.963)
        self.lod=NEAR
        # Covered porch posts meet the balcony's side brackets.
        for s in [-1,1]:
            xx=s*5.691
            self.box((xx,1.673,5.406),(.197,3.16,.204),POST,'wood')
            self.solid((xx,1.667,5.406),(.231,3.139,.238))
            self.softbox((xx,.337,5.406),(.406,.531,.427),.061,QUOIN,'stone')
            self.beam((xx,2.266,5.406),(s*4.817,3.08,5.406),.149,.161,'wood',trim,FWD)
            self.box((xx,2.962,5.407),(.516,.167,.241),CHESTNUT,'wood')
        self.service(2.936)
        self.bed(-4.011,-3.71)
        self.stove(4.74,-4.462,3.184)
        self.sofa(-3.57,1.48)
        self.rug((.0,.084,.946),2.983,3.924,VINO if k!=2 else TEAL)
        self.pendant((0.,2.655,-.18),3.177)
        self.antiques(-.266,-4.929,2.487)
        self.lod=MID
        # An open sleeping alcove with a carved headboard and folded quilt.
        self.box((-4.068,1.544,-.798),(4.154,2.965,.163),IVORY,'plaster',True)
        self.box((-2.087,1.536,-3.689),(.181,2.964,2.64),IVORY,'plaster',True)
        self.box((-2.069,1.541,-.794),(.209,2.974,.23),POST,'wood')
        self.box((-2.091,1.491,-2.348),(.201,2.862,.221),POST,'wood')
        self.box((-2.084,2.73,-1.577),(.189,.517,1.733),CHESTNUT,'wood')
        self.blister(-3.881,1.848,-.663,2.219,1.414,.106,POST,'wood')
        self.blister(-3.882,1.849,-.632,2.071,1.267,.079,IVORY,'paper')
        self.lod=NEAR
        # A hand-cut mountain panorama above the sofa.
        self.landscape(-3.881,1.853,-.618)
        self.lod=MID
        self.box((2.793,.536,-4.631),(2.719,.921,.813),POST,'wood',True)
        self.softbox((2.793,1.033,-4.628),(2.842,.107,.948),.049,SILL,'wood')
        self.lod=NEAR
        tea_service(self,2.764,1.088,-4.65)
        self.plant((5.447,.086,2.853),1.328,.389,FERN,'a36348','cfa24b')

    def turret(self):
        # Projecting north gable with a decorative clock and split soffit.
        with self.frame((3.711,0.,6.28)):
            self.lod=FAR
            self.box((.0,6.821,-1.413),(4.041,1.718,2.827),CHESTNUT,'wood')
            self.finish_panel((.0,6.821,.011),4.05,1.718,BOARD,'966343')
            self.gable(7.652,4.04,1.457,CHESTNUT)
            self.lod=MID
            self.box((.0,6.049,-1.031),(4.296,.177,2.232),POST,'wood')
            for side in (-1,1):
                self.box((1.869*side,5.247,-.411),(.184,1.756,.183),CHESTNUT,'wood')
                self.beam((1.871*side,5.176,-.404),(1.269*side,6.021,-.411),.119,.122,'wood',POST,FWD)
            self.disc(0.,7.107,.071,.828,RIDGE,'wood',26)
            self.disc(0.,7.107,.089,.718,CANVAS,'paper',26)
            self.lod=NEAR
            for j in range(12):
                a=j*TAU/12.
                self.rod((.529*sin(a),7.107+.529*cos(a),.118),
                         (.675*sin(a),7.107+.675*cos(a),.118),.024,IRON,'steel',6)
            self.beam((0.,7.107,.144),(-.276,7.461,.144),.041,.031,'steel',IRON,FWD)
            self.beam((0.,7.107,.143),(.56,7.307,.143),.033,.036,'steel',IRON,FWD)
            self.disc(.0,7.107,.168,.071,BRONZE)
            with self.frame((.0,.0,-1.69)):
                self.roof(4.871,4.342,7.557,1.807,'5c5550',False,False)

    def landscape(self,x,y,z):
        self.disc(x+.477,y+.318,z,.159,'ca7e46','paper',17)
        for k in range(3):
            vv=[]
            for i in range(24):
                xx=x-1.017+2.034*i/23
                yy=y+.147-.218*k+.176*sin(i*.897+k*1.362)+.084*cos(i*1.661+k)
                vv.append((xx,yy,z+.005*k+.003))
            for a,b in zip(vv,vv[1:]):
                self.face([a,b,(b[0],y-.609,b[2]),(a[0],y-.609,a[2])],FWD,'paper',['869e9b','536d66','374941'][k])
        self.plane(x,y-.447,z+.028,2.041,.313,'547b7a','paper')
        for i in range(7):
            self.plane(x+.38*cos(i*2.42),y-.329-.032*i,z+.034,.249+.324*(.5+.5*cos(i*3)),.014,'e2cb9a','paper')


class Hut(House):
    def __init__(self,variant=0):super().__init__('hut',variant)

    def model(self):
        k=self.variant
        wall,mat,trim,shutter,tile=[
            ('b49b77',STONEWORK,POST,FERN,'58524b'),
            ('8e5c39',BOARD,RIDGE,'985036','665441')][k]
        w=8.223;d=6.931;z=-.49
        self.ground(w,d,z,2.984,1.717,[(-2.669,1.281),(2.669,1.28)],
                     [(.104,1.324)],[-1.658],wall,mat,trim,shutter)
        rise=2.141 if k==0 else 2.619
        for side in [-1,1]:
            with self.frame((.0,.0,z+side*d*.5),.0 if side>0 else pi):
                self.gable(2.932,w,rise*.787+.151,CHESTNUT)
                self.sash(0.,3.686,.884,.818,ACACIA,None,True)
        with self.frame((.0,.0,.0)):self.roof(10.334,9.592,3.144-rise*.214,rise,tile,False,False)
        self.downspouts(w,d,z,3.144-rise*.214,1.049)
        self.flue(3.081,-2.968,2.873,5.431,.694,QUOIN)
        self.title_board(self.spec.sign,self.spec.sign_w,.347,CHESTNUT)
        self.lod=MID
        self.box((0.,2.882,4.039),(7.928,.162,.198),POST,'wood')
        for side in [-1,1]:
            x=3.81*side
            self.pipe((x,.103,4.039),(x,2.791,4.039),.147,'wood',POST,9,.116)
            self.solid((x,1.389,4.039),(.273,2.657,.279))
            self.softbox((x,.242,4.039),(.408,.339,.417),.066,QUOIN,'stone')
            self.beam((x,1.963,4.039),(x-side*.678,2.711,4.039),.131,.13,'wood',CHESTNUT,FWD)
        self.stack((-2.712,.067,3.617),1.486)
        self.bench((2.49,.069,3.747),1.817)
        self.bed(-2.576,-2.438,False)
        self.stove(2.753,-3.084,2.967)
        self.antiques(-1.96,-3.577,1.543)
        self.service(2.051)
        self.rug((-.077,.084,.062),2.121,2.119,FERN if not k else VINO)
        self.pendant((.0,2.454,-.51),2.954,4)
        self.lod=MID
        self.softbox((-2.711,.504,1.332),(1.482,.114,.728),.048,MAPLE,'wood')
        self.solid((-2.711,.323,1.332),(1.463,.509,.769))
        for side in [-1,1]:
            self.box((-2.711+side*.573,.288,1.332),(.132,.376,.601),POST,'wood')
        self.lod=NEAR
        self.plant((-2.193,.562,1.319),.633,.154,FERN,QUOIN,'ce5a35')
        self.softbox((-2.944,.61,1.312),(.689,.094,.426),.031,'dcc4a3','paper')
        self.patio(-2.944,.663,1.312,.627,.386,'b39468','paper')
        for j in range(5):
            self.patio(-3.013,.666,1.25+j*.041,.316+.137*sin(j),.014,RIDGE,'paper')
        # A crook and hanging wool pack stand just inside the door.
        self.tube([(-1.513,.114,2.241),(-1.621,1.64,2.476),(-1.663,1.768,2.493),
                   (-1.797,1.831,2.496),(-1.911,1.779,2.499),(-1.879,1.681,2.503)],.027,ACACIA,'wood',7)
        self.softbox((-1.353,.347,2.387),(.347,.569,.379),.134,FERN,'woven')
        self.softbox((-1.353,.423,2.168),(.291,.34,.146),.061,SILL,'woven')
        self.rod((-1.348,.527,2.081),(-1.348,.294,2.081),.019,POST)
        # Seasoned timber stacked beneath the side overhang.
        with self.frame((-4.531,.063,-1.812),-pi*.5):
            self.stack((.0,.0,.0),2.213)
