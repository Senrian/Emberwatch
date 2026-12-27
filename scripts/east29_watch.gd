extends RefCounted
# A voluntary three-wave watch at Jingui. Ordinary encounters continue to
# respect the residential exclusion zone. Only the actors we admit here can
# vault the southern wall. A save always represents a peaceful courtyard.
const HOME=Vector3(6728.,2.5,1104.)
const GATE=Vector3(0.,0.,30.)
const RELAY=Vector3(3.25,0.,12.5)
const DESK=Vector3(-7.62,0.,34.38)
const NAMES=["巡夜","突围","汹涌"]
const ROSTER=[
	[[0,0,1,0],[0,1,0,1,0,0],[2,0,0,1,1,0,1]],
	[[0,1,0,1,0,0],[2,1,1,0,0,1,0,0],[2,0,1,0,1,2,0,1,0]],
	[[1,0,1,0,0,1,0,1],[2,1,0,1,0,2,0,0,1,1],[2,1,2,1,0,0,1,1,2,0,0,1,1]]
]
const BRIEF=["两路沿街逼近，先盯住快跑的。","听见铁栏响，留意两侧翻墙的。","重型感染者撞门时，瞄准头部打断。"]
var e
var w
var g
var active=false
var siren=false
var alert=true
var last=-10
var wins=0
var best=0
var delegated=0
var guns=false
var reinforced=0
var grade=0
var idle=.0
var clock=.0
var spawn_cd=.0
var cooldown=.0
var hp=200.
var supply=128.
var wave=-1
var next=0
var listed=0
var elapsed=.0
var intruders=[]
var posts=[]
var repair=.0
var note=""
var born=-1
var equipment=false
var bulbs=[]
var flip=-1

func _init(host):
	e=host
	w=e.w
	g=e.g
	var k=preload("res://scripts/east29_parts.gd").new(e.props.root)
	k.at(HOME)
	for side in [-1.,1.]:
		terrace(k,side)
		var post=w.outpost.battery(e.props.root,HOME+Vector3(side*20.,1.75,28.75),Vector3.BACK,7)
		post.node.visible=false
		post.range=28.
		posts.append(post)
	box(k)
	k.finish(247.)

func terrace(k,s):
	var x=s*16.
	# Stone plinth and cedar decking, stairs with a single inclined collider.
	k.b(Vector3(x,.76,27.19),Vector3(9.69,1.53,4.42),"898c7e","brick")
	k.b(Vector3(x,1.496,27.19),Vector3(9.82,.153,4.49),"646a60","base")
	k.solid(Vector3(x,.82,27.19),Vector3(9.8,1.64,4.45))
	for j in 19:
		k.b(Vector3(x,1.59,25.069+.235*j),Vector3(9.804,.103,.222),"fff4e3" if j%4 else "eadacc","board")
	for i in 10:
		var h=(i+1)*.164
		var z=21.925+i*.32
		k.b(Vector3(12.79*s,h*.5,z),Vector3(2.57,h,.322),"a9a598","wall")
		k.b(Vector3(12.79*s,h-.023,z-.143),Vector3(2.58,.047,.042),"f0c26b" if i in [0,9] else "666860","steel")
	k.solid(Vector3(12.79*s,.724,23.37),Vector3(2.57,.174,3.64),null,Vector3(-.474,0,0))
	for dx in [11.49,14.09]:
		for j in 4:
			k.b(Vector3(dx*s,.52+j*.492,21.925+j*.96),Vector3(.067,1.017,.067),"344b45","steel","pipe")
		k.beam(Vector3(dx*s,.973,21.846),Vector3(dx*s,2.58,25.),.084,"445a4a","steel")
	for y in [1.77,2.12,2.54]:
		k.beam(Vector3(14.1*s,y,25.),Vector3(20.8*s,y,25.),.076,"455c4d","steel")
		k.beam(Vector3(20.8*s,y,25.),Vector3(20.8*s,y,29.53),.076,"455c4d","steel")
	for j in 6:
		k.b(Vector3(s*(14.1+j*1.34),2.032,25.),Vector3(.066,1.04,.066),"304842","steel","pipe")
	for j in range(1,4):k.b(Vector3(s*20.8,2.032,25.+j*1.21),Vector3(.066,1.04,.066),"304842","steel","pipe")
	for a in [16.3,19.]:
		k.b(Vector3(a*s,1.305,24.91),Vector3(.45,.181,.084),"323e38","steel")
		k.b(Vector3(a*s,1.287,24.861),Vector3(.34,.077,.027),"ffd297","lamp_east")
	k.b(Vector3(17.4*s,2.142,24.927),Vector3(2.4,.58,.061),"254b45")
	k.row_label("东 侧 看 台" if s>0 else "西 侧 看 台",Vector3(17.4*s,2.15,24.891),.213,"f5ebcd",PI,32.)
	k.b(Vector3(20.*s,1.706,28.75),Vector3(.86,.14,.86),"59605d","steel","round")

