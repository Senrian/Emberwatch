extends RefCounted
# A roadside incident in the streamed world. The beacon's light marks
# extraction, but all combat goes through the normal infected AI.
var w
var g
var road
var crew
var base
var lamp
var ring
var pack=[]
var active=false
var clock=.0
var lane=[]
var direction=Vector3.ZERO
var waiting=false
var site=214
var frame=0

func _init(manager):
	road=manager
	w=road.w
	g=road.g

func ground(q):
	q.y=w.height(q.x,q.z)+.027
	return q

func locate():
	if not lane.is_empty():return true
	var center=Vector3(8864,0,1452)
	# Keep the entire path walkable. The mechanic and player must never
	# spawn inside a building, a protected lot, a river, or behind a wall.
	for radius in [65.,83.,114.,148.]:
		for i in 48:
			var dir=Vector3.BACK.rotated(Vector3.UP,i*2.399963)
			var start=ground(center+dir*radius)
			if not road.can_spawn(start):continue
			var end=ground(start+dir*41.)
			if absf(start.y-end.y)>2.8 or not road.can_spawn(end):continue
			var right=dir.cross(Vector3.UP)
			if not road.safety.clear(start,end):continue
			if not road.safety.clear(start+right*1.33,end+right*1.33) or not road.safety.clear(start-right*1.33,end-right*1.33):continue
			if g.ray(start+Vector3.UP*.37,dir,41.):continue
			var last=start
			var valid=true
			for step in 15:
				var q=ground(start+dir*(2.86*step))
				if absf(last.y-q.y)>.39 or not road.can_spawn(q):
					valid=false
					break
				last=q
			if not valid:continue
			direction=dir
			lane=[start,ground(start+dir*5.7),ground(start+dir*24.),ground(start+dir*33.),ground(start+dir*37.),end]
			return true
	return false

func prepare():
	if crew:return
	crew=w.east.life.create(22)
	crew.node.visible=false
	base=Node3D.new()
	w.root.add_child(base)
	lamp=OmniLight3D.new()
	base.add_child(lamp)
	lamp.position=Vector3(0,1.42,0)
	lamp.light_color=Color("79fff3")
	lamp.omni_range=8.
	var halls=w.academy.halls
	halls.detail(base,"models/vintage_radio_transceiver",Vector3(.0,.76,.0),.415)
	halls.detail(base,"models/wooden_crate_02",Vector3.ZERO,.76)
	ring=w.academy.lore.vault.hoop(base,3.1,.044,"56efdf",1.52)
	ring.position.y=.12
	var mark=Label3D.new()
	mark.font=g.k.font
	mark.pixel_size=.005
	mark.font_size=61
	mark.text="巡防接应点"
	mark.position=Vector3.UP*2.04
	mark.modulate=lamp.light_color
	mark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	base.add_child(mark)

func start():
	if active:
		g.menu("")
		g.notice("先接应卫林，把他带回青色光圈。")
		return
	if w.in_battle() or w.riding() or w.flight.active:return
	if not locate():
		g.menu("")
		g.notice("机修厂外暂时没有可通行的接应路线。")
		return
	g.menu("")
	w.travel(site)
	prepare()
	clock=.0
	frame=0
	waiting=false
	active=true
	base.position=lane[0]
	base.visible=true
	g.player.position=lane[1]+Vector3.UP*.16
	g.player.velocity=Vector3.ZERO
	g.yaw=atan2(-direction.x,-direction.z)
	g.pitch=-.02
	g.update_cam()
	crew.node.visible=true
	crew.node.position=lane[2]
	crew.node.rotation=Vector3(0,g.yaw,0)
	crew.anim.active=true
	crew.anim.play("Idle")
	crew.walking=false
	crew.phase=.44
	road.safety.enroll(crew,"mechanic","卫林")
	crew.safety.hurt=1
	crew.safety.escort=true
	crew.safety.flee=true
	crew.safety.fear=3.8
	road.field_wait=90.
	g.warning("机修厂外    /    把受伤的卫林接回来")
	g.notice("他会跟着你向青色光圈撤离。打断背后的扑击，倒地后靠近按 E。",5.)

func stop(completed=false):
	if not active:return
	active=false
	base.visible=false
	road.safety.remove(crew)
	crew.anim.active=false
	crew.node.visible=false
	for z in pack:
		if z.hp>0 and g.swarm.live.has(z):
			# The survivor is secured. Any pursuers still on the road stay
			# in the world, leaving the player free to fight or retreat.
			if completed:
				z.civil=-1
				z.wind=.0
				z.check=.0
				z.stun=maxf(z.stun,1.2)
				continue
			g.swarm.live.erase(z)
			z.node.queue_free()
	pack.clear()

func step(dt):
	if not active:return
	clock+=dt
	if g.player.position.distance_squared_to(lane[0])>85.*85. or w.riding() or w.in_battle() or g.health<=0.:
		stop()
		g.notice("接应中断    /    从异闻簿重新出发")
		return
	lamp.light_energy=2.65+sin(clock*5.7)*1.62
	if frame<3 and clock>=[1.35,2.36,3.14][frame]:
		var z=road.spawn(lane[3+frame],[0,1,0][frame],true)
		pack.append(z)
		frame+=1
	var s=crew.safety
	var pos=crew.node.position
	var dist=pos.distance_to(g.player.position)
	var remain=pos.distance_to(lane[0])
	s.fear=4.
	if s.down>0.:
		road.safety.tick(crew,dt)
		return
	s.grace=maxf(.0,s.grace-dt)
	if remain<3.:
		if w.academy.lore.rescued!=w.night_count:
			w.academy.lore.rescued=w.night_count
			g.scrap+=55
			g.points(65)
			g.notice("卫林安全撤离    /    +55 零件    ·    +65 XP",4.)
		else:g.notice("卫林安全撤离    /    今日已领取奖励")
		g.sound("ping",-6.,1.08)
		stop(true)
		g.save()
		return
	waiting=dist>12. or g.player.position.distance_to(lane[0])>remain+2.4
	if waiting:
		if crew.walking:
			crew.walking=false
			crew.anim.speed_scale=1.
			crew.anim.play("Idle",.17)
		return
	var q=ground(pos-direction*.85)
	road.safety.run(crew,pos.direction_to(q),1.92,dt)

func draw(u):
	if not active or g.banner_time>0.:return
	var d=crew.node.position.distance_to(lane[0])
	var msg="靠近卫林，按 E 救助" if crew.safety.down>0. else ("靠近卫林，在他前方接应" if waiting else "护送他回到青色光圈")
	u.box(590,128,420,67,Color("071923ea"))
	u.txt("接应卫林    ·    距安全点 %d 米"%ceili(d),800,155,19,u.AMBER,u.cn,1)
	u.txt(msg,800,181,17,u.WHITE,u.cn,1)
