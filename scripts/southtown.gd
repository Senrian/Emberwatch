extends RefCounted

# The southern local. Station numbers in the persistent record are zero-based.
# The public map uses 25..27. A mid-trip save resumes on solid ground at the
# nearest platform rather than moving the player before terrain has streamed.
const Grade=preload("res://scripts/south_grade.gd")
const Reserve=preload("res://scripts/south_reserve.gd")
const Rail=preload("res://scripts/south_rail.gd")
const Passengers=preload("res://scripts/south_passengers.gd")
const Car=preload("res://scripts/south_car.gd")
const Halt=preload("res://scripts/south_station.gd")
const Shop=preload("res://scripts/south_store.gd")
const Town=preload("res://scripts/south_street.gd")
const Resident=preload("res://scripts/south_resident.gd")
const Botany=preload("res://scripts/south_meadow.gd")
const Valley=preload("res://scripts/south_valley.gd")
const Fishing=preload("res://scripts/south_fishing.gd")
const S=Grade.STATIONS
const NAMES=["日暮坂","海萤站","雾津神社"]
const AUDIO=["tram","suzu","furin","slide","coin","tea","motor","wind","joint","brake","stamp","arrival","winch","stockpot","splash","fogsignal"]
const ADVICE=[
	"沿街的红灯亮到后半夜。等最后一班电车回来，我才敢把作坊的窗关上。",
	"船都出港了。窗边那把壶还热着，要不要喝碗茶再走？",
	"每年春天，守铃的人都会把旧铃绳埋在樱树下。你也来摇一回吧。"
]
const FORTUNE=[
	"小吉   ·   傍晚把门留一条缝，风会带来远方的消息。",
	"吉   ·   故人不在岔路口等你，却在下一站留了灯。",
	"大吉   ·   摘一片落樱收进旅册，愿你一路平安。",
	"末吉   ·   走慢一点，明早的海雾最适合看灯塔。"
]
const STOPPED=0
const ARRIVING=1
const CLOSING=2
const MOVING=3
const DWELL=4
const SEAT_HEIGHT=2.368
const WAIT=9.6
const MAX_SPEED=16.36
const ACCEL=1.76
const BRAKE=1.95
const HANDOFF=Vector3(3.962,Halt.FACE+.079,-3.161)
var w
var g
var root
var kit
var carriage
var car
var wards=[]
var flora
var landscape=[]
var fishing
var passengers
var rails=[]
var motor
var wind
var active=false
var paused=false
var phase=STOPPED
var parked=1
var target=1
var direction=1
var requested=false
var train_x=136.
var speed=.0
var timer=.0
var opening=1.
var ticket=0
var visited=0
var spoken=0
var helped=0
var chapter=0
var trips=0
var tune=0
var wish=0
var reward=false
var drinks=[.0,.0,.0]
var rest=.0
var time=.0
var bell=.0
var roll=.0
var brake=false
var joint=.0
var wheel=.0
var sound_tick=.0
var previous=Vector3(0.,0.,0.)
var nearby=-1
var board_side=1
var view=Vector2.ZERO
var _delay=.0
var _light=.0
var _dashboard=""
var _pressed=""
var _ride_frame=Transform3D.IDENTITY
var _was_far=true

func _init(world):
	w=world
	g=w.g
	root=Node3D.new()
	root.name="SouthernLocal"
	w.root.add_child(root)
	kit=w.places.k
	_audio()
	flora=Botany.new()
	fishing=Fishing.new(w,root,flora)
	for section in 11:
		var place=_child(root,"Inland"+str(section),Vector3.ZERO)
		landscape.append(Valley.new(place,kit,w,flora,section))
	for i in range(0,74,7):
		var group=_child(root,"PermanentWay"+str(i),Vector3.ZERO)
		var track=Rail.new(group,kit,i,i+7)
		rails.append([group,Rail.at(Rail.START+Rail.BAY*(i+3.5))])
	for i in 3:
		var area=_child(root,"Station"+str(i+1),S[i])
		var platform=Halt.new(_child(area,"Platform",Vector3.ZERO),kit,i)
		var shop=Shop.new(_child(area,"Store",Shop.offset(i)),kit,i)
		var lane=Town.new(_child(area,"Street",Vector3.ZERO),kit,i)
		var master=Resident.new(area,kit,i)
		var keeper=Resident.new(shop.root,kit,3+i,Resident.SHOPKEEPER)
		wards.append({"root":area,"platform":platform,"shop":shop,"lane":lane,"staff":master,"keeper":keeper,"fade":.0})
		platform.update_stamps(0)
		area.visible=false
	carriage=_child(root,"Southbound26",S[1])
	car=Car.new(carriage,kit)
	passengers=Passengers.new(carriage,kit)
	carriage.visible=false
	motor=_loop("motor",61.,10.)
	wind=_loop("wind",27.,5.)
	_park(1)
	previous=g.player.position

