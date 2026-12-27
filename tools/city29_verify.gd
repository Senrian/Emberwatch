extends SceneTree
# CPU-only checks against a small local rig. No world startup or save files.
const Art=preload("res://scripts/city29_art.gd")
const Fixture=preload("res://tools/city29_fixture.gd")
var tests=0
var failures=0
func check(ok,label):
	tests+=1
	if not ok:
		print("FAIL ",label)
		failures+=1

func _initialize():
	run.call_deferred()

func intersects(area,a,b,c):
	var polygon=PackedVector3Array([a,b,c])
	for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
		polygon=Geometry3D.clip_polygon(polygon,Plane(axis,area.end))
		if polygon.is_empty():return false
		polygon=Geometry3D.clip_polygon(polygon,Plane(-axis,area.position))
		if polygon.is_empty():return false
	return true

func clearance(art,name,area,label):
	# Reject any intersection after a quick bounds test. Positions are
	# measured in each asset's local frame and shared by rotated variants.
	for suffix in ["","_near"]:
		var mesh=art.meshes.get(name+suffix)
		if not mesh:continue
		var bad=0
		for i in mesh.get_surface_count():
			var arrays=mesh.surface_get_arrays(i)
			var v=arrays[Mesh.ARRAY_VERTEX]
			var index=arrays[Mesh.ARRAY_INDEX]
			for j in range(0,index.size(),3):
				var a=v[index[j]]
				var b=v[index[j+1]]
				var c=v[index[j+2]]
				if area.intersects(AABB(a,Vector3.ZERO).expand(b).expand(c)):
					if intersects(area,a,b,c):
						if bad<3:print("TRI ",a,b,c)
						bad+=1
		check(not bad,label+" "+name+suffix+" "+str(bad))

func test_gates(art,g):
	clearance(art,"outer_gatehouse",AABB(Vector3(-4.4,.1,-3.2),Vector3(8.8,3.87,5.5)),"breach")
	clearance(art,"outer_gatehouse",AABB(Vector3(-1.958,.1,2.2),Vector3(3.916,2.8,10.)),"approach")
	clearance(art,"outer_gatehouse",AABB(Vector3(-4.1,4.799,-2.),Vector3(8.2,2.56,5.7)),"gun deck")
	clearance(art,"outer_gatehouse",AABB(Vector3(-1.5,4.799,-6.),Vector3(3.,2.56,4.2)),"gunner opening")
	clearance(art,"outer_gatehouse",AABB(Vector3(-4.81,5.471,-6.),Vector3(9.62,.998,3.1)),"turret sweep")
	clearance(art,"outer_gatehouse",AABB(Vector3(-3.822,3.12,2.639),Vector3(7.644,1.09,.474)),"street sign")
	clearance(art,"inner_portal",AABB(Vector3(-2.934,.01,-3.),Vector3(5.868,4.38,6.)),"moving door")
	for s in [-1.,1.]:
		clearance(art,"inner_portal",AABB(Vector3(-2.777,5.074,1.715*s-.411),Vector3(5.554,.932,.822)),"community sign")
		clearance(art,"outer_gatehouse",AABB(Vector3(8.*s-1.06,.598,2.51),Vector3(2.12,2.039,.92)),"gate number")
	for gate in g.gates:
		var plate=gate.get_node("blast_gate")
		check(gate.get_child(0) is CollisionShape3D,"collider index")
		check(plate.global_transform==gate.global_transform,"leaf position")
		gate.visible=false
		check(not plate.is_visible_in_tree(),"breached leaf")
		gate.visible=true
		check(plate.is_visible_in_tree(),"repaired leaf")
	for door in g.sanctuary.doors:
		var roller=door.node.get_node("rolling_shutter")
		door.node.sync_to_physics=false
		door.node.position.y=3.72
		check(is_equal_approx(roller.global_position.y,3.72),"raised roller")
		check(roller.mesh.get_aabb().end.y<=4.406,"leaf height")
	g.gate_hp=[143.,399.,863.,.0]
	art.step(.39)
	for i in 4:
		check(is_equal_approx(art.gate_signals[i].get_shader_parameter("alarm"),[1.,.54,.0,1.][i]),"warning "+str(i))

func test_watch(art):
	clearance(art,"watch",AABB(Vector3(-4.365,7.143,-.851),Vector3(8.73,2.142,1.947)),"guard walkway")
	clearance(art,"watch",AABB(Vector3(-4.365,7.69,-10.),Vector3(8.73,2.657,9.3)),"lookout")
	clearance(art,"watch",AABB(Vector3(-3.99,4.705,-7.56),Vector3(7.98,2.13,6.155)),"climbers")
	clearance(art,"watch",AABB(Vector3(-3.86,.01,1.735),Vector3(7.72,6.43,2.631)),"drop")
	clearance(art,"watch",AABB(Vector3(-3.776,3.612,1.445),Vector3(7.552,1.,1.981)),"north title")
	clearance(art,"watch",AABB(Vector3(-3.595,1.855,1.229),Vector3(3.051,.623,1.381)),"tower arrow")
	clearance(art,"watch",AABB(Vector3(-4.684,.021,1.831),Vector3(.619,7.32,.931)),"ladder")
	clearance(art,"watch",AABB(Vector3(-4.369,7.131,-1.373),Vector3(8.738,.955,.239)),"wire upgrade")
	clearance(art,"rampart",AABB(Vector3(-3.,.013,-1.71),Vector3(6.,5.52,3.42)),"inner portal")
	clearance(art,"breakwater",AABB(Vector3(-11.984,4.64,-2.124),Vector3(23.968,2.31,4.267)),"wall walk")
	for s in [-1,1]:
		clearance(art,"watch",AABB(Vector3(s*8.68-.709,7.483,-3.32),Vector3(1.418,1.231,2.58)),"automatic battery")
		clearance(art,"watch",AABB(Vector3(s*5.66-.493,7.159,-.451),Vector3(.986,1.91,.942)),"guard")
		clearance(art,"watch",AABB(Vector3(s*5.66-.493,8.326,-5.449),Vector3(.986,.511,5.501)),"guard aim")

