extends RefCounted
# Local coordinates are metres. Steering, wheels, rider and headlight share
# the same sprung frame, both in the world and in the driver's view.
const SOURCE=preload("res://assets/touring/rainbird.glb")
var body=Node3D.new()
var stem=Node3D.new()
var hands=Node3D.new()
var front=Node3D.new()
var rear=Node3D.new()
var beam=SpotLight3D.new()
var screen=Label3D.new()
var floats=Node3D.new()
var steer=0.
var lean=0.
var roll=0.
var compression=0.
var angle=0.
var bump=0.
var braking=false
var tail
var stop_level=0.
var bulb

func _init(root):
	var src=SOURCE.instantiate()
	body.name="Rainbird"
	root.add_child(body)
	body.add_child(stem)
	body.add_child(rear)
	stem.add_child(front)
	stem.add_child(hands)
	stem.add_child(beam)
	stem.add_child(screen)
	stem.position=Vector3(0,.965,-.513)
	front.position=Vector3(0,.36,-.797)-stem.position
	rear.position=Vector3(0,.352,.751)
	var parts={"bars":stem,"hands":hands,"fore":front,"aft":rear,"frame":body}
	for m in src.get_children():
		var dest=parts.get(str(m.name).get_slice("_",0),body)
		m.owner=null
		src.remove_child(m)
		dest.add_child(m)
		if m is MeshInstance3D:
			m.visibility_range_end=165.
			var finish=str(m.name).get_slice("_",1)
			var mat=m.get_active_material(0).duplicate()
			# The procedural mesh palette is authored with display RGB chips.
			mat.albedo_color=mat.albedo_color.srgb_to_linear()
			if finish in ["leather","sleeve","saddle","canvas","rubber","case"]:
				mat.uv1_triplanar=true
				mat.uv1_scale=Vector3.ONE*(4.3 if finish in ["leather","sleeve"] else 1.19)
				mat.normal_enabled=true
				mat.normal_texture=preload("res://assets/worn_asphalt_nor_gl.jpg")
				mat.normal_scale=.57 if finish in ["leather","sleeve","saddle","canvas"] else .17
				mat.albedo_texture=preload("res://assets/worn_asphalt_Diffuse.jpg")
				mat.albedo_color=mat.albedo_color.lightened(.106)
			if finish=="leather":
				mat.albedo_color=Color("da9960")
				mat.albedo_texture=null
				mat.normal_scale=.24
				mat.roughness=.66
			if finish=="sleeve":
				mat.albedo_color=Color("889077")
				mat.albedo_texture=null
				mat.roughness=.91
				mat.normal_scale=.41
			if finish=="strap":
				mat.albedo_color=Color("79513a")
			if finish=="red" and dest==body:
				tail=mat
				tail.emission_enabled=true
				tail.emission=Color("ff2f12")
			if finish=="bulb":
				bulb=mat
				mat.emission_enabled=true
				mat.emission=Color("ffe5bc")
				mat.emission_energy_multiplier=2.12
			m.material_override=mat
	src.free()
	beam.position=Vector3(0,.023,-.238)
	beam.light_color=Color("fff1c9")
	beam.spot_angle=26
	beam.spot_range=62.
	beam.spot_attenuation=1.55
	beam.light_energy=6.1
	beam.rotation.x=-.13
	beam.visible=false
	hands.visible=false
	screen.position=Vector3(0,.249,.01)
	screen.rotation.x=-.485
	screen.pixel_size=.00126
	screen.font_size=53
	screen.modulate=Color("9effef")
	screen.outline_size=3
	screen.text="000"
	body.add_child(floats)
	var rubber=StandardMaterial3D.new()
	rubber.albedo_color=Color("363c37")
	rubber.roughness=.58
	for side in [-1.,1.]:
		var tube=MeshInstance3D.new()
		tube.mesh=CapsuleMesh.new()
		tube.mesh.radius=.18
		tube.mesh.height=2.19
		tube.material_override=rubber
		tube.rotation.x=PI*.5
		tube.position=Vector3(side*.485,.19,0.)
		floats.add_child(tube)
		for z in [-.59,.59]:
			var band=MeshInstance3D.new()
			band.mesh=CylinderMesh.new()
			band.mesh.top_radius=.184
			band.mesh.bottom_radius=.184
			band.mesh.height=.081
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color("be652c")
			band.material_override=mat
			band.position=Vector3(0,z,0)
			tube.add_child(band)
	floats.visible=false
	_mirrors()

