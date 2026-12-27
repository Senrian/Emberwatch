extends RefCounted
# The survey and the woodland share world coordinates. Each 256 m
# skyline tile stays compressed until it comes within range. Branches
# and solid stems wake in 64 m cells from the same packed transforms.
const DIR="res://assets/east29_fields/"
const PLAN=preload("res://scripts/east29_plan.gd")
const SHADE_H=PLAN.ROWS
const SURVEY="woodland.land"
const ATLAS="silhouettes.land"
const CELL=64.
const SPECIES=["cedar","willow","bamboo","banyan","coconut","coast_palm","banana"]
const ROOT_RADIUS=[.283,.342,.262,.306,.274,.287,.371,.791,.183,.186,.169]
const WESTERN=["stonepine","corkoak","olive","cypress","phoenix"]
const WEST_BARK=[.326,.492,.307,.217,.317]
const HERBS=preload("res://scripts/understory_meshes.gd")
const STONES=[
	preload("res://assets/garden29/edge_boulder_01.res"),
	preload("res://assets/garden29/edge_rock_moss_set_01.res"),
	preload("res://assets/garden29/edge_dead_tree_trunk.res"),
	preload("res://assets/garden29/shoal0.res"),
	preload("res://assets/garden29/shoal1.res")
]
const HULL=[
	preload("res://assets/garden29/shoal0_body.res"),
	preload("res://assets/garden29/shoal1_body.res")
]
const Y=Vector3.UP
const ROW_UNIFORMS=[&"cell_load_0",&"cell_load_1",&"cell_load_2",&"cell_load_3"]
var w
var fields
var root=Node3D.new()
var sky=QuadMesh.new()
var shadow:ImageTexture
var soil:ImageTexture
var shade_maps={}
var cells={}
var districts={}
var visible={}
var skyline=[]
var retire=[]
var offsets:Array[Vector2i]=[]
var at_tile=Vector2i(-9913,-9999)
var coarse=false
var last_frame=-1
var dispatch_us=0
var long_dispatch_us=0
var models=[]
var shapes={}
var live={}
var arrivals={}
var tasks=[]
var anchor=Vector3.INF
var detail_fast=false
var resident=0
var jobs=0
var last_tick_us=0
var worst_us=0
var loaded=false
var count=0
var clusters=0
var meshes=0
var floor_cover
var coast
var scarps
var views
var marches
var uplands
var margins
var ibera
var western=[]
var headlands
var estuaries

class Region:
	var key:Vector2i
	var origin:Vector3
	var packed:PackedByteArray
	var slots:PackedFloat32Array
	var users=0
	var node:MultiMeshInstance3D
	var bottom:float
	var top:float
	var ranges=PackedInt32Array()
	var readiness=[Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]

func _init(world,f):
	w=world
	fields=f
	root.name="EstuaryWoodland"
	w.root.add_child(root)
	if not FileAccess.file_exists(DIR+SURVEY) or not FileAccess.file_exists(DIR+ATLAS):
		push_warning("Missing east29 woodland bake")
		return
	marches=w.land.get("marches")
	ibera=w.land.get("ibera")
	_species()
	if ibera:_mediterranean()
	if not _silhouettes():return
	loaded=_map()
	if loaded:
		fields.plants.horizon=sky
		fields.plants.canopy=models
		floor_cover=preload("res://scripts/east29_crops_shores.gd").new(w,fields,root)
		floor_cover.shade=shade_maps[w.land.east]
		if marches:
			uplands=preload("res://scripts/east30_marches_meadow.gd").new(w,fields,root,floor_cover)
			uplands.shade=shade_maps[marches]
			margins=preload("res://scripts/east30_marches_wetlands.gd").new(marches,fields,root)
		if ibera:
			ibera.hillside(w.trees)
			headlands=preload("res://scripts/east30_ibera_meadow.gd").new(w,fields,root,floor_cover)
			headlands.shade=shade_maps.get(ibera,PackedByteArray())
			estuaries=preload("res://scripts/east30_marches_wetlands.gd").new(ibera,fields,root)
		shade_maps.clear()
		coast=preload("res://scripts/east29_crops_coast.gd").new(w,fields,root)
		scarps=preload("res://scripts/east29_crops_scarps.gd").new(w,fields,root,shadow)
		views=preload("res://scripts/east29_crops_lookouts.gd").new(w,fields,root)
		views.dress(fields,floor_cover,models)

