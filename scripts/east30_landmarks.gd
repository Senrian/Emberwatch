extends "res://scripts/east29_buildings.gd"

# Each local origin is at the centre of its plot. Staff yaw is in radians,
# facing +Z at zero. Use the visitor point, not the exhibit, for the player.
const HILLS=preload("res://scripts/east30_landmarks_data.gd")
const CERAMIC=preload("res://scripts/east30_landmarks_glaze.gdshader")
const WATER=preload("res://scripts/east30_landmarks_water.gdshader")
const MIST=preload("res://scripts/east30_landmarks_mist.gdshader")
const EMBERS=preload("res://scripts/east30_landmarks_fire.gdshader")
const HILLS_PATH="res://assets/east30_landmarks/"
const TITLES={
	"porcelain":["瓷都青花艺术馆"],
	"observatory":["雾 岭 天 文 台"],
	"kiln":["南窑柴烧工场"],
	"onsen":["山涧汤泉"]
}
var porcelain=ShaderMaterial.new()
var water=ShaderMaterial.new()
var steam=ShaderMaterial.new()

func _init(g,parent:Node3D):
	super(g,parent)
	_reflection_profile(1.)
	space.name="EastHillsArchitecture"
	porcelain.shader=CERAMIC
	water.shader=WATER
	steam.shader=MIST
	steam.render_priority=2

func _data():
	return HILLS

func _names()->Dictionary:
	return TITLES

func _mesh(key:String):
	if not meshes.has(key):
		meshes[key]=load(HILLS_PATH+key+".res")
	return meshes[key]

func _far_range(kind:String)->float:
	return {"porcelain":1805.,"observatory":2250.,"kiln":1541.}.get(kind,941.)

func _mid_range(kind:String)->float:
	return 498. if kind in ["porcelain","observatory"] else 325.

func _near_range(kind:String)->float:
	return 141. if kind in ["porcelain","observatory"] else 93.

func spec(kind:String,variant:int=-1)->Dictionary:
	var info=super(kind,variant)
	if info.is_empty():return info
	info.staff=[]
	match kind:
		"porcelain":
			info.vase=info.counter
			info.vase_spot=info.visitor
			info.staff=[[info.npc,.0],[Vector3(-11.2,.1,-6.5),PI*.29]]
		"observatory":
			info.eyepiece=info.counter
			info.eyepiece_spot=info.visitor
			info.sight=Vector3(0.,.687,-.727).normalized()
			info.armillary=Vector3(10.817,2.016,3.558)
			info.chart=Vector3(7.238,2.621,-1.11)
			info.console=Vector3(-11.37,1.379,-2.29)
			info.staff=[[info.npc,.0]]
		"kiln":
			info.fire=info.counter
			info.fire_spot=info.visitor
			info.wheel=Vector3(7.606,1.02,11.314)
			info.logbook=Vector3(3.719,1.618,7.461)
			info.chimney=Vector3(0.,17.144,-16.906)
			info.wood=Vector3(-6.217,1.021,12.984)
		"onsen":
			info.pool=info.counter
			info.soak=Vector3(0,.44,3.67)
			info.soak_spot=info.visitor
			info.waterline=.46
			info.flume=Vector3(-2.177,1.827,-5.317)
			info.locker=Vector3(10.326,1.216,-6.56)
			info.staff=[[info.npc,.0]]
	return info

func _detail(node,key,limit,near):
	super(node,key,limit,near)
	if not near and not key.begins_with("onsen_"):return
	var child=node.get_child(-1) as MeshInstance3D
	for index in child.mesh.get_surface_count():
		if child.mesh.surface_get_name(index)=="craft":
			var material=porcelain
			if key.begins_with("onsen_"):
				material=steam if near else water
			if key.begins_with("kiln_"):
				material=ShaderMaterial.new()
				material.shader=EMBERS
				node.set_meta("hearth",material)
			child.set_surface_override_material(index,material)

