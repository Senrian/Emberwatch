"""Hand-set business notices and close-up fixtures for the existing shops."""
from east29_structures_patina_base import *

SIDES={
    'mart':('便利','鲜果','冷饮','生鲜到店','时令鲜果','新鲜蔬菜'),
    'shop':('百货','日用','零售','邻里日用','日常所需','小件杂货'),
    'noodle':('小吃','热食','点心','店里现做','手作点心','江南小食'),
    'arcade':('茶点','冰饮','咖啡','午后茶点','现磨咖啡','招牌冷饮'),
    'clinic':('门诊','诊室','药房','门诊服务','诊室','候诊区'),
    'garage':('汽修','保养','补胎','车辆维修','轮胎','保养'),
}
DRINKS=('果茶','老冰棍','薄荷水','乌龙茶','橙汁','牛奶')
SHELF=('谷物','坚果','海盐','小饼','米面','冲饮','花生','辣酱','咖啡','菜籽油','豆干','茶包')
GENERAL=('文具','纸巾','笔记本','电池','胶带','棉线','肥皂','毛巾','雨具','灯泡','水杯','抹布')
MEALS=('汤面','小馄饨','生煎','蒸饺','小笼','豆浆')
CAFE=('柠茶','椰奶','咖啡','乌龙','蛋糕','烤饼')

