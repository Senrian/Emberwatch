extends RefCounted
# Small shelves interleaved with living roots. Positions are surveyed
# from the actual piers, keeping the lee-side landing and ramps clear.
const Herb=preload("res://scripts/understory_meshes.gd")
const Plant=preload("res://scripts/garden29_fields.gd")
const STONE=[
	preload("res://assets/garden29/shoal0.res"),
	preload("res://assets/garden29/shoal1.res"),
	preload("res://assets/garden29/shoal2.res")
]
const HULL=[
	preload("res://assets/garden29/shoal0_body.res"),
	preload("res://assets/garden29/shoal1_body.res"),
	preload("res://assets/garden29/shoal2_body.res")
]
const PIER={
	4:Vector3(1280.,.0,135.),17:Vector3(1120.,.0,544.),
	101:Vector3(-788.,.0,1428.),102:Vector3(256.,.0,1652.),103:Vector3(1048.,.0,1856.)
}
# x, z, mean size, number of outcrops and lithology
const BANKS={
	4:[[-32.,48.,1.16,5,0],[-17.,43.,.76,3,0],[11.,43.,.91,2,0],[34.,57.,1.31,5,1],[42.,49.,1.03,3,1]],
	17:[[-38.,21.,1.56,5,1],[-29.,33.,1.21,4,0],[-28.,43.,1.31,6,1],[-18.,46.,1.27,3,0],[-12.,39.,.89,3,0],
		[14.,43.,1.37,3,1],[24.,46.,1.39,6,0],[29.,30.,1.18,4,1],[37.,27.,1.57,6,0],[43.,12.,1.21,3,1]],
	101:[[-31.,15.,1.07,4,2],[-21.,24.,1.04,4,2],[-18.,32.,1.16,5,2],[-11.,35.,.697,3,2],
		[13.,36.,.85,3,2],[19.,29.,1.24,5,2],[29.,14.,1.18,5,2],[32.,4.,1.08,3,1]],
	102:[[-44.,18.,1.14,4,0],[-36.,24.,1.12,3,0],[-28.,32.,1.21,4,1],[-17.,39.,1.07,5,0],
		[21.,44.,.91,2,0],[35.,42.,.87,3,0],[43.,36.,1.16,4,0]],
	103:[[-54.,33.,1.55,6,1],[-49.,29.,1.12,4,0],[-39.,36.,1.39,6,1],[-27.,39.,1.4,4,0],
		[-22.,40.,1.24,5,1],[-19.,50.,1.17,3,0],[-13.,48.,.83,3,1],[13.,54.,.73,3,0],
		[47.,25.,1.07,4,1],[51.,36.,.83,3,0]]
}
const STANDS={
	4:[[-24.,34.,17.,5],[21.,35.,14.,5],[42.,48.,12.,4]],
	17:[[-23.,33.,17.,6],[15.,29.,11.,4],[38.,15.,17.,6]],
	101:[[-14.,25.,10.,4],[23.,19.,11.,3]],
	102:[[-35.,19.,11.,4],[-18.,35.,10.,3],[31.,38.,13.,3]],
	103:[[-46.,31.,13.,5],[-20.,38.,14.,4],[42.,29.,14.,4]]
}
var stones={}
var masks=[]
var faces=PackedVector3Array()
var origin=Vector3.ZERO
var sea=false
var surf=false

func rock(g,kind:int,tone:int)->ArrayMesh:
	var id=3*tone+kind
	if not stones.has(id):
		var mesh=STONE[kind].duplicate()
		mesh.surface_set_material(0,g.coast._surface(g,tone))
		stones[id]=mesh
	return stones[id]

