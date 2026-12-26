extends RefCounted
# Maritime IDs stay outside both the inland atlas and the mail relay index.
const FIRST = 101
const NAMES = ["雾笛屿", "千帆洲", "鲸落岬"]
const CENTRES = [Vector2(-788,1428), Vector2(256,1652), Vector2(1048,1856)]
const RADII = [46., 62., 74.]
const WATER = -8.
const DECK = WATER + 1.60
const BERTHS = {
	101: Vector3(-783,WATER,1496),
	102: Vector3(261,WATER,1736),
	103: Vector3(1053,WATER,1952)
}
const COLOURS = ["ed673d", "40bcb3", "edb448"]
const SIGNALS = [[1,3,2], [2,1,3,1], [3,2,2,1,3]]
const LOGS = [
	"潮水淹了机房。阿澄把灯芯塞进饭盒，托我带去东边。",
	"半夜收到西岛回电。小船有了灯，还缺一条穿过浅滩的路。",
	"最后一班渔船回港了。父亲把三把钥匙挂在这里，等下一班人。"
]

static func shore(i):
	var c = CENTRES[i]
	return Vector3(c.x, DECK, c.y)

# Deform the same 4 m survey that feeds terrain, depth, physics and flight.
# Keep a level quay and service path on the lee side of each rock.
static func raise_isles(data: PackedFloat32Array, roads: PackedByteArray, stride: int):
	for i in CENTRES.size():
		var r = RADII[i]
		var cell = Vector2i(CENTRES[i] / 4.) + Vector2i.ONE * (stride >> 1)
		var pad = ceili(r * 1.5 / 4.)
		for z in range(-pad,pad+1):
			for x in range(-pad,pad+1):
				var p = Vector2(x,z)*4.
				var a = p.angle()
				var t = p.length()/r
				var edge = t*(1. + .11*sin(3*a+i) + .065*cos(7*a-i) + .043*sin(11*a+i))
				if edge > 1.32: continue
				var idx = (cell.y+z)*stride + cell.x+x
				var crag = .6 + .24*sin(.22*p.x + .17*p.y) + .16*cos(.36*p.y)
				var shoulder = smoothstep(10.,r*.59,p.length()) * (1.-smoothstep(.61,.99,edge))
				var exposure = .74 + .31*cos(a*2.+i) + .14*sin(3.*a+.62*i)
				var ridge = (7.+i*3.) * shoulder * crag * exposure
				var trail = (1.-smoothstep(3.,12.,absf(p.x))) * smoothstep(-12.,-5.,p.y)
				var y = DECK + ridge*(1.-trail) - 4.4*smoothstep(.68,1.04,edge)
				y = lerpf(y, WATER-15., smoothstep(.96,1.32,edge))
				data[idx] = maxf(data[idx],y)
				# The trail raster stores quarter-metres to the nearest path.
				if p.y>=4. and t<.72:
					roads[idx] = mini(roads[idx],roundi(absf(p.x)*4.))
