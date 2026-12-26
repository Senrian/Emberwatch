extends RefCounted
# Reuse the forked specimen from the canyon's scanned three-branch cluster.
const SEAT=Vector3(.0,1.034,-1.233)
var mesh=ArrayMesh.new()
var pose:Transform3D

func _init():
	var asset=load("res://assets/canyon/dry_branches_medium_01.glb").instantiate()
	var source=asset.find_children("*","MeshInstance3D",true,false)[0].mesh
	var arrays=source.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var fork=PackedInt32Array()
	for j in range(0,index.size(),3):
		if points[index[j]].x>=-.16:continue
		for k in 3:fork.append(index[j+k])
	arrays[Mesh.ARRAY_INDEX]=fork
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,source.surface_get_material(0))
	var angle=Basis(Vector3.RIGHT,.74).scaled_local(Vector3(1.42,1.42,1.85))
	var base=Vector3(-.445,.159,-.361)
	pose=Transform3D(angle,SEAT-angle*base)
	# Find the top of the scan at the perch, rather than its bounding box.
	var hit_y=-INF
	for j in range(0,fork.size(),3):
		var above=SEAT+Vector3.UP*.084
		var pt=Geometry3D.ray_intersects_triangle(above,Vector3.DOWN,pose*points[fork[j]],pose*points[fork[j+1]],pose*points[fork[j+2]])
		if pt!=null:hit_y=maxf(hit_y,pt.y)
	if is_finite(hit_y):pose.origin.y+=SEAT.y-hit_y
	asset.free()
