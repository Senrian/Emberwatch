"""Close-up furnishings. All dimensions are metres in the building frame."""
from east29_structures import *
from math import copysign,exp

def turning(a,p,shape,material,colour,n=20,foot=True,lid=True):
    """Wheel-thrown profile, from foot to rim, with an optional hollow lip.
    Explicit normals follow the changing radius and continue around corners.
    """
    ring=[(cos(2*pi*j/n),0,sin(2*pi*j/n)) for j in range(n+1)]
    rows=[]
    v=0.
    for j,(h,r) in enumerate(shape):
        pa=shape[max(0,j-1)]
        pb=shape[min(len(shape)-1,j+1)]
        dy=pb[0]-pa[0];dr=pb[1]-pa[1]
        if j:v+=sqrt((h-pa[0])**2+(r-pa[1])**2)
        rows.append([(add(p,(d[0]*r,h,d[2]*r)),unit((d[0]*dy,-dr,d[2]*dy)),(i/n,-v)) for i,d in enumerate(ring)])
    for k in range(len(rows)-1):
        for i in range(n):
            q=(rows[k][i],rows[k][i+1],rows[k+1][i+1],rows[k+1][i])
            vertices,normals,uv=zip(*q)
            a.face(vertices,normals,material,colour,uv=uv)
    if foot:a.face([v[0] for v in rows[0][:-1]],(0,-1,0),material,colour,axes=(RIGHT,FWD))
    if lid:a.face([v[0] for v in rows[-1][:-1]],UP,material,colour,axes=(RIGHT,FWD))

def bent_tube(a,path,radii,colour,mat,n=9,inner=None):
    """Continuous joins around a curved handle or hollow teapot spout."""
    def ring(i,r):
        tangent=unit(sub(path[min(len(path)-1,i+1)],path[max(0,i-1)]))
        ax=unit(cross(tangent,FWD))
        return [unit(add(mul(ax,cos(2*pi*j/n)),mul(FWD,sin(2*pi*j/n)))) for j in range(n)]
    ends=[]
    for i,(p,radius) in enumerate(zip(path,radii)):
        ns=ring(i,radius)
        ends.append(([add(p,mul(normal,radius)) for normal in ns],ns))
    for k in range(len(path)-1):
        (a0,n0),(a1,n1)=ends[k],ends[k+1]
        for j in range(n):
            a.face([a0[j-1],a0[j],a1[j],a1[j-1]],[n0[j-1],n0[j],n1[j],n1[j-1]],mat,colour,
                   uv=[(j/n,k),(1./n+j/n,k),(1./n+j/n,k+1),(j/n,k+1)])
    if inner:
        outside,ns=ends[-1]
        inside=[add(path[-1],mul(normal,inner)) for normal in ns]
        normal=unit(sub(path[-1],path[-2]))
        for j in range(n):
            a.face([outside[j-1],outside[j],inside[j],inside[j-1]],normal,mat,colour,axes=(FWD,UP))
        a.face(inside,normal,'shade','281515',axes=(FWD,UP))

