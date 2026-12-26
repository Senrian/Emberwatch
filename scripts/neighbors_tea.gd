extends RefCounted

# Enamel mug and hands are animated together. A sip is anchored to the
# performer's mouth, keeping the rim in contact during a nod or idle sway.
var node=Node3D.new()
var steam
var actor
var hands
var hue
var amount=.0
var smooth=.0
var sipping=.0

func _init(kit,person,controller,color):
	actor=person
	hands=controller
	hue=color
	actor.add_child(node)
	node.name="HeatedEnamel"
	node.visible=false
	var mat=kit.uniform(hue,.183,.316)
	var dark=kit.uniform("342c24",.424,.261)
	var ivory=kit.uniform("e5d7b9",.163,.342)
	var strip=kit.uniform("c5a16b",.479,.248)
	var drink=kit.uniform("572611",.091,.113)
	kit.part(node,Vector3(.0,-.007,.0),Vector3(.111,.106,.111),mat,"round")
	kit.part(node,Vector3(.0,-.048,.0),Vector3(.113,.004,.113),strip,"round")
	kit.part(node,Vector3(.0,-.052,.0),Vector3(.112,.002,.112),dark,"round")
	kit.part(node,Vector3(.0,.044,.0),Vector3(.114,.006,.114),ivory,"round")
	kit.part(node,Vector3(.0,.047,.0),Vector3(.117,.004,.117),dark,"round")
	kit.part(node,Vector3(.0,.049,.0),Vector3(.103,.003,.103),drink,"round")
	var ring=TorusMesh.new()
	ring.inner_radius=.031
	ring.outer_radius=.042
	ring.rings=22
	ring.ring_segments=8
	var handle=MeshInstance3D.new()
	node.add_child(handle)
	handle.position=Vector3(-.061,-.004,.0)
	handle.rotation.x=PI*.5
	handle.mesh=ring
	handle.material_override=mat
	for m in node.get_children():
		m.visibility_range_end=14.2
		m.visibility_range_end_margin=1.93
	steam=GPUParticles3D.new()
	steam.emitting=false
	steam.amount=9
	steam.position=Vector3(.0,.061,.0)
	steam.lifetime=.962
	steam.draw_pass_1=QuadMesh.new()
	steam.draw_pass_1.size=Vector2(.098,.098)
	steam.cast_shadow=0
	steam.visibility_aabb=AABB(Vector3(-.51,-.27,-.56),Vector3(1.12,1.118,1.064))
	var haze=ShaderMaterial.new()
	haze.shader=preload("res://scripts/alpine_mist.gdshader")
	steam.draw_pass_1.material=haze
	var flow=ParticleProcessMaterial.new()
	flow.direction=Vector3(.05,.978,.0)
	flow.spread=12.18
	flow.initial_velocity_min=.196
	flow.initial_velocity_max=.283
	flow.gravity=Vector3(.056,.073,.017)
	flow.scale_min=.683
	flow.scale_max=1.12
	var alpha=Gradient.new()
	alpha.offsets=PackedFloat32Array([.0,.123,.453,1.])
	alpha.colors=PackedColorArray([Color(1.,1.,.97,.0),Color(.98,.98,1.,.29),Color(.961,.961,1.,.21),Color(.916,.937,.98,.0)])
	var texture=GradientTexture1D.new()
	texture.gradient=alpha
	flow.color_ramp=texture
	steam.process_material=flow
	node.add_child(steam)

func lower():
	node.visible=false
	steam.emitting=false
	sipping=.0
	amount=.0
	smooth=.0

func start(dt,t,on,rest,sip,detail):
	if not detail:
		if node.visible:lower()
		return
	amount=move_toward(amount,1. if on else .0,dt*2.719)
	var slurp=rest and sip
	smooth=move_toward(smooth,1. if slurp else .0,dt*(.931 if slurp else 1.029))
	sipping=smoothstep(.0,1.,smooth)
	steam.emitting=on and sipping<.91
	node.visible=amount>.091
	if amount<.001:return
	var weight=smoothstep(.0,.94,amount)
	# Start at waist height. Avoid popping through the face when lowering.
	var eye=hands.sk.get_bone_global_pose(hands.head)
	var chin=actor.to_local(hands.sk.global_transform*eye.origin)
	var toast=Vector3(chin.x-.014,chin.y+.021,chin.z+.193)
	var origin=Vector3(-.283,.863,.155).lerp(Vector3(-.126,1.19+.014*sin(2.43*t),.328),weight)
	var goal=origin.lerp(toast,sipping)
	goal.z+=.058*sin(sipping*PI)
	node.position=goal
	node.rotation.x=-.422*sipping
	node.scale=Vector3.ONE*(.715+.285*weight)
	var right=node.transform*Vector3(-.124,-.014,-.047)
	hands.reach(0,actor.to_global(right),weight,Vector3(.687,.132,.718))
	if rest or sipping>.012:
		var left=node.transform*Vector3(.126,-.021,-.028)
		hands.reach(1,actor.to_global(left),weight,Vector3(-.643,.06,.871))
	hands.follow(actor.to_global(Vector3(.0,1.312+.378*sipping,1.823)),weight*.817)
