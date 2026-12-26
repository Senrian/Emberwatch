extends RefCounted

# Each unit sits on the outside of a projecting plinth. Its optical axis
# and barrel share a cradle; elevation accounts for the lower barrel.
const DROP=.256
const ZERO=.978
const SWING=1.434
const BEAM=43.
const DOWN=-1.011
const UP=.324
var w
var g
var k
var anchor=Node3D.new()
var axis=Node3D.new()
var head=Node3D.new()
var tube=Node3D.new()
var lens=ShaderMaterial.new()
var volume=ShaderMaterial.new()
var shaft=MeshInstance3D.new()
var flood=SpotLight3D.new()
var blink=Node3D.new()
var led
var patrol
var check
var dormant
var tag=0
var phase=.0
var target={}
var acquired=false
var assigned=false
var dwell=.0
var delay=.0
var interval=.0
var burst=.0
var remaining=0
var desired_yaw=.0
var desired_pitch=-.279
var limit=41.
var beam_check=.0
var last_length=BEAM
var at_night=.0
var focus=.0
var sleep=true

func _init(owner,id):
	w=owner.w
	g=w.g
	k=owner.works.k
	tag=id
	phase=id*1.97468+.267
	var site=owner.POSTS[id]
	anchor.name="Sweep_%02d"%id
	anchor.position=site[0]
	anchor.rotation.y=site[1]+PI
	owner.root.add_child(anchor)
	anchor.add_child(axis)
	axis.add_child(head)
	head.position.y=ZERO
	head.add_child(tube)
	patrol=k.uniform("73dbad",.13,.2,1.4)
	check=k.uniform("ffc267",.31,.24,1.9)
	dormant=k.uniform("362f24",.312,.53)
	led=_piece(head,Vector3(.0,-.237,.449),Vector3(.089,.039,.013),dormant)
	var pivots=[axis,head,tube]
	if owner.mechanisms.is_empty():
		_body()
		var coat=ShaderMaterial.new()
		coat.shader=preload("res://scripts/watchwall_metal.gdshader")
		coat.set_shader_parameter("weathering",k.mats.rust.albedo_texture)
		for parent in pivots:owner.mechanisms.append(_batch(parent,coat))
	for i in pivots.size():
		var n=MeshInstance3D.new()
		n.mesh=owner.mechanisms[i]
		n.visibility_range_end=113.
		pivots[i].add_child(n)
	_optics()
	_muzzle()
	axis.rotation.y=.472*sin(phase)
	head.rotation.x=desired_pitch
	flood.visible=false
	shaft.visible=false
	blink.visible=false

func _paint(col,alloy,rough):
	return k.uniform(col,alloy,rough)

func _piece(parent,p,size,mat,kind="box",rot=Vector3.ZERO):
	var item=k.part(parent,p,size,mat,kind,rot)
	item.visibility_range_end=112.
	return item