def tea_service(a,x,y,z):
    # A round dark bamboo tray with two dividers, standing on short feet.
    cx=x-.149
    a.softbox((cx,y+.017,z),(.717,.034,.454),.015,'6f4327','wood')
    for side in (-1,1):
        a.softbox((cx,y+.039,z+side*.217),(.714,.039,.023),.009,'986b3a','wood')
        a.softbox((cx+side*.347,y+.039,z),(.022,.039,.416),.008,'986b3a','wood')
    for k in range(11):
        a.patio(cx,y+.035,z+(k-5)*.033,.643,.013,'422419','wood')
    # Ivory tea cups, glazed foot, gilt lip, blue trim and visible liquor.
    material='porcelain'
    for s in (-1,1):
        p=(x-.386,y+.037,z+.101*s)
        turning(a,p,[(0,.039),(.004,.043),(.012,.043),(.021,.054),(.04,.063),(.073,.066),
                (.081,.069),(.085,.067),(.085,.062),(.071,.059),(.029,.046),(.018,.041)],
                material,'f3e7c6',20)
        for h,r,d,c in [(.071,.0666,.004,'426276'),(.08,.069,.002,'cc9d52'),(.052,.058,.004,'945020')]:
            px,py,pz=p
            a.pipe((px,py+h,pz),(px,py+h+d,pz),r,material,c,20,cap=h==.052)
    # Small round-bodied Yixing pot. Its lid, knob, spout and ear handle
    # are individually shaped to catch the pool of light on the tray.
    p=(x-.097,y+.038,z)
    clay='a35d36'
    turning(a,p,[(0,.069),(.006,.075),(.014,.075),(.026,.092),(.043,.113),(.068,.126),
             (.102,.131),(.132,.127),(.157,.109),(.173,.088),(.181,.084),(.189,.087)],
             material,clay,26)
    turning(a,p,[(.188,.078),(.192,.094),(.199,.096),(.205,.082),(.222,.049),(.226,.027),
                 (.231,.019),(.238,.028),(.247,.03),(.256,.022),(.259,.009)],material,'b57647',22)
    px,py,pz=p
    a.pipe((px,py+.185,pz),(px,py+.19,pz),.089,'steel','6e3b23',24)
    points=[(.088,.064,.042),(.133,.074,.037),(.158,.094,.03),(.176,.123,.024),
            (.188,.151,.022),(.201,.174,.021),(.215,.183,.024),(.227,.189,.025)]
    bent_tube(a,[add(p,(u,v,0)) for u,v,r in points],[r for u,v,r in points],clay,material,13,.016)
    handle=[add(p,(-.114-.071*sin(pi*j/16),.112+.079*cos(pi*j/16),0)) for j in range(17)]
    handle[0]=add(p,(-.079,.179,0))
    handle[-1]=add(p,(-.092,.044,0))
    bent_tube(a,handle,[.014+.004*abs(sin(j*pi/16)) for j in range(17)],'9f5f36',material,9)
    # Tea caddy and a dog-eared volume beside the tray.
    p=(x+.487,y+.004,z-.273)
    turning(a,p,[(.0,.079),(.005,.089),(.147,.089),(.156,.086),(.161,.092),(.19,.092),
                 (.198,.084),(.198,.061),(.195,.056)],'steel','6a805b',20)
    for h in (.021,.127,.166):a.pipe(add(p,(0,h,0)),add(p,(0,h+.006,0)),.093,'steel',GOLD,19,cap=False)
    a.blister(p[0],y+.081,p[2]+.092,.077,.082,.014,'e5d8bc','paper')
    a.plane(p[0],y+.083,p[2]+.095,.011,.043,'976a41','paper')
    a.plane(p[0]+.021,y+.062,p[2]+.097,.009,.013,'963e25','paper')
    a.box((x+.379,y+.026,z+.294),(.324,.046,.217),'e1d5b8','paper')
    for h in (.004,.051):a.softbox((x+.379,y+h,z+.294),(.34,.008,.23),.003,'9c5041','paper')
    a.softbox((x+.221,y+.028,z+.293),(.027,.059,.229),.011,'724832','paper')
    a.patio(x+.382,y+.056,z+.239,.134,.035,'d4c292','paper')
    a.patio(x+.457,y+.057,z+.294,.013,.136,'ac9767','paper')

