extends RefCounted
# Coordinates are in the supplied parent's local space. A lot is static.
# Its street is +Z. Rotate by yaw around UP. Use remove_lot() when moving
# or replacing it so the grouped skyline is updated alongside the solid.
const DATA=preload("res://scripts/east29_structures_data.gd")
const FINISH=preload("res://scripts/east29_structures_surface.gdshader")
const WINDOW=preload("res://scripts/east29_structures_clear.gdshader")
const STREET_DETAILS=preload("res://scripts/east29_structures_patina.gd")
const DIR="res://assets/east29_buildings/"
const NAMES={
	"slab":["柳湾新村","东溪里","桥西家园","永和里"],
	"highrise":["晴川公馆","白鹭名苑","滨水华庭","锦澜苑"],
	"office":["澜桥科创中心","东湾商务中心","汀兰大厦","明湖商务楼"],
	"school":["青禾实验学校","汀桥中学","苇湾小学","西浦中学"],
	"clinic":["竹桥社区卫生服务中心","南浦街道卫生院","东湖社区卫生站","莲溪卫生院"],
	"mart":["巷口便利店","果木邻里超市","桥东生活超市","晨街生鲜"],
	"garage":["桥北汽车维修","海棠汽修","联顺轮胎快修","湾里汽车养护"],
	"noodle":["街坊面馆","吴记生煎","老巷汤面","河湾馄饨铺","芦汀小笼包"],
	"shop":["南街杂货铺","轻舟文具","溪桥日用百货","巷里五金"],
	"farm":["禾场人家","浦东头","竹桥农居"],
	"courtyard":["石埠里","东桥小院","青瓦里"],
	"home":["柳荫小院","白鹭人家","月河小院"],
	"arcade":["海风冰室","南湾茶档","椰香糖水铺","灯塔咖啡","西港杂货"],
	"estate_gate":["晴川公馆","白鹭名苑","滨水华庭","锦澜苑"],
	"garage_ramp":["地下车库入口"]
}
const SKY_RANGE={"office":2670.,"highrise":2590.,"slab":1610.,"school":1170.,"clinic":1220.,"arcade":1010.}
const MID_RANGE={"office":455.,"highrise":411.,"slab":316.,"school":291.,"clinic":288.,"arcade":263.}
const AREA=448.
var space=Node3D.new()
var skin=ShaderMaterial.new()
var glass=ShaderMaterial.new()
var font
var meshes={}
var boxes={}
var groups={}
var dirty={}
var records={}
var next_id=0
var closed=false
var waiting=false
var light=-1.
var street_details

func _init(g,parent:Node3D):
	space.name="EastArchitecture"
	parent.add_child(space)
	skin.shader=FINISH
	if "k" in g and g.k:
		skin.set_shader_parameter("stucco",g.k.mats.stucco.albedo_texture)
		skin.set_shader_parameter("wood",g.k.mats.wood.albedo_texture)
		skin.set_shader_parameter("steel",g.k.mats.rust.albedo_texture)
		font=g.k.font
	else:
		skin.set_shader_parameter("stucco",load("res://assets/plastered_wall_03_Diffuse.jpg"))
		skin.set_shader_parameter("wood",load("res://assets/wood_table_001_Diffuse.jpg"))
		skin.set_shader_parameter("steel",load("res://assets/rusty_metal_02_Diffuse.jpg"))
		font=SystemFont.new()
		font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","PingFang SC","Noto Sans SC","DengXian"])
		font.font_weight=800
	glass.shader=WINDOW
	glass.set_shader_parameter("dust",skin.get_shader_parameter("steel"))
	if "k" in g and g.k and g.k.mats.has("wall") and g.k.mats.has("brick"):
		skin.set_shader_parameter("masonry",g.k.mats.wall.albedo_texture)
		skin.set_shader_parameter("brickwork",g.k.mats.brick.albedo_texture)
	else:
		skin.set_shader_parameter("masonry",load("res://assets/cracked_concrete_wall_Diffuse.jpg"))
		skin.set_shader_parameter("brickwork",load("res://assets/red_bricks_04_Diffuse.jpg"))
	# Keep first shader setup out of the drive-by attachment callback.
	if has_method("stream_at"):
		street_details=STREET_DETAILS.new(skin,.0,true)

