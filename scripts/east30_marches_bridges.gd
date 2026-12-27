extends RefCounted
# The roads are graded in station metres. One collision shell per crossing
# covers the running surface, parapets, abutments and arch intrados.
const Parts=preload("res://scripts/east29_parts.gd")
const DECK=preload("res://scripts/east30_marches_deck.gdshader")
const IRON=["435c56","54453b","516473"]
const TRIM=["bca477","ab7850","bf9564"]
var k
var map
var id=0
var length=.0
var half=.0
var module=.0
var count=0
var datum=Transform3D.IDENTITY
var faces=PackedVector3Array()
var decks=[]
var night=-1.
var rain=-1.
var shells=[]
var detail:SurfaceTool

func _init(survey):
	map=survey
	var group=Node3D.new()
	group.name="ValleySpans"
	map.root.add_child(group)
	k=Parts.new(group)
	for i in map.bridges.size():_bridge(i)
	map=null

func _bridge(index):
	id=index
	var b=map.bridges[id]
	var s=map.spans[id]
	length=s[3]
	half=b[7]*.5
	module=b[8]
	count=roundi(length/module)
	datum=Transform3D(Basis(Vector3.UP,atan2(s[2].x,s[2].y)),Vector3(b[0],0.,b[1]))
	var skin=ShaderMaterial.new()
	skin.shader=DECK
	skin.set_shader_parameter("tar",map.ground.get_shader_parameter("asphalt"))
	skin.set_shader_parameter("relief",map.ground.get_shader_parameter("asphalt_n"))
	skin.set_shader_parameter("datum",s[0])
	skin.set_shader_parameter("axis",s[2])
	skin.set_shader_parameter("half_width",half)
	skin.set_shader_parameter("span",module)
	decks.append(skin)
	k.mats["slab"]=skin
	faces=PackedVector3Array()
	var steps=ceili(length*.25)
	var pitch=length/steps
	for i in steps:_road(pitch*i,pitch)
	k.frame=datum
	_structure()
	k.finish(3150.)
	# One reusable batched mesh per material for close details.
	k.frame=datum
	for i in steps:_fence(pitch*i,pitch)
	for segment in count:
		for side in [-1.,1.]:
			_lantern(segment*module+module*.5,side)
	k.finish(684.,false)
	var body=StaticBody3D.new()
	body.transform=datum
	k.root.add_child(body)
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	var shell=CollisionShape3D.new()
	shell.shape=shape
	body.add_child(shell)
	shells.append(body)
	faces.clear()

func _structure():
	match id:
		0:_stone()
		1:_truss()
		2:_arc()

func step(dark:float,wet:float=.0):
	if absf(dark-night)>.018:
		night=dark
		k.lit(1.-dark)
	if absf(wet-rain)>.018:
		rain=wet
		for skin in decks:skin.set_shader_parameter("wet",wet)

func _h(s:float)->float:
	return map.arch(id,clampf(s/length,.0,1.))

func _floor(s:float)->float:
	var p=datum*Vector3(.0,.0,s)
	return map.height(p.x,p.z)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	faces.append(a)
	faces.append(b)
	faces.append(c)
	faces.append(a)
	faces.append(c)
	faces.append(d)

func _solid(lo:Vector3,hi:Vector3):
	var x=Vector3(hi.x-lo.x,0.,0.)
	var y=Vector3(0.,hi.y-lo.y,0.)
	var z=Vector3(0.,0.,hi.z-lo.z)
	_quad(lo,lo+y,lo+y+z,lo+z)
	_quad(hi,hi-y,hi-y-z,hi-z)
	_quad(lo,lo+z,lo+x+z,lo+x)
	_quad(hi,hi-z,hi-x-z,hi-x)
	_quad(lo,lo+x,lo+y+x,lo+y)
	_quad(hi,hi-x,hi-y-x,hi-y)

