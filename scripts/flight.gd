extends RefCounted
const Bounds=preload("res://scripts/range_limits.gd")

# B-709 海燕. Distances in metres, speeds in m/s; pos is the midpoint below the wheels.
# The body, control surfaces and cabin gauges share one world transform.
var landing_field=-1
const Air=preload("res://scripts/airways.gd")
const Field=preload("res://scripts/east30_airfield.gd")
var gear
const HOME = Vector3(330.0, 0.047, 108.0)
const WATER = -8.0
const STALL = 21.0
const LIFT_OFF = 25.0
const CEILING = 690.0
const HULL = 1.429
const EYE = Vector3(-.214, .606, -.037)
const DECK = Vector3(330, .047, 0)
const DATA = "res://assets/aviation/"

const DROP_SITES=[4,6,7,10,11,12]
const CAPACITY=3
const DROP_RADIUS=40.0
const RELEASE_FLOOR=25.0
const RELEASE_LIMIT=260.0
const CHUTE_DELAY=.94
const SPEED_RETAIN=.824
var cargo=CAPACITY
var served:Array[int]=[]
var rounds=0
var orbiting=false
var orbit_site=-1
var circling=false
var predicted=Vector3.ZERO
var eta=0.0
var drop_error=0.0
var wind=Vector3.ZERO
var tracking=false
var _parcels=[]
var _pod_scene
var _drop_cooldown=0.
var _next_forecast=0.
var _next_refill=0.
var _approach_h=0.
var _repass_in=0.0
var _repass_out=false
var _payload_tracking=false
var _last_pin=-1
var _turn_sign=1.0
var _circuit_radius=116.
var g
var world
var active = false
var pos = HOME
var yaw = 0.0
var speed = 0.0
var agl = 0.0
var grounded = true
var cockpit = false
var autopilot = false
var scanning = false
var climb = 0.0
var pitch = 0.0
var bank = 0.0
var throttle = 0.0
var rpm = 0.0
var flap = 0.0
var parked = true
var air_time = 0.0
var distance = 0.0

var model: Node3D
var airport: Node3D
var body: StaticBody3D
var sock: Node3D
var taxi: SpotLight3D
var lamp: OmniLight3D
var cabin: OmniLight3D
var joints = {}
var lamps = []
var presets = {}
var groups = {}
var sounds = {}
var prop_shader: ShaderMaterial
var _look = Vector2.ZERO
var _head = Vector2.ZERO
var _hold = 0.0
var _clock = 0.0
var _wheel = 0.0
var _shake = 0.0
var _redline = 0.0
var _horn = 0.0
var _escape = false
var _boundary_yaw = 0.0
var _final_stage = 0
var _holding = Vector2.ZERO
var _course = 0.0
var _assist_height = 0.0
var _guide_time = 0.0
var _camera_yaw = 0.0
var _alert = ""
var _hint = ""
var _prefer_cockpit = false
var _fast_ground = false
var _gnd_pitch = 0.0
var _gnd_roll = 0.0
var _attitude: ShaderMaterial

func _init(game,frontier):
	g=game
	world=frontier
	airport=Node3D.new()
	airport.name="PetrelRunway"
	world.root.add_child(airport)
	_make_runway()
	_make_aircraft()
	gear=preload("res://scripts/east30_aircraft.gd").new(self)
	_pod_scene=load(DATA+"relief.glb")
	_make_audio()
	_make_attitude()
	_mount_searchlight()
	recall(HOME)

# --- Ground equipment and landing aids ---

func _metal(hex,m=0.22,r=0.66,lit=0.0):
	var name=str(hex,m,r,lit)
	if presets.has(name):return presets[name]
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.metallic=m
	mat.roughness=r
	if lit>0:
		mat.emission_enabled=true
		mat.emission=Color(hex)
		mat.emission_energy_multiplier=lit
	presets[name]=mat
	return mat

func _part(parent,shape,position,scale_v,material,rotation=Vector3.ZERO):
	var n=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=material
	n.transform=Transform3D(Basis.from_euler(rotation).scaled_local(scale_v),position)
	parent.add_child(n)
	return n

func _stamp(position,scale_v,material,rotation=Vector3.ZERO):
	if not groups.has(material):groups[material]=[]
	groups[material].append(Transform3D(Basis.from_euler(rotation).scaled_local(scale_v),position))

func _flush_airport():
	for mat in groups:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=groups[mat].size()
		for j in groups[mat].size():mm.set_instance_transform(j,groups[mat][j])
		var n=MultiMeshInstance3D.new()
		n.multimesh=mm
		n.material_override=mat
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		airport.add_child(n)
	groups.clear()

func _make_runway():
	var paint=StandardMaterial3D.new()
	paint.albedo_texture=load(DATA+"strip.jpg")
	paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.normal_enabled=true
	paint.normal_texture=load("res://assets/worn_asphalt_nor_gl.jpg")
	paint.normal_scale=.31
	paint.roughness=.84
	var pavement=PlaneMesh.new()
	pavement.size=Vector2(30,384)
	_part(airport,pavement,DECK,Vector3.ONE,paint)
	var apron=StandardMaterial3D.new()
	apron.albedo_texture=load("res://assets/worn_asphalt_Diffuse.jpg")
	apron.uv1_scale=Vector3(6,3,1)
	apron.roughness=.88
	apron.albedo_color=Color("929999")
	var spur=PlaneMesh.new()
	spur.size=Vector2(37,18)
	_part(airport,spur,Vector3(363.49,.044,108),Vector3.ONE,apron)
	var white=_metal("ded8bd",0,.82)
	var gold=_metal("dba750",0,.7)
	var blue=_metal("54a7ff",.04,.37,2.7)
	var bulb=_metal("ffe3a5",.05,.4,2.1)
	var green=_metal("55ffd3",.06,.4,2.75)
	var red=_metal("ff4c27",.04,.33,3)
	var steel=_metal("343931",.54,.72)
	var hat=_metal("c89832")
	_stamp(Vector3(362,.055,108),Vector3(34,.009,.14),gold)
	for s in [-1,1]:
		_stamp(Vector3(363,.054,108+7.3*s),Vector3(36,.009,.14),gold)
		for j in 6:
			_stamp(Vector3(348+5.3*j,.13,108+s*8.3),Vector3(.15,.18,.15),blue)
		for j in range(-14,15):
			if s==1 and abs(j*12-108)<11:continue
			var p=Vector3(330+15.48*s,0,j*12)
			_stamp(p+Vector3.UP*.086,Vector3(.197,.18,.197),hat)
			_stamp(p+Vector3.UP*.237,Vector3(.131,.154,.131),bulb if abs(j)<12 else gold)
		for j in range(-7,8):
			var p=Vector3(330+j*1.87,.09,180*s)
			_stamp(p,Vector3(.22,.147,.32),steel)
			_stamp(p+Vector3(0,.065,.095*s),Vector3(.175,.113,.13),green)
			_stamp(p+Vector3(0,.065,-.095*s),Vector3(.175,.113,.13),red)
		for j in range(3):
			for k in [-1,0,1]:
				_stamp(Vector3(330+2*k,.148,s*(190+j*10)),Vector3(.16,.225,.151),bulb)
		for j in range(5):
			var p=Vector3(330+17.85*s,0,j*72-144)
			_stamp(p+Vector3.UP*.322,Vector3(1.23,.63,.121),steel)
			_stamp(p+Vector3.UP*.15,Vector3(1.27,.032,.13),gold)
			_stamp(p+Vector3.UP*.59,Vector3(1.27,.032,.13),gold)
			for k in [-1,1]:
				var sign_text=Label3D.new()
				sign_text.text=["18","A2","B1","A1","36"][j]
				sign_text.font_size=60
				sign_text.pixel_size=.0057
				sign_text.modulate=Color("fff194")
				sign_text.outline_size=0
				sign_text.position=p+Vector3(0,.369,k*.076)
				sign_text.rotation.y=PI if k<0 else 0.0
				sign_text.double_sided=false
				airport.add_child(sign_text)
		# Hold-short paint at the apron intersection.
		for side in [0,1]:
			_stamp(Vector3(349+side*.38,.057,108+s*3.25),Vector3(.18,.015,6.55),gold)
		for j in 6:
			_stamp(Vector3(350,.058,108+s*(.52+j*1.16)),Vector3(.18,.012,.61),gold)
	# An airport windsock follows the same mild crosswind visible during cruise.
	var pole=Vector3(307,.05,123)
	var shaft=CylinderMesh.new()
	shaft.height=1
	shaft.top_radius=.043
	shaft.bottom_radius=.075
	_part(airport,shaft,pole+Vector3.UP*3.31,Vector3(1,6.62,1),_metal("998a74",.55))
	_stamp(pole+Vector3.UP*.3,Vector3(.71,.59,.71),steel)
	_stamp(pole+Vector3.UP*6.85,Vector3(.109,.16,.109),red)
	sock=Node3D.new()
	airport.add_child(sock)
	sock.position=pole+Vector3.UP*6.34
	for j in 8:
		var seg=CylinderMesh.new()
		seg.height=.412
		seg.top_radius=.41-j*.034
		seg.bottom_radius=seg.top_radius-.034
		seg.cap_top=false
		seg.cap_bottom=false
		var fabric=_metal("f05518" if j%2==0 else "ebdfc7",0,.78)
		fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
		_part(sock,seg,Vector3(0,-.0065*j*j,.21+.405*j),Vector3.ONE,fabric,Vector3(-PI*.5+.032*j,0,0))
	# Four white/red approach lamps seen alongside runway 18.
	for j in 4:
		var p=Vector3(351+j*2,.495,-104)
		_stamp(p-Vector3.UP*.215,Vector3(.559,.472,.65),steel)
		_stamp(p,Vector3(.86,.46,.747),white)
		lamps.append(_part(airport,BoxMesh.new(),p-Vector3.BACK*.403,Vector3(.71,.166,.082),red))
	_flush_airport()

