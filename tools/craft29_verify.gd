extends SceneTree
## Isolated replay of all workshop animations. Does not run the game,
## load a player save, create a display window or require user input.
## godot --headless --path . --script res://tools/craft29_verify.gd
const Shop=preload("res://scripts/hamlet_shop.gd")
const Sites=preload("res://scripts/village_sites.gd")
const Kit=preload("res://scripts/kit.gd")
var errors=0
var checks=0
var meshes=0
var modes={}
var hands
var player
var cam
var lowest=.0
var highest=1.
var hidden={}
var near_top={}
var max_height=0.
var max_width=0.
var stage_count=0

func _initialize():
	verify.call_deferred()

func test(value,context,id):
	checks+=1
	if value:return
	errors+=1
	if errors<24:print("FAIL ",id," ",context)

func verify():
	var start=Time.get_ticks_msec()
	var world=Node3D.new()
	root.add_child(world)
	var k=Kit.new(world)
	for pair in [["block","old_stone_wall_02"],["boards","weathered_brown_planks"],["frost","snow_02"]]:
		k.mat(pair[0],"north/"+pair[1],3.)
	player=Node3D.new()
	world.add_child(player)
	cam=Camera3D.new()
	cam.position.y=1.65
	cam.fov=69.
	cam.near=.023
	player.add_child(cam)
	var params={"root":world,"places":{"k":k},"g":{"cam":cam,"player":player}}
	var maker=Shop.new(params)
	hands=preload("res://scripts/craft29_hands.gd").new(params)

	for id in Sites.DIRECTORY:
		var info=Sites.DIRECTORY[id]
		k.region=id+47000
		k.at(Vector3(id*6,.72,-138),sin(id*.284))
		var before=k.frame
		var cold=Shop.Spec.cold(id,info)
		var s=maker.fit(id,info,cold)
		test(before==k.frame,"local frame",id)
		test(s.id==id and s.node.transform==before,"shop position",id)
		test(s.has("tool"),"animated tool",id)
		test(s.node.has_node("Fittings"),"supporting props",id)
		test(id in Shop.AERIAL or s.node.has_node("Awning"),"canopy",id)
		access(k.bodies[k.region],before,id)
		for part in s.node.find_children("*","MeshInstance3D",true,false):
			test(part.mesh!=null and part.global_transform.is_finite(),"finite global mesh",id)
			meshes+=1
		if s.has("tool"):
			replay(maker,s,id)
			test(before==k.frame,"frame after replay",id)
		k.flush()
	print("CRAFT29 ",Sites.DIRECTORY.size()," workshops  ",checks," checks  ",errors," failures  ",meshes," meshes  ",Time.get_ticks_msec()-start," ms")
	print("Visible assembly stages ",stage_count)
	print("Motions ",modes," peak y ",max_height," peak half width ",max_width)
	print("Hand centre screen bounds ",highest," to ",lowest," panel intersections ",hidden)
	print("Top band ",near_top)
	world.free()
	quit(1 if errors else 0)

func access(body,tr,id):
	for shape in body.get_children():
		var local=tr.affine_inverse()*shape.transform
		var half=shape.shape.size*.5
		var box=local*AABB(-half,half*2.)
		test(not box.has_point(Vector3(0,.8,-.49)),"maker space",id)
		for x in [-.76,-.39,.0,.39,.76]:
			for z in [1.21,1.66,2.07]:
				var eye=Vector3(x,1.62,z)
				var target=Vector3(0,.92,.46)
				var stop=target+(eye-target).normalized()*.298
				test(box.intersects_segment(eye,stop)==null,"sightline",id)
				test(not box.has_point(Vector3(x,.31,z)),"standing room",id)

func bounds(mesh):
	return mesh.transform*mesh.get_aabb()

func assembly(s,id):
	# Read the baked UV channel as the vertex shader sees it. A triangle
	# cannot straddle two gates or it will collapse across the worktop.
	var surface=s.made.mesh.surface_get_arrays(0)
	var tags=surface[Mesh.ARRAY_TEX_UV]
	var indices=surface[Mesh.ARRAY_INDEX]
	var steps={}
	var valid=true
	for tag in tags:
		var gate=(tag.x-roundf(tag.x))/.375
		if gate<.001 or gate>1.0001:valid=false
		steps[roundi(gate*1000.)]=true
	for i in range(0,indices.size(),3):
		var first=tags[indices[i]]
		if tags[indices[i+1]]!=first or tags[indices[i+2]]!=first:valid=false
	test(s.staged and valid,"per-face reveal gates",id)
	test(steps.size()>=2,"piecemeal build",id)
	stage_count+=steps.size()

