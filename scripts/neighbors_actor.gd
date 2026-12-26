extends RefCounted

# A private animation player lets the face and hands continue a conversation
# while the rest of the settlement is on pause.
const Wardrobe=preload("res://scripts/neighbors_coat.gd")
var node
var body
var animation
var skeleton
var portrait
var breath
var fill
var id
var focus=Vector3(.0,1.59,.067)
var attentive=false
var voice=.0
var duration=.0
var pace=.0
var nod=.0
var stride=1.214
var mood=""
var gesture=""
var direction=.0
var incline=.0
var head
var neck
var spine
var eyes=[]
var bone_base={}
var channels={}
var seed_time=.0
var welcome=false
var lip=.0
var close_detail=false
var attention=.0
var rest_axis

func _init(root,asset,index,spot,yaw):
	id=index
	seed_time=(id+1)*1.715
	node=load("res://assets/neighbors/"+asset+".glb").instantiate()
	node.name="Resident"+str(index)
	node.position=spot
	node.rotation.y=yaw
	root.add_child(node)
	portrait=node.find_child("Body",true,false)
	animation=node.find_child("AnimationPlayer",true,false)
	skeleton=node.find_children("*","Skeleton3D",true,false)[0]
	head=skeleton.find_bone("mixamorig_Head")
	rest_axis=skeleton.get_bone_global_rest(head).basis.orthonormalized().inverse()*Vector3.BACK
	neck=skeleton.find_bone("mixamorig_Neck")
	spine=skeleton.find_bone("mixamorig_Spine2")
	eyes=[skeleton.find_bone("mixamorig_LeftEye"),skeleton.find_bone("mixamorig_RightEye")]
	for j in portrait.get_blend_shape_count():channels[portrait.mesh.get_blend_shape_name(j)]=j
	for part in node.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end=90.
		part.visibility_range_end_margin=3.
	var kit=Wardrobe.new()
	kit.dress(node,skeleton,0 if id==3 else id)
	if id==3:
		var cap=skeleton.get_child(skeleton.get_child_count()-1)
		if cap is MeshInstance3D and cap.material_override is ShaderMaterial:
			cap.material_override.set_shader_parameter("wool",Color("3e604f"))
			cap.material_override.set_shader_parameter("cap",Color("8f3834"))
		var coat=node.find_child("Outfit_original",true,false)
		if coat and coat.material_override is ShaderMaterial:coat.material_override.set_shader_parameter("kind",3)
	_setup_animation()
	body=AnimatableBody3D.new()
	body.sync_to_physics=false
	body.collision_layer=0
	body.collision_mask=0
	node.add_child(body)
	var capsule=CollisionShape3D.new()
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.height=1.682 if id in [0,3] else 1.753
	capsule.shape.radius=.263 if id in [0,3] else .289
	capsule.position.y=capsule.shape.height*.5
	body.add_child(capsule)
	fill=OmniLight3D.new()
	fill.light_color=Color("ffd7ae")
	fill.light_specular=.143
	fill.omni_range=1.26
	fill.omni_attenuation=1.676
	fill.light_energy=.282
	fill.distance_fade_enabled=true
	fill.distance_fade_begin=4.
	fill.distance_fade_length=2.2
	node.add_child(fill)
	breath=_vapour()
	focus=_eyes()-node.global_position

func _setup_animation():
	animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var library=AnimationLibrary.new()
	for key in ["Idle","Wave","Talk","Think","Walk","Confident","Laugh","Shrug"]:
		var clip=animation.get_animation(key).duplicate()
		if key in ["Walk","Idle","Talk"]:clip.loop_mode=Animation.LOOP_LINEAR
		else:clip.loop_mode=Animation.LOOP_NONE
		if key=="Walk":
			for t in clip.get_track_count():
				if clip.track_get_type(t)!=Animation.TYPE_POSITION_3D or not str(clip.track_get_path(t)).ends_with("mixamorig_Hips"):continue
				var start=clip.position_track_interpolate(t,.0)
				var end=clip.track_get_key_value(t,clip.track_get_key_count(t)-1)
				stride=Vector2(end.x-start.x,end.z-start.z).length()/clip.length
				# Remove linear travel only. Preserve the recorded weight shift.
				for j in clip.track_get_key_count(t):
					var k=clip.track_get_key_value(t,j)
					var l=start.lerp(end,clip.track_get_key_time(t,j)/clip.length)
					clip.track_set_key_value(t,j,k-Vector3(l.x,0.,l.z))
		library.add_animation(key,clip)
	animation.add_animation_library("resident",library)
	_play("Idle",.0)
	animation.advance(.937+id*2.433)

