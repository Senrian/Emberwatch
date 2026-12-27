extends RefCounted
# The seal on the parcel is reusable until a hand-off. Only distance
# travelled on the motorcycle counts towards a courier contract.
const Actor=preload("res://scripts/neighbors_actor.gd")
const LIST={
	0:[8,"佟婶","olivia",0,"桂花蜜","小船停了，白帆商埠的茶摊只剩最后一罐蜜。","先喝碗菌菇汤吧。过海桥时风大，别一直贴着栏杆。"],
	8:[15,"季舟","marcus",2,"手绘海图","渡口那条小船要换航线。麻烦把海图亲手交给阿穗。","鱼汤熬了一下午。尝尝，里面放了新晒的橘皮。"],
	15:[0,"阿穗","arjun",1,"春茶","佟婶总说泡不出桃源的味道。今年给她带一包头采。","桃花飘到院里了。喝杯春茶，等晾茶的风停下来。"]
}
const COUNTER=Vector3(3.12,.052,-8.77)
var hosts={}
var today={}
var done={}
var sender=-1
var ride=.0
var required=.0
var far=Vector3.INF
var order_day=-1
var route_time=.0
var best={}
var contract=0

func state():
	return {"sender":sender,"ride":ride,"length":required,"start_day":order_day,"time":route_time,
		"served":today.duplicate(),"paid":done.duplicate(),"best":best.duplicate(),"count":contract}

func restore(record):
	hosts_idle()
	sender=int(record.get("sender",-1))
	if not LIST.has(sender):sender=-1
	ride=maxf(0.,record.get("ride",0.))
	required=maxf(.0,record.get("length",.0))
	order_day=int(record.get("start_day",-1))
	route_time=maxf(.0,record.get("time",.0))
	today=record.get("served",{}).duplicate()
	done=record.get("paid",{}).duplicate()
	best=record.get("best",{}).duplicate()
	contract=int(record.get("count",0))
	far=Vector3.INF

func hosts_idle():
	for h in hosts.values():h.finish()

func build(road,i,node):
	if not LIST.has(i):return
	var row=LIST[i]
	var actor=Actor.new(node,row[2],row[3],COUNTER,.0)
	actor.body.collision_layer=1
	actor.finish()
	hosts[i]=actor
	road.label(node,row[1]+"   ·   岛邮",COUNTER+Vector3.UP*2.11,.003).visibility_range_end=11.
	road.label(node,["晚 星 客 栈","帆 影 茶 社","桃 源 茶 庄"][[0,8,15].find(i)],Vector3(0,3.9,-.073),.0069)
	for s in [-1,1]:
		for j in 2:
			var lamp=OmniLight3D.new()
			lamp.position=Vector3(s*(5.1 if j==0 else 3.3),2.78,-3.95 if j==0 else -8.06)
			lamp.omni_range=8.2
			lamp.light_color=Color("ffcd95")
			lamp.light_energy=3.34 if j==0 else 4.
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=41.
			lamp.distance_fade_length=21.
			node.add_child(lamp)
		var sign=road.label(node,"岛 邮    ·    补 给",Vector3(s*3.09,2.38,1.999),.0046)
		sign.visibility_range_end=47.
	road.label(node,"驿站柜台   ↑",Vector3(0,1.85,35.21),.0047).rotation.y=PI

func target():return LIST[sender][0] if sender>=0 else -1

func step(road,d):
	var w=road.w
	var g=road.g
	var p=g.player.position
	if sender>=0:
		route_time+=d
		if w.bike.active:
			var inc=p.distance_to(far) if far.is_finite() else 0.
			if inc<=2.4+d*80.:ride+=inc
			far=p
		else:far=Vector3.INF
	if not hosts.has(road.nearest) or road.distance>96.:return
	var host=hosts[road.nearest]
	var delta=g.cam.global_position-host.node.global_position
	if delta.length_squared()>324.:return
	host.attentive=delta.length()<5.6
	# The inn has its own local heading. Translate the viewing vector
	# before using an actor that normally stands on world-aligned ground.
	var view=host.node.global_position+host.node.get_parent().global_basis.inverse()*delta
	host.look(view,d)
	host.step(d,road.clock,w.land.night,delta.length()<8.)

