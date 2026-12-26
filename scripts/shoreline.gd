extends RefCounted

# The survey still governs sailing, swimming and fishing. Only the projecting
# rock at the lighthouse has its own collision shell.
const WATER=-8.
const EDDIES=preload("res://assets/shoreline/eddies.res")
var banks
var w
var g
var land
var ocean:ShaderMaterial
var clock=0.
var trails=PackedVector4Array()
var marker=Vector3.ZERO
var moving=false
var cadence=0.
var lure=Vector4.ZERO
var refresh=0.
var economy=false
var pier=Vector4.ZERO

func _init(world):
	w=world
	g=w.g
	land=w.land
	ocean=land.ocean
	ocean.render_priority=-102
	ocean.set_shader_parameter("ripple",EDDIES)
	for sky in ["noon","dusk","stars"]:
		ocean.set_shader_parameter(sky,land.cloud.get_shader_parameter(sky))
	trails.resize(4)
	for i in 4:trails[i]=Vector4.ZERO
	for child in w.root.get_children():
		if child is MeshInstance3D and child.mesh is PlaneMesh and child.mesh.material==ocean:
			child.extra_cull_margin=1.
			child.ignore_occlusion_culling=true
			break
	stop()
	banks=preload("res://scripts/shoreline_banks.gd").new(land)

func stop():
	trails.fill(Vector4.ZERO)
	moving=false
	cadence=0.
	lure=Vector4.ZERO
	refresh=0.
	ocean.set_shader_parameter("trail",trails)
	ocean.set_shader_parameter("lure",lure)

func step(dt):
	clock=w.boat._clock
	ocean.set_shader_parameter("wave_clock",clock)
	refresh-=dt
	if refresh<=0. or economy!=g.fast or g.testing:
		refresh=.117
		economy=g.fast
		_lighting()
	_wash(dt)
	banks.step(clock,w.weather.wet,w.weather.level,g.fast)

func _lighting():
	# The water shader only needs the nearest row of piles.
	var here=g.player.position
	var current=Vector4.ZERO
	var approach=w.isles.cfg.approach_m
	for quay in w.places.quay_posts:
		if absf(here.x-quay.x)<approach and absf(here.z-quay.z)<approach:
			current=quay
			break
	if current!=pier:
		pier=current
		ocean.set_shader_parameter("quay",pier)
	var env=g.city.env
	var blend=land.cloud.get_shader_parameter("blend")
	if blend==null:blend=Vector3(1,0,0)
	var color=Vector3(.85,.975,1.)*blend.x+Vector3(.62,.427,.363)*blend.y+Vector3(.097,.141,.22)*blend.z
	var gray=Vector3(.62,.722,.795)*(1.-blend.z*.74)
	var overcast=w.weather.level
	var fog=env.fog_light_color.srgb_to_linear()*env.fog_light_energy
	ocean.set_shader_parameter("sky_tint",color.lerp(gray,overcast*.84))
	ocean.set_shader_parameter("mist",Vector3(fog.r,fog.g,fog.b))
	ocean.set_shader_parameter("mist_density",env.fog_density)
	ocean.set_shader_parameter("cloud",overcast)
	ocean.set_shader_parameter("economy",economy)
	ocean.set_shader_parameter("phases",blend)
	ocean.set_shader_parameter("solar",land.cloud.get_shader_parameter("solar"))
	ocean.set_shader_parameter("sky_power",env.background_energy_multiplier)

func _wash(dt):
	var p=g.player.position
	var dirty=false
	for i in 4:
		var v=trails[i]
		if v.w==0.:continue
		v.z+=dt
		v.w=maxf(0.,v.w-.089*dt)
		trails[i]=v
		dirty=true
	cadence=maxf(.0,cadence-dt)
	var wet=p.y<WATER+.018 and not w.boat.active and not w.flight.active and not w.fish.active
	if wet and (not moving or (cadence<=0. and p.distance_squared_to(marker)>.092)):
		trails[3]=trails[2]
		trails[2]=trails[1]
		trails[1]=trails[0]
		trails[0]=Vector4(p.x,p.z,0.,.117 if moving else .157)
		marker=p
		cadence=.198
		dirty=true
	moving=wet
	if dirty:ocean.set_shader_parameter("trail",trails)
	if w.fish.active or lure.w>0.:
		var cork=w.fish.cork.position
		var touch=w.fish.active and absf(cork.y-WATER)<.38
		lure=Vector4(cork.x,cork.z,0.,(.17 if w.fish.stage>=3 else .087) if touch else 0.)
		ocean.set_shader_parameter("lure",lure)
