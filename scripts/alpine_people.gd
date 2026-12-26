extends RefCounted

# Existing rigs are dressed locally; only the two inhabitants of a nearby
# hamlet and the local baker are animated. Nearby coworkers exchange remarks.
class Tailor:
	extends "res://scripts/neighbors_coat.gd"
	func _jacket(outfit):
		var format=outfit.mesh.surface_get_format(0)
		if format & (Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3):
			# Preserve the packed skinning and extra UV streams in this outfit.
			var cloth=ShaderMaterial.new()
			cloth.shader=preload("res://scripts/alpine_linen.gdshader")
			var fabric=outfit.get_active_material(0)
			cloth.set_shader_parameter("original",fabric.albedo_texture)
			if fabric.normal_texture:cloth.set_shader_parameter("grain",fabric.normal_texture)
			outfit.material_override=cloth
			return
		super(outfit)
const Duties=preload("res://scripts/alpine_routines.gd")
const Route=preload("res://scripts/alpine_rounds.gd")
const Hands=preload("res://scripts/neighbors_hands.gd")
const PEOPLE=[
	["莱奥","酪匠","noah",Vector3(-4.159,.007,-4.014),.476,2,"325345","523a32"],
	["米娅","旅舍主人","hannah",Vector3(-2.254,.006,-4.683),.476,0,"974433","482f2c"],
	["莉娜","牧人","mei",Vector3(.712,.006,2.394),.341,0,"31594e","7c4230"],
	["马特","司索工","carlos",Vector3(-4.741,.002,-37.624),-.421,2,"5c4032","304251"],
	["约纳","巡山员","ethan",Vector3(9.277,.0,3.838),-1.366,2,"414e52","874434"],
	["埃米尔","送奶员","ryan",Vector3(7.244,.0,-6.021),-.677,2,"884539","634b35"],
	["约瑟","面包师","james",Vector3.ZERO,-.717,1,"9f5b37","794733"]]
const HELP=["取制酪菌种","喝杯热茶","领一捆苜蓿"]
const REMARKS=[
	["莱奥    “每罐奶压出两块，剩下的奶清给我烤面包。”","莱奥    “炉边有铜锅，得等乳清分出来再压。”"],
	["米娅    “长途跋涉吧？后窗旁那两张床还有空。”","米娅    “铜铃响时，巡山队会派人来领奶酪。”"],
	["莉娜    “等她们吃两口再去挤奶，一天只挤一罐。”","莉娜    “草架上还有干草。手要放轻，别吓着艾达。”"],
	["马特    “站台中间上车。听见两声铃就关门。”","马特    “两台车一上一下。我最喜欢在半道上看对面的乘客。”"],
	["约纳    “山口南边有观景台，日落时远山是玫瑰色的。”","约纳    “带奶酪来就摇铃。队里每天头一趟多送份药。”"],
	["埃米尔    “挤了奶就到东边的奶酪房找铜锅。”","埃米尔    “餐桌上可以温杯牛奶，也可以烤两片奶酪。”"]]
var host
var village
var a=[]
var rng=RandomNumberGenerator.new()
var together=.0
var chatter=.0
var listener=0
var tidings=0

func _init(h,town):
	host=h
	village=town
	rng.seed=2881+town.id
	for i in [town.id,town.id+3]:_make(i)
	if town.id==0:_make(6)

