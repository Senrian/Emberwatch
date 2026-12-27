extends RefCounted
const PROMPTS={"radio":"登船电台    /    搜索海上呼号","porcelain":"临摹莲瓶    /    制作青花图纸","kiln":"龙窑柴烧    /    看火候","observatory":"望远镜    /    观测星野","onsen":"山间汤泉    /    临池小憩"}
var e
var w
var g
var modes={}
var items={}
var page=""
var active
var current
var clock=.0
var hint_cd=.0
var was_armed=false
var fov=69.
var last_id=0
var note=""

func _init(east):
	e=east
	g=e.g
	w=e.w
	modes.radio=preload("res://scripts/east30_radio.gd").new(self)
	modes.porcelain=preload("res://scripts/east30_porcelain.gd").new(self)
	modes.kiln=preload("res://scripts/east30_kiln.gd").new(self)
	modes.observatory=preload("res://scripts/east30_observatory.gd").new(self)
	modes.onsen=preload("res://scripts/east30_onsen.gd").new(self)
	modes.weigh=preload("res://scripts/east30_weigh.gd").new(self)
	modes.lantern=preload("res://scripts/east30_beacon.gd").new(self)
	modes.rural=preload("res://scripts/east30_rural.gd").new(self)
	var cargo=e.county.shoreline.cargo
	var tr=cargo.ship.transform
	items["radio"]={"kind":"radio","at":tr*cargo.edge,"aim":tr*cargo.radio,"lot":{},"title":"海鸿 1307","town":215}
	for lot in e.props.lots:
		if lot.kind not in PROMPTS or not lot.spec.has("visitor"):continue
		var p=lot.tr*lot.spec.visitor
		var focus=lot.tr*lot.spec.counter
		items[lot.kind]={"kind":lot.kind,"at":p,"aim":focus,"lot":lot,"title":lot.title,"town":lot.town}

func state():
	var data={}
	for key in modes:data[key]=modes[key].state()
	return data

func restore(data):
	stop()
	if not data is Dictionary:data={}
	for key in modes:modes[key].restore(data.get(key,{}))

func focus(target,centre=.5,degrees=63.):
	g.cam.fov=degrees
	g.cam.look_at(target,Vector3.UP)
	var pan=atan((centre-.5)*2.*tan(deg_to_rad(degrees*.5))*(16./9.))
	g.cam.rotate_object_local(Vector3.UP,pan)
	# Keep the horizon level when the object sits low on a counter. The
	# optical axis stays put, only the roll from the off-centre pan changes.
	var ahead=-g.cam.global_basis.z
	if absf(ahead.y)<.996:g.cam.look_at(g.cam.global_position+ahead*8.,Vector3.UP)

func stop(persist=false):
	if active:
		active.stop()
		g.cam.fov=fov
		g.arms.visible=was_armed
		g.update_cam()
		if persist:g.save()
	active=null
	current=null
	page=""
	note=""

func find():
	if not e.activities.options() or not e.activities.sit.is_empty() or not e.activities.work.is_empty():return null
	var near=modes.lantern.scan()
	if near:return near
	var p=g.player.position
	for key in items:
		if not modes.has(key):continue
		var item=items[key]
		if p.distance_squared_to(item.at)<(8.1 if key in ["onsen","porcelain"] else 4.84) and absf(p.y-item.at.y)<1.17:
			return item
	return null

func prompt():
	var close=find()
	if close and close.kind=="lantern":return "E   "+modes.lantern.detail(close)
	if close:return "E   "+PROMPTS[close.kind]
	return ""

func interact():
	var item=find()
	if not item:return false
	return launch(item,item.kind)

func launch(item,channel):
	stop()
	page=channel
	current=item
	active=modes[page]
	was_armed=g.arms.visible
	fov=g.cam.fov
	g.arms.visible=false
	g.menu("visit")
	clock=.0
	active.open()
	return true

func key(code):
	if code==KEY_ESCAPE or not active:g.menu("")
	else:active.key(code)

func action(id):
	if id=="visit_back" or not active:g.menu("")
	else:active.action(id)

func pointer(ev):
	if not active or not active.has_method("pointer"):return false
	return active.pointer(ev)

func draw(u):
	if active:active.draw(u)

func step(dt):
	clock+=dt
	if active:active.step(minf(.067,dt))

func walk(dt):
	modes.rural.advance(dt)
	modes.lantern.walk(dt)
	var p=g.player.position
	hint_cd=maxf(.0,hint_cd-dt)
	if e.nearest!=last_id:
		last_id=e.nearest
		hint_cd=.0
	if not e.activities.options() or e.welcome>1. or hint_cd>.0:return
	for key in items:
		if not modes.has(key):continue
		var item=items[key]
		if key=="radio":
			if p.distance_squared_to(Vector3(8874.,2.53,2436.26))<289.:
				g.notice("泊位 17    /    沿黄色舷梯上船，船尾的电台还在接收信号。",5.)
				hint_cd=130.
			continue
		if item.town!=e.nearest:continue
		var dist=p.distance_to(item.at)
		if dist>3. and dist<44. and absf(p.y-item.at.y)<5.:
			g.notice(item.title+"    /    "+PROMPTS[key]+"    ·    约 %d 米"%int(dist),4.)
			hint_cd=130.
