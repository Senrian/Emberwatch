extends RefCounted
# The lodge, the enclosed village and the wilderness all share one world.
const HOUSE=Vector3(0,0,-12)
const GATE=34.
var w
var g
var k
var center
var door
var gate
var open=false
var logfire
var tracks
var trades
var firelight
var chimney=[]
var extras=[]
var trinkets=[]
var walkers=[]
var lamps=[]
var bulb
var stove
var clock=0.
var active=false
var hot=""
var description=""
var ambient=[]
var locked=false
var inside_mix=0.
var foot=0
var picture
var caption
const FRAME=Vector3(5.043,2.084,-2.41)

func _init(world):
	w=world
	g=w.g
	k=w.places.k
	center=w.point(19)-Vector3.UP*.18
	k.region=119
	k.at(center)
	var oak=k.mat("timber","north/weathered_brown_planks",2.1)
	oak.normal_enabled=true
	oak.normal_texture=load("res://assets/north/weathered_brown_planks_nor_gl.jpg")
	var brass=k.mat("trim","north/wood_table_001",1.3)
	brass.roughness=.44
	k.mat("coal","north/rock_face_03",1.8)
	village()
	cabin()
	yard()
	trimmings()
	trades=preload("res://scripts/trades.gd").new(self)
	logfire=preload("res://scripts/logfire.gd").new(self)
	tracks=preload("res://scripts/snowprints.gd").new(self)
	soundscape()
	k.flush()
	refresh()

func protected(p,margin=0.):
	return maxf(absf(p.x-center.x),absf(p.z-center.z))<GATE+margin and p.y<center.y+15.+margin

func inside(p):
	var q=p-center-HOUSE
	return absf(q.x)<5.38 and absf(q.z)<4.24 and q.y<4.3

func block(at,size,tone,mat="timber",rot=Vector3.ZERO):
	k.b(at,size,tone,mat,"box",rot)
	k.solid(at,size,null,rot)

func prop(id,p,yaw=0.,size=1.,vis=84):
	return k.model(id,p,yaw,Vector3.ONE*size,vis)

func light(p,power,radius,tone="ffb262"):
	var node=k.lamp(p,tone,power,radius)
	lamps.append([node,power])
	return node

func lantern(p,size=1.):
	prop("@wooden_lantern_01",p,.14,size)
	light(p+Vector3.UP*.23*size,2.2*size,4.5*size)

func strip(a,b,width,tone,mat="timber"):
	var up=(b-a).normalized()
	var side=up.cross(Vector3.FORWARD if absf(up.z)<.96 else Vector3.RIGHT).normalized()
	var basis=Basis(side,up,side.cross(up))
	k.b((a+b)*.5,Vector3(width,a.distance_to(b)+.035,width),tone,mat,"box",basis.get_euler())

func garland(a,b,drop,n):
	var last=a
	for i in range(1,n+1):
		var t=float(i)/n
		var p=a.lerp(b,t)-Vector3.UP*4.*t*(1.-t)*drop
		strip(last,p,.024,"22201d","steel")
		k.b(p-Vector3.UP*.045,Vector3(.055,.115,.055),"423329","steel","pipe")
		k.part(w.root,k.frame*(p-Vector3.UP*.126),Vector3(.088,.124,.088),bulb,"ball").cast_shadow=0
		last=p

func resident(p,dir,idx,walk=false):
	var n=prop("soldier" if walk else "soldier_tac",p,dir,.93+.015*(idx%5),92)
	g.sanctuary.uniforms(n,idx)
	g.sanctuary.animate(n,"walk" if walk else "idle")
	return n

