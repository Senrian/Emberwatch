extends RefCounted
# Service corridors in the extension east of Haicang. The Silk Road
# passes through each interchange. The mountain and oyster branches begin
# one turning bay inside their side road, clear of the through traffic.
const FIRST=105
const LAST=107
const BAY=19.
const STAND=46.
const SILK={
	"line":105,"title":"锦瓷线","color":"28758a","start":Vector2(8916.,1440.),
	"legs":[["river",9192,1440],["silk",12596,1440]],
	"stops":[[214,8944,1440],[224,10147,1440],[225,11358,1440],[226,12528,1440]]}
const RIDGE={
	"line":106,"title":"松岭线","color":"5b7196","start":Vector2(10112.,1440.),
	"legs":[["serow",12560,1440]],
	"stops":[[224,10112,1394],[227,10112,120],[228,11664,-264],[229,12832,784],[226,12560,1394]]}
const TIDE={
	"line":107,"title":"潮汐线","color":"ac5c39","start":Vector2(12560.,1440.),
	"legs":[["kiln",13040,4064],["span8",13040,4500],["oyster",11100,4768]],
	"stops":[[226,12560,1486],[230,13568,3016],[231,12416,5136],[232,11138,4768]]}

static func along(line:PackedVector2Array,metres:float,backwards=false):
	var previous=line[-1] if backwards else line[0]
	for step in range(1,line.size()):
		var point=line[line.size()-1-step] if backwards else line[step]
		var gap=previous.distance_to(point)
		if metres<=gap:return previous.move_toward(point,metres)
		previous=point
		metres-=gap
	return previous

static func _head(spec,line,backwards=false):
	var p=along(line,BAY,backwards)
	var q=along(line,STAND,backwards)
	if backwards:
		spec.legs[-1][1]=p.x
		spec.legs[-1][2]=p.y
		spec.stops[-1][1]=q.x
		spec.stops[-1][2]=q.y
	else:
		spec.start=p
		spec.stops[0][1]=q.x
		spec.stops[0][2]=q.y

static func plan(routes):
	if not routes.roads.has("silk"):return []
	var branch=RIDGE.duplicate(true)
	var coast=TIDE.duplicate(true)
	var serow=routes.road("serow")
	var kiln=routes.road("kiln")
	_head(branch,serow)
	_head(branch,serow,true)
	_head(coast,kiln)
	return [SILK,branch,coast]
