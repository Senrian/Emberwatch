extends RefCounted

# A single patch mesh supplies the stalks. The first cut beside the gate is
# separated so harvesting changes the view without rebuilding the whole field.
const PATCH=Vector3(29.511,.0,-12.754)
const STONE=Vector3(26.831,.0,-16.281)
const GATE=Vector3(28.114,.0,-14.678)
var town
var k
var bread
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var uv=PackedVector2Array()
var coords=PackedVector2Array()
var tris=PackedInt32Array()
var grain
var stone
var flour
var extra
var quern

func _init(room,b):
	town=room
	k=room.k
	bread=b
	rng.seed=167832
	k.at()
	_enclosure()
	_crop()
	_wheel()
	k.at()
	town.flush(122.)
	step()

func _vert(p,n,c,u,v,seed):
	vertices.append(p)
	normals.append(n)
	colors.append(c)
	uv.append(Vector2(u,v))
	coords.append(Vector2(p.y,seed))

func _blade(path,width,lean,tint,seed=.0):
	var first=vertices.size()
	for j in path.size():
		var t=float(j)/(path.size()-1)
		var span=(path[mini(path.size()-1,j+1)]-path[maxi(0,j-1)])
		var x=lean.rotated(Vector3.UP,t*.416)
		var nw=x.cross(span).normalized()
		if nw.y<.0:nw=-nw
		var c=tint*(.71+t*.376)
		_vert(path[j]-x*width[j],nw,c,.0,t,seed)
		_vert(path[j]+x*width[j],nw,c,1.,t,seed)
		if j>0:
			var i=first+(j-1)*2
			tris.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))

func _plant():
	var a=Vector3(rng.randf_range(-.251,.251),-.064,rng.randf_range(-.238,.238))
	var h=rng.randf_range(.781,1.232)
	var axis=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
	var wind=axis*rng.randf_range(.028,.138)+Vector3(.062,.0,.015)
	var b=a+Vector3.UP*(h*.411)+wind*.12
	var c=a+Vector3.UP*(h*.777)+wind*.43
	var d=a+Vector3.UP*h+wind
	var f=axis.rotated(Vector3.UP,PI*.5)
	var straw=Color("a9853b").srgb_to_linear().lerp(Color("ccb452").srgb_to_linear(),rng.randf())
	var ear=Color("c38e3a").srgb_to_linear().lerp(Color("f1c86a").srgb_to_linear(),rng.randf())
	for x in [axis,f]:_blade([a,b,c,d],[.0063,.0047,.0041,.003],x,straw)
	for j in 3:
		var dir=axis.rotated(Vector3.UP,1.763*j)
		var base=b.lerp(c,j*.431)
		var ridge=base+dir*.092+Vector3.UP*rng.randf_range(.117,.186)
		var tip=ridge+dir*.138+Vector3.UP*rng.randf_range(-.101,.069)
		_blade([base,ridge,tip],[.004,.013,.0001],dir.cross(Vector3.UP),straw)
	var head=Vector3.UP*rng.randf_range(.132,.197)+wind*.38
	for x in [axis,f]:
		_blade([d,d+head*.188,d+head*.764,d+head,d+head*1.362],[.005,.014,.012,.006,.0003],x,ear,1.)
		if rng.randf()<.713:
			for s in [-1.,1.]:
				var p=d+head*.581
				_blade([p,p+head*.511+x*s*.026],[.005,.0002],x,ear,1.)

