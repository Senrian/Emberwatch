extends RefCounted
# Streaming for independent 4 m surveys outside the original map. The
# map bounds are exact 256 m tiles, including negative world coordinates.
const PATCH=256
const GRID=64
const SEA=-8.
const WATER=preload("res://scripts/east30_marches_water.gdshader")
var DIR:String
var ORIGIN:Vector2
var SIZE:Vector2
var MAP:Rect2
var WEST:float
var EAST:float
var NORTH:float
var SOUTH:float
var STRIDE:int
var ROWS:int
var COUNT:int
var corner:Vector2i
var far_end:Vector2i
var width:int
var depth:int
var data:PackedFloat32Array
var track:PackedByteArray
var pools:PackedFloat32Array
var extrema:PackedFloat32Array
var banks:PackedByteArray
var texture:ImageTexture
var shade:ImageTexture
var ground=ShaderMaterial.new()
var water=ShaderMaterial.new()
var routes={}
var pads=[]
var vertical=[]
var bridges=[]
var spans=[]
var root=Node3D.new()
var tiles={}
var levels=[]
var lakes=[]
var floor_pages={}
var ahead=[]
var last=Vector2.INF
var eyes=Vector2.INF
var previous_frame=-1
var resident_peak=0
var released=0
var observer
var bridge_art
var verges
var terrain
var refresh=.0
var simple=false
var skies=false

func _init(folder:String,file:String,origin:Vector2,extent:Vector2,surface:Shader):
	DIR=folder
	ORIGIN=origin
	SIZE=extent
	MAP=Rect2(origin,extent)
	WEST=origin.x
	NORTH=origin.y
	EAST=origin.x+extent.x
	SOUTH=origin.y+extent.y
	STRIDE=int(extent.x*.25)+1
	ROWS=int(extent.y*.25)+1
	COUNT=STRIDE*ROWS
	corner=Vector2i(origin/PATCH)
	far_end=Vector2i((origin+extent)/PATCH)
	width=far_end.x-corner.x
	depth=far_end.y-corner.y
	var f=FileAccess.open(folder+file,FileAccess.READ)
	assert(f and f.get_length()==COUNT*5)
	data=f.get_buffer(COUNT*4).to_float32_array()
	track=f.get_buffer(COUNT)
	f.close()
	var map=JSON.parse_string(FileAccess.get_file_as_string(DIR+"roads.trail"))
	pads=map.pads
	vertical=map.vertical
	bridges=map.bridges
	for road in map.roads:
		var line=PackedVector3Array()
		for p in road.points:line.append(Vector3(p[0],p[1],p[2]))
		routes[road.id]={"line":line,"kind":int(road.kind)}
	for b in bridges:
		var a=Vector2(b[0],b[1])
		var end=Vector2(b[2],b[3])
		spans.append([a,end,a.direction_to(end),a.distance_to(end),Rect2(a,Vector2.ZERO).expand(end).grow(b[7]*.5+2.)])
	f=FileAccess.open(DIR+"paint.land",FileAccess.READ)
	extrema=f.get_buffer(width*depth*12).to_float32_array()
	var ink=unpack(f,4)
	var flood=unpack(f,4)
	banks=unpack(f,1)
	pools=flood.to_float32_array()
	f.close()
	texture=map_texture(data.to_byte_array(),Image.FORMAT_RF)
	var water_map=map_texture(flood,Image.FORMAT_RF)
	ground.shader=surface
	water.shader=WATER
	water.set_shader_parameter("DOMAIN",extent+Vector2.ONE*4.)
	water.set_shader_parameter("ORIGIN",origin-Vector2.ONE*2.)
	ground.set_shader_parameter("elevation",texture)
	ground.set_shader_parameter("stripe",map_texture(ink,Image.FORMAT_RGBA8))
	ground.set_shader_parameter("channels",map_texture(banks,Image.FORMAT_R8))
	water.set_shader_parameter("elevation",texture)
	water.set_shader_parameter("flood",water_map)

func unpack(f:FileAccess,channels:int)->PackedByteArray:
	var size=f.get_32()
	var out=f.get_buffer(size).decompress(COUNT*channels,FileAccess.COMPRESSION_DEFLATE)
	assert(out.size()==COUNT*channels)
	return out

func map_texture(bytes:PackedByteArray,format)->ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(STRIDE,ROWS,false,format,bytes))

func _sample(samples:PackedFloat32Array,x:float,z:float)->float:
	var u=clampf((x-WEST)*.25,.0,STRIDE-1.)
	var v=clampf((z-NORTH)*.25,.0,ROWS-1.)
	var i=mini(STRIDE-2,int(u))
	var j=mini(ROWS-2,int(v))
	var k=j*STRIDE+i
	return lerpf(lerpf(samples[k],samples[k+1],u-i),lerpf(samples[k+STRIDE],samples[k+STRIDE+1],u-i),v-j)

