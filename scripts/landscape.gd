extends RefCounted
# 4 m survey grid. Collision, map, flight clearance and the terrain materials share the survey.
const DIR="res://assets/north/"
const SIDE=1537
const WATER=-8.
const SITES=[Vector2(0,0),Vector2(330,108),Vector2(660,-470),Vector2(1230,-835),Vector2(1280,135),Vector2(1580,920),Vector2(190,855),Vector2(-540,1170),Vector2(-1150,625),Vector2(-1350,0),Vector2(-840,-620),Vector2(-300,-895),Vector2(0,-1312),Vector2(-1280,-1630),Vector2(0,-1805),Vector2(1700,-1460),Vector2(1380,1690),Vector2(1120,544),Vector2(-1120,1740),Vector2(648,-1560),Vector2(1296,-1832),Vector2(1024,-1192),Vector2(-680,-1740)]
const RADII=[235,74,44,42,46,34,55,48,45,46,50,43,51,46,40,40,47,21,27,64,34,34,34]
var world
var g
var root
var data:PackedFloat32Array
var roads:PackedByteArray
var ht_tex:ImageTexture
var road_tex:ImageTexture
var ground:ShaderMaterial
var ocean:ShaderMaterial
var noise=FastNoiseLite.new()
var rng=RandomNumberGenerator.new()
var geo:StaticBody3D
var flora
var sky_id=-1
var normal_sky
var frost=0.0
var cloud
var night=0.
var old_sun
var dome

func _init(w):
	world=w
	g=w.g
	root=w.root
	noise.seed=7134
	noise.frequency=.0035
	rng.seed=1123
	var raw=FileAccess.get_file_as_bytes(DIR+"coast.land")
	data=raw.to_float32_array()
	# Blend the four new sites into the survey before building the collision
	# grid, displacement texture, tree positions or aircraft clearance map.
	for site in range(19,SITES.size()):
		var center=Vector2i(SITES[site]/4.)+Vector2i(768,768)
		var y=data[center.x+center.y*SIDE]
		var inside=13 if site==19 else 7
		var radius=inside+17
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var i=(center.y+z)*SIDE+center.x+x
				data[i]=lerpf(y,data[i],smoothstep(inside,radius,Vector2(x,z).length()))
	raw=data.to_byte_array()
	roads=FileAccess.get_file_as_bytes(DIR+"coast.trail")
	ht_tex=ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,raw))
	road_tex=ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_R8,roads))
	terrain()
	sky()
	
func height(x:float,z:float)->float:
	var ux=clampf(x*.25+768.,0,1535.999)
	var uz=clampf(z*.25+768.,0,1535.999)
	var i=int(uz)*SIDE+int(ux)
	var a=ux-floorf(ux)
	var b=uz-floorf(uz)
	return lerpf(lerpf(data[i],data[i+1],a),lerpf(data[i+SIDE],data[i+SIDE+1],a),b)

func trail(x:float,z:float)->float:
	return roads[clampi(roundi(z*.25)+768,0,1536)*SIDE+clampi(roundi(x*.25)+768,0,1536)]*.25

func slope(x:float,z:float):
	return Vector3(height(x-2,z)-height(x+2,z),4,height(x,z-2)-height(x,z+2)).normalized()

func terrain():
	geo=StaticBody3D.new()
	root.add_child(geo)
	var shape=HeightMapShape3D.new()
	shape.map_width=SIDE
	shape.map_depth=SIDE
	var normalized=data.duplicate()
	for idx in data.size():normalized[idx]*=.25
	shape.map_data=normalized
	var body=CollisionShape3D.new()
	body.shape=shape
	body.scale=Vector3.ONE*4
	geo.add_child(body)
	ground=ShaderMaterial.new()
	ground.shader=load("res://scripts/ground.gdshader")
	ground.set_shader_parameter("elevation",ht_tex)
	ground.set_shader_parameter("track",road_tex)
	var channels={"stone":"rock_face_03","crags":"aerial_rocks_02","grass":"grass_ground","moss":"aerial_grass_rock","sand":"coast_sand_02","snow":"snow_02","drifts":"snow_field_aerial","dirt":"rocky_trail_02","normals_lawn":"grass_ground","normals_cliff":"rock_face_03","normals_snow":"snow_02"}
	for id in channels:
		var ext="_nor_gl.jpg" if id.begins_with("normals") else "_Diffuse.jpg"
		ground.set_shader_parameter(id,load(DIR+channels[id]+ext))
	var patch=PlaneMesh.new()
	patch.size=Vector2(256,256)
	patch.subdivide_width=63
	patch.subdivide_depth=63
	patch.material=ground
	for i in range(-12,12):
		for j in range(-12,12):
			var tile=MeshInstance3D.new()
			tile.mesh=patch
			tile.position=Vector3(i*256+128,0,j*256+128)
			# Bound each height-displaced patch with its measured extrema.
			var bottom=INF
			var top=-INF
			for row in 65:
				var start=((j+12)*64+row)*SIDE+(i+12)*64
				var strip=data.slice(start,start+65)
				for h in strip:
					bottom=minf(bottom,h)
					top=maxf(top,h)
			tile.custom_aabb=AABB(Vector3(-129,bottom-2,-129),Vector3(258,top-bottom+4,258))
			tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(tile)
	ocean=ShaderMaterial.new()
	ocean.shader=load("res://scripts/water.gdshader")
	ocean.set_shader_parameter("elevation",ht_tex)
	ocean.set_shader_parameter("ripple",load(DIR+"snow_02_nor_gl.jpg"))
	ocean.set_shader_parameter("froth",load(DIR+"snow_02_Diffuse.jpg"))
	var ocean_mesh=PlaneMesh.new()
	ocean_mesh.size=Vector2(7800,7800)
	ocean_mesh.subdivide_width=424
	ocean_mesh.subdivide_depth=424
	ocean_mesh.material=ocean
	var sea=MeshInstance3D.new()
	sea.mesh=ocean_mesh
	sea.position.y=WATER
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sea)

