extends RefCounted
# All meshes share the lake datum. Expensive ornament is merged at bake time.
const DATA="res://assets/academy/meridian.land"
const FINISH={"stone":["castle_brick_01",4.7],"rock":["old_stone_wall_02",5.6],"slate":["roof_slates_03",3.2],"paving":["cobblestone_floor_05",3.7],"wood":["medieval_wood",2.4]}
const Actor=preload("res://scripts/neighbors_actor.gd")
var space=Node3D.new()
var below=Node3D.new()
var school
var mats={}
var g
var rings=[]
var flames=[]
var motes=[]
var crystal=[]
var hosts=[]
var books=[]
var magic_time=.0
var timer=.0
var root_center
var counts=0

func _init(controller):
	school=controller
	g=school.g
	root_center=school.ORIGIN
	space.name="StarTide"
	space.position=root_center
	school.w.root.add_child(space)
	below.name="SealedCistern"
	below.position=root_center
	below.visible=false
	school.w.root.add_child(below)
	_read()
	_sign("星   潮   学   院",Vector3(0,11.77,30.78),.013)
	_sign("回 声 书 库",Vector3(-23.6,7.34,16.52-12),.008)
	_sign("炼 金 教 室",Vector3(23.6,7.34,16.52-12),.008)
	_sign("星 轨 礼 堂",Vector3(0,8.05,5.02),.007)
	for x in [-1,1]:
		_sign("回 声 书 库" if x==-1 else "炼 金 教 室",Vector3(x*10.36,6.34,-11),.007,-x*PI/2.)
		_light(Vector3(x*6.42,5.,7.7),"ffb360",3.7,10.)
		_light(Vector3(x*4.3,4.3,-4.),"ffac54",4.,11.)
		_light(Vector3(x*4.6,4.4,-20.),"ffad59",4.1,12.)
		_light(Vector3(x*24.,4.6,-15.),"ffb05e" if x<0 else "66f6d9",5.,13.)
		_light(Vector3(x*24.,4.6,-3.),"ffba73",4.,13.)
		_light(Vector3(x*17.,3.,-11.),"ffae66",2.,8.)
		_light(Vector3(x*31.,3.,-14.),"ffc57f",2.9,11.)
		_light(Vector3(x*4.4,3.6,31.),"ffc875",5.,12.)
		_light(Vector3(x*9.1,2.52,19.),"ffc363",4.,11.)
		_light(Vector3(x*19.,2.2,15.6),"64f5ff",3.4,10.)
		_light(Vector3(x*30.,2.1,21.),"ffa752",4.,10.)
		_light(Vector3(x*4.8,5.8,-13.),"ffad52",4.,12.)
	_light(Vector3(23.6,2.2,-16.65),"5cffe3",2.,5.)
	_light(Vector3(0,6.,-27.),"62c8ff",6.,13.)
	_light(Vector3(0,2.7,18.),"75dfff",2.77,7.)
	_light(Vector3(0,46.6,-38.),"99dbff",3.1,12.)
	for i in 6:
		_light(Vector3(3.*(-1 if i%2 else 1),2.43,48.+i*17.),"ffa553",2.15,9.)
	_ornaments()
	_set_lamps()
	# Use animated adult residents from the project as visiting faculty.
	for i in 3:
		var actor=Actor.new(space,["marcus","arjun","olivia"][i],[1,2,0][i],school.HOSTS[i],[-.9,.7,-.78][i])
		actor.body.collision_layer=1
		actor.finish()
		hosts.append(actor)

func _material(key):
	if mats.has(key):return mats[key]
	if key=="whale":
		var material=ShaderMaterial.new()
		material.shader=preload("res://scripts/skywhale.gdshader")
		mats[key]=material
		return material
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	if FINISH.has(key):
		var prefix="res://assets/bastion/"+FINISH[key][0]
		m.albedo_texture=load(prefix+"_Diffuse.jpg")
		m.normal_texture=load(prefix+"_nor_gl.jpg")
		m.normal_enabled=true
		m.normal_scale=.84
		m.uv1_triplanar=true
		m.uv1_scale=Vector3.ONE/FINISH[key][1]
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness=.83
		if key=="slate":m.cull_mode=BaseMaterial3D.CULL_DISABLED
	elif key=="canvas":
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.roughness=.93
	elif key=="water":
		m.metallic=.36
		m.roughness=.094
	elif key=="trim":
		m.albedo_texture=load("res://assets/plastered_wall_03_Diffuse.jpg")
		m.normal_texture=load("res://assets/concrete_pavement_02_nor_gl.jpg")
		m.normal_enabled=true
		m.normal_scale=.35
		m.uv1_triplanar=true
		m.uv1_scale=Vector3.ONE*.53
		m.albedo_color=Color(1.52,1.44,1.32)
		m.roughness=.81
	elif key=="lit":
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled=true
		m.emission=Color("ffcfa3")
		m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier=1.38
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	elif key in ["iron","glass","gold"]:
		m.metallic=.54 if key!="glass" else .23
		m.roughness=.34 if key!="glass" else .14
	else:m.roughness=.81
	mats[key]=m
	return m

