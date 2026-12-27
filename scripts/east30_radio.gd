extends RefCounted
# The receiver displays three strips of the band at once. Its local
# oscillator, the beat pitch and the waveform all follow the same error.
const JOBS=preload("res://scripts/east29_traffic_piers.gd")
const BANDS=[.163,.561,.845]
const CALL=["潮汐港  ·  灯务","蚝湾养殖社","远海测绘队"]
const TONES=[.82,1.08,1.34]
const GREEN=Color("94edbe")
const AMBER=Color("f4bf73")
var v
var g
var w
var dial=.356
var lock_on=.0
var hear=-1
var best=-1
var now=.0
var click=.0
var known=[]
var last=""
var started=false
var tones=[]
var beep
var tone_gap=.0

func _init(host):
	v=host
	g=v.g
	w=v.w

func state():
	return known.duplicate()

func restore(raw):
	known.clear()
	if raw is Array:
		for entry in raw:
			if entry in [0,1,2] and entry not in known:known.append(entry)

func open():
	lock_on=.0
	dial=.356
	now=.0
	click=.0
	hear=-1
	best=-1
	tone_gap=.0
	last=""
	started=false
	w.boat.watch._day(w.boat)
	if not beep and not g.testing:
		# Shape the onset and release of a short keyed carrier to avoid
		# clicks. No recorded speech and no allocation during reception.
		var size=2880
		var data=PackedByteArray()
		data.resize(size*2)
		for i in size:
			var x=float(i)/size
			var envelope=smoothstep(.0,.047,x)*(1.-smoothstep(.7,1.,x))
			data.encode_s16(i*2,int((sin(x*TAU*91.)+.17*sin(x*TAU*182.))*envelope*12234.))
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=24000
		wav.data=data
		beep=AudioStreamPlayer.new()
		beep.stream=wav
		beep.volume_db=-17.
		g.add_child(beep)

func stop():
	if beep:beep.stop()

func tune(delta):
	dial=clampf(dial+delta,.0,1.)

func key(code):
	if code in [KEY_A,KEY_LEFT]:tune(-.005)
	if code in [KEY_D,KEY_RIGHT]:tune(.005)
	if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:action("rx_set")
	if code in [KEY_1,KEY_2,KEY_3]:action("rx_"+str(code-KEY_1))

func action(id):
	match id:
		"rx_less":tune(-.012)
		"rx_more":tune(.012)
		"rx_set":accept()
		"rx_0","rx_1","rx_2":
			var i=int(id[-1])
			if i in known:dial=BANDS[i]
			else:dial=BANDS[i]-.069
		_:return

func pointer(ev):
	var x=ev.position-g.hud.origin
	var bar=Rect2(322,262,956,183)
	if ev is InputEventMouseButton:
		if ev.button_index==MOUSE_BUTTON_WHEEL_UP or ev.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			if ev.pressed:tune(.007 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else -.007)
			return true
		if ev.button_index==MOUSE_BUTTON_LEFT:
			started=ev.pressed and bar.has_point(x)
			if started:
				dial=clampf((x.x-331.)/938.,.0,1.)
				return true
	elif ev is InputEventMouseMotion and started:
		dial=clampf((x.x-331.)/938.,.0,1.)
		return true
	return false

func strength(x,i):
	var f=absf(x-BANDS[i])
	return exp(-f*f*1511.)

func step(dt):
	now+=dt
	var held=Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var back=Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	if held!=back:
		var speed=.048 if Input.is_key_pressed(KEY_SHIFT) else .23
		tune(dt*speed*(1. if held else -1.))
	var quality=.0
	best=0
	for j in 3:
		var q=strength(dial,j)
		if q>quality:
			best=j
			quality=q
	tone_gap-=dt
	if beep and tone_gap<=.0 and quality>.178:
		tone_gap=.23+(.89-quality)*.69
		beep.pitch_scale=TONES[best]+minf(.16,absf(BANDS[best]-dial)*4.)
		beep.volume_db=-25.+quality*7.
		beep.play()
	if quality>.749:
		if hear!=best:lock_on=.0
		hear=best
		lock_on=minf(1.,lock_on+dt*1.47)
		if lock_on>=1. and not best in known:
			known.append(best)
			g.points(18)
			g.save()
			last="收录新呼号    /    +18 XP"
	else:
		hear=-1
		lock_on=.0

