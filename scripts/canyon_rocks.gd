extends RefCounted
# Clusters are aligned to the local stream normal. The photographed meshes
# have different pivots; use bounding-box centres for placement and physics.
const ASSETS=["rock_face_01","rock_face_02","namaqualand_cliff_01","rock_moss_set_02","rock_07","rock_09","dead_tree_trunk_02","tree_stump_02","dry_branches_medium_01","fern_02","sedge"]
const RANGES=[254.,218.,638.,187.,52.,40.,114.,76.,35.,58.,78.]
var river
var root
var land
var rng=RandomNumberGenerator.new()
var library=[]
var chunks={}
var body=StaticBody3D.new()
var profile_id=0

func _init(whitehart):
	river=whitehart
	root=river.root
	land=river.land
	rng.seed=620415
	root.add_child(body)
	for id in ASSETS.size():
		var dir="res://assets/north/" if id>=9 else "res://assets/canyon/"
		var obj=load(dir+ASSETS[id]+".glb").instantiate()
		var part=obj.find_children("*","MeshInstance3D",true,false)[0]
		var tr=part.transform
		var ancestor=part.get_parent()
		while ancestor:
			tr=ancestor.transform*tr
			ancestor=ancestor.get_parent()
		var bounds=tr*part.get_aabb()
		tr.origin-=bounds.get_center()
		var points=PackedVector3Array()
		if id<4 or id in [6,7]:
			var sampled=part.mesh.create_convex_shape(true,true)
			if sampled:points=tr*sampled.points
		library.append({"mesh":part.mesh,"align":tr,"size":bounds.size,"points":points})
		obj.free()
	load_cores()
	for reach in range(22,1074,4):gravel_bar(reach)
	for reach in range(44,1060,27):deadfall(reach)
	for index in 2:outcrop(index)
	flush()

func load_cores():
	var stone=ShaderMaterial.new()
	stone.shader=preload("res://scripts/canyon_crag.gdshader")
	var maps={"grey":"rock_face_03_Diffuse","stratum":"cliff_side_Diffuse","grit":"rock_face_03_nor_gl","vein":"cliff_side_nor_gl","moss":"aerial_grass_rock_Diffuse"}
	for channel in maps:
		stone.set_shader_parameter(channel,load("res://assets/north/"+maps[channel]+".jpg"))
	stone.set_shader_parameter("basin",land.basin_tex)
	stone.set_shader_parameter("grid",Vector4(land.sector.position.x,land.sector.position.y,land.cells.x,land.cells.y))
	var file=FileAccess.open("res://assets/canyon/crags.land",FileAccess.READ)
	for j in 7:
		var count=file.get_32()
		var indices=file.get_32()
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=file.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_INDEX]=file.get_buffer(indices*4).to_int32_array()
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,stone)
		var hull=mesh.create_convex_shape(true,true)
		library.append({"mesh":mesh,"align":Transform3D.IDENTITY,"size":Vector3.ONE,"points":hull.points})
	file.close()

func core(p,rot,scale,solid=true):
	profile_id=(profile_id+1)%7
	part(ASSETS.size()+profile_id,p,rot,scale,solid)

func part(id,p,rot,stretch,solid=false):
	var source=library[id]
	var r=Basis.from_euler(rot)
	# Fill open scans on the rear and underside. The rough surface and the
	# load-bearing mass share a transform, with no one-sided collision shell.
	if id<3:
		var size=source.size*stretch
		var offset=Vector3(0,-.058*size.y,-.091*size.z)
		core(p+r*offset,rot,size*Vector3(1.01,1.02,1.08),solid)
		solid=false
	# Skip the uncut survey over the tunnel and the ferry landings only
	# after drawing every placement. This preserves the rest of the valley.
	if absf(p.x+1084.5)<15.4 and p.z>=318. and p.z<=365.3:return
	if absf(p.x+1084.2)<3.61 and p.z>=363. and p.z<400.65:return
	var tr=Transform3D(r.scaled_local(stretch),p)*source.align
	var block=109. if id<4 or id>=ASSETS.size() else 42.
	var cell=Vector3i(floori(p.x/block),floori(p.z/block),id)
	if not chunks.has(cell):chunks[cell]=[]
	chunks[cell].append(tr)
	if solid and source.points.size()>3:
		var hull=ConvexPolygonShape3D.new()
		hull.points=Transform3D(Basis.from_scale(stretch),Vector3.ZERO)*source.points
		var collision=CollisionShape3D.new()
		collision.shape=hull
		collision.transform=Transform3D(r,p)
		body.add_child(collision)

