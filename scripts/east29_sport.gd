extends RefCounted
# A regulation-size ball is simulated in court-local metres. Substeps
# keep the ball on the correct side of the rim even during fast rebounds.
const R=.119
const TUBE=.017
const RIM=.225
const BOARD=12.826
const GRAVITY=9.81
const CLOSE=1.04
const ARC=6.75
const FLOOR=.083
const PERIOD=60.
const HANDS=preload("res://scripts/craft29_hands.gd")
const BALL=preload("res://scripts/east29_ball.gdshader")
const UP=Vector3.UP
const ARM_ANCHOR=Vector3(.0,1.516,1.018)
var g
var w
var e
var root=Node3D.new()
var ball=MeshInstance3D.new()
var shadow=MeshInstance3D.new()
var rubber=ShaderMaterial.new()
var hands
var active=false
var current={}
var courts=[]
var parked=[]
var boards=[]
var record={}
var target=1
var goal=Vector3.ZERO
var heading=Vector3.RIGHT
var pos=Vector3.ZERO
var spin=Vector3.ZERO
var velocity=Vector3.ZERO
var held=true
var charging=false
var charge=.0
var power=.0
var phase=.0
var last_t=.0
var flight=.0
var sound_cd=.0
var age=.0
var assist=.0
var aimed=.0
var gap=.0
var hand_time=.0
var time_left=.0
var timer=.0
var toast=""
var count=0
var baskets=0
var points=0
var streak=0
var best=0
var shot=false
var clipped=false
var timed=false
var complete=false
var cost=2
var attempts=0
var bar=.0
var shown=""
var sim=.0

