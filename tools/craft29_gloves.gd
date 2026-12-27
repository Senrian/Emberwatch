extends SceneTree
# Repose the existing DanlyVostok glove and coat. The source rig's inverse
# binds are in micrometres. Work in a wrist frame, +Y back of the hand,
# -Z down the middle finger, X across the knuckles. All rig solving is offline.
const Wear=preload("res://tools/craft29_wear.gd")
const SOURCE="res://assets/models/soldier_tac.glb"
const TARGET="res://assets/craft29/gloves.res"
const METRES=.84e-6
const HAND=11
const DIGITS=[12,16,20,24,28] # Thumb, middle, ring, little, index
const V=Mesh.ARRAY_VERTEX
const N=Mesh.ARRAY_NORMAL
const T=Mesh.ARRAY_TANGENT
const UV=Mesh.ARRAY_TEX_UV
const I=Mesh.ARRAY_INDEX
const SHAPES=["Ready","Brace","Power","Pinch","Press"]
const ANGLES=[
	[[19.,39.,61.],[26.,46.,72.],[31.,48.,74.],[13.,35.,53.]],
	[[5.,12.,16.],[7.,12.,21.],[6.,17.,27.],[6.,14.,18.]],
	[[34.,101.,166.],[39.,108.,172.],[44.,109.,173.],[32.,96.,161.]],
	[[37.,79.,119.],[47.,92.,131.],[52.,106.,148.],[17.,76.,112.]],
	[[26.,92.,149.],[39.,102.,159.],[38.,99.,164.],[3.,5.,8.]]
]
const SPREAD=[
	[.018,.084,.181,-.086],
	[.018,.122,.264,-.148],
	[.016,.024,.004,-.058],
	[.031,.065,.126,-.086],
	[.016,.036,.098,-.08]
]
const THUMB=[
	[Vector3(-.34,-.49,-.82),Vector3(-.13,-.46,-.91),Vector3(.12,-.32,-.88)],
	[Vector3(-.65,-.26,-.72),Vector3(-.21,-.113,-.91),Vector3(.19,.06,-.96)],
	[Vector3(-.39,-.51,-.716),Vector3(.55,-.41,-.66),Vector3(.81,-.262,-.5)],
	[Vector3(-.47,-.52,-.71),Vector3(.063,-.59,-.796),Vector3(.69,-.26,-.68)],
	[Vector3(-.34,-.4,-.841),Vector3(.22,-.45,-.817),Vector3(.61,-.381,-.737)]
]
var wrist:Vector3
var canonical:Basis
var joints={}
var hands
var sleeve
var errors=0

func _initialize():
	var source=load(SOURCE).instantiate()
	hands=source.find_child("Object_115",true,false)
	sleeve=source.find_child("Object_107",true,false)
	if not hands or not sleeve:
		push_error("Tactical rig mesh identifiers changed")
		source.free()
		quit(1)
		return
	measure()
	var archive=Resource.new()
	var poses=[]
	for shape in SHAPES.size():
		poses.append(solve(shape))
	for side in [1,-1]:
		var key="right" if side==1 else "left"
		var glove=glove_surface(poses,side)
		var cuff=arm_surface(side)
		archive.set_meta(key+"_hand",glove)
		archive.set_meta(key+"_arm",cuff)
		archive.set_meta(key+"_sleeve",Wear.new().cut(side,true))
		archive.set_meta(key+"_upper",Wear.new().cut(side,false))
		archive.set_meta(key+"_cuff",Wear.new().wrist(side))
		print(key," hand ",glove.get_aabb()," jacket ",cuff.get_aabb())
		print("glove verts ",glove.surface_get_array_len(0)," arm verts ",cuff.surface_get_array_len(0)," poses ",glove.get_blend_shape_count())
	var err=ResourceSaver.save(archive,TARGET,ResourceSaver.FLAG_COMPRESS) if not errors else ERR_INVALID_DATA
	if err!=OK:push_error(error_string(err))
	source.free()
	quit(1 if err!=OK else 0)

