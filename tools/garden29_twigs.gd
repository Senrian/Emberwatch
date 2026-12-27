extends SceneTree
# Small 3D leaves and pear blossoms on the existing oak twig cards.
# godot --headless --script res://tools/garden29_twigs.gd
var rng=RandomNumberGenerator.new()
var v=PackedVector3Array()
var n=PackedVector3Array()
var st=PackedVector2Array()
var hue=PackedColorArray()
var idx=PackedInt32Array()
var middle=PackedInt32Array()
var keep=true
var level=0
const U=Vector3.UP

func _initialize():
	rng.seed=31780119
	var oak=load("res://assets/north/grove_1.res")
	var data=oak.surface_get_arrays(1)
	var tips=data[Mesh.ARRAY_VERTEX]
	var sample=oak.surface_get_material(1).albedo_texture.get_image()
	if sample.is_compressed():sample.decompress()
	for kind in 2:
		level=0
		for i in range(0,tips.size(),4):
			# Locate low branch ends and sample opaque parts of the leaf card.
			var stem=tips[i]
			if stem.y>8.73 or rng.randf()>.48:continue
			var point=stem
			for j in 13:
				var uv=Vector2(rand(.08,.92),rand(.13,.81))
				if sample.get_pixelv(Vector2i(uv*Vector2(sample.get_size()))).a<.43:continue
				point=tips[i+1].lerp(tips[i],uv.y).lerp(tips[i+3].lerp(tips[i+2],uv.y),uv.x)
				break
			if point==stem:continue
			var sun=rand(.57,.98)
			var count=2
			for j in count:
				keep=j==0
				var axis=spin(rand(-PI,PI))
				var up=(U*rand(-.28,1.31)+axis).normalized()
				var bud=point+axis*rand(.021,.116)+U*rand(-.05,.05)
				if kind==0:maple(bud,up,rand(.061,.105),sun)
				else:pear(bud,up,rand(.043,.072),sun)
		save(["maple_tips","pear_tips"][kind])
		for litter in 2:
			level=1+litter
			var count=(1 if litter else (24 if kind else 13))
			for j in count:
				keep=j%3==0
				var r=rand(.0,.75)
				var a=j*2.399963
				var p=spin(a)*r+U*rand(.004,.023) if litter==0 else Vector3.ZERO
				var axis=(U+spin(rand(.0,TAU))*rand(.09,.38)).normalized()
				if kind==0:maple(p,axis,rand(.061,.096),rand(.43,.94))
				else:petal(p,axis,rand(.021,.034),rand(.66,.97))
			save((["maple","pear"][kind])+("_drift" if litter else "_litter"))
	quit()

func save(name:String):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_COLOR]=hue
	data[Mesh.ARRAY_TEX_UV]=st
	data[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.014:middle} if level!=2 else {})
	var status=ResourceSaver.save(mesh,"res://assets/garden29/"+name+".res",ResourceSaver.FLAG_COMPRESS)
	print(name," ",status," ",idx.size()/3," triangles, ",middle.size()/3," distant")
	v.clear()
	n.clear()
	hue.clear()
	st.clear()
	idx.clear()
	middle.clear()

func rand(a:float,b:float)->float:return rng.randf_range(a,b)
func spin(t:float)->Vector3:return Vector3(cos(t),.0,sin(t))

func point(p:Vector3,normal:Vector3,light:float,s:float,t:float,k:float)->int:
	v.append(p)
	n.append(normal.normalized())
	hue.append(Color(light,k,s,t))
	st.append(Vector2(s,t))
	return v.size()-1

func tri(a:int,b:int,c:int):
	idx.append(a)
	idx.append(b)
	idx.append(c)
	if keep:
		middle.append(a)
		middle.append(b)
		middle.append(c)

func maple(p:Vector3,up:Vector3,r:float,lum:float):
	var along=up.cross(Vector3(.91,.0,.27)).normalized().rotated(up,rand(-PI,PI))
	var side=up.cross(along)
	var tint=rand(.04,.99)
	var center=point(p,up,lum*.61,.5,.48,tint)
	var start=0
	var last=0
	# A palm divided into seven curling, serrated lobes.
	for j in 7:
		var angle=(j-3)*.733
		var size=[.49,.72,.94,1.,.95,.72,.51][j]*r*rand(.91,1.1)
		for t in 6:
			var a=angle+[.35,.23,.17,.0,-.17,-.23][t]
			var rot=2.*angle-a
			var radial=[.29,.68,.58,1.,.58,.68][t]
			var dir=along*cos(rot)+side*sin(rot)
			var d=dir*radial*size+up*size*(radial-.51)*.194
			var value=point(p+d,up-.35*dir,lum*lerpf(.73,1.,radial),.5+.46*d.dot(side)/r,.45+.45*d.dot(along)/r,tint)
			if start==0:start=value
			else:tri(center,last,value)
			last=value
	tri(center,last,start)
	if level!=0:
		var a=point(p-side*r*.012,up,lum*.43,.5,.46,tint)
		var b=point(p-along*r*.63,up,lum*.56,.49,.24,tint)
		var c=point(p+side*r*.019,up,lum*.57,.49,.24,tint)
		tri(a,b,c)

func lobe(p:Vector3,up:Vector3,axis:Vector3,r:float,lum:float):
	var side=up.cross(axis)
	var center=point(p,up,lum*.87,.5,.0,.66)
	var last=0
	for j in 7:
		var angle=(j-3)*.745
		var edge=.622+.38*cos(angle)
		var lift=.18-.07*cos(angle*2.03)+.18*edge
		var off=axis*r*edge+side*r*.37*sin(angle)+up*lift*r
		var k=point(p+off,up-side*.42*sin(angle)-axis*.19,lum,.5+.42*sin(angle),edge,.66)
		if j>0:tri(center,last,k)
		last=k

func pear(p:Vector3,up:Vector3,size:float,lum:float):
	var along=up.cross(Vector3(.87,.17,.24)).normalized()
	for i in 5:
		var axis=along.rotated(up,TAU*i/5.)
		lobe(p,up,axis,size,lum)
		var a=point(p+axis*size*.19,up,lum,.0,.0,.08)
		var b=point(p+along.rotated(up,TAU*(i+1)/5.)*size*.19,up,lum,.0,.0,.08)
		var c=point(p+up*size*.29,up,lum,.0,.0,.08)
		tri(a,b,c)

func petal(p:Vector3,up:Vector3,size:float,lum:float):
	var edge=spin(rand(-PI,PI))
	var along=up.cross(edge).normalized()
	lobe(p,up,along,size,lum)
