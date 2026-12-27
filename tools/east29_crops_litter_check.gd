extends "res://tools/east30_ibera_check.gd"
# Headless stress test of shaded valleys, exposed crowns, roads and pads.
const TEST_EAST=[Vector2(4760.,416.),Vector2(4360.,-368.),Vector2(6904.,3460.),Vector2(2352.,6280.),Vector2(2488.,5288.),Vector2(8440.,5576.),Vector2(13440.,2312.),Vector2(12280.,2736.),Vector2(11216.,2840.)]
const TEST_NORTH=[Vector2(7208.,-1800.),Vector2(5248.,-2400.),Vector2(11432.,-3632.),Vector2(11568.,-2960.)]
const TEST_WEST=[Vector2(-3284.,5148.),Vector2(-1408.,4990.),Vector2(-1616.,5470.),Vector2(-1208.,5966.)]
var census=PackedInt32Array()
var units=0
var min_clear=INF
var max_lift=.0
var peak_brush=[0,0]
var peak_draws=[0,0]
var peak_triangles=[0,0]
var cost=PackedInt32Array()

# The headless dummy rendering backend returns the identity when asked
# for MultiMesh instance transforms. Inspect actual submitted transforms.
class Recorder extends Wood:
	func draw_field(mesh,items,origin,start,stop,shadow=true,parent=null,tints=null):
		var node=super(mesh,items,origin,start,stop,shadow,parent,tints)
		if node:node.set_meta("submitted",items)
		return node

func _inspect(ground,p:Vector3):
	var detail=int(ground.world.g.fast)
	var brush=0
	var draws=0
	var triangles=0
	for key in ground.tiles:
		var tile=ground.tiles[key][0]
		if not tile:continue
		var layer_brush=0
		for node in tile.get_children():
			var mm=node.multimesh
			var i=ground.copse.find(mm.mesh)
			if i<0:continue
			census[i]+=mm.instance_count
			brush+=mm.instance_count
			layer_brush+=1
			var range_m=p.distance_to(tile.position)
			if range_m<node.visibility_range_end:
				draws+=1
				triangles+=mm.instance_count*mm.mesh.surface_get_array_index_len(0)/3
			var emitted=node.get_meta("submitted")
			verify(emitted.size()==mm.instance_count,"submitted transforms")
			for xform in emitted:
				var pos=tile.position+xform.origin
				var height=ground.survey.height(pos.x,pos.z)
				var delta=absf(height-pos.y)
				max_lift=maxf(max_lift,delta)
				var road=ground.survey.trail(pos.x,pos.z)
				min_clear=minf(min_clear,road)
				verify(delta<.067,"ground lift "+str(pos))
				verify(road>5.41,"road corridor "+str(pos))
				if ground.closed.has(key):verify(ground._free(key,pos.x,pos.z),"easement")
				verify(xform.basis.determinant()>.027,"orientation")
				units+=1
		verify(layer_brush<=2,"draws per cell")
	peak_brush[detail]=maxi(peak_brush[detail],brush)
	peak_draws[detail]=maxi(peak_draws[detail],draws)
	peak_triangles[detail]=maxi(peak_triangles[detail],triangles)

func _exercise(cover,places:Array):
	verify(not cover.shade.is_empty(),"8 m canopy map")
	verify(cover.copse.size()==9,"nine shared species")
	verify(cover.survey.ground.get_shader_parameter("organic")!=null,"bedding map")
	for fast in [false,true]:
		cover.world.g.fast=fast
		for spot in places:
			var p=Vector3(spot.x,cover.survey.height(spot.x,spot.y),spot.y)
			for frame in 54:
				var start=Time.get_ticks_usec()
				cover.step(p)
				cost.append(Time.get_ticks_usec()-start)
				if cover.wait.is_empty():break
			verify(cover.wait.is_empty() and cover.tiles.size()<60,"finite cell jobs")
			_inspect(cover,p)
			cover.stop()
			verify(cover.count==0 and cover.tiles.is_empty(),"release cells")
			await process_frame
	for pad in cover.survey.pads:
		var key=cover._tile(Vector3(pad[0],pad[4],pad[1]))
		cover._make(key)
		if pad[2]>=21. and pad[3]>=21.:verify(cover.tiles[key][1]==0,"central pad "+str(pad))
		cover.stop()
	for road in cover.survey.routes.values():
		for pos in [road.line[road.line.size()/4],road.line[road.line.size()/2]]:
			var key=cover._tile(pos)
			for i in range(-1,2):
				for j in range(-1,2):cover._make(key+Vector2i(i,j))
			_inspect(cover,pos)
			cover.stop()
			await process_frame

func _region(stage,western:bool):
	root.add_child(stage)
	stage.trees=Recorder.new()
	stage.setup()
	var fields=Crops.new(stage)
	var woods=Canopy.new(stage,fields)
	if western:
		await _exercise(woods.floor_cover,TEST_EAST)
		await _exercise(woods.headlands,TEST_WEST)
		stage.land.ibera.stop()
	else:
		await _exercise(woods.uplands,TEST_NORTH)
		stage.land.marches.stop()
	woods.stop()
	stage.free()
	await process_frame

func probe():
	census.resize(9)
	await _region(Cove.new(),true)
	await _region(RidgeStage.new(),false)
	for i in 9:verify(census[i]>0,"species "+str(i))
	verify(peak_draws[0]<=54 and peak_draws[1]<=42,"draw cap")
	cost.sort()
	print(units," forest clusters ",census," road clearance ",min_clear," lift ",max_lift)
	print("Peak [normal, fast] loaded clusters ",peak_brush," viewable draws ",peak_draws," full triangles before LOD ",peak_triangles)
	print("CPU p50/p95/p99/max (us) ",cost[cost.size()/2]," / ",cost[int(cost.size()*.95)]," / ",cost[int(cost.size()*.99)]," / ",cost[-1])
	print("Forest floor checks ",passed," passed, ",failed," failed")
	quit(1 if failed else 0)
