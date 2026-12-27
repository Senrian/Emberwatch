"""Street service elevations. Geometry stays inside each cadastral edge."""
from east29_structures import *
from east29_structures_city import Residential

def back_of_shop(a):
    """Every outer side receives a continuous drainage run. Occupied
    room volume, delivery access at the front and the rear wall stay put."""
    width=a.width
    for side in (-1,1):
        a.set_frame((side*width*.5,0,a.room_z),side*pi*.5)
        flank(a,side,(a.w-width)*.5)
    a.set_frame((0,0,a.back),pi)
    rear(a,a.d*.5+a.back)
    a.set_frame()
    if a.kind=='arcade':arcade_services(a)
    elif a.kind!='clinic':shop_roof(a)
    a.lod=FAR

def switchboard(a,x,y,d):
    a.blister(x,y,d,.671,.855,.171,'76847c')
    a.plane(x,y,d+.008,.598,.742,'acb3a7')
    for s in (-1,1):
        a.plane(x+.138*s,y+.161,d+.018,.194,.246,'4a5f61')
        a.plane(x+.138*s,y+.201,d+.026,.142,.071,COOL,'paper')
    a.plane(x,y-.221,d+.017,.317,.097,'9a4231','paper')
    a.rod((x-.216,y-.421,d-.044),(x-.216,.282,d-.043),.021,CHAR,'steel',5)
    a.rod((x-.127,y+.393,d-.041),(x-.127,y+1.614,d-.042),.024,ALU,'steel',5)
    a.rod((x+.213,y+.391,d-.047),(x+.213,y+1.617,d-.047),.023,CHAR,'steel',5)

def flange(a,x,y,d,w,h,c):
    a.plane(x,y,d,w,h,c)
    for j in range(5):
        a.blister(x,y-h*.361+j*h*.18,d+.027,w-.076,.041,.052,ALU)

def flank(a,side,maxd):
    span=a.depth
    short=a.kind=='arcade'
    cover=min(.246,maxd-.022)
    a.lod=MID
    # Retaining sill, rain cap and raised masonry end strips.
    a.blister(0,.829,.113,span-.087,.097,.161,'938777','stone')
    a.blister(0,3.137,cover,span-.077,.132,cover+.029,a.paint)
    a.blister(0,3.357,cover-.017,span-.113,.153,cover+.023,'b9bfb0','stone')
    for s in (-1,1):
        a.blister(s*(span*.5-.28),1.941,.128,.211,2.384,.139,'c2c3b2','stone')
    for j in (-1,0,1):
        x=j*span*.286
        g=span*.206
        a.rail((x,2.422,.119),g,.78,.053,.061,a.frame_colour)
        a.blister(x,2.842,cover,g+.174,.067,cover,ALU)
        a.lod=NEAR
        for k in (-1,1):
            a.plane(x,2.422+k*.231,.152,g,.027,ALU)
        for k in range(11):
            a.plane(x+(k-5)*g*.0917,2.41,.154,.026,.731,SILVER)
        a.lod=MID
    if maxd>.302:
        # Split AC on galvanised brackets, with a visible drain and paired
        # copper / insulated hoses. Room-side backing stays within the wall.
        tx=span*.29*side
        d=min(maxd-.424,.073)
        a.condenser((tx,3.896,d),fan=False)
        a.lod=NEAR
        a.rod((tx+.386,3.881,d+.232),(tx+.72,3.882,d+.212),.037,'b5b19f')
        a.rod((tx+.72,3.898,d+.212),(tx+.726,3.314,.118),.031,'b5b19f')
        a.rod((tx-.344,3.552,d+.119),(tx-.346,3.322,.121),.029,ALU)
        a.wire((tx+.368,3.871,d+.243),(tx+.837,3.667,.096),.214,.021,CHAR,5)
        a.blister(-tx,1.274,.167,1.229,.743,.181,a.frame_colour)
        flange(a,-tx,1.283,.178,1.129,.591,SLATE)
    a.lod=NEAR
    switchboard(a,span*-.143,1.427,min(maxd-.037,.224))
    # One drooping line follows the cable tray, the thinner return goes
    # down into the meter housing. Both ends are fixed to porcelain cleats.
    gauge=.011 if short else .018
    depth=min(.217,maxd-.031)
    for j in range(2):
        left=-span*.451
        right=span*.423
        y=3.512+j*.137
        a.wire((left,y,depth),(right,y+.146,depth),.289+.084*j,gauge,CHAR,9)
        for x,h in ((left,y),(right,y+.137)):
            a.blister(x,h,depth+.022,.106,.117,.118,WHITE,'tile')
    if a.kind in ('garage','mart'):
        # Two small poster frames below the service window.
        for j in (-1,1):
            cx=j*.481
            a.blister(cx,1.398,.13,.824,.941,.117,'50625d')
            a.plane(cx,1.399,.143,.746,.836,'c5c8ad' if j<0 else 'd1baa0','paper')
            a.plane(cx,1.637,.157,.526,.137,a.paint,'paper')
            for k in range(4):
                a.plane(cx,1.46-.088*k,.152,.563-k*.061,.032,'615e56','paper')

