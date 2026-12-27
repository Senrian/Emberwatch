extends RefCounted
# Mountain and island workstations share the village interaction grid.
# All collection keys are world positions so a new plot cannot change them.
const BELLS=preload("res://assets/homecoming/bell.ogg")
const NOTES=[.714,.918,1.096]
const CALLS=[
	["峡谷报时",[0,2,1,0,1],.76],
	["白城归航",[2,1,0,0,1,2],.69],
	["落帆晚祷",[1,0,2,1,2,0],.91],
	["山村晨钟",[0,0,2,1,2,1,0],.69],
	["暖流雾号",[2,1,1,2,0,2],.82]]
const TINT=[Color("94bcb3"),Color("deb579"),Color("cc9487")]
const KEYS=["低钟","中钟","高钟"]
const S=preload("res://scripts/east29_sites.gd")
var v
var e
var w
var g
var a
var crops
var stalls=[]
var grapes=[]
var job=""
var note=""
var scores={}
var once={}
var stamps={}
var day=-1
var jars=0
var song=0
var demo=false
var tick=.0
var index=0
var ringing=[.0,.0,.0]
var running=false
var finished=false
var season=.0
var credit=.0
var rate=.0
var torque=.0
var shift=.0
var taps=0
var tight=.0
var grip=.0
var batch=0
var clockwise=.0
var hold=.0
var hearth_cd=.0
var selected

func _init(host):
	v=host
	e=v.e
	a=e.activities
	w=v.w
	g=v.g
	crops=e.villages.scenery
	if not g.audio.has("tower_chime"):g.audio["tower_chime"]=BELLS
	for lot in e.villages.plans:
		var spec=lot.spec
		match lot.kind:
			"church","capela":
				connect_point(lot,"bells","拉响钟绳","bell_pull","bell_spot")
				if spec.has("pew"):
					var yaw=.0 if spec.pew_spot.z>spec.pew.z else PI
					a.bench(lot.tr*Transform3D(Basis(Vector3.UP,yaw),spec.pew-Vector3.UP*.524),lot.town)
			"farol":
				connect_point(lot,"ascend","爬上灯塔","ladder","ladder_spot")
				connect_point(lot,"descend","沿梯子下楼","deck","deck_spot")
			"moinho":connect_point(lot,"mill","调水闸磨面","mill","mill_spot")
			"bodega":
				connect_point(lot,"press","转动螺旋压榨机","press","press_spot")
				connect_point(lot,"shipment","品尝或交货","barrel","barrel_spot")
			"barn":connect_point(lot,"hay","翻晒干草","hay","hay_spot")
			"tasca":
				connect_point(lot,"stew","用番茄和鱼炖汤","grill","grill_spot")
				connect_point(lot,"table","坐下用餐","table","table_spot")
			"pergola":connect_point(lot,"table","藤荫下用餐","table","table_spot")
			"inn":
				if spec.has("hearth"):point(lot,"fire","烤火暖身",spec.hearth,spec.hearth+Vector3(0,-spec.hearth.y+.1,1.51))
			"cheese":
				if spec.has("vat"):point(lot,"sample","跟着师傅拌凝乳",spec.vat,spec.vat+Vector3(0,-spec.vat.y+.1,1.493))
	if crops.get("grapes") is Array:
		for i in crops.grapes.size():
			var r=crops.grapes[i]
			var item={"type":"rural","kind":"grape","label":"采葡萄","visitor":r[0],"town":r[2],"pos":r[1],"n":i,
				"code":"vine.%d.%d"%[roundi(r[1].x*10.),roundi(r[1].z*10.)],"reach":2.91}
			a.register(item)
			grapes.append(item)

func connect_point(lot,kind,title,anchor,visitor):
	if lot.spec.has(anchor) and lot.spec.has(visitor):
		point(lot,kind,title,lot.spec[anchor],lot.spec[visitor])

func point(lot,kind,title,anchor,visitor):
	# Aim at the accessible face of the object, just outside the solid.
	if kind=="hay":anchor.x+=.633
	if kind=="mill":anchor.z+=.986
	if kind=="press":anchor.z+=.898
	if kind=="shipment":anchor.z+=.706
	if kind=="fire":anchor.z+=.439
	var item={"type":"rural","kind":kind,"town":lot.town,"title":lot.title,"label":title,"location":lot,"aim":lot.tr*anchor,
		"pos":lot.tr*anchor,"at":lot.tr*visitor,"visitor":lot.tr*visitor,"code":a.business_id(lot)+"."+kind,"reach":3.162}
	if kind=="table":item.type="table"
	a.register(item)
	stalls.append(item)

