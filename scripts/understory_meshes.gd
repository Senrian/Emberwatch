extends RefCounted
# Immutable prototypes for the local layers. No state from this generator
# is used to choose the positions of trees, rocks or collision shapes.
enum { GRASS, DAISY, STAR, FERN, SEDGE, STONE, LOG, LEAVES, NEEDLES, OAK, BIRCH, PINE, RUBBLE }
var meshes=[]
var soft=[]
var wind=[]
var bands={}
var dice=RandomNumberGenerator.new()

func _init(sources,quality):
	dice.seed=3787183
	var grass=_material(preload("res://scripts/meadow.gdshader"))
	bands[grass]=Vector2(35.,47.)
	soft.append(grass)
	var felt=_material(preload("res://scripts/understory_sward.gdshader"))
	felt.set_shader_parameter("sedge",sources[10].surface_get_material(0).albedo_texture)
	bands[felt]=Vector2(19.,29.)
	soft.append(felt)
	meshes.append(_tuft(grass,felt))
	var bloom=_material(preload("res://scripts/understory_bloom.gdshader"))
	bloom.set_shader_parameter("petals",sources[7].surface_get_material(0).albedo_texture)
	bands[bloom]=Vector2(29.,37.)
	soft.append(bloom)
	meshes.append(_flower(bloom,false))
	meshes.append(_flower(bloom,true))
	for j in [2,3]:
		var m=sources[j+7].duplicate()
		var old=m.surface_get_material(0)
		var sprout=_material(preload("res://scripts/understory_herbs.gdshader"))
		sprout.set_shader_parameter("color_map",old.albedo_texture)
		sprout.set_shader_parameter("normal_map",old.normal_texture)
		sprout.set_shader_parameter("roughness_map",old.roughness_texture)
		sprout.set_shader_parameter("species",j)
		bands[sprout]=Vector2(31.,41.)
		soft.append(sprout)
		m.surface_set_material(0,sprout)
		meshes.append(m)
	meshes.append(sources[4])
	meshes.append(sources[11])
	var floor_mat=_material(preload("res://scripts/understory_litter.gdshader"))
	floor_mat.set_shader_parameter("foliage",load("res://assets/models/tree_small_02_tree_small_02_leaves_diff-tree_small_02_leaves_alpha.jpg"))
	build_litter(false,floor_mat)
	build_litter(true,floor_mat)
	for j in [1,2,0]:
		var sprig=_material(preload("res://scripts/understory_shrub.gdshader"))
		var leaves=sources[j].surface_get_material(1).get_shader_parameter("foliage")
		sprig.set_shader_parameter("sprig",leaves)
		sprig.set_shader_parameter("first",Color(["839488","7e9b60","b9a474"][j]))
		sprig.set_shader_parameter("second",Color(["627d83","c3954f","d26840"][j]))
		sprig.set_shader_parameter("conifer",j==0)
		bands[sprig]=Vector2(82.,107.)
		meshes.append(_sapling(sprig,j==0))
	meshes.append(sources[5])
	set_quality(quality)

func set_quality(fast:bool):
	for mat in bands:
		mat.set_shader_parameter("reach",bands[mat].x if fast else bands[mat].y)

func _material(shader:Shader):
	var m=ShaderMaterial.new()
	m.shader=shader
	wind.append(m)
	return m

func _r(a:float,b:float)->float:
	return dice.randf_range(a,b)

func _vertex(st:SurfaceTool,p:Vector3,n:Vector3,uv:Vector2,color:Color):
	st.set_uv(uv)
	st.set_color(color)
	st.set_normal(n)
	st.add_vertex(p)

