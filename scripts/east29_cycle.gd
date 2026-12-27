extends RefCounted
# Low-speed, human-powered transport. The player capsule remains the
# rider's body, so curbs, doors, declining ramps and water still matter.
const Sleeves=preload("res://scripts/craft29_hands.gd")
const ANCHOR=Vector3(.0,-.103,.882)
var e
var g
var w
var rack
var gear={}
var source={}
var body=Node3D.new()
var arms
var ring
var kickstand
var moving=false
var speed=.0
var desired=.0
var yaw=.0
var angle=-.29
var slope=.0
var lean=.0
var sway=.0
var pedal=.0
var brake=.0
var meters=.0
var time=.0
var lap=.0
var bell=.0
var watch=.0
var latest=Vector3.ZERO

func _init(host):
	e=host
	w=e.w
	g=e.g
	rack=e.lane.art
	body.name="澄湾单车"
	w.root.add_child(body)
	body.visible=false
	for spot in e.lane.items:
		if spot.kind=="bike":gear[spot.tag]=spot

func model():
	if arms:return
	arms=Sleeves.new(w)
	if DisplayServer.get_name()!="headless":
		ring=AudioStreamPlayer.new()
		ring.stream=preload("res://assets/east29/street/bicycle.wav")
		ring.volume_db=-12.
		g.add_child(ring)
	for key in ["bike_far","bike_mid","bike_near"]:
		var layer=MultiMeshInstance3D.new()
		body.add_child(layer)
		layer.material_override=rack.skin
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=rack._mesh(key)
		mm.instance_count=1
		mm.set_instance_transform(0,Transform3D.IDENTITY)
		mm.set_instance_custom_data(0,Color(.0,.0,.0,1.))
		layer.multimesh=mm
		layer.visibility_range_end=124.
	kickstand=StaticBody3D.new()
	w.root.add_child(kickstand)
	rack._physical(kickstand,"bike","bike")
	kickstand.collision_layer=0

func state():
	var data={"meters":meters}
	if not source.is_empty():
		data["origin"]=source.tag
		data["park"]=body.position
		data["yaw"]=yaw
		data["mounted"]=moving
	return data

func restore(data):
	clear()
	if not data is Dictionary:data={}
	meters=maxf(.0,float(data.get("meters",0.)))
	if not gear.has(data.get("origin","")) or not data.get("park") is Vector3:return
	var p=data.park
	if not p.is_finite() or not e.Plan.here(p.x,p.z):return
	claim(gear[data.origin])
	yaw=float(data.get("yaw",.0))
	if data.get("mounted",false) and e.here() and not w.riding():
		begin()
	else:park_at(p)

func clear():
	if source.is_empty():return
	release()
	var v=posmod(roundi(source.origin.x*35.+source.origin.z*19.),6)
	source.node=rack.place("bike",source.origin,source.axis.get_euler().y,v)
	rack.flush()
	source={}
	body.visible=false
	kickstand.collision_layer=0

func claim(item):
	model()
	clear()
	source=item
	rack.remove_lot(item.node)
	rack.flush()
	body.visible=true

func available(item):
	return source.is_empty() or item.tag!=source.tag

func nearby():
	if source.is_empty() or moving or not e.activities.options():return false
	var v=body.position+Vector3.UP*.85-g.cam.global_position
	return v.length()<2.48 and -g.cam.global_basis.z.dot(v.normalized())>.46

func borrow(item):
	if g.hurt>0. or w.in_battle() or not e.here():return false
	if not item.is_empty():
		claim(item)
		yaw=atan2(-item.axis.z.x,-item.axis.z.z)
	elif not nearby():return false
	begin()
	g.notice("W   踩踏     Shift   加速     空格   刹车     F   铃铛     E   停车",5.)
	g.sound("metal",-14.,1.68)
	return true

