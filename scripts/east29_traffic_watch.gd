extends RefCounted
# The local cooperative's register is independent of the legacy open-sea
# salvage campaign. A lamp releases one bearing. Survey finds are permanent,
# lamp servicing and oyster baskets renew on the same day as the fishery.
const W=preload("res://scripts/east29_traffic_piers.gd")
const ARTIFACT=["木匣罗盘","青铜船钟","轮机舱挂钟"]
const LOGS=[
	"铜针仍然指北，匣底刻着「潮汐渡，春运首班」。",
	"钟口刻了三道浅痕。旧时末班船靠港，要敲三声钟。",
	"秒针停在凌晨四点，那是蚝湾早市开场的时间。"]
const KIND=["校准航灯","起吊蚝笼","定位旧物"]
const OP=["灯","蚝","探"]
const UP=Vector3.UP
const RADIUS=21.3
const CAP=6
const PERIOD=326.
const SCAN=3.16
const HUE=Color("ee9951")
const OK=Color("62e2b9")
const TARGETS=[Vector2(.451,-.494),Vector2(-.391,.512),Vector2(-.591,-.344)]
var art=preload("res://scripts/east29_traffic_watch_art.gd").new()
var ui=preload("res://scripts/east29_traffic_watch_ui.gd").new()
var seeking=-1
var day=-1
var served=[]
var bearings=[]
var archive=[]
var baskets=0
var value=0
var paid=0
var preferred=-1
var closer=-1
var range2=INF
var op=-1
var active:bool:
	get:return op>=0
var mode:int:
	get:return kind(op) if active else -1
var timer=.0
var dial=.0
var ideal=.0
var score=.0
var progress=.0
var landing=.0
var cursor=Vector2.ZERO
var signal_age=.0
var sweep=Vector2.ZERO
var tone=0.
var aim=Vector2.ZERO
var assignment=-1
var flow=Vector3.ZERO

func kind(j):return int(j/3.)

func reset():
	seeking=-1
	closer=-1
	range2=INF
	flow=Vector3.ZERO
	_abort()

func _abort():
	op=-1
	timer=.0
	dial=.0
	ideal=.0
	progress=.0
	score=.0
	landing=.0
	cursor=Vector2.ZERO
	signal_age=.0
	sweep=Vector2.ZERO
	tone=.0
	art.lower()

func _day(b):
	if day==b.world.night_count:return
	day=b.world.night_count
	served.clear()

func state():
	return {"day":day,"served":served.duplicate(),"bearings":bearings.duplicate(),"archive":archive.duplicate(),
		"baskets":baskets,"value":value,"paid":paid,"priority":preferred,"assignment":assignment,"seeking":seeking,
		"op":op,"elapsed":timer,"trim":dial,"progress":progress,"score":score,
		"cursor_x":cursor.x,"cursor_y":cursor.y,"landing":landing}

func _read(source,first,end):
	var out=[]
	if source is Array:
		for raw in source:
			if raw is int or raw is float:
				var v=int(raw)
				if first<=v and v<end and v not in out:out.append(v)
	return out

func _number(d,key,low,high):
	var v=d.get(key,low)
	if v is int or v is float:
		if is_finite(float(v)):return clampf(float(v),low,high)
	return low

func restore(b,d):
	reset()
	if not d is Dictionary:d={}
	day=int(_number(d,"day",-1.,1e7))
	served=_read(d.get("served"),0,6)
	bearings=_read(d.get("bearings"),0,3)
	archive=_read(d.get("archive"),6,9)
	baskets=int(_number(d,"baskets",0.,CAP))
	value=int(_number(d,"value",baskets*18,baskets*35))
	paid=int(_number(d,"paid",.0,1e7))
	preferred=int(_number(d,"priority",-1.,2.))
	assignment=int(_number(d,"assignment",-1.,8.))
	_day(b)
	if not b.active or not b.motor() or b._assisted() or b.fishery.active:return
	var leg=int(_number(d,"seeking",-1.,8.))
	var work=int(_number(d,"op",-1.,8.))
	if available(work) and b._gap(b.pos,W.POSTS[work])<RADIUS:
		_begin(b,work,false)
		timer=_number(d,"elapsed",.0,1e4)
		dial=_number(d,"trim",-1.,1.)
		progress=_number(d,"progress",.0,1.)
		score=_number(d,"score",.0,progress)
		cursor=Vector2(_number(d,"cursor_x",-.99,.99),_number(d,"cursor_y",-.99,.99)).limit_length(.99)
		if progress>=1.:landing=_number(d,"landing",.0,8.)
	elif available(leg):route(b,leg,false)

