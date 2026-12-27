"""Textured landmarks for the Sunroad. Section origins are computed from
the available space between outgoing roads. All distances are metres."""
from bake_academy import *
from bake_sunroad import OUT,STATIONS,X,Z,W,H,routes
import numpy as np
cream='eed9b5'
pine='80432e'
jade='45776d'
red='bf432c'
bronze='cd9450'
iron='433d3a'
blue='46778f'
def pave(r=18):
    block((0,-.105,0),(r*2,.26,r*2),'bfb09c','paving',True)
    for s in [-1,1]:
        block((0,.029,r*s-.36*s),(2*r,.018,.31),'876345','trim')
        block((r*s-.36*s,.029,0),(.31,.022,2*r),'876345','trim')
def column(x,z,h,r=.53,c=cream):
    cyl(x,.03,z,r,h,c,'trim',r*.76,14)
    solid((x,h*.5,z),(r*1.59,h,r*1.59))
    for a,b in [(.03,1.31),(.31,1.17),(.52,1.075),(h-.46,.916),(h-.27,1.08),(h-.12,1.27)]:
        cyl(x,a,z,b*r,.18,c,'trim',n=14)
    block((x,h+.069,z),(r*2.73,.235,r*2.73),c,'trim')
def arcade(count,w,h,d,c=cream,y=0):
    if y:
        with at(0,y,0):arcade(count,w,h,d,c)
        return
    for j in range(count+1):
        x=(j-count*.5)*w
        with at(x,y,0):column(0,0,h,.66,c)
        if j==count:break
        r=w/2-.57
        for k in range(13):
            a=pi*k/13
            b=pi*(k+1)/13
            m=x+w*.5
            for sign in [-1,1]:
                poly([(m+cos(t)*v,h+sin(t)*v,d*.5*sign) for v,t in [(r,a),(r,b),(r+.72,b),(r+.72,a)]][::sign],pick([c,c,'d6bfa2']),'trim')
                poly([(m+cos(a)*(r+.69),h+sin(a)*(r+.69),d*.474*sign),(m+cos(b)*(r+.69),h+sin(b)*(r+.69),d*.474*sign),(m+cos(b)*(r+.69),h+r+1.,d*.474*sign),(m+cos(a)*(r+.69),h+r+1.,d*.474*sign)][::sign],c,'stone')
            poly([(m+cos(t)*r,h+sin(t)*r,z) for t,z in [(a,-d/2),(b,-d/2),(b,d/2),(a,d/2)]],c,'trim')
    for j in range(3):block((0,y+h+w*.5+.55+j*.29,0),(count*w+1.56,.34,d+.173*j),c,'trim' if j!=1 else 'stone')
def eave(width,h,scale=1.):
    # Flared roof hips, layered clay courses, carved eave ends.
    for j in range(4):
        with at(0,h,0,j*pi/2):
            def hip(t,u):
                edge=width*(1.-.89*t)
                return edge*u,scale*(4.64*t*t+.83*abs(u)**4*(1-t)),edge
            for k in range(16):
                a=k/8-1;b=a+.125
                for l in range(4):
                    lo=l*.25;hi=lo+.25
                    poly([hip(lo,a),hip(lo,b),hip(hi,b),hip(hi,a)],'466561','slate')
                    if l==0:beam(hip(lo,a),hip(lo,b),.236,red,'wood')
                    if k%2==0:beam(hip(lo,a),hip(hi,a),.076,'7a9383','slate')
                    if k==0:beam(hip(lo,a),hip(hi,a),.181,bronze,'gold')
            for k in range(-4,5):
                x=k*width*.193
                block((x,-.4,width*.79),(.35,.56,.87),red,'wood')
                block((x,-.61,width*.82),(.61,.132,.81),bronze,'gold')
            cyl(width,.09*scale,width,.164,1.44*scale,bronze,'gold',.015)
            beam((width,-.67,width),(width,1.,width),.037,iron,'iron')
            cyl(width,-.82,width,.17,.34,'ff993f','lit',.069)
