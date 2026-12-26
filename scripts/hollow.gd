extends RefCounted
# A flood monitoring room beneath the north bank. The roof and the tunnel
# walls share their survey with the physics mesh. This space has no portal.
const DIR="res://assets/canyon/"
const LINE=[Vector2(-1087.52,362.),Vector2(-1086.97,358.),Vector2(-1085.6,354.67),Vector2(-1082.,352.),Vector2(-1079.,349.),Vector2(-1078.23,345.),Vector2(-1079.55,342.34),Vector2(-1083.,340.87),Vector2(-1085.45,339.),Vector2(-1087.41,336.57),Vector2(-1089.,333.),Vector2(-1089.75,330.7)]
const WIDTH=[2.89,2.32,1.69,1.79,2.46,4.26,3.19,2.18,1.78,2.36,5.08,4.54]
const ENTRANCE=Vector3(-1087.5,37.23,362.)
const DRIVE=Vector3(-1080.47,38.17,345.18)
const DESK=Vector3(-1089.41,38.972,330.44)
const REPLY=936
const FADED=Color("b9c1af")
var w
var g
var k
var body=StaticBody3D.new()
var stone=ShaderMaterial.new()
var wheel=Node3D.new()
var needle=Node3D.new()
var bulbs=[]
var lamps=[]
var beam
var sky
var voices
var receiver
var drip
var light_color=Color("ffd491")
var rescue=0
var powered=false
var reported=false
var dial=919
var pressed=false
var close_to=""
var pressure=0.
var last_tap=-1
var clock=0.
var blend=.0
var inside_now=false
var known=false
var answer=false
var running=.0
var active=false
var rng=RandomNumberGenerator.new()
var metal
var yellow
var matte
var eye

func _init(world):
	w=world
	g=w.g
	k=w.places.k
	w.root.add_child(body)
	body.name="FloodGauge"
	rng.seed=9821705
	geometry()
	dress()
	control_room()
	rift()
	soundscape()

func state():
	return {"seen":known,"water":powered,"reported":reported,"freq":dial}

func restore(data):
	stop()
	known=bool(data.get("seen",false))
	reported=bool(data.get("reported",false))
	powered=reported or bool(data.get("water",false))
	dial=clampi(int(data.get("freq",919)),906,966)
	pressure=1. if powered else .0
	running=pressure
	set_drive()
	illuminate()

func stop():
	inside_now=false
	rescue=0
	pressed=false
	last_tap=-1
	pressure=1. if powered else .0
	close_to=""
	if voices:voices.stop()
	if receiver:receiver.stop()
	if drip:drip.stop()
	blend=.0
	active=false
	for light in lamps:light[0].visible=false
	if sky:sky.visible=false
	if beam:beam.visible=false

