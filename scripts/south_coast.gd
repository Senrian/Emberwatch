extends "res://scripts/south_gables.gd"
# Compact fittings for the long sight lines along the coast. Shared batch
# profiles keep little ropes, fasteners and window fittings inexpensive.
var pegs={}
func reduced(shape,orientation):
	if shape is TorusMesh:
		var ratio=1.-shape.inner_radius
		var key=snappedf(ratio,.035)
		if not pegs.has(key):
			var ring=TorusMesh.new()
			ring.inner_radius=shape.inner_radius
			ring.outer_radius=shape.outer_radius
			ring.rings=16
			ring.ring_segments=4
			pegs[key]=ring
		return pegs[key]
	if shape==k.meshes.ball:
		if not pegs.has("floats"):
			var fruit=SphereMesh.new()
			fruit.radial_segments=10
			fruit.rings=5
			fruit.height=1.
			fruit.radius=.5
			pegs.floats=fruit
		return pegs.floats
	if shape==k.meshes.pipe or shape==k.meshes.round:
		var key="pipe" if shape==k.meshes.pipe else "post"
		if not pegs.has(key):
			var wood=CylinderMesh.new()
			wood.height=1.
			wood.radial_segments=6 if key=="pipe" else 14
			wood.rings=0
			pegs[key]=wood
		return pegs[key]
	return shape

func emit(shape,p,orientation,tone,surface):
	super.emit(reduced(shape,orientation),p,orientation,tone,surface)
