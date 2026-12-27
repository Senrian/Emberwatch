extends RefCounted

# Bluestone Baths. The floor survey is 163 m across the pool. Keep the
# original terrain as a continuous floor for the player and the seat.
const CENTER=Vector3(-3660.,163.,1037.)
const KEY=Vector3(-3651.,163.,1036.)
const HEIGHT=.62
const Herb=preload("res://scripts/understory_meshes.gd")
const N=144
var ring=SurfaceTool.new()
var mesh=ArrayMesh.new()
var water=ShaderMaterial.new()
var stone=ShaderMaterial.new()

func make(g):
	g.center=CENTER
	water.shader=preload("res://scripts/garden29_bath.gdshader")
	water.set_shader_parameter("ripple",preload("res://assets/north/snow_02_nor_gl.jpg"))
	water.set_shader_parameter("floor_stone",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	g.floor_layer.kit.soft.append(water)
	stone.shader=preload("res://scripts/garden29_travertine.gdshader")
	stone.set_shader_parameter("stone",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	stone.set_shader_parameter("clefts",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
	stone.set_shader_parameter("iron",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	_water()
	_stair()
	_cascade()
	_spring_steam(g)
	_rocks(g)
	_copse(g)
	var source=MeshInstance3D.new()
	source.name="BluestoneBaths"
	source.mesh=mesh
	source.position=CENTER
	source.visibility_range_end=308.
	source.visibility_range_end_margin=33.
	source.cast_shadow=0
	g.w.root.add_child(source)
	g._finish("ThermalGarden")

func _profile(a:float)->Vector3:
	var r=1.+.057*sin(3.*a+.96)+.112*sin(4.*a+.37)+.062*sin(7.*a-1.86)+.018*cos(13.*a)
	var x=6.46*cos(a)
	var z=5.29*sin(a)
	return Vector3(x+.29*sin(3.*a),.0,z-.18*sin(2.*a))*r

func _begin(mat):
	ring.clear()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	ring.set_material(mat)

func _add(p:Vector3,uv:Vector2,k:Color=Color.WHITE):
	ring.set_uv(uv)
	ring.set_color(k)
	ring.add_vertex(p)

func _connect(nx:int,ny:int):
	for i in nx-1:
		for j in ny-1:
			var a=i*ny+j
			for k in [a,a+1,a+ny+1,a,a+ny+1,a+ny]:
				ring.add_index(k)
	ring.generate_normals()
	ring.commit(mesh)

func _water():
	_begin(water)
	var steps=22
	for i in N+1:
		var a=i*TAU/N
		var path=_profile(a)
		for j in steps:
			var d=float(j)/(steps-1)
			var surface=path*d*1.019
			surface.y=HEIGHT
			_add(surface,Vector2(a,d),Color(.0,.0,.0,1.))
	_connect(N+1,steps)

func _stair():
	_begin(stone)
	var radii=[.906,.972,.991,1.014,1.038,1.069,1.126,1.193,1.223,1.261,1.334,1.428]
	var ledges=[.287,.569,.681,.707,.684,.548,.466,.459,.328,.256,.224,-.078]
	for i in N+1:
		var a=i*TAU/N
		var edge=_profile(a)
		var gap=1.-smoothstep(.85,1.94,absf(edge.z+.997)) if edge.x>.0 else .0
		var bank=.104*sin(4.*a)+.06*sin(a*11.+1.37)
		for j in radii.size():
			var d=radii[j]
			var wave=.027*sin(19.*a+j*.671)+.018*cos(27.*a-.849*j)
			var sample=edge*(d+wave*clampf((d-.989)*3.,.04,.7))
			sample.y=ledges[j]+.44*bank+.069*sin(8.*a)+wave
			if d<1.05:sample.y=maxf(ledges[j]-.037,sample.y)
			sample.y-=gap*.038
			if j==radii.size()-1:sample.y=-.093
			_add(sample,Vector2(a,d),Color(wave+.41,gap,bank+.28,1.))
	_connect(N+1,radii.size())

func _cascade():
	# A split lip forms two films of water behind the north bank.
	_begin(water)
	for i in 34:
		var k=i/33.
		for j in 12:
			var v=j/11.
			var x=-1.84+(k-.5)*(1.52+.29*v)+.04*sin(k*24.+v*1.29)
			var y=1.934-1.471*v*v+.031*sin(k*21.+v*3.21)
			var z=-5.48+1.63*v+.089*cos(k*13.1)+v*v*.099*sin(21.*k)
			_add(Vector3(x,y,z),Vector2(k,v),Color(1.,.0,.0,1.))
	_connect(34,12)

func _spring_steam(g):
	var plane=QuadMesh.new()
	plane.size=Vector2(1.,1.)
	var haze=ShaderMaterial.new()
	haze.shader=preload("res://scripts/garden29_steam.gdshader")
	haze.set_shader_parameter("stratus",preload("res://assets/north/snow_field_aerial_Diffuse.jpg"))
	plane.material=haze
	g.wood.climates.append(haze)
	for j in 29:
		var p=CENTER+_profile(j*2.39996)*g._r(.43,.94)
		if j<7:p=CENTER+Vector3(g._r(-3.55,-1.),0.,g._r(-4.15,-2.63))
		p.y+=HEIGHT-.12
		var phase=Color(g.rng.randf(),g.rng.randf(),g.rng.randf(),1.)
		g._put(plane,p,.0,g._r(1.41,3.28),g._r(1.37,2.31),108.,false,Vector3.ZERO,phase)

func _rocks(g):
	for i in 128:
		var a=i*2.39996
		var pos=CENTER+_profile(a)*g._r(1.054,1.271)
		if pos.x>CENTER.x and absf(pos.z-KEY.z)<2.31:continue
		var h=g._r(.26,.89)
		var width=g._r(.34,1.13)
		if i<19 and not (pos.x<CENTER.x and pos.z>CENTER.z):
			h=g._r(1.16,1.84)
			width=g._r(.89,1.74)
			g._collider(pos,minf(h,width)*.89,true)
		g._put(g.wood.meshes[4],pos-Vector3.UP*.036,g._r(.0,TAU),width,h,151.,true)
	for i in 12:
		var step=Vector3(-1.87+g._r(-1.49,1.37),-.25,g._r(-6.89,-5.63))
		g._put(g.wood.meshes[4],CENTER+step,g._r(.0,TAU),g._r(1.44,2.12),g._r(1.86,2.93),184.,true)
	var shelf=CENTER+Vector3(-1.82,1.59,-5.69)
	g._put(g.wood.meshes[4],shelf,1.57,1.22,.38,176.,true)
	g._collider(CENTER+Vector3(-1.83,.14,-5.76),2.37,true)
	for i in 4:
		var step=KEY-Vector3(i*.684,.043,.064*i)
		g._put(g.wood.meshes[4],step,g._r(-.31,.31),.832,.21+.118*i,118.,true)
	for i in 64:
		var p=CENTER+_profile(i*2.39996)*g._r(1.27,1.533)
		if p.x>CENTER.x and absf(p.z-KEY.z)<2.74:continue
		var size=g._r(.27,.84)
		p.y=g._surface(p).y-.036
		g._put(g.floor_layer.kit.meshes[Herb.FERN],p,g._r(.0,TAU),size,size*1.34,82.,false,Vector3.ZERO,Color(g.rng.randf(),.0,g.rng.randf(),1.))

func _copse(g):
	for item in [[-7.,-9.],[-1.,-10.],[5.,-8.],[4.,10.],[-6.,11.],[-10.,-4.],[-14.,0.],[-16.,13.]]:
		var p=CENTER+Vector3(item[0],0.,item[1])
		if not g._spacing(p,2.93):continue
		p.y=g._surface(p).y
		var tone=Color(g._r(.11,.81),.5,g.rng.randf(),1.)
		var size=g._r(.53,.85)
		g.orchard.tree(g,g.MAPLE,p,g._r(.0,TAU),size,size*.89,(CENTER-p).normalized()*.131,tone)


	# Behind the backlit steam, alternate open views with low wind-pruned
	# shrubs. This breaks the straight outer edge of the flat survey.
	for j in 31:
		var theta=g._r(-.23,2.9)
		var axis=Vector3.LEFT.rotated(Vector3.UP,theta-.83)
		var foot=CENTER+axis*g._r(14.,28.)
		if not g._open(foot,1.69) or not g._spacing(foot,2.39):continue
		foot.y=g._surface(foot).y
		if j%3==0:
			var size=g._r(.34,.64)
			g.orchard.tree(g,g.SPRUCE,foot,g._r(.0,TAU),size,size*.87,Vector3.ZERO,Color.WHITE)
		for m in 15:
			var p=foot+Vector3(g._r(-2.32,2.32),0.,g._r(-2.04,2.04))
			if not g._open(p,.36):continue
			var soil=g._surface(p)
			p.y=soil.y-.046
			var tint=Color(g.rng.randf(),.03,g.rng.randf(),1.)
			if m==0:
				g._put(g.wood.meshes[5],p,g._r(-PI,PI),.55,.53,117.,true,soil)
			elif m<6:
				g._put(g.floor_layer.kit.meshes[Herb.BIRCH],p,g._r(-PI,PI),g._r(.45,.97),g._r(.62,1.34),117.,true,soil,tint)
			else:
				g._put(g.floor_layer.kit.meshes[Herb.FERN],p,g._r(-PI,PI),g._r(.31,.84),g._r(.83,1.52),76.,false,soil,tint)
