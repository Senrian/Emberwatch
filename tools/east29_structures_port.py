"""Intermodal wharf, straddle crane, container stacks and open bonded store."""
from east29_structures import *

PAINT='be5838'
FLAME='c97439'
GREASE='3d4140'
RAIL='67584a'

class Port(Structure):
    def skid(self,x,z,w,d):
        self.patio(x,.084,z,w,d,'827f74','stone')
        for t in (-1,1):
            self.patio(x+t*(w*.5-.123),.092,z,.127,d,'ddac38','plaster')
            self.patio(x,.093,z+t*(d*.5-.123),w,.127,'ddac38','plaster')

    def barrier(self,x,z,size):
        self.box((x,.514,z),(size,.913,.63),'aaa696','stone',True)
        for j in range(int(size/.641)):
            u=x-size*.5+.327+j*.641
            self.slot((u,.592,z+.319),(.322,.637,.032),YELLOW if j%2==0 else INK,'steel',-.341)
        for s in (-1,1):
            self.box((x+s*(size*.5-.279),1.026,z),(.199,.114,.179),ORANGE,'lamp')

    def railwalk(self,x,y,z,width,depth):
        self.box((x,y,z),(width,.194,depth),'77807d','steel')
        for i in range(4):
            w=width if i%2==0 else depth
            p=add((x,y,z),((.0,0,.5*depth),(.5*width,0,.0),(.0,0,-.5*depth),(-.5*width,0,.0))[i])
            d=RIGHT if i%2==0 else FWD
            for h in (.618,1.176):
                a=add(p,(0,h,0))
                self.rod(add(a,mul(d,-w*.5)),add(a,mul(d,w*.5)),.033,YELLOW,'steel',5)
            n=max(2,round(w/2.637))
            for j in range(n):
                a=add(p,mul(d,(j/n-.5)*w))
                self.rod(a,add(a,(0,1.182,0)),.031,YELLOW,'steel',5)

    def service_steps(self,x,z,y,h,wide=.616):
        for s in (-1,1):
            self.box((x+s*wide*.5,y+h*.5,z),(.061,h,.064),'aa8d49','steel')
        for j in range(1,round(h/.356)):
            yy=y+.359*j
            self.rod((x-wide*.5,yy,z),(x+wide*.5,yy,z),.025,'c1a050','steel',5)

    def freight(self,x,y,z,w,c,detail=1):
        """Corrugated transport box. Rotating the parent frame can face
        either the wide side or the end doors out to the loading aisle."""
        h=2.596;d=2.444
        self.lod=FAR
        self.box((x,y+h*.5,z),(w-.016,h-.035,d-.035),c,'steel',True)
        self.lod=MID
        darker=tint(c,.68);light=tint(c,1.091)
        for s in (-1,1):
            zz=z+d*.5*s
            for hh in (.081,h-.081):
                self.box((x,y+hh,zz),(w,.131,.086),darker,'steel')
            for k in (-1,1):
                self.box((x+k*(w*.5-.079),y+h*.5,zz),(.151,h,.143),light,'steel')
            # One panel per face. The material supplies the stamped
            # relief at the same pitch for 20 and 40 foot containers.
            self.lod=FAR
            face=zz+s*.017
            left=x-w*.5+.14
            right=x+w*.5-.14
            self.face([(left,y+.117,face),(left,y+h-.117,face),
                       (right,y+h-.117,face),(right,y+.117,face)],
                      mul(FWD,s),'corrugated',light,axes=(RIGHT,UP))
            self.lod=MID
            self.lod=NEAR
            # Shipping stencil and a four-bar company mark, painted on
            # the corrugations. No logos or real container identifiers.
            for k in range(4):
                a=x+s*(-w*.5+.46+k*.185)
                hh=.23+.091*k
                self.slot((a,y+1.787+hh*.5,zz+s*.053),(.129,hh,.021),CREAM,'paper',-.14*s)
            for k in range(3):
                self.box((x+w*.5-.579,y+2.071-.103*k,zz+.053*s),(.618-.079*k,.072,.033),CREAM,'paper')
            self.lod=MID
            xx=x+w*.5*s
            for k in (-1,1):
                zz=z+k*.596
                self.box((xx,y+1.283,zz),(.073,2.414,1.063),darker,'steel')
                self.box((xx+s*.039,y+1.29,zz),(.074,2.276,.977),c,'steel')
                if detail and y<5.:
                    self.lod=NEAR
                    for f in (-1,1):
                        a=(xx+s*.114,y+.134,zz+.308*f)
                        b=add(a,(0,2.317,0))
                        self.rod(a,b,.034,ALU,'steel',4)
                        self.box((a[0]+s*.023,y+.935,a[2]-.108*f),(.069,.063,.263),STONE,'steel')
                        for h0 in (.26,2.301):
                            self.box((a[0],y+h0,a[2]),(.079,.118,.119),GREY,'steel')
                    for h0 in (.491,1.957):
                        self.box((xx+s*.083,y+h0,zz+k*.54),(.145,.173,.141),ALU,'steel')
                    self.lod=MID
            self.lod=NEAR
            self.box((xx+s*.097,y+1.904,z-.603),(.062,.334,.364),WHITE,'paper')
            self.box((xx+s*.146,y+1.732,z+.591),(.043,.23,.219),YELLOW,'paper')
        self.lod=FAR

