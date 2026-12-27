extends RefCounted
# White Hart river and the thermals above the open range.
const Body=preload("res://scripts/avian_body.gd")
const Pose=preload("res://scripts/avian_pose.gd")
const Perch=preload("res://scripts/avian_perch.gd")
const NAMES=["金雕","苍鹭","绿头鸭","绿头鸭","普通翠鸟"]
# The station sequence is half-metre chainage along the river centreline.
# Positive offsets are right across the channel. Steep chutes stay empty.
const POOLS=[
	[584,[[1,2,-1.],[4,13,1.]]],
	[900,[[1,-6,1.],[2,3,-.25],[3,11,-.35],[4,15,1.]]],
	[1268,[[4,-19,1.],[2,-4,-.19],[3,4,-.39],[3,13,.09],[1,22,-1.]]],
	[1545,[[1,3,-1.],[2,-5,.01],[3,6,.36]]],
	[1644,[[4,-7,-1.],[2,-6,.38],[3,3,.21],[1,12,1.]]],
	[1914,[[4,-17,1.],[2,-7,-.24],[3,1,.18],[1,14,-1.]]]
]
enum { REST, ALERT, DIVE, LEAVE, GONE, SOAR }
const CALLS=["bird_eagle","bird_heron","bird_duck","bird_duck","bird_king"]

class Bird:
	var kind:int
	var model
	var rig:Skeleton3D
	var stem:MeshInstance3D
	var state=REST
	var index:float
	var home_index:float
	var lane:float
	var offset:float
	var roost:Vector3
	var facing:Vector3
	var spot:Vector3
	var head:Vector3
	var speed=0.
	var yaw=0.
	var pitch=0.
	var bank=0.
	var phase=0.
	var time=0.
	var age=0.
	var spread=0.
	var strength=0.
	var next_dip=0.
	var feeding=-1.
	var delay=-1.
	var last_wake=-8.
	var direction=1.
	var entry:Vector3
	var start_y=0.
	var cycle=0.
	var step_time=0.
	var gap=0.
	var phase_seed=0.
	var watch=2.3
	var sang=-18.
	var posed=false
	var micro:MeshInstance3D
	var meals=0
	var catch_age=-1.
	var flight_floor=0.
	var takeoff_lane=0.
	var sweep_in=0.
	var climb=0.

var w
var river
var land
var root=Node3D.new()
var bodies=[]
var perch
var entries={}
var birds=[]
var clock=0.
var scan=0.
var eagle
var last_alarm=-12.
var alarm_at=Vector3.ZERO
var rng=RandomNumberGenerator.new()
var next_ripple=0.
var thermal_age=0.
var thermal_center=Vector3.ZERO
var thermal_y=0.
var thermal_radius=0.
var thermal_base=0.
var thermal_floor=0.
var last_watch=Vector3.INF
var next_song=2.1
var next_wings=0.
var next_dip_sound=0.
var observed_distance=0.
var song_rng=RandomNumberGenerator.new()

func _init(world):
	w=world
	river=w.rivers
	land=w.land
	root.name="RiparianBirds"
	w.root.add_child(root)
	rng.seed=921705
	song_rng.seed=85393
	var plumage=ShaderMaterial.new()
	plumage.shader=preload("res://scripts/avian_plumage.gdshader")
	for i in 5:bodies.append(Body.new(i,plumage))
	perch=Perch.new()

func stop():
	for b in birds:
		if is_instance_valid(b.rig):b.rig.queue_free()
		if is_instance_valid(b.stem):b.stem.queue_free()
	birds.clear()
	entries.clear()
	eagle=null
	clock=0.
	scan=0.
	last_alarm=-12.
	next_ripple=0.
	next_wings=0.
	next_dip_sound=0.
	next_song=2.1
	last_watch=Vector3.INF
	observed_distance=0.
	thermal_age=0.

