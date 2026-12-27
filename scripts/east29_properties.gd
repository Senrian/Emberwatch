extends RefCounted
# Registry shared by the city planner, village roads, shops, residents and
# ground cover. Only local lots are queried while the player is moving.
const Sites=preload("res://scripts/east29_sites.gd")
const CELL=96.
const UPLAND=["cheese","inn","chalet","hut","barn","church","pergola"]
var alpine
var isle
const ISLE=["casa","azulejo","tasca","moinho","bodega","farol","capela"]
const SHOPS=["tasca","moinho","bodega","cheese","pergola","noodle","arcade","shop","mart","garage","clinic","market"]
const MAJOR=["twins","arena","culture","warehouse","containers","crane","market","court"]
const STREETS=["木樨","莲溪","枫桥","湖西","江堤","云水","澄江","北塘","文景","钱浦","长风","桂苑","东泰","月塘","榕树","汀桥"]
const SHOP_NAMES={
	"mart":["生鲜超市","便利店","果蔬店","邻里超市"],
	"noodle":["汤面馆","小笼包","生煎铺","馄饨铺","手擀面","小馆"],
	"garage":["维修站","轮胎店","汽修","汽车养护"],
	"clinic":["社区门诊","卫生院","卫生服务站"],
	"arcade":["茶餐厅","糖水铺","冰室","小食堂","咖啡"],
	"shop":["小卖部","文具店","日用百货","五金店","杂货铺"],
	"office":["科创大楼","商业银行","金融中心","国际贸易中心","传媒大厦","电子科技","发展银行","联合办公"],
	"estate_gate":["景苑","家园","花园","公馆","雅苑","小区","新村"]
}
var w
var art
var landmarks
var exhibits
const WORKS=["porcelain","onsen","kiln","observatory"]
var root
var lots=[]
var grid={}
var homes=[]
var stores=[]
var signs={}
var by_site={}
var counts={}
var conflicts=[]
var podiums=[]
var survey=[]
var cover:Image
var ground_tex:ImageTexture
var records=0

func _init(world):
	w=world
	root=Node3D.new()
	root.name="江南与群岛"
	w.root.add_child(root)
	art=preload("res://scripts/east29_residency.gd").new(w.g,root)
	if ResourceLoader.exists("res://scripts/east30_landmarks.gd"):
		exhibits=load("res://scripts/east30_landmarks.gd").new(w.g,root)
	if ResourceLoader.exists("res://scripts/east30_alpine_kit.gd"):
		alpine=load("res://scripts/east30_alpine_kit.gd").new(w.g,root)
	if ResourceLoader.exists("res://scripts/east30_isle_kit.gd"):
		isle=load("res://scripts/east30_isle_kit.gd").new(w.g,root)
	# The landmark kit has the same placement convention as the shops.
	if ResourceLoader.exists("res://scripts/east29_structures_landmarks.gd"):
		landmarks=load("res://scripts/east29_structures_landmarks.gd").new(w.g,root)
	cover=Image.create_empty(1536,1280,false,Image.FORMAT_RGB8)
	cover.fill(Color.BLACK)

func title(kind:String,seedno:int):
	if not SHOP_NAMES.has(kind):return art.default_name(kind,seedno)
	var bank=SHOP_NAMES[kind]
	var n=posmod(seedno,997)
	for i in STREETS.size()*bank.size():
		var name=STREETS[posmod(n*11,STREETS.size())]+bank[posmod(floori(n/16.)+n*3,bank.size())]
		if not signs.has(name):return name
		n+=1
	return art.default_name(kind,seedno)

func paint(p:Vector2,size:Vector2,dye:Color=Color.RED):
	var a=Vector2i((p-Vector2(6240,800)-size*.5).round())
	var clip=Rect2i(a,Vector2i(size.round())).intersection(Rect2i(0,0,1536,1280))
	if clip.has_area():
		cover.fill_rect(clip,dye)
		survey.append([clip,dye])

func at(p:Vector3):
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func nearby(p:Vector3):
	return grid.get(at(p),[])

func kit_for(kind):
	if kind in ISLE:return isle
	if kind in UPLAND:return alpine
	if kind in WORKS:return exhibits if ResourceLoader.exists("res://assets/east30_landmarks/"+kind+"_near.res") else null
	return landmarks if kind in MAJOR else art

