extends RefCounted
# The observatory's optical simulator uses a local sky atlas. The three
# study targets are fictional; a cloudy visit can use the archive.
const SKY=preload("res://scripts/east30_scope.gdshader")
const R=321.
const CENTER=Vector2(567.,446.)
const LABEL=["双色双星","环带行星","玫瑰状星云"]
const POS=[Vector2(.44,-.4),Vector2(-.57,.31),Vector2(.43,.58)]
const JOTS=["两颗星的颜色差得很远。一颗明亮偏蓝，另一颗像暗金。","星环横过球面，近侧有一条极细的暗缝。","星云的边缘向内卷，中央的小星点隐约发蓝。"]
const POWER=[1.,1.92,3.53]
const MULT=[14,28,52]
var v
var g
var w
var aim=Vector2.ZERO
var drag=false
var file=[]
var ideal=0
var level=0
var drift=Vector2.ZERO
var progress=.0
var hint=""
var archive=false
var lens
var mat
var step_cd=.0
var request=false
var page=0
var evening=0
var delay=.0

func _init(host):
	v=host
	g=v.g
	w=v.w

func state():
	return {"records":file.duplicate(),"night":evening}

func restore(d):
	file.clear()
	evening=0
	if d is Dictionary:
		evening=clampi(int(d.get("night",0)),0,3)
		if d.get("records") is Array:
			for x in d.records:
				if x in [0,1,2] and not x in file:file.append(int(x))

func open():
	ideal=0
	for j in 3:
		if j not in file:
			ideal=j
			break
	progress=.0
	drag=false
	aim=Vector2.ZERO
	drift=Vector2.ZERO
	request=false
	archive=w.hour>=5.2 and w.hour<19.4 or w.weather.level>.56
	level=0
	delay=.0
	hint="白天或阴雨时可用星图档案练习。" if archive else "夜间实测    ·    星位会缓慢漂移。"
	if not lens:
		lens=ColorRect.new()
		lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
		lens.size=Vector2.ONE*(R*2.)
		mat=ShaderMaterial.new()
		mat.shader=SKY
		lens.material=mat
		mat.set_shader_parameter("binary",POS[0])
		mat.set_shader_parameter("planet",POS[1])
		mat.set_shader_parameter("cloud",POS[2])
		g.hud.add_child(lens)
	lens.visible=true
	step(.0)

func stop():
	if lens:lens.visible=false
	drag=false

func pan(d):
	aim=(aim+d).clamp(Vector2(-1.16,-1.16),Vector2(1.16,1.16))

func change(h):
	level=clampi(level+h,0,2)
	g.sound("click",-13,.86+.08*level)

