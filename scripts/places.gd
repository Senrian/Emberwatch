extends RefCounted
var w
var g
var k
var lodges=[]
var beacons={}
var props=[]
var root
var lamps=[]
var quay_posts=[]
var dampness=-1.
var blades=[]
var lights=[]
var rng=RandomNumberGenerator.new()
var elapsed=0.
var shafts=[]
var winds=[]
var tones=[]
var rotating=[]
var no_grass=[]
var obstruction=[]
var watch=[]
var flares=[]
var beacon_led={}
var sky_glow
var roof_snow
func _init(world):
	w=world
	g=w.g
	root=w.root
	rng.seed=3174
	k=preload("res://scripts/kit.gd").new(root)
	for opt in [["block","old_stone_wall_02",3.65],["moss","mossy_stone_wall",3.3],["boards","weathered_brown_planks",2.8]]:
		var m=k.mat(opt[0],"north/"+opt[1],opt[2])
		m.normal_enabled=true
		m.normal_texture=load("res://assets/north/"+opt[1]+"_nor_gl.jpg")
		m.normal_scale=1.25
	# Authored roughness maps preserve chips and grain under grazing light.
	for pair in [["boards","weathered_brown_planks"],["block","old_stone_wall_02"]]:
		k.mats[pair[0]].roughness_texture=load("res://assets/north/"+pair[1]+"_Rough.jpg")
	var slate=k.mat("slate","north/rock_face_03",2.26)
	slate.roughness=.63
	k.mat("frost","north/snow_02",3.1)
	for i in range(1,w.NAMES.size()):
		if i in [12,14,15] or i>=19:continue
		k.region=i
		create(i,w.point(i)-Vector3.UP*.18)
		k.flush()

func create(i,p):
	match i:
		1:
			hangar(p+Vector3(48,0,33))
			lodge(p+Vector3(55,0,-7),-1.48,1)
			fence(p+Vector3(36,0,-32),0,5)
			fence(p+Vector3(51,0,-32),-PI/2.,4)
			fence(p+Vector3(36,0,-32),-PI/2.,2)
			road_sign(p+Vector3(28,0,-8),"马  场     12 m",-.83)
			for j in 9:
				k.at(p+Vector3(46+j*3.,0,-52))
				k.model("shrub_02",Vector3.ZERO,j,Vector3.ONE*1.02,150)
			beacon(i,p+Vector3(31,0,12),-1.8)
			return
		2:
			windmill(p+Vector3(-10,0,-14),.28,1.)
			windmill(p+Vector3(24,0,-23),-.3,.71)
			lodge(p+Vector3(11,0,-9),-.36,0)
			fence(p+Vector3(-23,0,1),.06,5)
			garden(p+Vector3(-8,0,16),.13)
			garden(p+Vector3(-23,0,8),-.17)
			garden(p+Vector3(13,0,13),.04)
		3:
			dish(p+Vector3(3,0,-17),.31,1.)
			dish(p+Vector3(-21,0,-7),.85,.46)
			lodge(p+Vector3(17,0,3),-1.58,2)
			radio(p+Vector3(-19,0,16),28.)
		4:
			lodge(p+Vector3(-9,0,-8),.36,2)
			lodge(p+Vector3(11,0,-8),-.46,1)
			lodge(p+Vector3(17,0,7),-1.8,0)
			fence(p+Vector3(-19,0,3),-.08,3)
			dock(p,74)
		5:
			lighthouse(p+Vector3(-8,0,-6),.49,1.)
			lodge(p+Vector3(11,0,-5),-.82,0)
			fence(p+Vector3(-18,0,19),0,12)
		6:
			for s in [-1,1]:
				for j in 5:
					lodge(p+Vector3(s*(14+abs(2-j)*2),0,j*13-26),-s*1.57+(.085*j-.2),posmod(j+s,3))
			chapel(p+Vector3(0,0,-33),-.04)
			for j in 6:
				k.at(p+Vector3(8*(-1 if j%2 else 1),0,(j/2-1)*19))
				k.model("street_lamp_01",Vector3.ZERO,0,Vector3.ONE*.95,167)
				lamps.append(k.lamp(Vector3(0,4.7,.73),"ffb057",.86,9.))
			k.model("burnt_car",Vector3(3,0,4),.44,Vector3.ONE,145.)
		7:
			windmill(p+Vector3(-17,0,-14),.71,.7)
			lodge(p+Vector3(5,0,-13),-.36,2)
			radio(p+Vector3(15,0,5),18)
			dock(p,81)
		8:
			lodge(p+Vector3(10,0,-8),-.83,1)
			lodge(p+Vector3(-12,0,0),1.43,0)
			garden(p+Vector3(-19,0,-15),.1)
			for j in 9:
				k.at(p+Vector3(11+(j%3)*5.,0,7+(j/3)*7.))
				k.model("tree_small_02",Vector3(0,0,0),j*.92,Vector3.ONE*1.22,296.)
				k.model("shrub_02",Vector3(1.2,.03,.67),j,Vector3.ONE*.69,85.)
		9:
			ruins(p+Vector3(0,0,-7),.18)
			keep(p+Vector3(-25,0,13),.23,.72)
			lodge(p+Vector3(17,0,9),-1.68,2)
		10:
			lodge(p+Vector3(-10,0,-9),.32,1)
			lodge(p+Vector3(18,0,-12),-.61,1)
			fence(p+Vector3(-24,0,18),0,6)
			for j in 5:lumber(p+Vector3(12+j*5,0,7),-.14+j*.14)
			k.at(p+Vector3(-16,0,5))
			k.model("old_military_compressor",Vector3.ZERO,.21,Vector3.ONE*1.35,127)
		11:
			lodge(p+Vector3(-12,0,-8),.67,0,true)
			lodge(p+Vector3(13,0,-17),-.52,2,true)
			chapel(p+Vector3(19,0,7),-1.51,true)
			fence(p+Vector3(-21,0,8),.06,5)
			radio(p+Vector3(-24,0,-15),25.)
		13:
			keep(p+Vector3(-13,0,-13),.72,1.34)
			dish(p+Vector3(14,0,3),.05,.5)
			radio(p+Vector3(0,0,-24),49)
			lodge(p+Vector3(-14,0,5),1.5,2,true)
		16:
			keep(p+Vector3(-13,0,-17),.25,1.02)
			keep(p+Vector3(15,0,-20),-.32,1.)
			ruins(p+Vector3(0,0,11),0)
			for j in 4:
				k.at(p+Vector3(j*5-8,0,-19))
				k.model("@cannon_01",Vector3.ZERO,.6,Vector3.ONE*1.7,158.)
			dock(p,150)
		17:
			lodge(p+Vector3(-5,0,-6),.26,2)
			fence(p+Vector3(-17,0,2),0,4)
			dock(p,76)
		18:
			lighthouse(p+Vector3(-8,0,-6),.71,.73)
			lodge(p+Vector3(10,0,-5),-.64,2)
			dock(p,137)
	beacon(i,p+Vector3(3.8,0,1),-.43)