def rear(a,clearance):
    a.lod=FAR
    width=a.width
    a.blister(0,.513,.147,width-.096,.944,.187,a.paint,'tile')
    a.blister(0,3.383,.176,width-.162,.169,.137,'84877a','stone')
    a.lod=MID
    # Delivery shutter and clerestory are opaque, respecting the interior
    # shelves, sink, rear storage and the existing collision wall.
    x=width*.184
    size=3.216 if a.kind=='garage' else 1.759
    a.blister(x,1.409,.188,size,2.701,.127,'64736d')
    a.rail((x,1.399,.203),size+.101,2.748,.093,.103,'425051')
    a.blister(x,2.933,.279,size+.361,.151,.194,'63716a')
    a.blister(x,2.802,.256,size-.171,.061,.084,WARM,'lamp')
    a.blister(x,2.111,.226,size-.383,.471,.054,'324549')
    for s in (-1,1):
        dx=x+.261*size*s
        a.blister(dx,2.108,.243,.043,.493,.041,ALU)
    a.blister(x-.166*size,1.213,.244,.329,.081,.09,ALU)
    a.blister(-width*.217,2.059,.192,width*.274,.923,.133,SLATE)
    a.surface(-width*.217,2.065,.208,width*.248,.773,'4e6f74','glass')
    a.lod=NEAR
    for j in range(13):
        dx=-width*.217+(j-6)*width*.0188
        a.plane(dx,2.066,.237,.026,.81,SILVER)
    for s in (-1,1):
        t=s*width*.436
        a.rod((t,.113,.19),(t,a.up+.071,.192),.058,'a5aea5','steel',6)
        for k in (0,1,2):
            a.blister(t,.39+k*1.786,.247,.174,.067,.171,GREY)
    if a.kind!='arcade':
        a.lod=MID
        a.condenser((-width*.259,3.947,min(clearance-.421,.049)),fan=False)
    a.lod=NEAR
    flange(a,-width*.044,1.247,.208,.815,.861,CHAR)
    for j in range(2):
        a.wire((-width*.427,3.215+j*.135,.242),(width*.427,3.276+j*.174,.241),.311,.014,INK,8)
    a.blister(width*.324,1.427,.24,.384,.564,.163,'91483a','steel')
    a.plane(width*.324,1.543,.25,.193,.065,CREAM,'paper')
    a.plane(width*.324,1.321,.254,.229,.081,ALU,'paper')