func _make_aircraft():
	model=load(DATA+"petrel.glb").instantiate()
	model.name="Petrel"
	world.root.add_child(model)
	for child in model.get_children():
		joints[child.name]=child
		if child is MeshInstance3D:
			for j in child.mesh.get_surface_count():
				var mat=child.get_active_material(j)
				if mat is StandardMaterial3D:
					if mat.albedo_texture:mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					if mat.resource_name=="blur":mat.albedo_color=Color(1,1,1,.046)
					if mat.resource_name in ["sail","sunset"]:
						mat.albedo_color=Color("efeeec")
						mat.roughness=.522
					if mat.emission_enabled:mat.emission_energy_multiplier=1.65 if mat.resource_name.ends_with("Emitter") else .79
	body=StaticBody3D.new()
	body.collision_mask=0
	world.root.add_child(body)
	for pair in [[Vector3(0,-.11,-.245),Vector3(1.26,1.02,3.83)],[Vector3(0,.131,2.714),Vector3(.62,.65,2.46)],[Vector3(0,.236,4.874),Vector3(3.9,.163,.74)]]:
		var cs=CollisionShape3D.new()
		cs.shape=BoxShape3D.new()
		cs.shape.size=pair[1]
		cs.position=pair[0]
		body.add_child(cs)
	taxi=SpotLight3D.new()
	taxi.position=Vector3(.04,.144,-2.53)
	taxi.rotation.x=-.11
	taxi.light_color=Color("fff1d7")
	taxi.light_energy=6.4
	taxi.spot_angle=27
	taxi.spot_range=64
	taxi.spot_attenuation=1.2
	model.add_child(taxi)
	cabin=OmniLight3D.new()
	cabin.position=Vector3(-.16,.555,-.182)
	cabin.light_color=Color("ffd599")
	cabin.omni_range=1.46
	cabin.light_energy=.39
	model.add_child(cabin)
	lamp=OmniLight3D.new()
	lamp.position=Vector3(0,2.041,5.075)
	lamp.light_color=Color("ff4526")
	lamp.omni_range=4.1
	lamp.light_energy=1.8
	model.add_child(lamp)
	# Keep the hub opaque and blend fast blades into a translucent sweep.
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float fade = 0.0;
varying float radius;
void vertex(){
	radius=length(VERTEX.xy);
}
void fragment(){
	ALBEDO=pow(COLOR.rgb,vec3(0.62));
	METALLIC=.24;
	ROUGHNESS=.41;
	ALPHA=1.0-fade*smoothstep(.177,.29,radius);
}
"""
	prop_shader=ShaderMaterial.new()
	prop_shader.shader=shader
	joints.PropBlur.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_audio():
	for key in ["lynx","tyres","slip","horn","waves"]:
		var source=AudioStreamPlayer.new()
		var wav=load(DATA+key+".wav").duplicate()
		if key!="horn":
			wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wav.loop_end=roundi(wav.get_length()*wav.mix_rate)-1
		source.stream=wav
		source.volume_db=-50
		world.root.add_child(source)
		sounds[key]=source

func _run_audio(dt):
	if not active or g.testing:return
	var fast=clampf(speed/64.0,.0,1.0)
	var load_factor=clampf(rpm/2800.0,.0,1.0)
	var mix=5.6 if cockpit else 0.0
	sounds.lynx.pitch_scale=clampf(.31+load_factor*1.13,.32,1.55)
	sounds.slip.pitch_scale=.63+fast*.58
	sounds.tyres.pitch_scale=.66+fast*1.01
	var volumes={"lynx":-30+load_factor*14-mix,"slip":-43+fast*25-mix,"tyres":(-39+clampf(speed/27.0,0,1)*22 if grounded and speed>.6 else -62)}
	if gear.afloat(self):
		volumes.tyres=-62.
		volumes.waves=-37.+smoothstep(.1,24.,speed)*18.-mix
		sounds.waves.pitch_scale=.78+fast*.93
	elif sounds.waves.playing and sounds.waves.volume_db< -58.:sounds.waves.stop()
	elif sounds.waves.playing:volumes.waves=-62.
	for name in volumes:
		var a=sounds[name]
		a.volume_db=move_toward(a.volume_db,volumes[name],dt*82)
		if not a.playing:a.play()
	_horn-=dt
	if _alert!="" and _horn<0:
		sounds.horn.volume_db=-21
		sounds.horn.play()
		_horn=3.65


# --- Entry, save continuity, and handover to the pedestrian controller ---

func _bed(x,z):
	if abs(x-330.0)<15.05 and abs(z)<192.0:return .047
	if x>344.9 and x<382.1 and abs(z-108.0)<9.1:return .044
	return Field.bed(world,x,z) if x>4096. or z>4096. else float(world.height(x,z))

func _above(p):
	return maxf(WATER,_bed(p.x,p.z))

func nearby():
	return not active and world.enabled and g.player.position.distance_to(pos+Vector3.UP*.25)<6.8

func _stop_audio():
	for a in sounds.values():a.stop()

func set_paused(on):
	for source in sounds.values():source.stream_paused=on

func reset():
	recall(HOME)
	distance=0
	air_time=0
	cockpit=false
	_prefer_cockpit=false
	_reset_cargo()
	rescues.clear()
	best_time=0.0
	surveys=0
	_clock=0.0

func recall(where:Vector3,heading=0.):
	gear.stow(self)
	if active:_release()
	_search_off()
	_end_survey()
	pos=where
	if not Bounds.contains(pos,12.) or _bed(pos.x,pos.z)<=WATER+.2:pos=HOME
	pos.y=_bed(pos.x,pos.z)
	yaw=heading
	landing_field=-1
	_camera_yaw=yaw
	pitch=0
	bank=0
	rpm=0
	throttle=0
	climb=0
	agl=0
	speed=0
	flap=0
	_shake=0
	_alert=""
	_hint=""
	_redline=0
	_escape=false
	_assist_height=0
	_final_stage=0
	_guide_time=0
	_ground_attitude()
	pitch=_gnd_pitch
	bank=_gnd_roll
	parked=true
	_orbit_off()
	grounded=true
	active=false
	scanning=false
	autopilot=false
	_stop_audio()
	body.collision_layer=1 if world.enabled else 0
	_visual(0)
	body.global_transform=model.global_transform

func _board():
	active=true
	parked=false
	cockpit=_prefer_cockpit
	_escape=false
	_hold=0
	_zoom_reset()
	_camera_yaw=yaw
	_horn=0
	_guide_time=8.0
	body.collision_layer=0
	g.building=false
	g.reload_time=0
	g.ads=false
	g.rise=0
	g.arms.visible=false
	g.torch.visible=false
	g.player.velocity=Vector3.ZERO
	g.player.position=pos
	g.yaw=yaw
	g.pitch=0
	g.cam.fov=75 if cockpit else 62
	_visual(0)
	_camera(0.0)
	if not g.testing:
		_stop_audio()
		set_paused(false)
		for name in ["lynx","tyres","slip"]:
			sounds[name].volume_db=-48
			sounds[name].play()
		g.sound("metal",-8,.72)

func _release():
	_search_off()
	_end_survey()
	active=false
	parked=true
	_orbit_off()
	autopilot=false
	_final_stage=0
	scanning=false
	_zoom_reset()
	body.global_transform=model.global_transform
	body.collision_layer=1 if world.enabled else 0
	g.cam.fov=69
	g.arms.visible=true
	g.yaw=yaw
	g.pitch=-.079
	g.player.velocity=Vector3.ZERO
	g.update_cam()
	_stop_audio()
	_visual(0.0)

func _exit_cabin():
	if gear.request(self):return
	var side=-1.0
	var orient=Basis(Vector3.UP,yaw)
	var from=pos+Vector3.UP*1.39
	for x in [-1.0,1.0]:
		var q=pos+orient*Vector3(x*2.69,0,.02)
		var floor_y=_bed(q.x,q.z)
		if floor_y<WATER+.08 or abs(floor_y-pos.y)>1.21:continue
		if g.ray(from,orient*Vector3.RIGHT*x,2.98):continue
		side=x
		break
	var dest=pos+orient*Vector3(side*2.69,0,.02)
	dest.y=maxf(WATER,_bed(dest.x,dest.z))+.164
	_release()
	_camera_yaw=yaw
	g.player.position=dest
	g.yaw=wrapf(yaw+side*PI*.5,-PI,PI)
	g.pitch=-.04
	g.update_cam()
	g.notice("已停稳    ·    靠近飞机按 E 可再次登机",3.0)

func interact():
	if active:
		if gear.towing:
			gear.tie(self)
			return true
		if not grounded or speed>.87:
			g.notice("请先着陆，按住 S 制动到停稳后再下机",2.65)
			return true
		speed=0
		throttle=0
		_exit_cabin()
		return true
	if not nearby():return false
	if g.camp.packs.timer>0:
		g.notice("请先完成当前物品操作")
		return true
	_board()
	g.notice("海燕 709   /   按住 W 滑跑，达到起飞速度后自动抬轮",4.35)
	return true

func _zoom_reset():
	_look=Vector2.ZERO
	_head=Vector2.ZERO

func key(code):
	if not active:return
	match code:
		KEY_V:
			cockpit=not cockpit
			_prefer_cockpit=cockpit
			_zoom_reset()
			g.notice("驾驶舱视角" if cockpit else "追尾视角",1.85)
		KEY_G:
			if grounded:
				g.notice("升空后按 G 可自动返航")
			else:
				set_return(not autopilot)
		KEY_L:_toggle_searchlight()
		KEY_J:_search_patrol()
		KEY_F:_relay_search()
		KEY_H:_toggle_survey()
		KEY_B:release()
		KEY_Q:
			if grounded:g.notice("离地后按 Q 巡航至地图选点")
			else:set_patrol(not orbiting)
		KEY_R:
			_zoom_reset()
			_hold=0
			_camera_yaw=yaw

func mouse(delta:Vector2):
	if not active:return
	var rate=(.00184 if scanning else .0037)*g.sens
	var max_y=.58 if cockpit else 1.25
	_look.x=clampf(_look.x-delta.x*rate,-PI if not cockpit or scanning else -1.37,PI if not cockpit or scanning else 1.37)
	_look.y=clampf(_look.y-delta.y*rate,-.602 if scanning else (-1.05 if not cockpit else -.79),.96 if scanning else max_y)
	_hold=2.4

func save_state():
	return {"position":pos,"active":active,"ground":grounded,"yaw":yaw,"speed":speed,"pitch":pitch,"bank":bank,"climb":climb,
		"rpm":rpm,"power":throttle,"cockpit":_prefer_cockpit,"distance":distance,"hours":air_time,"assist":_assist_height,
		"supplies":_save_cargo(),"orbiting":orbiting,"site":orbit_site,"circling":circling,"clock":_clock,
		"rescues":rescues.duplicate(),"searchlight":searchlight,"search_id":search_id,"focus":focus_time,
		"survey":survey,"tow":gear.towing,"gate":gate_index,"elapsed":elapsed,"best":best_time,"surveys":surveys,
		"pass":_repass_in,"outbound":_repass_out,"field":landing_field,"return":autopilot,"stage":_final_stage,"holding":_holding,"course":_course}

func load_state(data):
	reset()
	if not data is Dictionary or not data.has("position"):return
	_restore_cargo(data.get("supplies",{}))
	for n in data.get("rescues",[]):
		if int(n) in RESCUE_SITES and int(n) not in rescues:rescues.append(int(n))
	best_time=maxf(0.0,float(data.get("best",0.0)))
	surveys=maxi(0,int(data.get("surveys",0)))
	_clock=float(data.get("clock",0.0))
	var saved=data.position
	if not saved is Vector3 or not saved.is_finite() or not Bounds.contains(saved,4.):return
	_prefer_cockpit=data.get("cockpit",false)
	cockpit=_prefer_cockpit
	pos=saved
	distance=maxf(0,float(data.get("distance",0.0)))
	air_time=maxf(0,float(data.get("hours",0.0)))
	yaw=wrapf(float(data.get("yaw",0.0)),-PI,PI)
	grounded=data.get("ground",true)
	var height=_bed(pos.x,pos.z)
	if not data.get("active",false):grounded=true
	if grounded and height<=WATER+.12:
		recall(HOME)
		return
	pos.y=height if grounded else clampf(pos.y,maxf(height,WATER)+.28,maxf(CEILING,Field.LIMIT if pos.x>3328. else CEILING))
	agl=pos.y-_above(pos)
	_ground_attitude()
	pitch=_gnd_pitch if grounded else clampf(float(data.get("pitch",0.0)),-.75,.75)
	bank=_gnd_roll if grounded else clampf(float(data.get("bank",0.0)),-1.25,1.25)
	if data.get("active",false):
		speed=clampf(float(data.get("speed",0.0)),0.0 if grounded else STALL,71.0)
		throttle=clampf(float(data.get("power",.66)),.0,1.0)
		rpm=clampf(float(data.get("rpm",1720)),0.0,2800)
		climb=0.0 if grounded else clampf(float(data.get("climb",0.0)),-21,21)
		_assist_height=float(data.get("assist",0.0))
		autopilot=data.get("return",false)
		landing_field=clampi(data.get("field",-1),-1,6)
		_final_stage=clampi(int(data.get("stage",0)),0,3)
		_holding=data.get("holding",Vector2(693,-865))
		_course=float(data.get("course",yaw))
		orbit_site=int(data.get("site",-1))
		orbiting=data.get("orbiting",false) and not grounded and not autopilot and Field.valid_pin(world,orbit_site)
		circling=orbiting and data.get("circling",false)
		_turn_sign=-1 if orbit_site%2 else 1
		_last_pin=Field.pin(world)
		_repass_in=float(data.get("pass",0.0))
		_repass_out=circling and data.get("outbound",false)
		_board()
		if data.get("tow",false) and gear.afloat(self):gear.request(self)
		searchlight=bool(data.get("searchlight",false))
		var candidate=int(data.get("search_id",-1))
		if searchlight and candidate in RESCUE_SITES and candidate not in rescues:
			search_id=candidate
			focus_time=clampf(float(data.get("focus",0.)),0.,LOCK_TIME)
		if data.get("survey",false) and not autopilot and not orbiting:
			survey=true
			gate_index=clampi(int(data.get("gate",0)),0,CHECKPOINTS.size()-1)
			elapsed=maxf(0.0,float(data.get("elapsed",0.0)))
	else:
		_visual(0)
		body.global_transform=model.global_transform

# --- Dynamics ---
func _ground_attitude():
	var basis=Basis(Vector3.UP,yaw)
	var fp=pos+basis*Vector3.FORWARD*1.72
	var bp=pos+basis*Vector3.BACK*.56
	var rp=bp+basis*Vector3.RIGHT*1.22
	var lp=bp+basis*Vector3.LEFT*1.22
	var h1=_above(rp)
	var h2=_above(lp)
	_gnd_pitch=clampf(atan2(_above(fp)-(h1+h2)*.5,2.28),-.29,.29)
	_gnd_roll=clampf(atan2(h1-h2,2.44),-.29,.29)

func _forward():
	return Vector3(-sin(yaw),0,-cos(yaw))

func _look_ahead(t):
	return _above(pos+_forward()*t)

func _elevation_guard(seconds):
	var high=-8.0
	for k in [0.0,.22,.56,.83,1.0]:
		var p=pos+_forward()*speed*seconds*k
		var h=_above(p)
		if p.x>4096.:h=Field.skyline(p.x,p.z,h)
		# The skyline and northern ramparts rise above the bare terrain.
		if maxf(abs(p.x),abs(p.z))<228.0:h=maxf(h,101)
		if world.ridge and world.ridge.zone(p.x,p.z,51.):h=maxf(world.ridge.crest(p.x)+30.,h)
		high=maxf(high,h)
	return high

func _alert_sound(s):
	_alert=s
	_redline=.54

func _emergency(reason):
	if g.testing:print("EMERGENCY ",reason," at ",pos)
	if not active:return
	g.sound("boom",-12,.69)
	_release()
	recall(HOME)
	g.player.position=HOME+Vector3(-3.35,.29,.0)
	g.player.velocity=Vector3.ZERO
	g.yaw=-PI*.5
	g.pitch=.036
	g.update_cam()
	g.notice(reason+"    ·    救援队已将你和飞机送回跑道",5.0)
	g.warning("紧急迫降    /    东郊机场")

func set_return(on):
	if on and (not active or grounded):return
	_orbit_off()
	_end_survey()
	autopilot=on
	_assist_height=0
	_final_stage=0
	_course=yaw
	landing_field=Field.port(world,pos) if on else -1
	if landing_field>=0:
		_zoom_reset()
		g.notice("塔台接管   /   "+Air.TITLES[landing_field]+"    ·    G 取消",3.)
		return
	_holding=Vector2(330+385*(1 if pos.x>=330 else -1),-899)
	if pos.z< -944 and abs(pos.x-330)<241:_final_stage=1
	_zoom_reset()
	g.notice("塔台接管   /   北侧进近，自动降落    G 取消" if on else "手动驾驶",3.0)

func _ground_run(dt):
	if gear.towing:
		gear.pull(self,dt)
		return
	var water=gear.afloat(self)
	var brake=g.down(KEY_S) or autopilot
	var power=g.down(KEY_W) or g.down(KEY_SHIFT)
	var steer=float(g.down(KEY_A))-float(g.down(KEY_D))
	var wet=_bed(pos.x,pos.z)<WATER+.16
	if wet:
		_emergency("驶入水域")
		return
	throttle=move_toward(throttle,1.0 if power and not brake else 0.0,dt*1.38)
	# Thrust, rolling drag and grade. The governor eases in during the first second.
	var pull=throttle*(6.98-.045*speed)-.64-.00216*speed*speed
	if not power:pull-=1.21
	pull-=9.81*sin(_gnd_pitch)
	if water:
		pull-=.66+.0056*speed*speed
		if speed>15.:pull+=1.43*smoothstep(15.,22.,speed)
		_hint="浮筒滑行" if speed<17. else "上滑水台"
	if brake:pull=-5.92 if water else -8.08
	if not power and speed<.42:pull=minf(pull,-1)
	speed=clampf(speed+dt*pull,.0,34.0)
	var turn=clampf(speed*.36,.0,1.0)*lerpf(1.04,.351,clampf(speed/24.0,.0,1.0))
	if autopilot:
		var direction=PI
		if landing_field>=0:direction=0. if landing_field==1 else Air.HEADINGS[landing_field]
		steer=clampf(wrapf(direction-yaw,-PI,PI)*3.45,-1,1)
	yaw=wrapf(yaw+dt*turn*steer,-PI,PI)
	var destination=pos+_forward()*speed*dt
	if not Bounds.contains(destination,10.):
		speed=0
		g.notice("已到巡逻边界，按 F9 可调回机场")
		return
	var height=_bed(destination.x,destination.z)
	if water and not Field.SAFE.has_point(Vector2(destination.x,destination.z)) and not Field.wet(destination.x,destination.z):
		speed=.0
		_alert_sound("水域边缘   ·   按 E 返回栈桥")
		return
	if height<WATER+.13:
		if speed>5:_emergency("驶入水域")
		else:
			speed=0
			_alert_sound("水岸  ·  禁止滑行")
		return
	if speed>0 and _blocked(destination,.4):
		if speed>8.7:_emergency("碰撞")
		else:
			speed=0
			_alert_sound("前方受阻    下机后可调回跑道")
		return
	pos=destination
	pos.y=height
	_ground_attitude()
	var rotate=clampf((speed-17.0)/(LIFT_OFF-17.0),0,1)
	if not power or brake:rotate=0
	pitch=lerpf(pitch,_gnd_pitch+rotate*.139,minf(1,dt*5.4))
	bank=lerpf(bank,_gnd_roll,minf(1,dt*6.5))
	_fast_ground=speed>8.1
	agl=0.0
	climb=0.0
	if _fast_ground:
		_shake=maxf(_shake,.026*speed/24.0)
		_wheel=fposmod(_wheel-speed*dt/.326,TAU)
	if autopilot and speed<.28:
		autopilot=false
		_final_stage=0
		speed=0.0
		g.notice("已收油停稳    E  滑行返港     W  水面起飞" if water else "已自动停稳    E  下机     W  再次起飞",4.2)
	if speed>=LIFT_OFF and throttle>.4 and not brake:
		grounded=false
		climb=4.82
		_assist_height=pos.y+58.0
		pos.y+=.093
		_guide_time=4.62

func _blocked(next,margin):
	if speed<.02:return false
	var f=_forward()
	var right=Vector3(-f.z,0,f.x)
	var motion=next-pos
	var dir=motion.normalized()
	if dir.length_squared()<.01:return false
	var len=motion.length()
	var nose=pos+Vector3.UP*(1.22+1.1*sin(pitch))
	# Leading edge and wingtip sweeps prevent crossing walls between ticks.
	var hit=g.ray(nose,dir,len+2.36+margin)
	if hit and hit.get("normal",Vector3.ZERO).y<.67:return true
	for x in [-5.12,-2.61,2.61,5.12]:
		var p=pos+Vector3.UP*(2.41+x*sin(bank))+right*x*cos(bank)
		hit=g.ray(p,dir,len+.68+margin)
		if hit and hit.get("normal",Vector3.ZERO).y<.71:return true
	return false


func _return_path():
	if landing_field>=0:return _regional_return()
	# Fly downwind, turn base well clear of the city, then catch the north approach.
	var horizontal=Vector2(pos.x,pos.z)
	var gate=Vector2(330,-890)
	var turnpoint=_holding if _final_stage==0 else gate
	var gap=horizontal.distance_to(turnpoint)
	var v=49.0
	var h=maxf(158.0,_elevation_guard(5.75)+62)
	var desired=clampf((h-pos.y)*.39,-17.0,18.0)
	if _final_stage<2:
		if gap<103:
			_final_stage+=1
			turnpoint=gate
		v=lerpf(31.0,51.0,smoothstep(127,494,gap))
		if _final_stage==1:v=minf(v,35)
		if pos.y<h-45:v=minf(v,34)
		_hint="返航   /   飞往机场" if _final_stage==0 else "返航   /   建立航线"
	if _final_stage>=2:
		var remain=maxf(.0,-pos.z-46)
		var progress=clampf(remain/843.0,.0,1.0)
		turnpoint=Vector2(330.0,pos.z+clampf(remain*.244,58,169))
		var desired_h=138*pow(progress,1.47)
		v=lerpf(22.25,35.25,smoothstep(155,710,remain))
		var terrain=maxf(_above(pos),_look_ahead(39))
		if pos.z< -270.0:
			desired_h=maxf(desired_h,terrain+lerpf(9,38,smoothstep(288,620,-pos.z)))
		elif pos.z< -196.0:desired_h=maxf(desired_h,terrain+7)
		h=desired_h
		desired=clampf((h-pos.y)*.61-.17*v*sqrt(progress),-19.6,17.0)
		if pos.y>h+66:v=minf(v,24.5)
		if pos.z> -216 and agl<19:
			desired=clampf((h-pos.y)*.74-.117*v*sqrt(progress),-3.62,.38)
			if pos.z> -86:desired=minf(desired,-1.24)
		_hint="返航   /   对正跑道 18"
		if pos.z> -168:
			_final_stage=3
			_hint="返航   /   末端进近"
		if pos.z> -20 and (abs(pos.x-330)>8.2 or agl>12):
			_final_stage=0
			_hint="复飞   /   重新进近"
			_assist_height=97
			desired=9.0
	_course=atan2(horizontal.x-turnpoint.x,horizontal.y-turnpoint.y)
	if _assist_height>pos.y+1:desired=maxf(desired,9)
	else:_assist_height=0
	return Vector2(v,desired)

func _boundary():
	var now=Vector2(pos.x,pos.z)
	var aim=pos+_forward()*maxf(120,speed*5.0)
	if not _escape and (not Bounds.contains(aim,12.)):
		_escape=true
		_boundary_yaw=atan2(now.x,now.y)
		_alert_sound("巡逻边界   /   自动转向")
	if _escape and abs(wrapf(_boundary_yaw-yaw,-PI,PI))<.119 and Bounds.contains(aim,16.):
		_escape=false
	if _escape:
		_course=_boundary_yaw
		_alert_sound("巡逻边界   /   自动转向")

func _air_run(dt):
	var brake=g.down(KEY_S)
	var lift=g.down(KEY_SPACE)
	var dive=g.down(KEY_CTRL)
	var power=g.down(KEY_W)
	var boost=g.down(KEY_SHIFT)
	var stick=float(g.down(KEY_A))-float(g.down(KEY_D))
	var target_speed=52.0 if power else 39.0
	if boost:target_speed=67.5
	if brake:target_speed=21.9
	var target_v=0.0
	_hint="保持平飞"
	if orbiting:
		var command=_patrol_path(dt)
		target_speed=command.x
		target_v=command.y
	elif not autopilot:
		if lift or dive:_assist_height=0
		if _assist_height>pos.y+.82:
			target_v=clampf((_assist_height-pos.y)*.37,1.18,8.39)
			_hint="自动爬升"
		else:_assist_height=0
		if lift:
			target_v=clampf(speed*.313,7.66,17.6)
			_hint="爬升"
		elif dive:
			target_v=-clampf(speed*.351,8.65,21.08)
			_hint="下降"
		elif brake and _assist_height==0:
			target_v=-minf(5.36,maxf(2.37,speed*.119))
			_hint="减速滑翔"
		if boost and not brake:_hint="高速巡航"
		# Ease the last metres for controllable field landings.
		if target_v<0 and agl<16:
			var limit=maxf(1.41,agl*.641)
			target_v=maxf(-limit,target_v)
			if speed<32:_hint="着陆拉平"
		# Forward terrain sensing backs up the manual controls. A deliberate descent still
		# reaches the ground, while mountains and the tall city skyline trigger a pull-up.
		var h=_elevation_guard(3.45)
		if h>pos.y+3.1 or (h>pos.y-11 and h>_above(pos)+7):
			target_v=maxf(target_v,clampf((h-pos.y+11)*.62,6,20.2))
			target_speed=minf(target_speed,37.1)
			_alert_sound("前方地势升高   /   自动拉升")
	else:
		var command=_return_path()
		target_speed=command.x
		target_v=command.y
	_boundary()
	if _escape:
		target_speed=minf(34.0,target_speed)
		target_v=maxf(target_v,clampf((_elevation_guard(3.1)+24-pos.y)*.6,.0,18.5))
	if autopilot or orbiting or _escape:
		var delta=wrapf(_course-yaw,-PI,PI)
		stick=clampf(delta*1.53,-1,1)
		if abs(delta)>1.11:target_speed=minf(30.4,target_speed)
		if _escape:stick=clampf(delta*2.4,-1,1)
	var desired_bank=stick*(1.016 if _escape else .851)
	if agl<7 and not _escape:desired_bank*=lerpf(.21,1.0,agl/7.0)
	bank=lerpf(bank,desired_bank,1-exp(-dt*(5.41 if autopilot or orbiting or _escape else 3.38)))
	var turn=clampf(15.26*tan(bank)/maxf(speed,20.5),-.875,.875)
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	var limit_y=Field.ceiling(pos) if pos.x>3328. else CEILING
	if pos.y>limit_y-20.0:
		target_v=minf(target_v,maxf(.0,(limit_y-pos.y)*.56))
		if lift:_alert_sound("已达巡航上限")
	throttle=lerpf(throttle,clampf((target_speed-16)/48.0+clampf(target_v*.024,-.24,.41),.13,1.0),1-exp(-dt*2.35))
	# Climb trades airspeed for altitude; drag rises with bank and a deployed flap.
	var target=clampf(target_speed-1.42*abs(bank)-target_v*.16,21.6,69)
	var response=7.8 if target>speed else 10.1
	speed=move_toward(speed,target,response*dt)
	climb=lerpf(climb,target_v,1-exp(-dt*(3.97 if agl<15 else 2.35)))
	var smoothed_pitch=atan2(climb,speed)+.028+.067*flap
	pitch=lerpf(pitch,clampf(smoothed_pitch,-.523,.562),1-exp(-dt*3.92))
	var next=pos+_forward()*speed*dt+Vector3.UP*climb*dt
	next.y=minf(next.y,maxf(pos.y,limit_y))
	# Do not teleport across opposite edges of the world.
	next=Bounds.clamp_position(next,4.)
	if _blocked(next,.14):
		_emergency("撞上障碍")
		return
	var terrain=_bed(next.x,next.z)
	agl=next.y-maxf(terrain,WATER)
	pos=next
	if agl<=.022:
		var afloat=Field.wet(pos.x,pos.z)
		if pos.x>4096. and pos.z< -1024. and not afloat and world.land.get("marches") and world.land.marches.water_at(pos.x,pos.z)>-7.9:
			_emergency("停靠水上机场请对正浮标航道")
			return
		if terrain<=WATER+.09:
			_emergency("水上迫降")
			return
		_ground_attitude()
		if speed>38.2 or abs(bank-_gnd_roll)>.48 or abs(_gnd_pitch)>.252 or abs(_gnd_roll)>.253 or climb< -7.63:
			_emergency("触地过重")
			return
		grounded=true
		_assist_height=0
		pos.y=terrain
		agl=0
		climb=0
		_shake=.33
		if afloat:
			if not autopilot:g.notice("浮筒已触水    按 S 减速    停稳 E 返回栈桥",3.18)
		else:
			g.sound("metal",-7,.49)
			if not autopilot:g.notice("主轮已触地    按住 S 刹车，停稳按 E 离机",3.18)
	elif agl<25 and speed>36.1 and climb< -2.2:
		_alert_sound("进近过快   /   按 S 减速")

func step(dt):
	_clock+=dt
	if not world.enabled:
		if body.collision_layer!=0:body.collision_layer=0
		return
	if not active and body.collision_layer!=1:body.collision_layer=1
	_payload_step(dt)
	sock.rotation.y=.97+.18*sin(_clock*.37)+.024*sin(_clock*2.67)
	sock.rotation.x=.15+.063*sin(_clock*1.6)+.028*cos(_clock*4.28)
	if not active:
		if rpm>.01:
			rpm=move_toward(rpm,0,dt*735)
			_visual(dt)
		return
	_guide_time=maxf(0.0,_guide_time-dt)
	_redline=maxf(.0,_redline-dt)
	if _redline<=0:_alert=""
	_shake=move_toward(_shake,0,dt*.94)
	var previous=pos
	if grounded:
		_hint="滑行" if speed>1 else "停稳"
		_ground_run(dt)
	else:
		_air_run(dt)
	if not active:return
	if survey:_survey_tick(previous,dt)
	air_time+=dt if not grounded else 0.0
	distance+=speed*dt
	var target_flap=clampf((35-speed)/12.0,0.0,1.0) if not grounded or speed>3 else 0.0
	flap=move_toward(flap,target_flap,dt*.58)
	rpm=move_toward(rpm,840+throttle*1845+sin(_clock*7)*8,dt*1900)
	var observe=(g.down(MOUSE_BUTTON_RIGHT) if g.testing else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) and not grounded
	if observe!=scanning:
		_zoom_reset()
		scanning=observe
	g.player.position=pos
	g.player.velocity=Vector3.ZERO
	g.yaw=yaw
	g.pitch=pitch
	_visual(dt)
	_camera(dt)
	_search_step(dt)
	_run_audio(dt)


func _visual(dt):
	var orient=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,bank)
	var bounce=sin(_clock*35.0)*.053*_shake
	model.global_transform=Transform3D(orient,pos+Vector3.UP*(HULL+bounce))
	gear.update(self,dt)
	var spin=fmod(rpm*TAU/60.0*dt,TAU)
	joints.Propeller.rotate_object_local(Vector3.BACK,-spin)
	if rpm>=140:
		prop_shader.set_shader_parameter("fade",.966*smoothstep(140,950,rpm))
		joints.Propeller.material_override=prop_shader
		joints.Propeller.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		joints.Propeller.material_override=null
		joints.Propeller.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	joints.PropBlur.visible=rpm>=580
	joints.Aviator.visible=active and not cockpit
	if cockpit:
		_attitude.set_shader_parameter("pitch",pitch)
		_attitude.set_shader_parameter("roll",bank)
	for side in ["L","R"]:
		joints["Flap"+side].rotation.x=flap*.39
		joints["Aileron"+side].rotation.x=bank*(.29 if side=="R" else -.29)
		joints["Elevator"+side].rotation.x=-pitch*.77
		joints["Wheel"+side].rotation.x=_wheel
		joints["Yoke"+side].rotation.z=bank*.61
	joints.Rudder.rotation.y=-bank*.34
	joints.WheelN.rotation.x=_wheel*1.31
	joints.KnotNeedle.rotation.z=2.331-4.65*speed*1.94384/200.0
	joints.RpmNeedle.rotation.z=2.331-4.65*rpm/3000.0
	joints.AltNeedle.rotation.z=2.331-4.65*fposmod(pos.y*3.28084,1000.0)/1000.0
	joints.ClimbNeedle.rotation.z=-clampf(climb*.105,-2.306,2.306)
	taxi.visible=active and (grounded or agl<73)
	cabin.visible=active
	lamp.visible=active and fposmod(_clock,1.38)<.13
	if active and (autopilot or abs(pos.x-330)<120):
		var slope=rad_to_deg(atan2(maxf(0,pos.y),maxf(1.0,-104-pos.z)))
		for j in lamps.size():
			lamps[j].material_override=_metal("fff8ce",.05,.4,3.12) if slope>4.27+j*.94 else _metal("ff4c27",.04,.33,3)

func _camera(dt):
	_hold-=dt
	if _hold<=0 and (not scanning or (searchlight and orbiting and orbit_site in RESCUE_SITES)):_look=_look.lerp(Vector2.ZERO,1-exp(-dt*3.38))
	_head=_head.lerp(_look,1-exp(-dt*17.4))
	_camera_yaw=lerp_angle(_camera_yaw,yaw,1-exp(-dt*5.82))
	var shake=Vector3(sin(_clock*33),sin(_clock*48),sin(_clock*26))*(_shake*.057+rpm*.00000042)
	var heading=Basis(Vector3.UP,yaw)
	var fov=63.0
	_payload_tracking=false
	tracking=false
	if scanning:
		# The survey optic is below and ahead of the engine. It is gyrostabilised in bank.
		var at=pos+Vector3.UP*(HULL-.416)+_forward()*2.65
		var parcel=_follow_parcel()
		var axes
		if parcel!=null and _hold<=0:
			_payload_tracking=true
			tracking=true
			at=pos-Vector3.UP*.29-_forward()*.43
			var t=parcel.time
			var opened=smoothstep(CHUTE_DELAY*.81,CHUTE_DELAY+.64,t)
			var target=parcel.body.global_position+Vector3.UP*(.42+3.12*opened)
			axes=Basis.looking_at((target-at).normalized(),Vector3.UP)
			fov=clampf(rad_to_deg(2*atan2(9,at.distance_to(target))),12.5,40.0)
		else:
			axes=_optic_basis(at)
			fov=32
		g.cam.global_transform=Transform3D(axes,at)
	elif cockpit:
		var orient=model.global_basis*Basis(Vector3.UP,_head.x)*Basis(Vector3.RIGHT,-.136+_head.y)
		g.cam.global_transform=Transform3D(orient,model.global_transform*(EYE+shake))
		fov=75.5
	else:
		# Horizon remains almost level; a small trailing roll conveys a coordinated turn.
		var velocity=clampf(speed/64.0,.0,1.0)
		var focus=pos+Vector3.UP*(HULL+.31-pitch*1.96)+_forward()*(2.24+velocity*1.24)
		var h=Basis(Vector3.UP,_camera_yaw+_head.x)
		var arm=Vector3(0,4.34+1.1*velocity,14.42+velocity*1.65)
		arm=Basis(Vector3.RIGHT,clampf(_head.y,-1.038,.297)+pitch*.21)*arm
		var eye=pos+Vector3.UP*HULL+h*arm+shake
		var from=pos+Vector3.UP*(HULL+.74)
		var ray=eye-from
		var hit=g.ray(from,ray.normalized(),ray.length())
		if hit and from.distance_to(hit.position)>2:eye=hit.position-ray.normalized()*.52
		eye.y=maxf(eye.y,_above(eye)+.72)
		g.cam.global_position=eye
		g.cam.look_at(focus)
		g.cam.rotate_object_local(Vector3.BACK,bank*.145)
		fov=lerpf(58.0,64.5,velocity)
	g.cam.fov=lerpf(g.cam.fov,fov,1-exp(-dt*10.18))

# --- Instruments. Main game paints the world waypoint and map separately. ---

func _scale(ui,x,y,val,increment,side):
	var center=Vector2(x,y)
	var start=floori(val/increment)
	for j in range(start-7,start+8):
		if j<0:continue
		var yy=y+(val/increment-j)*16.0
		if absf(yy-y)<18 or absf(yy-y)>105:continue
		var long_tick=j%5==0
		var col=Color("edf7e98a") if not long_tick else Color("f7fcf1")
		ui.draw_line(Vector2(x,yy),Vector2(x-side*(22 if long_tick else 10),yy),col,1.4)
		if long_tick:ui.txt("%d"%(j*increment),x-side*28,yy+5,14,col,ui.nums,2 if side>0 else 0,true)
	ui.box(x-83 if side==1 else x,y-21,83,42,Color("061820e6"))
	ui.box(x-3 if side==1 else x,y-21,3,42,ui.GREEN)
	ui.txt("%03d"%roundi(val),x-side*41,y+10,29,ui.WHITE,ui.nums,1)

func _crosshair(ui):
	var c=Vector2(800,450)
	ui.draw_arc(c,86,0,TAU,72,Color("c7f5dc77"),1,true)
	for d in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
		ui.draw_line(c+d*12,c+d*124,Color("111b20bd"),3.2,true)
		ui.draw_line(c+d*12,c+d*124,ui.WHITE,1.2,true)
		for j in [1,2,3]:
			var p=c+d*(j*17+15)
			ui.draw_line(p+d.orthogonal()*4,p-d.orthogonal()*4,ui.WHITE,1.2)
	ui.draw_circle(c,2.4,ui.RED)
	ui.txt("光学侦察   /   2.5×",800,308,18,ui.GREEN,ui.cn,1,true)
	var dir=-g.cam.global_basis.z
	var slant="—"
	if dir.y<-.016:
		var probe=g.cam.global_position
		var d=0.0
		for i in 115:
			var dy=probe.y-_above(probe)
			if dy<.79:
				slant="%dm"%roundi(d)
				break
			var stride=clampf(dy*.5,1,43)
			probe+=dir*stride
			d+=stride
			if not Bounds.contains(probe):break
	ui.txt("估距   "+slant,800,602,17,ui.WHITE,ui.cn,1,true)

func draw(ui):
	if not active:return
	if scanning and not _payload_tracking:_crosshair(ui)
	if world.get("airways"):world.airways.parcels.draw(ui,self)
	var left=Color("081b21d9")
	var mint=ui.GREEN
	var white=ui.WHITE
	var amber=ui.AMBER
	ui.box(48,286,101,320,Color("0c20279e"))
	ui.box(1451,286,101,320,Color("0c20279e"))
	ui.txt("空速",98,313,17,white,ui.cn,1,true)
	ui.txt("离地",1500,313,17,white,ui.cn,1,true)
	_scale(ui,144,445,speed*3.6,5,1)
	_scale(ui,1456,445,maxf(0,agl),10,-1)
	ui.txt("km/h",98,586,16,mint,ui.nums,1,true)
	ui.txt("m",1500,586,17,mint,ui.nums,1,true)
	var mode="光学侦察" if scanning else ("座舱" if cockpit else "追尾")
	var angle=posmod(roundi(-rad_to_deg(yaw)),360)
	ui.box(46,728,299,117,left)
	ui.box(46,728,4,117,mint)
	ui.txt("海燕   /   B-709",66,759,21,white)
	ui.txt(mode,321,758,17,mint,ui.cn,2)
	ui.txt("油门  %02d%%"%roundi(throttle*100),66,797,17,ui.ASH)
	ui.txt("%04d RPM"%roundi(rpm),325,797,17,white,ui.nums,2)
	ui.bar(67,814,257,7,throttle,amber)
	ui.box(1255,728,299,117,left)
	ui.txt("航向",1275,759,17,ui.ASH)
	ui.txt("%03d°"%angle,1378,761,22,white,ui.nums)
	ui.txt(_hint,1275,799,18,amber if autopilot else mint)
	ui.txt("升降  %+.1f m/s"%climb,1535,829,16,white,ui.cn,2)
	var controls="W 滑跑    S 刹车    A / D 转向    V 视角    H 计时训练    E 下机"
	if gear.afloat(self):controls="W  水面滑跑    S  减速    A / D  转向    V  视角    E  返回栈桥"
	if not grounded:
		controls="A / D 转弯   空格升   Ctrl 降   Shift 加速   S 减速   V 视角   H 训练   Q 巡航   G 返航   M 地图"
	if orbiting:controls="Q 恢复手动       按住右键跟踪目标       B 空投       V 视角       G 返航       M 地图"
	if orbiting and searchlight and orbit_site in RESCUE_SITES:controls="右键 锁定信号    F 通报位置    J 下一处    L 探照灯    Q 手动    G 返航    M 舆图"
	if autopilot:controls="塔台自动引导     G 手动    Shift 快速巡航    V 视角    鼠标观察    按住右键侦察" if landing_field>=4 else "塔台自动引导       G 切回手动       V 切换视角       鼠标观察       按住右键侦察"
	if survey:controls="W 加油    Shift 加速    A / D 转弯    空格爬升    Ctrl 下降    V 视角    H 退出训练"
	ui.box(391,799,818,46,Color("07161dbe"))
	ui.txt(controls,800,828,17,white,ui.cn,1)
	var tip=""
	var color=mint
	if survey:_survey_overlay(ui)
	else:
		if not (searchlight and orbiting and orbit_site in RESCUE_SITES):_drop_overlay(ui)
		_search_ui(ui)
	if _alert!="":
		tip=_alert
		color=ui.RED
	elif g.msg_time>0 or survey:pass
	elif grounded and not autopilot:
		if speed>.74:tip="抬轮速度   90 km/h    ·    按住 W 直至离地"
		elif gear.afloat(self):tip="浮筒已展开    ·    W 水面起飞    /    E 返回栈桥"
		else:tip="停稳    ·    W 自动滑跑起飞    /    E 下机"
		if gear.towing:tip="滑行返港   ·   E 跳过并靠岸"
	elif not autopilot and not orbiting and _guide_time>0:tip="松开按键自动平飞     按住右键，拖动鼠标俯瞰巡逻区"
	elif not autopilot and agl<36 and speed<36:tip="保持机翼水平    按住 S 缓降，接地后继续制动"
	if tip!="":
		ui.box(477,705,646,43,Color("071920cc"))
		ui.txt(tip,800,733,18,color,ui.cn,1)

# --- Patrol guidance and stabilised observation ---
func _location(n):
	var site=Field.location(world,n)
	return Vector3(site.x,_above(Vector3(site.x,0,site.y)),site.y)

func _flat_distance(a,b):
	return Vector2(a.x-b.x,a.z-b.z).length()

func target_site():
	if orbiting and orbit_site in DROP_SITES and orbit_site not in served:return orbit_site
	if int(world.selected) in DROP_SITES and int(world.selected) not in served:return int(world.selected)
	var best=-1
	var d=INF
	for n in DROP_SITES:
		if n in served:continue
		var gap=_flat_distance(_location(n),pos)
		if gap<d:
			best=n
			d=gap
	return best

func _orbit_off():
	orbiting=false
	orbit_site=-1
	circling=false
	tracking=false
	_repass_in=0.0
	_repass_out=false
	_approach_h=0.0

func set_patrol(on,override_site=-1):
	if not on:
		_orbit_off()
		g.notice("已退出盘旋    /    手动驾驶",2.1)
		return
	if grounded or not active:return
	var pin=Field.pin(world)
	orbit_site=pin if pin>=0 else target_site()
	if override_site>=0:orbit_site=override_site
	if not Field.valid_pin(world,orbit_site):
		g.notice("先在地图上选择巡逻地点")
		return
	autopilot=false
	_end_survey()
	_assist_height=0.0
	_repass_in=0.0
	_repass_out=false
	orbiting=true
	circling=false
	_approach_h=pos.y
	_turn_sign=-1 if orbit_site%2 else 1
	_last_pin=Field.pin(world)
	_guide_time=0
	_hold=0
	_zoom_reset()
	g.notice("航向   "+world.site_name(orbit_site)+"    /    抵达后自动盘旋，Q 取消",3.3)

func _patrol_path(dt):
	if _last_pin!=Field.pin(world):
		_last_pin=Field.pin(world)
		if _last_pin>=0 and _last_pin!=orbit_site:set_patrol(true)
	var point=_location(orbit_site)
	var spacing=_flat_distance(pos,point)
	var provision=orbit_site in DROP_SITES and orbit_site not in served and cargo>0
	var bearing=point-pos
	var radius=141.0 if orbit_site==0 else _circuit_radius
	var want=lerpf(33.5, 50.0,smoothstep(153,597,spacing))
	var h=maxf(_elevation_guard(5.65)+77.0,point.y+99.0)
	if orbit_site==0:h=maxf(h,186)
	if provision and not circling:
		# Anticipate parachute drift to fly a release pass upwind of the camp.
		bearing-=wind*clampf(eta-.82,0,19.5)
	if not circling and spacing<(42 if provision else radius*.76):
		circling=true
		_repass_in=10.5
		_repass_out=false
	if circling and provision and not _on_the_way(orbit_site):
		# A missed window should produce a new release pass, never an endless orbit.
		_repass_in=maxf(0,_repass_in-dt)
		if _repass_in<=0 and not _repass_out:
			_repass_out=true
			_course=yaw
		if _repass_out and spacing>235:
			_repass_out=false
			circling=false
	elif not provision:_repass_out=false
	if _repass_out:
		want=32.0
		_hint="复飞   /   重新对准营地"
	elif circling:
		want=30.5
		# Tangential steering with radial error feedback keeps the site in view.
		_course=atan2(-bearing.x,-bearing.z)+_turn_sign*(PI*.5-atan((spacing-radius)*1.6/radius))
		_hint="定点盘旋" if not provision or _on_the_way(orbit_site) else "错过投送   /   %d 秒后复飞"%ceili(_repass_in)
		if spacing>radius*2.25:circling=false
	else:
		_course=atan2(-bearing.x,-bearing.z)
		_hint="巡航中"
	_approach_h=maxf(h,_approach_h-dt*6.5)
	var up=clampf((_approach_h-pos.y)*.41,-17.0,19.4)
	if up>11.5 or abs(wrapf(yaw-_course,-PI,PI))>1.026:want=minf(want,32.0)
	return Vector2(want,up)

func _optic_basis(at):
	if world.get("airways") and _hold<=.0:
		var mail=world.airways.parcels.target(self)
		if mail!=null and Vector2(mail.x-at.x,mail.z-at.z).length_squared()>1.:
			tracking=true
			return Basis.looking_at(at.direction_to(mail),Vector3.UP)
	var rescue_tracking=searchlight and orbit_site in RESCUE_SITES and orbit_site not in rescues
	tracking=orbiting and (_hold<=0 or rescue_tracking) and orbit_site>=0
	if tracking:
		var direction=_location(orbit_site)+Vector3.UP*2.2-at
		if rescue_tracking:direction=_distress_point(orbit_site)-at
		if abs(direction.x)+abs(direction.z)>.02:
			var aim=Basis.looking_at(direction.normalized(),Vector3.UP)
			if rescue_tracking:aim=aim*Basis(Vector3.UP,_head.x)*Basis(Vector3.RIGHT,_head.y)
			return aim
	return Basis(Vector3.UP,yaw+_head.x)*Basis(Vector3.RIGHT,clampf(-.839+_head.y,-1.492,.21))

# --- Air supply loads. The predictor and the visible crate evaluate the same trajectory. ---
func _reset_cargo():
	for parcel in _parcels:
		if is_instance_valid(parcel.body):parcel.body.queue_free()
	_parcels.clear()
	cargo=CAPACITY
	served.clear()
	rounds=0
	_next_refill=0
	_drop_cooldown=0
	_next_forecast=0
	drop_error=0
	eta=0
	predicted=Vector3.ZERO
	wind=Vector3.ZERO

func _save_cargo():
	var loads=[]
	for entry in _parcels:
		if entry.time>entry.path.dt:continue
		loads.append({"path":entry.path,"time":entry.time})
	return {"cargo":cargo,"served":served.duplicate(),"rounds":rounds,"loads":loads}

func _restore_cargo(data):
	cargo=clampi(int(data.get("cargo",CAPACITY)),0,CAPACITY)
	for n in data.get("served",[]):
		if int(n) in DROP_SITES and int(n) not in served:served.append(int(n))
	rounds=maxi(0,int(data.get("rounds",0)))
	for load_info in data.get("loads",[]):
		if _parcels.size()>=CAPACITY:break
		if load_info.has("path") and load_info.time<load_info.path.dt:_spawn_parcel(load_info.path,load_info.time)

func _follow_parcel():
	for j in range(_parcels.size()-1,-1,-1):
		var item=_parcels[j]
		if item.time>=.61 and item.time<item.path.dt+1.16:return item
	return null

func _on_the_way(n):
	if _parcels.is_empty() or n<0:return false
	var point=_location(n)
	for item in _parcels:
		if item.time<item.path.dt and _flat_distance(item.path.landing,point)<=DROP_RADIUS:return true
	return false

func drop_ready():
	return active and not grounded and agl>=RELEASE_FLOOR and agl<=RELEASE_LIMIT and cargo>0 and _drop_cooldown<=.0 and served.size()<DROP_SITES.size()

func _trajectory(launch,t):
	# Air resistance is low during release. Inflation then kills forward velocity;
	# once open, the canopy glides down at 8.6 m/s with the release-point wind.
	var p=launch.p
	var e=minf(t,CHUTE_DELAY)
	var glide=(1.0-exp(-.108*e))/.108
	p+=launch.wind*e+(launch.v-launch.wind)*glide
	p.y+=launch.vy*e-4.905*e*e
	var d=maxf(0,t-CHUTE_DELAY)
	if d>0:
		p+=launch.wind*d+(launch.v-launch.wind)*exp(-.108*e)*(1.-exp(-1.21*d))/1.21
		p.y+=-8.6*d+(launch.vy-9.81*e+8.6)*(1.-exp(-2.15*d))/2.15
	return p

func _calculate_drop():
	var start=pos+Vector3.UP*(HULL-.915)-_forward()*.221
	var launch={"p":start,"v":_forward()*speed*SPEED_RETAIN,"vy":climb-1.47,"wind":wind,"angle":yaw}
	var hi=0.0
	var lo=0.0
	var p=start
	for j in 256:
		if p.y<=_above(p):break
		lo=hi
		hi+=.32
		p=_trajectory(launch,hi)
	for j in 9:
		var t=(lo+hi)*.5
		p=_trajectory(launch,t)
		if p.y>_above(p):lo=t
		else:hi=t
	launch.dt=hi
	launch.landing=_trajectory(launch,hi)
	return launch

func _spawn_parcel(path,t):
	var package=_pod_scene.instantiate()
	world.root.add_child(package)
	package.global_position=_trajectory(path,t)
	var cloth=package.find_child("Canopy",true,false)
	_parcels.append({"path":path,"body":package,"canopy":cloth,"time":t})
	_parcel_pose(_parcels.back())

func _parcel_pose(parcel):
	var t=parcel.time
	var path=parcel.path
	var canopy=parcel.canopy
	var body_node=parcel.body
	var airborne=t<path.dt
	var opened=smoothstep(CHUTE_DELAY*.81,CHUTE_DELAY+.64,t)
	var sway=sin(t*2.876+path.angle)*.092
	body_node.global_position=_trajectory(path,minf(t,path.dt))
	body_node.rotation.y=path.angle+.17*sin(t*1.07)
	body_node.rotation.z=sway*opened
	body_node.rotation.x=(.15-.113*sin(t*1.59))*(1.-opened)+.51*sway
	if airborne:
		canopy.visible=opened>.003
		canopy.scale=Vector3(maxf(.014,opened),maxf(.074,sqrt(opened)),maxf(.014,opened))
		canopy.rotation.z=-sway*.47
	else:
		var age=t-path.dt
		var fall=smoothstep(0,1.65,age)
		body_node.rotation.z=0
		body_node.rotation.x=0
		body_node.rotation.y=path.angle
		canopy.visible=age<1.65
		canopy.rotation.z=-fall*1.29
		canopy.scale=Vector3.ONE*maxf(.01,1-fall)

func release():
	if not active:return
	if grounded or agl<RELEASE_FLOOR:
		g.notice("开伞高度不够   /   离地至少 25 米")
		return
	if agl>RELEASE_LIMIT:
		g.notice("请下降到离地 260 米以下，减少风偏")
		return
	if served.size()==DROP_SITES.size():
		g.notice("本轮各营地都已收到物资，返航后可开始下一轮")
		return
	if cargo<=0:
		g.notice("货舱已空    ·    按 G 返回机场补给")
		return
	if _drop_cooldown>0:return
	var path=_calculate_drop()
	for n in DROP_SITES:
		if _flat_distance(path.landing,_location(n))>DROP_RADIUS:continue
		if n in served or _on_the_way(n):
			g.notice("该营地已安排投送，医疗箱仍在货舱")
			return
	_drop_cooldown=1.1
	cargo-=1
	_spawn_parcel(path,0.0)
	g.sound("place",-5,.71)
	g.notice("医疗箱已投出    /    %.1f 秒后落地，按住右键跟拍"%path.dt,2.54)

func _settle(path):
	var hit=-1
	var nearest=INF
	for i in DROP_SITES:
		var gap=_flat_distance(path.landing,_location(i))
		if gap<nearest:
			nearest=gap
			hit=i
	if hit<0 or nearest>DROP_RADIUS:
		g.notice("投送偏离营地   /   距最近营地 %d 米"%roundi(nearest),3.5)
		return
	if hit in served:
		g.notice(world.site_name(hit)+" 本轮已获救济，请支援其他营地",3.7)
		return
	served.append(hit)
	g.scrap+=45
	var supplies="零件 +45"
	if g.camp.enabled:
		g.camp.d.food+=6
		g.camp.d.pop+=1
		g.rescued=g.camp.d.pop
		supplies+="    口粮 +6    居民 +1"
	else:g.rescued+=1
	g.points(120 if nearest<12 else 70)
	g.sound("rank",-5,1.18)
	g.notice(world.site_name(hit)+" 收货   ·   误差 %d 米    "%roundi(nearest)+supplies,4.46)
	if served.size()==DROP_SITES.size():
		rounds+=1
		g.warning("第 %d 轮空中救援完成    /    全部营地已获补给"%rounds)
	g.save()

func _payload_step(dt):
	_drop_cooldown=maxf(0,_drop_cooldown-dt)
	_next_forecast-=dt
	var heading=.97+.18*sin(_clock*.37)+.024*sin(_clock*2.67)
	wind=Vector3(sin(heading),0,cos(heading))*(2.64+.74*sin(_clock*.19)+.29*cos(_clock*.34))
	if active and not grounded and _next_forecast<=0:
		_next_forecast=.095
		var site=target_site()
		if site>=0 and agl>4.0:
			var path=_calculate_drop()
			predicted=path.landing
			eta=path.dt
			drop_error=_flat_distance(predicted,_location(site))
		else:drop_error=INF
	for item in _parcels.duplicate():
		var old=item.time
		item.time+=dt
		_parcel_pose(item)
		if old<item.path.dt and item.time>=item.path.dt:
			_settle(item.path)
		if item.time>item.path.dt+8.0:
			item.body.queue_free()
			_parcels.erase(item)
	if grounded and speed<1.0 and ((abs(pos.x-330)<22 and abs(pos.z)<190) or Air.field(pos)>=0) and (cargo<CAPACITY or served.size()==DROP_SITES.size()):
		_next_refill+=dt
		if _next_refill>=1.44:
			cargo=CAPACITY
			_next_refill=0
			if served.size()==DROP_SITES.size():served.clear()
			g.notice("地勤已装载 3 箱医疗物资    /    M 选点，升空后按 Q 巡航",3.5)
			g.sound("load",-5,.76)
			g.save()
	else:_next_refill=0

func _drop_overlay(ui):
	var n=target_site()
	var col=ui.ASH
	var label="空投   %d / 3    ·    已送达 %d / 6"%[cargo,served.size()]
	var watching=_follow_parcel()
	var in_range=drop_ready() and drop_error<=DROP_RADIUS and not _on_the_way(n)
	if watching!=null and watching.time<watching.path.dt:
		label="医疗箱下降    /    %.1f 秒后落地    ·    按住右键跟拍"%(watching.path.dt-watching.time)
		if _payload_tracking:label="跟拍中    /    %.1f 秒后落地    ·    松开右键返回"%(watching.path.dt-watching.time)
		col=ui.GREEN
	elif n>=0 and not grounded and not autopilot:
		if orbiting and orbit_site in served:
			label=world.site_name(orbit_site)+" 已送达    /    "+("M  选择下个营地" if cargo>0 else "G  返航补给")
		elif orbiting and orbit_site not in DROP_SITES:
			label="Q 巡航    "+world.site_name(orbit_site)+"    /    右键观测"
		elif cargo==0:label="医疗箱已用完    /    按 G 返航补给"
		else:
			label="B  空投  ×%d     %s"%[cargo,world.site_name(n)]
			if agl<RELEASE_FLOOR or agl>RELEASE_LIMIT:
				label+="    ·    离地 25–260 m"
			else:
				label+="    /    预计偏差 %d m    风速 %.1f m/s"%[roundi(drop_error),wind.length()]
				col=ui.GREEN if in_range else ui.WHITE
	elif n<0:label="本轮已全线送达    /    G 返航补给"
	if _alert=="" and g.msg_time<=0 and not grounded and not autopilot and _guide_time<=0 and not (agl<36 and speed<36):
		ui.box(466,705,668,43,Color("071920d9"))
		ui.txt(label,800,733,18,col,ui.cn,1)
	if grounded or not drop_ready() or n<0 or _payload_tracking or _on_the_way(n):return
	if orbiting and (orbit_site in served or orbit_site not in DROP_SITES):return
	if not g.cam.is_position_behind(predicted):
		var p=g.cam.unproject_position(predicted+Vector3.UP*.26)-ui.origin
		if p.x>162 and p.x<1438 and p.y>148 and p.y<670 and _flat_distance(pos,predicted)>3:
			var size=13+.91*sin(_clock*5)
			var color=ui.GREEN if in_range else ui.AMBER
			ui.draw_arc(p,size,0,TAU,44,Color("101b1b99"),4.1,true)
			ui.draw_arc(p,size,0,TAU,44,color,1.7,true)
			ui.draw_circle(p,2.37,color)
			ui.txt("落点",p.x+23,p.y+6,16,color,ui.cn,0,true)
	if in_range:
		ui.box(666,174,268,43,Color("0b2426dd"))
		ui.txt("B    投送窗口    ±40 m",800,202,18,ui.GREEN,ui.cn,1)
# --- Opt-in low-level survey training. These are pilot HUD cues, never physical hoops. ---
const CHECKPOINTS=[
	Vector3(330,55,-166),Vector3(360,100,-510),Vector3(612,133,-750),
	Vector3(1040,201,-880),Vector3(1420,209,-689),Vector3(1640,184,-338),
	Vector3(1670,149,99),Vector3(1540,104,542),Vector3(1120,119,823),
	Vector3(694,86,760),Vector3(385,92,528),Vector3(330,55,163)]
const RING_RADIUS=52.0
const TARGET_TIME=145.0
var best_time=0.0
var survey=false
var gate_index=0
var elapsed=0.0
var surveys=0
var _pulse=0.0

func _end_survey():
	survey=false
	gate_index=0
	elapsed=0.0
	_pulse=0

func _toggle_survey():
	if survey:
		_end_survey()
		g.notice("已结束本次飞行训练")
		return
	if autopilot and grounded and speed>.25:
		g.notice("等待自动制动结束再按 H 开始训练")
		return
	autopilot=false
	_final_stage=0
	_orbit_off()
	_end_survey()
	survey=true
	g.notice("东海岸勘测    ·    手动穿越 12 个导航环，穿过第一个环开始计时",3.8)

func _gate_normal(idx):
	var a=CHECKPOINTS[maxi(0,idx-1)]
	var b=CHECKPOINTS[mini(CHECKPOINTS.size()-1,idx+1)]
	return Vector3(b.x-a.x,0,b.z-a.z).normalized()

func _survey_tick(previous,dt):
	_pulse=maxf(0.0,_pulse-dt)
	if gate_index>0:elapsed+=dt
	if grounded:
		if gate_index>0:
			_end_survey()
			g.notice("已着陆    ·    勘测训练结束")
		return
	# Sweep against the actual navigation plane. Passing beside or above it does not score.
	var axis=_gate_normal(gate_index)
	var p=CHECKPOINTS[gate_index]
	var a=(previous-p).dot(axis)
	var b=(pos-p).dot(axis)
	if a*b>0 or absf(a-b)<.00001:return
	var center=previous.lerp(pos,a/(a-b))
	if center.distance_squared_to(p)>RING_RADIUS*RING_RADIUS:return
	gate_index+=1
	_pulse=.86
	if gate_index<CHECKPOINTS.size():
		g.sound("ping",-6,.88+gate_index*.042)
		return
	var record=best_time==0 or elapsed<best_time
	var fast=elapsed<=TARGET_TIME
	var reward=(65 if fast else 25)+(45 if record else 0)
	if record:best_time=elapsed
	surveys+=1
	g.scrap+=reward
	g.points(140 if fast else 70)
	g.sound("rank",-4,1.21)
	var result="新纪录" if record else ("限时达成" if fast else "训练完成")
	g.notice("勘测"+result+"    %.2f 秒    /    最佳 %.2f 秒    零件 +%d"%[elapsed,best_time,reward],5.2)
	_end_survey()
	g.save()

func _project_ring(ui,idx,main):
	if idx>=CHECKPOINTS.size():return
	var p=CHECKPOINTS[idx]
	var axis=_gate_normal(idx)
	var side=axis.cross(Vector3.UP)
	var depth=-g.cam.global_basis.z
	var eye=g.cam.global_position
	var col=ui.AMBER if main else Color("80f5c48f")
	var line=PackedVector2Array()
	for j in 81:
		var t=j*TAU/80.0
		var q=p+RING_RADIUS*(side*cos(t)+Vector3.UP*sin(t))
		if depth.dot(q-eye)<3.7:
			if line.size()>1:_draw_segment(ui,line,col,main)
			line.clear()
			continue
		var uv=g.cam.unproject_position(q)-ui.origin
		line.append(uv)
		if main and j%10==0:
			var inner=g.cam.unproject_position(q.lerp(p,.086))-ui.origin
			ui.draw_line(uv,inner,Color("13202ec2"),5.6,true)
			ui.draw_line(uv,inner,ui.WHITE,2.75,true)
	if line.size()>1:_draw_segment(ui,line,col,main)
	if depth.dot(p-eye)<14:return
	var projected=g.cam.unproject_position(p)-ui.origin
	if projected.x<190 or projected.x>1410 or projected.y<219 or projected.y>677:return
	if main:
		ui.draw_circle(projected,4.0,Color("201e19bf"))
		ui.draw_circle(projected,2.15,col)
	elif pos.distance_squared_to(p)<1400*1400:
		ui.txt("%02d"%(idx+1),projected.x,projected.y+6,17,col,ui.nums,1,true)

func _draw_segment(ui,line,col,main):
	ui.draw_polyline(line,Color("1019179f") if main else Color("111b1955"),6.6 if main else 3.12,true)
	ui.draw_polyline(line,col,3.75 if main else 1.75,true)

func _flight_marker(ui,target):
	if grounded or scanning:return
	var v=_forward()*speed+Vector3.UP*climb
	var forward=_gate_normal(gate_index)
	var dot=forward.dot(v)
	var time_left=forward.dot(target-pos)/dot if absf(dot)>.15 else -1.0
	var aim=pos+v*clampf(time_left,1.4,12.0)
	if g.cam.is_position_behind(aim):return
	var center=g.cam.unproject_position(aim)-ui.origin
	if center.x<190 or center.x>1410 or center.y<52 or center.y>682:return
	var aligned=time_left>0.0 and (pos+v*time_left).distance_to(target)<RING_RADIUS
	var direction=ui.GREEN if aligned else ui.WHITE
	ui.draw_arc(center,7.25,0,TAU,21,Color("13231fdd"),4.75,true)
	ui.draw_arc(center,7.25,0,TAU,21,direction,2.1,true)
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP]:
		var q=center+axis*7
		var r=center+axis*(15 if axis==Vector2.UP else 22)
		ui.draw_line(q,r,Color("13231fdd"),5.1,true)
		ui.draw_line(q,r,direction,2.1,true)

func _survey_overlay(ui):
	_project_ring(ui,gate_index+1,false)
	_project_ring(ui,gate_index,true)
	var p=CHECKPOINTS[gate_index]
	var heading=wrapf(atan2(pos.x-p.x,pos.z-p.z)-yaw,-PI,PI)
	var gap=roundi(pos.distance_to(p))
	var rise=p.y-pos.y
	var turn="保持方向" if absf(heading)<.077 else ("向左 " if heading>0 else "向右 ")+"%d°"%roundi(absf(rad_to_deg(heading)))
	var climb_cue="高度合适" if absf(rise)<17 else ("爬升 " if rise>0 else "下降 ")+"%d m"%roundi(absf(rise))
	var timing="待起飞" if grounded else "穿环开始"
	if gate_index>0:timing="%.1f s / 145 s"%elapsed
	var color=ui.GREEN if elapsed<=TARGET_TIME else ui.AMBER
	_flight_marker(ui,p)
	ui.box(48,158,414,61,Color("081c21e3"))
	ui.txt("东海岸勘测    %02d / 12"%(gate_index+1),66,188,19,ui.WHITE)
	ui.txt(timing,442,188,19,color,ui.cn,2)
	for k in CHECKPOINTS.size():
		ui.box(66+31.6*k,201,28,5,ui.GREEN if k<gate_index else (ui.AMBER if k==gate_index else Color("bbc7cd44")))
	if _pulse>0:
		ui.txt("测点 %02d   通过"%gate_index,252,252,21,Color(0.6,1.0,.77,minf(1,_pulse*5)),ui.cn,1,true)
	if _alert=="" and g.msg_time<=0:
		var detail="下个测点  %d m    ·    %s    /    %s"%[gap,turn,climb_cue]
		if grounded:detail="按住 W 起飞    /    目标 145 秒    /    个人最佳  "+("%.2f 秒"%best_time if best_time>0 else "—")
		ui.box(498,705,604,43,Color("071920d9"))
		ui.txt(detail,800,733,18,ui.WHITE,ui.cn,1)

# The artificial horizon below the windscreen responds to the aircraft body in real time.
func _make_attitude():
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, cull_back;
uniform float pitch;
uniform float roll;
void fragment(){
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	if(r>1.0){ discard; }
	float c=cos(roll);
	float s=sin(roll);
	vec2 a=vec2(c*p.x+s*p.y,-s*p.x+c*p.y);
	a.y-=pitch*1.65;
	vec3 color=mix(vec3(.046,.165,.314),vec3(.282,.108,.044),smoothstep(-.025,.025,a.y));
	vec3 ivory=vec3(.85,.88,.77);
	float horizon=1.0-smoothstep(.009,.027,abs(a.y));
	float ticks=(1.0-smoothstep(.008,.022,abs(mod(a.y+.120,.24)-.12)))*(1.0-smoothstep(.19,.215,abs(a.x)));
	color=mix(color,ivory,max(ticks,horizon));
	color*=1.0-.27*r*r;
	float marker=abs(p.y)-.035;
	marker=max(marker,max(abs(p.x)-.55,.14-abs(p.x)));
	marker=min(marker,r-.054);
	color=mix(color,vec3(1.,.465,.085),1.0-smoothstep(-.008,.012,marker));
	ALBEDO=color;
}
"""
	_attitude=ShaderMaterial.new()
	_attitude.shader=shader
	var p=Vector3((514.0/2048.0-.5)*1.149,.331-.433*245.0/768.0,-.6905)
	var screen=QuadMesh.new()
	screen.size=Vector2(.142,.142)
	var dial=_part(model,screen,p,Vector3.ONE,_attitude)
	dial.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --- Search and rescue. The underside gimbal follows the observer, never the chase camera. ---
