extends RefCounted
# A rig owns no simulation state. Close geometry, wheels and labels are
# retained in a small pool when a different vehicle takes their place.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Job=Flow.Job
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const COLORS=["e2e3dd","989e9c","557995","373c48","822932","29504d","cdc8b7","4e545d","eaece7","ccd1d4","273449"]
const WHEELS=[[-2.782,2.838],[-1.432,1.378],[-.6535,.6535],[-.993,.978],[-1.432,1.378]]
const TRACK=[1.142,.853,.0,.518,.853]
const NAMES=["1路公交","家用车","外卖电瓶车","农用三轮","巡逻车"]
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var kind
var job=0
var pool=0
var van=false
var meter
var prefix=""
var equipment=""
var spray
var pump=-1.
var bus=false
var patrol=false
var light=false
var root=Node3D.new()
var detail
var shell
var beacon
var interior
var wheel
var wiper=[]
var needles=[]
var last_wipe=-INF
var rolled=-INF
var angle=INF
var proxy
var contact
var beam
var reverse_beam
var far_head=false
var last_soil=.0
var plate=[]
var windows=[]
var doors=[]
var tires=[]
var labels=[]
var crew=[]
var seat_display
var nav
var lit=[]
var serial=-999
var last_color=-1
var last_plate=-999
var last_sign=-999
var closing=false
var line_id=-1
var last_lights=Vector4.INF
var last_cabin=-1
var last_speed=-88
var door_state=-1.
var far
var data

func _init(view,role,task=0,channel=0):
	kind=role
	job=task
	pool=channel
	van=job in Job.VAN
	prefix=Job.body_key(job)
	if not prefix.is_empty():prefix+="_"
	equipment=Job.load_key(job)
	bus=kind==Flow.BUS
	patrol=kind==Flow.PATROL
	light=kind in [Flow.TRIKE,Flow.RIDER]
	root.name=NAMES[kind] if job==Job.NONE else Job.NAMES[job]
	view.parent.add_child(root)
	data=view.resource(kind,true,job)
	far=view.part(root,data,prefix+"far")
	if not equipment.is_empty():
		var kit=view.part(far,data,equipment+"_low")
		kit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lit.append(far)
	if patrol:
		beacon=view.part(root,data,"beacon",Vector3(.0,1.604,.021))
		lit.append(beacon)

func _near(view):
	detail=Node3D.new()
	root.add_child(detail)
	shell=view.part(detail,data,prefix+"body")
	if not equipment.is_empty():view.part(detail,data,equipment)
	if job!=Job.NONE:meter=Job.wear(job,view,detail)
	if job==Job.SPRINKLER:spray=Job.nozzles(view,detail)
	lit.append(shell)
	if data.has_meta("glass"):windows.append(view.part(detail,data,"glass",Vector3.ZERO,true))
	if data.has_meta("inside"):interior=view.part(detail,data,"inside")
	var axle=WHEELS[kind]
	for i in 2:
		var single=kind==Flow.RIDER or (kind==Flow.TRIKE and i==0)
		for s in ([1.] if single else [-1.,1.]):
			var x=.0 if single else TRACK[kind]*s
			var p=Vector3(x,Flow.TYRES[kind],axle[i])
			var tire=view.part(detail,data,"wheel",p)
			tires.append({"node":tire,"side":s,"front":i==0,"at":p})
	if bus:
		for z in [-3.914,.978]:
			for side in [-1.,1.]:
				var leaf=view.part(detail,data,"leaf")
				var glass=view.part(detail,data,"leaf_glass",Vector3.ZERO,true)
				windows.append(glass)
				doors.append({"body":leaf,"glass":glass,"side":side,"z":z})
		view.part(detail,data,"grips")
	elif not light:
		wheel=view.part(detail,data,"steer",Vector3(-.414,1.199,-1.779) if van else Vector3(-.392,.839,-.541))
		if data.has_meta("needle"):
			for s in [-1.,1.]:
				var gauge=Vector3(-.397+.092*s,.884,-.747)
				needles.append(view.part(detail,data,"needle",gauge))
	if data.has_meta("wiper"):
		for j in 2:
			var blade=view.part(detail,data,"wiper")
			blade.custom_aabb=AABB(Vector3(-1.25,1.,-5.29),Vector3(2.5,1.413,.551)) if bus else AABB(Vector3(-.831,.867,-1.42),Vector3(1.662,.664,.897))
			if van:blade.custom_aabb=AABB(Vector3(-.799,1.141,-2.323),Vector3(1.598,.791,.448))
			wiper.append(blade)
	if data.has_meta("bars"):
		wheel=view.part(detail,data,"bars",Vector3(.0,.0,WHEELS[kind][0]))
	if light:
		last_lights=Vector4.INF
		return
	for s in [-1.,1.]:
		var p=Vector3(.0,.403,5.205*s) if bus else Vector3(.0,.441 if s<.0 else .538,(2.373 if van else 2.388)*s)
		var a=PI if s<.0 else .0
		plate.append(view.label(detail,"",p,a,.079,"152627",17.4))
		if bus:
			labels.append(view.label(detail,"1路  金桂苑  ·  澄湾广场  环线",Vector3(.0,2.582,5.184*s),a,.131,"ffbc47",53.))
	if bus:
		seat_display=view.label(detail,"",Vector3(.0,2.321,-3.354),.0,.108,"dff686",19.)
		labels.append(view.label(detail,"澄 湾 公 交",Vector3(1.273,.792,-.86),PI*.5,.112,"e6f5e9",28.))
		labels.append(view.label(detail,"澄 湾 公 交",Vector3(-1.273,.792,-.862),-PI*.5,.112,"e6f5e9",28.))
	elif patrol:
		for s in [-1.,1.]:
			labels.append(view.label(detail,"巡   逻",Vector3(.917*s,.673,-.423),PI*.5*s,.152,"172e50",28.))
	elif job==Job.NONE:
		nav=view.label(detail,"",Vector3(.0,.838,-.667),.0,.056,"cceadb",4.8)
	last_lights=Vector4.INF
	last_cabin=-1
	last_color=-1

