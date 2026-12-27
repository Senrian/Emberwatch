extends RefCounted
const DIR="res://assets/north/"
const BARK="res://assets/models/tree_small_02_tree_small_02_branch_"
const TREE_GRID=64
const FAR_GRID=296
var env
var root
var rng=RandomNumberGenerator.new()
var batches={}
var near={}
var meshes=[]
var center=Vector2i(999,999)
var body_bin={}
var grass_bin={}
var shape_tree=CylinderShape3D.new()
var shape_stone=SphereShape3D.new()
var visited=0
var crowns=[]
var canopy=QuadMesh.new()
var shade=PlaneMesh.new()
var shade_root=Node3D.new()
var last_sun=Vector4.ZERO
var stands={}
var skyline={}
var crown_bin={}
var crown_queue=[]
var stale_grass={}
var detail_frame=-1
var grove_center=Vector2i(999,999)
var climates=[]
var last_climate=Vector3(-1,-1,-1)
var quality=false
var river=false
var detail
var pending=[]
var partial={}
var band=0
var warming=false

func _init(land,survey_only=false):
	env=land
	root=env.root
	quality=env.g.fast
	river=env.has_method("stream_at")
	if survey_only:return
	shape_tree.radius=.248
	shape_tree.height=6.
	shape_stone.radius=.55
	_make_species()
	for name in ["boulder_01","rock_moss_set_01","coast_rocks_02","flower_gazania","flower_heliophila","fern_02","sedge","dead_tree_trunk"]:
		var obj=load(DIR+name+".glb").instantiate()
		var leaf=obj.find_children("*","MeshInstance3D",true,false)[0]
		meshes.append(leaf.mesh)
		obj.free()
	make_groves()
	_make_cover()

func _make_cover():
	detail=preload("res://scripts/understory.gd").new(env,meshes)
	climates.append_array(detail.kit.wind)

func _image(tex:Texture2D)->Image:
	var pixels=tex.get_image()
	if pixels.is_compressed():pixels.decompress()
	if pixels.get_format()!=Image.FORMAT_RGBA8:pixels.convert(Image.FORMAT_RGBA8)
	if not pixels.has_mipmaps():pixels.generate_mipmaps()
	return pixels

func _wind(shader:Shader)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("tree_range",63. if quality else 93.)
	climates.append(mat)
	return mat

func _branch_lods(source:ArrayMesh)->ArrayMesh:
	# Each strip in the authored grove meshes is a pair of triangles.
	# Preserve exact trunks, dropping the sub-pixel branchlets first.
	var result=ArrayMesh.new()
	for surface in 2:
		var arrays=source.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		if indices.size()%6!=0:return source.duplicate()
		var middle=PackedInt32Array()
		var far=PackedInt32Array()
		for i in range(0,indices.size(),6):
			var width=vertices[indices[i]].distance_to(vertices[indices[i+2]])
			var keep_mid=width>.038 if surface==0 else i%30!=0
			var keep_far=width>.081 if surface==0 else i%12!=0
			if keep_mid or keep_far:
				for j in range(i,i+6):
					if keep_mid:middle.append(indices[j])
					if keep_far:far.append(indices[j])
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.031:middle,.067:far})
		result.surface_set_material(surface,source.surface_get_material(surface))
	return result

