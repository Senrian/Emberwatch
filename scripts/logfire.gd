extends RefCounted

const FLAME=preload("res://scripts/logfire_flame.gdshader")
const CHAR=preload("res://scripts/logfire_char.gdshader")
var g
var sites=[]
var rng=RandomNumberGenerator.new()
var grain=ImageTexture3D.new()
var charred=ShaderMaterial.new()
var surface:SurfaceTool
var economy=false

func _init(h):
	g=h.g
	economy=g.fast
	rng.seed=128441
	var layers:Array[Image]=[]
	var data=PackedByteArray()
	data.resize(48*48*4)
	for i in 48:
		for j in 48*48:data.encode_u32(j*4,rng.randi())
		layers.append(Image.create_from_data(48,48,false,Image.FORMAT_RGBA8,data))
	grain.create(Image.FORMAT_RGBA8,48,48,48,false,layers)
	charred.shader=CHAR
	charred.set_shader_parameter("grain",grain)
	charred.set_shader_parameter("bark",load("res://assets/north/dead_tree_trunk_dead_tree_trunk_diff.jpg"))
	_site(h,h.center+h.HOUSE+Vector3(-3.98,.35,-.63),false)
	_site(h,h.center+Vector3(0,.005,16),true)
	step(0.)

func _site(h,p,outside):
	var n=Node3D.new()
	h.w.root.add_child(n)
	n.position=p
	n.name="Cookfire" if outside else "Hearth"
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(charred)
	for i in (236 if outside else 155):
		var a=rng.randf()*TAU
		var d=sqrt(rng.randf())
		var q=Vector3(cos(a),0,sin(a))*d*(1.17 if outside else .99)
		if not outside:q.x*=.53
		var r=rng.randf_range(.033,.115)*(1. if outside else .74)
		q.y=r*.19+.065*(1.-d)
		var axis=Vector3(rng.randf_range(-.35,.35),1,rng.randf_range(-.35,.35)).normalized()
		_log(q-axis*r*.58,q+axis*r*rng.randf_range(.55,1.04),r,rng.randf_range(.36,1.29)-.42*d,true)
	if outside:
		for i in 5:
			var a=i*PI*.4+.21
			var e=Vector3(cos(a),0,sin(a))
			_log(e*1.01+Vector3.UP*.125,-e*.67+Vector3.UP*(.24+.072*i),.115,.79)
		for i in 7:
			var a=i*TAU/7.+.83
			var e=Vector3(cos(a),0,sin(a))
			_log(e*.86+Vector3.UP*.19,e.rotated(Vector3.UP,.42)*.18+Vector3.UP*rng.randf_range(.66,.98),rng.randf_range(.066,.109),.78)
		_grill(h,n)
	else:
		for i in 3:
			var x=-.318+i*.245
			_log(Vector3(x,.136,-.9+.17*rng.randf()),Vector3(x+.034,.143,.9-.13*rng.randf()),.113,.92)
		_log(Vector3(.288,.139,-.858),Vector3(.377,.154,-.13),.104,.82)
		_log(Vector3(.379,.145,.067),Vector3(.289,.159,.834),.128,.79)
		_log(Vector3(-.26,.323,-.86),Vector3(-.19,.345,.66),.123,.81)
		_log(Vector3(.081,.309,-.62),Vector3(.158,.276,.87),.086,.87)
		_log(Vector3(.399,.188,-.85),Vector3(.055,.477,.31),.074,.65)
		_log(Vector3(.41,.168,.74),Vector3(-.175,.471,-.41),.079,.75)
	_ash_bed(outside)
	var pile=MeshInstance3D.new()
	pile.mesh=surface.commit()
	surface=null
	n.add_child(pile)
	var fire=MeshInstance3D.new()
	fire.mesh=BoxMesh.new()
	var extent=Vector3(2.47,2.39,2.47) if outside else Vector3(1.08,1.382,2.06)
	fire.mesh.size=extent
	fire.position.y=extent.y*.5
	# Raymarch the back faces of this volume, stopping at the first solid surface.
	var m=ShaderMaterial.new()
	m.shader=FLAME
	m.set_shader_parameter("grain",grain)
	m.set_shader_parameter("extent",extent)
	m.set_shader_parameter("outside",outside)
	m.set_shader_parameter("economy",g.fast)
	fire.material_override=m
	fire.cast_shadow=0
	n.add_child(fire)
	sites.append([n,_sparks(n,outside),_smoke(n) if outside else null,m])

