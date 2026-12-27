extends "res://scripts/east30_alpine_kit.gd"

# West coast. Every doorway faces local +Z. A lighthouse has an additional,
# walkable gallery; ladder_spot and deck_spot are safe capsule destinations.
const ISLES=preload("res://scripts/east30_isle_kit_data.gd")
const GLAZE=preload("res://scripts/east30_isle_kit_finish.gdshader")
const COAST_PATH="res://assets/east30_isle_kit/"
const COAST_NAMES={
	"casa":["白帆小筑","橘树人家","海风窗台"],
	"azulejo":["蓝瓷巷","珊瑚家","帆影楼","薄荷公寓"],
	"tasca":["小港鲜鱼馆","石拱酒馆"],
	"moinho":["水车面坊","白鹭磨坊"],
	"bodega":["日照葡萄庄","石墙酒庄"],
	"farol":["风角灯塔","海岬灯塔"],
	"capela":["花窗礼拜堂","晨钟小教堂"]
}
var complete:Dictionary={}
var beacons:Array[SpotLight3D]=[]
var bearing:=0.

func _init(g,parent:Node3D):
	super(g,parent)
	_reflection_profile(2.)
	space.name="WestIslandTowns"
	coat.shader=GLAZE
	for slot in ["wood","stucco","steel","masonry"]:
		coat.set_shader_parameter(slot,skin.get_shader_parameter(slot))

func _data():
	return ISLES

func _names()->Dictionary:
	return COAST_NAMES

func _prefix(kind:String,variant:int)->String:
	var n=posmod(variant,ISLES.DESIGNS.get(kind,1))
	return kind if n==0 else kind+"_v"+str(n)

func _mesh(key:String):
	if not meshes.has(key):meshes[key]=load(COAST_PATH+key+".res")
	return meshes[key]

func _far_range(kind:String)->float:
	return {"farol":2972.,"capela":1874.,"bodega":1484.,"azulejo":1331.}.get(kind,1172.)

func _mid_range(kind:String)->float:
	return {"farol":586.,"moinho":407.,"capela":442.}.get(kind,284.)

func _near_range(kind:String)->float:
	return 119. if kind in ["farol","capela","moinho"] else 88.

func _ready_plot(kind:String)->bool:
	if complete.has(kind):return true
	if not ISLES.BOXES.has(kind) or not ISLES.DESIGNS.has(kind):return false
	for n in ISLES.DESIGNS[kind]:
		var key=COAST_PATH+_prefix(kind,n)
		for part in ["_far","_mid","_near"]:
			if not ResourceLoader.exists(key+part+".res"):return false
	complete[kind]=true
	return true

func spec(kind:String,_variant:int=-1)->Dictionary:
	if not _ready_plot(kind):return {}
	var info=ISLES.SITES[kind].duplicate()
	info.merge(ISLES.INTERIOR.get(kind,{}))
	info.designs=ISLES.DESIGNS[kind]
	return info

func _detail(node,key,limit,near):
	super(node,key,limit,near)
	if near:return
	var item=node.get_child(-1) as MeshInstance3D
	for i in item.mesh.get_surface_count():
		if item.mesh.surface_get_name(i)=="craft":item.set_surface_override_material(i,coat)

