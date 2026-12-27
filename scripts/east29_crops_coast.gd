extends RefCounted
# Eroded beds lie just offshore. The formation coordinates are also the
# navigation survey points. Gate openings run in the local Z direction.
const SHAPE_NAMES=["gate","needle","crag","organ","reef"]
const CLIFFS=[
	["灯鱼排礁",1,[
		[3,3776.,5456.,1.29,-.79],[2,3791.,5446.,.69,-.11],[4,3764.,5463.,.83,1.07]]],
	["石花海门",0,[
		[0,5186.,5710.,1.041,.249],[2,5153.,5691.,.74,-.31],[3,5209.,5682.,.891,.23]]],
	["双生石",0,[
		[1,6844.,4644.,.964,1.412],[1,6861.,4641.,.693,-1.137],[4,6834.,4653.,1.224,.781]]],
	["鹿角珊滩",2,[
		[4,8536.,5252.,1.16,-.61],[2,8556.,5247.,.748,.336],[4,8572.,5241.,.93,1.8]]],
	["三帆柱",1,[
		[1,9229.,4312.,1.33,.937],[1,9226.,4284.,.918,-.84],[1,9221.,4334.,.683,1.99]]],
	["雁列角",1,[
		[3,9647.,3289.,1.449,1.734],[3,9638.,3301.,.84,-.781],[2,9665.,3277.,1.117,2.15]]],
	["回声崖",1,[
		[2,1919.,4603.,1.091,-.711],[3,1908.,4611.,.987,-1.48]]],
	["鸡心礁",0,[
		[1,901.,5185.,1.413,-1.781],[2,887.,5182.,.799,.373]]],
	["双月潭礁",2,[
		[4,1398.,5185.,.918,.64],[4,1426.,5179.,1.253,.193]]],
	["千棱台",1,[
		[3,1861.,6079.,1.428,1.743],[3,1867.,6061.,.97,.364],[3,1857.,6093.,.736,-1.781]]],
	["海狮岩",0,[
		[2,2136.,6062.,1.549,-.416],[4,2118.,6067.,1.19,2.141]]],
	["潮声门",1,[
		[0,3834.,6196.,.837,2.44],[1,3844.,6217.,.78,.61]]],
	["礁心屿",2,[
		[4,3975.,5810.,1.416,.914]]],
	["燕栖石",0,[
		[1,4768.,4560.,1.137,.541],[2,4774.,4575.,.978,1.431]]],
	["海琴礁",1,[
		[3,5742.,4811.,.971,.764],[2,5734.,4827.,.819,1.673]]],
	["淡金滩",2,[
		[4,6474.,4067.,1.74,.137],[3,6487.,4053.,.746,-1.1]]],
	["回风柱",1,[
		[1,7121.,3627.,.967,1.71]]],
	["远鲸岩",0,[
		[2,7551.,4450.,1.293,-1.007],[4,7565.,4441.,.983,1.57]]],
	["孔雀礁",2,[
		[4,8569.,5490.,1.417,2.571],[2,8579.,5504.,.819,.24]]],
	["乌石盘",1,[
		[3,7659.,6151.,1.271,1.421],[3,7643.,6144.,.869,-.329]]],
	["青螺海角",2,[
		[4,8463.,6302.,1.241,-1.91],[2,8453.,6318.,.941,-1.36]]],
	["落日台",0,[
		[1,9423.,5297.,1.076,1.39],[3,9412.,5309.,.913,-.48]]]
]
const ASSETS="res://assets/east29_fields/"
var materials=[]
var points={}
var bodies=[]
var survey=[]
var age=.0
var ocean

func _init(world,fields,parent:Node3D):
	ocean=world.land.ocean
	var scenery=Node3D.new()
	scenery.name="TidalCrags"
	parent.add_child(scenery)
	var meshes=[]
	var shapes=[]
	for name in SHAPE_NAMES:
		meshes.append(load(ASSETS+name+".res"))
		shapes.append(load(ASSETS+name+"_hull.res"))
	for hue in ["dfc6a1","918a7d","f3d5a3"]:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/east29_crops_coast.gdshader")
		mat.set_shader_parameter("chalk",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
		mat.set_shader_parameter("strata",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
		mat.set_shader_parameter("wash",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
		mat.set_shader_parameter("pores",preload("res://assets/shoreline/low_tide_rocks_nor_gl.jpg"))
		mat.set_shader_parameter("moss",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
		mat.set_shader_parameter("mineral",Color(hue))
		fields.climate(mat)
		materials.append(mat)
	for entry in CLIFFS:
		var key=entry[0]
		for spec in entry[2]:
			var kind=spec[0]
			var base=Vector3(spec[1],-8.,spec[2])
			var scale=spec[3]
			var face=spec[4]
			var body=StaticBody3D.new()
			body.name=key+"_"+str(bodies.size())
			body.transform=Transform3D(Basis(Vector3.UP,face).scaled(Vector3.ONE*scale),base)
			var shell=CollisionShape3D.new()
			shell.shape=shapes[kind]
			body.add_child(shell)
			var stone=MeshInstance3D.new()
			stone.mesh=meshes[kind]
			stone.material_override=materials[entry[1]]
			stone.visibility_range_end=2130. if kind<2 else 1244.
			stone.visibility_range_end_margin=86.
			stone.lod_bias=.76
			body.add_child(stone)
			scenery.add_child(body)
			bodies.append(body)
			survey.append([body,kind,scale,face])
			if not points.has(key):points[key]=base

func step(dt:float):
	age+=dt
	if age<.048 or not ocean:return
	age=.0
	var clock=ocean.get_shader_parameter("wave_clock")
	if clock!=null:
		for mat in materials:mat.set_shader_parameter("wave_clock",clock)
