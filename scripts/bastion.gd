extends RefCounted
# 烬岭长垣. Local +Z points into the courtyard, -Z to the mountain pass.
# The player and live targets stay in world coordinates. Static art is batched in wall-local space.
const HOME = Vector3(0,84,-1420)
const DEPOT = Vector3(0,0,28)
const WAY = Vector3(-4,0,99)
const LIFT = Vector3(-7.5,0,10.3)
const SOURCE = "res://assets/bastion/"
const SHARED = "res://assets/north/"
const LOAD = {"rock":"castle_brick_01","mortar":"old_stone_wall_02","plank":"medieval_wood","slate":"roof_slates_03","snow":"snow_01","trail":"snow_04","pave":"cobblestone_floor_05"}
const TITLE = "烬岭长垣"
var arrival=HOME+Vector3(0,.15,108)
var watch=HOME+Vector3(0,20.15,-7.79)
var targets=[]
var active=false
var auto_started=false
var battery
var handover_remaining=0.0
var handover_duration=0.0
var handover_start=1.0
var handover_end=1.0
var delegated_wins=0
var delegated_losses=0
var handover_status=""
var g
var world
var root:Node3D
var k
var rng=RandomNumberGenerator.new()
var door:AnimatableBody3D
var embers=[]
var braziers=[]
var soldiers=[]
var weapon_posts=[]
var lights=[]
var cannons=[]
var pits=[]
var round_payloads=[]
var snowfall:GPUParticles3D
var cache={}
var soundbank={}
var wind_player
var lamps_on=false
var height_target=0.0
var fire_shader
var flag_shader
var clock=0.0
var distance=99999.0
var local=Vector3.ZERO
var winch_cd=0.0
var nearby=false
var topic=""
var hint=""
var guard_phase=0
var oil=2
var oil_burn=0.0
var cannon_cd=0.0
var cooldown=0.0
var intact=1.0
var fort_level=0
var watch_count=0
var reinforcement=0
var wave_tick=0.0
var goal=0
var called=0
var guard_cd=0.0
var refill_cd=0.0
var attack_cd=90.0
var hostile=false
var retreat_warning=false
var result=""
var pulse_t=0.0
var relics
var field_rescues=0
var threatened=-1
var casualty=-1
var frost_thrower=null
var ice_shard=null
var charge=0.0
var arc_time=0.0
var launch=Vector3.ZERO
var tried_throw=false
var aid_elapsed=-1.0
var aid_duration=0.0
var aid_health=0.0
var aid_kit=false
var rally=0.0

func _init(game,frontier):
	g=game
	world=frontier
	rng.seed=41351
	root=Node3D.new()
	root.name="EmberPass"
	world.root.add_child(root)
	root.position=HOME
	k=preload("res://scripts/kit.gd").new(root)
	_materials()
	_curtain()
	_gatehouse()
	_quarters()
	_batteries()
	battery=preload("res://scripts/wallbattery.gd").new(g,root,k,cache.service_rifle)
	_landscape()
	_weather()
	_audio()
	_flush(390)
	relics=preload("res://scripts/relics.gd").new(g,world.root,k,cache.get(SHARED+"grove_3.res"))
	reset()

func _materials():
	for tag in LOAD:
		var mat=k.mat(tag)
		var base=SOURCE+LOAD[tag]
		mat.albedo_texture=load(base+"_Diffuse.jpg")
		mat.uv1_triplanar=true
		mat.uv1_world_triplanar=true
		mat.uv1_scale=Vector3.ONE/{"rock":8.9,"mortar":4.8,"snow":4.2,"pave":4.7,"trail":6.2,"slate":4.3,"plank":3.3}[tag]
		mat.normal_enabled=true
		mat.normal_texture=load(base+"_nor_gl.jpg")
		mat.normal_scale=.96 if tag!="rock" else 1.5
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	k.mat("ice","",1,.1,.34)
	for tag in ["oct","steeple","foot","drum","cap","rivet","fang","bell"]:
		var m=CylinderMesh.new()
		m.height=1
		m.rings=1
		m.radial_segments=8 if tag in ["oct","steeple","cap","fang","bell"] else 20
		m.bottom_radius=.11 if tag=="fang" else (.3 if tag=="bell" else .5)
		m.top_radius={"oct":.5,"steeple":.067,"cap":.32,"foot":.43,"drum":.5,"rivet":.35,"fang":.5,"bell":.5}[tag]
		k.meshes[tag]=m
	_create_fire()
	_create_flag()

func _flush(limit):
	var prev=root.get_child_count()
	k.flush()
	k.region+=1
	for i in range(prev,root.get_child_count()):
		var node=root.get_child(i)
		if node is MultiMeshInstance3D:
			node.visibility_range_end=limit
			node.visibility_range_end_margin=10
			if limit<225:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _prop(n,pos,angle=0.0,scale=1.0,limit=126,custom=null):
	var own=n=="vintage_oil_lamp"
	var path=(SOURCE if own else SHARED)+n+".glb"
	if not cache.has(path):
		if not ResourceLoader.exists(path):return null
		cache[path]=load(path)
	var model=cache[path].instantiate()
	(custom if custom else root).add_child(model)
	model.position=pos
	model.rotation.y=angle
	model.scale=Vector3.ONE*scale if not scale is Vector3 else scale
	for m in model.find_children("*","MeshInstance3D",true,false):
		m.visibility_range_end=limit
		m.visibility_range_end_margin=5
	return model

func _beam(a,b,width,texture="plank",color="918375"):
	var axis=b-a
	if axis.length()<.003:return
	var up=Vector3.UP if absf(axis.normalized().y)<.99 else Vector3.RIGHT
	k.b((a+b)*.5,Vector3(width,width,axis.length()),color,texture,"box",Basis.looking_at(axis.normalized(),up).get_euler())

func _wall_piece(x,width):
	# Masonry batter, external buttresses, snow shelf and projecting corbels.
	k.b(Vector3(x,1.93,0),Vector3(width,4.32,14.0),"847f7e","rock")
	k.b(Vector3(x,10,0),Vector3(width,19.8,11.7),"9ea2a0","rock")
	k.b(Vector3(x,17.9,0),Vector3(width,.72,12.5),"555f6b","mortar")
	k.b(Vector3(x,19.04,0),Vector3(width,1.63,12.25),"b1aaa2","mortar")
	k.b(Vector3(x,19.92,0),Vector3(width,.16,12.45),"9a9795","pave")
	k.b(Vector3(x,4.17,0),Vector3(width,.25,14.31),"c4d4e5","snow")
	k.b(Vector3(x,17.45,0),Vector3(width,.16,12.82),"dce5ed","snow")
	k.solid(Vector3(x,9.91,0),Vector3(width,20.18,11.92))
	k.solid(Vector3(x,1.98,0),Vector3(width,4.16,13.96))
	for s in [-1,1]:
		var spans=[[x,width]]
		if absf(x)<36.0 and s>0:spans=[[16.0*signf(x),22.0],[46.25*signf(x),26.5]]
		for span in spans:
			k.b(Vector3(span[0],20.32,5.65*s),Vector3(span[1],.66,.76),"acada9","rock")
			k.b(Vector3(span[0],20.668,5.65*s),Vector3(span[1],.057,.83),"d7e3ef","snow")
			k.solid(Vector3(span[0],20.29,5.65*s),Vector3(span[1],.57,.7))
		k.b(Vector3(x,20.015,4.98*s),Vector3(width,.077,.96),"c5d4e4","snow")
		k.b(Vector3(x,20.041,4.31*s),Vector3(width,.023,.66),"bacae0","snow")
	var n=roundi(width/3.8)
	for j in n:
		var u=x+(j+.5-n*.5)*width/n
		for s in [-1,1]:
			if absf(u)>3.3 and not (s>0 and absf(absf(u)-30.0)<4.05):
				k.b(Vector3(u,21.015,5.65*s),Vector3(1.78,.74,.82),"9c9f9f","rock")
				if absf(u)<60:k.solid(Vector3(u,21.04,5.65*s),Vector3(1.79,.85,.82))
				k.b(Vector3(u,21.407,5.65*s),Vector3(1.98,.105,1.03),"b7bfc9","mortar")
				k.b(Vector3(u,21.485,5.65*s),Vector3(2,.085,1.04),"cbdae8","snow")
			k.b(Vector3(u,16.72,5.93*s),Vector3(.63,1.4,.64),"756e68","rock","box",Vector3(.21*s,0,0))
			if j%3==1:
				k.b(Vector3(u,8.66,6.23*s),Vector3(1.43,16.48,1.66),"797672","rock","box",Vector3(-.071*s,0,0))
				for y in [5.1,11.3,16.7]:
					var z=(6.74-.061*y)*s
					k.b(Vector3(u,y,z),Vector3(1.67,.35,1.86),"6c6f70","mortar")
					k.b(Vector3(u,y+.21,z),Vector3(1.75,.085,1.96),"c0d2e4","snow")
				k.b(Vector3(u,14.47,7.1*s),Vector3(.295,1.21,.09),"101822")
				if j%2==1:k.b(Vector3(u,14.47,7.161*s),Vector3(.134,1.09,.079),"ffc37b","glow")
		if absf(u)<86:
			for a in 9:
				var h=rng.randf_range(.17,1.66)
				k.b(Vector3(u+rng.randf_range(-1.85,1.84),19.89-h*.5,-6.23),Vector3(h*.128,h,h*.128),"b8d5e4","ice","fang",Vector3(0,0,rng.randf_range(-.09,.09)))
			for a in 3:
				k.b(Vector3(u+rng.randf_range(-1.73,1.73),20.027,(-1 if a%2 else 1)*rng.randf_range(3.63,4.84)),Vector3(rng.randf_range(.8,2.5),.08,rng.randf_range(.57,1.6)),"c5d6e8","snow","ball")

func _curtain():
	for s in [-1,1]:
		for j in 10:
			var left=5.0+54.5*j
			_wall_piece(s*(left+27.25),54.5)
			if j%3==2:_flush(2160)
		_flush(2200)
		for j in 6:
			_tower(Vector3(s*(57+j*97),0,-1),j%2==0,1)
		_tower(Vector3(16.5*s,0,6.4),true,1)
		_tower(Vector3(82*s,0,52),false,.61)
		_flush(2200)

func _tower(p,tall,size):
	# Octagonal watch towers; stepped mixed masonry separates the roof from the stone ring.
	var top=(27.2 if tall else 24.4)*size
	var r=(13.4 if tall else 12.8)*size
	var dy=Vector3.UP*top
	k.b(p+Vector3.UP*(top*.46),Vector3(r,top*.93,r),"8f9698","rock","foot")
	k.b(p+Vector3.UP*(top*.57),Vector3(r*.93,top*.86,r*.93),"8f9391","rock","oct",Vector3(0,.3927,0))
	k.solid(p+Vector3.UP*(top*.48),Vector3(r*.79,top*.96,r*.79))
	for t in [.13,.53,.82,.968]:
		var w=r*(1.03 if t>.8 else 1.01)
		k.b(p+dy*t,Vector3(w,size*.54,w),"707176","mortar","oct",Vector3(0,.3927,0))
		k.b(p+dy*t+Vector3.UP*size*.294,Vector3(w+.19,size*.115,w+.19),"cadae5","snow","oct",Vector3(0,.3927,0))
	for i in 8:
		var angle=i*TAU/8
		var dir=Vector3(sin(angle),0,cos(angle))
		var right=Vector3(cos(angle),0,-sin(angle))
		for h in [.37,.694,.89]:
			var center=p+dir*r*(.471 if h<.56 else .446)+dy*h
			k.b(center,Vector3(size*.65,size*1.81,size*.48),"24252c","steel","box",Vector3(0,angle,0))
			k.b(center+dir*(size*.26),Vector3(.27*size,size*1.69,.06*size),"eaa462","glow","box",Vector3(0,angle,0))
			k.b(center+Vector3.UP*.96*size,Vector3(size*1.19,.2*size,.82*size),"948b7c","mortar","box",Vector3(0,angle,0))
			k.b(center+Vector3.DOWN*.96*size,Vector3(size*1.06,.14*size,.87*size),"d4e1ea","snow","box",Vector3(0,angle,0))
		var edge=p+dir*r*.519+Vector3.UP*top
		k.b(edge,Vector3(size*.31,size*3.32,.33*size),"4a3d36","plank","box",Vector3(0,angle,0))
		for s in [-1,1]:
			var strut=(edge+right*1.73*s*size)
			_beam(strut-dir*1.28*size-Vector3.UP*size*2.5,strut+dir*.28*size,size*.31)
			k.b(strut+Vector3.UP*size*.49,Vector3(1.82*size,1.39*size,.94*size),"938c82","mortar","box",Vector3(0,angle,0))
			k.b(strut+Vector3.UP*size*1.24,Vector3(2.03*size,.17*size,1.1*size),"d4e1ec","snow","box",Vector3(0,angle,0))
	k.b(p+dy,Vector3(r*1.18,.81*size,r*1.18),"4d4644","plank","oct",Vector3(0,.3927,0))
	k.b(p+dy+Vector3.UP*size*.46,Vector3(r*1.185,.15*size,r*1.185),"cedce8","snow","oct",Vector3(0,.3927,0))
	if tall:
		k.b(p+dy+Vector3.UP*size*1.37,Vector3(r*.72,size*2.75,r*.72),"3b3835","plank","oct",Vector3(0,.3927,0))
		k.b(p+dy+Vector3.UP*size*2.25,Vector3(r*.77,size*.51,r*.77),"b79560","glow","oct",Vector3(0,.3927,0))
		k.b(p+dy+Vector3.UP*size*4.42,Vector3(r*1.124,4.25*size,r*1.124),"76899d","slate","steeple",Vector3(0,.3927,0))
		for i in 8:
			var d=Vector3(0,0,r*.557).rotated(Vector3.UP,(i+.5)*PI/4)
			_beam(p+dy+d+Vector3.UP*size*2.35,p+dy+d*.12+Vector3.UP*size*6.62,size*.14,"snow","d4e0e6")
	else:
		k.b(p+dy+Vector3.UP*size*1.28,Vector3(2.32*size,size*1.86,2.32*size),"4f443d","rust","bell")
		_flame(p+dy+Vector3.UP*size*2.14,size*3.2,1)
		_flag(p+dy+Vector3(3.22,1.06,.6)*size,4.84*size)

