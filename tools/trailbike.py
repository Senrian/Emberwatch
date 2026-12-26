"""Generate the game's original Rainbird 810 adventure motorcycle (metres, Y-up).
Run with numpy and trimesh. Separate pivots are kept for steering and tires.
"""
from collections import defaultdict
from pathlib import Path
from math import sin, cos, pi, tau
import numpy as np
import trimesh as tm
from trimesh.transformations import rotation_matrix

dest=Path(__file__).resolve().parents[1]/'assets'/'touring'
dest.mkdir(exist_ok=True)
scene=tm.Scene()
groups=defaultdict(list)
part='frame'
anchors={'frame':[0.,0.,0.],'bars':[0.,.965,-.513],'fore':[0.,.36,-.797],
         'aft':[0.,.352,.751],'hands':[0.,.965,-.513]}
palette={
 'rim':('a8a39b',.83,.361),'rubber':('282828',.03,.85),'steel':('47484a',.82,.42),
 'case':('353b40',.65,.4),'copper':('aa6735',.66,.42),'enamel':('b84b21',.32,.29),
 'saddle':('442d25',.05,.73),'pitch':('14191c',.23,.58),'brass':('dfaa61',.76,.38),
 'paper':('e1d7bb',.13,.48),'canvas':('68654a',0.,.85),'strap':('584434',.09,.76),
 'red':('d93c23',.25,.3),'bulb':('ffde9c',.12,.23),'glass':('16282a',.45,.21),
 'sleeve':('45463f',.04,.91),'leather':('5c422f',.06,.63),'silver':('e8e9e7',.918,.18)}
def add(obj,color):
    groups[part,color].append(obj)
def align(obj,orig,direction):
    obj.apply_transform(tm.geometry.align_vectors([0,0,1],tm.unitize(direction)))
    obj.apply_translation(orig)
    return obj
def rod(a,b,width,c='steel',n=10):
    d=np.subtract(b,a)
    add(align(tm.creation.cylinder(width,np.linalg.norm(d),sections=n),np.add(a,b)*.5,d),c)
def tube(points,r,c='steel',n=10):
    for a,b in zip(points[:-1],points[1:]):rod(a,b,r,c,n)
    for p in points[1:-1]:orb(p,[r]*3,c,1)
def orb(pos,r,c,q=2):
    obj=tm.creation.icosphere(subdivisions=q)
    obj.apply_scale(r)
    add(obj.apply_translation(pos),c)
def ring(pos,r,w,c='steel',axis=(1,0,0),n=48):
    add(align(tm.creation.torus(major_radius=r,minor_radius=w,major_sections=n,minor_sections=8),pos,axis),c)
def box(pos,d,c,a=0,axis=(1,0,0)):
    obj=tm.creation.box(d)
    if a:obj.apply_transform(rotation_matrix(a,axis))
    add(obj.apply_translation(pos),c)
def hull(points,c):
    add(tm.convex.convex_hull(np.array(points)),c)
def flare(pos,size,r,c):
    pts=[]
    for s in [-1,1]:
        for b in [-1,1]:
            for t in [-1,1]:
                corner=np.multiply(size,[s,b,t])*.5
                for axis in range(3):
                    v=corner.copy()
                    v[axis]-=np.sign(v[axis])*r
                    pts.append(v+pos)
    hull(pts,c)
def fender(center,r,width,start,end,c):
    steps=24
    for j in range(steps):
        a=start+(j+.5)*(end-start)/steps
        p=np.add(center,[0,cos(a)*r,sin(a)*r])
        box(p,(width,.024,1.08*r*(end-start)/steps),c,a)