func _road(s:float,pitch:float):
	var start=_h(s)
	var end=_h(s+pitch)
	var step=Vector2(pitch,end-start)
	var l=step.length()+.009
	var pivot=Vector3(.0,.5*(start+end),s+pitch*.5)
	k.frame=datum*Transform3D(Basis(Vector3.RIGHT,-step.angle()),pivot)
	k.b(Vector3(.0,-.096,.0),Vector3(half*2.,.192,l),"ffffff","slab")
	k.b(Vector3(.0,-.373,.0),Vector3(half*2.-.031,.402,l),"ccc3ac","wall")
	k.b(Vector3(.0,-.731,.0),Vector3(half*2.-.933,.472,l),"8f897e","wall")
	var from=Vector3(.0,start,s)
	var to=Vector3(.0,end,s+pitch)
	var u=Vector3.UP
	var x=Vector3.RIGHT*half
	_quad(from-x,from+x,to+x,to-x)
	_quad(from-x-u,to-x-u,to+x-u,from+x-u)
	for side in [-1.,1.]:
		var r=(half-.198)*side
		k.b(Vector3(r,.135,.0),Vector3(.402,.268,l),"beb7a2","wall")
		k.b(Vector3(r-.541*side,.078,.0),Vector3(.691,.151,l),"cec5b1","walk")
		k.b(Vector3(r-.014*side,1.147,.0),Vector3(.114,.113,l),TRIM[id],"board" if id==1 else "steel")
		k.b(Vector3(r,.401,.0),Vector3(.074,.076,l),IRON[id],"steel")
		k.b(Vector3(side*(half-.029),-.497,.0),Vector3(.162,.133,l),IRON[id],"steel")
		var a=from+x*side
		var b=to+x*side
		var inset=Vector3.RIGHT*(.404*side)
		var h=Vector3.UP*1.201
		_quad(a-u,b-u,b+h,a+h)
		_quad(a-inset,a+h-inset,b+h-inset,b-inset)
		_quad(a+h,b+h,b+h-inset,a+h-inset)

func _fence(s:float,pitch:float):
	var start=_h(s)
	var end=_h(s+pitch)
	var step=Vector2(pitch,end-start)
	var l=step.length()+.01
	k.frame=datum*Transform3D(Basis(Vector3.RIGHT,-step.angle()),Vector3(.0,.5*(start+end),s+pitch*.5))
	for side in [-1.,1.]:
		var r=(half-.198)*side
		var beam="board" if id==1 else "steel"
		for j in 2:
			var z=-.5*l+float(j)*.5*l
			k.b(Vector3(r,.705,z),Vector3(.09,.907,.088),IRON[id],beam)
			k.b(Vector3(r,.31,z),Vector3(.15,.19,.177),"424543","steel")
			for up in [-1.,1.]:
				k.beam(Vector3(r,.767-.318*up,z),Vector3(r,.767+.318*up,z+.5*l),.046,IRON[id],beam,"box")
		if roundi(s/pitch)%2==0:
			k.b(Vector3(r-.064*side,.926,-l*.5),Vector3(.043,.162,.111),"fac692","lamp_east")
	k.frame=datum

func _lantern(s,side):
	var p=Vector3((half-.195)*side,_h(s),s)
	var v=Vector3.UP
	k.b(p+v*.401,Vector3(.31,.87,.31),"3f4543","base","taper")
	k.b(p+v*2.01,Vector3(.171,3.35,.171),IRON[id],"steel","taper")
	k.b(p+v*3.683,Vector3(.441,.152,.441),IRON[id],"steel","pipe")
	k.b(p+v*3.976,Vector3(.367,.494,.367),"ffda9a","lamp_east","pipe")
	for angle in [0.,PI*.5,PI,PI*1.5]:
		var offset=Vector3(cos(angle),.0,sin(angle))*.19
		k.b(p+offset+v*3.97,Vector3(.031,.486,.031),IRON[id],"steel","pipe")
	k.b(p+v*4.316,Vector3(.611,.262,.611),IRON[id],"steel","cone")
	k.b(p+v*4.485,Vector3.ONE*.073,"ba8c51","steel","ball")

