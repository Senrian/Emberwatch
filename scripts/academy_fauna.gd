extends RefCounted
# A registry of manifestations and their six permanent resting places.
const RECORDS=[
	[201,"金桂苑","灯尾獾","european-badger",Vector3(6734,2.51,1130),"ffbe60",1.56,"sniff","它护着掉在地上的巢草，耳朵贴着背。","放下一只空篮","摸它的头","拿走草团",0,"它把第一根草叼进篮子。巷口的灯重新亮了。"],
	[204,"滨江文化中心","青焰鹿","red-deer-stag",Vector3(7366,2.51,1197),"78f5df",1.,"look-around","鹿角间夹着一缕断线。风吹过，线越缠越紧。","牵住鹿角","剪断细线","敲响铜钟",1,"断线牵出一片铜鳞。鳞上刻着学院东翼的门纹。"],
	[206,"望湖医院","霜灯狼","arctic-wolf",Vector3(6725,2.51,1751),"85d4ff",1.21,"howl","前爪被玻璃划伤了。它把爪子藏在一截纱布下。","吹响哨子","拖着它走","冲洗包扎",2,"狼仰头长嗥。地下隔离区里传来杂乱的脚步。"],
	[210,"芦湾渡","抱月獭","river-otter",Vector3(5411,2.51,2074),"e5b3ff",1.45,"sit","它反复敲石头，身旁是一枚没打开的河蚌。","递一块扁石","拾起河蚌","推它下水",0,"贝壳裂开了。它把一枚珠子悄悄塞进你手里。"],
	[212,"碧潭水库","雾行豹","snow-leopard",Vector3(5997,54.02,-328),"b0a1ff",1.12,"sit","它在避开手电，瞳孔缩成细线，一直退向树影。","照亮林子","熄灯后退","扬起树枝",1,"它坐回暗处。脚边的露水映出星轨礼堂的穹顶。"],
	[214,"东浦机修厂","铜背豕","wild-boar",Vector3(8867,5.01,1461),"ff9851",1.45,"sniff","蹄缝被铁丝勒住。它急得把扳手推到你脚边。","塞一把干草","转动飞轮","钳断铁丝",2,"蹄印旁留下了红色粉末。炉底有东西在呼吸。"]]
const GUESTS=[
	[1,Vector3(28.9,.03,-6.59),-1.04],[3,Vector3(20.66,.03,-7.42),1.1],[0,Vector3(-26.9,.03,-1.29),1.87],
	[4,Vector3(-6.53,.03,11.02),1.28],[2,Vector3(25.48,.03,-23.97),-.36],[5,Vector3(29.5,.03,1.26),-1.53]]
const FOLK=preload("res://scripts/neighbors_actor.gd")
const KEEPERS=[
	["emma",0,Vector3(20.15,.04,-1.6),1.93,"蒋梨","认得青焰鹿吗？它从滨江过来，走的时候角上还缠着线。"],
	["james",2,Vector3(-6.62,.04,-10.01),1.63,"巡夜人","封印室里的东西听得见铃声。"],
	["olivia",3,Vector3(-20.67,.04,-5.74),-1.29,"值夜抄写员","书架后的火炉还暖着。你要是找到了獾，记得给它垫草。"],
	["arjun",1,Vector3(30.11,.04,-18.2),-1.68,"柳师傅","架上有琥珀色的药瓶。第一次下去别逞强，按 R 喝药。"]]
const SPECIAL=[
	[Vector3(23.6,0,-26.21),"触碰封印门    ·    地下夜巡"],
	[Vector3(5.18,0,-3.24),"取暖汤与面包"],
	[Vector3(-23.6,0,-23.68),"翻阅炉边的夜巡手记"],
	[Vector3(28.33,0,-.63),"装一瓶凝露    ·    夜巡用"],
	[Vector3(19.03,0,-4.02),"研磨药草    ·    夜巡用"]]
var a
var w
var g
var seen=0
var tier=0
var clears=0
var tonic=0
var supper=-1
var rescued=-1
var waiting=-1
var feedback=""
var selected=0
var creatures=[]
var residents=[]
var clock=.0
var bloom=[]
var near_east=false
var spoken=0
var vault
var exhibit
var last_refresh=-10.

