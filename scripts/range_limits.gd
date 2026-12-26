extends RefCounted
# All travel systems use these world-space edges. The collision survey extends
# 40 m beyond the walking boundary and 44 m past the navigable boundary.
const WEST=-3032.
const EAST=2032.
const NORTH=-2032.
const SOUTH=3032.
const SPAN=5120.
const ATLAS_ORIGIN=Vector2(-3072.,-2048.)

static func contains(p:Vector3,margin:float=0.)->bool:
	return p.x>=WEST+margin and p.x<=EAST-margin and p.z>=NORTH+margin and p.z<=SOUTH-margin

static func clamp_position(p:Vector3,margin:float=0.)->Vector3:
	return Vector3(clampf(p.x,WEST+margin,EAST-margin),p.y,clampf(p.z,NORTH+margin,SOUTH-margin))