func pose(p,yaw,speed,slope,bank,turn,occupied,water,dt):
	var rate=1.-exp(-12.*dt) if dt>0 else 1.
	steer=lerpf(steer,turn*(.43-.32*smoothstep(2.,19.,absf(speed))),rate)
	lean=lerpf(lean,.36*turn*smoothstep(1.,16.,absf(speed)) if occupied else -.112,rate)
	angle=lerpf(angle,clampf(slope,-1.04,1.04),rate)
	roll=lerpf(roll,clampf(bank,-.42,.42),rate)
	compression=lerpf(compression,clampf(bump,0.,.12),rate)
	bump=move_toward(bump,0.,dt*.74)
	body.position=p+Vector3.UP*(.016-compression)
	stop_level=lerpf(stop_level,1. if occupied and braking else 0.,rate)
	if tail:tail.emission_energy_multiplier=0. if not occupied else .27+stop_level*3.84
	if bulb:bulb.emission_energy_multiplier=2.1 if beam.visible else .0
	body.rotation=Vector3(angle-.028*stop_level,yaw,roll+lean)
	stem.rotation.y=steer
	front.rotation.x=wrapf(front.rotation.x-dt*speed/.36,-PI,PI)
	rear.rotation.x=wrapf(rear.rotation.x-dt*speed/.352,-PI,PI)
	front.position.y=.36-.965+compression
	rear.position.y=.352+compression*.75
	hands.visible=occupied
	for sight in lenses:sight.visible=occupied
	refresh-=dt
	floats.visible=water
	screen.text=("%03d  %s"%[roundi(absf(speed)*3.6),"R" if speed<-.2 else ("N" if speed<.3 else str(mini(6,1+int(speed/11.))))]) if occupied else ""
	screen.visible=occupied

func eye(cam,look,pitch,speed,clock):
	var bob=sin(clock*29.)*(.0018+.0021*smoothstep(7.,26.,absf(speed)))
	cam.global_position=body.to_global(Vector3(.013*steer,1.601+bob,.236))
	cam.global_rotation=Vector3(pitch+angle*.77,body.rotation.y+look,.48*lean+roll*.38)
	cam.fov=79.+12.*smoothstep(12.,71.,absf(speed))
	mirrors_step(cam,look,pitch,speed)

# A small rear-facing camera supplies two convex lenses. Only update when the
# handlebars are in use. Mirrors cannot render themselves or the dashboard.
const MIRROR_LAYER=1<<17
var rear_view
var back_cam
var lenses=[]
var refresh=0.
var mirrors=true
var preview=false
func _mirrors():
	if DisplayServer.get_name()=="headless":return
	for side in [-1.,1.]:
		var sight=MeshInstance3D.new()
		sight.layers=MIRROR_LAYER
		sight.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sight.mesh=QuadMesh.new()
		sight.mesh.size=Vector2(.157,.097)
		sight.position=Vector3(side*.447,.426,.091)
		var lens=ShaderMaterial.new()
		lens.shader=preload("res://scripts/blindspot.gdshader")
		lens.set_shader_parameter("side",side)
		sight.material_override=lens
		stem.add_child(sight)
		lenses.append(sight)
		sight.visible=false

func _rear_feed(cam):
	if not rear_view:
		rear_view=SubViewport.new()
		rear_view.size=Vector2i(384,128)
		rear_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		rear_view.disable_3d=false
		rear_view.gui_disable_input=true
		rear_view.mesh_lod_threshold=4.5
		rear_view.positional_shadow_atlas_size=0
		rear_view.use_occlusion_culling=true
		body.add_child(rear_view)
		back_cam=Camera3D.new()
		back_cam.near=.122
		back_cam.far=202.
		back_cam.cull_mask=cam.cull_mask & ~MIRROR_LAYER
		back_cam.fov=49.
		back_cam.environment=cam.environment
		rear_view.add_child(back_cam)
		back_cam.current=true
		for sight in lenses:
			sight.material_override.set_shader_parameter("rear",rear_view.get_texture())
	back_cam.global_position=body.global_position+Vector3.UP*1.594
	back_cam.global_rotation=Vector3(-angle*.57-.054,body.global_rotation.y+PI,-lean*.19)
	rear_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func mirrors_step(cam,look,pitch,speed):
	if lenses.is_empty():return
	var enabled=mirrors and absf(look)<1.92 and pitch<.58
	if enabled!=preview:
		for sight in lenses:sight.material_override.set_shader_parameter("live",enabled)
		preview=enabled
		refresh=0.
	if enabled and refresh<=0.:
		_rear_feed(cam)
		refresh=.121 if absf(speed)<.43 else .061
