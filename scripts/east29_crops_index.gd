extends RefCounted
# A plot is a small, independently compressed record. Only the catalogue
# is read at startup. No scene nodes, runtime mesh IDs or save IDs are
# serialized. An edited location falls back to its procedural recipe.
const FILE="res://assets/east29_fields/plots.land"
const MAGIC=0x31544C50
const WET=["rice","seedling","water","lotus"]
const PLAN=preload("res://scripts/east29_plan.gd")
var archive:FileAccess
var lookup={}
var meshes=[]
var hits=0
var misses=0
var peak_usec=0
var peak_label=""
var details=preload("res://scripts/east29_stream.gd").new()
var refresh=false

func catalogue(g):
	meshes=[g.water.sheet,g.water.berm,g.plants.grass,g.plants.verge,g.plants.horizon,g.plants.reef,
		g.farms.tea,g.farms.distant_tea]
	for models in [g.water.rice,g.water.lily,g.water.margins.mesh,g.plants.canopy,g.plants.shells]:
		meshes.append_array(models)
	for key in ["pakchoi","scallion","tomato","melon"]:meshes.append(g.farms.herbs[key])
	for key in ["coconut","coast_palm","banana","bamboo","banyan","willow","cedar","mandarin","camphor"]:
		meshes.append(g.plants.trees.get(key))
	meshes.append_array([g.farms.shed,g.farms.greenhouse])

func open(g):
	if not g.plants.horizon or not g.plants.grass:return
	if not FileAccess.file_exists(FILE):return
	archive=FileAccess.open(FILE,FileAccess.READ)
	if not archive or archive.get_32()!=MAGIC:return
	archive.seek(archive.get_64())
	var index=archive.get_var()
	if not index is Dictionary:return
	catalogue(g)
	lookup=index

func key(row):
	if row[0]:return hash(row)
	var plan=row[1]
	return hash([plan.kind,plan.frame,plan.size,plan.opt,plan.get("town",-1)])

func verify_land(g,row)->int:
	var area:Rect2
	if row[0]:
		area=Rect2(Vector2(row[2][0].x,row[2][0].z),Vector2.ZERO)
		for p in row[2]:area=area.expand(Vector2(p.x,p.z))
		area=area.grow(row[3]+5.)
	else:
		var plan=row[1]
		var half=(plan.frame.basis.x.abs()*plan.size.x+plan.frame.basis.z.abs()*plan.size.y)*.5
		area=Rect2(Vector2(plan.center.x-half.x,plan.center.z-half.z),Vector2(half.x,half.z)*2.).grow(5.)
	# Match every surveyed sample and road cut in the affected footprint,
	# and the actual walkways, doors and furnishings that clear a crop.
	var east=g.w.land.east
	var start=Vector2i(((area.position-PLAN.ORIGIN)/PLAN.CELL).floor())
	var end=Vector2i(((area.end-PLAN.ORIGIN)/PLAN.CELL).ceil())
	var parts=PackedInt32Array()
	for z in range(start.y,end.y+1):
		var left=z*PLAN.COLS+start.x
		var right=z*PLAN.COLS+end.x+1
		parts.append(hash(east.data.slice(left,right)))
		parts.append(hash(east.track.slice(left,right)))
	var a=Vector2i((area.position/g.HASH_CELL).floor())
	var b=Vector2i((area.end/g.HASH_CELL).floor())
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			parts.append(hash(g.margins.get(Vector2i(x,z),[])))
	return hash(parts)

func batch(g,row,plan)->MultiMesh:
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=meshes[row[0]]
	mm.use_custom_data=true
	mm.instance_count=row[4].size()/16
	mm.buffer=row[4]
	var node=MultiMeshInstance3D.new()
	node.position=row[1]
	node.multimesh=mm
	if row[5]=="TeaRows":
		node.name="TeaRows_%d"%plan.id
		node.visibility_range_begin=33.
		node.visibility_range_end_margin=2.
		node.lod_bias=.61 if g.fast else .88
	else:
		node.name="%s_%d"%[row[5],g.tiles]
		node.extra_cull_margin=2.63
		node.visibility_range_end_margin=clampf(row[2]*.089,1.8,27.)
		node.lod_bias=.49 if g.fast else .81
	node.visibility_range_end=row[2]
	if not row[3]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.root.add_child(node)
	g.tiles+=1
	g.instances+=mm.instance_count
	return mm

func decorate(g,p:Vector3,immediate:float):
	if details.accepted==details.completed:return
	details.focus(Vector2(p.x,p.z),refresh or immediate>=.0)
	refresh=false
	details.step(func(record):batch(g,record,{});record.clear(),310,minf(immediate,22.))

func load_plot(g,row)->bool:
	if lookup.is_empty():return false
	var start=Time.get_ticks_usec()
	var id=key(row)
	if not lookup.has(id):return false
	var data=lookup[id]
	if data[0]!=verify_land(g,row):
		misses+=1
		return false
	archive.seek(data[1])
	var raw=archive.get_buffer(data[2]).decompress(data[3],FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=data[3]:return false
	var page=bytes_to_var(raw)
	if not page is Array or page.size()!=7:return false
	var plan={} if row[0] else row[1]
	var batches=[]
	for record in page[0]:
		# Pickable blossoms and the bank are ready on the first frame.
		# Only the decorative leaf carpet is streamed by its own footprint.
		if record[5]=="Lotus":
			var at=Vector2(record[1].x,record[1].z)
			details.add(record,at,at,187.)
			batches.append(null)
			refresh=true
		else:batches.append(batch(g,record,plan))
	for key in page[5]:
		if not g.blockers.has(key):g.blockers[key]=[]
		g.blockers[key].append_array(page[5][key])
		if absi(g.active_cell.x-key.x)<=2 and absi(g.active_cell.y-key.y)<=2:
			g.active_cell=Vector2i(912127,-991387)
		if g.live.has(key):
			g.live[key].queue_free()
			g.live.erase(key)
	for tree in page[6]:g.reflected_tree(tree[0],tree[1],tree[2])
	if not row[0]:
		plan.points=page[1]
		if page[2]!=null:plan["produce"]=page[2]
		if plan.kind in WET:
			g.water.register_surface(g,plan)
			g.water.register_birds(g,plan)
			if plan.opt.get("bund",true) and g.water.margins.profile(plan)>0:g.water.margins.ponds+=1
		if plan.kind in ["greenhouse","shed"]:g.farms.structure(g,plan)
		var clumps=g.water.clumps
		var offsets={}
		for key in page[4]:
			if not clumps.has(key):clumps[key]=[[],[]]
			var list=clumps[key]
			offsets[key]=list[0].size()
			list[0].append_array(page[4][key][0])
			list[1].append_array(page[4][key][1])
		if not page[4].is_empty():g.water.anchor=Vector3.INF
		if page[3] is Array:
			plan["targets"]=page[3][0]
			plan["crops"]=batches
			plan["dye"]=page[3][1]
			plan["picked"]={}
		elif page[3]!=null:
			plan["targets"]=page[3]
			plan["picked"]={}
			for index in plan.targets:
				for link in plan.targets[index]:
					link[0]=batches[link[0]]
					if link[3]!=null:
						var tile=g.cell(plan.points[index])
						link[3]=[clumps[tile][1],offsets[tile]+link[3]]
	hits+=1
	var duration=Time.get_ticks_usec()-start
	if duration>peak_usec:
		peak_usec=duration
		peak_label=row[1] if row[0] else plan.kind
	return true
