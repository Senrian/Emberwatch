extends RefCounted
const S=preload("res://scripts/story.gd")
const BUILD=["温室农场","应急医院","机械工厂","地下宿舍","民兵营房","加固围墙"]
const BENEFIT=["每级日产 5 份口粮","每级日产 2 药，减少伤亡","提高零件收入及装备改装上限","每级增加 18 张床，减少拥挤","减缓外线反扑，降低进攻强度","所有城门每级增加 180 耐久"]
const JOBS=["农务","医疗","拆解","施工"]
const GEAR=["枪管调校","快换弹袋","防弹护具","行军背架","医疗工具","破片装药"]
const MODS=["枪械伤害 +9%","装填加快 7%","受伤降低 6%","负重上限 +2.5 kg","治疗效果 +12%","投掷物杀伤 +12%"]
const SEASONS=["早春","盛夏","深秋","寒冬"]
var g
var enabled=false
var d={}
var tab=0
var selected=0
var log_index=-1
var day_fx
var packs
var field
var room
var report=""
var structures
var battle_won=false

func _init(game):
	g=game
	d=defaults()
	packs=preload("res://scripts/pack.gd").new(self)
	field=preload("res://scripts/sortie.gd").new(self)
	room=preload("res://scripts/room.gd").new(self)

func defaults():
	return {"day":1,"pop":30,"food":96,"med":19,"spirit":72,"jobs":[2,1,2,1],"levels":[0,0,0,0,0,0],"armory":[0,0],"order":-1,"work":0,"cost":0,"gear":[0,0,0,0,0,0],"wear":[100.0,100.0,100.0],"next":4,"event":0,"region":0,"front":[0,0,0,0],"pressure":[26,18,23,15],"partial":[0,0,0,0],"history":[],"veterans":0,"journal":[],"losses":0,"victories":0,"peaks":0,"task":-1,"clears":0,"raid":0,"plan":[],"boxed":{},"pack":[3,2,2,2,1,1,1,1,0,1,0,0,0],"hunger":85.0,"thirst":87.0,"bleed":false,"injury":0,"stash":[3,3,0,2,2,1,0,1,0,1,0,0,0]}

func initialize(on,save_data):
	enabled=on
	field.end_scene()
	packs.close()
	tab=0
	selected=0
	log_index=-1
	report=""
	if is_instance_valid(structures):structures.queue_free()
	d=defaults()
	if not on:return
	if save_data.is_empty():
		g.rescued=d.pop
		g.scrap=315
		g.kits=2
		g.grenades=3
		broadcast()
	else:d.merge(save_data,true)
	while d.wear.size()<g.CAP.size():d.wear.append(100.)
	for list in [d.pack,d.stash]+d.boxed.values():
		while list.size()<packs.ITEMS.size():list.append(0)
	rebuild()
	refresh()
	g.menu("war")

func broadcast():
	if d.task!=-1:return
	if d.event<S.LOG.size() and d.peaks>=S.LOG[d.event][0]:
		d.task=d.event
	elif d.day>1 and d.day%3==0:
		d.task=100+posmod(d.day/3+3*d.region,S.INCIDENTS.size())
	if d.task>=0:tab=0

func current():
	if d.task<0:return []
	if d.task>=100:
		var r=S.INCIDENTS[d.task-100]
		return [0,r[0],r[1],"今天的运输车只能跑一趟。",r[2],r[3],r[4],r[5]]
	return S.LOG[d.task]

func decide(n):
	var r=current()
	if r.is_empty():return
	var effect=r[5+n*2]
	if d.food+effect[0]<0 or d.med+effect[1]<0 or (effect[2]<0 and g.scrap< -effect[2] and not g.cheats[2]):
		g.notice("库存不足，可从背包上缴物资或选择另一项")
		return
	d.food+=effect[0]
	d.med+=effect[1]
	g.scrap=maxi(0,g.scrap+effect[2])
	d.pop+=effect[3]
	d.spirit=clampi(d.spirit+effect[4],0,100)
	g.rescued=d.pop
	d.journal.push_front([d.day,r[1],r[2],r[3],r[4+n*2]])
	if d.journal.size()>80:d.journal.pop_back()
	if d.task<100:d.event+=1
	d.task=-1
	log_index=0
	g.sound("rank",-6)
	g.notice("决议已执行   ·   "+r[4+n*2])
	g.save()

func region_name():
	return S.REGIONS[mini(d.region,5)]+("  %02d"%(d.region-4) if d.region>=5 else "")

func progress():return int(d.front[0]+d.front[1]+d.front[2]+d.front[3])
func beds():return 42+d.levels[3]*18
func teams():return mini(60,int(d.pop/5))
func idle():return teams()-d.jobs[0]-d.jobs[1]-d.jobs[2]-d.jobs[3]
func rate():return 2+mini(12,d.jobs[3])
func gear(i):return d.gear[i] if enabled else 0
func armor():return d.levels[5]*180 if enabled else 0
func wear():return d.wear[g.weapon] if enabled else 100.0
func bonus():return 1.0+.09*gear(0)+.025*mini(8,d.veterans) if enabled else 1.0
func season():return int((d.day-1)/18)%4

