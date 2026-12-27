extends RefCounted
# Cross-bay service. The quay centreline and boarding gate are derived
# from a common dock frame. Distance is measured over a smooth route.
const PIERS=preload("res://scripts/east30_piers.gd")
const HORN=preload("res://assets/aviation/horn.wav")
const SIGHTS=["船首","客舱","上层甲板","船尾全景"]
const SPEED=16.4
const RAMP=7.
var e
var w
var g
var docks
var boat
var route=Curve3D.new()
var samples=PackedVector2Array()
var length=.0
var duration=.0
var elapsed=.0
var direction=1
var speed=.0
var on_route=.0
var heading=.0
var look=.0
var tilt=-.035
var seat=2
var active=false
var present=-1
var berth=-1
var hold=.0
var horn_wait=.0
var position=Vector3.ZERO
var rides=0
var suspended=false
var current_delay=.0
var near_town=-1

func _init(region):
	e=region
	w=e.w
	g=e.g
	docks=PIERS.new(w)
	for bench in docks.seats:e.city.benches.append(bench)
	g.audio["passenger_horn"]=HORN
	var points=[docks.slips[0],Vector3(-1486,-8,3821),Vector3(-1572,-8,3937),Vector3(-1800,-8,4038),
		Vector3(-2128,-8,4145),Vector3(-2408,-8,4304),Vector3(-2741,-8,4378),Vector3(-2898,-8,4492),Vector3(docks.slips[1].x,-8,4594),docks.slips[1]]
	route.bake_interval=2.
	for i in points.size():
		var p=points[i]
		var a=points[maxi(i-1,0)]
		var b=points[mini(i+1,points.size()-1)]
		var tangent=a.direction_to(b)
		if i==0 or i==points.size()-1:tangent=Vector3.BACK
		route.add_point(p,-tangent*a.distance_to(p)*.319,tangent*b.distance_to(p)*.319)
	length=route.get_baked_length()
	duration=length/SPEED+RAMP
	for j in 99:samples.append(w.xy(route.sample_baked(length*j/98.,true)))
	boat=preload("res://scripts/east30_shuttle.gd").new(w)

func state():
	return {"aboard":active,"depart":berth,"elapsed":elapsed,"seat":seat,"look":look,"tilt":tilt,"trips":rides}

func restore(data):
	stop()
	if not data is Dictionary:data={}
	rides=clampi(int(data.get("trips",0)),0,100000)
	if not data.get("aboard",false):return
	var i=int(data.get("depart",0))
	if i not in [0,1]:i=0
	berth=i
	direction=1 if i==0 else -1
	elapsed=clampf(float(data.get("elapsed",0.)),.0,duration-.001)
	seat=clampi(int(data.get("seat",2)),0,3)
	tilt=clampf(float(data.get("tilt",-.05)),-1.02,1.17)
	look=wrapf(float(data.get("look",0.)),-PI,PI)
	active=true
	suspended=false
	g.arms.visible=false
	update_vessel(.0)

func stop():
	if active:
		g.arms.visible=true
		g.cam.fov=69.
	if boat:boat.hide()
	present=-1
	berth=-1
	active=false
	suspended=false
	near_town=-1
	current_delay=.0
	hold=.0

func pause(value):
	suspended=value
	if boat:boat.set_paused(value)

func motion(rel):
	look=wrapf(look-rel.x*.00236*g.sens,-PI,PI)
	tilt=clampf(tilt-rel.y*.00223*g.sens,-1.12,1.22)

func on_north_pier():
	var p=g.player.position
	return not active and absf(p.x+1480.)<5. and p.z>3699. and p.z<3752. and p.y> -7.37

func nearby():
	if not w.enabled or w.riding() or w.in_battle() or g.page!="" or g.building or w.binoculars or w.photo.active or not e.activities.sit.is_empty():return -1
	for i in 2:
		if g.player.position.distance_squared_to(docks.terminals[i])<8.41:return i
	return -1

func prompt():
	var i=nearby()
	if i>=0:
		if hold>.0:return "抵达 "+docks.NAMES[i]+"    ·    沿栈桥上岸"
		return "E    登上潮汐 07    ·    前往"+docks.NAMES[1-i]+"    /    免费"
	return ""

func interact():
	var i=nearby()
	if i<0:return false
	if hold>.0:return true
	berth=i
	direction=1 if i==0 else -1
	elapsed=.0
	seat=2
	look=.0
	tilt=-.086
	active=true
	suspended=false
	w.in_water=false
	w.rivers.depth=.0
	g.building=false
	g.ads=false
	g.burst=0
	g.shake=.0
	g.arms.visible=false
	g.msg_time=.0
	g.player.velocity=Vector3.ZERO
	g.sound("passenger_horn",-13,.713)
	horn_wait=5.
	update_vessel(.0)
	g.save()
	return true

func key(code):
	if not active:return false
	match code:
		KEY_SPACE:
			seat=(seat+1)%SIGHTS.size()
			look=.0
			tilt=-.084 if seat!=3 else -.28
			g.sound("click",-12)
		KEY_C:
			look=.0
			tilt=-.28 if seat==3 else -.064
		KEY_F:
			if horn_wait<=.0:
				g.sound("passenger_horn",-11,.729)
				horn_wait=3.
		KEY_R:
			var hours=maxf(0.,(duration-elapsed)/62.)
			w.weather.rest(hours)
			w.advance(hours)
			elapsed=duration
			arrive()
		KEY_E:
			if elapsed<3.:
				active=false
				position=docks.slips[berth]
				disembark(berth)
				g.notice("已返回候船区")
				g.save()
			else:g.notice("船正在航行。按 R 可直接抵达对岸。")
	return true

