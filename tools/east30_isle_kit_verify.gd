extends "res://tools/east30_landmarks_verify.gd"
const TOWNS=preload("res://scripts/east30_isle_kit.gd")

func run():
	var g=Rig.new()
	root.add_child(g)
	var owner=TOWNS.new(g,g)
	for coating in [owner.skin,owner.glass]:
		check(is_equal_approx(coating.get_shader_parameter("reflection_region"),2.),"reflection profile")
	var lots=[]
	check(owner.spec("missing").is_empty(),"unknown plan")
	check(owner.place("missing",Vector3.ZERO)==null,"unknown plot")
	for kind in owner._data().BOXES:
		var info=owner.spec(kind)
		check(not info.is_empty(),kind+" resources")
		if info.is_empty():continue
		for j in info.designs:
			var p=Vector3(-1575.+lots.size()*37.,5.,933.)
			var lot=owner.place(kind,p,lots.size()*.171,j,"海港 "+str(j+1))
			check(lot is StaticBody3D,kind+" physical")
			check(lot.position==p,kind+" origin")
			check(lot.get_node("ShopName").position==info.sign,kind+" sign")
			check(lot.get_node("ShopName").text=="海港 "+str(j+1),kind+" title")
			access(owner,lot,kind)
			for key in info:
				if not key.ends_with("_spot"):continue
				var foot=info[key]
				var floor_below=false
				for child in lot.find_children("*","CollisionShape3D",false,false):
					var size=child.shape.size
					var area=AABB(child.position-size*.5,size)
					var clear_space=AABB(foot+Vector3(-.34,.05,-.34),Vector3(.68,1.821,.68))
					check(not area.intersects(clear_space),kind+" "+key+" clear")
					if area.has_point(foot-Vector3(0,.087,0)):floor_below=true
				check(floor_below,kind+" "+key+" footing")
			for section in ["Near","Facade"]:
				var item=lot.get_node(section)
				for i in item.mesh.get_surface_count():
					var material=item.get_surface_override_material(i)
					check(material!=null,kind+" "+section+" finish")
					if item.mesh.surface_get_name(i)=="craft":check(material==owner.coat,kind+" glaze")
			lots.append(lot)
	owner.flush()
	owner.step(.17,.081)
	check(not owner.coat.shader.get_shader_uniform_list().is_empty(),"isle shader uniform table")
	check(absf(owner.coat.get_shader_parameter("dark")-.919)<.01,"night transition")
	for beacon in owner.beacons:
		check(beacon.visible and beacon.light_energy>1.,"beacon on")
		check(beacon.rotation.y>.01,"beacon sweep")
	owner.step(.51,.973)
	for beacon in owner.beacons:check(not beacon.visible,"daylight")
	for group in owner.groups.values():
		var mesh=group.node.multimesh
		check(mesh.mesh.get_surface_count()==1,"single skyline pass")
		check(mesh.custom_aabb.has_volume(),"bounds")
	for name in owner.meshes:geometry(owner,name,owner.meshes[name])
	for lot in lots:owner.remove_lot(lot)
	owner.flush()
	check(owner.groups.is_empty() and owner.records.is_empty(),"removed")
	owner.unload()
	check(owner.beacons.is_empty(),"no retained lights")
	await process_frame
	g.queue_free()
	await process_frame
	print("ISLES ",total," checks, ",failed," errors, ",triangles," triangles, ",lots.size()," lots")
	quit(1 if failed>0 else 0)