class Crane(Port):
    """Portal crane on running rails. The south side is its landside end."""
    def __init__(self):
        super().__init__('crane')
        self.box((0,-.169,6.713),(53.738,.459,36.272),'928c7b','stone',True)
        self.bogies()
        self.tower()
        self.jib()
        self.validate()

    def bogies(self):
        for side in (-1,1):
            z=7.817+side*10.637
            self.lod=FAR
            self.box((0,.105,z),(52.12,.083,.28),RAIL,'steel')
            self.box((0,8.26,z),(20.342,.961,.966),PAINT,'steel')
            for k in (-1,1):
                x=k*10.7
                self.box((x,1.513,z),(7.371,1.371,1.618),PAINT,'steel',True)
                self.box((x,2.281,z),(5.011,.191,1.772),FLAME,'steel')
                self.lod=MID
                for f in (-1,1):
                    for j in (-1,1):
                        xx=x+f*2.331+j*.656
                        self.pipe((xx,.779,z-.796),(xx,.779,z+.796),.655,'steel',GREASE,12)
                        self.pipe((xx,.778,z-.841),(xx,.778,z+.841),.314,'steel',ALU,10)
                        self.box((xx,1.753,z+.808),(.467,.224,.114),YELLOW,'steel')
                    self.box((x+f*3.696,.918,z),(.118,.895,1.603),YELLOW,'steel')
                self.railwalk(x,2.371,z,7.341,2.134)
                self.lod=NEAR
                for f in (-1,1):
                    self.box((x+.136*f,1.328,z+.873),(.194,.776,.111),SLATE,'steel')
                    for j in range(3):
                        self.box((x+f*(1.041+j*.573),1.858,z+.886),(.401,.094,.087),CREAM,'paper')
                if side>0:
                    self.service_steps(x+k*2.469,z+1.137,.16,2.225)
                    self.barrier(x,21.472,5.146)
                self.lod=FAR
                self.portal(x,z,k,side)
            self.lod=NEAR
            for j in range(42):
                self.box(((j-20.5)*1.207,.076,z),(.246,.046,.722),RAIL,'steel')
        self.lod=MID
        for s in (-1,1):
            self.patio(s*6.316,.073,5.807,.132,32.597,YELLOW,'steel')
            self.box((s*5.571,.511,21.146),(.311,.849,.328),YELLOW,'steel',True)
            self.box((s*5.571,.683,21.146),(.324,.157,.34),INK,'steel')

    def portal(self,x,z,k,side):
        a=(x,2.356,z)
        b=(k*4.716,22.983,side*9.174+7.817)
        self.box((x,2.427,z),(2.311,.562,1.718),PAINT,'steel')
        self.beam(a,b,1.473,1.276,'steel',PAINT)
        self.solid((x-k*.897,5.313,z-side*.237),(2.764,6.069,1.551))
        self.lod=MID
        for f in (-1,1):
            self.beam(add(a,(f*.662,0,.0)),add(b,(f*.662,0,.0)),.137,1.421,'steel',FLAME)
        self.beam(mid(a,b,.271),(k*4.771,21.63,7.247),.711,.889,'steel',PAINT,RIGHT)
        self.beam(mid(a,b,.384),(-k*2.871,22.292,z-side*1.214),.443,.661,'steel',PAINT)
        for f in (0,1,2):
            self.beam(mid(a,b,.113+f*.119),mid(a,b,.142+f*.119),1.563,1.32,'steel',CREAM)
        self.lod=FAR

    def tower(self):
        self.lod=FAR
        for s in (-1,1):
            p=(s*3.369,54.719,.632)
            a=(s*4.449,22.147,-1.216)
            b=(s*4.317,22.147,16.754)
            self.beam(a,p,1.343,1.208,'steel',PAINT,RIGHT)
            self.beam(b,p,1.034,1.166,'steel',PAINT,RIGHT)
            self.beam((s*4.639,22.382,-2.456),(s*4.639,22.382,17.491),1.696,1.344,'steel',FLAME,RIGHT)
            self.pipe(add(p,(-.651,0,0)),add(p,(.651,0,0)),.864,'steel',GREY,12)
            self.rod(p,(s*3.459,31.371,-23.17),.139,SLATE)
            self.rod(p,(s*3.461,31.363,-12.963),.127,SLATE)
            self.rod(p,(s*3.464,31.344,23.068),.28,PAINT)
            for j in range(6):
                v=j/6.
                t=(j+1)/6.
                if j%2==0:v,t=t,v
                self.beam(mid(a,p,v),mid(b,p,t),.31,.317,'steel','ac4d35',RIGHT)
            self.lod=MID
            self.rod(add(p,(0,.617,0)),add(p,(0,1.343,0)),.086,ALU)
            self.rod(add(p,(0,1.274,0)),add(p,(0,1.561,0)),.147,'ed3926','red',7,True)
            for a0 in (a,b):
                for j in (0,1,2):
                    self.beam(mid(a0,p,.691+j*.099),mid(a0,p,.738+j*.099),1.394,1.24,'steel',WHITE,RIGHT)
            self.lod=FAR
        self.box((0,54.513,.652),(7.629,1.387,1.518),PAINT,'steel')
        self.box((0,43.712,.226),(7.413,.815,1.394),PAINT,'steel')
        self.box((0,21.879,7.61),(10.453,1.072,19.997),'ab4631','steel')
        self.lod=MID
        self.railwalk(0,53.951,.813,9.154,3.459)
        self.railwalk(0,23.023,7.751,12.171,20.443)
        self.service_steps(5.491,.637,23.176,7.941)
        for s in (-1,1):
            self.beam((-s*4.53,22.614,-1.543),(s*3.368,43.624,.254),.374,.326,'steel','ac4a32')
            self.box((s*3.471,26.231,10.978),(.643,6.143,.636),PAINT,'steel')
            self.box((s*3.471,26.231,5.527),(.643,6.143,.636),PAINT,'steel')

    def jib(self):
        # Telescoping spreader on the waterside, counterweight at the rear.
        self.lod=FAR
        for side in (-1,1):
            x=side*3.421
            for h in (29.11,31.457):
                self.box((x,h,-.369),(.636,.481,48.451),PAINT,'steel')
            for j in range(19):
                z=-24.386+j*2.678
                self.box((x,30.273,z),(.367,2.423,.362),FLAME,'steel')
                if j<18:
                    p=(x,29.128 if j%2==0 else 31.461,z)
                    q=(x,31.461 if j%2==0 else 29.128,z+2.678)
                    self.beam(p,q,.224,.269,'steel','a64c31',RIGHT)
                if side==1 and j%3==0:self.box((0,31.342,z),(7.423,.312,.312),PAINT,'steel')
        self.box((0,33.441,15.582),(7.111,4.168,10.321),'d8d8c9','steel')
        self.box((0,35.55,15.538),(7.332,.232,10.517),'b44835','steel')
        self.box((0,27.287,20.118),(7.453,3.331,6.832),'aa5738','steel')
        self.box((0,28.614,-15.717),(8.899,1.182,4.014),'8c4531','steel')
        self.box((0,12.66,-15.717),(12.437,.897,2.521),YELLOW,'steel')
        self.box((0,13.186,-15.717),(6.94,.414,1.749),FLAME,'steel')
        for s in (-1,1):
            self.pipe((s*2.93,27.65,-15.715),(s*3.361,27.65,-15.715),.711,'steel',ALU,9)
            for r in (-1,1):
                self.rod((s*2.921,27.641,-15.717+r*.685),(s*3.496,13.402,-15.717+r*.646),.063,INK)
                self.box((s*5.913,12.183,-15.715+r*1.043),(.652,.626,.408),GREASE,'steel')
            self.box((s*4.817,12.691,-14.438),(.843,.519,.083),INK,'steel')
        self.box((4.47,26.626,-15.824),(2.347,3.166,3.58),CREAM,'steel')
        self.box((4.47,28.212,-15.836),(2.587,.238,3.792),PAINT,'steel')
        self.lod=MID
        self.surface(4.47,26.792,-14.,2.081,1.839,GLASS,'tower',3,1)
        self.box((5.671,26.659,-15.896),(.137,2.092,3.126),'4d797e','steel')
        self.box((4.471,26.615,-17.663),(2.138,2.281,.161),'355365','steel')
        for s in (-1,1):
            self.railwalk(s*3.646,31.743,15.716,1.081,11.118)
            for j in range(10):
                self.box((s*3.596,33.783,15.585+(j-4.5)*.941),(.093,1.453,.586),'365763','steel')
            for j in range(4):
                self.box((s*3.779,27.424+j*.347,20.119),(.134,.108,6.16),'6b3f32','steel')
            self.pipe((s*3.416,28.934,-24.411),(s*3.416,29.329,-24.411),.174,'red','ef3827',8)
        self.railwalk(4.671,25.156,-15.814,3.718,4.014)
        for j in range(9):
            self.box((3.675,30.277,15.513+j*.627),(.043,1.224,.374),CREAM,'paper')