def couch_pad(a,p,size,c,angle=0.,loft=.38,dent=.0,corner=0.,n=24):
    """Superelliptical sewn cushions. The stitched perimeter follows a
    raised welt; a relaxed centre and small wrinkles catch grazing light.
    Local X goes through the depth, local Y is up and Z is the width.
    """
    depth,h,w=(d*.5 for d in size)
    def cp(v,k):
        return copysign(abs(v)**k,v)
    def orient(x,y,z):
        return (x*cos(angle)+y*sin(angle),y*cos(angle)-x*sin(angle),z)
    def point(u,t):
        # Sample the four sides evenly, then clamp the corners to a soft radius.
        co=cos(u);si=sin(u)
        height=cp(si,loft);width=cp(co,loft)
        edge=(1.-abs(t)**3)**.356
        wave=sin(u*8.0+p[2]*2.67)+.641*sin(u*13.32+2.637)
        x=depth*t*(1.-.021*wave*edge**9)
        x*=1.-dent*exp(-edge*edge*52.14)
        y=h*height*edge
        z=w*width*edge
        # Pinched corners and a slight diagonal compression.
        x*=1.-.227*corner*abs(width*height)**4
        y+=corner*h*.094*width*edge
        z+=corner*w*.049*height*edge
        vec=orient(x,y,z)
        return add(p,vec)
    def normal(u,t):
        if abs(t)>.9988:return orient(copysign(1.,t),0,0)
        n=unit(cross(sub(point(u+.002,t),point(u-.002,t)),sub(point(u,t+.0002),point(u,t-.0002))))
        if dot(n,sub(point(u,t),p))<0:n=mul(n,-1)
        return n
    steps=[-1.,-.992,-.945,-.831,-.618,-.321,-.047,.047,.321,.618,.831,.945,.992,1.]
    rows=[]
    for t in steps:
        row=[]
        for i in range(n+1):
            u=i*2*pi/n
            q=point(u,t)
            norm=normal(u,t)
            if abs(t)<.05:q=add(q,mul(norm,.0027))
            row.append((q,norm,((q[2]+.37*q[0])*1.1,(q[1]+.41*q[0])*1.1)))
        rows.append(row)
    for j in range(len(rows)-1):
        ink=tint(c,1.221) if steps[j]==-.047 else c
        for i in range(n):
            v=[rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i]]
            if j==0:v=v[1:]
            if j==len(rows)-2:v=v[:-1]
            points,normals,uv=zip(*v)
            a.face(points,normals,'woven',ink,uv=uv)

def chair(a,x,z,rot,variant,back=True):
    # An ash dining chair with splayed legs, turned joints, a ribbon back,
    # padded seat and under-seat stretcher. Its front points along +Z.
    a.set_frame((x,0,z),rot)
    timber=['a36b45','875237','8f603d'][variant]
    pad=['8b9166','ce9a66','69918a'][variant]
    for s in (-1,1):
        for t in (-1,1):
            a.pipe((.198*s,.081,.195*t),(.169*s,.472,.153*t),.021,'wood',timber,10,.03)
            a.pipe((.198*s,.073,.195*t),(.198*s,.093,.195*t),.022,'steel','5c5343',9)
        a.rod((s*.182,.261,-.176),(s*.182,.261,.173),.014,timber,'wood',7)
        a.softbox((s*.177,.433,0),(.036,.074,.373),.008,timber,'wood')
        a.softbox((0,.433,s*.166),(.344,.075,.038),.008,timber,'wood')
        if back:
            a.pipe((s*.171,.438,-.153),(s*.195,.977,-.247),.025,'wood',timber,10,.026)
    a.rod((-.178,.286,.017),(.178,.286,.017),.017,timber,'wood',7)
    a.softbox((0,.492,0),(.49,.063,.456),.026,timber,'wood')
    # Elliptical thin seat pads shaped to the frame.
    a.softbox((0,.545,.013),(.433,.068,.374),.03,pad,'woven')
    if back:
        def bar(u):
            return ((u-.5)*.516,.966-.034*sin(u*pi),-.228-.042*sin(pi*u))
        for l,r in pair(9):
            a.beam(bar(l),bar(r),.084,.045,'wood',timber)
        for k in (-1,0,1):
            a.beam((k*.078,.473,-.155),(k*.092,.929,-.228-.038*(1.-abs(k)*.22)),.051,.022,'wood',timber)
        for s in (-1,1):
            a.pipe((s*.193,.947,-.225),(s*.193,.947,-.22),.009,'steel',GOLD,8)
    a.set_frame()