def pagoda(levels,court=False):
    pave(17)
    for i in range(levels):
        width=9.-.88*i
        h=5.7+i*5.02
        r=width*.687
        if i==0:
            for j in range(4):
                with at(0,0,0,j*pi/2):
                    for x in [-r,0]:
                        column(x,r,h,.422,red)
                    block((0,h-.67,r),(2*r+.72,.79,.46),pine,'wood')
                    for s in [-1,1]:lantern(s*r*.54,h-1.,r,.94)
            block((0,.49,0),(3.2,.91,2.2),iron,'stone',True)
            prop('bastion/gothic_statue',0,1.,0,4.7)
        else:
            block((0,h-2.35,0),(r*2.,4.7,r*2.),cream,'trim')
            for j in range(4):
                with at(0,h-3.75,0,j*pi/2):
                    for k in [-2,-1,0,1,2]:
                        block((k*r*.367,.7,r+.06),(r*.245,1.59,.1),pine,'wood')
                        block((k*r*.367,.71,r+.125),(r*.173,1.34,.06),'f8ab4f','lit')
                        beam((k*r*.367,0,r+.18),(k*r*.367,1.54,r+.18),.081,pine,'wood')
        eave(width,h,1.18)
    finial(0,h+5.07,0,4.32)
    if court:
        for sign in [-1,1]:
            with at(sign*13,0,0):
                for j in range(-4,5):column(0,j*3.,3.8,.246,red)
                block((0,4.,0),(4.3,.49,27),jade,'slate')
def torii(x,z,h):
    for s in [-1,1]:
        cyl(x+s*.382*h,0,z,.059*h,h,red,'wood',.047*h)
        solid((x+s*.382*h,.5*h,z),(.11*h,h,.11*h))
        cyl(x+s*.382*h,0,z,.073*h,h*.135,iron,'iron')
    for off in [.76,.98]:
        block((x,h*off,z),(h*1.24,h*.065,h*.094),red,'wood')
    block((x,h*.89,z),(h*.158,h*.237,h*.12),iron,'wood')
    for i in range(18):
        a=i/9.-1;b=a+1/9.
        beam((x+a*h*.72,h*(1.046+.059*a**4),z),(x+b*h*.72,h*(1.046+.059*b**4),z),h*.04,iron,'slate',h*.171)
def lodge(style):
    pave(20)
    with at(0,0,-6):
        for i in range(3):
            with at(0,i*4.8,0):
                if i>0:block((0,2.38,0),(27,4.8,11.76),[cream,'d89861','f1cd92'][style],'trim')
                for s in [-1,1]:
                    for x in [-11,-5.5,0,5.5,11]:
                        if i==0:
                            if x!=0:column(x,s*5.6,4.8,.51,red if style==0 else cream)
                        else:
                            with at(x,0,s*5.95,0 if s>0 else pi):
                                window(0,.42,0,2.,3.,'ffcd78')
                                for a in [-1,1]:block((1.41*a,1.89,0),(.71,2.59,.159),[jade,pine,'497789'][style],'wood')
                    block((0,4.66,s*5.89),(28.,.32,.68),cream,'trim')
        for s in [-1,1]:
            poly([(-15,14.38,7*s),(15,14.38,7*s),(15,19,0),(-15,19,0)],['495e52','b34d2a','b7673e'][style],'slate')
            poly([(13*s,14.,6.),(13*s,14.,-6.),(13*s,19.,0)],cream,'trim')
            for x in range(-15,16,2):beam((x,14.38,7*s),(x,19,0),.126,pine,'wood')
        if style==0:
            for j in [-1,1]:lantern(j*2.3,4.41,5.96,2.01)
        for x in [-7,7]:
            prop('models/wooden_picnic_table',x,.05,3.2,1.05,1.57)
            prop('north/wooden_barrels_01',x-2.6,.06,.2,1.21)
    if style==1:
        with at(-17,0,2):tower(0,0,3.91,20,7.)
    if style==2:
        for j in range(-2,3):torii(0,3.21*j+11,5.6)
