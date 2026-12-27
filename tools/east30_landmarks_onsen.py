"""Open-air hot spring, bamboo flume and a covered changing pavilion."""
from east30_landmarks_garden import *
from east29_structures_furnishings import tea_service

CEDAR='875632'
OILED='623f2d'
BARK='432f25'
TEAK='a77742'
SAND='b6aa8f'
LIME='979f6d'
PAPYRUS='927346'
SCREED='a39174'
CHARCOAL='3b3c35'
REDWOOD='87412a'
THATCH='ad8951'
PAPER='ffcc86'
SOFT='ffdcad'
POND=(0.,.46,-1.8)
ROCKS=['897f6e','616759','645b4e','8b806b','6a685f','716963','515849','817967']

def edge(a,r=1.):
    wave=.036*sin(3*a)+.027*sin(5*a+.4)+.021*cos(7*a-.2)
    return (6.71*sin(a)*(1.+wave)*r,.46,-1.8+5.688*cos(a)*(1.+wave)*r)

class Onsen(Garden):
    def __init__(self):super().__init__('onsen')

    def model(self):
        self.earth()
        self.pond()
        self.flume()
        self.veranda()
        self.bathhouse()
        self.courtyard()
        self.entry()
        self.vegetation()

    def earth(self):
        self.lod=FAR
        self.box((0.,-.739,.0),(29.717,1.511,26.327),CHARCOAL,'stone')
        self.box((0.,.011,.0),(29.56,.068,26.193),'938772','stone')
        self.solid((0.,-.53,.0),(29.61,1.18,26.237))
        self.lod=MID
        for x,z,w,d in [(-12.994,.14,3.047,23.741),(.0,-11.738,27.06,1.943),
                        (13.18,-.13,2.926,23.91),(-5.738,7.061,4.514,5.223),(.0,-7.072,11.591,2.831)]:
            self.patio(x,.051,z,w,d,'69643e','stone')
        # A staggered run of broad worn flagstones into the garden.
        for i in range(8):
            x=.237*sin(i*2.13)
            self.outcrop((x,.026,12.423-i*.911),(1.316,.061,.473),'898479',9,i*.017,.0)
        for i in range(26):
            x=7.92+i*.677 if i<12 else -10.84+(i-12)*.142
            z=10.727-i*.712 if i<12 else 9.114-(i-12)*1.196
            if abs(x)>13.482:continue
            self.outcrop((x,.024,z),(.891,.076,1.04),self.rng.choice(ROCKS),7,i*2.4,.199)

    def pond(self):
        self.lod=MID
        for i in range(80):
            a=i*TAU/80;b=(i+1)*TAU/80
            pa=edge(a);pb=edge(b)
            # The stone lining stays slightly inside the true waterline.
            self.face([(0,.069,-1.8),(pa[0],.069,pa[2]),(pb[0],.069,pb[2])],UP,'stone','51706a')
            bottom=[(pa[0],.054,pa[2]),(pb[0],.054,pb[2])]
            q=[bottom[0],pa,pb,bottom[1]]
            self.face(q,radial((a+b)*.5),'stone',CHARCOAL)
            q=[POND,pa,pb]
            self.glazed(q,[UP]*3,[(x,z) for x,y,z in q],0)
        # Keep a gap at the foot bath. Other exposed perimeter segments
        # are caught by coarse rock collisions, the splash pebbles are not.
        for i in range(1,32):
            a=i*TAU/32
            if i in [1,31]:continue
            q=edge(a,1.015)
            x=q[0];z=q[2]
            k=self.rng.uniform(.82,1.338)
            h=self.rng.uniform(.492,.894)
            self.lod=MID
            self.outcrop((x,.294,z),(k,h,k*.813),self.rng.choice(ROCKS),9,a,self.rng.uniform(.104,.521),True)
            self.lod=NEAR
            for j in range(3):
                t=a+self.rng.uniform(-.126,.117)
                x,_,z=edge(t,self.rng.uniform(.813,1.112))
                r=self.rng.uniform(.146,.426)
                self.outcrop((x,.216,z),(r,.86*r,.783*r),self.rng.choice(ROCKS),7,a,.104)
            if i%2==1:
                x,_,z=edge(a,1.106)
                self.fronds((x,.271,z),.913,.676,'698337',11)
        self.lod=MID
        # Slightly paginated cedar rim with a submerged central seat.
        self.softbox((.0,.322,3.674),(3.792,.194,.718),.052,CEDAR,'wood')
        self.softbox((.0,.221,4.197),(3.997,.287,.493),.067,OILED,'wood')
        self.box((0.,.434,4.099),(3.997,.227,.312),OILED,'wood')
        for s in (-1,1):
            self.softbox((1.273*s,.446,3.623),(.811,.233,.821),.059,CEDAR,'wood')
            for j in range(4):
                self.patio(s*1.273,.564,3.341+j*.182,.763,.159,TEAK,'wood')
        self.solid((0.,.231,3.717),(3.72,.38,.734))
        for i in range(4):
            self.box((0.,.432,3.442+.158*i),(3.788,.025,.145),TEAK,'wood')
        for side in [-1,1]:
            self.outcrop((side*1.94,.243,3.993),(.823,.434,.929),'686453',8,.3*side,.174,True)
            self.beam((side*2.891,.27,3.911),(side*1.71,.219,4.11),.244,.496,'wood',OILED)
        self.lod=NEAR
        # Steam is one material and a small number of offset sheets. No
        # particle nodes, screen captures or per-frame transform updates.
        for i in range(11):
            a=i*2.398
            x=.719+4.311*sin(a)
            z=-2.133+3.142*cos(a)
            d=mul(radial(a*.41+1.22),self.rng.uniform(1.291,2.284))
            q=(x,.434,z)
            h=(0.,self.rng.uniform(1.521,2.669),0.)
            p=[sub(q,d),add(q,d),add(add(q,d),h),add(sub(q,d),h)]
            self.glazed(p,[unit(cross(d,UP))]*4,[(0.,0.),(1.,0.),(1.,1.),(0.,1.)],i+1)
        for i in range(18):
            p=radial_point((-.921,.48,-2.021),self.rng.uniform(1.41,3.922),i*2.4)
            r=.084*self.rng.uniform(.689,1.437)
            self.face([add(p,(0.,0.,-r)),add(p,(r*.631,.016,.0)),add(p,(0.,.003,r)),add(p,(-r*.46,.012,0.))],UP,'leaf','b76331')

    def flume(self):
        self.lod=MID
        for i,(x,z,a,b,c) in enumerate([(-4.857,-6.384,1.491,1.18,1.119),(-2.794,-7.145,1.136,1.674,1.516),
                (-1.174,-7.919,1.498,1.987,1.184),(.138,-8.036,1.417,1.376,1.289),
                (2.13,-7.51,1.502,1.371,1.137),(4.114,-6.336,1.713,.844,.981)]):
            self.outcrop((x,.364,z),(a,b,c),self.rng.choice(ROCKS),10,.291*i,.694,True)
        # Split bamboo from the mountain spring. Gravity carries a ribbon
        # of falling water from the lip into the ripples below.
        lip=(-2.177,1.827,-5.317)
        source=(-2.177,2.362,-8.676)
        self.pipe(source,lip,.183,'wood','938052',13,.172)
        for i in range(4):
            p=mid(source,lip,.193+i*.247)
            self.pipe(p,add(p,(0.,-.011,.076)),.197,'wood','615735',13,.191)
        self.disc(-2.177,1.829,-5.302,.141,'3f4432','shade',13)
        for s in (-1,1):
            x=-2.174+.214*s
            self.rod((x,.303,-5.936),(x,2.334,-5.936),.078,'6f5c36','wood',9,True)
            self.rod((x,1.752,-5.481),(x,2.129,-6.423),.041,'926b38','wood')
        self.rod((-2.479,1.788,-5.942),(-1.851,1.788,-5.942),.072,'6e5733','wood',9,True)
        for i in range(4):
            h=1.721+.041*i
            self.rod((-2.464,h,-5.844),(-1.889,h,-5.844),.014,BARK,'wood',6)
        def spout(t,v):
            r=.109-.043*t
            return (-2.177+v*r,1.794-1.359*t*t,-5.297+.648*t)
        for i in range(9):
            u=i/9.;v=(i+1)/9.
            for side in [-1,1]:
                q=[spout(u,0),spout(v,0),spout(v,side),spout(u,side)]
                self.glazed(q,[unit((.276*side,.733,u*2.77))]*4,[(.5,u),(.5,v),(.5+.5*side,v),(.5+.5*side,u)],1)
        self.lod=NEAR
        for i in range(34):
            a=i*2.399
            r=self.rng.uniform(.059,.39)
            p=radial_point((-2.177,.461,-4.648),r,a)
            self.rod(p,radial_point(p,.053,a,self.rng.uniform(.028,.146)),.012,'b8d9c9','porcelain',4)


    def canopy(self,w,d,eave,h,grass=False,roll=.154):
        self.lod=FAR
        def at(side,t,u):
            v=2*u-1
            y=eave+h*(1-t)+roll*pow(abs(v),7.)*t*t-.118*sin(pi*t)
            return (side*w*t*.5,y,d*(u-.5))
        for s in (-1,1):
            for j in range(11):
                a=j/11;b=(j+1)/11
                for k in range(4):
                    u=k/4;v=(k+1)/4
                    pts=[at(s,u,a),at(s,u,b),at(s,v,b),at(s,v,a)]
                    n=unit((s*(2*h/w+.076*cos(pi*u)),1.,.0))
                    uv=[(e*d,f*(w*.5+.18)) for e,f in [(a,u),(b,u),(b,v),(a,v)]]
                    mat='wood' if grass else 'roof'
                    tint0=THATCH if grass else '5c5c54'
                    self.face(pts,n,mat,tint0,uv=uv)
                    self.face([sub(q,(0.,.161,0.))for q in pts],mul(n,-1),'wood',CEDAR,uv=uv)
                self.beam(at(s,1.,a),at(s,1.,b),.226,.211,'wood',PAPYRUS if grass else BARK,RIGHT)
            self.lod=MID
            for v in (0.,1.):
                for u,t in pair(6):
                    self.beam(at(s,u,v),at(s,t,v),.294,.186,'wood',TEAK if grass else OILED,FWD)
                    self.rod(add(at(s,u,v),(0,.108,0)),add(at(s,t,v),(0,.108,0)),.087,
                             PAPYRUS if grass else CHARCOAL,'wood' if grass else 'stone',7)
            for i in range(4):
                t=(i+.5)/4
                self.rod(add(at(s,t,0.),(0,-.29,0)),add(at(s,t,1.),(0,-.29,0)),.104,OILED,'wood',7,True)
            if grass:
                # Long shaggy reed bundles and the coarse cords binding
                # the layered thatch. Extend tips past the eaves.
                self.lod=NEAR
                for i in range(67):
                    u=(i+.5)/67
                    q=at(s,1.,u)
                    length=self.rng.uniform(.18,.384)
                    mid=add(q,(-s*.661,.222,.02))
                    end=add(q,(s*length,-.061-length*.583,.039*sin(i*3.491)))
                    self.beam(mid,end,.107,d/59.,'wood',tint(THATCH,self.rng.uniform(.631,1.121)),FWD)
                for t in [.23,.5,.76]:
                    for j in range(7):
                        self.rod(add(at(s,t,j/7),(0,.052,0)),add(at(s,t,(j+1)/7),(0,.052,0)),.047,PAPYRUS,'wood',6)
                for i in range(47):
                    t=(i+.5)/47
                    r=self.rng.uniform(.012,.053)
                    self.rod(add(at(s,.01,t),(0,.061,.0)),add(at(s,1.,t),(0,.009,.0)),r,
                             tint(THATCH,self.rng.uniform(.53,1.)), 'wood',4)
            else:
                self.lod=NEAR
                for j in range(int(d/.226)):
                    u=(j+.5)/int(d/.226)
                    a=at(s,1.,u)
                    b=add(a,(s*.107,-.073,0.))
                    self.rod(add(a,(-s*.212,.084,0)),b,.089,'6d6759','stone',7,True)
            self.lod=FAR
        self.rod((0.,eave+h,-.511*d),(0.,eave+h,.511*d),.218,TEAK if grass else CHARCOAL,'wood' if grass else 'stone',9,True)

    def veranda(self):
        self.set_frame((-10.269,.0,-.658))
        self.canopy(3.891,18.246,3.061,1.123)
        self.lod=MID
        self.box((0.,.061,.0),(3.351,.046,18.474),OILED,'wood')
        for j in range(7):
            z=(j-3)*2.844
            self.box((0.,2.842,z),(3.512,.217,.168),OILED,'wood')
            for side in (-1,1):
                x=side*1.392
                self.pipe((x,.054,z),(x,3.193,z),.131,'wood',CEDAR,9,.114)
                self.softbox((x,.214,z),(.348,.344,.347),.039,'786d57','stone')
                self.solid((x,1.476,z),(.288,2.846,.289))
                self.beam((x,2.184,z),(side*.667,2.801,z),.119,.114,'wood',TEAK,FWD)
                self.box((x,2.646,z),(.466,.143,.244),TEAK,'wood')
            if j%2==1:
                self.rod((.173,2.831,z),(.173,2.478,z),.019,BARK)
                turning(self,(.173,2.039,z),[(0,.107),(.03,.133),(.069,.162),(.34,.169),(.391,.149),(.431,.107)],'lamp',PAPER,12)
        self.box((-1.37,1.122,.0),(.114,2.239,17.711),PAPYRUS,'rattan',True)
        self.box((-1.381,2.247,.0),(.188,.193,17.917),OILED,'wood')
        for i in range(4):
            z=-7.121+2.84*i
            for y in [.306,.879]:
                self.rod((1.401,y,z-1.414),(1.401,y,z+1.416),.078,OILED,'wood',8)
            self.solid((1.404,.511,z),(.147,.793,2.841))
            self.lod=NEAR
            for j in range(11):
                self.box((1.407,.606,z-1.166+j*.231),(.061,.533,.059),TEAK,'wood')
            self.lod=MID
        self.lod=NEAR
        for i in range(81):
            z=(i-40)*.224
            self.patio(0.,.091,z,3.279,.212,tint(TEAK,self.rng.uniform(.721,.963)),'wood')
        for i in range(57):
            z=(i-28)*.304
            self.rod((-1.267,.104,z),(-1.267,2.109,z),.039,TEAK,'wood',5)
        self.set_frame()
        self.bench((-10.147,.089,9.379),3.177)
        self.lod=MID
        self.box((0.,.068,-10.243),(21.617,.041,2.896),OILED,'wood')
        for i in range(8):
            x=(i-3.5)*2.94
            self.pipe((x,.071,-11.381),(x,2.421,-11.381),.134,'wood',CEDAR,9,.109)
            self.box((x,2.284,-11.388),(.369,.229,.397),BARK,'wood')
            if i>0:self.box((x-1.463,1.178,-11.384),(2.792,2.066,.122),PAPYRUS,'rattan')
        self.solid((0.,1.162,-11.389),(20.863,2.127,.256))
        self.box((.0,2.349,-11.384),(21.162,.187,.391),OILED,'wood')
        self.lod=NEAR
        for i in range(94):
            x=(i-46.5)*.227
            self.patio(x,.094,-10.247,.21,2.817,tint(CEDAR,self.rng.uniform(.781,1.061)),'wood')
            self.rod((x,.139,-11.272),(x,2.281,-11.272),.043,TEAK,'wood',5)
        for y in [.363,1.691]:
            self.rod((-10.314,y,-11.196),(10.319,y,-11.196),.062,OILED,'wood',7)

    def bucket(self,p,s=1.,towel=False):
        self.lod=NEAR
        x,y,z=p
        turning(self,p,[(0,.218*s),(.069*s,.223*s),(.339*s,.267*s),(.392*s,.267*s)],'wood',TEAK,14,lid=False)
        self.arc(p,.244*s,.041*s,.39*s,'wood',OILED,14,inner=True)
        self.halo(add(p,(0,.391*s,0)),.237*s,.267*s,SCREED,'wood',14)
        self.pipe(add(p,(0,.113*s,0)),add(p,(0,.117*s,0)),.249*s,'shade',BARK,13)
        for h,r in [(.073,.231),(.302,.275)]:
            self.cornice(add(p,(0,h*s,0)),r*s,.022*s,.028*s,CHARCOAL,'steel',14)
        self.rod((x-.241*s,y+.371*s,z),(x+.478*s,y+.517*s,z),.027*s,PAPYRUS,'wood',7)
        if towel:
            for j in range(2):
                self.pipe((x-.149*s,y+(.412+.119*j)*s,z-.061*s),(x+.183*s,y+(.413+.118*j)*s,z-.063*s),
                          .084*s,'cloth',MILK,11)
        else:
            self.pipe((x+.37*s,y+.47*s,z),(x+.37*s,y+.641*s,z),.124*s,'wood',TEAK,11)

    def bathhouse(self):
        self.set_frame((10.988,.0,-3.781))
        self.canopy(6.94,8.191,3.021,1.621,True)
        self.lod=MID
        self.box((.0,.061,.0),(6.094,.048,7.412),OILED,'wood')
        for s in [-1,1]:
            for z in (-3.358,.0,3.358):
                self.pipe((s*2.874,.104,z),(s*2.874,3.187,z),.151,'wood',CEDAR,9,.126)
                self.softbox((s*2.874,.188,z),(.386,.274,.384),.054,SLATE,'stone')
            self.box((s*2.894,1.471,.0),(.164,2.883,6.827),OILED,'wood',True)
            self.box((s*1.937,1.386,3.371),(1.953,2.628,.182),PAPYRUS,'rattan',True)
            self.box((s*.993,1.463,3.411),(.166,2.899,.204),CEDAR,'wood')
            self.box((s*1.911,1.363,3.478),(1.887,.152,.134),TEAK,'wood')
            self.box((s*2.866,2.961,.0),(.189,.237,7.467),BARK,'wood')
        self.box((.0,1.451,-3.393),(5.818,2.813,.194),CEDAR,'wood',True)
        self.box((.0,2.824,3.367),(6.177,.297,.21),OILED,'wood')
        self.box((.0,2.997,-3.367),(6.166,.279,.242),TEAK,'wood')
        self.blister(0.,2.854,3.543,1.526,.371,.131,BARK,'wood')
        self.lod=NEAR
        for j in range(29):
            self.patio(0.,.093,(j-14)*.249,6.041,.235,tint(TEAK,self.rng.uniform(.688,.996)),'wood')
        for side in (-1.,1.):
            for j in range(9):
                self.box((side*(1.168+.173*j),1.41,3.527),(.061,2.522,.057),CEDAR,'wood')
            for j in range(11):
                self.box((side*2.759,1.517,(j-5)*.578),(.108,2.816,.082),TEAK,'wood')
            # Short woven noren hang in front of the lintel, above
            # the player's line of sight when entering the changing room.
            for i in range(8):
                x=.067+.101*i
                def q(t,b):return (side*(x+.101*t),2.694-.506*b+.036*sin((i+t)*1.61)*b,3.521+.052*cos((i+t)*2.543))
                self.face([q(0,0),q(0,1),q(1,1),q(1,0)],FWD,'cloth','315852')
        self.lod=MID
        # Open lockers, folded robes and a privacy screen.
        for j in range(4):
            self.box((-2.248+1.071*j,1.174,-2.782),(.097,2.169,.72),TEAK,'wood')
        for j in range(4):
            self.box((-.662,.169+j*.667,-2.787),(3.394,.082,.752),TEAK,'wood')
        self.solid((-.666,1.164,-2.794),(3.446,2.147,.791))
        self.box((1.369,1.077,.344),(2.612,1.987,.141),PAPYRUS,'rattan',True)
        self.rail((1.369,1.077,.341),2.638,2.022,.102,.192,OILED,'wood')
        self.bench((.736,.092,1.838),2.731)
        self.lod=NEAR
        for j in range(9):
            if j in [1,3,8]:continue
            x=-1.726+(j%3)*1.073
            y=.214+(j//3)*.667
            self.softbox((x,y+.142,-2.771),(.871,.256,.581),.063,'bc905c','rattan')
            self.blister(x,y+.164,-2.469,.218,.064,.029,BARK,'wood')
            for k in range(j%3+1):
                self.softbox((x,y+.325+k*.069,-2.787),(.734,.073,.489),.031,FROST if k%2 else CREAM,'cloth')
        self.bucket((1.543,.528,1.816),.881,True)
        self.bucket((-1.901,.1,.254),1.24)
        self.rod((0.,3.422,.317),(0.,2.788,.317),.017,BARK)
        turning(self,(0.,2.426,.317),[(0.,.167),(.126,.232),(.282,.181),(.336,.104)],'lamp',PAPER,11)
        self.set_frame()


    def lantern(self,p,s=1.):
        self.lod=MID
        x,y,z=p
        turning(self,p,[(0,.366*s),(.089*s,.412*s),(.179*s,.311*s),(.254*s,.188*s),(.881*s,.162*s),
                    (.912*s,.232*s),(1.022*s,.368*s),(1.115*s,.339*s)],'stone',CHARCOAL,8)
        self.box((x,y+1.327*s,z),(.379*s,.463*s,.379*s),SOFT,'lamp')
        for a in [-1,1]:
            for b in [-1,1]:
                self.box((x+a*.211*s,y+1.316*s,z+b*.211*s),(.087*s,.492*s,.088*s),'695f51','stone')
        self.lathe(p,[(1.512*s,.424*s),(1.561*s,.591*s),(1.614*s,.534*s),(1.721*s,.279*s),
                    (1.828*s,.136*s),(1.909*s,.117*s),(1.994*s,.047*s)],'stone','695e50',8)
        self.solid((x,y+.749*s,z),(.614*s,1.436*s,.607*s))
        self.lod=NEAR
        for a in [-1.,1.]:
            self.box((x,y+1.34*s,z+.207*s*a),(.381*s,.03*s,.033*s),BARK,'wood')
            self.box((x+.207*s*a,y+1.34*s,z),(.036*s,.031*s,.379*s),BARK,'wood')

    def courtyard(self):
        self.lod=MID
        for s in [-1,1]:
            self.box((s*14.117,1.062,.0),(.146,2.013,24.597),PAPYRUS,'rattan',True)
            self.box((s*8.678,1.077,12.131),(10.957,2.044,.131),PAPYRUS,'rattan',True)
            self.box((s*14.118,2.133,.0),(.279,.18,24.791),OILED,'wood')
            self.box((s*8.692,2.153,12.125),(11.036,.167,.284),OILED,'wood')
            for i in range(9):
                self.pipe((s*14.101,.054,-12.017+i*3.023),(s*14.101,2.331,-12.017+i*3.023),.137,'wood',CEDAR,8)
            for i in range(5):
                x=s*(3.264+i*2.691)
                self.pipe((x,.057,12.124),(x,2.361,12.124),.146,'wood',CEDAR,9)
            self.lod=NEAR
            for i in range(44):
                x=s*(3.457+i*.237)
                self.rod((x,.081,12.224),(x,2.018,12.224),.036,TEAK,'wood',5)
            for y in [.387,1.589]:
                self.box((s*8.618,y,12.267),(10.623,.091,.097),CEDAR,'wood')
            self.lod=MID
        self.set_frame((8.278,.0,7.461))
        self.canopy(6.016,4.963,2.94,1.021,roll=.25)
        self.lod=MID
        self.box((.0,.067,.0),(5.331,.044,4.237),TEAK,'wood')
        for x in (-2.333,2.333):
            for z in (-1.811,1.811):
                self.pipe((x,.108,z),(x,3.191,z),.134,'wood',CEDAR,9,.109)
                self.solid((x,1.504,z),(.264,2.874,.264))
        for z in (-1.813,1.813):self.box((.0,2.819,z),(5.197,.231,.196),OILED,'wood')
        self.box((.0,1.258,-1.819),(4.784,2.447,.137),OILED,'wood',True)
        self.box((.0,2.474,1.831),(2.441,.457,.137),BARK,'wood')
        self.box((.0,.62,.863),(3.554,1.047,.803),OILED,'wood',True)
        self.softbox((.0,1.167,.863),(3.756,.122,.954),.054,TEAK,'wood')
        self.lod=NEAR
        for i in range(23):
            self.box(((i-11)*.14,.591,1.277),(.074,.857,.043),TEAK,'wood')
        self.blister(0.,.719,1.322,1.366,.267,.049,CHARCOAL,'wood')
        self.softbox((-.901,1.264,.927),(.616,.083,.361),.021,MILK,'paper')
        self.patio(-.899,1.312,.927,.596,.334,'c6ac76','paper')
        self.rod((-.77,1.331,1.001),(-.582,1.342,.819),.013,INK)
        self.blister(.991,1.389,.976,.521,.347,.254,'b19459','rattan')
        for i in range(3):self.pipe((.782,1.641,.947-i*.071),(1.199,1.634,.945-i*.071),.053,'cloth',MILK,11)
        self.set_frame()
        self.lantern((-3.871,.063,3.781),.772)
        self.lantern((4.058,.066,3.704),.863)
        self.lantern((6.691,.067,-5.177),.819)
        self.bucket((-1.334,.571,3.619),1.031,True)
        self.bucket((1.176,.571,3.624),.861)
        self.bench((4.113,.061,8.393),2.4)
        self.bucket((3.411,.496,8.416),.864,True)

    def entry(self):
        # A transverse roof over the entrance, with two locking crossbeams.
        self.set_frame((.0,.0,11.482),pi*.5)
        self.canopy(2.36,7.127,3.533,.762,roll=.243)
        self.set_frame()
        self.lod=MID
        for s in (-1,1):
            x=s*2.772
            self.pipe((x,.061,11.563),(x,3.904,11.563),.214,'wood',OILED,11,.186)
            self.softbox((x,.327,11.563),(.607,.535,.607),.079,'6c6151','stone')
            self.solid((x,1.616,11.563),(.557,3.117,.571))
            self.beam((x,2.414,11.517),(s*1.971,3.088,11.517),.189,.137,'wood',CEDAR,FWD)
            self.box((x,3.122,11.516),(.303,.387,2.078),TEAK,'wood')
            self.box((x,2.891,11.516),(.617,.244,1.567),CEDAR,'wood')
        self.box((0.,3.201,11.521),(6.653,.358,.421),OILED,'wood')
        self.blister(0.,3.194,12.586,4.42,.746,.511,CHARCOAL,'wood')
        self.rail((0.,3.196,12.588),4.467,.797,.066,.076,'b58e4a')
        self.box((0.,3.381,11.911),(3.369,.185,1.067),BARK,'wood')
        for s in [-1.,1.]:
            x=2.073*s
            self.rod((x,3.067,11.911),(x,2.527,11.911),.021,BARK)
            turning(self,(x,1.956,11.911),[(.0,.162),(.067,.223),(.439,.233),(.527,.194),(.573,.137)],'lamp',PAPER,14)
            self.pipe((x,1.927,11.911),(x,2.013,11.911),.156,'steel',BARK,12)
            self.pipe((x,2.466,11.911),(x,2.547,11.911),.159,'steel',BARK,12)
        self.lantern((-3.822,.073,12.377),.873)
        self.lantern((3.826,.073,12.371),.873)
        self.lod=NEAR
        for side in [-1,1]:
            x=side*2.772
            self.blister(x,1.707,11.817,.259,1.546,.139,BARK,'wood')
            self.blister(x,1.707,11.827,.229,1.487,.041,REDWOOD,'wood')
        self.box((-2.064,.416,5.628),(.184,.729,.126),BARK,'wood',True)
        self.softbox((-2.067,.956,5.711),(1.179,.714,.102),.047,OILED,'wood')
        self.blister(-2.067,.961,5.788,1.046,.611,.044,'dbc28d','paper')

    def vegetation(self):
        self.maple((-6.867,.073,5.647),5.81,3.436,1.463,0)
        self.maple((5.816,.062,-8.639),6.32,2.847,-1.166,1)
        self.bamboo((-12.96,.059,-5.776),5.273)
        self.bamboo((-12.678,.074,4.067),5.774,7)
        self.bamboo((11.867,.062,10.663),4.348,4)
        self.bamboo((4.611,.071,10.571),3.744,4)
        self.bamboo((-6.764,.074,-7.864),4.318,6)
        self.lod=NEAR
        for x,z in [(-7.127,5.726),(-6.477,6.134),(-6.981,7.617),
                     (-7.644,-5.411),(-5.423,-7.274),(6.058,4.214),(4.297,10.693),
                     (10.713,10.784),(6.519,-7.66),(-11.576,9.331)]:
            self.fronds((x,.073,z),.934,.841,'607339')
            self.outcrop((x+.251,.143,z+.21),(.696,.391,.552),'7c795d',8,.371,.633)
        for i in range(32):
            x=-7.667+3.292*self.rng.random()
            z=4.938+3.597*self.rng.random()
            self.fronds((x,.065,z),self.rng.uniform(.283,.553),.432,'828343',7)