func _reflection_profile(region:float):
	skin.set_shader_parameter("reflection_region",region)
	glass.set_shader_parameter("reflection_region",region)

func _data():
	return DATA

func _names()->Dictionary:
	return NAMES

func _sector_size()->float:
	return AREA

func _far_range(kind:String)->float:
	return SKY_RANGE.get(kind,778.)

func _mid_range(kind:String)->float:
	return MID_RANGE.get(kind,207.)

func _near_range(kind:String)->float:
	return 98. if kind in ["highrise","office","school"] else 76.

func spec(kind:String,variant:int=-1)->Dictionary:
	var result=_data().SITES.get(kind,{}).duplicate()
	# A planner can request the conservative envelope before selecting a
	# design, then ask for its particular roof height after placement.
	if variant>=0 and kind in ["slab","highrise","office","farm","courtyard","home"]:
		var model=_prefix(kind,variant)
		if _data().PROFILES.has(model):result.height=_data().PROFILES[model].height
	return result

func default_name(kind:String,variant:int=0)->String:
	var pool=_names().get(kind,[])
	return "" if pool.is_empty() else pool[posmod(variant,pool.size())]

func _prefix(kind:String,variant:int)->String:
	var model=0
	if kind=="arcade":
		model=posmod(variant,3)
	elif kind in ["slab","highrise","office","farm","courtyard","home"]:
		# Direct indices from 0 are useful for authored streets. The
		# planner also supplies a coordinate-derived seed. Mix its high
		# bits first so even-numbered plots can use every silhouette.
		model=variant
		var count=3 if kind in ["farm","home","courtyard"] else 4
		if variant<0 or variant>=count:
			var n=(variant ^ (variant >> 5))*1597334677
			model=posmod(n ^ (n >> 15),count)
	return kind if model==0 else kind+"_v"+str(model)

func _mesh(key:String):
	if not meshes.has(key):
		meshes[key]=load(DIR+key+".res")
	return meshes[key]

func _detail(node,key,limit,near):
	var mesh=_mesh(key)
	var item=MeshInstance3D.new()
	item.name="Near" if near else "Facade"
	item.mesh=mesh
	for i in mesh.get_surface_count():
		item.set_surface_override_material(i,glass if mesh.surface_get_name(i)=="clear" else skin)
	item.visibility_range_end=limit
	item.visibility_range_end_margin=6. if near else 16.
	if near:
		item.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(item)
	if near and _data()==DATA:
		var prefix=STREET_DETAILS.resolve(key)
		if not prefix.is_empty():
			if street_details==null:
				street_details=STREET_DETAILS.new(skin,light)
			street_details.mount(item,prefix)

func _physical(node,kind,prefix):
	var solids=_data().BOXES[kind]
	var profile=_data().PROFILES.get(prefix,{})
	if not profile.is_empty() and not profile.body.is_empty():solids=profile.body
	for pair in solids:
		var size=pair[1]
		if not boxes.has(size):
			var box=BoxShape3D.new()
			box.size=size
			boxes[size]=box
		var shape=CollisionShape3D.new()
		shape.shape=boxes[size]
		shape.position=pair[0]
		node.add_child(shape)

func _caption(node,info,text):
	if info.sign_width<=0. or text.is_empty():return
	var sign=Label3D.new()
	sign.name="ShopName"
	sign.text=text
	sign.font=font
	sign.font_size=84
	# Wide fascia panels continue behind the arches. Keep the actual
	# lettering between the columns for the approach from the road.
	var kind=node.get_meta("east_kind","")
	var span=info.sign_width
	if kind=="arcade":span=minf(span,4.173)
	if kind=="church":span=minf(span,3.392)
	sign.pixel_size=minf(info.letter_height,span/maxi(1,text.length()))/84.
	sign.outline_size=0
	sign.position=info.sign
	sign.double_sided=false
	sign.modulate=Color("ffedcb")
	sign.visibility_range_end=127.
	sign.visibility_range_end_margin=7.
	sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(sign)
	# Two layers at different depths keep the illuminated lettering off
	# the metal face. Only the text itself is visible beyond the block.
	if kind in ["mart","shop","garage","noodle","arcade","clinic","warehouse"]:
		var backing=Label3D.new()
		backing.name="LetterBacking"
		backing.text=text
		backing.font=font
		backing.font_size=84
		backing.pixel_size=sign.pixel_size
		backing.outline_size=0
		backing.position=info.sign+Vector3(.011,-.024,-.022)
		backing.modulate=Color("271f1a")
		backing.shaded=true
		backing.double_sided=false
		backing.visibility_range_end=31.
		backing.visibility_range_end_margin=3.
		backing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(backing)
	if kind in ["mart","shop","noodle","arcade","clinic"]:_counter_card(node,kind)

