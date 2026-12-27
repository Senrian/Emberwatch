"""Additional urban typologies tied to the same public lot dimensions.

Only geometry above the first-storey parapet changes the footprint. A
single variant selects the body, collision, silhouette and close details.
"""
from east29_structures_city import *


class Apartment(Residential):
    # floors above plinth, storey height, plinth height, shaft width/depth,
    # upper render, secondary finish and window surround.
    HOMES=[
        (17,3.188,7.568,18.971,16.14,'d7d3c5','938b78','465962'),
        (12,3.034,4.307,20.657,17.074,'d2be9c','934c38','5a564c'),
        (20,3.106,6.913,17.561,15.823,'c4c4ba','69746f','35484a')
    ]
    WALKUPS=[
        (4,3.131,3.553,33.791,11.269,'c7bfae','915640','4e5654'),
        (5,2.935,3.616,32.911,10.958,'d7d8ce','767d77','3e565c'),
        (6,3.018,3.473,31.625,10.592,'d9cda8','8c755a','415154')
    ]

    def __init__(self,kind,variant):
        assert variant in (1,2,3)
        Structure.__init__(self,kind,variant)
        self.tall=kind=='highrise'
        self.columns=7 if self.tall else 11
        data=(self.HOMES if self.tall else self.WALKUPS)[variant-1]
        self.n,self.pitch,self.start,self.width,self.depth,self.inside,self.trim,self.band=data
        self.top=self.start+self.pitch*self.n
        self.cz=-.56
        self.bw=21.28 if self.tall else 33.79
        self.bd=18.56 if self.tall else 11.26
        self.level=4.32 if self.tall else 3.51
        self.cladding='tile' if variant==2 else 'plaster'
        self.tinted='497774' if variant==3 else ('557786' if variant==1 else '635e53')
        self.base_floor()
        body_h=self.top-self.start
        self.lod=FAR
        self.level=self.start
        self.box((0,self.start+body_h*.5,self.cz),(self.width,body_h,self.depth),self.inside,self.cladding,True)
        self.box((0,self.top+.067,self.cz),(self.width+.347,.387,self.depth+.317),self.band,'stone')
        for side in range(4):
            w=self.width if side%2==0 else self.depth
            d=self.depth if side%2==0 else self.width
            a=side*pi*.5
            self.set_frame((sin(a)*d*.5,0,self.cz+cos(a)*d*.5),a)
            self.lod=FAR
            count=self.columns if side%2==0 else (5 if self.tall else 3)
            self.surface(0,self.level+body_h*.5,.041,w-.253,body_h,self.inside,'flats',count,self.n)
            if side==0:self.south(w)
            if side==2:self.back(w)
            if side%2!=0:self.gable(w,side)
        self.set_frame()
        self.crown()
        self.validate()

    def base_floor(self):
        # Exact street edge and lobby position shared by every model.
        self.lod=FAR
        self.box((0,(self.start-.71)*.5,self.cz),(self.bw,self.start+.71,self.bd),self.trim,'stone',True)
        self.box((0,self.start+.022,self.cz),(self.bw+.467,.293,self.bd+.461),self.band,'steel')
        for side in range(4):
            w=self.bw if side%2==0 else self.bd
            d=self.bd if side%2==0 else self.bw
            a=side*pi*.5
            self.set_frame((sin(a)*d*.5,0,self.cz+cos(a)*d*.5),a)
            self.podium(w,side)
            if self.start>5.5:
                h=self.start-self.level
                self.lod=FAR
                self.surface(0,self.level+h*.49,.065,w-.264,h-.162,self.tinted,'tower',round(w/1.594),1)
                self.blister(0,self.level-.026,.284,w+.343,.227,.342,self.band)
                self.lod=MID
                n=round(w/3.477)
                for j in range(n+1):
                    self.blister((j/n-.5)*(w-.434),self.level+h*.49,.268,.274,h-.129,.321,self.inside,'stone')
                self.blister(0,self.level-.092,.314,w-.083,.068,.071,'eac282','lamp')
            self.lod=NEAR
            if side==0:
                for s in (-1,1):
                    self.box((s*3.112,.434,.386),(.342,.757,.334),'858174','stone')
                    self.box((s*3.112,.829,.386),(.323,.078,.317),ALU,'steel')
                    self.box((s*3.112,.584,.56),(.149,.267,.064),WARM,'lamp')
                    self.blister(s*2.392,1.698,.428,.17,.369,.087,'41565a')
                    self.plane(s*2.392,1.763,.439,.11,.113,'8bc1a9','bulb')
        self.set_frame()

    def south(self,w):
        h=self.top-self.level
        mid_y=self.level+h*.5
        dx=(w-.253)/self.columns
        modern=self.variant==3
        for side in (-1,1):
            self.lod=FAR
            self.blister(side*(w*.5-.192),mid_y,.378,.392,h,.418,self.trim,self.cladding)
            # A mix of closed sunrooms and original concrete balconies.
            if self.tall:
                if self.variant==1:
                    self.bay(side*2.181*dx,1.911*dx,1.377,True,0)
                    self.bay(side*.774*dx,.783*dx,.617,True,1)
                elif self.variant==2:
                    self.bay(side*1.527*dx,1.193*dx,1.34,False,0)
                    self.bay(side*2.718*dx,.943*dx,.63,True,1)
                else:
                    self.bay(side*2.223*dx,2.272*dx,1.229,True,0)
            else:
                for j in (0,1):
                    start=1.512 if modern else 1.613
                    width=1.86 if modern else 1.404
                    self.bay(side*(start+j*2.58)*dx,width*dx,1.192 if j==0 else .974,
                             modern or (self.variant==2 and j==0),j)
            self.lod=MID
            index=.847 if (not self.tall) else (.338 if self.variant==2 else .165)
            xx=side*dx*index
            self.blister(xx,mid_y,.196,.177,h,.246,self.trim,'stone')
            self.lod=NEAR
            self.downpipe(xx+side*.101,self.start,.211,min(h,22.))
            if not self.tall:
                for j in range(min(5,self.n)):
                    if (j+side+self.variant)%2==0:
                        self.condenser((side*dx*.382,self.start+j*self.pitch+.418,.041),fan=False)
            if modern and side==1:
                self.lod=MID
                for j in range(1,self.n):
                    if j%4==0:
                        self.blister(0.,self.level+j*self.pitch,.239,w+.18,.241,.281,self.band)
        self.lod=FAR
        if self.tall:
            c=self.band if self.variant==3 else self.trim
            width=dx*.667 if self.variant==1 else dx*1.397
            self.blister(0,mid_y,.522,width,h+.341,.567,c,self.cladding)
            self.surface(0,mid_y,.546,width-.364,h,self.tinted,'tower',max(1,round(width/1.276)),self.n)
            if self.variant==2:
                self.blister(0,mid_y,.617,.341,h,.144,self.inside,'stone')

    def bay(self,x,width,depth,enclosed,index):
        self.lod=FAR
        h=self.top-self.level
        middle=self.level+.5*h
        # Broad enclosures are divided into top lights, primary sliding
        # panels and dark lower spandrels by the loggia finish.
        self.blister(x,middle,depth,width,h+.151,depth+.104,self.band,'stone')
        glass=self.tinted if enclosed else '344a50'
        self.surface(x,middle,depth+.037,width-.165,h,glass,'loggia',1,self.n)
        self.blister(x,self.top+.134,depth+.159,width+.346,.326,depth+.174,self.band,'stone')
        self.lod=MID
        for side in (-1,1):
            self.blister(x+side*(.5*width-.07),middle,depth+.166,.173,h,.253,self.inside,self.cladding)
            if not enclosed:
                self.blister(x+side*(.5*width-.262),middle,depth+.131,.303,h,.124,self.trim,self.cladding)
        for j in range(self.n):
            y=self.level+j*self.pitch
            c=self.band if enclosed and (j%3==0 or self.variant==3) else self.inside
            self.blister(x,y+.095,depth+.261,width+.192,.232,.339,c,'stone')
            if not enclosed:
                self.blister(x,y+.485,depth+.297,width-.197,.68,.196,self.trim,self.cladding)
                self.blister(x,y+.856,depth+.317,width-.102,.092,.22,CREAM,'stone')
            elif j%4==1:
                self.plane(x,y+1.007,depth+.049,width-.23,.085,SILVER)
        if enclosed and width>3.:
            self.blister(x,middle,depth+.106,.07,h,.12,SILVER)
        self.lod=NEAR
        for j in range(min(6,self.n)):
            y=self.level+j*self.pitch
            if not enclosed:
                for t in range(8):
                    self.plane(x+(t-3.5)*width*.102,y+1.014,depth+.33,.034,.291,GREY)
                self.box((x,y+1.153,depth+.33),(width-.183,.042,.069),ALU,'steel')
                if (j+index+int(x>0))%3==0:
                    self.laundry((x,y+2.379,depth+.371),width-.476)
                if (j+index)%4==1:
                    self.awning((x,y+2.917,depth+.174),width-.221,.694,.219,
                                self.rng.choice(['457483','577261','955241']),8)
            elif width>3.:
                self.box((x,y+1.023,depth+.111),(width-.23,.049,.089),SLATE,'steel')
                if (j+index+int(x>0))%5==0:
                    self.flowerbox((x+.38,y+.618,depth+.263))
                elif (j+index)%4==2:
                    # Outward-opening side light, glazed with a slim sash.
                    xx=x+.366*width
                    self.blister(xx,y+1.899,depth+.237,.761,1.397,.177,ALU,'steel')
                    self.surface(xx,y+1.899,depth+.256,.682,1.297,glass,'glass')
            if self.variant==1 and not self.tall and j==1:
                self.rod((x-width*.441,y+1.416,depth+.364),(x+width*.441,y+1.416,depth+.364),.021,SLATE)
        self.lod=FAR

    def back(self,w):
        h=self.top-self.level
        y=self.level+.5*h
        points=[0] if self.tall and self.variant!=2 else [-1,1]
        for s in points:
            x=s*w*.239
            width=3.623 if self.tall else 2.492
            self.lod=FAR
            self.blister(x,y,.652,width,h,.694,self.trim,self.cladding)
            self.surface(x,y,.697,width*.619,h,self.band,'flats',1,self.n)
            self.blister(x,self.top+.134,.786,width+.318,.358,.874,self.band)
            self.lod=MID
            self.blister(x-width*.421,y,.742,.142,h,.151,self.inside,'stone')
            for j in range(self.n):
                self.plane(x,self.level+j*self.pitch+.133,.719,width-.16,.12,self.band)
        for s in (-1,1):
            self.lod=MID
            x=s*w*.359
            for j in range(min(self.n,10)):
                px=x+sin(j*9.113)*.514
                self.condenser((px,self.level+j*self.pitch+.461,.04),fan=False)
            self.lod=NEAR
            self.downpipe(x+s*1.12,self.level,.221,min(h,22.))
            if not self.tall:
                for j in range(min(self.n,3)):
                    self.window((s*(w-.253)/self.columns,self.level+j*self.pitch+1.637,.034),
                                2.069,1.802,2,self.band,False,True)
        self.lod=FAR

    def gable(self,w,side):
        h=self.top-self.level
        middle=self.level+h*.5
        shaft=.1*w*(-1 if side==1 else 1)
        self.blister(shaft,middle,.144,w*(.252 if self.tall else .272),h,.199,self.trim,self.cladding)
        if self.variant==3:
            self.surface(shaft,middle,.17,w*.211,h,'456968','tower',2,self.n)
        else:
            self.surface(shaft,middle,.17,w*.19,h,self.trim,'flats',1,self.n)
        self.lod=MID
        for s in (-1,1):
            self.blister(shaft+s*w*.12,middle,.269,.239,h,.337,self.band)
            for j in range(2,self.n,4):
                self.blister(w*.314*s,self.level+j*self.pitch,.173,.371*w,.242,.243,self.trim,'stone')
        self.lod=NEAR
        self.downpipe(shaft+w*.149,self.level,.193,min(h,22.))
        for j in range(min(self.n,3)):
            x=(-.398 if self.tall else -.331)*w
            self.window((x,self.level+self.pitch*(j+.5),.055),1.739,1.672,2,SLATE,False,j==0)
        self.lod=FAR

    def crown(self):
        self.lod=FAR
        y=self.top
        w=self.width
        d=self.depth
        z=self.cz
        pitched=(self.variant==2 if self.tall else self.variant==1)
        if pitched:
            overhang=.683
            ridge=y+(3.771 if self.tall else 2.779)
            eave=y+.316
            colour='4c5053' if self.tall else '974630'
            run=w*.5+overhang
            span=d*.5+overhang
            flat=run-.719*span
            for s in (-1,1):
                a=(-run,eave,z+span*s)
                b=(run,eave,z+span*s)
                c=(flat,ridge,z)
                q=(-flat,ridge,z)
                n=unit((0,span,s*(ridge-eave)))
                self.face([a,b,c,q],n,'roof',colour,axes=(RIGHT,unit((0,.371,-s))))
                self.face([a,b,c,q],mul(n,-1),'wood',PINE)
                c=(s*flat,ridge,z)
                q=(s*run,eave,z-span*s)
                n=unit((s*(ridge-eave),run-flat,0.))
                self.face([(s*run,eave,z+span*s),q,c],n,'roof',colour,axes=(FWD,unit((s,-.671,0.))))
                self.face([(s*run,eave,z+span*s),q,c],mul(n,-1),'wood',PINE)
                self.beam(a,b,.279,.257,'steel',self.band)
                self.beam((s*run,eave,z+span*s),q,.267,.243,'steel',self.band,RIGHT)
                self.lod=MID
                for k in (-1,1):self.rod(c,(s*run,eave,z+span*k),.127,colour,'roof',7)
                self.lod=FAR
            self.rod((-flat,ridge,z),(flat,ridge,z),.171,colour,'roof',7,True)
            self.lod=MID
            for side in (-1,1):
                x=w*.297*side
                self.box((x,y+2.078,z-.736),(.846,3.212,.906),self.inside,'plaster')
                self.box((x,y+3.669,z-.736),(1.041,.194,1.026),self.band,'stone')
                self.plane(x,y+3.411,z-.269,.658,.221,SLATE)
            if self.tall:
                self.lod=FAR
                self.box((0,y+2.442,z),(5.337,4.868,4.759),self.trim,'stone')
                self.box((0,y+4.874,z),(5.626,.236,4.931),self.band,'steel')
                self.surface(0,y+4.071,z+2.396,4.82,1.181,self.tinted,'tower',4,1)
            return
        # Open parapet or raised rooftop garden with fluted screen wall.
        if not self.tall:
            self.roof()
            if self.variant==2:
                for k in (-1,1):
                    x=4.33*k
                    self.pipe((x,y+.18,z-2.93),(x,y+2.161,z-2.93),1.224,'steel','749390',12)
                    self.rod((x,y+2.154,z-2.93),(x,y+2.398,z-2.93),.477,ALU,'steel',9,True)
                    self.lod=MID
                    for j in range(3):
                        self.pipe((x,y+.653+j*.497,z-2.93),(x,y+.742+j*.497,z-2.93),1.254,'steel',SILVER,12)
            else:
                self.lod=FAR
                self.box((0,y+.501,z),(w+1.226,.374,d+.967),self.band,'steel')
            return
        maxh=5.623 if self.variant==1 else 8.963
        x0=0 if self.variant==1 else -1.783
        width=w*.547
        self.box((x0,y+maxh*.5,z-1.296),(width,maxh,8.812),self.trim,'stone')
        self.box((x0,y+maxh,z-1.293),(width+.413,.417,9.241),self.band,'steel')
        for s in (-1,1):
            self.box((0,y+1.077,z+s*(d*.5-.094)),(w,1.762,.244),self.band,'steel')
            self.box((s*(w*.5-.084),y+.937,z),(.296,1.626,d),self.inside,'stone')
        for k in (0,1):
            self.set_frame(O,k*pi)
            side=1-2*k
            self.lod=FAR
            xx=x0*side
            zz=(z-1.296)*side+4.462
            self.surface(xx,y+maxh*.5,zz,width-.181,maxh-.197,self.tinted,'tower',7,2)
            self.lod=MID
            for j in range(10):
                self.blister(xx+(j-4.5)*width*.096,y+maxh*.5,zz+.147,.171,maxh,.189,self.inside)
            self.blister(xx,y+maxh-.361,zz+.236,width-.109,.149,.247,WARM,'lamp')
        self.set_frame()
        self.lod=FAR
        for s in (-1,1):
            x=width*.454*s+x0
            top=y+maxh+1.993
            self.rod((x,y+maxh,-.471),(x,top,-.471),.073,SLATE)
            self.rod((x,top,-.471),(x,top+.277,-.471),.122,RED,'red',7,True)
        if self.variant==3:
            self.box((w*.344,y+2.153,z-1.022),(2.611,3.917,6.619),self.band,'steel')
            self.box((w*.344,y+4.187,z-1.019),(2.721,.251,6.867),SILVER,'steel')