func available(j):
	if j<0 or j>=W.POSTS.size():return false
	if j<6:return j not in served and (j<3 or baskets<CAP)
	return j-6 in bearings and j not in archive

func office(b):
	if b.active:return 0
	var p=b.g.player.position
	if p.x<11091. or p.z<4904. or absf(p.y-W.FLOOR)>1.28:return 0
	for id in W.SITES:
		var d=p-W.work(id)
		if d.x>.73 and d.x<3.26 and absf(d.z)<3.16:return id
	return 0

func prompt(id):
	if id==232:
		if baskets:return "E    交售鲜蚝 %d 篮     /     零件 +%d"%[baskets,value]
		return "E    蚝湾养殖社    /    查收今日吊养单"
	return "E    潮汐港巡护站    /    领取航灯巡查表"

func visit(b,id):
	_day(b)
	if id==232 and baskets:
		var count=baskets
		var pay=value
		baskets=0
		value=0
		paid+=count
		b.g.scrap+=pay
		b.g.points(11*count)
		var share=""
		var kitchen=b.world.hamlets.supper
		if kitchen and kitchen.has_method("add") and kitchen.add("kelp",count):share="    ·    海带 +%d"%count
		b.g.notice("养殖社收下 %d 篮鲜蚝    ·    零件 +%d"%[count,pay]+share,4.)
		b.g.sound("ping",-9,1.121)
		b.g.save()
		return
	preferred=0 if id==231 else 1
	var at=W.BERTHS[id]
	assignment=next(b,at,preferred)
	if assignment<0 and preferred==0:
		preferred=2
		assignment=next(b,at,preferred)
	if assignment<0:
		var receipt="藏品 %d / 3"%archive.size() if id==231 else "已交 %d 篮"%paid
		b.g.notice("今天的活都做完了    ·    "+receipt+"    /    明天再来",3.3)
		return
	var job=KIND[kind(assignment)]+"    /    "+W.LABELS[assignment]
	b.g.notice(job+"    ·    沿栈桥到尽头按 E 上船，再按 7 引航",5.)
	b.g.sound("load",-9,1.12)
	b.g.save()

func next(_b,p,group=-1):
	var pick=-1
	var least=INF
	for j in W.POSTS.size():
		if group>=0 and group!=kind(j):continue
		if not available(j):continue
		var d=p.distance_squared_to(W.POSTS[j])
		if d<least:
			least=d
			pick=j
	return pick

func route(b,j,announce=true):
	if j<0 or j>=W.POSTS.size():return false
	_day(b)
	if not available(j):
		if j>=6 and j not in archive:
			b.g.notice("先校准"+W.LABELS[j-6]+"，取回回声坐标")
		elif j<6 and j>=3 and baskets>=CAP:b.g.notice("鲜蚝筐已满，按 6 回蚝湾村交售")
		else:b.g.notice("已完成"+W.LABELS[j]+("，明天再来" if j<6 else "的打捞"))
		return false
	assignment=j
	preferred=kind(j)
	b._clear_course()
	var p=W.POSTS[j]
	if b._gap(b.pos,p)<RADIUS-2.:
		b._auto_stop=true
		if announce:b.g.notice("已到"+W.LABELS[j]+"    /    停稳按 E "+KIND[kind(j)])
		return true
	var start=b.pos
	var id=b._nearest(b.pos)
	if id in b.Hydro.BERTHS and b._gap(start,b.BERTHS[id])<12.:
		start=b.BERTHS[id]+b.Hydro.out(id)*39.
	var path=b.hydro.corridor(start,p,b)
	if path.is_empty():
		b.g.notice("浅滩阻挡了作业点，先驶入深水区")
		return false
	if start!=b.pos:path.push_front(start)
	b._routes=path
	b._last_pin=b._pin()
	b._auto_stop=false
	b.anchored=false
	seeking=j
	if announce:b.g.notice("前往"+W.LABELS[j]+"    /    抵达按 E "+KIND[kind(j)],3.11)
	return true