func measure():
	var rig=hands.skin
	wrist=rig.get_bind_pose(HAND).affine_inverse().origin
	var finger=rig.get_bind_pose(16).affine_inverse().origin
	var index=rig.get_bind_pose(28).affine_inverse().origin
	var pinky=rig.get_bind_pose(24).affine_inverse().origin
	var back=(wrist-finger).normalized()
	var dorsal=back.cross(pinky-index).normalized()
	canonical=Basis(dorsal.cross(back),dorsal,back).transposed()
	for j in range(10,32):
		var p=rig.get_bind_pose(j).affine_inverse().origin
		var q=orient(p)
		if p.length_squared()<.01:
			# Mixamo leaf bones with no weighted vertices have identity binds.
			# Retain the rig's preceding segment as the distal phalanx axis.
			var len=.027 if j==15 else .03
			q=joints[j-1]+(joints[j-1]-joints[j-2]).normalized()*len
		joints[j]=q
	assert(rig.get_bind_name(HAND).begins_with("mixamorig_RightHand_"))
	assert(joints[16].distance_to(Vector3(.0,.0,-.0973))<.002)

func orient(p):
	return canonical*((p-wrist)*METRES)

func solve(shape):
	var pose={}
	for d in DIGITS.size():
		var root=DIGITS[d]
		var q=joints[root]
		for j in 3:
			var b=root+j
			var axis=joints[b+1]-joints[b]
			var rest=Basis.looking_at(axis.normalized(),Vector3.UP)
			var goal:Basis
			if d==0:
				goal=Basis.looking_at(THUMB[shape][j].normalized(),Vector3.UP)
			else:
				var bend=deg_to_rad(ANGLES[shape][d-1][j])
				var spread=SPREAD[shape][d-1]
				goal=Basis(Vector3.UP,-spread)*Basis(Vector3.RIGHT,-bend)
			var rot=goal*rest.transposed()
			pose[b]=Transform3D(rot,q-rot*joints[b])
			q+=rot*axis
		pose[root+3]=pose[root+2]
		print(SHAPES[shape]," digit ",d," tip ",q)
	return pose

func glove_surface(poses,side):
	var mesh=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for j in range(1,SHAPES.size()):mesh.add_blend_shape(SHAPES[j])
	var raw=hands.mesh.surface_get_arrays(0)
	var selection=select(raw,true,side)
	var variants=[]
	var flips=Vector3(side,1,1)
	var uv=PackedVector2Array()
	for j in selection.vertices:uv.append(raw[UV][j])
	for pose in poses:
		var coords=PackedVector3Array()
		var normals=PackedVector3Array()
		var tangents=PackedFloat32Array()
		for j in selection.vertices:
			var p=orient(raw[V][j])
			var n=canonical*raw[N][j]
			var t=canonical*Vector3(raw[T][j*4],raw[T][j*4+1],raw[T][j*4+2])
			var score=.0
			var point=Vector3.ZERO
			var normal=Vector3.ZERO
			var tangent=Vector3.ZERO
			for k in 4:
				var b=raw[Mesh.ARRAY_BONES][j*4+k]
				var weight=raw[Mesh.ARRAY_WEIGHTS][j*4+k]
				if weight<=0.:continue
				var skin=pose.get(b,Transform3D.IDENTITY)
				point+=(skin*p)*weight
				normal+=(skin.basis*n)*weight
				tangent+=(skin.basis*t)*weight
				score+=weight
			assert(score>.98)
			point=point/score*flips
			normal=normal.normalized()*flips
			tangent=(tangent*flips).slide(normal).normalized()
			coords.append(point)
			normals.append(normal)
			tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,side*raw[T][j*4+3]]))
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[V]=coords
		arrays[N]=normals
		arrays[T]=tangents
		variants.append(arrays)
	selection.indices=refine(variants,uv,selection.indices)
	var base=variants.pop_front()
	base[UV]=uv
	base[I]=selection.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,variants)
	return mesh

