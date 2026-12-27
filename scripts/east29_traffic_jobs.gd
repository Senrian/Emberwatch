extends RefCounted
# Each job stays with its vehicle for the full loop. Selection is independent
# of camera distance, save/load, and the order a road enters the active set.
enum { NONE, SCHOOL, CAB, MAIL, SPRINKLER, TAKEAWAY, COMMUTER, FLOWERS, FRUIT, TEA, FISH, GRAIN, COLD }
const NAMES=["","澄湾驾校","澄湾出租","城乡邮路","清洁街道","同兴送餐","买菜小电驴","花店送货","金柑岭果农","青岚茶农","海沧冰鲜","稻作社","海岛冷链"]
const HUES=["","f5f3ea","3b9b8c","176647","eeeee5","","","","","","","","ecf0ec"]
const VAN=[MAIL,SPRINKLER,COLD]
const CART=[FRUIT,TEA,FISH,GRAIN]

static func city_sedan(id:int,express:bool,limit:float)->int:
	var key=posmod((id*157+37)^(id>>2),37)
	if key<5:return CAB
	if key<8:return MAIL
	if not express and limit<12.:
		if key<10:return SCHOOL
		if key==18:return SPRINKLER
	return NONE

static func country_sedan(id:int,line:int)->int:
	var key=posmod((id*53+21)^(id>>2),17)
	if key<=1:return MAIL
	if key==7:return CAB
	if line in [103,104,107] and key in [2,9,10]:return COLD
	return NONE

static func scooter(id:int,line:int)->int:
	var key=posmod((id*31+4)^(id>>3),7)
	if line==104:return FLOWERS if key<2 else COMMUTER
	if key==3:return FLOWERS
	if key<3:return COMMUTER
	return TAKEAWAY

static func trike(id:int,line:int)->int:
	if line==101:return TEA
	if line==102:return GRAIN
	if line==103:return FRUIT if id%3 else FISH
	if line==105:return TEA if id%2 else GRAIN
	if line==106:return TEA
	if line==107:return FISH
	return [FRUIT,FISH,TEA,FRUIT,GRAIN][posmod((id*13)^(id>>1),5)]

static func body_key(job:int)->String:
	match job:
		COMMUTER,FLOWERS:return "light"
		SPRINKLER:return "wash"
		MAIL,COLD:return "van"
	return ""

static func load_key(job:int)->String:
	match job:
		SCHOOL:return "student"
		CAB:return "cab"
		COMMUTER:return "grocery"
		FLOWERS:return "florist"
		TEA:return "tea"
		FRUIT:return "citrus"
		FISH:return "seafood"
		GRAIN:return "harvest"
		COLD:return "cooling"
	return ""

static func wear(job:int,view,parent):
	# Labels are created once when the detail model first enters its pool.
	# For curved or sloped signs the local angle follows the sign bracket.
	var meter
	for s in [-1.,1.]:
		var yaw=s*PI*.5
		var rear=PI if s<.0 else .0
		match job:
			SCHOOL,CAB:
				var school=job==SCHOOL
				var sign="教  练  车" if school else "出  租"
				var p=Vector3(.0,1.677,-.019+s*.108) if school else Vector3(.0,1.652,-.243+s*.108)
				var label=view.label(parent,sign,p,rear,.119 if school else .098,"142733" if school else "17564e",29.)
				label.rotation.x=-.352 if school else -.44
				view.label(parent,"澄湾驾校" if school else "澄湾出租",Vector3(.908*s,.565 if school else .603,-.287),yaw,.137 if school else .112,"20394c" if school else "12554c",24.)
				view.label(parent,"教  练" if school else "扬手即停",Vector3(.912*s,.602 if school else .639,.567),yaw,.125 if school else .097,"20394c" if school else "145f53",24.)
				if not school and s>0.:meter=view.label(parent,"空车",Vector3(.589,1.014,-1.127),PI,.067,"beff81",15.)
			MAIL,COLD:
				var mail=job==MAIL
				var ink="fde190" if mail else "176387"
				view.label(parent,"澄 湾 邮 政" if mail else "海 岛 冷 链",Vector3(.91*s,1.791,.667),yaw,.234,ink,36.)
				view.label(parent,"城乡投递    信件 · 包裹" if mail else "渔火埠   鲜鱼直送",Vector3(.913*s,1.545,.681),yaw,.083,ink,24.)
				view.label(parent,"邮 件" if mail else "冷 藏",Vector3(.861*s,.946,-1.525),yaw,.098,ink,16.)
				view.label(parent,"邮 路" if mail else "鲜 送",Vector3(.509*s,1.887,2.309),.0,.144,ink,22.)
			SPRINKLER:
				view.label(parent,"澄 湾 环 卫",Vector3(.851*s,1.347,.664),yaw,.153,"f8f7e8",29.)
				view.label(parent,"洒 水",Vector3(.866*s,.946,-1.523),yaw,.103,"1e6b93",18.)
				if s>0.:view.label(parent,"注意避让",Vector3(.0,1.643,1.838),.0,.085,"225869",19.)
			TAKEAWAY:
				if s>0.:view.label(parent,"同 兴 速 送",Vector3(.0,.991,1.012),.0,.067,"273449",17.)
			FRUIT,TEA,GRAIN,FISH:
				var label={FRUIT:"金 柑 岭",TEA:"青 岚 茶",GRAIN:"千 顷 稻",FISH:"海 沧 鲜"}
				view.label(parent,label[job],Vector3(.661*s,1.063,.429),yaw,.067,"feeec6",14.)
				if s>0.:view.label(parent,label[job],Vector3(.0,1.057,1.468),.0,.074,"ffe7b5",15.)
	return meter

static func spray_mesh():
	# One indexed mesh serves both fan nozzles. Vertex angles never change,
	# so no particle nodes or per-frame uploads are needed.
	var vertices=PackedVector3Array()
	var indices=PackedInt32Array()
	for s in [-1.,1.]:
		for drop in 274:
			var first=vertices.size()
			for corner in 4:vertices.append(Vector3(s,float(drop),float(corner)))
			for i in [0,1,2,0,2,3]:indices.append(first+i)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/east29_traffic_spray.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh

static func nozzles(view,parent):
	if not view.sprinkler:view.sprinkler=spray_mesh()
	var node=MeshInstance3D.new()
	node.name="双侧雾帘"
	node.mesh=view.sprinkler
	node.custom_aabb=AABB(Vector3(-2.94,-.071,2.197),Vector3(5.88,1.17,3.719))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible=false
	parent.add_child(node)
	return node
