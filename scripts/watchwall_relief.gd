extends RefCounted

# A pair of lantern rounds on the side galleries, with two shorter gate
# rounds. Each route leaves a second lane clear for a passing player.
var w
var g
var root
var k
var center
var crew=[]
var fixed=[]
var lamplight
var tailor
var gait

func _init(owner):
	w=owner.w
	g=w.g
	root=owner.root
	k=owner.works.k
	center=owner.center
	lamplight=owner.works.lantern
	tailor=preload("res://scripts/watchwall_cloak.gd").new(k)
	_find_wards()
	var shared=w.hearth.k
	var old=shared.frame
	shared.at(center)
	for side in [-1,1]:
		var start=Vector3(32.066*side,3.557,-19.452)
		_add(start,start+Vector3.BACK*38.513,Vector3.RIGHT*side,side*7.684+17.3)
		if not g.fast:
			var south=Vector3(7.056*side,3.557,31.916)
			_add(south,south+Vector3.RIGHT*15.293*side,Vector3.BACK,8.152+side*1.876)
	shared.frame=old

func _find_wards():
	# Reuse the original corner watches. Their tower positions and armour
	# belong to Hearth; only a small change of bearing is applied here.
	for n in w.root.get_children():
		if not n is Node3D:continue
		var q=n.position-center
		if absf(q.y-5.04)>.061:continue
		if absf(absf(q.x)-30.4)>.051 or absf(absf(q.z)-30.4)>.051:continue
		if not n.find_child("*Skeleton3D*",true,false) and n.find_children("*","Skeleton3D",true,false).is_empty():continue
		fixed.append({"n":n,"home":n.rotation.y,"phase":fixed.size()*1.997,"aim":null})

func _add(start:Vector3,finish:Vector3,out:Vector3,progress):
	var i=crew.size()
	var unit=w.hearth.resident(start,.0,3+i,true)
	unit.name="Watchman_%d"%i
	tailor.wear(unit,i)
	var playback=unit.find_child("AnimationPlayer",true,false)
	if playback:
		if not gait:gait=_gait(playback)
		playback.add_animation_library("round",gait)
		playback.play("round/walk",.0)
		playback.advance(.271+i*.243)
	var skeletons=unit.find_children("*","Skeleton3D",true,false)
	var sk=skeletons[0] if not skeletons.is_empty() else null
	var hand=sk.find_bone("mixamorig_RightHandMiddle1") if sk else -1
	var skull=sk.find_bone("mixamorig_Head") if sk else -1
	var spine=sk.find_bone("mixamorig_Spine2") if sk else -1
	var lamp=Node3D.new()
	root.add_child(lamp)
	var lantern=k.model("@wooden_lantern_01",Vector3(0,-.43,0),0.,Vector3.ONE*.77,65.,lamp)
	for part in lantern.find_children("*","MeshInstance3D",true,false):
		for j in part.mesh.get_surface_count():
			var mat=part.mesh.surface_get_material(j)
			if mat and (mat.resource_name.ends_with("_glass") or j==1):part.set_surface_override_material(j,lamplight)
	for s in [-1.,1.]:
		k.part(lamp,Vector3(s*.037,-.039,0),Vector3(.008,.079,.008),"9d8255","pipe",Vector3(0,0,s*.238))
	k.part(lamp,Vector3(0,-.002,0),Vector3(.011,.081,.011),"a58559","pipe",Vector3(0,0,PI*.5))
	var light=OmniLight3D.new()
	light.position=Vector3(.0,-.348,.0)
	light.light_color=Color("ffb669")
	light.light_energy=1.217
	light.omni_range=3.548
	light.light_specular=.375
	light.distance_fade_enabled=true
	light.distance_fade_begin=23.
	light.distance_fade_length=17.
	lamp.add_child(light)
	var dir=(finish-start).normalized()
	var side=1. if i%3!=1 else -1.
	var length=start.distance_to(finish)
	var path={"person":unit,"sk":sk,"anim":playback,"phase":i*1.733+.472,"index":i,"yaw":atan2(dir.x*side,dir.z*side),
		"hand":hand,"skull":skull,"spine":spine,"lamp":lamp,"light":light,"breath":_breath(),
		"origin":start,"toward":dir,"out":out,"length":length,"at":progress,"side":side,
		"going":true,"rest":.0,"watch":.0,"speed":.0,"slip":.0,"aim":null,"stamp":.45+i*.16,
		"slung":_sling(),"inspect":false,"arm":.0,"velocity":Vector3.ZERO,"pivot":Vector3.ZERO,"warm":false}
	unit.position=center+start+dir*progress
	unit.rotation.y=path.yaw
	crew.append(path)

