"""Walkable public halls, arena and sky terrace.

All markers in this module use the landmark's local coordinates, with the
main public entrance at +Z. The game binds the lifts and media surfaces.
"""
from east29_structures import *
from east29_structures_prints import print_scene
from east29_structures_public import Court

PORTAL=2.137
SPAN=PORTAL*2
HEAD=3.688
FLOOR=.068
TIMBER='916444'
BRASS='b9955f'
PALE='c9c3ac'
SLAB='7c837e'

def foyer_mass(a,w,back,front,top,inside,rear,ceiling,c,mat):
    """Wrap occupied rooms rather than hiding a solid box behind a doorway."""
    a.lod=FAR
    wing=.5*(w-inside)
    d=front-back
    for s in (-1,1):
        a.box((s*(inside+wing)*.5,top*.5,(back+front)*.5),(wing,top,d),c,mat,True)
    a.box((0,top*.5,(back+rear)*.5),(inside,top,rear-back),c,mat,True)
    a.box((0,(ceiling+top)*.5,(front+rear)*.5),(inside,top-ceiling,front-rear),c,mat,True)
    forewall(a,inside,ceiling,front,.418,c,mat)

def forewall(a,w,h,front,d,c,mat):
    for s in (-1,1):
        a.box((s*(w+SPAN)*.25,h*.5,front-d*.5),((w-SPAN)*.5,h,d),c,mat,True)
    a.box((0,(h+HEAD)*.5,front-d*.5),(SPAN,h-HEAD,d),c,mat,True)

def shopglass(a,w,y,z,h,c,n):
    # The centre of the original facade is a physical passage. Two
    # opaque flanks and a high transom leave the view through it open.
    span=(w-SPAN)*.5
    for s in (-1,1):
        a.surface(s*(w+SPAN)*.25,y,z,span,h,c,'tower',round(span/1.79),n)
    hi=y+h*.5
    a.surface(0,(hi+HEAD)*.5,z,SPAN,hi-HEAD,c,'tower',3,max(1,n-1))

def passage(a,z,w,h,depth):
    """Folded aluminium sliding leaves are pulled clear of the centre."""
    a.lod=MID
    wall_z=z-depth*.5+.023
    for s in (-1,1):
        a.box((s*(PORTAL+.028),HEAD*.5,wall_z),(.204,HEAD,depth+.253),ALU,'steel')
        side=(w-SPAN)*.5
        x=s*(PORTAL+side*.5)
        a.blister(x,h*.5+.074,z,side,h,.297,SLATE)
        a.surface(x,h*.5+.074,z+.034,side-.116,h-.231,GLASS,'tower',1,1)
        a.rail((x,h*.5+.074,z+.041),side,h,.077,.112,ALU)
        x=s*(PORTAL+min(.59,side*.5))
        a.rail((x,1.873,z+.178),min(1.147,side-.047),3.564,.068,.093,SILVER)
        a.rod((s*(PORTAL+.18),1.023,z+.314),(s*(PORTAL+.18),2.216,z+.314),.033,GOLD)
        a.blister(x,1.192,z+.204,min(1.126,side-.074),.084,.139,'9f9e88')
    a.box((0,HEAD+.061,wall_z),(SPAN+.2,.167,depth+.274),SLAB,'steel')
    a.blister(0,(h+HEAD)*.5+.063,z,SPAN,h-HEAD+.132,.317,SLATE)
    a.surface(0,(h+HEAD)*.5+.061,z+.043,SPAN-.152,h-HEAD-.127,GLASS,'tower',3,1)
    a.blister(0,HEAD+.191,z+.294,w-.082,.26,.446,'7f908f')
    a.blister(0,HEAD+.167,z+.337,1.426,.203,.082,SLATE)
    a.blister(0,HEAD+.143,z+.378,.416,.092,.061,INK)
    a.blister(0,HEAD+.14,z+.423,.049,.047,.049,'9fe3b4','lamp')
    a.blister(0,HEAD-.049,z+.246,SPAN-.238,.053,.221,WARM,'lamp')
    a.patio(0,.081,z-.418,SPAN-.119,depth+.223,'515655','plaster')
    a.lod=NEAR
    for j in range(11):
        a.patio(0,.085,z-.108-j*depth*.082,SPAN-.24,.023,ALU)
    a.lod=MID

def panels(a,w,h,y,z,spacing,c,mat='wood'):
    # A narrow dark reveal between each pair of panels.
    n=max(1,round(w/spacing))
    a.blister(0,y,z,w,h,.059,c,mat)
    for j in range(1,n):
        a.plane((j/n-.5)*w,y,z+.013,.021,h,tint(c,.514),'shade')
    a.blister(0,y-h*.5+.138,z+.053,w,.267,.122,SLATE,'stone')
    a.blister(0,y+h*.5-.131,z+.103,w,.241,.192,c,'wood')
    a.blister(0,y+h*.5-.269,z+.11,w-.128,.052,.222,WARM,'lamp')

def ceiling(a,w,back,front,h,step,amber):
    d=front-back
    z=(front+back)*.5
    a.lod=MID
    a.box((0,h+.022,z),(w,.163,d),'c9c7b5','plaster')
    a.box((0,h-.157,z),(w-.886,.176,d-1.136),'a8a99e','plaster')
    for s in (-1,1):
        a.box((s*(w*.5-.841),h-.298,z),(.338,.222,d-1.371),SLATE,'steel')
        a.box((0,h-.297,z+s*(d*.5-.893)),(w-1.362,.22,.291),SLATE,'steel')
        a.box((s*(w*.5-.846),h-.416,z),(.168,.044,d-1.6),amber,'lamp')
        a.box((0,h-.418,z+s*(d*.5-.891)),(w-1.609,.039,.108),amber,'lamp')
    n=max(2,round(d/step))
    for j in range(1,n):
        p=back+d*j/n
        a.box((0,h-.271,p),(w-2.147,.157,.132),ALU,'steel')
        for s in (-1,1):
            xx=s*w*.241
            a.box((xx,h-.393,p),(w*.379,.139,.377),SLATE,'steel')
            a.box((xx,h-.482,p),(w*.363,.048,.197),amber,'lamp')
    a.lod=NEAR
    for j in range(1,round(w/2.37)):
        xx=(j/round(w/2.37)-.5)*w
        a.box((xx,h-.261,z),(.039,.067,d-2.24),'8f9086','steel')

