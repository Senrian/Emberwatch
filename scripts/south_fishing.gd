extends RefCounted
# Umihotaru day boat fishery. The same state drives the loan basket, hoist,
# visible catch and plated meal. Only handing over dinner consumes a day.
const Pier=preload("res://scripts/south_harbor.gd")
const Lugger=preload("res://scripts/south_lugger.gd")
const Inn=preload("res://scripts/south_inn.gd")
const Quay=preload("res://scripts/south_quay.gd")
const Porter=preload("res://scripts/south_porter.gd")
const HOME=Vector3(136.,9.,2544.)
const SHED=Vector3(71.936,Pier.DECK,2694.)
const SIGNAL=Vector3(138.773,Pier.DECK,2695.13)
const MOORINGS=[Vector3(82.674,-8.,2682.716),Vector3(90.926,-8.,2683.747),Vector3(76.549,-8.,2701.349)]
const OPEN=0
const LOAN=1
const WAITING=2
const HARVEST=3
const COOKED=4
const RISE=3.414
const SIMMER=4.581
var root
var w
var g
var pier
var fleet=[]
var shops=[]
var street
var hostess
var merchant
var porter
var quay
var signal_lit=false
var hauling=false
var amount=.0
var cargo=OPEN
var read=false
var last_meal=-1
var lit_once=false
var stock=0
var heat=.0
var fatigue=.0
var clock=.0
var reply=.0

func _init(world,ctx,botany):
	w=world
	g=w.g
	root=Node3D.new()
	ctx.add_child(root)
	root.name="Umihotaru"
	var jetty=Node3D.new()
	jetty.name="Pier"
	root.add_child(jetty)
	pier=Pier.new(jetty,w.places.k,w)
	for i in 3:
		var node=Node3D.new()
		node.name="FishingLugger"+str(i)
		root.add_child(node)
		fleet.append(Lugger.new(node,w.places.k,i,root,MOORINGS[i],[.051,3.158,PI*.457][i],[1.,.929,.691][i]))
	pier.set_signal(false)
	pier.tick(.0,true,.0,.0)
	for boat in fleet:boat.tick(.0,.0)
	street=Node3D.new()
	street.name="PortMarket"
	street.position=HOME
	root.add_child(street)
	var avenue=Node3D.new()
	avenue.name="PortLane"
	street.add_child(avenue)
	quay=Quay.new(avenue,w.places.k,botany)
	for i in 2:
		var shop=Node3D.new()
		shop.name="Ramen" if i else "Nets"
		street.add_child(shop)
		shops.append(Inn.new(shop,w.places.k,i==1))
	hostess=Porter.new(shops[1].root,w.places.k,3,Inn.CLERK)
	merchant=Porter.new(shops[0].root,w.places.k,5,Inn.CLERK)
	porter=Porter.new(street,w.places.k,2,Porter.PATROL[0])
	root.visible=false

func _fx(key,db,origin,scale=1.):
	if g.testing:return
	g.sound("south_"+key,db,scale,origin)

func inside(p):
	if p.z<2557. or p.z>2698.:return false
	if p.z<2582.:
		return shops[0].inside(p) or shops[1].inside(p)
	var delta=p-SHED
	return absf(delta.x)<3.06 and absf(delta.z)<3.36 and delta.y>-.3 and delta.y<3.58

func focus(p):
	if p.z<2556. or p.z>2702. or p.x<65. or p.x>167.:return ""
	if p.distance_squared_to(Pier.WINCH)<2.56*2.56:return "haul"
	if p.distance_squared_to(SIGNAL)<2.61*2.61:return "signal"
	if p.z>2686.:
		if inside(p):
			if p.x<71.756 and absf(p.z-SHED.z)<1.133:return "log"
			if p.x<74.171 and absf(p.z-SHED.z)>1.163:return "rest"
		return ""
	if p.z>2595.:return ""
	if porter.nearby(p,g.cam):return "porter"
	var i=1 if p.x>HOME.x else 0
	match shops[i].spot(p):
		"desk":
			if i==0:return "loan"
			return "stove"
		"sash":return "east" if i else "west"
	return ""

func _closed():
	return last_meal==w.night_count and cargo==OPEN

