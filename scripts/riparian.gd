extends RefCounted
# Willow galleries, rush beds and wind-borne leaves on the White Hart.
# The river's half-metre survey drives the water, air, birds and plants.
const DIR="res://assets/understory/"
const BARK="res://assets/models/tree_small_02_tree_small_02_branch_"
const WATERBANK=["sedge","rush","willowherb","dock","drift","leaf","pebbles","bankgrass"]
const POST=[42,146,230,317,389,479,518]
const CLEAR_ROOST=[586,597,894,915,1249,1290,1548,1637,1656,1897,1928]
const WIDTH=[.64,.61,.49,.69,.67,.16,1.01,.86]
const STEP=104
enum { SEDGE, RUSH, HERB, DOCK, LITTER, DRIFT, SHINGLE, SHORT }

var w
var land
var river
var spine:PackedFloat32Array
var root=Node3D.new()
var rng=RandomNumberGenerator.new()
var closures=PackedVector2Array()
var route={}
var walkway=PackedVector2Array()
var obstacles={}
var patches={}
var species=[]
var trees=[]
var stems=[]
var wind=[]
var bed=[]
var stands=PackedInt32Array([0,0,0,0,0,0,0,0])
var cheap=false
var bend
var stop_check=.0
var hidden=false
var last_touch=Vector3.INF
var trail=Vector3.ZERO
var pressure=.0
var contact_time=.0

func _init(world):
	w=world
	land=w.land
	river=w.rivers
	spine=river.spine
	root.name="WhiteHartBanks"
	w.root.add_child(root)
	cheap=w.g.fast
	rng.seed=572321
	var mail_path=FileAccess.get_file_as_bytes("res://assets/canyon/whitehart.path.trail").to_vector2_array()
	walkway=mail_path
	for j in POST:closures.append(mail_path[j])
	# The walked route can deviate from the older signed-distance survey
	# around sloping gravel bars. Reserve its actual line segments as well.
	for i in range(1,mail_path.size()):
		var a=mail_path[i-1]
		var b=mail_path[i]
		var segment=[a,b]
		for x in range(floori((minf(a.x,b.x)-6.4)/12.),floori((maxf(a.x,b.x)+6.4)/12.)+1):
			for z in range(floori((minf(a.y,b.y)-6.4)/12.),floori((maxf(a.y,b.y)+6.4)/12.)+1):
				var tile=Vector2i(x,z)
				if not route.has(tile):route[tile]=[]
				route[tile].append(segment)
	_art()
	_map_rocks()
	_galleries()
	_reeds()
	_stones()
	_fringe()
	_flush()
	bend=preload("res://scripts/riverbend.gd").new(self)
	obstacles.clear()
	route.clear()
	patches.clear()

func _wind(shader:Shader,field=false)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("tree_range",63. if cheap else 93.)
	if field:
		mat.set_shader_parameter("basin",land.basin_tex)
		mat.set_shader_parameter("grid",Vector4(land.sector.position.x,land.sector.position.y,land.cells.x,land.cells.y))
	w.trees.climates.append(mat)
	wind.append(mat)
	return mat

func _art():
	var wood=_wind(preload("res://scripts/riparian_wood.gdshader"),true)
	wood.set_shader_parameter("bark",load(BARK+"diff.jpg"))
	wood.set_shader_parameter("furrow",load(BARK+"nor_gl.jpg"))
	var hanging=_wind(preload("res://scripts/riparian_leaf.gdshader"),true)
	for i in 3:
		var tree=load(DIR+"willow"+str(i)+".res")
		tree.surface_set_material(0,wood)
		tree.surface_set_material(1,hanging)
		trees.append(tree)
	var stems_mat=_wind(preload("res://scripts/riparian_bed.gdshader"),true)
	var litter=_wind(preload("res://scripts/riparian_bed.gdshader"),true)
	litter.set_shader_parameter("drift",true)
	var drift=_wind(preload("res://scripts/riparian_drift.gdshader"),true)
	var shingle=_wind(preload("res://scripts/riparian_shingle.gdshader"),true)
	shingle.set_shader_parameter("granite",load("res://assets/north/rock_face_03_Diffuse.jpg"))
	shingle.set_shader_parameter("fissure",load("res://assets/north/rock_face_03_nor_gl.jpg"))
	for i in WATERBANK.size():
		var shape=load(DIR+WATERBANK[i]+".res")
		shape.surface_set_material(0,[stems_mat,stems_mat,stems_mat,stems_mat,litter,drift,shingle,stems_mat][i])
		species.append(shape)

