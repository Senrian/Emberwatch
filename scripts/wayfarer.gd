extends RefCounted

# Each settlement has its own ledger. Stable site numbers and cabin numbers
# keep the player's renovations intact when the map gains new settlements.
const NAMES={1:"青鞍客舍",2:"金麦屋",3:"星历室",4:"白帆旅店",5:"守灯房",6:"南湾宿舍",7:"风梭旅舍",8:"鹿林茶室",9:"石泉阁",10:"杉木工坊",11:"雪线汤屋",13:"极光阁",17:"湖畔渔屋",18:"归雁栈",35:"北斗窗下",36:"赤松柴房",37:"蓝冰钓舍",38:"琥珀石阁",39:"云栈茶宿",40:"枫桥小院",41:"香草客舍",42:"白鲸水宿",43:"木哨阁",44:"汤泉院",45:"霜岭旅舍",46:"风马客舍",47:"蜂语居",48:"海棠里",49:"月湾小宿",50:"橘灯客栈"}
const JOBS={1:0,2:1,3:2,4:3,5:0,6:5,7:2,8:6,9:4,10:4,11:6,13:2,17:3,18:5,35:2,36:4,37:3,38:0,39:6,40:1,41:5,42:3,43:4,44:6,45:5,46:2,47:1,48:0,49:3,50:4}
const WORK=["保养手中武器","备好明早的干粮","接收远方的电报","炖一锅鲜鱼汤","从旧料中拆取零件","包扎并处理伤口","煮一壶热姜茶"]
const TOOL=["军械台","备餐台","听报机","渔灶","木工桌","诊疗桌","姜茶壶"]
const NOTE=["把扳机座里嵌的小石子挑出来，再上薄薄一层油。","出门再早点，也别空着肚子走。","夜班的报务员听到了新的呼号。","鲜鱼下锅，最后才放那一小撮粗盐。","旧木箱上钉的铜件还能再用一次。","别让伤口碰水，纱布就放在方桌上。","姜片要先拍裂，再用壶底那点余火慢慢焐。"]
const COSTS=[28,45,75]
const UPGRADES=["添炭炉与烧水壶","装发电机与台灯","架屋顶天线"]
const ADVANTAGES=["每次在这里休息，可补满饱腹和水分。","点亮客房，工作台一天能用两次。","可将这里设成落脚点，在舆图按 H 直接回来。"]
const REST=Vector3(2.45,.56,-1.53)
const CABINET=Vector3(-2.92,.59,1.67)
const BENCH=Vector3(2.252,1.112,1.415)
const HEARTH=Vector3(-2.604,.85,-1.25)
const DOOR=Vector3(0.,1.432,3.064)
var g
var w
var art
var rooms={}
var upgrades={}
var shifts={}
var lodged=-1
var prints={}
var visited=[]
var nearest=null
var inside=false
var cool=.0
var elapsed=.0
var text=""
var text_time=.0
var old=false
var hearth_sound=AudioStreamPlayer3D.new()

func _init(world):
	w=world
	g=w.g
	art=preload("res://scripts/lodge_furnish.gd").new(w)
	hearth_sound.stream=preload("res://assets/cedar/embers.ogg")
	hearth_sound.stream.loop=true
	hearth_sound.volume_db=-11.
	hearth_sound.unit_size=1.6
	hearth_sound.max_distance=10.
	w.root.add_child(hearth_sound)
	var counts={}
	for point in w.places.lodges:
		var site=point.site
		if not NAMES.has(site):continue
		var order=counts.get(site,0)
		counts[site]=order+1
		var uid=site*100+order
		var family=NAMES[site]+("" if order==0 else " · "+str(order+1))
		var kind=JOBS[site] if order==0 else (JOBS[site]+order*3)%7
		var room={"uid":uid,"site":site,"type":kind,"tr":point.tr,"title":family,"door":null,"lamp":null,"heater":null,"home":Vector3.ZERO,"slide":0.,"open":false,"props":{}}
		rooms[uid]=room
		var before=w.root.get_child_count()
		art.install(room)
		for i in range(before,w.root.get_child_count()):
			var item=w.root.get_child(i)
			if item is MultiMeshInstance3D:
				item.visibility_range_end=96.
				item.visibility_range_end_margin=10.
	print("LODGES ",rooms.size()," rooms in ",counts.size()," towns")

