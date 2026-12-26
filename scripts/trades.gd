extends RefCounted
# The six trades share a local coordinate system. A job only commits when
# the player finishes at the station, and unfinished actions never enter a save.
const TRADES=["伐木工坊","北地食堂","雪橇驿站","守夜人之家","药草铺","供暖站"]
const KEEPERS=["林舟","小梅","周野","沈青","阿榛","唐师傅"]
const VOICES=[
	["北墙风大，廊子的木头得挑没结疤的。","锯台上的木料已经干透了。锯两回，就够搭观星廊。"],
	["吃点热的。山那头没有人家了。","窗边是新鲜苹果，带一个在路上吃。"],
	["这蜡是从旧雪橇上刮下来的，能撑很远。","往西翻过雪岭，极光底下有只鹿。别惊着它。"],
	["那片蓝光是星潮鳐。天黑了，在墙头能看个清楚。","我的罗盘校好了，带上标记去山里找星台吧。"],
	["别拿冻硬的叶子直接敷伤口。先在碗里捣碎。","东边锅炉的余热还能再养一层草，看看扩建图纸吧。"],
	["出门前把暖水袋灌满，过雪线也不冷。","我把热水留在窗边。渴了就自己倒一杯。"]]
const PLANS=["炉边阅读角","临街花窗","药草烘架","北墙观星廊"]
const PARTS=[1,1,2,4]
const PRICE=[12,16,24,40]
const NOTES=["在松火小屋添一把摇椅、软垫和灯，坐下读书恢复体力。","给十二扇窗装花槽，食堂每天多备一份口粮。","用锅炉的余热烘干药草，每天可制作两次药包。","沿双侧木梯登上城墙，敲星铃或使用铜镜眺望极光。"]
const SECOND=["打开木作图纸","拿一份路粮","寄存或取回物资","查看守备电台","处理伤病与出血","喝热水"]
const VERBS=["锯制松木构件","煮苹果姜汤","给雪靴上蜡","校准罗盘","研磨药草","灌满暖水袋"]
const DURATION=[2.08,1.83,1.45,1.3,1.92,1.62]
var h
var w
var g
var art
var rooms=[]
var deck
var room=-1
var target=-1
var option=""
var hint=""
var working=-1
var timer=0.
var at_start=Vector3.ZERO
var boards=0
var built=[false,false,false,false]
var stamps=0
var day=[-1,-1,-1,-1,-1,-1]
var second_day=-1
var picked=-1
var depot=-1
var wax=0.
var heat=0.
var book=false
var report=""
var voice=""
var line_time=0.
var line_id=[0,0,0,0,0,0]
var sitting=false
var resting=Vector3.ZERO
var rest_look=0.
var rest_pitch=0.
var seat_shape

func _init(home):
	h=home
	w=h.w
	g=h.g
	art=preload("res://scripts/shop_art.gd").new(h)
	for side in [-1,1]:
		for j in 3:
			var i=j+3*int(side>0)
			art.build(i,h.center+Vector3(22*side,0,-19+j*18),-side*PI/2.,TRADES[i])
	rooms=art.rooms
	art.finish()
	h.k.at(h.center+h.HOUSE)
	seat_shape=h.k.solid(Vector3(-3.38,.633,2.92),Vector3(.75,.96,.83))
	h.k.at()
	deck=preload("res://scripts/belvedere.gd").new(h)

func state():
	return {"timber":boards,"plans":built.duplicate(),"stamps":stamps,"days":day.duplicate(),"herbs":second_day,"fruit":picked,"depot":depot,"wax":wax,"heat":heat,"book":book}

func restore(d):
	stop()
	boards=clampi(d.get("timber",0),0,9999)
	stamps=clampi(d.get("stamps",0),0,63)
	line_id.fill(0)
	for i in 6:
		day[i]=int(d.days[i]) if d.get("days",[]).size()>i else -1
	for i in 4:
		built[i]=bool(d.plans[i]) if d.get("plans",[]).size()>i else false
		if i<3:art.groups[i].visible=built[i]
	seat_shape.disabled=not built[0]
	deck.set_built(built[3])
	second_day=d.get("herbs",-1)
	picked=d.get("fruit",-1)
	depot=d.get("depot",-1)
	wax=clampf(d.get("wax",0.),0.,480.)
	heat=clampf(d.get("heat",0.),0.,480.)
	book=d.get("book",false)
	for r in rooms:
		var q=r.frame.affine_inverse()*g.player.position
		# Pre-renovation saves can be inside a new shelf, workbench or partition.
		if absf(q.x)<4.12 and absf(q.z)<3.58 and q.y<3.26:
			if not d.has("plans"):g.player.position=r.frame*Vector3(0,.24,.77)
			elif q.z>2.69 and absf(q.x)<1.15:r.open=true
		r.slide=1. if r.open else 0.
		r.door.position=r.frame*Vector3(-1.719*r.slide,.146,3.36)
	report=""
	line_time=0.
	focus()

