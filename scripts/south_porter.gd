extends "res://scripts/south_resident.gd"
# Residents share the game's local rigs. A copy of the existing walk cycle
# is stripped of travel, then advanced by the distance actually walked.
const Craft=preload("res://scripts/south_craft.gd")
const PATROL=[Vector3(-2.17,.043,17.63),Vector3(-2.72,.043,23.617),Vector3(-2.866,.043,29.041),Vector3(-2.079,.043,36.456),Vector3(-1.349,.043,42.19),Vector3(1.812,.043,41.286),Vector3(2.146,.043,36.127),Vector3(2.622,.043,27.52),Vector3(2.074,.043,21.016),Vector3(.419,.043,17.912)]
var stride=1.231
var speed=.0
var next=1
var pause=.0
var travel=.0
var origin=Vector3.ZERO
var elapsed=.0
var attention=0.
var shop_station=false
var shoulder
var elbow
var palm
var skull
var rig
var work_pose=.0
var serving=false

func _init(parent,k,role,p):
	super(parent,k,role,p)
	origin=p
	shop_station=role!=2
	tag={2:"挑鱼人  拓也",3:"食堂师傅  阿澪",5:"补网匠  守"}[id]
	base=.0 if id==2 else -.372
	node.rotation.y=base
	_hat(k)
	fill.light_energy=.138 if id!=2 else .067
	fill.position.y=1.561 if id!=3 else 1.418
	if id==5:return
	if id==3:
		_apron()
		rig=node.find_children("*","Skeleton3D",true,false)[0]
		shoulder=rig.find_bone("mixamorig_RightArm")
		elbow=rig.find_bone("mixamorig_RightForeArm")
		palm=rig.find_bone("mixamorig_RightHand")
		skull=rig.find_bone("mixamorig_Head")
	# Keep the collision body independent of the animated skeleton.
	var moving_body=AnimatableBody3D.new()
	moving_body.sync_to_physics=false
	moving_body.collision_mask=0
	var shape=body.get_child(0)
	body.remove_child(shape)
	moving_body.add_child(shape)
	body.free()
	body=moving_body
	node.add_child(body)
	var actor=load("res://assets/neighbors/arjun.glb").instantiate()
	var player=actor.find_child("AnimationPlayer",true,false)
	var clip=player.get_animation("Walk").duplicate()
	actor.free()
	var library=AnimationLibrary.new()
	clip.loop_mode=Animation.LOOP_LINEAR
	for t in range(clip.get_track_count()):
		if clip.track_get_type(t)!=Animation.TYPE_POSITION_3D or not str(clip.track_get_path(t)).ends_with("mixamorig_Hips"):continue
		var start=clip.position_track_interpolate(t,.0)
		var end=clip.track_get_key_value(t,clip.track_get_key_count(t)-1)
		stride=Vector2(end.x-start.x,end.z-start.z).length()/clip.length
		for j in clip.track_get_key_count(t):
			var original=clip.track_get_key_value(t,j)
			var reference=start.lerp(end,clip.track_get_key_time(t,j)/clip.length)
			clip.track_set_key_value(t,j,original-Vector3(reference.x,0.,reference.z))
	library.add_animation("Walk",clip)
	anim.add_animation_library("harbor",library)

func _apron():
	var outfit=node.find_child("Outfit_original",true,false)
	if not outfit:return
	var fabric=outfit.get_active_material(0)
	if not fabric is StandardMaterial3D or not fabric.albedo_texture:return
	var cotton=ShaderMaterial.new()
	cotton.shader=preload("res://scripts/south_apron.gdshader")
	cotton.set_shader_parameter("base",fabric.albedo_texture)
	if fabric.normal_texture:
		cotton.set_shader_parameter("textured",true)
		cotton.set_shader_parameter("detail",fabric.normal_texture)
	outfit.material_override=cotton