func village():
	bulb=k.uniform("ffdc98",0,.25,3.45)
	for wall in 4:
		k.at(center,-wall*PI/2.)
		for s in [-1,1]:
			var width=31.25 if wall==0 else 34.
			var mid=s*(34.-width*.5)
			k.occlude(Vector3(mid,1.98,34),Vector3(width-.04,4.03,.48))
			block(Vector3(mid,1.35,34),Vector3(width,2.9,.84),"b8b8b4","block")
			block(Vector3(mid,3.4,34),Vector3(width,1.34,.58),"83563e")
			k.b(Vector3(mid,4.11,34),Vector3(width,.21,.98),"eff3f8","frost")
			for j in range(3,35,4):
				k.b(Vector3(s*j,2.,34),Vector3(.32,4.51,1.06),"563f33","timber")
				k.b(Vector3(s*j,4.3,34),Vector3(.41,.16,1.13),"e5eff5","frost")
				for h in [1.4,3.1,3.9]:k.b(Vector3(s*j,h,34),Vector3(.36,.13,1.1),"494a42","rust")
			for j in range(4,34,2):
				k.b(Vector3(s*j,3.45,34),Vector3(.071,1.22,.77),"513b2b","timber","box",Vector3(0,0,s*.48))
	k.at(center)
	for s in [-1,1]:
		for z in [-1,1]:
			var p=Vector3(30.4*s,0,30.4*z)
			block(p+Vector3.UP*2.5,Vector3(4.4,5,4.4),"99989b","block")
			for a in [-1,1]:
				for b in [-1,1]:
					k.b(p+Vector3(2.08*a,6.22,2.08*b),Vector3(.25,2.55,.25),"463329","timber")
				k.b(p+Vector3(1.38*a,8.09,0),Vector3(3.1,.29,5.54),"5b4743","timber","box",Vector3(0,0,-a*.41))
				k.b(p+Vector3(1.38*a,8.31,0),Vector3(3.19,.19,5.68),"e8f3ff","frost","box",Vector3(0,0,-a*.41))
			resident(p+Vector3.UP*5.04,0. if z>0 else PI,int(4+s+z))
			light(p+Vector3(0,6.65,0),3.,7.)
		block(Vector3(3.26*s,2.67,34),Vector3(.97,5.43,1.68),"534236")
		lantern(Vector3(3.2*s,3.02,32.95),1.45)
		resident(Vector3(4.6*s,0,31.6),s*1.92,3+s)
	block(Vector3(0,4.95,34),Vector3(8.2,1.02,1.74),"494341")
	k.b(Vector3(0,5.54,34),Vector3(8.57,.24,1.98),"edf4fa","frost")
	k.label3("雪  松  镇",Vector3(0,4.95,34.91),.62,"ffdfaa")
	k.label3("北 境   /   南 门",Vector3(0,4.95,33.1),.45,"ffdfaa",PI)
	gate=AnimatableBody3D.new()
	w.root.add_child(gate)
	gate.sync_to_physics=false
	gate.position=center+Vector3(0,0,34)
	k.solid(Vector3(0,2.2,0),Vector3(5.75,4.45,.28),gate)
	for j in 16:
		k.part(gate,Vector3(j*.356-2.67,2.2,0),Vector3(.344,4.45,.25),k.mats.timber)
	for h in [.36,2.31,4.12]:k.part(gate,Vector3(0,h,0),Vector3(5.76,.18,.31),k.mats.rust)
	k.at(center)
	for side in [-1,1]:
		for j in 3:
			var p=Vector3(9.65*side,0,-5.4+j*11.8)
			k.b(p+Vector3.UP*2.3,Vector3(.19,4.67,.19),"654931","timber")
			k.b(p+Vector3.UP*4.63,Vector3(.36,.14,.36),"583e31","timber")
			lantern(p+Vector3.UP*4.7,1.22)
			if j>0:garland(p+Vector3.UP*4.45,p+Vector3(0,4.45,-11.8),.91,15)
			if side<0:garland(p+Vector3.UP*4.51,p+Vector3(19.3,4.51,0),1.22,24)
		for j in 2:
			var n=resident(Vector3.ZERO,0,j+int(side>0)*3,true)
			walkers.append([n,side,j])
		prop("wooden_picnic_table",Vector3(6.4*side,.04,11),side*.24,1.21)
		prop("@wooden_barrels_01",Vector3(8.5*side,0,8),1.2*side,1.13)
		var seat=Vector3(side*3.2,.02,15.7)
		resident(seat,-side*1.32,3+side)
	for i in 9:
		var angle=TAU*i/9
		var p=Vector3(cos(angle)*1.25,.04,16+sin(angle)*1.25)
		prop("@boulder_01",p,.77*i,.36)
	light(Vector3(0,1.52,16),6.,10.,"ff8d43")
	for x in [-4,4]:
		for j in 26:
			k.b(Vector3(x,.012,2+j*.96),Vector3(2.45,.04,.92),"9f907e","timber","box",Vector3(0,sin(j*11.)*.033,0))
	k.flush()

func window_panel(x,z,side=1):
	# Solid glass and timber mullions leave a real sightline across the snow.
	var pos=Vector3(x,1.84,z)
	k.occlude(Vector3(x,.57,z),Vector3(4.35,1.11,.29))
	k.occlude(Vector3(x,3.24,z),Vector3(4.35,1.11,.29))
	block(Vector3(x,.57,z),Vector3(4.4,1.15,.34),"8c6746")
	block(Vector3(x,3.24,z),Vector3(4.4,1.17,.34),"866245")
	k.solid(pos,Vector3(4.32,1.68,.13))
	k.part(w.root,k.frame*pos,Vector3(4.16,1.55,.031),k.uniform("a1dcfb11",.01,.22,0.,true))
	for dx in [-2.12,-1.49,0.,1.49,2.12]:
		k.b(pos+Vector3(dx,0,0),Vector3(.092 if absf(dx)<2 else .18,1.74,.24),"402b22","trim")
	for y in [1.11,2.27,2.65]:
		k.b(Vector3(x,y,z),Vector3(4.36,.112,.29),"513621","trim")
	k.b(Vector3(x,1.08,z-side*.16),Vector3(4.48,.102,.61),"7b4d2c","trim")
	k.b(Vector3(x,1.13,z+side*.2),Vector3(4.48,.086,.31),"ecf3ff","frost")

