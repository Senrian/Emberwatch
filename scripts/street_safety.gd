extends RefCounted
# Registers only residents currently streamed in. Enemies remember an
# encounter ID rather than a pooled model, which can change owners on travel.
var w
var g
var actors={}
var sequence=0
var alert_at=-10.
var rewards={}

func _init(world):
	w=world
	g=w.g

func enroll(r,home,label):
	sequence+=1
	actors[sequence]=r
	r.safety={"id":sequence,"home":home,"label":label,"fear":.0,"grace":.0,"hurt":0,"down":.0,
		"scan":.07*fposmod(sequence*.31,1.),"avoid":Vector3.ZERO,"trail":[],"goal":Vector3.ZERO,
		"heading":Vector3.ZERO,"steer":.0,"returning":false,"evac":false,"flee":false}

func remove(r):
	if not r.has("safety"):return
	actors.erase(r.safety.id)
	r.node.rotation.x=.0
	r.node.rotation.z=.0
	r.anim.speed_scale=1.
	r.safety.trail.clear()
	r.erase("safety")

func busy(r):
	return r.has("safety") and (r.safety.flee or r.safety.down>0.)

func clear(a,b):
	var dif=b-a
	var d=dif.length()
	return d<.21 or g.ray(a+Vector3.UP*1.11,dif/d,maxf(.1,d-.15)).is_empty()

func available(id):
	if not actors.has(id):return false
	var r=actors[id]
	return r.node.visible and r.anim.active and r.safety.down<=0. and r.safety.grace<=0.

func choose(z,d,dist,loud):
	# Never redirect a blow that is already committed. An interrupted
	# strike, a player hit, or a distraction changes the next decision.
	if z.wind>0.:return z.civil
	z.rethink-=d
	z.focus_time=maxf(.0,z.focus_time-d)
	if actors.is_empty() or z.bait or z.focus_time>0. or loud or dist<2.15:
		if z.civil>=0:z.check=.0
		z.civil=-1
		return -1
	if z.rethink>0. and available(z.civil):return z.civil
	if z.rethink>0. and z.civil<0:return -1
	z.rethink=.17+.07*absf(sin(z.phase))
	var best=minf(17.,dist*.91 if z.alert else 17.)
	var pick=-1
	for id in actors:
		if not available(id):continue
		var q=actors[id].node.position
		var dif=q-z.pos
		if absf(dif.y)>1.46 or dif.length_squared()>361.:continue
		var reach=dif.length()-(1.45 if z.civil==id else .0)
		if reach<best and clear(z.pos,q):
			best=reach
			pick=id
	if z.civil!=pick:z.check=.0
	z.civil=pick
	if pick>=0:
		z.alert=true
		panic(actors[pick],z.pos)
	return pick

func panic(r,from):
	var s=r.safety
	if not s.flee:
		s.flee=true
		s.trail=[r.node.position]
		if r.node.position.distance_squared_to(g.player.position)<25.*25. and g.clock_s-alert_at>9.:
			alert_at=g.clock_s
			g.notice(s.label+"在躲避感染者    /    开火吸引敌人，爆头能打断扑击",2.6)
	s.fear=3.8
	s.returning=false
	s.avoid=from
	s.steer=.0

func wound(id,source,kind):
	if not available(id):return
	var r=actors[id]
	var s=r.safety
	panic(r,source)
	s.hurt+=2 if kind==2 else 1
	s.grace=1.36
	g.sound("hit",-9.,.93,r.node.position)
	if s.hurt<2:return
	s.down=28.
	s.hurt=2
	r.walking=false
	r.anim.play("Idle",.06)
	r.anim.speed_scale=.24
	g.notice(s.label+"倒地了    /    靠近后按 E 救助",3.2)

func rise(r):
	var s=r.safety
	s.hurt=0
	s.down=.0
	s.grace=4.5
	s.steer=.0
	r.node.rotation.x=.0
	r.anim.speed_scale=1.
	r.anim.play("Idle",.12)

func aid():
	if w.riding() or w.in_battle():return false
	var p=g.player.position
	for r in actors.values():
		if r.safety.down<=0. or p.distance_squared_to(r.node.position)>2.6*2.6 or not clear(p,r.node.position):continue
		rise(r)
		var reward=rewards.get(r.safety.home,-1)!=w.night_count
		if reward:
			rewards[r.safety.home]=w.night_count
			g.points(25)
		g.notice(r.safety.label+"重新站了起来    ·    帮忙引开追兵"+("    +25 XP" if reward else ""),2.7)
		g.sound("ping",-8.,.83)
		return true
	return false

