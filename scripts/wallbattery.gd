extends RefCounted
# Remote weapon stations belonging to Ember Pass. They never scan the ambient wildlife or roaming horde.
# World-space ray checks are made at acquisition and again at the muzzle before each discharge.
var g
var root
var k
var posts=[]
var rng=RandomNumberGenerator.new()
var shot_count=0
var rear_shots=0
var auto_volleys=0
var auto_ignitions=0
var tracking=0
var fire_control=0.0
var time=0.0
var steel
var blue
var brass
var dark
var armed
var scanning
var offline
var firing

func _init(game,parent,kit,parts):
	g=game
	root=parent
	k=kit
	rng.seed=80317
	steel=k.uniform("4b5354",.64,.47)
	blue=k.uniform("566870",.38,.64).duplicate()
	blue.albedo_texture=k.mats.trail.albedo_texture
	blue.normal_enabled=true
	blue.normal_texture=k.mats.trail.normal_texture
	blue.normal_scale=.38
	blue.uv1_triplanar=true
	blue.uv1_scale=Vector3.ONE*.69
	brass=k.uniform("b98952",.63,.33)
	dark=k.uniform("161d21",.62,.42)
	armed=k.uniform("ffac3b",0,.49,1.43)
	scanning=k.uniform("66e4ba",0,.51,1.12)
	offline=k.uniform("43525a",.39,.61)
	firing=k.uniform("ff6334",0,.44,2.03)
	for s in [-1,1]:
		# High crossfire, lower glacis and isolated courtyard defence.
		_mount(Vector3(20.57*s,20,-6.69),1.72,s,0,parts)
		_mount(Vector3(8.87*s,16.24,-7.98),1.41,s,1,parts)
		_mount(Vector3(7.23*s,0,35.41),3.48,s,2,parts)

