"""Original civic landmarks for the eastern plain, in metres."""
from east29_structures import *
import east29_structures_interiors as indoor

class Monument(Structure):
    def ribbon(self,outer,inner,n,c,mat='steel',up=True):
        for u,v in pair(n):
            q=[outer(u),outer(v),inner(v),inner(u)]
            normal=cross(sub(q[1],q[0]),sub(q[3],q[0]))
            if length(normal)<.000001:continue
            normal=unit(normal)
            if (normal[1]>.0)!=up:normal=mul(normal,-1)
            self.face(q,normal,mat,c)

    def edges(self,path,n,c,depth=.172,mat='steel'):
        for t,u in pair(n):
            p,q=path(t),path(u)
            if length(sub(q,p))>.002:
                self.beam(p,q,depth,depth,mat,c)

    def opening(self,x,y,z,w,h,c=GLASS):
        self.blister(x,y+.5*h,z,w,h,.266,SLATE)
        self.surface(x,y+.5*h,z+.046,w-.163,h-.18,c,'tower',max(2,round(w/1.67)),max(1,round(h/3.68)))
        self.rail((x,y+h*.5,z+.119),w,h,.107,.166,ALU)
        self.blister(x,y+h-.179,z+.184,w-.481,.063,.067,WARM,'lamp')
        for s in (-1,1):
            self.rail((x+s*.707,y+1.531,z+.227),1.417,3.037,.079,.107,CHAR)
            self.rod((x+s*.157,1.001,z+.312),(x+s*.157,2.076,z+.312),.041,GOLD)
            self.blister(x+s*1.552,1.531,z+.26,.224,.519,.111,'556673')
            self.plane(x+s*1.556,1.622,z+.301,.139,.153,'93caba','bulb')

    def plaza_light(self,x,z,h=3.7):
        self.lod=MID
        self.box((x,.441,z),(.428,.803,.428),'74756f','stone')
        self.rod((x,.783,z),(x,h,z),.086,GREY)
        self.pipe((x,h-.147,z),(x,h+.158,z),.228,'bulb',WARM,9)
        self.pipe((x,h+.102,z),(x,h+.201,z),.313,'steel',SLATE,10)
        self.solid((x,.5*h,z),(.248,h,.248))

    def pool(self,x,z,width,depth,open_pool=False):
        self.lod=MID
        self.box((x,.198,z),(width,.323,depth),'726e64','stone',True)
        for s in (-1,1):
            self.box((x,.39,z+(depth*.5-.128)*s),(width,.157,.256),CREAM,'stone')
            self.box((x+s*(width*.5-.127),.39,z),(.254,.153,depth-.521),CREAM,'stone')
        if open_pool:
            self.patio(x,.378,z,width-.497,depth-.504,'437377','water')
            for j in range(5):
                dx=x+(j-2)*width*.173
                self.pipe((dx,.379,z),(dx,.464,z),.12,'steel',ALU,9)
                self.pipe((dx,.463,z),(dx,.478,z),.078,'bulb','81c7cb',9)
        else:
            self.patio(x,.379,z,width-.497,depth-.509,BROWN,'shade')
            self.lod=NEAR
            n=max(3,round(width/1.244))
            for j in range(n):
                px=x+(j-(n-1)*.5)*(width-.724)/n
                self.plant((px,.282,z),.912+.361*sin(j*4.469),.183,'447339','6e583b','f1c487' if j%3==0 else 0)
        self.lod=MID