func _tuft(mat,under):
	# Short leaves use three joints. Only the steepest part and the stalk
	# survive the last two levels of detail.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var felt=SurfaceTool.new()
	felt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var medium=PackedInt32Array()
	var low=PackedInt32Array()
	var verts=0
	for i in 54:
		var offset=Vector3.RIGHT.rotated(Vector3.UP,(i%9)*2.3999)*(.11+.044*(i%9))
		var start=offset+Vector3(_r(-.126,.126),-.029,_r(-.126,.126))
		var direction=Vector3.FORWARD.rotated(Vector3.UP,_r(0.,TAU))
		var edge=direction.cross(Vector3.UP)
		var ears=i%21==0
		var length=_r(.34,.56) if ears else _r(.119,.414)
		var reach=_r(.04,.13) if ears else _r(.106,.32)
		var width=_r(.002,.004) if ears else _r(.0035,.0086)
		var fold=_r(-.72,.72)
		var tip=start+Vector3.UP*length+direction*reach
		var norm=(Vector3.UP+direction*_r(.19,.51)).normalized()
		var c=Color(_r(.19,.93),dice.randf(),0.,1.)
		for j in 3:
			var f=j/3.
			var p=start+direction*reach*f*f+Vector3.UP*(length*f+reach*.21*sin(f*PI))
			var side=edge.rotated(Vector3.UP,fold*f)*width*(1.-f*f*.75)
			_vertex(st,p-side,norm,Vector2(0,f),c)
			_vertex(st,p+side,norm,Vector2(1,f),c)
		_vertex(st,tip,norm,Vector2(.5,1.),c)
		for index in [0,2,1,2,3,1,2,4,3,4,5,3,4,6,5]:st.add_index(verts+index)
		if i%3!=2 or ears:
			for index in [0,4,1,4,5,1,4,6,5]:medium.append(verts+index)
		if i%2==0 or ears:
			for index in [0,6,1]:low.append(verts+index)
		verts+=7
		if not ears:continue
		var plume=tip+direction*.051+Vector3.UP*_r(.081,.159)
		for n in 2:
			var side=edge.rotated(Vector3.UP,n*1.44)*.029
			for k in [0,1,2,2,1,3]:
				var v=0. if k<2 else 1.
				var u=float(k%2)
				var p=tip.lerp(plume,v)+(u-.5)*side*2.
				_vertex(felt,p,norm,Vector2(.484+.096*u,.575-.263*v),Color(_r(.43,.82),1.,1.,1.))
	# A curved basal layer connects adjoining clumps. The four patches are
	# taken from the same grass sheet as the existing wild sedge.
	var species=[Rect2(.197,.745,.298,.134),Rect2(.586,.759,.222,.091),Rect2(.242,.89,.254,.091),Rect2(.575,.876,.217,.112)]
	for i in 9:
		var uv:Rect2=species[i%4]
		var angle=i*2.3999
		var dir=Vector3.FORWARD.rotated(Vector3.UP,angle)
		var start=dir*_r(.19,.65)-Vector3.UP*.014
		var edge=dir.cross(Vector3.UP)
		var length=_r(.125,.26)
		var width=_r(.36,.56)
		var tone=_r(.26,.95)
		var normal=(Vector3.UP+dir*.37).normalized()
		for segment in 2:
			for k in [0,1,2,2,1,3]:
				var v=0. if k<2 else 1.
				var u=float(k%2)*.5+segment*.5
				var point=start+edge*(u-.5)*width+Vector3.UP*length*v
				point+=dir*(v*.069+(.5-absf(u-.5))*.12)
				_vertex(felt,point,normal,uv.position+uv.size*Vector2(u,1.-v),Color(tone,v,0.,1.))
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{.018:medium,.041:low})
	m.surface_set_material(0,mat)
	felt.index()
	felt.set_material(under)
	felt.commit(m)
	return m

func _flower(mat,bells:bool):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green=Color(.71,.5,.0)
	for i in (3 if bells else 5):
		var across=Vector3.FORWARD.rotated(Vector3.UP,i*2.3999)
		var base=across*_r(.056,.23)-Vector3.UP*.023
		var top=base+across*_r(.03,.112)+Vector3.UP*(_r(.42,.66) if bells else _r(.28,.47))
		var mid=base.lerp(top,.51)-across*.017
		_twig(st,base,mid,.0048)
		_twig(st,mid,top,.0036)
		for j in 7:
			var stem=base.lerp(mid,j*.13)
			var axis=across.rotated(Vector3.UP,j*2.3999)
			var side=axis.cross(Vector3.UP)*_r(.011,.021)
			var end=stem+axis*_r(.076,.19)+Vector3.UP*_r(.039,.091)
			var ridge=stem.lerp(end,.47)+Vector3.UP*.033
			for p in [stem,ridge-side,ridge,ridge,ridge-side,end,stem,ridge,ridge+side,ridge,ridge+side,end]:
				_vertex(st,p,(Vector3.UP+axis*.42).normalized(),Vector2.ZERO,green)
		if bells:
			# The flower spike tapers and changes hue towards its buds.
			for j in 28:
				var t=j/28.
				var a=top-Vector3.UP*(1.-t)*.214
				var axis=across.rotated(Vector3.UP,j*2.3999)
				var b=a+axis*(.039-.023*t)+Vector3.UP*.024
				var side=axis.cross(Vector3.UP)*(.017-.008*t)
				var center=a.lerp(b,.53)+Vector3.UP*.008
				var c=Color(_r(.59,.96),t,.7)
				for p in [a,center-side,center,center,center-side,b,a,center,center+side,center,center+side,b]:
					_vertex(st,p,axis,Vector2.ZERO,c)
		else:
			# A low, cupped capitulum, lifted at the centre over a short stem.
			var n=(Vector3.UP+across*_r(.19,.78)).normalized()
			var d=n.cross(Vector3.FORWARD).normalized()
			var radius=_r(.044,.072)
			var color=Color(.73,.5,.22)
			var uv=Vector2(.184,.821) if i%2==0 else Vector2(.51,.854)
			var span=.159 if i%2==0 else .128
			for j in 14:
				var a=j*TAU/14.
				var b=(j+1)*TAU/14.
				var p=top+d.rotated(n,a)*radius+n*.014
				var q=top+d.rotated(n,b)*radius+n*.014
				_vertex(st,top,n,uv,color)
				_vertex(st,p,n,uv+Vector2.RIGHT.rotated(a)*span,color)
				_vertex(st,q,n,uv+Vector2.RIGHT.rotated(b)*span,color)
	st.index()
	st.set_material(mat)
	return st.commit()

