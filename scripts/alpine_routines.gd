extends RefCounted

const Mug=preload("res://scripts/neighbors_tea.gd")
var tea
var pail
var pail_w=.0
var leaflet
var leaflet_w=.0
var hands
var site
var duty
var work=.0
var ladle
var actor
var actor_id

func _init(town,n):
	site=town
	actor=n.actor
	actor_id=n.id
	hands=n.hands
	duty=n.route
	var k=town.k
	if n.id!=6:tea=Mug.new(k,actor,hands,["80392b","486057","24523e","285773","943f26","3d4c4e"][n.id])
	if n.id==5:
		pail=Node3D.new()
		actor.add_child(pail)
		pail.visible=false
		k.model("+wooden_bucket_02",Vector3.ZERO,.639,Vector3.ONE*.733,26.,pail)
		var arc=town.arc(pail,Vector3(.0,.161,.0),.136,.011,k.uniform("665744",.611,.431),24)
		arc.rotation.x=PI*.5
		arc.scale.y=1.24
		arc.scale.z=1.284
		k.part(pail,Vector3(.0,.338,.0),Vector3(.021,.116,.021),k.uniform("89633b"),"round",Vector3(.0,.0,PI*.5))
		k.part(pail,Vector3(.0,.192,.0),Vector3(.224,.014,.224),k.uniform("e9e0b9",.0,.35),"round")
	if n.id in [3,4]:
		leaflet=Node3D.new()
		actor.add_child(leaflet)
		leaflet.visible=false
		for s in [-1.,1.]:
			var npage=Node3D.new()
			leaflet.add_child(npage)
			npage.rotation.z=s*.172
			k.part(npage,Vector3(s*.091,.0,.0),Vector3(.182,.009,.244),k.uniform("54331e"))
			k.part(npage,Vector3(s*.089,.007,.0),Vector3(.177,.01,.237),k.uniform("d3bf9a"))
			for i in 7:
				var l=.079+.046*absf(sin(i*1.681))
				k.part(npage,Vector3(s*.088,.014,(i-3)*.027),Vector3(l,.001,.003),k.uniform("4d4536"))
	if n.id in [0,2]:
		ladle=Node3D.new()
		actor.add_child(ladle)
		ladle.visible=false
		k.part(ladle,Vector3.UP*.34,Vector3(.029,.679,.032),k.uniform("955832"),"round")
		k.part(ladle,Vector3(.0,.03,.0),Vector3(.091,.173,.034),k.uniform("b57442"),"ball")

func _carry(w,tempo,t):
	if not pail:return
	pail_w=move_toward(pail_w,1. if duty.carry and not w else .0,tempo*2.71)
	pail.visible=pail_w>.023
	if not pail.visible:return
	var lift=smoothstep(.0,1.,pail_w)
	var grip=Vector3(-.386,.677+.219*lift+.019*sin(9.142*t),.166+.067*sin(t*4.1)*duty.speed)
	var hand=actor.to_global(grip+Vector3(.0,.0,-.044))
	hands.reach(0,hand,lift,Vector3(.214,-.32,1.))
	pail.rotation.x=-.116*sin(4.1*t)*duty.speed
	pail.position=actor.to_local(hands.hand(0))+Vector3(.0,.0,.047)-pail.basis*Vector3(.0,.339,.0)
	pail.scale=Vector3.ONE*(.771+.229*lift)

func _inspect(w,dt,t):
	if not leaflet:return
	var reads=duty.task=="check" and not w and duty.wait>.714
	leaflet_w=move_toward(leaflet_w,1. if reads else .0,dt*1.91)
	leaflet.visible=leaflet_w>.022
	if not leaflet.visible:return
	var factor=smoothstep(.0,1.,leaflet_w)
	leaflet.position=Vector3(.0,.829+.402*factor,.298+.056*factor)
	leaflet.rotation=Vector3(-.43-.042*sin(1.737*t),.044*cos(1.781*t),.041*sin(2.16*t))
	leaflet.scale=Vector3(.198+.802*factor,1.,1.)
	for side in 2:
		var s=side*2.-1.
		var p=leaflet.to_global(Vector3(.214*s,.005,-.027))
		hands.reach(side,p,factor,Vector3(-s*.524,.109,.823))
	hands.follow(leaflet.global_position,.952*factor)

func _tend(w,dt,t):
	if actor_id!=2:return
	var pet=duty.task=="tend" and not w
	work=move_toward(work,1. if pet else .0,dt*2.21)
	if work>.01:
		var cow=site.owner.farm.cows[0]
		var head=cow.base.to_global(Vector3(-.126,1.29+.025*sin(t*4.87),.906+.121*sin(t*4.977)))
		cow.helper=actor.global_position
		hands.lean(.417+.057*sin(t*4.977),.153,work)
		hands.follow(head,work*.862)
		hands.reach(0,head,work,Vector3(.271,-.273,.933))

func _dairy(w,dt,t):
	if not ladle:return
	var home=site.home
	var cook=site.owner.kettles[site.id]<.0 and duty.task=="cheese" and not duty.tea and not w and duty.wait>.352
	duty.work=move_toward(duty.work,1. if cook else .0,dt*2.271)
	var v=smoothstep(.0,.957,duty.work)
	ladle.visible=v>.069
	site.dairy_shift=ladle.visible
	if not ladle.visible:return
	var centre=site.origin+home*Vector3(-2.488,1.221,.031)
	var pitch=t*2.138
	var near=centre+home.basis*Vector3(.342+.076*cos(pitch),.086,.343+.061*sin(pitch))
	hands.lean(.291+.034*sin(pitch),.0,v)
	hands.follow(centre,.824*v)
	hands.reach(0,near,v,Vector3(.082,-.187,.972))
	var grip=hands.hand(0)+actor.global_basis*Vector3(.0,-.039,.047)
	var tip=centre+home.basis*Vector3(.252*cos(pitch),-.133,.24*sin(pitch))
	var axis=grip-tip
	ladle.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1.,axis.length()/.571,1.)),tip)

func apply(n,dt,t,busy,detailed):
	if n.id==6:return
	var rest=duty.speed<.081 and not duty.moving()
	var w=busy or not detailed
	_carry(w,dt,t)
	_inspect(w,dt,t)
	_tend(w,dt,t)
	_dairy(w,dt,t)
	var sip=fposmod(t+n.seed,9.47)<2.43
	tea.start(dt,t,duty.tea and not w,rest,sip,detailed)
