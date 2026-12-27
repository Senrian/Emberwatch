extends RefCounted

# Field encounters have their own perception, wind-up and recovery. Gate
# assaults, siege waves and the wildlife simulation keep their own rules.
const Pack=preload("res://scripts/pack.gd")
const Bounds=preload("res://scripts/range_limits.gd")
const RANGE=[1.62,1.8,2.26]
const TELL=[.46,.41,.86]
const DAMAGE=[18,14,39]
const INTERVAL=[1.05,1.21,1.68]
const NAMES=["游荡者","奔袭者","重型感染者"]
var w
var g
var safety
var escort
var decoy=Vector3.ZERO
var source=Vector3.ZERO
var flight=0.
var echo=0.
var cooldown=0.
var token
var remains=[]
var searching=null
var search_time=0.
var next_roar=0.
var field_wait=0.
var last_arrival=-1

func _init(world):
	w=world
	g=w.g
	safety=preload("res://scripts/street_safety.gd").new(world)
	escort=preload("res://scripts/east_escort.gd").new(self)
	token=g.k.part(w.root,Vector3.ZERO,Vector3(.035,.071,.035),g.k.uniform("c5974c",.83,.21),"pipe")
	token.visible=false
	token.cast_shadow=0

func clear_remains():
	for body in remains:
		if is_instance_valid(body.node):body.node.queue_free()
	remains.clear()
	searching=null
	search_time=0.

func reset():
	escort.stop()
	clear_remains()
	g.swarm.arrivals.clear()
	last_arrival=-1
	flight=0.
	echo=0.
	cooldown=0.
	field_wait=0.
	next_roar=0.
	token.visible=false

func lure():
	if w.indoor() or w.in_water or w.wayhouse.previewing or w.hollow.inside_now:
		g.notice("去户外空地投掷响饵")
		return
	if cooldown>0.:
		g.notice("再等 %d 秒就能投掷响饵"%ceili(cooldown))
		return
	source=g.cam.global_position-g.cam.global_basis.y*.16
	var dir=-g.cam.global_basis.z
	var hit=g.ray(source,dir,22.)
	var q=hit.position-dir*.17 if hit else source+dir*22.
	var floor_hit=g.ray(q,Vector3.DOWN,32.)
	if floor_hit:q=floor_hit.position
	else:q.y=w.height(q.x,q.z)
	if not Bounds.contains(q,1.) or q.distance_to(source)<2. or q.y< -7. or absf(q.y-source.y)>11. or q.y>w.height(q.x,q.z)+2.6:
		g.notice("瞄准前方空地，让响饵落在地面上")
		return
	decoy=q+Vector3.UP*.07
	cooldown=11.
	flight=.58
	token.position=source
	token.visible=true
	g.sound("click",-8,.83)

func distract():
	echo=6.5
	for z in g.swarm.live:
		if z.pos.distance_squared_to(decoy)>34.*34. or z.pos.distance_to(g.player.position)<5. or z.hit>0.:continue
		if z.alert and (z.type==2 or z.pos.distance_to(g.player.position)<10.):continue
		z.bait=true
		z.alert=false
		z.check=0.
		z.wind=0.
	g.sound("metal",-1,1.34,decoy)
	g.sparks(decoy,"e5bd71",3)

func step(d):
	escort.step(d)
	if not g.swarm.arrivals.is_empty():admit()
	if not remains.is_empty():scavenge(d)
	next_roar-=d
	cooldown=maxf(0.,cooldown-d)
	field_wait=maxf(0.,field_wait-d)
	if flight>0.:
		flight=maxf(0.,flight-d)
		var f=1.-flight/.58
		token.position=source.lerp(decoy,f)+Vector3.UP*3.3*f*(1.-f)
		token.rotation.z=f*22.
		if flight<=0.:distract()
	elif echo>0.:
		echo=maxf(0.,echo-d)
		if echo<=0.:token.visible=false
		elif floori(echo*1.25)!=floori((echo+d)*1.25):g.sound("metal",-12,1.57,decoy)

func can_spawn(q):
	if not Bounds.contains(q,3.) or q.y< -6.5 or maxf(absf(q.x),absf(q.z))<94.:return false
	if w.relay.safe(q,5.) or w.land.apron(q.x,q.z) or w.land.slope(q.x,q.z).y<.84 or w.ridge.zone(q.x,q.z):return false
	if (q.x>4096. or q.z>4096.) and (w.east.props.contains(q,.44) or not w.east.fields.pool_at(q).is_empty()):return false
	if w.hearth.protected(q,1.2) or w.wayhouse.inside(q) or w.hollow.zone(q):return false
	if maxf(w.rivers.wet_level(q),w.westalpine.wet_level(q))>q.y+.35:return false
	return g.ray(q+Vector3.UP*5.,Vector3.DOWN,4.5).is_empty()

