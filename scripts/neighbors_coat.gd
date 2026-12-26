extends RefCounted

# Rest-space collar and watch cap. Both are skinned to the actor's own
# skeleton, so they follow the neck and shoulders during every gesture.
const STEPS=56
var pos=PackedVector3Array()
var nor=PackedVector3Array()
var uv=PackedVector2Array()
var knit=PackedVector2Array()
var bones=PackedInt32Array()
var weights=PackedFloat32Array()
var indices=PackedInt32Array()
var cap=false
var id

func _knit(origin,profile,aspect,anchor,base):
	var first=pos.size()
	for j in profile.size():
		var point=profile[j]
		var slope=(profile[mini(profile.size()-1,j+1)]-profile[maxi(0,j-1)]).normalized()
		for k in STEPS+1:
			var u=float(k)/STEPS
			var v=float(j)/(profile.size()-1)
			var a=u*TAU
			var wav=.002*cos(5.*a+.821*j)+.0008*sin(a*9.+v)
			var r=point.x+wav
			if cap:r*=.928 if id==0 else .853
			if not cap:r*=.93+.054*sin(v*PI)
			var dip=-.006*cos(a)+.002*sin(3.*a) if cap else -.032*cos(a)+.007*sin(a*3.+j*.27)
			pos.append(origin+Vector3(r*sin(a),point.y+dip,(r*aspect)*cos(a)))
			nor.append(Vector3(sin(a)*slope.y,-slope.x,cos(a)*slope.y/aspect).normalized())
			uv.append(Vector2(u,v))
			knit.append(Vector2(1. if cap else .0,point.y))
			var force=1. if cap else lerpf(.16,.91,v)
			bones.append_array(PackedInt32Array([anchor,base,0,0]))
			weights.append_array(PackedFloat32Array([force,1.-force,0.,0.]))
			if j>0 and k>0:
				var i=first+(j-1)*(STEPS+1)+k-1
				var b=i+STEPS+1
				indices.append_array(PackedInt32Array([i,b,i+1,i+1,b,b+1]))

func dress(node,sk,index):
	id=index
	var face=node.find_child("Body",true,false)
	var skin=face.get_active_material(0).duplicate()
	skin.albedo_color=Color("efeee9") if id==0 else Color("cfccd0")
	skin.metallic_specular=.237
	face.set_surface_override_material(0,skin)
	var outfit=node.find_child("Outfit_original",true,false)
	var neck=sk.find_bone("mixamorig_Neck")
	var chest=sk.find_bone("mixamorig_Spine2")
	var head=sk.find_bone("mixamorig_Head")
	var eye=sk.find_bone("mixamorig_LeftEye")
	var c=sk.get_bone_global_rest(neck).origin+Vector3(0.,-.007,.032)
	_knit(c,[Vector2(.095,-.096),Vector2(.149,-.085),Vector2(.166,-.072),Vector2(.164,-.057),Vector2(.154,-.051),Vector2(.159,-.043),Vector2(.151,-.024),Vector2(.139,-.019),Vector2(.137,-.006),Vector2(.143,.001),Vector2(.138,.016),Vector2(.117,.031),Vector2(.114,.047),Vector2(.10,.059),Vector2(.035,.037)],.883,neck,chest)
	if id!=1:
		cap=true
		c=sk.get_bone_global_rest(head).origin
		c.y=sk.get_bone_global_rest(eye).origin.y-.009
		c.z+=.002
		_knit(c,[Vector2(.086,.049),Vector2(.109,.04),Vector2(.115,.044),Vector2(.115,.064),Vector2(.114,.084),Vector2(.111,.092),Vector2(.106,.092),Vector2(.108,.105),Vector2(.104,.13),Vector2(.091,.153),Vector2(.067,.174),Vector2(.042,.189),Vector2(.02,.194),Vector2(.0,.195)],1.166,head,head)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pos
	a[Mesh.ARRAY_NORMAL]=nor
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=knit
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=indices
	var item=MeshInstance3D.new()
	item.mesh=ArrayMesh.new()
	item.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var wool=ShaderMaterial.new()
	wool.shader=preload("res://scripts/neighbors_wool.gdshader")
	wool.set_shader_parameter("wool",[Color("762f24"),Color("485d52"),Color("936239")][id])
	wool.set_shader_parameter("cap",[Color("433634"),Color("27313a"),Color("304653")][id])
	item.material_override=wool
	item.skin=outfit.skin
	item.skeleton=NodePath("..")
	sk.add_child(item)
	_jacket(outfit)
	var hands=node.find_child("Skin_original",true,false)
	if hands:
		var gloves=hands.get_active_material(0).duplicate()
		gloves.albedo_color=Color("3c3839")
		gloves.roughness=.901
		hands.material_override=gloves

func _jacket(outfit):
	var original=outfit.get_active_material(0)
	var mesh=outfit.mesh
	if mesh.get_surface_count()!=1 or not original.albedo_texture:return
	var f=mesh.surface_get_format(0)
	if f&(Mesh.ARRAY_FORMAT_CUSTOM0|Mesh.ARRAY_FORMAT_CUSTOM1|Mesh.ARRAY_FORMAT_CUSTOM2|Mesh.ARRAY_FORMAT_CUSTOM3):return
	var a=mesh.surface_get_arrays(0)
	var coordinates=PackedVector2Array()
	var colors=PackedColorArray()
	for p in a[Mesh.ARRAY_VERTEX]:
		coordinates.append(Vector2(p.x,p.y))
		colors.append(Color(.5+p.z,1.,1.))
	a[Mesh.ARRAY_TEX_UV2]=coordinates
	a[Mesh.ARRAY_COLOR]=colors
	var shell=ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	outfit.mesh=shell
	var fabric=ShaderMaterial.new()
	fabric.shader=preload("res://scripts/neighbors_jacket.gdshader")
	fabric.set_shader_parameter("base",original.albedo_texture)
	if original.normal_texture:fabric.set_shader_parameter("detail",original.normal_texture)
	fabric.set_shader_parameter("kind",id)
	outfit.material_override=fabric
