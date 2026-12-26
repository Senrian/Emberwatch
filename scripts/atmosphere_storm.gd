extends RefCounted

# Only distant channels below a warm rain front. No hit test, damage or
# changes to the input, save or difficulty systems.
const MATERIAL=preload("res://scripts/atmosphere_discharge.gdshader")
const UP=Vector3.UP
const AIR=343.
const COUNT=545
var w
var g
var root
var sky
var surface:ShaderMaterial
var body:MultiMeshInstance3D
var channels:MultiMesh
var bulb:OmniLight3D
var voices=[]
var _rng=RandomNumberGenerator.new()
var count=0
var base=Vector3.ZERO
var ground_sample:Callable
var source=Vector3.ZERO
var _ground=.0
var _current=.0
var _age=0.
var _in_view=false
var _waiting=false
var _timer=.0
var _schedule=-1
var _due=.0
var _voice_index=0
var _gain=1.
var _old_glow=.0
var _base_light=Vector2.ZERO
var _pulse_light=Vector2.INF
var _live=false
var thunder_count=0
var stroke_count=0

func _init(world,parent,material):
	w=world
	g=w.g
	root=parent
	sky=material
	_make_channel()
	_make_audio()

func _make_channel():
	var tube=CylinderMesh.new()
	tube.radial_segments=12
	tube.rings=0
	tube.cap_bottom=false
	tube.cap_top=false
	tube.top_radius=.5
	tube.bottom_radius=.5
	tube.height=1.
	surface=ShaderMaterial.new()
	surface.shader=MATERIAL
	surface.render_priority=-117
	tube.material=surface
	channels=MultiMesh.new()
	channels.transform_format=MultiMesh.TRANSFORM_3D
	channels.use_custom_data=true
	channels.mesh=tube
	channels.instance_count=COUNT
	channels.visible_instance_count=0
	channels.custom_aabb=AABB(Vector3(-1390.,-242.,-1390.),Vector3(2780.,2512.,2780.))
	body=MultiMeshInstance3D.new()
	body.name="DistantChannel"
	body.multimesh=channels
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	body.visible=false
	root.add_child(body)
	bulb=OmniLight3D.new()
	bulb.name="CloudGlow"
	bulb.omni_range=1294.
	bulb.omni_attenuation=.43
	bulb.light_color=Color("b3c7f9")
	bulb.light_specular=.173
	bulb.light_energy=0.
	bulb.shadow_enabled=false
	bulb.visible=false
	root.add_child(bulb)

func _make_audio():
	for name in ["cloudroll","valleyroll"]:
		var wave=AudioStreamPlayer3D.new()
		var path="res://assets/atmosphere/"+name+".wav"
		if ResourceLoader.exists(path):wave.stream=load(path)
		wave.name=name
		wave.max_distance=4937.
		wave.unit_size=1271.
		wave.attenuation_filter_cutoff_hz=1381.
		wave.attenuation_filter_db=-7.7
		wave.max_db=-9.19
		root.add_child(wave)
		voices.append(wave)

func _piece(p,q,r,energy,main):
	if count>=COUNT:return
	var d=q-p
	var length=d.length()
	if length<.01:return
	var y=d/length
	var u=Vector3.RIGHT if absf(y.x)<.9 else Vector3.BACK
	var x=y.cross(u).normalized()
	var z=x.cross(y)
	var basis=Basis(x*r*2.,y*(length+r*.742),z*r*2.)
	channels.set_instance_transform(count,Transform3D(basis,(p+q)*.5))
	var a=clampf(1.-q.y/_ground,.0,1.)
	var b=clampf(1.-p.y/_ground,.0,1.)
	channels.set_instance_custom_data(count,Color(a,b,energy,1. if main else .273))
	count+=1

func _split(p,q,rounds,rough):
	var list=PackedVector3Array([p,q])
	for _j in rounds:
		var chain=PackedVector3Array([p])
		for i in list.size()-1:
			var delta=list[i+1]-list[i]
			var side=Vector3(_rng.randf_range(-1.,1.),_rng.randf_range(-.57,.52),_rng.randf_range(-1.,1.))
			var offset=delta.length()*rough
			chain.append(list[i].lerp(list[i+1],_rng.randf_range(.414,.589))+side*offset)
			chain.append(list[i+1])
		list=chain
	return list

func _fork(branch,k,scale,depth,energy):
	var start=branch[k]
	var theta=_rng.randf_range(-PI,PI)
	var turn=Vector3(cos(theta),_rng.randf_range(-1.416,.229),sin(theta)).normalized()
	var local_length=_rng.randf_range(.131,.419)*scale
	var end=start+turn*local_length
	end.y=maxf(66.,end.y)
	var size=(3.676 if depth>1 else 2.524)*_current
	var chain=_split(start,end,4 if depth>1 else 3,.267)
	for i in range(chain.size()-1):
		var f=i/float(chain.size())
		_piece(chain[i],chain[i+1],size*(1.-f*.471),energy*(1.-f*.787),false)
	if depth<=1:return
	for j in _rng.randi_range(1,3):
		_fork(chain,_rng.randi_range(3,12),local_length*.936,depth-1,energy*.586)

