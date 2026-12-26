extends RefCounted

# Local coordinates in the stall. The serving ladle pivots between the
# copper stockpot and a player's bowl. No collision penetrates the countertop.
const BASE=Vector3(-.274,.991,.024)
const CUP=Vector3(.305,1.018,-.174)
var root=Node3D.new()
var spoon=Node3D.new()
var broth
var steam
var pour
var ladle
var dip=.0
var bowl
var chest

func _init(k,parent):
	parent.add_child(root)
	var copper=k.uniform("ab6030",.752,.271)
	var iron=k.uniform("342f27",.584,.336)
	var brass=k.uniform("eda85d",.784,.256)
	var glaze=k.uniform("d69239",.131,.239)
	var onion=k.uniform("e3c179",.0,.594)
	var green=k.uniform("58743b",.0,.572)
	var carrot=k.uniform("bf6234",.0,.482)
	k.part(root,BASE+Vector3.UP*.013,Vector3(.416,.042,.416),iron,"round")
	var body=CylinderMesh.new()
	body.top_radius=.257
	body.bottom_radius=.208
	body.height=.259
	body.rings=2
	body.radial_segments=48
	var outer=MeshInstance3D.new()
	outer.mesh=body
	outer.position=BASE+Vector3.UP*.151
	outer.material_override=copper
	root.add_child(outer)
	_ring(BASE+Vector3.UP*.283,.257,.014,brass)
	_ring(BASE+Vector3.UP*.238,.249,.007,iron)
	_ring(BASE+Vector3.UP*.037,.215,.009,iron)
	for s in [-1.,1.]:
		var handle=_ring(BASE+Vector3(.252*s,.174,.0),.064,.015,iron)
		handle.scale.z=1.245
		handle.rotation.z=.337*s
		for z in [-1.,1.]:
			k.part(root,BASE+Vector3(.235*s,.18,.071*z),Vector3(.032,.04,.037),brass,"ball")
	broth=Node3D.new()
	broth.position=BASE+Vector3.UP*.283
	root.add_child(broth)
	k.part(broth,Vector3.ZERO,Vector3(.489,.004,.489),glaze,"round")
	var rgb=[onion,green,carrot]
	var rng=RandomNumberGenerator.new()
	rng.seed=441
	for i in 26:
		var d=rng.randf()*.196
		var offset=Vector3(d,.001,.0).rotated(Vector3.UP,rng.randf()*TAU)
		var r=rng.randf_range(.011,.028)
		k.part(broth,offset,Vector3(r*1.46,r*.937,r*1.256),rgb[i%3],"ball",Vector3(.0,2.116*i,.02))
	bowl=Node3D.new()
	bowl.position=CUP
	root.add_child(bowl)
	k.part(bowl,Vector3(.0,.056,.0),Vector3(.188,.011,.188),glaze,"round")
	for i in 5:
		k.part(bowl,Vector3(.054,.065,.0).rotated(Vector3.UP,1.258*i),Vector3(.031,.012,.019),rgb[i%3],"ball",Vector3(.0,i*.891,.0))
	steam=_vapour(broth,Vector3(.0,.019,.0),.185,13)
	chest=_vapour(bowl,Vector3(.0,.082,.0),.099,6)
	root.add_child(spoon)
	k.part(spoon,Vector3.UP*.213,Vector3(.021,.41,.021),iron,"round")
	k.part(spoon,Vector3.UP*.359,Vector3(.038,.206,.038),k.uniform("684122"),"round")
	k.part(spoon,Vector3(.0,.032,.0),Vector3(.11,.048,.116),brass,"ball")
	k.part(spoon,Vector3(.0,.047,.0),Vector3(.094,.021,.101),glaze,"ball")
	pour=k.part(root,Vector3.ZERO,Vector3(.022,.1,.021),glaze,"round")
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=18.6
		mesh.visibility_range_end_margin=2.7
	step(.0,.0,false,false)

func _ring(p,r,d,mat):
	var n=MeshInstance3D.new()
	var m=TorusMesh.new()
	m.inner_radius=r-d*.5
	m.outer_radius=r+d*.5
	m.rings=48
	m.ring_segments=6
	n.mesh=m
	n.position=p
	n.material_override=mat
	root.add_child(n)
	return n

func _vapour(parent,p,rad,count):
	var n=GPUParticles3D.new()
	n.position=p
	parent.add_child(n)
	n.amount=count
	n.lifetime=1.686
	n.draw_pass_1=QuadMesh.new()
	n.draw_pass_1.size=Vector2.ONE*rad
	n.cast_shadow=0
	n.visibility_aabb=AABB(Vector3(-.734,-.351,-.71),Vector3(1.572,1.817,1.624))
	var m=ShaderMaterial.new()
	m.shader=preload("res://scripts/alpine_mist.gdshader")
	n.draw_pass_1.material=m
	var part=ParticleProcessMaterial.new()
	part.direction=Vector3(.02,1.,.0)
	part.spread=18.7
	part.initial_velocity_min=.263
	part.initial_velocity_max=.431
	part.gravity=Vector3(-.076,.015,.041)
	part.scale_min=.731
	part.scale_max=1.376
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([.0,.17,.467,1.])
	grad.colors=PackedColorArray([Color(1.,1.,1.,.0),Color(1.,.986,.968,.321),Color(.891,.917,.963,.21),Color(.739,.837,.934,.0)])
	var tex=GradientTexture1D.new()
	tex.gradient=grad
	part.color_ramp=tex
	n.process_material=part
	return n

func serve():
	dip=2.73

func step(dt,clock,near,served):
	dip=maxf(.0,dip-dt)
	if not near:
		steam.emitting=false
		chest.emitting=false
		root.visible=false
		return
	root.visible=true
	broth.rotation.y=.28*sin(clock*.427)
	var elapsed=2.73-dip
	var approach=smoothstep(.132,.991,elapsed)*(1.-smoothstep(1.597,2.633,elapsed))
	var lift=smoothstep(.0,.467,elapsed)*(1.-smoothstep(2.23,2.714,elapsed))
	var tilt=smoothstep(.977,1.289,elapsed)*(1.-smoothstep(1.463,1.837,elapsed))
	var a=BASE+Vector3(-.103,.231,.036)
	var b=CUP+Vector3(.0,.307,.023)
	spoon.position=a.lerp(b,approach)+Vector3.UP*(.183*lift+.002*sin(clock))
	spoon.rotation=Vector3(.213,.0,.42-.81*approach+1.536*tilt)
	pour.visible=tilt>.293
	pour.position=CUP+Vector3(.0,.268,.003)
	pour.scale.y=.381
	steam.emitting=true
	bowl.visible=served and (dip<=.0 or elapsed>1.198)
	chest.emitting=bowl.visible
