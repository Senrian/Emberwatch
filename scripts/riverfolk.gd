extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Non-combat field encounters, kept separate from the six hunted species.
# The two rigged GLBs are Grab3D CC0 assets, simplified with gltfpack.
# https://grab3d.com/models/animals/river-otter/
# https://grab3d.com/models/animals/european-badger/
const Props=preload("res://scripts/riverfolk_props.gd")
const OTTER=6
const BADGER=7
const NAMES=["水獭","欧獾"]
const FILES=["res://assets/wildlife/river-otter.glb","res://assets/wildlife/european-badger.glb"]
# XZ of a dry haul-out, then the measured fall line towards its pool.
# Pick reaches between weirs, above either cataract and clear of the ferry.
const HOLTS=[
	Vector4(-1482.66,72.53,-.7645,.6447),
	Vector4(-1419.83,217.53,-.8846,.4664),
	Vector4(-1336.12,308.88,-.5076,.8616),
	Vector4(-1191.62,396.40,-.1998,-.9798),
	Vector4(-2611.6,942.,-.91,.42),
	Vector4(-2601.7,1052.,-.984,-.177),
	Vector4(-2590.3,1138.,-.997,.067)
]
const SETTS=[
	Vector4(-2389.,418.,-.927,.37),
	Vector4(-2622.,324.,.69,.723),
	Vector4(-2434.,581.,.835,.55),
	Vector4(-2492.,832.,-.584,.812),
	Vector4(-1432.,235.,.431,.9),
	Vector4(-1399.,334.,.978,.209),
	Vector4(-1177.,337.,-.42,.907),
	Vector4(601.,65.,.974,.228),
	Vector4(735.,-200.,-.743,-.668),
	Vector4(-1101.,679.,.29,-.957)
]
const ACTIONS={
	"rest":"梳理皮毛","alert":"侧耳警戒","sniff":"辨认气味","dig":"翻找腐殖土",
	"wander":"林下觅食","flee":"受惊逃离","hide":"伏在草丛","slide":"滑入水中",
	"swim":"顺流游弋","dive":"潜水捕鱼","return":"游回浅滩","feed":"叼鱼上岸",
	"escape":"避入深水","submerge":"潜入水下"
}
var provider
var host:
	get:return provider.get_ref()
var w
var g
var rng=RandomNumberGenerator.new()
var actors=[]
var models=[null,null]
var pending=[false,false]
var unused=[.0,.0]
var active=[-1,-1]
var scan=.0
var elapsed=.0
var fish
var mushrooms
var food_patch
var food_at=Vector3.INF
var food_age=.0
var forage_rest=.0
var can_take=false
var approach_range=.0
var observed_distance=.0

func _init(animals):
	provider=weakref(animals)
	w=animals.world
	g=animals.g
	rng.seed=2109149

func _clear_cache():
	if is_instance_valid(food_patch):food_patch.queue_free()
	food_patch=null
	food_at=Vector3.INF
	food_age=.0
	can_take=false

func _release(kind:int):
	for i in range(actors.size()-1,-1,-1):
		var z=actors[i]
		if z.kind!=kind:continue
		z.dead=true
		if is_instance_valid(z.node):z.node.queue_free()
		actors.remove_at(i)
	active[kind-OTTER]=-1

func reset():
	_release(OTTER)
	_release(BADGER)
	_clear_cache()
	scan=.0
	observed_distance=.0

func _resource(slot:int,nearby:bool):
	if nearby:
		unused[slot]=.0
		if not models[slot] and not pending[slot]:
			if g.testing:models[slot]=load(FILES[slot])
			else:pending[slot]=StreamJobs.request(FILES[slot],"PackedScene")==OK
	else:
		unused[slot]+=.51
		if unused[slot]>19.:models[slot]=null
	if not pending[slot]:return
	var state=ResourceLoader.load_threaded_get_status(FILES[slot])
	if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	pending[slot]=false
	if state==ResourceLoader.THREAD_LOAD_LOADED:
		models[slot]=StreamJobs.take(FILES[slot])

