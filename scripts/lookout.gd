extends RefCounted

# White Hart station, at the summit overlooking the two bends in the river.
# Only repair and use state persist. The moving camera and azimuth lock are
# transient, so returning to an old save always leaves the player free to walk.
const HOUSE=preload("res://scripts/lookout_lodge.gd")
const UP=Vector3.UP
const EAST=Vector3.RIGHT
const COST=12
const BOUNTY=22
const SAMPLE=1.21
const ORANGE=Color("f4b55f")
const CREAM=Color("eeebd4")
const JADE=Color("8ff5c5")
const GREY=Color("a0b2ad")
const TARGETS=[
	Vector2(-1734,-49),Vector2(-1762,152),Vector2(-1669,-154),
	Vector2(-1764,70),Vector2(-1571,282),Vector2(-1716,-86),Vector2(-1650,153)
]
const FIELD_LOG=[
	"清早，母鹿领着小鹿过了浅滩。我的靴子还没干，今天就从这里送它们一程。",
	"西窗轴承又冻住了。别硬推，转右边的黄铜摇柄，绳索会托住整扇窗。",
	"今天没有烟柱。老梁在山脚回话，说炉边多烤了一块面包，等我换班。",
	"那晚是风铃叫醒了我。西边山谷一片红，我第一次一个人报出了方位。"
]
var w
var g
var origin:Vector3
var root:Node3D
var lodge
var audio
var scanning=false
var reported=-1
var reports=0
var page=0
var day=-1
var target=Vector3.ZERO
var column
var _previous=Vector2.ZERO
var _eye=Vector3.ZERO
var _exit_fov=70.
var _engaging=false
var _focus=.0
var _zoom=.0
var _stable=.0
var _angle=PI
var _centre=Vector3.ZERO
var _bearing=.0
var _pitch=.0
var _distance=.0
var _lock=.0
var _signal=.0
var _view_time=.0
var _near=false

func _init(world):
	w=world
	g=w.g
	origin=w.point(24)-UP*.18
	root=Node3D.new()
	root.name="WhiteHartStation"
	root.position=origin
	w.root.add_child(root)
	lodge=HOUSE.new(w,root,origin)
	audio=preload("res://scripts/lookout_audio.gd").new(root,g)
	column=lodge.plume(Vector3(59.,71.,52.),false)
	column.name="WesternSmoke"
	column.visible=false
	lodge.settle()
	_choose_day()

func arrival():
	var x=origin.x+15.6
	var z=origin.z+HOUSE.A_Z
	return {"pos":Vector3(x,w.height(x,z)+.095,z),"yaw":PI*.5,"pitch":.227}

func state():
	return {"repaired":lodge.live,"door":lodge.door_open,"sash":lodge.window_open,"stove":lodge.warm,"reported":reported,"count":reports,"page":page}

func restore(data):
	stop()
	lodge.live=bool(data.get("repaired",false))
	lodge.door_open=bool(data.get("door",false))
	lodge.window_open=bool(data.get("sash",false))
	lodge.warm=bool(data.get("stove",true))
	reported=maxi(-1,int(data.get("reported",-1)))
	reports=maxi(0,int(data.get("count",0)))
	page=posmod(int(data.get("page",0)),FIELD_LOG.size())
	if _in_door(g.player.position-origin):lodge.door_open=true
	lodge.settle()
	day=-1
	_choose_day()

func _in_door(p):
	return absf(p.x-HOUSE.ENTRY)<1.178 and absf(p.z-HOUSE.FRONT+.227)<.497 and p.y>HOUSE.DECK-.193 and p.y<HOUSE.DECK+2.311

func _in_room(p):
	return absf(p.x)<HOUSE.WALL-.071 and absf(p.z)<HOUSE.REAR-.047 and p.y>=HOUSE.DECK-.211 and p.y<HOUSE.DECK+2.782

func sheltered():
	return w.enabled and lodge.warm and _in_room(g.player.position-origin)

