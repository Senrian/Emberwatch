extends RefCounted
# Only the nearest bus gets the two articulated walk cycles. A traveller
# boarding through the front doors stays aboard for the entire segment
# and leaves through the middle doors at the next stop.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Service=preload("res://scripts/east29_traffic_service.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SUITS=[1,2,3,5]
# World metres in an unscaled bus frame. W is elapsed time since arrival.
const ABOARD=[
	Vector4(3.264,.0,-2.984,.0),
	Vector4(3.264,.0,-2.984,.64),
	Vector4(2.026,.0,-3.823,1.716),
	Vector4(1.526,.0,-3.914,2.071),
	Vector4(1.156,.353,-3.914,2.429),
	Vector4(.611,.353,-3.828,2.877),
	Vector4(.475,.353,-3.657,3.086),
	Vector4(.475,.353,-3.657,3.675),
	Vector4(.123,.353,-3.526,3.961),
	Vector4(.11,.353,-2.975,4.336),
	Vector4(.264,.353,-2.161,4.919),
	Vector4(.207,.353,-.868,5.864),
	Vector4(.234,.353,-.161,6.393)]
const EXIT=[
	Vector4(.234,.353,-.161,.0),
	Vector4(.234,.353,-.161,.618),
	Vector4(.311,.353,.581,1.219),
	Vector4(.498,.506,.875,1.528),
	Vector4(1.109,.506,.976,2.046),
	Vector4(1.383,.335,1.006,2.35),
	Vector4(1.716,.0,1.032,2.641),
	Vector4(2.53,.0,1.184,3.283),
	Vector4(2.842,.0,1.863,3.814),
	Vector4(2.996,.0,4.633,5.894),
	Vector4(3.274,.0,5.764,6.72)]
var w
var g
var parent
var actors=[]
var serial=-999
var swapped=-1
var accepted=false
var detached=-1
var seconds=.0
var tangent=Z
var paused=false
var anchor=Transform3D.IDENTITY
var station=-1
var approach=false
var offset=.0

func _init(world,mount):
	w=world
	g=w.g
	parent=mount

func _traveller(index):
	var suit=SUITS[index%SUITS.size()]
	var skin=w.relay.tailor.CAST[suit][1]
	var key="~"+w.relay.LEADS[skin]
	var node=w.places.k.model(key,Vector3.ZERO,.0,Vector3.ONE*(.968 if skin in [1,3] else .955),61.,parent)
	w.relay.tailor.uniform(node,suit,1)
	var anim=node.find_child("AnimationPlayer",true,false)
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	anim.get_animation("route/Walk").loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	anim.advance(fposmod(index*.315,.793))
	var surfaces=node.find_children("*","MeshInstance3D",true,false)
	node.visible=false
	return {"node":node,"anim":anim,"speed":node.get_meta("stride",1.14),"walk":false,"surfaces":surfaces,"opacity":1.}

func set_paused(value):
	paused=value
	for actor in actors:
		if not actor.node.visible:continue
		actor.anim.active=not value

func _opacity(a,opacity):
	if is_equal_approx(a.opacity,opacity):return
	for n in a.surfaces:n.transparency=1.-opacity
	a.opacity=opacity

func _off(actor):
	if actor.node.visible:
		actor.anim.active=false
		actor.node.visible=false

func hide():
	if serial<0:return
	for actor in actors:_off(actor)
	serial=-999
	station=-1
	accepted=false
	detached=-1
	swapped=-1
	approach=false

func at(keys,t):
	for j in range(1,keys.size()):
		var b=keys[j]
		if t>b.w:continue
		var a=keys[j-1]
		var u=clampf((t-a.w)/(b.w-a.w),.0,1.)
		var p=a.lerp(b,u)
		return _platform_point(p)
	var p=keys[-1]
	return _platform_point(p)

func _platform_point(p):
	var factor=clampf((p.x-1.526)/(3.264-1.526),.0,1.)
	return Vector3(p.x+factor*offset,p.y,p.z)

