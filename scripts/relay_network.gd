extends RefCounted
# A relay is staffed even before the player restores its aerial. Each line:
# keeper, neighbour, business, local supply, parcel destination and greeting.
const Air=preload("res://scripts/airways.gd")
const Terrain=preload("res://scripts/landscape.gd")
const Pack=preload("res://scripts/pack.gd")
const LOCAL={
1:["沈烈","乔娜","马房鞍具铺",6,10,"栗色那匹认人。你轻点摸，它会一路跟回来。"],
2:["谷穗","廖叔","磨坊烤房",0,6,"头一炉烤焦了。这炉正好，边上还脆着。"],
3:["黎敏","吴工","短波电台",7,13,"昨晚听到了极光塔的回音。天一亮，杂音全没了。"],
4:["余师傅","小葵","湖港鱼市",1,17,"暮色一落，水下全是银光。先去栈桥抛一竿。"],
5:["苏桐","陈年","守灯班房",6,18,"每晚两次，给远海亮三短一长。有人看得懂。"],
6:["江茵","胡医生","旧镇门诊",4,11,"把袖子挽上去，让我瞧瞧有没有擦伤。"],
7:["季平","禾禾","海角帆具社",9,5,"潮水翻上来前，先把绳结重新打紧。"],
8:["鹿鸣","聂川","猎户茶亭",1,24,"去林子里别穿响底靴。小鹿耳朵比你眼睛灵。"],
9:["唐夏","阿申","石匠行会",8,16,"废墟里的蓝砖还管用。修外墙挑它最准。"],
10:["刘砚","艾黎","木材合作社",8,12,"今天最直的两根杉木，留给了长垣的东关。"],
11:["余枝","陆伯","雪线驮队",0,14,"走雪线别贪近。路牌下的红绳一直通到营地。"],
12:["王淮","桑吉","烽火后勤队",10,33,"北面交给我们。你要上墙，从两侧楼梯走。"],
13:["萤子","金师傅","极光测绘所",7,22,"把地图向北转一指。冰上的星星会骗你。"],
14:["闻雪","焦叔","裂谷救助站",4,20,"出了灯圈再往北就是裂谷。伤了就回来。"],
15:["夏泽","萧宁","守墓人营地",5,21,"把名字写下来吧。每年开春，都有人来寻亲。"],
16:["黎铎","温姐","海防修械所",10,7,"上面那排铜炮是老古董。真守夜还得靠哨机。"],
17:["孟秋","小雷","湖心渔家",0,4,"门口多备了把椅子，今晚留下看月亮吧。"],
18:["岑姐","林舟","候鸟环志站",3,23,"北归的鸟脚上有铜环。见到就替我记一笔。"],
20:["祁明","路遥","冰川科考营",6,9,"从冰缝里看过去，蓝光藏在第二层岩壁。"],
21:["邱岚","凌冬","泉水疗养所",1,15,"试过雪天的温泉吗？在这儿把手指泡热再走。"],
22:["时雨","傅南","观星小屋",7,3,"等眼睛习惯了黑暗，就能看清那条银河。"],
23:["白榆","桥生","河谷驿局",3,8,"邮袋就在桥头。信封都封好了，别让雨淋湿。"],
24:["梁叔","阿芷","护林员值房",0,2,"西窗能看到整条河。你上楼看看，我替你守门。"],
31:["罗樱","阿悟","潮风航邮",1,34,"电车过桥，机轮离地。这里每天下午都这么热闹。"],
32:["温良","沙娅","云岭山地救援",4,31,"别贴着西坡飞，山口的下沉气流厉害。"],
33:["昂达","齐小北","雪原运粮队",0,32,"穿过长垣的第一封家书，是我们组送到的。"],
34:["海芝","林工","东湾海事所",6,1,"装好引擎罩，出发前再看一眼风向袋。"],
35:["竹岚","小宿","杉泉伞铺",1,2,"伞骨用山里的竹节。拿去挡一挡，过了桥还给我。"],
36:["池金","小满","回声鱼铺",3,4,"水声盖得过脚步声。听见哨响再下河。"],
37:["连青","大杭","防汛木工棚",8,9,"檐下这行刻痕是去年的水位，今年准备再垒两层。"],
38:["鹿禾","徐森","巡林驮站",0,8,"先别往前走。那头小鹿还在找妈妈。"],
39:["桥安","阿桃","南岸渡工",4,23,"过桥慢些。今晚风大，信得压在篮底。"],
40:["季汀","伍伯","缆渡机修",6,10,"扳手就在箱子里。要过河，就去摇甲板上的绞盘。"],
41:["海晏","小鸥","归海盐仓",0,5,"海风把盐吹得到处都是。这封信替我收在怀里。"]
}
# Coordinates relative to the landmark. A refuge outside a dangerous ruin is
# deliberately offset from its arena. The boat channels and runways stay clear.
const STALL={1:Vector2(34.,-1.),2:Vector2(-6,2),3:Vector2(-7,1),4:Vector2(-5,3),5:Vector2(-4,5),
6:Vector2(-8,2),7:Vector2(-7,-2),8:Vector2(-5,6),9:Vector2(-7,8),10:Vector2(-6,4),11:Vector2(-5,1),
12:Vector2(-7,3),13:Vector2(-5,10),14:Vector2(-4,46),15:Vector2(-4,47),16:Vector2(-11,3),
17:Vector2(-6,3),18:Vector2(-4,5),20:Vector2(-8,14),21:Vector2(-8,14),22:Vector2(-9,14),
23:Vector2(-9,-4),24:Vector2(13,-17)}
const R=[0,64,36,36,35,26,44,39,36,37,41,35,25,36,10,10,39,19,24,0,28,30,28,23,28,54,49,53,62,49,43,61,61,61,61,17,19,18,19,17,20,17]
const LEADS=["ethan","hannah","ryan","mei","carlos","noah"]
var w
var g
var k
var ledger
var artist
var centers={}
var desks={}
var residents=[]
var tailor=preload("res://scripts/relay_tailor.gd").new()
var visiting=false
var day={}
var signed={}
var parcel=-1
var courier=-1
var delivered=0
var scene=-1
var gun
var voice_t=0.
var subtitle=""
var supply=""
var actor_root=Node3D.new()
var grid={}
var defence={}
var kills=0

