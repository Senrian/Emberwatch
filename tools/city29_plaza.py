"""Community canopies and work surfaces, aligned with Sanctuary.SERVICE.

The four meshes face +Z. On the south side the runtime adds a half-turn
so the second pair of stalls looks back toward the middle of the square.
"""
from city29_mesh import (Workshop, RIGHT, UP, FWD, BARK, DARK, OAK, SHADOW, ALU, ASH, COOL,
                          BRASS, COPPER, DUST, EMBER, IRON, MOSS, NAVY, ORANGE, RED, RUST, SALT, SEA, TAR,
                          TEAL, WARM, YELLOW, add, sub, mul, unit, mid, cross, tint, pair, cos, sin, pi)

SERVICES=['dispatch','stores','clinic','repair']
PAINT=[TEAL,'817355','ab5042','c47737']

class Counter(Workshop):
    def __init__(self,index):
        super().__init__('counter_'+SERVICES[index],32089+index*31)
        self.index=index
        self.side=1 if index<2 else -1
        self.colour=PAINT[index]
        self.structure()
        self.kit()
        self.shelves()
        (self.dispatch,self.stores,self.clinic,self.repair)[index]()

    def structure(self):
        c=self.colour
        roof=([SEA,MOSS,'d7d4bf','696c64'])[self.index]
        self.corrugated((0,3.273,0),5.359,4.694,.079,roof,.204,.043)
        for s in (-1,1):
            # Folded drip rails and pressed corners. Reuse the old support
            # tubes as cores. Their centres are set by the gameplay code.
            self.beam((s*2.639,3.383,-2.361),(s*2.639,3.018,2.361),.157,.091,'steel',ASH,RIGHT)
            self.block((0,2.993,s*1.904),(4.78,.095,.122),'steel',TAR)
            self.block((s*2.259,2.986,0),(.14,.133,3.902),'steel',ASH)
            for sign in (-1,1):
                x=s*2.26
                z=sign*1.89
                self.block((x,1.579,z),(.131,3.097,.135),'steel',c)
                self.block((x,.177,z),(.191,.267,.186),'steel',IRON)
                self.block((x,2.902,z),(.173,.349,.184),'steel',TAR)
                self.beam((x,2.366,z),(x,2.953,z-sign*.592),.089,.096,'steel',ALU,RIGHT)
                self.beam((x,2.457,z),(x-s*.512,2.941,z),.072,.088,'steel',ASH)
                self.fine=True
                for yy in (.36,1.94,2.31):
                    self.block((x,yy,z),(.149,.054,.148),'steel',ALU)
                self.bolt((x,2.418,z+.069),.024)
                self.fine=False
            self.block((s*2.26,2.751,1.966),(.081,.573,.075),'steel',c)
            self.cage_lamp((s*2.264,2.183,2.126),.113,WARM if self.index!=2 else COOL,c)
        # Do not cover the original Chinese nameplates. The scalloped hem
        # terminates at the upper trim when seen at eye level.
        self.block((0,2.427,1.982),(4.643,.048,.057),'steel',COPPER)
        self.awning((0,3.219,1.881),4.977,.681,.066,c,13 if self.index==2 else 0,self.index in (0,2))
        self.fine=True
        for s in (-1,1):
            for j in range(4):
                x=s*(.537+j*.512)
                self.bolt((x,2.443,2.009),.012)
        # Wound power cable drops behind the inner fascia to the lamps.
        self.cable((-2.23,2.858,-1.817),(-2.236,2.763,1.851),.331,.014,TAR,9)
        self.cable((-2.201,2.78,-1.856),(2.198,2.895,-1.85),.348,.019,IRON,11)
        self.fine=False

    def kit(self):
        # Low fabric apron hangs directly on the inherited worktable.
        # The NPC handoff area and the player's path remain clear.
        edge=self.side
        self.block((0,.746,1.107),(2.011,.124,.055),'oak',OAK)
        self.block((0,.407,1.098),(1.662,.542,.032),'fabric',self.colour)
        self.frame((0,.404,1.124),1.635,.532,.026,.011,DUST,'fabric')
        self.fine=True
        for i in range(6):
            x=(i-2.5)*.261
            self.rod((x,.656,1.129),(x,.776,1.13),.013,BARK)
            self.bolt((x,.761,1.145),.013,BRASS)
        # A half-drunk enamel mug, a pair of pencils and a folded ledger.
        p=(edge*.786,.859,.879)
        self.lathe(p,[(0,.046),(.097,.054),(.108,.057)],'steel',SALT,11)
        self.pipe(add(p,(0,.097,0)),add(p,(0,.108,0)),.059,'steel',NAVY,11)
        self.pipe(add(p,(0,.108,0)),add(p,(0,.109,0)),.049,'steel',SHADOW,11)
        self.ring(add(p,(edge*.069,.051,0)),.028,.008,SALT,9)
        for j in range(3):
            a=(edge*(.693+j*.022),.866+j*.013,.479+.008*j)
            self.block(a,(.317,.014,.193),'fabric',SALT if j!=1 else DUST)
        for j in range(2):
            a=(edge*(.643+j*.043),.925,.409)
            self.rod(a,add(a,(.046,0,.139)),.0054,YELLOW if j else NAVY)
        for s in (-1,1):
            self.block((s*2.254,1.294,1.969),(.094,.307,.059),'steel',IRON)
            self.bolt((s*2.254,1.405,2.006),.013)
        self.fine=False

    def shelves(self):
        # Board heights are sampled from the original shelf at scale .104.
        # Everything can be seen from front or back without a floating gap.
        x=1.49*self.side
        self.block((x,1.222,-1.178),(1.074,2.078,.033),'fabric',tint(self.colour,.641))
        self.fine=True
        for slot in range(4):
            y=.178+slot*.527
            z=-.911
            if slot==0 or self.index in (1,3):
                for s in (-1,1):
                    tone=[SEA,MOSS,'9a6544',NAVY][(slot+self.index+s)%4]
                    self.folded_case((x+.238*s,y+.127,z),.421,.254,.349,tone)
            elif self.index==0:
                for j in range(9):
                    xx=x+(j-4)*.096
                    h=.289+self.rng.random()*.091
                    hh=add((xx,y,z),(0,h*.5,0))
                    self.block(hh,(.089,h,.281),'fabric',[SEA,DUST,RED,ASH][(j+slot)%4])
                    self.block((xx,y+h*.581,z+.144),(.066,.084,.01),'fabric',SALT)
                    self.bolt((xx,y+h*.282,z+.144),.018,TAR)
            else:
                for j in range(5):
                    p=(x+(j-2)*.176,y,z+.052)
                    self.lathe(p,[(0,.069),(.204,.069),(.245,.046),(.281,.033)],'steel',
                               [TEAL,'916334','7eaaa7','af7748',MOSS][j],7)
                    self.pipe(add(p,(0,.078,0)),add(p,(0,.159,0)),.072,'fabric',SALT,7,cap=False)
                    self.pipe(add(p,(0,.266,0)),add(p,(0,.294,0)),.043,'steel','dde8d9',7)
        self.fine=False
        # Tie the underside together; a neat cable run on the fascia.
        for j in (-1,0,1):
            z=j*1.149
            self.block((.0,2.974-.078*z,z),(4.516,.092,.085),'steel',tint(self.colour,.771))
        self.cable((-2.184,2.778,-1.854),(2.2,2.62,-1.858),.212,.011,ORANGE,11)

    def dispatch(self):
        # Watch frequency antenna and the insulated feed climbing the mast.
        x,z=-1.861,-1.093
        self.rod((x,2.874,z),(x,6.424,z),.037,ASH,True)
        self.rod((x,5.882,z),(x,6.921,z),.014,ALU,True)
        self.pipe((x,6.889,z),(x,7.023,z),.04,'neon','d55437',8)
        self.beam((x-.746,5.728,z-.551),(x+.731,5.728,z+.552),.046,.032,'steel',ALU)
        for i in range(7):
            c=add((x,5.728,z),((i-3)*.225,0,(i-3)*.169))
            d=mul((.6,0,-.8),.613-i*.054)
            self.rod(sub(c,d),add(c,d),.014,ALU)
        for d in [(-.491,.751),(1.529,-.687),(1.457,2.113)]:
            self.cable((x,5.257,z),(x+d[0],3.491,z+d[1]),.05,.009,ASH,3)
        self.folded_case((-1.734,3.614,-1.191),.773,.409,.464,SEA)
        self.fine=True
        self.cable((x,5.612,z),(x+.181,3.831,z+.137),.053,.014,TAR,8,wind=.224)
        for j in range(4):
            self.pipe((x,4.708+j*.073,z),(x,4.736+j*.073,z),.061,'steel',SALT,8)
        self.fine=False
        # Two small tuned meters on the sign's flanking trim.
        for s in (-1,1):
            self.block((s*1.871,2.715,1.998),(.356,.221,.078),'steel',TAR)
            self.block((s*1.871,2.757,2.043),(.271,.079,.013),'warm','ffd9a6')
            self.beam((s*1.878,2.711,2.059),(s*1.833,2.796,2.059),.013,.009,'steel',TAR)

    def stores(self):
        # Numbered supply cases are stowed on a bolted roof rack. Vary
        # the locking bands and strap tension across the canvas tarp.
        for z in (-.722,.383):
            self.block((.448,3.458,z),(3.702,.142,.133),'steel',ASH)
        for j in range(3):
            x=-.641+j*1.042
            self.folded_case((x,3.757,-.191),.909,.529,1.243,[MOSS,SEA,'887551'][j])
            for s in (-1,1):
                a=x+.284*s
                self.block((a,4.051,-.191),(.05,.027,1.314),'fabric','b19761')
                self.block((a,3.748,.45),(.051,.611,.028),'fabric','b19761')
                self.block((a,3.697,.48),(.084,.083,.031),'steel',ASH)
        self.fine=True
        for s in (-1,1):
            for j in range(3):
                self.block((s*(1.763+j*.137),2.709,1.972),(.076,.299,.034),'steel',YELLOW)
        self.fine=False
        for j in range(2):
            p=(2.243,1.429+j*.03,1.942+j*.033)
            self.ring(p,.175,.024,BARK,14)

    def clinic(self):
        # The cross hangs above the counter; no new obstruction is placed
        # between the medic and her patient.
        self.block((.043,3.607,.311),(1.411,.943,.166),'steel','aa4938')
        self.frame((.043,3.607,.416),1.337,.864,.053,.046,SALT)
        for s in (-1,1):
            z=.421 if s==1 else .196
            self.block((.043,3.611,z),(.59,.198,.037),'neon','f7f8e9')
            self.block((.043,3.611,z+.004),(.209,.592,.049),'neon','f7f8e9')
            self.beam((s*.537,3.919,.297),(s*.537,3.426,-.318),.055,.053,'steel',ALU,RIGHT)
        for s in (-1,1):
            self.block((s*1.878,2.711,1.97),(.317,.321,.05),'steel','b64d37')
            self.block((s*1.878,2.711,2.005),(.184,.061,.032),'neon',SALT)
            self.block((s*1.878,2.711,2.008),(.061,.184,.032),'neon',SALT)
        # Tied-back privacy curtain below the existing side beam.
        self.fine=True
        for j in range(8):
            a=(2.196+.046*cos(j*2.171),2.817,-1.821+.066*j)
            b=(2.201+.036*cos(j*2.171),1.566,-1.624+.026*j)
            c=(2.197+.067*cos(j*2.171),.462+.065*sin(j*.95),-1.802+.049*j)
            self.beam(a,b,.099,.059,'fabric',tint('eee4ce',.924+.069*cos(j*1.27)),RIGHT)
            self.beam(b,c,.094,.074,'fabric',tint('ede7cd',.922+.061*cos(j*1.21)),RIGHT)
        self.block((2.195,1.571,-1.533),(.178,.131,.286),'fabric',TEAL)
        self.fine=False

    def repair(self):
        # Belt-driven ventilator with curved cap, vanes and twin chimneys.
        a=(1.291,3.386,-.167)
        self.lathe(a,[(0,.492),(.067,.579),(.186,.439),(.347,.429),(.371,.521),(.553,.462),(.69,.266)],
                   'steel','8d9893',16)
        for j in range(16):
            t=j*pi/8
            q=add(a,(.462*cos(t),.164,.462*sin(t)))
            r=add(a,(.459*cos(t+.31),.593,.459*sin(t+.31)))
            self.rod(q,r,.021,ALU)
        for i in range(2):
            x=-1.678+.416*i
            h=4.512-.233*i
            self.pipe((x,3.36,-.863),(x,h,-.863),.129,'steel',IRON,11)
            self.pipe((x,h-.103,-.863),(x,h,-.863),.164,'steel',ASH,11)
            self.pipe((x,h,-.863),(x,h+.051,-.863),.119,'steel',TAR,11)
        self.ring((-2.136,1.468,1.977),.241,.032,ORANGE,14)
        self.ring((-2.128,1.451,2.021),.263,.026,ORANGE,14)
        self.fine=True
        self.cable((-2.237,1.584,2.029),(-2.314,.673,1.976),.091,.017,ORANGE,9,'steel',wind=.114)
        self.folded_case((-2.269,1.739,2.032),.23,.156,.116,TAR)
        self.fine=False



