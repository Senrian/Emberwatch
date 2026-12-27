"""Small Atlantic chapel with a curved frontispiece and open belfry."""
from east30_isle_kit_houses import *

BLUE_OCHRE='356495'
BASILICA='e8d6b1'
GILT='bc8e46'
NAVY_VAULT='426887'
ROOF='b05235'
RUSSET_TRIM='a05232'
TOWER=(4.698,.0,6.234)
FRONT=7.461
BACK=-8.128

class Capela(Harbour):
    def __init__(self,variant=0):super().__init__('capela',variant)

    def model(self):
        self.accent=LEMON if not self.variant else BLUE_OCHRE
        self.pigment=COBALT if not self.variant else '466576'
        self.nave()
        self.frontispiece()
        self.vaulted_hall()
        self.belfry()
        self.sanctuary()
        self.bellrope()
        self.seating()

    def nave(self):
        w=8.776;d=FRONT-BACK;z=.5*(FRONT+BACK)
        self.stone_floor(w+.537,d+.486,z,DIAMOND)
        self.lod=FAR
        self.box((.0,-.461,8.471),(8.911,1.047,1.871),QUOIN,'stone',True)
        q=ground_rect((.0,.077,8.471),8.863,1.812)
        self.finish(q,UP,[(x,s)for x,y,s in q],CALCADA,PEARL)
        self.solid((.0,6.599,z),(w,.403,d))
        for s in (-1.,1.):
            with self.frame((s*w*.5,.0,z),s*pi*.5):
                self.wall(-d*.5+.247,d*.5-.247,.036,6.756,PEARL,LIME,.311)
                self.band(.0,.562,d-.464,.927,self.pigment,AZUL,.123)
                self.crown(d,6.323,self.accent)
                for j in range(4):
                    xx=s*(j-1.5)*3.618
                    if s>0 and j==0:continue
                    self.lancet(xx,2.131,3.256,.756)
                    self.lod=MID
                    self.blister(xx,1.864,.118,2.017,.158,.24,self.accent,'stone')
                for j in range(5):
                    xx=(j-2)*3.612
                    self.lod=MID
                    self.blister(xx,3.344,.148,.413,6.192,.281,self.accent,'plaster')
                    self.blister(xx,.584,.398,.668,1.081,.59,LIMESTONE,'stone')
                    self.blister(xx,1.143,.433,.769,.149,.614,IVORY,'stone')
                    self.blister(xx,5.986,.278,.694,.293,.384,IVORY,'stone')
                    self.lod=NEAR
                    self.box((xx,2.701,-.367),(.217,5.224,.173),PAVER,'stone')
                    self.box((xx,4.714,-.451),(.419,.144,.163),GILT,'steel')
                with self.frame((.0,.0,-.342),pi):
                    self.band(.0,.746,d-.739,1.168,self.pigment,DIAMOND,.087)
        with self.frame((.0,.0,BACK),pi):
            self.wall(-w*.5,w*.5,.041,6.775,PEARL,LIME,.309)
            self.gable(6.694,w,2.595,PEARL,LIME)
            self.oculus(.0,4.644,.0,1.189,.309)
            self.band(.0,.712,w,1.162,COBALT,AZUL)
            for t in [-1,1]:
                self.lod=MID
                self.blister(t*3.491,3.303,.283,.628,6.461,.354,self.accent,'plaster')
                self.blister(t*3.491,.68,.407,.866,1.257,.529,LIMESTONE,'stone')
        with self.frame((.0,.0,z-.146)):
            self.roof(9.664,15.849,6.733,2.685,ROOF,True,False)
        self.corners(w,d,z,.041,6.459,True)

    def frontispiece(self):
        # Cubic scrolls climb from both cornice ends to a curved bell gable.
        def cubic(a,b,c,d,t):
            u=1.-t
            return add(add(mul(a,u*u*u),mul(b,3.*t*u*u)),add(mul(c,3.*u*t*t),mul(d,t*t*t)))
        with self.frame((.0,.0,FRONT)):
            self.lod=FAR
            self.wall(-4.388,-1.231,.042,6.681,PEARL,LIME,.308)
            self.wall(1.231,4.388,.042,6.681,PEARL,LIME,.308)
            self.wall(-1.231,1.231,3.156,6.681,PEARL,LIME,.308,False)
            self.solid((.0,4.869,-.151),(2.463,3.426,.311))
            self.vault(.0,2.384,.0,1.231,.721,3.181,.307,PEARL,self.accent,17)
            self.oculus(.0,5.138,.0,.764,.308)
            self.lod=MID
            self.blister(.0,6.532,.214,8.891,.213,.371,self.accent,'plaster')
            self.blister(.0,6.422,.281,8.937,.084,.414,IVORY,'stone')
            for s in [-1,1]:
                self.lod=MID
                self.blister(s*1.346,1.251,.137,.244,2.419,.294,self.accent,'stone')
                self.blister(s*1.346,.293,.172,.373,.489,.351,QUOIN,'stone')
                self.blister(s*1.346,2.434,.179,.413,.197,.37,IVORY,'stone')
                self.sconce(s*1.823,2.317,.046)
                self.lod=MID
                self.blister(s*2.91,3.272,.179,.437,6.424,.397,self.accent,'plaster')
                self.blister(s*2.91,.527,.295,.726,.956,.467,LIMESTONE,'stone')
                self.blister(s*2.91,6.141,.261,.676,.273,.407,IVORY,'stone')
                self.blister(s*2.91,5.967,.318,.779,.109,.462,QUOIN,'stone')
                self.band(s*2.196,.78,1.221,1.211,COBALT,DIAMOND,.144)
                self.lod=NEAR
                self.finish_panel((s*2.917,3.336,.192),.287,4.521,AZUL,COBALT)
                # The open leaves clear the bell pull and stay in the reveal.
                self.box((s*1.218,1.232,-.717),(.094,2.346,1.201),CHESTNUT,'wood')
                for h in [.283,1.953]:
                    self.box((s*1.161,h,-.713),(.041,.087,1.129),IRON,'steel')
                self.rod((s*1.132,.881,-1.122),(s*1.132,1.113,-1.122),.029,GILT)
                outline=[]
                for i in range(13):
                    outline.append(cubic((4.384,6.717,.111),(2.337,6.728,.111),
                                  (3.527,8.483,.111),(1.967,8.629,.111),i/12.))
                for i in range(1,13):
                    outline.append(cubic((1.967,8.629,.111),(.817,8.773,.111),
                                  (1.31,9.789,.111),(.0,9.803,.111),i/12.))
                outline=[(s*a,b,c)for a,b,c in outline]
                for a,b in zip(outline,outline[1:]):
                    q=[(a[0],6.657,.111),a,b,(b[0],6.657,.111)]
                    self.lod=FAR
                    self.face(q,FWD,'plaster',PEARL)
                    self.face([add(p,(.0,.0,-.411))for p in q],(0.,0.,-1.),'plaster',IVORY)
                    self.beam(a,b,.231,.413,'plaster',self.accent,FWD)
                    self.lod=MID
                    self.rod(add(a,(.0,.132,.0)),add(b,(.0,.132,.0)),.083,IVORY,'stone',7)
                    self.rod(add(a,(.0,-.181,.149)),add(b,(.0,-.181,.149)),.059,QUOIN,'stone',6)
                self.lod=NEAR
                for j in range(4):
                    self.scroll(s*(1.621+.217*j),7.139+.161*j,.179,.119,GILT)
            self.lod=MID
            self.disc(.0,7.797,.14,.834,self.accent,'stone',24)
            self.disc(.0,7.797,.159,.714,IVORY,'stone',24)
            self.clock((.0,7.797,.176),.578)
            self.lod=FAR
            self.cross_top((.0,9.813,.104),1.411,IRON)
        self.title_board(self.spec.sign,self.spec.sign_w,.436,MARINE)
        self.fluted_pot(-2.417,8.204,1.074)
        self.fluted_pot(2.531,8.087,.847,COBALT,'efd167')
        self.bougainvillea((-4.012,.071,7.711),4.641)
        self.chalk(-1.568,8.637,1.309)

    def vaulted_hall(self):
        # Painted barrel vault. Rib seams meet the actual interior columns.
        def arch(t,z,scale=1.):
            return (4.111*scale*cos(t),4.722+3.198*scale*sin(t),z)
        for i,j in pair(28):
            a=i*pi;b=j*pi
            q=[arch(a,BACK+.241),arch(a,FRONT-.277),arch(b,FRONT-.277),arch(b,BACK+.241)]
            norms=[unit((-3.198*cos(t),-4.111*sin(t),.0))for t in [a,a,b,b]]
            self.lod=FAR
            self.face(q,norms,'plaster',NAVY_VAULT if self.variant else 'dbbf82')
            for k in range(5):
                z=(k-2)*3.612-.334
                self.lod=MID
                self.beam(arch(a,z,.988),arch(b,z,.988),.161,.197,'plaster',PEARL,FWD)
                self.lod=NEAR
                for s in [-1,1]:
                    self.beam(arch(a,z+.11*s,.974),arch(b,z+.11*s,.974),.039,.057,'steel',GILT,FWD)
        self.lod=NEAR
        for j in range(64):
            t=.247+2.611*((j*.618)%1.)
            p=arch(t,-7.231+j*.214,.992)
            self.rod(p,add(p,(.0,-.041,.0)),.043,BRASS,'steel',5,True)
        for z in [-4.617,.0,4.447]:self.pendant((.0,3.819,z),7.932,7)


    def belfry(self):
        self.lod=FAR
        with self.frame(TOWER):
            self.box((.0,4.337,.0),(2.871,8.726,2.871),PEARL,'plaster',True)
            self.box((.0,9.173,.0),(2.869,1.169,2.869),PEARL,'plaster')
            self.box((.0,-.573,.0),(3.036,1.272,3.036),QUOIN,'stone',True)
            for j in range(4):
                with self.frame(O,j*pi*.5):
                    self.finish_panel((.0,4.898,1.451),2.856,9.641,LIME,PEARL)
                    for s in [-1,1]:
                        self.lod=MID
                        self.blister(s*1.254,4.844,1.523,.351,9.581,.244,self.accent,'plaster')
                        self.blister(s*1.254,.73,1.558,.419,1.264,.283,LIMESTONE,'stone')
                    if j<2:
                        self.band(.0,.827,2.184,1.381,self.pigment,DIAMOND,1.511)
                        self.arched_window(.0,3.449,1.474,.719,1.524,MARINE)
                        self.arched_window(.0,6.761,1.478,.719,1.576,MARINE)
                    self.crown(2.911,9.257,self.accent,1.449)
                    self.lod=FAR
                    for s in [-1.,1.]:
                        self.box((s*1.169,10.819,1.116),(.476,2.691,.409),PEARL,'plaster')
                    with self.frame((.0,.0,1.327)):
                        self.vault(.0,11.69,.0,.949,.896,12.91,.421,PEARL,self.accent,13)
                        self.lod=MID
                        for s in [-1,1]:
                            self.blister(s*1.086,10.779,.049,.249,1.937,.137,self.accent,'stone')
                            self.blister(s*1.121,11.681,.089,.537,.128,.292,IVORY,'stone')
                            self.blister(s*1.132,9.877,.089,.551,.177,.31,IVORY,'stone')
                    self.crown(2.934,12.939,self.accent,1.421)
            self.lod=FAR
            self.box((.0,9.628,.0),(3.206,.231,3.198),LIMESTONE,'stone')
            self.box((.0,13.169,.0),(3.131,.227,3.131),IVORY,'plaster')
            self.solid((.0,12.96,.0),(2.889,8.472,2.889))
            self.lod=MID
            self.box((.0,12.413,.0),(2.617,.314,.238),RIDGE,'wood')
            self.rod((.0,11.772,.0),(.0,12.371,.0),.067,IRON)
            self.bell((.0,10.453,.0),1.428)
            self.lod=FAR
            if self.variant:
                cap=[(13.317,1.436),(13.74,1.377),(14.266,1.156),(14.831,.752),
                     (15.31,.533),(16.322,.293),(17.639,.137)]
                turning(self,O,cap,'steel','4c8379',12)
                self.lod=MID
                for i in range(12):
                    self.tube([radial_point(O,r+.011,i*TAU/12,y)for y,r in cap],.035,BRONZE,'steel',7)
            else:
                top=[(13.272,1.507),(13.771,1.346),(14.303,1.176),(15.949,.71),(17.54,.138)]
                for i in range(len(top)-1):
                    a,r=top[i];b,t=top[i+1]
                    for j in range(4):
                        with self.frame(O,j*pi*.5):
                            q=[(-r,a,r),(r,a,r),(t,b,t),(-t,b,t)]
                            normal=unit((.0,r-t,b-a))
                            self.face(q,normal,'tile',BLUE_OCHRE)
                            self.finish([add(p,(.0,.0,.012))for p in q],normal,[(xx,-yy)for xx,yy,_ in q],AZUL,COBALT)
                            self.rod((r,a,r),(t,b,t),.071,PEARL,'stone',7,True)
            self.lod=FAR
            self.pipe((.0,17.477,.0),(.0,17.731,.0),.274,'stone',IVORY,13,.241)
            self.cross_top((.0,17.711,.0),1.933,BRONZE)
            self.lod=MID
            for s in [-1,1]:
                for t in [-1,1]:
                    turning(self,(s*1.469,.0,t*1.469),[(13.263,.163),(13.416,.168),(13.53,.098),
                          (13.799,.151),(13.936,.116),(14.471,.031)],'stone',IVORY,9)

    def sanctuary(self):
        self.lod=MID
        self.box((.0,.56,-5.682),(2.731,.966,.894),PAVER,'stone',True)
        self.softbox((.0,1.077,-5.682),(2.938,.112,1.058),.044,IVORY,'marble')
        self.band(.0,.624,2.534,.656,COBALT,DIAMOND,-5.215)
        self.lod=NEAR
        q=ground_rect((.0,1.143,-5.682),1.1,.993)
        self.finish(q,UP,[(x,z)for x,y,z in q],GINGHAM,VINO)
        for s in [-1,1]:
            self.candle((s*1.153,1.143,-5.697),1.209)
            self.softbox((s*.149,1.197,-5.497),(.289,.089,.441),.023,PEARL,'paper')
            for j in range(8):self.patio(s*.149,1.243,-5.635+j*.039,.202,.006,POST,'paper')
        self.lod=MID
        self.blister(.0,1.926,-7.651,2.913,2.741,.253,BASILICA,'plaster')
        self.cross_top((.0,.967,-7.487),2.183,GILT)
        self.trim((.0,1.931,-7.592),2.814,2.617,.121,.143,CHESTNUT)
        for s in [-1,1]:
            x=s*2.393
            self.lod=MID
            turning(self,(x,.0,-7.317),[(.081,.426),(.347,.422),(.421,.311),(.481,.264),
                    (3.418,.222),(3.712,.241),(3.874,.398),(4.061,.397)],'stone',IVORY,14)
            self.solid((x,2.045,-7.311),(.723,3.934,.763))
            self.fluted_pot(s*2.501,-6.489,.847,MARINE,'da9e38')
        self.lod=MID
        x,y,z=INTERIOR['capela']['candles']
        self.box((x,.54,z),(.571,.926,1.927),POST,'wood',True)
        self.softbox((x,1.026,z),(.643,.141,2.049),.057,SILL,'wood')
        self.lod=NEAR
        for j in range(7):self.candle((x,1.103,z+(j-3)*.236),.899+.197*cos(j*2.159))
        self.blister(.0,3.814,-7.682,2.469,.449,.179,MARINE,'wood')

    def bellrope(self):
        x,y,z=INTERIOR['capela']['bell_pull']
        self.lod=MID
        self.rod((x,y+.173,z),(x,5.743,z),.024,SILL,'wood',7)
        self.pipe((x+.119,5.719,z-.148),(x+.119,5.719,z+.151),.166,'steel',OIL,11)
        self.wire((x+.119,5.883,z),(4.351,6.041,z),.089,.023,ACACIA,9)
        self.lod=NEAR
        self.tube([(x+.117*cos(i*TAU/19),y+.187*sin(i*TAU/19),z)for i in range(20)],.024,GILT,'steel',7)
        self.pipe((x,y+.177,z),(x,y+.309,z),.055,'wood',SILL,11,.046)
        with self.frame((x,.0,7.102),pi):
            self.blister(.0,2.148,.077,1.113,.361,.121,MARINE,'wood')
            self.trim((.0,2.148,.1),1.062,.331,.022,.037,GILT,'steel')
        self.lod=MID
        turning(self,(-2.474,.0,6.063),[(.079,.461),(.166,.467),(.338,.278),(.769,.108),
                  (.961,.436),(1.086,.513),(1.206,.488)],'stone',PAVER,15,lid=False)
        self.pipe((-2.474,1.142,6.063),(-2.474,1.173,6.063),.467,'water',SKY,19)
        self.solid((-2.474,.616,6.063),(.946,1.174,.927))

    def seating(self):
        self.rug((.0,.093,.667),1.591,10.981,MARINE if self.variant else VINO)
        for s in [-1,1]:
            x=s*2.148
            for j in range(5):
                z=.858+(j-2)*1.852
                self.lod=MID
                self.softbox((x,.501,z),(2.097,.128,.581),.036,SILL,'wood')
                self.box((x,.739,z+.286),(2.129,.699,.086),CHESTNUT,'wood')
                self.solid((x,.578,z+.016),(2.253,1.057,.691))
                for t in [-1.,1.]:
                    xx=x+t*1.024
                    self.box((xx,.611,z),(.137,1.097,.663),POST,'wood')
                    self.rod((xx,1.151,z),(xx,1.204,z),.089,SILL,'wood',8,True)
                self.lod=NEAR
                self.blister(x,.94,z+.347,2.062,.071,.091,SILL,'wood')
                self.blister(x,.774,z+.349,1.909,.019,.056,BRASS)
                if (j+int(s))%3==0:
                    self.softbox((x-.321,.601,z-.089),(.292,.061,.352),.018,MARINE,'paper')
                    self.patio(x-.321,.636,z-.089,.129,.083,BRASS,'paper')