func strike(at,code):
	_rng.seed=code*19793+40361
	var theta=_rng.randf_range(-PI,PI)
	var range_m=_rng.randf_range(952.,2118.)
	var axis=Vector3(sin(theta),.0,cos(theta))
	base=at+axis*range_m
	var y=ground_sample.call(Vector2(base.x,base.z)) if ground_sample.is_valid() else w.height(base.x,base.z)
	base.y=maxf(-8.,y)-3.
	var summit=maxf(at.y+288.,_rng.randf_range(649.,989.))
	_ground=clampf(summit-base.y,314.,1193.)
	var drift=Vector3(_rng.randf_range(-.226,.174),1.,_rng.randf_range(-.187,.217))
	var top=drift*_ground
	source=base+top*.742
	_gain=_rng.randf_range(.716,1.)
	_current=clampf(range_m*.000683,.72,1.43)
	count=0
	var stalk=_split(top,Vector3.ZERO,6,.174)
	for i in range(stalk.size()-1):
		var width=5.287*_current*_rng.randf_range(.822,1.101)
		_piece(stalk[i],stalk[i+1],width,_rng.randf_range(.872,1.),true)
	var arms=_rng.randi_range(5,9)
	for j in arms:_fork(stalk,_rng.randi_range(6,51),_ground,2,_rng.randf_range(.537,.759))
	channels.visible_instance_count=count
	body.position=base
	body.visible=count>0
	bulb.position=source
	_voice_index=1 if range_m>1471. else 0
	var sound=voices[_voice_index]
	sound.pitch_scale=_rng.randf_range(.833,1.027)
	sound.position=base+top*.276
	_age=.0
	_in_view=true
	_live=true
	_waiting=true
	stroke_count+=1

func _release_light():
	# land.light() normally refreshes both values first. Only undo our own
	# contribution if a transfer or an interrupted pulse happens between ticks.
	if _pulse_light==Vector2.INF:return
	var env=g.city.env
	if is_equal_approx(env.ambient_light_energy,_pulse_light.x):env.ambient_light_energy=_base_light.x
	if is_equal_approx(env.fog_light_energy,_pulse_light.y):env.fog_light_energy=_base_light.y
	_pulse_light=Vector2.INF

func _fade():
	_release_light()
	body.visible=false
	bulb.visible=false
	bulb.light_energy=.0
	if _old_glow>.0:sky.set_shader_parameter("storm_light",Vector4.ZERO)
	_old_glow=.0
	_in_view=false

func stop():
	_fade()
	for voice in voices:voice.stop()
	_waiting=false
	_timer=.0
	_schedule=-1
	_age=.0
	_live=false

func _sheet(at,daylight):
	# One smooth build and decay. A slower, localized glow remains in the
	# cloud after the bright channel has gone. No full-screen flash.
	if _age>.816:
		_fade()
		return
	var leader=smoothstep(.0,.077,_age)
	var surge=leader*exp(-maxf(.0,_age-.104)*11.386)
	var after=leader*exp(-maxf(.0,_age-.084)*5.763)
	var energy=surge*_gain
	surface.set_shader_parameter("flash",energy)
	surface.set_shader_parameter("seconds",_age)
	surface.set_shader_parameter("noon",daylight)
	body.visible=energy>.011
	var glow=after*_gain
	var dir=(source-at).normalized()
	sky.set_shader_parameter("storm_light",Vector4(dir.x,dir.y,dir.z,glow))
	_old_glow=glow
	# The unshadowed outdoor light must not leak through a cabin roof.
	# Check the ceiling as a flash starts, even between rain-cover samples.
	# Aircraft suppress local rain streaks without blocking distant light.
	_release_light()
	var outside=1.
	if not w.flight.active:
		outside=1.-w.weather.shield
		if outside>.001 and not g.ray(at,UP,13.).is_empty():outside=.0
	var ambient=glow*outside
	bulb.visible=not g.fast and ambient>.024
	bulb.light_energy=ambient*(.72+daylight*1.4)
	if ambient<=.001:return
	var env=g.city.env
	_base_light=Vector2(env.ambient_light_energy,env.fog_light_energy)
	env.ambient_light_energy+=ambient*(.109+.058*daylight)
	env.fog_light_energy+=ambient*.052
	_pulse_light=Vector2(env.ambient_light_energy,env.fog_light_energy)

func _thunder(at):
	var voice=voices[_voice_index]
	var distance=voice.position.distance_to(at)
	if _age*AIR<distance:return
	_waiting=false
	thunder_count+=1
	if not voice.stream or g.testing:return
	voice.volume_db=-9.725-w.weather.shield*5.14+linear_to_db(_gain)
	voice.play()

func step(dt,clock,at,daylight,weather):
	if w.bastion.active:
		if _live:stop()
		return
	if weather>.683:
		if _schedule<0:
			_schedule=floori(clock/31.43)
			_rng.seed=_schedule*73817+7881
			_due=_rng.randf_range(5.638,10.526)
			_timer=.0
			_live=true
		_timer+=dt
		if _timer>_due:
			strike(at,_schedule)
			_schedule+=1
			_timer=.0
			_due=_rng.randf_range(23.44,47.927)
	else:_schedule=-1
	if not _in_view and not _waiting:return
	_age+=dt
	if _in_view:_sheet(at,daylight)
	if _waiting:_thunder(at)
