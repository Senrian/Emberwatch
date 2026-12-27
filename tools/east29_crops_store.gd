extends "res://tools/east29_crops_yield_check.gd"
# Rebuild the optional field index using the same emitters as a new world.
# Store exact floating-point transforms in Godot's 3x4 instance layout.
const Store=preload("res://scripts/east29_crops_index.gd")

class Recorder extends "res://scripts/east29_fields.gd":
	var packer
	var buffers=[]
	var mirrors=[]
	var missing=0
	func reflected_tree(p:Vector3,size:Vector3,kind:String):
		mirrors.append([p,size,kind])

	func tea_rows(plan,items,pigments):
		center=plan.center
		groups[farms.distant_tea]=[items,pigments,567.,false,[]]
		emit("TeaRows")

	func emit(label:String):
		if not packer:
			super(label)
			return
		for mesh in groups:
			var row=groups[mesh]
			var code=packer.meshes.find(mesh)
			if code<0:
				printerr("Unregistered plot mesh ",mesh.resource_path," ",label)
				missing+=1
				continue
			var data=PackedFloat32Array()
			data.resize(row[0].size()*16)
			for i in row[0].size():
				var tr:Transform3D=row[0][i]
				var dye:Color=row[1][i]
				var k=i*16
				data[k]=tr.basis.x.x
				data[k+1]=tr.basis.y.x
				data[k+2]=tr.basis.z.x
				data[k+3]=tr.origin.x
				data[k+4]=tr.basis.x.y
				data[k+5]=tr.basis.y.y
				data[k+6]=tr.basis.z.y
				data[k+7]=tr.origin.y
				data[k+8]=tr.basis.x.z
				data[k+9]=tr.basis.y.z
				data[k+10]=tr.basis.z.z
				data[k+11]=tr.origin.z
				data[k+12]=dye.r
				data[k+13]=dye.g
				data[k+14]=dye.b
				data[k+15]=dye.a
			for link in row[4]:
				link[0]=buffers.size()
				if link[3]!=null:link[3]=link[3][1]
			buffers.append([code,center,row[2],row[3],data,label,row[1]])
		groups.clear()

	func capture(row):
		mirrors=[]
		buffers=[]
		blockers={}
		water.clumps={}
		sow(row)
		var plan={} if row[0] else row[1]
		var links=plan.get("targets")
		if links!=null and water.clumps.is_empty():
			var lookup={}
			var dyes={}
			for slot in links:
				var ids=PackedInt32Array()
				for link in links[slot]:
					assert(link[3]==null and link[1]<=65535)
					var group=link[0]
					if not dyes.has(group):dyes[group]=PackedColorArray(buffers[group][6])
					ids.append((group<<16)|link[1])
				lookup[slot]=ids
			links=[lookup,dyes]
		for batch in buffers:batch.pop_back()
		return [buffers,plan.get("points",[]),plan.get("produce"),links,water.clumps,blockers,mirrors]

func run():
	var w=Village.new()
	root.add_child(w)
	w.setup()
	var g=Recorder.new(w)
	var stage=nursery(w,g)
	g.packer=Store.new()
	g.packer.catalogue(g)
	var path=ProjectSettings.globalize_path(Store.FILE)
	var temp=path+".staging"
	var out=FileAccess.open(temp,FileAccess.WRITE)
	out.store_32(Store.MAGIC)
	out.store_64(0)
	var catalog={}
	var used=0
	var draws=0
	var seeds=0
	for row in g.requests:
		var id=g.packer.key(row)
		var fingerprint=g.packer.verify_land(g,row)
		var page=g.capture(row)
		for block in page[0]:
			draws+=1
			seeds+=block[4].size()/16
		var raw=var_to_bytes(page)
		var packed=raw.compress(FileAccess.COMPRESSION_ZSTD)
		if catalog.has(id):
			verify(catalog[id][0]==fingerprint,"duplicate farm location")
			continue
		used+=raw.size()
		catalog[id]=[fingerprint,out.get_position(),packed.size(),raw.size()]
		out.store_buffer(packed)
	var tail=out.get_position()
	out.store_var(catalog)
	out.seek(4)
	out.store_64(tail)
	out.close()
	verify(g.missing==0 and used>100000,"complete archive")
	if not failed:
		var status=DirAccess.rename_absolute(temp,path)
		verify(status==OK,"replace archive")
	print("Index ",catalog.size()," entries, ",draws," batches, ",seeds," placements. Bytes raw ",used,", compressed ",tail)
	stage[1].stop()
	stage[0].stop()
	dispose_host(stage[6])
	g.stop()
	w.free()
	quit(1 if failed else 0)
