extends SceneTree
# Rebuild only the eight dishes and their tabletop tools.
const KITCHEN=preload("res://tools/craft29_stove.gd")
const BOOK=preload("res://scripts/craft29_cookbook.gd")
const FILE="res://assets/craft29/dishes.res"
var archive=Resource.new()
var errors=0
var count=0

func _initialize():
	for key in KITCHEN.PIECES:add_item(key,KITCHEN.new().utensil(key))
	for i in BOOK.DISHES.size():
		add_item("raw_%s"%i,KITCHEN.new().dish(i,true))
		add_item("meal_%s"%i,KITCHEN.new().dish(i,false))
	if errors==0:
		var err=ResourceSaver.save(archive,FILE,ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			push_error(error_string(err))
			errors+=1
	print("Supper meshes ",archive.get_meta_list().size()," · ",count," vertices / ",errors," errors")
	quit(1 if errors else 0)

func add_item(key,mesh):
	if not mesh or mesh.get_surface_count()!=1 or not mesh.get_aabb().has_volume():
		push_error(key+" no valid surface")
		errors+=1
		return
	var data=mesh.surface_get_arrays(0)
	for i in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		for v in data[i]:
			if not v.is_finite():
				errors+=1
				push_error(key+" non-finite data")
				return
	var bounds=mesh.get_aabb()
	print(key," ",bounds)
	if key.begins_with("meal_") and (bounds.size.x>.432 or bounds.size.z>.402 or bounds.size.y>.18):
		errors+=1
		push_error(key+" outside plate")
	count+=data[Mesh.ARRAY_VERTEX].size()
	archive.set_meta(key,mesh)
