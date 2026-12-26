extends RefCounted

# Each site uses its surveyed plateau. Architecture, markers, collision and
# arrival poses share the same local frame; cable travel never swaps maps.
const Bread=preload("res://scripts/alpine_bread.gd")
const Residents=preload("res://scripts/alpine_people.gd")
const Village=preload("res://scripts/alpine_village.gd")
const Ropeway=preload("res://scripts/alpine_ropeway.gd")
const Farm=preload("res://scripts/alpine_farm.gd")
const SITES=[Vector3(-2456,111,252),Vector3(-2692,318,-760),Vector3(-2500,76,1020)]
const HERD=["艾达","萝蒂","佩珀"]
const EXTRA="res://assets/alpine/"
var w
var g
var root=Node3D.new()
var active=false
var points=[]
var towns=[null,null,null]
var line
var farm
var bread
var residents=[null,null,null]
var gait_clips={}
var aid=[-1,-1,-1]
var exchanges=0
var rennet=false
var clock=.0
var last_watch=-INF
var hot=null
var cooldown=.0
var night=-1.
var loads=0
var forage=0
var milk=0
var cheese=0
var gifts=0
var ring_day=-1
var traded=-1
var milking=[-1,-1,-1]
var fed=[-1,-1,-1]
var chewing=[.0,.0,.0]
var kettles=[-.1,-.1,-.1]
var ring=.0
var gate=.0
var foley=[]
var system_ready=false

func _init(world):
	w=world
	g=w.g
	root.name="WesternCantons"
	w.root.add_child(root)
	line=Ropeway.new(self)
	bread=Bread.new(self)
	for id in ["bronze","chime","pour","roller","traction"]:
		var path=EXTRA+id+".wav"
		if ResourceLoader.exists(path):g.audio["alp_"+id]=load(path)
	system_ready=true

func sound(id,db,rate,where):
	var key="alp_"+id
	if key in g.audio:g.sound(key,db,rate,where)

func state()->Dictionary:
	return {"bread":bread.state(),"rope":line.state(),"aid":aid.duplicate(),"rennet":rennet,"forage":forage,"milk":milk,"cheese":cheese,"gifts":gifts,"ring":ring_day,"traded":traded,
		"milking":milking.duplicate(),"fed":fed.duplicate(),"chewing":chewing.duplicate(),"kettles":kettles.duplicate()}

func _slot(data,key,i,fallback):
	var values=data.get(key,[])
	if values is Array and i<values.size() and values[i]!=null:return values[i]
	return fallback

func restore(data):
	stop()
	last_watch=-INF
	if not (data is Dictionary):data={}
	bread.restore(data.get("bread",{}))
	rennet=bool(data.get("rennet",false))
	forage=clampi(int(data.get("forage",0)),0,3)
	milk=clampi(int(data.get("milk",0)),0,12)
	cheese=clampi(int(data.get("cheese",0)),0,24)
	gifts=maxi(0,int(data.get("gifts",0)))
	ring_day=int(data.get("ring",-1))
	traded=int(data.get("traded",-1))
	for i in 3:
		aid[i]=int(_slot(data,"aid",i,-1))
		milking[i]=int(_slot(data,"milking",i,-1))
		fed[i]=int(_slot(data,"fed",i,-1))
		chewing[i]=clampf(float(_slot(data,"chewing",i,.0)),.0,3.7)
		kettles[i]=clampf(float(_slot(data,"kettles",i,-.1)),-.1,14.)
	var ride=data.get("rope",{})
	line.restore(ride if ride is Dictionary else {})
	active=line.riding
	if active:
		g.arms.visible=false
		line.place()

func arrival(i)->Dictionary:
	var id=clampi(i-28,0,2)
	var eyes=[Vector3(.774,.157,18.2),Vector3(3.2,.156,9.06),Vector3(7.87,.156,16.74)]
	var yaw=[.298,.365,.733][id]
	_ensure(id,true)
	return {"pos":SITES[id]+eyes[id],"yaw":yaw,"pitch":-.043}

func inside(p)->bool:
	if active:return true
	for town in towns:
		if town and town.inside(p):return true
	return false

func protected(p,border=.0):
	if line.corridor(p,border):return true
	for i in 3:
		var d=SITES[i]-p
		if Vector2(d.x,d.z).length()<[65.,44.,51.][i]+border:return true
	return false

func _ensure(index,detail=false):
	if towns[index]==null:
		towns[index]=Village.new(self,index)
		towns[index].evening(maxf(.0,night))
		loads+=1
	if index in [0,1]:
		line.build()
	if detail:
		towns[index].furnish()
		if index==0:bread.build(towns[index])
		if index==2 and farm==null:farm=Farm.new(self,towns[2])
		if residents[index]==null:residents[index]=Residents.new(self,towns[index])