def lobby_floor(a,w,back,front,h,colour,border):
    a.lod=MID
    z=(back+front)*.5
    d=front-back
    a.patio(0,FLOOR,z,w,d,colour,'stone')
    for s in (-1,1):
        a.patio(s*(w*.5-.783),FLOOR+.004,z,.327,d-1.138,border,'stone')
        a.patio(0,FLOOR+.006,z+s*(d*.5-.783),w-1.142,.338,border,'stone')
        a.patio(s*3.241,FLOOR+.005,z,.132,d-1.853,border,'stone')
        a.patio(s*3.396,FLOOR+.006,z,.042,d-1.969,BRASS)
    a.lod=NEAR
    for axis in (0,1):
        extent=w if axis==0 else d
        divisions=round(extent/1.857)
        for j in range(1,divisions):
            p=(j/divisions-.5)*extent
            if axis==0:a.patio(p,FLOOR+.002,z,.018,d-.052,'87877d')
            else:a.patio(0,FLOOR+.002,z+p,w-.063,.018,'87877d')
    a.lod=MID
    # Soft interior wall liners face into the space.
    for s in (-1,1):
        a.set_frame((s*w*.5,.0,z),-s*pi*.5)
        panels(a,d-.031,h-.081,h*.5,.096,2.657,'d5c9af','stone')
    a.set_frame((0,0,front),pi)
    for s in (-1,1):
        width=(w-SPAN)*.5
        a.blister(s*(w+SPAN)*.25,h*.5,.025,width,h-.033,.132,'cabba3','stone')
        a.blister(s*(w+SPAN)*.25,1.179,.082,width,.227,.078,border)
        a.blister(s*(w+SPAN)*.25,.19,.089,width,.317,.129,SLATE,'stone')
        a.blister(s*(PORTAL+.094),HEAD*.5,.194,.18,HEAD,.252,ALU)
    a.blister(0,(h+HEAD)*.5,.076,SPAN,h-HEAD,.161,'d5cdb4','stone')
    a.blister(0,HEAD+.407,.239,2.786,.488,.294,'286158')
    a.blister(0,HEAD+.422,.256,.889,.216,.084,'83d2a1','lamp')
    a.set_frame()

def front_desk(a,x,z,width=5.868):
    a.lod=MID
    a.box((x,.513,z),(width,.859,1.194),'926341','wood',True)
    a.box((x,.996,z),(width+.182,.126,1.301),PALE,'stone')
    a.box((x,1.097,z+.471),(width+.312,.19,.498),'bcaf95','stone')
    a.blister(x,.297,z+.637,width-.207,.196,.094,SLATE)
    a.blister(x,.421,z+.644,width-.297,.047,.214,'efbd7a','lamp')
    for s in (-1,1):
        px=x+s*width*.229
        a.box((px,1.229,z),(.133,.316,.139),CHAR,'steel')
        a.softbox((px,1.521,z),(.907,.469,.076),.035,'303535')
        a.blister(px,1.539,z+.069,.371,.114,.069,'5c605b')
    a.lod=NEAR
    for j in range(round(width/.151)):
        px=x-width*.458+j*.14
        a.plane(px,.697,z+.606,.038,.467,'593e2a','shade')
    a.blister(x,1.387,z+.54,.743,.361,.111,'3b4f4d')
    a.plane(x,1.446,z+.551,.424,.037,BRASS,'paper')
    a.plane(x,1.336,z+.552,.517,.029,WHITE,'paper')
    for k in range(4):
        a.patio(x+.871,1.197+k*.006,z+.463,.341,.293,tint(WHITE,.84+k*.034),'paper',k*.081)
    a.lod=MID

def bench(a,x,z,w=3.764):
    a.lod=MID
    a.solid((x,.479,z),(w,.814,.921))
    a.box((x,.242,z),(w-.254,.327,.842),'6c5844','wood')
    a.softbox((x,.501,z),(w,.262,.959),.083,'8d8169','cloth')
    a.softbox((x,.751,z-.417),(w,.594,.178),.061,'645b4d','cloth')
    a.lod=NEAR
    for s in (-1,1):
        a.softbox((x+s*w*.463,.659,z),(.211,.326,.872),.043,'776755','cloth')
        a.softbox((x+s*w*.273,.804,z-.279),(.573,.487,.227),.103,'a48763' if s<0 else '466562','cloth')
    a.lod=MID

def greenery(a,x,z,h=2.018):
    a.lod=MID
    a.solid((x,h*.182,z),(.557,h*.392,.564))
    a.plant((x,.074,z),h,.347,'396844','74604b')

def indoor_sign(a,x,y,z,width,colour):
    a.lod=MID
    a.blister(x,y,z,width,.679,.102,colour)
    a.rail((x,y,z+.012),width,.691,.028,.063,BRASS)
    a.blister(x,y+.364,z+.093,width+.113,.081,.247,SLATE)
    a.blister(x,y+.311,z+.089,width-.118,.029,.179,WARM,'lamp')