func _make(kind:int)->Bird:
	var bird=Bird.new()
	bird.kind=kind
	bird.model=bodies[kind]
	bird.rig=bird.model.spawn(root)
	bird.rig.name=NAMES[kind]
	bird.phase_seed=rng.randf_range(0.,TAU)
	bird.time=bird.phase_seed
	bird.phase=bird.phase_seed
	bird.gap=rng.randf_range(.87,1.18)
	bird.next_dip=rng.randf_range(1.9,6.6)
	birds.append(bird)
	return bird

func _channel(index:float,offset:float)->Vector3:
	var j=clampi(floori(index),1,river.spine.size()/8-2)
	var u=index-j
	var p=river.station(j).lerp(river.station(j+1),u)
	var spine=river.spine
	var v=j*8
	var dx=lerpf(spine[v+4],spine[v+12],u)
	var dz=lerpf(spine[v+5],spine[v+13],u)
	return p+Vector3(-dz,0.,dx)*offset

func _width(index:float)->float:
	return river.spine[clampi(roundi(index),1,river.spine.size()/8-2)*8+3]

func _flow(index:float)->Vector3:
	var d=_channel(index+1.,0.)-_channel(index-1.,0.)
	return Vector3(d.x,0.,d.z).normalized()

func _shore(index:float,lane:float,king:bool)->Vector3:
	var best=Vector3.INF
	var score=INF
	# Select a bank with enough water for a spear strike, or a genuinely
	# dry root for the kingfisher's overhanging perch.
	for delta in [0,-2,2,-4,4,-7,7]:
		var u=index+delta
		var span=_width(u)
		for k in 11:
			var reach=span+float(k)*.13+.19 if king else span*(.49+.038*k)
			var p=_channel(u,lane*reach)
			p.y=land.height(p.x,p.z)
			var s=land.stream_sample(p.x,p.z)
			var depth=s.y-p.y
			if king:
				if depth>.04 or depth<-.87 or s.z<2.17 or land.trail(p.x,p.z)<5.:continue
			elif depth<.057 or depth>.266 or s.x>-.29:continue
			if land.slope(p.x,p.z).y<.767:continue
			var penalty=absf(depth-(-.21 if king else .157))+.009*absf(delta)
			if penalty>=score:continue
			# Ignore thin gravel. Large boulders and bridge piers are solid.
			if w.g.has_method("ray"):
				var hit=w.g.ray(p+Vector3.UP*1.28,Vector3.DOWN,1.65)
				if hit and hit.position.y>p.y+.104:continue
			best=p
			score=penalty
		if score<.023:break
	return best

func _pool(zone:int):
	var layout=POOLS[zone]
	var group=[]
	for row in layout[1]:
		var index:float=layout[0]+row[1]
		var lane:float=row[2]
		var kind:int=row[0]
		var mid=_channel(index,.0)
		var across=lane*_width(index)
		var site=_channel(index,across)
		var facing=-_flow(index)
		if kind==Body.HERON or kind==Body.FISHER:
			site=_shore(index,lane,kind==Body.FISHER)
			if not site.is_finite():continue
			facing=Vector3(mid.x-site.x,0.,mid.z-site.z).normalized()
			across=Vector3(site.x-mid.x,0.,site.z-mid.z).length()*lane
		var b=_make(kind)
		b.home_index=index
		b.index=index
		b.lane=lane
		b.offset=across
		b.facing=facing
		if kind==Body.FISHER:
			b.stem=MeshInstance3D.new()
			b.stem.mesh=perch.mesh
			var orientation=Basis.looking_at(facing)
			b.stem.transform=Transform3D(orientation,site)*perch.pose
			root.add_child(b.stem)
			site+=orientation*Perch.SEAT
		b.roost=site
		b.spot=site+Vector3.UP*Pose.STAND[kind]*b.model.unit
		b.yaw=_heading(facing)
		group.append(b)
	entries[zone]=group

func _remove(b:Bird):
	if b.stem:b.stem.queue_free()
	b.rig.queue_free()
	birds.erase(b)