const RESCUE_SITES=[2,3,5,8,13]
const LOCK_TIME=2.4
const RESCUE_MESSAGES={
	2:"风车下的两名巡田人已收到回航指引",
	3:"搜救车已接上观测站的值班员",
	5:"守灯人已登上救援艇",
	8:"山谷里的药师已撤离",
	13:"中继塔的报务员已搭乘雪橇返程"}
var searchlight=false
var rescues:Array[int]=[]
var search_id=-1
var focus_time=0.
var _gimbal:SpotLight3D
var _shaft:MeshInstance3D
var _halo:MeshInstance3D
var _flare:OmniLight3D
var _signal_pos={}
var _beam_gain=.0
var _lit_target=false
var _locked=false
var _axis=Vector3.DOWN
var _distance_to_signal=INF

func _mount_searchlight():
	_gimbal=SpotLight3D.new()
	_gimbal.name="RescueSearchlight"
	_gimbal.light_color=Color("ffd6a0")
	_gimbal.spot_range=332.
	_gimbal.spot_angle=9.1
	_gimbal.spot_attenuation=1.24
	_gimbal.spot_angle_attenuation=1.34
	_gimbal.light_energy=0.
	_gimbal.shadow_enabled=true
	_gimbal.shadow_bias=.036
	_gimbal.light_volumetric_fog_energy=.054
	world.root.add_child(_gimbal)
	# A low-opacity scattering lobe is also visible in environments with volumetric fog off.
	var fog=Shader.new()
	fog.code="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float gain=0.0;