func _init(world):
	w=world
	g=w.g
	k=w.places.k
	# Warm the small wardrobe once as part of the loading screen. A change
	# of settlement then only instantiates rigs and assigns the local dyes.
	for i in [1,2,3,5]:
		for n in 2:
			var key=LEADS[tailor.CAST[i][n]]
			var scene=load("res://assets/locals/"+key+".glb")
			k.scenes["~"+key]=scene
			var actor=scene.instantiate()
			tailor.uniform(actor,i,n)
			actor.free()
	artist=preload("res://scripts/relay_court.gd").new(w)
	for i in range(1,42):
		if i==19:continue
		var p=w.point(i)-Vector3.UP*.18 if i<35 else w.mail.home(i-35)
		var q=p
		var angle=.62
		if i>=35:
			var house=w.mail.houses[i-35]
			angle=house.angle
			q=house.pos+Vector3(5.42 if i%2 else -5.42,0.,.0).rotated(Vector3.UP,angle)
			# Surveyed terraces face the switchbacks rather than the water.
			if i==40:
				q=Vector3(-1070.35,36.845,405.25)
				angle=-1.844
			elif i==41:
				q=Vector3(-1008.75,16.404,449.89)
				angle=-1.904
		elif i in STALL:
			q+=Vector3(STALL[i].x,0,STALL[i].y)
			if i==24:angle=.04
			if i==23:angle=2.2
			if i==1:angle=-1.48
			if i in [14,15]:p.z=q.z+1.
		elif Air.entry(i):
			var frame=Air.frame(i-Air.FIRST)
			q=frame*Vector3(-37.,0.,133.98)
			angle=Air.HEADINGS[i-Air.FIRST]+PI*.5
			p=frame*Vector3(-17.,0.,138.)
		elif i<=27:p.z-=10.
		if i<40:q.y=w.height(q.x,q.z)
		if i in [14,15,23,24] or i in range(35,40):
			q=_bench(q,angle,2.6 if i<35 else 1.76)
		p.y=w.height(p.x,p.z)
		centers[i]=p
		var a=Vector2(p.x,p.z)
		for x in range(floori((p.x-R[i]-44.)/160.),floori((p.x+R[i]+44.)/160.)+1):
			for z in range(floori((p.z-R[i]-44.)/160.),floori((p.z+R[i]+44.)/160.)+1):
				var key=Vector2i(x,z)
				if not grid.has(key):grid[key]=[]
				grid[key].append([a,R[i]])
		if LOCAL.has(i):
			var stand=Transform3D(Basis(Vector3.UP,angle),q)
			desks[i]=stand
			if i>=35:artist.mail_stand(i,stand,LOCAL[i][2])
			else:artist.draw_stand(i,stand,LOCAL[i][2],LOCAL[i][3])
		var offset=Vector3(-R[i]*.69,0,-R[i]*.62)
		if i==1:offset=Vector3(42.,0.,23.)
		if i in [14,15]:offset=Vector3(6.8,0.,-6.)
		if i==24:offset=Vector3(19.,0.,-18.)
		if i in [25,26,27]:offset=Vector3(31,0,-25)
		if i==28:offset=Vector3(-40,0,38)
		if i==29:offset=Vector3(-33,0,18)
		if i==30:offset=Vector3(26,0,-24)
		if Air.entry(i):offset=Air.frame(i-Air.FIRST).basis*Vector3(-25,0,16)
		if i>=35:offset=q-p+Vector3(-1.69,0,-1.87).rotated(Vector3.UP,angle)
		var base=p+offset
		base.y=w.height(base.x,base.z)
		defence[i]=artist.guard(i,base,p,R[i])
	w.root.add_child(actor_root)
	actor_root.name="RelayResidents"
	gun=w.outpost.battery(actor_root,Vector3.ZERO,Vector3.FORWARD,6)
	gun.node.visible=false
	ledger=preload("res://scripts/relay_ledger.gd").new(self)