def drum(x,z,r,h):
    cyl(x,-.02,z,r,h,cream,'trim',r*.54,28)
    solid((x,h*.5,z),(r*1.11,h,r*1.11))
    for l in range(5):
        w=r*(1.-l*.46/5)
        cyl(x,l*h/5,z,w+.15,.36,pine,'wood',n=28)
        for s in [-1,1]:block((x,h*(l+.5)/5,z+s*(w-.2)),(1.,1.55,.26),iron,'wood')
    cyl(x,h,z,r*.69,1.58,pine,'wood',n=22)
    cyl(x,h+1.45,z,r*.8,r*1.1,'764337','slate',.09,28)
def pantry(s,style):
    # Timber back bar: three bays of uneven books, spice jars and flagons.
    with at(s*6.74,.048,-10.11):
        w=9.22
        block((0,1.42,-.11),(w,2.85,.32),'634334','wood',True)
        for j in range(5):
            block(((j-2)*2.31,1.42,.21),(.13,2.85,.68),pine,'wood')
        for j in range(6):
            y=.12+j*.542
            block((0,y,.21),(w,.064,.68),'9c6337','wood')
            if j==5:break
            for k in range(4):
                x=(k-1.5)*2.31
                if (j+k+style)%3==0:
                    for n in range(10):
                        h=rand(.26,.45)
                        c=pick(['974733','5d7165','454b58','4c3630','995535','d7b381'])
                        block((x+(n-4.5)*.191,y+.032+h/2,.31),(.165,h,.23),c,'canvas')
                        block((x+(n-4.5)*.191,y+.13,.431),(.157,.021,.009),'e9b358','gold')
                else:
                    for n in range(7):
                        if rand(0,1)<.17:continue
                        x0=x+(n-3)*.292
                        r=rand(.069,.119);h=rand(.18,.29)
                        c=pick(['4b6965','37624a','3e5143','813e31','af6d39','eed4a7'])
                        cyl(x0,y+.032,.33,r,h,c,'glass',n=8)
                        cyl(x0,y+.032+h,.33,r,.069,c,'glass',.041,8)
                        cyl(x0,y+.1+h,.33,.041,.092,c,'glass',n=8)
                        cyl(x0,y+.17+h,.33,.052,.037,bronze,'gold',n=8)
                        cyl(x0,y+.076,.33,r+.004,.09,'e3ce9d','trim',n=8)
    # A runner, lamps and a bowl of fruit at each table.
    for k in range(5):block((s*(1.29+.98*k),.613,-6.999),(.75,.79,.063),'bd8053','wood')
    for y in [.18,1.04]:block((3.32*s,y,-6.93),(5.59,.054,.133),bronze,'gold')
    prop('settlement/potted_plant_01',s*10.16,.046,-7.78,2.45)
    prop('settlement/lantern_chandelier_01',s*6.5,2.93,-4.48,1.51)
    prop('settlement/wooden_bucket_02',s*9.24,.06,-8.12,.69)
    prop('settlement/carved_wooden_plate',s*3.43,1.298,-7.26,.066)
    for k in range(4):
        prop('settlement/food_apple_01',s*3.43+.122*sin(k*pi/2),1.331,-7.26+.122*cos(k*pi/2),.134,k*1.22)
    solid((s*7,.45,-2.8),(1.63,.84,2.04))
    block((s*4.21,3.71,-11.39),(6.37,.96,.092),'2b4d4b','wood')
    for x in [1.,3.,5.,7.,9.,11.]:
        beam((s*x,2.85,-11.42),(s*x,4.35,-11.42),.19,pine,'wood')

