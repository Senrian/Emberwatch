extends RefCounted

# Ephemeral coastal phenomena. The slot follows game time, so resting or
# reloading advances to the same sky without saving particle or camera state.
const UP=Vector3.UP
const HOUR_SECONDS=62.
const METEOR_PERIOD=24.87
var w
var g
var root:Node3D
var sky:ShaderMaterial
var mist:ShaderMaterial
var rng=RandomNumberGenerator.new()
var meteor_index=-1
var meteor_start=Vector3.ZERO
var meteor_forward=Vector3.ZERO
var meteor_span=.0
var meteor_offset=.0
var meteor_length=.0
var meteor_color=.0
var meteor_energy=.0
var meteor_active=false
var bow=.0
var last=Vector3.INF
var recent=-100.
var storm
var last_wet=-1.
var old_bow=-1.
var veils=.0

func _init(world,parent,material,haze):
	w=world
	g=w.g
	root=parent
	sky=material
	mist=haze
	storm=preload("res://scripts/atmosphere_storm.gd").new(world,parent,material)

func stop():
	if meteor_active:sky.set_shader_parameter("meteor_energy",Vector4.ZERO)
	meteor_active=false
	meteor_index=-1
	bow=.0
	storm.stop()
	last=Vector3.INF
	recent=-100.
	last_wet=-1.
	old_bow=-1.
	veils=.0
	mist.set_shader_parameter("precipitation",Vector4.ZERO)
	mist.set_shader_parameter("antisolar",Vector4.ZERO)

func _meteor_setup(index):
	meteor_index=index
	rng.seed=3817+index*29063
	meteor_offset=rng.randf_range(1.311,METEOR_PERIOD-2.014)
	meteor_length=rng.randf_range(.632,1.178)
	meteor_span=rng.randf_range(.193,.499)
	meteor_color=rng.randf_range(.064,.916)
	meteor_energy=rng.randf_range(.577,1.224)
	var angle=rng.randf_range(-PI,PI)
	var rise=rng.randf_range(.492,1.226)
	var horizontal=Vector3(sin(angle),.0,cos(angle))
	meteor_start=horizontal*cos(rise)+UP*sin(rise)
	var axis=UP.cross(meteor_start).normalized()
	var direction=axis*(1. if rng.randf()>.5 else -1.)*rng.randf_range(.272,.947)
	direction-=UP*rng.randf_range(.563,1.316)
	meteor_forward=(direction-meteor_start*direction.dot(meteor_start)).normalized()

func _meteor_light(age,glow):
	var u=age/meteor_length
	if u<.0 or u>=1. or glow<=.001:
		if meteor_active:sky.set_shader_parameter("meteor_energy",Vector4.ZERO)
		meteor_active=false
		return
	meteor_active=true
	# The train sheds brightness after the head leaves luminous flight.
	var t=clampf(u*1.283,.0,1.)
	var front=(t*(1.134-.134*t))*meteor_span
	var trail=minf(.196,meteor_span*.517)*smoothstep(.0,.407,u)
	var brightness=smoothstep(.0,.164,u)*(1.-smoothstep(.611,1.,u))
	brightness*=meteor_energy*glow*(.82+.37*exp(-pow((u-.53)*9.,2.)))
	var start=meteor_start
	var forward=meteor_forward
	sky.set_shader_parameter("meteor_origin",Vector4(start.x,start.y,start.z,front))
	sky.set_shader_parameter("meteor_vector",Vector4(forward.x,forward.y,forward.z,maxf(.001,trail)))
	sky.set_shader_parameter("meteor_energy",Vector4(brightness,meteor_color,0.,0.))

func _meteors(clock,phase,rain):
	var glow=(1.-smoothstep(-.384,-.094,phase))*(1.-smoothstep(.16,.821,rain))
	if w.bastion.active:glow=.0
	var index=floori(clock/METEOR_PERIOD)
	if meteor_index!=index:_meteor_setup(index)
	_meteor_light(clock-index*METEOR_PERIOD-meteor_offset,glow)

func step(dt,at,phase,sun_ray,clearance,airborne):
	var clock=(float(w.night_count-1)*24.+w.hour)*HOUR_SECONDS
	if absf(clock-recent)>3.68 or at.distance_squared_to(last)>260.*260.:
		stop()
	last=at
	recent=clock
	var weather=w.weather
	_meteors(clock,phase,weather.level)
	var frost=weather.frost
	var damp=weather.wet
	if airborne>.0:
		# Above a warm valley the cockpit can be in freezing air while rain
		# still falls below. Recover the recent passage of the same weather
		# front, without changing the player's wetness or stored water.
		var foot=Vector3(at.x,maxf(-8.,w.height(at.x,at.z)),at.z)
		frost=lerpf(frost,weather.snow(foot),airborne)
		if frost<.79 and weather.level<.68:
			var hour=weather.now()
			var recent_rain=weather.front(foot,hour-.39)
			recent_rain=maxf(recent_rain,weather.front(foot,hour-.68)*.478)
			damp=maxf(damp,recent_rain*airborne*.827)
	_showers(dt,sun_ray,clearance,airborne,frost,damp)
	storm.step(dt,clock,at,smoothstep(-.196,.368,phase),weather.level*(1.-frost))

func _showers(dt,sun_ray,clearance,airborne,frost,damp):
	var rain=w.weather.level
	var warm=1.-smoothstep(.024,.792,frost)
	# A shower must be receding. Its suspended droplets disappear more quickly
	# than puddles, and the arc is only visible opposite a low, unobscured sun.
	var breaking=smoothstep(.076,.593,damp-rain*.977)
	var altitude=smoothstep(.017,.116,sun_ray.y)*(1.-smoothstep(.539,.661+.076*airborne,sun_ray.y))
	var chosen=breaking*warm*altitude*(1.-smoothstep(.213,.734,rain))*clearance
	if w.bastion.active:chosen=.0
	if old_bow<.0:bow=chosen
	else:bow=lerpf(bow,chosen,1.-exp(-dt*1.827))
	if bow<.004:bow=.0
	if old_bow!=bow or bow>.0:
		mist.set_shader_parameter("antisolar",Vector4(-sun_ray.x,-sun_ray.y,-sun_ray.z,bow))
		old_bow=bow
	veils=smoothstep(.158,.828,rain)*warm
	if g.fast or w.bastion.active:veils=.0
	if veils>.0 or last_wet!=veils:
		var daylight=smoothstep(-.124,.191,sun_ray.y)
		var c=Color("41597a").lerp(Color("9baebf"),daylight).srgb_to_linear()
		var energy=.37+.426*daylight
		mist.set_shader_parameter("precipitation",Vector4(c.r*energy,c.g*energy,c.b*energy,veils))
		last_wet=veils
