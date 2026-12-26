extends RefCounted
var base=Node3D.new()
var projection=ShaderMaterial.new()
var layout=[]
var ramp=[]
var moving
var tick=0.
var is_good=false

func _init(w):
	w.root.add_child(base)
	base.name="SurveyLamp"
	base.visible=false
	projection.shader=preload("res://scripts/wayhouse_ghost.gdshader")
	_box(Vector3(0,-.078,.2),Vector3(6.82,.156,6.68),.22,Vector3.ZERO,1.)
	for x in [-3.18,0.,3.18]:
		for z in [-2.92,.21,3.32]:
			_box(Vector3(x,-1.17,z),Vector3(.22,2.26,.22),.56)
	for s in [-1,1]:
		_box(Vector3(3.36*s,.46,2.45),Vector3(.065,.92,2.14),.24)
		_box(Vector3(2.182*s,.49,3.411),Vector3(2.24,.92,.065),.24)
		_box(Vector3(3.13*s,1.21,3.29),Vector3(.18,2.47,.18),.64)
		_box(Vector3(2.83*s,1.3,-.69),Vector3(.15,2.61,4.4),.15)
		_box(Vector3(1.73*s,.46,1.52),Vector3(2.17,.913,.164),.26)
		_box(Vector3(1.73*s,2.4,1.52),Vector3(2.17,.35,.164),.26)
		for x in [.72,2.72]:
			_box(Vector3(x*s,1.41,1.53),Vector3(.156,2.72,.182),.57)
		_box(Vector3(1.71*s,3.674,-.69),Vector3(4.035,.134,5.62),.21,Vector3(0,0,-.56*s))
		_box(Vector3(1.71*s,3.674,2.12),Vector3(4.035,.13,.12),.82,Vector3(0,0,-.56*s))
		_box(Vector3(3.41*s,2.61,-.69),Vector3(.15,.19,5.64),.67)
		_box(Vector3(3.35*s,0.,.21),Vector3(.085,.067,6.67),.93)
	_box(Vector3(0,1.33,-2.92),Vector3(5.65,2.62,.16),.116)
	_box(Vector3(0,2.55,2.63),Vector3(6.56,.12,2.36),.19,Vector3(.214,0,0))
	_box(Vector3(0,4.77,-.69),Vector3(.14,.125,5.68),.84)
	_box(Vector3(-2.,4.24,-2.4),Vector3(.34,1.54,.34),.53)
	_box(Vector3(0.,2.24,1.54),Vector3(1.46,.117,.16),.74)
	_pack(base,layout)
	layout=[]
	moving=Node3D.new()
	base.add_child(moving)
	_box(Vector3(0,-.058,1.2),Vector3(2.21,.116,2.4),.24,Vector3.ZERO,1.)
	for s in [-1,1]:
		_box(Vector3(1.08*s,.012,1.2),Vector3(.073,.057,2.4),.9)
		_box(Vector3(.21*s,.044,1.02),Vector3(.064,.025,.66),1.,Vector3(0,.697*s,0))
	_box(Vector3(0,.044,1.44),Vector3(.067,.031,1.27),1.)
	_pack(moving,layout)
	layout.clear()

func _box(p,size,alpha,rot=Vector3.ZERO,floor_grid=.0):
	layout.append([Transform3D(Basis.from_euler(rot).scaled_local(size),p),Color(alpha,floor_grid,0)])

func _pack(parent,array):
	var mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=BoxMesh.new()
	mesh.instance_count=array.size()
	for i in array.size():
		mesh.set_instance_transform(i,array[i][0])
		mesh.set_instance_custom_data(i,array[i][1])
	var item=MultiMeshInstance3D.new()
	item.multimesh=mesh
	item.material_override=projection
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)

func pose(at,angle,drop,valid):
	if not base.visible or is_good!=valid:
		is_good=valid
		projection.set_shader_parameter("tint",Color("74ebc1") if valid else Color("ff7661"))
	base.visible=true
	base.transform=Transform3D(Basis(Vector3.UP,angle),at)
	var slope=atan2(drop,2.4)
	moving.transform=Transform3D(Basis(Vector3.RIGHT,slope).scaled_local(Vector3(1.,1.,1./cos(slope))),Vector3(0.,.011,3.46))

func step(dt):
	tick+=dt
	projection.set_shader_parameter("tick",tick)

func hide():
	base.visible=false
