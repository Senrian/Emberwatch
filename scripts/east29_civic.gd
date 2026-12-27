extends RefCounted
const Sites=preload("res://scripts/east29_sites.gd")
const VIEWS=[
	["同兴烟火",202,"在早市外，拍下一整块悬在入口上方的招牌。"],
	["一江双影",205,"从广场或临江路仰望澄湾双子塔。"],
	["嫩叶春山",207,"沿茶社往东走，试试把几行茶垄拍进同一张照片。"],
	["稻浪入城",209,"在村东稻田走上田埂，镜头对准澄湾方向的稻穗。"],
	["海鸿进港",215,"从卸货区西边的泊位拍下海鸿号。"],
	["听风叶片",216,"站到风场路旁，把其中一台白色风机放在画面中央。"],
	["岛桥灯火",223,"沿海岸公路进村前，先对准红白灯塔。"],
	["石花海门",220,"村南的海岸有一道石拱，从水面或岸边拍下它。"]
]
const LETTERS=[
	["小满前后","阿婆","雨一停就去桥头帮我看看那只木箱。里面只有一把菜刀和一块旧砧板，你爷爷摆摊用过的。","柳溪来的人说，最靠水那一排屋子全是空的。熬汤的那口锅一揭，谁在我旁边说话我都以为是他。","从柳溪水街沿铺面的背街往南，两个拱桥下面都长着荷叶。"],
	["零点四十","机修班老周","停电到第七天，大胡子背着个麻袋，一路跟着巡线的车跑，问我们收不收旧零件。","那晚救活了两台发电机，码头灯一盏一盏亮起来。我转头去找他，他已经在集装箱旁边睡着了。","从海沧集港调度室往西走，过仓库就是货轮。"],
	["海上还亮着","白帆守灯人","第一次看到那条机动船，是傍晚六点一刻。驾驶室没开灯，甲板上披着蓝色防雨布。","我把信号灯转向南边，它也亮了一下。就一下。原来还真有人记得旧日子里教的暗号。","从白帆灯务室绕到背面，走到门前上塔。"],
	["那一场加时赛","一名替补","体育馆改成临时宿舍后，篮架下面挂着床单。每天早晨，我都要把它们撩起来投一个空心球。","有一次灯熄了，观众席上的人举起了十几支手电。我在嘈杂里听见了一声久违的哨响。","东泰体育中心的看台后有一架备用篮球。"],
	["退潮以后的路","苏知夏","海角那条小路有好几个名字。奶奶说叫背风坡，我叫它放学路，游客只认路牌上的石花村。","我最喜欢没赶上末班车的晚上。沿岸慢慢走，走过那道石门，前后都是海。","石花山村向南约三百米，海蚀拱下可以过船。"]
]
var a
var g
var e
var w
var piano
var homes=[]
var moving=[]
var lamps=[]
var display=[]
var film={}
var panoramas=[]
var closeup=[]
var landings=[]
var tower
var hall
var hub
var letter=0
var transport=.0
var arrived=""
var home_index={}
var checked={}
var sports

func _init(parent):
	a=parent
	g=a.g
	e=a.east
	w=a.w
	sports=preload("res://scripts/east29_sport.gd").new(e)
	piano=preload("res://scripts/east29_upright.gd").new(g)
	for h in e.props.homes:home(h)
	for lot in e.props.lots:
		match lot.kind:
			"twins":towers(lot)
			"culture":museum(lot)
			"arena":stadium(lot)
			"market":
				if lot.town==202:panoramas.append([0,lot.tr*lot.spec.sign,4.,126.])
	var shore=e.county.shoreline
	for data in shore.panels:add("tower",data[0],data[3],data)
	landings.append_array(shore.panels)
	for row in [
		[2,Vector3(4877.,71.75,158.),1.2,72.],[3,Vector3(6116.,3.31,1486.),2.,133.],
		[4,Vector3(8850.,7.3,2356.),37.,448.],[6,shore.lantern-Vector3.UP*14.,6.,785.],
		[7,Vector3(5186.,2.17,5710.),11.,271.]
	]:panoramas.append(row)
	for v in shore.WIND:
		var p=Vector3(v.x,maxf(-5.,w.height(v.x,v.y))+72.,v.y)
		panoramas.append([5,p,8.,507.])
	for i in 8:closeup.append([])
	for row in panoramas:closeup[row[0]].append(row[1])