func lot(kind:String,center:Vector3,yaw:float=.0,tag:String="",sector:int=-1,variant:int=-1):
	var major=kind in MAJOR
	if major and landmarks==null:
		podiums.append([kind,center,yaw,tag,sector,variant])
		return {}
	var kit=kit_for(kind)
	if not kit:return {}
	if variant<0:variant=posmod(roundi(center.x*7+center.z*13),2137)
	var data=kit.spec(kind,variant)
	if data.is_empty():return {}
	if tag.is_empty():tag=kind if major else title(kind,variant)
	if sector<0:sector=Sites.closest(Vector2(center.x,center.z))
	var node=kit.place(kind,center,yaw,variant,tag)
	if node==null:return {}
	signs[tag]=true
	var tr=Transform3D(Basis(Vector3.UP,yaw),center)
	var extent=Vector2(data.size.x,data.size.y)
	var front=tr.basis.z
	var dim=Vector2(absf(front.z)*extent.x+absf(front.x)*extent.y,absf(front.x)*extent.x+absf(front.z)*extent.y)
	var footprint=Rect2(Vector2(center.x,center.z)-dim*.5,dim)
	var entry=tr*data.get("entry",Vector3(0,.11,extent.y*.5))
	var item={"index":lots.size(),"kind":kind,"title":tag,"tr":tr,"inv":tr.affine_inverse(),"center":center,
		"area":footprint,"size":extent,"entry":entry,"front":front,"spec":data,"node":node,"town":sector,
		"height":data.get("height",12.),"inside":data.get("open",false)}
	for other in nearby(center):
		if other.area.intersects(footprint.grow(-.16)):conflicts.append([other.title,tag,center,other.center])
	var a=at(center-Vector3(dim.x*.5+24.,.0,dim.y*.5+24.))
	var b=at(center+Vector3(dim.x*.5+24.,.0,dim.y*.5+24.))
	for i in range(a.x,b.x+1):
		for j in range(a.y,b.y+1):
			var key=Vector2i(i,j)
			if not grid.has(key):grid[key]=[]
			grid[key].append(item)
	if kind in SHOPS:
		item["counter"]=tr*data.get("counter",Vector3(.0,1.,extent.y*.37))
		item["npc"]=tr*data.get("npc",Vector3(0.,.13,extent.y*.33))
		item["visitor"]=tr*data.get("visitor",Vector3(0.,.13,extent.y*.44))
		stores.append(item)
	if kind=="home":homes.append(item)
	lots.append(item)
	if not by_site.has(sector):by_site[sector]=[]
	by_site[sector].append(item)
	counts[kind]=counts.get(kind,0)+1
	if center.z>800. and center.z<2080. and center.x>6240. and center.x<7776.:
		paint(Vector2(center.x,center.z),dim+Vector2.ONE*2.)
	return item

func deck_below(p:Vector3):
	var y=-1000.
	var q=Vector2(p.x,p.z)
	for lot_data in nearby(p):
		if lot_data.area.has_point(q):y=maxf(y,lot_data.center.y+lot_data.height)
	return y

func contains(p:Vector3,margin:float=.0):
	var q=Vector2(p.x,p.z)
	for a in nearby(p):
		if a.area.grow(margin).has_point(q):return true
	return false

func interior(p:Vector3):
	for a in nearby(p):
		if not a.inside:continue
		var q=a.inv*p
		if q.y<-.5 or q.y>(13. if a.kind in ["twins","arena","warehouse","culture"] else 4.2):continue
		if a.kind=="home":
			if absf(q.x)<7.68 and q.z> -8.26 and q.z<1.84:return a
		elif a.kind in ["court","containers","crane"]:continue
		elif absf(q.x)<a.size.x*.46 and q.z<minf(a.size.y*.46,a.spec.entry.z+.09) and q.z> -a.size.y*.435:return a
	return {}

func finish():
	art.flush()
	if landmarks:landmarks.flush()
	if exhibits:exhibits.flush()
	if alpine:alpine.flush()
	if isle:isle.flush()
	cover.generate_mipmaps()
	ground_tex=ImageTexture.create_from_image(cover)
	w.land.east.ground.set_shader_parameter("district",ground_tex)
	cover=null

func step(dt,day):
	art.stream_at(w.g.player.position)
	art.step(dt,day)
	if landmarks:landmarks.step(dt,day)
	if exhibits:exhibits.step(dt,day)
	if alpine:alpine.step(dt,day)
	if isle:isle.step(dt,day)
