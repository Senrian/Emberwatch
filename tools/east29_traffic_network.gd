extends SceneTree
# The mainland and Ibera are separate road components. Navigation does
# not invent a driveable bridge across the water. Use the urban grid and
# bridge centrelines. Destination trees are baked once so a missed turn in
# play can never cause a graph search or a frame-time spike.
const Plan=preload("res://scripts/east29_plan.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const DEST="res://assets/east29_traffic/itinerary.res"
const SOURCE="res://assets/east29/roads.trail"
const BUCKET=128.
var points=PackedVector2Array()
var links=[]
var cells={}
var bins={}
var routes={}
var result=Resource.new()
var heap=[]
var costs=PackedFloat32Array()
var next=PackedInt32Array()
var ends=PackedInt32Array()
var cells_used=0
var fail=0
var tests=0

func check(good,label):
	tests+=1
	if good:return
	fail+=1
	if fail<10:print("FAIL ",label)

func _point(p):
	var cell=Vector2i((p/4.).floor())
	var nearest=-1
	var best=2.18*2.18
	for x in [-1,0,1]:
		for y in [-1,0,1]:
			var key=cell+Vector2i(x,y)
			for i in cells.get(key,[]):
				var distance=p.distance_squared_to(points[i])
				if distance<best:
					best=distance
					nearest=i
	if nearest>=0:return nearest
	var id=points.size()
	points.append(p)
	links.append([])
	if not cells.has(cell):cells[cell]=[]
	cells[cell].append(id)
	var bin=Vector2i((p/BUCKET).floor())
	if not bins.has(bin):bins[bin]=[]
	bins[bin].append(id)
	return id

func line(points_in,key):
	var previous=-1
	var ids=PackedInt32Array()
	for p in points_in:
		var id=_point(p)
		if key.begins_with("span"):points[id]=p
		if previous==id:continue
		if previous!=-1 and not id in links[previous]:
			links[previous].append(id)
			links[id].append(previous)
		ids.append(id)
		previous=id
	routes[key]=ids

func straight(a,b,spacing,key):
	var n=roundi(a.distance_to(b)/spacing)
	var polyline=PackedVector2Array()
	for j in n+1:polyline.append(a.lerp(b,j/float(n)))
	line(polyline,key)

func survey():
	for j in range(-6,7):
		straight(Plan.grid(j,-6),Plan.grid(j,6),16.,"ns%d"%j)
		straight(Plan.grid(-6,j),Plan.grid(6,j),16.,"ew%d"%j)
	var records=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	for r in records.roads:
		var source=PackedVector2Array()
		for p in r.points:source.append(Vector2(p[0],p[2]))
		line(source,r.id)
	for j in records.bridges.size():
		var b=records.bridges[j]
		straight(Vector2(b[0],b[1]),Vector2(b[2],b[3]),8.,"span%d"%j)
	preload("res://tools/east30_viaduct_routes.gd").supplement(self)
	var degrees=PackedByteArray()
	for adj in links:degrees.append(adj.size())
	for k in bins:bins[k]=PackedInt32Array(bins[k])
	result.set_meta("size",BUCKET)
	result.set_meta("points",points)
	result.set_meta("degree",degrees)
	result.set_meta("bins",bins)
	result.set_meta("roads",routes)
	result.set_meta("trail_length",FileAccess.get_file_as_bytes(SOURCE).size())

func insert(id,cost):
	var item=Vector2(cost,id)
	var j=heap.size()
	heap.append(item)
	while j>0:
		var parent=(j-1)>>1
		if heap[parent].x<=item.x:break
		heap[j]=heap[parent]
		j=parent
	heap[j]=item

func take():
	var head=heap[0]
	var last=heap.pop_back()
	if not heap.is_empty():
		var j=0
		while j*2+1<heap.size():
			var child=j*2+1
			if child+1<heap.size() and heap[child+1].x<heap[child].x:child+=1
			if heap[child].x>=last.x:break
			heap[j]=heap[child]
			j=child
		heap[j]=last
	return head

func solve(id):
	var mark=Stops.AIR[id] if id in Stops.AIR else Sites.pos(id)
	var end=0
	var gap=INF
	for i in points.size():
		var dist=points[i].distance_squared_to(mark)
		if dist<gap:
			gap=dist
			end=i
	check(gap<24.*24.,"site access "+str(id))
	if id in Stops.AIR:result.set_meta("airport_%d"%id,end)
	else:ends.append(end)
	costs.resize(points.size())
	costs.fill(INF)
	next.resize(points.size())
	next.fill(-1)
	heap.clear()
	costs[end]=sqrt(gap)
	next[end]=end
	insert(end,costs[end])
	while not heap.is_empty():
		var work=take()
		var j=int(work.y)
		if work.x>costs[j]+.001:continue
		for q in links[j]:
			var via=costs[j]+points[j].distance_to(points[q])
			if via>=costs[q]-.001:continue
			costs[q]=via
			next[q]=j
			insert(q,costs[q])
	for j in points.size():
		if (mark.x<.0)!=(points[j].x<.0):
			check(next[j]<0 and is_inf(costs[j]),"no cross-ocean shortcut")
			continue
		check(next[j]>=0 and is_finite(costs[j]),"network connectivity")
		if j!=end:check(costs[next[j]]<costs[j],"acyclic guidance")
	result.set_meta("toward_%d"%id,next.duplicate())
	result.set_meta("metres_%d"%id,costs.duplicate())

func _initialize():
	var started=Time.get_ticks_msec()
	survey()
	for j in Sites.TOWNS.size():solve(Sites.FIRST+j)
	for id in Stops.AIR:solve(id)
	result.set_meta("ends",ends)
	var forecourts=PackedVector2Array()
	for j in Sites.TOWNS.size():forecourts.append(Sites.pos(Sites.FIRST+j))
	result.set_meta("forecourts",forecourts)
	var output=OS.get_environment("EMBER_VIADUCT_TEST")+"/itinerary.res" if "--staged" in OS.get_cmdline_user_args() else DEST
	if fail==0:
		check(ResourceSaver.save(result,output,ResourceSaver.FLAG_COMPRESS)==OK,"bundle")
		var verify=load(output)
		check(verify.get_meta("ends")==ends,"round trip")
	print("Network ",points.size()," points, ",routes.size()," roads and spans, ",ends.size()," destinations, ",Time.get_ticks_msec()-started," ms bake")
	print("Checks ",tests,", failures ",fail)
	quit(1 if fail else 0)
