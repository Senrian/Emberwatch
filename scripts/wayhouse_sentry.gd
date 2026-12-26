extends RefCounted

# The deck unit covers the front apron. The optional ridge unit looks
# out over the back slope. Each tracks in a limited arc and fires only
# when its actual barrel and its line of sight are clear.
var w
var g
var anchor=Node3D.new()
var axis=Node3D.new()
var tilt=Node3D.new()
var tube=Node3D.new()
var blink=Node3D.new()
var light
var indicator
var eye
var power
var dark
var hostile
var fire=.0
var cooldown=.0
var scan=.0
var tick=.0
var front=true
var id={}
var beast=false
var limit=1.963
var awake=true

func _paint(k,tint,alloy,r):
	var m=ShaderMaterial.new()
	m.shader=preload("res://scripts/wayhouse_patina.gdshader")
	m.set_shader_parameter("lacquer",Color(tint))
	m.set_shader_parameter("weathering",k.mats.rust.albedo_texture)
	m.set_shader_parameter("alloy",alloy)
	m.set_shader_parameter("rough",r)
	return m

func _init(shell,p,forward):
	w=shell.w
	g=shell.g
	front=forward
	var k=shell.k
	anchor.position=p
	anchor.rotation.y=PI if front else 0.
	shell.node.add_child(anchor)
	var iron=_paint(k,"475051",.591,.446)
	var matte=_paint(k,"303735",.415,.486)
	var steel=_paint(k,"747877",.733,.348)
	var brass=_paint(k,"b38a51",.536,.4)
	var olive=_paint(k,"5f6c54",.412,.484)
	var khaki=_paint(k,"a58f68",.367,.582)
	dark=k.uniform("2a241f",.22,.47)
	hostile=k.uniform("fe5633",.11,.26,2.3)
	power=k.uniform("7ff6ab",.1,.25,1.8)
	for i in 3:k.part(anchor,Vector3(0,.013+i*.061,0),Vector3(.459-.05*i,.062,.461-.05*i),iron if i!=1 else steel,"round")
	k.part(anchor,Vector3(0,-.076,0),Vector3(.392,.153,.394),matte,"round")
	for i in 7:
		var a=float(i)*TAU/7.
		k.part(anchor,Vector3(.193*cos(a),.041,.193*sin(a)),Vector3(.032,.019,.032),brass,"pipe")
	anchor.add_child(axis)
	axis.position=Vector3(0,.18,0)
	for s in [-1,1]:
		k.part(axis,Vector3(.154*s,.086,0),Vector3(.059,.228,.149),olive)
		k.part(axis,Vector3(.162*s,.19,0),Vector3(.127,.076,.126),iron,"round",Vector3(0,0,PI*.5))
		k.part(axis,Vector3(.193*s,.19,0),Vector3(.089,.034,.089),brass,"pipe",Vector3(0,0,PI*.5))
	axis.add_child(tilt)
	tilt.position.y=.19
	k.part(tilt,Vector3(0,0,.034),Vector3(.227,.186,.372),matte)
	k.part(tilt,Vector3(0,.032,.155),Vector3(.264,.139,.175),olive)
	k.part(tilt,Vector3(0,.115,.098),Vector3(.167,.054,.214),khaki)
	k.part(tilt,Vector3(0,.12,-.083),Vector3(.122,.118,.163),olive)
	k.part(tilt,Vector3(0,.137,-.183),Vector3(.087,.066,.087),matte,"round",Vector3(PI*.5,0,0))
	eye=k.part(tilt,Vector3(0,.137,-.217),Vector3(.061,.024,.061),dark,"round",Vector3(PI*.5,0,0))
	indicator=k.part(tilt,Vector3(.099,.066,.243),Vector3(.037,.037,.019),power,"ball")
	for i in 4:k.part(tilt,Vector3(-.039,.028-i*.03,.249),Vector3(.13,.013,.014),iron)
	k.part(tilt,Vector3(.179,-.033,.163),Vector3(.134,.222,.176),olive)
	k.part(tilt,Vector3(.179,.072,.163),Vector3(.142,.035,.178),iron)
	tilt.add_child(tube)
	k.part(tube,Vector3(0,0,-.332),Vector3(.083,.448,.083),iron,"round",Vector3(PI*.5,0,0))
	for i in 6:k.part(tube,Vector3(0,0,-.167-.031*i),Vector3(.115,.02,.115),steel if i else brass,"round",Vector3(PI*.5,0,0))
	k.part(tube,Vector3(0,0,-.49),Vector3(.098,.089,.098),matte,"round",Vector3(PI*.5,0,0))
	k.part(tube,Vector3(0,0,-.543),Vector3(.047,.031,.047),dark,"round",Vector3(PI*.5,0,0))
	blink.position.z=-.577
	tube.add_child(blink)
	var flare=QuadMesh.new()
	flare.size=Vector2(.201,.359)
	var blast=ShaderMaterial.new()
	blast.shader=preload("res://scripts/wayhouse_flash.gdshader")
	for i in 3:
		var flame=MeshInstance3D.new()
		flame.mesh=flare
		flame.material_override=blast
		flame.position.z=-.172
		flame.basis=Basis(Vector3.FORWARD,PI*i/3.)*Basis(Vector3.RIGHT,PI*.5)
		flame.cast_shadow=0
		blink.add_child(flame)
	light=OmniLight3D.new()
	light.light_color=Color("ffba7c")
	light.light_energy=1.91
	light.omni_range=2.7
	blink.add_child(light)
	blink.visible=false
	# Riveted collars, shielded sight and over-centre clips on the feed box.
	for s in [-1,1]:
		for i in 3:
			k.part(tilt,Vector3(s*.115,.064,.072-i*.09),Vector3(.021,.023,.023),steel,"pipe",Vector3(0,0,PI*.5))
			k.part(tilt,Vector3(s*.081,.146,.134-i*.046),Vector3(.037,.015,.021),iron)
		k.part(tilt,Vector3(s*.044,.171,-.111),Vector3(.022,.026,.173),iron)
		k.part(axis,Vector3(s*.219,.191,0),Vector3(.034,.014,.034),steel,"pipe",Vector3(0,0,PI*.5))
	for i in 4:
		k.part(tilt,Vector3(.246,.047-i*.049,.141),Vector3(.004,.017,.092),matte)
		k.part(tilt,Vector3(.251,.047-i*.049,.14),Vector3(.005,.01,.082),steel)
	for t in [-.089,.041]:
		k.part(tilt,Vector3(.221,.047,t+.188),Vector3(.056,.088,.015),iron)
		k.part(tilt,Vector3(.251,.047,t+.188),Vector3(.015,.032,.028),brass)
	for side in [-1,1]:
		for i in 5:
			k.part(tube,Vector3(.039*side,.0,-.349-i*.027),Vector3(.012,.035,.014),matte)
	k.part(tube,Vector3(.0,.058,-.473),Vector3(.021,.057,.032),iron)
	k.part(tube,Vector3(.0,0,-.559),Vector3(.077,.021,.077),steel,"round",Vector3(PI*.5,0,0))
	k.part(tube,Vector3(.0,0,-.571),Vector3(.053,.004,.053),dark,"round",Vector3(PI*.5,0,0))
	for part in anchor.find_children("*","MeshInstance3D",true,false):part.visibility_range_end=68.
	for parent in [anchor,axis,tilt,tube]:shell.batch(parent,[eye,indicator])
	tick=.42 if front else 3.041

