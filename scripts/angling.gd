extends RefCounted
# A cast is transient. Only landed fish and the angler's log go into the save.
const CATCH=["银鲫","镜鲤","虹鳟","黄花鱼","花鲈","鲭鱼","鲻鱼","黑鲷","金鲳鱼"]
const WEIGHT=[.42,2.78,1.53,.63,2.46,1.17,.893,1.26,.764]
const VALUE=[6.,7.,9.,8.,9.,6.,7.,12.,10.]
const COAST={210:[6,6,6,4,5],219:[7,7,7,3,4],221:[8,8,8,3,5],231:[5,5,3,7,8],232:[4,4,7,7,6]}
const GROUNDS=["静水湖","静水湖","静水湖、白鹿河","南部外海、渔火埠","外海、芦湾渡","外海、椰影海岸","芦湾渡","渔火埠","椰影海岸"]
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
var crank
var spindle
var collars=[]
var rings=[]
var lever=0.
var spool=0.
var grips
var guide_tip=Vector3.ZERO
var fish
var art
var showing=-1
var bait_at
var start
var cast_here
var sight
var species=0
var award=0.
var strength=.0
var clock=0.
var closest=-1
var waterline=WATER
# Keep direct creel arithmetic working for cooks and pre-ledger saves.
# Meal prep uses the cheapest fish first and never loses a prized catch
# while anonymous, pre-ledger fish are available.
var haul=[]
var creel:int:
	get:return haul.size()
	set(value):
		value=clampi(value,0,99)
		if value==0:haul.clear()
		while haul.size()<value:haul.append([-1,1.])
		while haul.size()>value:
			var cheapest=0
			for i in range(1,haul.size()):
				if haul[i][0]<0:
					cheapest=i
					break
				if haul[cheapest][0]>=0 and _quote(haul[i])<_quote(haul[cheapest]):cheapest=i
			haul.remove_at(cheapest)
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
	spinning_reel(kit)
	trace=MeshInstance3D.new()
	trace.mesh=ImmediateMesh.new()
	trace.cast_shadow=0
	root.add_child(trace)
	thread=kit.uniform("c4cec0",.17,.63,.014)
	fish=Node3D.new()
	root.add_child(fish)
	art=preload("res://scripts/east29_traffic_species.gd").new(g)
	art.select(fish,0)