func _init(school):
	a=school
	g=a.g
	w=a.w
	var room=a.halls
	for row in KEEPERS:
		var guest=FOLK.new(room.space,row[0],row[1],row[2],row[3])
		guest.finish()
		guest.body.collision_layer=1
		residents.append(guest)
	for j in RECORDS.size():
		var row=RECORDS[j]
		creatures.append(make_animal(w.root,j,row[4],.0,false))
	for row in GUESTS:
		creatures.append(make_animal(room.space,row[0],row[1],row[2],true))
	room._light(Vector3(23.6,3.22,-24.21),"56efdb",3.9,9.)
	room._light(Vector3(-23.6,1.7,-23.3),"ff8b30",4.5,7.)
	room._light(Vector3(26.3,4.,-3.),"f2d579",2.2,9.)
	room._sign("封 印 室",Vector3(23.6,3.87,-26.1),.008)
	for j in 16:
		var p=Vector3(-23.6+.31*cos(j*2.4),.5,-23.68+.31*sin(j*2.4))
		bloom.append(g.k.part(room.space,p,Vector3(.14,.39,.14),g.k.uniform("ff8a24" if j%3 else "ffe396",.0,.56,2.45),"cone"))
	vault=preload("res://scripts/academy_vault.gd").new(self)
	if w.get("east")!=null:exhibit=preload("res://scripts/east_exhibit.gd").new(self)

func make_animal(parent,id,at,yaw,guest):
	var row=RECORDS[id]
	var base=Node3D.new()
	parent.add_child(base)
	base.position=at
	base.rotation.y=yaw
	var pet=load("res://assets/wildlife/"+row[3]+".glb").instantiate()
	base.add_child(pet)
	pet.scale=Vector3.ONE*row[6]*(.79 if guest else 1.)
	var mesh=pet.find_children("*","MeshInstance3D",true,false)[0]
	var material=mesh.get_active_material(0).duplicate()
	var tint=Color(row[5])
	material.albedo_color=Color.WHITE.lerp(tint,.31)
	material.rim_enabled=true
	material.rim=.76
	material.rim_tint=.72
	material.emission_enabled=true
	material.emission=tint
	material.emission_energy_multiplier=.065
	mesh.set_surface_override_material(0,material)
	var anim=pet.find_child("AnimationPlayer",true,false)
	anim.play("idle")
	anim.advance(fposmod(id*1.42,2.))
	var sk=pet.find_children("*","Skeleton3D",true,false)[0]
	var mount=w.wildlife._attach(sk,"head")
	var head=sk.get_bone_global_rest(sk.find_bone("head")).origin
	var glow=g.k.uniform(row[5],.14,.25,2.54)
	var crown=Node3D.new()
	mount.add_child(crown)
	crown.position=head+Vector3.UP*(.35 if id==1 else .22)
	var brass=g.k.uniform("cd995f",.49,.28,.22)
	for i in 9:
		var ang=TAU*i/9.
		var d=.24 if id==1 else .164
		g.k.part(crown,Vector3(cos(ang)*d,.064*sin(ang*3.),sin(ang)*d),Vector3(.029,.063,.029),glow if i%2==0 else brass,"ball")
	var light=OmniLight3D.new()
	light.light_color=tint
	light.light_energy=.56
	light.omni_range=3.72
	light.position=Vector3(.86,1.94,.61)
	base.add_child(light)
	var swirl=Node3D.new()
	base.add_child(swirl)
	for i in 17:
		var ang=i*2.4
		g.k.part(swirl,Vector3(sin(ang)*(.65+.19*sin(i)),.23+.067*i,cos(ang)*.71),Vector3(.018,.047,.018),glow,"ball")
	base.visible=false
	anim.active=false
	return {"base":base,"home":at,"id":id,"anim":anim,"circle":swirl,"crown":crown,"time":.0,"guest":guest,"phase":id*.78,"yaw":yaw}

func state():
	return {"seen":seen,"tier":tier,"clears":clears,"tonic":tonic,"supper":supper,"spoken":spoken,"rescued":rescued}

