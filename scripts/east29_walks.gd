extends RefCounted
# The atlas has two entrances to each district. A second arrival must keep
# its deck elevation even when the ground below it is offshore or a ravine.
const Sites=preload("res://scripts/east29_sites.gd")
const SPOTS={
	201:["金桂苑南街",6736.,1141.,99.,.036,"梧桐遮住了半截街。门口的灯一亮，晚班公交也该来了。"],
	202:["清早的鱼档",6647.,1488.,107.,-.096,"冰化了一层，泡沫箱下的水顺着地砖缝流走。"],
	203:["树影球场",7075.,1132.,-35.,.066,"上课铃响过，风还在吹动篮网。"],
	204:["东岸桥头",7670.,1424.,-117.,.032,"等一轮红绿灯，看白色桥塔从树梢里升起来。"],
	205:["五十二层",0.,0.,122.,-.197,"车走到这么高的地方，只剩一粒米大。"],
	206:["莲池小路",6836.,1871.,94.,-.078,"医院后面还有一条近路，绕过荷塘就能回到大街。"],
	208:["柳溪双桥",4998.,1232.,-31.,-.054,"隔水的院门开着。走过这座桥，另一头还有一座。"],
	210:["芦花栈桥",5486.,2129.,-165.,-.07,"水鸟藏在荷叶下，等风来时水上一圈圈发亮。"],
	211:["南湖水杉",6926.,322.,152.,-.034,"山色和水杉都倒在水里。等一阵，看看白鹭停在哪片叶子上。"],
	213:["金柑园",8532.,216.,-104.,-.022,"剥开一颗橘子，指尖一整天都有果皮的香气。"],
	214:["机修车间",8785.,1419.,-36.,.058,"换班铃响过，叉车把最后一摞纸箱送进厂房。"],
	215:["海鸿号泊位",8874.,2462.,9.,.065,"站在系缆桩后面，能听到浪拍在船侧的闷响。"],
	217:["南桥公路",2127.,4660.,-9.,.044,"风从桥洞穿过，骑过长桥就是另一片天地。"],
	218:["骑楼檐下",2744.,5103.,-95.,.034,"阵雨过后的骑楼最热闹。檐下的人把茶桌搬了回来。"],
	219:["渔火半山",3589.,5463.,-154.,-.134,"从山坡看下去，木栈桥像一根绣针，一头扎进了海里。"],
	221:["椰影白沙",6922.,4734.,-21.,-.05,"沿着椰影往下走，海风吹得木板响。"],
	222:["珊洲潮口",8370.,5160.,142.,-.059,"潮退后，水道露出一截白沙。"],
	224:["锦江宿舍",10035,1505,55,0.068,"晚饭时分，隔着几排梧桐也能听见篮球场的哨声。"],
	225:["桑塘雨霁",11314,1526,-65,-0.057,"桑园下的水把屋檐倒映出来。风一吹，几朵荷花也在水里摇。"],
	226:["青花映月",12507,1489,169,0.08,"银白的外墙弯了一道弧，天边一缕青色落在釉面上。"],
	227:["松林哨卡",10099,52,111,0.076,"山路上刚下了一阵小雨，原木上沾着一点锯末。"],
	228:["观星小径",11640,-234,-140,0.118,"穹顶留出一道缝。照明灯熄灭的那一刻，眼睛慢慢适应了夜色。"],
	229:["汤泉竹径",12809,759,127,0.041,"风从山口过去，竹叶的影子在温泉上晃个不停。"],
	230:["窑口红砖",13542,3044,64,0.079,"烟囱边上那几块砖已经被烧成紫红色。师傅说，这里的火有自己的脾气。"],
	231:["潮汐防波堤",12442,5228,154,-0.052,"潮位涨到阶梯脚下，系缆绳一起一落，压出一圈浅浅的水纹。"],
	232:["蚝排落照",11122,4857,168,-0.134,"最亮的那道夕照，刚好穿过深色的浮球和海面间的缝隙。"],
	233:["山口林径",11912,-2124,-68,-.075,"铁桥把两个山口连在了一起。车走远了，林子里的鸟又开始叫了。"],
	234:["白帆湖滩",10007,-1957,-152,-.046,"风在湖面拉出一道长长的银线，远山沿着石滩倒进水里。"],
	235:["北坡花甸",8293,-2036,-47,.038,"花开到牧场的尽头，栅栏之间漏进一片细碎的雪山。"],
	236:["溪流弯道",6788,-3149,73,-.051,"山风吹过河谷时，连溪水里的一小块白云也跟着跑。"],
	237:["雪岭林边",5366,-2291,24,.073,"云压得很低。林子深处还能看见落在石头缝里的雪。"],
	238:["山谷薄暮",11281,-3184,-55,-.045,"钟响过一阵，山谷里又传回来一声，比刚才低得多。"],
	239:["海崖坡顶",13524,-2336,-101,-.32,"海风一直吹到坡顶。叶片翻过去时，整片葡园都闪着银光。"],
	240:["西关瞭望台",4469,-2298,94,-.021,"太阳移过松树梢，山口的两道索塔在路尽头慢慢亮起来。"],
	241:["等船的人",-2929,4814,-4,-.076,"候船棚下的长椅被海风吹得发白，岸边还能听见缆绳摩擦的声音。"],
	242:["海蚀洞口",-3648,6080,-92,-.019,"外面有一盏坏了的岸灯。朝洞里走，沿着系在浮标上的绳子，能找到守灯人留下的东西。"],
	243:["双海山巅",-2104,4544,-33,-.11,"酒村后面的山风很大。眼前是两片不同颜色的海，还有一条小船的尾迹。"],
	244:["水磨河湾",-1543,5158,66,-.21,"水从桥下绕过河滩，载了面粉的车子拖着长长的影子往村里去了。"],
	245:["暖流晨光",-600,6134,-85,-.045,"第一束光爬上桅杆时，渡口的小窗也开了。"]
}
const JOURNAL={
	207:"雨刚歇，茶树一层深绿一层浅绿。远处的瓦面上有一点太阳。",
	209:"白鹭从稻田里惊起，城里第一排玻璃窗正在反光。",
	212:"炉火在帐边慢慢熄灭。天色暗下来，水面先接住了星光。",
	216:"转动的叶片把光切成一段一段。等它指向海平线，按下快门。",
	220:"两股潮水从石拱下挤过。浪退时，岩壁还在淌水。",
	223:"桥面把两岸缝在一起。站在高处，总能等到一盏返程的灯。"
}
var e
var w
var g
var locations={}
const MILESTONES=[6,13,23,32,39,45]
var stamped={}
var dates={}
var closest=-1
var goal=-1
var gap=INF
var armed=-1
var countdown=.0
var message=""
var duration=.0
var pace=.0