func roll(a:float,b:float)->float:
	return rng.randf_range(a,b)

func _bank(j:int,offset:float)->Vector3:
	var i=j*8
	return Vector3(spine[i]-spine[i+5]*offset,spine[i+2],spine[i+1]+spine[i+4]*offset)

func _map_rocks():
	# During world creation physics has not yet run. Index the river's solid
	# convex hulls directly, so a willow cannot grow through a large boulder.
	for body in river.root.get_children():
		if not body is StaticBody3D or body.get_child_count()<11:continue
		var first=body.get_child(0)
		if not first is CollisionShape3D or not first.shape is ConvexPolygonShape3D:continue
		for hull in body.get_children():
			if not hull is CollisionShape3D or not hull.shape is ConvexPolygonShape3D:continue
			var frame=body.transform*hull.transform
			var origin=frame.origin
			if not land.sector.has_point(Vector2(origin.x,origin.z)):continue
			var vertices=hull.shape.points
			var bounds=AABB(frame*vertices[0],Vector3.ZERO)
			for v in vertices:bounds=bounds.expand(frame*v)
			bounds=bounds.grow(.26)
			var low=Vector2i(floori(bounds.position.x/8.),floori(bounds.position.z/8.))
			var high=Vector2i(floori(bounds.end.x/8.),floori(bounds.end.z/8.))
			for z in range(low.y,high.y+1):
				for x in range(low.x,high.x+1):
					var tile=Vector2i(x,z)
					if not obstacles.has(tile):obstacles[tile]=[]
					obstacles[tile].append(bounds)

func _covered(p:Vector3,extra:float)->bool:
	var cell=Vector2i(floori(p.x/8.),floori(p.z/8.))
	if not obstacles.has(cell):return false
	for box in obstacles[cell]:
		if box.has_point(p+Vector3.UP*extra):return true
	return false

func _reserve(p:Vector3,trail:float,margin:float)->bool:
	if p.x> -1102.-margin and p.x< -1068.+margin and p.z>320.-margin and p.z<365.+margin:return true
	if p.x>=-1087.-margin and p.x<=-1081.+margin and p.z>=364.-margin and p.z<=399.+margin:return true
	if trail<4.19+margin or land.trail(p.x,p.z)<5.7+margin:return true
	var pos=Vector2(p.x,p.z)
	var cell=Vector2i(floori(pos.x/12.),floori(pos.y/12.))
	for seg in route.get(cell,[]):
		var nearest=Geometry2D.get_closest_point_to_segment(pos,seg[0],seg[1])
		if nearest.distance_squared_to(pos)<(4.09+margin)*(4.09+margin):return true
	for j in range(23,land.SITES.size()):
		if pos.distance_squared_to(land.SITES[j])<pow(land.RADII[j]+margin,2):return true
	for point in closures:
		if pos.distance_squared_to(point)<(7.21+margin)*(7.21+margin):return true
	if pos.distance_squared_to(Vector2(river.BRIDGE.x,river.BRIDGE.z))<24.*24.:return true
	return false

func _room(p:Vector3,size:float)->bool:
	for t in stems:
		if t[0].distance_squared_to(p)<pow(2.28*(size+t[1]),2):return false
	var cell=Vector2i(floori(p.x/24.),floori(p.z/24.))
	for x in range(-1,2):
		for z in range(-1,2):
			for stand in w.trees.near.get(cell+Vector2i(x,z),[]):
				var clearance=size*1.64+stand[1]*(.93 if stand[2] else 1.91)
				if p.distance_squared_to(stand[0])<clearance*clearance:return false
	return true

func _galleries():
	for sign_x in [-1.,1.]:
		var j=491
		while j<2050:
			j+=rng.randi_range(21,45)
			if not _stretch(j):continue
			var rich=sin(.021*j+sign_x*.97)+.72*sin(.061*j+sign_x*.59)
			if rich<-.57 and rng.randf()>.23:continue
			if not _willow(j,sign_x,roll(.87,1.32)):continue
			if rich>.14 and rng.randf()<.73:
				var other=j+rng.randi_range(10,16)
				if _stretch(other):_willow(other,sign_x,roll(.54,.84))

