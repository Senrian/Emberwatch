extends RefCounted
# Use the same footprint reservations as the municipal gardener. A table's
# empty side, a parcel locker's service aisle and all shop doors stay clear.
const Sites=preload("res://scripts/east29_sites.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Art=preload("res://scripts/east29_furniture.gd")
const WALKS=preload("res://scripts/east29_walks.gd")
const BUSINESS={
	"xiangqi":"摆一盘象棋","weiqi":"下一盘围棋","tea":"坐下喝茶","grill":"帮忙烤串","produce":"买一份时令果蔬",
	"locker":"取今日快件","freezer":"买一支冰棒","drying":"帮忙摊青","fish":"翻晒鱼干","sorting":"挑拣鲜鱼","beach":"登上救生椅",
	"tractor":"检修插秧机","logger":"清点木料","booth":"查看本地路书","forklift":"装卸货物","bike":"借共享单车","repair":"给单车打气","recycling":"分类回收","folding":"坐一下"
}
const CLUSTERS={
	201:[["locker",-8,14,90,"金桂驿站"],["xiangqi",8,15,-71],["tea",-11,8,64],["freezer",-23,18,0,"桂花冰棍"],["bike",33,34,0],["bike",32,34,0],["bike",31,34,0],["bike",30,34,0],["produce",-20,35,7,"新邻菜摊"],["trike",-24,34,13]],
	202:[["sorting",37,13,-26],["trike",39,-14,127],["produce",-10,-6,49,"阿姐水果"],["grill",3,19,45,"阿祥鸡翅"],["dining",3,24,80],["bike",36,-19,82],["freezer",38,18,30],["locker",-16,-11,87],["van",-4,-4,7]],
	203:[["booth",-18,33,0,"赛事服务"],["bike",-31,34,-14],["bike",-30,34,-14],["bike",-29,34,-14],["locker",32,33,15],["freezer",17,33,-28,"东泰冰饮"]],
	204:[["weiqi",-32,-12,-83],["tea",-38,-17,96],["locker",-33,19,-90],["bike",-39,-8,-58],["bike",-39,-7,-58],["booth",-39,15,-70,"文旅服务"]],
	205:[["tea",-18,2,3],["tea",-12,3,9],["freezer",19,-11,166,"椰青冰饮"],["grill",8,9,180,"炭烤肉串"],["dining",15,8,10],["bike",28,-24,33],["bike",27,-24,33],["bike",26,-24,33],["booth",10,-30,178,"城际问询处"]],
	206:[["locker",9,-29,180,"病房快递"],["produce",-23,-27,178,"时令果篮"],["van",-34,-18,-35],["bike",20,-28,-26],["bike",21,-28,-26],["bike",22,-28,-26],["booth",-31,-28,-153,"急诊导引"]],
	207:[["tea",15,7,-87],["drying",21,-11,-103],["drying",21,-14,-79],["drying",21,-17,-94],["weiqi",-16,7,147],["trike",-18,-13,13],["timber",-14,17,-5],["bike",21,4,-74],["locker",-22,7,87]],
	208:[["weiqi",-100,38,175],["tea",-79,38,5],["drying",-112,38,-12],["produce",-58,13,171,"水巷青团"],["bike",-42,12,153],["bike",-44,12,159],["grill",-19,14,163,"葱油烤饼"],["dining",-13,16,109],["locker",-62,-14,0],["trike",-83,-12,99]],
	209:[["tractor",-40,14,160],["tractor",22,19,-117],["trike",-15,16,121],["produce",-22,15,146,"新米山货"],["timber",-47,-13,169],["bike",-32,-14,33],["locker",-62,-15,2],["xiangqi",-17,-15,-1],["drying",-69,14,164]],
	210:[["sorting",-16,-24,14],["freezer",13,-22,-17,"藕粉冰棒"],["fish",-29,-19,36],["tea",17,-16,-22],["fish",-15,21,71],["bike",-9,-24,27],["trike",26,-19,36],["locker",31,-23,21],["grill",-36,-18,-7,"芦湾烤鱼"]],
	211:[["weiqi",-56,53,141],["booth",7,-12,16,"南湖问路"],["tea",-76,52,-21],["bike",-65,15,92],["bike",-63,15,92],["bike",-61,15,92],["freezer",-46,18,178],["locker",-59,-21,-7],["trike",-48,-14,-89]],
	212:[["logger",-38,-23,83],["logger",-53,-17,100],["timber",-76,-25,-8],["timber",-76,-20,8],["timber",-89,-24,-29],["tractor",-68,-15,23],["booth",19,-19,-29,"林场检查站"],["grill",-15,-21,6,"山野炭烤"],["dining",-10,-21,26],["locker",9,-24,-11]],
	213:[["produce",-20,30,107,"岭南金柑"],["produce",-27,26,68,"鲜橙蜜柚"],["trike",-17,38,162],["tea",-26,11,108],["drying",-27,16,97],["tractor",19,-19,-75],["locker",-14,-28,118],["van",32,-17,34],["bike",-19,9,27]],
	214:[["forklift",-21,18,151],["forklift",-26,-26,-76],["booth",-54,-15,88,"维修登记"],["van",-68,14,-81],["locker",-57,19,176,"厂区快递"],["trike",38,18,169],["grill",-42,19,179,"小徐烤串"],["dining",-46,16,-10],["bike",-25,16,-134]],
	215:[["forklift",-194,-53,180],["forklift",-191,13,8],["forklift",-175,52,-35],["van",-191,110,-18],["van",-198,-145,103],["locker",-22,15,90],["booth",-19,-17,90,"码头值班室"],["grill",-23,30,77,"码头夜宵"],["dining",-21,36,72],["trike",-21,47,128],["bike",-20,9,-157]],
	216:[["bike",20,-9,-14],["bike",21,-9,-14],["freezer",21,-22,-91,"海盐冰棒"],["tea",22,10,-108],["locker",23,14,-95],["booth",-33,7,96,"风场导览"],["van",21,-41,7],["trike",26,21,-54]],
	217:[["van",18,18,-99],["bike",23,7,-132],["locker",23,-8,-83],["booth",17,-24,-96,"道路救援"],["grill",18,-38,-61,"公路烤串"],["dining",23,-36,69],["tea",-23,-22,92],["freezer",-21,-6,77],["produce",-18,6,89,"南岛鲜果"]],
	218:[["grill",22,16,174,"阿建炭烤"],["dining",17,16,-164],["dining",12,16,153],["tea",-12,16,137],["freezer",-32,15,179,"老港冰室"],["trike",-56,-12,71],["bike",-17,-14,35],["bike",-18,-14,35],["bike",-19,-14,35],["tea",57,-13,14],["locker",38,-13,7],["xiangqi",-61,16,-157],["produce",-88,13,179,"老街椰青"]],
	219:[["fish",-13,67,-11],["fish",-19,66,-21],["fish",-31,62,8],["sorting",28,25,-140],["sorting",31,21,162],["trike",-23,12,99],["grill",16,17,-145,"老陈鱿鱼"],["dining",21,17,57],["freezer",-39,13,180,"海风特饮"],["locker",42,24,147],["bike",9,-16,17],["van",77,-11,102]],
	220:[["timber",-16,24,-12],["produce",11,19,-154,"山村水果"],["timber",-39,29,-31],["trike",-9,21,165],["locker",-40,-14,-7],["drying",27,22,160],["bike",-19,-16,51],["xiangqi",11,-24,33]],
	221:[["beach",-6,-143,163],["beach",6,-134,-153],["beach",-31,-124,165],["beach",41,-123,-154],["grill",-11,-94,-167,"椰林烤虾"],["dining",-9,-89,7],["freezer",10,-58,-115,"鲜椰冰棍"],["produce",-13,-19,-7,"椰青现开"],["locker",34,17,180],["bike",10,15,-21],["bike",11,15,-21],["bike",12,15,-21],["tea",18,-19,17]],
	222:[["fish",30,21,-168],["fish",31,31,-167],["fish",35,33,8],["sorting",-34,20,121],["trike",-29,24,-137],["tea",-5,25,144],["locker",-13,-21,-21],["freezer",17,17,-155,"鲜椰冰品"],["bike",-34,-19,0]],
	223:[["booth",18,-17,-115,"航标管理"],["tea",-25,13,97],["beach",62,-14,-127],["bike",24,1,-61],["bike",24,2,-61],["locker",26,-10,-90],["van",-16,-20,55],["grill",-24,22,49,"灯塔小食"]],
	224:[["xiangqi",32,17,-117],["tea",-23,13,100],["booth",18,-24,-78,"锦江门岗"],["locker",48,15,177],["produce",59,14,-145,"纺城蔬菜"],["bike",-30,16,0],["bike",-32,16,0],["bike",-34,16,0],["repair",-38,14,178],["folding",58,19,176]],
	225:[["produce",-41,12,159,"桑叶青团"],["trike",-55,15,97],["tea",-12,18,107],["drying",-18,16,161],["drying",-21,15,111],["tractor",48,-16,-7],["locker",32,14,175],["bike",-57,16,-117],["bike",-59,16,-117],["grill",44,16,155,"塘边烤鱼"]],
	226:[["booth",-55,20,141,"瓷器导览"],["tea",-21,33,-110],["weiqi",-23,25,-94],["freezer",-43,21,141,"青瓷冰铺"],["locker",-75,14,174],["grill",44,-16,-18,"小街烤豆腐"],["dining",48,-22,0],["bike",-83,15,76],["bike",-85,15,76],["bike",-87,15,76]],
	227:[["logger",19,31,-88],["logger",23,14,-57],["timber",27,23,8],["timber",-28,62,5],["tractor",-17,32,-64],["grill",17,-47,-88,"山里炭火"],["booth",-18,-27,71,"林区备案"],["locker",22,-17,-91],["bike",20,-12,-126]],
	228:[["booth",-16,17,122,"观测预约"],["tea",24,19,-142],["van",48,-19,38],["locker",59,-19,4],["bike",-52,14,25],["bike",-53,14,25],["weiqi",23,24,81]],
	229:[["tea",-18,14,97],["tea",-18,23,97],["weiqi",-22,-12,86],["freezer",15,17,-99,"清泉冰棒"],["locker",14,-25,-78],["bike",19,11,17],["bike",21,11,17],["folding",-28,18,98]],
	230:[["timber",-23,13,3],["timber",-22,30,7],["logger",-17,-23,104],["forklift",26,-27,14],["van",21,30,-61],["locker",18,18,-64],["grill",-23,56,91,"窑边烧烤"],["bike",-14,-15,33]],
	231:[["sorting",28,83,169],["sorting",36,80,166],["fish",-24,84,0],["fish",-38,85,12],["booth",-19,75,83,"潮水问询"],["grill",-24,-18,30,"引航夜宵"],["locker",27,15,168],["trike",37,18,103],["bike",-39,-13,160],["bike",-40,-13,160]],
	232:[["sorting",28,68,12],["fish",-22,71,48],["fish",-28,70,17],["trike",-41,68,12],["grill",26,18,164,"炭火海鲜"],["dining",34,18,-56],["tea",19,-17,60],["locker",-16,-14,-27],["bike",-19,16,-31],["bike",-21,16,-31]],
	233:[["locker",12,15,91],["repair",-17,3,94],["bike",13,-8,-94],["bike",13,-10,-94],["van",-21,26,100],["timber",-22,-26,29]],
	234:[["bike",-16,15,-11],["bike",-18,15,-11],["fish",11,61,-75],["grill",14,-19,31,"湖畔炭烤"],["dining",22,-18,12],["tea",-15,51,-69],["weiqi",-16,56,4]],
	235:[["tractor",-28,14,-37],["tea",13,13,29],["timber",-34,-20,38],["locker",19,-14,4],["bike",-14,13,-67],["drying",-80,19,8]],
	236:[["bike",23,15,131],["locker",18,16,160],["grill",-46,-18,-44,"石桥炭炉"],["tea",-54,-18,78],["repair",44,-21,-63],["dining",-62,-14,63]],
	237:[["timber",26,-16,17],["van",41,-15,-29],["tea",-43,-17,-4],["grill",-55,-17,7,"松木小炉"],["locker",-10,12,147],["bike",-13,13,157]],
	238:[["bike",-13,25,17],["bike",-13,27,17],["locker",-14,-6,97],["dining",18,-16,-87],["tea",14,-28,75],["weiqi",24,-13,112]],
	239:[["sorting",16,16,4],["bike",-18,14,74],["bike",-16,14,74],["dining",-52,16,38],["tea",-57,18,21],["grill",-71,16,201,"果木烧烤"]],
	240:[["repair",-21,16,-37],["locker",10,-13,6],["bike",15,-14,41],["logger",-38,-18,13],["van",-14,-23,11],["timber",53,-14,30]],
	241:[["locker",-9,-36,63],["fish",14,-94,-25],["fish",24,-94,-19],["bottles",12,-80,-64],["bike",-27,-16,103],["bike",-25,-16,93],["grill",-36,15,178,"码头沙丁鱼"],["dining",-27,17,8],["folding",18,17,-172],["trike",34,15,41]],
	242:[["bike",16,-15,-89],["bike",17,-13,-89],["fish",-20,35,84],["drying",-43,5,91],["drying",-43,12,86],["sorting",-20,54,91],["grill",22,19,-96,"炭火鱼排"],["dining",18,28,-135],["van",-21,-40,0]],
	243:[["locker",-30,-15,89],["bike",-15,-14,110],["tractor",36,17,36],["bottles",28,16,-12],["produce",-44,19,27],["grill",16,-19,15,"葡萄藤烤肉"],["dining",9,-19,9],["folding",-29,19,178]],
	244:[["tea",-18,-14,96],["tea",-21,-20,87],["produce",-40,16,173],["bike",-9,13,0],["bike",-11,13,3],["timber",37,13,-101],["locker",46,-16,8],["trike",23,21,-61],["laundry",58,-16,19]],
	245:[["fish",104,13,81],["fish",104,23,92],["sorting",126,-15,173],["grill",63,14,159,"码头夜宵"],["dining",56,12,111],["locker",-19,-13,95],["repair",19,-36,-84],["bike",-13,25,95],["bike",-13,23,95],["van",-15,55,65]]
}
const SQUARES=[Vector2(6728,1104),Vector2(6616,1488),Vector2(7288,1104),Vector2(7400,1200),Vector2(7288,1776),Vector2(6728,1776)]
var w
var e
var art
var edges={}
var items=[]
var county
var groups={}
var stats={}
var rejects={}

func _init(host):
	e=host
	w=e.w
	county=e.county
	art=Art.new(w.g,e.props.root)
	for a in e.props.lots:
		keep(a.area.grow(.51))
		protect(w.xy(a.entry),1.27)
		if a.has("visitor"):protect(w.xy(a.visitor),1.31)
	for p in county.corners:keep(p)
	for p in county.stands:protect(w.xy(p[0]),1.31)
	for p in e.city.benches:protect(w.xy(p[0].origin),1.28)
	for p in e.city.posts:protect(w.xy(p[0]),1.38)
	for p in e.city.trees:protect(w.xy(p[0]),1.23)
	for plan in e.fields.plots:
		if plan.kind in ["vegetable","greenhouse","lotus","water","rice","seedling","tea","orchard","banana","coconut","bamboo"]:
			keep(Rect2(w.xy(plan.center)-plan.size*.5,plan.size).grow(.45))
	for spot in WALKS.SPOTS.values():protect(Vector2(spot[1],spot[2]),2.21)
	for id in CLUSTERS:protect(Sites.pos(id),3.2)
	keep(Rect2(6706.,1125.,44.,12.))
	keep(Rect2(6722.,1115.,12.,14.))
	keep(Rect2(7280.,1768.,16.,16.))
	for id in CLUSTERS:
		var center
		if id<207:center=SQUARES[id-201]
		else:
			var pad=w.land.ibera.pads[id-241] if id>=241 else (w.land.marches.pads[id-233] if id>=233 else w.land.east.pads[county.PAD[id-207]])
			center=Vector2(pad[0],pad[1])
		groups[id]=[]
		for r in CLUSTERS[id]:
			if not around(r[0],center+Vector2(r[1],r[2]),deg_to_rad(r[3]),id,r[4] if r.size()>4 else ""):
				rejects[r[0]]=1+rejects.get(r[0],0)
	decorate()
	art.flush()
	print("STREET ",items.size(),"  ",stats," discarded ",rejects)

func cell(p):
	return Vector2i(floori(p.x/24.),floori(p.y/24.))

func keep(rect):
	var a=cell(rect.position)
	var b=cell(rect.end)
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var c=Vector2i(x,y)
			if not edges.has(c):edges[c]=[]
			edges[c].append(rect)

func protect(p,r):
	keep(Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.))