func geometry():
	stone.shader=preload("res://scripts/hollow_stone.gdshader")
	var maps={"grey":"rock_face_03_Diffuse","crag":"cliff_side_Diffuse","grit":"rock_face_03_nor_gl","vein":"cliff_side_nor_gl","lichen":"aerial_grass_rock_Diffuse"}
	for id in maps:stone.set_shader_parameter(id,load("res://assets/north/"+maps[id]+".jpg"))
	stone.set_shader_parameter("pebbles",load("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	stone.set_shader_parameter("scuff",load("res://assets/shoreline/low_tide_rocks_nor_gl.jpg"))
	var file=FileAccess.open(DIR+"hollow.land",FileAccess.READ)
	var header=file.get_buffer(24).to_int32_array()
	file.seek(24+header[2]*header[3]*4)
	var count=header[4]
	var surface=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=file.get_buffer(count*12).to_vector3_array()
	surface[Mesh.ARRAY_NORMAL]=file.get_buffer(count*12).to_vector3_array()
	var colors=PackedColorArray()
	colors.resize(count)
	var channels=file.get_buffer(count*4)
	for i in count:
		var j=i*4
		colors[i]=Color8(channels[j],channels[j+1],channels[j+2],channels[j+3])
	surface[Mesh.ARRAY_COLOR]=colors
	surface[Mesh.ARRAY_INDEX]=file.get_buffer(header[5]*4).to_int32_array()
	file.close()
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=stone
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	body.add_child(node)
	var shape=CollisionShape3D.new()
	shape.shape=mesh.create_trimesh_shape()
	body.add_child(shape)

func grade(x,z):
	return 37.046+(363.-z)*.061+.039*sin(.95*x+.144*z)+.021*sin(z*2.56-.19*x)+.127*sin(.416*z+.14*x)

func inside(p):
	if p.x< -1096. or p.x> -1072. or p.z>361.23 or p.z<325. or p.y<35. or p.y>43.:return false
	var delta=p.y-grade(p.x,p.z)
	if delta<-.58 or delta>3.58:return false
	var q=Vector2(p.x,p.z)
	for i in range(1,LINE.size()):
		var v=LINE[i]-LINE[i-1]
		var t=clampf((q-LINE[i-1]).dot(v)/v.length_squared(),0.,1.)
		if q.distance_squared_to(LINE[i-1]+v*t)<pow(lerpf(WIDTH[i-1],WIDTH[i],t)+.62,2):return true
	return false

func zone(p,margin=0.):
	return absf(p.x+1084.5)<15.4+margin and p.z>=318.-margin and p.z<365.+margin

func shape(parent,loc,dims,tone,style="box",rot=Vector3.ZERO):
	var element=k.part(parent,loc,dims,tone,style,rot)
	element.visibility_range_end=48.
	return element

func beam_at(a,b,radius,tone,material="rust",style="round"):
	var delta=b-a
	var up=delta.normalized()
	var side=up.cross(Vector3.FORWARD if absf(up.z)<.96 else Vector3.RIGHT).normalized()
	k.b((a+b)*.5,Vector3(radius,delta.length()+.015,radius),tone,material,style,Basis(side,up,side.cross(up)).get_euler())

func cable(a,b,sag,width=.027):
	var begin=a
	for j in range(1,11):
		var t=j*.1
		var end=a.lerp(b,t)-Vector3.UP*(4.*sag*t*(1.-t))
		beam_at(begin,end,width,"2d2822","base","pipe")
		begin=end

func lamp(at,color,power,radius,constant=false):
	var node=k.lamp(at,color,power,radius)
	node.shadow_enabled=false
	node.visible=false
	lamps.append([node,power,constant])
	return node

func bulb(at,scale,constant=false):
	var glow=k.uniform("ffd094",.12,.41,2.75)
	var part=shape(body,k.frame*at,scale,glow,"ball")
	part.cast_shadow=0
	if not constant:bulbs.append(part)

func dress():
	k.region=992
	metal=k.uniform("362f2a",.6,.42)
	yellow=k.uniform("b77731",.44,.37)
	matte=k.uniform("86341c",.41,.48)
	# Debris line, steel anchor bolts and a weathered staff gauge.
	k.at(ENTRANCE,.21)
	for j in 2:
		var x=-2.87+j*5.82
		k.b(Vector3(x,.81,-.12),Vector3(.198,3.91,.173),"906538","boards")
		for y in [.41,1.69,2.39]:
			k.b(Vector3(x,y,-.12),Vector3(.211,.079,.208),"685138","rust")
			k.b(Vector3(x,y,.003),Vector3(.047,.055,.047),"d6ab74","steel","pipe",Vector3(PI*.5,0.,0.))
		k.solid(Vector3(x,.83,-.12),Vector3(.204,3.93,.187))
	k.b(Vector3(-2.89,1.76,.043),Vector3(1.91,.43,.086),"2a4340","boards")
	k.label3("双瀑水文站",Vector3(-2.89,1.764,.089),.22,"faf5dc",0.,false).visibility_range_end=87.
	k.b(Vector3(-2.83,1.246,.054),Vector3(1.525,.42,.124),"77421d","boards")
	k.label3("北 岸    09",Vector3(-2.83,1.24,.121),.135,"e1ce9f",0.,false).visibility_range_end=47.
	k.b(Vector3(-2.89,.61,.06),Vector3(.98,.107,.63),"9a7c58","boards")
	k.model("@wooden_lantern_01",Vector3(-2.91,.668,.111),-.17,Vector3.ONE*.92,101.)
	bulb(Vector3(-2.91,.838,.111),Vector3(.17,.225,.17),true)
	lamp(Vector3(-2.86,1.,.46),"ffab59",2.06,4.63,true)
	var gauge=Vector3(2.79,.88,.019)
	k.b(gauge,Vector3(.327,3.43,.055),"ebdebc","base")
	for j in 32:
		var x=.091 if j%5 else .026
		var offset=gauge+Vector3(x,-1.551+j*.1,.033)
		k.b(offset,Vector3(.311-.184*signf(x-.03)*.5-.092,.059,.013),"b23224" if (j%10)<5 else "333e40","base")
		if j%5==0:
			k.label3(str(j/5),offset+Vector3(-.131,.001,.013),.077,"5b4538",0.,false).visibility_range_end=18.
	# Service cable and lamp cages follow individual bends in the gallery.
	k.at()
	var last=ENTRANCE+Vector3(-2.81,2.31,.41)
	for j in range(1,LINE.size()):
		var q=LINE[j]
		var forward=(q-LINE[j-1]).normalized()
		var shift=Vector2(forward.y,-forward.x)*WIDTH[j]*.669
		var pt=Vector3(q.x+shift.x,grade(q.x,q.y)+2.24,q.y+shift.y)
		cable(last,pt,.163)
		beam_at(pt,pt+Vector3(shift.x,.44,shift.y),.067,"524b44","steel")
		k.b(pt,Vector3(.173,.096,.173),"44392f","steel","round")
		if j in [1,3,5,7,9,11]:
			bulb(pt-Vector3.UP*.163,Vector3(.103,.19,.103))
			k.b(pt-Vector3.UP*.086,Vector3(.268,.094,.268),"927d61","rust","cone")
			k.b(pt-Vector3.UP*.276,Vector3(.174,.043,.174),"634933","steel","round")
			for a in 6:
				var angle=a*TAU/6.
				k.b(pt+Vector3(.081*cos(angle),-.186,.081*sin(angle)),Vector3(.011,.184,.011),"5f4835","rust","pipe")
			lamp(pt-Vector3.UP*.32,"ffb664",3.34,6.36)
		last=pt
		if j in [2,4,8,10]:
			var s=Vector3(q.x+shift.x,grade(q.x,q.y)+.237,q.y+shift.y)
			k.b(s,Vector3(.084,.773,.084),"6a5137","boards")
			k.b(s+Vector3.UP*.249,Vector3(.089,.134,.089),"e8b670","lit")
			lamp(s+Vector3.UP*.33,"f89039",.56,2.05,true)
	k.flush()

func control_room():
	# Bypass valve and pressure needle. A hand crank moves with the charge.
	k.region=993
	k.at(DRIVE,PI*.5)
	k.b(Vector3(0.,.507,-.328),Vector3(1.12,1.24,.663),"535448","rust")
	k.solid(Vector3(0.,.71,-.278),Vector3(1.143,1.52,.86))
	for side in [-1.,1.]:
		k.b(Vector3(.47*side,1.181,-.271),Vector3(.17,.433,.171),"75654d","rust","round")
		k.b(Vector3(.471*side,1.415,-.269),Vector3(.28,.066,.28),"6c594e","steel","round")
		beam_at(Vector3(.47*side,.627,-.5),Vector3(.47*side,.627,-2.548),.272,"786247")
		for z in [-.66,-1.64]:
			k.b(Vector3(.47*side,.624,z),Vector3(.33,.103,.33),"584a3b","rust","round",Vector3(PI*.5,0.,0.))
	for j in range(10):
		k.b(Vector3(.077*j-.34,.324,.018),Vector3(.035,.257,.044),"302a26","steel")
	k.b(Vector3(0.,1.313,-.123),Vector3(.511,.538,.27),"6a6b52","rust")
	k.b(Vector3(0.,1.344,.028),Vector3(.409,.098,.409),"493624","steel","round",Vector3(PI*.5,0.,0.))
	k.b(Vector3(0.,1.346,.081),Vector3(.372,.013,.372),"e2d6b3","base","round",Vector3(PI*.5,0.,0.))
	for i in range(-10,11):
		var angle=i*.205
		k.b(Vector3(.155*sin(angle),1.346+.155*cos(angle),.093),Vector3(.007,.036 if i%2==0 else .016,.006),"8f2920" if i>6 else "2c2621","base","box",Vector3(0.,0.,-angle))
	k.label3("MPa",Vector3(0.,1.276,.095),.034,"2a2821",0.,false).visibility_range_end=10.
	needle.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(.0,1.344,.099))
	body.add_child(needle)
	shape(needle,Vector3(.0,.054,.0),Vector3(.008,.169,.007),matte)
	shape(needle,Vector3.ZERO,Vector3(.022,.019,.022),metal,"round",Vector3(PI*.5,.0,.0))
	beam_at(Vector3(.0,.835,-.09),Vector3(.0,.835,.32),.123,"775638")
	wheel.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(.0,.835,.336))
	body.add_child(wheel)
	var rim=TorusMesh.new()
	rim.inner_radius=.277
	rim.outer_radius=.326
	rim.rings=42
	var ring=MeshInstance3D.new()
	ring.mesh=rim
	ring.rotation.x=PI*.5
	ring.material_override=matte
	ring.visibility_range_end=37.
	wheel.add_child(ring)
	for i in 3:
		shape(wheel,Vector3.ZERO,Vector3(.557,.032,.028),matte,"box",Vector3(0.,0.,i*PI/3.))
	shape(wheel,Vector3.ZERO,Vector3(.123,.125,.123),yellow,"pipe",Vector3(PI*.5,0.,0.))
	shape(wheel,Vector3(.274,.0,.095),Vector3(.048,.2,.048),metal,"round",Vector3(PI*.5,0.,0.))
	k.b(Vector3(.0,.121,.027),Vector3(.728,.108,.018),"704d29","steel")
	k.label3("缓 开    /    进 水",Vector3(.0,.12,.04),.057,"ead7ab").visibility_range_end=13.
	k.model("portable_generator",Vector3(1.39,.08,-.38),-.83,Vector3.ONE*1.06,48.)
	k.solid(Vector3(1.42,.45,-.38),Vector3(1.17,.89,.77))
	lamp(Vector3(.035,1.57,.717),"ffcc8e",1.57,3.91,true)
	k.at(DESK,-.271)
	for j in 11:
		k.b(Vector3((j-5)*.222,-.021,.0),Vector3(.214,.228,1.11),"654733" if j%2 else "60422c","boards")
	k.model("wooden_table_02",Vector3(.0,.091,.0),.0,Vector3(1.953,1.179,1.509),44.)
	k.solid(Vector3(.0,.411,.0),Vector3(2.416,1.235,1.11))
	k.model("vintage_radio_transceiver",Vector3(-.028,1.035,-.108),.027,Vector3.ONE*1.22,55.)
	k.model("@wooden_lantern_01",Vector3(-.869,1.044,.129),-.167,Vector3.ONE*.85,65.)
	bulb(Vector3(-.869,1.202,.129),Vector3(.147,.218,.147),true)
	lamp(Vector3(-.689,1.436,.379),"ffb46f",.92,4.83,true)
	lamp(Vector3(.418,1.954,.26),"ffd99a",1.14,5.13)
	for side in [-1.,1.]:
		k.b(Vector3(1.21*side,1.29,-.57),Vector3(.11,3.29,.124),"7c5c3c","boards")
		k.b(Vector3(1.21*side,2.24,-.523),Vector3(.129,.134,.184),"6f5436","steel")
	for j in 8:k.b(Vector3(.0,1.452+.164*j,-.62),Vector3(2.53,.159,.116),"986c46" if j%3 else "a37f5b","boards")
	k.b(Vector3(.0,2.4,-.53),Vector3(1.98,.365,.07),"354033","boards")
	k.label3("河 务 广 播    93.6",Vector3(.0,2.39,-.49),.168,"fff1db",0.,false).visibility_range_end=19.
	desk_details()
	k.model("wooden_crate_02",Vector3(2.344,-.132,.067),-.29,Vector3.ONE,54.)
	k.solid(Vector3(2.344,.116,.067),Vector3(.525,.465,1.162),null,Vector3(0.,-.29,0.))
	k.model("@wooden_barrels_01",Vector3(-2.496,-.148,1.37),.072,Vector3.ONE*.61,52.)
	k.solid(Vector3(-2.117,.54,1.44),Vector3(1.44,1.08,.93))
	k.flush()

