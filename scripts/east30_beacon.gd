extends RefCounted
# The log is optional. A player arriving at the cave can reconstruct
# the watch from the kit itself and return with the lens on another day.
const Art=preload("res://scripts/east30_lantern.gd")
const SPOTS=[Vector2(-3441.1,6004.8),Vector2(-3631.,6078.),Vector2(-3657.33,6080.)]
const TITLES=["西崖交接簿","七号防潮箱","石拱信号灯"]
const ACTIONS=["翻阅交接簿","查看失物","操作岸灯"]
const PATTERN=[0,1,1,0]
const CODE=["短","长"]
const GOLD=Color("ffcb76")
const TEAL=Color("88e2cf")
const BACK=Color("0a1b23f2")
const PAPER=Color("f3e6c8")
const INK=Color("23313a")
const RED=Color("af4934")
const PAY=72
var v
var e
var g
var w
var art
var points=[]
var part=-1
var stage=0
var book=false
var angle=-.121
var time=.0
var power=.0
var pulse=.0
var tick=.0
var count=0
var beat=-1
var wind=.0
var ring=0
var delay=.0
var last=""
var active=false
var was_near=false
var ack=.0
var cooldown=.0
var sent=false
var paid=false
var signal_yaw=.0

func _init(host):
	v=host
	e=v.e
	g=v.g
	w=v.w
	signal_yaw=atan2(Art.TENDER.x-SPOTS[2].x,Art.TENDER.z-SPOTS[2].y)
	for i in 3:
		var q=SPOTS[i]
		var base=Vector3(q.x,w.height(q.x,q.y),q.y)
		var yaw=[PI*.5,-PI*.5,signal_yaw][i]
		var dir=Basis(Vector3.UP,yaw).z
		var at=base+dir*([1.462,1.61,-1.386][i])
		at.y=w.height(at.x,at.z)+.075
		var aim=base+Vector3.UP*[1.322,.892,1.481][i]
		points.append({"kind":"lantern","part":i,"town":242,"base":base,"at":at,"aim":aim,"yaw":yaw,"title":TITLES[i]})
	g.audio["crag_latch"]=preload("res://assets/homecoming/winder.ogg")
	g.audio["coast_call"]=preload("res://assets/aviation/horn.wav")

func state():
	return {"stage":stage,"read":book,"ring":ring,"wind":wind,"power":power,"bearing":angle,"sent":count if stage==2 else 0}

func restore(data):
	if not data is Dictionary:data={}
	book=bool(data.get("read",false))
	stage=clampi(int(data.get("stage",0)),0,3)
	ring=clampi(int(data.get("ring",0)),0,7)
	wind=clampf(float(data.get("wind",.0)),.0,1.)
	power=clampf(float(data.get("power",.0)),.0,1.)
	angle=clampf(float(data.get("bearing",-.121)),-.339,.339)
	if not is_finite(wind):wind=.0
	if not is_finite(power):power=.0
	if not is_finite(angle):angle=-.121
	count=clampi(int(data.get("sent",0)),0,3) if stage==2 else 0
	if stage>=2:
		power=1.
		ring=5
	delay=.0
	was_near=false
	if art:art.stop()

func build(i):
	if not art:art=Art.new(w)
	art.build(i,points[i])

func scan():
	var p=g.player.position
	if p.x> -3426. or p.z<5990. or p.z>6100.:return null
	for i in 3:
		var item=points[i]
		if item.at.distance_squared_to(p)>4.4 or absf(item.at.y-p.y)>1.04:continue
		if i==1 and p.x>item.base.x+.41:continue
		return item
	return null

func detail(item):
	if item.part==2 and stage<2:return "查看岸灯    /    缺聚光镜"
	if item.part==2 and stage==3:return "给远潮号打招呼"
	if item.part==1 and stage<2:return "打开防潮箱    /    整修聚光灯"
	return ACTIONS[item.part]

func walk(dt):
	var p=g.player.position
	if p.x> -3110. or p.z<5790. or p.z>6310.:
		if was_near:
			was_near=false
			if art:art.root.visible=false
		return
	was_near=true
	if art:art.root.visible=true
	tick+=dt
	delay=maxf(.0,delay-dt)
	for i in 3:
		if p.distance_squared_to(points[i].base)<191.*191.:build(i)
	if art:art.tick(tick,stage,p.distance_squared_to(points[1].base)<46.*46.)
	if not e.activities.options() or delay>.0 or e.welcome>1.92 or stage==3:return
	if p.distance_squared_to(points[0].base)<26.*26. and not book:
		g.notice("西崖步道   /   木牌上钉着一本沾了盐的交接簿。",4.)
		delay=38.
	elif p.distance_to(Vector3(-3648.,-4.,6080.))<8.1:
		g.notice("沿着红白浮标和断绳往洞里走。" if stage<2 else "聚光镜已收好。往洞外走，岸灯就在石拱正对面。",4.6)
		delay=24.