func _threat(z,animal)->bool:
	if z.get("hp",.0)<=0. or z.get("raid",false) or z.get("spirit",false):return false
	if animal:return z.mutant and not z.dead and z.state in ["hunt","coil","pounce","maul","signal","recover"]
	return z.get("alert",false) or z.pos.distance_squared_to(g.player.position)<36.

func _aim(z,animal)->Vector3:
	return z.body_pos if animal else z.pos+Vector3.UP*z.height*.68

func _clear(from:Vector3,to:Vector3)->bool:
	var travel=to-from
	var range_m=travel.length()
	if range_m<1.34:return false
	var dir=travel/range_m
	if not g.ray(from,dir,range_m-.27).is_empty():return false
	# Keep the muzzle clear of the player's capsule and non-hostile wildlife.
	var feet=g.player.global_position+Vector3.UP*.24
	var seg=Geometry3D.get_closest_points_between_segments(from,to,feet,feet+Vector3.UP*1.391)
	if seg[0].distance_squared_to(seg[1])<.43*.43:return false
	for animal in w.wildlife.targets:
		if animal.mutant or animal.dead:continue
		var near=Geometry3D.get_closest_point_to_segment(animal.body_pos,from,to)
		if near.distance_squared_to(animal.body_pos)<1.12:return false
	return true

