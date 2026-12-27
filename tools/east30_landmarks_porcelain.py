"""The Kiln Gate porcelain gallery, formed by a continuous everted rim."""
from east30_landmarks_base import *

INK='1f3f61'
TILE='dee4e0'
RIM='b9985d'
WALL='b5bdb9'
N=80

def ring(t,rx,rz,h,center=-1.1):
    return (sin(t)*rx,h,center+cos(t)*rz)

def normal(t,rx,rz):
    return unit((sin(t)/rx,0,cos(t)/rz))

class Porcelain(Place):
    def __init__(self):super().__init__('porcelain')

    def model(self):
        self.rim()
        self.skylight()
        self.ground()
        self.foyer()
        self.exhibition()
        self.counter(8.49,7.14,4.314)
        self.bench((-6.712,.061,6.28),3.746)
        self.bench((5.838,.061,-9.821),3.459)
        self.bench((-5.838,.061,-9.821),3.459)

    def rim(self):
        self.lod=FAR
        # The sculpted edge turns outward at the lip and folds back under
        # its own shadow. A shallow saddle rises over the central rooflight.
        sections=[(0.,1.,TILE,'porcelain'),(.078,.97,FROST,'porcelain'),
                  (.097,.971,INK,'steel'),(.538,.984,TILE,'porcelain'),
                  (.733,1.,TILE,'porcelain'),(.824,1.021,FROST,'porcelain'),
                  (.867,1.031,INK,'steel'),(.984,1.032,TILE,'porcelain'),(1.,1.03,RIM,'steel')]
        def shell(a,u,r):
            top=13.131+2.118*sin(2.*a-.64)+1.502*cos(3.*a+.52)
            bottom=6.114+.51*cos(2.*a)
            return ring(a,26.672*r,17.66*r,bottom+(top-bottom)*u)
        def vertex(j,index,segment):
            a=j*TAU/N
            u,r,c,m=sections[index]
            x=sections[max(0,index-1)];y=sections[min(len(sections)-1,index+1)]
            # The cobalt band at the foot of the rim has a sharp crease.
            # Smooth only along the edge, never across the return.
            if segment in (1,2):
                x=sections[segment-1];y=sections[segment]
            elif segment==3 and index==2:
                x=sections[2];y=sections[3]
            q=shell(a,u,r)
            tangent=sub(shell(a+.008,u,r),shell(a-.008,u,r))
            up=sub(shell(a,y[0],y[1]),shell(a,x[0],x[1]))
            return q,unit(cross(tangent,up)),(j*1.661,-q[1])
        for j in range(N):
            a=TAU*j/N;b=TAU*(j+1)/N
            for i in range(1,len(sections)):
                q,n,uv=zip(vertex(j,i-1,i),vertex(j+1,i-1,i),vertex(j+1,i,i),vertex(j,i,i))
                self.face(q,n,sections[i][3],sections[i][2],uv=uv)
            lower=[shell(a,0.,1.),shell(b,0.,1.),ring(b,21.684,12.196,5.818),ring(a,21.684,12.196,5.818)]
            n=unit(cross(sub(lower[1],lower[0]),sub(lower[3],lower[0])))
            self.face(lower,n if n[1]<0. else mul(n,-1),'wood','a87d58')
            inner=[ring(a,21.684,12.196,5.818),ring(b,21.684,12.196,5.818),
                   ring(b,21.684,12.196,8.143),ring(a,21.684,12.196,8.143)]
            self.face(inner,mul(radial((a+b)*.5),-1),'paper',MILK)
            def roof(t,u):
                h=shell(t,1.,1.03)
                p=mid(h,radial_point((0,13.78,-4.),5.718,t),u)
                return add(p,(0,-1.63*sin(u*pi),0))
            for u,v in pair(4):
                q=[roof(a,u),roof(b,u),roof(b,v),roof(a,v)]
                n=unit(cross(sub(q[1],q[0]),sub(q[3],q[0])))
                self.face(q,n if n[1]>0 else mul(n,-1),'steel','a0acac')
            q=[inner[3],inner[2],radial_point((0,11.614,-4.),5.719,b),radial_point((0,11.614,-4.),5.719,a)]
            self.face(q,unit((-.19*sin(a),-1.,-.19*cos(a))),'paper',TILE)
            self.lod=MID
            lamp=ring(a,23.733,14.418,5.922)
            self.rod(lamp,ring(b,23.733,14.418,5.922),.046,LIGHT,'lamp',5)
            if j%2==0:
                ribs=[add(roof(a,k*.25),(0,.03,0)) for k in range(5)]
                for p,q in zip(ribs,ribs[1:]):self.beam(p,q,.049,.087,'steel',ALU)
                self.rod(inner[3],radial_point((0,11.55,-4.),5.718,a),.061,'b8ada1','steel',5)
            self.rod(shell(a,.091,.97),shell(a,.559,.984),.018,'92a4a9','steel',5)
            self.lod=NEAR
            # Nine metres of cobalt-painted relief follow each broad wave.
            # The UV origin is shared by neighbouring facade panels.
            def print_point(t,u):
                r=.971+.013*(u-.097)/.441
                return shell(t,u,r+.002)
            coords=[(a,.12),(b,.12),(b,.517),(a,.517)]
            q=[print_point(t,u) for t,u in coords]
            ns=[normal(t,26.672,17.66) for t,u in coords]
            uv=[(t*20./TAU,(u-.12)/.397)for t,u in coords]
            self.glazed(q,ns,uv,5)
            self.lod=FAR

    def skylight(self):
        p=(0.,0.,-4.)
        self.lod=FAR
        # An elliptical ring of roof lights, with exposed rafters inside.
        self.arc(p,5.717,11.607,14.407,'paper',TILE,48,inner=True)
        self.arc(p,5.879,13.764,14.416,'steel',SLATE,48)
        self.halo((0,14.417,-4.),5.708,5.897,RIM,'steel',48)
        self.lod=MID
        self.cornice((0,11.614,-4.),5.78,.446,.274,RIM,'steel',48)
        self.cornice((0,11.38,-4.),5.596,.108,.144,WARM,'lamp',48)
        for j in range(24):
            a=j*TAU/24;b=(j+1)*TAU/24
            eave=radial_point(p,5.82,a,14.421)
            cap=radial_point(p,.714,a,16.109)
            self.beam(eave,cap,.186,.16,'steel',SLATE)
            self.face([eave,radial_point(p,5.82,b,14.421),
                       radial_point(p,.714,b,16.109),cap],unit((.27*sin(a),1.,.27*cos(a))),'clear','86aabf')
            if j%2==0:
                h=8.72+1.229*cos(a*2.)
                point=radial_point(p,3.22,a,h)
                self.rod(point,radial_point(p,3.22,a,15.319),.012,BASALT,'steel',5)
                turning(self,point,[(.0,.092),(.047,.119),(.817,.125),(.856,.066)],'lamp','ffdfae',10)
        self.pipe((0,15.977,-4.),(0,16.24,-4.),.807,'steel',BRONZE,24,.771)
        self.lod=NEAR
        for dy,r in [(5.887,2.94),(6.521,3.51),(7.388,3.83)]:
            self.cornice((0,dy,-4.),r,.054,.069,BRONZE,'steel',32)
            self.cornice((0,dy-.041,-4.),r-.006,.042,.021,'fbe9cb','bulb',32)
            for a in range(3):
                top=radial_point(p,r-.027,a*TAU/3,14.993)
                self.rod(top,radial_point(p,r-.027,a*TAU/3,dy),.013,BASALT,'steel',5)

    def ground(self):
        self.lod=FAR
        self.box((0.,-.573,-.107),(55.877,1.151,36.88),SLATE,'stone')
        self.box((0.,.018,-.107),(55.519,.051,36.461),WALL,'stone')
        self.box((0.,.032,18.943),(19.41,.064,3.909),STONE,'stone')
        self.solid((0.,-.48,-.107),(55.519,1.048,36.461))
        self.solid((0.,-.48,18.943),(19.41,1.06,3.909))
        for j in range(N):
            a=TAU*j/N;b=TAU*(j+1)/N
            def site(t,y):
                return ring(t,22.609,13.511,y)
            pa=site(a,Y);pb=site(b,Y)
            self.face([(0,Y,-1.1),pa,pb],UP,'marble','d5cdbb')
            if j in (0,1,N-2,N-1):continue
            upper=(site(a,5.847),site(b,5.847))
            n=normal((a+b)*.5,22.609,13.511)
            section=min(j,N-1-j)
            opaque=12<=section<=21 or section>=33 or section in (8,9,25,26)
            q=[pa,pb,upper[1],upper[0]]
            self.lod=FAR
            self.solid(mid(pa,upper[1]),(abs(pa[0]-pb[0])+.124,5.78,abs(pa[2]-pb[2])+.124))
            if opaque:
                self.face(q,n,'tile',TILE)
                self.face([sub(v,mul(n,.087)) for v in q],mul(n,-1),'paper',FROST)
            self.lod=MID
            if not opaque:
                self.face(q,n,'clear','93b0ba')
                self.beam(site(a,1.127),site(b,1.127),.066,.043,'steel',RIM,UP)
                self.beam(site(a,3.761),site(b,3.761),.098,.084,'steel',STEEL,UP)
            self.beam(site(a,.213),site(b,.213),.287,.301,'stone',GREY,UP)
            self.beam(site(a,5.713),site(b,5.713),.219,.286,'steel',BASALT,UP)
            self.pipe(pa,upper[0],.147 if j%4==0 else .067,'steel',RIM if j%4==0 else BASALT,9)
            if opaque:
                self.lod=NEAR
                facing=unit(sub(pb,pa))
                for idx in range(3):
                    v=add(mid(pa,pb,.166+.334*idx),mul(n,.131))
                    self.block(add(v,(0,2.954,0)),(.113,5.62,.408),'porcelain',TILE,(facing,UP,n))
                h=site((a+b)*.5,4.797)
                self.pipe(sub(h,mul(n,.101)),sub(h,mul(n,.429)),.069,'steel',BRONZE,7)
                bottom=sub(h,mul(n,.411))
                self.pipe(sub(bottom,(0,.217,0)),bottom,.124,'steel',SLATE,9)
                self.pipe(sub(bottom,(0,.23,0)),sub(bottom,(0,.205,0)),.107,'bulb',WARM,10)
            self.lod=FAR
        self.lod=MID
        for side in (-1,1):
            for x in (12.314,20.923):
                self.pipe((x*side,.057,15.756),(x*side,.547,15.756),.978,'stone',BASALT,18,.851)
                self.pipe((x*side,.537,15.756),(x*side,.587,15.756),.841,'shade',BROWN,17)
                self.solid((x*side,.393,15.756),(1.464,.668,1.464))
                self.cornice((x*side,.593,15.756),.921,.073,.103,RIM,'steel',18)
                self.lod=NEAR
                self.plant((x*side,-.012,15.756),1.438,.247,'3a692d',BASALT)
                for i in range(7):
                    p=radial_point((x*side,.193,15.756),.529,TAU*i/7)
                    leaf='648648' if i%2 else '718943'
                    self.plant(p,.942,.176,leaf,BASALT,flowers='eaab61' if i%3==0 else 0)
                self.lod=MID
            self.bench((side*16.633,.044,15.667),4.237)
            self.lod=MID
            for i in range(3):
                x=(5.831+i*.47)*side
                self.patio(x,.073,18.541,.061,4.648,RIM,'steel')
        for z in [4.1,11.76]:
            r=z+3.884
            for edge in [r,r+.177]:self.halo((0,.069,-4.),edge,edge+.034,RIM,'steel',56,(-1.126,1.126))

    def foyer(self):
        self.lod=FAR
        # Recessed entry under an engraved bronze fascia.
        self.softbox((0,6.277,14.054),(15.907,.447,4.672),.127,MILK,'porcelain')
        self.blister(0,5.66,15.928,14.706,1.372,.444,INK)
        for h in (5.027,6.24):
            self.blister(0,h,15.961,14.779,.062,.136,RIM)
        for side in (-1.,1.):
            x=side*6.982
            self.pipe((x,.04,15.111),(x,6.291,15.111),.324,'porcelain',TILE,19,.252)
            self.solid((x,3.077,15.111),(.617,6.101,.617))
            self.lod=MID
            self.pipe((x,.036,15.111),(x,.669,15.111),.369,'steel',RIM,19,.341)
            self.pipe((x,5.918,15.111),(x,6.095,15.111),.391,'steel',RIM,17,.438)
            self.box((side*3.464,2.922,12.273),(.169,5.784,.217),BASALT,'steel')
            self.surface(side*2.687,2.151,12.311,1.472,4.171,'91aba7','clear')
            self.solid((side*2.687,2.151,12.311),(1.538,4.166,.091))
            self.rail((side*2.687,2.151,12.311),1.545,4.176,.077,.129,BRONZE)
            self.box((side*2.687,1.137,12.311),(1.482,.086,.176),INK,'steel')
            self.rod((side*2.176,.916,12.458),(side*2.176,1.812,12.458),.032,BRONZE)
            for y in (.946,1.784):
                self.rod((side*2.176,y,12.312),(side*2.176,y,12.458),.017,BRONZE)
            self.lod=FAR
        self.lod=MID
        self.blister(.0,4.318,12.481,7.277,.197,.415,SLATE)
        self.surface(.0,5.173,12.317,7.113,1.492,'82a9ad','clear')
        self.patio(.0,.075,12.216,6.759,1.924,JADE,'paper')
        for j in range(5):
            self.blister((j-2)*2.147,5.967,14.327,1.392,.037,1.248,'ffddb1','lamp')
        self.lod=NEAR
        for j in range(7):
            self.patio(0,.081,11.582+j*.177,6.373,.036,'223a3a','paper')
        for side in (-1,1):
            self.blister(side*4.588,1.136,15.219,1.424,2.11,.224,SLATE)
            self.solid((side*4.588,1.132,15.096),(1.418,2.143,.25))
            self.blister(side*4.588,1.341,15.246,1.224,1.466,.051,TILE,'paper')
            self.plane(side*4.588,1.919,15.25,1.178,.227,JADE,'paper')
            x=side*4.588
            self.plane(x,.699,15.258,1.061,.022,RIM,'paper')
            self.plane(x,1.207,15.258,1.061,.012,INK,'paper')
            if side<0.:
                # A two-colour woodblock of the gallery's signature vase.
                profile=[(.0,.085),(.022,.091),(.066,.109),(.159,.14),(.199,.137),
                         (.241,.122),(.314,.043),(.372,.042),(.417,.054)]
                for (a,r),(b,s) in zip(profile,profile[1:]):
                    self.face([(x-r,1.264+a,15.26),(x+r,1.264+a,15.26),
                               (x+s,1.264+b,15.26),(x-s,1.264+b,15.26)],FWD,'paper',INK)
                for h,r in [(.063,.186),(.082,.206),(.244,.21),(.341,.077)]:
                    self.plane(x,1.268+h,15.265,r,.01,MILK,'paper')
                self.disc(x,1.43,15.265,.05,MILK,'paper')
            else:
                # A plan of the six display cases and central collection.
                self.disc(x,1.511,15.259,.081,INK,'paper')
                self.disc(x,1.511,15.263,.049,RIM,'paper')
                for side0 in (-1,1):
                    for i in range(3):
                        self.plane(x+side0*(.166+.114*i),1.507-.046*i,15.26,.082,.061,JADE,'paper')
                self.plane(x,1.689,15.26,.642,.026,INK,'paper')
                self.plane(x+.166,1.298,15.26,.141,.038,JADE,'paper')


    def exhibition(self):
        self.lod=MID
        # The central exhibition vessel has a deep foot and a flared neck.
        p=(0,Y,-4.)
        self.pipe(p,(0,.339,-4.),1.688,'stone',BASALT,32,1.538)
        self.pipe((0,.327,-4.),(0,.389,-4.),1.516,'lamp','ffdfaa',32)
        self.pipe((0,.389,-4.),(0,.952,-4.),1.344,'steel',INK,32)
        self.pipe((0,.922,-4.),(0,1.023,-4.),1.449,'porcelain',MILK,32)
        self.solid((0,2.058,-4.),(2.638,4.011,2.659))
        for r in [2.11,2.361,4.782]:
            self.halo((0,.069,-4.),r,r+.053,RIM,'steel',48)
        self.lod=NEAR
        self.vase((0,1.022,-4.),[(0,.49),(.038,.564),(.13,.563),(.159,.54),(.313,.561),
            (.646,.713),(.957,.883),(1.192,.962),(1.445,.973),(1.631,.926),
            (1.84,.817),(2.031,.664),(2.197,.489),(2.317,.361),(2.437,.301),
            (2.716,.287),(2.856,.306),(2.981,.331),(3.073,.397),(3.121,.402)],0,54)
        self.blister(0,.693,-2.627,1.087,.328,.16,BRONZE)
        self.blister(0,.691,-2.621,1.009,.297,.077,INK)
        # Long double-ended cabinets with concealed LED strips. Leave a
        # generous central aisle between them for visitors and the guide.
        for side in (-1,1):
            for index in range(3):
                x=side*(7.142+5.297*index)
                y=.065
                z=-3.91+2.514*index
                self.lod=MID
                self.softbox((x,.519,z),(2.945,.907,1.674),.071,INK,'steel')
                self.softbox((x,.961,z),(3.223,.11,1.839),.031,WALL,'marble')
                self.blister(x,.861,z+.861,2.638,.046,.037,'ffe6bc','lamp')
                self.solid((x,1.472,z),(3.221,2.927,1.833))
                for d in (-1,1):
                    self.surface(x,1.953,z+.863*d,3.093,1.912,'bed2ce','clear')
                    self.face([(x+1.546*d,1.005,z-.863),(x+1.546*d,2.908,z-.863),
                               (x+1.546*d,2.908,z+.863),(x+1.546*d,1.005,z+.863)],
                              (d,0,0),'clear','9aaeaf')
                    for f in (-1,1):
                        self.box((x+1.549*d,1.954,z+.864*f),(.031,1.909,.03),RIM,'steel')
                self.softbox((x,2.969,z),(3.203,.152,1.849),.031,INK,'steel')
                self.blister(x,.633,z+.887,1.819,.226,.118,'243e47')
                self.box((x,2.886,z),(2.681,.041,.816),WARM,'lamp')
                self.lod=NEAR
                for j in range(3):
                    i=(index*3+j+(2 if side<0 else 0))%5
                    px=x+(j-1)*.917
                    back=.173 if j==1 else -.197
                    h=.213 if j==1 else .023
                    q=(px,1.01+h,z+back)
                    if j==1:self.softbox((px,1.113,z+back),(.731,.207,.691),.034,'714934','wood')
                    if i==0:
                        profile=[(0,.207),(.04,.224),(.146,.216),(.359,.258),(.617,.271),
                                (.776,.249),(.857,.196),(.929,.08),(1.063,.077),(1.087,.09)]
                    elif i==1:
                        profile=[(0,.123),(.041,.152),(.194,.261),(.417,.315),(.529,.295),
                                (.674,.22),(.762,.113),(.822,.149),(.857,.163)]
                    elif i==2:
                        profile=[(0,.141),(.049,.172),(.157,.249),(.313,.283),(.416,.274),
                                (.539,.171),(.644,.088),(.879,.074),(.931,.089)]
                    elif i==3:
                        profile=[(0,.151),(.041,.15),(.089,.244),(.183,.302),(.248,.314),(.276,.327)]
                    else:
                        profile=[(0,.159),(.032,.158),(.185,.113),(.417,.167),(.633,.234),
                                 (.791,.216),(.834,.156),(.949,.177),(1.,.196)]
                    self.vase(q,profile,i,19)
                    self.patio(px,1.019,z+.611,.414,.147,SLATE,'paper')
                    self.patio(px,1.021,z+.577,.219,.017,'dbd6ba','paper')
                    self.patio(px,1.021,z+.636,.327,.012,'dbd6ba','paper')
        self.lod=MID
        # Gallery screen and a sequence of fired cobalt tile murals.
        self.box((0,3.193,-12.61),(16.783,6.284,.551),'2b4154','steel',True)
        self.blister(.0,2.945,-12.254,14.316,3.439,.286,MILK,'porcelain')
        for s in (-1,1):
            self.blister(0,2.947+1.744*s,-12.233,14.703,.069,.122,BRONZE)
            self.blister(7.236*s,2.947,-12.232,.064,3.551,.13,BRONZE)
        self.lod=NEAR
        for j in range(8):
            x=(j-3.5)*1.796
            for k in range(2):
                y=2.957+(k-.5)*1.694
                q=[(x-.889,y-.837,-12.227),(x+.889,y-.837,-12.227),
                   (x+.889,y+.837,-12.227),(x-.889,y+.837,-12.227)]
                t=j*.125
                uv=[(t,.5*k),(t+.125,.5*k),(t+.125,.5+.5*k),(t,.5+.5*k)]
                self.glazed(q,[FWD]*4,uv,6)
        self.plant((7.937,.074,-11.414),1.814,.477,'638350','7d6754')
        self.plant((-7.937,.074,-11.414),1.814,.477,'638350','7d6754')
