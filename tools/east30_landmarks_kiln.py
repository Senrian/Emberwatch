"""The Nanyao wood kiln. Vault, flue, roof and chimney are one firing line."""
from east30_landmarks_base import *
from east29_structures_furnishings import tea_service

FRONT=14.519
FIRE=1.086
SPRING=.764
KILN_LENGTH=28.762
CLIMB=.162
ASH='413f39'
COAL='272522'
CLAY='a8553e'
WORN='986543'
BURNT='6e402f'
REDWOOD='75412c'
TEAK='93643c'
PEACH='e5b37a'
DARK_WOOD='463123'
TILE='5b6364'

class Kiln(Place):
    def __init__(self):super().__init__('kiln')

    def model(self):
        self.yard()
        self.vault()
        self.firebox()
        self.chimney()
        self.shelter()
        self.workshop()
        self.woodpile()
        self.pyrometers()
        self.site_fittings()

    def yard(self):
        self.lod=FAR
        self.box((0.,-.729,0.),(21.483,1.496,41.31),'726354','stone')
        self.box((0.,.027,0.),(21.314,.067,41.063),'a79780','stone')
        self.solid((0.,-.436,.0),(21.482,.993,41.055))
        self.lod=MID
        for side in (-1,1):
            for x in [3.237,8.278]:
                self.box((side*x,.065,2.716),(.217,.026,34.479),ASH,'stone')
            for j in range(18):
                z=19.213-2.189*j
                self.softbox((side*10.14,.229,z),(.708,.41,2.151),.08,'7d7767','stone')
            self.solid((side*10.14,.229,.619),(.693,.394,39.196))
        for i in range(5):
            self.softbox((0,.069,15.417+i*1.081),(5.917,.047,1.049),.012,'877660','stone')
        self.lod=NEAR
        for j in range(36):
            z=15.962-j*.862
            self.patio(3.239,.08,z,.182,.036,COAL)
            self.patio(-3.239,.08,z,.182,.036,COAL)

    def vault(self):
        self.lod=FAR
        # Clay brick barrel over a long uphill retaining wall. A thin
        # buttress ring marks the feed ports of each successive chamber.
        def site(t,angle,thick=.0):
            r=2.613-.487*t+thick
            return (r*cos(angle),SPRING+t*KILN_LENGTH*CLIMB+r*sin(angle),FRONT-t*KILN_LENGTH)
        def profile(u,v,offset,mat,col,closure=False):
            for j in range(20):
                a=j*pi/20;b=(j+1)*pi/20
                normal=unit((cos((a+b)*.5),sin((a+b)*.5),CLIMB*sin((a+b)*.5)))
                q=[site(u,a,offset),site(u,b,offset),site(v,b,offset),site(v,a,offset)]
                uv=[(t*KILN_LENGTH,-h*2.3) for t,h in [(u,a),(u,b),(v,b),(v,a)]]
                self.face(q,normal,mat,col,uv=uv)
                if closure:
                    for t,d in [(u,1),(v,-1)]:
                        self.face([site(t,a),site(t,b),site(t,b,offset),site(t,a,offset)],(0,0,d),mat,col)
        profile(.0,1.,.0,'brick','ac5a3f')
        base_h=SPRING+KILN_LENGTH*CLIMB
        for side in [-1,1]:
            a=pi if side<0 else .0
            q=[(side*2.613,.063,FRONT),site(.0,a),site(1.,a),(side*2.126,.063,FRONT-KILN_LENGTH)]
            self.face(q,(side,0,0),'brick',BURNT,axes=(FWD,UP))
            self.beam(site(0.,a,.081),site(1.,a,.081),.247,.199,'stone','78604e',RIGHT)
        self.face([(-2.126,.053,FRONT-KILN_LENGTH),(2.126,.053,FRONT-KILN_LENGTH),
                   (2.126,base_h,FRONT-KILN_LENGTH),(-2.126,base_h,FRONT-KILN_LENGTH)],
                  (0,0,-1),'brick',BURNT)
        for i in range(20):
            self.face([(0.,base_h,FRONT-KILN_LENGTH),site(1.,pi*i/20),site(1.,pi*(i+1)/20)],
                      (0,0,-1),'brick',BURNT)
        self.solid((0.,1.617,FRONT-.643),(5.047,3.144,1.366))
        for i in range(7):
            t=(i+.5)/7.
            width=5.427-.914*t
            height=3.417+4.111*t
            self.solid((0.,height*.5,FRONT-KILN_LENGTH*t),(width,height,KILN_LENGTH/7.))
        self.lod=MID
        for j in range(13):
            t=(j+.146)/13
            profile(t,t+.008,.124,'stone','8d5844',True)
            if j%2==0:
                for k in range(20):
                    self.beam(site(t+.009,pi*k/20,.033),site(t+.009,pi*(k+1)/20,.033),.051,.062,'steel',ASH,FWD)
        for side in [-1,1]:
            self.lod=MID
            for j in range(11):
                t=(j+.671)/13.
                x=(2.613-.487*t)*side
                y=SPRING+t*KILN_LENGTH*CLIMB
                z=FRONT-KILN_LENGTH*t
                self.set_frame((x,y,z),side*pi*.5)
                self.box((0,-y*.5,.019),(.714,y,.308),'9c5341','brick')
                self.blister(.0,.073,.229,.946,.783,.28,BURNT,'brick')
                self.blister(.0,.036,.258,.872,.672,.09,'512e25','steel')
                self.blister(.0,.026,.286,.661,.49,.043,COAL,'steel')
                self.lod=NEAR
                for k in range(3):
                    self.blister(.0,-.114+k*.137,.312,.59,.109,.101,BRICK if k%2 else BURNT,'stone')
                self.blister(0,.343,.279,.163,.084,.078,'fff4d5','enamel')
                self.lod=MID
                self.set_frame()
        self.lod=NEAR
        # A succession of soot-stained peep tubes on the spine.
        for j in range(8):
            t=.034+.117*j
            p=site(t,pi*.5)
            turning(self,p,[(-.151,.395),(.083,.339),(.09,.249),(.336,.221),(.39,.251),(.422,.226)],
                    'brick',BURNT,12)
            self.pipe(add(p,(0,.418,0)),add(p,(0,.429,0)),.167,'shade',COAL,10)

    def firebox(self):
        self.lod=FAR
        # Front gable and the recessed arched stoke hole.
        for side in [-1,1]:
            self.box((side*(FIRE+2.613)*.5,.407,FRONT-.164),(2.613-FIRE,.721,.332),BURNT,'brick')
            self.softbox((side*2.393,.233,FRONT+.061),(.754,.382,.689),.061,'776963','stone')
        for j in range(28):
            a=j*pi/28;b=(j+1)*pi/28
            def site(t,r,z):return (cos(t)*r,SPRING+sin(t)*r,z)
            self.face([site(a,FIRE,FRONT),site(a,2.613,FRONT),site(b,2.613,FRONT),site(b,FIRE,FRONT)],FWD,'brick',CLAY)
            inward=(-cos((a+b)*.5),-sin((a+b)*.5),0.)
            self.face([site(a,FIRE,FRONT),site(a,FIRE,FRONT-1.397),site(b,FIRE,FRONT-1.397),site(b,FIRE,FRONT)],inward,'stone','492923')
            self.face([(0,SPRING,FRONT-1.293),site(a,FIRE,FRONT-1.293),site(b,FIRE,FRONT-1.293)],FWD,'shade',COAL)
        self.plane(.0,.411,FRONT-1.294,FIRE*2,.777,COAL,'shade')
        self.lod=MID
        for side in (-1,1):
            self.box((side*1.192,.411,FRONT-.584),(.241,.712,1.399),'5b3026','brick')
            for k in range(4):
                self.box((side*1.272,.146+k*.179,FRONT+.079),(.514,.173,.237),tint(CLAY,.687+.317*self.rng.random()),'stone')
        self.box((0.,.159,FRONT-.41),(2.293,.207,1.511),ASH,'stone')
        # Individual chamotte wedge bricks set into a darker second arch.
        for radius,inner,outer,n in [(FIRE,.342,.181,21),(1.43,.204,.087,25),(2.342,.285,.071,39)]:
            for j in range(n):
                a=(j+.027)*pi/n;b=(j+.974)*pi/n
                r=radius+inner
                c=tint(CLAY,.72+.423*self.rng.random())
                h=FRONT+outer+self.rng.random()*.024
                self.face([site(a,radius,h),site(a,r,h),site(b,r,h),site(b,radius,h)],FWD,'stone',c)
                for t,sign in [(a,-1.),(b,1.)]:
                    self.face([site(t,r,h),site(t,radius,h),site(t,radius,FRONT),site(t,r,FRONT)],
                              (-sin(t)*sign,cos(t)*sign,0),'stone',tint(c,.717))
                for t,sign in [(radius,-1.),(r,1.)]:
                    self.face([site(a,t,h),site(b,t,h),site(b,t,FRONT),site(a,t,FRONT)],
                              (sign*cos(a),sign*sin(a),0),'stone',tint(c,.686))
        self.lod=NEAR
        self.blister(1.932,1.246,FRONT+.114,.627,.582,.116,COAL)
        self.blister(1.932,1.247,FRONT+.132,.579,.533,.026,'b48448')
        self.disc(1.931,1.269,FRONT+.159,.214,INK,'steel',19)
        self.disc(1.931,1.269,FRONT+.168,.181,'eadbb8','paper',24)
        for j in range(19):
            a=pi*(.764+1.473*j/18)
            self.rod((1.931+.122*sin(a),1.269-.122*cos(a),FRONT+.173),
                     (1.931+.159*sin(a),1.269-.159*cos(a),FRONT+.173),.007,COAL,'steel',4)
        self.beam((1.916,1.247,FRONT+.181),(2.059,1.337,FRONT+.181),.017,.012,'steel',RED)
        self.disc(1.931,1.269,FRONT+.194,.031,INK,'steel',9)
        self.blister(-1.982,1.318,FRONT+.113,.627,.462,.134,INK)
        self.blister(-1.982,1.319,FRONT+.134,.578,.416,.027,BURNT)
        # Three layers of charred wood, embers and flames in metres.
        for j in range(26):
            z=FRONT-1.121+(j//13)*.546
            xx=-.839+j%13*.137
            h=.267+.083*self.rng.random()
            self.pipe((xx,h,z),(xx+self.rng.uniform(-.158,.158),h+.081,z+.707),.078,'wood',COAL,7,.061)
        for i in range(3):
            self.beam((-.908,.201+.119*i,FRONT-.212),(.81,.264+.109*i,FRONT-.426),.093,.108,'wood','37261e')
        for j in range(51):
            x=self.rng.uniform(-.87,.87)
            z=FRONT-self.rng.uniform(.143,1.118)
            self.rod((x,.369,z),(x+.073,.426,z+.053),.027,'ef713c','lamp',5,True)
        for i in range(3):
            z=FRONT-.159-.307*i
            p=[(-1.023,.284,z),(1.023,.284,z),(1.023,1.819,z),(-1.023,1.819,z)]
            self.glazed(p,[FWD]*4,[(0.,0.),(1.,0.),(1.,1.),(0.,1.)],i)


    def chimney(self):
        self.lod=FAR
        z=-16.906
        self.box((0.,3.019,-14.942),(3.332,5.981,2.941),CLAY,'brick',True)
        self.box((0.,3.711,z),(4.194,7.306,3.641),BURNT,'brick',True)
        self.box((0.,7.378,z),(4.444,.416,3.881),'706256','stone')
        profile=[(7.449,1.754),(7.834,1.662),(8.04,1.478),(16.362,1.058),
                 (16.492,1.127),(16.667,1.129),(16.719,1.246),(17.144,1.228)]
        for (h,r),(top,r2) in zip(profile,profile[1:]):
            for u,v in pair(28):
                coords=[(u,h,r),(v,h,r),(v,top,r2),(u,top,r2)]
                q=[radial_point((0.,y,z),s,t*TAU) for t,y,s in coords]
                normals=[unit(add(radial(TAU*t),(0.,.043,0.))) for t,y,s in coords]
                self.face(q,normals,'brick',CLAY,uv=[(t*TAU*1.334,-y) for t,y,s in coords])
        self.halo((0.,17.144,z),.926,1.229,ASH,'stone',28)
        self.arc((0.,0.,z),.925,15.14,17.144,'shade',COAL,24,inner=True)
        self.lod=MID
        for h in [8.186,10.221,13.214,15.867,16.796]:
            r=1.477-.051*(h-8.04)+(.276 if h>16.5 else 0.)
            self.cornice((0.,h,z),r+.047,.09,.132,ASH,'steel',26)
        for side in (-1,1):
            self.box((side*2.11,1.093,z),(.311,2.119,3.959),ASH,'stone')
            self.box((side*1.167,4.377,z-1.837),(.464,5.839,.321),'94492d','brick')
        self.lod=NEAR
        for side in [-1.,1.]:
            self.rod((side*.287,1.337,z-2.126),(side*.287,15.852,z-2.126),.043,CHAR)
            for i in range(6):
                h=1.444+i*2.489
                r=1.874 if h<7.39 else 1.477-.051*(h-8.04)
                self.rod((side*.287,h,z-r+.106),(side*.287,h,z-2.173),.037,ALU)
        for i in range(42):
            h=1.389+i*.342
            self.rod((-.294,h,z-2.13),(.294,h,z-2.13),.022,SLATE)
        for i in range(8):
            h=4.424+i*1.488
            self.tube([radial_point((0.,h,z-2.216),.511,pi*(.393+j*1.214/11))for j in range(12)],.023,STEEL,'steel',6)
        self.rod((0.,4.421,z-2.727),(0.,14.853,z-2.727),.02,SLATE)
        self.solid((0.,1.951,z-2.038),(.613,1.49,.429))

    def shelter(self):
        # The roof climbs with the kiln. Members laid out in true oblique
        # length bridge each pair of footings. The eave lifts at each end.
        def h(z):return 6.351+(17.611-z)*CLIMB
        def roof(side,s,z):
            upturn=.303*pow(abs((z-1.926)/16.483),16)*s**3
            return (side*6.418*s,h(z)-s*2.201+.194*s**3+upturn,z)
        pitch=3.762
        x=5.067
        self.lod=FAR
        for i in range(9):
            z=17.311-i*pitch
            y=h(z)-1.977
            self.box((0.,y,z),(10.869,.307,.331),REDWOOD,'wood')
            self.box((0.,h(z)-1.114,z),(5.617,.273,.264),TEAK,'wood')
            self.box((0.,h(z)-.646,z),(.266,1.223,.271),REDWOOD,'wood')
            for side in (-1,1):
                xx=x*side
                self.pipe((xx,.179,z),(xx,y+.271,z),.199,'wood',REDWOOD,10,.169)
                self.solid((xx,y*.5,z),(.407,y,.401))
                self.beam((side*.011,h(z)-.308,z),add(roof(side,.977,z),(0,-.313,0)),.229,.217,'wood',TEAK,FWD)
                self.lod=MID
                self.softbox((xx,.264,z),(.596,.422,.588),.072,'6f6353','stone')
                self.pipe((xx,.417,z),(xx,.696,z),.29,'stone',ASH,12,.229)
                self.beam((xx,y-1.279,z),(side*3.787,y-.126,z),.161,.191,'wood',TEAK,FWD)
                if i<8:self.beam((xx,y-1.166,z),(xx,y+.151,z-1.134),.151,.149,'wood',TEAK,RIGHT)
                if i>0:self.beam((xx,y-1.141,z),(xx,y-.147,z+1.177),.148,.147,'wood',TEAK,RIGHT)
                self.box((xx,y-.206,z),(.657,.164,.424),TEAK,'wood')
                self.box((xx,y-.387,z),(.511,.231,.414),DARK_WOOD,'wood')
                for hh in [.777,y-.687]:
                    self.pipe((xx,hh,z),(xx,hh+.078,z),.213,'steel',COAL,10)
                self.lod=FAR
        for side in [-1,1]:
            for u,v in pair(7):
                for k in range(16):
                    z=18.421-2.061*k
                    z1=z-2.061
                    q=[roof(side,u,z),roof(side,v,z),roof(side,v,z1),roof(side,u,z1)]
                    n=unit((side*(.344-u*u*.093),1.,.163))
                    uv=[(zz+s*.071,s*6.768)for s,zz in [(u,z),(v,z),(v,z1),(u,z1)]]
                    self.face(q,n,'roof',TILE,uv=uv)
                    self.face([sub(p,(0,.119,0))for p in q],mul(n,-1),'wood','765235',uv=uv)
                    if k==0 or k==15:
                        edge=z if k==0 else z1
                        a=roof(side,u,edge)
                        b=roof(side,v,edge)
                        self.beam(add(a,(0,-.044,0)),add(b,(0,-.044,0)),.204,.296,'wood',DARK_WOOD,FWD)
                        self.rod(add(a,(0,.114,0)),add(b,(0,.114,0)),.117,TILE,'stone',9)
                    if v==1.:
                        a=roof(side,1.,z);b=roof(side,1.,z1)
                        self.beam(add(a,(0,-.112,0)),add(b,(0,-.112,0)),.24,.141,'wood',DARK_WOOD,RIGHT)
            self.lod=MID
            for j in range(6):
                t=(j+1)/6.3
                self.rod(add(roof(side,t,18.312),(0,-.434,0)),add(roof(side,t,-14.56),(0,-.433,0)),.119,REDWOOD,'wood',8)
            for k in range(32):
                z=18.218-k*1.037
                for a,b in pair(2):
                    self.beam(add(roof(side,a,z),(0,-.243,0)),add(roof(side,b,z),(0,-.242,0)),.101,.119,'wood',TEAK,FWD)
            self.lod=NEAR
            # Compact half-round cap tiles return around the outer fascia.
            for i in range(153):
                z=18.312-i*.214
                q=roof(side,1.,z)
                self.rod(add(q,(side*.119,-.026,0)),add(q,(-side*.38,.057,0)),.083,
                         tint(TILE,.731+self.rng.random()*.417),'stone',7,True)
            for i in range(14):
                t=(i+1)/15.1
                self.rod(add(roof(side,t,18.331),(0,-.16,.008)),add(roof(side,t,17.311),(0,-.21,0)),.073,REDWOOD,'wood',6)
            self.lod=FAR
        self.rod((0.,h(18.543)+.034,18.543),(0.,h(-14.647)+.035,-14.647),.247,'634e40','stone',12,True)
        self.lod=MID
        for i in range(47):
            z=18.438-i*.708
            self.rod((0.,h(z)+.034,z),(0.,h(z-.069)+.035,z-.069),.269,ASH,'stone',10,True)
        self.box((0.,3.413,17.577),(6.783,1.098,.311),DARK_WOOD,'wood')
        self.blister(.0,3.416,17.793,6.461,.868,.092,'632e20','wood')
        self.rail((0.,3.415,17.801),6.494,.927,.051,.052,'bb8852')
        for side in (-1,1):
            self.box((side*2.718,4.011,17.433),(.166,.66,.174),ASH,'steel')
            p=(side*4.127,3.117,17.551)
            self.rod(add(p,(0,.43,0)),add(p,(0,1.273,0)),.023,INK)
            turning(self,p,[(-.426,.166),(-.369,.257),(-.193,.344),(.0,.364),(.21,.342),(.36,.252),(.43,.164)],
                    'lamp','ecab5c',17)
            for hh in [-.48,.41]:
                self.pipe(add(p,(0,hh,0)),add(p,(0,hh+.102,0)),.184,'steel',DARK_WOOD,14)
            self.lod=NEAR
            for k in range(12):
                a=k*TAU/12.
                self.tube([radial_point(p,.198+.19*sin(j*pi/8),a,.422-j*.106)for j in range(9)],.008,BURNT,'steel',4)
            for j in range(7):
                self.rod(add(p,(0,-.473,0)),radial_point(p,.076,j*TAU/7,-.791),.015,CINNABAR,'cloth',5)
            self.lod=MID


    def workshop(self):
        self.lod=MID
        # A lean-to for wedging, throwing and shelving new pots.
        for side in [-1,1]:
            x=side*9.263
            for z in [4.807,9.036,13.266]:
                self.pipe((x,.089,z),(x,3.418,z),.167,'wood',TEAK,10,.139)
                self.softbox((x,.216,z),(.437,.314,.473),.058,ASH,'stone')
                self.solid((x,1.729,z),(.354,3.283,.347))
                self.beam((x,3.248,z),(side*5.113,4.163,z),.188,.151,'wood',REDWOOD,FWD)
                self.beam((x,2.56,z),(x-side*.712,3.311,z),.096,.109,'wood',TEAK,FWD)
            for xx in [5.961,9.403]:
                y=3.329+(9.403-xx)*.223
                self.rod((xx*side,y,4.214),(xx*side,y,13.741),.103,TEAK,'wood',8)
            a=side*5.993;b=side*9.824
            q=[(a,4.246,4.116),(a,4.246,13.719),(b,3.367,13.719),(b,3.367,4.116)]
            n=unit((side*.231,1.,.0))
            self.face(q,n,'roof','63584b',uv=[(0.,0.),(9.6,0.),(9.6,3.93),(0.,3.93)])
            self.face([sub(p,(0,.062,0))for p in q],mul(n,-1),'wood','795435')
            self.beam((b,3.334,4.116),(b,3.334,13.719),.161,.102,'wood',DARK_WOOD,RIGHT)
            for z in [4.114,13.724]:self.rod((a,4.208,z),(b,3.321,z),.084,TILE,'stone',9)
        x=4.424;z=12.653
        self.softbox((x,.904,z),(2.421,.131,.879),.039,TEAK,'wood')
        self.solid((x,.527,z),(2.416,.919,.876))
        for s in (-1,1):
            self.box((x+s*1.032,.45,z),(.118,.794,.707),DARK_WOOD,'wood')
        self.box((x,.341,z),(2.206,.103,.447),DARK_WOOD,'wood')
        self.lod=NEAR
        self.blister(x-.264,.74,z+.427,1.312,.287,.066,DARK_WOOD,'wood')
        self.blister(x-.264,.736,z+.434,1.28,.244,.027,ASH,'steel')
        for j in range(4):
            y=.98
            xx=3.747+j*.438
            self.clay((xx,y,z-.181),j,.559)
            self.patio(xx,y-.006,z+.311,.243,.083,'eee4bf','paper')
        self.lod=MID
        # Low wheel and an unfired wide-mouthed jug.
        x=7.606;z=11.314
        self.solid((x,.557,z),(1.142,.982,1.064))
        turning(self,(x,.07,z),[(0,.551),(.047,.592),(.14,.576),(.164,.463),(.393,.437),
                                 (.419,.461),(.477,.432),(.50,.56),(.66,.611),(.686,.637)],
                'steel','487276',18)
        self.pipe((x,.753,z),(x,.816,z),.543,'steel',ASH,22)
        self.pipe((x,.816,z),(x,.856,z),.446,'steel','92836a',20)
        self.lod=NEAR
        self.clay((x,.857,z),1,1.027)
        for r in [.299,.347,.404]:self.halo((x,.861,z),r,r+.007,WORN,'stone',23)
        self.softbox((x+.522,.093,z+.481),(.193,.076,.307),.034,INK)
        self.tube([(x+.378,.171,z),(x+.542,.137,z+.151),(x+.529,.115,z+.479)],.017,CHAR,'steel',5)
        self.lod=MID
        self.softbox((7.624,.521,7.147),(2.837,.827,.961),.061,REDWOOD,'wood')
        self.solid((7.624,.557,7.147),(2.841,.887,.976))
        self.lod=NEAR
        tea_service(self,7.479,.936,7.197)
        self.softbox((8.59,.973,7.133),(.531,.093,.434),.034,'cec19d','paper')
        self.patio(8.591,1.023,7.133,.487,.426,BURNT,'paper')
        self.softbox((6.498,1.134,7.131),(.352,.404,.476),.036,'bc9a62','wood')
        self.pipe((6.502,1.306,7.136),(6.502,1.446,7.136),.071,'porcelain',CREAM,11)
        self.pipe((7.244,.089,9.132),(7.244,.54,9.132),.188,'wood',DARK_WOOD,10,.151)
        self.pipe((7.244,.526,9.132),(7.244,.614,9.132),.309,'wood',WORN,14)
        self.solid((7.244,.321,9.132),(.508,.489,.508))
        self.lod=MID
        for x in (5.974,8.798):
            self.box((x,1.39,4.769),(.136,2.631,.771),TEAK,'wood')
        self.solid((7.389,1.387,4.769),(2.986,2.673,.819))
        for i in range(3):
            y=.414+i*.806
            self.box((7.39,y,4.743),(3.217,.122,.736),TEAK,'wood')
            self.lod=NEAR
            for k in range(4):
                self.clay((6.394+k*.659,y+.066,4.759+self.rng.uniform(-.089,.089)),(k+2*i)%4,self.rng.uniform(.727,.916))
            self.lod=MID

    def clay(self,p,kind,s):
        profiles=[
            [(0,.186),(.046,.191),(.081,.17),(.211,.251),(.315,.24),(.493,.148),(.587,.093),(.627,.119)],
            [(0,.161),(.061,.167),(.173,.211),(.391,.251),(.496,.212),(.571,.183),(.623,.227)],
            [(0,.19),(.057,.188),(.138,.149),(.417,.187),(.512,.17),(.64,.081),(.693,.091)],
            [(0,.123),(.031,.159),(.096,.228),(.19,.271),(.259,.302),(.278,.297)]]
        profile=profiles[kind]
        h,r=profile[-1]
        colour=['ba7148','bf7144','9f6241','bd8c65'][kind]
        turning(self,p,[(a*s,b*s)for a,b in profile],'stone',colour,17,lid=False)
        self.halo(add(p,(0,h*s,0)),r*s*.84,r*s,'cb9569','stone',17)
        self.arc(p,r*s*.84,(h-.154)*s,h*s,'stone','73432e',17,inner=True)
        self.pipe(add(p,(0,(h-.167)*s,0)),add(p,(0,(h-.154)*s,0)),r*s*.84,'shade',DARK_WOOD,15)

    def woodpile(self):
        self.lod=MID
        for n in range(3):
            x=-7.276;z=5.431+3.166*n
            width=3.241-.136*n
            self.box((x,.186,z),(width,.214,1.741),DARK_WOOD,'wood')
            self.solid((x,.928,z),(width,1.729,1.973))
            for side in (-1,1):
                self.box((x+side*width*.485,1.013,z),(.101,1.811,1.699),TEAK,'wood')
            self.box((x,.884,z),(width-.169,1.201,1.497),DARK_WOOD,'wood')
            self.lod=NEAR
            for j in range(5+n):
                count=10-j//2
                for k in range(count):
                    u=(k-(count-1)*.5)*.28
                    y=.433+j*.224
                    end=(x+u+self.rng.uniform(-.039,.039),y+self.rng.uniform(-.021,.03),z+self.rng.uniform(.861,1.11))
                    start=(x+u,y,z-self.rng.uniform(.837,1.073))
                    radius=self.rng.uniform(.106,.157)
                    self.pipe(start,end,radius,'wood',tint(TEAK,self.rng.uniform(.47,.963)),7,radius*.944)
                    self.disc(end[0],end[1],end[2]+.012,radius*.819,tint(OAK,self.rng.uniform(.691,1.174)),'wood',7)
                    if n==2:
                        self.disc(end[0]-.009,end[1]+.013,end[2]+.018,radius*.461,'9e7250','wood',9)
                        self.disc(end[0]-.007,end[1]+.017,end[2]+.021,radius*.387,'b28557','wood',8)
                        self.rod((end[0]-.052,end[1]-.052,end[2]+.025),
                                 (end[0]+.009,end[1]+.008,end[2]+.026),.008,DARK_WOOD,'wood',4)
            self.lod=MID
        # Two stuffed baskets, a charcoal rake and a fire shovel.
        self.lod=NEAR
        for x,z in [(-5.996,14.327),(-4.209,13.128)]:
            p=(x,.071,z)
            turning(self,p,[(0,.352),(.061,.364),(.571,.491),(.647,.514)],'rattan',WORN,15,lid=False)
            self.pipe((x,.649,z),(x,.683,z),.477,'shade',ASH,16)
            self.halo((x,.718,z),.46,.517,TEAK,'wood',16)
            self.solid((x,.389,z),(.874,.667,.867))
            for i in range(14):
                t=i*TAU/14
                self.rod(radial_point(p,.357,t),radial_point(p,.521,t,.647),.016,TEAK,'wood',5)
            for i in range(13):
                t=i*2.397
                r=.102+.219*(i/12)**.622
                q=radial_point(p,r,t,.782+self.rng.random()*.491)
                start=radial_point(p,r*.791,t+.116,.507)
                q=add(q,(.116*sin(i*2.418),0.,-.112*cos(i*1.728)))
                self.beam(start,q,.148,.11,'wood',tint(TEAK,self.rng.uniform(.636,1.04)))
                self.pipe(q,add(q,mul(unit(sub(q,start)),.008)),.052,'wood',tint(OAK,self.rng.uniform(.761,1.064)),6)
                if i%3==0:self.rod(add(start,(0,.071,.084)),add(q,(-.014,-.061,.074)),.022,DARK_WOOD,'wood',5)
        for i in range(2):
            x=-3.225-.433*i
            p=(x,.183,14.815)
            self.rod(p,(-2.039-.016*i,1.819+.432*i,14.518),.033,TEAK,'wood',9,True)
            if i==0:
                self.softbox((x,.189,14.837),(.314,.249,.062),.017,ASH)
            else:
                self.box((x,.177,14.847),(.448,.059,.061),INK,'steel')
                for j in range(6):
                    xx=x+(j-2.5)*.074
                    self.rod((xx,.176,14.842),(xx,.071,14.922),.018,SLATE)

    def pyrometers(self):
        # Pyrometer readout enclosure and annotated firing log.
        self.lod=MID
        self.box((3.719,.688,7.329),(.137,1.26,.162),SLATE,'steel',True)
        self.softbox((3.719,1.618,7.329),(1.691,1.166,.214),.074,TEAK,'wood')
        self.blister(3.719,1.618,7.461,1.537,1.033,.058,'eee1bf','paper')
        self.solid((3.719,1.619,7.34),(1.671,1.149,.241))
        self.lod=NEAR
        for j in range(3):
            self.plane(3.719,1.369+j*.168,7.478,1.341,.012,BURNT,'paper')
        self.blister(-4.727,1.529,8.978,.471,.731,.438,ASH)
        self.blister(-4.727,1.546,8.994,.437,.673,.061,ALU)
        for i in range(3):self.blister(-4.727,1.367+i*.17,9.011,.311,.124,.029,INK)
        self.pipe((-5.445,.168,9.611),(-5.445,.694,9.611),.131,'steel',RED,14,.128)
        self.pipe((-5.445,.694,9.611),(-5.445,.817,9.611),.128,'steel',RED,14,.059)
        self.pipe((-5.445,.767,9.611),(-5.445,.859,9.611),.051,'steel',GOLD,9)
        self.rod((-5.445,.847,9.611),(-5.279,.883,9.611),.022,CHAR)
        self.tube([(-5.445,.827,9.611),(-5.58,.844,9.611),(-5.63,.689,9.611),(-5.627,.413,9.62)],.017,INK,'steel',6)


    def site_fittings(self):
        # A hand-beaten fire grate conceals the lower flame contour.
        self.lod=NEAR
        self.box((0.,.317,14.667),(2.094,.176,.139),ASH,'steel')
        self.box((0.,.379,14.724),(2.097,.063,.119),COAL,'steel')
        for j in range(11):
            x=(j-5)*.181
            self.box((x,.333,14.752),(.118,.054,.068),COAL,'steel')
            if j%2==0:self.rod((x,.369,14.726),(x,.537,14.671),.025,ASH,'steel',6,True)
        for x in (-1.693,1.693):
            for y in [.297,.917,1.708]:
                self.disc(x,y,FRONT+.039,.031,COAL,'steel',8)
        for side in (-1.,1.):
            # Suspended metal shades over both aisles.
            for i in range(4):
                z=10.22-6.679*i
                p=(side*4.116,2.762,z)
                self.rod(p,(side*4.116,4.958+CLIMB*(17.311-z),z),.021,INK)
                turning(self,p,[(-.018,.254),(.026,.24),(.193,.119),(.224,.076),(.287,.061)],
                        'steel',ASH,12)
                self.pipe(add(p,(0,-.041,0)),add(p,(0,-.016,0)),.216,'lamp','ffd7a4',13)
                self.pipe(add(p,(0,-.117,0)),p,.076,'bulb',WARM,9,.05)
            # An angled truss connection and shoulder on the front posts.
            self.beam((side*4.787,3.471,17.27),(side*3.953,4.019,17.27),.116,.146,'wood',WORN,FWD)
            self.blister(side*5.067,1.933,17.553,.292,.673,.127,DARK_WOOD,'wood')
            self.blister(side*5.067,1.933,17.565,.261,.647,.084,'ac5b3a','wood')
            for j in [-1,1]:self.disc(side*5.067,1.931+.264*j,17.58,.023,BRONZE)
        self.lod=MID
        for side in (-1.,1.):
            self.rod((side*4.116,5.67,13.033),(side*4.116,9.669,-11.59),.051,DARK_WOOD,'wood',7)
