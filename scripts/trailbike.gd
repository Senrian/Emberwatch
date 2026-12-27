extends RefCounted
const Bounds=preload("res://scripts/range_limits.gd")
const Machine=preload("res://scripts/rainbird.gd")
const Pack=preload("res://scripts/pack.gd")
const LIMIT=180.
const START=[4,4,0,3,2,1,2,1,0,0,4,2,2,3]
var w
var g
var rig
var motors=[]
var active=false
var called=false
var beam=true
var pos=Vector3.ZERO
var yaw=0.
var look=0.
var glance=0.
var pitch=-.211
var idle=0.
var steer=0.
var speed=0.
var vertical=0.
var floating=false
var splash_timer=0.
var tracks
var cruise
var terrain=0
const CONTACT=["越野","压雪","浮渡","桥面","公路","腾空"]
var paused=false
var cargo=START.duplicate()
var query=PhysicsRayQueryParameters3D.new()

func _init(world):
	w=world
	g=w.g
	cruise=preload("res://scripts/bike_cruise.gd").new(self)
	rig=Machine.new(w.root)
	tracks=preload("res://scripts/tireprint.gd").new(w)
	rig.body.visible=false
	query.exclude=[w.land.geo.get_rid(),g.player.get_rid()]
	query.collision_mask=1
	for flavor in ["idle","rev"]:
		var engine=AudioStreamPlayer.new()
		engine.stream=load("res://assets/touring/"+flavor+".ogg")
		engine.stream.loop=true
		engine.volume_db=-44
		g.add_child(engine)
		motors.append(engine)

func state():
	var data={"called":called,"pos":pos,"yaw":yaw,"active":active,"lamp":beam,"mirrors":rig.mirrors,"cargo":cargo.duplicate()}
	if not g.camp.enabled:data["pack"]=g.camp.d.pack.duplicate()
	return data

func restore(data):
	stop()
	cargo=data.get("cargo",START).duplicate()
	while cargo.size()<Pack.MASS.size():cargo.append(0)
	if not g.camp.enabled:
		g.camp.d.pack=data.get("pack",g.camp.d.pack).duplicate()
		while g.camp.d.pack.size()<Pack.MASS.size():g.camp.d.pack.append(0)
		while g.camp.d.wear.size()<g.CAP.size():g.camp.d.wear.append(100.)
	called=data.get("called",false)
	rig.body.visible=called
	rig.mirrors=data.get("mirrors",true)
	if not called:return
	pos=Bounds.clamp_position(data.pos,3.)
	yaw=data.get("yaw",0.)
	beam=data.get("lamp",true)
	pos.y=surface(pos)
	_pose(0.)
	if data.get("active",false) and not w.riding():mount()

func weight():
	var total=0.
	for i in Pack.MASS.size():total+=cargo[i]*Pack.MASS[i]
	return total

func set_paused(value):
	paused=value
	for engine in motors:engine.stream_paused=value

func _blocked(a,b):
	query.from=a
	query.to=b
	return not g.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func water(p):
	return maxf(-8.,maxf(w.rivers.wet_level(p),w.westalpine.wet_level(p)))

func surface(p):
	var y=maxf(w.height(p.x,p.z),water(p)-.118)
	var delta=p-w.rivers.BRIDGE
	if absf(delta.x)<13. and absf(delta.z)<24. and delta.y> -1.8:
		var q=delta.rotated(Vector3.UP,-w.rivers.YAW)
		if absf(q.x)<2.923 and absf(q.z)<22.1:
			y=maxf(y,w.rivers.BRIDGE.y-.257*maxf(0.,absf(q.z)-20.))
	return w.land.east.deck(p,y)

func contact():
	if w.rivers.standing_on_bridge(pos) or w.land.east.deck(pos,-999.)> -990.:return 3
	if pos.y>surface(pos)+.77:return 5
	if floating:return 2
	if w.land.apron(pos.x,pos.z):return 4
	if w.weather.snow(pos)>.62:return 1
	return 0