func _crop():
	for i in 11:_plant()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=coords
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=tris
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var surface=ShaderMaterial.new()
	surface.shader=preload("res://scripts/alpine_rye.gdshader")
	mesh.surface_set_material(0,surface)
	# Checkerboard ranges thin distant ears gradually. The harvest patch
	# remains a separate draw call, regardless of the current distance.
	var batches=[[],[],[],[]]
	for x in 29:
		for z in 25:
			if x==14 or z==12:continue
			var p=Vector3(28.945+.472*x,.028,-20.341+.47*z)
			p+=Vector3(rng.randf_range(-.046,.046),.0,rng.randf_range(-.044,.044))
			var cut=x<4 and z>12 and z<18
			var scale=rng.randf_range(.881,1.056)
			var band=1 if cut else (2 if (x+z)%2==0 else (3 if x%2==0 else 0))
			batches[band].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(1.,scale,1.)),p))
	for index in batches.size():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=batches[index].size()
		for i in mm.instance_count:mm.set_instance_transform(i,batches[index][i])
		var n=MultiMeshInstance3D.new()
		n.multimesh=mm
		n.visibility_range_end=[99.,78.,55.,78.][index]
		n.visibility_range_end_margin=8.
		n.cast_shadow=0
		town.root.add_child(n)
		if index==1:grain=n
	for i in 91:
		var a=PATCH+Vector3(rng.randf_range(-.584,.99),.017,rng.randf_range(-1.093,.291))
		town.rod(a,a+Vector3(.014,rng.randf_range(.112,.239),.019),.009,"ceb56c","base")

func _enclosure():
	k.mat("grainbed","north/grass_ground",3.273)
	for x in [31.877,39.241]:
		for z in [-17.743,-11.599]:
			town.timber(Vector3(x,.016,z),Vector3(6.628,.054,5.811),"b79966","grainbed")
	town.fence(Vector3(28.114,.0,-21.622),Vector3(42.994,.0,-21.622),7,1.021)
	town.fence(Vector3(42.994,.0,-21.622),Vector3(42.994,.0,-7.574),7,.927)
	town.fence(Vector3(42.994,.0,-7.574),Vector3(28.114,.0,-7.574),7,.996)
	town.fence(Vector3(28.114,.0,-7.574),Vector3(28.114,.0,-13.374),3,.964)
	town.fence(Vector3(28.114,.0,-15.996),Vector3(28.114,.0,-21.622),3,.943)
	for s in [-1.,1.]:
		var p=GATE+Vector3(.0,1.462,s*1.311)
		town.timber(p,Vector3(.137,2.941,.142),"8a6135","oak")
		town.rod(p+Vector3.UP*.482,p+Vector3(.0,1.26,-.674*s),.113,"ab7847","oak")
		k.solid(p,Vector3(.144,2.902,.144))
	town.timber(GATE+Vector3.UP*2.827,Vector3(.163,.157,3.296),"7b5130","plank")
	town.timber(GATE+Vector3.UP*2.578,Vector3(.177,.453,2.068),"5a3a22","oak")
	town.placard("牧 谷    ·    麦 圃",GATE+Vector3(-.106,2.572,.0),.17,"ffda92",-PI*.5,true)
	town.prop("@wooden_lantern_01",GATE+Vector3(.0,2.013,-.911),.516,1.017,54.)
	town.light(GATE+Vector3(-.315,2.016,-.911),1.874,4.137,"ffb76a")
	var wildflowers=preload("res://scripts/alpine_gardens.gd").new()
	for j in 58:
		var basepoint=Vector3(rng.randf_range(28.21,42.58),.017,rng.randf_range(-8.52,-7.11))
		if j%3==0:basepoint=Vector3(28.07+rng.randf_range(-.332,.431),.023,rng.randf_range(-12.42,-8.357))
		wildflowers.add(Transform3D.IDENTITY,basepoint,rng.randf_range(.833,1.64),rng.randf()*TAU,[0,1,1,2,3][j%5])
	wildflowers.build(town.root)
	town.point("bake",4,Vector3(28.756,.987,-13.661),2.53,-.035)
	town.prop("+wicker_basket_01",Vector3(27.574,.046,-12.824),.776,.931,43.)
	town.timber(Vector3(28.015,1.214,-13.166),Vector3(.086,.261,.822),"572c1a","oak")
	town.placard("割 麦",Vector3(27.961,1.214,-13.166),.114,"ffdfad",-PI*.5,true)

