extends SceneTree
# Rebuild the original, skinned bird meshes with
# godot --headless --script res://tools/avian_bake.gd
const Body=preload("res://scripts/avian_body.gd")
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Body.CACHE))
	for i in Body.FILES.size():
		var p=Body.CACHE+Body.FILES[i]
		var bird=Body.new(i,null,true)
		var err=ResourceSaver.save(bird.mesh,p,ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			push_error("Failed to save "+p+" ("+error_string(err)+")")
			quit(1)
			return
		print("AVIAN ",p," ",bird.faces," faces")
	quit()
