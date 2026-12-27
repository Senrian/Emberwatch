extends SceneTree
const DIR="res://assets/east30_viaduct/"
const Details=preload("res://tools/east30_viaduct_details.gd")
const Slab=preload("res://tools/east30_viaduct_slab.gd")
const Structure=preload("res://tools/east30_viaduct_structure.gd")
var vertices=0
var faces=0
var failures=0

func validate(mesh):
	var box=mesh.get_aabb()
	assert(box.position.is_finite() and box.size.is_finite())
	for j in mesh.get_surface_count():
		var arr=mesh.surface_get_arrays(j)
		for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			for p in arr[k]:
				if not p.is_finite():failures+=1
		vertices+=arr[Mesh.ARRAY_VERTEX].size()
		faces+=arr[Mesh.ARRAY_INDEX].size()/3

func save(data,path):
	if ResourceSaver.save(data,DIR+path,ResourceSaver.FLAG_COMPRESS)!=OK:failures+=1
	print(path,"   ",vertices," vertices   ",faces," faces   ",FileAccess.get_size(DIR+path)," bytes")
	vertices=0
	faces=0

func _initialize():
	var model=Resource.new()
	var details=Details.new().build()
	for id in details:
		validate(details[id])
		model.set_meta(id,details[id])
	save(model,"detail.res")
	var info=load(DIR+"survey.res")
	for route in info.get_meta("roads"):
		var road=Slab.new().build(route)
		var structure=Structure.new().build(route)
		var parts=Resource.new()
		var pieces=road.pieces+structure.pieces
		for row in pieces:validate(row[2])
		parts.set_meta("parts",pieces)
		parts.set_meta("multi",road.multi)
		parts.set_meta("labels",road.sign_data+structure.sign_data)
		parts.set_meta("lights",road.traffic_lights+structure.traffic_lights)
		parts.set_meta("supports",structure.supports)
		save(parts,route.id+".res")
	print("Geometry baking   ",failures," errors")
	quit(1 if failures else 0)
