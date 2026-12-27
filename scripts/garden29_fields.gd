extends RefCounted

# Surveyed rows stay off the post roads, buildings and central landing
# sightline. Break each large field into small patches for independent LOD.
const SOURCE=[
	preload("res://assets/garden29/lavandin.res"),
	preload("res://assets/garden29/spelt.res"),
	preload("res://assets/garden29/silvergrass.res"),
	preload("res://assets/garden29/cornrose.res"),
	preload("res://assets/garden29/rosehip.res"),
	preload("res://assets/garden29/thrift.res")
]
enum { LAVENDER, EMMER, PLUME, POPPY, HIP, THRIFT }
const RANGE=[257.,213.,131.,85.,67.,64.]
const FLEX=[.192,.239,.102,.221,.073,.279]
var clumps=[]
var tiles={}
var windbreak

func _init(g):
	windbreak=g.palette[g.BIRCH].duplicate()
	var leaf=windbreak.surface_get_material(1).duplicate()
	leaf.set_shader_parameter("base_tint",Color("728e4a"))
	leaf.set_shader_parameter("burnished",Color("9dc551"))
	windbreak.surface_set_material(1,leaf)
	g.wood.climates.append(leaf)
	for j in SOURCE.size():
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/garden29_crops.gdshader")
		mat.set_shader_parameter("reach",RANGE[j])
		mat.set_shader_parameter("bend",FLEX[j])
		mat.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
		mat.set_shader_parameter("passage_field",g.floor_layer.passage.texture)
		mat.set_shader_parameter("corn_poppy",j==POPPY)
		mat.set_shader_parameter("rose_hips",j==HIP)
		g.wood.climates.append(mat)
		g.floor_layer.kit.soft.append(mat)
		var mesh=SOURCE[j].duplicate()
		mesh.surface_set_material(0,mat)
		clumps.append(mesh)

func scatter(g):
	match g.id:
		41:
			# Open bands between the three ridges for foot traffic. The
			# taller late crop is on the downhill side of the road.
			rows(g,LAVENDER,Vector3(2533,0.,581),-.138,33,118,1.53,.616)
			rows(g,LAVENDER,Vector3(2468,0.,575),.209,36,101,1.49,.65)
			rows(g,LAVENDER,Vector3(2452,0.,688),-.289,37,84,1.62,.657)
			rows(g,EMMER,Vector3(2551,0.,694),-.72,26,69,.689,.634)
			avenue(g,Vector3(2418,0.,526),Vector3(2500,0.,537),19)
			avenue(g,Vector3(2521,0.,533),Vector3(2574,0.,547),13)
			avenue(g,Vector3(2408,0.,670),Vector3(2426,0.,731),14)
			avenue(g,Vector3(2491,0.,524),Vector3(2450,0.,522),9)
			avenue(g,Vector3(2570,0.,581),Vector3(2582,0.,626),8)
			flowers(g,g.bearing*Vector3(12.,0.,-30.),13.,true)
			flowers(g,g.bearing*Vector3(-10.,0.,-28.),18.,true)
		2,28:
			var angle=g.bearing.basis.get_euler().y
			if g.id==28:
				# The village paving, livestock pen and cable lower terminal
				# occupy the centre of this plateau.
				rows(g,EMMER,Vector3(-2512.,0.,221.),.029,33,57,.681,.615)
				rows(g,EMMER,Vector3(-2399.,0.,219.),-.176,31,58,.659,.644)
				flowers(g,Vector3(-2401.,.0,197.),11.,false)
			else:
				rows(g,EMMER,g.bearing*Vector3(31.,0.,-40.),angle-.26,47,73,.675,.624)
				rows(g,EMMER,g.bearing*Vector3(-35.,0.,-34.),angle+.497,29,65,.65,.62)
				rows(g,EMMER,g.bearing*Vector3(0.,0.,-69.),angle+.02,38,48,.619,.604)
				flowers(g,g.bearing*Vector3(20.,0.,-23.),17.,false)
		1,6,23,25,30,34,55:
			flowers(g,g.center,10. if g.id!=30 else 25.,g.id in [1,30,34])
		4,5,7,16,17,18,26,31,42,48,49,50,52,57,101,102,103:
			reeds(g)
	flush(g)

func seedling(g,kind:int,pos:Vector3,slope:Vector3,size:float,rise:float,tone:float,seed:float):
	var width=12. if kind==LAVENDER or kind==EMMER else 23.
	var tile=Vector3i(floori(pos.x/width),floori(pos.z/width),kind)
	if kind==POPPY:tile=Vector3i(0,0,POPPY)
	if not tiles.has(tile):
		tiles[tile]=[[],[],pos]
		var b=tiles[tile]
		if kind!=POPPY:b[2]=Vector3((tile.x+.5)*width,pos.y,(tile.y+.5)*width)
	var cell=tiles[tile]
	var yaw=g._r(-PI,PI)
	var c=cos(yaw)*size
	var s=sin(yaw)*size
	var basis=Basis(Vector3(c,c*slope.x-s*slope.z,-s),Vector3.UP*rise,Vector3(s,s*slope.x+c*slope.z,c))
	cell[0].append(Transform3D(basis,pos-cell[2]))
	cell[1].append(Color(g.rng.randf(),tone,seed,1.))

