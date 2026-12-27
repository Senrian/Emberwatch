extends "res://scripts/east29_buildings.gd"
# Same local coordinates, placement and unloading API as the neighbourhoods.
# An entrance always faces +Z. The crane's lifting beam points towards -Z.
const MARKS=preload("res://scripts/east29_structures_mark_data.gd")
const TITLES={
	"twins":["云帆双塔","映江国际中心"],
	"culture":["汀州文化中心","临江图书馆"],
	"arena":["澜湾体育馆","东湖体育中心"],
	"court":["滨河社区篮球场","东溪全民健身园"],
	"market":["桥西农贸市场","新埠菜场","滨江生鲜集市"],
	"crane":["港口装卸桥"],
	"containers":["集装箱堆场"],
	"warehouse":["东江港物流中心","海湾冷链仓储"]
}

# Local visitor and media anchors. Projection quads have their local +Z
# normal facing the audience. Occupied floor and glass rails are physical.
func spec(kind:String,variant:int=-1)->Dictionary:
	var info=super(kind,variant)
	match kind:
		"twins":
			info.merge({
				"lift":Vector3(0,1.32,-6.86),"lobby_spot":Vector3(0,.11,-5.26),
				"roof_lift":Vector3(-19.019,178.85,-6.05),"roof_spot":Vector3(-19.019,177.68,-4.35),
				"terrace":Vector3(-19.019,177.58,-3.831),"terrace_size":Vector2(19.8,17.6),
				"telescope":Vector3(-12.289,178.96,2.617),
				"reception":Vector3(-8.234,1.13,4.191)
			})
		"culture":
			var frames=[]
			for j in 6:frames.append(Vector3(-9.+j*3.6,2.06,-14.514))
			info.merge({"frames":frames,"frame_size":Vector2(3.2,1.8),
				"piano":Vector3(13.84,1.13,-4.037),"books":Vector3(-20.56,1.4,-5.816)})
		"arena","court":
			info.merge({"rims":[Vector3(-12.425,3.107,0),Vector3(12.425,3.107,0)],
				"rim_radius":.225,"court_floor":.071})
			if kind=="arena":
				info.merge({"balls":Vector3(8.65,.83,9.34),"scoreboard":Vector3(0,8.571,-15.968),
					"scoreboard_size":Vector2(11.2,4.4)})
	return info

func _data():
	return MARKS

func _names()->Dictionary:
	return TITLES

func _far_range(kind:String)->float:
	return {"twins":3680.,"arena":2350.,"culture":2010.,"crane":2460.}.get(kind,1290.)

func _mid_range(kind:String)->float:
	return {"twins":784.,"arena":645.,"culture":558.,"crane":595.}.get(kind,319.)

func _near_range(kind:String)->float:
	return 154. if kind=="twins" else (128. if kind in ["arena","culture","crane"] else 81.)


# Market counters are numbered from the entrance towards the back,
# right bank first when looking down the aisle from the street.
func stalls()->Array:
	var result=[]
	var departments=["时鲜蔬菜","活鲜水产","放心鲜肉","南北干货","四季水果","河湖鲜鱼","鲜切肉铺","农家青菜"]
	for side in [1,-1]:
		for z in [7.112,2.418,-2.418,-7.112]:
			result.append({
				"title":departments[result.size()],
				"counter":Vector3(side*4.794,1.026,z),
				"npc":Vector3(side*5.961,.11,z),
				"visitor":Vector3(side*3.541,.11,z),
				"yaw":-side*PI*.5
			})
	return result

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	var lot=super(kind,center,yaw,variant,shop_name)
	if not lot:return null
	if kind=="twins":
		_plate(lot,Vector3(.0,5.183,-6.677),"云端观景台",.447,39.,"f6d595")
		_plate(lot,Vector3(.0,3.375,-6.714),"↑     观 景 直 达",.183,27.,"ffe4ad")
		_plate(lot,Vector3(-19.019,180.899,-5.914),"↓     大 堂",.177,29.,"ffedbc")
		_plate(lot,Vector3(-19.019,181.479,-6.19),"返 回 一 层",.369,36.,"f8e5b6")
		for side in [-1,1]:
			_plate(lot,Vector3(side*4.402,3.371,-6.712),"检 修 中",.184,22.,"eedca8")
	if kind=="arena":
		_plate(lot,Vector3(0.,5.189,16.955),"主 场     01    篮球馆",.47,42.,"f6dfab")
		_plate(lot,Vector3(0.,11.981,-16.066),"东 泰 体 育 公 园",.93,70.,"f2ce88")
	if kind=="culture":
		_plate(lot,Vector3(.0,4.,-14.514),"行 走 江 南    旅 行 影 像 展",.387,44.,"f9e0b1")
		_plate(lot,Vector3(-8.677,1.405,8.966),"咨 询",.147,17.,"ffdc95")
		var books=Label3D.new()
		books.text="城 市 书 架    地 方 志 与 游 记"
		books.font=font
		books.font_size=57
		books.pixel_size=.251/57.
		books.outline_size=0
		books.rotation.y=PI*.5
		books.position=Vector3(-20.47,3.39,-5.816)
		books.modulate=Color("ffdd9b")
		books.double_sided=false
		books.visibility_range_end=26.
		books.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lot.add_child(books)
	if kind=="warehouse":
		_plate(lot,Vector3(7.082,.754,5.934),"收 发 登 记",.141,24.,"ffecbc")
		_plate(lot,Vector3(7.021,2.384,1.983),"货 物 出 入 库 公 示 栏",.183,31.,"365a68")
		for side in [-1,1]:
			_plate(lot,Vector3(side*14.706,6.283,14.098),"一 号 库" if side<0 else "二 号 库",.352,48.,"f3d493")
		_plate(lot,Vector3(0.,7.137,-12.91),"装 卸 区 域    保 持 畅 通",.411,56.,"ecd492")
	if kind=="market":
		var index=0
		for stall in stalls():
			var sign=Label3D.new()
			sign.text="0"+str(index+1)+"   "+stall.title
			sign.font=font
			sign.font_size=62
			sign.pixel_size=.352/62.
			sign.outline_size=0
			sign.modulate=Color("ffeccc")
			sign.rotation.y=stall.yaw
			sign.position=Vector3(stall.counter.x,3.042,stall.counter.z)+sign.basis.z*.027
			sign.double_sided=false
			sign.visibility_range_end=41.
			sign.visibility_range_end_margin=4.
			sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lot.add_child(sign)
			index+=1
	return lot