func _gatehouse():
	k.b(Vector3(0,14.85,0),Vector3(10.08,9.98,11.89),"817d78","rock")
	k.b(Vector3(0,17.9,0),Vector3(10.06,.72,12.5),"555f6b","mortar")
	k.b(Vector3(0,19.04,0),Vector3(10.04,1.63,12.25),"b1aaa2","mortar")
	k.b(Vector3(0,19.92,.25),Vector3(10,.16,11.95),"9a9795","pave")
	k.solid(Vector3(0,14.95,0),Vector3(10.04,10.1,11.9))
	for s in [-1,1]:
		var front=6.12*s
		k.b(Vector3(0,12.64,front),Vector3(12.37,1.84,.38),"3c3a32","plank")
		k.b(Vector3(0,12.64,6.35*s),Vector3(10.3,1.41,.16),"273941","steel")
		k.label3("烬 岭 长 垣     /     烽 火 营",Vector3(0,12.67,6.46*s),.68,"ffddae",0 if s>0 else PI)
		for a in [-1,1]:
			var x=5.28*a
			k.b(Vector3(x,6.9,front),Vector3(1.68,14.06,1.02),"bcc1bf","mortar")
			k.b(Vector3(x,4.43,front+s*.78),Vector3(.38,9.5,.38),"6c635c","rust")
			k.b(Vector3(x,9.48,front+s*.78),Vector3(.53,.21,.73),"625147","plank")
			_flame(Vector3(x,9.56,front+s*.78),1.24)
			_lamp(Vector3(x,10.11,front+s*1.12),3.8,7.5)
			k.b(Vector3(9.08*a,12.34,s*6.03),Vector3(2.46,8.54,.17),"77352a","steel")
			k.b(Vector3(9.08*a,12.29,s*6.14),Vector3(1.95,8.31,.11),"a64e39","plank")
			k.b(Vector3(9.08*a,13.13,s*6.23),Vector3(1.63,1.63,.09),"ecbf73","steel","box",Vector3(0,0,.785))
			k.b(Vector3(9.08*a,13.13,s*6.295),Vector3(.97,.97,.07),"5f2122","steel","box",Vector3(0,0,.785))
			for y in [4.61,9.78,14.06]:
				k.b(Vector3(x,y,front),Vector3(2.06,.33,1.85),"73614f","mortar")
				k.b(Vector3(x,y+.191,front),Vector3(2.18,.112,1.94),"ccd8e1","snow")
			_beam(Vector3(a*4.99,7.32,front),Vector3(a*2.11,10.24,front),.89,"mortar","948876")
			_beam(Vector3(a*4.99,8.14,front),Vector3(a*2.48,10.35,front),.42,"snow","c1c9d6")
	door=AnimatableBody3D.new()
	door.sync_to_physics=false
	root.add_child(door)
	k.solid(Vector3(0,4.94,0),Vector3(10.02,9.93,.49),door)
	k.part(door,Vector3(0,4.93,0),Vector3(9.97,9.97,.4),k.mats.plank)
	for s in [-1,1]:
		for j in 12:
			var x=j*.825-4.537
			k.part(door,Vector3(x,4.89,.24*s),Vector3(.11,9.96,.16),k.mats.rust)
			k.part(door,Vector3(x,.34,.23*s),Vector3(.16,.81,.23),k.mats.steel,"fang")
		for y in [.61,3.38,6.38,9.58]:
			k.part(door,Vector3(0,y,.36*s),Vector3(9.94,.23,.24),k.mats.rust)
			for a in [-4.13,0,4.13]:
				k.part(door,Vector3(a,y,.48*s),Vector3(.14,.147,.15),"635542","rivet",Vector3(PI*.5,0,0))
		_lamp(Vector3(0,6,3.6*s),3.8,8)
		k.label3("北  境     /     07",Vector3(0,7.64,.53*s),.58,"ecd8aa",0 if s>0 else PI).reparent(door)
	# Defenders can see the ground immediately in front of the gate from this projecting fighting platform.
	k.b(Vector3(0,19.68,-6.87),Vector3(10.23,.64,3.26),"918575","plank")
	k.solid(Vector3(0,19.68,-6.87),Vector3(10.23,.64,3.26))
	k.b(Vector3(0,20.09,-8.49),Vector3(10.29,.18,.25),"5d4741","rust")
	k.solid(Vector3(0,20.12,-8.49),Vector3(10.3,.24,.23))
	for side in [-1,1]:
		k.b(Vector3(5.02*side,20.09,-7.12),Vector3(.17,.18,3.01),"5d4741","rust")
		k.solid(Vector3(5.02*side,20.15,-7.12),Vector3(.17,.3,3.01))
	for n in range(-5,6):
		var x=n*.97
		k.b(Vector3(x,20.51,-8.44),Vector3(.08,1,.08),"52473b","rust")
		if n%2==0:
			_beam(Vector3(x,15.91,-5.69),Vector3(x,19.51,-8.27),.37)
			if absf(x)>3:
				k.b(Vector3(x,4.51,-8.62),Vector3(.34,10.47,.34),"7d6552","plank","box",Vector3(-.14,0,0))
				k.b(Vector3(x,9.97,-9.32),Vector3(.44,1.24,.44),"7c8d98","steel","cone")
	for y in [20.61,21.01]:
		k.b(Vector3(0,y,-8.44),Vector3(10.17,.048,.051),"746151","rust")
		for s in [-1,1]:k.b(Vector3(5.03*s,y,-7.13),Vector3(.066,.08,2.69),"6e5541","rust")
	for s in [-1,1]:
		k.b(Vector3(0,20.31,5.7),Vector3(10.02,.62,.65),"a79d86","mortar")
		k.solid(Vector3(0,20.284,5.7),Vector3(10.07,.57,.61))
		for y in [17.42,20.76]:
			k.b(Vector3(0,y,5.87),Vector3(10,.18,.82),"c5d8ec","snow")
		_stairs(s)
		_flag(Vector3(4.63*s,20,-6.01),4.72)
		_basket(Vector3(4.32*s,20,2.78),1.22,0)
		_basket(Vector3(7.48*s,0,8.9),1.1,0)
	# Signal platform and counterweight winch.
	for s in [-1,1]:
		var x=1.51*s
		k.b(Vector3(x,21.23,4.8),Vector3(.34,2.51,.4),"655446","plank")
		k.b(Vector3(x,22.42,4.8),Vector3(.52,.12,.5),"635753","rust")
		k.b(Vector3(x,21.08,4.8),Vector3(.9,.11,.9),"403930","steel","drum",Vector3(0,0,PI*.5))
		_beam(Vector3(x,20,4),Vector3(x,21.48,4.79),.14)
	k.b(Vector3(0,21.08,4.8),Vector3(.56,3.88,.56),"594737","plank","drum",Vector3(0,0,PI*.5))
	for j in range(-6,7):k.b(Vector3(.124*j,21.08,4.8),Vector3(.62,.11,.62),"a98b62","wood","drum",Vector3(0,0,PI*.5))
	k.label3("绞盘    ↓    内院",Vector3(0,22,4.58),.24,"ffdb91",PI)
	for s in [-1,1]:k.b(Vector3(LIFT.x+s*1.49,10,8.4),Vector3(.27,21.4,.24),"544739","plank")
	k.b(Vector3(LIFT.x,20.87,8.48),Vector3(3.32,.5,.41),"392f2b","plank")
	k.b(Vector3(LIFT.x,2.85,8.43),Vector3(3.37,.68,.34),"665441","plank")
	k.label3("绞盘    ↑    城头",Vector3(LIFT.x,2.85,8.63),.28,"ffdb91")
	for s in [-1,1]:k.b(Vector3(LIFT.x+s*.47,9.86,8.37),Vector3(.13,20.45,.17),"a0774d","plank")
	for j in 57:k.b(Vector3(LIFT.x,.15+j*.35,8.46),Vector3(.93,.091,.13),"786149","plank")
	k.b(Vector3(LIFT.x,.11,8.76),Vector3(3.39,.21,1.23),"786451","plank")
	_flush(930)

func _stairs(s):
	var x=s*30.0
	var n=75
	var ramp=Vector3(x,9.82,23.49)
	k.b(Vector3(x,19.917,5.82),Vector3(4.83,.143,.94),"86745e","plank")
	k.solid(Vector3(x,19.915,5.74),Vector3(4.82,.17,.81))
	var a=atan2(20,34.5)
	var h=sqrt(34.5*34.5+20*20)
	k.solid(ramp,Vector3(4.82,.38,h),null,Vector3(a,0,0))
	k.b(ramp,Vector3(4.82,.33,h),"797263","plank","box",Vector3(a,0,0))
	for j in n:
		var q=float(j)/n
		var p=Vector3(x,19.89-20*q,6.46+34.5*q)
		k.b(p,Vector3(4.67,.23,.54),"857465","plank")
		k.b(p+Vector3(0,.123,.16),Vector3(4.74,.033,.16),"bed0de","snow")
		if j%6==0:
			for edge in [-1,1]:
				var pt=p+Vector3(edge*2.32,0,0)
				k.b(Vector3(pt.x,(pt.y+.96)*.5,pt.z),Vector3(.25,pt.y+1.16,.29),"63503f","plank")
				k.b(pt+Vector3.UP*.91,Vector3(.33,.13,.31),"463a2f","rust")
				k.b(pt+Vector3.UP*1.09,Vector3(.32,.12,.34),"b3c7d4","snow")
	for edge in [-1,1]:
		k.b(ramp+Vector3(2.32*edge,1.12,0),Vector3(.19,.13,h),"594733","plank","box",Vector3(a,0,0))
		k.solid(ramp+Vector3(2.32*edge,.66,0),Vector3(.16,.8,h),null,Vector3(a,0,0))
		_prop("vintage_oil_lamp",Vector3(x+edge*2.32,.73,40),0,.81,75)
	k.label3("登 城 步 道",Vector3(x,1.79,38.79),.34)