func _glow(lot,at:Vector3,colour:String,power:float,radius:float):
	var lamp=OmniLight3D.new()
	lamp.position=at
	lamp.light_color=Color(colour)
	lamp.light_energy=power
	lamp.omni_range=radius
	lamp.omni_attenuation=1.
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=39.
	lamp.distance_fade_length=24.
	lot.add_child(lamp)
	return lamp

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	var lot=super(kind,center,yaw,variant,shop_name)
	if not lot:return null
	match kind:
		"porcelain":
			_plate(lot,Vector3(.0,.693,-2.60),"青花缠枝莲瓶",.103,9.3,"ffdb91")
			_plate(lot,Vector3(.0,5.457,-12.25),"青 花     云 起 江 南",.474,52.,"ffda97")
			_plate(lot,Vector3(8.49,.66,7.645),"咨 询",.169,18.,"ffe2ab")
			var titles=["薄 胎    青 瓷","笔 意    山 水","描 金    夜 蓝","缠 枝    莲 花","器 形    瓶 与 碗","瓷 色    釉 下 青"]
			var n=0
			for side in [-1.,1.]:
				_plate(lot,Vector3(side*4.588,1.919,15.276),"本期展览" if side<0. else "展厅导览",.148,18.,"fff3cd")
				var lines=["常 设 展","青花缠枝莲瓶","入馆请轻声"] if side<0. else ["主厅   青花瓷","侧厅   历代器形","请勿触摸展品"]
				for k in 3:
					_plate(lot,Vector3(side*4.588,1.114-k*.155,15.274),lines[k],.086,10.,"304463")
				for i in 3:
					_plate(lot,Vector3(side*(7.142+5.297*i),.633,-2.999+2.514*i),titles[n],.132,14.,"ffe7b9")
					n+=1
				_glow(lot,Vector3(side*10.32,3.9,1.68),"ffe5cc",2.34,9.98)
			_glow(lot,Vector3(1.731,4.78,-1.941),"ffeed2",3.47,8.38)
		"observatory":
			_plate(lot,Vector3(5.12,.66,6.338),"值 班 室",.154,17.,"ffe2ab")
			_plate(lot,Vector3(10.817,.547,4.279),"黄 铜 浑 仪",.091,10.,"ffe2ab")
			_plate(lot,Vector3(10.662,3.632,-1.103),"北 天 星 图",.359,32.,"d3e9fa")
			_plate(lot,Vector3(10.662,2.839,-1.103),"北极星",.208,15.,"ffda9d")
			_plate(lot,Vector3(10.662,2.471,-1.103),"北 斗 七 星     仙 后 座",.165,15.,"c1cedd")
			_plate(lot,Vector3(10.662,2.096,-1.103),"遥望天极的恒星",.147,15.,"c1cedd")
			_plate(lot,Vector3(10.662,1.461,-1.103),"夜间观测请关闭强光",.146,15.,"fac591")
			var scope=Basis(Vector3.UP,PI*.508)
			_plate(lot,Vector3(-11.318,.079,-2.288)+scope*Vector3(.226,1.967,-1.008),"观 测 记 录     01",.196,23.,"b8d4ed")
			lot.get_child(-1).rotation.y=PI*.508
			_glow(lot,Vector3(6.413,3.573,3.744),"ffdaac",2.17,9.31)
			_glow(lot,Vector3(-6.713,4.893,1.937),"acd4ff",2.96,11.1)
			_glow(lot,Vector3(-1.388,2.141,2.113),"f8a878",1.17,6.8)
		"kiln":
			_plate(lot,Vector3(-1.982,1.316,14.686),"龙 窑",.135,12.,"ffd8a4")
			_plate(lot,Vector3(4.16,.74,13.107),"拉  坯     修  坯",.136,17.,"ffdda7")
			_plate(lot,Vector3(3.719,1.928,7.494),"窑 温 记 录",.174,17.,"84351e")
			for i in 3:
				_plate(lot,Vector3(3.719,1.624-.168*i,7.493),["一     预热排潮","二     添柴升温","三     封窑冷却"][i],.103,11.,"664332")
			for side in [-1.,1.]:
				_plate(lot,Vector3(side*5.067,1.933,17.59),"看\n火" if side<0. else "守\n窑",.146,15.,"ffe3ae")
			_glow(lot,Vector3(5.737,2.948,12.431),"ffce84",1.93,6.12)
			var hearth=_glow(lot,Vector3(0.,1.113,14.937),"ff8037",2.76,5.88)
			lot.set_meta("hearth_light",hearth)
			fire_level(lot,.63)
		"onsen":
			_plate(lot,Vector3(10.988,2.854,-.221),"更 衣",.221,26.,"ffdc95")
			_plate(lot,Vector3(8.278,2.474,9.394),"汤 泉 服 务 处",.239,23.,"ffda9b")
			_plate(lot,Vector3(8.278,.719,8.798),"浴 巾 领 取",.133,15.,"ffe2b4")
			_plate(lot,Vector3(-2.067,1.121,5.812),"山 泉 足 浴",.136,14.,"57371e")
			_plate(lot,Vector3(-2.067,.892,5.812),"请先洗净双足",.091,9.3,"64361d")
			_plate(lot,Vector3(-2.067,.763,5.812),"小心地滑",.086,9.3,"9b421c")
			for s in [-1.,1.]:
				_plate(lot,Vector3(2.772*s,1.707,11.863),"竹\n影\n摇\n清\n泉" if s<0. else "松\n风\n入\n暮\n云",.134,13.,"ffe4ae")
			_glow(lot,Vector3(-3.43,1.313,3.342),"ffc781",1.34,4.832)
			_glow(lot,Vector3(3.626,1.367,3.413),"ffc581",1.69,5.687)
			_glow(lot,Vector3(10.911,2.334,-3.697),"ffcd87",1.517,5.643)
	return lot

func step(dt:float,day:float):
	super(dt,day)
	if not closed:steam.set_shader_parameter("dark",light)

func fire_level(lot:Node3D,heat:float):
	if not is_instance_valid(lot) or not lot.has_meta("hearth"):return
	var amount=clampf(heat,0.,1.)
	var coals=lot.get_meta("hearth") as ShaderMaterial
	coals.set_shader_parameter("heat",amount)
	if lot.has_meta("hearth_light"):
		var flame=lot.get_meta("hearth_light") as OmniLight3D
		flame.light_energy=.14+amount*4.24
		flame.omni_range=3.72+amount*3.43
