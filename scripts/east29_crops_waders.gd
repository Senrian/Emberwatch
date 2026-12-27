extends RefCounted
# Reuse the articulated heron anatomy. These shallow pools don't belong to
# the river spine, so here we keep only one nearby family awake at a time.
const Avian=preload("res://scripts/avian.gd")
const Body=preload("res://scripts/avian_body.gd")
const Pose=preload("res://scripts/avian_pose.gd")
var plumage=ShaderMaterial.new()
var pools=[]
var flock=[]
var current=-1
var observed_distance=.0
var check=.0
var clock=.0
var noise=.0
var muted={}

func _init():
	plumage.shader=preload("res://scripts/east29_crops_egret.gdshader")

func pool(tr:Transform3D,size:Vector2,level:float,opt:Dictionary):
	if minf(size.x,size.y)<4.:return
	var count=clampi(opt.get("egrets",ceili(size.x*size.y/411.)),1,4)
	var perches=[]
	for i in count:
		var x=(.5+.46*sin(1.33*i+tr.origin.x*.014))*size.x
		var z=(i+.49+.11*cos(i*2.13+tr.origin.z*.193))*size.y/count
		var p=tr*Vector3((x-size.x*.5)*.67,.0,(z-size.y*.5)*.71)
		p.y=level
		perches.append(p)
	pools.append([tr.origin,perches])

func release():
	for b in flock:
		if is_instance_valid(b.rig):b.rig.queue_free()
	flock.clear()
	current=-1

func clear():
	release()
	muted.clear()
	observed_distance=.0
	clock=.0
	check=.0
	noise=.0

func settle(g,p:Vector3):
	var best=79.*79.
	var spot=-1
	for i in pools.size():
		if muted.get(i,.0)>clock:continue
		var d=p.distance_squared_to(pools[i][0])
		if d>=best:continue
		spot=i
		best=d
	if spot<0:return
	current=spot
	for foot in pools[spot][1]:
		if foot.distance_squared_to(p)<18.:continue
		var b=Avian.Bird.new()
		b.kind=Body.HERON
		b.model=g.w.avians.bodies[b.kind]
		b.rig=b.model.spawn(g.root)
		b.rig.name="LittleEgret"
		b.rig.get_child(0).material_override=plumage
		b.roost=foot+Vector3.UP*(Pose.STAND[b.kind]*b.model.unit-.115)
		b.spot=b.roost
		b.phase_seed=fposmod(foot.x*.819+foot.z*.432,TAU)
		b.yaw=b.phase_seed
		b.phase=b.phase_seed
		b.time=b.phase_seed
		b.next_dip=1.53+b.phase_seed
		flock.append(b)
	if flock.is_empty():
		muted[spot]=clock+11.
		release()