class Twins(Monument):
    """Two tapered glass leaves split by an occupied skybridge."""
    def __init__(self):
        super().__init__('twins')
        self.box((0,-.238,0),(86.878,.579,65.416),'92968f','stone',True)
        self.podium()
        indoor.tower_lobby(self)
        for s in (-1,1):self.spire(s)
        self.bridge()
        indoor.skydeck(self)
        self.validate()

    def podium(self):
        self.lod=FAR
        indoor.foyer_mass(self,77.873,-22.0915,22.0915,10.991,35.804,-12.544,8.913,'45565d','steel')
        self.box((0,11.407,.0),(79.155,1.086,45.317),'97a39a','stone')
        self.box((0,12.144,.0),(75.731,.466,41.376),SLATE,'steel')
        for side in range(4):
            theta=side*pi*.5
            w=77.873 if side%2==0 else 44.183
            d=22.0915 if side%2==0 else 38.9365
            self.set_frame((d*sin(theta),0,d*cos(theta)),theta)
            self.lod=FAR
            if side==0:indoor.shopglass(self,w-.073,5.631,.062,10.486,'286076',3)
            else:self.surface(0,5.631,.062,w-.073,10.486,'286076','tower',round(w/1.78),3.)
            self.blister(0,10.793,.594,w+.793,.416,.752,'829893')
            self.lod=MID
            self.blister(0,5.891,.493,w+.201,.386,.547,SILVER)
            self.blister(0,5.828,.551,w-.452,.096,.089,COOL,'lamp')
            for j in range(int(w/3.624)):
                x=(j-(int(w/3.624)-1)*.5)*w/int(w/3.624)
                if side==0 and abs(x)<12.7:continue
                self.blister(x,5.567,.509,.316,10.581,.517,'bfbaa7')
                self.blister(x,5.432,.557,.154,10.348,.183,'6f7b77')
                self.blister(x,.53,.593,.494,.964,.601,STONE,'stone')
        self.set_frame()
        self.lod=FAR
        self.blister(0,8.317,23.627,28.872,2.689,1.727,'34494d')
        for s in (-1,1):
            self.box((s*14.217,4.149,22.792),(.831,8.279,1.761),'766754','stone',True)
        self.lod=MID
        self.blister(0,7.069,23.739,28.822,.183,.451,'bfaa74')
        self.blister(0,9.641,23.739,28.822,.182,.447,'bfaa74')
        for x in (-8.935,8.935):self.opening(x,.121,22.514,8.126,5.667)
        indoor.passage(self,22.514,8.126,5.667,.854)
        # Thin rising canopy, reflecting forecourt and narrow approach lights.
        for a,b in pair(24):
            def q(t,k):
                return ((t-.5)*28.22,6.461-.877*k+1.176*k*(2*t-1)**2,22.309+5.222*k)
            pts=[q(a,0),q(b,0),q(b,1),q(a,1)]
            n=unit(cross(sub(pts[3],pts[0]),sub(pts[1],pts[0])))
            self.face(pts,n,'steel','a1aba6')
            self.face(pts,mul(n,-1),'steel','647675')
            self.beam(q(a,1),q(b,1),.287,.196,'steel',SILVER)
            if round(a*24)%3==0:
                self.beam(add(q(a,0),(0,-.147,0)),add(q(a,1),(0,-.147,0)),.176,.104,'steel','596463',RIGHT)
        for s in (-1,1):
            self.beam((s*13.711,.043,23.337),(s*13.107,6.07,26.984),.299,.332,'steel','857c68',RIGHT)
            self.pool(26.811*s,27.417,19.237,5.196,True)
            self.pool(39.557*s,27.333,4.242,5.782)
            for j in range(4):self.plaza_light(s*(11.594+j*6.75),31.67,3.015)
        self.lod=NEAR
        for j in range(26):
            self.patio((j-12.5)*.776,.059,27.681,.034,8.746,ALU)
        for j in range(7):self.patio(0,.062,23.391+j*1.349,20.24,.026,'777d77')

    def shell(self,s,t,u,extra=0.):
        angle=2*pi*u
        height=165.77 if s<0 else 142.91
        # The upper edge rises on the river-facing side. Each core sweeps
        # gently away from the other before narrowing towards the crown.
        center=s*(20.78+4.913*sin(t*pi)-1.761*t)
        rx=15.636-2.634*t+1.621*sin(t*pi)+extra
        rz=16.914-4.717*t+1.489*sin(t*pi)+extra
        turn=s*(t*.551-.207)
        localx=rx*cos(angle)
        localz=rz*sin(angle)
        x=center+localx*cos(turn)+localz*sin(turn)
        z=-.853-2.978*t-localx*sin(turn)+localz*cos(turn)
        y=11.812+t*height-t**5*(7.46+7.17*sin(angle*s-.848))
        return (x,y,z)

    def normal_at(self,s,t,u):
        du=sub(self.shell(s,t,u+.001),self.shell(s,t,u-.001))
        dt=sub(self.shell(s,t+.001,u),self.shell(s,t-.001,u))
        return unit(cross(dt,du))

    def spire(self,s):
        self.lod=FAR
        count=28
        floors=41 if s<0 else 36
        for t,r in pair(9):
            for u,v in pair(count):
                params=[(t,u),(t,v),(r,v),(r,u)]
                q=[self.shell(s,a,b) for a,b in params]
                n=[self.normal_at(s,a,b) for a,b in params]
                tone='316477' if s<0 else '347675'
                self.face(q,n,'tower',tone,uv=[(b*56.,(1.-a)*floors) for a,b in params])
        top=(19.019*s,166.431 if s<0 else 143.583,-3.831)
        for u,v in pair(count):
            a=self.shell(s,1.,u)
            b=self.shell(s,1.,v)
            self.face([a,b,top],UP,'steel','4e5f64')
            self.beam(a,b,.737,.489,'steel','b2beb4')
            self.lod=MID
            # Triple ring at the crest. The fine louvres give scale to the
            # elevation without extending the full mesh to the horizon.
            for t in (.962,.977,.991):
                self.beam(self.shell(s,t,u,.077),self.shell(s,t,v,.077),.218,.179,'steel','8caaa4')
            self.beam(self.shell(s,.985,u,.209),self.shell(s,.985,v,.209),.171,.217,'lamp','74e5dc')
            self.lod=FAR
        count=27
        for j in range(count):
            phase=j/count
            if j%3==0:
                # Fluted, curving framing members taper towards the roof.
                for t,r in pair(9):
                    def point(a,k):
                        return self.shell(s,a,phase+s*.058*a+k,.151)
                    q=[point(t,-.0047),point(t,.0047),point(r,.0047),point(r,-.0047)]
                    self.face(q,self.normal_at(s,t,phase+s*.058*t),'steel','b1c1bc')
            self.lod=MID
            for t,r in pair(9):
                self.beam(self.shell(s,t,phase,.067),self.shell(s,r,phase,.067),.122,.113,'steel','8eaaa6')
            self.lod=FAR
        self.lod=MID
        for j in range(4,floors,5):
            t=j/floors
            self.edges(lambda f:self.shell(s,t,f,.119),28,'8ba4a1',.17)
        self.lod=FAR
        # Aircraft beacons lie below the published maximum height.
        for j in range(2):
            peak=self.shell(s,1.,(.884 if s<0 else .879)+.047*j)
            target=(peak[0],(181.742 if s<0 else 160.172)-j*2.614,peak[2])
            self.rod(add(peak,(0,-.617,0)),target,.104,ALU,'steel',7)
            self.rod(target,add(target,(0,.477,0)),.142,'f84b37','red',8,True)

    def bridge(self):
        self.lod=FAR
        self.box((0,80.674,-2.21),(21.863,6.834,7.437),'374b56','steel')
        for s in (-1,1):
            self.box((0,80.678+s*3.416,-2.208),(23.613,.599,7.851),'869695','steel')
            self.set_frame((0,0,-2.21+s*3.743),.0 if s>0 else pi)
            self.surface(0,80.668,.021,21.179,6.221,'41717b','tower',12,2)
            for j in range(8):
                self.beam((-10.479+j*2.624,80.647+2.987*(-1)**j,.13),
                          (-10.479+(j+1)*2.624,80.647-2.987*(-1)**j,.13),.153,.179,'steel',SILVER)
            self.blister(0,77.284,.163,21.127,.131,.217,'7bdcd1','lamp')
        self.set_frame()

