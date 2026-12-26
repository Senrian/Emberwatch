extends RefCounted
# The boxes, contour map and walking directions share the footpath station
# numbers. A stamp records the visit, without locking discovery order.
const CHAIN=[42,146,230,317,389,479,518]
const PLACES=["杉泉","回声滩","雾落潭","鹿鸣滩","白鹿桥","双瀑潭","归海口"]
const TITLES=["一把油纸伞","旧哨子","洪水刻度","第三扇窗","过桥的人","没有邮戳","留灯"]
const DATES=["四月  ·  初八","四月  ·  十七","五月  ·  初三","五月  ·  十五","五月  ·  十九","五月  ·  廿一","五月  ·  廿四"]
const CLUES=[
	"溪水刚从石缝出来就转了个弯。松针落得厚，\n红邮箱钉在南岸一双旧枕木上。",
	"往上游走，水声小下来的地方有一汪浅水。\n站远些，翠鸟常在低枝下捕鱼。",
	"沿着雾落潭西侧的小路走，抬头能看到瀑布。\n邮亭的屋檐很低，正好够两人躲雨。",
	"从白鹿桥南岸逆流，爬过一段急坡。\n鹿鸣滩的水面很宽，有时能看见一对野鸭。",
	"走过白鹿桥，到了南岸沿右手边找一找。\n木檐下挂着一盏灯，下面是旧日的邮路。",
	"白鹿桥南岸往东，沿黄线走下缓坡。\n双瀑潭边有座缆渡，对岸的灯通往水文站。",
	"站在双瀑潭边，向下游走到咸风吹来的地方。\n河道在最后一个弯里，贴着山脚流向海湾。"]
const LETTERS=[
	"阿禾，小满要去下游换盐，你跟着她走。\n\n伞骨我接好了，开的时候别使蛮劲。去年你\n在伞里画的那条鱼，我没有擦掉。\n\n这回我送到杉泉，再往下就是你领路了。",
	"爸，你给的哨子吓跑了两只鸭子。\n\n我把它挂回了邮箱上。小满说，山里回声会\n把我们的位置告诉不该听见的东西。\n\n下次来接我，在水面上晃两下手电就好。",
	"今晚水位过了第二道刻痕。\n\n我把守桥的人都叫了起来。桥上的马蹄印\n只到河心，绳子另一头缠在了水底。\n\n你要是到这儿就别往下走了。等我。",
	"我跟着鹿走了南边的坡。它们肯走的路，\n人总能走下去。\n\n小满的脚崴了，我们在这里歇了两夜。天晴\n的时候能看见镇子的灯。\n\n爸，咱家第三扇窗怎么一直亮着？",
	"阿禾，今天我们把最后一块桥板钉好了。\n\n看见你留在南岸的两道白粉笔印，我就知道\n你们都过去了。我打发另外三个人回镇上，\n自己又在桥边站了一会儿。\n\n窗边，是你娘留的小油灯。",
	"这封信就不贴票了。\n\n小满已经能跑了。她说你把桥头那盏灯换了\n三次灯芯，怕我们天黑认不出路。\n\n我明天搭最后一趟船回北岸，到时候你可\n别又站在河里等。",
	"阿禾，收到你的信才想起来，送了半辈子邮，\n这是头一回有人把信送到了我手里。\n\n锅里有鱼，靴子在炉边。今晚起风，回到家\n记得把门带上。\n\n我会把灯留到你回来。"]
const SCALE=717./906.
const START=Vector2(-1776.,-291.)
const MAP=Rect2(140.,107.,717.,717.)
var w
var g
var k
var path:PackedVector2Array
var poly=PackedVector2Array()
var km=PackedFloat32Array()
var profile=PackedVector2Array()
var houses=[]
var read_mask=0
var guide=-1
var current=4
var chart_open=false
var nearest=-1
var layer
var action_time=0.
var busy=-1
var fresh=false

func _init(world):
	w=world
	g=w.g
	k=w.places.k
	var line=FileAccess.get_file_as_bytes("res://assets/canyon/whitehart.path.trail")
	path=line.to_vector2_array()
	var dist=.0
	for idx in path.size():
		if idx>0:dist+=path[idx].distance_to(path[idx-1])
		km.append(dist)
		if idx>=11 and idx<=531:
			poly.append(paper(path[idx]))
	for idx in range(11,532):
		var q=path[idx]
		var x=180.+(km[idx]-km[11])/(km[531]-km[11])*283.
		profile.append(Vector2(x,775.-clampf(w.height(q.x,q.y)+8.,.0,204.)*.34))
	for id in CHAIN.size():post(id)