func replay(maker,s,id):
	assembly(s,id)
	modes[s.mode]=modes.get(s.mode,0)+1
	var moving=false
	var t=2.659
	var hammer=s.mode=="strike"
	var weave=s.mode=="weave" or s.mode=="dip"
	var wind=s.mode.begins_with("wind") or s.mode=="breeze" or s.mode=="flip"
	var count=3 if hammer else (6 if weave else (2 if wind else 4))
	maker.animate(s,t,0.,false)
	var sorting=id in [4,6,18,20,26,30,38,45,49,52,57]
	var method=1 if hammer else (2 if weave else (3 if wind else (4 if sorting else 0)))
	var job={"misses":0,"meter":0.,"hand":0.,"selection":0}
	var origin=s.node.transform
	player.transform=origin*Transform3D(Basis.IDENTITY,Vector3(0,0,1.66))
	var cam_before=cam.transform
	hands.begin({"id":id,"frame":origin,"props":s},method)
	test(hands.active() and hands.pair.size()==2,"hand plan",id)
	var initial=s.tool.transform
	var sweep=bounds(s.tool)
	var motion_on_turn=false
	for j in count:
		for n in 31:
			var u=n/30.
			var progress=float(j+(1 if n>=19 else 0))/count
			if method==0:progress=(j+u)/count
			s.turn=.63*u*30./18. if n<19 and wind else .0
			s.hammer=clampf(1.-(n-19)/6.,0.,1.) if hammer and n>=19 else .0
			t+=1./60.
			maker.animate(s,t,progress if progress<1. else 0.,progress>=1.)
			job.meter=s.turn
			job.hand=s.hammer*.115
			job.selection=j%2
			hands.step(1./60.,job)
			hands.pose()
			if hands.elapsed>.516:check_view(s,id)
			test(s.tool.transform.is_finite(),"finite motion",id)
			if progress>.0:test(s.made.visible,"partial assembly",id)
			if not initial.is_equal_approx(s.tool.transform):
				moving=true
				if j==0 and n<19:motion_on_turn=true
			sweep=sweep.merge(bounds(s.tool))
	for j in 21:
		t+=1./60.
		maker.animate(s,t,0.,true)
	sweep=sweep.merge(bounds(s.bed)).merge(bounds(s.made))
	hands.finish()
	hands.stop()
	test(hands.active() and hands.closing,"release after completion",id)
	for frame in 23:
		hands.step(1./60.,job)
		hands.pose()
		test(cam.global_transform.is_finite(),"finite ease out",id)
	test(not hands.active() and not hands.mount.visible,"stow sleeves",id)
	test(cam.transform.is_equal_approx(cam_before) and is_equal_approx(cam.fov,69.),"eye restored",id)
	var candidate={"id":id,"frame":origin,"props":s}
	hands.begin(candidate,method)
	hands.step(.51,job)
	hands.stop()
	test(not hands.active() and cam.transform.is_equal_approx(cam_before),"instant cancellation",id)
	hands.begin(candidate,method)
	hands.step(.51,job)
	hands.finish()
	hands.stop()
	player.position.x+=.111
	hands.step(.02,job)
	test(not hands.active() and cam.transform.is_equal_approx(cam_before),"travel while departing",id)
	hands.begin(candidate,method)
	hands.step(.47,job)
	hands.finish()
	hands.stop()
	hands.begin(candidate,method)
	test(hands.active() and not hands.closing,"immediate restart",id)
	hands.stop()
	test(cam.transform.is_equal_approx(cam_before),"restore after restart",id)
	test(moving,"part moved",id)
	test(not wind or motion_on_turn,"held crank",id)
	test(s.done and s.made.visible and is_equal_approx(s.step,1.),"finished state",id)
	test(sweep.position.y>=.818,"work cuts through table",id)
	test(sweep.position.z>=.071 and sweep.end.z<=.855,"work exceeds tabletop depth",id)
	test(sweep.end.y<=1.37,"eye contact above tools",id)
	max_height=maxf(max_height,sweep.end.y)
	max_width=maxf(max_width,maxf(absf(sweep.position.x),absf(sweep.end.x)))
	test(sweep.position.x>=-.577 and sweep.end.x<=.547,"work exceeds central bench",id)
	if sweep.position.z<.071 or sweep.end.z>.855 or sweep.position.y<.818 or sweep.end.y>1.37:print("Bounds ",id," ",sweep)
	maker.animate(s,t+4.,0.,false)
	test(not s.done and not s.made.visible and s.step==0.,"new day",id)
	test(s.mode=="breeze" or s.tool.transform.is_equal_approx(initial),"rest pose",id)
	maker.animate(s,t+5.,.58,false)
	maker.animate(s,t+5.1,0.,false)
	test(not s.made.visible and s.step==0.,"abandoned work",id)
	maker.animate(s,t+17.,0.,true)
	test(s.made.visible and s.done and s.step==1.,"loaded daily completion",id)

func check_view(s,id):
	test(hands.mount.visible and cam.global_transform.is_finite(),"work camera",id)
	if hands.pair.size()!=2:return
	for j in 2:
		var plan=hands.pair[j]
		var limb=hands.limbs[j]
		var point=limb.hand.global_transform*plan.tip
		var q=cam.global_transform.affine_inverse()*point
		var denom=-q.z*2.*tan(deg_to_rad(cam.fov*.5))
		var x=.5+q.x/(denom*1.778)
		var y=.5-q.y/denom
		test(q.z<-.09 and x>.0 and x<1. and y>.0 and y<1.,"grip on screen",id)
		test(limb.hand.transform.is_finite() and limb.sleeve.transform.is_finite(),"finite limbs",id)
		if j==0:
			test(y>=.097 and y<.623,"working hand clear of HUD",id)
			if y<.126:near_top[id]=snappedf(minf(near_top.get(id,1.),y),.001)
			highest=minf(highest,y)
			lowest=maxf(lowest,y)
			if x>.276 and x<.724 and y>.626 and y<.801:
				hidden[id]=hidden.get(id,0)+1
