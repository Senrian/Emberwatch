extends RefCounted
# One physical surface. Quarter-size heights feed the physics grid
# directly. Displacement, ocean depth, travel and AI all use this survey.
const Plan=preload("res://scripts/east29_plan.gd")
const DIR="res://assets/east29/"
const SCALE=4.
const STRIDE=Plan.COLS
const TILE_COLS=(Plan.COLS-1)>>6
const HEADER=TILE_COLS*((Plan.ROWS-1)>>6)*8
const COUNT=Plan.COLS*Plan.ROWS
const SEA=-8.
var data:PackedFloat32Array
var track:PackedByteArray
var texture:ImageTexture
var ground:ShaderMaterial
var extrema:PackedFloat32Array
var routes={}
var bridges=[]
var pads=[]
var spans=[]
var marches
var ibera
var viaduct

func _init(land):
	# Two small access roads on the original sheet, with no duplication of
	# the old DEM. The first joins the new DEM at its exact outer sample.
	var patch=FileAccess.open(DIR+"approach.land",FileAccess.READ)
	for k in 2:
		var head=patch.get_buffer(16).to_int32_array()
		var area=head[2]*head[3]
		var h=patch.get_buffer(area*4).to_float32_array()
		var r=patch.get_buffer(area)
		var base=(head[0]>>2)+1024+((head[1]>>2)+1024)*2049
		for j in head[3]:
			var a=base+j*2049
			var b=j*head[2]
			for i in head[2]:
				land.data[a+i]=h[b+i]
				land.roads[a+i]=r[b+i]
	patch.close()
	var f=FileAccess.open(DIR+"delta.land",FileAccess.READ)
	assert(f.get_length()==COUNT*9+HEADER)
	extrema=f.get_buffer(HEADER).to_float32_array()
	data=f.get_buffer(COUNT*4).to_float32_array()
	# Cut the western embankment back below the deck. Apply it to the
	# source survey so the bike, terrain shader and player share the cut.
	for z in range(3176,3225,4):
		var edge=smoothstep(9.,24.,absf(z-3200.))
		for x in range(13636,13932,4):
			var index=((z+1024)>>2)*STRIDE+(x>>2)
			var level=lerpf(31.,30.82,smoothstep(13636.,13680.,x))/SCALE
			data[index]=lerpf(minf(level,data[index]),data[index],edge)
	track=f.get_buffer(COUNT)
	var ink=Image.create_from_data(STRIDE,Plan.ROWS,false,Image.FORMAT_RGBA8,f.get_buffer(COUNT*4))
	f.close()
	ground=ShaderMaterial.new()
	ground.shader=preload("res://scripts/east29_ground.gdshader")
	ground.set_shader_parameter("roads",ImageTexture.create_from_image(ink))
	ground.set_shader_parameter("track",ImageTexture.create_from_image(Image.create_from_data(STRIDE,Plan.ROWS,false,Image.FORMAT_R8,track)))
	var survey=JSON.parse_string(FileAccess.get_file_as_string(DIR+"roads.trail"))
	for road in survey.roads:
		var line=PackedVector3Array()
		for p in road.points:line.append(Vector3(p[0],p[1],p[2]))
		routes[road.id]={"line":line,"kind":int(road.kind)}
	pads=survey.pads
	bridges=survey.bridges
	for b in bridges:
		var start=Vector2(b[0],b[1])
		var end=Vector2(b[2],b[3])
		var axis=(end-start).normalized()
		var length=start.distance_to(end)
		spans.append([start,end,axis,length,Rect2(start,Vector2.ZERO).expand(end).grow(b[7]*.5+2.)])

func build(land):
	var map=Image.create_from_data(STRIDE,Plan.ROWS,false,Image.FORMAT_RF,data.to_byte_array())
	texture=ImageTexture.create_from_image(map)
	land.ocean.set_shader_parameter("east",texture)
	ground.set_shader_parameter("elevation",texture)
	for id in ["stone","crags","grass","moss","sand","dirt","normals_lawn","normals_cliff","shore_Diffuse","shore_nor_gl"]:
		ground.set_shader_parameter(id,land.ground.get_shader_parameter(id))
	for pair in [["asphalt","worn_asphalt"],["paving","concrete_pavement_02"]]:
		ground.set_shader_parameter(pair[0],load("res://assets/"+pair[1]+"_Diffuse.jpg"))
		ground.set_shader_parameter(pair[0]+"_n",load("res://assets/"+pair[1]+"_nor_gl.jpg"))
	for j in range(-4,28):
		for i in range(0 if j>=16 else 16,TILE_COLS):
			var k=((j+4)*TILE_COLS+i)*2
			var bottom=extrema[k]
			var top=extrema[k+1]
			# Hide tiles well below keel depth. Bank detail remains visible
			# through shallow water and picks up the same reflected sky.
			if top<SEA-13.:continue
			var tile=MeshInstance3D.new()
			tile.mesh=land.tile_meshes[0]
			tile.material_override=ground
			tile.position=Vector3(i*256+128,0,j*256+128)
			tile.custom_aabb=AABB(Vector3(-129,bottom-2,-129),Vector3(258,top-bottom+4,258))
			tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			land.grid_tiles[Vector2i(i,j)]=tile
			land.root.add_child(tile)

