extends RefCounted
# Everything, including the little chain, lives in the movable sign's own frame.
var w
var k
var base=Node3D.new()
var timber=Node3D.new()
var display=Node3D.new()
var lightbox=Node3D.new()
var glass=OmniLight3D.new()
var plate=MeshInstance3D.new()
var bell=Node3D.new()
var windup=Node3D.new()
var bulb
var shape
var state=-1
var ring=0.
var phase=0.

func _init(world):
	w=world
	k=w.places.k
	base.name="Homecoming"
	w.root.add_child(base)
	base.add_child(timber)
	base.add_child(display)
	base.add_child(lightbox)
	base.visible=false
	var wood=k.mats.timber.duplicate()
	wood.albedo_color=Color("835539")
	var edge=k.mats.trim.duplicate()
	edge.albedo_color=Color("a16643")
	var metal=k.uniform("342e2c",.73,.46)
	var brass=k.uniform("c38944",.74,.31)
	var frost=k.mats.frost
	for s in [-1.,1.]:
		# Galvanized sockets and small snow banks mark the work site.
		var off=Vector3(.89*s,0,0)
		k.part(base,off,Vector3(.56,.27,.44),frost,"ball")
		k.part(base,off+Vector3.UP*.206,Vector3(.221,.39,.21),metal)
		k.part(base,off+Vector3.UP*.356,Vector3(.238,.045,.227),brass)
		k.part(base,off+Vector3.UP*.492,Vector3(.157,.31,.143),wood)
		k.part(timber,off+Vector3.UP*1.402,Vector3(.158,2.04,.146),wood)
		for y in [.56,2.07]:
			k.part(timber,off+Vector3.UP*y,Vector3(.175,.087,.168),metal)
			k.part(timber,off+Vector3(0,y,.082),Vector3.ONE*.052,brass,"round",Vector3(PI*.5,0,0))
		k.part(timber,off+Vector3(-s*.138,2.14,0),Vector3(.084,.497,.094),edge,"box",Vector3(0,0,-s*.75))
		k.part(timber,Vector3(0,2.44,s*.18),Vector3(2.42,.069,.438),wood,"box",Vector3(s*.41,0,0))
		k.part(display,Vector3(s*.742,1.43,.118),Vector3(.049,.92,.065),edge)
		k.part(display,Vector3(0,1.43+s*.446,.118),Vector3(1.492,.05,.065),edge)
		for t in [-1.,1.]:
			k.part(display,Vector3(s*.691,1.43+t*.392,.109),Vector3(.027,.027,.019),brass,"ball")
	_ridge(frost)
	_sprigs()
	k.part(timber,Vector3(0,2.308,0),Vector3(2.24,.158,.146),wood)
	for i in 6:
		k.part(timber,Vector3(0,.768+.207*i,.027),Vector3(1.7,.199,.091),wood)
	k.part(timber,Vector3(0,.777,.094),Vector3(1.569,.231,.052),edge)
	var mark=Label3D.new()
	mark.font=k.font
	mark.pixel_size=.00186
	mark.font_size=63
	mark.text="雪 松 镇     ·     归 途"
	mark.modulate=Color("e9c791")
	mark.outline_size=2
	mark.position=Vector3(0,.773,.126)
	timber.add_child(mark)
	k.part(display,Vector3(0,1.43,.084),Vector3(1.461,.893,.031),k.uniform("efe2c9"))
	plate.mesh=QuadMesh.new()
	var paper=StandardMaterial3D.new()
	paper.roughness=.87
	paper.metallic_specular=.11
	paper.albedo_color=Color("a4aeb7")
	paper.emission_enabled=true
	paper.emission_energy_multiplier=.24
	paper.emission=Color("ffe0bd")
	plate.material_override=paper
	plate.position=Vector3(0,1.43,.103)
	display.add_child(plate)
	bulb=k.uniform("ffe1a0",.02,.34,2.7)
	for s in [-1.,1.]:
		var hub=Vector3(.56*s,2.119,.198)
		k.part(lightbox,hub,Vector3(.109,.211,.109),bulb,"round")
		for dy in [-.117,.117]:
			k.part(lightbox,hub+Vector3.UP*dy,Vector3(.153,.035,.153),brass,"round")
		for i in 5:
			k.part(lightbox,hub+Vector3(.067,0,0).rotated(Vector3.UP,i*TAU/5.),Vector3(.011,.217,.011),metal,"pipe")
		k.part(lightbox,hub+Vector3.UP*.153,Vector3(.211,.073,.211),metal,"cone")
		k.part(lightbox,hub+Vector3(0,.166,-.1),Vector3(.033,.039,.232),metal)
	lightbox.add_child(glass)
	glass.position=Vector3(0,2.18,.49)
	glass.omni_range=5.25
	glass.light_color=Color("ffc17b")
	glass.distance_fade_enabled=true
	glass.distance_fade_begin=35.
	glass.distance_fade_length=11.
	lightbox.add_child(bell)
	bell.position=Vector3(0,2.25,.161)
	k.part(bell,Vector3(0,-.054,0),Vector3(.014,.128,.014),brass,"round")
	_brass(brass)
	k.part(bell,Vector3(0,-.201,0),Vector3(.166,.017,.166),brass,"round")
	k.part(bell,Vector3(0,-.219,0),Vector3.ONE*.039,metal,"ball")
	lightbox.add_child(windup)
	windup.position=Vector3(.894,1.,.147)
	k.part(windup,Vector3.ZERO,Vector3(.132,.082,.132),metal,"round",Vector3(PI*.5,0,0))
	k.part(windup,Vector3(0,0,.066),Vector3(.049,.25,.042),brass)
	k.part(windup,Vector3(0,.104,.15),Vector3(.037,.19,.037),edge,"round",Vector3(PI*.5,0,0))
	var body=StaticBody3D.new()
	base.add_child(body)
	shape=k.solid(Vector3(0,1.14,.02),Vector3(1.961,2.39,.229),body)
	shape.disabled=true
	for n in base.find_children("*","GeometryInstance3D",true,false):
		n.visibility_range_end=49.

