extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Streaming and walkable geometry for the tidal basin and oyster village.
# Collision is independent of the scenery stream. Even a restore on the
# fourth flight or the far finger pontoon starts on the correct surface.
const W=preload("res://scripts/east29_traffic_piers.gd")
const SECTIONS=["res://assets/east29_traffic/harbour.res","res://assets/east29_traffic/portgear.res"]
const O=Vector3.ZERO
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ANGLE=PI*.5
var pending={}
var books={}
var surfaces
var id=0
var group
var body
var lit=[]
var built=false
var gear=false
var last_wet=-1.
var last_night=-1.
var optic
var crane
var bucket
var cord
var flotilla=[]
var lantern
var tower

func _load(request):
	for path in SECTIONS:
		if books.has(path):continue
		if pending.has(path):
			var status=ResourceLoader.load_threaded_get_status(path)
			if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
			pending.erase(path)
			if status==ResourceLoader.THREAD_LOAD_LOADED:books[path]=StreamJobs.take(path)
		elif ResourceLoader.has_cached(path):books[path]=load(path)
		elif request and StreamJobs.request(path)==OK:pending[path]=true

func _coat(b):
	if surfaces:return
	var repo=b.world.places.k.mats
	surfaces=ShaderMaterial.new()
	surfaces.shader=preload("res://scripts/east29_traffic_seawall.gdshader")
	surfaces.set_shader_parameter("boards",repo.wood.albedo_texture)
	surfaces.set_shader_parameter("wall",repo.wall.albedo_texture)
	surfaces.set_shader_parameter("street",repo.walk.albedo_texture)
	surfaces.set_shader_parameter("oxide",repo.rust.albedo_texture)
	surfaces.set_shader_parameter("stone_normal",repo.walk.normal_texture)

func _lights(b):
	var wet=b.cutter.last_wet
	var night=b.cutter.last_night
	if absf(wet-last_wet)>.007:
		surfaces.set_shader_parameter("wet",wet)
		last_wet=wet
	if absf(night-last_night)>.003:
		surfaces.set_shader_parameter("dark",night)
		last_night=night
		for pair in lit:
			pair[0].visible=night>.064
			pair[0].light_energy=night*pair[1]

func _lamp(node,p,radius,strength,color="ffdb96"):
	var light=OmniLight3D.new()
	node.add_child(light)
	light.position=p
	light.light_color=Color(color)
	light.omni_range=radius
	light.distance_fade_enabled=true
	light.distance_fade_begin=38.
	light.distance_fade_length=14.
	light.shadow_enabled=false
	lit.append([light,strength])
	last_night=-1.
	return light

func _collision(c,size,pitch=.0):
	var shape=BoxShape3D.new()
	shape.size=size
	var target=CollisionShape3D.new()
	target.shape=shape
	target.transform=Transform3D(Basis(X,pitch),c)
	body.add_child(target)

func _ramp(p,q,railed):
	var delta=q-p
	var center=(p+q)*.5
	var pitch=-atan2(delta.y,delta.z)
	var rot=Basis(X,pitch)
	# End faces sit just below the next finished floor, avoiding a stair
	# lip when climbing with a capsule and a gentle camera when descending.
	_collision(center-rot.y*.136,Vector3(4.246,.272,delta.length()+.014),pitch)
	if railed:
		for s in [-1.,1.]:
			_collision(center+UP*.553+X*1.99*s,Vector3(.123,1.154,delta.length()+.016),pitch)

