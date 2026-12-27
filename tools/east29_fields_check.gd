extends SceneTree
# Headless fixture for the farm geometry and interaction points; never
# opens the main scene, reads saves, or requests the terrain binary.
const Fields=preload("res://scripts/east29_fields.gd")
const Avian=preload("res://scripts/avian.gd")
const HOME=Vector3(6842.,2.5,2237.)
const PLANTS=["coconut","banana","bamboo","camphor","cedar","willow","banyan","tropical"]
const SIZES={
	"rice":Vector2(32.,56.),"seedling":Vector2(36.,44.),"water":Vector2(27.,27.),"lotus":Vector2(20.,18.),
	"tea":Vector2(22.,32.),"vegetable":Vector2(9.,14.),"greenhouse":Vector2(7.,24.),"shed":Vector2(3.,4.),
	"orchard":Vector2(18.,30.)
}
class Wood extends RefCounted:
	var climates=[]
	var crowns=[]
	var detail={"kit":{"soft":[],"meshes":[]},"passage":{"texture":null}}
	var passed=0
	var failed=0
	var bytes=0
	var unique={}
	func verify(ok:bool,label:String):
		if ok:passed+=1
		else:
			failed+=1
			printerr("FAILED ",label)
	func draw_field(mesh,items,origin,start,stop,shadow,parent,tints):
		verify(items.size()>0 and items.size()==tints.size(),"tints")
		verify(mesh and mesh.get_surface_count()>0,"mesh")
		verify(stop>start and origin.is_finite(),"origin")
		if not unique.has(mesh):
			var stat=0
			for i in mesh.get_surface_count():
				verify(mesh.surface_get_material(i)!=null,"material")
				if mesh is ArrayMesh:
					var arrays=mesh.surface_get_arrays(i)
					var size=arrays[Mesh.ARRAY_VERTEX].size()
					var indices=arrays[Mesh.ARRAY_INDEX]
					stat+=size*32+indices.size()*2
					for pt in arrays[Mesh.ARRAY_VERTEX]:
						if not pt.is_finite():verify(false,"nonfinite vertex")
					for idx in indices:
						if idx<0 or idx>=size:verify(false,"index")
			unique[mesh]=stat
			bytes+=stat
		for tr in items:
			verify(tr.is_finite() and tr.basis.determinant()>.00001,"determinant")
		var node=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=items.size()
		node.multimesh=mm
		parent.add_child(node)
		return node

class Game extends Node:
	var fast=false
	var cam=Camera3D.new()
	var player=CharacterBody3D.new()
	var audio={}
	var obstruction=false
	func ray(_p,_dir,_length):
		return obstruction

class Stage extends Node:
	var land={"ocean":null}
	var root=Node3D.new()
	var g=Game.new()
	var trees=Wood.new()
	var rivers={}
	var avians
	func setup():
		add_child(root)
		add_child(g)
		root.add_child(g.player)
		root.add_child(g.cam)
		g.player.position=HOME
		g.cam.position=HOME+Vector3.UP*1.65
		avians=Avian.new(self)
	func height(x,z):
		if z<445. and x>6600.:return -7.87
		return 2.5

func _initialize():
	call_deferred("test")

