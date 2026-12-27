extends "res://tools/east29_traffic_runtime_test.gd"
# Exercise route selection, parking, transfer guidance and returning to a
# saved journey without creating an application scene or reading a save.
const Route=preload("res://scripts/east29_traffic_route.gd")

class Chart:
	var points={23:Vector2(-2008.,-1574.)}
	var names={23:"北岸"}
	var pin=Vector2.INF
	var target=-1
	func pin_visible():return pin.is_finite()
	func target_id():return target

class Display:
	var text=[]
	var stations=[]
	var WHITE=Color.WHITE
	var GREEN=Color.GREEN
	var AMBER=Color.YELLOW
	var RED=Color.RED
	var ASH=Color.GRAY
	var cn
	func box(_x,_y,_w,_h,_tint):pass
	func bar(_x,_y,_w,_h,_amount,_tint):pass
	func draw_circle(_p,_r,_tint):pass
	func txt(s,_x,y,_size,_tint,_font=null,_align=0):
		text.append(s)
		if y==813:stations.append(s)

func screen():
	var u=Display.new()
	traffic.draw(u)
	return u

func compass():
	var car=traffic.cars[0]
	var chart=Chart.new()
	var view=traffic.view
	if view.pending.has("itinerary"):view._bundle("itinerary",true)
	if not view.resources.has("itinerary"):view.resources.itinerary=load(Route.DATA)
	var nav=preload("res://scripts/east29_traffic_dashboard.gd").new(view)
	var dataset=view.resources.itinerary
	nav.loaded=true
	nav.mapped=true
	var atlas={"world":chart,"destination":-1}
	nav.w={"east":{"atlas":atlas},"airways":{"choice":4}}
	# The airport used to dispatch the aircraft is not a map target.
	check(nav.marked()==-1,"stale airport ignored")
	for id in [141,142,143]:
		chart.target=id
		check(nav.marked()==id,"airport "+str(id))
	chart.target=23
	check(nav.marked()==Route.PIN and nav.marker==chart.points[23] and nav.marked_name=="北岸","northern point")
	chart.target=-1
	var guide=Route.new(null,true)
	check(not guide.network and not guide.guiding(),"lazy route")
	for yaw in [.0,.17,PI*.3,-PI*.5,PI]:
		chart.pin=car.p+car.f.rotated(yaw)*87.
		var id=nav.marked()
		check(id==Route.PIN and nav.marker==chart.pin,"free pin")
		guide.update(.31,car,id,nav.marker)
		check(absf(guide.remaining-87.)<.001 and guide.guiding() and not guide.on_road and not guide.hint().is_empty(),"direction")
		for leg in guide.trace:check(leg==Vector4.ZERO,"no route over hills")
	chart.pin=Vector2.INF
	guide.update(.2,car,nav.marked())
	check(not guide.guiding() and guide.hint()=="","clear pin")
	atlas.destination=203
	guide.install(dataset)
	guide.update(.266,car,nav.marked())
	check(guide.guiding() and guide.on_road and guide.remaining>.0,"town roads")
	atlas.destination=242
	guide.update(.266,car,nav.marked())
	check(guide.disconnected and "飞机" in guide.hint(),"water crossing")
	nav.mount.free()

# Round-trip the same Godot variant payload used by FileAccess.store_var.
# No user:// files, slot initialization or real player data are needed.
func checkpoint():
	var original=traffic.state()
	var payload=var_to_bytes(original)
	var data=bytes_to_var(payload)
	check(data is Dictionary and data==original,"binary save round-trip")
	return data

func parking():
	for n in 3:
		var car=traffic.cars[n]
		world.player.position=car.pos+Vector3.RIGHT.rotated(Vector3.UP,car.yaw)*1.662
		tick(4)
		check(traffic.interact() and traffic.driving,"drive "+str(n))
		traffic.key(KEY_V)
		traffic.key(KEY_L)
		tick(3)
		var q=car.pos
		var data=checkpoint()
		traffic.stop()
		check(world.arms.visible,"restore arms after interrupt")
		traffic.restore(data)
		tick(2)
		check(traffic.active and traffic.driving and traffic.cabin and traffic.ride==car,"resume car "+str(n))
		check(car.pos.distance_to(q)<.041 and car.speed==.0 and car.tour.high,"resume safely")
		check(screen().text.size()>2,"car controls")
		traffic.key(KEY_E)
		tick(2)
		check(not traffic.active and world.arms.visible and world.player.velocity==Vector3.ZERO,"walk after parking")
		check(is_equal_approx(world.cam.fov,69.) and world.cam.position.length()>1.56,"first-person camera")
		var at=world.player.position
		check(at.distance_to(car.pos)>1.38 and traffic.nearby()==car,"door available")
		var parked=checkpoint()
		traffic.restore(parked)
		tick(2)
		check(world.player.position==at and not traffic.active and traffic.nearby()==car,"resume on foot")

