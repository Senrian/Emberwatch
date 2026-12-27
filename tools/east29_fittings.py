"""Small municipal assets. Build once with python tools/east29_fittings.py GODOT.
Static assets are indexed surfaces, with separate ranges for bolts and decals."""
from pathlib import Path
import sys,tempfile,struct,subprocess
from east29_structures import *
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'east29'
FINISH.update(stop=20,wait=21,go=22)
SCALE.update(stop=1.,wait=1.,go=1.)
TEAL='246667'
CHARCOAL='303e47'
TELE='b3b9b9'

class Part(Structure):
    def __init__(self,model):
        super().__init__('shop')
        self.kind=model
        getattr(self,model)()
    def link(self,a,b,r,c=ALU,n=8):
        self.rod(a,b,r,c,'steel',n)
    def screw(self,x,y,z):
        self.rod((x,y,z),(x,y+.036,z),.029,ALU,'steel',6,True)
    def bulb(self,x,y,z,r,tint='ffefc3'):
        self.box((x,y,z),(r,.052,r),tint,'bulb')
    def lamp(self,major=True):
        # The long arm projects over the carriageway, in local +Z.
        h=8.06 if major else 5.51
        reach=2.32 if major else 1.24
        self.pipe((0,.29,0),(0,h,0),.098,'steel','90a0a2',9,.051)
        self.lathe(O,[(0,.16),(.26,.146),(.38,.118),(.96,.111)],'steel',CHARCOAL,10)
        last=(0,h-.09,0)
        for j in range(1,6):
            t=j/5.
            tip=(0,h-.09+.67*sin(t*pi*.5),reach*t*t)
            self.link(last,tip,.051,TELE)
            last=tip
        self.box((0,h+.57,reach+.147),(.345,.141,.824),SLATE,'steel')
        self.box((0,h+.49,reach+.19),(.294,.044,.621),'fff2d8','lamp')
        self.lod=MID
        if major:
            self.link((0,h-.72,0),(0,h+.373,reach*.62),.029,SLATE)
            self.box((0,5.,.181),(.07,1.83,.449),TEAL,'steel')
            self.box((0,5.,.451),(.075,1.83,.059),GOLD,'steel')
            self.box((0,5.884,.26),(.11,.067,.56),SLATE,'steel')
        for j in range(5):
            self.box((0,h+.659,reach+.061+j*.086),(.32,.035,.027),SLATE,'steel')
        self.lod=NEAR
        self.lathe(O,[(0,.243),(.07,.243),(.112,.177),(.19,.171)],'steel','384954',12)
        for s in range(6):
            self.screw(.205*cos(s*pi/3),.071,.205*sin(s*pi/3))
        self.rail((0,.552,.115),.115,.42,.013,.021,INK)
        self.box((.027,.412,.131),(.021,.036,.016),SILVER,'steel')
        for y in (1.133,1.219):
            self.rod((0,y,0),(0,y+.048,0),.102,WHITE,'steel',10)
        for s in (-1,1):
            for j in range(5):
                self.bulb(.074*s,h+.473,reach-.021+j*.106,.084)
    def lantern(self):self.lamp(False)
    def signals(self):
        # Mast on the right, unit suspended over lanes 1 and 2. +Z faces
        # waiting traffic. Geometry and lamp-state material are independent.
        self.pipe((0,.0,0),(0,6.45,0),.137,'steel','949fa0',10,.089)
        self.link((0,6.21,0),(-6.2,6.21,0),.107,'acb6b6')
        self.link((0,5.39,0),(-2.54,6.21,0),.06,'9ca6a4')
        self.box((-4.66,5.969,.078),(2.036,.824,.082),INK,'steel')
        self.rail((-4.66,5.969,.127),1.978,.772,.022,.015,'c7c9bd')
        for i,(led,paint) in enumerate(zip(('stop','wait','go'),('fb3019','ffb824','13f278'))):
            x=-5.19+i*.53
            self.rod((x,5.97,.118),(x,5.97,.227),.239,'1a2024','steel',14,True)
            self.rod((x,5.97,.233),(x,5.97,.241),.187,paint,led,20,True)
        self.lod=MID
        self.box((0,.407,0),(.397,.814,.398),'475663','steel')
        self.box((-.35,2.35,.0),(.47,.855,.231),'262c31','steel')
        for i in range(2):
            x=-.351
            y=2.529-i*.361
            self.rod((x,y,.113),(x,y,.128),.123,'ee371f' if i==0 else '13da6a','stop' if i==0 else 'go',12,True)
        for i in range(3):
            x=-5.19+i*.53
            for n in range(6):
                t=pi*n/6.
                u=t+pi/6
                a=(x+.238*cos(t),5.97+.238*sin(t),.207)
                b=(x+.238*cos(u),5.97+.238*sin(u),.207)
                self.face([a,b,add(b,(0,0,.247)),add(a,(0,0,.247))],(cos(t+.26),sin(t+.26),0),'steel',INK)
        self.link((-1.18,6.26,0),(-1.18,6.562,0),.041,INK)
        self.box((-1.18,6.652,0),(.253,.211,.499),'dad8ce','steel')
        self.box((-1.18,6.645,.252),(.217,.151,.018),INK,'steel')
        self.disc(-1.18,6.645,.268,.058,SLATE,'steel',10)
        self.lod=NEAR
        for y in (4.018,4.151,4.31,5.312,5.51):
            self.rod((0,y,0),(0,y+.041,0),.129,SLATE,'steel',9)
        self.box((0,1.246,-.208),(.452,.78,.25),'68756e','steel')
        self.rail((0,1.28,-.345),.366,.546,.014,.025,SILVER)
    def bollard(self):
        self.lathe(O,[(0,.106),(.069,.104),(.091,.073),(.641,.072),(.718,.058),(.74,.025)],'steel','545c61',9)
        for y,c in [(.497,WHITE),(.577,ORANGE)]:self.rod((0,y,0),(0,y+.069,0),.074,c,'steel',10)
    def drain(self):
        self.box((0,.014,0),(.765,.018,.329),'222b31','steel')
        for s in (-1,1):self.box((.0,.026,s*.164),(.785,.019,.023),GREY,'steel')
        for j in range(14):self.box((-.36+j*.0554,.026,0),(.021,.013,.344),'555e5f','steel')
    def cover(self):
        self.lathe(O,[(.0,.388),(.013,.388),(.016,.363),(.017,.33)],'steel','333432',18)
        for i in range(-5,6):
            for j in range(-5,6):
                if 3<i*i+j*j<26:self.box((i*.063,.021,j*.063),(.045,.007,.029),'585958','steel')
        self.rod((0,.018,0),(0,.025,0),.097,'68665d','steel',14,True)
    def planter(self):
        self.box(O,(1.52,.167,1.52),'726c5d','stone')
        self.box((0,.094,0),(1.424,.051,1.419),'3c3227','stone')
        for s in (-1,1):
            self.box((s*.744,.114,0),(.129,.151,1.593),'ada99b','stone')
            self.box((0,.114,s*.744),(1.445,.152,.129),'ada99b','stone')
    def bin(self):
        self.box((0,.084,0),(1.173,.165,.54),CHARCOAL,'steel')
        self.box((0,1.139,0),(1.248,.116,.603),'314448','steel')
        for i in (-1,1):
            x=.284*i
            c='2979a0' if i>0 else '387047'
            self.box((x,.547,0),(.524,.836,.456),c,'steel')
            self.box((x,.916,.234),(.362,.128,.027),INK,'shade')
            self.box((x,.56,.232),(.142,.144,.016),'b7c9ba','paper')
            self.box((i*.542,.86,0),(.047,.473,.412),SLATE,'steel')
        self.lod=NEAR
        for i in (-1,1):
            x=.284*i
            self.rail((x,.542,.24),.412,.621,.016,.014,'283f47')
            self.rail((x,.916,.254),.397,.146,.014,.015,ALU)
            for j in range(3):self.slot((x,.376-.037*j,.248),(.175-.035*j,.014,.023),SILVER)
        for j in range(5):self.box((0,1.196,j*.089-.178),(.219,.018,.026),INK,'steel')
    def bike(self):
        # A step-through rental bicycle. X is forward, feet are in metres.
        blue='32abbf'
        for x in (-.543,.543):
            self.arch((x,.323,0),.304,.039,.036,'steel',INK,19,0,2*pi)
            self.rod((x,.323,-.066),(x,.323,.066),.043,ALU,'steel',8,True)
        for a,b,r,c in [
             ((-.543,.322,0),(-.155,.718,0),.017,SLATE),
             ((-.543,.322,0),(-.086,.289,0),.021,blue),
             ((-.086,.282,0),(-.186,.754,0),.021,blue),
             ((-.086,.282,0),(.368,.632,0),.032,blue),
             ((-.129,.437,0),(.379,.689,0),.025,blue),
             ((.543,.324,0),(.313,1.,0),.023,SLATE),
             ((.337,.853,0),(.326,.746,0),.039,blue),
             ((-.166,.676,0),(-.211,.885,0),.017,SLATE),
             ((.306,.992,-.292),(.306,.992,.292),.014,SLATE)]:self.link(a,b,r,c,6)
        self.box((-.205,.861,0),(.226,.061,.171),INK,'steel')
        self.box((.544,.727,0),(.252,.056,.306),CHARCOAL,'steel')
        self.rail((.69,.823,0),.032,.196,.009,.32,INK)
        self.lod=MID
        for x in (-.543,.543):
            self.arch((x,.323,0),.282,.017,.023,'steel',SILVER,18,0,2*pi)
            self.arch((x,.323,0),.347,.022,.071,'steel',blue,12,pi*.126,pi*.93)
            for j in range(11):
                a=j*2*pi/11
                self.link((x,.323,.022*(-1)**j),(x+.282*cos(a),.323+.282*sin(a),0),.0026,TELE,4)
        self.disc(-.086,.286,.048,.105,SLATE,'steel',12)
        self.wire((.318,.931,.172),(.431,.599,.013),.104,.006,INK)
        for s in (-1,1):
            self.link((.305,.992,.18*s),(.306,.992,.287*s),.026,INK)
            self.link((-.104,.281,.073*s),(-.089,.294+.149*s,.087*s),.016,SLATE)
            self.box((-.088,.291+.149*s,.131*s),(.094,.017,.095),CHARCOAL,'steel')
            for j in range(4):
                y=.784+.037*j
                self.link((.426,y,.151*s),(.671,y,.151*s),.006,INK,4)
                self.link((.667,y,0),(.667,y,.161*s),.007,SLATE,4)
            self.link((.416,.722,.152*s),(.408,.915,.164*s),.007,SLATE,5)
    def hydration(self):
        # Cold cabinet with compressor vents, a delivery flap and a QR plate.
        self.box((0,.968,0),(1.19,1.884,.781),'266c8d','steel')
        self.box((-.135,1.247,.417),(.814,1.166,.048),'252f34','steel')
        self.box((-.135,1.244,.444),(.754,1.101,.015),'97adab','steel')
        self.box((-.123,.406,.412),(.753,.249,.072),INK,'steel')
        self.box((.419,1.11,.406),(.226,.836,.047),SLATE,'steel')
        self.box((0,1.878,.417),(1.139,.117,.053),'d6edda','bulb')
        self.lod=MID
        labels=['db6d2b','f5bf52','de5435','86c35d','519ebf','ce503a','4696c7','af8569']
        for row in range(4):
            y=1.568-row*.261
            for i in range(8):
                x=-.451+i*.09
                c=labels[(i//2+row*3)%len(labels)]
                self.lathe((x,y,.465),[(0,.036),(.108,.036),(.139,.021),(.16,.02)],'steel',c,7)
                self.rod((x,y+.148,.465),(x,y+.174,.465),.022,WHITE,'steel',8)
                self.rod((x,y+.032,.465),(x,y+.071,.465),.037,CREAM,'paper',7)
                self.box((x,y-.026,.49),(.041,.019,.031),'a7d5b4','lamp')
            self.box((-.134,y-.018,.47),(.768,.046,.064),'435969','steel')
            self.box((-.134,y+.193,.463),(.742,.017,.023),'e6ffd0','bulb')
        self.rail((-.144,1.247,.503),.83,1.173,.051,.073,SLATE)
        self.box((-.123,.442,.448),(.68,.134,.023),'406481','steel')
        self.box((.418,1.31,.442),(.165,.279,.019),'21678f','bulb')
        self.box((.418,1.036,.442),(.127,.154,.02),INK,'steel')
        for n in range(6):self.box((.419,.2+.044*n,.39),(.234,.016,.021),INK,'steel')
        for i in range(4):self.box((.354+.044*i,.86,.442),(.029,.03,.016),CREAM,'paper')
        self.lod=NEAR
        for r in range(9):
            for j in range(9):
                if (r*j+3*r+j)%5>1:self.box((.37+.012*j,.981+.012*r,.454),(.012,.012,.01),SILVER,'paper')
    def charging(self):
        self.softbox((0,.617,0),(.498,1.216,.337),.07,WHITE)
        self.box((0,.94,.169),(.37,.421,.046),CHARCOAL,'steel')
        self.box((0,.938,.196),(.227,.163,.021),'4b9b9b','bulb')
        self.box((0,.44,.172),(.482,.223,.039),'21a992','steel')
        self.box((0,.146,0),(.565,.293,.391),SLATE,'steel')
        for s in (-1,1):
            self.link((.248*s,.727,0),(.347*s,.85,0),.036,INK)
            self.wire((.327*s,.828,0),(.205*s,.981,.118),.594,.018,INK,12,.03)
    def fireplug(self):
        self.lathe(O,[(0,.181),(.073,.184),(.094,.123),(.55,.123),(.61,.144),(.68,.136),(.745,.087),(.759,.021)],'steel','b73d2c',12)
        self.rod((-.213,.416,0),(.213,.416,0),.079,'ae3126','steel',10)
        self.rod((0,.468,0),(0,.469,.174),.091,SLATE,'steel',11,True)
        self.rod((0,.546,0),(0,.608,0),.147,'d0bf75','steel',12)
        for side in [-1,1]:self.rod((.174*side,.416,0),(.221*side,.416,0),.088,'554744','steel',10,True)
    def guard(self):
        for s in [-1,1]:
            self.rod((.441*s,0,0),(.441*s,.541,0),.036,SLATE,'steel',7)
            for i in range(3):
                a=(.441*s,.165+i*.118,0)
                self.rod(a,add(a,(0,.068,0)),.039,'edbf28','steel',7)
        self.link((-.443,.54,0),(.443,.54,0),.036,'e6ad2e',8)
    def cabinet(self):
        self.box((0,.147,0),(1.607,.294,.85),'9e9d92','stone')
        self.box((0,.976,0),(1.446,1.372,.684),'7a907e','steel')
        self.box((0,1.708,0),(1.57,.096,.763),'41574c','steel')
        for i in (-1,1):
            self.rail((.347*i,.958,.342),.694,1.311,.023,.018,'526855')
            self.box((.085*i,1.031,.37),(.036,.205,.047),INK,'steel')
            for j in range(5):self.box((.329*i,.457+j*.067,.359),(.46,.023,.039),SLATE,'steel')
        self.box((-.383,1.251,.357),(.207,.158,.023),GOLD,'paper')
        self.slot((-.383,1.258,.38),(.033,.111,.025),INK,'steel',.501)
    def flowerbed(self):
        self.box((0,.184,0),(2.33,.365,.654),'938e81','stone')
        self.box((0,.387,0),(2.42,.103,.745),'c4ba97','stone')
        self.box((0,.446,0),(2.264,.033,.601),BROWN,'stone')
        for i in range(7):
            x=-.964+i*.322
            self.plant((x,.262,(i%2-.5)*.116),.66+.083*sin(i*4.),.147,'4b7249','765640','e7c965' if i%2 else 'd56056')

def bake(godot):
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="ember-fixtures-") as stage:
        raw=Path(stage)/"fixtures.bin"
        with raw.open('wb') as fp:
            fp.write(struct.pack('<I',0))
            records=[]
            for name in ('lamp','lantern','signals','bollard','drain','cover','planter','bin','bike',
                         'hydration','charging','fireplug','guard','cabinet','flowerbed'):
                records+=Part(name).chunks(fp)
            fp.seek(0)
            fp.write(struct.pack('<I',len(records)))
        subprocess.run([godot,'--headless','--log-file',str(Path(stage)/'bake.log'),'--path',str(ROOT/'tools'),
                        '--script',str(ROOT/'tools'/'houses29_bake.gd'),'--',str(raw),str(OUT)],check=True)
        print(len(records),'native meshes',sum(r[1] for r in records),'triangles')
if __name__=="__main__":bake(sys.argv[1])