def shop_roof(a):
    roof=a.up+.118
    free=a.h-roof-.023
    z=a.room_z
    x=-a.width*.261
    a.lod=MID
    # Vent terminal above the actual kitchen. Other neighbours share
    # compact chiller units and a low parapet with drain slots.
    if a.kind=='noodle':
        y=roof+free*.277
        a.box((1.179,y,z-1.243),(2.813,free*.498,.721),ALU,'steel')
        for j in (-1,1):
            t=1.179+j*.826
            a.pipe((t,roof,z-1.257),(t,roof+.81*free,z-1.257),.227,'steel',GREY,9)
            a.pipe((t,roof+free*.751,z-1.258),(t,roof+free*.962,z-1.258),.344,'steel',SLATE,9,.206)
    elif a.kind=='garage':
        for k in range(3):
            xx=.316+1.513*k
            a.beam((xx,roof+.052,z+1.061),(xx,roof+free*.872,z-1.632),.069,1.473,'steel','35515e',RIGHT)
            for s in (-1,1):
                a.rod((xx+s*.647,roof,z-1.499),(xx+s*.647,roof+free*.829,z-1.496),.036,ALU)
    else:
        for j in (-1,1):
            t=x+j*.859
            a.box((t,roof+free*.416,z),(1.349,free*.792,1.272),'aeb1a2','steel')
            a.pipe((t,roof+free*.781,z),(t,roof+free*.846,z),.481,'steel',GREY,9)
            a.pipe((t,roof+free*.817,z),(t,roof+free*.944,z),.374,'steel',SLATE,9)
            a.blister(t,roof+free*.387,z+.689,1.062,free*.576,.128,'586361')
    a.lod=NEAR
    a.box((0,roof+.081,z-2.417),(a.width*.784,.161,.297),'888e89','steel')
    for j in (-1,1):
        a.rod((x,roof+.214,z-2.394+j*.066),(x,roof+.238,z+.441+j*.066),.038,ALU)

def arcade_services(a):
    p=a.porcelain
    for j in (1,2,3):
        side=j!=2
        angle=j*pi*.5
        distance=5.882 if side else 7.317
        span=14.44 if side else 11.674
        a.set_frame((sin(angle)*distance,0,-.339+cos(angle)*distance),angle)
        a.lod=MID
        # Slim window surround respects 118 mm along each lot line.
        for h in (4.773,8.784,12.728):
            a.blister(0.,h,.082,span+.044,.218,.119,a.trim,'stone')
            a.plane(0,h+.129,.054,span,.057,WHITE,'stone')
        for k in range(5):
            cx=(k-2)*span*.244
            a.blister(cx,8.763,.093,.166,7.897,.113,'d9c8a2','stone')
            if k in (0,4):a.blister(cx,8.82,.104,.222,.571,.083,p,'stone')
        for k in range(4):
            x=(k-1.5)*span*.25
            w=span*.17
            for m in (0,1):
                y=6.856+m*3.92
                a.blister(x,y-1.268,.101,w+.193,.149,.132,a.trim,'stone')
                a.blister(x,y+1.274,.097,w+.173,.145,.138,'cdbda1','stone')
                for s in (-1,1):
                    xx=x+s*w*.547
                    a.blister(xx,y,.079,.166,2.451,.095,a.paint,'wood')
                a.lod=NEAR
                for n in range(4):
                    a.plane(x,y-.943+n*.157,.091,w,.029,a.paint)
                for n in range(9):
                    a.plane(x+(n-4)*.112*w,y-.739,.097,.031,.681,a.paint)
                a.lod=MID
        if not side:
            a.rod((4.513,4.538,.183),(4.513,13.197,.183),.054,'aaa492')
            a.rod((-4.511,4.538,.182),(-4.511,13.202,.182),.054,'aaa492')
            a.condenser((-3.087,5.034,-.099),fan=False)
            a.condenser((2.826,8.823,-.099),fan=False)
            a.lod=NEAR
            a.wire((-4.512,6.327,.226),(4.511,6.613,.229),.392,.017,SLATE,10)
            a.wire((-4.512,9.247,.218),(4.511,9.309,.217),.123,.021,GREY,10)
    a.set_frame()
    a.lod=FAR
    x=[-2.177,1.744,2.287][a.variant]
    z=-3.711
    a.box((x,14.102,z),(3.199,1.616,3.063),p,'plaster')
    a.box((x,14.996,z),(3.485,.236,3.364),a.paint,'steel')
    for s in (-1,1):
        a.box((s*5.718,13.719,-.177),(.139,.894,13.869),p,'stone')
        a.box((s*5.718,14.139,-.177),(.238,.141,13.934),a.trim,'stone')
    a.box((0,13.611,-7.273),(11.499,.691,.149),p,'stone')
    a.lod=MID
    a.blister(x,14.044,z+1.62,2.187,.513,.153,SLATE)
    for j in range(5):a.plane(x,13.831+j*.109,z+1.644,2.048,.031,ALU)
    a.lathe((-x,13.327,-3.934),[(.0,.681),(.096,.832),(1.693,.832),(1.796,.72),(1.927,.341)],'steel','8e9d9b',11)
    for j in range(3):
        a.pipe((-x,13.592+j*.571,-3.934),(-x,13.649+j*.571,-3.934),.861,'steel',SILVER,11)
    if a.variant!=1:
        z=1.352
        for s in (-1,1):
            a.rod((s*2.337,13.257,z),(s*2.337,15.422,z),.036,GREY)
        Residential.laundry(a,(.0,15.196,z),5.674)
    else:
        a.box((0,13.646,1.37),(7.292,.677,2.343),'7a5d47','stone')
        a.lod=NEAR
        for j in range(5):
            a.plant(((j-2)*1.339,13.971,1.393),1.313,.29,'477541','95543b')


