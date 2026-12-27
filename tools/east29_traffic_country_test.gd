extends SceneTree
const Test=preload("res://tools/east29_traffic_runtime_test.gd")
const Country=preload("res://scripts/east29_traffic_country.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const Service=preload("res://scripts/east29_traffic_service.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var errors=0
var tests=0
var contacts={}
var clock=.0
var world=Test.Mock.new()
var country

func check(good,title):
	tests+=1
	if good:return
	if errors<14:print("FAIL ",title)
	errors+=1

func overlap(a,b):
	var d=b.p-a.p
	if d.length_squared()>86.:return false
	var cx=absf(a.f.dot(b.f))
	var sx=absf(a.f.cross(b.f))
	return absf(d.dot(a.f))<a.half+b.half*cx+b.width*sx-.054 and absf(d.cross(a.f))<a.width+b.width*cx+b.half*sx-.054 and absf(d.dot(b.f))<b.half+a.half*cx+a.width*sx-.054 and absf(d.cross(b.f))<b.width+a.half*sx+a.width*cx-.054

func watch(focus,steps):
	var started=Time.get_ticks_usec()
	for j in steps:
		clock+=.095
		country.update(.095,focus,false)
		for k in country.near.size():
			var v=country.near[k]
			check(v.p.is_finite() and v.speed>=.0 and v.speed<22.,"movement")
			if v.p.distance_squared_to(focus)>139.*139.:continue
			for m in range(k+1,country.near.size()):
				var other=country.near[m]
				if not overlap(v,other):continue
				var tag="%d+%d"%[v.serial,other.serial]
				if not contacts.has(tag) and contacts.size()<8:print("CONTACT ",tag," ",v.p," ",other.p," ",v.speed," ",other.speed)
				contacts[tag]=contacts.get(tag,0)+1
	return (Time.get_ticks_usec()-started)/steps

func _initialize():
	run.call_deferred()

func run():
	root.add_child(world)
	country=Country.new(world,[])
	var long="--long" in OS.get_cmdline_user_args()
	var profile=[]
	var far=0
	for code in country.resource.get_meta("lines",PackedInt32Array([101,102,103,104])):
		var service=country.service(code)
		far+=service.fleet.size()
		for stop in service.main.stops:
			var id=service.main.stops.find(stop)
			var bus=service.wait_for(id)
			var front=bus.p+bus.f*(3.914*Service.SCALE.z)
			var delta=stop.p-front
			check(absf(delta.dot(bus.f))<.331,"door alignment "+str(code)+" "+stop.name)
			check(bus.f.cross(delta)>2.491,"curb gap")
			if stop.site>0:
				var offset=(Stops.AIR[stop.site] if stop.site in Stops.AIR else Sites.pos(stop.site)).distance_to(stop.p)
				check(offset>3.5 and offset<95.,"stop discovery")
			check(bus.wait>1. and bus.speed==0.,"stationary doors")
	for focus in [Vector2(7712,1440),Vector2(8633,1440),Vector2(8888,1440),Vector2(5096,1152),Vector2(7008,252),Vector2(9357,3008),Vector2(2144,4782),Vector2(5952,1440),Vector2(4859,160),Vector2(8912,1440),Vector2(10112,1440),Vector2(12560,1440),Vector2(13040,4280),Vector2(11664,-264),Vector2(11138,4768),Vector2(11642,-308),Vector2(11872,-1992),Vector2(8700,-1984),Vector2(3328,-938),Vector2(11872,-1424),Vector2(6640,-2196),Vector2(9384,-2116),Vector2(11168,-2012),Vector2(13176,-2560),Vector2(11168,-3288),Vector2(-994,6384),Vector2(-994,6520),Vector2(-2936,4936),Vector2(-1584,6320),Vector2(5492,2062),Vector2(5556,1979)]:
		profile.append(watch(focus,2018 if long else 461))
	print(far," rural units; ",clock," s, mean simulation us at focus points ",profile)
	print("Contact pairs ",contacts.size(),", ",contacts.values().slice(0,11))
	check(contacts.is_empty(),"road overlap")
	print(tests," checks, ",errors," failed")
	world.free()
	country=null
	quit(1 if errors else 0)