class Containers(Port):
    def __init__(self):
        super().__init__('containers')
        self.box((0,-.169,.0),(39.865,.457,27.613),'868075','stone',True)
        palette=['244e74','ab4c35','225c5d','a05b3e','9a4636','c09347','aaac9f','46627b']
        self.skid(0.,.0,7.261,27.269)
        # Mixed FEUs and TEUs. The centre lane is continuous at X = 0,
        # two lateral breaks give sight lines and room to circle a stack.
        for side in (-1,1):
            for j,z in enumerate((-10.783,-7.963,-2.883,-.071,5.136,7.937,10.738)):
                x=10.767*side
                size=12.192
                is_short=(j==3 and side>0) or (j==5 and side<0)
                if is_short:
                    x+=side*3.062
                    size=6.058
                count=([5,3,3,1,2,3,2] if side>0 else [4,4,2,3,2,1,1])[j]
                for k in range(count):
                    self.freight(x,.063+2.6*k,z,size,self.rng.choice(palette),k<2)
            self.lod=MID
            self.patio(side*18.306,.074,0,.119,26.221,YELLOW,'plaster')
            self.lod=NEAR
            for j in range(7):
                self.patio(side*3.034,.094,10.932-3.677*j,.187,1.421,WHITE,'plaster')
            self.barrier(side*17.092,12.724,3.626)
        self.validate()