func task():
	if hear<0 or lock_on<1.:return -1
	var b=w.boat
	var at=JOBS.BERTHS[232 if hear==1 else 231]
	return b.watch.next(b,at,hear)

func accept():
	var j=task()
	if j<0:
		if hear<0 or lock_on<1.:last="先将频率对准一个峰顶，等信号稳定。"
		elif hear==2:last="旧物都已入档。" if w.boat.watch.archive.size()==3 else "回声需要对应航灯的方位，先接下灯务。"
		elif hear==1 and w.boat.watch.baskets>0:last="船上还有鲜蚝，先到养殖社交售。"
		else:last="今日已完工，明早来听新消息。"
		return
	w.boat.watch.preferred=hear
	w.boat.watch.assignment=j
	v.e.atlas.destination=232 if hear==1 else 231
	walk_notice("已接收    /    "+JOBS.LABELS[j]+"    ·    M 前往"+JOBS.NAMES[v.e.atlas.destination]+"，上船后按 7 引航")

func walk_notice(txt):
	g.menu("")
	g.notice(txt,7.)
	g.sound("load",-10)
	g.save()

func draw(u):
	var name="海鸿 1307    /    驾驶台分机"
	u.box(0,0,1600,900,Color("04131992"))
	u.box(274,116,1052,668,Color("162727fc"))
	u.box(274,116,1052,6,AMBER)
	u.txt(name,319,180,31,u.WHITE)
	u.txt("呼号   %d / 3      ·      %s"%( [known.size(),w.time_text()] ),1274,176,20,AMBER,u.cn,2)
	u.txt("拖动橙色指针寻找波峰，停稳后按空格接单。可用 A D 调谐，按住 Shift 微调。",320,226,20,u.ASH)
	u.box(309,255,982,221,Color("061918"))
	for j in 21:
		var x=331.+j*46.9
		u.box(x,266,1.,165.,Color("263c38"))
		if j%2==0:u.txt("%03d"%(j*5),x,456,15,u.ASH,u.nums,1)
	for i in 6:u.box(331.,277.+i*30.,938.,1.,Color("233938"))
	var points=PackedVector2Array()
	for j in 384:
		var x=j/383.
		var level=.0
		for a in 3:
			level+=strength(x,a)*(.91+.045*cos(x*76.+now*2.9)+.038*sin(j*9.27+now*7.8))
		level+=.049*(.5+sin(18.94*j+now*11.3)*.3+cos(j*4.16)*.3)
		points.append(Vector2(331.+x*938.,421.-138.*level))
	u.draw_polyline(points,GREEN,2.,true)
	var mark=331.+dial*938.
	u.box(mark-1.6,272.,3.2,160.,AMBER)
	u.draw_colored_polygon(PackedVector2Array([Vector2(mark-8,268),Vector2(mark+8,268),Vector2(mark,282)]),AMBER)
	for n in 3:
		var title=CALL[n] if n in known else "未知呼号    %02d"%(n+1)
		u.btn("rx_"+str(n),title,310+n*331,494,319,53,n==hear,str(n+1),19)
	u.bar(310.,564.,980.,5.,lock_on,GREEN)
	var j=task()
	var line="底噪    /    对准绿色波峰" if hear<0 else "正在收听    /    "+CALL[hear]
	if lock_on>=1.:
		line=CALL[hear]+"    ·    "
		if j>=0:line+=JOBS.LABELS[j]+"    /    "+w.boat.watch.KIND[hear]
		elif hear==2 and w.boat.watch.archive.size()<3:line+="先校准航灯获取方位"
		elif hear==1 and w.boat.watch.baskets:line+="请先交售鲜蚝"
		else:line+="暂无委托"
	u.txt(line,311,616,22,GREEN)
	u.txt(last if last else "第一次收到呼号会自动存下频率。日后按 1 至 3 可重新收听。",311,656,18,u.ASH)
	u.btn("rx_less","降低",310,689,165,59,false,"A")
	u.btn("rx_more","升高",489,689,165,59,false,"D")
	u.btn("rx_set","接收委托",670,689,384,59,true,"SPACE")
	u.btn("visit_back","离开",1070,689,220,59,false,"ESC")
