extends RefCounted
# The wheelhouse depth display and collision look-ahead use the same
# forward samples. All depths come from the live terrain, including patches
# applied after the offline navigation survey.
const SAMPLES=33
const PITCH=2.5
const RANGE=PITCH*(SAMPLES-1)
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const PASSES=[19.,32.,47.]
var cadence=.0
var course_wait=.0
var proximity=INF
var profile=PackedFloat32Array()
var echo=Vector2(-1.,.0)
var panel
var label
var mark
var previous=-1
var corrected=0
var maximum=19.
var depth_text=""

func _init():
	profile.resize(SAMPLES)
	profile.fill(24.)

func clear():
	cadence=.0
	course_wait=.0
	proximity=INF
	echo=Vector2(-1.,.0)
	previous=-1
	maximum=19.
	if panel:panel.visible=false
	if label:label.visible=false

func _instrument(b):
	var mount=b.fleet[b.port]
	if not panel:
		var material=ShaderMaterial.new()
		material.shader=preload("res://scripts/east29_traffic_echo.gdshader")
		panel=MeshInstance3D.new()
		panel.mesh=QuadMesh.new()
		panel.mesh.size=Vector2(.553,.288)
		panel.material_override=material
		panel.cast_shadow=0
		mount.add_child(panel)
		var p=Vector3(-.331,1.692,-1.236)
		panel.position=p
		panel.rotation.x=-.2553
		label=Label3D.new()
		if b.world.places and b.world.places.k:label.font=b.world.places.k.font
		label.pixel_size=.00058
		label.font_size=72
		label.outline_size=2
		label.modulate=Color("c8f5e8")
		label.double_sided=false
		label.cast_shadow=0
		label.position=p+Vector3(-.159,.104,-.019)
		label.rotation.x=-.2553
		mount.add_child(label)
	elif panel.get_parent()!=mount:
		panel.reparent(mount,false)
		label.reparent(mount,false)
	panel.visible=true
	label.visible=true
	var readout="%.1f m"%profile[0]
	if readout!=depth_text:
		depth_text=readout
		label.text=readout
	mark=panel.material_override
	mark.set_shader_parameter("depths",profile)
	mark.set_shader_parameter("school",echo)
	mark.set_shader_parameter("alert",clampf(1.-proximity/46.,.0,1.))

func _ray(b,from,dir,r):
	if r<1.:return INF
	var hit=b.g.ray(from+UP*1.172,dir,r)
	if not hit or not hit.has("position") or hit.get("normal",Vector3.ZERO).y>.78:return INF
	return b._gap(from,hit.position)

func _leg_clear(b,p,q):
	var r=p.distance_to(q)
	if r<.55:return true
	var f=(q-p)/r
	var side=Vector3(-f.z,.0,f.x)
	for offset in [-2.19,.0,2.19]:
		var from=p+side*offset
		if _ray(b,from,f,r)<r:return false
		var n=ceili(r/3.3)
		for j in n+1:
			var at=from.lerp(q+side*offset,j/float(n))
			if b._depth(at)<3.7 or not b.hydro.clear_of_piers(at):return false
	return true

func _around(b,f,gap,range_ahead):
	if b._routes.is_empty() or range_ahead<gap+24. or gap<24.:return false
	var starboard=Vector3(-f.z,.0,f.x)
	var before=b.pos+f*(gap-11.)
	var after=b.pos+f*(gap+19.)
	var end=b.pos+f*minf(range_ahead,gap+57.)
	for width in PASSES:
		for sign0 in [1.,-1.]:
			var offset=starboard*width*sign0
			if not _leg_clear(b,b.pos,before+offset):continue
			if not _leg_clear(b,before+offset,after+offset):continue
			if not _leg_clear(b,after+offset,end):continue
			if range_ahead>gap+74.:b._routes.push_front(end)
			b._routes.push_front(after+offset)
			b._routes.push_front(before+offset)
			corrected+=1
			b._warning_hint("前方有障碍    /    已改道避让")
			return true
	return false

func _check(b):
	proximity=INF
	maximum=19.
	var f=b._forward(b.yaw)
	for i in SAMPLES:
		var point=b.pos+f*PITCH*i
		profile[i]=maxf(.0,b._depth(point))
		if i>=2 and (profile[i]<2.42 or not b.hydro.clear_of_piers(point)):proximity=minf(proximity,PITCH*i)
	echo=Vector2(-1.,.0)
	var shoal=b.fishery.nearest(b)
	if shoal>=0:
		var delta=b.Nets.GROUND[shoal][1]-b.pos
		var along=delta.dot(f)
		if along>=-11. and along<=RANGE+8. and absf(delta.cross(f).y)<29.:
			echo.x=clampf(along/RANGE,.021,.976)
			echo.y=clampf((7.4+2.79*sin(.477*b._clock+shoal))/36.,.083,.38)
	if not b._assisted() or b._routes.is_empty():
		if b.speed>3. and proximity<maxf(18.,b.speed*2.516):b._warning_hint("前方水浅或有障碍    /    按 S 制动或转向")
		return
	if course_wait>.0:return
	var to=b._routes.front()-b.pos
	var span=to.length()
	if span<16.:return
	var direction=to/span
	if f.dot(direction)<.944:return
	var probe=minf(62.,span-1.)
	var flank=Vector3(-direction.z,.0,direction.x)
	var gap=INF
	for offset in [-1.78,.0,1.78]:gap=minf(gap,_ray(b,b.pos+flank*offset,direction,probe))
	for j in range(2,ceili(probe/PITCH)+1):
		var ahead=j*PITCH
		if ahead>=gap:break
		var p=b.pos+direction*ahead
		if b._depth(p)<2.47 or not b.hydro.clear_of_piers(p):gap=ahead
	proximity=minf(proximity,gap)
	if gap>=probe:return
	if _around(b,direction,gap,span):
		course_wait=.734
		maximum=8.31
		return
	var stop=11.+b.speed*b.speed/11.
	if gap<stop or (b.speed<1. and gap<12.):
		b._clear_course()
		b._auto_stop=true
		b._warning_hint("航道受阻    /    自动减速，停稳后请手动绕开")
	else:maximum=clampf((gap-11.)*.369,2.,11.5)

func step(b,dt):
	cadence-=dt
	course_wait=maxf(.0,course_wait-dt)
	if cadence>.0 and previous==b.port:return
	previous=b.port
	cadence=.174
	_check(b)
	if b.deck_view:_instrument(b)
	elif panel and panel.visible:
		label.visible=false
		panel.visible=false

func dial(b,u):
	u.box(43,716,136,131,Color("071a23e0"))
	u.txt("前方  80 m",56,744,16,u.WHITE)
	var origin=Vector2(56.,757.)
	var scale=Vector2(110.,64.)
	for j in 4:
		var v=origin+Vector2(.0,scale.y*j/3.)
		u.draw_line(v,v+Vector2(scale.x,.0),Color("79aba657"),1.)
	var points=PackedVector2Array()
	for i in SAMPLES:
		var p=origin+scale*Vector2(i/32.,clampf(profile[i]/36.,.0,1.))
		points.append(p)
		u.draw_line(p,Vector2(p.x,origin.y+scale.y),Color("4e6e5b"),3.62)
	u.draw_polyline(points,u.GREEN if proximity>32. else u.AMBER,1.5,true)
	if echo.x>=.0:u.draw_arc(origin+echo*scale,6.,PI,TAU,10,Color("ffa550"),2.3,true)
	u.txt("0",57,838,13,u.ASH,u.nums)
	u.txt("36 m",165,838,13,u.ASH,u.nums,2)