func height(x:float,z:float)->float:
	return _sample(data,x,z)

func trail(x:float,z:float)->float:
	var i=clampi(roundi((x-WEST)*.25),0,STRIDE-1)
	var j=clampi(roundi((z-NORTH)*.25),0,ROWS-1)
	return track[i+j*STRIDE]*.25

func water_at(x:float,z:float)->float:
	if x<WEST or x>EAST or z<NORTH or z>SOUTH:return SEA
	var level=_sample(pools,x,z)
	return level if level>SEA and level>height(x,z) else SEA

func arch(id:int,t:float)->float:
	var b=bridges[id]
	var swell=sin(PI*t)
	return .045+lerpf(b[4],b[5],t)+b[6]*swell*swell

func deck(p:Vector3,floor_y:float)->float:
	var q=Vector2(p.x,p.z)
	for i in spans.size():
		var s=spans[i]
		if not s[4].has_point(q):continue
		var delta=q-s[0]
		if absf(delta.cross(s[2]))>bridges[i][7]*.5:continue
		var along=delta.dot(s[2])
		if along<-.3 or along>s[3]+.3:continue
		var top=arch(i,clampf(along/s[3],.0,1.))
		if p.y>=top-2.85:return maxf(top,floor_y)
	return floor_y

# The outer 65 samples on every side are fixed. A fan in the first
# strip joins them to the progressively coarser interior. The same
# inward rounding is used in east30_marches_profile.gdshaderinc.
func _seam(index:int,step:int)->int:
	var x=index%65
	var z=index/65
	if x==0 or x==GRID or z==0 or z==GRID:return index
	return clampi(x/step*step,step,GRID-step)+65*clampi(z/step*step,step,GRID-step)

