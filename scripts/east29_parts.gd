extends "res://scripts/kit.gd"
# Reusable world-space fabrication helpers. Parts are instanced by
# material/section. Only structure and crash barriers need solid bodies.
var limits={}
var default_range=2700.
var upright=Vector3.UP

func _init(parent):
	super(parent)
	var deckwood=mat("board","north/weathered_brown_planks",2.76)
	deckwood.normal_enabled=true
	deckwood.normal_texture=preload("res://assets/north/weathered_brown_planks_nor_gl.jpg")
	deckwood.roughness_texture=preload("res://assets/north/weathered_brown_planks_Rough.jpg")
	deckwood.normal_scale=.71
	deckwood.roughness=.88
	var stud=CylinderMesh.new()
	stud.height=1.
	stud.top_radius=.31
	stud.bottom_radius=.5
	stud.radial_segments=10
	stud.rings=1
	meshes["taper"]=stud
	illumination("lamp_east","ffefd0")
	illumination("tail_east","fb3520")
	illumination("cool_east","bdedff")

func illumination(key,tint):
	var m=mat(key)
	m.emission_enabled=true
	m.emission=Color(tint)
	m.emission_energy_multiplier=0.
	mats[key]=m

func beam(start,end,diameter,color,mat_key="base",shape="pipe"):
	var v=end-start
	var axis=v.normalized()
	if axis.is_zero_approx():return
	var normal=axis.cross(Vector3.FORWARD if absf(axis.z)<.89 else Vector3.RIGHT).normalized()
	var basis=Basis(normal,axis,normal.cross(axis))
	var size=Vector3(diameter,v.length(),diameter)
	var key=mat_key+":"+shape
	if not batches.has(key):batches[key]=[]
	batches[key].append([frame*Transform3D(basis.scaled_local(size),(start+end)*.5),Color(color)])

func lit(day):
	var strength=1.-smoothstep(.064,.66,day)
	mats.lamp_east.emission_energy_multiplier=4.8*strength
	mats.cool_east.emission_energy_multiplier=3.45*strength
	mats.tail_east.emission_energy_multiplier=2.64*strength

func finish(d=2700.,shadow=true):
	var n=root.get_child_count()
	flush()
	for i in range(n,root.get_child_count()):
		var node=root.get_child(i)
		if node is MultiMeshInstance3D:
			node.visibility_range_end=d
			node.visibility_range_end_margin=minf(d*.072,45.)
			if not shadow or (node.material_override is StandardMaterial3D and node.material_override.emission_enabled):node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func row_label(txt,p,px,col="ebf2e4",angle=0.,distance=78.):
	var plaque=label3(txt,p,px,col,angle,false)
	plaque.font_size=54
	plaque.pixel_size=px/54.
	plaque.visibility_range_end=distance
	plaque.visibility_range_end_margin=minf(15.,.1*distance)
	return plaque

func fixture(base,bearing=1.,width=6.7):
	# Bent galvanized street light with a finned head and inspection hatch.
	var x=Vector3.RIGHT*bearing
	var h=width
	b(base+Vector3.UP*.17,Vector3(.29,.34,.29),"525b5a","base","pipe")
	b(base+Vector3.UP*.57,Vector3(.193,.92,.193),"435968","base","round")
	b(base+Vector3.UP*(.5*h),Vector3(.151,h,.151),"9aadb0","steel","taper")
	var crown=base+Vector3.UP*(h-.03)
	beam(crown,crown+x*.56+Vector3.UP*.44,.103,"8fa4af","steel")
	beam(crown+x*.56+Vector3.UP*.44,crown+x*1.73+Vector3.UP*.54,.086,"a4b1b6","steel")
	b(crown+x*1.82+Vector3.UP*.54,Vector3(.72,.125,.31),"445e6b","base")
	b(crown+x*1.82+Vector3.UP*.474,Vector3(.616,.019,.241),"fff7e7","lamp_east")