func add(kind,p,title,data,dist=3.16):
	var item={"type":"civic","pos":p,"job":kind,"title":title,"info":data,"reach":dist}
	a.register(item)
	return item

func light(lot,p,energy,reach,color):
	var l=OmniLight3D.new()
	l.position=lot.tr*p
	l.light_color=Color(color)
	l.light_energy=energy
	l.omni_range=reach
	l.light_specular=.24
	l.omni_attenuation=.946
	l.distance_fade_enabled=true
	l.distance_fade_begin=48.
	l.distance_fade_length=18.
	l.visible=false
	e.props.root.add_child(l)
	lamps.append(l)

func home(lot):
	var tag=a.business_id(lot)
	var row={"lot":lot,"open":true,"value":1.,"tag":tag,"panels":[]}
	var leaves=lot.node.get_meta("door_leaves",[])
	for i in leaves.size():
		var leaf=leaves[i]
		var side=i*2.-1.
		var box=CollisionShape3D.new()
		box.shape=BoxShape3D.new()
		box.shape.size=Vector3(1.267,2.644,.073)
		lot.node.add_child(box)
		row.panels.append([leaf,box,side])
		var point=lot.tr*Vector3(side*.767,1.319,1.769)
		add("door",point,"家门",row,2.51)
		add("door",lot.tr*Vector3(side*1.193,1.3,.734),"家门",row,2.18)
	home_index[tag]=row
	homes.append(row)
	rotate_panels(row,1.)

func rotate_panels(row,value):
	row.value=value
	var amount=smoothstep(.0,1.,value)
	for panel in row.panels:
		panel[0].rotation.y=-panel[2]*PI*.5*amount
		panel[1].transform=panel[0].transform.translated_local(Vector3(-panel[2]*.623,.0,.0))

func porch(row,where):
	var q=row.lot.inv*where
	if q.y>3.5 or q.z>2.234 or q.z<.0 or absf(q.x)>1.76:return false
	return Vector2(absf(q.x)-1.249,q.z-1.769).length_squared()<2.855

func use_door(row):
	if porch(row,g.player.position):
		g.notice("后退一步，给门扇留点地方。")
		return
	row.open=not row.open
	if not moving.has(row):moving.append(row)
	g.sound("oak1",-12.,1.06 if row.open else .83,row.lot.tr*row.lot.spec.door)

func pendants(h):
	var on=a.switch_on(h)
	for n in h.node.get_meta("pendants",[]):n.material_override.emission_enabled=on

func towers(lot):
	var spec=lot.spec
	var yaw=lot.tr.basis.get_euler().y
	var lift=[lot.tr*spec.lift,lot.tr*spec.roof_spot,PI+yaw,"乘电梯去 52 层观景台"]
	var landing=[lot.tr*spec.roof_lift,lot.tr*spec.lobby_spot,PI+yaw,"下至一层大堂"]
	add("lift",lift[0],lift[3],lift)
	add("lift",landing[0],landing[3],landing)
	landings.append_array([lift,landing])
	add("scope",lot.tr*spec.telescope,"使用观景镜",lot)
	light(lot,Vector3(.0,5.7,4.432),2.16,20.,"fff0d8")
	light(lot,Vector3(.0,4.55,-4.317),2.,16.,"f9fcff")
	if lot.town==205:
		tower=lot
		panoramas.append([1,lot.tr*Vector3(.0,38.,4.),27.,740.])

func stadium(lot):
	for x in [-10.,10.]:light(lot,Vector3(x,8.738,.0),3.89,24.,"fff8e9")
	light(lot,Vector3(.0,4.291,21.911),2.366,10.,"fff2de")
	if lot.town==203:hall=lot

