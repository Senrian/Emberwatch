"""Coastal plots with shared contact points. All doorways face local +Z."""
from east30_alpine_kit_rural import *
from east30_alpine_kit_church import Chapel

ISLES={
    'casa':house(14.,13.,12.76,(.0,2.861,4.584),3.243,.303,(3.582,1.036,.847)),
    'azulejo':house(8.,12.,14.75,(.0,2.964,4.633),3.289,.286,(2.154,1.037,.684)),
    'tasca':house(16.,14.,11.722,(.0,4.234,5.814),4.93,.434,(3.478,1.123,-1.541)),
    'moinho':house(16.,15.,11.621,(.0,3.283,4.839),3.77,.341,(3.662,1.093,.681)),
    'bodega':house(22.,18.,12.231,(.0,4.168,6.586),5.327,.456,(4.528,1.112,.775)),
    'farol':house(14.,14.,26.275,(.0,3.102,5.056),3.751,.337,(2.63,1.07,1.607)),
    'capela':house(13.,19.,20.287,(.0,3.762,7.827),3.668,.322,(.0,1.072,-5.682)),
}
LANDMARKS.update(ISLES)
INTERIOR={
    'casa':dict(bed=(-3.817,.638,-3.306),bed_spot=(-3.817,.1,-1.496),
                stove=(4.514,1.099,-4.114),stove_spot=(4.514,.1,-2.891),
                sofa=(-3.54,.536,.549),sofa_spot=(-3.54,.1,1.708)),
    'azulejo':dict(bed=(-2.18,.638,-3.251),bed_spot=(-2.18,.1,-1.491),
                   stove=(2.423,1.099,-4.127),stove_spot=(2.423,.1,-2.814)),
    'tasca':dict(fish=(3.911,1.278,-1.549),grill=(-4.576,1.093,-4.184),
                 grill_spot=(-4.576,.1,-2.942),table=(-3.82,.903,3.848),table_spot=(-2.49,.1,3.848)),
    'moinho':dict(wheel=(-5.766,2.763,-.514),mill=(-2.028,1.251,-1.689),
                  mill_spot=(-2.028,.1,.055),hopper=(-2.028,2.118,-1.689)),
    'bodega':dict(press=(-4.437,1.117,.123),press_spot=(-4.437,.1,1.914),
                  barrel=(6.347,1.101,-5.532),barrel_spot=(6.347,.1,-3.881)),
    'farol':dict(ladder=(.0,1.204,-2.942),ladder_spot=(.0,.1,-1.744),
                 deck=(.0,18.332,.083),deck_spot=(.0,17.31,1.442),
                 lantern=(.0,20.608,-1.637)),
    'capela':dict(bell_pull=(2.268,1.419,6.672),bell_spot=(1.85,.1,5.942),
                  pew=(-2.148,.569,.858),pew_spot=(-2.148,.1,-.198),
                  candles=(3.719,1.251,-4.596)),
}

# Extra techniques beyond the common plaster, copper and roofing codes.
AZUL,DIAMOND,CALCADA,WHEEL,OPTIC=range(11,16)
PEARL='f6efe0'
LEMON='dfb253'
MARINE='264a60'
SEAGLASS='317e73'
OIL='353b39'
CORAL='d58b73'
CLAY='bb5532'
SKY='819fa0'
COBALT='23558c'
MINT='518277'
CORD='c29765'
CEDAR_RED='865633'
PAVER='c6b59d'
SALMON='d08a6b'