func stop():
	if sitting:stand()
	cancel()
	for l in art.lamps:l.shadow_enabled=false
	for r in rooms:
		r.slide=0.
		r.open=false
		r.door.position=r.frame*Vector3(0,.146,3.36)
	deck.stop()
	room=-1
	option=""
	target=-1

func cancel():
	if working>=0:rooms[working].tool.transform=rooms[working].rest
	timer=0.
	working=-1

func marker(id,text):
	option=id
	hint=text
	return text

func used(i):
	if i==0:return false
	if i==4 and built[2] and second_day!=w.night_count:return false
	return day[i]==w.night_count

func description(i):
	if used(i):return VERBS[i]+"    ·    明天再来"
	return VERBS[i]+["    ·    10 零件换 2 构件","    ·    恢复饱腹和水分","    ·    冲刺省力 8 分钟","    ·    标出未探访的景点","    ·    制作医疗包","    ·    防寒 8 分钟"][i]

func focus():
	room=-1
	target=-1
	hint=""
	option=""
	var p=g.player.position
	if w.riding() or not h.protected(p):return ""
	if sitting:return marker("stand","起身    ·    移动也能离开座椅")
	if built[0] and h.inside(p) and p.distance_to(h.center+h.HOUSE+Vector3(-3.38,.23,2.92))<1.62:
		return marker("read","坐在炉边读书")
	if built[3]:
		var label=deck.focus()
		if not label.is_empty():return marker("deck",label)
	var c=p-h.center
	if absf(c.x)<15. or absf(c.x)>26.5:return ""
	for r in rooms:
		var q=r.frame.affine_inverse()*p
		if absf(q.x)>4. or q.z< -3.1 or q.z>5.48 or q.y>3.16:continue
		target=r.index
		if q.z<3.19:room=target
		if working>=0:return marker("cancel",VERBS[working]+"中    ·    再按 E 取消")
		if absf(q.x)<1.33 and q.z>1.77 and q.z<5.47:
			return marker("door",("关门" if r.open else "开门")+"    /    "+TRADES[target])
		if room<0:return ""
		# Select by view and reach. Never allow using a fixture through a wall.
		var eye=g.cam.global_position
		var best=INF
		for pair in [["station",r.station,2.49],["side",r.side,2.18],["talk",r.keeper,3.78]]:
			var v=r.frame*pair[1]-eye
			var dist=v.length()
			var dot=-g.cam.global_basis.z.dot(v.normalized())
			if dist>pair[2] or dot<.04:continue
			if pair[0]=="talk" and dot<.956:continue
			var score=(1.-dot)*3.4+dist*.384
			if pair[0]=="talk":score-=.58
			if score<best:
				best=score
				match pair[0]:
					"station":marker("work",description(target))
					"talk":marker("talk","和"+KEEPERS[target]+"聊聊")
					"side":marker("side",SECOND[target] if target!=2 or g.camp.enabled else "领取备用弹药")
		return hint
	return ""

func interact():
	var i=target
	match option:
		"door":
			var r=rooms[i]
			var q=r.frame.affine_inverse()*g.player.position
			if absf(q.z-3.36)<.65 and r.open:
				g.notice("退出门轨范围，再关门")
				return
			r.open=not r.open
			g.sound("oak2",-6,.67,r.door.position)
			g.sound("metal",-14,.73,r.door.position)
		"deck":deck.interact()
		"stand":stand()
		"read":
			sitting=true
			resting=g.player.position
			rest_look=g.yaw
			rest_pitch=g.pitch
			g.stamina=100.
			g.yaw=-.62
			g.pitch=-.13
			seat_camera()
			g.sound("oak1",-9,.72)
			voice="《巡山日记》    十二月十七，晴。\n夜里有人敲响星铃，雪落了我一身。回头一看，天上游过一条鱼。"
			line_time=7.
			if not book:
				book=true
				g.points(35)
				g.save()
		"cancel":cancel()
		"talk":
			rooms[i].anim.play("Talk",.24)
			voice=KEEPERS[i]+"    /    "+TRADES[i]+"\n"+VOICES[i][line_id[i]%2]
			line_id[i]+=1
			line_time=6.
		"work":
			if used(i):
				g.notice("今天的活已经做完，睡到明早再来。")
				return
			if i==0 and not g.cheats[2] and g.scrap<10:
				g.notice("还需要 %d 个零件"%(10-g.scrap))
				return
			rooms[i].anim.play("Think",.26)
			working=i
			line_time=0.
			at_start=g.player.position
			timer=DURATION[i]
			g.sound(["oak3","load","oak1","click","oak0","metal"][i],-9,.77)
		"side":secondary(i)

