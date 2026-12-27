extends RefCounted

# One shared assignment across all counters. Only the completed handover
# pays. The cache, dial positions and pending return survive fast travel.
const JOBS=["最后一班电台","冷藏箱的红灯","熄火的泵站"]
const PARTS=["录音带","冷藏药匣","净水泵芯"]
const VOICE=["巡路队的频道断了。请把最后一卷带子送回来。","救护车没等到天亮。箱里的药还有用，拜托了。","水压掉了一半。把旧泵上的备用泵芯拆回来吧。"]
const THANKS=["是他的声音。今晚把这盘带子放给家里人听。","封条没破，药还凉着。这下病房能撑过周末了。","这下能给楼上供水了。第一壶热茶留给你。"]
const TOOLS=["接收机","冷藏锁","配电盘"]
const LABELS=["锁定频道","校准温控","平衡电压"]
const LOOT=[10,5,3]
const Pack=preload("res://scripts/pack.gd")
const Bounds=preload("res://scripts/range_limits.gd")
const SHIFT=18.
var w
var g
var host=-1
var kind=0
var point=Vector3.ZERO
var yaw=0.
var seals=0
var ready=false
var noisy=false
var taken=false
var first_wave=false
var remaining=0.
var dispatched={}
var completed=0
var rig
var lamp
var beacon
var tray
var taps=0.
var squeeze=false
var clock=0.
var delay=0.
var missed=false
var wave_due=0.
var pending=-1
var chart=false
const TONE=Color("7cdbee")

func _init(world):
	w=world
	g=w.g

func state():
	return {"host":host,"kind":kind,"point":point,"yaw":yaw,"seals":seals,"taken":taken,"noisy":noisy,"ready":ready,"left":remaining,"days":dispatched.duplicate(),"done":completed}

func restore(data):
	clear()
	dispatched=data.get("days",{}).duplicate()
	completed=maxi(0,data.get("done",0))
	host=data.get("host",-1)
	point=data.get("point",Vector3.ZERO)
	if not w.relay.desks.has(host) or not point.is_finite() or not Bounds.contains(point,1.) or point.distance_to(w.relay.centers[host])>1040.:
		host=-1
		return
	kind=clampi(data.get("kind",0),0,2)
	yaw=data.get("yaw",0.)
	seals=clampi(data.get("seals",0),0,3)
	taken=data.get("taken",false)
	noisy=data.get("noisy",false)
	remaining=clampf(data.get("left",0.),0.,SHIFT) if noisy else 0.
	ready=data.get("ready",false) or taken
	build()

func clear():
	if is_instance_valid(rig):
		# A reload can place the replacement at exactly the same point
		# before Godot drains queue_free(). Retire the old collider now.
		rig.collision_layer=0
		rig.queue_free()
	rig=null
	tray=null
	lamp=null
	beacon=null
	host=-1
	pending=-1
	seals=0
	remaining=0.
	ready=false
	noisy=false
	taken=false
	reset_area()

func reset_area():
	chart=false
	first_wave=false
	squeeze=false
	taps=0.
	wave_due=0.
	delay=0.

func title(id):
	return w.relay.LOCAL[id][2]

func offer(id):
	return posmod(id+w.night_count+completed,3)

func row(id):
	if host<0:
		if dispatched.get(id,-1)==w.night_count:return ["外勤已交班","这处驿站今天的物资已经送回。去下一站，或明天再来。","今日完成",false]
		var n=offer(id)
		return ["外勤    /    "+JOBS[n],VOICE[n],"接下委托",true]
	if taken:
		return ["交还"+PARTS[kind],"带到"+title(host)+"的柜台领取报酬。","交还物资" if host==id else "查看去向",host==id]
	return ["外勤    /    "+JOBS[kind],title(host)+"委托回收"+PARTS[kind]+"。跟着罗盘下的蓝色标记找到设备。","确认撤单" if pending==id else "放弃委托",false]

