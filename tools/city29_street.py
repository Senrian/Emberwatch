"""Old-town storefronts and apartments, measured against city.gd at bake time."""
from city29_mesh import (Workshop,O,RIGHT,UP,FWD,ALU,ASH,BARK,BRASS,COOL,COPPER,DARK,DUST,
    EMBER,IRON,MOSS,NAVY,OAK,ORANGE,RED,RUST,SALT,SEA,TAR,TEAL,WARM,YELLOW,
    add,sub,mul,unit,mid,tint,pair,sin,cos,pi,sqrt,dot,cross)

def block_number(b):
    return (int(b['x'])+60)//40+4*((int(b['z'])+60)//40)

class Apartments(Workshop):
    def __init__(self,b):
        i=block_number(b)
        super().__init__(f'block_{i:02}',23077+i)
        self.i=i
        self.height=b['floors']*3.45+1.1
        self.levels=b['floors']
        self.regular=bool(b['glass'])
        self.brick=b['mat']=='brick'
        self.tint={'wall':'495659','brick':'5c4b43','stucco':'77817a','tiles':'63756e'}[b['mat']]
        self.light={'wall':'988f7f','brick':'c0a783','stucco':'c6bca3','tiles':'a3b1a8'}[b['mat']]
        for a in range(4):
            self.side=a
            self.w=b['d' if a%2 else 'w']
            self.offset=b['w' if a%2 else 'd']*.5
            self.set_frame((sin(a*pi*.5)*self.offset,0,cos(a*pi*.5)*self.offset),a*pi*.5)
            self.fixtures=[r for r in b['objects'] if r[0]==a]
            self.glass=[r for r in b['glass'] if r[0]==a]
            self.upper()
            if self.regular:self.windows()
            else:self.tall()
        self.set_frame()
        self.roof(b)

    def upper(self):
        w=self.w
        h=self.height
        self.block((0,h+.178,.229),(w+.471,.208,.098),'steel',self.tint)
        self.block((0,h+.349,.183),(w+.399,.111,.271),'steel',self.light)
        self.block((0,h-.442,.044),(w-.071,.117,.189),'steel',tint(self.tint,.851))
        self.block((0,h-.279,.051),(w-.02,.099,.134),'steel',self.light)
        for s in (-1,1):
            x=s*(w*.5-.144)
            self.block((x,(h+3.987)*.5,.034),(.207,h-4.07,.144),'steel',self.tint)
            self.block((x,h-.837,.081),(.337,.68,.221),'steel',self.light)
            if not self.regular:
                # Shallow uprights give the tall glass-fronted towers scale.
                for j in range(1,self.levels):
                    x=s*(w*.5-.147)
                    self.block((x,j*3.45+.497,.183),(.351,.326,.218),'steel','737f78')
            if s<0:continue
            dx=w*.473
            self.rod((dx,4.107,.111),(dx,h+.211,.111),.076,'697575')
            for j in range(1,self.levels):
                self.pipe((dx,j*3.45+1.232,.111),(dx,j*3.45+1.335,.111),.091,'steel',ASH,7)
        # Drip flashing above the shop fascias, across both side alleys.
        self.block((0,4.172,.243),(w+.158,.109,.557),'steel','545754')
        self.block((0,4.189,.521),(w+.171,.064,.082),'steel',self.light)

    def windows(self):
        # Original window centre at z + .135 m. Leave the sill at .265
        # and both physical muntins at .217 in front of the new glass.
        for _,x,y,z,w,lit in self.glass:
            assert abs(z-self.offset-.135)<.0001
            c=(self.rng.random(),float(lit),w/3.)
            z=.166
            self.face([(x-w*.5-.004,y+.982,z),(x+w*.5+.004,y+.982,z),
                       (x+w*.5+.004,y-.982,z),(x-w*.5-.004,y-.982,z)],
                      FWD,'pane',c,uv=[(0,0),(1,0),(1,1),(0,1)])
            if self.brick and self.side%2==0 and int(y)<17:
                self.block((x,y+1.106,.063),(w+.465,.186,.166),'steel',self.light)
                self.block((x,y+1.137,.167),(.267,.262,.111),'steel','d2b58b')
        # A handful of occupied windows get actual, non-sheet balconies.
        # Exclude every lower air conditioner and fire escape in the source.
        free=list(self.glass)
        self.rng.shuffle(free)
        accepted=[]
        for _,x,y,_,w,lit in free:
            if y>16. or (y<6. and self.side%2==1):continue
            if any(abs(x-jx)<w*1.35 and abs(y-jy)<3.9 for jx,jy in accepted):continue
            conflict=False
            for _,kind,ox,oy,_ in self.fixtures:
                if kind=='modular_fire_escape' and abs(ox-x)<4.94:conflict=True
                if kind=='exterior_aircon_unit' and abs(ox-x)<w*.5+.91 and abs(oy-y+.953)<.728:conflict=True
            if conflict:continue
            if abs(x)>self.w*.5-w*.5-.727:continue
            self.balcony(x,y,w,len(accepted))
            accepted.append((x,y))
            if len(accepted)>=(2 if self.side%2==0 else 1):break

    def balcony(self,x,y,w,number):
        below=y-1.132
        depth=.832 if y>6. else .649
        width=w+.423
        # Cantilevered, with paired galvanised brackets below the stone sill.
        self.block((x,below,depth*.44),(width,.136,depth*1.12),'steel','8b8678')
        self.block((x,below-.053,depth-.021),(width+.047,.084,.094),'steel',self.tint)
        self.block((x,below+.963,depth-.042),(width,.067,.076),'steel','4b5450')
        self.block((x,below+.298,depth-.043),(width,.047,.062),'steel','575d51')
        for s in (-1,1):
            xx=x+s*(width*.5-.067)
            self.beam((xx,below-.361,.033),(xx,below-.071,depth*.892),.068,.074,'steel','605f51',RIGHT)
            self.block((xx,below+.496,depth-.045),(.071,.961,.076),'steel',self.tint)
            self.block((xx,below+.966,depth*.47),(.068,.059,depth*.908),'steel',self.tint)
        count=max(5,int(width/.211))
        for j in range(1,count):
            self.block((x+(j/count-.5)*(width-.128),below+.518,depth-.04),(.028,.891,.036),'steel','56594e')
        if number==1:
            self.laundry(x,y,width,depth)
        else:self.planter(x+.182,below+.877,depth+.048)

    def laundry(self,x,y,w,z):
        line=self.cable((x-.464*w,y-.038,z),(x+.466*w,y-.055,z),.058,.011,ASH,9)
        tones=['62808b','bd926f','7d5142','b3a98f','75847b']
        for j in range(3):
            a=line(.083+.298*j)
            b=line(.332+.298*j)
            length=.453+.258*self.rng.random()
            c=self.rng.choice(tones)
            def point(t,u):
                return add(mid(a,b,t),(.018*u,-u*length-.027*sin(t*pi),.034+.028*sin(t*10.5+.13*u)+.073*u*u))
            for t,v in pair(5):
                for u,r in pair(2):
                    pts=[point(t,u),point(v,u),point(v,r),point(t,r)]
                    n=unit(cross(sub(pts[3],pts[0]),sub(pts[1],pts[0])))
                    self.face(pts,n,'cloth',c,uv=[(t,u),(v,u),(v,r),(t,r)])
            self.fine=True
            for q in (point(.083,.0),point(.917,.0)):
                self.block(q,(.023,.107,.092),'steel',OAK)
            self.fine=False

    def planter(self,x,y,z):
        self.block((x,y,z),(.986,.187,.233),'steel','844f36')
        self.block((x,y+.105,z),(1.044,.046,.264),'steel','9f6848')
        self.block((x,y+.132,z),(.947,.031,.22),'steel','454335')
        for j in range(11):
            p=(x+self.rng.uniform(-.439,.439),y+.143,z+self.rng.uniform(-.048,.048))
            height=self.rng.uniform(.179,.384)
            tone=self.rng.choice(['636f35','798344','34613a','4d743e'])
            for a in (0.,1.27):
                l=(cos(a)*.113,0,sin(a)*.113)
                q=add(p,(self.rng.uniform(-.092,.092),height,self.rng.uniform(-.092,.092)))
                side=(.0,height*.537,.0)
                self.face([p,add(add(p,l),side),q,add(sub(p,l),side)],unit((-l[2],.065,l[0])),
                          'cloth',tone,uv=[(.5,1.),(1.,.5),(.5,0.),(.0,.5)])
            self.fine=True
            if j%2==0:
                self.block(q,(.059,.046,.068),'steel',self.rng.choice(['cb5936','cec071','d9b2a6']))
            self.fine=False

    def tall(self):
        w=self.w
        for s in (-1,1):
            x=s*w*.363
            self.block((x,(self.height+3.947)*.5,.159),(.173,self.height-4.137,.238),'steel',self.tint)
            for level in range(1,self.levels):
                y=level*3.45+.5
                if level%2==0:
                    self.block((x,y+.231,.261),(.338,.443,.199),'steel',self.light)
                    self.block((x,y+.299,.374),(.217,.089,.046),'room','ffc977')
                if self.side%2==1 and s==1:
                    self.block((w*.461,y+1.734,.202),(.088,3.169,.218),'steel','65787c')
        for level in range(2,self.levels):
            y=level*3.45+.5
            if self.side%2:
                self.block((0,y-.083,.263),(w-.47,.122,.171),'steel','6c7a77')
                self.block((0,y-.05,.359),(w*.417,.055,.048),'steel',self.light)
            elif level%2==1:
                self.block((w*.133,y,.237),(w*.414,.218,.338),'steel','687778')
                for x in (.0,.141,.262):
                    self.beam((x*w,y-.462,.137),(x*w,y-.079,.381),.065,.093,'steel',self.tint,RIGHT)
        # Individual glazed maintenance balconies along the blank side.
        if self.side%2==1:
            for j in range(1,min(4,self.levels-1)):
                self.balcony(-1.143 if j%2 else 1.994,3.45*j+1.879,2.46,j%2)
        else:
            self.balcony(.143*w,5.346,2.47,0)

    def roof(self,b):
        # Fit around the original penthouse, its 6.45 m aerial and beacon.
        h=self.height
        z=-1.8+b['d']*.23
        self.block((.6,h+1.887,-1.8),(b['w']*.47+.343,.143,b['d']*.46+.302),'steel',self.tint)
        self.block((.6,h+1.349,z+.121),(b['w']*.468,.149,.364),'steel',self.light)
        if self.i%3==0:
            # Older brick rooftops retain their rain tanks and feed pipes.
            x=-1.574
            for j in (-1,1):
                for k in (-1,1):
                    self.block((x+j*.694,h+2.413,-1.286+k*.697),(.101,.993,.107),'steel',IRON)
            self.block((x,h+2.911,-1.284),(1.956,.146,1.952),'steel','6f7470')
            self.lathe((x,h+2.972,-1.284),[(0,.847),(.154,1.007),(1.876,.996),(2.08,.721),(2.164,.263)],
                       'steel','7a6750',14)
            for y in (3.331,4.135,4.719):
                self.pipe((x,h+y,-1.284),(x,h+y+.073,-1.284),1.024,'steel',IRON,14)
            self.rod((x-.993,h+3.578,-1.284),(x-1.188,h+3.578,-1.284),.068,ASH)
            self.rod((x-1.188,h+3.578,-1.284),(x-1.188,h+1.839,-1.284),.061,ASH)
        else:
            self.block((-1.586,h+2.453,-.719),(2.763,1.076,1.452),'steel','717a74')
            self.block((-1.586,h+3.008,-.719),(2.871,.125,1.562),'steel','a2a091')
            for j in range(5):
                self.block((-1.586,h+2.151+j*.162,.073),(2.407,.089,.151),'steel',IRON)
            x=2.337
            self.pipe((x,h+1.898,-2.109),(x,h+3.093,-2.109),.326,'steel','5d6461',11)
            self.pipe((x,h+3.086,-2.109),(x,h+3.542,-2.109),.467,'steel','7a8482',11,.234)
        if self.levels>=5:
            for a in range(3):
                angle=a*2.094
                self.rod((1,h+5.092,.0),(1+2.372*cos(angle),h+1.971,2.297*sin(angle)),.018,ASH)
            for j in range(3):
                self.rod((.112+j*.23,h+5.619+j*.383,.0),(1.866-j*.221,h+5.619+j*.383,.0),.034,ASH)
        # A narrow rooftop edge visible against the sky.
        for side in (-1,1):
            for x in (-1,1):
                a=side*b['w']*.5
                z=x*b['d']*.5
                self.block((a,h+.421,z),(.203,.424,.191),'steel','586962')
                self.block((a,h+.64,z),(.166,.043,.146),'room','e3a958')
