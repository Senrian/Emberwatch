extends "res://tools/east30_landmarks_verify.gd"
const TOWNS=preload("res://scripts/east30_alpine_kit.gd")

func run():
	var g=Rig.new()
	root.add_child(g)
	var owner=TOWNS.new(g,g)
	for coating in [owner.skin,owner.glass]:
		check(is_equal_approx(coating.get_shader_parameter("reflection_region"),1.),"reflection profile")
	var lots=[]
	for kind in owner._data().BOXES:
		var info=owner.spec(kind)
		for j in info.designs:
			var p=Vector3(2611.+lots.size()*46.,3.,-27.)
			var lot=owner.place(kind,p,lots.size()*.173,j,"山谷 "+str(j+1))
			check(lot is StaticBody3D,kind+" physical")
			check(lot.position==p,kind+" origin")
			check(lot.get_node("ShopName").position==info.sign,kind+" sign")
			check(lot.get_node("ShopName").text=="山谷 "+str(j+1),kind+" title")
			access(owner,lot,kind)
			for child in lot.find_children("*","CollisionShape3D",false,false):
				var size=child.shape.size
				var area=AABB(child.position-size*.5,size)
				for key in info:
					if key.ends_with("_spot"):
						var ok=not area.intersects(AABB(info[key]+Vector3(-.34,.052,-.34),Vector3(.68,1.824,.68)))
						check(ok,kind+" "+key+" clear")
			for section in ["Near","Facade"]:
				var item=lot.get_node(section)
				for i in item.mesh.get_surface_count():
					var material=item.get_surface_override_material(i)
					check(material!=null,kind+" "+section+" finish")
					if item.mesh.surface_get_name(i)=="craft":check(material==owner.coat,kind+" close-up")
			lots.append(lot)
	owner.flush()
	owner.step(.17,.081)
	check(not owner.coat.shader.get_shader_uniform_list().is_empty(),"alpine shader uniform table")
	check(absf(owner.coat.get_shader_parameter("dark")-.919)<.01,"night transition")
	for group in owner.groups.values():
		var mm=group.node.multimesh
		check(mm.mesh.get_surface_count()==1,"one skyline pass")
		check(mm.custom_aabb.has_volume(),"bounds")
	for name in owner.meshes:geometry(owner,name,owner.meshes[name])
	for lot in lots:owner.remove_lot(lot)
	owner.flush()
	check(owner.groups.is_empty() and owner.records.is_empty(),"removed")
	owner.unload()
	await process_frame
	g.queue_free()
	await process_frame
	print("ALPINE ",total," checks, ",failed," errors, ",triangles," triangles, ",lots.size()," lots")
	quit(1 if failed>0 else 0)
