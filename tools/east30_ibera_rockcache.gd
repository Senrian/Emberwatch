extends SceneTree
# Convert source arrays to ordinary Godot meshes for background loads.
# Collision is a separate 8 m grid so entering the harbour never builds
# the entire triangle hierarchy on a single frame.
const DIR="res://assets/east30_ibera/"
const SIDE=8.
var cells={}

func _save(resource:Resource,path:String)->int:
	var staging=path.trim_suffix(".res")+"_staging.res"
	var status=ResourceSaver.save(resource,staging,ResourceSaver.FLAG_COMPRESS)
	if status!=OK:return status
	return DirAccess.rename_absolute(staging,path)

func _initialize():
	var f=FileAccess.open(DIR+"caverns.land",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="CAVE" or f.get_32()!=1:
		push_error("Run east30_ibera_cavern.py first")
		quit(1)
		return
	var total=f.get_32()
	var points=PackedVector3Array()
	for i in total:
		var anchor=Vector3(f.get_float(),f.get_float(),f.get_float())
		points.append(anchor)
		for j in 3:
			var n=f.get_32()
			var m=f.get_32()
			var length=f.get_32()
			var data=f.get_buffer(length).decompress(32*n+4*m,FileAccess.COMPRESSION_DEFLATE)
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=data.slice(0,12*n).to_vector3_array()
			arrays[Mesh.ARRAY_NORMAL]=data.slice(12*n,24*n).to_vector3_array()
			arrays[Mesh.ARRAY_TEX_UV]=data.slice(24*n,32*n).to_vector2_array()
			arrays[Mesh.ARRAY_INDEX]=data.slice(32*n).to_int32_array()
			var mesh=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var path=DIR+"karst_%d_%d.res"%[i,j]
			var status=_save(mesh,path)
			print(path," ",status)
			if status!=OK:
				quit(status)
				return
			if j==1:_shell(arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_INDEX],anchor)
	f.close()
	var archive=Resource.new()
	var packed={}
	for key in cells:
		var faces=cells[key].to_byte_array()
		packed[key]=[faces.size(),faces.compress(FileAccess.COMPRESSION_ZSTD)]
	archive.set_meta("anchors",points)
	archive.set_meta("cells",packed)
	var status=_save(archive,DIR+"karst.res")
	print(cells.size()," collision patches ",status)
	quit(status)

func _shell(v:PackedVector3Array,indices:PackedInt32Array,anchor:Vector3):
	for j in range(0,indices.size(),3):
		var a=v[indices[j]]+anchor
		var b=v[indices[j+1]]+anchor
		var c=v[indices[j+2]]+anchor
		var center=(a+b+c)/3.
		var key=Vector2i(floori(center.x/SIDE),floori(center.z/SIDE))
		var offset=Vector3(key.x*SIDE,.0,key.y*SIDE)
		if not cells.has(key):cells[key]=PackedVector3Array()
		cells[key].append(a-offset)
		cells[key].append(b-offset)
		cells[key].append(c-offset)