func paper(p):
	return MAP.position+(p-START)*SCALE

func visited(id):
	return id>=0 and id<CHAIN.size() and bool(read_mask & (1<<id))

func seen():
	var n=0
	for i in CHAIN.size():
		if visited(i):n+=1
	return n

func state():
	return {"read":read_mask,"walk":guide}

func restore(data):
	cancel()
	read_mask=clampi(int(data.get("read",0)),0,127)
	guide=clampi(int(data.get("walk",-1)),-1,6)
	for i in houses.size():
		houses[i].flag.rotation.z=-PI*.5 if visited(i) else 0.
		houses[i].mail.visible=not visited(i)
		houses[i].door.rotation.x=0.

func cancel():
	chart_open=false
	if busy!=-1:houses[busy].door.rotation.x=0.
	nearest=-1
	busy=-1
	action_time=0.
	fresh=false

func home(id):
	var q=path[CHAIN[id]]
	return Vector3(q.x,w.height(q.x,q.y)+.19,q.y)

func post(id):
	var idx=CHAIN[id]
	var forward=(path[idx+4]-path[idx-4]).normalized()
	var towards=Vector2(-forward.y,forward.x)
	var pt=path[idx]+towards*2.37
	var base=Vector3(pt.x,w.height(pt.x,pt.y),pt.y)
	var angle=atan2(-towards.x,-towards.y)
	k.region=214+id
	k.at(base,angle)
	for side in [-1.,1.]:
		var x=side*.716
		k.b(Vector3(x,.82,0),Vector3(.165,2.878,.185),"ac8461","boards")
		k.b(Vector3(x,.08,0),Vector3(.189,.514,.214),"64452e","trim")
		k.b(Vector3(x,.278,0),Vector3(.195,.067,.225),"64493a","rust")
		k.b(Vector3(x,1.86,.012),Vector3(.177,.074,.215),"4a3a30","steel")
		k.b(Vector3(x,2.169,.012),Vector3(.171,.173,1.08),"855630","boards")
		k.b(Vector3(x,1.986,.226),Vector3(.097,.083,.496),"976334","boards","box",Vector3(-.847,0,0))
		k.solid(Vector3(x,1.04,0.),Vector3(.171,2.33,.193))
		for z in [-.437,-.233,-.032,.169,.37,.571]:
			k.b(Vector3(side*.501,2.33,z),Vector3(1.05,.074,.194),"936745" if z<0 else "b88c68","boards","box",Vector3(0.,0.,-side*.254))
		k.b(Vector3(side*.497,2.292,.665),Vector3(1.072,.12,.069),"693e25","boards","box",Vector3(0.,0.,-side*.254))
		k.b(Vector3(side*.988,2.196,.033),Vector3(.084,.119,1.216),"493e2f","rust")
	k.b(Vector3(0.,2.445,.041),Vector3(.124,.137,1.242),"625445","rust","pipe",Vector3(PI*.5,0.,0.))
	k.b(Vector3(0.,1.952,.132),Vector3(1.697,.26,.12),"355953","boards")
	k.label3("%02d   %s   ·   河邮"%[id+1,PLACES[id]],Vector3(0.,1.946,.198),.116,"ffe6b6",0.,false).visibility_range_end=65.
	k.label3(PLACES[id]+"    /    河  邮",Vector3(0.,1.943,.055),.115,"e9d9b6",PI,false).visibility_range_end=56.
	for z in [1.832,2.072]:
		k.b(Vector3(0.,z,.196),Vector3(1.657,.014,.018),"bc8e49","steel")
	for j in 6:
		k.b(Vector3(0.,.729+j*.181,-.043),Vector3(1.48,.175,.09),"85654f" if j%2==0 else "977257","boards")
	k.solid(Vector3(0.,1.15,-.034),Vector3(1.431,1.273,.136))
	k.b(Vector3(0.,.714,.182),Vector3(1.78,.101,.626),"a3754f","boards")
	k.solid(Vector3(0.,.688,.196),Vector3(1.714,.133,.572))
	for x in [-.677,.677]:
		k.b(Vector3(x,.567,.176),Vector3(.113,.074,.522),"886344","boards","box",Vector3(-.786,0.,0.))
		for y in [.706,1.133,1.697,1.954]:
			k.b(Vector3(x,y,.102),Vector3(.033,.043,.033),"423728","steel","round",Vector3(PI*.5,0.,0.))
	for j in 8:
		k.b(Vector3(.13,1.105+j*.002,.196),Vector3(.632,.011,.249),"dec491","base","box",Vector3(0.,.017*j,0.))
	for j in [1.067,1.509]:k.b(Vector3(.124,j,.152),Vector3(.698,.059,.329),"a2371f","steel")
	for x in [-.2,.45]:
		k.b(Vector3(x,1.285,.16),Vector3(.044,.42,.324),"b43523","steel")
		k.b(Vector3(x,1.56,.156),Vector3(.026,.014,.309),"dd9768","steel")
	k.b(Vector3(.126,1.288,.023),Vector3(.673,.402,.048),"451b16","rust")
	k.solid(Vector3(.123,1.29,.16),Vector3(.697,.462,.314))
	var door=Node3D.new()
	w.root.add_child(door)
	door.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(.125,1.059,.322))
	var red=k.uniform("a62d19",.26,.53)
	piece(door,Vector3(.0,.219,.009),Vector3(.691,.446,.046),red)
	piece(door,Vector3(.0,.221,.036),Vector3(.4,.034,.019),"280e0c")
	piece(door,Vector3(.0,.257,.056),Vector3(.433,.026,.056),red)
	piece(door,Vector3(.0,.356,.085),Vector3(.2,.024,.039),k.uniform("cba05c",.51,.37))
	for s in [-1.,1.]:
		piece(door,Vector3(s*.085,.356,.051),Vector3(.024,.024,.074),"b08246")
		piece(door,Vector3(.31*s,.222,.037),Vector3(.015,.407,.015),"d39551")
		piece(door,Vector3(.0,.221+s*.201,.037),Vector3(.623,.014,.014),"d39551")
		piece(door,Vector3(.217*s,.005,.029),Vector3(.113,.042,.046),"513516")
	var mail=piece(door,Vector3(.029,.194,.075),Vector3(.267,.124,.012),"efdeb0")
	mail.rotation.x=-.52
	var flag=Node3D.new()
	w.root.add_child(flag)
	flag.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(.496,1.296,.217))
	piece(flag,Vector3(0.,.174,0.),Vector3(.026,.384,.019),"d1ac66")
	piece(flag,Vector3(.076,.329,0.),Vector3(.164,.096,.028),"bd3021")
	k.model("@wooden_lantern_01",Vector3(-.466,.774,.24),.38,Vector3.ONE*.73,73.)
	k.b(Vector3(-.466,.922,.24),Vector3(.109,.185,.109),"f9b25e","glow","round")
	var lamp=k.lamp(Vector3(-.433,1.07,.466),"ffbc75",2.2,4.8)
	k.flush()
	houses.append({"pos":base,"angle":angle,"door":door,"lamp":lamp,"flag":flag,"mail":mail})

