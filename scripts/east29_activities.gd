extends RefCounted
# Spatial interaction pass for Chengwan and the archipelago. The scene
# registry owns the actual nodes. A save only stores stable game state.
const Sites=preload("res://scripts/east29_sites.gd")
const Trade=preload("res://scripts/east29_trade.gd")
const REAP={
	"tea":["茶叶","摘下嫩叶","tea",.49,.87],
	"rice":["大米","收割稻穗","rice",.84,.69],
	"lotus":["莲藕","起藕","lotus",.96,.34],
	"mandarin":["蜜橘","摘下蜜橘","mandarin",.67,1.49],
	"pakchoi":["青菜","割青菜","greens",.57,.21],
	"scallion":["小葱","拔小葱","onion",.44,.27],
	"tomato":["番茄","采番茄","tomato",.53,.67],
	"melon":["甜瓜","摘甜瓜","melon",.74,.21],
	"coconut":["青椰","收取青椰","coconut",.82,1.26],
	"banana":["芭蕉","摘芭蕉","banana",.71,1.44]
}
const CELL=12.
const FRUITS=["grape","mandarin","banana","melon","coconut"]
const SWITCH=Vector3(2.148,1.313,1.618)
const SCREEN=Vector3(0.,1.683,-8.924)
const LAMPS=[Vector3(.381,2.154,-3.617),Vector3(-4.701,2.271,-3.684),Vector3(4.928,2.232,-4.827)]
const USE=["bed","stove","table"]
var east
var w
var g
var trade
var civic
var pantry
var fruit={}
var waiting={}
var harvested=[]
var harvest_day=0
var gathered=0
var market={}
var objects={}
var patches={}
var bind_count=0
var focus={}
var work={}
var elapsed=.0
var begin_at=Vector3.ZERO
var homes=[]
var bulbs=[]
var room={}
var light={}
var screens={}
var current_tv=-1
var tv_root
var tv_mat
var photos=[]
var last=-1
var town_stores={}
var pause=.0
var sit={}

func _init(region):
	east=region
	w=east.w
	g=east.g
	pantry=w.hamlets.supper
	for key in FRUITS:fruit[key]=0
	trade=Trade.new(self)
	for a in east.props.stores:
		if a.kind=="market":continue
		var entry={"type":"vendor","kind":a.kind,"town":a.town,"title":a.title,"code":business_id(a),
			"id":a.vendor,"pos":a.counter,"visitor":a.visitor,"npc":a.npc,"location":a}
		register(entry)
		counter(entry)
	for i in east.life.market.size():
		var b=east.life.market[i]
		var entry={"type":"vendor","kind":"stall","town":b.town,"title":b.title,"code":business_id(b.place)+"."+str(i%8),
			"id":b.id,"pos":b.counter,"visitor":b.visitor,"npc":b.npc,"booth":i%8,"location":b.place}
		register(entry)
		counter(entry)
	for a in east.props.homes:
		for part in USE:
			register({"type":part,"kind":part,"town":a.town,"title":a.title,"code":business_id(a),
				"pos":a.tr*a.spec[part],"visitor":a.tr*a.spec[part+"_spot"],"location":a})
		register({"type":"lamp","pos":a.tr*SWITCH,"location":a})
		register({"type":"lamp","pos":a.tr*Vector3(-2.361,1.313,1.618),"location":a})
		register({"type":"tv","pos":a.tr*SCREEN,"location":a})
		homes.append(a)
	for a in east.villages.cabins:
		for part in ["bed","stove"]:
			if not a.spec.has(part+"_spot"):continue
			register({"type":part,"kind":part,"town":a.town,"title":a.title,"code":business_id(a),
				"pos":a.tr*a.spec[part],"visitor":a.tr*a.spec[part+"_spot"],"location":a})
		if a.spec.has("sofa"):bench(a.tr*Transform3D(Basis.IDENTITY,a.spec.sofa-Vector3.UP*.52),a.town)
	for j in east.city.utilities.vending.size():
		var b=east.city.utilities.vending[j]
		vending(b.pos,b.front,b.town)
	for b in east.city.benches:bench(b[0],b[1])
	build_lights()
	civic=preload("res://scripts/east29_civic.gd").new(self)
	east.fields.planted.connect(bind_plot)
	for plan in east.fields.plots:
		if plan.get("sown",false):bind_plot(plan)
	print("EAST LIFE ",east.life.total," residents / ",objects.size()," cells / ",market.size()," counters / ",bind_count," crops / ",town_stores.size()," trade districts")