func box(k):
	var p=RELAY
	k.b(p+Vector3.UP*.154,Vector3(1.76,.3,.888),"8c9187","wall")
	k.b(p+Vector3.UP*.872,Vector3(1.55,1.27,.713),"436162","steel")
	k.b(p+Vector3.UP*1.53,Vector3(1.676,.081,.802),"2c4244","steel")
	k.solid(p+Vector3.UP*.777,Vector3(1.682,1.553,.82))
	for s in [-1.,1.]:
		k.b(p+Vector3(s*.38,.89,.368),Vector3(.719,1.14,.035),"65827c","steel")
		k.b(p+Vector3(s*.098,.89,.409),Vector3(.044,.23,.043),"1f3130","steel")
		for j in 5:k.b(p+Vector3(s*.401,.446+j*.047,.397),Vector3(.396,.021,.019),"283e3b")
	k.b(p+Vector3(0,1.245,.411),Vector3(1.22,.257,.035),"223f43","steel")
	k.row_label("应急供电   06",p+Vector3(0,1.251,.436),.139,"e8efdf",.0,31.)
	for j in [-1,1]:
		var pos=HOME+Vector3(j*10.,3.37,29.7)
		var bulb=g.k.part(e.props.root,pos,Vector3(.271,.312,.271),g.k.uniform("ff4326",.32,.1,3.8),"ball")
		bulb.visible=false
		bulbs.append(bulb)

func sync_posts():
	for a in posts:
		a.node.visible=guns
		w.outpost.scan(a,.5,3,false)

func state():
	return {"wins":wins,"alarm":alert,"delegated":delegated,"best":best,"last":last,"guns":guns,"installed":equipment,"gate":reinforced,"grade":grade}

func restore(data):
	stop()
	if not data is Dictionary:data={}
	wins=maxi(0,int(data.get("wins",0)))
	best=clampi(int(data.get("best",0)),0,3)
	delegated=maxi(0,int(data.get("delegated",0)))
	last=int(data.get("last",-10))
	alert=bool(data.get("alarm",true))
	guns=bool(data.get("guns",false))
	equipment=guns or bool(data.get("installed",false))
	reinforced=clampi(int(data.get("gate",0)),0,2)
	grade=clampi(int(data.get("grade",0)),0,2)
	sync_posts()

func stop():
	if active:e.life.stop()
	for z in intruders:
		if z.hp>0 and g.swarm.live.has(z):
			g.swarm.live.erase(z)
			z.node.queue_free()
	intruders.clear()
	active=false
	siren=false
	idle=.0
	clock=.0
	e.city.lockdown=false
	e.city.breached=false
	for light in bulbs:light.visible=false
	flip=-1
	sync_posts()

func local():
	return g.player.position-HOME

func near():
	var p=local()
	return absf(p.y)<12. and absf(p.x)<50. and absf(p.z)<43.

func ready():
	return near() and not w.riding() and not g.building and not w.binoculars and not w.photo.active and not e.activities.civic.sports.active and e.activities.sit.is_empty() and not w.in_battle()

func gate_max():
	return 182.+reinforced*84.

func cost():
	return 56+reinforced*46

func menu():
	if not active and not ready():return false
	note=""
	g.menu("jingui")
	return true

func prompt():
	var p=local()
	if active:
		if p.distance_to(GATE)<5.3 and hp>0. and hp<gate_max():return "E   抢修门禁    /    6 零件"
		if p.distance_to(RELAY)<3.9 and supply<128.:return "E   接通备用电    /    6 零件"
		return ""
	if p.distance_to(DESK)<3.3 or p.distance_to(RELAY)<2.8:return "E   金桂苑值班室    /    夜防与工事"
	return ""

