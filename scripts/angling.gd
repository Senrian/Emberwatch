extends RefCounted
# A cast is transient. Only landed fish and the angler's log go into the save.
const CATCH=["银鲫","镜鲤","虹鳟","黄花鱼","花鲈","鲭鱼"]
const WEIGHT=[.42,2.78,1.53,.63,2.46,1.17]
const WATER=-8.
var w
var g
var stage=0
var timer=0.
var calm=0.
var pulling=false
var was_pressed=false
var line_tension=.0
var progress=0.
var aim=Vector3.BACK
var tip
var hook
var rod=[]
var glints=[]
var cork
var trace
var thread
var root
var pole
var guide
var fish
var bait_at
var start
var cast_here
var sight
var species=0
var award=0.
var strength=.0
var clock=0.
var closest=-1
var creel=0
var landed=0
var records={}
var phase=0.
var rng=RandomNumberGenerator.new()
var active:bool:
	get:return stage!=0

func _init(world):
	w=world
	g=w.g
	rng.randomize()
	root=Node3D.new()
	w.root.add_child(root)
	pole=Node3D.new()
	root.add_child(pole)
	root.visible=false
	var kit=g.k
	for j in 15:
		var section=kit.part(pole,Vector3.ZERO,Vector3.ONE,kit.uniform("774f32" if j<3 else ("aa4122" if j%4==0 else "252930"),.32,.63),"round")
		rod.append(section)
		var eye=kit.part(pole,Vector3.ZERO,Vector3.ONE,kit.uniform("bbba9e",.8,.31),"round")
		glints.append(eye)
	guide=Node3D.new()
	pole.add_child(guide)
	kit.part(guide,Vector3.ZERO,Vector3(.146,.093,.146),kit.uniform("222832",.48,.28),"round",Vector3(0,0,1.57))
	for s in [-1,1]:kit.part(guide,Vector3(s*.046,0,0),Vector3(.165,.014,.165),kit.uniform("b19a6a",.81,.26),"round",Vector3(0,0,1.57))
	kit.part(guide,Vector3(-.087,-.058,.0),Vector3(.022,.14,.019),kit.uniform("d7cca0",.66,.2))
	kit.part(guide,Vector3(-.115,-.115,.0),Vector3(.047,.088,.048),kit.uniform("59371d"),"round",Vector3(.0,.0,1.571))
	cork=Node3D.new()
	root.add_child(cork)
	kit.part(cork,Vector3.UP*.095,Vector3(.137,.198,.137),kit.uniform("f1592f",.11,.21,.75),"ball")
	kit.part(cork,Vector3.UP*.031,Vector3(.14,.052,.14),kit.uniform("fff6c6",.07,.2,.3),"round")
	kit.part(cork,Vector3.UP*.27,Vector3(.024,.232,.024),kit.uniform("ffd172",.11,.22,.68),"round")
	trace=MeshInstance3D.new()
	trace.mesh=ImmediateMesh.new()
	trace.cast_shadow=0
	root.add_child(trace)
	thread=kit.uniform("ccd6cc",.12,.7,.15)
	fish=Node3D.new()
	root.add_child(fish)
	kit.part(fish,Vector3.ZERO,Vector3(.122,.235,.57),kit.uniform("98a69d",.54,.32),"ball")
	kit.part(fish,Vector3(0,.054,0),Vector3(.123,.146,.54),kit.uniform("3c554e",.37,.45),"ball")
	kit.part(fish,Vector3(0,.116,.03),Vector3(.021,.094,.24),kit.uniform("485c56"),"ball")
	for side in [-1,1]:
		kit.part(fish,Vector3(.058*side,.041,-.178),Vector3.ONE*.026,kit.uniform("161b13",.4,.27),"ball")
		kit.part(fish,Vector3(.071*side,-.035,.029),Vector3(.11,.028,.134),kit.uniform("bd8263"),"ball",Vector3(0,side*.45,0))
		kit.part(fish,Vector3(0,side*.056,.309),Vector3(.036,.095,.214),kit.uniform("526358"),"ball",Vector3(-side*.68,0,0))

func near():
	if not w.enabled or w.flight.active or w.wildlife.riding or w.boat.active:return -1
	var p=g.player.position
	for i in w.boat.BERTHS:
		var jetty=w.boat.BERTHS[i]+Vector3(-5,1.67,0)
		if p.distance_squared_to(jetty)<175. and absf(p.y-jetty.y)<.56 and absf(p.x-jetty.x)<2.14:return i
	return -1

func save_state():
	return {"fresh":creel,"landed":landed,"records":records.duplicate()}

