extends SceneTree
# A lightweight CPU streaming probe. The four-metre survey, density atlas,
# near-instance jobs and collisions are real. The original world and player
# save are never loaded. The mock stand only replaces the old grove textures.
const Canopy=preload("res://scripts/east29_canopy.gd")
const Crops=preload("res://scripts/east29_fields.gd")
const ROWS=["east","tea","lake","river","citrus","wind","south","reef","palm","cove","light","silk","serow","kiln","oyster"]
class Survey extends "res://scripts/east29_survey.gd":
	func _init():
		var f=FileAccess.open("res://assets/east29/delta.land",FileAccess.READ)
		f.seek((STRIDE-1)*4)
		data=f.get_buffer(COUNT*4).to_float32_array()
		track=f.get_buffer(COUNT)
		f.close()
		ground=ShaderMaterial.new()
		ground.shader=preload("res://scripts/east29_ground.gdshader")
		var report=JSON.parse_string(FileAccess.get_file_as_string("res://assets/east29/roads.trail"))
		for road in report.roads:
			var line=PackedVector3Array()
			for p in road.points:line.append(Vector3(p[0],p[1],p[2]))
			routes[road.id]={"line":line,"kind":int(road.kind)}
		pads=report.pads
		bridges=report.bridges
		for b in bridges:
			var a=Vector2(b[0],b[1])
			var last=Vector2(b[2],b[3])
			spans.append([a,last,null,null,Rect2(a,Vector2.ZERO).expand(last).grow(b[7]*.5+2.)])

class Land extends RefCounted:
	var east=Survey.new()
	var ocean=null
	func trail(x,z):return east.trail(x,z)

class Wood extends "res://scripts/woodland.gd":
	func _init():
		shade_root.free()
		var mesh=ArrayMesh.new()
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP])
		for j in 2:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var mat=ShaderMaterial.new()
			mat.shader=load("res://scripts/understory_canopy.gdshader" if j else "res://scripts/understory_bark.gdshader")
			mesh.surface_set_material(j,mat)
		for j in 4:crowns.append(mesh)
		for j in 12:meshes.append(mesh)
		detail={"kit":{"soft":[],"meshes":meshes},"passage":{"texture":null}}

class Stage extends Node:
	var root=Node3D.new()
	var trees=Wood.new()
	var land=Land.new()
	var player=Node3D.new()
	var g={"fast":false,"player":player}
	func height(x,z):
		return land.east.height(x,z)
	func setup():
		add_child(root)
		add_child(player)

var failed=0
var passed=0
func verify(value:bool,label:String):
	if value:
		passed+=1
		return
	failed+=1
	if failed<16:printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var stage=Stage.new()
	root.add_child(stage)
	stage.setup()
	var fields=Crops.new(stage)
	var start=Time.get_ticks_usec()
	var woods=Canopy.new(stage,fields)
	var ready=Time.get_ticks_usec()
	verify(woods.loaded,"forest loaded")
	verify(woods.cells.size()>7000 and woods.count>400000,"woodland survey")
	verify(woods.clusters==0 and woods.visible.is_empty(),"skyline initially asleep")
	verify(woods.scarps.shells==0 and woods.scarps.batches==0,"rocks initially asleep")
	for group in woods.districts.values():
		verify(group.slots.is_empty() and not group.node,"no dormant tile expanded")
	print("woodland init ",(ready-start)*.001," ms")
	var peaks=PackedInt32Array()
	var jobs=0
	var highest=0
	var far_tiles=0
	var peak_shells=0
	var peak_buffers=0
	var count=0
	var spikes=0
	var start_stress=Time.get_ticks_usec()
	for id in ROWS:
		var line=stage.land.east.routes[id].line
		stage.g.fast=id in ["lake","cove","kiln"]
		stage.player.position=line[0]
		woods.prime(line[0])
		for j in line.size():
			var p=line[j]
			stage.player.position=p
			if p.x<4096. and p.z<=4096.:continue
			for sub in 2:
				woods.step(.05)
				peaks.append(woods.last_tick_us)
				count+=1
				if woods.last_tick_us>3500:spikes+=1
			var key=Vector2i(floori(p.x/64.),floori(p.z/64.))
			if woods.cells.has(key):verify(woods.live.has(key),"current tile "+id+" "+str(j))
			verify(woods.live.size()<49 and woods.floor_cover.tiles.size()<61,"tile bound")
			highest=maxi(highest,woods.resident)
			jobs=woods.jobs
			if j%32==31:
				far_tiles=maxi(far_tiles,woods.clusters)
				peak_shells=maxi(peak_shells,woods.scarps.shells)
				var buffers=0
				for group in woods.visible.values():
					if group.slots.is_empty():continue
					buffers+=1
					verify(group.users>0 and is_instance_valid(group.node),"detail buffer ownership")
				peak_buffers=maxi(peak_buffers,buffers)
				verify(woods.clusters==woods.visible.size(),"visible tile count")
				await process_frame
		await process_frame
	woods.stop()
	verify(woods.live.is_empty() and woods.floor_cover.tiles.is_empty(),"local release")
	verify(woods.resident==0 and woods.floor_cover.count==0,"zero resident")
	verify(woods.visible.is_empty() and woods.clusters==0 and woods.scarps.batches==0,"distant release")
	verify(woods.scarps.shells==0,"rock release")
	verify(far_tiles>8 and far_tiles<480 and peak_buffers<18,"bounded skyline")
	for group in woods.districts.values():verify(group.slots.is_empty() and group.users==0 and not group.node,"released detail")
	peaks.sort()
	print("Route ",count/2*4.," m, ",count," ticks, ",jobs," wood cells, ",woods.floor_cover.built," grass cells in ",(Time.get_ticks_usec()-start_stress)*.001," ms")
	print("Step p50/p95/p99/max us ",peaks[peaks.size()/2]," / ",peaks[int(peaks.size()*.95)]," / ",peaks[int(peaks.size()*.99)]," / ",peaks[-1],". Over 3500 us ",spikes,". Max near instances ",highest)
	print("Peak ",far_tiles," of ",woods.districts.size()," skyline tiles, ",peak_buffers," CPU buffers, ",peak_shells," cliff colliders. Longest dispatch ",woods.long_dispatch_us," us")
	print("checks ",passed," ok, ",failed," failed")
	stage.free()
	quit(1 if failed else 0)
