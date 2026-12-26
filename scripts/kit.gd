extends RefCounted
# Static architecture and props share meshes. Draw calls are grouped by surface and district.
var root: Node3D
var batches = {}
var mats = {}
var meshes = {}
var frame = Transform3D.IDENTITY
var bodies = {}
var font: SystemFont
var region = 0
var crate_mesh

const A = "res://assets/"

func _init(parent):
	root = parent
	font = SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC","Hiragino Sans GB","Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","DengXian"])
	font.font_weight = 800
	meshes.box = BoxMesh.new()
	for n in ["round","pipe","cone"]:
		var m = CylinderMesh.new()
		m.height = 1
		m.top_radius = 0.025 if n == "cone" else 0.5
		m.bottom_radius = 0.5
		m.radial_segments = 20 if n == "round" else 8
		m.rings = 1
		meshes[n] = m
	var s = SphereMesh.new()
	s.radial_segments = 14
	s.rings = 7
	s.height = 1
	s.radius = 0.5
	meshes.ball = s
	mat("base")
	mat("steel", "", 1, 0.62, 0.41)
	mat("glass","",1,0.56,0.21)
	mat("road","road_damaged_2",6)
	mat("tar","worn_asphalt",6)
	mat("walk","concrete_pavement_02",4)
	mat("wall","cracked_concrete_wall",5)
	mat("brick","red_bricks_04",4)
	mat("tiles","concrete_tile_facade",6)
	mat("rust","rusty_metal_02",3,0.37,0.65)
	mat("stucco","plastered_wall_03",5)
	mat("wood","wood_table_001",2.5)
	mat("glow")
	mats.glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.glow.emission_enabled = true
	mats.glow.emission = Color(0.12,0.06,0.02)
	mats.glow.emission_energy_multiplier = 1.7
	mat("lit")
	mats.lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func mat(key,tex="",tile=1.0,metal=0.0,rough=0.82):
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.metallic = metal
	m.roughness = rough
	if tex != "":
		m.albedo_texture = load(A+tex+"_Diffuse.jpg")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / tile
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key in ["road","tar","walk"]:
			m.normal_enabled = true
			m.normal_texture = load(A+tex+"_nor_gl.jpg")
			m.normal_scale = 1.0
	mats[key] = m
	return m

func uniform(c,metal=0.0,rough=0.7,energy=0.0,transparent=false):
	var tag = str(c,metal,rough,energy,transparent)
	if mats.has(tag):return mats[tag]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.metallic = metal
	m.roughness = rough
	if energy > 0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = energy
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats[tag] = m
	return m

func part(parent,pos,size,material,kind="box",rot=Vector3.ZERO):
	var node = MeshInstance3D.new()
	node.mesh = meshes[kind]
	if material is Material:node.material_override = material
	else:node.material_override = uniform(material)
	node.transform = Transform3D(Basis.from_euler(rot).scaled_local(size),pos)
	parent.add_child(node)
	return node

func at(pos=Vector3.ZERO,yaw=0.0):
	frame = Transform3D(Basis(Vector3.UP,yaw),pos)

func b(pos,size,col,material="base",kind="box",rot=Vector3.ZERO):
	var key = material+":"+kind
	if not batches.has(key):batches[key] = []
	batches[key].append([frame * Transform3D(Basis.from_euler(rot).scaled_local(size),pos),Color(col)])

func flush():
	for key in batches:
		var parts = key.split(":")
		var data = batches[key]
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[parts[1]]
		mm.instance_count = data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_color(i,data[i][1])
		var n = MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mats[parts[0]]
		if parts[0] in ["lit","glow","glass","puddle"]:n.cast_shadow = 0
		root.add_child(n)
	batches.clear()
	at()

func solid(pos,size,parent=null,rot=Vector3.ZERO):
	var main = parent
	if parent==null:
		if not bodies.has(region):
			bodies[region] = StaticBody3D.new()
			root.add_child(bodies[region])
		main = bodies[region]
	var node = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.transform = (frame if parent==null else Transform3D.IDENTITY) * Transform3D(Basis.from_euler(rot),pos)
	main.add_child(node)
	return node

# A solid inner core avoids false occlusion around windows and door jambs.
func occlude(pos,size,rot=Vector3.ZERO):
	if DisplayServer.get_name()=="headless":return
	var volume=BoxOccluder3D.new()
	volume.size=size
	var n=OccluderInstance3D.new()
	n.occluder=volume
	n.transform=frame*Transform3D(Basis.from_euler(rot),pos)
	root.add_child(n)

func label3(txt,p,px,col="ffeed0",angle=0.0,light=true):
	var l = Label3D.new()
	l.font = font
	l.font_size = 76
	l.visibility_range_end=139.
	l.text = txt
	l.pixel_size = px/76.0
	l.outline_size = 0
	l.modulate = Color(col)
	l.shaded = not light
	l.double_sided = false
	l.transform = frame * Transform3D(Basis(Vector3.UP,angle),p)
	root.add_child(l)
	return l

func lamp(pos,col,energy,r):
	var l = OmniLight3D.new()
	l.position = frame * pos
	l.light_color = Color(col)
	l.light_energy = energy
	l.omni_range = r
	l.distance_fade_enabled = true
	l.distance_fade_begin = 48
	l.distance_fade_length = 18
	root.add_child(l)
	return l


var scenes={}
func model(n,p,ang=0.0,sz=Vector3.ONE,limit=76.0,parent=null):
	if not scenes.has(n):
		var asset="models/"+n
		if n.begins_with("@"):asset="north/"+n.substr(1)
		if n.begins_with("+"):asset="settlement/"+n.substr(1)
		if n.begins_with("~"):asset="locals/"+n.substr(1)
		scenes[n]=load(A+asset+".glb")
	var m=scenes[n].instantiate()
	(parent if parent else root).add_child(m)
	var tr=Transform3D(Basis(Vector3.UP,ang).scaled_local(sz),p)
	m.transform=(frame*tr if not parent else tr)
	if limit>0:
		for part_node in m.find_children("*","MeshInstance3D",true,false):
			part_node.visibility_range_end=limit
			part_node.visibility_range_end_margin=6.0
	return m

func front_mats():
	for i in [1,2,4,7,10]:
		var n="front"+str(i)
		var m=mat(n)
		var src=A+"Facade%03d_1K-JPG_"%i
		m.albedo_texture=load(src+"Color.jpg")
		m.normal_enabled=true
		m.normal_texture=load(src+"NormalGL.jpg")
		m.uv1_scale=Vector3(2.1,1.27,1) if i in [1,2,4] else Vector3.ONE
		m.normal_scale=1.3
		m.roughness=.59
		m.metallic=.14
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