func cabin():
	k.at(center+HOUSE)
	block(Vector3(0,-.21,0),Vector3(11.16,.65,8.82),"a09e94","block")
	for j in 28:
		k.b(Vector3(0,.12,j*.306-4.13),Vector3(10.94,.041,.3),"b48c66" if j%3 else "ae8766","trim")
	for s in [-1,1]:
		window_panel(3.17*s,-4.25,-1)
		window_panel(3.17*s,4.25,1)
		k.occlude(Vector3(s*5.34,1.94,0),Vector3(.31,3.82,8.64))
		block(Vector3(s*5.34,1.94,0),Vector3(.36,3.88,8.74),"986f4e")
		for j in 15:
			k.b(Vector3(s*5.33,.25+j*.249,0),Vector3(.47,.292,8.82),"825936" if j%3 else "775034","trim","round",Vector3(PI/2.,0,0))
		for z in [-4.24,4.24]:
			for x in [1.08,5.31]:
				k.b(Vector3(s*x,2.02,z),Vector3(.224,4.1,.56),"4b3423","trim")
		var r=Vector3(0,0,-s*.441)
		k.occlude(Vector3(3.02*s,5.17,0),Vector3(6.88,.16,10.3),r)
		k.b(Vector3(3.02*s,5.17,0),Vector3(6.91,.22,10.32),"492d24","timber","box",r)
		k.b(Vector3(3.02*s,5.35,0),Vector3(6.98,.244,10.47),"ddecff","frost","box",r)
		for i in range(-5,6,2):
			k.b(Vector3(3.01*s,4.98,i),Vector3(6.91,.19,.19),"42291c","trim","box",r)
		for z in [4.28,-4.28]:
			for j in 13:
				k.b(Vector3(0,3.9+.193*j,z),Vector3(10.98-.814*j,.207,.24),"835938","timber")
	for z in [-4.3,4.3,-1.,2.3]:
		k.b(Vector3(0,3.87,z),Vector3(11.5,.23,.31),"4c3020","trim")
		for x in [-1,1]:
			strip(Vector3(4.98*x,2.83,z),Vector3(3.83*x,3.87,z),.164,"52321d")
	# Rear window faces the northern sky.
	block(Vector3(0,.515,-4.25),Vector3(2.,1.03,.28),"a77750")
	k.solid(Vector3(0,1.91,-4.25),Vector3(2.,1.79,.12))
	for y in [1.07,2.3,2.68]:
		k.b(Vector3(0,y,-4.25),Vector3(2.16,.11,.29),"5d3725","trim")
	block(Vector3(0,3.26,-4.25),Vector3(2.,1.14,.34),"916445")
	block(Vector3(0,3.26,4.25),Vector3(2.,1.15,.34),"916445")
	door=AnimatableBody3D.new()
	door.sync_to_physics=false
	w.root.add_child(door)
	door.position=k.frame*Vector3(-1.025,.14,4.25)
	k.solid(Vector3(1.025,1.24,0),Vector3(2.05,2.48,.177),door)
	for i in 9:k.part(door,Vector3(i*.228+.114,1.25,0),Vector3(.222,2.52,.18),k.mats.trim)
	for s in [-1,1]:
		for y in [.24,2.26]:
			k.part(door,Vector3(1.026,y,.119*s),Vector3(2.004,.154,.065),k.uniform("694528"))
			for x in [.12,1.9]:
				k.part(door,Vector3(x,y,.158*s),Vector3(.05,.05,.037),k.uniform("b09867",.66,.4),"ball")
		k.part(door,Vector3(1.81,1.21,s*.143),Vector3(.17,.36,.065),k.uniform("594430",.65,.24))
		k.part(door,Vector3(1.81,1.21,s*.21),Vector3(.125,.125,.13),k.uniform("d1aa68",.75,.23),"ball")
	k.b(Vector3(0,3.14,4.48),Vector3(2.82,.72,.12),"413328","timber")
	k.label3("松 火 小 屋",Vector3(0,3.16,4.552),.405,"ffe3ab")
	for s in [-1,1]:
		k.b(Vector3(s*1.54,.44,4.94),Vector3(.51,.87,.51),"795734","trim")
		lantern(Vector3(s*1.54,.89,4.94),1.32)
		light(Vector3(s*2.73,1.9,4.61),2.83,5.9)
		for z in range(-3,4,2):
			k.b(Vector3(5.06*s,2.02,z+1.),Vector3(.24,3.83,.22),"472b1d","trim")
	garland(Vector3(-5.5,3.64,4.67),Vector3(-1.5,3.68,4.67),.44,9)
	garland(Vector3(1.5,3.68,4.67),Vector3(5.5,3.64,4.67),.44,9)
	k.b(Vector3(0,.032,5.26),Vector3(4.1,.116,2.56),"94704d","timber")
	k.solid(Vector3(0,.032,5.26),Vector3(4.1,.116,2.56))
	fireplace()
	furniture()
	k.flush()

func fireplace():
	# A recessed masonry stove with an open hearth, log cradle and chimney.
	var p=Vector3(-4.25,0,-.63)
	block(p+Vector3(-.57,1.8,0),Vector3(.65,3.5,3.1),"72665c","block")
	block(p+Vector3(-.42,5.6,0),Vector3(1.14,5.9,1.49),"8d7b68","block")
	k.b(p+Vector3(-.42,8.62,0),Vector3(1.49,.28,1.81),"d4d8d8","frost")
	block(p+Vector3(.33,.22,0),Vector3(2.1,.26,3.36),"686160","coal")
	for s in [-1,1]:
		block(p+Vector3(.06,1.01,1.31*s),Vector3(1.09,1.68,.54),"867161","block")
		for i in 6:
			k.b(p+Vector3(.59,.485+i*.227,s*1.29),Vector3(.107,.212,.555),"8e7765","coal")
	block(p+Vector3(.03,2.16,0),Vector3(1.12,.85,3.12),"7e6551","block")
	k.b(p+Vector3(.09,2.57,0),Vector3(1.54,.19,3.49),"754833","trim")
	for i in 9:
		k.b(p+Vector3(.87,.58,i*.24-.96),Vector3(.034,.48,.034),"382e26","steel","pipe")
	k.b(p+Vector3(.87,.804,0),Vector3(.07,.052,2.16),"44352e","steel")
	firelight=k.lamp(p+Vector3(1.05,1.16,.06),"ff873a",4.8,6.5)
	lantern(p+Vector3(.32,2.67,-1.02),.86)
	for x in 3:
		for y in 3:
			k.b(Vector3(-4.84+x*.29,.29+y*.26,2.17),Vector3(.26,.91,.26),"996a41","trim","round",Vector3(PI/2.,.04*y,0))