func _ground(p:Vector3)->Vector3:
	return Vector3(p.x,w.height(p.x,p.z),p.z)

func _surface(p:Vector3)->float:
	if p.x< -2200. and w.get("westalpine"):return w.westalpine.wet_level(p)
	if p.x> -1780. and p.x< -852. and w.get("rivers"):return w.rivers.wet_level(p)
	return -8.

func _allowed(p:Vector3,kind:int)->bool:
	# A lake swimmer is at the surface, not a land animal trying to cross
	# the submerged bed. Settlement, relay and aircraft checks still apply.
	var check=p
	if kind==OTTER and p.x< -2200.:check.y=maxf(72.27,p.y)
	if host._protected(check,.86):return false
	var lodge=w.get("wayhouse")
	if lodge and lodge.built and lodge.origin.distance_squared_to(check)<52.:return false
	return true

func _clear(p:Vector3)->bool:
	return not g.ray(p+Vector3.UP*1.78,Vector3.DOWN,1.67)

func _place(home:Vector3,axis:Vector3,kind:int)->Vector3:
	var side=axis.cross(Vector3.UP)
	for offset in [.0,1.2,-1.34,2.73,-2.67,4.27,-4.16]:
		var q=_ground(home+side*offset)
		if not _allowed(q,kind) or not _clear(q):continue
		if kind==BADGER:
			if w.land.trail(q.x,q.z)<6.34 or w.land.slope(q.x,q.z).y<.943 or _surface(q)>q.y-.16:continue
		else:
			if _surface(q)>q.y+.08:continue
			var deep=_ground(q+axis*6.7)
			if _surface(deep)-deep.y<.65:continue
			if g.ray(q+Vector3.UP*.257,axis,3.3):continue
		return q
	return Vector3.INF

func _scan(p:Vector3):
	var high=w.flight.active and w.flight.agl>65.
	for slot in 2:
		var sites=HOLTS if slot==0 else SETTS
		var kind=OTTER+slot
		var closest=-1
		var near=211.*211.
		if not high:
			for j in sites.size():
				var site=sites[j]
				var d=Vector2(site.x-p.x,site.y-p.z).length_squared()
				if d<near:
					near=d
					closest=j
		if active[slot]>=0:
			var here=sites[active[slot]]
			var d=Vector2(here.x-p.x,here.y-p.z).length_squared()
			var another=closest!=active[slot] and d>71.*71. and near<42.*42.
			if high or d>143.*143. or another:_release(kind)
			else:continue
		_resource(slot,closest>=0)
		if closest<0 or near>112.*112. or not models[slot]:continue
		var loc=sites[closest]
		var axis=Vector3(loc.z,.0,loc.w).normalized()
		var home=_place(Vector3(loc.x,.0,loc.y),axis,kind)
		if not home.is_finite() or absf(home.y-p.y)>52.:continue
		active[slot]=closest
		var adult=_new(kind,home,axis,false)
		if kind==OTTER and closest in [1,2,3,5]:
			var pup=_place(home+axis.cross(Vector3.UP)*1.68,axis,kind)
			if pup.is_finite() and pup.distance_squared_to(home)>1.26:
				var young=_new(kind,pup,axis,true)
				young.companion=adult