func nearby():
	return called and not active and g.player.position.distance_to(pos)<3.51

func summon():
	var here=g.player.position
	if w.stays.inside or (w.east and w.east.inside(here)) or (w.alpine and w.alpine.inside(here)) or (w.southtown and w.southtown.inside(here)) or w.hearth.inside(here) or w.studio.inside(here) or w.hollow.inside_now or w.wayhouse.inside(here) or w.lookout.sheltered() or w.in_battle():
		g.notice("去室外空地按 8 召回摩托，战斗时暂不能调车")
		return
	var f=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	for a in [.32,-.32,1.29,-1.29,PI]:
		var p=here+f.rotated(Vector3.UP,a)*2.28
		p.y=surface(p)
		if not Bounds.contains(p,3.) or absf(here.y-p.y)>2.13:continue
		if _blocked(here+Vector3.UP,p+Vector3.UP) or _blocked(p+Vector3.UP*.65-f*1.13,p+Vector3.UP*.65+f*1.13):continue
		pos=p
		yaw=g.yaw+(.65 if a>0 else -.65)
		var sun=w.sunroad
		if here.x>14336. and sun and here.distance_to(sun.Stops.LIST[sun.nearest][1])<7.:
			var heading=sun.approach[sun.nearest]
			yaw=atan2(-heading.x,-heading.z)
		called=true
		rig.body.visible=true
		_pose(.0)
		g.notice("雨燕   /   E 骑行     I 货箱     油量不限     可自动涉水",3.)
		g.sound("load",-6,.76,pos)
		g.save()
		return
	g.notice("车位太窄，换一处空地试试")

func mount():
	active=true
	w.binoculars=false
	w.in_water=false
	w.rivers.depth=0.
	w.wayhouse.cancel()
	g.player.velocity=Vector3.ZERO
	g.run=0.
	g.ads=false
	g.burst=0
	g.reload_time=0.
	g.arms.visible=false
	look=0.
	glance=0.
	pitch=-.211
	speed=0.
	steer=0.
	vertical=0.
	_pose(0.)
	if not g.testing:
		for engine in motors:
			engine.stream_paused=false
			engine.play()
	g.sound("metal",-10,.92)

func stop():
	if not active:return
	active=false
	cruise.stop()
	tracks.break_line()
	for engine in motors:engine.stop()
	speed=0.
	steer=0.
	vertical=0.
	pos.y=surface(pos)
	_pose(0.)
	g.arms.visible=true
	g.cam.fov=69.
	g.pitch=-.163
	g.yaw=yaw
	g.player.velocity=Vector3.ZERO
	g.update_cam()

func dismount():
	if absf(speed)>3. or pos.y>surface(pos)+.58:
		g.notice("按住空格停稳，再按 E 下车")
		return
	for angle in [PI*.5,-PI*.5,PI,.0]:
		var p=pos+Vector3.RIGHT.rotated(Vector3.UP,yaw+angle-PI*.5)*1.49
		p.y=surface(p)+.21
		if _blocked(pos+Vector3.UP,p+Vector3.UP) or _blocked(p,p+Vector3.UP*1.86) or absf(p.y-pos.y)>1.95:continue
		g.player.position=p
		stop()
		g.sound("step",-4,.87)
		g.save()
		return
	g.notice("车边没有空位，稍微挪动后下车")

