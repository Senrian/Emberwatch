extends SceneTree
# Isolated offline baker. Each pack is a small CPU-side ArrayMesh resource.
const DIR="res://assets/east30_air/"
func _initialize():
	var args=OS.get_cmdline_user_args()
	for key in ["float","runway","terminal","pontoon","ramp","access"]:
		if not args.is_empty() and not key in args:continue
		var file="res://tools/east30_air_%s.gd"%key
		var form=load(file).new()
		var parts=form.build()
		var bundle=Resource.new()
		var count=0
		for name in parts:
			var mesh=parts[name]
			assert(mesh and mesh.surface_get_array_len(0)>0 and mesh.get_aabb().size.is_finite())
			count+=mesh.surface_get_array_len(0)
			bundle.set_meta(name,mesh)
		var path=DIR+key+".res"
		var code=ResourceSaver.save(bundle,path,ResourceSaver.FLAG_COMPRESS)
		print("Air ",key," ",count," vertices ",parts.keys()," code=",code)
		if code!=OK:quit(1);return
	quit(0)