class Culture(Monument):
    def __init__(self):
        super().__init__('culture')
        self.box((0,-.257,0),(75.536,.612,55.61),'bdbdb0','stone',True)
        indoor.foyer_mass(self,57.361,-19.0985,16.3045,10.5775,43.296,-14.87,8.411,'465f65','steel')
        indoor.forewall(self,18.249,9.687,18.3995,2.181,'675541','stone')
        self.blister(0,5.612,18.477,17.047,1.821,.193,'775439','wood')
        for a in range(4):
            angle=a*pi*.5
            w=57.361 if a%2==0 else 35.403
            d=(35.403 if a%2==0 else 57.361)*.5
            self.set_frame((d*sin(angle),0,-1.397+d*cos(angle)),angle)
            if a==0:indoor.shopglass(self,w-.127,5.227,.073,10.144,'347477',3)
            else:self.surface(0,5.227,.073,w-.127,10.144,'347477','tower',round(w/1.884),3)
            self.lod=MID
            count=int(w/1.771)
            for j in range(count):
                x=(j-(count-1)*.5)*(w-.282)/count
                if a==0 and abs(x)<10.38:continue
                self.beam((x,0,.216),(x+1.324*sin(x*.126),10.637,.333),.149,.459,'steel','c8b69a')
            self.blister(0,4.714,.24,w+.219,.167,.316,'cfc5b0')
            self.lod=FAR
        self.set_frame()
        # The hall is capped by two interlocking asymmetric shells. Their
        # curved silvery edge frames a pair of recessed skylight bands.
        for wing in (-1,1):self.roof(wing)
        for i,(t,u) in enumerate(pair(26)):
            a,b,c,d=[self.at(side,q,0) for side,q in ((-1,t),(-1,u),(1,u),(1,t))]
            normal=unit(cross(sub(c,a),sub(b,d)))
            if normal[1]<0:normal=mul(normal,-1.)
            self.face([a,b,c,d],normal,'steel','577882')
            self.face([a,b,c,d],mul(normal,-1.),'lamp','8ac3c1')
            self.beam(a,b,.118,.254,'steel','657779')
            self.beam(d,c,.118,.254,'steel','657779')
            self.beam(a,d,.086,.126,'steel','9eada9')
        self.lod=MID
        for x in (-5.976,5.976):self.opening(x,.087,18.553,5.574,4.386)
        indoor.passage(self,18.553,5.574,4.386,2.673)
        self.blister(0,6.743,19.986,22.276,.367,3.177,'bd9d70')
        self.blister(0,6.532,19.925,21.451,.086,.447,WARM,'lamp')
        for s in (-1,1):
            self.beam((s*9.713,.045,17.761),(s*10.133,6.418,19.782),.316,.419,'steel','996f46',RIGHT)
            self.solid((s*9.779,2.851,18.638),(.619,5.662,1.362))
            self.pool(s*18.021,22.237,10.789,3.627,True)
            self.pool(s*29.848,23.268,6.915,3.922)
            for j in range(3):self.plaza_light(s*(8.849+j*8.432),25.798,3.703)
        self.lod=NEAR
        # A timber reading bench around each low raised planter.
        for s in (-1,1):
            for j in range(6):
                self.box((s*(14.521+j*1.318),.486,19.551),(1.259,.182,.621),'af895c','wood')
                self.box((s*(14.521+j*1.318),.244,19.534),(.198,.467,.484),SLATE,'steel')
            self.solid((s*17.813,.279,19.524),(8.126,.554,.632))
        indoor.gallery(self)
        self.validate()

    def at(self,wing,u,v):
        x=(u-.5)*68.433
        z=-2.173+wing*(v*20.817+2.621*sin(u*pi))
        across=sin(pi*u)
        bow=3.533*sin(pi*(u*1.873+.167*wing))
        y=12.932+across*4.521+bow*.783+2.984*sin(pi*v)-v*2.657
        y+=1.782*wing*(u-.5)
        return (x,y,z)

    def roof(self,s):
        self.lod=FAR
        for j in range(26):
            t=j/26.
            u=(j+1)/26.
            for a,b in pair(11):
                q=[self.at(s,t,a),self.at(s,u,a),self.at(s,u,b),self.at(s,t,b)]
                n=unit(cross(sub(q[3],q[0]),sub(q[1],q[0])))
                if n[1]<0:n=mul(n,-1.)
                skylight=(j in (7,8,18,19) and a>=.25 and b<.85)
                self.face(q,n,'steel','598493' if skylight else 'd6d5c7',axes=(RIGHT,FWD))
                self.face([add(v,(0,-.417,0)) for v in q],mul(n,-1),'wood','bf8857')
            front=self.at(s,t,1.)
            end=self.at(s,u,1.)
            self.beam(add(front,(0,-.194,.0)),add(end,(0,-.194,.0)),.536,.324,'steel','e1d6bd')
            # A translucent appearance under each folded eave.
            l=add(front,(0,-.394,-.731*s))
            r=add(end,(0,-.394,-.731*s))
            if min(l[1],r[1])>9.6:
                self.face([l,r,(r[0],9.376,r[2]),(l[0],9.376,l[2])],mul(FWD,s),
                          'tower','3e6e77',uv=[(j*2,0),(j*2+2,0),(j*2+2,1),(j*2,1)])
            if j%3==0 and (s<0 or abs(l[0])>10.):
                self.rod((l[0],.148,l[2]),l,.116,ALU)
                self.solid((l[0],3.751,l[2]),(.237,7.382,.244))
        # Central seam and end closures.
        if s==1:self.beam((-34.12,10.219,-2.164),(34.12,10.219,-2.164),.418,.374,'steel',SLATE)
        for j in (0,1):
            x=self.at(s,j,.0)[0]
            for a,b in pair(11):
                p=self.at(s,j,a)
                q=self.at(s,j,b)
                self.face([p,q,(x,8.97,q[2]),(x,8.97,p[2])],mul(RIGHT,2*j-1),'steel','b68d67')
        self.lod=MID
        for j in range(1,26):
            t=j/26.
            self.edges(lambda v:self.at(s,t,v),11,'b5b5aa',.064)
            p=self.at(s,t,1.)
            q=add(p,(0,-.561,-.171*s))
            r=add(self.at(s,(j+1)/26.,1.),(0,-.561,-.171*s))
            self.beam(q,r,.076,.118,'lamp','ffc481')
        # Tapered wood fins along both side wings.
        for side in (-1,1):
            for j in range(13):
                p=self.at(s,0 if side<0 else 1,(j+.5)/13.)
                self.beam((side*29.1,3.474,p[2]),add(p,(0,-.253,0)),.133,.205,'wood','be8458')
        self.lod=FAR