func furniture():
	# Woven runner and table linen, with fringe and narrow contrast bands.
	var carpet=ShaderMaterial.new()
	carpet.shader=load("res://scripts/weave.gdshader")
	k.part(w.root,k.frame*Vector3(0,.152,.11),Vector3(4.42,.023,5.28),carpet)
	for s in [-1,1]:
		for j in 70:k.b(Vector3(-2.19+j*.063,.152,.11+s*2.68),Vector3(.036,.012,.124),"c99e66","wood")
	# A reading corner with an atlas, mugs, bound books and a brass radio.
	block(Vector3(-1.5,.51,-3.29),Vector3(2.23,.76,1.03),"59311e","trim")
	prop("wooden_table_02",Vector3(-1.55,.14,-3.26),0.,1.18)
	prop("vintage_radio_transceiver",Vector3(-1.73,1.09,-3.32),-.08,.96)
	lantern(Vector3(-2.32,1.09,-3.2),.83)
	var chart=k.uniform("ffffff")
	var atlas=chart.duplicate()
	atlas.albedo_texture=w.atlas
	atlas.roughness=.86
	k.part(w.root,k.frame*Vector3(-.815,1.098,-3.15),Vector3(.58,.013,.59),atlas,"box",Vector3(0,.26,0))
	prop("vintage_day_bed",Vector3(3.64,.14,-2.75),0.,1.25)
	k.solid(Vector3(3.62,.49,-2.75),Vector3(2.66,.74,1.35))
	lantern(Vector3(1.72,.695,-3.2),.79)
	k.b(Vector3(1.72,.404,-3.2),Vector3(.73,.57,.71),"845941","timber")
	for i in 6:k.b(Vector3(1.71,.732+i*.035,-3.43),Vector3(.328,.031,.18),"965530" if i%2==0 else "ab885c","trim","box",Vector3(0,.18*i,0))
	# A deep crate for communal storage sits next to the back of the sofa.
	prop("@wooden_military_crate",Vector3(4.23,.14,1.64),PI*.5,1.8)
	k.solid(Vector3(4.23,.55,1.64),Vector3(1.48,.96,1.89))
	for h in [1.61,2.41,3.21]:
		k.b(Vector3(4.76,h,1.19),Vector3(.62,.12,3.72),"734023","trim")
		for i in 9:
			var tall=.27+.16*absf(sin(i*16+h))
			k.b(Vector3(4.79,h+.06+tall*.5,.41+i*.156),Vector3(.328,tall,.139),["5d3626","9c6a35","254648","7f3823","63352e"][i%5],"trim")
			k.b(Vector3(4.623,h+.143,.41+i*.156),Vector3(.012,.019,.139),"d9bf86","steel")
	for idx in 3:
		var trophy=Node3D.new()
		w.root.add_child(trophy)
		trophy.position=k.frame*Vector3(4.72,1.72+.8*idx,2.41)
		k.part(trophy,Vector3.ZERO,Vector3(.37,.12,.37),k.uniform("996433",.42,.48),"round")
		for j in 5:
			var a=TAU*j/5.
			k.part(trophy,Vector3(.09*cos(a),.248,.09*sin(a)),Vector3(.095,.35+.136*cos(j),.12),k.uniform(["78deff","ffad69","92efb8"][idx],.24,.19,.74),"cone",Vector3(.19*sin(a),a,-.21*cos(a)))
		trinkets.append(trophy)
	stove=light(Vector3(.55,2.63,.55),3.41,8.1,"ffc281")
	strip(Vector3(.55,3.98,.55),Vector3(.55,2.81,.55),.035,"26201c","steel")
	prop("@wooden_lantern_01",Vector3(.55,2.53,.55),.44,1.52)
	# A cedar bench faces the fire with a low tea table.
	var table=Vector3(.54,0,.16)
	for s in [-1,1]:
		for z in [-1,1]:
			k.b(table+Vector3(.32*s,.4,.78*z),Vector3(.115,.52,.115),"71402e","trim")
	block(table+Vector3(0,.67,0),Vector3(.98,.098,1.92),"a57347","trim")
	block(table+Vector3(1.26,.437,.02),Vector3(.65,.56,2.08),"694136","timber")
	k.b(table+Vector3(1.58,.875,.015),Vector3(.144,.545,2.08),"905d39","trim","box",Vector3(0,0,-.12))
	for z in [-.56,.13,.76]:
		k.b(table+Vector3(1.23,.751,z-.09),Vector3(.61,.101,.61),"994c2d","boards")
	for i in 2:
		var p=table+Vector3(.01,.809,-.56+i*.93)
		k.b(p,Vector3(.132,.18,.132),"d2ccbb","base","round")
		k.b(p+Vector3.UP*.091,Vector3(.117,.003,.117),"562814","base","round")
		k.b(p+Vector3(.076,.012,0),Vector3(.047,.066,.041),"c4bead","base","round")
	prop("@wooden_lantern_01",table+Vector3(.07,.715,-.09),0.,.66)
	light(table+Vector3(.07,.997,-.09),.83,2.66)
	_mount_print()
	garland(Vector3(-4.44,3.63,-3.88),Vector3(4.43,3.63,-3.88),.51,22)

