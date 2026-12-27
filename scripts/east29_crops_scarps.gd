extends RefCounted
# The same rock is used for close traversal and the distant shoreline.
# A formation has one reusable collision resource. Uniform scaling keeps
# its silhouette and the climbing surface in agreement.
const DATA="res://assets/east29_fields/strata.land"
const ZONE=384.
const MODELS=[
	preload("res://assets/east29_fields/stratum_0.res"),
	preload("res://assets/east29_fields/stratum_1.res"),
	preload("res://assets/east29_fields/stratum_2.res"),
	preload("res://assets/east29_fields/stratum_3.res"),
	preload("res://assets/east29_fields/stratum_4.res"),
	preload("res://assets/east29_fields/stratum_5.res"),
	preload("res://assets/east29_fields/stratum_6.res"),
	preload("res://assets/east29_fields/stratum_7.res"),
	preload("res://assets/east29_fields/stratum_8.res")
]
var count=0
var tiles=0
var batches=0
var ridges=Node3D.new()
var colors=ShaderMaterial.new()
var wood
var groups={}
var pending=[]
var retiring=[]
var anchor=Vector2.INF
var coarse=false
var last_frame=-1
var active=0
var shells=0
var banks=preload("res://assets/east29_fields/lips.res")
var panels={}
var panel=40.
var surface={}
var contacts=[]
var last_contact=Vector2.INF
var last_panel=-1

class Shelf:
	var origin:Vector3
	var extents:Rect2
	var types={}
	var banks=[]
	var draws=[]
	var body:StaticBody3D
	var distance=.0

func _shelf(p:Vector3,r:Vector2)->Shelf:
	var key=Vector2i(floori(p.x/ZONE),floori(p.z/ZONE))
	var area=Rect2(Vector2(p.x,p.z)-r,r*2.)
	var shelf:Shelf=groups.get(key)
	if not shelf:
		shelf=Shelf.new()
		shelf.origin=Vector3((key.x+.5)*ZONE,.0,(key.y+.5)*ZONE)
		shelf.extents=area
		groups[key]=shelf
		tiles+=1
	else:shelf.extents=shelf.extents.merge(area)
	return shelf