func bind_plot(plan):
	if not plan.has("targets"):return
	for idx in plan.targets:
		if not REAP.has(plan.produce[idx]):continue
		var key=cell(plan.points[idx])
		if not patches.has(key):patches[key]=[]
		patches[key].append(Vector2i(plan.id,idx))
		bind_count+=1
	for v in waiting.get(plan.id,[]):reapply(plan,v)
	waiting.erase(plan.id)

func reapply(plan,v):
	var slot=int(v[1])
	if not plan.has("targets") or not plan.targets.has(slot) or plan.produce[slot]!=str(v[2]):return
	if v[3] is Vector3 and v[3].distance_squared_to(plan.points[slot])<.01 and east.fields.harvest(plan,slot):harvested.append(v)

func cell(p):
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func business_id(a):
	return "%d:%d:%d"%[a.town,roundi(a.center.x*10.),roundi(a.center.z*10.)]

func register(d):
	var k=cell(d.pos)
	if not objects.has(k):objects[k]=[]
	objects[k].append(d)

func counter(d):
	if not town_stores.has(d.town):town_stores[d.town]=[]
	town_stores[d.town].append(d)
	market[d.id]=d

func vending(p,front,town):
	register({"type":"vend","kind":"vend","code":"vm_%d_%d"%[roundi(p.x),roundi(p.z)],
		"pos":p+Vector3.UP*1.27+front*.376,"visitor":p+front*1.207,"town":town,"title":"自动售货机"})

func bench(tr,town):
	register({"type":"bench","pos":tr*Vector3(.0,.688,.0),"frame":tr,"town":town})

func build_lights():
	for i in LAMPS.size():
		var l=OmniLight3D.new()
		l.name="灯下"+str(i)
		l.light_color=Color("ffd297") if i!=2 else Color("ffe6bf")
		l.omni_range=6.45 if i==0 else 5.35
		l.omni_attenuation=1.04
		l.shadow_enabled=not g.fast and i==0
		l.light_specular=.29
		l.visible=false
		east.props.root.add_child(l)
		bulbs.append(l)
	var plane=QuadMesh.new()
	plane.size=Vector2(1.891,1.063)
	tv_root=MeshInstance3D.new()
	tv_root.mesh=plane
	tv_mat=StandardMaterial3D.new()
	tv_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tv_root.material_override=tv_mat
	tv_root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tv_root.visible=false
	east.props.root.add_child(tv_root)

func switch_on(a):
	return light.get(business_id(a),true)

func indoor_lights(a):
	if room!=a:
		room=a
		for i in bulbs.size():
			if not a.is_empty():bulbs[i].position=a.tr*LAMPS[i]
		tv_root.visible=false
		current_tv=-1
		if not a.is_empty():
			tv_root.transform=a.tr*Transform3D(Basis.IDENTITY,SCREEN+Vector3.BACK*.016)
			if screens.has(business_id(a)):switch_tv(a,true)
	for i in bulbs.size():
		var bulb=bulbs[i]
		bulb.visible=not room.is_empty() and switch_on(room)
		if bulb.visible:bulb.light_energy=lerpf(.84,1.56,w.land.night)*(.89 if i>0 else 1.07)

func pictures():
	var list=[]
	var folder=w.photo.folder
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)):
		for f in DirAccess.get_files_at(folder):
			if f.begins_with("EW_") and f.ends_with(".png") and f.is_valid_filename():list.append(f.trim_suffix(".png"))
	list.sort()
	list.reverse()
	return list