# Find a low-relief patch on the same bank, raising the planks above the
# highest corner. Walking path and the 2 m in front of the box stay clear.
func _bench(target,yaw,r):
	var best=target
	var cost=INF
	for back in range(0,6):
		for side in range(-3,4):
			if r<2. and absf(side)>1.1:continue
			var trial=target+Vector3(side*.91,0,-back*.77).rotated(Vector3.UP,yaw)
			var high=-INF
			var low=INF
			for x in [-r,0.,r]:
				for z in [-1.2,.0,1.61]:
					var pt=trial+Vector3(x,0,z).rotated(Vector3.UP,yaw)
					var y=w.height(pt.x,pt.z)
					high=maxf(high,y)
					low=minf(low,y)
			var effort=high-low+.04*absf(side)+.052*back
			if effort<cost:
				cost=effort
				best=trial
				best.y=high
	return best

func safe(p,margin=0.):
	if preload("res://scripts/regional_threat.gd").refuge(Vector2(p.x,p.z),margin):return true
	var row=grid.get(Vector2i(floori(p.x/160.),floori(p.z/160.)))
	if row!=null:
		var xy=Vector2(p.x,p.z)
		for zone in row:
			if xy.distance_squared_to(zone[0])<pow(zone[1]+margin,2.):return true
	if Air.reserved_area(p.x,p.z,margin):return true
	if p.x< -1550. and w.alpine and w.alpine.protected(p,margin):return true
	if p.z>1900. and w.southtown and w.southtown.protected(p,margin):return true
	return false

