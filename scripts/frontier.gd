extends RefCounted
const Risk=preload("res://scripts/regional_threat.gd")
const Bounds=preload("res://scripts/range_limits.gd")
const Terrain=preload("res://scripts/landscape.gd")
const NAMES=["北岸社区","松风机场","金穗风车原","星陨观测站","静水湖港","潮汐灯塔","南湾旧镇","白帆海角","红叶谷","西岭遗迹","杉林伐木营","雪线行栈","烬岭长垣","极光塔","北境裂谷","长夜墓地","外海遗堡","湖心岛","飞鸟礁","雪松镇","辉晶石门","雾泉谷","群星台","白鹿河谷","林火瞭望站","日暮坂","海萤站","雾津神社","风铃牧谷","白岩山口","夏牧湖","潮风机场","云岭机场","雪原机场","东湾机场","霜环天文村","炭火岭","镜冰湾","琥珀峡","云栈驿","绯枫谷","花汐台地","白鲸港","云杉坳","青石温泉","冰穹营地","经幡岭","巨杉林场","海棠灯港","月牙珠湾","熔灯礁"]
# Separate marker and text hit areas leave closely spaced places selectable.
const LABELS=[Vector2(-31,-25),Vector2(16,25),Vector2(0,25),Vector2(16,25),Vector2(31,-25),Vector2(0,25),Vector2(16,25),Vector2(0,-25),Vector2(-16,25),Vector2(0,-25),Vector2(-63,0),Vector2(16,25),Vector2(31,25),Vector2(-16,25),Vector2(0,-25),Vector2(31,25),Vector2(31,25),Vector2(0,25),Vector2(-16,-25),Vector2(16,-25),Vector2(0,-25),Vector2(16,-25),Vector2(-16,-25),Vector2(47,-25),Vector2(81,25),Vector2(0,25),Vector2(0,-25),Vector2(0,25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(16,-25),Vector2(0,25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,25),Vector2(0,25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(0,-25),Vector2(-16,-25),Vector2(0,-53),Vector2(0,-53)]
const ANIMALS=["马鹿","野马","野猪","霜牙狼","冻脊熊","幽脊雪豹"]
const LORE=[
"城里有一条不成文的规矩。无论多晚，\n都要给值夜班的人留一盏灯，一碗热汤。",
"试飞员在左侧翼根写下家人的名字。\n六个聚落还在等我们的药品和种子。",
"磨盘又开始转了。我们把最后一袋麦子\n分给了流民。来年春天，这里要播三次种。",
"他们第一次收到北方的低频信号时，\n误以为是风。后来信号跟着人群一起移动。",
"母亲说，跟着栈桥尽头的灯划。\n如果灯灭了，就听岸上风铃的声音。",
"最后一班守灯人原计划十二月撤离。\n渡口已经停航，灯却每夜照常亮起。",
"广场上的黑板还写着明早的点名册。\n有人每周来添一行返乡者的名字。",
"电报里说北岸失守了。直到今早，\n我们在海滩捡到一张北岸印的征粮单。",
"山谷没有守军。鹿群忽然安静下来时，\n猎户会把所有的孩子都接回屋里。",
"渡槽上的刻痕记下了旧城六十年雨水。\n最下面一行，是孩子们今年刻的身高。",
"送往长垣的第七批木料已经装车。\n回程时，记得接上哨所里受伤的人。",
"翻过这道山脊就是长垣。不准吹口哨。\n雪坡那边，有东西学得很像。",
"每到换岗，守军会先摸一摸石墙。\n还烫，说明墙内的锅炉还在工作。",
"极光亮起时，所有罗盘都指向同一个地方。\n冰层下传来机械转动的声音。",
"岩缝里冒出的气比风还冷。侦察队往里\n扔了支照明棒，整条山谷都醒了。",
"长眠于此的人没有姓名。只有靠近出口的\n第一块墓碑上，有一张画着春天的画。",
"礁石背面的旧炮台，仍然对着大陆。\n当年这里要拦下的，原来是出港的船。",
"一间木屋，两副钓具，三年的潮汐表。\n海那头的人说，岛上早就没人住了。",
"每当雁群在西南方盘旋，船员就知道\n离家只剩半天航程了。今天也一样。",
"门廊下有一双干靴子，炉边留了热汤。\n北屋的钥匙在老地方。回来就好。",
"从北坡经过时听见了合唱。同行的孩子说，\n那是风在冰柱间来回摸索音符。",
"雪落在泉眼上，眨眼就消失了。\n母亲说山腹还藏着一个夏天。",
"守夜人把失去的家乡刻进星盘背面。\n我们头上的星光，和故乡看到的一样。",
"山洪那年，桥头的石头被冲了个干净。\n父亲牵着马在对岸等我，手里提着一盏灯。",
"我原以为守林人每天都在数树。后来才知道，\n他从早坐到晚，只为找到第一缕青烟。",
"木窗里的风铃被海风吹醒了。\n上坡的路有点长，等下一班电车吧。",
"都说那片海在夜里会亮。\n我在站台等到灯灭，才看见浪尖的微光。",
"风吹过山门，吹动了许愿的木牌。\n有一块上面写着，想在明年陪你再来。",
"顺着铃声找到山脚下的村落。\n抬头望，缆车要越过第一道山梁了。",
"白色的岩壁像城墙，把山谷围了起来。\n每到黄昏，整面岩壁都泛着玫瑰色。",
"夏天，牧人会赶着牛群来湖边。\n到秋风一起，铃声就会顺着山道远去。",
"风向袋指着海峡。电车开过日暮坂时，\n驾驶员总会给天上的朋友鸣两声笛。",
"跑道藏在海拔三百二十八米的山脊上。\n起飞后朝南走，就能看见牧场和夏牧湖。",
"第一批邮件只有六封。北面的烽火营\n回了整整三袋，还多带两箱药。",
"东湾塔台说看见了白帆。等飞机降落，\n就托他们带几张海岸线的照片回镇上。",
"入夜熄掉街灯，冰斗里的星星清晰得像盐。\n观星人给每一户都留了一片红色滤镜。",
"白雪压下来时，炭窑照旧有火。\n过路人把湿手套留在炉边，第二天就能戴上。",
"湖面冻住后，凿冰人沿冰缝扎上红旗。\n风从村子那头来，冰层发出低沉的鸣响。",
"雨水把山口的碎石冲到了木槽里。\n挑石师傅说，背着太阳看，里面才有金色的光。",
"关上换班前，绞盘房会连敲两次钟。\n跟着邮路走，穿过云栈关便能下山。",
"谷底的枫叶红了。染坊一早就拉起了晾绳，\n每条长布上都有一片叶子的脉络。",
"缓坡一层层漫下海去，风吹过蓝紫色的花垄。\n等蜂群回巢，才轮到人来收今天的蜜。",
"修船匠给出海的船钉上一道白边。\n暮色里隔着几座小岛，也能认出自己人。",
"山路的雪刚盖过膝盖，老人们就开始蒸木板。\n趁着木头还软，给赶路的人弯一双雪鞋。",
"温泉边只剩一块刻着姓氏的青砖。\n新搬来的邻居每天擦一遍，等原主人回来。",
"一盏灯给守夜的人，一盏灯留在雪坡上。\n风大的时候，最后一盏要贴着雪地放。",
"风把红布吹到山那头去。\n石匠把它的去向刻在了窗下的石头上。",
"日照被挡在树冠上。树下的人听着蜂声，\n才知道山顶的野花又开了。",
"返航时看见两盏粉色小灯。\n船还没系稳，家里的孩子就从巷子里跑出来了。",
"珍珠养足两个冬天才开。\n岛上每个新生儿的襁褓里，都缝着一枚。",
"熔炉从没冷过。每天留下一勺玻璃，\n等夜里把白天碎掉的船灯补上。"]
var g
var root
var land
var rivers
var riparian
var ferry
var avians
var mail
var hollow
var watchwall
var neighbors
var studio
var road
var airways
var ridge
var stays
const EastMap=preload("res://scripts/east29_sites.gd")
const Academy=preload("res://scripts/academy.gd")
var academy
const Sun=preload("res://scripts/sun_stops.gd")
var sunroad
var east
var hamlets
var relay
var bike
var alpine
var southtown
var westalpine
const Air=preload("res://scripts/airways.gd")
var atmosphere
var photo
var wayhouse
var lookout
var shoreline
var trees
var flight
var boat
var isles
const Isles=preload("res://scripts/light_isles.gd")
var fish
var weather
var hearth
var outpost
var pilgrimage
var skyray
var bastion
var wildlife
var places
var enabled=false
var binoculars=false
var hour=15.2
var selected=-1
var viewed=1
var nearest=1
var distance=0.
var found=[0,1,12]
var linked=[0]
var fauna={}
var cabinet={}
var open_gate=-1
var night_count=1
var music=[]
var score
var soundtrack=true
var radio=""
var radio_t=0.
var spawn_cd=0.
var rest_cd=0.
var tent=null
var tent_pos=null
var melee_cd=0.
var cold=0.
var in_water=false
var atlas:Texture2D

func _atlas_texture():
	var relief=Image.create_from_data(2048,2048,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes("res://assets/highroad/relief.land"))
	relief.generate_mipmaps()
	return ImageTexture.create_from_image(relief)

var logtab=false
var fish_log=false

var threat
var rescue

func _init(game):
	g=game
	atlas=_atlas_texture()
	score=preload("res://scripts/region_score.gd").new(self)
	weather=preload("res://scripts/weather.gd").new(self)
	outpost=preload("res://scripts/outpost.gd").new(self)

func slot():return "user://verification_range.sav" if g.testing else "user://open_coast_v2.sav"
func site_name(i):
	if Sun.valid(i):return Sun.LIST[i-Sun.FIRST][0]
	if i==Academy.ID:return "星潮学院"
	if i in Air.EAST_IDS:return Air.TITLES[4+Air.EAST_IDS.find(i)]
	return EastMap.name_of(i) if EastMap.valid(i) else Isles.NAMES[i-Isles.FIRST] if i in Isles.BERTHS else NAMES[i]
func height(x,z):return land.height(x,z)
func point(i):
	if Sun.valid(i):return Sun.LIST[i-Sun.FIRST][1]+Vector3.UP*.17
	if i==Academy.ID:return Academy.ORIGIN
	if EastMap.valid(i):return EastMap.arrival(self,i)
	var pos=Terrain.SITES[i]
	return Vector3(pos.x,height(pos.x,pos.y)+.18,pos.y)
func xy(p):return Vector2(p.x,p.z)
func riding():return enabled and (flight.active or wildlife.riding or boat.active or fish.active or (bike and bike.active) or (east and east.cycle and east.cycle.moving) or transit())
func transit():return (east and east.passage and east.passage.active) or (east and east.traffic and east.traffic.active) or (alpine and alpine.active) or (southtown and southtown.active)
func indoor():return enabled and ((academy and academy.here(g.player.position)) or (east and east.inside(g.player.position)) or (stays and stays.inside) or (relay and relay.visiting) or (alpine and alpine.inside(g.player.position)) or (southtown and southtown.inside(g.player.position)) or hearth.protected(g.player.position))
func in_battle():return enabled and ((east and east.guard and east.guard.rescue.active) or (east and east.watch and east.watch.active) or (bastion.in_battle() if bastion.has_method("in_battle") else bastion.active))

# Normal play yields between construction steps so Windows keeps pumping
# input and showing actual progress. Headless checks use the same builders.
const LOAD_STEPS=["测绘山脊与河床", "铺开林海与草甸", "校准航路与泊位", "记录野外足迹", "修整聚落与路标", "点亮雪松镇", "计算潮汐与云层", "接通白鹿河水道", "布置瞭望塔与邮亭", "召集南门守夜人", "连接四境机场与长垣", "安排驻站值班", "穿过工坊与街巷", "备好炉火和床铺", "启用西境牧场和缆车", "检查南岸电车与渔港", "架设海峡与澄江大桥", "开放金桂苑与实验学校", "接通临江路与文体中心", "点亮市集与办公楼", "铺设南堤与公园", "安排路灯与街道设施", "连接茶山、乡镇和海岛", "开通轮渡与山路", "安排社区街巷", "布置早市与露台", "种下树荫与花圃", "灌溉水田与果林", "联结车站与桥隧", "召集店家与街坊", "发出第一班环线公交"]
var section=0
var load_start=0

func build():
	if root:return
	for id in LOAD_STEPS.size():_build_section(id)

func present():
	if root:return
	for id in LOAD_STEPS.size():
		section=id
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		await g.get_tree().process_frame
		_build_section(id)
	section=LOAD_STEPS.size()
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await g.get_tree().process_frame

func _build_section(phase):
	if phase==0:load_start=Time.get_ticks_msec()
	match phase:
		0:
			root=Node3D.new()
			root.name="NorthernRange"
			preload("res://scripts/wildlife.gd").queue_models()
			root.visible=false
			g.add_child(root)
			land=Terrain.new(self)
		1:
			trees=preload("res://scripts/woodland.gd").new(land)
		2:
			flight=preload("res://scripts/flight.gd").new(g,self)
			boat=preload("res://scripts/sailing.gd").new(g,self)
			fish=preload("res://scripts/angling.gd").new(self)
		3:
			wildlife=preload("res://scripts/wildlife.gd").new(g,self)
			bastion=preload("res://scripts/bastion.gd").new(g,self)
		4:
			places=preload("res://scripts/places.gd").new(self)
			isles=preload("res://scripts/island_watch.gd").new(self)
			weather.build()
		5:
			hearth=preload("res://scripts/hearth.gd").new(self)
			pilgrimage=preload("res://scripts/pilgrimage.gd").new(self)
			outpost.build()
		6:
			shoreline=preload("res://scripts/shoreline.gd").new(self)
			atmosphere=preload("res://scripts/atmosphere.gd").new(self)
		7:
			rivers=preload("res://scripts/whitehart.gd").new(self)
			riparian=preload("res://scripts/riparian.gd").new(self)
			avians=preload("res://scripts/avian.gd").new(self)
		8:
			lookout=preload("res://scripts/lookout.gd").new(self)
			wayhouse=preload("res://scripts/wayhouse.gd").new(self)
			watchwall=preload("res://scripts/watchwall.gd").new(self)
			mail=preload("res://scripts/river_mail.gd").new(self)
			hollow=preload("res://scripts/hollow.gd").new(self)
			ferry=preload("res://scripts/river_ferry.gd").new(self)
			photo=preload("res://scripts/field_camera.gd").new(self)
			skyray=preload("res://scripts/skyray.gd").new(self)
		9:
			neighbors=preload("res://scripts/neighbors.gd").new(self)
			studio=preload("res://scripts/studio.gd").new(self)
			road=preload("res://scripts/homecoming.gd").new(self)
		10:
			airways=Air.new(self)
			ridge=preload("res://scripts/ridgewall.gd").new(self)
			westalpine=preload("res://scripts/westalpine.gd").new(self)
			bike=preload("res://scripts/trailbike.gd").new(self)
		11:
			relay=preload("res://scripts/relay_network.gd").new(self)
			threat=preload("res://scripts/road_threat.gd").new(self)
			rescue=preload("res://scripts/recovery_job.gd").new(self)
		12:
			hamlets=preload("res://scripts/hamlets.gd").new(self)
		13:
			stays=preload("res://scripts/wayfarer.gd").new(self)
		14:
			alpine=preload("res://scripts/alpine.gd").new(self)
		15:
			southtown=preload("res://scripts/southtown.gd").new(self)
		16:
			east=preload("res://scripts/east29.gd").new(self)
		_:
			east.build(phase-17)
			if phase==LOAD_STEPS.size()-1:
				academy=Academy.new(self)
				sunroad=preload("res://scripts/sunroad.gd").new(self)
				east.atlas.world.request()
				print("NORTH LOADED ",Time.get_ticks_msec()-load_start," ms")

func state():
	if enabled:
		cabinet={"bastion":bastion.save_state(),"air":flight.save_state(),"boat":boat.save_state(),"fishing":fish.save_state(),"wild":wildlife.save_state()}
		cabinet["pilgrimage"]=pilgrimage.save_state()
		cabinet["trades"]=hearth.trades.state()
		cabinet["film"]=photo.state()
		cabinet["studio"]=studio.state()
		cabinet["road"]=road.state()
		cabinet["airways"]=airways.state()
		cabinet["bike"]=bike.state()
		cabinet["isles"]=isles.state()
		cabinet["relay"]=relay.state()
		cabinet["hamlets"]=hamlets.state()
		cabinet["east"]=east.state()
		cabinet["academy"]=academy.state()
		cabinet["sunroad"]=sunroad.state()
		cabinet["rescue"]=rescue.state()
		cabinet["guest"]=stays.state()
		cabinet["alpine"]=alpine.state()
		if southtown:cabinet["southtown"]=southtown.state()
		cabinet["mail"]=mail.state()
		cabinet["hollow"]=hollow.state()
		cabinet["ferry"]=ferry.state()
		cabinet["firelight"]={"wick":hearth.tea.wick}
		cabinet["wayhouse"]=wayhouse.state()
		cabinet["lookout"]=lookout.state()
		cabinet["ray"]={"seen":skyray.seen,"day":skyray.seen_today}
	return {"enabled":enabled,"linked":linked,"found":found,"fauna":fauna,"hour":hour,"pin":selected,"modules":cabinet,"night":night_count,"tent":tent_pos,"rest":rest_cd,"music":soundtrack,"cold":cold,"weather":weather.save_state(),"outpost":outpost.save_state()}

func restore(data):
	outpost.restore(data.get("outpost",{}))
	weather.restore(data.get("weather",{}))
	cabinet=data.get("modules",{})
	linked=data.get("linked",[0])
	found=data.get("found",[0,1,12])
	if 19 not in found:found.append(19)
	fauna=data.get("fauna",{})
	hour=data.get("hour",15.2)
	selected=data.get("pin",-1)
	night_count=data.get("night",1)
	rest_cd=data.get("rest",0.)
	tent_pos=data.get("tent",null)
	soundtrack=data.get("music",true)
	cold=data.get("cold",0.)
	if data.get("enabled",false):
		enter()
		if not riding() and land.sector.has_point(xy(g.player.position)):
			var p=g.player.position
			var ground=height(p.x,p.z)
			if hollow.zone(p) and not cabinet.has("hollow") and p.y<ground+6.:
				hollow.rescue=2
			if p.y<ground-.16 and not hollow.inside(p):
				g.player.position.y=ground+.31
				g.player.velocity=Vector3.ZERO
		if not riding() and edge()<84.:
			if edge()>73:gate(g.closest())
			else:leave()
		g.notice("继续远行    /    M 查看舆图     F5 返回社区")

func clear():
	leave()
	outpost.restore({})
	weather.restore({})
	cabinet={}
	tent_pos=null
	hour=15.2
	selected=-1
	nearest=1
	night_count=1
	rest_cd=0.
	cold=0.
	linked=[0]
	found=[0,1,12]
	fauna={}
	if is_instance_valid(tent):tent.queue_free()
	tent=null

func enter():
	if enabled:return
	g.building=false
	g.ads=false
	g.burst=0
	g.sanctuary.safe=false
	g.sanctuary.near=""
	g.swarm.reset()
	enabled=true
	build()
	root.visible=true
	g.get_viewport().use_occlusion_culling=true
	g.city.wind.visible=false
	g.air_loop.volume_db=-22.
	g.menu("")
	bastion.load_state(cabinet.get("bastion",{}))
	pilgrimage.load_state(cabinet.get("pilgrimage",{}))
	hearth.refresh()
	hearth.tea.restore(cabinet.get("firelight",{}))
	hearth.trades.restore(cabinet.get("trades",{}))
	photo.restore(cabinet.get("film",{}))
	studio.restore(cabinet.get("studio",{}))
	road.restore(cabinet.get("road",{}))
	mail.restore(cabinet.get("mail",{}))
	hollow.restore(cabinet.get("hollow",{}))
	ferry.restore(cabinet.get("ferry",{}))
	wayhouse.restore(cabinet.get("wayhouse",{}))
	lookout.restore(cabinet.get("lookout",{}))
	skyray.seen=cabinet.get("ray",{}).get("seen",false)
	skyray.seen_today=cabinet.get("ray",{}).get("day",-1)
	skyray.focus=0.
	wildlife.load_state(cabinet.get("wild",{}))
	fish.load_state(cabinet.get("fishing",{}))
	boat.load_state(cabinet.get("boat",{}))
	isles.restore(cabinet.get("isles",{}))
	flight.load_state(cabinet.get("air",{}))
	airways.restore(cabinet.get("airways",{}))
	bike.restore(cabinet.get("bike",{}))
	threat.reset()
	relay.restore(cabinet.get("relay",{}))
	hamlets.restore(cabinet.get("hamlets",{}))
	rescue.restore(cabinet.get("rescue",{}))
	stays.restore(cabinet.get("guest",{}))
	alpine.restore(cabinet.get("alpine",{}))
	if southtown:southtown.restore(cabinet.get("southtown",{}))
	east.restore(cabinet.get("east",{}))
	academy.restore(cabinet.get("academy",{}))
	sunroad.restore(cabinet.get("sunroad",{}))
	if tent_pos!=null and not is_instance_valid(tent):
		tent=places.campfire(tent_pos)
		weather.basin()
	g.banner_time=0
	g.msg_time=0
	spawn_cd=5.
	in_water=false
	land.light(hour,g.player.position.x,g.player.position.z,g.player.position.y)
	if not riding():g.update_cam()
	atmosphere.step(.0)

func leave():
	if not enabled:return
	if academy:academy.silence()
	photo.stop()
	mail.cancel()
	hollow.stop()
	watchwall.stop()
	road.stop()
	alpine.stop()
	if southtown:southtown.stop()
	east.stop()
	hamlets.stop()
	stays.stop()
	relay.stop()
	bike.stop()
	airways.stop()
	ridge.stop()
	westalpine.stop()
	neighbors.stop()
	studio.stop()
	lookout.stop()
	wayhouse.stop()
	gate(-1)
	if flight.active:flight.recall(flight.HOME)
	stop_sailing()
	if wildlife.riding:wildlife.dismount()
	state()
	threat.reset()
	rescue.clear()
	wildlife.reset()
	avians.stop()
	bastion.reset()
	g.swarm.reset()
	g.swarm.patrol()
	binoculars=false
	cold=0.
	enabled=false
	root.visible=false
	g.get_viewport().use_occlusion_culling=false
	weather.stop()
	hearth.stop()
	riparian.stop()
	rivers.stop()
	pilgrimage.load_state(cabinet.get("pilgrimage",{}))
	outpost.hide_field()
	g.city.wind.visible=true
	g.air_loop.volume_db=-14.5
	shoreline.stop()
	atmosphere.stop()
	land.city_lighting()
	g.cam.fov=69
	g.player.velocity=Vector3.ZERO
	g.arms.visible=true
	g.sanctuary.near=""
	score.stop()
	radio_t=0.
	g.banner_time=0
	g.msg_time=0
	g.update_cam()

func stop_sailing():
	isles.stop()
	fish.stop()
	if boat.active:
		var snapshot=boat.save_state()
		snapshot.active=false
		boat.load_state(snapshot)

func go_to_pier(i):
	g.player.position=Isles.BERTHS[Isles.FIRST+i]+Vector3(-5,1.81,-.18)
	g.player.velocity=Vector3.ZERO
	g.yaw=0.
	g.pitch=.073
	in_water=false
	rivers.depth=0.
	g.update_cam()

func travel(i,scenic=false):
	if i==-4 and (not enabled or not stays.valid_home()):return
	if i==-2 and (not enabled or not wayhouse.built):return
	if i==-3 and (not enabled or not mail.visited(mail.current)):return
	if g.fighting or g.camp.field.active:
		g.notice("请先完成本次防守或撤回外勤")
		return
	if in_battle():
		g.notice("正在战斗，脱战后才能快速调动")
		return
	if enabled and bastion.active and bastion.auto_started:bastion.delegate_watch()
	if i==0:
		leave()
		g.menu("")
		g.sanctuary.home()
		g.save()
		return
	enter()
	if academy:academy.silence()
	photo.stop()
	mail.cancel()
	hollow.stop()
	watchwall.stop()
	road.stop()
	alpine.stop()
	if southtown:southtown.stop()
	east.stop()
	hamlets.stop()
	stays.stop()
	relay.stop()
	bike.stop()
	airways.stop()
	ridge.stop()
	westalpine.stop()
	neighbors.stop()
	studio.stop()
	lookout.stop()
	wayhouse.cancel()
	rivers.depth=0.
	in_water=false
	hearth.tea.stop()
	hearth.trades.stop()
	g.menu("")
	if wildlife.riding:wildlife.dismount()
	airways.pick(-1)
	if flight.active or i==1:flight.recall(flight.HOME)
	stop_sailing()
	binoculars=false
	gate(-1)
	threat.reset()
	rescue.reset_area()
	g.swarm.reset()
	wildlife.reset()
	avians.stop()
	g.player.velocity=Vector3.ZERO
	g.cam.fov=69
	g.rise=0
	g.pitch=-.045
	g.yaw=0
	if i>=0 and not Sun.valid(i) and i!=Academy.ID and i not in Isles.BERTHS and i not in Air.EAST_IDS and not EastMap.valid(i):g.player.position=point(i)+Vector3(0,0,8)
	if Sun.valid(i):sunroad.arrive(i-Sun.FIRST)
	elif i==Academy.ID:
		academy.arrive()
	elif i in Air.EAST_IDS:
		var arrival=airways.arrival(i)
		g.player.position=arrival.pos
		g.yaw=arrival.yaw
		g.pitch=arrival.pitch
		selected=-1
		mail.guide=-1
		east.walks.goal=-1
		east.atlas.destination=-1
		east.atlas.world.pin=Vector2.INF
		east.prime()
		east.locate()
	elif EastMap.valid(i):
		east.enter(i,scenic)
	elif i in Isles.BERTHS:
		go_to_pier(i-Isles.FIRST)
		g.notice(site_name(i)+"   /   沿栈桥向北走到引航台按 E    ·    M 再按 D 查看海图")
	elif i==-4:
		var arrival=stays.arrival()
		g.player.position=arrival.pos
		g.yaw=arrival.yaw
		g.pitch=arrival.pitch
		cold=.0
		g.notice("回到 "+stays.rooms[stays.lodged].title+"    /    J 修缮    ·    E 开门",3.71)
	elif i==-3:
		var arrival=mail.arrival()
		g.player.position=arrival.pos
		g.yaw=arrival.yaw
		g.pitch=arrival.pitch
		if mail.guide==mail.current:mail.guide=-1
		g.notice("白鹿河邮    /    "+mail.PLACES[mail.current]+"    ·    M 打开舆图")
	elif i==-2:
		var arrival=wayhouse.arrival()
		g.player.position=arrival.pos
		g.yaw=arrival.yaw
		g.pitch=arrival.pitch
		cold=0.
		g.notice("回到林间前哨    /    E  开窗、沏茶、睡觉或整备哨机",4.)
	elif i==1:
		g.player.position=Vector3(326.7,.19,105.1)
		g.yaw=-1.562
		g.pitch=-.02
		g.notice("E  登机     /     东侧马场可驯马，按 M 查看舆图及旅行指南",6.5)
	elif i==12:
		g.player.position=bastion.watch
		g.pitch=-.45
		g.notice("J  点燃烽火    /    K  点燃壕沟     L  重炮支援",5.5)
	elif i==19:
		g.player.position=hearth.center+Vector3(0,.23,5.8)
		g.pitch=.029
		cold=0.
		g.notice("雪松镇    /    身后南门找陆岚    ·    东街照相馆    ·    E 互动    J 路标",5.)
	elif i in [28,29,30] or (southtown and i in [25,26,27]):
		var region=alpine if i>=28 else southtown
		var arrival=region.arrival(i)
		g.player.position=arrival.pos
		g.yaw=arrival.yaw
		g.pitch=arrival.pitch
		cold=0.
		var guide=["日暮坂   /   E 乘坐沿海电车，进店找掌柜","海萤站   /   按 E 与站员打招呼，沿海边散步","雾津神社   /   上坡走到山门，留意木牌","风铃牧谷   /   北边乘缆车，西边制酪，东边割麦烤面包","白岩山口   /   上观景台看山，找米娅喝一杯茶","夏牧湖   /   E 取草、喂牛、挤奶，加工鲜奶"]
		g.notice(guide[i-25]+"   ·   8 摩托   M 舆图",5.)
	elif i>=35 and i<NAMES.size():
		var plaza=hamlets.art.lanes.arrival(i)
		g.player.position=plaza.pos
		g.yaw=plaza.yaw
		g.pitch=plaza.pitch
		g.notice(NAMES[i]+"    /    沿街找当地人    ·    9 找工坊    ·    M 接 N 切换新境",4.8)
	elif Air.entry(i):
		var landing=airways.arrival(i-Air.FIRST)
		g.player.position=landing.pos
		g.yaw=landing.yaw
		g.pitch=landing.pitch
	elif i in [14,15] or (i in relay.desks and i<23):
		var entry=relay.arrival(i)
		g.player.position=entry.pos
		g.yaw=entry.yaw
		g.pitch=entry.pitch
		g.notice(relay.LOCAL[i][2]+"   /   E 找居民补给或接信    ·    J 驻站簿",4.)
	elif i==23:
		g.player.position=point(23)
		g.yaw=-2.769
		g.pitch=-.059
		g.notice("白鹿河谷    /    过桥右手边有红信箱   ·   M 再按 R 看步道图   ·   T 相机   ·   G 建前哨",5.)
	elif i==24:
		var entry=lookout.arrival()
		g.player.position=entry.pos
		g.yaw=entry.yaw
		g.pitch=entry.pitch
		g.notice("林火瞭望站    /    沿木梯上楼    ·    推开绿门，去西窗修理电台",5.)
	elif i>=20:g.notice("走近探索地点，按 E 互动。完成探索可升级护卫。",4.)
	else:g.notice("接入中继站后可补给、返回和重读电文",3.)
	g.arms.visible=true
	g.update_cam()
	g.banner_time=0
	radio_t=0
	spawn_cd=6.
	locate()
	g.save()

func gate(i):
	if open_gate>=0:
		g.gates[open_gate].position.y=0
		g.update_gate(open_gate)
	open_gate=i
	if i>=0:
		g.gates[i].position.y=3.38
		g.gates[i].get_child(0).set_deferred("disabled",true)
		g.sound("metal",-3,.65)

func edge():return maxf(absf(g.player.position.x),absf(g.player.position.z))

func at_gate():
	if g.fighting or g.camp.field.active or g.building or g.player.position.y>=3.15:return false
	var i=g.closest()
	return absf(edge()-80)<6.5 and absf(g.player.position.dot(g.DIR[(i+1)%4]))<3.5

func interact():
	if at_gate() and open_gate==-1:
		var i=g.closest()
		if not enabled and g.gate_hp[i]<g.maxgate():
			g.repair(i)
			return true
		enter()
		gate(i)
		g.notice(g.N[i]+"已开启    越过防线后门将自动落锁")
		return true
	if not enabled:return false
	if not riding() and (academy.interact() or east.interact() or isles.interact() or rescue.interact() or hamlets.interact() or threat.search() or road.interact() or (neighbors.interact()) or studio.interact() or stays.interact() or alpine.interact() or (southtown and southtown.interact()) or relay.interact() or airways.interact() or wayhouse.interact() or lookout.interact() or mail.interact() or ferry.interact() or hollow.interact() or hearth.interact() or pilgrimage.interact()):
		binoculars=false
		return true
	if flight.interact() or boat.interact() or wildlife.interact() or bastion.interact():
		binoculars=false
		return true
	if near_fire():
		camp_action()
		return true
	if close_beacon():
		connect_station(nearest)
		return true
	g.notice("靠近中继站、坐骑、飞机、营火或物资再互动")
	return true


func action(s):
	g.sound("click",-6)
	if enabled and g.page=="atlas" and east.atlas.link(s):return
	if enabled and s.begins_with("wild_book"):
		hamlets.book.choose(s)
		return
	if s.begins_with("wild_chart") and enabled:
		mail.action(s)
		return
	match s:
		"wild_lights","wild_lights_dot_0","wild_lights_dot_1","wild_lights_dot_2":
			if enabled:
				mail.chart_open=false
				isles.chart=not isles.chart
		"wild_light_0","wild_light_1","wild_light_2":
			if enabled:isles.choose(int(s.get_slice("_",2)))
		"wild_cabin","wild_river","wild_south","wild_west","wild_islands","wild_highroad","wild_east","wild_lake","wild_port","wild_academy","wild_sun":
			if g.page in ["home","journey"] and not g.playing:
				var resume=g.slot_exists(slot())
				await g.reset_game("range_load" if resume else "range")
				if not resume:hour={"wild_sun":15.6,"wild_academy":17.34,"wild_lake":15.85,"wild_port":16.33,"wild_east":14.37,"wild_highroad":16.72,"wild_islands":17.46,"wild_river":16.14,"wild_west":15.38,"wild_south":16.85}.get(s,17.93)
			travel({"wild_sun":301,"wild_academy":Academy.ID,"wild_lake":234,"wild_port":241,"wild_east":201,"wild_highroad":41,"wild_islands":Isles.FIRST,"wild_river":23,"wild_west":28,"wild_south":25}.get(s,19))
		"wild_start":
			g.reset_game("range_load" if g.slot_exists(slot()) else "range")
			if not enabled:travel(1)
		"wild_open":open_map()
		"wild_job":
			if enabled and rescue.host>=0:
				rescue.chart=not rescue.chart
				isles.chart=false
				mail.chart_open=false
		"wild_return":
			if enabled and rescue.chart:rescue.return_trip()
		"wild_home":travel(0)
		"wild_house":travel(-2)
		"wild_guest":travel(-4)
		"wild_plane":travel(1)
		"wild_wall":travel(12)
		"wild_warp":
			if fast_link(viewed) or g.cheats[2]:travel(viewed)
		"wild_set":
			if enabled:
				east.atlas.destination=-1
				east.atlas.world.pin=Vector2.INF
				east.walks.goal=-1
			selected=-1 if selected==viewed else viewed
			if enabled:mail.guide=-1
			g.menu("")
			g.notice("已取消航点" if selected==-1 else "目的地    /    "+NAMES[selected])
		"wild_log":
			logtab=not logtab
			fish_log=false
		"wild_fish":fish_log=not fish_log
		"wild_music":soundtrack=not soundtrack
		"wild_weather":weather.cycle()
		"wild_rest":
			g.menu("")
			rest()
		_:
			if s.begins_with("wild_select_") or s.begins_with("wild_dot_"):
				viewed=int(s.get_slice("_",2))
				logtab=false

func override_action(s):
	match s:
		"map","shelter":
			if s=="map":open_map()
			else:travel(0)
			return true
		"rush":
			g.menu("")
			if riding() or in_battle():
				g.notice("请在开阔处步行时呼叫尸潮")
			else:spawn_pack(22,true)
			return true
		"clear":
			for system in [bastion,wildlife]:
				for z in system.targets.duplicate():
					if system==wildlife and not z.mutant:continue
					system.hit(z,50000,true,true)
		"next":
			g.notice("请先回到北岸城内")
			return true
	return false

func motion(rel):
	if east and east.passage and east.passage.active:
		east.passage.motion(rel)
		return true
	if east and east.cycle and east.cycle.moving:
		east.cycle.mouse(rel)
		return true
	if east and east.traffic.active:
		east.traffic.motion(rel)
		return true
	if southtown and southtown.active:
		southtown.mouse(rel)
		return true
	if bike.active:
		bike.mouse(rel)
		return true
	if fish.active:return true
	if boat.active:
		boat.mouse(rel)
		return true
	if flight.active:
		flight.mouse(rel)
		return true
	if wildlife.riding:
		wildlife.mouse(rel)
		return true
	return false

func key(code):
	if enabled and g.page=="" and hamlets.leisure.active():return hamlets.leisure.key(code)
	if enabled and hamlets.busy:return hamlets.key(code)
	if enabled and hollow.key(code):return true
	if enabled and hearth.tea.seated and g.page=="" and code in [KEY_M,KEY_F9,KEY_F10,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6]:hearth.tea.stop()
	if code in [KEY_F9,KEY_F10] and g.page in ["","war","map","atlas","pause"]:
		if g.fighting or g.camp.field.active:
			g.notice("请先完成防守或撤回外勤")
			return true
		g.action("wild_plane" if code==KEY_F9 else "wild_wall")
		return true
	if g.page=="atlas" and enabled:
		if hamlets.book.active:return hamlets.book.key(code)
		if east.atlas.key(code):return true
		if code==KEY_9:
			hamlets.book.open()
			return true
		if code==KEY_J and rescue.host>=0:
			action("wild_job")
			return true
		if rescue.chart:
			if code==KEY_ENTER:
				action("wild_return")
				return true
			if code in [KEY_D,KEY_R,KEY_H,KEY_S,KEY_W,KEY_A,KEY_N]:rescue.chart=false
		if code==KEY_D:
			action("wild_lights")
			return true
		if isles.chart and code!=KEY_M:
			if code>=KEY_1 and code<=KEY_3:isles.choose(code-KEY_1)
			return true
		if code==KEY_H and stays.valid_home():
			travel(-4)
			return true
		if code in [KEY_S,KEY_W,KEY_A,KEY_N]:
			mail.chart_open=false
			logtab=false
			if code==KEY_S:viewed=viewed+1 if 25<=viewed and viewed<27 else 25
			if code==KEY_W:viewed=viewed+1 if 28<=viewed and viewed<30 else 28
			if code==KEY_N:viewed=viewed+1 if 35<=viewed and viewed<50 else 35
			if code==KEY_A:viewed=viewed+1 if 31<=viewed and viewed<34 else 31
			return true
		if code==KEY_ENTER:
			action("wild_warp")
			return true
		if code==KEY_R:
			action("wild_chart_out" if mail.chart_open else "wild_chart")
			return true
		if mail.chart_open and code in [KEY_LEFT,KEY_RIGHT]:
			action("wild_chart_prev" if code==KEY_LEFT else "wild_chart_next")
			return true
	if g.page=="atlas" and code==KEY_M:
		g.menu("")
		return true
	if not enabled:return false
	if code==KEY_M:
		open_map()
		return true
	if code in [KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6] and g.page in ["","atlas","pause"]:
		travel(0)
		return enabled or code==KEY_F5
	if code==KEY_T:
		if g.page=="":
			if riding():open_map()
			else:
				wayhouse.cancel()
				lookout.stop()
				photo.open()
		return true
	if code in [KEY_F8,KEY_TAB]:return false
	if g.page!="":return false
	if code==KEY_E and threat and threat.safety.aid():return true
	if sunroad.key(code):return true
	if academy.key_field(code):return true
	if east.key(code):return true
	if transit():
		if code==KEY_E:
			if alpine.active:alpine.interact()
			else:southtown.interact()
		return true
	if isles.key(code):return true
	if hamlets.key(code):return true
	if hearth.tea.key(code):return true
	if (bike.active or not riding()) and bike.key(code):return true
	if code==KEY_J and not riding() and stays.inside:return stays.plans()
	if code==KEY_J and not riding() and relay.ledger.offer():return true
	if code==KEY_J and not riding() and hearth.protected(g.player.position):
		road.toggle()
		return true
	if flight.active:
		if code==KEY_E:flight.interact()
		else:flight.key(code)
		return true
	if boat.active:
		if code==KEY_E:boat.interact()
		else:boat.key(code)
		return true
	if fish.active:
		if code in [KEY_Y,KEY_E]:fish.stop()
		return true
	if lookout.scanning and code not in [KEY_N,KEY_E]:
		lookout.stop()
		return true
	if ferry.timber(g.player.position) and code in [KEY_B,KEY_X,KEY_Y,KEY_G,KEY_Z]:
		g.notice("渡口需留出通道，请先走到岸上")
		return true
	if not wildlife.riding and wayhouse.key(code):return true
	if code==KEY_Y and not wildlife.riding:
		fish.start_cast()
		return true
	if wildlife.key(code):
		binoculars=false
		return true
	if wildlife.riding:return true
	if wayhouse.on_deck(g.player.position) and code in [KEY_B,KEY_X,KEY_Z]:
		g.notice("请先走下木坡，再操作营火、哨戒炮或手雷")
		return true
	if hollow.inside_now and code in [KEY_B,KEY_X,KEY_Z]:
		g.notice("这里是地下水文站，先到洞外空旷处")
		return true
	if code==KEY_X:
		outpost.deploy()
		return true
	if code==KEY_B and hearth.protected(g.player.position):
		if hearth.trades.room>=0:hearth.trades.plans()
		else:g.menu("watch")
		return true
	if code==KEY_Q and not in_battle():
		outpost.toggle_escort()
		return true
	if indoor() and code in [KEY_Z,KEY_C,KEY_V]:
		g.notice("镇内已收起武器")
		return true
	if bastion.key(code):
		binoculars=false
		return true
	match code:
		KEY_L:
			threat.lure()
			return true
		KEY_U:
			if not rivers.collect() and not weather.draw_water():g.notice("剧情或远行模式下，可在营火旁从集水桶装水")
			return true
		KEY_N:
			binoculars=not binoculars
			g.burst=0
			g.arms.visible=not binoculars
			return true
		KEY_B:
			make_camp()
			return true
		KEY_Q,KEY_G:
			g.notice("M   选择目的地    /    F5   回城布防     F10   赴长垣守夜")
			return true
		KEY_V:
			melee()
			return true
	return false

func fast_link(index):
	# Staffed entry points and an addressed letter give first-time passage.
	# Discovery XP still belongs to an actual arrival or a flyover.
	return index in found or index in [2,19] or index>=23 or (enabled and relay and relay.parcel==index)

func open_map():
	if enabled:
		hamlets.book.active=false
		rescue.chart=false
		isles.chart=false
		isles.close()
		mail.chart_open=false
		mail.fresh=false
		east.atlas.active=false
		if east.here():east.atlas.show(true)
	viewed=selected if selected>=0 else (nearest if enabled else 1)
	logtab=false
	fish_log=false
	if enabled:east.atlas.world.present()
	g.menu("atlas")

func journal_animal(kind,mutant,hunted):
	if not fauna.has(kind):
		fauna[kind]=0
		g.points(50)
		g.notice("图鉴   /   "+kind+"    首次记录   +50 XP",3.1)
		if fauna.size()==6:
			g.skill_pts+=3
			g.warning("万物生息    /    图鉴收集完成     +3 技能点")
	if hunted:fauna[kind]+=1

func near_fire():
	return tent_pos!=null and g.player.position.distance_to(tent_pos)<4.5

func close_beacon():
	return places.beacons.has(nearest) and g.player.position.distance_to(places.beacons[nearest])<4.7

func connect_station(i):
	if not i in linked:
		linked.append(i)
		g.scrap+=60
		g.kits+=1
		g.points(64)
		g.sound("rank",-5)
		for a in 4:g.ammo[a]+=[40,10,12,22][a]
		if g.camp.enabled:
			g.camp.d.food+=3
			g.camp.d.med+=1
		if linked.size()%4==0:
			g.skill_pts+=1
			g.warning("信号成网    /    技能点  +1")
		g.notice("信号已接通    +60 零件    +1 医疗包    +84 弹药    +64 XP",3.8)
		g.save()
	else:
		if rest_cd<=0:rest()
		else:g.notice("中继站    /    物资将在 %d 秒后补齐"%ceili(rest_cd))
	radio=NAMES[i]+"\n"+LORE[i]
	radio_t=8.5

func camp_action():
	if fish.creel<1:
		rest()
		return
	var gain=fish.cook()
	g.sound("ping")
	g.notice("烤鱼出炉   /   "+("社区口粮 +%d"%gain if g.camp.enabled else "医疗包 +%d"%int(gain/2)))
	g.save()

func make_camp():
	if near_fire():
		camp_action()
		return
	if land.apron(g.player.position.x,g.player.position.z) or in_battle() or in_water or rivers.depth>.01 or rivers.standing_on_bridge(g.player.position) or not g.player.is_on_floor() or edge()<223.:
		g.notice("请在远离战场的平地上扎营")
		return
	var p=g.player.position+Vector3.FORWARD.rotated(Vector3.UP,g.yaw)*2.65
	p.y=height(p.x,p.z)
	if hollow.zone(p) or p.y< -7. or maxf(rivers.wet_level(p),westalpine.wet_level(p))>p.y-.09 or wayhouse.on_deck(p) or abs(p.y-g.player.position.y)>.46 or land.slope(p.x,p.z).y<.945 or g.ray(g.player.position+Vector3.UP,(p-g.player.position).normalized(),3.9):
		g.notice("前方坡度太陡或有遮挡")
		return
	if not g.spend(25):return
	if is_instance_valid(tent):tent.queue_free()
	tent_pos=p
	tent=places.campfire(p)
	weather.basin()
	g.sound("place")
	g.notice("点燃营火    /    E  休整 6 小时并取暖",4.7)
	g.save()

func rest(method="围炉休整"):
	if rest_cd>0:
		g.notice("还需 %d 秒才能再次休息"%ceili(rest_cd))
		return
	if riding() or in_battle() or g.hurt>0:
		g.notice("危险还没有解除")
		return
	for z in g.swarm.live:
		if z.pos.distance_to(g.player.position)<35:
			g.notice("附近有感染者，请先肃清")
			return
	for z in wildlife.targets:
		if z.mutant and z.pos.distance_to(g.player.position)<30:
			g.notice("有野兽在附近徘徊")
			return
	if g.camp.enabled:
		if not g.cheats[2] and g.camp.d.food<1:
			g.notice("营地需要 1 份口粮")
			return
		if not g.cheats[2]:g.camp.d.food-=1
		g.camp.d.bleed=false
		g.camp.d.hunger=minf(100,g.camp.d.hunger+22.)
		g.camp.d.thirst=minf(100,g.camp.d.thirst+25.)
	weather.rest(6.)
	advance(6.)
	rest_cd=20.
	g.health=g.maxhp()
	g.stamina=100
	cold=0.
	g.sound("ping",-3,.94)
	g.notice(method+"六小时    /    生命、体力已恢复     "+time_text())
	g.save()

func melee():
	if melee_cd>0 or g.camp.packs.timer>0:return
	binoculars=false
	melee_cd=.65
	g.shot_time=.43
	g.burst=0
	g.reload_time=0
	g.arms.kick=1.45
	var pos=g.cam.global_position
	var dir=-g.cam.global_basis.z
	var impact=g.ray(pos,dir,2.6)
	var best=pos.distance_to(impact.position) if impact else 2.6
	var sel
	var group
	for system in [bastion,wildlife,g.swarm]:
		for z in (system.targets if system!=g.swarm else system.live):
			var torso=z.pos+Vector3.UP*z.height*.62-pos
			var parry=z.get("wind",0.)>0.
			if torso.length()>best+.32 or dir.dot(torso.normalized())<(.16 if parry else .64):continue
			if g.ray(pos,torso.normalized(),maxf(.01,torso.length()-.27)):continue
			best=torso.length()
			sel=z
			group=system
	if sel and group==g.swarm and threat.ambush(sel):
		threat.strike(sel)
		return
	g.sound("metal",-7,1.43)
	if sel:
		group.hit(sel,85.,false)
		if group==g.swarm and sel.hp>0.:threat.block(sel)

func raycast(a,dir,depth):
	var res=[]
	for owner in [wildlife,bastion]:
		for z in owner.targets:
			var h=z.height
			var along=(z.pos+Vector3.UP*h*.5-a).dot(dir)
			if along< -h or along>depth+h:continue
			var animal=owner==wildlife
			var centers=[z.head_pos,z.body_pos,z.tail_pos] if animal else [z.pos+Vector3.UP*h*.879,z.pos+Vector3.UP*h*.65,z.pos+Vector3.UP*h*.412,z.pos+Vector3.UP*h*.175]
			for index in centers.size():
				var rad=(z.head_radius if index==0 else z.radius) if animal else h*(.143 if index==0 else .207)
				var center=centers[index]
				var length=(center-a).dot(dir)
				if length<.03 or length>=depth+rad:continue
				var perpendicular=(a+dir*length).distance_squared_to(center)
				if perpendicular>=rad*rad:continue
				var first=maxf(0.,length-sqrt(rad*rad-perpendicular))
				if first>depth:continue
				depth=first
				res=[z,depth,index==0,owner]
	return res

func splash(pos,r,power):
	for system in [wildlife,bastion]:
		for z in system.targets.duplicate():
			var distance_m=z.pos.distance_to(pos)
			if distance_m<=r:system.hit(z,power*(1-.62*distance_m/r),false,true)

func constrain():
	g.player.position=Bounds.clamp_position(g.player.position)
	var p=g.player.position
	var surface=maxf(rivers.wet_level(p),westalpine.wet_level(p))
	var entering=rivers.depth<.11
	rivers.depth=maxf(0.,surface-p.y)
	if rivers.depth>=.11 and entering:rivers.wake(p,1.55)
	# The bobbing motion may lift the capsule 3.6 cm; use a separate
	# shallower exit threshold so it doesn't alternate swimming and walking.
	in_water=rivers.depth>(.98 if in_water else 1.05) and surface-height(p.x,p.z)>1.04
	if in_water:
		g.player.position.y=surface-1.055+sin(g.clock_s*2)*.036
		g.player.velocity.y=0.
		g.player.velocity.x*=.94
		g.player.velocity.z*=.94
		g.stamina=maxf(0.,g.stamina-.11)

func advance(hours):
	hour+=hours
	if hour>=24:
		night_count+=1
		hour-=24.
func time_text():return "%02d:%02d"%[hour,int(hour*60.)%60]

func locate():
	distance=1e7
	var here=xy(g.player.position)
	for i in Terrain.SITES.size():
		var a=here.distance_to(Terrain.SITES[i])
		if a<distance:
			nearest=i
			distance=a
	if nearest not in found and distance<(135 if flight.active else 72):
		found.append(nearest)
		g.points(32)
		g.sound("ping",-4)
		g.warning("发现   /   "+NAMES[nearest]+"     +32 XP")
		if found.size()==NAMES.size():
			g.skill_pts+=4
			g.notice("环行北岸    /    全境勘测完成    +4 技能点")
		elif not flight.active and not wildlife.riding and nearest not in [12,14,15] and nearest<19:
			g.notice("寻找黄色天线，在中继站按 E 接通信号",4.)


func spawn_pack(n,forced=false):
	var p=g.player.position
	var dir=-g.cam.global_basis.z
	if edge()<104. and not forced:return
	var guarded=forced and relay.safe(p)
	var level=Risk.level(self,p)
	if level==0 and not forced:return
	var start=threat.strength()
	var wanted=mini(n,35-start)
	var count=0
	var heading=Vector3(dir.x,0,dir.z).normalized()
	if heading.length_squared()<.1:heading=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	# Try the camera-facing sector first. If it faces a cliff, coast or
	# protected camp, spend the remaining attempts on rings around it.
	for i in maxi(0,wanted*3):
		if count>=wanted:break
		var angle:float
		var radius:float
		if forced and i>=wanted*2:
			var j=i-wanted*2
			angle=(float(j)+.5)*2.399963
			radius=68.+22.*(j%3) if guarded else 26.+12.*(j%3)
		else:
			angle=randf_range(-1.15,1.15) if forced else randf()*TAU
			radius=randf_range(53.,84.) if guarded else randf_range(21.,38.)
		var q=p+heading.rotated(Vector3.UP,angle)*radius
		q.y=height(q.x,q.z)
		if p.distance_squared_to(q)>145.*145. or not threat.can_spawn(q):continue
		var kind=2 if count%10==6 else (1 if count%5 in [1,4] else 0)
		if not forced:
			if level==1:kind=0
			elif level>=3 and count==2:kind=2
			elif level==4 and count in [0,3]:kind=1
		threat.deploy(q,kind,forced)
		count+=1
	if count>0:threat.field_wait=31. if forced else Risk.WAIT[level]
	if forced:
		if wanted<=0:g.notice("附近已有尸群集结")
		elif count==0 and east.watch.ready():g.notice("金桂苑设有巡防    /    按 J 接手夜防，迎击墙外的尸群")
		elif count==0:g.notice("附近没有安全区以外的空地    /    离开驻地，面向开阔陆地再试")
		elif guarded:g.warning("外围接敌    /    感染者逼近驿站，哨机警戒中")
		else:g.warning("紧急接敌    /    感染者正在靠近")

func walkers(d):
	threat.step(d)
	spawn_cd-=d
	var p=g.player.position
	if spawn_cd<0.:
		spawn_cd=7.4
		if threat.field_wait<=0. and not (rescue.host>=0 and not rescue.taken and rescue.distance()<65.) and not riding() and not relay.safe(p) and threat.strength()==0 and not in_battle() and edge()>112. and not in_water and not hearth.protected(p) and not wayhouse.inside(p) and not hollow.inside_now:
			var reserved=nearest in [1,11,12,14,15] and distance<230.
			var level=Risk.level(self,p)
			var risk=lerpf(Risk.DAY[level],Risk.DARK[level],land.night)
			if g.run>.42:risk*=1.24
			if g.down(KEY_CTRL):risk*=.64
			if not reserved and level>0 and (randf()<risk or (edge()<202. and randf()<.68)):
				spawn_pack(randi_range(Risk.MINIMUM[level],Risk.MAXIMUM[level]))
	for z in g.swarm.live.duplicate():
		if not z.get("perimeter",false):threat.walk(z,d,p)

func step(d):
	advance(d/62.)
	rest_cd-=d
	radio_t-=d
	melee_cd-=d
	flight.step(d)
	airways.step(d)
	ridge.step(d)
	bike.tracks.tick(d)
	westalpine.step(d)
	alpine.step(d)
	if southtown:southtown.step(d)
	east.step(d)
	boat.step(d)
	isles.step(d)
	ferry.step(d)
	if not flight.active and not boat.active:
		if transit():pass
		elif east.cycle.moving:east.cycle.step(d)
		elif bike.active:bike.step(d)
		elif fish.active:fish.step(d)
		elif wildlife.riding:wildlife.ride_step(d)
		elif not hearth.tea.seated and not hamlets.leisure.active() and east.activities.sit.is_empty():g.move_player(d)
	if not riding() and open_gate>=0:
		if edge()>86 or edge()<73.8 or absf(g.player.position.dot(g.DIR[(open_gate+1)%4]))>6.1:
			gate(-1)
	if not riding() and edge()<74. and g.player.position.y<12.:
		leave()
		g.notice("回到北岸社区    /    T  指挥台     G  开始防守")
		g.save()
		return
	var p=g.player.position
	if g.cheats[0]:g.health=g.maxhp()
	g.districts.tick(d)
	if g.camp.enabled or g.camp.packs.timer>0.:g.camp.packs.step(d)
	locate()
	trees.step(p,flight.active and flight.agl>36.)
	wildlife.step(d)
	bastion.step(d)
	places.step(d)
	wayhouse.step(d)
	lookout.step(d)
	relay.step(d)
	hamlets.step(d)
	stays.step(d)
	rescue.step(d)
	walkers(d)
	hearth.step(d)
	watchwall.step(d)
	studio.step(d)
	neighbors.step(d)
	road.step(d)
	skyray.tick(d)
	pilgrimage.step(d)
	outpost.step(d)
	var freezing=hearth.trades.heat<=0. and weather.snow(p)>.69 and not near_fire() and not close_beacon() and not riding() and not hearth.protected(p) and not relay.safe(p) and not wayhouse.inside(p) and not lookout.sheltered() and not wildlife.blessed() and not pilgrimage.warm()
	cold=clampf(cold+d*(.72*(1.-.05*g.skills[10]) if freezing else -4.3),0.,100.)
	if cold>=100 and g.health>20:g.wound(1)
	land.light(hour,p.x,p.z,p.y,bastion.active)
	weather.tick(d)
	shoreline.step(d)
	atmosphere.step(d)
	rivers.step(d)
	riparian.step(d)
	avians.step(d)
	mail.step(d)
	hollow.step(d)
	academy.step(d)
	sunroad.step(d)
	photo.step(d)
	if g.health<=0 and east.guard.rescue.active:east.guard.rescue.leave("fall")
	if g.health<=0 and east.watch.active:east.watch.finish(false)
	if g.health<=0:
		g.health=g.maxhp()
		g.scrap=maxi(0,g.scrap-45)
		if g.camp.enabled:g.camp.d.bleed=false
		leave()
		g.sanctuary.home()
		g.warning("救援队已送你回城    /    遗失最多 45 零件")
		g.save()

func draw(u):
	var dark=Color("08161dd9")
	var here=g.player.position
	east.traffic.draw(u)
	if bike.active:bike.draw(u)
	if flight.active:flight.draw(u)
	if boat.active:boat.draw(u)
	isles.draw(u)
	if isles.panel>=0:return
	if lookout.scanning:
		lookout.draw(u)
		return
	if binoculars:
		u.draw_arc(Vector2(800,450),1020,0,TAU,170,Color("061116f8"),1342)
		u.draw_arc(Vector2(800,450),345,0,TAU,128,Color("9abeb075"),2.)
		for i in range(-12,13):
			u.box(800+15*i,450,1.3,11 if i%4==0 else 5,Color("152927ce"))
		var bird=avians.observed(g.cam)
		if wildlife.has_method("observed"):
			var track=wildlife.observed(g.cam)
			if track!="":bird=track
		if bird!="":u.txt(bird+"     /     T   切换相机",800,515,20,u.WHITE,u.cn,1,true)
		u.txt("N   收起望远镜    /    对准动物，保持稳定以记录",800,796,18,u.WHITE,u.cn,1,true)
		wildlife.draw(u)
		skyray.draw(u)
		return
	if fish.active:fish.draw(u)
	elif not flight.active and not boat.active:
		wildlife.draw(u)
		bastion.draw(u)
	var walking=not riding()
	var region=NAMES[nearest] if distance<176 else ("北境雪原" if here.z< -921 else ("南岸群岛" if here.z>1091 else ("红枫丘陵" if here.x< -310 else "青岚旷野")))
	var isle=isles.nearby()
	if isle>=0:region=Isles.NAMES[isle]
	if east.here():region=east.name_of_place()
	u.box(35,31,391,78,dark)
	var risk=Risk.level(self,here)
	if east.watch.active or east.guard.rescue.active:risk=4
	var signal_color=Color(Risk.PAINT[risk])
	u.box(35,31,3,78,signal_color)
	u.txt(region,54,65,23,u.WHITE)
	var sky="风雪" if bastion.active else weather.description(here,weather.now())
	u.txt(sky+"   第 %02d 天   "%night_count+time_text(),406,62,17,u.ASH,u.cn,2)
	u.txt(east.badge() if east.here() else "M   舆图  %02d / %02d    ·    O   守备    ·    图鉴  %d / 6"%[found.size(),NAMES.size(),fauna.size()],55,94,16,u.ASH)
	if walking and not indoor() and not in_battle() and not (east.watch.siren and east.here()):
		u.box(35,112,130,25,dark)
		for j in 4:
			u.box(45+j*8,120-j,5,9+j,signal_color if j<risk else Color("627774"))
		u.txt("安定区" if risk==0 else "风险  "+Risk.NAME[risk],82,130,15,signal_color)
	var compass=boat.yaw if boat.active else (g.yaw if not flight.active else flight.yaw)
	var heading=fposmod(-rad_to_deg(compass),360.)
	for j in range(-5,6):
		var a=floori(heading/10.)+j
		var x=800+(a*10.-heading)*4.7
		if a%9==0:u.txt(["北","东","南","西"][posmod(int(a/9.),4)],x,52,19,u.AMBER,u.cn,1,true)
		elif a%3==0:u.txt(str(posmod(a*10,360)),x,52,16,u.WHITE,u.nums,1,true)
		else:u.box(x,43,1.4,7,u.WHITE)
	u.tri(Vector2(800,63),0,u.AMBER,5)
	if east.atlas.world.guide(u,here,heading):pass
	elif east.pin(u,here,heading):pass
	elif mail.guide!=-1:mail.draw_pin(u,here,heading)
	elif selected!=-1:
		var diff=Terrain.SITES[selected]-xy(here)
		var bearing=wrapf(rad_to_deg(atan2(diff.x,-diff.y))-heading,-180.,180.)
		var x=800+clampf(bearing,-50,50)*4.7
		u.draw_circle(Vector2(x,65),5,u.GREEN)
		u.txt(("<  " if bearing< -50 else "")+NAMES[selected]+"    %d m"%int(diff.length())+("   >" if bearing>50 else ""),x,89,17,u.GREEN,u.cn,1,true)
	if g.banner_time>0:
		# The rescue panel uses the top centre down to y=199.
		var notice_y=210 if east.guard.rescue.active else 111
		u.box(515,notice_y,570,46,dark)
		u.txt(g.banner,800,notice_y+31,20,u.WHITE,u.cn,1)
	if flight.active and flight.grounded:
		u.txt("M  选择航点     ·     起飞后按 Q 巡航",1557,61,18,u.WHITE,u.cn,2,true)
	if east.passage.active:east.passage.draw(u)
	elif transit() and not east.traffic.active:
		var riding_text=alpine.prompt() if alpine.active else southtown.prompt()
		if not riding_text.is_empty():
			u.box(350,792,900,56,dark)
			u.txt(riding_text,800,828,20,u.WHITE,u.cn,1)
	rescue.draw(u)
	if not walking:return
	hamlets.draw(u)
	if hamlets.busy or hamlets.leisure.active():return
	wayhouse.draw(u)
	hearth.trades.buffs(u)
	if hearth.protected(here):
		hearth.draw(u)
		var line=neighbors.prompt()
		if bike.nearby():line="E    骑上雨燕     /     I    整理货箱"
		if not line.is_empty():
			var width=maxf(426.,u.cn.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+66.)
			u.box(800.-width*.5,477,width,42,dark)
			u.txt(line,800,505,18,u.GREEN,u.cn,1)
		road.draw(u)
		skyray.draw(u)
		return
	relay.draw(u)
	stays.draw(u)
	pilgrimage.draw(u)
	outpost.badge(u)
	threat.draw(u)
	sunroad.hud(u)
	if east.here():
		east.hud(u)
		academy.lore.outdoor(u)
	if g.ads:return
	u.box(1328,31,237,78,dark)
	u.txt("零件    %s"%("∞" if g.cheats[2] else str(g.scrap)),1345,63,18,u.AMBER)
	u.txt("海拔  %d m"%int(here.y+8),1547,62,16,u.ASH,u.cn,2)
	u.txt("8 摩托   0 饭盒   T 相机   G 建造" if east.here() else "8 摩托   9 工坊   T 相机   0 饭盒",1341,94,14,u.WHITE)
	if cold>0.:
		u.box(1328,118,237,58,dark)
		u.txt("失温风险   /   B   生火",1345,146,16,u.WHITE)
		u.bar(1345,157,202,4,cold*.01,Color("79d9ff") if cold<78 else u.RED)
	if radio_t>0:
		u.box(1116,200,449,141,Color("07171df2"))
		var lines=radio.split("\n")
		u.txt("电台摘录     /     "+lines[0],1136,238,19,u.AMBER)
		u.txt(lines[1],1136,278,17,u.WHITE)
		u.txt(lines[2],1136,307,17,u.WHITE)
	if g.camp.enabled:
		var data=g.camp.d
		if data.bleed or data.thirst<20 or data.hunger<20:
			u.box(35,657,330,40,dark)
			u.txt("流血   H 处理伤口" if data.bleed else "补给不足    I 补充饮食",55,684,18,u.RED)
		if g.camp.packs.timer>0:
			u.txt("正在使用物品    %.1f s"%g.camp.packs.timer,800,527,19,u.WHITE,u.cn,1,true)
	var tip="E    骑上雨燕     /     I    整理货箱" if bike.nearby() else wayhouse.prompt()
	if tip.is_empty():tip=east.prompt()
	if tip.is_empty():tip=hamlets.leisure.prompt()
	if tip.is_empty():tip=stays.prompt()
	if tip.is_empty():tip=alpine.prompt()
	if tip.is_empty() and southtown:tip=southtown.prompt()
	if tip.is_empty():tip=relay.prompt()
	if tip.is_empty() and airways.desk()>=0:tip="E    "+airways.prompt()
	if tip.is_empty():tip=mail.prompt()
	if tip.is_empty():tip=ferry.prompt()
	if tip.is_empty():tip=hollow.prompt()
	if tip.is_empty():
		var station=lookout.prompt()
		if not station.is_empty():tip="E    "+station
	if tip!="" and not g.ads:
		var width=maxf(410.,u.cn.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42.)
		u.box(800.-width*.5,477,width,42,dark)
		u.txt(tip,800,505,18,u.GREEN,u.cn,1)
		return
	if rivers.depth>.0 and rivers.depth<1.03 and here.y> -7.9 and g.camp.enabled:tip="U   装取溪水    ·    Y   溪钓虹鳟" if fish.near()==23 else "U    装取溪水    /    饮用前先净化"
	elif near_fire():tip="E    烹制渔获   × %d"%fish.creel if fish.creel else "E    围炉休息 6 小时"
	elif boat.nearby():tip=boat.prompt()
	elif fish.near()!=-1:tip=("Y    溪钓虹鳟" if fish.near()==23 else "Y    抛竿钓鱼")+"    /    鱼篓 %d"%fish.creel
	elif flight.nearby():tip="E    登上侦察机    /    海燕 709"
	elif close_beacon():tip="E    "+("收听电文并休息" if nearest in linked else "接通中继站    /    领取补给")
	elif at_gate() and open_gate<0:tip="E    打开外城门"
	elif places.beacons.has(nearest) and distance<85.:
		var where=places.beacons[nearest]+Vector3.UP*3.7
		var pt=g.cam.unproject_position(where)-u.origin
		if not g.cam.is_position_behind(where) and pt.x>185 and pt.x<1350 and pt.y>174 and pt.y<613 and not in_battle():
			u.txt("中继站   %d m"%int(here.distance_to(where)),pt.x,pt.y,16,u.GREEN if nearest in linked else u.AMBER,u.cn,1,true)
	if tip!="":
		u.box(595,477,410,42,dark)
		u.txt(tip,800,505,18,u.GREEN,u.cn,1)
	if near_fire() and g.camp.enabled:
		u.box(595,520,410,39,dark)
		var bottles=floori(weather.filled)
		var text="U    装取生水    ·    %d / 3 瓶"%bottles if bottles else "雨水收集桶    ·    首瓶 %d%%"%floori(weather.filled*100.)
		u.txt(text,800,546,17,u.WHITE,u.cn,1)

func map_panel(u):
	if enabled and east.atlas.world.shown_now():
		east.atlas.draw(u)
		return
	if enabled and hamlets.book.active:
		hamlets.book.draw(u)
		return
	if enabled and rescue.chart and rescue.host>=0:
		rescue.draw_chart(u)
		return
	if enabled and isles.chart:
		isles.draw_chart(u)
		return
	if enabled and mail.chart_open:
		mail.draw(u)
		return
	var bg=Color("09181df8")
	var bright=u.GREEN
	var ink=u.INK
	var left=140
	var top=107
	var w=717
	var scale=w/Bounds.SPAN
	var center=Vector2(left,top)-Bounds.ATLAS_ORIGIN*scale
	u.box(108,42,1384,818,bg)
	u.box(108,42,1384,3,u.AMBER)
	u.txt("北 岸 全 境",140,86,25,u.WHITE)
	if enabled:
		u.btn("wild_book","邻里手艺簿",295,54,172,42,false,"9",17)
		u.btn("wild_estuary","东南舆图",480,54,157,42,false,"E",17)
	u.txt("勘测 %02d/%02d  ·  中继 %02d/15"%[found.size(),NAMES.size(),linked.size()-1],857,82,14,u.ASH,u.cn,2)
	u.draw_texture_rect(atlas,Rect2(left,top,w,w),false)
	if rivers:rivers.map_line(u,center,scale)
	var fort_line=PackedVector2Array()
	var rail=PackedVector2Array()
	for x in range(int(Bounds.WEST),int(Bounds.EAST)+1,24):
		fort_line.append(center+Vector2(x,preload("res://scripts/ridgewall.gd").line(x))*scale)
	for x in range(-536,749,24):rail.append(center+Vector2(x,preload("res://scripts/south_grade.gd").axis(x))*scale)
	u.draw_polyline(fort_line,Color("101921ce"),4.7,true)
	u.draw_polyline(fort_line,Color("ebcf99"),1.87,true)
	u.draw_polyline(rail,Color("652a25"),4.,true)
	u.draw_polyline(rail,Color("ff9361"),1.84,true)
	for x in preload("res://scripts/ridgewall.gd").GATES:
		var pos=center+Vector2(x,preload("res://scripts/ridgewall.gd").line(x))*scale
		u.draw_rect(Rect2(pos-Vector2.ONE*4.,Vector2.ONE*8.),bright)
	for i in 9:
		u.box(left+i*w/8.,top,1,w,Color("c2efe51c"))
		u.box(left,top+i*w/8.,w,1,Color("c2efe51c"))
	u.border(left,top,w,w,Color("d1e4d678"))
	for i in Isles.CENTRES.size():
		var island=center+Isles.CENTRES[i]*scale
		u.draw_circle(island,Isles.RADII[i]*scale,Color("618574"))
		u.draw_circle(island,3.5,bright if enabled and isles.lit(i) else u.AMBER)
		if enabled:u.active["wild_lights_dot_"+str(i)]=Rect2(island-Vector2(10,10),Vector2(20,20))
	var player_pt=center+xy(g.player.position)*scale
	var target=center+Terrain.SITES[viewed]*scale
	u.draw_dashed_line(player_pt,target,Color("102022b0"),3.6,7.)
	u.draw_dashed_line(player_pt,target,u.AMBER,1.7,7.)
	u.draw_arc(target,14,0,TAU,33,u.AMBER,2.4,true)
	# Leader lines go under every marker so a neighbouring stop always
	# has an unobstructed label and its own click target.
	for i in NAMES.size():
		var pt=center+Terrain.SITES[i]*scale
		var offset=LABELS[i]
		if offset.length()<28.:continue
		var shade=u.AMBER if i==viewed else Color("faeadf")
		u.draw_line(pt,pt+offset,Color("0a191ce8"),3.4,true)
		u.draw_line(pt,pt+offset,shade,1.14,true)
	for i in NAMES.size():
		var pt=center+Terrain.SITES[i]*scale
		var chosen=i==viewed
		var color=u.AMBER if chosen else (bright if i in found else u.WHITE)
		var label=pt+LABELS[i]
		var wide=NAMES[i].length()*15+12
		if label.x+wide*.5>left+w:label.x=left+w-wide*.5-4.
		if label.x-wide*.5<left:label.x=left+wide*.5+4.
		var rect=Rect2(label-Vector2(wide*.5,11),Vector2(wide,22))
		var marker=Rect2(pt-Vector2(7,7),Vector2(14,14))
		var hover=rect.has_point(u.mouse) or marker.has_point(u.mouse)
		u.active["wild_select_"+str(i)]=rect
		u.active["wild_dot_"+str(i)]=marker
		u.draw_circle(pt,7.2,Color("0a191cf8"))
		u.draw_circle(pt,5.1 if chosen else 3.47,color)
		u.draw_rect(rect,u.AMBER if chosen or hover else Color("0c1b20db"))
		u.txt(NAMES[i],label.x,label.y+5,15,ink if chosen or hover else color,u.cn,1)
	if enabled and wayhouse.built:
		var hut=center+xy(wayhouse.origin)*scale
		u.draw_circle(hut,12.,ink)
		u.draw_colored_polygon(PackedVector2Array([hut+Vector2(-8.,-1.),hut+Vector2(0.,-8.),hut+Vector2(8.,-1.)]),u.AMBER)
		u.draw_rect(Rect2(hut+Vector2(-5.,-1.),Vector2(10.,7.)),u.AMBER)
		u.draw_rect(Rect2(hut+Vector2(-1.,2.),Vector2(3.,4.)),ink)
	if enabled and rescue.host>=0:
		var dest=center+xy(rescue.destination())*scale
		u.draw_dashed_line(player_pt,dest,Color("09171df0"),4.5,5.)
		u.draw_dashed_line(player_pt,dest,rescue.TONE,2.,5.)
		rescue.ring(u,dest,11.)
	u.draw_circle(player_pt,11,ink)
	u.tri(player_pt,-g.yaw,Color("ffede1"),8.5)
	u.box(158,790,136,24,bg)
	u.box(166,801,500*scale,2,u.WHITE)
	u.txt("500 m",285,808,14,u.WHITE,u.nums,2)
	if enabled and stays and stays.valid_home():
		u.btn("wild_guest","回 "+stays.rooms[stays.lodged].title,396,765,265,45,false,"H",17)
	if enabled:u.btn("wild_lights","三岛海图",158,738,166,46,false,"D",17)
	if enabled:u.btn("wild_chart","白鹿步道",674,764,166,46,viewed in [23,24],"R",17)
	u.btn("wild_log","返回地点" if logtab else "图鉴  /  旅行手册",896,60,214,42,false,"",18)
	u.btn("wild_music","配乐  开" if soundtrack else "配乐  关",1122,60,127,42,false,"",17)
	u.btn("resume","继续游戏",1261,60,195,42,false,"M",18)
	if logtab and enabled:u.btn("wild_fish","动物图鉴" if fish_log else "渔获图鉴",1288,124,167,44,false,"",18)
	if logtab and enabled and fish_log:
		fish.journal(u)
	elif logtab:
		u.txt("野外手记",896,161,31)
		for i in 6:
			var label=ANIMALS[i]
			var ok=fauna.has(label)
			var x=896+i%2*287
			var y=190+floori(i/2.)*53
			u.box(x,y,272,45,u.MUTED)
			u.txt(label if ok else "未记录",x+16,y+30,18,bright if ok else u.ASH)
			u.txt("采集 × %d"%fauna[label] if ok else ["山麓","松风机场","森林","北境","雪山","高地"][i],x+255,y+29,16,u.ASH,u.cn,2)
		var tips=["N    举起望远镜，瞄准动物 0.65 秒收录图鉴。","E    处理猎物。带上口粮，机场东面有野马。","P    呼唤已驯坐骑。骑乘时 Shift 疾驰，空格下马。","B    用 25 零件点燃营火。靠近按 E 温暖身体。","V    近身枪托攻击。冰原上留意体温和饥渴。","W   滑跑起飞。升空后 Q 巡航至所选地点。","按住右键侦察。B 空投医疗箱，G 自动返航。","J    响应长垣烽火，K 点燃壕沟，L 召唤炮击。"]
		tips[3]="8    呼叫越野摩托，E 骑行，Shift 加速，I 打开货箱。"
		tips[4]="X    架设与收回哨戒炮。Q    切换护卫无人机。"
		if enabled:tips.append("Y    栈桥钓鱼     /     鱼篓 %d    ·    渔获图鉴 %d / %d"%[fish.creel,fish.records.size(),fish.CATCH.size()])
		tips.append("G    前哨选址或搬迁     Q 旋转     E 建造     G 取消")
		tips.append("T    野外相机     左键快门     Tab 打开本地相册")
		for i in tips.size():u.txt(tips[i],896,377+i*25,17,u.WHITE)
	else:
		var ok=viewed in found
		u.txt("第 %02d 天     /     "%night_count+time_text()+"      ·      距离  %d m"%int(xy(g.player.position).distance_to(Terrain.SITES[viewed])),898,155,18,u.ASH)
		u.txt(NAMES[viewed],893,219,40,u.WHITE)
		u.txt("已抵达" if ok else "待勘测",1456,215,18,bright if ok else u.AMBER,u.cn,2)
		u.box(898,247,556,1,u.LINE)
		var log=LORE[viewed] if viewed in linked or viewed in [12,14,15] or viewed>=19 else "靠近当地的黄色天线，接通中继站。\n值班员留下了一封给返乡者的电报。"
		var heading="守望电台    /    %02d"%viewed
		if enabled and viewed>=35:
			var craft=hamlets.sites[viewed].info
			heading=craft[0]+"    ·    "+craft[1]+"   /   "+craft[2]
		if enabled and viewed<35 and relay.LOCAL.has(viewed):
			var crew=relay.LOCAL[viewed]
			heading=crew[2]+"    ·    "+crew[0]+" 和 "+crew[1]+("    /    待送达" if relay.parcel==viewed else "")
		u.txt(heading,897,286,19,u.AMBER)
		u.txt(log.split("\n")[0],897,325,19,u.WHITE)
		u.txt(log.split("\n")[1],897,358,19,u.WHITE)
		var sub="野外驻点   /   搜索中继站，携带 25 零件可扎营"
		if viewed in [4,6,7,10,11,12]:sub="医疗空投站    /    飞临上空，绿色窗口出现时按 B"
		if viewed in [4,7,16,17,18]:sub="帆船渡口   /   向南到栈桥上船，选同水域港口按 Q 巡航"
		if viewed==1:sub="海燕 709 侦察机    /    马场在跑道东面 40 米"
		if viewed==0:sub="守护北岸，经营社区，收复失地"
		if viewed in [14,15]:sub="北境禁地    /    严寒、异兽出没，注意保暖"
		if Air.entry(viewed):sub="海燕航邮    /    "+("已送达" if enabled and (airways.visits&(1<<(viewed-Air.FIRST)))!=0 else "从另一机场飞来降落，领取 28 零件")
		if 25<=viewed and viewed<=27:sub="南境    /    E 搭海岸电车，沿坡街寻找纪念印章"
		if 28<=viewed and viewed<=30:sub="西境    /    沿溪进山、搭高山缆车、探访夏牧场"
		if viewed==19:sub="雪松镇    /    你的木屋与仓库，自动守卫全天值守"
		if viewed==24:sub="林火瞭望站    /    登高俯瞰河谷，寻找山间的烟迹"
		if viewed==23:sub="R    白鹿步道图    /    过桥右转取信，沿河探访七座邮亭"
		if viewed>=35:sub="四境远行    /    N 选择下一站，回车前往"
		if viewed>=20 and viewed<=22:sub="北境手记    /    "+("已经记录" if viewed in outpost.visited else "抵达后按 E 探索，提升自动守备等级")
		u.box(897,386,557,97,Color("193034"))
		u.txt(sub,914,423,18,bright)
		var forecast=weather.forecast(point(viewed)) if enabled and viewed!=0 else "点选地图来标记航点。抵达或飞越后可快速前往。"
		u.txt(forecast,914,458,17,u.ASH)
		u.btn("wild_set","取消标记" if selected==viewed else "设为目的地",898,512,231,58,false,"",20)
		if fast_link(viewed) or g.cheats[2]:
			var pass_name="信使通行" if enabled and viewed<35 and relay.parcel==viewed else "快速前往"
			u.btn("wild_warp",pass_name if fast_link(viewed) else "自由传送  ·  作弊",1141,512,314,58,true,"Enter",20)
		else:
			u.box(1141,512,314,58,u.MUTED)
			u.txt("尚未勘测",1298,548,19,u.ASH,u.cn,1)
		if enabled:
			if rescue.host>=0:
				var label="送回"+rescue.PARTS[rescue.kind] if rescue.taken else rescue.JOBS[rescue.kind]
				u.btn("wild_job","外勤舆图    /    "+label+"    %d m"%roundi(g.player.position.distance_to(rescue.destination())),897,587,397,47,false,"J",17)
				u.box(897,587,4,47,rescue.TONE)
			else:u.txt("飞行 %.1f km   ·   空投 %d / 6   ·   守城 %d 次"%[flight.distance*.001,flight.served.size(),bastion.watch_count],896,618,17,u.ASH)
			if g.cheats[2]:u.btn("wild_weather",["天气  自动","天气  雨雪","天气  晴朗"][weather.override_mode],1309,587,146,47,false,"",17)
		else:u.txt("可在和平时步行穿过城门，或直接前往机场。",896,618,18,u.ASH)
	u.box(897,651,557,1,u.LINE)
	u.btn("wild_plane","松风机场",897,675,271,59,false,"F9")
	u.btn("wild_wall","长垣守夜",1181,675,274,59,false,"F10")
	if enabled and wayhouse.built:
		u.btn("wild_home","返回北岸社区",897,752,271,67,false,"F5")
		u.btn("wild_house","林间前哨   %d m"%int(g.player.position.distance_to(wayhouse.origin)),1181,752,274,67,true,"",19)
	else:u.btn("wild_home","返回北岸社区" if enabled else "前往北岸社区",897,752,558,67,false,"F5")