func _make_species():
	var impostors:Array[Image]=[]
	var leaves={}
	var summer=["75948d","a4b274","dac177","91a5b4"]
	var autumn=["597c84","bdac6a","ed8054","a7c0b8"]
	for i in 4:
		# Local copies leave the sentries' and cabin pines independent.
		var tree=_branch_lods(load(DIR+"grove_"+str(i)+".res"))
		var bark=_wind(preload("res://scripts/understory_bark.gdshader"))
		bark.set_shader_parameter("bark",load(BARK+"diff.jpg"))
		bark.set_shader_parameter("fissures",load(BARK+"nor_gl.jpg"))
		bark.set_shader_parameter("aspen",i==2)
		var leaf=_wind(preload("res://scripts/understory_canopy.gdshader"))
		var slot=0 if i==3 else i
		if not leaves.has(slot):
			var source=tree.surface_get_material(1).albedo_texture
			leaves[slot]=ImageTexture.create_from_image(_image(source))
		leaf.set_shader_parameter("foliage",leaves[slot])
		leaf.set_shader_parameter("base_tint",Color(summer[i]))
		leaf.set_shader_parameter("burnished",Color(autumn[i]))
		leaf.set_shader_parameter("needle",1. if slot==0 else 0.)
		tree.surface_set_material(0,bark)
		tree.surface_set_material(1,leaf)
		crowns.append(tree)
		if i==3:
			tree=tree.duplicate()
			for j in 2:
				var fixed=tree.surface_get_material(j).duplicate()
				fixed.set_shader_parameter("fixed_tree",true)
				climates.append(fixed)
				tree.surface_set_material(j,fixed)
		meshes.append(tree)
		impostors.append(_image(load(DIR+"stand_"+str(i)+".png")))
	var layers=Texture2DArray.new()
	layers.create_from_images(impostors)
	var distant=_wind(preload("res://scripts/distant.gdshader"))
	distant.set_shader_parameter("canopy",layers)
	# MultiMesh culling must also contain the camera-facing crown.
	canopy.size=Vector2(20.,20.)
	canopy.center_offset.y=9.
	canopy.material=distant
	# A shallow, terrain-sampled shadow keeps distant crowns connected to
	# the ground in the aerial view, without another shadow-map cascade.
	shade.size=Vector2(20.,30.)
	shade.subdivide_width=2
	shade.subdivide_depth=4
	var m=ShaderMaterial.new()
	m.shader=preload("res://scripts/understory_shade.gdshader")
	m.set_shader_parameter("elevation",env.ht_tex)
	if env.has_method("stream_sample"):
		m.set_shader_parameter("basin",env.basin_tex)
		m.set_shader_parameter("grid",Vector4(env.sector.position.x,env.sector.position.y,env.cells.x,env.cells.y))
	shade.material=m
	shade_root.visible=not quality
	root.add_child(shade_root)

func forbidden(x,z):
	if absf(x)<232 and absf(z)<232:return true
	if x>274 and x<421 and z> -490 and z<252:return true
	if absf(x)<585 and z< -1245 and z> -1580:return true
	return false
	
const SURVEY_PATH="res://assets/north/groves.land"
const SURVEY_VERSION=1

# The offline survey keeps all four spatial indexes together. The near
# collision grid must be available before other regions append their trees.
func signature():
	return [SURVEY_VERSION,TREE_GRID,FAR_GRID,hash(env.SITES),hash(env.RADII)]

func read_survey()->bool:
	if not FileAccess.file_exists(SURVEY_PATH):return false
	var file=FileAccess.open(SURVEY_PATH,FileAccess.READ)
	if not file or file.get_length()<16:return false
	var raw_size=file.get_32()
	if raw_size<1024 or raw_size>96*1024*1024:return false
	var bytes=file.get_buffer(file.get_length()-4).decompress(raw_size,FileAccess.COMPRESSION_ZSTD)
	if bytes.size()!=raw_size:return false
	var data=bytes_to_var(bytes)
	if not data is Array or data.size()!=7 or data[0]!=signature():return false
	if not data[1] is int or data[1]<=0 or not data[2] is int:return false
	for i in range(3,7):
		if not data[i] is Dictionary or data[i].is_empty():return false
	visited=data[1]
	rng.state=data[2]
	stands=data[3]
	skyline=data[4]
	batches=data[5]
	near=data[6]
	return true

func survey_data():
	return [signature(),visited,rng.state,stands,skyline,batches,near]

