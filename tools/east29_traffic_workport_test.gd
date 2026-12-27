extends "res://tools/east29_traffic_water.gd"
# Exercises the actual player capsule on the physical geometry. The test
# spawns neither a main game nor a terrain chunk. It verifies every break
# in the ramp, the fishing pier, shore return and the office cross-walk.
const W=preload("res://scripts/east29_traffic_piers.gd")
var dock

func fit_body():
	var player=w.player
	player.collision_layer=2
	player.collision_mask=1
	player.floor_snap_length=.45
	player.floor_max_angle=deg_to_rad(48)
	var cs=CollisionShape3D.new()
	var sh=CapsuleShape3D.new()
	sh.radius=.31
	sh.height=1.76
	cs.shape=sh
	cs.position.y=.88
	player.add_child(cs)

func traverse(id,q,speed):
	var player=w.player
	var from=player.position
	var heading=(q-from)
	heading.y=0.
	var dist=heading.length()
	heading=heading.normalized()
	var worst=.0
	var last=from
	var jams=0
	for i in 2750:
		var need=q-player.position
		need.y=.0
		if need.length()<.104:break
		player.velocity=heading*minf(speed,need.length()*52.)-UP*.69
		player.move_and_slide()
		var p=player.position
		var z=p.z-W.BASE[id].z
		var dy=absf(p.y-W.surface(z,id))
		worst=maxf(worst,dy)
		if not p.is_finite() or dy>.2:
			check(false,"off board "+str(id)+" from "+str(from)+" to "+str(q)+" at "+str(p)+" error "+str(dy))
			break
		check(player.position.is_finite(),"capsule finite")
		if last.distance_to(p)<.00024:jams+=1
		else:jams=0
		if jams>6:break
		last=p
	check(player.position.distance_to(q)<.19,"walk %.2f m from %s to %s at %s max err %.3f"%[dist,from,q,player.position,worst])
	if detail:print(id," ",from," -> ",player.position," deviation ",snappedf(worst,.001))

func traverse_all(id,speed):
	w.player.position=W.BASE[id]+Vector3(.0,.006,1.)
	var mouth=W.pier(id)-Vector3.BACK*(W.LANDING-5.-W.WORKSIDE)
	traverse(id,mouth,speed)
	traverse(id,W.work(id)+Vector3.RIGHT*2.075,speed)
	traverse(id,mouth,speed)
	traverse(id,W.pier(id),speed)
	check(b.nearby() and fish.near()==id,"walk to vessel")
	traverse(id,W.BASE[id]+Vector3(.0,.0,2.),speed)

func run():
	root.add_child(w)
	w.setup()
	fit_body()
	b=w.boat
	fish=w.fish
	dock=b.basin
	# Eagerly retain both resources in this isolated test so one early
	# physics tick and one render-data update are predictable.
	for path in dock.SECTIONS:dock.books[path]=load(path)
	for id in W.SITES:
		reset(id)
		b.step(.025)
		check(dock.id==id and dock.built and dock.gear,"loaded harbour")
		await physics_frame
		for speed in [4.35,9.76]:traverse_all(id,speed)
		w.land.night=.91
		b.step(.032)
		check(dock.lit[0][0].visible and dock.lit[0][0].light_energy>1.,"powered lamps")
		if id==231:
			check(dock.bucket.position.y+dock.cord.scale.y>8.7,"hoist")
		else:check(dock.flotilla.size()==6,"longlines")
	w.player.position=Vector3.ZERO
	b.step(.025)
	check(not dock.id and not dock.built and dock.group==null,"offload")
	print("Harbour walk ",checks," checks, ",errors," errors")
	w.free()
	b=null
	fish=null
	dock=null
	quit(1 if errors else 0)
