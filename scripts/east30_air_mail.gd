extends RefCounted
# Commercial mail is loaded at a public counter and collected in person.
# A map hop reissues the bag at its original desk. The older relief crates
# remain a separate payload, with their existing capacity and controls.
const F=preload("res://scripts/east30_airfield.gd")
const Sites=preload("res://scripts/east29_sites.gd")
enum { EMPTY, SEALED, AIRBORNE, DELIVER }
const LOADS={
	45:"气象记录纸",54:"牧场奶酪",46:"早市香米",64:"海盐柠檬",
	56:"旅舍明信片",65:"灯塔维修件"
}
# Each direction has a different view. All six subjects are within
# 800 metres of the corresponding automatic approach in the sim.
const PLATES={45:211,54:205,46:217,64:218,56:210,65:208}
const LOCK=.67
const RANGE=1161.
const SHORT={4:"澄湾",5:"白帆湖",6:"西屿"}
var stage=EMPTY
var start=-1
var end=-1
var plate=-1
var loaded=false
var signed=false
var focus=.0
var point=Vector3.ZERO
var total=0
var collection=0
var stamp=0
var tip_time=.0
var distance=.0
var distance_to_plate=INF
var announced=false

func candidate(air,id):
	if air.choice in [4,5,6] and air.choice!=id:return air.choice
	for step in [1,2]:
		var option=4+posmod(id-4+step,3)
		if (collection&_mask(id,option))==0:return option
	return 4+posmod(id-3+total%2,3)

func _mask(a,b):
	return 1<<((a-4)*3+b-4)

func _label(id):
	return SHORT.get(id,"机场")

func _reward():
	if stage==EMPTY:return 0
	return (42 if start+end==9 else 48 if start+end==10 else 63)+(20 if signed else 0)+(11 if (collection&_mask(start,end))==0 else 0)

func _coordinate(air):
	plate=PLATES[10*start+end]
	var q=Sites.pos(plate)
	point=Vector3(q.x,air.w.height(q.x,q.y)+(42. if plate==205 else 4.),q.y)

func state():
	return {"stage":stage,"start":start,"end":end,"loaded":loaded,"plate":signed,"total":total,"collection":collection,"distance":distance}

func restore(air,data):
	stage=EMPTY
	loaded=false
	signed=false
	focus=.0
	distance=.0
	announced=false
	distance_to_plate=INF
	if not data is Dictionary:data={}
	total=maxi(0,int(data.get("total",0)))
	collection=int(data.get("collection",0))&511
	start=int(data.get("start",-1))
	end=int(data.get("end",-1))
	if not LOADS.has(10*start+end) or not start in [4,5,6] or not end in [4,5,6]:return
	stage=clampi(int(data.get("stage",EMPTY)),EMPTY,DELIVER)
	signed=bool(data.get("plate",false))
	loaded=bool(data.get("loaded",false))
	distance=maxf(.0,float(data.get("distance",.0)))
	if not is_finite(distance):distance=.0
	if stage==AIRBORNE and not air.w.flight.active:stage=SEALED
	_coordinate(air)

func reset_trip():
	loaded=false
	focus=.0
	distance=.0
	if stage==AIRBORNE:stage=SEALED

func prompt(air,id):
	if stage==EMPTY:
		var destination=candidate(air,id)
		return "领航邮袋    /    %s → %s    %s"%[_label(id),_label(destination),LOADS[id*10+destination]]
	if stage==DELIVER:
		if id==end:return "交寄 "+LOADS[start*10+end]+"    /    零件 +%d"%_reward()
		return "收件柜台在"+_label(end)+"机场"
	if id!=start:return "请从"+_label(start)+"机场起飞运抵"+_label(end)
	return "暂存邮袋    /    取消本程，可重新选目的地"

