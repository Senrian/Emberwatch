extends RefCounted
# Small stands and tidal margins. Each offset is relative to the actual
# landing view. Entries by the wall, observatories and ski lifts remain low.
const Herb=preload("res://scripts/understory_meshes.gd")
const P=preload("res://scripts/garden29_fields.gd")
const SHORE=[4,5,7,16,17,18,26,101,102,103]
const MILLS=[10,24,36,43]
const FROST=[11,13,14,15,20,22,29,32,33,35,36,37,38,39,43,45,46]
# x, z, tree species (negative means open ground), radius and number.
const STANDS={
	1:[[-46.,-38.,0,14.,8]],
	3:[[-33.,3.,4,12.,7],[33.,-16.,4,12.,5]],
	4:[[-24.,-13.,0,11.,4]],
	5:[[13.,-27.,4,12.,6]],
	7:[[-26.,-6.,4,8.,4]],
	9:[[-41.,-14.,2,9.,5]],
	10:[[28.,-15.,4,11.,8],[-26.,-28.,4,13.,5]],
	11:[[19.,-27.,2,16.,9],[-19.,-25.,4,14.,8]],
	13:[[28.,-34.,-1,9.,0]],
	14:[[-23.,-13.,-1,12.,0]],
	15:[[-29.,-13.,4,10.,4]],
	16:[[21.,-24.,4,8.,5]],
	17:[[-27.,-16.,0,13.,5]],
	18:[[24.,-18.,4,12.,7]],
	20:[[25.,-26.,-1,11.,0]],
	21:[[-25.,-23.,4,11.,3]],
	22:[[-31.,-18.,-1,12.,0]],
	23:[[31.,-2.,0,12.,4]],
	24:[[-29.,-22.,4,12.,7]],
	26:[[19.,-25.,4,9.,4]],
	29:[[-32.,-11.,-1,10.,0]],
	30:[[-24.,-35.,3,11.,6]],
	35:[[-25.,-34.,-1,11.,0],[24.,-27.,2,14.,4]],
	36:[[-31.,-41.,4,16.,9],[31.,-39.,2,16.,10],[-22.,-26.,2,13.,6]],
	37:[[-35.,-39.,4,14.,7],[29.,-61.,2,12.,4]],
	38:[[-33.,-39.,2,16.,5],[33.,-37.,-1,13.,0]],
	39:[[-23.,-34.,4,15.,8],[33.,-39.,2,11.,6]],
	43:[[-23.,-39.,4,17.,9],[31.,-35.,2,14.,10]],
	45:[[-28.,-41.,-1,13.,0],[28.,-34.,-1,13.,0]],
	46:[[-34.,-37.,2,14.,4],[31.,-27.,-1,11.,0]],
	51:[[24.,-33.,4,13.,6]],
	52:[[-23.,-34.,0,12.,4]],
	53:[[19.,-34.,0,15.,7]],
	54:[[-25.,-46.,1,13.,5]],
	55:[[21.,-37.,3,12.,4]],
	56:[[-19.,-41.,-1,9.,0]],
	57:[[-32.,-36.,0,11.,5]],
	101:[[17.,-72.,4,11.,4]],
	102:[[-24.,-73.,0,8.,4]],
	103:[[21.,-74.,4,12.,5]]
}
var stone
var stump

func _init(g):
	stone=g.edge_models[g.wood.meshes[4]].duplicate()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/garden29_drift.gdshader")
	mat.set_shader_parameter("granite",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	mat.set_shader_parameter("ice",preload("res://assets/north/snow_02_Diffuse.jpg"))
	mat.set_shader_parameter("seam",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
	mat.set_shader_parameter("moss",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	stone.surface_set_material(0,mat)
	g.wood.climates.append(mat)
	var cut=preload("res://assets/canyon/tree_stump_02.glb").instantiate()
	stump=cut.find_children("*","MeshInstance3D",true,false)[0].mesh
	cut.free()

func scatter(g):
	if not STANDS.has(g.id):return
	var frost=g.id in FROST
	var sea=g.id in SHORE
	var harvest=g.id in MILLS
	for grove in STANDS[g.id]:
		var pivot=g.bearing*Vector3(grove[0],.0,grove[1])
		var patch=grove[3]
		var trees=grove[4]
		for j in trees*5:
			if trees<1:break
			var a=j*2.39996
			var root=pivot+Vector3.RIGHT.rotated(Vector3.UP,a)*g._r(.49,patch)
			if not g._open(root,2.96) or not g._spacing(root,4.16):continue
			var t=g._surface(root)
			if t.y< -5.96 or t.x*t.x+t.z*t.z>.421:continue
			root.y=t.y
			var size=g._r(.46,.836)
			var tall=size*g._r(.87,1.29)
			var tilt=Vector3.ZERO
			if sea:
				size*=1.39
				tall*=.796
				tilt=Vector3.LEFT*g._r(.087,.237)
			var kind=grove[2]
			if kind==g.PEAR:size*=.71
			var dye=Color(g._r(.15,.73),.0,g.rng.randf(),1.)
			g.orchard.tree(g,kind,root,g._r(.0,TAU),size,tall,tilt,dye)
			trees-=1
		for j in 6:
			var a=2.39996*j
			var d=g._r(.23,patch)
			var bed=pivot+Vector3.RIGHT.rotated(Vector3.UP,a)*d
			if not g._open(bed,.72):continue
			plant(g,bed,frost,sea,harvest)

func plant(g,origin:Vector3,frost:bool,sea:bool,harvest:bool):
	var age=g._r(.16,.93)
	var warmth=g._r(.61,.96) if g.id in [9,38,56] else g._r(.06,.38)
	for j in 21:
		var p=origin+Vector3(g._r(-2.41,2.41),.0,g._r(-2.16,2.16))
		if not g._open(p,.24):continue
		var t=g._surface(p)
		if t.y< -7.81 or t.x*t.x+t.z*t.z>.46:continue
		p.y=t.y-.027
		var angle=g._r(-PI,PI)
		var frostline=g._r(.67,.983) if frost else .0
		var tint=Color(age,frostline,g.rng.randf(),1.)
		if j==0 and harvest:
			var s=g._r(.423,.846)
			g._put(stump,p,angle,s,s,66.,true,t)
		elif j<5:
			var size=g._r(.42,1.83) if j==1 else g._r(.134,.624)
			if size>.81:
				if not g._open(p,size+.81) or not g._spacing(p,size+.27):continue
				g._collider(p,size*.83,true)
			var tone=Color(warmth,frostline,g.rng.randf(),1.)
			g._put(stone,p-Vector3.UP*size*.124,angle,size,size*g._r(.676,1.21),161.,true,t,tone)
		elif frost and j<10:
			g._put(g.floor_layer.kit.meshes[Herb.PINE],p,angle,g._r(.32,.813),g._r(.34,.923),117.,false,t,tint)
		elif j%3==1:
			var kind=Herb.BIRCH if g.id in [21,23,24,30,55] else Herb.FERN
			g._put(g.floor_layer.kit.meshes[kind],p,angle,g._r(.217,.68),g._r(.45,.813),79.,false,t,tint)
		elif j%4==1 and not frost:
			g._put(g.fields.clumps[P.THRIFT if sea else P.HIP],p,angle,.869,.846,87.,false,t,tint)
		else:
			g._put(g.floor_layer.kit.meshes[Herb.SEDGE],p,angle,g._r(1.23,2.46),g._r(1.63,3.78),77.,false,t,tint)