func _quarters():
	# Permanent garrison. The broad central lane stays clear from the arrival post to the lift.
	for s in [-1,1]:
		_hall(Vector3(s*31.0,0,60.0),-s*PI*.5,s>0)
		_hall(Vector3(s*27.0,0,87.0),-s*PI*.5,s<0)
		_hall(Vector3(s*49.0,0,23.0),-s*PI*.5,false)
		_flag(Vector3(s*10.1,0,67),5.5)
		_basket(Vector3(s*12.86,0,49.3),1.0,0)
		_basket(Vector3(s*9.6,0,84.5),1.13,0)
		_basket(Vector3(s*7.4,0,109),1.07,0)
		_basket(Vector3(s*27.68,0,42),1.3,0)
		_prop("wooden_barrels_01",Vector3(s*17.14,0,64.13),.36*s,1.08,133)
		_prop("wooden_barrels_01",Vector3(s*11.1,0,37.45),.64*s,1,104)
		_prop("dead_tree_trunk",Vector3(17*s,0,49),.82*s,1.93,121)
		k.model("covered_car",Vector3(13.65*s,.005,73.2),.17*s,Vector3.ONE*1.12,112)
		k.solid(Vector3(13.65*s,.68,73.2),Vector3(2.2,1.47,4.62),null,Vector3(0,.17*s,0))
		for i in 10:
			var x=s*(9.7+sin(float(i)*2.19)*.53)
			k.b(Vector3(x,.003,39.4+i*5.05),Vector3(2.31+.31*sin(i),.15+.041*sin(i*1.67),6.71),"cbd2d6","snow","ball",Vector3(0,.19*sin(float(i)),0))
		# Conspicuous snow-covered storage racks and hand-hewn palisade.
		for i in 19:
			var x=s*(13.6+2.2*i)
			k.b(Vector3(x,.55,102.35),Vector3(2.28,1.17,.37),"574e43","plank")
			k.b(Vector3(x,.58,102.35),Vector3(.23,1.87,.22),"3d3331","plank","pipe")
			k.b(Vector3(x,1.36,102.35),Vector3(.234,.38,.236),"a48a60","plank","cone")
			k.b(Vector3(x,1.12,102.32),Vector3(2.3,.1,.43),"c3d3e2","snow")
		for j in 9:
			k.b(Vector3(s*58,.57,36+j*8.52),Vector3(.43,1.24,8.62),"68584d","plank")
			k.b(Vector3(s*58,1.2,36+j*8.52),Vector3(.55,.086,8.62),"cbdfeb","snow")
			for l in [-1,1]:
				k.b(Vector3(s*58,.68,36+j*8.52+l*2.25),Vector3(.41,1.7,.4),"483f36","plank","round")
		_flush(680)
	for j in 16:
		k.b(Vector3(0,.019,6.7+j*7.1),Vector3(5.69,.036,7.1),"b1c1d3","trail")
	# Low supply bunker with a rear barricade, survival essentials and signal bell.
	k.b(DEPOT+Vector3(0,.115,0),Vector3(5.7,.21,3.16),"766355","plank")
	k.b(DEPOT+Vector3(0,1.08,-1.47),Vector3(5.65,2.21,.2),"796351","plank")
	k.solid(DEPOT+Vector3(0,.76,-.28),Vector3(5.02,1.5,2.28))
	for s in [-1,1]:
		k.b(DEPOT+Vector3(s*2.51,1.74,.83),Vector3(.25,3.55,.27),"5d4d3d","plank")
		k.b(DEPOT+Vector3(s*2.51,1.58,-1.33),Vector3(.25,3.3,.27),"5d4d3d","plank")
		_beam(DEPOT+Vector3(s*2.5,2.3,1.03),DEPOT+Vector3(s*1.81,3.31,1.03),.13)
		_lamp(DEPOT+Vector3(s*1.79,2.12,.77),3.1,6.72)
		for a in 3:
			_prop("wooden_military_crate",DEPOT+Vector3(s*1.33,.195+a*.56,-.53),s*(.02+a*.015),1.18)
	k.b(DEPOT+Vector3(0,3.57,-.05),Vector3(6.01,.3,4.01),"59545a","slate","box",Vector3(-.14,0,0))
	k.b(DEPOT+Vector3(0,3.754,-.05),Vector3(6.04,.09,4.04),"d4e3ee","snow","box",Vector3(-.14,0,0))
	k.b(DEPOT+Vector3(0,2.91,1.18),Vector3(4.28,.68,.12),"383531","plank")
	k.label3("军需库     /     城防加固",DEPOT+Vector3(0,2.93,1.255),.313,"ffd288")
	k.model("wooden_table_02",DEPOT+Vector3(0,.218,.51),.03,Vector3(1.6,1.18,1.1))
	k.model("vintage_radio_transceiver",DEPOT+Vector3(.31,1.17,.48),-.07,Vector3.ONE*1.26)
	_prop("vintage_oil_lamp",DEPOT+Vector3(-.96,1.17,.68),.1,.81,104)
	_prop("wooden_axe_02",DEPOT+Vector3(.93,1.18,.59),-.78,.87,66)
	for i in 2:
		var dz=-float(i)*45
		var pos=WAY+Vector3(0,0,dz)
		for x in [-1.6,1.6]:k.b(pos+Vector3(x,1.67,0),Vector3(.16,3.37,.15),"674d38","plank")
		k.b(pos+Vector3.UP*2.1,Vector3(3.78,1.8,.21),"533f32","plank")
		k.b(pos+Vector3.UP*3.06,Vector3(3.96,.16,.38),"c7d7e2","snow")
		k.label3("烬 岭 长 垣" if i==0 else "军 需 库     ↑",pos+Vector3(0,2.37,.123),.39,"ffd597")
		k.label3("升降绞盘    ↑    守望台" if i==0 else "登城步道     ←   →",pos+Vector3(0,1.69,.129),.23,"f0e2c4")
		_prop("vintage_oil_lamp",pos+Vector3(-1.58,3.14,0),.27,.88,98)
		_lamp(pos+Vector3(-1.62,3.63,.61),2.71,5.4)
		_flag(pos+Vector3(-2.04,0,0),5.26)
	_flush(405)

func _hall(p,yaw,stone):
	k.at(p,yaw)
	k.b(Vector3(0,.31,0),Vector3(15,.69,10.7),"8f8b89","mortar")
	k.b(Vector3(0,2.33,0),Vector3(14.26,4.14,10),"a49b87","rock" if stone else "plank")
	k.solid(Vector3(0,2.41,0),Vector3(14.4,4.76,10.16))
	k.b(Vector3(0,4.56,0),Vector3(14.3,7.08,7.08),"796455","plank","box",Vector3(PI*.25,0,0))
	k.b(Vector3(0,4.32,0),Vector3(14.6,.37,10.23),"584735","plank")
	k.b(Vector3(0,6.12,0),Vector3(14.6,.34,8.59),"604f42","plank")
	for s in [-1,1]:
		var angle=.79*s
		k.b(Vector3(0,6.97,2.77*s),Vector3(16.8,.31,8.07),"7f848b","slate","box",Vector3(angle,0,0))
		k.b(Vector3(0,7.12,2.83*s),Vector3(16.9,.152,8.22),"d4e0eb","snow","box",Vector3(angle,0,0))
		k.b(Vector3(0,4.19,5.47*s),Vector3(17.01,.33,.36),"604a37","plank")
		for x in range(-7,8,2):
			k.b(Vector3(x,2.64,s*5.1),Vector3(.31,5.21,.36),"635344","plank")
			k.b(Vector3(x,6.95,2.93*s),Vector3(.25,.54,8.14),"533e32","plank","box",Vector3(angle,0,0))
			var h=rng.randf_range(.31,1.06)
			k.b(Vector3(x,4.19-h*.51,s*5.66),Vector3(.11,h,.12),"bad9eb","ice","fang")
		for x in [-6,-4,-2,2,4,6]:
			k.b(Vector3(x,2.6,s*5.04),Vector3(1.32,2.08,.09),"24242a","steel")
			k.b(Vector3(x,2.6,s*5.11),Vector3(1.02,1.81,.02),"fdac61","glow")
			k.b(Vector3(x,2.6,s*5.13),Vector3(.093,1.98,.087),"443a34","plank")
			k.b(Vector3(x,2.73,s*5.13),Vector3(1.07,.11,.08),"403632","plank")
			k.b(Vector3(x,1.47,s*5.13),Vector3(1.46,.17,.46),"726554","plank")
			k.b(Vector3(x,1.57,s*5.22),Vector3(1.51,.071,.33),"d8e4ee","snow")
		for h in [1.86,5.26]:
			k.b(Vector3(s*7.15,h,0),Vector3(.16,.29,9.91),"544b3d","plank")
		k.b(Vector3(s*7.18,6.8,0),Vector3(.1,1.78,1.6),"30261d","steel")
		k.b(Vector3(s*7.24,6.8,0),Vector3(.1,1.58,1.27),"ffbd72","glow")
		k.b(Vector3(s*7.31,6.8,0),Vector3(.1,1.67,.14),"393433","plank")
		k.b(Vector3(s*7.31,6.8,0),Vector3(.1,.14,1.67),"393433","plank")
	k.b(Vector3(0,9.91,0),Vector3(17.3,.31,.34),"57493c","plank")
	k.b(Vector3(4,8.21,1.21),Vector3(1.71,5.29,1.74),"746855","rock")
	k.b(Vector3(4,10.92,1.21),Vector3(2.02,.37,2.03),"514947","mortar")
	k.b(Vector3(4,11.13,1.21),Vector3(2.07,.13,2.08),"c8d8ec","snow")
	k.b(Vector3(0,1.34,5.34),Vector3(2.44,2.92,.18),"49392c","plank")
	k.b(Vector3(0,.25,5.69),Vector3(3.12,.55,.84),"8e8274","mortar")
	k.b(Vector3(0,.1,6.22),Vector3(3.53,.24,.67),"aeaaa1","mortar")
	_prop("large_castle_door",k.frame*Vector3(.07,.51,5.53),yaw,1.08,177)
	_lamp(k.frame*Vector3(-1.28,2.83,5.76),2.47,5.84)
	k.at()


func _create_fire():
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float seed;
float hash21(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float n(vec2 st){
	vec2 i=floor(st),u=fract(st);
	u=u*u*(3.-2.*u);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),u.x),
	           mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),u.x),u.y);
}
void vertex(){
	seed=MODEL_MATRIX[3].x*.8+MODEL_MATRIX[3].z*.3;
	mat4 m=MODELVIEW_MATRIX;
	m[0]=vec4(length(m[0].xyz),0.,0.,0.);
	m[1]=vec4(0.,length(m[1].xyz),0.,0.);
	m[2]=vec4(0.,0.,length(m[2].xyz),0.);
	MODELVIEW_MATRIX=m;
}
void fragment(){
	float y=1.-UV.y;
	vec2 p=vec2(UV.x*5.5+seed,y*4.-TIME*3.65);
	float heat=n(p)*.58+n(p*2.2)*.3+n(p*4.0)*.14;
	float dx=UV.x-.44-.16*y*y+.087*sin(TIME*3.7+seed-8.*y)*y;
	float d=max(0.,1.05-abs(dx)*2.97-y*.81);
	float edge=smoothstep(.02,.15,y)*(1.-smoothstep(.69,1.,y))*(1.-smoothstep(.23,.47,abs(UV.x-.5)));
	float value=d+(heat-.56)*.95;
	ALBEDO=mix(vec3(.94,.065,.005),vec3(5.6,1.69,.15),smoothstep(.29,.78,value));
	ALBEDO+=vec3(.84,.9,.58)*smoothstep(.71,1.,value);
	ALPHA=edge*(smoothstep(.25,.39,value)+.19*smoothstep(.08,.28,d));
}
"""
	fire_shader=ShaderMaterial.new()
	fire_shader.shader=sh

func _create_flag():
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode cull_disabled;
varying float phase;
void vertex(){
	phase=.71*MODEL_MATRIX[3].x;
	float x=UV.x;
	float w=sin(7.*x-4.*TIME+phase);
	VERTEX.z+=x*(w*.19+.052*sin(15.*x+UV.y*2.4-TIME*6.8));
	VERTEX.y+=x*(-.18+.062*w-.041*sin(19.*x+3.*TIME));
	NORMAL=normalize(vec3(-x*.69*cos(7.*x-4.*TIME+phase),.11,1.));
}
void fragment(){
	vec2 p=UV;
	float damage=fract(sin(dot(floor(p*94.),vec2(83.2,41.32)))*3122.1);
	if(p.x>.95-.18*pow(1.-abs(p.y-.5)*2.,1.3)-.075*damage) discard;
	vec3 base=vec3(.27,.026,.018)*(1.+damage*.24);
	vec2 a=abs(p-vec2(.39,.48));
	float sigil=a.x*1.4+a.y;
	vec3 cloth=mix(base,vec3(.68,.43,.18),float((sigil<.31&&sigil>.23)||sigil<.114||p.y<.046||p.y>.95));
	ALBEDO=cloth*(.93+.07*cos(p.y*434.));
	ROUGHNESS=.88;
}
"""
	flag_shader=ShaderMaterial.new()
	flag_shader.shader=sh

func _flag(p,h):
	k.b(p+Vector3.UP*h*.5,Vector3(.119,h,.123),"6a4d34","plank","pipe")
	k.b(p+Vector3.UP*(h+.18),Vector3(.18,.41,.18),"a29980","steel","cone")
	var pole=MeshInstance3D.new()
	root.add_child(pole)
	var mesh=QuadMesh.new()
	mesh.size=Vector2(1,1)
	mesh.subdivide_width=21
	mesh.subdivide_depth=10
	pole.mesh=mesh
	pole.material_override=flag_shader
	pole.scale=Vector3(h*.68,h*.344,h*.54)
	pole.position=p+Vector3(h*.34,h*.78,0)
	pole.visibility_range_end=564

