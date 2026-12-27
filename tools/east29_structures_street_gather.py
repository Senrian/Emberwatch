"""Tea gathering, communal dinner and two traditional board games."""
from east29_structures_street_base import *
from east29_structures_furnishings import tea_service
from east29_structures_street_shore import catch

# Original centre lines for the small engraved stones. Each group is a
# stroke, coordinates are pairs on a 0..9 square viewed from the player.
STROKES={
    '车':'1292 401585 0797 5359',
    '马':'117165 2315858979 0767',
    '象':'3013 227253 1353 1395951513 5354 451605 4556676959 563707 674818 956697',
    '相':'2029 0343 2307 2336 5159 519199 5898 5393 5696',
    '仕':'3005 2329 6069 3494 4898',
    '士':'5059 0494 2898',
    '帅':'1117 30362718 5358 53939888 7079',
    '将':'3039 0214 061536 7153 527255 4595 747976 5667',
    '炮':'20152709 0305 4325 2638 6143 52929686 5474775765 54598897',
    '兵':'811235 2383 6366 0696 3779 3719 6799',
    '卒':'4051 1292 2305 2335 7365 7395 0696 5559',
    '楚':'2025 0141 2204 2234 7075 5191 7254 7294 159583 5558 5777 2618 277999',
    '河':'0213 0516 0825 3191 818938 435266 43636646',
    '汉':'0213 0415 0926 4282756839 436789',
    '界':'1116 11818616 1383 5156 463509 576498 3639 6669'
}

def emblem(a,x,y,z,key,size,c,invert=False,weight=.072):
    direction=-1. if invert else 1.
    for trace in STROKES[key].split():
        pts=[(x+(int(trace[i])-4.5)*size*.1111*direction,y,
              z+(int(trace[i+1])-4.5)*size*.1111*direction) for i in range(0,len(trace),2)]
        for p,q in zip(pts,pts[1:]):
            if length(sub(q,p))<.0001:continue
            delta=unit(sub(q,p));t=mul(cross(delta,UP),size*weight*.5)
            s=mul(delta,size*weight*.293)
            p=sub(p,s);q=add(q,s)
            a.face([sub(p,t),add(p,t),add(q,t),sub(q,t)],UP,'paper',c)

