extends RefCounted
const PLUME=preload("res://scripts/hearth_plume.gdshader")
const COUNT=7
const RINGS=29
var w
var fires=[]
var chimneys=[]
var smoke=ShaderMaterial.new()
var timer=0.
var last=Vector3.INF
var lights=[]
var street

func _init(art):
	w=art.w
	street=art.lanes
	for house in art.houses.homes+art.lodges.homes:
		if house.smoke.is_finite():chimneys.append(house.smoke)
	smoke.shader=PLUME
	var texture=NoiseTexture2D.new()
	var perlin=FastNoiseLite.new()
	perlin.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	perlin.frequency=.072
	perlin.seed=301
	perlin.fractal_octaves=5
	texture.noise=perlin
	texture.seamless=true
	texture.width=256
	texture.height=256
	smoke.set_shader_parameter("curls",texture)
	var plane=QuadMesh.new()
	plane.size=Vector2.ONE
	plane.material=smoke
	var pack=MultiMesh.new()
	pack.transform_format=MultiMesh.TRANSFORM_3D
	pack.use_custom_data=true
	pack.mesh=plane
	pack.instance_count=RINGS
	var rng=RandomNumberGenerator.new()
	rng.seed=702
	for j in RINGS:
		pack.set_instance_transform(j,Transform3D.IDENTITY)
		pack.set_instance_custom_data(j,Color(float(j)/RINGS,rng.randf(),rng.randf(),rng.randf()))
	for id in COUNT:
		var batch=MultiMeshInstance3D.new()
		batch.multimesh=pack
		batch.visible=false
		batch.custom_aabb=AABB(Vector3(-14.,-.69,-14.),Vector3(28.,16.,28.))
		batch.visibility_range_end=227.
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		w.root.add_child(batch)
		fires.append(batch)
	for j in 2:
		var lamp=OmniLight3D.new()
		lamp.visible=false
		lamp.omni_range=6.32
		lamp.light_color=Color("ffb368")
		lamp.omni_attenuation=1.44
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=21.
		lamp.distance_fade_length=12.
		w.root.add_child(lamp)
		lights.append(lamp)

func stop():
	last=Vector3.INF
	for flame in fires:flame.visible=false
	for lamp in lights:lamp.visible=false

func step(dt):
	var t=w.g.clock_s
	var p=w.g.player.position
	timer-=dt
	smoke.set_shader_parameter("clock_time",t)
	if timer>0. and p.distance_squared_to(last)<49.:return
	timer=.237
	last=p
	var rain=w.weather.wet
	var dark=w.land.night
	var light=1.-dark
	var meal=smoothstep(.0,.32,maxf(1.-absf(w.hour-7.)/2.,1.-absf(w.hour-17.)/2.7))
	var frost=smoothstep(95.,246.,p.y)
	var color=Color("748399").lerp(Color("b0b7ba"),light).srgb_to_linear()
	var level=(.064+.15*frost+.095*meal+.076*rain)*(1.-.29*dark)
	smoke.set_shader_parameter("density",level)
	smoke.set_shader_parameter("wind",(1.+rain*1.45)*Vector2(.615+.124*sin(t*.13),-.162-.131*cos(t*.027)))
	smoke.set_shader_parameter("sky_tint",Vector3(color.r,color.g,color.b))
	var list=[]
	var lamps=[]
	for i in chimneys.size():
		var pt=chimneys[i]
		var dist=p.distance_squared_to(pt)
		if dist>220.*220.:continue
		if pt.y<138. and meal<.5 and i%3!=0:continue
		if i%3==1 and meal<.22:continue
		list.append([dist,pt])
	if dark>.06 or rain>.27:
		for pt in street.lanterns:
			var dist=p.distance_squared_to(pt)
			if dist<38.*38.:lamps.append([dist,pt])
	list.sort_custom(func(a,b):return a[0]<b[0])
	lamps.sort_custom(func(a,b):return a[0]<b[0])
	for i in fires.size():
		fires[i].visible=i<list.size()
		if i<list.size():fires[i].position=list[i][1]
	for i in lights.size():
		lights[i].visible=i<lamps.size()
		if i<lamps.size():
			lights[i].position=lamps[i][1]
			lights[i].light_energy=(1.1+2.*dark+.73*rain)*(.932+.068*sin(t*5.117+i))
