extends RefCounted
const STONE=[
	preload("res://assets/garden29/sea_window.res"),
	preload("res://assets/garden29/stack0.res"),
	preload("res://assets/garden29/stack1.res"),
	preload("res://assets/garden29/fissure0.res"),
	preload("res://assets/garden29/fissure1.res")
]
const BODY=[
	preload("res://assets/garden29/sea_window_body.res"),
	preload("res://assets/garden29/stack0_body.res"),
	preload("res://assets/garden29/stack1_body.res"),
	preload("res://assets/garden29/fissure0_body.res"),
	preload("res://assets/garden29/fissure1_body.res")
]
enum { CHALK, LAVA, SNOW, PEARL, SCHIST }
var materials={}
var bed=preload("res://scripts/garden29_oyster.gd").new()

func _surface(g,tone:int):
	if materials.has(tone):return materials[tone]
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/garden29_crag.gdshader")
	mat.set_shader_parameter("granite",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	mat.set_shader_parameter("calcite",preload("res://assets/north/cliff_side_Diffuse.jpg"))
	mat.set_shader_parameter("cleft",preload("res://assets/north/cliff_side_nor_gl.jpg"))
	mat.set_shader_parameter("lichen",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	mat.set_shader_parameter("volcanic",tone==LAVA)
	mat.set_shader_parameter("ivory",tone==PEARL)
	mat.set_shader_parameter("slate",tone==SCHIST)
	mat.set_shader_parameter("northern",tone==SNOW)
	mat.set_shader_parameter("strata",Color(["e8e4d5","756969","b7c6d7","e2f4ef","867b76"][tone]))
	mat.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
	g.wood.climates.append(mat)
	materials[tone]=mat
	return mat

func landmark(g,index:int,origin:Vector3,angle:float,size:float,tone:int):
	# Survey and rim have the same transform. The collision mesh is
	# reduced to one triangle in sixteen and still has the open archway.
	var body=StaticBody3D.new()
	body.name="Stack%03d_%03d"%[g.id,index]
	body.transform=Transform3D(Basis(Vector3.UP,angle),origin)
	var shell=CollisionShape3D.new()
	shell.shape=BODY[index]
	shell.scale=Vector3.ONE*size
	body.add_child(shell)
	var surface=MeshInstance3D.new()
	surface.mesh=STONE[index]
	surface.material_override=_surface(g,tone)
	surface.scale=Vector3.ONE*size
	surface.visibility_range_end=clampf(1334.*size,419.,1318.)
	surface.visibility_range_end_margin=56.
	body.add_child(surface)
	g.w.root.add_child(body)

func scatter(g):
	if g.id==49:bed.make(g)
	preload("res://scripts/garden29_intertidal.gd").new().scatter(g,self)
	match g.id:
		42:
			landmark(g,0,Vector3(2627.,-7.83,1733.),-.169,1.,CHALK)
			landmark(g,2,Vector3(2582.,-7.29,1733.),-.45,.54,CHALK)
			landmark(g,1,Vector3(2673.,-6.47,1744.),.793,.29,CHALK)
			landmark(g,1,Vector3(2686.,-6.14,1750.),-.75,.18,CHALK)

func harvest(opening:float,present:bool,stored:int):
	bed.harvest(opening,present,stored)