func arrival(i):
	var p=desks[i]*Vector3(1.2,0.,5.01)
	p.y=w.height(p.x,p.z)+.21
	# Keep the ledger and the walk from the drop point intact. Look down
	# each particular lane so that the awning never fills the whole frame.
	var look={2:.86,3:-.62,4:1.04,5:1.13,6:-.53,7:-.74,8:1.22,9:-.698,10:.974,11:-.48,13:1.16,14:.86,15:-.62,16:1.08,17:-.734,18:.941,20:.921,21:1.13,22:-.521}
	return {"pos":p,"yaw":desks[i].basis.get_euler().y+look.get(i,.23),"pitch":-.036}

func state():
	return {"upkeep":ledger.state(),"day":day.duplicate(),"signed":signed.duplicate(),"parcel":parcel,"from":courier,"delivered":delivered,"kills":kills}

func restore(data):
	stop()
	ledger.restore(data.get("upkeep",{}))
	day=data.get("day",{}).duplicate()
	signed=data.get("signed",{}).duplicate()
	parcel=int(data.get("parcel",-1))
	courier=int(data.get("from",-1))
	if not LOCAL.has(parcel) or not LOCAL.has(courier):parcel=-1
	delivered=data.get("delivered",0)
	kills=data.get("kills",0)

func stop():
	voice_t=0.
	visiting=false
	site(-1)

func site(id):
	if scene==id:return
	scene=id
	ledger.site(id)
	for r in residents:
		r.node.queue_free()
	residents.clear()
	gun.node.visible=id>=0
	if id<0:return
	gun.node.position=defence[id]
	gun.range=R[id]*1.7+29.
	gun.delay=.02
	gun.flash.visible=false
	if not desks.has(id):return
	var frame=desks[id]
	for n in 2:
		var skin=tailor.CAST[id][n]
		var pos=frame*(Vector3(-.12,.112,-.45) if not n else Vector3(2.07,.113,-.31))
		if id>=35:pos=frame*(Vector3(-.68,.113,-.39) if not n else Vector3(.954,.113,-.16))
		if Air.entry(id):
			pos=frame*(Vector3(-.13,.06,-.42) if not n else Vector3(1.57,.06,-.33))
		k.at()
		var node=k.model("~"+LEADS[skin],pos,frame.basis.get_euler().y,Vector3.ONE*(.972+n*.042),93,actor_root)
		tailor.uniform(node,id,n)
		var anim=node.find_child("AnimationPlayer",true,false)
		anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
		anim.play("Idle")
		anim.advance(.35+n*.84)
		anim.speed_scale=.82+n*.125
		var r={"node":node,"anim":anim,"face":node.find_child("Body",true,false),"phase":id*1.35+n*3.13,"seen":false,"rest":node.rotation.y,"start":pos,"time":1.68+.33*posmod(id,7),"leg":0,"walk":false}
		residents.append(r)

func step(d):
	voice_t=maxf(0.,voice_t-d)
	var p=g.player.position
	var id=near_site(p)
	if scene!=id:site(id)
	var close=not w.riding() and desks.has(id) and desks[id].origin.distance_squared_to(p)<40.96
	if close:
		g.arms.visible=false
		g.burst=0
		g.ads=false
	elif visiting and not w.riding() and not w.binoculars and not w.photo.active:g.arms.visible=true
	visiting=close
	ledger.step(d)
	if id<0:return
	if not w.flight.active:w.outpost.scan(gun,d,4,true)
	for j in residents.size():
		var r=residents[j]
		var offset=p-r.node.position
		var dist=offset.length()
		var t=g.clock_s+r.phase
		var anim=r.anim
		var near=dist<6. and not w.riding()
		if near and not r.seen:
			r.seen=true
			if j==0:anim.play("Wave",.2)
		elif dist>11.:r.seen=false
		if not anim.is_playing():anim.play("Idle",.28)
		if j==1:
			_post_round(r,d,dist<3.3 or voice_t>0.)
		else:
			r.time-=d
			if r.time<=0. and dist>3.6 and anim.current_animation=="Idle":
				anim.play("Think",.386)
				r.time=12.5+fposmod(r.phase,7.)
		if dist>25.:continue
		var angle=atan2(offset.x,offset.z) if near else r.rest-.4*j+sin(t*.39)*.45
		if not r.walk and (j==0 or r.time>0. or near):r.node.rotation.y=lerp_angle(r.node.rotation.y,angle,minf(1.,d*3.54))
		if dist>9. or not r.face:continue
		var talking=anim.current_animation=="Talk"
		for u in r.face.get_blend_shape_count():
			var v=0.
			match r.face.mesh.get_blend_shape_name(u):
				"eyeBlinkLeft","eyeBlinkRight":v=1.-smoothstep(.02,.123,absf(fposmod(t,4.07)-.41))
				"jawOpen":v=.226+.139*sin(t*21.) if talking else 0.
				"mouthSmileLeft","mouthSmileRight":v=.42 if near else .055
				"browInnerUp":v=.22 if talking else .05
				_:continue
			r.face.set_blend_shape_value(u,v)

