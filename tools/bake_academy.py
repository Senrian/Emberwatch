"""Bake the Star Tide campus. Metres, y up, entrance faces south (+z).
Run with plain Python, no DCC plug-ins. The .land file uses the same packaging
rules as the rest of the world. Geometry and physics share a local frame."""
import math, random, json, struct, zlib
from collections import defaultdict
from pathlib import Path
from array import array
from functools import lru_cache
from math import sin,cos,pi,tau,sqrt
from contextlib import contextmanager
rng=random.Random(81268)
pick=rng.choice
rand=rng.uniform
def plus(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def scale(a,s):return tuple(x*s for x in a)
def cross(a,b):return a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]
def unit(a):
    n=sqrt(sum(x*x for x in a))
    return scale(a,1/n) if n>1e-6 else (0,0,0)
def rot(p,ang):
    x,y,z=p
    return x*cos(ang)+z*sin(ang),y,z*cos(ang)-x*sin(ang)
org=(0,0,0)
ang=0
part='island'
def tr(p):return plus(org,rot(p,ang))
@contextmanager
def at(x,y,z,yaw=0,section=None):
    global org,ang,part
    old=org,ang,part
    org,ang,part=tr((x,y,z)),ang+yaw,section or part
    yield
    org,ang,part=old
mats=defaultdict(lambda:[array('f'),array('f'),array('f'),array('I')])
solids=[]
props=[]
@lru_cache(None)
def rgb(s):return tuple(i/255 for i in bytes.fromhex(s))+(1.,)
def face(points,c,m):
    a,b,d=points[:3]
    normal=unit(cross(sub(b,a),sub(d,a)))
    if normal==(0,0,0):return
    verts,ns,cs,idx=mats[(part,m)]
    start=len(verts)//3
    col=rgb(c)
    for p in points:
        verts.extend(p);ns.extend(normal);cs.extend(col)
    for j in range(2,len(points)):idx.extend((start,start+j,start+j-1))