for front in [True,False]:
    part='fore' if front else 'aft'
    z=-.797 if front else .751
    y=.36 if front else .352
    hub=(0,y,z)
    R=.285 if front else .267
    tread=.065 if front else .077
    ring(hub,R,tread,'rubber',n=72)
    ring(hub,R-tread*.93,.017,'rim',n=64)
    rod([-.086,y,z],[.086,y,z],.058,'case',24)
    for s in [-1,1]:
        ring([.028*s,y,z],R-tread,.01,'silver',n=64)
        ring([s*tread*.975,y,z],R-.012,.0043,'pitch')
        ring([s*tread*.975,y,z],R+.012,.0025,'steel')
        for j in range(18):
            a=tau*(j+.5*s)/18
            rod([.039*s,y+.046*cos(a),z+.046*sin(a)],[.014*s,y+cos(a+.19)*(R-tread),z+sin(a+.19)*(R-tread)],.0026,'rim',6)
        for j in range(34):
            a=tau*(j+.27*s)/34
            box((.032*s,y+(R+tread*.905)*cos(a),z+(R+tread*.905)*sin(a)),(.052,.028,.041),'rubber',a)
        for j in range(10):
            a=tau*j/10.
            rod([s*.081,y,z],[s*.081,y+.12*cos(a),z+.12*sin(a)],.006,'steel',6)
        ring([.081*s,y,z],.122,.012,'rim')
        ring([.079*s,y,z],.103,.008,'steel')
    for j in range(33):
        a=tau*j/33.
        box((0,y+(R+tread)*cos(a),z+(R+tread)*sin(a)),(.034,.016,.037),'rubber',a)
    part='bars' if front else 'frame'
    fender(hub,.402,.173 if front else .2,-.87 if front else -1.08,1.07,'enamel' if front else 'pitch')
    for s in [-1,1]:
        x=.116*s
        if front:
            rod([x,y,z],[x,1.02,-.493],.029,'silver',18)
            rod([x,y,z],[x,.684,-.648],.044,'case',18)
            rod([x,.832,-.580],[x,1.036,-.486],.041,'brass',16)
            for j in range(4):ring([x,.48+j*.042,z+.055+j*.02],.043,.005,'pitch',(0,.657,.303),16)
            box([x,.455,z+.102],[.068,.152,.078],'copper',-.39)
        else:
            rod([x,y,z],[x,.426,.008],.036,'case',12)
            rod([x,y,z],[x,.887,.412],.027,'silver')
            for j in range(14):
                ring([x,.485+j*.022,z-.082-j*.014],.043,.0067,'enamel',(0,.54,-.34),14)
        rod([s*.105,y,z],[s*.136,y,z],.035,'rim',6)
part='frame'
for s in [-1,1]:
    x=.115*s
    tube([(x,.942,-.495),(x,.702,-.115),(x,.79,.157),(x,.87,.676),(x,.878,.976)],.034,'pitch')
    tube([(x,.902,-.443),(x,.403,-.454),(x,.251,-.245),(x,.285,.075),(x,.711,.154)],.033,'steel')
    tube([(x,.366,.102),(x,.745,.584),(x,.821,.707)],.028,'rim')
    tube([(x,.508,-.374),(x,.36,-.481),(s*.167,.233,-.294),(s*.205,.24,.22),(s*.231,.51,.596)],.028,'copper')
    rod([s*.231,.485,.556],[s*.232,.64,.957],.056,'rim',18)
    rod([s*.23,.622,.93],[s*.23,.653,.989],.046,'pitch')
    rod([s*.12,.261,.136],[s*.29,.261,.136],.025,'rubber')
    for j in range(7):box((s*.211,.274,.113+j*.009),(.136,.02,.004),'steel')
    for j in range(3):
        x1=s*(.11+.027*j)
        rod([x1,.405,-.127],[x1+.025*s,.405,-.127],.128-j*.016,'case' if j!=1 else 'steel',32)
    for j in range(8):
        a=tau*j/8.
        rod([s*.15,.405+.1*cos(a),-.127+.1*sin(a)],[s*.172,.405+.1*cos(a),-.127+.1*sin(a)],.009,'rim',6)
for j in range(10):box([0,.52+.018*j,-.251-.006*j],[.276,.012,.224],'steel' if j%2 else 'rim',-.28)
flare([0,.419,-.121],[.253,.34,.522],.038,'pitch')
flare([0,.233,-.157],[.285,.112,.426],.045,'case')
# Sculpted tank profiles with cream enamel inlay and leather saddle.
def contour_lobe(profiles,c):
    a=[]
    for z,h,w,depth in profiles:
        for j in range(28):
            t=tau*j/28.
            a.append([w*np.sign(cos(t))*abs(cos(t))**.73,h+depth*np.sign(sin(t))*abs(sin(t))**.73,z])
    hull(a,c)
contour_lobe([(-.535,.88,.083,.105),(-.403,.88,.185,.16),(-.21,.852,.192,.169),(-.055,.831,.155,.133),(.094,.798,.093,.065)],'enamel')
for s in [-1,1]:
    tube([(.184*s,.878,-.393),(.193*s,.85,-.24),(.179*s,.825,-.143)],.013,'paper')
    tube([(.184*s,.904,-.393),(.194*s,.877,-.24),(.177*s,.852,-.143)],.004,'brass')
    ring([.192*s,.919,-.31],.042,.006,'paper',n=24)