func choose(id):
	var book=w.relay.ledger
	if host<0:
		if dispatched.get(id,-1)==w.night_count:
			book.line="这里的工作做完了。其他驿站还有人等你。"
			return
		var spot=survey(id)
		if spot==Vector3.INF:
			book.line="附近暂时没有合适的落脚点，去下一站看看。"
			return
		clear()
		host=id
		kind=offer(id)
		point=spot
		var toward=w.relay.centers[id]-point
		yaw=atan2(toward.x,toward.z)
		build()
		book.mark=-1
		w.relay.voice_t=0.
		g.menu("")
		g.sound("ping",-7)
		g.notice(JOBS[kind]+"   /   M → J 看外勤舆图   ·   Ctrl 轻步   L 响饵",4.)
	elif taken:
		if host!=id:
			book.line="请交给"+title(host)+"的"+w.relay.LOCAL[host][0]+"。"
			return
		hand_in()
	elif pending!=id:
		pending=id
		book.line="再按一次 5 将撤单。合上驻站簿可保留任务。"
		return
	else:
		clear()
		book.line="已撤单。今天仍可以接取其他工作。"
	g.save()

func hand_in():
	dispatched[host]=w.night_count
	completed+=1
	var extra=LOOT[kind]
	var pay=65 if noisy else 48
	var result=Pack.ITEMS[extra]+" ×1"
	if g.camp.enabled and g.camp.packs.weight()+Pack.MASS[extra]<=g.camp.packs.limit():
		g.camp.d.pack[extra]+=1
	elif w.bike.weight()+Pack.MASS[extra]<=w.bike.LIMIT:
		w.bike.cargo[extra]+=1
		result+="（货箱）"
	else:
		pay+=12
		result="物资折现"
	g.scrap+=pay
	g.points(110 if noisy else 138)
	if completed%3==0:
		g.skill_pts+=1
		result+="   技能点 +1"
	var r=w.relay
	r.subtitle=r.LOCAL[host][0]+"    ·    "+THANKS[kind]
	r.supply=("紧急抢修" if noisy else "静默回收")+"    /    零件 +%d    经验 +%d    "%[pay,110 if noisy else 138]+result
	r.voice_t=5.5
	if not r.residents.is_empty():r.residents[0].anim.play("Talk",.15)
	g.sound("rank",-7)
	g.menu("")
	clear()

func survey(id):
	var base=w.relay.centers[id]
	var rng=RandomNumberGenerator.new()
	rng.seed=91911+id*7919+w.night_count*733+completed*311
	var bearing=rng.randf()*TAU
	# Island counters send the player to the far shore if there is no dry clearing nearby.
	for i in 380:
		var angle=bearing+i*2.39996
		var radius=rng.randf_range(102.,168.+minf(85.,i)) if i<124 else rng.randf_range(254.,minf(930.,345.+(i-124)*4.))
		var q=base+Vector3(sin(angle),0,cos(angle))*radius
		if not Bounds.contains(q,15.):continue
		q.y=w.height(q.x,q.z)
		if w.relay.safe(q,38.) or w.hearth.protected(q,31.) or w.wayhouse.on_deck(q) or not w.threat.can_spawn(q):continue
		if w.land.slope(q.x,q.z).y<.94:continue
		if q.distance_to(w.bastion.HOME)<185.:continue
		if q.distance_to(w.rivers.BRIDGE)<35.:continue
		var tile=Vector2i(floori(q.x/24.),floori(q.z/24.))
		var open=true
		for x in range(-1,2):
			for z in range(-1,2):
				for tree in w.trees.near.get(tile+Vector2i(x,z),[]):
					if tree[0].distance_squared_to(q)<13.:open=false
		for side in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			var test=q+side*1.48
			if absf(w.height(test.x,test.z)-q.y)>.36 or g.ray(q+Vector3.UP*.76,side,2.3):open=false
		if open:return q
	return Vector3.INF

