extends SceneTree
# Run with --headless --script res://tools/east29_traffic_bake.gd -- bus sedan
# Empty arguments rebuild the entire fleet. No scene, editor, or import step.
const DEST="res://assets/east29_traffic/"
const BUILDERS=["sedan","bus","station","rider","trike","van","crew","halt","cutter","shore","harbour","portgear","tending","walk"]
var total=0

func healthy(key,mesh):
	if mesh==null or mesh.get_surface_count()==0:
		push_error("Empty mesh "+key)
		return false
	var box=mesh.get_aabb()
	if not box.position.is_finite() or not box.size.is_finite() or box.size.length_squared()<.0000001 or box.size.length()>(37. if (key.begins_with("shore/") or key.begins_with("harbour/") or key.begins_with("portgear/")) else 23.):
		push_error("Bad bounds "+key+" "+str(box))
		return false
	for j in mesh.get_surface_count():
		var arrays=mesh.surface_get_arrays(j)
		for a in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
			if arrays[a]==null:return false
			for elem in arrays[a]:
				if not elem.is_finite():
					push_error("Nonfinite "+key+" "+str(j)+" "+str(a))
					return false
		total+=arrays[Mesh.ARRAY_VERTEX].size()
	return true

# Coarse traffic proxies only enter the scene beyond 47 m. Keep the
# original near assets intact, retaining the first silhouette reduction
# only when all triangles preserve the per-vertex finish and lamp codes.
func distant(mesh,key):
	if mesh.get_surface_count()!=1:return mesh
	var source=mesh.surface_get_arrays(0)
	var tags=source[Mesh.ARRAY_TEX_UV]
	var generator=ImporterMesh.new()
	generator.add_surface(Mesh.PRIMITIVE_TRIANGLES,source)
	generator.generate_lods(40.,25.,[])
	if generator.get_surface_lod_count(0)==0:return mesh
	var error=generator.get_surface_lod_size(0,0)
	if error>.06:return mesh
	var triangles=generator.get_surface_lod_indices(0,0)
	var remap=PackedInt32Array()
	var kept=PackedInt32Array()
	remap.resize(tags.size())
	remap.fill(-1)
	for start in range(0,triangles.size(),3):
		var tag=tags[triangles[start]]
		for idx in range(start,start+3):
			var v=triangles[idx]
			if tags[v]!=tag:return mesh
			if remap[v]<0:
				remap[v]=kept.size()
				kept.append(v)
			triangles[idx]=remap[v]
	var reduced=source.duplicate()
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		var old=source[slot]
		var subset=old.slice(0,kept.size())
		for i in kept.size():subset[i]=old[kept[i]]
		reduced[slot]=subset
	if source[Mesh.ARRAY_TANGENT]!=null:
		var old=source[Mesh.ARRAY_TANGENT]
		var subset=old.slice(0,kept.size()*4)
		for i in kept.size():
			for j in 4:subset[i*4+j]=old[kept[i]*4+j]
		reduced[Mesh.ARRAY_TANGENT]=subset
	reduced[Mesh.ARRAY_INDEX]=triangles
	var output=ArrayMesh.new()
	output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,reduced)
	var original=mesh.get_aabb()
	var box=output.get_aabb()
	if original.position.distance_to(box.position)>.075 or original.end.distance_to(box.end)>.075:return mesh
	print(key," distance mesh ",source[Mesh.ARRAY_INDEX].size()/3," → ",triangles.size()/3," triangles, error ",error)
	return output

func _initialize():
	var requested=OS.get_cmdline_user_args()
	var ok=DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))==OK
	for key in BUILDERS:
		if requested.size() and key not in requested:continue
		var maker=load("res://tools/east29_traffic_%s.gd"%key).new()
		var data=maker.build()
		for part in data:
			if part=="far" or part.ends_with("_far") or part.ends_with("_low"):
				data[part]=distant(data[part],key+"/"+part)
		var resource=Resource.new()
		for part in data:
			resource.set_meta(part,data[part])
			if not healthy(key+"/"+part,data[part]):ok=false
		if not ok:break
		var path=(OS.get_environment("EMBER_VIADUCT_TEST")+"/" if "--staged" in requested else DEST)+key+".res"
		if ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			ok=false
			break
		var check=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
		if check==null or check.get_meta_list().size()!=data.size():ok=false
		else:
			for part in data:
				if check.get_meta(part).get_surface_count()!=data[part].get_surface_count():ok=false
		print("%s %s parts, %s vertices total, %s bytes"%( [key,data.size(),total,FileAccess.get_file_as_bytes(path).size()] ))
	print("Traffic bake ", "OK" if ok and total>0 else "FAILED")
	quit(0 if ok and total>0 else 1)
