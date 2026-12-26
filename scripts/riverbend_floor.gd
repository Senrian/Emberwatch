extends RefCounted
# Buttress roots follow the same two triangles as the understory. The
# individual sweeps start inside the existing trunk before forking.
var st=SurfaceTool.new()
var rng=RandomNumberGenerator.new()

func _ring(previous:int,sides:int,center:Vector3,side:Vector3,other:Vector3,along:Vector3,tilt:float,uv_y:float,vary:float,kind:float,first:bool):
	for i in sides+1:
		var phase=TAU*i/sides
		var l=cos(phase)
		var r=sin(phase)
		var ripple=1.+vary*(sin(phase*3.+center.x*14.)+.41*cos(phase*5.-center.z*12.))
		var radius=side*l+other*r
		var normal=(side.normalized()*l+other.normalized()*r)
		var n=(normal*cos(tilt)+along*sin(tilt)).normalized()
		st.set_normal(n)
		st.set_color(Color(kind,rng.randf(),.0))
		st.set_uv(Vector2(i/float(sides),uv_y))
		st.add_vertex(center+radius*ripple)
		if i==sides or first:continue
		for index in [previous+i,previous+i+1,previous+i+sides+1,previous+i+1,previous+i+sides+2,previous+i+sides+1]:
			st.add_index(index)

var offset=0
func _run(points:Array,thickness:Array,count:int):
	for k in points.size():
		var center=points[k]
		var forward=(points[mini(k+1,points.size()-1)]-points[maxi(0,k-1)]).normalized()
		var right=forward.cross(Vector3.UP).normalized()
		var up=right.cross(forward).normalized()
		var width=thickness[k]
		_ring(offset-count-1,count,center,right*width*.82,up*width*1.23,forward,.087,.73*float(k)/points.size(),.094,.0,k==0)
		offset+=count+1

func _colony(at:Vector3,size:float):
	var y=0.
	for section in [[-.205,.151,.0,.34],[.181,.179,.0,.34],[.563,.127,.0,.34],[.76,.109,.0,.34],[.741,.371,-1.51,.58],[.64,.59,-1.37,.58],[.69,.614,.17,.84],[.818,.546,.42,.84],[1.03,.264,1.06,.84],[1.087,.002,1.57,.84]]:
		var radius=size*section[1]
		var f=section[0]
		var center=at+Vector3(-.064*f,.92*f,.163*sin(f*2.4))*size
		_ring(offset-11,10,center,Vector3.RIGHT*radius,Vector3.BACK*radius*.934,Vector3.UP,section[2],f,.046,section[3],y==.0)
		offset+=11
		y+=1.

func make(kit):
	rng.seed=6319141
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var angle=TAU*(k+rng.randf_range(-.33,.33))/7.
		var dir=Vector3.RIGHT.rotated(Vector3.UP,angle)
		var skew=dir.rotated(Vector3.UP,rng.randf_range(-.63,.65))
		var size=rng.randf_range(.72,1.29)
		var start=dir*.071+Vector3.UP*.43
		var shoulder=dir*.168+Vector3.UP*.133
		var elbow=dir*(size*.39)+Vector3.UP*.033
		var tip=elbow+skew*size*.312-Vector3.UP*.069
		var end=tip+skew*size*.37-Vector3.UP*.149
		_run([start,shoulder,elbow,tip,end],[.047,.134,.086,.053,.006],7)
		if k%2==1:
			var fork=dir.rotated(Vector3.UP,1.13)
			_run([elbow,elbow+fork*.169-Vector3.UP*.028,elbow+fork*.416-Vector3.UP*.137],[.048,.027,.004],5)
	for c in [[.41,.147,.124],[.33,.25,.182],[.48,.27,.057],[.56,.192,.114],[.21,.32,.081]]:
		_colony(Vector3(c[0],.0,c[1]),c[2])
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/riverbend_floor.gdshader")
	var stem="res://assets/models/tree_small_02_tree_small_02_branch_"
	mat.set_shader_parameter("bark",load(stem+"diff.jpg"))
	mat.set_shader_parameter("rings",load(stem+"nor_gl.jpg"))
	kit.wind.append(mat)
	st.set_material(mat)
	var id=kit.meshes.size()
	kit.meshes.append(st.commit())
	return id
