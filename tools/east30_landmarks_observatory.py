"""Mountain observatory. All optical elements share one inclined axis."""
from east30_landmarks_base import *

CENTRE=(-4.,0.,-1.588)
R=9.146
CUT=.2423
BASE=5.726
RADIUS=9.668
ENAMEL='edece3'
NIGHT='273b4c'
SKY='397c99'
DEEP='1a2634'
PEWTER='b4c1bf'
SUNSET='d77b35'
REDLIGHT='ff8065'
FOCUS=(-4.,1.52,1.04)
AXIS=unit((0.,.687,-.727))
ACROSS=(0.,-AXIS[2],AXIS[1])

class Observatory(Place):
    def __init__(self):super().__init__('observatory')

    def model(self):
        self.foundation()
        self.dome()
        self.annex()
        self.telescope()
        self.sky_map()
        self.counter(5.12,5.83,3.977)
        self.bench((10.784,Y,8.234),3.826)
        self.bench((-8.482,Y,3.357),3.463)
        self.orrery()
        self.mast()
        self.console()

    def foundation(self):
        self.lod=FAR
        self.box((0,-.692,.44),(30.885,1.428,25.528),'716f69','stone')
        self.box((0,.019,.44),(30.776,.079,25.442),'a99f94','stone')
        self.solid((0,-.45,.44),(30.881,1.02,25.425))
        # Three-quarter circular drum. The last quadrant opens directly
        # into the glazed arrival hall. The telescope is visible at entry.
        n=56
        for j in range(n):
            angle=TAU*j/n
            end=TAU*(j+1)/n
            def at(t,y,r=R):return radial_point(CENTRE,r,t,y)
            pa=at(angle,.078)
            pb=at(end,.078)
            self.face([(-4.,.079,-1.588),pa,pb],UP,'paper','676a69')
            if j<n//4:continue
            dx=abs(pa[0]-pb[0]);dz=abs(pa[2]-pb[2])
            self.solid(mid(pa,at(end,BASE)),(dx+.176,BASE,dz+.176))
            self.lod=FAR
            # Blackout window blinds alternate with white fired cladding.
            window=j in (15,16,18,19,34,35,37,38,40,41,46,47,49,50,52,53)
            if window:
                for a,b in [(.049,1.36),(3.462,BASE)]:
                    self.arc(CENTRE,R,a,b,'tile',FROST,1,angle,end)
                self.arc(CENTRE,R-.102,1.356,3.465,'glass','425769',1,angle,end)
            else:
                self.arc(CENTRE,R,.05,BASE,'tile',FROST,1,angle,end)
            self.arc(CENTRE,R-.136,.041,BASE,'steel',NIGHT,1,angle,end,True)
            self.lod=MID
            for h,w,c in [(.259,.401,SLATE),(1.312,.098,STEEL),(3.48,.176,DEEP),(4.021,.579,SKY)]:
                self.beam(at(angle,h,R+.067),at(end,h,R+.067),.169,w,'steel',c,UP)
            if window:
                self.rod(at(angle,1.357),at(angle,3.462),.038,PEWTER,'steel',6)
                self.rod(at(end,1.357),at(end,3.462),.038,PEWTER,'steel',6)
            # Maintenance ribs, low-level red illumination and cable duct.
            self.rod(at(angle,.118,R-.188),at(angle,BASE,R-.188),.063,SLATE,'steel',7)
            if j%3==0:
                self.beam(at(angle,.426,R-.215),at(end,.426,R-.215),.113,.077,'red',REDLIGHT,UP)
            if j%6==2:
                self.beam(at(angle,3.717,R-.175),at(end,3.717,R-.175),.714,.117,'steel',BASALT,UP)
                self.beam(at(angle,3.614,R-.256),at(end,3.614,R-.256),.043,.049,'bulb',WARM,UP)
        self.lod=FAR
        self.cornice((-4.,5.423,-1.588),R+.391,.882,.49,NIGHT,'steel',n)
        self.lod=MID
        self.cornice((-4.,5.742,-1.588),R+.616,.342,.147,STEEL,'steel',n)
        self.cornice((-4.,5.041,-1.588),R+.107,.413,.164,SILVER,'steel',n)
        self.cornice((-4.,4.981,-1.588),R-.311,.132,.042,'f2ba8a','lamp',n)
        for side in (-1,1):
            for j in range(3):
                self.patio(side*(1.74+.104*j),.088,11.388,.039,3.47,ENAMEL,'steel')
        self.halo((-4.,.085,-1.588),6.49,6.574,'d1c5a5','steel',56)

    def dome(self):
        # Spherical sectors are parameterised around the east-west axis,
        # cutting a parallel-sided slot that follows the optical meridian.
        def v(t,a):return (sin(t),cos(t)*sin(a),cos(t)*cos(a))
        def where(t,a,rad=RADIUS):
            return add(add(CENTRE,(0,BASE,0)),mul(v(t,a),rad))
        n=36
        def strip(t,u,j):
            a=pi*j/n;b=pi*(j+1)/n
            knots=[(t,a),(t,b),(u,b),(u,a)]
            uv=[(s*RADIUS,h*RADIUS) for s,h in knots]
            norms=[v(s,h) for s,h in knots]
            self.face([where(s,h)for s,h in knots],norms,'steel','c5cdcc',uv=uv)
            self.face([where(s,h,RADIUS-.196)for s,h in knots],[mul(q,-1) for q in norms],'steel',DEEP,uv=uv)
        self.lod=FAR
        for side in (-1,1):
            for i in range(13):
                t=side*(CUT+(pi*.5-CUT)*i/13)
                u=side*(CUT+(pi*.5-CUT)*(i+1)/13)
                for j in range(n):strip(t,u,j)
        for j in range(n):
            if 8<=j<34:continue
            for i in range(5):strip(-CUT+i*2*CUT/5,-CUT+(i+1)*2*CUT/5,j)
        for side in (-1,1):
            self.lod=FAR
            a=side*CUT
            for j in range(n):
                t=j*pi/n;u=(j+1)*pi/n
                self.beam(where(a,t,RADIUS+.128),where(a,u,RADIUS+.128),.754,.388,'steel',NIGHT,RIGHT)
                self.lod=MID
                self.beam(where(a,t,RADIUS+.517),where(a,u,RADIUS+.517),.058,.412,'steel',SILVER,RIGHT)
                self.beam(where(a,t,RADIUS-.314),where(a,u,RADIUS-.314),.112,.456,'steel',SLATE,RIGHT)
                if j%4==0 and j>=8:
                    self.rod(where(a,t,RADIUS+.437),where(a,t,RADIUS-.28),.069,STEEL)
                self.lod=FAR
            # Stationary half of the shutter. The inner leaf is nested
            # beneath it; two rolled edges follow the rails across the crown.
            for j in range(8):
                a=pi*j/n;b=pi*(j+1)/n
                for u,vv in pair(3):
                    knots=[(side*u*CUT,a),(side*vv*CUT,a),(side*vv*CUT,b),(side*u*CUT,b)]
                    self.face([where(s,t,RADIUS+.291)for s,t in knots],[v(s,t)for s,t in knots],'steel',PEWTER)
            self.lod=MID
            for j in range(8):
                a=j*pi/n;b=(j+1)*pi/n
                self.rod(where(side*.002,a,RADIUS+.288),where(side*.002,b,RADIUS+.288),.033,SLATE)
                if j in (2,4,6):
                    self.beam(where(0,a,RADIUS+.298),where(side*CUT,a,RADIUS+.298),.151,.109,'steel',ALU)
            for j in [8,34]:
                a=j*pi/n
                self.beam(where(0,a,RADIUS-.02),where(side*CUT,a,RADIUS-.02),.552,.576,'steel',INK,unit(v(0,a)))
            for i in range(1,9):
                alpha=side*(CUT+(pi*.5-CUT)*i/13)
                count=18 if i==8 else 27
                self.tube([where(alpha,pi*j/count,RADIUS+.014) for j in range(count+1)],.022,SILVER,'steel',5)
            for j in range(1,n,4):
                a=j*pi/n
                points=[where(side*(CUT+(pi*.5-CUT)*i/9),a,RADIUS-.212)for i in range(10)]
                self.tube(points,.095,SLATE,'steel',6)
                self.lod=NEAR
                points=[where(side*(CUT+(pi*.5-CUT)*i/11),a,RADIUS+.019)for i in range(12)]
                self.tube(points,.023,STEEL,'steel',5)
                self.lod=MID
            self.pipe((-4.+side*2.319,15.817,-1.588),(-4.+side*2.319,16.139,-1.588),.104,'steel',INK,9)
            self.pipe((-4.+side*2.319,16.079,-1.588),(-4.+side*2.319,16.341,-1.588),.117,'red',REDLIGHT,11,.081)


    def annex(self):
        # A radial soffit closes the changing gap between a circular drum
        # and a right-angled lobby. No overhead slab crosses the aperture.
        x0=-4.;x1=14.667;z0=-1.588;z1=10.324
        self.lod=FAR
        corner=atan2(x1-x0,z1-z0)
        angles=[i*pi/28 for i in range(15)]+[corner]
        angles.sort()
        for a,b in zip(angles,angles[1:]):
            def where(t,y,outer):
                r=min((z1-z0)/max(.001,cos(t)),(x1-x0)/max(.001,sin(t))) if outer else R-.119
                return radial_point(CENTRE,r,t,y)
            for h,c,mat,sign in [(5.5,GREY,'steel',1),(5.099,'b8b5a9','paper',-1),(.068,'a7a59c','tile',1)]:
                q=[where(a,h,False),where(b,h,False),where(b,h,True),where(a,h,True)]
                self.face(q,(0,sign,0),mat,c)
        self.box((5.33,5.333,10.374),(19.016,.544,.446),NIGHT,'steel')
        self.box((14.71,5.333,4.366),(.415,.544,12.223),NIGHT,'steel')
        self.box((9.778,5.333,-1.614),(10.128,.544,.319),NIGHT,'steel')
        self.box((-4.,5.333,8.847),(.373,.544,3.08),NIGHT,'steel')
        self.box((-4.,2.583,8.937),(.261,5.137,3.142),'e6e1d4','tile',True)
        self.box((9.832,2.58,-1.588),(9.832,5.179,.339),FROST,'tile',True)
        self.box((14.676,2.587,.174),(.311,5.127,3.611),FROST,'tile',True)
        self.box((7.339,4.681,10.298),(14.664,.92,.31),ENAMEL,'tile')
        self.box((14.656,4.691,6.11),(.306,.914,8.433),ENAMEL,'tile')
        self.box((-1.951,4.681,10.298),(4.112,.92,.311),ENAMEL,'tile')
        # Shade the entrance and protect the glass at ground level.
        self.softbox((2.67,4.983,10.817),(14.186,.332,2.414),.091,FROST)
        self.blister(1.338,4.319,11.562,11.323,1.061,.29,NIGHT)
        self.blister(1.34,3.833,11.594,11.532,.063,.128,BRONZE)
        self.lod=MID
        self.blister(5.367,5.289,10.638,18.36,.061,.087,COOL)
        self.blister(1.329,3.784,11.478,10.976,.043,.174,LIGHT,'lamp')
        self.box((-3.771,2.587,10.299),(.457,5.131,.492),SKY,'steel',True)
        self.box((14.543,2.587,10.283),(.312,5.17,.439),SKY,'steel',True)
        self.box((11.581,.528,10.316),(6.143,.935,.214),SLATE,'stone',True)
        self.box((14.676,.537,6.137),(.294,.963,8.543),SLATE,'stone',True)
        for end in (-1,1):
            x=end*2.588
            self.rail((x,1.953,10.344),1.919,3.76,.094,.157,INK)
            self.surface(x,1.953,10.315,1.839,3.671,'90adba','clear')
            self.solid((x,2.129,10.328),(1.97,4.111,.161))
            self.box((x,1.168,10.344),(1.94,.084,.194),SKY,'steel')
            self.rod((x-end*.706,1.063,10.53),(x-end*.706,1.885,10.53),.038,BRONZE)
            for y in (1.121,1.815):self.rod((x-end*.706,y,10.364),(x-end*.706,y,10.538),.027,SLATE)
        self.box((0.,3.876,10.351),(7.342,.119,.243),INK,'steel')
        self.surface(.0,4.073,10.312,7.311,.398,'7aa4a8','clear')
        self.solid((9.038,2.151,10.293),(11.221,4.181,.214))
        self.solid((14.684,2.606,6.168),(.241,3.593,8.827))
        self.surface(6.033,2.14,10.327,4.999,4.176,'8eb0bb','clear')
        self.surface(11.535,2.614,10.327,6.186,3.226,'8eb0bb','clear')
        for i in range(8):
            self.box((3.558+1.548*i,2.15,10.333),(.103,4.219,.167),DEEP,'steel')
        self.box((9.071,3.322,10.356),(10.995,.112,.184),DEEP,'steel')
        self.box((6.03,1.164,10.361),(4.869,.12,.191),SKY,'steel')
        self.set_frame((14.677,0.,6.081),pi*.5)
        self.surface(0.,2.606,.0,8.312,3.299,'8eb0bb','clear')
        for i in range(7):
            self.box(((i-3)*1.388,2.601,.037),(.101,3.391,.159),DEEP,'steel')
        for y in (1.041,3.314,4.213):
            self.box((.0,y,.04),(8.482,.126,.161),DEEP,'steel')
        self.set_frame()
        self.box((0.,.077,10.279),(5.484,.023,2.116),NIGHT,'paper')
        for z in (3.411,7.806):
            self.box((9.726,5.047,z),(6.913,.093,.217),SKY,'steel')
            self.box((9.726,4.988,z),(6.764,.056,.171),'ffdeb1','lamp')
        self.lod=NEAR
        for i in range(11):
            self.patio(.0,.093,9.446+.167*i,5.369,.057,'324f5c','paper')
        self.plant((13.702,.067,9.467),1.689,.417,'698e48','a68759')
        self.plant((3.658,.071,9.237),1.316,.397,'607d39','657d74')
        self.plant((12.784,.073,-.38),1.83,.533,'548248','a16448')
        # A narrow maintenance rail encloses the service instruments.
        for x in [7.511,14.121]:
            for i in range(5):
                z=-.81+i*2.541
                self.rod((x,5.491,z),(x,6.571,z),.037,STEEL)
            for h in (5.906,6.558):
                self.rod((x,h,-.811),(x,h,9.361),.032,PEWTER)
        for z in (-.812,9.367):
            for h in (5.906,6.558):
                self.rod((7.502,h,z),(14.138,h,z),.032,PEWTER)
            for x in (9.664,11.943):self.rod((x,5.495,z),(x,6.577,z),.036,STEEL)
        for i in range(2):
            self.condenser((10.684+i*1.216,5.935,1.456),PEWTER)


    def telescope(self):
        # Offset eyepiece, primary baffle and main mirror all lie on the same
        # axis. Keep the sight line within the open strip of the dome.
        def tube_point(t,x=.0,h=.0):return add(add(FOCUS,mul(AXIS,t)),add((x,0,0),mul(ACROSS,h)))
        def optical(a,b,r,c,m='steel',sides=28,r2=None):
            self.pipe(tube_point(a),tube_point(b),r,m,c,sides,r2)
        mount=tube_point(5.24)
        x,y,z=mount
        self.lod=MID
        centre=(x,.086,z)
        turning(self,centre,[(0,2.324),(.114,2.252),(.283,2.177),(.341,2.166)],'stone',BASALT,28)
        turning(self,centre,[(.334,1.817),(.419,1.916),(.494,1.901),(.527,1.713),
                             (1.067,1.559),(1.146,1.844),(1.314,1.787)],'steel',DEEP,26)
        self.solid((x,1.464,z),(3.667,2.863,3.817))
        self.solid((-4.,1.463,-.047),(1.688,2.873,2.269))
        for r in (2.673,2.828):
            self.halo((x,.086,z),r,r+.054,'d5af71','steel',48)
        for h,r,c in [(.488,1.915,SUNSET),(1.032,1.647,SKY),(1.312,1.883,SILVER)]:
            self.cornice((x,h,z),r,.117,.071,c,'steel',30)
        for s in (-1,1):
            px=x+1.489*s
            self.beam((x+1.031*s,1.397,z),(px,3.117,z),.748,1.586,'steel',SKY,FWD)
            self.softbox((px,4.01,z),(.577,2.173,1.538),.203,SKY)
            self.pipe((x+s*.982,y,z),(x+s*2.033,y,z),.746,'steel',NIGHT,28)
            self.pipe((x+s*1.95,y,z),(x+s*2.164,y,z),.624,'steel',SILVER,24,.575)
            self.pipe((x+s*2.166,y,z),(x+s*2.221,y,z),.471,'steel',SKY,24,.389)
            self.pipe((x+s*2.219,y,z),(x+s*2.266,y,z),.231,'steel',BRONZE,17)
            self.beam((px,2.984,z+.451),(px,y,z-.419),.417,.254,'steel',PEWTER,RIGHT)
            self.beam((x+s*.932,1.282,z+.872),(px,y-.584,z+.468),.197,.262,'steel',SKY,RIGHT)
        optical(.527,.97,.36,INK,r2=.74)
        optical(.967,1.354,.794,NIGHT,r2=.912)
        optical(1.351,3.01,.887,FROST,r2=1.038)
        optical(3.,5.913,1.101,ENAMEL,r2=1.149)
        optical(5.901,6.193,1.219,NIGHT)
        optical(6.19,6.403,1.089,SMOKE,r2=.938)
        # Open truss and the separate upper cage reveal the optical train.
        for i in range(12):
            t=TAU*i/12
            a=tube_point(6.097,1.093*cos(t),1.093*sin(t))
            b=tube_point(8.466,1.068*cos(t),1.068*sin(t))
            c=tube_point(8.466,1.068*cos(t+pi/6),1.068*sin(t+pi/6))
            self.rod(a,b,.053,CHAR,'steel',7)
            self.rod(a,c,.033,PEWTER,'steel',6)
        optical(8.362,8.55,1.183,SKY)
        optical(8.547,9.831,1.126,ENAMEL)
        optical(9.812,10.065,1.177,NIGHT)
        optical(10.059,10.082,1.021,'21445e','glass')
        for t,r,w,c in [(1.226,.924,.096,SUNSET),(1.379,.954,.071,SKY),(2.886,1.151,.177,SKY),
                        (4.771,1.184,.119,NIGHT),(5.382,1.214,.115,SKY),(6.164,1.221,.052,ORANGE),
                        (8.524,1.207,.072,SUNSET),(9.816,1.197,.067,SKY),(10.059,1.214,.047,PEWTER)]:
            optical(t,t+w,r,c)
        # Fine focusing hardware, ridged grip and the coated field lens.
        optical(.0,.154,.12,SMOKE)
        optical(.149,.334,.183,CHAR)
        optical(.321,.596,.292,SKY)
        optical(-.017,.003,.106,'273c50')
        self.lod=NEAR
        optical(-.022,-.016,.082,'426894','porcelain')
        self.rod(tube_point(.094,-.04,.113),tube_point(.265,-.07,.131),.015,GOLD)
        for i in range(8):optical(.018+i*.017,.025+i*.017,.124,NIGHT,sides=17)
        for t,r in [(.144,.131),(.292,.189),(.368,.297),(.417,.297),(.468,.297),(.536,.314),(.769,.596),(1.263,.933)]:
            optical(t,t+.028,r,BRONZE,sides=23)
        for s in (-1,1):
            self.pipe(tube_point(.392,s*.19),tube_point(.392,s*.481),.046,'steel',STEEL,11)
            self.pipe(tube_point(.392,s*.415),tube_point(.392,s*.523),.148,'steel',INK,18)
            self.pipe(tube_point(.392,s*.524),tube_point(.392,s*.552),.111,'steel',BRONZE,14,.086)
            for j in range(14):
                a=TAU*j/14
                self.rod(tube_point(.392+.147*cos(a),s*.415,.147*sin(a)),
                         tube_point(.392+.147*cos(a),s*.515,.147*sin(a)),.013,SLATE,'steel',5)
                h=y+.512*sin(a)
                dz=z+.512*cos(a)
                self.rod((x+s*2.135,h,dz),(x+s*2.203,h,dz),.046,INK,'steel',6,True)
        for i in range(16):
            t=TAU*i/16
            self.rod(tube_point(1.296,.893*cos(t),.893*sin(t)),
                     tube_point(1.476,.893*cos(t),.893*sin(t)),.024,ALU,'steel',6)
        for i in range(28):
            a=TAU*i/28
            self.rod(radial_point(centre,1.824,a,.339),radial_point(centre,1.824,a,.474),.056,ALU,'steel',6,True)
        # Finder scope offset from the main barrel.
        for a,b,r,col in [(1.386,1.74,.091,SLATE),(1.734,3.714,.141,PEWTER),(3.608,3.831,.182,NIGHT)]:
            self.pipe(tube_point(a,.66,.944),tube_point(b,.66,.944),r,'steel',col,12)
        for t in [1.952,3.339]:
            self.pipe(tube_point(t,.66,.766),tube_point(t,.66,.943),.096,'steel',INK,9)
        self.tube([tube_point(.978,.652),tube_point(1.031,.867),(-3.,1.613,.441),
                   (-2.83,.712,.272),(-2.468,.681,-.383),(x+1.584,1.369,z+.641)],.027,INK,'steel',7)
        for i in range(3):
            self.tube([(x-1.249-i*.081,1.454,z+.719),(x-1.721-i*.078,1.941,z+.871),
                       (x-1.829-i*.084,2.816,z+.937),(x-1.696-i*.061,3.885,z+.851),
                       (x-1.477,4.483,z+.648)],.04,INK if i else ORANGE,'steel',7)


    def sky_map(self):
        self.lod=MID
        self.softbox((8.931,2.663,-1.328),(7.517,4.111,.227),.072,INK)
        self.blister(8.931,2.663,-1.169,7.38,3.951,.067,'142843')
        self.rail((8.931,2.663,-1.134),7.316,3.863,.04,.067,BRONZE)
        self.lod=NEAR
        # A hand-laid northern star map. A field of faint stars recedes
        # behind the bright Dipper, W-shaped Cassiopeia and Polaris.
        x0=7.238;y0=2.621
        for r in [.56,1.137,1.643]:
            for u,v in pair(36):
                a=u*TAU;b=v*TAU
                self.beam((x0+r*sin(a),y0+r*cos(a),-1.152),(x0+r*sin(b),y0+r*cos(b),-1.152),.011,.009,'steel','3b6581')
        for j in range(12):
            a=j*TAU/12
            self.beam((x0,y0,-1.151),(x0+1.643*sin(a),y0+1.643*cos(a),-1.151),.008,.008,'steel','2a4b73')
        for i in range(98):
            a=self.rng.random()*TAU
            r=sqrt(self.rng.random())*1.617
            self.disc(x0+sin(a)*r,y0+cos(a)*r,-1.141,self.rng.uniform(.008,.021),'a5b2bf','paper',5)
        hand=[(-1.091,.257),(-.923,.484),(-.707,.543),(-.437,.416),(-.293,.806),(.118,.848),(.237,.512),(-.437,.416)]
        crown=[(.232,-.983),(.462,-.687),(.726,-.862),(.89,-.639),(1.234,-.816)]
        for path in [hand,crown]:
            for a,b in zip(path,path[1:]):
                self.beam((x0+a[0],y0+a[1],-1.128),(x0+b[0],y0+b[1],-1.128),.018,.017,'steel','7d9db7')
            for a,b in path:
                self.disc(x0+a,y0+b,-1.101,.047,'ffdb8e','bulb',10)
        self.disc(x0,y0,-1.109,.071,'ffc68f','bulb',12)
        self.plane(10.662,3.181,-1.143,2.631,.031,BRONZE)
        self.plane(10.662,1.831,-1.143,2.631,.013,BRONZE)
        self.blister(-3.876,2.604,9.922,.447,.384,.278,SKY)
        self.disc(-3.871,2.611,9.944,.118,REDLIGHT,'red',14)

    def orrery(self):
        # The brass circles of an educational armillary sphere, tilted
        # around the local pole. The stars are etched ticks on its horizon.
        self.lod=MID
        p=(10.817,.079,3.558)
        x,y,z=p
        turning(self,p,[(.0,1.307),(.108,1.247),(.16,1.055),(.191,1.063),
                (.234,.759),(.734,.684),(.772,.774),(.813,.774)],'stone',SLATE,23)
        self.solid((x,1.52,z),(2.223,2.711,2.223))
        self.pipe((x,.879,z),(x,1.261,z),.231,'steel',BRONZE,14,.119)
        self.blister(x,.547,z+.704,.766,.251,.143,NIGHT)
        p=(x,2.016,z)
        self.lod=NEAR
        def sp(r,a,tilt):
            return add(p,(r*cos(a),r*sin(a)*sin(tilt),r*sin(a)*cos(tilt)))
        for r,tilt,width,col in [(1.044,0.,.044,GOLD),(.941,pi*.5,.036,BRONZE),
                             (.889,1.052,.027,GOLD),(.841,-.675,.02,BRONZE),(.706,.211,.017,BRONZE)]:
            self.tube([sp(r,k*TAU/36,tilt)for k in range(37)],width,col,'steel',7)
        for k in range(48):
            angle=TAU*k/48
            self.rod(sp(1.029,angle,.0),sp(.916 if k%4==0 else .951,angle,.0),.012,BRONZE,'steel',5)
        self.pipe(sp(-.964,pi*.5,1.263),sp(1.043,pi*.5,1.263),.018,'steel',BRONZE,9)
        self.tube([add(p,(.913*sin(a*TAU/32),.913*cos(a*TAU/32),0.))for a in range(33)],.019,GOLD,'steel',7)
        ball=[(-.271*cos(j*pi/9),.277*sin(j*pi/9)+.003)for j in range(10)]
        turning(self,p,ball,'porcelain',SKY,18)
        for tilt in [-.557,.0,.557]:
            self.tube([sp(.282,k*TAU/18,tilt)for k in range(19)],.011,BRONZE,'steel',5)
        for t in [.0,.5,1.]:
            q=sp(.776,t*TAU+.341,.591)
            turning(self,q,[(h*.234,r*.234) for h,r in ball],'steel',GOLD,9)

    def mast(self):
        # Roof anemometer, instrument hatches and a radio dish.
        self.lod=FAR
        x=12.246;z=3.258
        self.box((x,5.782,z),(.9,.794,.903),STONE,'stone')
        self.pipe((x,5.928,z),(x,11.157,z),.096,'steel',ALU,9,.059)
        self.rod((x,11.123,z),(x,12.976,z),.021,SLATE)
        self.lod=MID
        for i in range(3):
            a=i*TAU/3
            self.rod((x,9.563,z),radial_point((x,5.538,z),1.861,a),.012,STEEL)
            p=(x,11.088,z)
            q=radial_point(p,.697,a)
            self.rod(p,q,.021,SLATE)
            self.pipe(q,add(q,mul(radial(a+pi*.5),.16)),.134,'steel',INK,9,.023)
        self.rod((x,9.182,z),(x,9.183,z+.751),.037,INK)
        self.rod((x,9.179,z+.747),(x,10.346,z+.747),.049,PEWTER)
        for j in range(5):self.rod((x-.35,9.421+j*.183,z+.747),(x+.35,9.421+j*.183,z+.747),.023,SILVER)
        self.rod((x,10.436,z),(x,10.436,z-.821),.037,CHAR)
        self.pipe((x,10.409,z-.787),(x,10.606,z-.787),.171,'red',REDLIGHT,11,.126)
        hub=(9.645,7.329,6.364)
        self.pipe((hub[0],5.496,hub[2]),hub,.231,'steel',STEEL,13,.139)
        for sign in (-1.,1.):
            self.rod((hub[0]+sign*.779,5.553,hub[2]),(hub[0],6.916,hub[2]),.073,ALU)
        normal=unit((.0,.683,.731))
        dy=(.0,-normal[2],normal[1])
        def spot(t,r):
            return add(add(add(hub,mul(RIGHT,cos(t)*r)),mul(dy,sin(t)*r)),mul(normal,.217*r*r))
        for i in range(24):
            a=i*TAU/24;b=(i+1)*TAU/24
            for j in range(4):
                r=.349*j;d=.349*(j+1)
                q=[spot(a,r),spot(b,r),spot(b,d),spot(a,d)]
                n=unit(sub(normal,mul(sub(mid(q[0],q[2]),hub),.398)))
                self.face(q,n,'steel',MILK)
                self.face([sub(v,mul(normal,.048))for v in q],mul(n,-1),'steel',ALU)
            self.rod(spot(a,1.396),spot(b,1.396),.038,PEWTER)
            if i%8==0:self.rod(spot(a,1.119),add(hub,mul(normal,1.323)),.029,SLATE)
        self.pipe(add(hub,mul(normal,1.129)),add(hub,mul(normal,1.518)),.113,'steel',INK,11,.087)


    def console(self):
        # Observation log. The faired base follows the circular wall and
        # the monitors show three distinct exposures of the target field.
        self.lod=MID
        self.set_frame((-11.318,.079,-2.288),pi*.508)
        self.softbox((0,.769,0),(3.39,.088,.886),.033,PEWTER)
        self.solid((0,.55,.0),(3.459,.978,.891))
        for s in (-1.,1.):
            x=1.327*s
            self.softbox((x,.362,.0),(.558,.719,.781),.038,NIGHT)
            for j in range(3):
                self.blister(x,.153+.211*j,.401,.493,.173,.042,SLATE)
                self.blister(x,.181+.211*j,.422,.187,.033,.028,ALU)
        for i in range(3):
            x=(i-1)*1.008
            self.box((x,.939,-.156),(.069,.287,.081),INK,'steel')
            self.softbox((x,.837,-.127),(.462,.039,.296),.021,SLATE)
            self.softbox((x,1.301,-.144),(.974,.581,.081),.028,INK)
            self.plane(x,1.307,-.091,.936,.511,'192934','paper')
            self.lod=NEAR
            self.plane(x,1.514,-.087,.908,.037,SKY,'lamp')
            for j in range(6):
                self.plane(x+.284,1.381-j*.053,-.083,.186,.026,'386071','lamp')
                self.plane(x+.243,1.387-j*.053,-.081,.068+.018*sin(j*1.21),.012,'bfa974','lamp')
            for j in range(17):
                a=j*2.4
                r=self.rng.random()*.166
                self.disc(x-.137+cos(a)*r,1.292+sin(a)*r,-.086,.007,'c9d1c3','bulb',5)
            if i<2:
                self.disc(x-.137,1.304,-.083,.083+i*.026,'b5cbdb','lamp',16)
                self.disc(x-.097,1.319,-.079,.077+i*.024,'24323e','paper',16)
            else:
                for j in range(22):
                    self.plane(x-.407+j*.024,1.248,-.079,.017,.076+.118*(.5+.5*sin(j*2.11)),'739fb5','lamp')
            self.lod=MID
        self.lod=NEAR
        self.softbox((0,.857,.228),(.571,.069,.219),.02,INK)
        for i in range(5):
            self.patio(.0,.896,.16+i*.036,.514,.024,SLATE,'steel')
        self.softbox((.41,.85,.253),(.083,.077,.14),.034,ALU)
        self.softbox((-1.174,.836,.224),(.425,.046,.252),.016,OAK,'paper')
        self.patio(-1.174,.861,.224,.409,.22,CREAM,'paper')
        self.rod((-.993,.873,.174),(-1.131,.873,.296),.012,NIGHT)
        self.softbox((.226,1.971,-1.163),(3.654,.498,.253),.067,SLATE)
        self.blister(.226,1.967,-1.031,3.489,.367,.087,DEEP)
        self.pipe((-.638,.817,.267),(-.638,.989,.267),.072,'porcelain',FROST,11)
        self.pipe((-.638,.989,.267),(-.638,.99,.267),.063,'shade',BROWN,11)
        for s in (-1.,1.):
            self.tube([(s*1.243,1.299,-.217),(s*1.274,.941,-.476),(s*1.286,.193,-.547),
                       (s*1.143,.081,-.938),(s*1.188,.079,-1.391)],.02,CHAR,'steel',6)
        self.set_frame()
        self.lod=MID
        for s in (-1,1):
            x=-4.+s*2.14
            self.softbox((x,1.243,-9.261),(.858,2.322,.932),.064,INK)
            self.solid((x,1.193,-9.261),(.849,2.28,.941))
            self.blister(x,1.37,-8.772,.733,1.821,.084,NIGHT)
            self.lod=NEAR
            for j in range(9):
                y=.644+.167*j
                self.blister(x,y,-8.738,.67,.134,.057,SLATE)
                self.blister(x-.071,y,-8.715,.398,.078,.036,DEEP)
                self.disc(x+.24,y,-8.714,.018,'96cd9c'if j%4 else SUNSET,'bulb',7)
            for j in range(4):
                a=(x-.047*j,2.389,-9.27)
                self.tube([a,add(a,(0,.238,.0)),add(a,(0,.441,-.347)),add(a,(0,.456,-.964))],.024,SLATE,'steel',5)
            self.lod=MID
        for j in range(9):
            a=(j-4)*.146
            p=radial_point((-4.,.087,-2.771),3.492,a)
            self.patio(*p,.236,.091,'d4ad62','steel',a)
        # Contact-safe cable routed along the low cable tray.
        self.wire((-6.113,.182,-8.984),(-6.53,.061,-7.918),.013,.024,INK,8,.08)
        self.tube([(-6.53,.081,-7.918),(-6.51,.089,-6.587),(-6.294,.089,-5.482),
                   (-5.318,.102,-4.979),(-5.228,.409,-4.42)],.021,SLATE,'steel',6)