func _init(host):
	e=host
	w=e.w
	g=e.g
	for id in SPOTS:
		var row=SPOTS[id]
		var pos=Vector3(row[1],.0,row[2])
		pos.y=w.height(pos.x,pos.z)
		if id==215:pos.y=2.543
		if id==205:
			var tower=e.activities.civic.tower
			pos=tower.tr*tower.spec.terrace+Vector3(-8.28,.0,6.64)
		locations[id]={"at":pos,"name":row[0],"face":deg_to_rad(row[3]),"pitch":row[4],"use":"写明信片","line":row[5]}
	for id in e.canopy.views.sites:
		var spot=e.canopy.views.sites[id].duplicate()
		spot.pitch=clampf((spot.focus-spot.at-Vector3.UP*1.59).normalized().y,-.29,.14)
		spot.line=JOURNAL[id]
		locations[id]=spot
		var tr=Transform3D(Basis(Vector3.UP,spot.face+PI),spot.seat)
		e.activities.bench(tr,id)
	for id in locations:w.hamlets.shelter(w.xy(locations[id].at),22.)

func state():
	var records=[]
	for id in dates:records.append([id]+dates[id])
	return {"stamps":stamped.keys(),"goal":goal,"records":records}

func restore(data):
	stop()
	stamped.clear()
	dates.clear()
	goal=-1
	if not data is Dictionary:return
	var list=data.get("stamps")
	if list is Array:
		for j in list:
			if locations.has(int(j)):stamped[int(j)]=true
	if locations.has(int(data.get("goal",-1))):goal=int(data.goal)
	if data.get("records") is Array:
		for row in data.records:
			if not row is Array or row.size()!=4 or not stamped.has(int(row[0])):continue
			dates[int(row[0])]=[maxi(1,int(row[1])),clampi(int(row[2]),0,1439),str(row[3]).left(16)]