func _init(region):
	e=region
	w=e.w
	g=w.g
	root.name="灯光球场"
	e.props.root.add_child(root)
	var mesh=SphereMesh.new()
	mesh.radius=R
	mesh.height=R*2.
	mesh.radial_segments=44
	mesh.rings=25
	rubber.shader=BALL
	ball.mesh=mesh
	ball.material_override=rubber
	ball.visible=false
	root.add_child(ball)
	var spot=QuadMesh.new()
	spot.size=Vector2(.423,.423)
	spot.orientation=PlaneMesh.FACE_Y
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform float shade=.53;
void fragment(){ALBEDO=vec3(.017,.01,.008);ALPHA=shade*(1.-smoothstep(.092,.5,length(UV-.5)));}
"""
	var smat=ShaderMaterial.new()
	smat.shader=shader
	shadow.mesh=spot
	shadow.material_override=smat
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visible=false
	root.add_child(shadow)
	for lot in e.props.lots:
		if lot.kind not in ["court","arena"]:continue
		courts.append(lot)
		var spare=MeshInstance3D.new()
		spare.mesh=mesh
		spare.material_override=rubber
		spare.visibility_range_end=52.
		var p=Vector3(3.18,FLOOR+R,-1.26) if lot.kind=="court" else Vector3(8.65,.954,9.34)
		spare.transform=lot.tr*Transform3D(Basis(Vector3.RIGHT,.463),p)
		root.add_child(spare)
		parked.append(spare)
		if lot.kind=="arena":
			var text=Label3D.new()
			text.font=w.places.k.font
			text.font_size=89
			text.pixel_size=.0113
			text.outline_size=0
			text.modulate=Color("ffc56e")
			text.double_sided=false
			text.transform=lot.tr*Transform3D(Basis.IDENTITY,lot.spec.scoreboard+Vector3.BACK*.033)
			text.visibility_range_end=122.
			text.text="东 泰 球 馆\n12 : 00"
			root.add_child(text)
			boards.append(text)
		else:boards.append(null)

func state():
	return {"record":record.duplicate(),"baskets":baskets,"attempts":attempts}

func restore(data):
	stop()
	if not data is Dictionary:data={}
	record.clear()
	for i in courts.size():
		if data.get("record") is Dictionary and data.record.has(i):record[i]=clampi(int(data.record[i]),0,9999)
	baskets=clampi(int(data.get("baskets",0)),0,9999999)
	attempts=clampi(int(data.get("attempts",0)),0,9999999)
	for i in boards.size():
		if boards[i]:boards[i].text="投 篮 挑 战\n最高  %02d 分"%record.get(i,0)

func locate():
	var p=g.player.position
	for j in courts.size():
		var lot=courts[j]
		if p.distance_squared_to(lot.center)>450.:continue
		var q=lot.inv*p
		if q.y>2.8 or q.y<-.4:continue
		if absf(q.x)<14.57 and absf(q.z)<7.78 or p.distance_to(parked[j].position)<2.84:return j
	return -1

func prompt():
	if active:return ""
	var j=locate()
	return "E   拿球    ·    自由投篮和一分钟挑战" if j>=0 else ""

func start(j):
	if active or j<0 or j>=courts.size():return false
	active=true
	if not g.testing and not g.audio.has("ball_bounce"):
		for name in ["bounce","backboard","ring","swish"]:
			g.audio["ball_"+name]=load("res://assets/east29/"+name+".wav")
	current=courts[j]
	count=j
	parked[j].visible=false
	ball.visible=true
	shadow.visible=true
	if not hands:hands=HANDS.new(w)
	g.arms.visible=false
	g.reload_time=.0
	g.burst=0
	g.ads=false
	g.building=false
	g.cam.fov=72.
	g.rise=.0
	g.shot_time=.0
	age=.0
	phase=.0
	sound_cd=.0
	complete=false
	challenge(false)
	catch_ball()
	var at=current.inv*g.player.position
	var aim=0 if at.x<.0 else 1
	if absf(at.x)<1.7:aim=1 if (-g.cam.global_basis.z).dot(current.tr.basis.x)>.0 else 0
	var dir=(current.tr*current.spec.rims[aim]-g.cam.global_position).normalized()
	g.yaw=atan2(-dir.x,-dir.z)
	g.pitch=asin(dir.y)
	g.update_cam()
	survey()
	pose(.0)
	message("瞄向篮圈，按住空格或左键，在绿色区松开。",4.)
	return true

func challenge(on):
	timed=on
	time_left=PERIOD if on else .0
	points=0
	streak=0
	best=record.get(count,0)
	complete=false
	shown=""
	if on:message("计时开始    /    一分钟内尽量多进球",2.3)

func finish():
	timed=false
	complete=true
	if points>best:
		record[count]=points
		message("新纪录    %d 分    ·    奖励 %d 零件"%[points,mini(124,points*3)],5.)
		g.scrap+=mini(124,points*3)
		g.points(48+mini(points,64))
		best=points
		g.sound("rank",-11,1.11)
	else:message("本轮   %d 分    ·    个人最高   %d 分"%[points,best],4.2)
	update_screen()

func stop():
	if not active:return
	active=false
	parked[count].visible=true
	if boards[count]:boards[count].text="投 篮 挑 战\n最高  %02d 分"%record.get(count,0)
	current={}
	ball.visible=false
	shadow.visible=false
	g.arms.visible=true
	g.cam.fov=69.
	if hands:hands.mount.visible=false
	charging=false
	shot=false
	timer=.0
	timed=false

func message(line,seconds=1.26):
	timer=seconds
	toast=line

func event(code):
	if not active:return false
	match code:
		KEY_E,KEY_ESCAPE:
			stop()
			return true
		KEY_R:
			if not held and flight>.42:catch_ball()
		KEY_G:
			if not timed:
				challenge(true)
				catch_ball()
			else:message("本轮还剩 %d 秒"%ceili(time_left))
		KEY_M,KEY_T,KEY_F9,KEY_F10:
			stop()
			return false
		KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_CTRL:pass
	return true

func catch_ball():
	if shot and not held:streak=0
	held=true
	shot=false
	charging=false
	clipped=false
	flight=.0
	charge=.0
	power=.0
	hand_time=.0
	velocity=Vector3.ZERO
	spin=Vector3.ZERO
	hands.mount.visible=true

func survey():
	var p=current.inv*g.player.position
	var f=current.tr.basis.inverse()*(-g.cam.global_basis.z)
	var best_aim=-2.
	for j in 2:
		var aim=(current.spec.rims[j]-p-UP*1.65).normalized()
		var dot=f.dot(aim)
		if dot>best_aim:
			best_aim=dot
			target=j
	aimed=best_aim
	goal=current.spec.rims[target]
	gap=Vector2(goal.x-p.x,goal.z-p.z).length()
	aimed=clampf(aimed,-1.,1.)
	f.y=0.
	heading=f.normalized()
	assist=1.-smoothstep(.049,.247,acos(aimed))
	power=.464+clampf(gap/13.,.0,1.)*.354
	bar=.093-.042*smoothstep(3.,15.,gap)

func key_down():
	return g.down(KEY_SPACE) or not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func model_glove(side,wrist,look,bend,extension):
	var limb=hands.limbs[0 if side>0. else 1]
	var angle=Basis.looking_at(look,UP)*Basis(Vector3.BACK,-side*bend)
	var p=wrist+ARM_ANCHOR
	for j in 4:limb.hand.set_blend_shape_value(j,extension if j==0 else .0)
	limb.hand.transform=Transform3D(angle,p)
	hands.arm_pose(limb,angle,p,side,.0)

func pose(dt):
	var loc=g.cam.global_transform
	var height=smoothstep(.0,.347,hand_time)
	var dribbling=held and not charging and g.run>.16 and timer<2. and absf(g.pitch)<.48
	var anchor=Vector3(.137,-.264,-.512).lerp(Vector3(.072,-.052,-.489),height)
	if dribbling:
		phase+=dt*(1.54+g.run*.43)
		var f=fposmod(phase,1.)
		var bob=4.*f*(1.-f)
		anchor=Vector3(.276,-.271-.238*(1.-bob),-.473)
		if f<last_t:play("bounce",4.,.81)
		last_t=f
	var relax=smoothstep(.021,.307,flight)
	hands.mount.visible=held or flight<.28
	hands.mount.transform=loc*Transform3D(Basis.IDENTITY,-ARM_ANCHOR)
	if hands.mount.visible:
		for side in [-1.,1.]:
			var p=anchor+Vector3(side*.083,-.065,.138)
			var direction=Vector3(.23*side,.415,-.882).normalized()
			var twist=1.74
			if dribbling:
				p+=Vector3(side*.047,.151,.0)
				if side<0.:p+=Vector3(-.471,-.46,.066)
				direction=Vector3(-side*.267,-.611,-.704).normalized()
				twist=.269
			elif not held:
				p+=Vector3(side*(.017+.18*relax),.133-.61*relax,-.168+.239*relax)
				direction=Vector3(-.262*side,-.1,-.918).normalized()
			model_glove(side,p,direction,twist,.26 if held else .0)
	if held:
		pos=current.inv*(loc*anchor)
		if dribbling:
			var f=fposmod(phase,1.)
			var local=current.inv*(loc*anchor)
			pos.y=lerpf(FLOOR+R,maxf(.99,local.y),4.*f*(1.-f))
			ball.rotate_x(dt*4.3)
		else:ball.basis=loc.basis
	visual(dt)

func visual(dt):
	ball.position=current.tr*pos
	if not held and spin.length_squared()>.002:ball.rotate(spin.normalized(),dt*spin.length())
	shadow.position=current.tr*Vector3(pos.x,FLOOR+.024,pos.z)
	shadow.scale=Vector3.ONE*clampf(.84+pos.y*.331,.83,3.21)
	shadow.material_override.set_shader_parameter("shade",.63/(1.+pos.y*.86))
	shadow.visible=absf(pos.x)<14.05 and absf(pos.z)<7.5

func play(name,energy,rate=1.):
	if energy<1.13 or sound_cd>0.:return
	sound_cd=.063
	g.sound("ball_"+name,clampf(-24.+energy*1.88,-22.,-6.),rate,current.tr*pos)

func solve(start,at,strength):
	# Given the apex and floor target, solve the rising and falling halves
	# of a ballistic arc. The flight itself has no aiming correction.
	var delta=at-start
	var distance=Vector2(delta.x,delta.z).length()
	var high=maxf(at.y,start.y)+clampf(.57+distance*.194,.782,3.5)
	var rise=sqrt(2.*GRAVITY*(high-start.y))
	var duration=(rise+sqrt(2.*GRAVITY*(high-at.y)))/GRAVITY
	return Vector3(delta.x/duration*strength,rise,delta.z/duration*strength)

func release():
	if not held:return
	var from=pos
	var direction=goal-from
	direction.y=.0
	var err=charge-power
	var scale=1.+signf(err)*maxf(.0,absf(err)-bar)*.824
	var corrected=direction.normalized().lerp(heading,1.-assist).normalized()
	var at=from+corrected*direction.length()
	at.y=goal.y
	velocity=solve(from,at,scale)
	spin=UP.cross(corrected)*10.47
	shot=true
	attempts+=1
	clipped=false
	held=false
	charging=false
	cost=3 if gap>=ARC else 2
	flight=.0
	charge=.0
	hand_time=.41
	if absf(err)>bar:message("出手太早" if err<.0 else "力气太大",.8)
	elif assist<.79:message("瞄得偏了",.89)
	else:message("出手正好",.74)

func impact(normal,bounce,grip):
	var inward=velocity.dot(normal)
	if inward>=0.:return .0
	var tangent=velocity-normal*inward
	var contact=tangent+spin.cross(-normal*R)
	var friction=contact.limit_length(absf(inward)*grip)
	velocity-=normal*((1.+bounce)*inward)
	velocity-=friction*.337
	spin=(spin+normal.cross(friction)*(.623/R))*.986
	return -inward

func score():
	if not shot:return
	shot=false
	baskets+=1
	points+=cost
	streak+=1
	velocity*=.49
	velocity.y=minf(-2.16,velocity.y)
	g.sound("ball_swish",-7.,1.04,current.tr*pos)
	if streak==3 and not timed:g.points(12)
	var kind=("擦板" if clipped else "空心")+("三分" if cost==3 else "两分")
	message("%s    +%d    /    连中 %d 球"%[kind,cost,streak],1.73)

func advance(dt):
	var prev=pos
	velocity.y-=GRAVITY*dt*.5
	pos+=velocity*dt
	velocity.y-=GRAVITY*dt*.5
	if pos.y< FLOOR+R:
		pos.y=FLOOR+R
		var energy=impact(UP,.766 if velocity.y< -1.1 else .0,.74)
		play("bounce",energy,.954+.007*energy)
		velocity.x=move_toward(velocity.x,.0,dt*.582)
		velocity.z=move_toward(velocity.z,.0,dt*.582)
		if shot:
			shot=false
			streak=0
	if absf(pos.x)>15.31-R:
		var side=signf(pos.x)
		pos.x=side*(15.31-R)
		play("backboard",impact(Vector3.LEFT*side,.514,.24))
	if absf(pos.z)>8.74-R:
		var side=signf(pos.z)
		pos.z=side*(8.74-R)
		play("bounce",impact(Vector3.FORWARD*side,.473,.25))
	if absf(pos.z)>=1.4 or absf(pos.x)<11.75 or pos.y<2.83 or pos.y>4.48:return
	var side=signf(pos.x)
	var rim=current.spec.rims[0 if side<.0 else 1]
	var x=absf(pos.x)
	var board=x>=BOARD-R and x<BOARD+.056 and absf(pos.z)<=.92+R and absf(pos.y-3.594)<.549+R
	if board and velocity.x*side>.0:
		pos.x=side*(BOARD-R)
		clipped=true
		play("backboard",impact(Vector3.LEFT*side,.689,.51),.941)
	var rel=pos-rim
	var radial=Vector3(rel.x,.0,rel.z)
	var normal=rel-radial.normalized()*RIM
	var distance=normal.length()
	if distance<R+TUBE and not radial.is_zero_approx() and distance>.00001:
		normal/=distance
		pos+=normal*(R+TUBE-distance)
		play("ring",impact(normal,.624,.39),1.068)
		clipped=true
	if shot and prev.y>=rim.y and pos.y<rim.y and velocity.y<.0 and radial.length()<RIM*.79:score()

func update_screen():
	if not boards[count]:return
	var scoreline=("%02d : %02d"%[ceili(time_left)/60,ceili(time_left)%60] if timed else ("终场" if complete else "自由练习"))
	var result="%s\n%02d   分     连中   %02d"%[scoreline,points,streak]
	if result==shown:return
	shown=result
	boards[count].text=result

func step(dt):
	if not active:return
	var p=current.inv*g.player.position
	if absf(p.z)>11.55 or absf(p.x)>17.8 or p.y>3.7 or w.riding() or g.hurt>.0:
		stop()
		return
	g.arms.visible=false
	timer=maxf(.0,timer-dt)
	sound_cd=maxf(.0,sound_cd-dt)
	age+=dt
	survey()
	if timed:
		time_left=maxf(.0,time_left-dt)
		if time_left<=.0 and (held or not shot):finish()
	var down=key_down()
	if held:
		if down:
			charging=true
			hand_time+=dt
			charge=clampf(hand_time/1.14,.0,1.)
		elif not charging:hand_time=.0
		pose(dt)
		if charging and (not down or hand_time>=1.3):
			if complete:challenge(false)
			release()
	else:
		sim+=dt
		var substep=1./240.
		while sim>=substep:
			advance(substep)
			sim-=substep
		flight+=dt
		pose(dt)
		var max_time=2.93 if timed else 4.64
		if (p.distance_to(pos-UP*.816)<CLOSE and flight>.53 and velocity.y<3.) or flight>max_time:catch_ball()
	update_screen()

func hud(u):
	if not active:return
	var dark=Color("08181fec")
	u.box(41,38,392,104,dark)
	u.box(41,38,4,104,u.AMBER)
	u.txt(current.title,63,74,21,u.WHITE)
	u.txt("连中   %d     ·     最佳   %d 分"%[streak,best],64,114,17,u.ASH)
	u.txt("%02d"%points,410,111,43,u.AMBER,u.nums,2)
	u.box(1195,38,362,100,dark)
	u.txt("限时投篮" if timed else "G   开始一分钟挑战",1214,74,19,u.WHITE)
	u.txt("E    离开球场",1214,114,16,u.ASH)
	if timed:u.txt("%04.1f"%time_left,1534,107,41,u.AMBER if time_left>10 else u.RED,u.nums,2)
	if held:
		var c=u.GREEN if assist>.78 else u.WHITE
		u.draw_arc(Vector2(800,450),13.,0,TAU,34,c,1.8,true)
		u.draw_circle(Vector2(800,450),2.,c)
		u.box(605,676,390,82,dark)
		u.txt("%s     %.1f m"%["三分线外" if gap>=ARC else "两分区",gap],625,705,17,u.WHITE)
		u.txt("按住蓄力，绿色区松手",974,705,16,c,u.cn,2)
		u.box(626,725,348,11,Color("4b5e5f"))
		u.box(626+(power-bar)*348.,725,bar*696.,11,u.GREEN)
		u.box(626+charge*348.-2.,717,4,27,u.WHITE)
		u.txt("空格  /  左键    投篮",800,797,18,u.WHITE,u.cn,1,true)
	else:
		u.txt("跟上篮球自动拾取    ·    R  叫回",800,796,18,u.WHITE,u.cn,1,true)
	if timer>.0:
		var width=maxf(296.,u.cn.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+44.)
		u.box(800.-width*.5,148,width,47,dark)
		u.txt(toast,800,178,19,u.AMBER,u.cn,1)