func state():
	return {"prints":prints.duplicate(),"works":upgrades.duplicate(),"shifts":shifts.duplicate(true),"home":lodged,"visited":visited.duplicate()}

func restore(data):
	stop()
	for id in prints:
		if rooms.has(id):art.hang(rooms[id])
	prints={}
	for id in data.get("prints",{}):
		if rooms.has(id):set_print(id,str(data.prints[id]))
	upgrades=data.get("works",{}).duplicate()
	shifts=data.get("shifts",{}).duplicate(true)
	visited=data.get("visited",[]).duplicate()
	lodged=data.get("home",-1)
	if not valid_home():lodged=-1
	for r in rooms.values():
		_rebuild(r)
		if g.player.position.distance_squared_to(r.tr.origin)<48.:
			var p=r.tr.affine_inverse()*g.player.position
			if absf(p.x)<1.4 and absf(p.z-3.)<1.6:
				r.open=true
				_leaf(r,1.)

func set_print(id,tag):
	if not rooms.has(id):return false
	if tag.is_empty():
		prints.erase(id)
		art.hang(rooms[id])
		return true
	if not tag.is_valid_filename() or not tag.begins_with("EW_") or tag.contains("."):return false
	var shot=w.photo.texture(tag,true)
	if not shot:return false
	art.hang(rooms[id],shot)
	prints[id]=tag
	return true

func stop():
	hearth_sound.stop()
	for r in rooms.values():
		r.open=false
		if r.slide>0.:_leaf(r,.0)
	nearest=null
	inside=false
	old=false
	text_time=.0
	cool=.0

func _leaf(r,slide):
	r.slide=slide
	r.door.transform=r.tr*Transform3D(Basis.IDENTITY,r.home+Vector3(1.576*smoothstep(.0,1.,slide),0.,0.))

func has(r,index):
	return bool(int(upgrades.get(r.uid,0))&(1<<index))

func valid_home():return rooms.has(lodged) and has(rooms[lodged],2)

func arrival():
	var r=rooms[lodged]
	return {"pos":r.tr*Vector3(.01,.284,.355),"yaw":r.tr.basis.get_euler().y-.62,"pitch":-.079}

func _rebuild(r):
	for j in 3:
		if has(r,j) and not r.props.has(j):r.props[j]=art.upgrade_mesh(r,j)
		if r.props.has(j):r.props[j].visible=has(r,j)

func step(dt):
	cool=maxf(.0,cool-dt)
	text_time=maxf(.0,text_time-dt)
	elapsed+=dt
	var p=g.player.position
	var limit=60.
	nearest=null
	inside=false
	for r in rooms.values():
		var dist=p.distance_squared_to(r.tr.origin)
		if dist>196. and r.slide<=0.:continue
		var local=r.tr.affine_inverse()*p
		var portal=absf(local.z-3.)<1.07 and absf(local.x)<1.49 and absf(local.y)<2.55
		var within=absf(local.x)<3.871 and local.z<2.99 and local.z> -3.04 and local.y>-.24 and local.y<4.01
		if r.open and (dist>93. or (within and local.z<.263)) and not portal:
			r.open=false
			if dist<130.:g.sound("metal",-18,.66,r.tr*DOOR)
		if not r.open and portal and r.slide>.05:r.open=true
		var opening=1. if r.open else 0.
		if r.slide!=opening:_leaf(r,move_toward(r.slide,opening,dt*2.39))
		if dist>196. or w.riding():continue
		r.lamp.light_energy=(2.84 if has(r,1) else 1.34)+w.land.night*.73
		r.heater.light_energy=(1.784 if has(r,0) else .72)*(.95+.071*sin(elapsed*4.351)+.032*cos(elapsed*11.1))
		if dist<limit and local.y<4.2:
			nearest=r
			limit=dist
			inside=within
	if inside:
		if not g.testing and not hearth_sound.playing:
			hearth_sound.position=nearest.tr*HEARTH
			hearth_sound.play()
		g.arms.visible=false
		g.ads=false
		g.burst=0
		if nearest.uid not in visited:
			visited.append(nearest.uid)
			g.points(16)
			_read(nearest.title+"    /    J 查看修缮清单")
	elif old and not w.riding() and not w.binoculars and not w.photo.active:g.arms.visible=true
	if old and not inside:hearth_sound.stop()
	old=inside

