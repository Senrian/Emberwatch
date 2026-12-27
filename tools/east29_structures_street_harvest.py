"""Regional market inventories. Shared stand, scale and walk-up position."""
from east29_structures_street_base import *

def turn(a,x,y,z,h,r,mat,c,n=13,cap=False):
    a.pipe((x,y,z),(x,y+h,z),r,mat,c,n,cap=cap)

def citrus(a,x,z,item):
    # Accepted by both riverside fruit stalls and the citrus grove.
    tone=['dd9022','c5642b','ebb347','b6af46','a63c29','a2ae61','dfa653'][item]
    a.crate((x,.742,z),.621,.592,.213,'426b4b' if item%2 else 'a0643a')
    a.box((x,.889,z),(.519,.102,.49),tint(tone,.611),'paper')
    a.lod=NEAR
    count=4 if item==0 else (2 if item==3 else 3)
    radius=.232/count
    for i in range(count*count+(count-1)**2):
        upper=i>=count**2
        index=i-count**2 if upper else i
        row=count-int(upper)
        phase=i*8.242+item*3.184
        dx=(index%row-(row-1)*.5)*2.047*radius
        dz=(index//row-(row-1)*.5)*2.04*radius
        px=x+dx+.012*sin(phase)
        pz=z+dz+.012*cos(phase*1.723)
        y=.922+radius*(1.42*upper+.136*sin(phase*2.692))
        color=tint(tone,1.+.133*cos(phase))
        r=radius*(1.+.076*sin(phase*1.888))
        h=r*(2.13 if item in (0,3) else 1.87)
        shape=[(0,r*.412),(.307*h,r*.968),(.582*h,r),(.874*h,r*.746),(h,r*.217)]
        # A couple of cut oranges reveal the pith ring and radial segments.
        cut=(item in (1,2) and upper and index==1)
        turning(a,(px,y,pz),shape[:3] if cut else shape,'paper',color,9 if count<4 else 7,False)
        top=y+h
        if cut:
            top=y+.582*h
            turn(a,px,top,pz,.004,r*.911,'paper','f1d7ab',12,True)
            for j in range(9):
                def point(t):return (px+r*.833*cos(t),top+.005,pz+r*.833*sin(t))
                u=2*pi*j/9
                a.face([(px+r*.078*cos(u),top+.005,pz+r*.078*sin(u)),point(u-.299),point(u+.299)],
                       UP,'porcelain','e78d37' if item==2 else 'ce4f29')
        elif i%3==0 or item==3:
            root=(px,top-.006,pz)
            leaf=(.063*cos(phase),.026,.063*sin(phase))
            width=mul(unit(cross(leaf,UP)),.018)
            center=add(add(root,mul(leaf,.5)),(.0,.021,.0))
            a.face([root,add(center,width),add(root,leaf),sub(center,width)],UP,'leaf','648043')

def coconut(a,x,z,item):
    if item==6:
        # A short end-grain chopping block beside the cleaver.
        turning(a,(x,.741,z),[(0,.208),(.017,.234),(.133,.231),(.142,.222)],'wood','9c6f43',19)
        for j in range(8):
            a.patio(x+.097*sin(j),.884,z+.115*cos(j),.128,.003,'67462e','paper',.981*j)
        a.softbox((x-.046,.894,z+.029),(.238,.016,.13),.008,'a2a698')
        a.softbox((x+.146,.907,z+.01),(.16,.048,.047),.017,'513a28','wood')
        for offset in (.11,.186):
            turn(a,x+offset,.927,z+.011,.008,.007,'steel',HUB,7,True)
        return
    a.crate((x,.741,z),.615,.58,.177,'846343' if item%2==0 else '446a58')
    a.lod=NEAR
    if item in (0,1,4,5):
        for j in range(5):
            phase=j*2.389+item*1.729
            offset=.125 if j<4 else .0
            px=x+(-1 if j%2==0 else 1)*offset+.012*sin(phase)
            pz=z+(-1 if j<2 else 1)*offset+.008*cos(phase)
            y=.808+(.18 if j==4 else .0)
            base=(px,y,pz)
            if item==1:
                turning(a,base,[(0,.088),(.031,.102),(.161,.106),(.229,.056),(.235,.051)],
                        'paper',tint('e7d8b0',.876+.151*sin(phase)),9,False)
                turn(a,px,y+.232,pz,.007,.035,'wood','765239',11,True)
            else:
                tone=tint('78943b' if item!=5 else 'a89042',.893+.207*sin(phase))
                turning(a,base,[(0,.047),(.044,.099),(.126,.116),(.213,.094),(.283,.032)],
                        'paper',tone,10,False)
                for k in range(3):
                    q=(px,y+.281,pz)
                    angle=k*2*pi/3
                    apex=add(q,(.038*sin(angle),-.013,.039*cos(angle)))
                    delta=(.026*cos(angle),0,-.026*sin(angle))
                    a.face([apex,add(q,delta),add(q,(0,.011,0)),sub(q,delta)],UP,'leaf','735429')
            if item in (0,1) and j in (1,2,4):
                top=.282 if item==0 else .232
                straw=add(base,(0,top,0))
                bend=add(straw,(.027,.187,.009*sin(phase)))
                color=['f3cc8b','d46749','f3d5a6'][j%3]
                a.rod(straw,bend,.008,color,'paper',6)
                a.rod(bend,add(bend,(.064,.021,.018)),.008,color,'paper',6)
    elif item==2:
        for j in range(4):
            px=x+.232*((j%2)-.5)
            pz=z+.24*((j//2)-.5)
            turning(a,(px,.813,pz),[(0,.059),(.037,.09),(.103,.103),(.127,.106)],'rattan','885d37',14,False)
            turn(a,px,.939,pz,.003,.094,'porcelain','eee4d1',14,True)
            turn(a,px,.942,pz,.003,.066,'porcelain','bfc4a2',14,True)
    else:
        for j in range(6):
            px=x+(.161*((j%3)-1))
            pz=z+.218*((j//3)-.5)
            turning(a,(px,.812,pz),[(0,.061),(.172,.075),(.189,.078),(.196,.065),(.208,.062)],
                    'porcelain','eee1cb',11,False)
            turn(a,px,.984,pz,.023,.077,'steel','76a586',12)
            a.rod((px,1.012,pz),(px+.034*sin(j*2.47),1.152,pz+.046),.007,'4a7d67','paper',6)

def qingtuan(a,x,z,item):
    # Bamboo baskets with wrapped joints. Four plates have a lotus leaf
    # and individual portions. Covered baskets are stacked behind them.
    count=2 if item==4 else (3 if item==5 else 1)
    sealed=item>=4
    wood=['cd9558','b17d43','d5a15d','cb9959'][item%4]
    for i in range(count):
        y=.743+i*.171
        turning(a,(x,y,z),[(0,.256),(.012,.277),(.152,.279),(.163,.265),
                        (.156,.248),(.097,.244)],'wood',wood,17,False)
        turn(a,x,y+.014,z,.023,.28,'rattan','88572c',17)
        turn(a,x,y+.127,z,.018,.28,'rattan','995f31',17)
    top=.743+.171*count
    if sealed:
        turning(a,(x,top-.022,z),[(0,.267),(.054,.277),(.069,.242),(.074,.24)],'rattan',wood,17,False)
        a.box((x,top+.067,z),(.174,.034,.052),'79502b','wood')
    a.lod=NEAR
    for j in range(6):
        angle=pi*j/3
        p=(x+.28*sin(angle),top-.151,z+.28*cos(angle))
        a.rod(p,add(p,(0,.138,0)),.006,'724326','rattan',5)
    if sealed:return
    turn(a,x,top-.072,z,.006,.242,'paper','466128',18,True)
    for j in range(8):
        phase=2.*pi*j/8+.018*item
        a.rod((x,top-.063,z),(x+.224*sin(phase),top-.064,z+.226*cos(phase)),.003,'6b8841','leaf',4)
    for j in range(8):
        angle=j*2.*pi/7.+item*.131
        radius=.155 if j!=7 else .0
        p=(x+radius*sin(angle),top-.061,z+radius*cos(angle))
        color=tint(['64803b','73883d','548342','91a748'][item],.867+.187*sin(j*1.851+item))
        # A rice-paper square keeps the sticky dough clear of the liner.
        a.patio(p[0],p[1],p[2],.103,.115,'bba775','paper',angle)
        turning(a,p,[(0,.044),(.014,.061),(.049,.059),(.071,.045),(.084,.017)],'porcelain',color,11,False)
        for i in range(3):
            v=i*2.09439+angle
            a.patio(p[0]+.011*sin(v),p[1]+.085,p[2]+.013*cos(v),.011,.004,'d2b57b','paper',v)

def grain(a,x,z,item):
    tones=['dcd6ba','d4aa5f','8a3027','8a914d','ccab6c','65422e','c37c39']
    h=.341+.086*sin(item*1.442)
    jute='b19568' if item%2 else '9e8055'
    y=.743
    shape=[(.0,.167),(.056,.24),(.204,.26),(h-.033,.235),(h,.259),(h+.038,.228),(h+.021,.208),(h-.046,.211)]
    turning(a,(x,y,z),shape,'rattan',jute,16,False)
    turn(a,x,y+h-.026,z,.018,.259,'wood','6b4d35',16)
    top=y+h
    a.lod=NEAR
    turning(a,(x,top-.053,z),[(0,.208),(.05,.209),(.086,.139),(.103,.046)],'paper',tones[item],15,False)
    for i in range(45):
        angle=2.39996*i+.441*item
        radius=.189*sqrt((i+.5)/45.)
        px=x+radius*sin(angle)
        pz=z+radius*cos(angle)
        h=.053-max(0.,radius-.046)*.195-max(0.,radius-.139)*.32
        a.patio(px,top+h,pz,.019,.009,tint(tones[item],.826+.254*cos(i*1.137)),'paper',angle*.59)
    if item in (0,2,5):
        # Aluminium scoop, handle sticking out of the grain.
        q=(x+.056,top+.037,z-.061)
        turning(a,q,[(0,.041),(.026,.072),(.061,.081),(.062,.073),(.032,.066)],'steel',HUB,11)
        a.rod(add(q,(.04,.042,-.025)),add(q,(.083,.174,-.073)),.013,HUB,'steel',6)
        a.rod(add(q,(.083,.174,-.073)),add(q,(.117,.286,-.116)),.019,PINE,'wood',7)
    a.blister(x,y+.141,z+.261,.143,.093,.017,'d7c8a2','paper')
    a.plane(x,y+.168,z+.265,.11,.011,'8e452f','paper')
    a.plane(x,y+.14,z+.265,.088,.008,'664630','paper')
    a.plane(x,y+.117,z+.265,.074,.006,'664630','paper')

MERCHANDISE=(None,citrus,coconut,qingtuan,grain)