func _hat(k):
	var sk=node.find_children("*","Skeleton3D",true,false)
	if sk.is_empty():return
	var skeleton=sk[0]
	var idx=skeleton.find_bone("mixamorig_Head")
	if idx<0:return
	var cap=BoneAttachment3D.new()
	skeleton.add_child(cap)
	cap.bone_idx=idx
	var mount=Node3D.new()
	cap.add_child(mount)
	var y=1.78 if id==2 else (1.687 if id==3 else 1.762)
	var basis=skeleton.get_bone_global_rest(idx)
	mount.transform=basis.affine_inverse()*Transform3D(Basis(Vector3.RIGHT,-.063),Vector3(.0,y,basis.origin.z+.014 if id==3 else .009))
	if id==3:mount.scale=Vector3(.816,.913,.812)
	var craft=Craft.new(mount,k)
	craft.limit=53.
	if id==2:
		craft.turn(Vector3.ZERO,[[.0,.074],[.096,.072],[.288,-.069],[.334,-.076],[.327,-.055],[.103,.103],[.038,.126],[.0,.132]],"c99758","cloth",Vector3.ONE,Vector3.UP,30)
		for n in range(1,10):
			var r=.087+n*.026
			craft.hoop(Vector3.UP*(.103-(r-.1)*.685),r,.004,"8d5f36",Vector3.UP,"cloth")
		craft.hoop(Vector3.UP*(-.051),.317,.011,"413a31",Vector3.UP,"cloth")
		craft.pole(Vector3.UP*.123,.028,.044,"57483a","cloth")
	else:
		var shade="f1e4cb" if id==3 else "374c62"
		craft.turn(Vector3.ZERO,[[.118,-.035],[.13,-.027],[.131,.017],[.122,.066],[.084,.096],[.041,.113],[.0,.116]],shade,"cloth",Vector3(1.,1.,1.15),Vector3.UP,20)
		craft.pole(Vector3(.0,-.008,.0),.042,.142,shade,"cloth")
		if id==3:
			for sign0 in [-1.,1.]:
				craft.oval(Vector3(.127,.031*sign0,.044),Vector3(.062,.091,.053),"b33824","cloth",Basis(Vector3.RIGHT,.512*sign0))
		else:
			craft.oval(Vector3(.0,-.021,.112),Vector3(.266,.031,.242),"233650","cloth")
	craft.flush()

func reset():
	super()
	speed=.0
	pause=.0
	attention=.0
	elapsed=.0
	anim.speed_scale=1.
	work_pose=.0
	serving=false
	if id==3:node.position=origin

func tick(dt,t,player):
	if shop_station:
		# A counter fronts the local +Z axis, irrespective of street side.
		super(dt,t,node.global_position+node.get_parent().global_basis.inverse()*(player-node.global_position))
		return
	var separation=player-node.global_position
	if separation.length_squared()>87.*87.:return
	elapsed+=dt
	if separation.length_squared()>28.*28. and elapsed<.091:return
	dt=minf(.129,elapsed)
	elapsed=.0
	pause=maxf(.0,pause-dt)
	attention=maxf(.0,attention-dt)
	if separation.length_squared()<2.329*2.329:attention=.687
	var delta=PATROL[next]-node.position
	if delta.length()<.071:
		pause=2.784 if next in [2,4,7,9] else .0
		if next==4:base=.141
		if next==2:base=-1.457
		if next==7:base=1.378
		next=(next+1)%PATROL.size()
		delta=PATROL[next]-node.position
	var desired=1.316 if pause<=.0 and attention<=.0 and speaking<=.0 else .0
	var direction=delta.normalized()
	if desired>.0:
		var bearing=atan2(direction.x,direction.z)
		base=lerp_angle(base,bearing,1.-exp(-dt*6.78))
		if absf(wrapf(bearing-base,-PI,PI))>.567:desired=.0
	if attention>.0 or speaking>.0:
		var bearing=atan2(separation.x,separation.z)
		base=lerp_angle(base,bearing,1.-exp(-dt*3.82))
	speed=move_toward(speed,desired,dt*(4.951 if desired>.0 else 7.164))
	var advance=minf(speed*dt,delta.length())
	if advance>.00001 and (separation-direction*advance).length_squared()>1.244:
		node.position+=advance*direction
		travel+=advance
	else:speed=.0
	if speed<.13 or speaking>.0:
		anim.speed_scale=1.
		super(dt,t,player)
	else:
		node.rotation.y=lerp_angle(node.rotation.y,base,1.-exp(-dt*9.476))
		wave=.0
		idle=.0
		last=.0
		_play("harbor/Walk")
		anim.speed_scale=clampf(speed/maxf(.1,stride),.416,1.311)
		anim.advance(dt)
		if separation.length_squared()<112.:
			var v=pow(maxf(.0,cos((t+phase)*1.627)),267.)
			face.set_blend_shape_value(1,v)
			face.set_blend_shape_value(2,v)
			face.set_blend_shape_value(3,.0)

