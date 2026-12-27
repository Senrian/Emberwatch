extends RefCounted
const Plan=preload("res://scripts/east29_plan.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const Service=preload("res://scripts/east29_traffic_service.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const DATA="res://assets/east29_traffic/corridors.res"
# At narrow bends only one long vehicle can turn through the
# intersection at a time. Approaching drivers wait before the swept arc.
const BENDS=[
	Vector2(4416,948),Vector2(7008,252),Vector2(5096,1152),
	Vector2(5952,1440),Vector2(5952,1152),Vector2(8896,1440),Vector2(8456,232),Vector2(11872,-1992),
	# The two branches of the west-island loop converge here. The
	# airport-bound coach needs the entire inner arc when turning left.
	Vector2(-994,6384)
]
var priority={}
var w
var g
var resource
var coverage
var bays
var services={}
var active=[]
var near=[]
var posts=[]
var focus=Vector2.INF
var cell=Vector2i(-300000,0)
var scan=.0
var community
var cars

func _init(world,parking):
	w=world
	g=w.g
	cars=parking
	var towns=w.east.get("county") if w.get("east") else null
	resource=towns.routes if towns and towns.get("routes") else load(DATA)
	coverage=resource.get_meta("coverage_air") if resource.has_meta("coverage_air") else resource.get_meta("coverage")
	bays=resource.get_meta("bays")
	if w.get("east") and w.east.has_method("people_near"):community=w.east

func ground(p):
	var at=Vector3(p.x,1600.,p.y)
	return w.land.east.deck(at,w.height(p.x,p.y))

func service(code):
	if not services.has(code):
		var run=Service.new(resource.get_meta("line_%d"%code))
		prepare(run)
		services[code]=run
	return services[code]

func prepare(run):
	var stops=run.main.stops
	var centers=[]
	for i in stops.size():
		var stop=stops[i]
		stop.key=run.main.line*100+i
		stop.height=ground(stop.p)
		var shared=false
		for other in centers:
			if other.p.distance_squared_to(stop.p)<4.2*4.2 and other.f.dot(stop.f)>.88:
				stop.key=other.key
				stop.p=other.p
				stop.height=other.height
				shared=true
				break
		if shared:continue
		var initial=stop.p
		for d in [.0,.841,-.841,1.668,-1.668,.336,-.336]:
			var q=initial+stop.f*d
			var height=ground(q)
			if community and community.get("props") and community.props.contains(Vector3(q.x,height,q.y),1.23):continue
			if Sites.valid(stop.site) and q.distance_squared_to(Sites.pos(stop.site))<13.69:continue
			if absf(height-stop.height)>.39:continue
			stop.p=q
			stop.height=height
			break
		centers.append(stop)
		posts.append({"service":run,"stop":stop,"id":i})

func activate(at,force=0):
	var tile=Vector2i((at/256.).floor())
	if tile!=cell or (force and (not services.has(force) or not services[force] in active)):
		cell=tile
		active.clear()
		for code in coverage.get(cell,[]):active.append(service(code))
		if force and not service(force) in active:active.append(service(force))
		scan=.0
	if at.distance_squared_to(focus)>52.*52.:scan=.0
	focus=at

func platform(pos):
	var p=Vector2(pos.x,pos.z)
	var candidate=null
	var best=INF
	for run in active:
		var stops=run.main.stops
		for j in stops.size():
			var s=stops[j]
			if absf(s.height-pos.y)>1.961:continue
			var d=p-s.p
			if d.length_squared()>41.:continue
			var along=d.dot(s.f)
			if along<-5.631 or along>2.86:continue
			if s.f.cross(d)<-.932 or s.f.cross(d)>2.73:continue
			var next=run.soonest(j)
			var score=d.length_squared()
			score+=minf(1900.,fposmod(s.s-next.s,run.main.length))*.00087
			if score<best:
				best=score
				candidate={"service":run,"id":j,"stop":s}
	return candidate

func release():
	if active.is_empty():return
	active.clear()
	near.clear()
	cell=Vector2i(-300000,0)
	scan=.0

func surface(v):
	var at=v.p
	if v.graded_at==at:return
	v.graded_at=at
	var front=v.f*(v.axle*.5)
	var side=Vector2(-v.f.y,v.f.x)*v.width*.788
	var a=ground(at+front)
	var b=ground(at-front)
	var l=ground(at-side)
	var r=ground(at+side)
	var h=ground(at)
	v.elevation=clampf((a+b+l+r)*.25,h-.091,h+.126)
	v.grade=atan2(a-b,v.axle)
	v.crossfall=atan2(r-l,v.width*1.576)

func reserve_bends():
	for bend in BENDS:
		if bend.distance_squared_to(focus)>228.*228.:continue
		var holder=priority.get(bend)
		if not holder or holder.p.distance_squared_to(bend)>=16.61*16.61:
			holder=null
			var score=INF
			for v in near:
				var q=bend-v.p
				var gap=q.length()
				if gap>31.2:continue
				var front=q.dot(v.f)
				if front<.0 and gap>12.:continue
				var eta=(gap-12.)/maxf(1.,v.speed) if gap>12. else front-13.
				if eta<score:
					holder=v
					score=eta
			priority[bend]=holder
		if not holder:continue
		for v in near:
			if holder==v:continue
			var d=bend-v.p
			var front=d.dot(v.f)
			if front<.0 or d.length_squared()>51.*51.:continue
			if absf(d.cross(v.f))>10.62:continue
			var line=front-13.41-v.half
			if line>-.412:v.ahead=minf(v.ahead,maxf(.0,line))

func refresh(foot):
	near.clear()
	for run in active:
		run.select(focus)
		for v in run.near:
			v.ahead=1.e6
			near.append(v)
	reserve_bends()
	for v in near:surface(v)
	for v in near:
		if v.p.distance_squared_to(focus)<77.*77.:
			if foot and absf(g.player.position.y-v.elevation)<2.81:
				var delta=focus-v.p
				var gap=delta.dot(v.f)
				if gap>.0 and absf(delta.cross(v.f))<v.width+.487:
					v.ahead=minf(v.ahead,maxf(.0,gap-v.half-1.181))
			for car in cars:
				if absf(car.pos.y-v.elevation)>2.31:continue
				var d=car.p-v.p
				var c=absf(car.f.dot(v.f))
				var s=absf(car.f.cross(v.f))
				if absf(d.cross(v.f))>v.width+car.width*c+car.half*s+.182:continue
				var front=d.dot(v.f)
				if front>.0:v.ahead=minf(v.ahead,maxf(.0,front-v.half-car.half*c-car.width*s-1.241))
			if community:
				for gap in [1.18,3.53,6.02,8.48,11.2,13.84,16.3]:
					if gap>maxf(4.,v.speed*1.51):break
					var p=v.p+v.f*(v.half+gap)
					if community.people_near(Vector3(p.x,v.elevation,p.y),maxf(1.486,v.width+.49)):
						v.ahead=minf(v.ahead,maxf(.0,gap-2.61))
						break
		# Both branches of the port route serve the same east bridge.
		# Keep the closest real leader there even across timetable phases.
		for other in near:
			if other==v:continue
			var d=other.p-v.p
			if d.length_squared()>62.*62.:continue
			if absf(other.elevation-v.elevation)>3.39+.165*d.length():continue
			var along=d.dot(v.f)
			if along<.0:continue
			var dot0=v.f.dot(other.f)
			if dot0>.837 and absf(d.cross(v.f))<v.width+other.width+.129:
				v.ahead=minf(v.ahead,maxf(.0,along-v.half-other.half-1.916))
			elif absf(dot0)<.647 and v.serial>other.serial:
				var sine=v.f.cross(other.f)
				var at=d.cross(other.f)/sine
				var gap=d.cross(v.f)/sine
				if at>v.half and at<31. and gap> -other.half-2. and gap<2.19*other.speed+other.half+1.7:
					v.ahead=minf(v.ahead,maxf(.0,at-v.half-2.211))

func update(dt,at,foot,force=0):
	activate(at,force)
	if active.is_empty():
		near.clear()
		return
	scan-=dt
	if scan<=.0:
		scan=.115
		refresh(foot)
	var d=clampf(dt,.0,.212)
	var ticks=maxi(1,ceili(d/.065))
	for j in ticks:
		for run in active:run.step(d/ticks)
	for v in near:surface(v)
