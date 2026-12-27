"""Limewashed coastal homes and steep, narrow ceramic-clad row houses."""
from east30_isle_kit_base import *

class Harbour(Island):
    def painting(self,x,y,z):
        self.lod=NEAR
        self.blister(x,y,z,1.546,1.097,.059,'d98e54','paper')
        self.trim((x,y,z+.018),1.604,1.141,.066,.091,CHESTNUT)
        self.trim((x,y,z+.068),1.498,1.053,.018,.016,BRASS,'steel')
        self.disc(x+.338,y+.184,z+.013,.174,'ffd388','paper',22)
        for j in range(2):
            self.plane(x,y-.29+j*.036,z+.024-.008*j,1.458,.416+j*.094,
                       '33717c'if j==0 else '668389','paper')
        pts=[(-.71,-.295),(-.318,-.304),(-.166,-.261),(-.242,-.363),(-.581,-.364)]
        self.face([(x+a,y+b,z+.032)for a,b in pts],FWD,'paper',RIDGE)
        for pts in [[(-.439,-.231),(-.437,.289),(-.151,-.166)],
                    [(-.459,-.219),(-.458,.185),(-.672,-.237)]]:
            self.face([(x+a,y+b,z+.036)for a,b in pts],FWD,'paper',PEARL)
        self.plane(x-.449,y+.004,z+.043,.014,.652,POST,'paper')
        for j in range(7):
            xx=x+.297+.243*sin(j*3.619)
            self.plane(xx,y-.132-.039*j,z+.039,.162+.104*cos(j*1.981),.012,'d7ba76','paper')
        for j in range(3):
            a=x+.127+.179*j;b=y+.371+.057*sin(4.611*j)
            for s in [-1,1]:
                self.beam((a,b,z+.041),(a+s*.052,b+.029,z+.041),.009,.01,'paper',MARINE,FWD)

    def bowl(self,p,s=1.,c=PEARL):
        self.lod=NEAR
        turning(self,p,[(y*s,r*s)for y,r in [(.0,.081),(.019,.086),(.033,.137),(.069,.191),
                    (.077,.196),(.083,.187),(.049,.131),(.039,.073)]],'porcelain',c,13)
        self.cornice(add(p,(0.,.067*s,0.)),.193*s,.014*s,.014*s,COBALT,'porcelain',13)

    def citrus(self,p,s=.091,c='dd8a21'):
        self.lod=NEAR
        turning(self,p,[(.0,s*.363),(s*.447,s*.862),(s,s),(s*1.481,s*.872),
                       (s*1.842,s*.468),(s*1.898,s*.277)],'porcelain',c,8)
        self.rod(add(p,(0.,s*1.753,.0)),add(p,(.012,s*2.111,.0)),.009,OAK,'wood',4)

    def platter(self,p):
        self.bowl(p,1.396)
        for j in range(6):
            self.citrus(radial_point(p,.152,j*TAU/6,.071),.084,tint('e28c29',.922+.123*cos(j*2.391)))
        self.citrus(add(p,(0.,.175,.0)),.093,'edd046')

    def cupboard(self,x,z,w=1.983):
        self.lod=MID
        self.box((x,.459,z),(w,.782,.651),MINT,'wood',True)
        self.softbox((x,.913,z),(w+.109,.108,.783),.036,'eee2c5','marble')
        for i in [-1,0,1]:
            xx=x+i*.319*w
            self.blister(xx,.483,z+.366,w*.309,.676,.091,'426b5d','wood')
            self.trim((xx,.48,z+.394),w*.255,.527,.037,.031,'62957c')
            self.disc(xx,.693,z+.423,.027,BRASS,'steel',9)
        self.lod=NEAR
        for i in [-1.,1.]:
            self.box((x+i*(w*.5-.147),1.718,z-.199),(.087,1.509,.116),CEDAR_RED,'wood')
        for y in [1.468,2.048]:
            self.box((x,y,z-.167),(w+.017,.069,.368),ACACIA,'wood')
            self.box((x,y+.118,z+.014),(w,.041,.043),CEDAR_RED,'wood')
            for s in [-1,1]:
                self.rod((x+s*(w*.5-.041),y,z+.017),(x+s*(w*.5-.041),y+.134,z+.017),.021,BRASS)
        for i in range(5):
            xx=x+(i-2)*w*.166
            if i<3:self.bottle((xx,1.511,z-.127),.911+.113*sin(i*2.671),['485841','682e24','8c6137'][i])
            else:self.crock((xx,1.511,z-.149),.865,PEARL)
            if i%2==0:
                self.disc(xx,2.291,z-.179,.199,PEARL,'porcelain',17)
                self.disc(xx,2.291,z-.172,.173,COBALT,'porcelain',17)
                self.disc(xx,2.291,z-.167,.154,PEARL,'porcelain',17)
                self.disc(xx,2.291,z-.162,.086,SKY,'porcelain',13)
        self.platter((x-.276,.976,z+.041))
        self.crock((x+.48,.976,z+.073),1.087)

    def home_ground(self,w,d,z,top,small,c,accent,mode,shade):
        self.stone_floor(w+.184,d+.372,z,DIAMOND)
        self.beams(w,d,z,top)
        front=z+d*.5
        back=z-d*.5
        self.lod=MID
        # Inset black basalt footpath, with a wave pattern in white limestone.
        q=ground_rect((0.,.075,front+.914),w+.253,1.619)
        self.box((0.,-.231,front+.921),(w+.261,.587,1.622),QUOIN,'stone')
        self.solid((0.,-.231,front+.921),(w+.261,.587,1.622))
        self.finish(q,UP,[(x,s)for x,y,s in q],CALCADA,IVORY)
        gate_w=1.873 if small else 2.114
        span=1.073 if small else 1.386
        for s in [-1.,1.]:
            with self.frame((.0,.0,front if s>0 else back),pi if s<0 else .0):
                slots=[(i*(2.554 if small else 3.376),span,.904,2.298)for i in [-1,1]] if s>0 else [
                       (.0,1.214,1.097,2.387)]
                holes=slots+([(.0,gate_w,.0,2.367)] if s>0 else [])
                self.section(-w*.5,w*.5,top,holes,c,mode)
                for j,(x,width,low,high)in enumerate(slots):
                    self.sash(x,(low+high)*.5,width,high-low,PEARL,
                              shade if not small or s<0 else None,False,2,1+(j+self.variant)%3 if s>0 else 0)
                if s>0:
                    self.gatehouse(gate_w,2.367,shade,accent)
                    for t in [-1.,1.]:
                        self.band(t*(w+gate_w)*.25,.426,(w-gate_w)*.5-.023,.641,self.pigment,AZUL)
                else:self.band(.0,.413,w,.611,self.pigment,DIAMOND)
                self.crown(w,top-.194,accent)
                for t in [-1.,1.]:
                    self.lod=MID
                    self.blister(t*(w*.5-.138),top*.49,.113,.277,top-.153,.143,accent,'plaster')
            with self.frame((s*w*.5,.0,z),s*pi*.5):
                if small:
                    self.wall(-d*.5+.241,d*.5-.241,.047,top,c,LIME)
                else:
                    self.section(-d*.5+.249,d*.5-.249,top,
                                 [(s*2.688,1.286,1.021,2.364),(-s*1.813,1.286,1.021,2.364)],c)
                    for xx in (s*2.688,-s*1.813):self.sash(xx,1.6925,1.286,1.343,PEARL,shade)
                    self.crown(d,top-.194,accent)
                self.band(.0,.426,d-.087,.641,self.pigment,AZUL)
        self.corners(w,d,z,.087,top-.293)
        self.title_board(self.spec.sign,self.spec.sign_w,self.spec.letter_h+.057,shade)

    def inhabited(self,small,w,d,z,top):
        site=INTERIOR[self.kind]
        x,_,q=site['bed']
        self.bed(x,q,not small)
        x,_,q=site['stove']
        self.stove(x,q,top)
        back=z-d*.5
        self.tileback(x,back+.326,1.894,1.832,self.pigment)
        self.service(1.844 if small else 2.639,False)
        self.lod=NEAR
        x,y,q=self.spec.counter
        self.bottle((x-.492,y+.047,q-.092),1.031)
        self.goblet((x-.337,y+.052,q+.16))
        self.bowl((x+.271,y+.047,q+.014))
        self.citrus((x+.287,y+.093,q+.009),.079)
        self.citrus((x+.393,y+.097,q+.064),.063,'d2a822')
        self.pendant((0.,2.711,-.336),top,4)
        if small:
            self.rug((-1.948,.089,.671),2.243,2.148,MARINE)
            with self.frame((-w*.5+.281,.0,.531),pi*.5):
                self.cupboard(.0,.322,1.836)
            self.painting(-2.227,1.914,back+.361)
            self.fluted_pot(-2.911,2.889,.811,CLAY,'d2a725')
            with self.frame((w*.5-.284,.0,1.476),-pi*.5):
                self.antiques(.0,.133,1.861)
        else:
            x,_,q=site['sofa']
            self.sofa(x,q)
            self.rug((x,.084,q+1.374),3.662,2.737,MARINE)
            self.lod=MID
            # Half-height dividing wall separates the beds from the salon.
            self.box((-4.047,.843,-.257),(3.421,1.541,.152),IVORY,'plaster',True)
            self.box((-4.047,1.634,-.257),(3.432,.094,.229),ACACIA,'wood')
            self.band(-4.047,1.18,3.368,.531,self.pigment,AZUL,-.149)
            self.lod=NEAR
            self.crock((-4.601,1.684,-.258),.716,COBALT)
            self.painting(-3.86,2.126,back+.359)
            self.cupboard(2.253,back+.729)
            self.fluted_pot(4.619,3.321,.937)
            self.fluted_pot(-4.676,3.213,.749)
            self.lod=MID
            self.softbox((-3.61,.487,2.643),(1.719,.102,.837),.057,CHESTNUT,'wood')
            self.solid((-3.61,.301,2.643),(1.713,.531,.829))
            for a in (-1,1):
                for b in (-1,1):self.box((-3.61+a*.637,.264,2.643+b*.34),(.089,.364,.083),POST,'wood')
            self.lod=NEAR
            self.patio(-3.641,.544,2.613,1.118,.671,IVORY,'woven')
            self.crock((-3.954,.546,2.614),.911,MINT)
            self.bowl((-3.489,.546,2.593),.932,PEARL)
            self.citrus((-3.477,.588,2.626))
            self.plant((-3.213,.549,2.487),.459,.147,FERN,CLAY,'ffcc62')
        self.lod=MID
        self.solid((0.,top+1.591,z),(w,3.171,d))

    def portal_linen(self,x,y,z):
        self.lod=MID
        with self.frame((x,y,z)):
            self.clothline(.0,.0,.617,3.696)