func _wheel():
	k.at(STONE,-PI*.5)
	quern=Node3D.new()
	quern.transform=k.frame
	town.root.add_child(quern)
	town.timber(Vector3(.0,.743,.0),Vector3(1.814,.166,1.031),"a06e42","plank")
	for x in [-.754,.754]:
		for z in [-.341,.341]:
			town.timber(Vector3(x,.357,z),Vector3(.154,.753,.164),"7d512f","oak")
		town.timber(Vector3(x,.267,.0),Vector3(.094,.107,1.046),"9b6d43","plank")
	town.timber(Vector3(.0,.384,.048),Vector3(1.642,.103,.176),"925e39","oak")
	k.solid(Vector3(.0,.449,.0),Vector3(1.818,.877,1.05))
	k.b(Vector3(.0,.896,.0),Vector3(.859,.178,.859),"9a8770","grit","round")
	k.solid(Vector3(.0,1.043,.0),Vector3(.624,.441,.612))
	stone=Node3D.new()
	stone.position=Vector3(.0,1.081,.0)
	quern.add_child(stone)
	var stone_mat=k.mats.grit.duplicate()
	stone_mat.vertex_color_use_as_albedo=false
	stone_mat.albedo_color=Color("beac8f")
	stone_mat.uv1_world_triplanar=false
	stone_mat.uv1_scale=Vector3.ONE*1.493
	k.part(stone,Vector3.ZERO,Vector3(.762,.191,.762),stone_mat,"round")
	town.arc(stone,Vector3(.0,.057,.0),.381,.018,k.uniform("554a3a",.622,.367),36)
	town.arc(stone,Vector3(.0,-.042,.0),.383,.023,k.uniform("46392a",.583,.542),36)
	k.part(stone,Vector3(.0,.099,.0),Vector3(.139,.011,.138),k.uniform("362317"),"round")
	k.part(stone,Vector3(-.278,.173,.0),Vector3(.049,.26,.046),k.uniform("986039"),"round")
	k.part(stone,Vector3(-.278,.304,.0),Vector3(.079,.084,.077),k.uniform("ae7343"),"ball")
	for i in 14:
		var angle=TAU*i/14.
		var p=Vector3(.221,.095,.0).rotated(Vector3.UP,angle)
		k.part(stone,p,Vector3(.228,.003,.006),k.uniform("846846"),"box",Vector3(.0,angle+.277,.0))
	town.prop("+wooden_bowl_01",Vector3(.623,.832,.122),.314,1.292,36.)
	flour=k.part(quern,Vector3(.621,.893,.116),Vector3(.263,.136,.269),k.uniform("edd5a1"),"ball")
	extra=Node3D.new()
	quern.add_child(extra)
	for i in 18:
		var p=Vector3(rng.randf_range(-.041,.041),.106,rng.randf_range(-.04,.041))
		k.part(extra,p,Vector3(.024,.017,.018),k.uniform("d4a85a"),"ball")
	town.placard("手 摇 石 磨",Vector3(.0,.724,.542),.106,"ffe4b3",.0,true)
	town.point("bake",5,Vector3(.0,1.193,.11),2.138,.284)
	town.prop("+wooden_bucket_02",Vector3(-.564,.826,-.107),.192,.934,39.)
	town.light(Vector3(.203,1.823,.48),.931,2.41,"ffdba6",true)
	town.timber(Vector3(-.807,1.041,-.376),Vector3(.087,2.131,.111),"715337","oak")
	town.timber(Vector3(-.807,2.054,-.143),Vector3(.095,.108,.664),"9d6445","oak")
	town.prop("@wooden_lantern_01",Vector3(-.807,1.532,.092),.247,.991,34.)
	town.light(Vector3(-.806,1.817,.153),1.106,2.713,"ffba6d")
	k.at()

func step():
	grain.visible=bread.harvest_day!=bread.a.w.night_count
	var portion=1.-bread.grind/4.
	stone.rotation.y=(portion-.077*sin(TAU*portion))*TAU*3.
	extra.visible=bread.grind>.0
	extra.position.y=stone.position.y
	flour.visible=bread.grind>.0 or bread.extra
	flour.scale.y=.028+.117*portion