func _surface(a:Vector3,b:Vector3,c:Vector3,d:Vector3,outward:Vector3,color:Color,solid=false):
	var normal=(b-a).cross(c-a).normalized()
	var flipped=normal.dot(outward)>.0
	if flipped:normal=-normal
	detail.set_color(color)
	detail.set_normal(-normal)
	for p in ([a,d,c,a,c,b] if flipped else [a,b,c,a,c,d]):
		detail.add_vertex(p)
	if solid:_quad(a,b,c,d)

func _begin():
	detail=SurfaceTool.new()
	detail.begin(Mesh.PRIMITIVE_TRIANGLES)

func _commit(material):
	var instance=MeshInstance3D.new()
	instance.mesh=detail.commit()
	instance.material_override=material
	instance.transform=datum
	instance.visibility_range_end=3230.
	k.root.add_child(instance)
	detail=null

func _pier(s:float,width:float,depth:float,top:float,col:String):
	var base=minf(_floor(s),minf(_floor(s-1.7),_floor(s+1.7)))-2.8
	if base>=top:return
	var u=Vector3.UP
	var stem=Vector3(.0,base,s)
	k.b(stem+u*((top-base)*.5),Vector3(width,top-base,depth),col,"wall")
	k.b(stem+u*(top-base-.379),Vector3(width+.788,.757,depth+.751),"e9d8bd","wall")
	k.b(stem+u*(top-base-.86),Vector3(width+.48,.177,depth+.473),"978772","brick")
	k.b(stem+u*1.892,Vector3(width+1.21,3.774,depth+1.35),"81786a","wall")
	_solid(stem-Vector3(width*.5,.0,depth*.5),stem+Vector3(width*.5,top-base,depth*.5))

func _stone():
	# Rusticated masonry. Each ring has individual radial stones, a
	# projecting keystone, two spandrel walls and a continuous soffit.
	var u=Vector3.UP
	var face=Vector3.RIGHT*(half-.576)
	var stones=["d7be9a","dcc7a9","ead5bb","ceb89b","c9b192"]
	var radius=(module-4.4)*.5
	var rise=18.6
	var keys=33
	_begin()
	for j in count+1:_pier(module*j,face.x*2.,4.41,_h(module*j)-.825,"ccbaa4")
	for j in count:
		var mid=module*(j+.5)
		var spring=Vector3(.0,_h(mid)-rise-3.44,mid)
		var crown=_h(mid)-3.44
		for i in keys:
			var a=PI*(float(i)/keys-.5)
			var b=PI*(float(i+1)/keys-.5)
			var start=spring+Vector3(.0,cos(a)*rise,sin(a)*radius)
			var end=spring+Vector3(.0,cos(b)*rise,sin(b)*radius)
			var top_a=Vector3(.0,_h(start.z)-.813,start.z)
			var top_b=Vector3(.0,_h(end.z)-.813,end.z)
			_surface(start-face,end-face,end+face,start+face,spring-start,Color("776551"),true)
			var key=(i==16)
			for side in [-1.,1.]:
				var outward=Vector3.RIGHT*side
				var offset=face*side
				_surface(start+offset,end+offset,top_b+offset,top_a+offset,outward,Color("cbb79c"),true)
				var c=start.lerp(end,.013)+offset+outward*(.297 if key else .182)
				var d=end.lerp(start,.013)+offset+outward*(.297 if key else .182)
				var cap=2.41 if key else 1.88
				var ring_a=c+Vector3(.0,cos(a),sin(a))*cap
				var ring_b=d+Vector3(.0,cos(b),sin(b))*cap
				var sandstone=Color("f2dfc1" if key else stones[(j+3*i)%5])
				_surface(c,d,ring_b,ring_a,outward,sandstone)
				_surface(c,d,d-outward*.308,c-outward*.308,spring-start,Color("c3ad91"))
				_surface(ring_a,ring_b,ring_b-outward*.304,ring_a-outward*.304,start-spring,sandstone)
		for side in [-1.,1.]:
			for across in [-1.,1.]:
				var shoulder=spring+face*side+Vector3.BACK*(across*radius)
				k.b(shoulder+u*((crown-spring.y)*.41),Vector3(.331,(crown-spring.y)*.83,1.1),"eddac1","wall")
				k.b(shoulder+u*(rise*.854),Vector3(.521,.467,1.53),"a38e78","wall")
	_commit(k.mats.wall)