func _watch(p:Vector3):
	var daytime=w.hour>5.1 and w.hour<20.2
	var on_ground=not w.flight.active or w.flight.agl<87.
	for i in POOLS.size():
		var anchor=river.station(POOLS[i][0])
		var distance=anchor.distance_squared_to(p)
		if entries.has(i):
			if not on_ground or distance>137.*137. or not daytime and distance>54.*54.:
				for b in entries[i]:_remove(b)
				entries.erase(i)
		elif daytime and on_ground and distance<93.*93.:
			_pool(i)
	var range_ok=maxf(absf(p.x),absf(p.z))>271. and p.y> -6.
	if eagle and (not on_ground or thermal_center.distance_to(p)>201.):
		_remove(eagle)
		eagle=null
	if not eagle and daytime and range_ok and on_ground:
		_thermal(p)

func _thermal(p:Vector3):
	var b=_make(Body.EAGLE)
	eagle=b
	b.state=SOAR
	b.spread=1.
	b.facing=Vector3.FORWARD.rotated(Vector3.UP,b.phase_seed)
	thermal_center=p+b.facing*21.
	thermal_radius=rng.randf_range(26.,38.)
	# Probe both edges of the full orbit once. This avoids a sudden vertical
	# jump when a tall crown or a skyline passes below a gliding eagle.
	thermal_floor=p.y+7.
	for j in 24:
		var ray=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24.)
		for band in [-4.3,4.3]:
			var height=_ceiling(thermal_center+ray*(thermal_radius+band))
			thermal_floor=maxf(thermal_floor,height+5.4)
	thermal_base=maxf(p.y+43.,thermal_floor+12.)
	thermal_age=0.
	thermal_y=thermal_base
	b.yaw=b.phase_seed
	b.spot=Vector3(thermal_center.x,thermal_y,thermal_center.z)

func _heading(d:Vector3)->float:
	return atan2(-d.x,-d.z)

func _ceiling(p:Vector3)->float:
	var y=land.height(p.x,p.z)
	var tile=Vector2i(floori(p.x/24.),floori(p.z/24.))
	for dx in range(-1,2):
		for dz in range(-1,2):
			for item in w.trees.near.get(tile+Vector2i(dx,dz),[]):
				var stem=item[0]
				if Vector2(p.x-stem.x,p.z-stem.z).length_squared()>61.:continue
				y=maxf(y,stem.y+item[1]*(1.2 if item[2] else 20.7))
	if absf(p.z+1420.)<159. and absf(p.x)<595.:y=maxf(y,136.)
	if absf(p.x-648.)<60. and absf(p.z+1560.)<60.:y=maxf(y,120.)
	if maxf(absf(p.x),absf(p.z))<250.:y=maxf(y,105.)
	return y

func _soar(b:Bird,dt:float):
	thermal_age+=dt
	var t=thermal_age
	var radius=thermal_radius+6.2*sin(t*.138+b.phase_seed)
	var angle=b.phase_seed+t*.316+.19*sin(t*.21)
	var radial=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var point=thermal_center+radial*radius
	var forward=Vector3.FORWARD.rotated(Vector3.UP,angle)
	var turn=sin(t*.204+b.phase_seed)
	var target=thermal_base+turn*16.+sin(t*.371)*4.
	if clock-last_alarm<5.:target+=14.
	thermal_y=move_toward(thermal_y,maxf(target,thermal_floor),dt*6.3)
	b.spot=Vector3(point.x,thermal_y+.36*sin(t*1.32),point.z)
	b.pitch=clampf((target-thermal_y)*.032,-.19,.22)
	b.bank=.28+.091*sin(t*.74)
	b.yaw=_heading(forward)
	b.strength=.049+.59*smoothstep(.68,.96,sin(t*.749))
	b.phase+=dt*TAU*2.27
	_pose(b,dt,.29-.11*turn,.13+.42*sin(t*.912),0.)

func startle(p:Vector3):
	last_alarm=clock
	alarm_at=p
	for b in birds:
		if b.spot.distance_squared_to(p)<132.*132.:_spook(b,true)

func _sound(id:String,db:float,at:Vector3,rate:float=1.):
	if w.g.has_method("sound") and w.g.audio.has(id):
		w.g.sound(id,db,rate*song_rng.randf_range(.934,1.069),at)

