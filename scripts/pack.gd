extends RefCounted
const ITEMS=["野战罐头","饮用水","生水","滤芯","止血绷带","抗生素","保养油","精密备件","废金属","工具钳","步枪弹盒","霰弹盒","精确弹盒","轻型弹盒"]
const MASS=[.48,.65,.7,.12,.18,.09,.24,.68,.86,.42,.47,.62,.52,.39]
const USE=["进食，饱腹 +42","饮用，水分 +55","过滤，消耗 1 个滤芯","和生水一起使用","止血并治疗 24 点","处理伤口，减少伤病天数","保养当前枪械，状态 +32%","修复枪械，需要工具钳","拆解成 12 零件，需要工具钳","拆解和修理时自动使用","拆封 30 发步枪弹","拆封 12 发霰弹","拆封 16 发精确弹","拆封 36 发冲锋枪和手枪用弹药"]
const TIMES=[3.1,1.9,4.1,4.1,3.0,2.2,3.1,4.2,3.3,0,1.1,1.1,1.1,1.1]
var c
var g
var selected=0
var source=""
var title=""
var active=-1
var timer=0.0
var length_s=0.0
var elapsed=0.0

func _init(camp):
	c=camp
	g=c.g

func close():
	source=""
	timer=0
	active=-1
	selected=0

func weight():
	var n=0.0
	for i in ITEMS.size():n+=MASS[i]*c.d.pack[i]
	return n+g.kits*.32+g.grenades*.36+g.ammo[0]*.012+g.ammo[1]*.034+g.ammo[2]*.019+g.ammo[3]*.009

func limit():return 24.0+2.5*c.gear(3)+1.5*g.skills[5]

func open(key="",kind="物资箱"):
	source=key
	title=kind
	if key not in ["","store","bike"] and not c.d.boxed.has(key):
		var rng=RandomNumberGenerator.new()
		rng.seed=hash(key)+c.d.day*151
		var contents=[]
		contents.resize(ITEMS.size())
		contents.fill(0)
		for n in 6:
			contents[rng.randi_range(0,13)]+=1
		contents[10]+=1
		contents[8]+=1
		c.d.boxed[key]=contents
	selected=0
	g.sound("metal",-7,.66)
	g.menu("pack")

func other():
	if source=="bike":return g.frontier.bike.cargo
	if source=="store":return c.d.stash
	return c.d.boxed.get(source,[])

func transfer(take,stack=false):
	if source=="" or timer>0:return
	var i=selected
	var from=other() if take else c.d.pack
	var to=c.d.pack if take else other()
	if from[i]<=0:
		g.notice("这一侧没有该物品")
		return
	if take and weight()+MASS[i]>limit():
		g.notice("背包已满，先放下其他物品")
		return
	var qty=from[i] if stack else 1
	if take:qty=mini(qty,floori((limit()-weight()+.00001)/MASS[i]))
	elif source=="bike":
		var bike=g.frontier.bike
		qty=mini(qty,floori((bike.LIMIT-bike.weight()+.00001)/MASS[i]))
		if qty<=0:
			g.notice("货箱已满，先取出几件物资")
			return
	from[i]-=qty
	to[i]+=qty
	g.sound("click",-6)
	g.save()

func begin(i):
	var p=c.d.pack
	if timer>0:return
	if i==3:i=2
	if i==9:
		g.notice("选中废金属或精密备件即可使用工具钳")
		return
	if i>=0 and p[i]<=0:
		g.notice("背包里没有"+ITEMS[i])
		return
	if i==2 and p[3]==0:
		g.notice("需要滤芯，无法过滤")
		return
	if i in [7,8] and p[9]==0:
		g.notice("需要一把工具钳")
		return
	if i in [6,7] and c.wear()>=99.9:
		g.notice("当前武器状态良好")
		return
	if i==4 and not c.d.bleed and g.health>=g.maxhp():
		g.notice("没有需要包扎的伤口")
		return
	if i==5 and c.d.injury==0:
		g.notice("当前没有伤病")
		return
	if (i==0 and c.d.hunger>=99) or (i==1 and c.d.thirst>=99):
		g.notice("无需补充")
		return
	if i<0 and (g.kits<=0 and not g.cheats[1]):
		g.notice("没有医疗包")
		return
	if i<0 and g.health>=g.maxhp() and not c.d.bleed:
		g.notice("生命已满")
		return
	g.menu("")
	active=i
	timer=TIMES[i] if i>=0 else 3.7
	length_s=timer
	g.reload_time=0
	g.sound("load",-7,.83)

func finish():
	var p=c.d.pack
	var i=active
	if i>=0:p[i]-=1
	match i:
		0:c.d.hunger=minf(100,c.d.hunger+42)
		1:c.d.thirst=minf(100,c.d.thirst+55)
		2:
			p[3]-=1
			p[1]+=1
		4,-1:
			if i<0 and not g.cheats[1]:g.kits-=1
			c.d.bleed=false
			g.health=minf(g.maxhp(),g.health+(24 if i==4 else 65)*(1+.12*c.gear(4)+.06*g.skills[8]))
		5:c.d.injury=maxi(0,c.d.injury-2)
		6,7:c.d.wear[g.weapon]=minf(100,c.wear()+(32 if i==6 else 72))
		8:g.scrap+=12
		10,11,12,13:g.ammo[i-10]+=[30,12,16,36][i-10]
	g.sound("ping",-7)
	g.notice("已过滤出一瓶饮用水" if i==2 else ("止血处理完成" if i in [4,-1] else "已使用 "+ITEMS[i]))
	timer=0
	active=-1

func donate(i):
	if timer>0 or c.d.pack[i]<=0:return
	c.d.pack[i]-=1
	if i==0:c.d.food+=4
	else:c.d.med+=3
	g.notice("已交给社区仓库")
	g.save()

func step(dt):
	var d=c.d
	if timer>0:
		if g.hurt>.54:
			timer=0
			active=-1
			g.notice("受到攻击，动作中断")
		else:
			timer-=dt
			if timer<=0:finish()
	if g.cheats[0]:return
	d.thirst=maxf(0,d.thirst-dt*(.033+g.run*.055)*(1.-.03*g.skills[6]))
	d.hunger=maxf(0,d.hunger-dt*.024*(1.-.03*g.skills[6]))
	if g.health<=0:return
	if d.bleed:g.health=maxf(1,g.health-dt*.86)
	if d.hunger<=0 or d.thirst<=0:g.health=maxf(1,g.health-dt*.22)


func stow():
	if timer>0:return
	for i in 4:
		var bundle=[30,12,16,36][i]
		while g.ammo[i]>[120,24,32,72][i]+bundle:
			g.ammo[i]-=bundle
			c.d.stash[10+i]+=1
	for i in 2:
		var extra=maxi(0,(g.kits if i==0 else g.grenades)-5)
		c.d.armory[i]+=extra
		if i==0:g.kits-=extra
		else:g.grenades-=extra
	g.notice("多余弹药、手雷和医疗包已存入军需库")