func _new(kind:int,home:Vector3,axis:Vector3,young:bool):
	var node=Node3D.new()
	w.root.add_child(node)
	var animal=models[kind-OTTER].instantiate()
	node.add_child(animal)
	var mesh=animal.find_children("*","MeshInstance3D",true,false)[0]
	var anim=animal.find_child("AnimationPlayer",true,false)
	var sk=animal.find_children("*","Skeleton3D",true,false)[0]
	var skin=mesh.get_active_material(0).duplicate()
	mesh.material_override=skin
	mesh.lod_bias=.81
	mesh.visibility_range_end=146.
	var coat=Color("ebded5") if young else Color("fff6ea")
	skin.albedo_color=coat
	skin.roughness=.87
	var size=rng.randf_range(.93,1.073)*(.713 if young else 1.)
	node.scale=Vector3(size,.914*size,size) if kind==OTTER else Vector3.ONE*size
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["idle","run","walk","sniff","sit","stretch"]:
		if anim.has_animation(clip):anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	var head=sk.find_bone("head")
	var z={
		"node":node,"anim":anim,"sk":sk,"kind":kind,"young":young,"companion":null,"scale":size,
		"skin":skin,"coat":coat,"wet":.0,"settle":.0,"stride":.0,"clean":{},"bones":{},"target":home,"pos":home,"home":home,
		"axis":axis,"side":axis.cross(Vector3.UP),"radius":.172,"clip":"","state":"rest",
		"speed":.0,"bank":.0,"slope":.0,"yaw":atan2(axis.x,axis.z)+(1.12 if young else -.79),
		"cadence":rng.randf_range(.93,1.12),"age":.0,"time":.0,"span":.0,"phase":rng.randf()*TAU,
		"raid":false,"dead":false,"mutant":false,"lift":.0,"seen":false,"focus":.0,"stuck":.0,
		"head_pos":home,"body_pos":home,"head":head,"middle":sk.find_bone("chest"),
		"last_step":home,"print_side":1.,"threat":Vector3.INF,"scare":.0,"pause":.0,"tick":.0,
		"depth":.0,"draft":.0,"dive":.0,"wet_y":-8.,"ripple":.0,"carry":false,"spray":null,"drying":.0,"can_shake":false,"spray_gap":.0,"fish":null,
		"mouth":sk.get_bone_global_rest(head).affine_inverse(),"dig_timer":.0,"traced":false
	}
	for bone in ["tail2","tail3","tail4","tail_04","frontUpr.L","frontUpr.R","frontLwr.L","frontLwr.R","rearLwr.L","rearLwr.R","neck1","head"]:
		var i=sk.find_bone(bone)
		if i>=0:z.bones[bone]=i
	node.global_position=home
	if kind==OTTER:
		if not fish:fish=Props.new().fish()
		var catch_mesh=MeshInstance3D.new()
		catch_mesh.mesh=fish
		catch_mesh.visible=false
		node.add_child(catch_mesh)
		z.fish=catch_mesh
		_state(z,"rest",1.34 if young else 3.9)
	else:_state(z,"sniff",rng.randf_range(1.76,3.3))
	actors.append(z)
	_pose(z,.04)
	return z

func _state(z,name:String,seconds:float,target:Vector3=Vector3.INF):
	z.state=name
	z.time=seconds
	z.span=seconds
	z.stuck=.0
	if target.is_finite():z.target=target

func _pool(z,forward:float,side:float)->Vector3:
	return z.home+z.axis*forward+z.side*side

func _direction(angle:float)->Vector3:
	return Vector3(sin(angle),.0,cos(angle))

func _path(z,dir:Vector3,dist:float)->bool:
	var p=_ground(z.pos+dir*dist)
	if not _allowed(p,z.kind):return false
	var deep=_surface(p)-p.y
	if z.kind==BADGER:
		if deep>-.027 or absf(p.y-z.pos.y)>dist*.52+.019 or w.land.trail(p.x,p.z)<3.16:return false
	else:
		var floor_y=z.pos.y+z.dive
		var next=p.y+maxf(.0,deep-.32*z.scale)
		if absf(next-floor_y)>dist*.61+.085:return false
	var from=z.pos+Vector3.UP*.202
	if z.depth>.21:from.y=z.wet_y+.041
	var result=g.ray(from,dir,dist+.45*z.scale)
	if result and result.normal.y<.799:return false
	return true