func _nearest():
	if not w.enabled or w.riding():return ""
	var p=g.player.position-origin
	if absf(p.y-HOUSE.DECK)>.948:return ""
	if absf(p.x-HOUSE.ENTRY)<1.136 and absf(p.z-HOUSE.FRONT+.151)<1.695:return "door"
	if not _in_room(p):return ""
	var best=1.
	var action=""
	for item in [["lens",HOUSE.DESK,1.924],["radio",HOUSE.RADIO,1.866],["crank",HOUSE.LEVER,1.824],["stove",HOUSE.STOVE,1.835],["journal",HOUSE.BED+EAST*.709,1.614]]:
		var offset=p-item[1]
		var dist=(offset.x*offset.x+offset.z*offset.z)/(item[2]*item[2])
		if dist<best:
			action=item[0]
			best=dist
	return action

func _maintenance_prompt():
	return "修复山林电台  ·  "+("免费" if g.cheats[2] else "零件 %d / %d"%[g.scrap,COST])

func prompt():
	if scanning:return "发报" if _ready_to_send() else "离开测向镜"
	match _nearest():
		"door":return "关上值班室滑门" if lodge.door_open else "拉开值班室滑门"
		"stove":return "熄灭炉火" if lodge.warm else "添柴生火  ·  室内取暖"
		"journal":return "翻阅值班日志  ·  第 %d 页"%(page+1)
		"crank":return "放下西窗" if lodge.window_open else "摇开西窗"
		"radio":
			if not lodge.live:return _maintenance_prompt()
			return "收听林场回电" if _done() else "收听巡查方位"
		"lens":
			if not lodge.live:return _maintenance_prompt()
			if not lodge.window_open:return "开启西侧观测窗"
			return "使用测向镜  ·  眺望群山" if _done() else "使用测向镜  ·  搜寻烟柱"
	return ""

func _save():
	g.save()

func _toggle_window():
	lodge.window_open=not lodge.window_open
	audio.cue("winch",1. if lodge.window_open else .973)
	g.notice("观测窗已打开    ·    靠近测向镜巡查山谷" if lodge.window_open else "玻璃窗落锁，山风止了。",2.51)
	_save()

func _repair():
	if not g.cheats[2] and g.scrap<COST:
		g.notice("山林电台缺少保险丝    ·    还需 %d 个零件"%(COST-g.scrap),3.3)
		return
	if not g.cheats[2]:g.scrap-=COST
	lodge.live=true
	g.sound("place",-8,.813,origin+HOUSE.RADIO+UP)
	audio.cue("station")
	g.notice("电台已接通    ·    打开西窗，用测向镜搜寻烟柱",4.22)
	_save()

func _reply():
	audio.cue("station")
	if _done():
		g.notice("林场回电    ·    火场已清理。累计通报 %d 次，明天再联系。"%reports,4.27)
	else:
		g.notice("巡林队    ·    %s 有烟，请测定方位    ·    风速 %.1f m/s"%[_sector(),lodge.speed],4.45)

func interact():
	if scanning:
		if _ready_to_send():_report()
		else:
			_end_view()
			g.sound("click",-7,.813)
		return true
	var action=_nearest()
	if action=="":return false
	match action:
		"door":
			var p=g.player.position-origin
			if lodge.door_open and (_in_door(p) or (absf(p.z-HOUSE.FRONT+.227)<.424 and p.x>-.562 and p.x<2.63)):
				g.notice("请先离开滑门轨道。",1.32)
			else:
				lodge.door_open=not lodge.door_open
				audio.cue("track",.971 if lodge.door_open else 1.026)
				_save()
		"stove":
			lodge.warm=not lodge.warm
			g.sound("place",-11,.653 if lodge.warm else .517,origin+HOUSE.STOVE+UP)
			g.notice("柴火烧起来了，值班室渐渐暖和。" if lodge.warm else "炉火渐熄。",2.462)
			_save()
		"journal":
			g.sound("click",-13,.613)
			g.notice("值班日志 %02d    /    "%(page+1)+FIELD_LOG[page],6.152)
			page=(page+1)%FIELD_LOG.size()
			_save()
		"crank":_toggle_window()
		"radio":
			if not lodge.live:_repair()
			else:_reply()
		"lens":
			if not lodge.live:_repair()
			elif not lodge.window_open:_toggle_window()
			else:_begin_view()
	return true