def elevator(a,x,y,z,width=4.138):
    """z is the accessible front face, y is the landing level."""
    a.lod=MID
    a.box((x,y+1.755,z-.847),(width,3.489,1.491),'66665b','steel',True)
    a.blister(x,y+1.784,z-.052,width-.057,3.451,.189,'474c48')
    a.blister(x,y+1.594,z+.002,2.904,3.171,.218,'393f3c')
    a.rail((x,y+1.561,z+.059),2.887,3.127,.138,.176,'ae925f')
    for s in (-1,1):
        xx=x+s*.657
        a.blister(xx,y+1.531,z+.012,1.289,2.893,.092,'8b948f')
        a.plane(xx,y+1.928,z+.021,1.271,.039,'b4ad9c')
        a.plane(xx,y+1.819,z+.023,1.27,.043,'b4ad9c')
        a.blister(x+s*1.673,y+1.346,z+.043,.237,.664,.128,SLATE)
        a.disc(x+s*1.673,y+1.413,z+.059,.071,'e4b96a','bulb',10)
        a.disc(x+s*1.673,y+1.264,z+.059,.054,ALU,'steel',10)
    a.blister(x,y+3.299,z+.138,3.148,.291,.277,'324745')
    a.blister(x,y+3.478,z+.174,width-.364,.099,.261,WARM,'lamp')
    a.patio(x,y+.018,z+.156,3.004,.287,SLATE)
    for k in range(4):a.patio(x,y+.021,z+.079+k*.067,2.866,.026,ALU)

def tower_lobby(a):
    entrance_z=21.6735
    a.lod=MID
    lobby_floor(a,35.804,-12.544,entrance_z,8.913,'b8b5a8','565f60')
    ceiling(a,35.804,-12.544,entrance_z,8.913,4.826,'f6dcad')
    a.lod=MID
    panels(a,35.661,8.823,4.488,-12.427,1.757,'8a7159')
    # A pair of brushed metal shafts flanks the direct observation lift.
    a.box((0,4.493,-10.453),(14.441,8.851,4.341),'775943','wood',True)
    a.blister(0,6.437,-6.971,14.452,4.921,1.523,'a99f85','stone')
    for x in (-4.402,0,4.402):
        elevator(a,x,.068,-6.923)
        a.blister(x,3.773,-6.952,4.156,.513,1.44,'68543f','wood')
    for s in (-1,1):
        for x in (2.188,6.649):
            a.blister(s*x,1.959,-6.865,.331,3.891,1.574,TIMBER,'wood')
            a.solid((s*x,2.001,-7.644),(.37,3.819,1.497))
        a.blister(s*7.067,2.024,-7.032,.569,3.937,1.493,TIMBER,'wood')
        a.solid((s*7.067,1.96,-7.646),(.597,3.911,1.39))
        greenery(a,s*8.066,-7.391,2.38)
        for i in range(11):
            xx=s*(2.511+.398*i)
            a.blister(xx,6.373,-6.758,.127,4.779,.317,'736248','wood')
        # The far walls contain conference corridors behind tinted glass.
        a.surface(s*12.411,3.574,-12.386,8.221,6.634,'4a6669','tower',5,2)
        a.rail((s*12.411,3.569,-12.353),8.327,6.745,.121,.144,SLATE)
    indoor_sign(a,0,5.183,-6.746,5.074,'375358')
    # A suspended radial light sculpture over a concentric stone inlay.
    for j in range(24):
        t=j*2.*pi/24.
        u=(j+1)*2.*pi/24.
        def point(t,r,h):
            return (cos(t)*r,h,4.432+sin(t)*r)
        h=6.312+.556*sin(t*3.87)
        p=point(t,2.679,h)
        a.rod(p,point(t,2.679,8.588),.018,GREY,'steel',5)
        a.pipe(p,add(p,(0,-.631,0)),.077,'lamp',WARM,7)
        a.pipe(p,add(p,(0,.163,0)),.097,'steel',BRASS,7)
        for r in (1.809,2.691):
            a.face([point(t,r,.078),point(t,r+.101,.078),point(u,r+.101,.078),point(u,r,.078)],UP,'steel',BRASS)
            a.beam(point(t,r,7.213),point(u,r,7.213),.097,.113,'steel',BRASS)
    for s in (-1,1):
        for z in (-3.613,11.157):
            x=11.342*s
            a.pipe((x,.056,z),(x,8.852,z),.752,'stone','c4bca4',14)
            a.solid((x,4.42,z),(1.54,8.786,1.54))
            for yy in (.39,8.11):
                a.pipe((x,yy-.237,z),(x,yy+.113,z),.876,'steel','826f53',13)
                a.pipe((x,yy+.092,z),(x,yy+.167,z),.884,'lamp',WARM,13)
        a.blister(s*10.047,4.519,-12.143,1.871,.391,.177,SLATE)
        bench(a,s*12.131,17.551,5.928)
        greenery(a,s*15.96,17.636)
        greenery(a,s*4.641,18.298)
    front_desk(a,-8.234,4.191,6.551)
    bench(a,10.731,1.652,5.976)
    a.set_frame((10.731,0,6.667),pi)
    bench(a,0,0,5.976)
    a.set_frame()
    a.box((10.738,.342,4.158),(3.321,.534,1.278),'ab9369','wood',True)
    a.box((10.738,.638,4.158),(3.387,.089,1.356),'d7ceb9','stone')
    a.lod=NEAR
    for j in range(3):
        a.patio(10.338,.693+j*.009,4.137,.637,.406,tint('9e5e40',1.-j*.132),'paper',.13*j)
    a.plant((11.42,.681,4.119),.746,.16,'446343','9d7151')
    # Alternate wall grain and light strips lend scale to the hall.
    for s in (-1,1):
        a.set_frame((s*17.902,.0,4.217),-s*pi*.5)
        for i in range(-5,6):
            x=i*2.802
            a.blister(x,4.212,.251,.177,7.934,.242,BRASS,'steel')
            a.blister(x,4.216,.279,.087,7.717,.113,'f6cf8c','lamp')
    a.set_frame()
    a.lod=MID