func _song(p:Vector3):
	if next_song>clock:return
	next_song=clock+.86
	var candidates=[]
	for b in birds:
		if b.state not in [REST,ALERT,SOAR] or b.feeding>=0. or b.sang+14.>clock:continue
		var distance_squared=p.distance_squared_to(b.spot)
		if distance_squared<(49.*49. if b.kind==Body.EAGLE else 34.*34.):
			candidates.append(b)
	if candidates.is_empty():return
	var caller=candidates[song_rng.randi()%candidates.size()]
	var db=[-1.5,-8.,-8.,-7.,-9.][caller.kind]
	_sound(CALLS[caller.kind],db,caller.spot)
	caller.sang=clock
	next_song=clock+song_rng.randf_range(5.4,10.7)

func _spook(b:Bird,loud:bool):
	if b.state==LEAVE or b.state==GONE or b.state==SOAR or b.delay>=0.:return
	b.delay=rng.randf_range(.02,.37) if loud else rng.randf_range(.08,.32)
	b.feeding=-1.
	if b.state!=DIVE:b.state=ALERT

func _spring(b:Bird,p:Vector3):
	b.state=LEAVE
	b.age=0.
	b.entry=b.spot
	b.start_y=b.spot.y
	# A wader can have walked several metres from its anchor. Project its
	# actual launch point to the nearest reach before steering downstream.
	var reach=roundi(b.index)
	var closest=INF
	for j in range(reach-10,reach+11):
		var center=river.station(j)
		var bank=Vector3(-river.spine[j*8+5],0.,river.spine[j*8+4])
		var offset=(b.spot-center).dot(bank)
		var residual=Vector2(b.spot.x-center.x-bank.x*offset,b.spot.z-center.z-bank.z*offset)
		var score=residual.length_squared()+.0001*absf(j-reach)
		if score<closest:
			b.index=j
			b.takeoff_lane=offset
			closest=score
	b.speed=1.72
	b.delay=-1.
	b.phase=.32
	b.sweep_in=0.
	b.climb=1.92 if b.kind==Body.FISHER else 4.43
	b.direction=1. if _flow(b.index).dot(b.spot-p)>0. else -1.
	# Follow the river away from the bridge until clear of the trestle.
	if absf(b.index-1588.)<137.:
		b.direction=signf(b.index-1588.)
	elif _channel(b.index-120.,0.).y-b.spot.y>10.:
		# A launch immediately below either high fall turns downstream.
		b.direction=1.
	b.cycle=rng.randf_range(-.43,.43)
	if clock>next_wings and b.spot.distance_squared_to(p)<29.*29.:
		var rate=1.36 if b.kind==Body.FISHER else (1.08 if b.model.duck else .91)
		_sound("bird_wing",-8.,b.spot,rate)
		next_wings=clock+1.31
	_ripple(b,.57)

func _ripple(b:Bird,power:float,at:Vector3=Vector3.INF):
	if next_ripple>clock or b.last_wake+.69>clock:return
	if b.spot.distance_squared_to(w.g.player.position)>34.*34.:return
	var point=at if at.is_finite() else b.spot
	if b.kind==Body.FISHER and not at.is_finite():return
	river.wake(point,power)
	if power>.51 and next_dip_sound<clock:
		_sound("creek"+str(song_rng.randi()%4),-14.,point,.86)
		next_dip_sound=clock+1.16
	next_ripple=clock+.41
	b.last_wake=clock

# Fingerlings use the same trout art and articulated skin as river shoals.
func _catch(b:Bird):
	if not w.get("fish") or b.spot.distance_squared_to(w.g.cam.global_position)>42.*42.:return
	if b.meals>0 and sin(b.time*2.49+b.phase_seed)>.46:return
	if not b.micro:
		b.micro=w.fish.art.model[2].duplicate()
		b.micro.name="Fingerling"
		b.micro.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.micro.material_override=w.fish.art.tint[2]
		b.rig.add_child(b.micro)
	b.micro.visible=true
	b.catch_age=0.
	b.meals+=1

