extends RefCounted
const MATERIALS=preload("res://assets/east29_traffic/road_materials.tres")
# Four reused street posts, one batched road reflection sheet. A single
# junction fits inside the instancing radius. The rest cost no draw calls.
const Plan=preload("res://scripts/east29_plan.gd")
const Walkers=preload("res://scripts/east29_traffic_walkers.gd")
const ASSET="res://assets/east29_traffic/walk.res"
const LIMIT=28

var group=Node3D.new()
var corners=[]
var feet=StaticBody3D.new()
var stems=[]
var key=Vector2i(32767,32767)
# Cache the initial shader layout at script load. Keep time and weather
# local to the active traffic view.
var heads=MATERIALS.get_meta("walk").duplicate()
var wash=MATERIALS.get_meta("pool").duplicate()
var sheet
var mm
var mood=-1.
var wet=-1.
var mark=-INF

func _init(parent,resources={}):
	group.name="步行倒计时"
	group.visible=false
	heads.set_shader_parameter("enter_window",Walkers.CLIP)
	var asset=resources.get("walk")
	if not asset:asset=load(ASSET)
	# All four stems belong to the same corner set. Keep a single
	# broad-phase body, aligned with the visible posts only when nearby.
	var shaft=CylinderShape3D.new()
	shaft.radius=.094
	shaft.height=2.796
	feet.collision_layer=0
	feet.collision_mask=0
	group.add_child(feet)
	for j in 4:
		var stem=CollisionShape3D.new()
		stem.shape=shaft
		feet.add_child(stem)
		stems.append(stem)
		var item=MeshInstance3D.new()
		item.mesh=asset.get_meta("walk")
		item.material_override=heads
		item.visibility_range_end=86.
		item.visibility_range_end_margin=8.
		item.set_instance_shader_parameter("delay",.0 if j<2 else 30.)
		group.add_child(item)
		corners.append(item)
	parent.add_child(group)
	var plane=PlaneMesh.new()
	plane.size=Vector2(6.03,28.42)
	plane.center_offset=Vector3(.0,.0,-3.551)
	mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=plane
	mm.instance_count=LIMIT
	mm.visible_instance_count=0
	sheet=MultiMeshInstance3D.new()
	sheet.name="柏油路车灯反射"
	sheet.multimesh=mm
	sheet.material_override=wash
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visible=false
	parent.add_child(sheet)

func hide():
	if feet.collision_layer:feet.collision_layer=0
	group.visible=false
	sheet.visible=false

func _walk(at,clock):
	var nearest=Vector2i(((at-Plan.CENTRE)/(Plan.PITCH*3.)).round())
	var p=Plan.grid(nearest.x*3,nearest.y*3)
	var d2=p.distance_squared_to(at)
	var visible=absi(nearest.x)<=1 and absi(nearest.y)<=1 and d2<106.*106.
	var layer=1 if visible and d2<54.*54. else 0
	if feet.collision_layer!=layer:feet.collision_layer=layer
	if group.visible!=visible:group.visible=visible
	if not visible:return
	if key!=nearest:
		key=nearest
		group.position=Vector3(p.x,Plan.BASE,p.y)
		for j in 4:
			var n=0 if j<2 else 1
			var sign0=1. if (key.x*3+key.y*3+n)%2==0 else -1.
			var s=1. if j%2 else -1.
			var line=Vector3.RIGHT if n==0 else Vector3.BACK
			var side=Vector3.BACK if n==0 else Vector3.RIGHT
			var point=line*(8.756*s)+side*(12.414*sign0)
			var yaw=-s*PI*.5 if n==0 else (PI if s>0. else .0)
			corners[j].transform=Transform3D(Basis(Vector3.UP,yaw),point)
			stems[j].position=point+Vector3.UP*1.398
	if absf(clock-mark)>.044:
		mark=clock
		heads.set_shader_parameter("seconds",clock)

func _reflect(v,i,at):
	if i>=LIMIT:return i
	var delta=v.p-at
	if delta.length_squared()>82.*82.:return i
	var p=Vector3(delta.x,.0,delta.y)
	var tr=Transform3D(Basis(Vector3.UP,atan2(-v.f.x,-v.f.y)),p)
	var power=1.
	if v.serial<0:
		if v.road!=1 or absf(v.pos.y-Plan.BASE)>.087:return i
		power=-1. if v.tour.reverse else (.41 if v.beam else .0)
	mm.set_instance_transform(i,tr)
	mm.set_instance_custom_data(i,Color(v.half,float(v.brake),float(v.lights),power))
	return i+1

func step(view,flow,ride,at):
	if not flow or absf(at.y-Plan.BASE)>91.:
		hide()
		return
	var point=Vector2(at.x,at.z)
	var rain=view.wet
	var night=view.night
	if absf(night-mood)>.016 or absf(rain-wet)>.023:
		mood=night
		wet=rain
		heads.set_shader_parameter("night",night)
		heads.set_shader_parameter("wet",rain)
		wash.set_shader_parameter("night",night)
		wash.set_shader_parameter("rain",rain)
	_walk(point,view.clock)
	if night<.061 and rain<.214:
		sheet.visible=false
		return
	var count=0
	# Relative transforms keep the AABB tight as the observer moves.
	sheet.position=Vector3(point.x,Plan.BASE+.051,point.y)
	if ride and (ride.serial<0 or ride not in flow.near):count=_reflect(ride,count,point)
	for v in flow.near:count=_reflect(v,count,point)
	if mm.visible_instance_count!=count:mm.visible_instance_count=count
	sheet.visible=count>0
