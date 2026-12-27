extends "res://scripts/east30_marches_tiles.gd"
# Southwestern coastal survey. Sea level is shared with the ocean while
# the two rivers and the mill lagoon follow their separate height field.
const GROUNDS=preload("res://scripts/east30_ibera_ground.gdshader")
const LOOKOUT=Vector3(-2104.,266.,4544.)
const ENTRANCE=Vector3(-3648.,-4.1154,6080.)
var coast
var terraces
var trails={}
var walks={}
var wrack=PackedFloat32Array()

func _init(_land):
	super("res://assets/east30_ibera/","ibera.land",Vector2(-4096.,4096.),Vector2(4096.,3072.),GROUNDS)
	root.name="IberaCoast"
	var packed=FileAccess.get_file_as_bytes(DIR+"trailmarks.land")
	var ink=packed.decompress(640*1152,FileAccess.COMPRESSION_DEFLATE)
	if ink.size()==640*1152:
		var marks=Image.create(896,1856,false,Image.FORMAT_R8)
		marks.blit_rect(Image.create_from_data(640,1152,false,Image.FORMAT_R8,ink),Rect2i(0,0,640,1152),Vector2i.ZERO)
		_strand(marks)
		if FileAccess.file_exists(DIR+"vine_marks.land"):
			var beds=FileAccess.get_file_as_bytes(DIR+"vine_marks.land").decompress(896*704,FileAccess.COMPRESSION_ZSTD)
			if beds.size()==896*704:
				var planted=Image.create_from_data(896,704,false,Image.FORMAT_R8,beds)
				marks.blit_rect(planted,Rect2i(0,0,896,704),Vector2i(0,1152))
		marks.generate_mipmaps()
		ground.set_shader_parameter("trails",ImageTexture.create_from_image(marks))
	trails=JSON.parse_string(FileAccess.get_file_as_string(DIR+"trails.land"))
	for list in trails.values():
		for i in list.size()-1:
			var a=list[i]
			var b=list[i+1]
			var start=Vector2(a[0],a[2])
			var end=Vector2(b[0],b[2])
			var width=Rect2(start,Vector2.ZERO).expand(end).grow(2.817)
			var segment=[start,end,a[1],b[1],a[3]+b[3]>.5]
			for x in range(floori(width.position.x*.125),floori(width.end.x*.125)+1):
				for z in range(floori(width.position.y*.125),floori(width.end.y*.125)+1):
					var key=Vector2i(x,z)
					if not walks.has(key):walks[key]=[]
					walks[key].append(segment)

func _strand(marks:Image):
	var archive=FileAccess.open(DIR+"wrack.land",FileAccess.READ)
	if not archive or archive.get_buffer(4).get_string_from_ascii()!="TIDE":return
	var count=archive.get_32()
	var n=archive.get_32()
	var m=archive.get_32()
	var mask=archive.get_buffer(n).decompress(256*256,FileAccess.COMPRESSION_DEFLATE)
	var rows=archive.get_buffer(m).decompress(40*count,FileAccess.COMPRESSION_DEFLATE)
	if mask.size()!=256*256 or rows.size()!=40*count:return
	marks.blit_rect(Image.create_from_data(256,256,false,Image.FORMAT_R8,mask),Rect2i(0,0,256,256),Vector2i(640,0))
	wrack=rows.to_float32_array()

func build(land):
	super.build(land)
	ground.set_shader_parameter("sand",land.ground.get_shader_parameter("sand"))
	bridge_art=preload("res://scripts/east30_ibera_bridges.gd").new(self)
	verges=preload("res://scripts/east30_marches_verge.gd").new(bridge_art.k,DIR+"verges.res")
	coast=preload("res://scripts/east30_ibera_cavern.gd").new(self)

func hillside(wood):
	if terraces or not bridge_art or not ResourceLoader.exists(DIR+"terraces.res"):return
	var source=preload("res://scripts/east30_ibera_trellis.gd").new(wood)
	var k=bridge_art.k
	k.mats["vine"]=source.material
	for i in 3:k.meshes[["vine0","vine1","bunch"][i]]=source.models[i]
	terraces=preload("res://scripts/east30_marches_verge.gd").new(k,DIR+"terraces.res")

func contact(land,p:Vector2,force:bool=false):
	super.contact(land,p,force)
	if coast:coast.contact(p,force)
	if terraces:terraces.contact(p,force)

func step(dt:float):
	var due=refresh<=dt
	super.step(dt)
	if coast and due:coast.mat.set_shader_parameter("rain",ground.get_shader_parameter("wetness"))

func stop():
	if coast:coast.stop()
	if terraces:terraces.stop()
	super.stop()

func trail_room(p:Vector2,r:float)->bool:
	var key=Vector2i(floori(p.x*.125),floori(p.y*.125))
	if not walks.has(key):return true
	for leg in walks[key]:
		var at=Geometry2D.get_closest_point_to_segment(p,leg[0],leg[1])
		if at.distance_squared_to(p)<r*r:return false
	return true

func deck(p:Vector3,floor_y:float)->float:
	var y=super.deck(p,floor_y)
	var key=Vector2i(floori(p.x*.125),floori(p.z*.125))
	if not walks.has(key):return y
	var q=Vector2(p.x,p.z)
	var nearest=.915*.915
	for leg in walks[key]:
		if not leg[4]:continue
		var at=Geometry2D.get_closest_point_to_segment(q,leg[0],leg[1])
		var d=at.distance_squared_to(q)
		if d>=nearest:continue
		var top=lerpf(leg[2],leg[3],at.distance_to(leg[0])/leg[0].distance_to(leg[1]))
		if p.y<top-1.76:continue
		nearest=d
		y=maxf(top,floor_y)
	return y