func beam(a,b,size,color,mat="boards",shape="box",depth=0.):
	var dir=b-a
	if dir.length_squared()<.0001:return
	k.b((a+b)*.5,Vector3(size,dir.length(),depth if depth>0 else size),color,mat,shape,Quaternion(Vector3.UP,dir.normalized()).get_euler())

func bulk(p,size,color,material="boards",rot=Vector3.ZERO):
	k.b(p,size,color,material,"box",rot)
	k.solid(p,size,null,rot)

func footprint(p,r):
	no_grass.append([Vector2(p.x,p.z),r*r])

func ground_point(p):
	p.y=w.height(p.x,p.z)
	return p

func beacon(i,p,yaw):
	p=ground_point(p)
	k.at(p,yaw)
	beacons[i]=p
	footprint(p,2.2)
	k.b(Vector3(0,.01,0),Vector3(3,.15,1.47),"9b9287","wall")
	k.model("wooden_table_02",Vector3(-.18,.088,0),0,Vector3(1.29,1.,1.04))
	k.model("vintage_radio_transceiver",Vector3(0,.889,0),0,Vector3.ONE*1.23)
	k.model("@wooden_lantern_01",Vector3(-.82,.89,.08),.36,Vector3.ONE*.91)
	k.model("@wooden_military_crate",Vector3(1.58,.06,-.08),1.61,Vector3.ONE)
	k.model("portable_generator",Vector3(-.6,.065,-.98),.08,Vector3.ONE*1.19)
	k.solid(Vector3(0,.52,-.17),Vector3(2.92,1.04,1.3))
	k.b(Vector3(1.07,3.61,-.39),Vector3(.13,7.4,.13),"6b6460","rust","pipe")
	for j in 4:
		k.b(Vector3(1.07,5.9+.41*j,-.39),Vector3(1.9-j*.32,.055,.05),"9da5a5","steel")
		k.b(Vector3(1.07,2.45+j*.57,-.39),Vector3(.15,.18,.15),"ffb42b","base","pipe")
	for s in [-1,1]:
		beam(Vector3(1.07,5.54,-.39),Vector3(1.07+1.65*s,0,-1.83),.021,"766e62","steel")
	k.b(Vector3(-.05,2.48,-.45),Vector3(2.41,.71,.115),"4d514a","rust")
	k.b(Vector3(-.05,2.48,-.381),Vector3(2.33,.62,.032),"d6a13a","base")
	k.b(Vector3(-1.18,1.23,-.46),Vector3(.082,2.53,.09),"544c43","rust")
	k.label3(w.NAMES[i],Vector3(-.05,2.49,-.354),.282,"24251e",0,false)
	var led=k.part(root,k.frame*Vector3(1.07,7.4,-.39),Vector3(.21,.32,.21),k.uniform("ff793d",.12,.4,3.),"round")
	beacon_led[i]=led
	lamps.append(k.lamp(Vector3(-.78,1.1,.21),"ffb54f",1.44,4.))

func road_sign(p,txt,angle):
	k.at(ground_point(p),angle)
	k.b(Vector3(0,1.22,0),Vector3(.13,2.48,.15),"a4896c","boards")
	k.b(Vector3(0,2.15,0),Vector3(2.51,.49,.18),"b5987f","boards")
	k.label3(txt,Vector3(0,2.15,.102),.241,"eae2cb")

func fence(p,angle,n):
	k.at(p,angle)
	for j in range(n+1):
		var lift=.08*sin(j*7)
		k.b(Vector3(3*j,.635,0),Vector3(.21,1.45+lift,.215),"b69c79","boards","pipe")
		k.b(Vector3(3*j,1.29+lift*.5,0),Vector3(.23,.098,.237),"67615a","rust","pipe")
		if j==n:continue
		for h in [.48,1.08]:
			k.b(Vector3(j*3+1.5,h,.04),Vector3(2.95,.176,.106),"bc9673","boards","box",Vector3(.025,.0,.013*sin(j*3.14)))
		if j%3==2:
			k.model("shrub_02",Vector3(j*3,0,-.53),j,Vector3.ONE*.47,65)
	k.solid(Vector3(n*1.5,.58,.04),Vector3(n*3,1.16,.22))

func lumber(p,ang):
	k.at(p,ang)
	for i in 5:
		for j in 5-i:
			var pt=Vector3((j+.5*i-2)*.43,.24+i*.383,rng.randf_range(-.2,.2))
			k.b(pt,Vector3(.451,6.,.452),"9c8063","boards","pipe",Vector3(1.57,0,0))
			for s in [-1,1]:k.b(pt+Vector3(0,0,s*3.007),Vector3(.39,.02,.39),"e1c794","wood","pipe",Vector3(1.57,0,0))
	k.solid(Vector3(0,.87,0),Vector3(2.03,1.74,6))
	for s in [-1,1]:
		k.model("@dead_tree_trunk",Vector3(2*s,0,0),1.37,Vector3.ONE*1.38)
	k.model("@wooden_axe_02",Vector3(.22,.88,3.18),-.56,Vector3.ONE*1.35).rotate_object_local(Vector3.RIGHT,-.47)

