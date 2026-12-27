extends SceneTree
const DIR="res://assets/east30_shuttle/"
func _initialize():
	var art=preload("res://tools/east30_shuttle.gd").new()
	var parts=art.build()
	var pack=Resource.new()
	var triangles=0
	for name in parts:
		var mesh=parts[name]
		var count=mesh.surface_get_array_index_len(0)/3
		triangles+=count
		assert(count>0 and mesh.get_aabb().size.is_finite())
		print(name," t=",count," ",mesh.get_aabb())
		pack.set_meta(name,mesh)
	if not DirAccess.dir_exists_absolute(DIR):
		DirAccess.make_dir_recursive_absolute(DIR)
	var err=ResourceSaver.save(pack,DIR+"launch.res",ResourceSaver.FLAG_COMPRESS)
	print("Commuter ferry ",triangles," triangles, err=",err)
	quit(0 if err==OK else 1)