func restore(data):
	seen=int(data.get("seen",0))&63
	tier=int(data.get("tier",0))&7
	clears=maxi(int(data.get("clears",0)),0)
	tonic=clampi(int(data.get("tonic",0)),0,3)
	supper=int(data.get("supper",-1))
	rescued=int(data.get("rescued",-1))
	spoken=int(data.get("spoken",0))&15
	waiting=-1
	selected=0
	last_refresh=-10.

func known(i):return seen&(1<<i)!=0

func amount():
	var n=0
	for j in 6:
		if known(j):n+=1
	return n

func tick(dt):
	clock+=dt
	var p=g.player.position
	var offset=p-a.ORIGIN
	var inside=offset.length_squared()<96.*96.
	near_east=p.x>4500. and p.x<9700. and p.z> -970 and p.z<3000.
	if exhibit and (near_east or exhibit.museum.visible or exhibit.flat.visible):exhibit.tick(dt)
	var refresh=clock-last_refresh>.18
	if not inside and not near_east and not refresh:return
	if refresh:last_refresh=clock
	if inside:
		for j in residents.size():
			var r=residents[j]
			var d=offset.distance_squared_to(r.node.position)
			if d>=30.*30.:continue
			r.attentive=d<13.
			r.look(g.cam.global_position,dt)
			r.step(dt,clock,w.land.night,d<64.)
		for j in bloom.size():
			bloom[j].scale.y=.38+.25*sin(clock*6.+j*2.1)
			bloom[j].position.y=.68+.18*sin(clock*5.+j)
	for pet in creatures:
		var diff=(offset if pet.guest else p)-pet.home
		var ds=diff.length_squared()
		var active=ds<62.*62.
		if pet.base.visible!=active:
			pet.anim.active=active
			pet.base.visible=active
		if not active:continue
		if ds>29.*29. and not refresh:continue
		var t=clock+pet.phase
		pet.circle.rotation.y=t*.79
		pet.circle.position.y=.15*sin(t)
		pet.crown.rotation.y=t*1.33
		pet.time-=dt
		if pet.time<=0.:
			pet.time=5.4+pet.id*.49
			pet.anim.play(RECORDS[pet.id][7] if fmod(t,16.)<4.56 else "idle",.25)
		var to=atan2(diff.x,diff.z) if ds<18.*18. else pet.yaw+.38*sin(t*.44)
		pet.base.rotation.y=lerp_angle(pet.base.rotation.y,to,minf(1.,dt*3.1))
		pet.circle.scale=Vector3.ONE*(.66 if known(pet.id) else 1.)

func active_pet():
	var best=3.12
	var winner=-1
	var p=g.player.position
	for i in creatures.size():
		var pet=creatures[i]
		var dist=(p-a.ORIGIN if pet.guest else p).distance_to(pet.home)
		if dist<best:
			best=dist
			winner=i
	return winner

func nearby():
	var p=g.player.position-a.ORIGIN
	var k=-1
	var best=2.83
	for j in SPECIAL.size():
		var d=p.distance_to(SPECIAL[j][0])
		if d<best:
			best=d
			k=j
	for j in KEEPERS.size():
		var d=p.distance_to(KEEPERS[j][2])
		if d<minf(2.51,best):
			best=d
			k=10+j
	var pet=active_pet()
	if pet>=6 and p.distance_to(creatures[pet].home)<best:k=20+pet
	return k

func label(k):
	if k>=20:return "照看"+RECORDS[creatures[k-20].id][2]
	if k>=10:return "交谈    ·    "+KEEPERS[k-10][4]
	return SPECIAL[k][1]

