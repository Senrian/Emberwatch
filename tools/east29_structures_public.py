"""Public outdoor basketball court and covered neighbourhood food market."""
from east29_structures import *

class Court(Structure):
    # Court length lies along X. Two unblocked entrances face the sidewalks.
    def __init__(self):
        super().__init__('court')
        self.box((0,-.203,0),(41.761,.527,29.618),'82837c','stone',True)
        self.patio(0,.066,0,36.814,22.251,'347369','plaster')
        self.patio(0,.071,0,28.061,15.061,'427d87','outdoor')
        for s in (-1,1):
            self.set_frame((s*12.425,0,0),-s*pi*.5)
            self.hoop()
            self.set_frame((s*18.646,0,0),s*pi*.5)
            self.fence(22.532,False)
            self.set_frame((0,0,s*11.266),pi if s<0 else .0)
            self.fence(37.292,True)
            self.set_frame(O,pi if s<0 else .0)
            self.lod=FAR
            for t in (-1,1):
                self.standard(t*12.77,11.919)
                self.seating(t*6.61,9.867)
            self.lod=FAR
            self.box((-7.734,2.374,12.299),(8.124,1.241,.231),'224953','steel')
            for t in (-1,1):
                self.box((-7.734+t*3.659,1.45,12.242),(.143,2.839,.202),SLATE,'steel',True)
            self.lod=MID
            self.rail((-7.734,2.374,12.42),8.118,1.237,.042,.041,'a8af95')
            self.blister(-7.734,2.904,12.513,7.945,.066,.184,WARM,'lamp')
        self.set_frame()
        self.validate()

    def fence(self,width,gap):
        hue='275847'
        self.lod=FAR
        x=width*.5
        sections=[(-x, -1.842),(1.842,x)] if gap else [(-x,x)]
        for a,b in sections:
            n=round((b-a)/2.81)
            for y in (.18,2.138,4.21):
                self.box(((a+b)*.5,y,0),(b-a,.07,.067),hue,'steel')
            self.solid(((a+b)*.5,2.15,0),(b-a,4.226,.119))
            for j in range(n+1):
                t=a+(b-a)*j/n
                self.rod((t,.039,0),(t,4.286,0),.051,hue,'steel',6,True)
                self.box((t,.158,0),(.196,.271,.191),GREY,'stone')
            self.lod=NEAR
            # Lozenge chain link represented with thin two-sided ribbons.
            # Its true silhouette leaves views unobstructed from either side.
            for d in (-1,1):
                z=d*.006
                pitch=.198
                for j in range(-21,int((b-a)/pitch)+1):
                    t=a+j*pitch
                    low=max(.0,a-t)
                    high=min(4.,b-t)
                    if high-low<.013:continue
                    def p(q,k):
                        return (t+q+k*.005,.201+q if d>0 else 4.201-q,z)
                    q=[p(low,-1),p(high,-1),p(high,1),p(low,1)]
                    self.face(q,FWD,'steel',hue)
                    self.face(q,mul(FWD,-1.),'steel',hue)
            self.lod=FAR

    def standard(self,x,z):
        self.lod=FAR
        self.box((x,.513,z),(.487,.933,.562),ALU,'stone',True)
        self.pipe((x,.859,z),(x,9.563,z),.104,'steel',ALU,8,.073)
        self.box((x,9.597,z),(2.073,.093,.179),SLATE,'steel')
        self.lod=MID
        for t in (-1,0,1):
            xx=x+t*.724
            a=(.0,.704,-.71)
            axes=(RIGHT,a,(.0,.71,.704))
            self.block((xx,9.708,z-.237),(.642,.644,.298),'steel',SLATE,axes)
            self.block((xx,9.592,z-.356),(.575,.562,.054),'lamp',COOL,axes)
        self.box((x,1.49,z+.141),(.336,.529,.243),'b8b9aa','steel')
        self.lod=FAR

    def seating(self,x,z):
        self.lod=MID
        self.solid((x,.441,z),(5.258,.799,.721))
        for u in range(4):
            self.box((x,.61,z-.23+u*.139),(5.12,.1,.119),'88603e','wood')
        for u in range(3):
            self.box((x,.814+u*.153,z+.261+u*.031),(5.12,.121,.112),'855633','wood')
        for u in (-1,0,1):
            t=x+u*2.145
            self.box((t,.341,z),(.141,.544,.641),SLATE,'steel')
            self.beam((t,.459,z+.169),(t,1.206,z+.41),.103,.137,'steel',SLATE,RIGHT)
        self.lod=NEAR
        for u in range(3):
            t=x+2.134-u*.278
            h=.274+.08*sin(u)
            self.lathe((t,.658,z),[(0,.051),(.716*h,.056),(.91*h,.028),(h,.026)],'steel','769e9d',8)
            self.pipe((t,.664+h,z),(t,.689+h,z),.028,'steel',BLUE if u!=1 else RED,8)
            self.pipe((t,.702,z),(t,.806,z),.061,'paper','dbdcc6',8)

    def hoop(self):
        self.lod=FAR
        self.box((0,.492,-3.884),(1.457,.833,2.022),'185872','steel',True)
        self.box((0,1.429,-3.181),(.576,2.72,.648),'31697f','steel',True)
        self.box((0,3.594,-.437),(1.841,1.098,.071),'b7c9bf','steel',True)
        self.lod=MID
        self.box((0,3.128,-1.999),(.316,.219,3.048),'265a75','steel')
        self.beam((0,2.26,-3.173),(0,3.158,-1.218),.192,.231,'steel','255579',RIGHT)
        self.rail((0,3.594,-.397),1.838,1.113,.049,.043,'275364')
        self.rail((0,3.339,-.391),.603,.471,.048,.033,'b23d2b')
        self.box((0,3.001,-.294),(.169,.076,.212),'b43819','steel')
        for s in (-1,1):
            self.rod((0,2.846,-3.061),(s*.738,4.036,-.471),.054,ALU)
            self.rod((0,3.103,-1.682),(s*.762,3.061,-.471),.038,ALU)
        def hoop_point(t,v=0.):
            a=2*pi*t
            r=.225-v*.079
            return (r*cos(a),3.107-v*.427,r*sin(a))
        for a,b in pair(24):self.rod(hoop_point(a),hoop_point(b),.017,'d5502e')
        self.lod=NEAR
        for a,b in pair(12):
            for d in (-1,1):
                for v,w in pair(3):
                    self.rod(hoop_point(a+d*v*.136,v),hoop_point(a+d*w*.136,w),.0054,WHITE,'steel',4)
            self.rod(hoop_point(a,1.),hoop_point(b,1.),.0057,WHITE,'steel',4)
        for y in (.984,1.346,1.723):
            self.box((0,y,-2.848),(.452,.067,.032),WARM,'paper')
        self.box((0,.942,-3.863),(1.193,.16,1.651),'1b3f54','steel')
        self.box((0,1.042,-3.771),(1.04,.067,1.273),CHAR,'steel')
        self.rail((0,3.594,-.478),1.878,1.174,.052,.119,WHITE)