func interact():
	if prompt().is_empty():return false
	if not active:return menu()
	if repair>.0:
		g.notice("工具冷却    %.1f s"%repair)
		return true
	if g.spend(6):
		repair=4.
		if local().distance_to(GATE)<5.3:hp=minf(gate_max(),hp+57.)
		else:supply=minf(128.,supply+42.)
		g.sound("metal",-6.,1.2)
		g.notice("抢修完成")
	return true

func key(code):
	if code in [KEY_ESCAPE,KEY_J]:g.menu("")
	elif code==KEY_ENTER or code==KEY_KP_ENTER:action("watch_start")
	elif code>=KEY_1 and code<=KEY_6:action("watch_"+str(code-KEY_0))

func action(id):
	if id=="watch_close":
		g.menu("")
		return
	if id=="watch_start":
		g.menu("")
		if not active:start()
		return
	if id=="watch_1":
		delegate()
		return
	if active and id!="watch_5":return
	var fee=0
	match id:
		"watch_2":
			grade=(grade+1)%3
			note=["17 名敌人，包含一名重型。","23 名敌人，三名重型。","31 名敌人，五名重型。"][grade]
		"watch_3":
			if reinforced>=2:
				note="门禁已经加固到顶。"
				return
			fee=cost()
			if not g.spend(fee):
				note="缺少零件，暂时无法加固。"
				return
			reinforced+=1
			note="下次防守时生效，门禁耐久 %d。"%gate_max()
		"watch_4":
			if not equipment:
				if not g.spend(108):
					note="架设两座哨炮需要 108 零件。"
					return
				equipment=true
			guns=not guns
			sync_posts()
			note="东西看台已通电，交战时自动射击。" if guns else "哨炮已关闭，再次开启免费。"
		"watch_5":
			if not g.spend(16):
				note="临时补给需要 16 零件。"
				return
			for i in 4:g.ammo[i]+=[90,16,15,32][i]
			g.grenades+=1
			note="仓库已补充四种弹药和一枚手雷。"
		"watch_6":
			alert=not alert
			if not alert:siren=false
			note="入夜后值班员会发来求援。" if alert else "今后由居民自行巡夜，仍可随时接班。"
	g.sound("click",-6)
	if not active:g.save()

func delegate():
	var ongoing=active or siren
	if ongoing:
		last=w.night_count
		delegated+=1
	stop()
	if not ongoing:alert=false
	g.menu("")
	g.notice("居民接过值班表。今晚的院门由他们守着。" if ongoing else "已开启居民代守。按 J 可随时接班。")
	g.save()

func start():
	if not ready():return
	# Commit equipment and location before the wave. Never write a moving
	# gate, a half-resolved assault, or a climbing animation to the save.
	g.save()
	active=true
	siren=false
	last=w.night_count
	wave=-1
	clock=11.
	idle=.0
	next=0
	listed=0
	repair=.0
	cooldown=.0
	elapsed=.0
	hp=gate_max()
	supply=128.
	e.city.breached=false
	e.life.evacuate()
	e.city.lockdown=false
	if local().z>28.8 or absf(local().x)>41. or local().z< -32.:
		g.player.position=HOME+Vector3(.0,.19,23.3)
		g.player.velocity=Vector3.ZERO
		g.yaw=PI
		g.pitch=.0
		g.update_cam()
	g.warning("居民正往屋里撤    /    11 秒后落锁")
	g.sound("ping",-4,.78)

func finish(won):
	var level=grade+1
	var bonus=0
	if won:
		wins+=1
		best=maxi(best,level)
		bonus=40+level*24+(22 if hp>0 else 0)
		g.scrap+=bonus
		g.points(60*level)
		g.health=minf(g.maxhp(),g.health+18.)
		g.sound("ping",-3,1.1)
		g.warning("守住了金桂苑    /    +%d 零件"%bonus)
		g.notice("击退 %d 名感染者    ·    %d 秒    ·    %s"%[listed,ceili(elapsed),"大门完好" if hp>=gate_max() else ("门禁未破" if hp>0. else "已恢复供电")],6.)
	else:
		g.health=g.maxhp()
		if g.camp.enabled:g.camp.d.bleed=false
		g.player.position=HOME+Vector3(.0,.18,15.3)
		g.player.velocity=Vector3.ZERO
		g.yaw=.0
		g.pitch=-.03
		g.update_cam()
		g.warning("居民接防    /    医务员把你送回了家")
		g.notice("下次可先修门、架炮，或选择巡夜难度。",5.)
	stop()
	g.save()

