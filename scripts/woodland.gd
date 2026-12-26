extends RefCounted
const DIR="res://assets/north/"
var env
var root
var rng=RandomNumberGenerator.new()
var batches={}
var near={}
var patches={}
var distant=[]
var meshes=[]
var details=[]
var center=Vector2i(999,999)
var body_bin={}
var grass_bin={}
var shape_tree=CylinderShape3D.new()
var shape_stone=SphereShape3D.new()
var blade
var grass_nodes=[]
var visited=0
var rr=RandomNumberGenerator.new()

func _init(land):
	env=land
	root=env.root
	rng.seed=8471
	shape_tree.radius=.248
	shape_tree.height=6.
	shape_stone.radius=.55
	for i in 4:
		meshes.append(load(DIR+"grove_"+str(i)+".res"))
		var flat=QuadMesh.new()
		flat.size=Vector2.ONE*[19.,17.,17.,16.][i]
		flat.center_offset.y=flat.size.y*.47
		var mat=ShaderMaterial.new()
		mat.shader=load("res://scripts/distant.gdshader")
		mat.set_shader_parameter("canopy",load(DIR+"stand_"+str(i)+".png"))
		flat.material=mat
		distant.append(flat)
	for name in ["boulder_01","rock_moss_set_01","coast_rocks_02","flower_gazania","flower_heliophila","fern_02","sedge"]:
		var obj=load(DIR+name+".glb").instantiate()
		var leaf=obj.find_children("*","MeshInstance3D",true,false)[0]
		meshes.append(leaf.mesh)
		obj.free()
	blade=blade_mesh()
	make_groves()
	
func forbidden(x,z):
	if absf(x)<232 and absf(z)<232:return true
	if x>274 and x<421 and z> -490 and z<252:return true
	if absf(x)<585 and z< -1245 and z> -1580:return true
	return false
	
func make_groves():
	for index in 119000:
		var x=rng.randf_range(-2250,2250)
		var z=rng.randf_range(-2230,2140)
		if forbidden(x,z) or env.trail(x,z)<8.3:continue
		var h=env.height(x,z)
		if h< -7.75 or h>382:continue
		var forest=env.noise.get_noise_2d(x,z)
		var size=env.noise.get_noise_2d(z*2.31,x*2.31)
		var slope=absf(env.height(x+2.,z)-h)+absf(env.height(x,z+2.)-h)
		var id=0
		var scale=rng.randf_range(.55,1.19)
		if slope>1.49 or h>233 or h< -3.5 or rng.randf()<.095:
			if rng.randf()<.72:continue
			id=4 if rng.randf()<.75 else 5
			if h< -4 and rng.randf()<.6:id=6
			scale*=rng.randf_range(1.1,5.4) if id==4 else (.32 if id==6 else 1.1)
		else:
			var cover=forest*1.5+.47*size-.05
			if z< -1220 or h>175:cover-=.25
			if cover<rng.randf_range(-.24,.36):continue
			id=0 if z< -581 or h>96 else (2 if x< -490 or z>817 or size>.25 else 1)
			if id==0 and z< -978:id=3
			scale*=1.+size*.36
		var p=Vector2(x,z)
		var skip=false
		for j in range(1,env.SITES.size()):
			if p.distance_squared_to(env.SITES[j])<pow(env.RADII[j]*.83,2):
				skip=true
				break
		if skip:continue
		add(id,Vector3(x,h,z),scale)
	# Hand-placed breaks in the canopy protect the starting sight lines.
	for j in range(1,env.SITES.size()):
		if j in [1,12,14,15]:continue
		var o=env.SITES[j]
		for i in range(31):
			var q=o+Vector2.RIGHT.rotated(i*.47)*rng.randf_range(.75,1.44)*env.RADII[j]
			if env.trail(q.x,q.y)<7:continue
			var h=env.height(q.x,q.y)
			if h< -1:continue
			var id=0 if q.y< -645 else (2 if q.x< -470 else 1)
			add(4 if i%5==0 else id,Vector3(q.x,h,q.y),rng.randf_range(.54,1.03))
	for key in batches:
		var group=batches[key]
		var origin=Vector3(key.x*160+80,0,key.y*160+80)
		var id=key.z
		var distance=174 if not env.g.fast else 125
		if id<4:
			draw_field(meshes[id],group,origin,0,distance)
			draw_field(distant[id],group,origin,distance,1510,false)
		else:draw_field(meshes[id],group,origin,0,553)
	batches.clear()

func add(id,pos,s):
	var key=Vector3i(floori(pos.x/160.),floori(pos.z/160.),id)
	if not batches.has(key):batches[key]=[]
	var p=pos-Vector3(key.x*160+80,0,key.y*160+80)
	p.y-=s*(.17 if id<4 else .16)
	var stretch=Vector3.ONE*s
	if id<4:stretch.y*=rng.randf_range(.87,1.2)
	var b=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled_local(stretch)
	batches[key].append(Transform3D(b,p))
	if id<5:
		var tile=Vector2i(floori(pos.x/24.),floori(pos.z/24.))
		if not near.has(tile):near[tile]=[]
		near[tile].append([pos,s,id==4])
	visited+=1
	
