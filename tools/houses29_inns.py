"""Tailored weather skins for the existing, playable Wayfarer inns.

Run python tools/houses29_inns.py --godot /path/to/godot after houses29.py.
No bakes are needed to play or export the game. The underlying lodge, its
movable door, furniture, guest ledger and all collision remain untouched.
"""
import argparse
from pathlib import Path
from struct import pack
from subprocess import run
from tempfile import NamedTemporaryFile
from houses29 import House,ROOT,DST
from houses29_mesh import (Model, O, RIGHT, UP, FWD, BARK, DARK, WASH, OAK, SLATE, BRASS, SNOW, SHADOW,
    IRON, BURLAP, add, sub, mul, unit, mid, tint, pair, cos, sin, pi)

# Surface, stain, snow pack, eave length.
INNS={
    'inn_spruce':('boards','b48762',True,.824),
    'inn_timber':('boards','e7be81',False,.731),
    'inn_meadow':('plaster','fff5d9',False,.832),
    'inn_port':('paint','dbe9ec',False,.786),
    'inn_onsen':('plaster','f7efd9',False,.926),
    'inn_quarry':('stone','efdebd',False,.714),
    'inn_pass':('plaster','fff9e8',True,.854),
    'inn_kiln':('stone','9c8e87',False,.763),
    'inn_frost':('stone','ead9be',True,.779),
}
class Inn(House):
    def __init__(self,style,seed):
        Model.__init__(self,style,seed)
        self.skin,self.wash,self.ice,self.over=INNS[style]
        self.hw=4.204
        self.hd=3.412
        self.rise=2.367
        self.h=3.607+(.146 if self.ice else .034)
        self.east=style=='inn_onsen'
        self.alps=style=='inn_meadow'
        self.port=style=='inn_port'
        self.rock=self.skin=='stone'
        self.timber=style in ('inn_spruce','inn_timber')
        self.banner=style=='inn_pass'
        self.hip=0.
        self.across=False
        self.roof()
        self.soffits()
        self.bargeboards()
        self.set_frame((0,0,3.311),0.)
        self.street()
        for side in range(1,4):
            width=self.hw if side==2 else self.hd
            centre=[O,(4.21,0,0),(0,0,-3.371),(-4.21,0,0)][side]
            self.set_frame(centre,side*pi/2)
            self.service_wall(width,side)
        for s in (-1,1):
            self.set_frame((0,0,3.415*s),0 if s>0 else pi)
            self.gable(s==1)
        self.set_frame()
        self.chimney_cap()
        self.porch()
        if self.rock:self.skylight()
        if self.banner:self.bunting()

    def panel(self,x1,x2,y1,y2,z=0.,mat=None,hue=None):
        self.face([(x1,y1,z),(x2,y1,z),(x2,y2,z),(x1,y2,z)],FWD,
                  mat or self.skin,hue or self.wash,axes=(RIGHT,UP))

    def soffits(self):
        # Hide the old battens at both eaves and close the ends beneath the
        # new curved fascia. The ridge and chimney still follow the old roof.
        h=self.h
        W=self.hw+self.over
        D=self.hd+self.over
        H=h-self.over*self.rise/self.hw
        curl=.169 if self.east else 0.
        for s in (-1,1):
            for a,b in pair(10 if self.east else 2):
                def point(t):
                    k=2*t-1
                    return (s*W,H-.235+curl*abs(k)**4,D*k)
                v0,v1=point(a),point(b)
                self.beam(v0,v1,.233,.167,'oak',DARK,RIGHT)
                if self.east:
                    self.beam(add(v0,(s*.094,.062,0)),add(v1,(s*.094,.062,0)),.042,.043,'plaster',WASH,RIGHT)
            for j in range(-7,8):
                z=j*D/7.391
                self.beam((s*4.067,3.42,z),(s*(W-.019),H-.269,z),.145,.144,'oak',BARK)
                self.fine=True
                self.block((s*(W+.079),H-.233,z),(.024,.109,.118),'paint',WASH)
                self.fine=False

    def bargeboards(self):
        # The working roof ends at z=3.895, with an older snow layer out
        # to 3.94. Wrap those ends with a continuous cap. Its upper edge
        # follows the new curve and its lower edge follows the old pitch.
        W=self.hw+self.over
        D=self.hd+self.over
        bend=.207 if self.east else (.131 if self.ice else .052)
        curl=.169 if self.east else 0.
        cap='e7e0cf' if self.port or self.east else 'e2c183'
        for d in (-1,1):
            for s in (-1,1):
                def at(t,v):
                    x=4.81*t
                    u=x/W
                    y0=5.678-.593*x
                    y1=self.h+self.rise+.081-self.rise*x/self.hw
                    y1+=curl*u*(4.036/D)**4-bend*2.4*u*(1.-u)
                    return (s*x,y0+(y1-y0)*v,d*4.036)
                for a,b in pair(8):
                    pts=[at(a,0),at(b,0),at(b,1),at(a,1)]
                    self.face(pts,mul(FWD,d),'oak',OAK if self.ice else BARK,
                              axes=(unit((s,-.593,0)),unit((s*.593,1.,0))))
                    self.beam(at(a,.077),at(b,.077),.103,.116,'oak',DARK)
                    def trim(t):return add(at(t,.698),(0,0,d*.034))
                    self.beam(trim(a),trim(b),.044,.091,'plaster' if self.east else 'paint',cap)
                    self.fine=True
                    for t in (a,a*.5+b*.5):
                        p=add(at(t,.377),(0,0,d*.017))
                        self.pipe(p,add(p,(0,0,d*.032)),.024,'copper',BRASS,7)
                    self.fine=False
            p=(0,5.895,d*4.079)
            self.block(p,(.283,.497,.109),'oak',BARK)
            self.pipe(add(p,(0,0,d*.063)),add(p,(0,0,d*.091)),.096,'copper',BRASS,12)
            self.pipe(add(p,(0,0,d*.083)),add(p,(0,0,d*.107)),.053,'copper','775239',9)

    def street(self):
        # All geometry stays outside both daylight openings and the entire
        # arrival lane. Existing shutters fold over the narrow jambs. The
        # old planter boxes and the guest name placard stay in front.
        self.panel(-4.198,4.198,2.718,3.551)
        for s in (-1,1):
            def patch(a,b,y0,y1,z=.0,mat=None,c=None):
                self.panel(min(s*a,s*b),max(s*a,s*b),y0,y1,z,mat,c)
            patch(.867,4.198,.129,.969)
            patch(.888,1.466,.955,2.741)
            patch(3.601,4.198,.955,2.741)
            patch(1.466,3.601,2.527,2.742)
            # Short courses below the sills ground the wall in stone.
            self.block((s*2.566,.267,.027),(3.327,.237,.176),'stone','bca998')
            if self.timber:
                for j in range(3):
                    for y in (.484+j*.177,2.811+j*.211):
                        self.pipe((s*.926,y,.021),(s*4.315,y,.021),.093,'oak',tint(OAK,.92+.073*sin(y*7)),9)
            if self.banner:
                patch(.902,4.213,2.792,3.468,.049,'plaster','ab4130')
            self.block((s*4.087,1.803,.078),(.214,3.376,.197),'oak',DARK)
            if self.rock:
                for j in range(8):
                    width=.321 if j%2==0 else .234
                    self.block((s*(4.236-width*.5),.338+j*.383,.124),(width,.364,.219),
                               'stone',tint('e7cdae',.847+.11*sin(j*2.71)))
            self.fine=True
            if self.east or self.banner:
                for j in range(4):
                    self.block((s*(3.679+.083*j),1.773,.191),(.039,1.358,.049),'oak',OAK)
                for y in (1.132,2.448):
                    self.block((s*3.819,y,.194),(.383,.082,.057),'paint',WASH)
            elif not self.rock:
                for j in range(7):
                    self.block((s*3.792,1.228+.182*j,.193),(.353,.153,.059),'paint',tint(WASH,.899+.056*cos(j)))
                for y in (1.183,2.362):
                    self.block((s*3.792,y,.239),(.346,.047,.033),'copper','755e37')
            self.fine=False
            self.block((s*.911,1.397,.098),(.139,2.467,.161),'oak',BARK)
            self.block((s*2.516,2.621,.121),(2.271,.141,.193),'oak',OAK)
            for p in (1.436,3.605):
                self.block((s*p,1.722,.118),(.079,1.56,.141),'oak',OAK)
            if self.rock:
                # Individual voussoirs over each of the two open casements.
                for a,b in pair(13):
                    def arch_point(t):
                        return (s*2.533+(2*t-1)*1.146,2.678+.468*sin(pi*t),.167)
                    self.beam(arch_point(a),arch_point(b),.186 if a<.46 or a>.54 else .256,.202,'stone',
                              tint('f8d49b',.85+.131*cos(a*21)))
            else:
                self.headboard(s*2.538)
            self.fine=True
            # A work-worn planter rim, two bands and front brass fasteners.
            self.block((s*2.521,.893,.469),(1.891,.064,.057),'oak',OAK)
            self.block((s*2.521,.744,.46),(1.878,.057,.044),'oak',DARK)
            for t in (-1,1):
                x=s*2.52+t*.672
                self.block((x,.843,.48),(.055,.251,.03),'copper','677e77')
                self.pipe((x,.899,.489),(x,.899,.517),.017,'copper',BRASS,6)
            self.fine=False
        # Raised strip above, never in front of the projecting sign.
        self.block((0,3.387,.107),(8.613,.172,.203),'oak',DARK)

    def headboard(self,x):
        material='roof' if self.east else 'boards'
        hue='909ca6' if self.east else 'd9b08d'
        self.beam((x,2.903,.017),(x,2.774,.563),.082,2.791,material,hue,RIGHT)
        if self.ice:self.beam((x,3.005,.017),(x,2.869,.579),.118,2.846,'snow',SNOW,RIGHT)
        self.block((x,2.713,.529),(2.819,.129,.084),'oak',DARK)
        self.fine=True
        for j in range(7):
            xxx=x+(j-3)*.391
            self.beam((xxx,2.831,.013),(xxx,2.702,.607),.068,.083,'oak',BARK,RIGHT)
        self.fine=False

    def service_wall(self,half,side):
        # These are solid walls in the original room. Keep them solid and
        # use timber screens, joints and bracing instead of phantom windows.
        # Fold the cladding up behind the soffit. The original gable's
        # pitch is a few degrees steeper and leaves a narrow daylight gap.
        self.panel(-half,half,-.052,self.h+(.067 if self.east else .092))
        self.block((0,.233,.057),(2*half+.111,.342,.137),'stone','c0ae98')
        self.block((0,3.318,.073),(2*half+.171,.198,.211),'oak',BARK)
        for s in (-1,1):
            self.block((s*(half-.123),1.807,.068),(.193,3.349,.207),'oak',DARK)
        if self.timber:
            for j in range(13):
                y=.521+j*.213
                delta=.088+.035*sin(j*7.15)
                self.pipe((-half-delta,y,.004),(half+delta,y,.004),.113,'oak',tint(OAK,.842+.123*sin(j*3.18)),9)
        elif self.rock:
            for s in (-1,1):
                for j in range(9):
                    span=.417 if j%2==1 else .284
                    self.block((s*(half-span*.5),.273+.351*j,.112),(span,.341,.153),'stone',tint('eac496',.928+.074*sin(j*6.93)))
        elif self.port:
            self.fine=True
            for j in range(15):
                self.block((0,.425+j*.192,.018),(half*2,.029,.056),'paint','e8ddd6')
            self.fine=False
        else:
            for x in [-half*.573,0.,half*.573]:
                self.block((x,1.806,.069),(.139,3.294,.139),'oak',BARK)
            for s in (-1,1):
                self.beam((s*half*.578,2.037,.07),(s*(half-.086),3.258,.07),.118,.131,'oak',DARK)
        if self.banner:self.panel(-half,half,2.733,3.271,.144,'plaster','b44936')
        for s in (-1,1):
            self.blind(s*(2.131 if side==2 else 1.486),1.854)
        if side==2:
            for s in (-1,1):
                self.block((s*.511,1.866,.071),(.13,2.996,.231),'oak',BARK)
                self.beam((s*.551,2.335,.18),(s*1.245,3.239,.133),.126,.099,'oak',OAK)
        if self.port:
            for j in (-1,0,1):
                self.pipe((j*(half-.319),-.311,.166),(j*(half-.319),.716,.166),.131,'oak',BARK,9)
                self.pipe((j*(half-.319),.584,.166),(j*(half-.319),.666,.166),.141,'iron',IRON,9,cap=False)

    def blind(self,x,y):
        self.block((x,y,.143),(1.276,1.526,.126),'oak',DARK)
        for s in (-1,1):
            self.block((x+s*.306,y,.216),(.542,1.382,.063),'paint',WASH)
        self.block((x,y-.791,.216),(1.579,.121,.313),'oak',OAK)
        self.block((x,y+.784,.191),(1.454,.117,.272),'oak',BARK)
        self.fine=True
        for s in (-1,1):
            for j in range(7):
                self.block((x+s*.306,y-.537+.18*j,.261),(.478,.127,.062),'paint',tint('ead7bb',.89+.087*sin(j*4.)))
            for j in (-1,1):
                self.block((x+s*.461,y+j*.427,.296),(.354,.051,.033),'iron',IRON)
        self.fine=False


    def gable(self,front):
        span=self.hw
        peak=self.h+self.rise+.073
        # Scribe the gable panel to the curved tiled slope. It finishes
        # between the soffit and the exposed roof, even at the upturned tip.
        bend=.207 if self.east else (.131 if self.ice else .052)
        curl=.169 if self.east else 0.
        u=3.415/(self.hd+self.over)
        def meet(x):
            t=abs(x)/(span+self.over)
            y=self.h+self.rise+.117-abs(x)*self.rise/span
            return (x,y-bend*2.4*t*(1.-t)+curl*t*u**4,0)
        for t,r in pair(12):
            a=(2*t-1)*span
            b=(2*r-1)*span
            self.face([(a,3.407,0),(b,3.407,0),meet(b),meet(a)],FWD,
                      'plaster' if self.banner else self.skin,
                      'a54432' if self.banner else self.wash,axes=(RIGHT,UP))
        balcony=front and (self.east or self.port or self.alps)
        self.block((0,3.518,.103),(8.811,.233,.244),'oak',BARK)
        for s in (-1,1):
            self.beam((s*4.036,3.55,.13),(0,peak-.114,.13),.189,.147,'oak',DARK)
            self.beam((s*2.653,3.624,.117),(s*.888,4.801,.114),.137,.146,'oak',BARK)
            self.block((s*.86,4.479,.117),(.129,1.781,.157),'oak',BARK)
            if self.banner:
                self.beam((s*3.864,3.573,.253),(0,peak-.231,.253),.084,.107,'plaster','efca73')
        if self.rock:
            # Occulus with individual stone blocks around a brass fret.
            centre=(0.,4.514,.141)
            for t,u in pair(18):
                def q(v):return add(centre,(.725*cos(v*2*pi),.725*sin(v*2*pi),0))
                self.beam(q(t),q(u),.19,.176,'stone',tint('e5cfb4',.921+.117*cos(t*41.86)))
            self.pipe(add(centre,(0,0,-.139)),centre,.692,'oak',SHADOW,24)
            self.pipe(centre,add(centre,(0,0,.033)),.577,'room','ef8b39' if self.style=='inn_kiln' else 'f1bc78',23)
            if self.style=='inn_kiln':
                for j in range(8):
                    for a,b in pair(3):
                        pts=[]
                        for t,r in ((a,.292),(b,.292),(b,.571),(a,.571)):
                            angle=(j+t)*pi*.25
                            pts.append(add(centre,(r*cos(angle),r*sin(angle),.041)))
                        self.face(pts,FWD,'shoji',['cf7047','789aab','e9b04d','a64c38'][j%4])
            for j in range(8):
                p=add(centre,(0,0,.081))
                self.pipe(p,add(p,(.609*cos(j*pi*.25),.609*sin(j*pi*.25),0)),.019,'copper',BRASS,6)
            self.arch(add(centre,(0,0,.077)),.279,.041,.063,'copper',BRASS,15,0.,pi*2)
        elif balcony:
            self.gallery()
        else:
            self.block((0,4.447,.092),(1.47,1.393,.215),'oak',DARK)
            self.block((0,4.453,.211),(1.279,1.193,.039),'room','e89e5c')
            for i in (-2,-1,0,1,2):
                self.block((i*.287,4.432,.263),(.061,1.212,.073),'paint',WASH)
            for y in (4.186,4.624):
                self.block((0,y,.27),(1.327,.059,.066),'oak',BARK)
            self.block((0,3.802,.158),(1.616,.147,.39),'oak',OAK)
            if self.ice:self.pipe((-.749,3.918,.294),(.751,3.927,.304),.085,'snow',SNOW,8)
        self.fine=True
        for s in (-1,1):
            for j in range(6):
                p=(s*(.373+j*.66),peak-.439-.378*j,.076)
                self.pipe(p,add(p,(0,0,.251)),.118,'oak',BARK,8)
                self.pipe(add(p,(0,0,.25)),add(p,(0,0,.264)),.09,'oak',OAK,8)
        self.fine=False

    def gallery(self):
        # A shallow upper loggia, sized to clear the real guest doorway
        # and both original working casements underneath.
        rail=.873 if self.alps else .769
        xx=2.214 if self.east else 1.917
        self.block((0,3.541,.387),(xx*2.,.168,rail),'oak',DARK)
        self.block((0,4.318,.107),(2.887,1.444,.142),'oak',DARK)
        for s in (-1,1):
            self.block((s*.693,4.336,.191),(1.262,1.284,.035),'shoji' if self.east else 'room',
                       'f6dda9' if s>0 else 'e9b986')
            for j in range(5 if self.east else 3):
                self.block((s*(.276 if self.east else .421)*(j+1),4.344,.234),(.042,1.324,.067),'oak',BARK)
            self.block((s*(xx-.074),3.969,rail),(.104,.927,.127),'oak',OAK)
            self.beam((s*(xx-.297),3.04,.039),(s*(xx-.297),3.489,rail-.117),.095,.097,'oak',BARK,RIGHT)
            for y in [3.726,4.331]:
                self.block((s*(xx-.074),y,rail*.5),(.074,.083,rail),'oak',OAK)
        for y in (4.142,4.551):
            self.block((0,y,.238),(2.733,.044,.073),'oak',OAK)
        for y in (3.726,4.331):
            self.block((0,y,rail),(2*xx,.087,.109),'oak',OAK)
        self.fine=True
        for i in range(-12,13):
            x=(xx-.204)*i/12
            self.block((x,4.024,rail),(.056 if self.east else .073,.583,.065),'oak',BARK)
            if self.alps:
                for y in (3.827,4.206):
                    self.block((x,y,rail),(.104,.155,.091),'paint',WASH)
        self.fine=False
        if self.alps:
            for s in (-1,1):self.flowers((s*1.105,4.034,rail+.131))
        if self.port:
            p=(0,3.924,rail+.107)
            for j in range(8):
                self.arch(p,.283,.107,.116,'ceramic',WASH if j%2 else 'ca5435',3,pi*j/4,pi*(j+1)/4)
        if self.east:self.drying(3.421,rail)

    def porch(self):
        # Overclad the existing .19-radian entry canopy. Do not introduce
        # new posts in the 1.62 m walkable lane or touch the sliding door.
        self.beam((.062,2.944,3.347),(.062,2.682,4.643),.109,2.863,'roof',SLATE,RIGHT)
        self.block((.062,2.603,4.601),(2.891,.141,.117),'oak',DARK)
        if self.ice:
            self.beam((.053,3.063,3.347),(.053,2.832,4.673),.193,2.924,'snow',SNOW,RIGHT)
        if not self.east and not self.banner:
            y=3.179 if self.ice else 3.067
            # Reuse the warm point light installed by the original room.
            self.block((0,3.086,3.548),(.266,.34,.301),'oak',DARK)
            self.sconce((0,y,3.791))
        for s in (-1,1):
            self.block((s*1.016,1.36,4.207),(.166,2.524,.185),'oak',OAK)
            self.block((s*1.019,.302,4.206),(.247,.424,.238),'stone','dbc4a8')
            for y in (.602,2.262,2.489):
                self.block((s*1.014,y,4.204),(.191,.072,.218),'copper','876c4c')
            self.beam((s*1.016,2.171,4.2),(s*1.016,2.702,3.46),.097,.094,'oak',BARK,RIGHT)
            if self.east or self.banner:
                p=(s*1.307,2.134,4.253)
                self.pipe(add(p,(0,.229,0)),add(p,(0,.565,0)),.016,'copper','945d31')
                self.lathe(p,[(-.24,.123),(-.174,.147),(.128,.153),(.197,.114)],'bulb','f4955a',11)
                for y in (-.266,.187):
                    self.pipe(add(p,(0,y,0)),add(p,(0,y+.047,0)),.119,'oak',DARK,8)
                self.fine=True
                for j in range(-3,4):
                    self.pipe(add(p,(0,.051*j,0)),add(p,(0,.051*j+.011,0)),.157,'oak','993624',12,cap=False)
                self.fine=False
        self.fine=True
        for j in range(11):
            x=-1.271+.267*j
            self.beam((x,2.851,3.339),(x,2.571,4.693),.074,.064,'oak',BARK,RIGHT)
            if self.ice and self.rng.random()>.39:
                p=(x,2.573,4.646)
                self.pipe(p,add(p,(0,-self.rng.uniform(.058,.142 if abs(x)<.883 else .206),.007)),.027,'snow','c4dfed',6,.003)
        self.fine=False

    def chimney_cap(self):
        p=(-2.67,4.242,-1.68)
        self.block(add(p,(0,1.244,0)),(.943,2.294,.962),'brick','e0b292' if self.style!='inn_kiln' else 'cc824b')
        for y in (1.856,2.236):
            self.block(add(p,(0,y,0)),(1.033,.086,1.027),'stone','dbc0a1')
        if self.ice:self.block(add(p,(0,2.551,0)),(1.119,.101,1.087),'snow',SNOW)
        self.pipe(add(p,(0,2.535,0)),add(p,(0,2.938,0)),.386,'iron',IRON,16)
        for j in range(3):
            a=add(p,(0,2.567+j*.158,0))
            self.pipe(a,add(a,(0,.039,0)),.416,'copper','93583d',17,cap=False)
        self.pipe(add(p,(0,2.926,0)),add(p,(0,3.093,0)),.509,'iron','887976',18,.092)

    def skylight(self):
        # Roof dormer on the lane side, clear of the flue and of the
        # upgrade antenna at (+1.90,+.21) in the horizontal plane.
        self.set_frame((3.476,.437 if self.ice else .0,1.951),pi/2)
        # Trim the cheeks to the old pitch instead of penetrating the
        # playable loft underneath.
        self.block((0,4.604,-.041),(1.486,1.142,.186),'stone','dec9ae')
        for s in (-1,1):
            a=s*.741
            self.face([(a,4.04,.041),(a,5.136,.041),(a,5.136,-1.853)],mul(RIGHT,s),'stone','dcc6a1',axes=(FWD,UP))
        self.face([(-.746,5.14,.058),(0,5.807,.058),(.746,5.14,.058)],FWD,'plaster',WASH)
        self.block((0,4.649,.085),(.917,.746,.107),'oak',DARK)
        self.block((0,4.65,.151),(.768,.617,.039),'room','f8c48a')
        self.block((0,4.65,.176),(.046,.637,.037),'oak',OAK)
        for s in (-1,1):
            a=(s*.921,5.047,.281)
            b=(0,5.873,.281)
            # The roof itself ends at the valley intersection. A solid
            # rectangle would protrude below the ceiling on the inside.
            q=[a,b,add(b,(0,0,-3.478)),add(a,(0,0,-2.007))]
            n=unit((s*.811,.926,0))
            self.face(q,n,'roof',SLATE,axes=(FWD,unit(sub(b,a))))
            self.face(q,mul(n,-1),'oak',BARK,axes=(FWD,unit(sub(b,a))))
            self.beam(a,b,.132,.117,'oak',OAK)
            if self.ice:
                upper=[add(v,(0,.156,0)) for v in q]
                self.face(upper,n,'snow',SNOW,axes=(FWD,unit(sub(b,a))))
                self.face([a,b,upper[1],upper[0]],FWD,'snow',SNOW,axes=(RIGHT,UP))
                self.face([a,q[-1],upper[-1],upper[0]],mul(RIGHT,s),'snow',SNOW,axes=(FWD,UP))
        self.set_frame()

    def bunting(self):
        for s in (-1,1):
            self.pipe((s*3.788,3.402,3.772),(s*3.788,4.712,3.772),.049,'oak',OAK,8)
        self.flags((-3.788,4.562,3.777),(3.788,4.562,3.777),23,.861,.266)

def bake(godot):
    DST.mkdir(exist_ok=True)
    script=ROOT/'tools'/'houses29_bake.gd'
    with NamedTemporaryFile(mode='wb',suffix='.tmp',delete=False,dir=ROOT/'tools',prefix='houses29_inn_') as fp:
        fp.write(pack('<I',len(INNS)*2))
        for i,style in enumerate(INNS):
            model=Inn(style,79381+i*727)
            main=model.dump(fp,style,False)
            fine=model.dump(fp,style+'_near',True)
            print(style,main,'+',fine,'triangles',flush=True)
    try:
        run([str(godot),'--headless','--path',str(ROOT/'tools'),'--script',str(script),'--',fp.name,str(DST)],check=True)
    finally:
        Path(fp.name).unlink(missing_ok=True)

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    bake(parser.parse_args().godot)
