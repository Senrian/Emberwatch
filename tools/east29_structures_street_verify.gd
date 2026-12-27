extends SceneTree
# Isolated headless verification of native static fixtures, variants,
# merged detail bounds, contact positions and repeated property removal.
const CATALOG=preload("res://scripts/east29_furniture.gd")
var failed=0
var count=0

func check(value,context):
	count+=1
	if value:return
	failed+=1
	push_error(context)

func _initialize():
	test.call_deferred()

func test():
	var holder=Node3D.new()
	root.add_child(holder)
	var assets=CATALOG.new(holder,holder)
	check(not assets.skin.shader.get_shader_uniform_list().is_empty(),"opaque street shader compiled")
	check(not assets.glass.shader.get_shader_uniform_list().is_empty(),"transparent street shader compiled")
	var start=Time.get_ticks_msec()
	var records=[]
	for kind in assets._data().BOXES:
		var info=assets.spec(kind)
		var tr=Vector3(6219.+8.*(records.size()%6),1.44,1839.+5.*floorf(records.size()/6.))
		var item=assets.place(kind,tr,.612,records.size())
		records.append(item)
		check(item is StaticBody3D,kind+" body")
		check(item.position==tr,kind+" position")
		check(item.get_meta("east_kind")==kind,kind+" kind")
		check(info.entry==info.visitor,kind+" visitor")
		check(info.counter!=Vector3.ZERO,kind+" icon")
		check(not assets.default_name(kind).is_empty(),kind+" title")
		if info.sign_width>0.:
			var signs=item.find_children("*","Label3D",false,false)
			var extras=4 if kind in ["produce","recycling"] else 0
			check(signs.size()==1+extras,kind+" sign count")
			var has_title=false
			var short_labels={}
			for label in signs:
				if label.position.is_equal_approx(info.sign):
					has_title=label.text==assets.default_name(kind,item.get_meta("east_variant"))
				else:
					check(label.visibility_range_end<=13.,kind+" near captions only")
					short_labels[label.text]=true
			check(has_title,kind+" correct title")
			check(short_labels.size()==extras,kind+" distinct captions")
		for shape in item.find_children("*","CollisionShape3D",false,false):
			var size=shape.shape.size
			var box=AABB(shape.position-size*.5,size)
			for mark in ["visitor","npc"]:
				if info[mark]==Vector3.ZERO:continue
				check(not box.intersects(AABB(info[mark]-Vector3(.36,0,.36),Vector3(.72,1.837,.72))),kind+" clear "+mark)
	# Different goods share a palette and collision space, but their
	# close-up meshes must stay separate even in the same street cell.
	var titles=["鲜橙蜜柚","椰青现开","水巷青团","新米山货"]
	for i in titles.size():
		var item=assets.place("produce",Vector3(6240.+i*3.1,1.44,1839.),.0,5,titles[i])
		records.append(item)
		var id=item.get_meta("east_lot")
		var model="produce_v"+str(i+1)
		var group=assets.groups[assets.records[id].key]
		check(group.prefix==model,model+" custom inventory")
		check(group.kind=="produce",model+" public kind")
		var text=[]
		for plate in item.find_children("*","Label3D",false,false):text.append(plate.text)
		check(titles[i] in text,model+" correct title")
		for crop in CATALOG.MARKET_TAGS[i+1]:check(crop in text,model+" matching tag")
	for i in range(144):
		var x=6197.+i%12*3.
		var z=1938.+floorf(i/12.)*2.7
		records.append(assets.place("bike",Vector3(x,1.44,z),i*.143,i))
	assets.flush()
	print("EAST_FIXTURES ",Time.get_ticks_msec()-start," ms ",records.size()," lots ",assets.groups.size()," batches")
	var triples=0
	var total=0
	for group in assets.groups.values():
		var children=group.node.get_children()
		for layer in 3:
			var key=group.prefix+["_far","_mid","_near"][layer]
			check(assets.meshes.has(key) and children[layer].multimesh.mesh==assets.meshes[key],key+" shared mesh")
		check(children.size()==3,group.kind+" tiers")
		total+=group.items.size()
		for node in children:
			var mm=node.multimesh
			check(mm.instance_count==group.items.size(),group.kind+" size")
			check(mm.use_custom_data,group.kind+" palette")
			if mm.instance_count>0 and DisplayServer.get_name()!="headless":
				var first=group.items.keys()[0]
				var expected=posmod(assets.records[first].variation,6)
				check(absf(mm.get_instance_custom_data(0).r-expected)<.003,group.kind+" variation")
			var box=mm.mesh.get_aabb()
			check(mm.mesh.get_surface_count()==1,group.kind+" one draw")
			for id in group.items:
				var tr=group.items[id]
				tr.origin-=group.center
				check(mm.custom_aabb.grow(.002).encloses(tr*box),group.kind+" extents")
	check(total==records.size(),"all visible")
	for key in assets.meshes:
		var mesh=assets.meshes[key]
		var arrays=mesh.surface_get_arrays(0)
		var ids=arrays[Mesh.ARRAY_INDEX]
		var vertex=arrays[Mesh.ARRAY_VERTEX]
		var normal=arrays[Mesh.ARRAY_NORMAL]
		var bad=0
		var valid=true
		for f in arrays[Mesh.ARRAY_TANGENT]:
			if not is_finite(f):valid=false
		for j in range(0,ids.size(),3):
			var x=ids[j]
			var y=ids[j+1]
			var z=ids[j+2]
			if (vertex[y]-vertex[x]).cross(vertex[z]-vertex[x]).dot(normal[x]+normal[y]+normal[z])>.00001:bad+=1
		triples+=int(ids.size()/3.)
		check(bad==0,key+" reversed "+str(bad))
		check(valid,key+" tangents")
	for node in records:assets.remove_lot(node)
	assets.flush()
	check(assets.records.is_empty() and assets.groups.is_empty(),"release")
	assets.unload()
	check(assets.closed and assets.meshes.is_empty(),"free meshes")
	print("EAST_FIXTURES_COMPLETE ",count," failures ",failed," triangles ",triples)
	quit(1 if failed>0 else 0)