func _plate(v):
	last_plate=v.serial
	var code="澄A·D%05d"%posmod((v.serial+161)*2371+712,100000)
	if job==Job.SCHOOL:code="澄A·%04d学"%posmod(v.serial*1717,10000)
	if meter:meter.visible=v.serial%3==0
	if patrol:code="澄A·%04d警"%posmod(v.serial*1237,10000)
	for item in plate:item.text=code

func _shape():
	proxy=StaticBody3D.new()
	proxy.name="VehicleEnvelope"
	proxy.collision_layer=0
	proxy.collision_mask=0
	proxy.set_meta("traffic",true)
	var collider=CollisionShape3D.new()
	var body=BoxShape3D.new()
	var h=2.61 if bus else ((1.931 if job==Job.SPRINKLER else 2.169) if van else (1.076 if light else 1.188))
	body.size=Vector3(Flow.WIDTHS[kind]*1.921,h,Flow.HALVES[kind]*1.94)
	collider.shape=body
	collider.position.y=h*.5+.158
	proxy.add_child(collider)
	root.add_child(proxy)

func _headlight():
	beam=SpotLight3D.new()
	beam.name="近光"
	beam.position=Vector3(.0,.794,-2.317)
	beam.rotation.x=-.064
	beam.light_color=Color("e1f2ff")
	beam.light_energy=3.22
	beam.spot_angle=33.4
	beam.spot_attenuation=1.46
	beam.spot_range=41.
	beam.shadow_enabled=false
	root.add_child(beam)
	reverse_beam=SpotLight3D.new()
	reverse_beam.name="倒车灯"
	reverse_beam.position=Vector3(.0,.881,2.395)
	reverse_beam.rotation=Vector3(-.276,PI,.0)
	reverse_beam.light_color=Color("f1faff")
	reverse_beam.light_energy=1.56
	reverse_beam.spot_angle=52.04
	reverse_beam.spot_attenuation=1.05
	reverse_beam.spot_range=10.2
	reverse_beam.shadow_enabled=false
	reverse_beam.visible=false
	root.add_child(reverse_beam)

func _head(v):
	if not beam:_headlight()
	beam.visible=v.beam
	reverse_beam.visible=v.tour.reverse
	var long_range=v.tour.bright()
	if far_head!=long_range:
		far_head=long_range
		beam.spot_range=96. if far_head else 41.
		beam.spot_angle=19.74 if far_head else 33.4
		beam.light_energy=6.24 if far_head else 3.22
	# A little rack tracking helps read the next bend without moving
	# a full set of shadow casters through each roadside scene.
	beam.rotation=Vector3((-.024 if far_head else -.064)-v.brake_pitch*.86,-v.turn*.278,.0)

func park_lights():
	if beam:beam.visible=false
	if reverse_beam:reverse_beam.visible=false