func piece(parent,pt,dims,mat):
	var n=k.part(parent,pt,dims,mat)
	n.visibility_range_end=49.
	return n

func arrival():
	var p=home(current)
	return {"pos":p,"yaw":houses[current].angle+PI,"pitch":-.157}

func update_near():
	nearest=-1
	if not w.enabled or w.riding() or w.in_battle() or w.wayhouse.previewing:return
	var p=g.player.position
	for i in houses.size():
		var h=houses[i]
		if p.distance_squared_to(h.pos)>9.3:continue
		var offset=(p-h.pos).rotated(Vector3.UP,-h.angle)
		if offset.z>.126 and absf(offset.y)<1.4:
			nearest=i
			break

func step(dt):
	update_near()
	if action_time>0.:
		if busy>=0 and (g.hurt>.01 or not g.playing or w.in_battle() or w.riding() or g.player.position.distance_to(houses[busy].pos)>3.5):
			cancel()
			return
		action_time=maxf(.0,action_time-dt)
		if action_time==0. and busy!=-1:
			collect(busy)
			busy=-1
	for i in houses.size():
		var h=houses[i]
		var angle=1.46 if i==busy else 0.
		if not is_equal_approx(angle,h.door.rotation.x):
			h.door.rotation.x=move_toward(h.door.rotation.x,angle,dt*4.5)
		var lowered=visited(i) or (i==busy and action_time<.18)
		var tilt=-PI*.5 if lowered else 0.
		if not is_equal_approx(tilt,h.flag.rotation.z):
			h.flag.rotation.z=move_toward(h.flag.rotation.z,tilt,dt*6.)
		h.mail.visible=not lowered
		h.lamp.visible=w.land.night>.08 and g.player.position.distance_squared_to(h.pos)<67.*67.