func flush(g):
	for tile in tiles:
		var row=tiles[tile]
		var crop=tile.z
		var node=g.wood.draw_field(clumps[crop],row[0],row[2],0,RANGE[crop]+28.,false,g.w.root,row[1])
		node.name="Hedgerow_%d_%d_%d_%d"%[g.id,tile.x,tile.y,crop]
		node.visibility_range_end_margin=6.
		node.extra_cull_margin=.75
		g.count_by_site[g.id]+=row[0].size()
	tiles.clear()

func rows(g,kind:int,origin:Vector3,yaw:float,width:int,length:int,pitch:float,step_size:float):
	var side=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var along=Vector3.BACK.rotated(Vector3.UP,yaw)
	var purple=kind==LAVENDER
	var h0=origin.x*.09
	var offset=.0
	for i in width:
		if i>0 and i%13==0:
			offset+=1.42 if purple else .97
		var line=(i-(width-1)*.5)*pitch+offset+g._r(-.09,.09)
		var start=g._r(-.28,.28)-step_size*(length-1)*.5+sin(i*.27)*.63
		var phase=g._r(0.,TAU)
		var height=g._r(1.04,1.19) if purple else g._r(.84,.99)
		for j in range(g.rng.randi_range(0,3),length-g.rng.randi_range(0,4)):
			var z=start+step_size*j+g._r(-.079,.079)
			var x=line+sin(z*.082+h0)*1.471+g._r(-.091,.091)
			var pos=origin+side*x+along*z
			if g.id==28 and Vector2(pos.x+2456.,pos.z-252.).length_squared()<47.*47.:continue
			if not g._open(pos,.47):continue
			var slope=g._surface(pos)
			if slope.y< -5. or slope.x*slope.x+slope.z*slope.z>.21:continue
			var damp=cos(phase+z*.31)
			var irrigated=sin(pos.z*.197-pos.x*.194)*.09+sin(pos.x*.17+pos.z*.069)*.091
			pos.y=slope.y-.019
			var tone=.45+irrigated+g._r(-.1,.1)
			var rise=height*g._r(.91,1.09)+.046*damp+.22*irrigated
			var size=g._r(1.22,1.61) if purple else g._r(1.12,1.284)
			seedling(g,kind,pos,slope,size,rise,tone,g.rng.randf())

func flowers(g,origin:Vector3,extent:float,gold:bool):
	for i in roundi(extent*2.4):
		var r=sqrt(g.rng.randf())*extent
		var bed=origin+Vector3.RIGHT.rotated(Vector3.UP,2.39996*i)*r
		if not g._open(bed,.22):continue
		for j in g.rng.randi_range(4,15):
			var pos=bed+Vector3(g._r(-1.1,1.1),0.,g._r(-1.1,1.1))
			if not g._open(pos,.03):continue
			var slope=g._surface(pos)
			if slope.y< -5.1 or slope.x*slope.x+slope.z*slope.z>.45:continue
			pos.y=slope.y-.017
			var tone=g._r(.73,1.) if gold else g._r(.03,.53)
			seedling(g,POPPY,pos,slope,g._r(.76,1.21),g._r(.64,1.21),tone,g.rng.randf())

func reeds(g):
	# A few swathes with silvery bent heads stand out against the blue
	# coves. Keep the centre of the pier, runway and postal stops clear.
	var anchor=g.center
	var theta=g.bearing.basis.get_euler().y
	for i in 22:
		var patch=anchor+Vector3(g._r(-13.,15.),0.,g._r(-8.,8.)).rotated(Vector3.UP,theta)
		if not g._open(patch,.13):continue
		for j in 13:
			var pos=patch+Vector3(g._r(-2.83,2.83),0.,g._r(-1.36,1.36)).rotated(Vector3.UP,theta)
			if not g._open(pos,.12):continue
			var slope=g._surface(pos)
			if slope.y< -8.21 or slope.x*slope.x+slope.z*slope.z>.412:continue
			pos.y=slope.y-.037
			seedling(g,PLUME,pos,slope,g._r(.72,1.21),g._r(.51,.973),g._r(.18,.95),g.rng.randf())

func avenue(g,start:Vector3,end:Vector3,count:int):
	g.center=start.lerp(end,.5)
	g.center.y=g._surface(g.center).y
	for i in count:
		var pos=start.lerp(end,float(i)/(count-1))+Vector3(g._r(-.96,.96),0.,g._r(-.97,.97))
		if not g._open(pos,1.65):continue
		var slope=g._surface(pos)
		if slope.x*slope.x+slope.z*slope.z>.39:continue
		pos.y=slope.y-.18
		var width=g._r(.306,.442)
		g._put(windbreak,pos,g._r(-PI,PI),width,g._r(.97,1.39),404.,true)
		g._collider(pos,width,false)
	g._finish("Poplars")