def telescope(a):
    x=-12.289
    z=2.617
    y=177.58
    a.lod=MID
    a.solid((x,y+.73,z),(.376,1.454,.361))
    a.lathe((x,y,z),[(0,.462),(.079,.484),(.176,.237),(.248,.132),(1.067,.091),
                       (1.137,.164),(1.214,.153)],'steel','456165',12)
    for s in (-1,1):
        a.pipe((x+s*.177,y+1.127,z),(x+s*.177,y+1.414,z),.059,'steel',ALU,9)
        a.pipe((x+s*.091,y+1.431,z-.24),(x+s*.095,y+1.372,z+.394),.085,'steel',SLATE,10,.132)
        a.pipe((x+s*.095,y+1.37,z+.379),(x+s*.095,y+1.371,z+.423),.136,'steel',ALU,10)
        a.pipe((x+s*.094,y+1.373,z+.41),(x+s*.094,y+1.37,z+.438),.105,'steel','2a4751',10)
        a.pipe((x+s*.093,y+1.43,z-.296),(x+s*.091,y+1.43,z-.207),.072,'steel',INK,9)

def skydeck(a):
    # The view deck is independent of the rooftop service cap below it.
    # Interior sight lines remain unobstructed, with a transparent barrier.
    a.lod=FAR
    x=-19.019
    y=177.58
    z=-3.831
    a.box((x,y-5.638,z),(14.942,10.522,13.821),'577474','steel')
    a.box((x,y-.467,z),(20.869,.934,18.72),'70807c','steel',True)
    a.box((x,y-.736,z),(21.123,.327,18.956),'bcc1b6','steel')
    a.box((x,y+2.162,z-5.343),(5.527,4.381,5.633),'60706b','steel')
    a.solid((x,y+2.139,z-5.356),(5.489,4.246,5.584))
    a.box((x,y+4.47,z-5.36),(6.175,.261,6.347),'b9bcb1','steel')
    a.lod=MID
    a.patio(x,y+.007,z,20.76,18.63,'b3ae99','stone')
    for side in range(4):
        theta=side*pi*.5
        d=8.797 if side%2==0 else 9.897
        w=19.792 if side%2==0 else 17.593
        a.set_frame((x+d*sin(theta),y,z+d*cos(theta)),theta)
        a.solid((0,1.441,0),(w+.158,2.917,.164))
        a.box((0,.164,0),(w,.311,.208),SLATE,'steel')
        a.box((0,1.403,0),(w+.16,.112,.168),ALU,'steel')
        a.box((0,1.299,-.073),(w,.047,.061),'9ad0c8','lamp')
        n=round(w/1.428)
        for j in range(n):
            u=((j+.5)/n-.5)*w
            a.box((u-w/(2*n),.749,0),(.073,1.31,.101),SLATE,'steel')
            a.surface(u,.814,0,w/n-.077,1.091,'9ac8c4','clear')
    a.set_frame()
    elevator(a,x,y+.007,-6.111)
    a.blister(x,y+3.888,-6.261,5.141,.632,.268,'3e4c4a')
    a.lod=MID
    for side in (-1,1):
        px=x+side*5.892
        a.set_frame((px,y,z-4.792),0.)
        bench(a,0,0,3.732)
        a.set_frame()
        a.pipe((x+side*9.631,y,z-8.526),(x+side*9.631,y+2.713,z-8.526),.081,'steel',SLATE,7)
        a.pipe((x+side*9.631,y+2.679,z-8.526),(x+side*9.631,y+2.923,z-8.526),.136,'red','d94231',7)
    telescope(a)
    a.lod=NEAR
    for j in range(19):
        a.patio(x+(j-9)*1.011,y+.013,z,.019,17.27,'79776c')
    for j in range(17):
        a.patio(x,y+.015,z+(j-8)*1.012,19.529,.021,'848175')
    for j in range(28):
        t=j*pi*2/28.
        d=(sin(t),0,cos(t))
        q=add((x,y+.022,z+3.217),mul(d,2.367))
        a.patio(q[0],q[1],q[2],.087,.478 if j%7==0 else .21,BRASS,'steel',t)
    a.lod=MID


