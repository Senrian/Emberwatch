extends RefCounted
# North Bank. The original city, sanctuary, mobile gates and interactions
# own all gameplay. These fitted meshes never create collision or move them.
const COAT=preload("res://scripts/city29_coat.gdshader")
const CANVAS=preload("res://scripts/city29_canvas.gdshader")
const PANE=preload("res://scripts/city29_pane.gdshader")
const LIGHT=preload("res://scripts/city29_light.gdshader")
const DISTRICT=preload("res://scripts/sanctuary.gd")
const STALLS=["dispatch","stores","clinic","repair"]
const ROOT="res://assets/city29/"
var g
var space=Node3D.new()
var meshes={}
var palette={}
var lamps=[]
var timer=0.
var previous_dark=-1.
var previous_alarm=-1.
var gate_signals=[]
var mast_signal
var sweep
var core=-1.
var gate_warnings=[-1.,-1.,-1.,-1.]
var count=0

func _init(game):
	g=game
	space.name="NorthBankCraft"
	g.add_child(space)
	_materials()
	_plaza()
	_security()
	_walls()
	_command()
	_streets()
	step(.0)

func _materials():
	# Reuse the city's resident texture set. Do not import or bake at play.
	var maps=["rust","wood","wall","stucco"]
	var types=["steel","oak","wall","fabric"]
	for i in types.size():
		var m=ShaderMaterial.new()
		m.shader=COAT
		m.set_shader_parameter("grain",g.k.mats[maps[i]].albedo_texture)
		m.set_shader_parameter("finish",i)
		palette[types[i]]=m
	var awning=ShaderMaterial.new()
	awning.shader=CANVAS
	awning.set_shader_parameter("weave",g.k.mats.stucco.albedo_texture)
	palette.cloth=awning
	var glass=StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo=true
	glass.vertex_color_is_srgb=true
	glass.albedo_color=Color(1.,1.,1.,.129)
	glass.roughness=.216
	glass.metallic=.132
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	palette.glass=glass
	var panes=ShaderMaterial.new()
	panes.shader=PANE
	panes.set_shader_parameter("patina",g.k.mats.stucco.albedo_texture)
	palette.pane=panes
	lamps.append(panes)
	var emit=["warm","room","neon","signal","vitals"]
	for i in emit.size():
		var m=ShaderMaterial.new()
		m.shader=LIGHT
		m.set_shader_parameter("layer",i)
		palette[emit[i]]=m
		lamps.append(m)

func _asset(key,tr:Transform3D,limit,near,parent,indicator=null):
	if not meshes.has(key):meshes[key]=load(ROOT+key+".res")
	var mesh=meshes[key]
	var piece=MeshInstance3D.new()
	piece.name=key
	piece.mesh=mesh
	piece.transform=tr
	for i in mesh.get_surface_count():
		var name=mesh.surface_get_name(i)
		piece.set_surface_override_material(i,indicator if indicator and name=="signal" else palette[name])
	piece.visibility_range_end=limit
	piece.visibility_range_end_margin=minf(6.,limit*.117)
	if near:
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	(parent if parent else space).add_child(piece)
	count+=1
	return piece

func _put(key,tr,limit=101.,details=35.,parent=null,indicator=null):
	var base=_asset(key,tr,limit,false,parent,indicator)
	if details>0.:_asset(key+"_near",tr,details,true,parent,indicator)
	return base

func _plaza():
	for i in 4:
		var tr=Transform3D(Basis(Vector3.UP,0. if i<2 else PI),DISTRICT.CENTER+DISTRICT.SERVICE[i])
		_put("counter_"+STALLS[i],tr,83.,31.)
	_put("canteen",Transform3D(Basis.IDENTITY,DISTRICT.CENTER+Vector3(5.2,0.,12.)),98.,36.)

func _security():
	# Keep the original leaf as parent, including its collider at index 0.
	# Repairing or raising the gate therefore moves every fitted plate too.
	for i in 4:
		var basis=Basis(Vector3.UP,-i*PI*.5)
		var lamp=palette.signal.duplicate()
		lamps.append(lamp)
		gate_signals.append(lamp)
		_put("outer_gatehouse",Transform3D(basis,g.DIR[i]*80.),144.,43.,null,lamp)
		_put("blast_gate",Transform3D.IDENTITY,122.,33.,g.gates[i],lamp)
		if i==1 or i==2:
			var anchor=DISTRICT.CENTER+g.DIR[i]*DISTRICT.WALL
			_put("inner_portal",Transform3D(basis,anchor),111.,38.)
			_put("rolling_shutter",Transform3D.IDENTITY,99.,32.,g.sanctuary.doors[i-1].node)

func _walls():
	for i in 4:
		var basis=Basis(Vector3.UP,-i*PI*.5)
		var inner=Transform3D(basis,DISTRICT.CENTER+g.DIR[i]*DISTRICT.WALL)
		_put("rampart",inner,126.,63.)
		if i==0:_put("watch",inner,108.,39.)
		var outer=Transform3D(basis,g.DIR[i]*80.)
		for x in [-66.,-42.,-18.,18.,42.,66.]:
			if i==0 and x==-42.:continue # The raiders climb this bay.
			_put("breakwater",outer.translated_local(Vector3.RIGHT*x),85.,.0)

func _command():
	mast_signal=palette.signal.duplicate()
	lamps.append(mast_signal)
	_put("command",Transform3D.IDENTITY,164.,32.,null,mast_signal)
	sweep=_put("sweep",Transform3D(Basis.IDENTITY,Vector3(1.51,15.34,-.922)),139.,.0)

func _streets():
	# city29_layout.gd samples the 8615 layout and original shutter,
	# air conditioner, pane and shop label locations offline. The same
	# index as city.block() gives one local drawing batch per parcel.
	for i in 16:
		if i in [3,5,10,12]:continue
		var center=Vector3(float(i%4)*40.-60.,0.,floorf(float(i)*.25)*40.-60.)
		var tr=Transform3D(Basis.IDENTITY,center)
		_put("block_%02d"%i,tr,172.,43.)

func step(dt):
	if g.player and g.player.position.length_squared()<20449.:
		sweep.rotate_y(-dt*.719)
	timer-=dt
	if timer>0.:return
	timer=.239
	var dark=clampf(1.-g.city.day,0.,1.)
	var alarm=1. if g.sanctuary.alert else 0.
	if absf(previous_dark-dark)>.004:
		previous_dark=dark
		for material in lamps:material.set_shader_parameter("dark",dark)
	if previous_alarm!=alarm:
		previous_alarm=alarm
		palette.signal.set_shader_parameter("alarm",alarm)
	if core!=g.core_hp:
		core=g.core_hp
		var health=clampf(core/1200.,.0,1.)
		palette.vitals.set_shader_parameter("health",health)
		mast_signal.set_shader_parameter("alarm",1.-smoothstep(.12,.65,health))
	var cap=maxf(g.maxgate(),1.)
	for i in 4:
		var hp=float(g.gate_hp[i])/cap
		var level=1. if hp<=.18 else (.54 if hp<.51 else .0)
		if gate_warnings[i]!=level:
			gate_warnings[i]=level
			gate_signals[i].set_shader_parameter("alarm",level)
