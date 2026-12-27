extends "res://tools/east30_viaduct_test.gd"
# Verify the 108 family of routes against the exact game elevations including
# the arched lake crossing. For side-by-side QA use -- --staged.
const Ibera=preload("res://scripts/east30_ibera.gd")
const March=preload("res://scripts/east30_marches.gd")
const Country=preload("res://scripts/east29_traffic_country.gd")
const Service=preload("res://scripts/east29_traffic_service.gd")

func run():
	var staged="--staged" in OS.get_cmdline_user_args()
	var base=OS.get_environment("EMBER_VIADUCT_TEST")+"/" if staged else "res://assets/east29_traffic/"
	var data=load(base+"corridors.res")
	var shelter=load(base+"halt.res")
	var navigation=load(base+"itinerary.res")
	var old=load(Country.DATA)
	check(shelter.has_meta("stop_108"),"station art")
	check(data.has_meta("line_108"),"route included")
	check(navigation.has_meta("gate_survey_length"),"includes both roads")
	if staged:
		for code in range(101,112):
			var key="line_%d"%code
			if not old.has_meta(key):continue
			var a=old.get_meta(key)
			var d=data.get_meta(key)
			for field in a:
				if code==108 and field=="stops":
					var old_stops=a.stops.filter(func(row):return row.site!=142)
					var new_stops=d.stops.filter(func(row):return row.site!=142)
					for j in old_stops.size():
						var right=new_stops[j].duplicate()
						right.s=old_stops[j].s
						check(right==old_stops[j] and absf(new_stops[j].s-right.s)<.003,"existing 108 stops")
					continue
				check(d.has(field) and var_to_bytes(a[field])==var_to_bytes(d[field]),"legacy mismatch %s.%s"%[key,field])
	root.add_child(w)
	w.setup()
	w.east.marches=March.new(w)
	w.east.ibera=Ibera.new(w)
	b=w.bridge
	var manager=Country.new(w,[])
	manager.resource=data
	manager.coverage=data.get_meta("coverage_air")
	for cell in data.get_meta("coverage").values():
		for line in cell:check(line<=111,"old traffic isolation")
	for code in range(108,114):
		check(shelter.has_meta("stop_%d"%code),"branch shelter %d"%code)
		if data.has_meta("line_%d"%code):_check_branch(manager,code)
		else:check(false,"branch %d"%code)
	print(checks," checks, ",errors," failures")
	w.east.ibera.root.free()
	w.east.ibera=null
	w.east.marches.root.free()
	w.east.marches=null
	w.east.viaduct=null
	manager=null
	w.free()
	b=null
	quit(0 if errors==0 else 1)

func _check_branch(manager,code):
	var run0=manager.service(code)
	var line=run0.main
	for i in line.stops.size():
		var stop=line.stops[i]
		var bus=run0.wait_for(i)
		manager.activate(stop.p)
		manager.surface(bus)
		var door=bus.p+bus.f*3.914*Service.SCALE.z
		var delta=stop.p-door
		check(run0 in manager.active,"coverage "+stop.name)
		check(absf(delta.dot(bus.f))<.331,"stop alignment "+stop.name)
		check(bus.f.cross(delta)>2.49,"correct curb")
		check(absf(stop.height-bus.elevation)<.52,"safe step "+stop.name)
		var found=manager.platform(Vector3(stop.p.x,stop.height,stop.p.y))
		check(found!=null and found.service==run0 and found.id==i,"platform "+stop.name)
		check(run0.resume_bus(i,bus.serial)==bus,"board again "+stop.name)
		var exit0=stop.p-stop.f*4.091-Vector2(-stop.f.y,stop.f.x)*.621
		var h=manager.ground(exit0)
		var reboard=manager.platform(Vector3(exit0.x,h+.18,exit0.y))
		check(reboard!=null and reboard.service==run0,"safe exit "+stop.name)
		for j in 9:
			var point=exit0.lerp(stop.p,j/8.)
			var height=manager.ground(point)
			check(absf(h-height)<.131,"walkable shoulder "+str(point))
			h=height
	var grade=.0
	var cross=.0
	var largest=.0
	var smallest=INF
	var coach=run0.buses[0]
	if code==108:_underpass(manager,coach)
	for i in line.points.size():
		coach.s=line.distances[i]
		line.sample(coach)
		manager.surface(coach)
		var y=coach.elevation
		grade=maxf(grade,absf(coach.grade))
		cross=maxf(cross,absf(coach.crossfall))
		smallest=minf(y,smallest)
		largest=maxf(y,largest)
		check(absf(coach.grade)<.176,"slope "+str(coach.p))
		check(absf(coach.crossfall)<.177,"crossfall "+str(coach.p))
		check(is_finite(y) and y>(.75 if code>=112 else 105.),"survey "+str(coach.p))
		if i%5==0:
			manager.activate(coach.p)
			check(run0 in manager.active,"off network "+str(coach.p))
	print("Line ",line.title," ",line.length," m ",line.stops.size()," platforms  elevation ",smallest,"—",largest," m max grade ",tan(grade)," max crossfall ",tan(cross))

func _underpass(manager,coach):
	var probe=Car.new(w,1)
	coach.s=1790.
	coach.path.sample(coach)
	manager.surface(coach)
	probe.p=coach.p
	probe.f=coach.f
	var sample={"near":[coach]}
	for y in [coach.elevation,coach.elevation-18.,coach.elevation+28.]:
		var same=absf(coach.elevation-y)<1.
		probe.pos=Vector3(probe.p.x,y,probe.p.y)
		check(probe.inside(probe.p,probe.f,coach)==same,"vertical crossing")
		probe.p=coach.p-10.*coach.f
		check((probe.distance_available(sample,[],false)<10.)==same,"clearance")
		probe.p=coach.p
