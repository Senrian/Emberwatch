extends "res://tools/east29_crops_yield_check.gd"
# Simulate jumping across the atlas with an already picked harvest in
# the save. Subscribe before loading and verify the callback is usable
# synchronously. The decorative lotus drifts may arrive in later frames.
var now
var callbacks={}
var early=0

func planted(plan):
	verify(plan.get("sown",false),"sown before signal")
	verify(not callbacks.has(plan.id),"single signal "+str(plan.id))
	callbacks[plan.id]=true
	if not plan.has("targets"):return
	var first=plan.targets.keys()[0]
	verify(now.harvest(plan,first),"harvest in signal")
	verify(now.harvested(plan,first),"restored pick applied")
	if plan.kind=="rice":
		var link=plan.targets[first][0]
		verify(link[3][0][link[3][1]].r>1.5,"detail changed on first frame")
	early+=1

func run():
	var w=Village.new()
	root.add_child(w)
	w.setup()
	now=Crops.new(w)
	var stage=nursery(w,now)
	var jobs=now.requests.duplicate()
	var total=jobs.size()
	var planted_before=now.instances
	var batches_before=now.tiles
	var expected=0
	var expected_draws=0
	now.planted.connect(planted)
	now.schedule()
	verify(now.visits==0 and now.requests.is_empty(),"dormant on start")
	verify(now.stream.accepted==total and not now.records.lookup.is_empty(),"all jobs indexed")
	# No urban core, market, pier or mountain can depend on the visit order.
	var rng=RandomNumberGenerator.new()
	rng.seed=812831
	for i in jobs.size():
		var j=rng.randi_range(i,jobs.size()-1)
		var swap=jobs[j]
		jobs[j]=jobs[i]
		jobs[i]=swap
	var peak=0
	var warmed=0
	for i in jobs.size():
		var row=jobs[i]
		var p=row[2][0] if row[0] else row[1].center
		w.player.position=p
		var start=Time.get_ticks_usec()
		now.load_near(p,1.)
		peak=maxi(peak,Time.get_ticks_usec()-start)
		if not row[0]:
			var plan=row[1]
			verify(callbacks.has(plan.id),"immediate "+str(plan.id))
			if plan.kind in ["rice","water","lotus","seedling"]:
				verify(now.pool_at(p).get("id",-1)==plan.id,"wet register "+str(plan.id))
			if plan.kind=="lotus":
				for j in 42:
					var queue=now.records.details
					if queue.cursor>=queue.backlog.size():break
					await process_frame
					now.records.decorate(now,p,-1.)
			inspect_plan(now,plan)
		if i%13==0:
			warmed+=1
			now.stop()
			verify(now.live.is_empty(),"collisions released")
			await process_frame
	now.restore_harvest()
	for plan in now.plots:
		verify(plan.get("picked",{}).is_empty(),"restored "+str(plan.id))
	verify(now.visits==total,"every plot built once")
	verify(callbacks.size()==now.plots.size(),"all callbacks")
	verify(now.records.details.completed==now.records.details.accepted,"complete foliage")
	for item in now.records.lookup.values():
		var file=now.records.archive
		file.seek(item[1])
		var page=bytes_to_var(file.get_buffer(item[2]).decompress(item[3],FileAccess.COMPRESSION_ZSTD))
		for block in page[0]:
			expected+=block[4].size()/16
			expected_draws+=1
	if now.records.misses==0 and now.records.hits==total:
		verify(now.instances-planted_before==expected,"instance count complete")
		verify(now.tiles-batches_before==expected_draws,"draw count complete")
	print("Runtime ",now.records.hits," cache hits of ",total,", ",now.records.misses," survey mismatches, ",callbacks.size()," signals, ",early," restored, ",warmed," departures.")
	print("Generated ",now.instances-planted_before," instances and ",now.tiles-batches_before," batches. Lotus ",now.records.details.completed,"/",now.records.details.accepted,". Peak per plot ",now.records.peak_usec," us, ",now.records.peak_label,". Local teleport peak ",peak," us.")
	print("checks ",passed," ok, ",failed," failed")
	stage[1].stop()
	stage[0].stop()
	dispose_host(stage[6])
	now.stop()
	w.free()
	quit(1 if failed else 0)