func build():
	var k=g.k
	rig=StaticBody3D.new()
	rig.name="FieldReceiver"
	w.root.add_child(rig)
	rig.position=point
	rig.rotation.y=yaw
	var iron=k.uniform("383c38",.64,.49)
	var brass=k.uniform("bb863e",.65,.48)
	var local=Vector3(0,.015,0)
	k.model("@wooden_military_crate",local,.0,Vector3(1.24,1.53,1.53),87.,rig)
	k.solid(Vector3(0,.424,0),Vector3(1.54,1.048,.79),rig)
	k.model("portable_generator",Vector3(-1.37,.02,-.04),.18,Vector3.ONE*1.21,79.,rig)
	k.solid(Vector3(-1.37,.36,-.04),Vector3(1.,.73,.68),rig,Vector3(0,.18,0))
	k.model("vintage_radio_transceiver",Vector3(-.26,.736,.04),.0,Vector3.ONE*1.38,67.,rig)
	k.part(rig,Vector3(0,.718,0),Vector3(1.55,.028,.796),iron)
	for side in [-1.,1.]:
		k.part(rig,Vector3(.6*side,.344,.0),Vector3(.034,.727,.804),brass)
	var mast=Vector3(-.622,0,-.33)
	k.part(rig,mast+Vector3.UP*1.112,Vector3(.044,2.72,.044),iron,"pipe")
	for i in 4:
		k.part(rig,mast+Vector3.UP*(1.61+i*.167),Vector3(.63-.115*i,.021,.021),iron,"pipe",Vector3(0,.21,PI*.5))
	k.part(rig,mast+Vector3.UP*2.416,Vector3(.117,.077,.117),brass,"pipe")
	lamp=k.part(rig,mast+Vector3.UP*2.52,Vector3(.092,.136,.092),k.uniform("ffa553",.15,.32,4.5),"pipe")
	beacon=OmniLight3D.new()
	beacon.position=mast+Vector3.UP*2.49
	beacon.light_color=Color("ffc48a")
	beacon.omni_range=4.5
	rig.add_child(beacon)
	var side_box=Vector3(1.33,.02,.04)
	k.model(["+metal_toolbox","ammo_box","@wooden_military_crate"][kind],side_box,-.17,Vector3.ONE*[1.41,2.31,.74][kind],56.,rig)
	var size=[Vector3(.56,.43,.38),Vector3(.2,.41,.6),Vector3(.92,.35,.39)][kind]
	k.solid(side_box+Vector3.UP*size.y*.5,size,rig,Vector3(0,-.17,0))
	tray=preload("res://scripts/recovery_tray.gd").new()
	rig.add_child(tray)
	tray.setup(k,kind,seals,ready,taken)
	if taken:power_down()
	elif ready:green()

func power_down():
	lamp.visible=true
	lamp.material_override=g.k.uniform("39463d",.33,.32)
	beacon.visible=false

func green():
	tray.update_locks(seals,true,false)
	lamp.visible=true
	lamp.material_override=g.k.uniform("79f5be",.1,.21,3.5)
	beacon.light_color=Color("83ffcb")


func distance():
	return g.player.position.distance_to(point)

func close():
	if host<0 or taken or w.riding() or w.binoculars or w.wayhouse.previewing or distance()>2.95:return false
	var delta=point+Vector3.UP*.94-g.cam.global_position
	if -g.cam.global_basis.z.dot(delta.normalized())<.33:return false
	var impact=g.ray(g.cam.global_position,delta.normalized(),delta.length())
	return not impact or impact.collider==rig

func tolerance():
	# A pair of pliers in the player's pack holds the terminal steady.
	return .169 if g.camp.enabled and g.camp.d.pack[9]>0 else .115

func cursor():
	return pingpong(clock*(.64+kind*.071+seals*.061),1.)

func goal():
	return [.25,.68,.42,.78,.32][(kind+seals)%5]

func interact():
	if not close():return false
	if ready:
		taken=true
		tray.collect(g.cam)
		power_down()
		g.sound("load",-4)
		g.notice("已取走"+PARTS[kind]+"    /    回到"+title(host)+"，驻站簿按 5 交还",4.)
		g.save()
	elif remaining>0.:
		g.notice("设备运转中，留在 18 米内掩护它。",2.)
	elif g.camp.packs.timer>0.:
		g.notice("先用完手里的物品")
	elif not squeeze and delay<=0.:
		squeeze=true
		missed=absf(cursor()-goal())>tolerance()
		taps=0.
	return true