func survey_groves():
	# Keep the same world sequence as the original 22 stems × 7 samples.
	rng.seed=8471
	for i in 154:rng.randf()
	var survey=Callable(env,"survey_height" if env.has_method("survey_height") else "height")
	for index in 119000:
		var x=rng.randf_range(-2250,2250)
		var z=rng.randf_range(-2230,2140)
		if forbidden(x,z) or env.survey_trail(x,z)<8.3:continue
		var h=survey.call(x,z)
		if h< -7.75 or h>382:continue
		var forest=env.noise.get_noise_2d(x,z)
		var size=env.noise.get_noise_2d(z*2.31,x*2.31)
		var slope=absf(survey.call(x+2.,z)-h)+absf(survey.call(x,z+2.)-h)
		var id=0
		var scale=rng.randf_range(.55,1.19)
		if slope>1.49 or h>233 or h< -3.5 or rng.randf()<.095:
			if rng.randf()<.72:continue
			id=4 if rng.randf()<.75 else 5
			if h< -4 and rng.randf()<.6:id=6
			scale*=rng.randf_range(1.1,5.4) if id==4 else (.32 if id==6 else 1.1)
		else:
			var cover=forest*1.5+.47*size-.05
			if z< -1220 or h>175:cover-=.25
			if cover<rng.randf_range(-.24,.36):continue
			id=0 if z< -581 or h>96 else (2 if x< -490 or z>817 or size>.25 else 1)
			if id==0 and z< -978:id=3
			scale*=1.+size*.36
		var p=Vector2(x,z)
		var skip=false
		for j in range(1,mini(23,env.SITES.size())):
			if p.distance_squared_to(env.SITES[j])<pow(env.RADII[j]*.83,2):
				skip=true
				break
		if skip:continue
		add(id,Vector3(x,h,z),scale)
	# Hand-placed breaks in the canopy protect the starting sight lines.
	for j in range(1,mini(23,env.SITES.size())):
		if j in [1,12,14,15]:continue
		var o=env.SITES[j]
		for i in range(31):
			var q=o+Vector2.RIGHT.rotated(i*.47)*rng.randf_range(.75,1.44)*env.RADII[j]
			if env.survey_trail(q.x,q.y)<7:continue
			var h=survey.call(q.x,q.y)
			if h< -1:continue
			var id=0 if q.y< -645 else (2 if q.x< -470 else 1)
			add(4 if i%5==0 else id,Vector3(q.x,h,q.y),rng.randf_range(.54,1.03))

	# Additional stands have their own surveys. Keep both after the last
	# historic draw, before assembling near and distant representations.
	preload("res://scripts/westalpine.gd").seed_hills(self)
	preload("res://scripts/south_woods.gd").seed_hills(self)
	_seed_highroad()
	_seed_rim()

func make_groves():
	if not read_survey():
		survey_groves()
	else:
		print("GROVE SURVEY ",visited)
	_sun_groves()
	# Tall and low tree representations are binned separately. Only the
	# handful of 64 m patches around the player need actual branches.
	for key in batches:
		var origin=Vector3(key.x*160+80,0,key.y*160+80)
		draw_field(meshes[key.z],batches[key],origin,0,553)
	for key in skyline:
		var group=skyline[key]
		draw_field(canopy,group[0],_origin(key,FAR_GRID),0,1990,false,null,group[1])
		draw_field(shade,group[0],_origin(key,FAR_GRID),0,879,false,shade_root,group[1])
	skyline.clear()
	batches.clear()

func _sun_groves():
	# The new, already surveyed positions do not change the original RNG.
	var extra=FileAccess.get_file_as_bytes("res://assets/sunroad/flora.land").to_float32_array()
	var saved=rng.state
	rng.seed=7755
	for i in range(0,extra.size(),5):
		var id=int(extra[i+4])
		var pos=Vector3(extra[i],extra[i+1],extra[i+2])
		var scale=extra[i+3]
		var b=Basis(Vector3.UP,rng.randf_range(.0,TAU)).scaled_local(Vector3.ONE*scale)
		_register(id,pos,scale,b)
	rng.state=saved