func place(road):
	if not hosts.has(road.nearest):return -1
	var talker=hosts[road.nearest]
	var p=road.g.player.position
	if p.distance_to(talker.node.global_position)>3.58:return -1
	if talker.node.get_parent().to_local(p).z< -11.2:return -1
	return road.nearest

func mark(road):
	var map=road.w.east.atlas.world
	var id=301+target()
	if map.target_id()!=id:
		map.select(id)
		map.track()

func use(road,code):
	if code not in [KEY_E,KEY_G]:return false
	var i=place(road)
	if i<0:return false
	var w=road.w
	var g=road.g
	var row=LIST[i]
	var day=w.night_count
	var msg=""
	var mood="wave"
	if target()==i and code==KEY_E:
		if ride<required:
			msg="这封岛邮得走陆路。再骑 %.2f 公里，封签就会亮起。"%((required-ride)*.001)
			mood="think"
		else:
			var pay=roundi(54.+required*.014)
			g.scrap+=pay
			g.points(95)
			contract+=1
			var minutes=floori(route_time/60.)
			var seconds=floori(fmod(route_time,60.))
			msg="收到"+LIST[sender][4]+"了。辛苦啦！    %02d:%02d    零件 +%d"%[minutes,seconds,pay]
			if route_time<best.get(sender,INF):
				best[sender]=route_time
				msg+="    ·    新纪录"
			done[sender]=day
			if done.size()==3 and not done.has(-1):
				done[-1]=day
				g.skill_pts+=2
				msg+="    ·    三线通邮，技能点 +2"
			sender=-1
			g.sound("ping",-7.,1.31)
	elif code==KEY_E:
		if today.get(i,-1)!=day:
			today[i]=day
			g.health=minf(g.health+36.,g.maxhp())
			g.stamina=100.
			msg=row[6]+"    ·    体力已满"
			w.alpine.sound("pour",-11.,.92,null)
		elif sender>=0:msg="你带着"+LIST[sender][4]+"，收件人在"+road.Stops.LIST[target()][0]+"。"
		elif done.get(i,-1)==day:msg="今天的邮袋已经空了。明天再来吧。"
		else:msg=row[5]
	elif sender>=0:
		mark(road)
		msg="已经标出"+road.Stops.LIST[target()][0]+"。回到路上，骑车按 H 就能沿线走。"
	elif done.get(i,-1)==day:msg="这趟已经交付了，明天再来吧。"
	else:
		sender=i
		route_time=.0
		ride=.0
		order_day=day
		far=Vector3.INF
		road.navigation.plan(road.Stops.point(i),301+target())
		required=maxf(600.,road.navigation.length*.76)
		mark(road)
		msg=row[5]+"    ·    路线已标记"
		g.sound("load",-6.,.9)
	w.academy.talk(hosts[i],row[1],msg,mood)
	g.save()
	return true

func tag(road):
	if sender<0:return ""
	return "岛邮   /   "+LIST[sender][4]+" → "+road.Stops.LIST[target()][0]+"   ·   "+("可交付" if ride>=required else "还需骑行 %.2f km"%((required-ride)*.001))

func hud(road,u):
	if sender<0:return
	u.box(539,112,522,38,Color("081b22de"))
	u.txt(tag(road),800,137,17,u.AMBER,u.cn,1)
	u.box(539,149,522.*clampf(ride/maxf(1.,required),.0,1.),3,Color("79e3bf"))

func tip(road):
	var i=road.nearest
	if not hosts.has(i):return ""
	if place(road)>=0:
		if target()==i:return "E    递交岛邮"
		if sender>=0:return "E 用餐交谈    G 重新标记"
		if done.get(i,-1)==road.w.night_count:return "E    与"+LIST[i][1]+"交谈"
		return "E 用餐交谈    G 接岛邮"
	var d=road.g.player.position.distance_to(hosts[i].node.global_position)
	if d<40.:return LIST[i][1]+"   ·   邮驿柜台    %d m"%ceili(d)
	return ""