func _flame(pos,h,group=0):
	var n=MeshInstance3D.new()
	root.add_child(n)
	n.mesh=QuadMesh.new()
	n.material_override=fire_shader
	n.position=pos+Vector3.UP*h*.435
	n.scale=Vector3(h,h*1.18,h)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end=148 if group==2 else 485
	if group==1:braziers.append(n)
	if group==2:pits.append(n)
	n.visible=group==0
	return n

func _lamp(pos,energy,r,group=0):
	var l=OmniLight3D.new()
	root.add_child(l)
	l.position=pos
	l.light_color=Color("ff9b49")
	l.light_energy=energy
	l.omni_range=r
	l.distance_fade_enabled=true
	l.distance_fade_begin=52
	l.distance_fade_length=23
	lights.append([l,energy,rng.randf()*6.28,group])
	l.visible=group==0
	return l

func _basket(p,h,group):
	k.b(p+Vector3.UP*.19*h,Vector3(1.29,.36,1.29)*h,"625e5b","mortar","oct")
	k.b(p+Vector3.UP*.61*h,Vector3(.57,.87,.57)*h,"413630","rust","oct")
	k.b(p+Vector3.UP*1.13*h,Vector3(1.21,.54,1.21)*h,"5d4e3f","rust","bell")
	k.b(p+Vector3.UP*1.37*h,Vector3(1.28,.09,1.28)*h,"827157","steel","drum")
	k.b(p+Vector3.UP*1.411*h,Vector3(1.2,.07,1.2)*h,"ff8c2f" if group==0 else "38302d","glow" if group==0 else "steel","drum")
	for i in 8:
		var side=Vector3(0,0,.56).rotated(Vector3.UP,TAU*i/8)
		_beam(p+(side*.52+Vector3.UP*.81)*h,p+(side*1.16+Vector3.UP*1.66)*h,.055*h,"steel","544638")
	_flame(p+Vector3.UP*1.36*h,h*2.43,group)
	_lamp(p+Vector3.UP*1.92*h,h*4.67,h*8.15,group)
	if h>1 and group==0:_sparks(p+Vector3.UP*1.5*h)

func _sparks(pos):
	var sparks=GPUParticles3D.new()
	root.add_child(sparks)
	sparks.position=pos
	sparks.amount=17
	sparks.lifetime=1.48
	sparks.preprocess=1.21
	sparks.visibility_range_end=72
	sparks.visibility_aabb=AABB(Vector3(-3,-1,-2),Vector3(9,11,5))
	var mat=ParticleProcessMaterial.new()
	mat.direction=Vector3.UP
	mat.gravity=Vector3(1.26,1.43,.23)
	mat.initial_velocity_min=1.05
	mat.initial_velocity_max=3.02
	mat.scale_min=.45
	mat.scale_max=1.33
	mat.spread=31
	sparks.process_material=mat
	var m=QuadMesh.new()
	m.size=Vector2(.021,.063)
	var hot=k.uniform("ff9a42",0,.74,2.61)
	hot.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.material=hot
	sparks.draw_pass_1=m
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.append(sparks)

func _batteries():
	for s in [-1,1]:
		for n in 2:
			var x=s*(12.786+n*23.357)
			var bank=Vector3(x,20,-4.17)
			k.b(bank+Vector3.UP*.13,Vector3(3.69,.26,3.66),"73624b","plank")
			k.solid(bank+Vector3(0,.56,-.45),Vector3(1.95,1.12,3.18))
			var cannon=_prop("cannon_01",bank+Vector3(0,.29,.07),PI,1.76,176)
			cannons.append([cannon,bank+Vector3(0,1.35,-2.77)])
			_prop("wooden_military_crate",Vector3(x+1.79*s,20,-3.2),.1,1.21)
			_guard(Vector3(x-3.83*s,20.03,-4.29),PI)
		for x in [16.67,24.46]:
			_guard(Vector3(s*x,20.02,-4.24),PI+s*.09)
		_guard(Vector3(2.89*s,0,26),PI+s*.06)
		_guard(Vector3(7.86*s,0,94),.22*s)
		_basket(Vector3(s*7.16,20,-2.34),1.31,1)
		_basket(Vector3(s*20.1,20,.08),1.41,1)
		_basket(Vector3(s*6.63,0,-10),1.27,0)
		_prop("wooden_barrels_01",Vector3(19.06*s,20.03,3.35),.1,.94,131)
		for j in 3:
			var pos=Vector3((56+j*16)*s,0,-41-j*27)
			_prop("dead_tree_trunk",pos,.31*j,1.53,151)
			_basket(pos+Vector3.UP*.31,1.42,1)
	for side in [-1,1]:_guard(Vector3(side*4.15,20,-8.16),PI)
	# The ignition line contains oil-soaked logs and stakes at a measured distance from the gate.
	for j in range(-15,16):
		var x=2.27*j
		var z=-30+sin(j*.31)*.63
		k.b(Vector3(x,.078,z),Vector3(2.39,.14,2.1),"42372c","plank","box",Vector3(0,0,0))
		for d in [-1,1]:
			k.b(Vector3(x,.195,z+d*.74),Vector3(.26,2.36,.23),"785c44","plank","pipe",Vector3(0,0,PI/2))
			if absf(x)>6:
				k.b(Vector3(x,.49,z+d*.91),Vector3(.18,1.22,.18),"62482f","plank","cone",Vector3(-.29,0,0))
			_flame(Vector3(x+d*.61,.135,z),rng.randf_range(2.75,4.24),2)
		if j%3==0:_lamp(Vector3(x,1.14,z),9.1,10.6,2)
	_flush(308)

func _guard(p,angle):
	var n=k.model("soldier_tac",p,angle,Vector3.ONE*.99,99)
	var sk=n.find_child("Skeleton3D",true,false)
	for m in n.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var mat=m.get_active_material(i)
			if not mat:continue
			if mat.resource_name in ["GreenCap","HeadphonesT"]:
				m.visible=false
				continue
			if mat.resource_name.begins_with("Mil_") and not mat.resource_name.contains("Head"):
				var key="guard_"+str(mat.get_instance_id())+"_"+str(soldiers.size()%3)
				if not cache.has(key):
					var wool=mat.duplicate()
					wool.albedo_color=Color(["b6c3c9","c8c7b5","a3b1b9"][soldiers.size()%3])
					wool.roughness=.84
					cache[key]=wool
				m.set_surface_override_material(i,cache[key])
	var rifle=Node3D.new()
	n.add_child(rifle)
	# Extract just the receiver, magazine, rear sight and charging handle from the player's rifle.
	if not cache.has("service_rifle"):
		var donor=load("res://assets/models/m4a1.glb").instantiate()
		cache.service_rifle=[]
		for m in donor.find_children("*","MeshInstance3D",true,false):
			if m.skin or m.name=="FPArms":continue
			var tr=m.transform
			var parent=m.get_parent()
			while parent!=donor:
				if parent is Node3D:tr=parent.transform*tr
				parent=parent.get_parent()
			cache.service_rifle.append([m.mesh,tr])
		donor.free()
	for pair in cache.service_rifle:
		var part=MeshInstance3D.new()
		part.mesh=pair[0]
		part.transform=pair[1]
		part.visibility_range_end=44
		part.visibility_range_end_margin=5
		part.cast_shadow=0
		rifle.add_child(part)
	rifle.position=Vector3(.067,1.404,.266)
	rifle.rotation.y=PI
	rifle.scale=Vector3.ONE*.56
	var muzzle=Marker3D.new()
	muzzle.position=Vector3(0,.11006,-.84)
	rifle.add_child(muzzle)
	var tr=n.global_transform.affine_inverse()*sk.global_transform
	_bend_arm(sk,tr,9,Vector3(.028,1.359,.101),Vector3(-.28,1.15,.1))
	_bend_arm(sk,tr,34,Vector3(.103,1.36,.296),Vector3(.51,1.07,.22))
	var spine=sk.find_bone("mixamorig_Spine1_03")
	var parent=sk.get_bone_parent(spine)
	var axis=(tr*sk.get_bone_global_pose(parent)).basis.inverse()*Vector3.RIGHT
	weapon_posts.append({"rig":sk,"spine":spine,"axis":axis.normalized(),"rest":sk.get_bone_pose_rotation(spine),"rifle":rifle,
		"origin":rifle.position,"muzzle":muzzle,"home":angle,"yaw":angle,"pitch":.0,"kick":.0,"hold":.0})
	soldiers.append(n)
	if soldiers.size() in [1,7]:
		# Only the two exposed gunners need a kneeling pose. Cache rest axes in parent bone space.
		var post=weapon_posts.back()
		post.anchor=n.position
		post.kneel=0.
		post.legs=[]
		var sleeve=BoneAttachment3D.new()
		sk.add_child(sleeve)
		sleeve.bone_name=sk.get_bone_name(9)
		var upper=sk.get_bone_rest(10).origin
		var band=Node3D.new()
		sleeve.add_child(band)
		band.transform=Transform3D(Basis(Quaternion(Vector3.UP,upper.normalized())),upper*.59)
		k.part(band,Vector3.ZERO,Vector3(.192,.12,.19),k.uniform("d7d2bc",.0,.94),"round")
		k.part(band,Vector3.ZERO,Vector3(.197,.023,.194),k.uniform("6b827c",.0,.88),"round",Vector3(.042,0,.019))
		band.visible=false
		post.band=band
		for pair in [[58,-1.36],[59,1.28],[60,.08],[64,-.82],[65,2.11],[66,-1.29]]:
			var leg=pair[0]
			var base=tr*sk.get_bone_global_pose(sk.get_bone_parent(leg))
			post.legs.append([leg,(base.basis.inverse()*Vector3.RIGHT).normalized(),sk.get_bone_pose_rotation(leg),pair[1]])

func _bend_arm(sk,tr,a,goal,pole):
	# Analytic elbow placement preserves the lengths of both bones and keeps each wrist on the rifle.
	var s=(tr*sk.get_bone_global_pose(a)).origin
	var e=(tr*sk.get_bone_global_pose(a+1)).origin
	var w=(tr*sk.get_bone_global_pose(a+2)).origin
	var arm=s.distance_to(e)
	var fore=e.distance_to(w)
	var direction=(goal-s).normalized()
	var reach=clampf((goal-s).length(),absf(arm-fore)+.001,arm+fore-.001)
	var radial=(pole-s).slide(direction).normalized()
	var d=(reach*reach+arm*arm-fore*fore)/(2*reach)
	var joint=s+direction*d+radial*sqrt(maxf(0,arm*arm-d*d))
	for index in [a,a+1]:
		var from=sk.get_bone_global_pose(index)
		var dest=sk.get_bone_global_pose(index+1).origin
		var to=tr.affine_inverse()*(joint if index==a else goal)
		var q=Quaternion((dest-from.origin).normalized(),(to-from.origin).normalized())
		from.basis=Basis(q)*from.basis
		sk.set_bone_global_pose(index,from)

func _aim_guards(dt):
	for i in weapon_posts.size():
		var post=weapon_posts[i]
		var n=soldiers[i]
		if not active and n.global_position.distance_squared_to(g.player.position)>103*103:continue
		post.kick=maxf(0,post.kick-dt*9.7)
		post.hold=maxf(0,post.hold-dt)
		if not active or post.hold<=0:
			var check=sin(.62*clock+i*3.17)
			post.yaw=post.home+check*.087
			post.pitch=lerpf(post.pitch,(.15 if active and n.position.y>10 else .042)+check*.019,minf(1,dt*5.4))
		n.rotation.y=lerp_angle(n.rotation.y,post.yaw,minf(1,dt*11.8))
		var pitch=post.pitch-.041*post.kick
		if post.has("kneel"):
			var old=post.kneel
			post.kneel=move_toward(old,1.0 if i==casualty else 0.0,dt*(2.83 if i==casualty else 1.87))
			if old!=post.kneel:_kneel(i,post.kneel)
			pitch=lerpf(pitch,.64+.058*sin(clock*3.13),post.kneel)
		var pivot=Vector3(.177,1.26,-.086)
		var axis=Basis(Vector3.RIGHT,pitch)
		post.rig.set_bone_pose_rotation(post.spine,Quaternion(post.axis,pitch)*post.rest)
		post.rifle.position=pivot+axis*(post.origin-pivot-Vector3.BACK*post.kick*.039)
		post.rifle.basis=(axis*Basis(Vector3.UP,PI)).scaled_local(Vector3.ONE*.56)