class Market(Structure):
    """Ventilated wet market with a covered passage along the north-south axis.
    Keep a 1.7 m clear approach on both sides of every staffed counter.
    """
    COLOURS=['387f72','35667a','914d40','9b7340','846131','366b68','9f4238','475d37']
    def __init__(self):
        super().__init__('market')
        self.box((0,-.184,0),(41.652,.493,29.569),'918f7d','stone',True)
        self.patio(0,.068,0,27.841,21.231,'939687','tile')
        self.hall()
        for side in (1,-1):
            for j,z in enumerate((7.112,2.418,-2.418,-7.112)):
                self.set_frame((side*4.794,0,z),-.5*pi*side)
                self.stall(j if side>0 else j+4)
            self.set_frame((side*14.516,0,.0),pi*.5*side)
            self.veranda()
        self.set_frame()
        self.validate()

    def hall(self):
        self.lod=FAR
        # Raked roof with raised ventilating skylights; thin soffit below.
        for s in (-1,1):
            for x0,x1,h0,h1 in [(0.,4.232,8.314,7.553),(3.716,15.447,6.499,4.755)]:
                a=(x0*s,h0,0)
                b=(x1*s,h1,0)
                self.beam(a,b,.258,23.418,'steel','4d675f')
                self.lod=MID
                self.beam(add(a,(.0,-.196,0)),add(b,(0,-.196,0)),.086,23.397,'steel','c5bfad')
                for j in range(7):
                    z=(j-3)*3.703
                    self.beam(add(a,(0,-.3,z)),add(b,(0,-.3,z)),.208,.171,'steel','885744')
                self.lod=FAR
            self.box((4.108*s,6.933,0),(.186,1.197,23.121),'5f8783','steel')
            self.box((15.292*s,4.566,0),(.358,.224,23.751),ALU,'steel')
            self.lod=MID
            for j in range(13):
                self.box((4.119*s,6.978,(j-6)*1.901),(.286,1.26,.087),SLATE,'steel')
            for z in (-10.738,-5.211,0,5.211,10.738):
                self.lod=FAR
                self.box((13.22*s,2.564,z),(.241,5.128,.261),'7d8c7c','steel',True)
                self.lod=MID
                self.box((13.22*s,.44,z),(.537,.761,.547),GREY,'stone')
                self.beam((13.218*s,3.189,z),(11.472*s,5.013,z),.137,.161,'steel','8b5b3c')
                self.rod((13.414*s,.078,z),(13.414*s,4.615,z),.069,SLATE)
                self.rod((13.414*s,4.615,z),(15.147*s,4.419,z),.069,SLATE)
        for i in (0,1):
            self.set_frame(O,i*pi)
            self.lod=FAR
            self.box((0,4.581,11.742),(11.33,1.659,.31),'305446','steel')
            self.box((0,3.724,11.879),(11.434,.163,.752),'a56335','steel')
            self.box((0,5.43,11.861),(11.821,.207,.738),SLATE,'steel')
            for s in (-1,1):
                self.box((s*5.164,3.104,11.46),(.357,6.181,.463),'7c593d','wood',True)
                self.lod=MID
                self.box((s*5.164,.713,11.46),(.563,1.307,.598),SLATE,'stone')
                self.beam((s*5.13,5.508,11.44),(s*3.715,7.152,11.435),.193,.232,'steel',SLATE)
                self.beam((s*5.193,3.202,11.352),(s*7.627,5.033,11.372),.187,.202,'steel','775339')
                self.awning((s*9.254,4.425,11.276),7.536,1.761,.723,'577556',19)
                self.box((s*9.217,4.351,11.411),(7.391,.318,.181),'807453','steel')
                self.patio(s*9.787,.077,10.065,.379,6.378,GREY,'steel')
                self.lod=NEAR
                for j in range(26):
                    self.patio(s*9.784,.081,7.031+j*.244,.272,.072,INK,'shade')
                self.plant((s*5.942,.068,11.678),1.247,.291,'488042','995841')
                self.lod=FAR
            self.lod=MID
            self.rail((0,4.581,11.907),11.302,1.584,.057,.041,'b68848')
            self.box((0,5.261,11.998),(10.877,.078,.312),WARM,'lamp')
            # Openwork grille underneath the clerestory.
            self.box((0,5.784,11.47),(10.69,.231,.179),'966543','wood')
            for j in range(-10,11):
                p=(j*.436,5.913,11.481)
                h=7.832-abs(j)*.081
                self.rod(p,(p[0],h,11.489),.053,'7d6954','wood',5)
        self.set_frame()
        self.lod=MID
        for z in (-9.196,-4.734,.0,4.734,9.196):
            self.box((0,5.677,z),(26.331,.164,.184),'80543f','steel')
            for side in (-1,1):
                self.beam((0,7.81,z),(side*4.124,5.71,z),.116,.162,'steel','905e40')
                self.rod((side*1.37,5.675,z),(side*1.37,4.609,z),.021,CHAR)
            self.box((0,4.623,z),(2.961,.14,.347),SLATE,'steel')
            self.box((0,4.533,z),(2.746,.086,.218),'f0edd1','lamp')
        for s in (-1,1):
            self.box((s*4.656,3.517,0),(.179,.227,19.318),ALU,'steel')
            self.box((s*8.297,3.298,0),(.184,.214,19.318),ALU,'steel')
            for j in range(5):
                z=(j-2)*4.731
                self.box((s*4.673,4.604,z),(.113,2.147,.122),SLATE,'steel')
                self.box((s*8.284,2.722,z),(.14,5.374,.149),ALU,'steel',True)
            self.patio(s*3.927,.077,0,.179,20.013,SLATE,'steel')
            self.patio(s*8.526,.077,0,.181,20.082,SLATE,'steel')

    def stall(self,idx):
        tone=self.COLOURS[idx]
        self.lod=FAR
        self.box((0,.488,0),(4.239,.864,.964),'b8b6a4','tile',True)
        self.box((0,.969,0),(4.331,.117,1.093),STONE,'stone')
        self.box((0,.758,.491),(4.236,.242,.052),tone,'tile')
        self.box((0,3.038,-.067),(4.291,.631,.159),tone,'steel')
        self.box((0,.648,-2.621),(4.16,1.163,.813),'858b81','steel',True)
        self.lod=MID
        self.box((0,1.283,-2.628),(4.231,.126,.904),'c3c4b9','steel')
        self.box((0,1.853,-2.992),(4.159,1.274,.072),'b7b9a9','tile')
        self.box((0,3.361,-.055),(4.307,.074,.204),CREAM,'steel')
        self.box((0,2.692,.035),(4.242,.076,.117),'dfc688','steel')
        self.box((0,.126,.476),(4.215,.149,.071),GREY,'stone')
        for u in (-1,1):
            self.rod((u*2.029,1.021,-.436),(u*2.029,3.494,-.436),.034,ALU)
            self.rod((u*2.029,3.322,-.472),(u*2.029,3.322,.024),.037,ALU)
        self.awning((0,3.48,-3.039),4.52,2.61,.197,tint(tone,.743))
        for j in range(3):
            x=(j-1)*1.336
            self.bulb(x,.0,'87c6c2' if idx in (1,5) else ('fa8784' if idx in (2,6) else WARM))
            self.box((x,2.041,-2.866),(1.261,.919,.258),tint(tone,.56),'steel')
            self.box((x,1.957,-2.683),(1.173,.127,.383),ALU,'steel')
            self.lod=NEAR
            for k in range(5):
                height=self.rng.uniform(.176,.394)
                p=(x+(k-2)*.218,2.018,-2.647)
                self.pipe(p,add(p,(0,height,0)),.069,'steel',self.rng.choice([ORANGE,PINE,RED,AQUA,'ccc8a9']),6)
                self.pipe(add(p,(0,.043,0)),add(p,(0,.119,0)),.071,'paper','ebe2c4',6,cap=False)
            self.lod=MID
        for j in range(3):
            x=(j-1.239)*1.039
            self.tray(x,1.025,.021,idx,j)
        self.lod=NEAR
        self.scales(1.681,.0)
        for j in (-1,1):
            self.box((j*1.397,.664,-2.21),(1.294,.968,.071),'b5b5a9','steel')
            self.box((j*1.457,1.082,-2.151),(.479,.028,.051),SLATE,'steel')
        self.box((1.681,1.102,-2.057),(.247,.557,.071),SLATE,'paper')
        self.plane(1.681,1.137,-2.012,.166,.221,WARM,'paper')
        # Dark acrylic price tabs clipped to the front of each tray.
        for j in range(3):
            x=(j-1.239)*1.039
            self.box((x,1.143,.486),(.234,.152,.036),INK,'paper')
            self.box((x-.056,1.163,.507),(.081,.036,.018),WARM,'paper')
            self.box((x+.044,1.128,.507),(.081,.022,.018),WHITE,'paper')
        # Spare foam boxes and produce baskets stacked below the till.
        self.lod=MID
        for j in range(2):
            self.box((1.548,.228+.311*j,.866),(.926,.297,.571),WHITE if idx in (1,5) else 'bc6b33','plaster')
            self.box((1.548,.338+.311*j,.866),(.971,.082,.591),'deded0' if idx in (1,5) else 'cb7832','steel')
            self.box((1.548,.26+.311*j,1.159),(.274,.064,.017),CHAR,'shade')
        self.solid((1.548,.387,.866),(.971,.623,.594))

    def bulb(self,x,z,light):
        self.rod((x,2.751,z),(x,2.449,z),.011,INK,'steel',5)
        self.pipe((x,2.263,z),(x,2.468,z),.176,'steel','ba382a',10,.051)
        self.pipe((x,2.242,z),(x,2.27,z),.168,'bulb',light,10)
        self.lod=NEAR
        self.lathe((x,2.176,z),[(0,.031),(.039,.071),(.087,.07)],'bulb',light,8)
        self.lod=MID

    def scales(self,x,z):
        self.softbox((x,1.126,z),(.593,.168,.541),.036,'ddddcb','steel')
        self.box((x,1.228,z),(.544,.067,.54),ALU,'steel')
        self.blister(x,1.127,z+.281,.516,.107,.048,CHAR)
        self.rod((x+.191,1.233,z-.238),(x+.191,1.611,z-.238),.026,SLATE)
        self.box((x+.151,1.63,z-.213),(.498,.164,.136),'dbdccd','steel')
        self.box((x+.151,1.644,z-.139),(.432,.113,.036),INK,'steel')
        for j in range(3):
            self.plane(x+(j-1)*.147,1.125,z+.288,.093,.041,'56c980','bulb')
            self.plane(x+.151+(j-1)*.131,1.634,z-.112,.086,.044,'d37557','bulb')

    def oval(self,p,size,c,a=0.,steps=6,mat='steel'):
        ax=(cos(a),0,-sin(a))
        az=(sin(a),0,cos(a))
        hx,hy,hz=size
        for t,u in pair(steps):
            def ring(v):
                b=2.*pi*v
                return (add(p,add(mul(ax,hx*cos(b)),mul(az,hz*sin(b)))),
                        unit(add(mul(ax,cos(b)/hx),mul(az,sin(b)/hz))))
            q,n=ring(t)
            w,m=ring(u)
            for side in (-1,1):
                top=mul(UP,side)
                if c==INK or hy<.043:
                    self.face([add(p,mul(top,hy)),q,w],[top,n,m],mat,c,axes=(ax,az))
                    continue
                shoulder=mul(top,hy*.641)
                a=add(mid(p,q,.826),shoulder)
                b=add(mid(p,w,.826),shoulder)
                na=unit(add(n,mul(top,.942)))
                nb=unit(add(m,mul(top,.942)))
                self.face([add(p,mul(top,hy)),a,b],[top,na,nb],mat,c,axes=(ax,az))
                self.face([a,b,w,q],[na,nb,m,n],mat,c,axes=(ax,az))

    def tray(self,x,y,z,kind,i):
        self.lod=MID
        cold=kind in (1,5)
        poultry=kind in (2,6)
        base='d8d9ca' if cold else ('9a968c' if poultry else ('487865' if i%2==0 else 'c99840'))
        w,d=.941,.794
        self.box((x,y+.043,z),(w,.091,d),base,'stone')
        for side in (-1,1):
            self.box((x+side*(w*.5-.017),y+.128,z),(.044,.19,d),base,'steel')
            self.box((x,y+.123,z+side*d*.5),(w,.181,.038),base,'steel')
        self.lod=NEAR
        if cold:
            self.patio(x,y+.171,z,w-.061,d-.038,'a4b9b6','water')
            for j in range(4):
                px=x+(j-1.5)*.212
                dx=self.rng.uniform(-.046,.043)
                p=(px,y+.231,z+dx)
                self.fish(p,j)
            for j in range(9):
                self.patio(x+self.rng.uniform(-.397,.396),y+.179,z+self.rng.uniform(-.329,.324),.113,.081,'d4e8e6','steel',self.rng.uniform(-.82,.75))
        elif poultry:
            self.patio(x,y+.107,z,w-.071,d-.056,'95362b','plaster')
            meat=self.rng.choice(['d58678','c05648','c76b5e','c99974'])
            for j in range(7):
                a=self.rng.uniform(-.45,.58)
                p=(x+(j%4-1.5)*.204,y+.164+self.rng.uniform(.0,.028),z+(j//4-.5)*.27)
                self.oval(p,(.143,.111,.189),tint(meat,self.rng.uniform(.824,1.14)),a,7)
                self.oval(add(p,(.017,.041,.011)),(.043,.079,.133),'d9bba6',a,5)
        else:
            palette=[('5d8c2c','659c49','bfd774'),('c99c3a','bc5d29','cc3325'),
                     ('e3a528','9ab941','c73727'),('5e923e','588445','97ab46')]
            c=palette[(0,3,4,7).index(kind)][i]
            leafy=kind in (0,7)
            self.patio(x,y+.113,z,w-.044,d-.045,tint(c,.571),'plaster')
            for k in range(14):
                row=k//4;col=k%4
                px=x+(col-1.5)*.206+self.rng.uniform(-.038,.042)
                pz=z+(row-1)*.217+self.rng.uniform(-.037,.042)
                py=y+self.rng.uniform(.17,.224)
                if row==3:
                    px=x+(col-.46)*.211
                    pz-=.467
                    py+=.141
                angle=self.rng.uniform(-1.77,1.74)
                p=(px,py,pz)
                self.oval(p,(.101,.113,.142 if leafy else .107),tint(c,self.rng.uniform(.81,1.13)),angle,6,'plaster')
                if leafy:
                    for j in (0,.9,2.):
                        d=angle+j*pi*.731
                        q=(.125*cos(d),.131,.134*sin(d))
                        s=(.067*sin(d),.035,-.067*cos(d))
                        a=add(p,(0,.074,0))
                        l=add(mid(a,add(p,q)),s)
                        b=sub(mid(a,add(p,q)),s)
                        self.face([p,l,add(p,q),b],UP,'leaf',tint(c,self.rng.uniform(.739,1.173)))
                elif k%3!=1:
                    self.face([add(p,(-.033,.094,.0)),add(p,(.029,.114,.031)),add(p,(.072,.141,-.034))],UP,'leaf','4f722d')
            for j in range(6):
                self.plane(x+(j-2.5)*.134,y+.148,z+.421,.078,.044,tint(base,.47),'shade')
        self.lod=MID

    def fish(self,p,j):
        # A spindle with a narrower tail, pale belly and two-sided dorsal.
        color=self.rng.choice(['849997','9ba894','b1c4bd'])
        scale=.911+.088*sin(8.29*p[2]+j)
        profile=[(-.282,.014,.011),(-.207,.041,.031),(-.116,.076,.054),
                 (.037,.108,.074),(.146,.081,.063),(.226,.024,.018)]
        def vertex(k,t):
            z,w,h=profile[k]
            return add(p,(w*scale*cos(t*2*pi)+.013*sin(z*8.+j),h*scale*sin(t*2*pi),z))
        for k in range(5):
            for t,u in pair(7):
                points=[vertex(k,t),vertex(k+1,t),vertex(k+1,u),vertex(k,u)]
                angle=(t+u)*pi
                n=unit((cos(angle),sin(angle),(.13*k-.241)))
                c=tint(color,.764+.368*(.51-.5*cos(angle)))
                self.face(points,n,'steel',c)
        for side in (-1,1):
            self.face([add(p,(0,.0,-.247)),add(p,(side*.071,.006,-.343)),add(p,(.0,.014,-.305))],UP,'leaf','647c7f')
            self.face([add(p,(0,.031,.049)),add(p,(side*.108,.046,-.082)),add(p,(0,.049,-.042))],UP,'leaf','638184')
        self.oval(add(p,(.018,.061,.142)),(.016,.009,.016),WARM,.0,6)
        self.oval(add(p,(.019,.068,.143)),(.009,.008,.01),INK,.0,6)

    def veranda(self):
        # Service edge: a pair of trestle benches, stacked produce crates,
        # roll-up textile side covers and a locked steel goods cupboard.
        self.lod=MID
        for j in (-1,1):
            self.box((j*7.177,1.334,-3.093),(4.512,2.527,.892),SLATE,'steel',True)
            self.rail((j*7.177,1.334,-2.613),4.526,2.549,.098,.133,ALU)
            for k in range(14):
                self.plane(j*7.177,.282+k*.161,-2.637,4.271,.053,'6b776f')
            self.box((j*7.177,3.967,-1.352),(4.647,.376,.291),'a9754a','steel')
            self.awning((j*7.177,4.063,-.848),4.662,3.516,.814,'995948',13)
            self.box((j*7.177,.742,.613),(4.368,.163,1.153),PINE,'wood')
            self.solid((j*7.177,.448,.613),(4.368,.743,1.153))
            for u in (-1,1):
                for v in (-1,1):
                    self.box((j*7.177+u*1.863,.379,.616+v*.478),(.117,.697,.114),PINE,'wood')
                self.rod((j*7.177+u*2.218,.07,2.571),(j*7.177+u*2.218,3.307,2.571),.038,GREY)
                self.solid((j*7.177+u*2.218,1.597,2.571),(.091,3.149,.093))
            for k in range(4):
                p=(j*7.177+(k-1.5)*.961,.973,.578)
                c=self.rng.choice([ORANGE,BLUE,AQUA])
                self.box(p,(.877,.299,.716),c,'steel')
                self.box(add(p,(.0,.142,0)),(.912,.086,.734),tint(c,1.149),'steel')
                self.patio(p[0],1.174,.578,.809,.619,'697d3e','plaster')
                self.lod=NEAR
                for m in range(7):
                    self.oval((p[0]+(m%4-1.5)*.196,1.204,self.rng.uniform(.361,.793)),(.119,.124,.13),self.rng.choice(['6f8e36','58773c','afad42']),self.rng.uniform(-2.,2.),5,'plaster')
                    self.plane(p[0]+(m-3)*.106,.975,.942,.052,.061,tint(c,.456),'shade')
                self.lod=MID
        for k in range(5):
            pp=(k-2)*1.252
            height=self.rng.randint(2,5)
            for j in range(height):
                y=.294+j*.424
                c=self.rng.choice([CREAM,'dcdfd2',OAK,'d1c6a9'])
                self.box((pp,y,-3.157),(1.139,.417,.788),c,'plaster')
                self.box((pp,y+.146,-3.157),(1.171,.061,.806),tint(c,.882),'steel')
                self.plane(pp,y,-2.754,.234,.052,'74583d','paper')
            self.solid((pp,.091+.21*height,-3.157),(1.171,.422*height,.806))
