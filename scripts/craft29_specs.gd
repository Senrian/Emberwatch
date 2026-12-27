extends RefCounted
# Both the offline bake and the runtime frame use the same roof profile,
# post offsets and rear wall. Keep this free of prebuilt mesh resources.
const HILLS=[11,12,14,15,19,20,29,32,33,36,37,39]
const BOATS=[4,7,17,26,42,48,49,52,55,57,102]
const AERIAL=[3,13,18,22,34,35]
const REPAIR=[9,10,16,24,29,31,32,33,34,36,38,43,46,53,56,101]
const TEXTILE=[23,25,27,40]

static func cold(id,info):
	return info[6] in ["冰脊","冰湖","雪林"] or id in [9,29,38]