func site(g):
	if not PIER.has(g.id):return
	origin=PIER[g.id]
	g.center=origin
	g.center.y=g._surface(origin).y
	sea=g.id>=101
	surf=g.id==101
	masks.clear()
	faces.clear()
	for area in BANKS[g.id]:
		var pivot=origin+Vector3(area[0],.0,area[1])
		for j in area[3]:
			var point=pivot
			if j:
				var heading=2.39996*j
				point+=Vector3.RIGHT.rotated(Vector3.UP,heading)*g._r(1.7,5.94)
			var size=area[2]*g._r(.559,1.019) if j else float(area[2])
			var kind=area[4] if j%3!=1 else 0
			if visible(g,point,size*3.283):
				outcrop(g,point,size,kind)
	add_contact(g)
	if g.id==103:whalefall(g)
	for grove in STANDS[g.id]:trees(g,grove)
	g._finish("PierShore%03d"%g.id)
	for area in BANKS[g.id]:
		var pivot=origin+Vector3(area[0],.0,area[1])
		for j in 6:
			var point=pivot+Vector3.RIGHT.rotated(Vector3.UP,j*2.39996)*g._r(2.63,8.63)
			if visible(g,point,.54):margin(g,point)
		if area==BANKS[g.id][BANKS[g.id].size()/2-1] and g.id in [4,17,103]:
			g._finish("TideFlora%03d"%g.id)
	if g.id in [102,103]:
		for j in 27:
			var bearing=g._r(.0,PI)
			var p=origin+Vector3(cos(bearing),.0,sin(bearing))*g._r(28.,54.)
			if visible(g,p,.91):margin(g,p)
	g._finish("PierShore%03d"%g.id)

func visible(g,p:Vector3,pad:float)->bool:
	if absf(p.x-origin.x)<5.37+pad:return false
	if not g._open(p,pad):return false
	if g.id==103:
		if absf(p.x-1086.)<12.33+pad and absf(p.z-1906.)<4.53+pad:return false
		if absf(p.x-1036.)<6.25+pad and absf(p.z-1916.82)<6.15+pad:return false
	return true

func outcrop(g,p:Vector3,size:float,kind:int,tone:int=-1):
	var t=g._surface(p)
	if t.y< -7.97 or not g._spacing(p,1.63*size):return
	var downhill=Vector3(-t.x,.0,-t.z)
	var slope=downhill.length()
	if slope<.047:downhill=Vector3.BACK
	var yaw=atan2(downhill.x,downhill.z)+g._r(-.27,.47)
	var rise=size*g._r(.79,1.03)
	p.y=t.y-.33*rise
	var gradient=Vector3.ZERO
	if slope>.64:gradient=-downhill.normalized()*minf(.46,slope-.53)
	var exposure=tone if tone>=0 else (g.coast.SCHIST if surf else g.coast.CHALK)
	var mesh=rock(g,kind,exposure)
	g._put(mesh,p,yaw,size,rise,468.,true,gradient)
	# Reuse the exact instance transform for a single concave hull.
	var row=g.groups[mesh][0]
	var place=row.back()
	faces.append_array(place*HULL[kind].get_faces())
	masks.append([Vector2(p.x,p.z),pow(1.32*size,2.)])

func add_contact(g):
	if faces.is_empty():return
	var root=StaticBody3D.new()
	root.name="RockShelf"+str(g.id)
	root.position=g.center
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	var def=CollisionShape3D.new()
	def.shape=shape
	root.add_child(def)
	g.w.root.add_child(root)
	faces.clear()

func trees(g,grove):
	var pivot=origin+Vector3(grove[0],.0,grove[1])
	var remaining=grove[3]
	for i in remaining*8:
		if remaining<=0:break
		var p=pivot+Vector3.RIGHT.rotated(Vector3.UP,2.39996*i)*g._r(.13,grove[2])
		if not visible(g,p,2.51) or not g._spacing(p,3.7):continue
		var foot=Vector2(p.x,p.z)
		var hidden=false
		for cliff in masks:
			if foot.distance_squared_to(cliff[0])<2.13*cliff[1]:
				hidden=true
				break
		if hidden:continue
		var t=g._surface(p)
		if t.y< -6.46 or t.x*t.x+t.z*t.z>.48:continue
		p.y=t.y
		var kind=g.SPRUCE if sea else g.BIRCH
		if g.id==102 and i%3==0:kind=g.PEAR
		var tilt=Vector3.LEFT*g._r(.16,.49) if sea else Vector3.BACK*g._r(.09,.21)
		var size=g._r(.47,.748)
		var tone=Color(g._r(.16,.67),.0,g.rng.randf(),1.)
		g.orchard.tree(g,kind,p,g._r(-PI,PI),size*1.26,size*(.69 if sea else .92),tilt,tone)
		remaining-=1