func _guard_shot(index,end):
	var n=soldiers[index]
	var post=weapon_posts[index]
	var dir=(end-n.global_position-Vector3.UP*1.47).normalized()
	post.yaw=atan2(dir.x,dir.z)
	post.pitch=clampf(-asin(dir.y),-.21,1.25)
	post.hold=1.56
	post.kick=1.
	n.rotation.y=post.yaw
	_aim_guards(0.0)
	var from=post.muzzle.global_position
	g.tracer(from,end,"ffd593")
	g.sound("shot",-15,rng.randf_range(.91,1.13),from)
	if from.distance_squared_to(g.player.position)<42*42:
		g.sparks(from,"ffc874",2)
		var blink=OmniLight3D.new()
		root.add_child(blink)
		blink.global_position=from
		blink.light_color=Color("ffac59")
		blink.light_energy=3.2
		blink.omni_range=3.17
		var tw=g.create_tween()
		tw.tween_property(blink,"light_energy",0.,.089)
		tw.tween_callback(blink.queue_free)

func _landscape():
	# The inner and outer approach corridors stay open for movement and ballistic visibility.
	for s in [-1,1]:
		for j in 36:
			var x=(rng.randf_range(74,482) if j>8 else rng.randf_range(79,193))*s
			var z=(-rng.randf_range(35,126) if j%2==0 else rng.randf_range(32,126))
			var p=Vector3(x,0,z)
			if j<15:
				_pines(p,j%3+2)
			var scale=rng.randf_range(2.13,5.27)
			_prop("boulder_01",p+Vector3(3.66,0,2.39),rng.randf()*TAU,scale,361)
			k.b(p+Vector3(4.03,.336,2),Vector3(5.21,1.97,8.14),"dbecf6","snow","ball")
			if j<9:_prop("dead_tree_trunk",p+Vector3(-3.26,.13,.24),.44*j,2.36,167)
		for x in [38,73,119]:
			_prop("coast_rocks_02",Vector3(s*x,.06,-131),.7*x,.73,471)
		for j in 29:
			var x=(4.2+13.9*j)*s
			var h=rng.randf_range(.6,2.91)
			k.b(Vector3(x,.27,-8.97),Vector3(11.86,h,4.91),"cadceb","snow","ball")
			k.b(Vector3(x,.31,9.21),Vector3(10.86,h*.71,6.21),"d1dfed","snow","ball")
	for s in [-1,1]:
		for xz in [Vector2(53,98),Vector2(68,40),Vector2(36,121),Vector2(43,-57),Vector2(38,-106),Vector2(18,-131),Vector2(72,-98),Vector2(71,131)]:
			_pines(Vector3(xz.x*s,0,xz.y),6)
	_flush(813)


func _weather():
	snowfall=GPUParticles3D.new()
	root.add_child(snowfall)
	snowfall.emitting=false
	snowfall.amount=2550
	snowfall.lifetime=4.68
	snowfall.visibility_aabb=AABB(Vector3(-57,-52,-47),Vector3(113,99,94))
	snowfall.local_coords=false
	snowfall.preprocess=2.15
	snowfall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proc=ParticleProcessMaterial.new()
	proc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents=Vector3(26.0,8.5,29.3)
	proc.direction=Vector3(.27,-.92,.14)
	proc.spread=33
	proc.gravity=Vector3(.63,-.43,.0)
	proc.initial_velocity_min=2.47
	proc.initial_velocity_max=4.79
	proc.scale_min=.36
	proc.scale_max=1.24
	snowfall.process_material=proc
	var flake=QuadMesh.new()
	flake.size=Vector2(.025,.041)
	var white=k.uniform("e3ebf5c1",0,.7,0,true)
	white.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	white.albedo_texture=g.smoke_tex
	white.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	white.distance_fade_min_distance=7.2
	white.distance_fade_max_distance=1.1
	flake.material=white
	snowfall.draw_pass_1=flake

func _audio():
	if g.testing:return
	for id in ["summons","icewind","chain","ignition"]:
		var src=SOURCE+id+".wav"
		if ResourceLoader.exists(src):soundbank[id]=load(src)
	if soundbank.has("icewind"):
		wind_player=AudioStreamPlayer.new()
		root.add_child(wind_player)
		wind_player.stream=soundbank.icewind
		wind_player.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wind_player.stream.loop_end=roundi(wind_player.stream.get_length()*wind_player.stream.mix_rate)-1
		wind_player.volume_db=-25.0

func _play(id,db=-6.0,speed=1.0):
	if g.testing or not soundbank.has(id):return
	var a=AudioStreamPlayer.new()
	root.add_child(a)
	a.stream=soundbank[id]
	a.volume_db=db
	a.pitch_scale=speed
	a.finished.connect(a.queue_free)
	a.play()

func _weather_tick(dt):
	var here=distance<165.0 and local.y<72
	if here!=nearby:
		nearby=here
		snowfall.emitting=here
		for e in embers:e.emitting=here
		if wind_player:
			if here:wind_player.play()
			else:wind_player.stop()
	if here:
		if wind_player:wind_player.volume_db=move_toward(wind_player.volume_db,-15 if active else -24,dt*8)
		snowfall.position=local+Vector3(-6.7,9.2,-2.4)
		snowfall.amount_ratio=.93 if active else .26
		snowfall.speed_scale=1.59 if active else .81
		_aim_guards(dt)
		for l in lights:
			if l[0].visible:l[0].light_energy=l[1]*(.94+.14*sin(clock*17+l[2])+.12*sin(clock*8.3+l[2]*2))
	if (oil_burn>0)!=lamps_on:
		lamps_on=oil_burn>0
		for n in pits:n.visible=lamps_on
		for l in lights:
			if l[3]==2:l[0].visible=lamps_on

func _signal(on):
	for n in braziers:n.visible=on
	for l in lights:
		if l[3]==1:l[0].visible=on

func _wild():
	return world.wildlife if world and world.wildlife and world.wildlife.has_method("raiders") else null

func _riders():
	var a=_wild()
	return a.raiders() if a else 0

func _battle_limit():
	return 1320.0+fort_level*260.0

func _cost():
	return 78+fort_level*45

func _localize():
	local=g.player.position-HOME
	distance=Vector2(local.x,local.z).length()

func _on_foot():
	return not (world.flight and world.flight.active) and not (world.wildlife and world.wildlife.riding)

func _auto_enabled():
	var office=world.get("outpost")
	return bool(office.auto_wall) if office else false

func _auto_tier():
	var office=world.get("outpost")
	return clampi(int(office.tier),0,3) if office else 0

func in_battle():
	# An unattended local watch must never block exploration or fast travel.
	return (active and not auto_started) or relics.fight

func save_state():
	# Save passive assaults as pending duty, never as a resource-paying victory.
	var remote=_duty_plan() if active and auto_started else _duty_snapshot()
	return {"delegation":remote,"duty_wins":delegated_wins,"duty_losses":delegated_losses,"rescues":field_rescues,"ruins":relics.save_state(),"level":fort_level,"watches":watch_count,"alarm":(22.0 if active else attack_cd),"resupply":refill_cd,"recovery":cooldown}

func load_state(data):
	reset()
	relics.load_state(data.get("ruins",{}))
	delegated_wins=maxi(0,int(data.get("duty_wins",0)))
	delegated_losses=maxi(0,int(data.get("duty_losses",0)))
	_restore_duty(data.get("delegation",{}))
	field_rescues=maxi(0,int(data.get("rescues",0)))
	fort_level=clampi(int(data.get("level",0)),0,5)
	watch_count=maxi(0,int(data.get("watches",0)))
	attack_cd=clampf(float(data.get("alarm",102.0)),7,154)
	refill_cd=clampf(float(data.get("resupply",0)),0,101)
	cooldown=clampf(float(data.get("recovery",0)),0,47)
	intact=_battle_limit()
	oil=2+fort_level/2+int(relics.prizes[1])

func reset():
	auto_started=false
	battery.reset()
	_restore_duty({})
	_reset_watch_post()
	relics.reset(self)
	for z in targets:
		if is_instance_valid(z.node):z.node.queue_free()
	targets.clear()
	for ball in round_payloads:
		if is_instance_valid(ball.node):ball.node.queue_free()
	round_payloads.clear()
	if hostile and _wild():world.wildlife.dismiss_raid()
	hostile=false
	active=false
	retreat_warning=false
	lamps_on=false
	for n in pits:n.visible=false
	for l in lights:
		if l[3]==2:l[0].visible=false
	_signal(false)
	door.position.y=0
	height_target=0
	guard_cd=0
	cannon_cd=0
	oil_burn=0
	pulse_t=0
	winch_cd=0
	nearby=false
	snowfall.emitting=false
	if wind_player:wind_player.stop()
	distance=99999
	topic=""
	hint=""
	intact=_battle_limit()

func _travel(dest,heading,aim):
	g.building=false
	g.player.position=dest
	g.player.velocity=Vector3.ZERO
	g.yaw=heading
	g.pitch=aim
	g.rise=0
	g.update_cam()
	_localize()
	_play("chain",-15.0,1.53)
	winch_cd=.63
	g.notice("城头守望台     J 传烽    K 火沟    L 齐射" if dest.y>100 else "内院军需库     靠近按 E 加固防线",3.7)

func _controls():
	hint=""
	topic=""
	if distance>140 or not _on_foot():return
	if active and casualty>=0 and _close_to_guard():
		topic="aid"
		if aid_elapsed>=0:hint="停止包扎"
		elif g.kits>0 or g.cheats[1]:hint="急救伤员    /    2.4 秒    "+("无限补给" if g.cheats[1] else "医疗包 × 1")
		else:hint="应急包扎    /    无医疗包，需 5.5 秒"
	elif local.y>18.4 and absf(local.x)<5.2 and local.z>=-8.86 and local.z<6.7:
		topic="down"
		hint="绞盘下城    /    前往军需库"
	elif local.distance_to(DEPOT)<5.13:
		topic="stock"
		if active:hint="补充弹药" if refill_cd<=0 else "补给准备中   %d 秒"%ceili(refill_cd)
		elif fort_level<5:hint="加固城墙  Lv.%d     /    %d 零件"%[fort_level+1,_cost()]
		else:hint="补充弹药" if refill_cd<=0 else "要塞已满级   /   补给还需 %d 秒"%ceili(refill_cd)
	elif local.distance_to(WAY)<6.1 or local.distance_to(Vector3(0,0,108))<6.9 or local.distance_to(LIFT)<5.3 or local.distance_to(Vector3(-4,0,54))<5.41:
		topic="up"
		hint="登上守望台    /    俯瞰北坡"
	elif local.y<6.1 and absf(local.x)<5.73 and absf(local.z)<10.8:
		topic="gate"
		hint="北门封锁中" if active else ("落闸" if height_target>0 else "升起闸门    /    前往北坡")
	elif local.y<3.15 and absf(local.x)<18 and local.z>11 and local.z<24:
		topic="up"
		hint="搭乘绞盘登城"

func interact():
	if relics.sector>=0 and _on_foot():return relics.interact(self)
	_localize()
	_controls()
	if topic=="":return false
	match topic:
		"aid":_begin_aid()
		"up","down":
			if winch_cd>0:return true
			if topic=="up":_travel(watch,0,-.32)
			else:_travel(HOME+Vector3(0,.15,32.1),0,-.05)
		"stock":
			if not active and fort_level<5:
				if g.spend(_cost()):
					fort_level+=1
					intact=_battle_limit()
					g.sound("place")
					g.notice("长垣  Lv.%d    城防耐久 +260    守军火力提高"%fort_level,3.8)
					if g.has_method("save"):g.save()
			elif refill_cd<=0:
				g.ammo[0]+=60
				g.ammo[1]+=8
				g.ammo[2]+=7
				g.grenades+=1
				refill_cd=85
				g.sound("load")
				g.notice("军需官发放弹药与手雷")
			else:g.notice("补给仍在运输中")
		"gate":
			if active:g.notice("寒潮来袭，城门已锁。内院可搭乘绞盘登城")
			else:
				height_target=0.0 if height_target>0 else 10.3
				_play("chain",-6.5)
				g.notice("北门开启，可前往雪原" if height_target>0 else "北门关闭")
	return true

func key(code):
	if not code in [KEY_J,KEY_K,KEY_L]:return false
	_localize()
	if distance>155 or not _on_foot():return false
	if handover_remaining>0:
		g.notice("守军正在接防    约 %d 秒后发回战报"%ceili(handover_remaining))
		return true
	if code==KEY_J:
		if active:
			var joining=auto_started
			auto_started=false
			if local.y<18 or absf(local.x)>21 or absf(local.z)>10:_travel(watch,0,-.49)
			if joining:g.notice("已接管守望    K 点火    L 齐射    O 移交防守",3.1)
			elif local.y>=18 and absf(local.x)<=21:g.notice("烽火已燃，守军正在拦截")
		elif cooldown>0:g.notice("守军正在换防   %d 秒"%ceili(cooldown))
		else:_start()
		return true
	if not active:
		g.notice("按 J 点燃烽火，召集守军迎战")
		return true
	if aid_elapsed>=0:_cancel_aid()
	if code==KEY_K:
		if oil_burn>0:g.notice("油沟正在燃烧")
		elif oil<=0 and not g.cheats[1]:g.notice("本轮燃油已用尽")
		else:_ignite(false)
	else:
		if cannon_cd>0:g.notice("炮队还需 %d 秒就绪"%ceili(cannon_cd))
		else:_bombard()
	return true