func _mount(p,h,s,role,parts):
	var yard=role==2
	var width=2.41 if yard else 2.01
	var deck=p+Vector3.DOWN*.14
	if yard:
		k.b(deck+Vector3.UP*.28,Vector3(2.17,.71,2.17),"767b77","mortar","oct")
		k.b(deck+Vector3.UP*.676,Vector3(2.28,.12,2.28),"d3e2ea","snow","oct")
		k.b(p+Vector3.UP*1.48,Vector3(1.49,2.32,1.49),"67757d","mortar","oct")
		k.b(p+Vector3.UP*2.72,Vector3(2.1,.24,2.09),"6d7377","mortar","oct")
		k.b(p+Vector3.UP*2.88,Vector3(2.18,.092,2.18),"cfd9e1","snow","oct")
		for j in 4:
			var a=TAU*j/4+PI*.25
			var c=p+Vector3(sin(a)*.79,1.59,cos(a)*.79)
			k.b(c,Vector3(.126,2.26,.126),"735a49","rust","oct")
		k.solid(p+Vector3.UP*1.39,Vector3(1.75,2.84,1.75))
		k.b(p+Vector3(0,1.62,.728),Vector3(1.19,.79,.16),"262d30","steel")
		k.label3("内 院  /  "+("西" if s<0 else "东"),p+Vector3(0,1.72,.825),.142,"d8e4df")
		k.label3("应急哨塔",p+Vector3(0,1.47,.827),.142,"e4b87e")
		for j in 6:
			k.b(p+Vector3(-.48,1.+j*.177,.872),Vector3(.06,.09,.08),"ceb17a","steel")
	else:
		var span=2.76 if role==0 else 4.34
		var rear=Vector3.BACK*(span*.5-.72)
		k.b(deck+rear,Vector3(width,.29,span),"687072","mortar")
		k.b(deck+rear+Vector3.UP*.167,Vector3(width+.12,.055,span+.03),"c9d7e3","snow")
		k.solid(deck+rear,Vector3(width,.28,span))
		for side in [-1,1]:
			var brace=p+Vector3(.69*side,-1.12,span*.48-.18)
			k.b(brace,Vector3(.28,.34,span*1.3),"61594e","plank","box",Vector3(.68,0,0))
			k.b(brace+Vector3.UP*.039,Vector3(.31,.42,.39),"716053","rust","box",Vector3(.68,0,0))
			k.b(p+Vector3(side*.76,-.204,-.722),Vector3(.18,.35,.11),"5a4e44","rust")
		k.b(p+Vector3.UP*.33,Vector3(1.19,.67,1.19),"565655","mortar","oct")
		k.b(p+Vector3.UP*.69,Vector3(1.32,.12,1.32),"ced9e4","snow","oct")
		k.solid(p+Vector3.UP*.41,Vector3(1.16,.88,1.16))
	var hub=p+Vector3.UP*h
	var base_h=2.84 if yard else .70
	var axle=h-base_h
	k.b(p+Vector3.UP*(base_h+axle*.5),Vector3(.61,axle,.61),"53616a","steel","round")
	for off in [.40,.33,.10]:
		k.b(hub-Vector3.UP*off,Vector3(.89,.091,.89),"55483c" if off>.3 else "6b7f84","rust","drum")
	var head=Node3D.new()
	root.add_child(head)
	head.position=hub
	var swivel=Node3D.new()
	head.add_child(swivel)
	var housing=Node3D.new()
	swivel.add_child(housing)
	for side in [-1,1]:
		_piece(head,Vector3(.284*side,-.124,0),Vector3(.09,.51,.35),blue)
		_piece(head,Vector3(.329*side,.016,0),Vector3(.288,.077,.288),steel,"drum",Vector3(0,0,PI*.5))
		_piece(head,Vector3(.371*side,.016,0),Vector3(.169,.068,.169),dark,"oct",Vector3(0,0,PI*.5))
		for j in 4:
			var angle=j*PI*.5
			_piece(head,Vector3(.395*side,.016+sin(angle)*.112,cos(angle)*.112),Vector3(.042,.044,.042),brass,"oct",Vector3(0,0,PI*.5))
	_piece(head,Vector3(0,-.35,0),Vector3(.85,.15,.85),steel,"drum")
	_piece(head,Vector3(-.27,-.12,.254),Vector3(.15,.22,.18),dark)
	_piece(head,Vector3(-.27,.27,.254),Vector3(.018,.71,.018),steel,"round")
	_piece(head,Vector3(-.27,.62,.254),Vector3(.031,.12,.031),dark,"round")
	_piece(housing,Vector3(0,-.037,.113),Vector3(.374,.295,.62),blue)
	_piece(housing,Vector3(0,.125,.096),Vector3(.36,.064,.657),steel)
	_piece(housing,Vector3(.001,.14,-.336),Vector3(.061,.069,.336),dark)
	for j in 5:_piece(housing,Vector3(.0,.164,.33-j*.071),Vector3(.34,.021,.023),dark)
	# The donor is the player's rifle stripped of its first-person rig.
	for src in parts:
		var mesh=MeshInstance3D.new()
		mesh.mesh=src[0]
		mesh.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.25),Vector3(0,-.112,-.251))*src[1]
		mesh.visibility_range_end=79
		mesh.visibility_range_end_margin=9
		mesh.cast_shadow=0
		housing.add_child(mesh)
	_piece(housing,Vector3(0,.024,-1.18),Vector3(.128,.313,.128),steel,"drum",Vector3(PI*.5,0,0))
	for j in 4:_piece(housing,Vector3(0,.024,-1.08-j*.057),Vector3(.142,.022,.142),dark,"round",Vector3(PI*.5,0,0))
	_piece(housing,Vector3(0,.024,-1.341),Vector3(.082,.017,.082),dark,"round",Vector3(PI*.5,0,0))
	_piece(housing,Vector3(.302,-.072,.378),Vector3(.26,.343,.393),blue)
	_piece(housing,Vector3(.302,.103,.379),Vector3(.29,.058,.411),steel)
	for j in 6:
		_piece(housing,Vector3(.298+.018*j,.135-.009*j*j,.24),Vector3(.041,.158,.041),brass,"pipe",Vector3(PI*.5,0,0))
	_piece(swivel,Vector3(.004,.276,.166),Vector3(.306,.187,.358),steel)
	_piece(swivel,Vector3(.057,.274,-.086),Vector3(.142,.166,.142),dark,"drum",Vector3(PI*.5,0,0))
	var lens=_piece(swivel,Vector3(.057,.274,-.174),Vector3(.103,.016,.103),offline,"round",Vector3(PI*.5,0,0))
	var pilot=_piece(swivel,Vector3(0,.278,.352),Vector3(.167,.068,.021),offline)
	# A hooded signal repeater can be read from the walkway, even in the blowing snow.
	_piece(swivel,Vector3(0,.378,.17),Vector3(.347,.032,.42),dark)
	_piece(swivel,Vector3(0,.401,.17),Vector3(.326,.018,.383),k.mats.snow)
	_piece(swivel,Vector3(.303,.144,.442),Vector3(.19,.083,.016),brass)
	_piece(swivel,Vector3(.307,-.116,.584),Vector3(.18,.083,.013),dark)
	for side in [-1,1]:
		_piece(head,Vector3(.411*side,-.015,.0),Vector3(.045,.21,.18),blue,"oct",Vector3(0,0,PI*.5))
		_piece(head,Vector3(.438*side,.0,.0),Vector3(.077,.026,.077),brass,"oct",Vector3(0,0,PI*.5))
		_piece(head,Vector3(side*.226,-.197,.292),Vector3(.062,.056,.223),dark,"round",Vector3(.21,0,0))
	var beam=SpotLight3D.new()
	swivel.add_child(beam)
	beam.position=Vector3(.057,.272,-.233)
	beam.spot_angle=13.7 if not yard else 18.
	beam.spot_range=48. if not yard else 23.
	beam.spot_attenuation=.58
	beam.light_energy=4.71 if not yard else 2.3
	beam.light_color=Color("c9e8ff")
	beam.distance_fade_enabled=true
	beam.distance_fade_begin=70.
	beam.distance_fade_length=20.
	beam.shadow_enabled=false
	beam.visible=false
	var flash=Node3D.new()
	housing.add_child(flash)
	flash.position=Vector3(0,.024,-1.38)
	var flare=k.uniform("ffaf4d",0,.32,5.4)
	_piece(flash,Vector3(0,0,-.127),Vector3(.153,.395,.153),flare,"cone",Vector3(-PI*.5,0,0))
	for j in 4:
		var a=PI*.5*j
		_piece(flash,Vector3(sin(a)*.072,cos(a)*.072,-.126),Vector3(.05,.231,.079),flare,"cone",Vector3(-1.02,0,-a))
	var light=OmniLight3D.new()
	flash.add_child(light)
	light.light_color=Color("ffc477")
	light.light_energy=4.1
	light.omni_range=4.35
	light.distance_fade_enabled=true
	light.distance_fade_begin=44.
	light.distance_fade_length=11.
	flash.visible=false
	var home=.17*s if not yard else .06*s
	head.rotation.y=home
	swivel.rotation.x=-.31
	posts.append({"head":head,"swivel":swivel,"housing":housing,"flash":flash,"lens":lens,"pilot":pilot,"beam":beam,
		"role":role,"yard":yard,"home":home,"reach":[68.,45.,39.][role],"half":[1.30,1.49,1.44][role],
		"victim":null,"scan":rng.randf()*.26,"reload":0.,"dwell":0.,"kick":0.,"burst":0,"rounds":15,
		"phase":rng.randf()*TAU,"shots":0,"lamp":null})