func draw_field(mesh,items,origin,start,stop,shadow=true,parent=null):
	if items.size()==0:return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=items.size()
	for j in items.size():mm.set_instance_transform(j,items[j])
	var node=MultiMeshInstance3D.new()
	node.position=origin
	node.multimesh=mm
	node.visibility_range_begin=start
	node.visibility_range_end=stop
	node.visibility_range_end_margin=2.
	if not shadow:node.cast_shadow=0
	(parent if parent else root).add_child(node)
	return node

func blade_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 22:
		var a=Vector3(rng.randf_range(-.38,.38),-.08,rng.randf_range(-.38,.38))
		var b=Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(0,TAU))
		var top=a+Vector3.UP*rng.randf_range(.155,.386)+b*rng.randf_range(.02,.24)
		var side=b.cross(Vector3.UP)*rng.randf_range(.006,.019)
		var color=Color("435421").lerp(Color("899943"),rng.randf_range(.03,.94)).srgb_to_linear()
		for i in 3:
			st.set_color(color)
			st.set_normal(Vector3.UP)
			st.set_uv([Vector2(0,1),Vector2(1,1),Vector2(.5,0)][i])
			st.add_vertex([a-side,a+side,top][i])
	var m=ShaderMaterial.new()
	m.shader=load("res://scripts/meadow.gdshader")
	st.set_material(m)
	return st.commit()

func step(pos,high):
	if high:
		center=Vector2i(999,999)
		for p in grass_bin.values():p.visible=false
		return
	var cell=Vector2i(floori(pos.x/24.),floori(pos.z/24.))
	if cell==center:return
	center=cell
	for dict in [body_bin,grass_bin]:
		for key in dict.keys():
			if abs(key.x-cell.x)>2 or abs(key.y-cell.y)>2:
				dict[key].queue_free()
				dict.erase(key)
	for node in grass_bin.values():node.visible=true
	for i in range(-2,3):
		for j in range(-2,3):
			var q=cell+Vector2i(i,j)
			if near.has(q) and not body_bin.has(q):
				var body=StaticBody3D.new()
				root.add_child(body)
				body_bin[q]=body
				for item in near[q]:
					var cs=CollisionShape3D.new()
					cs.shape=shape_stone if item[2] else shape_tree
					cs.position=item[0]+Vector3.UP*item[1]*(.21 if item[2] else 2.89)
					cs.scale=Vector3.ONE*item[1]
					body.add_child(cs)
			if not grass_bin.has(q):lawn(q)

func lawn(tile):
	var layer=Node3D.new()
	grass_bin[tile]=layer
	root.add_child(layer)
	var o=Vector3(tile.x*24+12,0,tile.y*24+12)
	if env.height(o.x,o.z)< -10 or o.z< -1230:return
	rr.seed=posmod(tile.x*71381+tile.y*37479,8932093)
	var groups=[[],[],[],[],[]]
	var clearings=[]
	var sites=env.world.get("places")
	if sites:
		for r in sites.no_grass:
			if r[0].distance_to(Vector2(o.x,o.z))<17.+sqrt(r[1]):clearings.append(r)
	var patch=env.noise.get_noise_2d(o.z*3.47,o.x*3.47)
	for i in (284 if env.g.fast else 682):
		var x=o.x+rr.randf_range(-12,12)
		var z=o.z+rr.randf_range(-12,12)
		if absf(x)<220 and absf(z)<220:continue
		if x>304 and x<356 and absf(z)<219:continue
		var skip=false
		for r in clearings:
			if r[0].distance_squared_to(Vector2(x,z))<r[1]:
				skip=true
				break
		if skip:continue
		if env.trail(x,z)<4. or (absf(x)<575 and z< -1250):continue
		var h=env.height(x,z)
		if h>146 or h< -4.4:continue
		var density=env.noise.get_noise_2d(x*19,z*19)
		if density< -.36:continue
		var item=0
		var chance=rr.randf()
		if chance<.026 and density>.01:item=1 if patch>.02 else 2
		elif chance<.048 and patch>0. and density>.2:item=3
		elif chance<.094:item=4
		var scale=rr.randf_range(.55,1.52)*clampf(1.03+density,.27,1.75)
		var m=Basis(Vector3.UP,rr.randf_range(-PI,PI)).scaled_local(Vector3.ONE*scale)
		groups[item].append(Transform3D(m,Vector3(x,h-.02,z)-o))
	for idx in 5:
		draw_field(blade if idx==0 else meshes[6+idx],groups[idx],o,0,62,false,layer)