func _origin(key,span)->Vector3:
	return Vector3((key.x+.5)*span,0.,(key.y+.5)*span)

func add(id,pos,s,extension:bool=false):
	var stretch=Vector3.ONE*s
	if id<4:stretch.y*=rng.randf_range(.87,1.2)
	if extension and id<4 and pos.x< -1984. and pos.z<1720.:
		# The same shape transform goes to both representations of each
		# tree. Sample a private stream, keeping the world sequence intact.
		var sample=hash(Vector2(pos.x,pos.z))
		var branch=(sample&1023)/1023.
		var height=((sample>>10)&1023)/1023.
		var form=((sample>>20)&1023)/1023.
		var basin=clampf((pos.z-361.)/467.,.0,1.)
		if id==0:
			if form<.086+.159*basin:id=1
			elif form<.401+.173*basin:id=3
		var fir=id==0 or id==3
		var spread=lerpf(.78 if fir else .84,1.47 if fir else 1.29,branch)
		var rise=lerpf(.62 if fir else .73,1.15,height)
		stretch*=Vector3(spread,rise,spread)
	var b=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled_local(stretch)
	# The survey can reserve new water without re-rolling unrelated groves.
	if not extension and (pos.x< -1984. or pos.z>=2032. or pos.z< -2048. or pos.x>2048.):return
	if env.has_method("apron") and env.apron(pos.x,pos.z):return
	if river and env.stream_at(pos.x,pos.z):return
	if pos.x>=-1100. and pos.x<=-1068. and pos.z>=320. and pos.z<=365.:return
	for j in range(23,env.SITES.size()):
		if Vector2(pos.x,pos.z).distance_to(env.SITES[j])<env.RADII[j]:return
	pos.y=env.height(pos.x,pos.z)
	if pos.y< -7.75:return
	# Keep the lighthouse cliff strata clear of the two floating moss clusters.
	if id==5 and pos.x>1510. and pos.x<1640. and pos.z>958. and pos.z<1004.:
		if pos.y>0. and pos.y<41. and env.slope(pos.x,pos.z).y<.56:return
	if id>=4 and pos.y>45.:
		# Orange coastal granite belongs at the foot of the mountain. On
		# a steep snowy face the uphill half of a boulder all but disappears.
		var face=env.slope(pos.x,pos.z)
		if face.y<.658 or (id==4 and pos.z< -1320. and face.y<.84):return
		pos.y-=s*(.12+(1.-face.y)*.28)
	_register(id,pos,s,b)
	visited+=1

func _register(id,pos,s,b):
	var p=pos-Vector3.UP*s*(.17 if id<4 else .16)
	if id<4:
		var close=Vector2i(floori(pos.x/TREE_GRID),floori(pos.z/TREE_GRID))
		if not stands.has(close):stands[close]=[[],[],[],[]]
		stands[close][id].append(Transform3D(b,p-_origin(close,TREE_GRID)))
		var far=Vector2i(floori(pos.x/FAR_GRID),floori(pos.z/FAR_GRID))
		if not skyline.has(far):skyline[far]=[[],[]]
		skyline[far][0].append(Transform3D(b,p-_origin(far,FAR_GRID)))
		skyline[far][1].append(Color(id,0,0,1))
	else:
		var key=Vector3i(floori(pos.x/160.),floori(pos.z/160.),id)
		if not batches.has(key):batches[key]=[]
		batches[key].append(Transform3D(b,p-_origin(key,160)))
	if id<5:
		var tile=Vector2i(floori(pos.x/24.),floori(pos.z/24.))
		if not near.has(tile):near[tile]=[]
		near[tile].append([pos,s,id==4])