def grand_piano(a):
    """Raised half lid, tapered frame, cast brass plate and working side."""
    a.set_frame((13.84,.068,-4.68))
    a.lod=MID
    a.solid((0,.631,-.408),(1.636,1.279,2.332))
    a.solid((0,.263,1.267),(.969,.537,.48))
    ebony='242529'
    rim=[(-.776,.651),(.771,.651),(.771,-.138),(.763,-.441),(.739,-.593),
         (.661,-.677),(.493,-.725),(.278,-.842),(.176,-1.119),(.073,-1.387),
         (-.048,-1.509),(-.247,-1.578),(-.459,-1.561),(-.633,-1.466),
         (-.728,-1.291),(-.776,-.967)]
    center=(-.226,.0,-.258)
    # A propped half-lid rises from the straight hinge on the bass side.
    def point(k,level):
        x,z=rim[k%len(rim)]
        if level==2:return (x,1.026+(.776+x)*.639,min(z,.172))
        return (x,.673 if level==0 else 1.006,z)
    centre_top=(center[0],1.026+(.776+center[0])*.639,center[2])
    for i in range(len(rim)):
        p,q,r,s=point(i,0),point(i+1,0),point(i+1,1),point(i,1)
        length0=sub(q,p)
        normal=unit(cross(length0,UP))
        a.face([p,q,r,s],normal,'steel',ebony)
        a.face([p,q,add(center,(0,.673,0))],mul(UP,-1),'steel',ebony)
        a.face([r,s,add(center,(0,1.006,0))],UP,'wood','a16e45')
        a.beam(s,r,.027,.041,'steel',BRASS)
        top1,top2=point(i,2),point(i+1,2)
        if length(sub(top1,top2))>.001:
            n=unit((-.639,1,.0))
            a.face([top1,top2,centre_top],n,'steel',ebony)
            a.face([top1,top2,centre_top],mul(n,-1),'wood','77482f')
            a.beam(top1,top2,.036,.041,'steel',ebony)
    a.rod((.424,1.017,-.168),(.543,1.847,-.143),.026,BRASS,'steel',7)
    for x,z in ((-.643,.418),(.643,.418),(-.347,-1.213)):
        a.lathe((x,.049,z),[(0,.068),(.116,.042),(.541,.066),(.594,.088),(.651,.087)],'steel',ebony,8)
        a.rod((x-.046,.062,z),(x+.046,.062,z),.062,BRASS,'steel',7,True)
    a.box((0,.782,.659),(1.493,.128,.379),ebony,'steel')
    a.box((0,.957,.427),(1.521,.158,.121),ebony,'steel')
    a.blister(0,.962,.496,.223,.047,.018,BRASS)
    a.softbox((0,.525,1.294),(.986,.119,.491),.041,'443731','steel')
    for s in (-1,1):a.box((.369*s,.27,1.298),(.073,.486,.353),ebony,'wood')
    a.lod=NEAR
    for j in range(52):
        x=(j-25.5)*.0272
        a.box((x,.854,.69),(.0251,.037,.302),'e4e1cc','steel')
        if j<51 and j%7 in (0,2,3,5,6):a.box((x+.0136,.892,.627),(.0157,.045,.181),'1c1d20','steel')
    for j in range(22):
        t=j/21.
        x=-.672+t*1.253
        a.rod((x,1.023,.152),(-.512+.814*t,1.021,-1.448+.799*t),.006,BRASS,'steel',4)
    a.box((0,.433,.121),(.124,.516,.125),ebony,'steel')
    for j in (-1,0,1):a.beam((j*.064,.163,.099),(j*.067,.133,.326),.033,.041,'steel',BRASS,RIGHT)
    a.set_frame()
    a.lod=MID

def bookshelf(a,x,z):
    a.set_frame((x,0,z),pi*.5)
    a.lod=MID
    a.box((0,1.789,.063),(4.478,3.421,.477),'73553e','wood',True)
    for j in (-1,0,1):
        xx=j*1.413
        a.blister(xx,1.733,.359,1.324,3.123,.101,'523e30','wood')
    for j in range(5):
        y=.329+j*.573
        a.blister(0,y,.727,4.318,.081,.429,TIMBER,'wood')
        a.lod=NEAR
        for k in (-1,0,1):
            xx=k*1.414
            colour=['6e3e32','a57751','8a967d','c2a675','577470','6a7258','46505c']
            for i in range(10):
                cx=xx+(i-4.5)*.121
                h=a.rng.uniform(.282,.464)
                ink=a.rng.choice(colour)
                a.plane(cx,y+.039+h*.5,.647,.111,h,ink,'paper')
                a.plane(cx,y+.116,.657,.089,.029,'dccaa4','paper')
                if i%3==0:a.plane(cx,y+.21,.653,.071,.093,PALE,'paper')
                a.patio(cx,y+.039+h,.512,.111,.266,'cfbf9f','paper')
                if i in (0,9):a.blister(cx,y+.039+h*.5,.649,.111,h,.311,ink,'paper')
        a.lod=MID
    a.blister(0,3.371,.741,4.533,.237,.619,'917255','wood')
    a.blister(0,3.217,.736,4.322,.069,.116,'ffd98e','lamp')
    a.solid((0,1.757,.539),(4.366,3.344,.371))
    a.set_frame()

def reading_table(a,x,z):
    a.lod=MID
    a.box((x,.513,z),(1.434,.89,3.847),TIMBER,'wood',True)
    a.box((x,.978,z),(1.642,.104,3.992),OAK,'wood')
    a.box((x,1.187,z),(.12,.296,3.863),TIMBER,'wood')
    for j in range(3):
        zz=z+(j-1)*1.206
        a.rod((x,1.209,zz),(x,1.819,zz),.021,BRASS)
        a.softbox((x,1.798,zz),(.647,.163,.289),.047,'517665')
        a.box((x,1.707,zz),(.584,.069,.247),WARM,'lamp')
        for s in (-1,1):
            xx=x+s*1.122
            a.box((xx,.333,zz),(.479,.529,.536),'72513e','wood',True)
            a.softbox((xx,.619,zz),(.523,.113,.561),.042,'7d8867','cloth')
            a.box((xx+s*.226,.864,zz),(.11,.517,.528),TIMBER,'wood')
            a.lod=NEAR
            px=x+s*.484
            hue=a.rng.choice(['ae6842','408286','718049','8a4538'])
            a.box((px,1.061,zz),(.334,.061,.277),hue,'paper')
            a.patio(px,1.096,zz,.286,.239,'d9ccb1','paper')
            for k in range(4):a.patio(px+(k-2)*.049,1.1,zz,.009,.163,'7b7156','paper')
            a.lod=MID