func _travel(z,target:Vector3,pace:float,dt:float)->bool:
	var shift=target-z.pos
	shift.y=.0
	var dist=shift.length()
	if dist<.187:
		z.speed=.0
		return true
	var angle=atan2(shift.x,shift.z)
	var steer=angle_difference(z.yaw,angle)
	var agility=7.8 if z.scare>.0 else (2.19 if z.draft>.43 else 4.79)
	z.yaw=wrapf(z.yaw+clampf(steer,-dt*agility,dt*agility),-PI,PI)
	var dir=_direction(z.yaw)
	var desired=pace*(.11+.89*clampf(1.-absf(steer)*.75,.0,1.))
	z.speed=move_toward(z.speed,desired,dt*(13. if z.scare>.0 else 6.))
	var advance=minf(dist,z.speed*dt)
	if advance<.0001:return false
	if not _path(z,dir,advance):
		var ok=false
		for shift_angle in [.42,-.42,.96,-.96,1.64,-1.64]:
			var candidate=_direction(z.yaw+shift_angle)
			if _path(z,candidate,advance):
				z.yaw+=shift_angle
				dir=candidate
				ok=true
				break
		if not ok:
			z.stuck+=dt
			z.speed=.0
			return z.stuck>.43
	z.pos+=dir*advance
	z.stuck=.0
	return false

func _watch(z,p:Vector3,dt:float):
	var d=p-z.pos
	var aim=atan2(d.x,d.z)
	z.yaw+=clampf(angle_difference(z.yaw,aim),-dt*1.34,dt*1.34)
	z.speed=.0

func _alarm(z,p:Vector3,forced:bool):
	if z.scare>1. or z.state=="submerge":return
	z.threat=p
	z.scare=8.7 if forced else 5.2
	z.carry=false
	if z.kind==OTTER:
		_state(z,"escape",3.61,_pool(z,8.72,2.1 if z.young else -1.58))
	else:
		var away=z.pos-p
		away.y=.0
		if away.length_squared()<.003:away=-z.axis
		var heading=away.normalized().rotated(Vector3.UP,rng.randf_range(-.24,.24))
		_state(z,"flee",3.32,z.pos+heading*(14.7 if forced else 9.42))

func noise(pos:Vector3):
	for z in actors:
		if pos.distance_squared_to(z.pos)<72.*72.:_alarm(z,pos,true)

func _approach():
	# Vehicles move the avatar by transform and zero CharacterBody velocity.
	# Hear a revving bike before the rider rounds the bend. Slowing the boat
	# or easing a horse to a walk allows a closer approach.
	approach_range=.0
	var bike=w.get("bike")
	if bike and bike.active:
		approach_range=9.+32.*smoothstep(.2,19.,absf(bike.speed))
		return
	var boat=w.get("boat")
	if boat and boat.active:
		approach_range=22.*smoothstep(.38,11.,absf(boat.speed))
		return
	if host.riding:
		approach_range=lerpf(4.8,15.4,smoothstep(1.6,14.,absf(host.rider_ctrl.speed)))
		if host.rider_ctrl.calm_left>.0 and absf(host.rider_ctrl.speed)<=11.:approach_range*=.72

func _danger(z,p:Vector3,dist:float,dt:float):
	z.scare=maxf(.0,z.scare-dt)
	z.pause-=dt
	if z.pause>.0:return
	z.pause=.164
	if z.scare>0. or z.state in ["submerge","escape","hide","flee"]:return
	var threat=Vector3.INF
	for animal in host.targets:
		if animal.mutant and not animal.dead and z.pos.distance_squared_to(animal.pos)<186.:
			threat=animal.pos
			break
	var speed=g.player.velocity.length() if g.player is CharacterBody3D else .0
	var limit=3.32 if speed<2. else (6.5 if speed<5.8 else 14.6)
	if w.flight.active:limit=35.
	if dist<approach_range*.71 or (dist<maxf(limit,approach_range) and host._can_reach(p+Vector3.UP*1.24,z.body_pos)):threat=p
	if threat.is_finite():
		_alarm(z,threat,false)
		if z.kind==OTTER:
			for other in actors:
				if other!=z and other.kind==OTTER:_alarm(other,threat,false)
		return
	if z.drying>.0 or (z.can_shake and z.state=="rest"):return
	if z.traced or z.state not in ["rest","sniff","wander"]:return
	if dist<9.6 and host._can_reach(p+Vector3.UP*1.22,z.head_pos):
		z.traced=true
		_state(z,"alert",1.53)

