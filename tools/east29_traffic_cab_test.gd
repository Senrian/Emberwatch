extends SceneTree
# Run independently with --headless. Dispatch, route, stop, save/resume and
# street occupancy use production logic. The city, physics scenery and audio
# are replaced with the same test double used for bus and sedan regression.
const Runtime=preload("res://tools/east29_traffic_runtime_test.gd")
const Transport=preload("res://scripts/east29_traffic.gd")
const Cab=preload("res://scripts/east29_traffic_cab.gd")
const Rail=preload("res://scripts/east29_traffic_taxipath.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var world=Runtime.Mock.new()
var service
var checks=0
var errors=0
var initial=[]
var long=false
var detail=false
var longest=.0
var corners=0
var paths=0
var worst=.0
var slowest=0
var hard=0
var contact=0
var rides=0

func _initialize():run.call_deferred()

func check(good,label):
	checks+=1
	if good:return
	errors+=1
	if errors<=19:print("FAIL ",label)

func setup(stand):
	var q=Rail.walk(stand)
	var incoming=-Rail.right(Rail.heading(stand))
	world.player.position=Vector3(q.x,Plan.BASE+.178,q.y)
	world.yaw=atan2(-incoming.x,-incoming.y)
	world.pitch=-.145
	world.update_cam()

func survey():
	for j in range(-6,7):
		for i in range(-6,7):
			var cross=Plan.grid(i,j)
			for k in 4:
				var dir=Rail.DIR[k]
				var adjacent=Vector2i(i,j)+Vector2i(dir)
				if absi(adjacent.x)>6 or absi(adjacent.y)>6:continue
				var mid=cross+dir*34.
				var marker=Vector3(mid.x,mid.y,k)
				setup(marker)
				check(Cab.stand(world)==marker,"signed curb geometry")
				world.yaw+=PI
				check(Cab.stand(world)==Rail.ORIGIN,"look at roadway")
				var curb=Rail.walk(marker)
				check(Plan.closest(Vector3(curb.x,Plan.BASE,curb.y))>.39,"outside roadway")
				var lane=Rail.on_lane(marker)
				check(Plan.closest(Vector3(lane.x,Plan.BASE,lane.y))<-1.175,"car at curb")
				var d=Rail.right(dir)
				var crossing=cross+dir*13.+d*(Rail.width(marker)+1.)
				check(Rail.curb(Vector3(crossing.x,Plan.BASE,crossing.y),-d)==Rail.ORIGIN,"no intersection pickup")
				if Stops.POINTS[Stops.nearest(curb)].distance_squared_to(curb)<101.:continue
				if initial.is_empty() or (i*3+j*7+k*5)%29==0:initial.append(marker)
	for i in Stops.POINTS.size():
		var p=Stops.POINTS[i]
		check(Rail.curb(Vector3(p.x,Plan.BASE,p.y),-Rail.right(Stops.direction(i)))==Rail.ORIGIN,"reserved bus bay")
	for stand in Rail.DEST:
		check(Rail.valid(stand),"configured dropoff")
		var q=Rail.walk(stand)
		check(q.distance_squared_to(Stops.POINTS[Stops.nearest(q)])>10.*10.,"drop-off outside bus shelter")
		initial.append(stand)

func route(a,b):
	if Rail.estimate(a,b)<23.:return
	var rail=Rail.new()
	var before=Time.get_ticks_usec()
	var ok=rail.build(a,b)
	slowest=maxi(slowest,Time.get_ticks_usec()-before)
	check(ok,"curb route from "+str(a)+" to "+str(b))
	if not ok:return
	paths+=1
	longest=maxf(longest,rail.length)
	check(rail.length<Rail.estimate(a,b)+848.,"detour")
	check(rail.points[0].distance_to(Rail.on_lane(a))<.01 and rail.points[-1].distance_to(Rail.on_lane(b))<.01,"route ends")
	check(rail.distance.size()==rail.headings.size() and rail.points.size()==rail.speed.size(),"sample arrays")
	var first=-1.
	for arc in rail.turns:
		check(arc.stop>first and arc.stop<arc.at and arc.through>=arc.at,"crossing order")
		first=arc.through
		if arc.turn!=0:corners+=1
	for j in rail.points.size():
		if j>0:check(rail.distance[j]>rail.distance[j-1] and rail.distance[j]-rail.distance[j-1]<1.95,"continuous")
		var p=rail.points[j]
		var d=Vector2.from_angle(rail.headings[j])
		var q=Vector3(p.x,Plan.BASE,p.y)
		check(p.is_finite() and Plan.closest(q)<-.78,"lane containment "+str(p))
		check(rail.speed[j]<14. and rail.speed[j]>=.0,"speed")
		worst=maxf(worst,absf(rail.curve[j]))
		if absf(rail.curve[j])>.43:hard+=1
		if j%5==0:
			var n=Rail.right(d)
			for x in [-.838,.838]:
				for z in [-1.432,1.378]:
					var wheel=p+n*x+d*z
					check(Plan.closest(Vector3(wheel.x,Plan.BASE,wheel.y))<.027,"tyre on road "+str(wheel))

func transit(a,j,dt):
	setup(a)
	var cab=Cab.new()
	var t=service
	t.flow=Flow.new()
	t.flow.cars=t.cars
	t.flow.community=world
	t.flow.update(.016,world.clock_s,Flow.INACTIVE,.0,Rail.on_lane(a))
	cab.begin(t,a)
	check(t.active and not t.driving,"taxi active on request")
	var entered=false
	var frames=0
	while t.active and frames<ceili(541./dt):
		frames+=1
		world.clock_s+=dt
		var focus=Rail.on_lane(a) if cab.phase==Cab.WAIT else cab.car.p
		t.flow.update(dt,world.clock_s,cab.obstacle(),cab.clearance(),focus)
		cab.step(t,dt)
		if not t.active:break
		if cab.phase==Cab.SELECT:
			cab.key(t,KEY_1+j)
			cab.key(t,KEY_E)
			check(cab.phase==Cab.RIDE,"destination acceptance")
			entered=true
			check(t.cabin,"interior")
			for s in 3:cab.key(t,KEY_SPACE)
			cab.key(t,KEY_V)
			check(not t.cabin,"external view")
			cab.key(t,KEY_V)
		if frames%41==0:
			cab.pose(t)
			check(world.cam.global_position.is_finite(),"camera")
		if cab.phase==Cab.RIDE and frames%177==0:
			var copy=Cab.new()
			check(copy.read(cab.state()),"read")
			check(copy.car.p.distance_to(cab.car.p)<.03 and copy.selected==j,"restored lane")
		if cab.phase in [Cab.SELECT,Cab.APPROACH,Cab.RIDE]:
			for v in t.flow.near:
				if not t.cars[0].inside(cab.car.p,cab.car.f,v,-.103):continue
				if contact<6:print("overlap ",cab.car.p," at ",cab.elapsed," other ",v.serial," ",v.p," f ",cab.car.f," ",v.f)
				contact+=1
		if cab.stopped>51.:
			if detail:
				print("taxi ",cab.car.p," f ",cab.car.f," lamp ",cab.rail.signal_gap(cab.car,world.clock_s)," t ",world.clock_s)
				for v in t.flow.near:
					if cab.car.p.distance_squared_to(v.p)>225.:continue
					print("neighbour ",v.serial," ",v.p," f ",v.f," speed ",v.speed," turn ",v.turn," ahead ",v.ahead," target ",(v.p-cab.car.p).dot(cab.car.f)," side ",(v.p-cab.car.p).cross(cab.car.f))
			print("stalled ",a," → ",Rail.DEST[j]," at ",cab.car.p," gap ",cab.rail.stop_s-cab.car.s," blocked ",cab._ahead(t))
			break
	check(entered and not t.active,"service completion "+str(a)+" → "+str(j))
	if t.active:
		cab.key(t,KEY_R if cab.phase==Cab.RIDE else KEY_Q)
		if t.active:t.stop()
	if detail:print("ride ",a," → ",Rail.NAMES[j]," time ",snappedf(cab.elapsed,.1)," s")
	reads_after(t,a,j,entered)
	rides+=1

func reads_after(t,a,j,entered):
	if not entered:return
	var curb=Rail.walk(Rail.DEST[j])
	var q=Vector2(world.player.position.x,world.player.position.z)
	check(q.distance_to(curb)<8.,"dropoff "+str(a)+" → "+str(j))
	check(not t.active and world.arms.visible,"restore controls")

func cancellation():
	var a=Rail.DEST[1]
	setup(a)
	var t=service
	var cab=Cab.new()
	cab.begin(t,a)
	var p=world.player.position
	cab.key(t,KEY_Q)
	check(not t.active and world.player.position==p,"cancel")
	var copy=Cab.new()
	check(not copy.read({}) and not copy.read(null),"old save")
	check(not copy.read({"phase":3,"from":Vector3.INF,"target":1,"s":.0}),"malformed save")
	cab=Cab.new()
	cab.begin(t,a)
	cab.phase=Cab.SELECT
	cab.key(t,KEY_2)
	cab.key(t,KEY_E)
	check(cab.phase==Cab.SELECT,"same doorway")
	cab.key(t,KEY_5)
	cab.key(t,KEY_E)
	cab.key(t,KEY_E)
	check(cab.leaving and cab.rail.stop_s<cab.rail.length,"early exit")
	var state=cab.state()
	check(copy.read(state) and copy.leaving and is_equal_approx(copy.rail.stop_s,cab.rail.stop_s),"saved early exit")
	cab.key(t,KEY_E)
	check(not cab.leaving and is_equal_approx(cab.rail.stop_s,cab.rail.length),"resume destination")
	cab.key(t,KEY_R)
	check(not t.active,"skip restores controls")

func integrated():
	var t=service
	t.restore({})
	setup(Rail.DEST[0])
	t.step(.018)
	check(t.prompt().contains("出租"),"public taxi prompt")
	check(t.interact() and t.active and t.taxi!=null,"public taxi request")
	if not t.taxi:return
	for i in 190:
		t.step(.082)
		if not t.active or t.taxi.phase==Cab.SELECT:break
	check(t.active and t.taxi.phase==Cab.SELECT,"cab at curb")
	if not t.taxi:return
	t.key(KEY_5)
	t.key(KEY_E)
	check(t.taxi.phase==Cab.RIDE and t.taxi.selected==4,"public taxi reservation")
	for i in 31:
		world.clock_s+=.053
		t.step(.053)
	var data=bytes_to_var(var_to_bytes(t.state()))
	check(data.has("taxi") and not data.has("driver") and not data.has("bus"),"booking save shape")
	var previous=t.taxi.car.p
	t.stop()
	check(not t.active and not t.taxi,"release on teleport")
	t.restore(data)
	check(t.active and t.taxi and t.taxi.car.p.distance_to(previous)<.11,"public resume")
	if not t.taxi:return
	t.step(.05)
	var rig=t.view.rigs.get(Cab.SERIAL)
	check(rig!=null and rig.job==Flow.Job.CAB and not rig.meter.visible,"fare display")
	t.key(KEY_V)
	t.key(KEY_SPACE)
	t.key(KEY_R)
	var q=Vector2(world.player.position.x,world.player.position.z)
	check(not t.active and not t.taxi and q.distance_to(Rail.walk(Rail.DEST[4]))<7.,"public fast exit")
	t.step(.08)
	check(not t.view.rigs.has(Cab.SERIAL),"clear cab")
	setup(Rail.DEST[0])
	t.step(.031)
	t.interact()
	if t.taxi:
		t.key(KEY_BACKSPACE)
		check(not t.taxi and not t.active,"public cancel")

func run():
	long="--long" in OS.get_cmdline_user_args()
	detail="--detail" in OS.get_cmdline_user_args()
	root.add_child(world)
	service=Transport.new(world)
	survey()
	for a in initial:
		for b in Rail.DEST:route(a,b)
	print("Plans ",paths,", turns ",corners,", longest ",longest," m, worst curvature ",worst,", abrupt samples ",hard,", longest build ",slowest," μs")
	if "--paths" not in OS.get_cmdline_user_args():
		cancellation()
		integrated()
		var offset="--offset" in OS.get_cmdline_user_args()
		if offset:world.clock_s+=24.173
		for j in (9 if long else 3):
			transit(Rail.DEST[j],posmod(j+(5 if offset else 4),9),.084 if offset else .1)
		check(contact==0,"surrounding vehicle overlap")
	if service.view:
		var view=service.view
		for key in view.pending.keys():view._bundle(key,true)
		if view.crew_pending:
			view.crew_pack=ResourceLoader.load_threaded_get(view.ASSETS+"crew.res")
			view.crew_pending=false
	world.free()
	service=null
	print("Taxi ",rides," trips, ",checks," checks, ",errors," errors")
	quit(1 if errors else 0)
