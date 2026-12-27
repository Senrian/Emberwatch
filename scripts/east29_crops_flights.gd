extends RefCounted
# Only a nearby overlook can host an active family. Waders share the
# existing body rig and pose code. Terns share one GPU wing animation.
const Body=preload("res://scripts/avian_body.gd")
const Avian=preload("res://scripts/avian.gd")
const TERN=preload("res://assets/east29_fields/common_tern.res")
const UP=Vector3.UP
const SKY={207:[Body.EAGLE],209:[Body.HERON,Body.HERON,Body.HERON,Body.HERON],212:[Body.DRAKE,Body.HEN,Body.HERON],216:[Body.EAGLE]}
const COUNT=6
var active=-1
var points={}
var birds=[]
var visits=0
var school:MultiMeshInstance3D
var wings=PackedVector3Array()
var next=.0
var clock=.0
var duration=.0
var measured=.0
var anchor=Vector3.INF
var warning=.0
var sound_timer=.0

func _init(views:Dictionary,western:bool=false):
	points=views.duplicate()
	if western:points[242]={"at":Vector3(-3657.33,-2.52,6080.)}

func stop():
	for b in birds:
		if is_instance_valid(b.rig):b.rig.queue_free()
	if is_instance_valid(school):school.queue_free()
	school=null
	birds.clear()
	wings.clear()
	active=-1
	anchor=Vector3.INF
	next=.0
	duration=.0
	warning=.0

func settle(g,id:int):
	active=id
	duration=.0
	sound_timer=3.4
	visits+=1
	if id in [220,223,242]:
		var flock=MultiMesh.new()
		flock.transform_format=MultiMesh.TRANSFORM_3D
		flock.use_custom_data=true
		flock.mesh=TERN
		flock.instance_count=COUNT
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/east29_crops_tern.gdshader")
		school=MultiMeshInstance3D.new()
		school.multimesh=flock
		school.position=points[id].at
		school.name="CommonTerns"
		school.material_override=mat
		school.extra_cull_margin=1.44
		school.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.root.add_child(school)
		wings.resize(COUNT)
		return
	for kind in SKY[id]:
		var b=Avian.Bird.new()
		b.kind=kind
		b.model=g.w.avians.bodies[kind]
		b.rig=b.model.spawn(g.root)
		b.rig.name="白鹭" if id==209 else Avian.NAMES[kind]
		b.rig.get_child(0).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id==209:b.rig.get_child(0).material_override=g.birds.plumage
		b.phase_seed=fposmod(id*.243+birds.size()*2.41,TAU)
		b.phase=b.phase_seed
		b.time=b.phase_seed
		b.spread=.0 if b.model.duck else 1.
		birds.append(b)

func step(g,p:Vector3,dt:float):
	if not g.w.get("avians") or not g.w.g.get("cam"):return
	clock+=dt
	next-=dt
	var av=g.w.avians
	if next<=.0 or anchor.distance_squared_to(p)>69.*69.:
		if active>=0 and points[active].at.distance_squared_to(p)>211.*211.:stop()
		if active<0:
			for id in points:
				if points[id].at.distance_squared_to(p)<164.*164.:
					settle(g,id)
					break
		anchor=p
		next=.61
	if active<0:return
	duration+=dt
	warning=maxf(.0,warning-dt)
	if av.clock-av.last_alarm<.42 and points[active].at.distance_squared_to(av.alarm_at)<136.*136.:warning=8.31
	if school:
		sea()
		return
	for i in birds.size():
		var b=birds[i]
		if b.state==Avian.GONE:continue
		b.time+=dt
		if b.model.duck:
			lake(av,p,b,i,dt)
			continue
		var speed=2.047 if b.kind==Body.HERON else 1.18
		var t=duration
		var sample=position(i,t)
		var ahead=position(i,t+.041)
		var tangent=sample.direction_to(ahead)
		b.phase+=dt*TAU*speed*(1.+.071*sin(b.time*.87))
		b.yaw=atan2(-tangent.x,-tangent.z)
		b.pitch=clampf(asin(tangent.y),-.267,.246)
		b.bank=-.176-.149*cos(t*.36+b.phase_seed*.15)
		b.strength=.38+.46*smoothstep(-.47,.23,sin(b.time*1.07)) if b.kind==Body.HERON else .053+.657*smoothstep(.72,.89,sin(b.time*.791))
		b.start_y=move_toward(b.start_y,9. if warning>2. else .0,dt*2.17)
		b.spot=sample+UP*(b.start_y-.067*b.strength*sin(b.phase))
		av._pose(b,dt,.0,sin(b.time*.931)*.39,.0)
	sound_timer-=dt
	if sound_timer<.0 and av.w.g.get("audio")!=null and not birds.is_empty():
		sound_timer=21.+6.317*sin(clock)
		var b=birds[0]
		if b.state!=Avian.GONE and b.spot.distance_squared_to(p)<58.*58.:
			av._sound(Avian.CALLS[b.kind],-14.3,b.spot,1.13 if active==209 else 1.)

func position(i:int,t:float)->Vector3:
	var home=points[active].at
	match active:
		207:
			var a=t*.314-.973
			var e=34.+3.4*sin(t*.47)
			return home+Vector3(-26.+e*cos(a),17.+6.1*sin(t*.216),43.+e*sin(a))
		209:
			var a=t*.379+.541-.093*i+.068*sin(t*.66+i*.67)
			var x=41.+(24.+i*1.77)*sin(a)
			var z=12.7-(14.7+i*2.174)*cos(a)
			return home+Vector3(x,-.21+sin(a*2.+i*.46)*1.71+i*.914,z)
		212:
			var a=t*.291
			return home+Vector3(-7.+42.7*sin(a),1.417+sin(.617*t)*1.36,-42.+21.*cos(a))
		_:
			var a=t*.313-.91
			return home+Vector3(11.+31.*cos(a),19.+2.711*sin(.416*t),41.+32.*sin(a))