func _post_round(r,d,busy):
	var tr=desks[scene]
	var anim=r.anim
	var path=[Vector3(1.894,0,-.963),Vector3(-.97,0,-1.117),Vector3(1.089,0,-.978)]
	if scene>=35:path=[Vector3(1.106,0,-.716),Vector3(-.025,0,-.72)]
	elif scene>=31:path=[Vector3(1.092,0,-.97),Vector3(-1.28,0,-1.134)]
	if not busy:r.time-=d
	var point=tr*path[r.leg] if r.leg<path.size() else r.start
	point.y=r.start.y
	var diff=point-r.node.position
	var distance=diff.length()
	if distance<.023:
		r.leg=(r.leg+1)%(path.size()+1)
		r.time=5.816 if r.leg==0 else (1.362 if r.leg==2 else .104)
		if r.leg==2 and not busy:anim.play("Think",.231)
	if busy or r.time>0.:
		if r.walk:
			r.walk=false
			anim.speed_scale=.94
			if anim.current_animation=="route/Walk":anim.play("Idle",.224)
		return
	var heading=atan2(diff.x,diff.z)
	r.node.rotation.y=rotate_toward(r.node.rotation.y,heading,d*4.87)
	if absf(angle_difference(r.node.rotation.y,heading))>.53:return
	if not r.walk:
		r.walk=true
		anim.play("route/Walk",.157)
	anim.speed_scale=.76/r.node.get_meta("stride",1.14)
	r.node.position=r.node.position.move_toward(point,d*.76)

func near_site(p):
	var nearest=-1
	var best=INF
	for i in centers:
		var d=centers[i].distance_squared_to(p)
		if desks.has(i):d=minf(d,desks[i].origin.distance_squared_to(p))
		if d<best and d<pow(R[i]+98.,2.):
			nearest=i
			best=d
	return nearest

func speaker():
	if residents.is_empty() or w.riding() or g.ads or (scene>=35 and w.mail.nearest>=0):return -1
	var best=3.55
	var index=-1
	for j in residents.size():
		var to=residents[j].node.position+Vector3.UP*1.48-g.cam.global_position
		var length=to.length()
		if length<best and -g.cam.global_basis.z.dot(to.normalized())>.46:
			best=length
			index=j
	return index

func prompt():
	var j=speaker()
	if j<0:return ""
	var line=LOCAL[scene]
	var task="交付包裹" if parcel==scene else ("领取今日补给" if day.get(scene,-1)!=w.night_count else "聊聊")
	if j==1:task="帮忙捎件" if parcel<0 else ("交付包裹" if scene==parcel else "问路")
	return "E    "+line[j]+"    ·    "+line[2]+"    /    "+task+"      J    驻站簿"

