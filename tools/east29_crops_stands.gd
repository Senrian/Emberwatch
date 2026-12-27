extends SceneTree
# Orthographic canopy capture for the game renderer, with the same trees
# used at foot level. Keep a second climbing view and a true plan view for
# aircraft. No external images or GPU texture imports are needed at run time.
const DIR="res://assets/east29_fields/"
const TYPES=["pine","oak","beech","fir","dawnredwood","willow","bamboo","banyan","coconut0","coconut1","banana"]
const S=256
const SHADER="""shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;
uniform sampler2D base: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tone: source_color;
uniform int mode=0;
varying vec3 local;
varying vec3 normal_up;
void vertex(){
	local=VERTEX;
	normal_up=NORMAL;
}
void fragment(){
	vec3 color=COLOR.rgb;
	float alpha_value=1.;
	if(mode==1){
		color=vec3(.132,.085,.039)*(.74+.23*cos(UV.x*91.));
	}else if(mode==2){
		vec4 leaf=texture(base,UV);
		color=leaf.rgb*tone*COLOR.r*(.76+.33*smoothstep(.16,4.,length(local.xz)));
		alpha_value=leaf.a;
	}else if(mode==3 && COLOR.a>.61 && COLOR.a<.71){
		vec4 leaf=texture(base,UV);
		color*=leaf.rgb*vec3(2.7,1.98,2.4)*(.87+.29*smoothstep(.26,4.,local.y));
		alpha_value=leaf.a;
	}else if(COLOR.a<.147){
		color*=.81+.16*cos(UV.x*93.);
	}else{
		color*=.937+.24*smoothstep(.71,5.1,local.y);
	}
	float half_light=.871+.153*dot(normal_up,vec3(.53,.81,.27));
	float ambient=.723+.33*smoothstep(-1.,8.,local.y);
	ALBEDO=color*half_light*ambient;
	ALPHA=alpha_value;
	ALPHA_SCISSOR_THRESHOLD=.35;
}"""
var view=SubViewport.new()
var camera=Camera3D.new()
var model=MeshInstance3D.new()
var shader=Shader.new()
var total=0

func _initialize():
	call_deferred("run")

func _folder():return DIR
func _types():return TYPES
func _model(i):return load("res://assets/north/grove_%d.res"%i if i<4 else DIR+TYPES[i]+".res")
func _prepare(mat,mesh,i,j):
	if i<4:
		mat.set_shader_parameter("mode",1 if j==0 else 2)
		mat.set_shader_parameter("tone",Color(["65855b","8ea660","adba57","5d8569"][i]))
		if j==1:mat.set_shader_parameter("base",mesh.surface_get_material(j).albedo_texture)

func run():
	view.size=Vector2i(S,S)
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.mesh_lod_threshold=.002
	view.own_world_3d=true
	root.add_child(view)
	view.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.far=91.
	camera.current=true
	view.add_child(model)
	shader.code=SHADER
	var path=_folder()+"silhouettes."
	var names=_types()
	var out=FileAccess.open(path+"staging",FileAccess.WRITE)
	out.store_32(S)
	out.store_32(names.size())
	for i in names.size():
		var mesh=_model(i)
		model.mesh=mesh
		var bounds:AABB=mesh.get_aabb()
		var span=maxf(bounds.end.y+.616,2.15*maxf(absf(bounds.position.x),absf(bounds.end.x)))
		span=maxf(span,2.15*maxf(absf(bounds.position.z),absf(bounds.end.z)))
		span=ceilf(span+.43)
		out.store_float(span)
		print(names[i]," ",span," ",bounds)
		for j in mesh.get_surface_count():
			var mat=ShaderMaterial.new()
			mat.shader=shader
			_prepare(mat,mesh,i,j)
			model.set_surface_override_material(j,mat)
		for k in 3:
			var tilt=deg_to_rad([.0,42.,89.97][k])
			var at=Vector3.UP*(span*.477)
			var eye=at+Vector3(.0,sin(tilt),cos(tilt))*43.
			camera.size=span
			camera.look_at_from_position(eye,at,Vector3.UP)
			for frame in 3:await process_frame
			await RenderingServer.frame_post_draw
			var image=view.get_texture().get_image()
			image.convert(Image.FORMAT_RGBA8)
			image.fix_alpha_edges()
			image.generate_mipmaps()
			var raw=image.get_data()
			var deflated=raw.compress(FileAccess.COMPRESSION_ZSTD)
			out.store_32(raw.size())
			out.store_32(deflated.size())
			out.store_buffer(deflated)
			total+=deflated.size()
	out.close()
	var err=DirAccess.rename_absolute(path+"staging",path+"land")
	if err!=OK:
		push_error("Could not replace atlas %s (%d)"%[path,err])
		quit(1)
		return
	print("Impostor silhouettes ",total/1048576.," MiB")
	quit()