varying vec3 origin;
varying vec3 beam_vector;
void vertex(){
	origin=(MODELVIEW_MATRIX*vec4(0.,.5,0.,1.)).xyz;
	beam_vector=(MODELVIEW_MATRIX*vec4(0.,-1.,0.,0.)).xyz;
}
void fragment(){
	vec3 ray=-VIEW;
	float projected=dot(ray,beam_vector);
	float den=max(.0001,dot(beam_vector,beam_vector)-projected*projected);
	float t=clamp((dot(ray,origin)*projected-dot(origin,beam_vector))/den,.003,1.);
	vec3 q=origin+beam_vector*t;
	float radius=max(.06,length(beam_vector)*(.00065+.14535*t));
	float fraction=length(q-ray*dot(ray,q))/radius;
	float soft=1.-smoothstep(.015,1.,fraction);
	ALBEDO=vec3(.95,.594,.281);
	ALPHA=gain*soft*mix(.0098,.0016,sqrt(t));
}
"""
	var cone=CylinderMesh.new()
	cone.height=1.
	cone.top_radius=.00065
	cone.bottom_radius=.146
	cone.cap_top=false
	cone.cap_bottom=false
	cone.radial_segments=40
	var mist=ShaderMaterial.new()
	mist.shader=fog
	_shaft=_part(_gimbal,cone,Vector3.ZERO,Vector3.ONE,mist,Vector3(PI*.5,0,0))
	_shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flare=OmniLight3D.new()
	_flare.name="RescueFlare"
	_flare.light_color=Color("ff7832")
	_flare.omni_range=11.
	_flare.light_energy=3.2
	world.root.add_child(_flare)
	var glow=Shader.new()
	glow.code="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float flash=1.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 q=(UV-.5)*2.;
	float r=length(q);
	float center=1.-smoothstep(.0,.106,r);
	float beam=exp(-abs(q.y)*92.)*exp(-abs(q.x)*4.1);
	float halo=exp(-r*5.61);
	ALBEDO=mix(vec3(1.,.16,.033),vec3(1.,.81,.52),center);
	ALPHA=(3.1*center+halo*2.3+beam)*flash;
}
"""
	var cloth=ShaderMaterial.new()
	cloth.shader=glow
	var face=QuadMesh.new()
	face.size=Vector2(10.,10.)
	_halo=_part(_flare,face,Vector3.ZERO,Vector3.ONE,cloth)
	_halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.extra_cull_margin=6.
	_search_off()