func state():
	return {"songs":scores.duplicate(),"once":once.duplicate(),"picked":stamps.duplicate(),"day":day,"juice":jars,"batch":batch}

func restore(d):
	if not d is Dictionary:d={}
	scores.clear()
	if d.get("songs") is Dictionary:
		for key in d.songs:
			if int(key) in range(0,5):scores[int(key)]=true
	once.clear()
	stamps.clear()
	day=int(d.get("day",-1))
	jars=clampi(int(d.get("juice",0)),0,9999)
	batch=clampi(int(d.get("batch",0)),0,99999)
	hearth_cd=.0
	if day==w.night_count:
		if d.get("once") is Dictionary:
			for station in stalls:
				if d.once.get(station.code,false):once[station.code]=true
		if d.get("picked") is Dictionary:
			for row in grapes:
				if d.picked.get(row.code,false):stamps[row.code]=true
	day=w.night_count
	for row in grapes:crops.pluck(row.n,stamps.has(row.code))

func advance(dt):
	hearth_cd=maxf(.0,hearth_cd-dt)
	if w.night_count==day:return
	day=w.night_count
	once.clear()
	for row in grapes:
		if stamps.has(row.code):crops.pluck(row.n,false)
	stamps.clear()

func prompt(item):
	var extra=""
	match item.kind:
		"grape":extra="已采摘，明早再来" if stamps.has(item.code) else "行囊中有 %d 串"%a.fruit.grape
		"press":extra="葡萄 %d / 3"%a.fruit.grape
		"shipment":extra="已装瓶 %d"%jars
		"stew":extra="鲜鱼一尾，番茄两颗"
		"mill":extra="帮磨坊磨面，分两袋新粉"
		"ascend":extra="上层观景台"
		"bells":extra="试着敲出当地的钟声"
	if item.kind in ["mill","hay","sample"] and once.has(item.code):extra="明天再来"
	return "E    "+item.label+("   ·   "+extra if not extra.is_empty() else "")

func interact(item):
	advance(.0)
	if item.kind in ["hay","sample","mill"] and once.has(item.code):
		g.notice("今天这批已经做完，明早再来。")
		return true
	match item.kind:
		"grape":
			if stamps.has(item.code):
				g.notice("这串葡萄已经摘过了。")
				return true
			stamps[item.code]=true
			crops.pluck(item.n,true)
			a.fruit.grape+=1
			g.sound("place",-16,1.15)
			g.notice("葡萄 +1    /    行囊有 %d 串。可直接吃，或带到西屿酒庄压汁。"%a.fruit.grape,4.)
		"ascend","descend":
			var lot=item.location
			var top=item.kind=="ascend"
			var stop=lot.spec.deck_spot if top else lot.spec.ladder_spot
			g.player.position=lot.tr*stop+Vector3.UP*.058
			g.player.velocity=Vector3.ZERO
			g.pitch=-.137 if top else -.021
			var toward=lot.front
			g.yaw=atan2(-toward.x,-toward.z)
			g.update_cam()
			g.sound("place",-12,.762)
			g.notice("灯塔观景台    /    T 拍照    ·    E 下楼" if top else "灯塔一层    /    E 登上观景台")
		"fire":
			if hearth_cd>.0:
				g.notice("炉火很暖，先去窗边歇一歇吧。")
				return true
			hearth_cd=18.
			w.cold=maxf(0.,w.cold-54.)
			w.hearth.trades.heat=maxf(w.hearth.trades.heat,240.)
			g.stamina=minf(100.,g.stamina+64.)
			g.notice("壁炉    /    烘干外套，保暖至少 4 分钟。")
		"stew":
			if not a.pantry.has("fish") or not a.pantry.has("tomato",2):
				g.notice("还需要 1 条鱼和 2 颗番茄，前台可以买到。")
				return true
			if g.health>=g.maxhp() and g.stamina>=99. and w.cold<=1.:
				g.notice("还不饿。食材留着，下次再做。")
				return true
			a.pantry.take("fish")
			a.pantry.take("tomato",2)
			a.restore_meal(43.,100.)
			w.hearth.trades.heat=maxf(w.hearth.trades.heat,320.)
			g.sound("ping",-12,.942)
			g.notice("番茄海鱼汤    /    体力回满，生命 +43，保暖 5 分钟。")
		_:return v.launch(item,"rural")
	g.save()
	return true