func _focus():
	if not nearest or w.riding():return ""
	var local=nearest.tr.affine_inverse()*g.player.position
	if absf(local.x)<1.44 and absf(local.z-3.05)<2.36:
		if not nearest.open and (not inside or (nearest.tr*DOOR-g.cam.global_position).normalized().dot(-g.cam.global_basis.z)>.53):return "door"
		if local.z>3.51 or local.z<2.14:
			var towards=nearest.tr*DOOR-g.cam.global_position
			if towards.normalized().dot(-g.cam.global_basis.z)>.66:return "door"
	if not inside:return ""
	var best=.433
	var which=""
	for pair in [["bed",REST],["work",BENCH],["fire",HEARTH],["box",CABINET],["print",art.FRAME]]:
		var delta=nearest.tr*pair[1]-g.cam.global_position
		if delta.length()>3.04:continue
		var score=delta.normalized().dot(-g.cam.global_basis.z)-.091*delta.length()
		if score>best:
			which=pair[0]
			best=score
	return which

func prompt():
	var target=_focus()
	match target:
		"door":return "E    "+("合上门" if nearest.open else "推开门")+"    /    "+nearest.title
		"bed":return "E    睡六小时    ·    J 修缮客房"
		"box":return "E    打开社区共用储物箱" if g.camp.enabled else "J    修缮客房"
		"work":return "E    "+WORK[nearest.type]+"    ·    今天还能用 %d 次"%remaining(nearest)
		"print":return "E    更换这间客房的照片    ·    V 挂上选中的相片"
		"fire":return "E    在炉边暖暖手    ·    J 修缮客房"
	return "J    "+nearest.title+"   /   修缮客房，登记落脚点" if inside else ""

func _read(value):
	text=value
	text_time=4.61

func _ledger(r):
	var key=r.uid
	if not shifts.has(key) or shifts[key][0]!=w.night_count:shifts[key]=[w.night_count,0]
	return shifts[key]

func remaining(r):return maxi(0,(2 if has(r,1) else 1)-_ledger(r)[1])

func interact():
	var focus=_focus()
	if focus=="":return false
	if cool>0.:return true
	cool=.37
	var r=nearest
	match focus:
		"print":w.photo.from_home(r.uid)
		"door":
			r.open=not r.open
			g.sound("metal",-14,.761,r.tr*DOOR)
		"bed":
			if w.rest_cd>0:
				g.notice("还需 %d 秒才能再次休息"%ceili(w.rest_cd))
				return true
			w.rest()
			if w.rest_cd>0 and has(r,0) and g.camp.enabled:
				g.camp.d.hunger=100.
				g.camp.d.thirst=100.
				_read("水壶已经烧开。炉边温着一份热饭。")
				g.save()
		"work":work(r)
		"box":
			if g.camp.enabled:g.camp.packs.open("store","共用储物箱")
			else:plans()
		"fire":
			g.stamina=100.
			w.cold=.0
			g.sound("ping",-12,.83)
			_read("炉火正旺。床在里间，门边的木箱能存放物资。")
	return true