class ShopTrim(Trim):
    def __init__(self,kind,variant,press):
        super().__init__(kind,variant,press)
        self.width,self.back,self.front,self.ceil,self.up,self.door=FRONT[kind]
        self.paint,self.edge,self.cabinet=COLOURS[kind]
        self.words=SIDES[kind]
        self.illuminated_sign()
        self.shop_glass()
        self.receipts()
        self.service_side()
        if kind in ('mart','shop'):self.grocery()
        if kind in ('noodle','arcade'):self.restaurant()
        if kind=='garage':self.workshop()
        if kind=='clinic':self.clinic()
        self.set_frame()

    def illuminated_sign(self):
        # Two braced enamel blades. Their visible faces are readable from both
        # directions of travel and sit clear of the canopy's outer seam.
        w=self.width
        arcade=self.kind=='arcade'
        service=self.kind in ('mart','garage','clinic')
        height=3.942 if service else 3.237
        length=1.409 if service else 1.218
        if arcade:height=3.051;length=1.087
        x=w*.5+.121
        y=height
        reach=.534 if self.kind in ("garage","clinic") else .0
        z=self.front+.776+reach
        if arcade:x=w*.5-.466
        midx=w*.5-.144
        for s in [-1,1]:
            yy=y+s*(length*.5-.147)
            self.box((x,yy,self.front+.182+.5*reach),(.089,.069,.637+reach),CHAR,'steel')
            self.box(((x+midx)*.5,yy,self.front-.061),(abs(x-midx)+.11,.151,.127),SLATE,'steel')
            self.rod((midx,yy-.042,self.front+.051),(x,yy,self.front+.363+reach),.019,ALU)
        self.softbox((x,y,z),(.154,length,.791),.042,'4c4a3e','steel')
        for s in [-1,1]:
            with self.frame((x,y,z),s*pi*.5):
                self.blister(.0,.0,.083,.739,length-.052,.123,self.paint)
                self.rail((.0,.0,.098),.731,length-.067,.031,.033,self.edge)
                self.plane(.0,.0,.119,.548,.014,BRASS)
                for i in range(2):
                    h=(.5-i)*length*.421
                    self.text(.0,h,.11,.583,length*.294,self.words[i],self.paint,'led')
        if arcade:return
        # Spun aluminium downlights on curved arms above each end of the fascia.
        sx,sy,sz=self.spec.sign
        edge_y=sy+.733*self.spec.letter_h
        for s in [-1.,1.]:
            xx=s*w*.32
            self.blister(xx,edge_y+.071,sz-.39,.189,.149,.123,SLATE)
            self.curved([(xx,edge_y+.079,sz-.402),(xx,edge_y+.273,sz-.312),
                         (xx,edge_y+.332,sz+.152),(xx,edge_y+.299,sz+.317),
                         (xx,edge_y+.182,sz+.479)],.023,SLATE)
            self.pipe((xx,edge_y+.043,sz+.377),(xx,edge_y+.188,sz+.49),.146,'steel',SLATE,11,.081)
            self.pipe((xx,edge_y+.037,sz+.371),(xx,edge_y+.043,sz+.377),.119,'lamp','ffe4ad',12,.116)
        if self.kind not in ('clinic','garage'):
            self.curved([(x-.106,y+.641,z-.373),(x-.292,edge_y+.088,sz+.036),
                         (x-.614,edge_y+.017,sz-.027),(x-.791,edge_y+.049,sz-.211)],.012,CHAR,'shade',4)

    def shop_glass(self):
        z=self.front
        a=self.door
        w=self.width
        service=self.kind in ('garage','clinic')
        if self.kind!='garage':
            for s in [-1.,1.]:
                # Bonded notice over the existing folded door. A thin spacer
                # casts a shadow behind a laminated, two-colour print.
                x=s*(a+.575)
                self.blister(x,1.609,z+.201,.269,.397,.014,'ede3cd','paper')
                if s<0:self.ticket(x,1.724,z+.204,.237,.077,'入内慢行',CRIMSON)
                else:self.plane(x,1.718,z+.203,.237,.073,CRIMSON,'paper')
                self.text(x,1.609,z+.207,.238,.053,'当心玻璃','ede3cd','carbon_ink')
                self.text(x,1.525,z+.207,.217,.043,'小心台阶','ede3cd','carbon_ink')
                self.plane(x,1.473,z+.211,.197,.006,self.paint,'paper')
                for dy in (.171,-.164):
                    self.box((x+s*.392,1.393+dy,z+.182),(.041,.077,.105),ALU,'steel')
                    self.disc(x+s*.392,1.393+dy,z+.241,.027,SILVER,'steel',7)
                xx=(a+w*.5)*.5*s
                self.ticket(xx,1.164,z+.127,.689,.093,'当心玻璃',self.paint)
                # Deposit tape and shallow rubber gaskets.
                for yy in (.553,self.ceil-.829):
                    self.plane(xx,yy,z+.118,w*.5-a-.193,.013,CHAR,'shade')
        if service:
            for s in [-1.,1.]:
                x=s*(w*.5-1.284)
                word=self.words[1 if s<0 else 2]
                self.blister(x,1.876,z+.224,1.573,.528,.084,PORCELAIN,'steel')
                self.ticket(x,1.879,z+.231,1.487,.443,word,self.paint)
            return
        # Original header is a live Label3D. Leave its top line completely
        # uncovered and replace the abstract lines below it with a food print.
        x=w*.35
        self.plane(x,1.557,z+.159,.889,.658,'e6d09f','paper')
        motif={'mart':'fruit','shop':'product','noodle':'steamed','arcade':'coffee'}[self.kind]
        self.surface(x-.193,1.614,z+.163,.432,.448,'e6d09f',motif)
        self.text(x+.209,1.708,z+.164,.373,.093,self.words[4],'e6d09f','carbon_ink')
        self.plane(x+.214,1.617,z+.168,.279,.009,CRIMSON,'paper')
        self.text(x+.216,1.529,z+.164,.336,.078,self.words[5],'e6d09f','carbon_ink')
        self.ticket(x,1.308,z+.166,.743,.107,self.words[3],self.paint)
        # Small left window hours panel with enamel pins and hanging cord.
        x=-(a+1.691)
        self.wire((x-.335,1.997,z+.157),(x+.335,1.997,z+.157),.047,.008,CHAR,9)
        self.rod((x,2.247,z+.133),(x-.333,1.991,z+.151),.008,SLATE)
        self.rod((x,2.247,z+.133),(x+.333,1.991,z+.151),.008,SLATE)
        self.disc(x,2.247,z+.144,.031,ALU)
        self.softbox((x,1.829,z+.159),(.834,.417,.043),.017,'684630','wood')
        self.ticket(x,1.829,z+.184,.766,.371,'营业中',self.paint,'led')
        for s in [-1,1]:
            self.disc(x+s*.339,1.993,z+.191,.017,BRASS,'steel',7)
        # A glass side cap and soft stoppers finish the open, parked leaves.
        for s in [-1,1]:
            self.blister(s*(a+.198),2.751,z+.184,.223,.088,.104,CHAR)
            self.disc(s*(a+.199),2.749,z+.188,.019,SILVER,'steel',7)

    def receipts(self):
        x,h,z=self.spec.counter
        wording={'clinic':'服务登记','mart':'今日鲜到','garage':'维修登记',
                 'noodle':'堂食取餐','arcade':'茶点自取','shop':'邻里小店'}[self.kind]
        self.ticket(x+.457,h+.328,z-.054,.451,.217,wording,'294451','led')
        self.blister(x-.424,h+.193,z+.061,.142,.177,.013,PORCELAIN,'paper')
        self.text(x-.424,h+.238,z+.065,.119,.031,'清单',PORCELAIN,'carbon_ink')
        self.surface(x-.426,h+.157,z+.067,.102,.044,MIST,'barcode')
        for i in range(3):self.plane(x-.429,h+.175+i*.015,z+.068,.093,.003,CHAR,'paper')
        self.blister(x-.687,h+.172,z+.372,.172,.307,.014,BONE,'paper')
        self.ticket(x-.687,h+.266,z+.376,.158,.081,'服务台',self.paint)
        self.text(x-.687,h+.173,z+.379,.139,.039,'请排队',BONE,'carbon_ink')
        self.surface(x-.687,h+.096,z+.382,.127,.042,PORCELAIN,'barcode')
        self.blister(x-.012,.553,z+.472,1.027,.274,.051,self.paint)
        self.text(x-.012,.553,z+.479,.934,.183,wording,self.paint)
        self.rod((x-.527,h+.146,z-.112),(x-.528,h+.042,z-.261),.014,CABLE)
        self.curved([(x-.531,h+.049,z-.279),(x-.679,h+.026,z-.323),
                     (x-.92,h+.019,z-.347),(x-.934,h-.039,z-.498)],.009,CABLE,'shade',5)

    def service_side(self):
        # Match the brackets and exposed hose runs in the service elevation.
        span=self.front-self.back
        cz=.5*(self.front+self.back)
        depth=.5*(self.w-self.width)
        for side in [-1.,1.]:
            with self.frame((side*self.width*.5,.0,cz),side*pi*.5):
                if depth>.302:
                    tx=span*.29*side
                    d=min(depth-.424,.073)
                    self.ac_face(tx,3.896,d)
                meter=min(depth-.037,.224)
                self.ticket(span*-.143,1.206,meter+.027,.351,.113,'注意用电',CRIMSON)
                if self.kind in ('garage','mart'):
                    for s in [-1,1]:
                        xx=.481*s
                        self.plane(xx,1.398,.164,.741,.818,BONE,'paper')
                        self.ticket(xx,1.653,.168,.655,.163,'到货通知' if s<0 else '便民服务',self.paint)
                        self.text(xx,1.427,.169,.616,.098,'装卸区域' if s<0 else '请走正门',BONE,'carbon_ink')
                        self.text(xx,1.277,.169,.593,.076,'请勿停车' if s<0 else '保持通畅',BONE,'carbon_ink')
                        self.plane(xx,1.139,.171,.411,.016,CRIMSON,'paper')
        with self.frame((.0,.0,self.back),pi):
            self.ticket(self.width*.184,1.713,.234,1.194,.261,'员工通道',self.paint)


    def grocery(self):
        large=self.kind=='mart'
        labels=SHELF if large else GENERAL
        shelf_words=('粮油','米面','日用品','饮料','休闲食品')if large else ('家居','工具','清洁','杂货')
        for j,word in enumerate(shelf_words):
            x=(j-(2 if large else 1.5))*2.422
            z=self.back+.599
            self.ticket(x,2.251,z+.428,1.791,.151,word,self.paint)
            for k in range(4):
                y=.289+.447*k
                for a in [-1,0,1]:self.ticket(x+a*.712,y,z+.392,.307,.062,labels[(3*k+1+a)%12],BONE,'carbon_ink')
        w=3.038 if large else 2.294
        for s in ((-1,1)if large else (-1,)):
            x=s*(2.318 if large else 1.956)
            with self.frame((x,0.,-2.063),-s*pi*.5):
                count=int(w/.186)
                for j in range(4):
                    y=.368+.324*j
                    for k in range(count):
                        xx=((k+.5)/count-.5)*w
                        if k%3==0:self.ticket(xx,y,.563,.176,.057,labels[(j*5+k)%12],BONE,'carbon_ink')
                        # A folded package seam, coloured collar, small brand-free label.
                        col=[CRIMSON,TURQUOISE,BLUE_SLIP,CLAY,ALGAE][(k//3+j)%5]
                        self.ticket(xx,y+.118,.441,.139,.076,labels[(j*5+k-k%3)%12],col)
                        self.surface(xx,y+.061,.443,.116,.029,BONE,'barcode')
                self.box((.0,1.829,.019),(w-.051,.271,.12),self.paint,'steel')
                for t in [-1,1]:
                    self.rod((t*w*.353,1.373,.019),(t*w*.353,1.821,.019),.019,SLATE)
                self.text(.0,1.829,.087,w*.812,.183,'粮油  米面  调味'if s<0 and large else '居家常备',self.paint)
        # Stock and drink cases face into the shop. The shelf masks share
        # the same black print used on delivery notes and shelf stickers.
        with self.frame((-self.width*.5+.654,.061,-2.42),pi*.5):
            self.ticket(.0,2.121,.452,3.702,.268,'冷 藏 饮 品',self.paint)
            for j in (-1,0,1):
                for k in range(3):
                    y=.618+k*.489
                    for i in range(6):
                        x=j*1.274-.467+.187*i
                        tone=[COOL,CRIMSON,'995d3a','46806f','496da3','c5b477'][(i+j+k)%6]
                        self.surface(x,y+.163,.461,.132,.207,tone,'product')
                        self.text(x,y+.171,.469,.119,.049,DRINKS[(k+j+i)%6],tone,'white_ink')
                        self.plane(x,y+.298,.466,.074,.037,PORCELAIN,'steel')
        for j in range(3 if large else 2):
            x=-2.713-1.489*j
            title=(('香梨','蜜桔','苹果')if large else ('日用','文具'))[j]
            self.ticket(x,.799,2.204,.427,.173,title,CRIMSON)
            if not large:continue
            for i in range(8):
                px=x+(i%4-1.5)*.282+.061*cos(i*1.97)
                pz=1.527+(i//4)*.352+.081*sin(i*2.731)
                p=(px,1.132+.037*cos(i*3.616),pz)
                c=tint(['aeb23c','df8829','b74729'][j],.947+.121*sin(i*3.719))
                turning(self,p,[(.0,.067),(.059,.112),(.129,.114),(.189,.079),(.192,.027)],'porcelain',c,7)
                self.rod(add(p,(.0,.183,.0)),add(p,(.014,.229,.019)),.008,CLAY,'wood',4)
                self.face([add(p,v)for v in [(0.,.204,.0),(.048,.239,.031),(.118,.243,.046),
                                            (.057,.212,-.033)]],UP,'leaf',ALGAE)
        # A basket label and a steel cross brace sit within the trolley.
        x=self.width*.381;z=self.front-1.284
        self.ticket(x,.679,z+.444,.377,.111,'店内使用',self.paint)
        self.rod((x-.279,.937,z+.419),(x+.279,.937,z+.419),.024,CRIMSON,'steel',9)

    def restaurant(self):
        tropical=self.kind=='arcade'
        menu=CAFE if tropical else MEALS
        z=self.back
        for j,word in enumerate(menu):
            x=-4.55+.586*j
            main='772a20' if j%3 else 'cfad72'
            ink='white_ink' if j%3 else 'carbon_ink'
            self.plane(x,2.357,z+.282,.493,.852,main,'paper')
            self.rail((x,2.357,z+.289),.461,.796,.014,.012,'dcb370')
            rows=list(word)
            for i,t in enumerate(rows):self.text(x,2.379+((len(rows)-1)*.5-i)*.232,z+.291,.244,.191,t,main,ink)
            self.disc(x,2.717,z+.303,.016,BRASS,'steel',7)
            self.disc(x,2.01,z+.301,.036,CRIMSON,'paper',9)
        with self.frame((-self.width*.5+.224,0.,.0),pi*.5):
            for j in range(4):
                x=-2.08+j*1.251
                word=menu[j]
                self.plane(x,1.891,.191,.877,1.311,BONE,'paper')
                code=('coffee','fruit','coffee','fruit')[j] if tropical else ('noodles','noodles','steamed','steamed')[j]
                self.surface(x,2.116,.194,.733,.731,BONE,code)
                self.ticket(x,1.541,.198,.766,.207,word,'8d3727')
                self.text(x,1.334,.199,.696,.078,'手调饮品'if tropical else '现点现做',BONE,'carbon_ink')
                for s in [-1,1]:self.disc(x+s*.381,2.477,.203,.021,BRASS,'steel',7)
        for j in range(3):
            x=-2.213+j*1.728
            word=('入座','点单','取餐')[j]
            self.ticket(x,2.773,2.681,1.181,.273,word,'813f2e')
            self.rail((x,2.773,2.693),1.152,.229,.013,.016,'dbaf7b')
        for j in range(3):
            x=3.482+(j-1)*.182
            with self.frame((x,.0,z+.419),pi*.153 if j==0 else 0.):
                self.ticket(.0,1.22,.073,.109,.092,('辣','醋','油')[j],['97352b','514c34','a86b31'][j])
        for j in range(5):
            x=-2.964+.416*j
            for k in range(3):
                y=1.107+k*.052
                self.pipe((x,y+.098,z+1.079),(x,y+.106,z+1.079),.146,'porcelain',BLUE_SLIP,13,cap=False)
        self.pans()
        if not tropical:
            for s in [-1.,1.]:
                x=s*1.963
                self.silk_lamp((x,2.227,self.front+1.143),'鲜'if s<0 else '香')
        for i,(x,q)in enumerate([(-3.354,1.548),(-3.331,-1.16)]):
            self.tabletop(x,q,tropical,i)

    def pans(self):
        z=self.back+.858
        for x,n in [(.292,3),(2.196,2)]:
            for j in range(n):
                start=1.092+j*.154
                for h in [.021,.129]:
                    self.pipe((x,start+h,z),(x,start+h+.009,z),.273,'wood','915d39',17,cap=False)
            y=1.093+n*.154
            self.pipe((x,y,z),(x,y+.036,z),.263,'wood',MAPLE,18,.237)
            for j in range(11):
                xx=x+(j-5)*.04
                w=2.*sqrt(.226**2-(xx-x)**2)
                self.patio(xx,y+.041,z,.029,w,'d7a15e' if j%2 else 'c99053','wood')
            self.curved([(x+.087*cos(j*pi/7),y+.034+.056*sin(j*pi/7),z)for j in range(8)],.012,CLAY,'wood',5)
        for i in range(4):
            x=.292+i*.952
            self.rod((x,1.742,self.back+.233),(x,2.001,self.back+.233),.023,CARBON,'steel',7)
            self.disc(x,1.736,self.back+.233,.124,'84877d','steel',16)
            self.disc(x,1.736,self.back+.242,.102,'374349','steel',16)
            self.disc(x,1.736,self.back+.247,.076,'4d5350','steel',12)

    def silk_lamp(self,p,letter):
        # A curved wrap follows the existing turned core and its end rings.
        # It softens bloom across the centre and carries one curved character.
        x,y,z=p
        profile=[(-.292,.129),(-.249,.189),(-.204,.222),(-.124,.249),(-.028,.259),
                 (.039,.258),(.142,.245),(.231,.203),(.267,.164),(.297,.124)]
        for j in range(len(profile)-1):
            a,r=profile[j];b,s=profile[j+1]
            for i,k in pair(27):
                def point(t,h,r):return (x+r*sin(t*TAU),y+h,z+r*cos(t*TAU))
                def norm(t):return unit((sin(t*TAU),(r-s)/(b-a),cos(t*TAU)))
                q=[point(i,a,r),point(k,a,r),point(k,b,s),point(i,b,s)]
                self.face(q,[norm(i),norm(k),norm(k),norm(i)],'silk','de4723',
                          uv=[(i,a),(k,a),(k,b),(i,b)])
        # Front medallion with gold rim. Avoid overly small ring geometry.
        self.disc(x,y,z+.262,.132,'b52d1d','paper',26)
        self.disc(x,y,z+.266,.119,'eab15e','paper',24)
        self.disc(x,y,z+.269,.107,'a9301e','paper',23)
        self.text(x,y,z+.274,.164,.139,letter,'a9301e','led')
        for s in [-1.,1.]:
            self.pipe((x,y+s*.289,z),(x,y+s*.314,z),.137,'steel',BRASS,22)

    def tabletop(self,x,z,tropical,index):
        tea=(x-.47,.913,z+.249)
        turning(self,tea,[(0.,.033),(.012,.043),(.032,.057),(.109,.066),
                          (.119,.071),(.119,.064),(.043,.051)],'porcelain',PORCELAIN,13)
        self.pipe(add(tea,(0.,.087,.0)),add(tea,(0.,.096,.0)),.06,'porcelain','a76427',13)
        self.pipe(add(tea,(.0,.101,0.)),add(tea,(.0,.107,0.)),.067,'porcelain',BLUE_SLIP,13,cap=False)
        self.blister(x+.429,1.039,z-.299,.148,.233,.102,'9f3f29','wood')
        self.ticket(x+.429,1.076,z-.294,.138,.098,('01','02')[index],'913422')
        self.blister(x+.471,.927,z-.313,.262,.029,.212,MAPLE,'wood')
        self.ticket(x+.218,1.011,z-.251,.087,.076,'糖'if tropical else '辣',CRIMSON)
        if tropical:
            self.pipe((x-.182,1.029,z),(x-.182,1.089,z),.094,'porcelain','e9d0a1',13,.079)
        else:
            for i in range(4):
                # Ivory noodle strands break the specular line on the broth.
                pts=[]
                for j in range(10):
                    a=j*.731+i*.641
                    pts.append((x-.181+.069*sin(a)+.026*sin(i*2.11),1.025+.0025*cos(4*a),z+.049*cos(a)))
                self.curved(pts,.005,'e2c281','porcelain',4)
            self.pipe((x-.222,1.025,z-.052),(x-.222,1.041,z-.052),.052,'porcelain',BONE,12,.049)
            self.pipe((x-.22,1.041,z-.047),(x-.22,1.05,z-.047),.029,'porcelain','e7a02e',10,.024)


    def workshop(self):
        # Stencilled size chart, lift controls and a pressure gauge on the
        # compressor. All raised surfaces are inside existing equipment.
        for x in [-6.046,-2.267]:
            self.ticket(x,1.552,-.698,.306,.107,'举升机',BLUE_SLIP)
            self.ticket(x,.817,-.59,.308,.163,'注意安全',CRIMSON)
            self.rail((x,1.281,-.578),.277,.309,.017,.021,ALU)
        self.ticket(-4.157,3.54,-.781,2.933,.151,'一 号 维 修 工 位',self.paint)
        for j,word in enumerate(('套筒','工具','扳手','量具','钳具','耗材')):
            x=-4.312+j*1.569
            self.ticket(x,2.811,self.back+.27,1.316,.181,word,BLUE_SLIP)
            for t in [-1,1]:
                self.disc(x+t*.58,2.807,self.back+.292,.018,ALU,'steel',6)
        x=5.898;y=1.124;z=-4.859
        self.pipe((x,y,z-.061),(x,y,z+.016),.171,'steel',CHAR,19)
        self.disc(x,y,z+.021,.144,BONE,'paper',21)
        for j in range(13):
            a=-2.174+j*.359
            self.beam((x+.104*sin(a),y+.104*cos(a),z+.029),
                      (x+.129*sin(a),y+.129*cos(a),z+.029),.007,.009,'steel',CHAR)
        self.beam((x,y,z+.041),(x-.069,y+.096,z+.041),.011,.01,'steel',RED)
        self.disc(x,y,z+.054,.019,SLATE)
        self.rod((x,.869,z-.059),(x,1.052,z-.053),.041,ALU)
        self.ticket(6.121,.612,-4.813,.812,.253,'气罐',CRIMSON)
        with self.frame((-7.321,.0,.0),pi*.5):
            for i,word in enumerate(('润滑油','清洁剂')):
                self.ticket(.556+.321*i,1.393,.631,.201,.146,word,BLUE_SLIP if i else RED)
        for x,y,z,n in [(5.643,.287,3.217,6),(6.336,.199,-3.773,5)]:
            for j in range(n):
                r=.428 if n==6 else .477
                cy=y+j*(.243 if n==6 else .246)
                for i,k in pair(17):
                    a=i*TAU;b=k*TAU
                    p=[(x+r*sin(t),cy+v,z+r*cos(t))for t,v in [(a,-.069),(b,-.069),(b,.068),(a,.068)]]
                    self.face(p,[(sin(t),.0,cos(t))for t in (a,b,b,a)],'tread','4a4b49',uv=[(i,0.),(k,0.),(k,1.),(i,1.)])
                if j in (0,2):self.ticket(x,cy,z+r+.01,.221,.107,'轮胎',SLATE)

    def clinic(self):
        z=self.back
        for j,word in enumerate(('门诊','登记','服务台','咨询','取药')):
            x=(j-2)*2.211
            self.ticket(x,2.241,z+1.173,1.993,.173,word,self.paint)
        for s in [-1.,1.]:
            with self.frame((s*6.528,.0,(self.front+self.back)*.5),-s*pi*.5):
                for j in (-1,0,1):
                    x=j*4.106
                    self.ticket(x,2.716,.147,1.414,.362,('一号诊室','二号诊室','三号诊室')[j+1]if s<0 else
                                ('候诊室','值班室','服务处')[j+1],self.paint)
                    self.rod((x+.554,.843,.235),(x+.554,1.17,.235),.021,ALU)
            for j in range(2):
                xx=s*4.016
                zz=1.351+j*2.306
                for t in range(4):
                    x=xx+(t-1.5)*.69
                    self.ticket(x,1.041,zz+.461,.314,.083,'候诊',self.paint)
        for k in (-3,-2,2,3):self.ac_face(k*2.824,9.264,self.front+.081,True)
        self.ticket(.0,2.538,z+.434,3.991,.411,'门 诊 药 房',self.paint)
        self.blister(-3.577,.896,-3.561,1.178,.162,.028,ALU)
        self.ticket(-3.577,.896,-3.556,1.166,.153,'请勿放置物品',self.paint)
