extends RefCounted
# A firing begins at the end of preheating. Airflow and remaining wood
# determine the *rate* of change. Heat retention makes early braking useful.
const TARGETS=[874.,1094.,1270.]
const PHASE=["焙干升温","收火转焰","高温保釉"]
const GRADE=["窑变","成器","上品","珍品"]
const PAY=[9,21,34,52]
const LENGTH=12.
const TOTAL=36.
const DIM=Color("102528f6")
var v
var g
var w
var draft
var shape=-1
var mode=0
var heat=703.
var rate=.0
var wood=.26
var air=1
var embers=0.
var passed=.0
var at=.0
var flame=.0
var timer=.0
var hot=.0
var curve=[]
var batch=0
var grade=-1
var paid=0
var coat=0
var best=[-1,-1,-1,-1]
var tip=""
var art
var phase=0
var step_cd=.0
var paused=false

func _init(host):
	v=host
	g=v.g
	w=v.w
	draft=v.modes.porcelain

func state():
	return {"id":shape,"n":batch,"best":best.duplicate(),"active":mode==1,"heat":heat,"duration":at,"wood":wood,"air":air,"hot":hot,"good":passed}

func restore(d):
	if not d is Dictionary:d={}
	var saved=clampi(int(d.get("id",-1)),-1,2)
	shape=saved if saved in draft.prints else -1
	mode=int(bool(d.get("active",false)))
	batch=clampi(int(d.get("n",0)),0,99999)
	heat=clampf(float(d.get("heat",703.)),665.,1470.)
	wood=clampf(float(d.get("wood",.26)),.0,1.)
	air=clampi(int(d.get("air",1)),0,3)
	at=clampf(float(d.get("duration",0.)),.0,TOTAL-.001)
	hot=clampf(float(d.get("hot",0.)),.0,at)
	passed=clampf(float(d.get("good",0.)),.0,at)
	best=[-1,-1,-1,-1]
	if d.get("best") is Array and d.best.size()==4:
		for j in 4:best[j]=clampi(int(d.best[j]),-1,3)
	phase=mini(2,int(at/LENGTH))
	curve.clear()
	paused=mode==1
	rate=.0
	step_cd=.0
	tip=""

func name_of():
	return draft.NAMES[shape] if shape>=0 else "素胎茶盏"

func open():
	art=v.current.lot.node
	if mode==0:
		if shape==-1 and draft.prints.size()>0:shape=draft.prints.back()
		tip="先装窑，等火升起来再调风门。"
	elif mode==1:
		paused=true
		tip="上次的烧制已保留，按空格继续。"
	v.focus(v.current.aim+Vector3.UP*.29,.28,76.)
	illuminate()

func stop():
	if art:v.e.props.exhibits.fire_level(art,.63)
	art=null
	if mode==1:
		paused=true

func key(code):
	match code:
		KEY_A,KEY_LEFT:action("fire_shut")
		KEY_D,KEY_RIGHT:action("fire_open")
		KEY_Q:action("fire_shape")
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:action("fire_go")
		KEY_P:action("fire_pause")
		KEY_M:action("fire_way")

func action(id):
	if id=="fire_shape" and mode==0:
		var pool=[-1]+draft.prints
		shape=pool[(pool.find(shape)+1)%pool.size()]
		tip="青花摹本烧成后有额外报酬。" if shape>=0 else "没有摹图也能烧制一只素胎茶盏。"
		g.sound("click",-14)
	elif id=="fire_way" and mode!=1:
		v.e.atlas.destination=226
		g.menu("")
		g.notice("已标出锦江陶瓷博物馆，靠近莲瓶按 E 临摹。",4.5)
		g.save()
	elif id=="fire_go":
		if mode==0:
			start()
			return
		elif mode==2:
			mode=0
			tip="这次想试试哪件器物？"
			heat=703.
			rate=.0
			grade=-1
			return
		if paused:
			paused=false
			tip="续烧。注意温度变化。"
		elif step_cd<=.0:
			if wood>.917:
				tip="炉膛已满。等木柴烧掉一些。"
				return
			g.sound("place",-10,.84)
			wood=minf(1.,wood+.33)
			step_cd=.39
			tip="加了一根松柴，火势正在变化。"
	elif id=="fire_pause" and mode==1:
		paused=not paused
		tip="已暂停。按空格续烧。" if paused else "继续烧制。"
	elif id in ["fire_shut","fire_open"] and mode==1:
		air=clampi(air+(1 if id=="fire_open" else -1),0,3)
		g.sound("metal",-17,.87)
		illuminate()

func start():
	if mode!=0:return
	if not g.spend(8):
		tip="坯料和松柴共需 8 零件。"
		return
	mode=1
	paused=false
	curve.clear()
	at=.0
	heat=703.
	air=2
	wood=.76
	phase=0
	passed=.0
	hot=.0
	timer=.0
	step_cd=.0
	rate=.0
	tip="先让温度升到金色区间，再调小风门。"
	g.sound("place",-12,1.21)
	g.save()

func illuminate():
	flame=clampf(.22+.49*wood+.08*air+.19*inverse_lerp(703.,1290.,heat),.12,1.)
	if art:v.e.props.exhibits.fire_level(art,flame if mode==1 else .56)

func step(dt):
	if mode!=1 or paused:return
	while dt>.00001 and mode==1:
		var h=minf(.033,dt)
		iterate(h)
		dt-=h
	illuminate()