func _temperature(dt):
	# Sleeping advances the dough, the mill and cheese as well as the sky.
	# Ordinary frames retain their real-time precision.
	var now=24.*float(w.night_count)+w.hour
	var elapsed=dt
	if is_finite(last_watch) and now-last_watch>.191:elapsed=maxf(dt,(now-last_watch)*62.)
	last_watch=now
	var dusk=1.-smoothstep(5.321,7.7,w.hour)*(1.-smoothstep(15.788,18.927,w.hour))
	if absf(night-dusk)>.031:
		night=dusk
		for town in towns:
			if town:town.evening(night)
		line.evening(night)
	for i in 3:
		chewing[i]=maxf(.0,chewing[i]-elapsed)
		if kettles[i]>.0:kettles[i]=maxf(.0,kettles[i]-elapsed)
	clock+=dt
	bread.tick(elapsed)
	cooldown=maxf(.0,cooldown-dt)
	ring=maxf(.0,ring-dt)
	gate=maxf(.0,gate-dt)

func step(dt):
	_temperature(dt)
	hot=null
	var p=g.player.global_position
	var western=p.x< -1550. and absf(p.z)<2080.
	if active:
		line.step(dt)
		active=line.riding
		if not active:
			g.arms.visible=true
			cooldown=.49
		p=g.player.global_position
	elif not western:
		root.visible=false
		return
	root.visible=true
	for i in 3:
		var distance=p.distance_squared_to(SITES[i])
		if distance<767.*767.:_ensure(i,distance<142.*142.)
		var town=towns[i]
		if town:
			town.root.visible=distance<805.*805.
			if distance<188.*188.:town.living(dt,p)
			if distance<115.*115. and residents[i]:residents[i].step(dt,p)
	if bread.oven:
		var near=p.distance_squared_to(bread.oven.origin)<118.*118.
		bread.oven.root.visible=near
		if near:
			bread.oven.living(dt,p)
			bread.field.step()
	if not line.ready and line.near(p):line.build()
	if line.ready:
		line.root.visible=active or line.near(p)
		if not active and line.root.visible:line.step(dt)
	if farm and p.distance_squared_to(SITES[2])<121.*121.:farm.step(dt,p)
	if not active and not w.riding() and not w.in_water:hot=_focus(p)

func stop():
	hot=null
	ring=.0
	gate=.0
	cooldown=.0
	line.stop()
	if active:
		active=false
		g.arms.visible=true

func _focus(p):
	var station=line.station(p)
	if station>=0:return {"key":"lift","id":station}
	var best=INF
	var target=null
	var eye=g.cam.global_position
	for f in points:
		var delta=f.pos-p
		if absf(delta.y)>2.46 or delta.length_squared()>f.range*f.range+2.6:continue
		var span=Vector2(delta.x,delta.z).length()
		if span>f.range:continue
		var sight=f.pos-eye
		var dist=sight.length()
		if dist<.01:continue
		var dir=sight/dist
		var facing=-g.cam.global_basis.z.dot(dir)
		if facing<f.look and span>.754:continue
		var rank=span*.661+(1.-facing)*4.833
		if rank>=best:continue
		var block=g.ray(eye,dir,dist)
		if block and block.position.distance_to(f.pos)>(.814 if f.key=="cow" else .59):continue
		best=rank
		target=f
	return target

func prompt()->String:
	if active:return line.prompt()
	if not hot:return ""
	var i=hot.id
	match hot.key:
		"person":return residents[i%3].prompt(i)
		"bake":return bread.prompt(i)
		"lift":return "E  乘缆车去"+("山口" if i==0 else "牧谷")+"    /    可环顾山谷"
		"cow":
			var a=HERD[i]+"    /    "
			if milking[i]==w.night_count:return "E  抚摸"+HERD[i]+"    ·    明天再挤奶"
			if fed[i]!=w.night_count:
				if forage>0:return "E  喂"+HERD[i]+"苜蓿    /    干草 × "+str(forage)
				return "E  从"+HERD[i]+"身边的草架取苜蓿"
			if chewing[i]>.0:return a+"正在吃草    "+str(ceili(chewing[i]))+" 秒"
			if milk>=12:return "奶罐已满    /    到东侧奶酪房加工鲜奶"
			return "E  给"+HERD[i]+"挤奶    /    每日一次"
		"hay":return "E  抱一捆干草    /    可喂 3 头奶牛"
		"bell":
			if cheese>0:return "E  摇铃送奶酪给巡山队    /    奶酪 × "+str(cheese)
			return "E  敲响山口铜铃，听山谷回声"
		"kettle":
			if kettles[i]>.0:return "铜锅里奶清正在分离    /    "+str(ceili(kettles[i]))+" 秒"
			if kettles[i]==.0:return "E  取出凝乳，压成两块山地奶酪"
			if milk>0:return "E  生火制酪    /    鲜奶 × "+str(milk)
			return "E  查看奶酪锅    /    夏牧场可取鲜奶"
		"supper":
			if cheese>0:return "E  切一块山地奶酪吃    /    奶酪 × "+str(cheese)
			if milk>0:return "E  温一杯鲜奶    /    鲜奶 × "+str(milk)
			if bread.loaves>0:return bread.prompt(3)
			return "E  看桌上的食谱"
		"bed":return "E  在山舍过夜    /    休息 6 小时"
	return ""

