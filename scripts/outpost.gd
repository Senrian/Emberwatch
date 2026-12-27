extends RefCounted
# Cedar expedition journal, local batteries and a close-protection aircraft.
var g
var w
var auto_wall=true
var auto_city=true
var escort=1
var visited=[]
var tier=0
var built=[false,false,false]
var harvest=-1
var soup=-1
var reserve=0
var kills=[0,0,0]
var sentry_at=null
var sentry_yaw=0.
var sentry_owned=false
var sentry_kills=0
var fieldgun
var sentries=[]
var drone
var arms=[]
var blades=[]
var rotor
var charge=1.
var quiet=0.
var time=0.
var last_order=""
var upgrades=["日光温室","蓄电工坊","归家灯道"]
var price=[45,65,28]
const MODES=["收起","近身救急","主动清场"]

func _init(world):
	w=world
	g=w.g
	for i in 4:
		var dir=g.DIR[i]
		for side in [-1,1]:
			var p=dir*83.2+g.DIR[(i+1)%4]*4.26*side
			sentries.append(battery(g,p+Vector3.UP*5.06,dir,i))
	for side in [-1,1]:
		sentries.append(battery(g,g.sanctuary.CENTER+Vector3(8.68*side,7.1,-36.34),Vector3.FORWARD,4))

func build():
	# The six optical wall stations own the Cedar perimeter. A second set of
	# guns here would bypass their aim time and friendly-fire checks.
	drone=Node3D.new()
	w.root.add_child(drone)
	drone.visible=false
	var k=g.k
	var metal=k.uniform("454944",.53,.46)
	var shell=k.uniform("cdc8a8",.29,.39)
	var gold=k.uniform("d57728",.54,.28)
	var carbon=k.uniform("191c22",.34,.51)
	var led=k.uniform("6ff7cb",.19,.32,2.42)
	k.part(drone,Vector3.ZERO,Vector3(.45,.16,.57),metal)
	k.part(drone,Vector3(0,.09,.02),Vector3(.395,.126,.518),shell)
	k.part(drone,Vector3(0,.164,-.11),Vector3(.328,.024,.05),gold)
	for x in [-1,1]:
		k.part(drone,Vector3(x*.177,-.21,0),Vector3(.032,.32,.029),carbon,"pipe",Vector3(0.,0.,.19*x))
		k.part(drone,Vector3(x*.22,-.37,.01),Vector3(.025,.47,.025),carbon,"pipe",Vector3(PI/2,0,0))
		for z in [-1,1]:
			var offset=Vector3(.47*x,.09,.46*z)
			k.part(drone,offset*.53,Vector3(.062,.616,.069),metal,"pipe",Vector3(PI*.5,atan2(offset.x,offset.z),0))
			k.part(drone,offset,Vector3(.103,.159,.103),carbon,"round")
			k.part(drone,offset+Vector3.UP*.038,Vector3(.105,.029,.105),gold,"round")
			k.part(drone,offset-Vector3.UP*.077,Vector3(.066,.043,.066),led if z>0 else k.uniform("ff4230",.0,.33,1.94),"ball")
			var prop=k.part(drone,offset+Vector3.UP*.107,Vector3(.678,.012,.041),carbon)
			blades.append(prop)
			k.part(drone,offset+Vector3.UP*.104,Vector3(.676,.005,.676),k.uniform("191e241e",.1,.3,0.,true),"round").cast_shadow=0
	rotor=Node3D.new()
	drone.add_child(rotor)
	rotor.position=Vector3(0,-.165,-.13)
	k.part(rotor,Vector3.ZERO,Vector3(.28,.21,.29),carbon,"ball")
	k.part(rotor,Vector3(0,.045,-.133),Vector3(.085,.061,.049),led,"ball")
	k.model("mp5a5",Vector3(0,-.045,-.12),0.,Vector3.ONE*.74,42,rotor)
	arms.append({"node":drone,"gun":rotor,"flash":flash(rotor,.53),"range":24.,"yaw":0.,"kind":6,"delay":0.,"cool":0.,"load":0,"light":null})
	fieldgun=battery(w.root,Vector3.ZERO,Vector3.FORWARD,7)
	fieldgun.node.visible=false
	fieldgun.range=56.
	for i in 3:
		var a=i*TAU/3.
		var v=Vector3(sin(a),0,cos(a))
		k.part(fieldgun.node,v*.42-Vector3.UP*.048,Vector3(.098,1.05,.099),metal,"pipe",Vector3(2.06,a,0))
		k.part(fieldgun.node,v*.864-Vector3.UP*.292,Vector3(.254,.099,.22),carbon,"pipe")
		k.part(fieldgun.node,v*.49,Vector3(.11,.076,.112),gold,"round")
	k.model("power_box_01",Vector3(0,.14,.396),0.,Vector3.ONE*.49,81,fieldgun.node)
	restore_turret()

