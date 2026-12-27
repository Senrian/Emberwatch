"""Individual envelopes and trade details for the eight outer communities."""
from houses29_mesh import (O, RIGHT, UP, FWD, BARK, DARK, WASH, OAK, SLATE, BRASS, SNOW, SHADOW,
    IRON, BURLAP, add, sub, mul, unit, mid, cross, tint, pair, cos, sin, pi)

OUTPOSTS={
 'sawyer':(2.607,2.033,2.88,2.32,False,0.,.49,'logs','shutter',1,True),
 'onsen':(2.731,1.856,4.561,1.674,True,1.311,.656,'plaster','lattice',2,False),
 'rescue':(2.759,2.211,2.416,1.694,True,.0,.053,'iron','steel',1,True),
 'mani':(2.692,2.025,3.722,.012,False,.0,.182,'stone','shutter',1,False),
 'apiary':(2.591,1.931,3.114,2.349,False,.0,.62,'boards','alpine',1,False),
 'riggers':(2.642,1.944,3.242,1.891,True,.291,.442,'lap','coast',1,False),
 'pearl':(2.489,1.844,2.958,2.061,True,1.821,.526,'boards','coast',1,False),
 'glassworks':(2.586,2.037,3.218,1.787,False,.0,.487,'stone','arch',1,False),
}

