extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
const Bounds=preload("res://scripts/range_limits.gd")
# Independent roaming wildlife and predators on the open frontier.
# Only the reachable neighbourhood is populated. The bastion has a separate assault group.
const FILES=["red-deer-stag","arabian-horse","wild-boar","arctic-wolf","grizzly-bear","snow-leopard"]
const NAMES=["马鹿","野马","野猪","霜牙狼","冻脊熊","幽脊雪豹"]
const STAG=0
const HORSE=1
const BOAR=2
const WOLF=3
const BEAR=4
const CAT=5
const LIFE=[82,120,94,120,420,165]
const TALL=[2.2,2.04,.88,1.15,1.46,1.19]
const WIDTH=[.378,.43,.314,.311,.575,.325]
const HEAD=[.224,.23,.17,.175,.27,.19]
const SCALE=[1.,1.,1.,1.07,1.21,1.12]
const WALK=[1.46,1.66,1.13,1.43,1.81,1.51]
const SPEED=[10.7,13.6,7.73,7.35,5.05,8.02]
const ALERT=[0,0,0,41.0,31.0,38.0]
const MEAT=[6,7,4,0,0,0]
const REWARD=[0,0,0,16,46,25]
const PATH="res://assets/wildlife/"
const CACHE_POS=Vector3(0,84,-1392)
const MAX_ROAMING=15
const DANGER=Color("ff8667")
const MINT=Color("8be4c7")

var ecology
var riverfolk
var observed_distance=.0
var guide_deer
var rider_ctrl
var riding:bool:
	get:return rider_ctrl.riding
var g
var world
var targets=[]
var bodies=[]
var elapsed=0.0
var spawn_cd=0.0
var last_pack=Vector3.ZERO
var pack_no=0
var encounter=0
var threat_cd=0.0
var voices
var sound_cd=0.0
var raid_delay=0.0
var raid_queue=[]
var rng=RandomNumberGenerator.new()
var models={}
var mats={}
var clips={}
var formations={}
var breath_mat
var gem_mat
var iris_mat
var eye_mesh
var track
var sign_mark=null
var sign_clock=0.
var collectable
var warning=""
var warning_time=0.0

# Requests start with terrain generation. Hold the resulting scenes for
# the life of this world so a new herd never reads a GLB on the riding frame.
static func queue_models():
	for name in FILES:
		StreamJobs.request(PATH+name+".glb","PackedScene")

func _init(game,frontier):
	g=game
	world=frontier
	rng.seed=312799
	for id in FILES.size():
		var path=PATH+FILES[id]+".glb"
		var status=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS or status==ResourceLoader.THREAD_LOAD_LOADED:
			models[id]=StreamJobs.take(path)
		else:
			models[id]=load(path)
	_prepare_materials()
	ecology=preload("res://scripts/ecology.gd").new(g,world)
	world.root.add_child(ecology)
	riverfolk=preload("res://scripts/riverfolk.gd").new(self)
	voices=Node3D.new()
	world.root.add_child(voices)
	rider_ctrl=preload("res://scripts/rider.gd").new(self)
	guide_deer=preload("res://scripts/aurora_stag.gd").new(self)

func reset():
	rider_ctrl.reset()
	guide_deer.reset()
	ecology.reset()
	riverfolk.reset()
	observed_distance=.0
	for s in voices.get_children():
		s.stop()
		s.queue_free()
	for z in targets+bodies:
		if is_instance_valid(z.node):z.node.queue_free()
	targets.clear()
	bodies.clear()
	raid_queue.clear()
	raid_delay=0.0
	track=null
	sign_mark=null
	sign_clock=0.
	collectable=null
	spawn_cd=.15
	last_pack=Vector3.ZERO
	threat_cd=0.0
	sound_cd=0.0
	warning=""
	warning_time=0.0
	elapsed=0.0
	encounter=0

func _prepare_materials():
	gem_mat=ShaderMaterial.new()
	gem_mat.shader=Shader.new()
	gem_mat.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 vein_color = vec3(.035,.52,.71);
uniform vec3 rock_color = vec3(.11,.24,.295);
varying vec3 p;
float grain(vec3 v) {
	vec3 f = fract(v * vec3(.11369,.13787,.09987));
	f += dot(f, f.yzx + 19.19);
	return fract((f.x + f.y) * f.z);
}
float field(vec3 v) {
	vec3 i=floor(v), f=fract(v);
	f=f*f*(3.0-2.0*f);
	return mix(
		mix(mix(grain(i),grain(i+vec3(1.,0.,0.)),f.x),
			mix(grain(i+vec3(0.,1.,0.)),grain(i+vec3(1.,1.,0.)),f.x),f.y),
		mix(mix(grain(i+vec3(0.,0.,1.)),grain(i+vec3(1.,0.,1.)),f.x),
			mix(grain(i+vec3(0.,1.,1.)),grain(i+vec3(1.)),f.x),f.y),
		f.z);
}
void vertex() {p=VERTEX;}
void fragment() {
	float veins=field(p*vec3(21.,8.,23.))+.28*field(p*77.);
	float fracture=1.-smoothstep(.01,.041,abs(veins-.571));
	float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.);
	float tip=smoothstep(.0,.97,COLOR.b);
	float pulse=.82+.18*sin(TIME*3.1+p.z*7.2);
	ALBEDO=mix(vec3(.009,.015,.026),rock_color,veins*tip)+.06*fracture;
	EMISSION=vein_color*pulse*(fracture*.47+.084+rim*.26);
	METALLIC=.55;
	ROUGHNESS=.21+.26*veins;
	SPECULAR=.44;
}
"""
	iris_mat=ShaderMaterial.new()
	iris_mat.shader=Shader.new()
	iris_mat.shader.code="""