func _search_off():
	searchlight=false
	search_id=-1
	focus_time=0
	_locked=false
	_lit_target=false
	_beam_gain=0
	_gimbal.light_energy=0.
	_gimbal.visible=false
	_flare.visible=false

func _toggle_searchlight():
	searchlight=not searchlight
	if not searchlight:
		focus_time=0.
		_lit_target=false
		_locked=false
		_flare.visible=false
	g.sound("click",-5,.76)
	g.notice("暖光搜索灯已开启    /    J 飞向求救信号，按住右键搜索" if searchlight else "搜索灯关闭",2.75)

func _distress_point(n):
	if not _signal_pos.has(n):
		# Pick a clearing away from the main building footprint. A vertical
		# sounding puts the flare above structures if a roof occupies this point.
		var offset=Vector3(17.,0.,12.).rotated(Vector3.UP,n*.67)
		var p=_location(n)+offset
		p.y=_above(p)
		var hit=g.ray(p+Vector3.UP*49.,Vector3.DOWN,51.)
		if hit:p.y=maxf(p.y,hit.position.y)
		_signal_pos[n]=p+Vector3.UP*2.05
	return _signal_pos[n]

func _search_candidate():
	if orbiting and orbit_site in RESCUE_SITES and orbit_site not in rescues:return orbit_site
	var pin=int(world.selected)
	if pin in RESCUE_SITES and pin not in rescues:return pin
	var n=-1
	var d=INF
	for site in RESCUE_SITES:
		if site in rescues:continue
		var distance_m=_flat_distance(pos,_location(site))
		if distance_m<d:
			d=distance_m
			n=site
	return n