func _trees(pos:Vector3,can_stream:bool):
	var cell=Vector2i(floori(pos.x/TREE_GRID),floori(pos.z/TREE_GRID))
	if cell!=grove_center:
		grove_center=cell
		crown_queue.clear()
		for key in crown_bin.keys():
			if absi(key.x-cell.x)>2 or absi(key.y-cell.y)>2:
				crown_bin[key].queue_free()
				crown_bin.erase(key)
		for i in range(-2,3):
			for j in range(-2,3):
				var q=cell+Vector2i(i,j)
				if stands.has(q) and not crown_bin.has(q):crown_queue.append(q)
		var player=Vector2(pos.x,pos.z)
		crown_queue.sort_custom(func(a,b):
			return (Vector2(a)*TREE_GRID+Vector2(32,32)).distance_squared_to(player)<(Vector2(b)*TREE_GRID+Vector2(32,32)).distance_squared_to(player))
	# The far canopy is already visible. Replace the nearest patch first,
	# even on diagonal crossings, and leave physics to the independent grid.
	if not can_stream or crown_queue.is_empty():return
	var q=crown_queue.pop_front()
	var at=_origin(q,TREE_GRID)
	var layer=Node3D.new()
	crown_bin[q]=layer
	root.add_child(layer)
	for id in 4:
		draw_field(crowns[id],stands[q][id],at,0,161,true,layer)
	var scrub=detail.fringe(q,at,stands[q])
	for id in scrub:
		draw_field(detail.kit.meshes[id],scrub[id][0],at,0,155,true,layer,scrub[id][1])

func _weather():
	if not quality:
		var sun=env.g.city.sun
		var axis=-sun.basis.z
		var dir=Vector2(axis.x,axis.z).normalized()
		var beam=Vector4(dir.x,dir.y,clampf(.66/maxf(.18,-axis.y),.74,1.92),clampf(sun.light_energy*.72,.08,1.))
		if last_sun.distance_squared_to(beam)>.0002:
			last_sun=beam
			shade.material.set_shader_parameter("sunlight",beam)
	var sky=env.world.get("weather")
	if not sky:return
	var wet=sky.get("wet")
	var c=Vector3(sky.level,wet if wet!=null else 0.,sky.frost*sky.level)
	if c.distance_squared_to(last_climate)<.0004 and (c==last_climate or not c.is_zero_approx()):return
	last_climate=c
	for m in climates:m.set_shader_parameter("climate",c)

func draw_field(mesh,items,origin,start,stop,shadow=true,parent=null,tints=null):
	if items.size()==0:return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.use_custom_data=tints!=null
	mm.instance_count=items.size()
	for j in items.size():mm.set_instance_transform(j,items[j])
	if tints!=null:
		for j in tints.size():mm.set_instance_custom_data(j,tints[j])
	var node=MultiMeshInstance3D.new()
	node.position=origin
	node.multimesh=mm
	node.visibility_range_begin=start
	node.visibility_range_end=stop
	node.visibility_range_end_margin=2.
	node.lod_bias=.61 if quality else .88
	if not shadow:node.cast_shadow=0
	(parent if parent else root).add_child(node)
	return node


func _set_quality():
	quality=env.g.fast
	detail.fast=quality
	shade_root.visible=not quality
	detail.kit.set_quality(quality)
	for mat in climates:mat.set_shader_parameter("tree_range",63. if quality else 93.)
	# The stems and saplings have identical placement in both presets.
	# Keep them, and swap each grass tile only once its replacement is ready.
	for layer in crown_bin.values():
		for node in layer.get_children():node.lod_bias=.61 if quality else .88
	stale_grass.clear()
	for tile in grass_bin:stale_grass[tile]=true
	center=Vector2i(999,999)
	pending.clear()
	partial={}
	band=0