shader_type spatial;
render_mode unshaded;
uniform vec3 iris = vec3(.012,.53,.74);
varying vec3 local;
void vertex() {local = VERTEX*2.;}
void fragment(){
	vec2 oval=local.xy*vec2(1.16,.98);
	float r=length(oval);
	float limbus=1.-smoothstep(.45,1.03,r);
	float pupil=smoothstep(.28,.38,r);
	float radial=sin(atan(oval.y,oval.x)*28.+r*8.);
	float glint=1.-smoothstep(.03,.165,length(oval-vec2(-.22,.23)));
	vec3 ice=iris*(1.36+.57*radial+.19*sin(TIME*2.7));
	float side=smoothstep(-.14,.37,local.z);
	ALBEDO=vec3(.01,.03,.046)+ice*limbus*pupil*side+2.*vec3(glint*side);
}
"""
	eye_mesh=SphereMesh.new()
	eye_mesh.radial_segments=16
	eye_mesh.rings=9
	eye_mesh.material=iris_mat
	breath_mat=StandardMaterial3D.new()
	breath_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	breath_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	breath_mat.albedo_texture=g.smoke_tex
	breath_mat.albedo_color=Color("bedaef74")
	breath_mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	breath_mat.vertex_color_use_as_albedo=true

func _attach(skeleton,bone):
	var a=BoneAttachment3D.new()
	a.bone_name=bone
	skeleton.add_child(a)
	var fixed=Node3D.new()
	a.add_child(fixed)
	# Details below are placed in the artist's bind pose and follow the animated bone.
	fixed.transform=skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
	return fixed

func _facet(s,a,b,c,col):
	var normal=(c-a).cross(b-a).normalized()
	for p in [a,b,c]:
		s.set_color(col)
		s.set_normal(normal)
		s.add_vertex(p)

func _shard(s,base,tip,radius,turn):
	var axis=(tip-base).normalized()
	var side=axis.cross(Vector3.BACK).normalized()
	var across=axis.cross(side)
	var edges=[]
	for j in 5:
		var angle=turn+j*TAU/5.
		edges.append(base+radius*(side*cos(angle)+across*sin(angle)))
	for j in 5:
		var a=edges[j]
		var b=edges[(j+1)%5]
		var c=b.lerp(tip,.54+.11*cos(turn+j*1.25664))
		var d=a.lerp(tip,.54+.11*cos(turn+(j-1)*1.25664))
		var t=.5+.5*cos(turn+j*1.24)
		var low=Color("062238").lerp(Color("116582"),t)
		var high=Color("258cb4").lerp(Color("d9fcff"),t)
		_facet(s,a,d,c,low)
		_facet(s,a,c,b,low.lerp(high,.22))
		_facet(s,d,tip,c,high)

func _ridge(kind,section):
	var key=kind*4+section
	if formations.has(key):return formations[key]
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wolf=kind==WOLF
	var bear=kind==BEAR
	var size=1.0 if wolf else (1.55 if bear else .77)
	var profile=[[Vector3(-.05,1.08,.54),Vector3(-.044,.987,.36),Vector3(-.042,.935,.225)],
		[Vector3(-.043,.89,.09),Vector3(-.04,.87,-.08),Vector3(-.02,.87,-.23)],
		[Vector3(-.014,.88,-.35),Vector3(-.012,.83,-.47)]]
	if bear:
		profile=[[Vector3(0,1.28,.65),Vector3(0,1.33,.48),Vector3(.01,1.35,.35)],
			[Vector3(0,1.39,.2),Vector3(.02,1.28,-.04),Vector3(0,1.19,-.22)],
			[Vector3(-.015,1.19,-.4),Vector3(.015,1.17,-.58)]]
	elif not wolf:
		profile=[[Vector3(-.199,1.12,.64),Vector3(-.216,1.036,.49),Vector3(-.221,1.017,.35)],
			[Vector3(-.205,.95,.21),Vector3(-.18,.965,.06),Vector3(-.18,.991,-.07)],
			[Vector3(-.15,1.,-.26),Vector3(-.13,.999,-.37)]]
	for j in profile[section].size():
		var p=profile[section][j]
		var h=(.27-.046*section-.022*j)*size
		var seed_angle=j*2.61+section*1.67
		var lean=.18+.15*cos(seed_angle)
		var dir=Vector3(.19*sin(seed_angle*1.92),.91,-.5-lean)
		_shard(tool,p-Vector3.UP*.103*size,p+dir*h,.082*size,seed_angle)
		for sign_x in [-1.,1.]:
			var root=p+Vector3(.021*sign_x,-.145,0)*size
			var tip=p+Vector3((.17+.055*sin(seed_angle))*sign_x,.099+cos(seed_angle)*.075,-.109)*size
			if bear:tip+=Vector3(.087*sign_x,.036,-.051)
			_shard(tool,root,tip,.059*size,seed_angle+.64)
			_shard(tool,root+Vector3(0,.01,.052),tip.lerp(p,.42)+Vector3(0,.073,.06)*size,.045*size,seed_angle-.66)
	tool.set_material(gem_mat)
	var result=tool.commit()
	formations[key]=result
	return result

func _mutate(z):
	var skeleton=z.sk
	var kind=z.kind
	var bones=["neck1","chest","hips"]
	for section in 3:
		var mount=_attach(skeleton,bones[section])
		var ridge=MeshInstance3D.new()
		mount.add_child(ridge)
		ridge.mesh=_ridge(kind,section)
		if z.has("plates"):ridge.material_override=z.plates
		ridge.visibility_range_end=103
		ridge.visibility_range_end_margin=5
	var head=_attach(skeleton,"head")
	var eyes=[[Vector3(-.112,.965,.734),Vector3(.011,.966,.726)],
		[Vector3(-.09,1.12,1.006),Vector3(.09,1.12,1.007)],
		[Vector3(-.306,1.091,.976),Vector3(-.16,1.091,.973)]][kind-WOLF]
	for p in eyes:
		var eye=MeshInstance3D.new()
		head.add_child(eye)
		eye.mesh=eye_mesh
		if z.has("iris"):eye.material_override=z.iris
		eye.position=p
		eye.scale=Vector3(.025,.015,.019)*(1.46 if kind==BEAR else 1.)
		eye.rotation.y=.24 if p==eyes[1] else -.24
		eye.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.visibility_range_end=63
	z.muzzle=head
	z.nose=[Vector3(-.04,.87,.84),Vector3(.0,1.,1.21),Vector3(-.22,1.02,1.11)][kind-WOLF]

func _exhale(z):
	if not z.has("muzzle") or z.breath>0:return
	z.breath=rng.randf_range(1.7,3.1)
	var fx=CPUParticles3D.new()
	fx.amount=9
	fx.lifetime=.98
	fx.one_shot=true
	fx.direction=z.node.basis.z
	fx.spread=19
	fx.initial_velocity_min=.48
	fx.initial_velocity_max=1.03
	fx.gravity=Vector3(.08,.38,0)
	var curve=Curve.new()
	curve.add_point(Vector2(0,.1))
	curve.add_point(Vector2(1,1))
	fx.scale_amount_curve=curve
	fx.color_ramp=Gradient.new()
	fx.color_ramp.colors=PackedColorArray([Color(.75,1.,1.,.6),Color(.7,.95,1.,0.)])
	var mesh=QuadMesh.new()
	mesh.size=Vector2(.63,.44)*(1.52 if z.kind==BEAR else 1.0)
	mesh.material=breath_mat
	fx.mesh=mesh
	fx.cast_shadow=0
	z.node.add_child(fx)
	fx.global_position=z.muzzle.to_global(z.nose)
	fx.finished.connect(fx.queue_free)
	fx.emitting=true

func _model(kind,coat=-1):
	var pet=models[kind].instantiate()
	var m=pet.find_children("*","MeshInstance3D",true,false)[0]
	m.lod_bias=.8
	m.visibility_range_end=181
	m.visibility_range_end_margin=3
	var tint=rng.randi_range(0,2) if coat<0 else clampi(coat,0,2)
	pet.set_meta("coat_index",tint)
	var key=kind*3+tint
	if not mats.has(key):
		var mat=m.get_active_material(0).duplicate()
		var colors=[["fff9ed","ddc2ab","bba096"],["d4cbc0","ebe8e1","a69481"],["cec5af","d7d5ce","e9e6d7"],
			["476377","344858","334659"],["87b2cc","8bbcd9","6e9ab8"],["658ba6","8ca7c2","678fb4"]]
		mat.albedo_color=Color(colors[kind][tint])
		mat.roughness=.91
		mat.metallic=.05
		mat.normal_scale=.85
		if kind>=WOLF:
			mat.rim_enabled=true
			mat.rim=.28
			mat.rim_tint=.79
		mats[key]=mat
	m.set_surface_override_material(0,mats[key])
	return pet

func _anim(z,clip,rate=1.0,loop=true):
	if z.clip!=clip:
		if not z.anim.has_animation(clip):return
		z.clip=clip
		var a=z.anim.get_animation(clip)
		a.loop_mode=Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
		z.anim.play(clip,.15)
	z.anim.speed_scale=rate


func _set_state(z,state,duration):
	z.state=state
	z.time=duration
	z.duration=duration

func _new(kind,pos,angle,group,slot=0,siege=false,coat=-1,retained_size=0.):
	if group>=0 and _protected(pos,1.72):return null
	var node=Node3D.new()
	world.root.add_child(node)
	node.global_position=pos
	var pet=_model(kind,coat)
	node.add_child(pet)
	var size=SCALE[kind]*rng.randf_range(.94,1.049)
	if retained_size>0. and kind==HORSE:size=clampf(retained_size,.94,1.05)
	pet.scale=Vector3.ONE*size
	var sk=pet.find_children("*","Skeleton3D",true,false)[0]
	var anim=pet.find_child("AnimationPlayer",true,false)
	var hp=LIFE[kind]
	var z={
		"kind":kind,"node":node,"mesh":pet,"anim":anim,"sk":sk,"clip":"",
		"scale":size,"pos":pos,"yaw":angle,"anchor":pos,"goal":pos,"run_dir":Vector3.ZERO,
		"body_pos":pos,"head_pos":pos,"tail_pos":pos,"height":TALL[kind]*size,
		"radius":WIDTH[kind]*size,"head_radius":HEAD[kind]*size,
		"dead":false,"hp":float(hp),"max":float(hp),"raid":siege,"mutant":kind>=WOLF,
		"group":group,"slot":slot,"phase":rng.randf()*TAU,"state":"rest","duration":0.0,
		"time":0.0,"clock":0.0,"aware":0.0,"flee_from":pos,"aim":pos,"victim":null,"scent":0.,
		"last_step":pos,"print_side":1. if slot%2 else -1.,
		"stride":0.0,"speed":0.0,"pitch":0.0,"lift":0.0,"impact":0.0,"facing":0.0,
		"bite_cd":rng.randf_range(.48,1.06),"breath":rng.randf_range(.1,1.3),"foot_cd":rng.randf()*1.8,
		"sidestep":0.0,"stuck":0.0,"hit_once":false,"seen":false,"tick":0.0,
		"roll":0.0,"bank":0.0,"sink":0.0,"altitude":pos.y,"danger":false,"cadence":rng.randf_range(.9,1.14)
	}
	for name in ["head","chest","hips"]:
		z[name]=sk.find_bone(name)
	_set_state(z,"rest",rng.randf_range(1.1,6.35))
	_anim(z,"idle",z.cadence)
	anim.advance(rng.randf()*anim.current_animation_length)
	if z.mutant:_mutate(z)
	if siege:
		z.aware=120.0
		_set_state(z,"hunt",0.)
	targets.append(z)
	_pose(z,.033)
	return z

func _pose(z,dt):
	var node=z.node
	var p=z.pos
	var f=Vector3(sin(z.yaw),0,cos(z.yaw))
	if not z.raid and not z.dead and z.lift<.02:
		var tip=world.height(p.x+.53*f.x,p.z+.53*f.z)
		var end=world.height(p.x-.53*f.x,p.z-.53*f.z)
		var tilt=clampf(atan((end-tip)/1.06),-.52,.52)
		z.pitch=lerpf(z.pitch,tilt,minf(dt*12.,1.))
		if p.distance_squared_to(g.player.position)<729.:
			var rise=world.height(p.x+.27*f.z,p.z-.27*f.x)-world.height(p.x-.27*f.z,p.z+.27*f.x)
			z.bank=lerpf(z.bank,clampf(atan(rise/.54),-.16,.16),minf(dt*9.,1.))
	var lean=0.0
	if z.state=="coil":lean=.22
	if z.state=="pounce":lean=.36*cos(PI*z.time/z.duration)
	if z.state=="maul":lean=.29*sin(PI*clampf(1.0-z.time/z.duration,0.,1.))
	if z.state=="feed":lean=.065+.024*sin(z.time*5.)
	var step_up=0. if z.dead else clampf(absf(lean)*.43+z.impact*.3,0.,.15)
	node.global_position=p+Vector3.UP*(z.lift-z.sink+step_up)
	node.rotation=Vector3(z.pitch+lean-z.impact*.71,z.yaw,z.roll+z.bank)
	if not z.dead:
		ecology.footfall(z)
		var base=z.sk.global_transform
		z.head_pos=base*z.sk.get_bone_global_pose(z.head).origin
		z.body_pos=base*z.sk.get_bone_global_pose(z.chest).origin
		z.tail_pos=base*z.sk.get_bone_global_pose(z.hips).origin
		if z.kind==CAT:z.body_pos=z.body_pos.lerp(z.tail_pos,.27)
		if z.kind==WOLF or z.kind==BOAR:z.tail_pos-=f*.12

func _protected(p,margin=0.):
	if world.get("relay") and world.relay.safe(p,margin):return true
	if p.z< -1190. and preload("res://scripts/ridgewall.gd").zone(p.x,p.z,margin):return true
	if p.x< -2200. and world.get("westalpine") and world.westalpine.wet_level(p)>p.y:return true
	if preload("res://scripts/airways.gd").reserved_area(p.x,p.z,margin):return true
	if p.z>=2080. or p.x< -2150.:
		for i in range(25,31):
			var s=world.land.SITES[i]
			if s.distance_squared_to(Vector2(p.x,p.z))<pow(world.land.RADII[i]+margin,2):return true
	var shelter=world.get("wayhouse")
	if shelter and shelter.inside(p):return true
	# The courtyard must remain safe before the settlement has finished loading too.
	var dx=absf(p.x-648.)
	var dz=absf(p.z+1560.)
	if maxf(dx,dz)<34.+margin:return true
	if maxf(dx,dz)>100.+margin:return false
	var hearth=world.get("hearth")
	return hearth!=null and (hearth.protected(p,margin) or hearth.inside(p))

func _habitat(p):
	return not _protected(p,1.72) and Bounds.contains(p,5.) and maxf(abs(p.x),abs(p.z))>246. and not (p.x>=294. and p.x<=366. and abs(p.z)<220.) and p.y> -7.6 and not (abs(p.x)<576. and abs(p.z+1420.)<61.)

func _site(p):
	p.y=world.height(p.x,p.z)
	if not _habitat(p):return null
	if absf(world.height(p.x+1.,p.z)-p.y)>.54 or absf(world.height(p.x,p.z+1.)-p.y)>.54:return null
	# A vertical probe rejects roofs and dense props at spawn time.
	var above=g.ray(p+Vector3.UP*4.75,Vector3.DOWN,4.51)
	if above:return null
	return p

func _choose(p,predator):
	if predator:
		if p.z< -930.:
			var roll=rng.randf()
			return CAT if roll<.37 else (BEAR if roll<.59 else WOLF)
		if p.y>80. and rng.randf()<.54:return CAT
		return BEAR if rng.randf()<.43 else WOLF
	if p.x< -2140.:return HORSE if rng.randf()<.55 else STAG
	if p.z>2120.:return STAG if rng.randf()<.76 else BOAR
	if p.z< -930.:return STAG if rng.randf()<.79 else HORSE
	if p.z>660. or p.x>600.:return BOAR if rng.randf()<.58 else STAG
	if p.x< -623.:return HORSE if rng.randf()<.61 else STAG
	return [STAG,HORSE,STAG,BOAR][rng.randi_range(0,3)]

func _populate():
	var p=g.player.position
	if spawn_cd>0.0:return
	spawn_cd=1.68
	if _protected(p) or maxf(abs(p.x),abs(p.z))<178. or not Bounds.contains(p,5.) or (world.flight.active and world.flight.agl>82.):return
	var local=0
	var hostiles=0
	for z in targets:
		if z.pos.distance_to(p)<139.:
			local+=1
			if z.mutant:hostiles+=1
	if targets.size()>=MAX_ROAMING or local>=11:return
	if encounter>=4 and last_pack.distance_to(p)<37. and local>=5:return
	var facing=-g.cam.global_basis.z
	var angle=atan2(facing.x,facing.z)
	var wild=preload("res://scripts/regional_threat.gd")
	var risk=wild.outer(Vector2(p.x,p.z),world.land.night>.36)
	var want_predator=hostiles==0 and encounter>=2 and (risk>=3 and encounter==2 or rng.randf()<wild.PACKS[risk])
	var first=encounter==0
	var center=null
	for attempt in 20:
		var arc=.53 if first and attempt<6 else PI
		var a=angle+rng.randf_range(-arc,arc)
		var dist=rng.randf_range(29.,43.) if first else rng.randf_range(63.,123.)
		if want_predator:dist=rng.randf_range(52.,82.)
		var sample=p+Vector3(sin(a),0,cos(a))*dist
		if not first and not world.flight.active and dist<79. and cos(a-angle)>.76:continue
		center=_site(sample)
		if center==null:continue
		var spacing=true
		for z in targets:
			if center.distance_squared_to(z.pos)<361.:
				spacing=false
				break
		if spacing:break
		center=null
	if center==null:return
	var kind=_choose(center,want_predator)
	if first and center.z> -850. and center.z<540.:kind=STAG
	var count=[3,3,2,3,1,1][kind]
	if not want_predator:count+=rng.randi_range(0,1)
	pack_no+=1
	var heading=rng.randf_range(-PI,PI)
	for slot in mini(MAX_ROAMING-targets.size(),count):
		var q=center
		if slot:
			var a=heading+slot*2.37
			q=_site(center+Vector3(sin(a),0,cos(a))*rng.randf_range(4.8,8.5))
			if q==null:continue
		_new(kind,q,heading+rng.randf_range(-.51,.51),pack_no,slot)
	last_pack=p
	encounter+=1
	spawn_cd=2.4 if encounter<4 else rng.randf_range(4.8,9.8)

func raid(pos:Vector3,count:int):
	if count<=0 or _protected(pos,2.) or maxf(absf(pos.x),absf(pos.z))<246.:return
	pack_no+=1
	for n in mini(count,12):
		var flank=Vector3(signf(pos.x),0,0)
		var place=pos+Vector3.BACK*(n%3-1)*1.62+flank*floorf(n/3.)*1.88
		if _protected(place,1.72):continue
		var kind=BEAR if n%5==4 else (CAT if n%5==3 else WOLF)
		raid_queue.append({"kind":kind,"pos":place,"slot":n,"group":pack_no})
	raid_delay=1.85
	_warn("内院发现兽群    ·    守住补给堆",3.8)
	_sound("howl",pos,-4,.88)

func raiders():
	var count=raid_queue.size()
	for z in targets:
		if z.raid:count+=1
	return count

func dismiss_raid():
	raid_queue.clear()
	for z in targets.duplicate():
		if z.raid:_remove(z)

func _incoming(dt):
	if raid_queue.is_empty():return
	raid_delay-=dt
	if raid_delay>0.:return
	var data=raid_queue.pop_front()
	var p=data.pos
	if _protected(p,1.72):return
	_new(data.kind,p,atan2(-p.x,CACHE_POS.z-p.z),data.group,data.slot,true)
	raid_delay=.63

func _remove(z):
	if track==z:track=null
	if collectable==z:collectable=null
	if is_instance_valid(z.node):z.node.queue_free()
	if z.dead:bodies.erase(z)
	else:targets.erase(z)

func _warn(msg,duration):
	warning=msg
	warning_time=duration

func _flat(v):
	return Vector3(v.x,0.,v.z)

func _permitted(z,p):
	if z.group<0 and z.kind==HORSE:
		var edge=maxf(absf(p.x),absf(p.z))
		return edge>=93. and Bounds.contains(p,5.) and p.y>=-7.4
	if _protected(p,1.72):return false
	if z.raid:
		return absf(p.x)<28. and absf(p.z+1392.)<12.
	return _habitat(p)

func _height(z,p):
	return z.altitude if z.raid else world.height(p.x,p.z)

func _walkable(z,dir,step_dist):
	var start=z.pos
	var test=start+dir*step_dist
	test.y=_height(z,test)
	if not _permitted(z,test) or absf(test.y-start.y)>maxf(.055,.64*step_dist):return false
	var height=clampf(z.radius*1.32,.41,.91)
	var reach=step_dist+z.radius+.19
	var detect=g.ray(start+Vector3.UP*height,dir,reach)
	return not detect

func _move(z,desired,speed,dt,dash=false):
	var d=_flat(desired)
	var mag=d.length()
	if mag<.01:
		z.speed=0.
		return false
	var heading=atan2(d.x,d.z)
	var turn=clampf(angle_difference(z.yaw,heading),-dt*5.7,dt*5.7)
	z.yaw=heading if dash else wrapf(z.yaw+turn,-PI,PI)
	var v=Vector3(sin(z.yaw),0,cos(z.yaw))
	if not dash:
		speed*=clampf(.36+.67*v.dot(d/mag),.16,1.)
	z.speed=move_toward(z.speed,speed,dt*(38. if dash else 17.))
	var delta=minf(mag,z.speed*dt)
	if delta<.001:return false
	var ok=_walkable(z,v,delta)
	if not ok and not dash:
		var prefer=1. if z.slot%2 or z.sidestep>0. else -1.
		for a in [.72,-.72,1.46,-1.46,2.34,-2.34]:
			var other=v.rotated(Vector3.UP,prefer*a)
			if _walkable(z,other,delta):
				v=other
				z.yaw=atan2(v.x,v.z)
				z.sidestep=signf(prefer*a)
				ok=true
				break
	if not ok:
		z.stuck+=dt
		z.speed=0.
		return false
	z.stuck=0.
	z.pos+=v*delta
	z.pos.y=_height(z,z.pos)
	z.stride+=delta
	if z.foot_cd<=0. and z.pos.distance_squared_to(g.player.position)<460.:
		_sound("hoof",z.pos,-15. if z.speed<2.2 else -9.,(1.14 if z.kind in [STAG,CAT,WOLF] else .85)*rng.randf_range(.86,1.12))
		z.foot_cd=clampf(.99/z.speed,.17,.69)
	return true

func _locomotion(z,running):
	var speed=SPEED[z.kind] if running else WALK[z.kind]
	var rate=clampf(z.speed/speed,.57,1.36)
	_anim(z,"run" if running else "walk",rate*z.cadence)

func _rest(z,dt):
	if z.time<=0.:
		if z.state=="wander":
			_set_state(z,"rest",rng.randf_range(2.,6.))
		else:
			var angle=rng.randf()*TAU
			z.goal=z.anchor+Vector3(sin(angle),0,cos(angle))*rng.randf_range(3.,13.)
			_set_state(z,"wander",rng.randf_range(4.,9.))
	if z.state=="wander":
		var d=_flat(z.goal-z.pos)
		if d.length()<.65 or z.stuck>.34:
			z.time=0.
			return
		_move(z,d,WALK[z.kind],dt)
		_locomotion(z,false)
	else:
		z.speed=0.
		var clip="idle"
		if z.kind==BOAR:clip="sniff"
		if z.kind==STAG and z.slot%2:clip="look-around"
		if z.kind==CAT and z.time>2.:clip="sit"
		_anim(z,clip,z.cadence)


func _fear(z,source,seconds):
	z.flee_from=source
	z.aware=maxf(z.aware,seconds)
	_set_state(z,"flee",z.aware)

func _alert(z,source,t):
	if _protected(source):return
	z.aware=maxf(z.aware,t)
	z.aim=source
	z.victim=null
	if z.state in ["rest","wander","stalk","feed"]:
		_set_state(z,"hunt",0.)

func noise(pos:Vector3):
	ecology.scatter(pos)
	riverfolk.noise(pos)
	for z in targets:
		var dist=pos.distance_to(z.pos)
		if z.mutant:
			if dist<101. and not z.raid:_alert(z,pos,12.)
		elif dist<118.:_fear(z,pos,rng.randf_range(6.,10.))

func _herd(z,dt,p,distance):
	if z.kind==HORSE and z.aware<=0. and not world.flight.active and not rider_ctrl.bonded and distance<25. and g.player.velocity.length()<6.3 and riverfolk.approach_range<11.:
		_aim_at(z,p,dt*.14)
		_anim(z,"idle",z.cadence)
		return
	var scare=15. if g.player.velocity.length()<2.1 else (25. if g.player.velocity.length()<7. else 36.)
	scare=maxf(scare,riverfolk.approach_range)
	if world.flight.active:scare=75.
	elif rider_ctrl.riding and rider_ctrl.calm_left>0. and absf(rider_ctrl.speed)<=11.:scare*=.72
	if distance<scare and z.aware<3.5:
		for peer in targets:
			if not peer.mutant and peer.group==z.group:_fear(peer,p,rng.randf_range(5.5,8.7))
	if z.aware<=0.:
		for pred in targets:
			if pred.mutant and pred.pos.distance_squared_to(z.pos)<(247. if pred.state=="stalk" else 455.):
				for peer in targets:
					if not peer.mutant and peer.group==z.group:_fear(peer,pred.pos,rng.randf_range(5.4,8.2))
				break
	if z.aware>0.:
		var v=_flat(z.pos-z.flee_from).normalized()
		var side=sin(elapsed*1.1+z.phase)*.17
		var escape=v.rotated(Vector3.UP,side)
		if escape.length_squared()<.1:escape=Vector3.BACK
		if z.stuck>.15:escape*= -1.
		_move(z,escape*14.,SPEED[z.kind],dt)
		_locomotion(z,true)
		z.anchor=z.pos
		return
	if z.state=="flee":
		_set_state(z,"rest",rng.randf_range(2.,4.))
	_rest(z,dt)

func _can_reach(a,b):
	var diff=b-a
	var d=diff.length()
	return d<.11 or not g.ray(a,diff/d,d-.08)

func _alert_pack(z,p):
	if threat_cd<=0.:
		_warn(["霜牙狼绕向侧翼","冻脊熊正在逼近","幽脊雪豹已锁定你"][z.kind-WOLF],2.6)
		threat_cd=7.
		_sound("howl" if z.kind==WOLF else ("charge" if z.kind==BEAR else "snarl"),z.pos,-5.,1.0 if z.kind!=BEAR else .79)
	for peer in targets:
		if z.group==peer.group:_alert(peer,p,16.)
	if z.kind==WOLF and z.slot==0:
		_set_state(z,"signal",1.34)
		_anim(z,"howl",1.21,false)
	elif z.kind==BEAR:
		_set_state(z,"signal",1.22)
		_anim(z,"roar",1.15,false)

func _separate(z):
	var result=Vector3.ZERO
	for peer in targets:
		if z.node==peer.node:continue
		var d=_flat(z.pos-peer.pos)
		if d.length_squared()>5.5:continue
		var space=(z.radius+peer.radius)*1.6+.48
		var distance=d.length()
		if distance<space and distance>.015:
			result+=d*((space-distance)/distance)
	return result

func _aim_at(z,target,dt):
	var dir=target-z.pos
	z.yaw=lerp_angle(z.yaw,atan2(dir.x,dir.z),minf(1.,dt*7.))
	z.speed=0.

func _damage(z,target,cache):
	if z.hit_once or _protected(z.pos) or (not cache and (_protected(target) or _protected(g.player.position))):return
	var dist=_flat(z.pos-target).length()
	if dist>(3.93 if cache else (2.61 if z.kind==BEAR else 1.89)):return
	if absf(target.y-z.pos.y)>1.82:return
	if not cache and not _can_reach(z.body_pos,target+Vector3.UP*.85):return
	z.hit_once=true
	if cache:
		world.bastion.beast_damage(23 if z.kind==BEAR else 12)
		g.sound("break",-10,.9,z.pos)
	elif not world.flight.active:
		g.wound([12,24,16][z.kind-WOLF])
		if not g.cheats[0]:
			g.shake=maxf(g.shake,.018 if z.kind==BEAR else .009)
			if z.kind==BEAR:g.stamina=maxf(1.,g.stamina-22.)
		_sound("snarl",z.pos,-3.,.73 if z.kind==BEAR else 1.)

func _attack(z,dt,target,cache):
	if z.state=="coil":
		_aim_at(z,z.aim,dt)
		z.lift=-.042
		if z.time<=0.:
			var speed=[11.7,12.3,15.][z.kind-WOLF]
			var leap=clampf(_flat(z.aim-z.pos).length()/speed,.29,1.32)
			_set_state(z,"pounce",leap)
			z.run_dir=_flat(z.aim-z.pos).normalized()
			z.speed=speed
			if z.kind==CAT:_anim(z,"pounce",1.13/leap,false)
			else:_anim(z,"run",1.27)
			_sound("snarl",z.pos,-4.,.61 if z.kind==BEAR else 1.)
	elif z.state=="pounce":
		var progress=clampf(1.-z.time/z.duration,0.,1.)
		z.lift=sin(progress*PI)*[.61,.055,1.37][z.kind-WOLF]
		if _flat(target-z.pos).length()<(.82+z.radius) or not _move(z,z.run_dir*6.,z.speed,dt,true):z.time=0.
		_damage(z,target,cache)
		if z.time<=0.:
			z.lift=0.
			_set_state(z,"maul",.31)
	elif z.state=="maul":
		_aim_at(z,target,dt)
		_anim(z,"idle",.86)
		if z.time<.17:_damage(z,target,cache)
		if z.time<=0.:
			_set_state(z,"recover",.64 if z.kind==BEAR else .44)
			z.bite_cd=[1.02,1.85,1.43][z.kind-WOLF]
	elif z.state=="recover":
		z.speed=0.
		if z.time<=0.:_set_state(z,"hunt",0.)

func _predator(z,dt,p,distance):
	if not z.raid and _protected(p):
		z.aware=0.
		z.victim=null
		z.lift=0.
		if z.state not in ["rest","wander"]:
			z.anchor=z.pos
			_set_state(z,"rest",1.5)
		_rest(z,dt)
		return
	if z.pos.distance_squared_to(p)<37.*37.:_exhale(z)
	if z.impact>.075 and z.state!="pounce":return
	if z.state=="signal":
		_aim_at(z,p,dt)
		if z.time<=0.:_set_state(z,"hunt",0.)
		return
	var player_ok=not _protected(p) and not world.flight.active and maxf(absf(p.x),absf(p.z))>237. and p.y> -8.
	var cache=z.raid and (not player_ok or absf(p.y-z.altitude)>2.7 or absf(p.x)>26. or absf(p.z+1392.)>10. or distance>17.)
	if not z.raid and not player_ok:
		z.victim=null
		z.aware=0.
		z.lift=0.
		if not z.state in ["wander","rest"]:_set_state(z,"rest",.68)
		_rest(z,dt)
		return
	if not z.raid and z.aware<=0.:
		if distance<=ALERT[z.kind] and _can_reach(z.head_pos,p+Vector3.UP*1.17):
			_alert_pack(z,p)
			if z.state=="signal":return
		else:
			if _quarry(z,dt):return
			if not z.state in ["wander","rest"]:
				z.anchor=z.pos
				z.lift=0.
				_set_state(z,"rest",1.24)
			_rest(z,dt)
			return
	var target=CACHE_POS if cache else p
	if distance<ALERT[z.kind] and player_ok:z.aware=maxf(6.,z.aware)
	if z.state in ["coil","pounce","maul","recover"]:
		_attack(z,dt,target,cache)
		return
	var d=_flat(target-z.pos)
	var range_xz=d.length()
	if range_xz<(3.7 if cache else 1.58+(z.radius*.72)):
		_aim_at(z,target,dt)
		_anim(z,"idle")
		if z.bite_cd<=0. and absf(target.y-z.pos.y)<1.84:
			z.hit_once=false
			_set_state(z,"maul",.38)
			_sound("snarl",z.pos,-6.,.7 if z.kind==BEAR else .99)
		return
	if not cache and z.bite_cd<=0. and range_xz<[6.15,12.35,9.65][z.kind-WOLF] and absf(target.y-z.pos.y)<2.6:
		if _can_reach(z.body_pos,target+Vector3.UP*.86):
			z.hit_once=false
			z.aim=target+_flat(g.player.velocity).limit_length(4.)*.16
			_set_state(z,"coil",[.46,1.21,.69][z.kind-WOLF])
			_anim(z,"roar" if z.kind==BEAR else "idle",.88)
			if z.kind==BEAR:
				_warn("冻脊熊蓄力    ·    横向闪避",1.37)
				_sound("charge",z.pos,-3.,.82)
			return
	var v=d.normalized()
	var f=1.
	if not cache and z.kind==WOLF and z.slot and range_xz>7.1:
		var turn=.51*clampf((range_xz-6.7)/8.,0.,1.)
		v=v.rotated(Vector3.UP,turn*(1. if z.slot%2 else -1.))
	elif not cache and z.kind==CAT and range_xz>13.:
		v=v.rotated(Vector3.UP,.42*sin(z.phase+elapsed*.48))
	if range_xz<3.42:f=.61
	v=(v+_separate(z)*.53).normalized()
	_move(z,v*8.,SPEED[z.kind]*f,dt)
	_locomotion(z,true)

func _live(z,dt):
	if z.dead or not is_instance_valid(z.node) or z.node.is_queued_for_deletion():return
	var p=g.player.position
	var distance=p.distance_to(z.pos)
	if _protected(z.pos,1.7) and (z.group>=0 or z.kind!=HORSE):
		_remove(z)
		return
	if not z.raid and (distance>174. or (world.flight.active and world.flight.agl>106.)):
		_remove(z)
		return
	if g.cheats[4]:
		z.anim.speed_scale=0.
		return
	if z.anim.speed_scale==0.:z.anim.speed_scale=1.
	z.tick+=dt
	if distance>67. and not z.raid and z.tick<.085:return
	dt=minf(.135,z.tick)
	z.tick=0.
	z.time-=dt
	z.aware=maxf(0.,z.aware-dt)
	z.impact=maxf(0.,z.impact-dt)
	z.foot_cd-=dt
	z.bite_cd-=dt
	z.breath-=dt
	z.clock+=dt
	if z.mutant:_predator(z,dt,p,distance)
	else:_herd(z,dt,p,distance)
	_pose(z,dt)


func hit(z,damage,head=false,auto=false):
	if z.get("spirit",false) or z.dead or z.hp<=0. or damage<=0.:return
	if g.cheats[3]:damage=maxf(damage,9999.)
	z.hp-=damage
	z.impact=.136
	if not auto:
		g.show_hit(z,roundi(damage),head)
		g.hit_timer=.16
		g.critical=head
		g.kill_mark=z.hp<=0
		g.sound("crit" if head else "hit",-10 if head else -7,.86)
		g.sparks(z.head_pos if head else z.body_pos,"85e3fc" if z.mutant else "873429",5)
	if z.hp>0.:
		if z.mutant:_alert(z,g.player.position,20.)
		else:_fear(z,g.player.position,10.)
		return
	targets.erase(z)
	if track==z:track=null
	z.dead=true
	z.hero_kill=not auto
	z.death_age=0.
	z.death_lift=z.lift
	z.hp=0.
	z.forced_fall=not z.anim.has_animation("death")
	z.speed=0.
	z.expiry=102. if not auto else 33.
	z.impact=0.
	if not z.forced_fall:_anim(z,"death",1.,false)
	else:z.anim.pause()
	bodies.append(z)
	if not auto:
		g.frags+=1
		if head:g.heads+=1
		g.points([12,12,12,24,76,36][z.kind]+(6 if head else 0))
	if z.mutant:_sound("snarl",z.pos,-10.,.58 if z.kind==BEAR else .72)
	while bodies.size()>12:_remove(bodies[0])

func _corpse(z,dt):
	z.death_age+=dt
	if z.death_age>z.expiry or z.pos.distance_squared_to(g.player.position)>182.*182.:
		_remove(z)
		return
	var fall=smoothstep(0.,.76,z.death_age)
	z.lift=lerpf(z.death_lift,0.,smoothstep(0.,.37,z.death_age))
	if z.forced_fall:
		z.roll=-1.49*fall
		z.sink=-[.19,.31,.08,.17,.28,.18][z.kind]*z.scale*fall
	if z.death_age>z.expiry-1.75:z.sink+=1.44*dt
	_pose(z,dt)

func _loot():
	if world.flight.active:return null
	var candidate=null
	var best=3.43
	for z in bodies:
		if z.death_age<.67 or z.death_age>z.expiry-1.75:continue
		var d=z.pos.distance_to(g.player.position)
		if d<best and _can_reach(g.player.position+Vector3.UP*1.42,z.pos+Vector3.UP*.48):
			best=d
			candidate=z
	return candidate

func interact():
	if rider_ctrl.interact():return true
	if guide_deer.interact():return true
	var z=_loot()
	if not z:return riverfolk.interact()
	var message
	if z.mutant:
		g.scrap+=REWARD[z.kind]
		if g.camp.enabled:g.camp.d.med+=2 if z.kind==BEAR else 1
		message="回收"+NAMES[z.kind]+"结晶    零件 +%d"%REWARD[z.kind]
		if g.camp.enabled:message+="    药品 +%d"%(2 if z.kind==BEAR else 1)
	else:
		if g.camp.enabled:
			g.camp.d.food+=MEAT[z.kind]
			message="处理"+NAMES[z.kind]+"    社区口粮 +%d"%MEAT[z.kind]
		else:
			g.scrap+=MEAT[z.kind]*2
			message=NAMES[z.kind]+"皮革换取零件 +%d"%(MEAT[z.kind]*2)
	world.journal_animal(NAMES[z.kind],z.mutant,z.hero_kill)
	g.sound("ping",-5.,.86)
	g.notice(message,2.9)
	_remove(z)
	return true

func observed(camera)->String:
	var creature=riverfolk.focus(camera)
	observed_distance=riverfolk.observed_distance
	return _name_for(creature.kind) if creature else ""

func _name_for(kind:int)->String:
	if kind<riverfolk.OTTER:return NAMES[kind]
	return riverfolk.NAMES[kind-riverfolk.OTTER]

func _survey(dt):
	if not world.binoculars or world.flight.active:
		track=null
		sign_mark=null
		sign_clock=0.
		return
	var forward=-g.cam.global_basis.z
	var eye=g.cam.global_position
	var best=.987
	var choice=null
	var animals=targets+rider_ctrl.tethered
	if rider_ctrl.mount:animals.append(rider_ctrl.mount)
	for z in animals:
		var dir=z.body_pos-eye
		var score=forward.dot(dir.normalized())
		if score>best and _can_reach(eye,z.body_pos):
			best=score
			choice=z
	var gallery=riverfolk.focus(g.cam)
	if gallery and (not choice or gallery.body_pos.distance_squared_to(eye)<choice.body_pos.distance_squared_to(eye)):
		choice=gallery
	if not choice:
		track=null
		sign_clock-=dt
		if sign_clock<=0.:
			sign_clock=.075
			sign_mark=ecology.read_sign(eye,forward)
		return
	sign_mark=null
	sign_clock=0.
	if choice!=track:
		track=choice
		track.focus=0.
	track.focus=minf(.65,track.focus+dt)
	if not track.seen and track.focus>=.65:
		track.seen=true
		if track.kind<riverfolk.OTTER:world.journal_animal(NAMES[track.kind],track.mutant,false)

func draw(ui):
	if world.flight.active:return
	if guide_deer.draw(ui):return
	if rider_ctrl.draw(ui):return
	if world.binoculars:
		if track!=null and not track.dead:
			var col=DANGER if track.mutant else MINT
			var info="受惊奔逃" if track.state=="flee" else ("觅食" if track.state=="rest" else "游荡")
			if track.mutant:
				info="追猎中" if track.aware>0. else "巡猎中"
				if track.state in ["pounce","coil","maul"]:info="准备扑击"
				if track.state=="stalk":info="追逐猎物"
				if track.state=="feed":info="进食中"
			if track.kind>=riverfolk.OTTER:
				info=riverfolk.ACTIONS.get(track.state,"觅食")
				if track.carry:info="叼鱼上岸"
				if track.young:info="幼崽 · "+info
			ui.box(918,319,349,89,ui.BG)
			ui.box(918,319,4,89,col)
			ui.txt(_name_for(track.kind),938,353,23,col)
			ui.txt("%d m"%track.pos.distance_to(g.player.position),1245,353,18,ui.WHITE,ui.cn,2)
			ui.txt(("变异兽" if track.mutant else "野生动物")+"    ·    "+info,938,384,17,ui.ASH)
			var known="已观察" if track.kind>=riverfolk.OTTER else "已记录"
			ui.txt(known if track.seen else "观察中",1245,384,17,col,ui.cn,2)
			ui.bar(937,395,309,3,track.focus/.65,col)
		elif sign_mark!=null:
			var col=DANGER if sign_mark.kind>=WOLF and sign_mark.kind<=CAT else MINT
			var age=ecology.elapsed-sign_mark.time
			var f=sign_mark.forward
			var direction=["北","东北","东","东南","南","西南","西","西北"][posmod(roundi(atan2(f.x,-f.z)*4./PI),8)]
			var label="刚刚经过" if age<7. else ("足印尚新" if age<18. else "即将消散")
			var name=_name_for(sign_mark.kind)+("爪印" if sign_mark.kind>=WOLF else "蹄印")
			ui.box(918,319,349,89,ui.BG)
			ui.box(918,319,4,89,col)
			ui.txt(name,938,353,22,col)
			ui.txt("朝"+direction+"移动",1245,353,17,ui.WHITE,ui.cn,2)
			ui.txt(label+"    ·    "+str(floori(age))+" 秒前",938,384,17,ui.ASH)
			ui.txt("追踪中",1245,384,17,col,ui.cn,2)
			ui.bar(937,395,309,3,clampf(1.-age/28.,0.,1.),col)
		return
	var loot=collectable
	if loot:
		var label="E    "+("提取结晶" if loot.mutant else "处理猎物")+"    /    "+NAMES[loot.kind]
		ui.box(635,551,330,44,ui.BG)
		ui.txt(label,800,581,18,MINT,ui.cn,1)
	elif riverfolk.can_take:
		ui.box(601,551,398,43,ui.BG)
		ui.txt("E    采集欧獾翻出的牛肝菌",800,581,18,MINT,ui.cn,1)
	elif warning_time>0.:
		ui.box(602,551,396,43,ui.BG)
		ui.txt(warning,800,581,18,DANGER,ui.cn,1)

func _sound(n,p,db,rate):
	if g.testing or p.distance_squared_to(g.player.position)>95.*95.:return
	if n=="hoof":
		if sound_cd>0.:return
		sound_cd=.143
	if not clips.has(n):
		if not ResourceLoader.exists(PATH+n+".wav"):return
		clips[n]=load(PATH+n+".wav")
	var s=AudioStreamPlayer3D.new()
	s.stream=clips[n]
	s.volume_db=db-4.
	s.pitch_scale=rate
	s.max_distance=95.
	s.unit_size=6. if n=="hoof" else 18.
	voices.add_child(s)
	s.global_position=p
	s.finished.connect(s.queue_free)
	s.play()

func step(dt):
	elapsed+=dt
	threat_cd-=dt
	sound_cd-=dt
	warning_time-=dt
	spawn_cd-=dt
	rider_ctrl.step(dt)
	ecology.step(dt)
	riverfolk.step(dt)
	guide_deer.step(dt)
	_incoming(dt)
	_populate()
	for z in targets.duplicate():_live(z,dt)
	for z in bodies.duplicate():_corpse(z,dt)
	_survey(dt)
	collectable=_loot()

func key(code):
	return rider_ctrl.key(code)
func ride_step(dt):
	rider_ctrl.ride_step(dt)
func dismount():
	rider_ctrl.dismount()
func mouse(delta):
	rider_ctrl.mouse(delta)
func blessed():
	return guide_deer.remaining>0.
func save_state():
	var data=rider_ctrl.save_state()
	data["aurora"]=guide_deer.save_state()
	data["forage_rest"]=riverfolk.forage_rest
	return data
func load_state(data):
	rider_ctrl.load_state(data)
	guide_deer.load_state(data.get("aurora",{}))
	riverfolk.forage_rest=clampf(float(data.get("forage_rest",.0)),.0,288.)
# Hunters pursue nearby prey only while the player remains undetected.
# Sight and gunfire can interrupt the hunt, including a pack feeding on a carcass.
func _quarry(z,dt):
	z.scent-=dt
	if z.victim==null:
		if z.scent>0.:return false
		z.scent=rng.randf_range(1.74,3.2)
		var best=36.*36.
		var chosen=null
		for prey in targets:
			if prey.mutant or prey.dead or prey.kind==HORSE:continue
			var d=z.pos.distance_squared_to(prey.pos)
			if d<best and _can_reach(z.head_pos,prey.body_pos):
				best=d
				chosen=prey
		if chosen==null:return false
		for peer in targets:
			if peer.group==z.group and peer.mutant and not peer.raid and peer.aware<=0.:
				peer.victim=chosen
				peer.scent=10.
				_set_state(peer,"stalk",10.)
	var prey=z.victim
	var distance=_flat(prey.pos-z.pos).length()
	if not is_instance_valid(prey.node) or prey.node.is_queued_for_deletion() or z.scent<=0. or distance>46.:
		z.victim=null
		z.scent=rng.randf_range(6.,11.)
		z.anchor=z.pos
		_set_state(z,"rest",1.6)
		return false
	if prey.dead:
		if distance>6.5:
			z.victim=null
			return false
		if z.state!="feed":
			_set_state(z,"feed",3.7)
			z.scent=3.7
		_aim_at(z,prey.pos,dt)
		_anim(z,"idle",.69)
		return true
	if distance<1.55+z.radius and _can_reach(z.body_pos,prey.body_pos):
		_aim_at(z,prey.pos,dt)
		if z.bite_cd<=0.:
			z.bite_cd=1.24
			hit(prey,[51.,101.,86.][z.kind-WOLF],false,true)
			if not prey.dead:_fear(prey,z.pos,7.2)
			_sound("snarl",z.pos,-8.,.9)
		_anim(z,"idle",.85)
		return true
	var run=distance<17. or prey.state=="flee"
	var mark=prey.pos
	if run:
		var delta=clampf(distance/19.,0.,.87)
		mark+=Vector3(sin(prey.yaw),0,cos(prey.yaw))*prey.speed*delta
	var v=_flat(mark-z.pos).normalized()
	if z.kind==WOLF and z.slot>0:
		var angle=smoothstep(3.,13.,distance)*.38
		v=v.rotated(Vector3.UP,angle if z.slot%2 else -angle)
	var pace=SPEED[z.kind]*1.28 if run else WALK[z.kind]*1.18
	_move(z,(v+_separate(z)*.46).normalized()*distance,pace,dt)
	_locomotion(z,run)
	return true