func _make(i):
	var row=PEOPLE[i]
	var k=village.k
	k.at()
	var at=row[3] if i!=6 else village.bakery*host.bread.oven.BAKER
	var actor
	if i==6:
		actor=load("res://assets/neighbors/james.glb").instantiate()
		k.root.add_child(actor)
		actor.position=at
		actor.rotation.y=row[4]
	else:actor=k.model("~"+row[2],at,row[4],Vector3.ONE,93.)
	var anim=actor.find_child("AnimationPlayer",true,false)
	var sk=actor.find_children("*","Skeleton3D",true,false)[0]
	var face=actor.find_child("Body",true,false)
	if i==6:
		preload("res://scripts/alpine_tailor.gd").new().dress(actor,sk)
	elif sk.find_bone("mixamorig_LeftEye")>=0:
		Tailor.new().dress(actor,sk,row[5])
		var cap=sk.get_child(sk.get_child_count()-1)
		if cap is MeshInstance3D and cap.material_override is ShaderMaterial:
			cap.material_override.set_shader_parameter("wool",Color(row[6]))
			cap.material_override.set_shader_parameter("cap",Color(row[7]))
	for part in actor.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end=90.
		part.visibility_range_end_margin=6.
	var head=sk.find_bone("mixamorig_Head")
	var channels={}
	for j in face.get_blend_shape_count():channels[face.mesh.get_blend_shape_name(j)]=j
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	anim.advance(1.174+i*1.779)
	anim.speed_scale=.842+float(i%3)*.052
	var body=AnimatableBody3D.new()
	body.sync_to_physics=false
	body.collision_mask=0
	actor.add_child(body)
	var hit=CollisionShape3D.new()
	hit.shape=CapsuleShape3D.new()
	hit.shape.radius=.278
	hit.shape.height=1.714
	hit.position.y=.857
	body.add_child(hit)
	var marker=village.point("person",i,at+Vector3.UP*1.362,2.774,.338)
	var fill=village.light(at+Vector3(.0,1.837,.538),.243,1.159,"ffdda8",true)
	fill.light_specular=.0
	a.append({"actor":actor,"face":face,"anim":anim,"sk":sk,"head":head,"shapes":channels,"pose":null,
		"chatter":.0,"listens":.0,"visit":.0,"marker":marker,"fill":fill,"hands":Hands.new(actor,sk),"talk":.0,"wave":.0,"turn":.0,"pitch":.0,"near":false,"hold":.0,"task":2.147+i*2.897,"seed":i*.831+1.446,"id":i})
	var worker=a.back()
	worker.route=Route.new(village,worker)
	worker.duties=Duties.new(village,worker)

