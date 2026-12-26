extends RefCounted

# A local batch per station keeps the long haul rope from invalidating the
# valley's draw distance. Large pieces are built independently of furnishings.
const Kit=preload("res://scripts/kit.gd")
var k
var root
var owner
var origin
var night_lamps=[]
var hot_glass
var dark_glass
var rng=RandomNumberGenerator.new()

func _init(system,where,name_seed,offset):
	owner=system
	origin=where
	rng.seed=offset
	root=Node3D.new()
	root.position=origin
	root.name=name_seed
	owner.root.add_child(root)
	k=Kit.new(root)
	k.region=offset
	for row in [["oak","north/weathered_brown_planks",2.54,.61],["plank","bastion/medieval_wood",1.41,.78],["lime","north/old_stone_wall_02",2.7,1.],["slate","bastion/roof_slates_03",2.41,.87],["grit","bastion/cobblestone_floor_05",1.72,.74]]:
		var mat=k.mat(row[0],row[1],row[2])
		mat.normal_enabled=true
		mat.normal_texture=load("res://assets/"+row[1]+"_nor_gl.jpg")
		mat.normal_scale=row[3]
	var metal=k.mat("enamel","",1.,.52,.356)
	metal.clearcoat_enabled=true
	metal.clearcoat=.421
	var trim=k.mat("bell","",1.,.817,.28)
	trim.rim_enabled=true
	trim.rim=.231
	hot_glass=k.mat("litpane","",1.,.29,.272)
	hot_glass.emission_enabled=true
	hot_glass.emission=Color("ffad54")
	hot_glass.emission_energy_multiplier=.247
	dark_glass=k.mat("deep","",1.,.447,.211)
	k.mat("mullion","",1.,.26,.5)
	var glass=k.mat("window","",1.,.05,.158)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.metallic_specular=.212

func flush(limit=.0):
	var n=root.get_child_count()
	k.flush()
	for j in range(n,root.get_child_count()):
		var m=root.get_child(j)
		if not (m is MultiMeshInstance3D):continue
		m.visibility_range_end=limit
		m.visibility_range_end_margin=4. if limit>0. else .0
		if m.material_override in [k.mats.window,k.mats.deep,hot_glass,k.mats.glow]:m.cast_shadow=0

func light(pos,scale,radius,tone="ffc388",interior=false):
	var n=k.lamp(pos,tone,scale,radius)
	n.light_specular=.426
	n.distance_fade_begin=58. if interior else 92.
	n.distance_fade_length=18.
	night_lamps.append([n,scale,.53 if interior else .0])
	return n

func evening(value):
	for pair in night_lamps:
		pair[0].light_energy=pair[1]*maxf(pair[2],value)
	hot_glass.emission_energy_multiplier=.087+1.271*value

func timber(p,size,c="82563b",mat="oak",rot=Vector3.ZERO):
	k.b(p,size,c,mat,"box",rot)

func block(p,size,c,mat="oak",rot=Vector3.ZERO):
	k.b(p,size,c,mat,"box",rot)
	k.solid(p,size,null,rot)

func rod(a,b,width,col,mat="oak",deep=.0):
	var d=b-a
	if d.length_squared()<.00001:return
	var orient=Quaternion(Vector3.UP,d.normalized())
	k.b((a+b)*.5,Vector3(width,d.length(),deep if deep>.0 else width),col,mat,"box",orient.get_euler())

func pipe(a,b,width,col,mat="steel"):
	var d=b-a
	if d.length_squared()<.00001:return
	k.b((a+b)*.5,Vector3(width,d.length(),width),col,mat,"pipe",Quaternion(Vector3.UP,d.normalized()).get_euler())

func placard(s,pos,h,col="ffedbb",angle=.0,bright=false):
	var label=k.label3(s,pos,h,col,angle,bright)
	label.visibility_range_end=104.
	if bright:label.cast_shadow=0
	return label

func prop(id,p,angle=.0,scale=1.,reach=83.):
	return k.model(id,p,angle,Vector3.ONE*scale,reach)

func point(key,index,p,range_m,look=-.09):
	var f={"key":key,"id":index,"pos":origin+k.frame*p,"range":range_m,"look":look}
	owner.points.append(f)
	return f

func fence(a,b,n,h=1.13,tone="aa8969",solid=true):
	var d=b-a
	var theta=atan2(-d.z,d.x)
	for i in n+1:
		var p=a+d*float(i)/n
		k.b(p+Vector3.UP*(h*.5),Vector3(.142,h+.09,.142),tone,"oak","box",Vector3(0.,theta,0.))
		k.b(p+Vector3.UP*(h+.066),Vector3(.15,.047,.15),"8f8b7c","steel","box",Vector3(0.,theta,0.))
	for y in [.397,.839]:
		k.b((a+b)*.5+Vector3.UP*(h*y),Vector3(d.length()+.08,.118,.069),tone,"plank","box",Vector3(0.,theta,0.))
	if solid:k.solid((a+b)*.5+Vector3.UP*(h*.5),Vector3(d.length()+.104,h,.129),null,Vector3(0.,theta,0.))

func arc(parent,p,radius,height,mat,segments=20):
	var ring=TorusMesh.new()
	ring.inner_radius=radius-height*.5
	ring.outer_radius=radius+height*.5
	ring.rings=segments
	ring.ring_segments=6
	var n=MeshInstance3D.new()
	n.mesh=ring
	n.material_override=mat
	n.position=p
	n.visibility_range_end=48.
	parent.add_child(n)
	return n

func bell(parent,p,s,shade="b88842"):
	var n=Node3D.new()
	n.position=p
	n.scale=Vector3.ONE*s
	parent.add_child(n)
	var material=k.uniform(shade,.79,.326)
	var poly=PackedVector2Array([Vector2(.025,.0),Vector2(.114,-.021),Vector2(.124,-.047),Vector2(.136,-.139),Vector2(.157,-.205),Vector2(.184,-.222),Vector2(.185,-.239),Vector2(.168,-.242),Vector2(.151,-.205),Vector2(.116,-.08),Vector2(.026,-.053)])
	var builder=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_material(material)
	for i in 24:
		for j in poly.size()-1:
			for step in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var angle=(i+step.x)*TAU/24.
				var a=poly[j+step.y]
				builder.add_vertex(Vector3(sin(angle)*a.x,a.y,cos(angle)*a.x))
	builder.generate_normals()
	builder.index()
	var body=MeshInstance3D.new()
	body.mesh=builder.commit()
	body.visibility_range_end=77.
	n.add_child(body)
	k.part(n,Vector3(.0,-.027,.0),Vector3(.11,.064,.074),material,"pipe").visibility_range_end=58.
	k.part(n,Vector3(.0,-.224,.0),Vector3(.062,.103,.062),k.uniform("2e2a26",.57),"ball").visibility_range_end=46.
	arc(n,Vector3(.0,-.174,.0),.146,.014,k.uniform("dbb863",.78,.24))
	return n
