extends RefCounted
# Occupied water in metres, shared between the chart baker and the
# swept-hull checks. The market rafts live outside the harbour fairways.
const W=preload("res://scripts/east29_traffic_piers.gd")
const RAFTS=[
	{"name":"芦湾蚝排","worker":"小吴","id":210,"bound":221,"p":Vector3(5508,-8,2377),"yaw":-1.372,"load":"鲜蚝","body":"417b69"},
	{"name":"榕港冰排","worker":"陈嫂","id":219,"bound":210,"p":Vector3(3468,-8,5616),"yaw":1.983,"load":"白鲳","body":"2d6894"},
	{"name":"椰林网箱","worker":"阿哲","id":221,"bound":219,"p":Vector3(7028,-8,4573),"yaw":-1.725,"load":"青斑","body":"338187"},
	{"name":"潮浦冰站","worker":"老鲁","id":231,"bound":232,"p":Vector3(12314,-8,5318),"yaw":1.1,"load":"鲭鱼","body":"245c8b"},
	{"name":"蚝湾育苗排","worker":"岑姐","id":232,"bound":231,"p":Vector3(11244,-8,4972),"yaw":-1.265,"load":"蚝苗","body":"a95427"}]
# Auxiliaries move around their own gear. The automatic pilot allows for
# their entire swing circle, the player can manually thread between them.
const MOORINGS=[
	Vector4(5276,2394,1.6,0),Vector4(5555,2429,-1.52,1),Vector4(5296,2511,2.1,2),
	Vector4(3747,5651,.53,1),Vector4(3488,5733,.7,0),Vector4(3678,5710,1.1,2),
	Vector4(6796,4556,1.34,1),Vector4(7075,4521,.51,2),Vector4(7006,4462,2.4,0),
	Vector4(6190,2630,1.44,1),Vector4(4288,4320,.67,2),Vector4(5200,4720,.57,1),
	Vector4(8350,3196,-1.15,2),Vector4(8608,2270,-.814,1),Vector4(4992,5810,2.3,0),
	Vector4(8176,5936,1.7,1),Vector4(7670,3890,1.14,0),Vector4(6852,2530,2.211,2),
	Vector4(4612,3090,-.87,1),Vector4(5964,6158,-2.3,2),Vector4(4491,3794,.71,0),
	Vector4(3537,5743,.15,2),Vector4(7013,4268,-2.72,1),
	Vector4(12240,5384,1.18,1),Vector4(12489,5357,1.94,2),Vector4(12566,5328,1.65,0),
	Vector4(11057,4938,-.35,1),Vector4(11216,4944,-.95,2),Vector4(11095,5156,.63,0),
	Vector4(11592,6014,-.524,2),Vector4(12690,5688,-.63,0),Vector4(8074,5834,2.74,1)]
const FREIGHT=Rect2(8834.,2277.,34.,158.)
const QUAY=Rect2(8868.,2175.,10.,386.)
const TOWERS=[
	Vector2(9300,3092),Vector2(9470,3090),Vector2(9536,2832),Vector2(9600,3168),Vector2(9256,3296),Vector2(9600,2944),Vector2(9376,2848),
	Vector2(9640,3480),Vector2(9784,3420),Vector2(9960,3352),Vector2(9800,3592),Vector2(9950,3525)]
const CELLS=128.
var buckets={}

func _init():
	for j in RAFTS.size():
		var row=RAFTS[j]
		var p=Vector2(row.p.x,row.p.z)
		add(p,19.,Vector2(12.6,8.4),row.yaw)
		if j==2:add(p+Vector2(16.3,-3.16).rotated(-row.yaw),7.)
	for n in W.SITES:
		for area in W.area(n):
			add(area.get_center(),area.size.length()*.5+1.,area.size*.5)
	for p in W.PENS:add(Vector2(p.x,p.z),11.,W.PEN_EXTENT)
	for p in W.BEACONS:add(Vector2(p.x,p.z),1.84)
	for data in MOORINGS:
		var p=Vector2(data.x,data.y)
		add(p,10.,Vector2(4.6,6.6),data.z)
	for p in TOWERS:add(p,5.01)
	add(FREIGHT.get_center(),85.,FREIGHT.size*.5,.0)
	add(QUAY.get_center(),200.,QUAY.size*.5,.0)

static func buoy(row):
	return row.p+Vector3.BACK.rotated(Vector3.UP,row.yaw)*28.

func add(p,radius,extent=Vector2.ZERO,angle=.0):
	var first=Vector2i(((p-Vector2.ONE*radius)/CELLS).floor())
	var last=Vector2i(((p+Vector2.ONE*radius)/CELLS).floor())
	var entry=[p,radius*radius,extent,angle]
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var index=Vector2i(x,z)
			if not buckets.has(index):buckets[index]=[]
			buckets[index].append(entry)

func clear(p):
	var id=Vector2i(floori(p.x/CELLS),floori(p.y/CELLS))
	if not buckets.has(id):return true
	for item in buckets[id]:
		var q=p-item[0]
		if q.length_squared()>item[1]:continue
		if item[2]==Vector2.ZERO:return false
		q=q.rotated(item[3]).abs()
		if q.x<item[2].x and q.y<item[2].y:return false
	return true