func open(rect):
	var a=cell(rect.position)
	var b=cell(rect.end)
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			for obstacle in edges.get(Vector2i(x,y),[]):
				if obstacle.intersects(rect):return false
	return true

func around(kind,center,turn,id,title="",cozy=false):
	var info=art.spec(kind)
	if info.is_empty():return false
	var spin=Basis(Vector3.UP,turn)
	var dir=Vector2(spin.z.x,spin.z.z)
	var width=Vector2(dir.y,-dir.x)
	var size=width.abs()*info.size.x+dir.abs()*info.size.y
	var span=size*.5
	var radius=maxf(span.x,span.y)
	var pos
	var front
	var rect
	var ready=false
	var entry
	var pad=.57 if kind!="bike" else .34
	for offset in [Vector2.ZERO,Vector2(1.5,0),Vector2(-1.5,0),Vector2(0,1.5),Vector2(0,-1.5),Vector2(3.,1.),Vector2(-3.,1.),Vector2(3.,-2.),Vector2(-3.,-2.),Vector2(0.,3.5),Vector2(0.,-3.5),Vector2(5.,1.),Vector2(-5.,1.),Vector2(4.7,4.),Vector2(-4.7,-4.)]:
		if cozy and offset.length()>2.5:return false
		var q=center+width*offset.x+dir*offset.y
		rect=Rect2(q-span,size)
		if not open(rect.grow(.094)):continue
		if id<207:
			var local=(q-Plan.CENTRE).posmodv(Plan.PITCH)
			var edge=Plan.PITCH*.5-(local-Plan.PITCH*.5).abs()
			if edge.x<11.1+span.x or edge.y<11.1+span.y:continue
		elif w.land.trail(q.x,q.y)<7.56+radius:continue
		front=q+dir*(info.size.y*.5+.66)
		if kind in BUSINESS and not open(Rect2(front-Vector2.ONE*pad,Vector2.ONE*2.*pad)):continue
		var floor_y=w.height(q.x,q.y)
		if floor_y< -5.75:continue
		var slope=.0
		for corner in [rect.position,rect.end,rect.position+Vector2(size.x,0.),rect.end-Vector2(size.x,0.)]:
			slope=maxf(slope,absf(w.height(corner.x,corner.y)-floor_y))
		if slope>.137:continue
		pos=Vector3(q.x,floor_y+.012,q.y)
		entry=Vector3(front.x,floor_y+.09,front.y)
		ready=true
		break
	if not ready:return false
	var variation=posmod(roundi(pos.x*35.+pos.z*19.),6)
	var n=art.place(kind,pos,turn,variation,title)
	if not n:return false
	var row={"type":"lane","kind":kind,"town":id,"visitor":entry,"node":n,"origin":pos,"axis":spin,
		"title":title if title!="" else art.default_name(kind,variation),"pos":pos+spin*info.counter,
		"area":rect,"reach":3.67,"tag":str(id)+"_"+str(roundi(pos.x*4.))+"_"+str(roundi(pos.z*4.))}
	items.append(row)
	groups[id].append(row)
	stats[kind]=stats.get(kind,0)+1
	keep(rect.grow(.113))
	e.fields.clearance(pos,radius+.43)
	county.corners.append(rect.grow(.31))
	if kind in BUSINESS:
		protect(front,pad)
		county.reserve(front,pad+.19)
	return true