class Arena(Monument):
    """Oval sports hall ringed with alternating structural fins."""
    def __init__(self):
        super().__init__('arena')
        self.box((0,-.268,0),(89.631,.653,71.686),'a7a499','stone',True)
        indoor.arena_bowl(self)
        self.shell()
        self.entrance()
        indoor.basketball_hall(self)
        self.validate()

    def at(self,t,h,dr=.0):
        a=2*pi*t
        y=23.617+3.247*sin(a*2.+.461)+1.591*cos(a*3.)
        return (cos(a)*(36.041+5.971*h+dr),.0+(h*y),sin(a)*(27.993+4.254*h+dr))

    def shell(self):
        self.lod=FAR
        n=56
        for t,u in pair(n):
            a=(t+u)*pi
            normal=(cos(a),.0,sin(a))
            for v,w in pair(3):
                if v==0. and abs(normal[0])<.09 and normal[2]>0.:continue
                q=[self.at(t,v),self.at(u,v),self.at(u,w),self.at(t,w)]
                self.face(q,normal,'tower','335b69',uv=[(2*n*t,v*6),(2*n*u,v*6),(2*n*u,w*6),(2*n*t,w*6)])
            # A tensioned ring folds back towards the clerestory at the top.
            def rim(k,t):
                a=t*pi*2.
                crest=self.at(t,1.)[1]
                return (cos(a)*(42.621-28.*k),crest*(1.-k)+30.223*k+2.137*sin(pi*k),
                        sin(a)*(32.814-23.31*k))
            for v,w in pair(4):
                q=[rim(v,t),rim(v,u),rim(w,u),rim(w,t)]
                n0=unit(cross(sub(q[1],q[0]),sub(q[3],q[0])))
                if n0[1]<0:n0=mul(n0,-1)
                self.face(q,n0,'steel',tint('d5d5c5',.913+.087*cos(t*87.31)))
            self.face([rim(1,t),rim(1,u),(0,30.712,0)],UP,'steel','577882')
            self.beam(rim(.0,t),rim(.0,u),.684,.986,'steel','d9dbc9')
            self.beam(rim(1.,t),rim(1.,u),.316,.424,'steel','edeee0')
            self.lod=MID
            self.beam(self.at(t,.307,.17),self.at(u,.307,.17),.399,.429,'steel','94a39c')
            self.beam(self.at(t,.686,.27),self.at(u,.686,.27),.337,.476,'steel','8ea49f')
            for j in (0,1):
                p=t+j/(2*n)
                top=self.at(p+.009,1.,.773)
                start=self.at(p,.321,.121)
                left=self.at(p-.004,.661,.877)
                right=self.at(p+.017,.763,.851)
                self.face([start,left,top],normal,'steel','c0cabb')
                self.face([start,top,right],normal,'steel','e6e4d2')
                self.face([start,left,top],mul(normal,-1),'steel','687b7c')
                self.face([start,top,right],mul(normal,-1),'steel','89938a')
                self.beam(start,left,.196,.219,'steel','dfe8db')
                self.beam(left,top,.197,.214,'steel','e8f1e4')
                self.beam(self.at(p,1.,.996),self.at(p+.5/n,1.,.996),.129,.164,'lamp','80e6db')
            self.lod=FAR
        self.lod=MID
        for j in range(4):
            a=j*pi*.5
            x=36.764*sin(a)
            z=28.437*cos(a)
            self.set_frame((x,0,z),a)
            for s in (-1,1):
                self.blister(s*12.43,2.863,-.829,.771,5.779,1.764,STONE,'stone')
            if j!=0:self.opening(0,.092,.464,8.866,4.991)
        self.set_frame()

    def entrance(self):
        self.lod=FAR
        indoor.forewall(self,22.688,7.451,30.175,2.78,SLATE,'steel')
        self.blister(0,6.31,30.574,21.096,1.952,.603,'34535b')
        self.blister(0,7.413,31.144,23.079,.421,2.841,CREAM)
        self.blister(0,5.197,31.814,22.141,.379,1.996,ALU)
        self.lod=MID
        self.blister(0,5.026,31.82,21.213,.141,.317,COOL,'lamp')
        for j in (-1,1):self.opening(j*6.811,.107,30.214,6.269,4.352)
        indoor.passage(self,30.214,6.269,4.352,2.829)
        for s in (-1,1):
            self.pool(s*20.161,29.023,8.425,3.861)
            for j in range(3):self.plaza_light((13.083+j*9.11)*s,32.793)
        self.lod=NEAR
        for j in range(16):
            self.patio((j-7.5)*1.432,.068,32.884,.062,4.384,ALU)
            self.box(((j-7.5)*1.432,4.878,31.015),(.099,.082,1.379),'e8e7d9','lamp')