func _piece(parent,pos,size,material,kind="box",rot=Vector3.ZERO):
	var mesh=k.part(parent,pos,size,material,kind,rot)
	mesh.visibility_range_end=56 if size.length()<.265 else 99
	mesh.visibility_range_end_margin=8
	mesh.cast_shadow=0
	return mesh

func _pilot(post,material):
	if post.lamp==material:return
	post.lamp=material
	post.lens.material_override=material
	post.pilot.material_override=material

func reset():
	tracking=0
	shot_count=0
	rear_shots=0
	auto_volleys=0
	auto_ignitions=0
	fire_control=0.
	for m in posts:
		m.victim=null
		m.flash.visible=false
		m.beam.visible=false
		m.housing.position=Vector3.ZERO
		m.shots=0
		m.dwell=0.
		m.kick=0.
		m.burst=0
		m.rounds=15
		m.reload=0.
		m.scan=.08
		_pilot(m,offline)

func _hostile(z,yard):
	if not z or z.hp<=0:return false
	if yard:return z.get("raid",false) and z.get("mutant",false) and not z.get("dead",false)
	return z.get("frost",false) and not z.get("revenant",false) and not z.get("ward",false)

func _point(z,yard):
	return z.body_pos if yard else z.pos+Vector3.UP*z.height*.64

