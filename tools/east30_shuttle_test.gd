extends SceneTree
# Geometry, camera, turn and sound state test. No live map, save or renderer.
const Ferry=preload("res://scripts/east30_shuttle.gd")
const UP=Vector3.UP
const Z=Vector3.BACK

class World:
	extends Node3D
	var root=self
	var g=self
	var player=Node3D.new()
	var places={"k":{"font":SystemFont.new()}}
	var weather={"wet":.58}
	var land={"night":.77}
	var testing=false

var errors=0
var cases=0
var w=World.new()
var boat

func _initialize():
	run.call_deferred()

func test(ok,label):
	cases+=1
	if ok:return
	if errors<25:print("FAIL ",label)
	errors+=1

func run():
	root.add_child(w)
	w.add_child(w.player)
	boat=Ferry.new(w)
	boat.paint_name("晴港 19")
	boat.pose(Vector3.ZERO,.0,.0,false,.0)
	test(boat.loaded and boat.node.visible,"loaded")
	for tag in boat.labels:test(tag.text=="晴港 19","paint before load")
	boat.paint_name("潮汐 07")
	for tag in boat.labels:test(tag.text=="潮汐 07","paint after load")
	var asset=load(Ferry.ASSET)
	# The forward pass must not use the material tag as pane UV.
	var panes=asset.get_meta("windows").surface_get_arrays(0)
	var tags:PackedVector2Array=panes[Mesh.ARRAY_TEX_UV]
	var texels:PackedVector2Array=panes[Mesh.ARRAY_TEX_UV2]
	test(not tags.is_empty() and texels.size()==tags.size(),"pane coordinates supplied")
	for i in texels.size():
		var uv=texels[i]
		test(is_equal_approx(tags[i].x,9.) and uv.is_finite() and uv.x>=0. and uv.y>=0. and uv.x<=1. and uv.y<=1.,"bounded pane UV2")
	var body=StaticBody3D.new()
	body.name="QA only"
	w.add_child(body)
	for key in ["gear","hull","saloon"]:
		var shape=CollisionShape3D.new()
		var mesh=asset.get_meta(key)
		shape.shape=mesh.create_trimesh_shape()
		shape.shape.backface_collision=true
		body.add_child(shape)
	var query=PhysicsRayQueryParameters3D.new()
	query.hit_back_faces=true
	await physics_frame
	var space=w.get_world_3d().direct_space_state
	# Opaque parts must leave the horizon and boarding openings clear.
	for j in boat.seats.size():
		var point=boat.seats[j]
		for h in [-.03,.0,.03]:
			for i in [-.063,-.032,.0,.032,.063]:
				query.from=point
				query.to=point+Vector3(i,h,-1.)*14.
				var hit=space.intersect_ray(query)
				var ok=hit.is_empty()
				test(ok,"sight %d x %.3f pitch %.3f at %s"%[j,i,h,hit.get("position",Vector3.ZERO)])
	for s in [-1.,1.]:
		for j in 7:
			for y in [.29,.879,1.451,1.82]:
				query.from=Vector3(s*3.652,boat.DECK+y,boat.GATE.z+(j-3)*.22)
				query.to=query.from-Vector3.RIGHT*s*2.18
				var hit=space.intersect_ray(query)
				test(hit.is_empty(),"boarding %s"%hit.get("position",Vector3.ZERO))
	body.free()
	var last_position=Vector3.ZERO
	var yaw=.0
	for i in 1000:
		var dt=.036
		var v=18.*sin(PI*i/1000.)
		yaw=wrapf(yaw+.003,-PI,PI)
		var ahead=Vector3.FORWARD.rotated(UP,yaw)
		var point=last_position+ahead*v*dt
		last_position=point
		boat.pose(point,yaw,v,true,dt)
		var wake=boat.foam.global_transform
		test(absf(wake.origin.y-(point.y+.092))<.001 and wake.basis.y.dot(UP)>.9999,"wake level")
		test(-boat.node.basis.z.dot(ahead)>.9971,"heading")
		test(boat.node.position.distance_to(point)<.136,"heave")
		if i%217==0:
			boat.set_paused(true)
			var fixed=boat.clock
			boat.pose(point,yaw,v,true,dt)
			test(boat.clock==fixed,"paused pose")
			for sound in boat.voices:test(not sound.playing,"paused audio")
			boat.set_paused(false)
	boat.hide()
	for emitter in boat.voices:test(not emitter.playing,"silent after hide")
	test(not boat.node.visible and not boat.active,"hidden")
	var far=Vector3(11215.,-8.,4997.)
	boat.pose(far,2.1,2.,false,.036)
	test(boat.bend==.0 and boat.bank==.0 and boat.meters==.0,"jump")
	for emitter in boat.voices:test(not emitter.playing,"cull distant audio")
	boat.dispose()
	boat=null
	w.free()
	print("Shuttle checks ",cases," failures ",errors)
	quit(1 if errors else 0)