func load_state(data):
	stop()
	creel=clampi(int(data.get("fresh",0)),0,99)
	landed=data.get("landed",0)
	records=data.get("records",{}).duplicate()

func start_cast():
	closest=near()
	if closest==-1:
		g.notice("走到湖港或海边栈桥的尽头，按 Y 抛竿")
		return
	if creel>=12:
		g.notice("鱼篓已满，先到营火旁烤鱼")
		return
	if g.camp.packs.timer>0:return
	w.binoculars=false
	g.ads=false
	g.burst=0
	g.reload_time=0
	g.arms.visible=false
	g.player.velocity=Vector3.ZERO
	var p=g.player.position
	var yaw=rng.randf_range(-1.13,-.7)
	aim=Vector3.BACK.rotated(Vector3.UP,yaw)
	cast_here=p+aim*rng.randf_range(9.5,14.5)
	cast_here.y=WATER
	g.yaw=atan2(-aim.x,-aim.z)
	g.pitch=-.265
	g.update_cam()
	g.cam.fov=55.
	root.visible=true
	fish.visible=false
	start=g.cam.global_position+Vector3.UP*.22+aim*.87
	stage=1
	timer=0.
	calm=rng.randf_range(2.2,5.9)
	clock=0.
	progress=0.
	line_tension=.11
	phase=rng.randf()*TAU
	was_pressed=false
	g.msg_time=0.
	g.sound("load",-13,1.57)

func stop():
	root.visible=false
	if stage>0:
		stage=0
		g.arms.visible=true
		g.cam.fov=69.
		g.player.velocity=Vector3.ZERO
		g.pitch=-.114
		g.update_cam()

func fail(reason):
	g.sound("click",-7,.72)
	stop()
	g.notice(reason+"    /    Y 再抛一竿",3.)

func land():
	stage=5
	timer=0.
	var label=CATCH[species]
	var record=records.get(label,0.)
	creel+=1
	landed+=1
	var best=award>record
	if best:records[label]=award
	g.points(20 if record>0 else 48)
	g.sound("rank",-9,1.18)
	g.notice("%s     %.2f kg    /    鱼篓 %d  /  12    %s"%[label,award,creel,"新纪录" if best else ""],4.)
	g.save()

func cook():
	if creel<=0:return 0
	var meals=creel*2
	if g.camp.enabled:g.camp.d.food+=meals
	else:g.kits+=creel
	creel=0
	g.points(meals*3)
	return meals

func segment(n,a,b,r):
	var v=b-a
	if v.length()<.0001:return
	n.transform=Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(r,v.length()+.005,r)),(a+b)*.5)

func pose():
	var c=g.cam.global_position
	var right=g.cam.global_basis.x
	var p=c+right*.21+aim*.16-Vector3.UP*.35
	var lift=.665+(.56*sin(PI*timer/.79) if stage==1 else (line_tension*.61 if stage==4 else .0))
	if stage==5:lift=1.16
	var last=p
	for j in 15:
		var f=(j+1)/15.
		var q=p+aim*(2.63*f)+Vector3.UP*(f*lift-f*f*(.145+line_tension*.55))+right*f*f*line_tension*.18*sin(clock*2.)
		var r=.041 if j<3 else .021-.014*f
		segment(rod[j],last,q,r)
		segment(glints[j],q,q+(q-last).normalized()*.035,r+.005)
		last=q
		if j==2:guide.position=q+Vector3.DOWN*.087
	if pulling:guide.rotate_x(.31)
	tip=last
	var memo=trace.mesh
	memo.clear_surfaces()
	memo.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,thread)
	for i in 19:
		var u=i/18.
		memo.surface_add_vertex(tip.lerp(cork.position+Vector3.UP*.33,u)+Vector3.DOWN*(1.-line_tension)*.36*4.*u*(1.-u))
	memo.surface_end()
	if stage in [2,3,4]:
		for j in 2:
			var rate=fposmod(clock*(1.84 if stage>=3 else .54)+j*.5,1.)
			memo.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,thread)
			for i in 33:
				var a=i*TAU/32.
				memo.surface_add_vertex(Vector3(cork.position.x,WATER+.061,cork.position.z)+Vector3(cos(a),0,sin(a))*(.118+.67*rate))
			memo.surface_end()
	fish.visible=stage==5 or (stage==4 and progress>.72)
	if fish.visible:
		fish.position=cork.position-Vector3.UP*.36+aim*.074
		fish.rotation=Vector3(sin(clock*21.)*.41,g.yaw+PI*.52+sin(clock*13.)*.36,-.15)
		fish.scale=Vector3.ONE*clampf(.59+.26*award,.7,1.47)