func restore_turret():
	if not fieldgun:return
	fieldgun.node.visible=sentry_at!=null
	if sentry_at!=null:
		fieldgun.node.position=sentry_at+Vector3.UP*.37
		fieldgun.yaw=sentry_yaw
		fieldgun.gun.rotation.y=sentry_yaw
		fieldgun.delay=.91
		fieldgun.flash.visible=false

func deploy():
	if w.riding() or w.in_water or w.in_battle() or w.hearth.protected(g.player.position):
		g.notice("请在镇外、非战区下地架炮")
		return
	if sentry_at!=null and sentry_at.distance_to(g.player.position)<3.6:
		sentry_at=null
		restore_turret()
		g.sound("metal",-7,1.18)
		g.notice("哨戒炮已收回    /    X 可再次免费架设")
		g.save()
		return
	var dir=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var start=g.player.position+Vector3.UP*1.47
	var ray=g.ray(start+dir*2.75,Vector3.DOWN,3.)
	if not g.player.is_on_floor() or ray.is_empty() or ray.normal.y<.925 or g.ray(start,dir,3.25):
		g.notice("前方需要一块开阔的缓坡或平台")
		return
	var p=ray.position
	if p.y< -7.9 or w.hearth.protected(p,1.) or w.at_gate():
		g.notice("请远离水面和城门再架炮")
		return
	for i in 3:
		var base=p+Vector3.BACK.rotated(Vector3.UP,i*TAU/3.)*.864
		var ground=g.ray(base+Vector3.UP*.51,Vector3.DOWN,1.1)
		if not ground or absf(ground.position.y-p.y)>.34 or g.ray(base+Vector3.UP*.42,Vector3.UP,1.64):
			g.notice("三脚架需要完整支撑，避开断崖和障碍物")
			return
	if not sentry_owned and not g.spend(35):return
	sentry_owned=true
	sentry_at=p
	sentry_yaw=g.yaw
	restore_turret()
	g.sound("place",-3)
	g.notice("野外哨戒炮已部署    /    X 收回，远处可直接转移    ·    射程 %d 米"%int(fieldgun.range+tier*3.),4.)
	g.save()

func save_state():
	return {"wall":auto_wall,"city":auto_city,"escort":escort,"visits":visited,"built":built,"garden":harvest,"soup":soup,"reserve":reserve,"kills":kills,"battery":charge,"turret":sentry_at,"direction":sentry_yaw,"owns_turret":sentry_owned,"turret_frags":sentry_kills}

func restore(data):
	auto_city=data.get("city",true)
	auto_wall=data.get("wall",true)
	escort=clampi(data.get("escort",1),0,2)
	visited=[]
	for id in [20,21,22]:
		if id in data.get("visits",[]):visited.append(id)
	tier=visited.size()
	built=[false,false,false]
	kills=[0,0,0]
	for i in 3:
		if data.get("built",[]).size()>i:built[i]=bool(data.built[i])
		if data.get("kills",[]).size()>i:kills[i]=maxi(0,int(data.kills[i]))
	harvest=data.get("garden",-1)
	soup=data.get("soup",-1)
	reserve=data.get("reserve",0)
	charge=clampf(data.get("battery",1.),0.,1.)
	sentry_owned=data.get("owns_turret",false)
	sentry_at=data.get("turret")
	if not sentry_at is Vector3 or not sentry_at.is_finite() or not sentry_owned:sentry_at=null
	sentry_yaw=data.get("direction",0.)
	sentry_kills=data.get("turret_frags",0)
	restore_turret()
	quiet=0.
	last_order=""
	if drone:hide_field()
	for a in sentries+arms:
		a.delay=0.
		a.cool=0.
		a.load=0
		a.flash.visible=false

func discover(id):
	if id not in [20,21,22] or id in visited:return false
	visited.append(id)
	tier=visited.size()
	g.scrap+=45
	g.points(90)
	if tier==3:g.skill_pts+=2
	w.hearth.trinkets[id-20].visible=true
	g.warning("北境手记   %d / 3    ·    自动守备升级    +45 零件"%tier)
	g.sound("rank",-7)
	g.save()
	return true