func key(code):
	if code==KEY_I and (active or nearby()):
		if absf(speed)>1.:g.notice("按空格停稳后再整理货箱")
		else:g.camp.packs.open("bike","雨燕货箱")
		return true
	if active:
		if code==KEY_H:
			cruise.start()
			return true
		if code in [KEY_SPACE,KEY_A,KEY_D,KEY_S,KEY_LEFT,KEY_RIGHT,KEY_DOWN]:cruise.stop()
		if code==KEY_E:dismount()
		if code==KEY_V:
			rig.mirrors=not rig.mirrors
			g.notice("实时后视镜已开启" if rig.mirrors else "实时后视镜已关闭")
		if code==KEY_F:
			beam=not beam
			g.sound("click",-8)
		if code==KEY_8:
			look=0.
			glance=0.
			pitch=-.211
		return true
	if code==KEY_8:
		summon()
		return true
	if code==KEY_E and nearby():
		mount()
		return true
	return false

func mouse(rel):
	aim_head(rel,not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))

func aim_head(rel,free):
	var turn=-rel.x*.00215*g.sens
	if free:
		glance=clampf(glance+turn,-1.95-look,1.95-look)
	else:
		look=clampf(look+turn,-1.95,1.95)
	pitch=clampf(pitch-rel.y*.00215*g.sens,-.97,.69)
	idle=.97

func _pose(dt):
	var f=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var r=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var slope=atan2(surface(pos+f*.797)-surface(pos-f*.751),1.548)
	var bank=atan2(surface(pos+r*.39)-surface(pos-r*.39),.78)
	floating=water(pos)>w.height(pos.x,pos.z)+.115
	rig.beam.visible=active and beam
	if w.rivers.standing_on_bridge(pos) or w.land.east.deck(pos,-999.)> -990.:floating=false
	terrain=contact()
	rig.pose(pos,yaw,speed,slope,bank,steer,active,floating,dt)
	if not active:return
	g.player.position=pos+Vector3.UP*.13
	var view=clampf(look+glance,-1.95,1.95)
	g.yaw=yaw+view
	g.pitch=pitch
	rig.eye(g.cam,view,pitch,speed,g.clock_s)

func _move(dt,dir):
	var delta=dir*speed*dt
	var q=Bounds.clamp_position(pos+delta,3.)
	if maxf(absf(q.x),absf(q.z))<83. or q.distance_squared_to(pos)<delta.length_squared()*.24:return false
	var road=surface(q)
	q.y=maxf(road,pos.y+vertical*dt)
	var ahead=signf(speed)*dir*.86
	var side=dir.cross(Vector3.UP)*.27
	for offset in [side,-side,Vector3.ZERO]:
		var rise=offset+Vector3.UP*(1.4 if offset==Vector3.ZERO else .64)
		if _blocked(pos+rise,q+rise+ahead):return false
	if q.y<=road+.001:
		if vertical< -3.:rig.bump=minf(.132,-vertical*.014)
		vertical=clampf((q.y-pos.y)/dt,-8.,3.)
	else:vertical-=dt*26.
	pos=q
	return true