func _stretch(j:int)->bool:
	var idx=j*8
	if spine[idx+7]>.42 or spine[idx+2]>147. or spine[idx+2]<1.6:return false
	for i in CLEAR_ROOST:
		if absi(i-j)<13:return false
	for plunge in river.PLUNGE:
		if river.station(j).distance_squared_to(plunge)<29.*29.:return false
	return true

func _clearance(p:Vector3)->Vector4:
	var center=Vector2(p.x,p.z)
	var delta=Vector2.ZERO
	var best=14.
	for j in range(1,walkway.size()):
		if walkway[j].distance_squared_to(center)>17.*17.:continue
		var foot=Geometry2D.get_closest_point_to_segment(center,walkway[j-1],walkway[j])
		var d=foot.distance_to(center)
		if d>=best:continue
		delta=foot-center
		best=d
	if best>12. or best<.01:return Vector4.ZERO
	var normal=delta.normalized()
	return Vector4(normal.x,normal.y,maxf(.64,best-4.49),1.)

func _willow(j:int,side:float,size:float)->bool:
	var i=j*8
	var toward=Vector3(spine[i+5],.0,-spine[i+4])*side
	for u in 5:
		var lane=(spine[i+3]+roll(.13,2.12))*side
		var p=_bank(j,lane)
		var field=land.stream_sample(p.x,p.z)
		if _reserve(p,field.z,1.52):continue
		if p.x> -1094. and p.x< -1074. and p.z>357. and p.z<406.:continue
		p.y=land.height(p.x,p.z)
		var high=p.y-field.y
		if high<.032 or high>1.41 or land.slope(p.x,p.z).y<.848:continue
		if _covered(p,.25) or not _room(p,size):continue
		var tree=MeshInstance3D.new()
		tree.mesh=trees[rng.randi()%trees.size()]
		tree.name="BankWillow"
		var angle=Basis.looking_at(toward.rotated(Vector3.UP,roll(-.51,.51)))
		var scale=Vector3(roll(.84,1.09),roll(.88,1.17),roll(.9,1.18))*size
		tree.transform=Transform3D(angle.scaled_local(scale),p)
		tree.extra_cull_margin=.67
		tree.visibility_range_end=279.
		tree.visibility_range_end_margin=7.
		root.add_child(tree)
		var cut=_clearance(p)
		tree.set_instance_shader_parameter("trail_plane",cut)
		stems.append([p,size,j,tree,cut])
		# Share the trunk footprint with the existing streaming collision grid
		# and with building previews. No other tree locations are regenerated.
		var collision=p+toward*.095
		var cell=Vector2i(floori(collision.x/24.),floori(collision.z/24.))
		if not w.trees.near.has(cell):w.trees.near[cell]=[]
		w.trees.near[cell].append([collision,.84*size,false])
		_litter(p,j,side,size)
		_whirl(j,side,size)
		return true
	return false


func _litter(p:Vector3,j:int,side:float,size:float):
	# Eddies deposit leaves along the downhill side of exposed roots.
	var low=land.slope(p.x,p.z)
	var bowl=Vector3(low.x,.0,low.z).normalized()
	var seam=Vector3(spine[j*8+4],0.,spine[j*8+5])
	for k in rng.randi_range(12,25):
		var q=p+bowl*roll(.33,.91)+seam*roll(-1.17,1.49)*size
		q+=Vector3(roll(-.69,.83),0.,roll(-.88,.63))
		if k%4==0:q+=seam*side*roll(1.27,2.23)
		var data=land.stream_sample(q.x,q.z)
		q.y=land.height(q.x,q.z)
		if q.y<data.y+.016 or _reserve(q,data.z,.72) or _covered(q,.047):continue
		_add(j,LITTER,q,roll(.67,1.44))