func switch_tv(home,restoring=false):
	var tag=business_id(home)
	photos=pictures()
	var index=photos.find(screens.get(tag,""))
	if not restoring:index+=1
	if index<0 or index>=photos.size():
		screens.erase(tag)
		tv_root.visible=false
		tv_mat.albedo_texture=null
		if not restoring:g.notice("按 T 拍摄旅途照片，回家可在电视上看。" if photos.is_empty() else "关掉电视")
		return
	var file=photos[index]
	var tex=w.photo.texture(file)
	if tex:
		current_tv=index
		tv_mat.albedo_texture=tex
		tv_root.visible=true
		screens[tag]=file
		if not restoring:
			var meta=w.photo.load_metadata(file)
			g.notice("第 %d 天   ·   %s       %d / %d      E  下一张"%[int(meta.day),str(meta.subject),index+1,photos.size()])
	elif not restoring:g.notice("这张照片已移出相册。")

func use_bed():
	w.rest("在家睡了")

func restore_meal(heal,stamina):
	g.health=minf(g.maxhp(),g.health+heal)
	g.stamina=minf(100.,g.stamina+stamina)
	if g.camp.enabled:
		g.camp.d.hunger=minf(100.,g.camp.d.hunger+heal*.96)
		g.camp.d.thirst=minf(100.,g.camp.d.thirst+stamina*.48)
	w.cold=maxf(.0,w.cold-heal*.7)

func kitchen():
	return ""

func state():
	var bag=harvested.duplicate(true)
	for items in waiting.values():bag.append_array(items.duplicate(true))
	return {"culture":civic.state(),"fruit":fruit.duplicate(),"bag":bag,"trade":trade.state(),
		"harvest_day":harvest_day,"gathered":gathered,"lights":light.duplicate(),"screens":screens.duplicate()}

func restore(d):
	stop()
	if not d is Dictionary:d={}
	var stock=d.get("fruit",{})
	for k in FRUITS:fruit[k]=clampi(int(stock.get(k,0)) if stock is Dictionary else 0,0,999999)
	trade.restore(d.get("trade",{}))
	light.clear()
	screens.clear()
	for a in homes:
		var key=business_id(a)
		if d.get("lights") is Dictionary and d.lights.has(key):light[key]=bool(d.lights[key])
		if d.get("screens") is Dictionary and d.screens.has(key):screens[key]=str(d.screens[key])
	civic.restore(d.get("culture",{}))
	gathered=clampi(int(d.get("gathered",0)),0,99999999)
	new_day()
	if d.get("harvest_day")!=w.night_count or not d.get("bag") is Array:return
	for v in d.bag:
		if not v is Array or v.size()<4:continue
		var index=int(v[0])
		if index<0 or index>=east.fields.plots.size() or not v[3] is Vector3:continue
		var plan=east.fields.plots[index]
		if plan.get("sown",false):
			reapply(plan,v)
		else:
			if not waiting.has(index):waiting[index]=[]
			waiting[index].append(v)

func new_day():
	waiting.clear()
	east.fields.restore_harvest()
	harvested.clear()
	harvest_day=w.night_count
	trade.refresh()

func stop():
	stand()
	civic.stop()
	trade.reset()
	focus={}
	work={}
	sit={}
	elapsed=.0
	last=-1
	indoor_lights({})
	tv_root.visible=false
	tv_mat.albedo_texture=null

func options():
	return not civic.sports.active and not w.riding() and not w.binoculars and not g.ads and not g.building and not w.photo.active and not w.in_battle() and g.page==""

func clear_view(p,target,margin):
	var gap=target-p
	var length=gap.length()
	if length<=margin:return true
	return not g.ray(p,gap/length,length-margin)