func next():
	return 1 if stage<2 else 2

func waypoint():
	var target=points[next()]
	var map=e.atlas.world
	map.clear_pin()
	map.mark(w.xy(target.at))
	g.menu("")
	g.notice("已标出"+target.title+"，循着方位走。")

func open():
	active=true
	part=v.current.part
	time=.0
	if stage!=2:count=0
	beat=-1
	cooldown=.0
	pulse=.0
	ack=.0
	sent=false
	paid=false
	last=""
	build(part)
	art.root.visible=true
	g.msg_time=.0
	if part==0:
		book=true
		stage=maxi(stage,1)
		v.focus(points[0].aim,.304,62.)
		g.sound("click",-11.,.74)
	elif part==1:
		stage=maxi(stage,1)
		v.focus(points[1].aim,.297,55.)
		if stage==2:last="聚光镜已收好。带它回海边的岸灯。"
		if stage==3:last="七号岸灯恢复值守，远潮号已收到灯语。"
		g.sound("crag_latch",-14.,.86)
	else:
		if stage<2:v.focus(points[2].aim,.29,63.)
		else:
			aim()
			art.show_launch(.0,tick,true,false,-angle)
			last="将两道竖线对准石拱里的船灯，再闪出交接簿上的节奏。"
	art.tick(tick,stage,true)

func stop():
	active=false
	if art:art.stop()
	part=-1
	delay=14.

func aim():
	# The observer looks over the rear sight towards the actual responding
	# vessel. Project the heading through the world camera, including FOV.
	g.cam.global_position=points[2].base+Vector3.UP*1.922-Basis(Vector3.UP,signal_yaw).z*.347
	g.cam.fov=27.
	g.cam.look_at(Art.TENDER+Vector3.UP*5.32,Vector3.UP)

func corrected():
	return absf(angle)<.021

func align():
	return ring==5

func key(code):
	match code:
		KEY_A,KEY_LEFT:action("beam_left")
		KEY_D,KEY_RIGHT:action("beam_right")
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:action("beam_work")
		KEY_E,KEY_2:action("beam_long")
		KEY_Q,KEY_1:action("beam_work")
		KEY_R:action("beam_clear")
		KEY_M,KEY_P:action("beam_pin")

func pointer(ev):
	if part!=2 or stage<2 or not ev is InputEventMouseButton or not ev.pressed:return false
	if ev.button_index!=MOUSE_BUTTON_LEFT:return false
	var p=ev.position-g.hud.origin
	if not Rect2(143,176,1314,382).has_point(p):return false
	if ack>.0:return true
	angle=clampf(atan((p.x-800.)/focal()),-.339,.339)
	g.sound("click",-13.,.82)
	return true

func focal():
	return 450./tan(deg_to_rad(13.5))

func action(id):
	if id=="beam_pin":
		waypoint()
		return
	if part==0 or (part==2 and stage<2):
		if id=="beam_work":waypoint()
		return
	if part==1:
		if stage>=2:
			if id=="beam_work":waypoint()
			return
		if id in ["beam_left","beam_right"]:
			ring=posmod(ring+(1 if id=="beam_right" else -1),8)
			power=.0
			g.sound("click",-9.,.79+ring*.049)
			last="镜片上的两道刻线合上了。" if align() else "转到两道白色刻线重合，试着点亮。"
		elif id=="beam_work":
			if cooldown>.0:return
			cooldown=.346
			wind=minf(1.,wind+.213)
			g.sound("crag_latch",-16.,.86+wind*.37)
			last="发电机转起来了，稳住手柄。" if wind<.94 else "电量够了，转动镜圈找到焦点。"
		return
	if part!=2 or ack>.0:return
	if id in ["beam_left","beam_right"]:
		angle=clampf(angle+(.012 if id=="beam_right" else -.012),-.339,.339)
		g.sound("click",-11.,1.18)
	elif id=="beam_clear":
		count=0
		last="遮光板已合拢。再发一遍。"
	elif id in ["beam_work","beam_long"]:
		if cooldown>.0:return
		var long_flash=int(id=="beam_long")
		pulse=.691 if long_flash else .186
		cooldown=pulse+.196
		g.sound("place",-13.,.99 if long_flash else 1.27)
		if not corrected():
			count=0
			last="光束偏到了船的旁边，重新瞄准。"
			return
		if PATTERN[count]!=long_flash:
			count=0
			last="节奏有误。短、长、长、短，再来一遍。"
			return
		count+=1
		last="等待遮光板复位。"
		if count==PATTERN.size():
			ack=3.51
			sent=true
			last="海面上亮起了两盏灯，等他们回信。"
			if stage<3:
				stage=3
				paid=true
				g.scrap+=PAY
				g.points(165)
				g.save()