func _pose(a,p,f,pace,dt,opacity=1.):
	var node=a.node
	var enabled=node.visible
	if not enabled:
		node.visible=true
		a.anim.active=not paused
	_opacity(a,opacity)
	node.position=p
	var yaw=atan2(f.x,f.z)
	node.rotation.y=rotate_toward(node.rotation.y,yaw,dt*5.763) if enabled else yaw
	var walk=pace>.25
	if walk!=a.walk:
		a.walk=walk
		a.anim.play("route/Walk" if walk else "Idle",.152)
	a.anim.speed_scale=clampf(pace/a.speed,.633,1.471) if walk else .937

func _follow(actor,keys,t,frame,dt,forward):
	var local=at(keys,t)
	var future=at(keys,t+.187)
	var velocity=(future-local)/.187
	var facing=velocity.normalized() if velocity.length_squared()>.036 else forward
	var p=frame*local
	if local.x>1.537:p.y=w.height(p.x,p.z)+.014
	var axis=(frame.basis*facing).normalized()
	_pose(actor,p,axis,velocity.length(),dt)

func _forecourt(v):
	var i=v.station
	var f=v.path.stops[i].f if v.corridor else Stops.direction(i)
	var post=v.path.stops[i].p if v.corridor else Stops.POINTS[i]
	var right=Vector2(-f.y,f.x)
	var gap=v.path.stops[i].gap if v.corridor else 3.35
	var p=post-f*3.914-right*gap
	offset=.0
	if v.corridor:
		# Coach routes have three different lane widths. Waiting to the
		# road side of the bench leaves the post and seat edges clear.
		var sample={"s":v.path.platforms[i],"axle":v.axle}
		v.path.sample(sample)
		p=sample.p
		f=sample.f
		offset=(gap-.421)/Service.SCALE.x-3.264
	var yaw=atan2(-f.x,-f.y)
	var basis=Basis(UP,yaw)
	if v.corridor:basis=basis.scaled_local(Service.SCALE)
	return Transform3D(basis,Vector3(p.x,w.height(p.x,p.y)+.035,p.y))

func _trail(a,dt):
	seconds+=dt
	if seconds>6.3:
		_off(a)
		detached=-1
		return
	var p=a.node.position+tangent*dt*1.33
	p.y=w.height(p.x,p.z)+.014
	_pose(a,p,tangent,1.33,dt,1.-smoothstep(5.12,6.21,seconds))

func step(dt,v,rig):
	if paused:return
	if not v:
		hide()
		return
	if actors.is_empty():
		var index=posmod(v.serial,2)
		actors.append(_traveller(index*2))
		actors.append(_traveller(index*2+1))
	if serial!=v.serial:
		hide()
		serial=v.serial
	var frame=rig.root.transform
	var boarding=v.station%2
	var leaving=1-boarding
	var change=station!=v.station
	if change:
		if swapped>=0 and v.wait<=.0:
			detached=boarding
			seconds=.0
			tangent=frame.basis.z.normalized()
		station=v.station
		accepted=false
		swapped=-1
		approach=false
		anchor=_forecourt(v)
	if v.wait>.0:
		detached=-1
		var t=Flow.HOLD-v.wait
		_follow(actors[boarding],ABOARD,t,frame,dt,Z if t>2.4 else -X)
		_follow(actors[leaving],EXIT,t,frame,dt,Vector3(.711,.0,.73))
		if not accepted and t>3.261 and t<3.777:
			g.sound("ping",-22,1.39,actors[boarding].node.position+UP*1.203)
			accepted=true
		swapped=v.station
		return
	var stand=at(ABOARD,Flow.HOLD)
	var look=Vector3(.517,.0,.867).rotated(UP,.16*sin(g.clock_s*.727))
	_pose(actors[leaving],frame*stand,frame.basis*look,.0,dt)
	if detached==boarding:
		_trail(actors[boarding],dt)
		return
	var distance=fposmod(v.path.platforms[v.station]-v.s,v.path.length)
	if distance>58. or anchor.origin.distance_squared_to(g.player.position)>58.*58.:
		_off(actors[boarding])
		return
	var placement=at(ABOARD,.0)
	var p=anchor*placement
	p.y=w.height(p.x,p.z)+.014
	var facing=(frame.origin-p).normalized()
	_pose(actors[boarding],p,facing,.0,dt)
