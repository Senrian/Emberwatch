"""Shared Alpine carpentry and masonry. Plot front is local +Z, dimensions in metres."""
from contextlib import contextmanager
from east30_landmarks_garden import Garden
from east30_landmarks_base import *
from east29_structures_furnishings import tea_service

def house(w,d,h,sign,sw,letter,counter):
    x,y,z=counter
    return Lot(w,d,h,(0.,.1,d*.5+.7),sign,sw,letter,counter,(x,.1,z-1.172),(x,.1,z+1.213),True)

LOTS_ALPINE={
    'chalet':house(16.,14.,11.72,(0.,2.763,4.586),4.247,.343,(3.33,1.054,1.348)),
    'cheese':house(14.,12.,10.71,(0.,3.549,3.495),4.317,.377,(2.611,1.077,-.621)),
    'inn':house(22.,17.,16.86,(0.,3.141,5.878),6.214,.462,(4.634,1.124,.548)),
    'church':house(18.,28.,29.87,(0.,4.351,12.147),4.768,.376,(0.,1.066,-6.785)),
    'hut':house(11.,10.,7.645,(0.,2.611,3.32),3.328,.297,(2.378,1.012,.953)),
    'barn':house(15.,19.,12.681,(0.,4.536,7.497),5.32,.454,(3.476,1.08,1.736)),
    'pergola':house(9.,8.,4.317,(0.,2.706,3.541),3.021,.293,(1.134,1.06,-1.06)),
}
LANDMARKS.update(LOTS_ALPINE)
INTERIOR={
    'chalet':dict(bed=(-4.011,.638,-3.71),bed_spot=(-4.011,.1,-1.923),
                  stove=(4.74,1.098,-4.462),stove_spot=(4.74,.1,-3.173),
                  sofa=(-3.57,.521,1.48),sofa_spot=(-3.57,.1,2.58)),
    'hut':dict(bed=(-2.576,.638,-2.438),bed_spot=(-2.576,.1,-.644),
               stove=(2.753,1.098,-3.084),stove_spot=(2.753,.1,-1.792)),
    'inn':dict(bed=(-5.871,.638,-4.731),bed_spot=(-5.871,.1,-2.946),
               hearth=(-.417,.854,-4.984),hearth_spot=(-.417,.1,-3.474)),
    'church':dict(bell=(6.692,16.17,7.872),bell_pull=(2.111,1.47,9.754),
                  bell_spot=(1.298,.1,8.883),organ=(-3.577,1.21,-5.742),
                  candles=(3.327,1.21,8.763),pew=(2.761,.573,-2.796),pew_spot=(2.761,.1,-3.852)),
    'barn':dict(hay=(-3.996,.863,4.438),hay_spot=(-2.081,.1,4.434),wagon=(3.59,.891,4.721)),
    'cheese':dict(wheel=(3.418,1.403,-.671),vat=(-4.638,1.36,-1.927),vat_spot=(-4.638,.1,-.434)),
    'pergola':dict(table=(-1.904,.936,.946),table_spot=(-.487,.1,.297),grapes=(.0,2.879,3.181)),
}

# Exterior palettes. Stone, painted timber and tile colours can be mixed
# independently of the structure without moving a single interior fixture.
PLASTER='ead8b9'
IVORY='e5dfcd'
CHALK='e3dbc4'
LIMESTONE='b8ab95'
QUOIN='998c79'
SHADOW='3b3025'
OAK_RED='874530'
SILL='9b7756'
POST='67412a'
RIDGE='472e21'
CHESTNUT='7b4a2d'
ACACIA='b88751'
MAPLE='c29159'
BIRCH='deb474'
RUSSET='ab5032'
MUSTARD='d19639'
FERN='415a3c'
SHUTTER='315a52'
VINO='862f2a'
LAGOON='467576'
TEAL='356775'
BRASS='c69956'
IRON='3c3933'
GABLE='a15835'
BLUE_SLATE='53565b'
ROSE='bb442e'
CANVAS='ebd9b4'
SAGE='79905e'
STRAW='d59c49'
DAY='ffcf89'
DUSK='ffb164'
Y=.067

