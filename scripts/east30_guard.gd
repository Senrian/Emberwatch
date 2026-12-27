extends RefCounted
# Mountain gates and Jinjiang share traffic rules but use independent
# power, access and sentry settings. Never persist a moving collision body.
const LABELS=["待命","近门拦截","外围警戒"]
const RADII=[0.,17.,29.]
var e
var g
var w
var walls
var gates=[]
var rescue
var selected
var note=""
var settings={}
var awake=false
var elapsed=.0

func _init(host):
	e=host
	w=e.w
	g=e.g
	walls=preload("res://scripts/east30_wall.gd").new(host)
	walls.precinct(224,20)
	walls.precinct(227,23)
	gates=walls.gates
	rescue=preload("res://scripts/east30_rearguard.gd").new(self)
	restore({})

func state():
	return settings.duplicate(true)

func restore(data):
	settings.clear()
	for id in [224,227]:
		var v=data.get(id,{}) if data is Dictionary else {}
		if not v is Dictionary:v={}
		settings[id]={
			"policy":clampi(int(v.get("policy",1)),0,2),
			"installed":bool(v.get("installed",false)),
			"cell":clampf(float(v.get("cell",96.)),0.,176. if v.get("installed",false) else 96.),
			"patrol":bool(v.get("patrol",true)),
			"trips":maxi(0,int(v.get("trips",0))),
			"best":maxi(0,int(v.get("best",0))),
			"last":int(v.get("last",-1)),
			"shots":clampi(int(v.get("shots",0)),0,100000000),
			"visits":clampi(int(v.get("visits",0)),0,100000000)}
	stop()

func stop():
	rescue.stop()
	awake=false
	selected=null
	for a in gates:
		a.hold=.0
		a.shown=false
		for post in a.posts:
			post.node.visible=false
			post.flash.visible=false
			post.load=0
		move(a,.0,true)

func move(a,amount,force=false):
	if not force and a.lift==amount:return
	a.lift=amount
	var offset=(a.h+.08)*smoothstep(.0,1.,amount)
	a.leaves[0].position.x=-offset
	a.leaves[1].position.x=offset
	if force:
		for leaf in a.leaves:leaf.force_update_transform()
	var green=amount>.82
	if green!=a.green or force:
		a.green=green
		var m=g.k.uniform("64f5c1" if green else "fc4e30",0,.3,2.4)
		for led in a.lamp:led.material_override=m

func passage(a,p):
	if absf(p.y)>5.1:return false
	var broad=absf(p.x)<a.h+2.
	if broad:
		# A stationary person on the threshold always has priority. A fast
		# motorbike gets more advance notice than a pedestrian.
		var r=11. if settings[a.id].patrol else 5.6
		if w.riding():r=43.
		if absf(p.z)<r:return true
	if a.id!=227:return false
	var t=e.traffic
	if t.country:
		for v in t.country.near:
			var delta=v.p-w.xy(a.mat.origin)
			if absf(delta.x)<a.h+1. and absf(delta.y)<33.+v.half:return true
	for car in t.cars:
		if absf(car.pos.x-a.mat.origin.x)>a.h+1.:continue
		if absf(car.pos.z-a.mat.origin.z)<27.:return true
	return false

func update(a,dt,snap=false):
	var p=a.inv*g.player.position
	var close_enough=absf(p.x)<115. and absf(p.z)<127. and absf(p.y)<56.
	if close_enough!=a.shown:
		a.shown=close_enough
		for post in a.posts:post.node.visible=a.shown
	if not a.shown:
		if a.lift>.0 or a.hold>.0:
			move(a,.0)
			a.hold=.0
		return
	var opt=settings[a.id]
	var opens=passage(a,p) or rescue.open_gate(a)
	if opens:
		if a.hold<=.0 and a.lift<.01 and not snap:
			opt.visits+=1
			g.sound("metal",-13,.78,a.mat.origin)
		a.hold=2.25
	else:a.hold=maxf(.0,a.hold-dt)
	var aim=1. if a.hold>.0 else .0
	if snap or (opens and absf(p.x)<a.h+.7 and absf(p.z)<2.65):
		# Also covers a saved game restored between the two leaves.
		move(a,aim)
	else:
		if not aim and a.lift==1.:g.sound("metal",-17,.68,a.mat.origin)
		move(a,move_toward(a.lift,aim,dt*(1.45 if opens else .7)))
	for post in a.posts:
		post.range=maxf(1.,RADII[opt.policy]-3.*w.outpost.tier)
		var powered=opt.policy>0 and opt.cell>=1.
		var barrel=post.load
		w.outpost.scan(post,dt,3,powered)
		if post.load!=barrel:
			opt.cell=maxf(.0,opt.cell-1.)
			opt.shots+=1
			if opt.cell<1.:g.notice(a.title+"    /    哨炮正在充电，门禁照常工作")

func prime():
	for a in gates:update(a,.0,true)
	awake=true

func step(dt):
	rescue.step(dt)
	var p=g.player.position
	if absf(p.x-10112.)>338. or p.z< -246. or p.z>1800.:
		if awake:stop()
		return
	awake=true
	elapsed+=dt
	if elapsed>.33:
		walls.k.lit(1.-w.land.night)
		for id in settings:
			var v=settings[id]
			var feed=(1.-w.land.night)*(.872 if v.installed else .38)+.11
			v.cell=minf(capacity(v),v.cell+feed*elapsed)
		elapsed=.0
	for a in gates:update(a,dt)