func _reachable(point:Vector3,range_m:float)->bool:
	var local=anchor.to_local(point)-Vector3.UP*.37
	if local.length_squared()>range_m*range_m:return false
	var horiz=Vector2(local.x,local.z).length()
	if horiz<1.3 or absf(atan2(-local.x,-local.z))>limit:return false
	if local.y< -horiz*1.92 or local.y>horiz*.68:return false
	return _clear(tilt.global_position,point)

func _search(range_m):
	id={}
	var best=INF
	for animals in [false,true]:
		var targets=w.wildlife.targets if animals else g.swarm.live
		for z in targets:
			if not _threat(z,animals):continue
			var aim=_aim(z,animals)
			var d=aim.distance_squared_to(g.player.global_position)*.64+aim.distance_squared_to(tilt.global_position)*.36
			if d>=best or not _reachable(aim,range_m):continue
			id=z
			best=d
			beast=animals

func sleep():
	if not awake:return
	awake=false
	blink.visible=false
	indicator.material_override=dark
	eye.material_override=dark
	tube.position.z=.0
	fire=.0
	id={}

func step(dt,host,distance):
	if not host.powered or distance>61. or w.in_battle() or g.cheats[4]:
		sleep()
		return
	awake=true
	if fire>0.:
		fire=maxf(0.,fire-dt)
		blink.visible=fire>.065
		blink.scale=Vector3.ONE*clampf(fire/.1,.041,1.)
		tube.position.z=fire*.54
	tick+=dt
	cooldown=maxf(0.,cooldown-dt)
	scan-=dt
	var tier=clampi(int(w.outpost.tier),0,3)
	var range_m=26.+tier*2.
	var charged=host.charge>=.075
	if scan<=0.:
		scan=.16 if charged else .356
		_search(range_m)
	var yaw=.81*sin(tick*.473)
	var pitch=-.193+.043*sin(tick*.715)
	var locked=not id.is_empty() and _threat(id,beast)
	if locked:
		var aim=anchor.to_local(_aim(id,beast))-Vector3.UP*.37
		yaw=clampf(atan2(-aim.x,-aim.z),-limit,limit)
		pitch=clampf(atan2(aim.y,Vector2(aim.x,aim.z).length()),-1.09,.596)
	axis.rotation.y=move_toward(axis.rotation.y,yaw,dt*3.816)
	tilt.rotation.x=move_toward(tilt.rotation.x,pitch,dt*3.39)
	var lamp=power if charged else dark
	if locked and charged:lamp=hostile
	if indicator.material_override!=lamp or eye.material_override!=lamp:
		indicator.material_override=lamp
		eye.material_override=lamp
	if not locked or not charged or cooldown>0.:return
	if absf(axis.rotation.y-yaw)>.037 or absf(tilt.rotation.x-pitch)>.037:return
	var aimpoint=_aim(id,beast)
	if not _reachable(aimpoint,range_m):return
	var muzzle=blink.global_position
	if not _clear(muzzle,aimpoint):return
	var system=w.wildlife if beast else g.swarm
	# Prevent stale targets after a region swap or despawn.
	if not id in (system.targets if beast else system.live):return
	system.hit(id,29.+tier*4.,false,true)
	if id.hp<=0.:host.kills+=1
	host.charge=maxf(0.,host.charge-.075)
	cooldown=.376 if w.outpost.built[1] else .51
	fire=.116
	blink.scale=Vector3.ONE
	blink.visible=true
	g.tracer(muzzle,aimpoint,"ffc87c")
	g.sound("shot",-17.,1.336,muzzle)
