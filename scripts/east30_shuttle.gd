extends RefCounted
# Visual and acoustic presentation only. The route owns speed, heading,
# boarding, the camera and all persistence. Authored in metres with -Z ahead.
const ASSET="res://assets/east30_shuttle/launch.res"
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GATE=Vector3(3.032,1.18,4.616)
const DECK=1.18
const PROMENADE=3.76
const EYES=[Vector3(.0,2.79,-7.12),Vector3(-.269,2.61,-2.6),Vector3(.0,5.37,-1.18)]
const SOUND=[
	["touring/idle.ogg",Vector3(.0,.784,6.443),10.],
	["touring/rev.ogg",Vector3(.0,.437,8.352),10.],
	["aviation/waves.wav",Vector3(.0,.378,-5.541),12.]]
var w
var node=Node3D.new()
var seats=EYES.duplicate()
var clock=.0
var meters=.0
var route="潮汐 07"
var labels=[]
var lights=[]
var voices=[]
var resume_at=[]
var loaded=false
var paused=false
var active=false
var sun=-1.
var rain=-1.
var last_aboard=-1
var former=Vector3.INF
var yaw=.0
var bank=.0
var churn=.0
var bend=.0
var radar
var spray
var foam
var finish
var glazing
var jet
var after

func _init(world):
	w=world
	node.name="沿岸通勤客船"
	node.visible=false
	w.root.add_child(node)

func paint_name(name0:String):
	route=name0.strip_edges().left(12)
	if route.is_empty():route="潮汐 07"
	for tag in labels:tag.text=route

func _piece(asset,key,material,cutoff,p=Vector3.ZERO,casts=true):
	var body=MeshInstance3D.new()
	body.name=key
	body.mesh=asset.get_meta(key)
	body.position=p
	body.material_override=material
	body.visibility_range_end=cutoff
	body.visibility_range_end_margin=minf(36.,cutoff*.076)
	if not casts:body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(body)
	return body

func _label(txt,at,size0,angle,color,limit):
	var l=Label3D.new()
	l.font=w.places.k.font
	l.text=txt
	l.font_size=74
	l.pixel_size=size0/74.
	l.outline_size=0
	l.modulate=Color(color)
	l.shaded=false
	l.double_sided=false
	l.position=at
	l.rotation.y=angle
	l.visibility_range_end=limit
	l.visibility_range_end_margin=limit*.178
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(l)
	return l

func _light(at,color,r):
	var lamp=OmniLight3D.new()
	lamp.light_color=Color(color)
	lamp.position=at
	lamp.omni_range=r
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=43.
	lamp.distance_fade_length=24.
	lamp.visible=false
	node.add_child(lamp)
	lights.append(lamp)

func _build():
	loaded=true
	var pack=load(ASSET)
	finish=ShaderMaterial.new()
	finish.shader=preload("res://scripts/east30_shuttle.gdshader")
	finish.set_shader_parameter("oxide",load("res://assets/rusty_metal_02_Diffuse.jpg"))
	finish.set_shader_parameter("timber",load("res://assets/wood_table_001_Diffuse.jpg"))
	glazing=ShaderMaterial.new()
	glazing.shader=preload("res://scripts/east30_shuttle_glass.gdshader")
	_piece(pack,"hull",finish,1204.)
	_piece(pack,"windows",glazing,534.,Vector3.ZERO,false)
	_piece(pack,"gear",finish,216.)
	_piece(pack,"saloon",finish,102.,Vector3.ZERO,false)
	radar=_piece(pack,"radar",finish,317.,Vector3(.0,7.334,3.053))
	for s in [-1.,1.]:
		labels.append(_label(route,Vector3(2.249*s,1.496,-1.615),.232,PI*.5*s,"fff2d6",58.))
		_label("沿 岸 客 运",Vector3(2.251*s,1.497,.813),.144,PI*.5*s,"e0e9dd",39.)
	labels.append(_label(route,Vector3(.0,1.906,9.388),.207,.0,"ffedca",52.))
	labels.append(_label(route,Vector3(.0,1.574,-5.451),.242,PI,"f6e8ca",74.))
	_label("请扶稳栏杆    ·    当心台阶",Vector3(.0,3.445,3.586),.109,.0,"e6e1c7",19.)
	for z in [-2.71,1.274]:_light(Vector3(.0,3.041,z),"ffdfaf",3.92)
	_light(Vector3(.0,5.967,2.531),"ffe4b8",4.28)
	_wash()