func distance_at(t):
	if t<RAMP:return SPEED*t*t/(2.*RAMP)
	if t>duration-RAMP:return length-SPEED*(duration-t)*(duration-t)/(2.*RAMP)
	return SPEED*(t-RAMP*.5)

func update_vessel(dt):
	speed=SPEED*clampf(minf(elapsed,duration-elapsed)/RAMP,.0,1.)
	on_route=distance_at(elapsed)
	var at=on_route if direction>0 else length-on_route
	position=route.sample_baked(at,true)
	var start=route.sample_baked(maxf(0.,at-3.),true)
	var end=route.sample_baked(minf(length,at+3.),true)
	var axis=(end-start)*direction
	heading=atan2(-axis.x,-axis.z)
	present=berth
	if boat:boat.pose(position,heading,speed,true,dt)
	var tr=boat.node.global_transform if boat else Transform3D(Basis(Vector3.UP,heading),position)
	var angle=heading+look
	var place=Vector3.ZERO
	if seat==3:
		place=position+Vector3.UP*3.91+Basis.from_euler(Vector3(tilt,angle,0)).z*27.
		place.y=maxf(place.y,PIERS.SEA+1.533)
		g.cam.global_position=place
		g.cam.look_at(position+Vector3.UP*2.13)
	else:
		var seats=boat.seats
		place=tr*seats[seat]
		g.cam.global_position=place
		g.cam.global_rotation=Vector3(tilt+tr.basis.get_euler().x*.447,angle,tr.basis.get_euler().z*.46)
	var eye=g.cam.global_transform
	g.player.position=position+Vector3.UP*1.19
	g.player.velocity=Vector3.ZERO
	g.yaw=angle
	g.pitch=tilt
	g.cam.global_transform=eye
	g.cam.fov=69. if seat==3 else 78.

func disembark(port):
	active=false
	hold=2.
	present=port
	position=docks.slips[port]
	heading=PI if port==0 else .0
	if boat:boat.pose(position,heading,0.,false,.0)
	g.player.position=docks.terminals[port]+Vector3.UP*.046
	g.player.velocity=Vector3.ZERO
	g.yaw=PIERS.HEAD[port]
	g.pitch=-.037
	g.cam.fov=69.
	g.arms.visible=true
	w.in_water=false
	w.rivers.depth=.0
	g.update_cam()
	e.prime()
	w.locate()
	e.locate()
	w.land.light(w.hour,g.player.position.x,g.player.position.z,g.player.position.y)

func arrive():
	if not active:return
	elapsed=duration
	var target=1-berth
	rides+=1
	disembark(target)
	if rides==1:g.points(55)
	if e.atlas.world.pin.is_finite() and e.atlas.world.pin.distance_to(w.xy(g.player.position))<10.:e.atlas.world.clear_pin()
	g.notice("潮汐 07    /    抵达"+PIERS.NAMES[target]+("     ·     首航 +55 XP" if rides==1 else "")+"    ·    沿栈桥上岸",5.)
	g.save()

func step(dt):
	docks.step(1.-w.land.night)
	if active:
		if suspended:return
		horn_wait=maxf(.0,horn_wait-dt)
		elapsed=minf(duration,elapsed+dt)
		update_vessel(dt)
		if elapsed>=duration:arrive()
		return
	hold=maxf(.0,hold-dt)
	current_delay-=dt
	if current_delay<=.0:
		var p=g.player.position
		var first=p.distance_squared_to(docks.terminals[0])
		var second=p.distance_squared_to(docks.terminals[1])
		present=0 if first<second else 1
		if minf(first,second)>723.*723.:
			if boat:boat.hide()
			present=-1
			current_delay=.76
			near_town=-1
			return
		current_delay=.207
		if not w.riding() and g.page=="" and near_town!=present and p.distance_to(docks.markers[present])<27.:
			near_town=present
			g.notice("客运栈桥   /   潮汐 07 开往"+PIERS.NAMES[1-present]+"，去候船棚旁按 E 登船。",5.)
	if present>=0 and boat:
		boat.pose(docks.slips[present],PI if present==0 else .0,.0,false,dt)

func draw(u):
	if not active:return
	var dest=PIERS.NAMES[1-berth]
	u.box(387,737,826,109,Color("081923e6"))
	u.txt("潮汐 07    /    开往 "+dest+"    ·    "+SIGHTS[seat],414,779,20,u.WHITE)
	var remaining=maxi(0,ceili(duration-elapsed))
	u.txt("%d m     %02d:%02d"%[maxi(0,int(length-on_route)),remaining/60,remaining%60],1183,779,19,u.AMBER,u.nums,2)
	u.bar(415,793,769,5,on_route/length,u.GREEN)
	u.txt("鼠标环顾     ·     空格换座     ·     C 回正     ·     F 鸣笛     ·     R 直接抵达",414,829,17,u.ASH)