func _whirl(j:int,side:float,size:float):
	for k in rng.randi_range(9,18):
		var u=j+rng.randi_range(-4,4)
		var i=u*8
		var lane=(spine[i+3]+roll(-2.67,1.19)*size)*side
		var p=_bank(u,lane)
		var data=land.stream_sample(p.x,p.z)
		if _reserve(p,data.z,.34):continue
		if p.x> -1104. and p.x< -1065. and p.z>346. and p.z<417.:continue
		var energy=.5+spine[i+7]
		var air=Color(spine[i+4]*energy,spine[i+5]*energy,spine[i+6],lane)
		p.y=maxf(land.height(p.x,p.z),p.y)+roll(2.31,4.27)*size
		_add(j,DRIFT,p,roll(.67,1.28),air)

func _reeds():
	var length=spine.size()/8
	for j in range(15,mini(length-4,2144),3):
		var i=j*8
		var speed=spine[i+7]
		if speed>.65 or spine[i+2]<.19:continue
		var high=spine[i+2]>154.
		for side in [-1.,1.]:
			var richness=.51+.21*sin(j*.197+side*.69)+.27*sin(j*.041+side*2.3)
			if rng.randf()>richness+.18:continue
			var lane=(spine[i+3]+roll(-.441,3.65))*side
			var start=_bank(j,lane)
			var mode=rng.randf()
			var amount=roundi(roll(2.,7.)*(.55+richness)) if mode<.81 else rng.randi_range(8,14)
			if high:amount=ceili(amount*.59)
			for k in amount:
				var p=start+Vector3(roll(-1.412,1.34),0.,roll(-1.381,1.409))
				var info=land.stream_sample(p.x,p.z)
				if info.x< -1.64 or info.x>4.18:continue
				p.y=land.height(p.x,p.z)
				var h=p.y-info.y
				if h<-.244 or h>2.69:continue
				var kind=SEDGE
				if h<.198 and not high and speed<.34 and mode<.58:kind=RUSH
				elif h>.18 and h<1.82 and speed<.42 and not high:
					if mode>.872 and rng.randf()<.59:kind=HERB
					elif mode<.29 and rng.randf()<.61:kind=DOCK
				var size=roll(.45,1.17)*(.82+.32*richness)
				if high:size*=.72
				if h<-.09:size=maxf(size,.93)
				if _reserve(p,info.z,size*WIDTH[kind]) or _covered(p,.127):continue
				if land.slope(p.x,p.z).y<.772:continue
				_add(j,kind,p,size)

func _stones():
	rng.seed=85772
	for j in range(16,2120,4):
		for side in [1.,-1.]:
			var edge=.526+.24*cos(.092*j+side)+.27*sin(.28*j+side*1.76)
			if rng.randf()>edge:continue
			var i=j*8
			var p=_bank(j,side*(spine[i+3]+roll(-.67,1.21)))
			var info=land.stream_sample(p.x,p.z)
			p.y=land.height(p.x,p.z)
			if p.y<info.y-.19 or p.y>info.y+.52:continue
			var size=roll(.53,1.26)
			if _reserve(p,info.z,size*WIDTH[SHINGLE]) or _covered(p,.068):continue
			if land.slope(p.x,p.z).y<.71:continue
			_add(j,SHINGLE,p,size)

# Find the true waterline through the finer bed survey. On a steep bend this
# can differ from the nominal width by more than a metre.
func _fringe():
	rng.seed=1754628
	for side in [-1.,1.]:
		for j in range(31,2116,2):
			var i=j*8
			var speed=spine[i+7]
			if speed>.636:continue
			var bar=.33*sin(j*.053+side*2.06)+.22*sin(.236*j+.84)
			if rng.randf()>.69+bar:continue
			var sign_at=side*spine[i+3]
			var low=-1.64
			var high=1.94
			for k in 4:
				var middle=(low+high)*.5
				var m=_bank(j,sign_at+side*middle)
				if land.height(m.x,m.z)<m.y:low=middle
				else:high=middle
			var count=1 if bar<.21 else rng.randi_range(2,4)
			for k in count:
				var shingle=k==0 and rng.randf()<(speed*.7+.52)
				var distance=roll(-.314,.228) if shingle else roll(.064,.46)+float(k)*roll(.16,.78)
				var p=_bank(j,sign_at+side*(low+distance))
				p+=Vector3(spine[i+4],.0,spine[i+5])*roll(-.48,.47)
				p.y=land.height(p.x,p.z)
				var data=land.stream_sample(p.x,p.z)
				var depth=data.y-p.y
				if depth>.126 or depth<(-.419 if shingle else -1.182):continue
				var id=SHINGLE if shingle else SHORT
				var scale=roll(.317,.854) if shingle else roll(.62,1.37)
				if _reserve(p,data.z,scale*WIDTH[id]) or _covered(p,.07):continue
				if land.slope(p.x,p.z).y<.718:continue
				_add(j,id,p,scale)