func _occupants(view,v,show_driver):
	if crew.is_empty():view.occupants(root if light else detail,kind,crew,job)
	for j in crew.size():
		var n=crew[j]
		n.visible=show_driver or j>0
		if job==Job.CAB and j==1:n.visible=v.serial%3!=0
		var turn=minf(.44,absf(v.turn))*signf(v.turn)
		if light:
			n.rotation.y=-turn*.109
			n.rotation.z=-turn*.262
		elif bus:
			n.rotation.x=(.004 if j==0 else .011)*sin(view.clock*2.12+j*4.723)
			n.rotation.z=turn*(.004 if j==0 else .039)

func paint(v):
	var tone=Color(COLORS[v.tint]).srgb_to_linear()
	if not Job.HUES[job].is_empty():tone=Color(Job.HUES[job]).srgb_to_linear()
	if patrol:tone=Color("eceff1").srgb_to_linear()
	var param=Vector4(tone.r,tone.g,tone.b,1.-last_soil)
	far.set_instance_shader_parameter("paint",param)
	if shell:shell.set_instance_shader_parameter("paint",param)
	last_color=v.tint

func _rolling(v,close):
	if v.serial>=0 and serial==v.serial and v.distance==rolled and angle==v.turn:return
	rolled=v.distance
	angle=v.turn
	for t in tires:
		var steer=-v.turn if t.front else .0
		if t.front and not light:
			var curve=tan(steer)/v.axle
			steer=atan(v.axle*curve/(1.+curve*t.at.x))
		var orient=Basis(UP,steer+(PI if t.side<.0 else .0))
		var spin=Basis(X,wrapf(-v.distance*t.side/v.radius,-PI,PI))
		t.node.basis=orient*spin
		if v.serial<0:
			var index=(0 if t.side<.0 else 2)+(0 if t.front else 1)
			var foot=v.surface_gaps[index]
			var correction=sin(v.slope+v.brake_pitch)*t.at.z-sin(v.bank)*t.at.x
			t.node.position=t.at+UP*clampf(foot+correction-v.heave,-.111,.111)
		else:t.node.position=t.at
	if wheel:
		if light:wheel.rotation.y=-v.turn
		elif close:wheel.rotation=Vector3(-.302,.0,-v.turn*7.69)

func _washing(view,v,occupied):
	if wiper.is_empty():return
	var rate=smoothstep(.047,.72,view.wet)
	var phase=fposmod(view.clock*(5.18+1.76*rate)+absf(v.serial)*.941,TAU+6.913*(1.-rate))
	var travel=(.5-.5*cos(minf(TAU,phase)))*smoothstep(.016,.113,view.wet) if v.serial>=0 or occupied else .0
	var sweep=1.331-1.523*travel if bus else -(.019+1.431*travel)
	if absf(last_wipe-sweep)<.0001:return
	last_wipe=sweep
	for j in 2:
		var pivot=(-.114 if j==0 else .868) if bus else (.012 if j==0 else .648)
		if van:pivot=.037 if j==0 else .714
		wiper[j].set_instance_shader_parameter("sweep",Vector2(pivot,sweep))
	if not windows.is_empty():
		var channel=3. if van else 2. if bus else (1. if v.serial>=0 or occupied else .0)
		windows[0].set_instance_shader_parameter("cleared",Vector2(channel,sweep if bus else -sweep))

func _bus(v,view):
	if line_id!=v.corridor:
		line_id=v.corridor
		last_sign=-999
		var tint=Color(v.path.color).srgb_to_linear() if line_id else Color.BLACK
		var param=Vector4(tint.r,tint.g,tint.b,1. if line_id else .0)
		for item in lit:item.set_instance_shader_parameter("livery",param)
		var route="%d 路   %s  城际客运"%[line_id,v.path.title] if line_id else "1路  金桂苑  ·  澄湾广场  环线"
		for j in 2:labels[j].text=route
		for j in [2,3]:labels[j].text="澄 湾 城 乡" if line_id else "澄 湾 公 交"
	var close_soon=v.wait>.0 and v.wait<1.317 and v.guest<=.0
	if close_soon and not closing and serial==v.serial:view.doors(root.position)
	closing=close_soon
	var stage=2 if closing else int(v.wait>.0)
	if last_sign!=v.station*3+stage:
		last_sign=v.station*3+stage
		var name=v.path.names[v.station] if v.corridor else Stops.NAMES[v.station]
		seat_display.text="请留意关门" if closing else ("到站  " if v.wait>.0 else "下站  ")+name
		seat_display.modulate=Color("ffbd71" if closing else "dff686")
	if is_equal_approx(v.door,door_state):return
	var slide=smoothstep(.18,1.,v.door)
	var jut=smoothstep(.0,.263,v.door)
	for door in doors:
		var p=Vector3(1.251+.167*jut,.0,door.z+door.side*(.286+.594*slide))
		door.body.position=p
		door.glass.position=p
	var open=v.door>.151
	if v.serial==serial and open!=(door_state>.151):view.hiss(root.position)
	door_state=v.door

