"""Model the village house kits and bake indexed meshes with Godot 4.8.

  python tools/houses29.py --godot /path/to/godot

The meshes contain no third-party data. Texture bindings live in
scripts/hamlet_houses.gd. Right handed, Y up, positive Z faces the street.
Vertices and UVs are in metres. Far meshes keep the shell and all openings.
Fine joinery and dressing disappear independently beyond walking distance.
"""
import argparse
from pathlib import Path
from struct import pack
from subprocess import run
from tempfile import NamedTemporaryFile
from houses29_mesh import (Model, O, RIGHT, UP, FWD, DARK, BARK, OAK, WASH, SLATE, IRON, BRASS, SNOW,
    BURLAP, SHADOW, GREEN, SCALE, add, sub, mul, dot, cross, length, unit, mid, tint, pair, sin, cos, pi)
from houses29_ring import Ring, OUTPOSTS

ROOT=Path(__file__).resolve().parents[1]
DST=ROOT/'assets/houses29'

# Body half-width and depth, eave height, roof rise, ridge across street,
# hip length at ridge end, eave overhang, wall treatment, window profile,
# storey count, permanent snow cap.
PLAN={
 'hearth':(2.45,1.92,2.56,2.48,False,0.,.49,'logs','shutter',1,True),
 'chalet':(2.53,1.93,4.91,2.08,False,0.,.68,'plaster','alpine',2,False),
 'chalet_ice':(2.51,1.94,4.73,2.39,False,0.,.62,'plaster','alpine',2,True),
 'mill':(2.62,1.91,3.19,2.37,True,.56,.44,'frame','shutter',1,False),
 'machiya':(2.54,1.71,4.78,1.41,True,1.04,.72,'plaster','lattice',2,False),
 'funaya':(2.36,1.81,4.33,1.61,False,0.,.51,'boards','lattice',2,False),
 'granite':(2.5,2.0,3.66,1.95,True,.0,.35,'stone','arch',1,False),
 'fort':(2.42,1.98,3.22,2.11,False,.0,.45,'stone','arch',1,True),
 'cape':(2.51,1.70,3.03,2.13,False,0.,.48,'lap','coast',1,False),
 'air':(2.62,1.98,3.13,1.52,True,.0,.24,'iron','steel',1,False),
 'croft':(2.42,1.92,2.81,2.15,False,.0,.44,'logs','shutter',1,False),
 'watch':(2.41,1.88,3.19,1.97,True,.72,.51,'iron','steel',1,True),
 # Homes of the miller, chart makers and harbour watch. They keep a
 # cottage footprint and share the other houses' materials and LOD.
 'wheat':(2.64,1.973,3.24,2.37,True,.0,.41,'frame','shutter',1,False),
 'astral':(2.48,1.96,3.21,1.363,True,.68,.351,'stone','arch',1,False),
 'aurora':(2.47,1.834,3.04,1.267,True,.619,.417,'lap','coast',1,True),
 'signaler':(2.516,1.927,2.977,1.537,True,.476,.429,'lap','coast',1,False),
}
PLAN.update(OUTPOSTS)
class House(Model,Ring):
    def __init__(self,style,seed):
        super().__init__(style,seed)
        (self.hw,self.hd,self.h,self.rise,self.across,self.hip,
         self.over,self.skin,self.frame,self.storeys,self.ice)=PLAN[style]
        self.floor=2.32 if self.storeys==2 else self.h
        self.east=style in ('machiya','funaya','onsen')
        self.dock=style in ('cape','funaya','riggers','pearl')
        self.offset=.034 if self.skin!='logs' else .115
        self.build()

    def build(self):
        if self.style=='rescue':
            self.camp()
            return
        if self.style=='mani':self.flat_roof()
        else:self.roof()
        for side in range(4):
            x,y,z=mul((sin(side*pi/2),0,cos(side*pi/2)),self.hw if side%2 else self.hd)
            self.set_frame((x,0,z),side*pi/2)
            self.elevation(side,self.hd if side%2 else self.hw)
        self.set_frame()
        self.chimney()
        self.veranda()
        self.dress()
        if self.style in ('hearth','watch','fort','aurora'):
            self.snow_kit()
        if self.style in ('astral','aurora'):
            self.observer()
        elif self.style=='signaler':
            self.signal()
        elif self.style=='wheat':
            self.granary()
        elif self.style in ('mill','granite'):
            self.dormer()
        if self.style in OUTPOSTS:self.local_work()

    def roof(self):
        h=self.h
        W=self.hd if self.across else self.hw
        D=self.hw if self.across else self.hd
        W+=self.over;D+=self.over
        H=self.rise+self.over*self.rise/(W-self.over)
        peak=h+self.rise+.172
        self.set_frame(O,pi/2 if self.across else 0.)
        # The tiled eaves turn upwards. The alpine roofs have a soft
        # bowed edge, against a shallow saltbox profile on the coast.
        east=self.east
        bend=.207 if east else (.131 if self.ice else .052)
        curl=.169 if east else .0
        def q(s,t,u):
            x=s*W*t
            z=(D-self.hip*(1-t))*u
            y=peak-H*t-bend*t*(1.-t)*2.4+curl*t*(abs(u)**4)
            return x,y,z
        cover=.49 if self.style=='hearth' else .336
        def snow(qp):
            x,y,z=qp
            m=cover+.032*sin(z*2.7+x*1.41)+.019*cos(x*4.6-z*4.2)
            # Wind loses fine snow at the ridge and packs it below.
            m+=.064*sin(abs(x)*pi/W)+.024*sin(z*4.5+x*.72)
            return (x,y+m,z)
        def rim(a,b,outer):
            # Rounded, scalloped build-up. The bargeboard and the fascia
            # share the same corner profile to prevent a hairline crack.
            def point(qp,t):
                x,y,z=qp
                radius=.154+.022*sin(x*4.13-z*2.41)+.017*sin(z*5.1+x)
                height=snow(qp)[1]-y
                dx=x/W if abs(x)>W-.001 else outer[0]
                dz=z/D if abs(z)>D-.001 else outer[2]
                h=height*(.462+.538*cos(t))
                lip=radius*sin(t)
                return (x+dx*lip,y+h,z+dz*lip)
            run=length(sub(a,b))/SCALE['snow']
            for t,u in pair(6):
                da=unit(add(mul(outer,sin(pi*t)),mul(UP,cos(pi*t))))
                db=unit(add(mul(outer,sin(pi*u)),mul(UP,cos(pi*u))))
                pts=[point(a,pi*t),point(b,pi*t),point(b,pi*u),point(a,pi*u)]
                self.face(pts,(da,da,db,db),'snow',SNOW,uv=[(0,t*cover),(run,t*cover),(run,u*cover),(0,u*cover)])
        def plane(a,b,c,d,mat,tone,n):
            normal=unit(cross(sub(b,a),sub(d,a)))
            if dot(normal,n)<0:normal=mul(normal,-1)
            # Keep the transverse seams unbroken between curved spans.
            uv=[(v[2]/2.41,(peak-v[1])/H*W*.63) for v in [a,b,c,d]]
            if abs(normal[2])>.61:uv=[(v[0]/2.41,(peak-v[1])/H*W*.63) for v in (a,b,c,d)]
            self.face([a,b,c,d],normal,mat,tone,uv=uv)
        for s in (-1,1):
            mat='roof' if self.skin!='iron' else 'iron'
            tone='8297ab' if east else ('c3bcc4' if self.skin=='stone' else 'bc9b84')
            if self.style in ('astral','cape','riggers'):tone='73969f'
            elif self.style=='pearl':
                mat='oak';tone='f4cd75'
            elif self.style=='apiary':
                mat='boards';tone='c99153'
            elif self.style in ('glassworks','inn_kiln'):tone='827b82'
            elif self.style=='inn_port':tone='8aa9b2'
            elif self.style=='inn_meadow':tone='ba7859'
            elif self.style in ('signaler','wheat'):tone='cc7c58'
            for a,b in pair(6):
                for c,d in pair(10 if east or self.ice else 2):
                    u=2*c-1;v=2*d-1
                    pts=[q(s,a,u),q(s,b,u),q(s,b,v),q(s,a,v)]
                    plane(*pts,mat,tone,UP)
                    # Lay the soffit along the true curved profile so the
                    # turned-up corners are sealed, even at street level.
                    plane(*[add(v,(0,-.154,0)) for v in pts],'boards',DARK,mul(UP,-1))
                    if self.ice:
                        plane(*map(snow,pts),'snow',SNOW,UP)
                    if b==1:
                        self.beam(add(pts[1],(0,-.087,0)),add(pts[2],(0,-.087,0)),.188,.141,'oak',DARK,RIGHT)
                        if self.ice:rim(pts[1],pts[2],mul(RIGHT,s))
                for sign in (-1,1):
                    edge=[q(s,t,sign) for t in (a,b)]
                    for depth in [0.,-.115]:
                        mat='plaster' if self.style=='funaya' and not depth else 'oak'
                        hue='fffdf1' if mat=='plaster' else (DARK if depth else OAK)
                        if self.hip and self.ice and depth==0:continue
                        self.beam(add(edge[0],(0,depth,0)),add(edge[1],(0,depth,0)),.149 if mat=='plaster' else .123,.148,mat,hue)
                    if self.style=='funaya':
                        self.beam(add(edge[0],(0,.087,0)),add(edge[1],(0,.087,0)),.062,.186,'roof','92a2ae')
                    if self.ice and not self.hip:rim(*edge,mul(FWD,sign))
                    if self.hip and s==1:
                        mid0=mid(q(-1,a,sign),q(1,a,sign))
                        mid1=mid(q(-1,b,sign),q(1,b,sign))
                        for side in [-1,1]:
                            p0,p1=q(side,a,sign),q(side,b,sign)
                            verts=[p0,p1,mid1,mid0] if a>0 else [p0,p1,mid1]
                            norm=unit((0,self.hip,sign*H))
                            self.face(verts,norm,mat,tone,axes=(RIGHT,unit(cross(RIGHT,norm))))
                            if self.ice:self.face(list(map(snow,verts)),norm,'snow',SNOW,axes=(RIGHT,unit(cross(RIGHT,norm))))
            if self.hip:
                p=q(1,1,s);p2=q(-1,1,s);pk=q(1,0,s)
                self.beam(add(p,(0,-.09,0)),add(p2,(0,-.09,0)),.166,.117,'oak',DARK)
                self.face([add(v,(0,-.145,0)) for v in (p,p2,pk)],unit((0,-self.hip,-s*H)),'boards',DARK)
                if self.ice:
                    mid1=mid(p,p2)
                    rim(p,mid1,mul(FWD,s));rim(mid1,p2,mul(FWD,s))
            # Carved bargeboards, exposed rafter tails and cast-iron gutters.
            self.fine=True
            for j in range(-5,6):
                path=[add(q(s,t,j/5.),(0,-.18,0)) for t in (.68,1.)]
                self.beam(*path,.122,.101,'oak',BARK)
            if not self.ice:
                for j in range(-4,5):
                    x0=(j-.5)*.21;x1=(j+.5)*.21
                    pts=[add(q(s,1.,t),(s*.073,-.127,0)) for t in (x0,x1)]
                    self.pipe(*pts,.057,'iron',SLATE,8,cap=False)
                    self.pipe(add(pts[0],(0,0,-.02)),add(pts[0],(0,0,.02)),.063,'iron',IRON,8,cap=False)
                join=q(s,1.,.745)
                foot=(s*(W-self.over+.084),.28,join[2])
                y1=join[1]-.13
                track=[(join[0]+s*.073,y1,join[2]),(join[0]+s*.073,y1-.138,join[2]),
                       (foot[0],y1-.524,foot[2]),foot,add(foot,(s*.148,-.159,0))]
                for v0,v1 in zip(track,track[1:]):
                    self.pipe(v0,v1,.045,'iron',SLATE,9,cap=False)
                for y in [.54,1.91]:
                    self.pipe((foot[0],y,foot[2]),(foot[0],y+.075,foot[2]),.056,'iron',IRON)
            else:
                for j in range(-8,9):
                    if self.rng.random()<.23:continue
                    tip=add(q(s,1.,j*.113),(0,-.18,0))
                    self.pipe(tip,add(tip,(0,-self.rng.uniform(.045,.26),0)),.029,'snow','b9d4e4',5,.003)
            self.fine=False
        ridge=D-self.hip
        if not self.ice:self.pipe((0,peak+.029,-ridge-.084),(0,peak+.029,ridge+.084),.141 if east else .091,'roof',SLATE,10)
        if east:
            for s in (-1,1):
                for j in range(3):
                    self.block((0,peak+.149+.087*j,s*(ridge-.125)),(.239-.046*j,.088,.52-.06*j),'roof','a2abb3')
            self.fine=True
            for s in (-1,1):
                for j in range(-16,17):
                    u=j*.06
                    for a,b in pair(4):
                        self.pipe(add(q(s,a,u),(0,.018,0)),add(q(s,b,u),(0,.018,0)),.043,'roof','c2ced3',6,cap=False)
            self.fine=False
        self.set_frame()


    def elevation(self,side,half):
        front=side==0
        is_end=(side%2==0)!=self.across
        wall_colour={'stone':'f2e5ce','logs':'aa794f','plaster':'f3e5cc','lap':'fffbec','boards':'a57558',
                     'frame':'fff1df','iron':'bdc5ba'}[self.skin]
        wall_mat={'logs':'boards','lap':'paint','frame':'plaster'}.get(self.skin,self.skin)
        if self.style in ('signaler','mani'):wall_mat='plaster'
        if self.style=='glassworks':wall_colour='77665f'
        elif self.style=='mani':wall_colour='fffaec'
        elif self.style=='apiary':wall_colour='d08e64'
        elif self.style=='riggers':wall_colour='b3c1cb'
        elif self.style=='onsen':wall_colour='e3e5d8'
        def fill(x1,x2,y1,y2):
            if x2<=x1 or y2<=y1:return
            self.plane((x1,y1,0),(x2,y1,0),(x2,y2,0),(x1,y2,0),FWD,wall_mat,wall_colour)
            self.fine=True
            if self.skin=='logs':
                low=int((y1+.1)/.214)
                high=int(y2/.214)
                for j in range(low,high):
                    y=.111+j*.214
                    end=.18+.048*sin(j*2.814+side)
                    ext1=-end if x1<=-half+.001 else .0
                    ext2=end if x2>=half-.001 else .0
                    ink=tint(BARK if self.style=='hearth' else OAK,.917+.115*sin(j*7.76))
                    self.pipe((x1+ext1,y,0),(x2+ext2,y,.0),.114,'oak',ink,9)
                    for xx,d in ((x1+ext1,-1),(x2+ext2,1)):
                        if abs(xx)>half:
                            self.pipe((xx,y,0),(xx+d*.006,y,0),.09,'oak',OAK,8)
            elif self.skin=='lap':
                for j in range(int((y1+.12)/.169),int(y2/.169)):
                    y=.027+j*.169
                    self.beam((x1,y,.012),(x2,y,.012),.029,.024,wall_mat,'dbd6be')
            elif self.skin=='iron':
                for j in range(int((x1+half+.085)/.174),int((x2+half)/.174)):
                    x=-half+.075+j*.174
                    self.block((x,(y1+y2)*.5,.023),(.034,y2-y1,.046),'iron','998977')
            self.fine=False
        if is_end and self.style!='mani':
            # Clipped ridge where the two end slopes meet.
            raised=self.rise+.094
            flat=0
            if self.hip>self.over:
                flat=half+self.over-(half+self.over)*self.over/self.hip
                raised-=self.rise*flat/half
            if flat>0:
                self.plane((-half,self.h,0),(-flat,self.h+raised,0),(flat,self.h+raised,0),(half,self.h,0),FWD,wall_mat,wall_colour)
            else:
                self.face([(-half,self.h,0),(0,self.h+raised,0),(half,self.h,0)],FWD,wall_mat,wall_colour)
            self.block((0,self.h-.048,.045),(half*2,.181,.147),'oak',DARK)
            if raised>1.05 and not self.hip:
                self.block((0,self.h+.38,.073),(.78,.67,.105),'oak',SHADOW)
                if self.east:
                    for j in range(-4,5):
                        self.block((j*.091,self.h+.38,.152),(.038,.671,.063),'oak',OAK)
                else:
                    for j in range(5):
                        self.block((0,self.h+.117+j*.129,.157),(.733,.061,.062),'paint',WASH)
                for s in (-1,1):
                    self.beam((s*(half-.22),self.h,.147),(s*.42,self.h+.793,.147),.11,.079,'oak',BARK)
                    self.beam((s*.431,self.h,.157),(s*.431,self.h+.81,.157),.078,.084,'oak',DARK)
            if self.style=='air':
                for j in range(-3,4):
                    self.block((.192*j,self.h+.38,.156),(.078,.68,.052),'iron',SLATE)
        if self.skin!='logs':
            for s in [-1,1]:
                self.block((s*(half-.036),self.h*.5,.027),(.138,self.h,.129),'oak',DARK if self.skin!='lap' else WASH)
        # Divide each wall into actual openings with returns. Nothing
        # behind a window is a coplanar solid wall.
        for j in range(self.storeys):
            bottom=j*self.floor
            top=self.h if j==self.storeys-1 else self.floor
            openings=[]
            if front and j==0:
                if self.style=='funaya':
                    self.boathouse(half,fill)
                    continue
                if self.east:
                    openings.append((-.89,0,1.34,2.101,'slide'))
                    openings.append((1.032,.525,1.958,1.41,'screen'))
                elif self.style=='air':
                    openings.extend([(-1.284,0,1.922,2.468,'slide'),(1.155,.923,1.529,1.287,'pane')])
                else:
                    offset=.132 if self.style in ['chalet','granite'] else 0.
                    openings.append((offset,.0,1.032,2.114,'door'))
                    for s in [-1,1]:
                        if self.style=='hearth':
                            openings.append((s*half*.616,1.019,.851,.978,'pane'))
                        else:
                            openings.append((s*half*.603,.872,1.01,1.204,'pane'))
            elif front and self.east:
                for s in [-1,1]:
                    openings.append((s*half*.456,bottom+.42,half*.85,1.353,'screen'))
            elif front and j:
                openings.extend([(-1.56,bottom+.699,1.08,1.252,'pane'),(0,bottom,1.072,2.018,'glassdoor'),(1.56,bottom+.699,1.08,1.252,'pane')])
            else:
                centres=[.0] if half<2.15 else [-1.038,1.038]
                if self.style=='hearth':centres=[] if side==2 else [.371 if side==1 else -.351]
                for x in centres:
                    if self.style=='hearth':openings.append((x,bottom+1.,.957,.989,'pane'))
                    elif self.east:
                        openings.append((x,bottom+.587,1.178 if len(centres)>1 else 1.621,1.124,'screen'))
                    else:openings.append((x,bottom+.809,1.211 if len(centres)>1 else 1.623,1.204,'screen' if self.east else 'pane'))
            cursor=-half
            for x,y,width,height,kind in sorted(openings):
                x1=x-width*.5;x2=x+width*.5
                fill(cursor,x1,bottom,top)
                fill(x1,x2,bottom,y)
                fill(x1,x2,y+height,top)
                if kind in ['door','slide','glassdoor']:
                    self.door(x,y,width,height,kind)
                else:
                    self.window(x,y,width,height,front,kind)
                cursor=x2
            fill(cursor,half,bottom,top)
            if j:self.block((0,bottom,.057),(half*2,.169,.168),'oak',DARK)
        if self.skin=='frame':
            studs=[-.811,.811] if front else ([-1.737,.0,1.737] if half>2.1 else [-1.027,1.027])
            for x in studs:
                self.block((x,self.h*.5,.053),(.129,self.h,.147),'oak',DARK)
            for s in [-1,1]:
                self.beam((s*(half-.073),self.h-.948,.081),(s*(half-.978),self.h-.17,.081),.131,.126,'oak',DARK)
                self.beam((s*(half-.073),.189,.081),(s*(half-.718),.73,.081),.124,.126,'oak',DARK)
        if self.skin=='stone':
            self.fine=True
            for s in [-1,1]:
                for j in range(int(self.h/.32)):
                    wid=.304 if (j+side)%2 else .172
                    self.block((s*(half-wid*.5),j*.32+.16,.041),(wid,.302,.108),'stone','f6dcb3')
            self.fine=False
        if not (front and self.style=='funaya'):
            self.block((0,.106,.022),(2*half,.188,.142),'stone' if self.skin=='stone' else 'oak',BARK)

    def door(self,x,y,width,height,kind):
        t=self.offset
        mid_y=y+height*.5
        east=self.east or kind=='slide'
        tone='boards' if east else 'paint'
        self.block((x,mid_y,0),(width,height,.129),tone,'cda57d' if east else WASH)
        for s in [-1,1]:
            self.block((x+s*width*.5,mid_y,t-.052),(.136,height,.323),'oak',DARK)
        self.block((x,y+height,t),(width+.339,.168,.258),'oak',BARK)
        self.block((x,y+.047,t+.044),(width+.334,.094,.391),'stone','d4b794')
        if self.skin=='stone' and self.style!='mani':
            self.arch((x,y+height-.075,.091),width*.57,.211,.234,'stone','d2b182')
            for s in (-1,1):
                for j in range(6):
                    self.block((x+s*(width*.5+.112),y+.17+j*.334,.091),(.206,.316,.193),'stone',tint('efcd9f',.82+.11*sin(j)))
        if kind=='glassdoor' or east:
            self.block((x,mid_y+.223,.072),(width-.162,height*.581,.019),'shoji',WASH)
            for j in range(-3,4):
                self.block((x+j*(width-.17)/6,mid_y+.223,.1),(.033,height*.61,.053),'oak',BARK)
            for j in range(-2,3):
                self.block((x,mid_y+.223+j*.293,.103),(width-.129,.037,.05),'oak',DARK)
        self.fine=True
        if not east and kind!='glassdoor':
            for j in range(6):
                self.block((x+(j-2.5)*(width-.111)/6.,mid_y,.078),((width-.135)/6,height-.079,.039),tone,tint(WASH,.91+.059*sin(j*5)))
            for yy in [.314,.87,1.812]:
                self.block((x,yy,.124),(width-.145,.128,.066),tone,'d2c3a8')
            for yy in [.39,1.79]:
                self.block((x-width*.32,yy,t+.131),(.408,.046,.041),'iron',IRON)
                for xx in [.0,.101,.216]:
                    self.pipe((x-width*.492+xx,yy,t+.13),(x-width*.492+xx,yy,t+.169),.014,'iron',SLATE,6)
        right=x+width*.371
        self.block((right,mid_y,.144),(.073,.261,.039),'iron',IRON)
        self.pipe((right,mid_y,.164),(right,mid_y,.217),.029,'copper',BRASS)
        self.pipe((right,mid_y,.217),(right-.138,mid_y,.217),.023,'copper',BRASS)
        self.fine=False

    def window(self,x,y,w,h,front,kind):
        t=self.offset
        u=x-w*.5;v=x+w*.5
        centre=y+h*.5
        stone=self.skin=='stone' and self.style!='mani'
        east=kind=='screen'
        sides='paint' if not self.east else 'oak'
        casing=WASH if not self.east else OAK
        # Tiny rooms have real depth. Mullions cast shadows into them.
        d=.485 if front else .312
        for s in (-1,1):
            self.block((x+s*w*.5,centre,-d*.5+t*.5),(.105,h+.13,d+t+.17),'oak',DARK)
            self.block((x,centre+s*h*.5,-d*.5+t*.5),(w,.096,d+t+.17),'oak',BARK)
        self.block((x,y-.078,t+.071),(w+.302,.11,.311),'stone' if stone else 'oak',OAK)
        glow=self.rng.choice(['f2b065','df9561','ffcd8a','f5c878'])
        if self.style=='aurora':glow='ef5c3d' # Preserve dark adaptation at the polar camp.
        self.block((x,centre,-d),(w+.03,h+.04,.042),'room',glow)
        self.block((x,y+h+.067,t+.021),(w+.195,.113,.204),sides,casing)
        if stone:self.arch((x,y+h,.061),w*.566,.153,.171,'stone','c7b693')
        if not east:
            self.block((x,centre,t+.024),(.062,h,.073),sides,casing)
            self.block((x,centre+.124,t+.024),(w,.056,.067),sides,casing)
        else:
            if front:
                # One sliding screen drawn back to reveal a counter and a
                # lamp set deep behind the lattice, with a paper half-screen.
                s=-1 if x<0 else 1
                self.block((x+s*w*.246,centre,-.111),(w*.493,h-.03,.029),'shoji',self.rng.choice(['f6d8ab','fff2c1','f0d4a8']))
                self.block((x,centre,-.065),(.049,h-.011,.054),'oak',BARK)
            else:
                self.block((x,centre,-.076),(w-.034,h-.02,.029),'shoji',self.rng.choice(['d8b078','f2d3a1','d6ac82']))

            for i in range(1,5):
                self.block((u+i*w/5,centre,t+.034),(.036,h,.073),'oak',DARK)
            for i in range(1,4):
                self.block((x,y+i*h/4,t+.035),(w,.039,.074),'oak',DARK)
        self.fine=True
        for s in (-1,1):
            self.block((x+s*w*.5,centre,t+.091),(.093,h+.111,.069),sides,casing)
        if east and front:
            self.shelf(x-(1 if x>0 else -1)*w*.249,y,w*.476,d)
            for i in (1,3,5,7,9):
                self.block((u+i*w/10.,centre+.369*h,t+.02),(.018,h*.247,.037),'oak',OAK)
            self.plane((u,y,t),(v,y,t),(v,y+h,t),(u,y+h,t),FWD,'glass','bfcad6')
        if not east:
            for s in (-1,1):
                self.block((x+s*w*.24,centre,t+.026),(.025,h,.038),sides,WASH)
            self.block((x,centre-.24,t+.036),(w,.03,.048),sides,WASH)
            self.curtain(x,y,w,h,d)
            if front:self.shelf(x,y,w,d)
            if self.frame in ('shutter','alpine','coast') and front:
                for s in (-1,1):
                    px=x+s*(w*.5+.218)
                    self.block((px,centre,t+.058),(.294,h+.095,.061),'paint','d9ceac')
                    for j in range(8):
                        self.block((px,y+(j+.5)*h/8,t+.095),(.24,h*.088,.056),'paint',tint(WASH,.74+.04*(j%3)))
                    for j in (-1,1):
                        self.block((px,centre+j*h*.373,t+.13),(.289,.046,.027),'iron',IRON)
            if self.ice:
                self.beam((u-.124,y+.011,t+.199),(v+.124,y+.011,t+.197),.086,.145,'snow',SNOW)
            self.plane((u,y,t),(v,y,t),(v,y+h,t),(u,y+h,t),FWD,'glass','9fb7c0')
        self.fine=False

    def curtain(self,x,y,w,h,depth):
        for s in (-1,1):
            shoulder=self.rng.uniform(.22,.36)
            def at(u,v):
                width=w*shoulder*(1-.54*sin(v*pi))
                return (x+s*(w*.5-width*u),y+h*v,-depth*.326+.031*cos(u*pi*6+v*.35))
            for u0,u1 in pair(8):
                for v0,v1 in pair(3):
                    a,b,c,d=at(u0,v0),at(u1,v0),at(u1,v1),at(u0,v1)
                    normal=unit(cross(sub(b,a),sub(d,a)))
                    if normal[2]<0:normal=mul(normal,-1)
                    self.plane(a,b,c,d,normal,'soft',tint(BURLAP,.83+.14*cos((u1+u0)*3*pi)))

    def shelf(self,x,y,w,depth):
        z=-depth*.634
        if self.rng.random()<.63:
            for j in range(4):
                h=self.rng.uniform(.175,.296)
                self.block((x-.311+w*.061*j,y+.021+h*.5,z),(w*.054,h,.106),'oak',self.rng.choice([DARK,'86311f',BARK,GREEN]))
        else:
            self.lathe((x-.2,y+.04,z),[(0,.071),(.159,.09),(.176,.069)],'ceramic','813c29',8)
        self.pipe((x+.188,y+.053,z),(x+.188,y+.379,z),.016,'copper',BRASS,6)
        self.lathe((x+.188,y+.332,z),[(0,.117),(.15,.061)],'bulb','ffc473',9)

    def boathouse(self,half,fill):
        w=half-.383
        fill(-half,-w,0,self.floor)
        fill(w,half,0,self.floor)
        self.block((0,self.floor-.131,.0),(2*w,.264,.229),'oak',DARK)
        self.block((0,1.091,-1.432),(2*w,2.181,.133),'boards',SHADOW)
        for side in (-1,1):
            self.block((side*w,1.071,-.72),(.179,2.142,1.541),'boards',DARK)
        # A clinker-built skiff under repair, cradled broadside on trestles.
        # Sheer, flare and freeboard all change from transom to stem.
        self.block((0,.013,-.614),(w*2+.031,.049,1.61),'oak','dca575')
        for x in (-.921,.857):
            self.block((x,.124,-.455),(.128,.166,1.278),'oak',OAK)
            for s in (-1,1):
                self.beam((x,.178,-.471+s*.138),(x,.479,-.471+s*.531),.083,.115,'oak',BARK,RIGHT)
        def hull(t,u,s):
            x=(t-.5)*(2.943+.631*u)
            y=.204+.579*u+.146*(2*t-1)**2+.17*t**6
            z=-.462+s*(.173+.429*u)*(1.-.584*(1-t)**3-t**3)
            return (x,y,z)
        for s in (-1,1):
            for i in range(5):
                v0=i*.2
                v1=v0+.2
                # Coppered waterline, bleached strakes, indigo rubbing rail.
                tone=['c88158','986047','e8dfcc','f4e3c8','3f7184'][i]
                for a,b in pair(9):
                    q=[hull(t,u,s) for t,u in ((a,v0),(b,v0),(b,v1),(a,v1))]
                    n=unit(cross(sub(q[1],q[0]),sub(q[-1],q[0])))
                    if n[2]*s<0:n=mul(n,-1)
                    self.face(q,n,'ceramic' if i in (0,4) else 'plaster',tone,axes=(RIGHT,UP))
                    self.face(q,mul(n,-1),'oak',OAK,axes=(RIGHT,UP))
                    if i==4:
                        self.pipe(q[2],q[3],.037,'oak',OAK,6,cap=False)
                    elif s==1:
                        self.fine=True
                        self.pipe(q[2],q[3],.009,'oak','e5d6ac',5,cap=False)
                        self.fine=False
        self.beam(hull(1.,0.,1),hull(1.,1.,1),.083,.071,'oak',BARK)
        self.face([hull(0,0,-1),hull(0,0,1),hull(0,1,1),hull(0,1,-1)],(-1.,0,0),'oak',OAK)
        self.beam(hull(.0,.0,1),hull(1.,.0,1),.075,.086,'oak',BARK)
        for a in [.251,.46,.673]:
            self.beam(hull(a,.842,-1),hull(a,.842,1),.039,.176,'oak',OAK,RIGHT)
        self.fine=True
        # Drawn up from the water with a pair of block and tackle slings.
        # Tie-off line follows a catenary beneath the rafters.
        for x in (-1.224,1.093):
            for s in (-1,1):
                self.pipe((x,2.223,-.462),(x,.923,-.462+s*.503),.013,'oak',OAK,5)
            self.pipe((x,1.854,-.53),(x,1.854,-.391),.078,'copper',BRASS,9)
        for j in range(2):
            y=1.359+j*.247
            self.pipe((-1.423,y+.164,-1.303),(1.003,y-.124,-1.303),.029,'oak',OAK,8)
            self.beam((.901,y-.111,-1.303),(1.437,y-.178,-1.303),.128,.043,'oak',WASH)
        for a,b in pair(14):
            def cord(t):
                return (-w+2*w*t,2.137-.348*sin(t*pi),.157-.052*sin(t*pi))
            self.pipe(cord(a),cord(b),.011,'oak','d7b16f',5,cap=False)
            if a>0:
                p=cord(a)
                self.pipe(p,add(p,(0,-.156,0)),.006,'oak',OAK,4)
                self.lathe(add(p,(0,-.121,0)),[(-.071,.026),(-.036,.057),(.044,.054),(.079,.022)],
                           'ceramic','c74a27' if int(round(a*14))%3==0 else 'd4d3ba',7)
        self.fine=False

    def noren(self,z):
        # Hemp door curtain hanging from a long bamboo rod. The panels
        # overlap slightly at the tabs and flare apart at the lower edge.
        x=-.89
        self.pipe((x-.932,2.113,z+.238),(x+.932,2.113,z+.238),.019,'oak',OAK,8)
        self.fine=True
        for j in range(5):
            cx=x+(j-2)*.312
            def cloth(u,v):
                px=cx+(u-.5)*(.301-.031*v)+.01*sin(v*7+j)
                py=2.117-v*(.446+.021*sin(j+u*2.6))
                pz=z+.244+.025*cos(u*2*pi+v*4+j)+.029*v
                return (px,py,pz)
            for u0,u1 in pair(6):
                for v0,v1 in [(0.,.846),(.846,.887),(.887,1.)]:
                    q=[cloth(u0,v0),cloth(u1,v0),cloth(u1,v1),cloth(u0,v1)]
                    n=unit(cross(sub(q[3],q[0]),sub(q[1],q[0])))
                    self.face(q,n,'leaf','e4ca9a' if v0==.846 else ('993627' if self.style=='onsen' else '244662'),axes=(RIGHT,UP))
            center=add(cloth(.5,.413),(0,0,.053))
            for a,b in pair(13):
                p=[add(center,(.071*cos(t*2*pi),.071*sin(t*2*pi),0)) for t in (a,b)]
                self.beam(*p,.011,.006,'ceramic','f4e5b9')
            self.pipe(add(center,(0,0,-.01)),add(center,(0,0,.006)),.021,'ceramic','e4ca9a',8)
        self.fine=False

    def chimney(self):
        self.smoke=None
        if self.east or self.style in ('air','astral','aurora','mani','pearl','riggers','glassworks'):return
        s=-1 if self.dock else 1
        x,z=(s*1.274,-.426) if self.across else (s*.847,-.812)
        if self.style=='signaler':x=-1.539
        high=self.h+self.rise+.644
        if self.ice:high+=.304
        if self.skin in ['logs','iron']:
            self.pipe((x,self.h+.53,z),(x,high,z),.094,'iron',IRON,12)
            foot=self.h+self.rise+.157-self.rise*abs(z/self.hd if self.across else x/self.hw)
            if self.ice:foot+=.479 if self.style=='hearth' else .319
            self.pipe((x,foot-.342,z),(x,foot+.133,z),.199,'iron',IRON,10,.117)
            self.pipe((x,high-.21,z),(x,high-.14,z),.108,'iron','8e7965',12)
            self.pipe((x,high-.077,z),(x,high,z),.165,'iron',IRON,12)
            high+=.035
        else:
            body=(self.h+high)*.5
            self.block((x,body,z),(.476,high-self.h,.528),'brick','c8916f')
            self.block((x,high-.263,z),(.522,.073,.562),'brick',OAK)
            self.block((x,high,z),(.598,.147,.643),'stone','bea991')
            self.lathe((x,high+.043,z),[(0,.174),(.207,.147),(.249,.172),(.278,.169)],'ceramic','aa5737',11)
            high+=.324
        self.smoke=(x,high,z)

    def veranda(self):
        z=self.hd
        half=self.hw
        x=-.89 if self.east else (-1.284 if self.style=='air' else (.132 if self.style in ('chalet','granite') else 0.))
        # Full balconies for alpine houses, narrow latticed galleries above
        # a Japanese street, pared-down braces and a canopy on the cabins.
        balcony=self.storeys>1
        span=half+.072 if self.east or balcony else (.914 if not self.dock else half)
        cx=0 if self.east or balcony or self.dock else x
        top=self.floor+.053 if balcony else 2.479
        reach=.843 if balcony and not self.east else (.643 if self.east else .736)
        if balcony:
            self.block((0,top-.103,z+reach*.5),(2*span,.148,reach),'oak',BARK)
            for yy in [.182,.913]:
                self.block((0,top+yy,z+reach),(2*span,.062,.083),'oak',OAK if yy>.9 else DARK)
            for s in (-1,1):
                for yy in [.182,.913]:
                    self.block((s*(span-.082),top+yy,z+reach*.5),(.079,.062,reach),'oak',BARK)
                self.block((s*(span-.082),top+.492,z+reach),(.126,1.079,.129),'oak',DARK)
            count=35 if self.east else 24
            self.fine=True
            for i in range(1,count):
                xx=-span+.137+i*(2*span-.274)/count
                if self.east:
                    self.block((xx,top+.54,z+reach),(.041,.682,.058),'oak',OAK)
                else:
                    # Pinched central details echo a shaped larch baluster.
                    for t,y,h in [(.112,.271,.21),(.068,.538,.347),(.112,.814,.213)]:
                        self.block((xx,top+y,z+reach),(t,h,.063),'oak',BARK)
            self.fine=False
            self.drying(top,z+reach)
            if not self.east:
                for s in (-1,1):
                    self.flowers((s*1.318,top+.573,z+reach+.143))
            else:
                # A shallow tiled rain lip over the lower shopfront.
                for a,b in pair(14):
                    left=span*(2*a-1)
                    right=span*(2*b-1)
                    self.beam((left,top+.033,z+reach-.089),(left,top-.141,z+reach+.24),.073,.11,'roof',SLATE,RIGHT)
                    self.beam(((left+right)*.5,top+.053,z+reach-.115),((left+right)*.5,top-.127,z+reach+.229),
                              .052,right-left,'roof','a6b8c8',RIGHT)
                self.beam((span,top-.119,z+reach+.217),(-span,top-.119,z+reach+.217),.057,.06,'plaster','ece9cd')
        else:
            rise=.142 if self.dock else .216
            self.beam((cx,top,z),(cx,top-rise,z+reach),.091,span*2,
                      'roof' if self.skin!='iron' else 'iron',SLATE,RIGHT)
            if self.ice:
                self.beam((cx,top+.138,z),(cx,top+.131-rise,z+reach),.192,span*2+.048,'snow',SNOW,RIGHT)
        self.block((cx,top-(.152 if balcony else .226),z+reach),(2*span+.113,.136,.119),'oak',DARK)
        for j in range(7 if balcony or self.dock else 2):
            t=(j/(6 if balcony or self.dock else 1)-.5)*1.783
            xx=cx+t*span
            self.block((xx,top-.206,z+reach*.456),(.087,.119,reach+.142),'oak',DARK)
            self.beam((xx,top-.669,z+.026),(xx,top-.277,z+reach*.79),.084,.078,'oak',OAK,RIGHT)
        if self.dock or self.east:
            for s in (-1,1):
                self.block((s*(span-.117),top*.5,z+reach-.064),(.148,top,.156),'oak',DARK)
                self.block((s*(span-.117),.186,z+reach-.064),(.227,.373,.243),'stone','ad9581')
        self.set_frame()
        self.door_pos=(0 if self.style=='funaya' else x,0,z)
        self.sconce((half-.191 if self.east else x+.79,1.927,z+.248))
        if self.style in ('machiya','onsen'):
            self.noren(z)
            for s in [-1,1]:
                p=(s*1.796,1.593,z+.481)
                self.pipe(add(p,(0,.337,0)),add(p,(0,.842,0)),.022,'iron',IRON,6)
                self.lathe(p,[(-.304,.116),(-.169,.184),(.148,.187),(.292,.13)],'bulb','f5a75b',14)
                for y in [-.32,.288]:
                    self.pipe(add(p,(0,y,0)),add(p,(0,y+.05,0)),.139,'oak',DARK)
                self.fine=True
                for j in range(-3,4):
                    self.pipe(add(p,(0,j*.047,0)),add(p,(0,j*.047+.012,0)),.19,'oak','974737',14,cap=False)
                self.fine=False
        self.cleared=reach
        self.porch=(cx,top-.111 if balcony else top-.18,span)

    def sconce(self,p):
        self.lamp_pos=p
        self.block(add(p,(0,.17,-.126)),(.129,.216,.331),'iron',IRON)
        self.lathe(p,[(-.135,.073),(-.119,.09),(.105,.113),(.126,.119)],'bulb','ffc977',8)
        self.lathe(p,[(.127,.153),(.184,.075),(.204,.047)],'copper',BRASS,9)
        self.pipe(add(p,(0,-.163,0)),add(p,(0,-.128,0)),.093,'copper',BRASS,8)
        self.fine=True
        for i in range(5):
            a=2*pi*i/5
            self.pipe(add(p,(.092*cos(a),-.149,.092*sin(a))),add(p,(.116*cos(a),.136,.116*sin(a))),.0086,'copper',BRASS,5)
        self.fine=False

    def flowers(self,p):
        self.block(p,(1.071,.189,.239),'paint','e3c5a2')
        self.fine=True
        self.block(add(p,(0,.103,0)),(1.151,.056,.276),'oak',BARK)
        if self.ice:
            self.pipe(add(p,(-.525,.116,.011)),add(p,(.526,.116,.014)),.117,'snow',SNOW,9)
            for i in range(6):
                x=(i-2.5)*.156
                tip=add(p,(x+.019,.319+.035*sin(i*2),.019))
                self.pipe(add(p,(x,.141,.021)),tip,.01,'oak',OAK,5,cap=False)
                for j in range(3):
                    for side in (-1,1):
                        a=add(tip,(0,-j*.037,0))
                        b=add(a,(side*.073,-.031,.04))
                        self.face([a,add(b,(-.012,.014,.007)),b,add(b,(.018,-.013,.004))],FWD,'leaf','578067')
            self.fine=False
            return
        for i in range(15):
            x=(i-7)*.069
            q=add(p,(x,.095,.073))
            h=self.rng.uniform(.09,.257)
            for j in range(4):
                a=self.rng.random()*pi*2
                tip=add(q,(cos(a)*.08,h*self.rng.uniform(.28,.92),sin(a)*.142))
                self.face([q,add(tip,(.044,0,.021)),tip,add(tip,(-.028,-.015,.053))],(.0,.62,.79),'leaf',self.rng.choice(['73752d','91a43f','3e6035']))
            tip=add(q,(0,h,.013))
            self.pipe(q,tip,.006,'leaf','4b6834',4,cap=False)
            colour=self.rng.choice(['dc3051','e87253','e2433d','f3b9a8'])
            for s in range(5):
                a=s*pi*.4
                k=add(tip,(cos(a)*.055,sin(a)*.044,.023))
                self.face([tip,add(k,(.016,.015,.0)),k,add(k,(-.014,-.023,.0))],FWD,'leaf',colour)
        self.fine=False

    def granary(self):
        self.dormer(True)
        # A removable jib, two pulley blocks and knotted hoisting rope.
        x=.039
        z=self.hd+.991
        self.block((x,4.873,z-.539),(.134,.169,1.297),'oak',DARK)
        for s in (-1,1):
            self.beam((s*.497,4.432,z-.681),(x,4.811,z-.116),.093,.094,'oak',OAK)
            self.block((x+s*.084,4.699,z),(.046,.28,.268),'iron',IRON)
        self.pipe((x-.119,4.594,z),(x+.119,4.594,z),.128,'iron','a78447',14)
        self.pipe((x-.149,4.594,z),(x+.149,4.594,z),.039,'copper',BRASS,8)
        self.pipe((x,4.597,z+.118),(x,3.496,z+.118),.016,'oak','e6cb85',7)
        self.pipe((x,4.592,z-.113),(x-.544,3.357,z-.418),.014,'oak','e6cb85',7)
        self.lathe((x,3.393,z+.118),[(0,.058),(.086,.084),(.173,.059)],'iron',SLATE)
        self.arch((x,3.342,z+.118),.068,.029,.034,'copper',BRASS,8,.5*pi,2*pi)
        # Sacks on the sheltered ledge; split staves of a flour keg.
        self.fine=True
        for i in range(3):
            p=(-2.049+i*.353,.036,self.hd+.332+(i%2)*.097)
            scale=.83+.084*i
            self.lathe(p,[(y*scale,r) for y,r in [(0,.162),(.114,.183),(.373,.162),(.496,.092),(.517,.038),(.563,.092)]],
                       'plaster','dcc597',11)
            self.pipe(add(p,(0,.497*scale,0)),add(p,(0,.523*scale,0)),.067,'oak',BARK,7)
            self.pipe(add(p,(0,.156*scale,0)),add(p,(0,.203*scale,0)),.185,'ceramic','985641',11,cap=False)
        self.block((-1.675,.023,self.hd+.366),(1.283,.072,.676),'oak',BARK)
        p=(1.794,.015,self.hd+.365)
        self.lathe(p,[(0,.273),(.329,.313),(.708,.262)],'oak',OAK,14)
        for r,y in [(.289,.059),(.318,.302),(.282,.611)]:
            self.pipe(add(p,(0,y,0)),add(p,(0,y+.061,0)),r,'iron',IRON,14,cap=False)
        self.fine=False

    def dormer(self,loft=False):
        # A cross gable with cheek walls set down through the main roof.
        # One clipped opening gives the roof a different skyline from all
        # sides and leaves the roof drainage either side of the cheeks.
        stone=self.style=='granite'
        cx=0. if loft else (-.828 if stone else .714)
        face=self.hd+.397 if loft else 1.318
        peak=self.h+self.rise-(.224 if loft else .071)
        top=peak-(.683 if loft else .49)
        base=2.766 if loft else self.h+self.rise*(1.-face/self.hd)+.07
        width=1.013 if loft else .663
        reach=face+.164
        mat='boards' if loft else ('stone' if stone else 'plaster')
        c='e0b686' if loft else 'efe0c5'
        self.set_frame((cx,0,face))
        self.block((0,(base+top)*.5,-.057),(2*width,top-base,.129),mat,c)
        self.face([(-width,top,0),(0,peak,0),(width,top,0)],FWD,mat,c)
        self.block((0,base+.051,.056),(2*width+.151,.151,.274),'oak',BARK)
        for s in (-1,1):
            self.block((s*(width-.038),(base+top)*.5,.049),(.136,top-base+.118,.146),'oak',DARK)
            self.plane((s*width,base,-reach),(s*width,top,-reach),(s*width,top,0),(s*width,base,0),mul(RIGHT,s),mat,c)
            outer=(s*(width+.127),top-.018,.18)
            inner=(0.,peak+.127,.18)
            a=add(outer,(0,0,-reach));b=add(inner,(0,0,-reach))
            n=unit((s*(peak-top+.127),width+.127,0.))
            self.face([a,b,inner,outer],n,'roof','b3755e' if loft else '9caab6',axes=(FWD,unit(sub(inner,outer))))
            self.face([a,b,inner,outer],mul(n,-1),'oak',BARK,axes=(FWD,unit(sub(inner,outer))))
            self.beam(inner,outer,.142,.148,'oak',OAK)
            self.beam(outer,a,.119,.089,'oak',DARK)
            self.beam((0,peak-.058,.044),(s*width,top-.104,.044),.113,.135,'oak',DARK)
        self.pipe((0,peak+.152,-reach),(0,peak+.152,.224),.077,'roof',SLATE,9)
        self.block((0,top-.063,.058),(2*width,.129,.121),'oak',BARK)
        if loft:
            for s in (-1,1):
                x=s*.344
                self.block((x,3.672,.095),(.657,1.471,.087),'paint','d1b894')
                self.beam((s*.097,3.077,.198),(s*.621,4.373,.198),.106,.072,'oak',DARK)
                for y in (3.065,4.361):
                    self.block((x,y,.152),(.642,.116,.078),'oak',OAK)
                    self.block((s*.526,y,.203),(.32,.057,.046),'iron',IRON)
                self.block((s*.751,3.687,.098),(.091,1.591,.104),'oak',DARK)
                self.beam((s*.771,2.269,-.38),(s*.771,2.77,.083),.096,.113,'oak',BARK,RIGHT)
        else:
            mid=(base+top)*.5
            ht=max(.276,top-base-.256)
            self.block((0,mid,.036),(.811,ht,.063),'room','ffd282')
            for y in (-1,1):
                self.block((0,mid+y*ht*.5,.098),(.983,.088,.147),'oak',OAK)
            for x in (-2,-1,0,1,2):
                self.block((x*.208,mid,.108),(.086 if abs(x)==2 else .038,ht,.084),'paint',WASH)
        self.set_frame()

    def observer(self):
        # A family-run chart room with a small roll-away split dome. The
        # offset equatorial tube sits inside the opening, not on the skin.
        winter=self.style=='aurora'
        r=1.049 if winter else 1.137
        y=self.h+self.rise+(.994 if winter else .763)
        self.set_frame((-.174 if winter else .173,y,-.07),-.49 if winter else .421)
        metal='96b9bf' if winter else '8fb4a4'
        edge='4a6e76' if winter else '436769'
        self.lathe(O,[(-1.72,r-.118),(-.394,r-.123),(-.367,r-.034),(-.311,r-.037),(-.263,r-.123),(-.041,r-.123)],
                   'plaster','fff0da',24)
        self.lathe(O,[(-.15,r-.091),(-.138,r+.056),(-.072,r+.054),(-.055,r+.006),(.026,r+.009)],'copper',edge,32)
        self.pipe((0,-.268,0),(0,-.196,0),r-.114,'ceramic','344850',24)
        for j in range(20):
            a=j*pi*.1
            p=((r-.113)*cos(a),-.237,(r-.113)*sin(a))
            self.pipe(add(p,(0,-.054,0)),add(p,(0,.061,0)),.026,'copper',BRASS,6,cap=False)
        def globe(angle,t):
            return (sin(angle),cos(angle)*sin(t),cos(angle)*cos(t))
        aperture=.249 if winter else .258
        for s in (-1,1):
            for j in range(7):
                u0=s*(aperture+(pi*.5-aperture)*j/7)
                u1=s*(aperture+(pi*.5-aperture)*(j+1)/7)
                for a,b in pair(16):
                    ns=[globe(u0,pi*a),globe(u0,pi*b),globe(u1,pi*b),globe(u1,pi*a)]
                    uv=[(0.,a*3.8),(0.,b*3.8),(.221,b*3.8),(.221,a*3.8)]
                    if j==6:ns=ns[:3];uv=uv[:3]
                    c='e2e7e2' if winter else tint(metal,1.+.029*sin(j*3.07))
                    self.face([mul(v,r) for v in ns],ns,'ceramic',c,uv=uv)
                    if j==0 or j%2==0:
                        self.pipe(mul(ns[0],r+.011),mul(ns[1],r+.011),.043 if not j else .016,
                                  'copper',edge,6,cap=False)
                    if not j:
                        self.face([mul(ns[0],r),mul(ns[0],r-.108),mul(ns[1],r-.108),mul(ns[1],r)],
                                  mul(RIGHT,-s),'copper',BRASS,axes=(UP,FWD))
        # Parked rear shutter and a shaded lining behind the open slot.
        for a,b in pair(9):
            t0=pi*(.613+.387*a);t1=pi*(.613+.387*b)
            pts=[mul(globe(s*aperture,t),r+.027) for s,t in [(-1,t0),(1,t0),(1,t1),(-1,t1)]]
            self.face(pts,globe(0,(t0+t1)*.5),'copper',metal,
                      uv=[(0,a),(.6,a),(.6,b),(0,b)])
        self.lathe(O,[(0,r-.139),(.268,r-.187),(.686,r-.542),(.861,.161)],'ceramic','202d32',18)
        axis=unit((0,.676,1.))
        def section(start,end,radius,mat,tone):
            self.pipe(mul(axis,start),mul(axis,end),radius,mat,tone,14)
        section(.411,1.276,.167,'ceramic','dfceb0')
        section(.852,.929,.188,'copper',BRASS)
        section(1.233,1.477,.201,'copper','508985')
        section(1.459,1.483,.213,'copper',BRASS)
        section(1.481,1.486,.171,'ceramic','1b3a4e')
        for i in range(7):
            a=i*pi*2/7
            p=add(mul(axis,1.488),(.184*cos(a),.154*sin(a),-.103*sin(a)))
            self.pipe(p,add(p,mul(axis,.009)),.011,'copper','eac36d',5)
        self.set_frame()
        # Brass survey plate, engraved concentric hours, and a meridian.
        centre=(1.583,2.585,self.hd+.11)
        if not winter:centre=(-1.431,2.692,self.hd+.193)
        self.pipe(add(centre,(0,0,-.169)),centre,.281,'oak',DARK,20)
        self.pipe(centre,add(centre,(0,0,.013)),.241,'ceramic','1f435c',20)
        self.fine=True
        for radius in (.117,.237):
            self.arch(add(centre,(0,0,.027)),radius,.018,.017,'copper',BRASS,22,0,2*pi)
        for j in range(12):
            p=add(centre,(.191*cos(pi*j/6),.191*sin(pi*j/6),.036))
            self.pipe(p,add(p,(0,0,.007)),.012,'ceramic','dec895',5)
        self.beam(add(centre,(-.116,-.161,.052)),add(centre,(.126,.175,.052)),.019,.012,'copper',BRASS)
        self.fine=False

    def signal(self):
        # Small square lookout for the lamp keepers, lower than the main
        # navigation tower. The hall below keeps its own hearth and porch.
        y=self.h+self.rise+.366
        self.set_frame((.624,y,.036),0.)
        self.block((0,-.646,0),(1.437,1.381,1.321),'plaster','f4e8d4')
        self.block((0,.029,0),(1.713,.158,1.653),'oak',DARK)
        self.block((0,.137,0),(1.637,.069,1.561),'paint',WASH)
        self.block((0,.981,0),(1.71,.152,1.643),'oak',BARK)
        for sx in (-1,1):
            for sz in (-1,1):
                self.block((sx*.689,.561,sz*.663),(.096,.917,.094),'plaster','fff7e8')
        for s in (-1,1):
            for i in range(-2,3):
                self.block((s*.691,.535,i*.247),(.059,.769,.039),'copper','476a73')
                self.block((i*.263,.541,s*.669),(.036,.77,.057),'copper','476a73')
            self.block((0,.714,s*.666),(1.391,.035,.053),'copper','476a73')
            self.block((s*.686,.714,0),(.058,.035,1.35),'copper','476a73')
            self.plane((-.988,1.032,s*.941),(.988,1.032,s*.941),(.181,1.587,s*.181),
                       (-.181,1.587,s*.181),unit((0,.943,s*.66)),'roof','a95336')
            self.plane((s*.988,1.032,-.941),(s*.988,1.032,.941),(s*.181,1.587,.181),
                       (s*.181,1.587,-.181),unit((s*.66,.94,0)),'roof','b3503c')
            self.beam((-.989,1.018,s*.94),(.989,1.018,s*.94),.063,.061,'copper','955837')
            self.beam((s*.987,1.018,-.94),(s*.987,1.018,.94),.063,.061,'copper','955837')
            for d in (-1,1):
                self.pipe((s*.993,1.036,d*.951),(s*.174,1.603,d*.178),.037,'copper','c2763e',6)
        self.lathe(O,[(.149,.253),(.223,.182),(.299,.137)],'copper',BRASS)
        self.lathe(O,[(.28,.144),(.373,.218),(.728,.214),(.791,.128)],'bulb','ffbf69',16)
        for j in range(7):
            self.pipe((0,.328+.065*j,0),(0,.357+.065*j,0),.233,'ceramic','ffd482',16,cap=False)
        self.lathe(O,[(.806,.247),(.86,.136),(.973,.079)],'copper',BRASS)
        self.block((0,1.591,0),(.412,.107,.407),'ceramic','bc6c41')
        self.pipe((0,1.613,0),(0,2.368,0),.028,'copper',BRASS)
        self.pipe((-.482,2.14,0),(.486,2.14,0),.019,'copper',BRASS)
        self.face([(.499,2.142,.007),(.291,2.25,.007),(.291,2.029,.007)],FWD,'leaf','d8a141')
        self.face([(-.513,2.24,0),(-.284,2.191,0),(-.284,2.073,0),(-.513,2.023,0)],FWD,'leaf','ba7346')
        self.set_frame()
        self.fine=True
        # Life ring mounted between the two louvred eave vents.
        p=(.0,2.67,self.hd+.126)
        for j in range(8):
            self.arch(p,.181,.078,.087,'ceramic','dc4c29' if j%2==1 else WASH,3,pi*j/4,pi*(j+1)/4)
        for s in (-1,1):
            self.block((s*1.661,2.581,self.hd+.041),(.784,.306,.068),'oak',DARK)
            for j in range(4):
                self.block((s*1.661,2.48+j*.067,self.hd+.086),(.71,.031,.044),'plaster',WASH)
        self.fine=False

    def drying(self,top,z):
        # Bath linen draped over the upper rail. A stitched border and the
        # weighted hem are attached to the same moving cloth as the folds.
        self.fine=True
        x,w,tone={
            'chalet':(-.183,.694,'c04939'),
            'chalet_ice':(.079,.511,'d49563'),
            'machiya':(-1.376,.683,'b74235'),
            'funaya':(1.314,.473,'327488')
        }.get(self.style,(.132,.68,'c89f78'))
        def point(u,v):
            fold=.027*cos(3.01*pi*u)+.014*cos(8*pi*u+v)
            return (x+(u-.5)*w-.026*sin(v*4.73),top+.968-v*(.691+.026*sin(5*u+v)),z+.082+fold*(.427+v))
        for a,b in pair(12):
            for v0,v1 in [(0.,.053),(.053,.087),(.087,.43),(.43,.72),(.72,.786),(.786,.823),(.823,.916),(.916,.953),(.953,1.)]:
                q=[point(a,v0),point(b,v0),point(b,v1),point(a,v1)]
                n=unit(cross(sub(q[3],q[0]),sub(q[1],q[0])))
                c='f5dca7' if v0 in [.053,.786,.916] or a in (0.,11./12) else tone
                self.face(q,n,'cloth',c,uv=[(a,v0),(b,v0),(b,v1),(a,v1)])
            q=[(x+(t-.5)*w,top+.948,z-.081) for t in (a,b)]
            self.face([q[0],q[1],point(b,0),point(a,0)],UP,'leaf',tone)
        for s in (-1,1):
            self.block((x+s*w*.34,top+.979,z+.028),(.026,.097,.157),'oak',OAK)
        self.fine=False

    def snow_kit(self):
        # A pressed-steel shovel drying blade down against the corner.
        # Vary the pressed ribs, step lip and D-grip independently of the
        # painted blade so they remain readable against snow and timber.
        self.fine=True
        x=self.hw-.363
        z=self.hd+.438
        p=(x,.283,z)
        tip=(x-.213,1.622,z-.277)
        self.pipe(p,tip,.026,'oak',OAK,8)
        self.pipe(p,mid(p,tip,.16),.039,'iron',SLATE,8)
        a=mid(p,tip,.893)
        for s in (-1,1):
            self.pipe(a,add(tip,(s*.097,0,0)),.017,'copper','967844',6)
        self.pipe(add(tip,(-.109,0,0)),add(tip,(.109,0,0)),.027,'oak',OAK,8)
        for a,b in pair(6):
            def blade(t,u):
                f=(2*t-1)
                return (x+f*(.221-.039*u),.018+.353*u,z+.114*(1-u)**2+.053*f*f)
            pts=[blade(a,0),blade(b,0),blade(b,1),blade(a,1)]
            nn=unit(cross(sub(pts[1],pts[0]),sub(pts[3],pts[0])))
            self.face(pts,nn,'iron','b75636',axes=(RIGHT,UP))
            self.face(pts,mul(nn,-1),'iron','9f4634',axes=(RIGHT,UP))
            self.pipe(pts[0],pts[1],.013,'iron',SLATE,6,cap=False)
            if a!=0:
                self.pipe(pts[0],pts[3],.007,'iron',IRON,5,cap=False)
        self.block((x-.423,.034,z-.122),(1.414,.094,.668),'oak',BARK)
        for j in (-1,1):
            a=x-.748+j*.119
            self.lathe((a,.072,z-.147),[(0,.09),(.103,.079),(.156,.064),(.31,.083),(.334,.086)],'oak','65452e',8)
            self.pipe((a,.382,z-.147),(a,.426,z-.147),.094,'plaster','d3bea7',9)
            self.pipe((a,.429,z-.147),(a,.431,z-.147),.071,'ceramic',SHADOW,9)
            self.pipe((a,.145,z-.144),(a+j*.033,.139,z+.026),.074,'oak',BARK,9,.068)
            self.block((a,.088,z-.051),(.159,.026,.332),'iron',IRON)
        self.fine=False

    def dress(self):
        z=self.hd
        # Worn plinth, mail slots, bell wire and personal traces under the eaves.
        self.fine=True
        if self.style not in ['air','funaya']:
            p=(-1.956 if self.style in ('machiya','onsen') else -.789,.892,z+.129)
            self.block(p,(.271,.311,.174),'paint',WASH)
            self.block(add(p,(0,.164,0)),(.316,.033,.22),'iron',IRON)
            self.block(add(p,(0,.079,.093)),(.186,.029,.027),'iron',SHADOW)
            self.block(add(p,(0,-.068,.089)),(.147,.052,.014),'copper',BRASS)
        if self.skin=='logs':
            for k in range(4):
                for i in range(7-k):
                    x=-self.hw+.377+.213*i+k*.096
                    y=.131+k*.182
                    end=z+self.rng.uniform(.423,.536)
                    self.pipe((x,y,z+.101),(x,y,end),.099,'oak',DARK,8)
                    self.pipe((x,y,end),(x,y,end+.01),.073,'oak',OAK,8)
        if self.frame=='steel':
            for s in [-1,1]:
                x=s*(self.hw-.284)
                for i in range(7):
                    self.block((x,2.533+i*.053,z+.057),(.303,.038,.074),'iron','6d7e7d')
            self.pipe((self.hw-.215,2.83,-self.hd+.14),(self.hw-.215,6.763,-self.hd+.14),.034,'iron',SLATE)
            for j in range(4):
                x=self.hw-.215
                y=6.658-j*.233
                self.pipe((x,y,-self.hd-.471),(x,y,-self.hd+.746),.009,'iron',SLATE,5)
        self.fine=False

