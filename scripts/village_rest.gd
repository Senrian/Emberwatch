extends RefCounted
# Pendulum and hot spring poses never move the saved player through a solid
# prop. Stand-up always returns to the dry spot where the action began.
enum Scene { WALK, SWING, SOAK, CLAM }
const SEAT=Vector3(2510,52,621)
const EDGE=Vector3(-3651,163,1036)
const BATH=Vector3(-3656,164.12,1036)
const AXIS=-.353
const LINE=2.69
const PAID=3
var h
var g
var w
var k
var bay
var pivot=Node3D.new()
var seat=Node3D.new()
var angle=0.
var omega=0.
var creak=0.
var elapsed=0.
var old_position=Vector3.ZERO
var eye=Vector3.ZERO
var initial_yaw=0.
var initial_pitch=0.
var mode=Scene.WALK
var boost=0.
var exit_hint=0.
var mist=0.
var heal_clock=0.
var bath_day=-1
var pearl_day=-1
var hold=false
var lever=0.
var aperture=.18
var gems=0
var carrying=false
var pearls=0
var version=-2
var pips=-1
var success=0.
var caption=""
var target_bucket=-1

func _init(host):
	h=host
	w=h.w
	g=w.g
	k=w.places.k
	bay=h.art.scenery
	construct()

func active():
	return mode!=Scene.WALK

func state():
	return {"bath":bath_day,"tide":pearl_day,"count":pearls,"crates":gems,"in_hand":carrying}

func restore(data):
	stand()
	bath_day=data.get("bath",-1)
	pearl_day=data.get("tide",-1)
	gems=clampi(data.get("crates",0),0,3)
	pearls=maxi(data.get("count",0),0)
	carrying=data.get("in_hand",false)
	pips=-1
	apply_bay()

func beam(a,b,diam,col,material,kind="round"):
	var leg=b-a
	var basis=Basis(Quaternion(Vector3.UP,leg.normalized()))
	k.b((a+b)*.5,Vector3(diam,leg.length(),diam),col,material,kind,basis.get_euler())
	return basis.get_euler()

func construct():
	k.region=47141
	k.at(SEAT,AXIS)
	w.places.footprint(SEAT,1.96)
	var dark="593928"
	var iron="3d4141"
	for s in [-1.,1.]:
		for z in [-1.,1.]:
			var a=Vector3(s*1.648,-.165,.99*z)
			var b=Vector3(s*1.409,3.31,.04*z)
			var v=beam(a,b,.152,dark,"boards")
			k.solid((a+b)*.5,Vector3(.172,a.distance_to(b),.172),null,v)
			beam(a.lerp(b,.02),a.lerp(b,.117),.178,iron,"rust","pipe")
			beam(a.lerp(b,.794),a.lerp(b,.821),.173,"ba8056","rust")
			k.b(Vector3(1.627*s,.117,.93*z),Vector3(.391,.326,.457),"847966","moss","ball")
			beam(Vector3(s*1.464,2.256,.364*z),Vector3(s*.878,3.198,.0),.103,"72452b","boards")
		beam(Vector3(1.538*s,1.26,-.628),Vector3(1.538*s,1.26,.628),.124,dark,"boards")
		k.b(Vector3(s*1.4,3.19,.012),Vector3(.146,.147,.362),iron,"steel","round",Vector3(PI*.5,0,0))
		for i in 13:
			beam(Vector3(s*(1.238+.024*i),3.236,0),Vector3(s*(1.258+.024*i),3.236,0),.267,"b99a64","boards","round")
	beam(Vector3(-1.848,3.236,.0),Vector3(1.848,3.236,.0),.224,"814a28","boards")
	k.solid(Vector3(0,3.236,.0),Vector3(3.7,.212,.213))
	for s in [-1.,1.]:
		beam(Vector3(s*.566,3.07,0),Vector3(s*.566,3.371,0),.051,iron,"rust")
		beam(Vector3(s*.491,3.236,0),Vector3(s*.63,3.236,0),.239,iron,"rust")
	pivot.name="花田秋千"
	pivot.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(0,3.122,0))
	w.root.add_child(pivot)
	pivot.add_child(seat)
	seat.position.y=-LINE
	var rope=k.mats.boards.duplicate()
	rope.albedo_color=Color("bf9e69")
	rope.uv1_scale=Vector3(.36,.36,.36)
	var timber=k.mats.boards.duplicate()
	timber.albedo_color=Color("c78b51")
	var metal=k.uniform("433836",.76,.33)
	var twine=k.uniform("c59558",0,.87)
	for s in [-1.,1.]:
		k.part(pivot,Vector3(s*.566,-LINE*.5,0),Vector3(.031,LINE,.031),rope,"round")
		for j in 2:
			k.part(pivot,Vector3(s*.566,-.075-j*(LINE-.132),0),Vector3(.054,.143,.054),twine,"pipe")
		for z in [-1.,1.]:
			var a=Vector3(s*.566,.34,0)
			var b=Vector3(s*.566,.003,z*.191)
			var tilt=Quaternion(Vector3.UP,(b-a).normalized())
			k.part(seat,(a+b)*.5,Vector3(.024,a.distance_to(b),.024),rope,"round",Basis(tilt).get_euler())
			k.part(seat,b,Vector3(.059,.106,.059),metal,"round")
		k.part(seat,Vector3(s*.495,-.047,0),Vector3(.097,.073,.514),timber)
		for j in 9:
			k.part(seat,Vector3(s*.566,.278+j*.012,0),Vector3(.053,.009,.053),twine,"round")
	for j in 4:
		k.part(seat,Vector3(0,.01,(j-1.5)*.1275),Vector3(1.287,.061,.124),timber)
	for parent in [pivot,seat]:
		for child in parent.get_children():
			if child is GeometryInstance3D:
				child.visibility_range_end=65.
				child.visibility_range_end_margin=7.
	h.art.flush(115.)
	k.at()