func _counter_card(node,kind):
	var cards={
		"mart":[16.14,4.243,1.532,"鲜奶到店"],
		"shop":[11.29,3.955,1.321,"日用百货"],
		"noodle":[11.24,3.492,1.311,"汤面现做"],
		"arcade":[11.66,3.968,1.338,"今日茶点"],
		"clinic":[25.597,6.596,1.842,"门诊登记"]
	}
	var data=cards[kind]
	var z=data[1]
	_plate(node,Vector3(data[2]+.575,1.719,z+.207),"欢迎光临" if kind!="clinic" else "门诊入口",.042,7.2,"fff0d7")
	if kind!="clinic":
		_plate(node,Vector3(data[0]*.35,2.006,z+.152),data[3],.107,12.,"ffefd2")

func _plate(node,p:Vector3,string:String,height:float,limit:float,colour:String):
	var label=Label3D.new()
	label.text=string
	label.font=font
	label.font_size=62
	label.pixel_size=height/62.
	label.position=p
	label.modulate=Color(colour)
	label.shaded=true
	label.double_sided=false
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.outline_size=0
	label.visibility_range_end=limit
	label.visibility_range_end_margin=4.
	node.add_child(label)

func _house_text(node,kind,variant,shop_name):
	var face=1.684 if kind=="farm" else 1.798
	var title=shop_name if not shop_name.is_empty() else default_name(kind,variant)
	_plate(node,Vector3(0,3.024,face+.297),title,minf(.187,1.522/maxi(1,title.length())),35.,"f5d787")
	_plate(node,Vector3(-3.166,2.051,face+.211),str(11+posmod(variant*7,86))+"号",.183,23.,"efece1")
	if kind=="home":
		_plate(node,Vector3(1.862,1.612,face+.196),"一\n院\n春\n风\n留\n客\n坐",.173,20.,"f9cc70")
		_plate(node,Vector3(-1.862,1.612,face+.196),"半\n壶\n清\n茗\n待\n君\n归",.173,20.,"f9cc70")

func _home_fixtures(node):
	# Door coordinates are relative to the hinge, so a rotation about Y
	# opens inwards. The property controller owns the moving collision.
	var leaves=[]
	for side in [-1.,1.]:
		var door=MeshInstance3D.new()
		door.name="LeftLeaf" if side<0 else "RightLeaf"
		door.position=Vector3(side*1.249,1.444,1.769)
		door.rotation.y=-side*PI*.5
		door.mesh=_mesh("home_left" if side<0 else "home_right")
		door.material_override=skin
		door.visibility_range_end=100.
		door.visibility_range_end_margin=6.
		node.add_child(door)
		leaves.append(door)
	node.set_meta("door_leaves",leaves)
	var pendants=[]
	var origins=[Vector3(.381,2.271,-3.617),Vector3(-4.701,2.453,-3.684),Vector3(4.928,2.418,-4.827)]
	for i in 3:
		var lamp=MeshInstance3D.new()
		lamp.name=["HallPendant","BedPendant","KitchenPendant"][i]
		lamp.position=origins[i]
		if i>0:lamp.scale=Vector3(.69543,1.,.69543)
		lamp.mesh=_mesh("home_shade")
		lamp.visibility_range_end=77.
		lamp.visibility_range_end_margin=6.
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Each shade owns its warm light. No material state leaks to
		# another room or another property when a switch is pressed.
		var diffuser=StandardMaterial3D.new()
		diffuser.albedo_color=Color("dbc9a9")
		diffuser.roughness=.716
		diffuser.emission_enabled=true
		diffuser.emission=Color("ffdfab")
		diffuser.emission_energy_multiplier=1.444
		lamp.material_override=diffuser
		node.add_child(lamp)
		pendants.append(lamp)
	node.set_meta("pendants",pendants)

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	if closed or not _data().BOXES.has(kind):return null
	var tr=Transform3D(Basis(Vector3.UP,yaw),center)
	var id=_register(kind,tr,variant)
	var node=StaticBody3D.new()
	node.name=kind+"_"+str(id)
	node.transform=tr
	node.set_meta("east_lot",id)
	node.set_meta("east_kind",kind)
	node.set_meta("east_variant",variant)
	space.add_child(node)
	records[id].node=node
	var prefix=_prefix(kind,variant)
	_physical(node,kind,prefix)
	_detail(node,prefix+"_mid",_mid_range(kind),false)
	_detail(node,prefix+"_near",_near_range(kind),true)
	_caption(node,_data().SITES[kind],shop_name if not shop_name.is_empty() else default_name(kind,variant))
	if kind in ["home","farm","courtyard"]:_house_text(node,kind,variant,shop_name)
	if kind=="home":_home_fixtures(node)
	return node