func _child(parent,label,p):
	var node=Node3D.new()
	parent.add_child(node)
	node.name=label
	node.position=p
	return node

func _audio():
	# Original monophonic recordings synthesized at 24 kHz. Packaging raw PCM
	# with the other survey blobs keeps import and export deterministic.
	for key in AUDIO:
		if g.audio.has("south_"+key):continue
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=24000
		wav.stereo=false
		wav.data=FileAccess.get_file_as_bytes("res://assets/southtown/"+key+".land")
		if key in ["motor","wind"]:
			wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wav.loop_end=wav.data.size()/2
		g.audio["south_"+key]=wav

func _loop(key,max_distance,radius):
	var node=AudioStreamPlayer3D.new()
	node.stream=g.audio["south_"+key]
	node.max_distance=max_distance
	node.unit_size=radius
	node.volume_db=-35.
	node.position=Vector3(.0,.73,.0)
	carriage.add_child(node)
	return node

func _fx(key,db,pos,scale=1.):
	if g.testing:return
	g.sound("south_"+key,db,scale,pos)

func _soundscape(dt):
	if paused or g.testing:return
	if speed<.161 or not carriage.visible or carriage.position.distance_squared_to(g.player.position)>4900.:
		if motor.playing:motor.stop()
		if wind.playing:wind.stop()
		return
	var throttle=clampf(speed/MAX_SPEED,.0,1.)
	if not motor.playing:motor.play()
	if not wind.playing:wind.play()
	motor.pitch_scale=.58+.649*throttle
	motor.volume_db=-34.+11.*sqrt(throttle)
	wind.volume_db=-45.+18.*throttle
	wind.pitch_scale=.81+.347*throttle
	joint-=dt*speed
	if joint<=.0:
		joint+=11.76
		_fx("joint",-20.+7.*throttle,carriage.position,.844+throttle*.273+sin(time*1.952)*.041)

func set_paused(value:bool):
	paused=value
	for sound in [motor,wind]:
		if is_instance_valid(sound):sound.stream_paused=paused

func _nearest(p:Vector3,distance:float=74.)->int:
	var limit=distance*distance
	var nearest=-1
	for i in 3:
		var d=p.distance_squared_to(S[i])
		if d<limit:
			nearest=i
			limit=d
	return nearest

func arrival(id:int)->Dictionary:
	var i=clampi(id-25 if id>=25 else id,0,2)
	var p=HANDOFF
	if i==2:p.x=-p.x
	return {"pos":S[i]+p,"yaw":[-2.04,2.012,2.091][i],"pitch":-.033}

func protected(p:Vector3,margin:float=.0)->bool:
	return Reserve.groves(p.x,p.z,margin)

func on_track(p:Vector3)->bool:
	if Reserve.harbor(p.x,p.z):return true
	if p.x<Rail.START-19. or p.x>Rail.END+19. or p.z<2244. or p.z>2600.:return false
	if p.x>Rail.START-2. and p.x<Rail.END+2. and absf(p.z-Grade.axis(p.x))<5.312:return true
	for origin in S:
		var q=p-origin
		if absf(q.x)<34.711 and q.z>-39.13 and q.z<21.431:return true
	return false

func inside(p:Vector3)->bool:
	if fishing.inside(p):return true
	var i=_nearest(p)
	if i<0:return false
	var q=p-S[i]-Shop.offset(i)
	return absf(q.x)<4.216 and absf(q.z)<3.748 and q.y>-.331 and q.y<3.362

func mouse(rel:Vector2)->bool:
	if not active:return false
	view.x=wrapf(view.x-rel.x*.00206*g.sens,-PI,PI)
	view.y=clampf(view.y-rel.y*.00206*g.sens,-1.259,1.342)
	_pose()
	return true