func _play(key,fade=.296,at=.0):
	if gesture==key and animation.is_playing():return
	gesture=key
	animation.play("resident/"+key,fade)
	if at>.0:animation.seek(at,true)

func walk(speed):
	pace=speed
	if voice>.0:return
	_play("Walk" if pace>.084 else "Idle",.286)

func finish():
	voice=.0
	mood=""
	pace=.0
	nod=.0
	lip=.0
	_play("Idle",.274)

func say(intent,span):
	voice=maxf(.171,span)
	duration=voice
	mood=intent
	nod=.86 if mood in ["thanks","yes","agree","hello"] else .0
	match mood:
		"wave","hello":_play("Wave",.233,.188)
		"laugh","thanks":_play("Laugh",.326,.141)
		"think","worry","sad":_play("Think",.344,.402)
		"no","doubt","shrug":_play("Shrug",.297)
		"yes","agree":_play("Confident",.273,.461)
		_:_play("Talk",.235,.171+fposmod(seed_time*3.571,5.639))

func look(point,dt,snap=false):
	var d=point-node.global_position
	var bearing=atan2(d.x,d.z)
	var body_yaw=node.rotation.y
	var diff=angle_difference(body_yaw,bearing)
	var dead_zone=.121 if attentive else .238
	if snap:
		body_yaw=bearing
	elif absf(diff)>dead_zone:
		body_yaw=rotate_toward(body_yaw,bearing-signf(diff)*dead_zone*.48,dt*(2.627 if attentive else 1.951))
	node.rotation.y=body_yaw
	var target=clampf(angle_difference(body_yaw,bearing),-.684,.684)
	var tilt=clampf(-atan2(d.y-focus.y,maxf(Vector2(d.x,d.z).length(),.371)),-.381,.446)
	var weight=1. if snap else 1.-exp(-7.434*dt)
	direction=lerpf(direction,target,weight)
	incline=lerpf(incline,tilt,weight)

func _eyes():
	var a=skeleton.get_bone_global_pose(eyes[0]).origin
	var b=skeleton.get_bone_global_pose(eyes[1]).origin
	return skeleton.global_transform*((a+b)*.5)

func _overlay(index,angle,pitch,bank):
	var pose=skeleton.get_bone_pose_rotation(index)
	bone_base[index]=pose
	var parent=skeleton.get_bone_parent(index)
	var basis=skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	var delta=Basis.from_euler(Vector3(pitch,angle,bank))
	skeleton.set_bone_pose_rotation(index,(basis.inverse()*delta*basis).get_rotation_quaternion()*pose)

func _expression(dt,t,elapsed):
	var blink=1.-smoothstep(.012,.123,absf(fposmod(t,3.53+id*.376)-1.477))
	blink=maxf(blink,1.-smoothstep(.01,.096,absf(fposmod(t,7.356+id*.433)-2.253)))
	var positive=mood in ["yes","laugh","wave","hello","thanks","agree"]
	var negative=mood in ["no","worry","think","sad","doubt"]
	var smiling=.382 if positive else (.034 if negative else (.201 if attentive else .092))
	var speaking=voice>.0 and mood!="wave"
	var stress=(.53+.266*sin(elapsed*15.717)+.135*sin(elapsed*28.557)+.108*cos(elapsed*11.813)) if speaking else .0
	var pause=smoothstep(.04,.189,elapsed)*(1.-smoothstep(.0,.143,.143-voice)) if speaking else .0
	stress*=pause*smoothstep(-.992,-.451,sin(elapsed*4.17+.651))
	lip=lerpf(lip,stress,1.-exp(-21.*dt))
	var narrow=lip*(.5+.5*sin(elapsed*12.73))
	var focus_shift=.039*sin(t*.91)+.019*sin(t*4.173)+clampf(direction*.516,-.233,.233)
	for name in channels:
		var v=.0
		match name:
			"eyeBlinkLeft","eyeBlinkRight":v=blink
			"mouthSmileLeft","mouthSmileRight":v=smiling
			"mouthFrownLeft","mouthFrownRight":v=.217 if negative else .0
			"eyeSquintLeft","eyeSquintRight":v=.163 if positive else .033
			"browDownLeft","browDownRight":v=.183 if negative else .0
			"browInnerUp":v=(.148 if attentive else .037)+.183*lip
			"jawOpen":v=.358*lip
			"mouthFunnel":v=.317*narrow
			"mouthPucker":v=.176*narrow
			"mouthClose":v=.062 if speaking and lip<.125 else .0
			"mouthStretchLeft","mouthStretchRight":v=.159*(lip-narrow)
			"eyeLookInLeft","eyeLookOutRight":v=maxf(.0,-focus_shift)
			"eyeLookInRight","eyeLookOutLeft":v=maxf(.0,focus_shift)
		var idx=channels[name]
		var rate=19.8 if name.begins_with("eyeBlink") else 6.66
		portrait.set_blend_shape_value(idx,move_toward(portrait.get_blend_shape_value(idx),v,dt*rate))