def family_roof(a):
    """Three locally built rooflines use the same rooms and wall openings."""
    if a.variant==1:stepped_gable(a)
    elif a.variant==2:drying_deck(a)
    else:raise ValueError(a.variant)

def stepped_gable(a):
    # Stepped fire walls rise in three courses above the grey tile slopes.
    w=a.width
    z=a.z0
    h=a.top
    d=a.depth
    rise=2.442 if a.compact else 3.206
    span=d*.5+.586
    cap=h+rise
    a.lod=FAR
    a.box((0,h-.061,z),(w+.486,.228,d+1.143),a.porcelain,'stone')
    for s in (-1,1):
        xx=(w*.5-.05)*s
        left=(-w*.5,h,z+s*span)
        right=(w*.5,h,z+s*span)
        q=[left,right,(w*.5,cap,z),(-w*.5,cap,z)]
        a.face(q,unit((0,span,rise*s)),'roof',a.terra,axes=(RIGHT,unit((0,-rise,span*s))))
        a.face(q,unit((0,-span,-rise*s)),'wood',PINE)
        a.beam(left,right,.241,.191,'wood','64513b')
        p=(xx,cap,z)
        a.face([(xx,h,z-span),(xx,h,z+span),p],mul(RIGHT,s),'plaster',a.porcelain)
        for k in range(3):
            wid=span*2*(.981-.322*k)
            y=h+rise*(k+1)/3.+.344
            lower=h if k==0 else h+rise*k/3.+.344
            a.box((xx,(lower+y)*.5,z),(.197,y-lower,wid),a.porcelain,'plaster')
            a.box((xx,y+.147,z),(.358,.214,wid+.269),a.terra,'roof')
            a.lod=MID
            for side in (-1,1):
                x=xx+side*.162
                a.rod((x,y+.173,z-wid*.5-.147),(x,y+.173,z+wid*.5+.147),.069,a.ink,'steel',6)
                zz=z+side*(wid*.5+.057)
                a.box((xx,y+.235,zz),(.422,.184,.263),'596164','stone')
                a.box((xx,y+.334,zz),(.43,.113,.34),a.terra,'roof')
            a.lod=FAR
        a.lod=MID
        for j in range(round((w-.537)/.523)):
            t=-w*.5+.416+j*.523
            a.beam((t,h-.202,z+s*span),(t,h-.056,z+s*(span-.72)),.093,.127,'wood',PINE,RIGHT)
        a.lod=FAR
    a.rod((-w*.5,cap+.033,z),(w*.5,cap+.033,z),.158,a.terra,'roof',10,True)
    a.lod=MID
    for i in (-1,1):
        a.box((i*(w*.5-.24),h+.845,z),(.523,1.651,d-.236),a.porcelain,'plaster')
        a.rod((i*w*.51,h+.597,z-1.79),(i*w*.51,h+.597,z+1.792),.041,ALU)
    a.set_frame()

