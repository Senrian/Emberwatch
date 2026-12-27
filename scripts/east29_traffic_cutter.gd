extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
const MATERIALS=preload("res://assets/east29_traffic/road_materials.tres")
# A single shared GRP hull, five liveries and individually actuated twin
# motors. No runtime mesh construction is needed for a boat at a pier.
const SOURCE="res://assets/east29_traffic/cutter.res"
const CREW="res://assets/east29_traffic/crew.res"
const W=preload("res://scripts/east29_traffic_piers.gd")
const IDENTITY={
	210:["芦湾","芦湾渔 0210","207479"],
	219:["渔火","榕港渔 0219","226892"],
	221:["椰影","珊洲渔 0221","1f876c"],231:W.VESSELS[231],232:W.VESSELS[232]}
const HELM=Vector3(.355,1.617,-1.021)
const DRUM=Vector3(.07,1.206,3.026)
const DISH=Vector3(.0,3.235,.274)
const EYE=Vector3(.355,1.981,-.54)
const BOARD="22495a"
const UP=Vector3.UP
var finish=MATERIALS.get_meta("finish").duplicate()
var glass=MATERIALS.get_meta("glass").duplicate()
var bundle
var last_wet=-1.
var last_night=-1.
var pegs=[]
var regions={}
var pilot
var awaiting=false
var backdrop

func _init(world,hydro):
	bundle=load(SOURCE)
	for p in hydro.pegs:
		var post=part(world.root,"buoy",p,356.)
		var s=-1 if p.x<4001 else 1
		var near=p.distance_squared_to(Vector3(4001,-8,5336))<170.*170.
		if not near:
			for id in hydro.BERTHS:
				var port=hydro.BERTHS[id]
				if port.distance_squared_to(p)<190.*190.:
					s=signf(p.x-port.x)*hydro.out(id).z
					break
		post.set_instance_shader_parameter("paint",Color("22824b" if s<0 else "c93c26").srgb_to_linear())
		pegs.append(post)

func part(parent,key,p,r):
	var mesh=MeshInstance3D.new()
	mesh.mesh=bundle.get_meta(key)
	mesh.name=key
	mesh.position=p
	mesh.visibility_range_end=r
	mesh.visibility_range_end_margin=minf(r*.08,17.)
	mesh.material_override=glass if key=="windows" else finish
	if key in ["windows","float"]:mesh.cast_shadow=0
	parent.add_child(mesh)
	return mesh

func assemble(parent,id):
	var node=Node3D.new()
	node.name=IDENTITY[id][0]+"号"
	parent.add_child(node)
	var shell=part(node,"shell",Vector3.ZERO,533.)
	shell.set_instance_shader_parameter("paint",Color(IDENTITY[id][2]).srgb_to_linear())
	var rig={
		"shell":shell,"cabin":part(node,"windows",Vector3.ZERO,321.),
		"deck":part(node,"rig",Vector3.ZERO,168.),
		"wheel":part(node,"helm",HELM,61.),
		"drum":part(node,"drum",DRUM,121.),
		"scanner":part(node,"scanner",DISH,271.),
		"left":part(node,"motor",Vector3(-.563,.659,4.385),143.),
		"right":part(node,"motor",Vector3(.563,.659,4.385),143.),
		"skipper":null,"painted":false,"node":node}
	regions[id]=rig
	return node

func title(node,text,font,p,angle,size,tone):
	var label=Label3D.new()
	label.text=text
	label.pixel_size=size/64.
	label.font_size=64
	label.font=font
	label.outline_size=0
	label.modulate=Color(tone)
	label.shaded=true
	label.double_sided=false
	label.visibility_range_end=58.
	label.position=p
	label.rotation=angle
	label.cast_shadow=0
	node.add_child(label)

func _decals(rig,id,w):
	if not w.get("places") or not w.places.k:return
	var font=w.places.k.font
	for s in [-1.,1.]:
		title(rig.node,IDENTITY[id][1],font,Vector3(1.537*s,.664,.807),Vector3(.208,.5*PI*s,.0),.161,BOARD)
		title(rig.node,IDENTITY[id][0]+"号    "+str(id),font,Vector3(1.064*s,1.499,-.588),Vector3(.0,.5*PI*s,.0),.124,"fbf9ed")
	rig.painted=true

func _poll_crew(start):
	if backdrop:return
	if awaiting:
		var state=ResourceLoader.load_threaded_get_status(CREW)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		awaiting=false
		if state==ResourceLoader.THREAD_LOAD_LOADED:backdrop=StreamJobs.take(CREW)
	elif ResourceLoader.has_cached(CREW):backdrop=load(CREW)
	elif start:awaiting=StreamJobs.request(CREW)==OK

func _crew(rig):
	_poll_crew(true)
	if not backdrop:return
	var actor=MeshInstance3D.new()
	actor.mesh=backdrop.get_meta("bus_driver")
	actor.position=Vector3(.355,1.39,-.442)
	actor.scale=Vector3.ONE*.967
	actor.name="舵手"
	actor.visibility_range_end=51.
	rig.node.add_child(actor)
	rig.skipper=actor

func articulate(b,id,occupied):
	var rig=regions[id]
	if not rig.painted:_decals(rig,id,b.world)
	var steering=b._rudder if occupied else .0
	rig.wheel.rotation.z=steering*1.828
	rig.scanner.rotation.y=b._clock*2.414 if occupied else .0
	rig.left.rotation.y=steering*.451
	rig.right.rotation.y=steering*.451
	rig.cabin.set_instance_shader_parameter("seated",1. if occupied and b.deck_view else .0)
	if occupied and not rig.skipper:_crew(rig)
	if rig.skipper:rig.skipper.visible=occupied and not b.deck_view
	if occupied:rig.drum.rotation.x=b.fishery.drum

func hand_rig(world):
	if not pilot:pilot=preload("res://scripts/east29_traffic_cockpit.gd").new(world)
	return pilot

func pilot_view(b,dt):
	if not b.motor() or not b.active or not b.deck_view or b.flotilla.dialog>=0 or b.watch.active:
		hide_hands()
		return
	hand_rig(b.world).helm(b,dt)

func hide_hands():
	if pilot and pilot.hands.mount.visible:pilot.hide()

func environmental(b):
	var player=b.g.player.position
	var w=b.world
	if awaiting:_poll_crew(false)
	if (player.x<3180. or player.z<1640.) and not (b.active and b.motor()):return
	if w.get("weather") and w.get("land"):
		if absf(w.weather.wet-last_wet)>.004 or absf(w.land.night-last_night)>.004:
			last_wet=clampf(w.weather.wet,.0,1.)
			last_night=clampf(w.land.night,.0,1.)
			for surface in [glass,finish]:
				surface.set_shader_parameter("night",last_night)
				surface.set_shader_parameter("wet",last_wet)
	for post in pegs:
		var p=post.position
		if p.distance_squared_to(player)>402.*402.:continue
		post.position.y=-8.+b._wave_at(p)
		post.rotation.z=.086*sin(b._clock*1.394+p.x)
		post.rotation.x=.052*cos(b._clock*1.746+p.z)