func _physics(b,port):
	id=port
	group=Node3D.new()
	group.position=W.BASE[id]
	group.name=W.NAMES[id]+"港区"
	body=StaticBody3D.new()
	body.collision_layer=1
	body.collision_mask=0
	group.add_child(body)
	var width=12.*(W.DRY[id]*2+1)
	_collision(Vector3(.0,-6.7,5.),Vector3(width,13.4,10.))
	for s in [-1.,1.]:
		var span=width*.5-2.
		_collision(Vector3((2.+.5*span)*s,.553,9.254),Vector3(span,1.113,.185))
	_collision(W.SIGN+UP*1.314,Vector3(2.826,2.641,.174))
	_collision(W.MAST[id]+UP*5.1,Vector3(2.261,10.2,2.261))
	if id==231:_collision(W.CRANE+UP*1.566,Vector3(1.794,3.133,1.794))
	else:
		for x in [-31.,-25.,34.]:
			_collision(Vector3(x,.703,W.CRANE.z),Vector3(4.043,1.406,2.534))
	for j in W.FLIGHTS:
		var p=W.landing(j,id)
		var q=p+Vector3(.0,-W.fall(id),W.LENGTH)
		_ramp(p,q,true)
		if j<W.FLIGHTS-1:_ramp(q,W.landing(j+1,id),true)
	var floor_y=W.local_floor(id)
	_ramp(Vector3(.0,floor_y,W.START),Vector3(.0,floor_y,W.LANDING),false)
	for s in [-1.,1.]:
		for j in 11:
			if s<0 and j==4:continue
			var post=Vector3(2.021*s,floor_y+.532,W.START+.5*W.PART*j)
			_collision(post,Vector3(.33,1.07,.33))
	_collision(Vector3(-9.323,floor_y-.162,W.WORKSIDE),Vector3(14.861,.324,4.271))
	var shop=Vector3(W.HOUSE_X,floor_y,W.HOUSE_Z)
	_collision(shop-UP*.192,Vector3(12.,.384,15.384))
	_collision(shop-X*1.785+UP*1.44,Vector3(5.288,2.88,6.846))
	_collision(shop-X*5.806+UP*.496,Vector3(.164,1.022,15.267))
	for s in [-1.,1.]:
		_collision(shop+Z*7.509*s+UP*.496,Vector3(11.764,1.022,.164))
		_collision(shop+X*5.806+Z*5.37*s+UP*.496,Vector3(.15,1.022,4.378))
	b.world.root.add_child(group)

func _base(parent,p,yaw=.0):
	var n=Node3D.new()
	n.transform=Transform3D(Basis(UP,yaw),p)
	parent.add_child(n)
	return n

func _source(key):
	if books[SECTIONS[0]].has_meta(key):return books[SECTIONS[0]].get_meta(key)
	return books[SECTIONS[1]].get_meta(key)

func _finish(view,key,r,cast):
	view.name=key
	view.visibility_range_end=r
	view.visibility_range_end_margin=minf(r*.08,16.)
	view.cast_shadow=1 if cast else 0
	view.material_override=surfaces
	view.set_instance_shader_parameter("phase",fmod(absf(view.position.x)*.761+float(id)*2.341,4.67))

func _unit(parent,key,p,r,angle=.0,cast=true):
	var part=MeshInstance3D.new()
	part.mesh=_source(key)
	part.transform=Transform3D(Basis(UP,angle),p)
	_finish(part,key,r,cast)
	parent.add_child(part)
	return part

func _row(key,points,r,cast=false):
	if points.is_empty():return
	var bulk=MultiMesh.new()
	bulk.transform_format=MultiMesh.TRANSFORM_3D
	bulk.mesh=_source(key)
	bulk.instance_count=points.size()
	for j in points.size():
		var pose=points[j]
		if pose is Vector3:pose=Transform3D(Basis.IDENTITY,pose)
		bulk.set_instance_transform(j,pose)
	var view=MultiMeshInstance3D.new()
	view.multimesh=bulk
	_finish(view,key,r,cast)
	group.add_child(view)

func _upper(b):
	var rows=[]
	var rails=[]
	var fittings=[]
	for j in range(-W.DRY[id],W.DRY[id]+1):
		var p=X*12.*j
		rows.append(p)
		if j==0:continue
		rails.append(p)
		if j%2!=0:
			fittings.append(p)
			_collision(p+Vector3(4.93,.523,8.391),Vector3(.78,1.05,.44))
	_row("wall",rows,713.)
	_row("fence",rails,315.,true)
	_row("hardstand",fittings,175.,true)
	_row("fender",rails,187.)
	_unit(group,"head_%d"%id,O,224.)
	var panel=_unit(group,"panel_%d"%id,W.SIGN,225.)
	for s in [-1.,1.]:
		var angle=UP*(PI if s<.0 else .0)
		var font=b.world.places.k.font
		b.cutter.title(panel,W.NOTICE[id],font,Vector3(.0,2.2,.107*s),angle,.223,"fff1cd")
		b.cutter.title(panel,"下 海 栈 桥     ↓     登 船 处",font,Vector3(.0,1.829,.108*s),angle,.137,"263d42")
	_lamp(group,W.SIGN+UP*2.26-Z*.631,6.38,2.31)
	tower=_unit(group,"column",W.MAST[id],785.)
	optic=_unit(tower,"optic",UP*11.46,788.,.0,false)
	lantern=_lamp(optic,Z*.369,11.5,4.5,"ffdb9b")
	lantern.distance_fade_begin=136.

