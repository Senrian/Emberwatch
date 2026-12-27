extends RefCounted
# Inshore soundings. The legacy Mistral chart stays independent unless
# someone takes a manual voyage out of its original survey.
const Soundings=preload("res://scripts/east29_traffic_soundings.gd")
var moorings=Soundings.new()
const W=preload("res://scripts/east29_traffic_piers.gd")
const KEYS={1:210,2:219,3:221,5:231,6:232}
const BERTHS={210:Vector3(5413,-8,2328),219:Vector3(3605,-8,5550),221:Vector3(6933,-8,4622),
	231:W.BERTHS[231],232:W.BERTHS[232]}
const LOOP=[210,221,232,231,219]
const DIR="res://assets/east29_traffic/chart.res"
const INK="res://assets/east29_traffic/depths.res"
const WEST=-4096
const NORTH=-4096
const ROWS=1408
const COLS=(preload("res://scripts/east29_plan.gd").COLS-1)/2+512
var stride=COLS
const CELL=8
const WATER=-8.
const GRID=16.
const REQUIRED=9 # Minimum sounding in half metres.
var chart:PackedByteArray
var gates=[]
var pegs:PackedVector3Array
var regions=[]
var atlas
var tint
var trunks={}

func _init(resource=null):
	atlas=load(DIR) if resource==null else resource
	if not atlas:return
	trunks=atlas.get_meta("links",{})
	chart=atlas.get_meta("minima")
	stride=chart.size()/ROWS
	gates=atlas.get_meta("spans")
	pegs=atlas.get_meta("pegs")
	for gate in gates:
		regions.append(Rect2(gate.a,Vector2.ZERO).expand(gate.b).grow(24.))

static func out(id):
	return Vector3.FORWARD if id==221 else Vector3.BACK

static func home_yaw(id):
	return .0 if id==221 else PI

func safe(p):
	var x=floori((p.x-WEST)/CELL)
	var z=floori((p.z-NORTH)/CELL)
	return x>=0 and x<stride and z>=0 and z<ROWS and chart[x+z*stride]>=REQUIRED

func clear_of_piers(p,tall=false):
	var at=Vector2(p.x,p.z)
	if not moorings.clear(at):return false
	for j in regions.size():
		if not regions[j].has_point(at):continue
		var span=gates[j]
		var along=(at-span.a).dot(span.f)
		if along<.0 or along>span.length:continue
		var across=absf((at-span.a).cross(span.f))
		if across>span.edge+3.2:continue
		var pier=roundi(along/span.gap)
		if pier>0 and pier<span.count and absf(along-pier*span.gap)<2.68 and absf(across-span.edge)<2.42:return false
		if tall and across<span.edge+2.7:
			var u=along/span.length
			var road=lerpf(span.base,span.end,u)+span.lift*smoothstep(.0,1.,1.-absf(2.*u-1.))
			if road-WATER<14.2:return false
	return true

func visible_path(start,finish):
	var count=maxi(1,ceili(start.distance_to(finish)/4.9))
	var delta=(finish-start)/count
	var p=start
	for i in count+1:
		if not safe(p):return false
		p+=delta
	return true

func _nearest(graph,p,world):
	var center=Vector2i(roundi(p.x/GRID),roundi(p.z/GRID))
	var best=INF
	var pick=null
	for r in [1,3,7,13]:
		for j in range(-r,r+1):
			for i in range(-r,r+1):
				var cell=center+Vector2i(i,j)
				if not graph.region.has_point(cell) or graph.is_point_solid(cell):continue
				var goal=cell_pos(cell)
				var gap=goal.distance_squared_to(p)
				if gap>=best:continue
				if not visible_path(p,goal) and (not world or not world._visible_path(p,goal)):continue
				best=gap
				pick=cell
		if pick!=null:return pick
	return null

func cell_pos(i):
	return Vector3(i.x*GRID,WATER,i.y*GRID)

static func route_key(start,finish):
	return Vector4i(roundi(start.x),roundi(start.z),roundi(finish.x),roundi(finish.z))

func corridor(start,finish,world=null):
	var direct:Array[Vector3]=[]
	var key=route_key(start,finish)
	if not trunks.is_empty() and not trunks.has(key):
		# The helmsman stops just short of the exact arrival coordinate.
		# Accept a small drift only when both surveyed endpoints still match.
		for candidate in trunks:
			if absi(candidate.x-key.x)>2 or absi(candidate.y-key.y)>2:continue
			if absi(candidate.z-key.z)>2 or absi(candidate.w-key.w)>2:continue
			key=candidate
			break
	if trunks.has(key):
		direct.assign(trunks[key])
		direct[-1]=finish
		return direct
	if visible_path(start,finish):
		direct.append(finish)
		return direct
	# Restrict the heavy grid to the actual trip's chart window. The first
	# pass covers the regular ferry lanes, the second allows detours
	# from the seaward side of an island or another arm of the estuary.
	for radius in [31,86,190]:
		var path=_sound(start,finish,world,radius)
		if not path.is_empty():return path
	return direct