func spinning_reel(kit):
	guide=Node3D.new()
	pole.add_child(guide)
	var carbon=kit.uniform("262932",.64,.42)
	var leather=kit.uniform("643e2b",.13,.81)
	var copper=kit.uniform("a15a30",.78,.34)
	var brass=kit.uniform("c59c53",.72,.35)
	var iron=kit.uniform("848683",.91,.28)
	var axle=Vector3(0,0,PI*.5)
	var rod_axis=Vector3(PI*.5,0,0)
	var grip=StandardMaterial3D.new()
	grip.albedo_texture=load("res://assets/wood_table_001_Diffuse.jpg")
	grip.albedo_color=Color("dbbc96")
	grip.roughness=.71
	grip.uv1_scale=Vector3(.63,1.22,.63)
	for j in 3:rod[j].material_override=grip
	# A fixed mounting foot, a bail that rotates round the spool and a
	# separate crank. The stem and handle never rotate with the line drum.
	kit.part(guide,Vector3(0,.060,.018),Vector3(.014,.095,.016),carbon,"box",Vector3(-.19,0.,0.))
	kit.part(guide,Vector3(0,.093,.009),Vector3(.023,.013,.123),iron)
	kit.part(guide,Vector3(0,.0,.022),Vector3(.061,.068,.09),carbon,"ball")
	kit.part(guide,Vector3(0,.001,.025),Vector3(.053,.075,.053),carbon,"round",axle)
	for s in [-1,1]:
		kit.part(guide,Vector3(s*.038,0,.025),Vector3(.032,.004,.032),copper,"round",axle)
		kit.part(guide,Vector3(s*.041,0,.025),Vector3(.012,.008,.012),iron,"pipe",axle)
	for j in range(4,15,2):
		var eye=MeshInstance3D.new()
		var hoop=TorusMesh.new()
		hoop.inner_radius=.0098-.00054*j
		hoop.outer_radius=hoop.inner_radius+.0019
		hoop.rings=10
		hoop.ring_segments=6
		hoop.material=iron
		eye.mesh=hoop
		pole.add_child(eye)
		rings.append(eye)
		collars.append(kit.part(pole,Vector3.ZERO,Vector3.ONE,copper,"round"))
	crank=Node3D.new()
	guide.add_child(crank)
	crank.position=Vector3(-.044,0,.025)
	kit.part(crank,Vector3(-.013,-.031,.0),Vector3(.011,.075,.012),iron,"box",Vector3(.0,.0,-.36))
	kit.part(crank,Vector3(-.043,-.067,.0),Vector3(.009,.042,.01),iron,"round",axle)
	kit.part(crank,Vector3(-.057,-.067,.0),Vector3(.026,.049,.031),leather,"round",axle)
	for s in [-1,1]:kit.part(crank,Vector3(-.057+s*.024,-.067,.0),Vector3(.022,.006,.022),brass,"round",axle)
	spindle=Node3D.new()
	guide.add_child(spindle)
	spindle.position.z=-.029
	var nylon=kit.uniform("98a29b",.39,.41)
	for data in [[.008,.081,.029,carbon],[-.012,.083,.006,brass],[-.037,.067,.049,nylon],[-.059,.081,.004,brass],[-.066,.076,.01,carbon],[-.072,.058,.004,iron],[-.079,.037,.01,copper]]:
		kit.part(spindle,Vector3(0,0,data[0]),Vector3(data[1],data[2],data[1]),data[3],"round",rod_axis)
	for i in 10:
		kit.part(spindle,Vector3(0,0,-.016-i*.0044),Vector3(.068,.0014,.068),kit.uniform("697974",.24,.51),"round",rod_axis)
	for s in [-1,1]:
		kit.part(spindle,Vector3(s*.048,0.,-.021),Vector3(.011,.014,.063),carbon,"box",Vector3(.0,-.19*s,.0))
	var prev=Vector3(.053,0.,-.052)
	for j in range(1,19):
		var p=Vector3(.053*cos(j*PI/18.),.051*sin(j*PI/18.),-.052-.041*sin(j*PI/18.))
		var wire=kit.part(spindle,Vector3.ZERO,Vector3.ONE,iron,"pipe")
		segment(wire,prev,p,.0026)
		prev=p
	cork=Node3D.new()
	root.add_child(cork)
	kit.part(cork,Vector3.UP*.033,Vector3(.067,.147,.067),leather,"ball")
	kit.part(cork,Vector3.UP*.079,Vector3(.064,.081,.064),kit.uniform("f64f24",.09,.34,.42),"ball")
	kit.part(cork,Vector3.UP*.054,Vector3(.068,.018,.068),kit.uniform("fffacf",.07,.29,.21),"round")
	kit.part(cork,Vector3.UP*.151,Vector3(.011,.128,.011),carbon,"round")
	for j in 3:
		kit.part(cork,Vector3.UP*(.132+.029*j),Vector3(.014,.021,.014),kit.uniform("ffdc53" if j!=2 else "ff4923",.07,.29,.79),"round")

func near():
	if not w.enabled or w.flight.active or w.wildlife.riding or w.boat.active:return -1
	var p=g.player.position
	if w.rivers and w.rivers.fishing_pool(p)>=0:return 23
	for i in w.boat.BERTHS:
		var jetty=w.boat.BERTHS[i]+Vector3(-5,1.67,0)
		if COAST.has(i):
			var z=(p.z-jetty.z)*(-1. if i==221 else 1.)
			if z>=-30.5 and z<5.08 and absf(p.y-jetty.y)<.56 and absf(p.x-jetty.x)<2.14:return i
			continue
		if p.distance_squared_to(jetty)<175. and absf(p.y-jetty.y)<.56 and absf(p.x-jetty.x)<2.14:return i
	return -1

func save_state():
	return {"fresh":creel,"landed":landed,"records":records.duplicate(),"haul":haul.duplicate(true)}

func load_state(data):
	stop()
	if not data is Dictionary:data={}
	haul.clear()
	var size=clampi(int(data.get("fresh",0)),0,99)
	if data.get("haul") is Array:
		for item in data.haul:
			if haul.size()>=size:break
			if not item is Array or item.size()!=2 or not str(item[0]).is_valid_float() or not str(item[1]).is_valid_float():continue
			var kind=int(item[0])
			if kind>=0 and kind<CATCH.size() and is_finite(float(item[1])):
				var mass=clampf(float(item[1]),.01,WEIGHT[kind]*1.81)
				haul.append([kind,snappedf(mass,.01)])
			else:haul.append([-1,1.])
	creel=size
	landed=maxi(0,int(data.get("landed",0)))
	records=data.records.duplicate() if data.get("records") is Dictionary else {}

func _quote(item):
	var kind=item[0]
	if kind<0:return 5
	return clampi(roundi(VALUE[kind]*item[1]/WEIGHT[kind]+item[1]),3,26)