func select():
	if not options():return {}
	var p=g.player.position
	var k=cell(p)
	var eye=g.cam.global_position
	var aim=-g.cam.global_basis.z
	var best_score=1.e6
	var found={}
	for i in range(-1,2):
		for j in range(-1,2):
			var key=k+Vector2i(i,j)
			for item in objects.get(key,[]):
				if item.type=="lane" and item.kind=="bike" and not east.cycle.available(item):continue
				var v=item.pos-eye
				var length=v.length()
				if length>.0 and length<=item.get("reach",4.31 if item.type=="tv" else 3.03):
					var score=aim.dot(v/length)
					if item.type=="vendor":
						var face=item.npc+Vector3.UP*1.411-eye
						score=maxf(score,aim.dot(face.normalized()))
						if p.distance_squared_to(item.visitor)>4.68:continue
					elif item.type=="rural":
						if p.distance_squared_to(item.visitor)>3.731:continue
					elif item.type in USE:
						if p.distance_squared_to(item.visitor)>4.97:continue
					elif item.type=="tv" and room.is_empty():continue
					if item.type in ["tv","lamp"]:
						if score<.914:continue
					elif score<.62 and (not item.has("visitor") or p.distance_to(item.visitor)>.91):continue
					var rank=(1.-score)*3.8+length*.085
					if item.type=="lane" and p.distance_squared_to(item.visitor)<.26:rank-=.89
					if rank>=best_score:continue
					var margin=.61 if item.type=="vendor" else .32
					if item.type in ["civic","lane"]:margin=.87
					if not clear_view(eye,item.pos,margin):continue
					best_score=rank
					found=item
			if not patches.has(key):continue
			for pair in patches[key]:
				var plan=east.fields.plots[pair.x]
				var pos=plan.points[pair.y]
				if p.distance_squared_to(pos)>6.87 or east.fields.harvested(plan,pair.y):continue
				var info=REAP[plan.produce[pair.y]]
				var point=pos+Vector3.UP*info[4]
				var v=point-eye
				var cosine=aim.dot(v.normalized())
				if cosine<.81:continue
				var rank=(1.-cosine)*3.95+v.length()*.133
				if rank>=best_score or not clear_view(eye,point,.54):continue
				best_score=rank
				found={"type":"crop","pos":point,"pair":pair,"info":info}
	return found

func prompt():
	if not sit.is_empty():return "E   起身    ·    R   休息一小时"
	if not work.is_empty():return "正在"+work.info[1]+"    ·    移动取消"
	if not options():return ""
	if focus.is_empty():return civic.sports.prompt()
	match focus.type:
		"rural":return east.visits.modes.rural.prompt(focus)
		"lane":return east.stands.prompt(focus)
		"civic":return civic.prompt(focus)
		"vendor":return "E   "+focus.title+"    ·    交易与邻里托付"
		"vend":return "E   售货机    ·    饮料与小食"
		"lamp":return "E   "+("关灯" if switch_on(focus.location) else "开灯")
		"table":return "E   坐到桌边    ·    吃水果、写日记"
		"stove":return "E   开火做菜    ·    "+focus.title
		"bed":return "E   睡六小时    ·    醒来自动保存"
		"tv":return "E   电视    ·    "+("下一张照片" if tv_root.visible else "回看旅行相册")
		"bench":return "E   坐一会儿"
		"crop":return "E   "+focus.info[1]+"    ·    收入行囊"
	return ""

func interact():
	if not sit.is_empty():
		stand()
		return true
	if not work.is_empty():return true
	focus=select()
	if focus.is_empty():
		if options():return civic.sports.start(civic.sports.locate())
		return false
	match focus.type:
		"rural":return east.visits.modes.rural.interact(focus)
		"lane":return east.stands.interact(focus)
		"civic":return civic.interact(focus)
		"vendor","vend","table":return trade.open(focus)
		"lamp":
			var a=focus.location
			light[business_id(a)]=not switch_on(a)
			indoor_lights(a)
			civic.pendants(a)
			g.sound("click",-12,1.14)
		"stove":return pantry.open()
		"bed":use_bed()
		"tv":
			switch_tv(focus.location)
			g.sound("click",-14,.84)
		"bench":sit_down(focus)
		"crop":
			if g.hurt>.0 or g.shot_time>.0 or g.reload_time>.0:
				g.notice("先腾出手来。")
				return true
			work=focus
			begin_at=g.player.position
			elapsed=.0
			g.sound("click",-14,.69)
		_:return false
	return true

func collect():
	var d=work
	work={}
	var pair=d.pair
	var plan=east.fields.plots[pair.x]
	if east.fields.harvested(plan,pair.y):return false
	var key=d.info[2]
	if trade.quantity(key)>=999999:return false
	if not east.fields.harvest(plan,pair.y):return false
	if fruit.has(key):fruit[key]+=1
	else:pantry.add(key)
	gathered+=1
	harvested.append([pair.x,pair.y,plan.produce[pair.y],plan.points[pair.y]])
	g.sound("place",-14,1.13)
	g.notice("%s   +1     ·     现有 %d 份    /    %s"%[d.info[0],trade.quantity(key),"回家吃或去集市" if fruit.has(key) else "0 查看饭盒"],2.2)
	if gathered%5==0:g.points(8)
	focus={}
	return true