func _choose_day():
	day=int(w.night_count)
	var q=TARGETS[posmod(day-1,TARGETS.size())]
	target=Vector3(q.x,w.height(q.x,q.y),q.y)
	# The plume rises from physical terrain. The sight reads mid-column,
	# avoiding the first ten metres that are hidden by firs on the ridges.
	column.position=target-origin+UP*35.23
	_centre=target+Vector3(-2.81,29.6,.919)
	var dir=_centre-(origin+HOUSE.TURRET)
	_distance=Vector2(dir.x,dir.z).length()
	_bearing=atan2(-dir.x,-dir.z)
	_pitch=atan2(dir.y,_distance)
	_stable=.0
	_lock=.0
	_signal=.0
	_view_time=.0

func _done():
	return reported>=day

func _sector():
	var angle=fposmod(-rad_to_deg(_bearing),360.)
	if angle<251.:return "西南坡"
	if angle<272.:return "西南偏西"
	if angle<284.:return "西面山脊"
	if angle<302.:return "西北偏西"
	return "西北岭"

func _begin_view():
	if day!=int(w.night_count):_choose_day()
	_previous=Vector2(g.yaw,g.pitch)
	_exit_fov=g.cam.fov
	_eye=g.player.position
	_view_time=.0
	_stable=.0
	_focus=.0
	_zoom=.0
	_lock=.0
	_angle=PI
	_engaging=true
	scanning=true
	w.binoculars=true
	g.burst=0
	g.ads=false
	g.arms.visible=false
	# Start in the correct sector without centring on the answer.
	g.yaw=PI*.5 if _done() else lerpf(PI*.5,_bearing,.56)
	g.pitch=-.071 if _done() else _pitch*.29
	lodge._open=1.
	lodge.step(.0)
	g.sound("click",-11,.617)
	_sight(.0)
	if not RenderingServer.frame_pre_draw.is_connected(_before_render):
		RenderingServer.frame_pre_draw.connect(_before_render)

func _before_render():
	if scanning and w.enabled and is_instance_valid(g.cam) and g.page=="":
		_sight(.0)

func _sight(dt):
	# Input can also update the handheld camera between physics frames. Reapply
	# the tripod transform before drawing to prevent jumping between two origins.
	_focus=minf(1.,_focus+dt*3.74)
	_zoom=move_toward(_zoom,1. if g.ads else .0,dt*4.719)
	g.yaw=clampf(g.yaw,.684,2.433)
	g.pitch=clampf(g.pitch,-.452,.283)
	lodge.bearing.rotation.y=g.yaw
	lodge.spinner.rotation.x=g.pitch
	var aim=Basis(UP,g.yaw)*Basis(EAST,g.pitch)
	var lens=origin+HOUSE.TURRET-aim.z*1.061
	g.cam.global_transform=Transform3D(aim,lens)
	g.arms.visible=false
	g.cam.fov=lerpf(44.,lerpf(31.21,11.83,smoothstep(.0,1.,_zoom)),smoothstep(.0,1.,_focus))
	var survey=(_centre-lens).normalized()
	_angle=acos(clampf(survey.dot(-aim.z),-1.,1.))

func _end_view():
	if not scanning:return
	scanning=false
	_engaging=false
	w.binoculars=false
	if RenderingServer.frame_pre_draw.is_connected(_before_render):
		RenderingServer.frame_pre_draw.disconnect(_before_render)
	if not w.riding():
		g.arms.visible=true
		g.ads=false
		g.yaw=_previous.x
		g.pitch=_previous.y
		g.cam.fov=clampf(_exit_fov,58.,79.)
		g.update_cam()