func _park(i):
	parked=i
	target=i
	train_x=S[i].x
	direction=-1 if i==2 else 1
	phase=STOPPED
	timer=.0
	speed=.0
	opening=1.
	requested=false
	brake=false
	_update_car()
	car.show_service(i+direction)

func _summon(i):
	var sign=1 if i==2 or (i==1 and parked==0) else -1
	train_x=S[i].x-sign*35.19
	target=i
	direction=sign
	speed=9.14
	opening=.0
	phase=ARRIVING
	brake=false
	requested=false
	timer=.0
	_update_car()
	car.show_service(i)
	_fx("tram",-8.,carriage.position,.93)
	g.notice("远处传来两声电铃。请在站台黄线后等候。",2.8)

func _service(i,p):
	if i==1:return 2 if p.x>=S[i].x else 0
	return 1

func _board(i):
	if parked!=i:
		if phase==STOPPED:_summon(i)
		return
	var next=_service(i,g.player.position)
	direction=1 if next>i else -1
	board_side=1 if g.player.position.x>S[i].x else -1
	target=next
	active=true
	g.building=false
	g.ads=false
	g.burst=0
	g.arms.visible=false
	w.binoculars=false
	g.player.velocity=Vector3.ZERO
	requested=false
	timer=2.19
	phase=CLOSING
	view=Vector2(-2.192*direction,-.064)
	car.show_service(target)
	_fx("tram",-12.,carriage.position,1.011)
	_pose()
	g.notice("去往  "+NAMES[next]+"    /    鼠标环顾    ·    行车中按 E 预约下车",3.062)

func _depart():
	timer=.0
	phase=MOVING
	requested=false
	brake=false
	speed=.0
	joint=3.127
	car.show_service(target)

func _dock():
	var carrying=active
	var finish=requested
	var journey_direction=direction
	_park(target)
	opening=.0
	car.set_open(opening)
	_fx("arrival",-12.,carriage.position)
	if carrying:
		trips+=1
		phase=DWELL
		timer=WAIT
		direction=journey_direction if parked==1 else (-1 if parked==2 else 1)
		target=parked+direction
		car.show_service(target)
		requested=finish
		g.notice("到站了    ·    "+NAMES[parked]+"    /    "+("即将下车" if requested else "E 下车，留在座位上将继续乘车"),3.237)
	else:
		g.notice(NAMES[parked]+"    /    车门已开，靠近黄线按 E 入座。",3.116)

func _exit(i,announce=true):
	var place=arrival(i+25)
	if i==1:place.pos.x=S[i].x+HANDOFF.x*board_side
	active=false
	g.player.position=place.pos
	g.player.velocity=Vector3.ZERO
	g.cam.fov=69.
	g.arms.visible=true
	g.yaw=.0
	g.pitch=-.101
	g.update_cam()
	_park(i)
	previous=g.player.position
	if announce:
		if i==1:g.notice("海萤站    /    北边是茶房。沿站台走到东端，过道口向南是港口商店街。",4.683)
		else:g.notice(NAMES[i]+"    /    朝北下站台，前往 "+Halt.SIGNS[i]+"。东侧有旅行印。",3.417)
	_delay=.35
	if motor.playing:motor.stop()
	if wind.playing:wind.stop()

func _update_car():
	var orientation=Rail.tangent(train_x)
	var pace=clampf(speed/MAX_SPEED,.0,1.)
	var shake=pace*(.0071*sin(roll*.312)+.0039*sin(roll*.739))
	var point=Rail.at(train_x)+orientation.y*shake
	var body=orientation*Basis(Vector3.RIGHT,.0049*pace*sin(roll*.261))
	_ride_frame=Transform3D(body,point)
	carriage.transform=_ride_frame
	car.set_open(opening)

func _pose():
	var pace=clampf(speed/MAX_SPEED,.0,1.)
	var eye=Vector3(-2.623*board_side,SEAT_HEIGHT+.0041*pace*sin(roll*.516),-.713+.0093*pace*sin(roll*.323))
	var frame=_ride_frame
	g.player.velocity=Vector3.ZERO
	g.player.position=frame*Vector3(eye.x,Car.BOARD,eye.z)
	var gaze=Basis.from_euler(Vector3(view.y,view.x,.0))
	var orient=frame.basis*gaze
	g.cam.global_transform=Transform3D(orient,frame*eye)
	g.cam.fov=70.5
	g.arms.visible=false
	var angles=orient.get_euler()
	g.yaw=angles.y
	g.pitch=angles.x