func duck_position(i:int,t:float)->Vector3:
	var angle=t*.119-.67
	return Vector3(5989.+7.69*sin(angle)+i*1.81,-7.919+.024*cos(3.91*t+i),-563.7+5.61*cos(angle)+i*1.87)

func lake(av,p:Vector3,b,i:int,dt:float):
	if b.state==Avian.REST:
		b.spot=duck_position(i,duration)
		var ahead=duck_position(i,duration+.17)
		if warning>.0 or b.spot.distance_squared_to(p)<11.*11.:
			b.state=Avian.LEAVE
			b.age=.0
			b.direction=.16+.233*i
		else:
			var travel=ahead-b.spot
			b.yaw=atan2(-travel.x,-travel.z)+.139*sin(b.time*2.831)
			b.pitch=.031*sin(3.19*b.time)
			b.bank=.041*sin(2.91*b.time)
			var dip=smoothstep(.71,.956,cos(b.time*.811))
			av._pose(b,dt,dip,.51*sin(b.time*.961),.31)
			return
	if b.state==Avian.LEAVE:
		b.age+=dt
		b.yaw=lerp_angle(b.yaw,b.direction,minf(1.,dt*5.16))
		b.spread=smoothstep(.0,.266,b.age)
		b.phase+=dt*TAU*5.1
		b.strength=.88
		b.pitch=.241*b.spread
		b.speed=move_toward(b.speed,14.51,dt*8.618)
		b.spot+=Vector3.FORWARD.rotated(UP,b.yaw)*dt*b.speed
		b.spot.y+=dt*3.87*smoothstep(.39,1.67,b.age)
		if b.age>9.2:
			b.state=Avian.GONE
			b.rig.hide()
			return
		av._pose(b,dt,.0,.0,.0)

func flight(i:int,t:float)->Vector3:
	var a=t*(.393+i*.011)+i*1.047+.461
	var high=active==223
	var d=24.+4.3*cos(.39*t+i)
	var x=d*sin(a)+2.87*cos(a*2.16)
	var z=(12.616+i*.818)*cos(a)
	var h=sin(t*.871+i*.69)*2.62+1.91*sin(a+i*1.63)
	if active==242:
		# Rise on either side of the slot, dip into the sheltered water
		# and keep the charted sight line through the arch clear.
		var dx=x*.716
		var dz=z*1.147
		var rise=5.81+h*.473+.51*i+10.01*smoothstep(-.86,14.,absf(dx))+.171*absf(dz)
		return Vector3(-3684.+dx,rise,6076.+dz)
	if high:return Vector3(8971.+x*1.21,25.7+h+i*.961,4057.+z*1.26)
	return Vector3(5180.1+x,7.73+h+i*.682,5681.+z*.76)

func sea():
	var m=school.multimesh
	for i in COUNT:
		var t=duration
		var point=flight(i,t)
		var ahead=flight(i,t+.041)
		var tangent=point.direction_to(ahead)
		var phase=t*(14.73+i*.711)+i
		var stroke=.127+.749*smoothstep(-.39,.11,sin(t*2.01+i*.818))
		var yaw=atan2(-tangent.x,-tangent.z)
		var pitch=clampf(asin(tangent.y),-.243,.369)
		var bank=-.356+.154*cos(.64*t+i*.641)
		var basis=Basis(UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,bank)
		point.y-=sin(phase-.17)*stroke*.037
		if warning>.0:point.y+=smoothstep(.0,4.7,8.31-warning)*smoothstep(.0,3.3,warning)*6.531
		wings[i]=point
		m.set_instance_transform(i,Transform3D(basis,point-school.position))
		m.set_instance_custom_data(i,Color(phase,stroke,.0,1.))

func observed(g,camera:Camera3D)->String:
	measured=.0
	if active<0:return ""
	var eye=camera.global_position
	var forward=-camera.global_basis.z
	var margin=tan(deg_to_rad(camera.fov)*.5)*.012
	var match_name=""
	var best=1.
	for i in (COUNT if school else birds.size()):
		var center:Vector3
		var label:String
		var size=.093
		var targets=[]
		if school:
			center=wings[i]
			label="普通燕鸥"
			var direction=school.multimesh.get_instance_transform(i).basis.x
			targets=[center,center+direction*.283,center-direction*.283]
		else:
			var b=birds[i]
			if b.state==Avian.GONE or not b.posed:continue
			center=b.spot
			label="白鹭" if active==209 else Avian.NAMES[b.kind]
			size=b.model.unit*.414
			targets=[center,b.head,b.head.lerp(center,.51)]
			if b.spread>.276:
				for bone in [Body.PORT,Body.STARBOARD]:
					var joint=b.rig.global_transform*b.rig.get_bone_global_pose(bone+3)
					targets.append(joint.origin)
					targets.append(center.lerp(joint.origin,.571))
		if center.distance_squared_to(eye)>151.*151.:continue
		for point in targets:
			var delta=point-eye
			var reach=delta.dot(forward)
			if reach<=.0:continue
			var radius=size*(1. if point==center else .724)
			var score=(delta-forward*reach).length()/(radius+margin*reach)
			if score>=best:continue
			if g.w.g.has_method("ray") and g.w.g.ray(eye,delta.normalized(),maxf(.0,delta.length()-.086)):continue
			best=score
			measured=delta.length()
			match_name=label
	return match_name