func _species():
	var bark=ShaderMaterial.new()
	bark.shader=preload("res://scripts/east29_crops_bough.gdshader")
	bark.set_shader_parameter("timber",true)
	bark.set_shader_parameter("bark",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
	bark.set_shader_parameter("fissures",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
	fields.climate(bark)
	for i in 4:
		var oak=w.trees.crowns[i].duplicate()
		var canopy=ShaderMaterial.new()
		canopy.shader=bark.shader
		canopy.set_shader_parameter("base",oak.surface_get_material(1).get_shader_parameter("foliage"))
		canopy.set_shader_parameter("summer",Color(["49644e","688247","9e9946","47634f"][i]))
		canopy.set_shader_parameter("tender",Color(["8d9e59","b1b953","c8b35b","779569"][i]))
		canopy.set_shader_parameter("conifer",i==0 or i==3)
		fields.climate(canopy)
		oak.surface_set_material(0,bark)
		oak.surface_set_material(1,canopy)
		models.append(oak)
	for key in SPECIES:
		var mesh=fields.plants.trees[key].duplicate()
		var mat=mesh.surface_get_material(0).duplicate()
		mat.set_shader_parameter("forest",true)
		fields.climate(mat)
		mesh.surface_set_material(0,mat)
		models.append(mesh)
	var kit=w.trees.detail.kit.meshes
	var surfaces=[w.trees.meshes[4],w.trees.meshes[5],kit[HERBS.LOG],fields.plants.reef,fields.plants.reef]
	for i in STONES.size():
		var rock=STONES[i].duplicate()
		rock.surface_set_material(0,surfaces[i].surface_get_material(0))
		models.append(rock)

func _mediterranean():
	var leaves=[
		preload("res://assets/north/leaves_pine.png"),
		preload("res://assets/north/leaves_oak.png"),
		load(ibera.DIR+"sprig.res")
	]
	for i in WESTERN.size():
		var tree=load(ibera.DIR+WESTERN[i]+".res").duplicate()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/east30_ibera_tree.gdshader")
		mat.set_shader_parameter("elevation",ibera.texture)
		mat.set_shader_parameter("habit",i)
		mat.set_shader_parameter("bark",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
		mat.set_shader_parameter("scars",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
		mat.set_shader_parameter("folio",leaves[i if i<3 else 0])
		fields.climate(mat)
		tree.surface_set_material(0,mat)
		western.append(tree)
		fields.plants.western[WESTERN[i]]=[tree,i,WEST_BARK[i],[4.94,2.51,1.86,4.11,4.76][i]]

func _atlas(path:String,expected:int,parts:Array[Image],widths:PackedFloat32Array)->bool:
	var a=FileAccess.open(path,FileAccess.READ)
	if not a:return false
	var size=a.get_32()
	var n=a.get_32()
	if n!=expected or size!=256:return false
	for i in n:
		widths.append(a.get_float())
		for j in 3:
			var length=a.get_32()
			var packed=a.get_buffer(a.get_32())
			var pixels=packed.decompress(length,FileAccess.COMPRESSION_ZSTD)
			if pixels.size()!=length:return false
			parts.append(Image.create_from_data(size,size,true,Image.FORMAT_RGBA8,pixels))
	a.close()
	return true

func _silhouettes()->bool:
	var parts:Array[Image]=[]
	var widths=PackedFloat32Array()
	if not _atlas(DIR+ATLAS,11,parts,widths):return false
	if ibera and FileAccess.file_exists(ibera.DIR+ATLAS):
		if not _atlas(ibera.DIR+ATLAS,WESTERN.size(),parts,widths):return false
	widths.resize(16)
	var array=Texture2DArray.new()
	if array.create_from_images(parts)!=OK:return false
	var material=ShaderMaterial.new()
	material.shader=preload("res://scripts/east29_crops_distance.gdshader")
	material.set_shader_parameter("stand",array)
	material.set_shader_parameter("spans",widths)
	fields.climate(material)
	sky.material=material
	sky.size=Vector2(20.,20.)
	sky.center_offset.y=9.
	return true

func _organic_layer():
	var bed=FileAccess.open(DIR+"humus.land",FileAccess.READ)
	if not bed or bed.get_buffer(4).get_string_from_ascii()!="SOIL":return
	var edge=bed.get_32()
	if edge<64 or edge>1024:return
	var pixels=bed.get_buffer(bed.get_length()-8).decompress(edge*edge*4,FileAccess.COMPRESSION_DEFLATE)
	if pixels.size()!=edge*edge*4:return
	var img=Image.create_from_data(edge,edge,false,Image.FORMAT_RGBA8,pixels)
	img.generate_mipmaps()
	soil=ImageTexture.create_from_image(img)

func _shade_map(where,img:Image):
	# Keep only the 8 m canopy sample on the CPU. Its channels are leaf
	# transmission and soil exposure; geometry still streams in 20 m cells.
	if img.get_format()==Image.FORMAT_RG8:
		shade_maps[where]=img.get_data().slice(img.get_mipmap_offset(1),img.get_mipmap_offset(2))
	else:shade_maps[where]=PackedByteArray()
	if soil:where.ground.set_shader_parameter("organic",soil)

func _map()->bool:
	var a=FileAccess.open(DIR+SURVEY,FileAccess.READ)
	if a.get_buffer(4).get_string_from_ascii()!="WOOD":return false
	var version=a.get_32()
	if version not in [1,2,3]:return false
	var n=a.get_32()
	var width=a.get_32() if version>=3 else 2561
	if width!=PLAN.COLS:return false
	var compressed=a.get_buffer(a.get_32())
	var bytes_expected=width*SHADE_H*mini(2,version)
	var mask=compressed.decompress(bytes_expected,FileAccess.COMPRESSION_DEFLATE)
	if mask.size()!=bytes_expected:return false
	var format=Image.FORMAT_RG8 if version>=2 else Image.FORMAT_R8
	var image=Image.create_from_data(width,SHADE_H,false,format,mask)
	image.generate_mipmaps()
	_organic_layer()
	_shade_map(w.land.east,image)
	shadow=ImageTexture.create_from_image(image)
	w.land.east.ground.set_shader_parameter("woodshade",shadow)
	if not _collect(a,n):return false
	if marches and not _province(marches):return false
	if ibera and FileAccess.file_exists(ibera.DIR+SURVEY) and not _province(ibera):return false
	# The priority order is fixed. Crossing a grid line never sorts the
	# whole forest, even on a flight or a long jump to another province.
	for x in range(-10,11):
		for z in range(-10,11):
			if x*x+z*z<=105:offsets.append(Vector2i(x,z))
	offsets.sort_custom(func(a,b):return a.length_squared()>b.length_squared())
	return true

func _province(survey)->bool:
	var a=FileAccess.open(survey.DIR+SURVEY,FileAccess.READ)
	if not a or a.get_buffer(4).get_string_from_ascii()!="WOOD" or a.get_32()!=3:return false
	var n=a.get_32()
	if a.get_32()!=survey.STRIDE:return false
	var mask=a.get_buffer(a.get_32()).decompress(survey.COUNT*2,FileAccess.COMPRESSION_DEFLATE)
	if mask.size()!=survey.COUNT*2:return false
	var img=Image.create_from_data(survey.STRIDE,survey.ROWS,false,Image.FORMAT_RG8,mask)
	img.generate_mipmaps()
	_shade_map(survey,img)
	survey.shade=ImageTexture.create_from_image(img)
	survey.ground.set_shader_parameter("woodshade",survey.shade)
	survey.water.set_shader_parameter("woodshade",survey.shade)
	return _collect(a,n)

func _collect(a:FileAccess,n:int)->bool:
	for tile in n:
		var tx=a.get_16()
		var tz=a.get_16()
		if tx>=32768:tx-=65536
		if tz>=32768:tz-=65536
		var group=Region.new()
		group.key=Vector2i(tx,tz)
		group.origin=Vector3(256.*tx+128.,.0,256.*tz+128.)
		group.bottom=a.get_float()
		group.top=a.get_float()
		group.ranges.append(0)
		for index in 16:
			var end=a.get_16()
			if end>group.ranges[-1]:
				cells[Vector2i(tx*4+index%4,tz*4+index/4)]=group
			group.ranges.append(end)
		group.packed=a.get_buffer(a.get_32())
		if group.packed.is_empty():return false
		count+=group.ranges[-1]
		districts[group.key]=group
	a.close()
	return true

func _display(group:Region,near:bool=false)->bool:
	if group.node and (not near or not group.slots.is_empty()):return true
	var total=group.ranges[-1]
	var bytes=group.packed.decompress(total*64,FileAccess.COMPRESSION_DEFLATE)
	if bytes.size()!=total*64:
		push_error("Incomplete east woodland tile "+str(group.key))
		return false
	var data=bytes.to_float32_array()
	if near:group.slots=data
	if group.node:return true
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=sky
	mm.instance_count=total
	mm.buffer=data
	mm.custom_aabb=AABB(Vector3(-149.,group.bottom-7.,-149.),Vector3(298.,group.top-group.bottom+43.,298.))
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.position=group.origin
	node.visibility_range_end=2361.
	node.visibility_range_end_margin=33.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(node)
	group.node=node
	visible[group.key]=group
	clusters+=1
	return true

func _rest(group:Region):
	if group.users>0 or not group.node:return
	group.node.queue_free()
	group.node=null
	visible.erase(group.key)
	clusters-=1

func _view(p:Vector3):
	var key=Vector2i(floori(p.x/256.),floori(p.z/256.))
	if key==at_tile and coarse==w.g.fast:return
	coarse=w.g.fast
	at_tile=key
	skyline.clear()
	retire.clear()
	var limit=65 if coarse else 105
	var release=86 if coarse else 130
	for offset in offsets:
		if offset.length_squared()>limit:continue
		var region:Region=districts.get(key+offset)
		if region and not region.node:skyline.append(region)
	for old in visible:
		if old.distance_squared_to(key)>release:retire.append(visible[old])

func _advance():
	var frame=Engine.get_process_frames()
	if frame==last_frame:return
	last_frame=frame
	var begin=Time.get_ticks_usec()
	var budget=539 if coarse else 774
	# Include uploads and releases in the same rendering-frame budget.
	for j in 12:
		if not skyline.is_empty():_display(skyline.pop_back())
		elif retire.is_empty():break
		for i in 2:
			if retire.is_empty():break
			_rest(retire.pop_back())
		if Time.get_ticks_usec()-begin>=budget:break
	dispatch_us=Time.get_ticks_usec()-begin
	long_dispatch_us=maxi(long_dispatch_us,dispatch_us)

func _body_shape(body:StaticBody3D,tr:Transform3D,shape:Shape3D):
	var owner=body.create_shape_owner(body)
	body.shape_owner_add_shape(owner,shape)
	body.shape_owner_set_transform(owner,tr)

func _solid(body:StaticBody3D,q:Vector3,kind:int,size:float,tr:Transform3D):
	if kind in [14,15]:
		_body_shape(body,tr,HULL[kind-14])
		return
	if kind>11:return
	var radius=(ROOT_RADIUS[kind] if kind<11 else .506)*size
	if body.position.x<.0 and kind<WEST_BARK.size():radius=WEST_BARK[kind]*size
	var h=4.16*tr.basis.y.length() if kind<11 else .66*size
	var spec=Vector2(maxf(.07,snappedf(radius,.034)),maxf(.31,snappedf(h,.25)))
	if not shapes.has(spec):
		var wall=CylinderShape3D.new()
		wall.radius=spec.x
		wall.height=spec.y
		shapes[spec]=wall
	var offset=Y*(spec.y*.5-.09)
	_body_shape(body,Transform3D(Basis.IDENTITY,q+offset),shapes[spec])

func _ready_fraction(key:Vector2i,value:float):
	var group:Region=cells[key]
	var row=key.y&3
	var state:Vector4=group.readiness[row]
	state[key.x&3]=value
	group.readiness[row]=state
	if group.node:group.node.set_instance_shader_parameter(ROW_UNIFORMS[row],state)

func _approach(dt:float):
	if arrivals.is_empty():return
	for key in arrivals.keys():
		var item=arrivals[key]
		item[0]=minf(1.,item[0]+minf(.21,dt*5.73))
		var coverage=smoothstep(.0,1.,item[0])
		_ready_fraction(key,coverage)
		for draw in item[1]:draw.set_instance_shader_parameter(&"detail_load",coverage)
		if item[0]>=1.:arrivals.erase(key)

func _wake(key:Vector2i,instant:bool=false):
	var group:Region=cells[key]
	if not _display(group,true):return
	group.users+=1
	var local=(key.x&3)+(key.y&3)*4
	var begin=group.ranges[local]
	var end=group.ranges[local+1]
	var x=(key.x+.5)*CELL
	var z=(key.y+.5)*CELL
	var origin=Vector3(x,w.height(x,z),z)
	var body=StaticBody3D.new()
	body.name="Grove_%d_%d"%[key.x,key.y]
	body.position=origin
	var slots=group.slots
	var batches={}
	for index in range(begin,end):
		var a=index<<4
		var kind=int(slots[a+12])
		var size=slots[a]
		var seed=slots[a+13]
		var theta=slots[a+14]*TAU
		var p=group.origin+Vector3(slots[a+3],slots[a+7],slots[a+11])
		var scale=Vector3(size,slots[a+5],size)
		var plane=Basis(Y,theta)
		var tint=Color(.13+.77*seed,.04+.537*seed,slots[a+14],1.)
		if kind<11:
			p.y-=.127+.18*maxf(.0,size-scale.y)
		else:
			var slope=fields.surface(p)
			if kind<14:
				var l=plane.x
				var r=plane.z
				l.y=slope.x*l.x+slope.z*l.z
				r.y=slope.x*r.x+slope.z*r.z
				plane=Basis(l,Y,r)
			if kind==11:p.y-=.117*size
			if kind==12:
				p.y-=.081*size
				scale*=.54
			if kind==13:p.y-=.061*size
			if kind>=14:
				p.y-=.31*size
				scale*=.67
				tint.r*=.9 if p.z>3150. else .42
		var tr=Transform3D(plane.scaled_local(scale),p-origin)
		if not batches.has(kind):batches[kind]=[[],[],p,p]
		var batch=batches[kind]
		batch[0].append(tr)
		batch[1].append(tint)
		if kind<11:
			batch[2]=batch[2].min(p)
			batch[3]=batch[3].max(p)
		_solid(body,p-origin,kind,size,tr)
	root.add_child(body)
	var draws=0
	var blend=not instant and Vector2(x-anchor.x,z-anchor.z).length_squared()<pow(121. if w.g.fast else 151.,2.)
	var branch_draws=[]
	for kind in batches:
		var list=batches[kind]
		var source=western[kind] if origin.x<.0 and kind<western.size() else models[kind]
		# Godot picks a whole draw by AABB centre. Leave room for its
		# furthest stem, the crown above it, and the 103 m shader band.
		var clip=126.+list[2].distance_to(list[3])*.5 if kind<11 else 145.
		var node=w.trees.draw_field(source,list[0],Vector3.ZERO,.0,clip,true,body,list[1])
		if node:
			node.extra_cull_margin=1.76
			node.lod_bias=.48 if w.g.fast else .679
			if kind<11 and blend:
				node.set_instance_shader_parameter(&"detail_load",.0)
				branch_draws.append(node)
			draws+=1
	if not branch_draws.is_empty():arrivals[key]=[.0,branch_draws]
	else:_ready_fraction(key,1.)
	live[key]=[body,end-begin,draws]
	resident+=end-begin
	meshes+=draws
	jobs+=1

func _evict(key:Vector2i):
	var item=live[key]
	var group:Region=cells[key]
	arrivals.erase(key)
	_ready_fraction(key,.0)
	group.users-=1
	if group.users==0:group.slots=PackedFloat32Array()
	item[0].queue_free()
	resident-=item[1]
	meshes-=item[2]
	live.erase(key)

func _request(p:Vector3):
	var x=floori(p.x/CELL)
	var z=floori(p.z/CELL)
	detail_fast=w.g.fast
	var radius=129. if w.g.fast else 163.
	tasks.clear()
	for key in live.keys():
		var dx=(key.x+.5)*CELL-p.x
		var dz=(key.y+.5)*CELL-p.z
		if dx*dx+dz*dz>pow(radius+41.,2.) or p.y>cells[key].top+radius:_evict(key)
	for i in range(x-3,x+4):
		for j in range(z-3,z+4):
			var key=Vector2i(i,j)
			if live.has(key) or not cells.has(key):continue
			var dx=(i+.5)*CELL-p.x
			var dz=(j+.5)*CELL-p.z
			var dist=dx*dx+dz*dz
			if dist>radius*radius:continue
			if p.y>cells[key].top+radius:continue
			tasks.append([key,dist])
	tasks.sort_custom(func(a,b):return a[1]>b[1])

func prime(p:Vector3):
	if not loaded:return
	scarps.focus(p,w.g.fast,true)
	anchor=p
	_request(p)
	while not tasks.is_empty() and tasks[-1][1]<76.*76.:
		_wake(tasks.pop_back()[0],true)
	_view(p)
	while not skyline.is_empty() and at_tile.distance_squared_to(skyline[-1].key)<=2:
		_display(skyline.pop_back())

func step(dt:float):
	if not loaded:return
	var p=w.g.player.position
	var tick=Time.get_ticks_usec()
	scarps.focus(p,w.g.fast)
	scarps.step()
	_view(p)
	_advance()
	_approach(dt)
	if margins:
		if p.z< -697. and p.x>3772.:margins.step(p,w.g.fast)
		elif not margins.active.is_empty():margins.stop()
	if estuaries:
		if p.x<341. and p.z>3761.:estuaries.step(p,w.g.fast)
		elif not estuaries.active.is_empty():estuaries.stop()
	if (p.x<3873. and p.z<3873.) or p.z<(-4298. if marches else -1228.) or p.x<(-4298. if ibera else -207.):
		if not live.is_empty() or not tasks.is_empty() or not floor_cover.tiles.is_empty() or views.flock.active>=0 or (uplands and not uplands.tiles.is_empty()) or (headlands and not headlands.tiles.is_empty()):_stop_local()
		return
	var shift=anchor.distance_squared_to(p)
	if shift>196. or detail_fast!=w.g.fast:
		anchor=p
		_request(p)
	var budget=4 if shift>102400. else 1
	while not tasks.is_empty():
		if budget<=0 and tasks[-1][1]>62.*62.:break
		_wake(tasks.pop_back()[0])
		budget-=1
	if p.z>=-1094. and p.x>=-71.:floor_cover.step(p,dt)
	elif not floor_cover.tiles.is_empty():floor_cover.stop()
	if uplands:
		if p.z< -951.:uplands.step(p,dt)
		elif not uplands.tiles.is_empty():uplands.stop()
	if headlands:
		if p.x<71. and p.z>4025.:headlands.step(p,dt)
		elif not headlands.tiles.is_empty():headlands.stop()
	coast.step(dt)
	views.step(fields,p,dt)
	last_tick_us=Time.get_ticks_usec()-tick
	worst_us=maxi(worst_us,last_tick_us)

func _stop_local():
	if floor_cover:floor_cover.stop()
	if uplands:uplands.stop()
	if margins:margins.stop()
	if headlands:headlands.stop()
	if estuaries:estuaries.stop()
	if views and views.flock:views.flock.stop()
	for key in live.keys():_evict(key)
	tasks.clear()
	anchor=Vector3.INF

func stop():
	_stop_local()
	if scarps:scarps.stop()
	for group in visible.values():_rest(group)
	skyline.clear()
	retire.clear()
	at_tile=Vector2i(-9913,-9999)
	last_frame=-1