func lodge(p,a,palette,snow=false,shop=false):
	p=ground_point(p)
	k.at(p,a)
	var guest=not shop and (k.region in range(1,19) or k.region in range(35,51))
	if guest:lodges.append({"tr":k.frame,"site":k.region})
	footprint(p,6.1)
	var paint=["efe2c5","bb886c","c7d2cc"][palette]
	var trim=["643c2e","413b36","355058"][palette]
	var tim="70513a"
	var cover=["78534a","5a5250","4c5c60"][palette]
	var walls="stucco" if palette!=1 else "boards"
	# Foundations sunk into the site. The vestibule and door stay open.
	bulk(Vector3(0,-.756,0),Vector3(8.64,1.79,6.62),"a7a093","block")
	k.b(Vector3(0,.152,0),Vector3(8.31,.06,6.52),"bea784","boards")
	k.occlude(Vector3(0,1.81,-3.15),Vector3(8.29,3.31,.31))
	k.occlude(Vector3(0,3.04,3.12),Vector3(8.31,.68,.295))
	bulk(Vector3(0,1.81,-3.15),Vector3(8.33,3.33,.34),paint,walls)
	bulk(Vector3(0,3.04,3.12),Vector3(8.38,.76,.32),paint,walls)
	for s in [-1,1]:
		k.occlude(Vector3(s*4,1.82,0),Vector3(.30,3.308,6.29))
		k.occlude(Vector3(s*2.52,.55,3.12),Vector3(3.29,.82,.286))
		bulk(Vector3(s*4,1.82,0),Vector3(.34,3.33,6.33),paint,walls)
		if shop or guest:
			bulk(Vector3(s*2.52,.55,3.12),Vector3(3.34,.86,.31),paint,walls)
			for x in [1.17,3.87]:
				bulk(Vector3(s*x,1.81,3.12),Vector3(.65,1.68,.31),paint,walls)
			k.solid(Vector3(s*2.52,1.81,3.12),Vector3(2.08,1.67,.084))
			k.b(Vector3(s*2.52,2.585,3.12),Vector3(2.08,.17,.32),trim,"wood")
		else:
			bulk(Vector3(s*2.52,1.415,3.12),Vector3(3.34,2.55,.31),paint,walls)
		for z in [-3.15,3.16]:k.b(Vector3(4.04*s,1.89,z),Vector3(.31,3.67,.34),tim,"boards")
		for j in 8:k.b(Vector3(3.83*s,.5+j*.41,0),Vector3(.08,.034,6.3),trim,"wood")
		k.b(Vector3(s*.83,1.36,3.13),Vector3(.18,2.52,.41),tim,"boards")
		if not shop and not guest:
			k.b(Vector3(s*2.46,1.752,3.297),Vector3(1.71,1.54,.135),trim,"wood")
			k.b(Vector3(s*2.46,1.75,3.38),Vector3(1.52,1.39,.067),"26383c","glass")
		for off in ([] if shop or guest else [-.42,0,.42]):
			k.b(Vector3(s*2.46+off,1.75,3.424),Vector3(.04,1.42,.037),"ab9377","wood")
		for h in ([] if shop or guest else [1.35,1.93,2.39]):
			k.b(Vector3(s*2.46,h,3.426),Vector3(1.53,.045,.04),"ae937a","wood")
		k.b(Vector3(s*2.46,.941,3.362),Vector3(1.94,.12,.42),"b9aa98","wall")
		for sign in [-1,1]:
			k.b(Vector3(s*2.46+sign*1.14,1.765,3.316),Vector3(.541,1.531,.096),trim,"boards")
			for j in 3:k.b(Vector3(s*2.46+sign*1.14,1.135+j*.61,3.38),Vector3(.585,.069,.043),"4a4340","steel")
		for z in [-3.14,3.14]:
			beam(Vector3(0,5.72,z),Vector3(4.08*s,3.3,z),.19,tim)
		var tilt=Vector3(0,0,-s*.54)
		var roof_pos=Vector3(s*2.308,4.433,0)
		k.occlude(roof_pos,Vector3(5.53,.197,7.76),tilt)
		bulk(roof_pos,Vector3(5.59,.253,7.79),cover,"slate",tilt)
		for j in range(-8,9):
			k.b(roof_pos+Vector3(0,.144,j*.48),Vector3(5.57,.06,.077),trim,"wood","box",tilt)
		if snow:k.b(roof_pos+Vector3(0,.223,0),Vector3(5.72,.171,7.88),"d7e5f0","frost","box",tilt)
		k.b(Vector3(4.641*s,2.975,0),Vector3(.16,.184,7.92),tim,"boards")
		k.b(Vector3(4.22*s,1.503,-2.65),Vector3(.14,3.06,.14),"715447","rust","pipe")
		for j in 4:k.b(Vector3(s*4.21,.813+j*.696,-3.078),Vector3(.53,.33,.65),"beb59e","block")
	for s in [-1,1]:
		for j in 16:
			k.b(Vector3(0,3.52+j*.143,s*3.135),Vector3(7.59-j*.464,.152,.218),"b48c65","boards")
		k.b(Vector3(0,3.427,s*3.167),Vector3(8.77,.237,.336),tim,"boards")
		k.b(Vector3(0,4.371,s*3.235),Vector3(1.08,1.066,.108),tim,"boards")
		k.b(Vector3(0,4.416,s*3.301),Vector3(.842,.798,.037),"3d4546","glass")
		for x in [-.23,0,.23]:
			k.b(Vector3(x,4.42,s*3.338),Vector3(.041,.83,.065),"b69c79","boards")
	for z in [-2.8,-1.53,-.3,1.1,2.71]:
		k.b(Vector3(0,3.4,z),Vector3(8.49,.23,.21),tim,"boards")
		for s in [-1,1]:beam(Vector3(3.93*s,3.41,z),Vector3(2.6*s,4.08,z),.125,tim)
	k.b(Vector3(0,5.918,0),Vector3(.3,7.97,.314),trim,"slate","round",Vector3(PI*.5,0,0))
	k.b(Vector3(-2.67,3.46,-1.68),Vector3(.87,6.77,.84),"a99d8e","brick")
	k.b(Vector3(-2.67,6.65,-1.68),Vector3(1.08,.245,1.02),"afa294","block")
	k.b(Vector3(-2.67,6.95,-1.68),Vector3(.71,.56,.71),"5b5b57","rust","round")
	k.b(Vector3(-2.67,7.23,-1.68),Vector3(.93,.18,.91),"695950","rust","cone")
	if shop:
		# Shops have their own furniture, doors, lighting and stove connections.
		k.b(Vector3(.0,2.92,3.69),Vector3(2.56,.13,1.36),"6b4832","boards","box",Vector3(.18,0,0))
		k.b(Vector3(.0,3.03,3.71),Vector3(2.6,.10,1.4),"dce6f1","frost","box",Vector3(.18,0,0))
		for side in [-1,1]:
			beam(Vector3(1.11*side,2.15,3.25),Vector3(1.11*side,2.79,4.04),.095,tim)
		return
	if not guest:k.model("@barrel_stove",Vector3(-2.64,.18,-1.01),-.4,Vector3.ONE*1.37)
	k.model("vintage_day_bed",Vector3(2.49,.184,-1.61),.11,Vector3.ONE*1.11)
	k.model("wooden_table_02",Vector3(2.34,.18,1.46),0,Vector3.ONE*1.14)
	k.model("@wooden_lantern_01",Vector3(2.85,1.09,1.38),.15,Vector3.ONE*.81)
	k.model("+dining_chair_02" if guest else "plastic_monobloc_chair_01",Vector3(1.43,.18,.51),.913 if guest else -.71,Vector3.ONE)
	k.model("@wooden_military_crate",Vector3(-2.9,.18,1.68),.32,Vector3.ONE)
	k.model("@wooden_barrels_01",Vector3(4.61,.03,.83),.31,Vector3.ONE*.82)
	k.model("shrub_02",Vector3(-3.89,0,3.95),a,Vector3.ONE*.69,73)
	k.model("industrial_wall_lamp",Vector3(.0,2.973,3.42),0,Vector3.ONE,62)
	k.solid(Vector3(-2.62,1,-1.45),Vector3(.92,1.65,1.51))
	k.solid(Vector3(2.43,.6,1.46),Vector3(1.82,.9,.9))
	k.solid(Vector3(2.46,.52,-1.61),Vector3(2.06,.8,1.07))
	lamps.append(k.lamp(Vector3(.0,2.68,3.78),"ffbb72",.64,6.8))
	lamps.append(k.lamp(Vector3(2.54,1.69,1.3),"ffbc6e",2.,6.3))
	k.b(Vector3(.12,2.7,3.71),Vector3(2.28,.115,1.61),"815644","boards","box",Vector3(.19,0,0))
	for s in [-1,1]:
		k.b(Vector3(s,1.38,4.21),Vector3(.116,2.56,.13),tim,"boards")
		beam(Vector3(s,2.57,4.21),Vector3(s,2.174,3.26),.104,tim)


