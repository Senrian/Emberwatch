extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
const Guide=preload("res://scripts/east29_traffic_soundings.gd")
const RAFTS=Guide.RAFTS
const SOURCE="res://assets/east29_traffic/shore.res"
const TRADES=["oyster","ice","cage","ice","oyster"]
const LINES=[
	"这批蚝刚起水，垫好碎冰了。椰影海岸那家店等着今晚开蒸。",
	"船上有空位吗？这一箱白鲳送到芦湾，别让冰化光了。",
	"青斑起网了。渔火埠有人等着接鱼，赶得上这一趟吗？",
	"蚝湾收工了，一箱鲭鱼送到村里，晚上大伙儿添个菜。",
	"海水回暖，潮汐港在试养三倍体生蚝，帮忙把这批蚝苗捎过去。"]
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ARRIVE=38.
const PRIORITY=.357
var seeking=-1
var dialog=-1
var nearest=-1
var near_dist=INF
var day=-1
var signed=[]
var cargo=-1
var left=.0
var allowance=.0
var seconds=.0
var total=0
var best={}
var node
var bundle
var loading=false
var sector=Vector2.INF
var within=INF
var moored=[]
var sheds=[]
var gulls=[]
var coolers=[]
var aloft=.0
var notice=""
var net_crew

func init_scene(b):
	if node:return
	if not bundle:return
	node=Node3D.new()
	node.name="东海渔排"
	b.world.root.add_child(node)
	for i in RAFTS.size():
		var row=RAFTS[i]
		var shed=Node3D.new()
		shed.name=row.name
		node.add_child(shed)
		var base=_model(b,shed,"raft",438.)
		base.set_instance_shader_parameter("paint",Color(row.body).srgb_to_linear())
		_model(b,shed,TRADES[i],246.)
		var sign=Node3D.new()
		shed.add_child(sign)
		if b.world.places and b.world.places.k:
			var font=b.world.places.k.font
			b.cutter.title(sign,row.name+"    ·    鲜货补给",font,Vector3(.0,2.917,1.712),Vector3.ZERO,.318,"f8eece")
			b.cutter.title(sign,"请往正面靠船",font,Vector3(.0,1.283,1.211),Vector3.ZERO,.193,"f5f0ce")
		sheds.append(shed)
		shed.position=row.p
		shed.rotation.y=row.yaw
	for j in Guide.MOORINGS.size():
		var spec=Guide.MOORINGS[j]
		var kind=int(spec.w)
		var craft=_model(b,node,"skiff_"+str(kind),413.)
		craft.position=Vector3(spec.x,-8.,spec.y)
		craft.rotation.y=spec.z
		moored.append(craft)
	for j in 12:
		var bird=_model(b,node,"bird",161.)
		var wing_l=_model(b,bird,"wing",161.)
		var wing_r=_model(b,bird,"wing",161.)
		wing_l.position=Vector3(-.059,.023,.0)
		wing_r.position=Vector3(.059,.023,.0)
		bird.visible=false
		gulls.append([bird,wing_l,wing_r])
	for id in b.Hydro.LOOP:
		var cooler=_model(b,b.fleet[id],"cooler",73.)
		cooler.position=Vector3(.0,.579,1.231)
		cooler.visible=false
		coolers.append(cooler)

func _model(b,parent,key,reach):
	var part=MeshInstance3D.new()
	part.mesh=bundle.get_meta(key)
	part.material_override=b.cutter.finish
	part.visibility_range_end=reach
	part.visibility_range_end_margin=reach*.08
	parent.add_child(part)
	return part

