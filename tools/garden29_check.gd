extends SceneTree
# Small, windowless regression test. Uses the real combined survey, site
# plans, branch meshes and materials but never opens a game, actor or save.
# godot --headless --script res://tools/garden29_check.gd
const Plots=preload("res://scripts/village_sites.gd")
const Ridge=preload("res://scripts/ridgewall.gd")
const Air=preload("res://scripts/airways.gd")
const Routes=preload("res://scripts/village_routes.gd").ROUTES
const Baths=preload("res://scripts/garden29_spring.gd")

class Land extends "res://scripts/landscape.gd":
	func terrain():pass
	func sky():pass

class Trees extends "res://scripts/woodland.gd":
	var transforms={}
	func make_groves():pass
	# The dummy display backend discards per-instance transforms. Observe
	# the real input at submission time before it reaches RenderingServer.
	func draw_field(mesh,items,origin,start,stop,shadow=true,parent=null,tints=null):
		var node=super.draw_field(mesh,items,origin,start,stop,shadow,parent,tints)
		if node:transforms[node]=items
		return node

class Stage extends Node:
	var root=Node3D.new()
	var places={"no_grass":[],"k":{}}
	var g={"fast":false}
	var land
	var trees
	var ridge=Ridge
	func height(x,z):return land.height(x,z)

var errors=0
var checked=0
var plots={}
var workshops=[]
var body_count=0

func _initialize():
	call_deferred("test")

func check(ok:bool,label:String):
	checked+=1
	if ok:return
	errors+=1
	if errors<=24:push_error("Garden check failed: "+label)

func test():
	var w=Stage.new()
	root.add_child(w)
	w.add_child(w.root)
	w.land=Land.new(w)
	w.trees=Trees.new(w.land)
	for id in Plots.DIRECTORY:
		var layout=Plots.layout(id,w.land)
		var f=layout[0]
		var tr=Transform3D(Basis(Vector3.UP,f.z),Vector3(f.x,0.,f.y))
		plots[id]=[layout,tr]
		for j in range(1,4):
			var p=tr*Vector3(layout[j].x,0.,layout[j].y)
			var point=Vector2(p.x,p.z)
			if j==1:workshops.append(point)
			w.places.no_grass.append([point,pow(2.65 if j==1 else 3.86,2.)])
	var start=Time.get_ticks_usec()
	var garden=preload("res://scripts/hamlet_garden.gd").new(w)
	var total=0
	for id in Plots.DIRECTORY:
		var layout=plots[id][0]
		var tr=plots[id][1]
		var scenic=tr*Vector3(layout[4].x,0.,layout[4].y)
		scenic.y=w.height(scenic.x,scenic.z)
		var origin=tr*Vector3(layout[1].x,0.,layout[1].y)
		origin.y=w.height(origin.x,origin.z)
		var yaw=atan2(-layout[1].x,-layout[1].y)+layout[0].z
		var counter=Transform3D(Basis(Vector3.UP,yaw),origin)
		garden.garden(id,scenic,tr,layout[4],Plots.DIRECTORY[id],counter)
		check(garden.groups.is_empty(),"pending batches at "+str(id))
		var count=garden.count_by_site.get(id,0)
		check(count>15,"empty grounds at "+str(id))
		total+=count
	print("Garden ",garden.count_by_site.size()," sites, ",total," placements in ",Time.get_ticks_usec()-start," us, ",w.root.get_child_count()," direct children")
	check(garden.clearance.grids.size()==44,"arrival clearance grids")
	if "--budget" in OS.get_cmdline_user_args():preload("res://tools/garden29_budget.gd").new().run(w,plots)
	check(garden.count_by_site.size()==Plots.DIRECTORY.size(),"site coverage")
	check(garden.count_by_site.get(41,0)>5000,"lavender terraces")
	check(garden.count_by_site.get(2,0)>2500,"baker wheat field")
	check(garden.count_by_site.get(40,0)>1500,"maple walkway")
	check(garden.count_by_site.get(47,0)>450,"giant forest")
	check(garden.redwoods.size()>51,"measurable redwood stems")
	check(w.root.get_node_or_null("MirrorBay")!=null,"ice mesh")
	check(w.root.get_node_or_null("BluestoneBaths")!=null,"thermal pool")
	check(absf(garden._surface(Baths.CENTER).y-163.)<.06,"pool survey")
	pearl(garden)
	bodies(w)
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.begins_with("garden29_") or not file.ends_with(".gdshader"):continue
		var shader=load("res://scripts/"+file)
		check(shader.get_shader_uniform_list().size()>0,"shader uniforms "+file)
	for child in w.root.get_children():
		if not child is MultiMeshInstance3D:continue
		var batch=child.multimesh
		check(batch.instance_count>0 and batch.mesh!=null,child.name+" batch")
		check(child.visibility_range_end>0.,child.name+" distance")
		for i in [0,batch.instance_count-1]:
			var transform=w.trees.transforms[child][i]
			check(transform.is_finite() and transform.basis.determinant()>0.,child.name+" placement")
	print("Garden ",checked," checks, ",body_count," streamed collision cores, ",errors," failures")
	quit(0 if errors==0 else 1)

func pearl(garden):
	var point=garden.pearl_point
	check(point.is_finite() and point.x< -1400. and point.z>3500.,"pearl address")
	check(point.y-garden._surface(point).y>.06 and point.y> -7.73,"exposed nacre")
	check(garden.pearl_baskets.size()==2,"pearl baskets")
	for p in garden.pearl_baskets:
		check(point.distance_to(p)>2.6,"pearl reach")
		check(p.y-garden._surface(p).y>.09,"basket lip")
	var bed=garden.coast.bed
	for mask in [0,1,2,3]:
		garden.pearl_state(.78,mask==0,mask)
		check(is_equal_approx(bed.valve.get_shader_parameter("opening"),.78),"hinge")
		check(bed.jewel.visible==(mask==0),"loose pearl")
		check(bed.goods[0].visible==((mask&1)!=0),"wooden basket")
		check(bed.goods[1].visible==((mask&2)!=0),"wicker basket")
	garden.pearl_state(.18,true,0)

func bodies(w):
	for cell in w.trees.near:
		for body in w.trees.near[cell]:
			body_count+=1
			var q=body[0]
			var flat=Vector2(q.x,q.z)
			var radius=body[1]*(.55 if body[2] else .248)
			var key=Vector2i(floori(q.x/24.),floori(q.z/24.))
			check(cell==key and radius>.01,"cell "+str(q))
			check(w.land.trail(q.x,q.z)>2.7+radius,"road "+str(q))
			check(Air.field(q)<0,"runway "+str(q))
			check(flat.distance_to(Vector2(2510.,621.))>3.45+radius,"swing "+str(q))
			check(flat.distance_to(Vector2(-3651.,1036.))>1.49+radius,"pool steps "+str(q))
			check(flat.distance_to(Vector2(-3656.,1036.))>1.49+radius,"pool seat "+str(q))
			for id in Routes:
				var arrival:Vector3=plots[id][1].origin
				if flat.distance_squared_to(Vector2(arrival.x,arrival.z))>10404.:continue
				for route in Routes[id]:
					var a=Vector2(route.x,route.y)
					var b=Vector2(route.z,route.w)
					var closest=Geometry2D.get_closest_point_to_segment(flat,a,b)
					check(flat.distance_to(closest)>1.04+radius,"village walk %d, obstruction %s"%[id,str(q)])
			for workshop in workshops:
				if flat.distance_squared_to(workshop)>=pow(2.41+radius,2.):continue
				check(false,"workshop at "+str(workshop)+", obstruction "+str(q))