func flash(gun,reach):
	var tip=g.k.part(gun,Vector3(0,.013,-reach),Vector3(.122,.251,.123),g.k.uniform("ffac43",.0,.4,4.6),"cone",Vector3(-PI/2.,0,0))
	tip.cast_shadow=0
	tip.visible=false
	return tip

func battery(parent,p,dir,kind):
	var base=Node3D.new()
	parent.add_child(base)
	base.position=p
	var k=g.k
	var bc=k.uniform("474b48",.59,.39)
	var paint=k.uniform("7a7764",.47,.47)
	var black=k.uniform("2d3439",.64,.34)
	var orange=k.uniform("dd8f2b",.34,.44)
	k.part(base,Vector3(0,.27,0),Vector3(.66,.66,.66),bc,"pipe")
	k.part(base,Vector3(0,.668,0),Vector3(.86,.148,.86),black,"round")
	k.part(base,Vector3(0,.731,0),Vector3(.869,.039,.869),orange,"round")
	for s in [-1,1]:
		k.part(base,Vector3(s*.27,.858,0),Vector3(.085,.441,.28),paint)
	var gun=Node3D.new()
	base.add_child(gun)
	gun.position.y=1.087
	var yaw=atan2(-dir.x,-dir.z)
	gun.rotation.y=yaw
	k.model("m4a1",Vector3(0,-.054,-.338),0,Vector3.ONE*1.28,151,gun)
	k.model("ammo_box",Vector3(.227,-.064,.039),PI*.5,Vector3.ONE*2.39,129,gun)
	k.part(gun,Vector3(-.139,.068,-.08),Vector3(.183,.185,.426),black)
	var lamp=k.part(gun,Vector3(-.139,.07,-.304),Vector3(.124,.094,.056),k.uniform("8ffbd2",0,.3,1.9),"ball")
	for j in 4:k.part(gun,Vector3(-.234,.06,-.172+j*.062),Vector3(.011,.092,.022),paint)
	return {"node":base,"gun":gun,"light":lamp,"flash":flash(gun,1.31),"delay":.04*kind,"cool":0.,"load":0,"kind":kind,"yaw":yaw,"range":48.}

func toggle_escort():
	escort=(escort+1)%3
	if escort==0:hide_field()
	g.notice("随行无人机    /    "+MODES[escort])
	g.sound("click",-6)
	g.save()

func hide_field():
	if drone:drone.visible=false
	for a in arms:a.flash.visible=false

func fire(a,mode):
	var source=a.gun.global_position
	var best=null
	var score=INF
	var target
	var aim
	var reach=a.range+tier*3.
	var groups=[g.swarm] if mode==0 else [g.swarm,w.wildlife]
	for system in groups:
		var animal=system!=g.swarm
		for foe in (system.targets if animal else g.swarm.live):
			if foe.hp<=0:continue
			if animal and (not foe.mutant or foe.dead or foe.get("raid",false)):continue
			if mode==0:
				if foe.idle:continue
				if a.kind==4:
					if not foe.has("raid") or foe.age<0.:continue
				elif foe.has("raid") or foe.gate!=a.kind:continue
			var to=foe.body_pos if animal else (foe.clutch.aim(.66) if foe.has("clutch") else foe.pos+Vector3.UP*foe.height*.66)
			var delta=to-source
			if absf(delta.x)+absf(delta.z)<.05:continue
			var distance_m=delta.length()
			if distance_m>reach:continue
			# A post protects its own perimeter. Only an explicitly deployed
			# field gun or sweep drone can clear distant encounters for you.
			if mode==4 and w.relay.scene>=0:
				var id=w.relay.scene
				var radius=w.relay.R[id]+(19. if w.relay.ledger.armed(id) else 13.)
				var offset=foe.pos-w.relay.centers[id]
				if Vector2(offset.x,offset.z).length()>radius:continue
			if mode==2 and escort==1:
				var gap=foe.pos.distance_to(g.player.position)
				var emergency=g.health<=g.maxhp()*.4 or g.hurt>.0
				if animal:
					if gap>6. or foe.state not in ["hunt","coil","pounce","maul","attack"]:continue
				elif not foe.get("alert",false) or gap>(7. if emergency else 2.65):continue
				if not emergency and (animal or foe.get("wind",0.)<=0.):continue
			var value=distance_m+foe.hp*.019
			if value>=score:continue
			if g.ray(source,delta/distance_m,maxf(.05,distance_m-.52)):continue
			aim=to
			score=value
			best=foe
			target=system
	if not best:return false
	a.gun.look_at(aim)
	g.tracer(a.flash.global_position,aim,"ffbf6d" if mode<2 else "87e6de")
	a.flash.visible=true
	g.sound("shot",-20 if mode<2 else -22,1.28+randf()*.08,source)
	g.sparks(aim,"c07152",2)
	a.load+=1
	a.cool=.09
	a.delay=.18 if mode<2 else .17
	var dmg=(31. if mode==0 else 36.)+tier*5.
	if mode==2 and escort==1:
		# Intervene once on a wind-up. A healthy explorer gets a brief
		# opening, not an automatic kill. Wounded players get live fire.
		a.delay=1.88
		if g.health>g.maxhp()*.4 and g.hurt<=0.:
			dmg=minf(19.,maxf(0.,best.hp-1.))
			best.wind=0.
			best.stun=.68
			best.attack=.87
			if g.cheats[3]:dmg=0.
	if dmg>0.:target.hit(best,dmg,false,true)
	if best.hp<=0:
		if mode==4:w.relay.kills+=1
		elif mode==3:sentry_kills+=1
		else:kills[mode]+=1
	if mode==2:
		charge=maxf(0.,charge-.042)
		quiet=1.7
	if a.load>=6+tier:
		a.delay=maxf(a.delay,.71 if mode==2 else .937)
		a.load=0
	return true