# East wall over the bed, still reachable from the open side.
func _mount_print():
	k.at(center+HOUSE+FRAME,-PI*.5)
	k.b(Vector3(0.,0.,-.028),Vector3(2.172,1.385,.058),"513928","trim")
	k.b(Vector3(0.,0.,.004),Vector3(2.061,1.251,.012),"eee5d0","base")
	for s in [-1.,1.]:
		k.b(Vector3(1.053*s,0.,.036),Vector3(.088,1.415,.102),"754329","trim")
		k.b(Vector3(0.,.664*s,.036),Vector3(2.025,.088,.102),"644325","trim")
		k.b(Vector3(1.007*s,0.,.03),Vector3(.013,1.25,.059),"d3a352","steel")
		k.b(Vector3(0.,.617*s,.03),Vector3(2.025,.013,.059),"d3a352","steel")
		for t in [-1.,1.]:
			k.b(Vector3(1.052*s,.655*t,.089),Vector3(.017,.012,.017),"b5995d","steel","round",Vector3(PI*.5,0.,0.))
		k.b(Vector3(s*.261,.815,.115),Vector3(.021,.284,.021),"be8a49","steel","round",Vector3(PI*.5,0.,0.))
		k.b(Vector3(s*.261,.817,.009),Vector3(.066,.061,.066),"956137","steel","round",Vector3(PI*.5,0.,0.))
	k.b(Vector3(0.,.811,.249),Vector3(.078,.965,.078),"956137","steel","round",Vector3(0.,0.,PI*.5))
	k.b(Vector3(0.,.662,.087),Vector3(.85,.078,.018),"966527","steel")
	caption=k.label3("白鹿河谷     ·     秋分",Vector3(0.,.663,.099),.041,"ffe5b6")
	caption.visibility_range_end=11.
	k.part(w.root,k.frame*Vector3(0.,.778,.242),Vector3(.846,.015,.04),bulb).cast_shadow=0
	light(Vector3(0.,.588,.365),.61,1.54,"ffe3ae")
	picture=MeshInstance3D.new()
	picture.name="FieldPrint"
	picture.mesh=QuadMesh.new()
	picture.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(0.,0.,.018))
	picture.cast_shadow=0
	picture.visibility_range_end=31.
	picture.material_override=StandardMaterial3D.new()
	picture.material_override.roughness=.91
	picture.material_override.emission_enabled=true
	picture.material_override.emission=Color.WHITE
	picture.material_override.emission_energy_multiplier=.31
	w.root.add_child(picture)
	display_photo()
	k.at(center+HOUSE)

func display_photo(tex=null,title=""):
	if not tex:
		tex=preload("res://assets/canyon/autumn.png")
		title="白鹿河谷     ·     秋分"
	var size=tex.get_size()
	picture.mesh.size=size*minf(1.845/size.x,1.054/size.y)
	picture.material_override.albedo_texture=tex
	picture.material_override.emission_texture=tex
	caption.text=title.strip_edges().left(19).replace("\n"," ")

func yard():
	k.at(center)
	for i in 3:
		var group=Node3D.new()
		w.root.add_child(group)
		extras.append(group)
		group.position=center
	# Optional winter garden, salvaged glass and cedar ribs.
	var garden=extras[0]
	var glass=k.uniform("85becd35",0,.23,0,true)
	var oak=k.uniform("824d30")
	var metal=k.uniform("49534f",.43)
	var p=Vector3(-10.7,0,-12.6)
	for i in 7:
		var base=p+Vector3(0,0,i*.95-2.85)
		for s in [-1,1]:
			k.part(garden,base+Vector3(s*2,1.21,0),Vector3(.12,2.42,.115),metal)
			k.part(garden,base+Vector3(s*1.,2.944,0),Vector3(2.42,.125,.106),metal,"box",Vector3(0,0,-s*.5))
			if i<6:
				k.part(garden,base+Vector3(s*1.99,1.33,.47),Vector3(.034,2.13,.91),glass)
				k.part(garden,base+Vector3(s,2.94,.47),Vector3(2.24,.022,.92),glass,"box",Vector3(0,0,-s*.5))
	for s in [-1,1]:
		k.part(garden,p+Vector3(1.41*s,.305,0),Vector3(.98,.65,5.47),oak)
		for i in 8:prop_in(garden,"@fern_02",p+Vector3(1.41*s,.575,-2.34+i*.66),i*.72,.85)
	var grow=OmniLight3D.new()
	garden.add_child(grow)
	grow.position=p+Vector3.UP*2.31
	grow.light_color=Color("ffc986")
	grow.light_energy=3.49
	grow.omni_range=6.9
	for s in [-1,1]:
		var wall=Vector3(10.3*s,0,-24)
		for j in range(-2,3):prop_in(extras[1],"@wooden_barrels_01",wall+Vector3(j*1.74,0,0),j*.47,.9)
		prop_in(extras[1],"portable_generator",wall+Vector3(0,0,2.6),.27,1.45)
		for j in 6:
			var pos=Vector3(7.1*s,0,-13.5+j*6.81)
			k.part(extras[2],pos+Vector3.UP*.63,Vector3(.119,1.34,.118),oak)
			prop_in(extras[2],"@wooden_lantern_01",pos+Vector3.UP*1.31,.03,.96)
			k.part(extras[2],pos+Vector3.UP*1.51,Vector3(.13,.27,.13),bulb,"round")
			var lp=OmniLight3D.new()
			extras[2].add_child(lp)
			lp.position=pos+Vector3.UP*1.65
			lp.light_color=Color("ffb560")
			lp.light_energy=2.6
			lp.omni_range=5.7
			lp.distance_fade_enabled=true
			lp.distance_fade_begin=32.
			lp.distance_fade_length=8.
	k.flush()

func prop_in(group,id,p,yaw,scale):
	k.model(id,p,yaw,Vector3.ONE*scale,84,group)