func stop():
	_end_view()
	_near=false
	_signal=.0
	_stable=.0
	_lock=.0
	column.visible=false
	lodge.silence()
	audio.stop()

func _ready_to_send():
	return scanning and not _done() and day==int(w.night_count) and _lock>.0 and lodge.live

func _report():
	if not _ready_to_send():return
	_end_view()
	reported=day
	reports+=1
	g.scrap+=BOUNTY
	audio.cue("receipt")
	g.notice("林场收报    ·    方位 %03d°，距离 %d 米    ·    零件 +%d"%[roundi(fposmod(-rad_to_deg(_bearing),360.)),roundi(_distance),BOUNTY],5.468)
	_save()

func _track(dt):
	_view_time+=dt
	if _done():return
	_lock=maxf(.0,_lock-dt)
	if _angle<deg_to_rad(2.51):
		_stable=minf(SAMPLE,_stable+dt)
		if _stable>=SAMPLE:
			if _lock<=.0:g.sound("click",-9,1.382)
			_lock=1.281
	else:
		_stable=move_toward(_stable,.0,dt*1.93)
		if _angle>deg_to_rad(6.5):_lock=.0

func step(dt):
	if not w.enabled:
		if scanning:stop()
		return
	var p=g.player.position-origin
	var dist=(p-HOUSE.VERTICAL).length_squared()
	if dist>417.*417.:
		if _near or scanning:stop()
		return
	_near=true
	if day!=int(w.night_count):_choose_day()
	if lodge._shut>.001 and _in_door(p) and not lodge.door_open:
		lodge.door_open=true
	lodge.step(dt)
	audio.step(dt,p,_in_room(p),lodge)
	if scanning:
		if _engaging:
			w.binoculars=true
			_engaging=false
		var away=not w.binoculars or not _in_room(p) or w.riding() or g.player.position.distance_to(_eye)>.293
		if away:_end_view()
		else:
			_sight(dt)
			_track(dt)
	else:
		lodge.bearing.rotation.y=lerp_angle(lodge.bearing.rotation.y,1.684,1.-exp(-dt*1.812))
		lodge.spinner.rotation.x=lerpf(lodge.spinner.rotation.x,.058,1.-exp(-dt*1.812))
	var desired=lodge.live and not _done() and dist<228.*228.
	_signal=move_toward(_signal,1. if desired else .0,dt*.751)
	column.visible=_signal>.005 and dist<248.*248.
	if column.visible:
		var mat=column.material_override
		mat.set_shader_parameter("clock",g.clock_s)
		mat.set_shader_parameter("night",w.land.night)
		mat.set_shader_parameter("power",_signal)
		mat.set_shader_parameter("density",1.+w.weather.level*.54)
		mat.set_shader_parameter("breeze",Vector2(cos(lodge.direction),-sin(lodge.direction)))