func capacity(v):
	return 176. if v.installed else 96.

func closest(desk=false):
	if not awake or w.riding():return null
	for a in gates:
		if not a.shown:continue
		if desk and g.player.position.distance_squared_to(a.desk)<7.29:return a
		if not desk and g.player.position.distance_squared_to(a.mat.origin)<27.*27.:return a
	return null

func prompt():
	if rescue.active:return ""
	var a=closest(true)
	return ("E   "+a.title+"值班室    /    哨炮与通行") if a else ""

func menu(desk=false):
	if rescue.active:
		if desk:return false
		selected=rescue.gate
		note="按 6 呼叫后援，当前接应将结束。按 J 回到战斗。"
		g.menu("checkpoint")
		return true
	var a=closest(desk)
	if not a or w.in_battle() or g.building:return false
	selected=a
	note=""
	g.menu("checkpoint")
	return true

func key(code):
	if code in [KEY_ESCAPE,KEY_J,KEY_E]:g.menu("")
	if code>=KEY_1 and code<=KEY_6:action("gate_"+str(code-KEY_0))

func action(opt):
	if not selected or opt=="gate_back":
		g.menu("")
		return
	var v=settings[selected.id]
	match opt:
		"gate_6":
			if selected.id!=227:return
			if rescue.active:
				g.menu("")
				rescue.leave("help")
			else:rescue.start(selected)
			return
		"gate_1":
			v.policy=(v.policy+1)%3
			note=["哨炮休眠。值班员和感应门继续工作。","只在离哨炮 17 米以内开火。","将防御范围扩大到 29 米。"][v.policy]
		"gate_2":
			if v.cell>=capacity(v)-.5:note="电池已充满。"
			elif g.spend(6):
				v.cell=capacity(v)
				note="接通备用电源。"
			else:note="检修电池需要 6 零件。"
		"gate_3":
			if v.installed:note="已接入太阳能。夜里由值班室小功率供电。"
			elif g.spend(48):
				v.installed=true
				v.cell=capacity(v)
				note="蓄电上限升至 176。日间充电更快。"
			else:note="加装太阳能需要 48 零件。"
		"gate_4":
			v.patrol=not v.patrol
			note="步行到 11 米处开门。" if v.patrol else "走到 5.6 米内才开门。车辆仍有优先权。"
		"gate_5":
			if g.spend(12):
				g.kits+=1
				g.ammo[0]+=54
				note="领到一包急救用品和 54 发弹药。"
			else:note="兑换急救包与弹药需要 12 零件。"
		_:return
	g.sound("click",-6)
	if not rescue.active:g.save()

func draw(u):
	if not selected:return
	var v=settings[selected.id]
	var n="松岭林场   /   "+selected.title if selected.id==227 else "锦江织造   /   家属院北门"
	u.box(0,0,1600,900,Color("03151ac2"))
	u.box(293,112,1014,676,Color("112528fa"))
	u.box(293,112,1014,5,u.GREEN)
	u.txt(n,339,182,34,u.WHITE)
	u.txt("值班室     ·     "+w.time_text()+"     /     零件  "+("∞" if g.cheats[2] else str(g.scrap)),1256,177,19,u.AMBER,u.cn,2)
	u.txt("南北两岗共用电网" if selected.id==227 else "居民区专线",341,228,20,u.ASH)
	u.txt("放行  %d 次    /    哨炮射击  %d 次"%[v.visits,v.shots],1256,228,19,u.ASH,u.cn,2)
	u.box(340,259,920,91,Color("0a191e"))
	u.txt("哨炮电量    %d / %d"%[int(v.cell),int(capacity(v))],360,295,21,u.WHITE)
	u.txt("每发消耗一格，白天充电更快，断电时仍可通行。",1240,295,18,u.ASH,u.cn,2)
	u.box(361,315,879,8,Color("2e4043"))
	u.box(361,315,879*v.cell/capacity(v),8,u.GREEN if v.cell>10. else u.AMBER)
	var buttons=["射击规则    /    "+LABELS[v.policy],"应急充电    /    6 零件","太阳能已安装" if v.installed else "太阳能增容    /    48 零件","步行开门    /    "+("远距" if v.patrol else "近距"),"医疗与弹药    /    12 零件"]
	for i in 5:u.btn("gate_"+str(i+1),buttons[i],340+(i%2)*470,379+floorf(i*.5)*78,450,64,false,str(i+1),20)
	if selected.id==227:
		u.btn("gate_6","呼叫后援    /    交班" if rescue.active else "接应巡山队    /    双人护送",810,535,450,64,true,"6",20)
		u.btn("gate_back","返回",1050,701,210,49,false,"ESC",19)
	else:u.btn("gate_back","返回",810,535,450,64,true,"ESC",20)
	u.txt(note if note else "哨炮只拦截射程内可见的敌人。沿楼梯走上守卫台，可亲自支援。",340,662,19,u.GREEN)
	if selected.id==227:
		u.txt("接应成功 %d 次    ·    最佳 %d    ·    "%[v.trips,v.best]+("今日已领奖" if v.last==w.night_count else "今日首次有医疗包和零件"),340,732,18,u.ASH)
	else:u.txt("车辆提前开门    /    门下有人时暂停关门    /    离开控制台后恢复时间",340,725,18,u.ASH)