# Walk behind the service counter and reach the spoon with a two-link solve.
# Both targets are in shop space, independent of the building's street side.
const STOVE_MARK=Vector3(-.527,.067,-1.798)

func prepare(dt,t,active,room,guest):
	if not active and not serving:
		tick(dt,t,guest)
		return
	serving=true
	var goal=STOVE_MARK if active else origin
	var delta=goal-node.position
	var remaining=delta.length()
	var turn=atan2(delta.x,delta.z) if remaining>.018 else (-.117 if active else -.372)
	node.rotation.y=lerp_angle(node.rotation.y,turn,1.-exp(-dt*9.112))
	speaking=.0
	wave=.0
	delay=4.
	if remaining>.018:
		var target=node.position.move_toward(goal,dt*1.418)
		var shoulder_room=node.get_parent().to_global(target)
		if shoulder_room.distance_squared_to(guest)>.889:
			node.position=target
			_play("harbor/Walk")
			anim.speed_scale=1.418/maxf(.47,stride)
		else:_play("Idle")
	else:
		node.position=goal
		anim.speed_scale=1.
		_play("Idle")
	anim.advance(dt)
	work_pose=move_toward(work_pose,1. if active and remaining<.093 else .0,dt*4.17)
	if work_pose>.0:
		var ladle=room.dial.transform*Vector3(.0,.238,-.16)
		var target=node.transform.affine_inverse()*ladle
		_reach(target,work_pose)
		var down=Basis(Vector3.RIGHT,.394)*rig.get_bone_global_rest(skull).basis
		_rotate(skull,down,work_pose)
	if not active and remaining<.019:serving=false

func _rotate(index,basis,weight):
	var parent=rig.get_bone_parent(index)
	var local=(rig.get_bone_global_pose(parent).basis.inverse()*basis).orthonormalized()
	var q=rig.get_bone_pose_rotation(index)
	rig.set_bone_pose_rotation(index,q.slerp(local.get_rotation_quaternion(),weight))

func _point(index,child,end,weight):
	var origin0=rig.get_bone_global_rest(index)
	var a=rig.get_bone_global_rest(child).origin-origin0.origin
	var b=end-rig.get_bone_global_pose(index).origin
	if a.length_squared()<.0001 or b.length_squared()<.0001:return
	_rotate(index,Basis(Quaternion(a.normalized(),b.normalized()))*origin0.basis,weight)

func _reach(marker,weight):
	var start=rig.get_bone_global_pose(shoulder).origin
	var wrist=marker-Vector3(.0,.016,.058)
	var first=rig.get_bone_rest(elbow).origin.length()
	var second=rig.get_bone_rest(palm).origin.length()
	var length=clampf(wrist.distance_to(start),.136,first+second-.001)
	var aim=(wrist-start).normalized()
	var bend=Vector3(-.46,-1.,.0)
	bend=(bend-aim*bend.dot(aim)).normalized()
	var offset=(length*length+first*first-second*second)/(2.*length)
	var mid=start+aim*offset+bend*sqrt(maxf(.0,first*first-offset*offset))
	_point(shoulder,elbow,mid,weight)
	_point(elbow,palm,wrist,weight)
	var finger=rig.find_bone("mixamorig_RightHandMiddle1")
	if finger>=0:_point(palm,finger,marker,weight)