func _drive(dt):
	if phase==STOPPED:
		if opening<1.:
			opening=move_toward(opening,1.,dt*1.141)
			car.set_open(opening)
		return
	if phase==DWELL:
		timer=maxf(.0,timer-dt)
		opening=move_toward(opening,1.,dt*1.141)
		car.set_open(opening)
		if requested and opening>.849:
			_exit(parked)
			return
		if timer<=.0:
			phase=CLOSING
			timer=2.19
			_fx("tram",-12.,carriage.position)
	elif phase==CLOSING:
		var last=timer
		timer=maxf(.0,timer-dt)
		if last>1.41 and timer<=1.41:_fx("slide",-7.,carriage.position,.771)
		opening=clampf((timer-.231)*.876,.0,1.)
		car.set_open(opening)
		if timer<=.0:_depart()
	else:
		var goal=S[target].x
		var dx=absf(goal-train_x)
		var slope=maxf(.813,absf(Rail.tangent(train_x).x.x))
		var remaining=dx/slope
		var allowed=MAX_SPEED if phase==MOVING else 9.14
		var next_speed=minf(allowed,sqrt(2.*(BRAKE-.087)*remaining))
		speed=move_toward(speed,next_speed,dt*(ACCEL if speed<next_speed else BRAKE))
		var distance=minf(remaining,dt*speed)
		train_x+=slope*distance*direction
		roll+=distance
		if remaining<6.16 and not brake:
			brake=true
			_fx("brake",-14.,carriage.position)
		_update_car()
		if absf(goal-train_x)<.019:_dock()
	if active:_pose()

func step(dt):
	if paused:return
	time+=dt
	_delay=maxf(.0,_delay-dt)
	rest=maxf(.0,rest-dt)
	bell=maxf(.0,bell-dt)
	for i in 3:drinks[i]=maxf(.0,drinks[i]-dt)
	_drive(dt)
	var here=g.player.position
	var in_region=here.z>1636. and here.z<3168. and here.x>-1447. and here.x<1671.
	if not in_region:
		if root.visible:
			root.visible=false
			if motor.playing:motor.stop()
			if wind.playing:wind.stop()
		previous=here
		nearby=-1
		return
	root.visible=true
	nearby=_nearest(here,84.)
	# A map journey advances the empty train too. On foot, the same service
	# rolls in from the approach track only when someone requests a pickup.
	if not active and nearby>=0 and parked!=nearby and previous.distance_squared_to(here)>230.*230. and phase==STOPPED:
		if here.distance_squared_to(S[nearby])<18.*18.:_park(nearby)
	previous=here
	var darkness=w.land.night
	var rain=w.weather.level
	for pair in rails:pair[0].visible=here.distance_squared_to(pair[1])<674.*674.
	for place in landscape:place.cull(here,g.fast)
	fishing.step(dt,here,time,darkness)
	for i in 3:
		var ward=wards[i]
		var d2=here.distance_squared_to(S[i])
		ward.root.visible=d2<668.*668.
		if d2>121.*121.:continue
		ward.platform.tick(dt,time,w.hour,darkness)
		ward.lane.tick(time,darkness,train_x-S[i].x)
		ward.shop.tick(dt,time,darkness,rain,here-S[i]-Shop.offset(i))
		ward.staff.tick(dt,time,here)
		ward.keeper.tick(dt,time,here)
		if not active and bell<=.0 and d2<44.*44.:
			bell=8.99+fposmod(time*1.307,10.31)
			_fx("furin",-17.,S[i]+Shop.offset(i)+Vector3(-2.13,2.619,4.796),[.827,1.059,1.232][tune] if i==0 else .817+.101*i)
	carriage.visible=here.distance_squared_to(carriage.position)<669.*669.
	if carriage.visible:
		if phase==STOPPED:
			var aim=_service(parked,here)
			car.show_service(aim)
		car.animate(time,darkness,rain,direction)
		passengers.tick(time,here)
	_soundscape(dt)