func _body():
	var black=_paint("303e40",.614,.418)
	var brass=_paint("b69153",.712,.37)
	var steel=_paint("849093",.67,.391)
	var paint=_paint("49625b",.473,.494)
	var rust=_paint("754938",.385,.592)
	_piece(axis,Vector3(0,.309,0),Vector3(.668,.108,.671),black,"round")
	_piece(axis,Vector3(0,.383,0),Vector3(.494,.059,.49),brass,"round")
	_piece(axis,Vector3(0,.472,0),Vector3(.576,.135,.577),paint,"round")
	for s in [-1.,1.]:
		_piece(axis,Vector3(.371*s,.719,0),Vector3(.119,.621,.225),paint,"box",Vector3(0,0,-.256*s))
		_piece(axis,Vector3(.422*s,.967,0),Vector3(.256,.162,.256),black,"round",Vector3(0,0,PI*.5))
		_piece(axis,Vector3(.501*s,.967,0),Vector3(.182,.053,.182),brass,"round",Vector3(0,0,PI*.5))
		_piece(axis,Vector3(.534*s,.967,0),Vector3(.093,.032,.093),steel,"pipe",Vector3(0,0,PI*.5))
		_piece(axis,Vector3(.342*s,.641,.113),Vector3(.092,.309,.041),rust,"box",Vector3(0,0,-.253*s))
		for j in 3:
			_piece(axis,Vector3((.304+j*.032)*s,.534+j*.118,.145),Vector3(.022,.034,.022),brass,"pipe",Vector3(PI*.5,0,0))
		_piece(head,Vector3(.311*s,.0,.0),Vector3(.139,.199,.139),steel,"round",Vector3(.0,.0,PI*.5))
		_piece(head,Vector3(.211*s,-.091,.026),Vector3(.081,.197,.473),paint)
		_piece(head,Vector3(.232*s,-.1,.085),Vector3(.068,.089,.203),brass)
	_piece(head,Vector3(0,-.152,.153),Vector3(.411,.164,.525),black)
	_piece(head,Vector3(0,-DROP,.127),Vector3(.315,.189,.517),paint)
	_piece(head,Vector3(.0,-.241,.396),Vector3(.25,.209,.066),black)
	_piece(head,Vector3(.0,-.238,.429),Vector3(.169,.116,.029),steel)
	_piece(head,Vector3(.232,-.236,.227),Vector3(.211,.264,.246),rust)
	_piece(head,Vector3(.232,-.112,.227),Vector3(.232,.042,.269),black)
	for i in 5:
		_piece(head,Vector3(.341,-.158-i*.042,.221),Vector3(.017,.017,.137),steel)
		_piece(head,Vector3(-.152,-.267,.283-i*.058),Vector3(.036,.123,.019),black)
	_piece(head,Vector3(-.167,-.187,.085),Vector3(.08,.093,.252),steel)
	for s in [-1.,1.]:
		_piece(head,Vector3(.138*s,-.246,-.118),Vector3(.054,.054,.064),brass,"pipe")
		_piece(head,Vector3(.269*s,.103,-.143),Vector3(.029,.219,.072),black)
	_piece(tube,Vector3(0,-DROP,-.451),Vector3(.143,.734,.143),black,"round",Vector3(PI*.5,0,0))
	for j in 8:
		var at=Vector3(0,-DROP,-.157-j*.043)
		_piece(tube,at,Vector3(.193,.022,.191),steel if j%4 else brass,"round",Vector3(PI*.5,0,0))
	_piece(tube,Vector3(0,-DROP,-.788),Vector3(.172,.211,.172),black,"round",Vector3(PI*.5,0,0))
	_piece(tube,Vector3(0,-DROP,-.836),Vector3(.193,.045,.193),brass,"round",Vector3(PI*.5,0,0))
	_piece(tube,Vector3(0,-DROP,-.897),Vector3(.116,.032,.116),steel,"round",Vector3(PI*.5,0,0))
	_piece(tube,Vector3(0,-DROP,-.916),Vector3(.087,.009,.087),k.uniform("141412"),"round",Vector3(PI*.5,0,0))
	for s in [-1.,1.]:
		for j in 4:
			_piece(tube,Vector3(.076*s,-DROP,-.516-j*.043),Vector3(.027,.058,.023),paint)

# Bake the mount, head and recoiling assembly individually, once per town.
# The other five posts share these rigid resources, not individual fasteners.
func _batch(parent,coat):
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(coat)
	var offset=0
	for obj in parent.get_children():
		if not obj is MeshInstance3D or obj==led:continue
		var t=obj.transform
		var size=t.basis.get_scale()
		var normal=t.basis.inverse().transposed()
		var material=obj.material_override
		var color=material.albedo_color
		color.a=(roundi(material.metallic*15.)*16+roundi(material.roughness*15.))/255.
		var a=obj.mesh.surface_get_arrays(0)
		var v=a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var n=a[Mesh.ARRAY_NORMAL][i]
			var q=v[i]*size
			var uv=Vector2(q.x,q.z) if absf(n.y)>.6 else (Vector2(q.x,q.y) if absf(n.z)>.6 else Vector2(q.y,q.z))
			tool.set_normal((normal*n).normalized())
			tool.set_color(color)
			tool.set_uv(a[Mesh.ARRAY_TEX_UV][i])
			tool.set_uv2(uv*1.14+Vector2(.523,.196))
			tool.add_vertex(t*v[i])
		for id in a[Mesh.ARRAY_INDEX]:tool.add_index(offset+id)
		offset+=v.size()
		obj.free()
	return tool.commit()

func _optics():
	k.model("@portable_searchlight",Vector3(0,.193,0),PI,Vector3.ONE*3.874,113.,head)
	lens.shader=preload("res://scripts/watchwall_lens.gdshader")
	var reflector=_piece(head,Vector3(0,.193,-.461),Vector3(.49,.017,.49),lens,"round",Vector3(PI*.5,0,0))
	reflector.cast_shadow=0
	flood.position=Vector3(0,.193,-.488)
	flood.spot_angle=11.772
	flood.spot_angle_attenuation=.883
	flood.spot_attenuation=.716
	flood.spot_range=BEAM
	flood.light_color=Color("e3eeff")
	flood.light_energy=4.53
	flood.light_specular=.517
	flood.distance_fade_enabled=true
	flood.distance_fade_begin=78.
	flood.distance_fade_length=24.
	flood.shadow_enabled=false
	head.add_child(flood)
	var box=BoxMesh.new()
	box.size=Vector3(19.,19.,BEAM)
	shaft.mesh=box
	shaft.position=flood.position+Vector3.FORWARD*(BEAM*.5)
	shaft.cast_shadow=0
	shaft.visibility_range_end=116.
	shaft.ignore_occlusion_culling=true
	volume.shader=preload("res://scripts/watchwall_beam.gdshader")
	volume.set_shader_parameter("economy",g.fast)
	volume.set_shader_parameter("reach",BEAM)
	shaft.material_override=volume
	head.add_child(shaft)