func _advice():
	if _closed():return "网笼已收，明天再来试一回。"
	match cargo:
		LOAN:return "顺着坡道下海。船屋旁的红绞盘上挂了第一笼鱼。"
		WAITING:return "网笼已经升起，别忘了在绞盘旁取鱼。"
		HARVEST:return "沿木栈道回到街上，找右手边海萤食堂的阿澪。"
		COOKED:return "面煮好了，回海萤食堂的柜台趁热吃。"
	return "先上蓝帘子的浦风渔具借鱼篓，再到海边红绞盘起笼。"

func prompt()->String:
	match focus(g.player.position):
		"porter":return "E   打听港口    /    "+porter.tag
		"signal":return "E   "+("熄灭引航灯" if signal_lit else "点亮引航灯")+"    /    朱桥 · 远津亭"
		"log":return "E   翻看航海日志    /    海上船屋"
		"rest":return "E   "+("已休息过，稍候 %d 秒"%ceili(fatigue) if fatigue>.0 else "在船铺上歇脚")+"    /    海上船屋"
		"haul":
			if hauling:return "绞盘收线    /    网笼  %d%%"%roundi(amount*100.)
			if cargo==WAITING:return "E   取出鲜鱼    /    带回海萤食堂"
			if cargo==LOAN:return "E   转动绞盘    /    把网笼提上来"
			return "E   查看绞盘    /    "+("今日已收网" if _closed() or cargo>=HARVEST else "需要借鱼篓")
		"loan":
			if cargo==OPEN and not _closed():return "E   向守借鱼篓    /    浦风渔具"
			return "E   找补网匠打听    /    浦风渔具"
		"stove":
			if heat>.0:return "鱼汤咕嘟作响    /    还要 %d 秒"%ceili(heat)
			if cargo==HARVEST:return "E   下鱼熬汤，煮面    /    海萤食堂"
			if cargo==COOKED:return "E   端走鱼汤面，分给船员    /    补充口粮"
			return "E   和阿澪交谈    /    海萤食堂"
		"east":return "E   "+("关窗" if shops[1].aired else "开窗")+"    /    海萤食堂"
		"west":return "E   "+("关窗" if shops[0].aired else "开窗")+"    /    浦风渔具"
	return ""

func interact()->bool:
	var p=g.player.position
	var what=focus(p)
	if what=="":return false
	var save=false
	match what:
		"porter":
			porter.talk(4.132)
			var message="朱桥尽头有盏引航灯。趁天还没黑，替我点上吧。" if _closed() and not signal_lit else _advice()
			g.notice(porter.tag+"    /    "+message,4.861)
		"east","west":
			var room=shops[1 if what=="east" else 0]
			room.aired=not room.aired
			_fx("slide",-7.,p,1.207)
			if room.aired:_fx("furin",-9.,p,.896)
		"loan":
			merchant.talk(3.851)
			if not _closed() and cargo==OPEN:
				cargo=LOAN
				save=true
				_fx("stamp",-13.,p,.733)
				g.notice("借到鱼篓    /    沿街往南上栈道。下海后右转，到船屋旁转红绞盘。",5.851)
			else:g.notice(merchant.tag+"    /    "+_advice(),4.657)
		"haul":
			if hauling:return true
			if cargo==LOAN:
				hauling=true
				amount=.0
				_fx("winch",-8.,Pier.WINCH)
				g.notice("绞盘开始收线，网笼出水后再按 E 收鱼。",3.172)
			elif cargo==WAITING:
				cargo=HARVEST
				_fx("splash",-9.,Pier.WINCH)
				save=true
				g.notice("取到四尾鲜鱼    /    沿栈道回街上，右手边红帘子的海萤食堂等着开火。",5.231)
			else:g.notice("船上字条    /    "+_advice(),4.683)
		"stove":
			if heat>.0:return true
			hostess.talk(3.748)
			if cargo==HARVEST:
				heat=SIMMER
				_fx("stockpot",-7.,p)
				g.notice("阿澪    /    先煎出香气，加水滚沸，最后把面放进鱼汤里。",4.013)
			elif cargo==COOKED:
				cargo=OPEN
				last_meal=w.night_count
				stock+=1
				save=true
				g.stamina=100.
				var message="鱼汤面上桌    /    船员分走了三碗，剩下的一碗留给你。"
				if g.camp.enabled:
					g.camp.d.food+=2
					g.camp.d.hunger=minf(100.,g.camp.d.hunger+46.)
					g.camp.d.thirst=minf(100.,g.camp.d.thirst+24.)
					message+="    ·    口粮 +2"
				_fx("tea",-8.,p,.764)
				g.notice(message,4.336)
			else:g.notice(hostess.tag+"    /    "+_advice(),4.591)
		"signal":
			signal_lit=not signal_lit
			pier.set_signal(signal_lit)
			_fx("coin",-14.,SIGNAL,.782)
			reply=1.127 if signal_lit else .0
			if signal_lit and not lit_once:
				lit_once=true
				save=true
				if g.camp.enabled:g.camp.d.food+=1
				g.notice("引航灯亮了，渔船鸣笛致谢。"+("  船队送来口粮 +1" if g.camp.enabled else ""),4.219)
			else:g.notice("远津亭    /    "+("海上亮起归航的灯。" if signal_lit else "引航灯已熄灭。"))
		"log":
			read=true
			_fx("stamp",-16.,p,.765)
			g.notice("航海日志    /    「雾里什么都看不见。过了朱桥，远津亭那盏小灯就能把人领回来。」",5.283)
		"rest":
			if fatigue>.0:return true
			fatigue=73.
			g.stamina=100.
			_fx("splash",-23.,SHED,.741)
			g.notice("海上船屋    /    躺了一会，听见水拍在船舷。体力已恢复。",3.582)
	if save:g.save()
	return true

