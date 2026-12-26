extends RefCounted
# A fixed ring of tread strips follows the contact patch. Distance, not FPS,
# controls stamping. Local axes keep each strip flush with the cross-slope.
const SIZE=273
var marks=MultiMeshInstance3D.new()
var ink=ShaderMaterial.new()
var head=0
var cursor=Vector3.INF
var dust
var kind=-1
var time=0.
var w
var cooldown=0.

func _init(world):
	w=world
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.mesh.size=Vector2.ONE
	batch.instance_count=SIZE
	batch.visible_instance_count=0
	ink.shader=preload("res://scripts/tireprint.gdshader")
	marks.multimesh=batch
	marks.material_override=ink
	marks.cast_shadow=0
	marks.name="WheelTracks"
	w.root.add_child(marks)
	if DisplayServer.get_name()=="headless":return
	dust=GPUParticles3D.new()
	dust.emitting=false
	dust.amount=96
	dust.lifetime=.74
	dust.randomness=.63
	dust.visibility_aabb=AABB(Vector3(-36,-4,-36),Vector3(72,12,72))
	dust.local_coords=false
	dust.fixed_fps=45
	dust.cast_shadow=0
	var m=ParticleProcessMaterial.new()
	m.direction=Vector3(0,1.17,1.21)
	m.spread=46.
	m.initial_velocity_min=1.84
	m.initial_velocity_max=4.57
	m.gravity=Vector3(0,-8.41,0)
	m.scale_min=.27
	m.scale_max=1.61
	m.angular_velocity_min=-67.
	m.angular_velocity_max=102.
	var ramp=Gradient.new()
	ramp.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,.86),Color(1,1,1,.37),Color(1,1,1,0)])
	ramp.offsets=PackedFloat32Array([0.,.083,.53,1.])
	m.color_ramp=GradientTexture1D.new()
	m.color_ramp.gradient=ramp
	dust.process_material=m
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1.
	mat.albedo_texture=GradientTexture2D.new()
	mat.albedo_texture.width=48
	mat.albedo_texture.height=48
	mat.albedo_texture.fill=GradientTexture2D.FILL_RADIAL
	mat.albedo_texture.fill_from=Vector2(.5,.5)
	mat.albedo_texture.fill_to=Vector2(1.,.5)
	mat.albedo_texture.gradient=Gradient.new()
	mat.albedo_texture.gradient.colors=PackedColorArray([Color(1,1,1,.95),Color(1,1,1,0)])
	var sprite=QuadMesh.new()
	sprite.material=mat
	sprite.size=Vector2(.149,.125)
	dust.draw_pass_1=sprite
	w.root.add_child(dust)

func break_line():
	cursor=Vector3.INF
	if dust:dust.emitting=false

func tick(dt):
	if cooldown>0.:
		time+=dt
		cooldown-=dt
		ink.set_shader_parameter("now",time)
		if cooldown<=0.:
			head=0
			marks.multimesh.visible_instance_count=0

func trail(p,yaw,speed,terrain,braking):
	if absf(speed)<.71 or terrain in [3,4,5]:
		break_line()
		return
	var q=p+Vector3.BACK.rotated(Vector3.UP,yaw)*.76
	var floor_y=w.height(q.x,q.z)
	if terrain!=2:
		if absf(q.y-floor_y)>1.21:
			break_line()
			return
		q.y=floor_y+.041
	if dust:
		dust.position=q+Vector3.UP*.145
		dust.rotation.y=yaw if speed>0. else yaw+PI
		dust.amount_ratio=clampf(absf(speed)*.033+(.53 if braking else .0),.02,1.)
		if terrain!=kind:
			var mat=dust.process_material
			mat.color=[Color(.58,.46,.31,.39),Color(.83,.92,1.,.74),Color(.61,.82,.89,.87)][terrain]
			mat.scale_max=[1.86,1.31,.78][terrain]
			mat.initial_velocity_max=6.24 if terrain==2 else 4.07
			kind=terrain
		dust.emitting=absf(speed)>2.7
	if terrain==2:
		cursor=Vector3.INF
		return
	if not cursor.is_finite() or cursor.distance_squared_to(q)>13.:
		cursor=q
		return
	var delta=q-cursor
	if delta.length_squared()<.235*.235:return
	var mid=(q+cursor)*.5
	var normal=w.land.slope(mid.x,mid.z)
	var wide=normal.cross(delta).normalized()
	if wide.length_squared()<.9:return
	var basis=Basis(wide*(.246 if braking else .171),delta*1.036,normal)
	var stream=marks.multimesh
	stream.set_instance_transform(head,Transform3D(basis,mid))
	var soil=Vector3(.112,.165,.224) if terrain==1 else Vector3(.035,.019,.008)
	stream.set_instance_custom_data(head,Color(time,soil.x,soil.y,soil.z))
	head=(head+1)%SIZE
	if stream.visible_instance_count<SIZE:stream.visible_instance_count+=1
	cursor=q
	cooldown=20.2