func step(dt):
	if not active:return
	if g.hurt>.44:
		fail("受伤，收竿")
		return
	clock+=dt
	timer+=dt
	var pressed=g.down(KEY_SPACE) or (not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	pulling=pressed and stage==4
	var before=was_pressed
	was_pressed=pressed
	var bob=.045*sin(clock*3.7)+.017*cos(clock*6.16)
	match stage:
		1:
			var u=minf(1.,timer/.79)
			cork.position=start.lerp(cast_here,u)+Vector3.UP*1.47*sin(u*PI)
			if u>=1:
				timer=0.
				stage=2
				g.sound("step",-14,1.61)
		2:
			cork.position=cast_here+Vector3.UP*bob
			if pressed and not before:
				fail("提竿太早，鱼受惊游走了")
				return
			if timer>=calm:
				timer=0.
				stage=3
				g.sound("ping",-9,1.38)
		3:
			cork.position=cast_here-Vector3.UP*(.185+.093*sin(clock*24.))
			if pressed and not before:
				species=rng.randi_range(0,2)+(0 if closest in [4,17] else 3)
				award=WEIGHT[species]*rng.randf_range(.54,1.64)
				strength=clampf(.35+award*.13,.33,.83)
				timer=0.
				stage=4
				line_tension=.41
				g.sound("metal",-13,1.17)
			elif timer>1.65:
				fail("错过咬钩，鱼饵被吃掉了")
				return
		4:
			var rush=.5+.5*sin(clock*2.45+phase)
			var rate=(.26+strength*.26)*(1.+.58*rush)
			line_tension=clampf(line_tension+dt*(rate if pressed else -.52),.02,1.01)
			progress=clampf(progress+dt*((.282-.065*strength) if pressed else (-.085 if line_tension<.124 else -.015)),0,1)
			cork.position=cast_here.lerp(g.player.position+aim*2.2,progress)+g.cam.global_basis.x*sin(clock*3.41)*(.93-.77*progress)
			cork.position.y=WATER+bob+.25*pow(progress,4)
			if line_tension>=1.:
				fail("鱼线绷断了，红区要及时松开")
				return
			if timer>24.:
				fail("鱼脱钩了")
				return
			if progress>=1:
				bait_at=cork.position
				land()
		5:
			cork.position=bait_at.lerp(g.cam.global_position+aim*1.86+Vector3.DOWN*.12+g.cam.global_basis.x*.058,smoothstep(.0,.54,timer))
			if timer>2.27:
				stop()
				return
	pose()

func draw(u):
	if not active:return
	var hint=["","正在抛竿","静候鱼漂下沉","咬钩！按左键或空格","按住收线，松开卸力","渔获已入篓"][stage]
	var color=u.GREEN if stage==3 else (u.RED if stage==4 and line_tension>.78 else u.AMBER)
	u.box(494,687,612,145 if stage==4 else 108,u.BG)
	u.box(494,687,4,108,color)
	u.txt(hint,518,730,23,color)
	u.txt("Y   收竿",1083,728,18,u.WHITE,u.cn,2)
	if stage==4:
		u.txt("张力",518,768,16,u.ASH)
		u.bar(579,755,489,9,line_tension,color)
		u.box(579+489*.8,754,3,11,u.RED)
		u.txt("收线",518,802,16,u.ASH)
		u.bar(579,790,489,9,progress,u.GREEN)
	else:
		u.txt("鱼篓   %d / 12        已钓到 %d 种鱼       营火旁按 E 烤鱼"%[creel,records.size()],518,770,17,u.ASH)


func journal(u):
	u.txt("沿岸渔获",896,161,31)
	u.txt("捕获 %d 尾     /     图鉴  %d  / 6     /     鱼篓  %d  / 12"%[landed,records.size(),creel],896,204,18,u.GREEN)
	for i in 6:
		var item=CATCH[i]
		var y=230+i*49
		var seen=records.has(item)
		u.box(896,y,559,43,u.MUTED)
		u.txt(item if seen else "未发现",913,y+29,19,u.WHITE if seen else u.ASH)
		u.txt("静水湖" if i<3 else "南部外海",1108,y+29,17,u.ASH)
		u.txt("最大    %.2f kg"%records[item] if seen else "—",1433,y+29,18,u.AMBER if seen else u.ASH,u.cn,2)
	u.txt("Y   在码头尽头抛竿。鱼漂下沉时，按空格或左键。",896,559,18,u.WHITE)
	u.txt("按住收线，张力过高时及时松开。Y   随时收竿。",896,591,18,u.ASH)
	u.txt("靠近营火按 E 烤鱼，每尾可补充两份社区口粮。",896,623,18,u.ASH)
