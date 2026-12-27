extends RefCounted
# 4 m survey grid. Collision, map, flight clearance and the terrain materials share the survey.
const DIR="res://assets/north/"
const ORIGINAL=1537
const SIDE=2049
const GRID_CENTER=SIDE >> 1
const EDGE=4096.
const Isles=preload("res://scripts/light_isles.gd")
const WATER=-8.
const SITES=[Vector2(0,0),Vector2(330,108),Vector2(660,-470),Vector2(1230,-835),Vector2(1280,135),Vector2(1580,920),Vector2(190,855),Vector2(-540,1170),Vector2(-1150,625),Vector2(-1350,0),Vector2(-840,-620),Vector2(-300,-895),Vector2(0,-1312),Vector2(-1280,-1630),Vector2(0,-1805),Vector2(1700,-1460),Vector2(1380,1690),Vector2(1120,544),Vector2(-1120,1740),Vector2(648,-1560),Vector2(1296,-1832),Vector2(1024,-1192),Vector2(-680,-1740),Vector2(-1236,378),Vector2(-1368,104),Vector2(-536,2304),Vector2(136,2544),Vector2(748,2348),Vector2(-2456,252),Vector2(-2692,-760),Vector2(-2500,1020),Vector2(-1112,2504),Vector2(-2312,-1368),Vector2(-792,-1080),Vector2(1824,212),
	Vector2(-1856,-2544),Vector2(-548,-2328),Vector2(632,-2620),Vector2(1800,-2416),
	Vector2(2496,-1644),Vector2(2496,-796),Vector2(2496,636),Vector2(2596,1856),
	Vector2(-3540,-708),Vector2(-3620,1056),Vector2(-2328,-3576),Vector2(1144,-3516),
	Vector2(3504,-848),Vector2(3656,876),Vector2(-1480,3548),Vector2(1608,3616)]
const RADII=[235,74,44,42,46,34,55,48,45,46,50,43,51,46,40,40,47,21,27,64,34,34,34,17,28,70,59,61,78,52,61,57,57,57,57,57,54,56,60,52,65,70,51,70,75,61,62,68,70,60,65]
var world
var g
var root
var data:PackedFloat32Array
var survey:PackedFloat32Array
var watershed:PackedFloat32Array
var sector=Rect2()
var cells=Vector2i.ZERO
var basin_tex:ImageTexture
var hollow_surface:PackedFloat32Array
var detail:PackedFloat32Array
var roads:PackedByteArray
var historic:PackedByteArray
var ht_tex:ImageTexture
var road_tex:ImageTexture
var ground:ShaderMaterial
var ocean:ShaderMaterial
var noise=FastNoiseLite.new()
var rng=RandomNumberGenerator.new()
var geo:StaticBody3D
var grid_tiles={}
var tile_meshes=[]
var last_refined=Vector2(1.e9,1.e9)
var hot_tiles={}
var east
var marches
var sun
var ibera
var viaduct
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
	for site in range(19,23):
		var center=Vector2i(SITES[site]/4.)+Vector2i(768,768)
		var y=data[center.x+center.y*ORIGINAL]
		var inside=13 if site==19 else 7
		var radius=inside+17
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var i=(center.y+z)*ORIGINAL+center.x+x
				data[i]=lerpf(y,data[i],smoothstep(inside,radius,Vector2(x,z).length()))
	survey=data.duplicate()
	historic=FileAccess.get_file_as_bytes(DIR+"coast.trail")
	# The combined DEM is baked once after west, south, the airfields and
	# the two alpine strips. Retain the old grid only for historical RNG.
	var survey_file=FileAccess.open("res://assets/highroad/cordillera.land",FileAccess.READ)
	assert(survey_file.get_length()==5*SIDE*SIDE)
	data=survey_file.get_buffer(4*SIDE*SIDE).to_float32_array()
	roads=survey_file.get_buffer(SIDE*SIDE)
	survey_file.close()
	east=preload("res://scripts/east29_survey.gd").new(self)
	marches=preload("res://scripts/east30_marches.gd").new(self)
	viaduct=preload("res://scripts/east30_viaduct.gd").new(self)
	ibera=preload("res://scripts/east30_ibera.gd").new(self)
	sun=preload("res://scripts/sun_tiles.gd").new()
	east.ibera=ibera
	east.marches=marches
	east.viaduct=viaduct
	Isles.raise_isles(data,roads,SIDE)
	open_watershed()
	raw=data.to_byte_array()
	ht_tex=ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,raw))
	road_tex=ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_R8,roads))
	terrain()
	east.build(self)
	marches.build(self)
	ibera.build(self)
	viaduct.build(self)
	sun.build(self)
	sky()
	
