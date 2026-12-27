extends "res://scripts/east29_buildings.gd"

# Plot frontage is +Z, sign and service coordinates are in the plot frame.
# Variant selects the paintwork, upper floor, roof and balcony. Doors,
# anchors and all ground-floor collisions are identical in every version.
const ALPINE=preload("res://scripts/east30_alpine_kit_data.gd")
const COAT=preload("res://scripts/east30_alpine_kit_finish.gdshader")
const ALPINE_PATH="res://assets/east30_alpine_kit/"
const TITLES={
	"chalet":["落叶松木屋","雪松小筑","红岚山舍"],
	"cheese":["山谷奶酪铺","白石乳坊","牧场鲜酪"],
	"inn":["雪绒花旅店","林泉山庄","银杏山房"],
	"church":["山间小礼堂","暮钟礼拜堂"],
	"hut":["牧羊人小屋","松林牧舍"],
	"barn":["老橡树谷仓","坡地粮仓"],
	"pergola":["葡萄藤下","暮色小院"]
}
var coat=ShaderMaterial.new()

func _init(g,parent:Node3D):
	super(g,parent)
	_reflection_profile(1.)
	space.name="EastMountainTowns"
	coat.shader=COAT
	for slot in ["wood","stucco","steel","masonry"]:
		coat.set_shader_parameter(slot,skin.get_shader_parameter(slot))

func _data():
	return ALPINE

func _names()->Dictionary:
	return TITLES

func _prefix(kind:String,variant:int)->String:
	var n=posmod(variant,ALPINE.DESIGNS.get(kind,1))
	return kind if n==0 else kind+"_v"+str(n)

func _mesh(key:String):
	if not meshes.has(key):
		meshes[key]=load(ALPINE_PATH+key+".res")
	return meshes[key]

func _far_range(kind:String)->float:
	return {"church":2131.,"inn":1328.,"barn":1231.,"pergola":549.}.get(kind,1012.)

func _mid_range(kind:String)->float:
	return {"church":461.,"inn":373.,"pergola":158.}.get(kind,269.)

func _near_range(kind:String)->float:
	return 119. if kind=="church" else 87.

func spec(kind:String,variant:int=-1)->Dictionary:
	var info=super(kind,variant)
	if info.is_empty():return info
	info.merge(ALPINE.INTERIOR.get(kind,{}))
	info.designs=ALPINE.DESIGNS.get(kind,1)
	return info

func _detail(node,key,limit,near):
	super(node,key,limit,near)
	if not near:return
	var detail=node.get_child(-1) as MeshInstance3D
	for i in detail.mesh.get_surface_count():
		if detail.mesh.surface_get_name(i)=="craft":detail.set_surface_override_material(i,coat)

func _lamp(lot,p:Vector3,colour:String,strength:float,radius:float):
	var lamp=OmniLight3D.new()
	lamp.light_color=Color(colour)
	lamp.position=p
	lamp.light_energy=strength
	lamp.omni_range=radius
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=24.
	lamp.distance_fade_length=13.
	lot.add_child(lamp)

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	var lot=super(kind,center,yaw,variant,shop_name)
	if not lot:return null
	match kind:
		"chalet":
			_lamp(lot,Vector3(0,2.512,-.18),"ffd199",2.771,8.73)
			_lamp(lot,Vector3(-2.819,1.083,-4.317),"ffc483",1.116,3.717)
		"hut":
			_lamp(lot,Vector3(.0,2.247,-.511),"ffcb89",2.04,6.341)
		"cheese":
			_plate(lot,Vector3(-1.914,1.048,5.132),"山谷鲜酪",.129,15.,"fff3d3")
			_plate(lot,Vector3(-1.914,.767,5.132),"牛乳   羊乳",.097,11.,"ffe9c7")
			_plate(lot,Vector3(-1.914,.591,5.132),"欢迎试吃",.089,11.,"ffe9c7")
			for side in [-1.,1.]:
				_plate(lot,Vector3(side*3.112,2.724,-3.404),"自家熟成" if side<0 else "山地奶酪",.167,19.,"ffdda3")
			_lamp(lot,Vector3(-.286,2.628,-.613),"ffd499",2.447,7.21)
		"inn":
			_plate(lot,Vector3(4.624,2.983,-1.997),"住 宿 登 记",.273,22.,"ffdfa1")
			_plate(lot,Vector3(2.338,1.198,6.521),"旅 店",.138,16.,"fff1cd")
			_plate(lot,Vector3(2.338,.944,6.521),"前台登记",.11,12.,"f8dbac")
			_plate(lot,Vector3(2.338,.774,6.521),"客房常备热水",.079,10.,"fff2d4")
			_lamp(lot,Vector3(.0,2.841,.61),"ffd6a4",3.04,9.67)
			_lamp(lot,Vector3(-.427,1.914,-4.736),"ff9862",1.773,5.72)
			_lamp(lot,Vector3(-5.32,1.857,-4.234),"ffd59d",1.344,4.613)
		"church":
			_plate(lot,Vector3(-3.861,1.202,9.407),"礼 堂",.129,14.,"fff3dc")
			_plate(lot,Vector3(-3.861,.947,9.407),"请轻声交谈",.093,12.,"ffeba7")
			_plate(lot,Vector3(-3.861,.761,9.407),"钟绳在右侧",.09,12.,"ffedae")
			_plate(lot,Vector3(2.33,1.793,10.46),"钟 绳",.113,9.7,"ffda94")
			_lamp(lot,Vector3(.0,3.249,-6.391),"ffdcaa",2.189,7.83)
			_lamp(lot,Vector3(.0,4.321,3.228),"ffd59a",2.421,11.36)
		"barn":
			_lamp(lot,Vector3(.0,3.32,3.427),"ffce86",2.383,8.64)
			_lamp(lot,Vector3(1.121,2.95,-2.81),"ffca89",1.61,7.24)
		"pergola":
			_lamp(lot,Vector3(.0,2.48,.171),"ffd196",1.47,5.64)
	return lot

func step(dt:float,day:float):
	var last=light
	super(dt,day)
	if not closed and last!=light:coat.set_shader_parameter("dark",light)

func unload():
	super()
	coat=null