func build_litter(conifer,mat):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade=Color("694a2e").srgb_to_linear()
	var light=Color("bb8538").srgb_to_linear()
	for i in (93 if conifer else 29):
		var p=Vector3(_r(-.59,.59),_r(.012,.023),_r(-.59,.59))
		var dir=Vector3.FORWARD.rotated(Vector3.UP,_r(0.,TAU))
		var side=dir.cross(Vector3.UP)
		var n=(Vector3.UP+side*_r(-.45,.45)).normalized()
		var c=shade.lerp(light,_r(.0,.76))
		if conifer or i%6==0:
			var end=p+dir*_r(.062,.166)
			var r=side*_r(.0016,.0033)
			_vertex(st,p-r,n,Vector2.ZERO,c)
			_vertex(st,p+r,n,Vector2.ZERO,c)
			_vertex(st,end+Vector3.UP*.006,n,Vector2.ZERO,c*.87)
		else:
			var length=_r(.081,.161)
			var width=length*_r(.246,.36)
			var axis=dir*length
			var uv=Vector2(.402,.464) if i%2 else Vector2(.416,.812)
			for s in [-1.,1.]:
				var normal=(Vector3.UP-side*s*.28).normalized()
				for k in [0,1,2,2,1,3]:
					var t=float(k%2)
					var d=0. if k<2 else s
					var v=p+axis*t+side*width*d+Vector3.UP*(.009*absf(d))
					var mapped=uv+Vector2(-.153*t,.041*d)
					_vertex(st,v,normal,mapped,c*(.89 if d!=0. else 1.16))
	st.set_material(mat)
	meshes.append(st.commit())

func _twig(st:SurfaceTool,start:Vector3,end:Vector3,diameter:float):
	var axis=(end-start).normalized()
	var tangent=axis.cross(Vector3.RIGHT).normalized()*diameter
	for i in 4:
		var a=tangent.rotated(axis,i*PI*.5)
		var b=tangent.rotated(axis,(i+1)*PI*.5)
		for idx in [0,1,2,2,1,3]:
			var side=a if idx<2 else b
			var p=start+side if idx%2==0 else end+side*.39
			_vertex(st,p,side.normalized(),Vector2.ZERO,Color(.66,0.,0.))

func _spray(st:SurfaceTool,p:Vector3,tip:Vector3,width:float):
	var d=(tip-p).normalized()
	var side=d.cross(Vector3.UP).normalized().rotated(d,_r(-.83,.83))*width*.5
	var color=Color(_r(.31,.95),1.,0.)
	var n=(d+Vector3.UP).normalized()
	for i in [0,1,2,2,1,3]:
		var a=-1 if i%2==0 else 1
		var b=1 if i<2 else 0
		_vertex(st,(p if b==1 else tip)+a*side,n,Vector2(i%2,b),color)

func _sapling(mat,conifer):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if conifer:
		_twig(st,Vector3.DOWN*.066,Vector3.UP*1.64,.044)
		for i in 32:
			var t=i/32.
			var dir=Vector3.FORWARD.rotated(Vector3.UP,i*2.3999)
			var a=Vector3.UP*(.22+t*1.26)
			var b=a+dir*(.56-.32*t)+Vector3.UP*(.26*t-.126)
			_twig(st,a,b,.012)
			for m in [-1,1]:
				var tail=dir.rotated(Vector3.UP,m*.52)*(.29-.17*t)
				_spray(st,a.lerp(b,.25),b+tail+Vector3.UP*(.14*t),.46-.17*t)
			_spray(st,b-dir*.29,b+dir*.29+Vector3.UP*(.12+.12*t),.46-.19*t)
	else:
		for i in 9:
			var d=Vector3.FORWARD.rotated(Vector3.UP,i*2.3999)
			var origin=d*.08-Vector3.UP*.04
			var tip=d*_r(.17,.66)+Vector3.UP*_r(.39,1.36)
			_twig(st,origin,tip,.019)
			for j in 5:
				var a=origin.lerp(tip,.34+j*.145)
				var b=a+d.rotated(Vector3.UP,j*2.25)*_r(.18,.34)+Vector3.UP*.14
				_twig(st,a,b,.006)
				for s in [-1,1]:
					var axis=d.rotated(Vector3.UP,s*.84+j*2.25)
					_spray(st,a.lerp(b,.39),b+axis*_r(.17,.37)+Vector3.UP*_r(-.04,.24),_r(.27,.53))
	st.set_material(mat)
	st.index()
	return st.commit()