def drying_deck(a):
    w=a.width
    z=a.z0
    h=a.top
    d=a.depth
    a.lod=FAR
    a.box((0,h+.069,z),(w+.893,.232,d+.816),'c5bfae','stone')
    a.box((0,h+.219,z),(w+.992,.112,d+.919),a.ink,'steel')
    for s in (-1,1):
        a.box((s*w*.49,h+.708,z),(.189,1.031,d-.046),a.porcelain,'tile')
        a.box((s*w*.49,h+1.232,z),(.257,.133,d+.029),a.ink,'steel')
        a.box((0,h+.664,z+s*d*.49),(w-.044,.821,.163),a.porcelain,'tile')
        a.box((0,h+1.087,z+s*d*.49),(w+.069,.131,.298),a.ink,'steel')
    x=-w*.256
    q=z-1.16
    a.box((x,h+1.74,q),(4.475,2.984,3.932),a.porcelain,'tile')
    a.box((x,h+3.244,q),(4.85,.222,4.29),a.ink,'stone')
    a.lod=MID
    a.blister(x+.752,h+1.484,q+2.114,1.462,2.518,.214,'48575b')
    a.blister(x+.752,h+2.008,q+2.163,1.151,1.091,.067,'568081')
    a.blister(x+1.178,h+1.387,q+2.219,.113,.367,.137,ALU)
    a.window((x-1.14,h+1.776,q+2.009),1.343,1.148,2)
    a.rod((x+.399,h+3.301,q),(x+.399,h+4.549,q),.034,GREY)
    for j in range(4):
        a.rod((x+.006,h+4.117+j*.119,q),(x+.788,h+4.117+j*.119,q),.016,ALU)
    # South-facing PV rack, with the upper rail fixed to the stairhouse.
    for j in range(4):
        dx=x+(j-1.5)*1.024
        a.beam((dx,h+3.445,q+.847),(dx,h+4.07,q-.943),.126,.954,'steel','2c4554',RIGHT)
        a.beam((dx,h+3.444,q+.823),(dx,h+3.451,q-.916),.051,.059,'steel',ALU,RIGHT)
        a.rod((dx,h+3.172,q-.902),(dx,h+4.057,q-.902),.032,ALU)
    a.lathe((1.306,h+.247,z-1.783),[(0,.772),(.127,.841),(1.911,.845),(2.129,.519),(2.164,.291)],'steel','86a19f',10)
    for j in range(4):
        a.pipe((1.306,h+.613+j*.417,z-1.783),(1.306,h+.656+j*.417,z-1.783),.873,'steel',SILVER,10)
    for s in (-1,1):
        a.rod((s*2.112,h+.273,z+d*.38),(s*2.112,h+2.451,z+d*.38),.043,ALU)
    Residential.laundry(a,(0,h+2.408,z+d*.38),5.073)
    a.lod=NEAR
    for j in range(3):
        a.plant((w*.365,h+.272,z+(j-1)*1.057),.961,.237,'567942','995a43')
    a.lod=FAR

