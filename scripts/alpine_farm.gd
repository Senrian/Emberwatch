extends RefCounted

# Cow coordinates use the imported mesh's metre-scale rest space (+Z muzzle).
# The neck collar follows the same flexion as the shader, while its clapper
# and bell swing independently around the vertical.
const STALL=[Vector3(-1.527,.0,-.464),Vector3(-6.991,.0,-1.247),Vector3(-12.257,.0,-1.861)]
const ANGLES=[-.736,-.771,.419]
const COLLAR=Vector3(-.029,1.041,.598)
const PIVOT=Vector3(-.077,1.054,.364)
var owner
var town
var cows=[]
var k
var rand=RandomNumberGenerator.new()

func _init(system,village):
	owner=system
	town=village
	k=town.k
	rand.seed=541588
	for i in 3:_milker(i)
	for i in 3:_rack(i)
	k.at()
	town.flush(171.)

func _milker(i):
	var p=STALL[i]
	var base=Node3D.new()
	base.position=p
	base.rotation.y=ANGLES[i]
	town.root.add_child(base)
	var model=load("res://assets/alpine/bellcow.glb").instantiate()
	base.add_child(model)
	var mesh=model.find_children("*","MeshInstance3D",true,false)[0]
	mesh.visibility_range_end=158.
	mesh.extra_cull_margin=.671
	var original=mesh.get_active_material(0)
	var coat=ShaderMaterial.new()
	coat.shader=preload("res://scripts/alpine_cow.gdshader")
	coat.set_shader_parameter("coat",original.albedo_texture)
	coat.set_shader_parameter("pattern",float(i))
	mesh.material_override=coat
	var harness=Node3D.new()
	base.add_child(harness)
	harness.position=COLLAR
	var strap=town.arc(harness,Vector3.ZERO,.168,.032,k.uniform(["844733","356754","90452e"][i],.237,.613),28)
	strap.rotation=Vector3(1.229,.0,.0)
	strap.scale.z=1.476
	var chime=town.bell(harness,Vector3(.0,-.235,.083),.64)
	var tone=[.967,1.184,1.316][i]
	var tag=k.part(harness,Vector3(.0,-.208,.093),Vector3(.065,.081,.038),k.uniform("a77a41",.644,.419))
	tag.visibility_range_end=32.
	var body=StaticBody3D.new()
	base.add_child(body)
	k.solid(Vector3(-.064,.622,-.216),Vector3(.607,1.271,1.498),body)
	k.solid(Vector3(.017,.749,.716),Vector3(.522,.841,.596),body)
	k.at(p,ANGLES[i])
	town.point("cow",i,Vector3(.06,1.035,.376),2.581,-.218)
	k.at()
	town.prop("+wooden_bucket_02",p+Vector3(-.981,.0,-.285),.117+i*.734,.93)
	var full=k.part(town.root,p+Vector3(-.981,.183,-.285),Vector3(.34,.018,.34),k.uniform("f5dfc6",.0,.36),"round")
	full.visible=false
	cows.append({"base":base,"harness":harness,"voice":tone,"mat":coat,"chime":chime,"full":full,
		"angle":.0,"yaw":.0,"helper":null,"pet":.0,"bell":.0,"last":-9.,"seed":.57+i*2.281})

