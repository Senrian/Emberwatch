"""Offline architectural primitives for the city only. Metres, +Y up, +Z front."""
from math import pi,sin,cos,sqrt
from houses29_mesh import Model, O, RIGHT, UP, FWD, BARK, DARK, WASH, OAK, SLATE, BRASS, SNOW, SHADOW
from houses29_mesh import IRON, BURLAP, add, sub, mul, unit, mid, dot, cross, tint, pair, length, SCALE

SCALE.update(steel=1.71,wire=.74,cast=1.13,zinc=1.44,cloth=1.,signal=1.,neon=1.,ink=1.,warm=1.)
SEA='355854'
RUST='9d5235'
RED='a23f2d'
OXIDE='75422e'
TEAL='356e72'
EMBER='eea356'
SALT='e6e3ce'
NAVY='344758'
DUST='beac87'
ORANGE='df6c31'
MOSS='5d6849'
TAR='292d2d'
ASH='8e9792'
ALU='b6beb2'
YELLOW='d49c3c'
WARM='ffdba4'
COOL='bdd9d7'
COPPER='ae7243'

class Workshop(Model):
    def chunks(self,fp):
        records=[]
        for near in (False,True):
            group=self.near if near else self.base
            if not group:continue
            name=self.style+('_near' if near else '')
            tris=self.dump(fp,name,near)
            records.append((name,tris,len(group)))
        return records

    def cable(self,start,finish,sag,thickness=.018,colour=TAR,pieces=9,material='steel',wind=.0):
        def point(t):
            return add(mid(start,finish,t),(0,-sag*4*t*(1.-t),wind*sin(pi*t)))
        for t,u in pair(pieces):
            self.pipe(point(t),point(u),thickness,material,colour,5,cap=False)
        return point

    def bolt(self,p,r=.018,c=ALU,normal=FWD):
        self.pipe(p,add(p,mul(normal,r*.693)),r,'steel',c,6,cap=True)

    def rod(self,a,b,r,c=ASH,caps=False):
        self.pipe(a,b,r,'steel',c,7,cap=caps)

    def frame(self,centre,width,height,gauge,depth,c,mat='steel'):
        for s in (-1,1):
            self.block(add(centre,(s*(width-gauge)*.5,0,0)),(gauge,height,depth),mat,c)
            self.block(add(centre,(0,s*(height-gauge)*.5,0)),(width-2*gauge,gauge,depth),mat,c)

    def ring(self,p,r,gauge,colour,n=14,axes=(RIGHT,UP)):
        def point(t):
            return add(p,add(mul(axes[0],cos(t*2*pi)*r),mul(axes[1],sin(t*2*pi)*r)))
        for a,b in pair(n):self.rod(point(a),point(b),gauge,colour)

    def riveted_panel(self,p,w,h,colour,edge=IRON,mat='steel'):
        self.block(p,(w,h,.048),mat,colour)
        self.frame(add(p,(0.,0.,.027)),w,h,.032,.043,edge)
        for i in (-1,1):
            for j in (-1,1):
                self.bolt(add(p,(i*(w*.5-.054),j*(h*.5-.053),.023)),.016,ALU)

    def corrugated(self,p,width,depth,slope,colour,pitch=.187,amplitude=.037,back=True):
        # Seamed metal skin, ridges running with the slope. The lower fold
        # has an actual thickness and tie points rather than painted bars.
        x,y,z=p
        n=max(2,int(width/pitch))
        axis=unit((0,-slope,1))
        for j in range(n):
            def at(t,u,f):
                return (x+width*((j+t)/n-.5),y-depth*(u-.5)*slope+f*amplitude,z+depth*(u-.5))
            points=[(0,0),(.128,1),(.317,1),(.449,.0),(1,.0)]
            for (a,f0),(b,f1) in zip(points,points[1:]):
                q=[at(a,0.,f0),at(b,0.,f1),at(b,1.,f1),at(a,1.,f0)]
                normal=unit(cross(axis,sub(q[1],q[0])))
                self.face(q,normal,'steel',tint(colour,.944+.052*cos(j*2.248)),axes=(RIGHT,axis))
            if j%3==0 and self.fine:
                q=at(.249,.907,1.)
                self.bolt(q,.016,ALU,UP)
        if back:
            self.beam((x,y+slope*depth*.5-.048,z-depth*.5),(x,y-slope*depth*.5-.048,z+depth*.5),
                      .071,width,'steel',tint(colour,.781),RIGHT)
        self.block((x,y-depth*slope*.5-.043,z+depth*.5),(width+.017,.124,.072),'steel',colour)

    def awning(self,p,width,projection,drop,colour,stripes=0,scallop=True):
        x,y,z=p
        count=stripes or max(3,int(width/.43))
        def at(t,u):
            return (x+width*(t-.5),y-u*drop-.069*sin(pi*u),z+projection*u)
        for j in range(count):
            ink=colour if not stripes or j%2==0 else 'e9dab6'
            for a,b in pair(3):
                l=j/count;r=(j+1)/count
                q=[at(l,a),at(r,a),at(r,b),at(l,b)]
                n=unit(cross(sub(q[3],q[0]),sub(q[1],q[0])))
                self.face(q,n,'cloth',ink,uv=[(l*width,a),(r*width,a),(r*width,b),(l*width,b)])
            # The loose valance has slight variations in its cut.
            def hem(t,d):
                q=at((j+t)/count,1.)
                return add(q,(0,-d*(.156+(.049*sin(t*pi) if scallop else .011*sin(t*pi+j))),.019*d))
            for a,b in pair(4 if scallop else 1):
                self.face([hem(a,0),hem(b,0),hem(b,1),hem(a,1)],FWD,'cloth',ink,
                          uv=[(a,1),(b,1),(b,1.21),(a,1.21)])
                self.rod(hem(a,1),hem(b,1),.009,DUST)
        self.rod(at(0.,1.),at(1.,1.),.024,ALU)
        for s in (0.,1.):
            self.rod(at(s,0),at(s,1.),.026,ASH)
            self.rod(add(at(s,0),(0,-drop-.311,0)),at(s,.814),.024,IRON)

    def cage_lamp(self,p,s=.14,colour=WARM,case=IRON,wall=True):
        def point(x,y,z):return add(p,(s*x,s*y,s*z))
        if wall:
            self.block(point(0,.27,-1.),(s*.847,s*1.872,s*.693),'steel',case)
            self.rod(point(0,1.336,-1.31),point(0,1.336,.0),s*.132,case)
        self.lathe(p,[(h*s,r*s) for h,r in [(-1.,.276),(-.61,.629),(.707,.638),(.911,.512)]],
                   'warm',colour,9)
        self.lathe(p,[(h*s,r*s) for h,r in [(.821,.972),(1.069,.782),(1.286,.399),(1.448,.275)]],
                   'steel',case,9)
        self.pipe(point(0,-1.087,0),point(0,-.849,0),s*.522,'steel',case,9)
        for j in range(5):
            a=j*.4*pi
            self.rod(point(.528*cos(a),-.981,.528*sin(a)),point(.769*cos(a),.9,.769*sin(a)),.054*s,case)

    def folded_case(self,p,width,height,depth,colour):
        self.block(p,(width,height,depth),'steel',colour)
        self.block(add(p,(0,height*.454,0)),(width+.027,height*.153,depth+.021),'steel',tint(colour,1.137))
        for s in (-1,1):
            self.block(add(p,(s*width*.329,height*.311,depth*.526)),(.049,.108,.033),'steel',ALU)
        self.block(add(p,(0,.03,depth*.51)),(width*.341,.072,.029),'steel',TAR)

    def pennants(self,a,b,amount,sag,height,tones):
        line=self.cable(a,b,sag,.009,ASH,amount)
        old=self.fine
        self.fine=True
        for j in range(amount):
            first=line((j+.084)/amount)
            second=line((j+.916)/amount)
            end=add(mid(first,second),(.039,-height*(.894+.095*sin(j*3.982)),.044))
            normal=unit(cross(sub(end,first),sub(second,first)))
            self.face([first,second,end],normal,'cloth',tones[j%len(tones)],uv=[(0,0),(1,0),(.47,1)])
        self.fine=old