func hangar(p):
	# Curved steel ribs over a drive-through aircraft shelter, opening west.
	k.at(p,-PI*.5)
	footprint(p,18.)
	var wall="738286"
	var rib="4c5152"
	var r=11.
	var zlen=24.
	bulk(Vector3(0,-.334,0),Vector3(23.1,.814,26.),"9b998e","walk")
	for s in [-1,1]:
		bulk(Vector3(s*r,2.42,0),Vector3(.38,4.96,zlen),wall,"rust")
		bulk(Vector3(s*r,.78,0),Vector3(.55,1.69,zlen+.29),"998b7d","wall")
		k.b(Vector3(s*r,3.92,0),Vector3(.5,.68,zlen+.34),"b75329","rust")
		for j in range(-12,13):
			k.b(Vector3(s*10.78,2.52,j),Vector3(.14,5.07,.154),rib,"steel")
			k.b(Vector3(s*11.21,2.43,j),Vector3(.17,5.19,.153),rib,"steel")
		for j in 4:beam(Vector3(s*10.55,4.6,-12+j*6),Vector3(s*10.55,.4,-6+j*6),.105,"716255","rust")
		k.b(Vector3(s*10.,2.43,12.),Vector3(1.9,5.08,.38),"a6a298","tiles")
		k.b(Vector3(s*9.28,2.5,12.23),Vector3(.47,4.79,.093),"ed9d3a","rust")
		for j in 9:k.b(Vector3(s*9.28,.52+j*.51,12.297),Vector3(.47,.21,.062),"45382e","steel","box",Vector3(0,0,.34))
		for j in 4:k.model("@wooden_military_crate",Vector3(8.92*s,.076,6.-j*3.08),s*1.44,Vector3.ONE*1.52,119)
		for j in 3:k.model("steel_frame_shelves_01",Vector3(s*9.86,.08,-8.02+j*2.3),-s*PI*.5,Vector3.ONE*.125)
	bulk(Vector3(0,2.49,-12),Vector3(22,5.1,.35),wall,"wall")
	for j in 23:
		var a0=PI*j/23.
		var a1=PI*(j+1)/23.
		var a=Vector3(cos(a0)*r,4.9+sin(a0)*5.28,0.)
		var b=Vector3(cos(a1)*r,4.9+sin(a1)*5.28,0.)
		beam(a,b,.21,"999c90","rust","box",24.2)
		for z in [-12.11,-8,-4,0,4,8,12.11]:
			beam(a+Vector3(0,0,z),b+Vector3(0,0,z),.385,rib,"steel")
		if j%2==0:k.b(a,Vector3(.146,.14,24.42),"695a52","steel")
		var h=maxf(.1,(a.y+b.y)*.5-4.93)
		for s in [-1,1]:
			k.b(Vector3((a.x+b.x)*.5,4.9+h*.5,s*12),Vector3(absf(a.x-b.x)+.032,h,.18),"8e9790","tiles")
	k.b(Vector3(0,5.08,12.21),Vector3(22.51,.42,.43),"655e56","steel")
	k.b(Vector3(0,7.24,12.23),Vector3(13.78,2.52,.17),"2d5052","base")
	k.b(Vector3(0,6.06,12.33),Vector3(13.8,.16,.09),"df9a35","base")
	k.label3("松 风 航 站    /    0 9",Vector3(0,7.64,12.357),1.01,"f2e7cc",0,false)
	k.label3("S O N G F E N G     /     A I R    R E S C U E",Vector3(0,6.51,12.361),.347,"f6c277")
	for z in [-9.,-4.,1.,6.]:
		for s in [-1,1]:
			beam(Vector3(s*3,9.8,z),Vector3(s*3,7.4,z),.043,"373b35","steel")
			k.b(Vector3(s*3,7.41,z),Vector3(.49,.27,1.91),"393a34","steel")
			k.b(Vector3(s*3,7.27,z),Vector3(.41,.061,1.84),"fff2c3","glow")
	for s in [-1,1]:
		lamps.append(k.lamp(Vector3(0,6.25,s*6.),"ffedca",2.,11.))
		k.b(Vector3(s*6,.087,.95),Vector3(.116,.007,22.),"efa73e","base")
		k.b(Vector3(s*5,.087,11.91),Vector3(9.88,.007,.124),"efa73e","base")
	for j in 9:
		k.model("old_tyre",Vector3(7.31,.118+(j%3)*.28,-8+(j/3)*1.41),j*.23,Vector3.ONE*1.24)
	k.model("old_military_compressor",Vector3(-4,.08,-9),-.09,Vector3.ONE*2.)
	k.model("portable_generator",Vector3(7,.08,9),.37,Vector3.ONE*1.77)
	k.model("wooden_picnic_table",Vector3(5,.08,-9.6),.4,Vector3.ONE*1.36)
	k.model("covered_car",Vector3(-5,.08,-4),-.07,Vector3.ONE)
	for s in [-1,1]:
		for j in 3:k.model("concrete_road_barrier",Vector3(s*11,0,15+j*3),PI*.5,Vector3.ONE,170)
		k.model("street_lamp_01",Vector3(s*10.7,0,14),-.5,Vector3.ONE,210)
	radio(p+Vector3(9.,0,-17),26.)