func add_foe():
	var kind=ROSTER[grade][wave][next]
	var side=(-1. if (next+wave)%2 else 1.)
	var offset=sin(next*2.97+wave*.75)
	var pos=HOME+Vector3(side*(37.+offset*2.55),.0,37.35+offset*1.5)
	var z=w.threat.spawn(pos,kind,true)
	z.perimeter=true
	z.hp=[122.,112.,486.][kind]*(1.+.17*grade)
	z.max=z.hp
	z.speed=([2.53,5.32,2.23][kind]+.18*grade)*(1.+offset*.08)
	z.climber=kind==1 or (kind==0 and (next+2*wave)%4==1)
	z.dx=side*(15.88+offset*2.57) if z.climber else offset*1.87
	z.stage=0
	z.lift=.0
	z.target=""
	z.turn=Vector3.ZERO
	z.spawn=pos
	z.lure=false
	intruders.append(z)
	z.node.rotation.y=-side*PI*.5
	if next==0:g.sound("roar",-8,.92,pos)
	next+=1
	listed+=1
	spawn_cd=maxf(.46,1.28-.22*grade-.086*wave-.15*sin(next))

func in_play():
	var count=0
	for z in intruders:
		if z.hp>0 and g.swarm.live.has(z):count+=1
	return count

func step(dt):
	if not active:
		if not alert or not near() or last>w.night_count-2:
			idle=.0
			siren=false
			return
		if w.hour<19. and w.hour>4.8:return
		if not ready():return
		if not siren:
			idle+=dt
			if idle>=68.:
				idle=.0
				siren=true
				clock=24.
				g.warning("南街发现尸群    /    J  接班或委托")
				g.sound("ping",-3,.67)
		else:
			clock-=dt
			if clock<=.0:delegate()
		return
	if not near() and local().length()>89.:
		delegate()
		return
	if supply<=0. or g.health<=0.:
		finish(false)
		return
	for a in posts:
		if guns:w.outpost.scan(a,dt,3,true)
	repair=maxf(.0,repair-dt)
	cooldown=maxf(.0,cooldown-dt)
	var blink=int(elapsed*2.1)%2
	if flip!=blink:
		flip=blink
		for j in 2:bulbs[j].visible=flip==j
	if g.cheats[4]:
		for z in intruders:
			if z.hp>0 and z.anim:z.anim.speed_scale=.0
		return
	elapsed+=dt
	if wave<0:e.life.withdraw(dt)
	if clock>0.:
		clock-=dt
		if clock>.0:return
		if wave<0:e.life.stop()
		wave+=1
		next=0
		spawn_cd=.0
		e.city.lockdown=true
		g.warning("第 %d 波    /    "%(wave+1)+BRIEF[wave])
		g.sound("metal",-4.,.75)
	var queue=ROSTER[grade][wave]
	spawn_cd-=dt
	if spawn_cd<=.0 and next<queue.size() and Engine.get_process_frames()!=born and in_play()<11:
		born=Engine.get_process_frames()
		add_foe()
	for z in intruders:
		if z.hp>0. and g.swarm.live.has(z):move(z,dt)
	if next==queue.size() and in_play()==0:
		if wave==2:
			finish(true)
			return
		intruders.clear()
		clock=8.2
		g.notice("街面暂时安静了    /    靠近门禁或电箱按 E 抢修")
		g.sound("ping",-6,.9)

func hit_object(z):
	var severity=[12.,9.,33.][z.type]
	match z.target:
		"gate":
			hp=maxf(.0,hp-severity)
			if hp<=.0 and not e.city.breached:
				e.city.breached=true
				g.sound("metal",0.,.58,HOME+GATE)
				g.warning("门锁脱落    /    退回院内保护电箱")
		"power":supply=maxf(.0,supply-severity)
		"player":
			var vec=g.player.position-z.pos
			if vec.length()<2.36 and z.turn.dot(vec.normalized())>.46 and not g.ray(z.pos+Vector3.UP,vec.normalized(),maxf(.1,vec.length()-.29)):
				g.wound([14.,11.,27.][z.type])
			else:z.stun=.46
	if z.target!="player":
		g.sound("metal",-9.,.95+.08*z.type,z.pos)
		g.sparks(z.pos+Vector3.UP+z.turn*.75,"f8ca70",4)