func desk_details():
	k.model("+metal_toolbox",Vector3(2.361,.321,.088),-.831,Vector3.ONE*1.093,33.)
	k.model("+wooden_stool_01",Vector3(-.712,-.148,.823),1.143,Vector3.ONE*1.08,33.)
	k.solid(Vector3(-.712,.047,.823),Vector3(.381,.49,.377))
	k.model("+binder_notebook",Vector3(.517,1.037,.337),-.171,Vector3.ONE*1.14,24.)
	k.model("+seadogs_compass",Vector3(.828,1.036,-.105),-.44,Vector3.ONE*1.51,16.)
	# The field chart above the transceiver uses the actual contour survey.
	if w.get("mail"):
		var surface=StandardMaterial3D.new()
		surface.albedo_texture=w.mail.map_texture()
		surface.albedo_color=Color("efdfbf")
		var map=MeshInstance3D.new()
		map.mesh=QuadMesh.new()
		map.mesh.size=Vector2(.748,.748)
		map.material_override=surface
		map.transform=k.frame*Transform3D(Basis(Vector3.BACK,.026),Vector3(.706,1.767,-.546))
		map.visibility_range_end=18.
		body.add_child(map)
		for pt in [Vector3(.383,2.09,-.538),Vector3(1.019,2.1,-.538),Vector3(.36,1.439,-.538)]:
			k.b(pt,Vector3.ONE*.04,"ab3f27","rust","ball")
	k.b(Vector3(-.779,1.79,-.545),Vector3(.413,.56,.031),"3f3227","wood")
	k.b(Vector3(-.78,1.764,-.523),Vector3(.38,.467,.013),"dfc190","base")
	k.b(Vector3(-.78,2.01,-.497),Vector3(.175,.058,.051),"9f926c","steel")
	k.label3("水 位 / m",Vector3(-.78,1.941,-.515),.043,"423022",0.,false).visibility_range_end=7.
	for j in 12:
		k.b(Vector3(-.78,1.562+j*.029,-.514),Vector3(.354,.002,.002),"70624d","base")
	for j in 7:
		k.b(Vector3(-.935+j*.052,1.733,-.514),Vector3(.002,.345,.002),"70624d","base")
	for j in 9:
		k.b(Vector3(-.92+j*.034,1.712+.091*sin(j*.652),-.512),Vector3(.017,.012,.002),"8b2314","base")
	for j in range(4):
		var x=-.033+j*.069
		k.b(Vector3(x,1.938,-.513),Vector3(.052,.121,.08),"6c6153","steel")
		cable(Vector3(x,1.928,-.487),Vector3(x+.041,1.19,-.189),.072,.015)
	k.model("industrial_wall_lamp",Vector3(-.02,2.756,-.563),.0,Vector3.ONE*.67,24.)
	bulb(Vector3(-.018,2.751,-.517),Vector3(.109,.156,.094))
	k.model("+wooden_bucket_02",Vector3(1.491,-.109,-.14),.381,Vector3.ONE*.96,21.)

