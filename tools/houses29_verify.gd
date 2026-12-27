extends SceneTree
# Small isolated checks. No full world import, GPU rendering or save files.
const Houses=preload("res://scripts/hamlet_houses.gd")
const Kit=preload("res://scripts/kit.gd")
class Survey:
	var g={"player":{"position":Vector3.ZERO}}
	var weather={"wet":0.}
	var land={"night":0.}
	var root=Node3D.new()
	var places={"k":null}
	func height(x,z):
		return -.215*x+1.53*sin(.283*z)

var tests=0
var fails=0
func check(ok:bool,label:String):
	tests+=1
	if not ok:
		fails+=1
		print("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var w=Survey.new()
	root.add_child(w.root)
	var k=Kit.new(w.root)
	w.places.k=k
	for key in ["boards","moss","block"]:
		k.mat(key)
	var started=Time.get_ticks_msec()
	var art=Houses.new(w)
	var counts={}
	for id in Houses.SHELL:
		var plot=0
		for name in Houses.SHELL[id]:
			var pos=Vector3(id*19.,0.,plot*13.)
			pos.y=w.height(pos.x,pos.z)
			k.region=id+100
			var home=art.cottage(pos,.31*id,id,plot,false,false,"728393")
			counts[home.style]=true
			check(home.style==name,"style "+name)
			check(home.tr.origin.y>=pos.y,"foundation "+name)
			check(home.door.is_finite() and home.lamp.is_finite(),"lamp "+name)
			check(home.mesh.mesh.get_surface_count()>0,"surfaces "+name)
			for i in home.mesh.mesh.get_surface_count():
				check(home.mesh.get_surface_override_material(i)!=null,"unbound "+name)
			k.flush()
			plot+=1
	print("HOUSES_BUILD ",Time.get_ticks_msec()-started," ms ",art.homes.size()," houses ",art.models.size()," meshes ",w.root.get_child_count()," nodes")
	# Exercise the actual physics space on the same collision layer that
	# weather.gd and the first-person controller query.
	await physics_frame
	await physics_frame
	var space=w.root.get_world_3d().direct_space_state
	for home in art.homes:
		var plan=Houses.Frames.ITEMS[home.style]
		var foot=home.door+home.tr.basis.z*(plan[5]*.79)
		var above=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*1.69,foot+Vector3.UP*13.,1)
		var canopy=space.intersect_ray(above)
		check(not canopy.is_empty(),"no rain cover "+home.style)
		var ridge=home.tr*Vector3(.2,0.,.16)
		var down=PhysicsRayQueryParameters3D.create(ridge+Vector3.UP*16.,ridge+Vector3.UP*plan[1],1)
		var hit=space.intersect_ray(down)
		check(not hit.is_empty(),"roof fall "+home.style)
		if not hit.is_empty():
			check(hit.normal.y>.51,"roof normal "+home.style)
	for name in art.models:
		var m=art.models[name]
		for s in m.get_surface_count():
			var data=m.surface_get_arrays(s)
			var normals=data[Mesh.ARRAY_NORMAL]
			var verts=data[Mesh.ARRAY_VERTEX]
			var idx=data[Mesh.ARRAY_INDEX]
			var tan=data[Mesh.ARRAY_TANGENT]
			var okay=true
			var bad=0
			for i in range(0,idx.size(),3):
				var a=verts[idx[i]]
				var b=verts[idx[i+1]]
				var c=verts[idx[i+2]]
				var n=normals[idx[i]]+normals[idx[i+1]]+normals[idx[i+2]]
				if (b-a).cross(c-a).dot(n)>.00001:bad+=1
			for x in tan:
				if not is_finite(x):okay=false
			check(okay and tan.size()==verts.size()*4,name+" bad tangents "+m.surface_get_name(s))
			check(bad==0,name+" flipped faces "+m.surface_get_name(s)+" "+str(bad))
	w.g.player.position=art.homes[0].door
	art.step(1.)
	check(not art.pools[0].visible,"sunlit porch")
	w.land.night=1.
	w.weather.wet=.78
	art.step(1.)
	check(art.pools[0].visible,"lit porch at dusk")
	check(art.catalog.room.get_shader_parameter("night")==1.,"window illumination")
	check(art.catalog.roof.roughness<.61,"wet slate")
	w.g.player.position=Vector3(4721.,1.,0.)
	art.step(.01)
	check(not art.pools[0].visible,"no distant lamps")
	check(counts.size()==Houses.Frames.ITEMS.size(),"unused designs")
	print("HOUSES_TESTS_COMPLETE ",tests," failures ",fails)
	quit(1 if fails else 0)