func strength():
	return g.swarm.live.size()+g.swarm.arrivals.size()

func deploy(q,kind,alert):
	# Reserve validated positions, but instantiate at most one animated
	# skeleton per rendered frame, even during physics catch-up.
	g.swarm.arrivals.append({"pos":q,"kind":kind,"alert":alert})
	admit()

func admit():
	var frame=Engine.get_process_frames()
	if last_arrival==frame:return
	while not g.swarm.arrivals.is_empty():
		var next=g.swarm.arrivals.pop_front()
		var dist=g.player.position.distance_squared_to(next.pos)
		if dist<25. or dist>145.*145. or w.relay.safe(next.pos) or w.hearth.protected(next.pos):continue
		last_arrival=frame
		spawn(next.pos,next.kind,next.alert)
		return

func spawn(q,kind,alert):
	g.swarm.spawn(0,kind,10.,randf()*TAU)
	var z=g.swarm.live.back()
	z.pos=q
	z.node.position=q
	z.check=0.
	z.route=Vector3.ZERO
	z.alert=alert
	z.wind=0.
	z.bait=false
	z.flank=signf(sin(z.phase))
	z.field=true
	z.civil=-1
	z.rethink=.0
	z.focus_time=.0
	var band=preload("res://scripts/regional_threat.gd")
	var alert_level=band.level(w,q)
	z.hp*=[1.32,1.52,1.13][kind]*band.ARMOUR[alert_level]
	z.max=z.hp
	z.speed*= [1.36,1.32,1.39][kind]
	return z

func shout(z):
	if next_roar<=0.:
		next_roar=1.3
		g.sound("roar",-2,randf_range(.82,1.08),z.pos)
	for other in g.swarm.live:
		if other==z or not other.has("field") or z.pos.distance_squared_to(other.pos)>16.*16.:continue
		other.alert=true
		other.bait=false

func behind(z):
	# Positive local Z is the infected's forward direction (see walk).
	if not z.has("field") or not g.down(KEY_CTRL) or z.alert or z.hit>0. or z.wind>0.:return false
	var to_player=g.player.position-z.pos
	to_player.y=0.
	return z.node.basis.z.dot(to_player.normalized())<-.57

func ambush(z):
	if g.stamina<20. or not behind(z):return false
	if g.player.position.distance_squared_to(z.pos)>2.*2.:return false
	var aim=z.pos+Vector3.UP*z.height*.62-g.cam.global_position
	return -g.cam.global_basis.z.dot(aim.normalized())>.70 and not g.ray(g.cam.global_position,aim.normalized(),maxf(.01,aim.length()-.27))

func strike(z):
	g.stamina-=20.
	w.melee_cd=.96
	g.shot_time=.29
	g.arms.kick=1.77
	g.sound("break",-10,.81,z.pos)
	if z.type==2:
		z.stun=1.64
		g.swarm.hit(z,132.,false)
		if z.hp>0.:
			shout(z)
			g.notice("重型感染者失衡，吼声惊动了同伴！",2.)
			return
	else:g.swarm.hit(z,z.hp,false)
	g.notice("无声击倒   ·   按住 E 搜索物资",1.7)

func block(z):
	if z.get("wind",0.)>0.:
		z.wind=0.
		z.stun=1.54 if z.type!=2 else 1.05
		z.attack=z.stun+.15
		g.notice("打断扑击   ·   趁它失衡瞄准头部",1.1)
		g.sound("break",-9,.89,z.pos)
	else:z.stun=.45 if z.type!=2 else .14

func path(z,aim):
	z.check=randf_range(.12,.24)
	z.route=Vector3.ZERO
	for a in [0.,.82,-.82,1.61,-1.61,2.2]:
		var next=aim.rotated(Vector3.UP,a)
		var pt=z.pos+next*1.45
		var y=w.height(pt.x,pt.z)
		if not Bounds.contains(pt,1.) or w.relay.safe(pt,2.) or w.ridge.zone(pt.x,pt.z) or w.land.apron(pt.x,pt.z) or y< -8. or absf(y-z.pos.y)>1.36 or maxf(absf(pt.x),absf(pt.z))<83. or w.hearth.protected(pt,.55) or w.wayhouse.safe(pt) or w.hollow.zone(pt):continue
		if g.ray(z.pos+Vector3.UP*.83,next,1.72):continue
		z.route=next
		break