func prompt():
	if busy!=-1:return "取信中"
	if nearest==-1:return ""
	return ("E    重读家书" if visited(nearest) else "E    取出家书")+"    /    "+PLACES[nearest]+"邮亭"

func interact():
	if busy!=-1:return true
	update_near()
	if nearest<0:return false
	if visited(nearest):
		open_chart(nearest)
		return true
	action_time=.613
	busy=nearest
	g.sound("metal",-13,1.13,houses[busy].pos)
	return true

func collect(id):
	if visited(id):return
	read_mask|=1<<id
	if guide==id:guide=-1
	g.points(45)
	fresh=true
	if seen()==7:
		g.scrap+=75
		g.skill_pts+=2
	g.save()
	g.sound("rank" if seen()==7 else "ping",-9,1.1)
	open_chart(id)

func map_texture():
	if not layer:
		var pixels=FileAccess.get_file_as_bytes("res://assets/canyon/whitehart_map.land")
		layer=ImageTexture.create_from_image(Image.create_from_data(906,906,false,Image.FORMAT_RGB8,pixels))
	return layer

func open_chart(id=-1):
	map_texture()
	chart_open=true
	w.logtab=false
	if id<0:
		if guide!=-1:current=guide
		else:
			var near=INF
			for i in houses.size():
				var d=g.player.position.distance_squared_to(houses[i].pos)
				if d<near:
					current=i
					near=d
	else:current=id
	g.menu("atlas")

func action(s):
	if s=="wild_chart":
		open_chart()
		return
	if not chart_open:return
	fresh=false
	match s:
		"wild_chart_out":
			chart_open=false
			w.viewed=23
		"wild_chart_set":
			guide=-1 if guide==current else current
			if guide>=0:w.selected=-1
			g.menu("")
			g.notice("已撤下邮路标记" if guide<0 else "白鹿步道    /    "+PLACES[guide]+"邮亭")
		"wild_chart_back":
			if visited(current):w.travel(-3)
		"wild_chart_prev":current=posmod(current-1,7)
		"wild_chart_next":current=(current+1)%7
		_:
			if s.begins_with("wild_chart_pt_"):current=clampi(int(s.trim_prefix("wild_chart_pt_")),0,6)

func walk_target(here):
	var nearest_xy=Geometry2D.get_closest_point_to_segment(here,path[11],path[12])
	var best=nearest_xy.distance_squared_to(here)
	var near=11
	var end=CHAIN[guide]
	if here.distance_squared_to(path[end])<19.*19.:return path[end]
	# Follow bends instead of directing a walker across the rapids, or
	# off the far side of a waterfall. Crossing from the north uses the bridge.
	var k0=w.rivers
	var offset=(g.player.position-k0.BRIDGE).rotated(Vector3.UP,-k0.YAW)
	if absf(offset.x)<12.8 and offset.z<21. and offset.z> -61.:
		return w.xy(k0.BRIDGE+Vector3(0.,0.,22.).rotated(Vector3.UP,k0.YAW))
	for idx in range(12,532,3):
		var d=here.distance_squared_to(path[idx])
		if d<best:
			best=d
			near=idx
	if best>98.*98.:return path[end]
	var distance=13.5 if best<64. else 3.2
	var sign_dir=signi(end-near)
	var next=near
	while next!=end and absf(km[next]-km[near])<distance:next+=sign_dir
	return path[next]

func draw_pin(u,here,heading):
	if guide<0 or w.riding() or g.ads:return
	var pos=w.xy(here)
	var pt=walk_target(pos)
	var delta=pt-pos
	var distance=roundi(pos.distance_to(path[CHAIN[guide]]))
	var bearing=wrapf(rad_to_deg(atan2(delta.x,-delta.y))-heading,-180.,180.)
	var x=800.+clampf(bearing,-50.,50.)*4.7
	u.draw_circle(Vector2(x,65),5,u.AMBER)
	var label=("<   " if bearing< -50. else "")+PLACES[guide]+"    %d m"%distance+("   >" if bearing>50. else "")
	u.txt(label,x,90,17,u.AMBER,u.cn,1,true)
	if distance>9. and distance<164. and absf(bearing)<52. and not g.cam.is_position_behind(Vector3(pt.x,w.height(pt.x,pt.y),pt.y)):
		var pixel=g.cam.unproject_position(Vector3(pt.x,w.height(pt.x,pt.y)+.65,pt.y))-u.origin
		if pixel.y>140. and pixel.y<740. and pixel.x>160. and pixel.x<1440.:
			u.draw_arc(pixel,5.,0.,TAU,19,Color("121e22cb"),3.7,true)
			u.draw_arc(pixel,5.,0.,TAU,19,u.AMBER,1.8,true)