func refresh():
	tracks.reset()
	for i in 3:
		extras[i].visible=w.outpost.built[i]
		trinkets[i].visible=(20+i) in w.outpost.visited
	open=false
	door.rotation.y=0.
	gate.position.y=center.y
	hot=""
	inside_mix=0.

func stop():
	trades.stop()
	tracks.reset()
	for s in ambient:s.stop()
	active=false

func soundscape():
	for id in ["cedars","embers"]:
		var s=AudioStreamPlayer.new()
		s.stream=load("res://assets/cedar/"+id+".ogg")
		s.volume_db=-60.
		s.stream.loop=true
		g.add_child(s)
		ambient.append(s)
	for id in ["oak","snow"]:
		for i in 4:
			var name=id+str(i)
			g.audio[name]=load("res://assets/cedar/"+name+".ogg")

func footstep():
	if not g.player.is_on_floor():return true
	var station_step=w.nearest==24 and w.distance<24. and g.player.position.y-w.land.height(g.player.position.x,g.player.position.z)>.27
	var plank=station_step or w.wayhouse.on_deck(g.player.position) or inside(g.player.position) or trades.room>=0 or trades.built[3] and g.player.position.z<center.z-25. and g.player.position.y>center.y+.32 and protected(g.player.position)
	if not plank and g.player.position.z> -1070. and g.player.position.y<144.:return false
	foot=(foot+randi_range(1,3))%4
	g.sound(("oak" if plank else "snow")+str(foot),-11 if plank else -10,randf_range(.923,1.06))
	return true

func mix_sound(dt):
	if g.testing:return
	var p=g.player.position
	inside_mix=move_toward(inside_mix,1. if inside(p) or trades.room>=0 else 0.,dt*1.72)
	var north=smoothstep(850,1280,-p.z)
	var warmth=clampf(1.-p.distance_to(center+HOUSE+Vector3(-3.6,1.,-.63))/12.,0.,1.)
	var gains=[north*(1.-inside_mix*.89)*(.13 if w.flight.active else 1.),warmth*(.22+.78*inside_mix)]
	for i in 2:
		var s=ambient[i]
		var level=gains[i]
		if level>.006 and not s.playing:s.play()
		s.volume_db=move_toward(s.volume_db,linear_to_db(maxf(.0009,level*[.27,.88][i])),dt*31.)
		if s.volume_db< -55. and level<.005 and s.playing:s.stop()
	g.air_loop.volume_db=-22.-inside_mix*19.-north*3.
	if w.weather.bed.playing:w.weather.bed.volume_db=maxf(-60.,w.weather.bed.volume_db-inside_mix*6.)

func focus():
	hot=""
	description=""
	var p=g.player.position-center
	if w.riding() or not protected(g.player.position,4.):return
	var label=trades.focus()
	if label!="":
		hot="shop"
		description=label
		return
	var h=p-HOUSE
	if absf(h.z-4.25)<2.24 and absf(h.x)<1.81:
		hot="door"
		description="关上木门" if open else "打开木门"
	elif inside(g.player.position):
		if h.distance_to(FRAME-Vector3.UP*1.65)<3.62 and (FRAME-h-Vector3.UP*1.65).normalized().dot(-g.cam.global_basis.z)>.935:
			hot="frame"
			description="更换床头相片    ·    从本地影集挑选"
			return
		var best=2.47
		for row in [["bed",Vector3(3.54,.12,-2.58),"躺下休息    ·    选择醒来时间"],["chest",Vector3(4.14,.15,1.68),"打开储物箱"],["fire",Vector3(-3.49,0,-.63),"烹制渔获" if w.fish.creel>0 else "取暖，喝一碗热汤"],["radio",Vector3(-1.61,.1,-3.28),"查看电台与家园建设"]]:
			var dist=h.distance_to(row[1])
			if dist<best:
				best=dist
				hot=row[0]
				description=row[2]
	elif w.outpost.built[0] and absf(p.x+10.7)<2.66 and absf(p.z+12.6)<4.16:
		hot="garden"
		description="采摘温室蔬菜" if w.outpost.harvest!=w.night_count else "明早再来采收"
	elif p.distance_to(Vector3(0,0,16))<3.9:
		hot="fire"
		description="围炉烤鱼" if w.fish.creel>0 else "吃一碗值夜人的热汤"
	elif p.distance_to(Vector3(0,0,32))<4.2:
		hot="guard"
		description="和哨兵交谈"

func interact():
	focus()
	if hot=="":return false
	var c=g.camp
	match hot:
		"shop":trades.interact()
		"door":
			open=not open
			g.sound("oak1",-8,.73)
			g.sound("click",-11,.69)
		"guard":
			w.radio="南门值守    /    黎川\n西面的山脊有座星台。沿雪线找一找，\n看到发光的鹿角，就把枪收起来。"
			w.radio_t=7.
			g.notice("黎川    /    出门带一点口粮。鹿是认得人的。",5.)
		"frame":w.photo.from_home()
		"bed":g.menu("sleep")
		"chest":
			if c.enabled:c.packs.open("store","松火小屋    /    社区仓库")
			else:
				var spare=w.outpost.reserve
				if spare>0:
					g.ammo[0]+=spare
					w.outpost.reserve=0
					g.notice("取出寄存的 %d 发步枪弹"%spare)
				else:
					w.outpost.reserve=mini(120,maxi(0,g.ammo[0]-30))
					g.ammo[0]-=w.outpost.reserve
					g.notice("寄存了 %d 发步枪弹    /    再按 E 取回"%w.outpost.reserve)
				g.save()
		"fire":
			if w.fish.creel>0:w.camp_action()
			else:
				w.cold=0.
				g.stamina=100.
				if c.enabled and w.outpost.soup!=w.night_count:
					w.outpost.soup=w.night_count
					c.d.thirst=minf(100,c.d.thirst+38)
					c.d.hunger=minf(100,c.d.hunger+40)
					g.notice("今日的炖汤    /    饱腹 +40     水分 +38")
				else:g.notice("炉火很暖    /    体力已恢复")
				g.sound("ping",-12,.63)
				g.save()
		"radio":g.menu("watch")
		"garden":
			if w.outpost.harvest!=w.night_count:
				w.outpost.harvest=w.night_count
				if c.enabled:c.d.food+=4
				else:g.kits+=1
				g.notice("收到新鲜蔬菜    /    "+("口粮 +4" if c.enabled else "医疗包 +1"))
				g.sound("ping",-9)
				g.save()
			else:g.notice("今天已经采摘过了")
	return true

