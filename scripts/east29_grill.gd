extends RefCounted
const RATES=[.113,.174,.142]
const SHADES=["cb6b61","e4ae79","78933f","d79b70","d27961","d4562a"]
const TITLES=["鸡肉青椒","炭烤五花","酱香鱼串"]
const ROW=Vector3(-.272,1.337,.0)
var host
var g
var w
var e
var origin
var carts={}
var at={}
var busy=false
var activity=.0
var time=.0
var timers=[]
var portions=[]
var score=0
var best=0
var record=0
var report=""
var listening
var lamp
var pause=false
var ready=false
var meshset=[]
var rng=RandomNumberGenerator.new()

func _init(owner):
	host=owner
	e=host.e
	g=e.g
	w=e.w
	rng.seed=47314
	for i in 3:meshset.append(build_rack(i))
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/east29_skewers.gdshader")
	for item in e.lane.items:
		if item.kind!="grill":continue
		var rows=[]
		for j in 3:
			var part=MeshInstance3D.new()
			part.name="炭火烤串"+str(j)
			part.mesh=meshset[j]
			part.material_override=mat
			part.visibility_range_end=38.
			part.position=ROW+Vector3.RIGHT*.384*(j-1)
			item.node.add_child(part)
			rows.append(part)
		carts[item.tag]=rows
	lamp=OmniLight3D.new()
	lamp.omni_range=1.06
	lamp.shadow_enabled=false
	lamp.light_color=Color("ffbc73")
	lamp.visible=false
	e.props.root.add_child(lamp)
	if DisplayServer.get_name()!="headless":
		listening=AudioStreamPlayer.new()
		listening.stream=preload("res://assets/east29/street/sizzle.wav")
		listening.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		g.add_child(listening)

func build_rack(j):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in 3:
		var x=.127*(m-1.)
		loft(st,Vector3(x,0.,0.),.374,.0042,Color(1.,1.,1.,.02),false)
		for k in 6:
			var center=Vector3(x+rng.randf_range(-.004,.004),.0,(k-2.5)*.071)
			var color=Color(SHADES[[[0,2,4,1,0,2],[4,1,4,1,0,5],[1,5,0,2,1,4]][j][k]]).srgb_to_linear()
			loft(st,center,.036+rng.randf_range(-.002,.004),rng.randf_range(.036,.047),color,true)
	st.generate_normals()
	return st.commit()

func loft(st,origin_p,length_m,radius,tint,organic):
	var rings=[]
	var sections=13 if organic else 7
	var spin=rng.randf()*TAU
	var factor=rng.randf_range(1.02,1.34)
	var cap=2.45 if organic else 2.
	for p in [[-1.,.08],[-.84,.73],[-.56,.95],[-.13,1.],[.32,1.],[.68,.941],[.919,.62],[1.,.08]]:
		var ring=PackedVector3Array()
		for j in sections:
			var a=TAU*j/sections+spin
			var size=radius*p[1]
			if organic:size*=rng.randf_range(.9,1.1)+sin(a*3.+spin+p[0])*.114
			elif absf(p[0])<.99:size=radius
			var xx=signf(cos(a))*pow(absf(cos(a)),2./cap)*size
			var yy=signf(sin(a))*pow(absf(sin(a)),2./cap)*size
			ring.append(Vector3(xx*(factor if organic else 1.),yy,length_m*p[0])+origin_p)
		rings.append(ring)
	for k in range(rings.size()-1):
		for n in sections:
			var nxt=(n+1)%sections
			for vertex in [rings[k][n],rings[k+1][n],rings[k+1][nxt],rings[k][n],rings[k+1][nxt],rings[k][nxt]]:
				st.set_color(tint)
				st.add_vertex(vertex)

func state():return {"best":best,"record":record}

func restore(data):
	if not data is Dictionary:data={}
	best=clampi(int(data.get("best",0)),0,3)
	record=maxi(0,int(data.get("record",0)))

func open(item):
	if busy or not host.a.options():return false
	at=item
	origin=Transform3D(item.axis,item.origin)
	activity=.0
	score=0
	ready=false
	pause=false
	report=""
	timers=[]
	portions=[]
	time=32.
	for j in 3:
		timers.append({"side":0,"heat":[.0,.0],"turn":.0,"spin":.0,"angle":.0,"plated":false,"ok":false})
		portions.append(carts[item.tag][j])
	lamp.position=origin*(ROW+Vector3.UP*.29)
	lamp.visible=true
	g.arms.visible=false
	g.burst=0
	busy=true
	g.menu("cookfire")
	frame()
	for j in 3:refresh(j)
	if listening:
		listening.volume_db=-18.
		listening.play()
	return true

func frame():
	var eye=origin*Vector3(-.272,1.804,.899)
	g.cam.global_transform=Transform3D(Basis.looking_at(origin*Vector3(-.272,1.301,.04)-eye,Vector3.UP),eye)
	g.cam.fov=58.

func refresh(j):
	var t=timers[j]
	var part=portions[j]
	part.rotation.z=.0
	part.rotation.x=.0
	# Three skewers travel as one row. Each turns around its own centre
	# in the vertex stage. The neighbouring rows never cross.
	var amount=smoothstep(.0,1.,1.-t.turn/.436)
	part.position.y=ROW.y+.083*sin(PI*amount)
	var theta=lerpf(t.spin,t.angle,amount)
	part.set_instance_shader_parameter("roast",Vector4(t.heat[0],t.heat[1],1.,theta))
	part.visible=not t.plated