func _init(w,g,parent:Node3D,canopy:Texture2D):
	ridges.name="EastRockFaces"
	parent.add_child(ridges)
	if not FileAccess.file_exists(DATA):return
	var a=FileAccess.open(DATA,FileAccess.READ)
	if a.get_buffer(4).get_string_from_ascii()!="ROCK" or a.get_32()!=1:return
	colors.shader=preload("res://scripts/east29_crops_stratum.gdshader")
	colors.set_shader_parameter("stone",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	colors.set_shader_parameter("detail",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
	colors.set_shader_parameter("mineral",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	colors.set_shader_parameter("vegetation",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	colors.set_shader_parameter("woodland",canopy)
	g.climate(colors)
	wood=w.trees
	_survey(a)
	var alpine=w.land.get("marches")
	if alpine:
		var f=FileAccess.open(alpine.DIR+"strata.land",FileAccess.READ)
		if f and f.get_buffer(4).get_string_from_ascii()=="ROCK" and f.get_32()==1:
			colors.set_shader_parameter("alpine_wood",alpine.shade)
			_survey(f)
	var coast=w.land.get("ibera")
	if coast and FileAccess.file_exists(coast.DIR+"strata.land"):
		var f=FileAccess.open(coast.DIR+"strata.land",FileAccess.READ)
		if f and f.get_buffer(4).get_string_from_ascii()=="ROCK" and f.get_32()==1:
			colors.set_shader_parameter("western_wood",coast.shade)
			_survey(f)
	panels=banks.get_meta("panels",{})
	panel=banks.get_meta("panel_width",40.)
	for row in banks.get_meta("fitted",[]):
		var box=row[1].get_aabb()
		var r=Vector3(box.position.abs()).max(box.end.abs())
		var shelf=_shelf(row[0],Vector2(r.x,r.z))
		shelf.banks.append(row)

func _survey(a:FileAccess):
	var total=a.get_32()
	count+=total
	for i in total:
		var where=Vector3(a.get_float(),a.get_float(),a.get_float())
		var rotation=a.get_float()
		var size=a.get_float()
		var kind=int(a.get_float())
		var seed=a.get_float()
		var shelf=_shelf(where,Vector2.ONE*36.*size)
		if not shelf.types.has(kind):shelf.types[kind]=[[],[]]
		var matrix=Transform3D(Basis(Vector3.UP,rotation).scaled(Vector3.ONE*size),where-shelf.origin)
		shelf.types[kind][0].append(matrix)
		shelf.types[kind][1].append(Color(seed,.0,.0,1.))
	a.close()

func _show(shelf:Shelf):
	if not shelf.draws.is_empty():return
	for kind in shelf.types:
		var details=shelf.types[kind]
		# The shader fades out each rock about its own origin. A shelf can
		# also contain distant peaks with a very different elevation.
		var lo:Vector3=details[0][0].origin
		var hi=lo
		for tr in details[0]:
			lo=lo.min(tr.origin)
			hi=hi.max(tr.origin)
		var clip=2318.+.5*lo.distance_to(hi)
		var node=wood.draw_field(MODELS[kind],details[0],shelf.origin,.0,clip,not coarse,ridges,details[1])
		node.material_override=colors
		node.lod_bias=.417 if coarse else .558
		node.visibility_range_end_margin=12.
		shelf.draws.append(node)
	for row in shelf.banks:
		var visual=MeshInstance3D.new()
		visual.position=row[0]
		visual.mesh=row[1]
		visual.material_override=colors
		visual.visibility_range_end=1767.+row[1].get_aabb().get_center().length()
		visual.visibility_range_end_margin=11.
		if coarse:visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ridges.add_child(visual)
		visual.set_instance_shader_parameter(&"panel_scale",.769)
		shelf.draws.append(visual)
	batches+=shelf.draws.size()
	active+=1

func _hide(shelf:Shelf):
	if shelf.draws.is_empty():return
	batches-=shelf.draws.size()
	active-=1
	for node in shelf.draws:node.queue_free()
	shelf.draws.clear()

func _solid(shelf:Shelf):
	if shelf.body:return
	var body=StaticBody3D.new()
	body.position=shelf.origin
	for kind in shelf.types:
		var hull=MODELS[kind].get_meta("hull")
		for tr in shelf.types[kind][0]:
			var owner=body.create_shape_owner(body)
			body.shape_owner_set_transform(owner,tr)
			body.shape_owner_add_shape(owner,hull)
			shells+=1
	if panels.is_empty():
		for row in shelf.banks:
			var owner=body.create_shape_owner(body)
			body.shape_owner_set_transform(owner,Transform3D(Basis.IDENTITY,row[0]-shelf.origin))
			body.shape_owner_add_shape(owner,row[1].create_trimesh_shape())
			shells+=1
	ridges.add_child(body)
	shelf.body=body

func _release(shelf:Shelf):
	if not shelf.body:return
	shells-=shelf.body.get_shape_owners().size()
	shelf.body.queue_free()
	shelf.body=null

func _panel(key:Vector2i):
	var data=panels[key]
	var raw=data[1].decompress(data[0],FileAccess.COMPRESSION_ZSTD)
	var collider=ConcavePolygonShape3D.new()
	collider.set_faces(raw.to_vector3_array())
	var body=StaticBody3D.new()
	body.position=Vector3(key.x*panel,.0,key.y*panel)
	body.shape_owner_add_shape(body.create_shape_owner(body),collider)
	ridges.add_child(body)
	surface[key]=body
	shells+=1

func _contact(xz:Vector2,force:bool):
	if not force and last_contact.distance_squared_to(xz)<13.*13.:return
	last_contact=xz
	var home=Vector2i((xz/panel).floor())
	contacts.clear()
	for key in surface.keys():
		var d=(Vector2(key)+Vector2.ONE*.5)*panel-xz
		if d.length_squared()>192.*192.:
			surface[key].queue_free()
			surface.erase(key)
			shells-=1
	for x in range(home.x-4,home.x+5):
		for z in range(home.y-4,home.y+5):
			var key=Vector2i(x,z)
			if not panels.has(key) or surface.has(key):continue
			var d=((Vector2(key)+Vector2.ONE*.5)*panel-xz).length_squared()
			if d<53.*53.:_panel(key)
			elif d<142.*142.:contacts.append([d,key])
	contacts.sort_custom(func(a,b):return a[0]>b[0])

func focus(p:Vector3,fast:bool,force:bool=false):
	var xz=Vector2(p.x,p.z)
	if not panels.is_empty():_contact(xz,force)
	if not force and coarse==fast and anchor.distance_squared_to(xz)<88.*88.:return
	anchor=xz
	var switched=coarse!=fast
	coarse=fast
	pending.clear()
	retiring.clear()
	var reach=1535. if fast else 2461.
	for key in groups:
		var shelf:Shelf=groups[key]
		if switched:
			for draw in shelf.draws:
				draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if fast else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if draw is MultiMeshInstance3D:draw.lod_bias=.417 if fast else .558
		var d=xz.distance_squared_to(xz.clamp(shelf.extents.position,shelf.extents.end))
		shelf.distance=d
		# Even at the edge of this 88 m update interval there is a
		# solid margin around every outcrop ahead of the motorcycle.
		if d<182.*182.:
			_solid(shelf)
			_show(shelf)
		elif d>266.*266.:_release(shelf)
		if d<reach*reach:
			if shelf.draws.is_empty():pending.append(shelf)
		elif d>(reach+241.)*(reach+241.) and not shelf.draws.is_empty():retiring.append(shelf)
	pending.sort_custom(func(a,b):return a.distance>b.distance)

func step():
	if not contacts.is_empty() and last_panel!=Engine.get_process_frames():
		last_panel=Engine.get_process_frames()
		_panel(contacts.pop_back()[1])
	if pending.is_empty() and retiring.is_empty():return
	var frame=Engine.get_process_frames()
	if frame==last_frame:return
	last_frame=frame
	var start=Time.get_ticks_usec()
	for j in 5:
		if not pending.is_empty():_show(pending.pop_back())
		if not retiring.is_empty():_hide(retiring.pop_back())
		if Time.get_ticks_usec()-start>363:break

func stop():
	for key in surface:
		surface[key].queue_free()
		shells-=1
	surface.clear()
	contacts.clear()
	last_contact=Vector2.INF
	last_panel=-1
	pending.clear()
	retiring.clear()
	for shelf in groups.values():
		_release(shelf)
		_hide(shelf)
	anchor=Vector2.INF
	last_frame=-1