func apron(x,z):
	if z< -1180. and preload("res://scripts/ridgewall.gd").zone(x,z,4.):return true
	return preload("res://scripts/airways.gd").reserved_area(x,z)
func survey_trail(x:float,z:float)->float:
	return historic[clampi(roundi(z*.25)+768,0,1536)*ORIGINAL+clampi(roundi(x*.25)+768,0,1536)]*.25

func open_watershed():
	var raw=FileAccess.get_file_as_bytes("res://assets/canyon/whitehart.land")
	var h=raw.slice(0,16).to_int32_array()
	cells=Vector2i(h[2],h[3])
	sector=Rect2(Vector2(h[0],h[1]),Vector2(cells-Vector2i.ONE))
	var floats=raw.slice(16)
	watershed=floats.to_float32_array()
	# Keep the uncut survey for the forest, fauna and flight paths. Only the
	# rendered ground and height-map body dip underneath the solid cave.
	var info=FileAccess.open("res://assets/canyon/hollow.land",FileAccess.READ)
	var header=info.get_buffer(24).to_int32_array()
	var lowered=info.get_buffer(header[2]*header[3]*4).to_float32_array()
	info.close()
	var cut=watershed.duplicate()
	for row in header[3]:
		var j=header[0]-h[0]+(row+header[1]-h[1])*cells.x
		for col in header[2]:cut[(j+col)*4]=lowered[row*header[2]+col]
	var map=Image.create_from_data(cells.x,cells.y,false,Image.FORMAT_RGBAF,cut.to_byte_array())
	basin_tex=ImageTexture.create_from_image(map)
	map.convert(Image.FORMAT_RF)
	hollow_surface=map.get_data().to_float32_array()
	map=Image.create_from_data(cells.x,cells.y,false,Image.FORMAT_RGBAF,floats)
	map.convert(Image.FORMAT_RF)
	detail=map.get_data().to_float32_array()
	var begin=GRID_CENTER+int(h[0]*.25)+(GRID_CENTER+int(h[1]*.25))*SIDE
	for j in range(0,cells.y,4):
		var row=begin+int(j*.25)*SIDE
		for i in range(0,cells.x,4):
			data[row+int(i*.25)]=detail[j*cells.x+i]

# Use the undisturbed survey to preserve the previous seed sequence for trees.
func survey_height(x:float,z:float)->float:
	return altitude(survey,x,z,ORIGINAL)

func height(x:float,z:float)->float:
	if x>=14336.:return sun.height(x,z)
	if x<0. and z>4096.:return ibera.height(x,z)
	if x>4096. and z< -1024.:return marches.height(x,z)
	if x>4096. or z>4096. and x>=0.:return east.height(x,z)
	if not sector.has_point(Vector2(x,z)):return altitude(data,x,z)
	var u=x-sector.position.x
	var v=z-sector.position.y
	var i=int(v)*cells.x+int(u)
	var a=u-floorf(u)
	var b=v-floorf(v)
	return lerpf(lerpf(detail[i],detail[i+1],a),lerpf(detail[i+cells.x],detail[i+cells.x+1],a),b)

func altitude(samples:PackedFloat32Array,x:float,z:float,stride:int=SIDE)->float:
	var ux=clampf(x*.25+(stride >> 1),0,stride-1.001)
	var uz=clampf(z*.25+(stride >> 1),0,stride-1.001)
	var i=int(uz)*stride+int(ux)
	var a=ux-floorf(ux)
	var b=uz-floorf(uz)
	return lerpf(lerpf(samples[i],samples[i+1],a),lerpf(samples[i+stride],samples[i+stride+1],a),b)

# x = bank distance, y = water surface, z = distance to the footpath.
func stream_sample(x:float,z:float)->Vector3:
	var uv=Vector2(x,z)
	if not sector.has_point(uv):return Vector3(128.,WATER,128.)
	uv-=sector.position
	var ix=mini(int(uv.x),cells.x-2)
	var iz=mini(int(uv.y),cells.y-2)
	var a=uv.x-ix
	var b=uv.y-iz
	var first=(iz*cells.x+ix)*4+1
	var last=first+cells.x*4
	var f=Vector3.ZERO
	for k in 3:
		var i=first+k
		var j=last+k
		f[k]=lerpf(lerpf(watershed[i],watershed[i+4],a),lerpf(watershed[j],watershed[j+4],a),b)
	return f