class Canteen(Workshop):
    """Folded military canvas shelter over four retained picnic tables.

    Origin is the soup-kitchen sign. The entrance is on local -Z. Roof
    supports share the tables' existing collision envelopes.
    """
    def __init__(self):
        super().__init__('canteen',95165)
        self.cover()
        self.lunch()
        self.letterboard()

    def cover(self):
        # Front collar sits just behind the lamp post. The existing light
        # strand pole at local (1.13, 2.76) passes through a roof boot.
        z0,z1=-.224,11.478
        ridge=4.659
        W=2.393
        def at(s,t,u):
            x=s*t*W
            z=z0+u*(z1-z0)
            d=.135*(sin(3*pi*u)**2)*(.424+.576*sin(pi*t))
            return (x,ridge-.884*t-.179*sin(pi*t)-d,z)
        for s in (-1,1):
            for j in range(12):
                for a,b in pair(4):
                    sn,tn=j/12.,(j+1)/12.
                    q=[at(s,a,sn),at(s,b,sn),at(s,b,tn),at(s,a,tn)]
                    # Align the textile normal with drape and catenary.
                    n=unit(mul(cross(sub(q[3],q[0]),sub(q[1],q[0])),s))
                    uv=[(a*2.4,sn*10.),(b*2.4,sn*10.),(b*2.4,tn*10.),(a*2.4,tn*10.)]
                    c=('c1af81' if j%4 else '9e936c') if s<0 else ('b59459' if j%4 else '9e7541')
                    self.face(q,n,'cloth',c,uv=uv)
                a=at(s,1.,sn);b=at(s,1.,tn)
                self.rod(a,b,.036,MOSS)
                self.face([a,b,add(b,(0,-.167,0)),add(a,(0,-.167,0))],mul(RIGHT,s),
                          'cloth','796b43',uv=[(0,0),(1,0),(1,.171),(0,.171)])
            for j in range(4):
                u=j/3.
                for a,b in pair(5):
                    self.rod(at(s,a,u),at(s,b,u),.039,ASH)
                x=1.248*s-.096
                z=[.209,3.814,7.439,11.005][j]
                self.rod((x,.681,z),(x,4.027,z),.057,'728178',True)
                self.beam((x,3.241,z),(s*2.281,3.687,z),.076,.067,'steel',ALU)
                self.rod((x,3.787,z),(s*.027,4.508,z),.044,SEA)
                # A laced collar where each rib meets its upright.
                self.pipe((x,3.404,z),(x,3.561,z),.071,'steel',YELLOW,8,cap=False)
        self.rod((0,ridge,z0),(0,ridge,z1),.057,MOSS)
        self.lathe((1.13,3.75,2.76),[(0,.196),(.519,.123),(.576,.102)],'steel',IRON,9)
        for j in range(3):
            a=(0,4.469,.178+j*3.674)
            b=add(a,(0,0,3.681))
            line=self.cable(a,b,.377,.017,TAR,11)
            for t in (.28,.69):
                p=line(t)
                self.rod(p,add(p,(0,-.269,0)),.013,IRON)
                self.cage_lamp(add(p,(0,-.405,0)),.145,WARM,SEA,False)
        # The front opening is kept high enough for the original sign.
        self.pennants((-2.178,3.806,5.984),(2.253,3.806,5.984),14,.241,.261,[SEA,YELLOW,RED,SALT])

    def lunch(self):
        self.fine=True
        for j in range(4):
            z=j*3.6-.5
            y=.744 # Table origin .04, top .704.
            for i in (-1,1):
                x=(.611 if j%2 else .808)*i-.107
                q=(x,y,z+.094*i)
                self.block(add(q,(0,.013,0)),(.519,.027,.307),'steel','9da9a3')
                self.lathe(add(q,(-.056,.028,.013)),[(0,.071),(.078,.104),(.097,.102)],'steel',SALT,9)
                self.pipe(add(q,(-.056,.119,.013)),add(q,(-.056,.125,.013)),.096,'fabric','963f29',9)
                for d in (0.,.028):
                    self.rod(add(q,(.13+d,.033,-.103)),add(q,(.153+d,.033,.103)),.007,OAK)
            # Two stockpots and two communal tea urns; lid, ears and spout.
            p=(-.126,y,z+.061)
            if j in (1,2):
                self.lathe(p,[(0,.17),(.045,.205),(.264,.204),(.302,.208)],'steel',ASH,12)
                self.lathe(add(p,(0,.299,0)),[(0,.221),(.049,.149),(.054,.071)],'steel',ALU,12)
                self.rod(add(p,(-.053,.369,0)),add(p,(.053,.369,0)),.026,IRON,True)
                for s in (-1,1):
                    self.rod(add(p,(s*.19,.232,0)),add(p,(s*.316,.234,0)),.033,TAR,True)
            else:
                self.lathe(p,[(0,.136),(.432,.137),(.459,.111),(.561,.083)],'steel',SEA,10)
                self.pipe(add(p,(0,.519,0)),add(p,(0,.591,0)),.103,'steel',ASH,10)
                self.rod(add(p,(0,.143,.112)),add(p,(0,.142,.22)),.018,ALU)
                self.rod(add(p,(0,.142,.22)),add(p,(0,.089,.219)),.019,ALU)
                self.block(add(p,(0,.326,-.138)),(.119,.082,.022),'fabric',SALT)
        self.fine=False

    def letterboard(self):
        # Respect the supplied sign and the original label at z=-.09.
        self.frame((0,3.304,-.067),4.839,1.081,.071,.095,'9b744e','oak')
        for s in (-1,1):
            self.block((s*2.034,1.534,.014),(.126,3.073,.129),'oak',BARK)
            self.cage_lamp((s*2.05,2.563,-.272),.146,WARM,MOSS,False)
            self.rod((s*2.05,2.761,-.268),(s*2.05,2.979,-.047),.022,ASH)
        self.fine=True
        for j in range(15):
            self.bolt(((j-7)*.309,3.798,-.113),.015,ALU,mul(FWD,-1))
        self.fine=False
