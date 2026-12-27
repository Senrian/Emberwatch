extends SceneTree
const Hydro=preload("res://scripts/east29_traffic_hydro.gd")
const Soundings=preload("res://scripts/east29_traffic_soundings.gd")
const Isles=preload("res://scripts/light_isles.gd")
const COLS=Hydro.COLS
const ROWS=Hydro.ROWS
const WEST=Hydro.WEST
const NORTH=Hydro.NORTH
const Plan=preload("res://scripts/east29_plan.gd")
const CELLS=Plan.COLS*Plan.ROWS
const WIDTH=(Plan.COLS-1)/2
const HEIGHT=(Plan.ROWS-1)/2
const WATER=-8.
const OLD={
	4:Vector3(1285,-8,209),
	7:Vector3(-535,-8,1251),
	17:Vector3(1125,-8,620),
	18:Vector3(-1115,-8,1877),
	16:Vector3(1385,-8,1840)}
const DIR="res://assets/east29/"

class Survey:
	var sea
	var data
	var roads

	func _init():
		var old=FileAccess.open("res://assets/highroad/cordillera.land",FileAccess.READ)
		data=old.get_buffer(2049*2049*4).to_float32_array()
		roads=old.get_buffer(2049*2049)
		old.close()
		var patch=FileAccess.open(DIR+"approach.land",FileAccess.READ)
		for k in 2:
			var head=patch.get_buffer(16).to_int32_array()
			var area=head[2]*head[3]
			var h=patch.get_buffer(area*4).to_float32_array()
			var r=patch.get_buffer(area)
			var base=(head[0]>>2)+1024+((head[1]>>2)+1024)*2049
			for j in head[3]:
				var a=base+j*2049
				var b=j*head[2]
				for i in head[2]:
					data[a+i]=h[b+i]
					roads[a+i]=r[b+i]
		patch.close()
		Isles.raise_isles(data,roads,2049)
		var delta=FileAccess.open(DIR+"delta.land",FileAccess.READ)
		assert(delta.get_length()==CELLS*9+(Plan.COLS-1)*4,"survey and east29_plan.gd dimensions mismatch")
		delta.seek((Plan.COLS-1)*4)
		sea=delta.get_buffer(CELLS*4).to_float32_array()
		delta.close()

	func height(x,z):
		var eastern=x>4096. and z>=-1024. or z>4096. and x>=.0
		var samples=sea if eastern else data
		var stride=Plan.COLS if eastern else 2049
		var u=clampf(x*.25+(.0 if eastern else 1024.),.0,stride-1.001)
		var v=clampf(z*.25+(256. if eastern else 1024.),.0,2047.999)
		var index=int(u)+int(v)*stride
		u-=int(u)
		v-=int(v)
		var low=lerpf(samples[index],samples[index+1],u)
		var high=lerpf(samples[index+stride],samples[index+stride+1],u)
		return lerpf(low,high,v)*(4. if eastern else 1.)

var minima=PackedByteArray()
var raw=PackedByteArray()
var spans=[]
var pegs=PackedVector3Array()
var atlas=Resource.new()
var survey
var checks=0
var failed=0

func block(p:Vector2,radius:float):
	var z0=floori((p.y-NORTH)/8.)
	var x0=floori((p.x-WEST)/8.)
	var cells=ceili(radius/8.)+1
	for z in range(z0-cells,z0+cells+1):
		for x in range(x0-cells,x0+cells+1):
			if Vector2(x*8.+WEST+4,z*8.+NORTH+4).distance_to(p)<radius:
				minima[x+z*COLS]=0

