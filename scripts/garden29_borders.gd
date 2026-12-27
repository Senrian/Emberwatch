extends RefCounted
# Low planting behind and beside the actual cottages, never across a porch.
const Herbs=preload("res://scripts/understory_meshes.gd")
const FOLIAGE=preload("res://scripts/garden29_fields.gd")
const Air=preload("res://scripts/airways.gd")

static func frame_beds(g,cold:bool,coast:bool):
	if g.id in [12,19]:return
	var homes=[]
	for patch in g.reservations:
		if absf(patch[1]-3.86*3.86)>.006:continue
		if patch[0].distance_squared_to(Vector2(g.bearing.origin.x,g.bearing.origin.z))>8100.:continue
		homes.append(patch[0])
	for anchor in homes:
		var p=Vector3(anchor.x,0.,anchor.y)
		var delta=g.bearing.origin-p
		var side=delta.normalized().cross(Vector3.UP)
		var back=-delta.normalized()
		for flank in [-1.,1.]:
			var core=p+side*flank*g._r(3.98,4.316)+back*g._r(.52,1.48)
			if g.id in [31,32,33,34] and _apron(g.id,core):continue
			hedge(g,core,side*flank,back,cold,coast,anchor)
		var corner=p+back*g._r(3.45,4.17)+side*g._r(-1.62,1.62)
		if g.id in [31,32,33,34] and _apron(g.id,corner):continue
		hedge(g,corner,back,side,cold,coast,anchor)
	# Follow the two bands of the road; the stone edging is kept bare.
	if g.id>=35 and g.id<=50:
		for j in 15:
			var a=j*2.399963
			var foot=g.bearing.origin+Vector3.RIGHT.rotated(Vector3.UP,a)*g._r(12.,35.)
			if not g._open(foot,.59):continue
			if g.w.land.trail(foot.x,foot.z)>12. and j%2:continue
			hedge(g,foot,Vector3.RIGHT.rotated(Vector3.UP,a),Vector3.BACK.rotated(Vector3.UP,a),cold,coast,Vector2.INF)

static func _apron(id:int,p:Vector3)->bool:
	var space=Air.frame(id-31).affine_inverse()*p
	return absf(space.x)<22. or (absf(space.z-138.)<17.4 and absf(space.x+37.)<22.)

static func hedge(g,core:Vector3,outer:Vector3,along:Vector3,cold:bool,coast:bool,home:Vector2):
	var outlying=home==Vector2.INF
	var bush=Herbs.PINE if cold else (Herbs.BIRCH if g.theme=="秋林" or g.id==41 else Herbs.OAK)
	var variant=FOLIAGE.THRIFT if coast or g.theme in ["花篱","暖泉","花田"] else FOLIAGE.HIP
	if g.id==49:bush=Herbs.OAK
	var winter=g._r(.44,.73) if cold else .0
	var stem=g._r(.21,.89)
	for i in 19:
		var r=g._r(-1.55,1.48)
		var p=core+along*r+outer*g._r(-.54,.66)
		if outlying or i<3:
			if not g._open(p,.16):continue
		else:
			var point=Vector2(p.x,p.z)
			if point.distance_squared_to(home)<12.11 or g.clearance.blocked(point,.09):continue
			if g.w.land.trail(p.x,p.z)<3.96 or g.w.land.stream_at(p.x,p.z):continue
			var clear=true
			for patch in g.reservations:
				if patch[0]!=home and patch[0].distance_squared_to(point)<patch[1]+1.99:
					clear=false
					break
			if not clear:continue
		if g.id in [31,32,33,34] and _apron(g.id,p):continue
		var floor=g._surface(p)
		if floor.y< -7.22 or floor.x*floor.x+floor.z*floor.z>.342:continue
		p.y=floor.y-.028
		var colour=Color(g.rng.randf(),winter,g.rng.randf(),1.)
		var angle=g._r(.0,TAU)
		if i<2:
			var size=g._r(.28,.68)
			g._put(g.floor_layer.kit.meshes[bush],p,angle,size,size*g._r(.71,1.39),107.,false,floor,colour)
		elif i<5:
			var width=g._r(.12,.37)
			g._put(g.wood.meshes[4],p-Vector3.UP*.018,angle,width,width*.58,78.,false,floor)
		elif i<9:
			var size=g._r(.47,.88) if variant==FOLIAGE.HIP else g._r(.87,1.38)
			g._put(g.fields.clumps[variant],p,angle,size,size*g._r(.74,1.04),89.,false,floor,Color(stem,g.rng.randf(),g.rng.randf(),1.))
		else:
			var width=g._r(1.14,2.11)
			g._put(g.floor_layer.kit.meshes[Herbs.SEDGE],p,angle,width,width*g._r(.76,1.81),71.,false,floor,colour)