func _tri(a,b,c,tint):
	var normal=(c[0]-a[0]).cross(b[0]-a[0]).normalized()
	for v in [a,b,c]:
		surface.set_normal(normal)
		surface.set_color(tint)
		surface.set_uv(v[1])
		surface.add_vertex(v[0])

func _log(a,b,r,heat,coal=false):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.RIGHT if coal else Vector3.UP).normalized()
	var v=axis.cross(u)
	var sides=7 if coal else 15
	var rings=2 if coal else 7
	var seed0=rng.randf()
	var previous=[]
	var tint=Color(clampf(heat,0.,1.),1. if coal else 0.,seed0)
	for i in rings+1:
		var f=float(i)/rings
		var row=[]
		var center=a.lerp(b,f)+u*(.085*r*sin(PI*f))
		var radius=r*(1.-.36*absf(f*2.-1.) if coal else 1.-f*.12)
		for j in sides:
			var angle=TAU*j/sides
			var xyz=center+(cos(angle)*u+sin(angle)*v)*radius*rng.randf_range(.72 if coal else .92,1.11)+axis*r*rng.randf_range(-.09,.09)
			row.append([xyz,Vector2(angle*r,f*a.distance_to(b))])
		row.append([row[0][0],Vector2(TAU*r,row[0][1].y)])
		for j in sides:
			if i>0:
				_tri(previous[j],row[j],row[j+1],tint)
				_tri(previous[j],row[j+1],previous[j+1],tint)
			if i==0 or i==rings:
				var d=row[j][0]-center
				var e=row[j+1][0]-center
				var cap=Color(tint.r,1. if coal else .47,seed0)
				var l=[row[j][0],Vector2(d.dot(u),d.dot(v))]
				var z=[row[j+1][0],Vector2(e.dot(u),e.dot(v))]
				_tri([center,Vector2.ZERO],z if i else l,l if i else z,cap)
		previous=row

func _grill(h,n):
	var iron=h.k.uniform("39322e",.78,.44)
	var rails=[]
	for x in [.61,1.03]:
		rails.append([Vector3(x,.49,0),Vector3(.026,.028,1.04)])
		for z in [-.48,.48]:
			rails.append([Vector3(x,.247,z),Vector3(.027,.51,.027)])
	for i in 16:
		rails.append([Vector3(.82,.51,-.49+i*.065),Vector3(.47,.013,.014)])
	var bars=MultiMesh.new()
	bars.transform_format=MultiMesh.TRANSFORM_3D
	bars.mesh=BoxMesh.new()
	bars.instance_count=rails.size()
	for i in rails.size():
		bars.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(rails[i][1]),rails[i][0]))
	var grate=MultiMeshInstance3D.new()
	grate.multimesh=bars
	grate.material_override=iron
	n.add_child(grate)

func _sparks(n,outside):
	var particles=GPUParticles3D.new()
	var m=ParticleProcessMaterial.new()
	m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(.52,.19,.54) if outside else Vector3(.23,.085,.63)
	m.direction=Vector3.UP
	m.spread=23. if outside else 11.
	m.gravity=Vector3(.47,.69,.09) if outside else Vector3(-.19,.49,0)
	m.initial_velocity_min=.38
	m.initial_velocity_max=1.73 if outside else .91
	m.scale_min=.24
	m.scale_max=1.14
	m.angle_min=-23.
	m.angle_max=23.
	m.tangential_accel_min=-.6
	m.tangential_accel_max=.6
	m.lifetime_randomness=.42
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.12,.71,1.])
	gradient.colors=PackedColorArray([Color(1,.25,.03,0),Color(1,.73,.15,1),Color(1,.42,.02,.94),Color(.98,.14,.014,0)])
	var ramp=GradientTexture1D.new()
	ramp.gradient=gradient
	m.color_ramp=ramp
	particles.process_material=m
	particles.amount=87 if outside else 31
	particles.lifetime=2.17 if outside else .91
	particles.visibility_aabb=AABB(Vector3(-3,-1,-3),Vector3(7,8,7))
	particles.position.y=.66 if outside else .51
	particles.cast_shadow=0
	particles.draw_pass_1=QuadMesh.new()
	particles.draw_pass_1.size=Vector2(.013,.027)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale=true
	mat.vertex_color_use_as_albedo=true
	mat.albedo_color=Color(4.5,2.7,1.4,1)
	mat.albedo_texture=g.smoke_tex
	mat.render_priority=2
	particles.draw_pass_1.material=mat
	n.add_child(particles)
	return particles