func walk(z,d,p):
	var delta=p-z.pos
	var dist=delta.length()
	if dist>145. or w.hearth.protected(z.pos) or w.relay.safe(z.pos):
		g.swarm.live.erase(z)
		z.node.queue_free()
		return
	if g.cheats[4]:
		if z.anim:z.anim.speed_scale=0.
		return
	if not z.has("field"):return
	var kind=z.type
	z.hit=maxf(0.,z.hit-d)
	z.stun=maxf(0.,z.stun-d)
	z.attack=maxf(0.,z.attack-d)
	var aim=Vector3(delta.x,0,delta.z).normalized()
	var loud=g.weapon!=6 and g.shot_time>0. and w.melee_cd<.21 and dist<54.
	var quiet_rear=dist<17. and behind(z)
	if z.bait and (echo<=0. or loud or (dist<4.6 and not quiet_rear) or z.hit>0.):z.bait=false
	if not z.alert and not z.bait:
		var hearing=16.-6.*w.weather.level
		if quiet_rear:hearing=.83
		elif g.down(KEY_CTRL):hearing*=.44
		elif g.down(KEY_SHIFT) and g.run>.45:hearing+=9.
		if dist<hearing or z.hit>0. or loud or (w.bike.active and dist<38.) or (w.wildlife.riding and dist<31.):
			z.alert=true
			z.check=0.
			shout(z)
	var pick=safety.choose(z,d,dist,loud)
	if pick>=0:
		if not safety.available(pick):
			z.civil=-1
			z.wind=.0
			z.stun=.42
			return
		p=safety.actors[pick].node.position
		delta=p-z.pos
		dist=delta.length()
		aim=Vector3(delta.x,0,delta.z).normalized()
	if z.anim:z.anim.speed_scale=.26 if z.stun>0. else [1.68,2.72,1.63][kind]
	var range_m=RANGE[kind]
	var close=dist<range_m and z.alert
	if close and z.wind<=0. and z.stun<=0. and z.attack<=0.:
		z.wind=TELL[kind]
		z.fang=aim
		z.node.rotation.y=atan2(aim.x,aim.z)
		if z.anim:
			z.anim.play("Zombie Attack",.1)
			z.hitting=true
		g.sound("roar",-10,.76 if kind==2 else 1.15,z.pos)
	z.mesh.rotation.x=-z.hit*1.38-.17*float(z.stun>0.)
	if z.wind>0.:
		z.wind=maxf(0.,z.wind-d)
		z.mesh.rotation.x=-.19*sin(PI*z.wind/TELL[kind])
		if z.wind<=0.:
			z.attack=INTERVAL[kind]
			# Commit to the initial direction. Sidesteps and a step back work.
			if dist<range_m+.16 and (z.fang.dot(aim)>.52 or dist<.45) and not w.flight.active and not w.relay.safe(p) and not w.hollow.inside_now and not w.wayhouse.safe(p) and not g.ray(z.pos+Vector3.UP,delta.normalized(),maxf(.1,dist-.27)):
				if pick>=0:safety.wound(pick,z.pos,kind)
				else:g.wound(DAMAGE[kind])
			else:z.stun=.49
		return
	if z.hitting and z.anim:
		z.anim.play("Zombie Shamble" if kind==0 else "Zombie Reach",.18)
		z.hitting=false
	if z.stun>0. or close:return
	var speed=z.speed
	if z.bait:
		aim=decoy-z.pos
		aim.y=0.
		if aim.length_squared()<1.7:
			if aim.length_squared()>.01:z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(aim.x,aim.z),minf(1.,d*6.))
			return
		aim=aim.normalized()
		speed=2.32
	elif not z.alert:
		aim=Vector3.FORWARD.rotated(Vector3.UP,z.phase+sin(g.clock_s*.22+z.pos.x*.02)*1.6)
		speed=.56
	elif kind==1:
		if dist>7.:aim=aim.rotated(Vector3.UP,z.flank*.38)
		elif dist>3.2:speed*=1.27
	z.check-=d
	if z.check<=0.:path(z,aim)
	if z.route.length_squared()<.1:return
	z.pos+=z.route*d*speed
	z.pos.y=w.height(z.pos.x,z.pos.z)
	z.node.position=z.pos
	z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(z.route.x,z.route.z),minf(1.,d*7.))

func fallen(z,head):
	# Only personally defeated field infected leave searchable equipment.
	# Limit the number of inactive skeletons kept around the player.
	if remains.size()>=7:
		var old=remains.pop_front()
		if old==searching:searching=null
		if is_instance_valid(old.node):old.node.queue_free()
	var item=[8,13,7][z.type] if not head else [4,6,12][z.type]
	var pos=z.pos-z.node.basis.z*z.height*.29+Vector3.UP*.19
	remains.append({"node":z.node,"point":pos,"life":39.,"item":item})

func focus():
	if remains.is_empty() or w.riding() or w.binoculars or w.rescue.close() or w.wayhouse.previewing:return null
	var here=g.cam.global_position
	var pick
	var best=3.
	for body in remains:
		if body.life>38.48:continue
		var delta=body.point-here
		var gap=delta.length()
		if gap>=best or -g.cam.global_basis.z.dot(delta.normalized())<.7:continue
		if g.ray(here,delta.normalized(),maxf(.1,gap-.44)):continue
		pick=body
		best=gap
	return pick

