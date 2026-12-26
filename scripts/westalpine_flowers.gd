extends RefCounted
# Three independent alpine perennials. Flowers, stems and leaves all share
# one wind material. Each cluster has progressively simpler silhouettes,
# including the bell throats and lupine spires at middle distance.
var rng=RandomNumberGenerator.new()
var positions:PackedVector3Array
var normals:PackedVector3Array
var colors:PackedColorArray
var uv:PackedVector2Array
var close:PackedInt32Array
var middle:PackedInt32Array
var far:PackedInt32Array
var stem=Color("749438").srgb_to_linear()
var leaf=Color("678a36").srgb_to_linear()

func make(kit,fast:bool)->int:
	var material=kit._material(preload("res://scripts/westalpine_flowers.gdshader"))
	kit.soft.append(material)
	kit.bands[material]=Vector2(19.,32.)
	var start=kit.meshes.size()
	for variety in 3:
		rng.seed=357281+variety
		positions.clear()
		normals.clear()
		colors.clear()
		uv.clear()
		close.clear()
		middle.clear()
		far.clear()
		for i in (2 if variety==2 else 3):
			var base=_ray(2.4*i)*(.26 if i>0 else .036)
			var h=[.42,.36,.69][variety]*rng.randf_range(.84,1.09)
			var sway=_ray(rng.randf()*TAU)*rng.randf_range(.013,.092)
			var top=base+sway+Vector3.UP*h
			var waist=base+Vector3.UP*h*.45+sway*.21
			_stem(base,waist,top)
			for j in 6:
				var r=.36+.37*(1.-float(j)/6.)+rng.randf_range(-.14,.083)
				var mid=base.lerp(waist,float(j+1)/7.)
				_leaf(mid,_ray(j*2.4+i*.6),r)
			var tilt=(sway+Vector3.UP*.23).normalized()
			if variety==2:_spire(top,tilt)
			else:_corolla(top,tilt,variety,rng.randf_range(.87,1.15))
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=positions
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_INDEX]=close
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.009:middle,.024:far})
		mesh.surface_set_material(0,material)
		kit.meshes.append(mesh)
	kit.set_quality(fast)
	return start

func _ray(theta:float)->Vector3:
	return Vector3(cos(theta),0.,sin(theta))

func _v(p:Vector3,n:Vector3,c:Color,x:float,y:float,type:float)->int:
	positions.append(p)
	normals.append(n.normalized())
	colors.append(Color(c.r,c.g,c.b,type))
	uv.append(Vector2(x,y))
	return positions.size()-1

func _tri(a:int,b:int,c:int,layer:int=0):
	if layer<=0:
		close.append(a)
		close.append(b)
		close.append(c)
	if layer==1 or layer<0:
		middle.append(a)
		middle.append(b)
		middle.append(c)
	if layer==2 or layer< -1:
		far.append(a)
		far.append(b)
		far.append(c)

func _quad(a:int,b:int,c:int,d:int,layer:int=0):
	_tri(a,b,c,layer)
	_tri(a,c,d,layer)

func _stem(base:Vector3,waist:Vector3,tip:Vector3):
	var a=positions.size()
	for j in 3:
		for i in 3:
			var rad=_ray(TAU*i/3.)
			var p=[base,waist,tip][j]
			_v(p+rad*(.0042-.0007*j),rad,stem*(.33+.31*j),.0,.0,.0)
	for j in 3:
		var i=a+j
		var k=a+(j+1)%3
		_quad(i,k,k+3,i+3)
		_quad(i+3,k+3,k+6,i+6)
		if j<2:_quad(i,k,k+6,i+6,1)

func _leaf(start:Vector3,dir:Vector3,size:float):
	var forward=(dir+.61*Vector3.UP).normalized()
	var side=dir.cross(Vector3.UP)
	var mid=start+forward*.11*size
	var end=start+(dir*.22+Vector3.UP*rng.randf_range(-.017,.091))*size
	var n=(Vector3.UP-.24*dir).normalized()
	var a=_v(start,n,leaf*.37,.5,.0,.27)
	var b=_v(mid-side*.042*size,n+.5*side,leaf*.83,.0,.5,.27)
	var c=_v(mid-Vector3.UP*.009,n,leaf,.5,.48,.27)
	var d=_v(mid+side*.042*size,n-.5*side,leaf*.77,1.,.5,.27)
	var e=_v(end,n+.47*dir,leaf*1.4,.5,1.,.27)
	_tri(a,b,c)
	_tri(b,e,c)
	_tri(a,c,d)
	_tri(c,e,d)
	_quad(a,b,e,d,1)

