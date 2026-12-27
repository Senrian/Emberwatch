extends RefCounted
# 227 / Pine pass. The paved shoulder is clear on the east side of the
# north gate and the west side of the south gate. Gate-local +Z points in.
# Never move the player through a shutter or serialize an actor mid-stride.
const CALLS=["测线员","护林员"]
const INCOMING=[
	[.0,0,11.,-41.],[2.,0,14.,-31.],[4.7,1,11.,-46.],[7.6,0,8.,-44.],
	[10.3,1,15.,-37.],[12.2,0,12.,-32.],[15.3,2,10.,-49.],
	[18.2,0,12.,-42.],[19.4,1,15.,-51.],[22.1,0,9.,-39.],[24.7,1,13.,-38.],
	[27.3,0,10.,-36.],[29.,1,12.,-28.],[30.5,1,10.,-34.]]
const VANTAGE=Vector3(11.075,2.897,1.36)
var host
var g
var w
var e
var gate
var active=false
var crew=[]
var pack=[]
var elapsed=.0
var next=0
var boost=.0
var cooldown=.0
var last_frame=-1
var dark=false
var entered=0
var notice=""
var duration=.0
var ammo_before=0
var alarm=.0

func _init(owner):
	host=owner
	e=owner.e
	w=e.w
	g=e.g

func start(a):
	if active or a.id!=227 or w.riding() or w.in_battle() or g.building or not e.activities.sit.is_empty():return
	if w.photo.active or w.binoculars or not e.activities.work.is_empty():return
	g.menu("")
	g.save()
	gate=a
	active=true
	elapsed=-6.
	next=0
	entered=0
	alarm=.0
	cooldown=.0
	boost=.0
	last_frame=-1
	notice=""
	duration=.0
	dark=w.land.night>.44
	ammo_before=host.settings[227].shots
	e.life.stop()
	var vantage=a.mat*VANTAGE
	g.player.position=vantage
	g.player.velocity=Vector3.ZERO
	g.run=.0
	var eye=vantage+Vector3.UP*1.5
	var aim=eye.direction_to(a.mat*Vector3(7.2,1.45,-27.))
	g.yaw=atan2(-aim.x,-aim.z)
	g.pitch=asin(aim.y)
	g.update_cam()
	g.warning("松岭"+a.title+"    /    掩护两名巡山员沿路肩回站")
	g.sound("ping",-7.,.87)

func say(s):
	notice=s
	duration=3.8

func open_gate(a):
	if active and a==gate:
		for r in crew:
			if r.z> -7.5 and r.z<4.4:return true
	return false

func stop():
	if not active:return
	for z in pack:
		if g.swarm.live.has(z):
			g.swarm.live.erase(z)
			z.node.queue_free()
	for r in crew:
		if is_instance_valid(r.node):r.node.queue_free()
	active=false
	gate=null
	pack.clear()
	crew.clear()

func leave(reason):
	if not active:return
	var settings=host.settings[227]
	var rescued=entered
	var used=settings.shots-ammo_before
	var saved_crew=0
	for r in crew:
		if r.hp>=90.:saved_crew+=1
	var reward=0
	if reason=="safe":
		settings.trips+=1
		var score=100*entered+saved_crew*30+maxi(0,72-ceili(elapsed))
		settings.best=maxi(settings.best,score)
		if settings.last!=w.night_count:
			settings.last=w.night_count
			reward=58+saved_crew*12+(15 if dark else 0)
			g.scrap+=reward
			g.kits+=1
			g.points(96)
		g.sound("ping",-6.,1.28)
	elif reason=="fall":
		g.health=g.maxhp()
		g.player.position=gate.mat*VANTAGE
		g.player.velocity=Vector3.ZERO
		g.update_cam()
	stop()
	if reason=="safe":
		g.warning("两人归队    /    "+("零件 +%d    医疗包 +1"%reward if reward else "今日救援补给已领取"))
		g.notice("用时 %d 秒    ·    哨炮消耗 %d 发    ·    轻伤或完好 %d 人"%( [ceili(elapsed),used,saved_crew] ),6.)
	elif reason=="help":
		g.notice("后援班接手，巡山员正在从备用道路撤出。",5.)
	else:
		g.warning("接应中断    /    救援车已出发")
		g.notice("可在值班室给哨炮充电，再试一次。",5.)
	g.save()

func add_walker(i):
	var r=e.life.create([4,36][i])
	r.merge({"id":i,"title":CALLS[i],"hp":100.,"z":-35.5 if i==0 else -43.,"pause":.0,"safe":false,"walk":false,"shock":.0})
	r.node.position=position(r.z)
	r.node.rotation.y=gate.mat.basis.get_euler().y
	r.anim.play("Idle")
	crew.append(r)
	say("测线员    /    能看见岗亭了！先掩护我过弯！" if i==0 else "护林员    /    我在后面，背包很重，跑不快。")