func _ignite(automatic):
	if not g.cheats[1]:oil-=1
	oil_burn=6.41+fort_level*.46
	_play("ignition",-8.4 if automatic else -3.4)
	if not automatic:g.notice("油沟已点燃，趁机拦截攀墙者")

func _start(from_alarm=false):
	if active or handover_remaining>0:return
	auto_started=from_alarm and _auto_enabled()
	if not auto_started and (local.y<18 or absf(local.x)>34 or local.z>8 or local.z< -10):
		_travel(watch,0,-.27)
	height_target=0
	active=true
	wave_tick=0
	called=0
	goal=39+mini(watch_count,9)*6
	cannon_cd=0.0
	oil=2+fort_level/2+int(relics.prizes[1])
	intact=_battle_limit()
	guard_cd=1.0
	guard_phase=0
	reinforcement=0
	attack_cd=0
	_signal(true)
	_play("summons",-3.5)
	g.warning("北境第 %d 次守望    /    寒潮抵达"%[watch_count+1])
	if auto_started:g.notice("守军已接敌，无需登城。J 主动参战，离开营地自动移交。",4.7)
	elif _auto_enabled():g.notice("自动哨塔已上线    K 点火    L 齐射    O 移交防守",4.1)
	else:g.notice("冷雾里有脚步声    等尸群接近木桩再按 K 点火",5.0)

func beast_damage(amount):
	if not active or g.cheats[0]:return
	intact=maxf(0.0,intact-clampf(amount,0,25))
	if pulse_t<=0.0:
		pulse_t=3.7
		g.notice("兽群正在破坏军需库    E 下城驰援，J 返回城头",3.1)

func _finish(won,retreat=false):
	var reward=96+mini(watch_count,12)*12+fort_level*13
	reset()
	attack_cd=132 if won else 84
	cooldown=14 if won else 34
	if won:
		watch_count+=1
		g.scrap+=reward
		g.ammo[0]+=78
		g.ammo[1]+=10
		g.ammo[2]+=14
		g.kits+=1
		if g.camp.enabled:
			g.camp.d.spirit=mini(100,int(g.camp.d.spirit)+4)
			g.camp.d.food+=9
		g.points(128)
		g.sound("rank")
		result="长垣守住了    +%d 零件    +1 医疗包    +102 发弹药"%reward
	else:
		if not retreat and g.camp.enabled:g.camp.d.spirit=maxi(0,int(g.camp.d.spirit)-3)
		result="已离开北境战区，守军接防" if retreat else "寒潮突破防线    营地整备 34 秒后可再战"
		g.sound("alarm",-12,.84)
	g.notice(result,5.05)
	if g.has_method("save") and g.health>0:g.save()


func _spawn(i):
	var kind=2 if i%14==9 or i==goal-1 else (1 if i%5==3 else 0)
	g.swarm.spawn(0,kind,91,rng.randf()*TAU)
	var z=g.swarm.live.pop_back()
	var wings=(i%9==2 or i%9==6) and kind!=2
	var x=rng.randf_range(-32.0,32.0)
	var lane=(1 if i%9==2 else -1)
	if wings:x=rng.randf_range(10.2,34.0)*lane
	z.pos=HOME+Vector3(x,.05,-rng.randf_range(87,115))
	z.node.position=z.pos
	z.frost=true
	z.climb=wings
	z.boss=kind==2
	z.stop_x=lane*rng.randf_range(8.39,9.31) if wings else rng.randf_range(-3.7,3.7)
	z.hp=[91.0,80.0,427.0][kind]*(1+minf(.71,watch_count*.055))
	z.speed=[2.77,4.75,2.1][kind]*rng.randf_range(.93,1.11)
	z.max=z.hp
	z.attack=.27
	z.stage=0
	z.ash=0.0
	z.scale_f=1.0
	if kind==2:
		z.scale_f=1.32
		z.mesh.scale*=1.32
		z.height*=1.32
	z.mantle=rng.randf_range(.78,1.24)
	_frost(z)
	targets.append(z)

func _frost(z):
	for m in z.mesh.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var mat=m.get_active_material(i)
			if not mat or not mat is StandardMaterial3D:continue
			var key="frost_"+str(mat.get_instance_id())+("_brute" if z.type==2 else "")
			if not cache.has(key):
				var cold=mat.duplicate()
				cold.albedo_color=Color("8bb7d1" if z.type!=2 else "b6dded")
				cold.rim_enabled=true
				cold.rim=.69
				cold.rim_tint=.61
				cold.roughness=.71
				cold.emission_enabled=true
				cold.emission=Color("133045" if z.type!=2 else "285474")
				cold.emission_energy_multiplier=.36
				cache[key]=cold
			m.set_surface_override_material(i,cache[key])
	if z.type==2:
		var sk=z.mesh.find_child("Skeleton3D",true,false)
		if sk and sk.find_bone("mixamorig_Spine2")!=-1:
			var plate=BoneAttachment3D.new()
			sk.add_child(plate)
			plate.bone_name="mixamorig_Spine2"
			var ice=k.uniform("87c5e7",.26,.26,.27)
			# Some imported rigs carry a baked 1/100 conversion. Compensate only the attachment scale.
			var layer=Node3D.new()
			plate.add_child(layer)
			layer.top_level=false
			layer.scale=Vector3.ONE/maxf(.0001,sk.global_basis.get_scale().x)*z.mesh.scale.x
			for j in range(-4,5):
				k.part(layer,Vector3(.13*j,.25,-.13),Vector3(.165,.43+.05*absf(j),.135),ice,"cone",Vector3(-.47,0,-.14*j))

func hit(z,damage,head=false,auto=false,dot=false):
	if z.hp<=0 or not targets.has(z):return
	if z.get("ward",false):
		relics.shatter(z,damage,self)
		return
	if g.cheats[3] and not dot:damage=maxf(9999,damage)
	z.hp=maxf(0,z.hp-damage)
	if not dot:z.hit=.13
	if not auto:
		g.show_hit(z,roundi(damage),head)
		g.hit_timer=.16
		g.critical=head
		g.kill_mark=z.hp<=0
		g.sound("crit" if head else "hit",-9,.85)
		g.sparks(z.pos+Vector3.UP*z.height*(.88 if head else .59),"8bc2d5",5)
	if z.hp>0:return
	targets.erase(z)
	if not auto:
		g.frags+=1
		if head:g.heads+=1
		g.scrap+=[2,4,11][z.type]
		g.points([10,16,39][z.type]+(6 if head else 0))
	if z.anim:z.anim.pause()
	var body=z.node
	if not is_instance_valid(body):return
	var tw=g.create_tween().set_parallel()
	tw.tween_property(z.mesh,"rotation:x",-1.36,.49).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var y=HOME.y+.17 if z.stage==1 else z.pos.y+.18
	tw.tween_property(body,"position:y",y,.62 if z.stage==1 else .3)
	tw.tween_property(body,"scale",Vector3.ONE*.005,1.1).set_delay(3.46)
	tw.chain().tween_callback(body.queue_free)

func _enemy_step(z,dt):
	var p=z.pos-HOME
	z.hit=maxf(0,z.hit-dt)
	z.stun=maxf(0,z.stun-dt)
	z.attack=maxf(0,z.attack-dt)
	z.ash=maxf(0,z.ash-dt)
	var move=0.0 if g.cheats[4] or z.stun>0 else dt
	var face=Vector3.BACK
	var strike=false
	var next=p
	if z.stage==0:
		if oil_burn>0 and absf(p.z+30)<=3.95:
			if z.ash<=0:
				hit(z,65+fort_level*7,false,true,true)
				if z.hp<=0:return
				z.ash=.33
				g.sparks(z.pos+Vector3.UP*.58,"ffc05a",3)
			move*=.57
		var arrival_z=-7.53 if z.climb else -8.95
		var t=clampf((-p.z-10)/78,0,1)
		var route_x=lerpf(z.stop_x,p.x,t)+sin(z.phase+.67*clock)*minf(1.2,t*2.1)
		var dest=Vector3(route_x,0,arrival_z)
		next=p.move_toward(dest,z.speed*move)
		face=(dest-p).normalized()
		if p.z>=arrival_z-.35 and absf(p.x-z.stop_x)<.54:
			if z.climb:z.stage=1
			else:strike=true
	elif z.stage==1:
		next.y=move_toward(p.y,20.69,move*(2.26 if z.type!=1 else 3.25))
		next.z=-7.53+smoothstep(3.93,5.26,next.y)*1.02+minf(1.73,maxf(0,next.y-19.84)*2.53)
		if next.y>=20.68:z.stage=2
	else:
		var deck=Vector3(z.stop_x,20,-4.44)
		var dest=Vector3(0,20,4.68)
		if local.y>=18 and absf(local.x)<=11 and absf(local.z)<9:
			dest=Vector3(local.x,20,local.z)
			if dest.z< -4.42 and absf(p.x)>4.32:dest.z=-4.4
		if p.y>20.05:next=p.move_toward(deck,move*3.4)
		elif p.distance_to(dest)>1.22:next=p.move_toward(dest,move*z.speed)
		else:strike=true
		face=(dest-p).normalized()
	if p.distance_to(local)<1.79 and z.stage!=1:
		strike=true
		face=(local-p).normalized()
		next=p
	if strike and z.attack<=0 and move>0:
		z.attack=[1.17,.86,1.57][z.type]
		if p.distance_to(local)<1.82:g.wound([10,7,24][z.type])
		elif not g.cheats[0]:intact=maxf(0,intact-[13,9,46][z.type])
		if p.distance_to(local)<27:g.sound("metal",-13,.71 if z.boss else 1.14,z.pos)
		if z.stage==0 and z.boss:
			g.sparks(z.pos+Vector3(0,1.53,.36),"eac18a",6)
			if p.distance_to(local)<29:g.shake=maxf(.021,g.shake)
	if g.cheats[4]:strike=false
	if z.hitting!=strike and z.anim:
		z.hitting=strike
		z.anim.play("Zombie Attack" if strike else "Zombie Reach",.14)
	z.pos=HOME+next
	z.node.position=z.pos
	if face.length_squared()>.02:z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(face.x,face.z),minf(1,dt*9))
	z.mesh.rotation.x=.18+.08*sin(next.y*2.73) if z.stage==1 else -z.hit*1.12
	z.mesh.rotation.z=.072*sin(next.y*3.92+z.phase) if z.stage==1 else 0.0
	if z.anim:z.anim.speed_scale=0.0 if g.cheats[4] and not strike else ([1.54,2.36,1.48][z.type]*z.mantle)

func _fireteam():
	var beasts=_wild()
	if beasts and beasts.raiders()>0 and guard_phase%2==1:
		for z in beasts.targets.duplicate():
			if z.get("raid",false) and z.get("mutant",false) and z.hp>0:
				_guard_shot(4 if z.pos.x<0 else 10,z.body_pos)
				beasts.hit(z,19+fort_level*3.0,false,true)
				return
	if targets.is_empty():return
	var chosen
	var threat=-10000.0
	for z in targets:
		var n=(12 if z.stage==2 else (-8 if z.stage==1 else 0))+z.pos.z-HOME.z+z.type*2.3+rng.randf()*7.26
		if n>threat:
			chosen=z
			threat=n
	if not chosen or chosen.pos.z-HOME.z< -99:return
	var flank=0 if chosen.pos.x<0 else 6
	var idx=flank+(guard_phase/2)%4
	var end=chosen.pos+Vector3.UP*chosen.height*.73
	# The projecting pair cover the blind zone beneath the curtain wall.
	var sentry=12+int(chosen.pos.x>=0)
	for shooter in [idx,sentry,25-sentry,flank,(flank+6)%12]:
		if shooter==casualty or weapon_posts[shooter].get("kneel",0.)>.28:continue
		var from=soldiers[shooter].global_position+Vector3.UP*1.39
		if shooter>=12 and end.z<HOME.z-8.5:from+=Vector3(0,-.51,-.53)
		var delta=end-from
		var dir=delta.normalized()
		if not g.ray(from,dir,delta.length()-.31).is_empty():continue
		_guard_shot(shooter,end)
		hit(chosen,18.0+fort_level*3.0,false,true)
		return
	# Redirect fire to an exposed runner if a closer attacker has reached cover.
	if idx==casualty or weapon_posts[idx].get("kneel",0.)>.28:return
	for exposed in targets:
		if exposed.stage!=0 or exposed.pos.z-HOME.z< -103:continue
		var from=soldiers[idx].global_position+Vector3.UP*1.39
		var point=exposed.pos+Vector3.UP*exposed.height*.65
		if not g.ray(from,from.direction_to(point),from.distance_to(point)-.31).is_empty():continue
		_guard_shot(idx,point)
		hit(exposed,18.0+fort_level*3.0,false,true)
		break