func open():
	selected=v.current
	job=selected.kind
	running=false
	finished=false
	note=""
	season=.0
	credit=.0
	rate=.0
	grip=.0
	tight=.0
	shift=.0
	taps=0
	tick=.0
	torque=.0
	index=0
	demo=false
	hold=.0
	clockwise=.0
	ringing=[.0,.0,.0]
	v.focus(selected.aim,.32,71.)
	match job:
		"bells":
			song=clampi(selected.town-240,0,4)
			note="先听一遍，再按听到的顺序拉绳。"
			play_call()
		"mill":
			note="开闸后水流推动石磨。保持转速在绿色范围内。"
			torque=.45
		"press":note="每次等棘爪落稳，按空格把手柄再推一格。"
		"shipment":note="货架上放的是自己刚压好、还未交货的果汁。"
		"hay":note="让草叉落在草捆正中，翻晒时要避开绑绳。"
		"sample":note="跟着铜锅边上的标记搅动凝乳，在合适的时候翻面。"

func stop():
	selected=null
	running=false
	demo=false
	job=""


func play_call():
	demo=true
	note="听钟声。亮起的绳结对应低、中、高三口钟。"
	index=0
	tick=.4
	finished=false

func chime(i):
	ringing[i]=1.
	g.sound("tower_chime",-6,NOTES[i])

func tug(i):
	if demo or finished:return
	var line=CALLS[song][1]
	chime(i)
	if i!=line[index]:
		index=0
		note="这一下走了调。从头再试，空格可以重听。"
		return
	index+=1
	if index<line.size():
		note="已敲对 %d 下。听一听回音。"%index
		return
	finished=true
	if scores.has(song):
		note="钟声响遍"+S.name_of(selected.town)+"，回声久久没有散去。"
		return
	scores[song]=true
	g.points(44)
	g.scrap+=18
	var all=scores.size()==CALLS.size()
	if all:g.scrap+=60
	note="五支钟曲全部记下了。零件 +78" if all else "学会"+CALLS[song][0]+"。零件 +18"
	g.save()

func key(code):
	match code:
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:action("v_work")
		KEY_1,KEY_2,KEY_3:action("v_chime_"+str(code-KEY_1))
		KEY_A,KEY_LEFT:action("v_less")
		KEY_D,KEY_RIGHT:action("v_more")
		KEY_M:action("v_way")
		KEY_T:action("v_taste")
		KEY_P:action("v_pause")

func action(id):
	if job=="bells":
		if id=="v_work":play_call()
		elif id.begins_with("v_chime_"):tug(int(id[-1]))
		return
	if id=="v_way":
		var pin=243
		if job=="press" and not grapes.is_empty():
			var first={}
			for row in grapes:
				if row.town==243 and not stamps.has(row.code):
					first=row
					break
			if not first.is_empty():
				e.atlas.world.mark(w.xy(first.visitor))
				g.menu("")
				g.notice("已标出可以采收的葡萄架。")
			else:note="酒庄附近的葡萄摘完了，明天再来。"
			return
		e.atlas.world.clear_pin()
		e.atlas.destination=pin
		e.walks.goal=-1
		w.selected=-1
		g.menu("")
		g.notice("已在地图上标出葡萄酒村。")
		return
	if job=="shipment":
		if id not in ["v_taste","v_work"]:return
		if jars==0:
			note="还没有装瓶的果汁，先去左边的压榨机看看。"
			return
		jars-=1
		if id=="v_taste":
			a.restore_meal(29.,91.)
			note="喝了一瓶冰镇葡萄汁，生命 +29。"
		else:
			g.scrap+=34
			note="交给酒庄一瓶果汁。零件 +34"
		g.sound("ping",-12,.91)
		g.save()
		return
	if finished:return
	if id=="v_pause" and season>.0 and job!="press":
		running=not running
		note="已暂停。按 P 继续。" if not running else "继续。"
		return
	if id in ["v_less","v_more"] and job=="mill":
		torque=clampf(torque+(-.10 if id=="v_less" else .10),0.,1.)
		g.sound("click",-13,.86+torque*.36)
		return
	if id!="v_work":return
	if job=="press":
		if a.fruit.grape<3:
			note="需要三串葡萄。沿着酒庄两侧的藤架慢慢找。"
			return
		if hold>.0:
			note="手柄还没回位，稍等一下。"
			return
		hold=.553
		taps+=1
		g.sound("place",-10,.725+taps*.051)
		note="再转 %d 格，等果汁流进玻璃瓶。"%(6-taps)
		if taps==6:
			a.fruit.grape-=3
			jars+=1
			batch+=1
			finished=true
			note="灌好一瓶葡萄汁。去木桶旁交货或品尝。"
			g.sound("ping",-12,.863)
			g.save()
		return
	if not running:
		running=true
		if season==.0:
			note="A 关小    ·    D 开大    /    观察水位与磨盘惯性" if job=="mill" else "指针进绿色区时按空格。"
		return
	if job in ["hay","sample"]:
		if hold>.0:return
		hold=.31
		if absf(rate-shift)<.135:
			taps+=1
			g.sound("place",-12,.842+taps*.13)
			note="还剩 %d 捆草。"%(4-taps) if job=="hay" else "拌匀了，等边缘凝固再翻。"
			if taps==4:complete()
		else:
			g.sound("click",-14,.514)
			note="差了一点。等指针转回来。"