func touch(k):
	if k>=20:
		var pet=creatures[k-20]
		pet.anim.play(RECORDS[pet.id][7],.19)
		pet.time=3.6
		var row=RECORDS[pet.id]
		g.notice(row[2]+"    /    "+("它认出了你的气息，低头蹭了蹭你的手。" if known(pet.id) else "它望向"+row[1]+"的方向。按 K 查看踪迹。"),3.8)
		a.chime(pet.id%3)
	elif k>=10:
		var j=k-10
		spoken|=1<<j
		var words=KEEPERS[j][5]
		var clip=""
		if j==1:
			clip="watch_0"
			if tier&4:
				words="今夜钟声停了。"
				clip="watch_1"
		elif j==0 and known(1):words="是你帮那头鹿解开了线？它今早把铜鳞留在我的窗台上了。"
		elif j==2 and known(0):words="我把旧围巾铺进了篮子里。小家伙现在睡得可香了。"
		elif j==3 and tonic==3:words="两瓶都带上了？那就放心去吧。要是受了伤，别等到最后才喝。"
		a.talk(residents[j],KEEPERS[j][4],words,"wave" if j%2==0 else "think",clip)
	elif k==0:vault.prompt(2)
	elif k==1:
		if supper==w.night_count:g.notice("汤锅见底了，明天再来。")
		else:
			supper=w.night_count
			g.health=minf(g.maxhp(),g.health+30)
			g.stamina=100.
			if g.camp.enabled:
				g.camp.d.hunger=minf(100.,g.camp.d.hunger+24.)
				g.camp.d.thirst=minf(100.,g.camp.d.thirst+18.)
			w.alpine.sound("pour",-14.,1.15,null)
			g.notice("喝下栗子汤，吃完面包    ·    恢复生命与体力")
			g.save()
	elif k==2:journal()
	else:
		var bit=1<<(k-3)
		if tonic&bit:g.notice("药材已装好，带进封印室可按 R 饮用。")
		else:
			tonic|=bit
			w.alpine.sound("pour",-13.,1.13,null)
			g.notice("带上"+("凝露" if k==3 else "药草")+"    /    夜巡时额外获得一剂治疗药")
			g.save()
	return true

func field_key(code):
	if w.in_battle() or w.riding() or not w.east.activities.sit.is_empty():return false
	if code==KEY_K and (a.here(g.player.position) or w.east.here()):
		journal()
		return true
	if code==KEY_E and w.east.here():
		if exhibit and exhibit.touch():return true
		var index=active_pet()
		if index>=0 and index<6:
			waiting=index
			selected=index
			feedback=""
			g.menu("familiar")
			return true
	return false

func journal():
	waiting=-1
	feedback=""
	g.menu("familiar")

func locate(id):
	g.menu("")
	w.travel(RECORDS[id][0])
	var q=creatures[id].home-g.player.position
	g.yaw=atan2(-q.x,-q.z)
	g.pitch=-.04
	g.update_cam()
	g.notice("寻找"+RECORDS[id][2]+"    /    沿萤光走近，按 E 查看情况",3.2)

func key(code):
	if code in [KEY_ESCAPE,KEY_K]:
		g.menu("")
		return
	if waiting>=0:
		if known(waiting):
			if code in [KEY_ENTER,KEY_E,KEY_SPACE]:
				if waiting in [2,5]:vault.prompt(0 if waiting==2 else 1)
				else:journal()
			return
		if code in [KEY_1,KEY_2,KEY_3]:calm(code-KEY_1)
		return
	if code in [KEY_UP,KEY_W]:selected=posmod(selected-1,6)
	if code in [KEY_DOWN,KEY_S]:selected=posmod(selected+1,6)
	if code in [KEY_ENTER,KEY_E,KEY_SPACE]:locate(selected)
	if code>=KEY_1 and code<=KEY_6:locate(code-KEY_1)
	if code==KEY_7:exhibit.visit()
	if code==KEY_8:w.threat.escort.start()
	if code==KEY_Y:to_school()
	if code==KEY_V:vault.prompt(2)

func to_school():
	g.menu("")
	w.travel(a.ID)
	a.place(Vector3(23.55,.15,-6.14),0.,.05)
	g.notice("东翼    /    绕过药炉，北墙后是夜巡入口。按 K 查看异闻簿。",4.)
	g.save()

func action(s):
	if s=="lore_exit":g.menu("")
	elif s=="lore_school":to_school()
	elif s=="lore_book":journal()
	elif s=="lore_show":exhibit.visit()
	elif s=="lore_rescue":w.threat.escort.start()
	elif s=="lore_vault":vault.prompt(2)
	elif s=="lore_go":key(KEY_ENTER)
	elif s.begins_with("lore_visit_"):locate(int(s.right(1)))
	elif s.begins_with("lore_aid_"):calm(int(s.right(1)))