func sleep_to(target):
	if not inside(g.player.position) or g.page!="sleep":return
	var hours=fposmod(target-w.hour,24.)
	if hours<.05:hours+=24.
	w.weather.rest(hours)
	w.advance(hours)
	g.health=g.maxhp()
	g.stamina=100
	w.cold=0.
	if g.camp.enabled:g.camp.d.bleed=false
	g.menu("")
	g.sound("ping",-7,.68)
	g.notice("窗外的风小了    /    第 %02d 天    "%w.night_count+w.time_text()+"    生命、体力已恢复",4.)
	g.save()

func bed_menu(u):
	u.box(402,212,796,465,Color("0f1c22fa"))
	u.box(402,212,796,4,u.AMBER)
	u.txt("松 火 小 屋     /     "+w.time_text(),449,272,18,u.AMBER)
	u.txt("想在什么时候醒来？",446,337,36)
	u.txt("休息会恢复生命与体力、止血，并将进度保存在本机。",449,386,19,u.ASH)
	for i in 3:
		var time=[7.,17.85,22.][i]
		var n=fposmod(time-w.hour,24.)
		if n<.05:n+=24.
		var x=449+237*i
		u.btn("post_sleep"+str(i),["清晨    07:00","暮色    17:51","星夜    22:00"][i],x,429,221,75,i==0,"",22)
		u.txt("休息 %.1f 小时"%n,x+15,542,18,u.ASH)
	u.btn("resume","先不睡了",449,584,693,56,false,"ESC",19)

func step(dt):
	clock+=dt
	trades.step(dt)
	logfire.step(dt)
	tracks.step(dt)
	mix_sound(dt)
	var p=g.player.position-center
	var town=protected(g.player.position)
	var near=maxf(absf(p.x),absf(p.z))<110.
	if near or active:
		for i in chimney.size():
			var u=fposmod(clock*.136+i/float(chimney.size()),1.)
			var puff=chimney[i]
			puff.position=center+HOUSE+Vector3(-4.69+u*u*4.76,8.74+8.18*u,-.63+u*sin(i+u*2.84))
			puff.scale=Vector3.ONE*(.77+3.23*u)
			puff.transparency=.22+.78*u
		var passage=absf(p.x)<3.81 and absf(p.z-34.)<7.5 and p.y<4.
		gate.position.y=move_toward(gate.position.y,center.y+(4.81 if passage else 0.),dt*5.77)
		if open and p.distance_to(HOUSE+Vector3(0,0,4.25))>5.6:open=false
		if not open and absf(p.z+7.75)<.53 and absf(p.x)<1.19:open=true
		door.rotation.y=move_toward(door.rotation.y,1.54 if open else 0.,dt*2.5)
		firelight.light_energy=4.1+.26*sin(clock*17.42)+.41*cos(clock*9.67)
		for i in walkers.size():
			var pair=walkers[i]
			var phase=clock*.085+i*1.724
			var pos=Vector3(pair[1]*(12.5+1.22*pair[2]+1.18*cos(phase)),.04,-1.5+sin(phase)*16.)
			pair[0].position=center+pos
			pair[0].rotation.y=atan2(-pair[1]*1.18*sin(phase),16.*cos(phase))
		focus()
	if town:
		w.cold=0.
		if not w.riding():
			g.arms.visible=false
			g.ads=false
			g.burst=0
	elif locked and not w.riding() and not w.binoculars:g.arms.visible=true
	locked=town
	active=near