class Gathering(Fixture):
    def courtyard(self,chess):
        self.set_frame(O,pi*.5)
        self.lod=FAR
        c='998578' if chess else 'a7aaa1'
        self.solid((0,.422,0),(.975,.81,1.077))
        self.pipe((0,.02,0),(0,.129,0),.382,'stone',c,12,.349)
        self.pipe((0,.118,0),(0,.688,0),.236,'stone',c,10,.185)
        self.pipe((0,.594,0),(0,.741,0),.221,'stone',c,11,.382)
        self.softbox((0,.742,0),(1.027,.124,1.107),.029,c,'stone')
        self.box((0,.805,0),(.913,.042,1.006 if chess else .916),'c49b69','wood')
        for s in (-1,1):
            x=s*.934
            self.solid((0,.261,x),(.383,.483,.368))
            self.pipe((0,.017,x),(0,.433,x),.211,'stone',c,10,.171)
            turning(self,(0,.381,x),[(0,.215),(.014,.237),(.077,.237),(.099,.223)],'stone',c,19)
        self.lod=MID
        for s in (-1,1):
            x=s*.934
            self.pipe((0,.019,x),(0,.089,x),.224,'stone',GREY,13)
            self.pipe((0,.359,x),(0,.388,x),.19,'stone',GREY,13)
            self.pipe((0,.476,x),(0,.487,x),.204,'stone',c,21)
            self.box((s*.469,.805,0),(.026,.044,1.048),BROWN,'wood')
            self.box((0,.805,s*.528),(.968,.044,.024),BROWN,'wood')
        self.box((0,.629,0),(.808,.12,.749),'736e62','stone')

    def xiangqi(self):
        self.courtyard(True)
        grid=.097
        y=.828
        for j in range(10):
            self.patio(0,y,(j-4.5)*grid,.779,.0036,'4d3325','paper')
        for i in range(9):
            for s in (-1,1):
                self.patio((i-4)*grid,y,s*.2425,.0036,.391,'553323','paper')
            if i in (0,8):self.patio((i-4)*grid,y,0,.004,.101,'553323','paper')
        for s in (-1,1):
            self.patio(s*.405,.829,0,.006,.913,'662d24','paper')
            self.patio(0,.829,s*.453,.816,.006,'662d24','paper')
            for t in (-1,1):
                self.patio(0,.829,s*.339,.0034,.274,'5d3827','paper',t*pi*.25)
        # A partly developed game: cannons on the second line, horses out
        # and advanced pawns. Pieces face the owner of each army.
        setup=[
            ('车',0,0),('马',2,2),('象',2,0),('士',3,0),('将',4,0),('士',5,0),
            ('象',6,0),('马',6,2),('车',8,0),('炮',4,2),('炮',7,2),
            ('卒',0,3),('卒',2,3),('卒',4,3),('卒',6,4),('卒',8,3),
            ('车',0,9),('马',2,7),('相',2,9),('仕',3,9),('帅',4,9),('仕',5,9),
            ('相',6,9),('马',6,7),('车',8,9),('炮',1,7),('炮',4,7),
            ('兵',0,6),('兵',2,5),('兵',4,6),('兵',6,6),('兵',8,6)]
        for j,(piece,i,k) in enumerate(setup):
            x=(i-4)*grid+sin(j*1.939)*.0024
            z=(k-4.5)*grid+.0021*cos(j)
            shade='30271e' if k<=4 else 'a12e21'
            self.lod=MID
            self.pipe((x,.827,z),(x,.849,z),.041,'wood','b78956',10)
            self.lod=NEAR
            self.pipe((x,.848,z),(x,.852,z),.04,'paper',shade,14)
            self.pipe((x,.852,z),(x,.855,z),.036,'wood','e9c088',14)
            emblem(self,x,.857,z,piece,.051,shade,k<=4,.094)
        for key,xx in zip('楚河汉界',(-.265,-.154,.159,.26)):
            emblem(self,xx,.831,.0,key,.062,'543421',False,.089)

    def stone(self,x,y,z,c,r=.036):
        # Convex shells with a curved normal field around their rim.
        turning(self,(x,y,z),[(0,.79*r),(.005,.97*r),(.011,r),(.017,.846*r),(.021,.475*r),(.022,.13*r)],
                'porcelain',c,12,False)

    def weiqi(self):
        self.courtyard(False)
        # Match the playable nine-line board, including its five star points.
        grid=.086
        for j in range(9):
            p=(j-4)*grid
            self.patio(p,.829,0,.0048,.694,'453326','paper')
            self.patio(0,.829,p,.694,.0048,'453326','paper')
        for i,j in [(-2,-2),(2,2),(2,-2),(-2,2),(0,0)]:
            self.pipe((i*grid,.829,j*grid),(i*grid,.831,j*grid),.011,'paper',CHAR,10)
        setup=('.........','..W.BW...','.WBWB.B..','..BW..B..','.WWBB.WB.',
               '..BWW.B..','..B.WBW..','...WB.B..','.........')
        for j,line in enumerate(setup):
            for k,who in enumerate(line):
                if who=='.':continue
                xx=(k-4)*grid+.0014*sin(j*1.74+k)
                zz=(j-4)*grid+.0012*cos(k*2.319-j)
                self.stone(xx,.829,zz,'e6e4d7' if who=='W' else '201f1d')
        self.lod=NEAR
        for s in (-1,1):
            x=s*.238;z=s*.429
            turning(self,(x,.828,z),[(0,.046),(.019,.07),(.051,.084),(.085,.083),
                    (.089,.08),(.087,.075),(.068,.074)],'wood','9c6036',17)
            a='e6e4d7' if s>0 else '20201c'
            for side in (-1,1):self.stone(x+.035*side,.895,z,a,.034)
            self.stone(x,.908,z+.026,a,.033)
            self.stone(x,.913,z-.033,a,.032)

    def wicker_chair(self,x,angle):
        self.solid((x,.512,0),(.692,.991,.747))
        self.set_frame((x,0,0),angle)
        self.lod=FAR
        self.pipe((0,.423,0),(0,.516,0),.343,'rattan',WICKER,13,.358)
        self.pipe((0,.51,0),(0,.546,0),.305,'woven','e6d3ac',13,.289)
        for s in (-1,1):
            for t in (-1,1):
                self.pipe((s*.239,.006,t*.247),(s*.195,.47,t*.187),.033,'rattan',WICKER,7,.024)
        def curve(t,k):
            a=t*3.64-.249
            r=.329+.079*k
            hh=k*(.203+.368*sin(pi*t))+.474
            return (cos(a)*r,hh,-sin(a)*r)
        for u,v in pair(13):
            pts=[curve(u,0),curve(v,0),curve(v,1),curve(u,1)]
            n=unit(cross(sub(pts[1],pts[0]),sub(pts[2],pts[0])))
            tex=[(u*.884,0),(v*.884,0),(v*.884,.421),(u*.884,.421)]
            self.face(pts,n,'rattan',WICKER,uv=tex)
            self.face(pts,mul(n,-1),'rattan',WICKER,uv=tex)
            self.lod=MID
            self.rod(curve(u,1),curve(v,1),.029,PINE,'wood',7)
            self.rod(curve(u,0),curve(v,0),.027,PINE,'wood',6)
            self.lod=NEAR
            self.rod(curve(u,.873),curve(v,.873),.012,OAK,'wood',5)
            self.rod(curve(u,0),curve(u,1),.012,PINE,'wood',5)
            self.lod=FAR
        self.lod=MID
        for s in (-1,1):
            self.rod((s*.218,.231,-.215),(s*.218,.231,.213),.019,PINE,'wood')
            self.rod((s*.206,.436,.153),(s*.388,.689,.094),.021,PINE,'wood')
        self.set_frame()

    def tea(self):
        self.lod=FAR
        self.solid((0,.369,0),(1.039,.731,1.048))
        self.pipe((0,.67,0),(0,.764,0),.662,'rattan',WICKER,26)
        self.pipe((0,.762,0),(0,.777,0),.641,'wood','906039',26)
        self.pipe((0,.013,0),(0,.097,0),.367,'rattan','865b33',14,.349)
        turning(self,(0,.079,0),[(0,.342),(.178,.214),(.342,.193),(.491,.277),(.602,.406)],'rattan',WICKER,13)
        self.lod=MID
        for j in range(18):
            th=j*2*pi/18.
            self.rod((.346*sin(th),.09,.346*cos(th)),(.201*sin(th),.443,.201*cos(th)),.012,PINE,'wood',5)
            self.rod((.201*sin(th),.443,.201*cos(th)),(.412*sin(th),.677,.412*cos(th)),.013,PINE,'wood',5)
        self.wicker_chair(-1.026,pi*.5)
        self.wicker_chair(1.026,-pi*.5)
        self.lod=NEAR
        tea_service(self,-.027,.778,.0)

    def dining(self):
        self.lod=FAR
        self.solid((0,.424,.0),(1.24,.798,1.221))
        self.pipe((0,.732,0),(0,.792,0),.717,'paintwork',PAINT,33)
        self.pipe((0,.788,0),(0,.801,0),.683,'steel','bcac96',33)
        for k in range(4):
            t=pi*.25+k*pi*.5
            x=sin(t)*.323;z=cos(t)*.323
            self.pipe((x,.014,z),(x,.757,z),.041,'steel',ALU,7)
            x=sin(t)*1.061;z=cos(t)*1.061
            self.solid((x,.241,z),(.456,.463,.456))
            self.set_frame((x,0,z),t)
            self.softbox((0,.466,0),(.419,.086,.419),.029,'db6a3b' if k%2==0 else '478287')
            for s in (-1,1):
                for d in (-1,1):
                    self.beam((s*.188,.017,d*.188),(s*.151,.463,d*.151),.071,.061,'steel','c65f28' if k%2==0 else '36727b')
            self.set_frame()
        self.lod=MID
        for k in range(4):
            t=pi*.25+k*pi*.5
            self.set_frame(O,t)
            p=(0,.803,.494)
            turning(self,p,[(.0,.057),(.04,.082),(.083,.092),(.096,.094),(.097,.086),(.052,.078)],'porcelain',WHITE,17)
            self.pipe((0,.858,.494),(0,.866,.494),.077,'porcelain','9f5c29',14)
            self.lod=NEAR
            self.pipe((0,.891,.494),(0,.894,.494),.094,'porcelain','4a6c87',14,cap=False)
            for j in range(6):
                q=(.046*cos(j),.868,.494+.043*sin(j*1.429))
                self.rod(q,add(q,(.014,.002,.008)),.004,'7a903e','paper',5)
            self.lod=MID
            for d in (-1,1):
                self.rod((d*.009-.126,.817,.393),(d*.011-.153,.817,.624),.006,BROWN,'wood',5)
            turning(self,(.173,.803,.473),[(.0,.036),(.108,.039),(.119,.042),(.119,.035),(.093,.034)],'porcelain','d7d0b7',15)
            self.pipe((.173,.897,.473),(.173,.9,.473),.034,'porcelain','8d6336',11)
            self.set_frame()
        self.lod=NEAR
        # Shared meal, steamed whole fish, stir-fried greens and braised pork.
        for k in range(3):
            t=k*pi*2/3.
            p=(sin(t)*.195,.804,cos(t)*.195)
            turning(self,p,[(0,.106),(.021,.16),(.032,.166),(.032,.149),(.015,.117)],'porcelain',WHITE,19,False)
            self.pipe(add(p,(0,.028,0)),add(p,(0,.031,0)),.16,'porcelain','426d81',21,cap=False)
            self.pipe(add(p,(0,.016,0)),add(p,(0,.019,0)),.124,'porcelain',['a56133','485322','7d3d19'][k],15)
            if k==0:
                catch(self,add(p,(-.178,.042,-.008)),.362,(1.,.0,.0),FWD,3,False)
                for j in range(21):
                    a=1.824*j
                    dawn=.081*cos(a)
                    centre=add(p,(dawn,.059+.006*sin(a),.023*cos(a*1.723)))
                    dx=(.026*cos(j*.593),.002,.031*sin(j*.593))
                    self.rod(sub(centre,dx),add(centre,dx),.004,'a83922' if j%3==0 else '56872d','paper',5)
            elif k==1:
                for j in range(13):
                    angle=j*2.39997
                    u=(sin(angle),.0,cos(angle));v=cross(u,UP)
                    root=add(p,add(mul(u,-.043),(.0,.021+.0026*j,.0)))
                    mid_=add(root,mul(u,.092))
                    tip=add(mid_,add(mul(u,.076),mul(UP,.022)))
                    self.pipe(root,mid_,.009,'paper','a4af59',5,.013,False)
                    for sign in (-1,1):
                        ridge=mid(mid_,tip)
                        top=add(ridge,(.0,.019,.0))
                        left=add(add(ridge,mul(v,.033*sign)),mul(u,-.022))
                        right=add(add(ridge,mul(v,.031*sign)),mul(u,.017))
                        shade=tint('47752e',.91+.22*sin(j))
                        self.face([mid_,left,right,top],UP,'leaf',shade)
                        self.face([top,right,tip],UP,'leaf',shade)
            else:
                for j in range(16):
                    theta=j*2.39997
                    radius=.086-.0044*j
                    q=add(p,(radius*cos(theta),.036+.0039*j,radius*sin(theta)))
                    self.set_frame(q,theta)
                    self.softbox(O,(.057,.053,.06),.011,tint('a05128',.826+.224*sin(theta)),'porcelain')
                    self.patio(.0,.027,.0,.033,.011,'ecac6e','paper')
                    self.set_frame()
                for j in range(7):
                    theta=j*.896
                    q=add(p,(.057*cos(theta),.096,.057*sin(theta)))
                    self.rod(q,add(q,(.024,.006,.016)),.006,'6b8b34','paper',5)
        for j in range(2):
            p=(.34+.129*j,.804,.021-.038*j)
            turning(self,p,[(.0,.041),(.017,.048),(.19,.048),(.212,.044),(.245,.025),(.299,.019),(.311,.022)],'porcelain','37503d',11)
            self.pipe(add(p,(0,.066,0)),add(p,(0,.151,0)),.049,'paper','c6ba88',11,cap=False)
            self.pipe(add(p,(0,.3,0)),add(p,(0,.317,0)),.023,'steel',GOLD,10)