func _search_patrol():
	if grounded:
		g.notice("请先按住 W 起飞，离地后按 J 开始搜救")
		return
	var site=_search_candidate()
	if site<0:
		g.notice("五处求救坐标均已通报，L 仍可单独使用搜索灯")
		return
	searchlight=true
	set_patrol(true,site)
	g.notice("搜救航线    /    "+world.site_name(site)+"    ·    接近后按住右键锁定橙色信号",4.18)

func _search_step(dt):
	_beam_gain=move_toward(_beam_gain,1. if searchlight else 0.,dt*2.77)
	_gimbal.visible=_beam_gain>.005
	_lit_target=false
	if not _gimbal.visible:
		_gimbal.light_energy=0.
		_flare.visible=false
		return
	var next_id=_search_candidate() if searchlight and not survey and not autopilot else -1
	if next_id!=search_id:
		search_id=next_id
		focus_time=.0
		_locked=false
	var mount=pos+Vector3.UP*1.02+_forward()*2.67
	var point=_distress_point(search_id) if search_id>=0 else Vector3.ZERO
	_distance_to_signal=point.distance_to(mount) if search_id>=0 else INF
	_flare.visible=_distance_to_signal<587. and not grounded
	if _flare.visible:
		_flare.global_position=point
		var flash=.26+.74*pow(maxf(0.,sin(_clock*7.4)),3.0)
		_flare.light_energy=flash*5.53
		_halo.material_override.set_shader_parameter("flash",flash)
	var beam=(_forward()+Vector3.DOWN*(.095 if grounded else .78)).normalized()
	if scanning and not _payload_tracking:
		beam=-g.cam.global_basis.z
	elif orbiting and search_id==orbit_site and _distance_to_signal<335.:
		beam=(point-mount).normalized()
	elif autopilot and _final_stage>=2:
		beam=(_forward()+Vector3.DOWN*.187).normalized()
	# A two-axis servo follows the stabilised optic with a soft start and short lag.
	if _beam_gain<dt*2.8:_axis=beam
	_axis=_axis.slerp(beam,1.-exp(-dt*10.8)).normalized()
	if not _axis.is_finite() or _axis.length_squared()<.5:_axis=beam
	if _axis.y>-.027:_axis=Vector3(_axis.x,-.027,_axis.z).normalized()
	_gimbal.global_transform=Transform3D(Basis.looking_at(_axis,Vector3.UP if absf(_axis.y)<.999 else Vector3.RIGHT),mount)
	var hit=g.ray(mount,_axis,332.)
	var reach=mount.distance_to(hit.position) if hit else 332.
	var desired_energy=_beam_gain*(4.15+pow(clampf(reach,1.,235.),1.24)*2.85)
	_gimbal.light_energy=lerpf(_gimbal.light_energy,desired_energy,1.-exp(-dt*13.2))
	_gimbal.spot_range=clampf(reach*1.55,43.,368.)
	_shaft.scale=Vector3.ONE*maxf(1.,reach)
	_shaft.position.z=-reach*.5
	_shaft.visible=not scanning and not grounded
	_shaft.material_override.set_shader_parameter("gain",_beam_gain)
	if search_id<0:return
	if not grounded and scanning and not _payload_tracking and _distance_to_signal<261. and _distance_to_signal>7. and agl>=22:
		var delta=(point-mount).normalized()
		var lined_up=delta.dot(_axis)>.9946 and delta.dot(-g.cam.global_basis.z)>.9946
		_lit_target=lined_up and _beam_gain>.74 and not g.ray(mount,delta,_distance_to_signal-1.4)
	focus_time=move_toward(focus_time,LOCK_TIME if _lit_target else 0.,dt*(1. if _lit_target else .85))
	if focus_time>=LOCK_TIME and not _locked:
		_locked=true
		g.sound("ping",-4,1.38)
	elif focus_time<.46:_locked=false