func _bombard(automatic_target=null):
	var from=g.cam.global_position
	var dir=-g.cam.global_basis.z
	var end=from+dir*clampf((from.y-HOME.y)/maxf(.035,-dir.y),8,140)
	if automatic_target!=null:end=automatic_target
	var delta=end-HOME
	if delta.z> -9 or absf(delta.x)>48 or delta.z< -123:
		var nearest
		for z in targets:
			if not nearest or z.pos.z>nearest.pos.z:nearest=z
		end=nearest.pos if nearest else HOME+Vector3(0,0,-38)
	end.y=HOME.y+.13
	end.z=clampf(end.z,HOME.z-120,HOME.z-10)
	end.x=clampf(end.x,-41,41)
	cannon_cd=10.8-.75*fort_level-(2.3 if relics.prizes[0] else 0.0)
	for i in cannons.size():
		var cannon=cannons[i]
		var start=HOME+cannon[1]
		var pos=end+Vector3([-4,1,-1,4][i],0,[-2.5,-4,3,1.8][i])
		var projectile=k.part(root,start-HOME,Vector3.ONE*.32,k.uniform("ff9926",.31,.31,2.31),"ball")
		projectile.visible=false
		round_payloads.append({"node":projectile,"start":start,"end":pos,"t":-i*.127,"flight":.77+pos.distance_to(start)*.006,"shot":false,"cannon":cannon,"automatic":automatic_target!=null})
	if automatic_target==null:g.notice("炮队齐射    /    瞄准地面可指定落点",2.41)

func _ballistics(dt):
	for shot in round_payloads.duplicate():
		shot.t+=dt
		if shot.t<0:continue
		if not shot.shot:
			shot.shot=true
			shot.node.visible=true
			g.sound("boom",-8,.97,shot.start)
			g.sparks(shot.start,"ff9844",8)
			var tube=shot.cannon[0]
			if is_instance_valid(tube):
				var tw=g.create_tween()
				var z=tube.position.z
				tw.tween_property(tube,"position:z",z+.25,.09)
				tw.tween_property(tube,"position:z",z,.43)
		var q=minf(1,shot.t/shot.flight)
		var path=shot.start.lerp(shot.end,q)+Vector3.UP*(q*(1.0-q)*18.0)
		shot.node.position=path-HOME
		if q>=1:
			if shot.automatic:_safe_impact(shot.end)
			else:g.explode(shot.end,.05,1)
			var radius=7.12+fort_level*.51
			for z in targets.duplicate():
				if not z.get("frost",false) or z.get("ward",false) or z.get("revenant",false):continue
				var dist=z.pos.distance_to(shot.end)
				if dist<radius:hit(z,362*(1.0-.62*dist/radius),false,true)
			round_payloads.erase(shot)
			shot.node.queue_free()


func step(dt):
	clock+=dt
	_localize()
	if handover_remaining>0:step_handover(dt)
	if active and (distance>180 or local.y>91.) and (_auto_enabled() or auto_started):
		_transfer(false)
		return
	if distance>334 and active:
		_finish(false,true)
		return
	cooldown=maxf(0,cooldown-dt)
	refill_cd=maxf(0,refill_cd-dt)
	relics.step(dt,self)
	if distance>190 and not active and not nearby:return
	winch_cd=maxf(0,winch_cd-dt)
	pulse_t=maxf(0,pulse_t-dt)
	cannon_cd=maxf(0,cannon_cd-dt)
	oil_burn=maxf(0,oil_burn-dt)
	_weather_tick(dt)
	_controls()
	if absf(local.x)<5.19 and absf(local.z)<1.22 and local.y<9.7 and door.position.y>1.24:
		door.position.y=move_toward(door.position.y,10.3,dt*4.81)
	else:door.position.y=move_toward(door.position.y,height_target,dt*4.81)
	if not active:
		battery.step(dt,self,_auto_enabled(),_auto_tier())
		if handover_remaining>0:return
		if distance<135 and _on_foot() and local.y<37:
			var old=attack_cd
			attack_cd=maxf(0,attack_cd-dt)
			if old>30 and attack_cd<=30:
				_play("summons",-10,.83)
				g.notice("雪原上的雾正在逼近    30 秒后守军将鸣号",4.8)
			if attack_cd<=0 and cooldown<=0:_start(true)
		return
	if g.health<=0:
		_finish(false)
		return
	if distance>145 and _auto_enabled() and not retreat_warning:
		retreat_warning=true
		g.notice("离开营地后守军将自行接防，移交战不发个人奖励。",3.6)
	elif distance>231 and not retreat_warning:
		retreat_warning=true
		g.notice("你正在远离长垣。再前进约 100 米将视为撤退。",4.3)
	elif distance<(135 if _auto_enabled() else 211):retreat_warning=false
	wave_tick+=dt
	_guard_rescue(dt)
	# Three groups fan out from the tree line. Breathers let players use the hoist and resupply.
	var group=floori(float(called)*3/goal)
	var next_call=1.5+group*5.0+called*(.56-.018*mini(watch_count,9))
	if called<goal and wave_tick>=next_call:
		if called%ceili(float(goal)/3)==0 and called>0:g.sound("roar",-7,.69)
		_spawn(called)
		called+=1
	if reinforcement==0 and wave_tick>=25.0:
		reinforcement=1
		if _wild():
			hostile=true
			world.wildlife.raid(HOME+Vector3(16 if watch_count%2==0 else -16,0,28),2+mini(2,watch_count/3))
			g.notice("侧翼有兽群突入    E 下城守住军需库    J 返回城头",4.6)
	for z in targets.duplicate():_enemy_step(z,dt)
	battery.step(dt,self,_auto_enabled(),_auto_tier())
	guard_cd-=dt
	if guard_cd<=0:
		guard_cd=(.47-fort_level*.024)*(1.42 if casualty>=0 else (.61 if rally>0 else 1.0))
		guard_phase+=1
		_fireteam()
	_ballistics(dt)
	if intact<=0:_finish(false)
	elif called>=goal and targets.is_empty() and _riders()==0:_finish(true)

func draw(ui):
	if relics.sector>=0:
		relics.draw(ui,self)
		return
	if distance>154 or not _on_foot():return
	if handover_remaining>0:
		_duty_hud(ui)
		return
	var automatic=_auto_enabled()
	var accent=Color("8fd6fc")
	var muted=Color("b7c8cf")
	var gold=ui.AMBER
	var x=35
	var y=122
	var h=(259 if active else ((188 if relics.prizes.has(true) else 155)+(30 if field_rescues>0 else 0)))+(30 if automatic else 0)
	ui.box(x,y,357,h,Color("07151ee2"))
	ui.box(x,y,3,h,gold if active else accent)
	ui.txt(TITLE,x+17,y+31,21,ui.WHITE)
	ui.txt("第 %02d 次守望"%(watch_count+1) if active else "城防  Lv.%d"%fort_level,x+338,y+30,16,gold if active else accent,ui.cn,2)
	if active:
		var count=targets.size()+goal-called
		ui.txt("防线耐久",x+18,y+62,16,muted)
		ui.bar(x+101,y+49,169,9,intact/_battle_limit(),ui.GREEN if intact>420 else ui.RED)
		ui.txt("%d%%"%ceili(intact*100.0/_battle_limit()),x+338,y+63,17,ui.WHITE,ui.nums,2)
		ui.txt("北坡   %d / %d"%( [count,goal] ),x+18,y+94,17,ui.WHITE)
		ui.txt("内院    %d 只"%_riders() if _riders()>0 else ("守军减员" if casualty>=0 else ("守军已就位" if called<goal else "最后一批")),x+338,y+94,17,ui.RED if _riders()>0 else muted,ui.cn,2)
		ui.box(x+18,y+111,319,1,ui.LINE)
		ui.txt("K   点燃油沟",x+18,y+140,17,ui.WHITE)
		ui.txt("燃烧中  %.1f s"%oil_burn if oil_burn>0 else ("∞" if g.cheats[1] else "燃油 × %d"%oil),x+338,y+140,17,gold,ui.cn,2)
		ui.txt("L   瞄准地面齐射",x+18,y+171,17,ui.WHITE)
		ui.txt("就绪" if cannon_cd<=0 else "装填  %.1f s"%cannon_cd,x+338,y+171,17,ui.GREEN if cannon_cd<=0 else muted,ui.cn,2)
		_rescue_hud(ui,x,y,accent)
		var line="J   返回城头" if local.y<18 or absf(local.x)>21 else "留意墙沿攀爬者和内院兽群"
		if auto_started:line="J   主动参战    ·    离开时守军接防"
		elif automatic:line="J   返回城头    ·    O   移交防守"
		ui.txt(line,x+18,y+238,16,accent)
	else:
		ui.txt("换防中    %d 秒"%ceili(cooldown) if cooldown>0 else "J   点燃烽火，召集守军",x+18,y+65,18,gold)
		ui.txt("下一次寒潮   %d 秒"%ceili(attack_cd) if distance<135 else "进入营地开始守望",x+18,y+98,17,muted)
		ui.txt("已守住 %d 次    ·    军需库可加固城防"%watch_count,x+18,y+132,16,ui.WHITE)
		if field_rescues>0:ui.txt("累计救回 %d 名守军"%field_rescues,x+18,y+h-21-(30 if automatic else 0),16,ui.GREEN)
		if relics.prizes.has(true):
			var buffs=[]
			if relics.prizes[0]:buffs.append("霜刃  装填 −2.3 秒")
			if relics.prizes[1]:buffs.append("夜锤  燃油 +1")
			ui.txt("    ·    ".join(buffs),x+18,y+164,16,accent)
	if automatic:
		ui.txt("自动哨塔  T%d"%_auto_tier(),x+18,y+h-19,16,ui.GREEN)
		ui.txt("追踪  %d / 6"%battery.tracking if active else "O   管理守备",x+338,y+h-19,16,muted,ui.cn,2)
	if hint!="" and not g.ads:
		var title="E     "+hint
		var width=ui.cn.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+36
		var h_y=603 if g.reload_time>0 or (_wild() and world.wildlife.warning_time>0) else 522
		ui.box(800-width*.5,h_y,width,36,ui.BG)
		ui.txt(title,800,h_y+24,17,ui.GREEN,ui.cn,1)

func _winter_pine(name):
	# Preserve the world tree and replace just this area's leaf surface.
	var tree=load(name).duplicate()
	if tree.get_surface_count()<2:return tree
	var leaves=tree.surface_get_material(1)
	if not leaves is StandardMaterial3D or not leaves.albedo_texture:return tree
	var snow=ShaderMaterial.new()
	var s=Shader.new()
	s.code="""
shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform sampler2D needles : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 branch;
void vertex(){
	branch=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=sin(TIME*.91+branch.x*.24+branch.z*.36)*.043;
	VERTEX.x+=wind*smoothstep(3.,12.,VERTEX.y);
}
void fragment(){
	vec4 f=texture(needles,UV);
	ALPHA=f.a;
	ALPHA_SCISSOR_THRESHOLD=.38;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	float luma=dot(f.rgb,vec3(.24,.66,.1));
	float clump=sin(branch.y*3.2+branch.x*.77+branch.z)*.5+.5;
	float ice=smoothstep(.06,.35,luma+.16*clump);
	float shade=.61+.39*clamp(COLOR.g,0.,1.);
	vec3 pine=f.rgb*vec3(.29,.43,.52)*shade;
	vec3 powder=vec3(.42,.52,.61)*(.48+.52*clump)*shade;
	ALBEDO=mix(pine,powder,ice*.84);
	ROUGHNESS=.9;
	SPECULAR=.17;
}
"""
	snow.shader=s
	snow.set_shader_parameter("needles",leaves.albedo_texture)
	tree.surface_set_material(1,snow)
	return tree

func _pines(pos,count):
	var name=SHARED+"grove_3.res"
	if not ResourceLoader.exists(name):return
	if not cache.has(name):cache[name]=_winter_pine(name)
	if not cache[name]:return
	var forest=MultiMesh.new()
	forest.transform_format=MultiMesh.TRANSFORM_3D
	forest.mesh=cache[name]
	forest.instance_count=count
	for i in count:
		var s=rng.randf_range(.62,1.42)
		var d=Vector3(rng.randf_range(-7.2,7.2),-s*.17,rng.randf_range(-6,6))
		var b=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled_local(Vector3(s,s*rng.randf_range(.85,1.25),s))
		forest.set_instance_transform(i,Transform3D(b,d))
		if absf(pos.x)<130:k.solid(pos+d+Vector3.UP*2.5,Vector3(.44,5,.44))
	var patch=MultiMeshInstance3D.new()
	patch.multimesh=forest
	root.add_child(patch)
	patch.position=pos
	patch.visibility_range_end=514 if g.fast else 835
	patch.visibility_range_end_margin=18