func _spray(z,crossing:bool):
	if z.pos.distance_squared_to(g.player.position)>16.8*16.8:return
	if not z.spray:
		z.spray=preload("res://scripts/riverfolk_spray.gd").new()
		z.node.add_child(z.spray)
	var ground=z.wet_y if crossing else z.pos.y
	var center=z.pos
	center.y=ground+(.017 if crossing else .326*z.scale)
	z.spray.shed(center,_direction(z.yaw),ground,z.speed,not crossing,z.scale)
	z.spray_gap=.402

func _swim(z,dt:float):
	var nursery=z.young and z.companion!=null and not z.companion.dead
	var rest=z.time<=.0
	match z.state:
		"rest","alert":
			if z.state=="alert":_watch(z,g.player.position,dt)
			z.speed=.0
			if rest:
				_state(z,"slide",6.37,_pool(z,5.43,1.16 if nursery else -.88))
		"slide","escape":
			var rush=z.state=="escape"
			if _travel(z,z.target,3.69 if rush else 1.41,dt) or rest:
				if rush and z.depth>.53:_state(z,"submerge",3.07,_pool(z,8.83,4.6 if nursery else -4.28))
				else:_state(z,"swim",6.3,_pool(z,8.14,3.93 if nursery else -3.82))
		"swim":
			var aim=z.target
			if nursery and z.companion.depth>.39:
				var adult=z.companion
				aim=adult.pos-_direction(adult.yaw)*1.12+z.side*.86
			if _travel(z,aim,1.26 if nursery else 1.05,dt) or rest:
				if z.depth>.57:
					_state(z,"dive",2.71 if nursery else 3.24,_pool(z,7.18,-1.39 if nursery else 1.71))
				else:_state(z,"return",9.86,z.home)
		"dive","submerge":
			_travel(z,z.target,2.06,dt)
			# The fish is caught under water, before the muzzle surfaces.
			if z.state=="dive" and not z.young and z.time<z.span*.316:z.carry=true
			if rest:
				if z.state=="dive":
					z.carry=not z.young
					_state(z,"return",11.2,z.home)
				else:_state(z,"swim",5.3,_pool(z,6.56,2.68))
		"return":
			if _travel(z,z.home,1.38,dt) or rest:
				if z.depth>.24:_state(z,"slide",3.69,z.home)
				else:_state(z,"feed" if z.carry else "rest",3.37 if z.carry else 2.84)
		"feed":
			z.speed=.0
			if z.time<.73:z.carry=false
			if rest:_state(z,"rest",rng.randf_range(1.4,3.47))
	var earlier=z.depth
	var bath=_surface(z.pos)
	var bed=w.height(z.pos.x,z.pos.z)
	z.wet_y=bath
	z.depth=bath-bed
	z.draft=smoothstep(.061,.32*z.scale,z.depth)
	var was_under=z.dive>.13
	var dip=.0
	if z.state in ["dive","submerge"]:
		var t=1.-clampf(z.time/z.span,.0,1.)
		dip=(1.-smoothstep(.68,1.,t))*smoothstep(.0,.22,t)
	z.dive=clampf(z.depth-.39*z.scale,.0,.523)*dip
	z.pos.y=maxf(bed,bath-.337*z.scale-z.dive)
	z.pos.y=maxf(bed,z.pos.y+z.draft*.009*sin(z.age*4.71+z.phase))
	z.ripple-=dt
	var resurfacing=was_under and z.dive<=.13
	if z.depth>.047 and (resurfacing or z.ripple<=.0) and z.pos.distance_squared_to(g.player.position)<32.*32.:
		var at=z.pos+_direction(z.yaw)*.21*z.scale
		at.y=bath
		var weight=.82 if resurfacing else (.19 if z.dive>.13 else .46)
		if z.pos.x< -2200.:w.westalpine.wake(at,weight)
		else:w.rivers.wake(at,weight)
		if resurfacing and not g.testing and g.audio.has("creek0"):
			g.sound("creek0",-15.6,rng.randf_range(1.08,1.19),at)
		z.ripple=rng.randf_range(.49,.75)
	var crossing=(z.depth<.108 and earlier>=.108) or (z.depth>.183 and earlier<=.183)
	if z.spray:z.spray.tick(dt)
	z.spray_gap-=dt
	if z.spray_gap<=.0 and (crossing or resurfacing):
		_spray(z,true)
	if z.depth>.23:z.can_shake=true
	if z.can_shake and z.depth<.01 and z.state=="rest" and z.span-z.time>.34:
		z.can_shake=false
		z.drying=.797
		_spray(z,false)
	z.drying=maxf(.0,z.drying-dt)
	if z.depth<.016:host.ecology.footfall(z)