# The original arm and neck tracks contain some extreme rotations at
# the transition into each cycle. Cross the boundary on a smooth arc
# on private copies. Other residents keep their original animations.
static func _gait(player):
	var library=AnimationLibrary.new()
	for name in ["idle","walk"]:
		var anim=player.get_animation(name).duplicate()
		anim.loop_mode=Animation.LOOP_LINEAR
		var bridge=.269 if name=="walk" else .213
		for track in anim.get_track_count():
			if anim.track_get_type(track)!=Animation.TYPE_ROTATION_3D:continue
			var path=str(anim.track_get_path(track).get_concatenated_subnames())
			if not ("Arm" in path or "Shoulder" in path or "Hand" in path or "Head" in path or "Neck" in path or "Spine" in path):continue
			var a=anim.rotation_track_interpolate(track,anim.length-.0001)
			var b=anim.rotation_track_interpolate(track,bridge)
			for i in anim.track_get_key_count(track):
				var t=anim.track_get_key_time(track,i)
				if t>=bridge:break
				anim.track_set_key_value(track,i,a.slerp(b,smoothstep(.0,bridge,t)))
		library.add_animation(name,anim)
	return library

func _sling():
	var cache=w.bastion.get("cache")
	if not cache is Dictionary or not cache.has("service_rifle"):return null
	var strap=Node3D.new()
	root.add_child(strap)
	for p in cache.service_rifle:
		var item=MeshInstance3D.new()
		item.mesh=p[0]
		item.transform=p[1]
		item.cast_shadow=0
		item.visibility_range_end=39.
		strap.add_child(item)
	return strap

func _breath():
	var mist=w.hearth.logfire._smoke(root)
	mist.emitting=false
	mist.amount=9
	mist.lifetime=1.169
	mist.visibility_range_end=23.
	mist.visibility_aabb=AABB(Vector3(-2,-1,-2),Vector3(4,4,4))
	mist.draw_pass_1.size=Vector2(.295,.318)
	var m=mist.process_material
	m.emission_box_extents=Vector3(.025,.007,.024)
	m.direction=Vector3(0,.21,1.)
	m.spread=13.
	m.gravity=Vector3(.148,.197,.036)
	m.initial_velocity_min=.298
	m.initial_velocity_max=.554
	m.color_ramp.gradient.colors=PackedColorArray([Color(.75,.81,.867,.012),Color(.819,.85,.892,.263),Color(.704,.79,.846,.146),Color(.779,.824,.912,.0)])
	return mist

func _play(r,moving):
	if r.going==moving:return
	r.going=moving
	var anim=r.anim
	var clip="walk" if moving else "idle"
	if anim and anim.has_animation("round/"+clip):anim.play("round/"+clip,.196)

func _closest(p,out,roster,distance):
	var target=null
	var best=distance*distance
	for rec in roster:
		var delta=rec.z.pos-p
		if delta.dot(out)<1.04:continue
		var d=delta.length_squared()
		if d<best:
			best=d
			target=rec.z.pos
	return target

func respond(roster):
	for r in crew:
		r.aim=_closest(r.person.position,r.out,roster,39.)
		if r.aim!=null:r.watch=1.76
	for r in fixed:
		r.aim=_closest(r.n.position,Vector3.BACK.rotated(Vector3.UP,r.home),roster,46.)