func begin():
	kickstand.collision_layer=0
	g.player.velocity=Vector3.ZERO
	g.run=.0
	g.burst=0
	g.reload_time=.0
	g.ads=false
	g.arms.visible=false
	arms.mount.visible=true
	moving=true
	latest=g.player.position
	desired=yaw
	angle=-.39
	lean=.0
	speed=.0
	slope=.0
	sway=.0
	pedal=.0
	brake=.0
	time=.0
	lap=.0
	pose(.0)

func release():
	if not moving:return
	moving=false
	if arms:arms.mount.visible=false
	speed=.0
	g.cam.fov=69.
	g.arms.visible=true
	g.pitch=-.17
	g.yaw=yaw
	g.update_cam()

func park_at(pos):
	body.position=pos
	body.rotation=Vector3(0,yaw+PI,0)
	kickstand.transform=body.transform
	kickstand.collision_layer=1

func park(auto=false):
	if not moving:return true
	if not auto and (absf(speed)>1.42 or not g.player.is_on_floor()):
		brake=1.63
		g.notice("先把车停稳再按 E。")
		return false
	var origin=g.player.position
	var rot=Basis(Vector3.UP,yaw)
	for step in [rot.x,-rot.x,-rot.z*1.64,rot.z*1.64]:
		var p=origin+step*1.13
		var hit=g.ray(p+Vector3.UP*.563,Vector3.DOWN,1.41)
		if hit.is_empty() or hit.normal.y<.9 or absf(hit.position.y-origin.y)>.278:continue
		p=hit.position+Vector3.UP*.014
		var blocked=false
		for v in [Vector3.ZERO,rot.z*.75,-rot.z*.75]:
			var gap=p+v-origin
			if g.ray(origin+Vector3.UP*.546,gap.normalized(),gap.length()+.18):
				blocked=true
				break
			if g.ray(p+v+Vector3.UP*.19,Vector3.UP,1.15):
				blocked=true
				break
		if blocked:continue
		park_at(p)
		release()
		g.player.velocity=Vector3.ZERO
		if not auto:
			g.notice("车停在身边    /    这段路骑了 %d m"%roundi(lap))
			g.sound("click",-5.,.85)
			g.save()
		return true
	if auto:clear()
	else:g.notice("地势太陡或旁边有障碍，换个位置。")
	return false

func sound_bell():
	if bell>0.:return
	bell=.87
	if ring:ring.play()

func key(code):
	if not moving:return false
	if code==KEY_E:park()
	elif code==KEY_F:sound_bell()
	elif code==KEY_8:
		desired=yaw
		angle=-.33
	return true

func mouse(rel):
	desired=wrapf(desired-rel.x*.00213*g.sens,-PI,PI)
	angle=clampf(angle-rel.y*.00174*g.sens,-1.13,.45)