func nearest(p):
	var source=null
	var best=19.*19.
	for z in g.swarm.live:
		if not z.get("field",false) or z.get("perimeter",false) or z.hp<=0.:continue
		var diff=z.pos-p
		if absf(diff.y)>1.91:continue
		var d=diff.length_squared()
		if d<best and (d<9.*9. or z.alert) and clear(p,z.pos):
			source=z.pos
			best=d
	return source

func run(r,dir,speed,dt):
	var yaw=atan2(dir.x,dir.z)
	r.node.rotation.y=rotate_toward(r.node.rotation.y,yaw,dt*12.3)
	if not r.walking or r.anim.current_animation!="route/Walk":
		r.walking=true
		r.anim.play("route/Walk",.14)
	r.anim.speed_scale=minf(2.34,speed/r.node.get_meta("stride",1.14))
	var step=dir*dt*speed
	r.node.position+=step
	if not r.safety.returning:
		var trail=r.safety.trail
		if trail.is_empty() or trail.back().distance_squared_to(r.node.position)>.75*.75:trail.append(r.node.position)
		if trail.size()>90:trail.pop_front()

func evade(r,d):
	var s=r.safety
	var pos=r.node.position
	s.steer-=d
	if s.steer<=0.:
		s.steer=.18
		var forward=s.goal-pos if s.evac else pos-s.avoid
		forward.y=.0
		if forward.length_squared()<.01:forward=Vector3.FORWARD
		forward=forward.normalized()
		s.heading=Vector3.ZERO
		for angle in [.0,.57,-.57,1.17,-1.17,1.72,-1.72]:
			var dir=forward.rotated(Vector3.UP,angle)
			var q=pos+dir*1.15
			if not clear(pos,q+dir*.36) or g.ray(pos+Vector3.UP*.36,dir,1.52):continue
			var floor_hit=g.ray(q+Vector3.UP*.72,Vector3.DOWN,1.44)
			var y=floor_hit.position.y if floor_hit else w.height(q.x,q.z)
			if absf(y-pos.y)>.41:continue
			q.y=y+.017
			s.heading=pos.direction_to(q)
			break
	if s.heading!=Vector3.ZERO:
		run(r,s.heading,2.23 if s.hurt>0 else 3.83,d)
	elif r.walking:
		r.walking=false
		r.anim.speed_scale=.83
		r.anim.play("Think",.13)

func tick(r,d):
	var s=r.safety
	if s.evac:
		if r.node.position.distance_squared_to(s.goal)<1.62:
			r.node.visible=false
			r.anim.active=false
		elif r.node.visible:evade(r,d)
		return true
	s.grace=maxf(.0,s.grace-d)
	s.fear=maxf(.0,s.fear-d)
	s.scan-=d
	if s.scan<=0.:
		s.scan=.17+fposmod(r.phase*.17,.087)
		if not g.swarm.live.is_empty():
			var source=nearest(r.node.position)
			if source!=null:panic(r,source)
	if not s.flee:return false
	if s.down>0.:
		s.down=maxf(.0,s.down-d)
		r.node.rotation.x=move_toward(r.node.rotation.x,-1.48,d*4.3)
		if s.down<=0.:
			if s.fear>0. or s.get("escort",false):s.down=2.
			else:rise(r)
		return true
	if s.fear>0.:
		evade(r,d)
		return true
	s.returning=true
	while not s.trail.is_empty() and s.trail.back().distance_squared_to(r.node.position)<.019:s.trail.pop_back()
	if not s.trail.is_empty():
		var offset=s.trail.back()-r.node.position
		var length=offset.length()
		run(r,offset/length,1.62,minf(d,length/1.62))
		return true
	s.flee=false
	s.hurt=0
	s.returning=false
	r.walking=false
	r.anim.speed_scale=1.
	r.anim.play("Idle",.19)
	return false

func evacuate(r,goal):
	if r.safety.down>0.:rise(r)
	r.safety.goal=goal
	r.safety.evac=true
	r.safety.flee=true
	r.safety.steer=.0

func draw(u):
	for r in actors.values():
		var s=r.safety
		if not s.flee or s.evac or not r.node.visible:continue
		var fallen=s.down>0.
		var p=r.node.position
		var dist=p.distance_to(g.player.position)
		if dist>30. or (not fallen and (s.returning or (dist>15. and not s.get("escort",false)))):continue
		p.y+=.75 if fallen else 2.13
		if g.cam.is_position_behind(p):continue
		var pt=g.cam.unproject_position(p)-u.origin
		if pt.y<120 or pt.y>715 or pt.x<143 or pt.x>1457:continue
		var tag="E  救助" if fallen and dist<=2.6 else ("需要帮助" if fallen else ("受伤撤离" if s.hurt else "避难中"))
		u.txt(s.label+"  ·  "+tag,pt.x,pt.y,16,u.RED if fallen else u.AMBER,u.cn,1,true)
