extends SceneTree
# Rural coach and traffic routes. Use the measured centre lines rather
# than straight lines between towns, including each of the bridge crowns.
const Route=preload("res://scripts/east29_traffic_route.gd")
const Extra=preload("res://tools/east29_traffic_extensions.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const DEST="res://assets/east29_traffic/corridors.res"
const SOURCE="res://assets/east29/roads.trail"
const LANES=[2.467,1.643,1.774,5.247]
const WIDTHS=[5.,3.2,5.2,7.]
const BRIDGES=[0,3,3,2,2,2,2,2,0]
const SAMPLE=1.941
const RADIUS=5.18
const COACH_HALF=4.317
const ENTRANCE=3.274
const NORTH=Vector2(7008.,844.)
const WEST=Vector2(6320.,1440.)
const EAST=Vector2(7695.,1440.)
const LAKE=Vector2(7022.,249.)
const CAPE=Vector2(9360.,2982.)
const WIND=Vector2(9347.,3012.)
const SERVICES=[
	{"line":101,"title":"茶山线","color":"418263","start":NORTH,"legs":[
		["north",7008,776],["span1",7008,464],["station",7008,252],["lake",6000,-304],["tea",4416,948],["east",5084,1152]],
		"stops":[["城北站",7008,816],[211,6976,256],[212,6000,-304],[207,4800,160],[208,5051,1155]]},
	{"line":102,"title":"稻乡线","color":"b07831","start":WEST,"legs":[
		["combine",5952,1440],["seeds",5952,1152],["grain",5616,1152],["span0",5456,1152],["east",5096,1152],["embank",5473,2096]],
		"stops":[["城西站",6288,1440],[209,5978,1440],[208,5096,1177],[210,5408,2096]]},
	{"line":103,"title":"港城线","color":"346ca1","start":LAKE,"legs":[
		["lake",8456,232],["citrus",8896,1440],["river",8064,1440],["span2",7744,1440],["west_bank",7695,1440]],
		"stops":[[211,7056,242],[213,8418,224],[214,8864,1440],["城东站",7722,1440]]},
	{"line":103,"title":"港城线","color":"346ca1","start":EAST,"legs":[
		["west_bank",7744,1440],["span2",8064,1440],["river",8896,1440],["harbour",9360,2982]],
		"stops":[["城东站",7722,1440],[214,8864,1440],[215,9136,2368],[216,9360,2950]]},
	{"line":104,"title":"海岛线","color":"206f79","start":WIND,"legs":[
		["wind",9008,3296],["span7",9008,4096],["light",8136,5024],["span6",7576,5024],["palm",6344,5112],
		["span5",5464,5112],["reef",4208,5336],["span4",3840,5336],["south",2144,4740]],
		"stops":[[216,9319,3023],[223,9008,4256],[222,8464,5032],[221,6928,4880],[220,5120,5440],[219,3600,5280],[218,2784,5088],[217,2144,4783]]}
]
var road_map
var kinds={}
var output=Resource.new()
var bays=[]
var coverage={}
var tests=0
var fail=0
var bench=[]

func check(good,what):
	tests+=1
	if good:return
	if fail<22:print("FAIL ",what)
	fail+=1

func nearest(line,p):
	var gap=INF
	var result=-1
	for j in line.size():
		var d=line[j].distance_squared_to(p)
		if d<gap:
			gap=d
			result=j
	return result

func collect(spec):
	var line=PackedVector2Array()
	var length=PackedFloat32Array()
	var kind=PackedByteArray()
	var next=spec.start
	var s=.0
	for segment in spec.legs:
		var key=segment[0]
		var road=road_map.road(key)
		var start=nearest(road,next)
		next=Vector2(segment[1],segment[2])
		var end=nearest(road,next)
		var sign0=1 if end>=start else -1
		for i in range(start,end+sign0,sign0):
			if not line.is_empty():
				var gap=road[i].distance_to(line[-1])
				check(gap<10.1,"survey gap "+key)
				if gap<.2:continue
				s+=gap
			line.append(road[i])
			length.append(s)
			kind.append(kinds[key])
	return {"line":line,"s":length,"kinds":kind,"length":s,"spec":spec}

func interpolate(section,s):
	var i=clampi(section.s.bsearch(s),1,section.line.size()-1)
	var u=(s-section.s[i-1])/(section.s[i]-section.s[i-1])
	return section.line[i-1].lerp(section.line[i],u)

func sample(section,s,sign0):
	# A moving-average fillet rounds surveyed T-junctions. The centre
	# narrows slightly at the inside of turns to keep the rear on tarmac.
	var a=interpolate(section,s-11.26)
	var b=interpolate(section,s+11.26)
	var f=a.direction_to(b)
	var right=Vector2(-f.y,f.x)*sign0
	var p=Vector2.ZERO
	var lane=.0
	var j=clampi(section.s.bsearch(s),0,section.s.size()-1)
	var kind=section.kinds[j]
	for step in range(-5,6):
		p+=interpolate(section,s+step*2.0473)
	p/=11.
	lane=LANES[kind]
	for i in range(maxi(0,j-14),mini(section.kinds.size()-1,j+14)):
		var d=absf(s-section.s[i])
		if d>36.:continue
		var neighbour=LANES[section.kinds[i]]
		lane=minf(lane,lerpf(neighbour,LANES[kind],smoothstep(12.,36.,d)))
	var ease=1.-smoothstep(3.,24.17,minf(s,section.length-s))
	lane=lerpf(lane,RADIUS,ease)
	return Vector4(p.x+right.x*lane,p.y+right.y*lane,kind,lane)

func section_points(section,reverse=false):
	var count=ceili(section.length/SAMPLE)
	var path=PackedVector4Array()
	for j in count+1:
		var u=float(j)/count
		path.append(sample(section,section.length*(1.-u if reverse else u),-1. if reverse else 1.))
	return path

func attach(result,section,reverse):
	var path=section_points(section,reverse)
	var start=result.path.size()
	result.path.append_array(path)
	var stations=section.spec.stops.duplicate()
	if reverse:stations.reverse()
	for stop in stations:
		var name=Sites.name_of(stop[0]) if stop[0] is int else stop[0]
		if name=="" and stop.size()>3:name=stop[3]
		var target=Vector2(stop[1],stop[2])
		var gap=INF
		var selected=-1
		for j in path.size():
			var q=Vector2(path[j].x,path[j].y)
			var d=q.distance_squared_to(target)
			if d<gap:
				gap=d
				selected=j
		check(gap<12.*12. and selected>5 and selected<path.size()-5,"stop "+name)
		result.stops.append({"name":name,"i":start+selected,"reverse":reverse,"site":stop[0] if stop[0] is int else -1})
	var guide=section.line
	var end=guide[0] if reverse else guide[-1]
	var dir=guide[1].direction_to(end) if reverse else guide[-2].direction_to(end)
	var right=Vector2(-dir.y,dir.x)
	var present=false
	for bay in bays:
		if bay.p.distance_squared_to(end)<1.:present=true
	if not present:bays.append({"p":end,"f":dir,"kind":int(path[-1].z),"line":section.spec.line})
	for j in range(1,25):
		var a=PI*j/25.
		var p=end+(right*cos(a)+dir*sin(a))*RADIUS
		result.path.append(Vector4(p.x,p.y,-1.,RADIUS))

func bake(parts):
	var spec=parts[0].spec
	var result={"path":PackedVector4Array(),"stops":[]}
	for section in parts:attach(result,section,false)
	var reverse=parts.duplicate()
	reverse.reverse()
	if not spec.get("circular",false):
		for section in reverse:attach(result,section,true)
	var count=result.path.size()
	var points=PackedVector2Array()
	var distances=PackedFloat32Array()
	var curve=PackedFloat32Array()
	var angles=PackedFloat32Array()
	var limits=PackedFloat32Array()
	var s=.0
	var sharp=.0
	for j in count+1:
		var entry=result.path[posmod(j,count)]
		var q=Vector2(entry.x,entry.y)
		if j>0:
			var span=points[j-1].distance_to(q)
			check(span>.07 and span<2.957,"spacing "+str(span))
			s+=span
		points.append(q)
		distances.append(s)
	for j in count:
		var prev=points[j]-points[posmod(j-1,count)]
		var next=points[j+1]-points[j]
		var angle=prev.angle_to(next)
		var curvature=angle*2./(prev.length()+next.length())
		sharp=maxf(sharp,absf(curvature))
		var type=int(result.path[j].z)
		var limit=3.87 if type<0 else [17.86,13.89,19.22,21.74][type]
		if absf(curvature)>.005:limit=minf(limit,sqrt(2.766/absf(curvature)))
		check(absf(curvature)<.421,"curvature "+str(curvature)+" at "+str(points[j]))
		curve.append(curvature)
		angles.append((prev.normalized()+next.normalized()).angle())
		limits.append(limit)
	for pass0 in 2:
		for k in count:
			var i=count-k-1
			var after=limits[posmod(i+1,count)]
			limits[i]=minf(limits[i],sqrt(after*after+5.497*(distances[i+1]-distances[i])))
	curve.append(curve[0])
	angles.append(angles[0])
	limits.append(limits[0])
	var stations=[]
	var last=-INF
	for stop in result.stops:
		var j=stop.i
		var f=Vector2.from_angle(angles[j])
		var width=WIDTHS[int(result.path[j].z)]
		var offset=result.path[j].w
		var d=width+1.153-offset
		var p=points[j]+Vector2(-f.y,f.x)*d
		var platform=distances[j]-ENTRANCE
		check(platform>last+28.,"station order "+stop.name)
		last=platform
		stations.append({"name":stop.name,"site":stop.site,"p":p,"f":f,"s":platform,"gap":d,"reverse":stop.reverse})
		bench.append("%s %s %s gap %.2f"%[spec.line,stop.name,p,d])
	for j in range(0,points.size(),7):
		var tile=Vector2i((points[j]/256.).floor())
		for x in [-1,0,1]:
			for y in [-1,0,1]:
				var cell=tile+Vector2i(x,y)
				if not coverage.has(cell):coverage[cell]=[]
				if spec.line not in coverage[cell]:coverage[cell].append(spec.line)
	output.set_meta("line_%d"%spec.line,{"line":spec.line,"title":spec.title,"color":spec.color,"points":points,"distances":distances,"angles":angles,"curve":curve,"limits":limits,"stops":stations})
	print(spec.line," km ",s*.001," stops ",stations.size()," tightest radius ",1./sharp)

func _initialize():
	var stage=OS.get_environment("EMBER_VIADUCT_TEST") if "--staged" in OS.get_cmdline_user_args() else ""
	var target=stage+"/corridors.res" if stage!="" else DEST
	road_map=Route.new(load(stage+"/itinerary.res") if stage!="" else null)
	var survey=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	for r in survey.roads:kinds[r.id]=int(r.kind)
	for j in survey.bridges.size():kinds["span%d"%j]=BRIDGES[j] if j<BRIDGES.size() else 0
	var sections=[]
	for spec in SERVICES:sections.append(collect(spec))
	bake([sections[0]])
	bake([sections[1]])
	bake([sections[2],sections[3]])
	bake([sections[4]])
	var extension=Extra.plan(road_map)
	var alpine=preload("res://tools/east30_viaduct_routes.gd").plan(road_map,kinds)
	extension.append_array(alpine)
	var lines=PackedInt32Array([101,102,103,104])
	for spec in extension:
		bake([collect(spec)])
		lines.append(spec.line)
	output.set_meta("lines",lines)
	output.set_meta("bays",bays)
	# An already running 2.9.1 menu may still stream the newly built
	# resource. Its short-line traffic spacing can't handle a shuttle.
	var legacy={}
	for cell in coverage:
		var routes=[]
		for route in coverage[cell]:
			if route<=111:routes.append(route)
		if not routes.is_empty():legacy[cell]=routes
	output.set_meta("coverage",legacy)
	output.set_meta("coverage_air",coverage)
	if "--detail" in OS.get_cmdline_user_args():
		for line in bench:print(line)
		for bay in bays:print("bay ",bay.p," ",bay.f)
	if fail==0:check(ResourceSaver.save(output,target,ResourceSaver.FLAG_COMPRESS)==OK,"resource")
	print("Rural route checks ",tests," failures ",fail)
	quit(0 if fail==0 else 1)