func _add(j:int,id:int,p:Vector3,size:float,data=Color.WHITE):
	var b=Basis(Vector3.UP,roll(.0,TAU)).scaled_local(Vector3(size,size*roll(.82,1.17),size))
	var tile=Vector2i(j/STEP,id)
	if not patches.has(tile):patches[tile]=[]
	patches[tile].append([Transform3D(b,p),data])
	stands[id]+=1

func _flush():
	for key in patches:
		var instances=patches[key]
		var id=key.y
		var center=river.station(key.x*STEP+STEP/2)
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=id==DRIFT
		mm.mesh=species[id]
		mm.instance_count=instances.size()
		for j in instances.size():
			var tr=instances[j][0]
			tr.origin-=center
			mm.set_instance_transform(j,tr)
			if id==DRIFT:mm.set_instance_custom_data(j,instances[j][1])
		var cluster=MultiMeshInstance3D.new()
		cluster.multimesh=mm
		cluster.position=center
		cluster.extra_cull_margin=15. if id==DRIFT else .47
		cluster.visibility_range_end=78. if id>=LITTER else 116.
		cluster.visibility_range_end_margin=4.
		if id!=RUSH and id!=HERB:cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cluster.visible=not cheap or id not in [DRIFT,SHINGLE]
		root.add_child(cluster)
		bed.append([cluster,id])

var clearing=Vector4.INF

func _push(point:Vector3,drag:Vector3):
	bend.catalog[bend.SWARM].surface_get_material(0).set_shader_parameter("brush",Vector4(point.x,point.y,point.z,pressure))
	for i in 4:
		wind[i].set_shader_parameter("brush",Vector4(point.x,point.y,point.z,pressure))
		wind[i].set_shader_parameter("trailing",Vector2(drag.x,drag.z))

func _brush(dt:float):
	contact_time+=dt
	if contact_time<.039:return
	var elapsed=contact_time
	contact_time=.0
	var point=w.g.player.position
	var inside=not w.flight.active and land.sector.has_point(Vector2(point.x,point.z))
	if inside:inside=land.stream_sample(point.x,point.z).x<6.1
	if not inside:
		if last_touch.is_finite():
			pressure=.0
			last_touch=Vector3.INF
			_push(Vector3.ZERO,Vector3.ZERO)
		return
	var move=point.distance_to(last_touch)
	if move<.002 and pressure<.012 and trail.distance_squared_to(point)<.0004:return
	if move>3.:
		trail=point
		pressure=.0
	else:
		pressure=lerpf(pressure,clampf(move/elapsed*.21,.0,1.),1.-exp(-elapsed*8.))
		trail=trail.lerp(point,1.-exp(-elapsed*5.))
	last_touch=point
	_push(point,trail)

func step(dt:float):
	_brush(dt)
	stop_check-=dt
	if stop_check>.0:return
	stop_check=.38
	bend.catalog[bend.SWARM].surface_get_material(0).set_shader_parameter("daylight",smoothstep(6.28,8.27,w.hour)*(1.-smoothstep(16.97,18.79,w.hour)))
	if hidden:
		hidden=false
		root.visible=true
	if cheap!=w.g.fast:
		cheap=w.g.fast
		bend.apply_quality(cheap)
		for entry in bed:
			entry[0].visible=not cheap or entry[1] not in [DRIFT,SHINGLE]
	var house=w.get("wayhouse")
	var center=Vector4.ZERO
	if house and house.built:
		center=Vector4(house.origin.x,house.origin.z,cos(house.heading),sin(house.heading))
	if center!=clearing:
		clearing=center
		bend.clear_lodge(center)
		wind[2].set_shader_parameter("clearing",center)
		wind[3].set_shader_parameter("clearing",center)

func stop():
	root.visible=false
	last_touch=Vector3.INF
	pressure=.0
	contact_time=.28
	_push(Vector3.ZERO,Vector3.ZERO)
	hidden=true
	stop_check=.0
	clearing=Vector4.INF