func test_command(art,g):
	clearance(art,"command",AABB(Vector3(-2.844,2.26,3.213),Vector3(5.688,.677,2.809)),"HQ caption")
	# Leave room to approach from all four sides and to warp in at +7.8.
	for s in [-1.,1.]:
		clearance(art,"command",AABB(Vector3(-4.8,.124,s*4.636-1.28),Vector3(9.6,2.37,2.56)),"HQ approach Z")
		clearance(art,"command",AABB(Vector3(s*4.636-1.28,.124,-4.8),Vector3(2.56,2.37,9.6)),"HQ approach X")
	check(art.palette.vitals.get_shader_parameter("health")==1.,"HQ restored")
	var initial=art.sweep.rotation.y
	g.core_hp=120.
	art.step(.495)
	check(art.sweep.rotation.y!=initial,"radar sweep")
	check(art.mast_signal.get_shader_parameter("alarm")>.99,"HQ distress")
	check(absf(art.palette.vitals.get_shader_parameter("health")-.1)<.001,"HQ gauge")
	g.core_hp=1200.
	art.step(.49)
	check(art.mast_signal.get_shader_parameter("alarm")<.01,"HQ repaired")

func test_streets(art,layout):
	var total=0
	for b in layout:
		var index=roundi((b.x+60)/40.+(b.z+60)/10.)
		var key="block_%02d"%index
		var building=art.space.get_node(key)
		check(building.position==Vector3(b.x,0,b.z),key+" parcel")
		var count=0
		for i in building.mesh.get_surface_count():
			if building.mesh.surface_get_name(i)!="pane":continue
			var arrays=building.mesh.surface_get_arrays(i)
			var vertices=arrays[Mesh.ARRAY_VERTEX]
			count=int(arrays[Mesh.ARRAY_INDEX].size()/6.)
			var valid=true
			for v in vertices:
				var dx=absf(v.x)-b.w*.5
				var dz=absf(v.z)-b.d*.5
				if absf(maxf(dx,dz)-.166)>.001:valid=false
			check(valid,key+" glass behind muntins")
		total+=count
		check(count==b.glass.size(),key+" source pane count")
		check(b.labels.size()==2,key+" two signs")
		var box=building.mesh.get_aabb()
		check(box.position.y>3.21,key+" sidewalk clearance")
	check(total==730,"window count")

func run():
	var g=Fixture.new()
	root.add_child(g)
	g.build()
	var layout=g.layout()
	check(layout.size()==12,"building count")
	var start=Time.get_ticks_msec()
	var art=Art.new(g)
	print("CITY_BUILD ",Time.get_ticks_msec()-start," ms ",art.count," nodes ",art.meshes.size()," mesh assets")
	for item in g.find_children("*","MeshInstance3D",true,false):
		if item.mesh not in art.meshes.values():continue
		for i in item.mesh.get_surface_count():
			check(item.get_surface_override_material(i)!=null,item.name+" material "+str(i))
	for name in art.meshes:
		var mesh=art.meshes[name]
		for i in mesh.get_surface_count():
			var arrays=mesh.surface_get_arrays(i)
			var v=arrays[Mesh.ARRAY_VERTEX]
			var n=arrays[Mesh.ARRAY_NORMAL]
			var idx=arrays[Mesh.ARRAY_INDEX]
			var tangents=arrays[Mesh.ARRAY_TANGENT]
			var good=tangents.size()==4*v.size()
			var bad=0
			for j in range(0,idx.size(),3):
				var a=idx[j]
				var b=idx[j+1]
				var c=idx[j+2]
				if (v[b]-v[a]).cross(v[c]-v[a]).dot(n[a]+n[b]+n[c])>.00001:bad+=1
			for f in tangents:
				if not is_finite(f):good=false
			check(good,name+" tangent "+mesh.surface_get_name(i))
			check(not bad,name+" flipped "+str(bad)+" in "+mesh.surface_get_name(i))
	test_gates(art,g)
	test_watch(art)
	test_command(art,g)
	test_streets(art,layout)
	g.city.day=.051
	g.sanctuary.alert=true
	art.step(.36)
	check(art.palette.signal.get_shader_parameter("alarm")==1.,"alarm")
	check(art.palette.warm.get_shader_parameter("dark")>.941,"night")
	check(art.space.find_children("*","CollisionShape3D",true,false).is_empty(),"no new colliders")
	print("CITY_TESTS_COMPLETE ",tests," failures ",failures)
	quit(1 if failures else 0)