func stream_at(x:float,z:float)->bool:
	if not sector.has_point(Vector2(x,z)):return false
	var info=stream_sample(x,z)
	return info.x<4. or info.z<2.35

func trail(x:float,z:float)->float:
	if x>=14336.:return sun.trail(x,z)
	var span=INF
	if z< -229. and ((x>3250. and x<4220.) or (x>11570. and x<11985.)):
		span=viaduct.trail(x,z)
	if x<0. and z>4096.:return ibera.trail(x,z)
	if x>4096. and z< -1024.:return minf(span,marches.trail(x,z))
	if x>4096. or z>4096. and x>=0.:return minf(span,east.trail(x,z))
	return minf(span,roads[clampi(roundi(z*.25)+GRID_CENTER,0,SIDE-1)*SIDE+clampi(roundi(x*.25)+GRID_CENTER,0,SIDE-1)]*.25)

func slope(x:float,z:float):
	return Vector3(height(x-2,z)-height(x+2,z),4,height(x,z-2)-height(x,z+2)).normalized()

func collision(samples:PackedFloat32Array,size:Vector2i,origin:Vector2,meters:float):
	var shape=HeightMapShape3D.new()
	shape.map_width=size.x
	shape.map_depth=size.y
	shape.map_data=samples
	var body=CollisionShape3D.new()
	body.shape=shape
	body.scale=Vector3.ONE*meters
	var mid=origin+Vector2(size-Vector2i.ONE)*meters*.5
	body.position=Vector3(mid.x,0.,mid.y)
	geo.add_child(body)
	return body

func terrain():
	geo=StaticBody3D.new()
	root.add_child(geo)
	var normalized=data.duplicate()
	for idx in data.size():normalized[idx]*=.25
	var coarse=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,normalized.to_byte_array())
	var start=Vector2i(sector.position*.25)+Vector2i(GRID_CENTER,GRID_CENTER)
	var end=start+Vector2i(sector.size*.25)
	# Use four contiguous fields around the detailed centre. Shared edge
	# heights avoid stacked collision floors and tunnelling at the boundary.
	for bounds in [Rect2i(0,0,SIDE,start.y+1),Rect2i(0,end.y,SIDE,SIDE-end.y),Rect2i(0,start.y,start.x+1,end.y-start.y+1),Rect2i(end.x,start.y,SIDE-end.x,end.y-start.y+1)]:
		var slab=coarse.get_region(bounds)
		collision(slab.get_data().to_float32_array(),bounds.size,Vector2(bounds.position)*4.-Vector2(EDGE,EDGE),4.)
	collision(hollow_surface,cells,sector.position,1.)
	hollow_surface.clear()
	ground=ShaderMaterial.new()
	ground.shader=load("res://scripts/ground.gdshader")
	ground.set_shader_parameter("elevation",ht_tex)
	ground.set_shader_parameter("track",road_tex)
	var wheel=FileAccess.get_file_as_bytes("res://assets/highroad/signed.land")
	assert(wheel.size()==SIDE*SIDE)
	var axis=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_R8,wheel)
	ground.set_shader_parameter("directional_road",ImageTexture.create_from_image(axis))
	var shade=FileAccess.get_file_as_bytes("res://assets/highroad/exposure.land")
	var openness=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGB8,shade)
	openness.generate_mipmaps()
	ground.set_shader_parameter("geology",ImageTexture.create_from_image(openness))
	var banks=PackedVector3Array()
	for i in Isles.CENTRES.size():
		var c=Isles.CENTRES[i]
		banks.append(Vector3(c.x,c.y,Isles.RADII[i]))
	ground.set_shader_parameter("islands",banks)
	ground.set_shader_parameter("basin",basin_tex)
	ground.set_shader_parameter("grid",Vector4(sector.position.x,sector.position.y,cells.x,cells.y))
	var channels={"stone":"rock_face_03","crags":"aerial_rocks_02","grass":"grass_ground","moss":"aerial_grass_rock","sand":"coast_sand_02","snow":"snow_02","drifts":"snow_field_aerial","dirt":"rocky_trail_02","normals_lawn":"grass_ground","normals_cliff":"rock_face_03","normals_snow":"snow_02"}
	for id in channels:
		var ext="_nor_gl.jpg" if id.begins_with("normals") else "_Diffuse.jpg"
		ground.set_shader_parameter(id,load(DIR+channels[id]+ext))
	for channel in ["Diffuse","nor_gl","Rough"]:
		ground.set_shader_parameter("shore_"+channel,load("res://assets/shoreline/low_tide_rocks_"+channel+".jpg"))
	var patch=PlaneMesh.new()
	patch.size=Vector2(256,256)
	patch.subdivide_width=63
	patch.subdivide_depth=63
	patch.material=ground
	var refined=patch.duplicate()
	refined.subdivide_width=255
	refined.subdivide_depth=255
	var middle=patch.duplicate()
	middle.subdivide_width=127
	middle.subdivide_depth=127
	tile_meshes=[patch,middle,refined]
	for i in range(-16,16):
		for j in range(-16,16):
			var tile=MeshInstance3D.new()
			var close=sector.has_point(Vector2(i*256+128,j*256+128))
			tile.mesh=refined if close else patch
			if not close:grid_tiles[Vector2i(i,j)]=tile
			tile.position=Vector3(i*256+128,0,j*256+128)
			# Bound each height-displaced patch with its measured extrema.
			var bottom=INF
			var top=-INF
			for row in 65:
				var segment=((j+16)*64+row)*SIDE+(i+16)*64
				var strip=data.slice(segment,segment+65)
				for h in strip:
					bottom=minf(bottom,h)
					top=maxf(top,h)
			var extra=12. if close else 2.
			tile.custom_aabb=AABB(Vector3(-129,bottom-extra,-129),Vector3(258,top-bottom+extra*2,258))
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
	# Vertices are projected around the camera in the water shader. A
	# mesh-space bound at the origin culled the sea when looking east.
	sea.custom_aabb=AABB(Vector3(-8100.,-4.,-8100.),Vector3(34000.,8.,19500.))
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

