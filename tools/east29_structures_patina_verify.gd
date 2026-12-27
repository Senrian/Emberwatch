extends "res://tools/east30_landmarks_verify.gd"
const CITY=preload("res://scripts/east29_buildings.gd")
const STREAMED=preload("res://scripts/east29_residency.gd")

func run():
	var g=Rig.new()
	root.add_child(g)
	var owner=CITY.new(g,g)
	check(not owner.skin.shader.get_shader_uniform_list().is_empty(),"opaque shader")
	check(not owner.glass.shader.get_shader_uniform_list().is_empty(),"clear shader")
	var shell=owner.skyline("highrise",Vector3(7834.,.0,308.))
	owner.flush()
	check(owner.street_details==null,"far pass does not load ink")
	owner.remove_lot(shell)
	owner.step(.32,.16)
	var kinds=["slab","highrise","office","arcade","shop","mart","garage","clinic","noodle","estate_gate","school","garage_ramp"]
	var start=Time.get_ticks_usec()
	for kind in kinds:
		var n=4 if kind in ["slab","highrise","office"] else (3 if kind=="arcade" else 1)
		for j in n:
			var lot=owner.place(kind,Vector3(163.+j*64.,.0,141.),.17,j,"市井")
			var detail=lot.get_node_or_null("Near/StreetDetail")
			check(detail!=null,kind+" mounted "+str(j))
			if not detail:continue
			check(detail.mesh.get_surface_count()==1,kind+" one surface")
			check(detail.material_override==owner.street_details.material,kind+" shared material")
			check(detail.visibility_range_end<=54.,kind+" distance cap")
			check(detail.get_child_count()==0,kind+" no scripts or lights")
			check(lot.get_node("Facade").get_child_count()==0,kind+" no mid-detail")
			check(detail.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,kind+" no shadow pass")
			owner.remove_lot(lot)
	owner.flush()
	print("DETAIL_SETUP ",(Time.get_ticks_usec()-start)/1000.," ms")
	var deco=owner.street_details
	check(not deco.material.shader.get_shader_uniform_list().is_empty(),"shader uniform table")
	check(absf(deco.material.get_shader_parameter("darkness")-.84)<.001,"correct on late attach")
	var texture=deco.material.get_shader_parameter("lettering")
	check(texture!=null,"lettering")
	check(deco.library.size()==18,"shared meshes")
	for prefix in deco.library:
		geometry(owner,prefix+"_near",deco.library[prefix])
	owner.step(.331,.79)
	check(absf(deco.material.get_shader_parameter("darkness")-.21)<.001,"daylight")
	owner.unload()
	check(owner.street_details==null,"material released")
	await process_frame

	# Simulate the actual residency callback and discard of a single interior.
	var loader=STREAMED.new(g,g)
	check(loader.street_details!=null and loader.street_details.streamed,"shader ready with catalogue")
	check(loader.street_details.loading.is_empty() and loader.street_details.library.is_empty(),"no eager geometry")
	check(not loader.street_details.ready,"no eager lettering")
	var entry=loader.place("noodle",Vector3.ZERO,.0,1,"测试小馆")
	var data={"id":entry.get_meta("east_lot"),"prefix":"noodle","kind":"noodle","variant":1,"node":entry,"tag":"测试小馆","p":Vector2.ZERO}
	loader.attach([data,true])
	var detail=entry.get_node_or_null("Interior/Near/StreetDetail")
	check(detail!=null,"streamed decoration")
	check(detail.mesh==null and loader.street_details.loading.size()==2,"no synchronous decoration loads")
	# A second, short-lived parcel shares both in-flight requests.
	var extra=MeshInstance3D.new()
	g.add_child(extra)
	loader.street_details.mount(extra,"noodle")
	check(loader.street_details.loading.size()==2,"no duplicate threaded requests")
	extra.queue_free()
	await process_frame
	var wait=0
	while not loader.street_details.loading.is_empty() and wait<60:
		loader.step(.032,.393)
		wait+=1
		await process_frame
	check(loader.street_details.ready and detail.mesh!=null,"background completion")
	check(loader.street_details.pending.is_empty(),"orphaned requests removed")
	loader.street_details.mount(detail.get_parent(),"noodle")
	check(detail.get_parent().get_child(-1).mesh==detail.mesh,"shared cached mesh")
	print("FIRST_DETAIL_FRAMES ",wait)
	loader.retire(Vector2(400.,400.))
	await process_frame
	check(entry.get_node_or_null("Interior")==null,"streamed unload")
	check(entry.get_child_count()>0,"retained collision")
	var late=MeshInstance3D.new()
	entry.add_child(late)
	loader.street_details.mount(late,"highrise")
	check(loader.street_details.loading.size()==1,"outstanding at close")
	loader.sleep()
	loader.unload()
	await process_frame
	g.queue_free()
	await process_frame
	print("STREET_DETAIL ",total," checks, ",failed," errors, ",triangles," triangles")
	quit(1 if failed>0 else 0)