rod([0,1.015,-.289],[0,1.054,-.289],.063,'silver',24)
rod([0,1.053,-.289],[0,1.057,-.289],.048,'pitch',24)
box([0,1.058,-.289],[.045,.012,.013],'silver')
contour_lobe([(-.087,.867,.118,.048),(.036,.876,.158,.071),(.452,.931,.177,.062),(.666,.952,.156,.061)],'saddle')
for j in range(12):
    z=.023+.048*j
    orb([0,.932+.0062*j,z],[.144,.019,.029],'saddle')
    for s in [-1,1]:
        box([s*.161,.902+.006*j,z],[.004,.005,.017],'paper')
# Twin panniers with latches, webbing, rubber corners and a tool roll.
for s in [-1,1]:
    x=.291*s
    flare([x,.726,.626],[.216,.439,.546],.032,'case')
    flare([x,.938,.626],[.231,.065,.566],.018,'rim')
    for a in [-1,1]:
        box([x,.74,.626+.165*a],[.233,.451,.037],'pitch')
        box([x+s*.122,.83,.626+.165*a],[.014,.069,.053],'brass')
        box([x,.718,.901],[.141,.046,.011],'red')
        for b in [-1,1]:flare([x,.75+.201*b,.626+.251*a],[.228,.064,.073],.014,'rubber')
    box([x+.11*s,.693,.632],[.006,.072,.157],'paper')
    for j in range(3):box([x+.115*s,.692,.579+j*.043],[.008,.065,.021],'enamel',.35)
    rod([x,.976,.412],[x,.976,.848],.009,'steel')
rod([-.263,1.033,.787],[.263,1.033,.787],.103,'canvas',24)
for s in [-1,1]:
    for offset in [-.016,0,.016]:ring([s*(.167+offset),1.033,.787],.102,.009,'strap')
    ring([s*.262,1.033,.787],.087,.011,'canvas')
    box([s*.166,1.114,.867],[.054,.038,.021],'brass')
flare([0,.821,.986],[.238,.082,.089],.021,'red')
# Fork yoke, cables and handlebar.
part='bars'
rod([-.157,.975,-.509],[.157,.975,-.509],.052,'case')
for s in [-1,1]:
    tube([(0,1.092,-.485),(.127*s,1.092,-.485),(.195*s,1.17,-.422),(.262*s,1.178,-.405),(.452*s,1.178,-.358)],.017,'rim',16)
    rod([s*.088,.95,-.494],[s*.088,1.11,-.476],.024,'steel')
    rod([s*.088,1.101,-.476],[s*.088,1.124,-.476],.012,'silver',6)
    rod([.29*s,1.178,-.401],[.45*s,1.178,-.359],.026,'pitch',16)
    for j in range(19):ring([s*(.298+j*.008),1.178,-.399+j*.002],.026,.0026,'rubber',(s,0,.25),14)
    flare([.27*s,1.183,-.4],[.067,.09,.092],.009,'case')
    box([.27*s,1.187,-.35],[.028,.022,.019],'red' if s>0 else 'brass')
    tube([(.259*s,1.178,-.444),(.326*s,1.168,-.482),(.43*s,1.152,-.445)],.009,'silver')
    orb([.43*s,1.152,-.445],[.016]*3,'silver',1)
    tube([(.273*s,1.19,-.44),(.392*s,1.34,-.481),(.449*s,1.387,-.456)],.009,'steel')
    orb([s*.447,1.391,-.451],[.088,.058,.022],'pitch')
    orb([s*.447,1.391,-.44],[.081,.051,.015],'rim')
    tube([(.283*s,1.173,-.445),(.226*s,1.129,-.56),(.194*s,1.01,-.579),(.079*s,.928,-.472),(.065*s,.822,-.418)],.006,'pitch')
    tube([(.273*s,1.157,-.445),(.241*s,1.111,-.56),(.144*s,.96,-.553),(.091*s,.821,-.487)],.005,'rubber')
    box([.146*s,.982,-.587],[.051,.124,.11],'steel')
    rod([.149*s,1.021,-.65],[.226*s,1.021,-.65],.021,'case')
    orb([.239*s,1.021,-.65],[.033,.034,.049],'brass')