func museum(lot):
	hub=lot
	var s=lot.spec
	for j in s.frames.size():
		var p=lot.tr*s.frames[j]
		add("gallery",p,"更换展品   ·   第 %d 幅"%(j+1),j,4.27)
		var quad=QuadMesh.new()
		quad.size=s.frame_size
		var photo=MeshInstance3D.new()
		photo.mesh=quad
		photo.transform=lot.tr*Transform3D(Basis.IDENTITY,s.frames[j]+Vector3.BACK*.012)
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		photo.material_override=mat
		photo.visible=false
		photo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		photo.visibility_range_end=71.
		e.props.root.add_child(photo)
		display.append(photo)
	add("piano",lot.tr*s.piano,"弹钢琴   ·   自由演奏与录曲",lot)
	add("library",lot.tr*s.books,"翻阅《再见，澄湾》",lot,3.85)
	light(lot,Vector3(.0,5.44,1.43),2.9,21.,"f7f2e9")
	light(lot,Vector3(.0,3.46,-11.132),2.32,14.,"ffefda")
	light(lot,Vector3(-14.683,3.81,-2.617),1.98,13.,"ffe8c8")
	light(lot,Vector3(13.71,3.566,-4.027),1.84,11.,"ffe0b8")

func mount(index,tag):
	if index<0 or index>=display.size():return false
	var node=display[index]
	if tag=="":
		node.visible=false
		node.material_override.albedo_texture=null
		film.erase(index)
		return true
	if not tag is String or not tag.is_valid_filename() or tag.contains(".") or not tag.begins_with("EW_"):return false
	if not FileAccess.file_exists(w.photo.folder.path_join(tag+".png")):return false
	var print_tex=w.photo.texture(tag)
	if not print_tex:return false
	var pic=print_tex.get_image()
	var width=pic.get_width()
	var height=pic.get_height()
	var canvas=Vector2i(mini(width,roundi(height*16./9.)),mini(height,roundi(width*9./16.)))
	pic=pic.get_region(Rect2i((pic.get_size()-canvas)/2,canvas))
	if pic.get_width()>1024:pic.resize(1024,576,Image.INTERPOLATE_LANCZOS)
	pic.generate_mipmaps()
	node.material_override.albedo_texture=ImageTexture.create_from_image(pic)
	node.visible=true
	film[index]=tag
	return true

func record(cam):
	var eye=cam.g.cam.global_position
	var direction=-cam.g.cam.global_basis.z
	var best=cos(deg_to_rad(cam.g.cam.fov)*.248)
	for row in panoramas:
		var at=row[1]-eye
		var gap=at.length()
		if gap<3.1 or gap>row[3] or gap>maxf(119.,cam.lens*13.9):continue
		var angle=direction.dot(at/gap)
		if angle<=best:continue
		if gap>row[2] and g.ray(eye,at/gap,gap-row[2]):continue
		best=angle
		cam.subject=VIEWS[row[0]][0]
		cam.keyname="coast_"+str(row[0])
		cam.distance=gap

func state():
	var closed=[]
	for row in homes:
		if not row.open:closed.append(row.tag)
	return {"sport":sports.state(),"closed":closed,"gallery":film.duplicate(),"score":piano.state(),"letters":checked.duplicate()}

func restore(d):
	if not d is Dictionary:d={}
	var closed=d.get("closed",[])
	if not closed is Array:closed=[]
	moving.clear()
	for row in homes:
		row.open=row.tag not in closed
		rotate_panels(row,1. if row.open else .0)
		pendants(row.lot)
	for j in display.size():
		var tag=d.get("gallery",{})
		if not tag is Dictionary or not mount(j,tag.get(j,"")):mount(j,"")
	sports.restore(d.get("sport",{}))
	piano.restore(d.get("score",{}))
	checked.clear()
	letter=0
	if d.get("letters") is Dictionary:
		for index in d.letters:
			if int(index) in range(LETTERS.size()):checked[int(index)]=true

