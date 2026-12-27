extends SceneTree
# Reuse the imported mesh simplifier's own UV-preserving index buffers.
# Re-index only if prescribed landmarks change. No material or image is
# copied; the in-game meshes bind back to the shared project shaders.
const SOURCES={
	"boulder_01":[1,[.021]],
	"rock_moss_set_01":[2,[.047,.101]],
	"dead_tree_trunk":[2,[.022,.042,.081]],
	"fern_02":[1,[.079]],
	"sedge":[0,[.029,.113]]
}
func _initialize():
	for key in SOURCES:
		var scene=load("res://assets/north/"+key+".glb").instantiate()
		var source=scene.find_children("*","MeshInstance3D",true,false)[0].mesh
		var rows=source.get("_surfaces")
		var arrays=source.surface_get_arrays(0)
		var options=SOURCES[key]
		var start=options[0]
		var lods={}
		var row=rows[0]
		if row.vertex_count>=65536 or row.lods.size()<(start+options[1].size())*2:
			push_error("Source detail levels changed for "+key)
			scene.free()
			quit(1)
			return
		var counts=[]
		if start>0:arrays[Mesh.ARRAY_INDEX]=decode(row.lods[2*start-1])
		counts.append(arrays[Mesh.ARRAY_INDEX].size()/3)
		for i in options[1].size():
			var cut=decode(row.lods[2*(start+i)+1])
			lods[options[1][i]]=cut
			counts.append(cut.size()/3)
		var result=ArrayMesh.new()
		result.resource_name=key
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
		var status=ResourceSaver.save(result,"res://assets/garden29/edge_"+key+".res",ResourceSaver.FLAG_COMPRESS)
		print(key," ",status," ",counts)
		scene.free()
	quit()

func decode(bytes:PackedByteArray)->PackedInt32Array:
	var index=PackedInt32Array()
	for k in range(0,bytes.size(),2):index.append(bytes.decode_u16(k))
	return index