func rift():
	sky=OmniLight3D.new()
	sky.position=Vector3(-1077.17,41.68,345.25)
	sky.light_color=Color("bfdffe")
	sky.omni_range=7.87
	sky.visible=false
	body.add_child(sky)
	beam=MeshInstance3D.new()
	var shaft=CylinderMesh.new()
	shaft.height=8.6
	shaft.top_radius=.98
	shaft.bottom_radius=1.53
	shaft.cap_bottom=false
	shaft.cap_top=false
	beam.mesh=shaft
	beam.position=Vector3(-1077.22,41.8,345.21)
	beam.rotation.x=.071
	beam.cast_shadow=0
	var plume=ShaderMaterial.new()
	plume.shader=preload("res://scripts/hollow_water.gdshader")
	beam.material_override=plume
	beam.visible=false
	beam.visibility_range_end=62.
	body.add_child(beam)
	# Fine airborne spray on the rim of the fissure.
	var dust=GPUParticles3D.new()
	var motes=ParticleProcessMaterial.new()
	motes.gravity=Vector3(.0,-.34,.0)
	motes.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius=.87
	motes.scale_min=.34
	motes.scale_max=1.04
	motes.direction=Vector3(.0,-1.,.0)
	motes.spread=27.
	motes.initial_velocity_min=.062
	motes.initial_velocity_max=.12
	dust.process_material=motes
	dust.amount=141
	dust.lifetime=4.9
	dust.position=Vector3(.0,1.36,.0)
	dust.visibility_aabb=AABB(Vector3(-1.87,-5.,-1.87),Vector3(3.74,7.21,3.74))
	dust.cast_shadow=0
	var mote=SphereMesh.new()
	mote.radius=.006
	mote.height=.017
	mote.radial_segments=5
	mote.rings=3
	mote.material=k.uniform("b5daed",.051,.277,1.33)
	dust.draw_pass_1=mote
	beam.add_child(dust)
	eye=dust

