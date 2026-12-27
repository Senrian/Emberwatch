"""The command radio tower keeps its four sign faces and 3.16 m collision rim."""
from city29_mesh import (Workshop,O,RIGHT,UP,FWD,ALU,ASH,BARK,BRASS,COOL,COPPER,DARK,DUST,
    EMBER,IRON,MOSS,NAVY,OAK,ORANGE,RED,RUST,SALT,SEA,TAR,TEAL,WARM,YELLOW,
    add,sub,mul,unit,mid,tint,pair,sin,cos,pi,sqrt,dot,cross)

class HQ(Workshop):
    def __init__(self):
        super().__init__('command',18379)
        for i in range(4):
            self.set_frame(O,-i*pi*.5)
            self.foot(i)
            self.help(i)
            self.frame_tower(i)
            self.instruments(i)
        self.set_frame()
        self.crown()

    def foot(self,i):
        # Keep details flush around the four street-level repair stations.
        # The concrete apron top is at .0405 m and the original +HQ sign
        # is at 3.22 m. Both remain accessible from their original positions.
        self.block((0,3.121,3.582),(7.194,.116,.123),'steel','576766')
        self.block((0,3.388,3.582),(7.229,.105,.135),'steel','87958e')
        self.block((0,3.234,3.636),(5.988,.046,.021),'steel','b07238')
        self.frame((0,2.591,3.182),5.928,.818,.041,.114,SEA)
        self.block((0,2.997,3.321),(5.763,.083,.609),'steel','50615e')
        self.block((0,3.015,3.602),(5.682,.041,.046),'steel',ASH)
        self.block((0,2.973,3.533),(1.045,.037,.048),'neon','93decb')
        self.block((0,1.071,3.197),(2.093,2.085,.037),'steel','263637')
        for s in (-1,1):
            self.block((s*.474,1.112,3.219),(.892,1.958,.028),'steel','526464')
            self.frame((s*.479,1.113,3.248),.662,1.791,.041,.046,SEA)
            self.block((s*.466,1.669,3.256),(.618,.357,.029),'steel','222e2c')
            self.frame((s*.476,1.677,3.264),.624,.412,.044,.033,ASH)
            self.block((s*.461,1.812,3.277),(.454,.026,.009),'room','91d4c2')
            self.block((s*.089,1.391,3.251),(.084,.519,.041),'steel',IRON)
            self.block((s*.089,1.392,3.284),(.057,.37,.037),'steel',BRASS)
            self.block((s*1.033,1.112,3.202),(.146,2.165,.129),'steel','6f786e')
            self.block((s*3.014,1.532,3.091),(.233,2.938,.178),'steel','747c75')
            self.block((s*3.047,.437,3.146),(.271,.751,.149),'steel','505756')
            for y in (.781,1.539,2.23,2.861):
                self.block((s*3.031,y,3.112),(.294,.094,.164),'steel','394b4b')
            for j in range(4):
                self.block((s*.473,.389+j*.092,3.273),(.369,.031,.034),'steel','333c39')
            self.fine=True
            for j in range(3):
                self.block((s*.477,1.552+j*.126,3.286),(.567,.026,.024),'steel','565f59')
            for j in range(4):
                self.bolt((s*3.003,.788+j*.743,3.19),.019)
            for y in (.352,1.889):
                self.block((s*.924,y,3.263),(.162,.082,.064),'steel',ALU)
                self.rod((s*.945,y-.079,3.297),(s*.945,y+.079,3.297),.023,ASH,True)
            self.fine=False
        self.block((0,.073,3.374),(2.188,.058,.437),'steel','475759')
        for s in (-1,1):
            self.block((s*1.871,.167,3.106),(1.942,.294,.113),'wall','8b8a79')
            self.block((s*1.994,1.238,3.119),(1.637,1.754,.048),'steel','556765')
            self.block((s*2.862,1.192,3.148),(.092,1.903,.085),'steel','2b3a3a')
            self.block((s*2.001,.334,3.146),(1.788,.098,.139),'steel','976f4b')
            self.block((s*1.993,2.126,3.134),(1.74,.056,.096),'steel',ASH)
            self.block((s*2.816,3.024,3.282),(.119,.11,.771),'steel',IRON)
            self.block((s*2.862,3.112,3.684),(.472,.069,.039),'signal','84d1bc')
            self.fine=True
            self.rod((s*2.689,.373,3.184),(s*2.69,2.109,3.184),.032,ALU)
            for y in (.472,1.271,2.018):
                self.block((s*2.689,y,3.161),(.146,.053,.179),'steel','596765')
            self.fine=False
        # Small coloured metal tread bands sit above, not on, the ground.
        for j in range(19):
            x=(j-9)*.323
            c=YELLOW if abs(j-9)>3 else ALU
            self.face([(x-.117,.046,4.197),(x+.04,.046,4.197),(x+.204,.046,4.495),(x+.044,.046,4.495)],
                      UP,'steel',tint(c,.763+.217*self.rng.random()))
        self.fine=True
        for j in range(5):
            self.block((0,.106,3.211+.073*j),(2.056,.01,.024),'steel',ASH)
        # Access covers and welded drain slots on each side of the doors.
        for s in (-1,1):
            self.block((s*1.887,.052,3.591),(1.197,.019,.537),'steel','4e5654')
            self.block((s*1.887,.063,3.592),(1.103,.015,.458),'steel',TAR)
            for j in range(14):
                self.block((s*1.887+(j-6.5)*.079,.074,3.598),(.032,.014,.461),'steel','646963')
        self.fine=False

    def help(self,i):
        # The medical cross and the local health gauge describe the
        # existing E action. They don't add a second interaction target.
        x=-1.914
        self.block((x,1.216,3.176),(1.121,1.196,.076),'steel','9bafa1')
        self.frame((x,1.227,3.219),1.109,1.207,.046,.052,SEA)
        self.block((x,1.318,3.241),(.691,.699,.036),'steel','396966')
        self.block((x,1.338,3.276),(.473,.156,.031),'neon','bff5c5')
        for j in (-1,1):self.block((x,1.336+j*.16,3.276),(.156,.163,.031),'neon','bff5c5')
        self.block((x,.849,3.241),(.416,.046,.039),'steel',IRON)
        x=1.912
        self.block((x,1.251,3.18),(1.261,1.358,.091),'steel','536866')
        self.frame((x,1.243,3.23),1.182,1.249,.049,.05,ASH)
        self.block((x,1.517,3.236),(1.048,.329,.039),'steel',TAR)
        self.face([(x-.464,1.573,3.261),(x+.464,1.573,3.261),(x+.464,1.441,3.261),(x-.464,1.441,3.261)],
                  FWD,'vitals','a1fbc4',uv=[(0,0),(1,0),(1,1),(0,1)])
        self.block((x-.283,1.177,3.257),(.346,.082,.028),'signal','82e4ce')
        for j in range(4):
            self.block((x-.005,.819+j*.076,3.254),(.889,.036,.031),'steel','34403f')
        for d in (-1,1):
            self.fine=True
            self.bolt((x+d*.481,1.714,3.247),.017)
            self.bolt((x+d*.481,.75,3.247),.016)
            self.pipe((x+.287+d*.113,1.184,3.253),(x+.287+d*.113,1.184,3.291),.049,'steel',ORANGE if d>0 else TAR,9)
            self.cable((x+d*.372,.624,3.209),(x+.47*d,.376,3.179),.09,.019,TAR,6)
            self.fine=False

    def frame_tower(self,i):
        # Lattice structure locked to the six existing floor discs.
        # The maintenance landing and switchgear occupy the lower floors.
        self.block((2.02,8.701,2.022),(.215,10.726,.213),'steel','4b5652')
        self.block((2.012,3.71,2.015),(.48,.633,.479),'steel',SEA)
        self.block((2.006,4.102,2.01),(.371,.157,.361),'steel','7e8e84')
        self.block((0,3.512,3.414),(6.984,.163,.128),'steel','465656')
        for j in (-3,-2,-1,0,1,2):
            self.block((j*1.146,3.833,3.411),(.056,.852,.066),'steel','8b9083')
        self.block((0,4.281,3.412),(6.891,.064,.079),'steel','a89063')
        self.block((0,3.933,3.405),(6.844,.04,.04),'steel','6d7369')
        self.block((0,4.192,1.127),(2.121,1.228,.126),'steel','718779')
        self.frame((0,4.19,1.193),2.111,1.231,.098,.107,SEA)
        for j in range(3):
            self.block(((j-1)*.636,4.173,1.24),(.453,.799,.064),'steel','394949')
            self.block(((j-1)*.636,4.435,1.28),(.284,.068,.041),'neon','9fdbc5')
            self.fine=True
            for h in range(4):
                self.block(((j-1)*.636,3.911+.077*h,1.295),(.369,.032,.069),'steel',ASH)
            self.fine=False
        for x in (-1.511,1.513):
            self.beam((x,3.427,2.026),(x,4.937,1.21),.157,.127,'steel','515f5a',RIGHT)
        for level in range(6):
            y=5.+1.8*level
            tone='435857' if level<4 else 'a65b38'
            self.block((0,y,2.148),(4.345,.191,.093),'steel',tone)
            self.block((0,y+.109,2.143),(4.302,.049,.127),'steel','8e978b')
            self.block((2.026,y,2.163),(.314,.284,.109),'steel','63716e')
            if level in [1,2,3]:
                # Open steel braces, alternated to break the repeated skyline.
                self.beam((-1.944,y-1.654,2.081),(-.092,y-.162,2.081),.106,.085,'steel',ASH)
                self.beam((1.944,y-1.654,2.081),(.092,y-.162,2.081),.106,.085,'steel',ASH)
            if level in [0,2,4]:
                self.block((0,y-.473,2.127),(4.261,.047,.061),'steel','887966')
            self.fine=True
            for d in (-1,1):
                self.bolt((2.024+d*.102,y,2.219),.024)
            self.fine=False
        # Fitted observation room with wraparound outward-canted windows.
        self.block((0,12.12,1.94),(4.304,3.512,.172),'steel','485f60')
        self.block((0,11.137,2.188),(4.454,.931,.211),'steel','687b76')
        self.block((0,11.734,2.157),(4.563,.358,.516),'steel','3f504f')
        self.block((0,12.273,2.216),(4.711,.093,.529),'steel','758375')
        self.block((0,13.928,2.361),(5.084,.171,.528),'steel','435c5b')
        self.block((0,14.067,2.372),(5.277,.108,.594),'steel','8e9a8e')
        self.block((0,13.735,2.333),(3.946,.058,.146),'neon','93cebe')
        glow=['e6be85','b7cbb8','e3af77','7cacae']
        for j in range(5):
            x=(j-2)*.893
            self.beam((x,12.289,2.261),(x,13.804,2.413),.081,.816,'room',
                      tint(glow[i],.437+.404*self.rng.random()),RIGHT)
            self.beam((x-.444,12.23,2.277),(x-.444,13.858,2.431),.109,.087,'steel','485753',RIGHT)
            self.block((x,11.137,2.303),(.624,.434,.096),'steel','3d5352')
            self.block((x,11.165,2.371),(.391,.039,.047),'signal','86ddc4')
            if j%2==0:self.block((x,12.592,2.362),(.489,.312,.088),'steel','384240')
        self.block((0,12.94,2.412),(4.603,.064,.103),'steel',SEA)
        for s in (-1,1):
            self.beam((s*2.078,10.657,2.113),(s*2.12,11.981,2.364),.167,.149,'steel',ASH,RIGHT)
            self.block((s*2.223,13.052,2.25),(.194,1.612,.206),'steel',SEA)
        self.cable((-2.161,13.661,2.477),(-1.179,12.013,2.413),.247,.023,TAR,9,wind=.241)

    def instruments(self,i):
        # Windward braces, doubled outriggers and electrical trays.
        for level in range(2):
            y=5.132+level*1.8
            self.block((0,y+.786,1.129),(2.179,1.508,.099),'steel','365453')
            for j in range(5):
                self.block((0,y+.274+.211*j,1.226),(1.979,.096,.137),'steel','74837c')
        for j in range(3):
            a=(j-1)*.178
            self.rod((a,7.817,.789),(a,10.236,.788),.061,'699598')
        for x in (-1.901,.953):
            self.cable((x,10.438,1.748),(x-.13,8.51,1.688),.163,.031,TAR,9,wind=.212)
            self.cable((x,8.473,1.677),(x+.236,5.034,1.861),.226,.037,ASH,10,wind=.121)
        if i in (0,1):
            self.dish((-.935,9.527,2.859),.765,'98a99f')
            self.beam((-.935,8.641,2.02),(-.935,9.448,2.786),.131,.108,'steel','687169',RIGHT)
            self.rod((-.935,9.469,2.711),(-.935,9.482,1.995),.086,IRON)
        if i in (1,2):
            self.dish((.971,6.158,2.624),.491,'b3afa0')
            self.rod((.975,6.143,2.631),(.975,6.089,1.928),.068,ASH)
        if i==3:
            # Ladder and fall-arrest hoops set out over the accessible deck.
            for x in (.946,1.487):
                self.rod((x,3.424,2.413),(x,11.025,2.412),.039,YELLOW,True)
                for level in range(4):
                    self.rod((x,4.96+level*1.8,2.079),(x,4.96+level*1.8,2.418),.034,ASH)
            for j in range(25):
                y=3.558+j*.304
                self.block((1.219,y,2.431),(.546,.042,.065),'steel','737d78')
            for y in (5.369,7.012,8.691,10.238):
                for t,u in pair(7):
                    def at(a):return (1.22+.486*cos(a*pi),y,2.434+.643*sin(a*pi))
                    self.rod(at(t),at(u),.029,IRON)
            for j in range(3):
                a=(j+1)*pi*.25
                x=1.22+.486*cos(a)
                z=2.434+.643*sin(a)
                self.block((x,7.812,z),(.03,4.878,.029),'steel','8f7454')
        # Aerial cable and amber side markers.
        self.cable((-1.864,5.011,2.057),(-.516,3.457,1.246),.311,.035,TAR,11)
        self.block((-2.123,12.154,2.497),(.32,.141,.066),'signal','7fd1bd')

    def dish(self,p,r,colour):
        axis=unit((.13,.372,1.))
        x=unit(cross(UP,axis));y=cross(axis,x)
        def point(t,f):
            a=t*2*pi
            return add(p,add(mul(axis,r*f*f*.32),add(mul(x,r*cos(a)*f),mul(y,r*sin(a)*f))))
        def norm(t,f):
            return unit(add(axis,mul(add(mul(x,cos(t*2*pi)),mul(y,sin(t*2*pi))),-.64*f)))
        for l,k in pair(16):
            for a,b in pair(3):
                q=[point(l,a),point(l,b),point(k,b),point(k,a)]
                n=[norm(l,a),norm(l,b),norm(k,b),norm(k,a)]
                uv=[(a,l),(b,l),(b,k),(a,k)]
                if a==0:q=q[:3];n=n[:3];uv=[(a,l),(b,l),(b,k)]
                self.face(q,n,'steel',colour,axes=(x,y))
                self.face(q,[mul(v,-1) for v in n],'steel','626d68',axes=(x,y))
            self.fine=True
            self.rod(point(l,1.),point(k,1.),r*.017,ASH)
            self.fine=False
        focus=add(p,mul(axis,r*.852))
        self.pipe(add(p,mul(axis,r*.654)),focus,r*.106,'steel',TAR,9)
        for t in (0,.333,.667):self.rod(point(t,.769),focus,r*.026,IRON)

    def crown(self):
        self.block((0,14.028,.0),(4.54,.16,4.57),'steel','58635c')
        for i in range(4):
            self.set_frame(O,i*pi*.5)
            self.block((0,14.371,2.301),(4.603,.515,.131),'steel','617066')
            self.block((0,14.679,2.315),(4.712,.104,.151),'steel','afa895')
            self.block((0,14.87,2.316),(4.61,.038,.047),'steel','504b43')
            for x in (-2.246,-1.121,0.,1.125):
                self.block((x,14.496,2.302),(.061,.834,.089),'steel','63635d')
            self.block((2.294,13.043,2.281),(.239,1.91,.241),'steel','455955')
            self.beam((2.229,12.211,2.243),(2.064,10.562,2.089),.171,.181,'steel',ASH,RIGHT)
            self.block((2.346,14.257,2.342),(.206,.176,.21),'signal','7fe5c1')
        self.set_frame()
        self.pipe((0,14.23,0),(0,15.726,0),.267,'steel','565d59',11)
        self.pipe((0,15.323,0),(0,15.418,0),.378,'steel',YELLOW,13)
        self.pipe((0,16.852,0),(0,16.994,0),.295,'steel',IRON,11)
        self.pipe((0,17.695,0),(0,17.826,0),.247,'steel',TAR,11)
        for i in range(4):
            t=i*pi*.5
            x=.207*cos(t); z=.207*sin(t)
            self.rod((x,16.937,z),(x,17.736,z),.021,ASH)
            if i!=0:
                self.rod((0,15.817,0),(x*7,14.103,z*7),.037,'848c7f')
        # Rotating antenna hub is separate from the moving head.
        self.pipe((1.51,14.085,-.922),(1.51,15.244,-.922),.134,'steel',IRON,10)
        self.pipe((1.51,15.184,-.922),(1.51,15.34,-.922),.222,'steel','b89463',12)
        # Multi-element radio aerial and its stays, west corner.
        p=(-1.571,14.114,1.237)
        self.rod(p,add(p,(0,4.119,0)),.059,'818780',True)
        self.pipe(add(p,(0,4.089,0)),add(p,(0,4.281,0)),.051,'neon','e98957',9)
        for j in range(7):
            y=16.038+j*.299
            self.rod((-1.571,y,.608+j*.047),(-1.571,y,1.868-j*.047),.022,ASH)
        for v in [(0,0,-2.5),(1.914,0,.772),(-.412,0,.056)]:
            self.rod(add(p,(0,2.775,0)),add(p,v),.016,ASH)
        self.cable((-1.568,15.433,1.248),(-1.11,14.163,1.051),.318,.022,IRON,9,wind=.055)
        self.folded_case((.842,14.462,1.346),1.081,.697,.681,'6a7165')
        self.block((.84,14.552,1.703),(.751,.094,.04),'signal','a9e0c5')

class Sweep(Workshop):
    """Balanced radar head with its rotation centre on the roof bearing."""
    def __init__(self):
        super().__init__('sweep',39873)
        self.pipe((0,-.03,0),(0,.579,0),.139,'steel',ASH,9)
        self.block((0,.306,-.094),(.517,.351,.429),'steel','43534c')
        for j in range(11):
            x=(j-5)*.178
            z=.159+.159*x*x
            self.beam((x,.34,z),(x,.853,z-.11),.071,.181,'steel',
                      '998d70' if j not in (0,10) else YELLOW,RIGHT)
        self.block((0,.29,.054),(1.972,.084,.18),'steel',IRON)
        self.block((0,.884,.097),(2.013,.081,.144),'steel','4c5852')
        for s in (-1,1):
            self.rod((0,.488,-.155),(s*.901,.556,.226),.032,IRON)
            self.rod((s*.719,.751,.196),(.0,.656,.644),.019,ASH)
            self.block((s*.942,.302,.187),(.094,.103,.244),'steel',IRON)
        self.pipe((0,.662,.548),(0,.654,.708),.058,'steel',ORANGE,9)