def travel_wall(a):
    """Landscape frames are empty mounts for the player's own snapshots.
    A small cut-paper print sits behind each projection as a fallback."""
    a.lod=MID
    a.blister(0,2.764,-14.696,22.731,5.236,.142,'c3bba9','stone')
    a.blister(0,4.743,-14.364,22.764,.141,.468,TIMBER,'wood')
    a.blister(0,4.624,-14.36,22.496,.078,.239,'fbdfa3','lamp')
    indoor_sign(a,0,4.,-14.57,9.469,'395551')
    for j in range(6):
        x=-9.+3.6*j
        a.blister(x,2.06,-14.629,3.482,2.081,.154,'795439','wood')
        a.rail((x,2.06,-14.576),3.427,2.031,.054,.088,BRASS)
        a.plane(x,2.06,-14.602,3.34,1.958,'dfd4be','paper')
        a.plane(x,2.06,-14.578,3.192,1.788,['c1be9c','9caeb3','c99877','9eae99','b5aeae','bc9681'][j],'paper')
        # Slim brass hanging hooks above each frame.
        for s in (-1,1):
            a.rod((x+s*.913,3.097,-14.621),(x+s*.913,4.641,-14.628),.014,BRASS,'steel',5)
        a.blister(x,.893,-14.552,.921,.189,.144,'646550')
        a.plane(x,.91,-14.54,.518,.043,PALE,'paper')
        a.lod=NEAR
        print_scene(a,(x,2.06,-14.573),3.192,1.788,j,.047)
        a.lod=MID
    for s in (-1,1):
        for j in range(6):
            x=s*(11.662+j*.439)
            a.blister(x,3.439,-14.328,.243,6.762,.491,'927454','wood')
        greenery(a,s*14.683,-13.607,2.14)

def suspended_scroll(a):
    a.lod=MID
    # Translucent effect achieved with spaced bamboo ribbons under a
    # warm central canopy, without transparent material or particles.
    for j in range(31):
        x=(j-15)*.413
        wave=.492*sin(x*1.131)+.437*cos(x*.733)
        y=6.337+wave
        p=(x,y,.56)
        q=(x+.412,y+.117*sin(x),3.634)
        a.beam(p,q,.237,.399,'wood','ae8157',RIGHT)
        a.rod((x,8.176,.617),p,.014,SLATE,'steel',4)
        a.rod((q[0],8.153,3.489),q,.014,SLATE,'steel',4)
        a.beam(add(p,(0,-.118,0)),add(q,(0,-.118,0)),.058,.074,'lamp','fbd08b',RIGHT)

def gallery(a):
    a.lod=MID
    lobby_floor(a,43.296,-14.87,15.887,8.411,'c5bca6','8b694f')
    ceiling(a,43.296,-14.87,15.887,8.411,4.284,'ffe4b6')
    a.lod=MID
    panels(a,43.116,8.287,4.237,-14.746,2.783,'997051')
    travel_wall(a)
    suspended_scroll(a)
    # Deep slatted acoustic wall behind the piano; alternating depths
    # break up reflected light along the entire length of the hall.
    a.set_frame((21.537,0,-3.841),-pi*.5)
    for j in range(47):
        xx=(j-23)*.333
        a.blister(xx,3.926,.174+.121*sin(j*.817),.217,7.54,.326,'9d7854','wood')
    a.set_frame()
    grand_piano(a)
    for j in range(4):bookshelf(a,-21.316,-10.55+4.734*j)
    for z in (-5.616,2.113):reading_table(a,-15.217,z)
    front_desk(a,-8.677,8.387,6.09)
    bench(a,-4.824,-6.492)
    bench(a,4.824,-6.492)
    for s in (-1,1):
        greenery(a,s*4.663,13.044,2.144)
        greenery(a,s*18.277,11.451,2.143)
    for j in range(2):
        a.set_frame((13.812,0,1.319+j*2.437),pi)
        bench(a,0,0,4.586)
    a.set_frame()
    a.lod=MID
    # Marble side aisle framing and bundled pendant lights.
    for s in (-1,1):
        for z in (9.863,-8.739):
            p=(s*11.494,.067,z)
            a.pipe(p,add(p,(0,8.241,0)),.591,'stone','b0a387',13)
            a.solid(add(p,(0,4.066,0)),(1.141,8.141,1.141))
            for h in (.183,7.452):
                a.pipe(add(p,(0,h,0)),add(p,(0,h+.257,0)),.648,'steel',BRASS,12)
    for x,z in ((-15.217,2.113),(-15.217,-5.616),(13.774,-4.32),(13.912,3.316),(-8.678,8.476)):
        a.rod((x,8.209,z),(x,4.221,z),.024,BRASS)
        a.lathe((x,3.927,z),[(.0,.594),(.103,.626),(.341,.457),(.502,.291)],'wood',TIMBER,11)
        a.pipe((x,3.881,z),(x,3.934,z),.527,'lamp',WARM,11)


def arena_bowl(a):
    # The envelope follows the ring's inner curve in horizontal slices.
    # Open an axial tunnel at +Z and an unobstructed rectangular court.
    a.lod=FAR
    for j in range(17):
        z=(j-8)*3.121
        radius=35.766*sqrt(max(.0,1.-(z/27.213)**2))
        if z<-16.6:
            a.solid((0,7.283,z),(radius*2,14.436,3.188))
            continue
        clear=25.289 if z<16.6 else 5.227
        for s in (-1,1):
            a.solid((s*.5*(radius+clear),7.283,z),(radius-clear,14.436,3.188))
    w=50.58
    d=32.774
    h=17.369
    a.box((0,h+.134,0),(w+.173,.317,d+.459),'48555a','steel',True)
    a.box((0,h*.5,-16.387),(w,h,.252),'745946','wood',True)
    for s in (-1,1):
        a.box((s*25.289,h*.5,0),(.213,h,d),'6d695e','steel')
        a.box((s*15.176,h*.5,16.387),(20.171,h,.23),'847862','wood',True)
        a.box((s*5.168,3.389,21.806),(.194,6.773,11.151),'4f646d','steel',True)
    a.box((0,11.864,16.387),(10.217,11.037,.246),'9b927f','wood',True)
    a.box((0,6.571,21.806),(10.403,.247,11.149),SLATE,'steel',True)

