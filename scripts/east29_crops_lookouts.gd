extends RefCounted
# One batched mesh and one matching static body per public overlook.
# The view point and the location of the bench are independent positions.
const GUIDE=preload("res://assets/east29_fields/lookouts.res")
const BORDERS=[
	preload("res://assets/east29_fields/silvergrass.res"),
	preload("res://assets/east29_fields/reedbed.res"),
	preload("res://assets/east29_fields/azalea.res"),
	preload("res://assets/east29_fields/hibiscus.res")
]
const REACH=[54.,54.,54.,54.,54.,54.,69.,163.,569.,147.,131.,124.,119.,121.,89.,114.]
const LAMPLIGHT={
	207:[Vector3(-2.81,2.521,2.81),Vector3(2.81,2.521,2.81)],
	212:[Vector3(-3.51,.817,2.99),Vector3(-4.713,1.23,-.19)],
	220:[Vector3(-3.897,2.26,-2.96),Vector3(3.897,2.26,-2.96)]
}
var root=Node3D.new()
var sites={}
var material=ShaderMaterial.new()
var last_light=-1.
var land
var plants=0
var flock

func _init(w,g,parent:Node3D):
	land=w.land
	root.name="Trails"
	parent.add_child(root)
	material.shader=preload("res://scripts/east29_crops_lookout.gdshader")
	material.set_shader_parameter("board",preload("res://assets/north/weathered_brown_planks_Diffuse.jpg"))
	material.set_shader_parameter("grain",preload("res://assets/north/weathered_brown_planks_nor_gl.jpg"))
	material.set_shader_parameter("aggregate",preload("res://assets/concrete_pavement_02_Diffuse.jpg"))
	material.set_shader_parameter("pavement",preload("res://assets/worn_asphalt_Diffuse.jpg"))
	g.climate(material)
	var records=GUIDE.get_meta("stations",{})
	var k=w.g.get("k")
	for key in records:
		var site=records[key]
		sites[key]=site.site
		var body=StaticBody3D.new()
		body.name=site.site.name
		body.transform=site.frame
		body.shape_owner_add_shape(body.create_shape_owner(body),site.hull)
		root.add_child(body)
		var deck=MeshInstance3D.new()
		deck.mesh=site.mesh
		deck.material_override=material
		deck.visibility_range_end=777. if key in [207,209,212] else 447.
		deck.visibility_range_end_margin=41.
		deck.lod_bias=.72
		body.add_child(deck)
		if LAMPLIGHT.has(key):
			deck.set_instance_shader_parameter("warm_source",site.frame*LAMPLIGHT[key][0])
			deck.set_instance_shader_parameter("warm_fill",site.frame*LAMPLIGHT[key][1])
		for row in site.notices:
			var label=Label3D.new()
			if k and k.get("font"):label.font=k.font
			label.text=row[0]
			label.position=row[1]
			label.rotation.y=row[2]
			label.font_size=56
			label.pixel_size=row[3]/56.
			label.outline_size=0
			label.modulate=Color("fff3d9")
			label.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
			label.visibility_range_end=63.
			label.visibility_range_end_margin=7.
			body.add_child(label)

func dress(g,cover,trees):
	flock=preload("res://scripts/east29_crops_flights.gd").new(sites,land.get("ibera")!=null)
	g.flights=flock
	var models=cover.model.slice(0,7)
	models.append(g.farms.tea)
	models.append(g.farms.distant_tea)
	var blossoms=cover.model[0].surface_get_material(0).duplicate()
	blossoms.set_shader_parameter("reach",117.)
	g.climate(blossoms,true)
	for source in BORDERS:
		var mesh=source.duplicate()
		mesh.surface_set_material(0,blossoms)
		models.append(mesh)
	models.append_array([trees[12],trees[13],trees[11]])
	for record in GUIDE.get_meta("stations",{}).values():
		for strip in record.get("borders",[]):
			var index=strip[0]
			var group=MultiMesh.new()
			group.transform_format=MultiMesh.TRANSFORM_3D
			group.use_custom_data=true
			group.mesh=models[index]
			group.instance_count=strip[2].size()/16
			group.buffer=strip[2]
			var layer=MultiMeshInstance3D.new()
			layer.multimesh=group
			layer.position=strip[1]+record.frame.origin
			layer.visibility_range_end=REACH[index]
			layer.visibility_range_end_margin=6.
			layer.lod_bias=.434
			layer.extra_cull_margin=1.23
			if index==8:layer.visibility_range_begin=34.
			if index<7 or index in [8,9,10]:layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(layer)
			plants+=group.instance_count

func step(g,p:Vector3,dt:float):
	if flock:flock.step(g,p,dt)
	var night=land.get("night")
	if night==null:return
	if absf(night-last_light)>.01:
		material.set_shader_parameter("night",smoothstep(.04,.71,night))
		last_light=night