func garden(p,a):
	k.at(ground_point(p),a)
	footprint(p,8.)
	for i in 10:k.b(Vector3(i*1.13-5.2,.035,0),Vector3(.99,.16,13.),"78664e","moss","ball")
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 1490:
		var stem=Vector3(randf_range(-.31,.31)+1.13*(j%10)-5.2,.052,rng.randf_range(-6.3,6.3))
		var size=rng.randf_range(.61,1.08)
		var tip=stem+Vector3(rng.randf_range(-.13,.16),size,rng.randf_range(.02,.25))
		var v=Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(0,6.28))*.033
		var tint=Color("b2853d").lerp(Color("f4d878"),rng.randf())
		for pt in [stem-v,stem+v,tip,tip+v*1.4,tip-v*1.4,tip+Vector3.UP*.23]:
			st.set_normal(Vector3.UP)
			st.set_color((tint if pt.y>.36 else Color("636932")).srgb_to_linear())
			st.add_vertex(pt)
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	st.set_material(mat)
	var patch=MeshInstance3D.new()
	patch.mesh=st.commit()
	patch.transform=k.frame
	patch.visibility_range_end=233
	root.add_child(patch)

func windmill(p,a,s):
	k.at(ground_point(p),a)
	footprint(p,6.3)
	var n=16
	for j in n:
		var r=s*(4.8-.109*j)
		k.b(Vector3(0,s*(j+.36),0),Vector3(r*2,s*1.18,r*2),"c7bb9e" if j>3 else "8b8479","block","round")
		if j in [3,8,14]:k.b(Vector3(0,s*(j+.9),0),Vector3(2*r+.57,s*.334,2*r+.57),"674133","boards","round")
		if j in [5,10]:
			for side in 5:
				var ang=side*TAU/5.
				var offset=Vector3(0,s*(j+.45),r).rotated(Vector3.UP,ang)
				k.b(offset,Vector3(1.1,1.3,.09)*s,"513b2b","boards","box",Vector3(0,ang,0))
				k.b(offset+Vector3(0,0,.058).rotated(Vector3.UP,ang),Vector3(.914,1.1,.07)*s,"28353a","glass","box",Vector3(0,ang,0))
	for j in 6:
		k.solid(Vector3(0,7.9,0)*s,Vector3(3.61,16.,6.52)*s,null,Vector3(0,PI*j/6.,0))
	k.b(Vector3(0,18.22,0)*s,Vector3(8.22,5.2,8.22)*s,"8e493f","slate","cone")
	k.b(Vector3(0,21.13,0)*s,Vector3(.55,.8,.55)*s,"cb984a","steel","ball")
	k.model("@large_castle_door",Vector3(0,.02,4.77)*s,0,Vector3.ONE*1.28*s,186.)
	k.model("@wooden_barrels_01",Vector3(-2,0,4.86)*s,0,Vector3.ONE*s,174.)
	var pivot=Node3D.new()
	root.add_child(pivot)
	pivot.transform=k.frame*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),Vector3(0,14.3,5.77)*s)
	var wood=k.uniform("553623")
	var cloth=k.uniform("ebd7a6",0,.92)
	var rope=k.uniform("775744")
	for j in 4:
		var arm=Node3D.new()
		pivot.add_child(arm)
		arm.rotation.z=j*PI*.5
		k.part(arm,Vector3(0,5.86,0),Vector3(.27,12.46,.23),wood)
		k.part(arm,Vector3(1.71,7.71,0),Vector3(.105,8.9,.104),wood)
		k.part(arm,Vector3(.89,7.71,.071),Vector3(1.66,8.75,.034),cloth)
		for l in 12:
			k.part(arm,Vector3(.678,3.2+l*.809,.118),Vector3(2.41,.075,.085),rope)
			if l%4==1:k.part(arm,Vector3(.871,3.63+l*.809,.116),Vector3(1.62,.17,.041),k.uniform("b45138"))
	k.part(pivot,Vector3.ZERO,Vector3(1.26,1.41,1.26),wood,"round",Vector3(1.57,0,0))
	k.part(pivot,Vector3(0,0,.71),Vector3(.48,.25,.48),k.uniform("a38f77",.63,.5),"round",Vector3(1.57,0,0))
	k.b(Vector3(0,14.3,4.01)*s,Vector3(.77,3.74,.77)*s,"625247","rust","round",Vector3(1.57,0,0))
	blades.append([pivot,s])

func radio(p,height):
	k.at(ground_point(p))
	var rungs=roundi(height/3.)
	var step=height/rungs
	var base=.052*height
	for j in rungs:
		var a=base*(1.-.84*j/rungs)
		var b=base*(1.-.84*(j+1)/rungs)
		var paint="ac3823" if j%4<2 else "e7dcc3"
		for face in 3:
			var dir=Vector3.FORWARD.rotated(Vector3.UP,TAU*face/3.)
			var d2=Vector3.FORWARD.rotated(Vector3.UP,TAU*(face+1)/3.)
			var v=Vector3.UP*j*step
			beam(v+dir*a,v+dir*b+Vector3.UP*step,.14,paint,"rust","pipe")
			beam(v+dir*a,v+d2*b+Vector3.UP*step,.084,paint,"rust","pipe")
			beam(v+dir*b+Vector3.UP*step,v+d2*a,.074,paint,"steel","pipe")
			beam(v+dir*a,v+d2*a,.096,paint,"rust","pipe")
	for j in 3:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,TAU*j/3.)
		beam(dir*base*3.7,Vector3.UP*height*.72,.033,"595757","steel","pipe")
		k.b(dir*.51+Vector3.UP*(height-3.74+j*.64),Vector3(.37,2.86,.18),"eee4d7","base","box",Vector3(0,TAU*j/3.,0))
	k.b(Vector3.UP*(height+.37),Vector3(.78,1.02,.78),"ff4224","glow","pipe")
	k.model("portable_generator",Vector3(2.,0,1.),.4,Vector3.ONE*1.4)

