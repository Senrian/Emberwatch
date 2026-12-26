extends RefCounted

# Linen apron and soft flour cap share the baker's bind pose. The overlapping
# apron panels are weighted along the spine; the hem follows both thighs.
const CLOTH=preload("res://scripts/alpine_linenwork.gdshader")
var v=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var bias=PackedVector2Array()
var bones=PackedInt32Array()
var weights=PackedFloat32Array()
var indices=PackedInt32Array()
var head
var joints=[]
var legs=[]

func _seam(base,stride,i,j):
	if j==0 or i==0:return
	var index=base+(j-1)*stride+i-1
	var b=index+stride
	indices.append_array(PackedInt32Array([index,b,index+1,index+1,b,b+1]))

func _skin(point):
	var y=point.y
	for j in joints.size()-1:
		var lower=joints[j]
		var upper=joints[j+1]
		if y<upper.y:
			var w=smoothstep(lower.y,upper.y,y)
			var hem=.72*(1.-smoothstep(.551,.909,y))
			var left=hem*smoothstep(-.117,.117,point.x)
			bones.append_array(PackedInt32Array([int(lower.x),int(upper.x),legs[0],legs[1]]))
			weights.append_array(PackedFloat32Array([(1.-hem)*(1.-w),(1.-hem)*w,hem-left,left]))
			return
	bones.append_array(PackedInt32Array([int(joints[-1].x),0,0,0]))
	weights.append_array(PackedFloat32Array([1.,.0,.0,.0]))

func _apron():
	var rows=[
		[.572,.239,.211,1.727],[.589,.235,.211,1.722],[.642,.228,.212,1.716],
		[.717,.224,.215,1.711],[.808,.22,.211,1.703],[.879,.218,.197,1.712],
		[.958,.214,.188,1.686],[.983,.214,.19,1.671],[1.021,.21,.191,1.569],
		[1.049,.201,.192,1.381],[1.092,.192,.191,1.021],[1.171,.185,.187,.811],
		[1.252,.193,.178,.781],[1.312,.183,.168,.763],[1.389,.176,.153,.766],
		[1.411,.176,.148,.772]]
	var width=49
	for j in rows.size():
		var row=rows[j]
		for i in width:
			var t=float(i)/(width-1)
			var a=(t*2.-1.)*row[3]
			var fold=(.0047+.005*(1.-smoothstep(.603,1.073,row[0])))*sin(a*12.1+.642*j)
			var point=Vector3((row[1]+fold)*sin(a),row[0]-.012*cos(a*2.46),.008+(row[2]+fold)*cos(a))
			v.append(point)
			n.append(Vector3(sin(a),-.016,cos(a)).normalized())
			uv.append(Vector2(t,row[0]))
			bias.append(Vector2(.0,.0))
			_skin(point)
			_seam(0,width,i,j)
	for s in [-1.,1.]:
		var rows2=[Vector3(.091,1.364,.145),Vector3(.092,1.417,.131),Vector3(.096,1.473,.104),Vector3(.103,1.509,.069),Vector3(.107,1.531,.012),Vector3(.106,1.524,-.059),Vector3(.104,1.493,-.106),Vector3(.11,1.397,-.148),Vector3(.142,1.111,-.138),Vector3(.171,1.028,-.125)]
		var start=v.size()
		for j in rows2.size():
			for i in 2:
				var p=rows2[j]
				p.x=s*(p.x+(float(i)-.5)*.032)
				v.append(p)
				n.append(Vector3(.0,.41,1. if j<5 else -1.).normalized())
				uv.append(Vector2(.312+.016*i,p.y))
				bias.append(Vector2(1.,.0))
				_skin(p)
				_seam(start,2,i,j)
	var first=v.size()
	for j in 2:
		for i in 49:
			var t=i*TAU/48.
			var p=Vector3(.227*sin(t),.963+.051*j,.201*cos(t)+.008)
			v.append(p)
			n.append(Vector3(sin(t),.0,cos(t)))
			uv.append(Vector2(float(i)/48.,p.y))
			bias.append(Vector2(1.,.0))
			_skin(p)
			_seam(first,49,i,j)

func _cap():
	var rows=[Vector2(.09,1.726),Vector2(.112,1.732),Vector2(.113,1.748),Vector2(.11,1.789),Vector2(.109,1.794),
		Vector2(.125,1.797),Vector2(.131,1.813),Vector2(.134,1.844),Vector2(.128,1.865),Vector2(.09,1.873),Vector2(.0,1.876)]
	var start=v.size()
	for j in rows.size():
		var band=rows[j]
		for i in 81:
			var t=float(i)/80.
			var a=t*TAU
			var pleat=.004*sin(a*20.+band.y*17.1) if j>4 else .0
			var p=Vector3((band.x+pleat)*sin(a),band.y+.007*sin(a)+.003*cos(a),.015+(band.x+pleat)*1.14*cos(a))
			v.append(p)
			n.append(Vector3(sin(a),1.814 if j>=8 else .04,cos(a)).normalized())
			uv.append(Vector2(t,p.y))
			bias.append(Vector2(2.,.0))
			bones.append_array(PackedInt32Array([head,0,0,0]))
			weights.append_array(PackedFloat32Array([1.,.0,.0,.0]))
			_seam(start,81,i,j)

func dress(actor,sk):
	head=sk.find_bone("mixamorig_Head")
	for name in ["Hips","Spine","Spine1","Spine2","Neck"]:
		var idx=sk.find_bone("mixamorig_"+name)
		joints.append(Vector2(idx,sk.get_bone_global_rest(idx).origin.y))
	legs=[sk.find_bone("mixamorig_RightUpLeg"),sk.find_bone("mixamorig_LeftUpLeg")]
	_apron()
	_cap()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=bias
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=indices
	var m=MeshInstance3D.new()
	m.mesh=ArrayMesh.new()
	m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var material=ShaderMaterial.new()
	material.shader=CLOTH
	m.material_override=material
	m.skin=actor.find_child("Outfit_original",true,false).skin
	m.skeleton=NodePath("..")
	sk.add_child(m)