func _swallow(b:Bird):
	var is_king=b.kind==Body.FISHER
	var skull=b.rig.get_bone_global_pose(Body.SKULL)
	var age=b.catch_age
	var carry=2.19 if is_king else 1.39
	var orient=smoothstep(carry-.37,carry,age)
	var swallow=smoothstep(carry,carry+.37,age)
	var gape=(.243 if is_king else .143)*(1.-swallow)
	var reach=(.457 if is_king else .362)*(1.-swallow)
	var twist=1.42-.12*cos(age*4.7)
	var turn=lerpf(twist,PI,orient)
	var lean=.091*sin(age*17.)-.12*(1.-orient)
	var grip=Vector3(.0,-b.model.head*.193-gape*reach*.53,-reach)
	var attitude=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,lean)*Basis(Vector3.FORWARD,.22*sin(age*8.1))
	var scale=(.103 if is_king else .231)/b.model.unit
	scale*=1.-smoothstep(.22,1.,swallow)
	b.rig.set_bone_pose(Body.MANDIBLE,Transform3D(skull.basis*Basis(Vector3.RIGHT,-gape),skull.origin))
	b.micro.transform=skull*Transform3D(attitude.scaled_local(Vector3.ONE*scale),grip)

func _pose(b:Bird,dt:float,dip:float,turn:float,walk:float):
	var heading=Basis(Vector3.UP,b.yaw)*Basis(Vector3.RIGHT,b.pitch)*Basis(Vector3.BACK,b.bank)
	b.rig.transform=Transform3D(heading.scaled_local(Vector3.ONE*b.model.unit),b.spot)
	var cam=w.g.cam
	var dist_sq=b.spot.distance_squared_to(cam.global_position)
	if b.catch_age>=0.:
		b.catch_age+=dt
		var carry=2.19 if b.kind==Body.FISHER else 1.39
		var tip=smoothstep(carry-.37,carry,b.catch_age)*(1.-smoothstep(carry+.15,carry+.49,b.catch_age))
		dip=lerpf(dip,-.266,tip)
		turn*=1.-tip
		if b.catch_age>=carry+.38:
			b.micro.visible=false
			b.catch_age=-1.
	b.step_time-=dt
	if b.posed and b.step_time>0. and dist_sq>24.*24.:return
	b.posed=true
	b.step_time=.047 if dist_sq>52.*52. else .026
	var center=Pose.pose(b.rig,b.model,b.time,b.spread,b.phase,b.strength,dip,turn,walk)
	b.head=b.spot+heading*center
	if b.catch_age>=0.:_swallow(b)

func _launch(b:Bird,dt:float):
	var t=b.age
	var duck=b.model.duck
	var king=b.kind==Body.FISHER
	var beat=9.4 if king else (6.36 if duck else 2.56)
	b.phase+=dt*beat*TAU
	b.spread=clampf(t*(5.6 if duck else 4.4),.0,1.)
	b.strength=1.-.68*smoothstep(2.7,4.8,t)
	b.speed=move_toward(b.speed,13.4 if not king else 10.2,dt*10.7)
	var lift=maxf(0.,t-(.42 if duck else .037))
	if t<3.6:
		b.index+=b.speed*dt*2.*b.direction
		var f=smoothstep(.0,1.54,t)
		var lane=lerpf(b.takeoff_lane,b.lane*1.42+b.cycle,f)
		var path=_channel(b.index,lane)
		var d=_flow(b.index)*b.direction
		b.yaw=lerp_angle(b.yaw,_heading(d),minf(1.,dt*6.))
		var gain=lift*(4.43 if not king else 1.92)
		var y=clampf(path.y+(.11 if duck else .27),b.start_y,b.start_y+minf(t*.94,2.43))+gain
		var target=Vector3(path.x,y,path.z)
		b.spot=b.entry.lerp(target,smoothstep(0.,.24,t))
		b.pitch=(.26 if duck else .194)*smoothstep(.0,.39,t)
		if duck and t<.49:_ripple(b,.62)
	else:
		b.bank=lerpf(b.bank,b.cycle,dt*1.31)
		b.yaw+=b.bank*dt*.68
		var direction=Vector3.FORWARD.rotated(Vector3.UP,b.yaw)
		var goal=b.spot+direction*b.speed*dt
		b.sweep_in-=dt
		if b.sweep_in<=0.:
			b.sweep_in=.078*b.gap
			b.flight_floor=_ceiling(goal)+2.1
			for lead in [.81,1.57,2.32]:
				var ahead=direction.rotated(Vector3.UP,b.bank*lead*.34)
				var probe=goal+ahead*b.speed*lead
				b.flight_floor=maxf(b.flight_floor,_ceiling(probe)+4.7)
		var target_rate=clampf((b.flight_floor-goal.y)*1.31,2.4,10.2)
		b.climb=move_toward(b.climb,target_rate,dt*22.)
		for other in birds:
			if b==other or other.state!=LEAVE:continue
			var sep=goal-other.spot
			if sep.length_squared()<2.16 and sep.y>=0.:b.climb=maxf(b.climb,5.7)
		b.spot=goal+Vector3.UP*dt*b.climb
		b.pitch=lerpf(b.pitch,.05+.024*b.climb,dt*3.)
		if t>16.:
			b.state=GONE
			b.rig.visible=false
			b.age=0.
			return
	b.spot.y+=sin(b.phase)*.004
	_pose(b,dt,0.,.0,.0)


