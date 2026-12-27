extends RefCounted
# Feed the existing navigation and coach bakers. Names use a prefix so
# the older west/east lake roads keep their original point sequences.
const HILL="res://assets/east30_marches/roads.trail"
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const COAST="res://assets/east30_ibera/roads.trail"
const HIGH="res://assets/east30_viaduct/roads.trail"
const LINE={
	"line":108,"title":"双关线","color":"335f8b","start":Vector2(11642,-281.6),
	"legs":[["gate_fog",11872,-1088],["alp_pass",11872,-1992],
		["alp_lake",8960,-1984],["alpine_span0",8640,-1984],
		["alp_west",4160,-2320],["gate_cedar",3330,-930]],
	"stops":[["天文台北站",11642,-308], [233,11872,-1424,"松林门关"],
		["葡园路口",11844,-1992], ["钟楼路口",11196,-1992], [234,10016,-2096,"白帆湖北岸"],
		[142,9728,-2096,"白帆水上机场"], ["木桥东口",9412,-2096], [235,8192,-1952,"花甸牧场"], ["木桥西口",6668,-2176], [237,5440,-2208,"雪岭旅舍"], [240,4552,-2320,"杉谷口岸"],
		["杉谷南站",3332,-957]]}
const SHUTTLES=[
	{"line":109,"title":"木桥线","color":"526332","start":Vector2(6640,-2196),
	"legs":[["alp_canyon",6640,-2456],["alpine_span1",6640,-2744],["alp_pastures",9384,-2116]],
	"stops":[["木桥西口",6640,-2222],[236,6904,-3096],["木桥东口",9384,-2142]]},
	{"line":110,"title":"葡园线","color":"7a486e","start":Vector2(11872,-2012),
	"legs":[["alp_pass",11984,-2192],["alpine_span2",12208,-2192],["alp_vine",13176,-2560]],
	"stops":[["葡园路口",11872,-2038],[239,13136,-2560]]},
	{"line":111,"title":"钟楼线","color":"92532f","start":Vector2(11168,-2012),
	"legs":[["alp_bells",11168,-3288]],
	"stops":[["钟楼路口",11168,-2038],[238,11168,-3248]]},
	{"line":112,"title":"西屿环线","color":"317594","start":Vector2(-994,6520),"circular":true,
	"legs":[["ib_air",-994,6384],["ib_oasis",-1584,6320],["ib_span0",-2544,6320],
		["ib_headland",-3296,5680],["ib_span2",-3296,5472],["ib_port",-1648,5040],
		["ib_span1",-1536,5152],["ib_oasis",-994,6384],["ib_air",-994,6520]],
	"stops":[[143,-991.5,6492,"西屿机场"],[242,-3296,5920],[241,-2936,4936],
		[243,-1984,4936],[244,-1200,5264],[245,-768,6128]]},
	{"line":113,"title":"机场接驳","color":"8d5425","start":Vector2(5492,2076),
	"legs":[["airport_access",5556,1976]],
	"stops":[[210,5492,2059],[141,5556,2003,"澄湾机场"]]}]
const Sources=preload("res://tools/east29_traffic_extensions.gd")

static func supplement(network):
	for src in [HILL,HIGH,COAST]:
		var records=JSON.parse_string(FileAccess.get_file_as_string(src))
		var prefix="alp_" if src==HILL else ("ib_" if src==COAST else "gate_")
		for road in records.roads:
			var input=PackedVector2Array()
			for p in road.points:input.append(Vector2(p[0],p[2]))
			network.line(input,prefix+road.id)
		for j in records.get("bridges",[]).size():
			var b=records.bridges[j]
			network.straight(Vector2(b[0],b[1]),Vector2(b[2],b[3]),8.,("ib_span%d" if src==COAST else "alpine_span%d")%j)
		network.result.set_meta(prefix+"survey_length",FileAccess.get_file_as_bytes(src).size())

	network.line(Stops.airport_road(),"airport_access")

static func plan(routes,kinds):
	if not routes.roads.has("gate_fog"):return []
	var spec=LINE.duplicate(true)
	for service in [spec]+SHUTTLES:
		for leg in service.legs:kinds[leg[0]]=0
	Sources._head(spec,routes.road("gate_fog"))
	Sources._head(spec,routes.road("gate_cedar",true),true)
	return [spec]+SHUTTLES
