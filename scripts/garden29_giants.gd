extends RefCounted
const OLD_GROWTH=[
	preload("res://assets/garden29/redwood0.res"),
	preload("res://assets/garden29/redwood1.res")
]
const Herbs=preload("res://scripts/understory_meshes.gd")
const STAND=Vector3(3504.,158.,-848.)
var trees=[]
var blocks={}

func setup(g):
	var wood=ShaderMaterial.new()
	wood.shader=preload("res://scripts/garden29_redwood.gdshader")
	wood.set_shader_parameter("bark",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
	wood.set_shader_parameter("split",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
	wood.set_shader_parameter("lichen",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	wood.set_shader_parameter("branch",g.wood.crowns[0].surface_get_material(1).get_shader_parameter("foliage"))
	var needle=wood.duplicate()
	needle.set_shader_parameter("crown",true)
	g.wood.climates.append(wood)
	g.wood.climates.append(needle)
	for source in OLD_GROWTH:
		var mesh=source.duplicate()
		mesh.surface_set_material(0,wood)
		mesh.surface_set_material(1,needle)
		trees.append(mesh)

func make(g):
	setup(g)
	g.center=STAND
	# An open passage behind the settlement is framed by two old giants.
	for seed in [[-8.,-33.,1.09],[11.,-39.,1.03],[-34.,-28.,.86],[31.,-15.,.824],[-19.,-49.,.95],[24.,-53.,.851],[-12.,38.,.83]]:
		grow(g,STAND+Vector3(seed[0],0.,seed[1]),seed[2],true)
	for j in 7:
		for i in 39:
			var r=28.+j*18.5+g._r(.16,21.)
			var a=(j+i+g._r(-.25,.25))*2.399963
			var pos=STAND+Vector3.RIGHT.rotated(Vector3.UP,a)*r
			grow(g,pos,g._r(.537,1.116),r<78.)
	g._finish("Fogbelt")
	for key in blocks:
		var zone=blocks[key]
		var node=g.wood.draw_field(trees[key.z],zone[0],STAND,0,623.,true,g.w.root,zone[1])
		node.name="Redwoods_%d_%d_%d"%[key.x,key.y,key.z]
		node.visibility_range_end_margin=29.
		node.extra_cull_margin=1.16
		g.count_by_site[g.id]+=zone[0].size()
	blocks.clear()

func grow(g,p:Vector3,size:float,nearby:bool):
	if not g._open(p,3.63*size) or not g._spacing(p,11.11*size):return
	if g.w.land.trail(p.x,p.z)<8.6: return
	var t=g._surface(p)
	if t.x*t.x+t.z*t.z>.081:return
	p.y=t.y-.094
	var tint=Color(g.rng.randf(),g._r(.03,.78),g.rng.randf(),1.)
	var variant=g.rng.randi_range(0,1)
	var tr=Basis(Vector3.UP,g._r(-PI,PI)).scaled_local(Vector3(size,size*g._r(.946,1.113),size))
	var local=p-STAND
	var cell=Vector3i(floori(local.x/65.),floori(local.z/65.),variant)
	if not blocks.has(cell):blocks[cell]=[[],[]]
	blocks[cell][0].append(Transform3D(tr,local))
	blocks[cell][1].append(tint)
	# Use the existing woodland stream: 0.248 m cylinder * 5.8
	# is the 1.44 m trunk radius above the flared buttress.
	g._collider(p,size*5.8,false)
	g.redwoods.append(Vector4(p.x,t.y,p.z,size*1.4384))
	if not nearby:return
	for i in 35:
		var q=p+Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)*g._r(2.3,8.76)*size
		if not g._open(q,.253):continue
		var offset=g._surface(q)
		if offset.x*offset.x+offset.z*offset.z>.19:continue
		q.y=offset.y-.063
		var spin=g._r(-PI,PI)
		var hue=Color(g.rng.randf(),.0,g.rng.randf(),1.)
		if i==0 or i==3:
			var size2=g._r(.18,.35)
			g._put(g.wood.meshes[5],q,spin,size2,size2,143.,true,offset)
		elif i==1:
			g._put(g.floor_layer.kit.meshes[Herbs.LOG],q,spin,g._r(.731,1.32),.817,119.,false,offset)
		elif i%6==0:
			g._put(g.floor_layer.kit.meshes[Herbs.OAK],q,spin,g._r(.437,.731),g._r(.67,1.46),121.,true,offset,hue)
		elif i%3==1:
			g._put(g.floor_layer.kit.meshes[Herbs.SEDGE],q,spin,g._r(1.356,2.85),g._r(2.06,4.88),74.,false,offset,hue)
		else:
			g._put(g.floor_layer.kit.meshes[Herbs.FERN],q,spin,g._r(.57,1.26),g._r(1.116,2.131),74.,false,offset,hue)