class Casa(Harbour):
    def __init__(self,variant=0):super().__init__('casa',variant)

    def model(self):
        w=11.733;d=9.458;z=-.476;front=z+d*.5;top=3.393
        shade=[MARINE,SEAGLASS,'753935'][self.variant]
        accent=[LEMON,COBALT,'b86d4a'][self.variant]
        col=[PEARL,'f3e7ce','f9e8d8'][self.variant]
        self.pigment=[COBALT,SEAGLASS,MARINE][self.variant]
        self.home_ground(w,d,z,top,False,col,accent,LIME,shade)
        self.inhabited(False,w,d,z,top)
        self.fluted_pot(1.897,5.04,.891,CLAY,'e1642d')
        self.fluted_pot(-1.841,5.003,.742,SKY,'b23f5c')
        self.bougainvillea((-5.277,.071,front+.298),3.816,1.)
        self.storey(w,d,z,top,3.277,col,shade,accent)
        top+=3.277
        with self.frame((.0,.0,z)):
            if self.variant==0:
                self.hip(w+.856,d+.763,top+.291,2.32,CLAY,3.197)
                self.ventilator(4.927,-3.261,top+.184,top+2.824,accent)
                self.ventilator(-4.343,-1.418,top+.192,top+2.373,accent,.491)
            elif self.variant==1:
                # A low sun terrace alongside a recessed loft with pitched roof.
                self.roof_garden(w,d,top,shade,accent)
            else:
                # Twin hipped roofs at staggered heights on a shared party wall.
                for s in (-1,1):
                    with self.frame((s*w*.25,.0,.0)):
                        dy=.366 if s>0 else 1.581
                        self.lod=FAR
                        self.box((.0,top+dy*.5,.0),(w*.5-.009,dy,d),col,'plaster')
                        if s<0:
                            for x in [-1.214,1.214]:
                                self.arched_window(x,top+.361,d*.5+.036,.893,.932,shade)
                            self.ventilator(-1.787,-2.513,top+1.471,top+3.811,accent)
                        with self.frame(O,pi*.5):
                            self.hip(d+.736,w*.5+.653,top+dy+.224,1.91,CLAY if s>0 else RUSSET,4.486)
        self.downspouts(w,d,z,top+.201,.361)

    def storey(self,w,d,z,y,h,col,shade,accent):
        self.lod=FAR
        self.box((.0,y+h*.5,z),(w,h,d),col,'plaster')
        for side in (-1.,1.):
            with self.frame((.0,.0,z+side*d*.5),pi if side<0 else .0):
                self.finish_panel((.0,y+h*.5,.014),w,h,LIME,col)
                for s in [-1,1]:
                    self.lod=MID
                    self.blister(s*(w*.5-.159),y+h*.5,.093,.317,h,.133,accent,'plaster')
                mode=self.variant if side>0 else 0
                if mode==0:
                    self.french(.0,y+.295,2.217,1.496,PEARL,shade)
                    self.veranda(.0,y+.147,3.783,1.031,OIL,1+self.variant if side>0 else 0)
                    for x in [-3.798,3.798]:
                        self.french(x,y+.808,1.643,1.399,PEARL,shade,2 if side>0 else 0)
                elif mode==1:
                    for j in [-1,0,1]:
                        xx=j*3.613
                        self.arched_window(xx,y+.318,.029,1.712,2.413,shade)
                    self.veranda(.0,y+.129,9.689,1.064)
                    self.clothline(.79,y+2.139,.907,3.82)
                    self.window_box(-3.521,y+.716,1.217,1.536,1)
                else:
                    for j in range(4):
                        x=(j-1.5)*2.832
                        self.french(x,y+.297,2.173,1.056,PEARL,shade)
                        self.veranda(x,y+.131,1.709,.798,OIL,2 if j in (0,3) else 0)
                self.band(.0,y+h-.341,w,.287,self.pigment,DIAMOND,.102)
                self.crown(w,y+h-.138,accent)
            with self.frame((side*w*.5,.0,z),side*pi*.5):
                self.finish_panel((.0,y+h*.5,.014),d,h,LIME,col)
                for j in [-1,1]:self.french(j*2.381,y+.769,1.633,1.277,PEARL,shade)
                self.crown(d,y+h-.138,accent)
                if side<0 and self.variant==0:
                    self.clothline(.0,y+2.324,.533,3.987)
                    self.veranda(.0,y+.119,4.751,.681)

    def roof_garden(self,w,d,y,shade,accent):
        self.lod=FAR
        self.box((.0,y+.049,.0),(w+.173,.274,d+.173),PAVER,'stone')
        with self.frame((2.154,.0,-1.711)):
            self.lod=FAR
            self.box((.0,y+1.323,.0),(5.804,2.642,5.514),PEARL,'plaster')
            self.hip(6.383,6.075,y+2.738,1.719,CLAY,1.632)
            self.ventilator(2.114,-1.954,y+2.633,y+4.123,accent,.557)
            self.arched_window(.0,y+.33,2.784,1.223,1.98,shade)
        self.lod=MID
        for side in [-1.,1.]:
            self.box((.0,y+.412,side*(d*.5-.163)),(w,.657,.341),PEARL,'plaster')
            self.box((.0,y+.778,side*(d*.5-.163)),(w+.072,.104,.403),accent,'tile')
            self.box((side*(w*.5-.161),y+.412,.0),(.347,.657,d),PEARL,'plaster')
            self.box((side*(w*.5-.161),y+.776,.0),(.401,.106,d+.074),accent,'tile')
        for side in [-1.,1.]:
            for t in [-1.,1.]:
                self.box((-2.858+side*1.844,y+1.449,1.061+t*1.691),(.144,2.587,.158),POST,'wood')
            self.box((-2.858+side*1.844,y+2.683,1.062),(.139,.191,4.431),CEDAR_RED,'wood')
        for i in range(11):
            self.box((-2.858,y+2.816,-.948+i*.401),(4.384,.14,.107),CEDAR_RED,'wood')
        for t in [-1.,1.]:
            self.grapevine([(-4.812+i*.317,y+2.953+.052*cos(i*2.36),1.131+1.48*t)for i in range(13)],.164,.271)