func _swim(b:Bird,dt:float,dip:float):
	# A drake and a hen paddle on different arcs in the same lee. The
	# centreline and measured bed keep them in water as the bank turns.
	var t=b.time
	var phase=t*.393+b.phase_seed
	var index=b.home_index+2.6*sin(phase)
	var lane=b.offset+.89*sin(phase*.67)+.32*cos(phase*1.52)
	var p=_channel(index,lane)
	var info=land.stream_sample(p.x,p.z)
	if info.y-land.height(p.x,p.z)<.278:
		lane*=.69
		p=_channel(index,lane)
		info=land.stream_sample(p.x,p.z)
	var dx=p.x-b.spot.x
	var dz=p.z-b.spot.z
	if dx*dx+dz*dz>1.e-8:
		b.yaw=lerp_angle(b.yaw,_heading(Vector3(dx,0,dz)),minf(1.,dt*2.75))
	b.index=index
	var y=info.y+.038+.008*sin(t*3.7)+.006*sin(t*7.39)
	b.spot=Vector3(p.x,y,p.z)
	b.pitch=-.213*dip+.036*sin(t*1.88)
	b.bank=.023*cos(t*3.17)
	if b.age>1. and clock-b.last_wake>.69+.43*b.gap:
		_ripple(b,.29)
	if dip>.44:_ripple(b,.32,p+Vector3.FORWARD.rotated(Vector3.UP,b.yaw)*.32)

func _wade(b:Bird,dt:float,dip:float)->float:
	var t=b.time
	var walk=smoothstep(.39,.82,sin(t*.511))*(1.-dip)
	var advance=sin(t*.803)*.22*walk
	var p=b.roost+_flow(b.index)*advance
	var floor_y=land.height(p.x,p.z)
	var depth=land.stream_sample(p.x,p.z).y-floor_y
	if depth<.013 or depth>.29:
		p=b.roost
		floor_y=land.height(p.x,p.z)
		walk=.0
	var y=floor_y+b.model.unit*(Pose.STAND[b.kind]-.113*dip)
	b.spot=Vector3(p.x,y,p.z)
	b.yaw=lerp_angle(b.yaw,_heading(b.facing)+.21*sin(t*.39),dt*1.7)
	if dip>.81:
		var bill=p+Vector3.FORWARD.rotated(Vector3.UP,b.yaw)*.75
		_ripple(b,.67,bill)
	elif walk>.66 and clock-b.last_wake>1.12:_ripple(b,.25)
	return walk