func test():
	var w=Stage.new()
	root.add_child(w)
	w.setup()
	var verify=w.trees.verify
	for shader in ["berm","bough","coast","cover","distance","egret","grain","grove","lotus","lookout","plaza","plastic","reef","shed","stratum","tea","water"]:
		var sh=load("res://scripts/east29_crops_"+shader+".gdshader")
		var names=sh.get_shader_uniform_list()
		verify.call(names.size()>0 or shader=="egret","shader "+shader)
	var start=Time.get_ticks_msec()
	var f=Fields.new(w)
	var blue
	for kind in SIZES:
		var p=HOME+Vector3.RIGHT*f.plots.size()*65.
		var plan=f.plot(kind,Transform3D(Basis(Vector3.UP,.14),p),SIZES[kind])
		if kind=="water":blue=plan
	for kind in PLANTS:
		var p=HOME+Vector3.BACK*(f.plots.size()-8)*43.
		var tr=Transform3D(Basis(Vector3.UP,.43),p)
		f.plot(kind,tr,Vector2(16.,24.))
	var anchor=Vector3(7006.,2.5,851.)
	f.clearance(anchor,4.)
	for kind in PLANTS+["levee","reef"]:
		var center=Vector3(7006.,2.5,369.) if kind=="reef" else anchor
		f.bank(kind,PackedVector3Array([center-Vector3.LEFT*29.,center,center+Vector3(17.,.0,-92.)]),3.5)
	if "--budget" in OS.get_cmdline_user_args():
		for i in 150:
			var p=Vector3(7500.+(i%12)*39.,2.5,2300.+(i/12)*59.)
			f.plot(["seedling","rice","rice"][i%3],Transform3D(Basis(),p),Vector2(32.,56.))
		for i in 66:
			var p=Vector3(7964.+(i%12)*39.,2.5,1600.+(i/12)*59.)
			var kind=["orchard","tea","shed","greenhouse","lotus","vegetable"][i%6]
			f.plot(kind,Transform3D(Basis(),p),SIZES[kind])
		for i in 60:
			var p=Vector3(7064.+i*23.,2.5,853.)
			f.bank(PLANTS[i%8],PackedVector3Array([p,p+Vector3.BACK*217.]),5.)
	var ready=f.finish(3)
	verify.call(not ready,"stagger")
	while not ready:ready=f.finish(7)
	var built=Time.get_ticks_msec()
	for plan in f.plots:
		verify.call(not plan.points.is_empty(),plan.kind+" points")
		if plan.has("produce"):verify.call(plan.points.size()==plan.produce.size(),"produce")
	for plan in f.plots:
		if not plan.has("produce"):continue
		for slot in plan.points.size():
			var tag=plan.produce[slot]
			var can_pick=tag not in ["entry","bench","water"]
			verify.call(f.harvest(plan,slot)==can_pick,"pick "+tag)
			verify.call(f.harvested(plan,slot)==can_pick,"state "+tag)
			verify.call(f.harvest(plan,slot)==can_pick,"repeat "+tag)
			if can_pick:
				for linked in plan.targets[slot]:
					if linked[3]!=null:verify.call(linked[3][0][linked[3][1]].r>1.5,"grains cut")
	f.restore_harvest()
	for plan in f.plots:
		verify.call(not f.harvest(plan,-1),"invalid")
		verify.call(not f.harvest(plan,plan.points.size()),"overflow")
		if plan.has("targets"):
			for slot in plan.targets:
				verify.call(not f.harvested(plan,slot),"regrow")
				for linked in plan.targets[slot]:
					if linked[3]!=null:verify.call(linked[3][0][linked[3][1]].r<1.5,"grains restored")
	verify.call(f.requests.is_empty() and f.groups.is_empty(),"drained")
	for key in f.blockers:
		for item in f.blockers[key]:
			verify.call(f.free_at(item[0],item[1]),"clearance")
	f.step(.05)
	verify.call(f.water.near.multimesh.visible_instance_count>0,"grain")
	verify.call(f.pool_at(blue.center).kind=="water","water query")
	verify.call(f.pool_at(HOME+Vector3.BACK*1300.).is_empty(),"dry query")
	w.g.player.position=blue.center+Vector3.RIGHT*11.5
	f.step(.04)
	w.g.player.position+=Vector3.RIGHT*.96
	f.step(.04)
	verify.call(f.water.was_rippling,"moving wakes")
	w.g.player.position=blue.center+Vector3.RIGHT*13.5
	w.g.cam.position=w.g.player.position+Vector3.UP*1.6
	for i in 27:f.step(1./30.)
	verify.call(f.birds.flock.size()>0,"egrets")
	if not f.birds.flock.is_empty():
		var b=f.birds.flock[0]
		w.g.cam.look_at(b.spot)
		verify.call(f.observed(w.g.cam)=="白鹭" and f.observed_distance>1.,"survey")
		w.g.obstruction=true
		verify.call(f.observed(w.g.cam)=="","obstruction")
		w.g.player.position=b.spot
		for i in 80:f.step(1./30.)
		verify.call(b.spread>.91 and b.spot.y>4.,"flight")
		verify.call(f.water.near.multimesh.visible_instance_count==0,"panicle release")
	w.g.player.position=f.plots[9].center
	f.step(.05)
	verify.call(not f.live.is_empty(),"active trunks")
	f.stop()
	verify.call(f.birds.flock.is_empty(),"release")
	print("fields ",f.plots.size()," plans, ",f.visits," jobs, ",f.tiles," draws, ",f.instances," placements, ",f.blockers.size()," collision cells, ",w.trees.unique.size()," meshes, ",w.trees.bytes/1048576.0," MiB estimate + instancing ",f.instances*64./1048576.," MiB, ",built-start," ms")
	print("checks ",w.trees.passed," ok, ",w.trees.failed," failed")
	var errors=w.trees.failed
	w.free()
	quit(1 if errors else 0)