func step(dt,clock,night,detail):
	var t=clock+seed_time
	var elapsed=duration-voice
	if voice>0.:
		voice=maxf(.0,voice-dt)
		if voice<=.0:finish()
		elif not animation.is_playing():_play("Talk" if mood!="wave" else "Idle",.341)
	nod=maxf(.0,nod-dt)
	for index in bone_base:skeleton.set_bone_pose_rotation(index,bone_base[index])
	animation.speed_scale=clampf(pace/maxf(.1,stride),.32,1.124) if gesture=="Walk" else (1.04 if gesture=="Wave" else .947)
	animation.advance(dt)
	var nod_angle=.137*sin(nod*TAU/.86)*sin(PI*nod/.86)
	var shake=.107*sin(elapsed*12.05)*minf(1.,voice*2.) if mood in ["no","doubt"] else .0
	var tilt=incline+nod_angle+.019*sin(t*3.21)+.025*lip
	var turn=direction+shake+.044*sin(t*.993)+.018*sin(t*2.283)
	# Keep the speaker's focus on the approaching visitor while preserving
	# part of the head motion recorded in idle and speaking clips.
	attention=lerpf(attention,1. if attentive else .0,1.-exp(-6.12*dt))
	if attention>.01:
		var forward=(skeleton.get_bone_global_pose(head).basis*rest_axis).normalized()
		turn-=clampf(atan2(forward.x,forward.z),-.82,.82)*attention*.786
		tilt+=clampf(asin(clampf(forward.y,-1.,1.)),-.35,.35)*attention*.581
	_overlay(spine,turn*.121,tilt*.114,.012*sin(t*1.927))
	_overlay(neck,turn*.368,tilt*.394,.014*sin(t*1.01))
	_overlay(head,turn*.511,tilt*.492,.041*sin(t*.913))
	var eye=_eyes()
	focus=focus.lerp(eye-node.global_position,1.-exp(-7.141*dt))
	if detail:_expression(dt,t,elapsed)
	elif close_detail:_expression(1.,.061,.0)
	close_detail=detail
	fill.visible=detail
	if detail:
		fill.position=Vector3(.138,focus.y+.078,.684)
		fill.light_energy=.127+.171*night
	var exhale=detail and (fposmod(t,4.413)<.611 or (lip>.27 and fposmod(t,1.64)<.274))
	breath.emitting=exhale
	if exhale:
		breath.global_position=eye+node.global_basis*Vector3(0.,-.058,.049)
		breath.rotation.y=node.rotation.y

func _vapour():
	var n=GPUParticles3D.new()
	n.emitting=false
	n.amount=12
	n.lifetime=.847
	n.draw_pass_1=QuadMesh.new()
	n.draw_pass_1.size=Vector2(.182,.149)
	n.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/neighbors_mist.gdshader")
	n.draw_pass_1.material=mat
	var part=ParticleProcessMaterial.new()
	part.direction=Vector3(.0,.04,1.)
	part.spread=13.54
	part.initial_velocity_min=.244
	part.initial_velocity_max=.429
	part.gravity=Vector3(.159,.146,.013)
	part.scale_min=.62
	part.scale_max=1.46
	var ramp=GradientTexture1D.new()
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([.0,.179,.45,1.])
	grad.colors=PackedColorArray([Color(1.,1.,1.,.0),Color(1.,1.,1.,.106),Color(1.,1.,1.,.052),Color(1.,1.,1.,.0)])
	ramp.gradient=grad
	part.color_ramp=ramp
	n.process_material=part
	node.get_parent().add_child(n)
	return n