func work(r):
	if remaining(r)==0:
		_read("今天的材料用完了。明天再来，或在 J 修缮台安装发电机。")
		return
	var result=""
	var camp=g.camp
	match r.type:
		0:
			if camp.enabled and camp.wear()<99.:
				camp.d.wear[g.weapon]=minf(100.,camp.wear()+37.)
				result=g.GUNS[g.weapon]+"   保养完成"
			else:
				g.ammo[0]+=16
				result="步枪弹 +16"
		1:
			if camp.enabled:
				camp.d.food+=4
				result="社区口粮 +4"
			else:
				g.kits+=1
				result="医疗包 +1"
		2:
			var near=-1
			var closest=INF
			for i in range(1,w.NAMES.size()):
				if i in w.found:continue
				var dist=w.point(i).distance_to(r.tr.origin)
				if dist<closest:
					closest=dist
					near=i
			if near>=0:
				w.selected=near
				w.mail.guide=-1
				result="已标记 "+w.NAMES[near]+"   ·   "+str(roundi(closest))+" m"
			else:
				g.scrap+=18
				result="全境已勘测    ·    零件 +18"
		3:
			if w.fish.creel<=0:
				_read("空锅。去栈桥按 Y 试试运气，带鲜鱼回来再开火。")
				return
			var meals=w.fish.cook()
			if camp.enabled:
				camp.d.food+=1
				camp.d.hunger=minf(100.,camp.d.hunger+42.)
			g.health=minf(g.maxhp(),g.health+26.)
			result="炖鱼 "+str(meals)+" 份    ·    恢复生命"
		4:
			g.scrap+=18
			result="零件 +18"
		5:
			if camp.enabled and (camp.d.bleed or camp.d.injury>0):
				camp.d.bleed=false
				camp.d.injury=maxi(0,camp.d.injury-1)
				result="已包扎    ·    伤病减少一天"
			else:
				g.kits+=1
				result="医疗包 +1"
			g.health=minf(g.health+36.,g.maxhp())
		6:
			w.cold=.0
			w.hearth.trades.heat=maxf(265.,w.hearth.trades.heat)
			if camp.enabled:camp.d.thirst=100.
			result="姜茶暖身   ·   四分钟内抵御严寒"
	var book=_ledger(r)
	book[1]+=1
	g.sound("ping",-8,.89)
	g.points(16)
	_read(NOTE[r.type]+"    "+result)
	g.save()

func plans():
	if not inside:return false
	g.menu("lodging")
	return true

func key(code):
	if code in [KEY_ESCAPE,KEY_J,KEY_E]:g.menu("")
	elif code in [KEY_1,KEY_2,KEY_3]:renovate(code-KEY_1)
	elif code==KEY_H and valid_home():
		w.travel(-4)

func renovate(index):
	if not inside or index<0 or index>2:return
	var r=nearest
	if has(r,index):
		if index==2:
			lodged=r.uid
			g.sound("ping")
			g.save()
		return
	if not g.spend(COSTS[index]):return
	upgrades[r.uid]=int(upgrades.get(r.uid,.0))|(1<<index)
	if index==2:lodged=r.uid
	_rebuild(r)
	g.sound("place")
	g.points(33)
	g.save()

func action(s):
	if s.begins_with("inn_fix") and g.page=="lodging":renovate(int(s[-1]))

func draw(u):
	if not inside or text_time<=.0 or w.riding():return
	u.box(334,621,932,52,Color("07151de8"))
	u.txt(text,800,654,19,u.GREEN,u.cn,1)

func panel(u):
	var r=nearest
	if not r:return
	u.box(262,114,1076,675,Color("08181bf7"))
	u.box(262,114,1076,4,u.AMBER)
	u.txt(r.title,315,189,37,u.WHITE)
	u.txt("修 缮 清 单    /    "+TOOL[r.type]+"     ·     零件  "+("∞" if g.cheats[2] else str(g.scrap)),318,229,19,u.AMBER)
	u.btn("resume","返回",1128,147,151,54,false,"J")
	for j in 3:
		var y=271+131*j
		var made=has(r,j)
		var on=j==2 and made and lodged!=r.uid
		u.box(316,y,967,116,u.MUTED)
		u.txt(UPGRADES[j],340,y+44,23,u.GREEN if made else u.WHITE)
		u.txt(ADVANTAGES[j],340,y+83,18,u.ASH)
		var label="改为落脚点" if on else ("已建好" if made else "修建   %d 零件"%COSTS[j])
		u.btn("inn_fix"+str(j),label,1026,y+29,232,58,on or (not made and (g.scrap>=COSTS[j] or g.cheats[2])),str(j+1),18)
	u.txt("落脚点    ·    "+(rooms[lodged].title+"    /    M 后按 H 直接返回" if valid_home() else "任意一间客房架起天线后可登记"),316,704,19,u.GREEN)
	u.txt("已到访   %d / %d 间    ·    设施与落脚点保存在本机当前进度中。"%[visited.size(),rooms.size()],316,749,17,u.ASH)