func _rest(b:Bird,p:Vector3,dt:float):
	b.spread=0.
	b.strength=0.
	b.age+=dt
	var distance=b.spot.distance_to(p)
	var alert=distance<13.*b.gap
	var from_player=b.spot-p
	var running=0.
	if w.g.player is CharacterBody3D:
		running=clampf(w.g.player.velocity.length()*.32,0.,4.7)
	var tolerance=2.64 if b.kind==Body.FISHER else (4.86 if b.model.duck else 6.17)
	if w.binoculars and running<.22:tolerance*=.8
	if not alert or running>.32:b.watch=2.3
	else:b.watch-=dt
	alert=alert and (b.watch>.0 or distance<tolerance+.77)
	if distance<tolerance*b.gap+running or last_alarm>clock-2.4 and b.spot.distance_to(alarm_at)<132.:
		_spook(b,false)
	if b.delay<0.:
		if alert and b.state==REST and b.feeding<0.:b.state=ALERT
		elif not alert and b.state==ALERT:b.state=REST
	b.next_dip-=dt
	if b.next_dip<=0. and b.feeding<0. and b.state==REST:
		if b.kind==Body.FISHER:
			var mark=b.roost+b.facing*rng.randf_range(1.95,2.67)
			var level=land.stream_sample(mark.x,mark.z)
			if level.x<-.6 and level.y>land.height(mark.x,mark.z)+.21:
				b.age=0.
				b.state=DIVE
				b.entry=Vector3(mark.x,level.y+.017,mark.z)
				b.next_dip=rng.randf_range(9.3,19.1)
				return
			b.next_dip=3.
		else:
			b.feeding=.0
			b.next_dip=rng.randf_range(4.4,9.83)
	var dip=0.
	if b.feeding>=0.:
		if b.kind==Body.HERON and b.feeding<.714 and b.feeding+dt>=.714:_catch(b)
		b.feeding+=dt
		var u=b.feeding
		if b.model.duck:dip=smoothstep(.01,.43,u)*(1.-smoothstep(.81,1.37,u))
		else:dip=smoothstep(.36,.61,u)*(1.-smoothstep(.77,1.17,u))
		if u>1.44:b.feeding=-1.
	var walk=0.
	if b.model.duck:
		_swim(b,dt,dip)
	elif b.kind==Body.HERON:
		walk=_wade(b,dt,dip)
	else:
		b.spot=b.roost+Vector3.UP*Pose.STAND[b.kind]*b.model.unit
		b.yaw=_heading(b.facing)+.067*sin(b.time*1.91)
		dip=.19+.23*sin(b.time*1.6)
	var turn=.52*sin(b.time*1.41)+.219*cos(b.time*3.73)
	if alert:turn=clampf(angle_difference(b.yaw,_heading(-from_player)),-1.24,1.24)
	_pose(b,dt,dip,turn*(1.-dip),walk)

func _dive(b:Bird,dt:float):
	var a=b.roost+Vector3.UP*Pose.STAND[b.kind]*b.model.unit
	var f=b.facing
	var bank=Vector3.UP.cross(f)
	var t=b.age
	var pos=b.spot
	b.phase+=dt*TAU*11.7
	b.strength=.85
	if t<.26:
		var d=t/.26
		pos=a+f*.24*d+Vector3.UP*.184*sin(.5*PI*d)
		b.spread=smoothstep(0.,.18,t)
		b.pitch=lerpf(.28,-.32,d)
	elif t<.68:
		var d=(t-.26)/.42
		pos=(a+f*.24+Vector3.UP*.184).bezier_interpolate(a+f*1.01+Vector3.UP*.09,b.entry-f*.23+Vector3.UP*.69,b.entry,d)
		b.spread=1.-.78*smoothstep(.0,.88,d)
		b.pitch=lerpf(-.32,-1.03,d)
	elif t<.91:
		var d=(t-.68)/.23
		if t-dt<.68:_catch(b)
		_ripple(b,.77,b.entry)
		pos=b.entry+f*(.36*sin(d*1.94))+Vector3.UP*d*.47+bank*.154*d
		b.pitch=lerpf(-1.03,.76,smoothstep(.0,.81,d))
		b.spread=.22+.78*d
	else:
		var d=clampf((t-.91)/1.21,.0,1.)
		var lift=b.entry+f*.336+Vector3.UP*.47+bank*.154
		pos=lift.bezier_interpolate(lift+bank*.86+Vector3.UP*.94,a-f*.32+Vector3.UP*.38,a,d)
		b.pitch=lerpf(.76,-.19,smoothstep(.0,.74,d))
		b.spread=1.-smoothstep(.82,1.,d)
		if d>=1.:
			b.state=REST
			b.age=0.
			b.pitch=0.
	var delta=pos-b.spot
	if delta.length_squared()>.000001:
		var facing=b.facing if t>1.84 else delta
		b.yaw=lerp_angle(b.yaw,_heading(facing),minf(1.,dt*14.))
	b.bank=.61*sin(t*4.)*b.spread
	b.spot=pos
	_pose(b,dt,.0,.0,.0)

