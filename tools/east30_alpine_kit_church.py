"""Hill-town chapel, bell chamber and hand-laid leaded glass."""
from east30_alpine_kit_lodge import *

VERDIGRIS='457465'
PEARL='e7deca'
BRICKSTONE='bf7651'
BELL='ad7540'
GLASS_DARK='263549'
WARM_STONE='cfc1a5'

class Chapel(Trade):
    def cross_top(self,p,h,col=BRASS):
        self.box(add(p,(0.,h*.5,0.)),(.087,h,.101),col,'steel')
        self.box(add(p,(0.,h*.702,0.)),(.616*h,.099,.099),col,'steel')
        for s in [-1.,1.]:
            self.box(add(p,(s*.306*h,h*.701,.0)),(.067,.177,.133),col,'steel')

    def clock(self,p,r):
        x,y,z=p
        self.lod=MID
        self.disc(x,y,z,r*1.111,SHADOW,'wood',24)
        self.disc(x,y,z+.029,r*1.02,BRASS,'steel',24)
        self.disc(x,y,z+.041,r*.967,PEARL,'paper',28)
        self.disc(x,y,z+.056,r*.804,'ebe3cb','paper',27)
        for j in range(12):
            a=TAU*j/12
            start=r*(.666 if j%3==0 else .731)
            p1=(x+start*sin(a),y+start*cos(a),z+.066)
            p2=(x+r*.876*sin(a),y+r*.876*cos(a),z+.066)
            self.beam(p1,p2,.044*r,.043,'steel',SHADOW,FWD)
        self.lod=NEAR
        for j in range(60):
            a=TAU*j/60
            self.rod((x+r*.886*sin(a),y+r*.886*cos(a),z+.074),
                     (x+r*.93*sin(a),y+r*.93*cos(a),z+.074),.009,IRON,'steel',4)
        for angle,reach,width,offset in [(-.512,.526,.069,.091),(1.117,.81,.04,.143)]:
            a=(x-.146*r*sin(angle),y-.146*r*cos(angle),z+offset)
            b=(x+reach*r*sin(angle),y+reach*r*cos(angle),z+offset)
            self.beam(a,b,width,.039,'steel',IRON,FWD)
            self.disc(b[0],b[1],b[2]+.01,width*.879,IRON,'steel',8)
        self.disc(x,y,z+.186,r*.087,BRONZE,'steel',13)

    def bell(self,p,s):
        profile=[(.0,.467),(.044,.471),(.072,.454),(.083,.441),(.127,.389),
                 (.229,.326),(.449,.281),(.536,.272),(.584,.263),(.642,.233),
                 (.691,.148),(.719,.076),(.807,.061)]
        turning(self,p,[(h*s,r*s)for h,r in profile],'steel',BELL,18,foot=False)
        self.pipe(add(p,(0.,.003*s,.0)),add(p,(0.,.021*s,.0)),.41*s,'shade',SHADOW,16)
        self.rod(add(p,(.0,.121*s,0.)),add(p,(.0,-.16*s,0.)),.039*s,IRON,'steel',7)
        turning(self,p,[(-.186*s,.018*s),(-.139*s,.092*s),(-.071*s,.087*s),(-.016*s,.041*s)],'steel',IRON,9)
        for y,r in [(.079,.451),(.157,.382),(.589,.272)]:
            self.cornice(add(p,(.0,y*s,.0)),r*s,.023*s,.017*s,BRASS,'steel',14)

    def oculus(self,x,y,z,r,depth=.26):
        # Full rose window and octagonal tracery. The leaded panes are
        # visible on both sides and remain luminous in the evening.
        centre=(x,y,z)
        n=32
        def at(t,rad,offset=.0):
            return (x+cos(t)*rad,y+sin(t)*rad,z+offset)
        for sign,dz in [(1,.067),(-1,-depth-.067)]:
            self.lod=MID
            disk=[at(TAU*j/n,r,dz)for j in range(n)]
            self.face(disk,(.0,.0,sign),'paper',GLASS_DARK)
            pane=[add(q,(0.,.0,.021*sign))for q in disk]
            self.finish(pane,(.0,.0,sign),[(.5+(a-x)/(2*r),.5+(b-y)/(2*r))for a,b,_ in pane],GLAZING,MILK)
            self.disc(x,y,z+dz+.071,.111*r,BRASS,'steel',13)
            for j in range(n):
                a=j*TAU/n;b=(j+1)*TAU/n
                self.beam(at(a,r+.07,dz),at(b,r+.07,dz),.221,.234,'stone',LIMESTONE,FWD)
                if j%2==0:
                    self.beam(at(a,r*.132,dz+.106*sign),at(a,r*.984,dz+.106*sign),.043,.067,'steel',IRON,FWD)
                self.lod=NEAR
                for radius in [.146,.636,.872]:
                    self.beam(at(a,r*radius,dz+.092*sign),at(b,r*radius,dz+.092*sign),.04,.06,'steel',BRONZE,FWD)
                self.lod=MID
            for j in range(8):
                a=j*TAU/8
                p=at(a,r*.476,dz+.106*sign)
                self.lod=NEAR
                path=[add(p,(r*.153*cos(i*TAU/11),r*.153*sin(i*TAU/11),0))for i in range(12)]
                self.tube(path,.027,BRONZE,'steel',5)

    def lancet(self,x,low,h,r,z=.0,depth=.31):
        top=low+h-r
        self.lod=MID
        for a,sign in [(z+.039,1),(z-depth-.039,-1)]:
            q=[(x-r,low,a),(x+r,low,a)]+[(x+r*cos(j*pi/16),top+r*sin(j*pi/16),a)for j in range(17)]
            self.face(q,(.0,.0,sign),'paper',GLASS_DARK)
            pane=[add(v,(0.,0.,.022*sign))for v in q]
            self.finish(pane,(.0,.0,sign),[(.5+(vx-x)/(2*r),(vy-low)/h)for vx,vy,_ in pane],GLAZING,MILK)
            for s in [-1,1]:
                self.box((x+s*(r+.046),low+(top-low)*.5,a),(.153,top-low+.076,.184),LIMESTONE,'stone')
            self.box((x,low-.094,a),(2*r+.391,.193,.259),WARM_STONE,'stone')
            self.lod=NEAR
            self.archway(x,top,a+.104,r,.223,.184,WARM_STONE,15)
            self.box((x,low+h*.5,a+.076*sign),(.09,h,.083),QUOIN,'stone')
            for j in range(3):
                y=low+(j+1)*(top-low)/3
                self.box((x,y,a+.071*sign),(2*r,.047,.054),IRON,'steel')
            self.lod=MID

    def candle(self,p,s=1.):
        self.pipe(p,add(p,(0,.037*s,0)),.107*s,'steel',BRASS,9,.13*s)
        self.pipe(add(p,(0,.033*s,0)),add(p,(0,.267*s,0)),.061*s,'woven',IVORY,9)
        self.pipe(add(p,(0,.271*s,0)),add(p,(.014,.359*s,0)),.029*s,'bulb','ffc769',7,.003)