func step(dt):
	time+=dt
	tick+=dt
	pulse=maxf(.0,pulse-dt)
	cooldown=maxf(.0,cooldown-dt)
	if part==1 and stage<2:
		if align() and wind>=.99:
			power=minf(1.,power+dt*.886)
			if power>=1.:
				stage=2
				last="光斑收紧了。收好聚光镜，去洞外试灯。"
				g.sound("ping",-11.,1.079)
				g.save()
		elif wind>.0:power=maxf(.0,power-dt*.37)
	if part==2 and stage>=2:
		if not g.testing and ack<=.0:
			var turn=float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
			angle=clampf(angle+turn*dt*.163,-.339,.339)
		var answer=fmod(time,2.93)<.195 or fmod(time,2.93)>.631 and fmod(time,2.93)<.96
		if ack>.0:
			var before=ack
			ack=maxf(.0,ack-dt)
			answer=(ack<2.81 and ack>2.51) or (ack<2.11 and ack>1.41) or (ack<.94 and ack>.31)
			if before>=2.8 and ack<2.8:g.sound("coast_call",-12.,.656)
			if ack<=.0:
				last="收到了，岸上也有人。远潮十二号，明早见。"
				count=0
		art.show_launch(dt,tick,answer,pulse>.0,-angle)
	art.tick(tick,stage,true)

func draw(u):
	if part==2 and stage>=2:
		scope(u)
		return
	var x=978.
	var y=112.
	var wide=536.
	u.box(x,y,wide,670.,BACK)
	u.box(x,y,wide,4.,GOLD)
	var left=x+31.
	u.txt("西崖守望     /     " + ["山道","天井","潮线"][part],left,y+47,18,TEAL)
	u.txt(TITLES[part],left,y+98,33,u.WHITE)
	if part!=1:
		u.box(left,y+128,471,329,PAPER)
		u.box(left+19,y+144,3,297,Color("bdab8a"))
		var lines=[]
		if part==0:
			lines=["小满，今晚换你值守。","涨潮时浪打翻了搁在石滩上的箱子。","我捡到半截缆绳，另一截通到洞里。","看见红白浮标，就跟着绳子走。","","装好聚光镜，灯朝着海上的石拱。","让他们知道，我们这边还有人。"]
		else:
			lines=["灯罩裂了，镜圈是空的。","边上还压着一张交接卡。","","备用灯具放在标了 07 的木箱里。","退潮以后，从东边的洞口进去，","天光照到的地方就是。",""]
		for j in lines.size():u.txt(lines[j],left+37,y+174+j*32,21,INK)
		u.txt("短    长    长    短                老柯",left+41,y+425,21,RED)
		u.txt("远潮号已确认回信" if stage==3 else "按 P 将下一个位置标在舆图上。",left,y+516,18,TEAL)
		u.btn("beam_work","标记"+TITLES[next()],left,y+563,311,62,true,"P",19)
	else:
		u.txt("手摇发电    /    调整聚光镜",left,y+139,19,u.ASH)
		var centre=Vector2(x+264.,y+288.)
		var size=103.
		u.draw_circle(centre,size+8.,Color("152e37"))
		u.draw_circle(centre,size-6.,Color("10202b"))
		u.draw_arc(centre,size+4.,.0,TAU,72,Color("608384"),1.5,true)
		for i in 8:
			var dir=Vector2.UP.rotated(TAU*(i-5.)/8.)
			var edge=centre+dir*(size-3.)
			u.draw_line(edge,edge-dir*11.,PAPER,2.,true)
			if ring==i:u.draw_line(centre+dir*65.,centre+dir*93.,GOLD,5.,true)
			if i==5:u.draw_line(edge,edge+dir*15.,PAPER,4.,true)
		var radius=22.+absf(wrapf((5.-ring)*PI/4.,-PI,PI))*10.
		for i in 9:u.draw_circle(centre,radius*1.38-i*2.21,Color(1.,.85,.56,.014+.047*wind))
		u.draw_circle(centre,radius*.43,Color(1.,.89,.59,.063+wind*.83))
		u.txt("校准完成" if stage>=2 else ("稳住" if align() else "对齐刻线"),centre.x,centre.y+142,17,TEAL if align() else u.ASH,u.cn,1)
		u.txt("蓄电",left,y+464,17,u.ASH)
		u.bar(left+61.,y+453,404.,7.,wind,GOLD)
		u.txt("焦点",left,y+496,17,u.ASH)
		u.bar(left+61.,y+485,404.,7.,power,TEAL)
		u.txt(last if last else "按空格摇动手柄发电，再按 A 或 D 转动镜圈。",left,y+540,17,TEAL)
		if stage>=2:u.btn("beam_work","标记海边的岸灯",left,y+563,311,62,true,"P",19)
		else:
			u.btn("beam_left","左转",left,y+563,89,62,false,"A",16)
			u.btn("beam_right","右转",left+99.,y+563,89,62,false,"D",16)
			u.btn("beam_work","发电",left+198.,y+563,117,62,true,"空格",17)
	u.btn("visit_back","离开",left+327.,y+563,145,62,false,"ESC",17)

