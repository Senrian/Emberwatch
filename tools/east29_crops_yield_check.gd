extends "res://tools/east29_crops_planting_check.gd"
# Time each request and verify that every collectible slot preserves
# its position, type and original dye after picking and restoring it.
var profile={}
var reference={}
var counts={}

func specimen(plan):
	var links=[]
	for slot in plan.get("targets",{}):
		var pigments=[]
		for link in Crops.crop_links(plan,slot):
			pigments.append(link[2])
		links.append([slot,pigments])
	return [plan.kind,plan.id,plan.points.size(),hash([plan.points,plan.get("produce",[])]),hash(links)]

func inspect_plan(fields,plan):
	var keys=plan.get("targets",{}).keys()
	var sign=specimen(plan)
	reference[plan.id]=sign
	for index in keys:
		verify(fields.harvest(plan,index,true),"harvest "+str(plan.id))
		verify(fields.harvested(plan,index),"picked "+str(plan.id))
		verify(fields.harvest(plan,index,false),"restore "+str(plan.id))
	verify(sign==specimen(plan),"same crop after restoration")

func record(row,usec,total):
	var kind=row[1] if row[0] else row[1].kind
	if row[0]:kind="bank_"+kind
	if not profile.has(kind):profile[kind]=[]
	var location=row[2][0] if row[0] else row[1].frame.origin
	var size=row[2][0].distance_to(row[2][-1]) if row[0] else row[1].size
	profile[kind].append([usec,total,location,size])

func report():
	var peak=0
	var cost=0
	var large=0
	for kind in profile:
		var group=profile[kind]
		group.sort_custom(func(a,b):return a[0]>b[0])
		var total=0
		for entry in group:
			total+=entry[0]
			if entry[0]>2500:large+=1
		var worst=group[0]
		peak=maxi(peak,worst[0])
		cost+=total
		print(kind," ",group.size()," cost ",total*.001," ms, worst ",worst[0]," us, ",worst[1]," items at ",worst[2]," extent ",worst[3])
	print("Total ",cost*.001," ms. Worst ",peak," us. Over 2.5ms ",large)

func sample(fields):
	var prepared=fields.requests.duplicate()
	if "indexed" in OS.get_cmdline_user_args():
		fields.schedule()
		prepared.reverse()
	else:fields.requests.clear()
	for row in prepared:
		var count=fields.instances
		var t=Time.get_ticks_usec()
		fields.sow(row)
		record(row,Time.get_ticks_usec()-t,fields.instances-count)
		if not row[0]:inspect_plan(fields,row[1])
	fields.water.seal(fields)
	if fields.records:
		print("Indexed ",fields.records.hits," jobs, ",fields.records.misses," survey mismatches. Worst ",fields.records.peak_usec," us ",fields.records.peak_label)

func nursery(w,fields):
	var props=Property.new(w)
	var city=preload("res://scripts/east29_streets.gd").new(w,props,fields)
	for i in 4:city.build(i)
	city.finish()
	var county=County.new(w,props,fields)
	var host=neighbourhood(w,fields,props,city,county)
	var garden=Planting.new(w,county,props,fields)
	print("Survey ",fields.plots.size()," plots, ",fields.requests.size()," jobs.")
	return [county,host.canopy,props,city,host.lane,garden,host]

func run():
	var w=Village.new()
	root.add_child(w)
	w.setup()
	var fields=Crops.new(w)
	var stage=nursery(w,fields)
	sample(fields)
	report()
	for pair in OS.get_cmdline_user_args():
		if pair.begins_with("save_reference="):
			var f=FileAccess.open(pair.get_slice("=",1),FileAccess.WRITE)
			f.store_var(reference)
			f.close()
		if pair.begins_with("verify_reference="):
			var f=FileAccess.open(pair.get_slice("=",1),FileAccess.READ)
			var old=f.get_var()
			f.close()
			verify(reference.size()==old.size(),"same number of plots")
			for key in old:
				verify(old[key]==reference.get(key),"same id, slot, dye and position "+str(key))
	print("checks ",passed," ok, ",failed," failed")
	stage[1].stop()
	stage[0].stop()
	dispose_host(stage[6])
	fields.stop()
	w.free()
	quit(1 if failed else 0)