func soundscape():
	voices=AudioStreamPlayer.new()
	var sample=load(DIR+"cistern.ogg")
	sample.loop=true
	voices.stream=sample
	voices.volume_db=-58.
	g.add_child(voices)
	# The generator's mains hum and the receiver's carrier are positional.
	receiver=speaker("carrier",DESK+Vector3.UP*1.2,4.)
	drip=speaker("dynamo",DRIVE+Vector3.UP*.5,6.3)

func speaker(id,p,radius):
	var s=AudioStreamPlayer3D.new()
	s.stream=load(DIR+id+".ogg")
	s.stream.loop=true
	s.position=p
	s.unit_size=radius
	s.max_distance=17.
	s.volume_db=-14. if id=="dynamo" else -20.
	g.add_child(s)
	return s

func set_drive():
	wheel.rotation=Vector3(0.,PI*.5,0.)
	wheel.rotate_object_local(Vector3.BACK,-pressure*TAU*1.82)
	needle.rotation=Vector3(0.,PI*.5,0.)
	needle.rotate_object_local(Vector3.BACK,1.92-3.564*pressure)

func illuminate():
	for b in bulbs:b.visible=powered
	for pair in lamps:
		pair[0].visible=active and (pair[2] or powered)
		pair[0].light_energy=pair[1]*(1. if pair[2] else running)

