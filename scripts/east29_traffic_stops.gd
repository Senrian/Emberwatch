extends RefCounted
# Direction vectors point along travel, in world (x,z). Positions mark
# the display post on the pavement, 8.6 m off the road axis.
const LINE="1 路"
const NAMES=["金桂苑西门","实验中学","东泰体育公园","文体中心","临江路","时光里","澄湾广场","市民中心","望湖医院","杏林路","同兴菜场","金桂公园"]
const POINTS=[
	Vector2(6728.,1160.6),Vector2(7064.,1160.6),Vector2(7288.,1160.6),
	Vector2(7335.4,1200.),Vector2(7335.4,1488.),Vector2(7335.4,1680.),
	Vector2(7288.,1719.4),Vector2(7064.,1719.4),Vector2(6728.,1719.4),
	Vector2(6680.6,1680.),Vector2(6680.6,1488.),Vector2(6680.6,1200.)
]
const DIRECTIONS=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const DIRECTIONS_CN=["东","南","西","北"]
const CENTRE=Vector2(7008.,1440.)
const EXTENT=Vector2(336.,288.)
const LANE=5.25
const POST=8.6

static func direction(id):
	return DIRECTIONS[floori(posmod(id,POINTS.size())/3.)]

static func next(id):
	return posmod(id+1,POINTS.size())

static func nearest(p):
	var k=0
	var distance=INF
	for i in POINTS.size():
		var d=p.distance_squared_to(POINTS[i])
		if d<distance:
			distance=d
			k=i
	return k

# Highland junctions have separate platforms. Keep the directions visible
# on both faces of the pole and on the arrival notice.
const BRANCH={
	"木桥东口":[109,"木桥线"],"木桥西口":[109,"木桥线"],
	"葡园路口":[110,"葡园线"],"钟楼路口":[111,"钟楼线"]
}

# A destination can have platforms on different roads. The same short
# wayfinding line is printed on both faces, on approach and on exit.
const LINKS={
	"南湖站":{101:"向东  103 路港城线",103:"向西  101 路茶山线"},
	"柳溪水街":{101:"东南  102 路稻乡线",102:"西北  101 路茶山线"},
	"芦湾渡":{102:"东北  113 路机场接驳",113:"西南  102 路稻乡线"},
	"听风岬":{103:"西南  104 路海岛线",104:"东北  103 路港城线"},
	"东浦机修厂":{103:"向东  105 路锦瓷线",105:"向西  103 路港城线"},
	"锦江镇":{105:"西北  106 路松岭线",106:"东南  105 路锦瓷线"},
	"瓷都新城":{105:"北 106 路   南 107 路",106:"西南 105 路   南 107 路",107:"西北 105 路   北 106 路"},
	"白城港":{112:"向北  客船往月牙珠湾"},
	"潮汐港":{107:"向南  渔船码头"},
	"蚝湾村":{107:"向南  渔船码头"},
	"渔火埠":{104:"向南  渔船码头"},
	"椰影海岸":{104:"向北  渔船码头"}
}

static func change(code:int,name:String)->String:
	if code==0:return ""
	if LINKS.has(name):return LINKS[name].get(code,"")
	if code==108 and name=="白帆水上机场":return "向南  栈桥登机"
	if code==112 and name=="西屿机场":return "向南  航站登机"
	if code==113 and name=="澄湾机场":return "东北  航站登机"
	if code==108 and name=="天文台北站":return "向南  106 路松岭线"
	if code==106 and name=="雾岭天文台":return "向北  108 路双关线"
	if not BRANCH.has(name):return ""
	if code==108:return "向北  %d 路%s"%BRANCH[name]
	return "向南  108 路双关线"

static func directions(code:int,name:String)->String:
	var text=change(code,name)
	if text=="" or "登机" in text or "码头" in text:return text
	return "换乘  "+text

# A terminus can have separate arrival and departure platforms. Do not
# render the same two names seven times on an airport shuttle sign.
static func ribbon(names,station,resting):
	var first=station if resting else posmod(station-1,names.size())
	var indices=PackedInt32Array([first])
	var cursor=first
	while indices.size()<7:
		cursor=neighbour(names,cursor)
		var shown=false
		for id in indices:
			if names[id]==names[cursor]:
				shown=true
				break
		if shown:break
		indices.append(cursor)
	return indices

static func neighbour(names,id,step=1):
	var other=posmod(id+step,names.size())
	# The two sides of a terminus have separate door cycles. A passenger
	# pressing R wants to travel to a new stop, even on the inbound side.
	if names[id]==names[other]:other=posmod(other+step,names.size())
	return other

# During a turnaround the next door belongs to the same terminus.
# E and R should both take the rider to the next different town.
static func ahead(names,station,docked):
	if docked or names[station]==names[station-1]:return neighbour(names,station)
	return station

# Stop codes index platforms. Passengers select destinations, so do not
# offer both sides of a road or make an airport rider choose the airport
# they just left. This is built only on a station-select keypress.
static func select_stop(names,station,docked,selected,step):
	var start=ahead(names,station,docked)
	var omit=names[station] if start!=station else ""
	var choices=[]
	var seen={}
	var cursor=0
	for j in names.size():
		var id=posmod(start+j,names.size())
		var name=names[id]
		if name==omit or seen.has(name):continue
		seen[name]=true
		if selected>=0 and names[selected]==name:cursor=choices.size()
		choices.append(id)
	return choices[posmod(cursor+step,choices.size())] if not choices.is_empty() else start

# GPS destinations are public curbside entrances, not the runway centre.
const AIR={141:Vector2(5556.,2008.),142:Vector2(9728.,-2096.),143:Vector2(-994.,6492.)}
const AIR_NAME={141:"澄湾机场",142:"白帆水上机场",143:"西屿机场"}

static func airport_road():
	# Short service road runs on level land from the reed-market road
	# to the apron gate. The shoulder remains clear of the old terminus.
	var line=PackedVector2Array()
	for j in 13:line.append(Vector2(5492.,2096.-j*4.))
	var a=line[-1]
	var b=Vector2(5492.,2025.)
	var c=Vector2(5556.,2039.)
	var d=Vector2(5556.,2016.)
	for j in range(1,22):line.append(a.bezier_interpolate(b,c,d,j/21.))
	for j in range(1,11):line.append(Vector2(5556.,2016.-j*4.))
	return line