func _focus(i):
	if i<0 or active:return ""
	var ward=wards[i]
	var here=g.player.position
	var local=here-S[i]
	var rel=local-Shop.offset(i)
	if absf(local.y-Halt.FACE)<.741 and local.z>-6.172 and local.z< -1.041:
		if local.distance_to(Halt.STAMP)<1.966:return "stamp"
		if local.distance_to(Halt.VEND)<1.857:return "vend"
		if ward.staff.nearby(here,g.cam):return "master"
		if absf(local.x)<5.678 and local.z> -4.495:return "ride"
	if rel.y>-.321 and rel.y<1.219:
		if absf(rel.x)<1.227 and absf(rel.z-Shop.DOOR.z)<1.98:return "door"
		if rel.x>1.061 and rel.x<3.624 and absf(rel.z-Shop.SASH.z)<1.732:return "window"
		if rel.x>-3.54 and rel.x< -1.089 and rel.z>3.827 and rel.z<6.218:return "bell"
		if rel.z<.47 and rel.z> -1.612 and absf(rel.x)<2.798:
			if rel.x>.789 and ward.keeper.nearby(here,g.cam):return "host"
			if rel.x< -1.376:return "journal"
			return "service"
	return ""

func _count(bits):
	return (bits&1)+((bits>>1)&1)+((bits>>2)&1)

func prompt()->String:
	if active:
		if phase==DWELL:return "E  下车    /    "+NAMES[parked]+"    ·    %d 秒后开往  %s"%[ceili(timer),NAMES[target]]
		if phase==CLOSING:return "E  下车    /    车门将关闭    ·    开往 "+NAMES[target]
		var station="下一站  "+NAMES[target]
		var status="取消预约" if requested else "预约下车"
		return "E  "+status+"    /    "+station+"    ·    %d km/h   ·   鼠标环顾"%roundi(speed*3.6)
	if _delay>.0:return ""
	var spot=fishing.prompt()
	if spot!="":return spot
	var i=_nearest(g.player.position)
	if i<0:return ""
	var ward=wards[i]
	var shop=ward.shop
	var what=_focus(i)
	match what:
		"ride":
			if phase==ARRIVING:return "南岸线    ·    电车进站，请在黄线后候车"
			if parked!=i:return "E   等候电车    /    "+NAMES[i]+"  ·  南岸线"
			var dest=_service(i,g.player.position)
			return "E   乘电车去 "+NAMES[dest]+("    /    另一头车门反向发车" if i==1 else "    /    可到下一站换乘")
		"master":return "E   交谈    /    "+ward.staff.tag+"    ·    "+("回报近况" if (visited&(1<<i)) and not (helped&(1<<i)) else NAMES[i])
		"host":return "E   交谈    /    "+ward.keeper.tag
		"stamp":return "E   "+("补盖" if ticket&(1<<i) else "收集")+"旅行印    /    "+NAMES[i]+"    ·    %d / 3"%_count(ticket)
		"vend":return "E   弹珠汽水    /    "+("正在补货  %d 秒"%ceili(drinks[i]) if drinks[i]>.0 else "取一瓶冰饮")
		"door":return "E   "+("合上" if shop.open else "推开")+"格子门    /    "+Halt.SIGNS[i]
		"window":return "E   "+("拉回木窗" if shop.air else "推窗听风")+"    /    "+Halt.SIGNS[i]
		"bell":return "E   轻拨檐下风铃    /    "+NAMES[i]
		"journal":return "E   翻开旅人留言簿    /    已留名 %d 处"%_count(chapter)
		"service":
			if shop.special>.0:return ["风铃正互相应和","正在注茶","铃声穿过参道"][i]
			return "E   "+["为五只玻璃风铃校音",("茶叶还在舒展  %d 秒"%ceili(rest) if rest>.0 else "倒一碗焙茶，尝团子"),"拉动铃绳祈愿"][i]+"    /    "+Halt.SIGNS[i]
	return ""