def shop(style):
    # Open centre bay. Each side has glass panes, a counter, merchandise,
    # shutters and a suspended striped canvas awning with a scalloped edge.
    palette=[('32635c','b5472b'),('af472d','d39a3e'),('394555','6b9664')][style]
    block((0,2.4,-11.72),(27,4.82,.4),cream,'trim',True)
    block((0,4.67,-6),(27,.33,11.92),pine,'wood')
    for i in range(-6,7):
        block((i*2.,4.49,-6),(.17,.28,12.81),pine,'wood')
    for s in [-1,1]:
        block((s*13.29,2.38,-6),(.41,4.76,11.53),cream,'trim',True)
        block((s*12.24,2.38,-.32),(2.49,4.76,.38),cream,'trim',True)
        block((s*6.73,.53,-.39),(8.58,1.03,.24),pine,'wood',True)
        solid((s*6.73,2.33,-.39),(8.58,4.66,.19))
        for x in [3.02,8.24]:
            with at(x*s,0,0):
                for k in [-1,0,1]:
                    if x==3.02 and k==-s:continue
                    block((k*1.58,2.4,-.39),(1.52,2.55,.154),'6a756d','glass')
                    for y in [1.85,2.81]:block((k*1.58,y,-.29),(1.55,.071,.086),bronze,'wood')
                    for sign in [-1,1]:
                        block((k*1.58+.791*sign,2.4,-.26),(.094,2.69,.177),pine,'wood')
                for y in [1.04,3.7]:
                    block((0,y,-.212),(5.06,.15,.52),pine,'wood')
                for j in range(-6,7):
                    c=palette[0] if j%2 else 'f3dfb5'
                    x0=j*.368
                    for k in range(3):
                        a=k/3;b=a+.3334
                        def pt(u,v):return x0+u,3.97-.88*v+.19*sin(pi*v),v*1.85
                        poly([pt(-.189,a),pt(-.189,b),pt(.189,b),pt(.189,a)],c,'canvas')
                    poly([(x0-.188,3.1,1.85),(x0-.188,2.93,1.85),(x0,2.82,1.85),(x0+.188,2.93,1.85),(x0+.188,3.1,1.85)],c,'canvas')
                for side in [-1,1]:
                    beam((side*2.36,3.1,1.85),(side*2.36,3.94,-.1),.076,iron,'iron')
                block((0,3.09,1.82),(4.85,.081,.085),iron,'iron')
        pantry(s,style)
        for j in range(3):
            x=s*(2.2+j*1.22)
            prop('settlement/wooden_stool_01',x,.04,-6.23,.64)
        block((3.25*s,.63,-7.41),(5.6,1.16,.77),pine,'wood',True)
        block((3.25*s,1.24,-7.41),(5.9,.09,1.13),cream,'trim')
        prop('settlement/wine_bottles_01',4.56*s,1.3,-7.5,.37)
        prop('settlement/binder_notebook',2.48*s,1.31,-7.27,.06)
        prop('bastion/vintage_oil_lamp',1.1*s,1.31,-7.5,.52)
        for z in [-6.,-2.9]:
            lantern(2.31*s,4.48,z,1.71)
        for x in [1.4,10.4]:
            prop('settlement/potted_plant_01',x*s,.05,.57,1.56)
    # One side doorway on the axis, clear of the pillars.
    for z in [-.28,-5.8]:
        block((.0,3.84,z),(5.48,1.,.18),palette[0],'wood')
        for i in range(13):
            block(((i-6)*.39,3.86,z+.11),(.06,.62 if i%2 else .28,.061),bronze,'gold')
    for y in [5.06,9.9]:
        for s in [-1,1]:
            block((s*13.56,y,-6),(.27,.19,12.1),cream,'trim')
    for s in [-1,1]:
        x=11.03*s
        block((x,15.84,-6),(1.18,5.42,1.96),'c78361','stone')
        block((x,18.57,-6),(1.52,.21,2.21),cream,'trim')

