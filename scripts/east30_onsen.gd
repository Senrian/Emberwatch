extends RefCounted
# The footbath uses the same clock and stored warmth as mountain meals.
# A visit can be left immediately. Rest time is charged only on completion.
const SOUND="res://assets/canyon/creek1.ogg"
const DURATION=8.
var v
var g
var w
var camera_from=Transform3D.IDENTITY
var basin=Transform3D.IDENTITY
var yaw=.0
var tilt=.0
var drag=false
var play=false
var progress=.0
var cup=false
var today=-1
var day_tea=-1
var hint=""
var audio
var seat=Vector3.ZERO
var quiet=false

func _init(host):
	v=host
	g=v.g
	w=v.w

func state():
	return {"rest":today,"tea":day_tea}

func restore(data):
	var d=data if data is Dictionary else {}
	today=int(d.get("rest",-1))
	day_tea=int(d.get("tea",-1))

func open():
	var lot=v.current.lot
	basin=lot.tr
	seat=basin*lot.spec.soak+Vector3.UP*.858
	camera_from=g.cam.global_transform
	yaw=.0
	tilt=-.082
	drag=false
	quiet=false
	play=false
	progress=.0
	cup=day_tea==w.night_count
	hint="池边备了干净的浴巾。泡脚可以恢复体力，缓解寒冷。" if today!=w.night_count else "今天已休息过。还可以坐一会儿，听听山泉。"
	if not g.testing:
		if not is_instance_valid(audio):
			audio=AudioStreamPlayer.new()
			audio.name="OnsenBrook"
			var clip=load(SOUND).duplicate()
			clip.loop=true
			audio.stream=clip
			g.add_child(audio)
		audio.volume_db=-44.
		audio.play()
	step(.0)

func stop():
	play=false
	drag=false
	if is_instance_valid(audio):audio.stop()

func pointer(ev):
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT:
		drag=ev.pressed and (ev.position-g.hud.origin).y<668.
		return drag
	if ev is InputEventMouseMotion and drag:
		yaw-=ev.relative.x*.0037
		tilt-=ev.relative.y*.0037
		return true
	return false

func key(code):
	match code:
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:action("pool_bath")
		KEY_T:action("pool_tea")
		KEY_F:action("pool_view")
		KEY_C:
			yaw=.0
			tilt=-.082

func action(id):
	match id:
		"pool_view":quiet=not quiet
		"pool_bath":
			if today==w.night_count:
				hint="刚泡过脚，明天再来吧。"
				return
			play=not play
			quiet=false
			hint="把双脚放进温水里，慢慢放松。" if play else "暂时歇一歇，按空格继续。"
			g.sound("click",-15,.84)
		"pool_tea":
			quiet=false
			if cup:
				hint="茶已经喝过了，听一会儿水声吧。"
				return
			if not w.hamlets.supper.take("tea"):
				hint="行囊里没有茶叶。可以去茶田采摘，或在集市购买。"
				return
			day_tea=w.night_count
			cup=true
			w.hearth.trades.heat=maxf(480.,w.hearth.trades.heat)
			v.e.activities.restore_meal(8.,38.)
			hint="焖了半盏山茶。茶叶 −1    ·    保暖至少 8 分钟"
			g.sound("ping",-16,1.08)
			g.save()

func finish():
	play=false
	w.weather.rest(.25)
	w.advance(.25)
	today=w.night_count
	if cup:day_tea=today
	w.cold=.0
	g.stamina=100.
	g.health=minf(g.maxhp(),g.health+18.)
	w.hearth.trades.heat=maxf(300.,w.hearth.trades.heat)
	var p=g.player.position
	w.land.light(w.hour,p.x,p.z,p.y)
	hint="擦干双脚，收好浴巾。体力已恢复，寒意消散了。"
	g.sound("ping",-14,.94)
	g.save()

func step(dt):
	var s=smoothstep(.0,1.12,v.clock)
	yaw+=dt*(float(g.down(KEY_A))-float(g.down(KEY_D)))*.825
	tilt+=dt*(float(g.down(KEY_W))-float(g.down(KEY_S)))*.51
	yaw=clampf(yaw,-1.48,1.48)
	tilt=clampf(tilt,-.86,.72)
	var eye=seat+Vector3.UP*(sin(v.clock*1.43)*.006)
	var basis=basin.basis*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)
	var seated=Transform3D(basis.orthonormalized(),eye)
	g.cam.global_transform=camera_from.interpolate_with(seated,s)
	g.cam.fov=lerpf(v.fov,69.,s)
	if is_instance_valid(audio):audio.volume_db=lerpf(-44.,-21.,s)
	if play:
		progress=minf(1.,progress+dt/DURATION)
		if progress>=1.:finish()

func draw(u):
	if quiet:
		if v.clock<6.:u.txt("F    显示操作",1495,830,17,u.WHITE,u.cn,2)
		return
	var ready=today!=w.night_count
	var bag=w.hamlets.supper.amount("tea")
	u.box(62,53,297,61,Color("10242ad7"))
	u.txt("山涧汤泉    /    "+w.time_text(),86,94,23,u.WHITE)
	u.box(62,682,1476,168,Color("0e222bea"))
	u.box(62,682,1476,3,Color("8dbab6"))
	u.txt("松下足浴",96,737,26,u.WHITE)
	u.txt(hint,252,735,19,u.ASH)
	u.txt("拖动或 WASD 环顾    ·    C 回正",1504,735,17,u.ASH,u.cn,2)
	u.bar(95,752,1407,4,progress,Color("e0a760"))
	var bath="足浴   15 分钟" if ready and progress==0. else ("暂停" if play else ("继续足浴" if ready else "今日已休息"))
	u.btn("pool_bath",bath,95,774,383,54,play,"SPACE",20)
	u.btn("pool_tea","喝过茶了" if cup else "泡茶   ·   茶叶 %d"%bag,494,774,354,54,false,"T",19)
	u.btn("pool_view","静听泉声",864,774,287,54,false,"F",19)
	u.btn("visit_back","起身离开",1167,774,335,54,false,"ESC",19)