func _truss():
	# Laminated spruce bowstrings with iron shoe plates. Timber braces
	# and a separate lower chord run outside the bicycle shoulder.
	for j in count+1:_pier(module*j,8.,3.7,_h(module*j)-.77,"ad9982")
	for j in count:
		var base=j*module
		for side in [-1.,1.]:
			var offset=side*(half+.144)
			for i in 8:
				var z=base+i*6.
				var p=Vector3(offset,_h(z)-.51,z)
				var q=Vector3(offset,_h(z+6.)-.51,z+6.)
				var a=p+Vector3.UP*(.279+sin(PI*i/8.)*4.41)
				var b=q+Vector3.UP*(.279+sin(PI*(i+1)/8.)*4.41)
				k.beam(p,q,.521,"ae7146","board","box")
				k.beam(a,b,.461,"cf9361","board","box")
				k.beam(a+Vector3.UP*.248,b+Vector3.UP*.248,.117,"525449","steel","box")
				k.beam(p,a,.248,"bc8051","board","box")
				k.beam(p if i<4 else a,b if i<4 else q,.269,"9f6437","board","box")
				k.b(p,Vector3(.624,.752,.811),"46443e","steel")
				k.b(a,Vector3(.478,.587,.42),"5c5246","steel")
				k.b(a+Vector3.RIGHT*(side*.259),Vector3.ONE*.133,"bd9a5d","steel","ball")
			var anchor=Vector3(3.24*side,_h(base+module*.5)-9.031,base+module*.5)
			for bearing in [-1.,1.]:
				var rest=anchor+Vector3.BACK*(bearing*(module*.5-1.36))
				k.beam(rest,rest+Vector3(.0,8.11,-bearing*11.3),.589,"896647","board","box")
				k.beam(rest,rest+Vector3(.0,8.11,-bearing*5.87),.336,"71472e","board","box")

func _arc():
	# Slender reinforced-concrete ribs spanning the entire river bed.
	# Short open spandrels leave sightlines down the gorge between them.
	var edges=32
	var skirt=35.
	var span=length-2.*skirt
	var u=Vector3.UP
	_begin()
	for side in [-1.,1.]:
		var beam=Vector3.RIGHT*1.296
		var center=Vector3.RIGHT*side*3.23
		for i in edges:
			var a=float(i)/edges
			var b=float(i+1)/edges
			var p=center+Vector3(.0,225.12-46.4*pow(a*2.-1.,2.),skirt+a*span)
			var q=center+Vector3(.0,225.12-46.4*pow(b*2.-1.,2.),skirt+b*span)
			var r=p+u*(2.56+absf(2.*a-1.)*1.86)
			var t=q+u*(2.56+absf(2.*b-1.)*1.86)
			_surface(r-beam,t-beam,t+beam,r+beam,u,Color("d7cfc3"),true)
			_surface(p-beam,q-beam,q+beam,p+beam,-u,Color("827967"),true)
			for signum in [-1.,1.]:
				var shift=beam*signum
				_surface(p+shift,q+shift,t+shift,r+shift,shift,Color("d4cbb9"),true)
			if i%2==0:
				var d=_h(p.z)-r.y-.713
				if d>0.:
					k.b(r+u*(d*.5),Vector3(1.267,d,1.578),"b9afa1","wall")
					_solid(r-Vector3(.63,.0,.784),r+Vector3(.63,d,.784))
				if side==1. and i%4==0:
					k.b(Vector3(.0,r.y-1.4,p.z),Vector3(5.5,1.53,1.914),"a8a097","wall")
	for z in [skirt,length-skirt]:
		_pier(z,9.3,4.56,_h(z)-.697,"c8bead")
		for side in [-1.,1.]:
			var foot=Vector3(3.23*side,173.0,z)
			k.b(foot,Vector3(4.31,18.7,8.95),"9b9383","wall")
			_solid(foot-Vector3(2.155,9.35,4.475),foot+Vector3(2.155,9.35,4.475))
	_commit(k.mats.wall)