def arena_tunnel(a):
    a.lod=MID
    a.patio(0,.069,22.149,10.312,11.757,'888980','stone')
    for s in (-1,1):
        a.patio(s*2.011,.074,22.18,.094,11.304,'bb8b4a')
        a.patio(s*2.17,.074,22.18,.166,11.304,'604e34')
        a.set_frame((s*5.052,0,21.791),-s*pi*.5)
        panels(a,10.848,6.449,3.274,.146,1.482,'66827f','steel')
        a.blister(0,1.419,.203,10.746,.322,.179,'96623b','wood')
        for j in range(3):
            x=(j-1)*3.316
            a.blister(x,3.377,.226,2.387,2.872,.114,'344f5d')
            a.rail((x,3.377,.258),2.476,2.946,.059,.094,'c2bfab')
            for k in range(4):
                a.plane(x,2.303+k*.279,.267,1.736-.149*k,.083,'bed3be','paper')
            a.disc(x,3.918,.263,.606,'c36838','paper',17)
            for k in (-1,1):
                a.plane(x+.211*k,3.919,.27,.062,1.088,'743a29','paper')
            a.plane(x,3.919,.274,1.199,.063,'743a29','paper')
            a.blister(x,4.914,.378,2.73,.099,.381,WARM,'lamp')
    a.set_frame()
    for j in range(6):
        z=17.183+j*1.909
        a.box((0,6.333,z),(10.223,.284,.291),SLATE,'steel')
        a.box((0,6.172,z),(7.718,.072,.177),WHITE,'lamp')
    a.set_frame((0,0,16.617),.0)
    a.blister(0,5.292,.207,10.228,2.197,.341,'365059')
    indoor_sign(a,0,5.189,.274,6.247,'3b535a')
    a.set_frame()
    a.lod=MID
    a.blister(0,5.317,27.551,10.233,2.463,.276,'4a5d69')
    for s in (-1,1):
        a.blister(s*3.59,2.118,27.496,2.99,4.189,.171,'4a5a61','steel')
        a.blister(s*3.607,2.116,27.611,.174,3.948,.173,ALU)

def seat(a,p,tone):
    # The rolled front and curved back are a single moulded chair.
    x,y,z=p
    profile=[(.296,.38),(.222,.441),(-.134,.433),(-.238,.517),(-.271,.81),(-.313,.876)]
    for k in range(len(profile)-1):
        z1,h1=profile[k]
        z2,h2=profile[k+1]
        w1=.317-.047*(k==0)
        w2=.317-.043*(k==4)
        q=[(x-w1,y+h1,z+z1),(x+w1,y+h1,z+z1),(x+w2,y+h2,z+z2),(x-w2,y+h2,z+z2)]
        n=unit((0,z1-z2,h2-h1))
        a.face(q,n,'steel',tone)
        a.face(q,mul(n,-1),'steel',tint(tone,.686))