func sync(view,v,distance,occupied,riding,cabin):
	if not root.visible:root.visible=true
	var own=v.serial<0
	if own:
		root.position=v.pos+UP*(.035+v.heave+v.bounce)
		root.rotation=Vector3(v.slope+v.brake_pitch,v.yaw,v.bank+v.lean)
	else:
		root.position=Vector3(v.p.x,v.elevation+.035,v.p.y)
		root.rotation=Vector3(v.grade,atan2(-v.f.x,-v.f.y),v.crossfall)
		if bus and v.serial!=serial:root.scale=preload("res://scripts/east29_traffic_service.gd").SCALE if v.corridor else Vector3.ONE
	if distance<82. and not contact:contact=view.contact(root,kind)
	if contact:
		contact.visible=distance<82.
		if own:
			contact.position.y=-v.bounce
			contact.rotation=Vector3(-v.brake_pitch,.0,-v.lean)
		else:
			contact.position.y=.0
			contact.rotation=Vector3.ZERO
	if own and occupied:_head(v)
	elif beam:park_lights()
	if light:_occupants(view,v,true)
	var nearby=distance<(68. if bus else (47. if light else 52.))
	if nearby:
		if not detail:_near(view)
		if not detail.visible:detail.visible=true
		var close=distance<(41. if bus else 28.)
		_rolling(v,close)
		if interior and interior.visible!=close:interior.visible=close
		if close:
			if not light and v.serial!=last_plate:_plate(v)
			if meter and occupied:meter.visible=false
			if not light:_occupants(view,v,not own or (occupied and not cabin))
		elif not light and not crew.is_empty():
			for n in crew:n.visible=false
		if bus:_bus(v,view)
		if spray:
			spray.visible=distance<39. and distance>7.5 and view.wet<.19 and view.night<.67 and v.speed>1.89 and not v.brake and absf(v.turn)<.104
			if spray.visible and absf(v.speed-pump)>.13:
				pump=v.speed
				spray.set_instance_shader_parameter("pump",pump)
		if not light and (close or not is_finite(last_wipe)):_washing(view,v,occupied)
		if not needles.is_empty() and close:
			var rpm=absf(v.speed)
			needles[0].rotation.z=2.304-4.608*clampf((.113+.614*minf(1.,rpm/10.)+.138*sin(rpm*.743)) if occupied or not own else .0,.0,1.)
			needles[1].rotation.z=2.304-4.608*clampf(rpm*3.6/160.,.0,1.)
		if nav:
			nav.visible=occupied and cabin and not preload("res://scripts/east29_traffic_route.gd").mapped(v.p)
			if nav.visible:
				var km=roundi(absf(v.speed)*3.6)
				if km!=last_speed:
					nav.text="%03d  km/h"%km
					last_speed=km
		var seated=int(occupied and cabin)
		if last_cabin!=seated:
			last_cabin=seated
			for glass in windows:glass.set_instance_shader_parameter("seated",float(seated))
	elif detail and detail.visible:detail.visible=false
	if far.visible==nearby:far.visible=not nearby
	var soil=snappedf(v.tour.dust,.04) if own else .0
	if last_color!=v.tint or soil!=last_soil:
		last_soil=soil
		paint(v)
	var power=1.
	var auxiliary=float(v.warning)
	if own:
		power=(1.63 if v.tour.bright() else 1.) if occupied and v.beam else .0
		auxiliary=-1. if occupied and v.tour.reverse else .0
	var status=Vector4(float(v.brake),power,float(v.lights),auxiliary)
	if status!=last_lights:
		for item in lit:item.set_instance_shader_parameter("lights",status)
		last_lights=status
	var solid=not riding and distance<14. and (own or v.speed<4.)
	if solid and not proxy:_shape()
	if proxy and proxy.collision_layer!=int(solid):proxy.collision_layer=int(solid)
	if proxy and (serial!=v.serial or not proxy.has_meta("vehicle")):proxy.set_meta("vehicle",v.serial)
	serial=v.serial

func retire():
	if proxy:proxy.collision_layer=0
	park_lights()
	root.visible=false
	serial=-999
	line_id=-1
	last_plate=-999
	last_wipe=-INF
	door_state=-1.
