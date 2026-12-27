extends RefCounted
# Local actors are reused. Their routes remain in metres in the scene,
# independent of which subregion of the atlas is currently selected.
const Plan=preload("res://scripts/east29_plan.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const CAST=[4,10,2,36,5,18,17,9,6,16,7,8,3,1,31,34,37,39,40,41,23,38]
const GIVEN=["杨秋","江宁","季小满","李安","顾明帆","周悦","许晓弦","顾阿姨","方海","陈师傅","林川","王师傅","冯晓","应禾","郑芊","黎蔚","齐帆","苏知夏","徐潇","姚源","高原","孙岚","杜明","陈瑶","苏和","安桐","叶知安","李珊","乔芷","周云"]
const CHAT=[
	["门口那辆蓝车留给你。菜地刚浇过水，晚上回来记得把厨房灯关了。","隔壁阿婆馄饨卖完就歇业。炉灶在院子最里面，冰箱旁边。"],
	["早市的鱼先看鳃，再闻味。要煎得漂亮，回家先把鱼身擦干。","老何的货在里头那排。蔬菜和鱼别闷在同一个袋子里。"],
	["傍晚来打球的人多。坐一站到文体中心，再往东走就是江。","前阵子风大，体育馆收留过半条街的人。现在总算能开场了。"],
	["从这里向南走，天快黑的时候，双塔会在江里亮两回。","楼顶那几间教室还给孩子们留着。乐器都是从水里捞起来的。"],
	["小广场这辆车能上环线。沿江有风，开慢点，看看天边的颜色。","从望湖路往西一直走，就能看见成片的稻子。"],
	["看见红十字灯，里面就有人值班。想休息的话，还是回家睡得安稳。","路上碰见了感染者，先找地方包扎。药房在急诊楼旁边。"],
	["挑刚展的两片嫩叶。采得太狠，来年山上的香味就淡了。","早晨山上露水重。等太阳出来，把茶叶摊开再收。"],
	["木桥有点年头了。我小时候，水巷两侧住的都是做酱的。","城里的车到这儿就要减速。渠那边，天没亮就有人挑着菜进城了。"],
	["看田埂上那几只白鹭。站远点，别一脚踏进水里把它们惊跑了。","收晚稻那几天，全家都守着天。来阵风，就跟海浪似的。"],
	["想挖藕就找荷叶最密的地方，顺着茎摸下去。记得把泥冲干净。","芦苇深处有鸟窝，天黑前别在那儿试枪。"],
	["我每天过涵碧桥去城里上工。清早第一束阳光，刚好落到湖面。","以前从湖西绕一大圈才到市区。你看，有座桥就是好。"],
	["沿水库堤顶看远山，层层叠叠一直到林场。雨后石头滑。","林道上捡到的工具都挂在值班室门口。有人会回来的。"],
	["好橘子皮薄，轻捏还会弹回来。有空替我尝尝南坡这几棵。","大棚里这批瓜是留给城里诊所的，隔壁还有熟透的番茄。"],
	["干了半辈子机修，最怕桥上爆胎。动身去海边前先把轮胎看一眼。","南边的路通港区，过了码头就能听见风机的声音。"],
	["蓝箱子搬完，今天最后一趟船就走。黄线里面别站人。","风一过六级，吊机就停工。那一排红顶库房可以避雨。"],
	["叶片转得慢，风声可一点都不小。过跨海桥，留意侧风。","天晴的时候，对岸白塔顶上那盏灯，像落在水面的一颗星。"],
	["这桥刚通那年，我们都上去拍了照。往南走，能吃到久违的冰。","老街的铺子都藏在连廊里。下雨天，慢慢逛也不用打伞。"],
	["糖水铺就在骑楼下。别着急，等那一勺桂花蜜在盅里散开。","墙上的水痕是上次大潮留下的。留下来的人，把铺子又开了起来。"],
	["海上的人都认得那座石门。过桥往东，在山村南边。","小黄鱼刚上岸，带两条回去。锅里盐不用多，一点就够鲜。"],
	["海边有座穿了洞的岩壁。小时候我们都管它叫鲸鱼门。","风浪大时别下水。上山拐个弯，能把两边的海都望见。"],
	["椰林里有一条小路，走到底就是海。今天落日应该很好看。","涨潮之前，沙滩上那些贝壳还来得及捡。"],
	["这儿的礁盘下得慢，近岸也可能搁浅。把船开到深色的水里去。","我家那位在街口补网。把树荫里的凳子挪来，坐着等一会儿吧。"],
	["守塔人从来不关窗。隔着玻璃，你听不见船上的人喊什么。","北面的桥通往听风岬。夜里走，看红灯在哪里一闪一闪。"],
	["小区刚换了电闸。晚上你回来，门岗有人认得你。","我妈缫了三十年的丝。老厂拆了，厂里那排树倒是留下来了。"],
	["桑田集的塘以前是养鱼的，后来有人种了莲，一夏天都开着。","吃碗面再走吧。今天晒的丝，傍晚还得收回来。"],
	["青花画上去时黑黢黢的，得等它出窑才能见到蓝。","展厅里有只补过的碗，仔细看能找到六枚小小的锔钉。"],
	["过了哨卡，听见动静先找块石头躲一躲，别朝树林里乱开枪。","见到山上的守夜人，帮我告诉他灯泡明天就到。"],
	["晚上别拿手电直照台长，他正等着眼睛适应黑暗呢。","天气最晴的时候，山脊上连城里的灯都看得清。"],
	["泡一会儿就得出来坐坐，别忘了喝水。","我在门口放了几双干拖鞋。下雨天石头滑，走慢点。"],
	["木头入窑得等火舌收回去，往里塞得太快，坯子上就容易落灰。","窑口的碎瓷片别踩，随手捡一块还能看见釉。"],
	["别忘了码头在路南。开船时记得先把船头转向外海。","我一闭眼就知道船到没到。大船靠岸，窗户总是先响两声。"],
	["小船往南一开就出港了。退潮时慢点，外头有暗礁。","今天孩子们都到码头上等鱼回来了。晚了就只剩一桌空盘子。"],
	["山口的风走得比车快。要去湖边，在查验亭旁边等双关线。","这边一落雪，桥头的红拱最容易认。"],
	["湖边那家小旅馆，窗台上晒被子的房间能看到对岸。","站到栈桥尽头，等风停下来，你就知道白帆湖名字怎么来的。"],
	["最早上市的奶酪细嫩些。要带上路，就挑外面起了硬皮的。","牧场东边是桥。傍晚桥洞下面还有光。"],
	["过了桥沿山道一直走，回头看能见到水雾。","水声太大，隔着桥要把手举得高高的，人家才看得见。"],
	["山上天黑得快。我在客房里留了灯，别在林子里过夜。","今天有人沿着山路走了十里，只为了赶回来吃热汤。"],
	["钟楼的影子过了街角才轮到我值班。","我小时候跟着外婆来赶集，听见钟响就知道该回家了。"],
	["葡萄架下的凳子擦过了。走累了就坐会儿。","海上起雾的时候，潮气会一直爬到果园的石墙上。"],
	["顺着斜拉桥下山就是杉谷。从南站往东走，能看到林场。","远处的桥灯亮了。林场的人大概已经下班了。"],
	["北边栈桥还有位置。早晨太阳照着海，白得睁不开眼。","最后一班船走了，港务处总会给来晚的人留盏灯。"],
	["我小时候常去西崖捡贝壳。现在那边晚上会有别的脚步声。","海蚀洞的石壁能记住潮水。你看那几道盐印子。"],
	["到山顶前先摘几串葡萄带着，回程就好走了。","趁太阳还没落，从酒庄北面的坡爬上去，能望见对岸。"],
	["磨坊今天开了。面包房的人一早就来等新面粉。","外面热得慌。不着急走就坐在水边，风从那儿过。"],
	["从这儿出发往西走，能到机场。先去热汤摊垫一垫？","海湾里那几条小船天亮就出发，傍晚一条跟一条回来。"]
]
var east
var w
var g
var grid={}
var actors={}
var waitlist=[]
var pool={}
var tick_time=.0
var born=-1
var last=Vector3(1.e7,1.e7,1.e7)
var focus=-1
var talk=-1
var text=""
var timer=.0
var chatter={}
var total=0
var density=16
var market=[]
var crowds=[]
var stops=[]
var stamp=.0

func _init(region):
	east=region
	w=east.w
	g=w.g
	density=11 if g.fast else 18
	for a in east.props.stores:
		if a.kind=="market":
			for booth in east.props.landmarks.stalls():
				var id=mark(a.tr*booth.npc,a.tr.basis.get_euler().y+booth.yaw,"stall",a.town)
				market.append({"id":id,"title":booth.title,"town":a.town,"counter":a.tr*booth.counter,"visitor":a.tr*booth.visitor,"npc":a.tr*booth.npc,"place":a})
		else:
			a["vendor"]=mark(a.npc,a.tr.basis.get_euler().y,"clerk",a.town)
	for building in east.props.lots:
		for person in building.spec.get("staff",[]):
			mark(building.tr*person[0],building.tr.basis.get_euler().y+person[1],"curator",building.town)
	for p in east.city.posts:mark(p[0],p[1],p[3],p[2])
	for j in Stops.POINTS.size():
		var dir=Stops.direction(j)
		var q=Stops.POINTS[j]-dir*3.68
		var facing=Vector2(dir.y,-dir.x)
		var a=Vector3(q.x,2.52,q.y)
		mark(a,atan2(facing.x,facing.y),"bus",Sites.closest(q))
	for j in range(-6,7):
		for i in range(-6,7):
			var q=Plan.node(i,j)
			if i<6:pavement(q,i,j,true)
			if j<6:pavement(q,i,j,false)
			if j%3==0 and i%3==0 and absi(i)<6 and absi(j)<6:
				for n in 2:
					var t=Vector3.RIGHT if n==0 else Vector3.BACK
					var side=Vector3.BACK if n==0 else Vector3.RIGHT
					var mid=q+side*(10.11 if (i+j+n)%2==0 else -10.11)+Vector3.UP*.018
					mark(mid-t*10.6,.0,"cross",Sites.closest(w.xy(q)),mid+t*10.6,n)
	for a in east.villages.settlers:mark(a[0],a[1],a[2],a[3])
	for gate in east.guard.gates:
		mark(gate.mat*Vector3(-10.37,2.806,2.472),gate.mat.basis.get_euler().y+PI,"ranger",gate.id)
	for n in east.county.stands.size():
		var row=east.county.stands[n]
		if n%3==0 or row[3] in ["farm","home","courtyard"]:
			var p=row[0]
			p.y=ground_y(p)
			mark(p,row[1],"villager",row[2])
	for n in range(Sites.TOWNS.size()):
		var j=Sites.FIRST+n
		if j<207:continue
		var p=Sites.arrival(w,j)
		p.y=ground_y(p)
		var tangent=Basis(Vector3.UP,deg_to_rad(Sites.TOWNS[n][3])).x
		for k in [-1.,1.]:
			var a=p+tangent*(3.*k)
			var b=p+tangent*(18.*k)
			a.y=ground_y(a)
			b.y=ground_y(b)
			if clear_path(a,b):mark(a,atan2(tangent.x*k,tangent.z*k),"lane",j,b)

	east.squares.populate(self)

func ground_y(p):
	return w.height(p.x,p.z)+.018

func clear_path(a,b):
	for i in 8:
		var p=a.lerp(b,i/7.)
		if east.props.contains(p,.46) or east.lane.blocks(w.xy(p),.42) or w.land.trail(p.x,p.z)<5.76 or absf(p.y-ground_y(p))>.42:return false
	return true

func key(p):
	return Vector2i(floori(p.x/91.),floori(p.z/91.))

func mark(a,angle,role,place,b=null,control=-1):
	var record={"a":a,"b":b if b!=null else a,"role":role,"face":angle,"id":total,"site":place,"control":control,"name":GIVEN[(total*17+place*5)%GIVEN.size()]}
	var block=key(a)
	if not grid.has(block):grid[block]=[]
	grid[block].append(record)
	if role=="cross":crowds.append(record)
	if role=="bus":stops.append(record)
	total+=1
	return total-1

func pavement(q,i,j,horizontal):
	var tangent=Vector3.RIGHT if horizontal else Vector3.BACK
	var normal=Vector3.BACK if horizontal else Vector3.RIGHT
	var width=Plan.half(j if horizontal else i)
	var length=112. if horizontal else 96.
	for sign_side in [-1.,1.]:
		var foot=q+normal*(width+1.21)*sign_side+Vector3.UP*.015
		var a=foot+tangent*13.
		var b=foot+tangent*(length-13.)
		var middle=a.lerp(b,.5)
		var id=Sites.closest(w.xy(middle))
		var blocked=false
		for stop in Stops.POINTS:
			if stop.distance_squared_to(w.xy(middle))<9.:blocked=true
		if blocked:
			# Avoid the stop furniture, leaving a gap for the boarding queue.
			mark(a,.0,"lane",id,middle-tangent*9.)
			mark(b,.0,"lane",id,middle+tangent*9.)
		else:
			mark(a,.0,"lane",id,b)
			if width>6.9:mark(b,.0,"lane",id,a)

func people_near(p:Vector3,radius:float)->bool:
	var sq=radius*radius
	for i in actors:
		if actors[i].node.visible and actors[i].node.position.distance_squared_to(p)<sq:return true
	return false

func evacuate():
	waitlist.clear()
	talk=-1
	timer=.0
	focus=-1
	for r in actors.values():
		var p=r.node.position
		var refuge=east.watch.HOME+Vector3(clampf(p.x-east.watch.HOME.x,-9.,9.),0,-19.)
		var best=60.*60.
		for lot in east.props.nearby(p):
			if not lot.inside or lot.kind in ["court","containers","crane"]:continue
			var q=lot.entry+lot.front*.56
			var d=p.distance_squared_to(q)
			if d>=best or absf(q.y-p.y)>1.24:continue
			if not w.threat.safety.clear(p,q):continue
			best=d
			refuge=q
		w.threat.safety.evacuate(r,refuge)

func withdraw(d):
	for r in actors.values():
		if r.safety.evac:w.threat.safety.tick(r,d)

func pool_out(i):
	var r=actors[i]
	w.threat.safety.remove(r)
	r.anim.active=false
	r.node.visible=false
	pool[r.suit]=r
	actors.erase(i)
	if talk==i:timer=.0
	if focus==i:focus=-1

func stop():
	if actors.is_empty() and waitlist.is_empty():return
	for i in actors.keys():pool_out(i)
	waitlist.clear()
	talk=-1
	last=Vector3(1.e7,1.e7,1.e7)

func refresh(p):
	last=p
	tick_time=.39
	var entries=[]
	var here=key(p)
	for x in range(-2,3):
		for z in range(-2,3):
			for row in grid.get(here+Vector2i(x,z),[]):
				if row.has("social") and (w.hour<6. or w.hour>21.) and row.social!=0:continue
				var active=actors.has(row.id)
				var q=actors[row.id].node.position if active else row.a
				if not active and row.role=="lane":
					q=Geometry3D.get_closest_point_to_segment(p,row.a,row.b)
				var d=q.distance_to(p)
				if d>90.:continue
				if active:d-=10.
				if row.role in ["clerk","stall"]:d+=4.
				if row.role=="cross":d-=6.
				entries.append([d,row])
	entries.sort_custom(func(a,b):return a[0]<b[0])
	var active_ids={}
	waitlist.clear()
	for j in mini(density,entries.size()):
		var row=entries[j][1]
		active_ids[row.id]=true
		if not actors.has(row.id):waitlist.append(row)
	for i in actors.keys():
		if not active_ids.has(i):pool_out(i)

func create(suit):
	var who=w.relay.tailor.CAST[suit][1]
	var person="~"+w.relay.LEADS[who]
	var node=w.places.k.model(person,Vector3.ZERO,.0,Vector3.ONE*(.997+.034*sin(suit)),86.,w.root)
	w.relay.tailor.uniform(node,suit,1)
	var anim=node.find_child("AnimationPlayer",true,false)
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	var face=node.find_child("Body",true,false)
	var keys_used={}
	if face:
		for i in face.get_blend_shape_count():
			var tag=str(face.mesh.get_blend_shape_name(i))
			if tag in ["eyeBlinkLeft","eyeBlinkRight","jawOpen","mouthSmileLeft","mouthSmileRight","browInnerUp"]:keys_used[tag]=i
	return {"node":node,"anim":anim,"face":face,"blend":keys_used,"suit":suit}

func spawn(row):
	var used={}
	for actor in actors.values():used[actor.suit]=true
	var suit=0
	for i in CAST.size():
		suit=CAST[(row.id*13+i)%CAST.size()]
		if not used.has(suit):break
	var r=pool.get(suit)
	if r==null:r=create(suit)
	else:pool.erase(suit)
	var phase=row.id*2.053
	var lane=row.role=="lane"
	var pos=row.a
	if lane:pos=row.a.lerp(row.b,.07+.86*fposmod(phase+g.clock_s*.009,1.))
	var to_b=not lane or row.id%2==0
	var target=row.b if to_b else row.a
	var yaw=atan2(target.x-pos.x,target.z-pos.z) if lane or row.role=="cross" else row.face
	r.node.position=pos
	r.node.rotation.y=yaw
	r.node.visible=true
	r.anim.active=true
	r.anim.speed_scale=.98
	r.anim.play("Idle")
	r.anim.advance(fposmod(phase,.97))
	r.merge({"row":row,"to_b":to_b,"phase":phase,"wait":.254,"walking":false,
		"has_crossed":false,"social":.0,"change":3.4+fposmod(phase,3.7),"dt":.0,
		"pace":1.015+.37*fposmod(row.id*.574,1.)},true)
	w.threat.safety.enroll(r,"east"+str(row.id),row.name)
	actors[row.id]=r

func idle(r,turn,dt):
	if r.walking:
		r.anim.speed_scale=.996
		r.walking=false
		r.anim.play("Idle",.18)
	r.node.rotation.y=rotate_toward(r.node.rotation.y,turn,3.86*dt)
	if not r.anim.is_playing():r.anim.play("Idle",.23)

func walk_allowed(row):
	if row.role!="cross":return true
	var clock=fposmod(g.clock_s+(30. if row.control==1 else .0),60.)
	if clock>11.34:return false
	var traffic=east.traffic.flow
	if not traffic:return true
	var line=w.xy(row.b-row.a).normalized()
	var center=w.xy((row.a+row.b)*.5)
	for car in traffic.near:
		if absf(car.f.dot(line))>.6:continue
		var d=car.p-center
		if absf(d.dot(line))<8.9 and absf(car.f.dot(d))<car.half+1.83:return false
	return true

func tick(r,d,me):
	var row=r.row
	var pos=r.node.position
	var dest=me-pos
	var gap=dest.length()
	r.dt+=d
	if gap>27. and r.dt<.062:return
	var dt=r.dt
	r.dt=.0
	if w.threat.safety.tick(r,dt):
		if row.id==talk:
			timer=.0
			talk=-1
		if row.id==focus:focus=-1
		return
	var talking=timer>.0 and row.id==talk
	var friendly=not w.riding() and gap<3.07
	if gap<8.27:
		var t=g.clock_s+r.phase
		for tag in r.blend:
			var amount=.0
			match tag:
				"eyeBlinkLeft","eyeBlinkRight":amount=1.-smoothstep(.01,.109,absf(fposmod(t,3.934)-.31))
				"jawOpen":amount=.144+.095*sin(t*24.)+.058*cos(t*10.) if talking else .0
				"mouthSmileLeft","mouthSmileRight":amount=.29 if friendly else .04
				"browInnerUp":amount=.16 if talking else .0
			r.face.set_blend_shape_value(r.blend[tag],amount)
	if talking or (friendly and (row.a==row.b or focus==row.id or gap<1.33) and not r.has_crossed):
		idle(r,atan2(dest.x,dest.z),dt)
		if not talking and r.social<0. and row.id%3==0:
			r.anim.play("Wave",.22)
			r.social=11.
		r.social-=dt
		return
	r.social-=dt
	if row.a==row.b:
		idle(r,row.face+.284*sin(r.phase+g.clock_s*.675),dt)
		r.change-=dt
		if r.change<0.:
			r.change=8.5+fposmod(r.phase,4.67)
			r.anim.play("Think",.29)
		return
	var target=row.b if r.to_b else row.a
	var diff=target-pos
	diff.y=.0
	if diff.length_squared()<.005:
		r.to_b=not r.to_b
		r.has_crossed=false
		r.wait=2.+fposmod(r.phase,3.96)
		idle(r,r.node.rotation.y,dt)
		return
	var yaw=atan2(diff.x,diff.z)
	r.wait-=dt
	if r.wait>.0 or (not r.has_crossed and not walk_allowed(row)):
		idle(r,yaw,dt)
		return
	r.node.rotation.y=rotate_toward(r.node.rotation.y,yaw,4.27*dt)
	if absf(angle_difference(r.node.rotation.y,yaw))>.43:return
	if not r.walking:
		r.walking=true
		r.has_crossed=row.role=="cross"
		r.anim.play("route/Walk",.19)
	var pace=1.692 if r.has_crossed else r.pace*(1.16 if w.weather.wet>.42 else 1.)
	r.anim.speed_scale=pace/r.node.get_meta("stride",1.14)
	pos=pos.move_toward(pos+diff,dt*pace)
	if row.site>206:pos.y=ground_y(pos)
	r.node.position=pos

func detect():
	if w.riding() or w.binoculars or w.photo.active or g.ads:return -1
	var pick=-1
	var score=.927
	for i in actors:
		if w.threat.safety.busy(actors[i]):continue
		var offset=actors[i].node.position+Vector3.UP*1.397-g.cam.global_position
		var length=offset.length()
		if length>3.42 or length<.25:continue
		var towards=offset/length
		var dot=-g.cam.global_basis.z.dot(towards)
		if dot>score and not g.ray(g.cam.global_position,towards,length-.176):
			score=dot
			pick=i
	return pick

func step(dt):
	var p=g.player.position
	tick_time-=dt
	if tick_time<=.0 or p.distance_squared_to(last)>64.:refresh(p)
	stamp-=dt
	if not waitlist.is_empty() and stamp<=0. and Engine.get_process_frames()!=born:
		born=Engine.get_process_frames()
		spawn(waitlist.pop_front())
		stamp=.051
	timer=maxf(.0,timer-dt)
	focus=detect()
	for r in actors.values():tick(r,dt,p)

func prompt():
	if not actors.has(focus) or timer>.0:return ""
	return "E   和"+actors[focus].row.name+"聊聊"

func interact():
	var pick=detect()
	if not actors.has(pick):return false
	talk=pick
	var r=actors[pick]
	var i=r.row.site-Sites.FIRST
	var index=chatter.get(pick,0)
	chatter[pick]=index+1
	text=CHAT[i][index%2]
	if r.row.has("social"):
		if r.row.site==242:
			var stage=east.visits.modes.lantern.stage
			if stage==3:text="我昨晚也看见回信了。明早远潮号进港，一起去接船吧。"
			elif stage==2:text="我认得这片玻璃，洞口外那盏灯上就缺这一块。"
			elif index%3==1:text="去海边吗？往村子西南走，沿木牌旁边的小路下去。"
		if r.row.social==2 and index%3==2:text="早市摊位缺个称重的，问问看。干完活儿有东西带回家。"
		if w.weather.wet>.41 and index%3==2:text="棚下那张桌子还空着，先坐会儿避避雨。"
		if r.row.site==241 and index%3==1:text="往北走到栈桥，潮汐号开往北岸。上层吹风凉快，船舱不淋雨。"
	if r.row.role=="ranger":
		var setting=east.guard.settings[r.row.site]
		if index%2==0:text="你的车我认得。夜里过门别熄灯，这里经常起雾。"
		elif setting.policy==0:text="炮台停着呢。要我接防，去台阶旁的绿箱子接上电。"
		else:text="电网还剩 %d 格。门下要是有人，等他走远了才会关。"%int(setting.cell)
	if r.row.role=="curator" and index%2==0:
		text="正中的莲瓶能看见细笔勾出来的花脉。临过花样，再去南窑试试。" if i+201==226 else "镜筒旁的手轮还能用。循着星图上的亮斑，慢慢移。"
	if r.row.role=="bus" and index%2==0:text="站牌下等一会儿就好。公交靠右进站，别往马路中间走。"
	if r.row.role=="gate" and index%2==0:text="欢迎回家。穿过院子，前头亮着门牌的那一户就是。"
	if r.row.role=="park" and index%2==0:text="在公园坐一会儿，等太阳落下去，江面上能看到楼里的灯。"
	timer=clampf(2.28+text.length()*.094,4.33,7.4)
	idle(r,r.node.rotation.y,.03)
	r.anim.play("Talk",.16)
	return true

func draw(u):
	if timer<=.0 or not actors.has(talk) or w.riding() or g.ads:return
	var row=actors[talk].row
	var width=clampf(u.cn.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+74.,482.,1128.)
	u.box(800.-width*.5,601,width,86,Color("09181eee"))
	u.box(800.-width*.5,601,3,86,u.AMBER)
	u.txt(row.name+"    /    "+Sites.name_of(row.site),800,631,16,u.AMBER,u.cn,1)
	u.txt(text,800,665,19,u.WHITE,u.cn,1)
