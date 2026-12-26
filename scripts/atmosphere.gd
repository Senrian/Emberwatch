extends RefCounted

# Northern air and the continuation of the survey beyond the travel boundary.
# All material resources are local to this range. Nothing is saved in the slot.
const DIR="res://assets/atmosphere/"
const HILLS=preload("res://scripts/atmosphere_hills.gdshader")
const MOTES=preload("res://scripts/atmosphere_motes.gdshader")
const VALLEYS=preload("res://scripts/atmosphere_valleys.gdshader")
const TILE=1024.
const LIMIT=3072.
const WEATHER_SIZE=512
const WIND_PERIOD=6144.
const FAR=13840.
const RESTORE=[
	"fog_aerial_perspective",
	"volumetric_fog_density",
	"volumetric_fog_albedo",
	"volumetric_fog_gi_inject",
	"volumetric_fog_ambient_inject",
	"volumetric_fog_anisotropy",
	"volumetric_fog_length",
	"volumetric_fog_detail_spread",
	"volumetric_fog_sky_affect",
	"volumetric_fog_temporal_reprojection_amount",
	"volumetric_fog_enabled",
]

var w
var g
var env:Environment
var sun:DirectionalLight3D
var root:Node3D
var hills:ShaderMaterial
var seam:ShaderMaterial
var mist:ShaderMaterial
var sky:ShaderMaterial
var blanket:MeshInstance3D
var motes:MultiMeshInstance3D
var grains:ShaderMaterial
var _trees=.0
var _trunk_density=.0
var _sample_at=Vector3(-10000.,0.,0.)
var _scan=.0
var _sky_at=Vector3.ZERO
var _sky_hour=-1.
var ridge:PlaneMesh
var jet:Image
var relief:Image
var _visibility=1.
var _sky_stamp=-1
var _started=false
var _quality=-1
var _previous={}
var _previous_beam=1.
var _previous_far=3540.

func _init(world):
	w=world
	g=w.g
	env=g.city.env
	sun=g.city.sun
	sky=w.land.cloud
	root=Node3D.new()
	root.name="CoastalAir"
	root.visible=false
	w.root.add_child(root)
	jet=_field("jetstream",512,512,Image.FORMAT_RGBA8,true)
	var basins=_field("catchments",512,512,Image.FORMAT_RG8,false)
	relief=_field("watershed",897,641,Image.FORMAT_RH,false)
	var motion=ImageTexture.create_from_image(jet)
	var hollows=ImageTexture.create_from_image(basins)
	sky.set_shader_parameter("jetstream",motion)
	_extend_ridges(relief)
	_extend_water()
	_make_mist(motion,hollows)
	_make_motes()
	for m in [w.land.ground,hills,seam]:
		m.set_shader_parameter("atmosphere_clouds",motion)

func _field(name,width,height,format,mipmaps):
	var raw=FileAccess.get_file_as_bytes(DIR+name+".land")
	var im=Image.create_from_data(width,height,false,format,raw)
	if mipmaps:im.generate_mipmaps()
	return im

func _mesh(mesh,at):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	node.position=at
	root.add_child(node)
	return node