func calibrate():
	delay=.25
	squeeze=false
	if missed:
		g.sound("click",-5,.72)
		delay=.43
		return
	seals+=1
	tray.update_locks(seals,false,false)
	g.sound("ping",-9,1.+.17*seals)
	if seals>=3:
		ready=true
		green()
		g.notice("静默回收成功   ·   按 E 取走"+PARTS[kind])
	g.save()

func wave(count,alert):
	# Arrivals are outside arm's reach, with guards beyond their fire arcs.
	var placed=0
	var offset=randf()*TAU
	for j in count*7:
		if placed>=count or w.threat.strength()>=27:break
		var d=randf_range(19.,27.) if alert else randf_range(7.,15.)
		var q=point+Vector3.FORWARD.rotated(Vector3.UP,offset+j*2.4)*d
		if not Bounds.contains(q,2.):continue
		q.y=w.height(q.x,q.z)
		if q.distance_to(g.player.position)<(10. if alert else 6.) or not w.threat.can_spawn(q):continue
		if w.relay.safe(q,19.):continue
		var rank=1 if placed in [1,4] else 0
		if placed==0 and alert and remaining<SHIFT-1.:rank=2
		w.threat.deploy(q,rank,alert)
		placed+=1
	return placed

func force_start():
	squeeze=false
	noisy=true
	remaining=SHIFT
	wave_due=7.
	beacon.light_color=Color("ff5234")
	g.sound("alarm",-11,.89,point)
	g.warning("警笛响了    /    守在设备 18 米内")
	for z in g.swarm.live:
		if z.has("field") and z.pos.distance_to(point)<61.:
			z.alert=true
			z.bait=false
	for entry in g.swarm.arrivals:
		if entry.pos.distance_to(point)<61.:entry.alert=true
	wave(5,true)
	g.save()

func step(d):
	if host<0 or taken:return
	var dist=distance()
	if dist>80.:
		squeeze=false
		if dist>155. and first_wave:reset_area()
		return
	if w.flight.active or w.transit() or w.in_battle():
		squeeze=false
		return
	clock+=d
	delay=maxf(0.,delay-d)
	lamp.visible=ready or fposmod(clock,1.4)<.78
	beacon.light_energy=.76 if ready else (.25+1.16*float(lamp.visible))
	if ready:return
	if dist<51. and not first_wave:
		first_wave=true
		if remaining<=0.:wave(3,false)
	if remaining>0.:
		beacon.light_color=Color("ff5234")
		if dist>18. or w.riding():return
		remaining=maxf(0.,remaining-d)
		wave_due-=d
		if wave_due<=0. and remaining>3.:
			wave(3,true)
			wave_due=8.2
			g.sound("alarm",-16,1.17,point)
		if remaining<=0.:
			ready=true
			green()
			g.sound("rank",-7)
			g.notice("应急供电已恢复    /    回到设备按 E 取走"+PARTS[kind])
			g.save()
		return
	if not squeeze:return
	if not close() or g.hurt>.38:
		squeeze=false
		taps=0.
		return
	if g.down(KEY_E):
		taps+=d
		if taps>=1.16:force_start()
	else:calibrate()

