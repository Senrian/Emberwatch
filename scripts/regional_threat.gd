extends RefCounted
# A shared scale for the atlas, ecology, roaming attackers and police
# checkpoints. A 0 marks protected ground; the outer ring has a separate
# alert rating. Directed attacks at gates are handled by their own crews.
const NAME=["安定","低危","警戒","高危","极危"]
const PAINT=["7ce6bf","c2db8c","edc376","f29666","f36c66"]
const DAY=[0.,.025,.115,.268,.487]
const DARK=[0.,.092,.268,.514,.735]
const MINIMUM=[0,1,3,4,6]
const MAXIMUM=[0,2,5,8,11]
const WAIT=[180.,86.,52.,41.,32.]
const ARMOUR=[1.,.91,1.,1.14,1.28]
const PACKS=[.0,.048,.223,.473,.769]
# Areas with continuous patrols include alleys and interiors beyond
# individual shops. Farmsteads retain only a local place of refuge.
const QUIET=[
	Rect2(6298,830,1420,1228),Rect2(9955,1476,314,114),
	Rect2(11172,1332,373,231),Rect2(12327,1230,465,428),
	Rect2(12713,689,225,198),Rect2(12312,5051,289,181),
	Rect2(11036,4680,208,180),Rect2(9994,39,237,202),
	Rect2(11549,-353,234,183),Rect2(4952,1042,281,244),
	Rect2(2641,4988,282,211),Rect2(6785,4732,285,244),
	Rect2(4994,5340,251,174),Rect2(6854,143,311,224),
	Rect2(11758,-1519,218,185),Rect2(9876,-2205,277,256),
	Rect2(8075,-2048,223,190),Rect2(6783,-3187,242,191),
	Rect2(5323,-2294,214,178),Rect2(11044,-3349,255,200),
	Rect2(12986,-2665,291,218),Rect2(4457,-2394,175,161),
	Rect2(10008,-1951,16,73),
	Rect2(5584,1941,82,69),Rect2(9697,-1939,56,111),Rect2(-1058,6521,123,130),
	Rect2(-3055,4830,259,198),Rect2(-3407,5828,225,185),Rect2(-2094,4844,231,187),
	Rect2(-1310,5176,220,176),Rect2(-895,6027,256,201)
]
const WATCHED=[0,12,19,25,35,36,41,42,44,48,201,202,203,204,205,206,208,211,218,221,224,225,226,227,228,229,231,232,233,234,235,237,239]
const RED=[3,6,9,13,14,15,16,20,33,37,45,46,212,214,215,216,227,230,236,238,240]

static func refuge(q:Vector2,margin:float=.0)->bool:
	if Rect2(815,571,90,85).grow(margin).has_point(q) or Rect2(855,655,10,102).grow(margin).has_point(q):return true
	if q.x<4170. and q.y<4420.:return false
	for area in QUIET:
		if area.grow(margin).has_point(q):return true
	return false

static func base(q:Vector2)->int:
	# A player can read the same gradients on either side of the old
	# survey boundary. Day/night changes only affect unprotected land.
	if q.x<4096. and q.y<=4096.:
		if q.y< -2140.:return 4
		if q.y< -1440.:return 3
		if q.x< -2350.:return 2 if q.y> -830. else 3
		if q.y>2160.:return 1 if q.x<1400. else 2
		if q.distance_squared_to(Vector2(660.,-470.))<36100.:return 3
		if q.distance_squared_to(Vector2(-1350.,0.))<50625.:return 3
		if q.distance_squared_to(Vector2(190.,855.))<32400.:return 3
		if q.distance_squared_to(Vector2(1700.,1690.))<56644.:return 4
		return 2
	if q.y< -1024. and q.x>=4096.:
		if q.distance_squared_to(Vector2(10016.,-1880.))<930.*930.:return 1
		if q.distance_squared_to(Vector2(8192.,-1952.))<552.*552. or q.x>12600.:return 2
		if q.x<5000. or q.y< -2940.:return 4
		return 3
	if q.x<0. and q.y>4096.:
		if q.x< -3420. or (q.x< -2440. and q.y>6030.):return 4
		if q.y<4720. or (q.x< -2540. and q.y>5190.):return 3
		if q.distance_squared_to(Vector2(-2936.,4936.))<380.*380. or q.x> -981.:return 1
		return 2
	if q.x>=9770.:
		if q.y< -480.:return 4
		if q.y<955.:return 3 if q.x<12220. else 2
		if q.y<1810.:return 1
		if q.y<3710.:return 4 if q.x>13050. else 3
		if q.y<4560.:return 2
		return 1
	if q.y>=3400.:return 2 if q.y>5520. or q.x>8880. else 1
	if q.x>8560. and q.y>1040.:return 3
	if q.y< -108.:return 3
	if q.x<4790. or q.x>8030.:return 2
	return 1

static func outer(q:Vector2,night:bool)->int:
	return mini(4,base(q)+int(night))

static func level(world,p:Vector3)->int:
	if p.y< -7.72:return 0
	if world.relay.safe(p) or maxf(absf(p.x),absf(p.z))<83.:return 0
	if world.hearth.protected(p) or world.wayhouse.safe(p):return 0
	return outer(Vector2(p.x,p.z),world.land.night>.36)

static func describe(id:int)->String:
	if id>=301 and id<=317:return "驿站四周有巡护。沿土路骑行，在路牌旁按 E 盖章。"
	if id==110:return "穿过引星桥，依次在书库和炼金教室取印，再去礼堂开启观星塔。"
	if id==201:return "双岗哨炮守南门。可在值班室接管夜防。"
	if id==12:return "长垣有驻军。烽火升起时可接手指挥。"
	if id==224:return "家属院有围墙和门岗。出院前检查补给。"
	if id==227:return "林场哨卡有守军，山口外是兽群活动区。"
	if id==241:return "白城港有渡船通往北岸。码头与镇内均有巡防。"
	if id==242:return "西崖外危险。夜间有成群感染者出没。"
	if id in [231,232,210,219,221,245]:return "港边可换乘快艇，留意近岸水深。"
	if id in [202,203,204,205,206]:return "城区有连续巡防，走出城郊后留意天色。"
	if id in RED:return "驻地内可整备。外围有成群感染者和野兽。"
	if id in WATCHED:return "居民区有巡防，可在街巷间自由探索。"
	return "落脚处有守望员。夜里外出留意周围声响。"
