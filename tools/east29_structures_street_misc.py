"""Daily life in side streets and on terraces."""
from east29_structures_street_base import *

class Daily(Fixture):
    def laundry(self):
        self.solid((0,.912,0),(2.671,1.819,.469))
        self.lod=FAR
        for s in (-1,1):
            x=s*1.301
            self.pipe((x,.116,.0),(x,1.421,.0),.034,'steel',ALU,8)
            self.pipe((x,1.383,.0),(x,1.984,.0),.026,'steel',HUB,8)
            self.pipe((x,.046,-.469),(x,.046,.469),.041,'steel',ALU,8)
            self.box((x,1.951,0),(.073,.062,.661),HUB,'steel')
            for d in (-1,1):
                self.rod((x,.282,.0),(x,.068,d*.363),.019,TRIM)
                self.box((x,.034,d*.441),(.117,.069,.108),TRIM,'steel')
            self.pipe((-1.42,1.96,s*.242),(1.42,1.96,s*.242),.026,'steel',ALU,8)
            self.lod=MID
            self.pipe((x,.031,.0),(x,.173,.0),.06,'steel',TRIM,7)
            self.pipe((x,1.321,.0),(x,1.408,.0),.052,'paintwork',PAINT,7)
            for d in (-1,1):
                self.pipe((x,1.962,d*.242),(s*1.449,1.962,d*.242),.038,'paintwork',PAINT,7)
            self.lod=FAR
        self.rod((-1.299,.317,.0),(1.299,.317,.0),.021,ALU)
        # Slung bath towels and a quilt airing on the back rail.
        for j,(x,w,length_,tone) in enumerate([(-.724,.827,1.19,'d4be91'),(.15,.682,.937,'9c775e'),(.827,.521,1.138,'81918a')]):
            self.lod=MID
            def q(t,u):
                return (x+(t-.5)*w+.036*u*sin(.64*j+3.*u),
                        1.977-length_*u+.009*u*sin(2.711+j+12.*t),
                        -.213+.042*sin(16.33*t+.31*u)*u+.039*u*u)
            for u,v in zip((.0,.23,.55,.816,.849,.941,.974),(.23,.55,.816,.849,.941,.974,1.)):
                for l,r in pair(16):
                    self.drape(q,l,r,u,v,CREAM if u in (.816,.941) else tone)
            for s in (-1,1):self.box((x+s*.39*w,1.962,-.231),(.029,.122,.063),OAK,'wood')
        for j,x in enumerate((-1.004,-.339,.303,.977)):
            self.lod=MID
            # Tailored sleeves taper from shoulder to cuff. The lower part
            # of each garment drifts out from the rail in a light breeze.
            y=1.803-.021*(j%2)
            d=.224
            c=['859dae','ccbda5','ac7262','50627c'][j]
            self.curve([(x,1.747,d),(x,1.915,d),(x,1.991,d+.026),
                        (x,2.013,d-.008),(x,1.981,d-.033),(x,1.929,d-.037)],.008,CHAR,'steel',5)
            for side in (-1,1):
                self.rod((x,1.869,d),(x+side*.213,y-.019,d),.011,HUB,'steel',5)
            self.rod((x-.212,y-.021,d-.012),(x+.213,y-.021,d-.012),.009,HUB,'steel',5)
            def point(t,u):
                k=t-.5
                w=.389+.044*sin(u*4.53)+.027*sin(j)
                collar=max(.0,1.-(k/.216)**2)
                yy=y-u*(.68+.031*j)+(.027-.117*k*k-.067*collar)*(1.-u)**4
                z=d+(.011+.021*u)*sin(t*14.23+.421*u+j)+.069*u*u
                return (x+k*w+.037*u*sin(j),yy,z)
            if j!=3:
                rows=[.0,.139,.298,.462,.505,.617,.66,.771,.814,.972,1.]
                for u,v in zip(rows,rows[1:]):
                    for l,r in pair(12):
                        striped=j==1 and u in (.462,.617,.771)
                        tone='a57766' if striped else (tint(c,.878) if u==.972 else c)
                        self.drape(point,l,r,u,v,tone)
                for s in (-1,1):
                    def sleeve(t,u):
                        seam=point((s+1)*.5,.298*t)
                        cuff=(x+s*(.319-.069*t),y-.259-.045*t,d-.006*t)
                        q=mid(seam,cuff,u)
                        return add(q,(s*.022*sin(pi*u),.026*sin(pi*u),.023*u*sin(pi*t)))
                    for v0,v1 in ((.0,.375),(.375,.704),(.704,.911),(.911,1.)):
                        for t0,t1 in pair(4):
                            self.drape(sleeve,t0,t1,v0,v1,tint(c,.826 if v0==.911 else .938))
                self.lod=NEAR
                trim=tint(c,.687)
                for u in range(6):
                    self.drape(point,.25+u/12.,.25+(u+1)/12.,.0,.036,trim,.004)
                if j!=1:
                    for l,r in pair(3):
                        self.drape(point,.636+.195*l,.636+.195*r,.219,.391,tint(c,.911),.009)
                        self.drape(point,.636+.195*l,.636+.195*r,.219,.247,tint(c,1.123),.012)
                if j==0:
                    for t,u in pair(8):self.drape(point,.469,.535,t,u,tint(c,.917),.007)
                    for k in range(6):
                        p=point(.5,.167+k*.136)
                        self.disc(p[0],p[1],p[2]+.015,.009,WHITE,'paper',7)
            else:
                for s in (-1,1):
                    def leg(t,v):
                        return (x+s*(.092+.057*v)+(.202-.041*v)*(t-.5),
                                y-.984*v,d+.021*sin(10.31*t+v)+.062*v*v)
                    for k,h in zip((.0,.183,.4,.633,.806,.954),(.183,.4,.633,.806,.954,1.)):
                        for l,r in pair(9):
                            self.drape(leg,l,r,k,h,'364258' if k==.954 else c)
                        hem=.054 if s<0 else .914
                        self.drape(leg,hem,hem+.027,k,h,'c89461',.002)
                self.box((x,y-.086,d),(.411,.171,.082),c,'woven')
                self.box((x,y-.031,d),(.416,.062,.092),'344358','woven')

    def recycling(self):
        self.solid((0,.606,.0),(3.57,1.219,1.011))
        self.lod=FAR
        self.box((.0,.038,.0),(3.787,.076,1.273),SLATE,'stone')
        self.box((.0,1.284,-.518),(3.623,2.487,.082),'386859','steel')
        self.box((0,2.339,.597),(3.724,.287,.122),'2e6c55','steel')
        for s in (-1,1):self.box((s*1.791,1.241,.001),(.071,2.367,1.136),'53806d','steel')
        self.beam((.0,2.651,-.617),(.0,2.49,.618),.106,3.838,'steel','537765',RIGHT)
        for index,c in enumerate(('347261','316891','a44537','596764')):
            x=(index-1.5)*.851
            self.lod=FAR
            bottom=.187;top=1.113
            def q(s,t,u):
                return (x+s*(.331+.039*u),bottom+u*(top-bottom),.014+t*(.339+.056*u))
            for sign in (-1,1):
                self.face([q(sign,-1,0),q(sign,1,0),q(sign,1,1),q(sign,-1,1)],mul(RIGHT,sign),'steel',c)
                self.face([q(-1,sign,0),q(1,sign,0),q(1,sign,1),q(-1,sign,1)],mul(FWD,sign),'steel',c)
            self.softbox((x,1.148,.016),(.78,.113,.867),.049,tint(c,1.157))
            self.lod=MID
            for s in (-1,1):
                self.pipe((x+s*.267,.191,-.251),(x+s*.357,.191,-.251),.106,'steel',RUBBER,9)
                self.box((x+s*.309,.621,.343),(.042,.822,.087),tint(c,.742),'steel')
            self.box((x,1.219,.334),(.269,.042,.081),TRIM,'steel')
            self.box((x,.198,.401),(.337,.056,.101),GREY,'steel')
            self.blister(x,.801,.407,.416,.358,.04,'d9dbc6')
            # Four coloured panels use distinct waste stream symbols.
            if index==0:
                for s in (-1,1):
                    self.face([(x,.757,.413),(x+.017*s,.879,.413),(x+.118*s,.92,.413),(x+.086*s,.819,.413)],
                              FWD,'paper',c)
                self.plane(x,.751,.414,.019,.091,c,'paper')
            elif index==1:
                for j in range(3):
                    a=2*pi*j/3.
                    ox=x+.096*sin(a);oy=.814+.096*cos(a)
                    self.slot((ox,oy,.414),(.156,.037,.009),c,'paper',-a)
                    self.face([(ox+.047*cos(a),oy-.047*sin(a),.42),(ox+.113*cos(a),oy-.113*sin(a),.42),
                               (ox+.063*cos(a)+.049*sin(a),oy-.063*sin(a)+.049*cos(a),.42)],FWD,'paper',c)
            elif index==2:
                self.slot((x,.841,.413),(.181,.181,.009),c,'paper',pi*.25)
                self.plane(x,.853,.423,.021,.087,WHITE,'paper')
                self.plane(x,.786,.423,.019,.021,WHITE,'paper')
            else:
                self.plane(x,.799,.416,.134,.141,c,'paper')
                self.plane(x,.894,.416,.196,.023,c,'paper')
                self.plane(x,.917,.416,.072,.034,c,'paper')
            self.lod=NEAR
            for s in (-1,1):
                self.box((x+s*.214,1.224,-.277),(.044,.051,.189),tint(c,1.047),'steel')
            self.rod((x-.241,1.241,-.348),(x+.241,1.241,-.348),.019,RUBBER)
            self.box((x,1.579,-.448),(.756,.526,.066),'d2d2b8','paper')
            self.box((x,1.733,-.408),(.673,.102,.031),c,'steel')
            for j in range(3):self.plane(x,1.411+.076*j,-.396,.513-.063*j,.021,TRIM)
        self.blister(0,2.251,.681,3.512,.042,.031,WARM,'lamp')


    def bottles(self):
        self.solid((-.128,.403,.042),(1.528,.798,1.018))
        self.lod=FAR
        self.crate((-.386,.009,.183),.831,.587,.326,'8a4832')
        self.crate((.411,.011,.024),.651,.704,.341,'5f7963')
        self.box((-.404,.369,-.344),(.878,.689,.393),'a38655','paper')
        self.lod=MID
        for s in (-1,1):
            self.box((-.41+s*.231,.368,-.343),(.072,.704,.414),'ceb07d','paper')
        self.box((-.404,.724,-.344),(.917,.049,.417),'71543b','paper')
        self.box((-.404,.756,-.344),(.869,.025,.403),'a48b64','paper')
        for j in range(4):
            for k in range(3):
                p=(-.644+.17*j,.072,.019+.167*k)
                lift=.047*sin(j*3.19+k)
                c=['38513a','70432c','497350'][int(j+k)%3]
                turning(self,p,[(0,.062),(.262+lift,.062),(.316+lift,.033),(.396+lift,.026),
                               (.402+lift,.032),(.413+lift,.032)],'porcelain',c,9)
                self.lod=NEAR
                self.pipe(add(p,(0,.114,0)),add(p,(0,.222,0)),.064,'paper',CREAM,9,cap=False)
                self.pipe(add(p,(0,.398+lift,0)),add(p,(0,.417+lift,0)),.032,'steel',GOLD if j%2 else RED,8)
                self.lod=MID
        # Two returned water cooler bottles with ribbed moulding.
        for i in range(2):
            p=(.282+.248*i,.081,-.088+.207*i)
            turning(self,p,[(.0,.122),(.261,.126),(.287,.139),(.326,.137),(.339,.121),
                           (.429,.124),(.451,.139),(.489,.136),(.554,.085),(.568,.047),(.626,.043)],'porcelain','6d9ca9',15)
            self.pipe(add(p,(0,.602,0)),add(p,(0,.644,0)),.047,'steel','38588d',11)
        self.lod=NEAR
        for i in range(5):
            self.box((-.421,.779+.02*i,-.337),(.763,.021,.349),tint('d8c7a2',.763+.047*i),'paper')
        self.box((-.423,.842,-.337),(.016,.142,.368),'857345','rattan')
        self.box((-.419,.842,-.337),(.778,.143,.019),'857345','rattan')
        for j in range(4):
            q=(-.703+j*.347,.033,.546-.043*sin(j))
            direction=(.142,.0,-.027)
            self.pipe(q,add(q,direction),.034,'steel',['d4a85e','55848a','973d24','707a41'][j],9)
            self.pipe(q,add(q,mul(direction,.083)),.036,'steel',HUB,9)
        self.rod((.754,.037,-.379),(.866,1.287,-.169),.019,PINE,'wood')
        self.softbox((.742,.062,-.361),(.34,.117,.188),.024,'507758')
        for j in range(12):
            x=.591+j*.026
            self.rod((x,.094,-.317),(x-.008,.005,-.279),.013,BROWN,'rattan',5)

    def pallet(self):
        self.solid((0,.72,.0),(1.339,1.436,.984))
        self.lod=FAR
        for k in (-1,0,1):
            self.box((.612*k,.092,0),(.111,.163,1.076),'926038','wood')
            self.box((.611*k,.019,0),(.181,.041,1.108),'b88248','wood')
        for j in range(7):
            self.box((0,.19,(j-3)*.159),(1.443,.051,.129),tint('b78356',.786+.253*cos(j*7.664)),'wood')
        for k in range(3):
            for i in (-1,1):
                for j in (-1,1):
                    x=i*.338+.012*sin(k);z=.245*j
                    y=.431+.419*k
                    hue=tint('b89464',.883+.106*sin(i+3.184*j+2.441*k))
                    self.lod=FAR
                    self.box((x,y,z),(.651,.41,.471),hue,'woven')
                    self.plane(x,y-.187,z+.239,.632,.023,tint(hue,.907),'woven')
                    self.lod=MID
                    self.box((x,y+.001,z),(.087,.418,.477),tint('ccb07f',.854+.113*cos(i+j)),'paper')
                    self.patio(x,y+.209,z,.653,.071,'aa7a4b','paper')
                    self.patio(x,y+.211,z-.013,.631,.005,'655133','paper')
                    self.box((x+i*.326,y+.143,z),(.006,.112,.073),'b68659','steel')
                    self.lod=NEAR
                    if j>0:
                        self.blister(x-.149,y+.062,z+.241,.196,.147,.009,'d9d3be','paper')
                        for m in range(12):
                            self.plane(x-.199+.009*m,y+.046,z+.249,.004+.002*sin(m),.044,'443934','paper')
                        self.plane(x-.149,y+.102,z+.247,.153,.014,'676058','paper')
                        self.slot((x+.189,y-.11,z+.241),(.126,.067,.006),'93533f','paper',.128*sin(k+i))
                        for n in range(3):
                            yy=y-.121+.024*n
                            self.plane(x+.187,yy,z+.247,.086-.009*n,.009,'e0c1a1','paper')
                        self.plane(x+.154,y+.121,z+.24,.153,.013,'6d4631','paper')
                        self.plane(x+.134,y+.088,z+.24,.118,.011,'6d4631','paper')
                    self.set_frame((x+i*.329,y,z),i*pi*.5)
                    self.rail((.047,.041,.005),.177,.177,.008,.01,'875032','paper')
                    for s in (-1,1):
                        xx=.047+.031*s
                        self.plane(xx,.018,.014,.014,.064,'74442b','paper')
                        self.face([(xx-.027,.047,.014),(xx+.027,.047,.014),(xx,.084,.014)],FWD,'paper','74442b')
                    self.set_frame()
        self.lod=MID
        for s in (-1,1):
            self.box((s*.514,.843,.0),(.017,1.301,.997),'45644e','steel')
            self.box((.0,.841,s*.339),(1.38,1.314,.019),'47644f','steel')
        self.lod=NEAR
        for i in range(7):
            for s in (-1,1):
                self.pipe((s*.61,.211,(i-3)*.159),(s*.61,.217,(i-3)*.159),.011,'steel',TRIM,6)

    def repair(self):
        self.solid((0,.521,-.347),(2.041,1.031,.582))
        self.solid((-.675,.443,.211),(.361,.869,.447))
        self.lod=FAR
        self.box((0,1.276,-.462),(2.038,1.246,.066),'736446','wood')
        self.box((0,1.902,-.379),(2.076,.327,.127),PAINT,'paintwork')
        self.box((0,.863,-.364),(2.139,.082,.59),PINE,'wood')
        for x in (-.959,.959):
            self.box((x,.976,-.492),(.081,1.937,.079),SLATE,'steel')
            self.box((x,.428,-.133),(.068,.846,.068),GREY,'steel')
            self.box((x,.073,-.311),(.071,.076,.836),GREY,'steel')
        self.lod=MID
        # A spare wheel and a second bare tyre hang from offset hooks.
        self.set_frame((-.423,1.314,-.307),pi*.5)
        self.axle((0,0,0),.338,.071,True)
        self.set_frame((.281,1.323,-.313),pi*.5)
        self.wheel_band((.0,0,.0),.327,[(-.033,.842),(-.033,.953),(0,1.),(.033,.951),(.033,.816)],23,'shade',TYRE)
        self.set_frame()
        self.rod((-.423,1.624,-.465),(-.423,1.624,-.176),.019,ALU)
        self.rod((.284,1.625,-.465),(.284,1.625,-.179),.019,ALU)
        # Air pump with twin grips, service hose and a small gauge.
        self.box((-.661,.033,.181),(.321,.066,.139),SLATE,'steel')
        self.pipe((-.661,.047,.181),(-.661,.679,.181),.042,'steel',RED,11)
        self.pipe((-.661,.658,.181),(-.661,.926,.181),.019,'steel',HUB,9)
        self.pipe((-.821,.938,.181),(-.501,.938,.181),.027,'steel',TRIM,9)
        self.pipe((-.661,.566,.193),(-.661,.566,.263),.067,'steel',HUB,12)
        self.disc(-.661,.566,.267,.051,CREAM,'paper',11)
        self.box((.411,.231,-.193),(.919,.38,.569),'a14b33','steel')
        self.box((.411,.419,-.188),(.948,.056,.579),'b65339','steel')
        self.lod=NEAR
        for s in (-1,1):
            self.box((.411+s*.324,.371,.102),(.091,.144,.032),HUB,'steel')
            self.rod((.411+s*.141,.439,-.196),(.411+s*.141,.556,-.196),.018,CHAR)
        self.rod((.271,.559,-.196),(.553,.559,-.196),.019,RUBBER)
        self.rod((-.661,.566,.273),(-.63,.591,.273),.003,RED,'steel',5)
        hose=[(-.661,.068,.201),(-.493,.033,.317),(-.117,.025,.324),(.12,.066,.267),
              (.241,.225,.24),(.152,.481,.211),(-.047,.726,.119),(-.087,.89,.019),
              (-.122,.93,-.079),(-.202,.941,-.164)]
        self.hose(hose,.016,RUBBER)
        self.rod((-.201,.941,-.164),(-.273,.962,-.164),.013,GOLD)
        for j in range(3):
            x=.714+.093*j
            self.pipe((x,1.173,-.394),(x,1.59,-.394),.018,'steel',HUB,7)
            self.arch((x,1.568,-.397),.031,.016,.034,'steel',HUB,5,pi,2*pi)
            self.pipe((x,1.117,-.394),(x,1.282,-.394),.024,'steel',RED,8)
        for j in range(4):
            x=-.671+.189*j
            self.pipe((x,.907,-.154),(x,1.106,-.154),.047,'steel',tint('4a766e',.851+j*.087),10)
            self.pipe((x,1.11,-.154),(x,1.161,-.154),.026,'steel',RED,9)

    def folding(self):
        for i,x in enumerate((-1.033,-.361,.317)):
            self.solid((x,.482,.0),(.557,.934,.571))
            self.set_frame((x,.0,.019*sin(i*2.11)),.103*sin(i*4.329))
            self.lod=FAR
            c=['855c42','39685e','7d4736'][i]
            self.softbox((.0,.443,.0),(.527,.062,.472),.024,c,'steel')
            self.beam((0,.681,-.211),(0,.879,-.262),.056,.528,'steel',c,RIGHT)
            for side in (-1,1):
                xx=.221*side
                self.rod((xx,.017,.232),(xx,.492,-.169),.021,HUB)
                self.rod((xx,.492,-.169),(xx,.854,-.267),.02,HUB)
                self.rod((xx,.013,-.223),(xx,.421,.198),.018,ALU)
                self.lod=MID
                self.pipe((xx-.024,.239,.007),(xx+.024,.239,.007),.032,'steel',GREY,8)
                for s in (-1,1):self.box((xx,.023,s*.228),(.047,.046,.062),RUBBER,'shade')
                self.lod=FAR
            self.lod=MID
            self.rod((-.222,.173,-.061),(.222,.173,-.061),.014,ALU)
            self.rod((-.221,.416,.198),(.221,.416,.198),.018,HUB)
            self.lod=NEAR
            for j in range(5):
                self.patio((j-2)*.091,.475,.0,.068,.391,tint(c,.858))
            for side in (-1,1):
                self.pipe((side*.183,.79,-.243),(side*.183,.79,-.199),.011,'steel',HUB,7)
            self.set_frame()
        self.lod=FAR
        self.solid((1.081,.316,-.02),(.49,.637,.478))
        self.pipe((1.081,.016,-.02),(1.081,.549,-.02),.19,'wood',PINE,11,.136)
        self.pipe((1.081,.544,-.02),(1.081,.613,-.02),.281,'wood',OAK,14)
        self.lod=MID
        turning(self,(1.196,.614,-.112),[(0,.062),(.023,.073),(.303,.072),(.311,.074),(.354,.068)],'steel','718479',10)
        self.pipe((1.196,.933,-.112),(1.196,.978,-.112),.073,'steel',TRIM,11)
        self.box((.991,.627,.051),(.244,.027,.24),'cec8b3','paper')
        self.lod=NEAR
        self.patio(.991,.642,-.031,.211,.039,'913e26','paper')
        for i in range(2):
            for j in range(7):
                self.patio(.94+.106*i,.642,.018+j*.019,.09-.021*(j%3),.006,'716247','paper')