func _relay_search():
	if not searchlight or search_id<0 or search_id in rescues:
		g.notice("离地后按 J 搜寻尚未通报的求救信号")
		return
	if not _lit_target or focus_time<LOCK_TIME:
		g.notice("请在 260 米内按住右键，稳定照射求救信号 2.4 秒")
		return
	var n=search_id
	rescues.append(n)
	search_id=-1
	_locked=false
	_lit_target=false
	focus_time=0.
	_flare.visible=false
	var people=2 if n==2 else 1
	if g.camp.enabled:
		g.camp.d.pop+=people
		g.rescued=g.camp.d.pop
	else:g.rescued+=people
	g.scrap+=24
	g.points(90)
	g.sound("rank",-5,1.12)
	g.notice(RESCUE_MESSAGES[n]+"    ·    居民 +%d    零件 +24"%people,4.4)
	if rescues.size()==RESCUE_SITES.size():
		g.points(160)
		g.warning("搜救通报完毕    /    5 处信号，6 人获救")
	g.save()

func _search_ui(ui):
	if autopilot or grounded:return
	if not searchlight:
		ui.box(1242,151,311,37,Color("091b22b6"))
		ui.txt("L 搜索灯    ·    J 空中搜救   %d / 5"%rescues.size(),1397,176,16,ui.WHITE,ui.cn,1)
		return
	var amber=Color("ffd39a")
	ui.box(1184,148,370,83,Color("08191fe1"))
	ui.box(1184,148,3,83,amber)
	ui.txt("L 搜索灯已开",1202,177,17,amber)
	ui.txt("J 搜救   %d / 5"%rescues.size(),1536,177,17,ui.WHITE,ui.cn,2)
	if search_id<0 or not is_finite(_distance_to_signal):
		ui.txt("按住右键引导光束",1202,213,17,ui.ASH)
		return
	ui.txt(world.site_name(search_id),1202,213,17,ui.WHITE)
	ui.txt("%d m"%roundi(_distance_to_signal),1536,213,18,amber,ui.nums,2)
	if _distance_to_signal>391. or _payload_tracking:return
	var point=_distress_point(search_id)
	if not g.cam.is_position_behind(point):
		var screen=g.cam.unproject_position(point)-ui.origin
		if screen.x>175 and screen.x<1415 and screen.y>237 and screen.y<606:
			ui.draw_arc(screen,19.+2.*sin(_clock*4.),0.,TAU,34,ui.GREEN if _lit_target else amber,1.87,true)
	var prompt="按住右键照射橙色求救信号"
	if _distance_to_signal>=261:prompt="接近至 260 米内开始识别"
	elif agl<22:prompt="拉升至离地至少 22 米"
	elif _lit_target:prompt="正在识别    %.1f / 2.4 s"%focus_time
	elif scanning:prompt="用准星对准信号    /    R 回正跟踪"
	if _lit_target and focus_time>=LOCK_TIME:prompt="F  通报坐标，派遣地面救援队"
	ui.box(566,629,468,54,Color("08191fe5"))
	ui.txt(prompt,800,657,18,ui.GREEN if _lit_target else amber,ui.cn,1)
	ui.bar(587,669,426,5,focus_time/LOCK_TIME,ui.GREEN)