func interact()->bool:
	if active:
		if line.time>1.1:line.skip()
		return true
	if w.riding() or w.in_water:return false
	hot=_focus(g.player.global_position)
	if not hot:return false
	if cooldown>.0:return true
	cooldown=.44
	var i=hot.id
	match hot.key:
		"person":residents[i%3].talk(i)
		"bake":bread.use(i,hot.pos)
		"lift":
			if w.in_battle():
				g.notice("先脱离战斗再乘车")
				return true
			if line.board(i):active=true
		"hay":_hay(hot.pos)
		"cow":
			if not farm:return false
			if milking[i]==w.night_count:
				farm.pet(i,1.8)
				g.notice(HERD[i]+"贴了贴你的手。明天还有鲜奶。")
			elif fed[i]!=w.night_count:
				if forage<=0:
					_hay(hot.pos)
					return true
				forage-=1
				fed[i]=w.night_count
				chewing[i]=3.36
				farm.pet(i,1.15)
				g.notice(HERD[i]+"开始吃草。稍等片刻，就可以挤奶。")
			elif chewing[i]>.0:g.notice("等"+HERD[i]+"把嘴里的草嚼完")
			elif milk>=12:g.notice("奶罐满了，先到奶酪房加工")
			else:
				milking[i]=w.night_count
				milk+=1
				farm.pet(i,1.73)
				sound("pour",-7.,1.193,hot.pos)
				g.notice("鲜奶 +1    /    去东边奶酪房的铜锅制酪")
		"kettle":
			if kettles[i]>.0:g.notice("凝乳还没定形，再等 "+str(ceili(kettles[i]))+" 秒")
			elif kettles[i]==.0:
				if cheese>22:g.notice("背包放不下了，先去山口送些奶酪")
				else:
					kettles[i]=-.1
					cheese+=2
					sound("chime",-19.,.83,hot.pos)
					g.notice("山地奶酪 +2    /    可在餐桌食用，或带去山口铜铃处")
			elif milk<=0:g.notice("去夏牧场给奶牛喂草、挤奶，再回来加热鲜奶")
			else:
				milk-=1
				kettles[i]=3. if rennet else 11.
				rennet=false
				sound("pour",-6.,.887,hot.pos)
				g.notice("鲜奶倒进铜锅，轻轻搅拌，等待凝乳定形")
		"supper":_eat(hot.pos)
		"bell":_ring(hot.pos)
		"bed":w.rest()
	return true

func _hay(p):
	if forage>=3:
		g.notice("怀里已经抱满了苜蓿")
		return
	forage=3
	sound("roller",-20.,1.517,p)
	g.notice("苜蓿干草 × 3    /    靠近奶牛，按 E 喂食")

func _eat(p):
	if cheese<=0 and milk<=0:
		if bread.loaves>0:
			bread.eat(p)
			return
		g.notice("一罐鲜奶可制两块奶酪。带给山口巡山队可换补给。")
		return
	var solid=cheese>0
	if solid:cheese-=1
	else:milk-=1
	g.health=minf(100.,g.health+(22. if solid else 9.))
	g.stamina=100.
	w.cold=maxf(.0,w.cold-37.)
	if g.camp.enabled:
		g.camp.d.hunger=minf(100.,g.camp.d.hunger+(47. if solid else 17.))
		g.camp.d.thirst=minf(100.,g.camp.d.thirst+(8. if solid else 39.))
	sound("pour",-19.,1.731,p)
	g.notice(("烤奶酪" if solid else "热牛奶")+"    /    体力已回满，恢复生命、驱散寒意")

func _ring(p):
	if ring>1.81:return
	ring=3.16
	sound("bronze",-3.,.641,p)
	if cheese>0:
		cheese-=1
		gifts+=1
		g.scrap+=18
		g.points(85)
		if g.camp.enabled:g.camp.d.food+=1
		var daily=traded!=w.night_count
		if daily:g.kits+=1
		traded=w.night_count
		g.notice("巡山队收下奶酪    /    废料 +18"+("    医疗包 +1" if daily else "")+("    食物 +1" if g.camp.enabled else ""))
	else:g.notice("铜铃声传进山谷。巡山队今天还缺奶酪。")
	ring_day=w.night_count