class Warehouse(Port):
    """Through-access dispatch desk, pallet aisles and a parked fork truck."""
    def __init__(self):
        super().__init__('warehouse')
        self.box((0,-.138,0),(45.574,.413,31.737),'929286','stone',True)
        self.envelope()
        self.racks()
        self.desk()
        self.forklift()
        self.validate()

    def envelope(self):
        self.lod=FAR
        self.box((0,5.427,-13.39),(43.762,10.781,.257),'778487','steel',True)
        for s in (-1,1):
            self.box((21.774*s,5.421,0),(.267,10.766,26.863),'788789','steel',True)
            self.box((13.614*s,5.41,13.387),(16.481,10.782,.264),'6d8082','steel',True)
            self.box((13.624*s,1.174,13.429),(16.497,2.246,.337),GREY,'stone')
            self.box((21.748*s,1.167,.0),(.417,2.241,26.96),GREY,'stone')
            self.box((10.68*s,7.881,13.515),(22.403,.39,.46),'285a69','steel')
            self.box((10.73*s,10.458,13.592),(22.337,.472,.574),'34585e','steel')
            self.beam((0,15.419,0),(22.528*s,10.717,0),.353,28.617,'steel','355969')
            self.face([(21.948*s,.273,-13.191),(21.948*s,10.507,-13.191),
                       (21.948*s,10.507,13.224),(21.948*s,.273,13.224)],mul(RIGHT,s),'corrugated','a9b4af',axes=(FWD,UP))
            self.surface(13.634*s,5.028,13.541,16.356,5.366,'adbbaf','corrugated',16.356,5.366)
            self.lod=MID
            for k in range(7):
                z=-12.932+k*4.291
                self.box((21.496*s,5.424,z),(.31,10.797,.34),'395460','steel')
                self.beam((.0,14.946,z),(21.719*s,10.369,z),.302,.336,'steel','3d555c')
                self.beam((.0,10.263,z),(21.591*s,10.263,z),.236,.267,'steel','435359')
                for j in range(5):
                    x=j*3.86
                    a=(s*x,10.248,z)
                    b=(s*(x+1.946),14.761-(x+1.946)*.211,z)
                    self.beam(a,b,.141,.217,'steel','40565b')
                    self.beam(b,(s*(x+3.856),10.263,z),.148,.221,'steel','455460')
            self.set_frame((s*21.979,0,.0),pi*.5*s)
            self.surface(0,8.674,.099,25.398,2.589,'456770','tower',15,1)
            self.rail((0,8.676,.179),25.521,2.727,.116,.201,SLATE)
            for j in range(7):
                self.blister(-12.891+j*4.268,5.364,.163,.139,10.693,.289,SLATE)
            self.set_frame()
            self.lod=FAR
        self.box((0,8.915,13.387),(11.243,3.742,.294),'60787a','steel')
        self.blister(0,8.718,13.956,20.872,2.417,.532,'315d68')
        self.blister(0,10.023,14.171,21.061,.296,.613,ALU)
        self.blister(0,7.442,15.214,21.781,.289,2.131,'344952')
        for s in (-1,1):
            face=[(-21.897,10.583,s*13.438),(0,15.332,s*13.438),(21.897,10.583,s*13.438)]
            self.face(face,mul(FWD,s),'corrugated','c4ccc1',axes=(RIGHT,UP))
            self.face(face,mul(FWD,-s),'steel','889189')
            self.lod=MID
            self.beam((0,15.409,s*14.219),(22.666,10.722,s*14.219),.513,.317,'steel','346470')
            self.beam((0,15.409,s*14.219),(-22.666,10.722,s*14.219),.513,.317,'steel','346470')
            self.box((0,10.767,s*13.649),(43.741,.26,.687),'3c5f66','steel')
            self.box((0,12.338,s*13.542),(9.168,2.267,.193),SLATE,'steel')
            for j in range(8):
                self.box((0,11.44+j*.257,s*13.692),(9.137,.128,.212),ALU,'steel')
            self.lod=FAR
        self.lod=MID
        self.blister(0,9.799,14.241,20.603,.097,.487,WHITE,'lamp')
        self.box((0,6.873,13.136),(10.873,.76,.857),'7b8580','steel')
        self.box((0,6.331,13.095),(10.419,.947,.15),'9dafaa','steel')
        self.box((0,5.838,13.164),(10.624,.131,.253),YELLOW,'steel')
        for j in range(4):
            self.blister(0,6.021+j*.193,13.211,10.452,.041,.093,ALU)
        for s in (-1,1):
            self.box((5.324*s,3.247,13.461),(.249,6.317,.384),SLATE,'steel')
            self.box((5.373*s,1.381,13.692),(.226,2.653,.196),YELLOW,'steel')
            for j in range(4):
                self.slot((5.368*s,.532+j*.572,13.797),(.235,.279,.037),INK,'steel',-.236)
            self.rail((14.706*s,3.195,13.701),7.438,6.234,.302,.278,SLATE)
            self.blister(14.706*s,3.133,13.657,7.134,5.982,.236,'89928f')
            self.blister(14.706*s,6.297,14.079,7.718,.533,.662,'426067')
            self.blister(14.706*s,6.016,14.033,6.947,.079,.317,WARM,'lamp')
            self.blister(14.706*s,3.76,13.72,6.866,.636,.07,GLASS,'tower')
            self.blister(14.706*s,.205,13.816,7.197,.197,.223,INK)
            self.rod((s*20.683,.196,13.806),(s*20.683,10.57,13.806),.091,ALU)
            self.lod=NEAR
            for j in range(24):
                self.blister(14.706*s,.359+j*.231,13.687,6.904,.071,.147,ALU)
            for k in (-1,1):
                x=14.706*s+k*3.16
                self.pipe((x,.053,14.889),(x,1.048,14.889),.143,'steel',YELLOW,8)
                self.solid((x,.548,14.889),(.291,1.021,.291))
                for j in (0,1):
                    self.pipe((x,.411+.301*j,14.889),(x,.558+.301*j,14.889),.156,'steel',INK,8)
            self.lod=MID
            self.blister(s*8.271,4.674,13.799,2.977,1.379,.168,'d6d5bf')
            for j in range(4):
                self.plane(s*8.271,4.977-j*.208,13.83,2.191-.311*j,.113,[RED,CHAR,CHAR,CHAR][j],'paper')
            self.box((s*20.147,5.414,1.451),(.558,10.53,.566),'425c62','steel',True)
            self.box((s*20.147,1.527,1.451),(.611,2.957,.614),YELLOW,'steel')
        # Service shutter in the back wall, bollards, emergency door.
        self.blister(0,3.761,-13.147,11.783,7.332,.281,SLATE)
        self.blister(0,3.511,-13.103,10.941,6.797,.219,ALU)
        self.blister(0,7.136,-12.975,11.381,.749,.313,'365b63')
        self.blister(0,.249,-12.937,10.944,.311,.283,INK)
        self.blister(0,6.721,-12.856,9.641,.144,.366,WARM,'lamp')
        for s in (-1,1):
            self.blister(s*5.238,2.441,-12.913,.297,4.616,.151,SLATE)
            self.blister(s*5.238,1.337,-12.79,.311,2.476,.198,YELLOW)
            self.blister(s*7.026,1.407,-13.039,1.756,2.649,.334,'37635c')
            self.blister(s*7.026,2.941,-13.01,1.026,.317,.309,'48765a','lamp')
            self.blister(s*7.027,1.331,-12.893,1.371,.086,.227,ALU)
        self.lod=NEAR
        for j in range(26):
            self.plane(0,.573+j*.23,-13.072,10.339,.043,SLATE)
        self.lod=MID
        self.skid(0,1.511,8.241,27.07)
        for j in range(4):
            z=10.31-5.683*j
            for s in (-1,1):
                x=s*9.396
                self.box((x,10.08,z),(6.217,.417,.696),SLATE,'steel')
                self.box((x,9.848,z),(5.893,.137,.546),'e9ecdf','lamp')
                self.box((x,10.552,z),(.109,.716,.112),ALU,'steel')
        self.lod=NEAR
        for k in (-1,1):
            self.patio(k*1.936,.097,.932,.082,24.632,GREY,'steel')
            for j in range(8):
                self.patio(k*3.784,.101,-10.611+j*3.21,.273,1.879,WHITE,'steel')

    def racks(self):
        # Pair of long pallet-storage rows. No stacked cargo across the
        # loading aisle or in the dispatcher / customer access corridor.
        for s in (-1,1):
            for idx,x in enumerate((9.266,17.832)):
                self.set_frame((s*x,0,-6.413),-s*pi*.5)
                self.lod=FAR
                self.solid((0,3.969,0),(10.736,7.838,2.679))
                for j in range(5):
                    for t in (-1,1):
                        self.box(((j-2)*2.663,4.028,t*1.217),(.131,7.959,.161),'365c69','steel')
                for j in range(3):
                    y=.421+j*2.514
                    self.box((0,y,0),(10.739,.191,2.599),FLAME,'steel')
                    for k in range(4):
                        xx=(k-1.5)*2.648
                        c=self.rng.choice(['bba47c','937d5d','c2af89','b19974','aca68f'])
                        if idx==0 and self.rng.random()<.173:continue
                        self.lod=MID
                        self.box((xx,y+.213,0),(2.334,.248,2.137),PINE,'wood')
                        for t in (-1,1):
                            self.box((xx+t*.731,y+.216,1.072),(.523,.087,.038),BROWN,'shade')
                        h=self.rng.uniform(1.183,1.928)
                        self.box((xx,y+.32+h*.5,0),(2.226,h,2.066),c,'plaster')
                        self.lod=NEAR
                        for t in (-1,1):
                            self.box((xx+t*.598,y+.327+h*.5,1.047),(.065,h,.059),GREY,'steel')
                        self.blister(xx+.548,y+.494,1.112,.421,.209,.059,WHITE,'paper')
                        self.plane(xx+.496,y+.54,1.121,.217,.048,CHAR,'paper')
                        self.plane(xx+.478,y+.471,1.121,.163,.031,CHAR,'paper')
                        self.lod=FAR
                self.lod=MID
                for k in (-1,1):
                    for j in range(3):
                        y=.391+j*2.514
                        self.beam((5.336*k,y,-1.231),(5.336*k,y+2.563,1.236),.11,.104,'steel',GREY,RIGHT)
                        self.beam((5.336*k,y,1.231),(5.336*k,y+2.563,-1.236),.11,.104,'steel',GREY,RIGHT)
                self.set_frame()

    def desk(self):
        self.lod=MID
        self.box((7.082,.562,5.416),(4.417,.979,.862),'4e7077','steel',True)
        self.box((7.082,1.082,5.416),(4.679,.095,1.079),'bdbdb1','steel')
        self.box((7.082,.379,5.859),(4.339,.067,.037),'b79455','steel')
        self.box((7.082,.751,5.869),(2.567,.292,.081),WHITE,'steel')
        self.blister(7.082,.75,5.916,2.195,.181,.023,'5b7d7a')
        self.box((9.34,.569,3.422),(.731,.988,3.283),'456068','steel',True)
        self.box((9.34,1.089,3.427),(.82,.089,3.321),GREY,'steel')
        self.box((7.024,1.415,1.772),(5.227,2.667,.276),'58757e','steel',True)
        self.blister(7.024,1.851,1.955,4.978,1.489,.074,CREAM,'paper')
        self.rail((7.024,1.849,1.971),5.045,1.549,.062,.137,ALU)
        self.lod=NEAR
        for j in range(5):
            self.plane(6.971,2.087-j*.163,1.963,4.121-.251*j,.055,SLATE,'paper')
        for j in range(4):
            self.plane(6.008+j*.474,1.844,1.976,.031,1.119,RED,'paper')
        self.box((8.371,1.227,5.401),(.127,.24,.124),CHAR,'steel')
        self.softbox((8.371,1.538,5.441),(.951,.586,.136),.043,'242c2f','steel')
        self.box((8.371,1.276,5.112),(.671,.191,.182),INK,'steel')
        self.box((8.371,1.537,5.362),(.859,.471,.024),'4196ad','bulb')
        self.wire((8.364,1.272,5.512),(8.841,1.19,5.237),.092,.012,INK)
        self.softbox((5.702,1.188,5.378),(1.146,.126,.786),.042,ALU,'steel')
        self.box((5.702,1.427,5.378),(.752,.359,.614),'b4986e','plaster')
        self.box((5.607,1.443,5.378),(.116,.367,.628),'846845','paper')
        self.patio(5.876,1.611,5.417,.21,.326,CREAM,'paper',.172)
        self.softbox((6.774,1.139,5.281),(.761,.068,.356),.038,INK,'steel')
        for i in range(3):
            self.patio(6.773,1.183,5.189+i*.089,.62,.042,STONE,'steel')
        for j in range(5):
            self.box((9.137,1.388,2.619+j*.134),(.436,.497,.104),[BLUE,SLATE,RED,BLUE,AQUA][j],'paper')
            self.box((8.915,1.371,2.619+j*.134),(.021,.194,.082),WHITE,'paper')
        self.plant((9.171,1.129,4.331),.837,.214,'598047','936345')
        self.lod=MID
        for j in range(3):
            self.box((12.814,.582+j*1.039,6.73),(3.847,.976,2.194),'bfa587','plaster',True)
            for s in (-1,1):
                self.box((12.814+s*.896,.602+j*1.039,6.73),(.078,.993,2.217),GREY,'steel')
        self.lod=MID
        for j in range(4):
            self.box((17.114+(j%2)*1.872,.928,3.774+j//2*2.008),(1.612,1.719,1.714),self.rng.choice([PINE,OAK,CREAM]),'wood',True)

    def forklift(self):
        self.lod=MID
        self.set_frame((-9.311,.071,6.847),.4)
        self.solid((0,1.173,-.737),(1.584,2.421,3.188))
        self.solid((0,.169,1.598),(1.209,.331,1.661))
        self.softbox((0,.803,-.823),(1.516,1.247,2.448),.17,YELLOW,'steel')
        self.softbox((0,1.201,-1.612),(1.608,.839,1.102),.211,'d68d31','steel')
        self.box((0,1.413,-.284),(1.498,.464,1.437),CHAR,'steel')
        for s in (-1,1):
            for j in (-1,1):
                y=.404 if j==1 else .358
                z=-.613+j*.942
                self.pipe((s*.618,y,z),(s*.926,y,z),y,'steel',INK,12)
                self.pipe((s*.931,y,z),(s*.955,y,z),y*.579,'steel',ALU,10)
                self.pipe((s*.944,y,z),(s*.983,y,z),y*.274,'steel',GREY,10)
            self.beam((s*.641,1.457,-1.321),(s*.641,2.864,-1.103),.113,.098,'steel',GREASE,RIGHT)
            self.beam((s*.641,1.121,.337),(s*.641,2.861,.144),.108,.101,'steel',GREASE,RIGHT)
            self.box((s*.53,1.651,.661),(.152,3.164,.168),SLATE,'steel')
            self.box((s*.41,1.657,.787),(.110,2.923,.127),GREASE,'steel')
            self.box((s*.397,.428,.958),(.17,.747,.117),CHAR,'steel')
            self.box((s*.397,.133,1.678),(.171,.099,1.576),ALU,'steel')
        self.box((0,2.916,-.521),(1.546,.118,1.531),GREASE,'steel')
        self.box((0,3.162,.661),(1.181,.184,.191),SLATE,'steel')
        self.box((0,.738,.894),(1.326,.182,.159),ALU,'steel')
        self.box((0,.419,.894),(1.346,.218,.173),GREASE,'steel')
        self.lod=NEAR
        self.rod((0,.497,.638),(0,2.617,.638),.093,ALU)
        self.rod((0,.467,.626),(0,1.632,.626),.14,GREASE)
        self.pipe((.437,2.941,-.91),(.437,3.186,-.91),.111,'lamp',ORANGE,9)
        self.softbox((0,1.73,-.709),(.782,.167,.742),.083,INK,'steel')
        self.softbox((0,2.051,-1.016),(.788,.687,.138),.066,INK,'steel')
        self.rod((0,1.597,.137),(0,2.029,-.046),.042,SLATE)
        for t,u in pair(14):
            def wheel(q):
                return (.249*cos(q*2*pi),2.034+.079*sin(q*2*pi),-.046+.171*sin(q*2*pi))
            self.rod(wheel(t),wheel(u),.023,INK,'steel',5)
        for s in (-1,1):
            self.box((.537*s,1.466,-2.136),(.154,.179,.102),RED,'lamp')
            self.box((.629*s,2.849,.253),(.159,.12,.145),WARM,'lamp')
            self.rod((.543*s,1.562,-.017),(.541*s,1.858,.04),.016,ALU)
        self.set_frame()
