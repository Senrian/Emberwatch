"""A mill race, rotating timber wheel, gritstone mill and sack store."""
from east30_isle_kit_houses import *

WET='67432c'
SALTWOOD='956038'
GRAIN='e4c684'
SACK='baa577'
MILLSTONE='a09985'
WATER='659e99'
MARSH='607340'

class Moinho(Harbour):
    moving=False

    def __init__(self,variant=0):super().__init__('moinho',variant)

    def model(self):
        self.pigment=COBALT if self.variant==0 else SEAGLASS
        self.stone_work()
        self.race()
        self.axle()
        self.moving=True
        try:self.waterwheel()
        finally:self.moving=False
        self.grind()
        self.grain_store()

    def face(self,pts,n,mat,c,uv=None,axes=None):
        # The unglazed mill dedicates its second middle surface to the wheel.
        # Its immutable axle is in the normal skin; no per-frame CPU work.
        if not self.moving:return super().face(pts,n,mat,c,uv,axes)
        layer=self.geometry[MID]['craft']
        normals=self.axis(n)if isinstance(n[0],(int,float))else [self.axis(v)for v in n]
        if uv is None:
            normal=n if isinstance(n[0],(int,float))else n[0]
            a,b=axes or ((RIGHT,UP)if abs(normal[2])>.45 else ((RIGHT,FWD)if abs(normal[1])>.57 else (UP,FWD)))
            uv=[(dot(a,p),-dot(b,p))for p in pts]
        offset=len(layer.tint)
        layer.emit([self.point(p)for p in pts],normals,uv,c)
        for i in range(offset+3,len(layer.tint),4):layer.tint[i]=(WHEEL+.03125)/16.

    def stone_work(self):
        w=10.617;d=10.041;cx=1.317;z=-.516;top=3.978;front=z+d*.5
        accent=MARINE if not self.variant else GREEN
        col=PEARL if not self.variant else 'd6c2a2'
        with self.frame((cx,.0,z)):
            self.stone_floor(w+.342,d+.458,.0,DIAMOND)
            self.beams(w,d,.0,top)
            self.solid((.0,5.511,.0),(w,3.107,d))
        self.lod=FAR
        self.box((.0,-.289,5.394),(6.123,.704,1.816),QUOIN,'stone',True)
        self.lod=NEAR
        q=ground_rect((.0,.078,5.397),6.019,1.719)
        self.finish(q,UP,[(x,v)for x,_,v in q],CALCADA,PEARL)
        with self.frame((.0,.0,front)):
            self.section(cx-w*.5,cx+w*.5,top,[(-2.734,1.136,1.041,2.489),(.0,2.453,.0,2.659),
                         (4.181,1.919,1.028,2.459)],col,STONEWORK)
            self.gatehouse(2.453,2.659,POST,accent)
            self.slatted(-2.734,1.041,1.136,1.448)
            self.slatted(4.181,1.028,1.919,1.431)
            for a,b in [(cx-w*.5,-1.273),(1.273,cx+w*.5)]:
                self.band((a+b)*.5,.411,b-a,.644,self.pigment,DIAMOND)
            with self.frame((cx,.0,.0)):self.crown(w,top-.211,accent)
        with self.frame((cx,.0,z-d*.5),pi):
            self.section(-w*.5,w*.5,top,[(s*2.641,1.374,1.224,2.699)for s in [-1,1]],col,STONEWORK)
            for s in [-1.,1.]:self.slatted(s*2.641,1.224,1.374,1.475)
            self.crown(w,top-.211,accent)
        for s in (-1.,1.):
            with self.frame((cx+s*w*.5,.0,z),s*pi*.5):
                self.section(-d*.5+.243,d*.5-.243,top,[(s*2.641,1.411,1.259,2.688)],col,STONEWORK)
                self.slatted(s*2.641,1.259,1.411,1.429)
                self.crown(d,top-.211,accent)
        with self.frame((cx,.0,z)):
            self.corners(w,d,0.,.0,top-.09)
            self.lod=FAR
            self.box((.0,5.418,.0),(w,2.882,d),col,'plaster')
            for s in [-1.,1.]:
                with self.frame((.0,.0,s*d*.5),pi if s<0 else .0):
                    self.finish_panel((.0,5.418,.01),w,2.839,LIME,col)
                    if self.variant:
                        self.gable(6.81,w,2.986,col,LIME)
                        self.arched_window(.0,7.313,.047,1.224,1.091,POST)
                    for j in [-1,0,1]:
                        if j==0 and s>0:continue
                        self.french(j*3.21,4.794,1.48,1.348,PEARL,accent)
                    if s>0:
                        self.arched_window(.0,4.317,.039,1.486,2.151,POST)
                        self.veranda(.0,4.17,2.773,1.129,OIL,2)
                    self.band(.0,6.632,w,.212,self.pigment,AZUL)
                with self.frame((s*w*.5,.0,.0),s*pi*.5):
                    self.finish_panel((.0,5.414,.014),d,2.847,LIME,col)
                    for j in [-1.,1.]:
                        self.french(j*2.771,4.724,1.362,1.311,PEARL,accent)
            if self.variant:self.roof(w+.777,d+.878,6.833,3.089,RUSSET,True,False)
            else:self.hip(w+.916,d+.793,6.951,2.611,CLAY,2.414)
            self.ventilator(3.847,-3.113,6.768,9.813,accent)
        self.title_board(self.spec.sign,self.spec.sign_w,.463,POST)
        self.pendant((1.547,2.989,-.817),3.886)
        self.service(2.691)

    def slatted(self,x,low,w,h):
        self.lod=MID
        y=low+h*.5
        self.trim((x,y,-.123),w+.239,h+.217,.134,.451,POST)
        self.box((x,low-.109,.127),(w+.428,.146,.448),LIMESTONE,'stone')
        self.box((x,low+h+.132,.136),(w+.459,.166,.364),ACACIA,'wood')
        for i in range(1,6):
            t=x+(i/6.-.5)*w
            self.rod((t,low,-.028),(t,low+h,-.028),.021,OIL)
        self.box((x,y,.017),(w,.057,.077),OIL,'steel')
        for s in [-1,1]:
            self.box((x+s*(w*.5+.229),y,.091),(.243,h,.139),MARINE,'wood')
            with self.layer(NEAR):
                for i in range(9):
                    self.blister(x+s*(w*.5+.229),low+.146+i*.132,.181,.198,.071,.054,'35656f','wood')

    def race(self):
        x,y,z=INTERIOR['moinho']['wheel']
        self.lod=FAR
        self.box((x,-.381,-.089),(2.436,1.006,14.392),QUOIN,'stone')
        self.solid((x,.052,-.089),(2.681,1.1,14.39))
        self.lod=MID
        self.patio(x,.432,-.077,2.161,14.241,WATER,'water')
        for s in [-1.,1.]:
            xx=x+s*1.182
            self.box((xx,.213,-.089),(.386,.871,14.293),LIMESTONE,'stone')
            for i in range(22):
                zz=-6.81+i*.641
                self.box((xx,.651,zz),(.443,.214,.633),tint(QUOIN,.913+.124*cos(i*1.674)),'stone')
            self.lod=NEAR
            for i in range(16):
                zz=-6.738+i*.87
                self.outcrop((xx+s*.314,.071,zz),(.284,.217,.498),QUOIN,6,i*.779,.617,False)
                if i%3:
                    for k in range(5):
                        p=(xx+s*.347,.083,zz+k*.062)
                        tip=add(p,(s*.184*cos(k*1.664),.357+.291*sin(k*1.981),.186))
                        self.face([p,add(p,(.051,.112,.049)),tip],FWD,'leaf',MARSH)
            self.lod=MID
        for direction in [-1,1]:
            z0=direction*6.743
            self.box((x,.983,z0),(2.867,.346,.638),LIMESTONE,'stone',True)
            for s in [-1.,1.]:
                self.box((x+s*.978,.488,z0),(.452,.891,.561),QUOIN,'stone')
            self.box((x,.391,z0),(1.478,.631,.161),SHADOW,'shade')
            for i in range(8):
                xx=x+(i-3.5)*.177
                self.rod((xx,.167,z0+.126),(xx,.862,z0+.126),.029,IRON)
        self.lod=NEAR
        # Whitecaps at the outflow, plants downstream. A buried return
        # channel at each end keeps the race independent of local terrain.
        for j in range(38):
            xx=x+.603*sin(j*1.243)
            zz=z+.393+.052*j+.217*sin(j*2.362)
            self.patio(xx,.438+j*.0002,zz,.074+.066*cos(j),.271+.18*sin(j*1.681),
                       'a8cec4' if j%3 else 'e4e9d9','paper',.193*sin(j*4.107))

    def axle(self):
        x,y,z=INTERIOR['moinho']['wheel']
        self.lod=MID
        self.box((x-1.167,1.413,z),(.428,2.823,.449),POST,'wood',True)
        self.solid((x,2.604,z),(1.389,5.271,5.139))
        for s in [-1.,1.]:
            self.beam((x-1.182,.756,z+s*1.274),(x-1.182,2.47,z),.207,.211,'wood',WET,RIGHT)
            self.box((x-1.177,.771,z+1.282*s),(.566,.273,.438),POST,'wood')
        self.rod((x-1.539,y,z),(-1.714,y,z),.161,WET,'wood',12,True)
        self.pipe((x-1.377,y,z),(x-1.011,y,z),.248,'steel',IRON,13,.259)
        self.pipe((x-1.577,y,z),(x-1.526,y,z),.111,'steel',BRASS,11)
        self.box((x-1.187,2.521,z),(.537,.316,.741),IRON,'steel')
        for s in [-1,1]:
            zz=z+s*.297
            self.rod((x-1.181,2.411,zz),(x-1.181,2.763,zz),.026,BRASS)

    def waterwheel(self):
        x,y,z=INTERIOR['moinho']['wheel']
        self.lod=MID
        with self.frame((x,y,z),-pi*.5):
            def point(t,r,d):return (r*cos(t),r*sin(t),d)
            n=28
            for s in [-1.,1.]:
                self.pipe((.0,.0,s*.32),(.0,.0,s*.697),.321,'wood',POST,14,.267)
                self.pipe((.0,.0,s*.664),(.0,.0,s*.714),.284,'steel',OIL,14)
                for i in range(n):
                    a=TAU*i/n;b=TAU*(i+1)/n
                    self.beam(point(a,1.977,s*.514),point(b,1.977,s*.514),.297,.134,'wood',
                              tint(SALTWOOD,.833+.113*cos(i*3.129)),FWD)
                    self.beam(point(a,2.124,s*.516),point(b,2.124,s*.516),.049,.146,'steel',IRON,FWD)
                    if i%2:continue
                    self.beam(point(a,.186,s*.417),point(a,1.937,s*.417),.152,.141,'wood',WET,FWD)
                    self.beam(point(a,.529,s*.398),point(b,1.914,s*.397),.083,.081,'wood',POST,FWD)
                    self.rod(point(a,1.981,s*.593),point(a,1.981,s*.633),.049,BRONZE,'steel',6,True)
            for i in range(n):
                a=TAU*i/n
                self.slot(point(a,2.271,.0),(.422,.087,1.336),
                          tint(SALTWOOD,.913+.164*cos(i*3.018)),'wood',a)
                self.slot(point(a,2.452,.0),(.061,.117,1.376),WET,'wood',a)
                self.rod(point(a,2.064,-.68),point(a,2.064,.68),.041,IRON,'steel',6,True)


    def grind(self):
        x,y,z=INTERIOR['moinho']['mill']
        self.lod=MID
        self.solid((x,.973,z),(2.041,1.843,1.988))
        for s in [-1,1]:
            self.box((x+s*.772,.366,z),(.248,.616,1.962),WET,'wood')
            self.box((x,.609,z+s*.678),(2.279,.184,.194),SALTWOOD,'wood')
        self.box((x,.684,z),(2.163,.131,2.067),CEDAR_RED,'wood')
        turning(self,(x,.0,z),[(.751,.844),(.803,.917),(.991,.928),(1.011,.848),
            (1.044,.889),(1.227,.892),(1.281,.817)],'stone',MILLSTONE,26)
        self.cornice((x,1.087,z),.908,.047,.077,IRON,'steel',24)
        self.pipe((x,1.266,z),(x,1.293,z),.262,'shade',SHADOW,19)
        self.rod((x,1.139,z),(x,2.798,z),.083,STEEL,'steel',11)
        self.lod=NEAR
        for j in range(23):
            t=j*TAU/23
            self.rod(radial_point((x,1.281,z),.263,t),radial_point((x,1.278,z),.813,t+.161),
                     .011,QUOIN,'stone',4)
        self.lod=MID
        for s in [-1.,1.]:
            self.box((x+s*.857,1.646,z-.101),(.121,1.979,.136),SALTWOOD,'wood')
            self.box((x+s*.562,2.261,z),(.083,.094,1.292),WET,'wood')
            self.box((x,2.177,z+s*.521),(1.883,.127,.116),POST,'wood')
            self.beam((x+s*.891,1.764,z-.139),(x+s*.498,2.133,z-.156),.078,.114,'wood',POST,FWD)
        # Open tapered hopper and a visible bed of grain.
        for j in range(4):
            with self.frame((x,.0,z),j*pi*.5):
                q=[(-.617,2.394,.616),(.617,2.394,.616),(.147,1.496,.146),(-.147,1.496,.146)]
                normal=unit((.0,-.469,.898))
                self.face(q,normal,'wood',ACACIA)
                self.face(q,mul(normal,-1.),'wood',CHESTNUT)
                self.box((.0,2.403,.597),(1.293,.096,.081),CEDAR_RED,'wood')
                self.box((.0,1.559,.177),(.371,.089,.081),IRON,'steel')
        self.patio(x,2.258,z,1.053,1.053,GRAIN,'woven')
        self.lod=NEAR
        for j in range(39):
            a=radial_point((x,2.263,z),.431*(sin(j*1.726)**2),j*2.397)
            self.patio(a[0],a[1]+.003+j*.00011,a[2],.033,.077,PALE,'paper',j*.513)
        self.lod=MID
        self.box((x,2.693,z+.5),(.293,.277,1.494),IRON,'steel')
        self.cornice((x,2.653,z),.388,.283,.104,BRONZE,'steel',18)
        for j in range(17):
            a=j*TAU/17.
            with self.frame(radial_point((x,2.653,z),.37,a),a):
                self.box(O,(.083,.106,.14),IRON,'steel')
        for s in [-1,1]:
            self.rod((x-.236,2.724,z+.592+s*.453),(x-.236,3.921,z+.592+s*.453),.037,IRON)
        # Flour collects on a sloping oak tray at the front of the mill.
        for s in [-1,1]:
            self.beam((x+s*.187,1.029,z+.791),(x+s*.187,.804,z+1.126),.069,.053,'wood',POST,RIGHT)
        self.beam((x,.981,z+.793),(x,.759,z+1.133),.316,.053,'wood',ACACIA,RIGHT)

    def sack(self,x,z,s=.931,c=SACK):
        p=(x,.068,z)
        self.lod=MID
        self.solid(add(p,(0.,.431*s,0.)),(.599*s,.871*s,.603*s))
        turning(self,p,[(h*s,r*s)for h,r in [(.0,.224),(.114,.302),(.329,.353),(.611,.292),
                       (.827,.274),(.893,.296),(.906,.311)]],'woven',c,11,lid=False)
        self.pipe(add(p,(0.,.813*s,0.)),add(p,(0.,.874*s,0.)),.279*s,'woven',GRAIN,12)
        self.lod=NEAR
        self.cornice(add(p,(0.,.829*s,0.)),.293*s,.021*s,.044*s,POST,'woven',13)
        self.cornice(add(p,(0.,.891*s,0.)),.317*s,.063*s,.062*s,c,'woven',13)
        for j in range(9):
            a=j*TAU/9.
            self.tube([radial_point(p,r*s,a,h*s)for h,r in [(.004,.217),(.174,.339),
                       (.393,.361),(.641,.311),(.889,.274)]],.008,tint(c,.731),'woven',3)
        for j in range(19):
            q=radial_point(p,.199*(sin(j*1.731)**2),j*2.398,.878*s)
            self.patio(q[0],q[1]+j*.00012,q[2],.026,.052,tint(GRAIN,.772+.182*cos(j)), 'paper',j*1.843)

    def grain_store(self):
        for i in range(4):
            for j in range(2):
                x=2.943+i*.833;z=-4.558+j*.781
                self.sack(x,z,.893+.113*cos(i*1.371+j),'b69864'if i%2 else SACK)
        self.barrel(5.794,-1.936,1.121)
        self.barrel(5.739,-1.029,.951)
        self.lod=NEAR
        self.crock((5.746,.911,-.967),.761)
        self.crate(1.747,-4.72)
        self.crate(1.817,-3.885)
        self.cupboard(.129,-4.896,1.744)
        self.painter_shelf()
        self.chalk(2.414,5.416,1.392)
        self.crate(4.598,5.191,.983)
        self.sack(3.629,5.239,1.081)
        self.sack(5.441,5.123,.867)
        self.barrel(-2.761,5.331,.921)
        self.lod=NEAR
        self.plant((-2.786,.901,5.322),.991,.296,VINE,CLAY,'f3a734')
        self.bougainvillea((6.162,.071,4.748),3.719,-1.)

    def painter_shelf(self):
        self.lod=MID
        self.blister(3.263,2.741,-5.187,3.142,.599,.143,POST,'wood')
        self.trim((3.263,2.741,-5.162),3.078,.541,.063,.073,BIRCH)
        self.painting(.217,2.937,-5.172)
        self.lod=NEAR
        for j in range(3):
            self.sack(-2.933+j*.838,-4.271,.914+.077*j,SACK)
        self.bottle((4.419,1.141,.67),.941)
