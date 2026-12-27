extends SceneTree
# Exercise the same forward avoidance height as the boat in sailing.gd.
# Includes each reef, basalt platform, gate pier and both transit openings.
const Coast=preload("res://scripts/east29_crops_coast.gd")
const W=preload("res://scripts/east29_plan.gd").COLS
const H=preload("res://scripts/east29_plan.gd").ROWS
const WATER=-8.
const BOW=WATER+1.097
var land={"ocean":null}
var hills:PackedFloat32Array
var checks=0
var mistakes=0
var sea
var state

func climate(_material,_soft=false):pass
func _initialize():test.call_deferred()

func check(ok:bool,label:String):
	checks+=1
	if ok:return
	mistakes+=1
	printerr("FAIL ",label)

func elevation(p:Vector3)->float:
	var u=p.x*.25
	var v=(p.z+1024.)*.25
	var k=int(u)+W*int(v)
	u-=int(u)
	v-=int(v)
	return 4.*lerpf(lerpf(hills[k],hills[k+1],u),lerpf(hills[k+W],hills[k+W+1],u),v)

func ray(a:Vector3,b:Vector3):
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))

func test():
	var scene=Node3D.new()
	root.add_child(scene)
	var f=FileAccess.open("res://assets/east29/delta.land",FileAccess.READ)
	f.seek((W-1)*4)
	hills=f.get_buffer(W*H*4).to_float32_array()
	f.close()
	sea=Coast.new(self,self,scene)
	await physics_frame
	await physics_frame
	state=scene.get_world_3d().direct_space_state
	var tight=100.
	var poor=100.
	for entry in sea.survey:
		var body=entry[0]
		var kind=entry[1]
		var scale=entry[2]
		var pose=body.global_transform
		var home=pose.origin
		var label=body.name
		var level=elevation(home)
		var size=body.get_child(1).mesh.get_aabb()
		var depth=level-(WATER+size.position.y*scale)
		poor=minf(depth,poor)
		check(depth>2.,str(label)+" root depth "+str(depth))
		var axes=[Vector3.ZERO] if kind else [Vector3.LEFT*15.2,Vector3.RIGHT*15.2]
		for shift in axes:
			var root_at=pose*shift
			root_at.y=BOW
			var hits=0
			var approach=0
			for j in 20:
				var forward=Vector3.FORWARD.rotated(Vector3.UP,TAU*j/20.)
				var contact=ray(root_at-forward*22.*scale,root_at+forward*6.*scale)
				if contact and contact.collider==body:
					hits+=1
					var first=contact.position-forward*4.19
					var short=ray(first,first+forward*4.88)
					if short and short.collider==body and short.normal.y<.77:approach+=1
			check(hits>3,str(label)+" radial hits "+str(hits))
			check(approach>1,str(label)+" bow hits "+str(approach))
		if kind!=0:continue
		var clearance=INF
		for x in [-2.6,-1.34,.0,1.34,2.6]:
			for y in [1.097,3.23,5.16]:
				var a=pose*Vector3(x/scale,y/scale,-22.)
				var b=pose*Vector3(x/scale,y/scale,22.)
				check(ray(a,b).is_empty(),str(label)+" passage")
				for i in 24:
					var at=a.lerp(b,i/23.)
					clearance=minf(clearance,-8.-elevation(at))
		check(clearance>1.89,str(label)+" draft "+str(clearance))
		print(label," minimum water under gate ",clearance)
		tight=minf(tight,clearance)
	print("Cliffs ",sea.points.size()," formations, ",sea.bodies.size()," rigid bodies, ",checks," checks / ",mistakes," errors. Min root depth ",poor," / min throat depth ",tight)
	quit(1 if mistakes else 0)