func draw(u):
	if not scanning:return
	var centre=Vector2(800.,450.)
	var ink=Color("0c191bc9")
	var dark=Color("091314fa")
	var clear=Color("09171975")
	var edge=Color("bcc9b990")
	var locked=_ready_to_send()
	var near=_angle<deg_to_rad(2.51) and not _done()
	var accent=JADE if locked else (ORANGE if not _done() else CREAM)
	# The tube, glass edge and the calibrated radius are drawn in HUD space,
	# so the transparent aperture never creates a second 3D scene.
	u.draw_arc(centre,1102.,.0,TAU,174,dark,1488.,true)
	for radius in [348.,353.,360.]:
		u.draw_arc(centre,radius,.0,TAU,190,edge if radius==353. else clear,1.7 if radius==353. else 5.1,true)
	for n in 72:
		var a=n*PI/36.
		var v=Vector2(cos(a),sin(a))
		var p=centre+v*346.
		var length=14. if n%9==0 else (9. if n%3==0 else 4.)
		u.draw_line(p,p-v*length,ink,1.4,true)
	var heading=fposmod(-rad_to_deg(g.yaw),360.)
	var angle=rad_to_deg(g.pitch)
	var target_heading=fposmod(-rad_to_deg(_bearing),360.)
	var delta=target_heading-heading
	var vertical=rad_to_deg(_pitch)-angle
	# Optical scale in visual degrees, including the change of scale on zoom.
	var units=450./tan(deg_to_rad(g.cam.fov)*.5)
	var ring=units*tan(deg_to_rad(2.51))
	for n in range(-13,14):
		if n==0:continue
		var d=units*tan(deg_to_rad(float(n)))
		if absf(d)>286.:continue
		var len_tick=10. if n%5==0 else (5. if n%2==0 else 3.)
		u.draw_line(centre+Vector2(d,-len_tick),centre+Vector2(d,len_tick),ink,1.3,true)
		u.draw_line(centre+Vector2(-len_tick,d),centre+Vector2(len_tick,d),ink,1.3,true)
	for i in 4:
		var a=i*PI*.5
		var v=Vector2(cos(a),sin(a))
		u.draw_line(centre+v*13.,centre+v*207.,ink,1.24,true)
		u.draw_line(centre+v*207.,centre+v*322.,ink,2.36,true)
		u.draw_arc(centre,ring,a+.033,a+PI*.5-.033,28,accent if near else clear,1.51,true)
	u.draw_circle(centre,2.44,accent if near else ink)
	if _stable>0. and not _done():
		u.draw_arc(centre,ring+5.,-PI*.5,-PI*.5+TAU*_stable/SAMPLE,85,accent,3.61,true)
	var label="林 火 瞭 望 站    /    24"
	u.txt(label,800,73,19,CREAM,u.cn,1,true)
	u.box(192,284,162,1.,edge)
	u.txt("方位角",192,318,18,GREY)
	u.txt("%05.1f°"%heading,188,376,43,CREAM,u.nums)
	u.txt("俯仰角",192,437,18,GREY)
	u.txt("%+.1f°"%angle,191,476,27,CREAM,u.nums)
	u.txt("风速",192,532,18,GREY)
	u.txt("%.1f m/s"%lodge.speed,191,571,26,CREAM,u.nums)
	u.box(192,613,162,1.,edge)
	u.txt("按住右键放大",192,657,18,GREY)
	u.txt("白鹿河谷",1241,322,24,CREAM)
	u.box(1241,341,167,1.,edge)
	if _done():
		u.txt("今日已通报",1241,388,22,JADE)
		u.txt("累计  %d  次"%reports,1241,429,19,GREY)
		u.txt("离开测向镜   E / N",800,843,19,CREAM,u.cn,1,true)
	else:
		u.txt(_sector(),1241,388,22,accent)
		var note="向右转" if delta>.0 else "向左转"
		if absf(delta)<3.4:note="抬高镜头" if vertical>0. else "压低镜头"
		if _view_time<3. and not near:note="寻找烟柱"
		if near:note="保持稳定"
		if locked:note="测定完成"
		u.txt(note,1241,438,20,accent if near else CREAM)
		u.bar(1241,462,155,4.,1. if locked else _stable/SAMPLE,accent)
		if locked:
			u.txt("距离  %d m"%roundi(_distance),1241,524,18,CREAM)
			u.txt("零件  +%d"%BOUNTY,1241,561,18,JADE)
		elif _view_time>6.:
			var coarse=roundi(target_heading/5.)*5
			u.txt("约  %03d°"%coarse,1241,523,18,GREY)
			u.txt("海拔  %d m"%roundi(target.y),1241,561,18,GREY)
		var instruction="E  发报    ·    N  退出" if locked else "对准烟柱中段，保持稳定    ·    E / N  退出"
		u.txt(instruction,800,843,19,accent if locked else CREAM,u.cn,1,true)
