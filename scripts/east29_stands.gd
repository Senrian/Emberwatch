extends RefCounted
# Small jobs pay once per town, kind and calendar day. A change of camera,
# a wound or walking off cancels the activity before inventory is touched.
const TASKS={
	"drying":["摊开鲜叶","把厚处的鲜叶拨散，留出透气的缝。",3.3,"tea",2,6],
	"fish":["翻晒海货","翻到另一面，再把网片压平。",2.9,"kelp",2,5],
	"sorting":["挑拣鲜鱼","剔出破箱，分好大小，用碎冰盖好。",3.8,"fish",2,6],
	"tractor":["帮农忙","先看秧盘，再把卡住的秧苗理顺。",4.2,"rice",3,11],
	"logger":["清点木料","核对原木编号和调运单。",3.4,"",0,21],
	"forklift":["协助装车","站在货叉外侧，核对托盘编号。",3.1,"",0,18],
	"recycling":["分类回收","把旧电池、纸盒和瓶子分开放。",2.7,"",0,9],
	"repair":["给单车打气","接上气嘴，压实手柄，检查胎压。",2.1,"",0,0]
}
const PACKAGES=[
	["寄自青岚","今年的第一遍春茶，水别烧得太滚。","tea",2],
	["寄自芦湾","藕片烫一下拌着吃，口感最脆。","lotus",2],
	["寄自渔火埠","海带结装了两袋，一顿别全下锅。","kelp",3],
	["寄自碧潭","干蘑菇煮汤前记得先泡开。","mushroom",2],
	["寄自金柑岭","出发前吃颗橘子，路上带一颗。","mandarin",2],
	["寄自椰影海岸","冰过的椰青开壳后要赶紧喝。","coconut",1]
]
const LABELS={"tea":"茶叶","lotus":"莲藕","kelp":"海带","mushroom":"蘑菇","mandarin":"蜜橘","coconut":"青椰","banana":"芭蕉","melon":"甜瓜","fish":"鲜鱼","rice":"大米"}
var e
var w
var g
var a
var earned={}
var working={}
var from=Vector3.ZERO
var remain=.0
var duration=.0
var inflated=.0
var shift=-1
var total=0
var cook
var seats={}

func _init(host):
	e=host
	w=e.w
	g=e.g
	a=e.activities
	cook=preload("res://scripts/east29_grill.gd").new(self)
	for spot in e.lane.items:
		if spot.kind in e.lane.BUSINESS:
			a.register(spot)
		if spot.kind=="folding":
			var info=e.lane.art.spec("folding")
			if info.has("seats"):seats[spot.tag]=info.seats

func state():
	return {"paid":earned.duplicate(),"round":shift,"chores":total,"tires":inflated,"barbecue":cook.state()}

func restore(d):
	if not d is Dictionary:d={}
	earned.clear()
	if d.get("paid") is Dictionary:
		for k in d.paid:
			if k is String and k.length()<=40:earned[k]=true
	shift=int(d.get("round",-1))
	total=maxi(0,int(d.get("chores",0)))
	inflated=clampf(float(d.get("tires",.0)),.0,600.)
	cook.restore(d.get("barbecue",{}))
	stop()

func stop():
	working={}
	remain=.0
	cook.clear()

func refresh():
	if w.night_count!=shift:
		shift=w.night_count
		earned.clear()

func ticket(item):
	return str(item.town)+"/"+item.kind

func paid(item):
	refresh()
	return earned.has(ticket(item))

func claim(item):
	refresh()
	earned[ticket(item)]=true
	total+=1

func fruit(item):
	return ["mandarin","banana","melon","coconut"][posmod(w.night_count+item.town,4)]

func prompt(spot):
	var id=spot.kind
	if id in TASKS or id=="locker":
		if paid(spot):return "E   "+spot.title+"    ·    今日已办"
	if id=="freezer":return "E   买一支冰棒   /   3 零件"
	if id=="produce":return "E   时令"+LABELS[fruit(spot)]+"   /   5 零件"
	if id=="tea":return "E   坐下品茶   /   "+("茶桌休息" if paid(spot) else "店家请客")
	if id=="repair":return "E   给单车打气    ·    骑行更省力"
	if id=="grill":return "E   "+spot.title+"   /   帮忙烤串"
	return "E   "+e.lane.BUSINESS[id]