func market_rows()->Array:
	var rows=[]
	for item in haul:
		var name=CATCH[item[0]] if item[0]>=0 else "鲜鱼"
		rows.append({"name":name,"kg":item[1],"price":_quote(item)})
	return rows

func sell(index:int)->int:
	if index<0 or index>=creel:return 0
	var item=haul.pop_at(index)
	return _quote(item)

# Shared by rod and inshore drift net. These are physical catches, not
# pantry ingredients. A sale, hot meal or campfire uses them exactly once.
func keep(kind:int,kg:float)->bool:
	if creel>=12 or kind<0 or kind>=CATCH.size() or kg<=0 or not is_finite(kg):return false
	kg=snappedf(clampf(kg,.01,WEIGHT[kind]*1.81),.01)
	haul.append([kind,kg])
	landed+=1
	var label=CATCH[kind]
	var record=records.get(label,0.)
	if kg>record:records[label]=kg
	g.points(20 if record>0 else 48)
	return true

func start_cast():
	closest=near()
	if closest==-1:
		g.notice("到白鹿河缓流边或湖海栈桥尽头，按 Y 抛竿")
		return
	if creel>=12:
		g.notice("鱼篓已满，去鱼市换零件，或在营火烤鱼")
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
	if COAST.has(closest):
		var direction=-1. if closest==221 else 1.
		# From the inland section of the pier, cast beyond the shoal.
		var inward=(p.z-w.boat.BERTHS[closest].z)*direction
		if inward<-18.:yaw=rng.randf_range(-.74,-.54)
	aim=Vector3.BACK.rotated(Vector3.UP,yaw)
	if closest==221:aim.z=-aim.z
	cast_here=p+aim*rng.randf_range(9.5,14.5)
	waterline=WATER
	if closest==23:
		cast_here=w.rivers.cast_to(p)
		waterline=cast_here.y
		aim=(cast_here-p)*Vector3(1.,0.,1.)
		aim=aim.normalized()
	else:cast_here.y=WATER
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
		if grips:grips.hide()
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
	if not keep(species,award):
		fail("鱼篓已满，鱼儿放回水里了")
		return
	award=haul.back()[1]
	var best=award>record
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
	var p=c+right*.237+aim*.16-Vector3.UP*.352
	var lift=.665+(.56*sin(PI*timer/.79) if stage==1 else (line_tension*.61 if stage==4 else .0))
	if stage==5:lift=1.16
	var last=p
	for j in 15:
		var f=(j+1)/15.
		var q=p+aim*(2.63*f)+Vector3.UP*(f*lift-f*f*(.145+line_tension*.55))+right*f*f*line_tension*.18*sin(clock*2.)
		var r=.039 if j<3 else .019-.015*f
		segment(rod[j],last,q,r)
		segment(glints[j],q,q+(q-last).normalized()*.035,r+.005)
		if j==2:
			guide.position=q+Vector3.DOWN*.103
			guide.basis=Basis.looking_at(q-last,Vector3.UP)
		if j>=4 and j%2==0:
			var slot=int((j-4)/2)
			var eye=rings[slot]
			var axis=Basis.looking_at(q-last,Vector3.UP)
			eye.basis=axis*Basis(Vector3.RIGHT,PI/2)
			eye.position=q-axis.y*(r*.5+eye.mesh.outer_radius)
			segment(collars[slot],q,q+axis.y*(-r*.74),.007)
		last=q
	crank.rotation.x=lever
	spindle.rotation.z=spool
	if COAST.has(closest):
		if not grips:grips=w.boat.cutter.hand_rig(w)
		grips.cast(self,p)
	tip=rings.back().position
	var memo=trace.mesh
	memo.clear_surfaces()
	memo.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,thread)
	memo.surface_add_vertex(spindle.global_position+spindle.global_basis*Vector3(.026,.027,-.051))
	for eye in rings:memo.surface_add_vertex(eye.position)
	var sag=.012 if stage==5 else (.23*(1.-line_tension) if stage==4 else .286)
	for i in 19:
		var u=i/18.
		memo.surface_add_vertex(tip.lerp(cork.position+Vector3.UP*.208,u)+Vector3.DOWN*sag*4.*u*(1.-u))
	memo.surface_end()
	if stage in [2,3,4]:
		for j in 2:
			var rate=fposmod(clock*(1.84 if stage>=3 else .54)+j*.5,1.)
			memo.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,thread)
			for i in 33:
				var a=i*TAU/32.
				memo.surface_add_vertex(Vector3(cork.position.x,waterline+.061,cork.position.z)+Vector3(cos(a),0,sin(a))*(.118+.67*rate))
			memo.surface_end()
	fish.visible=stage==5 or (stage==4 and progress>.72)
	if fish.visible:
		if showing!=species:
			showing=species
			art.select(fish,species)
		var length_m=art.reference_length(species)
		var size=clampf(pow(maxf(.041,award/WEIGHT[species]),.333),.76,1.37)
		var hanging=smoothstep(.01,.55,timer) if stage==5 else .0
		var twitch=sin(clock*15.83)*.064+sin(clock*9.2)*.088
		fish.rotation=Vector3(.237+.54*hanging+twitch,g.yaw+PI*.5+sin(clock*5.64)*.242,-.114)
		fish.scale=Vector3.ONE*size
		var hook_at=cork.position-Vector3.UP*(.265+.017*sin(clock*11.81))+aim*.052
		fish.position=hook_at-fish.basis*Vector3(0.,-.004,-length_m*.498)
		memo.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,thread)
		memo.surface_add_vertex(cork.position)
		memo.surface_add_vertex(hook_at)
		memo.surface_end()