func _grid(step:int)->ArrayMesh:
	var xyz=PackedVector3Array()
	var uv=PackedVector2Array()
	var normals=PackedVector3Array()
	var faces=PackedInt32Array()
	for z in GRID+1:
		for x in GRID+1:
			xyz.append(Vector3(4.*x-128.,.0,4.*z-128.))
			uv.append(Vector2(x,z)/GRID)
			normals.append(Vector3.UP)
	for z in range(step,GRID-step,step):
		for x in range(step,GRID-step,step):
			var a=x+z*65
			var b=a+step
			var c=b+65*step
			var d=a+65*step
			faces.append_array(PackedInt32Array([a,b,d,d,b,c]))
	for z in GRID:
		for x in GRID:
			if z!=0 and x!=0 and x!=GRID-1 and z!=GRID-1:continue
			var base=x+z*65
			var a=_seam(base,step)
			var b=_seam(base+1,step)
			var c=_seam(base+66,step)
			var d=_seam(base+65,step)
			if a!=b and b!=d and d!=a:faces.append_array(PackedInt32Array([a,b,d]))
			if d!=b and b!=c and c!=d:faces.append_array(PackedInt32Array([d,b,c]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=xyz
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=faces
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _patch(model:Mesh,material:ShaderMaterial,center:Vector3,bottom:float,top:float)->MeshInstance3D:
	var tile=MeshInstance3D.new()
	tile.mesh=model
	tile.material_override=material
	tile.position=center
	tile.custom_aabb=AABB(Vector3(-129.,bottom-2.,-129.),Vector3(258.,top-bottom+6.,258.))
	tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(tile)
	return tile

func build(land):
	terrain=weakref(land)
	observer=land.g
	land.root.add_child(root)
	for id in ["grass","moss","crags","stone","dirt","normals_lawn","normals_cliff"]:
		ground.set_shader_parameter(id,land.ground.get_shader_parameter(id))
	ground.set_shader_parameter("gravel",land.ground.get_shader_parameter("shore_Diffuse"))
	for id in ["asphalt","asphalt_n","paving"]:
		ground.set_shader_parameter(id,land.east.ground.get_shader_parameter(id))
	water.set_shader_parameter("ripple",land.ground.get_shader_parameter("normals_snow"))
	water.set_shader_parameter("gravel",land.ground.get_shader_parameter("shore_Diffuse"))
	levels=[_grid(4),_grid(2),land.tile_meshes[0],land.tile_meshes[1],land.tile_meshes[2]]
	for z in range(corner.y,far_end.y):
		for x in range(corner.x,far_end.x):
			var index=((z-corner.y)*width+x-corner.x)*3
			var low=extrema[index]
			var high=extrema[index+1]
			if high<SEA-14.:continue
			var key=Vector2i(x,z)
			var p=Vector3((x+.5)*PATCH,.0,(z+.5)*PATCH)
			var patch=_patch(levels[0],ground,p,low,high)
			var stream=null
			if extrema[index+2]>.5 and high>SEA:
				stream=_patch(levels[1],water,p,low-2.,high+3.)
				lakes.append(stream)
			tiles[key]=[patch,stream,0]

# Grid pitch, start of morph, end of morph. Each band finishes before
# the next mesh is due, with a full 36 m contact interval to spare.
const HIGH=[Vector3.ZERO,Vector3(8.,1004.,1531.),Vector3(4.,402.,579.),Vector3(2.,145.,211.),Vector3(1.,41.,71.)]
const LIGHT=[Vector3.ZERO,Vector3(8.,367.,575.),Vector3(4.,132.,208.)]
func _view(p:Vector2):
	var fast=observer.fast
	var changed=fast!=simple
	simple=fast
	water.set_shader_parameter("simple",fast)
	for key in tiles:
		var row=tiles[key]
		var low=Vector2(key)*PATCH
		var d=p.distance_squared_to(p.clamp(low,low+Vector2.ONE*PATCH))
		var detail=0
		if d<1596.*1596.:detail=1
		if d<633.*633.:detail=2
		if d<267.*267.:detail=3
		if not fast and d<114.*114.:detail=4
		if fast and detail>0:detail-=1
		if detail==row[2] and (not changed or detail==0):continue
		row[2]=detail
		row[0].mesh=levels[detail]
		row[0].set_instance_shader_parameter(&"terrain_level",LIGHT[detail] if fast else HIGH[detail])
		if row[1]:row[1].mesh=levels[clampi(detail,1,2)]

func _attach(land,key:Vector2i):
	var base=((key.y-corner.y)*STRIDE+key.x-corner.x)*GRID
	var samples=PackedFloat32Array()
	samples.resize(65*65)
	for j in GRID+1:
		var k=base+j*STRIDE
		var start=j*65
		for i in GRID+1:samples[start+i]=.25*data[k+i]
	floor_pages[key]=land.collision(samples,Vector2i(65,65),Vector2(key)*PATCH,4.)
	resident_peak=maxi(resident_peak,floor_pages.size())

func _distance(key:Vector2i,p:Vector2)->float:
	var a=Vector2(key)*PATCH
	return p.distance_squared_to(p.clamp(a,a+Vector2.ONE*PATCH))

func contact(land,p:Vector2,force:bool=false):
	if verges:verges.contact(p,force)
	# An inactive province should not run a full tile sweep on every turn
	# in the old city. Process the last retirement once on leaving.
	var outside=p.distance_squared_to(p.clamp(ORIGIN,ORIGIN+SIZE))>1736.*1736.
	if not outside and p.distance_squared_to(eyes)>.001:
		eyes=p
		ground.set_shader_parameter("terrain_eye",p)
	if force or last.distance_squared_to(p)>36.*36. or observer.fast!=simple:
		if not outside or eyes!=Vector2.INF:_view(p)
		if outside:eyes=Vector2.INF
	if force or last.distance_squared_to(p)>36.*36.:
		last=p
		for key in floor_pages.keys():
			if _distance(key,p)>614.*614.:
				floor_pages[key].queue_free()
				floor_pages.erase(key)
				released+=1
		ahead.clear()
		var center=Vector2i((p/PATCH).floor())
		for z in range(maxi(corner.y,center.y-2),mini(far_end.y,center.y+3)):
			for x in range(maxi(corner.x,center.x-2),mini(far_end.x,center.x+3)):
				var key=Vector2i(x,z)
				if floor_pages.has(key):continue
				var d=_distance(key,p)
				if d<103.*103.:_attach(land,key)
				elif d<441.*441.:ahead.append([d,key])
		ahead.sort_custom(func(a,b):return a[0]>b[0])
	var frame=Engine.get_process_frames()
	if frame==previous_frame or ahead.is_empty():return
	previous_frame=frame
	_attach(land,ahead.pop_back()[1])

func step(dt:float):
	refresh-=dt
	if refresh>.0 or not terrain:return
	refresh=.129
	var land=terrain.get_ref()
	if not land:return
	var ocean=land.ocean
	if not ocean:return
	if not skies and ocean.get_shader_parameter("noon"):
		for key in ["noon","dusk","stars"]:water.set_shader_parameter(key,ocean.get_shader_parameter(key))
		water.set_shader_parameter("skies",true)
		skies=true
	for key in ["sky_tint","phases","cloud","solar","sky_power","rain"]:
		var value=ocean.get_shader_parameter(key)
		if value!=null:water.set_shader_parameter(key,value)
	var wet=land.east.ground.get_shader_parameter("wetness")
	if wet!=null:ground.set_shader_parameter("wetness",wet)
	if bridge_art:bridge_art.step(land.night,float(wet) if wet!=null else .0)

func stop():
	if verges:verges.stop()
	ahead.clear()
	for tile in floor_pages.values():tile.queue_free()
	floor_pages.clear()
	last=Vector2.INF
	previous_frame=-1