func margin(g,pivot:Vector3):
	var drift=g._r(.0,TAU)
	var cover=g._r(.32,1.1)
	var plume=g.id in [4,102] and cover>.69
	for i in 18:
		var d=Vector3(g._r(-2.14,2.64),.0,g._r(-1.47,1.58)).rotated(Vector3.UP,drift)
		var p=pivot+d
		if not visible(g,p,.16):continue
		var t=g._surface(p)
		if t.y< -7.89 or t.x*t.x+t.z*t.z>1.86:continue
		p.y=t.y-.053
		var scale=g._r(.74,1.21)
		var tint=Color(cover,g.rng.randf(),g.rng.randf(),1.)
		var angle=g._r(-PI,PI)
		if i==0:
			if g.rng.randf()>.26:continue
			var yaw=atan2(t.x,t.z)
			g.woodfall.place(g,p,yaw,scale*.71,surf,Color(.56,.0,.06,1.))
		elif i<=2:
			g._put(g.wood.meshes[5],p-Vector3.UP*.061,angle,scale*.164,scale*.24,166.,false,t)
		elif i%6==0:
			var shade=Herb.PINE if sea and g.id!=102 else Herb.OAK
			tint.g=.0
			g._put(g.floor_layer.kit.meshes[shade],p,angle,scale*.66,scale*.69,117.,true,t,tint)
		elif plume and i%2==0:
			g._put(g.fields.clumps[Plant.PLUME],p,angle,scale*.74,scale*.69,123.,false,t,tint)
		elif i%4==1:
			var kind=Plant.THRIFT if sea else Plant.HIP
			g._put(g.fields.clumps[kind],p,angle,scale*.78,scale*.83,85.,false,t,tint)
		elif i%2 and not sea:
			g._put(g.floor_layer.kit.meshes[Herb.FERN],p,angle,scale*.76,scale*1.53,84.,false,t,tint)
		else:
			tint.g=.0
			g._put(g.floor_layer.kit.meshes[Herb.SEDGE],p,angle,scale*2.83,scale*g._r(2.36,4.78),89.,false,t,tint)
func whalefall(g):
	var bed=StaticBody3D.new()
	bed.name="WhaleFall"
	bed.transform=Transform3D(Basis(Vector3.UP,-.187),Vector3(1086.,-4.86,1906.))
	var collision=CollisionShape3D.new()
	collision.shape=preload("res://assets/garden29/whalefall_body.res")
	bed.add_child(collision)
	var bone=ShaderMaterial.new()
	bone.shader=preload("res://scripts/garden29_whalefall.gdshader")
	bone.set_shader_parameter("calcite",preload("res://assets/north/cliff_side_Diffuse.jpg"))
	bone.set_shader_parameter("grains",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
	bone.set_shader_parameter("lichen",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	bone.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
	g.wood.climates.append(bone)
	var body=MeshInstance3D.new()
	body.mesh=preload("res://assets/garden29/whalefall.res")
	body.material_override=bone
	body.visibility_range_end=464.
	body.visibility_range_end_margin=36.
	bed.add_child(body)
	g.w.root.add_child(bed)
	for i in 141:
		var x=g._r(-9.53,8.84)
		var z=g._r(2.31,4.18)*(-1. if i%2 else 1.)
		var p=bed.transform*Vector3(x,.0,z)
		var t=g._surface(p)
		if t.y< -7.96:continue
		p.y=t.y-.018
		var yaw=g._r(-PI,PI)
		var size=g._r(.39,.74)
		if i%5==0:
			g._put(g.wood.meshes[5],p-Vector3.UP*.047,yaw,size*.23,size*.37,94.,true,t)
		elif i%6==0:
			g._put(g.coast.bed.fan,p+Vector3.UP*.012,yaw,size*1.91,size,77.,false,t)
		else:
			g._put(g.floor_layer.kit.meshes[Herb.SEDGE],p,yaw,size*3.,size*1.96,85.,false,t,Color(g.rng.randf(),.0,g.rng.randf(),1.))