func _rack(i):
	var p=STALL[i]+Vector3(1.527,.0,.062)
	k.at(p,.251)
	var c="986b42"
	for end in [-1.,1.]:
		for s in [-1.,1.]:
			town.rod(Vector3(s*.517,.0,end*.331),Vector3(s*.513,.874,-end*.357),.088,c)
		town.timber(Vector3(.0,.829,end*.364),Vector3(1.286,.078,.086),"b57f4d","plank")
		town.timber(Vector3(.0,.461,end*.117),Vector3(1.331,.084,.089),"855932","plank")
		for n in 8:
			var x=(n-3.5)*.147
			town.rod(Vector3(x,.459,end*.115),Vector3(x,.845,end*.367),.036,"b99865","plank")
	town.timber(Vector3(.0,.646,.0),Vector3(1.164,.456,.451),"ac8336","plank")
	for j in 314:
		var x=rand.randf_range(-.535,.535)
		var z=rand.randf_range(-.233,.233)
		var y=rand.randf_range(.677,.859)-.077*absf(x)
		var a=Vector3(x,y,z)
		var b=Vector3(x+rand.randf_range(-.316,.317),rand.randf_range(.848,1.084),z+rand.randf_range(-.154,.146))
		var tint=["d3ab60","f2d899","afbc74","a18853","d1af67","bad389"][j%6]
		var bend=a.lerp(b,.463)+Vector3.UP*rand.randf_range(.016,.137)
		town.rod(a,bend,rand.randf_range(.006,.014),tint,"plank")
		town.rod(bend,b,rand.randf_range(.004,.009),tint,"oak")
	k.solid(Vector3(.0,.478,.0),Vector3(1.253,.904,.651))
	town.point("hay",i,Vector3(.0,.968,.037),1.763,.033)
	town.timber(Vector3(.0,.677,.392),Vector3(.886,.208,.058),"594027","plank")
	town.placard(owner.HERD[i]+"   ·   苜蓿",Vector3(.0,.683,.428),.129,"ffedbd",.0,true)
	k.at()

func pet(i,seconds):
	var c=cows[i]
	c.pet=seconds
	c.bell=1.14
	c.last=owner.clock
	owner.sound("bronze",-13.,c.voice,c.base.global_position+Vector3.UP*.861)

func step(dt,p):
	for i in 3:
		var c=cows[i]
		var time=owner.clock+c.seed
		c.full.visible=owner.milking[i]==owner.w.night_count
		c.pet=maxf(.0,c.pet-dt)
		c.bell=maxf(.0,c.bell-dt)
		var rel=c.base.to_local(p)
		var near=rel.length_squared()<12.21
		var chewing=owner.chewing[i]>.0
		var grass=smoothstep(-.16,.722,sin(time*.418+c.seed))
		var nod=.021*sin(time*1.413)+.036*cos(time*.73)
		var pitch=.183+.813*grass+nod
		var heading=-.431+.171*sin(time*.491)
		if near or c.pet>.0:
			pitch=-.037+nod
			heading=clampf(atan2(rel.x,rel.z)-.641,-1.132,.362)
		if c.helper!=null and not near:
			var friend=c.base.to_local(c.helper)
			pitch=-.081+nod
			heading=clampf(atan2(friend.x,friend.z)*.31,-.386,.421)
		c.helper=null
		if chewing:
			pitch=.661+.103*sin(time*4.171)
			heading=.136
		if c.pet>.0:pitch+=sin(c.pet*7.83)*.168
		var damping=1.-exp(-3.04*dt)
		var old=c.angle
		c.yaw=lerpf(c.yaw,heading,damping)
		c.angle=lerpf(c.angle,pitch,damping)
		var rate=absf(old-c.angle)/maxf(dt,.001)
		if rate>.37 and owner.clock-c.last>7.683 and rel.length_squared()<35.*35.:
			owner.sound("bronze",-23.,c.voice,c.base.global_position+Vector3.UP*.8)
			c.bell=.72
			c.last=owner.clock
		c.mat.set_shader_parameter("pose",Vector3(c.yaw,c.angle,time))
		var flex=smoothstep(.341,.816,COLLAR.z)
		var turn=Basis(Vector3.UP,c.yaw*flex)*Basis(Vector3.RIGHT,c.angle*flex)
		c.harness.transform=Transform3D(turn,PIVOT+turn*(COLLAR-PIVOT))
		c.chime.rotation=Vector3(-c.angle*flex*.897+.186*sin(c.bell*9.)*c.bell,.0,.04*sin(time*2.17)+.479*c.bell*sin(c.bell*7.34))
