extends "res://tools/east29_crops_stream_check.gd"
# Test the final surveyed footprints, bus stops and vegetation together.
# Uses the real village placement and paths, without old-world actors, water
# simulation or player state. A road segment is measured at 4 m intervals.
const Planting=preload("res://scripts/east29_planting.gd")
const County=preload("res://scripts/east29_county.gd")
const Property=preload("res://scripts/east29_properties.gd")
const Sites=preload("res://scripts/east29_sites.gd")
class VillageLand extends Land:
	var marches
	var ibera
	var night=.0
	func trail(x,z):
		if x<.0 and z>=4096.:return ibera.trail(x,z)
		if z< -1024. and x>4096.:return marches.trail(x,z)
		return east.trail(x,z)
	func apron(x,z):
		if z< -1180. and preload("res://scripts/ridgewall.gd").zone(x,z,4.):return true
		return preload("res://scripts/airways.gd").reserved_area(x,z)

class Village extends Node:
	var weather={"wet":.0}
	var root=Node3D.new()
	var trees=Wood.new()
	var land=VillageLand.new()
	var player=Node3D.new()
	var g={"fast":false,"player":player,"clock_s":13.}
	func xy(p:Vector3):return Vector2(p.x,p.z)
	func height(x,z):
		if x<.0 and z>=4096.:return land.ibera.height(x,z)
		if z< -1024. and x>4096.:return land.marches.height(x,z)
		return land.east.height(x,z)
	func setup():
		add_child(root)
		add_child(player)
		land.marches=preload("res://scripts/east30_marches.gd").new(land)
		land.ibera=preload("res://scripts/east30_ibera.gd").new(land)
		root.add_child(land.marches.root)
		root.add_child(land.ibera.root)

func neighbourhood(w,fields,props,city,county):
	var host={"w":w,"g":w.g,"county":county,"props":props,"fields":fields,"city":city}
	host.villages=preload("res://scripts/east30_pass.gd").new(host)
	host.canopy=Canopy.new(w,fields)
	host.lane=preload("res://scripts/east29_lane.gd").new(host)
	host.squares=preload("res://scripts/east30_squares.gd").new(host)
	host.lane.edges.clear()
	host.villages.finish_ground()
	return host

func dispose_host(host):
	host.villages.scenery=null
	host.villages.isle=null
	host.w.land.marches.stop()
	host.w.land.ibera.stop()
	host.clear()

func run():
	var w=Village.new()
	root.add_child(w)
	w.setup()
	var fields=Crops.new(w)
	var props=Property.new(w)
	var county=County.new(w,props,fields)
	var host=neighbourhood(w,fields,props,{"benches":[],"posts":[],"trees":[]},county)
	var canopy=host.canopy
	verify(host.squares.routes.size()==13 and host.squares.stalls.size()>=13,"mountain and western squares")
	var n0=fields.tiles
	var t0=Time.get_ticks_usec()
	var garden=Planting.new(w,county,props,fields,true)
	var started=Time.get_ticks_usec()-t0
	print("Planting ",started*.001," ms, ",fields.tiles-n0," tiles. ",county.corners.size()," obstructions.")
	verify(garden.counts.size()==Planting.PALETTE.size(),"all communities")
	var lanes={}
	for road in w.land.east.routes.values()+w.land.marches.routes.values()+w.land.ibera.routes.values():
		var path=road.line
		var width=Planting.WIDTH[road.kind]
		for i in range(1,path.size()):
			var a=w.xy(path[i-1])
			var b=w.xy(path[i])
			if a.is_equal_approx(b):continue
			garden._stamp(lanes,Rect2(a,Vector2.ZERO).expand(b).grow(width+3.6),[a,b,width])
	var minimum=INF
	var nearest=INF
	var solid=0
	var by_center={}
	var arrivals=0
	var reserved=preload("res://scripts/east29_crops_shores.gd").service_zones()
	for id in garden.counts:
		var table=garden.counts[id]
		print("Planting ",id,": ",table.trees," trees, ",table.arrival," arrival, ",table.pots," pots, ",table.wells," wells.")
		verify(table.trees>=(60 if id<=223 else 1),"site planting "+str(id))
		verify(table.arrival>=1,"front shaded "+str(id))
		arrivals+=table.arrival
	for group in fields.blockers.values():
		for body in group:by_center[w.xy(body[0])]=body
	var furniture={}
	for station in county.corners:garden._stamp(furniture,station.grow(3.),station)
	for row in garden.entries:
		var id=row[0]
		var q:Vector2=row[2]
		var node=row[1]
		var p=Vector3(q.x,.0,q.y)
		var tree=node is String or node==Planting.MYRTLE
		var needs=tree or node in [Planting.POT,Planting.CURB,Planting.BLOOM]
		var info=str(id)+" "+str(node)+" "+str(q)
		if needs:
			verify(by_center.has(q),"collision "+info)
			solid+=1
		var pad=by_center[q][1] if by_center.has(q) else .174
		verify(not props.contains(p,pad*.8),"building "+info)
		verify(q.distance_to(Sites.pos(id))>3.5+pad,"entry "+info)
		for area in reserved:
			if area.grow(pad).has_point(q):verify(false,"windfarm or walk "+info)
		for station in furniture.get(garden._cell(q),[]):
			if station.grow(pad*.83).has_point(q):
				verify(false,"bus stop or furnishing "+info)
		for center in Planting.TURNAROUND:
			var clear=q.distance_to(center)-pad
			nearest=minf(nearest,clear)
			verify(clear>=5.,"turnaround "+info)
		for chunk in lanes.get(garden._cell(q),[]):
			var edge=Geometry2D.get_closest_point_to_segment(q,chunk[0],chunk[1])
			var clear=edge.distance_to(q)-chunk[2]-pad
			verify(clear>.1,"traffic lane "+info)
			minimum=minf(minimum,clear)
		if tree:
			for prop in props.nearby(p):
				var local=prop.inv*p
				var gate=prop.inv*prop.entry
				if local.z>gate.z-.39 and local.z<gate.z+4.91:verify(absf(local.x-gate.x)>1.387+pad,"door "+info)
	print("Wide turns ",snappedf(nearest,.001)," m, road shoulder min ",snappedf(minimum,.001)," m. ",arrivals," arrival trees. ",solid," solid checks.")
	print("checks ",passed," ok, ",failed," failed")
	canopy.stop()
	dispose_host(host)
	county.stop()
	fields.stop()
	w.free()
	quit(1 if failed else 0)