func focus():
	close_to=""
	if w.riding() or w.in_battle() or w.wayhouse.previewing:return
	var p=g.player.position
	if p.distance_to(DRIVE)<2.76:close_to="valve"
	elif p.distance_to(DESK)<2.91:close_to="desk"

func prompt():
	if close_to=="valve":
		if powered:return "E    查看水压     /     水轮机已并网"
		if pressed:return "保持转动      %d%%"%roundi(100.*pressure)
		return "按住 E    打开进水阀，让水轮机发电"
	if close_to=="desk":
		if not powered:return "E    检查电台     /    电源已断"
		return "E    重听河务广播" if reported else "E    打开河务电台"
	return ""

func interact():
	focus()
	if close_to=="":return false
	if close_to=="desk":
		if not powered:
			g.notice("没有电。先打开天井边的进水阀。")
		else:
			answer=reported
			g.menu("dial")
			g.sound("click",-8,.68)
			noise()
	elif powered:g.notice("水压  0.39 MPa    /    水轮机运行中，往里走可使用电台")
	else:
		pressed=true
		g.sound("metal",-11.,.749,DRIVE)
	return true

func noise():
	if not receiver.playing and not g.testing:receiver.play()
	var miss=absf(REPLY-dial)
	receiver.pitch_scale=.84+.139*minf(2.1,miss*.29)
	receiver.volume_db=-41. if reported else -29.+minf(12.,miss*1.88)