def bake(godot):
    DST.mkdir(exist_ok=True)
    script=ROOT/'tools'/'houses29_bake.gd'
    manifest=[]
    roofs=[]
    with NamedTemporaryFile(mode='wb',suffix='.tmp',delete=False,dir=ROOT/'tools',prefix='houses29_') as fp:
        fp.write(pack('<I',len(PLAN)*2))
        for i,style in enumerate(PLAN):
            model=House(style,39851+i*200)
            main=model.dump(fp,style,False)
            fine=model.dump(fp,style+'_near',True)
            def v(p):
                if p is None:return "Vector3.INF"
                return "Vector3(%.5f,%.5f,%.5f)"%p
            manifest.append('\t"%s":[Vector2(%.4f,%.4f),%.3f,%s,%s,%s,%.3f],'%(
                style,model.hw,model.hd,model.h,v(model.door_pos),v(model.lamp_pos),v(model.smoke),model.cleared))
            cover=(.49 if style=='hearth' else .336) if model.ice else 0.
            roofs.append('\t"%s":[%.3f,%.3f,%.3f,%s,%.3f,%s],'%(
                style,model.rise,model.over,model.hip,'true' if model.across else 'false',cover,v(model.porch)))
            print(style,main,'+',fine,'triangles',flush=True)
    try:
        run([str(godot),'--headless','--path',str(ROOT/'tools'),'--script',str(script),'--',fp.name,str(DST)],check=True)
    finally:
        Path(fp.name).unlink(missing_ok=True)
    header='''extends RefCounted
# Baked local-space dimensions from tools/houses29.py.
# Half extent, eave, door, wall lamp, flue, porch overhang.
const ITEMS={
'''
    text=header+'\n'.join(manifest)+'\n}\n'
    text+='# Rise, eave overhang, hip, ridge across, snow, porch [x,y,half span].\n'
    text+='const ROOFS={\n'+'\n'.join(roofs)+'\n}\n'
    (ROOT/'scripts'/'houses29_frames.gd').write_text(text,encoding='utf-8',newline='\n')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    bake(parser.parse_args().godot)