func _people(b):
	if net_crew or not b.cutter.backdrop:return
	net_crew=true
	for j in sheds.size():
		var body=MeshInstance3D.new()
		body.mesh=b.cutter.backdrop.get_meta("traveller" if j==1 else "reader")
		body.position=Vector3(.0,1.441,-.207)
		body.rotation.y=PI+.072
		body.visibility_range_end=82.
		sheds[j].add_child(body)
	for i in moored.size():
		var spec=Guide.MOORINGS[i]
		if spec.w==2. or (spec.w==1. and i%3!=0):continue
		var body=MeshInstance3D.new()
		body.mesh=b.cutter.backdrop.get_meta("reader" if spec.w==0. else "traveller")
		body.position=Vector3(.0,.581,-.988)
		body.rotation.y=-.574
		body.visibility_range_end=72.
		moored[i].add_child(body)

func state():
	return {"day":day,"signed":signed.duplicate(),"cargo":cargo,"target":seeking,"left":left,"allowance":allowance,"time":seconds,"total":total,"best":best.duplicate()}

func valid(i):return i>=0 and i<RAFTS.size()

func restore(b,snapshot):
	if not snapshot is Dictionary:snapshot={}
	reset()
	day=int(snapshot.get("day",-1))
	signed.clear()
	if snapshot.get("signed") is Array:
		for index in snapshot.signed:
			var i=int(index)
			if valid(i) and i not in signed:signed.append(i)
	total=clampi(int(snapshot.get("total",0)),0,999999)
	best.clear()
	if snapshot.get("best") is Dictionary:
		for i in RAFTS.size():
			var value=float(snapshot.best.get(str(i),.0))
			if value>.0 and value<720.:best[str(i)]=value
	if not b.active or not b.motor():return
	var delivery=int(snapshot.get("cargo",-1))
	if valid(delivery):
		cargo=delivery
		allowance=clampf(float(snapshot.get("allowance",1.)),1.,840.)
		left=clampf(float(snapshot.get("left",.0)),.0,allowance)
		seconds=clampf(float(snapshot.get("time",.0)),.0,allowance)
	var target=int(snapshot.get("target",-1))
	if valid(target) and not b._assisted() and not b.fishery.active:route(b,target,false)

func reset():
	seeking=-1
	dialog=-1
	nearest=-1
	near_dist=INF
	cargo=-1
	left=.0
	allowance=.0
	seconds=.0
	notice=""
	for cooler in coolers:cooler.visible=false

func _closest(p):
	var i=-1
	var dist=INF
	for j in RAFTS.size():
		var d=RAFTS[j].p.distance_squared_to(p)
		if d<dist:
			dist=d
			i=j
	return i

func _day(b):
	if day==b.world.night_count:return
	day=b.world.night_count
	signed.clear()

func _display_box(b):
	for j in coolers.size():coolers[j].visible=cargo>=0 and b.active and b.Hydro.LOOP[j]==b.port

func _animate(b,dt):
	var p=b.g.player.position
	for i in moored.size():
		var boat=moored[i]
		if boat.position.distance_squared_to(p)>448.*448.:continue
		var spec=Guide.MOORINGS[i]
		var t=b._clock*.875+spec.z*3.157
		boat.position=Vector3(spec.x+.367*sin(t*.216),-7.993+b._wave_at(boat.position),spec.y+.518*cos(t*.37))
		boat.rotation=Vector3(.046*sin(t),spec.z+.094*sin(t*.327),.043*cos(t*1.68))
	for j in sheds.size():
		var shed=sheds[j]
		if shed.position.distance_squared_to(p)>518.*518.:continue
		var t=b._clock+j*4.713
		var yaw=RAFTS[j].yaw
		shed.position.y=-8.+b._wave_at(shed.position)*.534
		shed.basis=Basis(UP,yaw)*Basis(X,.0057*sin(t*1.148))*Basis(Z,.0048*cos(.911*t))
	_display_box(b)
	_people(b)
	_birds(b,p,dt)

