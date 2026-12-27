extends RefCounted

# Private car extras. Distances in metres, durations in real seconds.
# The maintenance pass is optional. Even a dusty car keeps factory performance.
const Plan=preload("res://scripts/east29_plan.gd")
const Walkers=preload("res://scripts/east29_traffic_walkers.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const GARAGES=[201,205,214,217,224,226,231,233,237,240,241,245]
const RANGE=18000.
const DURATION=2.66
var high=false
var dip=.0
var flash=.0
var hazard=false
var lamp=0
var pulse=.0
var reverse=false
var flood=.0
var yielding=.0
var depth=.0
var service=.0
var care=.0
var total=.0
var dust=.0
var road_name=""

func idle():
	dip=.0
	flash=.0
	hazard=false
	lamp=0
	pulse=.0
	reverse=false
	service=.0
	depth=.0
	flood=.0
	yielding=.0
	road_name=""

func state():
	return {"high":high,"m":total,"dirt":dust,"tuned":care}

func read(d,key,cap):
	var value=d.get(key,.0)
	if (value is int or value is float) and is_finite(value):return clampf(value,.0,cap)
	return .0

func restore(d):
	idle()
	if not d is Dictionary:d={}
	high=d.get("high",false)==true
	total=read(d,"m",1.0e10)
	care=read(d,"tuned",RANGE)
	dust=read(d,"dirt",1.)

func bright():
	return high and dip<=.0

func blink():
	return 2 if hazard or flash>.0 or service>.0 else lamp

func mode(on):
	if not on:return "关灯"
	if high:return "会车" if dip>.0 else "远光"
	return "近光"

func hub(p):
	if p.distance_squared_to(Vector2(-1014.,6538.))<39.*39.:return "西屿机场"
	if p.distance_squared_to(Vector2(5584.,1982.))<41.*41.:return "澄湾机场"
	for id in GARAGES:
		if p.distance_squared_to(Sites.pos(id))<48.*48.:return Sites.name_of(id)
	return ""

func key(car,code):
	match code:
		KEY_F:
			car.beam=not car.beam
			high=false
		KEY_L:
			high=not high if car.beam else true
			car.beam=true
			dip=.0
		KEY_X:
			hazard=not hazard
			flash=.0
		KEY_R:
			road_name=hub(car.p)
			if service>.0:
				service=.0
				car.g.notice("已收起整备工具")
			elif absf(car.speed)>.15:
				car.g.notice("到维修点停稳后按 R，可免费整备")
			elif road_name.is_empty():
				car.g.notice("在机修厂、服务区、两座陆地机场或城镇维修点按 R 整备")
			else:
				service=DURATION
				car.g.sound("metal",-17,1.12,car.pos)
				return
		_:return
	car.g.sound("click",-7)

func pre(car,dt,throttle,backing):
	dip=maxf(.0,dip-dt)
	flash=maxf(.0,flash-dt)
	flood=maxf(.0,flood-dt)
	yielding=maxf(.0,yielding-dt)
	pulse=maxf(.0,pulse-dt)
	if pulse<=.0:lamp=0
	if absf(car.speed)<.25:
		if road_name.is_empty():road_name=hub(car.p)
	else:road_name=""
	if service<=.0:return
	if throttle or backing or absf(car.speed)>.2:
		service=.0
		return
	var previous=service
	service=maxf(.0,service-dt)
	if previous>1.44 and service<=1.44:car.g.sound("metal",-16,.93,car.pos)
	if service<=.0:
		care=RANGE
		dust=.0
		car.g.sound("click",-5,1.13)
		car.g.notice("整备完成    /    胎压校准 · 补足玻璃水 · 清除泥沙    /    18 公里抓地提升",3.5)

func update(car,dt,moved,steer,wet,backing):
	reverse=car.speed<-.035 or (backing and car.speed<=.0)
	if absf(steer)>.483 and absf(car.turn)>.008 and absf(car.speed)>.39:
		lamp=signi(roundi(steer*-2.))
		pulse=.79
	if moved>.0:
		total+=moved
		care=maxf(.0,care-moved)
		var grit=(.00023+wet*.00039) if car.road==0 else (.000018-.000041*wet)
		dust=clampf(dust+grit*moved,.0,1.)
	if car.impact>.83:flash=2.34

func hint():
	if service>.0:
		return "检查车轮和胎压" if service>1.44 else ("补充玻璃水" if service>.7 else "清洗车身及挡风玻璃")
	if road_name!="":return road_name+"   R  免费整备"
	if care>.0:return "轮胎已整备  %.1f km"%(care*.001)
	return "里程  %.1f km"%(total*.001)

func road(car):
	if flood>.0:return "深水止步"
	if yielding>.0:return "礼让行人"
	if car.avoid>.0:return "主动刹车"
	if car.impact>.0:return "遇障停车"
	if depth>.025:return "涉水 %d cm"%roundi(depth*100.)
	if car.slip>.78:return "抓地极限"
	if car.w.weather.wet>.54:return "湿滑"
	return ["越野","道路","桥面"][car.road]

# A dashboard repeater for the visible signal on the driver's approach.
# It never takes steering control or forces a player to run a green.
func approach(car,clock):
	var none=Vector3(-1.,.0,.0)
	if reverse or not Plan.blocks(car.p,84.) or absf(car.pos.y-Plan.BASE)>2.48:return none
	var north=absf(car.f.y)>.943
	if not north and absf(car.f.x)<.943:return none
	var dir=Vector2(.0,signf(car.f.y)) if north else Vector2(signf(car.f.x),.0)
	var pitch=Plan.PITCH*3.
	var cross=Plan.CENTRE+((car.p-Plan.CENTRE)/pitch).round()*pitch
	if not Plan.blocks(cross,.11):return none
	var delta=car.p-cross
	var lateral=dir.cross(delta)
	if lateral<-.21 or lateral>Plan.MAIN_HALF+.16:return none
	var gap=-dir.dot(delta)-Plan.MAIN_HALF-Walkers.STOP-car.half
	if gap<-.59 or gap>79.:return none
	return Vector3(Plan.lamp_state(clock,north),maxf(.0,gap),Walkers.countdown(clock,north))
