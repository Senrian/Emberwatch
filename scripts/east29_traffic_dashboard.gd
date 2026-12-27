extends RefCounted
const MATERIALS=preload("res://assets/east29_traffic/road_materials.tres")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Route=preload("res://scripts/east29_traffic_route.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Sites=preload("res://scripts/east29_sites.gd")
var w
var route
var mount=Node3D.new()
var screen=MeshInstance3D.new()
var map=MATERIALS.get_meta("nav").duplicate()
var speed
var title
var note
var distance
var changed=-1
var previous=.0
var previous_title=""
var loaded=false
var mapped=false
var survey=PackedVector4Array()
var last_mark=Vector2.INF
var marker=Vector2.INF
var marked_name=""

func _init(view):
	w=view.w
	route=Route.new(view.resources.get("itinerary"),true)
	mount.name="车载导航"
	mount.visible=false
	view.parent.add_child(mount)
	screen.mesh=QuadMesh.new()
	screen.mesh.size=Vector2(.341,.201)
	screen.position=Vector3(.0,.838,-.662)
	screen.rotation.x=-.321
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.material_override=map
	mount.add_child(screen)
	speed=view.label(screen,"",Vector3(.099,.064,.003),.0,.032,"e1f1ed",3.)
	title=view.label(screen,"",Vector3(.099,.002,.003),.0,.019,"9ff3c9",3.)
	note=view.label(screen,"",Vector3(.099,-.033,.003),.0,.016,"f4db97",3.)
	distance=view.label(screen,"",Vector3(.099,-.071,.003),.0,.018,"d5e1dc",3.)

func marked():
	if not w.get("east") or not w.east.get("atlas"):return -1
	if not loaded:
		map.set_shader_parameter("atlas",w.east.atlas.atlas)
		map.set_shader_parameter("track",w.land.east.ground.get_shader_parameter("track"))
		if w.land.get("road_tex"):map.set_shader_parameter("old_roads",w.land.road_tex)
		if w.land.get("marches"):
			map.set_shader_parameter("mountain",w.land.marches.ground.get_shader_parameter("stripe"))
		if w.land.get("ibera"):map.set_shader_parameter("island",w.land.ibera.ground.get_shader_parameter("stripe"))
		loaded=true
	if not mapped and w.east.atlas.get("world") and w.east.atlas.world.sheet:
		map.set_shader_parameter("relief",w.east.atlas.world.sheet)
		map.set_shader_parameter("bound",true)
		mapped=true
	marker=Vector2.INF
	var atlas=w.east.atlas
	if atlas.destination>=0:return atlas.destination
	if atlas.get("world"):
		var chart=atlas.world
		var id=chart.target_id()
		if id in Stops.AIR:return id
		# Pins and northern destinations outside the precomputed road
		# graph show heading and direct range only. Never draw a road
		# over a lake or a cliff just because the user marked a point.
		if id>=0 and chart.points.has(id):
			marker=chart.points[id]
			marked_name=chart.names.get(id,"地图标记")
			return Route.PIN
		if chart.pin_visible():
			marker=chart.pin
			marked_name="地图标记"
			return Route.PIN
	elif w.get("airways") and w.airways.choice>=4:return 137+w.airways.choice
	return -1

func step(dt,body,car,cabin):
	var id=marked()
	route.update(dt,car,id,marker)
	var show_map=cabin and (mapped or Route.mapped(car.p))
	var opened=show_map and not mount.visible
	mount.visible=show_map
	if not show_map:return
	if loaded and car.p.distance_squared_to(last_mark)>26.*26.:_bridges(car.p)
	mount.global_transform=body.global_transform
	var km=roundi(absf(car.speed)*3.6)
	if opened or km!=changed:
		speed.text="%03d  km/h"%km
		changed=km
	if route.updated or opened:
		map.set_shader_parameter("legs",route.trace)
		map.set_shader_parameter("destination",route.marker if route.guiding() else Vector2(-32000.,-32000.))
		if id==Route.PIN:
			title.text=marked_name
			note.text=route.hint()
			distance.text="直距 "+route.format(route.remaining)
		elif id>=0 and not route.network:
			title.text="车载导航"
			note.text="正在读取路网"
			distance.text=""
		elif route.known(id):
			title.text=Stops.AIR_NAME[id] if id in Stops.AIR else Sites.name_of(id)
			note.text=route.hint()
			distance.text=route.format(route.remaining)
		else:
			var nearest=Sites.closest(car.p)
			var town=Sites.pos(nearest).distance_to(car.p)<152.
			title.text=Sites.name_of(nearest) if town else ("澄湾市" if Plan.blocks(car.p) else "城际公路")
			note.text="M 选点  空格导航"
			distance.text="路线待选"
	var tone=1.04-.368*w.land.night
	if absf(previous-tone)>.026:
		previous=tone
		map.set_shader_parameter("brightness",tone)
	map.set_shader_parameter("pose",Vector4(car.p.x,car.p.y,car.f.x,car.f.y))
	map.set_shader_parameter("scale_m",388. if Plan.blocks(car.p) else 638.)

# Nearby bridge centerlines use only a few points from each road survey.
# The heading display still shows all roads when no destination is marked.
func _bridges(p):
	last_mark=p
	survey.clear()
	for area in [w.land.east,w.land.get("marches"),w.land.get("ibera")]:
		if not area or not area.get("bridges"):continue
		for row in area.bridges:
			var first=Vector2(row[0],row[1])
			var last=Vector2(row[2],row[3])
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,first,last))>596.*596.:continue
			survey.append(Vector4(first.x,first.y,last.x,last.y))
	if p.distance_squared_to(Vector2(5530.,2030.))<638.*638.:
		var line=Stops.airport_road()
		for j in range(0,line.size()-1,2):
			var q=line[j]
			var r=line[mini(j+2,line.size()-1)]
			survey.append(Vector4(q.x,q.y,r.x,r.y))
	if w.land.get("viaduct"):
		for r in w.land.viaduct.spans:
			if not r.extent.grow(596.).has_point(p):continue
			var begin=0
			while begin<r.line.size()-1 and survey.size()<40:
				var end=mini(begin+16,r.line.size()-1)
				var a=r.line[begin]
				var b=r.line[end]
				if p.distance_squared_to(Vector2(a.x,a.z))<579.*579.:survey.append(Vector4(a.x,a.z,b.x,b.z))
				begin=end
	map.set_shader_parameter("spans",mini(40,survey.size()))
	survey.resize(40)
	map.set_shader_parameter("bridges",survey)
