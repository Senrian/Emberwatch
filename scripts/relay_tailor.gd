extends RefCounted
class Knitwear:
	extends "res://scripts/neighbors_coat.gd"
	func _jacket(_outfit):pass

const FABRICS=["566951","893132","bd7831","384754","46635e","805142","2a4956","415274","cead74","8e523a","7a7d67","bca078","403f42","497170"]
const LACES=["c09b6c","312d25","ad734a","e1d8c1","53646e","4a3028","ad5032"]
const WOMEN=[1,3]
const SNOW=[11,12,13,14,15,20,21,22,24,32,33,35]
# Keep the two job roles distinct even at adjacent stops.
const CAST={
1:[0,1],2:[3,2],3:[1,4],4:[2,3],5:[3,5],6:[1,2],7:[4,1],8:[5,0],9:[1,5],10:[0,3],11:[3,4],12:[2,0],
13:[1,5],14:[3,2],15:[4,1],16:[0,3],17:[1,4],18:[3,5],20:[5,1],21:[3,2],22:[1,0],23:[4,5],24:[2,3],
31:[3,4],32:[0,1],33:[2,5],34:[1,4],35:[3,5],36:[2,1],37:[3,0],38:[1,4],39:[4,3],40:[3,2],41:[0,1]}
var walks={}
var garments={}

func role(i):
	if i in [2,4,8,17,21,35,36,41]:return 1
	if i in [1,9,10,37,40]:return 0
	if i in [3,5,6,7,13,16,18,20,22,23,39]:return 2
	return 3 if i in SNOW else 4

func uniform(node,i,n):
	var skin=CAST[i][n]
	var woman=skin in WOMEN
	var sk=node.find_children("*","Skeleton3D",true,false)[0]
	var tint=Color(FABRICS[(i*3+7*n)%FABRICS.size()])
	var band=Color(LACES[(i+3*n)%LACES.size()])
	var label=role(i)
	var cold=i in SNOW
	if n==1:
		if i in [1,6,12,31,32,33,34,40]:label=4
		else:label=3 if cold else (2 if label!=2 else 0)
	if cold and sk.find_bone("mixamorig_LeftEye")!=-1:
		Knitwear.new().dress(node,sk,0 if woman else 2)
		var cap=sk.get_child(sk.get_child_count()-1)
		if cap is MeshInstance3D and cap.material_override:
			cap.material_override.set_shader_parameter("wool",band)
			cap.material_override.set_shader_parameter("cap",tint.darkened(.18))
	var suit=node.find_child("Outfit_original",true,false)
	var source=suit.get_active_material(0)
	if not garments.has(skin):
		var a=suit.mesh.surface_get_arrays(0)
		# Preserve unposed xyz for seams and hems across differently-sized rigs.
		# Repack custom UVs before submitting the skinned surface.
		for j in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):a[j]=null
		var coords=PackedVector2Array()
		var z=PackedColorArray()
		for point in a[Mesh.ARRAY_VERTEX]:
			coords.append(Vector2(point.x,point.y))
			z.append(Color(.5+point.z,.0,.0))
		a[Mesh.ARRAY_TEX_UV2]=coords
		a[Mesh.ARRAY_COLOR]=z
		var cloth=ArrayMesh.new()
		cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		garments[skin]=cloth
	suit.mesh=garments[skin]
	var fabric=ShaderMaterial.new()
	fabric.shader=preload("res://scripts/relay_linen.gdshader")
	fabric.set_shader_parameter("weave",source.albedo_texture)
	if source.normal_texture:fabric.set_shader_parameter("grain",source.normal_texture)
	fabric.set_shader_parameter("neck",1.434 if woman else 1.536)
	fabric.set_shader_parameter("cloth",tint)
	fabric.set_shader_parameter("trim",band)
	fabric.set_shader_parameter("cut",label)
	fabric.set_shader_parameter("cold",cold)
	suit.material_override=fabric
	if cold:
		var gloves=node.find_child("Skin_original",true,false)
		var shell=gloves.get_active_material(0).duplicate()
		shell.albedo_color=tint.darkened(.23)
		shell.metallic_specular=.22
		gloves.material_override=shell
	if n:_stride(node,woman)

func _stride(node,woman):
	var key="olivia" if woman else "marcus"
	if not walks.has(key):
		var donor=load("res://assets/neighbors/"+key+".glb").instantiate()
		var src=donor.find_child("AnimationPlayer",true,false)
		var walk=src.get_animation("Walk").duplicate()
		var stride=1.12
		walk.loop_mode=Animation.LOOP_LINEAR
		for j in range(walk.get_track_count()-1,-1,-1):
			var which=str(walk.track_get_path(j))
			if not "mixamorig_" in which:
				walk.remove_track(j)
				continue
			if walk.track_get_type(j)!=Animation.TYPE_POSITION_3D or not which.ends_with("mixamorig_Hips"):continue
			var first=walk.position_track_interpolate(j,0.)
			var last=walk.track_get_key_value(j,walk.track_get_key_count(j)-1)
			stride=Vector2(last.x-first.x,last.z-first.z).length()/walk.length
			for t in walk.track_get_key_count(j):
				var p=walk.track_get_key_value(j,t)
				var linear=first.lerp(last,walk.track_get_key_time(j,t)/walk.length)
				walk.track_set_key_value(j,t,p-Vector3(linear.x,0,linear.z))
		donor.free()
		walks[key]=[walk,stride]
	var anim=node.find_child("AnimationPlayer",true,false)
	var library=AnimationLibrary.new()
	var motion=walks[key][0].duplicate()
	var rig=node.find_children("*","Skeleton3D",true,false)[0]
	for j in range(motion.get_track_count()-1,-1,-1):
		var path=motion.track_get_path(j)
		var joint=str(path).get_slice(":",1)
		if joint=="" or rig.find_bone(joint)<0:
			motion.remove_track(j)
			continue
		var address=anim.get_node(anim.root_node).get_path_to(rig)
		motion.track_set_path(j,NodePath(str(address)+":"+joint))
	library.add_animation("Walk",motion)
	anim.add_animation_library("route",library)
	node.set_meta("stride",maxf(.96,walks[key][1]))