class Azulejo(Harbour):
    def __init__(self,variant=0):super().__init__('azulejo',variant)

    def model(self):
        w=7.578;d=9.451;z=-.497;top=3.491
        col=[PEARL,CORAL,'e1bc61','86b1a7'][self.variant]
        shade=[MARINE,SEAGLASS,'344e60','7c4433'][self.variant]
        accent=[SKY,'eec399',PEARL,IVORY][self.variant]
        self.pigment=[COBALT,'9b422f','956422','327264'][self.variant]
        mode=[AZUL,LIME,DIAMOND,AZUL][self.variant]
        self.home_ground(w,d,z,top,True,col,accent,mode,shade)
        self.inhabited(True,w,d,z,top)
        count=[2,3,1,2][self.variant]
        h=[2.941,2.946,3.422,3.194][self.variant]
        self.lod=FAR
        self.box((.0,top+count*h*.5,z),(w,h*count,d),col,'plaster')
        front=z+d*.5
        for i in range(count):
            self.storey(w,d,z,top+h*i,h,i,col,shade,accent,mode)
        eave=top+h*count
        with self.frame((.0,.0,z)):
            # Close party walls have no projecting end caps. The hip overhang
            # stays within a narrow eight-metre lot, even at the gutters.
            if self.variant==1:
                self.hip(w+.079,d+.543,eave+.191,1.152,CLAY,2.083)
                self.ventilator(2.63,-2.488,eave+.122,eave+1.117,shade,.522)
            elif self.variant==2:
                self.lod=FAR
                self.box((.0,eave+.462,.0),(w,.965,d),col,'plaster')
                self.hip(w+.071,d+.421,eave+1.077,2.351,'a9492b',.941)
                self.ventilator(2.791,-3.317,eave+.927,eave+3.216,PEARL,.564)
                for s in [-1,1]:
                    self.arched_window(s*1.461,eave+.154,d*.5+.031,1.083,.671,MARINE)
                with self.frame((.0,.0,d*.5)):
                    self.crown(w,eave+.762,PEARL)
            elif self.variant==3:
                self.lod=FAR
                self.box((.0,eave+.188,.0),(w+.036,.396,d+.137),PEARL,'plaster')
                for t in [-1,1]:
                    self.box((t*(w*.5-.086),eave+.612,.0),(.209,.847,d),IVORY,'stone')
                    self.box((.0,eave+.619,t*(d*.5-.089)),(w,.86,.209),IVORY,'stone')
                    self.box((.0,eave+1.08,t*(d*.5-.081)),(w+.064,.117,.331),CLAY,'stone')
                self.hip(w-.141,d-.142,eave+.406,2.081,'b1492b',1.163)
                with self.frame((.0,.0,d*.5)):
                    self.band(.0,eave+.681,w,.386,self.pigment,DIAMOND)
            else:
                self.hip(w+.076,d+.544,eave+.25,1.78,CLAY,1.841)
                self.ventilator(-2.643,-2.817,eave+.29,eave+2.712,MARINE,.496)
        self.lod=MID
        x=-w*.5+.212
        self.rod((x,.147,front+.204),(x,eave-.014,front+.204),.057,'6d6355','steel',8)
        for j in range(count+1):self.box((x,1.201+j*h,front+.137),(.151,.066,.213),IRON,'steel')
        self.fluted_pot(1.59,4.824,.67,CLAY,'ee6d36')
        if self.variant in (0,2):self.bougainvillea((3.588,.066,front+.312),3.146,-1.)

    def storey(self,w,d,z,y,h,i,col,shade,accent,mode):
        for s in [-1.,1.]:
            with self.frame((.0,.0,z+s*d*.5),pi if s<0 else .0):
                if s>0:
                    tone=self.pigment if mode in (AZUL,DIAMOND) else col
                    self.finish_panel((0.,y+h*.5,.011),w,h,mode,tone)
                    for side in [-1.,1.]:
                        self.lod=MID
                        self.blister(side*(w*.5-.121),y+h*.5,.113,.227,h,.131,PEARL,'plaster')
                    if self.variant in (0,2):
                        for j in [-1,0,1]:
                            xx=2.317*j
                            self.french(xx,y+.276,h-.88,1.062,shade,None)
                            if i%2==0:
                                self.veranda(xx,y+.157,1.594,.736,OIL,1+i if j==0 else 0)
                        if i%2:
                            self.veranda(.0,y+.157,6.461,.893)
                            self.clothline(.19,y+1.86,.731,4.348)
                    elif self.variant==1:
                        for t in [-1,1]:
                            self.french(t*1.738,y+.311,h-.881,1.319,PEARL,shade)
                            self.veranda(t*1.738,y+.136,2.184,.788,OIL,3 if (t+i)%3==0 else 0)
                        self.band(.0,y+h-.301,w,.197,MARINE,AZUL,.104)
                    else:
                        for j in [-1,0,1]:self.arched_window(j*2.147,y+.292,.026,1.426,h-.728,shade)
                        self.veranda(.0,y+.133,6.756,.96)
                        if i==1:self.clothline(-.293,y+1.957,.818,3.981)
                        else:
                            for t in [-1,1]:self.window_box(t*2.252,y+.781,1.109,1.083,1)
                else:
                    self.finish_panel((.0,y+h*.5,.016),w,h,LIME,col)
                    for side in [-1.,1.]:
                        self.sash(side*1.716,y+1.553,1.118,1.327,PEARL,shade,True)
                    if i%2==0:self.clothline(.0,y+1.229,.439,4.811)
                self.crown(w,y+h-.194,accent)
            with self.frame((s*w*.5,.0,z),s*pi*.5):
                self.finish_panel((.0,y+h*.5,.009),d,h,LIME,col)
                self.lod=MID
                self.blister(.0,y+h-.117,.089,d,.17,.116,PEARL,'plaster')