func bridge_survey():
	var lines=JSON.parse_string(FileAccess.get_file_as_string(DIR+"roads.trail")).bridges
	for j in lines.size():
		var b=lines[j]
		var p=Vector2(b[0],b[1])
		var q=Vector2(b[2],b[3])
		var f=p.direction_to(q)
		var length=p.distance_to(q)
		var count=maxi(2,roundi(length/b[8]))
		if j in [2,3,5,7]:count=3*maxi(1,roundi(length/(b[8]*3.)))
		var gap=length/count
		var edge=b[7]*.5-1.76
		for i in range(1,count):block(p+f*i*gap,13.5)
		spans.append({"a":p,"b":q,"f":f,"length":length,"count":count,"gap":gap,"edge":edge,"base":b[4],"end":b[5],"lift":b[6]})
	var berths=OLD.merged(Isles.BERTHS).merged(Hydro.BERTHS)
	for n in berths:
		var port=berths[n]
		for k in range(-4,79,5):
			var p=port-Hydro.out(n)*k
			block(Vector2(p.x-5.,p.z),14.)
		if not Hydro.BERTHS.has(n):continue
		for k in [68,155]:
			for s in [-1,1]:
				var q=port+Hydro.out(n)*k+Vector3.RIGHT*s*22.
				if survey.height(q.x,q.z)<-12.:pegs.append(q)
	for z in [5267,5409]:
		for s in [-1,1]:pegs.append(Vector3(4001+s*14,WATER,z))

func tide_inks():
	# Co-register with the existing 8 m maritime atlas. Draw only the ocean,
	# fading into the original hillshade and transport routes at the edges.
	var inks=PackedByteArray()
	inks.resize(WIDTH*HEIGHT*4)
	var colors=[Color("ee8f4692"),Color("e6bd6285"),Color("6bc79c61"),Color("488c9c46"),Color("13516a53"),Color("1238535f")]
	for j in HEIGHT:
		for i in range(512 if j<640 else 0,WIDTH):
			var index=(i+512)+(j+384)*COLS
			var depth=raw[index]
			if depth==0:continue
			var level=0 if depth<5 else (1 if depth<9 else (2 if depth<17 else (3 if depth<30 else (4 if depth<49 else 5))))
			var ink=colors[level]
			if depth>10 and (raw[index-1]/10!=depth/10 or raw[index-COLS]/10!=depth/10):ink=Color("91c2bb59")
			inks.encode_u32((i+j*WIDTH)*4,ink.to_abgr32())
	var sheet=Resource.new()
	sheet.set_meta("size",Vector2i(WIDTH,HEIGHT))
	sheet.set_meta("inks",inks)
	check(ResourceSaver.save(sheet,Hydro.INK,ResourceSaver.FLAG_COMPRESS)==OK,"atlas write")

func coast():
	for q in Soundings.RAFTS:
		var p=Vector2(q.p.x,q.p.z)
		# The service buoy is 28 m in front of the work deck.
		for x in range(-9,10,3):
			for z in [-5,0,5]:block(p+Vector2(x,z).rotated(-q.yaw),9.51)
		if q.id==221:block(p+Vector2(16.3,-3.16).rotated(-q.yaw),13.)
	for v in Soundings.MOORINGS:block(Vector2(v.x,v.y),14.)
	for p in Soundings.TOWERS:block(p,16.)
	var areas=[Soundings.FREIGHT,Soundings.QUAY]
	for n in Hydro.W.SITES:
		# The existing berth survey already excludes the main pontoon.
		var layout=Hydro.W.area(n)
		areas.append(layout[1])
		areas.append(layout[2])
	for p in Hydro.W.BEACONS:block(Vector2(p.x,p.z),11.82)
	for p in Hydro.W.PENS:
		areas.append(Rect2(Vector2(p.x,p.z)-Hydro.W.PEN_EXTENT,2.*Hydro.W.PEN_EXTENT))
	for shape in areas:
		for x in range(int(shape.position.x),int(shape.end.x)+3,5):
			for z in range(int(shape.position.y),int(shape.end.y)+3,5):
				block(Vector2(x,z),12.)

func tidal_chart():
	raw.resize(ROWS*COLS)
	minima.resize(raw.size())
	for j in range(5,ROWS-5):
		var east_j=j>=384
		for i in range(5,COLS-5):
			if (j<384 and i>=1019) or (j>=1019 and i<517):continue
			var east=east_j and (i>=1024 or j>=1024)
			var stride=Plan.COLS if east else 2049
			var origin=(i-512)*2+(j-384)*2*stride if east else i*2+j*2*stride
			var samples=survey.sea if east else survey.data
			var high=-INF
			for k in 3:
				var r=origin+k*stride
				high=maxf(high,maxf(samples[r],maxf(samples[r+1],samples[r+2])))
			var depth=WATER-high*(4. if east else 1.)
			raw[i+j*COLS]=clampi(floori(depth*2.),0,255)
	for j in range(6,ROWS-6):
		for i in range(6,COLS-6):
			var r=j*COLS+i
			if raw[r]<Hydro.REQUIRED:continue
			var margin=255
			for k in [r-COLS,r,r+COLS]:margin=mini(margin,mini(raw[k-1],mini(raw[k],raw[k+1])))
			minima[r]=margin