func step(dt,p):
	_pairs(dt,p)
	var t=host.clock
	for n in a:
		var offset=p-n.actor.global_position
		var distance=offset.length()
		if distance>69.:continue
		n.hands.restore()
		var nearby=distance<(1.625 if n.id==6 else 2.673) and absf(offset.y)<1.124 and not host.w.riding() and not host.active
		if nearby:
			var line=n.marker.pos-host.g.cam.global_position
			var seen=host.g.ray(host.g.cam.global_position,line.normalized(),line.length())
			if seen and seen.position.distance_squared_to(n.marker.pos)>.461:nearby=false
		n.chatter=maxf(.0,n.chatter-dt)
		n.listens=maxf(.0,n.listens-dt)
		if nearby:
			n.chatter=.0
			n.listens=.0
		var paired=n.chatter>.0 or n.listens>.0
		n.visit=n.visit+dt if nearby else .0
		n.hold=maxf(.0,n.hold-dt)
		n.task-=dt
		var r=n.route
		var working=r.task in ["cheese","tend","knead","serve","pour","check","tea"]
		var greeting=nearby and (n.visit<3.14 or (not working and (r.moving() or n.visit<6.14)))
		var target=r.pose(n,dt,greeting or paired or n.talk>.0 or n.wave>.0,p)
		if nearby and not n.near and n.hold<=.0 and n.talk<=.0:
			n.anim.play("Wave",.314)
			n.wave=2.256
			n.hold=17.151
		elif not nearby and not paired and n.id!=6 and not r.moving() and n.task<=.0 and n.talk<=.0 and r.task in ["market","meet"]:
			n.task=11.37+7.831*rng.randf()
			n.anim.play("Think",.43)
			n.wave=3.474
		n.near=nearby
		if not r.moving() and n.id!=6 and r.task in ["market","meet"]:target+=.274*sin(t*.291+n.seed)
		if paired:
			var friend=a[1 if n.id<3 else 0].actor.position-n.actor.position
			target=atan2(friend.x,friend.z)
		if greeting or n.talk>.0:target=atan2(offset.x,offset.z)
		n.actor.rotation.y=rotate_toward(n.actor.rotation.y,target,dt*(2.947 if nearby else (2.821 if r.moving() else 1.771)))
		var turn=clampf(angle_difference(n.actor.rotation.y,target),-.557,.557)
		n.turn=lerpf(n.turn,turn,1.-exp(-7.827*dt))
		var pitch=-atan2(offset.y,maxf(.41,distance)) if greeting else .074*cos(t*1.21+n.seed)
		n.pitch=lerpf(n.pitch,clampf(pitch,-.327,.317),1.-exp(-6.311*dt))
		if n.pose:
			n.sk.set_bone_pose_rotation(n.head,n.pose)
		n.talk=maxf(.0,n.talk-dt)
		n.wave=maxf(.0,n.wave-dt)
		if n.talk<=.0 and n.wave<=.0 and not paired:
			var clip="shift/Walk" if r.speed>.084 else "Idle"
			if clip!=n.anim.current_animation:n.anim.play(clip,.263)
		n.anim.speed_scale=clampf(r.speed/r.stride,.324,1.22) if n.anim.current_animation=="shift/Walk" else .921
		n.anim.advance(dt)
		n.duties.apply(n,dt,t,greeting or n.talk>.0 or n.wave>.0,distance<16.)
		if distance>16.:continue
		var speak=maxf(n.talk,n.chatter)
		var pulse=sin(speak*6.14)*minf(speak,.873)+.724*sin(n.listens*6.978)*sin(minf(1.,n.listens)*PI)
		var sk=n.sk
		n.pose=sk.get_bone_pose_rotation(n.head)
		var parent=sk.get_bone_global_pose(sk.get_bone_parent(n.head)).basis.orthonormalized()
		var attitude=Basis.from_euler(Vector3(n.pitch+.112*pulse,n.turn+.044*sin(t+n.seed),.032*cos(t*.731+n.seed)))
		sk.set_bone_pose_rotation(n.head,(parent.inverse()*attitude*parent).get_rotation_quaternion()*n.pose)
		if n.id==6:
			var oven=host.bread.oven
			var bake=r.task=="knead" and not greeting and n.talk<=.0 and n.wave<=.0 and absf(angle_difference(n.actor.rotation.y,r.views[0]))<.377
			oven.kneading=move_toward(oven.kneading,1. if bake else .0,dt*2.839)
			var q=oven.kneading
			var focus=oven.rack.global_transform*oven.baker_aim
			n.hands.lean(.318+.044*sin(t*4.137),.0,q)
			n.hands.follow(focus,q*.841)
			for side in 2:
				var direction=signf(sk.get_bone_global_rest(n.hands.arms[side][0]).origin.x)
				var shift=oven.rack.global_basis*Vector3(direction*.279,.0,.0)
				n.hands.reach(side,focus+shift,q,Vector3(.0,-.428,1.))
		var blink=1.-smoothstep(.012,.129,absf(fposmod(t+n.seed,3.692)-.611))
		for name in n.shapes:
			var value=.0
			match name:
				"jawOpen":value=(.172+.094*sin(speak*19.347)+.046*sin(speak*25.826))*minf(1.,speak*3.518)
				"eyeBlinkLeft","eyeBlinkRight":value=blink
				"mouthSmileLeft","mouthSmileRight":value=.373 if paired else (.288 if nearby else .087)
			n.face.set_blend_shape_value(n.shapes[name],value)

func using_door(p):
	for n in a:
		if n.actor.global_position.distance_squared_to(p)<4.29:return true
	return false

func prompt(i):
	if i==6:return host.bread.baker_prompt()
	var row=PEOPLE[i]
	var ask=HELP[i] if i<3 and host.aid[i]!=host.w.night_count else "聊两句"
	return "E  "+row[1]+" · "+row[0]+"    /    "+ask