func building_cost(i):
	return 64+d.levels[i]*52+([0,10,30,0,50,55][i])
func income():
	var f=2+3*d.jobs[0]+5*d.levels[0]+int(progress()/5)
	var med=d.jobs[1]+2*d.levels[1]
	var parts=5+6*d.jobs[2]+13*d.levels[2]+int(progress()/3)
	if season()==3:f=roundi(f*.72)
	if d.spirit<35:parts=roundi(parts*.66)
	return [f-ceili(d.pop/5.0),med-ceili(d.pop/40.0),parts]

func expect():
	var first=d.pressure.find(d.pressure.max())
	var order=[0,1,2,3]
	order.sort_custom(func(a,b):return d.pressure[a]>d.pressure[b])
	return order.slice(0,mini(4,1+int(d.victories/2)))

func refresh():
	if not g.fighting and not field.active:g.swarm.fronts=expect()
	g.rescued=d.pop

func start_build(i):
	if d.order>=0:
		g.notice("施工队忙碌，待当前工程完工后再排产")
		return
	if d.levels[i]>=8:
		g.notice("已达最高等级")
		return
	if not g.spend(building_cost(i)):return
	d.order=i
	d.work=6+3*d.levels[i]
	d.cost=d.work
	g.sound("place")
	g.notice("已开工   "+BUILD[i]+"    预计 %d 天"%ceili(float(d.work)/rate()))
	g.save()

func upgrade(i):
	var level=d.gear[i]
	if level>=8 or level>=d.levels[2]+2:
		g.notice("需要先扩建机械工厂" if level<8 else "已达最高等级")
		return
	if not g.spend(45+level*36):return
	d.gear[i]+=1
	g.sound("metal")
	g.notice(GEAR[i]+"   已升级至 "+str(level+1))
	g.save()

func day(reason):
	var net=income()
	var issues=[]
	d.day+=1
	d.food+=net[0]
	d.med+=net[1]
	g.scrap+=net[2]
	if d.order>=0:
		d.work-=rate()
		if d.work<=0:
			var b=d.order
			d.levels[b]+=1
			if b==5:
				for i in 4:
					if g.gate_hp[i]>0:g.gate_hp[i]+=180
			d.order=-1
			issues.append(BUILD[b]+"完工")
			rebuild()
	if d.food<0 or d.med<0:
		d.spirit-=9
		var lost=mini(d.pop-10,maxi(1,int((-min(0,d.food)-min(0,d.med))/4)))
		d.pop-=lost
		d.losses+=lost
		issues.append("短缺，%d 人离城"%lost)
	elif d.pop>beds():
		d.spirit-=4
		issues.append("床位不够")
	else:d.spirit+=2
	d.food=clampi(d.food,0,9999)
	d.med=clampi(d.med,0,9999)
	if d.spirit<=0:
		var loss=mini(d.pop-10,4)
		d.pop-=loss
		d.losses+=loss
		d.spirit=23
		issues.append("居民出走")
	d.spirit=mini(100,d.spirit)
	while idle()<0:d.jobs[d.jobs.find(d.jobs.max())]-=1
	if d.injury>0:d.injury-=1
	if d.food>=2:
		d.food-=2
		d.hunger=minf(100,d.hunger+38)
	d.thirst=86.0
	if d.med>0 and (d.bleed or g.health<g.maxhp()):
		d.med-=1
		d.bleed=false
		g.health=minf(g.maxhp(),g.health+32+5*d.levels[1])
	for i in 4:
		d.pressure[i]=clampi(d.pressure[i]+randi_range(4,10)-min(4,d.levels[4]),0,100)
		if d.pressure[i]>=100 and d.front[i]>0 and progress()<36:
			d.front[i]-=1
			d.partial[i]=0
			d.pressure[i]=47
			issues.append(g.N[i]+"外线失守")
	d.boxed.clear()
	for c in g.crates:c.node.visible=true
	for j in 4:g.ammo[j]+=[22,5,8,19][j]+d.levels[2]*2
	report=reason+"     零件 +%d"%(net[2])
	if issues:report+="    "+" / ".join(issues)
	d.history.push_front("D%03d   "%d.day+report)
	if d.history.size()>24:d.history.pop_back()
	broadcast()
	refresh()
	tab=0
	log_index=-1
	g.menu("war")
	g.save()

func rest():
	if d.day>=d.next:
		g.notice("尸群已集结，先返回前线防守")
		return
	day("轮休与生产")

func defense_win():
	var gain=4 if g.gate_hp.min()>0 else 1
	d.pop+=gain
	d.victories+=1
	d.next=d.day+4
	g.wave+=1
	g.scrap+=66+g.rescued/3
	g.grenades+=2
	g.kits+=1
	g.ammo[0]+=95
	g.ammo[1]+=21
	g.ammo[2]+=31
	g.ammo[3]+=74
	for f in g.swarm.fronts:d.pressure[f]=maxi(5,d.pressure[f]-39)
	for i in 4:
		g.gate_hp[i]=minf(g.maxgate(),g.gate_hp[i]+160)
		g.update_gate(i)
	g.points(120)
	g.sound("rank")
	g.swarm.patrol()
	day("守城成功，接回 %d 人"%gain)