func _wash():
	after=ShaderMaterial.new()
	after.shader=preload("res://scripts/east30_shuttle_wake.gdshader")
	after.set_shader_parameter("foam",load("res://assets/north/snow_02_Diffuse.jpg"))
	foam=MeshInstance3D.new()
	foam.name="双体兴波与螺旋桨尾流"
	var sheet=PlaneMesh.new()
	sheet.size=Vector2(36.,78.)
	sheet.subdivide_width=12
	sheet.subdivide_depth=54
	foam.mesh=sheet
	foam.material_override=after
	foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.custom_aabb=AABB(Vector3(-33.,-.716,-11.),Vector3(66.,1.49,80.))
	foam.visibility_range_end=459.
	foam.visibility_range_end_margin=38.
	node.add_child(foam)
	var points=PackedVector3Array()
	var ids=PackedInt32Array()
	var uv=PackedVector2Array()
	for s in [-1.,1.]:
		for drop in 319:
			var first=points.size()
			for j in 4:
				points.append(Vector3(s,float(drop),float(j)))
				uv.append(Vector2(1. if j==1 or j==2 else .0,1. if j>1 else .0))
			for i in [0,1,2,0,2,3]:ids.append(first+i)
	var surfaces=[]
	surfaces.resize(Mesh.ARRAY_MAX)
	surfaces[Mesh.ARRAY_VERTEX]=points
	surfaces[Mesh.ARRAY_TEX_UV]=uv
	surfaces[Mesh.ARRAY_INDEX]=ids
	var dots=ArrayMesh.new()
	dots.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surfaces)
	jet=ShaderMaterial.new()
	jet.shader=preload("res://scripts/east30_shuttle_spray.gdshader")
	spray=MeshInstance3D.new()
	spray.name="船艏碎浪"
	spray.mesh=dots
	spray.material_override=jet
	spray.custom_aabb=AABB(Vector3(-6.25,-.381,-10.),Vector3(12.5,2.741,27.56))
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.visibility_range_end=136.
	spray.visibility_range_end_margin=16.
	node.add_child(spray)

func _audio():
	if w.g.testing:return
	for row in SOUND:
		var sound=AudioStreamPlayer3D.new()
		sound.stream=load("res://assets/"+row[0]).duplicate()
		if sound.stream is AudioStreamWAV:
			sound.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			sound.stream.loop_end=roundi(sound.stream.get_length()*sound.stream.mix_rate)
		else:sound.stream.loop=true
		sound.position=row[1]
		sound.unit_size=row[2]
		sound.volume_db=-59.
		sound.max_distance=129.
		node.add_child(sound)
		voices.append(sound)
		resume_at.append(-1.)

func _mix(aboard,rpm,dist,dt):
	if w.g.testing or paused:return
	if not aboard and dist>128.*128.:
		for emitter in voices:
			if emitter.playing:emitter.stop()
		return
	if voices.is_empty():_audio()
	var decibels=.0 if aboard else -3.
	for j in voices.size():
		var sound=voices[j]
		if not sound.playing and not paused:
			sound.volume_db=-51.
			var cursor=resume_at[j] if resume_at[j]>=.0 else clock
			sound.play(fposmod(cursor,maxf(.12,sound.stream.get_length())))
			resume_at[j]=-1.
		var pitch=.742
		var level=-22.
		match j:
			0:
				pitch=.641+rpm*.195
				level=-22.-rpm*7.2
			1:
				pitch=.567+rpm*.296
				level=-43.+rpm*23.
			2:
				pitch=.779+rpm*.443
				level=-33.+rpm*12.
		var t=1.-exp(-dt*4.79)
		sound.pitch_scale=lerpf(sound.pitch_scale,pitch,t)
		sound.volume_db=lerpf(sound.volume_db,level+decibels,t)