func seat_camera():
	g.cam.global_position=h.center+h.HOUSE+Vector3(-3.38,1.31,2.92)
	g.cam.rotation=Vector3(clampf(g.pitch,-1.,1.),g.yaw,0.)

func stand():
	sitting=false
	g.yaw=rest_look
	g.pitch=rest_pitch
	g.update_cam()
	line_time=0.

func secondary(i):
	var c=g.camp
	match i:
		0:plans()
		1,2:
			if i==2 and c.enabled:
				c.packs.open("store","雪橇驿站    /    行囊与社区仓库")
				return
			if picked==w.night_count and i==1 or depot==w.night_count and i==2:
				g.notice("今天已经领过，明天再来")
				return
			if i==1:picked=w.night_count
			else:depot=w.night_count
			if c.enabled:
				var count=2 if built[1] else 1
				if c.packs.weight()+count*c.packs.MASS[0]<=c.packs.limit():
					c.d.pack[0]+=count
					g.notice("路粮已放入背包    ·    野战罐头 +%d"%count)
				else:
					c.d.stash[0]+=count
					g.notice("背包放不下，已送入仓库    ·    野战罐头 +%d"%count)
			elif i==1:
				g.kits+=2 if built[1] else 1
				g.notice("领取了医疗补给")
			else:
				g.ammo[0]+=45
				g.notice("领到 45 发备用步枪弹")
		3:g.menu("watch")
		4:
			if c.enabled and (c.d.injury>0 or c.d.bleed):
				c.d.injury=0
				c.d.bleed=false
				g.notice("伤口已清理包扎    ·    伤病和出血已解除")
			else:g.notice("检查完毕，未发现伤病")
		5:
			if c.enabled:c.d.thirst=100.
			g.stamina=100.
			w.cold=0.
			g.notice("热水暖了身子    ·    体力、水分已恢复")
	g.sound("click",-9,1.21)
	g.save()

func finish_job():
	var i=working
	cancel()
	if used(i):return
	var msg=""
	match i:
		0:
			if not g.spend(10):return
			boards+=2
			msg="松木构件 +2    /    现有 %d   ·   B 查看扩建图纸"%boards
		1:
			if g.camp.enabled:
				var d=g.camp.d
				d.hunger=minf(d.hunger+64.,100.)
				d.thirst=minf(d.thirst+36.,100.)
			g.stamina=100.
			g.health=minf(g.maxhp(),g.health+35)
			msg="苹果姜汤    ·    恢复体力、生命和饱腹"
		2:
			wax=480.
			msg="雪靴已打蜡    /    8 分钟内冲刺消耗降低一半"
		3:
			var pin=22
			for n in [22,21,20]:
				if n not in w.outpost.visited:
					pin=n
					break
			w.selected=pin
			w.viewed=pin
			msg="校准完成    /    已标记"+w.NAMES[pin]+"    ·    M 查看路线"
		4:
			if day[i]==w.night_count:second_day=w.night_count
			g.kits+=1
			msg="药草已经捣好，医疗包 +1"
		5:
			w.cold=0.
			heat=480.
			msg="暖水袋装满了    /    8 分钟内免受严寒"
	day[i]=w.night_count
	var was=stamps
	stamps|=1<<i
	if was!=stamps:
		if stamps==63:
			g.scrap+=60
			g.skill_pts+=1
			g.warning("雪松镇的熟面孔    /    六家走访完成    ·    零件 +60    技能点 +1")
		else:g.warning("雪松镇走访    /    %d 家已完成    ·    %s"%[count_stamps(),TRADES[i]])
	g.sound("ping",-8,.97)
	g.notice(msg,4.)
	g.save()

func count_stamps():
	var count=0
	for j in 6:
		if stamps & (1<<j):count+=1
	return count

func step(dt):
	wax=maxf(0.,wax-dt)
	heat=maxf(0.,heat-dt)
	line_time=maxf(0.,line_time-dt)
	if sitting:
		if g.player.position.distance_to(resting)>.086 or w.riding() or w.binoculars:stand()
		else:seat_camera()
	if working>=0:
		if g.player.position.distance_to(at_start)>.66 or w.riding() or w.binoculars:
			cancel()
			g.notice("已停手，材料保留")
		else:
			timer-=dt
			if timer<=0.:finish_job()
	if built[3]:deck.step(dt)
	var local=g.player.position-h.center
	if local.length_squared()<112.*112. or room>=0 or h.active:
		if not h.protected(g.player.position):room=-1
		art.ambience(dt,room,working,1.-timer/DURATION[working] if working>=0 else 0.)
	else:room=-1