func interact(air,id):
	var g=air.g
	if stage==EMPTY:
		start=id
		end=candidate(air,id)
		_coordinate(air)
		air.dispatch(id)
		air.pick(end)
		stage=SEALED
		signed=false
		announced=false
		focus=.0
		loaded=false
		tip_time=.0
		distance_to_plate=INF
		distance=.0
		g.sound("load",-6,1.21)
		g.notice("%s装机  ·  飞往%s    /    W 起飞后 G 导航    ·   途中可拍%s"%[LOADS[start*10+end],_label(end),Sites.name_of(plate)],5.1)
	elif stage==DELIVER and id==end:
		var n=_reward()
		var mask0=_mask(start,end)
		var first=(collection&mask0)==0
		collection|=mask0
		total+=1
		g.scrap+=n
		g.points(84+(36 if signed else 0))
		stamp+=1
		stage=EMPTY
		g.sound("ping",-5,1.29)
		var certificate="    ·    新航戳" if first else ""
		if first and collection==238:certificate="    ·    六线航戳集齐"
		g.notice("%s签收    /    第 %d 袋    零件 +%d%s"%[LOADS[start*10+end],total,n,certificate],4.21)
	elif stage==SEALED and id==start:
		stage=EMPTY
		air.pick(id)
		g.notice("已退回邮袋   ·   可先在舆图选机场，再取指定航线的邮袋")
	else:
		g.notice(prompt(air,id))
		return true
	g.save()
	return true

func target(f):
	if stage!=AIRBORNE or signed or f.searchlight or f.survey or f.orbiting or f.grounded:return null
	if f.pos.distance_squared_to(point)>RANGE*RANGE or f.agl<36.:return null
	return point

func step(air,dt):
	if stage==EMPTY or stage==DELIVER:return
	var f=air.w.flight
	if not f.active:return
	if stage==SEALED:
		if f.grounded:
			if F.runway(f.pos)==start:loaded=true
		elif loaded:
			stage=AIRBORNE
			air.pick(end)
			air.g.notice("航邮目的地   /   "+air.TITLES[end]+"    ·    G 自动进近    右键沿途航拍",3.64)
			air.g.save()
		return
	if not f.grounded:
		distance+=f.speed*dt
		distance_to_plate=f.pos.distance_to(point)
		if signed:return
		var lock=target(f)
		if lock!=null and not announced:
			announced=true
			air.g.sound("ping",-13,1.17)
		if lock!=null and f.scanning and not f._payload_tracking:
			var aim=air.g.cam.global_position.direction_to(point)
			if (-air.g.cam.global_basis.z).dot(aim)>.981:
				focus=minf(LOCK,focus+dt)
				if focus>=LOCK:
					signed=true
					air.g.sound("click",-4,1.06)
					air.g.notice(Sites.name_of(plate)+"航拍已随信封存   ·   交寄时额外 +20 零件",3.42)
					air.g.save()
				return
		focus=maxf(.0,focus-dt*1.4)
		return
	if f.speed>.51 or F.runway(f.pos)!=end or distance<900.:return
	stage=DELIVER
	loaded=false
	air.g.sound("ping",-8,1.31)
	air.g.notice("航邮到站   ·   前往 02 货运柜台交寄，领取 %d 零件"%_reward(),4.44)
	air.g.save()

func stamps():
	var learned=0
	for code in LOADS:
		if collection&_mask(floori(code*.1),code%10):learned+=1
	return learned

func draw(ui,f):
	if stage==EMPTY or f.searchlight or f.survey:return
	var icon=Color("82dbca")
	var title="航邮     "+_label(start)+" → "+_label(end)+"    ·    %d/6"%stamps()
	var hint=LOADS[10*start+end]+"    /   "+("W 起飞" if stage==SEALED else "G 导航")
	if stage==AIRBORNE:
		if signed:hint="航拍已附    ·    交寄额外 +20"
		elif distance_to_plate<=RANGE:hint="按住右键航拍  "+Sites.name_of(plate)
		elif is_finite(distance_to_plate):hint="%s    %.1f km"%[Sites.name_of(plate),distance_to_plate*.001]
	if stage==DELIVER:hint="02 货运柜台   ·   交寄 +%d"%_reward()
	ui.box(48,161,323,93,Color("08191fe1"))
	ui.box(48,161,4,93,icon)
	ui.txt(title,66,194,19,ui.WHITE)
	ui.txt(hint,66,228,17,icon)
	if focus>.0:ui.bar(65,237,283,4,focus/LOCK,ui.AMBER)