func _bridge(b):
	for j in W.FLIGHTS:
		var anchor=W.landing(j,id)
		_unit(group,"steps_%d"%id,anchor,376.)
		if j<W.FLIGHTS-1:
			var rest=anchor+Vector3(.0,-W.fall(id),W.LENGTH+W.FLAT*.5)
			_unit(group,"landing",rest,386.)
			if j==1:_lamp(group,rest+UP*.92-X*1.913,7.989,2.1)
	var y=W.local_floor(id)
	var decks=[]
	for j in 5:decks.append(Vector3(.0,y,W.START+(j+.5)*W.PART))
	var span=absf(W.HOUSE_X)-6.-2.18
	for j in 2:
		var c=Vector3(-2.18-span*(.25+j*.5),y,W.WORKSIDE)
		var orientation=Basis(UP,ANGLE)
		orientation.z*=span/(W.PART*2.)
		decks.append(Transform3D(orientation,c))
	_row("deck",decks,417.,true)
	var piles=[]
	var lamps=[]
	for s in [-1.,1.]:
		for j in 11:
			if s<0 and j==4:continue
			var p=Vector3(s*2.021,y,W.START+.5*W.PART*j)
			piles.append(Transform3D(Basis(UP,PI if s<.0 else .0),p))
			if j==0 or j==10 or j==5 or j==2 and s<.0 or j==8 and s<.0:
				lamps.append(p)
				if (j==0 and s<.0) or (j==5 and s>.0) or (j==8 and s<.0):
					_lamp(group,p+UP*2.517,10.14,2.926)
	_row("pile",piles,352.)
	_row("light",lamps,358.)
	var house=_base(group,Vector3(W.HOUSE_X,y,W.HOUSE_Z),ANGLE)
	_unit(house,"workdeck",O,435.)
	_unit(house,"office" if id==231 else "shelter",O,483.)
	_unit(house,"pots",Vector3(-5.231,.0,.795),113.,-.2)
	_unit(house,"pots",Vector3(5.344,.0,-2.461),119.,1.941)
	b.cutter.title(house,W.COUNTER[id],b.world.places.k.font,Vector3(.0,2.621,.954),O,.28,"fff3d7")
	_lamp(house,Vector3(.0,2.733,1.442),8.66,3.13,"ffdc9e" if id==232 else "e8f2f5")

func _business():
	if id==231:
		crane=_base(group,W.CRANE)
		_unit(crane,"derrick",O,132.)
		var lod=_unit(crane,"derrick_low",O,611.,.0,false)
		lod.visibility_range_begin=132.
		lod.visibility_range_begin_margin=10.56
		bucket=_unit(crane,"bucket",O,327.,.0,false)
		cord=_unit(crane,"falls",O,327.,.0,false)
	else:
		for x in [-31.,-25.,34.]:
			var p=Vector3(x,.0,W.CRANE.z)
			_unit(group,"awning",p,239.,PI)
			_unit(group,"pots",p+X*2.314+Z*.66,94.,ANGLE)
		for p in W.PENS:
			var base=_base(group,p-W.BASE[id])
			flotilla.append(base)
			_unit(base,"lines",O,82.,.0,false)
			var lod=_unit(base,"lines_low",O,279.,.0,false)
			lod.visibility_range_begin=82.
			lod.visibility_range_begin_margin=6.56

func _move(b):
	var t=b._clock
	optic.rotation.y=t*.813
	if crane:
		var wave=.5+.5*cos(t*.274)
		var height=5.28-9.61*smoothstep(.613,.986,wave)
		crane.rotation.y=.739*sin(t*.137)
		bucket.position=Vector3(.0,height,7.444)
		cord.position=bucket.position
		cord.scale.y=8.749-height
	if id!=232:return
	for j in flotilla.size():
		var boat=flotilla[j]
		var swell=b._wave_at(W.PENS[j])
		boat.position.y=-8.-W.BASE[id].y+swell
		boat.rotation.z=.0091*cos(t*1.672+j*2.946)
		boat.rotation.x=.013*sin(t*.756+j*.972)

func _leave():
	if group:group.queue_free()
	group=null
	body=null
	flotilla.clear()
	lit.clear()
	optic=null
	crane=null
	lantern=null
	bucket=null
	cord=null
	tower=null
	id=0
	built=false
	gear=false

func step(b,_dt):
	var at=b.pos if b.active else b.g.player.position
	if at.x<9980. and id==0 and pending.is_empty():return
	var reach=INF
	var focus=0
	for n in W.SITES:
		var d=W.BASE[n].distance_squared_to(at)
		if d<reach:
			focus=n
			reach=d
	if id and (id!=focus or reach>817.*817.):_leave()
	if not pending.is_empty() or books.size()<2:_load(reach<1081.*1081.)
	if not id:
		if reach>748.*748.:return
		_physics(b,focus)
	if books.size()<2 or not b.world.get("places"):return
	if not built:
		_coat(b)
		_upper(b)
		_bridge(b)
		built=true
	elif not gear:
		_business()
		gear=true
	_lights(b)
	_move(b)