func interact()->bool:
	if active:
		if phase in [DWELL,CLOSING]:_exit(parked)
		else:
			requested=not requested
			_fx("coin",-15.,g.player.position,1.229 if requested else .873)
			g.notice(("已预约在 "+NAMES[target]+" 下车" if requested else "已取消预约。停车后仍可按 E 下车。"),2.37)
		return true
	if _delay>.0:return false
	if fishing.interact():return true
	var here=g.player.position
	var i=_nearest(here)
	if i<0:return false
	var ward=wards[i]
	var shop=ward.shop
	var key=_focus(i)
	var q=here-S[i]-Shop.offset(i)
	match key:
		"ride":
			if phase==ARRIVING:
				g.notice("电车正在进站。请在黄线后稍候。")
			else:_board(i)
		"master":_discuss(i)
		"host":
			ward.keeper.talk(4.16)
			g.notice(ward.keeper.tag+"    /    "+ADVICE[i],4.73)
		"stamp":_collect(i)
		"vend":
			if drinks[i]>.0:g.notice("刚取过一瓶。再等 %d 秒吧。"%ceili(drinks[i]))
			else:
				ward.platform.soda_t=1.66
				drinks[i]=116.
				_fx("coin",-6.,here)
				_feed(3.,21.,19.)
				g.notice("柚子汽水    /    瓶口的玻璃珠落了下来。补充水分和体力。",3.231)
		"door":
			if shop.open and absf(q.z-3.685)<.485:
				g.notice("往前或往后挪一步，门就能关上了。")
				return true
			shop.open=not shop.open
			_fx("slide",-6.,here,1.073 if shop.open else .926)
			if shop.open:
				_fx("furin",-13.,here,.829+.083*i)
				g.notice(Halt.SIGNS[i]+"    /    柜台中央可体验，左边是旅人簿，右边可找店主。",3.591)
		"window":
			shop.air=not shop.air
			_fx("slide",-9.,here,1.217)
			if shop.air:
				shop.gust=2.437
				_fx("furin",-9.,here,.952-.063*i)
				g.notice(["风穿进来，架上的铜舌轻轻碰了一下。","海风吹散了茶雾，能闻到淡淡的盐味。","窗外落满樱花。绘马在参道旁轻轻晃动。"][i],3.183)
		"bell":
			shop.gust=2.437
			_fx("furin",-6.,here,[.827,1.059,1.232][tune] if i==0 else [1.,1.047,.924][i])
		"journal":
			chapter|=1<<i
			_fx("stamp",-13.,here,.844)
			g.notice(["旅人簿    /    「妈妈，把玻璃铃挂在门口，我下车就知道哪间是家。」","旅人簿    /    「明天要是还有雾，我们就留下来多喝一壶茶。」","旅人簿    /    「把赶路人的名字写在这里，山里的铃就不会忘记。」"][i],4.963)
		"service":_service_action(i)
		_:return false
	return true

func _discuss(i):
	var flag=1<<i
	var actor=wards[i].staff
	var line=Resident.TASK[i]
	var changed=false
	if visited&flag:
		if not (helped&flag):
			helped|=flag
			changed=true
			line=Resident.THANKS[i]
			if g.camp.enabled:
				g.camp.d.food+=1
				line+="    ·    口粮 +1"
		else:line=Resident.AGAIN[i]
	elif spoken&flag:
		line="沿站台中央的坡道下去，正对面就是"+Halt.SIGNS[i]+"。用过柜台再来找我。"
	spoken|=flag
	actor.talk(4.535)
	g.notice(actor.tag+"    /    "+line,5.368)
	if changed:g.save()

func _collect(i):
	var platform=wards[i].platform
	if platform.stamp_t>.0:return
	var already=ticket&(1<<i)
	ticket|=1<<i
	platform.stamp_t=1.
	for ward in wards:ward.platform.update_stamps(ticket)
	if not already:platform.ticket.visible=false
	_fx("stamp",-3.,S[i]+Halt.STAMP,1.027+.045*i)
	if ticket==7 and not reward:
		reward=true
		_fx("arrival",-8.,g.player.position,1.286)
		var text="南岸三印集齐    /    获得沿线居民的车窗纪念牌"
		if g.camp.enabled:
			g.camp.d.food+=3
			text+="    ·    口粮 +3"
		_award()
		g.notice(text,4.67)
	else:
		g.notice("印册    /    "+NAMES[i]+("  已收录" if already else "  已盖章")+"    ·    %d / 3"%_count(ticket))
	if not already:g.save()

func _award():
	for plate in car.badges:plate.visible=reward

func _feed(food,water,stamina):
	g.stamina=minf(100.,g.stamina+stamina)
	if g.camp.enabled:
		g.camp.d.hunger=minf(100.,g.camp.d.hunger+food)
		g.camp.d.thirst=minf(100.,g.camp.d.thirst+water)

