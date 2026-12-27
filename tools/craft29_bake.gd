extends SceneTree
## Bake authored profiles as compact portable mesh resources. Run with
## godot --headless --path . --script res://tools/craft29_bake.gd
## No editor import, file generation or procedural geometry during gameplay.
const Sites=preload("res://scripts/village_sites.gd")
const Shop=preload("res://scripts/craft29_specs.gd")
const Courts=preload("res://tools/craft29_courts.gd")
const Dress=preload("res://tools/craft29_fittings.gd")
const GROUPS=[
	[[2,8,12,19,21,28,30,41,44,47,51],preload("res://tools/craft29_kitchen.gd")],
	[[3,5,13,15,18,22,25,34,35,37,50,103],preload("res://tools/craft29_sky.gd")],
	[[9,10,16,20,24,29,33,36,38,43,46,53,56,101],preload("res://tools/craft29_metal.gd")],
	[[1,6,11,14,23,27,31,32,39,40,45,54],preload("res://tools/craft29_looms.gd")],
	[[4,7,17,26,42,48,49,52,55,57,102],preload("res://tools/craft29_coast.gd")],
]
const DIR="res://assets/craft29/"
var errors=0
var vertices=0
var triangles=0

func _initialize():
	var start=Time.get_ticks_msec()
	var err=DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if err!=OK:
		push_error(error_string(err))
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or args.has("benches"):benches()
	if args.is_empty() or args.has("courts"):courts()
	print("Workshops built in ",Time.get_ticks_msec()-start," ms (",vertices," vertices / ",triangles," triangles). Invalid: ",errors)
	quit(1 if errors else 0)

func benches():
	var contents=Resource.new()
	for group in GROUPS:
		for id in group[0]:
			var site="site_%d"%id
			if not Sites.DIRECTORY.has(id):continue
			if contents.has_meta(site):
				errors+=1
				push_error("duplicate job on bench "+site)
				continue
			var job=group[1].new().create(id,Sites.DIRECTORY[id])
			for key in ["bed","part","made"]:
				verify(job[key],id)
			contents.set_meta(site,job)
	for id in Sites.DIRECTORY:
		if not contents.has_meta("site_%d"%id):
			errors+=1
			push_error("Missing bench %d"%id)
	save_pack(contents,"benches")

func courts():
	var res=Resource.new()
	var fittings=Resource.new()
	for id in Sites.DIRECTORY:
		var info=Sites.DIRECTORY[id]
		var snow=Shop.cold(id,info) or id in Shop.HILLS
		var detail=Dress.new().dress(id,info)
		verify(detail,id)
		fittings.set_meta("site_%d"%id,detail)
		var mesh=Courts.new().court(id,info,snow,id in Shop.REPAIR,id in Shop.AERIAL,id in Shop.BOATS)
		if mesh==null and id in Shop.AERIAL:continue
		verify(mesh,id)
		res.set_meta("site_%d"%id,mesh)
	save_pack(res,"courts")
	save_pack(fittings,"fittings")

func verify(mesh,id):
	if not mesh or mesh.get_surface_count()!=1 or not mesh.get_aabb().has_volume():
		push_error("empty surface for site %d"%id)
		errors+=1
		return
	var a=mesh.surface_get_arrays(0)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		for p in a[channel]:
			if not p.is_finite():
				push_error("site %d has invalid data in channel %d"%[id,channel])
				errors+=1
				break
	vertices+=a[Mesh.ARRAY_VERTEX].size()
	triangles+=a[Mesh.ARRAY_INDEX].size()/3
	print("site ",id," vertices ",a[Mesh.ARRAY_VERTEX].size()," ",mesh.get_aabb())

func save_pack(res,name):
	if errors>0:return
	var path=DIR+name+".res"
	var err=ResourceSaver.save(res,path,ResourceSaver.FLAG_COMPRESS)
	if err!=OK:
		push_error(error_string(err))
		errors+=1
		return
	var check=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	for key in res.get_meta_list():
		if not check or not check.has_meta(key):
			push_error("Missing serialized mesh %s"%key)
			errors+=1
			return
	print("Saved ",path," with ",res.get_meta_list().size()," stations")