def stall(x,z,t,tint):
    with at(x,0,z,t):
        for sign in [-1,1]:
            for a in [-.9,.9]:
                block((sign*1.92,1.42,a),(.121,2.83,.121),pine,'wood')
            beam((sign*1.92,2.7,1.25),(sign*1.92,3.59,0),.136,pine,'wood')
            beam((sign*1.92,2.7,-1.25),(sign*1.92,3.59,0),.136,pine,'wood')
            lantern(1.89*sign,2.61,.97,1.2)
            for k in range(13):
                x0=(k-6)*.363
                c=tint if k%2 else 'e5cc9e'
                poly([(x0-.183,3.5,0),(x0+.183,3.5,0),(x0+.183,2.63,sign*1.36),(x0-.183,2.63,sign*1.36)],c,'canvas')
                block((x0,2.52,sign*1.355),(.364,.25,.035),c,'canvas')
        block((0,.55,.65),(4.11,1.,.822),pine,'wood',True)
        block((0,1.095,.65),(4.32,.108,1.),'b98552','wood')
        for j,key in enumerate(['wicker_basket_01','wine_bottles_01','pot_enamel_01','wooden_bucket_02']):
            prop('settlement/'+key,-1.46+j*.94,1.15,.64,rand(.36,.56))
        prop('models/wooden_crate_02',2.63,.03,.51,.71)
        prop('north/wooden_barrels_01',-2.8,.03,.31,1.24)
def yard(i):
    if i in [0,8,15]:
        shop([0,8,15].index(i))
        for s in [-1,1]:
            for j in range(2 if i==8 else 1):
                stall(10.6*s,8.1+j*7.3,-s*(1.+.37*j),['9d4534','4a8073','364563'][int(s)+j])
    if i in [1,12]:
        for x in [-1,1]:
            for j in range(4):
                z=9.+j*3.4
                cyl(x*6.7,.03,z,.53,.51,cream,'stone',.39,8)
                cyl(x*6.7,.54,z,.244,.95,cream,'stone',.32,8)
                cyl(x*6.7,1.5,z,.49,.54,'ed7236','lit',n=8)
                cyl(x*6.7,2.04,z,.63,.45,jade,'slate',.091,8)
                cyl(x*6.7,2.45,z,.095,.26,bronze,'gold',.02)
        if i==12:torii(0,15,8.19)
    if i in [2,7,11,14]:
        # Drinking fountain with a shallow pool, a scalloped rim and spout.
        with at(0,0,11.4 if i in [2,7] else 0):
            for r,y,h in [(3.,.04,.12),(2.88,.16,.14),(2.77,.31,.12),(2.79,.57,.19)]:
                ring(0,y,0,r,h,cream,'stone',32,True)
            cyl(0,.03,0,2.74,.485,'479c99','water',n=32)
            for y,r,h,t in [(.44,1.6,.47,.73),(.91,.81,1.29,.32),(2.2,.31,.54,1.47),(2.74,1.47,.16,1.54),(2.9,.22,.9,.18),(3.8,.16,.32,.71)]:
                cyl(0,y,0,r,h,cream,'trim',t,20)
            for n in range(18):
                a=n*tau/18
                def pos(k):
                    return (1.48+k*.71)*cos(a),2.85+.44*k-2.88*k*k,(1.48+k*.71)*sin(a)
                for j in range(6):
                    beam(pos(j/6),pos((j+1)/6),rand(.035,.074),'b0e4de','water')
            solid((0,1.43,0),(1.52,2.86,1.52))
    if i in [3,5,6,16]:
        for s in [-1,1]:
            for k in range(4):
                with at(s*(11.8+k*1.86),0,20.3+rand(.5,2.8),rand(-.75,.75)):
                    cyl(0,0,0,.72,rand(.72,3.2),'cf9c78','rock',rand(.5,.83),10)
            prop('bastion/horse_statue_01',s*6.85,.11,25,3.75,-s*.58)
    if i in [4,9,13]:
        for s in [-1,1]:
            for k in range(6):
                x=s*10.4
                z=12.+3.3*k
                cyl(x,0,z,.123,1.18,pine,'wood',n=6)
                for h in [.38,.9]:
                    block((x,h,z+1.65),(.14,.14,3.35),pine,'wood')
            prop('north/wooden_barrels_01',s*11,.04,24,1.22)
    # A footpath, laid with irregular stone setts. The outer edges break
    # up the straight path so it meets the grass rather than a flat quad.
    for j in range(24):
        z=12.+.94*j
        for k in range(-3,4):
            if abs(k)==3 and rand(0,1)<.5:continue
            block((k*.788+(.24 if j%2 else 0),rand(.022,.036),z),(rand(.72,.784),.043,.909),pick(['d8cdb4','bfa789','bb9f7c','f9e3bc']),'paving')
    for s in [-1,1]:
        if i not in [3,4,5,6,16]:
            for z in [20.1,25.3,30.9]:
                prop('models/shrub_02',s*6.2,.008,z,rand(1.05,1.69),rand(0,tau))
                prop('north/flower_gazania',s*5.46,.024,z+.53,.64,rand(0,tau))
                prop('north/flower_heliophila',s*5.9,.024,z-.62,.77,rand(0,tau))
        else:
            prop('canyon/rock_07',s*9.2,-.13,29.4,1.83,s)
            prop('canyon/rock_09',s*14.1,-.12,24.41,2.44,-s)
    if i==7:
        cyl(0,31.87,0,6.56,.61,pine,'wood',n=42)
        for i in range(36):
            a=i*tau/36
            with at(0,0,0,a):
                cyl(0,32.35,6.34,.079,1.53,iron,'iron')
                solid((0,33.5,6.32),(1.24,2.12,.14))
                solid((0,33.5,3.45),(.68,2.12,.17))
                solid((0,32.24,4.93),(1.24,.48,3.11))
        for s in [-1,1]:
            block((s*.57,16.19,6.48),(.16,32.62,.18),iron,'iron')
            block((s*.69,16.19,6.43),(.071,32.69,.09),bronze,'gold')
        for n in range(83):
            block((0,.15+n*.39,6.49),(1.13,.094,.15),'bb8547','wood')
        block((0,1.38,6.31),(1.59,2.78,.44),pine,'wood',True)
        for y in [33.05,33.85]:
            ring(0,y,0,6.34,.087,iron,'iron',36,True)
    if i==10:
        for a in [-1,1]:
            prop('bastion/gothic_statue',a*6.4,.04,13,4.6,-a*.61)