func tune(step):
	if answer:return
	dial=clampi(dial+step,906,966)
	g.sound("click",-13.,1.21+float(dial-906)*.0056)
	noise()

func key(code):
	if g.page!="dial":return false
	match code:
		KEY_A,KEY_LEFT:tune(-1)
		KEY_D,KEY_RIGHT:tune(1)
		KEY_S,KEY_DOWN:tune(-5)
		KEY_W,KEY_UP:tune(5)
		KEY_E,KEY_ENTER,KEY_SPACE:action("well_send")
		KEY_ESCAPE:action("well_back")
		_:pass
	return true

func action(s):
	if g.page!="dial":return
	match s:
		"well_minus":tune(-1)
		"well_plus":tune(1)
		"well_back":
			receiver.stop()
			g.menu("")
		"well_send":
			if answer:action("well_back")
			elif dial==REPLY:
				receiver.stop()
				answer=true
				if not reported:
					reported=true
					g.scrap+=42
					g.points(140)
					w.outpost.charge=1.
					g.sound("rank",-7,.83)
					g.save()
			else:g.sound("click",-10.,.61)
		_:
			if s.begins_with("well_tick_"):tune(int(s.trim_prefix("well_tick_"))-dial)

func operate(dt):
	if powered:
		if running<1.:
			running=minf(1.,running+dt*.92)
			illuminate()
		return
	if pressed and (not g.down(KEY_E) or close_to!="valve" or w.photo.active or g.hurt>.0):pressed=false
	if not pressed and pressure==.0:return
	pressure=move_toward(pressure,1. if pressed else .0,dt*(.425 if pressed else .56))
	var notch=floori(21.*pressure)
	if notch!=last_tap:
		g.sound("click",-13.,.72+pressure*.31,DRIVE)
		last_tap=notch
	set_drive()
	if pressure>=1.:
		powered=true
		pressed=false
		g.sound("metal",-7,.753,DRIVE)
		g.notice("水轮机已启动    ·    沿灯光去洞里找电台",4.1)
		g.save()

func step(dt):
	var p=g.player.position
	if rescue>0:
		rescue-=1
		if rescue==0 and zone(p):
			var top=g.ray(Vector3(p.x,72.,p.z),Vector3.DOWN,43.)
			if top and top.collider==body and top.position.y>p.y+.05:
				g.player.position=top.position+Vector3.UP*.25
				g.player.velocity=Vector3.ZERO
				p=g.player.position
	if not zone(p,26.):
		if active:stop()
		return
	clock+=dt
	inside_now=inside(p)
	blend=move_toward(blend,clampf((363.-p.z)*.109,.0,1.) if inside_now else .0,dt*1.25)
	if not active:
		active=true
		illuminate()
	var daylight=1.-w.land.night
	sky.visible=true
	sky.light_energy=.73+daylight*5.77
	beam.visible=daylight>.04
	eye.emitting=daylight>.04 and p.distance_squared_to(sky.position)<32.*32.
	beam.material_override.set_shader_parameter("energy",daylight*(1.-.48*w.weather.level))
	stone.set_shader_parameter("wet_day",w.weather.wet)
	stone.set_shader_parameter("sunlight",daylight)
	focus()
	operate(dt)
	if not known and inside_now and p.z<357.5:
		known=true
		g.notice("发现    /    双瀑水文站    ·    F 手电    ·    沿电缆寻找进水阀",5.)
		g.save()
	if g.testing:return
	if receiver.playing and g.page!="dial":receiver.stop()
	if blend>.006:
		if not voices.playing:voices.play()
		voices.volume_db=linear_to_db(maxf(.001,.811*blend))
	elif voices.playing:voices.stop()
	if powered and p.distance_to(DRIVE)<16.:
		if not drip.playing:drip.play()
	elif drip.playing:drip.stop()