func near(p):
	if not w.enabled or w.riding() or h.busy or w.in_battle() or w.photo.active or w.binoculars or w.wayhouse.previewing or w.isles.panel>=0:return Scene.WALK
	if h.active==41 and SEAT.distance_squared_to(p)<4.682:return Scene.SWING
	if h.active==44 and EDGE.distance_squared_to(p)<6.76:return Scene.SOAK
	if h.active==49:
		target_bucket=-1
		if carrying:
			for i in bay.pearl_baskets.size():
				if p.distance_to(bay.pearl_baskets[i])<2.36:target_bucket=i
			if target_bucket>=0:return Scene.CLAM
		if p.distance_to(bay.pearl_point)<2.37:return Scene.CLAM
	return Scene.WALK

func sit(which):
	eye=g.cam.global_position
	initial_yaw=g.yaw
	initial_pitch=g.pitch
	old_position=g.player.position
	mode=which
	hold=false
	elapsed=0.
	heal_clock=0.
	exit_hint=6.
	g.run=0.
	g.ads=false
	g.burst=0
	g.player.velocity=Vector3.ZERO
	g.arms.visible=false
	h.guide=-1
	success=0.

func stand():
	if not active():return
	mode=Scene.WALK
	g.arms.visible=not w.photo.active
	g.cam.fov=69.
	g.update_cam()
	hold=false
	lever=.0
	exit_hint=0.

func key(code):
	if not active():return false
	if code in [KEY_SPACE,KEY_ESCAPE,KEY_9] or code==KEY_E and mode!=Scene.CLAM:
		if mode==Scene.SOAK:g.sound("creek2",-13,1.1)
		if mode==Scene.SWING:g.sound("oak3",-15,.89)
		stand()
		return true
	if code==KEY_M:
		stand()
		w.open_map()
		return true
	if code==KEY_T and mode!=Scene.CLAM and elapsed>1.:
		g.cam.fov=69.
		w.photo.open()
		return true
	if code==KEY_R:exit_hint=5.
	return true

func tell(text):
	caption=text
	success=4.1