func doors():
	for delay in [Flow.HOLD-.043,.128]:
		near_post(3)
		tick(2)
		check(traffic.interact() and traffic.active,"start a door cycle")
		if not traffic.active:continue
		var v=traffic.ride
		v.wait=delay
		v.guest=.0
		Flow.dwell(v,.0,12)
		var opening=v.door
		check(opening<.15,"door initially narrow")
		traffic.key(KEY_E)
		check(traffic.active and traffic.selected==3,"alight at the present stop")
		check(is_equal_approx(opening,v.door),"smooth reversal")
		var hold=checkpoint()
		traffic.restore(hold)
		check(traffic.active and traffic.selected==3,"queued exit on restore")
		tick(23)
		check(not traffic.active and traffic.platform()==3,"exit after opening")
		traffic.stop()

func choices(names):
	var unique={}
	for name in names:unique[name]=true
	for j in names.size():
		for docked in [false,true]:
			var start=Stops.ahead(names,j,docked)
			var visits=unique.size()-int(start!=j)
			var first=names[start]
			if start!=j:check(first!=names[j],"leave a terminus before the next request")
			for direction in [-1,1]:
				var seen={}
				var selected=-1
				for n in visits:
					selected=Stops.select_stop(names,j,docked,selected,direction)
					var target=names[selected]
					check(not seen.has(target),"select each destination once")
					seen[target]=true
					if start!=j:check(target!=names[j],"skip current platform")
				check(selected==start,"selection cycle")

func ribbons():
	traffic._country()
	for code in range(101,114):
		var run=traffic.country.service(code)
		var names=run.main.names
		choices(names)
		for j in names.size():
			for docked in [false,true]:
				var row=Stops.ribbon(names,j,docked)
				check(row.size()>=2 and row.size()<=7,"station count")
				var seen=[]
				for number in row:
					check(names[number] not in seen,"a single occurrence per sign")
					seen.append(names[number])
				if docked:check(row[1]==Stops.neighbour(names,j),"next service")
		if code not in [101,108,112,113]:continue
		var id=0
		var stop=run.main.stops[id]
		world.player.position=Vector3(stop.p.x,stop.height+.18,stop.p.y)
		tick(4)
		check(traffic.interact() and traffic.active and not traffic.driving,"intercity ride "+str(code))
		if not traffic.active:continue
		tick()
		var board=screen()
		check(board.stations.size()>=2 and board.stations.front()==names[id],"visible departure")
		if code==113:
			check(board.stations.size()==2,"airport shuttle has two stations")
			for k in [KEY_A,KEY_D]:
				traffic.key(k)
				check(traffic.selected!=id and names[traffic.selected]!=names[id],"select other airport platform")
		var destination=Stops.neighbour(names,id)
		traffic.selected=destination
		traffic.seat=2
		var saved=checkpoint()
		traffic.restore(saved)
		tick(2)
		check(traffic.ride.station==id and traffic.ride.corridor==code and traffic.seat==2,"passenger identity")
		check(traffic.selected==destination and not world.arms.visible,"passenger reservation")
		traffic.key(KEY_R)
		tick(2)
		check(not traffic.active and world.arms.visible and world.player.velocity==Vector3.ZERO,"arrival")
		var here=traffic._rural_stop()
		check(here!=null and here.stop.name==names[destination],"destination platform")
		traffic.stop()

func changes():
	var available={}
	var route_count=0
	for code in range(101,114):
		var line=traffic.country.service(code).main
		for stop in line.stops:
			var name=stop.name
			if not available.has(name):available[name]={}
			if not available[name].has(code):available[name][code]=[]
			available[name][code].append(stop.p)
	for name in Stops.LINKS:
		check(available.has(name),"current interchange "+name)
		if not available.has(name):continue
		for code in Stops.LINKS[name]:
			check(available[name].has(code),"station on line "+name)
			var label=Stops.directions(code,name)
			check(not label.is_empty(),"transfer notice "+name)
	for name in available:
		var lines=available[name]
		if lines.size()==1:continue
		for line in lines:
			for onward in lines:
				if line==onward:continue
				var label=Stops.change(line,name)
				check(("%d 路"%onward) in label,"indicated transfer "+name+" to "+str(onward))
				for a in lines[line]:
					for b in lines[onward]:
						check(a.distance_to(b)<125.,"walkable change "+name)
				route_count+=1
	check(route_count>=26,"all interchanges")
	print("Signposted interchange pairs ",route_count)

func stages():
	var batch=Flow.new(true,true)
	for j in 15:check(batch.prepare()==(j==14),"one street at a time")
	var fast=Flow.new()
	check(batch.fleet.size()==fast.fleet.size(),"equal simulated population")
	for i in fast.fleet.size():
		var a=batch.fleet[i]
		var b=fast.fleet[i]
		check(a.serial==b.serial and a.s==b.s and a.p==b.p and a.f==b.f and a.kind==b.kind,"deterministic staging")
		check(a.station==b.station and a.following==b.following,"same headways")

func run():
	root.add_child(world)
	traffic=Traffic.new(world)
	traffic._scene()
	stages()
	compass()
	parking()
	doors()
	choices(Stops.NAMES)
	ribbons()
	changes()
	print("Traffic guide ",count," checks ",fail," errors")
	# A fast headless run may finish before crew textures do.
	if traffic.view.crew_pending:ResourceLoader.load_threaded_get(traffic.view.ASSETS+"crew.res")
	for key in traffic.view.pending:ResourceLoader.load_threaded_get(traffic.view.pending[key])
	world.free()
	traffic=null
	quit(1 if fail else 0)
