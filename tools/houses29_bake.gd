extends SceneTree
# Convert the modeler's interleaved streams into native Godot mesh assets.
# No artist tools or converters are required when playing an exported game.
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:
		quit(2)
		return
	var fp=FileAccess.open(args[0],FileAccess.READ)
	var count=fp.get_32()
	var triangles=0
	for model in count:
		var name=fp.get_pascal_string()
		var mesh=ArrayMesh.new()
		mesh.resource_name=name
		var surfaces=fp.get_32()
		for s in surfaces:
			var material=fp.get_pascal_string()
			var n=fp.get_32()
			var ids=fp.get_32()
			var source=unpack(fp,n,TYPE_PACKED_VECTOR3_ARRAY,12)
			var normals=unpack(fp,n,TYPE_PACKED_VECTOR3_ARRAY,12)
			var uv=unpack(fp,n,TYPE_PACKED_VECTOR2_ARRAY,8)
			var tint=unpack(fp,n,TYPE_PACKED_COLOR_ARRAY,16)
			var idx=fp.get_buffer(4*ids).to_int32_array()
			var data=[]
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX]=source
			data[Mesh.ARRAY_NORMAL]=normals
			data[Mesh.ARRAY_TEX_UV]=uv
			data[Mesh.ARRAY_COLOR]=tint
			data[Mesh.ARRAY_INDEX]=idx
			var st=SurfaceTool.new()
			st.create_from_arrays(data,Mesh.PRIMITIVE_TRIANGLES)
			st.generate_tangents()
			st.commit(mesh)
			mesh.surface_set_name(s,material)
			triangles+=ids/3
		var dest=args[1].path_join(name+".res")
		if ResourceSaver.save(mesh,dest,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Cannot bake "+dest)
			quit(1)
			return
	fp.close()
	print("COTTAGE_BAKE ",count," meshes, ",triangles," triangles")
	quit()


func unpack(fp,n,type,stride):
	var raw=PackedByteArray()
	raw.resize(8)
	raw.encode_u32(0,type)
	raw.encode_u32(4,n)
	raw.append_array(fp.get_buffer(n*stride))
	return bytes_to_var(raw)
