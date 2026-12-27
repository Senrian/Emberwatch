"""Keeper's watch room and a fully guarded, usable gallery above the lamp shaft."""
from east30_isle_kit_houses import *

DECK_Y=17.248
TOWER=(0.,.0,-1.637)
SAFETY='bc3827'
SEAM='263c42'
OCEAN='2f6e75'
AERIAL='7d877f'

class Farol(Harbour):
    def __init__(self,variant=0):super().__init__('farol',variant)

    def model(self):
        self.accent=SAFETY if self.variant==0 else MARINE
        self.keepers()
        self.office()
        self.ladder()
        self.tower()
        self.gallery()
        self.lantern()
        self.antenna()

    def keepers(self):
        w=9.716;d=9.384;front=4.698;z=front-d*.5;h=3.687
        self.pigment=MARINE
        self.stone_floor(w+.591,d+.638,z,DIAMOND)
        self.beams(w,d,z,h)
        self.solid((.0,3.817,z),(w,.433,d))
        self.lod=FAR
        self.box((.0,-.319,5.621),(6.867,.756,1.473),PAVER,'stone')
        self.solid((.0,-.319,5.621),(6.867,.756,1.473))
        q=ground_rect((.0,.075,5.671),6.801,1.287)
        self.finish(q,UP,[(x,s)for x,y,s in q],CALCADA,PEARL)
        for side in [-1.,1.]:
            with self.frame((0.,0.,z+side*d*.5),pi if side<0 else .0):
                voids=[(s*3.13,1.546,.973,2.431)for s in [-1,1]]
                if side>0:voids.append((.0,2.17,.0,2.574))
                self.section(-w*.5,w*.5,h,voids,PEARL)
                for s in [-1,1]:
                    self.sash(s*3.13,1.702,1.546,1.458,MARINE,None,False,3)
                    self.lod=MID
                    self.blister(s*(w*.5-.193),h*.483,.099,.377,h-.176,.166,self.accent,'plaster')
                if side>0:
                    self.gatehouse(2.17,2.574,MARINE,self.accent)
                    for s in [-1,1]:
                        self.band(s*2.973,.412,3.681,.627,MARINE,AZUL,.089)
                else:self.band(.0,.412,w,.629,MARINE,AZUL,.09)
                self.crown(w,h-.142,self.accent)
            with self.frame((side*w*.5,.0,z),side*pi*.5):
                self.section(-d*.5+.248,d*.5-.248,h,
                             [(x,1.521,1.149,2.538)for x in [-2.174,2.174]],PEARL)
                for x in [-2.174,2.174]:
                    self.sash(x,1.8435,1.521,1.389,MARINE,'6c8b7f',False,3)
                self.crown(d,h-.142,self.accent)
                self.band(.0,.412,d-.174,.629,MARINE,AZUL)
        self.title_board(self.spec.sign,self.spec.sign_w,.427,MARINE)
        self.lod=FAR
        # A shallow roof under the tower with a narrow seaward eave.
        self.box((.0,h+.177,z),(w+.361,.161,d+.371),PAVER,'stone')
        self.box((.0,h+.283,z),(w+.544,.153,d+.561),self.accent,'steel')
        for t in [-1.,1.]:
            self.box((t*(w*.5-.161),h+.51,z),(.16,.417,d-.239),PEARL,'plaster')
            self.box((.0,h+.51,z+t*(d*.5-.16)),(w-.18,.417,.174),PEARL,'plaster')
        self.corners(w,d,z,.079,h-.163)
        self.downspouts(w,d,z,h+.233,.203)
        self.lod=MID
        self.barrel(-3.898,5.341,.969)
        self.crate(-2.931,5.564,.943)
        self.fluted_pot(2.437,5.621,.819,MARINE,'e1ab3a')
        with self.frame((-4.873,0.,.0),-pi*.5):self.lifering((.0,1.712,.173),.513)
        self.lod=NEAR
        for i in range(4):
            p=(-3.857,.958+i*.041,5.341)
            self.cornice(p,.246,.043,.049,CORD,'wood',16)
        self.buoy(-1.973,5.271)
        self.buoy(4.587,5.258)

    def buoy(self,x,z):
        self.lod=MID
        self.solid((x,.438,z),(.434,.791,.45))
        turning(self,(x,.061,z),[(0.,.145),(.071,.181),(.173,.201),(.477,.196),(.623,.116),(.679,.061)],'steel',SAFETY,13)
        self.pipe((x,.384,z),(x,.494,z),.206,'steel',PEARL,13)
        self.tube([(x+.098*cos(j*pi/8),.691+.179*sin(j*pi/8),z)for j in range(9)],.026,OIL,'steel',7)

    def lifering(self,centre,r):
        self.lod=MID
        x,y,z=centre
        for k in range(20):
            def q(a,b):
                radial0=(cos(a),sin(a),0.)
                normal=add(mul(radial0,cos(b)),(.0,.0,sin(b)))
                return add(add(centre,mul(radial0,r*.804)),mul(normal,r*.196)),normal
            for i,j in pair(8):
                v,n=zip(*[q((k+t)*TAU/20,v*TAU)for t,v in [(0,i),(1,i),(1,j),(0,j)]])
                self.face(v,n,'steel',PEARL if k%5==0 else SAFETY)
        self.lod=NEAR
        self.tube([(x+r*1.033*cos(j*TAU/24),y+r*1.033*sin(j*TAU/24),z)for j in range(25)],.017,CORD,'wood',5)
        for a in range(4):
            theta=pi*.5*a+.141
            self.rod((x+r*.547*cos(theta),y+r*.547*sin(theta),z+.047),
                     (x+r*1.084*cos(theta),y+r*1.084*sin(theta),z+.069),.025,PEARL,'woven',5)

    def ladder(self):
        # Floor and destination are fixed. The internal well is a maintenance
        # ascent, with its hatch at the return switch on the gallery wall.
        self.lod=MID
        self.box((.0,1.819,-3.789),(2.869,3.583,1.482),'e6dfc7','plaster',True)
        self.blister(.0,1.78,-3.028,1.769,3.443,.221,SEAM,'steel')
        self.blister(.0,1.846,-3.012,1.294,3.534,.116,'1f2728','shade')
        for s in [-1.,1.]:
            self.rod((s*.441,.083,-2.943),(s*.441,3.669,-2.943),.054,AERIAL,'steel',9)
            self.box((s*.912,1.774,-3.017),(.121,3.422,.177),self.accent,'steel')
            self.sconce(s*1.182,2.216,-3.041)
            self.lod=MID
        for i in range(11):
            y=.311+i*.299
            self.rod((-.442,y,-2.934),(.442,y,-2.934),.031,BRASS,'steel',8)
            with self.layer(NEAR):
                for t in [-1,1]:
                    self.pipe((t*.419,y,-2.932),(t*.398,y,-2.932),.046,'steel',IRON,7)
        self.blister(.0,2.911,-2.806,1.187,.37,.126,MARINE,'steel')
        self.lod=NEAR
        self.trim((.0,2.911,-2.782),1.156,.339,.016,.028,BRASS,'steel')
        self.patio(.0,.081,-2.401,1.682,.517,LEMON,'paintwork')
        for j in range(7):self.patio(-.631+j*.217,.084,-2.401,.102,.521,SEAM,'paintwork',-.442)
        self.solid((.0,1.441,-2.978),(1.452,2.862,.212))

    def office(self):
        self.service(2.137)
        self.pendant((.129,2.851,.741),3.63,4)
        self.lod=MID
        self.box((-2.846,.481,-.971),(2.693,.806,1.341),MARINE,'wood',True)
        self.softbox((-2.846,.937,-.971),(2.818,.131,1.442),.057,CEDAR_RED,'wood')
        for k in range(4):
            x=-3.82+k*.647
            self.blister(x,.497,-.277,.604,.651,.139,SEAGLASS,'wood')
            self.disc(x,.641,-.244,.036,BRASS,'steel')
        self.painting(-3.033,2.021,-4.327)
        self.lod=NEAR
        # An ink-on-paper chart. Shoreline, line of soundings and twin
        # compass rings are part of the shared mesh, with no font textures.
        self.patio(-3.11,1.006,-.941,1.871,1.141,'e4dcb7','paper')
        for j in range(11):
            self.patio(-3.943+j*.166,1.009,-.941,.006,1.102,'aca981','paper')
        for i in range(6):self.patio(-3.097,1.009,-1.449+i*.196,1.811,.006,'aca981','paper')
        for j in range(16):
            x=-3.941+j*.108
            d=.213+.173*sin(j*.706)+.094*cos(j*1.681)
            self.patio(x,1.013,-1.496+d*.5,.112,d,'99a177','paper')
            self.patio(x,1.016,-1.496+d,.112,.023,'62694d','paper')
        for r in [.163,.206]:self.halo((-2.679,1.021,-.691),r-.009,r,MARINE,'paper',24)
        for s in [-1.,1.]:
            self.face([(-2.604,1.027,-.691),(-2.754,1.027,-.691),(-2.679,1.027,-.691+.181*s)],UP,'paper',SAFETY if s<0 else MARINE)
        self.rod((-3.081,1.035,-.543),(-3.781,1.035,-.882),.013,CEDAR_RED)
        self.rod((-3.994,1.089,-1.457),(-3.994,1.089,-.437),.082,'d4bd8f','paper',14,True)
        self.crock((-1.824,1.007,-.867),.879,PEARL)
        self.clock((3.162,2.941,-4.301),.391)
        self.crate(3.667,-3.674)
        self.crate(2.652,-3.661)
        self.lod=MID
        self.box((3.017,.66,-1.467),(2.038,1.136,.779),SEAM,'steel',True)
        self.box((3.017,1.224,-1.467),(2.147,.115,.846),STEEL,'steel')
        self.radio(3.017,1.281,-1.504)
        self.barrel(-3.769,3.151)
        self.cupboard(-2.984,-3.771,2.021)

    def radio(self,x,y,z):
        self.lod=MID
        self.softbox((x,y+.287,z),(1.416,.539,.474),.054,'353b34','steel')
        self.blister(x-.146,y+.341,z+.246,.793,.211,.076,'d6b864','lamp')
        self.lod=NEAR
        for j in range(17):
            self.blister(x-.491+j*.041,y+.361,z+.253,.014,.036 if j%4 else .096,.016,IRON)
        for j in range(7):
            self.disc(x-.517+j*.146,y+.126,z+.281,.041,BRASS,'steel',9)
        for j in range(2):
            self.disc(x+.412+j*.174,y+.321,z+.277,.077,IRON,'steel',13)
            self.disc(x+.412+j*.174,y+.321,z+.288,.052,BRASS,'steel',13)
        self.rod((x-.526,y+.542,z-.119),(x-.78,y+1.442,z-.196),.012,ALU)
        self.tube([(x+.631+.081*sin(j*.549),y+.497-.564*sin(j*pi/12),z+.067+j*.022)for j in range(13)],.018,IRON,'steel',6)


    def tower(self):
        n=28 if self.variant==0 else 12
        def radius(y):return 2.807-.06892*(y-4.)
        self.lod=FAR
        for a,b,colour in [(3.911,6.221,PEARL),(6.221,8.066,self.accent),
                            (8.066,11.227,PEARL),(11.227,13.071,self.accent),(13.071,16.443,PEARL)]:
            if self.variant:colour=PAVER if a==3.911 else PEARL
            for i,j in pair(n):
                knots=[(a,i),(b,i),(b,j),(a,j)]
                points=[radial_point(TOWER,radius(y),t*TAU,y)for y,t in knots]
                normals=[unit(add(radial(t*TAU),(.0,.06892,.0)))for y,t in knots]
                if self.variant:
                    normals=unit(add(radial((i+j)*pi),(.0,.06892,.0)))
                uv=[(t*15.243,-y)for y,t in knots]
                self.face(points,normals,'plaster',colour,uv=uv)
                q=[radial_point(TOWER,radius(y)+.012,t*TAU,y)for y,t in knots]
                self.finish(q,normals,uv,STONEWORK if self.variant else LIME,colour)
        self.solid(add(TOWER,(.0,10.197,.0)),(4.311,12.426,4.311))
        self.pipe(add(TOWER,(.0,15.618,0.)),add(TOWER,(.0,17.187,0.)),2.091,'stone',PEARL,n,3.284)
        self.lod=MID
        for y in [4.187,4.552,8.081,11.19,15.669]:
            self.cornice(add(TOWER,(.0,y,.0)),radius(y)+.137,.324,.146,self.accent if self.variant else PAVER,'stone',n)
        for j in range(4):
            angle=j*pi*.5
            for k in range(3):
                y=5.249+k*4.364
                with self.frame(radial_point(TOWER,radius(y)+.061,angle,y),angle):
                    self.arched_window(.0,-.467,.067,.617,1.027,MARINE)
                    self.lod=MID
                    self.blister(.0,.001,.031,.843,1.272,.243,LIMESTONE,'stone')
        self.lod=MID
        for j in range(16):
            a=j*TAU/16.
            self.beam(radial_point(TOWER,2.157,a,15.752),radial_point(TOWER,3.733,a,16.967),.236,.17,'stone',IVORY,
                      radial(a+pi*.5))

    def gallery(self):
        n=32
        y=DECK_Y
        self.lod=FAR
        # Slab and reinforced steel edged balcony. Short collision chords
        # prevent corner gaps at the railing while preserving a broad path.
        self.pipe(add(TOWER,(0.,y-.318,.0)),add(TOWER,(.0,y,.0)),4.379,'stone',PEARL,n,4.387)
        self.cornice(add(TOWER,(.0,y-.131,.0)),4.443,.172,.149,self.accent,'steel',n)
        for j in range(13):
            dx=8.759/13
            x=(j-6)*dx
            d=2.*sqrt(4.379**2-x*x)
            self.solid(add(TOWER,(x,y-.137,.0)),(dx+.006,.268,d))
        self.solid(add(TOWER,(.0,y+1.312,.0)),(3.442,2.614,3.442))
        self.solid(add(TOWER,(.0,y+4.123,.0)),(3.816,3.016,3.816))
        self.pipe(add(TOWER,(.0,y,.0)),add(TOWER,(.0,19.537,.0)),1.722,'steel',PEARL,n,1.722)
        self.cornice(add(TOWER,(.0,19.394,.0)),1.973,.371,.241,self.accent,'steel',n)
        self.lod=MID
        for j in range(n):
            a=j*TAU/n;b=(j+1)*TAU/n
            def p(t,h):return radial_point(TOWER,4.19,t,y+h)
            low=p(a,.011);high=p(b,1.249)
            delta=sub(high,low)
            self.solid(mid(low,high),(abs(delta[0])+.086,1.251,abs(delta[2])+.086))
            self.rod(p(a,.009),p(a,1.184),.044,OIL,'steel',7)
            for h in [.139,.587,1.131]:
                self.rod(p(a,h),p(b,h),.047 if h>1 else .029,OIL,'steel',6)
            with self.layer(NEAR):
                self.rod(p(a,.011),p(a,.103),.091,IRON,'steel',8,True)
                for k in [.333,.666]:
                    t=a+(b-a)*k
                    self.rod(p(t,.136),p(t,1.144),.015,OIL,'steel',5)
        self.lod=NEAR
        for r in [1.922,2.641,4.103]:
            self.halo(add(TOWER,(.0,y+.008,.0)),r,r+.039,QUOIN,'stone',n)
        for j in range(24):
            a=j*TAU/24
            self.beam(radial_point(TOWER,1.774,a,y+.007),radial_point(TOWER,4.135,a,y+.007),.009,.017,'stone',QUOIN,UP)
        # Return hatch, deck bell and maintenance handle face open sea.
        z=.095
        self.lod=MID
        self.blister(.0,y+1.026,z,1.391,2.075,.221,self.accent,'steel')
        self.blister(.0,y+1.028,z+.016,1.236,1.977,.061,MARINE,'steel')
        self.lod=NEAR
        self.trim((.0,y+1.031,z+.063),1.09,1.786,.051,.047,SEAM,'steel')
        self.disc(.0,y+1.41,z+.081,.233,BRASS,'steel',21)
        self.disc(.0,y+1.41,z+.09,.193,GLASS,'glass',21)
        self.rod((.397,y+.827,z+.078),(.397,y+1.039,z+.079),.027,BRASS)
        self.blister(.0,y+.658,z+.109,.887,.267,.093,SEAM,'steel')
        for t in [-1.,1.]:
            self.sconce(t*.937,y+1.437,z-.163)
        with self.frame(radial_point(TOWER,4.051,pi*.345,y+.647),pi*.345):self.lifering(O,.367)
        self.lod=NEAR
        for j in range(4):
            a=.714+j*pi*.5
            self.rod(radial_point(TOWER,1.759,a,y+.299),radial_point(TOWER,1.759,a,19.334),.027,'a69c77')
            for h in [.359,1.961]:
                self.rod(radial_point(TOWER,1.687,a,y+h),radial_point(TOWER,1.827,a,y+h),.023,OIL)

    def lantern(self):
        p=TOWER
        self.lod=FAR
        # Red Fresnel housing and the weather cap stay visible at sea.
        self.pipe(add(p,(0.,19.497,0.)),add(p,(0.,19.774,.0)),1.828,'steel',SEAM,16)
        self.pipe(add(p,(0.,19.742,0.)),add(p,(0.,21.508,.0)),.729,'lamp','fff2ae',16)
        self.pipe(add(p,(0.,21.551,0.)),add(p,(0.,21.79,.0)),2.031,'steel',SEAM,16)
        cap=[(21.771,1.957),(22.072,1.806),(22.447,1.392),(22.747,.871),
             (22.936,.449),(23.046,.302),(23.342,.184)]
        turning(self,p,cap,'steel',self.accent,16)
        self.lod=MID
        for j in range(12):
            a=j*TAU/12.;b=(j+1)*TAU/12.
            q=radial_point(p,1.702,a)
            self.rod(add(q,(0.,19.688,.0)),add(q,(.0,21.687,.0)),.071,SEAM,'steel',8)
            self.rod(radial_point(p,1.702,a,20.818),radial_point(p,1.702,b,20.818),.026,SEAM)
            self.arc(p,1.701,19.74,21.591,'clear','ced5bf',1,a,b)
            self.tube([radial_point(p,r+.014,a,y)for y,r in cap],.027,BRONZE,'steel',6)
        self.lod=NEAR
        profile=[(19.863,.747),(20.101,.838),(20.421,.873),(20.784,.873),(21.104,.833),(21.394,.763)]
        for i,j in pair(24):
            for k in range(len(profile)-1):
                points=[];uv=[];norm=[]
                for t,u in [(i,k),(j,k),(j,k+1),(i,k+1)]:
                    y,r=profile[u]
                    points.append(radial_point(p,r,t*TAU,y))
                    uv.append((t*4.172,-y))
                    norm.append(radial(t*TAU))
                self.finish(points,norm,uv,OPTIC,'ffe89b')
        for i in range(13):
            self.cornice(add(p,(.0,19.949+i*.114,.0)),.886,.057,.029,BRASS,'steel',18)

    def antenna(self):
        self.lod=FAR
        self.rod(add(TOWER,(0.,23.248,0.)),add(TOWER,(.0,25.451,.0)),.054,SEAM,'steel',7)
        self.lod=MID
        turning(self,TOWER,[(23.379,.074),(23.528,.193),(23.701,.19),(23.863,.056)],'steel',BRASS,13)
        self.box(add(TOWER,(0.,24.311,.0)),(1.672,.049,.049),BRONZE,'steel')
        self.face([add(TOWER,(x,y,.0))for x,y in [(-.851,24.497),(-1.163,24.311),(-.851,24.127)]],FWD,'cloth',BRASS)
        self.box(add(TOWER,(.759,24.311,.0)),(.214,.364,.049),BRASS,'steel')
        self.rod(add(TOWER,(.0,25.413,.0)),add(TOWER,(.0,25.551,.0)),.073,SAFETY,'red',8,True)