# Always keep the 1 m river mesh. Other tiles use the same three immutable
# meshes and shared height field. Switch only an outer ring every 28 m,
# outside the radius of displaced detail, to avoid allocations while riding.
func refine_nearby(p):
	if last_refined.distance_squared_to(p)<784.0:return
	last_refined=p
	var center=Vector2i((p/256.).floor())
	var keep={}
	for i in range(center.x-3,center.x+4):
		for j in range(center.y-3,center.y+4):
			var key=Vector2i(i,j)
			var tile=grid_tiles.get(key)
			if tile==null:continue
			var delta=((p-Vector2(tile.position.x,tile.position.z)).abs()-Vector2(128,128)).max(Vector2.ZERO)
			var distance=delta.length_squared()
			var band=2 if distance<196.*196. else (1 if distance<485.*485. else 0)
			if band>0:
				keep[key]=band
				if hot_tiles.get(key)!=band:tile.mesh=tile_meshes[band]
	for key in hot_tiles:
		if not keep.has(key):grid_tiles[key].mesh=tile_meshes[0]
	hot_tiles=keep

func light(t,px,pz,y,storm=false):
	refine_nearby(Vector2(px,pz))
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
		cloud.set_shader_parameter("boreal",night_part*cold)
		cloud.set_shader_parameter("season_time",g.clock_s)
		cloud.set_shader_parameter("solar",Vector3(cos(t*PI/12),max(.05,phase*.82),-.37).normalized())
	s.light_angular_distance=1.13
	s.rotation_degrees=Vector3(-12.-noon*34.,-76+(t-7)*7.25,0)
	s.light_energy=(.16+1.31*noon+.66*daylight)*(.38 if storm else 1.0)
	ground.set_shader_parameter("sunward",s.global_basis.z)
	east.ground.set_shader_parameter("sunward",s.global_basis.z)
	s.light_color=Color("adccff").lerp(Color("ffc188").lerp(Color("fff3ce"),noon),daylight)
	s.directional_shadow_max_distance=g.display.shadow_m if g.fast else (454 if world.flight and world.flight.active else 223)
	env.ambient_light_color=Color("7195db").lerp(Color("becfe6"),daylight)
	env.ambient_light_energy=.46+daylight*.286+.086*dusk
	env.background_energy_multiplier=(.22+.33*daylight+.14*dusk)*(.53 if storm else 1.0)
	env.fog_light_color=Color("2a4965").lerp(Color("87acc3").lerp(Color("ffa46e"),dusk*.62),daylight)
	env.fog_light_energy=.37+.26*daylight
	env.fog_density=(.00044+.00013*cold+.00034*dark)/(1.+clampf(y/340.,0.,.51))
	if storm:env.fog_density=.0042
	env.fog_sky_affect=.075 if not storm else .54
	env.fog_sun_scatter=.29
	env.adjustment_contrast=1.036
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