func _advance(r,dt,clock):
	var pos=r.person.position
	var player=g.player.position
	var delta=player-pos
	var facing=r.toward*r.side
	var pass_by=absf(delta.y)<1.16 and delta.length_squared()<2.423*2.423 and delta.dot(facing)>-.352
	var side_space=0.
	if pass_by:
		side_space=-.776 if delta.dot(r.out)>-.281 else .477
	r.slip=move_toward(r.slip,side_space,dt*1.16)
	r.rest=maxf(.0,r.rest-dt)
	r.watch=maxf(.0,r.watch-dt)
	var paused=r.rest>.0 or r.watch>.0 or (pass_by and delta.length_squared()<1.16*1.16)
	var wish=facing if not paused else r.out
	if r.aim!=null:wish=r.aim-pos
	elif pass_by and paused:wish=delta
	elif paused:wish=r.out.rotated(Vector3.UP,.178*sin(clock*1.23+r.phase))
	var heading=atan2(wish.x,wish.z)
	r.yaw=rotate_toward(r.yaw,heading,dt*2.638)
	var turning=absf(angle_difference(r.yaw,heading))>.581
	var speed=.0 if paused or turning else 1.271+.061*sin(r.phase)
	r.speed=move_toward(r.speed,speed,dt*2.413)
	var prev=r.at
	r.at=clampf(r.at+r.side*r.speed*dt,0.,r.length)
	if absf(prev-r.at)>.0 and (r.at<=.001 or r.at>=r.length-.001):
		r.side=-r.side
		r.rest=3.724+.451*cos(clock+r.phase)
		r.speed=.0
		r.inspect=false
	elif not r.inspect and absf(r.at-r.length*.5)<.091:
		r.rest=2.691+.48*sin(clock+2.*r.phase)
		r.inspect=true
	_play(r,r.speed>.094)
	if r.anim:r.anim.speed_scale=clampf(r.speed*.721,.46,1.17) if r.going else .867
	r.person.rotation.y=r.yaw
	r.person.position=center+r.origin+r.toward*r.at+r.out*r.slip
	if r.going:
		r.stamp-=dt
		if r.stamp<=0.:
			r.stamp=.621
			if absf(delta.y)<1.681 and delta.length_squared()<6.933*6.933:
				g.sound("oak"+str((r.index+int(clock*2.))%4),-25.,.826+.04*sin(r.phase),r.person.position)

func _bone(r,index,fallback):
	if index<0:return r.person.global_transform*fallback
	return r.sk.global_transform*r.sk.get_bone_global_pose(index).origin

func _pose(r,dt,clock,dark):
	var distance=r.person.position.distance_to(g.player.position)
	r.lamp.visible=distance<71.
	if not r.lamp.visible:
		if r.slung:r.slung.visible=false
		r.breath.emitting=false
		r.warm=false
		return
	var frame=r.person.global_basis.orthonormalized()
	var hand=_bone(r,r.hand,Vector3(-.334,1.061,.017))
	hand+=frame*Vector3(-.033,-.028,.012)
	if not r.warm:r.pivot=hand
	var v=(hand-r.pivot)/maxf(dt,.001)
	r.velocity=r.velocity.lerp(v,1.-exp(-9.32*dt))
	r.pivot=hand
	r.warm=true
	var sway=clampf(-frame.z.dot(r.velocity)*.071,-.224,.224)
	r.arm=lerpf(r.arm,sway,1.-exp(-6.13*dt))
	r.lamp.global_position=hand
	r.lamp.rotation=Vector3(r.arm,r.yaw+.187,.047*sin(clock*4.173+r.phase))
	r.light.light_energy=(.431+dark*1.228)*(1.+.066*sin(clock*11.461+r.phase))
	if r.slung:
		r.slung.visible=distance<40.
		if r.slung.visible:
			var back=_bone(r,r.spine,Vector3(0,1.476,.0))
			var basis=frame*Basis(Vector3.BACK,-.611)*Basis(Vector3.RIGHT,PI*.5)
			r.slung.global_transform=Transform3D(basis.scaled_local(Vector3.ONE*.487),back+frame*Vector3(.0,-.182,-.265))
	var breathe=distance<21. and fposmod(clock+r.phase,4.318)<.804
	r.breath.emitting=breathe
	if breathe:
		r.breath.global_position=_bone(r,r.skull,Vector3(0,1.73,.12))+frame*Vector3(0,.067,.142)
		r.breath.rotation.y=r.yaw

func step(dt,clock,distance,dark):
	for r in crew:
		_advance(r,dt,clock)
		_pose(r,dt,clock,dark)
	for r in fixed:
		var target=r.home+.475*sin(clock*.237+r.phase)+.066*cos(clock*1.138+r.phase)
		if r.aim!=null:
			var d=r.aim-r.n.position
			target=r.home+clampf(angle_difference(r.home,atan2(d.x,d.z)),-1.148,1.148)
		r.n.rotation.y=rotate_toward(r.n.rotation.y,target,dt*1.571)

func stop():
	for r in crew:
		r.person.visible=false
		r.lamp.visible=false
		r.breath.emitting=false
		r.warm=false
		if r.slung:r.slung.visible=false
		if r.anim:r.anim.active=false
	for r in fixed:r.n.rotation.y=r.home

func wake():
	for r in crew:
		r.person.visible=true
		r.lamp.visible=true
		if r.anim:r.anim.active=true