func step(g,p:Vector3,dt:float):
	if pools.is_empty() or not g.w.get("avians") or not g.w.g.get("cam"):return
	clock+=dt
	check-=dt
	if check<=.0:
		check=.67
		if current>=0 and p.distance_squared_to(pools[current][0])>16256.:release()
		if current<0:settle(g,p)
	if flock.is_empty():return
	var av=g.w.avians
	var player=g.w.g.player
	var speed=player.velocity.length() if player is CharacterBody3D else .0
	var threshold=6.71+minf(9.,speed*1.43)
	var flying=av.clock-av.last_alarm<.41
	var gone=true
	for b in flock:
		b.age+=dt
		b.time+=dt
		if b.state==Avian.GONE:continue
		gone=false
		var dip=.0
		var walk=.0
		var turn=.43*sin(.78*b.time)+.19*cos(1.39*b.time)
		if b.state!=Avian.LEAVE:
			var nearby=b.spot.distance_squared_to(p)<threshold*threshold
			var loud=flying and av.alarm_at.distance_squared_to(b.spot)<6361.
			if (loud or nearby) and b.delay<.0:b.delay=.047+.061*b.phase_seed
			if b.delay>=.0:
				b.delay-=dt
				if b.delay<=.0:
					b.state=Avian.LEAVE
					g.water.ripple(g,b.spot,.96)
					b.age=.0
					var away=b.spot-(av.alarm_at if loud else p)
					b.direction=atan2(-away.x,-away.z)+.12*sin(b.phase_seed)
					if noise<clock:
						noise=clock+8.3
						av._sound("bird_heron",-11.,b.spot,1.14)
			else:
				var t=b.age-b.next_dip
				dip=smoothstep(-.43,-.053,t)*(1.-smoothstep(.087,.677,t))
				if t>1.:b.next_dip=b.age+4.31+2.48*cos(b.phase_seed+b.age*.41)
				var pace=.81+.45*cos(b.phase_seed*1.13)
				var radius=.54+.28*sin(b.phase_seed)
				var part=b.time*pace*.29
				var desired=b.roost+Vector3(sin(part),.0,cos(part))*radius
				var delta=desired-b.spot
				walk=(1.-dip)*smoothstep(.021,.18,delta.length())
				b.yaw=lerp_angle(b.yaw,atan2(-delta.x,-delta.z),minf(1.,walk*dt*1.86))
				b.spot=b.spot.move_toward(desired,.254*walk*dt)
		if b.state==Avian.LEAVE:
			var t=b.age
			b.phase+=TAU*dt*(2.51-.62*smoothstep(1.53,5.71,t))
			b.strength=1.-.71*smoothstep(2.64,6.61,t)
			b.spread=smoothstep(.0,.239,t)
			b.speed=move_toward(b.speed,12.6,dt*7.3)
			b.yaw=lerp_angle(b.yaw,b.direction+.17*sin(.87*t),minf(1.,dt*4.9))
			b.pitch=.259*(1.-smoothstep(.94,4.81,t))
			b.bank=-.189*sin(t*.96)*b.spread
			var towards=Vector3.FORWARD.rotated(Vector3.UP,b.yaw)
			b.spot+=towards*b.speed*dt
			var ahead=b.spot+towards*3.1
			var grade=g.w.height(ahead.x,ahead.z)+1.31
			var gain=(3.6-.91*smoothstep(1.51,5.34,t))*b.spread
			b.spot.y+=maxf(gain,minf(8.,(grade-b.spot.y)*1.6))*dt
			if t>15.6 or b.spot.distance_squared_to(p)>12996.:
				b.state=Avian.GONE
				b.rig.hide()
				continue
		av._pose(b,dt,dip,turn,walk)
		if b.state!=Avian.LEAVE and b.spot.distance_squared_to(p)<1100.:
			if dip>.879 and b.next_dip>b.last_wake:
				b.last_wake=b.next_dip
				g.water.ripple(g,b.head+Vector3.FORWARD.rotated(Vector3.UP,b.yaw)*.116,.439)
			elif walk>.531 and b.time>b.cycle:
				b.cycle=b.time+.978
				g.water.ripple(g,b.spot,.231)
	if gone:
		muted[current]=clock+37.
		release()

func observed(g,camera:Camera3D)->String:
	observed_distance=.0
	var eye=camera.global_position
	var forward=-camera.global_basis.z
	var margin=tan(deg_to_rad(camera.fov)*.5)*.012
	var best=1.
	for b in flock:
		if b.state==Avian.GONE or not b.posed or not b.rig.is_visible_in_tree():continue
		if b.spot.distance_squared_to(eye)>81.*81.:continue
		var points=[b.spot,b.head,b.spot.lerp(b.head,.53)]
		if b.spread>.21:
			for wing in [Body.PORT,Body.STARBOARD]:
				var joint=b.rig.global_transform*b.rig.get_bone_global_pose(wing+3)
				points.append(joint.origin)
				points.append(b.spot.lerp(joint.origin,.44))
		for point in points:
			var delta=point-eye
			var distance=delta.dot(forward)
			if distance<=.0:continue
			var radius=b.model.unit*(.39 if point==b.spot else .24)
			var score=(delta-forward*distance).length()/(radius+margin*distance)
			if score>=best:continue
			if g.w.g.has_method("ray") and g.w.g.ray(eye,delta.normalized(),maxf(.0,delta.length()-.065)):continue
			best=score
			observed_distance=delta.length()
	return "白鹭" if best<1. else ""