func _read(file=DATA,target=null):
	var f=FileAccess.open(file,FileAccess.READ)
	var header=f.get_32()
	var length=f.get_32()
	var h=JSON.parse_string(f.get_buffer(header).get_string_from_utf8())
	var bytes=f.get_buffer(f.get_length()-8-header).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	f.close()
	for desc in h.meshes:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		var a=desc[2]
		arrays[Mesh.ARRAY_VERTEX]=bytes.slice(int(a[0][0]),int(a[0][1])).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=bytes.slice(int(a[1][0]),int(a[1][1])).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR]=bytes.slice(int(a[2][0]),int(a[2][1])).to_color_array()
		arrays[Mesh.ARRAY_INDEX]=bytes.slice(int(a[3][0]),int(a[3][1])).to_int32_array()
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var node=MeshInstance3D.new()
		node.mesh=mesh
		node.name=desc[0]+"_"+desc[1]
		node.material_override=_material(desc[1])
		node.visibility_range_end=820 if desc[1] in ["slate","stone","trim","lit","rock"] else 255
		node.visibility_range_end_margin=18.
		if desc[1] in ["lit","glass","gold","paint","iron"]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if target:
			node.visibility_range_end=1850. if desc[1] not in ["lit","gold"] else 1290.
			target.add_child(node)
		else:
			if desc[0]=="cistern":below.add_child(node)
			else:space.add_child(node)
			counts+=1
	var body=StaticBody3D.new()
	if target:target.add_child(body)
	else:space.add_child(body)
	for hit in h.collision:
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(hit[3],hit[4],hit[5])
		shape.position=Vector3(hit[0],hit[1],hit[2])
		shape.rotation.y=hit[6]
		body.add_child(shape)
	for r in h.props:
		if target:detail(target,r[0],Vector3(r[1],r[2],r[3]),r[4],r[5])
		else:_prop(r)

func _prop(row):
	var obj=load("res://assets/"+row[0]+".glb").instantiate()
	var base=Node3D.new()
	base.position=Vector3(row[1],row[2],row[3])
	base.rotation.y=row[5]
	if row[2]< -2. and row[1]>0 and row[1]<30 and row[3]<12. and row[3]> -24.:below.add_child(base)
	else:space.add_child(base)
	base.add_child(obj)
	var bounds=AABB()
	var index=0
	for piece in obj.find_children("*","MeshInstance3D",true,false):
		var box=base.global_transform.affine_inverse()*piece.global_transform*piece.get_aabb()
		bounds=box if index==0 else bounds.merge(box)
		index+=1
		piece.visibility_range_end=270. if row[4]>5. else (53. if row[4]<1. else 102.)
		if row[4]<1.:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end_margin=7.
	if bounds.size.y>.01:
		var factor=row[4]/bounds.size.y
		obj.scale*=factor
		obj.position=(-(bounds.get_center()-Vector3.UP*bounds.size.y*.5)+obj.position)*factor

func detail(parent,asset,p,h,yaw=.0):
	var obj=load("res://assets/"+asset+".glb").instantiate()
	var holder=Node3D.new()
	holder.position=p
	parent.add_child(holder)
	holder.add_child(obj)
	var box=AABB()
	var first=true
	for part in obj.find_children("*","MeshInstance3D",true,false):
		var local=holder.global_transform.affine_inverse()*part.global_transform*part.get_aabb()
		box=local if first else box.merge(local)
		part.visibility_range_end=208. if h>3. else (92. if h>.71 else 39.)
		first=false
	if box.size.y>.001:
		var scale=h/box.size.y
		obj.scale*=scale
		obj.position=(obj.position-box.get_center()+Vector3.UP*box.size.y*.5)*scale
	holder.rotation.y=yaw
	return holder

func _light(p,color,energy,r):
	var node=OmniLight3D.new()
	node.position=p
	node.light_color=Color(color)
	node.light_energy=energy
	node.omni_range=r
	node.omni_attenuation=1.42
	node.distance_fade_enabled=true
	node.distance_fade_begin=35.
	node.distance_fade_length=22.
	node.light_specular=.34
	space.add_child(node)

func _sign(text,p,size,yaw=0.):
	var l=Label3D.new()
	l.text=text
	l.font=g.k.font
	l.font_size=65
	l.pixel_size=size
	l.outline_size=10
	l.outline_modulate=Color("211911")
	l.modulate=Color("ffe5a6")
	l.position=p
	l.rotation.y=yaw
	l.visibility_range_end=95.
	space.add_child(l)