func _direct(b):
	if seeking>=0:
		b._clear_course()
		b.g.notice("已切换手动驾驶")
		return
	_day(b)
	if preferred<0:
		preferred=0 if b._gap(b.pos,W.BERTHS[231])<b._gap(b.pos,W.BERTHS[232]) else 1
	if available(assignment):
		route(b,assignment)
		return
	var j=next(b,b.pos,preferred)
	if j<0 and preferred==1 and baskets:
		b._set_course(232)
		return
	if j<0 and preferred==0:j=next(b,b.pos,2)
	if j<0:j=next(b,b.pos)
	if j<0:
		if baskets:b._set_course(232)
		else:b.g.notice("巡护、打捞与采收都已完成    /    请明日再来")
	else:route(b,j)

func _nearest(b):
	closer=-1
	range2=INF
	for j in W.POSTS.size():
		if not available(j):continue
		var d=b.pos.distance_squared_to(W.POSTS[j])
		if d<range2:
			closer=j
			range2=d

func interact(b):
	if active:
		if progress>=1.:_settle(b)
		else:
			_abort()
			b.g.notice("已收回工具    /    按 E 可重新开始")
		return true
	if b.pos.x<10530. or b.pos.z<4820.:return false
	_day(b)
	_nearest(b)
	if closer<0 or range2>RADIUS*RADIUS:return false
	if absf(b.speed)>2.45:
		b.g.notice("按 S 制动，停稳按 E "+KIND[kind(closer)])
		return true
	_begin(b,closer,true)
	return true

func _begin(b,j,announce):
	_abort()
	b._clear_course()
	b.speed=.0
	b.anchored=true
	b.reef=.0
	b._auto_stop=false
	b._reset_look()
	op=j
	assignment=j
	preferred=mode
	dial=[-.713,.647,-.512][op%3] if mode==0 else .637
	aim=TARGETS[op%3]
	if mode==2:
		signal_age=SCAN
		sweep=cursor
	if announce:b.g.sound("load",-13,1.21)

func key(b,code):
	if not active:
		if code!=KEY_7:return false
		_direct(b)
		return true
	if code==KEY_BACKSPACE:return interact(b)
	if progress>=1.:return true
	if mode==2 and code==KEY_SPACE:
		if cursor.distance_to(aim)<.141:
			progress=1.
			b.g.sound("metal",-11,.783)
		else:
			signal_age=SCAN
			sweep=cursor
			b.g.sound("ping",-14,.812+.42*(1.-clampf(cursor.distance_to(aim),.0,1.)))
	return true

func _settle(b):
	if not active:return
	var j=op
	var method=mode
	var quality=clampf(score,.0,1.)
	_abort()
	if not available(j):return
	assignment=-1
	var info=""
	if j<6:served.append(j)
	match method:
		0:
			var new_log=j not in bearings
			if new_log:bearings.append(j)
			b.g.scrap+=18
			info=W.LABELS[j]+"亮了    ·    零件 +18"
			if new_log:info+="    /    海图已标出"+W.LABELS[j+6]
			else:info+="    /    按 7 继续"
		1:
			var pay=18+roundi(17.*quality)
			value+=pay
			baskets+=1
			info="收好 %d 篮    ·    本篮 %d 零件    /    "%[baskets,pay]
			info+="按 7 去下一组" if next(b,b.pos,1)>=0 else "按 6 返港，在养殖社交售"
		2:
			archive.append(j)
			b.g.scrap+=76
			info=ARTIFACT[j-6]+"    ·    零件 +76    /    "+LOGS[j-6]
	b.g.points([31,18,69][method])
	b.g.sound("ping",-8,1.119)
	b.g.notice(info,5.2)
	b.g.save()