class Island(Vines,Chapel):
    # A separate attribute selects the full-strength ceramic pigment. The
    # silhouette mesh keeps the average colour of glaze plus exposed lime.
    pigment=COBALT

    def finish(self,q,n,uv,mode,c):
        if mode in (AZUL,DIAMOND) and c in (PEARL,WHITE,FROST,MILK):
            c=self.pigment
        super().finish(q,n,uv,mode,c)

    def stone_floor(self,w,d,z=.0,finish=CALCADA,interior=True):
        self.lod=FAR
        self.box((0.,-.692,z),(w,1.508,d),QUOIN,'stone')
        self.solid((0.,-.433,z),(w,.99,d))
        self.lod=MID
        self.patio(0.,.067,z,w-.061,d-.061,PAVER,'marble')
        if interior and finish!=CALCADA:
            self.finish(ground_rect((.0,.073,z),w-.069,d-.069),UP,
                        [(x,q)for x,_,q in ground_rect((.0,.073,z),w-.069,d-.069)],finish,COBALT)
        if finish==CALCADA:
            q=ground_rect((.0,.077,z),w-.083,d-.087)
            self.finish(q,UP,[(x,s)for x,y,s in q],CALCADA,PEARL)

    def beams(self,w,d,z,y,col=CHESTNUT,n=None):
        self.lod=MID
        self.box((.0,y-.037,z),(w+.018,.109,d+.021),PEARL,'plaster')
        for j in range(n or int(d/1.572)):
            zz=z-d*.5+(j+.5)*d/(n or int(d/1.572))
            self.box((.0,y-.171,zz),(w-.43,.182,.141),col,'wood')
        self.lod=NEAR
        for s in (-1,1):
            self.box((s*(w*.5-.314),y-.165,z),(.134,.156,d-.419),col,'wood')
            self.box((s*(w*.5-.334),y-.257,z),(.193,.041,d-.411),BIRCH,'wood')

    def band(self,x,y,w,h,c,mode=AZUL,front=.091):
        self.lod=MID
        self.blister(x,y,front-.014,w,h,.131,tint(c,.82),'tile')
        for s in [-1,1]:
            self.blister(x,y+s*(h*.5+.023),front+.024,w+.029,.066,.141,
                         PAVER if s<0 else IVORY,'stone')
        self.finish_panel((x,y,front),w,h,mode,c)

    def tileback(self,x,z,w,h,col=COBALT,mode=DIAMOND):
        self.lod=MID
        self.blister(x,.117+h*.5,z,w,h,.124,tint(col,1.382),'tile')
        self.blister(x,.153+h,z+.029,w+.062,.128,.155,IVORY,'stone')
        self.finish_panel((x,.117+h*.5,z+.009),w-.021,h,mode,col)

    def crown(self,w,base,accent=LEMON,lift=.0):
        self.lod=MID
        for y,h,front,c in [(0.,.137,.084,accent),(.119,.087,.149,PEARL),(.224,.149,.203,accent)]:
            self.blister(.0,base+y,lift+front,w+front*1.316,h,front+.021,c,'plaster')
        self.lod=NEAR
        self.blister(.0,base+.171,lift+.219,w+.256,.047,.104,QUOIN,'stone')

    def pier(self,x,z,h,w=.418,c=PEARL,accent=LEMON,collision=True):
        self.lod=FAR
        self.box((x,h*.5,z),(w,h,w),c,'plaster',collision)
        self.lod=MID
        for y,width,height,col in [(.271,w+.193,.419,LIMESTONE),(.532,w+.107,.112,QUOIN),
                                   (h-.172,w+.124,.214,accent),(h-.031,w+.216,.117,PEARL)]:
            self.box((x,y,z),(width,height,width),col,'stone')
        self.lod=NEAR
        for y in [.576,h-.306]:
            self.box((x,y,z),(w+.144,.037,w+.147),accent,'plaster')

    def vault(self,x,y,z,r,rise,high,depth,c=PEARL,accent=LEMON,n=13):
        # Elliptical soffit with a real void under it. The inset strips follow
        # the same curve and meet the impost without stretching the corners.
        self.lod=FAR
        for i,j in pair(n):
            a=i*pi;b=j*pi
            def p(t,offset=0.,h=.0):return (x+(r+h)*cos(t),y+(rise+h)*sin(t),z+offset)
            for t,normal in [(.0,FWD),(-depth,(0.,.0,-1.))]:
                q=[p(a,t),p(b,t),(p(b)[0],high,z+t),(p(a)[0],high,z+t)]
                self.face(q,normal,'plaster',c)
                if t==0:self.finish([add(v,(0.,.0,.01))for v in q],normal,[(xx,-yy)for xx,yy,_ in q],LIME,c)
            norm=unit((-rise*cos((a+b)*.5),-r*sin((a+b)*.5),.0))
            self.face([p(a),p(b),p(b,-depth),p(a,-depth)],norm,'plaster',IVORY)
            with self.layer(MID):
                self.face([p(a,.043),p(b,.043),p(b,.043,.166),p(a,.043,.166)],FWD,'plaster',accent)
                self.face([p(a,.057,.169),p(b,.057,.169),p(b,.057,.217),p(a,.057,.217)],FWD,'stone',IVORY)
                self.face([p(a,.043),p(b,.043),p(b),p(a)],norm,'plaster',accent)
        self.lod=MID
        self.blister(x,y+rise+.118,z+.113,.298,.351,.126,IVORY,'stone')
        self.blister(x,y+rise+.283,z+.153,.373,.096,.172,QUOIN,'stone')

    def gatehouse(self,w,top,col,accent):
        self.gate(w,top,col)
        self.lod=MID
        for s in [-1,1]:
            x=s*(w*.5+.159)
            self.blister(x,top*.5,.147,.198,top,.191,IVORY,'stone')
            self.blister(x,.249,.181,.263,.387,.226,accent,'tile')
            self.blister(x,top-.086,.209,.334,.113,.261,accent,'tile')
            self.sconce(x+s*.389,1.974,.037)
            self.lod=MID
        self.blister(.0,top+.063,.219,w+.641,.211,.293,IVORY,'stone')
        self.blister(.0,top+.166,.252,w+.814,.068,.316,accent,'tile')

    def french(self,x,bottom,h,w,col,shutter=None,flower=0):
        self.sash(x,bottom+h*.5,w,h,col,shutter,True,2,flower)
        self.lod=MID
        self.blister(x,bottom+h+.188,.165,w+.581,.112,.184,PEARL,'plaster')
        for s in [-1,1]:
            self.blister(x+s*(w*.5+.112),bottom+h*.5,.096,.086,h+.288,.103,PEARL,'plaster')
        self.lod=NEAR
        self.blister(x,bottom+h+.099,.168,.246,.212,.173,LIMESTONE,'stone')
        self.blister(x,bottom+h+.169,.183,.302,.059,.181,PAVER,'stone')

    def scroll(self,x,y,z,r,c=OIL):
        # Rolled iron strip. Two faces per segment preserve a fine silhouette.
        def q(i,side):
            a=5.639*i
            k=r*(1.-.674*i)+side*.011
            return (x+k*cos(a),y+k*sin(a),z)
        for i,j in pair(10):
            band=[q(i,-1),q(i,1),q(j,1),q(j,-1)]
            self.face(band,FWD,'steel',c)
            self.face(band,(0.,0.,-1.),'steel',c)

    def veranda(self,x,y,w,d=.911,c=OIL,flower=0):
        self.lod=FAR
        self.box((x,y,d*.5-.059),(w+.212,.177,d+.149),PAVER,'stone')
        self.box((x,y+.994,d-.046),(w+.104,.081,.095),c,'steel')
        self.lod=MID
        self.blister(x,y-.038,d+.049,w+.24,.061,.134,PEARL,'plaster')
        for height in [.214,.826]:
            self.box((x,y+height,d-.046),(w,.051,.074),c,'steel')
        for s in [-1,1]:
            xx=x+s*w*.5
            for h in (.214,.994):self.box((xx,y+h,d*.5),(.087,.077,d),c,'steel')
            self.box((xx,y+.571,d-.053),(.068,1.019,.069),c,'steel')
            self.box((xx-s*.188,y-.154,d*.421),(.226,.176,d*.816),IVORY,'stone')
            self.beam((xx-s*.188,y-.477,.016),(xx-s*.188,y-.177,d*.632),.191,.176,'stone',LIMESTONE,RIGHT)
            with self.layer(NEAR):
                self.rod((xx,y+1.051,d-.054),(xx,y+1.108,d-.054),.073,BRASS,'steel',8,True)
                n=max(1,int(d/.163))
                for k in range(1,n):
                    self.box((xx,y+.588,d*(k/n)),(.027,.739,.03),c,'steel')
        n=max(3,round(w/.191))
        for j in range(1,n):
            xx=x+(j/n-.5)*w
            self.blister(xx,y+.593,d-.024,.026,.772,.041,c)
        self.lod=NEAR
        for i in range(n//2):
            xx=x+((2*i+1)/n-.5)*w
            self.scroll(xx+.097,y+.632,d+.009,.128)
            self.scroll(xx-.096,y+.401,d+.014,.123)
        if flower:self.window_box(x,y+.623,d+.112,min(1.396,w*.847),flower)

    def ventilator(self,x,z,start,tip,accent=SKY,w=.589):
        self.lod=FAR
        self.box((x,(start+tip)*.5,z),(w,tip-start,w),PEARL,'plaster')
        self.box((x,tip,z),(w+.132,.178,w+.132),accent,'tile')
        self.box((x,tip+.589,z),(w+.174,.086,w+.174),PEARL,'plaster')
        self.lod=MID
        for a in (-1.,1.):
            for b in (-1.,1.):
                self.box((x+a*(w*.5-.041),tip+.309,z+b*(w*.5-.041)),(.089,.487,.091),IVORY,'stone')
            self.box((x,tip+.302,z+a*(w*.5-.041)),(.069,.471,.061),IVORY,'stone')
        self.box((x,tip+.449,z),(w+.041,.071,w+.041),accent,'plaster')
        self.pipe((x,tip+.63,z),(x,tip+.837,z),w*.534,'stone',CLAY,4,.065)
        self.pipe((x,tip+.833,z),(x,tip+.949,z),.061,'stone',PEARL,9,.027)

    def clothline(self,x,y,z,length,shift=.0):
        self.lod=MID
        def line(u):
            return (x+(u-.5)*length,y-.229*sin(u*pi),z+shift*u)
        for s in [0.,1.]:
            p=line(s)
            self.rod(p,add(p,(.0,-.079,-z-shift*s)),.022,OIL,'steel',5)
        self.tube([line(j/8.)for j in range(9)],.014,CORD,'wood',4)
        n=max(2,int(length/.717))
        for k in range(n):
            c=[PEARL,MARINE,'d5835c',PEARL,SKY,LEMON][(k+self.variant)%6]
            h=.796+.263*cos(k*2.201)
            left=(k+.133)/n
            right=(k+.924)/n
            def drape(u,t):
                q=line(left+(right-left)*u)
                return add(q,(.021*t*sin(k),-h*t+.036*t*cos(4.*pi*u),
                              (.034+.028*t)*sin(u*10.991+k)+(.196+.071*cos(k))*sin(t*1.438)))
            for i,j in pair(6):
                self.face([drape(i,0.),drape(i,1.),drape(j,1.),drape(j,0.)],FWD,'cloth',tint(c,.956+.091*sin(10*i)))
                with self.layer(NEAR):
                    pts=[add(drape(a,t),(0.,0.,.014))for a,t in [(i,.77),(i,.816),(j,.816),(j,.77)]]
                    self.face(pts,FWD,'cloth',PEARL if c!=PEARL else COBALT)
            with self.layer(NEAR):
                for u in (.099,.919):self.box(drape(u,-.021),(.029,.117,.047),ACACIA,'wood')

    def bougainvillea(self,p,h,flip=1.):
        self.espalier(p,h,flip,'486925')
        self.lod=NEAR
        for row in range(3):
            for j in range(18):
                a=j*2.397+row*2.
                u=j*.065+.091*cos(a)
                base=add(p,(flip*u,(.511+.195*row)*h+.512*u+.093*sin(a),.131+.098*cos(a)))
                col=['ad2644','d53868','ee6687','bb3155'][(row+j)%4]
                for k in range(3):
                    d=mul(radial(k*TAU/3.+a),.093)
                    t=mul(radial(k*TAU/3.+a+pi*.5),.059)
                    b=add(base,add(d,(.0,.097,.0)))
                    self.face([base,add(b,t),add(b,(0.,.044,0.)),sub(b,t)],UP,'leaf',col)

    def fluted_pot(self,x,z,s=1.,c=SALMON,flowers='e87341'):
        self.lod=MID
        self.solid((x,.398*s,z),(.611*s,.686*s,.613*s))
        self.plant((x,.066,z),1.321*s,.353*s,'4a763d',c,flowers)
        self.lod=NEAR
        for y,r in [(.089,.236),(.427,.336)]:
            self.cornice((x,y*s+.067,z),r*s,.013,.034*s,PAVER,'tile',12)
