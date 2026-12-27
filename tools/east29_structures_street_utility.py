"""Working fleets of the river port, hillside forest and paddy fields."""
from east29_structures_street_vehicles import *

class Utility(Rolling):
    def log(self,p,extent,radius,tone,phase,rings):
        x,y,z=p
        a=(x,y,z-extent*.5);b=(x,y,z+extent*.5)
        n=11 if radius>.122 else 8
        old=self.lod
        self.lod=FAR
        self.pipe(a,b,radius,'wood',tone,n,radius*.944,False)
        self.lod=MID
        for start,sign in ((a,-1),(b,1)):
            r=radius*(.941 if sign>0 else 1.)
            direction=mul(FWD,sign)
            def row(r,t):
                return [add(add(start,mul(direction,t)),(r*cos(i*2*pi/n),r*sin(i*2*pi/n),0)) for i in range(n)]
            self.face(row(r,.001),direction,'wood','715136')
            self.face(row(r*.874,.003),direction,'wood',tint('c69e69',.883+.19*sin(phase)))
            if not rings:continue
            self.lod=NEAR
            # Irregular growth rings, knot holes and radial splitting.
            core=(.086*r*sin(phase),.039*r*cos(phase*2.33),.0)
            for i in range(2):
                radius_=r*(.351+.291*i)
                inside=row(radius_,.005)
                outside=row(radius_+.008,.005)
                for j in range(n):
                    q=[add(v,core) for v in [inside[j-1],inside[j],outside[j],outside[j-1]]]
                    self.face(q,direction,'wood','986737')
            angle=phase+sign
            alpha=add(start,mul(direction,.007))
            def at(t,u):return add(alpha,(t*r*cos(u),t*r*sin(u),0))
            self.face([at(.24,angle),at(.824,angle-.053),at(.825,angle+.081)],direction,'wood','58391f')
            self.lod=MID
        if rings:
            self.lod=NEAR
            for i in range(4):
                angle=phase+i*1.69
                def at(t,u):
                    r=radius*(1.-.055*t)*1.016
                    return (x+r*sin(angle+u),y+r*cos(angle+u),z+extent*(t-.5))
                q=[at(.059,.0),at(.311,.077),at(.836,.037),at(.69,-.052)]
                self.face(q,(sin(angle),cos(angle),0),'wood',tint(tone,.552))
        self.lod=old

    def timber(self):
        self.solid((-.336,.57,.0),(2.927,1.139,1.961))
        self.solid((1.491,.301,.361),(.51,.613,.531))
        self.lod=FAR
        for z in (-.588,.597):
            self.box((-.34,.066,z),(2.873,.132,.201),PINE,'wood')
        for j in range(4):
            for i in range(9-j):
                x=-.36+(i-(8-j)*.5)*.324
                y=.283+j*.276
                phase=i*1.571+j*2.719
                r=.148+.009*sin(phase)
                l=1.829+.116*cos(phase)
                self.log((x,y,.059*cos(phase)),l,r,tint('654731',.916+.193*cos(phase)),phase,j==3 or i%3==1)
        self.lod=MID
        for x in (-1.847,1.119):
            for z in (-.664,.637):
                self.box((x,.533,z),(.081,1.063,.084),'745038','wood')
        for z in (-.491,.452):
            self.curve([(-1.809,.116,z),(-1.819,.361,z),(-1.351,1.181,z),(-1.247,1.269,z),
                        (.511,1.269,z),(.604,1.198,z),(1.104,.351,z),(1.104,.113,z)],.019,'638273','steel',7)
        self.pipe((1.475,.012,.374),(1.479,.552,.377),.299,'wood','725038',11,.239)
        self.pipe((1.479,.55,.377),(1.479,.561,.377),.22,'wood','be9568',12)
        self.lod=NEAR
        self.softbox((1.441,.674,.372),(.231,.261,.342),.051,'b94c26')
        self.box((1.447,.722,.052),(.031,.084,.447),SILVER,'steel')
        self.box((1.448,.683,.051),(.036,.017,.438),RUBBER,'shade')
        self.box((1.448,.763,.052),(.036,.013,.439),RUBBER,'shade')
        self.curve([(1.333,.692,.331),(1.322,.875,.319),(1.57,.873,.317),(1.566,.717,.326)],.022,CHAR)
        self.box((1.453,.721,.623),(.08,.054,.227),RUBBER,'steel')
        for j in range(4):
            self.plane(1.45,.613+j*.029,.546,.151,.013,TRIM)

    def logger(self):
        self.solid((0,1.06,1.588),(1.744,1.973,1.611))
        self.solid((0,1.181,-.832),(1.96,2.172,3.313))
        self.cab(.146)
        self.chassis(.146,-2.419)
        self.lod=FAR
        self.box((0,.807,-.882),(1.981,.167,3.169),'705039','wood')
        for s in (-1,1):
            self.box((s*.979,.719,-.882),(.084,.177,3.211),PAINT,'paintwork')
            for z in (-2.076,-.786,.472):
                self.box((s*.974,1.379,z),(.084,1.491,.097),PAINT,'paintwork')
                self.box((s*.974,2.051,z),(.098,.073,.114),GOLD,'steel')
        for layer in range(4):
            for i in range(6-layer):
                x=(i-(5-layer)*.5)*.308
                phase=i*2.189+layer*.72
                y=1.041+.269*layer
                l=2.929+.194*sin(phase)
                tone=tint('6c4631',.876+.269*cos(i*.931))
                self.log((x,y,-.89+.031*sin(phase)),l,.138+.008*cos(phase),tone,phase,layer==3 or i%2==0)
        self.lod=MID
        for j in range(4):
            self.box((0,1.149+j*.326,.569),(1.978,.089,.071),SLATE,'steel')
        for z in (-1.768,.179):
            points=[(-.968,.793,z),(-.758,1.513,z),(-.42,2.017,z),(.436,2.016,z),(.776,1.417,z),(.968,.793,z)]
            for p,q in zip(points,points[1:]):self.beam(p,q,.021,.066,'woven','ca7a33')
        self.lod=NEAR
        self.pipe((.0,2.069,1.411),(.0,2.199,1.411),.097,'lamp','dd9737',11,.086)
        for s in (-1,1):
            self.box((s*.991,.747,-.898),(.056,.076,3.127),WHITE,'paper')
            for j in range(10):
                self.box((s*1.019,.748,-2.308+j*.311),(.021,.069,.14),RED,'paper')
            self.box((s*.941,.536,-1.817),(.339,.166,.104),RUBBER,'shade')
            self.box((s*.938,.335,-1.882),(.333,.31,.054),RUBBER,'shade')

    def driver(self,p):
        x,y,z=p
        self.lod=MID
        self.softbox((x,y,z),(.554,.141,.489),.059,'383935','shade')
        self.softbox((x,y+.286,z-.193),(.544,.529,.151),.062,'464742','shade')
        self.pipe((x,y-.179,z+.453),(x,y+.491,z+.306),.041,'steel',TRIM,8)
        # A horizontal steering wheel, hub and three short radial spokes.
        origin=(x,y+.493,z+.306)
        def at(t):return add(origin,(.187*cos(t),.051*sin(t),.173*sin(t)))
        self.lod=NEAR
        for u,v in pair(19):self.rod(at(u*2*pi),at(v*2*pi),.014,TYRE,'steel',5)
        for j in range(3):self.rod(origin,at(j*pi*2/3),.013,SLATE,'steel',6)
        self.pipe(add(origin,(0,-.016,0)),add(origin,(0,.019,.0)),.042,'steel',CHAR,8)
        for s in (-1,1):
            start=(x+.344*s,y-.028,z+.044)
            self.rod(start,add(start,(.0,.306,.074)),.011,CHAR,'steel',6)
            self.pipe(add(start,(0,.286,.069)),add(start,(0,.344,.085)),.029,'steel',RUBBER,8)


    def forklift(self):
        self.solid((0,.628,-.637),(1.275,1.189,2.291))
        self.solid((0,1.321,.643),(1.162,2.586,.287))
        self.solid((0,.169,1.311),(.996,.268,.99))
        self.lod=FAR
        self.softbox((0,.566,-.608),(1.207,.526,2.228),.134,'dfa831')
        self.softbox((0,.769,-1.319),(1.279,.831,.918),.179,'da9b27')
        self.box((.0,.893,-.672),(.73,.439,.684),TRIM,'steel')
        self.box((0,.63,.071),(1.183,.164,.69),SLATE,'steel')
        for s in (-1,1):
            self.axle((.587*s,.348,.199),.348,.228)
            self.axle((.541*s,.269,-1.303),.269,.199)
            self.box((.523*s,1.463,.628),(.143,2.317,.203),'343638','steel')
            self.box((s*.532,1.399,.531),(.171,2.332,.078),TRIM,'steel')
            self.box((s*.372,.13,1.298),(.148,.063,1.037),CHAR,'steel')
            self.box((s*.373,.428,.813),(.143,.72,.106),CHAR,'steel')
            self.beam((s*.49,.735,.411),(s*.516,2.189,.211),.093,.097,'steel',TRIM)
            self.beam((s*.547,.887,-1.103),(s*.521,2.189,-1.054),.1,.095,'steel',TRIM)
        self.softbox((.0,2.219,-.432),(1.249,.134,1.452),.057,'d3a031')
        self.box((.0,2.439,.671),(1.14,.117,.16),CHAR,'steel')
        self.box((.0,.588,.77),(1.133,.577,.122),TRIM,'steel')
        self.driver((0,1.137,-.658))
        self.lod=MID
        for s in (-1,1):
            self.pipe((.309*s,.51,.593),(.309*s,2.447,.593),.044,'steel',HUB,9)
            self.pipe((.309*s,.512,.593),(.309*s,1.368,.593),.07,'steel',CHAR,9)
            self.box((s*.437,1.452,.767),(.058,2.191,.062),ALU,'steel')
            self.box((s*.542,.754,.185),(.269,.077,.599),'cf912a','steel')
            self.blister(s*.469,2.139,.338,.211,.141,.119,SLATE)
            self.blister(s*.469,2.149,.361,.164,.089,.043,WARM,'lamp')
            self.box((s*.47,.874,-1.764),(.159,.122,.067),RED,'steel')
            self.box((s*.44,1.13,.856),(.063,.727,.058),TRIM,'steel')
        self.box((0,1.489,.855),(.943,.054,.061),CHAR,'steel')
        for j in range(7):self.box(((j-3)*.114,1.134,.859),(.026,.67,.036),CHAR,'steel')
        self.lod=NEAR
        self.pipe((.426,2.277,-.907),(.426,2.423,-.907),.071,'lamp',ORANGE,11,.056)
        for j in range(5):self.box((.0,.693+j*.069,-1.784),(.577,.029,.019),TRIM,'steel')
        for s in (-1,1):
            self.wire((s*.361,.782,.633),(s*.319,2.344,.556),.228,.019,TYRE,9,-.206)
            self.box((.636*s,.815,-1.294),(.017,.238,.614),TRIM,'steel')
            self.box((.648*s,.819,-1.311),(.021,.053,.476),CREAM,'paper')
            self.rod((s*.47,.849,-.861),(s*.49,1.23,-.61),.016,TRIM)
        self.box((0,1.171,.032),(.564,.236,.111),TRIM,'steel')
        for i in range(5):self.plane((i-2)*.084,1.192,-.027,.054,.046,'87ada1','lamp')

    def mudwheel(self,x,y,z,r,n=13):
        self.lod=MID
        p=(x,y,z)
        self.wheel_band(p,r,[(-.058,.819),(-.058,.946),(.058,.946),(.058,.819),(-.058,.819)],n+4,'shade',TYRE)
        self.pipe((x-.082,y,z),(x+.082,y,z),.284*r,'steel',HUB,10)
        self.lod=NEAR
        for j in range(n):
            angle=2*pi*j/n
            edge=(0,sin(angle),cos(angle))
            tangent=(0,cos(angle),-sin(angle))
            self.block(add(p,mul(edge,.965*r)),(.192,.082,.068),'shade',RUBBER,(RIGHT,tangent,edge))
            if j%2==0:self.rod(p,add(p,mul(edge,.89*r)),.021,PAINT,'paintwork',6)

    def tractor(self):
        self.solid((0,.688,.316),(1.724,1.296,2.861))
        self.solid((0,.813,-1.316),(2.293,1.537,.861))
        self.lod=FAR
        self.box((0,.747,.126),(1.431,.149,2.667),ALU,'steel')
        self.softbox((0,.941,.053),(1.661,.314,1.897),.136,ENAMEL,'enamel')
        self.softbox((0,1.146,1.044),(.89,.621,1.242),.16,PAINT,'paintwork')
        self.softbox((0,1.436,1.012),(.689,.168,.968),.069,ENAMEL,'enamel')
        self.box((0,.623,.231),(.577,.376,2.317),SLATE,'steel')
        self.box((0,1.148,-.349),(.517,.254,.671),CHAR,'steel')
        # Rear seedling rack with inclined mats and real steel separators.
        end=(0,.481,-1.669);top=(0,1.879,-.846)
        self.beam(end,top,.08,2.252,'steel',ALU,RIGHT)
        for j in range(6):
            x=(j-2.5)*.366
            start=(x,.542,-1.673);stop=(x,1.913,-.898)
            self.beam(start,stop,.071,.323,'leaf','668139',RIGHT)
            self.beam((x-.174,.451,-1.689),(x-.174,1.951,-.827),.123,.028,'steel',HUB,RIGHT)
        self.beam((1.104,.451,-1.689),(1.104,1.951,-.827),.123,.028,'steel',HUB,RIGHT)
        self.driver((0,1.319,-.314))
        self.lod=MID
        self.pipe((-.973,.514,-.548),(.973,.514,-.548),.073,'steel',TRIM,10)
        self.pipe((-.843,.351,1.084),(.843,.351,1.084),.069,'steel',TRIM,10)
        for s in (-1,1):
            self.mudwheel(.916*s,.504,-.548,.49,16)
            self.mudwheel(.778*s,.351,1.084,.341,12)
            self.lod=MID
            self.box((.926*s,1.052,-.535),(.273,.071,.921),ENAMEL,'enamel')
            self.box((.691*s,.791,1.021),(.399,.093,.846),GREY,'steel')
            self.rod((.735*s,.866,.681),(.754*s,1.482,.659),.018,TRIM)
            self.rod((.742*s,1.477,.659),(.742*s,1.475,.006),.018,TRIM)
            self.rod((.742*s,1.47,.0),(.742*s,1.069,-.108),.017,TRIM)
            self.softbox((.248*s,1.224,1.644),(.244,.119,.082),.029,WARM,'lamp')
            self.box((.513*s,.222,-1.479),(.771,.124,.576),PAINT,'paintwork')
            self.beam((1.028*s,.249,-1.617),(1.023*s,.982,-.696),.056,.053,'steel',ALU,RIGHT)
        self.blister(0,1.114,1.678,.413,.231,.061,TRIM)
        self.lod=NEAR
        for k in range(4):
            self.plane(.0,1.037+k*.047,1.682,.352,.019,HUB)
        for j in range(6):
            x=(j-2.5)*.366
            self.box((x,.433,-1.646),(.224,.168,.24),TRIM,'steel')
            self.pipe((x-.088,.307,-1.637),(x+.088,.307,-1.637),.093,'steel',ALU,8)
            self.beam((x,.269,-1.654),(x,.029,-1.783),.029,.027,'steel',HUB)
            for k in range(82):
                t=.031+.871*((k*.382+j*.58)%1.)
                q=(x+.278*((k*.5826+j*.104)%1.-.5),.545+t*1.371,-1.714+.775*t)
                for d in (-1,1):
                    angle=k*2.374+j*1.293+d*1.416
                    tip=(.086*sin(angle),.102+.078*sin(j*2.57+k),-.089+.031*cos(angle))
                    dx=(.007,.0,.007*sin(1.6*angle))
                    left=add(q,dx);right=sub(q,dx)
                    pp=[left,right,add(q,tip)]
                    shade=tint('98af59' if d<0 else '6a8d37',.913+.27*sin(angle*.518))
                    self.face(pp,unit(cross(dx,tip)),'leaf',shade)