def poly(points,c,m='stone'):face([tr(p) for p in points],c,m)
def block(pos,size,c='d8cfbc',m='stone',hit=False,axes=None):
    x,y,z=[s*.5 for s in size]
    if axes:
        a,b,d=axes
        pts=[tr(plus(pos,plus(scale(a,i),plus(scale(b,j),scale(d,k))))) for k in (-z,z) for j in (-y,y) for i in (-x,x)]
    else:
        u,v,w=pos
        pts=[tr((u+i,v+j,w+k)) for k in (-z,z) for j in (-y,y) for i in (-x,x)]
    for f in [(4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(2,6,7,3),(0,1,5,4)]:face([pts[i] for i in f],c,m)
    if hit:solid(pos,size)
def solid(pos,size):solids.append([*tr(pos),*size,ang])
def prop(key,x,y,z,h,angle=0):props.append([key,*tr((x,y,z)),h,ang+angle])
def beam(a,b,w,c='b9a58a',m='trim',depth=None):
    u=unit(sub(b,a));v=unit(cross((0,0,1) if abs(u[2])<.95 else (0,1,0),u))
    block(scale(plus(a,b),.5),(sqrt(sum(x*x for x in sub(a,b)))+w*.22,w,depth or w),c,m,False,(u,v,cross(u,v)))
def cyl(x,y,z,r,h,c,m='trim',top=None,n=12,phase=0,cap=True):
    top=r if top is None else top
    a=[tr((x+sin(phase+i*tau/n)*r,y,z+cos(phase+i*tau/n)*r)) for i in range(n)]
    b=[tr((x+sin(phase+i*tau/n)*top,y+h,z+cos(phase+i*tau/n)*top)) for i in range(n)]
    for i in range(n):
        j=(i+1)%n
        face([a[i],a[j],b[j],b[i]],c,m)
    if cap:
        face(b,c,m)
        face(a[::-1],c,m)
def ring(x,y,z,r,t,c='c59449',m='gold',n=24,flat=False):
    pts=[(x+r*cos(i*tau/n),y if flat else y+r*sin(i*tau/n),z+r*sin(i*tau/n) if flat else z) for i in range(n)]
    for j in range(n):beam(pts[j-1],pts[j],t,c,m)
def finial(x,y,z,h=2.3):
    cyl(x,y,z,.09,h,'97633a','gold',.03,7)
    cyl(x,y+h*.47,z,.025,.22,'ffd177','gold',.19,7)
    cyl(x,y+h*.47+.22,z,.19,.24,'e7b464','gold',.022,7)
    beam((x-.48,y+h*.7,z),(x+.48,y+h*.7,z),.062,'eabd70','gold')
def arc(r,h,steps=7):
    # Twin centres give the lancets a sharp apex and a vertical spring line.
    return [(s*r*(cos(t*pi/3)*2-1),h*sin(t*pi/3)/.8660254) for s in (-1,1) for t in ([i/steps for i in range(steps)] if s<0 else [i/steps for i in range(steps,-1,-1)])]
def arch(x,y,z,r,h,t,c='ded3b9',depth=None,fill=None):
    line=arc(r,h)
    if fill:
        a=(x,y,z)
        for i in range(1,len(line)):
            p,q=line[i-1],line[i]
            poly([a,(x+q[0],y+q[1],z),(x+p[0],y+p[1],z)],fill[0],fill[1])
    for p,q in zip(line,line[1:]):beam((x+p[0],y+p[1],z),(x+q[0],y+q[1],z),t,c,'trim',depth)
def pier(x,z,h,r=.36):
    cyl(x,0,z,r,h,'c6b8a0','trim',r*.91,10)
    for y,ri,ro,ht in [(0,1.63,1.63,.34),(.34,1.66,1.12,.24),(.58,1.2,1.2,.14),(h-.57,1.21,1.21,.13),(h-.44,1.04,1.62,.33),(h-.11,1.7,1.7,.15)]:
        cyl(x,y,z,r*ri,ht,'e4ceac','trim',r*ro,10)
def window(x,y,z,width,h,glow=None,style=1):
    r=width/2; a=min(r*1.5,h*.36);v=y+h-a
    tint=glow or pick(['ffb050','ffce7a','f8a343','da7739','354659','263247'])
    m='lit' if tint[0] in 'fed' else 'glass'
    block((x,y+(h-a)*.5,z),(width,h-a,.064),tint,m)
    pts=arc(r,a,4)
    for p,q in zip(pts,pts[1:]):poly([(x,v-.02,z+.03),(x+q[0],v+q[1],z+.03),(x+p[0],v+p[1],z+.03)],tint,m)
    for side in [-1,1]:
        block((x+side*r,(y+v)/2,z+.032),(.14,v-y,.21),'9f9081','trim')
    for p,q in zip(pts,pts[1:]):beam((x+p[0],v+p[1],z+.06),(x+q[0],v+q[1],z+.06),.13,'b4a68b','trim',.22)
    block((x,y-.08,z+.05),(width+.45,.19,.39),'e2d3b9','trim')
    if style:
        block((x,y+h*.5,z+.07),(.074,h,.075),'42312c','iron')
        for t in [.45,.92]:block((x,y+(v-y)*t,z+.074),(width,.065,.084),'46392b','iron')
    if style>1:
        for s in [-1,1]:
            beam((x,v,z+.08),(x+s*r*.74,v+a*.4,z+.08),.085,'453425','iron')
        for s in [-1,1]:
            for k in range(4):
                d=(v-y)*k/4
                beam((x+s*r,y+d,z+.081),(x,y+d+(v-y)/4,z+.081),.025,'694734','iron')
                beam((x,y+d,z+.081),(x+s*r,y+d+(v-y)/4,z+.081),.025,'694734','iron')
def rose(x,y,z,r):
    # Twelve amber and blue lenses surround an eight-pointed star.
    colors=['ffd069','ff8f43','5fbad9','56dcde','ffda84','669dca']
    for k in range(24):
        a,b=tau*k/24,tau*(k+1)/24
        def pt(d,t,off=.0):return (x+d*r*cos(t),y+d*r*sin(t),z+off)
        poly([(x,y,z),pt(.995,a),pt(.995,b)],'16364f','lit')
        for q,t,col in [(.14,.49,colors[(k//2)%6]),(.51,.95,colors[(k//2+2)%6])]:
            poly([pt(q,a,.02),pt((q+t)/2,a,.02),pt(t,(a+b)*.5,.02),pt((q+t)/2,b,.02),pt(q,b,.02)],col,'lit')
        beam(pt(.14,a,.066),pt(.99,a,.066),.055,'6c4833','gold')
        if not k%2:
            beam(pt(.49,a,.086),pt(.91,b,.086),.11,'dec7a0')
            beam(pt(.91,b,.086),pt(.49,b+tau/24,.086),.11,'dec7a0')
    for d,t in [(1.1,.22),(.99,.105),(.49,.107),(.16,.092)]:ring(x,y,z+.09,r*d,t,'debe8a','trim',36)
    for i in range(8):
        a=tau*i/8
        beam((x,y,z+.13),(x+r*.43*cos(a),y+r*.43*sin(a),z+.13),.088,'ffe3a0','lit')
def tower(x,z,r,h,roof,spike=True,balcony=False):
    with at(x,0,z):
        n=12 if r>3.1 else 8
        phase=-pi/n
        cyl(0,-12.2,0,r*1.31,13,'aaa99e','rock',r*1.05,n,phase)
        cyl(0,-.1,0,r,h+.1,'e0d1ae','stone',None,n,phase)
        cyl(0,.25,0,r*1.14,2.4,'9f9689','stone',r,n,phase)
        if abs(z)<35:
            for j in range(n//2):
                with at(0,0,0,j*tau/n):solid((0,h/2,0),(r*.56,h,2*r*cos(pi/n)))
        for y,w,t in [(2.53,.12,.28),(h*.53,.13,.27),(h-2.4,.17,.24),(h-.85,.46,.62),(h-.23,.64,.24)]:
            cyl(0,y,0,r+w,t,'c4b8a4','trim',None,n,phase)
        for j in range(n):
            with at(0,0,0,tau*j/n):
                d=cos(pi/n)*r
                for k in range(4,int(h)-3,5):
                    if (k+j)%3!=0:window(0,k+.35,d+.027,min(r*.31,1.23),3.05,None,1)
                if balcony:
                    block((0,h+.58,d+.22),(r*.34,1.24,.58),'cfb996','stone')
                if r>3.55:
                    block((r*sin(pi/n),h*.5,d-.09),(.39,h-.9,.61),'cabba3','trim')
                    block((0,h-1.25,d+.06),(.42,.91,.66),'897461','trim')
        if not spike:return
        for i in range(3):
            a,b=[(0,.2),(.195,.54),(.535,1)][i]
            cyl(0,h+roof*a,0,(r+.78)*(1-a)**1.2+.11,roof*(b-a),'65869b','slate',max(.094,(r+.74)*(1-b)**1.2),n,phase)
            cyl(0,h+roof*a,0,(r+.78)*(1-a)**1.2+.16,.17,'53717c','iron',None,n,phase)
        for j in range(n):
            a=tau*j/n+phase
            for t,u in [(0,.2),(.2,.54),(.54,1)]:
                def seam(f):return ((r+.92)*(1-f)**1.2*sin(a),h+roof*f+.06,(r+.92)*(1-f)**1.2*cos(a))
                beam(seam(t),seam(u),.102,'a0986b','gold')
        finial(0,h+roof,0,2.6)
def gable(x,y,z,w,h,d):
    with at(x,y,z):
        for s in [-1,1]:
            # Roof faces, gable ends, copper ridge and flashing.
            tip=(0,h,0)
            poly([(0,h,-d/2),(0,h,d/2),(w/2,0,d/2),(w/2,0,-d/2)] if s==1 else [(0,h,d/2),(0,h,-d/2),(-w/2,0,-d/2),(-w/2,0,d/2)],'698597','slate')
            block((s*w*.5,0,0),(.32,.42,d),'998765','trim')
            poly([(s*(-w*.5+.63),-.14,s*(d/2-.7)),(s*(w*.5-.63),-.14,s*(d/2-.7)),(0,h,s*(d/2-.7))],'d4b891','stone')
            for side in [-1,1]:
                beam((0,h,s*d*.5),(w*.5*side,0,s*d*.5),.37,'b9ab8b')
        block((0,h+.12,0),(.48,.46,d+.24),'ad8948','gold')
        for k in range(int(d/5)):
            cyl(0,h+.2,-d*.5+2.5+k*5,.23,1.23,'c3a15c','gold',.03,6)
def lantern(x,y,z,s=1):
    cyl(x,y,z,.19*s,.12*s,'836b46','gold',None,6)
    cyl(x,y+.12*s,z,.13*s,.43*s,'ffd286','lit',.17*s,6)
    cyl(x,y+.55*s,z,.24*s,.23*s,'5e4b37','gold',.03,6)
def spirepost(x,z,h=4):
    block((x,h/2,z),(.72,h,.72),'d6c7ac','stone')
    block((x,h,z),(1,.32,1),'efe2bd','trim')
    cyl(x,h+.16,z,.7,2.1,'7c9eae','slate',.04,4,pi*.25)
def campus():
    # Lake plinth, waterline crags, quay and the 11-span viaduct.
    block((0,-6,-2),(88,12,82),'c4bda7','rock')
    solid((0,-.27,-2),(88,.54,82))
    block((0,-.24,-2),(88.6,.48,82.55),'e7dac2','paving')
    for side in [-1,1]:
        block((side*44,.57,-2),(.6,1.15,82),'c3b597','stone',True)
        block((side*44,1.17,-2),(.86,.14,82),'e1d7c5','trim')
        block((side*24,.56,38.9),(40,1.12,.7),'cfbea7','stone',True)
        block((side*24,1.14,38.9),(40,.17,.93),'e1d7c5','trim')
        for j in range(22):
            x=side*rand(42,48);z=rand(-49,39)
            cyl(x,-14,z,rand(3.4,6.4),rand(6,9),pick(['827e73','a39e8e','695e5b']),'rock',rand(1.1,3.),7,rand(0,pi))
        for j in range(12):cyl(side*rand(8,45),-14,rand(37,41),rand(2.1,4.),rand(6.,8.4),'807e75','rock',rand(.7,2.4),7,rand(0,pi))
    block((0,.56,-42.7),(88,1.12,.6),'c3b597','stone',True)
    with at(0,0,0,0,'bridge'):
        block((0,-.51,89.52),(8.8,1.02,101.3),'cab38b','paving',True)
        for s in [-1,1]:
            block((s*4.07,.55,88.25),(.55,1.1,98),'cab69e','stone',True)
            block((s*4.07,1.12,88.25),(.84,.17,98),'d1be9e','trim')
            block((s*4.3,-1.1,89),(.55,.26,101),'d1be9e','trim')
            block((s*3.08,.003,89),(.18,.024,100),'69594a','trim')
        for k in range(12):
            z=39.2+9*k
            block((0,-7,z),(9.36,12.5,1.6),'998b79','stone')
            for s in [-1,1]:
                cyl(s*4,-13.5,z,1.66,12.5,'c6baa2','stone',1.02,8)
                block((s*4.06,.86,z),(.95,1.77,.94),'b5a287','stone',True)
                block((s*4.06,1.78,z),(1.05,.16,1.02),'d6c2a2','trim')
                lantern(s*4.06,1.87,z,1.34)
                if k<11:
                    with at(s*4,-5.63,z+4.5,pi/2):
                        arch(0,0,0,3.97,4.74,.84,'b1a595',1.32)
    # Asymmetric skyline
    for s in [-1,1]:
        tower(s*38,32,4.05,19 if s<0 else 24,12 if s<0 else 15)
        tower(s*8.7,29,3.94,14.5,11)
        tower(s*13,2,3.54,28 if s<0 else 22,15 if s<0 else 12)
        tower(s*34,-34,5.6,37 if s<0 else 29,20)
        tower(s*15,-31,4,33 if s<0 else 41,15)
        tower(s*27,10,3.6,19 if s>0 else 15,9)
        for j in range(4):
            x=s*(15+j*6.3)
            pier(x,30,5,.58)
            if j<3:arch(x+s*3.15,5,30,3.15,3.24,.5,'e2cba0',.85)
        block((s*23,8.65,30),(25,1,1.6),'dcd1b9','stone')
        block((s*23,9.34,30),(25,.51,1.96),'557084','slate')
        for j in range(4):solid((s*(15+j*6.3),2.5,30),(1.1,5,1.1))
        for k in range(4):
            x=s*(14.+k*6.7)
            spirepost(x,8,3.9)
            solid((x,2,8),(.82,4,.82))
    arch(0,5,29,5.21,5.9,.74,'e9d7b4',2.5)
    arch(0,5,30.4,5.1,5.56,.19,'d7b472',.28)
    block((0,11.8,29),(11,1.83,3.04),'c2afa1','stone')
    block((0,12.82,29),(11,.26,3.32),'e3d4bc','trim')
    block((0,11.77,30.61),(9.8,1.38,.25),'252f37','iron')
    for k in range(9):block((k*1.16-4.64,13.45,29),(.54,1,2.97),'d5c4ad','stone')
    # Meridian inlay and the two reflecting basins.
    for s in [-1,1]:
        block((s*3.22,.018,18),(.23,.024,36),'775934','gold')
        for j in [5,13,21,27]:lantern(s*5.3,.01,j,1.18)
        for j in range(2):
            x=s*(19+j*11)
            block((x,.31,18),(8,.61,11),'e1d0ac','trim',True)
            block((x,.63,18),(7.2,.05,10.2),'245050','glass')
            for k in range(9):
                cyl(x+rand(-3,3),.67,18+rand(-4,4),rand(.13,.53),.03,'4f7058','paint',None,7)
            cyl(x,.68,18,1.4,.39,'d9c4a0','trim',1.11)
            prop('bastion/gothic_statue',x,1.1,18,3.7,-s*1.19)
    for r in [1.6,2.,3.,3.7]:ring(0,.036,18,r,.058,'b49053','gold',48,True)
    for k in range(12):
        with at(0,0,18,k*tau/12):beam((0,.035,2.25),(.0,.035,3.67),.052,'93652c','gold')
    cyl(0,.01,18,1.1,.24,'98816a','trim',.93)
    cyl(0,.25,18,.81,.75,'847155','iron',.4)
    cyl(0,1,18,.43,.17,'d5b470','gold',.91)
    solid((0,.55,18),(1.79,1.1,1.79))
def candle(x,y,z,h=.28):
    cyl(x,y,z,.053,h,'ffe7ba','paint',None,7)
    cyl(x,y+h,z,.048,.147,'ffb637','lit',.003,6)
def desk(x,z,w,d):
    block((x,.89,z),(w,.146,d),'d2a87e','wood')
    block((x,.775,z),(w-.11,.095,d-.1),'bd8b44','gold')
    solid((x,.49,z),(w,.98,d))
    for s in [-1,1]:
        for j in [-1,1]:cyl(x+s*(w/2-.19),.01,z+j*(d/2-.19),.09,.75,'cfad84','wood',.15,8)
def rug(x,z,w,d,base):
    block((x,.019,z),(w,.03,d),base,'paint')
    for s in [-1,1]:
        for t in [.084,.24]:
            block((x+s*(w/2-t),.04,z),(.052,.012,d-.145),'daa75c','gold')
            block((x,.04,z+s*(d/2-t)),(w-.145,.012,.058),'daa75c','gold')
    for k in range(int(d/2)):
        with at(x,.043,z-d/2+1+2*k,pi/4):
            for j in [-1,1]:
                block((j*.39,0,0),(.065,.022,.82),'a78251','gold')
                block((0,0,j*.39),(.82,.022,.065),'a78251','gold')
def banner(x,y,z,h,w,c):
    block((x,y,z),(w,h,.074),c,'paint')
    beam((x-w*.63,y+h/2,z),(x+w*.63,y+h/2,z),.123,'ce8a33','gold')
    for s in [-1,1]:
        beam((x+s*w*.44,y-h/2,z+.04),(x+s*w*.44,y+h/2,z+.04),.042,'ffcd75','gold')
        beam((x+s*w*.45,y-h/2,z+.04),(x,y-h/2+.29,z+.04),.075,'ffcd75','gold')
    ring(x,y,z+.041,w*.31,.059,'dda858','gold',16)
    for j in range(8):
        a=tau*j/8;r=w*(.45 if j%2==0 else .19)
        beam((x,y,z+.082),(x+sin(a)*r,y+r*cos(a),z+.082),.078,'ffcd75','gold')
def inside_arch(z):
    for s in [-1,1]:
        pier(s*8.73,z,8.1,.48)
        solid((s*8.73,4.,z),(.93,8.,.93))
        beam((s*8.76,7.85,z),(s*4.6,13.,z),.27,'9a795a','wood')
        beam((s*10.84,13.89,z),(0,19.94,z),.49,'ad8662','wood')
        beam((s*8.76,9,z),(s*8.76,14.5,z),.32,'977550','wood')
    arch(0,8.13,z,8.73,8.6,.44,'d4be91',.65)
    arch(0,8.13,z,8.26,7.76,.18,'998265',.28)
    beam((-10.78,13.83,z),(10.78,13.83,z),.29,'a7885f','wood')
def hall():
    with at(0,0,0,0,'aula'):
        gable(0,14,-14,23.7,7.35,37.8)
        # A timber ceiling, cut-through doors, and stone window bays.
        block((0,20.9,-14),(22,.5,36),'433a31','wood')
        solid((0,19.9,-14),(22,.5,36))
        block((0,7,-32),(22,14,.8),'cfbc9e','stone',True)
        for s in [-1,1]:
            block((s*7.12,7,4),(8.16,14,.85),'c4b49c','stone',True)
            block((s*11,7,-2),(1,14,12),'d1bda9','stone',True)
            block((s*11,7,-23),(1,14,18),'d1bda9','stone',True)
            block((s*11,9.5,-11),(1,9,6),'d1bda9','stone',True)
            for side in [-1,1]:
                with at(s*11,0,-11,s*side*pi/2):
                    arch(0,3.4,.57,3,2.21,.36,'f6debe',.52)
                    for t in [-1,1]:pier(t*3,.61,3.4,.23)
            for x in [4.1,8.98]:
                block((s*x,7,4.78),(.78,14,1.06),'d0c3ab','trim',True)
                spirepost(s*x,4.93,14)
            for off in [.47,-.51]:
                window(s*6.39,2.2,4+off,2.64,8.5,'ffb550',2)
            banner(s*6.54,11.9,5.,3.48,2.1,'8e3236' if s<0 else '15486a')
            for j in [-3,-18,-24,-29]:
                with at(s*10.45,0,j,-s*pi/2):
                    window(0,3.5,.1,2.78,8.31,'ffb856' if j%2 else '5197bb',2)
                    block((0,1.13,.13),(4.48,2.24,.15),'be9574','wood')
                    block((0,2.31,.16),(4.53,.14,.29),'cea979','trim')
            for j in [1,-5,-16.7,-22,-28]:
                with at(s*8.63,0,j,-s*pi/2):
                    banner(0,8.24,.57,4.68,1.74,'26496b' if j< -8 else '863843')
            window(s*7.2,1.43,-31.51,2.64,10.6,'ffb350',2)
            prop('bastion/gothic_statue',s*5.32,.12,-29.1,3.98,-s*.27)
            cyl(s*5.32,0,-29.1,1,.29,'b89e78','trim')
            solid((s*5.32,1.6,-29.1),(1.1,3.2,1.1))
        block((0,10.2,4),(6.11,7.6,.85),'ddccae','stone',True)
        arch(0,4.2,4.58,3.25,3.31,.58,'decbaa',.62)
        arch(0,4.2,4.93,3.61,3.67,.23,'bd9957',.36)
        for s in [-1,1]:
            for dx in [3.09,3.62]:pier(s*dx,4.87,4.26,.23)
        rose(0,11.21,4.58,2.81)
        rose(0,8,-31.45,4.83)
        for j in [1,-5,-16.7,-22,-28]:inside_arch(j)
        for s in [-1,1]:
            for j in [-3.24,-19.34]:
                desk(s*5.18,j,2.21,8.01)
                for dx in [-1,1]:
                    block((s*5.18+dx*1.63,.49,j),(.5,.14,7.8),'c89358','wood')
                    solid((s*5.18+dx*1.63,.26,j),(.51,.52,7.81))
                    for dz in [-3.45,0,3.45]:block((s*5.18+dx*1.63,.22,j+dz),(.46,.4,.38),'936548','wood')
                for k in range(-3,4):
                    x=s*5.18
                    if not k%2:
                        cyl(x,.96,j+k,.18,.063,'ebc072','gold')
                        candle(x,1.02,j+k,.38)
                    for dx in [-1,1]:
                        cyl(x+dx*.69,.966,j+k,.215,.052,'eee6c9','paint',None,12)
                        cyl(x+dx*.69,1.02,j+k,.159,.016,'973e25' if k%2 else 'c9964a','paint',None,9)
                        cyl(x+dx*.52,.98,j+k+.29,.049,.194,'d6a654','gold',.089,8)
                prop('settlement/wine_bottles_01',s*5.18,.97,j+.88,.36)
        rug(0,-12,4.21,30.8,'7b2133')
        desk(0,-26.4,3.5,1.37)
        for k in range(3):
            x=(k-1)*1.02
            cyl(x,.965,-26.45,.412,.18,'bda25f','gold',.32)
            cyl(x,1.15,-26.45,.257,.45,'b8dbda','glass',.18)
            cyl(x,1.57,-26.45,.23,.16,'ffcc63','gold',.066)
            for j in [-1,1]:candle(x+j*.37,.964,-26.7,rand(.16,.38))
        for s in [-1,1]:
            for z in [-4,-18,-24]:
                x=s*4.75
                beam((x,7.7,z),(x,17.1,z),.058,'4c3a2a','iron')
                ring(x,7.7,z,1.42,.113,'c79a44','gold',16,True)
                for i in range(8):
                    a=i*pi/4;xx=x+1.42*cos(a);zz=z+1.42*sin(a)
                    candle(xx,7.71,zz,.38)
                    if i%2==0:beam((xx,7.72,zz),(x,9.65,z),.061,'99754d','iron')
def books(x,y,z,w):
    block((x,y+2.31,z),(w,4.62,.19),'835941','wood')
    for s in [-1,1]:block((x+s*w/2,y+2.31,z+.17),(.154,4.62,.56),'bd8952','wood')
    for j in range(8):
        block((x,y+j*.65+.044,z+.17),(w,.087,.68),'bd9153','wood')
        if j==7:break
        start=x-w/2+.15
        while start<x+w/2-.21:
            d=rand(.097,.219);h=rand(.31,.54);p=start+d*.5
            block((p,y+.09+j*.65+h*.5,z+.27),(d-.01,h,.35),pick(['642d2e','986a35','406450','30536a','382c32','755233','b98655']),'paint')
            if rand(0,1)<.46:block((p,y+.09+j*.65+h*.75,z+.451),(d-.017,.026,.01),'c19651','gold')
            start+=d+.01
def wing(s):
    with at(s*23.6,0,-12,0,'stacks' if s<0 else 'garden'):
        gable(0,10,0,26.2,5.5,33.64)
        block((0,5,-15.96),(24.6,10,.72),'baafa0','stone',True)
        block((s*12.1,5,0),(.82,10,32),'dad2be','stone',True)
        block((0,10.21,0),(24,.37,32),'a47c54','wood',True)
        for k in [-1,1]:
            block((k*7.5,5,15.91),(10,10,.84),'d2c3a6','stone',True)
            for u in [4.35,8.27]:
                window(k*u,1.79,16.41,2.4,6.5,'ffc05a',2)
                window(k*u,1.79,15.41,2.4,6.5,'e99a52',2)
            pier(k*2.53,16.73,4.2,.36)
            pier(k*2.53,15.36,4.2,.36)
            banner(k*2.22,8.11,16.65,3.14,1.3,'23615b' if s>0 else '802c39')
        block((0,7.48,15.91),(5.,5.04,.84),'d2c3a6','stone',True)
        arch(0,4.2,16.71,2.53,2.23,.48,'ead6b1',.84)
        for j in [-11,-5,1,7,13]:
            with at(s*11.62,0,j,-s*pi/2):
                window(0,5.3,.03,2.22,4,'fbae46',2)
                if s<0:
                    books(0,0,.13,4.18)
                    solid((0,2.33,.34),(4.4,4.66,.69))
                else:
                    window(0,.52,.03,2.22,4,'d16c35',2)
                    prop('settlement/potted_plant_01',0,0,.93,2.5)
        for j in [-9,-3,3,9]:
            for side in [-1,1]:
                pier(side*7,j,6.23,.4)
                solid((side*7,3,j),(.98,6,.98))
            arch(0,6.18,j,7,3.58,.37,'e7c997',.49)
            block((0,9.82,j),(23.8,.59,.43),'865333','wood')
        for k in range(-2,3):
            if k:
                window(k*4.36,5.12,-15.49,2.6,4.14,'f79b48',2)
                if s<0:books(k*4.36,0,-15.44,4.)
        rose(0,6,-15.39,2.44)
        rug(0,4,3.2,21,'294b53' if s>0 else '702d37')
        desk(0,-4.6,5.85,1.69)
        for k in range(6):candle(rand(-2.6,2.6),.966,-5.19,rand(.2,.53))
        if s<0:
            for i in [-1,1]:
                for k in range(5):
                    block((i*rand(1.48,1.8),1.05+.169*k,-4.51),(.84,.16,.59),pick(['803822','8a502a','753e29','422d28']),'paint')
                with at(i*.33,.988,-4.58,0):
                    block((0,0,0),(.652,.099,.88),'e6ce95','paint')
                    for j in range(10):block((0,.052,j*.071-.34),(.42 if j%3 else .29,.012,.018),'835432','paint')
            for j in [-9.8,8.]:
                for dx in [-1,1]:
                    with at(dx*4.6,0,j):
                        books(0,0,0,3.37)
                        solid((0,2.32,.14),(3.5,4.64,.67))
        else:
            for x in [-1.67,1.67]:prop('settlement/wine_bottles_01',x,.98,-4.3,.45)
            cyl(0,.97,-4.63,.33,.36,'554c43','iron',.72)
            cyl(0,1.33,-4.63,.72,.27,'625443','iron',.55)
            cyl(0,1.59,-4.63,.57,.07,'d69e54','gold')
            cyl(0,1.66,-4.63,.49,.02,'5affe6','lit',None,24)
            for r,h in [(.615,1.45),(.68,1.33),(.57,1.57)]:
                ring(0,h,-4.63,r,.041,'c2935b','gold',24,True)
            for dx in [-1,1]:
                ring(dx*.71,1.4,-4.63,.153,.043,'ba864f','gold',18)
            for j in range(16):
                a=j*tau/16
                beam((.33*sin(a),1.05,-4.63+.33*cos(a)),(.72*sin(a),1.33,-4.63+.72*cos(a)),.021,'a37c48','gold')
            for dx in [-1,1]:
                for j in [8,-10.]:
                    desk(dx*4.57,j,3.42,1.63)
                    for i in range(3):
                        prop('settlement/potted_plant_01',dx*4.57+i-1,.985,j,rand(.68,1.38),rand(0,pi))
        for dx in [-1,1]:
            prop('settlement/ArmChair_01',dx*4.4,0,-1.76,1.42,dx*(-1.))
            solid((dx*4.4,.57,-1.76),(1.04,1.14,1.19))
        for j in [1,10]:prop('settlement/lantern_chandelier_01',0,5.3,j,3.8)
def gardens():
    # Courtyard orchards and a flight of steps at the waterline.
    for s in (-1,1):
        for j,z in enumerate([11.4,21.7,34.9]):
            x=s*[8.7,10.3,17.7][j]
            with at(x,0,z):
                cyl(0,.0,0,2.19,.45,'b18f69','stone',2.05,12)
                cyl(0,.45,0,2.16,.21,'d8c8aa','trim',None,12)
                cyl(0,.66,0,1.96,.04,'513721','paint')
                solid((0,.32,0),(3.9,.64,3.9))
                solid((0,2.15,0),(.62,4.3,.62))
                prop('models/tree_small_02',0,.65,0,9.62-j*1.32,rand(0,tau))
                for k in range(9):
                    a=k*tau/9
                    prop(['north/flower_gazania','north/fern_02','north/flower_heliophila'][k%3],1.29*sin(a),.62,1.29*cos(a),rand(.51,.99),rand(0,tau))
        for x in [17.6,29.3]:
            with at(s*x,0,26.83):
                block((0,.53,0),(4.45,.21,1.21),'dac8a5','trim')
                block((0,.91,.49),(4.45,.93,.27),'b6a684','trim')
                solid((0,.55,0),(4.45,1.1,1.21))
                for d in [-1,1]:
                    block((d*1.78,.22,0),(.63,.46,1.13),'dcd1be','stone')
                    block((d*2.17,.71,0),(.22,.69,1.26),'d6c4ab','trim')
        for j in range(5):
            z=12.45+j*5.84
            prop('models/tree_small_02',s*40,.1,z,rand(7.1,12.),rand(0,tau))
            solid((s*40,1.5,z),(.62,3.,.62))
            prop('models/shrub_02',s*40,.0,z-2.,1.57,rand(0,tau))
        for x in [4.4,18.,29.2]:
            prop('settlement/potted_plant_01',s*x,.05,5.5,2.12,rand(0,tau))
            solid((s*x,.5,5.5),(.8,1.,.8))
        for j in range(7):
            prop('canyon/rock_moss_set_02',s*rand(45.,49.),-10.8,-35.+j*10.,rand(5.,10.),rand(0,tau))
        for j in range(5):
            prop('canyon/rock_moss_set_02',s*(9.+j*7.32),-11.7,41.8,rand(6.1,9.1),rand(0,tau))
        for j in range(4):
            prop('canyon/rock_09',s*rand(42.,45.),-10.8,rand(36.,41.),rand(6.6,10.3),rand(0,tau))
        for j in range(5):
            z=45+j*18
            with at(s*4.05,0,z):
                block((0,1.21,0),(.89,.25,2.56),'ab9971','trim')
                for k in range(3):
                    prop(['north/flower_gazania','north/flower_heliophila'][k%2],0,1.31,-.8+k*.82,.243,rand(0,tau))

def sky():
    with at(0,0,-38,0,'tower'):
        tower(0,0,6.45,42,0,False,True)
        cyl(0,42,0,7.4,1.,'c8b799','paving',None,24)
        solid((0,42.5,0),(11.5,1.,11.5))
        cyl(0,43,0,1.35,1.14,'534336','iron',.87)
        cyl(0,44.14,0,1.21,.21,'d9a85e','gold')
        solid((0,43.68,0),(2.06,1.34,2.06))
        for j in range(12):
            with at(0,0,0,tau*j/12):
                block((0,43.1,6.72),(3.75,.19,.5),'d3baa0','stone')
                block((0,43.86,6.72),(3.75,.083,.127),'dfb975','gold')
                block((0,43.31,6.72),(3.75,.049,.09),'ca965f','gold')
                for i in range(-4,5):
                    cyl(i*.44,43.14,6.72,.055,.74,'b0834a','iron',.036)
                    if i%2==0:cyl(i*.44,43.89,6.72,.068,.15,'cea55c','gold',.01)
                block((0,43.5,6.72),(.39,.96,.41),'e4cbaf','trim')
                solid((0,43.55,6.61),(3.82,1.22,.75))
                solid((0,42.47,4.29),(4.06,1.06,5.018))
                if j%2==1:
                    lantern(0,43.97,6.76,.9)
                    pier(0,6.5,50,.32)
                    finial(0,50.,6.5,3.13)
                    beam((0,44.,6.5),(0,49.62,6.5),.51,'d1ac79')
                beam((0,43.046,1.2),(0,43.046,5.6),.052,'cb9a4b','gold')
        for r in [2.7,4.96,5.7]:ring(0,43.05,0,r,.084,'be984b','gold',48,True)
        for j in range(6):
            with at(0,0,0,tau*j/6):
                arch(0,49.72,5.63,3.25,3.87,.41,'d5c08e',.46)
        ring(0,53.55,0,5.65,.48,'b88449','gold',36,True)
        ring(0,54.36,0,5.43,.13,'50cadc','lit',36,True)
        for k in range(6):
            a=k*tau/6
            beam((5.64*cos(a),53.53,5.64*sin(a)),(0,61.,0),.28,'eeae54','gold')
        finial(0,60.82,0,4.2)
def elixir(x,y,z,h,col):
    with at(x,y,z):
        r=h*.235
        cyl(0,0,0,r*.75,h*.135,'a98757','gold',r)
        cyl(0,h*.135,0,r,h*.39,col,'glass')
        cyl(0,h*.525,0,r,h*.16,col,'glass',r*.44)
        cyl(0,h*.68,0,r*.44,h*.20,col,'glass')
        cyl(0,h*.87,0,r*.53,h*.054,'f6d597','gold')
        cyl(0,h*.924,0,r*.40,h*.087,'b5824e','wood')
        cyl(0,h*.28,0,r*1.01,h*.14,'ead498','paint')
        block((0,h*.35,r),(.039,.039,.01),col,'lit')

def herb_rack():
    for x in [-2.1,2.1]:
        block((x,1.71,.13),(.16,3.42,.62),'986a3d','wood')
        finial(x,3.42,.18,.68)
    block((0,1.7,-.125),(4.23,3.35,.14),'b79468','wood')
    block((0,.45,.15),(4.24,.9,.62),'a48257','wood')
    solid((0,1.7,.15),(4.45,3.4,.76))
    for j in range(7):
        for k in range(3):
            x=j*.573-1.72
            block((x,.16+.275*k,.48),(.53,.238,.046),'c29a6a','wood')
            block((x,.16+.275*k,.512),(.15,.074,.023),'d5bd78','gold')
    for shelf in range(4):
        y=.98+shelf*.78
        block((0,y,.18),(4.39,.098,.76),'c39561','wood')
        if shelf==3:break
        for j in range(10):
            if rand(0,1)<.13:continue
            elixir(j*.41-1.84,y+.051,rand(.14,.31),rand(.28,.68),pick(['7a334e','5a9494','7ccda3','d39e45','b893df','c34a3e']))

def interiors():
    with at(0,0,0,0,'aula'):
        for s in [-1,1]:
            for x in [-5.18,5.18]:
                z=-3.24 if s<0 else -19.34
                for off in [-3,1,3]:
                    prop('settlement/wooden_bowl_01',x,.98,z+off,.147,rand(0,pi))
                    for k in range(4):
                        prop('settlement/food_apple_01',x+.083*sin(k*2.1),1.05+(k==3)*.094,z+off+.083*cos(k*2.1),.142,rand(0,pi))
                for j in range(-3,4):
                    for side in [-1,1]:
                        block((x+side*.68,.991,z+j-.31),(.33,.015,.067),'d3b574','gold')
                        block((x+side*.91,.99,z+j+.27),(.26,.034,.14),'f6ddac','paint')
            for z in [-2.76,-18.3,-25.]:
                with at(s*9.78,0,z,-s*pi/2):
                    prop('settlement/vintage_cabinet_01',0,0,0,1.13)
                    solid((0,.7,0),(1.89,1.4,.8))
                    prop('bastion/vintage_oil_lamp',-.53,1.1,0,.47)
                    prop('settlement/wooden_bowl_01',.38,1.12,0,.24)
                    prop('bastion/kite_shield',0,1.85,-.28,1.34)
            for z in [1.34,-6.51,-15.5,-26.1]:
                prop('settlement/potted_plant_01',s*8.1,.0,z,rand(1.61,2.39))
        # Deep overhead ribs and brass pendants in the crossing.
        for z in [-1,-10.8,-18.8]:
            for j in range(7):
                x=(j-3)*1.61
                y=9.7+abs(j-3)*.74
                beam((x,y,z),(x,15.7,z),.027,'937451','gold')
                lantern(x,y-.27,z,1.24)

    with at(-23.6,0,-12,0,'stacks'):
        for s in [-1,1]:
            for z in [3.8,10.8]:
                x=4.71*s
                desk(x,z,3.02,1.32)
                candle(x-.98,.97,z,.43)
                prop('settlement/binder_notebook',x-.11,.973,z,.126,.17)
                prop('settlement/seadogs_compass',x+.88,.966,z,.124)
                for j in [-1,1]:
                    prop('settlement/dining_chair_02',x+.66*j,0,z+.98,1.05,pi+.14*j)
                    solid((x+.66*j,.5,z+.98),(.53,1.,.58))
                for j in range(5):
                    block((x+1,.998+j*.088,z-.34),(.62,.085,.44),pick(['643038','295453','92603f']),'paint')
            with at(8.69*s,0,5):
                prop('settlement/vintage_cabinet_01',0,0,0,1.12,-s*pi/2)
                prop('bastion/treasure_chest',0,1.12,0,.56,-s*pi/2)
                solid((0,.8,0),(1.,1.6,2.))
        prop('bastion/stone_fire_pit',0,0,-11.68,.58)
        solid((0,.31,-11.68),(1.8,.65,1.8))
        for i in [-1,1]:
            prop('settlement/Rockingchair_01',i*2.,0,-11.68,1.44,-i*1.2)
            prop('settlement/potted_plant_01',i*1.52,0,-14.24,2.75)
            solid((2.*i,.57,-11.68),(1.18,1.17,1.2))
        for z in [-10.9,3.7,10.9]:
            for i in [-1,1]:
                with at(6.83*i,0,z,-i*pi/2):
                    banner(0,6.31,.19,2.24,1.28,'6c3137')
    with at(23.6,0,-12,0,'garden'):
        # South windows are seed beds. North wall houses the apothecary.
        for i in [-1,1]:
            for j in [4.66,9.09]:
                with at(i*j,0,-14.88):herb_rack()
            with at(i*9.52,0,5.77,-i*pi/2):herb_rack()
            for z in [-9.93,8.05]:
                for k in range(4):
                    elixir(i*4.57-.71+k*.47,.98,z+.61,rand(.33,.56),pick(['3aeab2','4694ea','a575cd']))
                prop('settlement/wooden_bucket_02',i*6.,0,z+1.13,.54)
                prop('settlement/wooden_stool_01',i*4.3,.0,z+1.28,.58,.11)
                solid((i*4.3,.28,z+1.28),(.5,.57,.5))
            for z in [3.01,11.4]:
                with at(i*4.8,0,z):
                    desk(0,0,3.64,1.62)
                    prop('settlement/wooden_cutting_board',0,.967,0,.08,.19)
                    prop('settlement/food_ginger_01',0,1.04,0,.198,.31)
                    prop('settlement/wicker_basket_01',i*1.21,.977,0,.43)
                    prop('north/fern_02',i*1.2,1.25,0,.48)
                    for j in range(3):elixir(-i*.95,.972,-.49+j*.47,.57-j*.076,['528f78','964663','6451a3'][j])
                    candle(.46,.968,-.37,.39)
            for z in [-9,2,8]:
                with at(6.83*i,0,z,-i*pi/2):
                    banner(0,6.12,.22,2.39,1.28,'1a5747')
            for z in [-10,-4,4,10]:
                x=i*8.64
                beam((x,9.97,z),(x,3.91,z),.036,'977151','iron')
                prop('settlement/planter_pot_clay',x,3.58,z,.6)
                prop('north/fern_02',x,4.,z,1.02)
                for j in range(6):
                    a=tau*j/6
                    h=rand(.23,1.26)
                    tip=(x+.37*sin(a),3.98-h,z+.37*cos(a))
                    beam((x+.3*sin(a),4.,z+.3*cos(a)),tip,.033,'556433','paint')
                    cyl(tip[0],tip[1],tip[2],.075,.17,'97eca0','lit',.013,7)
        # Portal to the cistern. Its double door is closed until the seal is touched.
        with at(0,0,-14.8):
            for s in [-1,1]:
                block((s*.88,1.77,-.16),(1.72,3.54,.26),'532f25','wood',True)
                pier(s*1.92,0,3.42,.27)
                for j in [.39,1.29,2.36,3.28]:
                    block((s*.87,j,.0),(1.81,.12,.19),'b57f37','gold')
                    for k in range(6):cyl(s*(.17+k*.278),j,.106,.028,.046,'ffd677','gold')
            arch(0,3.42,0,1.91,2.08,.32,'c7b88f',.48)
            ring(0,1.9,.21,.85,.073,'d7a454','gold')
            ring(0,1.9,.22,.72,.036,'37bcb9','lit')
            for k in range(6):
                a=k*pi/3
                beam((.68*sin(a),1.9+.68*cos(a),.24),(.68*sin(a+2*pi/3),1.9+.68*cos(a+2*pi/3),.24),.037,'87e8cb','lit')

def vault():
    # A dry cistern sunk into the eastern foundation, above lake level.
    with at(15,-9.65,-6,0,'cistern'):
        block((0,-.32,0),(29,.64,35),'b7b59b','paving',True)
        block((0,8.75,0),(29,.46,35),'67726c','rock',True)
        for s in [-1,1]:
            block((s*14.32,4.24,0),(.64,8.6,35),'998879','rock',True)
            block((0,4.24,s*17.22),(29,8.6,.58),'b9ad96','stone',True)
            for z in [-14,-7,0,7,14]:
                with at(s*12,0,z,-s*pi/2):
                    pier(0,0,5.3,.79)
                    block((0,.48,0),(1.91,.96,1.91),'887264','stone')
                    prop('bastion/gothic_statue',0,.99,.39,2.87)
                    for x in [-1.14,1.14]:candle(x,.03,.88,.57)
                solid((s*12.13,2.61,z),(1.88,5.33,1.94))
            for z in [-10.5,-3.5,3.5,10.5]:
                arch(s*12,5.22,z,2.73,2.96,.43,'aa9789',.42)
                with at(s*13.86,0,z,-s*pi/2):
                    arch(0,3.64,0,2.37,2.72,.54,'ab9388',.41)
                    for j in range(-5,6):cyl(j*.35,.0,0,.047,4.1-.06*j*j,'875f3e','iron')
                    prop('bastion/stone_fire_pit',0,0,1.12,.73)
                    block((0,.702,1.),(1.11,.09,.8),'ff8c41','lit')
            for j in range(8):
                z=rand(-15,15)
                prop('canyon/rock_moss_set_02',s*rand(12.67,13.97),-.15,z,rand(.24,.96),rand(0,tau))
            for x in [-10,-5,5,10]:
                with at(x,0,s*16.41,pi if s>0 else 0):
                    banner(0,7.94,0,4.03,2.4,'782327' if s<0 else '204550')
                    prop('bastion/kite_shield',0,2.27,.08,1.45)
                    for j in range(6):candle(rand(-1.31,1.31),0,rand(.11,.89),rand(.25,.66))
            with at(0,0,s*16.44,pi if s>0 else 0):
                arch(0,4,0,3,3.3,.5,'c9ae84',.49)
                rose(0,4.15,0,2.53)
                for j in [-1,1]:pier(3*j,0,4.1,.45)
        for z in [-14,-7,0,7,14]:
            arch(0,5.12,z,11.9,3.34,.58,'907c65',.6)
            for x in [-6,6]:
                beam((x,5.68,z),(x,8.5,z),.045,'976e3c','iron')
                lantern(x,5.11,z,1.72)
        # Inlaid ward — keep the fighting floor clear of hard obstacles.
        for r in [2.74,3.,6.96,7.08,8.23,8.55]:
            ring(0,.023,0,r,.043,'d59364' if r!=7.08 else '58beac','gold' if r!=7.08 else 'lit',72,True)
        for j in range(24):
            with at(0,.043,0,tau*j/24):
                for i in [-1,1]:
                    beam((0,0,7.19),(.34*i,0,7.76),.033,'d6a05d','gold')
                    beam((.34*i,0,7.76),(0,0,8.19),.033,'d6a05d','gold')
            if j%3==0:
                a=tau*j/24
                beam((6.98*cos(a),.03,6.98*sin(a)),(6.98*cos(a+pi*.75),.03,6.98*sin(a+pi*.75)),.035,'957242','gold')

def write():
    head={'meshes':[],'collision':solids,'props':props}
    data=bytearray()
    tris=0
    for (zone,m),arrays in mats.items():
        spans=[]
        for a in arrays:
            spans.append([len(data),len(data)+4*len(a)])
            data+=a.tobytes()
        head['meshes'].append([zone,m,spans])
        tris+=len(arrays[-1])//3
    header=json.dumps(head,separators=(',',':')).encode()
    blob=struct.pack('<II',len(header),len(data))+header+zlib.compress(data,7)
    p=Path(__file__).resolve().parents[1]/'assets'/'academy'
    p.mkdir(parents=True,exist_ok=True)
    (p/'meridian.land').write_bytes(blob)
    print(len(mats),'batches',tris,'tris',len(solids),'boxes',len(props),'fixtures',len(blob),'bytes')
if __name__=='__main__':
    campus()
    hall()
    for s in [-1,1]:wing(s)
    sky()
    gardens()
    interiors()
    vault()
    write()