func _service_action(i):
	var shop=wards[i].shop
	if shop.special>.0:return
	if i==1 and rest>.0:
		g.notice("刚泡好一碗，再等 %d 秒让茶叶舒展开。"%ceili(rest))
		return
	var pose=S[i]+Shop.offset(i)+Shop.BENCH
	wards[i].keeper.talk(2.621)
	var line=""
	if i==0:
		shop.special=2.74
		tune=(tune+1)%3
		_fx("furin",-4.,pose,[.827,1.059,1.232][tune])
		line="弯铜舌，调铃音    /    "+["晚风","雨音","初晴"][tune]+"    ·    檐下也会响起这个调子"
	elif i==1:
		shop.special=2.91
		rest=132.
		_fx("tea",-4.,pose)
		_feed(19.,34.,38.)
		line="海萤焙茶和三色团子    /    补充食物、水分和体力"
	else:
		shop.special=3.47
		_fx("suzu",-5.,pose)
		line=FORTUNE[wish%4]
		wish=(wish+1)%4
		_feed(.0,.0,13.)
	var first=not (visited&(1<<i))
	visited|=1<<i
	if first:line+="    ·    回站台和居民聊聊"
	g.notice(line,5.14)
	if first:g.save()

func state()->Dictionary:
	var where=parked
	if active:
		where=_nearest(g.player.position,2600.)
		if where<0:where=parked
	var doors=0
	var air=0
	for i in 3:
		if wards[i].shop.open:doors|=1<<i
		if wards[i].shop.air:air|=1<<i
	return {"station":where,"passenger":active,"ticket":ticket,"reward":reward,"visits":visited,"staff":spoken,"returned":helped,"diary":chapter,"wish":wish,"tune":tune,"doors":doors,"air":air,"tea":rest,"drinks":drinks.duplicate(),"trips":trips,"fishing":fishing.state()}

func stop():
	fishing.stop()
	if active:_exit(maxi(0,_nearest(g.player.position,2600.)),false)
	elif phase!=STOPPED:_park(parked)
	set_paused(false)
	motor.stop()
	wind.stop()
	nearby=-1
	_delay=.0
	previous=Vector3.ZERO
	for ward in wards:
		ward.staff.reset()
		ward.keeper.reset()
	root.visible=false

func restore(data):
	if not data is Dictionary:data={}
	stop()
	fishing.restore(data.get("fishing",{}))
	_park(clampi(int(data.get("station",1)),0,2))
	ticket=int(data.get("ticket",0))&7
	reward=ticket==7 or bool(data.get("reward",false))
	visited=int(data.get("visits",0))&7
	spoken=int(data.get("staff",0))&7
	helped=int(data.get("returned",0))&7
	chapter=int(data.get("diary",0))&7
	trips=maxi(0,int(data.get("trips",0)))
	tune=posmod(int(data.get("tune",0)),3)
	wish=posmod(int(data.get("wish",0)),4)
	rest=clampf(float(data.get("tea",.0)),.0,132.)
	var supplies=data.get("drinks",[])
	for i in 3:
		drinks[i]=clampf(float(supplies[i]),.0,116.) if supplies is Array and supplies.size()>i else .0
		var ward=wards[i]
		ward.platform.update_stamps(ticket)
		ward.platform.stamp_t=.0
		ward.platform.soda_t=.0
		ward.platform.soda.visible=false
		ward.shop.open=(int(data.get("doors",0))&(1<<i))!=0
		ward.shop.air=(int(data.get("air",0))&(1<<i))!=0
		ward.shop.special=.0
		ward.shop.gust=.0
		ward.shop.tick(1.68,time,w.land.night,w.weather.level,g.player.position-S[i]-Shop.offset(i))
	_award()
	if bool(data.get("passenger",false)):
		_exit(parked,false)
	elif not data.has("fishing") and Reserve.harbor(g.player.position.x,g.player.position.z) and absf(g.player.position.y-S[1].y)<18.:
		_exit(1,false)
	elif data.is_empty() and on_track(g.player.position):
		var site=_nearest(g.player.position)
		if site>=0 and absf(g.player.position.y-S[site].y)<7.362:
			_exit(site,false)
	previous=g.player.position
	_delay=.0
	step(.0)
