extends RefCounted
const MATERIALS=preload("res://assets/east29_traffic/road_materials.tres")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Rig=preload("res://scripts/east29_traffic_rig.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const MODELS=["bus","sedan","rider","trike","sedan"]
const ASSETS="res://assets/east29_traffic/"
const UP=Vector3.UP
const Z=Vector3.BACK
const FAR=208.
var w
var g
var parent=Node3D.new()
var finish=MATERIALS.get_meta("finish").duplicate()
var glass=MATERIALS.get_meta("glass").duplicate()
var font
var wet=.0
var night=.0
var clock=.0
var resources={}
var pending={}
var last_wet=-1.
var last_night=-1.
var rig_budget=0
var rigs={}
var inactive={}
var sprinkler
var unused=[]
var stations={}
var arrivals={}
var timetable=.0
var halts={}
var motors=[]
var paused=false
var busy=false
var ambient=[]
var siren
var cooldown=.0
var quiet=.0
var alarm=.0
var sounds={}
var crew_pack
var crew_pending=false
var driver
var dashboard
var passage
var repeaters
var shadows={}

func _init(world):
	w=world
	g=w.g
	font=w.places.k.font
	parent.name="澄湾公交与车流"
	w.root.add_child(parent)
	# Tiny physics envelopes live with the simulation. Thread the larger
	# visual bundles so crossing a streaming boundary never loads an
	# entire fleet synchronously. Local seats and nearby cars still win.
	for key in ["sedan","bus","trike","rider","station","halt","van"]:_request(key)
	# Imported avatar textures can be cold after a fresh launch. Vehicle
	# shells never wait on them, and the same maps are shared by all rigs.
	var path=ASSETS+"crew.res"
	if ResourceLoader.has_cached(path):crew_pack=load(path)
	else:crew_pending=ResourceLoader.load_threaded_request(path)==OK

func _request(key):
	var path=ASSETS+key+".res"
	if ResourceLoader.has_cached(path):
		resources[key]=load(path)
		return
	if ResourceLoader.load_threaded_request(path)==OK:pending[key]=path

func city_ready():
	for key in ["streets","walk"]:
		if not resources.has(key) and not pending.has(key):_request(key)
	if not repeaters and resources.has("walk"):
		repeaters=preload("res://scripts/east29_traffic_signals.gd").new(parent,resources)
	return resources.has("streets")

func _bundle(key,urgent=false):
	if resources.has(key):return resources[key]
	if pending.has(key):
		var path=pending[key]
		var status=ResourceLoader.load_threaded_get_status(path)
		if not urgent and status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return null
		pending.erase(key)
		if status==ResourceLoader.THREAD_LOAD_LOADED or status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			resources[key]=ResourceLoader.load_threaded_get(path)
			return resources[key]
	if not urgent:return null
	var path=ASSETS+key+".res"
	if not ResourceLoader.exists(path):return null
	resources[key]=load(path)
	return resources[key]

func poll_assets():
	if not pending.is_empty():
		for key in pending.keys():_bundle(key)
	if not crew_pending:return
	var path=ASSETS+"crew.res"
	var stage=ResourceLoader.load_threaded_get_status(path)
	if stage==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	crew_pending=false
	if stage==ResourceLoader.THREAD_LOAD_LOADED:crew_pack=ResourceLoader.load_threaded_get(path)

func resource(kind,urgent=true,job=0):return _bundle("van" if job in Flow.Job.VAN else MODELS[kind],urgent)

func part(owner,bundle,key,p=Vector3.ZERO,window=false):
	var mesh=MeshInstance3D.new()
	mesh.name=key
	mesh.mesh=bundle.get_meta(key)
	mesh.position=p
	mesh.material_override=glass if window else finish
	if window or key in ["far","grips","inside","steer","wiper"]:
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(mesh)
	return mesh

func contact(owner,kind):
	if not shadows.has(kind):
		var mat=MATERIALS.get_meta("contact").duplicate()
		var half=Flow.HALVES[kind]
		var width=Flow.WIDTHS[kind]
		var rear=Rig.TRACK[kind]
		var front=.0 if kind==Flow.TRIKE else rear
		var footprint=Vector2(.134,.262)*(Flow.TYRES[kind]/.341)
		if kind==Flow.TRIKE:footprint.x=.116
		if kind==Flow.RIDER:footprint.x=.087
		mat.set_shader_parameter("chassis",Vector2(width,half))
		mat.set_shader_parameter("axles",Vector2(Rig.WHEELS[kind][0],Rig.WHEELS[kind][1]))
		mat.set_shader_parameter("track",Vector2(front,rear))
		mat.set_shader_parameter("patch",footprint)
		mat.set_shader_parameter("strength",.434 if kind==Flow.RIDER else .698)
		mat.render_priority=-98
		var bounds=BoxMesh.new()
		bounds.size=Vector3(width*2.+1.094,.638,half*2.+1.108)
		bounds.material=mat
		shadows[kind]=bounds
	var volume=MeshInstance3D.new()
	volume.name="RoadContact"
	volume.mesh=shadows[kind]
	volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volume.visibility_range_end=82.
	owner.add_child(volume)
	return volume

func label(owner,text,p,angle,size,tone,range_end):
	var mark=Label3D.new()
	mark.font=font
	mark.font_size=64
	mark.text=text
	mark.pixel_size=size/64.
	mark.position=p
	mark.rotation.y=angle
	mark.modulate=Color(tone)
	mark.outline_size=0
	mark.double_sided=false
	mark.shaded=false
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visibility_range_end=range_end
	owner.add_child(mark)
	return mark

func _barrier(owner,p,size):
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=size
	collider.position=p
	owner.add_child(collider)

func _station(id):
	var shelter=_bundle("station",true)
	var f=Stops.direction(id)
	var at=Stops.POINTS[id]
	var node=StaticBody3D.new()
	node.name="1路 "+Stops.NAMES[id]
	node.collision_layer=1
	node.collision_mask=0
	node.position=Vector3(at.x,Plan.BASE+.017,at.y)
	node.rotation.y=-f.angle()
	parent.add_child(node)
	part(node,shelter,"body")
	part(node,shelter,"glass",Vector3.ZERO,true)
	_barrier(node,Vector3(.0,1.208,.328),Vector3(.322,2.417,.206))
	_barrier(node,Vector3(-3.71,1.231,1.136),Vector3(6.171,2.447,.165))
	_barrier(node,Vector3(-4.154,.324,.607),Vector3(2.842,.647,.473))
	_barrier(node,Vector3(-3.661,2.681,.205),Vector3(6.419,.152,2.273))
	var post=Node3D.new()
	post.position.z=.328
	node.add_child(post)
	var board=Node3D.new()
	board.position.z=-.532
	node.add_child(board)
	for s in [-1.,1.]:
		var a=PI if s<.0 else .0
		label(post,"1",Vector3(.063*s,2.789,.0),PI*.5*s,.293,"fcf3ca",44.)
		label(post,"澄湾公交",Vector3(.0,2.324,.101*s),a,.164,"176252",58.)
		label(post,Stops.NAMES[id],Vector3(.0,2.078,.101*s),a,.132,"f6f4e8",53.)
		label(post,"1 路   城区环线",Vector3(.0,1.667,.082*s),a,.068,"feedd6",17.)
		label(post,"下一站  "+Stops.NAMES[Stops.next(id)],Vector3(.0,1.457,.083*s),a,.052,"243634",17.)
		label(post,"前门上车  后门下车",Vector3(.0,1.348,.083*s),a,.047,"456655",17.)
		label(post,"全天运营  招手即停",Vector3(.0,1.241,.083*s),a,.047,"456655",17.)
	label(board,"1 路   "+Stops.NAMES[id],Vector3(-1.69,2.134,1.573),PI,.144,"e4f6e9",41.)
	label(board,"公共交通",Vector3(-6.162,2.138,1.579),PI,.125,"ecf4e9",28.)
	label(board,"澄  湾",Vector3(-6.162,1.625,1.572),PI,.161,"277460",26.)
	label(board,"滨水城市  绿色出行",Vector3(-6.162,.519,1.579),PI,.057,"267561",24.)
	var lines=PackedStringArray()
	for j in Stops.NAMES.size():lines.append(Stops.NAMES[posmod(j+id,Stops.NAMES.size())])
	var names=label(board,"\n".join(lines),Vector3(-1.359,1.178,1.569),PI,.071,"234e42",19.)
	names.line_spacing=17
	label(board,"往  "+Stops.NAMES[Stops.next(id)],Vector3(-2.081,1.508,1.568),PI,.085,"27705a",25.)
	label(board,"运营时间\n全天循环\n\n文明候车\n先下后上",Vector3(-2.072,.893,1.568),PI,.081,"536850",17.)
	var led=load(ASSETS+"walk.res")
	if led.has_meta("led"):
		part(node,led,"led")
		arrivals[id]=label(node,"",Vector3(-4.168,2.231,.159),PI,.143,"fbbf56",34.)
	stations[id]=node

func _arrivals(dt,flow,point):
	if not flow:return
	timetable-=dt
	if timetable>.0:return
	timetable=.284
	for id in arrivals:
		if point.distance_squared_to(Stops.POINTS[id])>43.*43.:continue
		var tag=arrivals[id]
		var bus=flow.at_stop(id,false)
		var msg="1 路    "
		if bus:
			if bus.wait<1.317:msg+="即将关门    请勿靠近"
			elif bus.door<.84:msg+="车辆到站    请先下后上"
			else:msg+="前门上车    后门下车"
		else:
			bus=flow.soonest(id)
			var distance=fposmod(flow.main.platforms[id]-bus.s,flow.main.length)
			if distance<22.:msg+="即将进站    请退至线后"
			elif distance<65.:msg+="距本站   %d 米"%ceili(distance)
			else:msg+="距本站约   %d 米"%(ceili(distance*.1)*10)
		if tag.text!=msg:tag.text=msg

func _halt(post):
	var data=_bundle("halt",true)
	var route=post.service.main
	var stop=post.stop
	var node=StaticBody3D.new()
	node.name="%d 路 %s"%[route.line,stop.name]
	node.collision_layer=1
	node.collision_mask=0
	node.position=Vector3(stop.p.x,stop.height+.006,stop.p.y)
	node.rotation.y=-stop.f.angle()
	parent.add_child(node)
	var transfer=Stops.change(route.line,stop.name)
	var open=route.line>108 or (route.line==108 and (Stops.BRANCH.has(stop.name) or stop.site==142))
	var key="change" if open and route.line==108 else "stop_%d"%route.line
	part(node,data,key if data.has_meta(key) else "stop_106")
	_barrier(node,Vector3(.0,1.209,.0),Vector3(.249,2.418,.157))
	_barrier(node,Vector3(-1.631,.489,.747),Vector3(2.083,.69,.436))
	if not open:
		_barrier(node,Vector3(-1.634,1.53,1.08),Vector3(1.941,1.227,.124))
		_barrier(node,Vector3(-1.63,2.252,.463),Vector3(2.336,.119,1.64))
	var next=route.names[Stops.neighbour(route.names,post.id)]
	var other=route.names[Stops.neighbour(route.names,post.id,-1)]
	var side_name="下一站  "+next
	if route.line==103 and stop.site==214 and stop.f.x>.531:side_name="金柑岭  /  海沧港"
	for s in [-1.,1.]:
		var a=PI if s<.0 else .0
		label(node,str(route.line),Vector3(.0,2.019,.103*s),a,.201,"224941",39.)
		label(node,route.title,Vector3(.0,1.814,.117*s),a,.079,"f3f0dd",33.)
		label(node,stop.name,Vector3(.0,1.388,.09*s),a,.116,"fcf6df",44.)
		label(node,side_name,Vector3(.0,1.17,.088*s),a,.064,"284c44",24.)
		label(node,transfer if transfer!="" else "城际客运   全天运行",Vector3(.0,1.023,.088*s),a,.052,"487063",21.)
		label(node,"%d 路"%route.line,Vector3(.067*s,2.522,.0),PI*.5*s,.137,"fff3c8",43.)
	if not open:label(node,"%d 路  %s   ·   %s"%[route.line,route.title,stop.name],Vector3(-1.626,1.62,1.014),PI,.122,"fcf7e5",36.)
	if not open:label(node,other+"    "+stop.name+"    "+next,Vector3(-1.626,1.462,1.009),PI,.061,"2c5347",20.)
	halts[stop.key]=node

func _roadside(country,pos):
	for key in halts:
		var node=halts[key]
		var p=node.position
		var enabled=country!=null and pos.distance_squared_to(Vector2(p.x,p.z))<185.*185.
		if enabled==node.visible:continue
		node.visible=enabled
		node.collision_layer=int(enabled)
	if not country:return
	for post in country.posts:
		if halts.has(post.stop.key):continue
		var d=post.stop.p.distance_squared_to(pos)
		if d<181.*181. and (resources.has("halt") or d<16.*16.):_halt(post)

func _actor(owner,crew,key,hip,scale=1.,headwear=""):
	var base=Node3D.new()
	base.name=key
	base.position=hip
	base.scale=Vector3.ONE*scale
	owner.add_child(base)
	var body=MeshInstance3D.new()
	body.mesh=crew_pack.get_meta(key)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(body)
	var gear=key+"_gear" if headwear.is_empty() else headwear
	if crew_pack.has_meta(gear):part(base,crew_pack,gear)
	crew.append(base)

func occupants(owner,kind,crew,job=0):
	if not crew_pack:return
	match kind:
		Flow.BUS:
			_actor(owner,crew,"bus_driver",Vector3(-.648,.989,-3.748))
			_actor(owner,crew,"traveller",Vector3(-.916,.867,-1.579))
			_actor(owner,crew,"reader",Vector3(.919,1.196,3.022))
		Flow.RIDER:
			_actor(owner,crew,"rider",Vector3(.0,.843,.184),1.,"commuter_gear" if job in [Flow.Job.FLOWERS,Flow.Job.COMMUTER] else "")
		Flow.TRIKE:
			_actor(owner,crew,"trike",Vector3(.0,.932,-.264))
		_:
			if job in Flow.Job.VAN:
				_actor(owner,crew,"sedan_driver",Vector3(-.414,.907,-1.181),.943)
				return
			_actor(owner,crew,"sedan_driver",Vector3(-.398,.606,.036),.847)
			if job==Flow.Job.SCHOOL:_actor(owner,crew,"traveller",Vector3(.398,.606,.036),.846)
			if job==Flow.Job.CAB:_actor(owner,crew,"reader",Vector3(.398,.592,.951),.807)


func _loop(path,volume,spatial=false):
	var voice=AudioStreamPlayer3D.new() if spatial else AudioStreamPlayer.new()
	voice.stream=load("res://assets/"+path).duplicate()
	if voice.stream is AudioStreamOggVorbis:voice.stream.loop=true
	elif voice.stream is AudioStreamWAV:voice.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	voice.volume_db=volume
	voice.stream_paused=paused
	if spatial:
		voice.max_distance=95.
		voice.unit_size=8.7
	parent.add_child(voice)
	return voice

func board(_ride):
	if g.testing:return
	if motors.is_empty():
		for filename in ["idle","rev"]:motors.append(_loop("touring/%s.ogg"%filename,-48.))
	for motor in motors:
		motor.volume_db=-44.
		motor.play()
		motor.stream_paused=paused

func unboard():
	if driver:driver.hide()
	if dashboard:dashboard.mount.visible=false
	for motor in motors:motor.stop()
	for rig in rigs.values():
		rig.park_lights()

func set_paused(value):
	paused=value
	if passage:passage.set_paused(value)
	for voice in motors:voice.stream_paused=value
	for voice in ambient:voice.stream_paused=value
	if siren:siren.stream_paused=value

func _oneshot(name,db,rate,p=null):
	if g.testing or paused:return
	var voice=AudioStreamPlayer.new() if p==null else AudioStreamPlayer3D.new()
	if not sounds.has(name):sounds[name]=load("res://assets/"+name+".wav")
	voice.stream=sounds[name]
	voice.pitch_scale=rate
	voice.volume_db=db
	if p!=null:
		voice.position=p
		voice.unit_size=6.72
		voice.max_distance=30.
	parent.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func chime():
	_oneshot("aviation/bell",-18.,1.368)

func horn():
	if cooldown>.0:return
	cooldown=.428
	if driver:driver.horn()
	_oneshot("aviation/horn",-14.,.897)

func doors(p):
	if p.distance_squared_to(g.player.position)<19.*19.:
		_oneshot("aviation/bell",-23.7,1.714,p)

func hiss(p):
	if quiet>.0 or p.distance_squared_to(g.player.position)>22.*22.:return
	quiet=.742
	_oneshot("aviation/tyres",-22.,1.728,p)

func _audio(dt,flow,ride,cabin,country):
	if g.testing:return
	cooldown-=dt
	quiet-=dt
	if ride and not motors.is_empty():
		var bus=ride.kind==Flow.BUS
		var accel=smoothstep(.0,14.2,absf(ride.speed))
		var rpm=fposmod(absf(ride.speed),9.)/9.
		motors[0].pitch_scale=lerpf(motors[0].pitch_scale,(.557 if bus else .763)+.183*accel,minf(1.,dt*7.6))
		motors[0].volume_db=(-28. if bus else -19.)-accel*12.
		motors[1].pitch_scale=lerpf(motors[1].pitch_scale,(.489 if bus else .799)+.216*accel+.147*rpm,minf(1.,dt*3.9))
		motors[1].volume_db=(-42. if bus else -39.)+accel*(14. if bus else 20.)
	var closest=[INF,INF,INF]
	var chosen=[null,null,null]
	var focus=g.player.position
	for segment in [flow,country]:
		if not segment:continue
		for v in segment.near:
			if v==ride:continue
			var gap=focus.distance_squared_to(Vector3(v.p.x,v.elevation,v.p.y))
			if gap>52.*52.:continue
			for j in closest.size():
				if gap>=closest[j]:continue
				for k in range(2,j,-1):
					closest[k]=closest[k-1]
					chosen[k]=chosen[k-1]
				closest[j]=gap
				chosen[j]=v
				break
	for j in 3:
		var driver=chosen[j]
		if not driver:
			if ambient.size()>j and ambient[j].playing:ambient[j].stop()
			continue
		if ambient.size()<=j:ambient.append(_loop("touring/idle.ogg",-33.,true))
		var sound=ambient[j]
		var level=smoothstep(.0,13.,driver.speed)
		sound.position=Vector3(driver.p.x,driver.elevation+.672,driver.p.y)
		sound.volume_db=-28.+6.7*level-(7. if ride and cabin else .0)
		sound.pitch_scale=.653+.417*level+.073*sin(driver.serial*9.17)
		if not sound.playing:sound.play()
	if flow and flow.patrol.warning:
		var p=flow.patrol.p
		var at=Vector3(p.x,Plan.BASE+1.597,p.y)
		if at.distance_squared_to(focus)<95.*95.:
			if not siren:siren=_loop("alarm.wav",-18.,true)
			siren.position=at
			siren.pitch_scale=.89+.121*sin(clock*6.392)
			siren.volume_db=-16.-(6. if ride and cabin else .0)
			if not siren.playing:siren.play()
			return
	if siren and siren.playing:siren.stop()

func _show(v,at,ride,cabin):
	var pos=v.pos if v.serial<0 else Vector3(v.p.x,v.elevation,v.p.y)
	var d=pos.distance_squared_to(at)
	if d>FAR*FAR:return
	if v.serial<0 and not resources.has("itinerary") and not pending.has("itinerary"):_request("itinerary")
	var rig=rigs.get(v.serial)
	if rig==null:
		var kind=v.kind
		var urgent=v==ride or d<7.*7. or (v.serial<0 and d<26.*26.)
		var job=0 if v.serial<0 else v.job
		if not resource(kind,urgent,job):return
		var pool=kind if job==0 else 4+job
		if not inactive.has(pool):inactive[pool]=[]
		if not inactive[pool].is_empty():rig=inactive[pool].pop_back()
		else:
			if not urgent and rig_budget<=0 and d>69.*69.:return
			rig_budget-=1
			rig=Rig.new(self,kind,job,pool)
		rigs[v.serial]=rig
	rig.sync(self,v,sqrt(d),v==ride,ride!=null,cabin)
	unused.erase(v.serial)

func _retire(id):
	var rig=rigs[id]
	rig.retire()
	inactive[rig.pool].append(rig)
	rigs.erase(id)

func clear():
	if not busy:return
	busy=false
	if repeaters:repeaters.hide()
	if passage:passage.hide()
	for id in rigs.keys():_retire(id)
	for node in stations.values()+halts.values():
		node.visible=false
		node.collision_layer=0
	for voice in ambient:voice.stop()
	if siren:siren.stop()
	unboard()

func _boarding(dt,flow,country,ride,at):
	if not w.get("relay") or not w.relay.get("tailor"):return
	var chosen=ride if ride and ride.kind==Flow.BUS else null
	if not chosen:
		var best=51.*51.
		for local in [flow,country]:
			if not local:continue
			for v in local.near:
				if v.kind!=Flow.BUS or not rigs.has(v.serial):continue
				var gap=at.distance_squared_to(rigs[v.serial].root.position)
				if gap>=best:continue
				best=gap
				chosen=v
	if not chosen:
		if passage:passage.hide()
		return
	if not passage:passage=preload("res://scripts/east29_traffic_passage.gd").new(w,parent)
	passage.step(dt,chosen,rigs[chosen.serial])

func step(dt,flow,cars,ride,cabin,country=null):
	busy=true
	poll_assets()
	wet=clampf(w.weather.wet,.0,1.)
	night=clampf(w.land.night,.0,1.)
	clock=g.clock_s
	rig_budget=5
	if absf(wet-last_wet)>.004 or absf(night-last_night)>.004:
		for mat in [finish,glass]:
			mat.set_shader_parameter("wet",wet)
			mat.set_shader_parameter("night",night)
		last_wet=wet
		last_night=night
	var at=g.player.position
	var pos=Vector2(at.x,at.z)
	for id in Stops.POINTS.size():
		var near=pos.distance_squared_to(Stops.POINTS[id])<FAR*FAR
		if near and not stations.has(id) and (resources.has("station") or pos.distance_squared_to(Stops.POINTS[id])<16.*16.):_station(id)
		if stations.has(id) and stations[id].visible!=near:
			stations[id].visible=near
			stations[id].collision_layer=int(near)
	_arrivals(dt,flow,pos)
	_roadside(country,pos)
	unused=rigs.keys()
	if flow:
		for v in flow.near:_show(v,at,ride,cabin)
		if ride and ride.kind==Flow.BUS and not ride.corridor and not ride in flow.near:_show(ride,at,ride,cabin)
	if country:
		for v in country.near:_show(v,at,ride,cabin)
	if ride and ride.job==Flow.Job.CAB:_show(ride,at,ride,cabin)
	for car in cars:_show(car,at,ride,cabin)
	for id in unused:_retire(id)
	if ride and ride.serial<0:
		if not dashboard:dashboard=preload("res://scripts/east29_traffic_dashboard.gd").new(self)
		if not dashboard.route.network and resources.has("itinerary"):dashboard.route.install(resources.itinerary)
		dashboard.step(dt,rigs[ride.serial].root,ride,cabin)
	if ride and ride.serial<0 and cabin:
		if not driver:driver=preload("res://scripts/east29_traffic_cockpit.gd").new(w)
		driver.step(dt,rigs[ride.serial].root,ride)
	elif driver and driver.held:driver.hide()
	if flow and not repeaters:repeaters=preload("res://scripts/east29_traffic_signals.gd").new(parent,resources)
	if repeaters:repeaters.step(self,flow,ride,at)
	_boarding(dt,flow,country,ride,at)
	_audio(dt,flow,ride,cabin,country)