func draw(u):
	var ink=Color("0c191df2")
	var line=Color("efe2c9")
	var soft=Color("f0deb2")
	var tint=Color("78edba")
	u.box(108,42,1384,818,Color("09181dfb"))
	u.box(108,42,1384,3,u.AMBER)
	u.txt("白 鹿 河 谷",140,86,25)
	u.txt("地形测绘    /    等高距 10 m    ·    南岸步道  1.1 km",857,85,17,u.ASH,u.cn,2)
	u.draw_texture_rect(layer,MAP,false)
	for i in 9:
		var d=(i+1)*100.*SCALE
		u.box(MAP.position.x+d,107,1.,717.,Color("f9eddb24"))
		u.box(140,MAP.position.y+d,717.,1.,Color("f9eddb24"))
	u.border(140,107,717,717,Color("eeeecc6c"))
	u.draw_polyline(poly,Color("382819d4"),5.,true)
	u.draw_polyline(poly,Color("ffd581"),2.33,true)
	var a=paper(Vector2(-1236,378))
	var b=paper(Vector2(-1217,425))
	u.draw_line(a,b,ink,6.,true)
	u.draw_line(a,b,Color("efbc72"),3.1,true)
	var station=paper(Vector2(-1368,104))
	u.draw_circle(station,6,ink)
	u.draw_circle(station,3.,u.WHITE)
	u.txt("林火瞭望站",station.x+14,station.y+5,16,u.WHITE,u.cn,0,true)
	var quay=paper(w.xy(w.ferry.SOUTH))
	var mouth=paper(w.xy(w.hollow.ENTRANCE))
	var pen=tint if w.hollow.reported else Color("f1ce89")
	u.draw_dashed_line(quay,mouth,pen,2.,4.,true,true)
	u.draw_circle(mouth,5.7,ink)
	u.draw_circle(mouth,3.7,pen)
	u.draw_line(mouth,mouth+Vector2(19.,-25.),ink,3.,true)
	u.txt("双瀑水文站" if w.hollow.known else "缆渡",mouth.x+21.,mouth.y-20.,15,pen,u.cn,0,true)
	for j in 2:
		var pt=paper(w.xy(w.rivers.PLUNGE[j]))
		u.draw_arc(pt,8,0,TAU,28,Color("bcecf0"),2.,true)
		u.txt("瀑",pt.x+13,pt.y+5,14,Color("eafffc"),u.cn,0,true)
	for i in CHAIN.size():
		var pt=paper(path[CHAIN[i]])
		var off=[Vector2(34.,-43.),Vector2(-54.,36.),Vector2(-71.,2.),Vector2(-72.,15.),Vector2(-24.,47.),Vector2(0.,49.),Vector2(37.,-45.)][i]
		var color=u.AMBER if i==current else (tint if visited(i) else line)
		var r=Rect2(pt+off-Vector2(47,15),Vector2(94,30))
		u.active["wild_chart_pt_"+str(i)]=r.merge(Rect2(pt-Vector2(11,11),Vector2(22,22)))
		u.draw_line(pt,pt+off,ink,2.,true)
		u.draw_circle(pt,8.,ink)
		u.draw_circle(pt,5.,color)
		if i==current:u.draw_arc(pt,12.,0.,TAU,31,color,2.,true)
		var bright=i==current or r.has_point(u.mouse)
		u.draw_rect(r,color if bright else ink)
		u.txt("0%d  "%(i+1)+PLACES[i],r.get_center().x,r.get_center().y+6.,16,u.INK if bright else color,u.cn,1)
	var me=paper(w.xy(g.player.position))
	if MAP.grow(-8.).has_point(me):
		u.draw_circle(me,10.3,ink)
		u.tri(me,-g.yaw,Color("ffffff"),8.1)
	if w.wayhouse.built:
		var hut=paper(w.xy(w.wayhouse.origin))
		if MAP.grow(-10.).has_point(hut):
			u.draw_rect(Rect2(hut-Vector2(5,5),Vector2(10,10)),u.AMBER)
			u.txt("前哨",hut.x,hut.y-11.,15,line,u.cn,1,true)
	u.box(155,123,156,34,ink)
	u.box(166,139,50*SCALE,3,line)
	u.box(166+50*SCALE,139,50*SCALE,3,u.AMBER)
	u.txt("100 m",297,145,13,line,u.nums,2)
	u.box(156,665,332,141,ink)
	u.txt("步道海拔",177,694,17,line)
	u.txt("%d m"%roundi(km[531]-km[11]),464,694,17,u.ASH,u.nums,2)
	for j in 3:u.box(180,707+34*j,283,1.,Color("e3dcc535"))
	u.draw_polyline(profile,soft,1.93,true)
	for i in CHAIN.size():
		var point=profile[CHAIN[i]-11]
		var col=u.AMBER if current==i else (tint if visited(i) else u.WHITE)
		u.draw_circle(point,6.,ink)
		u.draw_circle(point,3.9,col)
		if i==current:
			u.draw_arc(point,8.5,0.,TAU,24,col,1.68,true)
			u.draw_dashed_line(point,Vector2(point.x,779.),col,1.,3.,true,true)
	u.txt("杉泉",177,792,14,line)
	u.txt("归海口",467,792,14,line,u.cn,2)
	u.txt("N",809,150,19,line,u.nums,1,true)
	u.tri(Vector2(809,169),0,line,9.)
	u.btn("wild_chart_out","全境舆图",896,60,189,42,false,"",18)
	u.btn("wild_chart_prev","上一站",1098,60,110,42,false,"←",17)
	u.btn("wild_chart_next","下一站",1218,60,110,42,false,"→",17)
	u.btn("resume","返回",1340,60,116,42,true,"M",18)
	var ok=visited(current)
	var here=home(current)
	var dist=roundi(w.xy(here).distance_to(w.xy(g.player.position)))
	u.txt("白鹿河邮    /    0%d     ·     家书   %d / 7"%[current+1,seen()],896,150,18,u.ASH)
	u.txt(PLACES[current],896,208,38)
	u.txt("海拔 %d m   /   直线 %d m"%[roundi(here.y+8.),dist],1456,204,18,u.ASH,u.cn,2)
	u.box(897,229,558,1,u.LINE)
	u.txt(TITLES[current] if ok else "寻信线索",896,281,24,soft)
	u.txt(DATES[current] if ok else "尚未到访",1455,280,17,u.GREEN if ok else u.ASH,u.cn,2)
	var text=LETTERS[current] if ok else CLUES[current]
	if ok:
		for j in 10:u.box(896,335+j*27,560,1.,Color("e6dac409"))
		var seal=Vector2(1404,547)
		var red=Color("eb8554a9")
		for radius in [36,40]:u.draw_arc(seal,radius,0.,TAU,68,red,1.5,true)
		u.txt("白鹿河邮",1404,540,13,red,u.cn,1)
		u.txt("E  /  0%d"%(current+1),1404,563,13,red,u.nums,1)
		u.box(1374,547,60,1,red)
	var y=327
	for row in text.split("\n"):
		if row!="":u.txt(row,897,y,20,line)
		y+=23 if row=="" else 34
	if not ok:
		u.txt("在南岸找到红色邮箱，走到正面按 E 取信。",897,464,18,u.GREEN)
		u.txt("到过的邮亭可以随时返回。",897,500,18,u.ASH)
	u.box(896,604,559,75,Color("183034"))
	u.txt(("家书集齐    ·    获得 75 零件、2 技能点" if seen()==7 else ("已收下这封信    ·    +45 XP" if fresh else "集齐七封信，获得 75 零件、2 技能点。")),912,635,17,u.GREEN)
	var note="选好邮亭后跟着罗盘上的金色圆点沿步道走。"
	if current==5:
		note="从 06 号邮亭走向木码头，上船按 E 去北岸。"
		if w.hollow.powered:note="水轮机已启动。沿着灯光去值班室收听河务广播。"
		if w.hollow.reported:note="水文站已联通    ·    护卫机和前哨回充速度提高 35%"
	u.txt(note,912,663,17,u.ASH)
	u.btn("wild_chart_set","取消引路" if guide==current else "沿步道引路",896,704,267,61,guide!=current,"",20)
	if ok:u.btn("wild_chart_back","返回这座邮亭",1179,704,277,61,false,"",20)
	else:
		u.box(1179,704,277,61,u.MUTED)
		u.txt("取信后可返回",1318,742,18,u.ASH,u.cn,1)
	u.txt("桥以西是上游，桥以东沿河通往海湾。",897,816,17,u.ASH)