def stands(a,x,z,angle,columns,rows,tone):
    a.set_frame((x,0,z),angle)
    a.lod=MID
    span=columns*.744
    step=.873
    for j in range(rows):
        offset=-j*step
        h=.366+j*.533
        a.box((0,h*.5,offset),(span+.391,h,step+.005),'827d70','stone')
        a.solid((0,(h+.789)*.5,offset),(span+.263,h+.797,step))
        a.box((0,h+.262,offset-.129),(span,.158,.208),'5d6662','steel')
        a.box((0,h+.357,offset+.148),(span,.192,.271),'404d51','steel')
        a.box((0,h-.029,offset+.452),(span+.321,.091,.057),'cfb579','steel')
        for k in range(columns):
            xx=(k-(columns-1)*.5)*.744
            c=tone if (j+k//2)%5 else 'beaf8e'
            seat(a,(xx,h,offset),tint(c,.932+.091*sin(k+7.31*j)))
        for side in (-1,1):
            xx=side*(span*.5+.682)
            for k in (0,1):
                zz=offset+.213-k*.433
                a.box((xx,h*.5-.13325*(1-k),zz),(.984,h-.2665*(1-k),.437),'a29c86','stone',True)
                a.box((xx,h-.267*(1-k),zz+.193),(.943,.061,.086),CREAM,'stone')
        a.lod=NEAR
        for k in range(columns//3+1):
            a.box(((k-columns//6)*1.891,h+.231,offset),(.089,.447,.142),SLATE,'steel')
        a.lod=MID
    for side in (-1,1):
        xx=side*(span*.5+.104)
        a.rod((xx,1.264,.26),(xx,1.264+.533*(rows-1),-(rows-1)*step+.26),.053,ALU)
        for j in range(rows):
            a.rod((xx,.341+.533*j,-j*step+.26),(xx,1.288+.533*j,-j*step+.26),.046,ALU)
    a.set_frame()

def trusses(a):
    a.lod=MID
    for i in range(7):
        z=(i-3)*4.813
        a.box((0,15.44,z),(50.482,.249,.159),'657377','steel')
        a.box((0,17.131,z),(50.482,.284,.269),'778a90','steel')
        for j in range(18):
            x=(j-9)*2.798
            v=15.447 if j%2==0 else 17.139
            a.beam((x,v,z),(x+2.798,32.58-v,z),.171,.187,'steel','808881')
        for s in (-1,1):
            x=s*9.141
            a.box((x,15.196,z),(8.731,.284,.724),SLATE,'steel')
            a.box((x,15.027,z),(8.314,.082,.54),'dfe9e6','bulb')
    for s in (-1,1):
        a.pipe((s*20.351,13.316,-16.287),(s*20.351,13.316,16.246),.67,'steel',ALU,11)
        for k in range(5):
            z=(k-2)*6.315
            a.pipe((s*20.351,13.321,z-.136),(s*20.351,13.321,z+.138),.741,'steel',SLATE,10)
            a.rod((s*20.351,13.73,z),(s*20.351,17.313,z),.086,SLATE)
        a.set_frame((s*25.152,0,0),-s*pi*.5)
        a.blister(0,5.396,.163,32.361,9.981,.217,'775739','wood')
        a.surface(0,11.957,.164,31.979,5.176,'547880','tower',16,2)
        a.blister(0,9.243,.307,32.418,.397,.287,'3d565b')
        a.blister(0,7.818,.307,32.418,.219,.287,'3d565b')
        a.blister(0,8.543,.271,32.219,1.172,.155,'2d5f64')
        for j in range(12):
            x=(j-5.5)*2.591
            a.blister(x,5.663,.207,.099,4.066,.163,'b48558','wood')
        for j in range(7):
            xx=(j-3)*4.418
            a.box((xx,7.526,.378),(2.382,.074,.613),WHITE,'lamp')
            a.blister(xx,6.144,.354,2.178,2.673,.178,'53766f' if j%2==0 else 'a15b3e','cloth')
            a.disc(xx,6.449,.369,.481,'dfccb2','paper',14)
            a.plane(xx,5.493,.37,1.347,.078,WHITE,'paper')
        a.set_frame()
    # Scoreboard mask sits 35 mm behind the game-owned display.
    a.blister(0,8.571,-16.111,12.016,5.352,.352,'323d41')
    a.blister(0,8.571,-16.034,11.351,4.549,.143,'1d2e32','shade')
    a.rail((0,8.571,-16.053),11.734,4.951,.081,.133,ALU)
    a.blister(0,11.248,-15.683,12.097,.119,.532,'c9dccb','lamp')
    for s in (-1,1):
        xx=s*9.517
        a.blister(xx,8.719,-16.079,5.014,4.991,.289,'3b6165')
        for k in range(5):
            a.plane(xx,7.342+k*.511,-16.041,3.811-.361*k,.141,'d9d1b7')
        for i in range(4):
            a.blister(s*(13.033+i*2.517),8.271,-16.026,.157,11.964,.364,'ae8c60','wood')
        a.blister(s*14.617,8.541,-16.05,.61,5.149,.271,'a76547')
    a.set_frame((0.,0,16.198),pi)
    a.blister(0,8.746,.199,34.716,2.114,.371,'37575b')
    a.blister(0,7.636,.374,34.816,.131,.194,'e1c089','lamp')
    a.set_frame()

def basketball(a,x,y,z,phase):
    a.lod=NEAR
    p=(x,y,z)
    r=.121
    n=14
    tilt=phase*.76
    def normal(u,t):
        hx=cos(t)*cos(2*pi*u)
        hy=sin(t)
        return (hx*cos(tilt)-hy*sin(tilt),hx*sin(tilt)+hy*cos(tilt),cos(t)*sin(2*pi*u))
    for k in range(8):
        ta=pi*(k/8.-.5)
        tb=pi*((k+1)/8.-.5)
        for u,v in pair(n):
            uv=[(u,ta),(v,ta),(v,tb),(u,tb)]
            normals=[normal(*pt) for pt in uv]
            a.face([add(p,mul(t,r)) for t in normals],normals,'basketball','bd6230',uv=uv)

def ball_cart(a):
    a.lod=MID
    a.set_frame((8.65,.067,9.34))
    a.solid((0,.516,0),(2.347,1.033,.593))
    for s in (-1,1):
        for k in (-1,1):
            x=1.078*s
            z=.184*k
            a.rod((x,.066,z),(x,1.026,z),.033,SLATE)
            a.pipe((x-.046,.081,z),(x+.046,.081,z),.081,'steel',INK,8)
            for j in range(3):
                h=.192+j*.317
                a.rod((x,h,-.187),(x,h,.187),.03,ALU,'steel',5)
        for j in range(3):
            h=.192+j*.317
            a.rod((-1.086,h,.081*s),(1.086,h,.081*s),.031,ALU,'steel',5)
        a.rod((-1.09,1.077,s*.189),(1.085,1.077,.189*s),.027,SLATE,'steel',5)
    for j in range(3):
        for k in range(6):
            if j==2 and k in (1,3):continue
            basketball(a,(k-2.5)*.317,.309+j*.317,.0,k*.732)
    a.lod=MID
    a.set_frame()

def basketball_hall(a):
    a.lod=MID
    a.patio(0,.064,0,50.427,32.448,'3d6e75','plaster')
    a.patio(0,.067,0,35.896,20.937,'bb8a51','maple')
    a.patio(0,.071,0,28.063,15.065,'d09958','indoor')
    for s in (-1,1):
        a.set_frame((12.425*s,0,0),-s*pi*.5)
        Court.hoop(a)
        a.set_frame()
        a.lod=MID
        for k in (-1,1):
            stands(a,9.884*k,11.631*s,pi if s>0 else .0,15,5,'396675' if s>0 else '306061')
        stands(a,s*19.682,0.,-s*pi*.5,22,5,'a37848')
    trusses(a)
    ball_cart(a)
    a.lod=MID
    a.set_frame((-8.566,0,9.414),pi)
    a.box((0,.524,0),(4.159,.921,1.017),'315b65','steel',True)
    a.box((0,1.037,0),(4.317,.121,1.127),'b19572','wood')
    a.blister(0,.642,.537,3.897,.476,.091,'a05239')
    for s in (-1,1):
        a.blister(s*.948,1.311,.119,.791,.383,.216,SLATE)
        a.blister(s*.948,1.311,.125,.707,.285,.039,'24434b')
        a.plane(s*.949,1.324,.146,.533,.082,'ef7553','lamp')
    a.set_frame()
    arena_tunnel(a)
    a.lod=MID