func vault(z,dt):
	if not z.has("clutch"):
		z.clutch=preload("res://scripts/east30_clamber.gd").new(z)
		z.slide_back=false
	var previous=z.lift
	if z.stun>.0 and z.lift<.611:z.slide_back=true
	if z.slide_back:
		z.lift=maxf(.0,z.lift-dt*(1.48-z.lift))
	elif z.stun<=.0:
		z.lift=minf(1.,z.lift+dt/(2.8 if z.type==1 else 4.75))
	z.clutch.ledge(z,HOME+Vector3(z.dx,.0,29.7),z.lift)
	if z.lift>=.275 and previous<.275:g.sound("metal",-14.,.832,z.pos)
	if z.lift>=1. or (z.lift<=.0 and z.slide_back):
		if z.slide_back:z.stun=maxf(z.stun,.58)
		z.stage=1 if z.slide_back else 3
		z.clutch.release()
		z.erase("clutch")
		z.erase("slide_back")
		g.sound("place",-12.,.789,z.pos)

func move(z,dt):
	z.attack=maxf(0.,z.attack-dt)
	z.hit=maxf(0.,z.hit-dt)
	z.stun=maxf(0.,z.stun-dt)
	if z.anim:z.anim.speed_scale=.28 if z.stun>0. else [1.62,2.53,1.49][z.type]
	if z.stage==2:
		vault(z,dt)
		return
	z.mesh.rotation.x=-1.44*z.hit-.14*float(z.stun>0.)
	if z.stun>0.:return
	if z.wind>0.:
		z.wind=maxf(.0,z.wind-dt)
		z.mesh.rotation.x=-.23*sin(PI*z.wind/.76)
		if z.wind<=0.:
			hit_object(z)
			z.attack=[1.1,.89,1.48][z.type]
		return
	if z.hitting and z.anim:
		z.anim.play("Zombie Shamble" if z.type==0 else "Zombie Reach",.12)
		z.hitting=false
	var here=z.pos-HOME
	var dest=Vector3(z.dx,0.,35.)
	var goal=""
	var reach=.31
	match z.stage:
		1:
			dest.z=31.04
			if not z.climber:
				if hp>0.:
					goal="gate"
					dest.z=30.
					reach=1.37
				elif e.city.gate_height>.97:
					dest.z=26.2
				else:return
		3:dest=Vector3(signf(z.dx)*12.79,1.64,25.42)
		4:dest=Vector3(signf(z.dx)*12.79,.0,21.64)
		5:
			dest=RELAY
			goal="power"
			reach=1.68
	var player=local()
	var delta=player-here
	if delta.length_squared()<23.04 and absf(delta.y)<1.3 and not w.indoor() and not g.ray(z.pos+Vector3.UP,delta.normalized(),maxf(.05,delta.length()-.38)):
		dest=player
		dest.y=here.y
		goal="player"
		reach=1.86
	var diff=dest-here
	var aim=diff.normalized()
	if diff.length()>.04:z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(aim.x,aim.z),minf(1.,dt*7.9))
	if diff.length()>reach:
		z.pos=z.pos.move_toward(HOME+dest,dt*z.speed)
		z.node.position=z.pos
		return
	if goal!="":
		if z.attack>0.:return
		z.turn=aim
		z.target=goal
		z.wind=[.57,.46,.76][z.type]
		if z.anim:
			z.anim.play("Zombie Attack",.1)
			z.hitting=true
		if goal=="player":g.sound("roar",-9,.88,z.pos)
		return
	match z.stage:
		0:z.stage=1
		1:
			if z.climber:
				z.stage=2
				if cooldown<=.0:
					cooldown=3.6
					g.notice(("东侧" if z.dx>0 else "西侧")+"有人翻墙！瞄准头部打断。",3.)
				g.sound("metal",-11.,1.26,z.pos)
			else:z.stage=5
		3:z.stage=4
		4:z.stage=5