func calm(choice):
	if waiting<0 or known(waiting):return
	var row=RECORDS[waiting]
	var pet=creatures[waiting]
	if choice!=row[12]:
		feedback="它退了半步。先看看它在躲什么。"
		pet.base.rotation.y+=.76
		g.sound("click",-8.,.71)
		return
	pet.anim.play(row[7],.11)
	pet.time=3.8
	seen|=1<<waiting
	if seen==63:g.skill_pts+=1
	g.points(36)
	a.chime(3)
	g.save()

func outdoor(u):
	if w.riding() or w.in_battle() or not near_east:return
	if exhibit:exhibit.hud(u)
	var p=g.player.position
	for j in 6:
		var pet=creatures[j]
		var d=p.distance_to(pet.home)
		if d>45.:continue
		var pos=pet.home+Vector3.UP*([1.34,2.96,1.89,1.41,1.81,1.59][j])
		if not g.cam.is_position_behind(pos):
			var pt=g.cam.unproject_position(pos)-u.origin
			if pt.x>152 and pt.x<1448 and pt.y>144 and pt.y<695:
				u.txt(RECORDS[j][2]+("   ·   已结契" if known(j) else "   ·   %d m"%ceili(d)),pt.x,pt.y,17,a.SEA,u.cn,1,true)
		if d<3.12:
			u.box(568,592,464,44,a.INK)
			u.txt("E    "+("查看异闻" if known(j) else "靠近并安抚")+"    /    "+RECORDS[j][2]+"      K    异闻簿",800,622,18,a.BRASS,u.cn,1)
		return

func panel(u):
	if waiting>=0:
		var row=RECORDS[waiting]
		var bonded=known(waiting)
		u.box(90,574,1420,254,a.INK)
		u.border(99,583,1402,236,Color("a4835d"),1.)
		u.txt(row[2]+"    /    "+row[1],136,629,25,Color(row[5]))
		u.txt(row[13] if bonded else row[8],136,674,22,a.PALE)
		u.txt("结契完成    ·    +36 XP"+("    ·    集齐六契   +1 技能点" if seen==63 else "") if bonded else feedback,136,709,17,a.SEA)
		if not bonded:
			for j in 3:u.btn("lore_aid_"+str(j),row[9+j],136+j*320,736,304,52,false,str(j+1),19)
		else:
			u.btn("lore_go",("追查医院尸群" if waiting==2 else "追查机修厂妖兽") if waiting in [2,5] else "翻开异闻簿",136,736,386,52,true,"ENTER")
		u.btn("lore_exit","离开",1211,736,238,52,false,"ESC")
		return
	u.box(184,80,1232,744,a.INK)
	u.border(195,91,1210,722,Color("bfa574ae"),1.)
	u.txt("东岸异闻簿",256,166,38,a.PALE)
	u.txt("已结契    %d / 6     ·     夜巡胜场    %d"%[amount(),clears],1340,159,21,a.BRASS,u.cn,2)
	u.txt("按数字前往，或用上下键选中后按回车。走到异兽身旁按 E。",256,208,20,a.FADED)
	for j in 6:
		var y=240+j*72
		var row=RECORDS[j]
		u.btn("lore_visit_"+str(j),row[1],256,y,298,58,j==selected,str(j+1),20)
		u.draw_circle(Vector2(590,y+29),6.,Color(row[5]))
		u.txt(row[2],617,y+36,21,Color(row[5]))
		u.txt(["巡夜时多 10 点护盾","震荡波冷却缩短","医院里的求救声","饮药多恢复 12 点","星矢伤害增加","追查炉底的血妖"][j],814,y+36,19,a.FADED)
		u.txt("已结契" if known(j) else "未发现",1340,y+36,18,a.SEA if known(j) else a.FADED,u.cn,2)
	u.txt("学院东翼有药草和凝露。三轮夜巡守住封印后可领取首胜奖励。",256,703,18,a.BRASS)
	u.btn("lore_school","学院东翼",256,732,196,54,false,"Y",18)
	u.btn("lore_vault","地下封印室",465,732,213,54,false,"V",18)
	u.btn("lore_show","滨江异兽展",691,732,210,54,false,"7",18)
	u.btn("lore_rescue","接应维修工",914,732,219,54,true,"8",18)
	u.btn("lore_exit","收起",1146,732,194,54,false,"ESC",18)