func sky():
	normal_sky=g.city.env.sky
	old_sun=g.city.sun.light_angular_distance
	dome=Sky.new()
	dome.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	dome.radiance_size=Sky.RADIANCE_SIZE_128
	cloud=ShaderMaterial.new()
	cloud.shader=load("res://scripts/polar_sky.gdshader")
	var map_files=["kloofendal_48d_partly_cloudy_puresky","qwantani_dusk_2_puresky","qwantani_moon_noon_puresky"]
	for i in 3:cloud.set_shader_parameter(["noon","dusk","stars"][i],load(DIR+map_files[i]+".hdr"))
	dome.sky_material=cloud

func light(t,px,pz,y,storm=false):
	var env=g.city.env
	var s=g.city.sun
	var noon=clampf(sin((t-6)*PI/12),0,1)
	var dusk=clampf(1.-absf(noon-.09)*4.,0,1)
	var daylight=smoothstep(-.18,.23,sin((t-6)*PI/12))
	var dark=1.-daylight
	night=dark
	var cold=smoothstep(850,1500,-pz)
	if storm:cold=1.0
	if env.sky!=dome:env.sky=dome
	var phase=sin((t-6)*PI/12)
	var day_part=smoothstep(.015,.35,phase)
	var night_part=1.-smoothstep(-.23,-.045,phase)
	var sunset=1.-night_part-day_part
	var phase_id=int(g.clock_s*6.)
	if sky_id!=phase_id or g.testing:
		sky_id=phase_id
		cloud.set_shader_parameter("blend",Vector3(day_part,sunset,night_part))
		cloud.set_shader_parameter("boreal",night_part*(.09+cold*.91))
		cloud.set_shader_parameter("season_time",g.clock_s)
		cloud.set_shader_parameter("solar",Vector3(cos(t*PI/12),max(.05,phase*.82),-.37).normalized())
	s.light_angular_distance=1.13
	s.rotation_degrees=Vector3(-12.-noon*34.,-76+(t-7)*7.25,0)
	s.light_energy=(.16+1.31*noon+.66*daylight)*(.38 if storm else 1.0)
	s.light_color=Color("adccff").lerp(Color("ffc188").lerp(Color("fff3ce"),noon),daylight)
	s.directional_shadow_max_distance=178 if g.fast else (454 if world.flight and world.flight.active else 223)
	env.ambient_light_color=Color("7195db").lerp(Color("becfe6"),daylight)
	env.ambient_light_energy=.41+daylight*.15
	env.background_energy_multiplier=(.22+.33*daylight+.14*dusk)*(.53 if storm else 1.0)
	env.fog_light_color=Color("2a4965").lerp(Color("87acc3").lerp(Color("ffa46e"),dusk*.62),daylight)
	env.fog_light_energy=.37+.26*daylight
	env.fog_density=(.00044+.00013*cold+.00034*dark)/(1.+clampf(y/340.,0.,.51))
	if storm:env.fog_density=.0042
	env.fog_sky_affect=.075 if not storm else .54
	env.fog_sun_scatter=.29
	env.adjustment_contrast=1.07
	env.adjustment_saturation=.946
	env.glow_bloom=.045
	env.tonemap_exposure=.93
	g.cam.far=3540
	g.cam.near=.068 if world.flight and world.flight.active else .023
	for l in g.city.lamps:l.light_energy=2.3+dark*4.5

func city_lighting():
	var env=g.city.env
	env.sky=normal_sky
	sky_id=-1
	env.fog_density=.006
	env.fog_sky_affect=.32
	env.fog_sun_scatter=.055
	env.adjustment_contrast=1.11
	env.adjustment_saturation=.81
	env.glow_bloom=.06
	env.tonemap_exposure=.99
	g.city.sun.light_angular_distance=old_sun
	g.city.sun.directional_shadow_max_distance=73 if g.fast else 151
	g.cam.far=410
	g.cam.near=.023
	var want=g.city.day
	g.city.day=-1.
	g.city.set_time(want)