func complete():
	if once.has(selected.code) or finished:return
	finished=true
	running=false
	once[selected.code]=true
	match job:
		"mill":
			a.pantry.add("flour",2)
			g.scrap+=15
			note="磨出两袋面粉，收进饭盒。工钱 +15 零件"
		"hay":
			g.scrap+=16
			a.pantry.add("egg",2)
			note="翻好最后一捆。鸡蛋 +2    ·    零件 +16"
		"sample":
			a.restore_meal(26.,84.)
			a.pantry.add("honey")
			note="尝一片新鲜奶酪。师傅送了罐蜂蜜。"
	g.points(31)
	g.sound("ping",-10,.848)
	g.save()

func step(dt):
	if job=="bells":
		for j in 3:ringing[j]=maxf(.0,ringing[j]-dt*1.79)
		if demo:
			tick-=dt
			if tick<=.0:
				if index<CALLS[song][1].size():
					chime(CALLS[song][1][index])
					index+=1
					tick=CALLS[song][2]
				else:
					index=0
					demo=false
					note="轮到你了。用 1、2、3 敲出刚才的钟声。"
		return
	hold=maxf(.0,hold-dt)
	if job=="press":
		grip=move_toward(grip,float(taps),dt*1.89)
		return
	if not running:return
	season+=dt
	if job=="mill":
		var stream=flow()
		var drive=clampf(torque*stream*1.28,.0,1.)
		rate=lerpf(rate,drive,1.-exp(-1.31*dt))
		clockwise=fposmod(clockwise+dt*rate*4.,TAU)
		credit=clampf(credit+dt*(1. if rate>=.45 and rate<=.68 else (-.27 if rate>.83 else .0)),.0,7.)
		if credit>=7.:complete()
	else:
		rate=.5+.411*sin(season*(2.19 if job=="hay" else 2.61))
		shift=[.68,.31,.46,.749][mini(3,taps)]

func flow():
	return .92+.226*sin(season*.746)+.138*sin(season*1.272)+w.weather.level*.091