func _sound(start,finish,world,radius):
	var result:Array[Vector3]=[]
	var a=Vector2i(roundi(start.x/GRID),roundi(start.z/GRID))
	var b=Vector2i(roundi(finish.x/GRID),roundi(finish.z/GRID))
	var bounds=Rect2i(a,Vector2i.ONE).expand(b).grow(radius).intersection(Rect2i(-255,-255,stride/2-4,ROWS/2-4))
	var graph=AStarGrid2D.new()
	graph.cell_size=Vector2(GRID,GRID)
	graph.region=bounds
	graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	for z in range(bounds.position.y,bounds.end.y):
		var row=(z*2+512)*stride+512
		for x in range(bounds.position.x,bounds.end.x):
			var index=row+x*2
			var margin=mini(mini(chart[index],chart[index-1]),mini(chart[index-stride],chart[index-stride-1]))
			if margin<REQUIRED:graph.set_point_solid(Vector2i(x,z))
			elif margin<17:graph.set_point_weight_scale(Vector2i(x,z),1.38)
	var src=_nearest(graph,start,world)
	var dst=_nearest(graph,finish,world)
	if src==null or dst==null:return result
	var cells=graph.get_id_path(src,dst)
	if cells.is_empty():return result
	var previous=start
	var first=0
	while first<cells.size():
		var low=first
		var high=cells.size()-1
		if visible_path(previous,finish):break
		while low<high:
			var mid=(low+high+1)>>1
			if visible_path(previous,cell_pos(cells[mid])):low=mid
			else:high=mid-1
		var target=cell_pos(cells[low])
		if previous.distance_to(target)>.5:result.append(target)
		previous=target
		first=low+1
	result.append(finish)
	return result

# Clip every segment independently. A long north/south run spans two atlas
# sheets and often has neither endpoint on the currently visible one.
func segment(u,box,from,to,color):
	var dir=to-from
	var lower=.0
	var upper=1.
	for axis in 2:
		if absf(dir[axis])<.0001:
			if from[axis]<box.position[axis] or from[axis]>box.end[axis]:return
			continue
		var a=(box.position[axis]-from[axis])/dir[axis]
		var b=(box.end[axis]-from[axis])/dir[axis]
		lower=maxf(lower,minf(a,b))
		upper=minf(upper,maxf(a,b))
	if lower>=upper:return
	var start=from+dir*lower
	var end=from+dir*upper
	u.draw_line(start,end,Color("0a191ecf"),5.3,true)
	u.draw_line(start,end,color,2.75,true)

func xy(p):return Vector2(p.x,p.z)

func draw_chart(b,u,m):
	if not tint and ResourceLoader.exists(INK):
		var sheet=load(INK)
		var size=sheet.get_meta("size",Vector2i(1280,1024))
		tint=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,sheet.get_meta("inks")))
	if tint:
		var survey=Rect2(Vector2(.0,-1024.),Vector2(tint.get_size())*8.)
		var part=m.span.intersection(survey)
		if part.has_area():
			var dest=Rect2(m.proj(part.position),m.proj(part.end)-m.proj(part.position))
			u.draw_texture_rect_region(tint,dest,Rect2((part.position-survey.position)*.125,part.size*.125))
	var prev=m.proj(xy(b.pos))
	for p in b._routes:
		var next=m.proj(xy(p))
		segment(u,m.map,prev,next,Color("fff2a3"))
		if m.map.grow(-4.).has_point(next):u.draw_circle(next,3.17,Color("fff8cd"))
		prev=next
	for i in KEYS:
		var id=KEYS[i]
		var at=m.proj(xy(BERTHS[id]))
		if not m.map.grow(-17.).has_point(at):continue
		u.draw_circle(at,11.,m.dim)
		u.txt(str(i),at.x,at.y+5.,15,u.GREEN,u.nums,1)
		if at.distance_to(u.mouse)<13.:
			var x=clampf(at.x,m.map.position.x+57.,m.map.end.x-57.)
			u.txt(b.world.site_name(id)+"码头",x,at.y+26.,16,u.GREEN,u.cn,1,true)
	for i in Soundings.RAFTS.size():
		var row=Soundings.RAFTS[i]
		var point=m.proj(xy(row.p))
		if not m.map.grow(-11.).has_point(point):continue
		var shade=u.GREEN if i not in b.flotilla.signed else u.ASH
		u.draw_rect(Rect2(point-Vector2(7.,7.),Vector2(14.,14.)),m.dim)
		u.draw_rect(Rect2(point-Vector2(4.,4.),Vector2(8.,8.)),shade)
		if point.distance_to(u.mouse)<13. or b.flotilla.seeking==i:
			u.txt(row.name,point.x,point.y+24.,16,shade,u.cn,1,true)
	for j in b.Nets.GROUND.size():
		var point=xy(b.Nets.GROUND[j][1])
		var at=m.proj(point)
		if not m.map.grow(-11.).has_point(at):continue
		var gone=j in b.fishery.taken
		var color=u.ASH if gone else u.AMBER
		u.draw_circle(at,8.,m.dim)
		u.draw_arc(at,5.,.0,TAU,17,color,1.36,true)
		if not gone:u.draw_circle(at,2.31,color)
		var focus=at.distance_to(u.mouse)<23. or b.fishery.seeking==j
		if focus:
			var text=b.Nets.GROUND[j][0]+("   已收网" if gone else "   %.1f m"%b._depth(b.Nets.GROUND[j][1]))
			var x=clampf(at.x,m.map.position.x+86.,m.map.end.x-86.)
			u.txt(text,x,at.y+24.,16,color,u.cn,1,true)