def tea_table(a,x,y,z,variant):
    a.softbox((x,y-.049,z),(1.521,.097,1.082),.023,'ae7c50','wood')
    a.softbox((x,y-.116,z),(1.46,.052,1.025),.019,'895733','wood')
    a.softbox((x,y-.186,z),(1.321,.178,.916),.021,PINE,'wood')
    for s in (-1,1):
        for d in (-1,1):
            xx=x+.593*s;zz=z+.367*d
            a.softbox((xx,.408,zz),(.103,.648,.109),.018,PINE,'wood')
            a.softbox((xx,.121,zz),(.117,.08,.124),.012,'815439','wood')
        a.box((x,.497,z+.372*s),(1.217,.063,.063),'895933','wood')
        a.softbox((x,y-.201,z+s*.476),(.624,.121,.037),.011,'8d5938','wood')
        a.box((x,y-.186,z+s*.497),(.17,.034,.028),GOLD,'steel')
    chair(a,x,z-1.088,0,variant)
    chair(a,x+1.16,z+.193,-pi*.5,variant)

def blossom_vase(a):
    p=(-2.078,.079,-4.953)
    turning(a,p,[(0,.181),(.029,.198),(.062,.195),(.119,.244),(.215,.272),(.338,.264),
                (.463,.218),(.53,.147),(.593,.084),(.673,.071),(.729,.089),(.744,.084),(.746,.069),
                (.725,.065),(.671,.058)],'porcelain','749780',22)
    a.pipe(add(p,(0,.676,0)),add(p,(0,.688,0)),.074,'steel',GOLD,20,cap=False)
    # A sparse arrangement of decorative stems, each with layered petals.
    for j in range(6):
        tip=add((-2.068,.728,-4.946),(.248*sin(j),.676+.176*cos(j),.139*cos(2.41*j)))
        foot=(-2.073,.797,-4.941)
        a.rod(foot,tip,.006,'66763d','steel',6)
        for s in (-1,1):
            at=mid(foot,tip,.31+.179*s)
            off=(s*.102,.074,.037*sin(j+s))
            a.face([at,add(mid(at,add(at,off)),(.011,.026,-.029)),add(at,off),
                    add(mid(at,add(at,off)),(-.011,-.021,.026))],UP,'leaf','788442')
        for j2 in range(7):
            ang=(j2+.3*j)*2*pi/7.
            d=(cos(ang),0,sin(ang));side=(-sin(ang),0,cos(ang))
            p0=add(tip,mul(d,.036))
            points=[tip,add(add(p0,mul(side,.027)),(0,.008,0)),add(add(p0,mul(d,.022)),(0,.031,0)),
                    add(add(p0,mul(side,-.027)),(0,.008,0))]
            a.face(points,UP,'leaf','e4aa76' if j%2 else 'eedcb8')
        a.pipe(tip,add(tip,(0,.017,0)),.015,'paper','ab7533',6)


def upholstered(a,p,size,r,c,n=3):
    """True rounded corners shared by the sofa hull, arms and pads."""
    axes=(RIGHT,UP,FWD)
    half=[d*.5-r for d in size]
    def round_face(origin,ns):
        a.face([add(origin,mul(n0,r)) for n0 in ns],ns,'woven',c)
    for i in range(3):
        j=(i+1)%3;k=(i+2)%3
        for s in (-1,1):
            offset=mul(axes[i],s*size[i]*.5)
            points=[add(add(add(p,offset),mul(axes[j],u*half[j])),mul(axes[k],v*half[k])) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]
            a.face(points,mul(axes[i],s),'woven',c)
            for t in (-1,1):
                jn=mul(axes[j],s);kn=mul(axes[k],t)
                center=add(add(p,mul(jn,half[j])),mul(kn,half[k]))
                for u,v in pair(n):
                    ns=[unit(mid(jn,kn,angle)) for angle in (u,v,v,u)]
                    q=[add(add(center,mul(ns[m],r)),mul(axes[i],direction*half[i])) for m,direction in enumerate((1,1,-1,-1))]
                    a.face(q,ns,'woven',c,axes=(axes[i],unit(sub(kn,jn))))
    for i in (-1,1):
        for j in (-1,1):
            for k in (-1,1):
                center=add(p,(i*half[0],j*half[1],k*half[2]))
                def norm(u,v):return unit((i*u,j*v,k*(n-u-v)))
                for u in range(n):
                    for v in range(n-u):
                        round_face(center,[norm(u,v),norm(u+1,v),norm(u,v+1)])
                        if u+v+1<n:round_face(center,[norm(u+1,v+1),norm(u+1,v),norm(u,v+1)])
