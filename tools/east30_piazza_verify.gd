extends "res://tools/east30_landmarks_verify.gd"
const MARKET=preload("res://scripts/east30_piazza.gd")

func clear(test:PhysicsDirectSpaceState3D,query:PhysicsShapeQueryParameters3D,body:Node3D,base:Vector3):
	query.transform=Transform3D(Basis.IDENTITY,body.to_global(base+Vector3.UP*.921))
	return test.intersect_shape(query,1).is_empty()

func run():
	var g=Rig.new()
	root.add_child(g)
	var model=MARKET.new(g)
	var set=[]
	for i in range(3):
		var key=model.VARIANTS[i]
		var info=model.spec(key)
		var p=Vector3(118.+i*5.,.312,-143.)
		var yaw=.714*i
		var lot=model.place(p,yaw,i)
		check(lot is StaticBody3D and lot.position==p,key+" attached")
		check(is_equal_approx(lot.rotation.y,yaw),key+" yard")
		check(info.price==[10,9,6][i],key+" price")
		access(model,lot,key)
		check(lot.get_node("Woodwork").mesh.get_surface_count()==2,key+" body and canopy")
		set.append(lot)
		var near=lot.get_node("Produce").mesh
		var text=0
		for a in near.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			if roundi(a.a*32.)==3:text+=1
		check(text==20,key+" four placards and scale lettering")
		var extra=model.place(p+Vector3(35.,.0,.0),yaw,i)
		check(extra.get_node("Woodwork").mesh==lot.get_node("Woodwork").mesh,key+" instance reuse")
		extra.queue_free()
	var table=model.table(Vector3(.3,.016,-3.1),.732)
	set.append(table)
	await physics_frame
	await physics_frame
	var world=g.get_world_3d().direct_space_state
	var query=PhysicsShapeQueryParameters3D.new()
	var player=CapsuleShape3D.new()
	player.radius=.36
	player.height=1.84
	query.shape=player
	for j in 3:
		var booth=set[j]
		var title=model.VARIANTS[j]
		check(not clear(world,query,booth,Vector3(.0,.0,.618)),title+" counter physics")
		for k in range(11):
			for dx in [-.193,.0,.193]:
				check(clear(world,query,booth,Vector3(dx,.0,1.66+k*.059)),title+" visitor path")
				check(clear(world,query,booth,Vector3(dx,.0,-.56-k*.098)),title+" vendor path")
	check(not clear(world,query,table,Vector3.ZERO),"table base")
	var places=model.seats()
	check(places.size()==3,"three seats")
	for i in range(places.size()):
		var seat=places[i]
		var p=seat[0]
		var direction=Basis(Vector3.UP,seat[1])*Vector3.BACK
		var target=Vector3(.0,p.y,.0)-p
		check(is_equal_approx(p.y,.457),"cane height")
		check(direction.normalized().dot(target.normalized())>.999,"looking at tabletop")
		var radius=table.get_child(2).shape.radius
		check(target.length()-radius>.39,"chair access")
		for k in range(9):
			var foot=Vector3(p.x,.0,p.z)*(1.+.061*k)
			check(clear(world,query,table,foot),"sit and stand")
		for j in i:check(places[j][0].distance_to(p)>1.4,"chair spacing")
	for item in set:
		var art=item.get_node("Woodwork")
		for j in art.mesh.get_surface_count():
			check(art.get_surface_override_material(j)!=null,"material")
		var detail=item.get_node("Produce")
		check(detail.mesh.get_surface_count()==1,"details batched")
		check(detail.visibility_range_end<=37.,"distance limit")
		check(detail.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no detail shadow")
	for key in model.meshes:
		var name=key if key.ends_with("_close") else key+"_main"
		geometry(model,name,model.meshes[key])
	check(not model.props.shader.get_shader_uniform_list().is_empty(),"food shader")
	check(model.props.get_shader_parameter("chalk_words")!=null,"cards")
	check(not model.cloth.shader.get_shader_uniform_list().is_empty(),"translucency")
	check(model.meshes.size()==8,"shared models")
	model.unload()
	await process_frame
	check(not is_instance_valid(model.space),"freed meshes")
	check(model.meshes.is_empty() and model.boxes.is_empty(),"freed colliders")
	g.queue_free()
	await process_frame
	print("MARKET ",total," checks, ",failed," errors, ",triangles," triangles")
	quit(1 if failed>0 else 0)