func _ornaments():
	var brass=g.k.uniform("e7b45d",.51,.27,.31)
	var pearl=g.k.uniform("98f6ff",.07,.19,3.4)
	var amber=g.k.uniform("ffc169",.04,.33,3.1)
	for axis in [[Vector3(0,2.33,18),1.],[Vector3(0,4.72,-26.3),1.96],[Vector3(0,46.86,-38),2.33]]:
		for i in 3:
			var r=axis[1]*(1.-i*.21)
			var m=TorusMesh.new()
			m.inner_radius=r-.023
			m.outer_radius=r+.023
			m.rings=48
			m.ring_segments=6
			var hoop=MeshInstance3D.new()
			hoop.mesh=m
			hoop.material_override=brass
			hoop.position=axis[0]
			space.add_child(hoop)
			g.k.part(hoop,Vector3(r,0,0),Vector3.ONE*r*.16,pearl if i==1 else amber,"ball")
			rings.append(hoop)
		g.k.part(space,axis[0],Vector3.ONE*.39*axis[1],pearl,"ball")
	for j in 3:
		var stone=g.k.part(space,Vector3((j-1)*1.02,2.13,-26.45),Vector3(.26,.49,.26),brass,"pipe")
		crystal.append(stone)
	for i in 11:
		var leaf=Node3D.new()
		space.add_child(leaf)
		var page=g.k.uniform("f2cc8a",0.,.8,.42)
		for s in [-1,1]:
			g.k.part(leaf,Vector3(s*.146,0,0),Vector3(.32,.061,.413),g.k.uniform("954433"),"box",Vector3(0,0,s*.306))
			g.k.part(leaf,Vector3(s*.143,.045,0),Vector3(.289,.05,.369),page,"box",Vector3(0,0,s*.306))
		books.append(leaf)
	for i in 54:
		var pos=Vector3(4.76*sin(i*23.15),4.9+fposmod(i*2.419,5.04),1.-fposmod(i*4.01,29.))
		var orb=g.k.part(space,pos,Vector3(.097,.175,.097),amber,"ball")
		g.k.part(orb,Vector3(0,-1.24,0),Vector3(1.13,1.75,1.13),g.k.uniform("eed7a1",0.,.7,.25),"pipe")
		flames.append([orb,pos.y])
	var green=g.k.uniform("50ffd0",.0,.14,2.6)
	for i in 31:
		var sphere=g.k.part(space,Vector3(23.6,1.71,-16.63),Vector3.ONE*.033,green if i%3 else pearl,"ball")
		sphere.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motes.append(sphere)
	# Whorls of star dust in the open air above the observatory.
	var dust=MultiMesh.new()
	dust.transform_format=MultiMesh.TRANSFORM_3D
	dust.mesh=g.k.meshes.ball
	dust.instance_count=384
	var node=MultiMeshInstance3D.new()
	node.multimesh=dust
	node.material_override=pearl
	space.add_child(node)
	node.position=Vector3(0,45.,-38)
	for i in dust.instance_count:
		var angle=i*2.39996
		var p=Vector3(cos(angle),0,sin(angle))*(7.+fposmod(i*1.328,24.))+Vector3.UP*(sin(i*.067)*5.+i*.055)
		dust.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(.019+.042*absf(sin(i)))),p))
	rings.append(node)

func _set_lamps():
	for j in 3:
		crystal[j].material_override=g.k.uniform("6bffff",.21,.44,3.) if school.passed(j) else g.k.uniform("a17f47",.5,.38,.14)

func step(dt):
	var p=g.player.position-root_center
	if p.length_squared()>205.*205.:return
	timer+=dt
	if p.length_squared()>90.*90. and timer<.13:return
	var delta=timer
	timer=.0
	magic_time+=delta
	var t=magic_time
	for i in rings.size()-1:
		rings[i].rotation=Vector3(.77+i*1.71+t*.13,t*(.32+i*.016),t*.17+i*2.)
	rings.back().rotation.y=t*.032
	if p.length_squared()>78.*78.:return
	for i in hosts.size():
		var actor=hosts[i]
		var d=p.distance_squared_to(actor.node.position)
		if d>26.*26.:continue
		actor.attentive=d<16.
		actor.look(g.cam.global_position,delta)
		actor.step(delta,t,school.w.land.night,d<49.)
	for i in flames.size():flames[i][0].position.y=flames[i][1]+.26*sin(t*.66+i*4.)
	for j in crystal.size():crystal[j].rotation=Vector3(.37,t*.7,j*1.36)
	if p.distance_squared_to(Vector3(23.6,1.7,-16.63))<38.*38.:
		for i in motes.size():
			var k=fposmod(i*.331+t*(.31+.054*(i%6)),1.)
			var angle=TAU*(i*.272+k*.74)
			var r=.13+.21*sin(i*4.31)+k*.16
			motes[i].position=Vector3(23.6+cos(angle)*r,1.67+k*(1.+i%4*.42),-16.63+sin(angle)*r)
			motes[i].scale=Vector3.ONE*(.01+sin(k*PI)*(.028+.019*(i%3)))
	for i in books.size():
		var angle=i*2.32+t*.34
		books[i].position=Vector3(-23.6+2.3*sin(angle),2.6+i*.279+.34*sin(angle*3.),-16.6+1.93*cos(angle))
		books[i].rotation=Vector3(.3,angle+.3,.38*sin(angle))
