extends SceneTree

# Single-channel mask for all the small type in the street. Use a native
# resource to keep the install free of atlas import settings or font files.
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:
		quit(2)
		return
	var input=FileAccess.open(args[0],FileAccess.READ)
	var w=input.get_32()
	var h=input.get_32()
	var bytes=input.get_buffer(w*h)
	input.close()
	var ink=Image.create_from_data(w,h,false,Image.FORMAT_R8,bytes)
	if ink==null or ink.generate_mipmaps()!=OK:
		push_error("Failed to prepare lettering")
		quit(1)
		return
	var error=ResourceSaver.save(ink,args[1],ResourceSaver.FLAG_COMPRESS)
	print("LETTERPRESS ",w," x ",h,", ",ink.get_mipmap_count()," mip levels, ",error)
	quit(int(error!=OK))