func _forage(z):
	if forage_rest>.0 or food_patch!=null:return
	var p=_ground(z.pos+_direction(z.yaw)*.42)
	if not _allowed(p,BADGER) or not _clear(p) or _surface(p)>p.y-.12:return
	if absf(p.y-z.pos.y)>.21:return
	if not mushrooms:mushrooms=Props.new().cache_mesh()
	food_patch=MeshInstance3D.new()
	food_patch.mesh=mushrooms
	food_patch.visibility_range_end=54.
	w.root.add_child(food_patch)
	var up=w.land.slope(p.x,p.z)
	food_patch.basis=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,z.phase)
	food_at=p
	food_age=.0
	food_patch.global_position=p-Vector3.UP*.224

func _wood(z,dt:float):
	match z.state:
		"alert":
			_watch(z,g.player.position,dt)
			if z.time<=.0:_state(z,"sniff",1.91)
		"sniff":
			z.speed=.0
			if z.time<=.0:
				z.dig_timer=.74
				_state(z,"dig",3.29)
		"dig":
			z.speed=.0
			if z.dig_timer>.0:
				z.dig_timer-=dt
				if z.dig_timer<=.0:_forage(z)
			if z.time<=.0:
				var angle=rng.randf()*TAU
				var radius=rng.randf_range(2.4,6.4)
				_state(z,"wander",10.6,z.home+_direction(angle)*radius)
		"wander":
			if _travel(z,z.target,.756,dt) or z.time<=0.:_state(z,"rest",3.53)
		"rest":
			z.speed=.0
			if z.time<=.0:_state(z,"sniff",3.38)
		"flee":
			if _travel(z,z.target,4.94,dt) or z.time<=0.:_state(z,"hide",4.2)
		"hide":
			z.speed=.0
			if z.time<=.0:_state(z,"wander",12.4,z.home)
	z.pos.y=w.height(z.pos.x,z.pos.z)
	host.ecology.footfall(z)

func _turn(z,bone:String,axis:Vector3,angle:float):
	if not z.bones.has(bone):return
	var sk=z.sk
	var i=z.bones[bone]
	var parent=sk.get_bone_parent(i)
	var initial=sk.get_bone_pose_rotation(i)
	var local=(sk.get_bone_global_pose(parent).basis.inverse()*axis).normalized()
	if not z.clean.has(i):z.clean[i]=initial
	sk.set_bone_pose_rotation(i,Quaternion(local,angle)*initial)

