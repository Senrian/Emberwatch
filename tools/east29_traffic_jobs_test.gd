extends SceneTree
const Runtime=preload("res://tools/east29_traffic_runtime_test.gd")
const Traffic=preload("res://scripts/east29_traffic.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Job=Flow.Job
var world=Runtime.Mock.new()
var traffic
var checks=0
var errors=0
var by_job={}

func _initialize():run.call_deferred()

func check(valid,label):
	checks+=1
	if valid:return
	errors+=1
	if errors<=12:print("FAIL ",label)

func census(fleet,title):
	var found={}
	for v in fleet:
		if not by_job.has(v.job):by_job[v.job]=v
		var key=Job.NAMES[v.job] if v.job else ("班车" if v.kind==Flow.BUS else "普通车")
		if not found.has(key):found[key]=0
		found[key]+=1
		check(v.kind!=Flow.BUS or v.job==0,"coach unchanged")
		check(v.kind!=Flow.PATROL or v.job==0,"police unchanged")
		check(v.job not in Job.VAN or v.kind==Flow.SEDAN,"van class")
		check(v.job not in Job.CART or v.kind==Flow.TRIKE,"cart class")
		check(v.job not in [Job.SCHOOL,Job.SPRINKLER] or (not v.corridor and not v.path.express and v.limit<8.4),"residential only")
	print(title," ",found)

func run():
	root.add_child(world)
	traffic=Traffic.new(world)
	traffic._network()
	traffic._country()
	census(traffic.flow.fleet,"urban")
	var codes=traffic.country.resource.get_meta("lines",PackedInt32Array([101,102,103,104]))
	for line in codes:census(traffic.country.service(line).fleet,str(line))
	for j in Job.NAMES.size():check(by_job.has(j),"population "+Job.NAMES[j])
	traffic._scene()
	var view=traffic.view
	# A real near rig needs crew. Resolve the asynchronous request once here
	# to ensure this covers both passenger seats and the mounted helmets.
	for key in view.pending.keys():view._bundle(key,true)
	if view.crew_pending:
		view.crew_pack=ResourceLoader.load_threaded_get(view.ASSETS+"crew.res")
		view.crew_pending=false
	var used={}
	var populations=[traffic.flow.fleet]
	for line in codes:populations.append(traffic.country.service(line).fleet)
	for group in populations:
		for vehicle in group:exercise(view,vehicle,used)
	print(checks," checks, ",errors," errors")
	traffic.stop()
	world.free()
	traffic=null
	quit(1 if errors else 0)

func exercise(view,v,used):
	var name=Job.NAMES[v.job]
	var at=Vector3(v.p.x,v.elevation,v.p.y)
	view.rig_budget=5
	view._show(v,at+Vector3.RIGHT*133.,null,false)
	check(view.rigs.has(v.serial),name+" far model")
	var rig=view.rigs[v.serial]
	check(rig.kind==v.kind and rig.job==v.job,name+" correct assignment")
	check(rig.far.visible,name+" visible from road")
	check(not rig.detail or not rig.detail.visible,name+" cull interior")
	if used.has(rig.pool):check(rig==used[rig.pool],name+" reuse")
	used[rig.pool]=rig
	view._show(v,at+Vector3.RIGHT*11.,null,false)
	check(not rig.far.visible and rig.detail.visible,name+" fine detail")
	check(not rig.crew.is_empty(),name+" staffed")
	check(rig.tires.size()==([4,4,2,3,4][v.kind]),name+" wheels")
	if v.job in Job.VAN:
		check(rig.crew[0].position.z<-.76 and rig.wheel.position.z<-1.71,name+" cab-forward wheel")
		check(rig.wiper.size()==2,name+" all-weather")
		check(rig.windows[0].mesh.get_aabb().size.z>1.,name+" glazing")
	if v.job in Job.CART or v.job in [Job.CAB,Job.SCHOOL,Job.COMMUTER,Job.FLOWERS,Job.COLD]:
		check(not rig.equipment.is_empty(),name+" load type")
		check(rig.detail.has_node(rig.equipment),name+" near load")
		check(rig.far.has_node(rig.equipment+"_low"),name+" far load")
	if v.job==Job.SCHOOL:check(rig.crew.size()==2 and rig.plate[0].text.ends_with("学"),"instructor")
	if v.job==Job.CAB:check(rig.meter.visible!=rig.crew[1].visible,"meter")
	v.speed=3.
	v.brake=false
	v.turn=.0
	view._show(v,at+Vector3.RIGHT*12.,null,false)
	check(rig.proxy and rig.proxy.get_meta("vehicle")==v.serial,name+" pooled proxy")
	check(rig.proxy.collision_layer==1,name+" active barrier")
	if v.job==Job.SPRINKLER:
		check(rig.spray.visible,"spray when ready")
		for j in 5:
			view.wet=.72 if j==0 else .0
			view.night=.77 if j==1 else .0
			v.brake=j==2
			v.turn=.21 if j==3 else .0
			view._show(v,at+Vector3.RIGHT*(6. if j==4 else 14.),null,false)
			check(not rig.spray.visible,"stop spray "+str(j))
	if v.job and by_job[v.job]==v:
		var bounds=rig.shell.mesh.get_aabb()
		if not rig.equipment.is_empty():bounds=bounds.merge(rig.detail.get_node(rig.equipment).mesh.get_aabb())
		check(bounds.position.x>-v.width-.207 and bounds.end.x<v.width+.207,"vehicle width "+name)
		check(bounds.position.z>-v.half-.108 and bounds.end.z<v.half+.108,"vehicle length "+name)
		print(v.serial," ",name," size ",bounds.size," m at ",v.p)
	view._retire(v.serial)
	check(not rig.root.visible and rig.proxy.collision_layer==0,name+" return to pool")
