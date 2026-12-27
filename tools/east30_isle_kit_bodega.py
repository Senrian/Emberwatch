"""A split-pitch wine hall, timber press, casks and grape pergola."""
from east30_isle_kit_houses import *

CELLAR='5e3026'
SEED='8e7144'
ROW_END='936342'
RAISIN='5e3538'
VERDE='4c7337'
YEAST='d4bd87'
MUST='652936'
RAIL='41413c'

class Bodega(Harbour):
    def __init__(self,variant=0):super().__init__('bodega',variant)

    def model(self):
        self.chalkcol=PEARL if not self.variant else 'ecd1a3'
        self.accent='9d5035' if not self.variant else MARINE
        self.pigment=COBALT if not self.variant else MARINE
        self.shed()
        self.roof_cut()
        if self.variant:self.solar()
        self.arbour()
        self.caskroom()
        self.winepress()
        self.tasting()

    def shed(self):
        w=17.568;d=13.497;z=-.492;front=z+d*.5
        self.stone_floor(w+.533,d+.484,z,DIAMOND)
        self.lod=FAR
        self.box((.0,-.524,7.529),(17.924,1.171,2.31),QUOIN,'stone',True)
        q=ground_rect((.0,.082,7.529),17.788,2.22)
        self.finish(q,UP,[(x,s)for x,y,s in q],CALCADA,PEARL)
        self.lod=MID
        self.patio(.0,.074,7.529,17.817,2.26,PAVER,'tile')
        for s in [-1,1]:
            with self.frame((.0,.0,z+s*d*.5),pi if s<0 else .0):
                if s<0:
                    self.section(-w*.5,w*.5,4.132,[(.0,2.743,1.311,3.089)],self.chalkcol,STONEWORK)
                    self.sash(.0,2.2,2.743,1.778,PEARL,self.accent,False,4)
                    self.band(.0,.522,w,.842,self.pigment,AZUL)
                else:
                    self.section(-w*.5,-1.851,4.132,[(-5.956,2.48,1.127,3.176)],self.chalkcol,STONEWORK)
                    self.section(1.851,w*.5,4.132,[(5.956,2.48,1.127,3.176)],self.chalkcol,STONEWORK)
                    self.vault(.0,2.566,.0,1.851,1.018,4.149,.258,self.chalkcol,self.accent,21)
                    self.solid((.0,3.361,-.129),(3.706,1.522,.258))
                    for t in [-1.,1.]:
                        self.sash(t*5.956,2.1515,2.48,2.049,PEARL,self.accent,False,4)
                        self.band(t*5.317,.503,6.878,.809,self.pigment,AZUL)
                        self.lod=MID
                        self.blister(t*1.963,1.283,.114,.287,2.566,.203,self.accent,'stone')
                        self.blister(t*1.963,2.532,.168,.486,.166,.28,IVORY,'stone')
                        self.blister(t*1.963,.31,.168,.441,.537,.28,LIMESTONE,'stone')
                        self.blister(t*3.188,1.367,.159,1.937,2.514,.179,CHESTNUT,'wood')
                        self.trim((t*3.188,1.367,.22),1.864,2.447,.106,.103,POST)
                        for j in range(7):
                            self.blister(t*(2.462+j*.247),1.367,.213,.038,2.353,.084,RIDGE,'wood')
                        for h in [.571,2.148]:
                            self.blister(t*3.188,h,.288,1.899,.113,.083,RAIL)
                            for j in range(6):
                                self.disc(t*(2.516+.273*j),h,.301,.023,BRONZE,'steel',7)
                        self.sconce(t*2.582,2.973,.041)
                for side in [-1.,1.]:
                    self.lod=FAR
                    points=[(side*3.631,4.074,.0),(side*8.784,4.074,.0),
                            (side*8.784,4.329,.0),(side*3.631,5.828,.0)]
                    self.face(points,FWD,'plaster',self.chalkcol)
                    self.face([add(p,(.0,.0,-.258))for p in points],(0.,.0,-1.),'plaster',IVORY)
                    self.finish([add(p,(.0,.0,.012))for p in points],FWD,
                                [(x,-y)for x,y,q in points],LIME,self.chalkcol)
                    self.lod=MID
                    self.blister(side*6.211,4.09,.094,5.131,.177,.196,self.accent,'plaster')
                self.wall(-3.636,3.636,4.118,6.762,self.chalkcol,LIME,.267,False)
                self.gable(6.73,7.28,2.627,self.chalkcol,LIME)
                if s>0:
                    self.crest(.0,5.731)
                else:
                    self.arched_window(.0,4.557,.041,1.723,1.838,self.accent)
            with self.frame((s*w*.5,.0,z),s*pi*.5):
                windows=[(-3.876,1.938,1.312,3.017),(2.476,1.938,1.312,3.017)]
                self.section(-d*.5+.247,d*.5-.247,4.283,windows,self.chalkcol,STONEWORK)
                for xx,span,low,high in windows:
                    self.sash(xx,(low+high)*.5,span,high-low,PEARL,self.accent,False,3)
                self.band(.0,.476,d-.053,.831,self.pigment,DIAMOND)
                self.crown(d,4.027,self.accent)
        self.corners(w,d,z,.101,4.033)
        self.title_board(self.spec.sign,self.spec.sign_w,.537,CELLAR)
        self.lod=FAR
        for s in [-1.,1.]:
            for t in [-1,0,1]:
                zz=t*4.432-.496 if t else -1.931
                self.pier(s*3.523,zz,5.783,.353,PAVER,self.accent)
                self.lod=MID
                self.beam((s*3.531,4.512,zz),(s*4.953,5.101,zz),.217,.211,'wood',CEDAR_RED,FWD)
                self.lod=FAR
            self.solid((6.247*s,4.67,z),(5.291,.753,d))
        self.solid((.0,6.614,z),(7.35,.331,d))

    def crest(self,x,y):
        self.lod=MID
        self.disc(x,y,.098,.981,LIMESTONE,'stone',24)
        self.disc(x,y,.117,.833,self.accent,'tile',24)
        self.disc(x,y,.139,.784,PEARL,'plaster',24)
        self.grape_cluster((x,y+.397,.33),.898,'684563')
        self.lod=NEAR
        for s in [-1.,1.]:
            self.vine_leaf((x,y+.372,.267),(s,.111,.0),FWD,.57,'46704f')
        self.tube([(x-.198,y+.231,.31),(x+.048,y+.376,.286),
                   (x-.071,y+.48,.331),(x+.118,y+.662,.266)],.037,POST,'wood',6)

    def roof_cut(self):
        self.lod=FAR
        for s in [-1.,1.]:
            with self.frame((s*3.629,.0,-.49),s*pi*.5):
                self.wall(-6.743,6.743,5.427,6.741,self.chalkcol,LIME,.23,False)
                for j in range(5):
                    self.sash((j-2)*2.649,6.037,1.439,.632,POST,None,True,3)
                self.lod=FAR
                q=[(-7.268,5.79,.0),(7.268,5.79,.0),(7.268,4.176,5.713),(-7.268,4.176,5.713)]
                normal=unit((0.,5.713,1.614))
                uv=[(x,z*1.039)for x,y,z in q]
                self.face(q,normal,'roof',CLAY,uv=uv)
                self.face([add(p,(.0,-.126,.0))for p in q],mul(normal,-1),'wood',POST,uv=uv)
                self.finish([add(p,(.0,.019,.0))for p in q],normal,uv,TERRACOTTA,CLAY)
                self.box((.0,4.143,5.709),(14.652,.238,.213),POST,'wood')
                self.lod=MID
                for xx in [-7.261,7.261]:
                    self.beam((xx,5.781,.0),(xx,4.147,5.788),.226,.239,'wood',POST,RIGHT)
                    self.rod((xx,5.859,.0),(xx,4.216,5.789),.113,CLAY,'stone',8,True)
                self.lod=MID
                for i in range(12):
                    x=(i-5.5)*1.227
                    self.beam((x,5.511,.051),(x,3.913,5.692),.171,.16,'wood',CEDAR_RED,RIGHT)
                self.rod((-7.227,4.121,5.867),(7.227,4.121,5.867),.078,BRONZE,'steel',8)
                self.lod=NEAR
                for i in range(63):
                    x=(i-31)*.229
                    self.rod((x,4.292,5.412),(x,4.196,5.793),.081,
                             tint(CLAY,.913+.129*cos(i*2.773)),'stone',6,True)
        with self.frame((.0,.0,-.491)):
            self.roof(8.129,14.947,6.655,2.892,RUSSET if self.variant else CLAY,True,False)
        self.lod=MID
        for j in range(4):
            z=-5.378+j*3.289
            self.box((.0,6.133,z),(7.174,.243,.284),POST,'wood')
            self.box((.0,7.461,z),(.196,2.894,.202),CEDAR_RED,'wood')
            for side in [-1.,1.]:
                self.beam((side*3.577,6.559,z),(.0,8.998,z),.239,.199,'wood',CHESTNUT,FWD)
                self.beam((side*2.576,6.217,z),(.0,7.612,z),.179,.139,'wood',CEDAR_RED,FWD)
            if j in (1,2):self.pendant((.0,3.717,z),6.149,6)
        self.ventilator(6.969,-4.653,4.389,6.671,self.accent,.757)

    def solar(self):
        # An upper belvedere at the seaward end of the winery. The original
        # roof runs beneath it, leaving the common timber frame intact.
        with self.frame((-6.246,-1.883,3.618)):
            self.lod=FAR
            self.box((.0,8.212,.0),(4.241,4.197,3.988),self.chalkcol,'plaster')
            self.hip(4.864,4.537,10.388,1.284,CLAY,1.502)
            for j in range(4):
                d=1.996 if j%2==0 else 2.121
                with self.frame(radial_point(O,d,j*.5*pi),j*pi*.5):
                    self.crown(4.122,10.053,self.accent)
                    for x in [-.947,.947]:
                        self.arched_window(x,8.728,.047,1.104,1.208,MARINE)
                    self.band(.0,8.481,4.067,.269,self.pigment,DIAMOND)
            self.lod=MID
            self.box((.0,8.571,.0),(4.422,.139,4.144),LIMESTONE,'stone')

    def arbour(self):
        side=-1
        x=5.688*side
        self.lod=MID
        for t in [-1.,1.]:
            xx=x+t*2.421
            self.box((xx,1.511,8.161),(.216,2.886,.214),POST,'wood',True)
            self.softbox((xx,.317,8.157),(.434,.537,.433),.044,QUOIN,'stone')
            self.beam((xx,2.249,8.161),(xx-.679*t,2.881,8.161),.153,.131,'wood',SILL,FWD)
        self.box((x,2.926,8.149),(5.591,.197,.222),CHESTNUT,'wood')
        for j in range(11):
            self.box((x+(j-5)*.527,3.069,7.364),(.108,.163,2.366),CEDAR_RED,'wood')
        self.espalier((x-2.421,.071,8.271),2.951,1.)
        self.espalier((x+2.421,.071,8.271),2.917,-1.)
        for i in range(3):
            path=[(x-2.532+j*.338,3.154+.146*cos(j*1.936),6.829+i*.639+.121*sin(j*1.652))for j in range(16)]
            self.grapevine(path,.189,.324,i!=1)
        self.bench((x,.085,7.176),3.077)
        self.chalk(-2.317,7.37,1.436)
        self.barrel(2.418,7.449,1.021,True)
        self.lod=NEAR
        self.amphora((2.411,.982,7.453),.922)
        self.bougainvillea((-side*8.266,.067,6.599),4.137,side)
        self.fluted_pot(-side*5.471,7.347,.913,CLAY,'da5945')
        self.fluted_pot(-side*6.324,7.262,1.124,MARINE,'dfbc43')


    def horizontal_cask(self,x,y,z,s=1.,tap=False):
        # Staves grow wider toward the belly and carry five steel hoops.
        self.lod=MID
        profile=[(-.813,.512),(-.736,.554),(-.441,.618),(.0,.651),(.441,.618),(.736,.554),(.813,.512)]
        for i in range(len(profile)-1):
            a,r=profile[i];b,t=profile[i+1]
            self.pipe((x,y,z+s*a),(x,y,z+s*b),r*s,'wood',CEDAR_RED if i<3 else CHESTNUT,16,t*s,False)
        self.pipe((x,y,z+s*.799),(x,y,z+s*.814),.516*s,'wood',SILL,18)
        self.pipe((x,y,z-s*.815),(x,y,z-s*.798),.514*s,'wood',SILL,16)
        self.lod=NEAR
        for a,r in [(-.745,.559),(-.41,.631),(.0,.661),(.41,.631),(.745,.559)]:
            self.pipe((x,y,z+s*(a-.026)),(x,y,z+s*(a+.027)),r*s,'steel',RAIL,16)
        for j in range(11):
            angle=TAU*j/11.
            self.tube([(x+r*s*cos(angle),y+r*s*sin(angle),z+s*a)for a,r in profile],.008*s,RIDGE,'wood',3)
        for i in range(5):
            xx=(i-2)*.168
            height=2.*sqrt(.512**2-xx**2)
            self.plane(x+xx*s,y,z+.82*s,.014*s,height*s,POST,'wood')
        self.disc(x,y+s*.076,z+.827*s,.182*s,CELLAR,'wood',15)
        self.disc(x,y+s*.076,z+.832*s,.154*s,ACACIA,'wood',15)
        self.disc(x,y+s*.076,z+.836*s,.107*s,CELLAR,'wood',13)
        if tap:
            q=(x,y-.228*s,z+.814*s)
            self.rod(q,add(q,(.0,.0,.286)),.036,BRASS)
            self.rod(add(q,(.0,.0,.261)),add(q,(.0,-.132,.261)),.041,BRASS)
            self.rod(add(q,(.0,.0,.157)),add(q,(.0,.139,.157)),.019,BRONZE)
            self.rod(add(q,(-.097,.145,.157)),add(q,(.097,.145,.157)),.024,BRASS)

    def caskroom(self):
        for side in [-1.,1.]:
            width=5.746
            x=5.541*side
            self.lod=MID
            self.solid((x,1.338,-5.766),(width,2.526,1.827))
            for z in [-6.441,-5.126]:
                self.box((x,.239,z),(width,.284,.163),POST,'wood')
                self.box((x,1.667,z),(width,.156,.202),POST,'wood')
                for sign in [-1.,1.]:
                    self.box((x+sign*(width*.5-.089),.966,z),(.156,1.729,.171),CEDAR_RED,'wood')
            for j in range(4):
                xx=(3.547+j*1.397)*side
                self.horizontal_cask(xx,1.046,-5.723,.981,j==2)
            for j in range(3):self.horizontal_cask((4.204+j*1.397)*side,2.311,-5.913,.928)
        self.lod=MID
        self.barrel(-7.643,-2.497,1.141)
        self.barrel(-6.684,-2.876,.947)
        self.barrel(7.471,-2.47,1.243,True)
        self.lod=NEAR
        self.amphora((7.476,1.176,-2.467),.94)
        self.crate(7.816,-1.393,.87)
        self.crate(7.317,-.681,.937)

    def winepress(self):
        x,y,z=INTERIOR['bodega']['press']
        self.lod=MID
        self.solid((x,1.391,z),(2.363,2.721,2.079))
        self.softbox((x,.297,z),(2.614,.387,2.192),.081,QUOIN,'stone')
        self.pipe((x,.492,z),(x,.566,z),1.036,'wood',POST,24)
        self.cornice((x,.611,z),1.018,.087,.117,SILL,'wood',22)
        for s in [-1.,1.]:
            self.box((x+s*1.101,1.788,z),(.21,3.168,.327),POST,'wood')
            self.beam((x+s*1.098,1.294,z),(x+s*1.093,.491,z+.911),.141,.183,'wood',SILL,RIGHT)
            for yy in [.792,2.41,3.061]:
                self.box((x+s*1.101,yy,z),(.229,.133,.351),BRONZE,'steel')
        self.box((x,3.143,z),(2.887,.332,.356),CEDAR_RED,'wood')
        self.box((x,2.872,z),(2.572,.176,.253),POST,'wood')
        self.pipe((x,2.073,z),(x,3.826,z),.126,'steel',RAIL,14)
        self.pipe((x,3.259,z),(x,3.484,z),.24,'steel',BRONZE,10)
        self.pipe((x,2.359,z),(x,2.674,z),.183,'steel',BRONZE,10)
        self.rod((x-.827,2.461,z-.624),(x+.927,2.461,z+.629),.057,POST,'wood',7,True)
        self.lod=NEAR
        self.tube([radial_point((x,2.673,z),.13,j*.57,j*.0141)for j in range(72)],.017,BRONZE,'steel',5)
        self.lod=MID
        for i in range(23):
            a=i*TAU/23.
            with self.frame((x,.0,z),a):
                self.box((.0,1.083,.807),(.202,.903,.093),tint(SILL,.947+.157*cos(i*2.134)),'wood')
                with self.layer(NEAR):
                    self.disc(.0,.846,.867,.023,BRASS,'steel',6)
        for h in (.713,1.081,1.462):
            self.cornice((x,h,z),.866,.049,.102,RAIL,'steel',25)
        self.pipe((x,1.349,z),(x,1.438,z),.793,'woven',RAISIN,23)
        self.pipe((x,1.844,z),(x,2.071,z),.741,'wood',CEDAR_RED,19)
        self.box((x,2.084,z),(1.361,.187,.594),CHESTNUT,'wood')
        self.lod=NEAR
        for j in range(11):
            self.grape_cluster(radial_point((x,1.606,z),.636,j*TAU/11),.271,MUST if j%3 else PURPLE)
        for j in range(24):
            v=radial_point((x,1.453,z),.547*(sin(j*1.726)**2),j*2.397)
            self.citrus(v,.071,RAISIN if j%4 else '785769')
        for j in range(3):
            xx=x-.083+j*.083
            self.beam((xx,.564,z+.791),(xx,.494,z+1.111),.079,.105,'wood',POST,RIGHT)
        turning(self,(x,.077,z+1.114),[(.0,.166),(.039,.216),(.311,.293),(.349,.298)],'steel',BRONZE,14,lid=False)
        self.pipe((x,.376,z+1.111),(x,.389,z+1.11),.278,'porcelain',MUST,14)

    def tasting(self):
        self.service(3.184,False)
        x,y,z=self.spec.counter
        self.lod=NEAR
        for i in range(4):
            self.bottle((x-.983+i*.298,y+.051,z-.213),.979+.06*sin(i),['2e3b2c','49271e'][i%2],
                        PEARL if i%2 else 'edc77e')
        for i in range(3):
            self.goblet((x-.659+i*.419,y+.051,z+.171),1.121,MUST if i<2 else 'd9ac66')
        self.platter((x+.896,y+.051,z+.073))
        self.amphora((x+1.388,y+.049,z-.072),.646)
        with self.frame((8.451,.0,2.416),-pi*.5):
            self.cupboard(.0,.331,2.981)
        self.bench((-5.291,.077,4.612),3.496)
        self.barrel(-6.284,3.342,.936)
        self.barrel(-4.927,3.331,.927,True)
        self.lod=NEAR
        self.bottle((-5.032,.902,3.316))
        self.goblet((-4.793,.908,3.353))
        self.amphora((-6.303,.912,3.326),.791)
        self.lod=MID
        self.blister(.0,3.672,-6.883,3.816,.622,.227,CELLAR,'wood')
        self.trim((.0,3.672,-6.862),3.761,.531,.031,.061,BRASS,'steel')
        self.fluted_pot(6.711,4.773,.887)
        self.fluted_pot(-7.634,4.464,1.014)
