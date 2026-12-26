extends RefCounted
const Isles = preload("res://scripts/light_isles.gd")
# Charted gate centres, in metres, from the west pier to the eastern roadstead.
const LINE = [
	Vector2(-760,1568), Vector2(-624,1612), Vector2(-466,1540), Vector2(-306,1620),
	Vector2(-160,1735), Vector2(-5,1658), Vector2(126,1735), Vector2(247,1820),
	Vector2(385,1760), Vector2(514,1864), Vector2(657,1780), Vector2(780,1844),
	Vector2(881,1968), Vector2(1036,2012)
]
var w
var b
var cfg
var gate = -1
var best = 0.
var elapsed = 0.
var last = Vector2.ZERO
var buoys = []
var split_times = []
var personal = []

func _init(world, settings):
	w = world
	b = w.boat
	cfg = settings
	var k = w.places.k
	# Two pairs are recycled. The taller light always marks the current gate.
	for pair in 2:
		for side in 2:
			var buoy = Node3D.new()
			w.root.add_child(buoy)
			var paint = k.uniform("ed552e" if side==0 else "24d2a0",.12,.39,.57)
			k.part(buoy,Vector3.UP*.31,Vector3(2.2,1.,2.2),paint,"round")
			k.part(buoy,Vector3.UP*.7,Vector3(2.26,.18,2.26),"f7efd4","round")
			k.part(buoy,Vector3.UP*1.63,Vector3(1.18,1.78,1.18),paint,"cone")
			k.part(buoy,Vector3.UP*2.,Vector3(.126,3.1,.126),"424947","pipe")
			k.part(buoy,Vector3.UP*3.51,Vector3(.37,.51,.37),k.uniform("fff3ba",0,.23,4.),"round")
			buoy.visible = false
			buoys.append(buoy)

func stop():
	gate = -1
	for buoy in buoys: buoy.visible = false

func restore(data):
	stop()
	best = maxf(0.,float(data.get("best",0.)))
	personal = []
	var splits = data.get("splits",[])
	if not splits is Array or splits.size()!=LINE.size(): return
	for s in splits:
		if typeof(s) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(s) or s<=0 or s>best: return
	personal = splits.duplicate()

func at_start():
	return b.active and b.anchored and b._gap(b.pos,Isles.BERTHS[Isles.FIRST])<cfg.mooring_m

func toggle():
	if gate>=0:
		stop()
		w.g.notice("已退出试航，保留上次最佳成绩")
	elif not at_start():
		w.g.notice("按 1 驶往雾笛屿，抛锚后按 J 参赛")
	else:
		b._clear_course()
		b._auto_stop = false
		gate = 0
		elapsed = 0.
		last = w.xy(b.pos)
		split_times.clear()
		position_marks()
		w.g.notice("W 扬帆开始计时    ·    依次穿过红绿浮标    ·    J 退出")

func forward(j):
	var a = LINE[j-1] if j>0 else w.xy(Isles.BERTHS[Isles.FIRST])
	var v = (LINE[j]-a).normalized()
	if j+1<LINE.size():v = (v+(LINE[j+1]-LINE[j]).normalized()).normalized()
	return v

func position_marks():
	for n in buoys.size():
		var j = gate + (n >> 1)
		var mark = buoys[n]
		mark.visible = j<LINE.size()
		if not mark.visible:continue
		var p = LINE[j]+forward(j).orthogonal()*cfg.gate_half_width_m*(-1. if n%2==0 else 1.)
		mark.position = Vector3(p.x,Isles.WATER,p.y)
		mark.scale.y = 1. if j==gate else .65

# Intersect the actual movement segment with the gate plane. This also catches
# a fast crossing between frames. Passing outside or backwards never scores.
func crossing(a,c):
	var normal = forward(gate)
	var d0 = (a-LINE[gate]).dot(normal)
	var d1 = (c-LINE[gate]).dot(normal)
	if d0>=0 or d1<0: return false
	var hit = a.lerp(c,-d0/(d1-d0))
	return hit.distance_to(LINE[gate])<=cfg.gate_half_width_m

func step(dt):
	if gate<0:return
	if not b.active or b._assisted() or b._retrieving>=0:
		stop()
		return
	for buoy in buoys:
		if not buoy.visible:continue
		buoy.position.y = Isles.WATER+b._wave_at(buoy.position)
		buoy.rotation.z = .065*sin(b._clock+buoy.position.x)
	if b.anchored and elapsed==0.:return
	elapsed += dt
	var p = w.xy(b.pos)
	var through = crossing(last,p)
	last = p
	if not through:return
	split_times.append(elapsed)
	gate += 1
	if gate<LINE.size():
		position_marks()
		b._sound_bell()
		return
	stop()
	var first = best<=0.
	var record = first or elapsed<best
	if record:
		best = elapsed
		personal = split_times.duplicate()
	if first:w.g.scrap += cfg.circuit_parts
	w.g.sound("rank")
	var result = "金帆" if elapsed<=cfg.gold_seconds else "完航"
	if record:result += "    ·    新纪录"
	if first:result += "    ·    零件 +%d"%cfg.circuit_parts
	w.g.notice("%s    /    %s"%[result,stamp(elapsed)])
	w.g.save()

func stamp(t):
	return "%02d:%05.2f"%[floori(t/60.),fmod(t,60.)]

func draw(u):
	var p = w.xy(b.pos)
	var offset = LINE[gate]-p
	var angle = wrapf(atan2(offset.x,-offset.y)+b.yaw,-PI,PI)
	var x = 800+clampf(angle*447,-549,549)
	var missed = offset.dot(forward(gate))<=0.
	var colour = u.AMBER if missed else u.GREEN
	var arrow = "◀ " if angle< -1.2 else (" ▶" if angle>1.2 else "")
	u.box(x-98,166,196,42,u.BG)
	u.txt(arrow+("绕回再过" if missed else "旗门 %02d"%(gate+1))+"   %d m"%roundi(offset.length()),x,194,18,colour,u.cn,1)
	u.box(1186,31,379,112,u.BG)
	u.txt("穿 岛 试 航     %02d / %02d"%[gate,LINE.size()],1204,61,18,u.WHITE)
	u.txt(stamp(elapsed),1547,62,22,u.GREEN,u.nums,2)
	u.bar(1204,76,343,4,float(gate)/LINE.size(),u.GREEN)
	var detail = "金帆  "+stamp(cfg.gold_seconds)
	if not personal.is_empty() and gate>0:detail = "分段  %+.2f s"%(split_times.back()-personal[gate-1])
	u.txt(detail,1204,118,16,u.AMBER)
	u.txt("J 退出    ·    手动掌舵",1547,118,16,u.ASH,u.cn,2)