func flip(j):
	if ready or pause or timers[j].plated or timers[j].turn>.0:return
	var t=timers[j]
	t.side=1-t.side
	t.spin=t.angle
	t.angle+=PI
	t.turn=.436
	g.sound("metal",-19.,1.33+j*.06)

func plate():
	if ready or pause:return
	for j in 3:
		var t=timers[j]
		if t.plated or t.turn>.0 or t.heat.min()<.61:continue
		t.plated=true
		t.ok=t.heat.max()<=1.041
		if t.ok:score+=1
		refresh(j)
		g.sound("place",-8.,1.24)
	var left=0
	for t in timers:
		if not t.plated:left+=1
	if left==0:finish()

func finish():
	if ready:return
	ready=true
	if listening:listening.stop()
	best=maxi(best,score)
	record+=score
	var reward=score*7+(8 if score==3 else 0)
	report="出餐 %d / 3    ·    "%score
	if score==0:report+="这盘没烤好，按 R 再试。"
	elif host.paid(at):report+="今天已收过工钱，师傅留了一串给你。"
	else:
		host.claim(at)
		g.scrap+=reward
		g.points(10*score)
		host.a.restore_meal(6.*score,25.*score)
		report+="+%d 零件    ·    恢复体力"%reward
		g.save()
	g.sound("ping",-8.,1.13)

func step(dt):
	if not busy or pause or ready:return
	frame()
	activity+=dt
	lamp.light_energy=1.21+.17*sin(activity*14.)+.087*sin(activity*24.)
	if activity<1.:return
	time=maxf(.0,time-minf(dt,.083))
	for j in 3:
		var t=timers[j]
		if t.plated:continue
		if t.turn>0.:t.turn=maxf(.0,t.turn-dt)
		else:
			var rate=RATES[j]*(.97+.063*sin(activity*1.53+1.8*j))
			t.heat[t.side]+=minf(dt,.083)*rate
			t.heat[1-t.side]+=minf(dt,.083)*rate*.075
		refresh(j)
	if time<=0.:
		plate()
		finish()

func action(s):
	if s=="grill_exit":g.menu("")
	elif s=="grill_reset":
		var item=at
		clear()
		g.menu("")
		open(item)
	elif s=="grill_plate":plate()
	elif s=="grill_pause" and not ready:
		pause=not pause
		if listening:listening.stream_paused=pause
	elif s.begins_with("grill_flip_"):flip(int(s[-1]))

func key(code):
	if code==KEY_ESCAPE or code==KEY_E:g.menu("")
	elif code==KEY_SPACE:plate()
	elif code==KEY_P:action("grill_pause")
	elif code==KEY_R:action("grill_reset")
	elif code>=KEY_1 and code<=KEY_3:flip(code-KEY_1)

func clear():
	if not busy:return
	if listening:
		listening.stop()
		listening.stream_paused=false
	busy=false
	lamp.visible=false
	for part in portions:
		part.set_instance_shader_parameter("roast",Vector4(.78,.61,.0,.0))
		part.position.y=ROW.y
		part.visible=true
	at={}
	portions.clear()
	timers.clear()
	g.arms.visible=true
	g.cam.fov=69.
	g.update_cam()

func draw(u):
	if not busy:return
	var dark=Color("0b1c20ef")
	u.box(0,0,1600,122,dark)
	u.txt(at.title,59,56,29,u.WHITE)
	u.txt("把两面都烤到绿区，按空格出餐。中间火旺，先翻中排。",59,94,18,u.ASH)
	u.txt("%02d s"%ceili(time),964,78,38,u.AMBER,u.nums,2)
	u.btn("grill_pause","继续" if pause else "暂停",1036,33,152,55,false,"P",18)
	u.btn("grill_reset","重来",1204,33,145,55,false,"R",18)
	u.btn("grill_exit","离开",1364,33,176,55,false,"ESC",18)
	for j in 3:
		var x=202.+j*404.
		var t=timers[j]
		u.box(x,636,383,161,dark)
		var done=t.heat.min()>=.61 and t.heat.max()<=1.041
		var line="可以出餐" if done else ("烤焦了" if t.heat.max()>1.041 else "加热中")
		if t.plated:line="已出餐" if t.ok else "已撤下"
		u.txt(TITLES[j],x+23,674,21,u.WHITE)
		u.txt(line,x+354,674,18,u.GREEN if done else u.AMBER,u.cn,2)
		for n in 2:
			var y=700.+n*29.
			var value=t.heat[n]
			u.txt("正面" if n==0 else "背面",x+23,y+7,16,u.AMBER if n==t.side else u.ASH)
			u.box(x+89,y-4,244,10,Color("475053"))
			u.box(x+211,y-4,86,10,Color("49936a"))
			u.box(x+297,y-4,36,10,Color("9e4433"))
			u.box(x+87+minf(244.,value*200.),y-9,5,20,u.WHITE)
		if not t.plated:u.btn("grill_flip_"+str(j),"翻面",x+24,749,335,39,false,str(j+1),17)
	if ready:
		u.box(262,811,1076,60,dark)
		u.txt(report,800,850,21,u.AMBER,u.cn,1)
	elif pause:u.txt("暂停",800,451,48,u.WHITE,u.cn,1,true)
	else:u.btn("grill_plate","端走双面已熟的肉串",597,811,406,60,true,"SPACE",19)
