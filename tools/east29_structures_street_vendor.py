"""Sidewalk snack stalls, vegetable stands and neighbourhood services."""
from east29_structures_street_base import *
from east29_structures_street_harvest import MERCHANDISE

class Vendor(Fixture):
    def locker(self):
        self.lod=FAR
        self.box((0,1.084,-.041),(2.716,2.047,.733),TRIM,'steel',True)
        self.box((0,.084,-.036),(2.654,.151,.718),SLATE,'steel')
        self.softbox((0,2.084,-.009),(2.762,.237,.877),.034,PAINT,'paintwork')
        self.box((0,2.242,-.017),(2.858,.067,.928),HUB,'steel')
        self.lod=MID
        self.blister(0,2.188,.439,2.61,.023,.093,'ffdfb7','lamp')
        for j in range(7):
            x=(j-3)*.383
            hi=.166
            for k in range(7):
                height=[.439,.343,.278,.191,.191,.182,.158][k]
                h=hi+height*.5
                hi+=height
                if j==3 and 2<=k<=5:continue
                self.blister(x,h,.389,.371,height-.011,.088,ENAMEL if k>=2 else PAINT,'enamel' if k>=2 else 'paintwork')
                self.lod=NEAR
                self.plane(x-.114,h,.392,.096,.042,'5c6764')
                self.plane(x-.111,h,.397,.069,.016,'d1dfcc','paper')
                self.plane(x+.129,h,.396,.022,.025,'83bf91' if k!=j else ORANGE,'lamp')
                self.lod=MID
        self.blister(0,1.361,.394,.381,.847,.121,SLATE)
        self.blister(0,1.53,.421,.327,.367,.086,'213132')
        self.plane(0,1.541,.424,.292,.279,'739da3','lamp')
        self.plane(0,1.599,.428,.231,.033,'d3ecd9','paper')
        for s in (-1,1):
            self.plane(s*.069,1.493,.428,.105,.085,'467887' if s<0 else 'dc9f45','lamp')
        self.blister(0,1.102,.449,.184,.115,.089,INK)
        self.blister(0,1.119,.453,.131,.032,.013,'518a8f','lamp')
        self.lod=NEAR
        for j in range(4):
            for k in range(3):self.blister((j-1.5)*.049,1.224+k*.035,.433,.036,.023,.042,ALU)
        self.disc(0,1.742,.426,.024,INK,'steel',9)
        self.disc(0,1.741,.43,.012,'7aa5ad','porcelain',8)
        for s in (-1,1):
            self.box((s*1.366,1.046,.011),(.029,1.841,.792),ALU,'steel')
            self.box((s*1.334,.141,.396),(.051,.164,.044),TRIM,'steel')

    def freezer(self):
        self.lod=FAR
        self.softbox((0,.491,0),(1.794,.824,.857),.051,PAINT,'paintwork')
        self.solid((0,.523,0),(1.781,.893,.826))
        self.box((0,.106,0),(1.709,.134,.796),TRIM,'steel')
        self.softbox((0,.911,0),(1.842,.112,.893),.032,ENAMEL,'enamel')
        self.box((0,.973,0),(1.683,.029,.791),SLATE,'steel')
        self.lod=MID
        for s in (-1,1):
            x=.408*s
            self.softbox((x,1.013,0),(.828,.071,.761),.029,SILVER)
            self.box((x,1.046,0),(.756,.026,.704),'84a9ad','porcelain')
            self.box((x+.301*s,1.067,0),(.051,.042,.316),CHAR,'steel')
            self.box((x+.301*s,1.099,0),(.034,.039,.273),HUB,'steel')
            for t in (-1,1):self.pipe((s*.747-.035,.071,.307*t),(s*.747+.035,.071,.307*t),.067,'steel',TYRE,9)
        self.blister(.0,.794,.439,1.683,.047,.035,CREAM)
        self.blister(.0,.221,.439,1.679,.067,.037,CREAM)
        self.lod=NEAR
        for s in (-1,1):
            self.set_frame((s*.926,0,0),s*pi*.5)
            self.blister(0,.343,.002,.658,.311,.051,'cdc9b7')
            for i in range(7):
                self.plane(0,.224+.038*i,.012,.539,.019,SLATE)
            self.blister(-.131,.678,.008,.191,.117,.041,TRIM)
            self.plane(-.137,.677,.011,.123,.047,'9cbb97','lamp')
        self.set_frame()
        # The display lid has a frosted edge and faint reflected strip lights.
        for x in (-.409,.409):
            for s in (-1,1):
                self.patio(x+s*.122,1.064,.051,.048,.517,'b3cfcc','porcelain',.257)
            self.patio(x,1.064,-.304,.619,.023,'bfcebf','porcelain')

    def booth(self):
        self.lod=FAR
        self.solid((0,1.216,0),(1.943,2.419,1.933))
        self.softbox((0,.091,0),(2.174,.179,2.177),.038,GREY,'steel')
        self.box((0,.584,0),(1.978,.988,1.987),ENAMEL,'enamel')
        for j in range(4):
            self.set_frame(O,j*pi*.5)
            self.surface(.0,1.687,.961,1.943,1.314,'425564','glass')
        self.set_frame()
        self.softbox((0,2.487,0),(2.383,.327,2.381),.049,PAINT,'paintwork')
        self.softbox((0,2.671,0),(2.448,.097,2.437),.031,HUB)
        for i in range(4):
            self.set_frame(O,i*pi*.5)
            self.lod=MID
            self.box((.957,1.198,.962),(.174,2.283,.169),ALU,'steel')
            self.box((0,1.056,1.024),(1.937,.088,.171),HUB,'steel')
            self.box((0,.541,.998),(1.961,.211,.036),PAINT,'paintwork')
            self.rail((0,1.683,.996),1.841,1.217,.064,.082,TRIM)
            self.box((0,1.712,1.003),(.061,1.141,.067),HUB,'steel')
            self.box((0,2.021,1.003),(1.832,.042,.068),HUB,'steel')
            self.blister(0,2.329,1.147,1.911,.089,.24,WARM,'lamp')
            self.lod=NEAR
            if i==1:
                self.blister(.0,1.24,1.082,1.119,2.167,.161,ALU)
                self.blister(.0,1.24,1.123,1.023,2.054,.149,ENAMEL,'enamel')
                self.surface(.0,1.714,1.131,.921,.764,'456376','glass')
                self.rod((-.39,1.027,1.147),(-.39,1.377,1.147),.017,ALU)
            else:
                self.blister(0,1.047,1.212,1.771,.056,.313,SLATE)
                self.blister(.44,1.13,1.092,.423,.146,.088,'32576b')
                self.plane(.44,1.147,1.095,.291,.028,WHITE,'paper')
                for k in range(4):
                    self.plane(-.396,.281+.033*k,1.017,.642,.012,TRIM)
                if i==0:
                    self.plane(-.569,1.456,1.002,.318,.464,'ecdcbc','paper',.017)
                    self.plane(-.571,1.61,1.012,.218,.036,'9b4332','paper')
                    for n in range(6):
                        self.plane(-.568,1.297+.047*n,1.012,.232-.037*(n%3),.011,'484940','paper')
        self.set_frame()
        self.lod=MID
        self.pipe((0,2.716,.0),(0,3.026,.0),.112,'steel',ALU,11)
        self.box((0,3.051,.0),(1.228,.107,.366),CHAR,'steel')
        for s in (-1,1):
            self.softbox((s*.361,3.149,.0),(.48,.147,.327),.051,'a64030' if s<0 else '3878af','porcelain')
        self.lod=NEAR
        self.pipe((-.847,2.692,-.839),(-.847,3.331,-.839),.015,'steel',TRIM,6)
        self.pipe((-.874,2.223,1.072),(-.874,2.357,1.072),.081,'steel',WHITE,11)
        self.pipe((-.874,2.178,1.072),(-.874,2.247,1.072),.069,'porcelain',CHAR,11)


    def market_sign(self,x):
        self.rod((x,.74,.857),(x,1.027,.86),.014,ALU)
        self.softbox((x,1.057,.865),(.347,.167,.042),.013,'27392d')
        self.plane(x,1.001,.893,.261,.006,'d3c28d','paper')

    def market_scale(self,x,z):
        self.softbox((x,.819,z),(.517,.154,.482),.036,'8b9493')
        self.pipe((x,.882,z),(x,.922,z),.147,'steel',HUB,11)
        self.softbox((x,.937,z),(.568,.058,.476),.023,'c5c8b9')
        self.pipe((x,.824,z-.244),(x,1.344,z-.244),.021,'steel',TRIM,7)
        self.softbox((x,1.376,z-.234),(.517,.182,.105),.029,CHAR)
        self.blister(x,1.383,z-.172,.432,.122,.026,'182721')
        self.lod=NEAR
        for j in range(4):
            xx=x+.094*(j-1.5)
            self.rail((xx,1.387,z-.166),.054,.081,.011,.009,'a4d489','lamp')
        self.plane(x+.039,1.35,z-.157,.011,.013,'c3eb86','lamp')
        self.lod=MID

    def produce(self):
        self.solid((0,.527,.181),(2.653,1.054,1.328))
        self.canopy(2.943,2.001,2.367)
        self.lod=FAR
        self.box((0,.691,.181),(2.677,.092,1.337),PINE,'wood')
        self.box((0,.371,.756),(2.661,.592,.113),PAINT,'canopy')
        self.lod=MID
        for j in range(4):
            x=.649*(j-1.5)
            self.blister(x,.617,.828,.59,.031,.022,'d8c49e','paper')
            self.blister(x,.163,.828,.59,.017,.022,'d8c49e','paper')
            self.box((x,.386,.819),(.006,.379,.009),OAK,'rattan')
        for x in (-1.302,1.302):
            self.box((x,.381,.825),(.032,.559,.022),ALU,'steel')
        self.lod=FAR
        for s in (-1,1):
            for d in (-1,1):
                self.box((s*1.239,.366,.181+d*.554),(.074,.712,.084),ALU,'steel')
        self.lod=MID
        baskets=['3c6430','923128','d68136','699342','983928','542c4b','9c3e31','b2a849']
        for row in range(2):
            for k in range(4):
                x=(k-1.5)*.648
                z=.516-row*.628
                item=row*4+k
                if item==7:
                    self.market_scale(x,z)
                    continue
                if self.variant:
                    MERCHANDISE[self.variant](self,x,z,item)
                    self.lod=MID
                    if row==0:self.market_sign(x)
                    continue
                c=baskets[item]
                self.crate((x,.742,z),.621,.592,.213,'688354' if k%2 else '996738')
                self.box((x,.885,z),(.519,.101,.492),tint(c,.661),'paper')
                self.lod=NEAR
                if item in (0,5):
                    # Cucumbers and aubergines. Curve the fruit off-axis,
                    # with a short calyx and a slightly tapered blunt tip.
                    for j in range(9):
                        i=j%5
                        phase=1.724*j+1.86*k
                        xx=x+(i-2.)*.094+.048*(j>=5)
                        length_=.351+.061*cos(phase)
                        zz=z+.041*sin(phase)
                        self.set_frame((xx,.929+.069*(j>=5),zz),.141*cos(phase))
                        path=[(-.014,.009,-.5),(.0,.025,-.311),(.014,.021,.004),(.019,.0,.347),(.029,.003,.5)]
                        points=[(a,b,h*length_) for a,b,h in path]
                        radii=[.023,.033,.038,.037,.016] if item==0 else [.021,.032,.047,.053,.012]
                        for n in range(4):
                            self.pipe(points[n],points[n+1],radii[n],'porcelain',tint(c,.773+.41*(.5+.5*sin(phase))),7,radii[n+1],cap=n==3)
                        self.pipe(points[0],(.004,.032,-.54*length_),.028,'leaf','607b39',5,.009)
                    self.set_frame()
                elif item==3:
                    # Overlapping bok choy stems under open spoon-shaped leaves.
                    for j in range(6):
                        px=x+(j%3-1)*.16+.02*cos(j)
                        pz=z+(j//3-.5)*.202
                        self.set_frame((px,.936,pz),.631*sin(2.8*j))
                        root=(0,.0,.099)
                        for leaf in range(7):
                            t=(leaf-3.)/3.
                            u=leaf%3
                            ax=(.043*t,.081+.023*u,.028)
                            self.pipe(root,ax,.016,'paper','dfe7a7',5,.022,cap=False)
                            tip=(.099*t,.174+.038*u-.047*abs(t),-.108+.052*t*t)
                            broad=(.039,.016*t,.01*t)
                            belly=mid(ax,tip)
                            crest=add(belly,(.0,.021,.012))
                            shade=tint(c,1.+.256*sin(j+leaf*2.334))
                            for d in (-1.,1.):
                                edge=add(belly,mul(broad,d))
                                self.face([ax,edge,tip,crest],unit((.0,.76,.72)),'leaf',shade)
                        self.set_frame()
                else:
                    # Two irregular tiers of tomatoes, tangerines and apples.
                    for j in range(13):
                        phase=j*1.739+row*.478+k*2.3
                        upper=j>=9
                        p=(j-9 if upper else j)
                        xx=x+((p%2-.5) if upper else (p%3-1.))*.159+.012*sin(phase*2.)
                        zz=z+((p//2-.5) if upper else (p//3-1.))*.152+.017*cos(phase)
                        yy=.922+.112*upper+.013*cos(phase*1.684)
                        r=.078+.008*sin(phase)
                        colour=tint(c,.931+.152*sin(phase))
                        h=r*(1.766 if item==1 else 1.914)
                        profile=[(.0,.51*r),(.274*h,r),(.671*h,.989*r),(.936*h,.621*r),(h,.181*r)]
                        turning(self,(xx,yy,zz),profile,'porcelain',colour,8,False)
                        crown=(xx,yy+h-.004,zz)
                        if item==1:
                            for n in range(5):
                                a=n*2*pi/5+phase
                                root=add(crown,(.009*cos(a+.992),.002,.009*sin(a+.992)))
                                self.face([crown,root,add(crown,(.045*cos(a),-.008,.045*sin(a)))],UP,'leaf','568344')
                        else:
                            stem=add(crown,(.018,.026,-.003))
                            self.rod(crown,stem,.006,PINE,'wood',4)
                            if (j+item)%3==0:
                                self.face([crown,add(stem,(.016,-.002,-.02)),
                                           add(stem,(.071,.017,-.019)),add(stem,(.031,.01,.018))],UP,'leaf','587a38')
                self.lod=MID
                if row==0:self.market_sign(x)
        self.lod=NEAR
        self.crate((-.852,.02,-.629),.712,.513,.318,'9e7051')
        self.crate((.821,.02,-.632),.658,.549,.337,'547958')
        self.wire((-1.347,2.341,-.784),(1.346,2.327,-.776),.174,.008,CHAR)
        for j in range(4):
            x=-.718+.463*j
            self.rod((x,2.163,-.775),(x,2.102,-.772),.008,SILVER)
            self.softbox((x,1.988,-.771),(.148,.213,.049),.023,'dbc5a6','woven')

    def grill(self):
        self.solid((.0,.557,.0),(2.066,1.074,.932))
        self.canopy(2.319,1.263,2.257)
        self.lod=FAR
        self.box((.0,.611,0.),(1.969,.717,.854),SLATE,'steel')
        self.softbox((.0,.987,.0),(2.084,.127,.951),.042,HUB)
        for x in (-.817,.817):
            for s in (-1,1):
                z=s*.293
                self.pipe((x-.043,.147,z),(x+.043,.147,z),.132,'steel',TYRE,11)
                self.pipe((x-.048,.147,z),(x+.048,.147,z),.077,'steel',HUB,10)
        self.box((.0,.613,.433),(1.901,.564,.041),PAINT,'paintwork')
        self.lod=MID
        for x in (-.663,.0,.663):
            self.rail((x,.617,.467),.614,.49,.019,.041,HUB)
            self.box((x,.748,.501),(.148,.027,.046),ALU,'steel')
        self.box((-.273,1.112,.0),(1.313,.179,.619),TRIM,'steel')
        self.box((-.273,1.193,.0),(1.218,.041,.524),'572728','shade')
        for s in (-1,1):
            self.box((-.273,1.259,.287*s),(1.329,.047,.044),HUB,'steel')
            self.rod((1.051,.786,.269*s),(1.139,.944,.269*s),.024,ALU)
            self.pipe((-.896,1.047,s*.318),(-.896,1.862,s*.318),.014,'steel',TRIM,6)
        self.rod((1.139,.944,-.276),(1.139,.944,.276),.024,RUBBER)
        for s in (-1,1):
            self.box((-.273,1.217,.286*s),(1.304,.052,.039),TRIM,'steel')
            self.box((-.273+s*.641,1.225,.0),(.029,.067,.563),CHAR,'steel')
            self.rod((-.887,1.719,.313*s),(-.609,1.88,.316*s),.011,HUB,'steel',6)
        for j in range(19):
            self.disc(-.858+.065*j,1.16,.311,.016,'171514','shade',8)
        # Canopy flue and firebrick-lined tray with live coals.
        self.softbox((-.384,1.92,.0),(1.308,.127,.734),.041,'77807f')
        self.blister(-.382,1.958,.37,1.261,.039,.089,HUB)
        self.pipe((-.39,1.92,.0),(-.39,2.281,.0),.119,'steel',GREY,11)
        self.lod=NEAR
        for j in range(27):
            x=-.823+.137*(j%9)+.007*sin(6.41*j)
            z=(j//9-1)*.161+.015*cos(j*1.419)
            hot=sin(j*3.96+.813)>.279
            self.set_frame((x,1.213+.004*sin(2.28*j),z),.356*sin(j*3.2+.703))
            tone=tint('ca521c' if hot else '352e28',.914+.316*cos(3.521*j))
            self.softbox(O,(.119,.063,.137),.027,tone,'lamp' if hot else 'shade')
            if hot:
                self.patio(0,.032,.0,.052,.022,'e98229','bulb',.432*sin(j))
            else:
                self.patio(0,.032,.0,.039,.018,'8c806c','paper',.613*sin(j))
            self.set_frame()
        for j in range(19):
            self.rod((-.86+j*.066,1.279,-.293),(-.86+j*.066,1.279,.293),.006,SILVER,'steel',4)
        # Meat and skewers are animated independently by the grill game.
        self.box((.694,1.071,.084),(.491,.046,.447),'bc8956','wood')
        for j in range(3):
            x=.516+j*.171
            colour=['9b3626','c99334','668566'][j]
            p=(x,1.043,-.242)
            turning(self,p,[(.0,.061),(.183,.064),(.204,.048),(.227,.034),(.254,.013)],'steel',colour,10)
            self.pipe(add(p,(0,.059,0)),add(p,(0,.137,0)),.065,'paper','d9ccab',12,cap=False)
            self.pipe(add(p,(0,.197,0)),add(p,(0,.22,0)),.049,'steel','d0bba1',12)
            self.pipe(add(p,(0,.225,0)),add(p,(0,.267,0)),.017,'steel','353336',10,.008)
            for s in (-1,1):
                self.plane(x,1.136+.017*s,-.173,.077,.009,colour,'paper')
        self.box((.678,1.106,.115),(.271,.019,.117),'a6afa8','steel')
        self.softbox((.871,1.115,.117),(.143,.044,.053),.019,BROWN,'wood')
        for x in (.843,.904):self.pipe((x,1.129,.116),(x,1.142,.116),.006,'steel',HUB,8)
        for j in range(3):
            x=.501+.166*j
            turning(self,(x,1.051,.364),[(0,.05),(.064,.067),(.076,.068),(.077,.063),(.053,.06)],'steel',HUB,10)
            self.pipe((x,1.11,.364),(x,1.116,.364),.058,'paper',['bb8037','9d3724','e0cfb4'][j],11)
            self.rod((x,1.116,.364),(x+.052,1.204,.408),.006,ALU,'steel',5)