func decorate():
	# The equipment yard and shop fronts have independent loading and
	# customer sides. Keep away from the track, passenger bays and gardens.
	var qty=0
	for lot in e.props.lots:
		if not lot.kind in ["casa","azulejo","tasca","bodega","chalet","cheese","inn","farm","shop","noodle","garage","warehouse","mart","arcade","slab","containers"]:continue
		if posmod(lot.index,4)==0:continue
		var side=1. if lot.index%3==0 else -1.
		var props=["laundry","bike","recycling","bottles","folding","van"]
		match lot.kind:
			"warehouse","containers":props=["forklift","pallet","trike","van","pallet","bottles"]
			"farm":props=["trike","timber","laundry","drying","laundry"] if lot.town<217 else ["fish","timber","laundry","trike","bottles"]
			"casa","azulejo":props=["laundry","folding","bike","bottles","folding"]
			"chalet","inn":props=["timber","folding","bike","bottles","tea"]
			"noodle","arcade","tasca","bodega","cheese":props=["dining","tea","bike","bottles","folding"]
			"garage":props=["repair","bike","van","repair","trike"]
		var label=props[(lot.index*7+lot.town)%props.size()]
		var spin=lot.tr.basis.get_euler().y
		var info=art.spec(label)
		var target=lot.center+lot.tr.basis.x*side*(lot.size.x*.5-1.55)+lot.front*(lot.size.y*.5+info.size.y*.5+1.15)
		if target.distance_to(Vector3(6728.,2.5,1104.))<58.:continue
		if around(label,w.xy(target),spin+sin(5.34*lot.index)*.37,lot.town,"",true):qty+=1
		if qty>=513:break

func blocks(p,margin=.0):
	for i in groups.get(Sites.closest(p),[]):
		if i.area.grow(margin).has_point(p):return true
	return false

func step(dt,day):
	art.step(dt,day)