func safe_to_build(p):
	var q=base.to_local(p)
	return absf(q.x)>1.42 or absf(q.z)>.68

func present(stage,pos,yaw,key):
	base.position=pos
	base.rotation.y=yaw
	if state<3 and stage==3:ring=2.
	state=stage
	shape.disabled=state<1
	base.visible=stage>=0
	plate.material_override.albedo_texture=null
	plate.material_override.emission_texture=null
	if stage>=2:
		var tex=w.studio.get_texture(key)
		if not tex:tex=preload("res://assets/canyon/autumn.png")
		var image=tex.get_size()
		plate.mesh.size=image*minf(1.303/image.x,.757/image.y)
		plate.material_override.albedo_texture=tex
		plate.material_override.emission_texture=tex
	cancel()

func cancel():
	timber.visible=state>=1
	display.visible=state>=2
	lightbox.visible=state>=3
	timber.rotation.x=0.
	timber.position.y=0.
	display.position=Vector3.ZERO
	display.rotation.z=0.
	windup.rotation.z=0.

func progress(step,f):
	if step==0:
		timber.visible=true
		timber.visible=f>.09
		timber.rotation.x=lerpf(-.58,0.,smoothstep(.09,.57,f))
		timber.position.y=.145*(1.-smoothstep(.57,.91,f))+.016*absf(sin(f*PI*8.))
	elif step==1:
		display.visible=true
		display.position.z=.24*(1.-smoothstep(.08,.91,f))
		display.rotation.z=.049*(1.-f)
	else:
		lightbox.visible=true
		windup.rotation.z=f*TAU*1.5
		glass.light_energy=3.25*smoothstep(.42,.86,f)

func step(dt):
	if state<3 or w.g.player.position.distance_squared_to(base.position)>2601.:return
	phase+=dt
	ring=maxf(0.,ring-dt)
	bell.rotation.z=cos(ring*17.)*ring*.18+.048*sin(phase*2.07)
	glass.light_energy=3.06+.052*sin(11.*phase)