func skyline(kind:String,center:Vector3,yaw:float=0.,variant:int=0)->int:
	if closed or not _data().BOXES.has(kind):return -1
	return _register(kind,Transform3D(Basis(Vector3.UP,yaw),center),variant)

func _register(kind,tr,variant,prefix_override:String=""):
	next_id+=1
	var at=tr.origin
	var width=_sector_size()
	var sector=Vector2i(floori(at.x/width),floori(at.z/width))
	var prefix=prefix_override if not prefix_override.is_empty() else _prefix(kind,variant)
	var key=prefix+"_"+str(sector.x)+"_"+str(sector.y)
	if not groups.has(key):
		groups[key]={"kind":kind,"prefix":prefix,"items":{},"node":null,"center":Vector3((sector.x+.5)*width,0.,(sector.y+.5)*width)}
	groups[key].items[next_id]=tr
	records[next_id]={"key":key,"node":null,"variation":variant}
	_dirty(key)
	return next_id

func _dirty(key):
	dirty[key]=true
	if waiting:return
	waiting=true
	flush.call_deferred()

func flush():
	if closed or not is_instance_valid(space):return
	waiting=false
	for key in dirty:
		var group=groups[key]
		var count=group.items.size()
		var piece=group.node
		if count==0:
			if is_instance_valid(piece):piece.queue_free()
			groups.erase(key)
			continue
		if not is_instance_valid(piece):
			piece=MultiMeshInstance3D.new()
			piece.name=key
			piece.material_override=skin
			piece.visibility_range_end=_far_range(group.kind)
			piece.visibility_range_end_margin=41.
			piece.position=group.center
			space.add_child(piece)
			group.node=piece
		var mm=MultiMesh.new()
		mm.mesh=_mesh(group.prefix+"_far")
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.instance_count=count
		var i=0
		var box=mm.mesh.get_aabb()
		var bounds=AABB()
		for id in group.items:
			var tr=group.items[id]
			tr.origin-=group.center
			mm.set_instance_transform(i,tr)
			var here=tr*box
			bounds=here if i==0 else bounds.merge(here)
			i+=1
		mm.custom_aabb=bounds
		piece.multimesh=mm
	dirty.clear()

func remove_lot(lot):
	if closed:return
	var id=lot if typeof(lot)==TYPE_INT else -1
	if lot is Node3D and is_instance_valid(lot):id=lot.get_meta("east_lot",-1)
	if not records.has(id):return
	var record=records[id]
	if is_instance_valid(record.node):
		if lot is Node3D and record.node!=lot:return
		record.node.queue_free()
	groups[record.key].items.erase(id)
	records.erase(id)
	_dirty(record.key)

func step(_dt:float,day:float):
	if closed:return
	if street_details!=null and not street_details.loading.is_empty():street_details.pump()
	var d=clampf(1.-day,0.,1.)
	if absf(d-light)>.006:
		light=d
		skin.set_shader_parameter("dark",d)
		glass.set_shader_parameter("dark",d)
		if street_details!=null:street_details.update(d)

func unload():
	if closed:return
	closed=true
	records.clear()
	groups.clear()
	dirty.clear()
	boxes.clear()
	meshes.clear()
	if is_instance_valid(space):space.queue_free()
	skin=null
	glass=null
	if street_details!=null:street_details.close()
	street_details=null
	font=null