func _corolla(top:Vector3,axis:Vector3,style:int,s:float):
	var bells=style==1
	var pale=Color("faf2df").srgb_to_linear() if not bells else Color("8296fc").srgb_to_linear()
	var deep=Color("e1c882").srgb_to_linear() if not bells else Color("3031b0").srgb_to_linear()
	var edge=Color("f4eddf").srgb_to_linear() if not bells else Color("383de4").srgb_to_linear()
	var throat=Color("f6aa19").srgb_to_linear() if not bells else Color("f3f2bb").srgb_to_linear()
	var broad=axis.cross(Vector3.RIGHT).normalized()
	var foot=_v(top,axis,deep*.53,.5,.0,.64)
	var heart=_v(top+axis*.018*s,axis,throat,.5,.54,.91)
	var petals=5 if bells else 9
	var outer=[]
	var pollen=[]
	for i in petals:
		var angle=TAU*i/petals
		var ray=broad.rotated(axis,angle)
		var side=axis.cross(ray)
		var head=ray*(.042 if bells else .048)*s
		var rise=.051 if bells else .009
		var height=(rise+rng.randf_range(-.006,.009))*s
		var tilt=(axis-ray*(1.1 if bells else .14)).normalized()
		var rim=top+axis*height+head*.72
		var inner=top+axis*height*.55+head*.32
		var span=(.021 if bells else .012)*s
		var a=_v(inner-side*span*.53,tilt+side*.33,deep,.0,.25,.64)
		var b=_v(inner+side*span*.53,tilt-side*.33,deep,1.,.25,.64)
		var c=_v(rim-side*span,tilt+side*.45,edge,.0,.69,.64)
		var d=_v(rim+side*span,tilt-side*.45,edge,1.,.69,.64)
		var e=_v(rim-axis*.003,tilt,pale,.5,.72,.64)
		var f=_v(top+head+axis*(height+.004),tilt+.66*ray,pale,.5,1.,.64)
		_tri(foot,a,b)
		_quad(a,c,e,b)
		_tri(e,d,b)
		_tri(c,f,e)
		_tri(e,f,d)
		_tri(foot,c,d,1)
		_tri(c,f,d,1)
		outer.append(f)
		var pollen_at=top+ray*.011*s+axis*.008*s
		var p=_v(pollen_at,ray+axis,throat*.81,.5,.5,.91)
		var q=_v(pollen_at+axis*.006,axis,throat*1.19,.5,.5,.91)
		var r=_v(pollen_at+side*.003,axis+side,throat,.5,.5,.91)
		_tri(p,q,r)
		pollen.append(p)
	for i in petals:
		_tri(heart,pollen[i],pollen[(i+1)%petals],-1)
		_tri(foot,outer[i],outer[(i+1)%petals],2)
		if bells:_tri(foot,outer[i]-2,outer[(i+1)%petals]-3,-1)

func _spire(tip:Vector3,axis:Vector3):
	# Each floret carries a recurved standard, two wings folded over a pale
	# keel, and a darker tubular base at the junction with the flower stalk.
	var blue=Color("7754c2").srgb_to_linear()
	var white=Color("e8d7f9").srgb_to_linear()
	var dark=Color("46267f").srgb_to_linear()
	var violet=Color("9a78d4").srgb_to_linear()
	var ring=[]
	for j in 23:
		var progress=j/22.
		var half_width=.0158*(1.24-.71*progress*progress)
		var theta=j*2.393+.23*sin(8.*j)
		var forward=axis.cross(Vector3.RIGHT).normalized().rotated(axis,theta)
		var side=axis.cross(forward)*half_width
		var out=forward*half_width
		var up=axis*half_width
		var root=tip-axis*(.177*(1.-progress))
		var n=(axis+.81*forward).normalized()
		var wing=root+out*1.12
		var rim=root+out*.87+up*1.21
		var tint=blue.lerp(violet,.52+.44*cos(8.*j))
		var a=_v(root,forward,dark,.5,.0,.59)
		var b=_v(wing-side*.69,n-side*24.,tint,.0,.42,.59)
		var c=_v(wing+side*.69,n+side*24.,violet,1.,.42,.59)
		var d=_v(wing+up*.76,n,white,.5,.56,.59)
		var e=_v(wing+out*.83+up*.36,n,tint,.5,1.,.59)
		var f=_v(rim-side*.82,forward-.2*axis,violet,.0,.74,.59)
		var g=_v(rim+side*.82,forward-.2*axis,blue,1.,.74,.59)
		var h=_v(rim+up*.71-out*.04,n,white.lerp(tint,.59),.5,1.,.59)
		var left=_v(rim+up*.6-side*.57,n,violet,.18,.94,.59)
		var right=_v(rim+up*.6+side*.57,n,violet,.82,.94,.59)
		_quad(a,b,d,c)
		_quad(a,b,f,d)
		_quad(a,c,g,d)
		_quad(d,f,left,h)
		_quad(d,g,right,h)
		_tri(a,b,e,1)
		_tri(a,g,f,1)
		_tri(f,g,d,1)
		for sign_x in [-1.,1.]:
			var normal=n+sign_x*side*21.
			var root_edge=b if sign_x<.0 else c
			var edge=_v(wing+out*.51+side*.56*sign_x+up*.094,normal,blue,.08,.81,.59)
			var keel=_v(wing+out*.64+side*.23*sign_x+up*.61,n,tint.lerp(white,.43),.61,.92,.59)
			var arch=_v(wing+out*.075+side*.51*sign_x+up*.53,normal,tint,.26,.65,.59)
			_quad(root_edge,edge,keel,arch)
			_tri(edge,e,keel)
			_tri(root_edge,arch,d)
			_tri(arch,d,keel)
			_tri(d,e,keel)
			_tri(root_edge,a,edge)
		ring.append(e)
	for i in 20:_tri(ring[i],ring[i+1],ring[i+3],2)
