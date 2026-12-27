extends SceneTree
# Non-rendering profile. Use the project for GPU timings and screenshots.
const Traffic=preload("res://scripts/east29_traffic.gd")
const Test=preload("res://tools/east29_traffic_runtime_test.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var world=Test.Mock.new()
var traffic
var t=0
var resident

func _initialize():
	run.call_deferred()

func stamp(label):
	var now=Time.get_ticks_usec()
	print(label," ",(now-t)*.001," ms")
	t=now

func segment(label,at,speed,frames):
	world.player.position=at
	world.clock_s+=.016
	t=Time.get_ticks_usec()
	traffic.step(.016)
	stamp(label+" setup")
	var samples=PackedFloat32Array()
	var peak=0
	var worst=-1
	var tick=-1
	var report=("--spikes" in OS.get_cmdline_user_args())
	var records=0
	for i in frames:
		world.player.position+=speed/60.
		world.clock_s+=1./60.
		var start=Time.get_ticks_usec()
		traffic.step(1./60.)
		var delta=Time.get_ticks_usec()-start
		if i==314 and label=="west approach":
			print("ready before city ",traffic.approaching.fleet.size() if traffic.approaching else 0," local actors")
		if report and delta>=1300 and records<12:
			records+=1
			print("SPIKE ",label," ",i," ",delta," μs at ",world.player.position.x," rigs ",traffic.view.rigs.size()," repeaters ",traffic.view.repeaters!=null," paths ",traffic.approaching.paths.size() if traffic.approaching else -1," pending ",traffic.view.pending.keys())
		if delta>worst:
			worst=delta
			tick=i
		samples.append(delta)
		peak=maxi(peak,traffic.view.rigs.size())
	samples.sort()
	var total=Time.get_ticks_usec()-t
	print(label," ",frames," frames CPU μs p50 ",samples[frames/2]," p95 ",samples[floori(.95*frames)]," max ",samples[-1]," at ",tick," mean ",roundi(total/float(frames))," rigs ",peak)

func run():
	root.add_child(world)
	if "--resident" in OS.get_cmdline_user_args():resident=load(Traffic.Country.DATA)
	t=Time.get_ticks_usec()
	traffic=Traffic.new(world)
	stamp("open")
	if "--drive" in OS.get_cmdline_user_args():
		segment("west approach",Vector3(5742.,2.64,1440.),Vector3.RIGHT*64.,861)
	else:
		traffic._scene()
		stamp("model queue")
		traffic._network()
		stamp("urban network")
	var cached=[]
	if "--detail" in OS.get_cmdline_user_args():
		for id in ["bus","sedan","rider","trike","van","station","halt","crew","corridors"]:
			cached.append(load("res://assets/east29_traffic/"+id+".res"))
			stamp(id+" resources")
	segment("park",Vector3(6748.,2.692,1140.4),Vector3.ZERO,241)
	if "--detail" in OS.get_cmdline_user_args():
		var at=world.player.position
		for mode in 3:
			t=Time.get_ticks_usec()
			for i in 311:
				world.clock_s+=1./60.
				if mode!=1:traffic.flow.update(1./60.,world.clock_s,Vector2(at.x,at.z))
				if mode!=0:traffic.view.step(1./60.,traffic.flow,traffic.cars,null,false)
			print(["simulation","view","both"][mode]," μs ",(Time.get_ticks_usec()-t)/311.)
	segment("boulevard",Vector3(6685.,2.682,1158.),Vector3.RIGHT*32.,1240)
	segment("island",Vector3(6928.,2.674,4880.),Vector3.RIGHT*15.,346)
	segment("bridge",Vector3(7745.,2.686,1440.),Vector3.RIGHT*24.,901)
	traffic.stop()
	if traffic.view.crew_pending:ResourceLoader.load_threaded_get(traffic.view.ASSETS+"crew.res")
	for key in traffic.view.pending:ResourceLoader.load_threaded_get(traffic.view.pending[key])
	world.free()
	traffic=null
	quit()