func interact():
	if active():return true
	var action=near(g.player.position)
	if action==Scene.WALK:return false
	if g.reload_time>0. or g.camp.packs.timer>0. or g.shot_time>0. or g.hurt>.0:
		g.notice("先腾出双手")
		return true
	match action:
		Scene.SWING:
			sit(action)
			omega=clampf(omega+.19,-1.3,1.3)
			g.sound("oak2",-16,.87)
		Scene.SOAK:
			sit(action)
			g.sound("creek1",-13,.91)
		Scene.CLAM:
			if carrying:
				if target_bucket<0:tell("手里有一颗海珠，放进岸上的小筐")
				elif gems&(1<<target_bucket):tell("这只筐已经装好，放到另一只里")
				else:deliver(target_bucket)
			elif gems==PAID:
				tell("今天两筐已经交齐，等明天退潮再来")
			else:
				sit(action)
				lever=0.
				g.sound("shale2",-13,.88)
	return true

func deliver(index):
	carrying=false
	gems|=1<<index
	pearls+=1
	g.sound("place",-11,1.17)
	g.scrap+=8
	if gems==PAID:
		g.scrap+=26
		g.points(76)
		g.sound("rank",-12,1.11)
		tell("白沫收下这对海珠    ·    零件 +34    经验 +76")
	else:tell("海珠安放妥当    ·    零件 +8    潮水还会送来一颗")
	apply_bay()
	g.save()

func apply_bay():
	if pips==gems and version==int(aperture*60.):return
	pips=gems
	version=int(aperture*60.)
	bay.pearl_state(aperture,not carrying and gems!=PAID,gems)

func pose():
	if not active() or w.photo.active:return
	var t=smoothstep(0.,.77,elapsed)
	var target=eye
	var bearing=initial_yaw
	var tilt=initial_pitch
	match mode:
		Scene.SWING:
			target=seat.global_position+Vector3.UP*1.138
			bearing=AXIS
			tilt=-.101
		Scene.SOAK:
			target=BATH+Vector3.UP*(.013*sin(elapsed*1.8))
			bearing=1.98
			tilt=-.085
		Scene.CLAM:
			target=old_position+Vector3.UP*1.08
			var delta=bay.pearl_point-target
			bearing=atan2(-delta.x,-delta.z)
			tilt=asin(delta.normalized().y)
	if t<1.:
		g.yaw=lerp_angle(initial_yaw,bearing,t)
		g.pitch=lerpf(initial_pitch,tilt,t)
	g.cam.global_position=eye.lerp(target,t)+Vector3.UP*(.134*sin(PI*t))
	g.cam.global_rotation=Vector3(g.pitch+(.064*angle if mode==Scene.SWING else .0),g.yaw,0.)

func pendulum(dt):
	var drive=.0
	if mode==Scene.SWING and not w.photo.active:
		drive=float(g.down(KEY_W))-float(g.down(KEY_S))
	# Dissipate energy in the bearings, and limit how much the rider can
	# add on each pass. Smaller substeps keep the natural period at 3.29s.
	var left=dt
	while left>.00001:
		var d=minf(left,1./90.)
		var amplitude=sqrt(angle*angle+omega*omega*LINE/9.81)
		var pressure=1.-smoothstep(.58,.9,amplitude)
		var impulse=drive*(1.98*pressure if drive*omega>=0. else .54)
		omega+=(impulse-9.81/LINE*sin(angle)-omega*(.135+.086*absf(omega)))*d
		angle+=omega*d
		if absf(angle)>.921:
			angle=signf(angle)*.921
			omega=-.17*omega
		left-=d
	pivot.rotation=Vector3(angle,AXIS,0.)
	seat.rotation.x=-angle*.87
	creak-=dt
	if creak<0. and absf(angle)>.19 and absf(omega)<.135:
		g.sound("oak0" if angle>0 else "oak1",-20,.768+absf(angle)*.13,SEAT)
		creak=1.18

func tick_bath(dt):
	w.cold=move_toward(w.cold,0.,8.*dt)
	g.stamina=move_toward(g.stamina,100.,6.7*dt)
	if bath_day==w.night_count or elapsed<1.2:return
	heal_clock+=dt
	if heal_clock>8.:
		bath_day=w.night_count
		var recovery=minf(g.maxhp()-g.health,27.)
		g.health+=maxf(0.,recovery)
		g.sound("ping",-15,1.21)
		tell("青石汤院    ·    身体暖起来了"+("    生命 +%d"%roundi(recovery) if recovery>0. else ""))
		g.save()

