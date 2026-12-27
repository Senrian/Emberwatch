extends RefCounted
# All travel systems use these world-space edges. The collision survey extends
# 40 m beyond the walking boundary and 44 m past the navigable boundary.
const WEST=-4056.
const EAST=4056.
const NORTH=-4056.
const SOUTH=4056.
const SPAN=8192.
const ATLAS_ORIGIN=Vector2(-4096.,-4096.)

# The original 8192 m square remains the reference frame for the northern
# map. The surrounding regions now complete one continuous rectangle.
const CHINA_EAST=20440.
const SEA_SOUTH=7128.

static func contains(p:Vector3,margin:float=0.)->bool:
	return p.x>=WEST+margin and p.x<=CHINA_EAST-margin and p.z>=NORTH+margin and p.z<=SEA_SOUTH-margin

static func clamp_position(p:Vector3,margin:float=0.)->Vector3:
	p.x=clampf(p.x,WEST+margin,CHINA_EAST-margin)
	p.z=clampf(p.z,NORTH+margin,SEA_SOUTH-margin)
	return p