rod([0,.988,-.555],[0,.988,-.709],.133,'pitch',32)
rod([0,.988,-.697],[0,.988,-.724],.123,'bulb',36)
ring([0,.988,-.724],.121,.009,'rim',(0,0,1))
for i in range(4):box([0,.926+.04*i,-.734],[.218,.006,.012],'steel')
# Front brake reservoir, sight glass, clamps, mirror nuts and cable boots.
for s in [-1.,1.]:
    for t in [.0,.057]:
        p=np.array([s*(.274+t*.59),1.19+t*.787,-.44-t*.19])
        rod(p,p+[s*.008,.011,-.003],.016,'rim',6)
    rod([s*.207,1.17,-.43],[s*.209,1.179,-.43],.023,'case',16)
    for j in range(5):ring([s*(.274-.003*j),1.172-.003*j,-.449-.007*j],.008,.002,'rubber',(.3*s,.36,1),16)
flare([.225,1.204,-.43],[.055,.05,.06],.008,'case')
box([.225,1.231,-.43],[.057,.008,.065],'steel')
for t in [-1.,1.]:rod([.225+t*.018,1.234,-.43],[.225+t*.018,1.238,-.43],.004,'silver',6)
rod([.225,1.212,-.401],[.225,1.212,-.398],.011,'brass',14)
# Tilted physical instrument panel and bolts.
for s in [-1,1]:
    tube([(s*.079,.954,-.563),(s*.099,1.199,-.566)],.011,'steel')
box([0,1.19,-.566],[.306,.175,.048],'case',-.485)
box([0,1.192,-.539],[.268,.136,.029],'pitch',-.485)
for side in [-1,1]:
    for sign in [-1,1]:
        a=.067*sign
        rod([side*.141,1.19+a*.885,-.548-a*.466],[side*.141,1.201+a*.885,-.528-a*.466],.0057,'rim',6)
    # Gloves grip the controls; joints wrap around the cylinder.
    part="hands"
    s=side
    a=np.array([s*.356,1.184,-.381])
    tube([a+[0,0,.04],a+[s*.066,-.084,.227],a+[s*.062,-.198,.385]],.064,'sleeve')
    rod(a+[0,0,.025],a+[s*.023,-.024,.102],.057,'pitch',18)
    orb(a+[0,.031,.004],[.059,.036,.071],'leather',3)
    # Rolled cuff, brass snap and individual stitched pads on the knuckles.
    axis=np.array([s*.32,-.41,.81])
    wrist=a+np.array([s*.013,-.012,.075])
    rod(wrist-axis*.012,wrist+axis*.019,.068,'strap',24)
    for t in [-.011,.017]:ring(wrist+axis*t,.067,.00155,'brass',axis,24)
    orb(wrist+[0,.063,.028],[.009,.006,.009],'brass',2)
    for t in [.123,.165,.218]:
        ring(a+[s*.32*(t-.04),-.45*(t-.04),t],.063,.0034,'sleeve',axis,26)
    for t in [-1.,1.]:
        tube([a+[s*(.023+t*.017),.026,.121],a+[s*(.053+t*.017),-.021,.226],a+[s*(.058+t*.017),-.13,.384]],.0014,'strap',8)
    tube([a+[s*.049,.051,.011],a+[s*.017,.065,.019],a+[-s*.018,.062,.013],a+[-s*.046,.053,-.006]],.0023,'strap',8)
    for j in range(4):
        x=s*(j-1.4)*.024
        base=a+[x,.033,.005*j-.03]
        p=base+[.006*s,-.011,-.023]
        tube([base,p,p+[0,-.03,-.009],p+[-.004*s,-.058,.001]],.012 if j<3 else .01,'leather')
        orb(base+[0,.021,-.009],[.012,.009,.019],'strap',2)
        orb(base+[0,.028,-.009],[.004,.0025,.011],'pitch',2)
    tube([a+[-.032*s,.019,.029],a+[-.055*s,.0,.014],a+[-.055*s,-.019,-.008]],.015,'leather')
    part='bars'
for (part,c),items in groups.items():
    model=tm.util.concatenate(items)
    model.apply_translation(-np.array(anchors[part]))
    color,metal,rough=palette[c]
    mat=tm.visual.material.PBRMaterial(name=c,baseColorFactor=list(bytes.fromhex(color+'ff')),metallicFactor=metal,roughnessFactor=rough)
    model.visual=tm.visual.TextureVisuals(material=mat)
    name=part+'_'+c
    scene.add_geometry(model,node_name=name,geom_name=name)
scene.export(dest/'rainbird.glb')
print('Parts',len(groups),'triangles',sum(len(m.faces) for m in scene.geometry.values()))
