extends RefCounted
# A navigation graph made from the same surveyed polylines as the tyre
# tracks. Shared coordinates at the seventeen junctions become one node.
const Stops=preload("res://scripts/sun_stops.gd")
var graph=AStar2D.new()
var lookup={}
var cells={}
const CELL=92.
var recent=Vector2.INF
var target=-1
var preview=PackedVector2Array()
var length=.0
var waypoints=[]
var edges=0

func _init(lines):
	graph.reserve_space(5500)
	for line in lines:
		var prev=-1
		for pt in line:
			if not lookup.has(pt):
				var index=lookup.size()
				lookup[pt]=index
				graph.add_point(index,pt)
				var cell=Vector2i((pt/CELL).floor())
				if not cells.has(cell):cells[cell]=[]
				cells[cell].append(index)
			var now=lookup[pt]
			if prev>=0 and now!=prev:
				graph.connect_points(prev,now)
				edges+=1
			prev=now
	for i in Stops.LIST.size():waypoints.append(lookup[Stops.point(i)])

func nearest(pos,reach):
	var key=Vector2i((pos/CELL).floor())
	var best=-1
	var radius=reach*reach
	for x in range(-1,2):
		for y in range(-1,2):
			for v in cells.get(key+Vector2i(x,y),[]):
				var score=pos.distance_squared_to(graph.get_point_position(v))
				if score<radius:
					best=v
					radius=score
	return best

func plan(pos,id):
	if id==target and recent.distance_squared_to(pos)<.16:return preview
	target=id
	recent=pos
	length=.0
	preview=PackedVector2Array()
	if not Stops.valid(id):return preview
	var first=nearest(pos,72.)
	if first<0:return preview
	var raw=graph.get_point_path(first,waypoints[id-Stops.FIRST])
	if raw.size()<2:return preview
	# Round off the square corners at junctions, holding the true start and
	# stop. Smoothing an interior vertex only cuts the inside by ~2 metres.
	preview.append(raw[0])
	for j in range(1,raw.size()-1):
		var p=raw[j]
		var turn=absf(raw[j-1].direction_to(p).angle_to(p.direction_to(raw[j+1])))
		if turn>.21:
			var a=p.move_toward(raw[j-1],8.)
			var c=p.move_toward(raw[j+1],8.)
			for k in range(5):
				var t=.25*k
				preview.append(a.lerp(p,t).lerp(p.lerp(c,t),t))
		else:preview.append(p)
	preview.append(raw[raw.size()-1])
	for k in range(1,preview.size()):length+=preview[k-1].distance_to(preview[k])
	return preview