func check(valid,msg):
	checks+=1
	if valid:return
	if failed<8:print("FAIL ",msg)
	failed+=1

func add_link(links,h,start,finish):
	var key=Hydro.route_key(start,finish)
	if links.has(key):return
	var route=h.corridor(start,finish)
	if route.is_empty():
		check(false,"empty route "+str(key))
		return
	var p=start
	for q in route:
		check(h.visible_path(p,q),"obstacle in baked link "+str(p)+" → "+str(q))
		p=q
	links[key]=PackedVector3Array(route)

func preload_routes(h):
	# Survey the common departure and approach legs once. Manual diversions
	# still plan from the real boat position and probe the current world.
	var links={}
	var grounds=preload("res://scripts/east29_traffic_nets.gd").GROUND
	for i in Hydro.LOOP:
		var start=Hydro.BERTHS[i]+Hydro.out(i)*39.
		for j in Hydro.LOOP:
			if i!=j:add_link(links,h,start,Hydro.BERTHS[j]+Hydro.out(j)*39.)
		for spot in grounds:
			var end=spot[1]+spot[1].direction_to(start)*17.
			add_link(links,h,start,end)
			add_link(links,h,end,start)
		for row in Soundings.RAFTS:
			if row.id!=i:continue
			var stop=Soundings.buoy(row)
			add_link(links,h,start,stop)
			add_link(links,h,stop,start)
			add_link(links,h,stop,Hydro.BERTHS[row.bound]+Hydro.out(row.bound)*39.)
	for j in Hydro.W.POSTS.size():
		var post=Hydro.W.POSTS[j]
		for id in Hydro.W.SITES:
			var departure=Hydro.BERTHS[id]+Hydro.out(id)*39.
			add_link(links,h,departure,post)
			add_link(links,h,post,departure)
		for k in Hydro.W.POSTS.size():
			if j==k:continue
			add_link(links,h,post,Hydro.W.POSTS[k])
	atlas.set_meta("links",links)
	print("surveyed ",links.size()," inshore links")

func validate(hydro):
	for a in Hydro.LOOP:
		for b in Hydro.LOOP:
			if a==b:continue
			var start=Hydro.BERTHS[a]+Hydro.out(a)*39.
			var finish=Hydro.BERTHS[b]+Hydro.out(b)*39.
			var t=Time.get_ticks_usec()
			var path=hydro.corridor(start,finish)
			print(a,"→",b," ",(Time.get_ticks_usec()-t)*.001," ms ",path)
			check(not path.is_empty(),"no channel")
			var previous=start
			for next in path:
				var count=ceili(previous.distance_to(next)/2.)
				for j in count:
					var at=previous.lerp(next,float(j)/count)
					check(survey.height(at.x,at.z)<-12. and hydro.clear_of_piers(at),"shoal at "+str(at))
				previous=next

func _initialize():
	var t=Time.get_ticks_msec()
	survey=Survey.new()
	tidal_chart()
	bridge_survey()
	coast()
	tide_inks()
	atlas.set_meta("size",Vector2i(COLS,ROWS))
	atlas.set_meta("spans",spans)
	atlas.set_meta("pegs",pegs)
	atlas.set_meta("minima",minima)
	preload_routes(Hydro.new(atlas))
	validate(Hydro.new(atlas))
	if failed==0:check(ResourceSaver.save(atlas,Hydro.DIR,ResourceSaver.FLAG_COMPRESS)==OK,"write failure")
	print("Survey ",checks," checks, ",failed," errors, ",Time.get_ticks_msec()-t,"ms")
	quit(1 if failed else 0)