func sit_down(s):
	if g.hurt>0. or g.reload_time>0.:return
	sit=s
	pause=.0
	g.player.velocity=Vector3.ZERO
	g.run=.0
	g.burst=0
	g.arms.visible=false
	g.yaw=atan2(-s.frame.basis.z.x,-s.frame.basis.z.z)
	g.pitch=-.038
	g.sound("place",-16,.78)
	pose()

func pose():
	if sit.is_empty():return
	g.cam.global_transform=Transform3D(Basis.from_euler(Vector3(g.pitch,g.yaw,.0),EULER_ORDER_YXZ),sit.frame*Vector3(.0,1.269,.082))

func stand():
	if sit.is_empty():return
	sit={}
	g.update_cam()
	g.arms.visible=true

func key(code):
	if sit.is_empty():return false
	if code in [KEY_E,KEY_ESCAPE,KEY_SPACE,KEY_W,KEY_A,KEY_S,KEY_D]:
		stand()
		return true
	if code==KEY_R:
		if pause>0.:return true
		if g.hurt<=0.:
			w.weather.rest(1.)
			w.advance(1.)
			g.stamina=100.
			g.notice("休息一小时    ·    "+w.time_text())
			pause=.53
		return true
	stand()
	return false

func step(dt):
	civic.step(dt)
	if harvest_day!=w.night_count:new_day()
	var p=g.player.position
	var near={}
	for a in homes:
		if a.center.distance_squared_to(p)<530.:
			near=a
			break
	indoor_lights(near)
	if not sit.is_empty():
		if g.hurt>.0 or w.riding() or g.building or w.photo.active or p.distance_squared_to(sit.pos)>20.:
			stand()
			return
		pause=maxf(.0,pause-dt)
		pose()
		g.stamina=minf(100.,g.stamina+dt*18.)
		return
	if not work.is_empty():
		elapsed+=dt
		if p.distance_squared_to(begin_at)>.43 or not options() or g.hurt>0. or g.shot_time>.0 or g.reload_time>.0:
			work={}
			g.notice("已放下手里的活。",1.3)
		elif elapsed>=work.info[3]:collect()
	var frame=Engine.get_process_frames()
	if last==frame:return
	last=frame
	focus=select()

func draw(u):
	civic.draw(u)
	if g.ads or w.riding():return
	if not work.is_empty():
		u.bar(642,532,316,4,clampf(elapsed/work.info[3],.0,1.),u.GREEN)
	elif not focus.is_empty() and focus.type=="crop":
		var target=focus.pos
		if not g.cam.is_position_behind(target):
			var p=g.cam.unproject_position(target)-u.origin
			u.draw_arc(p,6.4,.0,TAU,24,u.GREEN,1.7,true)
	if trade.order>=0 and not w.binoculars and focus.is_empty() and w.radio_t<=0.:
		var data=trade.ERRANDS[trade.order-Sites.FIRST]
		var owned=trade.quantity(data[1])
		var here=trade.town_stores.get(data[0],[])
		var dest=Sites.name_of(data[0])
		var line="送到"+dest
		if east.nearest==data[0] and not here.is_empty():
			var nearest=null
			var distance=INF
			for stall in here:
				var d=g.player.position.distance_to(stall.visitor)
				if d<distance:
					distance=d
					nearest=stall
			if distance<190.:
				line=nearest.title+"   "+str(ceili(distance))+" m"
				var top=nearest.visitor+Vector3.UP*1.86
				if not g.cam.is_position_behind(top):
					var point=g.cam.unproject_position(top)-u.origin
					if Rect2(65,122,1470,579).has_point(point):
						u.draw_arc(point,8,.0,TAU,32,u.AMBER,2.1,true)
						u.txt("交货",point.x,point.y-16,16,u.AMBER,u.cn,1,true)
		u.box(1328,134,237,79,Color("07191edb"))
		u.txt(line,1343,164,17,u.AMBER)
		u.txt("%s    %d / %d"%[trade.title(data[1]),owned,data[2]],1343,194,18,u.GREEN if owned>=data[2] else u.WHITE)