# A high-resolution physics window follows the player. The relief atlas
# stays addressable everywhere for distant silhouettes, navigation and AI.
# Shared border samples ensure a single surface across adjacent pages.
const PATCH=256
const SAMPLES=PATCH/4
const NEAR=206.
const AHEAD=438.
const KEEP=594.
var floor_pages={}
var todo=[]
var index=0
var last=Vector2.INF
var previous_frame=-1
var resident_peak=0
var released=0

func page_distance(key:Vector2i,p:Vector2)->float:
	var lo=Vector2(key)*PATCH
	return p.distance_squared_to(p.clamp(lo,lo+Vector2.ONE*PATCH))

func attach(land,key:Vector2i):
	var base=(key.y+4)*SAMPLES*STRIDE+key.x*SAMPLES
	var samples=PackedFloat32Array()
	for j in SAMPLES+1:
		var k=base+j*STRIDE
		samples.append_array(data.slice(k,k+SAMPLES+1))
	floor_pages[key]=land.collision(samples,Vector2i(SAMPLES+1,SAMPLES+1),Vector2(key)*PATCH,SCALE)
	resident_peak=maxi(resident_peak,floor_pages.size())

func contact(land,p:Vector2,force:bool=false):
	if force or last.distance_squared_to(p)>32.*32.:
		last=p
		for key in floor_pages.keys():
			if page_distance(key,p)>KEEP*KEEP:
				floor_pages[key].queue_free()
				floor_pages.erase(key)
				released+=1
		todo.clear()
		index=0
		var center=Vector2i((p/PATCH).floor())
		for j in range(maxi(-4,center.y-2),mini(28,center.y+3)):
			for i in range(maxi(0 if j>=16 else 16,center.x-2),mini(TILE_COLS,center.x+3)):
				var key=Vector2i(i,j)
				if floor_pages.has(key):continue
				var dist=page_distance(key,p)
				if dist<=NEAR*NEAR:attach(land,key)
				elif dist<=AHEAD*AHEAD:todo.append(key)
	var frame=Engine.get_process_frames()
	if previous_frame==frame or index>=todo.size():return
	previous_frame=frame
	attach(land,todo[index])
	index+=1

func height(x:float,z:float)->float:
	var u=clampf(x*.25,0,STRIDE-1.001)
	var v=clampf((z+1024.)*.25,0,2047.999)
	var k=int(v)*STRIDE+int(u)
	u-=int(u)
	v-=int(v)
	return SCALE*lerpf(lerpf(data[k],data[k+1],u),lerpf(data[k+STRIDE],data[k+STRIDE+1],u),v)

func trail(x:float,z:float)->float:
	var offset=track[clampi(roundi((z+1024.)*.25),0,2048)*STRIDE+clampi(roundi(x*.25),0,STRIDE-1)]*.25
	if absf(x-7008.)<=682. and absf(z-1440.)<=586.:
		return min(offset,absf(x-7008.-112.*roundf((x-7008.)/112.)),absf(z-1440.-96.*roundf((z-1440.)/96.)))
	return offset

func arch(id:int,t:float)->float:
	var b=bridges[id]
	# Flat derivatives at the abutments. Two cubic half-spans retain a
	# level carriageway near the central navigation channel.
	var f=1.-absf(2.*t-1.)
	return .045+lerpf(b[4],b[5],t)+b[6]*smoothstep(.0,1.,f)

func deck(p:Vector3,floor_y:float)->float:
	if p.x>=13570. and p.x<=15143. and absf(p.z-3200.)<=5.66 and p.y>28.:return maxf(floor_y,31.13)
	if p.x>=14336.:return floor_y
	if ibera and p.x<0. and p.z>4096.:return ibera.deck(p,floor_y)
	if p.z< -229. and p.x>3200.:
		if marches and p.z< -1024.:floor_y=marches.deck(p,floor_y)
		if viaduct:floor_y=viaduct.deck(p,floor_y)
	if p.x<2020. or (p.x<5390. and p.z<3700.):return floor_y
	var q=Vector2(p.x,p.z)
	for k in spans.size():
		var s=spans[k]
		if not s[4].has_point(q):continue
		var d=q-s[0]
		if absf(d.cross(s[2]))>bridges[k][7]*.5:continue
		var gap=d.dot(s[2])
		if gap<-.3 or gap>s[3]+.3:continue
		var y=arch(k,clampf(gap/s[3],0.,1.))
		return maxf(floor_y,y) if p.y>=y-2.85 else floor_y
	return floor_y