func tick_pearl(dt):
	if not hold:
		if not g.down(KEY_E) and elapsed>.53:hold=true
		return
	if g.down(KEY_E):
		lever=move_toward(lever,1.,dt*.55)
		if lever>=1.:
			g.sound("shale1",-13,1.16)
			lever=0.
			hold=false
			tell("蚌壳合上了。下次在白色刻线松手。")
		return
	if lever>0.:
		if lever>=.51 and lever<=.81:
			stand()
			carrying=true
			aperture=.78
			version=-1
			apply_bay()
			g.sound("ping",-11,1.3)
			tell("采得一颗海珠，送进岸边空筐    ·    E 放下")
			g.save()
		else:
			g.sound("shale0",-16,.91)
			tell("还没开够，再撬高一点。" if lever<.51 else "用力过头，再试一次。")
		lever=.0

func step(dt):
	success=maxf(0.,success-dt)
	if h.active==41 or absf(angle)+absf(omega)>.001:pendulum(dt)
	if h.active==49:
		if pearl_day!=w.night_count:
			pearl_day=w.night_count
			gems=0
			version=-1
		aperture=move_toward(aperture,.17+lever*.83,dt*1.5)
		apply_bay()
	if not active():return
	if g.player.position.distance_to(old_position)>.28 or w.in_battle() or g.hurt>.025 or w.riding():
		stand()
		return
	elapsed+=dt
	exit_hint-=dt
	if w.photo.active:return
	g.arms.visible=false
	if mode==Scene.SOAK:tick_bath(dt)
	elif mode==Scene.CLAM:tick_pearl(dt)
	pose()

func prompt():
	if active():return ""
	match near(g.player.position):
		Scene.SWING:return "E    坐上花田秋千"
		Scene.SOAK:return "E    入池泡汤"
		Scene.CLAM:
			if target_bucket>=0 and carrying:return "E    把海珠放进采珠筐"
			return "E    查看珠蚌" if gems==PAID else "E    撬开珠蚌"
	return ""

func draw(u):
	if w.photo.active or w.riding() or w.binoculars:return
	if mode==Scene.CLAM:
		u.box(490,588,620,111,Color("08181fec"))
		u.txt("捡海珠    /    "+"按住 E 撬开，在白线内松手" if hold else "松开 E，准备撬蚌",520,626,18,u.WHITE)
		u.txt("空格  取消",1082,626,16,u.ASH,u.cn,2)
		u.box(519,660,559,8,u.MUTED)
		u.box(519+.51*559,659,.30*559,10,u.WHITE)
		u.box(519+lever*559-2,652,4,24,u.AMBER)
	elif active() and exit_hint>0.:
		var tip="W / S 顺势借力    ·    T 拍照    ·    空格 起身" if mode==Scene.SWING else "青石汤院    ·    T 拍照    ·    空格 出池"
		u.box(526,652,548,56,Color("0a1b22db"))
		u.txt(tip,800,686,19,u.WHITE,u.cn,1)
	if mode==Scene.SOAK and bath_day!=w.night_count:u.bar(675,719,250,4,heal_clock/8.,u.GREEN)
	if success>0. and h.active in [49,44]:
		u.txt(caption,800,554,19,u.WHITE,u.cn,1,true)
	if h.active==49 and carrying and g.player.position.distance_to(bay.pearl_point)<26.:
		for i in bay.pearl_baskets.size():
			if gems&(1<<i):continue
			var pt=bay.pearl_baskets[i]+Vector3.UP*.77
			if g.cam.is_position_behind(pt):continue
			var icon=g.cam.unproject_position(pt)-u.origin
			if Rect2(72,97,1456,634).has_point(icon):
				u.draw_circle(icon,9.,u.INK)
				u.draw_circle(icon,5.,u.AMBER)
