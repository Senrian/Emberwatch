extends RefCounted
# CPU-side audit of garden data, independent of renderer or display.
# We count unique resource buffers, including all LOD indices. "Submitted"
# assumes 360-degree visibility and one pass. It is not a frame-time test.
const MIB=1048576.
const DIR="res://assets/garden29/"
var known={}
var counted={}
var built={}
var draws=[]
var materials={}
var geometry=0
var transforms=0
var hulls=0
var snapshots={}
var surfaces=0

func run(w,plots:Dictionary):
	for shelf in [w.trees.meshes,w.trees.crowns,w.trees.detail.kit.meshes]:
		for mesh in shelf:
			if mesh:known[mesh.get_rid()]=true
	for node in w.root.find_children("*","GeometryInstance3D",true,false):record(node,w.trees.transforms.get(node,[]))
	for node in w.root.find_children("*","CollisionShape3D",true,false):
		if node.shape is ConcavePolygonShape3D:
			var rid=node.shape.get_rid()
			if built.has(rid):continue
			built[rid]=true
			hulls+=node.shape.get_faces().size()*12
	# Some baked geometry is retained as an unmodified source resource
	# alongside a material-bearing instance. Count both when present.
	for name in DirAccess.get_files_at(DIR):
		if name.ends_with(".res") and ResourceLoader.has_cached(DIR+name):
			var resource=load(DIR+name)
			if resource is ArrayMesh:measure(resource)
	print("Remaining buffers (MiB): geometry %.2f, transforms %.2f, contact faces %.2f, mesh resources %d, materials %d" % [geometry/MIB,transforms/MIB,hulls/MIB,counted.size(),materials.size()])
	print("Excludes shared environment textures and engine allocator, pipeline, node and physics overhead.")
	for id in plots:
		var row=plots[id]
		var survey=row[0]
		var tr=row[1]
		probe(w,str(id),tr.origin)
		probe(w,str(id)+" ext",tr*Vector3(survey[4].x,0.,survey[4].y))
	for row in [["lavender",2533.,581.],["swings",2510.,621.],["terrace",2468.,575.],["maples",2461.,-830.],["bath",-3656.,1036.],["moon",-1505.5,3656.9],["fir",3504.,-892.],["lake",632.,-2832.],["lotus",1120.,601.],["cliffs",2627.,1738.]]:
		probe(w,row[0],Vector3(row[1],.0,row[2]))
	var top=snapshots.keys()
	top.sort_custom(func(a,b):return snapshots[a].expected>snapshots[b].expected)
	print("Estimated largest 360-degree passes at 1080p, site / LOD faces / full-detail faces / surfaces")
	for label in top.slice(0,9):
		var r=snapshots[label]
		print("%s   %d / %d / %d"%[label,r.expected,r.bound,r.draws])
		if "--calls" in OS.get_cmdline_user_args():
			var keys=r.detail.keys()
			keys.sort_custom(func(a,b):return r.detail[a]>r.detail[b])
			print(keys.slice(0,5).map(func(k):return [k,r.detail[k]]))

func measure(mesh:ArrayMesh)->Array:
	var rid=mesh.get_rid()
	if counted.has(rid):return counted[rid]
	var detail=[]
	var arrays=mesh.get("_surfaces")
	if not arrays:return detail
	for row in arrays:
		var bytes=0
		for k in ["vertex_data","attribute_data","index_data","skin_data"]:
			if row.has(k):bytes+=row[k].size()
		if row.has("material"):materials[row.material]=true
		var maximum=int(row.get("index_count",row.vertex_count)/3)
		var cuts=[[.0,maximum]]
		if row.has("lods"):
			for j in range(0,row.lods.size(),2):
				var count=row.lods[j+1].size()
				bytes+=count
				cuts.append([row.lods[j],int(count/(6 if row.vertex_count<65536 else 12))])
		if not known.has(rid):geometry+=bytes
		detail.append(cuts)
	counted[rid]=detail
	return detail

func record(node,items:Array):
	var mesh
	var box=AABB()
	var count=1
	var scale=1.
	if node is MultiMeshInstance3D:
		var batch=node.multimesh
		mesh=batch.mesh
		count=batch.instance_count
		if not mesh is ArrayMesh:return
		transforms+=count*(48+(16 if batch.use_custom_data else 0)+(16 if batch.use_colors else 0))
		var source=mesh.get_aabb()
		scale=.0
		for j in count:
			var tr=node.global_transform*items[j]
			var item=tr*source
			box=item if j==0 else box.merge(item)
			scale=maxf(scale,tr.basis.get_scale().abs().length()/1.73205)
	elif node is MeshInstance3D:
		mesh=node.mesh
		if not mesh is ArrayMesh:return
		box=node.global_transform*mesh.get_aabb()
		scale=node.global_transform.basis.get_scale().abs().length()/1.73205
	else:return
	var cuts=measure(mesh)
	if node.material_override:materials[node.material_override]=true
	var stop=node.visibility_range_end
	if stop<1.:stop=10000.
	draws.append([box,count,cuts,scale*node.lod_bias,stop,mesh.resource_name if not mesh.resource_name.is_empty() else (mesh.resource_path.get_file() if not mesh.resource_path.is_empty() else str(cuts[0][0][1]))])

func probe(w,label:String,p:Vector3):
	p.y=w.height(p.x,p.z)+1.64
	var expected=0
	var bound=0
	var passes=0
	var detail={}
	for row in draws:
		var box:AABB=row[0]
		if p.distance_to(box.get_center())>row[4]:continue
		var d=p.distance_to(p.clamp(box.position,box.end))
		var pixel=1.45*d/(1080.*maxf(row[3],.01))
		for lod in row[2]:
			passes+=1
			var faces=lod[0][1]
			bound+=row[1]*faces
			for level in lod:
				if pixel>=level[0]:faces=level[1]
			expected+=row[1]*faces
			detail[row[5]]=detail.get(row[5],0)+row[1]*faces
	snapshots[label]={"expected":expected,"bound":bound,"draws":passes,"detail":detail}