func interact(item):
	var kind=item.kind
	if kind=="bike":return e.cycle.borrow(item)
	if kind in ["xiangqi","weiqi"]:return e.board.open(item)
	if kind=="grill":return cook.open(item)
	if g.hurt>0. or not working.is_empty():return true
	if kind=="booth":
		e.walks.goal=item.town
		e.atlas.destination=-1
		var spot=e.walks.locations[item.town]
		g.notice("路书已标记    /    "+spot.name+"    %d m"%roundi(g.player.position.distance_to(spot.at)),4.8)
		g.save()
		return true
	if kind in ["tea","beach","folding"]:
		if kind=="tea" and not paid(item):
			a.restore_meal(7.,78.)
			claim(item)
			g.notice("热茶一盏    /    恢复体力",3.)
		seat(item)
		return true
	if kind=="freezer":
		if g.spend(3):
			a.restore_meal(7.,36.)
			g.sound("place",-6,1.38)
			g.notice("咬一口冰棒    ·    +7 生命   +36 体力")
		return true
	if kind=="produce":
		if g.spend(5):
			var k=fruit(item)
			a.trade.receive(k)
			g.notice("买到了"+LABELS[k]+"    /    回家在桌边吃")
			g.sound("ping",-10.,1.17)
		return true
	if paid(item) and kind!="repair":
		g.notice("今天这份已经领过了。明天再来吧。")
		return true
	if kind=="locker":
		var note=PACKAGES[posmod(w.night_count*3+item.town,PACKAGES.size())]
		claim(item)
		for j in note[3]:a.trade.receive(note[2])
		g.warning(note[0]+"   /   "+LABELS[note[2]]+" ×"+str(note[3]))
		g.notice(note[1],5.7)
		g.sound("metal",-13,1.52)
		g.save()
		return true
	if kind in TASKS:
		if kind in ["drying","fish"] and w.weather.level>.36:
			g.notice("雨还没停。等天晴了再来翻晒。")
			return true
		working=item
		from=g.player.position
		duration=TASKS[kind][2]
		remain=duration
		g.notice(TASKS[kind][1],duration)
		g.sound("place",-12.,1.08)
	return true

func seat(item):
	var kind=item.kind
	var local=Vector3.ZERO
	var spin=item.axis
	if kind=="tea":
		var side=signf((spin.inverse()*(g.player.position-item.origin)).x)
		if side==.0:side=1.
		local=Vector3(1.026*side,.0,.0)
		spin*=Basis(Vector3.UP,-PI*.5*side)
	elif kind=="beach":
		local=e.lane.art.spec("beach").lookout-Vector3.UP*.462
	elif kind=="folding":
		local=seats.get(item.tag,[Vector3.ZERO])[0]
		local.y=.0
		var best=INF
		for spot in seats.get(item.tag,[]):
			var d=g.player.position.distance_squared_to(item.origin+spin*spot)
			if d<best:
				local=Vector3(spot.x,.0,spot.z)
				best=d
	var p=item.origin+item.axis*local
	a.sit_down({"pos":item.pos,"frame":Transform3D(spin,p),"type":"furniture"})

func complete():
	var item=working
	working={}
	var k=item.kind
	if k=="repair":
		inflated=600.
		g.notice("胎压合适    /    接下来 10 分钟骑行更省力")
	else:
		if paid(item):return
		var row=TASKS[k]
		claim(item)
		var line=""
		if row[3]!="":
			a.pantry.add(row[3],row[4])
			line="   ·   "+LABELS[row[3]]+" ×"+str(row[4])
		g.scrap+=row[5]
		g.points(12)
		g.notice("搭把手的谢礼    /    +%d 零件"%row[5]+line,3.8)
	g.sound("ping",-8.,1.18)
	g.save()

func step(dt):
	if e.cycle.moving:inflated=maxf(.0,inflated-dt)
	if working.is_empty():return
	if g.player.position.distance_squared_to(from)>.25 or g.hurt>0. or g.shot_time>.0 or not a.options():
		working={}
		g.notice("暂停帮工。",1.3)
		return
	remain-=dt
	if remain<=.0:complete()

func draw(u):
	if working.is_empty():return
	u.box(613,479,374,61,Color("0e2627e5"))
	u.txt(TASKS[working.kind][0]+"    %.1f s"%remain,800,507,18,u.WHITE,u.cn,1)
	u.bar(638,521,324,4,1.-remain/duration,u.AMBER)