func _birds(b,p,dt):
	var at=RAFTS[_closest(p)].p
	var reach=at.distance_squared_to(p)
	for j in b.Nets.GROUND.size():
		var ground=b.Nets.GROUND[j][1]
		var d=ground.distance_squared_to(p)
		if d<reach:
			at=ground
			reach=d
	if reach>208.*208.:
		if aloft>.0:
			for bird in gulls:bird[0].visible=false
		aloft=.0
		return
	aloft+=dt
	for j in gulls.size():
		var body=gulls[j][0]
		var s=1. if j%3!=1 else -1.
		var t=b._clock+3.16*sin(j*7.421)
		var radius=12.52+4.116*j
		var speed=6.51+2.137*sin(j*5.8141)
		var a=t*speed/radius*s+j*2.76
		var radial=Vector3(cos(a),.0,sin(a))
		var h=7.84+j*.466+3.3*sin(t*.263+j)
		if j>4:h-=8.82*pow(maxf(.0,cos(.437*t+j*3.8)),12.)
		var location=at+radial*radius+UP*maxf(1.25,h)
		body.position=location
		body.visible=true
		var ahead=Vector3(-radial.z*s,.076*cos(t*.513+j*1.91),radial.x*s)
		body.basis=Basis.looking_at(ahead,UP)*Basis(Z,-s*.221+sin(t*.667)*.081)
		var flap=.145+.593*sin(t*(7.94+.243*j))*smoothstep(-.53,.81,sin(t*1.55+j))
		gulls[j][1].basis=Basis(Z,-flap).scaled_local(Vector3(-1.,1.,1.))
		gulls[j][2].basis=Basis(Z,flap)

func _poll_shore():
	if not loading:return
	var state=ResourceLoader.load_threaded_get_status(SOURCE)
	if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	loading=false
	if state==ResourceLoader.THREAD_LOAD_LOADED:bundle=StreamJobs.take(SOURCE)

func _approach(b,p,active):
	var at=Vector2(p.x,p.z)
	if sector.distance_squared_to(at)>64.*64.:
		sector=at
		within=INF
		for row in RAFTS:within=minf(within,at.distance_squared_to(Vector2(row.p.x,row.p.z)))
		for v in Guide.MOORINGS:within=minf(within,at.distance_squared_to(Vector2(v.x,v.y)))
	if not active and within>1084.*1084.:return false
	if not bundle and not loading:
		if ResourceLoader.has_cached(SOURCE):bundle=load(SOURCE)
		else:loading=StreamJobs.request(SOURCE)==OK
	if not active and within>652.*652.:return false
	if not bundle and (active or within<217.*217.):
		if loading:
			bundle=StreamJobs.take(SOURCE)
			loading=false
		else:bundle=load(SOURCE)
	if not node and bundle:init_scene(b)
	return true

func step(b,dt):
	_poll_shore()
	var p=b.g.player.position
	if b.active and b.motor():p=b.pos
	var underway=b.active and b.motor()
	if not underway and (p.x<3088. or p.z<1642.):
		if node and node.visible:node.visible=false
		return
	if not _approach(b,p,underway):
		if node and node.visible:node.visible=false
		return
	if node:
		if not node.visible:node.visible=true
		_animate(b,dt)
	if not underway:return
	_day(b)
	nearest=_closest(p)
	near_dist=b._gap(RAFTS[nearest].p,p)
	if cargo<0 or dialog>=0:return
	left=maxf(.0,left-dt)
	seconds+=dt
	if left<=.0:
		cargo=-1
		_display_box(b)
		b.g.notice("冰层化开了，货主收回这箱鱼。可以再到渔排接单。",3.8)