func _mesh(parent,vertices,mat):
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices:s.add_vertex(v)
	s.generate_normals()
	s.index()
	var node=MeshInstance3D.new()
	node.mesh=s.commit()
	node.material_override=mat
	parent.add_child(node)
	return node

func _brass(mat):
	# Rolled lip, flared skirt and domed shoulder.
	var profile=[Vector2(.01,.068),Vector2(.038,.076),Vector2(.05,.101),Vector2(.055,.15),Vector2(.063,.175),Vector2(.083,.197),Vector2(.081,.207),Vector2(.071,.207)]
	var verts=[]
	for j in profile.size()-1:
		var row=profile[j]
		var next=profile[j+1]
		for i in 28:
			var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/28.)
			var b=Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/28.)
			var u=a*row.x-Vector3.UP*row.y
			var v=b*row.x-Vector3.UP*row.y
			var p=a*next.x-Vector3.UP*next.y
			var q=b*next.x-Vector3.UP*next.y
			verts.append_array([u,v,p,p,v,q])
	_mesh(bell,verts,mat)

func _ridge(mat):
	# One continuous snow drift across both roof faces, wind-scoured at the edge.
	var verts=[]
	var prev=[]
	for i in 57:
		var row=[]
		var x=2.46*i/56.-1.23
		for j in 25:
			var t=(j-12)/12.
			var z=t*(.424+.014*sin(x*13.+t)+.009*cos(x*29.))
			var edge=smoothstep(.8,1.,absf(t))
			var y=2.632-sqrt(.0023+z*z)*.425+.019*sin(x*6.+2.*z)+.008*cos(x*14.1-z*21.)
			y-=edge*(.052+.022*sin(x*24.))+.033*smoothstep(1.15,1.23,absf(x))
			var v=Vector3(x,y,z)
			row.append(v)
			if i and j:verts.append_array([prev[j-1],row[j-1],v,v,prev[j],prev[j-1]])
		prev=row
	_mesh(timber,verts,mat)

func _sprigs():
	# A small bunch of winter pine tied beside each socket with red thread.
	var rng=RandomNumberGenerator.new()
	rng.seed=64295
	var leaves=[]
	var snow=[]
	var red=k.uniform("903121",.0,.72)
	for side in [-1.,1.]:
		var foot=Vector3(side*.9,1.541,.129)
		for i in 6:
			var dir=Vector3(side*rng.randf_range(.06,.258),rng.randf_range(.235,.707),rng.randf_range(.011,.081))
			var stem=k.part(timber,foot+dir*.5,Vector3(.007,dir.length(),.007),k.mats.trim,"pipe")
			stem.basis=Basis(Quaternion(Vector3.UP,dir.normalized())).scaled_local(stem.scale)
			for j in 56:
				var f=.12+j*.0156
				var v=foot+dir*f
				var axis=Vector3(rng.randf_range(-.78,.76),rng.randf_range(.06,1.),rng.randf_range(-.48,.69)).normalized()
				var tip=v+axis*rng.randf_range(.055,.124)*(1.3-f*.63)
				var u=Vector3(-axis.y,axis.x,.0)*.009
				leaves.append_array([v-u,v+u,tip])
				if j%6==1:snow.append_array([v-u+Vector3.UP*.009,v+u+Vector3.UP*.007,tip+Vector3.UP*.006])
		for j in 3:k.part(timber,foot+Vector3(0,j*.013,0),Vector3(.086,.013,.072),red,"round")
		for j in [-1.,1.]:k.part(timber,foot+Vector3(.027*j,-.063,.023),Vector3(.024,.166,.009),red,"box",Vector3(-.2,0,j*.391))
	for pair in [[leaves,"3f604d"],[snow,"e5e8ec"]]:
		var m=StandardMaterial3D.new()
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.albedo_color=Color(pair[1])
		m.roughness=.93
		_mesh(timber,pair[0],m)