func scan(a,d,mode,on):
	a.cool=maxf(0.,a.cool-d)
	if a.cool<=0.:a.flash.visible=false
	if a.light:a.light.visible=on
	if not on:return
	a.delay-=d
	if a.delay>0:return
	if not fire(a,mode):
		a.delay=.154
		a.gun.rotation.y=lerp_angle(a.gun.rotation.y,a.yaw+sin(g.clock_s*.72+a.yaw)*.44,.22)
		a.gun.rotation.x=lerp_angle(a.gun.rotation.x,-.097,.31)

func city_step(d):
	for a in sentries:scan(a,d,0,g.fighting and auto_city)

func step(d):
	time+=d
	quiet=maxf(0.,quiet-d)
	if quiet<=0.:charge=minf(1.,charge+d*(.356 if built[1] else .246)*(1.+.05*g.skills[9])*(1.35 if w.hollow.reported else 1.))
	var p=g.player.position
	if sentry_at!=null and p.distance_squared_to(sentry_at)<174.*174.:
		scan(fieldgun,d,3,true)
	var active=escort>0 and not w.hollow.inside(p) and not w.wayhouse.inside(p) and not w.flight.active and not w.boat.active and not w.hearth.protected(p) and not w.in_battle() and not w.in_water
	if not active:
		drone.visible=false
		return
	var lift=3.8 if w.wildlife.riding else 2.95
	var offset=Vector3(1.75,lift+.13*sin(time*2.94),1.44).rotated(Vector3.UP,g.yaw)
	var q=p+offset
	q.y=maxf(q.y,w.height(q.x,q.z)+2.2)
	var src=p+Vector3.UP*1.37
	var ray=g.ray(src,src.direction_to(q),src.distance_to(q))
	if ray:q=ray.position+q.direction_to(src)*.45+ray.normal*.41
	if q.distance_to(src)<1.1:
		drone.visible=false
		return
	if not drone.visible or drone.position.distance_to(q)>11.:drone.position=q
	drone.visible=true
	drone.position=drone.position.lerp(q,1.-exp(-d*5.4))
	drone.rotation.y=lerp_angle(drone.rotation.y,g.yaw,1.-exp(-3.*d))
	drone.rotation.z=sin(time*2.14)*.043
	for i in 4:blades[i].rotation.y+=d*(116. if i%2==0 else -116.)
	if charge<.045 and quiet>0:quiet=0.
	scan(arms[0],d,2,charge>.045)

func badge(u):
	if sentry_at!=null and sentry_at.distance_to(g.player.position)<3.6:
		u.box(35,579,282,39,Color("071921dd"))
		u.txt("X    收回哨戒炮    ·    击退 %d"%sentry_kills,48,605,16,u.AMBER)
	if escort==0 or not drone.visible:return
	u.box(35,624,282,33,Color("08171cce"))
	u.txt("Q   "+MODES[escort],48,646,16,u.GREEN)
	u.bar(166,639,92,4,charge,u.AMBER if charge<.27 else u.GREEN)
	u.txt(str(kills[2]),304,647,16,u.WHITE,u.cn,2)

func order(s):
	last_order=s
	g.sound("click",-6)