func plans():
	report=""
	g.menu("carpentry")

func construct(i):
	if not w.enabled or not h.protected(g.player.position) or g.page!="carpentry" or i<0 or i>=4:return
	if built[i]:return
	if i==3 and not deck.build_safe():
		report="先离开北墙下的施工范围，再铺设木梯。"
		return
	if i==0 and h.inside(g.player.position):
		report="请先走出松火小屋，给木匠留出搬运家具的地方。"
		return
	if working>=0:
		report="等眼前的活儿做完，再开始扩建。"
		return
	if not g.cheats[2]:
		if boards<PARTS[i]:
			report="还差 %d 个构件。西北角伐木工坊里，靠近手锯按 E。"%(PARTS[i]-boards)
			return
		if not g.spend(PRICE[i]):
			report="还缺 %d 个零件，可以先走访六家店。"%(PRICE[i]-g.scrap)
			return
		boards-=PARTS[i]
	built[i]=true
	if i<3:art.groups[i].visible=true
	else:deck.set_built(true)
	if i==0:seat_shape.disabled=false
	g.sound("place",-5,.89)
	report=PLANS[i]+"已完工    /    "+["推门进屋，在壁炉旁找摇椅。","城里两侧的窗台都开花了。","去药草铺试试新的烘架。","从北墙两端登上长廊。"][i]
	g.save()

func draw(u):
	if working>=0:u.bar(685,594,230,4,1.-timer/DURATION[working],u.AMBER)
	if line_time>0:
		var lines=voice.split("\n")
		u.box(431,680,738,92,Color("101d22ee"))
		u.box(431,680,3,92,u.AMBER)
		u.txt(lines[0],457,715,18,u.AMBER)
		u.txt(lines[1],457,749,18,u.WHITE)
	if room>=0 and working<0:
		u.box(34,130,322,85,Color("0c1a20d9"))
		u.txt("雪松镇走访    %d / 6"%count_stamps(),54,162,18,u.AMBER)
		u.txt("柜台  "+VERBS[room]+"    ·    窗边再看看",54,196,15,u.ASH)
		if option=="":
			u.txt("面向柜台上的物品或抬头看店主    ·    E 互动",800,842,17,u.WHITE,u.cn,1,true)

func buffs(u):
	if wax<=0. and heat<=0.:return
	var labels=[]
	if wax>0:labels.append("雪靴  %d:%02d"%[int(wax/60),int(wax)%60])
	if heat>0:labels.append("保温  %d:%02d"%[int(heat/60),int(heat)%60])
	u.txt("     ".join(labels),40,554,17,u.GREEN,u.cn,0,true)

func panel(u):
	u.box(155,74,1290,751,Color("101e24fa"))
	u.box(155,74,1290,4,u.AMBER)
	u.txt("雪松镇    /    木作图纸",205,147,34)
	var supply="材料不限" if g.cheats[2] else "松木构件 %d    ·    零件 %d"%[boards,g.scrap]
	u.txt(supply,1098,144,22,u.AMBER,u.cn,2)
	u.btn("resume","返回小镇",1135,105,259,57,false,"ESC",19)
	u.txt("西北角的伐木工坊可将 10 零件制成 2 个构件。抬头和店主聊天，低头看柜台上的工具。",207,202,18,u.ASH)
	for i in 4:
		var y=232+i*87
		u.box(205,y,1190,1,u.LINE)
		u.txt("%02d    "%(i+1)+PLANS[i],207,y+34,21,u.GREEN if built[i] else u.WHITE)
		u.txt(NOTES[i],270,y+64,17,u.ASH)
		if built[i]:u.txt("已完工",1371,y+49,20,u.GREEN,u.cn,2)
		else:u.btn("expand_"+str(i),"建造",1006,y+15,388,58,g.cheats[2] or boards>=PARTS[i] and g.scrap>=PRICE[i],"%d 构件  ·  %d 零件"%[PARTS[i],PRICE[i]],19)
	u.box(205,586,1190,1,u.LINE)
	u.txt("一家一件事    /    完成六次不同的柜台操作，获得 60 零件和 1 技能点",207,625,20,u.AMBER)
	for i in 6:
		var x=207+i*197
		u.txt(TRADES[i],x,669,18,u.GREEN if stamps & (1<<i) else u.WHITE)
		u.txt(("已完成" if stamps & (1<<i) else ["西北","正西","西南","东北","正东","东南"][i]),x,697,16,u.ASH)
	u.txt(report if report!="" else "西侧从北向南是工坊、食堂、驿站。东侧是守夜人之家、药草铺、供暖站。",207,766,17,u.WHITE)
	u.btn("post_open","其他建设与自动守备",1073,730,321,55,false,"O",19)