func draw(u):
	var x=968.
	var c=1224.
	u.box(x,136,512,622,Color("10202aef"))
	u.box(x,136,512,4.,Color("e8b075"))
	u.txt(S.name_of(selected.town)+"    /    "+selected.title,1005,192,18,u.ASH)
	u.txt(selected.label,1005,239,28,u.WHITE)
	if job=="bells":
		var line=CALLS[song][1]
		u.txt(CALLS[song][0],1005,284,20,u.AMBER)
		u.txt("钟曲   %d / 5"%scores.size(),1440,284,17,u.ASH,u.cn,2)
		for i in 3:
			var p=Vector2(1075+148*i,375)
			var tugged=ringing[i]
			var end=p+Vector2(.0,13.*tugged)
			u.draw_line(p-Vector2(0.,66.),end,Color("d6bc8a"),4.9,true)
			u.draw_circle(end,25.+3.*tugged,TINT[i])
			u.draw_arc(end,32.+14.*tugged,.0,TAU,40,Color(TINT[i],.43+.57*tugged),2.,true)
			u.btn("v_chime_"+str(i),KEYS[i],1007+148*i,432,136,48,tugged>.0,str(i+1),18)
		for j in line.size():
			var p=Vector2(c+(j-(line.size()-1)*.5)*46.,525.)
			u.draw_circle(p,13.2,TINT[line[j]] if j<index else Color("375059"))
			if j<index:u.txt(str(line[j]+1),p.x,p.y+6.,16,Color("152431"),u.nums,1)
	elif job=="shipment":
		u.txt("酒庄寄存",1005,316,22,u.ASH)
		u.txt("%02d  瓶"%jars,1440,318,32,u.GREEN,u.cn,2)
		u.txt("每交一瓶可得 34 零件。",1005,390,20,u.WHITE)
		u.txt("自己饮用可恢复生命与体力。",1005,434,20,u.ASH)
	elif job=="press":
		var p=Vector2(1126,394)
		u.draw_circle(p,82.,Color("384b4d"))
		for i in 6:
			var dir=Vector2.from_angle(i*PI/3.+grip*PI/3.)
			u.draw_line(p+dir*9.,p+dir*79.,Color("dfad74"),8.,true)
		u.draw_arc(p,81.,.0,TAU,54,Color("e5bd90"),9.,true)
		u.draw_circle(p,14.,Color("876650"))
		u.draw_circle(p+Vector2.from_angle(grip*PI/3.)*81.,12.,u.GREEN)
		u.txt("葡萄    %d / 3"%a.fruit.grape,1266,352,20,u.WHITE)
		u.txt("已装瓶    %d"%jars,1266,403,20,u.WHITE)
		u.txt("棘轮    %d / 6"%taps,1266,454,20,u.AMBER)
		u.bar(1006,525,432,8,grip/6.,Color("c997b4"))
	elif job=="mill":
		var p=Vector2(1111.,356.)
		u.draw_circle(p,69.,Color("273d48"))
		for i in 12:
			var dir=Vector2.from_angle(clockwise+i*PI/6.)
			u.draw_line(p+dir*8.,p+dir*65.,Color("ac926f"),4.,true)
		u.draw_arc(p,62.,.0,TAU,54,Color("dfc09b"),7.,true)
		u.txt("闸门    %d%%"%roundi(torque*100.),1245,327,20,u.AMBER)
		u.txt("来水    %d%%"%roundi(flow()*100.),1245,368,20,u.WHITE)
		u.txt("转速    %d"%roundi(rate*100.),1245,408,20,u.WHITE)
		u.box(1006,456,432,15,Color("253d44"))
		u.box(1006+432*.45,456,432*.23,15,u.GREEN)
		u.box(1003+432*rate,448,6,31,u.WHITE)
		u.bar(1006,513,432,8,credit/7.,u.AMBER)
		u.txt("磨面    %.1f / 7 秒"%credit,1006,553,17,u.ASH)
	else:
		for i in 4:
			u.draw_circle(Vector2(1060.+109.*i,356.),29.,u.GREEN if i<taps else Color("284953"))
			u.txt(str(i+1),1060.+109.*i,365.,24,Color("11212d") if i<taps else u.ASH,u.nums,1)
		u.box(1006,446,432,14,Color("375059"))
		u.box(1006+432*(shift-.135 if running else .545),446,432*.27,14,u.GREEN)
		u.box(1002+432*rate,433,8,41,u.WHITE)
		u.txt("完成    %d / 4"%taps,1006,531,19,u.AMBER)
	u.txt(note.substr(0,24),1005,589,17,u.ASH)
	if note.length()>24:u.txt(note.substr(24),1005,611,17,u.ASH)
	var lower=650
	if job=="mill" and not finished:
		u.btn("v_less","关小",1004,614,211,42,false,"A",17)
		u.btn("v_more","开大",1229,614,211,42,false,"D",17)
		lower=674
	var target="v_work"
	var label="开始" if not running else ("翻晒" if job=="hay" else "翻拌")
	var key_name="SPACE"
	if job=="bells":label="再听一遍"
	elif job=="mill" and running:
		label="暂停"
		target="v_pause"
		key_name="P"
	elif job=="shipment":label="交货"
	elif job=="press":label="推进棘轮"
	if finished and job!="bells":
		u.txt("本次完成",1006,lower+33,21,u.GREEN)
	elif job in ["press","shipment"]:
		u.btn(target,label,1005,lower,167,51,true,key_name,16)
		if job=="shipment":u.btn("v_taste","喝一瓶",1183,lower,130,51,false,"T",17)
		else:u.btn("v_way","找葡萄",1183,lower,130,51,false,"M",17)
	else:u.btn(target,label,1005,lower,310,51,true,key_name,19)
	u.btn("visit_back","离开",1324,lower,116,51,false,"ESC",17)