func _extend_ridges(survey):
	# Reuse a single grid. There is no new collision or displaced terrain inside
	# the playable world. A short seam joins the 4 m survey to the 32 m skyline.
	hills=ShaderMaterial.new()
	hills.shader=HILLS
	hills.set_shader_parameter("coast",w.land.ht_tex)
	hills.set_shader_parameter("peaks",ImageTexture.create_from_image(survey))
	hills.set_shader_parameter("faces",w.land.ground.get_shader_parameter("crags"))
	hills.set_shader_parameter("powder",w.land.ground.get_shader_parameter("drifts"))
	ridge=PlaneMesh.new()
	ridge.material=hills
	ridge.size=Vector2.ONE*TILE
	for z in range(-7,3):
		for x in range(-7,7):
			if x>=-3 and x<3 and z>=-3:continue
			var patch=_mesh(ridge,Vector3((x+.5)*TILE,0,(z+.5)*TILE))
			patch.custom_aabb=AABB(Vector3(-512,-108,-512),Vector3(TILE,1776,TILE))
	seam=hills.duplicate()
	var strip=PlaneMesh.new()
	strip.size=Vector2(2.*LIMIT,1.)
	strip.subdivide_width=1535
	strip.material=seam
	for axis in [Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
		var edge=_mesh(strip,axis*LIMIT)
		if axis.x!=.0:edge.rotation.y=PI*.5
		edge.custom_aabb=AABB(Vector3(-LIMIT,-97,-.5),Vector3(LIMIT*2.,940.,1.))

func _extend_water():
	# The real wave mesh is kept intact. The same surface below its outer rim
	# continues to the horizon, including in a high westbound or seaward turn.
	var ocean=PlaneMesh.new()
	ocean.size=Vector2.ONE*65536.
	ocean.material=w.land.ocean
	_mesh(ocean,Vector3(0,-8.265,0))

func _make_mist(motion,hollows):
	mist=ShaderMaterial.new()
	mist.shader=VALLEYS
	mist.set_shader_parameter("eddies",motion)
	mist.set_shader_parameter("basins",hollows)
	mist.render_priority=-126
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE*2.
	quad.material=mist
	blanket=_mesh(quad,Vector3.ZERO)
	blanket.ignore_occlusion_culling=true
	blanket.custom_aabb=AABB(Vector3(-4096,-1024,-4096),Vector3(8192,4096,8192))

func _make_motes():
	grains=ShaderMaterial.new()
	grains.shader=MOTES
	grains.render_priority=-79
	var mesh=SphereMesh.new()
	mesh.radial_segments=5
	mesh.rings=1
	mesh.radius=1.
	mesh.height=2.
	mesh.material=grains
	var swarm=MultiMesh.new()
	swarm.transform_format=MultiMesh.TRANSFORM_3D
	swarm.use_custom_data=true
	swarm.mesh=mesh
	swarm.instance_count=795
	var rng=RandomNumberGenerator.new()
	rng.seed=10203
	for i in swarm.instance_count:
		swarm.set_instance_transform(i,Transform3D.IDENTITY)
		swarm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	swarm.custom_aabb=AABB(Vector3.ONE*-8.1,Vector3.ONE*16.2)
	motes=MultiMeshInstance3D.new()
	motes.multimesh=swarm
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	motes.visible=false
	root.add_child(motes)

func _grove(p,agl):
	if not w.trees or agl>31. or w.flight.active:return .0
	var cell=Vector2i(floori(p.x/24.),floori(p.z/24.))
	var score=.0
	for x in range(cell.x-2,cell.x+3):
		for z in range(cell.y-2,cell.y+3):
			var tile=Vector2i(x,z)
			if not w.trees.near.has(tile):continue
			for item in w.trees.near[tile]:
				if item[2]:continue
				var d2=p.distance_squared_to(item[0])
				if d2<1352.:
					var weight=1.-d2/1352.
					score+=weight*weight*clampf(item[1],.5,1.2)
	return smoothstep(.91,6.06,score)*(1.-smoothstep(11.,31.,agl))

func _canopy(dt,at,agl,phase,rain,storm):
	_scan-=dt
	var jump=_sample_at.distance_squared_to(at)>58.*58.
	if jump or _scan<=.0:
		_sample_at=at
		_trunk_density=_grove(at,agl) if not g.fast else .0
		_scan=.173
		if jump:_trees=_trunk_density
	_trees=lerpf(_trees,_trunk_density,1.-exp(-dt*3.828))
	var sunlit=smoothstep(.046,.205,phase)*(1.-smoothstep(.39,.76,phase))
	var strength=sunlit*_trees*(1.-rain)*_visibility
	motes.visible=not storm and not g.fast and strength>.021 and not w.flight.active
	if motes.visible:
		motes.global_position=at
		grains.set_shader_parameter("clock",g.clock_s)
		grains.set_shader_parameter("strength",strength*.861*smoothstep(8.,48.,g.cam.fov))
	return strength

func _begin():
	_previous.clear()
	_sample_at=Vector3(-10000.,0.,0.)
	for key in RESTORE:_previous[key]=env.get(key)
	_previous_far=g.cam.far
	_previous_beam=sun.light_volumetric_fog_energy
	root.visible=true
	_sky_stamp=-1
	_started=true

func _settings():
	_quality=int(g.fast)
	var count=16 if g.fast else 32
	ridge.subdivide_width=count-1
	ridge.subdivide_depth=count-1
	seam.set_shader_parameter("stitching",TILE/count)
	mist.set_shader_parameter("segments",5 if g.fast else 9)
	env.volumetric_fog_gi_inject=.0
	env.volumetric_fog_detail_spread=2.28
	env.volumetric_fog_temporal_reprojection_amount=.626
	env.volumetric_fog_sky_affect=.38

func stop():
	if not _started:return
	root.visible=false
	for key in RESTORE:env.set(key,_previous[key])
	sun.light_volumetric_fog_energy=_previous_beam
	if is_equal_approx(g.cam.far,FAR):g.cam.far=_previous_far
	sky.set_shader_parameter("light_period",Vector4.ZERO)
	w.land.ground.set_shader_parameter("atmosphere_light",Vector4.ZERO)
	_quality=-1
	_started=false

func _sample(im,uv,repeat):
	var p=uv*WEATHER_SIZE-Vector2.ONE*.5
	var x=floori(p.x)
	var z=floori(p.y)
	var tx=p.x-x
	var tz=p.y-z
	var r=WEATHER_SIZE-1
	var x1=(x+1)&r if repeat else clampi(x+1,0,r)
	var z1=(z+1)&r if repeat else clampi(z+1,0,r)
	x=x&r if repeat else clampi(x,0,r)
	z=z&r if repeat else clampi(z,0,r)
	var a=im.get_pixel(x,z).lerp(im.get_pixel(x1,z),tx)
	var b=im.get_pixel(x,z1).lerp(im.get_pixel(x1,z1),tx)
	return a.lerp(b,tz)

func _daylight(phase,angle):
	var s=Vector3(sin(angle),phase*.781+.029,phase*.65+.048)
	return s.normalized()

func _lunar(phase,angle):
	var moon=Vector3(-sin(angle),-phase*.862+.039,phase*.52-.145)
	return moon.normalized()

func _sun_clearance(at,direction):
	# An observer below a ridge loses direct sun before the sky turns dark.
	# Terrain shadow maps stop at 200 m, so follow the actual solar azimuth
	# through the survey and then the 16 m skyline. Keep the penumbra soft.
	if direction.y<=.0:return .0
	if direction.y>.786:return 1.
	var xz=Vector2(at.x,at.z)
	var tangent=Vector2(direction.x,direction.z)
	var rise=direction.y/tangent.length()
	tangent=tangent.normalized()
	var angle=.0
	var dist=24.
	for i in 59:
		var q=xz+tangent*dist
		var edge=maxf(absf(q.x),absf(q.y))
		if edge>7110. or q.y>=3072.:break
		var h
		if edge<LIMIT:
			h=w.height(q.x,q.y)
		else:
			var f=(q+Vector2.ONE*7168.)/16.
			var x=int(f.x)
			var z=int(f.y)
			var a=lerpf(relief.get_pixel(x,z).r,relief.get_pixel(x+1,z).r,f.x-x)
			var b=lerpf(relief.get_pixel(x,z+1).r,relief.get_pixel(x+1,z+1).r,f.x-x)
			h=lerpf(w.height(q.x,q.y),lerpf(a,b,f.y-z),smoothstep(.0,430.,edge-LIMIT))
		angle=maxf(angle,(h-at.y-3.)/dist)
		if angle>rise+.094:return .0
		dist+=minf(172.,17.+.112*dist)
	return smoothstep(-.082,.037,rise-angle)

func _cloud_shadow(position,light,rain,day,flight,storm):
	# The projection follows the normal to the sun. Winds carry the shadows
	# eastward. Sample the same texel under the camera to dim props and leaves.
	var clock=g.clock_s
	var velocity=Vector2(-4.43,1.292)*clock+Vector2(0,36.)*sin(clock*.027)
	var flow=velocity/WIND_PERIOD
	var projection=Vector2(light.x,light.z)/maxf(.461,light.y)/WIND_PERIOD
	var offset=Vector4(flow.x,flow.y,projection.x,projection.y)
	var xz=Vector2(position.x,position.z)
	var cloud=_sample(jet,xz/WIND_PERIOD+flow-projection*position.y,true).r
	var cell=_sample(jet,xz/(LIMIT*2.)+Vector2.ONE*.5,false)
	var rise=maxf(.0,light.y)/maxf(.123,Vector2(light.x,light.z).length())
	var west=smoothstep(-.061,.061,-light.x)
	var horizon=lerpf(cell.b,cell.a,west)
	var occult=smoothstep(rise-.072,rise+.102,horizon)
	var sunlit=day*(1.-.81*rain)
	if storm:sunlit*=.194
	var mask=lerpf(1.,(1.06-.419*cloud)*(1.-.419*occult),sunlit*(1.-.844*flight))
	mask*=lerpf(.723+.277*_visibility,1.,1.-day)
	var level=Vector4(sunlit,rise,west,1./lerpf(1.,mask,.478))
	for m in [w.land.ground,hills,seam]:
		m.set_shader_parameter("atmosphere_drift",offset)
		m.set_shader_parameter("atmosphere_light",level)
	sun.light_energy*=mask
	return offset

func _sky(at,sun_ray,moon,clouds,phase):
	var stamp=int(g.clock_s*8.)
	if stamp==_sky_stamp and absf(_sky_hour-w.hour)<.033 and _sky_at.distance_squared_to(at)<144.:return
	_sky_hour=w.hour
	_sky_at=at
	_sky_stamp=stamp
	var day=smoothstep(.024,.373,phase)
	var dark=1.-smoothstep(-.247,-.044,phase)
	sky.set_shader_parameter("light_period",Vector4(day,1.-day-dark,dark,1.))
	sky.set_shader_parameter("daylight_ray",sun_ray)
	sky.set_shader_parameter("moon_ray",moon)
	var jet_height=1720.
	var drift=Vector2(clouds.x,clouds.y)-Vector2(clouds.z,clouds.w)*jet_height
	drift+=Vector2(at.x,at.z)/WIND_PERIOD
	sky.set_shader_parameter("cloud_view",Vector4(drift.x,drift.y,(jet_height-at.y)/WIND_PERIOD,at.y))
	sky.set_shader_parameter("wind_phase",Vector2(.00024,.00041)*g.clock_s)
	sky.set_shader_parameter("sidereal",w.hour*TAU/24.)
	sky.set_shader_parameter("whiteout",1. if w.bastion.active else .0)
	var fog=env.fog_light_color.srgb_to_linear()
	var strength=env.fog_light_energy/maxf(.04,env.background_energy_multiplier)
	sky.set_shader_parameter("air_color",Vector3(fog.r,fog.g,fog.b)*strength)

func _near_air(on,gold,flight,rain,day,shafts):
	# Only the first few dozen metres use clustered participating media.
	# Tree shadows are sampled by the engine, never faked with additive cones.
	var show=on and not g.fast and flight<.989 and (shafts>.016 or _trees*rain>.05 or _trees*gold>.052)
	if env.volumetric_fog_enabled!=show:env.volumetric_fog_enabled=show
	if not show:return
	var intensity=(.000063+.000886*gold+.000584*rain+.000106*(1.-day)+.00188*shafts)*(1.-flight)
	env.volumetric_fog_length=82.
	env.volumetric_fog_density=intensity
	env.volumetric_fog_albedo=Color("d6dfe4").lerp(Color("eee6d3"),gold)
	env.volumetric_fog_anisotropy=.533+.109*gold+.084*shafts
	env.volumetric_fog_ambient_inject=.293+.189*rain
	sun.light_volumetric_fog_energy=(.8+1.091*gold+.872*shafts)*(.143+.857*_visibility)

func _valleys(phase,light,heading,wind,flight,rain,snow,storm):
	var morning=1.-smoothstep(.063,.52,absf(phase-.111))
	var intensity=morning*(1. if heading.x>.0 else .64)
	var dew=clampf(.056+.82*intensity+rain*.363+w.weather.wet*.207+.098*w.land.night,.0,1.)
	var low_fog=dew>(.285 if g.fast else (.23 if flight>.81 else .11))
	var high_fog=not g.fast and (dew>.239 or rain>.23)
	var active=not storm and (low_fog or high_fog)
	blanket.visible=active
	if not active:return
	var tint=env.fog_light_color.lerp(Color("dce8e8"),.236+.129*snow).srgb_to_linear()
	var illumination=env.fog_light_energy*(.628+.592*light)
	var veil=Vector3(tint.r,tint.g,tint.b)*illumination
	var accent=sun.light_color.srgb_to_linear()
	var direct=clampf((.14+intensity*1.6)*(1.-.71*rain),.0,1.)*light*(.363+.637*_visibility)
	var density=dew*(.00278-.00139*flight) if low_fog else .0
	var ice=env.fog_light_color.lerp(Color("d8e4ee"),.49).srgb_to_linear()
	var color=Vector3(ice.r,ice.g,ice.b)*(.231+.466*light)
	var high=.046*(.68*dew+.391*rain) if high_fog else .0
	mist.set_shader_parameter("alpine",Vector4(color.x,color.y,color.z,high))
	mist.set_shader_parameter("damp_air",Vector4(veil.x,veil.y,veil.z,density))
	mist.set_shader_parameter("direct_light",Vector4(heading.x,heading.y,heading.z,direct))
	mist.set_shader_parameter("sun_color",Vector3(accent.r,accent.g,accent.b)*.57)
	mist.set_shader_parameter("airborne",flight)
	mist.set_shader_parameter("drift",Vector2(wind.x,wind.y)*1.57)

func step(dt):
	if not w.enabled:return
	if not _started:_begin()
	if _quality!=int(g.fast):_settings()
	var at=g.cam.global_position
	var agl=at.y-maxf(-8.,w.height(at.x,at.z))
	var airborne=smoothstep(30.,145.,agl)
	var angle=w.hour*TAU/24.
	var phase=-cos(angle)
	var light=smoothstep(-.174,.142,phase)
	var noon=smoothstep(.073,.83,phase)
	var golden=(1.-smoothstep(.111,.49,absf(phase)))*light
	var rain=w.weather.level
	var snow=w.weather.frost
	var storm=w.bastion.active
	var ray=_daylight(phase,angle)
	var moon=_lunar(phase,angle)
	var direct=ray if phase>-.047 else moon
	_visibility=_sun_clearance(at,ray)
	var shafts=_canopy(dt,at,agl,phase,rain,storm)
	sun.global_basis=Basis.looking_at(-direct,Vector3.UP)
	sun.light_angular_distance=.916
	var warmth=Color("ffa35b").lerp(Color("fff1cf"),noon)
	sun.light_color=Color("b1d1ff").lerp(warmth,light).lerp(Color("daebfb"),rain*.43*light)
	sun.light_energy*=(.996+.24*golden)*smoothstep(.0,.086,absf(phase+.047))
	env.ambient_light_color=env.ambient_light_color.lerp(Color("9baed6"),.48*golden)
	env.ambient_light_energy*=.946+.017*rain+.264*shafts
	var wind=_cloud_shadow(at,ray,rain,light,airborne,storm)
	if not storm:
		var mist_color=Color("324f70").lerp(Color("849ebc").lerp(Color("ce9778"),golden*.862),light)
		env.fog_light_color=mist_color.lerp(Color("92a4b5"),rain*.639*light)
		env.fog_density*=.91+.121*golden+.072*rain
		env.fog_light_energy=.332+.289*light
		env.fog_sun_scatter=(.051+.039*golden)*(.251+.749*_visibility)
		env.fog_sky_affect=.072+.248*rain
		env.fog_aerial_perspective=.376-.209*rain
		env.background_energy_multiplier*=.92-.272*golden
		env.tonemap_exposure=.96
		env.adjustment_saturation=.931
	else:
		env.fog_aerial_perspective=.265
	g.cam.far=FAR
	_sky(at,ray,moon,wind,phase)
	_near_air(not storm,golden,airborne,rain,light,shafts)
	_valleys(phase,light,ray,wind,airborne,rain,snow,storm)
