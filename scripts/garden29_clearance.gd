extends RefCounted
# The measured surface spans 80 m either side of the original landing.
# The clearance query is independent of frame-rate and streaming order.
const SOURCE="res://assets/garden29/clearance.land"
var grids={}
var active=PackedByteArray()
var origin:Vector2
var east:Vector2
var south:Vector2

func _init():
	var stream=FileAccess.open(SOURCE,FileAccess.READ)
	if not stream:return
	while stream.get_position()+6577<=stream.get_length():
		var id=stream.get_32()
		var x=stream.get_float()
		var z=stream.get_float()
		var angle=stream.get_float()
		var axis=Vector2(cos(angle),-sin(angle))
		grids[id]=[Vector2(x,z),axis,stream.get_buffer(6561)]

func visit(id:int):
	if not grids.has(id):
		active=PackedByteArray()
		return
	var field=grids[id]
	origin=field[0]
	east=field[1]
	south=Vector2(-east.y,east.x)
	active=field[2]

func blocked(p:Vector2,pad:float)->bool:
	if active.is_empty():return false
	var v=p-origin
	var u=v.dot(east)*.5+40.
	var w=v.dot(south)*.5+40.
	var x=roundi(u)
	var z=roundi(w)
	if x<0 or x>80 or z<0 or z>80:return false
	var radius=active[z*81+x]*.0625
	return radius<.86+pad+2.*Vector2(x-u,z-w).length()