def site(j):
    yard(j)
    if j in [0,8,15]:lodge([0,8,15].index(j))
    elif j in [1,12]:
        pagoda(3 if j==1 else 5,j==1)
        if j==1:
            torii(0,15,9.2)
            for s in [-1,1]:
                with at(s*15,0,-11):
                    block((0,3.7,0),(16,7.4,6),cream,'stone',True)
                    for i in range(-4,5):block((i*1.87,8.,2.51),(1.14,1.34,.82),cream,'stone')
    elif j==2:
        pave(19)
        with at(0,0,0):
            arcade(6,7,8,3.52)
            arcade(6,7,5,3.,'ebad82',13.15)
            for i in range(49):block(((i-24)*.897,23.58,1.41),(.141,1.36,.18),cream,'stone')
            beam((-22.,24.22,1.41),(22.,24.22,1.41),.145,cream)
    elif j==3:
        pave()
        block((0,14,-6),(36,29,12),'be7650','rock',True)
        for i in range(-9,10):cyl(i*2.,0,-6,rand(3,5),rand(26,38),'d39061','rock',rand(1,3),9)
        for j in range(2):
            with at(0,j*11.35,.0):
                for i in [-13,-9,-5,5,9,13]:column(i,4,10.5,.81,'d69868')
                for b in range(4):block((0,10.61+b*.29,3),(30+b*.44,.33,4+b*.25),'fbb382','stone')
                block((0,4.,.162),(6,8.,.36),iron,'wood')
                for s in [-1,1]:prop('bastion/gothic_statue',s*6.8,.1,3.3,5.8)
        for s in [-1,1]:beam((0,28.,4.8),(15.4*s,22.98,4.8),.79,'fcbd8b','stone',2.)
    elif j==4:
        for i in [-1,0,1]:drum(i*16,-abs(i)*11,4.57,14.64)
    elif j==5:
        for i in range(29):
            side=46.-i*1.55
            block((0,.554+i*1.06,0),(side,1.08,side),pick(['e3bb80','e1bb84','dbab67','f5c989']),'stone',True)
            for s in [-1,1]:block((s*(side*.5-.35),1.08+i*1.06,0),(.55,.06,side),'e6bb79','trim')
        for s in [-1,1]:
            with at(s*12,0,25):cyl(0,0,0,1.09,9.,cream,'stone',.61,4,pi/4);cyl(0,9,0,.61,1.8,bronze,'gold',.01,4,pi/4)
    elif j==6:
        pave(21)
        for i in range(16):
            with at(sin(i*pi/8)*17,0,cos(i*pi/8)*17,i*pi/8):
                if i in [0,8]:continue
                block((0,4.6,0),(2.,9.,2.),'796252','rock',True)
                for l in range(6):block((0,1.+l*1.33,-1.03),(.17,.54,.11),'79eee8','lit')
                cyl(0,9.,0,1.39,3.1,'b09b6b','gold',.016,6)
        for i in range(10):ring(0,.06,.0,3.+i*1.56,.128,bronze,'gold',46,True)
    elif j==7:
        pave(14)
        drum(0,0,6.1,32.)
        for i in range(4):cyl(0,6.+7.*i,0,5.68-.61*i,2.38,red,'trim',5.49-.61*i,32)
        cyl(0,31.75,0,5.,.7,iron,'iron',n=30)
        cyl(0,32.48,0,3.26,3.1,'ffe683','lit',n=30)
        for i in range(18):cyl(3.3*sin(i*tau/18),32,3.3*cos(i*tau/18),.116,4.,iron,'iron')
    elif j==9:
        pave(15)
        for i in range(12):
            with at(0,0,0,i*pi/6):
                column(0,13,8.,.55,pine)
                beam((0,8,13),(0,14,6),.57,pine,'wood')
                lantern(0,7.61,12.1,2.3)
        for y in range(3):ring(0,7.85+y*.26,0,13.,.297,pine,'wood',24,True)
    elif j==10:
        pave(19)
        for k in range(-8,9):
            a=k*.314159+pi
            with at(20*sin(a),0,20*cos(a),a):
                arcade(1,6.37,4.8,1.5)
                arcade(1,6.37,3.8,1.33,'ebd8bb',9.13)
            for j in range(10):
                r=9+j*1.01
                with at(r*sin(a),0,r*cos(a),a):
                    block((0,j*.21+.17,0),(r*.322,j*.42+.31,1.14),'d4b998','stone',True)
        ring(0,.05,0,7.92,.45,bronze,'gold',52,True)
    elif j in [11,14]:
        pave(19)
        for s in [-1,1]:
            with at(s*14,0,0,pi*.5):arcade(5,5.6,4.55,1.79)
        with at(0,0,-13):arcade(5,5.6,4.55,1.79)
        for k in range(12):
            a=k*pi/6
            column(8*sin(a),8*cos(a),10.,.418)
        for i in range(13):
            a=i*pi/26;b=a+pi/26
            cyl(0,10+8.62*sin(a),0,9.19*cos(a),8.62*(sin(b)-sin(a)),jade if j==14 else blue,'slate',9.19*cos(b),36)
        for k in range(18):
            for v in range(8):
                a=k*pi/9
                def point(v):
                    t=v*pi/16
                    return (9.23*cos(t)*sin(a),10.02+8.62*sin(t),9.23*cos(t)*cos(a))
                beam(point(v),point(v+1),.13,bronze,'gold')
        finial(0,18.5,0,4.68)
        if j==14:
            for i in range(4):
                with at(19 if i%2 else -19,0,17 if i//2 else -17):tower(0,0,2.56,18,5.4)
    elif j==13:
        pave(18)
        for j in range(8):
            a=j*pi/4
            column(10*sin(a),10*cos(a),8.,.74)
            finial(10*sin(a),8.5,10*cos(a))
        cyl(0,7.96,0,11,.78,cream,'trim',n=32)
        cyl(0,8.74,0,9.1,1.24,bronze,'gold',8.6,32)
        for i in range(8):ring(0,.046,0,1.+i*1.06,.09,bronze,'gold',48,True)
    elif j==16:
        pave(17)
        for s in [-1,1]:
            for k in range(-3,4):
                column(10*s,k*4.5,11.8 if k!=2 or s<0 else 6.)
            for k in range(-1,2):column(k*5,s*13.5,11.8)
            block((0,12.32,13.5*s),(23.,1.23,2.19),cream,'trim')
            beam((s*11.5,13.19,13.5),(0.,17.3,13.5),.86,cream,'stone',1.87)
            block((10.*s,12.26,0),(2.,.73,25.59),cream,'trim')
            prop('bastion/gothic_statue',s*4.8,.055,.0,6.2)
    for sign in [-1,1]:
        x=sign*4.53
        cyl(x,.04,26,.47,.75,cream,'stone',n=9)
        cyl(x,.79,26,.12,3.91,iron,'iron')
        lantern(x,4.68,26,1.63)
        if j not in [5,6,7]:
            prop('settlement/potted_plant_01',x*1.42,.1,23,1.24)
def bridge():
    n=39
    dx=40.
    for i in range(n):
        x=13572+dx*(i+.5)
        with at(x,31.,3200):
            block((0,-.78,0),(dx+.02,1.78,11.32),'b3ab93','stone',True)
            block((0,.12,0),(dx,.031,10.78),'a99882','paving')
            for sign in [-1,1]:
                z=sign*5.39
                solid((0,.64,z),(dx,1.25,.42))
                block((0,.31,z),(dx,.52,.6),cream,'trim')
                for k in range(10):block((k*4.-18,.8,z),(.32,1.17,.38),red,'wood')
                for h in [.84,1.29]:block((0,h,z),(dx,.126,.182),pine,'wood')
                cyl(0,.09,z,.106,4.9,iron,'iron')
                lantern(0,5,z,1.24)
                if i>4 and i<35:
                    block((0,-38.,sign*3.71),(4.6,76.,3.14),cream,'stone')
                    if i%9==0:
                        block((0,14.,z),(2.7,32.,1.94),red,'trim')
                        if sign==1:block((0,25.,0),(2.64,1.38,12.89),red,'trim')
                        for side in [-1,1]:
                            for j in range(1,10):
                                beam((0,29.-j*.5,z),(side*j*13.,.25,z),.137,'d3b699','iron')
def save(name):
    blob=bytearray()
    h={'meshes':[],'collision':solids,'props':props}
    for (zone,m),arrays in mats.items():
        offsets=[]
        for a in arrays:
            offsets.append([len(blob),len(blob)+4*len(a)])
            blob+=a.tobytes()
        h['meshes'].append([zone,m,offsets])
    meta=json.dumps(h,separators=(',',':')).encode()
    (OUT/(name+'.land')).write_bytes(struct.pack('<II',len(meta),len(blob))+meta+zlib.compress(blob,4))
    mats.clear();solids.clear();props.clear()
if __name__=='__main__':
    paths=np.vstack([*list(routes()),np.linspace([14336,3200,31],[15144,3200,31],96)])[:,0:2]
    angles=[]
    for i,(_,px,pz,height,note) in enumerate(STATIONS):
        def room(t):
            offset=np.array([px+53*sin(t),pz+53*cos(t)])
            return min(50,np.linalg.norm(paths-offset,axis=1).min())
        a=max([tau*j/72 for j in range(72)],key=room)
        angles.append(round(a,5))
        print(i,round(room(a),2),round(a,2))
        site(i)
        save('site%02d'%i)
    bridge()
    save('crossing')
    (OUT/'angles.trail').write_text(json.dumps(angles))
