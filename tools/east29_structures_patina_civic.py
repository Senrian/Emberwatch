"""Estate gatehouse, business lobby and public-building fixtures."""
from east29_structures_patina_base import *

class CivicTrim(Trim):
    def __init__(self,kind,variant,press):
        super().__init__(kind,variant,press)
        getattr(self,kind)()

    def notice(self,x,y,z,w,title,body):
        self.blister(x,y,z,w,.921,.107,'2d574e')
        self.rail((x,y,z+.021),w-.029,.903,.027,.044,ALU)
        self.ticket(x,y+.293,z+.037,w-.103,.217,title,'2d574e')
        self.plane(x,y-.109,z+.037,w-.144,.518,BONE,'paper')
        for i,line in enumerate(body):
            self.text(x,y+.041-.151*i,z+.041,w-.221,.116,line,BONE,'carbon_ink')
        for side in [-1,1]:
            self.disc(x+side*(w*.5-.096),y+.111,z+.049,.019,BRASS,'steel',7)

    def guard(self,x,y,z,width,school):
        self.blister(x,y+2.699,z+.177,width-.227,.398,.144,'29514d')
        self.text(x,y+2.699,z+.191,width-.491,.209,'门 卫 室'if school else '物 业 值 班 室','29514d','led')
        self.ticket(x+.16,y+1.211,z+.113,.643,.367,'访客登记','425156')
        self.ticket(x-.644,y+1.936,z+.11,.624,.316,'来访请登记'if school else '外来车辆','8b3821')
        self.blister(x+.171,y+.979,z+.163,1.247,.079,.311,ALU)
        self.box((x+.343,y+1.027,z+.127),(.193,.039,.13),CLAY,'paper')
        self.plane(x+.093,y+.581,z+.054,width-.34,.017,BRASS)
        for s in [-1.,1.]:
            self.blister(x+s*(width*.5-.139),y+1.553,z+.13,.054,2.759,.087,SLATE)
            self.rod((x+s*(width*.5-.192),y+.17,z+.136),
                     (x+s*(width*.5-.192),y+2.442,z+.136),.01,ALU,'steel',5)
        self.leaves((x-.352,y+1.023,z+.123),.286,.07)

    def reader_panel(self,x,z):
        self.ticket(x,1.048,z+.281,.294,.104,'请刷卡','285350','led')
        self.surface(x,.719,z+.161,.142,.197,'657374','guard')
        self.ticket(x,.397,z+.167,.235,.106,'通行',SLATE)

    def estate_gate(self):
        self.guard(-4.571,.043,1.6795,2.546,False)
        self.reader_panel(-2.696,1.296)
        self.reader_panel(5.411,1.249)
        self.rail((.0,5.206,2.802),13.063,.956,.041,.049,BRASS)
        self.box((.0,4.498,2.481),(12.297,.081,.1),BRASS,'steel')
        for i,word in enumerate(('车行','人行')):
            x=.03 if i==0 else 5.337
            self.blister(x,4.196,2.461,1.817,.423,.187,'2c403f')
            self.text(x,4.2,2.47,1.676,.261,word,'2c403f','led')
            for s in [-1,1]:
                self.rod((x+s*.722,4.362,2.341),(x+s*.722,4.681,2.341),.021,BRASS)
        self.ticket(-2.588,.759,-.091,.374,.241,'道闸',CRIMSON)
        for x in [3.034,5.241,7.439]:
            self.surface(x,.671,1.003,.241,.356,SLATE,'guard')
        for x in [-7.827,-6.734,3.284,7.815]:
            self.pipe((x,.504,2.463),(x,.527,2.463),.091,'steel',CHAR,12)
            self.pipe((x,.753,2.463),(x,.798,2.463),.093,'steel',SILVER,12,.059)

    def garage_ramp(self):
        self.reader_panel(-3.714,4.759)
        self.ticket(.0,2.273,-1.137,2.821,.416,'车库暂未开放',CRIMSON)
        self.ticket(.0,1.012,-1.117,3.291,.317,'坡道请勿停放车辆',BLUE_SLIP)
        self.rail((.0,2.273,-1.104),2.886,.473,.029,.043,ALU)
        for s in [-1.,1.]:
            x=s*4.625
            self.ticket(x,2.173,5.643,.433,.346,'慢',CRIMSON)
            self.surface(x,1.876,5.632,.363,.181,CHAR,'guard')
            self.rod((x+s*.276,1.217,5.776),(x+s*.276,3.797,5.776),.034,ALU)
            self.rod((x+s*.276,1.217,5.776),(x+s*.276,1.009,5.613),.034,ALU)
            self.blister(x,.497,6.187,.614,.498,.154,'302f2b')
            for i in range(3):
                self.slot((x+(i-1)*.183,.483,6.213),(.061,.439,.033),YELLOW,'steel',.264)
        self.ticket(.0,2.666,4.582,1.182,.263,'限高',BLUE_SLIP)

    def school(self):
        self.guard(5.407,.037,15.7435,3.176,True)
        self.reader_panel(2.899,15.529)
        for s in [-1,1]:
            self.blister(s*3.594,2.741,15.928,.498,1.771,.108,'815033')
            for j,t in enumerate('文明校园'if s<0 else '出入平安'):
                self.text(s*3.594,3.331-j*.387,15.939,.283,.279,t,'815033')
            for j in range(4):self.ac_face(s*(5.195+4.428*j),4.669,-2.47,j%2==0)
        self.notice(9.352,1.482,15.714,2.817,'校 园 公 告',['校园内请勿骑车','进出校门请慢行','家长请在校外等候'])
        self.notice(13.034,1.482,15.714,2.817,'体 育 园 地',['爱护运动设施','请带走随身物品','共同维护环境'])
        self.ticket(.0,3.686,1.527,4.051,.384,'教 学 楼','694b37')
        self.ticket(-20.931,4.02,10.376,3.741,.341,'阅 览 室','704333')
        for j in range(3):
            x=-12.344+j*3.33
            for i in range(7):
                self.blister(x+(i-3)*.314,.841,8.103,.292,.463,.076,
                             tint(MAPLE,.936+.103*sin(i*1.484)),'wood')
                for h in [.659,.994]:self.disc(x+(i-3)*.314,h,8.114,.017,SLATE,'steel',6)

    def office(self):
        with self.frame((0.,.0,10.571)):
            for s in [-1,1]:
                self.blister(s*.702,1.326,.407,.932,.111,.067,'344848','steel')
                self.text(s*.702,1.326,.414,.818,.079,'当心玻璃','344848')
                for h in [1.299,2.211]:
                    self.rod((s*.194,h,.318),(s*.194,h,.43),.028,BRASS)
                self.blister(s*2.011,2.134,.469,.22,.461,.046,CHAR)
                self.disc(s*2.011,2.24,.476,.059,'18303a','steel',11)
                self.disc(s*2.011,2.24,.483,.029,'8bd1d7','lamp',9)
                self.ticket(s*2.011,2.093,.486,.184,.079,'门禁','305759','led')
                self.rod((s*1.047,3.544,.287),(s*1.047,3.171,.287),.019,SLATE)
            self.blister(.0,3.72,.341,2.281,.318,.149,'394c4d')
            self.text(.0,3.717,.353,2.064,.197,'大 堂 入 口','394c4d','led')
            self.patio(.0,.079,1.199,3.388,1.167,'5f574c','tread')
            self.notice(-4.083,1.814,.243,1.731,'访 客 须 知',['来访请先登记','保持大堂整洁','请勿在此吸烟'])
            self.notice(4.118,1.814,.244,1.731,'楼 层 索 引',['一层  服务中心','二层  会议中心','三层  办公区'])
            for s in [-1.,1.]:
                x=s*5.26
                self.box((x,4.236,1.313),(.471,.064,.249),'617473','steel')
                self.disc(x,4.201,1.447,.046,SLATE,'steel',9)
                self.rod((x,4.214,1.296),(x,4.446,1.296),.02,SLATE)
