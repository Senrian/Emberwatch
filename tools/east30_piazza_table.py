"""Bentwood bistro chairs, cane seats, a mosaic table and afternoon coffee."""
from east30_piazza_base import *

class Cafe(Piazza):
    def __init__(self,kind,variant,press):
        super().__init__(kind,variant,press)
        self.tabletop()
        for i,a in enumerate(SEAT_ANGLES):
            with self.frame(spoke(a,.92),a+pi):
                self.chair(i)
            with self.frame(spoke(a,.327,.763),a):
                self.saucer(i)
        self.blooms()

    def tabletop(self):
        self.fine=False
        turning(self,(.0,-.066,.0),[(.0,.139),(.111,.141),(.167,.132),(.201,.087),
                (.227,.067),(.574,.053),(.623,.079),(.692,.083),(.76,.211)],
                'gild','3e4b4a',16)
        for i in range(4):
            with self.frame(O,i*pi*.5+.353):
                pts=[(.0,.169,.08),(.0,.131,.163),(.0,.126,.277),
                     (.0,.113,.332),(.0,.079,.391),(.0,.031,.411),(.0,-.052,.402)]
                self.bent(pts,.025,'3a4140','gild',7)
                self.pipe((.0,-.067,.4),(.0,.041,.4),.04,'gild',BRONZE,8,.034)
                self.beam((.0,.548,.018),(.0,.713,.391),.034,.036,'gild',CHAR,RIGHT)
        self.pipe((.0,.691,.0),(.0,.761,.0),.511,'spruce',CHESTNUT,32,.52)
        self.pipe((.0,.747,.0),(.0,.759,.0),.526,'gild',BRONZE,32,.527,False)
        self.pipe((.0,.718,.0),(.0,.728,.0),.522,'gild',BRONZE,32,.523,False)
        # Twenty-four painted border tiles around a warm ivory field.
        for i in range(32):
            a=i*TAU/32.;b=(i+1)*TAU/32.
            q=[(.0,.763,.0),spoke(a,.498,.763),spoke(b,.498,.763)]
            self.face(q,UP,'plate',PACIFIC,uv=[(v[0],v[2])for v in q])
        self.fine=True
        for y,r in [(.147,.091),(.191,.073),(.259,.065),(.532,.063),(.617,.079)]:
            self.pipe((.0,y,.0),(.0,y+.011,.0),r,'gild',BRONZE,14,cap=False)

    def chair(self,i):
        self.fine=False
        paint=(CHESTNUT,'855033','754b34')[i]
        # Bent legs, visible ferrules and the stretcher hoop.
        for side in (-1.,1.):
            for end in (-1.,1.):
                a=(.184*side,-.066,.181*end)
                b=(.143*side,.413,.144*end)
                self.pipe(a,b,.017,'spruce',paint,9,.024)
                self.pipe(a,mid(a,b,.211),.019,'gild',BRONZE,8,.021)
            self.bent([(side*.147,.388,-.131),(side*.182,.541,-.156),(side*.192,.723,-.183),
                       (side*.198,.849,-.211)],.024,paint,'spruce',7)
        self.loop((.0,.214,.0),.211,.0,.211,.015,paint,'spruce',7,18)
        turning(self,(.0,.389,.0),[(.0,.212),(.011,.231),(.04,.237),(.057,.231),(.064,.219),
                            (.065,.191)],'spruce',paint,19)
        self.pipe((.0,.449,.0),(.0,.457,.0),.193,'wicker',WICKER,22)
        crown=[]
        for j in range(13):
            a=j*pi/12.
            crown.append((.198*cos(a),.849+.131*sin(a),-.211-.037*sin(a)))
        self.bent(crown,.024,paint,'spruce',8)
        for h in [.797,.882]:
            q=[((k-4)*.042,h+.031*sin(k*pi/8.),-.206-.034*sin(k*pi/8.))for k in range(9)]
            self.bent(q,.017,paint,'spruce',7)
            for side in [-1,1]:
                self.rod((side*.156,h,-.206),(side*.184,h,-.204),.017,paint,'spruce',6)
        self.fine=True
        # The little open fan under the back top.
        for j in range(9):
            t=j*pi/8.
            self.rod((.168*cos(t),.8+.022*sin(t),-.201-.032*sin(t)),
                     (.172*cos(t),.87+.04*sin(t),-.206-.038*sin(t)),.008,WICKER,'wicker',6)
        self.bent([(-.164,.777,-.198),(-.116,.746,-.201),(-.076,.682,-.188),
                   (-.067,.611,-.187),(-.077,.539,-.184),(-.124,.462,-.171)],.014,paint,'spruce',6)
        self.bent([(.164,.777,-.198),(.116,.746,-.201),(.076,.682,-.188),
                   (.067,.611,-.187),(.077,.539,-.184),(.124,.462,-.171)],.014,paint,'spruce',6)
        self.loop((.0,.449,.0),.218,.0,.218,.004,BRONZE,'gild',5,19)
        for side in [-1,1]:
            self.rod((side*.122,.424,-.167),(side*.17,.426,-.164),.017,BRONZE,'gild',7,True)
            self.bent([(side*.164,.469,-.139),(side*.174,.486,-.141),(side*.164,.509,-.141)],
                      .011,BRONZE,'gild',5)

    def saucer(self,i):
        self.fine=True
        shade=(PACIFIC,FOREST,CRETE)[i]
        if i==2:
            # A folded napkin beside a pastry and a small fruit knife.
            self.softbox((-.086,.011,-.013),(.121,.021,.21),.008,OYSTER,'check')
            self.box((-.083,.029,.029),(.016,.012,.103),WALNUT,'spruce')
            self.box((-.083,.028,-.059),(.024,.005,.092),ALU,'gild')
            turning(self,(.072,.0,.0),[(.0,.074),(.016,.128),(.022,.125),(.014,.071)],
                   'glaze',OYSTER,21)
            self.loop((.072,.023,.0),.116,.0,.116,.003,shade,'glaze',5,21)
            for k in range(7):
                a=(k-3)*.356
                p=(.072+.082*sin(a),.043+.008*cos(a),.033-.057*cos(a))
                size=.031-.009*abs(k-3)/3.
                with self.frame(p,a):
                    self.ellipsoid(O,(size*.691,size,size*1.39),tint(BAGUETTE,.99-.031*abs(k-3)),
                                   'crumb',7,4)
            return
        turning(self,O,[(.0,.052),(.01,.079),(.021,.112),(.024,.113),(.026,.107),
                         (.017,.078),(.014,.057)],'glaze',OYSTER,18)
        turning(self,(0.,.014,.0),[(.0,.033),(.007,.039),(.017,.043),(.046,.061),
                    (.084,.064),(.086,.061),(.081,.058),(.023,.042)],'glaze',OYSTER,18)
        for y,r in [(.048,.058),(.092,.065),(.025,.096)]:
            self.loop((.0,y,.0),r,.0,r,.0027,shade,'glaze',4,17)
        self.pipe((.0,.083,.0),(.0,.089,.0),.058,'coffee','6a371c',20)
        self.bent([(.059,.089,.0),(.091,.087,.0),(.104,.079,.0),(.101,.06,.0),
                   (.088,.046,.0),(.054,.046,.0)],.008,OYSTER,'glaze',7)
        self.rod((-.133,.007,-.052),(-.131,.008,.092),.004,SILVER,'gild',7)
        self.ellipsoid((-.133,.008,-.06),(.018,.006,.031),SILVER,'gild',7,4)
        self.box((.132,.004,.026),(.049,.007,.082),shade,'linen')
        self.plane(.132,.007,.063,.038,.003,OYSTER,'ink_line')

    def blooms(self):
        self.fine=True
        turning(self,(.0,.764,.0),[(.0,.071),(.012,.084),(.066,.093),(.121,.069),
            (.144,.056),(.179,.057),(.186,.064),(.196,.066),(.197,.052),(.151,.044)],
            'glaze',OYSTER,17)
        for h,r in [(.811,.095),(.865,.081),(.938,.059),(.958,.068)]:
            self.pipe((.0,h,.0),(.0,h+.006,.0),r,'glaze',PACIFIC,18,cap=False)
        self.pipe((.0,.924,.0),(.0,.939,.0),.051,'glaze','2d3b32',16)
        for j in range(8):
            a=j*2.398
            q=spoke(a,.048+.019*sin(a),.924)
            head=spoke(a,.108,1.108+.057*cos(7.411*j))
            self.rod(q,head,.0035,OIL,'spruce',4)
            self.sprig(mid(q,head),spoke(a+.19,.052,.04),FOREST,.014)
            for i in range(4):
                p=add(head,spoke(a+i*1.541,.009,.019*i))
                self.ellipsoid(p,(.013,.014,.011),tint('825e95',.994+.081*i),'grape',5,3)