func talk(i):
	var n=a[2 if i==6 else (0 if i<3 else 1)]
	var day=host.w.night_count
	n.chatter=.0
	n.listens=.0
	n.talk=3.551
	n.wave=.0
	n.hold=9.661
	n.anim.play("Talk",.218)
	if i==6:
		host.bread.help_bake()
		return
	if i<3 and host.aid[i]!=day:
		host.aid[i]=day
		match i:
			0:
				host.rennet=true
				host.g.notice("莱奥给你一份菌种。下次制酪，凝乳只需 3 秒。",3.7)
			1:
				host.g.stamina=100.
				host.w.cold=maxf(0.,host.w.cold-51.)
				if host.g.camp.enabled:host.g.camp.d.thirst=minf(100.,host.g.camp.d.thirst+29.)
				host.sound("pour",-13.,1.241,n.actor.global_position)
				host.g.notice("米娅递来一杯山草茶。耐力回满，身体暖和起来。",3.7)
			2:
				host.forage=3
				host.g.notice("莉娜递给你三把苜蓿。喂过草，就可以收鲜奶了。",3.7)
	else:
		host.g.notice(_remark(i,day,n),4.21)
		host.exchanges+=1

func _pairs(dt,p):
	# No extra voices over player dialogue. Quiet doorstep conversations
	# alternate a speaking clip, a reaction, and occasional laughter.
	chatter=maxf(.0,chatter-dt)
	if chatter>.0:return
	var left=a[0]
	var right=a[1]
	var distance=left.actor.position.distance_squared_to(right.actor.position)
	if distance>3.682*3.682 or distance<.76:
		together=.0
		return
	for n in [left,right]:
		var q=n.actor.global_position.distance_squared_to(p)
		if q>29.*29. or q<8.372 or n.route.moving() or n.talk>.0 or n.wave>.0 or n.route.task in ["tend","collect","check"]:
			together=.0
			return
	together+=dt
	if together<.721:return
	var lead=a[listener]
	var other=a[1-listener]
	lead.chatter=2.749+.622*rng.randf()
	other.listens=lead.chatter+.11
	lead.anim.play("Talk",.414)
	var clip="Idle"
	if tidings%5==1:clip="shift/Laugh"
	elif tidings%5==3:clip="shift/Confident"
	other.anim.play(clip,.371)
	lead.task=10.143
	other.task=9.435
	chatter=lead.chatter+(1.4 if tidings%3!=2 else 9.65)
	tidings+=1
	together=.0
	listener=1-listener

func _remark(i,day,n):
	if n.route.was_sheltered and host.exchanges%2==0:
		if host.w.hour>=18.847 or host.w.hour<5.93:
			return [
				"莱奥    “今晚炉火不熄，饿了自己切块奶酪。”",
				"米娅    “窗边还有张空床。今夜山上风大，住下吧。”",
				"莉娜    “艾达睡得浅。明早第一把草，记得留给她。”",
				"马特    “缆车慢慢走着呢，夜里还得再巡一趟。”",
				"约纳    “等天亮，我去把山口的路标扶正。”",
				"埃米尔    “明天去北门，给值夜的人捎点吃的吧。”"
			][i]
		return PEOPLE[i][0]+"    “进屋歇一歇吧，等这阵雨停了再走。”"
	if i==0 and host.bread.loaves==0 and host.exchanges%3==1:
		return "莱奥    “街对面约瑟那儿每天都磨新面粉，去烤两个麦包吧。”"
	if i==5 and host.milk>0 and host.exchanges%2==0:
		return "埃米尔    “给面包坊带罐鲜奶吧，约瑟一炉就能多烤出一个。”"
	if i==2 and host.milking[0]==day:return "莉娜    “艾达还认得你。她喜欢让人挠耳朵。”"
	return REMARKS[i][(day+host.exchanges)%2]