func step(dt):
	if not active:return
	if g.hurt>.44:
		fail("受伤，收竿")
		return
	clock+=dt
	timer+=dt
	var pressed=g.down(KEY_SPACE) or (not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	pulling=pressed and stage==4
	if pulling:
		lever+=dt*8.52
		spool+=dt*31.2
	var before=was_pressed
	was_pressed=pressed
	var bob=.045*sin(clock*3.7)+.017*cos(clock*6.16)
	if closest==23 and stage in [2,3]:
		cast_here=w.rivers.float_at(maxf(0.,clock-.79))
		waterline=cast_here.y
		if stage==3 and fmod(timer,.38)<dt:w.rivers.wake(cast_here,.36)
	match stage:
		1:
			var u=minf(1.,timer/.79)
			cork.position=start.lerp(cast_here,u)+Vector3.UP*1.47*sin(u*PI)
			if u>=1:
				timer=0.
				stage=2
				if closest==23:w.rivers.wake(cast_here,.7)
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
				species=2 if closest==23 else rng.randi_range(0,2)+(0 if closest in [4,17] else 3)
				if COAST.has(closest):
					var native=COAST[closest]
					species=native[rng.randi_range(0,native.size()-1)]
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
			if species==6:rush=pow(.5+.5*sin(clock*4.8+phase),2.)
			elif species==7:rush=.46+.54*rush
			elif species==8:rush=.5+.5*sin(clock*1.43+2.17*sin(clock*3.57)+phase)
			var rate=(.26+strength*.26)*(1.+.58*rush)
			line_tension=clampf(line_tension+dt*(rate if pressed else -.52),.02,1.01)
			progress=clampf(progress+dt*((.282-.065*strength) if pressed else (-.085 if line_tension<.124 else -.015)),0,1)
			cork.position=cast_here.lerp(g.player.position+aim*2.2,progress)+g.cam.global_basis.x*sin(clock*3.41)*(.93-.77*progress)
			if closest==23:
				waterline=w.land.stream_sample(cork.position.x,cork.position.z).y
				if fmod(timer,.29)<dt:w.rivers.wake(cork.position,.64)
			cork.position.y=waterline+bob+.25*pow(progress,4)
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
			cork.position=bait_at.lerp(g.cam.global_position+aim*1.43+Vector3.UP*.047-g.cam.global_basis.x*.155,smoothstep(.0,.54,timer))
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
	u.txt("捕获 %d 尾     /     图鉴  %d  /  %d     /     鱼篓  %d  / 12"%[landed,records.size(),CATCH.size(),creel],896,204,18,u.GREEN)
	for i in CATCH.size():
		var item=CATCH[i]
		var y=226+i*35
		var seen=records.has(item)
		u.box(896,y,559,32,u.MUTED)
		u.txt(item if seen else "未发现",913,y+23,18,u.WHITE if seen else u.ASH)
		u.txt(GROUNDS[i],1062,y+22,17,u.ASH)
		u.txt("最大    %.2f kg"%records[item] if seen else "—",1433,y+23,18,u.AMBER if seen else u.ASH,u.cn,2)
	u.txt("Y   码头或缓流边抛竿。漂下沉时，按空格或左键。",896,569,18,u.WHITE)
	u.txt("按住收线，张力过高时松开。东部渔艇可用 F 捕鱼。",896,601,18,u.ASH)
	u.txt("到鱼市换零件，或按 0 做饭。在营火烤鱼能补口粮。",896,633,18,u.ASH)
