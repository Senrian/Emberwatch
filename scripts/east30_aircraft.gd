extends RefCounted
# Petrel amphibious landing gear, water run and harbour taxi. This object
# owns no reference to Flight so a save reload cannot keep the world alive.
const Field=preload("res://scripts/east30_airfield.gd")
const MOOR=Field.MOORING
var pod=MeshInstance3D.new()
var finish=ShaderMaterial.new()
var foam=MeshInstance3D.new()
var trail=ShaderMaterial.new()
var depth=.0
var towing=false
var legs=PackedVector2Array()
var distance=.0
var spray=.0

func _init(f):
	pod.mesh=load("res://assets/east30_air/float.res").get_meta("pontoons")
	finish.shader=preload("res://scripts/east29_traffic_finish.gdshader")
	pod.material_override=finish
	pod.name="两栖浮筒"
	f.model.add_child(pod)
	pod.visible=false
	var water=PlaneMesh.new()
	water.size=Vector2(14.,21.)
	foam.mesh=water
	foam.name="浮筒滑水"
	trail.shader=preload("res://scripts/east30_air_wake.gdshader")
	foam.material_override=trail
	foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.world.root.add_child(foam)
	foam.visible=false

func stow(f):
	legs.clear()
	towing=false
	pod.visible=false
	foam.visible=false
	depth=.0
	spray=.0
	for id in ["WheelL","WheelR","WheelN"]:f.joints[id].visible=true

func afloat(f):
	return f.grounded and Field.wet(f.pos.x,f.pos.z)

func update(f,dt):
	var at=Vector2(f.pos.x,f.pos.z)
	var docked=afloat(f)
	var near=Field.LANE.grow(112.).has_point(at) and f.pos.y<272.
	var target=1. if docked or (near and not f.grounded) else .0
	var prior=depth
	depth=target if dt==.0 or docked else move_toward(depth,target,dt*.63)
	if depth!=prior:
		pod.visible=depth>.001
		pod.position.y=1.12*(1.-depth)
		pod.scale=Vector3(maxf(.004,depth),maxf(.004,depth),.77+.23*depth)
		for id in ["WheelL","WheelR","WheelN"]:f.joints[id].visible=depth<.71
	if depth>.0:
		finish.set_shader_parameter("night",f.world.land.night)
		if docked:
			var bob=clampf(1.-f.speed*.041,.0,1.)
			f.model.position.y+=sin(f._clock*2.27)*.031*bob
			f.model.rotate_object_local(Vector3.BACK,.013*sin(f._clock*1.81)*bob)
	spray=move_toward(spray,smoothstep(.28,24.,f.speed) if docked else .0,dt*2.67)
	foam.visible=spray>.003
	if not foam.visible:return
	if docked:
		var origin=Vector3(f.pos.x,Field.WATER_LEVEL+.121,f.pos.z)
		foam.transform=Transform3D(Basis(Vector3.UP,f.yaw),origin-f._forward()*10.86)
	distance=fposmod(distance+dt*maxf(2.,f.speed),164.)
	trail.set_shader_parameter("flow",distance)
	trail.set_shader_parameter("surge",spray)
	trail.set_shader_parameter("age",f._clock)
	trail.set_shader_parameter("sun",1.-.76*f.world.land.night)

func request(f):
	if not afloat(f):return false
	if towing or f.pos.distance_squared_to(MOOR)<2.7*2.7:
		tie(f)
	else:
		towing=true
		f.autopilot=false
		legs.clear()
		if f.pos.z< -1825.:legs.append(Vector2(f.pos.x,-1820.))
		legs.append(Vector2(9685.,-1820.))
		legs.append(Vector2(9698.,-1844.))
		legs.append(Vector2(MOOR.x,MOOR.z))
		f.g.notice("浮筒滑行返港   ·   再按 E 直接靠岸下机",3.3)
	return true

func tie(f):
	towing=false
	legs.clear()
	f.pos=MOOR
	f.yaw=-PI*.5
	f._camera_yaw=f.yaw
	f.speed=.0
	f.pitch=.0
	f.bank=.0
	f.throttle=.0
	f.autopilot=false
	f._visual(.0)
	f._release()
	f.g.player.position=Field.PIER+Vector3.UP*.175
	f.g.yaw=PI
	f.g.pitch=-.082
	f.g.update_cam()
	f.g.notice("已系泊   ·   沿栈桥去航站取件，E 再次登机",3.)

func pull(f,dt):
	f._hint="水上滑行返港"
	var here=Vector2(f.pos.x,f.pos.z)
	var target=legs[0]
	var gap=target.distance_to(here)
	if gap<(.25 if legs.size()==1 else 1.48):
		legs.remove_at(0)
		if legs.is_empty():tie(f)
		return
	var dir=here.direction_to(target)
	var turn=atan2(-dir.x,-dir.y)
	var angle=angle_difference(f.yaw,turn)
	f.yaw=wrapf(f.yaw+clampf(angle,-dt*.938,dt*.938),-PI,PI)
	var desired=minf(9.8,sqrt(gap*4.6))*clampf(1.16-absf(angle)*1.45,.0,1.)
	f.speed=move_toward(f.speed,desired,dt*3.054)
	f.throttle=f.speed*.043
	var reach=minf(f.speed*dt,gap)
	f.pos+=Vector3(dir.x,.0,dir.y)*reach
	f.bank=lerpf(f.bank,clampf(angle*.031,-.063,.063),dt*2.)