func scope(u):
	u.box(0.,.0,1600.,117.,BACK)
	u.box(0.,666.,1600.,234.,BACK)
	u.txt("西崖守望",69,74,31,u.WHITE)
	u.txt("07     /     穿过石拱的灯光",250,72,21,u.ASH)
	u.txt(("值守完成    ·    零件 +%d"%PAY if paid else "岸灯已恢复值守") if stage==3 else "岸灯    /    远潮十二号",1518,72,21,TEAL,u.cn,2)
	var x=800.+focal()*tan(angle)
	u.box(121.,128.,1358.,46.,Color("0a1b23b8"))
	var centre=fposmod(180.-rad_to_deg(signal_yaw),360.)
	var mark_y=450.
	for i in range(-9,10):
		var px=800.+focal()*tan(deg_to_rad(i*2.))
		var h=14. if i%2==0 else 7.
		u.box(px,174.-h,1.2,h,PAPER)
		if i%2==0:u.txt("%03d°"%posmod(roundi(centre)+i*2,360),px,149,14,PAPER,u.nums,1)
	u.draw_colored_polygon(PackedVector2Array([Vector2(x-7.,176.),Vector2(x+7.,176.),Vector2(x,189.)]),GOLD)
	var tint=TEAL if corrected() else GOLD
	for s in [-1.,1.]:
		u.box(x+s*26.-1.,mark_y-32.,2.4,64.,tint)
		u.box(x+s*26.-(22. if s>0. else .0),mark_y-1.,22.,2.,tint)
	if pulse>.0:u.box(.0,174.,1600.,492.,Color(1.,.865,.617,minf(.085,pulse*.729)))
	var trail=GOLD if ack>.0 else TEAL
	for i in 4:
		var pos=Vector2(575.+i*150.,608.)
		u.draw_rect(Rect2(pos-Vector2(68.,27.),Vector2(136.,55.)),BACK)
		var d=60. if PATTERN[i] else 13.
		u.box(pos.x-d*.5,pos.y-10,d,5,trail if i<count else u.ASH)
		u.txt(CODE[PATTERN[i]],pos.x,pos.y+17,16,trail if i<count else u.ASH,u.cn,1)
	u.txt(last,800.,720.,22,TEAL if sent else u.WHITE,u.cn,1)
	u.btn("beam_left","向左",113,764,162,64,false,"A",19)
	u.btn("beam_right","向右",287,764,162,64,false,"D",19)
	u.btn("beam_work","短闪",483,764,227,64,corrected() and cooldown<=.0,"空格",19)
	u.btn("beam_long","长闪",722,764,226,64,corrected() and cooldown<=.0,"E",19)
	u.btn("beam_clear","重发",986,764,202,64,false,"R",19)
	u.btn("visit_back","收起岸灯",1202,764,233,64,false,"ESC",19)
	u.txt("也可以直接点击远处的船灯调整方向",800,870,16,u.ASH,u.cn,1)