func _pose(z,dt:float):
	var clip="idle"
	var rate=z.cadence
	if z.speed>.1:
		if z.draft<.68:
			var running=z.speed>1.92
			clip="run" if running else "walk"
			var stride=(3.74 if running else 1.05)*z.scale
			rate*=clampf(z.speed/stride,.51,1.52)
	elif z.state in ["dig","sniff"]:clip="sniff"
	elif z.kind==OTTER and z.state in ["rest","alert","feed"]:clip="sit"
	elif z.kind==BADGER and z.state=="rest":clip="stretch"
	for i in z.clean:z.sk.set_bone_pose_rotation(i,z.clean[i])
	z.clean.clear()
	if z.clip!=clip:
		z.anim.play(clip,.146)
		z.clip=clip
	z.anim.advance(dt*rate)
	var f=_direction(z.yaw)
	var right=Vector3(f.z,0.,-f.x)
	var on_land=1.-z.draft
	var pitch=.0
	var incline=.0
	if on_land>.01:
		var n=w.land.slope(z.pos.x,z.pos.z)
		pitch=clampf(atan(n.dot(f)/n.y),-.53,.53)
		incline=clampf(atan(-n.dot(right)/n.y),-.39,.39)
	var factor=1.-exp(-dt*12.5)
	z.slope=lerpf(z.slope,pitch*on_land+.047*z.draft,factor)
	z.bank=lerpf(z.bank,incline*on_land,factor)
	var rhythm=z.age*8.89+z.phase
	if z.draft>.014:
		# Counterphase sculling, a backstroke from the hind legs and an
		# undulating tail. Apply on top of this frame's unmodified animation.
		for pair in [1.,-1.]:
			var suffix=".L" if pair>0. else ".R"
			var stroke=sin(rhythm)*pair
			_turn(z,"frontUpr"+suffix,Vector3.RIGHT,z.draft*(.63+.62*stroke))
			_turn(z,"frontLwr"+suffix,Vector3.RIGHT,z.draft*(.17+.34*cos(rhythm)*pair))
			_turn(z,"rearLwr"+suffix,Vector3.RIGHT,z.draft*(.89-.26*stroke))
		var k=0.
		for bone in ["tail2","tail3","tail4","tail_04"]:
			_turn(z,bone,Vector3.UP,z.draft*(.257*sin(rhythm*.61-k)-.073))
			k+=.74
		_turn(z,"neck1",Vector3.RIGHT,z.draft*(-.13+.086*sin(rhythm*.47)))
	elif z.state=="dig":
		_turn(z,"frontLwr.L",Vector3.RIGHT,.61*sin(rhythm*1.76))
		_turn(z,"frontLwr.R",Vector3.RIGHT,-.61*sin(rhythm*1.76))
		_turn(z,"head",Vector3.RIGHT,.131+.078*sin(rhythm*1.76))
	elif z.state=="alert":
		_turn(z,"head",Vector3.UP,.26*sin(rhythm*.48))
	if z.kind==OTTER:
		# Weight shifts aft on the bank. Keep the heavy rudder low through
		# the transition from swimming to walking and clear of the ground.
		z.stride=lerpf(z.stride,on_land if clip in ["run","walk"] else .0,factor)
		z.settle=lerpf(z.settle,1. if clip=="sit" else .0,factor)
		var bend=z.stride*(1.-.07*sin(rhythm))
		if bend>.014 or z.settle>.014:
			_turn(z,"tail2",Vector3.RIGHT,-.459*bend+.137*z.settle)
			_turn(z,"tail3",Vector3.RIGHT,-.296*bend)
			_turn(z,"tail4",Vector3.RIGHT,-.141*bend)
		var phase=.797-z.drying
		var shake=smoothstep(.0,.124,phase)*(1.-smoothstep(.432,.797,phase))
		var shake_angle=shake*sin(phase*38.8)
		if z.drying>.0:
			_turn(z,"neck1",Vector3.BACK,.344*shake_angle)
			_turn(z,"head",Vector3.UP,.251*shake_angle)
			_turn(z,"tail2",Vector3.UP,-.168*shake_angle)
			z.bank+=shake_angle*.052
		if z.state=="feed" and z.carry:
			var meal=smoothstep(.0,.719,z.span-z.time)
			_turn(z,"neck1",Vector3.RIGHT,meal*(.25+.067*sin(rhythm*1.46)))
			_turn(z,"head",Vector3.RIGHT,meal*(.192+.092*sin(rhythm*1.63)))
		var wet=move_toward(z.wet,1. if z.depth>.1 else .0,dt*(1.79 if z.depth>.1 else .069))
		if wet!=z.wet:
			z.skin.roughness=lerpf(.87,.608,wet)
			z.skin.albedo_color=z.coat.lerp(Color("c3cace"),wet*.59)
		z.wet=wet
		z.fish.visible=z.carry
		if z.carry:
			var jaw=z.sk.get_bone_global_pose(z.head)*z.mouth
			var hold=smoothstep(.732,1.78,z.time) if z.state=="feed" else 1.
			var position=jaw*Vector3(.0,.391,.52+.063*hold)
			var twist=Basis(Vector3.BACK,-.134+.094*sin(rhythm))
			var grip=jaw.basis*twist
			grip=grip.scaled_local(Vector3(.079+.921*hold,.47+.53*hold,.69+.31*hold))
			z.fish.transform=Transform3D(grip,position)
	z.node.global_position=z.pos+Vector3.UP*(.033*z.settle*z.scale)
	z.node.rotation=Vector3(z.slope,z.yaw,z.bank)
	var base=z.sk.global_transform
	z.head_pos=base*z.sk.get_bone_global_pose(z.head).origin
	z.body_pos=base*z.sk.get_bone_global_pose(z.middle).origin
	z.body_pos=z.body_pos.lerp(z.head_pos,.47)-f*(.22 if z.kind==OTTER else .17)*z.scale
	if z.draft>.6:z.body_pos=z.body_pos.lerp(z.head_pos,.69)

