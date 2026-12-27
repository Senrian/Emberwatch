extends SceneTree
# Isolated CPU test. Does not initialize the player, terrain or a save slot.
const ARCH=preload("res://scripts/east29_buildings.gd")
const ICONS=preload("res://scripts/east29_structures_landmarks.gd")
class Rig extends Node3D:
	var k={"font":SystemFont.new(),"mats":{"wood":StandardMaterial3D.new(),"rust":StandardMaterial3D.new(),"stucco":StandardMaterial3D.new()}}
var total=0
var failed=0

func check(ok,why):
	total+=1
	if not ok:
		failed+=1
		print("FAIL ",why)

func _initialize():
	run.call_deferred()

func run():
	var g=Rig.new()
	root.add_child(g)
	var marks="marks" in OS.get_cmdline_user_args()
	var build=ICONS.new(g,g) if marks else ARCH.new(g,g)
	check(not build.skin.shader.get_shader_uniform_list().is_empty(),"opaque structure shader compiled")
	check(not build.glass.shader.get_shader_uniform_list().is_empty(),"transparent structure shader compiled")
	var nodes={}
	var start=Time.get_ticks_msec()
	for kind in build._data().BOXES:
		var center=Vector3(6956.+(nodes.size()%3)*64.,-1.8,1411.+floorf(nodes.size()/3.)*58.)
		var angle=.23*nodes.size()
		var n=build.place(kind,center,angle,nodes.size())
		nodes[kind]=n
		check(n!=null and n.position==center,kind+" origin")
		check(n is StaticBody3D,kind+" physical")
		var info=build.spec(kind)
		if info.sign_width>0.:
			check(n.get_node("ShopName").position==info.sign,kind+" sign anchor")
			check(n.get_node("ShopName").text==build.default_name(kind,nodes.size()-1),kind+" shop name")
		check(not n.find_children("*","CollisionShape3D",false,false).is_empty(),kind+" collider")
		for section in ["Facade","Near"]:
			var mesh_node=n.get_node(section)
			for j in mesh_node.mesh.get_surface_count():
				check(mesh_node.get_surface_override_material(j)!=null,kind+" "+section+" material "+str(j))
	var idx=[]
	var extras=[]
	if nodes.has("arcade"):
		for j in range(3):
			extras.append(build.place("arcade",Vector3(6823.+12.*j,0.,1933.),0.,j))
	for kind in ["highrise","slab","office","farm","home","courtyard"]:
		if not nodes.has(kind):continue
		for version in range(3 if kind in ["farm","home","courtyard"] else 4):
			var world=Vector3(6942.+41.*version,.0,1941.+extras.size()*64.)
			var name="湖畔 "+str(version+1)+" 幢"
			var n=build.place(kind,world,.0,version,name)
			extras.append(n)
			var key=build._prefix(kind,version)
			check(n.get_meta("east_variant")==version,kind+" retains variant")
			check(key==(kind if version==0 else kind+"_v"+str(version)),kind+" variant selection")
			var id=build.skyline(kind,world+Vector3(800.,0,0),.0,version)
			idx.append(id)
			check(build.groups[build.records[id].key].prefix==key,key+" skyline match")
			check(build.groups[build.records[n.get_meta("east_lot")].key].prefix==key,key+" active match")
			var info=build.spec(kind,version)
			check(info.height<=build.spec(kind).height,key+" envelope")
			var body=n.find_children("*","CollisionShape3D",false,false)
			var expected=build._data().PROFILES[key].body
			check(expected.is_empty() or expected.size()==body.size(),key+" body count")
			if kind=="office":check(n.get_node("ShopName").text==name,key+" retained custom sign")
	for j in range(128):
		idx.append(build.skyline("twins" if marks else "highrise",Vector3(6402.+(j%12)*27.,2.,1298.+floorf(j/12.)*29.),0.,j))
	build.flush()
	print("EAST_BUILD ",Time.get_ticks_msec()-start," ms, ",build.records.size()," lots, ",build.groups.size()," batches")
	var count=0
	for group in build.groups.values():
		var mm=group.node.multimesh
		count+=mm.instance_count
		check(mm.mesh.get_surface_count()==1,"skyline single pass")
		check(mm.custom_aabb.has_volume(),"bounds")
	check(count==build.records.size(),"batched skyline")
	for key in build._data().PROFILES:
		var max_y=.0
		for suffix in ["_far","_mid","_near"]:
			if build.meshes.has(key+suffix):max_y=maxf(max_y,build.meshes[key+suffix].get_aabb().end.y)
		check(absf(max_y-build._data().PROFILES[key].height)<.001,key+" exact height")
	var triangles=0
	for name in build.meshes:
		var mesh=build.meshes[name]
		var suffix="_"+name.get_slice("_",name.get_slice_count("_")-1)
		var kind=name.trim_suffix(suffix).split("_v")[0]
		var spec=build.spec(kind)
		var aabb=mesh.get_aabb()
		check(aabb.position.x>=-spec.size.x*.5-.001 and aabb.end.x<=spec.size.x*.5+.001,name+" X")
		check(aabb.position.z>=-spec.size.y*.5-.001 and aabb.end.z<=spec.size.y*.5+.001,name+" Z")
		check(aabb.end.y<=spec.height+.001,name+" roof height")
		for i in mesh.get_surface_count():
			var a=mesh.surface_get_arrays(i)
			var v=a[Mesh.ARRAY_VERTEX]
			var normal=a[Mesh.ARRAY_NORMAL]
			var tangent=a[Mesh.ARRAY_TANGENT]
			var index=a[Mesh.ARRAY_INDEX]
			var bad=0
			var valid=true
			triangles+=int(index.size()/3.)
			for j in range(0,index.size(),3):
				var x=index[j]
				var y=index[j+1]
				var z=index[j+2]
				if (v[y]-v[x]).cross(v[z]-v[x]).dot(normal[x]+normal[y]+normal[z])>.00001:bad+=1
			for f in tangent:
				if not is_finite(f):valid=false
			check(not bad,name+" flipped "+str(bad))
			check(valid and tangent.size()==4*v.size(),name+" valid tangents")
	for kind in nodes:
		var n=nodes[kind]
		var info=build.spec(kind)
		var boxes=n.find_children("*","CollisionShape3D",false,false)
		for spot in ["entry","visitor","npc"]:
			var p=info[spot]
			if p==Vector3.ZERO:continue
			for shape in boxes:
				var d=shape.shape.size
				var area=AABB(shape.position-d*.5,d)
				check(not area.intersects(AABB(p+Vector3(-.34,.054,-.34),Vector3(.68,1.83,.68))),kind+" "+spot)
	if nodes.has("home"):
		var house=nodes.home
		var leaves=house.get_meta("door_leaves",[])
		var shades=house.get_meta("pendants",[])
		check(leaves.size()==2 and shades.size()==3,"personal home fittings")
		var spec_home=build.spec("home")
		var slots=["hall_lamp","bed_lamp","kitchen_lamp"]
		for i in 3:
			var lamp=shades[i]
			check(lamp.position.distance_to(spec_home[slots[i]])<.05,slots[i]+" registration")
			check(lamp.material_override.emission_enabled,slots[i]+" initially on")
		shades[0].material_override.emission_enabled=false
		for i in [1,2]:
			check(shades[i].material_override.emission_enabled,slots[i]+" separate switch")
		for i in 2:
			var leaf=leaves[i]
			var side=-1. if i==0 else 1.
			var point=Vector3(-side*1.246,0,0)
			var opening=leaf.transform*point
			check(opening.is_equal_approx(Vector3(side*1.249,1.444,.523)),"swing clear "+str(i))
			leaf.rotation.y=0.
			check((leaf.transform*point).is_equal_approx(Vector3(side*.003,1.444,1.769)),"centre seam "+str(i))
			leaf.rotation.y=-side*PI*.5
		check(spec_home["switch"].is_equal_approx(Vector3(2.148,1.313,1.618)),"switch point")
		check(absf(spec_home.screen_size.x/spec_home.screen_size.y-16./9.)<.002,"television aperture")
	if marks:
		var twins=build.spec("twins")
		var landing=twins.roof_spot
		var grounded=false
		for shape in nodes.twins.find_children("*","CollisionShape3D",false,false):
			var size=shape.shape.size
			var area=AABB(shape.position-size*.5,size)
			if area.has_point(landing-Vector3(0,.119,0)):grounded=true
			check(not area.intersects(AABB(landing-Vector3(.362,0,.362),Vector3(.724,1.85,.724))),"roof lift clear")
		check(grounded,"roof lift support")
		var gallery=build.spec("culture")
		check(gallery.frames.size()==6,"gallery spaces")
		for i in 6:
			check(gallery.frames[i].is_equal_approx(Vector3(-9.+3.6*i,2.06,-14.514)),"gallery "+str(i))
		check(absf(gallery.frame_size.x/gallery.frame_size.y-16./9.)<.001,"gallery ratio")
		for kind in ["arena","court"]:
			var court=build.spec(kind)
			check(court.rims.size()==2 and is_equal_approx(court.rim_radius,.225),kind+" rims")
			for rim in court.rims:
				var board=false
				var target=rim+Vector3(signf(rim.x)*.437,.487,0)
				for collider in nodes[kind].find_children("*","CollisionShape3D",false,false):
					if collider.position.is_equal_approx(target):board=true
				check(board,kind+" physical board "+str(rim.x))
		check(build.spec("arena").scoreboard_size.is_equal_approx(Vector2(11.2,4.4)),"scoreboard aperture")
		var stands=build.stalls()
		check(stands.size()==8,"market counter count")
		for key in ["counter","visitor","npc"]:
			check(stands[0][key].is_equal_approx(build.spec("market")[key]),"first "+key)
		for stand in stands:
			for field in ["visitor","npc"]:
				var ok=true
				var p=stand[field]
				for shape in nodes["market"].find_children("*","CollisionShape3D",false,false):
					var size=shape.shape.size
					var area=AABB(shape.position-size*.5,size)
					if area.intersects(AABB(p+Vector3(-.34,.054,-.34),Vector3(.68,1.83,.68))):ok=false
				check(ok,"market "+stand.title+" "+field)
	build.step(.1,.04)
	check(absf(build.skin.get_shader_parameter("dark")-.96)<.001,"night")
	for id in idx:build.remove_lot(id)
	for node in nodes.values():build.remove_lot(node)
	for node in extras:build.remove_lot(node)
	build.flush()
	check(build.groups.is_empty() and build.records.is_empty(),"single unload")
	var special=build.place("culture" if marks else "office",Vector3(6500.,.0,1875.),0.,3,"水岸管理站")
	check(special.get_node("ShopName").text=="水岸管理站","custom sign")
	build.flush()
	build.unload()
	check(build.closed and build.meshes.is_empty() and build.boxes.is_empty(),"region release")
	print("EAST_TESTS_COMPLETE ",total," failures ",failed," triangles ",triangles)
	quit(1 if failed else 0)
