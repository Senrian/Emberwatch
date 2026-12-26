extends RefCounted
# Rail engineering profile shared with tools/southern.py. The two transition
# curves integrate a linear change in grade over the first and last 50 m.
const STATIONS=[Vector3(-536.,35.,2304.),Vector3(136.,9.,2544.),Vector3(748.,68.,2348.)]
const FLATS=[78.,67.,69.]

static func axis(x:float)->float:
	var i=0 if x<=136. else 1
	var a=STATIONS[i]
	var b=STATIONS[i+1]
	return lerpf(a.z,b.z,smoothstep(a.x,b.x,x))

static func level(x:float)->float:
	var i=0 if x<=136. else 1
	var a=STATIONS[i]
	var b=STATIONS[i+1]
	var start=a.x+FLATS[i]
	var width=b.x-FLATS[i+1]-start
	var s=clampf(x-start,0.,width)
	var run=s-25.
	if s<50.:run=s*s*.01
	elif s>width-50.:run=width-50.-pow(width-s,2.)*.01
	return lerpf(a.y,b.y,run/(width-50.))