func stop():
	cancel()
	duration=.0
	pace=.0
	closest=-1
	gap=INF

func cancel():
	armed=-1
	countdown=.0

func arrive(id):
	var row=locations[id]
	g.player.position=row.at+Vector3.UP*.087
	g.yaw=row.face
	g.pitch=row.pitch
	if goal==id:goal=-1
	measure()
	g.notice(row.name+"    /    E   "+row.use+"     ·     T   相机     ·     M   返回社区",5.7)

func measure():
	closest=-1
	gap=15.
	for id in locations:
		var d=g.player.position.distance_to(locations[id].at)
		if d<gap:
			gap=d
			closest=id

func available():
	return closest!=-1 and gap<=3.72 and e.activities.options() and g.hurt<=0. and g.reload_time<=0. and e.activities.sit.is_empty() and e.activities.work.is_empty() and not e.activities.civic.sports.active

func prompt():
	if not available():return ""
	var site=locations[closest]
	if armed>=0:return "停留片刻   ·   走动取消"
	var mark="再看一眼" if stamped.has(closest) else site.use
	if closest==212 and stamped.has(closest):mark="扎营休息两小时"
	if closest==209:mark="观鸟    /    举起望远镜"
	if closest==216:mark="摄影    /    取景"
	if closest==223:mark="看桥    /    举起望远镜"
	return "E   "+mark+"     ·     "+site.name

func interact():
	measure()
	if not available():return false
	if armed>=0:return true
	var spot=locations[closest]
	armed=closest
	countdown=1.58
	g.yaw=spot.face
	g.pitch=spot.pitch
	g.player.velocity=Vector3.ZERO
	g.update_cam()
	g.sound("place",-13.,.81)
	return true

func step(dt):
	duration=maxf(.0,duration-dt)
	pace-=dt
	if pace<=.0 or armed>=0:
		measure()
		pace=.14
		if goal==closest and gap<4.:goal=-1
	if armed<0:return
	if not available() or armed!=closest or g.run>.16 or g.shot_time>0.:
		cancel()
		return
	countdown-=dt
	if countdown<=.0:complete()

func complete():
	var id=armed
	var spot=locations[id]
	cancel()
	var first=not stamped.has(id)
	if first:
		stamped[id]=true
		dates[id]=[w.night_count,clampi(floori(w.hour*60.),0,1439),w.weather.description(g.player.position,w.weather.now())]
		g.points(36)
		if stamped.size() in MILESTONES:
			g.skill_pts+=1
			g.warning("旅行纪念章    /    %d 处    +1 技能点"%stamped.size())
		g.sound("ping",-8.,1.26)
	if id==212 and not first:
		w.weather.rest(2.)
		w.advance(2.)
		g.health=minf(g.maxhp(),g.health+18.)
		g.stamina=100.
	if id in [209,223]:
		w.binoculars=true
		g.arms.visible=false
		g.burst=0
	elif id==216:w.photo.open()
	message=spot.line
	duration=7.2
	if first:g.notice("盖章    /    "+spot.name+"     ·     %d / %d    +36 XP    ·    M 再按 K 翻阅邮册"%[stamped.size(),locations.size()],3.)
	g.save()

func guide(u,player,heading):
	if not locations.has(goal):return false
	var spot=locations[goal]
	var travel=spot.at-player
	var angle=wrapf(rad_to_deg(atan2(travel.x,-travel.z))-heading,-180.,180.)
	var x=800.+clampf(angle,-50.,50.)*4.7
	u.draw_circle(Vector2(x,65.),5.,u.GREEN)
	var label=("‹   " if angle< -50. else "")+spot.name+"  %d m"%ceili(travel.length())+("   ›" if angle>50. else "")
	u.txt(label,x,89,17,u.GREEN,u.cn,1,true)
	return true

func draw(u):
	if g.ads or w.photo.active or w.riding():return
	if armed>=0:u.bar(642,532,316,4,1.-countdown/1.58,u.GREEN)
	elif duration>0. and not w.binoculars:
		var length=u.cn.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+61.
		u.box(800.-length*.5,603,length,41,Color("0b2324e3"))
		u.txt(message,800,631,18,u.WHITE,u.cn,1)