# The game model was authored for viewing at several metres. Preserve the
# original silhouette, tangent space and UV islands while rounding the short
# edges of the articulated fingers for a 45 cm close-up. Each blend target
# must have the same topology. Weld normals for displacement only, so a
# split texture seam never opens when the thumb curls around a tool.
func refine(variants,uv,indices):
	var edges={}
	var split=[]
	var faces=PackedInt32Array()
	for j in range(0,indices.size(),3):
		var abc=[indices[j],indices[j+1],indices[j+2]]
		var mids=[]
		for h in 3:
			var a=abc[h]
			var b=abc[(h+1)%3]
			var key=Vector2i(mini(a,b),maxi(a,b))
			if not edges.has(key):
				edges[key]=uv.size()
				split.append(key)
				uv.append((uv[a]+uv[b])*.5)
			mids.append(edges[key])
		for h in 3:
			faces.append_array(PackedInt32Array([abc[h],mids[h],mids[(h+2)%3]]))
		faces.append_array(PackedInt32Array(mids))
	for shape in variants:
		var verts=shape[V]
		var normals=shape[N]
		var tangents=shape[T]
		var welded={}
		var keys=[]
		for j in verts.size():
			var key=Vector3i((verts[j]*100000.).round())
			keys.append(key)
			welded[key]=welded.get(key,Vector3.ZERO)+normals[j]
		for key in welded:welded[key]=welded[key].normalized()
		for pair in split:
			var a=pair.x
			var b=pair.y
			var na=welded[keys[a]]
			var nb=welded[keys[b]]
			var delta=verts[b]-verts[a]
			var lift=(nb*nb.dot(delta)-na*na.dot(delta))*.106
			if na.dot(nb)<-.164:lift=Vector3.ZERO
			lift=lift.limit_length(minf(.00224,delta.length()*.117))
			var p=(verts[a]+verts[b])*.5+lift
			var n=normals[a]+normals[b]
			n=n.normalized() if n.length_squared()>.05 else normals[a]
			var ta=Vector3(tangents[4*a],tangents[4*a+1],tangents[4*a+2])
			var tb=Vector3(tangents[4*b],tangents[4*b+1],tangents[4*b+2])
			var t=(ta+tb).slide(n)
			t=t.normalized() if t.length_squared()>.05 else ta
			verts.append(p)
			normals.append(n)
			tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,tangents[a*4+3]]))
		assert(verts.size()==uv.size())
		shape[V]=verts
		shape[N]=normals
		shape[T]=tangents
	return faces

func arm_surface(side):
	var mesh=ArrayMesh.new()
	var raw=sleeve.mesh.surface_get_arrays(0)
	var selection=select(raw,false,side)
	var flips=Vector3(side,1,1)
	var coords=PackedVector3Array()
	var normals=PackedVector3Array()
	var tangents=PackedFloat32Array()
	var uv=PackedVector2Array()
	for j in selection.vertices:
		var p=orient(raw[V][j])
		var n=canonical*raw[N][j]
		var t=canonical*Vector3(raw[T][j*4],raw[T][j*4+1],raw[T][j*4+2])
		# Undo the source forearm's slight abduction and merge into the cuff.
		p.x-=.009+.019*p.z
		p.y-=.008*smoothstep(.184,.28,p.z)+.47*maxf(.0,p.z-.231)
		p.x*=.931
		p.y*=.932
		p.z=.022+p.z*(.416 if p.z<0. else .982)
		coords.append(p*flips)
		normals.append(n*flips)
		t=t*flips
		tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,side*raw[T][j*4+3]]))
		uv.append(raw[UV][j])
	var base=[]
	base.resize(Mesh.ARRAY_MAX)
	base[V]=coords
	base[N]=normals
	base[T]=tangents
	base[UV]=uv
	base[I]=selection.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base)
	return mesh

func select(raw,hand,side):
	var verts=[]
	var lookup={}
	var faces=PackedInt32Array()
	for j in raw[V].size():
		var q=raw[V][j]
		if q.x>=0.:continue
		if not hand and (q.x>-.313e6 or orient(q).z>.236):continue
		lookup[j]=verts.size()
		verts.append(j)
	for j in range(0,raw[I].size(),3):
		var a=raw[I][j]
		var b=raw[I][j+1]
		var c=raw[I][j+2]
		if not lookup.has(a) or not lookup.has(b) or not lookup.has(c):continue
		faces.append(lookup[a])
		faces.append(lookup[b if side>0 else c])
		faces.append(lookup[c if side>0 else b])
	assert(faces.size()>300)
	return {"vertices":verts,"indices":faces}
