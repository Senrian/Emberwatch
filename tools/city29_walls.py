
"""North wall lookout and fortification details. Metres, front = +Z."""
from city29_mesh import (Workshop,O,RIGHT,UP,FWD,ALU,ASH,BARK,BRASS,COOL,COPPER,DARK,DUST,
    EMBER,IRON,MOSS,NAVY,OAK,ORANGE,RED,RUST,SALT,SEA,TAR,TEAL,WARM,YELLOW,
    add,sub,mul,unit,mid,tint,pair,sin,cos,pi,sqrt,dot,cross)

class Rampart(Workshop):
    """Community perimeter. Small details cluster by the occupied entrance."""
    def __init__(self):
        super().__init__('rampart',11972)
        for s in (-1,1):
            self.inland(s)
            self.seaward(s)
            self.electrics(s)

    def inland(self,s):
        self.block((s*19.317,6.561,1.268),(30.836,.184,.291),'steel',SEA)
        self.block((s*19.273,.362,1.206),(30.889,.713,.119),'wall','85857c')
        self.block((s*19.318,.816,1.263),(30.821,.165,.133),'steel','746e5e')
        for j in range(6):
            x=s*(4.+5*j)
            self.block((x,6.811,1.305),(.747,.284,.395),'steel','5c645f')
            if j==0:continue
            self.block((x,.574,1.246),(.708,1.047,.427),'wall','b0a992')
            self.block((x,1.143,1.272),(.729,.089,.409),'steel','887660')
            self.block((x,6.324,1.31),(.669,.175,.385),'steel','676e68')
            if j<3:
                self.block((x,4.67,1.369),(.648,1.061,.123),'steel','536761')
                self.block((x,5.273,1.524),(.712,.102,.516),'steel',SEA)
                for d in (-1,1):
                    self.beam((x+d*.218,5.682,1.312),(x+d*.91,6.463,1.221),.167,.114,'steel',SEA)
            if j%2==1:
                # Rainwater downpipes and brass drain collars on alternate bays.
                rx=x+.48*s
                self.rod((rx,.242,1.291),(rx,6.576,1.291),.086,'687670')
                self.rod((rx,.256,1.291),(rx,.131,1.477),.087,IRON,True)
                for h in (.813,2.869,4.777,6.294):
                    self.pipe((rx,h-.051,1.296),(rx,h+.051,1.296),.107,'steel',ASH,8)
        self.cable((s*4.071,6.348,1.384),(s*9.,6.312,1.448),.468,.029,IRON,11)
        self.cable((s*9.,6.313,1.449),(s*14.,6.331,1.444),.371,.031,IRON,11)
        self.cable((s*14.,6.331,1.444),(s*19.,6.276,1.442),.539,.028,TAR,11)
        # A restrained band at the foot of the wall anchors the large
        # old concrete texture. Keep the road open beneath the lamps.
        for x in (6.57,11.64):
            self.block((s*x,1.333,1.218),(3.761,.086,.102),'steel','937742')

    def seaward(self,s):
        self.block((s*19.329,6.963,-1.212),(30.717,.178,.187),'steel','405350')
        self.block((s*19.333,5.598,-1.204),(30.714,.112,.171),'steel','846d4f')
        self.block((s*19.418,1.212,-1.217),(30.883,.233,.194),'steel','686358')
        for j in range(6):
            x=s*(4.33+5.*j)
            self.block((x,3.41,-1.214),(.359,6.862,.212),'steel','4e5353')
            self.block((x,3.566,-1.323),(.189,6.729,.067),'steel','73756f')
            self.block((x,.684,-1.24),(.566,1.346,.363),'wall','a29d8f')
            self.block((x,6.843,-1.288),(.694,.294,.264),'steel','6a756e')
            self.block((x,5.562,-1.318),(.472,.194,.173),'steel',ASH)
            for d in (-1,1):
                self.beam((x+d*.104,5.887,-1.246),(x+d*1.04,6.897,-1.241),.148,.106,'steel','5c6561')
            if j in (0,5):continue
            self.block((x,4.842,-1.319),(.389,.291,.139),'steel','444a4e')
            self.block((x,4.832,-1.414),(.278,.092,.061),'warm','ffa865')
            self.fine=True
            for y in (2.66,4.267,6.14):
                self.bolt((x,y,-1.347),.035,ALU,mul(FWD,-1))
            self.fine=False

    def electrics(self,s):
        x=5.319*s
        self.block((x,3.642,1.26),(.09,5.766,.094),'steel','6c7770')
        self.block((x,2.026,1.319),(1.128,1.462,.243),'steel','455559')
        self.frame((x,2.061,1.455),1.089,1.312,.066,.074,ASH)
        self.block((x,2.135,1.436),(.913,1.108,.082),'steel','737f73')
        self.block((x,2.772,1.385),(1.202,.089,.458),'steel',SEA)
        self.block((x,2.449,1.501),(.541,.141,.047),'steel',TAR)
        self.block((x,2.447,1.535),(.331,.051,.023),'signal','a5dc97')
        for j in range(3):
            self.block((x,1.697+j*.086,1.499),(.661,.044,.053),'steel',IRON)
        self.fine=True
        for d in (-1,1):
            for h in (1.541,2.529):
                self.bolt((x+d*.463,h,1.487),.017)
            self.cable((x+d*.239,1.355,1.418),(x+d*.522,.552,1.239),.311,.017,IRON,7)
        self.fine=False

