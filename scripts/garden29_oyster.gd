extends RefCounted
const SHELL=preload("res://assets/garden29/mother.res")
const GEM=preload("res://assets/garden29/pearl.res")
const FAN=preload("res://assets/garden29/scallop.res")
const MUSSEL=preload("res://assets/garden29/mussels.res")
const BASKETS=[
	preload("res://assets/settlement/wooden_bucket_02.glb"),
	preload("res://assets/settlement/wicker_basket_01.glb")
]
const CENTRES=[Vector3(-1501.63,.0,3654.39),Vector3(-1508.9,.0,3652.54)]
const POINT=Vector3(-1505.5,.0,3656.9)
const FINISH=preload("res://scripts/garden29_nacre.gdshader")
var valve:ShaderMaterial
var jewel:MeshInstance3D
var goods=[]
var fan
var mussels

func _init():
	var mat=ShaderMaterial.new()
	mat.shader=FINISH
	fan=FAN.duplicate()
	mussels=MUSSEL.duplicate()
	fan.surface_set_material(0,mat)
	mussels.surface_set_material(0,mat)

func model(g,name:String,mesh:Mesh,mat:Material,p:Vector3,size:float)->MeshInstance3D:
	var node=MeshInstance3D.new()
	node.name=name
	node.mesh=mesh
	node.material_override=mat
	node.position=p
	node.scale=Vector3.ONE*size
	node.rotation.y=PI
	node.visibility_range_end=81.
	node.visibility_range_end_margin=6.
	g.w.root.add_child(node)
	return node

func make(g):
	g.center=POINT
	g.center.y=g._surface(g.center).y
	valve=ShaderMaterial.new()
	valve.shader=FINISH
	valve.set_shader_parameter("alive",true)
	var shine=ShaderMaterial.new()
	shine.shader=FINISH
	shine.set_shader_parameter("glow",.44)
	var lip=g.center+Vector3(.0,.099,.007)
	model(g,"PearlOyster",SHELL,valve,lip,2.32)
	g.pearl_point=g.center+Vector3.UP*.159
	jewel=model(g,"MoonPearl",GEM,shine,g.pearl_point,2.32)
	# A level ledge keeps the lowered shell clear of the sloping beach.
	g._put(g.wood.meshes[4],g.center-Vector3.UP*.023,-.17,.462,.144,101.,true)
	for i in 8:
		var theta=TAU*i/8.+g._r(-.188,.188)
		var edge=g.center+Vector3.RIGHT.rotated(Vector3.UP,theta)*g._r(.33,.481)
		var slope=g._surface(edge)
		var size=g._r(.162,.286)
		edge.y=slope.y-.058
		g._put(g.hollows.stone,edge,theta,size,size*.566,66.,true,slope,Color(.49,.0,.37,1.))
		if i%2:
			var wet=edge+Vector3.UP*size*.436
			g._put(mussels,wet,theta+.4,.97,1.18,43.,true,slope)
	for i in CENTRES.size():
		var p=CENTRES[i]
		var slope=g._surface(p)
		p.y=slope.y-.047
		var vessel=BASKETS[i].instantiate()
		var height=.342 if i==0 else .186
		var size=1. if i==0 else 1.74
		vessel.position=p
		vessel.rotation.y=.24 if i==0 else -.458
		vessel.scale=Vector3.ONE*size
		for mesh in vessel.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end=88.
			mesh.visibility_range_end_margin=8.
		g.w.root.add_child(vessel)
		var rim=p+Vector3.UP*height
		g.pearl_baskets.append(rim)
		var pick=model(g,"HarvestPearl",GEM,shine,rim+Vector3.UP*.016,2.23)
		goods.append(pick)
		for j in 9:
			var angle=j*2.399963
			var gravel=Vector3.RIGHT.rotated(Vector3.UP,angle)*g._r(.036,.149)
			g._put(fan,rim+gravel-Vector3.UP*g._r(.006,.036),angle,g._r(.77,1.12),.86,58.,true)
		g._put(g.wood.meshes[4],p-Vector3.UP*.067,g._r(.0,PI),.621,.104,86.,true,slope)
	g._finish("Gathering")
	harvest(.18,true,0)

func harvest(opening:float,present:bool,stored:int):
	if not valve or not is_instance_valid(jewel):return
	valve.set_shader_parameter("opening",clampf(opening,.0,1.))
	valve.set_shader_parameter("alive",present)
	jewel.visible=present
	for i in goods.size():goods[i].visible=(stored&(1<<i))!=0