func step(dt):
	var forward=g.down(KEY_W) or g.down(KEY_UP)
	var reverse=g.down(KEY_S) or g.down(KEY_DOWN)
	var left=g.down(KEY_A) or g.down(KEY_LEFT)
	var right=g.down(KEY_D) or g.down(KEY_RIGHT)
	if cruise.route>=0:
		if left or right or reverse or g.down(KEY_SPACE):cruise.stop()
		else:cruise.guide(dt,g.down(KEY_SHIFT))
	var guided=cruise.route>=0
	var boost=(forward or guided) and g.down(KEY_SHIFT)
	var brake=g.down(KEY_SPACE) or (reverse and speed>0.) or (forward and speed<0.)
	var top=75. if boost else 34.
	var target=0. if brake else (top if forward else (-7. if reverse else 0.))
	var rate=39. if brake else (5.6 if target==0. else (22. if boost else 13.))
	# Shorter stopping distances on hard surfaces. Full throttle remains
	# available with both panniers full, even in water and on snowy passes.
	if guided:
		target=cruise.speed
		rate=31. if speed>target else 12.3
	var grip=[1.,.78,.88,.94,1.06,.21][terrain]
	var load_response=1.-.094*weight()/LIMIT
	rig.braking=brake and absf(speed)>1.
	speed=move_toward(speed,target,dt*rate*grip*load_response)
	# Consume only the yaw the chassis can actually turn this tick. This
	# keeps the intended world heading fixed even across the +/-PI seam.
	var free=not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not free:glance=move_toward(glance,0.,dt*maxf(1.8,absf(glance)*10.))
	var keys=float(left)-float(right)
	var limit=minf(absf(speed)*.53,2.85/(1.+absf(speed)*.034))
	var follow=0.
	if guided:
		follow=clampf(cruise.turn*(1.-exp(-dt*8.3)),-limit*dt,limit*dt)
		if idle<0. and not free:look=move_toward(look,.0,dt*1.31)
	elif speed>.01 and not free:
		follow=clampf(look*(1.-exp(-dt*7.4)),-limit*dt,limit*dt)
		look-=follow
	var keyboard=clampf(keys*signf(speed)*limit*dt,-limit*dt-follow,limit*dt-follow)
	var delta=follow+keyboard
	steer=move_toward(steer,delta*signf(speed)/maxf(.00001,limit*dt),dt*6.3)
	yaw=wrapf(yaw+delta,-PI,PI)
	var dir=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var steps=maxi(1,ceili(absf(speed)*dt/.38))
	for i in steps:
		if not _move(dt/steps,dir):
			if absf(speed)>5.:
				rig.bump=.12
				g.sound("metal",-6,.68,pos)
			speed=0.
			cruise.stop("前方有障碍，巡航已停止")
			break
	idle-=dt
	if idle<0 and absf(speed)>4. and not free:
		if speed<0.:look=lerpf(look,0.,minf(1.,dt*2.82))
		pitch=lerpf(pitch,-.202,minf(1.,dt*1.94))
	_pose(dt)
	tracks.trail(pos,yaw,speed,terrain,rig.braking)
	splash_timer-=dt
	if floating and absf(speed)>1. and splash_timer<=0.:
		w.rivers.wake(pos-dir*.89,1.74)
		splash_timer=.175
	var load_factor=smoothstep(0.,19.,absf(speed))
	var rpm=clampf(fmod(absf(speed),11.)/11.+.15*load_factor,0.,1.)
	motors[0].volume_db=-13.-load_factor*23.
	motors[0].pitch_scale=.91+load_factor*.4
	motors[1].volume_db=-37.+load_factor*24.
	motors[1].pitch_scale=lerpf(motors[1].pitch_scale,.78+rpm*.47+(.17 if boost else 0.),minf(1.,dt*6.9))

func draw(u):
	u.box(1135,32,430,76,Color("07161ae3"))
	u.txt("雨燕   /   "+CONTACT[terrain]+"      燃料  ∞     货箱  %.1f / 180 kg"%weight(),1156,64,18,u.GREEN)
	u.bar(1157,84,384,4,absf(speed)/75.,u.AMBER)
	u.box(229,818,1142,51,Color("07161ae3"))
	if cruise.route>=0:
		u.txt("%03d km/h     %s    ·    %s      鼠标环顾     Shift 提速     H 退出巡航     A / D 或刹车接管     F 灯"%[roundi(absf(speed)*3.6),cruise.caption(),"入弯减速" if cruise.limited else "沿路巡航"],800,851,20,u.WHITE,u.cn,1)
		return
	if pos.x>13550.:
		u.txt("%03d km/h    W S 行驶   A D 转向   H 土路巡航   右键环顾   Shift 加速   空格 刹车   F 灯   E 下车"%roundi(absf(speed)*3.6),800,851,19,u.WHITE,u.cn,1)
		return
	u.txt("%03d km/h    W S 行驶   鼠标或 A D 转向   右键环顾   Shift 加速   空格 刹车   F 灯   V 后视镜   I 货箱   E 下车"%roundi(absf(speed)*3.6),800,851,19,u.WHITE,u.cn,1)