class Breakwater(Workshop):
    """One 24 m outer-wall bay. One surface, no standing collision."""
    def __init__(self):
        super().__init__('breakwater',40102)
        self.block((0,.392,-2.413),(23.977,.731,.096),'steel','726d61')
        self.block((0,4.412,-2.46),(23.986,.191,.204),'steel',SEA)
        self.block((0,4.526,-2.447),(23.942,.053,.182),'steel',YELLOW)
        self.block((0,3.711,2.442),(23.994,.092,.132),'steel','4c5151')
        self.block((0,1.047,2.424),(23.981,.117,.113),'steel','8f7857')
        for j in (-9,-3,3,9):
            self.block((j,2.316,-2.457),(.387,4.576,.172),'steel','555c59')
            self.block((j,2.298,-2.576),(.193,4.437,.103),'steel','757b70')
            self.block((j,.522,-2.512),(.554,1.02,.264),'steel','4f5958')
            self.block((j,4.371,-2.593),(.498,.276,.207),'steel','83877d')
            if abs(j)==3:
                for s in (-1,1):
                    self.beam((j+s*.151,3.496,-2.482),(j+s*1.061,4.376,-2.478),.133,.138,'steel','52605c')
                self.block((j,2.919,-2.614),(.378,.189,.061),'steel',YELLOW)
                self.block((j,2.567,-2.613),(.376,.191,.062),'steel',YELLOW)
            else:
                self.block((j*.819,2.437,2.439),(.109,3.263,.112),'steel','616862')
                self.block((j*.819,2.488,2.506),(.367,.485,.174),'steel','414849')