func flush():
	for cell in chunks:
		var id=cell.z
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=library[id].mesh
		mm.instance_count=chunks[cell].size()
		for j in mm.instance_count:mm.set_instance_transform(j,chunks[cell][j])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.visibility_range_end=477. if id>=ASSETS.size() else RANGES[id]
		inst.visibility_range_end_margin=4.
		if id>=4 and id!=6 and id<ASSETS.size():inst.cast_shadow=0
		root.add_child(inst)
	chunks.clear()

func roll(a,b):
	return rng.randf_range(a,b)

func basis_at(reach,sign_r,from_bank):
	var j=clampi(roundi(reach*1.999),0,int(river.spine.size()/8)-1)
	var mid=river.station(j)
	var side=Vector3(-river.spine[j*8+5],0.,river.spine[j*8+4])
	var p=mid+side*sign_r*(river.spine[j*8+3]+from_bank)
	p.y=land.height(p.x,p.z)
	return p

func clear(p,width=1.):
	if land.trail(p.x,p.z)<4.3+width:return false
	if land.stream_sample(p.x,p.z).z<1.7+width:return false
	if p.distance_squared_to(river.BRIDGE)<21.*21.:return false
	return true

func gravel_bar(reach):
	var side=1 if rng.randf()>.5 else -1
	var band=.48+.38*sin(.17*reach+.63)+.21*cos(.031*reach)
	if rng.randf()<.84*band:
		var start=basis_at(reach,side,roll(-1.85,1.53))
		var strength=river.spine[reach*16+7]
		for i in rng.randi_range(1,4):
			var pos=start+Vector3(roll(-2.1,2.1),0,roll(-2.48,2.48))
			var id=3 if rng.randf()<.16 else rng.randi_range(0,1)
			var frac=roll(.24,.77)*(.81+strength*.7)
			if id==0:frac*=.67
			if id==3:frac*=.59
			if i>0:frac*=.52
			if not clear(pos,library[id].size.x*frac*.6):continue
			var scale=Vector3(frac,frac*roll(.58,1.06),frac)
			var high=scale.y*library[id].size.y
			pos.y=land.height(pos.x,pos.z)+high*roll(-.24,.05)
			part(id,pos,Vector3(roll(-.28,.27),roll(-PI,PI),roll(-.38,.38)),scale,high>.6)
	if band<.28:
		var p=basis_at(reach,-side,roll(-.9,1.68))
		for i in rng.randi_range(5,17):
			var q=p+Vector3(roll(-1.8,1.8),0,roll(-1.3,1.3))
			if not clear(q,.25):continue
			q.y=land.height(q.x,q.z)
			var id=rng.randi_range(4,5)
			var size=roll(.62,1.7)*(1.42 if id==5 else 1.)
			q.y+=size*library[id].size.y*.13
			part(id,q,Vector3(roll(-.3,.3),roll(-PI,PI),roll(-.28,.28)),Vector3.ONE*size)
	for bank in [side,-side]:
		var p=basis_at(reach,bank,roll(.07,3.65))
		if p.y>145. or rng.randf()>.56:continue
		var leafy=land.stream_sample(p.x,p.z).x>1.85
		var amount=rng.randi_range(3,8) if leafy else rng.randi_range(9,24)
		for i in amount:
			var q=p+Vector3(roll(-1.71,1.71),0,roll(-1.72,1.72))
			if not clear(q,.047):continue
			q.y=land.height(q.x,q.z)
			var info=land.stream_sample(q.x,q.z)
			if q.y<info.y-.14 or land.slope(q.x,q.z).y<.78:continue
			var id=9 if leafy else 10
			var scale=roll(.39,1.27)
			q.y+=scale*library[id].size.y*.44-.028
			part(id,q,Vector3(roll(-.12,.12),roll(-PI,PI),0.),Vector3.ONE*scale)

