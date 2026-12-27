extends RefCounted
var wood=[]

func _init(g):
	var material=ShaderMaterial.new()
	material.shader=preload("res://scripts/garden29_woodfall.gdshader")
	material.set_shader_parameter("bark",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
	material.set_shader_parameter("seam",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
	material.set_shader_parameter("grass",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	material.set_shader_parameter("snow",preload("res://assets/north/snow_02_Diffuse.jpg"))
	material.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
	g.wood.climates.append(material)
	for source in [preload("res://assets/garden29/alderfall.res"),preload("res://assets/garden29/pinesnag.res")]:
		var mesh=source.duplicate()
		mesh.surface_set_material(0,material)
		wood.append(mesh)

# Keep both ends down, especially where a high contour meets a river bar.
# The trunk is less than a step high. Only bare, off-route locations qualify.
func place(g,p:Vector3,heading:float,size:float,pine:bool,dye:Color,water:bool=false)->bool:
	var axis=Vector3.RIGHT.rotated(Vector3.UP,heading)
	var length=(1.14 if pine else 1.58)*size
	var foot=g._surface(p)
	var a=g._surface(p-axis*length)
	var b=g._surface(p+axis*length)
	if absf((a.y+b.y)*.5-foot.y)>.112 or absf(a.y-b.y)>.92:return false
	if absf(foot.z)+absf(foot.x)>.834:return false
	for i in [-1.,.0,1.]:
		var point=p+axis*(i*length)
		if water:
			var stream=g.w.land.stream_sample(point.x,point.z)
			if stream.z<4.62 or stream.x<-.46:return false
			if g.clearance.blocked(Vector2(point.x,point.z),.47):return false
		elif not g._open(point,.53):return false
	var tilt=axis*(b.y-a.y)/maxf(.16,length*2.)
	p.y=minf(foot.y,(a.y+b.y)*.5)-.014
	g._put(wood[1 if pine else 0],p,heading,size,minf(1.,size),146.,true,tilt,dye)
	return true