func _muzzle():
	blink.position=Vector3(0,-DROP,-.926)
	tube.add_child(blink)
	var quad=QuadMesh.new()
	quad.size=Vector2(.298,.632)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/wayhouse_flash.gdshader")
	for i in 3:
		var plume=MeshInstance3D.new()
		plume.mesh=quad
		plume.material_override=mat
		plume.position.z=-.304
		plume.basis=Basis(Vector3.FORWARD,i*PI/3.)*Basis(Vector3.RIGHT,PI*.5)
		plume.cast_shadow=0
		blink.add_child(plume)
	var flame=OmniLight3D.new()
	flame.light_color=Color("ffd09b")
	flame.light_energy=2.775
	flame.omni_range=3.514
	blink.add_child(flame)


func _aim(rec)->Vector3:
	var z=rec.z
	if rec.beast:return z.get("body_pos",z.pos+Vector3.UP*.777)
	return z.pos+Vector3.UP*z.height*.691

func _valid(rec)->bool:
	if rec.is_empty() or rec.z.hp<=0. or rec.z.get("dead",false) or rec.z.get("spirit",false) or rec.z.get("raid",false):return false
	if rec.beast:return rec.z.mutant and rec.z.state in ["coil","pounce","hunt","maul","signal","recover"]
	return rec.z.get("alert",false)

func _angles(to:Vector3)->Vector2:
	var v=anchor.to_local(to)-Vector3.UP*ZERO
	var flat=Vector2(v.x,v.z).length()
	return Vector2(atan2(-v.x,-v.z),atan2(v.y,flat)+asin(clampf(DROP/maxf(v.length(),.01),-.99,.99)))

func _within(to:Vector3)->bool:
	var d=to.distance_squared_to(head.global_position)
	if d>limit*limit or d<2.59*2.59:return false
	var look=_angles(to)
	return absf(look.x)<=SWING and look.y>=DOWN and look.y<=UP

func _line(origin:Vector3,to:Vector3)->bool:
	var travel=to-origin
	var length=travel.length()
	if length<1.15:return false
	if not g.ray(origin,travel/length,length-.181).is_empty():return false
	# Players are layer 2, and actors don't own physics bodies. Explicitly
	# exclude them from the swept barrel path as well as querying world geometry.
	var feet=g.player.global_position+Vector3.UP*.127
	var seg=Geometry3D.get_closest_points_between_segments(origin,to,feet,feet+Vector3.UP*1.649)
	if seg[0].distance_squared_to(seg[1])<.513*.513:return false
	for z in w.wildlife.targets:
		if z.dead or z.mutant:continue
		var body=z.get("body_pos",z.pos+Vector3.UP*.86)
		if Geometry3D.get_closest_point_to_segment(body,origin,to).distance_squared_to(body)<1.227:return false
	return true

func acquire(list):
	limit=37.+2.04*clampi(int(w.outpost.tier),0,3)
	if w.road and w.road.bonus(0):limit+=6.
	var best=INF
	var next={}
	for candidate in list:
		if not _valid(candidate):continue
		var aim=_aim(candidate)
		if not _within(aim):continue
		var rank=aim.distance_squared_to(head.global_position)*.79+aim.distance_squared_to(g.player.global_position)*.21+683.*candidate.taken
		if not target.is_empty() and is_same(candidate.z,target.z):rank*=.63
		if rank>=best or not _line(head.global_position,aim):continue
		best=rank
		next=candidate
	var switched=next.is_empty() or target.is_empty() or not is_same(next.z,target.z)
	target=next
	assigned=not next.is_empty()
	if assigned:
		target.taken+=1
		if switched:
			dwell=.0
			remaining=3
	else:dwell=.0