func pointer(ev):
	var p=ev.position-g.hud.origin-CENTER
	if ev is InputEventMouseButton:
		if ev.button_index==MOUSE_BUTTON_LEFT:
			if not ev.pressed:
				drag=false
				return false
			drag=p.length()<R
			if drag:
				pan(p/(R*POWER[level]))
				return true
		if ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			change(1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			return true
	elif ev is InputEventMouseMotion and drag:
		pan(-ev.relative/(R*POWER[level]))
		return true
	return false

func key(code):
	match code:
		KEY_Q,KEY_MINUS:change(-1)
		KEY_R,KEY_PLUS,KEY_EQUAL:change(1)
		KEY_1,KEY_2,KEY_3:action("lens_"+str(code-KEY_1))
		KEY_ENTER,KEY_SPACE,KEY_KP_ENTER:action("lens_expose")
		KEY_C:action("lens_home")
		KEY_H:action("lens_dusk")
		KEY_W,KEY_UP:pan(Vector2.UP*.029/POWER[level])
		KEY_S,KEY_DOWN:pan(Vector2.DOWN*.029/POWER[level])
		KEY_A,KEY_LEFT:pan(Vector2.LEFT*.029/POWER[level])
		KEY_D,KEY_RIGHT:pan(Vector2.RIGHT*.029/POWER[level])

func error():
	return POS[ideal]-aim-drift

func focused():
	return level>0 and error().length()*POWER[level]<.096

func action(id):
	match id:
		"lens_0","lens_1","lens_2":
			ideal=int(id[-1])
			level=0
			progress=.0
			request=false
			hint=JOTS[ideal] if ideal in file else "寻找"+LABEL[ideal]+"。箭头给出移动方向。"
		"lens_less":change(-1)
		"lens_more":change(1)
		"lens_home":
			aim=Vector2.ZERO
			level=0
			request=false
			progress=.0
		"lens_dusk":
			if not archive:return
			var hours=fposmod(21.5-w.hour,24.)
			w.weather.rest(hours)
			w.advance(hours)
			w.land.light(w.hour,g.player.position.x,g.player.position.z,g.player.position.y)
			archive=w.weather.front(g.player.position,w.weather.now())>.56
			hint="云层还很厚，仍可用星图档案。" if archive else "穹顶已开启，夜间记录会有额外经验。"
			g.save()
		"lens_expose":
			if not focused():
				hint="先对准目标，再切到 28× 或 52×。"
				return
			if ideal in file:
				hint=JOTS[ideal]
				return
			request=true
			hint="开始曝光，保持目标在小圆圈内。"

func step(dt):
	if not lens:return
	var d=Vector2(float(g.down(KEY_D) or g.down(KEY_RIGHT))-float(g.down(KEY_A) or g.down(KEY_LEFT)),float(g.down(KEY_S) or g.down(KEY_DOWN))-float(g.down(KEY_W) or g.down(KEY_UP)))
	if not d.is_zero_approx():pan(d.normalized()*(.22 if g.down(KEY_SHIFT) else .577)*dt/POWER[level])
	var t=v.clock
	drift=Vector2(.078*sin(t*.103),.034*sin(t*.138)) if not archive else Vector2.ZERO
	if request:
		progress=clampf(progress+dt*(.549 if focused() else -.275),.0,1.)
		if progress==1. and ideal not in file:
			file.append(ideal)
			if not archive:evening+=1
			g.points(45 if archive else 75)
			if file.size()==3:
				g.scrap+=54
				hint="星图册已集齐    /    +54 零件"
			else:hint="已存入星图册    /    +%d XP"%(45 if archive else 75)
			g.sound("ping",-9,1.083)
			request=false
			g.save()
	lens.position=g.hud.origin+CENTER-Vector2.ONE*R
	mat.set_shader_parameter("sight",aim)
	mat.set_shader_parameter("drift",drift)
	mat.set_shader_parameter("magnification",POWER[level])
	mat.set_shader_parameter("exposure",progress)
	mat.set_shader_parameter("focused",int(focused()))
	mat.set_shader_parameter("clarity",1. if archive else 1.-w.weather.level*.272)

func draw(u):
	u.box(0,0,1600,900,Color("02090ff0"))
	u.draw_circle(CENTER,R+18.,Color("202b32"))
	u.draw_circle(CENTER,R+12.,Color("7e4748"),false,1.2,true)
	u.draw_circle(CENTER,R+7.,Color("060d14"))
	u.txt("雾岭天文台    /    "+("馆藏模拟星图" if archive else "夜间观测"),244,77,24,u.WHITE)
	u.txt("视场    %d ×"%MULT[level],878,77,20,u.AMBER,u.cn,2)
	u.txt("点击星点居中   ·   拖动跟踪   ·   滚轮或 Q R 调倍率   ·   C 复位",568,831,18,u.ASH,u.cn,1)
	var left=963.
	u.box(left,103,452,689,Color("10232bee"))
	u.box(left,103,452,4,Color("d48a73"))
	u.txt("星图册",left+28.,163,28,u.WHITE)
	u.txt("已记录    %d / 3"%file.size(),1382,161,19,u.GREEN,u.cn,2)
	for i in 3:
		var name=LABEL[i]+("    ·    已收录" if i in file else "")
		u.btn("lens_"+str(i),name,990,190+i*57,397,48,ideal==i,str(i+1),19)
	var aim_pos=Vector2(1044,429)
	var move=error()
	u.draw_circle(aim_pos,48,Color("253d46"))
	u.draw_circle(aim_pos,48,Color("6d8580"),false,1.6,true)
	if move.length()>.027:
		var delta=move.normalized()
		var side=delta.orthogonal()
		var q=aim_pos+delta*33.
		u.draw_line(aim_pos-delta*18.,q,u.AMBER,2.91,true)
		u.draw_colored_polygon(PackedVector2Array([q,q-delta*15.+side*9.,q-delta*15.-side*9.]),u.AMBER)
	else:u.draw_circle(aim_pos,6.4,u.GREEN)
	u.txt("对准" if focused() else ("提升倍率" if move.length()<.055 else "按箭头寻星"),1117,420,22,u.GREEN if focused() else u.WHITE)
	u.txt("W A S D 移动    /    Shift 微调",1117,458,17,u.ASH)
	u.bar(991,492,396,6,progress,u.GREEN)
	var lines=u.cn.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17)
	if lines.x>390.:
		u.txt(hint.substr(0,21),991,532,17,u.ASH)
		u.txt(hint.substr(21),991,556,17,u.ASH)
	else:u.txt(hint,991,537,17,u.ASH)
	u.btn("lens_less","缩小",990,581,191,48,false,"Q",18)
	u.btn("lens_more","放大",1195,581,192,48,false,"R",18)
	u.btn("lens_expose","读记录" if ideal in file else ("曝光中" if request else "开始曝光"),990,640,397,54,true,"SPACE",19)
	if archive:u.btn("lens_dusk","等到 21 时半",990,714,202,49,false,"H",17)
	else:u.txt(w.time_text()+"    夜间实测",990,747,17,u.AMBER)
	u.btn("visit_back","离开",1205,714,182,49,false,"ESC",18)