func step(dt,at,t,night):
	clock=t
	var near=at.distance_squared_to(Vector3(95.,.0,2675.))
	var enabled=near<610.*610.
	if root.visible!=enabled:root.visible=enabled
	fatigue=maxf(.0,fatigue-dt)
	if active_action():_progress(dt,at)
	if near>214.*214.:return
	if near<178.*178.:
		pier.tick(amount,cargo<=WAITING,t,night)
		for boat in fleet:boat.tick(t,night)
	var close=at.distance_squared_to(HOME+Vector3(.0,.0,29.133))
	if close<96.*96.:
		quay.tick(t,night,w.hour)
		for inn in shops:inn.tick(dt,t,night,at,cargo,heat)
		hostess.prepare(dt,t,heat>.0,shops[1],at)
		merchant.tick(dt,t,at)
		porter.tick(dt,t,at)

func active_action():
	return hauling or heat>.0 or reply>.0 or (amount>.0 and cargo!=WAITING)

func _progress(dt,at):
	if hauling:
		amount=minf(1.,amount+dt/RISE)
		if amount>=1.:
			hauling=false
			cargo=WAITING
			if at.distance_squared_to(Pier.WINCH)<18.*18.:_fx("splash",-9.,Pier.WINCH,1.127)
	elif amount>.0 and cargo!=WAITING:amount=maxf(.0,amount-dt*.663)
	if heat>.0:
		heat=maxf(.0,heat-dt)
		if heat<=.0:
			cargo=COOKED
			if at.distance_squared_to(shops[1].root.global_position)<11.*11.:_fx("suzu",-14.,at,1.227)
	if reply>.0:
		reply=maxf(.0,reply-dt)
		if reply<=.0:_fx("fogsignal",-12.,MOORINGS[1]+Vector3.UP*3.624)

func stop():
	reply=.0
	for actor in [hostess,merchant,porter]:actor.reset()

func state():
	return {"phase":cargo,"lift":amount,"hauling":hauling,"heat":heat,"meal":last_meal,"served":stock,"lantern":signal_lit,"reward":lit_once,"log":read,"rest":fatigue,"east":shops[1].aired,"west":shops[0].aired}

func restore(data):
	if not data is Dictionary:data={}
	cargo=clampi(int(data.get("phase",OPEN)),OPEN,COOKED)
	hauling=cargo==LOAN and bool(data.get("hauling",false))
	amount=clampf(float(data.get("lift",.0)),.0,1.) if hauling else (1. if cargo==WAITING else .0)
	heat=clampf(float(data.get("heat",.0)),.0,SIMMER) if cargo==HARVEST else .0
	last_meal=maxi(-1,int(data.get("meal",-1)))
	stock=maxi(0,int(data.get("served",0)))
	fatigue=clampf(float(data.get("rest",.0)),.0,73.)
	read=bool(data.get("log",false))
	signal_lit=bool(data.get("lantern",false))
	lit_once=bool(data.get("reward",false)) or signal_lit
	shops[1].aired=bool(data.get("east",false))
	shops[0].aired=bool(data.get("west",false))
	for shop in shops:shop.tick(.0,clock,w.land.night,g.player.position,cargo,heat,true)
	pier.set_signal(signal_lit)
	pier.tick(amount,cargo<=WAITING,clock,w.land.night)