func tide(p,t):
	# The current dies in the entrance basins and peaks in open cuts. It
	# turns through slack water, with the two creeks slightly out of phase.
	if p.x<9210. or p.z<4320.:return Vector3.ZERO
	var f=smoothstep(9210.,10540.,p.x)*smoothstep(4320.,4620.,p.z)
	var y=smoothstep(5060.,5535.,p.z)
	var port=smoothstep(11590.,12210.,p.x)
	var phase=t*TAU/PERIOD+p.x*.00031-p.z*.00058
	var a=.331+1.103*y-.53*port
	var drift=Vector3(sin(a),.0,cos(a))
	var pull=(.439+.783*y+.148*sin(.0081*p.z-.0051*p.x))*sin(phase)
	return drift*f*pull

func drift(b,automated):
	if not b.motor():return Vector3.ZERO
	flow=tide(b.pos,b._clock)
	# The pilot's course controller compensates crossflow. A tied-up hull
	# never drifts and manual low-speed handling remains available in port.
	if automated or b.anchored:return Vector3.ZERO
	return flow*smoothstep(.66,5.1,absf(b.speed))

func _advance(b,dt):
	timer+=dt
	if progress>=1.:
		landing+=dt
		if landing>[1.63,2.48,4.21][mode]:_settle(b)
		return
	var x=float(b.g.down(KEY_D))-float(b.g.down(KEY_A))
	var z=float(b.g.down(KEY_S))-float(b.g.down(KEY_W))
	var was=progress
	match mode:
		0:
			dial=clampf(dial+x*dt*.874,-1.,1.)
			ideal=.389*sin(op*2.19+timer*.47)+.088*cos(timer*1.78+op)
			var error=absf(dial-ideal)
			progress=clampf(progress+dt*(.721 if error<.143 else -.213),.0,1.)
		1:
			dial=clampf(dial+z*dt*.877,-1.,1.)
			ideal=.248*sin(op*1.671+timer*1.168)+.106*cos(timer*.747)
			var error=absf(dial-ideal)
			if b.g.down(KEY_SPACE):
				if error<.274:
					progress=minf(1.,progress+dt*.271)
					score+=(progress-was)*clampf(1.-error*2.12,.0,1.)
				else:progress=maxf(.0,progress-dt*.062)
				score=minf(score,progress)
		2:
			signal_age=maxf(.0,signal_age-dt)
			cursor=(cursor+Vector2(x,z).limit_length(1.)*.669*dt).limit_length(.99)
	if was<1. and progress>=1.:b.g.sound("metal",-11,.826)

func step(b,dt):
	var p=b.pos if b.active else b.g.player.position
	if p.x>=10100. and p.z>=3940.:_day(b)
	if b.active and b.motor():
		if p.x>=10531. and p.z>=4790.:
			_nearest(b)
			if active:_advance(b,dt)
		elif closer>=0:
			closer=-1
			range2=INF
	elif active:_abort()
	art.step(self,b,p)

func hint(b):
	if active:return ""
	if seeking>=0:return KIND[kind(seeking)]+"    /    "+W.LABELS[seeking]+"    %d m"%roundi(b._gap(b.pos,W.POSTS[seeking]))
	if b._assisted():return ""
	if closer>=0 and range2<RADIUS*RADIUS:
		return W.LABELS[closer]+("    /    S 制动后按 E" if absf(b.speed)>2.45 else "    /    E "+KIND[kind(closer)])
	if closer>=0 and range2<81.*81.:
		return W.LABELS[closer]+"    %d m    /    7 自动引航"%roundi(sqrt(range2))
	return ""

func chart_pick(b,p,radius):
	var d2=radius*radius
	var index=-1
	for j in W.POSTS.size():
		if j>=6 and j-6 not in bearings:continue
		var d=b.hydro.xy(W.POSTS[j]).distance_squared_to(p)
		if d<d2:
			d2=d
			index=j
	if index<0:return false
	route(b,index)
	return true