def front_hood(a):
    z=a.front
    if a.variant==2:
        a.box((0,6.838,z+1.027),(5.791,.247,2.515),a.ink,'steel')
        a.box((0,7.008,z+1.209),(5.937,.181,2.287),'d0cab4','stone')
        a.box((0,7.206,z+2.233),(5.852,.342,.206),a.porcelain,'tile')
        a.lod=MID
        a.blister(0,3.353,z+2.184,5.474,.242,.206,'5e7777')
        for s in (-1,1):
            a.blister(s*2.419,5.031,z+2.067,.441,2.984,.333,'6c8277','stone')
        a.lod=FAR
        return
    if a.variant==1:
        # Timber eave with angled knee-braces, continuous with the main roof.
        a.hip((0,6.846,z+.81),6.351,3.432,1.177,.962,a.terra,True)
        a.lod=MID
        for s in (-1,1):
            a.beam((s*2.376,5.88,z+1.808),(s*1.716,6.598,z+1.923),.157,.221,'wood',PINE)
            a.box((s*2.418,5.438,z+1.911),(.263,2.063,.276),PINE,'wood')
        a.lod=FAR
        return
    a.hip((0,6.846,z+.343),6.143,4.518,2.027,1.487,a.terra,True)

def house_services(a):
    z=a.front
    w=a.width
    a.lod=MID
    # Different rain shade details make the house type legible at street level.
    for s in (-1,1):
        x=s*w*.337
        if a.variant==1:
            a.blister(x,6.139,z+.421,w*.173+.226,.152,.419,PINE,'wood')
            a.blister(x,3.928,z+.299,w*.173+.257,.18,.312,PINE,'wood')
            for side in (-1,1):
                a.blister(x+side*(1.268 if a.compact else 1.321),5.014,z+.213,.224,2.214,.194,PINE,'wood')
        elif a.variant==2:
            a.awning((x,5.913,z+.194),2.697,.854,.283,'456776',11)
        else:
            a.blister(x,6.173,z+.396,w*.172+.304,.159,.436,a.ink)
            a.rod((x-.94,4.707,z+.313),(x+.94,4.707,z+.313),.031,ALU)
        # Folding metal rain rail with lower anchor screws.
        a.lod=NEAR
        for n in range(9):
            a.blister(x+(n-4)*.227,4.339,z+.308,.031,.612,.069,GREY)
        a.lod=MID
        a.blister(x,4.637,z+.362,2.222,.049,.083,SILVER)
        a.blister(x,4.064,z+.361,2.214,.058,.087,ALU)
        if a.variant==2 and s==1:
            a.blister(x,5.473,z+.256,2.091,.23,.094,'567b83','steel')
    # A pair of folded linen panels between anchored drying arms.
    for s in (-1,1):
        a.set_frame((s*w*.5,0,a.z0),s*pi*.5)
        side_tools(a,s)
    a.set_frame((0.,0,a.back),pi)
    a.lod=MID
    a.condenser((w*.158,3.769,.107),fan=True)
    a.condenser((-w*.154,3.779,.107),fan=False)
    a.blister(0,3.211,.228,2.243,.161,.218,ALU)
    a.rod((w*.117,.162,.223),(w*.117,6.342,.231),.057,GREY)
    a.lod=NEAR
    switchboard(a,-.427,1.731,.344)
    a.wire((w*.117,3.013,.261),(-2.25,3.044,.294),.213,.017,CHAR,8)
    a.set_frame()
    a.lod=MID
    # A low red brick pier and sliding steel gate clips on both returns.
    for s in (-1,1):
        x=(a.w*.5-.35)*s
        q=a.d*.5-.975
        a.box((x,1.061,q),(.391,2.007,.393),a.porcelain,'tile')
        a.box((x,2.134,q),(.519,.173,.559),a.ink,'steel')
        a.box((x,1.698,q),(.407,.092,.417),a.ink,'steel')
        if a.variant==1:
            a.box((x,2.266,q),(.368,.146,.396),PINE,'wood')
        if a.variant==2:
            a.blister(s*2.153,1.818,q+.416,.239,.729,.132,'668481')
            a.plane(s*2.153,1.909,q+.432,.137,.207,WARM,'lamp')
    a.lod=FAR