func step(_dt):
	if economy!=g.fast:
		economy=g.fast
		for site in sites:site[3].set_shader_parameter("economy",economy)
	for site in sites:
		var d=g.player.position.distance_squared_to(site[0].position)
		var visible=d<135.*135.
		if site[0].visible!=visible:site[0].visible=visible
		var lit=d<40.*40.
		if site[1].emitting!=lit:site[1].emitting=lit
		if site[2] and site[2].emitting!=lit:site[2].emitting=lit

func _ash_bed(outside):
	# A charred floor under the logs keeps the snow out of the burn pit.
	var edge=[]
	var core=[Vector3(0,.108,0),Vector2.ZERO]
	for i in 48:
		var a=TAU*i/48.
		var q=Vector3(cos(a),0,sin(a))*rng.randf_range(1.13,1.27)
		if not outside:
			q.x*=.39
			q.z*=.78
		q.y=.001
		edge.append([q,Vector2(q.x,q.z)])
	for i in 48:
		_tri(core,edge[i],edge[(i+1)%48],Color(.31,1.,.039))
	for i in (51 if outside else 28):
		var a=TAU*i/51.
		var point=Vector3(cos(a),0,sin(a))*rng.randf_range(.86,1.32)
		if not outside:
			point.x=absf(point.x)*.425
			point.z*=.71
		_log(point,point+Vector3.UP*rng.randf_range(.014,.055),rng.randf_range(.012,.039),rng.randf_range(.25,.63),true)

func _smoke(n):
	var puff=GPUParticles3D.new()
	var m=ParticleProcessMaterial.new()
	m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(.22,.13,.22)
	m.direction=Vector3.UP
	m.spread=12.
	m.gravity=Vector3(.42,.19,.09)
	m.initial_velocity_min=.87
	m.initial_velocity_max=1.82
	m.scale_min=.59
	m.scale_max=1.55
	m.lifetime_randomness=.34
	m.angle_min=-180.
	m.angle_max=180.
	m.angular_velocity_min=-27.
	m.angular_velocity_max=27.
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.25,.42,1.])
	gradient.colors=PackedColorArray([Color(.21,.18,.16,0),Color(.102,.09,.085,.19),Color(.172,.156,.15,.11),Color(.21,.22,.23,0)])
	var ramp=GradientTexture1D.new()
	ramp.gradient=gradient
	m.color_ramp=ramp
	puff.process_material=m
	puff.amount=23
	puff.lifetime=3.07
	puff.visibility_aabb=AABB(Vector3(-3,-1,-3),Vector3(9,9,7))
	puff.position.y=.78
	puff.cast_shadow=0
	puff.draw_pass_1=QuadMesh.new()
	puff.draw_pass_1.size=Vector2(1.39,1.53)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale=true
	mat.vertex_color_use_as_albedo=true
	# Soft, frayed edges stay irregular as individual plumes turn and rise.
	var noise=FastNoiseLite.new()
	noise.frequency=.084
	noise.seed=417
	var fog=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for x in 64:
		for y in 64:
			var falloff=1.-smoothstep(.14,1.,Vector2(x-31.5,y-31.5).length()/31.5)
			var opacity=falloff*clampf(.36+noise.get_noise_2d(x,y)*1.27,0.,1.)
			fog.set_pixel(x,y,Color(1.,1.,1.,opacity))
	fog.generate_mipmaps()
	mat.albedo_texture=ImageTexture.create_from_image(fog)
	mat.render_priority=-1
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.draw_pass_1.material=mat
	n.add_child(puff)
	return puff