func _arc(post,delta,tier):
	var reach=post.reach+tier*3.
	if delta.length_squared()>reach*reach or delta.length_squared()<2.31:return false
	var yaw=atan2(-delta.x,-delta.z)
	if absf(wrapf(yaw-post.home,-PI,PI))>post.half:return false
	var tilt=asin(clampf(delta.y/delta.length(),-1.,1.))
	return tilt>=-1.41 and tilt<=.35

func _clear(a,p):
	var d=p-a
	return d.length_squared()>.004 and g.ray(a,d.normalized(),maxf(.04,d.length()-.16)).is_empty()

func _acquire(post,units,tier):
	var origin=post.head.global_position
	var best=null
	var score=-9999.
	for z in units:
		if not _hostile(z,post.yard):continue
		var point=_point(z,post.yard)
		var v=point-origin
		if not _arc(post,v,tier):continue
		var value=-v.length()+minf(9.,z.hp*.012)
		if not post.yard and z.stage>=1:value+=13.
		if post.yard:value-=absf(z.pos.x)*.34
		if value<=score or not _clear(origin,point):continue
		best=z
		score=value
	post.victim=best
	post.scan=.173+rng.randf()*.093
	post.dwell=0.

func _shot(post,point,tier,b,beasts):
	var z=post.victim
	var muzzle=post.flash.global_position
	if not _hostile(z,post.yard) or not _clear(muzzle,point):
		post.victim=null
		post.scan=.13
		return
	var round_power=18.+5.*tier
	post.shots+=1
	shot_count+=1
	post.kick=1.
	post.flash.visible=true
	post.flash.rotation.z=rng.randf()*TAU
	post.burst+=1
	post.rounds-=1
	post.reload=.159-.015*tier
	if post.burst>=3:
		post.burst=0
		post.reload=1.28-.103*tier
	if post.rounds<=0:
		post.rounds=15
		post.reload=2.47-.18*tier
	g.tracer(muzzle,point,"ffd498")
	g.sound("shot",-17,rng.randf_range(1.12,1.24),muzzle)
	if muzzle.distance_squared_to(g.player.position)<26.*26. and post.burst==1:
		var shell=k.part(root,post.swivel.global_position-root.global_position,Vector3(.026,.083,.026),brass,"pipe")
		var t=g.create_tween()
		var at=shell.position
		var side=post.swivel.global_basis.x
		t.set_parallel()
		t.tween_property(shell,"rotation",Vector3(7,5,2),.53)
		t.tween_property(shell,"position",at+side*.57+Vector3.UP*.28,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(shell,"position",at+side*1.17-Vector3.UP*1.56,.33).set_delay(.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(shell.queue_free)
	if post.yard:
		rear_shots+=1
		beasts.hit(z,round_power*.89,false,true)
	else:b.hit(z,round_power,false,true)
	if z.hp<=0:
		post.victim=null
		post.scan=.09

func step(dt,b,auto_on,tier):
	time+=dt
	tracking=0
	var beasts=b._wild()
	var watch=auto_on and b.active
	for m in posts:
		m.reload=maxf(0,m.reload-dt)
		m.kick=maxf(0,m.kick-dt*8.7)
		m.scan=maxf(0,m.scan-dt)
		m.flash.visible=m.kick>.55
		if m.kick>0 or m.housing.position.z!=0:m.housing.position.z=.086*m.kick
		var units=(beasts.targets if beasts else []) if m.yard else b.targets
		if m.victim!=null:
			if not watch or not _hostile(m.victim,m.yard) or not units.has(m.victim):
				m.victim=null
				m.dwell=0.
				m.scan=.04
		if watch and not m.victim and m.scan<=0 and not units.is_empty():_acquire(m,units,tier)
		var yaw=m.home+sin(m.phase+time*.54)*.36 if auto_on else m.home
		var pitch=-.23+.052*cos(time*.78+m.phase) if auto_on else -.84
		var point=Vector3.ZERO
		if m.victim:
			point=_point(m.victim,m.yard)
			var d=point-m.head.global_position
			if _arc(m,d,tier):
				yaw=atan2(-d.x,-d.z)
				pitch=asin(clampf(d.y/d.length(),-1.,1.))
			else:
				m.victim=null
				m.dwell=0.
		var drive=(2.45+tier*.32 if m.victim else .75)*dt
		m.head.rotation.y=move_toward(m.head.rotation.y,yaw,drive)
		m.swivel.rotation.x=move_toward(m.swivel.rotation.x,pitch,drive)
		var illuminated=watch and m.victim!=null and m.role!=1
		if m.beam.visible!=illuminated:m.beam.visible=illuminated
		if not m.victim:
			_pilot(m,scanning if auto_on else offline)
			continue
		tracking+=1
		_pilot(m,firing if m.kick>.1 else armed)
		var err=absf(m.head.rotation.y-yaw)+absf(m.swivel.rotation.x-pitch)
		if err>.043:
			m.dwell=0.
			continue
		m.dwell+=dt
		if m.reload<=0 and m.dwell>.116:_shot(m,point,tier,b,beasts)
	if not watch:return
	fire_control-=dt
	if fire_control<=0:
		fire_control=.29
		_coordinate(b)

func _coordinate(b):
	var fuel=b.oil_burn<=0 and (b.oil>0 or g.cheats[1])
	var ready=b.cannon_cd<=0 and b.round_payloads.is_empty() and b.wave_tick>7.5
	if not fuel and not ready:return
	var close=0
	var bodies=[]
	var urgent=false
	for z in b.targets:
		if not _hostile(z,false) or z.stage!=0:continue
		var p=z.pos-b.HOME
		if p.z>=-32.-z.speed*3.4 and p.z<=-27.:
			close+=1
			if z.boss or z.climb or z.type==1:urgent=true
		if ready and p.z< -21. and p.z> -116.:
			# Extrapolate the run during the fuse delay, then choose a dense, clear impact area.
			var projected=z.pos+Vector3(0,0,z.speed*(1.05+.003*absf(p.z)))
			bodies.append([projected,1.87 if z.boss else 1.])
	if fuel and (close>=2 or urgent or (close==1 and (b.oil>1 or b.called>=b.goal))):
		if absf(b.local.z+30.)>6. or absf(b.local.x)>39. or b.local.y>7.:
			b._ignite(true)
			auto_ignitions+=1
	if not ready or bodies.is_empty():return
	var optimum=null
	var score=0.
	for a in bodies:
		if a[0].distance_squared_to(g.player.position)<16.*16.:continue
		var value=0.
		for pair in bodies:
			if a[0].distance_squared_to(pair[0])<8.3*8.3:value+=pair[1]
		if value>score:
			optimum=a[0]
			score=value
	if optimum!=null and (score>=2. or b.called>=b.goal):
		b._bombard(optimum)
		auto_volleys+=1