func position(z):
	var x=5.652
	if gate.title=="北岗":x-=smoothstep(.0,24.,-z)*.78
	else:x+=smoothstep(.0,43.,-z)*.97
	var p=gate.mat*Vector3(x,.0,z)
	p.y=w.height(p.x,p.z)+.024
	return p

func walker(r,dt):
	r.pause=maxf(.0,r.pause-dt)
	r.shock=maxf(.0,r.shock-dt)
	if r.z>=4.83:
		if r.walk:r.anim.play("Idle",.13)
		r.walk=false
		r.node.visible=false
		return
	var speed=[1.367,1.205][r.id]*(1.416 if boost>.0 else 1.)
	if r.pause>.0 or (r.z> -1.62 and gate.lift<.92 and r.z< -.9):
		if r.walk:r.anim.play("Idle",.1)
		r.anim.speed_scale=1.
		r.walk=false
		return
	if not r.walk:r.anim.play("route/Walk",.12)
	r.walk=true
	r.anim.speed_scale=speed/r.node.get_meta("stride",1.14)
	r.z+=speed*dt
	r.node.position=position(r.z)
	if r.z>1.6 and not r.safe:
		r.safe=true
		entered+=1
		say("值班员    /    第一位进门了，注意后面！" if entered==1 else "值班员    /    人齐了，别把尾巴带进来！")
		g.sound("ping",-11.,1.19)

func sprint():
	if not active:return
	if cooldown>.0 or crew.size()<=entered:return
	boost=3.64
	cooldown=11.
	g.sound("ping",-8.,1.08)
	for r in crew:r.pause=.0
	say("值班员    /    突进，趁现在！")

func add_threat(spec):
	var p=gate.mat*Vector3(spec[2],.0,spec[3])
	p.y=w.height(p.x,p.z)
	var kind=spec[1]
	var z=w.threat.spawn(p,kind,true)
	z.perimeter=true
	z.hp=[149.,118.,485.][kind]*(1.13 if dark else 1.)
	z.max=z.hp
	z.speed=[2.23,4.45,2.42][kind]
	z.lock=-2
	z.hitting=false
	z.node.rotation.y=gate.mat.basis.get_euler().y
	pack.append(z)
	if kind==2:
		g.sound("roar",-6.,.724,p)
		say("值班员    /    林边出来个大的，瞄头打断它！")
	next+=1

func victim(z):
	var best=-2
	var distance=INF
	for r in crew:
		if r.safe:continue
		var gap=z.pos.distance_to(r.node.position)
		if gap<distance:
			distance=gap
			best=r.id
	var player=gate.inv*g.player.position
	if player.z< -1. and absf(g.player.position.y-z.pos.y)<1.42 and g.player.position.distance_to(z.pos)<minf(5.6,distance):
		return -1
	return best

func target(idx):
	if idx>=0:return crew[idx].node.position
	if idx==-1:return g.player.position
	return gate.mat*Vector3(6.18,.0,-1.13)

func impact(z):
	var idx=z.lock
	if idx== -2:return
	if idx>=0 and crew[idx].safe:return
	var vector=target(idx)-z.pos
	if vector.length()>2.26 or z.turn.dot(vector.normalized())<.42:return
	if idx== -1:
		if not g.ray(z.pos+Vector3.UP,vector.normalized(),maxf(.1,vector.length()-.27)):
			g.wound([13.,10.,29.][z.type])
		return
	var friend=crew[idx]
	if friend.shock>.0:return
	friend.hp=maxf(.0,friend.hp-[13.,10.,31.][z.type])
	friend.pause=.427 if boost<=.0 else .0
	friend.shock=.78
	g.sound("hit",-11.,.95,friend.node.position)
	say(friend.title+"    /    有东西跟上了，快帮帮我！")