func draw_radio(u):
	var amber=Color("f9bf79")
	var teal=Color("83f2d7")
	var ink=Color("111d1dfb")
	var good=dial==REPLY
	var bias=float(dial-REPLY)
	var amount=exp(-absf(bias)*.337)
	u.box(284,143,1032,616,ink)
	u.border(294,153,1012,596,Color("95866b99"),1.6)
	for x in [312,1288]:
		for y in [171,730]:
			u.draw_circle(Vector2(x,y),5.,Color("9b8a71"))
			u.box(x-4,y-1,8,2,Color("3d3831"))
	u.txt("双瀑水文站",347,221,28,u.WHITE)
	u.txt("河务广播   /   FM  93.6",1256,220,21,amber,u.cn,2)
	u.box(347,248,909,1,u.LINE)
	if answer:
		u.txt("北岸应答",348,304,25,teal)
		u.txt("白鹿桥的水退了。下游的两个人，都已平安到家。",348,364,23)
		u.txt("一个脚上还缠着纱布，一个背着把漏了雨的油纸伞。",348,410,23)
		u.txt("请值班员把这句话记进今晚的水情记录里。",348,456,23)
		u.txt("五月廿四，夜里十一点。北岸收报完毕。",348,516,21,amber)
		u.box(347,555,909,61,Color("233431"))
		u.txt("水电中继在线    ·    护卫无人机和林间前哨的充电速度提高 35%",369,593,19,teal)
		u.btn("well_back","关闭电台",1001,649,254,59,true,"E")
		u.txt("首报奖励    42 零件、140 经验",348,689,18,u.ASH)
		return
	u.txt("接收频率",349,310,19,FADED)
	u.txt("%.1f  MHz"%(dial*.1),349,378,48,teal if good else amber,u.nums)
	u.txt("信号强度",1253,310,18,FADED,u.cn,2)
	for i in 17:
		var height=7.+2.86*i
		u.box(978.+i*16.3,378.-height,11.,height,teal if (i+.15)/17.<=amount else Color("33403b"))
	u.box(347,408,909,109,Color("091210"))
	for j in 61:
		var x=380.+j*14.
		var h=33 if j%5==0 else 13
		u.box(x,431,1.75,h,amber if j%5==0 else FADED)
		if j%5==0:u.txt("%.1f"%((906+j)*.1),x,492,15,FADED,u.nums,1)
		u.active["well_tick_"+str(906+j)]=Rect2(x-7,409,14,106)
	var head=380.+(dial-906)*14.
	u.box(head-1.,416,3.,91,teal)
	u.txt("信号稳定，按 E 接收" if good else "左右微调，上下粗调。也可以直接点击刻度。",347,569,20,teal if good else FADED)
	u.btn("well_minus","降低",347,644,148,62,false,"←")
	u.btn("well_plus","升高",507,644,148,62,false,"→")
	u.btn("well_back","离开",785,644,179,62,false,"ESC")
	if good:u.btn("well_send","接收广播",979,644,277,62,true,"E")
	else:u.txt("寻找信号中",1117,684,20,FADED,u.cn,1)