# A single heavy can throw a shard per watch. A clear shot during the wind-up prevents the casualty.
func _kneel(index,t):
	var post=weapon_posts[index]
	soldiers[index].position=post.anchor+Vector3(0,-.456,.46)*t
	for part in post.legs:
		post.rig.set_bone_pose_rotation(part[0],Quaternion(part[1],part[3]*t)*part[2])

func _clear_shard():
	if is_instance_valid(ice_shard):ice_shard.queue_free()
	ice_shard=null
	frost_thrower=null
	threatened=-1
	charge=0.0
	arc_time=0.0

func _reset_watch_post():
	_clear_shard()
	tried_throw=false
	casualty=-1
	aid_elapsed=-1.
	aid_kit=false
	rally=0.
	for i in [0,6]:
		var post=weapon_posts[i]
		post.hold=0.
		post.pitch=.04
		post.kick=0.
		post.kneel=0.
		post.band.visible=false
		_kneel(i,0.)

func _side(index):
	return "西侧" if index==0 else "东侧"

func _guard_rescue(dt):
	rally=maxf(0,rally-dt)
	if casualty>=0:
		if aid_elapsed>=0:_treat(dt)
		return
	if not tried_throw and wave_tick>=11. and not g.cheats[4]:
		for z in targets:
			if z.get("boss",false) and z.hp>0 and z.stun<=0 and z.pos.z>HOME.z-99. and z.pos.z<HOME.z-23.:
				frost_thrower=z
				threatened=0 if z.pos.x<0 else 6
				tried_throw=true
				charge=2.65
				ice_shard=k.part(root,z.pos-HOME+Vector3.UP*z.height,Vector3(.68,1.52,.61),k.mats.geode0,"geode")
				g.sound("roar",-7,.78)
				g.notice("重型感染者正在蓄力，击倒投掷者保护"+_side(threatened)+"守军",2.6)
				break
	if threatened<0:return
	if charge>0:
		var z=frost_thrower
		if z.hp<=0 or not is_instance_valid(z.node) or not targets.has(z):
			_clear_shard()
			rally=8.
			g.sound("ping",-7,1.26)
			g.notice("投掷被打断    守军加速射击 8 秒",3.5)
			return
		var delta=0. if g.cheats[4] else dt
		charge=maxf(0,charge-delta)
		z.stun=maxf(z.stun,.09)
		launch=z.pos-HOME+Vector3(-.42,z.height*(.68+.31*(1.-charge/2.65)),.19)
		ice_shard.position=launch
		ice_shard.rotation.z=charge-.54
		if charge<=0:
			arc_time=0.
			frost_thrower=null
			g.sound("roar",-10,1.22)
		return
	arc_time+=dt
	var t=minf(1.,arc_time/1.53)
	var end=soldiers[threatened].position+Vector3.UP*1.27
	var p=launch.lerp(end,t)+Vector3.UP*43.*t*(1.-t)
	ice_shard.position=p
	ice_shard.rotation.x=t*13.5
	if t<1.:return
	casualty=threatened
	weapon_posts[casualty].hold=0.
	_clear_shard()
	g.sparks(HOME+end,"94e7fa",18)
	g.sound("break",-3,.91,HOME+end)
	g.sound("pain",-9,.73,HOME+end)
	g.notice(_side(casualty)+"炮位有人倒下，靠近按 E 包扎。守军火力下降。",4.4)

func _close_to_guard():
	if casualty<0 or not _on_foot():return false
	var pos=soldiers[casualty].global_position
	if g.player.position.distance_squared_to(pos)>2.75*2.75:return false
	var hand=pos+Vector3.UP*1.04
	var eye=g.cam.global_position
	return g.ray(eye,eye.direction_to(hand),maxf(.01,eye.distance_to(hand)-.16)).is_empty()

func _begin_aid():
	if aid_elapsed>=0:
		_cancel_aid()
		return
	if g.shot_time>0 or g.reload_time>0 or (g.camp.enabled and g.camp.packs.timer>0):
		g.notice("先停止射击、装填或使用物品",1.7)
		return
	aid_kit=g.kits>0 or g.cheats[1]
	aid_duration=2.4 if aid_kit else 5.5
	aid_health=g.health
	aid_elapsed=0.
	g.sound("load",-8,.71)
	g.notice("留在伤员身边。开火、受伤或离开会中断包扎。",2.3)

func _cancel_aid():
	if casualty>=0:weapon_posts[casualty].band.visible=false
	aid_elapsed=-1.
	g.notice("包扎中断，未消耗医疗包",2.)
	g.sound("click",-6,.87)

func _treat(dt):
	if not _close_to_guard() or g.shot_time>0 or g.reload_time>0 or g.health<aid_health or (g.camp.enabled and g.camp.packs.timer>0):
		_cancel_aid()
		return
	if aid_kit and not g.cheats[1] and g.kits<=0:
		_cancel_aid()
		return
	aid_elapsed+=dt
	var band=weapon_posts[casualty].band
	if aid_elapsed>=.38:
		band.visible=true
		band.scale.y=clampf(aid_elapsed/aid_duration,.22,1.)
	if aid_elapsed<aid_duration:return
	band.scale.y=1.
	if aid_kit and not g.cheats[1]:g.kits-=1
	var flank=_side(casualty)
	aid_elapsed=-1.
	casualty=-1
	field_rescues+=1
	rally=14.
	guard_cd=0.
	g.sound("ping",-5,1.09)
	g.notice(flank+"守军重新上岗    全队加速射击 14 秒",3.5)
	_controls()

func _rescue_hud(ui,x,y,accent):
	var words="守军待命    ·    优先击倒投掷者"
	var col=accent
	var point=null
	var marker=""
	if casualty>=0:
		point=soldiers[casualty].global_position+Vector3.UP*1.42
		marker="救援   %d m"%maxi(1,roundi(soldiers[casualty].global_position.distance_to(g.player.position)))
		words=_side(casualty)+"伤员    ·    靠近按 E 救援"
		col=ui.RED
		if aid_elapsed>=0:
			col=ui.GREEN
			words="包扎中    %.1f 秒"%maxf(0,aid_duration-aid_elapsed)
			ui.bar(x+176,y+195,159,8,aid_elapsed/aid_duration,col)
	elif threatened>=0:
		words="瞄准投掷者    %.1f 秒"%charge if charge>0 else "冰锥正飞向"+_side(threatened)+"炮位"
		col=ui.AMBER
		if charge>0:
			point=ice_shard.global_position+Vector3.UP*1.69
			marker="投掷者"
	elif rally>0.:
		words="并肩作战    ·    加速射击  %.1f 秒"%rally
		col=ui.GREEN
	elif tried_throw:words="全员在岗    ·    守军火力正常"
	ui.txt(words,x+18,y+205,16,col)
	if point==null or g.cam.is_position_behind(point):return
	var p=g.cam.unproject_position(point)-(ui.size-Vector2(1600,900))*.5
	if p.x<112 or p.x>1488 or p.y<121 or p.y>712:return
	if p.x<447 and p.y<392:return
	if aid_elapsed>=0 or (g.ads and casualty>=0):return
	ui.box(p.x-61,p.y-27,122,25,ui.BG)
	ui.txt(marker,p.x,p.y-8,15,col,ui.cn,1)
	ui.draw_circle(p,3.4,col)

func _safe_impact(p):
	# The normal explosion also touches wildlife. Automated rounds only affect the siege array in _ballistics.
	g.sound("boom",-5,.91,p)
	g.sparks(p+Vector3.UP*.81,"ffae57",13)
	if g.has_method("blast_plume"):g.blast_plume(p)
	var burst=OmniLight3D.new()
	root.add_child(burst)
	burst.global_position=p+Vector3.UP*1.35
	burst.light_color=Color("ff973e")
	burst.omni_range=13.
	burst.light_energy=10.
	var fade=g.create_tween()
	fade.tween_property(burst,"light_energy",0.,.41)
	fade.tween_callback(burst.queue_free)

func _duty_snapshot():
	if handover_remaining<=0:return {}
	return {"left":handover_remaining,"time":handover_duration,"start":handover_start,"end":handover_end}

func _duty_plan():
	# A deterministic projection based on what's actually left at the gate. Reloading never rolls a new result.
	var reserve=maxi(0,goal-called)
	var pressure=reserve*1.18
	for z in targets:
		if not z.get("frost",false) or z.hp<=0:continue
		var proximity=1.53 if z.stage>0 else lerpf(1.29,.9,clampf((HOME.z-z.pos.z)/101.,0.,1.))
		pressure+=clampf(z.hp/100.,.34,5.8)*proximity
	pressure+=_riders()*2.32
	if reinforcement==0:pressure+=4.51
	var start=clampf(intact/_battle_limit(),0.,1.)
	var defense=1.+_auto_tier()*.22+fort_level*.137+mini(oil,5)*.049
	if casualty>=0:defense-=.14
	if rally>0:defense+=.14
	if cannon_cd<=0:defense+=.063
	var cost=pressure*.00862*(1.+minf(.68,watch_count*.055))/maxf(.66,defense)
	if g.cheats[0]:cost=0.
	var duration=clampf(11.+pressure*.71+reserve*.16-_auto_tier()*2.,12.,87.)
	return {"left":duration,"time":duration,"start":start,"end":maxf(0.,start-cost)}

func _restore_duty(data):
	handover_duration=clampf(float(data.get("time",0.)),0.,87.)
	handover_remaining=clampf(float(data.get("left",0.)),0.,handover_duration)
	handover_start=clampf(float(data.get("start",1.)),0.,1.)
	handover_end=clampf(float(data.get("end",1.)),0.,handover_start)
	handover_status="守军接防中" if handover_remaining>0 else ""

func delegate_watch()->bool:
	if not _auto_enabled():
		g.notice("请在管理面板开启长垣自动防守")
		return false
	if not active:
		g.notice("守军已经接防" if handover_remaining>0 else "当前没有可移交的守望")
		return false
	_transfer(true)
	return true

func _transfer(ordered):
	var plan=_duty_plan()
	reset()
	_restore_duty(plan)
	attack_cd=132.
	cooldown=0.
	_localize()
	g.notice(("已移交守军" if ordered else "已离开长垣，守军接防")+"    约 %d 秒后结算，不发个人奖励"%ceili(handover_remaining),4.1)
	if g.has_method("save") and g.health>0:g.save()

func step_handover(dt):
	if handover_remaining<=0:return
	handover_remaining=maxf(0.,handover_remaining-maxf(0.,dt))
	if handover_remaining>0:return
	# Never pay experience, scrap, ammunition or personal watch credit for an off-site defence.
	var held=handover_end>.001
	if held:
		delegated_wins+=1
		handover_status="驻军守住长垣    防线剩余 %d%%"%ceili(handover_end*100.)
	else:
		delegated_losses+=1
		handover_status="长垣防线失守    驻军已撤至营地整备"
	attack_cd=132. if held else 84.
	cooldown=14. if held else 34.
	if not relics.fight and not g.ads and g.msg_time<=0:g.notice("守军战报    "+handover_status,4.3)
	if g.has_method("save") and g.health>0 and not relics.fight:g.save()

func _duty_hud(ui):
	var x=35
	var y=122
	var w=357
	var t=1.-handover_remaining/maxf(.01,handover_duration)
	var condition=lerpf(handover_start,handover_end,t)
	ui.box(x,y,w,159,Color("07151ee2"))
	ui.box(x,y,3,159,ui.AMBER)
	ui.txt(TITLE,x+17,y+31,21,ui.WHITE)
	ui.txt("守军接防    %d 秒"%ceili(handover_remaining),x+338,y+30,16,ui.AMBER,ui.cn,2)
	ui.txt("防线耐久",x+18,y+65,16,ui.ASH)
	ui.bar(x+100,y+53,168,9,condition,ui.GREEN if condition>.32 else ui.RED)
	ui.txt("%d%%"%ceili(condition*100.),x+338,y+65,17,ui.WHITE,ui.nums,2)
	ui.txt("可自由探索    ·    本轮不发个人奖励",x+18,y+99,16,ui.WHITE)
	ui.txt("驻军已守住 %d 次    ·    失守 %d 次"%[delegated_wins,delegated_losses],x+18,y+132,16,Color("8fd6fc"))