func dish(p,a,s):
	k.at(ground_point(p),a)
	footprint(p,6.)
	k.b(Vector3.UP*2.55*s,Vector3(10.4,5.57,10.4)*s,"918f86","tiles","round")
	k.solid(Vector3.UP*2.56*s,Vector3(8.6,5.5,8.6)*s)
	k.b(Vector3.UP*5.43*s,Vector3(11.7,.731,11.7)*s,"807c71","wall","round")
	for i in [-1,1]:
		for j in [-1,1]:
			beam(Vector3(4.1*i,5.5,3*j)*s,Vector3(1.87*i,13.4,0)*s,1.22*s,"a2a6a0","steel")
		beam(Vector3(4.1*i,8.,2.4)*s,Vector3(-2.4*i,11.,0)*s,.61*s,"72695b","rust")
	k.b(Vector3.UP*13.25*s,Vector3(4.,10.,4.)*s,"696867","steel","round",Vector3(0,0,PI*.5))
	var basis=k.frame
	k.frame=basis*Transform3D(Basis(Vector3.RIGHT,.74).scaled(Vector3.ONE*s),Vector3.UP*14.*s)
	# Concentric rings of the segmented parabolic reflector.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 40:
		var f=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/40.)
		var n=Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/40.)
		for i in 9:
			var r=1.36*i
			var a1=f*r+Vector3.UP*r*r*.024
			var a2=n*r+Vector3.UP*r*r*.024
			r+=1.36
			var b1=f*r+Vector3.UP*r*r*.024
			var b2=n*r+Vector3.UP*r*r*.024
			for pt in [a1,b2,b1,a1,a2,b2]:
				st.set_uv(Vector2(pt.x,pt.z)*.25)
				st.set_color(Color("d7dbd9" if (i+j)%3 else "a8aca9"))
				st.set_normal(Vector3(-pt.x*.048,1,-pt.z*.048).normalized())
				st.add_vertex(pt)
			if j%2==0:beam(a1+Vector3.DOWN*.24,b1+Vector3.DOWN*.24,.31,"aeb4af","steel")
			if i in [5,8]:beam(b1,b2,.17,"aeb7b6","steel")
		if j%10==0:beam(f*11.+Vector3.UP*3.,Vector3.UP*12.6,.174,"98978d","rust","pipe")
	var obj=MeshInstance3D.new()
	var mat=k.mats.tiles.duplicate()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	obj.mesh=st.commit()
	root.add_child(obj)
	obj.transform=k.frame
	k.b(Vector3.UP*12.6,Vector3(2.,1.8,2.),"5c605d","rust","round")
	k.b(Vector3.UP*13.51,Vector3(1.81,.17,1.81),"ff6736","glow","round")
	k.frame=basis


func lighthouse(p,a,s):
	k.at(ground_point(p),a)
	footprint(p,6.7)
	for j in 35:
		var r=(5.44-j*.067)*s
		var red=j in range(9,14) or j in range(23,28)
		k.b(Vector3.UP*(j+.34)*s,Vector3(2*r,s*1.21,2*r),"a73820" if red else ("77736c" if j<4 else "fff7e8"),"block" if j<4 else "stucco","round")
		if j%6==4:
			var ang=j*.61
			var pt=Vector3(0,(j+.46)*s,r).rotated(Vector3.UP,ang)
			k.b(pt,Vector3(1.1,1.51,.11)*s,"494440","wood","box",Vector3(0,ang,0))
			k.b(pt+Vector3(0,0,.064).rotated(Vector3.UP,ang),Vector3(.85,1.21,.065)*s,"223742","glass","box",Vector3(0,ang,0))
	for i in 12:
		k.solid(Vector3.UP*14.*s,Vector3(2.,28.,9.45)*s,null,Vector3(0,i*PI/12.,0))
	k.b(Vector3.UP*34.91*s,Vector3(9.71,.64,9.71)*s,"514b44","rust","round")
	k.b(Vector3.UP*37.52*s,Vector3(5.7,4.91,5.7)*s,"ffdb95","glow","round")
	k.b(Vector3.UP*41.74*s,Vector3(7.42,3.8,7.42)*s,"b1402e","rust","cone")
	k.b(Vector3.UP*40.01*s,Vector3(7.69,.51,7.69)*s,"713327","rust","round")
	for j in 20:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/20.)
		var next=Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/20.)
		k.b((dir*2.86+Vector3.UP*37.52)*s,Vector3(.182,5.,.182)*s,"554f46","steel")
		k.b((dir*4.52+Vector3.UP*35.71)*s,Vector3(.118,1.27,.118)*s,"544d49","rust")
		for h in [35.66,36.32]:beam((dir*4.52+Vector3.UP*h)*s,(next*4.52+Vector3.UP*h)*s,.121,"635951","steel","pipe")
	k.model("@large_castle_door",Vector3(0,0,5.47)*s,0,Vector3.ONE*1.32*s,138.)
	var pivot=Node3D.new()
	root.add_child(pivot)
	pivot.position=p+Vector3.UP*37.52*s
	var light=SpotLight3D.new()
	pivot.add_child(light)
	light.spot_angle=12.
	light.light_color=Color("ffe7aa")
	light.light_energy=9.6
	light.spot_range=147
	light.rotation.x=-.28
	var beam_node=k.part(pivot,Vector3(0,-15,-76),Vector3(21,148,21),k.uniform("fbe39914",0,.6,.0,true),"cone",Vector3(1.76,0,0))
	beam_node.cast_shadow=0
	shafts.append(pivot)

