"""Seafood kitchen, arched terrace and the tiled fishmonger upstairs."""
from east30_isle_kit_houses import *

SALT='eee6d3'
GREEN_WASH='40766e'
SAFFRON='d99321'
CHARCOAL='2b2722'
EMBERS='e97229'
NAVY='2b4960'

class Tasca(Harbour):
    def __init__(self,variant=0):super().__init__('tasca',variant)

    def model(self):
        self.pigment=COBALT if self.variant==0 else MARINE
        self.trimcolour=GREEN_WASH if self.variant==0 else NAVY
        self.rooms()
        self.loggia()
        self.flats()
        self.fishbar()
        self.hearth()
        self.dining(-3.82,3.848,False)
        self.dining(4.162,3.754,True)
        self.terrace()
        self.sundries()

    def rooms(self):
        self.stone_floor(14.183,12.851,-.134,DIAMOND)
        self.beams(13.492,11.058,-.167,4.042,n=8)
        self.solid((0.,5.71,-.171),(13.496,3.454,11.044))
        self.lod=MID
        q=ground_rect((.0,.086,3.957),14.007,4.567)
        self.finish(q,UP,[(x,z)for x,y,z in q],CALCADA,IVORY)
        with self.frame((.0,.0,-5.687),pi):
            self.section(-6.752,6.752,4.036,[(x,1.467,1.146,2.761)for x in (-4.453,.0)],PEARL)
            for xx in [-4.453,.0]:self.sash(xx,1.9535,1.467,1.615,IVORY,self.trimcolour)
            self.band(.0,.473,13.573,.771,self.pigment,DIAMOND)
            self.crown(13.519,3.86,self.trimcolour)
        for s in (-1,1):
            with self.frame((s*6.746,.0,-1.899),s*pi*.5):
                x=s*1.379
                self.section(-3.783,3.783,4.036,[(x,2.419,1.073,2.784)],PEARL)
                self.sash(x,1.9285,2.419,1.711,IVORY,None,False,3)
                self.band(.0,.455,7.598,.732,COBALT,DIAMOND)
                self.crown(7.526,3.88,self.trimcolour)
                self.lod=MID
                self.blister(-s*3.448,1.916,.117,.526,3.733,.17,self.trimcolour,'plaster')
            # Side arch links the outer pier to the dining-room wall.
            with self.frame((s*6.754,.0,3.422),s*pi*.5):
                self.vault(.0,2.351,.0,1.536,.921,4.019,.437,PEARL,self.trimcolour)
                self.crown(3.462,3.88,self.trimcolour)
        with self.frame((.0,.0,1.898)):
            self.section(-6.759,6.759,4.011,
                         [(-4.116,2.927,.0,2.72),(.0,3.029,.0,2.84),(4.116,2.926,.0,2.72)],PEARL)
            for j in [-1.,.0,1.]:
                x=j*4.116
                h=2.841 if not j else 2.72
                self.lod=MID
                self.box((x,h+.071,.0),(3.364,.151,.398),self.trimcolour,'wood')
                for t in [-1.,1.]:
                    self.box((x+t*(1.548 if j else 1.573),h*.5,.0),(.142,h,.379),self.trimcolour,'wood')
                    for k in range(2):
                        q=x+t*(1.564+.183*k)
                        self.blister(q,h*.471,.171,.183,h*.909,.139,GREEN_WASH,'wood')
                        with self.layer(NEAR):
                            for i in range(13):
                                self.blister(q,.212+i*.169,.191,.155,.108,.041,'456657','wood')
                self.blister(x,3.301,.067,3.039,.681,.177,'527482','glass')
                for i in range(6):
                    self.blister(x+(i-2.5)*.511,3.303,.134,.066,.793,.291,PEARL,'wood')
            for t in [-1.,1.]:self.sconce(2.087*t,2.024,.131)
        self.lod=MID
        self.pendant((2.512,2.986,-.414),3.954)
        self.pendant((-3.331,3.061,-1.341),3.956,4)
        self.pendant((.0,3.07,3.177),3.941,4)

    def loggia(self):
        for i in range(4):
            x=(i-1.5)*4.341
            self.pier(x,5.157,2.42,.487,PEARL,self.trimcolour)
            with self.frame((x,.0,5.157)):
                for t in range(4):
                    with self.frame(O,t*pi*.5):
                        self.band(.0,.913,.501,.688,self.pigment,AZUL,.277)
                self.sconce(.0,1.931,.273)
        for i in [-1.,0.,1.]:
            self.vault(i*4.341,2.402,5.412,1.957,1.188,4.097,.507,PEARL,self.trimcolour,17)
        self.lod=MID
        self.box((.0,3.962,5.426),(13.787,.206,.326),self.trimcolour,'plaster')
        self.title_board(self.spec.sign,self.spec.sign_w,.514,self.trimcolour)
        for s in [-1.,1.]:
            self.lod=MID
            self.box((s*5.049,4.213,5.471),(3.796,.152,.442),LIMESTONE,'stone')
            self.awning(s*4.347,3.722,5.473,3.786)

    def awning(self,x,y,z,width):
        self.lod=MID
        self.rod((x-width*.5,y,z),(x+width*.5,y,z),.061,OIL,'steel',7)
        self.rod((x-width*.5,y-.417,z+.842),(x+width*.5,y-.417,z+.842),.046,OIL,'steel',7)
        for t in (-1.,1.):
            xx=x+t*width*.477
            self.rod((xx,y-.816,z),(xx,y-.423,z+.861),.037,OIL)
        for k in range(13):
            a=x+width*(k/13-.5)
            b=x+width*((k+1)/13-.5)
            col=self.trimcolour if k%2==0 else IVORY
            self.face([(a,y,z),(b,y,z),(b,y-.431,z+.864),(a,y-.431,z+.864)],unit((.0,.864,.431)),'cloth',col)
            edge=[(a,y-.423,z+.864),(b,y-.423,z+.864)]
            for j in range(7):
                t=j*pi/6.
                edge.append(((a+b)*.5+.5*(b-a)*cos(t),y-.561-.091*sin(t),z+.881))
            self.face(edge,FWD,'cloth',col)

    def flats(self):
        main=PEARL if self.variant==0 else 'dfb780'
        eave=7.722
        self.lod=FAR
        self.box((.0,5.851,-.171),(13.499,3.662,11.048),main,'plaster')
        for side in (-1.,1.):
            with self.frame((.0,.0,5.356 if side>0 else -5.699),pi if side<0 else .0):
                mode=LIME if side<0 or self.variant else AZUL
                self.finish_panel((.0,5.861,.014),13.49,3.611,mode,main)
                for j in [-1.,0.,1.]:
                    x=j*4.347
                    if side>0:
                        if self.variant:
                            self.arched_window(x,4.759,.027,1.894,2.106,self.trimcolour)
                        else:self.french(x,4.741,2.143,1.441,PEARL,self.trimcolour)
                        self.veranda(x,4.63,2.817,.829,OIL,1 if j else 2)
                    else:self.sash(x,5.941,1.567,1.497,PEARL,self.trimcolour,True,2)
                if side<0:self.clothline(.0,6.664,.706,4.137)
                self.crown(13.551,eave-.261,self.trimcolour)
            with self.frame((side*6.766,.0,-.173),side*pi*.5):
                self.finish_panel((.0,5.851,.01),10.99,3.634,LIME,main)
                for j in [-1.,0.,1.]:
                    self.sash(j*3.397,5.915,1.398,1.463,PEARL,self.trimcolour,True)
                self.crown(11.083,eave-.261,self.trimcolour)
                self.band(.0,4.347,11.041,.413,self.pigment,DIAMOND)
        with self.frame((.0,.0,-.138)):
            if self.variant==0:
                self.hip(14.419,11.943,7.796,2.623,CLAY,4.212)
            else:
                for side in [-1.,1.]:
                    with self.frame((3.338*side,.0,.0),pi*.5):
                        self.hip(11.879,7.404,7.819,2.142,RUSSET,4.146)
            self.ventilator(-4.468,-3.613,7.592,10.212,self.trimcolour,.827)
            self.ventilator(5.408,-2.957,7.723,9.617,self.trimcolour,.507)


    def fish(self,p,s=1.,spin=.0,smoked=False,sign=False):
        """Scale axis is the head-to-tail line, positive X points to snout."""
        self.lod=NEAR if not sign else MID
        top='885138' if smoked else '496b74'
        side='c88b49' if smoked else 'a7b8b2'
        fins='a57837' if smoked else '768082'
        with self.frame(p,spin):
            def f(x,y,z=.0):return (s*x,s*y,s*z)
            profile=[(-.271,.019),(-.217,.033),(-.097,.076),(.047,.092),(.132,.074),(.192,.046),(.224,.013)]
            def v(i,t):
                x,r=profile[i]
                return f(x,r*sin(t),r*.718*cos(t))
            def n(i,t):
                a,d=profile[max(0,i-1)]
                b,e=profile[min(len(profile)-1,i+1)]
                return unit(((d-e)/(b-a),sin(t),cos(t)/.718))
            for i in range(len(profile)-1):
                for j in range(8):
                    a=TAU*j/8;b=TAU*(j+1)/8
                    q=[(i,a),(i+1,a),(i+1,b),(i,b)]
                    tone=top if j in (1,2) else (side if j not in (5,6) else 'e7e0c7')
                    self.face([v(*k)for k in q],[n(*k)for k in q],'porcelain',tone)
            for d in [-1.,1.]:
                self.face([f(-.223,.021*d),f(-.351,.088*d),f(-.308,.0),f(-.235,-.014*d)],FWD,'cloth',fins)
            self.face([f(-.134,.061),f(-.126,.133),f(.046,.082)],FWD,'cloth',fins)
            self.face([f(-.06,-.076),f(-.133,-.107),f(-.107,-.044)],FWD,'cloth',fins)
            self.disc(.151*s,.022*s,.048*s,.02*s,LEMON,'porcelain',9)
            self.disc(.154*s,.022*s,.049*s,.012*s,SHADOW,'porcelain',9)
            self.disc(.16*s,.029*s,.05*s,.004*s,PEARL,'porcelain',7)
            self.tube([f(.109,.062,.026),f(.081,.022,.068),f(.086,-.031,.067),f(.116,-.064,.028)],.005*s,
                      '745149','wood',4)
            self.face([f(.068,.011,.072),f(-.038,-.017,.091),f(.027,-.042,.071)],FWD,'cloth',fins)
            for j in range(6):
                xx=-.172+j*.037
                self.beam(f(xx,.043,.037+.003*j),f(xx+.016,.002,.059+.002*j),.007*s,.004*s,
                          'porcelain','685b42' if smoked else 'b8c6ba',FWD)

    def fishbar(self):
        x,y,z=self.spec.counter
        self.lod=MID
        self.box((x,.583,z),(4.141,1.019,1.039),MINT,'wood',True)
        self.band(x,.533,4.082,.637,self.pigment,AZUL,z+.542)
        self.blister(x,.161,z+.609,4.28,.197,.238,POST,'wood')
        self.softbox((x,1.067,z),(4.348,.114,1.147),.041,IVORY,'marble')
        self.lod=NEAR
        for j in range(3):
            xx=x+(j-1)*1.046
            self.softbox((xx,1.153,z),(1.048,.14,.904),.043,STEEL,'steel')
            self.patio(xx,1.227,z,.959,.829,'d8d9cd','porcelain')
            for k in range(21):
                q=radial_point((xx,1.234,z),.286+.109*sin(k*1.864),k*2.398)
                self.slot(q,(.083,.047,.086),['d5e0de','adbfb9','f4f0de'][k%3],'porcelain',.507*k)
            for k in range(3):
                self.fish((xx+.071*cos(k*2.181),1.289,z+(k-1)*.224),1.178,-.081+.118*sin(k))
            self.citrus((xx+.341,1.227,z-.271),.071,'eabc26')
            self.blister(xx,1.423,z+.456,.287,.167,.021,IVORY,'paper')
            for k in range(3):self.plane(xx,1.46-.041*k,z+.461,.181-.014*k,.011,MARINE,'paper')
        self.lod=MID
        self.surface(x,1.356,z+.529,3.342,.384,'d4dfd8','clear')
        for s in [-1.,1.]:
            self.box((x+s*1.694,1.328,z+.516),(.038,.427,.061),STEEL,'steel')
        self.box((x,1.546,z+.514),(3.424,.044,.054),STEEL,'steel')
        self.lod=NEAR
        self.bottle((x-1.879,y+.014,z-.163),.786)
        self.crock((x+1.897,y+.012,z+.107),.892,NAVY)
        self.bottle((x-1.831,y+.012,z+.151),.651,MARINE)

    def hearth(self):
        x,y,z=INTERIOR['tasca']['grill']
        self.tileback(x,-5.298,3.741,2.689,MARINE)
        self.lod=MID
        self.box((x,.584,z),(2.741,1.023,1.363),'a46647','brick',True)
        self.blister(x,.513,z+.697,2.147,.681,.177,SHADOW,'shade')
        self.box((x,.981,z),(2.884,.151,1.501),IRON,'steel')
        self.box((x,1.054,z),(2.687,.067,1.347),'562414','steel')
        self.box((x,3.467,z),(1.019,1.242,.786),CHARCOAL,'steel')
        self.box((x,2.387,z),(3.059,.148,1.537),CHARCOAL,'steel')
        for i in range(4):
            q=[]
            for j in (i,(i+1)%4):
                s,t=[(-1,1),(1,1),(1,-1),(-1,-1)][j]
                q+=[(x+s*1.524,2.441,z+t*.769),(x+s*.541,2.992,z+t*.407)]
            self.face([q[0],q[1],q[3],q[2]],unit([(0.,.64,1.),(1.,1.79,0.),(0.,.64,-1.),(-1.,1.79,0.)][i]),'steel',MARINE)
        self.blister(x,2.381,z+.788,2.99,.052,.046,BRASS)
        self.lod=NEAR
        self.box((x,2.303,z),(2.119,.031,.181),DAY,'lamp')
        for i in range(24):
            xx=x-1.16+.099*i
            self.rod((xx,1.127,z-.563),(xx,1.127,z+.557),.014,OIL,'steel',6)
            for k in range(3):
                c=[EMBERS,'5d4531','c94725','d1884d'][(i+k*3)%4]
                self.slot((xx,1.094,z+(k-1)*.298+.042*sin(i*3.117)),(.131,.046,.153),c,
                          'lamp'if (i+k*3)%4==0 else 'stone',cos(i*2.123)*.241)
        for k in range(3):
            xx=x+(k-1)*.689
            self.fish((xx,1.228,z),1.159,pi*.532,True)
        for j in range(21):
            k=j%7
            xx=x+(k-3)*.252
            yy=.277+.171*(j//7)+.029*cos(k)
            self.rod((xx,yy,z+.591),(xx,yy,z+.859),.109,POST,'wood',7,True)
            self.disc(xx,yy,z+.867,.084,MAPLE,'wood',8)
        self.lod=MID
        self.box((-2.037,.586,-4.67),(1.978,.989,.949),IVORY,'tile',True)
        self.softbox((-2.037,1.087,-4.67),(2.048,.084,1.023),.029,QUOIN,'marble')
        self.lod=NEAR
        self.platter((-2.281,1.131,-4.667))
        self.crock((-1.477,1.131,-4.669),1.096,SKY)

    def dining(self,x,z,small):
        self.lod=MID
        self.solid((x,.466,z),(1.513,.839,1.046))
        self.softbox((x,.862,z),(1.537,.084,1.041),.027,CHESTNUT,'wood')
        for s in (-1,1):
            for t in (-1,1):self.box((x+.647*s,.436,z+.395*t),(.079,.776,.081),POST,'wood')
        self.softbox((x,.907,z),(1.569,.031,1.067),.012,IVORY,'woven')
        c=MARINE if small else VINO
        q=ground_rect((x,.931,z),1.547,1.052)
        self.finish(q,UP,[(xx,u)for xx,_,u in q],GINGHAM,c)
        self.lod=NEAR
        for s in (-1.,1.):
            xx=x+s*.139;zz=z+s*.997
            self.solid((xx,.441,zz),(.529,.744,.572))
            chair(self,xx,zz,pi if s>0 else .0,int(small))
            self.bowl((xx,.933,z+s*.27),1.029)
            self.goblet((xx+.319*s,.931,z+.159*s),.887)
            self.rod((xx-.241*s,.951,z+s*.143),(xx-.241*s,.951,z+s*.414),.012,STEEL)
            for i in range(9):
                a=x-.781+i*1.562/9;b=a+1.562/9
                pts=[(a,.931,z+s*.541),(b,.931,z+s*.541),
                     (b,.696+.063*cos((i+1)*2.641),z+s*.577),(a,.696+.063*cos(i*2.641),z+s*.577)]
                self.finish(pts,(.0,.0,s),[(xx,-y)for xx,y,qz in pts],GINGHAM,c)
        self.bottle((x-.603,.933,z),.991)
        self.crock((x+.613,.933,z-.051),.717)

    def terrace(self):
        self.chalk(-2.209,6.217,1.358)
        self.barrel(2.459,6.049,.991,True)
        self.lod=NEAR
        self.plant((2.459,.959,6.049),.811,.227,VINE,CLAY,'ee7645')
        self.fluted_pot(6.643,6.087,.893,COBALT,'c03c2d')
        self.fluted_pot(-6.589,6.014,.776,CLAY,'eca335')
        self.bougainvillea((-6.684,.071,5.573),3.689)
        # An enamel fish on a hanging blade, visible when walking along a row.
        with self.frame((7.241,.0,3.602),pi*.5):
            self.lod=MID
            self.rod((-.891,4.763,-.849),(-.891,4.763,.593),.041,IRON)
            self.rod((.891,4.763,-.849),(.891,4.763,.593),.041,IRON)
            self.rod((-.964,4.763,.351),(.964,4.763,.351),.053,IRON)
            for s in (-1,1):
                self.rod((s*.612,4.763,.351),(s*.612,4.326,.351),.023,BRASS)
            self.softbox((.0,4.044,.351),(1.91,.827,.096),.047,MARINE,'steel')
            self.fish((.148,4.037,.39),2.782,.0,False,True)

    def sundries(self):
        self.barrel(5.703,-4.372,1.16,True)
        self.barrel(4.776,-4.367,.984)
        self.barrel(3.842,-4.381,.961)
        self.lod=NEAR
        self.crock((5.698,1.106,-4.311),1.062,IVORY)
        self.bottle((4.749,.947,-4.394))
        self.amphora((3.874,.933,-4.378),.671)
        self.cupboard(2.141,-4.829,2.009)
        self.crate(-5.941,-2.367)
        self.crate(-5.961,-1.589)
        self.bench((-4.699,.081,.819),2.947)
        self.lod=MID
        self.blister(3.531,3.279,-5.317,4.37,.634,.161,MARINE,'wood')
        self.trim((3.531,3.279,-5.272),4.327,.571,.043,.067,BRASS,'steel')