func deadfall(reach):
	var sign_x=-1 if rng.randf()<.54 else 1
	var q=basis_at(reach,sign_x,roll(2.4,9.56))
	if not clear(q,2.66) or q.y>145. or land.slope(q.x,q.z).y<.91:return
	var id=7 if rng.randf()<.27 else 6
	var angle=roll(-PI,PI)
	var length=roll(.56,1.08)
	var a=Vector3.RIGHT.rotated(Vector3.UP,angle)*length*library[id].size.x*.38
	var x=land.height(q.x-a.x,q.z-a.z)
	var y=land.height(q.x+a.x,q.z+a.z)
	q.y=minf((x+y)*.5,q.y+.14)+length*library[id].size.y*.26
	part(id,q,Vector3(.04,angle,atan2(y-x,2.*a.length())),Vector3.ONE*length,id==6)
	for i in rng.randi_range(2,6):
		var t=q+Vector3(roll(-3.2,3.2),0,roll(-3.2,3.2))
		t.y=land.height(t.x,t.z)+.076
		part(8,t,Vector3(.01,roll(-PI,PI),.0),Vector3.ONE*roll(.49,1.29))

func outcrop(index):
	var center=river.PLUNGE[index]
	var crest=Vector3(-1461,135.8,148) if index==0 else Vector3(-1123,63.34,390)
	var direction=(center-crest)
	direction.y=0.
	direction=direction.normalized()
	var side=direction.cross(Vector3.UP)
	var yaw=atan2(direction.x,direction.z)
	for s in [-1,1]:
		# A broken retaining buttress flanks the spill, broadest at the base.
		for j in 5:
			var up=(j+.31)*.2
			var q=center.lerp(crest,up)+side*s*(11.46+1.74*sin(5.6*up))-direction*(4.4-1.8*up)
			var size=Vector3(10.2+3.*(1.-up),9.5,10.5)
			core(q,Vector3(.29*sin(j*7.7),yaw+.238*cos(j*15.),s*.223),size)
		for layer in 4:
			var up=(layer+.37)/4.
			var q=center.lerp(crest,up)-direction*roll(.39,3.4)+side*s*roll(8.53,11.44)
			var height=roll(1.68,2.24)
			part(2,q,Vector3(roll(-.32,.32),yaw+roll(-.54,.54),s*roll(-.13,.15)),Vector3(roll(1.1,1.72),height,roll(1.8,2.58)),true)
		for j in 10:
			var q=center+side*s*roll(10.,18.)+direction*roll(-9.,12.)
			var id=rng.randi_range(0,2)
			var size=roll(.79,2.41)
			if not clear(q,library[id].size.x*size*.59):continue
			q.y=land.height(q.x,q.z)+roll(-.23,.06)*size*library[id].size.y
			part(id,q,Vector3(roll(-.6,.38),yaw+roll(-1.4,1.4),roll(-.47,.47)),Vector3.ONE*size,true)
		for j in 5:
			var q=center+side*s*roll(3.7,9.2)+direction*roll(-1.4,5.3)
			q.y+=roll(-.93,.56)
			part(0,q,Vector3(roll(-.4,.3),yaw+roll(-.7,.8),roll(-.63,.63)),Vector3.ONE*roll(.46,1.39),true)
	# Fractures project through the sheet near its lip, splitting the flow.
	for j in 3:
		var k=.49 if j==0 else (.79 if j==1 else .99)
		var q=center.lerp(crest,k)+side*[-1.41,1.85,-.52][j]
		q-=direction*(.95 if j!=1 else 1.74)
		core(q-direction*4.58-Vector3.UP*1.77,Vector3(.22,yaw,.067),Vector3(5.6,6.31,10.74))
		part(1,q,Vector3(.39,yaw-.4,.62),Vector3(1.5,1.65,1.32),true)
	# Stabilize the exposed flank. No overhang may extend across the path.
	for bank in [-1,1]:
		for j in range(1,8):
			var offset=9.+j*2.1
			var q=center+side*bank*offset-direction*(4.+sin(j*7.7)*3.)
			if not clear(q,6.91):continue
			q.y=land.height(q.x,q.z)-1.48
			core(q,Vector3(.27,yaw+cos(offset)*.71,.37*sin(j*3.2)),Vector3(7.6+cos(offset)*3.,6.61+sin(offset)*2.,10.23))