func iterate(dt):
	step_cd=maxf(.0,step_cd-dt)
	timer-=dt
	var draw=[.0,.33,.68,1.][air]
	var burn=wood*(.26+.74*draw)
	wood=move_toward(wood,.0,(.012+.044*draw)*dt)
	var cooling=11.24+(heat-665.)*(.044+.006*draw)
	var flow=129.*burn-cooling
	rate=lerpf(rate,flow,1.-exp(-2.37*dt))
	heat=clampf(heat+rate*dt,665.,1470.)
	at+=dt
	if timer<.0:
		timer+=.289
		curve.append(Vector2(at,heat))
	var stage=mini(2,int(at/LENGTH))
	if phase!=stage:
		phase=stage
		g.sound("ping",-17,.83+phase*.12)
		tip=PHASE[phase]+"，留意新的温度区间。"
	if heat>1370.:hot+=dt
	if fmod(at,LENGTH)>3.:
		var distance=absf(heat-TARGETS[phase])
		passed+=dt*(1.-smoothstep(48.,104.,distance))
	if at>=TOTAL:finish()

func finish():
	if mode!=1:return
	mode=2
	grade=clampi(int((passed-.84*hot)/6.6),0,3)
	best[shape+1]=maxi(grade,best[shape+1])
	paid=PAY[grade]+(7+3*grade if shape>=0 else 0)
	batch+=1
	g.scrap+=paid
	g.points(13+grade*16)
	w.weather.rest(8.)
	w.advance(8.)
	g.sound("ping",-8,.89+.113*grade)
	tip="出窑，合作社结算了 %d 零件。"%paid
	g.save()

func graph(u):
	u.box(942,286,500,206,Color("08181c"))
	for i in 3:
		var q=TARGETS[i]
		var y=486.-(q-640.)*.222
		u.box(951.+160.*i,y-12.,159.,24.,Color("ecc0644b"))
		u.txt("%d℃"%int(q),965.+160.*i,y-17,15,u.AMBER)
		u.box(951.+160.*i,303.,1.,179.,Color("46575887"))
	var trace=PackedVector2Array()
	for p in curve:trace.append(Vector2(951.+p.x*480./TOTAL,486.-(p.y-640.)*.222))
	if trace.size()>1:u.draw_polyline(trace,u.GREEN,2.6,true)
	var q=Vector2(951.+at*480./TOTAL,486.-(heat-640.)*.222)
	u.draw_circle(q,5.4,u.WHITE)
	u.txt("柴量",946,528,18,u.ASH)
	u.bar(1003,516,161,9,wood,u.GREEN if wood>.2 else u.AMBER)
	u.txt("风门",1196,528,18,u.ASH)
	for j in 4:u.box(1263+j*41,513,33,15,u.AMBER if j<=air else Color("38514e"))

func draw(u):
	u.box(909,68,565,761,DIM)
	u.box(909,68,565,5,u.AMBER)
	u.txt("南 窑    /    柴 烧",946,130,26,u.WHITE)
	u.txt("第 %d 窑    ·    "%(batch+(0 if mode==2 else 1))+w.time_text(),1436,127,16,u.ASH,u.cn,2)
	u.txt(name_of(),946,194,31,u.AMBER)
	if mode==1:
		u.txt("暂停" if paused else PHASE[phase]+"   "+str(ceili(TOTAL-at))+" s",1437,192,20,u.GREEN,u.cn,2)
		u.txt("%d ℃    /    目标 %d ± 50 ℃"%[roundi(heat),TARGETS[phase]],947,254,22,u.WHITE)
		u.txt("%+.0f ℃/s"%rate,1433,253,19,u.AMBER,u.cn,2)
		graph(u)
		u.txt(tip,946,579,18,u.WHITE)
		u.btn("fire_shut","关小风门",946,606,237,52,false,"A",19)
		u.btn("fire_open","加大风门",1198,606,237,52,false,"D",19)
		u.btn("fire_go","续烧" if paused else "添一根柴",946,669,314,58,true,"SPACE",19)
		u.btn("fire_pause","继续" if paused else "暂停",1275,669,160,58,false,"P",19)
	else:
		if mode==0:
			u.txt("按 Q 换坯    ·    已收录青花摹本 %d / 3"%draft.prints.size(),946,247,19,u.ASH)
			u.txt("炉膛已预热。三段火候，每段 12 秒。",946,327,21,u.WHITE)
			u.txt("空格添柴，A D 调风门大小。",946,372,21,u.WHITE)
			u.txt("曲线在金色区间停得越久，釉色越好。",946,417,21,u.WHITE)
			u.txt("烧制与冷却共推进游戏时间 8 小时。",946,464,18,u.ASH)
			u.btn("fire_shape","更换器形",946,606,211,52,false,"Q",19)
		else:
			u.txt(GRADE[grade],946,302,48,u.GREEN)
			u.txt("有效保温 %.1f 秒    /    过烧 %.1f 秒"%[passed,hot],946,368,21,u.WHITE)
			u.txt("同一器形最佳    /    "+GRADE[best[shape+1]],946,421,21,u.AMBER)
			u.txt("已购买的木柴和陶坯计入烧制费用。",946,467,18,u.ASH)
		u.txt(tip,946,564,18,u.AMBER)
		u.btn("fire_way","标记瓷馆",1175,606,260,52,false,"M",19)
		u.btn("fire_go","开窑    /    8 零件" if mode==0 else "再来一窑",946,669,489,58,true,"SPACE",20)
	u.btn("visit_back","封窑保存" if mode==1 else "离开",946,744,489,50,false,"ESC",19)