func _regional_return():
	# Transform into the approach frame, in which the runway is at local Z=0
	# and the aircraft travels toward negative Z. Keep the existing aerodynamic
	# controls, stall & terrain tests and brakes in charge of actual motion.
	var field=Air.frame(landing_field)
	if landing_field==1:field.basis=Basis.IDENTITY
	var here=field.affine_inverse()*pos
	var offset=310. if here.x>=0. else -310.
	var target=Vector3(offset,0.,724.)
	var title=Air.TITLES[landing_field]
	var floor_y=field.origin.y
	var v=43.
	var guard=_elevation_guard(6.1)
	var height=maxf(floor_y+128.,guard+53.)
	var descent=clampf((height-pos.y)*.58,-16.,19.)
	if _final_stage==0:
		if _holding.y!=-3456.:
			_holding=Vector2(offset,-3456.)
		target.x=_holding.x
		if Vector2(here.x-target.x,here.z-target.z).length()<90.:_final_stage=1
		if absf(here.x)<128. and here.z>790.:_final_stage=1
		_hint="航邮   /   前往"+title
		v=33. if pos.y<height-42. else 43.
		if landing_field>=4 and g.down(KEY_SHIFT) and pos.y>height-18.:
			var far=Vector2(here.x-target.x,here.z-target.z).length()
			var open_sky=smoothstep(73.,116.,agl)
			v=lerpf(v,66.,open_sky*smoothstep(512.,1128.,far))
	if _final_stage==1:
		target=Vector3(0.,0.,613.)
		v=31.
		if Vector2(here.x,here.z-613.).length()<85.:
			_final_stage=2
			_hint="航邮   /   进入下滑道"
	if _final_stage>=2:
		var remain=maxf(0.,here.z-35.)
		var progress=clampf(remain/590.,0.,1.)
		target=Vector3(0.,0.,here.z-clampf(62.+remain*.116,62.,126.))
		v=lerpf(22.7,32.,smoothstep(143.,554.,remain))
		height=floor_y+123.*pow(progress,1.55)
		if here.z>255.:height=maxf(height,_elevation_guard(1.17)+17.)
		descent=clampf((height-pos.y)*.78-.312*v*sqrt(progress),-18.,17.)
		if pos.y>height+52.:v=minf(v,24.)
		_hint="对正跑道   /   "+title
		if here.z<163.:
			_final_stage=3
			if agl<14.:descent=clampf(descent,-3.2,.3)
			if here.z<52.:descent=minf(descent,-1.18)
			_hint="接地准备   /   "+title
		if here.z<110. and (absf(here.x)>10. or (here.z< -46. and agl>7.)):
			_final_stage=0
			_holding=Vector2(-offset,-3456.)
			descent=14.
			_hint="复飞   /   重新进近"
	var dir=field*target-pos
	_course=atan2(-dir.x,-dir.z)
	return Vector2(v,descent)