func pursue(z,dt):
	z.attack=maxf(.0,z.attack-dt)
	z.hit=maxf(.0,z.hit-dt)
	z.stun=maxf(.0,z.stun-dt)
	if z.anim:z.anim.speed_scale=.31 if z.stun>.0 else [1.39,2.18,1.51][z.type]
	z.mesh.rotation.x=-1.41*z.hit-.17*float(z.stun>.0)
	if z.stun>.0:return
	if z.wind>.0:
		z.wind=maxf(.0,z.wind-dt)
		z.mesh.rotation.x=-.25*sin(PI*z.wind/.795)
		if z.wind<=.0:
			impact(z)
			z.attack=[1.51,1.2,1.91][z.type]
		return
	if z.hitting:
		if z.anim:z.anim.play("Zombie Shamble" if z.type==0 else "Zombie Reach",.1)
		z.hitting=false
	var idx=victim(z)
	var here=gate.inv*z.pos
	var end=gate.inv*target(idx)
	if idx== -2:
		end.x=5.7+1.13*absf(cos(z.phase))
		end.z=-2.04-absf(sin(z.phase))*1.74
	elif idx>=0 and end.z> -.37:end.z=-.37
	end.y=here.y
	var gap=end-here
	var face=gate.mat.basis*gap.normalized()
	if gap.length()>.01:z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(face.x,face.z),minf(1.,dt*8.2))
	if gap.length()>(.25 if idx== -2 else 1.447):
		var velocity=gap.normalized()
		for other in pack:
			if other==z or other.hp<=0:continue
			var d=here-gate.inv*other.pos
			d.y=.0
			if d.length_squared()<1.:velocity+=d.normalized()*(1.-d.length())*.976
		var move=here+velocity.limit_length()*dt*z.speed
		# The gate pillars and traffic lane are solid even for mission actors.
		move.x=clampf(move.x,4.712,15.1)
		if move.z> -2.3:move.x=minf(move.x,6.74)
		move.z=minf(move.z,-.79)
		z.pos=gate.mat*move
		z.pos.y=w.height(z.pos.x,z.pos.z)
		z.node.position=z.pos
	elif idx!= -2 and z.attack<=.0:
		z.wind=[.64,.473,.795][z.type]
		z.turn=face
		z.lock=idx
		z.hitting=true
		if z.anim:z.anim.play("Zombie Attack",.09)
		if alarm<=.0:
			g.sound("roar",-12.,.89,z.pos)
			alarm=1.47

func step(dt):
	if not active:return
	if g.health<=.0:
		leave("fall")
		return
	if g.player.position.distance_squared_to(gate.mat.origin)>74.*74.:
		leave("help")
		return
	if g.cheats[4]:
		for r in crew:r.anim.speed_scale=.0
		for z in pack:
			if z.hp>.0 and z.anim:z.anim.speed_scale=.0
		return
	alarm=maxf(.0,alarm-dt)
	duration=maxf(.0,duration-dt)
	cooldown=maxf(.0,cooldown-dt)
	boost=maxf(.0,boost-dt)
	elapsed+=dt
	if elapsed<.0:return
	if crew.is_empty():add_walker(0)
	if crew.size()==1 and elapsed>7.73:add_walker(1)
	for r in crew:
		if r.hp<=.0:
			leave("lost")
			return
		walker(r,dt)
	var alive=0
	for z in pack:
		if z.hp>.0 and g.swarm.live.has(z):
			alive+=1
			pursue(z,dt)
	if next<INCOMING.size() and elapsed>=INCOMING[next][0] and alive<10 and last_frame!=Engine.get_process_frames():
		last_frame=Engine.get_process_frames()
		add_threat(INCOMING[next])
	elif entered==2 and next==INCOMING.size() and alive==0:
		leave("safe")

func hud(u):
	if not active:return
	var c=host.settings[227]
	u.box(464,105,672,94,Color("0c1a20ec"))
	u.box(464,105,4,94,u.AMBER)
	u.txt("松岭"+gate.title,486,141,21,u.AMBER)
	u.txt("接应还有  %d  秒"%ceili(-elapsed) if elapsed<.0 else ("清除门外余敌" if entered==2 else "掩护归队    %d / 2"%entered),641,141,21,u.WHITE)
	u.txt("电量  %d"%int(c.cell),1118,140,18,u.ASH,u.cn,2)
	if elapsed<.0:u.txt("瞄准追兵头部打断扑击     ·     E   催促冲刺     ·     J   交给后援",486,178,18,u.WHITE)
	elif entered==2:u.txt("门外剩余   %d   ·   J   呼叫后援接防"%remaining(),486,178,18,u.GREEN)
	else:
		for i in 2:
			var x=486+i*206
			var r=crew[i] if i<crew.size() else null
			u.txt(CALLS[i],x,178,17,u.ASH)
			if not r:u.txt("等待信号",x+69,178,17,u.ASH)
			elif r.safe:u.txt("已归队",x+69,178,17,u.GREEN)
			else:
				u.bar(x+64,166,101,9,r.hp*.01,u.GREEN if r.hp>41. else u.RED)
				var p=r.node.position+Vector3.UP*2.08
				if not g.ads and not g.cam.is_position_behind(p):
					var q=g.cam.unproject_position(p)-u.origin
					if q.x>=100. and q.x<1500. and q.y>234. and q.y<715.:
						var down=PackedVector2Array([q+Vector2(-6,-8),q+Vector2(6,-8),q])
						u.draw_colored_polygon(down,u.GREEN if r.shock<=.0 else u.RED)
		u.txt("正在冲刺" if boost>.0 else ("再等 %.1f 秒"%cooldown if cooldown>.0 else "E   催促冲刺"),1118,178,17,u.AMBER,u.cn,2)
	if duration>.0 and not g.ads:u.txt(notice,800,738,20,u.WHITE,u.cn,1,true)

func remaining():
	var total=INCOMING.size()-next
	for z in pack:
		if z.hp>.0 and g.swarm.live.has(z):total+=1
	return total
