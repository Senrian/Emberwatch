extends RefCounted
# Silt, shingle and rushes share models with working wetlands further
# downstream. Only tiles inside a short radius expand their transforms.
var frames={}
var pending=[]
var active={}
var stride=.0
var root
var models=[]
var anchor=Vector3.INF
var coarse=false
var total=0
var last=-1
# The rushes use the shared 93 m cover shader. Soil and shingle use a
# separate distance because they still form the outline across a lake.
const REACH=[223.,147.,93.,93.,93.,93.]

func _init(map,fields,parent):
	root=parent
	var source=fields.water.margins.mesh
	for id in [0,1,2,3,5,7]:models.append(source[id])
	var f=FileAccess.open(map.DIR+"streambanks.land",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="SEED" or f.get_32()!=1:return
	stride=f.get_32()
	var n=f.get_32()
	for i in n:
		var x=f.get_16()
		var z=f.get_16()
		if x>32767:x-=65536
		if z>32767:z-=65536
		var origin=Vector3((x+.5)*stride,f.get_float(),(z+.5)*stride)
		var counts=[]
		var count=0
		for j in models.size():
			var size=f.get_16()
			counts.append(size)
			count+=size
		var packed=f.get_buffer(f.get_32())
		frames[Vector2i(x,z)]=[origin,counts,count,packed]
		total+=count
	f.close()

func _activate(key):
	var item=frames[key]
	var slots=item[3].decompress(item[2]*64,FileAccess.COMPRESSION_DEFLATE).to_float32_array()
	if slots.size()!=item[2]*16:return
	var tile=Node3D.new()
	tile.position=item[0]
	root.add_child(tile)
	var start=0
	for i in models.size():
		var size=item[1][i]
		if size<=0:continue
		var end=start+size*16
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=models[i]
		mm.instance_count=size
		mm.buffer=slots.slice(start,end)
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		# MultiMesh range tests the centre of the entire draw. A river bend
		# can be 105 m from it, including the reeds beside the camera.
		var lo=Vector3(slots[start+3],slots[start+7],slots[start+11])
		var hi=lo
		for j in range(start+16,end,16):
			var at=Vector3(slots[j+3],slots[j+7],slots[j+11])
			lo=lo.min(at)
			hi=hi.max(at)
		node.visibility_range_end=REACH[i]+lo.distance_to(hi)*.5+7.
		node.visibility_range_end_margin=2.
		node.lod_bias=.346 if coarse else .489
		tile.add_child(node)
		if i<=1:node.set_instance_shader_parameter(&"bank_range",REACH[i])
		start=end
	active[key]=tile

func _distance(center:Vector3,p:Vector3):
	var d=(center-p).abs()
	d.x=maxf(.0,d.x-stride*.5)
	d.z=maxf(.0,d.z-stride*.5)
	d.y=maxf(.0,d.y-58.)
	return d.length_squared()

func step(p:Vector3,fast:bool):
	if frames.is_empty():return
	if coarse!=fast or anchor.distance_squared_to(p)>23.*23.:
		coarse=fast
		anchor=p
		pending.clear()
		var range_m=217. if fast else 289.
		for key in active.keys():
			if _distance(frames[key][0],p)>pow(range_m+63.,2.):
				active[key].queue_free()
				active.erase(key)
		var c=Vector2i(floori(p.x/stride),floori(p.z/stride))
		for x in range(c.x-3,c.x+4):
			for z in range(c.y-3,c.y+4):
				var key=Vector2i(x,z)
				if not frames.has(key) or active.has(key):continue
				var d=_distance(frames[key][0],p)
				if d<range_m*range_m:pending.append([d,key])
		pending.sort_custom(func(a,b):return a[0]>b[0])
	if pending.is_empty() or Engine.get_process_frames()==last:return
	last=Engine.get_process_frames()
	_activate(pending.pop_back()[1])

func stop():
	for tile in active.values():tile.queue_free()
	active.clear()
	pending.clear()
	anchor=Vector3.INF
	last=-1