func step(dt:float):
	clock+=dt
	var p=w.g.player.position
	scan-=dt
	if scan<=0. or last_watch.distance_squared_to(p)>48.*48.:
		scan=.47
		_watch(p)
		last_watch=p
	_song(p)
	for b in birds:
		b.time+=dt*b.gap
		if b.delay>=0.:
			b.delay-=dt
			if b.delay<=0.:_spring(b,p)
		match b.state:
			REST,ALERT:
				_rest(b,p,dt)
			DIVE:
				b.age+=dt
				if b.spot.distance_to(p)<2.4:_spook(b,false)
				_dive(b,dt)
			LEAVE:
				b.age+=dt
				_launch(b,dt)
			GONE:
				b.age+=dt
				if b.age>37.*b.gap and b.roost.distance_to(p)>19. and w.g.cam.is_position_behind(b.roost):
					b.state=REST
					b.rig.visible=true
					b.index=b.home_index
					b.spot=b.roost+Vector3.UP*Pose.STAND[b.kind]*b.model.unit
					b.yaw=_heading(b.facing)
					b.pitch=0.
					b.bank=0.
					b.age=0.
					b.posed=false
			SOAR:_soar(b,dt)

func observed(camera:Camera3D)->String:
	observed_distance=0.
	var eye=camera.global_position
	var forward=-camera.global_basis.z
	var hit_name=""
	var best=INF
	var margin=tan(deg_to_rad(camera.fov)*.5)*.012
	for b in birds:
		if b.state==GONE or not b.posed or not b.rig.is_visible_in_tree():continue
		var away=eye.distance_to(b.spot)
		var reach=161. if b.kind==Body.EAGLE else (25. if b.kind==Body.FISHER else 81.)
		if away>reach:continue
		var focus=b.model.unit
		var center=b.spot-eye
		if center.dot(forward)<-.1:continue
		var edge=focus*(2.49 if b.spread>.21 else 1.99)+margin*away
		if (center-forward*center.dot(forward)).length_squared()>edge*edge:continue
		var points=[b.spot,b.head,b.spot.lerp(b.head,.51)]
		if b.spread>.21:
			for wing in [Body.PORT,Body.STARBOARD]:
				var joint=b.rig.global_transform*b.rig.get_bone_global_pose(wing+3)
				var hand=joint.origin
				var tip=joint*Vector3((-1. if wing==Body.PORT else 1.)*b.model.span*.273,0.,.088)
				points.append(b.spot.lerp(hand,.51))
				points.append(hand)
				points.append(tip)
		for target in points:
			var delta=target-eye
			var at=delta.dot(forward)
			if at<=0.:continue
			var radius=focus*(.42 if target==b.spot else .23)
			var score=(delta-forward*at).length()/(radius+margin*at)
			if score>=1. or score>=best:continue
			if w.g.has_method("ray") and w.g.ray(eye,delta.normalized(),maxf(.0,delta.length()-.065)):continue
			best=score
			observed_distance=delta.length()
			hit_name=NAMES[b.kind]
	if hit_name.is_empty() and w.get("east"):
		var white=w.east.fields.observed(camera)
		if not white.is_empty():
			observed_distance=w.east.fields.observed_distance
			return white
	return hit_name