func draw(u):
	var in_house=inside(g.player.position)
	u.box(1324,31,241,78,Color("0a1d20df"))
	u.box(1324,31,3,78,u.GREEN)
	u.txt(trades.TRADES[trades.room] if trades.room>=0 else ("松火小屋" if in_house else "雪松镇"),1345,65,22)
	trades.draw(u)
	u.txt("安全",1546,64,18,u.GREEN,u.cn,2)
	u.txt("B   建设    ·    O   守备",1345,93,16,u.ASH)
	if hot!="":
		var wide=maxf(290.,u.cn.get_string_size(description,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+106)
		u.box(800-wide*.5,545,wide,47,Color("07171cf0"))
		u.txt("E    "+description,800,576,18,u.GREEN,u.cn,1)
	elif not in_house and trades.room<0:
		u.txt("西北角伐木工坊    ·    B 建设    ·    靠近两侧商铺按 E 开门",800,842,17,u.WHITE,u.cn,1,true)
	if w.radio_t>0. and w.radio.begins_with("南门"):
		u.box(1102,182,463,133,u.BG)
		for i in 3:u.txt(w.radio.split("\n")[i],1122,216+33*i,17,u.AMBER if i==0 else u.WHITE)

func trimmings():
	k.at(center)
	# Branches in the courtyard break up the high perimeter and frame the roof.
	for i in 16:
		var p=[Vector3(13.,0,-9),Vector3(8.9,0,-17.1),Vector3(5.2,0,-22.9),Vector3(14.,0,9.2),Vector3(13.1,0,22.3),Vector3(17.9,0,26.4),Vector3(27,0,7.9),Vector3(26.9,0,-9.4)][i%8]
		if i>=8:p.x=-p.x
		var tree=MeshInstance3D.new()
		tree.mesh=w.trees.meshes[3]
		w.root.add_child(tree)
		tree.position=center+p-Vector3.UP*.08
		tree.rotation.y=i*1.65
		tree.scale=Vector3.ONE*(.56+.18*cos(i*42.))
		tree.visibility_range_end=435.
		k.solid(p+Vector3.UP*1.3,Vector3(.37,2.83,.37))
		for j in 3:
			var off=Vector3(cos(j*2.11),-.022,sin(j*2.11))*(.6+j*.23)
			k.b(p+off,Vector3(2.16,.61,1.83),"d9e5ef","frost","ball",Vector3(.07,i+j,.09))
	for s in [-1,1]:
		for i in 4:
			var x=s*(3.02+i*1.25)
			var p=Vector3(x,.44,-6.04)
			k.b(p,Vector3(.11,.93,.12),"7a563f","trim")
			k.b(p+Vector3.UP*.483,Vector3(.16,.098,.155),"f0f5ff","frost")
			if i<3:
				for h in [-.06,.28]:
					k.b(p+Vector3(.655*s,h,0),Vector3(1.33,.12,.075),"96705a","trim")
					k.b(p+Vector3(.655*s,h+.077,0),Vector3(1.34,.044,.11),"e5eef6","frost")
			k.b(p+Vector3(0,-.44,.16),Vector3(1.76,.42+.16*cos(i),1.41),"cddbe6","frost","ball",Vector3(0.,i*.68,.08*s))
		for z in [-6.8,4.6,9.4,18.8]:
			k.b(Vector3(8.29*s,.044,z),Vector3(2.44,.29,1.64),"c7d3dd","frost","ball")
		prop("wooden_crate_02",Vector3(s*6.26,.02,-7.74),.31*s,.85)
	k.flush()
	k.at(center+HOUSE)
	var haze=StandardMaterial3D.new()
	haze.albedo_texture=g.smoke_tex
	haze.albedo_color=Color(.73,.78,.81,.19)
	haze.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	haze.billboard_keep_scale=true
	haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad=QuadMesh.new()
	quad.material=haze
	for i in 19:
		var puff=MeshInstance3D.new()
		puff.mesh=quad
		puff.cast_shadow=0
		puff.visibility_range_end=114.
		w.root.add_child(puff)
		puff.position=k.frame*Vector3(-4.69,8.74,-.63)
		chimney.append(puff)
	# A real pleated fabric surface, bunched where the curtain is tied back.
	var velvet=StandardMaterial3D.new()
	velvet.albedo_color=Color("8c4032")
	velvet.cull_mode=BaseMaterial3D.CULL_DISABLED
	velvet.roughness=.9
	for z in [-3.93,3.93]:
		for s in [-1.,1.]:
			k.b(Vector3(3.16*s,2.94,z),Vector3(.049,4.5,.049),"997445","steel","round",Vector3(0,0,PI/2))
			for x in [1.12,5.07]:
				var pleats=SurfaceTool.new()
				pleats.begin(Mesh.PRIMITIVE_TRIANGLES)
				for a in 24:
					for j in 9:
						for pt in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(1,1),Vector2(0,1),Vector2(0,0)]:
							var t=(a+pt.x)/24.
							var v=(j+pt.y)/9.
							var wide=.65-.33*sin(v*PI)
							var side=1. if x<2. else -1.
							var fold=sin(t*21.99)*.063
							pleats.add_vertex(Vector3(s*(x+side*(wide*t-.034)),.783+v*2.13+fold*.52,z+fold))
				pleats.index()
				pleats.generate_normals()
				var curtain=MeshInstance3D.new()
				curtain.mesh=pleats.commit()
				curtain.position=center+HOUSE
				curtain.material_override=velvet
				curtain.visibility_range_end=67.
				w.root.add_child(curtain)
				k.b(Vector3(s*(x+(.13 if x<2 else -.13)),1.8,z),Vector3(.39,.065,.14),"ac7437","trim")
	# A row of potted plants on the sill.
	for i in 4:
		var pot=Vector3(1.92+i*.59,1.25,-3.96)
		k.b(pot,Vector3(.24,.212,.24),"ab5537","base","round")
		k.b(pot+Vector3.UP*.091,Vector3(.269,.061,.269),"ce7655","base","round")
		prop("@flower_gazania" if i%2==0 else "@flower_heliophila",pot+Vector3.UP*.062,.7*i,.88)
	# Firewood lashed next to the front porch.
	for j in 11:
		var x=3.11+(j%4)*.45
		var p=Vector3(x,.26+floorf(j/4.)*.28,4.93)
		k.b(p,Vector3(.28,.974,.27),"725334","timber","round",Vector3(PI*.5,.021*j,0))
		k.b(p+Vector3(.043,0,.485),Vector3(.227,.016,.219),"bf925d","trim","round",Vector3(PI*.5,0,0))
	k.flush()