func chapel(p,a,snow=false):
	lodge(p,a,0,snow)
	k.at(p,a)
	var x=3.7
	var z=-2.13
	bulk(Vector3(x,4.91,z),Vector3(4.2,10.32,4.2),"d8cfc2","block")
	for i in 4:
		var off=Vector3(1.81,11.49,1.81).rotated(Vector3.UP,PI*.5*i)
		k.b(Vector3(x,0,z)+off,Vector3(.54,3.12,.54),"ada899","block")
		beam(Vector3(x,0,z)+off,Vector3(x,0,z)+Vector3(-off.x,11.49,off.z),.124,"6c5545")
	k.b(Vector3(x,11.27,z),Vector3(1.86,1.79,1.86),"ba975d","steel","cone")
	k.b(Vector3(x,10.53,z),Vector3(1.95,.16,1.95),"bda068","steel","round")
	k.b(Vector3(x,13.05,z),Vector3(4.86,.42,4.86),"554f43","boards")
	k.b(Vector3(x,17.23,z),Vector3(6.02,8.55,6.02),"545c5c","slate","cone")
	k.b(Vector3(x,21.86,z),Vector3(.24,2.1,.24),"cfac6f","steel","pipe")
	k.b(Vector3(x,22.45,z),Vector3(1.37,.21,.21),"cfac6f","steel")
	k.b(Vector3(x,7.08,z+2.18),Vector3(2.52,.32,2.52),"423838","boards","round",Vector3(1.57,0,0))
	k.b(Vector3(x,7.08,z+2.38),Vector3(2.3,.09,2.3),"e8d8af","wall","round",Vector3(1.57,0,0))
	for h in 12:
		k.b(Vector3(x,7.08,z+2.44)+Vector3.UP.rotated(Vector3.BACK,h*PI/6.)*.96,Vector3(.058,.27,.062),"322f26","steel","box",Vector3(0,0,h*PI/6.))
	for s in [-1,1]:
		beam(Vector3(x,7.08,z+2.49),Vector3(x+.71*s,7.64,z+2.49),.084,"463731","steel")

func keep(p,a,s):
	k.at(ground_point(p),a)
	footprint(p,9.)
	for j in 5:
		k.b(Vector3.UP*s*(j*4.+1.83),Vector3(15.1,4.21,15.1)*s,"b5b4a2","block","round")
		k.b(Vector3.UP*s*(j*4.+3.58),Vector3(15.8,.32,15.8)*s,"898575","moss","round")
	for j in 20:
		var a0=j*TAU/20.
		var dir=Vector3.FORWARD.rotated(Vector3.UP,a0)
		if j%7!=0:
			k.b((dir*7.18+Vector3.UP*20.67)*s,Vector3(1.44,2.07,1.33)*s,"afa689","block","box",Vector3(0,a0,0))
		k.b((dir*7.41+Vector3.UP*18.32)*s,Vector3(.66,2.81,1.09)*s,"91907c","moss","box",Vector3(.21,a0,0))
		if j%2==0:
			k.b((dir*7.53+Vector3.UP*13.74)*s,Vector3(.47,2.84,.22)*s,"25272a","base","box",Vector3(0,a0,0))
			k.b((dir*7.54+Vector3.UP*13.74)*s,Vector3(1.52,.54,.23)*s,"28282a","base","box",Vector3(0,a0,0))
	for j in 7:k.solid(Vector3.UP*10*s,Vector3(3.4,20.,14.83)*s,null,Vector3(0,PI*j/7.,0))
	k.model("@large_castle_door",Vector3(0,.07,7.51)*s,0,Vector3.ONE*1.72*s,247)
	for j in 5:
		var q=Vector3(0,-.12,8.65).rotated(Vector3.UP,1.62*j+.79)*s
		k.model("@rock_moss_set_01",q,j*1.5,Vector3.ONE*rng.randf_range(.42,1.3),312)

func ruins(p,a):
	k.at(p,a)
	var columns=[-36,-24,-12,0,12,24,36]
	for j in 7:
		var x=columns[j]+6
		var h=9.35 if j not in [0,6] else (5.2 if j==0 else 7.31)
		bulk(Vector3(x,h*.5-.7,0),Vector3(3.6,h+1.4,4.63),"b4ad9c","moss")
		for off in [-.1,1.15,h-1.34,h-.73,h]:
			k.b(Vector3(x,off,0),Vector3(4.33,.43,5.12),"bdb39b","block")
		k.model("@rock_moss_set_01",Vector3(x,0,2.2),.73*j,Vector3.ONE*.75,226.)
		if j in [0,6]:continue
		var castellan=x+6
		var count=17 if j!=5 else 7
		for l in count:
			var phi=PI*(l+.5)/17.
			var dir=Vector3(-cos(phi),sin(phi),0)
			k.b(Vector3(castellan,9.36,0)+dir*5.21,Vector3(2.32,1.039,4.68),"b6b3a5" if l%3 else "88887f","block","box",Vector3(0,0,-phi))
			k.b(Vector3(castellan,9.36,0)+dir*6.28,Vector3(.43,1.235,4.96),"958b79","moss","box",Vector3(0,0,-phi))
		if j<5:
			k.b(Vector3(castellan,16.05,0),Vector3(12.1,1.62,4.56),"afa695","block")
			k.b(Vector3(castellan,16.81,0),Vector3(12.1,.53,4.99),"988d79","moss")
			for s in [-1,1]:
				k.b(Vector3(castellan,17.38,2.11*s),Vector3(12.,.83,.53),"827c6d","moss")
				for j2 in 4:k.b(Vector3(castellan+3.1*j2-4.52,17.74,2.11*s),Vector3(1.25,.66,.74),"9a9787","block")
	for j in 21:
		var x=rng.randf_range(-39,39)
		var z=7 if j%2 else -5
		if absf(x)<3:continue
		k.model("@boulder_01",Vector3(x,-.16,z+rng.randf_range(-1,1)),rng.randf_range(0,TAU),Vector3.ONE*rng.randf_range(.46,1.1),164).rotate_object_local(Vector3.RIGHT,rng.randf_range(-.28,.3))