func route(b,j=-1,announce=true):
	if j<0:
		if seeking>=0:
			b._clear_course()
			b.g.notice("停止前往渔排，恢复手动驾驶")
			return
		j=_closest(b.pos)
	if not valid(j):return
	b._clear_course()
	var row=RAFTS[j]
	if b._gap(row.p,b.pos)<ARRIVE:
		b._auto_stop=true
		b.g.notice("已到"+row.name+"    /    停稳按 E 打招呼")
		return
	var from=b.pos
	var port=b._nearest(b.pos)
	if b._gap(b.pos,b.BERTHS[port])<12.:
		from=b.BERTHS[port]+b.Hydro.out(port)*39.
	var stop=Guide.buoy(row)
	var path=b.hydro.corridor(from,stop,b)
	if path.is_empty():
		b.g.notice("无法通过浅滩，驶离岸边后再试")
		return
	if from!=b.pos:path.push_front(from)
	b._routes=path
	seeking=j
	b._auto_stop=false
	b.anchored=false
	b._last_pin=b._pin()
	if announce:b.g.notice("正在前往"+row.name+"    ·    停稳可补给、接送鲜货",3.)

func hail(b):
	if dialog>=0:
		dialog=-1
		notice=""
		b._reset_look()
		return true
	var j=_closest(b.pos)
	if b._gap(RAFTS[j].p,b.pos)>ARRIVE:return false
	if absf(b.speed)>2.51:
		b.g.notice("按 S 减速，停稳按 E 和货主说话")
		return true
	b._clear_course()
	b.speed=.0
	b.anchored=true
	b.reef=.0
	b._reset_look()
	_day(b)
	dialog=j
	notice=""
	b.g.sound("load",-16,1.103)
	return true

func _cheapest(b):
	var rows=b.world.fish.market_rows()
	var lowest=-1
	for j in rows.size():
		if lowest<0 or rows[j].price<rows[lowest].price:lowest=j
	return lowest

func supply(b):
	var i=_cheapest(b)
	if i<0:
		notice="鱼篓空着呢。按 3 去今天还没下过网的鱼场。"
		return
	var row=b.world.fish.market_rows()[i]
	var coins=b.world.fish.sell(i)
	if coins<=0:return
	var pay=maxi(2,coins-3)
	b.g.scrap+=pay
	if b.g.camp.enabled:b.g.camp.d.food+=2
	else:b.g.kits+=1
	notice="%s    /    %s    零件 +%d"%[row.name,"口粮 +2" if b.g.camp.enabled else "急救包 +1",pay]
	b.g.sound("ping",-9,1.01)
	b.g.save()

func commission(b):
	if cargo>=0:
		notice="舱里已经有货，先送到"+b.world.site_name(RAFTS[cargo].bound)+"。"
		return
	if dialog in signed:
		notice="今天已经送过了，明天这时候再来。"
		return
	var i=dialog
	var row=RAFTS[i]
	hail(b)
	b._set_course(row.bound,false)
	if b.destination!=row.bound:
		b.g.notice("暂时无法找到送货航线，换到渔排正面再试")
		return
	var p=b.pos
	var length=.0
	for point in b._routes:
		length+=p.distance_to(point)
		p=point
	cargo=i
	# A much shorter run between the two eastern villages needs less
	# loading grace if a normal crossing and a fast crossing are to differ.
	allowance=(32. if row.id in Guide.W.SITES else 44.)+length*.078+b._routes.size()*4.
	seconds=.0
	left=allowance
	_display_box(b)
	b.g.notice("送"+row.load+"到"+b.world.site_name(row.bound)+"    /    按住 Shift 加速，靠港按 E 交货",3.8)
	b.g.sound("ping",-9,.863)
	b.g.save()

func deliver(b,port):
	if not valid(cargo):return ""
	var i=cargo
	cargo=-1
	_display_box(b)
	if port!=RAFTS[i].bound or left<=.0:return "    ·    中途离船，已退单"
	var fast=left/allowance>PRIORITY
	var pay=54 if fast else 35
	var key=str(i)
	var improved=seconds<best.get(key,99999.)
	if improved:best[key]=seconds
	if i not in signed:signed.append(i)
	total+=1
	b.g.scrap+=pay
	b.g.points(64 if fast else 44)
	return "    ·    "+("抢鲜送达" if fast else "鲜货送达")+" +%d 零件"%pay+("  新纪录" if improved else "")