func refresh_lodge(p:Vector3):
	var old=detail.lodge
	var cabin=env.world.get("wayhouse")
	var target=cabin.origin if cabin and cabin.built else Vector3.INF
	var yaw=cabin.heading if cabin and cabin.built else 0.
	if target==old and yaw==detail.lodge_heading:return
	detail.lodge=target
	detail.lodge_heading=yaw
	# Adjacent cells can own a branch extending into the cabin. Refresh
	# both the old and new footprint, leaving all collision bodies intact.
	for grid in [24,TREE_GRID]:
		var cache=grass_bin if grid==24 else crown_bin
		for key in cache.keys():
			var o=_origin(key,grid)
			for center_point in [old,target,p]:
				var extent=grid*.5+(17. if grid==24 else 22.)
				if absf(o.x-center_point.x)<=extent and absf(o.z-center_point.z)<=extent:
					cache[key].visible=false
					cache[key].queue_free()
					cache.erase(key)
					break
	grove_center=Vector2i(999,999)
	center=Vector2i(999,999)
	pending.clear()
	partial={}
	band=0

func step(pos,high):
	var cabin=env.world.get("wayhouse")
	if cabin and cabin.built:
		if cabin.origin!=detail.lodge or cabin.heading!=detail.lodge_heading:refresh_lodge(cabin.origin)
	elif detail.lodge.is_finite():refresh_lodge(detail.lodge)
	if env.g.fast!=quality:_set_quality()
	_weather()
	# Multiple physics ticks can run before a single draw on a slow GPU.
	var frame=Engine.get_process_frames()
	var can_stream=frame!=detail_frame
	detail_frame=frame
	_trees(pos,can_stream)
	if high:
		if center.x==999:return
		pending.clear()
		center=Vector2i(999,999)
		for p in grass_bin.values():p.visible=false
		return
	var cell=Vector2i(floori(pos.x/24.),floori(pos.z/24.))
	detail.walk(pos)
	if cell==center:
		if can_stream and not pending.is_empty():_fill(2 if warming else 1)
		return
	warming=absi(cell.x-center.x)>1 or absi(cell.y-center.y)>1
	band=0
	partial={}
	pending.clear()
	center=cell
	for dict in [body_bin,grass_bin]:
		for key in dict.keys():
			if abs(key.x-cell.x)>2 or abs(key.y-cell.y)>2:
				dict[key].queue_free()
				dict.erase(key)
				stale_grass.erase(key)
	for node in grass_bin.values():node.visible=true
	for i in range(-2,3):
		for j in range(-2,3):
			var q=cell+Vector2i(i,j)
			if near.has(q) and not body_bin.has(q):
				var body=StaticBody3D.new()
				root.add_child(body)
				body_bin[q]=body
				for item in near[q]:
					var cs=CollisionShape3D.new()
					cs.shape=shape_stone if item[2] else shape_tree
					cs.position=item[0]+Vector3.UP*item[1]*(.21 if item[2] else 2.89)
					cs.scale=Vector3.ONE*item[1]
					body.add_child(cs)
			if not grass_bin.has(q) or stale_grass.has(q):pending.append(q)
	var player=Vector2(pos.x,pos.z)
	pending.sort_custom(func(a,b):
		return (Vector2(a)*24.+Vector2(12.,12.)).distance_squared_to(player)<(Vector2(b)*24.+Vector2(12.,12.)).distance_squared_to(player))
	if can_stream:_fill(3 if warming and not grass_bin.has(cell) else 1)

func _fill(count:int):
	# Finish just the arrival tile on a long jump. Collisions for the full
	# 5x5 neighbourhood are always built immediately in step().
	for i in count:
		if pending.is_empty():return
		var tile=pending.front()
		var groups=detail.cover(tile,near.get(tile,[]),band,partial)
		band+=1
		if band<3:continue
		band=0
		partial={}
		pending.pop_front()
		var origin=_origin(tile,24)
		var layer=Node3D.new()
		if grass_bin.has(tile):
			grass_bin[tile].visible=false
			grass_bin[tile].queue_free()
		stale_grass.erase(tile)
		grass_bin[tile]=layer
		root.add_child(layer)
		for id in groups:
			var data=groups[id]
			var cast=id==detail.kit.LOG
			var stop=64. if id==detail.kit.GRASS else (58. if id<=detail.kit.SEDGE else 49.)
			draw_field(detail.kit.meshes[id],data[0],origin,0,stop,cast,layer,data[1])