func step(dt):
	if not moving:return
	if not e.here() or w.in_water or w.rivers.depth>.58:
		clear()
		g.notice("前面不适合骑行，已结束用车。")
		return
	if g.hurt>.0:
		park(true)
		return
	time+=dt
	bell=maxf(.0,bell-dt)
	brake=maxf(.0,brake-dt)
	var turn=float(g.down(KEY_A))-float(g.down(KEY_D))
	var pedaling=g.down(KEY_W)
	var back=g.down(KEY_S)
	var slowing=g.down(KEY_SPACE) or brake>.0 or (back and speed>.07)
	var sprint=g.down(KEY_SHIFT) and g.stamina>1. and pedaling
	var pace=absf(speed)
	var grip=lerpf(1.,.8,w.weather.level)
	desired=wrapf(desired+turn*dt*(2.13-.064*minf(12.,pace)),-PI,PI)
	var drift=wrapf(desired-yaw,-PI,PI)
	var limit=dt*minf(3.79,9.9/maxf(1.,pace))*grip
	var correction=clampf(drift*(1.-exp(-7.7*dt)),-limit,limit)
	yaw=wrapf(yaw+correction,-PI,PI)
	var vel=g.player.velocity
	var dir=-Basis(Vector3.UP,yaw).z
	var wheels=g.player.is_on_floor()
	var hill=dir.dot(g.player.get_floor_normal()) if wheels else .0
	if slowing:speed=move_toward(speed,.0,dt*10.4*grip)
	elif wheels:
		var goal=11.75 if sprint else 7.58
		if pedaling:speed=move_toward(speed,goal,dt*(4.46 if sprint else 3.3))
		elif back:speed=move_toward(speed,-1.47,3.5*dt)
		else:speed=move_toward(speed,.0,dt*(.42+.018*pace*pace))
		speed=clampf(speed+hill*dt*6.41,-2.46,14.39)
	g.stamina=clampf(g.stamina+dt*((-4.2 if e.stands.inflated>.0 else -7.3) if sprint else 8.47),.0,100.)
	var shift=clampf(correction/maxf(dt,.001)*speed/21.,-.311,.311)
	lean=lerpf(lean,shift,1.-exp(-6.8*dt))
	slope=lerpf(slope,-asin(clampf(hill,-.45,.45)),1.-exp(-9.*dt))
	if pedaling or back:pedal+=dt*speed*1.17
	sway=lerpf(sway,1. if pedaling else .0,1.-exp(-8.*dt))
	vel.x=dir.x*speed
	vel.z=dir.z*speed
	vel.y=maxf(-29.,vel.y-21.*dt)
	var probe=dir*signf(speed)
	if not probe.is_zero_approx() and pace>.1:
		var block=g.ray(g.player.position+Vector3.UP*.743,probe,.94+dt*pace)
		if block and block.normal.y<.741:
			if pace>4. and watch<=.0:
				watch=.7
				g.sound("metal",-13.,.76)
			speed=.0
			vel.x=.0
			vel.z=.0
	watch-=dt
	g.player.velocity=vel
	g.player.move_and_slide()
	var p=g.player.position
	var travel=minf(p.distance_to(latest),15.*dt)
	latest=p
	meters+=travel
	lap+=travel
	if g.player.get_slide_collision_count()>0 and travel<pace*dt*.25:speed*=.67
	pose(dt)

func pose(dt):
	g.yaw=desired
	g.pitch=angle
	var roll=lean+.015*sway*sin(pedal)
	var turn=Basis.from_euler(Vector3(slope,yaw,roll),EULER_ORDER_YXZ)
	var pose_frame=Transform3D(turn,g.player.position+Vector3.UP*.026)
	body.transform=pose_frame*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	arms.mount.transform=pose_frame*Transform3D(Basis.IDENTITY,-ANCHOR)
	for side in [-1.,1.]:
		var limb=arms.limbs[0 if side>0 else 1]
		var wrist=Vector3(.256*side,1.164,-.182)+ANCHOR
		var facing=Basis.looking_at(Vector3(-.18*side,-.192,-1.),Vector3.UP)*Basis(Vector3.FORWARD,.163*side)
		limb.hand.set_blend_shape_value(0,.93)
		limb.hand.transform=Transform3D(facing,wrist)
		arms.arm_pose(limb,facing,wrist,side,sway*sin(pedal))
	var eye=pose_frame*Vector3(.019*sway*sin(pedal),1.538+.012*sway*sin(pedal*2.),.264)
	g.cam.global_transform=Transform3D(Basis.from_euler(Vector3(angle+slope*.53,desired,roll*.39),EULER_ORDER_YXZ),eye)
	g.cam.fov=lerpf(g.cam.fov,76.+speed*.47,1.-exp(-4.*dt))

func draw(u):
	if not moving:return
	u.box(430,790,740,77,Color("11252ae8"))
	u.txt("共享单车    /    %02d km/h"%roundi(absf(speed)*3.6),456,824,20,u.GREEN)
	u.txt("本次    %.2f km     ·     累计    %.2f km"%[lap*.001,meters*.001],1140,822,17,u.WHITE,u.cn,2)
	u.txt("W 踩踏      Shift 加速      移动鼠标转向      空格 刹车     F 铃铛     E 停车",456,852,17,u.ASH)