class Ring:
    def camp(self):
        # Double-skinned winter bivouac. Curved aluminium stays carry
        # the snow load; the amber band remains visible in poor weather.
        width,depth=self.hw,self.hd
        y0=.983
        rise=3.125
        self.smoke=None
        self.door_pos=(0,0,depth)
        self.cleared=.793
        self.porch=(0,2.436,1.216)
        def cap(u,v,offset=0.):
            t=pi*v*.5
            a=u*pi*2
            return ((width+offset)*sin(a)*cos(t),y0+(rise+offset)*sin(t),(depth+offset)*cos(a)*cos(t))
        def ncap(u,v):
            t=pi*v*.5
            return unit((sin(u*pi*2)*cos(t)/width,sin(t)/rise,cos(u*pi*2)*cos(t)/depth))
        def tube(a,b,r,mat='iron',tone=SLATE):
            self.pipe(a,b,r,mat,tone,6,cap=False)
        for j in range(24):
            u=j/24.;w=(j+1)/24.
            a=cap(u,0);b=cap(w,0)
            normal=unit(add(ncap(u,0),ncap(w,0)))
            pa=(a[0],0,a[2]);pb=(b[0],0,b[2])
            self.face([a,b,pb,pa],normal,'iron','5a6463',axes=(unit(sub(a,b)),UP))
            tube(a,b,.068,'copper','d1b375')
            tube(pa,pb,.077)
            if j%2==0:tube(a,pa,.039)
            for k in range(10):
                v=k/10;top=(k+1)/10
                params=[(u,v),(w,v),(w,top),(u,top)]
                if k==9:params=params[:3]
                q=[cap(*p) for p in params]
                n=[ncap(*p) for p in params]
                mat='plaster'
                c='da6439' if k<=2 or k==5 else 'f0ddaa'
                if k in (1,2) and j in (3,4,5,9,10,15,18,19,20):
                    mat='room';c='e0aa73'
                if k>=6:mat='snow';c=SNOW
                self.face(q,n,mat,c,uv=[(a*6.,b*2.4) for a,b in params])
                if j%2==0:
                    tube(cap(u,v,.028),cap(u,top,.028),.039,'copper','62777a')
                if k in [1,3,6]:
                    tube(cap(u,v,.03),cap(w,v,.03),.035,'ceramic','e8cca8' if k!=6 else '748888')
                if j%2==0 and j not in (0,22) and k in (0,3,6):
                    self.fine=True
                    for k0,k1 in [(u,(j+2)/24.),((j+2)/24.,u)]:
                        pts=[cap(k0+(k1-k0)*i/5,v+.3*i/5,.064) for i in range(6)]
                        for a,b in zip(pts,pts[1:]):tube(a,b,.008,'iron',IRON)
                    self.fine=False
        self.lathe((0,y0+rise-.087,0),[(0,.351),(.178,.281),(.228,.279)],'iron',SLATE,16)
        self.pipe((0,4.222,0),(0,4.314,0),.149,'bulb','ff8053')
        self.block((0,1.239,depth-.498),(2.128,2.478,1.096),'iron','a29487')
        self.set_frame((0,0,depth+.083))
        self.block((0,1.206,.018),(1.941,2.381,.124),'plaster','ee7743')
        self.block((0,1.089,.093),(1.241,2.153,.08),'iron',SLATE)
        self.block((0,1.085,.134),(1.101,2.067,.074),'plaster','f56b39')
        self.block((0,.186,.181),(1.072,.245,.039),'iron','827369')
        # Double-gasketed storm door, frost glass, kick plate and dog latch.
        for i in range(2):
            self.pipe((0,1.565,.166+i*.045),(0,1.565,.212+i*.045),.374-i*.052,
                      'copper' if not i else 'ceramic','8b938d' if not i else SHADOW,24)
        self.pipe((0,1.565,.257),(0,1.565,.273),.291,'room','eeb975',24)
        self.pipe((0,1.565,.273),(0,1.565,.279),.293,'glass','9eb7cb',24)
        self.block((-.393,.971,.202),(.183,.236,.07),'iron',IRON)
        self.pipe((-.391,.965,.221),(-.391,.965,.273),.047,'copper',BRASS)
        self.pipe((-.432,.965,.281),(-.219,.878,.281),.027,'copper',BRASS)
        self.fine=True
        for j in range(13):
            a=pi*2*j/13.
            p=(.349*cos(a),1.565+.349*sin(a),.212)
            self.pipe(p,add(p,(0,0,.013)),.012,'copper','d1bd91',6)
        for s in (-1,1):
            self.block((s*.519,1.071,.191),(.043,2.031,.052),'copper','956544')
            self.block((0,1.069+s*.981,.192),(1.066,.047,.05),'iron',SLATE)
            p=(.527,1.064+s*.568,.194)
            self.block(p,(.204,.169,.073),'iron',IRON)
            self.pipe(add(p,(.03,-.129,.028)),add(p,(.03,.129,.028)),.043,'copper','b59e74',7)
        for j in range(-4,5):
            self.block((j*.108,.195,.203),(.059,.127,.013),'iron',IRON)
        self.fine=False
        self.block((0,.673,.184),(.409,.119,.024),'ceramic',WASH)
        self.block((0,.673,.187),(.119,.41,.026),'ceramic',WASH)
        for s in (-1,1):
            self.block((s*.824,1.188,.091),(.081,2.343,.01),'ceramic','fcf6d6')
            self.block((s*1.072,1.194,.008),(.086,2.412,.18),'iron',SLATE)
            self.beam((s*1.031,1.711,.052),(s*1.031,2.343,.613),.06,.073,'iron',SLATE,RIGHT)
        self.beam((0,2.529,-.318),(0,2.441,.662),.137,2.447,'iron','a55c41',RIGHT)
        self.beam((0,2.681,-.321),(0,2.556,.698),.147,2.504,'snow',SNOW,RIGHT)
        self.sconce((.711,2.027,.292))
        self.lamp_pos=add(self.lamp_pos,(0,0,depth+.083))
        self.set_frame()
        self.fine=True
        # Paired skis stowed under the overhang and a whip antenna.
        for j in (-1,1):
            a=(1.449+j*.126,.032,depth-.072)
            b=add(a,(-.319,1.925,-.194))
            self.beam(a,b,.137,.042,'ceramic','bd572f' if j>0 else '328690')
            self.beam(b,add(b,(-.02,.156,.091)),.119,.036,'ceramic',WASH)
            self.block(mid(a,b,.41),(.091,.103,.111),'iron',IRON)
        self.pipe((-1.813,1.391,-.32),(-1.813,5.179,-.32),.031,'iron',SLATE)
        self.pipe((-1.813,4.893,-.32),(-1.813,5.149,-.32),.049,'ceramic','c65938')
        for sign in (-1.,1.):
            for j in range(3):
                f=sign*(.111+j*.137)
                x,z=sin(pi*2*f),cos(pi*2*f)
                p=cap(f,.33,.05)
                q=(x*(width+.807),.019,z*(depth+.774))
                tube(p,q,.012,'oak','ddb771')
                self.pipe(add(q,(0,-.146,0)),add(q,(x*.074,.241,z*.061)),.028,'iron',SLATE,8)
                tube(mid(p,q,.731),mid(p,q,.771),.026,'ceramic','ef7439')
        self.fine=False

    def flags(self,a,b,count,sag,size):
        def q(t):return add(mid(a,b,t),(0,-sag*sin(pi*t),0))
        self.fine=True
        for i in range(count):
            p=q(i/count);r=q((i+1)/count)
            self.pipe(p,r,.011,'oak',BARK,5,cap=False)
            c=['b13e2b','dfac39','28746b','2b6084','f5e4b9'][i%5]
            for s,t in pair(3):
                def point(u,v):
                    return add(mid(p,r,.094+.809*u),(.032*v,-size*v,.052*sin(7.31*u+i+v)))
                vs=[point(s,0.),point(t,0.),point(t,1.),point(s,1.)]
                n=unit(cross(sub(vs[3],vs[0]),sub(vs[1],vs[0])))
                self.face(vs,n,'cloth',c,uv=[(s,0),(t,0),(t,1),(s,1)])
        self.fine=False

    def flat_roof(self):
        # Ochre screen, snow-packed parapet and exposed rafter ends.
        x,z=self.hw,self.hd
        h=self.h
        for y,t,over,mat,c in [
            (-.611,.573,.066,'plaster','9e3928'),(-.309,.084,.127,'oak',DARK),
            (-.181,.186,.174,'oak','ba7639'),(-.062,.121,.225,'plaster','a1432e'),
            (.048,.123,.179,'snow',SNOW)]:
            self.block((0,h+y,0),(2*(x+over),t,2*(z+over)),mat,c)
        self.block((-.251,h+.479,-.132),(2.462,.977,2.251),'plaster','ae3c2f')
        self.block((-.251,h+.996,-.132),(2.669,.163,2.465),'oak',OAK)
        self.block((-.251,h+1.134,-.132),(2.696,.132,2.523),'snow',SNOW)
        self.lathe((-.246,h+1.177,-.138),[(0,.164),(.183,.181),(.42,.115),(.461,.209),(.697,.061),(.746,.069)],
                   'copper','cc8a36',12)
        for i in range(3):
            xx=-1.068+i*.813
            self.block((xx,h+.583,1.017),(.631,.614,.089),'oak',DARK)
            self.block((xx,h+.575,1.074),(.469,.449,.032),'shoji','ffc58a')
            self.block((xx,h+.576,1.102),(.038,.487,.044),'oak',OAK)
        for s in (-1,1):
            self.pipe((s*(x-.171),h-.027,z-.2),(s*(x-.171),h+1.33,z-.2),.055,'oak',BARK)
            self.lathe((s*(x-.171),h+1.25,z-.2),[(0,.113),(.216,.051),(.277,.093),(.346,.039)],'copper','d69b4d')
            self.fine=True
            for j in range(22):
                self.block(((j-10.5)*.241,h-.171,s*(z+.172)),(.129,.134,.21),'paint',WASH)
            self.fine=False
        self.flags((-x+.172,h+1.211,z-.21),(x-.172,h+1.237,z-.21),17,.479,.237)

    def local_work(self):
        if self.style=='sawyer':self.lumber()
        elif self.style=='onsen':self.spring()
        elif self.style=='mani':self.parapet()
        elif self.style=='apiary':self.hives()
        elif self.style=='riggers':self.sails()
        elif self.style=='pearl':self.pearls()
        elif self.style=='glassworks':self.kiln()

    def lumber(self):
        x,z=self.hw,self.hd
        # Roofed lumber rack held by diagonal braces, rough-cut spruce
        # boards separated by stickers so air can dry the end grain.
        self.block((x+.345,.096,0),(.916,.178,3.969),'oak',DARK)
        for p in (-1.781,-.793,.84,1.841):
            self.block((x+.66,1.139,p),(.113,2.176,.116),'oak',BARK)
            self.beam((x+.01,2.69,p),(x+.84,2.214,p),.124,.116,'oak',OAK)
            self.beam((x+.066,.092,p),(x+.696,1.518,p),.076,.089,'oak',OAK)
        self.beam((x-.093,2.803,0),(x+.969,2.297,0),.116,4.122,'boards',BARK)
        self.beam((x-.063,2.908,0),(x+.997,2.411,0),.162,4.177,'snow',SNOW)
        for j in range(5):
            y=.224+j*.126
            for d in (.234,.49):
                end=self.rng.uniform(1.698,2.021)
                self.block((x+d,y,end-1.874),(.238,.089,3.748),'oak',tint('f9d9ab',self.rng.uniform(.82,1.)))
            for p in (-1.4,1.414):
                self.block((x+.346,y+.059,p),(.524,.038,.098),'oak',DARK)
        # Long crosscut saw and end handles mounted under the door gable.
        p=(.0,3.852,z+.123)
        self.beam(add(p,(-.918,-.071,0)),add(p,(.918,.075,0)),.139,.027,'copper','9ba8af')
        for s in (-1,1):
            a=add(p,(s*.933,s*.083,0))
            self.pipe(add(a,(0,-.176,0)),add(a,(0,.189,0)),.033,'oak',OAK,7)
        self.fine=True
        for i in range(26):
            a=add(p,(-.918+.07*i,-.143+.0056*i,.014))
            self.face([a,add(a,(.042,-.043,0)),add(a,(.069,.004,0))],FWD,'iron','ccbba7')
        self.fine=False
        self.snow_kit()

    def spring(self):
        # Slate trough and bamboo water run on the sheltered veranda.
        z=self.hd
        x=1.014
        self.block((x,.188,z+.381),(1.189,.369,.542),'stone','c4c8c3')
        self.block((x,.377,z+.381),(1.018,.019,.43),'ceramic','75aab2')
        for s in (-1,1):
            self.block((x,.396,z+.382+s*.24),(1.229,.084,.063),'stone','bdc0b4')
            self.block((x+s*.569,.397,z+.382),(.088,.087,.505),'stone','adb5a4')
        a=(x+.409,.313,z+.238);b=add(a,(0,.571,0))
        self.pipe(a,b,.06,'oak','c5b968',9)
        self.pipe(add(b,(.098,-.067,0)),add(b,(-.42,-.143,.09)),.045,'oak','d7ce79',9)
        self.pipe(add(b,(-.42,-.147,.088)),(x-.029,.371,z+.356),.009,'ceramic','afd1d5',6)
        # Pierced light screens on either end of the upper gallery.
        for s in (-1,1):
            for j in range(8):
                xx=s*(self.hw-.079-j*.066)
                self.pipe((xx,2.298,z+.52),(xx,4.189,z+.381),.026,'oak','bda573',6,cap=False)
            self.block((s*(self.hw-.319),4.185,z+.381),(.617,.088,.101),'oak',DARK)
        # Reed blind with lashings, rolled up over the baths.
        self.pipe((-1.87,4.198,z+.393),(1.904,4.198,z+.393),.114,'oak','d1bd72',12)
        for xx in (-1.764,-.38,.373,1.788):
            self.pipe((xx-.029,4.198,z+.393),(xx+.029,4.198,z+.393),.121,'oak',DARK,10,cap=False)

    def parapet(self):
        # Black splayed surrounds and painted string courses.
        z=self.hd
        for s in (-1,1):
            x=s*self.hw*.603
            for d in (-1,1):
                self.beam((x+d*.679,.681,z+.091),(x+d*.578,2.236,z+.091),.144,.099,'oak',SHADOW)
            for y in (2.178,2.324):
                self.block((x,y,z+.128),(1.501,.106,.22),'plaster','ac3d24')
            self.block((x,2.429,z+.143),(1.588,.085,.243),'snow',SNOW)
            self.block((s*.692,1.071,z+.125),(.202,2.142,.221),'plaster','bc5030')
        for j in range(5):
            y=2.57+j*.079
            self.block((0,y,z+.085),(1.63+.134*j,.071,.239),'oak',OAK if j%2==0 else BARK)
        for k in (-1,0,1):
            p=(k*.572,3.372,z+.109)
            self.pipe(p,add(p,(0,0,.048)),.16,'copper','cd974f',14)
            self.pipe(add(p,(0,0,.051)),add(p,(0,0,.058)),.122,'ceramic','983e23',11)
        self.fine=True
        for row in range(2):
            for i in range(6):
                xx=1.156+.212*i
                self.block((xx,.299+row*.231,z+.121),(.204,.206,.096),'plaster','b44b2c')
                self.pipe((xx,.299+row*.231,z+.212),(xx,.304+row*.231,z+.225),.062,'copper',BRASS,9)
        self.fine=False

    def hives(self):
        # An apiary wall lives under the eaves, ventilated at the top.
        x,z=self.hw,self.hd
        self.block((-x-.318,.311,0),(.759,.134,3.449),'oak',DARK)
        for p in (-1.404,0.,1.377):
            self.block((-x-.622,.814,p),(.121,1.631,.135),'oak',BARK)
        self.beam((-x+.02,2.178,0),(-x-.849,1.714,0),.124,3.786,'boards',OAK)
        for i in range(4):
            zz=-1.138+.751*i
            for j in range(3):
                y=.563+j*.331
                self.block((-x-.325,y,zz),(.496,.301,.691),'oak',OAK)
                self.block((-x-.589,y,zz),(.039,.288,.673),'ceramic',['cd8736','ae5132','729e9c','7e893a'][(i+j)%4])
                self.block((-x-.636,y-.119,zz),(.171,.034,.386),'oak',OAK)
                self.block((-x-.619,y-.081,zz),(.024,.039,.249),'oak',SHADOW)
        # Gable vent with honeycomb cut-outs. Each cell has a metal rim.
        p=(0,3.927,z+.267)
        for i in (-2,-1,0,1,2):
            for j in range(3-abs(i)//2):
                a=add(p,(i*.239,.26*j-.177-.127*(i%2),0))
                self.pipe(add(a,(0,0,-.132)),a,.148,'copper','ce9b4d',6)
                self.pipe(add(a,(0,0,.001)),add(a,(0,0,.014)),.123,
                          'room' if (i+j)%3 else 'oak','ffad47' if (i+j)%3 else DARK,6)
        self.fine=True
        self.block((1.593,.052,z+.302),(1.381,.121,.638),'oak',OAK)
        for xx,s in [(1.278,.221),(1.898,.256)]:
            for j in range(9):
                radius=s*(1.-.694*(j/9.)**3.2)
                y=.117+j*.059
                self.pipe((xx,y,z+.317),(xx,y+.074,z+.317),radius,'oak',tint('ffe193',1.-.067*(j%2)),11,radius-.015)
            self.block((xx,.206,z+.314+s),(.123,.052,.042),'oak',SHADOW)
        self.fine=False


    def sails(self):
        x,z=self.hw,self.hd
        # A triangular test sail hangs on a short set of spars. Two seams
        # and the reefed lower edge carry the alternating canvas panels.
        a=(x-.434,2.731,z+.527)
        b=add(a,(0,3.926,0))
        c=add(a,(-2.417,.263,0))
        self.pipe((a[0],.023,a[2]),add(b,(0,.25,0)),.066,'oak',OAK,11,.041)
        self.pipe(add(a,(.246,0,0)),add(c,(-.163,0,0)),.051,'oak',BARK,8)
        self.pipe(add(b,(0,.243,0)),add(c,(-.138,0,0)),.016,'oak',OAK,6)
        def point(u,v):
            p=mid(mid(a,b,.913*v),mid(c,b,.913*v),u)
            return add(p,(-.047,.064,.1+.307*(1-v)*sin(u*pi)))
        for i in range(8):
            for s,t in pair(6):
                p=[point(s,i/8),point(t,i/8),point(t,(i+1)/8),point(s,(i+1)/8)]
                n=unit(cross(sub(p[3],p[0]),sub(p[1],p[0])))
                self.face(p,n,'sail','be4f38' if i in (0,5) else 'e9ddc3',
                          uv=[(s,1-i/8),(t,1-i/8),(t,1-(i+1)/8),(s,1-(i+1)/8)])
        self.fine=True
        # Reef points, a bolt rope sewn into the leech, and rigging eyes.
        for j in range(8):
            u=j/8.
            p=point(0.,u)
            self.pipe(p,point(0.,u+.125),.018,'oak',OAK,6,cap=False)
            q=point(1.,u)
            self.pipe(q,point(1.,u+.125),.017,'oak',OAK,6,cap=False)
            self.pipe(point(u,0.),point(u+.125,0.),.019,'oak',OAK,6,cap=False)
            for v in [.254,.529]:
                q=add(point(u,v),(0,.037,.054))
                self.pipe(q,add(q,(0,0,.026)),.019,'copper','97764a',7)
                self.pipe(q,add(q,(.013,-.154,.039)),.007,'oak',BARK,5)
        self.pipe((a[0],a[1],a[2]+.043),add(c,(-.038,.03,.044)),.036,'oak',BARK,8,cap=False)
        self.pipe(add(c,(.039,-.022,.047)),(-2.37,.824,z+.563),.013,'oak',OAK,6)
        self.fine=False
        self.flags((-x+.144,3.35,z+.497),b,10,.911,.176)
        self.pipe((-x+.144,2.021,z+.497),(-x+.144,3.474,z+.497),.039,'oak',BARK)
        for s in (-1,1):
            p=(s*(x-.402),.412,z+.228)
            self.block(add(p,(0,.016,-.119)),(.127,.186,.222),'oak',DARK)
            for j in range(4):
                self.arch(add(p,(0,0,.036*j)),.204+.013*sin(j),.034,.041,'oak','f0d89c',15,0,2*pi)

    def pearls(self):
        x,z=self.hw,self.hd
        # A continuous bound reed course, with irregular ends and visible
        # stitching, softens the silhouette of this hipped coastal roof.
        W=z+self.over
        D=x+self.over
        high=self.h-self.over*self.rise/z+.172
        for s in (-1,1):
            self.beam((-D,high-.072,s*W),(D,high-.072,s*W),.23,.212,'oak','f4ce78')
            self.beam((s*D,high-.072,-W),(s*D,high-.072,W),.23,.212,'oak','eac784')
            self.fine=True
            for j in range(87):
                xx=D*(j/43.-1.)
                p=(xx,high+.011,s*(W+.059))
                self.beam(add(p,(0,.134,-s*.149)),add(p,(0,-self.rng.uniform(.13,.261),s*.046)),
                          .092,.071,'oak',self.rng.choice(['e1c589','c58142','ffe0a3']),RIGHT)
            self.fine=False
        # Strings of iridescent shell discs, grouped on either side of
        # the doorway, with a wicker sorting basket below the left window.
        self.fine=True
        for s in (-1,1):
            for i in range(5):
                xx=s*(1.407+.157*i)
                h=1.585+.196*sin(i*7.+s)
                self.pipe((xx,h,z+.428),(xx,2.379,z+.428),.007,'oak',BARK,5)
                for j in range(5):
                    y=h+.123*j
                    self.pipe((xx,y,z+.408),(xx+.019,y+.013,z+.438),.05,
                              'ceramic',self.rng.choice(['b9dbdf','efc19a','edddd0','c5ada9']),7)
        p=(-1.567,.0,z+.369)
        self.lathe(p,[(0,.19),(.274,.287),(.332,.271)],'oak',OAK,12)
        for j in range(5):
            y=.07+.056*j
            self.pipe(add(p,(0,y,0)),add(p,(0,y+.019,0)),.228+j*.019,'oak',BARK,12,cap=False)
        for j in range(13):
            a=j*.49
            c=add(p,(.163*cos(a),.336,.153*sin(a)))
            self.pipe(c,add(c,(0,.026,.041)),.054,'ceramic','aebcb3',7)
        self.fine=False

    def kiln(self):
        z=self.hd
        # A pair of flared firebrick flues connected to the same small
        # glass furnace. The warm vent is protected by an iron grille.
        for j in range(2):
            x=.786+j*.746
            h=self.h+self.rise+.681-j*.322
            self.lathe((x,self.h-.116,-.639),[(0,.458),(.813,.391),(1.367,.296),(h-self.h,.215)],'brick','ad6644',12)
            for y in (h-.417,h-.175):
                self.pipe((x,y,-.639),(x,y+.129,-.639),.282,'stone','745452',12)
            self.pipe((x,h-.05,-.639),(x,h+.097,-.639),.25,'ceramic','aa6747',12)
            self.pipe((x,h+.093,-.639),(x,h+.099,-.639),.184,'ceramic',SHADOW,12)
        self.smoke=(.786,self.h+self.rise+.795,-.639)
        self.pipe((0,3.576,z+.026),(0,3.576,z+.217),.473,'stone','c1a08e',17)
        self.pipe((0,3.576,z+.22),(0,3.576,z+.225),.369,'bulb','f4963e',17)
        for j in range(-3,4):
            x=j*.097
            h=(.376**2-x*x)**.5
            self.pipe((x,3.576-h,z+.246),(x,3.576+h,z+.246),.024,'iron',IRON,7)
        self.fine=True
        # Blown glass sample globes and twin hanging wires above the sill.
        for s in (-1,1):
            a=(s*1.683,2.232,z+.303)
            self.beam((a[0],a[1],z+.011),a,.078,.093,'iron',SLATE,RIGHT)
            self.pipe(add(a,(-.532,0,0)),add(a,(.534,0,0)),.031,'oak',OAK,7)
            for j in range(5):
                p=add(a,((j-2)*.209,-.321-.103*cos(j*3.93),0))
                self.pipe(p,(p[0],a[1],p[2]),.006,'copper',BRASS,5)
                self.lathe(p,[(-.093,.033),(-.048,.076),(.043,.081),(.081,.03),(.11,.021)],
                           'bulb' if j%2==0 else 'shoji',['d08d3a','6ca499','be4731','719abb','d79b64'][j],9)
        self.fine=False