func draw(u):
	if host<0 or w.in_battle() or w.transit() or w.flight.active:return
	var goal_pos=destination()
	var delta=goal_pos-g.player.position
	var dist=delta.length()
	var angle=wrapf(atan2(delta.x,-delta.z)+g.yaw,-PI,PI)
	var aim=title(host)+"  ·  J → 5 交还" if taken else JOBS[kind]
	var tone=TONE
	if dist>3. or taken:
		var tag=aim+"    %d m"%roundi(dist)
		if absf(angle)>1.:tag=("‹  " if angle<0. else "")+tag+("  ›" if angle>0. else "")
		var pos=800.+clampf(angle,-1.,1.)*233.
		if g.banner_time<=0. and (not w.riding() or w.bike.active):
			u.txt(tag,pos,153,17,tone,u.cn,1,true)
		if not g.cam.is_position_behind(goal_pos+Vector3.UP*2.7):
			var q=g.cam.unproject_position(goal_pos+Vector3.UP*2.7)-u.origin
			if q.x>100. and q.x<1480. and q.y>159. and q.y<690.:
				u.draw_arc(q,7.,0.,TAU,20,tone,2.)
				u.draw_circle(q,2.5,tone)
	if taken or dist>55.:return
	if remaining>0.:
		u.box(551,580,498,76,Color("09171dea"))
		var help="下车掩护" if w.riding() else ("离开范围，回到 18 米内" if dist>18. else "正在抢修   ·   坚守 18 米范围")
		u.txt(help+"    %02d 秒"%ceili(remaining),800,615,20,u.AMBER,u.cn,1)
		u.bar(580,632,440,6,1.-remaining/SHIFT,tone)
		return
	if w.riding() or w.binoculars or w.wayhouse.previewing:return
	if not close():
		if dist<5.:u.txt("靠近并面向"+TOOLS[kind],800,565,18,tone,u.cn,1,true)
		return
	if ready:
		u.box(566,518,468,51,Color("08171bec"))
		u.txt("E    取走"+PARTS[kind]+"    ·    返回"+title(host),800,551,19,u.GREEN,u.cn,1)
		return
	u.box(508,541,584,133,Color("09171df0"))
	u.box(508,541,4,133,tone)
	u.txt(TOOLS[kind]+"   /   "+LABELS[kind]+"   %d / 3"%seals,536,576,21,u.WHITE)
	u.txt("错过了，再试一次" if delay>0. and missed else ("工具钳辅助" if tolerance()>.12 else "静默操作"),1062,576,16,u.AMBER if delay>0. else tone,u.cn,2)
	u.box(538,600,524,8,u.MUTED)
	var width=tolerance()
	u.box(538+524*(goal()-width),599,1048*width,10,u.GREEN)
	u.box(536+524*cursor(),593,4,23,u.WHITE)
	u.txt("绿区点按 E 静默校准    /    长按 E 强启，警报将引来尸群",800,649,18,u.AMBER if squeeze else u.WHITE,u.cn,1)
	if squeeze:u.bar(512,670,580,4,taps/1.16,u.AMBER)

func destination():
	return w.relay.desks[host].origin if taken else point

func can_return():
	if host<0 or not taken or w.in_battle():return false
	return w.mail.visited(host-35) if host>=35 else w.fast_link(host) or g.cheats[2]

func return_trip():
	if not can_return():return
	if host>=35:
		w.mail.current=host-35
		w.travel(-3)
	else:w.travel(host)

func ring(u,pt,r):
	u.draw_arc(pt,r,0,TAU,36,u.INK,5.,true)
	u.draw_arc(pt,r,0,TAU,36,TONE,2.3,true)

