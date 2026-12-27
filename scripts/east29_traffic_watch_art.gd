extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Lens animation, view framing and suspended loads live apart from the
# ledger. Reloading a voyage never relies on a node surviving the trip.
const W=preload("res://scripts/east29_traffic_piers.gd")
const SOURCE="res://assets/east29_traffic/tending.res"
const HINGE=Vector3(2.594,2.877,2.791)
const EYE=Vector3(.0,.774,.0)
const FINDS=["compass","bell","clock"]
const UP=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const O=Vector3.ZERO
var loading=false
var parts
var room
var columns=[]
var lamps=[]
var lights=[]
var last_status=[]
var craft
var crane
var line
var hanging
var carrying
var cradle
var instrument
var stage=-1
var daylight=-1.

func _request(start):
	if parts:return
	if loading:
		var state=ResourceLoader.load_threaded_get_status(SOURCE)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		loading=false
		if state==ResourceLoader.THREAD_LOAD_LOADED:parts=StreamJobs.take(SOURCE)
	elif start:
		if ResourceLoader.has_cached(SOURCE):parts=load(SOURCE)
		else:loading=StreamJobs.request(SOURCE)==OK

func _new(b,parent,key,at,reach):
	var node=MeshInstance3D.new()
	node.mesh=parts.get_meta(key)
	node.position=at
	node.cast_shadow=0
	node.material_override=b.basin.surfaces
	node.visibility_range_end=reach
	node.visibility_range_end_margin=minf(6.26,.09*reach)
	parent.add_child(node)
	return node

func _install(b):
	if room:return
	b.basin._coat(b)
	room=Node3D.new()
	room.name="近岸灯列"
	b.world.root.add_child(room)
	for j in W.BEACONS.size():
		var column=Node3D.new()
		room.add_child(column)
		column.position=W.BEACONS[j]
		columns.append(column)
		var near=_new(b,column,"station",O,105.)
		near.cast_shadow=1
		var lod=_new(b,column,"station_far",O,413.)
		lod.visibility_range_begin=105.
		lod.visibility_range_begin_margin=6.26
		var lens=_new(b,column,"lens",UP*3.141,427.)
		lens.set_instance_shader_parameter("phase",j*1.62)
		lamps.append(lens)
		var beam=OmniLight3D.new()
		beam.shadow_enabled=false
		beam.omni_range=9.48
		beam.position.y=.32
		beam.distance_fade_enabled=true
		beam.distance_fade_begin=98.
		beam.distance_fade_length=15.
		beam.visible=false
		lens.add_child(beam)
		lights.append(beam)
		last_status.append(-1)
		b.cutter.title(column,"海  %02d"%(j+1),b.world.places.k.font,Vector3(.0,.542,-.459),Vector3(.0,PI,.0),.119,"fef8db")

func lower():
	if craft:craft.visible=false
	stage=-1

func _start(w,b):
	if w.mode==1 and not b.basin.books.has(b.basin.SECTIONS[1]):return
	var deck=b.fleet[b.port]
	if craft and craft.get_parent()!=deck:craft.reparent(deck,false)
	if not craft:
		craft=Node3D.new()
		deck.add_child(craft)
		crane=_new(b,craft,"davit",O,76.)
		line=_new(b,craft,"tackle",HINGE,73.)
		hanging=Node3D.new()
		craft.add_child(hanging)
		carrying=_new(b,hanging,"sling",O,77.)
		instrument=_new(b,hanging,"compass",O,77.)
	if w.mode==1 and not cradle:cradle=b.basin._unit(hanging,"basket",O,77.,.0,false)
	craft.visible=true
	carrying.visible=w.mode==2
	instrument.visible=w.mode==2
	if w.mode==2:instrument.mesh=parts.get_meta(FINDS[w.op-6])
	if cradle:cradle.visible=w.mode==1
	stage=w.op

