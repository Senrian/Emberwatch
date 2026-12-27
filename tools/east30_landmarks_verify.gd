extends SceneTree
# Offline model and access checks. Run without world or save.
const HILLS=preload("res://scripts/east30_landmarks.gd")
class Rig extends Node3D:
	var k={"font":SystemFont.new(),"mats":{"wood":StandardMaterial3D.new(),"rust":StandardMaterial3D.new(),"stucco":StandardMaterial3D.new()}}
var total=0
var failed=0
var triangles=0

func check(ok,why):
	total+=1
	if not ok:
		failed+=1
		if failed<20:print("FAIL ",why)

func _initialize():
	run.call_deferred()

func geometry(owner,name,mesh):
	var suffix="_"+name.get_slice("_",name.get_slice_count("_")-1)
	var kind=name.trim_suffix(suffix).split("_v")[0]
	var spec=owner.spec(kind)
	var aabb=mesh.get_aabb()
	check(aabb.position.x>=-spec.size.x*.5-.001 and aabb.end.x<=spec.size.x*.5+.001,name+" X")
	check(aabb.position.z>=-spec.size.y*.5-.001 and aabb.end.z<=spec.size.y*.5+.001,name+" Z")
	check(aabb.end.y<=spec.height+.001,name+" roof height")
	for i in mesh.get_surface_count():
		var a=mesh.surface_get_arrays(i)
		var v=a[Mesh.ARRAY_VERTEX]
		var normal=a[Mesh.ARRAY_NORMAL]
		var tangent=a[Mesh.ARRAY_TANGENT]
		var index=a[Mesh.ARRAY_INDEX]
		var bad=0
		var valid=true
		triangles+=int(index.size()/3.)
		for j in range(0,index.size(),3):
			var x=index[j]
			var y=index[j+1]
			var z=index[j+2]
			if (v[y]-v[x]).cross(v[z]-v[x]).dot(normal[x]+normal[y]+normal[z])>.00001:bad+=1
		for f in tangent:
			if not is_finite(f):valid=false
		check(not bad,name+" flipped "+str(bad))
		check(valid and tangent.size()==4*v.size(),name+" valid tangents")

func access(owner,lot,kind):
	var info=owner.spec(kind)
	var boxes=lot.find_children("*","CollisionShape3D",false,false)
	check(not boxes.is_empty(),kind+" collider")
	var places=[info.entry,info.visitor,info.npc]
	for staff in info.get("staff",[]):places.append(staff[0])
	for p in places:
		if p==Vector3.ZERO:continue
		for shape in boxes:
			var d=shape.shape.size
			var area=AABB(shape.position-d*.5,d)
			check(not area.intersects(AABB(p+Vector3(-.34,.054,-.34),Vector3(.68,1.83,.68))),kind+" "+str(p)+" near "+str(shape.position))

func run():
	var g=Rig.new()
	root.add_child(g)
	var owner=HILLS.new(g,g)
	for coating in [owner.skin,owner.glass]:
		check(is_equal_approx(coating.get_shader_parameter("reflection_region"),1.),"reflection profile")
	var lots=[]
	for kind in owner._data().BOXES:
		var point=Vector3(lots.size()*78.,.0,0.)
		var lot=owner.place(kind,point,lots.size()*.197,lots.size())
		lots.append(lot)
		check(lot!=null and lot.position==point,kind+" origin")
		var info=owner.spec(kind)
		if info.sign_width>0.:
			check(lot.get_node("ShopName").position==info.sign,kind+" sign anchor")
		for section in ["Near","Facade"]:
			var mesh_node=lot.get_node(section)
			for i in mesh_node.mesh.get_surface_count():
				var material=mesh_node.get_surface_override_material(i)
				check(material!=null,kind+" "+section+" "+str(i))
				if mesh_node.mesh.surface_get_name(i)=="craft":
					check(material!=owner.skin and material!=owner.glass,kind+" dedicated material")
		access(owner,lot,kind)
	owner.step(.3,.08)
	owner.flush()
	for group in owner.groups.values():
		var mm=group.node.multimesh
		check(mm.mesh.get_surface_count()==1,"skyline single pass")
		check(mm.custom_aabb.has_volume(),"bounds")
	for name in owner.meshes:geometry(owner,name,owner.meshes[name])
	for lot in lots:owner.remove_lot(lot)
	owner.flush()
	check(owner.groups.size()==0 and owner.records.size()==0,"unregistered")
	owner.unload()
	await process_frame
	g.queue_free()
	await process_frame
	print("HILLS ",total," checks, ",failed," errors, ",triangles," triangles, ",lots.size()," lots")
	quit(1 if failed>0 else 0)
