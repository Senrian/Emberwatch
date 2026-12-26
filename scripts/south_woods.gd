extends RefCounted
const Grade=preload("res://scripts/south_grade.gd")
const Reserve=preload("res://scripts/south_reserve.gd")
static func seed_hills(woodland):
	var env=woodland.env
	var rng=RandomNumberGenerator.new()
	rng.seed=80091
	var forest=FastNoiseLite.new()
	forest.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	forest.frequency=.015
	forest.seed=512
	# A wide coastal mosaic, with open sight lines to the three stations.
	for i in 32600:
		var bank=i<2450
		var x=rng.randf_range(-1940.,-1490.) if bank else rng.randf_range(-1945.,1825.)
		var z=rng.randf_range(1010.,2029.) if bank else rng.randf_range(2029.,3000.)
		if x> -665. and x<881. and absf(z-Grade.axis(x))<16.:continue
		if env.apron(x,z) or env.trail(x,z)<6.2:continue
		var h=env.height(x,z)
		if h< -7.2:continue
		var near=forest.get_noise_2d(x,z)
		var dune=h<-.9
		var slope=env.slope(x,z).y
		var rock=slope<.74 or dune
		if rock:
			if rng.randf()>.37:continue
			var id=6 if dune and rng.randf()<.42 else (4 if rng.randf()<.73 else 5)
			_plant(woodland,id,Vector3(x,h,z),rng.randf_range(.22,.66) if id==6 else rng.randf_range(.64,3.26))
		elif near+rng.randf_range(-.34,.32)>.012:
			var kind=0 if h>59. or slope<.86 else (2 if near>.35 else 1)
			var density=clampf(.842+near*.32,.58,1.18)
			_plant(woodland,kind,Vector3(x,h,z),density*rng.randf_range(.59,1.31))

static func _plant(woodland,id,p,scale):
	if Reserve.groves(p.x,p.z,1.65):
		# Match add()'s random draw count outside the reserved footprint.
		# This leaves the old proportions of every unrelated tree intact.
		if id<4:woodland.rng.randf_range(.87,1.2)
		woodland.rng.randf_range(.0,TAU)
		return
	woodland.add(id,p,scale,true)