func draw_chart(u):
	# Zoom the surveyed terrain around the two ends of this job. Long
	# detours leave an edge arrow instead of shrinking the chart to a dot.
	var base=w.xy(w.relay.desks[host].origin)
	var site=w.xy(point)
	var here=w.xy(g.player.position)
	var target=base if taken else site
	var span=clampf(base.distance_to(site)*1.52,360.,1600.)
	var start=((base+site)*.5-Vector2.ONE*span*.5).clamp(Bounds.ATLAS_ORIGIN,Bounds.ATLAS_ORIGIN+Vector2.ONE*(Bounds.SPAN-span))
	var origin=Vector2(141,119)
	var side=648.
	var scale=side/span
	var src=(start-Bounds.ATLAS_ORIGIN)/Bounds.SPAN
	var texture_size=w.atlas.get_size()
	u.box(108,42,1384,818,Color("09181dfa"))
	u.box(108,42,1384,3,TONE)
	u.txt("外 勤 舆 图",141,94,26,u.WHITE)
	u.txt("北 ↑     ·     %d m × %d m"%[roundi(span),roundi(span)],788,91,16,u.ASH,u.cn,2)
	u.draw_texture_rect_region(w.atlas,Rect2(origin,Vector2.ONE*side),Rect2(texture_size*src,texture_size*span/Bounds.SPAN))
	for i in 9:
		u.box(origin.x+i*side/8.,origin.y,1,side,Color("eaf8f629"))
		u.box(origin.x,origin.y+i*side/8.,side,1,Color("eaf8f629"))
	u.border(origin.x,origin.y,side,side,u.LINE)
	var depot=origin+(base-start)*scale
	var field=origin+(site-start)*scale
	var end=origin+(target-start)*scale
	var center=origin+Vector2.ONE*side*.5
	var off=origin+(here-start)*scale-center
	var edge=maxf(absf(off.x),absf(off.y))/(side*.5-14.)
	var player=center+off/maxf(1.,edge)
	u.draw_dashed_line(player,end,u.INK,5.,8.)
	u.draw_dashed_line(player,end,TONE,2.,8.)
	u.draw_circle(depot,11,u.INK)
	u.draw_circle(depot,7,u.GREEN)
	u.draw_rect(Rect2(field-Vector2.ONE*10.,Vector2.ONE*20.),u.INK)
	u.draw_rect(Rect2(field-Vector2.ONE*6.,Vector2.ONE*12.),u.AMBER)
	ring(u,end,16.)
	u.draw_circle(player,10.,u.INK)
	u.tri(player,off.angle()+PI*.5 if edge>1. else -g.yaw,u.WHITE,8.)
	u.txt("▲  你在图外" if edge>1. else "▲  你的位置",141,812,17,u.WHITE)
	u.txt("●  柜台",325,812,17,u.GREEN)
	u.txt("■  设备",454,812,17,u.AMBER)
	u.txt("虚线为直线方位",788,812,16,u.ASH,u.cn,2)
	u.btn("wild_job","全境舆图",872,68,260,50,false,"J",18)
	u.btn("resume","继续游戏",1150,68,302,50,false,"M",18)
	u.txt(JOBS[kind],872,207,38,u.WHITE)
	u.txt(title(host)+"   /   "+w.relay.LOCAL[host][0]+"     ·     "+PARTS[kind],874,251,20,u.ASH)
	u.txt(VOICE[kind],874,307,19,u.WHITE)
	u.box(872,355,580,171,Color("163136"))
	u.box(872,355,4,171,TONE)
	var dest=title(host) if taken else TOOLS[kind]
	var dist=here.distance_to(target)
	var azimuth=posmod(roundi(rad_to_deg(atan2(target.x-here.x,here.y-target.y))),360)
	u.txt("目标    /    "+dest,894,395,21,TONE)
	u.txt("%d m     ·     %03d°"%[roundi(dist),azimuth] if dist>2. else "就在附近",1428,395,20,u.WHITE,u.cn,2)
	var status=LABELS[kind]+"    %d / 3"%seals
	var detail="白线进入绿区时点按 E。长按 E 强启会触发警报。"
	if taken:
		status="已取走"+PARTS[kind]
		detail="回原柜台按 J 翻开驻站簿，按 5 交还物资。"
	elif ready:
		status="设备已解锁"
		detail="面向设备按 E 取走"+PARTS[kind]+"。"
	elif remaining>0.:
		status="应急供电还需 %d 秒"%ceili(remaining)
		detail="下车，留在设备 18 米内。离开范围会暂停。"
	u.txt(status,894,451,24,u.WHITE)
	u.txt(detail,894,493,18,u.ASH)
	u.txt("静默回收    /    48 零件    ·    138 经验",874,595,19,u.ASH if noisy else u.GREEN)
	u.txt("应急供电    /    65 零件    ·    110 经验",874,637,19,u.AMBER if noisy else u.ASH)
	u.txt("已交还 %d 单    ·    再完成 %d 单获得技能点"%[completed,3-completed%3],874,694,17,u.ASH)
	if can_return():u.btn("wild_return","返回委托驿站附近",872,749,580,63,true,"Enter",21)
	elif taken:u.txt("请沿原路返回，快速通行暂不可用。",873,790,20,u.AMBER)
	else:
		u.box(872,749,580,63,u.MUTED)
		u.txt("Ctrl  轻步      L  投掷响饵      V  背袭或打断扑击",1162,788,18,u.WHITE,u.cn,1)