class Watch(Workshop):
    def __init__(self):
        super().__init__('watch',46983)
        self.apron()
        self.entrance()
        for s in (-1,1):
            self.guard(s)
            self.gun_ledge(s)
            self.packs(s)
        self.scuff()

    def deck_paint(self,x,y,z,width,depth,c,skew=.0):
        def corner(u,v):return (x+width*u*.5+skew*v*.5,y,z+depth*v*.5)
        self.face([corner(-1,-1),corner(1,-1),corner(1,1),corner(-1,1)],UP,'steel',c)

    def apron(self):
        # A raider travels the depth of this wall from -7.57 to -1.56.
        # Keep the drain channels and deck plates flush with the old solid.
        self.block((0,4.648,-4.963),(13.626,.017,2.76),'steel','465052')
        for j in range(9):
            x=(j-4)*1.493
            tone=tint('7b827a',.827+.211*self.rng.random())
            self.block((x,4.659,-4.967),(1.478,.023,2.569),'steel',tone)
            for s in (-1,1):
                self.deck_paint(x,4.673,-4.971+s*1.154,1.441,.064,YELLOW)
                self.deck_paint(x,4.676,-4.974+s*1.091,1.441,.033,IRON)
                for a in (-1,1):
                    self.deck_paint(x+.651*a,4.674,-4.972+s*1.003,.078,.034,TAR)
            self.fine=True
            for a in (-1,1):
                for k in range(8):
                    self.deck_paint(x+a*.591,4.674,-5.747+.23*k,.143,.049,tint(tone,.614),.051*a)
            self.fine=False
        for s in (-1,1):
            z=-4.964+1.64*s
            self.block((0,4.638,z),(15.279,.052,.402),'steel','464440')
            self.deck_paint(0,4.668,z,15.259,.239,TAR)
            for k in range(11):self.deck_paint((k-5)*1.386,4.672,z,.055,.382,ASH)
            self.fine=True
            for k in range(-58,59):
                self.deck_paint(k*.129,4.67,z,.043,.247,'736f61',-.009*s)
            self.fine=False
            # Broken chevrons and stripes keep the raid lane legible.
            for k in range(3):
                z=-5.444+.489*k
                self.deck_paint(s*.316,4.678,z,.215,.274,ALU,.433*s)
                self.deck_paint(s*.099,4.678,z-.208,.189,.152,ALU,-.02*s)
            for k in range(6):
                x=s*(3.778+.246*k)
                self.deck_paint(x,4.676,-4.964,.118,1.611,'cd9843',.414*s)
            self.block((s*4.087,5.039,-7.032),(.063,.174,.112),'steel',IRON)
            self.block((s*4.468,5.177,-7.023),(.814,.106,.078),'steel',IRON)
            self.block((s*4.478,5.187,-6.979),(.628,.069,.033),'signal','91c994')
            self.rod((s*4.77,5.048,-7.134),(s*4.77,5.185,-6.974),.026,ASH)
            self.cable((s*4.89,5.127,-7.047),(s*7.03,4.688,-6.909),.143,.022,IRON,9)
            self.block((s*4.271,4.626,-2.055),(.407,.122,2.062),'steel',ASH)
            self.deck_paint(s*4.271,4.689,-2.055,.149,1.91,YELLOW)
            self.block((s*4.658,7.112,.0),(.138,.026,2.304),'steel',YELLOW)
        self.block((0,7.097,.066),(8.996,.029,1.925),'steel','6c736e')
        for j in range(-5,6):
            self.block((j*.793,7.114,.114),(.779,.016,1.618),'steel',tint('818475',.896+self.rng.random()*.226))
        for z in (-.737,1.012):self.deck_paint(0,7.119,z,8.766,.071,ORANGE)
        self.block((0,7.611,-.904),(7.943,.066,.046),'steel',TAR)
        for j in (-3,-1,1,3):
            self.block((j*1.168,7.613,-.872),(.427,.054,.031),'signal','a6dbb4')

    def sandbag(self,p,width,depth,height,c,rot=0.):
        def point(t,v):
            a=2*pi*v
            f=sin(pi*t)
            radius=.281+.71*min(1.,f*1.884)**.688
            x=width*(t-.5)+.027*cos(a*2.-.61)*(.987-f)
            z=depth*.5*radius*(.79*cos(a)+.213*(1. if cos(a)>0 else -1.)*abs(cos(a))**.58)
            y=height*(.5+.476*radius*(1.08*sin(a)+.169*sin(a*3.)))
            y+=.013*sin(t*6.24+a*1.218)*sin(a)
            return add(p,(cos(rot)*x+sin(rot)*z,y,-sin(rot)*x+cos(rot)*z))
        ring=[0.,.052,.169,.351,.606,.827,.951,1.]
        for l,r in zip(ring,ring[1:]):
            for v,u in pair(10):
                q=[point(l,v),point(r,v),point(r,u),point(l,u)]
                n=unit(cross(sub(q[1],q[0]),sub(q[3],q[0])))
                self.face(q,n,'fabric',tint(c,.825+.152*sin((v+u)*pi)),uv=[(l,v),(r,v),(r,u),(l,u)])
        for d in (0.,1.):
            v=2*d-1.
            self.face([point(d,j*.1) for j in range(10)],(v*cos(rot),0,-v*sin(rot)),'fabric',tint(c,.747),axes=(UP,FWD))
        self.fine=True
        for l,r in zip(ring,ring[1:]):
            self.pipe(point(l,.02),point(r,.02),.008,'fabric',tint(c,1.092),5,cap=False)
        self.fine=False

    def packs(self,s):
        for j in range(4):
            self.sandbag((s*(4.918+.824*j),4.631,-6.714+.038*cos(j)),.925,.434,.334,
                         tint('b29c74',.867+self.rng.random()*.186),.151*sin(j+.45))
            if j==3:continue
            self.sandbag((s*(5.337+.812*j),4.879,-6.687+.061*sin(j*3.85)),.963,.429,.332,
                         tint('978762',.871+self.rng.random()*.222),.17*cos(j+.294))
        self.sandbag((s*4.943,4.64,-6.177),.877,.467,.371,'8b7c57',-.518*s)
        self.sandbag((s*5.008,4.65,-5.782),.961,.476,.342,'baa581',.872*s)
        self.folded_case((s*5.912,4.89,-5.778),1.072,.462,.531,'615d45')
        self.folded_case((s*5.928,5.256,-5.726),.762,.263,.418,MOSS)
        self.fine=True
        self.block((s*6.027,4.911,-5.498),(.373,.11,.021),'fabric',DUST)
        self.fine=False

    def scuff(self):
        self.fine=True
        for i in range(71):
            x=self.rng.uniform(-4.231,4.231)
            z=self.rng.uniform(-5.94,-4.011)
            self.deck_paint(x,4.68,z,self.rng.uniform(.009,.066),self.rng.uniform(.006,.022),
                            tint(IRON,.973+.711*self.rng.random()),self.rng.uniform(-.15,.117))
        # Spent cases collect in the ejection pattern.
        for side in (-1,1):
            for i in range(15):
                x=side*(2.98+self.rng.random()*.911)
                z=-.462+self.rng.random()*.741
                a=self.rng.random()*pi
                p=(x,7.133,z)
                self.pipe(p,add(p,(.046*cos(a),0,.046*sin(a))),.007,'steel',BRASS,5)
        self.fine=False

    def guard(self,s):
        # Rain shelters above both pre-existing guards. The centre of the
        # parapet remains open, with no fabric crossing their field of view.
        x=s*5.853
        self.corrugated((x,9.945,.038),2.746,3.341,-.117,'526762',.216,.044)
        for z in (-1.284,1.246):
            y=9.851+.117*z
            self.block((x,y,z),(2.688,.128,.147),'steel',IRON)
            for a in (-1,1):
                dx=x+a*1.059
                self.block((dx,(y+7.111)*.5,z),(.11,y-7.111,.135),'steel',SEA)
                self.beam((dx,y-.569,z),(dx-.579*a,y-.056,z),.093,.104,'steel',ASH)
                self.block((dx,7.329,z),(.154,.413,.192),'steel',IRON)
                self.block((dx,7.614,z),(.143,.098,.155),'steel',YELLOW)
                self.beam((dx,6.473,.83*z),(dx,7.212,z),.146,.151,'steel',IRON,RIGHT)
            self.rod((x-1.058,y-.336,z),(x+1.061,y-.336,z),.024,ASH)
        for a in (-1,1):
            self.beam((x+a*1.186,9.68,-1.638),(x+a*1.186,10.066,1.751),.111,.103,'steel',ASH,RIGHT)
        self.block((x,9.572,-1.197),(1.154,.161,.173),'steel',IRON)
        self.block((x,9.484,-1.191),(1.086,.057,.127),'neon',WARM)
        dx=x+1.065*s
        self.rod((dx,8.292,-1.196),(dx,8.292,1.207),.026,ASH)
        for j in range(5):
            def at(t,v):
                z=-1.199+2.391*(j+t)*.2
                return (dx+s*(.034*sin((j+t)*1.12)+.091*sin(pi*v)*sin((t+j)*2.575)),8.28+v*(1.297+.121*z),z)
            for u,v in pair(3):
                self.face([at(0.,u),at(0.,v),at(1.,v),at(1.,u)],mul(RIGHT,s),'cloth',
                          '405048' if j!=3 else '495447',uv=[(j*.47,u),(j*.47,v),((j+1)*.47,v),((j+1)*.47,u)])
        self.cable((x-1.068,9.491,1.222),(x+1.063,9.34,1.222),.257,.021,TAR,11)
        self.cage_lamp((x+s*.703,9.487,1.414),.149,WARM,SEA)
        self.pipe((x+s*.683,10.049,1.141),(x+s*.683,10.298,1.141),.114,'steel',TAR,10)
        self.pipe((x+s*.683,10.281,1.141),(x+s*.683,10.59,1.141),.087,'signal','95c994',10)
        self.cable((x+s*.684,10.341,1.182),(x+s*1.118,8.104,1.226),.181,.019,TAR,9,wind=.129)
        self.fine=True
        for a in (-1,1):
            for y in (7.235,7.416):self.bolt((x+a*1.059,y,1.344),.026)
            self.bolt((x+a*1.059,9.972,1.326),.033)
        self.fine=False

    def gun_ledge(self,s):
        # The outpost battery origins are (-40 +/- 8.68, 7.1, -76.34).
        x=s*8.68
        self.block((x,6.991,-1.511),(1.474,.136,.971),'steel',IRON)
        self.pipe((x,7.027,-1.34),(x,7.133,-1.34),.482,'steel',ASH,14)
        for a in (-1,1):
            dx=x+.543*a
            self.beam((dx,6.231,-1.124),(dx,6.92,-1.934),.106,.138,'steel',SEA,RIGHT)
            self.block((dx,6.907,-1.577),(.156,.082,.838),'steel',YELLOW)
        self.cable((x,6.936,-1.886),(s*6.933,6.41,-1.293),.283,.031,TAR,11)
        self.cable((s*5.982,6.881,1.36),(s*8.836,6.231,1.415),.354,.033,TAR,11)

    def entrance(self):
        self.frame((0,4.1,1.424),8.083,1.464,.066,.123,'698582')
        self.block((0,4.934,1.365),(7.983,.152,.218),'steel',ASH)
        self.block((0,3.287,1.368),(7.984,.134,.251),'steel',SEA)
        # Short storm drip to keep the scripted descent clear of the roof.
        self.corrugated((0,5.569,1.441),7.448,.461,.233,'485a57',.267,.043)
        for s in (-1,1):
            x=s*3.492
            self.beam((x,4.887,1.417),(x,5.436,1.627),.085,.094,'steel',ASH,RIGHT)
            self.block((x,5.157,1.432),(.117,.741,.104),'steel',IRON)
            self.cage_lamp((s*2.79,5.164,1.514),.122,WARM,NAVY)
            self.rod((s*2.79,5.312,1.514),(s*2.79,5.554,1.517),.018,ASH)
            self.cable((x,5.427,1.549),(s*.063,5.453,1.541),.287,.019,TAR)
            for j in (-1,1):self.bolt((s*3.882,4.111+j*.597,1.449),.033)
            self.block((s*2.777,2.94,1.366),(1.937,.092,.049),'signal','a2d5b5')
        self.block((-2.017,2.165,1.195),(3.408,.879,.037),'steel','314443')
        self.frame((-2.017,2.165,1.22),3.415,.91,.044,.051,YELLOW)
        self.frame((1.82,1.673,1.253),2.988,1.963,.104,.117,SEA)
        self.block((1.82,1.673,1.249),(2.811,1.797,.136),'steel','3f4b4b')
        for n in range(12):
            self.block((1.839,.899+n*.136,1.359),(2.736,.051,.113),'steel','68756c')
        for j in (-1,1):
            x=-4.38+.417*j
            for y in (.143,1.392,2.827,4.426,6.149,6.913):
                self.rod((x,y,1.146),(x,y,1.729),.053,ASH)
                self.block((x,y,1.716),(.129,.166,.114),'steel',IRON)
                self.bolt((x,y,1.771),.027)
            self.rod((x,7.566,1.741),(x,7.914,1.741),.044,YELLOW)
            self.rod((x,7.914,1.741),(x,7.918,1.179),.044,YELLOW)
            self.rod((x,7.918,1.179),(x,7.114,1.145),.044,YELLOW)
        for j in range(20):
            self.block((-4.38,.237+j*.36,1.739),(.611,.046,.146),'steel','69675e')
        self.cable((-3.813,6.628,1.441),(3.798,6.794,1.438),.676,.042,TAR,19)
        self.cable((-3.813,6.362,1.417),(3.811,6.723,1.429),.569,.025,IRON,14)
        self.block((0,6.626,1.342),(7.558,.128,.194),'steel',SEA)
        for s in (-1,1):
            self.riveted_panel((s*3.426,6.281,1.453),.479,.684,'475357')
            self.block((s*3.431,6.472,1.52),(.284,.082,.037),'signal','a9d9ae')