class Commercial(Office):
    def __init__(self,variant):
        assert variant in (1,2,3)
        super().__init__(variant)
        self.trim_canopy()
        self.validate()

    def towers(self):
        self.lod=FAR
        if self.variant==1:
            # Green-glass bank. Chamfered corners and a low double-height
            # reception floor between each adjoining lease.
            self.colour='297964'
            self.trim='a6b4a2'
            self.turn((.0,-.745),25.692,20.187,6.648,25.327,5,1.958,1)
            self.turn((-.711,-1.317),22.829,17.443,25.327,53.761,7,2.126,1)
            self.turn((-1.43,-1.732),19.214,14.373,53.761,70.172,4,1.704,1)
            self.roofbox(-1.468,70.172,-1.833,13.419,9.163,3.491)
            self.lod=FAR
            self.box((-1.43,69.847,-1.771),(20.37,.666,15.227),'91aa9d','steel')
        elif self.variant==2:
            # Rounded headquarters with deep bronze sunshades. The facade
            # continues smoothly around the corners below a roof lantern.
            self.colour='4a737e'
            self.trim='b59772'
            self.turn((0,-.577),24.562,20.204,6.649,54.959,12,6.924,5)
            self.turn((.169,-.727),20.43,16.001,54.959,60.356,1,5.765,4)
            self.roofbox(.164,60.356,-.722,12.781,7.841,2.141)
            self.lod=FAR
            for s in (-1,1):
                x=s*9.63
                self.box((x,32.211,-1.372),(2.542,51.427,2.829),'745944','steel')
                self.box((x,57.936,-1.379),(2.721,.414,3.007),self.trim,'steel')
        else:
            # Off-centre financial block. A wider middle storey cantilevers
            # over a narrow band of warm amber glazed conference rooms.
            self.colour='35556d'
            self.trim='abada2'
            self.turn((0,-.863),25.749,18.942,6.649,22.517,4,.578,1)
            self.turn((-.947,-1.007),21.548,16.451,22.517,43.157,5,.745,1)
            self.colour='957651'
            self.turn((-.949,-1.007),21.557,16.524,43.157,48.163,1,.751,1)
            self.colour='385770'
            self.turn((-1.946,-1.007),21.709,17.616,48.163,86.871,10,1.049,1)
            self.roofbox(-2.354,86.871,-2.158,14.339,9.672,4.113)
            self.lod=FAR
            self.box((9.324,38.257,-3.473),(5.671,63.473,11.641),'7c8580','steel',True)
            self.surface(9.323,38.176,2.393,5.224,63.092,'31586a','tower',3,16)
            self.box((9.244,70.532,-3.471),(6.097,1.273,12.14),self.trim,'steel')
            self.lod=MID
            for j in range(15):
                self.blister(9.316,11.716+j*3.838,2.621,5.701,.193,.273,'7f9594')
            for s in (-1,1):
                self.blister(9.327+2.119*s,38.741,2.71,.17,62.49,.426,COOL,'lamp')
        self.lod=FAR

    def turn(self,center,w,d,bottom,top,count,radius,res):
        self.lod=FAR
        x,z=center
        h=top-bottom
        y=(bottom+top)*.5
        # Corner arcs share exact seam positions with the long panes.
        ring=[]
        for j in range(4):
            a=(j+.5)*pi*.5
            p=(x+(w*.5-radius)*(1 if cos(a)>.0 else -1),z+(d*.5-radius)*(1 if sin(a)>.0 else -1))
            for k in range(res+1):
                t=pi*.5*(j+k/res)
                ring.append((p[0]+radius*cos(t),.0,p[1]+radius*sin(t)))
        if res>2:
            self.solid((x,y,z),(w,h,d-radius))
            for s in (-1,1):
                self.solid((x,y,z+s*(d*.5-radius*.25)),(w-radius,h,radius*.5))
        else:self.solid((x,y,z),(w,h,d))
        for j in range(len(ring)):
            a,b=ring[j],ring[(j+1)%len(ring)]
            q=mid(a,b)
            diff=sub(b,a)
            span=length(diff)
            normal=unit(cross(UP,diff))
            columns=max(1,round(span/1.752))
            left=add(a,(0,bottom,0))
            right=add(b,(0,bottom,0))
            high=add(b,(0,top,0))
            low=add(a,(0,top,0))
            self.face([low,high,right,left],normal,'tower',self.colour,
                      uv=[(j*3,bottom//4),(j*3+columns,bottom//4),(j*3+columns,bottom//4+count),(j*3,bottom//4+count)])
            self.face([low,high,(x,top,z)],UP,'steel','65797a')
            self.face([left,right,(x,bottom,z)],mul(UP,-1),'steel',SLATE)
            self.beam(low,high,.325,.342,'steel',self.trim)
            self.lod=MID
            for k in range(columns):
                s=mid(a,b,k/columns)
                p=add(s,mul(normal,.077))
                thick=.093 if self.variant==1 or k%3!=0 else .241
                c=self.trim if k%3==0 else ('829894' if self.variant==1 else '788181')
                self.beam(add(p,(0,bottom,0)),add(p,(0,top,0)),thick,thick,'steel',c)
            for i in range(1,count):
                if res>2 and i%2==1:continue
                height=i*h/count
                beam=.427 if self.variant==2 else .177
                delta=add((0,height,0),mul(normal,.133))
                self.beam(add(left,delta),add(right,delta),.184,beam,'steel',self.trim)
            s=add((0,-.418,0),mul(normal,.094))
            self.beam(add(low,s),add(high,s),.137,.177,'lamp','68c8ad' if self.variant==1 else 'e1be8d')
            self.lod=FAR

    def roofbox(self,x,y,z,w,d,h):
        self.lod=FAR
        self.box((x,y+h*.5,z),(w,h,d),'5a6867','steel')
        self.box((x,y+h,z),(w+.344,.289,d+.342),self.trim,'steel')
        self.lod=MID
        for s in (-1,1):
            xx=x+.384*w*s
            self.rod((xx,y+h,z),(xx,y+h+2.461,z),.079,SLATE)
            self.rod((xx,y+h+2.441,z),(xx,y+h+2.658,z),.153,'ef3d26','red',7,True)
        for j in range(8):
            self.blister(x,y+.353+j*(h-.589)/8.,z+.5*d+.157,w-.369,.095,.218,self.trim)
        self.lod=FAR

    def trim_canopy(self):
        self.lod=MID
        self.blister(0,6.551,11.814,20.291,.191,1.131,self.trim)
        for s in (-1,1):
            x=10.237*s
            self.blister(x,2.283,11.877,.473,4.447,1.348,self.trim,'stone')
            self.blister(x,2.518,11.926,.188,3.827,.117,WARM,'lamp')
            self.blister(s*5.766,3.784,10.792,4.676,.896,.331,self.trim)
            self.plane(s*5.766,3.818,10.827,4.272,.636,'365965')
        self.lod=NEAR
        for j in range(8):
            self.box(((j-3.5)*2.249,4.327,11.594),(.064,.122,1.977),self.trim,'steel')
        for s in (-1,1):
            x=s*7.886
            self.softbox((x,.467,11.627),(3.124,.939,1.159),.067,'897a68','stone')
            self.patio(x,.942,11.628,2.981,1.003,BROWN,'shade')
            for j in (-1,1):
                self.plant((x+.716*j,.857,11.618),.824,.176,'53824a','725336')
