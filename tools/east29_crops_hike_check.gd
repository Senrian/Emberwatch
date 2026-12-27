extends SceneTree
# Exercise the same capsule, gravity, acceleration and floor angle as the
# game. Start just over the first tread, climb and return in each setting.
const Views=preload("res://scripts/east29_crops_lookouts.gd")

class Stage extends Node3D:
	var g={}
	var land={}
	func climate(_material):pass

var w=Stage.new()
var walker=CharacterBody3D.new()
var failed=0
var visits=0
var walked=.0

func _initialize():
	run.call_deferred()

func run():
	root.add_child(w)
	w.add_child(walker)
	var views=Views.new(w,w,w)
	walker.collision_layer=2
	walker.collision_mask=1
	walker.floor_snap_length=.45
	walker.floor_max_angle=deg_to_rad(48.)
	var body=CollisionShape3D.new()
	var cap=CapsuleShape3D.new()
	cap.radius=.31
	cap.height=1.76
	body.shape=cap
	body.position.y=.88
	walker.add_child(body)
	var records=Views.GUIDE.get_meta("stations",{})
	for id in views.sites:
		var entry=views.sites[id]
		var a=records[id].way[0]
		var b=records[id].way[-1]
		var direction=b-a
		direction.y=.0
		var d=direction.length()
		direction/=d
		for sign_dir in [1.,-1.]:
			var start=a if sign_dir>0 else b
			var goal=b if sign_dir>0 else a
			var heading=direction*sign_dir
			walker.position=start+heading*.27+Vector3.UP*.29
			walker.velocity=Vector3.ZERO
			await physics_frame
			for i in 24:advance(Vector3.ZERO)
			var steps=0
			var airborne=0
			while steps<ceili(25.*d):
				var distance=(goal-walker.position).dot(heading)
				if distance<.49:break
				advance(heading)
				steps+=1
				if not walker.is_on_floor():airborne+=1
				if (steps%70)==0:await physics_frame
			var error=walker.position.distance_to(goal)
			var ok=error<.78 and airborne<10
			if not ok:
				failed+=1
				printerr("Blocked ",id," toward ",sign_dir," at ",walker.position," distance ",error," air ",airborne)
			else:
				walked+=d
				visits+=1
				print(entry.name," ",sign_dir," ",steps," frames, airborne ",airborne,", error ",snappedf(error,.01))
	print("Hikes ",visits," pass, ",failed," fail. ",snappedf(walked,.1)," m on foot")
	w.free()
	quit(1 if failed else 0)

func advance(direction:Vector3):
	var velocity=walker.velocity
	velocity.y=maxf(-23.,velocity.y-.318)
	velocity.x=move_toward(velocity.x,direction.x*5.56,.917)
	velocity.z=move_toward(velocity.z,direction.z*5.56,.917)
	walker.velocity=velocity
	walker.move_and_slide()