func _seed_highroad():
	# Private stream after existing surveys. Keep the old tree layout intact.
	var local=RandomNumberGenerator.new()
	local.seed=29471
	for i in 47800:
		var x=local.randf_range(-3040.,3040.) if i<25200 else local.randf_range(2050.,3040.)
		var z=local.randf_range(-3040.,-2049.) if i<25200 else local.randf_range(-2048.,3040.)
		if absf(z+2832.)<140. and Vector2((x-632.)/1.84,z+2832.).length()<138.:continue
		var h=env.height(x,z)
		if h< -7.5 or env.trail(x,z)<8.6:continue
		var rock=h>375. or h< -3. or env.slope(x,z).y<.78
		var cover=env.noise.get_noise_2d(x,z)*.72+env.noise.get_noise_2d(z*3.,x*3.)*.34
		if rock:
			if local.randf()<.81:continue
			add(6 if h< -3. else 4,Vector3(x,h,z),local.randf_range(1.3,6.1),true)
		elif cover>local.randf_range(-.24,.48):
			var kind=3 if z< -1170. or h>210. else (2 if z< -345. else 1)
			if z>1742. and z<1804. and absf(x-(2627.-.32*(z-1733.)))<9.5:continue
			if z>100. and z<956. and h>20. and absf(x-2496.)<109.:continue
			add(kind,Vector3(x,h,z),local.randf_range(.48,1.15),true)

func _seed_rim():
	# Vary the canopy limit by exposure and by region. A separate sequence
	# avoids moving trees in existing journeys. Do not cover the spring pools
	# or the dawn view towards the braided channel off the island.
	var stream=RandomNumberGenerator.new()
	stream.seed=290392
	var field=FastNoiseLite.new()
	field.seed=89732
	field.frequency=.0048
	for index in 85600:
		var x=stream.randf_range(-4072.,4072.)
		var z=stream.randf_range(-4072.,-3040.)
		if index>=30300:
			x=stream.randf_range(3040.,4072.)*(1. if index%2 else -1.)
			z=stream.randf_range(-3039.,3630.)
		if index>=77400:
			x=stream.randf_range(-3040.,3040.)
			z=stream.randf_range(3040.,4072.)
		var p=Vector2(x,z)
		var h=env.height(x,z)
		if h< -7.3 or env.trail(x,z)<6.83:continue
		if p.distance_squared_to(Vector2(-3660.,1037.))<37.*37.:continue
		if p.distance_squared_to(Vector2(3504.,-848.))<179.*179.:continue
		if z>3510. and absf(x+1480.)<205.:continue
		var fleck=field.get_noise_2d(x,z)
		var soil=field.get_noise_2d(z*2.87,x*2.87)
		var needles=field.get_noise_2d(x*.342,z*.342)
		var line=367.+43.*needles+12.*soil
		var up=env.slope(x,z).y
		if h>line or up<.709 or h< -2.8:
			if h>500. or stream.randf()>.173:continue
			var stone=6 if h< -2. else 4
			add(stone,Vector3(x,h,z),stream.randf_range(.74,3.14)*(1.+maxf(.0,.99-up)),true)
			continue
		var growth=clampf(1.02-.23*absf(soil)-.72*smoothstep(line-50.,line,h),.24,1.)
		if fleck*.79+soil*.47+needles*.37<stream.randf_range(-.379,.389):continue
		var kind=3 if z< -1170. or h>246. else (0 if h>119. or z< -512. else 1)
		if z>2600.:kind=2 if fleck>.27 else 1
		elif kind in [0,1] and needles>.035 and z>220.:kind=2
		add(kind,Vector3(x,h,z),stream.randf_range(.57,1.42)*growth,true)