class Church(Chapel):
    def __init__(self,variant=0):super().__init__('church',variant)

    def model(self):
        self.nave()
        self.porch()
        self.campanile()
        self.choir()
        self.interior()
        self.pipe_organ()
        self.bell_pull()

    def nave(self):
        k=self.variant
        w=10.85;d=19.767;z=.94
        c=[WARM_STONE,PEARL][k]
        mode=[STONEWORK,LIME][k]
        self.footing(12.728,21.494,z)
        self.lod=MID
        self.patio(0.,.078,z,11.436,20.811,'c7b692','marble')
        for j in range(25):
            zz=-8.56+.784*j
            self.patio(.0,.082,zz,9.977,.022,'837463','stone')
        # The square wall is walked independently from roof and vault.
        for side in [-1,1]:
            with self.frame((side*w*.5,0.,z),side*pi*.5):
                windows=[x for x in [-7.721,-3.872,.0,3.872,7.721]if not (x< -2 and side>0)]
                self.section(-d*.5+.257,d*.5-.257,9.13,[(x,1.736,2.394,7.491)for x in windows],c,mode,.336,PEARL)
                for x in windows:
                    self.lancet(x,2.394,5.116,.867,depth=.336)
                    self.lod=MID
                    # Fill the two shoulders above the arch.
                    for sign in [-1,1]:
                        for j in range(6):
                            a=j*pi/12;b=(j+1)*pi/12
                            x0=x+sign*.87*cos(a);x1=x+sign*.87*cos(b)
                            self.face([(x0,6.643+.874*sin(a),.0),(x1,6.643+.874*sin(b),0.),
                                       (x1,7.517,.0),(x0,7.517,.0)],FWD,'stone',c)
                self.lod=MID
                for j in range(6):
                    x=(j-2.5)*3.872
                    self.box((x,4.373,-.423),(.541,8.612,.397),LIMESTONE,'stone')
                    self.box((x,.388,-.443),(.729,.638,.557),QUOIN,'stone')
                    self.box((x,7.414,-.447),(.832,.517,.641),WARM_STONE,'stone')
                    if x< -2. and side>0:continue
                    self.box((x,3.773,.073),(.529,7.613,.487),QUOIN,'stone')
                    self.solid((x,2.03,.374),(.711,4.033,1.293))
                    for h,hh,ww,dd in [(1.397,2.729,.721,1.351),(3.918,2.442,.657,1.147),(6.329,2.553,.593,.913)]:
                        self.box((x,h,dd*.441),(ww,hh,dd),LIMESTONE,'stone')
                        self.finish_panel((x,h,dd*.941+.017),ww,hh,STONEWORK,WARM_STONE)
                        self.box((x,h+hh*.5,.517*dd),(ww+.137,.193,dd+.146),QUOIN,'stone')
                    self.beam((x,7.672,1.141),(x,8.183,.019),.196,.826,'stone',QUOIN,RIGHT)
                self.blister(0.,.611,.154,d,1.073,.226,QUOIN,'stone')
                self.finish_panel((.0,.613,.166),d,1.061,STONEWORK,LIMESTONE)
                self.box((0.,8.846,.239),(d,.311,.661),LIMESTONE,'stone')
                self.finish_panel((.0,8.468,.018),d,.416,FOLK,'97613f',(27.,1.))
        with self.frame((.0,.0,z+d*.5)):
            self.section(-w*.5,w*.5,9.181,[(-.0,2.788,.0,3.532)],c,mode,.341,PEARL)
            self.oculus(.0,7.419,.0,1.461,.341)
            self.gable(9.052,w,4.124,WARM_STONE,STONEWORK)
            for s in [-1,1]:
                x=s*4.011
                self.lancet(x,2.728,3.747,.569,depth=.341)
                self.lod=MID
                self.box((x,7.664,.174),(1.047,.113,.348),QUOIN,'stone')
                self.box((x,7.104,.161),(.127,1.947,.309),QUOIN,'stone')
            self.lod=MID
            self.blister(0.,9.107,.292,w+.831,.347,.396,WARM_STONE,'stone')
            self.blister(0.,10.671,.211,.227,2.719,.239,QUOIN,'stone')
            self.blister(0.,11.139,.211,1.764,.221,.239,QUOIN,'stone')
        with self.frame((.0,0.,z-d*.5),pi):
            self.section(-w*.5,w*.5,9.174,[(0.,6.874,.0,7.146)],c,mode,.351,PEARL)
            self.gable(9.083,w,4.138,LIMESTONE,STONEWORK)
        with self.frame((0.,.0,z)):
            self.roof(12.679,21.277,8.613,4.782,'9c4d2b' if not k else BLUE_SLATE,not k,False)
        self.lod=MID
        # Sawn ribs and tie beams under a steep open timber roof.
        for j in range(6):
            zz=z-9.623+3.841*j
            self.box((0.,7.733,zz),(10.396,.266,.269),POST,'wood')
            self.box((.0,10.214,zz),(.237,4.967,.187),CHESTNUT,'wood')
            for side in [-1,1]:
                self.beam((side*5.036,8.569,zz),(.0,12.938,zz),.311,.254,'wood',CHESTNUT,FWD)
                self.beam((side*3.176,7.737,zz),(.0,10.699,zz),.181,.151,'wood',POST,FWD)
                self.beam((side*4.891,6.731,zz),(side*3.784,7.661,zz),.224,.223,'wood',POST,FWD)

    def porch(self):
        self.lod=FAR
        self.box((.0,.004,12.048),(6.441,.134,3.423),QUOIN,'stone')
        self.solid((.0,-.03,12.051),(6.438,.194,3.392))
        with self.frame((.0,.0,10.831)):
            self.gate(2.77,2.716,POST)
            self.lod=MID
            self.surface(.0,3.044,.066,2.78,1.018,'425863','glass')
            self.archway(.0,2.152,.367,1.371,.244,.451,LIMESTONE,21)
            self.archway(.0,2.146,.413,1.621,.243,.347,QUOIN,23)
            for s in [-1.,1.]:
                self.sconce(s*2.373,2.511)
                x=s*2.186
                self.lod=MID
                self.pipe((x,.184,.989),(x,4.329,.989),.266,'stone',LIMESTONE,13,.193)
                self.solid((x,2.223,.989),(.527,4.28,.527))
                for h,w in [(.213,.779),(.406,.613),(3.971,.534),(4.193,.742)]:
                    self.softbox((x,h,.989),(w,.217,w),.043,QUOIN,'stone')
                self.rod((s*1.616,.171,.136),(s*1.616,2.26,.136),.164,QUOIN,'stone',10)
            self.box((0.,4.332,.611),(5.072,.574,1.141),WARM_STONE,'stone')
            self.gable(4.711,5.144,1.057,IVORY,LIME)
            with self.frame((0.,0.,.721)):self.roof(5.892,2.487,4.686,1.076,BLUE_SLATE,False,False)
        self.title_board(self.spec.sign,self.spec.sign_w,.427,POST)
        for s in [-1.,1.]:
            self.lod=MID
            self.pipe((s*3.16,.073,12.418),(s*3.16,.553,12.418),.338,'stone',QUOIN,12,.427)
            self.lod=NEAR
            self.plant((s*3.16,.296,12.418),.877,.346,FERN,QUOIN,'c66559')


    def campanile(self):
        k=self.variant
        x=6.692;z=7.872
        self.lod=FAR
        self.box((x,7.266,z),(3.583,14.553,3.58),PEARL,'plaster',True)
        self.box((x,18.966,z),(3.961,.392,3.961),LIMESTONE,'stone')
        for side in [-1.,1.]:
            for d in [-1.,1.]:
                self.box((x+side*1.533,16.627,z+d*1.533),(.581,4.513,.581),LIMESTONE,'stone')
        for h,span,depth,c in [(1.041,3.912,2.034,QUOIN),(2.164,4.018,.267,LIMESTONE),
                               (9.313,3.843,.216,QUOIN),(9.616,3.891,.119,IVORY),
                               (13.466,3.884,.181,LIMESTONE),(13.729,4.027,.334,QUOIN),
                               (14.483,3.979,.331,LIMESTONE),(18.717,3.814,.269,WARM_STONE)]:
            self.box((x,h,z),(span,depth,span),c,'stone')
        for i in range(4):
            with self.frame((x,.0,z),i*pi*.5):
                self.finish_panel((.0,8.114,1.807),3.571,12.372,STONEWORK if not k else LIME,WARM_STONE)
                self.lod=MID
                for s in [-1.,1.]:
                    self.box((s*1.596,7.979,1.821),(.297,11.491,.164),QUOIN,'stone')
                    self.box((s*1.536,15.873,1.834),(.333,2.66,.214),WARM_STONE,'stone')
                    self.box((s*1.53,17.071,1.873),(.616,.241,.261),QUOIN,'stone')
                self.clock((.0,11.547,1.838),1.281)
                self.archway(.0,17.161,1.934,1.238,.334,.679,QUOIN,17)
                self.box((.0,18.619,1.571),(3.161,.431,.567),WARM_STONE,'stone')
                for j in range(11):
                    xx=(j-5)*.227
                    lower=17.139+sqrt(max(.0,1.239**2-xx**2))
                    self.box((xx,(18.621+lower)*.5,1.559),(.231,18.621-lower,.511),LIMESTONE,'stone')
                for h in [4.571,7.329]:
                    self.blister(.0,h,1.847,.481,1.418,.107,IRON,'shade')
                    self.trim((.0,h,1.869),.639,1.564,.092,.164,LIMESTONE,'stone')
                    self.lod=NEAR
                    for j in range(7):self.blister(0.,h-.53+j*.176,1.964,.463,.076,.184,POST,'wood')
                    self.lod=MID
                self.box((.0,14.077,1.811),(3.663,.217,.107),POST,'wood')
                self.finish_panel((.0,14.074,1.887),3.65,.316,FOLK,VINO,(9.,1.))
        self.lod=MID
        self.box((x,17.622,z),(3.477,.276,.386),POST,'wood')
        self.bell((x,15.833,z),2.137)
        self.rod((x,15.596,z),(x-.091,14.763,z+.137),.029,ACACIA,'wood',5)
        self.lod=FAR
        if k==0:
            with self.frame((x,.0,z)):self.hip(4.166,4.107,19.292,3.47,'9a452c',.19)
            self.lod=MID
            self.pipe((x,22.613,z),(x,22.953,z),.184,'steel',BRONZE,12,.097)
            self.cross_top((x,22.954,z),1.517)
        else:
            profile=[(19.016,1.909),(19.664,1.749),(20.129,1.349),(20.673,1.626),
                     (21.167,1.739),(21.612,1.563),(22.187,1.163),(22.831,.617),
                     (23.174,.468),(23.386,.487),(23.671,.761),(24.087,.726),
                     (24.517,.481),(25.431,.279),(27.067,.087)]
            for j in range(len(profile)-1):
                h,r=profile[j];high,r2=profile[j+1]
                for i in range(12):
                    a=TAU*i/12;b=TAU*(i+1)/12
                    q=[radial_point((x,h,z),r,a),radial_point((x,h,z),r,b),
                       radial_point((x,high,z),r2,b),radial_point((x,high,z),r2,a)]
                    n=unit(add(mul(radial((a+b)*.5),high-h),(.0,r-r2,.0)))
                    self.face(q,n,'steel',VERDIGRIS)
                    uv=[(i*.73,-h),((i+1)*.73,-h),((i+1)*.73,-high),(i*.73,-high)]
                    self.finish([add(v,mul(n,.016))for v in q],n,uv,COPPER,VERDIGRIS)
            self.lod=MID
            for i in range(12):
                a=TAU*i/12
                self.tube([radial_point((x,h,z),r+.027,a)for h,r in profile],.031,BRONZE,'steel',5)
            self.pipe((x,27.019,z),(x,27.253,z),.133,'steel',BRASS,12)
            self.cross_top((x,27.248,z),1.727)

    def choir(self):
        z=-8.913
        self.lod=FAR
        # Seven facets of the apse rise behind the altar.
        n=7
        for j in range(n):
            a=pi*.5+pi*j/n;b=pi*.5+pi*(j+1)/n
            u=radial_point((0.,Y,z),3.714,a)
            v=radial_point((0.,Y,z),3.714,b)
            length0=length(sub(u,v))
            centre=mid(u,v)
            self.face([(0.,Y,z),u,v],UP,'stone','b5a58b')
            with self.frame((centre[0],.0,centre[2]),(a+b)*.5):
                self.wall(-length0*.5,length0*.5,.03,7.761,PEARL,STONEWORK,.221,False,IVORY)
                if 1<=j<=5:self.lancet(.0,2.246,4.119,.528,depth=.226)
                self.lod=MID
                self.box((0.,.919,.073),(length0+.081,1.617,.184),QUOIN,'stone')
                self.box((.0,7.681,.091),(length0+.149,.227,.284),WARM_STONE,'stone')
            self.solid((centre[0],3.814,centre[2]),(abs(u[0]-v[0])+.167,7.623,abs(u[2]-v[2])+.174))
            self.lod=FAR
            q=[radial_point((.0,7.736,z),4.011,a),radial_point((.0,7.736,z),4.011,b),(.0,10.581,z)]
            normal=unit(add(mul(radial((a+b)*.5),.781),UP))
            self.face(q,normal,'roof','8c452b')
            self.face([sub(p,(0.,.121,0.))for p in q],mul(normal,-1),'wood',CHESTNUT)
            self.rod(q[0],q[2],.094,'7a5035','stone',8)
        self.box((0.,-.448,-10.38),(6.246,.986,3.433),QUOIN,'stone')
        self.solid((0.,-.418,-10.373),(6.243,.966,3.621))
        self.lod=MID
        self.box((.0,.283,-6.785),(3.172,.404,.974),QUOIN,'stone',True)
        self.box((.0,.653,-6.785),(2.864,.659,.784),WARM_STONE,'stone')
        self.box((.0,1.02,-6.785),(3.38,.174,1.166),LIMESTONE,'stone')
        self.solid((.0,.677,-6.785),(3.336,.851,1.086))
        self.blister(.0,.622,-6.354,2.536,.569,.11,VINO,'woven')
        self.finish_panel((.0,.624,-6.338),2.488,.53,FOLK,VINO,(5.,1.))
        self.box((0.,2.68,-9.539),(.273,5.171,.286),POST,'wood',True)
        self.box((0.,3.929,-9.537),(2.757,.253,.268),POST,'wood')
        self.lod=NEAR
        self.blister(.0,2.663,-9.391,.117,5.048,.063,BRONZE)
        self.blister(.0,3.923,-9.382,2.61,.12,.066,BRONZE)
        for s in [-1.,1.]:
            self.candle((s*1.287,1.119,-6.784),1.386)
            self.candle((s*1.04,1.119,-6.876),.997)
            self.softbox((s*.211,1.172,-6.811),(.407,.093,.607),.034,IVORY,'paper')
            for i in range(9):self.patio(s*.211,1.223,-6.983+i*.043,.311,.012,IRON,'paper')
            self.plant((s*2.366,.082,-6.896),1.127,.294,FERN,'9d7851','f2daa9')

    def interior(self):
        # Six banks of walnut pews. Leave a broad aisle and a complete
        # rear crossing for the route from the entry to the west chapel.
        self.rug((.0,.094,1.791),1.936,14.336,VINO)
        self.lod=MID
        for s in [-1.,1.]:
            x=s*2.761
            for j in range(6):
                z=-2.796+j*1.921
                self.softbox((x,.497,z),(2.804,.139,.602),.041,ACACIA,'wood')
                self.softbox((x,.783,z+.271),(2.814,.711,.123),.052,CHESTNUT,'wood')
                self.solid((x,.602,z+.017),(2.944,1.103,.741))
                for d in [-1.,1.]:
                    xx=x+d*1.357
                    self.softbox((xx,.638,z),(.164,1.086,.661),.044,POST,'wood')
                    self.pipe((xx,1.171,z),(xx,1.226,z),.128,'wood',SILL,8,.081)
                    self.lod=NEAR
                    self.disc(xx,.941,z+.337,.067,BRONZE,'steel',10)
                    self.lod=MID
                self.lod=NEAR
                self.blister(x,.861,z+.381,2.581,.127,.084,SILL,'wood')
                if (j+int(s))%3==0:
                    self.softbox((x-.531,.594,z-.063),(.367,.056,.413),.019,VINO,'paper')
                    self.patio(x-.531,.623,z-.066,.131,.089,BRASS,'paper')
                self.lod=MID
        for z in [-5.548,1.013,7.113]:self.pendant((.0,4.737,z),7.718,8)
        self.chalk(-3.861,9.258,1.361)
        self.lod=MID
        self.softbox((3.327,.971,8.763),(2.241,.157,.811),.051,POST,'wood')
        self.solid((3.327,.656,8.763),(2.217,.961,.844))
        for s in [-1.,1.]:
            self.box((3.327+s*.916,.497,8.763),(.166,.826,.648),ACACIA,'wood')
        self.lod=NEAR
        for j in range(7):
            self.candle((2.563+j*.243,1.059,8.728),.663+.321*sin(j*2.57))

    def pipe_organ(self):
        self.lod=MID
        x=-3.577;z=-6.457
        self.box((x,1.034,z),(1.683,1.937,1.198),POST,'wood',True)
        self.box((x,1.971,z),(1.847,.189,1.311),ACACIA,'wood')
        for i in range(11):
            xx=x+(i-5)*.14
            h=3.762+.83*cos(i*.652)
            self.pipe((xx,2.038,z),(xx,h,z),.062,'steel',BRASS,9)
            self.pipe((xx,2.153,z),(xx,2.384,z),.067,'steel',SLATE,9,.026)
            self.lod=NEAR
            self.disc(xx,2.497,z+.065,.034,SHADOW,'shade',6)
            self.lod=MID
        self.box((x,1.117,z+.684),(1.579,.131,.481),CHESTNUT,'wood')
        self.lod=NEAR
        for i in range(24):
            xx=x+(i-11.5)*.059
            self.box((xx,1.201,z+.701),(.054,.049,.293),IVORY,'paper')
            if i%7 not in [2,6]:self.box((xx+.029,1.237,z+.647),(.037,.062,.181),IRON,'wood')


    def bell_pull(self):
        # The bell rope runs over a high sheave to the visitor's hand.
        self.lod=MID
        x=2.111;z=9.754
        self.rod((x,1.642,z),(x,6.816,z),.024,ACACIA,'wood',6)
        self.pipe((x+.161,6.832,z-.103),(x+.161,6.832,z+.101),.186,'steel',IRON,11)
        self.wire((x+.107,7.017,z),(5.284,7.136,z),.126,.019,ACACIA,8)
        self.lod=NEAR
        self.tube([(x+.116*cos(i*TAU/16),1.469+.169*sin(i*TAU/16),z)for i in range(17)],.022,BRASS,'steel',6)
        self.pipe((x,1.638,z),(x,1.821,z),.053,'wood',SILL,9,.042)
        self.blister(2.33,1.794,10.406,.934,.383,.174,POST,'wood')
        self.blister(2.33,1.793,10.438,.869,.312,.086,IRON)