func set_paused(value):
	if paused==value:return
	paused=value
	if not value:return
	# Stop even requests queued before the first physics tick. The next
	# pose resumes from their cursors only if this vessel remains nearby.
	for j in voices.size():
		var sound=voices[j]
		resume_at[j]=sound.get_playback_position()
		sound.stop()

func hide():
	node.visible=false
	active=false
	for sound in voices:sound.stop()
	resume_at.fill(-1.)

func dispose():
	if is_instance_valid(node):
		hide()
		node.queue_free()

func pose(p:Vector3,heading:float,speed_mps:float,aboard:bool,dt:float):
	if not loaded:_build()
	var step=.0 if paused else clampf(dt,.0,.243)
	var speed=absf(speed_mps)
	var rate=smoothstep(.0,13.9,speed)
	var thrust=smoothstep(.0,11.4,speed)
	var jump=not active or p.distance_squared_to(former)>47.*47.
	var yaw_rate=.0 if jump or step<.001 else clampf(angle_difference(yaw,heading)/step,-.56,.56)
	var turn=clampf(yaw_rate/maxf(speed,2.7),-.0074,.0074)
	var sway=clampf(-yaw_rate*speed*.0095,-.034,.034)
	if jump:
		bend=.0
		bank=.0
		churn=thrust
		meters=.0
	bank=lerpf(bank,sway,1.-exp(-step*4.))
	bend=lerpf(bend,turn,1.-exp(-step*.744))
	churn=lerpf(churn,thrust,1.-exp(-step*(2.8 if thrust>churn else .74)))
	clock+=step
	if not jump:meters=fposmod(meters+step*speed,4096.)
	var night=clampf(w.land.night,.0,1.)
	var wet=clampf(w.weather.wet,.0,1.)
	var chop=.72+wet*.45+.092*rate
	var surge=.043*sin(clock*1.375)+.017*cos(clock*2.142+1.58)
	var trim=.0064*sin(clock*1.279+.78)+.0031*sin(clock*2.117)
	var roll=.0094*cos(clock*.877+.415)+.0032*sin(clock*1.726)
	var keel=Basis(UP,heading)
	var tilt=Basis.from_euler(Vector3(chop*trim+rate*.015,.0,roll*chop+bank))
	node.transform=Transform3D(keel*tilt,p+UP*(surge*chop+rate*.031))
	node.visible=true
	active=true
	former=p
	yaw=heading
	radar.rotation.y=fposmod(clock*1.973,TAU)
	if absf(night-sun)>.022:
		sun=night
		finish.set_shader_parameter("night",night)
		glazing.set_shader_parameter("night",night)
		after.set_shader_parameter("night",night)
		for lamp in lights:
			lamp.visible=night>.13
			lamp.light_energy=2.176*night
	if absf(wet-rain)>.04:
		rain=wet
		finish.set_shader_parameter("damp",wet)
		glazing.set_shader_parameter("damp",wet)
	if last_aboard!=int(aboard):
		last_aboard=int(aboard)
		glazing.set_shader_parameter("aboard",float(last_aboard))
	var dist=p.distance_squared_to(w.g.player.position)
	_mix(aboard,sqrt(thrust),dist,step)
	# Counter pitch and roll so the wake stays on the sea surface.
	var water=Transform3D(tilt.transposed(),tilt.transposed()*(UP*(.092+p.y-node.position.y)))
	foam.transform=water
	spray.transform=water
	spray.visible=rate>.043 and (aboard or dist<138.*138.)
	if spray.visible:
		jet.set_shader_parameter("age",clock)
		jet.set_shader_parameter("rate",rate)
	if aboard or dist<503.*503.:
		after.set_shader_parameter("flow",meters)
		after.set_shader_parameter("age",clock)
		after.set_shader_parameter("rate",rate)
		after.set_shader_parameter("churn",churn)
		after.set_shader_parameter("arc",bend)