func skyline(kind:String,center:Vector3,yaw:float=0.,variant:int=0)->int:
	if not _ready_plot(kind):return -1
	return super(kind,center,yaw,variant)

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	if closed or not _ready_plot(kind):return null
	var lot=super(kind,center,yaw,variant,shop_name)
	if not lot:return null
	match kind:
		"casa":
			_lamp(lot,Vector3(0,2.461,-.431),"ffd7a6",2.415,8.214)
		"azulejo":
			_lamp(lot,Vector3(.0,2.512,-.372),"ffcf92",1.872,6.791)
		"tasca":
			_plate(lot,Vector3(-2.209,1.178,6.364),"小港鱼鲜",.131,16.,"fff4d6")
			_plate(lot,Vector3(-2.209,.908,6.364),"盐烤沙丁鱼",.096,12.,"ffebbf")
			_plate(lot,Vector3(-2.209,.729,6.364),"青柠  橄榄  海盐",.068,11.,"fff3d3")
			_plate(lot,Vector3(3.531,3.279,-5.223),"清 晨 到 港   当 日 鲜 鱼",.241,22.,"ffddab")
			_lamp(lot,Vector3(2.519,2.674,-.376),"ffcb95",2.687,8.427)
			_lamp(lot,Vector3(-3.621,2.243,-2.73),"ffbc84",1.653,5.181)
		"moinho":
			_plate(lot,Vector3(2.414,1.198,5.565),"石磨面粉",.129,15.,"ffefc8")
			_plate(lot,Vector3(2.414,.919,5.565),"小麦   黑麦",.099,12.,"ffebb3")
			_plate(lot,Vector3(2.414,.746,5.565),"当日现磨",.093,11.,"fff2cc")
			_plate(lot,Vector3(3.263,2.741,-5.098),"磨 坊 领 取 处",.217,21.,"ffe5be")
			_lamp(lot,Vector3(1.517,2.612,-.819),"ffd199",2.937,8.478)
		"bodega":
			_plate(lot,Vector3(-2.317,1.212,7.521),"葡萄园",.131,15.,"ffedb8")
			_plate(lot,Vector3(-2.317,.959,7.521),"压榨  窖藏",.107,12.,"fff1cd")
			_plate(lot,Vector3(-2.317,.773,7.521),"新酿试饮",.092,10.,"fce5bc")
			_plate(lot,Vector3(.0,3.672,-6.804),"橡  木  桶  窖  藏",.292,22.,"ffdea3")
			_lamp(lot,Vector3(3.563,2.838,-.091),"ffc690",2.674,9.957)
			_lamp(lot,Vector3(-3.207,2.712,-.417),"ffb972",2.417,7.982)
		"farol":
			_lamp(lot,Vector3(.319,2.557,.59),"ffd399",2.296,7.38)
			_plate(lot,Vector3(.0,2.911,-2.754),"灯塔观景台",.163,12.,"ffe4ab")
			_plate(lot,Vector3(.0,17.906,.226),"下楼",.143,9.,"ffe4ab")
			_add_beacon(lot,ISLES.INTERIOR.farol.lantern)
		"capela":
			_plate(lot,Vector3(-1.568,1.131,8.789),"沿海礼堂",.131,16.,"fff1c7")
			_plate(lot,Vector3(-1.568,.891,8.789),"欢迎入座",.109,12.,"fff6dc")
			_plate(lot,Vector3(-1.568,.702,8.789),"请保持安静",.091,10.,"fff2bf")
			_plate(lot,Vector3(2.268,2.148,6.956),"钟绳",.157,9.,"ffdc9b")
			lot.get_child(-1).rotation.y=PI
			_plate(lot,Vector3(.0,3.814,-7.631),"愿你平安归航",.217,22.,"ffdfa4")
			_lamp(lot,Vector3(.0,3.31,-3.064),"ffcf92",2.529,9.127)
			_lamp(lot,Vector3(.0,3.719,3.824),"ffdaac",2.517,8.941)
	return lot

func _add_beacon(lot:Node3D,p:Vector3):
	var beam=SpotLight3D.new()
	beam.name="RotatingBeacon"
	beam.position=p
	beam.light_energy=.0
	beam.light_color=Color("fff0c6")
	beam.spot_range=182.
	beam.spot_angle=8.72
	beam.spot_attenuation=.614
	beam.shadow_enabled=false
	beam.distance_fade_enabled=true
	beam.distance_fade_begin=151.
	beam.distance_fade_length=59.
	lot.add_child(beam)
	beacons.append(beam)

func step(dt:float,day:float):
	super(dt,day)
	if closed or beacons.is_empty():return
	bearing=fposmod(bearing+dt*.39269908,TAU)
	coat.set_shader_parameter("bearing",bearing)
	for i in range(beacons.size()-1,-1,-1):
		var lamp=beacons[i]
		if not is_instance_valid(lamp):
			beacons.remove_at(i)
			continue
		lamp.light_energy=8.45*smoothstep(.21,.76,light)
		lamp.visible=lamp.light_energy>.04
		lamp.rotation=Vector3(-.114,bearing,.0)

func unload():
	beacons.clear()
	complete.clear()
	super()