func search():
	var target=focus()
	if not target:return false
	searching=target
	search_time=0.
	return true

func scavenge(d):
	for i in range(remains.size()-1,-1,-1):
		var body=remains[i]
		body.life-=d
		if body.life<=0. or body.point.distance_squared_to(g.player.position)>115.*115.:
			if body==searching:searching=null
			if is_instance_valid(body.node):body.node.queue_free()
			remains.remove_at(i)
	if not searching:return
	if not g.down(KEY_E) or g.hurt>.42 or g.shot_time>0. or g.camp.packs.timer>0. or focus()!=searching:
		searching=null
		return
	search_time+=d
	if search_time<1.35:return
	var item=searching.item
	if g.camp.enabled and g.camp.packs.weight()+Pack.MASS[item]<=g.camp.packs.limit():
		g.camp.d.pack[item]+=1
		g.notice("搜得 "+Pack.ITEMS[item]+"   ·   I 查看背包",2.5)
	elif w.bike.nearby() and w.bike.weight()+Pack.MASS[item]<=w.bike.LIMIT:
		w.bike.cargo[item]+=1
		g.notice("搜得 "+Pack.ITEMS[item]+"    /    已放进车旁货箱",2.5)
	else:
		g.scrap+=6
		g.notice("取下能用的零件   +6",2.)
	g.sound("load",-8,.78)
	var corpse=searching.node
	remains.erase(searching)
	searching=null
	var tw=g.create_tween()
	tw.tween_property(corpse,"position:y",corpse.position.y-.91,.94)
	tw.tween_callback(corpse.queue_free)

func draw(u):
	safety.draw(u)
	escort.draw(u)
	if w.riding() or w.indoor() or w.in_battle():return
	if focus()!=null:
		u.box(607,491,386,49,Color("08151de8"))
		u.txt("按住 E    搜索随身物资",800,522,18,u.GREEN,u.cn,1)
		if searching:u.bar(614,534,372,4,search_time/1.35,u.AMBER)
	var target
	var nearest=32.
	var action=""
	for z in g.swarm.live:
		if not z.has("field"):continue
		var distance=z.pos.distance_to(g.player.position)
		if z.wind>0. and not g.cheats[4]:
			# Bearing gives even an off-screen attack a visible warning.
			var diff=z.pos-g.player.position
			var bearing=atan2(diff.x,-diff.z)+g.yaw-PI*.5
			var progress=clampf(1.-z.wind/TELL[z.type],0.,1.)
			var radius=113.-progress*39.
			var tone=u.AMBER.lerp(u.RED,progress)
			u.draw_arc(Vector2(800,450),radius,bearing-.26,bearing+.26,18,tone,3.2)
			u.tri(Vector2(800,450)+Vector2.from_angle(bearing)*(radius+9.),bearing-PI*.5,tone,4.8)
		if distance>nearest:continue
		nearest=distance
		target=z
	if target:
		action=NAMES[target.type]
		if target.wind>0.:action+="  ·  扑击"
		elif target.stun>.3:action+="  ·  失衡"
		elif target.bait:action+="  ·  循声"
		elif target.alert:action+="  ·  追击"
		else:action+="  ·  未察觉"
		var tone=u.RED if target.wind>0. else (u.AMBER if target.alert else u.GREEN)
		u.box(35,501,295,71,Color("09171fdf"))
		u.txt(action,48,527,16,tone)
		u.txt("%d m"%ceili(nearest),315,527,16,u.ASH,u.cn,2)
		u.bar(48,535,265,3,target.hp/target.max,tone)
		var tip="Ctrl  轻步    L  响饵"+("   %d 秒"%ceili(cooldown) if cooldown>0. else "")
		if target.wind>0.:tip="V  打断扑击    ·    瞄准头部"
		elif behind(target):
			tip="从背后轻步靠近    ·    2 米内按 V"
			if g.stamina<20.:tip="体力不足   ·   等待恢复到 20"
			elif w.melee_cd>0. or g.camp.packs.timer>0.:tip="双手忙碌中"
			elif ambush(target):tip="V  重击失衡   ·   会惊动同伴" if target.type==2 else "V  无声击倒   ·   消耗 20 体力"
		u.txt(tip,48,560,15,u.WHITE)
	if echo>0. and not g.cam.is_position_behind(decoy):
		var q=g.cam.unproject_position(decoy)-u.origin
		if q.x>24 and q.x<1576 and q.y>36 and q.y<800:
			u.draw_arc(q,6.+fposmod(-echo,1.)*12.,0,TAU,24,u.AMBER,1.6)