func dock(p,extent):
	# A continuous footway following the bank, easing into a level landing stage.
	var origin=p+Vector3(0,0,extent)
	var start=extent-26.
	while start>8 and w.height(p.x,p.z+start)<-6.78:start-=1.
	var deck=-6.4
	start=maxf(7.,start-2.)
	var a=Vector3(p.x,w.height(p.x,p.z+start)+.036,p.z+start)
	var b=Vector3(p.x,deck,p.z+minf(start+12.,extent-9.))
	k.at()
	var n=ceili((a.distance_to(b))/.33)
	var ang=-atan2(b.y-a.y,b.z-a.z)
	for i in n:
		var center=a.lerp(b,(i+.5)/n)
		k.b(center,Vector3(4.,.151,a.distance_to(b)/n-.012),"bda282","boards","box",Vector3(ang,0,0))
	k.solid((a+b)*.5,Vector3(4.,.154,a.distance_to(b)),null,Vector3(ang,0,0))
	var len_d=origin.z+6.-b.z
	quay_posts.append(Vector4(b.x,b.z,origin.z,(ceili(len_d/3.)-1)*3.))
	n=ceili(len_d/.323)
	for i in n:
		var center=b+Vector3(0.,rng.randf_range(-.013,.013),len_d*(i+.5)/n)
		k.b(center,Vector3(4.+rng.randf_range(.0,.068),.15,len_d/n-.013),"c9ab8a","boards")
	k.solid(b+Vector3.BACK*len_d*.5,Vector3(4.,.145,len_d))
	for s in [-1,1]:
		for l in [-1,1]:
			k.b(b+Vector3(1.45*s+.26*l,-.254,len_d*.5),Vector3(.271,.38,len_d),"8e765f","boards")
		var prior=null
		for i in ceili(len_d/3.):
			var pos=b+Vector3(1.794*s,0,i*3.)
			if s==1 and absf(pos.z-origin.z)<4.6:
				prior=null
				continue
			# Wet piles, the old tide line and tarred rope dipping between posts.
			k.b(pos+Vector3.DOWN*1.63,Vector3(.408,1.24,.411),"394940","boards","pipe")
			k.b(pos+Vector3.DOWN*.98,Vector3(.402,.22,.407),"6b6c52","boards","pipe")
			if prior!=null:
				var from=prior+Vector3.UP*.48
				for j in range(1,7):
					var t=j/6.
					var to=prior.lerp(pos,t)+Vector3.UP*(.48-.84*t*(1.-t))
					beam(from,to,.053,"ae9567","boards","pipe")
					from=to
			prior=pos
			k.b(pos+Vector3.DOWN*5.8,Vector3(.385,13.1,.389),"887360","boards","pipe")
			for h in [.34,.577]:k.b(pos+Vector3.UP*h,Vector3(.42,.105,.42),"5a5047","rust","round")
			if i%4==2:
				k.model("@wooden_lantern_01",pos+Vector3.UP*.75,.1,Vector3.ONE*1.2,151.)
				lamps.append(k.lamp(pos+Vector3.UP,"ffb95b",1.6,6.3))
	k.model("@wooden_barrels_01",Vector3(origin.x-.24,deck+.076,origin.z+2.71),.6,Vector3.ONE*.88,139)
	k.model("@wooden_military_crate",b+Vector3(-.8,.1,4.21),-.097,Vector3.ONE,111)
	k.at(ground_point(p+Vector3(-2.14,0,15.)))
	k.b(Vector3.UP*.99,Vector3(.18,2.17,.18),"966e50","boards")
	k.b(Vector3.UP*1.91,Vector3(2.86,.62,.18),"4d6063","boards")
	k.label3("渡 口     ▼    %d m"%int(extent-15),Vector3(0,1.91,-.101),.277,"ffe4b2",PI)
	k.at()

func campfire(p):
	var obj=Node3D.new()
	root.add_child(obj)
	obj.position=p
	for j in 10:
		var off=Vector3(.634,-.048,0).rotated(Vector3.UP,j*TAU/10.)
		k.model("@boulder_01",off,j*.54,Vector3.ONE*.219,126,obj)
	for j in 5:
		var off=Vector3(.226,.182+j*.051,0).rotated(Vector3.UP,j*TAU/5.)
		k.model("@dead_tree_trunk",off,PI*.4*j+1.42,Vector3.ONE*.35,115,obj)
	var flame=k.part(obj,Vector3.UP*.54,Vector3(.92,1.19,.88),g.burn_material(),"ball")
	flame.cast_shadow=0
	var lamp=OmniLight3D.new()
	obj.add_child(lamp)
	lamp.name="Glow"
	lamp.position=Vector3.UP*1.01
	lamp.omni_range=10.
	lamp.light_color=Color("ff8439")
	lamp.light_energy=5.6
	k.model("@wooden_axe_02",Vector3(1.01,.32,.43),.0,Vector3.ONE*1.41,84,obj).rotation.z=-.51
	k.model("@wooden_military_crate",Vector3(1.68,0,.44),.6,Vector3.ONE*1.2,127,obj)
	k.model("@wooden_lantern_01",Vector3(1.78,.56,.45),0,Vector3.ONE,97,obj)
	k.model("@dead_tree_trunk",Vector3(0,.016,-1.49),-.25,Vector3.ONE*1.57,84,obj)
	for s in [-1,1]:
		var fabric=k.mats.boards.duplicate()
		fabric.vertex_color_use_as_albedo=false
		fabric.albedo_color=Color("b38b57")
		k.part(obj,Vector3(-2.+.61*s,.761,-.46),Vector3(2.029,.04,3.22),fabric,"box",Vector3(0,0,-s*.931))
		k.part(obj,Vector3(-2,1.597,-.36+1.65*s),Vector3(.088,1.066,.08),"7c6648","pipe")
		k.part(obj,Vector3(-2,.89,-.36+1.65*s),Vector3(.092,1.87,.09),"917551","pipe")
	return obj

func step(dt):
	# Quantise to eight-bit albedo, avoiding redundant material uploads.
	var wet=roundi(w.weather.wet*255.)
	if wet!=dampness:
		dampness=wet
		var rain=wet/255.
		var wood=k.mats.boards
		wood.albedo_color=Color.WHITE.lerp(Color("a9b1ba"),rain)
		wood.roughness=lerpf(.93,.38,rain)
		wood.metallic_specular=lerpf(.33,.68,rain)
		k.mats.block.roughness=lerpf(.94,.56,rain)
	elapsed+=dt
	for d in blades:d[0].rotation.z+=dt*.333/d[1]
	for d in shafts:
		d.rotation.y+=dt*.541
		d.visible=w.land.night>.11
	var blink=fposmod(elapsed,2.1)
	for i in beacon_led:
		var n=beacon_led[i]
		n.visible=blink<.31 or (blink>.52 and blink<.72)
		n.material_override=k.uniform("67f9c7" if i in w.linked else "ff793d",.12,.4,3.)
	for l in lamps:l.light_energy=.41+w.land.night*3.14
	if is_instance_valid(w.tent):w.tent.get_node("Glow").light_energy=4.6+sin(elapsed*14.)*.9
