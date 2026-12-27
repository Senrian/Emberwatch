extends RefCounted
# Independent dispatch car. It occupies the same road and pools as a city
# taxi but never takes a car out of a circular following queue. The booking
# exists only until drop-off and cannot affect either private parking slot.
const Plan=preload("res://scripts/east29_plan.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Rail=preload("res://scripts/east29_traffic_taxipath.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const SERIAL=9876
const DARK=Color("081d27ed")
const UP=Vector3.UP
const SEATS=[Vector3(.397,1.184,-.041),Vector3(.396,1.182,.894),Vector3(-.386,1.182,.894)]
const SEAT_NAMES=["前排副驾","右后座","左后座"]
enum { WAIT, APPROACH, SELECT, RIDE }
var phase=WAIT
var car=Flow.Vehicle.new()
var rail=Rail.new()
var origin=Rail.ORIGIN
var selected=0
var leaving=false
var age=.0
var recheck=.0
var elapsed=.0
var red=false
var stopped=.0
var tip=""
var eye=Vector3.ZERO
var pull=.0
var arrive_at=Vector2.ZERO
var seat=1
var door=Vector3.ZERO
var pedestrian_gap=INF
var last_check=.0

func _init():
	car.serial=SERIAL
	car.kind=Flow.SEDAN
	car.job=Flow.Job.CAB
	car.half=Flow.HALVES[car.kind]
	car.width=Flow.WIDTHS[car.kind]
	car.axle=Flow.AXLES[car.kind]
	car.radius=Flow.TYRES[car.kind]
	car.limit=13.62
	car.p=Flow.INACTIVE
	car.path=rail

static func stand(w)->Vector3:
	var p=w.g.player.position
	if absf(p.y-Plan.BASE)>1.22 or not Plan.blocks(Vector2(p.x,p.z),10.):return Rail.ORIGIN
	var direction=Vector2(-sin(w.g.yaw),-cos(w.g.yaw))
	var origin=Rail.curb(p,direction)
	if origin==Rail.ORIGIN:return origin
	# A customer facing a shopkeeper keeps that conversation. The street is
	# only offered when the view projects into the traffic lane.
	if w.g.get("ads") or absf(w.g.pitch)>.811:return Rail.ORIGIN
	if w.get("east") and w.east.get("life"):
		if not w.east.life.prompt().is_empty():return Rail.ORIGIN
	return origin

func obstacle():
	return Flow.INACTIVE if phase==WAIT else car.p

func clearance():
	return .0 if phase==WAIT else 1.559

func state():
	return {"phase":phase,"from":origin,"door":door,"target":selected,"s":car.s,"speed":car.speed,"seat":seat,
		"stop_s":rail.stop_s,"stop":rail.stop_at,"duration":elapsed,"leaving":leaving}

func read(saved):
	if not saved is Dictionary:return false
	var a=saved.get("from",Rail.ORIGIN)
	if not a is Vector3 or not Rail.valid(a):return false
	var j=saved.get("target",-1)
	if not j is int or j<0 or j>=Rail.DEST.size():return false
	var old=saved.get("phase",-1)
	if not old is int or old<WAIT or old>RIDE:return false
	var s=saved.get("s",.0)
	if not (s is float or s is int) or not is_finite(s):return false
	var base=saved.get("door")
	if not base is Vector3 or not base.is_finite():return false
	if absf(base.y-Plan.BASE)>1.26 or Vector2(base.x,base.z).distance_squared_to(Rail.walk(a))>11.56:return false
	origin=a
	selected=j
	door=base
	seat=posmod(int(saved.get("seat",1)),SEATS.size())
	car.f=Rail.heading(a)
	car.heading=car.f.angle()
	car.p=Rail.on_lane(a)
	arrive_at=car.p
	phase=SELECT if old!=RIDE else RIDE
	if phase==SELECT:return true
	if not rail.build(a,Rail.DEST[selected]):return false
	var stop=saved.get("stop",Rail.ORIGIN)
	var length=float(saved.get("stop_s",rail.length))
	if not is_finite(length):return false
	if saved.get("leaving",false) and stop is Vector3 and Rail.valid(stop) and length>=s and length<rail.length:
		var near=clampi(rail.distance.bsearch(length),0,rail.points.size()-1)
		if rail.points[near].distance_squared_to(Rail.on_lane(stop))<3.91:
			rail.stop_at=stop
			rail.stop_s=length
			leaving=true
	elapsed=clampf(float(saved.get("duration",.0)),.0,43200.)
	if not is_finite(elapsed):return false
	car.s=clampf(s,.0,rail.stop_s)
	rail.sample(car)
	car.speed=clampf(float(saved.get("speed",.0)),.0,car.ceiling)
	return is_finite(car.speed)

func begin(t,at,loaded=false):
	var g=t.g
	t._scene()
	t._network()
	t.flow.hired=car
	if not loaded:
		origin=at
		door=g.player.position
		arrive_at=Rail.on_lane(origin)
		car.f=Rail.heading(origin)
		car.heading=car.f.angle()
		var dest=-1
		if t.w.get("east") and t.w.east.get("atlas"):dest=t.w.east.atlas.destination-201
		selected=dest if dest>=0 and dest<6 else 0
		if Rail.estimate(origin,Rail.DEST[selected])<23.:selected=posmod(selected+1,Rail.DEST.size())
	t.ride=car
	t.driving=false
	t.active=true
	t.w.binoculars=false
	t.w.in_water=false
	t.w.rivers.depth=.0
	t.w.wayhouse.cancel()
	t.cabin=true
	g.player.velocity=Vector3.ZERO
	g.run=.0
	g.ads=false
	g.burst=0
	g.reload_time=.0
	g.arms.visible=false
	t.look=.0
	t.pitch=-.087
	t.glance=.0
	t.view.board(car)
	if phase!=RIDE:
		g.player.position=door
		eye=door+UP*1.59
	else:_recenter(t)
	if not loaded:
		g.notice("已招手    /    看车顶的出租灯，靠边后选目的地。",2.2)
	else:
		t.dim=.312
		pose(t)
	t.view.step(.0,t.flow,t.cars,car,t.cabin)

func _free(t,a:Vector2,b:Vector2):
	for group in [t.flow.near,t.cars]:
		for v in group:
			if v.p.distance_squared_to(a)>48.*48.:continue
			var side=absf(v.f.cross(car.f))
			var along=absf(v.f.dot(car.f))
			var offset=v.p-a
			if absf(offset.cross(car.f))>car.width+v.width*along+v.half*side+.398:continue
			var half=car.half+v.half*along+v.width*side+1.17
			if offset.dot(car.f)<-half-v.speed*.907 or (v.p-b).dot(car.f)>half:continue
			return false
	return true

func _dispatch(t):
	var before=Rail.next_node(origin,false)
	var gap=Rail.center(origin).distance_to(Plan.grid(before.x,before.y))
	var main=Rail.width(origin)>5.
	for length in [17.2,11.3,6.11]:
		var run=minf(gap-11.35,length)
		var side=.475 if main else .663
		var p=arrive_at-car.f*run-Rail.right(car.f)*side
		if not _free(t,p,arrive_at):continue
		car.p=p
		pull=run
		car.speed=minf(6.31,sqrt(5.12*run))
		car.lights=1
		phase=APPROACH
		age=.0
		return

func _approach(t,dt):
	var gap=(arrive_at-car.p).dot(car.f)
	car.speed=minf(car.speed,sqrt(maxf(.0,6.34*gap)))
	car.brake=gap<6.51
	var moved=minf(gap,maxf(.26,car.speed)*dt)
	gap-=moved
	var x=.475 if Rail.width(origin)>5. else .663
	car.p=arrive_at-car.f*gap-Rail.right(car.f)*x*smoothstep(.0,pull,gap)
	car.distance+=moved
	car.heading=car.f.angle()+.63*x*sin(PI*gap/pull)/maxf(4.,pull)
	car.turn=.077*sin(TAU*gap/pull)
	if gap>.018:return
	car.p=arrive_at
	car.turn=.0
	car.heading=car.f.angle()
	car.speed=.0
	car.lights=0
	phase=SELECT
	age=.0
	tip=""
	t.view.chime()

func _choose(t,j):
	selected=posmod(j,Rail.DEST.size())
	tip=""
	t.g.sound("click",-17,1.042)

func _board(t):
	var target=Rail.DEST[selected]
	if Rail.estimate(origin,target)<23.:
		tip="这里离目的地太近，换个地方吧。"
		return
	if not rail.build(origin,target):
		tip="这边路口无法接到目的地，换个地方吧。"
		return
	phase=RIDE
	age=.0
	car.s=.0
	car.speed=.0
	car.brake=false
	rail.sample(car)
	t.cabin=true
	_recenter(t)
	t.dim=.324
	t.g.sound("load",-11,1.174)
	t.g.notice("去"+Rail.NAMES[selected]+"    /    路程约 %d 米"%roundi(rail.length),2.22)
	pose(t)
	t.g.save()

func _recenter(t):
	t.look=-.316 if t.cabin and seat==1 else (.267 if t.cabin and seat==2 else .0)
	t.pitch=-.085 if t.cabin else -.226
	t.glance=.0

func _cancel(t,reason):
	var g=t.g
	g.player.position=door
	t.stop()
	g.yaw=atan2(-car.f.x,-car.f.y)+PI*.5
	g.update_cam()
	g.notice(reason)
	g.save()

func key(t,code):
	if phase!=RIDE:
		if code==KEY_BACKSPACE or code==KEY_Q:
			_cancel(t,"取消招车")
			return true
		if code==KEY_A or code==KEY_LEFT:_choose(t,selected-1)
		elif code==KEY_D or code==KEY_RIGHT:_choose(t,selected+1)
		elif code>=KEY_1 and code<=KEY_9:_choose(t,code-KEY_1)
		elif code in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:
			if phase==SELECT:_board(t)
			else:tip="车子还没停稳，请稍候。"
		return true
	match code:
		KEY_V:
			t.cabin=not t.cabin
			_recenter(t)
			t.g.sound("click",-11)
			pose(t)
		KEY_SPACE:
			t.cabin=true
			seat=posmod(seat+1,SEATS.size())
			_recenter(t)
			t.g.sound("step",-15)
			pose(t)
		KEY_R:_finish(t,true)
		KEY_E:
			if leaving:
				leaving=false
				rail.stop_s=rail.length
				rail.stop_at=rail.end
				t.g.notice("继续前往"+Rail.NAMES[selected])
			else:
				var after=car.s+car.speed*car.speed/(2.*Rail.DECEL)
				leaving=rail.early(after)<rail.length-.41
				t.g.notice("准备靠边    /    再按 E 取消" if leaving else "临近目的地，司机正在找位置停车")
	return true

func _drop_point(t):
	# Use the footway on the correct side of the street. Never put the
	# player directly on a zebra crossing, bus stop or adjacent traffic lane.
	var marker=rail.stop_at
	var f=Rail.heading(marker)
	var n=Rail.right(f)
	var door_at=Rail.walk(marker)
	for side in [.0,.669,-.347,1.265]:
		for offset in [.0,.812,-.812,1.827,-1.827,3.981,-3.981,6.144,-6.144]:
			var p=door_at+n*side+f*offset
			var post=Stops.POINTS[Stops.nearest(p)]
			if post.distance_squared_to(p)<9.*9.:continue
			var q=Vector3(p.x,Plan.BASE+.193,p.y)
			if t.w.get("east") and t.w.east.get("props") and t.w.east.props.contains(q,.574):continue
			if t.flow.community and t.flow.community.people_near(q,1.075):continue
			var busy=false
			var passenger=Vector3(p.x,Plan.BASE+1.,p.y)
			for v in t.cars:
				if absf((p-v.p).dot(v.f))<v.half+.57 and absf((p-v.p).cross(v.f))<v.width+.588:
					busy=true
					break
			if busy:continue
			t.query.from=passenger-UP*.763
			t.query.to=passenger+UP*.831
			var space=t.g.get_world_3d().direct_space_state
			if not space.intersect_ray(t.query).is_empty():continue
			t.query.from=passenger-Vector3(n.x,.0,n.y)*.917
			t.query.to=passenger+Vector3(n.x,.0,n.y)*.487
			if not space.intersect_ray(t.query).is_empty():continue
			return q
	return null

func _finish(t,skip=false):
	var position=_drop_point(t)
	if position==null:
		t.g.notice("下车位置有障碍，司机正在找另一处路边")
		if rail.stop_s<rail.length-.51:
			rail.early(rail.stop_s)
			return
		# The public forecourt is a configured and reserved arrival point.
		if selected<6:
			var sites=preload("res://scripts/east29_sites.gd")
			position=sites.arrival(t.w,201+selected)
		else:
			var point=Rail.walk(rail.stop_at)+Rail.right(Rail.heading(rail.stop_at))*1.5
			position=Vector3(point.x,Plan.BASE+.198,point.y)
	var f=Rail.heading(rail.stop_at)
	var direction=Rail.right(f)
	if not leaving and selected>=6:direction=f
	t.g.player.position=position
	t.stop()
	t.g.yaw=atan2(-direction.x,-direction.y)
	t.g.update_cam()
	t.dim=.353 if skip else .273
	t.g.sound("step",-9,1.0)
	t.view.chime()
	var name="途中下车" if leaving else Rail.NAMES[selected]
	var note=Rail.NOTES[selected] if not leaving else "已在路边停稳"
	t.g.notice("出租    /    "+name+"    ·    "+note,3.3)
	t.g.save()

func _humans(t):
	pedestrian_gap=INF
	if not t.flow.community:return
	if t.flow.walkers.ready:
		pedestrian_gap=t.flow.walkers.space(car,car.f,rail)
		return
	for d in [1.26,3.48,5.72,8.02,10.23,12.61,14.812,17.13,19.41,21.83,24.08,26.4]:
		if d>maxf(7.,car.speed*2.09+3.):break
		var p=car.p+car.f*(car.half+d)
		if t.flow.community.people_near(Vector3(p.x,Plan.BASE,p.y),1.731):
			pedestrian_gap=maxf(.0,d-2.413)
			return

func _ahead(t):
	var free=INF
	# An unprotected left turn crosses opposing traffic. Wait on our
	# own side until there is time for the entire car to clear the arc.
	if rail.next<rail.turns.size():
		var node=rail.turns[rail.next]
		var offset=node.at-car.s
		if node.turn<0 and offset>.0 and offset<32.:
			var incoming=Rail.DIR[node.dir]
			for v in t.flow.near:
				if v.f.dot(incoming)>-.743:continue
				var d=v.p-node.p
				var x=d.dot(incoming)
				if x< -v.half-1.32 or x>v.half+maxf(10.22,3.45*v.speed):continue
				if absf(d.cross(incoming))>7.34:continue
				free=maxf(.0,offset-car.half-1.66)
				break
	for group in [t.flow.near,t.cars]:
		for v in group:
			var delta=v.p-car.p
			if delta.length_squared()>56.*56.:continue
			var front=delta.dot(car.f)
			if front<.0:continue
			var dot=v.f.dot(car.f)
			var cross=absf(v.f.cross(car.f))
			var across=absf(delta.cross(car.f))
			if across<car.width+v.width*absf(dot)+v.half*cross+.251:
				free=minf(free,maxf(.0,front-car.half-v.half*absf(dot)-v.width*cross-1.122))
			elif cross>.71 and front>car.half and front<26.:
				var closing=delta.dot(v.f)
				var arrival=front/maxf(3.5,car.speed)
				if closing<.0 and -closing<v.half+v.speed*minf(2.,arrival+.476):
					free=minf(free,maxf(.0,front-car.half-v.width-1.59))
	return free

func _advance(t,dt):
	last_check-=dt
	if last_check<=.0:
		last_check=.072
		_humans(t)
	var gap=rail.stop_s-car.s
	var lamp=rail.signal_gap(car,t.g.clock_s)
	red=lamp<43.
	var clear=minf(pedestrian_gap,_ahead(t))
	var free=minf(gap,minf(lamp,clear))
	var target=minf(car.ceiling,sqrt(2.*Rail.DECEL*maxf(.0,free-.045)))
	if free<.28 and gap<=.28:target=.42
	var brake=target+1.17<car.speed or target<1.
	car.brake=brake
	car.speed=move_toward(car.speed,target,dt*(5.51 if brake else 2.83))
	var move=minf(car.speed*dt,maxf(.0,free))
	if move<car.speed*dt-.001:car.speed=move/dt
	car.distance+=move
	car.s+=move
	rail.sample(car)
	car.lights=1 if gap<19. else 0
	if rail.next<rail.turns.size():
		var turn=rail.turns[rail.next]
		if turn.at-car.s<22.:car.lights=turn.turn
	pedestrian_gap=maxf(.0,pedestrian_gap-move)
	stopped=stopped+dt if car.speed<.072 else .0
	if rail.stop_s-car.s<.019:_finish(t)

func step(t,dt):
	age+=dt
	match phase:
		WAIT:
			recheck-=dt
			if recheck<=.0:
				_dispatch(t)
				recheck=.194
			if age>8.:
				_cancel(t,"路边暂时停不下，换一处招手吧。")
		APPROACH:_approach(t,dt)
		RIDE:
			elapsed+=dt
			var ticks=maxi(1,ceili(dt/.055))
			for j in ticks:
				if not t.active:break
				_advance(t,dt/ticks)

func pose(t):
	var g=t.g
	if phase!=RIDE:
		g.player.position=door
		g.cam.global_position=eye
		var target=arrive_at-car.f*2.41
		if phase==APPROACH or phase==SELECT:target=car.p-car.f*.407
		g.cam.look_at(Vector3(target.x,Plan.BASE+1.112,target.y))
		g.cam.fov=66.
		return
	var at=Vector3(car.p.x,Plan.BASE+.035,car.p.y)
	var yaw=atan2(-car.f.x,-car.f.y)
	var bank=clampf(-.63*car.turn,-.035,.035)
	var lift=.0014*sin(g.clock_s*23.13)
	g.player.position=at+UP*.134
	g.yaw=yaw+t.look
	g.pitch=t.pitch
	if t.cabin:
		var basis=Basis.from_euler(Vector3(.0,yaw,bank*.213))
		g.cam.global_position=at+basis*SEATS[seat]+UP*lift
		g.cam.global_rotation=Vector3(g.pitch,g.yaw,bank*.368)
		g.cam.fov=79.
		return
	var aim=at+UP*1.247
	var target=aim+Basis.from_euler(Vector3(g.pitch,g.yaw,.0)).z*(6.751+car.speed*.044)
	t.query.from=aim
	t.query.to=target
	var hit=g.get_world_3d().direct_space_state.intersect_ray(t.query)
	if not hit.is_empty():target=aim+aim.direction_to(target)*maxf(1.29,aim.distance_to(hit.position)-.262)
	g.cam.global_position=target
	g.cam.global_rotation=Vector3(g.pitch,g.yaw,.0)
	g.cam.fov=68.

func draw(t,u):
	if phase!=RIDE:
		var line="路口有来车，稍等一下"
		if phase==APPROACH:line="空车正在靠边"
		if phase==SELECT:line="车停好了，您去哪儿？"
		u.box(988,178,560,570,DARK)
		u.box(988,178,560,4,u.GREEN)
		u.txt("澄湾出租",1016,223,26,u.WHITE)
		u.txt(line,1522,222,18,u.AMBER,u.cn,2)
		for j in Rail.NAMES.size():
			var y=271+j*40
			var on=j==selected
			var gap=Rail.estimate(origin,Rail.DEST[j])
			if on:u.box(1008,y-26,518,36,Color("216354"))
			var tone=u.ASH if gap<23. else (u.WHITE if on else Color("ccd8d6"))
			u.txt(str(j+1),1024,y,17,u.AMBER if on else u.GREEN)
			u.txt(Rail.NAMES[j],1068,y,19,tone)
			u.txt("就在附近" if gap<23. else Rail.NOTES[j],1507,y,16,tone,u.cn,2)
		u.box(1012,612,511,1,Color("527671"))
		u.txt(tip if not tip.is_empty() else "选好后可以看沿途街景，也可以快进到达。",1017,647,17,u.AMBER if not tip.is_empty() else u.ASH)
		u.txt("数字或 A D 选地点       E 上车       Q 取消",1017,708,19,u.GREEN)
		return
	var gap=maxf(.0,rail.stop_s-car.s)
	var line="靠边停车" if gap<16. else "沿路行驶"
	if rail.next<rail.turns.size():
		var turn=rail.turns[rail.next]
		if turn.at-car.s<41. and turn.turn!=0:line="前方右转" if turn.turn>0 else "前方左转"
	if stopped>.641:line="等红灯" if red else "前方有车，正在等候"
	u.box(1123,31,442,134,DARK)
	u.txt("澄湾出租    /    "+(SEAT_NAMES[seat] if t.cabin else "外景"),1144,62,19,u.GREEN)
	u.txt("%d km/h"%roundi(car.speed*3.6),1545,62,17,u.WHITE,u.cn,2)
	u.txt("就近下车" if leaving else Rail.NAMES[selected],1144,95,21,u.WHITE)
	u.txt("%d 米"%ceili(gap),1545,95,18,u.WHITE,u.cn,2)
	u.bar(1144,113,398,4,clampf(car.s/maxf(.05,rail.stop_s),.0,1.),u.GREEN)
	u.txt(line,1144,146,17,u.AMBER)
	u.txt("%d 分 %02d 秒"%[floori(elapsed/60.),int(elapsed)%60],1545,146,17,u.ASH,u.cn,2)
	u.box(298,815,1004,56,DARK)
	u.txt(("E 继续原行程" if leaving else "E 提前靠边")+"     R 快进到站     空格 换座     V 视角     鼠标 环顾",800,850,19,u.WHITE,u.cn,1)