def side_tools(a,side):
    width=a.depth
    a.lod=MID
    a.blister(0.,3.201,.293,width-.191,.154,.197,'77776d')
    for dy in (0,.118):
        a.wire((width*.432,3.328+dy,.219),(-width*.441,3.274+dy,.261),.287,.017,CHAR,9)
    a.rod((-width*.463,.197,.239),(-width*.463,6.63,.232),.047,ALU)
    for s in (-1,1):
        x=width*.247*s
        a.box((x,4.436,.287),(2.101,.048,.063),ALU,'steel')
        a.lod=NEAR
        for j in range(8):
            a.plane(x+(j-3.5)*.25,4.253,.291,.034,.434,SILVER)
        for k in (-1,1):
            a.rod((x+k*.858,4.453,.279),(x+k*.858,4.116,.094),.023,GREY,'steel',5)
        a.lod=MID
    if side>0:
        for s in (-1,1):
            x=s*width*.298
            a.rod((x,2.911,.121),(x,2.988,1.189),.032,ALU)
            a.rod((x,2.366,.146),(x,2.956,1.063),.029,ALU)
        Residential.laundry(a,(0,2.928,1.131),width*.719)
        switchboard(a,.171,1.583,.356)
        a.blister(.0,2.133,.672,1.019,.128,.626,'637068')
        return
    # Garden workbench. The entire bench stays between the side windows.
    a.lod=MID
    a.box((0,.499,.442),(1.814,.897,.659),'795439','wood',True)
    a.box((0,.997,.461),(1.932,.107,.728),'98724d','wood')
    a.blister(.0,2.732,.836,2.277,.097,.809,a.ink)
    for s in (-1,1):
        a.beam((s*.833,2.206,.117),(s*.833,2.727,.736),.064,.069,'steel',SLATE,RIGHT)
        a.blister(s*.443,.514,.803,.791,.689,.09,'8d683f','wood')
        a.blister(s*.164,.677,.845,.143,.046,.063,ALU)
    a.lod=NEAR
    # A shallow bowl, paint bucket, spade and handed pruning tools.
    a.lathe((-.466,1.052,.443),[(0,.143),(.327,.173),(.349,.184)],'steel',AQUA,10)
    a.pipe((-.466,1.404,.443),(-.466,1.426,.443),.187,'steel',SILVER,10)
    a.lathe((.021,1.052,.498),[(0,.103),(.107,.167),(.147,.162)],'steel',CREAM,9)
    a.pipe((.021,1.199,.498),(.021,1.207,.498),.147,'water','4d716c',9)
    a.rod((.381,1.073,.544),(.843,1.08,.369),.029,OAK,'wood',7,True)
    a.box((.821,1.117,.413),(.141,.077,.196),GREY,'steel')
    a.blister(0,1.991,.234,1.62,.117,.126,SLATE)
    for j in range(5):
        x=(j-2)*.31
        y=1.368+.07*(j%3)
        a.rod((x,y,.291),(x,2.054,.291),.027,PINE,'wood',6)
        a.rod((x,1.787,.291),(x,1.982,.291),.041,RED if j%2 else OAK,'wood',7)
        if j in (0,3):
            a.blister(x,y,.327,.166,.152,.064,'75746a')
        elif j==4:
            a.arch((x,1.561,.258),.12,.04,.044,'steel',ALU,7,pi*.817,pi*1.94)
        else:
            a.blister(x,y,.301,.204,.052,.119,ALU)
            for u in (-1,0,1):
                a.blister(x+u*.089,y-.055,.296,.028,.127,.036,GREY)