func stop():
	for l in lamps:l.visible=false
	for row in moving:rotate_panels(row,1. if row.open else .0)
	moving.clear()
	piano.stop()
	sports.stop()
	transport=.0

func prompt(item):
	if item.job=="door":return "E   "+("关上家门" if item.info.open else "打开家门")
	return "E   "+item.title

func interact(item):
	match item.job:
		"door":use_door(item.info)
		"lift","tower":use_lift(item)
		"scope":
			w.photo.open()
			if w.photo.active:
				w.photo.lens=94.
				w.photo.refresh_optics(.0)
				g.notice("滚轮调节望远倍率    ·    T 收起")
		"gallery":w.photo.from_home(-2-item.info)
		"piano":piano.open()
		"library":
			g.menu("letters")
			read_letter(0)
		_:return false
	return true

func use_lift(item):
	if transport>.0:return
	if g.hurt>.0 or g.reload_time>.0:
		g.notice("先处理眼前的情况。")
		return
	var info=item.info
	g.player.position=info[1]
	g.player.velocity=Vector3.ZERO
	g.yaw=info[2]
	g.pitch=-.071
	g.update_cam()
	a.focus={}
	g.sound("ping",-10,.76 if item.job=="tower" else 1.26)
	transport=.69
	arrived=item.title
	g.notice(("白帆灯塔    /    " if item.job=="tower" else "澄湾双子塔    /    ")+arrived)

func step(dt):
	if sports.active:sports.step(dt)
	var p=g.player.position
	transport=maxf(.0,transport-dt)
	for l in lamps:l.visible=l.position.distance_squared_to(p)<62.*62.
	if moving.is_empty():return
	for i in range(moving.size()-1,-1,-1):
		var row=moving[i]
		if not row.open and porch(row,p):row.open=true
		var done=1. if row.open else .0
		rotate_panels(row,move_toward(row.value,done,1.42*dt))
		if row.value==done:
			moving.remove_at(i)
			if not row.open:g.sound("click",-11.,.52,row.lot.tr*row.lot.spec.door)

func draw(u):
	if transport>.0:u.box(0,0,1600,900,Color(.012,.026,.035,smoothstep(.0,.57,transport)))

func read_letter(change):
	letter=posmod(letter+change,LETTERS.size())
	g.sound("oak1",-16.,1.45)
	if not checked.has(letter):
		checked[letter]=true
		g.points(11)

func letters_key(code):
	if code in [KEY_LEFT,KEY_A,KEY_UP]:read_letter(-1)
	elif code in [KEY_RIGHT,KEY_D,KEY_DOWN,KEY_SPACE]:read_letter(1)
	elif code in [KEY_ESCAPE,KEY_BACKSPACE,KEY_E]:g.menu("")

func letters_draw(u):
	var row=LETTERS[letter]
	u.box(0,0,1600,900,Color("040d147c"))
	u.box(355,117,890,681,Color("e3dcca"))
	var ink=Color("323a35")
	u.box(356,118,7,680,Color("99856a"))
	u.txt("再见，澄湾     ·     居民来信选",426,193,20,Color("6c685c"))
	u.txt("%02d    /    %02d"%[letter+1,LETTERS.size()],1169,193,19,Color("96734e"),u.nums,2)
	u.txt(row[0],426,278,38,ink)
	var y=340.
	for paragraph in [row[2],row[3]]:
		for i in range(0,paragraph.length(),29):
			u.txt(paragraph.substr(i,29),427,y,23,ink)
			y+=41.
		y+=16.
	u.txt("——  "+row[1],1162,556,23,ink,u.cn,2)
	u.box(429,588,742,1,Color("b2a890"))
	u.txt(row[4],428,633,18,Color("565950"))
	u.btn("letters_before","上一页",429,705,187,50,false,"A",18)
	u.btn("letters_after","下一页",631,705,187,50,false,"D",18)
	u.btn("letters_exit","放回书架",943,705,229,50,true,"Esc",18)