# Near layer modes are packed into the vertex alpha of one opaque surface.
LIME,STONEWORK,SHINGLE,FOLK,GLAZING,GINGHAM,COPPER,BOARD,HAY,CHEESE,TERRACOTTA=range(11)

class Alpine(Garden):
    @contextmanager
    def frame(self,p=O,angle=.0):
        transform=(self.p,self.x,self.z)
        self.set_frame(self.point(p),atan2(self.z[0],self.z[2])+angle)
        try:
            yield
        finally:
            self.p,self.x,self.z=transform

    @contextmanager
    def layer(self,which):
        parent=self.lod
        self.lod=which
        try:
            yield
        finally:
            self.lod=parent

    def finish(self,q,n,uv,mode,c):
        # No per-window materials. Coordinates and colour carry the entire
        # decoration at walking distance; distant walls use one cheap face.
        mesh=self.geometry[NEAR]['craft']
        vectors=self.axis(n) if isinstance(n[0],(int,float)) else [self.axis(a)for a in n]
        mesh.emit([self.point(v)for v in q],vectors,uv,c)
        offset=len(mesh.tint)-4*len(q)+3
        for i in range(offset,len(mesh.tint),4):mesh.tint[i]=(mode+.03125)/16.

    def finish_panel(self,p,w,h,mode,c,tiles=None,offset=O):
        x,y,z=p
        q=[(x-w*.5,y+h*.5,z),(x+w*.5,y+h*.5,z),(x+w*.5,y-h*.5,z),(x-w*.5,y-h*.5,z)]
        if tiles:uv=[(0,0),(tiles[0],0),(tiles[0],tiles[1]),(0,tiles[1])]
        else:uv=[(a+offset[0],-b+offset[1])for a,b,_ in q]
        self.finish(q,FWD,uv,mode,c)

    def footing(self,w,d,z=.0,colour='857461'):
        # Local datum is the finished floor. Structural skirts continue
        # below the terrain to keep the floor grounded on gentle grades.
        self.lod=FAR
        self.box((0.,-.68,z),(w,1.48,d),colour,'stone')
        self.solid((0.,-.43,z),(w,.99,d))
        self.lod=MID
        self.patio(.0,Y,z,w-.089,d-.089,'926841','wood')
        for i in range(1,int(w/.292)):
            x=-w*.5+i*.292
            self.patio(x,Y+.003,z,.012,d-.118,RIDGE,'wood')

    def wall(self,start,end,low,high,c=PLASTER,mode=LIME,thick=.258,solid=True,inside='d4be9f'):
        if end-start<.001 or high-low<.001:return
        x=(start+end)*.5;y=(low+high)*.5;w=end-start;h=high-low
        with self.layer(FAR):
            base={LIME:'plaster',STONEWORK:'stone',BOARD:'wood'}.get(mode,'plaster')
            self.box((x,y,-thick*.5),(w,h,thick),c,base)
        if solid:self.solid((x,y,-thick*.5),(w,h,thick))
        self.finish_panel((x,y,.009),w,h,mode,c)
        if inside:
            with self.layer(MID):
                self.face([(start,low,-thick-.006),(end,low,-thick-.006),
                           (end,high,-thick-.006),(start,high,-thick-.006)],
                          (0.,0.,-1.),'plaster' if mode!=BOARD else 'wood',inside)
                if low<.12:
                    self.box((x,.194,-thick-.036),(w,.227,.057),POST,'wood')

    def section(self,left,right,top,voids,c=PLASTER,mode=LIME,thick=.258,inside='d4be9f'):
        # Each void is (centre, clear width, sill, lintel). Glazing is
        # separate from wall geometry for view and shadow correctness.
        last=left
        for x,w,low,high in sorted(voids):
            a=x-w*.5;b=x+w*.5
            assert a>=last-.001 and b<=right+.001 and high<=top+.001,(self.kind,a,b,last,right,high,top)
            self.wall(last,a,.039,top,c,mode,thick,True,inside)
            if low>.06:self.wall(a,b,.039,low,c,mode,thick,False,inside)
            self.wall(a,b,high,top,c,mode,thick,False,inside)
            if low>.122:
                self.solid((x,(top+.039)*.5,-thick*.5),(w,top-.039,thick))
            else:
                self.solid((x,(top+high)*.5,-thick*.5),(w,top-high,thick))
            last=b
        self.wall(last,right,.039,top,c,mode,thick,True,inside)

    def trim(self,centre,w,h,g,d,c=POST,mat='wood'):
        x,y,z=centre
        for sign in (-1,1):
            self.box((x+sign*(w-g)*.5,y,z),(g,h,d),c,mat)
            self.box((x,y+sign*(h-g)*.5,z),(w-2*g,g,d),c,mat)

    def sash(self,x,y,w,h,col=POST,shutters=None,upper=False,panes=2,flower=0):
        a=y-h*.5;b=y+h*.5
        self.lod=MID
        if upper:
            self.surface(x,y,.029,w,h,'52707b','glass',1.,1.)
        else:
            self.surface(x,y,-.062,w+.026,h+.026,'a3ada2','clear')
            self.trim((x,y,-.244),w+.173,h+.161,.087,.123,col)
            self.box((x,a-.023,-.268),(w+.317,.111,.314),OAK,'wood')
        self.trim((x,y,.047),w+.176,h+.179,.094,.162,col)
        self.box((x,a-.107,.116),(w+.379,.146,.337),'bdab8c','stone')
        self.box((x,b+.137,.086),(w+.392,.133,.256),col,'wood')
        for j in range(1,panes):
            self.box((x+(j/panes-.5)*w,y,.042 if upper else -.071),(.044,h,.106),col,'wood')
        for z in ([.057]if upper else [-.072]):
            self.box((x,y+.167*h,z),(w,.051,.091),col,'wood')
        if shutters:
            for side in [-1,1]:
                cx=x+side*(w*.718+.141)
                width=w*.391
                self.box((cx,y,.064),(width,h+.022,.107),shutters,'wood')
                self.lod=NEAR
                self.trim((cx,y,.137),width+.041,h+.067,.061,.053,shutters)
                for i in range(int(h/.138)):
                    self.box((cx,a+.113+i*.132,.127),(width-.059,.081,.031),tint(shutters,.786+.09*cos(i)), 'wood')
                for yy in [a+.237,b-.237]:
                    self.blister(cx-side*.061,yy,.183,width-.07,.044,.041,IRON)
                    self.disc(cx+side*.047,yy,.19,.019,BRONZE,'steel',7)
                self.lod=MID
        self.lod=NEAR
        for s in (-1,1):
            self.blister(x+s*(w*.5+.023),y,.129,.031,h+.013,.022,tint(col,1.216),'wood')
        if not upper:
            self.blister(x+.038,y-.11,.032,.083,.073,.068,IRON)
            self.rod((x+.027,y-.127,.079),(x+.054,y-.252,.083),.016,BRASS,'steel',6)
            # Open curtains turned to the sides so the player sees the valley.
            for side in (-1,1):
                for j in range(4):
                    q=[]
                    for u,t in [(j,.0),(j+1,.0),(j+1,1.),(j,1.)]:
                        q.append((x+side*(.474*w-.057*u*(1.-.49*t)),b-.079-t*(h-.137),-.169+.036*cos(u*2.837)))
                    self.face(q,FWD,'cloth',tint(CANVAS,.917+.113*sin(j*2.37)))
        if flower:self.window_box(x,a+.014,.255,w+.221,flower)

    def window_box(self,x,y,z,w,style=1):
        self.lod=MID
        self.softbox((x,y,z),(w,.216,.307),.036,POST,'wood')
        self.blister(x,y+.05,z+.169,w+.049,.071,.066,MAPLE,'wood')
        self.lod=NEAR
        self.patio(x,y+.112,z,w-.077,.256,SHADOW,'shade')
        shades=[('ba3934','e85e3f','dd862d'),('e5be51','f6e3b9','eed4ba'),('a42840','d96368','f2b4af')][(style-1)%3]
        for i in range(max(4,int(w/.122))):
            u=(i+.5)/int(w/.122)
            p=(x+(u-.5)*(w-.087),y+.114,z+.058*sin(i*2.4))
            for j in range(4):
                n=radial(j*2.4+i)
                t=mul(radial(j*2.4+i+pi*.5),.077)
                q=add(add(p,mul(n,.217)),(0.,.053+.088*cos(j*2.12+i),0.))
                midp=add(mid(p,q),(0.,.147,0.))
                self.face([p,add(midp,t),q,sub(midp,t)],UP,'leaf',tint('51743e',.879+.26*sin(i*2.013+j)))
            tip=add(p,(.034*cos(i*1.723),.218+.051*sin(i*1.861),.089))
            self.rod(p,tip,.009,FERN,'wood',4)
            colour=shades[i%len(shades)]
            for j in range(3):
                a=TAU*j/3
                u=mul(radial(a),.084)
                t=mul(radial(a+pi*.5),.051)
                b=add(tip,add(u,(0.,.071,0.)))
                self.face([tip,add(b,t),add(b,mul(u,.316)),sub(b,t)],UP,'leaf',colour)

    def title_board(self,sign,w,h,col=RIDGE):
        x,y,z=sign
        self.lod=MID
        self.softbox((x,y,z-.166),(w+.301,h+.287,.246),.069,col,'wood')
        self.blister(x,y,z-.026,w+.108,h+.124,.049,tint(col,.886),'wood')
        self.lod=NEAR
        self.trim((x,y,z-.021),w+.141,h+.166,.036,.027,BRASS,'steel')
        for i in [-1,1]:
            for j in [-1,1]:
                self.disc(x+i*(w*.5-.021),y+j*(h*.5+.01),z-.011,.027,BRASS,'steel',8)

    def gate(self,w,h,col=POST):
        self.lod=MID
        for side in (-1,1):
            self.box((side*(w*.5+.068),h*.5,.021),(.166,h,.459),col,'wood')
            self.box((side*(w*.5+.069),.224,.046),(.311,.389,.544),QUOIN,'stone')
            # Oak door leaves park in reveal-depth slots just inside.
            self.box((side*(w*.5+.022),h*.478,-.694),(.11,h*.939,w*.488),CHESTNUT,'wood')
            self.lod=NEAR
            for j in range(5):
                self.box((side*(w*.5-.044),h*.473,-.711+(j-2)*w*.093),(.047,h*.877,.027),SILL,'wood')
            for yy in (.423,h-.544):
                self.box((side*(w*.5-.061),yy,-.694),(.049,.077,w*.461),IRON,'steel')
            self.rod((side*(w*.5-.104),.97,-.983),(side*(w*.5-.104),1.234,-.983),.026,BRASS,'steel',7)
            self.lod=MID
        self.box((0.,h+.046,.011),(w+.424,.194,.442),col,'wood')
        self.box((0.,.072,-.121),(w+.138,.046,.687),LIMESTONE,'stone')
        self.patio(0.,.078,-1.143,w+.287,1.207,'663223','cloth')
        self.lod=NEAR
        self.finish([(x,.083,z)for x,z in [(-w*.5,-1.704),(w*.5,-1.704),(w*.5,-.579),(-w*.5,-.579)]],
                    UP,[(0,0),(w,0),(w,1.125),(0,1.125)],GINGHAM,VINO)

    def sconce(self,x,y,z=.0):
        self.lod=MID
        self.blister(x,y+.174,z+.084,.127,.341,.119,IRON)
        self.rod((x,y+.298,z+.037),(x,y+.298,z+.317),.029,IRON)
        turning(self,(x,y,z+.271),[(-.168,.091),(-.141,.122),(.141,.149),(.171,.116)],'lamp',DAY,8)
        self.pipe((x,y+.162,z+.271),(x,y+.284,z+.271),.186,'steel',IRON,8,.067)
        self.pipe((x,y-.221,z+.271),(x,y-.162,z+.271),.067,'steel',IRON,8,.142)
        self.lod=NEAR
        for i in range(4):
            a=i*TAU/4+.411
            self.rod(radial_point((x,y-.183,z+.271),.122,a),radial_point((x,y+.176,z+.271),.149,a),.012,IRON,'steel',5)


    def gable(self,y,w,h,c,mode=BOARD,inside=POST):
        self.lod=FAR
        q=[(-w*.5,y,.0),(w*.5,y,.0),(.0,y+h,.0)]
        self.face(q,FWD,'wood'if mode==BOARD else 'plaster',c)
        self.face([sub(a,(0.,0.,.177))for a in q],(0,0,-1),'wood',inside)
        self.finish([add(a,(0.,0.,.012))for a in q],FWD,[(x,-y0)for x,y0,z in q],mode,c)
        self.lod=MID
        self.box((0.,y+.039,.071),(w+.142,.181,.184),POST,'wood')
        if mode==BOARD:
            count=int(w/.324)
            for i in range(1,count):
                x=(i/count-.5)*w
                extent=(1.-2.*abs(x)/w)*h-.086
                if extent>.061:self.box((x,y+extent*.5,.044),(.037,extent,.061),tint(c,.743),'wood')
            self.box((.0,y+h*.457,.102),(.213,h*.911,.19),RIDGE,'wood')
            for side in [-1,1]:
                self.beam((side*.113,y+.107,.115),(side*w*.279,y+h*.391,.115),.176,.167,'wood',RIDGE,FWD)
        self.lod=NEAR

    def roof(self,width,depth,eave,rise,c=BLUE_SLATE,clay=False,decor=True,bore=None):
        # Broad roof with independently extruded eaves, a copper gutter,
        # ridge caps, gable boards and cantilevered rafter tails. A bore is
        # an optional (side, slope_start, slope_end, rear_z, front_z) for a dormer.
        def at(side,t,z):
            return (side*t*width*.5,eave+(1.-t)*rise,z)
        length0=sqrt((width*.5)**2+rise**2)
        for side in (-1,1):
            self.lod=FAR
            normal=unit((side*rise,width*.5,0.))
            dz=depth*.5
            panels=[(.0,1.,-dz,dz)]
            if bore and bore[0]==side:
                _,a,b,lo,hi=bore
                panels=[(.0,a,-dz,dz),(b,1.,-dz,dz),(a,b,-dz,lo),(a,b,hi,dz)]
            for a,b,lo,hi in panels:
                uv=[(lo,a*length0),(hi,a*length0),(hi,b*length0),(lo,b*length0)]
                q=[at(side,a,lo),at(side,a,hi),at(side,b,hi),at(side,b,lo)]
                self.face(q,normal,'roof',c,uv=uv)
                self.face([sub(p,(0.,.171,0.))for p in q],mul(normal,-1),'wood',CHESTNUT,uv=uv)
                self.finish([add(p,(0.,.014,0.))for p in q],normal,uv,TERRACOTTA if clay else SHINGLE,c)
            self.box((side*(width*.5-.034),eave-.117,.0),(.217,.277,depth+.063),RIDGE,'wood')
            for z in [-dz,dz]:
                a=at(side,0.,z);b=at(side,1.,z)
                self.beam(add(a,(0.,-.121,0.)),add(b,(0.,-.121,0.)),.293,.211,'wood',POST,FWD)
            self.lod=MID
            for z in [-dz,dz]:
                self.beam(at(side,.0,z),at(side,1.,z),.106,.287,'steel'if not clay else 'stone',c,FWD)
                colour=BIRCH if decor else SILL
                face=.114 if z>0 else -.114
                self.beam(add(at(side,.0,z),(0,-.211,face)),add(at(side,1.,z),(0,-.211,face)),.042,.028,'wood',colour,FWD)
            for i in range(4):
                t=.151+i*.243
                if bore and bore[0]==side and bore[1]<t<bore[2]:continue
                q=at(side,t,.0)
                self.box((q[0],q[1]-.297,.0),(.181,.243,depth+.011),POST,'wood')
                self.box((q[0],q[1]-.311,dz-.143),(.229,.261,.272),CHESTNUT,'wood')
            self.rod((side*(width*.5+.081),eave-.13,-dz),(side*(width*.5+.081),eave-.13,dz),.081,IRON,'steel',7)
            count=int(depth/.671)
            self.lod=NEAR
            # Exposed purlins and soffit blocking follow the real pitch.
            for i in range(count):
                z=(i+.5)/count*depth-dz
                p=add(at(side,.741,z),(0.,-.249,0.))
                q=add(at(side,1.016,z),(0.,-.244,0.))
                self.beam(p,q,.143,.139,'wood',POST,FWD)
                self.box((q[0],q[1],z),(.174,.178,.188),CHESTNUT,'wood')
                if i%2==0:self.box((q[0],eave-.167,z),(.219,.036,.061),IRON,'steel')
            n=int(depth/(.232 if clay else .321))
            if clay:
                for i in range(n):
                    z=(i+.5)*depth/n-dz
                    a=add(at(side,.921,z),(0.,.023,0.))
                    b=at(side,1.013,z)
                    self.rod(a,b,.081,tint(c,self.rng.uniform(.819,1.236)),'stone',7,True)
            if decor:
                # Small cut clover ends beneath each verge.
                n=int(length0/.312)
                for j in range(n):
                    p=at(side,(j+.5)/n,dz+.021)
                    x,y,z=p
                    self.slot((x,y-.331,z),(.312,.134,.137),CHESTNUT,'wood',-side*atan2(2.*rise,width))
                    self.disc(x,y-.359,z+.078,.049,BIRCH,'wood',7)
                    self.disc(x,y-.357,z+.082,.021,POST,'wood',7)
        self.lod=MID
        self.rod((0.,eave+rise+.042,-depth*.5-.122),(0.,eave+rise+.042,depth*.5+.122),.149,c,'stone',12,True)
        self.lod=NEAR
        count=int(depth/.434)
        for i in range(count):
            z=i*depth/count-depth*.5
            self.rod((0.,eave+rise+.042,z),(0.,eave+rise+.042,z+.033),.16,tint(c,.764),'stone',7,True)

    def flue(self,x,z,bottom,tip,w=.681,c=PLASTER):
        self.lod=FAR
        self.box((x,(tip+bottom)*.5,z),(w,tip-bottom,w*.85),c,'plaster')
        self.box((x,tip-.122,z),(w+.157,.213,w+.135),QUOIN,'stone')
        self.lod=MID
        for s in (-1,1):
            self.box((x+s*(w*.5-.063),tip+.143,z),(.099,.342,w*.773),QUOIN,'stone')
            for j in range(3):
                self.blister(x+s*(w*.5-.066),tip-.452-j*.31,z+.451*w,.156,.121,.097,LIMESTONE,'stone')
        for s in [-1,1]:
            self.beam((x,tip+.501,z),(x+s*(w*.5+.112),tip+.312,z),.111,w+.19,'roof',BLUE_SLATE,FWD)

    def balcony(self,w,y,z,span,flowers=True,c=CHESTNUT,cut=0):
        # The guard stands just behind the rain edge. Flowers are grouped
        # in four mounted troughs and cast against carved front boards.
        self.lod=FAR
        self.box((0.,y,z-span*.5),(w,.184,span),POST,'wood')
        self.box((.0,y+.995,z-.044),(w+.141,.126,.151),c,'wood')
        self.lod=MID
        for s in (-1,1):
            self.box((s*(w*.5-.063),y+.978,z-span*.5),(.118,.117,span),c,'wood')
            self.box((s*(w*.5-.063),y+.524,z-span*.5),(.108,.575,span),c,'wood')
        self.box((.0,y+.189,z-.046),(w,.116,.121),c,'wood')
        n=max(2,int(w/2.341))
        for j in range(n+1):
            x=(j/n-.5)*(w-.19)
            self.box((x,y+.531,z-.042),(.159,1.036,.181),POST,'wood')
            self.box((x,y+1.086,z-.041),(.207,.137,.222),CHESTNUT,'wood')
            self.box((x,y-.161,z-span*.5),(.148,.197,span+.213),CHESTNUT,'wood')
            if abs(x)>2.347:self.beam((x,y-.82,z-span+.099),(x,y-.144,z-.244),.154,.123,'wood',POST,RIGHT)
            if j==n:continue
            u=(w-.19)/n
            for k in range(7):
                xx=x+(k+.5)*u/7
                if cut==1:
                    self.box((xx,y+.549,z-.06),(u*.099,.71,.062),c,'wood')
                    self.lod=NEAR
                    self.disc(xx,y+.688,z-.021,.057,BRASS,'steel',6)
                    self.lod=MID
                elif cut==2:
                    if k==2 or k==4:
                        d=1 if k==2 else -1
                        self.beam((x+u*.159,y+.55-.311*d,z-.061),(x+u*.842,y+.55+.311*d,z-.061),.131,.102,'wood',c,FWD)
                else:
                    self.box((xx,y+.559,z-.06),(u*.063,.713,.093),c,'wood')
                    for off in [-.213,.177]:
                        self.box((xx,y+.559+off,z-.059),(u*.101,.167,.096),c,'wood')
            if flowers and (j%2==0 or n<4):
                self.window_box(x+u*.5,y+.733,z+.174,u*.817,1+(j+self.variant)%3)
                self.lod=MID
        self.lod=NEAR
        self.blister(0.,y-.004,z+.03,w,.043,.044,SILL,'wood')
        for s in (-1,1):
            self.blister(0.,y+s*.058,z+.029,w,.023,.046,MAPLE,'wood')


    def hip(self,w,d,y,h,c=RUSSET,ridge=2.247):
        # Four slopes, closed soffit and capped hips on the Italian villa.
        a=w*.5;b=d*.5;r=ridge*.5
        self.lod=FAR
        self.box((0.,y-.109,.0),(w-.086,.204,d-.083),POST,'wood')
        self.box((0.,y-.241,.0),(w-.431,.121,d-.449),CHESTNUT,'wood')
        for sign in (-1.,1.):
            slope=sqrt(h*h+b*b)
            panel=[(-a,y,b*sign),(a,y,b*sign),(r,y+h,0.),(-r,y+h,0.)]
            norm=unit((.0,b,h*sign))
            uv=[(-a,slope),(a,slope),(r,0.),(-r,0.)]
            self.face(panel,norm,'roof',c,uv=uv)
            self.finish([add(p,(.0,.022,.0))for p in panel],norm,uv,TERRACOTTA,c)
            panel=[(a*sign,y,-b),(a*sign,y,b),(r*sign,y+h,0.)]
            norm=unit((h*sign,a-r,.0))
            slope=sqrt(h*h+(a-r)**2)
            uv=[(-b,slope),(b,slope),(.0,.0)]
            self.face(panel,norm,'roof',c,uv=uv)
            self.finish([add(p,(.0,.022,.0))for p in panel],norm,uv,TERRACOTTA,c)
            for side in (-1.,1.):
                p=(a*sign,y+.049,b*side);q=(r*sign,y+h+.064,0.)
                self.rod(p,q,.148,tint(c,1.076),'stone',9,True)
                self.lod=NEAR
                for j in range(17):
                    self.rod(mid(p,q,j/17),mid(p,q,(j+.097)/17),.163,tint(c,.76),'stone',7,True)
                self.lod=FAR
            self.lod=MID
            self.rod((-a,y-.043,sign*b),(a,y-.043,sign*b),.064,BRONZE,'steel',8)
            self.rod((a*sign,y-.043,-b),(a*sign,y-.043,b),.064,BRONZE,'steel',8)
            for side in (-1,1):
                length=a if side<0. else b
                n=int(length/.117)
                self.lod=NEAR
                for i in range(n):
                    t=length*((i+.5)*2./n-1.)
                    x=t if side<0. else a*sign
                    z=b*sign if side<0. else t
                    dx=.0 if side<0. else sign
                    dz=sign if side<0. else .0
                    self.rod((x-dx*.28,y+.127,z-dz*.28),(x+dx*.08,y+.006,z+dz*.08),.078,
                             tint(c,self.rng.uniform(.796,1.157)),'stone',7,True)
            self.lod=FAR
        self.rod((-r-.123,y+h+.071,.0),(r+.123,y+h+.071,.0),.176,c,'stone',10,True)