func _cruise(clock):
	var sweep=sin(clock*.203+phase)
	desired_yaw=1.024*sweep+.091*sin(clock*.536+phase*1.47)
	var range_m=18.4+6.7*cos(clock*.326+phase)
	var to=anchor.global_position+Vector3.FORWARD.rotated(Vector3.UP,anchor.rotation.y+desired_yaw)*range_m
	to.y=w.height(to.x,to.z)+.354
	desired_pitch=clampf(atan2(to.y-head.global_position.y,range_m),-.614,-.121)

func _shine(dt,dark,haze,distance,locked):
	var strength=maxf(dark,1. if locked else .0)*(1.-smoothstep(88.,126.,distance))
	at_night=move_toward(at_night,strength,dt*5.8)
	focus=move_toward(focus,1. if locked else 0.,dt*3.3)
	lens.set_shader_parameter("strength",at_night)
	lens.set_shader_parameter("alarm",focus)
	shaft.visible=at_night>.036
	flood.visible=shaft.visible
	if not shaft.visible:return
	beam_check-=dt
	if beam_check<=0.:
		beam_check=.063 if locked else .127
		var from=flood.global_position
		var ray=g.ray(from,-flood.global_basis.z,BEAM)
		last_length=BEAM if ray.is_empty() else minf(BEAM,from.distance_to(ray.position)+.092)
		volume.set_shader_parameter("reach",last_length)
		flood.spot_range=clampf(last_length+7.719,1.,BEAM)
	flood.light_energy=at_night*(8.122+.838*focus)
	flood.light_color=Color("d9eaff").lerp(Color("ffdfb5"),focus)
	volume.set_shader_parameter("strength",at_night)
	volume.set_shader_parameter("haze",haze)

func _fire()->bool:
	var rec=target
	if not _valid(rec):return false
	var system=w.wildlife if rec.beast else g.swarm
	if rec.z not in (system.targets if rec.beast else system.live):return false
	var point=_aim(rec)
	var muzzle=blink.global_position
	if not _within(point):return false
	var dir=(point-muzzle).normalized()
	if -head.global_basis.z.dot(dir)<.99936:return false
	if not _line(muzzle,point) or not _line(head.global_position,point):return false
	var damage=33.+clampi(int(w.outpost.tier),0,3)*3.
	system.hit(rec.z,damage,false,true)
	if rec.z.hp<=0.:w.outpost.kills[1]+=1
	g.tracer(muzzle,point,"ffc17e")
	g.sound("quiet",-17.,1.082,muzzle)
	blink.visible=true
	blink.scale=Vector3.ONE
	burst=.127
	remaining-=1
	if remaining<=0:
		remaining=3
		delay=.807 if w.outpost.built[1] else 1.049
	else:delay=.23 if w.outpost.built[1] else .312
	return true

func stop():
	sleep=true
	flood.visible=false
	shaft.visible=false
	blink.visible=false
	tube.position.z=.0
	at_night=.0
	dwell=.0
	burst=.0
	last_length=BEAM
	target={}
	assigned=false
	acquired=false
	led.material_override=dormant
	lens.set_shader_parameter("strength",.0)

func step(dt,clock,dark,haze,distance)->bool:
	if sleep:
		sleep=false
		interval=.0
		delay=.179
		beam_check=.0
	if burst>0.:
		burst=maxf(.0,burst-dt)
		tube.position.z=burst*.57
		blink.visible=burst>.069
		blink.scale=Vector3.ONE*maxf(.015,burst/.127)
	delay=maxf(0.,delay-dt)
	interval-=dt
	acquired=assigned and _valid(target) and not w.in_battle() and not g.cheats[4]
	if acquired:
		var aim=_angles(_aim(target))
		desired_yaw=clampf(aim.x,-SWING,SWING)
		desired_pitch=clampf(aim.y,DOWN,UP)
		interval=.0
	elif interval<=0.:
		interval=.134
		_cruise(clock)
	if acquired:
		axis.rotation.y=move_toward(axis.rotation.y,desired_yaw,dt*1.933)
		head.rotation.x=move_toward(head.rotation.x,desired_pitch,dt*1.617)
	else:
		axis.rotation.y=lerpf(axis.rotation.y,desired_yaw,1.-exp(-3.29*dt))
		head.rotation.x=lerpf(head.rotation.x,desired_pitch,1.-exp(-2.87*dt))
	var indicator=check if acquired else patrol
	if led.material_override!=indicator:led.material_override=indicator
	_shine(dt,dark,haze,distance,acquired)
	if not acquired:return false
	if absf(axis.rotation.y-desired_yaw)>.019 or absf(head.rotation.x-desired_pitch)>.022:
		dwell=.0
		return false
	dwell+=dt
	if delay>0. or dwell<.186:return false
	return _fire()
