extends "res://tools/east30_ibera_check.gd"
# Headless. Sweep the two outlying road networks, then measure canopy
# handovers under staggered uploads. No main scene or saved game needed.
var versions={}
var faded=0
var visible_count=0
var blend_peak=.0
var close_lag=INF
var changing_stem=INF
var kept=0
var busy=0
var laps=0
var cost=PackedInt32Array()

func _survey(woods,q):
	var pad_clear=INF
	var road_clear=INF
	var rise=.0
	var mismatch=0
	var stems=0
	var maximum=0
	var dx=PackedFloat32Array()
	var dz=PackedFloat32Array()
	var sx=PackedFloat32Array()
	var sz=PackedFloat32Array()
	for pad in q.pads:
		dx.append(pad[0]);dz.append(pad[1])
		sx.append(pad[2]);sz.append(pad[3])
	for group in woods.districts.values():
		if not q.MAP.has_point(Vector2(group.origin.x,group.origin.z)):continue
		var n=group.ranges[-1]
		var data=group.packed.decompress(n*64,FileAccess.COMPRESSION_DEFLATE).to_float32_array()
		for local in 16:
			var key=group.key*4+Vector2i(local%4,local/4)
			for i in range(group.ranges[local],group.ranges[local+1]):
				var k=i*16
				if data[k+12]>=11.:continue
				var x=group.origin.x+data[k+3]
				var z=group.origin.z+data[k+11]
				if floori(x/64.)!=key.x or floori(z/64.)!=key.y or data[k+15]!=1.:mismatch+=1
				stems+=1
				var u=(x-q.WEST)*.25
				var v=(z-q.NORTH)*.25
				var a=int(u)+int(v)*q.STRIDE
				var left=lerpf(q.track[a],q.track[a+1],u-int(u))
				var right=lerpf(q.track[a+q.STRIDE],q.track[a+q.STRIDE+1],u-int(u))
				road_clear=minf(road_clear,.25*lerpf(left,right,v-int(v)))
				rise=maxf(rise,absf(q.height(x,z)-data[k+7]))
				for j in dx.size():
					pad_clear=minf(pad_clear,maxf(absf(x-dx[j])-sx[j],absf(z-dz[j])-sz[j]))
				maximum=maxi(maximum,group.ranges[local+1]-group.ranges[local])
	verify(mismatch==0,"same billboard and collision cell")
	verify(pad_clear>5.9,"clear of buildings")
	verify(road_clear>10.,"clear of roads")
	verify(rise<.03,"tree root height")
	print(stems," natural stems. Nearest pad edge ",pad_clear," m, nearest road axis ",road_clear," m, max root error ",rise," m. Peak members/cell ",maximum)

func _sample(woods,p:Vector3):
	for key in versions:
		if not woods.live.has(key):
			verify(woods.cells[key].readiness[key.y&3][key.x&3]==.0,"evicted fraction reset")
			verify(not woods.arrivals.has(key),"no old uploads")
	var prev=versions
	versions={}
	for key in woods.live:
		var group=woods.cells[key]
		var state=group.readiness[key.y&3][key.x&3]
		verify(is_instance_valid(group.node),"skyline active for near grove")
		verify(state>=.0 and state<=1.,"valid handover")
		if prev.has(key):
			var change=state-prev[key]
			verify(change>=.0,"progress")
			blend_peak=maxf(blend_peak,change)
		if state<1.:
			verify(woods.arrivals.has(key),"unready branch has fallback")
			var job=woods.arrivals[key]
			verify(absf(smoothstep(.0,1.,job[0])-state)<.000001,"coincident detail / distance mask")
			var x=clampf(p.x,key.x*64.,key.x*64.+64.)-p.x
			var z=clampf(p.z,key.y*64.,key.y*64.+64.)-p.z
			close_lag=minf(close_lag,sqrt(x*x+z*z))
			if x*x+z*z<changing_stem*changing_stem:
				var id=(key.x&3)+4*(key.y&3)
				for member in range(group.ranges[id],group.ranges[id+1]):
					var k=member*16
					if group.slots[k+12]>=11.:continue
					var at=group.origin+Vector3(group.slots[k+3],group.slots[k+7],group.slots[k+11])
					changing_stem=minf(changing_stem,at.distance_to(p))
			for node in job[1]:
				verify(node.multimesh.instance_count>0,"submitted detail")
				var value=node.get_instance_shader_parameter(&"detail_load")
				if value!=null:verify(absf(value-state)<.000001,"matched shader weights")
			faded+=1
		else:
			kept+=1
		versions[key]=state
		visible_count+=1
	busy=maxi(busy,woods.arrivals.size())
	verify(woods.live.size()<49,"bounded canopy")
	verify(woods.arrivals.size()<=woods.live.size(),"no leaked upload")

func _lap(stage,q,woods,route,at:int,fast:bool):
	stage.g.fast=fast
	var first=maxi(at-66,0)
	var last=mini(at+67,route.size())
	if fast:route.reverse();first=route.size()-last;last=mini(route.size(),route.size()-at+66)
	stage.player.position=route[first]
	woods.prime(route[first])
	versions.clear()
	for i in range(first,last):
		var p=route[i]
		var dt=.01667 if i%6<4 else .06667
		stage.player.position=p
		var begin=Time.get_ticks_usec()
		q.contact(stage.land,Vector2(p.x,p.z))
		q.step(dt)
		woods.step(dt)
		cost.append(Time.get_ticks_usec()-begin)
		_sample(woods,p)
		if i%14==0:await process_frame
	for j in 20:
		woods.step(.05)
		_sample(woods,stage.player.position)
	verify(woods.tasks.is_empty() and woods.arrivals.is_empty(),"settled after crossing")
	laps+=1
	await process_frame

func _drive(stage,coastal:bool):
	root.add_child(stage)
	stage.setup()
	var q=stage.land.ibera if coastal else stage.land.marches
	var fields=Crops.new(stage)
	var woods=Canopy.new(stage,fields)
	_survey(woods,q)
	for pad in q.pads:
		var stop=Vector3(pad[0],pad[4],pad[1])
		var road=PackedVector3Array()
		var index=-1
		var distance=INF
		for line in q.routes.values():
			for i in line.line.size():
				var d=line.line[i].distance_squared_to(stop)
				if d<distance:
					distance=d
					road=line.line
					index=i
		verify(index>=0 and distance<25.,"station access "+str(stop))
		for fast in [false,true]:
			await _lap(stage,q,woods,road.duplicate(),index,fast)
	woods.stop()
	q.stop()
	verify(woods.arrivals.is_empty() and woods.visible.is_empty(),"remote release")
	for group in woods.districts.values():
		for row in group.readiness:verify(row==Vector4.ZERO,"full mask reset")
	stage.free()
	await process_frame

func probe():
	await _drive(Cove.new(),true)
	await _drive(RidgeStage.new(),false)
	verify(laps==26 and faded>100,"both presets, all towns")
	verify(blend_peak<.317,"bounded step under stress")
	cost.sort()
	print(laps," crossings, ",cost.size()," ticks, ",visible_count," loaded cell frames. ",faded," transitional, ",kept," settled.")
	print("Peak gain ",blend_peak,", closest changing tile ",close_lag," m, changing tree ",changing_stem," m, peak active fades ",busy)
	print("Step p50/p95/p99/max (us) ",cost[cost.size()/2]," / ",cost[int(cost.size()*.95)]," / ",cost[int(cost.size()*.99)]," / ",cost[-1])
	print("Canopy handover checks ",passed," passed, ",failed," failed")
	quit(1 if failed else 0)
