extends RefCounted
# All zones are measured in XZ. The woodland, wildlife and terrain survey
# take their positions from this same rail profile and harbour footway.
const Grade=preload("res://scripts/south_grade.gd")
const HARBOR=Vector3(136.,9.,2544.)
const TRACK_START=-556.
const TRACK_END=768.
const APPROACH=[Vector3(136.,9.012,2590.),Vector3(130.,9.39,2606.),Vector3(115.,11.633,2626.),Vector3(104.,10.81,2636.),Vector3(93.,1.616,2654.),Vector3(87.,-5.688,2669.),Vector3(87.,-5.688,2694.)]

static func corridor(x:float,z:float,margin:float=.0)->bool:
	if x<TRACK_START-4.-margin or x>TRACK_END+4.+margin or z<2263.-margin or z>2583.+margin:return false
	for p in Grade.STATIONS:
		if absf(x-p.x)<35.8+margin and z>=p.z-39.-margin and z<=p.z+21.5+margin:return true
	var width=15.97
	if x> -513. and x< -452.:width=25.3
	elif x> -283. and x< -191.:width=24.
	elif x> -42. and x<115.:width=24.
	elif x>164. and x<267.:width=26.
	elif x>573. and x<720.:width=22.7
	return absf(z-Grade.axis(x))<width+margin*1.157

static func harbor(x:float,z:float,margin:float=.0)->bool:
	if x<56.-margin or x>165.+margin or z<2556.-margin or z>2713.+margin:return false
	if z<=2597.+margin and absf(x-136.)<=26.5+margin:return true
	if z>=2662.-margin and z<=2712.+margin and x>=57.-margin and x<=154.+margin:return true
	for j in APPROACH.size()-1:
		var a=APPROACH[j]
		var b=APPROACH[j+1]
		if z<a.z-4.-margin or z>b.z+4.+margin:continue
		var t=clampf((z-a.z)/(b.z-a.z),.0,1.)
		if absf(x-lerpf(a.x,b.x,t))<7.+margin*1.415:return true
	return false

static func groves(x:float,z:float,margin:float=.0)->bool:
	if z<2256.-margin or x< -578.-margin or z>2715.+margin or x>777.+margin:return false
	return corridor(x,z,margin) or harbor(x,z,margin)