func key(b,code):
	if dialog>=0:
		match code:
			KEY_1:supply(b)
			KEY_2:commission(b)
			KEY_3:
				hail(b)
				b.fishery.press(b)
			KEY_E,KEY_BACKSPACE:hail(b)
		return true
	if code==KEY_4:
		route(b)
		return true
	return false

func look(b,dt):
	var row=RAFTS[dialog]
	var aim=row.p+UP*2.017
	var delta=aim-b.pos
	var toward=delta.normalized()
	var eye=b.pos+toward*minf(8.61,delta.length()*.363)+UP*3.18-toward.cross(UP)*1.99
	b.g.cam.global_position=b.g.cam.global_position.lerp(eye,1.-exp(-dt*9.8))
	b.g.cam.look_at(aim)
	b.g.cam.fov=lerpf(b.g.cam.fov,42.,1.-exp(-dt*5.9))

func _time(t):
	var secs=ceili(t)
	return "%d 分 %02d 秒"%[secs/60,secs%60]

func hint(b):
	if dialog>=0:return ""
	if seeking>=0:return "补给    /    "+RAFTS[seeking].name+"    %d m"%roundi(b._gap(b.pos,RAFTS[seeking].p))
	if valid(nearest) and near_dist<ARRIVE and not b._assisted():
		return RAFTS[nearest].name+("    /    S 减速后按 E 打招呼" if absf(b.speed)>2.51 else "    /    E 打招呼、换补给或接货")
	return ""

func draw(b,u):
	var dark=Color("0a1e26ed")
	if dialog>=0:
		var j=dialog
		u.box(426,541,748,288,dark)
		u.box(426,541,748,4,u.AMBER)
		u.txt(RAFTS[j].name+"   ·   "+RAFTS[j].worker,451,584,24,u.WHITE)
		u.txt("E   告别",1146,583,18,u.ASH,u.cn,2)
		u.txt(LINES[j],451,626,19,u.AMBER)
		var i=_cheapest(b)
		var trade="1    一尾鲜鱼换补给     /     鱼篓为空"
		if i>=0:
			var row=b.world.fish.market_rows()[i]
			trade="1    用一尾%s %.2f kg 换%s和 %d 零件"%[row.name,row.kg,"两份口粮" if b.g.camp.enabled else "急救包",maxi(2,row.price-3)]
		u.txt(trade,451,671,18,u.GREEN if i>=0 else u.ASH)
		var target=b.world.site_name(RAFTS[j].bound)
		var job="2    送一箱"+RAFTS[j].load+"到"+target+"    /    35～54 零件"
		if j in signed:job="2    鲜货已送到"+target+"    /    明日再来"
		elif cargo>=0:job="2    本船已接送货单"
		u.txt(job,451,709,18,u.GREEN if cargo<0 and j not in signed else u.ASH)
		u.txt("3    前往就近鱼场",451,747,18,u.GREEN)
		var info="离船或快速旅行会退单。送货途中可以随时手动驾驶。"
		if best.has(str(j)):info="最快送达    "+_time(best[str(j)])+"      /      累计送达 %d 单"%total
		u.txt(info if notice.is_empty() else notice,451,798,17,u.ASH if notice.is_empty() else u.AMBER)
	elif cargo>=0:
		u.box(42,135,353,101,dark)
		u.txt(RAFTS[cargo].load+"    /    "+b.world.site_name(RAFTS[cargo].bound),63,166,19,u.WHITE)
		var shade=u.GREEN if left/allowance>PRIORITY else u.AMBER
		u.txt("余冰    "+_time(left),63,202,17,shade)
		u.txt("E   靠港交货" if b._gap(b.pos,b.BERTHS[RAFTS[cargo].bound])<80. else ("抢鲜  +54" if left/allowance>PRIORITY else "准时  +35"),374,202,16,u.WHITE,u.cn,2)
		u.bar(63,216,311,5,left/allowance,shade)
		u.box(63+PRIORITY*311.,213,2.,11.,u.WHITE)