func draw(u):
	u.box(0,0,1600,900,Color("0411149a"))
	u.box(286,93,1028,714,Color("0f2428f8"))
	u.box(286,93,1028,5,u.AMBER)
	u.txt("金桂苑   /   社区值班室",330,160,34,u.WHITE)
	u.txt("第 %d 天      %s       零件   %s"%[w.night_count,w.time_text(),"∞" if g.cheats[2] else str(g.scrap)],1264,154,19,u.AMBER,u.cn,2)
	u.txt("已守住 %d 次      ·      最高  %s      ·      居民接防 %d 次"%[wins,NAMES[best-1] if best else "尚未出勤",delegated],332,204,18,u.ASH)
	u.box(330,229,937,1,u.LINE)
	var info=[
		"01    南街预警    /    入夜后可把值守交给居民，外出探索不受影响。",
		"02    守门    /    从两侧楼梯上看台。留意攀墙者和冲撞门锁的重型感染者。",
		"03    抢修    /    靠近门或院内应急电箱按 E，消耗 6 零件。电箱失守则撤回。"]
	if active:
		info[0]="01    交战中    /    暂停值班可补给弹药，居民可随时接手，接防无结算奖励。"
	elif siren:info[0]="01    南街有动静    /    剩余 %d 秒。预警结束后，居民会自动接班。"%ceili(clock)
	for j in 3:u.txt(info[j],332,273+j*40,19,u.AMBER if j==0 and (active or siren) else u.WHITE)
	var labels=[
		"交给居民" if active or siren else "委托居民常驻",
		"强度   /   %s  ·  %d 人"%[NAMES[grade], [17,23,31][grade]],
		"门禁最高级   /   350" if reinforced==2 else "加固门禁   /   %d 零件"%cost(),
		("停用双哨炮" if guns else "开启双哨炮") if equipment else "架设双哨炮   /   108 零件",
		"弹药与手雷   /   16 零件",
		"夜间预警   /   "+("开" if alert else "关")]
	for i in 6:
		var x=330.+(i%2)*478.
		var y=393.+floorf(i/2.)*73.
		if active and i not in [0,4]:
			u.box(x,y,459,61,Color("1d3235"))
			u.txt(labels[i],x+18,y+38,20,u.ASH)
		else:u.btn("watch_"+str(i+1),labels[i],x,y,459,61,false,str(i+1),20)
	u.txt(note if not note.is_empty() else "守住三波敌人可领取零件和经验，守住门锁另有奖励。",332,653,19,u.GREEN)
	u.btn("watch_start","返回战斗" if active else "接手防线    /    "+NAMES[grade],330,693,634,71,true,"ENTER",23)
	u.btn("watch_close","离开",982,693,285,71,false,"ESC",21)

func hud(u):
	if not active and not siren:return
	u.box(34,127,393,101 if active else 66,Color("07181fdb"))
	if not active:
		u.txt("南街预警    /    %d s 后居民接手"%ceili(clock),54,154,18,u.AMBER)
		u.txt("J   前往值班室",54,180,16,u.WHITE)
		return
	var top="第 %d 波    ·    剩余 %d 人"%[wave+1,in_play()+ROSTER[grade][wave].size()-next] if clock<=0. else ("准备落锁" if wave<0 else "下一波")+"    %d s"%ceili(clock)
	u.txt(top,53,155,18,u.AMBER)
	u.txt("J    接防",411,155,16,u.ASH,u.cn,2)
	for i in 2:
		var x=53.+i*182.
		var f=hp/gate_max() if i==0 else supply/128.
		var name=("门锁" if hp>0. else "已破门") if i==0 else "应急供电"
		u.txt(name,x,187,16,u.WHITE)
		u.txt("%d %%"%ceili(f*100.),x+163,187,16,u.WHITE,u.nums,2)
		u.bar(x,202,163,5,f,u.GREEN if f>.35 else u.RED)
	for z in intruders:
		if z.hp<=0. or (z.stage!=2 and z.wind<=.0):continue
		var mark=z.pos+Vector3.UP*(z.height+.24)
		if g.cam.is_position_behind(mark):continue
		var at=g.cam.unproject_position(mark)-u.origin
		if at.x<60. or at.x>1540. or at.y<110. or at.y>730.:continue
		u.txt("攀爬" if z.stage==2 else "!",at.x,at.y,17,u.AMBER if z.stage==2 else u.RED,u.cn,1,true)