func _operate(w,b):
	if not w.active or w.mode==0:
		if stage>=0:lower()
		return
	if stage!=w.op:_start(w,b)
	if stage<0:return
	var basket=w.mode==1
	var rise=w.progress*.68+smoothstep(.0,1.517,w.landing)*.32
	if not basket:rise=smoothstep(.0,2.37,w.landing)
	var settle=smoothstep(.571,1.,rise)
	var swing=(.042+.019*sin(.534*b._clock))*sin(1.581*w.timer)
	var base=lerpf(-1.13 if basket else -1.52,-.251,rise)
	var h=lerpf(base,1.417,settle)+.087*sin(2.61*b._clock)
	var at=Vector3(HINGE.x+swing,h,HINGE.z+cos(.718*w.timer)*.061)
	hanging.position=at
	hanging.rotation=Vector3(.051*sin(w.timer*1.1),sin(.443*w.timer)*.31,.061*cos(1.53*w.timer))
	var delta=HINGE-hanging.transform*(EYE if not basket else UP*.647)
	var high=delta.normalized()
	var side=high.cross(Z).normalized()
	line.basis=Basis(side,high*delta.length(),side.cross(high).normalized())
	b.fishery.drum=rise*14.29
	b.cutter.regions[b.port].drum.rotation.x=rise*14.29

func step(w,b,p):
	if p.x<9710. and not loading and not room:return
	var close=p.x>10020. and p.x<13750. and p.z>4420. and p.z<6630.
	if not parts:_request(close)
	if not close or not parts or not b.world.get("places"):
		if room and room.visible:room.visible=false
		return
	_install(b)
	if not room.visible:room.visible=true
	if not b.basin.id:b.basin._lights(b)
	var night=b.cutter.last_night
	for j in columns.size():
		var base=W.BEACONS[j]
		var near=base.distance_squared_to(p)<461.*461.
		var node=columns[j]
		if node.visible!=near:node.visible=near
		if not near:continue
		var t=b._clock+j*1.782
		node.position.y=-8.046+b._wave_at(base)
		node.rotation=Vector3(.045*cos(t*.771),.072*sin(t*.372)+j*.614,.048*sin(1.236*t))
		var current=w.op==j
		var lamp=lights[j]
		var on=1 if j in w.served or (current and w.progress>=1.) else 0
		if last_status[j]!=on or current:
			last_status[j]=on
			lamps[j].set_instance_shader_parameter("power",maxf(on,w.progress if current else .0))
			lamp.light_color=Color("79fdd9" if on else "fd942d")
		var lit=night>.127 and base.distance_squared_to(p)<118.*118.
		if lamp.visible!=lit:lamp.visible=lit
		if lit:lamp.light_energy=night*((3.96 if on else .201)+.791*maxf(.0,sin(2.73*t)))
	_operate(w,b)

func look(w,b,dt):
	if not w.active:return
	var target=b.pos
	var eye=b.pos
	var fov=52.
	if w.mode==0:
		var mark=W.BEACONS[w.op]
		var along=b.pos-mark
		along.y=.0
		if along.length_squared()<.01:along=Z
		along=along.normalized()
		target=mark+UP*1.371
		var orbit=sin(.42*w.timer+.241*w.op)*.276
		var forward=along.rotated(UP,orbit)
		eye=mark+forward*6.134+UP*3.769
		fov=45.
	else:
		var vessel=b.fleet[b.port]
		var near=.0
		if w.mode==2:near=smoothstep(1.37,2.42,w.landing)
		else:near=smoothstep(.0,1.342,w.landing)
		var chase=Vector3(5.997,3.724,5.817)
		var inspection=Vector3(3.726,2.211,4.636)
		if w.mode==2 and w.op==6:inspection=Vector3(3.461,2.995,4.087)
		eye=vessel.global_transform*chase.lerp(inspection,near)
		var hook=Vector3(2.55,.537,2.798)
		if hanging and stage==w.op:hook.y=maxf(.544,hanging.position.y+.115)
		target=vessel.global_transform*Vector3(2.163,.649,2.657).lerp(hook,near)
		fov=lerpf(53.,32.,near)
	var factor=1.-exp(-dt*8.77)
	b.g.cam.global_position=b.g.cam.global_position.lerp(eye,factor)
	b.g.cam.look_at(target)
	b.g.cam.fov=lerpf(b.g.cam.fov,fov,factor)