func site(i):
	return S.SITES[i][mini(8,d.front[i])]
func objective(i):return posmod(i+d.front[i]+d.region,4)
func danger(i):return mini(82,10+3*d.front[i]+int(d.pressure[i]/9)+mini(25,d.region*3))
func sortie(i):
	if d.day>=d.next:
		g.notice("守住本轮攻势后才能再出城")
		return
	if d.front[i]>=9:
		g.notice("本线九个地段已经收复")
		return
	if d.thirst<15 or d.hunger<15:
		g.notice("按 I 吃喝补充体力，或休整一天")
		return
	g.save()
	field.launch(i)

func next_region():
	if progress()<36:return
	if d.event<15:
		d.task=d.event
		tab=0
		return
	d.veterans+=1
	d.region+=1
	d.front=[0,0,0,0]
	d.pressure=[14,28,16,21]
	d.partial=[0,0,0,0]
	d.next=d.day+4
	g.scrap+=360
	d.food+=100
	d.med+=22
	day("远征队抵达"+region_name())

func rebuild():
	if is_instance_valid(structures):structures.queue_free()
	structures=Node3D.new()
	g.add_child(structures)
	var k=preload("res://scripts/kit.gd").new(structures)
	for i in 6:
		var count=d.levels[i]
		if count==0:continue
		var p=[Vector3(-60,0,-34),Vector3(20,0,34),Vector3(60,0,-34),Vector3(-20,0,34),Vector3(20,0,-34),Vector3(-60,0,34)][i]
		k.at(p)
		for a in mini(4,count):
			var x=a*2-3
			if i in [2,4]:k.model("portable_generator",Vector3(x,0,0),0,Vector3.ONE*1.48,60)
			elif i==0:k.model("shrub_02",Vector3(x,0,0),0,Vector3.ONE*.5,60)
			else:k.model("concrete_road_barrier",Vector3(x,0,0),0,Vector3.ONE,65)
		k.b(Vector3(0,2.23,0),Vector3(6,.89,.14),"203634")
		k.label3(BUILD[i]+"     L%02d"%count,Vector3(0,2.22,.09),.49)
		k.label3(BUILD[i]+"     L%02d"%count,Vector3(0,2.22,-.09),.49,"ffe6b4",PI)
		for s in [-1,1]:k.b(Vector3(2.92*s,1,0),Vector3(.1,2,.13),"494a47","steel")
	k.flush()


func open(index):
	if not enabled or field.active:return
	if g.fighting:
		g.notice("战斗中暂缓调度，先守住前线")
		return
	tab=index
	g.menu("war")

func districts_clear():
	g.districts.salvos.clear()
	for q in g.grenade_pending:q.node.queue_free()
	g.grenade_pending.clear()
	packs.close()

func action(cmd):
	var s=cmd.split("_")
	var a=s[1]
	var n=int(s[2]) if s.size()>2 else 0
	match a:
		"tab":open(n)
		"pick":selected=n
		"vote":decide(n)
		"prev":log_index=clampi(log_index+1,0,maxi(0,d.journal.size()-1))
		"newer":log_index=maxi(0,log_index-1)
		"assign":
			if idle()>0:d.jobs[n]+=1
			else:g.notice("没有空闲小队，先从其他岗位调出一队")
		"remove":d.jobs[n]=maxi(0,d.jobs[n]-1)
		"build":start_build(n)
		"gear":upgrade(n)
		"advance":next_region()
		"out":sortie(selected)
		"withdraw":field.finish(field.complete())
		"rest":rest()
		"hold":
			g.warp(expect()[0])
			g.menu("")
			g.start_wave()
		"community":
			g.sanctuary.home()
			g.menu("")
		"wall":
			g.sanctuary.tower()
			g.menu("")
		"item":packs.selected=n
		"take":packs.transfer(true)
		"unload":packs.transfer(true,true)
		"load":packs.transfer(false,true)
		"leave":packs.transfer(false)
		"give":packs.donate(n)
		"stow":packs.stow()
		"draw":
			if d.armory[n]>0 and packs.weight()<packs.limit()-.36:
				d.armory[n]-=1
				if n==0:g.kits+=1
				else:g.grenades+=1
			else:g.notice("仓库无存量或背包已满")
		"use":packs.begin(packs.selected)
		"inventory":
			if not field.active and g.player.position.distance_to(g.sanctuary.CENTER)<13:packs.open("store","社区物资库")
			else:packs.open()
		"equip":
			if wear()>=99.9:g.notice("当前武器状态良好")
			elif g.spend(42):
				d.wear[g.weapon]=100.0
				g.notice("已维修当前武器")
	if g.page in ["war","pack"]:g.save()