func action(s):
	match s:
		"post_open":g.menu("watch")
		"post_wall":
			auto_wall=not auto_wall
			order("长垣自动哨塔、炮击和火沟已"+("开启" if auto_wall else "关闭"))
		"post_city":
			auto_city=not auto_city
			order("北岸自动哨戒已"+("开启" if auto_city else "关闭"))
		"post_drone":
			toggle_escort()
			order("随行无人机    ·    "+MODES[escort])
		"post_delegate":
			if w.enabled and w.bastion.active and w.bastion.delegate_watch():
				g.menu("")
				g.notice("守军已接防，可以离开长垣继续探索。")
		"post_go":
			if g.fighting or g.camp.field.active:
				order("守住这一波或结束外勤后即可出发")
				return
			if w.enabled and w.bastion.active and auto_wall:w.bastion.delegate_watch()
			if w.in_battle():
				order("请先离开遗迹战斗，或打开长垣自动守备")
				return
			await g.action("wild_cabin")
			return
		_:
			var i=int(s[-1])
			if s.begins_with("post_sleep"):
				if w.enabled:w.hearth.sleep_to([7.,17.85,22.][i])
				return
			if s.begins_with("post_make"):
				if built[i]:return
				if not g.spend(price[i]):
					order("零件不足。探索新地点可获得零件。")
					return
				built[i]=true
				if w.hearth:w.hearth.extras[i].visible=true
				order(upgrades[i]+"已落成")
				g.sound("place",-5)
			if s.begins_with("post_pin"):
				w.selected=i+20
				w.viewed=w.selected
				w.logtab=false
				w.fish_log=false
				g.menu("atlas")
				return
	g.save()

func draw(u):
	u.box(134,60,1332,772,Color("0a181efb"))
	u.box(134,60,1332,3,u.AMBER)
	u.txt("雪松镇    /    北境守备",185,125,34)
	u.txt("零件   "+("∞" if g.cheats[2] else str(g.scrap)),1115,121,22,u.AMBER,u.cn,2)
	u.btn("resume","继续游戏",1161,87,249,55,false,"O",19)
	u.box(185,166,1225,1,u.LINE)
	u.txt("自动防御     ·     等级  %d / 3"%tier,185,209,22,u.GREEN)
	u.txt("北境手记     ·     选择地点查看路线",848,209,22,u.AMBER)
	for i in 3:
		var y=233+i*90
		var names=["长垣守军","北岸四门","随行无人机"]
		var desc=["自动瞄准、炮击、点燃火沟","拦截外城尸群和社区攀墙者","救急只挡近身扑击，受伤时还击"]
		u.txt(names[i],186,y+23,20)
		u.txt(desc[i],186,y+52,16,u.ASH)
		u.btn(["post_wall","post_city","post_drone"][i],[("自动" if auto_wall else "手动"),("自动" if auto_city else "手动"),MODES[escort]][i],525,y,230,62,false,"切换",18)
		var done=(20+i) in visited
		u.btn("post_pin"+str(i),w.NAMES[i+20],848,y,561,62,false,"已记录" if done else ["敲响冰晶","引出温泉","校准星盘"][i],21)
	u.box(185,496,1225,1,u.LINE)
	u.txt("家园建设",185,539,22,u.GREEN)
	u.txt("自动击退    北岸 %d    雪松镇 %d    护卫 %d"%kills,1409,539,17,u.ASH,u.cn,2)
	for i in 3:
		var x=185+i*414
		u.btn("post_make"+str(i),upgrades[i],x,563,395,58,false,"已落成" if built[i] else "%d 零件"%price[i],20)
		u.txt(["木屋西侧，每个远行日可收获蔬菜","为护卫无人机加速充电","沿镇内道路增设十二盏暖灯"][i],x+3,654,17,u.ASH)
	u.box(185,688,1225,1,u.LINE)
	var status="X  野外架炮  ·  "+("已组装，免费转移" if sentry_owned else "首次 35 零件")+"     /     探访右侧三处景点可升级火力" if last_order=="" else last_order
	var hand=w.enabled and w.bastion.active
	if w.enabled and w.bastion.handover_remaining>0:status="守军接防中    ·    剩余 %d 秒"%ceili(w.bastion.handover_remaining)
	if hand:
		u.btn("post_delegate","移交本轮防守",185,721,277,67,true,"",21)
	elif w.enabled and w.hearth.protected(g.player.position):
		u.btn("expand_plans","雪松镇扩建图纸",185,721,350,67,false,"4 项",21)
		u.txt(last_order if last_order!="" else "去伐木工坊锯制松木构件",560,762,16,u.ASH)
	else:u.txt(status,185,762,18,u.ASH)
	u.btn("post_go","回到松火小屋",936,721,473,67,true,"雪松镇",22)