func _cache_step(p:Vector3,dt:float):
	can_take=false
	if not food_patch:return
	food_age+=dt
	var delta=p.distance_squared_to(food_at)
	if delta>117.*117. or food_age>206. or not _allowed(food_at,BADGER):
		_clear_cache()
		return
	if food_age<1.8:food_patch.global_position=food_at-Vector3.UP*.224*(1.-smoothstep(.0,1.58,food_age))
	if delta>2.65*2.65 or food_age<1.48 or host.riding or w.flight.active:return
	if host._can_reach(p+Vector3.UP*1.26,food_at+Vector3.UP*.15):can_take=true

func interact()->bool:
	if not can_take or food_patch==null:return false
	var p=g.player.position
	if p.distance_squared_to(food_at)>2.65*2.65 or host.riding or w.flight.active:return false
	if not host._can_reach(p+Vector3.UP*1.26,food_at+Vector3.UP*.15):return false
	if g.camp.enabled:
		g.camp.d.food+=1
		g.notice("找到新鲜牛肝菌    /    社区口粮 +1",3.1)
	else:
		g.scrap+=2
		g.notice("用牛肝菌换取零件 +2",3.1)
	g.sound("ping",-8.,1.21)
	forage_rest=288.
	_clear_cache()
	return true

func focus(cam):
	var eye=cam.global_position
	var dir=-cam.global_basis.z
	var best=1.
	var choice=null
	observed_distance=.0
	for z in actors:
		if z.dive>.133 or z.dead:continue
		for aim in [z.head_pos,z.body_pos]:
			var d=aim-eye
			var along=dir.dot(d)
			if along<.27 or along>129.:continue
			var radius=.269*z.scale+.014*along
			var score=(d-dir*along).length_squared()/(radius*radius)
			if score>=best or not host._can_reach(eye,aim):continue
			best=score
			choice=z
			observed_distance=along
	return choice

func step(dt:float):
	_approach()
	elapsed+=dt
	forage_rest=maxf(.0,forage_rest-dt)
	var p=g.player.position
	scan-=dt
	if scan<=.0:
		scan=.51
		_scan(p)
	_cache_step(p,dt)
	for z in actors:
		var distance=p.distance_squared_to(z.pos)
		var gap=.085 if distance>63.*63. else (.047 if distance>27.*27. else .0)
		z.tick+=dt
		if z.tick<gap:continue
		var delta=minf(.118,z.tick)
		z.tick=.0
		z.age+=delta
		z.time-=delta
		_danger(z,p,sqrt(distance),delta)
		if z.kind==OTTER:_swim(z,delta)
		else:_wood(z,delta)
		_pose(z,delta)