func interact():
	var j=speaker()
	if j<0:return false
	var i=scene
	var line=LOCAL[i]
	var have=day.get(i,-1)==w.night_count
	var message=line[5]
	var result="哨机值守中，灯圈内可安心整备"
	if parcel==i:
		message="从"+(w.NAMES[courier] if courier<35 else w.mail.PLACES[courier-35])+"带来的？正等着这件呢。一路辛苦了。"
		delivered+=1
		parcel=-1
		courier=-1
		g.scrap+=37
		g.points(70)
		result="妥投第 %d 件   ·   零件 +37   经验 +70"%delivered
		if delivered%5==0:
			g.skill_pts+=1
			result+="    技能点 +1"
		g.sound("rank",-10)
	elif j:
		if parcel<0 and signed.get(i,-1)!=w.night_count:
			courier=i
			parcel=line[4]
			signed[i]=w.night_count
			message="这封家信麻烦交给"+w.NAMES[parcel]+"的"+LOCAL[parcel][0]+"。"
			result="已标记目的地    ·    找到驿站任意一位居民按 E 交付"
		elif parcel>=0:
			message="还记得吧？"+w.NAMES[parcel]+"的"+LOCAL[parcel][0]+"还在等你。"
			result="已重新标记目的地    ·    M 查看路线"
		else:message="今天的信都发出去了。明儿我再留意着。"
		if parcel>=0:
			w.selected=parcel
			w.mail.guide=-1
	else:
		if not have:
			day[i]=w.night_count
			var kind=line[3]
			var bag=g.camp.packs
			var box=w.bike
			var quantity=2 if ledger.lamps(i) else 1
			if g.camp.enabled and bag.weight()+quantity*Pack.MASS[kind]<=bag.limit():
				g.camp.d.pack[kind]+=quantity
				result=Pack.ITEMS[kind]+" ×"+str(quantity)+"    ·    已放入背包"
			elif box.weight()+quantity*Pack.MASS[kind]<=box.LIMIT:
				box.cargo[kind]+=quantity
				result=Pack.ITEMS[kind]+" ×"+str(quantity)+"    ·    已装入摩托货箱"
			else:
				g.scrap+=10*quantity
				result="物资已满    ·    折换零件 +"+str(10*quantity)
			g.health=minf(g.maxhp(),g.health+10.)
			w.cold=maxf(0.,w.cold-40.)
			g.sound("ping",-9)
		elif w.hour>=20. or w.hour<6.:
			message="灯还亮着。外面的动静交给值夜的人，进来坐会儿。"
		elif w.weather.level>.5:message="先在这儿避一避。等这一阵过去，天就亮堂了。"
	subtitle=line[j]+"    ·    "+message
	supply=result
	residents[j].anim.play("Talk",.23)
	voice_t=5.3
	g.save()
	return true

func draw(u):
	ledger.pin(u,g.player.position)
	if scene<0 or w.riding():return
	if voice_t>0.:
		u.box(391,617,818,91,Color("08171cf0"))
		u.box(391,617,4,91,u.AMBER)
		u.txt(subtitle,800,653,21,u.WHITE,u.cn,1)
		u.txt(supply,800,688,17,u.GREEN,u.cn,1)
	if not safe(g.player.position) or scene in [12,14,15] or w.mail.nearest>=0:return
	var title=LOCAL[scene][2] if LOCAL.has(scene) else w.NAMES[scene]
	u.box(35,118,301,41,Color("08171de8"))
	u.txt(title+("   ·   J 驻站簿" if visiting else ("  ·  双哨值守" if ledger.armed(scene) else "   ·   哨机值守")),53,145,17,u.GREEN)
	if desks.has(scene) and speaker()<0 and voice_t<.1:
		var q=desks[scene].origin+Vector3.UP*2.91
		var distance=q.distance_to(g.player.position)
		if distance<76. and distance>8. and not g.cam.is_position_behind(q):
			var uv=g.cam.unproject_position(q)-u.origin
			if uv.x>120 and uv.x<1480 and uv.y>142 and uv.y<700:
				u.txt(LOCAL[scene][0]+"    %d m"%distance,uv.x,uv.y,16,u.GREEN,u.cn,1,true)
