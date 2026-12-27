extends SceneTree
# Isolated mesh and clearance checks. No scene import, changing room saves
# or loading the rest of the world.
const Inns=preload("res://scripts/houses29_lodge.gd")
const Kit=preload("res://scripts/kit.gd")
const Places=preload("res://scripts/places.gd")
const Furnish=preload("res://scripts/lodge_furnish.gd")
class VisitKit extends "res://scripts/kit.gd":
	func _init(parent):
		super(parent)
	func model(_n,_p,_ang=0.,_sz=Vector3.ONE,_limit=76.,_parent=null):
		# Exclude only decorative GLB imports, keeping every old collider.
		return null

class Survey:
	var NAMES=[]
	var g={"player":{"position":Vector3.ZERO}}
	var weather={"wet":0.}
	var land={"night":0.}
	var root=Node3D.new()
	var places={"k":null,"lodges":[]}
	func height(x,z):
		return -.061*x+1.345*sin(.186*z)

var tests=0
var fails=0
func check(ok,label):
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
	for site in Inns.PROFILES:
		var count={4:3,6:11,8:2,10:2,11:3}.get(site,1)
		for j in count:
			var x=site*23.
			var z=11.*j
			var tr=Transform3D(Basis(Vector3.UP,.251*site+.416*j),Vector3(x,w.height(x,z),z))
			w.places.lodges.append({"site":site,"tr":tr})
	var initial=Time.get_ticks_msec()
	var art=Inns.new(w)
	print("INN_BUILD ",Time.get_ticks_msec()-initial," ms ",art.homes.size()," inns ",art.houses.models.size()," meshes")
	check(k.bodies.size()==0 and k.batches.size()==0,"no new collision or deferred kit batches")
	check(art.homes.size()==w.places.lodges.size(),"all cabins dressed")
	check(art.houses.pools.size()==0,"no unneeded point lights")
	for h in art.homes:
		check(h.smoke.is_finite() and h.door.is_finite(),"anchor "+h.style)
		check(h.mesh.transform==h.tr and h.detail.transform==h.tr,"local frame "+h.style)
		for node in [h.mesh,h.detail]:
			for i in node.mesh.get_surface_count():
				check(node.get_surface_override_material(i)!=null,"unbound surface "+h.style)
	w.weather.wet=.677
	w.land.night=.793
	art.step(.35)
	for material in art.houses.paints.values():
		check(is_equal_approx(material.get_shader_parameter("rain"),.677),"plank rain")
	for name in art.houses.models:
		var mesh=art.houses.models[name]
		for s in mesh.get_surface_count():
			var arrays=mesh.surface_get_arrays(s)
			var verts=arrays[Mesh.ARRAY_VERTEX]
			var norms=arrays[Mesh.ARRAY_NORMAL]
			var tangent=arrays[Mesh.ARRAY_TANGENT]
			var indices=arrays[Mesh.ARRAY_INDEX]
			var ok=tangent.size()==4*verts.size()
			for x in tangent:
				if not is_finite(x):ok=false
			var clipped=0
			var wrong=0
			for j in range(0,indices.size(),3):
				var a=verts[indices[j]]
				var b=verts[indices[j+1]]
				var c=verts[indices[j+2]]
				var n=norms[indices[j]]+norms[indices[j+1]]+norms[indices[j+2]]
				if (b-a).cross(c-a).dot(n)>.00001:wrong+=1
				var lo=a.min(b).min(c)
				var hi=a.max(b).max(c)
				if hi.z<2.737 or lo.y>2.495 or hi.y<.164:continue
				# Unobstructed door lane from the hallway to the path.
				if hi.x>-.801 and lo.x<.801 and lo.y<2.412:clipped+=1
				# Both views from the rooms remain open. Original physical
				# bars, plant boxes and curtains around the openings remain.
				if hi.y>1.014 and lo.y<2.475 and hi.z>=3.04:
					if hi.x>1.49 and lo.x<3.561:clipped+=1
					if hi.x>-3.561 and lo.x< -1.49:clipped+=1
			var key=name+" "+mesh.surface_get_name(s)
			check(ok,"tangent "+key)
			check(not wrong,"back faces "+key+": "+str(wrong))
			check(not clipped,"sightline "+key+": "+str(clipped))
	await walk_through_inns()
	print("INN_TESTS_COMPLETE ",tests," failures ",fails)
	quit(1 if fails else 0)


func walk_through_inns():
	# Use the game's own lodge constructors, moving AnimatableBody3D
	# leaf and player-sized capsule against nine differently rotated rooms.
	var w=Survey.new()
	root.add_child(w.root)
	w.places=Places.new(w)
	var k=VisitKit.new(w.root)
	k.mats=w.places.k.mats
	w.places.k=k
	var furnish=Furnish.new(w)
	var rooms=[]
	for id in [2,3,4,8,11,13,40,46,50]:
		k.region=id
		w.places.lodge(Vector3(-386.,0.,-121.+21.*rooms.size()),id*.743,id%3,id in [11,13,46])
		k.flush()
		var room={"tr":w.places.lodges[-1].tr,"uid":id*100}
		furnish.tint="824e41"
		furnish._door(room)
		k.flush()
		rooms.append(room)
	var houses=Inns.Houses.new(w)
	var art=Inns.new(w,houses)
	check(art.homes.size()==rooms.size(),"shared palette builds")
	check(art.houses==houses,"shared palette retained")
	await physics_frame
	await physics_frame
	var space=w.root.get_world_3d().direct_space_state
	for room in rooms:
		var tr=room.tr
		var ray=PhysicsRayQueryParameters3D.create(tr*Vector3(0.,1.52,4.47),tr*Vector3(0.,1.52,.849),1)
		var hit=space.intersect_ray(ray)
		check(not hit.is_empty() and hit.collider==room.door,"original closed door "+str(room.uid))
		room.door.transform=tr*Transform3D(Basis.IDENTITY,room.home+Vector3.RIGHT*1.576)
	await physics_frame
	await physics_frame
	var capsule=CapsuleShape3D.new()
	capsule.radius=.31
	capsule.height=1.76
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.collision_mask=1
	for room in rooms:
		var tr=room.tr
		for x in [-.244,0.,.244]:
			query.transform=tr*Transform3D(Basis.IDENTITY,Vector3(x,1.121,4.646))
			query.motion=-tr.basis.z*4.061
			var sweep=space.cast_motion(query)
			check(sweep.size()==2 and sweep[0]>=.999,"blocked entry "+str(room.uid)+" x "+str(x))
		room.door.transform=tr*Transform3D(Basis.IDENTITY,room.home)
	# Release temporary world references after the sweeps.
	w.places.w=null
	w.places=null
