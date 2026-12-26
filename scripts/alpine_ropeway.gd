extends RefCounted

const Builder=preload("res://scripts/alpine_work.gd")
const SOUTH=Vector3(-2465,111,207)
const NORTH=Vector3(-2680,318,-735)
const GAUGE=2.443
const GEAR=3.748
const DURATION=59.8
const LEAVE=2.54
const LAND=2.38
const TOTAL=DURATION+LEAVE+LAND
const POSTS=[.0,.061,.165,.29,.41,.536,.673,.787,.866,.928,.969,1.]
const RISE=[.173,14.7,17.3,23.8,17.8,20.7,18.4,19.3,21.,22.4,13.66,3.157]
var owner
var w
var g
var shop
var root
var ready=false
var riding=false
var time=.0
var origin=0
var reversed=false
var angle=atan2(SOUTH.x-NORTH.x,SOUTH.z-NORTH.z)
var span=Vector2(NORTH.x-SOUTH.x,NORTH.z-SOUTH.z).length()
var frame=Transform3D(Basis(Vector3.UP,angle),SOUTH)
var back=frame.affine_inverse()
var rides=[]
var cars=[]
var entrances=[]
var landing=[]
var park=[]
var rollers=[]
var panes=[]
var motor
var previous=.0
var load_point=Vector3.ZERO
var last_d=.0
var travel=.0
var ticket=.0
var joined=false
var exit_sound=false

func _init(system):
	owner=system
	w=owner.w
	g=owner.g

func state():
	return {"ride":riding,"north":reversed,"from":origin,"time":time}

func restore(data):
	stop()
	reversed=bool(data.get("north",false))
	origin=clampi(int(data.get("from",0)),0,1)
	riding=bool(data.get("ride",false))
	if riding:
		build()
		time=clampf(float(data.get("time",LEAVE)),LEAVE,TOTAL-.025)
		load_point=Vector3(0.,level(origin)+.056,-span*origin)
		previous=_progress(time)
		joined=true
		exit_sound=false
		for c in park:c.collision_layer=0
		_update()
	elif ready:_park()

func near(p):
	var q=back*p
	return absf(q.x)<808. and q.z<690. and q.z> -span-690.

func corridor(p,border):
	var q=back*p
	if absf(q.x)>8.+border:return false
	if q.z>7.+border or q.z< -span-22.-border:return false
	return absf(p.y-(SOUTH.y+height(clampf(-q.z/span,0.,1.))))<10.+border

func level(i):
	return .173 if i==0 else 207.+3.157

func height(t):
	# The car follows exactly the same parabolic spans as the rendered rope.
	for i in range(1,POSTS.size()):
		if t<=POSTS[i]:
			var d=POSTS[i]-POSTS[i-1]
			var u=clampf((t-POSTS[i-1])/d,.0,1.)
			var sag=minf(4.91,.000279*d*d*span*span)
			return 207.*t+lerpf(RISE[i-1],RISE[i],u)-sag*4.*u*(1.-u)
	return level(1)

func _progress(t):
	var s=clampf(t-LEAVE,.0,DURATION)
	var ramp=4.57
	var d=s-ramp*.5
	if s<ramp:d=.5*s*s/ramp
	elif s>DURATION-ramp:d=DURATION-ramp-.5*pow(DURATION-s,2.)/ramp
	return clampf(d/(DURATION-ramp),.0,1.)

func station(p):
	if not ready or riding:return -1
	var q=back*p
	if absf(q.x)>1.25:return -1
	for i in 2:
		var local_z=(q.z+span*i)*(1.-2.*i)
		if absf(q.y-level(i))<.721 and local_z> -1.87 and local_z<4.491:return i
	return -1

func build():
	if ready:return
	ready=true
	shop=Builder.new(owner,SOUTH,"BerninaLift",3263)
	root=shop.root
	root.rotation.y=angle
	for j in range(1,POSTS.size()-1):_tower(j)
	for s in [-1.,1.]:
		for j in range(1,POSTS.size()):
			var start=POSTS[j-1]
			var end=POSTS[j]
			var last=Vector3(s*GAUGE,height(start)+GEAR,-span*start)
			for sub in range(1,10):
				var t=lerpf(start,end,float(sub)/9.)
				var next=Vector3(s*GAUGE,height(t)+GEAR,-span*t)
				shop.pipe(last,next,.053,"323336")
				shop.pipe(last+Vector3(.0,.284,.0),next+Vector3(.0,.284,.0),.032,"353332")
				last=next
	shop.flush()
	for i in 2:
		_terminal(i)
		_car(i)
	_park()
	evening(maxf(owner.night,.0))

func _tower(j):
	var k=shop.k
	var f=POSTS[j]
	var z=-f*span
	var tip=height(f)+GEAR+.722
	var site=frame*Vector3(.0,.0,z)
	var foot=w.height(site.x,site.z)-SOUTH.y-.35
	var high=maxf(4.,tip-foot)
	var segments=maxi(2,ceili(high/5.331))
	var base=minf(3.27,.55+high*.051)
	for side in [-1.,1.]:
		for depth in [-1.,1.]:
			var a=Vector3(base*side,foot,z+depth*base)
			var b=Vector3(.513*side,tip,z+depth*.513)
			shop.rod(a,b,.244,"73887e","steel")
			var target=frame*a
			var low=w.height(target.x,target.z)-SOUTH.y
			var block_top=maxf(foot+.99,low+.451)
			var block_low=minf(foot,low)-.611
			shop.block(Vector3(a.x,(block_top+block_low)*.5,a.z),Vector3(1.18,block_top-block_low,1.18),"adaca2","wall")
			var v=a.lerp(b,.908)
			shop.k.solid((a+v)*.5,Vector3(.215,a.distance_to(v),.215),null,Quaternion(Vector3.UP,(v-a).normalized()).get_euler())
	for s in range(segments):
		var a=float(s)/segments
		var b=float(s+1)/segments
		var w0=lerpf(base,.513,a)
		var w1=lerpf(base,.513,b)
		for n in 4:
			var d=Vector3(1.,.0,1.).rotated(Vector3.UP,PI*.5*n)
			var other=d.rotated(Vector3.UP,PI*.5)
			var start=Vector3(.0,lerpf(foot,tip,a),z)
			var end=Vector3(.0,lerpf(foot,tip,b),z)
			shop.rod(start+d*w0,start+other*w0,.143,"75847d","steel")
			shop.rod(start+d*w0,end+other*w1,.106,"88948b","steel")
			shop.rod(start+other*w0,end+d*w1,.084,"7c8a83","steel")
	shop.timber(Vector3(.0,tip,z),Vector3(6.64,.324,1.17),"68877a","enamel")
	for s in [-1.,1.]:
		shop.rod(Vector3(.0,tip-1.23,z),Vector3(1.317*s,tip,z),.177,"6f7663","steel")
		shop.timber(Vector3(s*GAUGE,tip-.145,z),Vector3(.716,.198,2.52),"e3a844","enamel")
		for step in [-.83,.0,.83]:
			k.b(Vector3(s*GAUGE,tip-.394,z+step),Vector3(.548,.28,.548),"44443e","steel","round",Vector3(.0,.0,PI*.5))

func _terminal(id):
	var k=shop.k
	var sign_z=1.-id*2.
	var y=level(id)
	k.at(Vector3(.0,y,-id*span),PI*id)
	# Both cabins open towards the middle island. The uphill platform has a
	# continuous timber ramp so a player can walk up without jumping.
	shop.block(Vector3(0.,-.157,1.25),Vector3(2.481,.314,7.36),"d4b488","oak")
	for side in [-1.,1.]:
		shop.timber(Vector3(side*1.146,.006,1.25),Vector3(.095,.01,7.28),"d7a036","enamel")
		shop.fence(Vector3(side*1.19,.0,.853),Vector3(side*1.19,.0,4.91),3,1.03,"8c6144")
		shop.fence(Vector3(side*1.19,.0,-2.41),Vector3(side*1.19,.0,-.821),1,1.03,"956a45")
		for z in [-1.87,1.58,4.12]:
			var base=3.457 if id==1 else .517
			shop.block(Vector3(side*4.213,(4.12-base)*.5,z),Vector3(.336,4.12+base,.334),"956d4d","oak")
			shop.timber(Vector3(side*4.213,.027,z),Vector3(.414,.73,.422),"818b86","steel")
			shop.rod(Vector3(side*4.213,3.029,z),Vector3(side*3.214,4.27,z),.185,"b7855c")
			if side<.0:shop.timber(Vector3(.0,5.158 if z<.0 else 4.55,z),Vector3(8.97,.253,.25),"845737","plank")
		var a=Vector3(.0,6.15,1.12)
		var b=Vector3(4.98*side,4.489,1.12)
		var r=Vector3(0.,0.,-side*.322)
		shop.timber((a+b)*.5,Vector3(5.31,.21,7.37),"976347","oak",r)
		shop.timber((a+b)*.5+Vector3.UP*.125,Vector3(5.37,.121,7.391),"6a605d","slate",r)
		for z in [-2.562,4.808]:
			shop.timber(Vector3((a.x+b.x)*.5,5.32,z),Vector3(5.394,.271,.147),"c69561","plank",r)
		shop.timber(Vector3(3.97*side,4.222,1.15),Vector3(.255,.31,7.15),"916549","plank")
		shop.rod(Vector3(.0,4.609,4.12),Vector3(2.706*side,5.135,4.12),.182,"a8784c")
		shop.light(Vector3(side*1.55,3.214,3.42),3.5,6.32)
		shop.timber(Vector3(side*1.985,3.937,4.491),Vector3(.078,.96,.091),"3b312a","steel")
		if id==1:
			shop.timber(Vector3(side*.816,-1.61,1.33),Vector3(.31,3.41,.42),"8a694a","oak")
			shop.timber(Vector3(side*.816,-1.61,4.5),Vector3(.31,3.41,.42),"8a694a","oak")
	shop.fence(Vector3(-1.19,.0,-2.37),Vector3(1.19,.0,-2.37),2,1.034)
	shop.timber(Vector3(0.,3.514,4.508),Vector3(4.624,1.081,.159),"244b42","enamel")
	shop.timber(Vector3(0.,3.514,4.596),Vector3(4.481,.951,.041),"bc964e","bell")
	shop.timber(Vector3(0.,3.514,4.622),Vector3(4.427,.894,.031),"254e42","enamel")
	shop.placard("山口站    ·    318 m" if id==1 else "牧谷站    ·    111 m",Vector3(.0,3.656,4.653),.361,"ffe8ba",.0,true)
	shop.placard("T A L F A H R T      /     下  行" if id==1 else "B E R G F A H R T      /     上  行",Vector3(.0,3.276,4.656),.161,"f4dbb6",.0,true)
	for z in [-.176,2.339]:
		shop.timber(Vector3(.0,GEAR+.603,z),Vector3(5.372,.217,.198),"65746b","enamel")
		shop.timber(Vector3(.0,GEAR+.861,z),Vector3(.436,1.298,.439),"424b45","enamel")
		for sx in [-1.,1.]:
			shop.timber(Vector3(sx*GAUGE,GEAR+.408,z),Vector3(.318,.563,.268),"75674d","steel")
			k.b(Vector3(sx*GAUGE,GEAR+.087,z),Vector3(.311,.578,.317),"be8947","bell","round",Vector3(.0,.0,PI*.5))
		k.b(Vector3(.0,GEAR+.174,z),Vector3(1.74,.162,1.74),"96522e","steel","round")
		k.b(Vector3(.0,GEAR+.253,z),Vector3(.633,.263,.633),"d09944","bell","round")
	for sx in [-1.,1.]:
		shop.pipe(Vector3(sx*GAUGE,GEAR,.0),Vector3(sx*GAUGE,GEAR,2.736),.053,"34332f","steel")
		shop.pipe(Vector3(sx*GAUGE,GEAR+.284,.0),Vector3(sx*GAUGE,GEAR+.284,2.736),.033,"34332f","steel")
		shop.timber(Vector3(sx*GAUGE,GEAR+.361,1.696),Vector3(.263,.112,3.761),"6c8274","enamel")
		shop.rod(Vector3(sx*1.759,GEAR+.622,2.369),Vector3(sx*2.386,GEAR-.093,2.369),.12,"53594d","steel")
		shop.rod(Vector3(sx*GAUGE,GEAR+.251,2.732),Vector3(sx*3.857,4.215,3.214),.106,"737f76","steel")
	if id==1:
		var high=RISE[-1]
		var len_ramp=15.
		var tilt=atan2(high,len_ramp)
		var stem=Vector3(0.,-high*.5,4.91+len_ramp*.5)
		shop.block(stem+Vector3(0.,-.131,.0),Vector3(2.45,.249,sqrt(high*high+len_ramp*len_ramp)+.126),"cab18e","oak",Vector3(tilt,0.,0.))
		for j in 31:
			var pos=Vector3(.0,-high*j/30.,4.91+j*.5)
			shop.timber(pos,Vector3(2.42,.031,.071),"ad8d68","plank",Vector3(tilt,0.,0.))
			if j%5!=0:continue
			for side in [-1.,1.]:
				var base=pos+Vector3(side*1.194,.0,.0)
				shop.timber(base+Vector3.UP*.539,Vector3(.111,1.091,.113),"936645","oak")
				if j<30 and j%10==0:shop.timber(base-Vector3.UP*((high+pos.y)*.5),Vector3(.172,high+pos.y+.136,.173),"7c5536","oak")
		for side in [-1.,1.]:
			var base=stem+Vector3(1.194*side,.0,.0)
			for level_y in [.43,1.021]:
				shop.timber(base+Vector3.UP*level_y,Vector3(.101,.101,15.379),"b68962","plank",Vector3(tilt,0.,0.))
			k.solid(base+Vector3.UP*.52,Vector3(.095,1.02,15.31),null,Vector3(tilt,0.,0.))
	else:
		shop.block(Vector3(.0,-.14,5.52),Vector3(2.46,.097,1.348),"a7845e","oak",Vector3(.132,.0,.0))
	shop.flush(618.)

func _car(id):
	var cabin=Builder.new(owner,Vector3.ZERO,"Cabin"+str(id),3284+id)
	var k=cabin.k
	var enamel=ShaderMaterial.new()
	enamel.shader=preload("res://scripts/alpine_enamel.gdshader")
	enamel.set_shader_parameter("oxide",k.mats.rust.albedo_texture)
	k.mats.enamel=enamel
	var side=1.-id*2.
	var red="a33024" if id==0 else "b23927"
	var white="f3e5cb"
	var frame_dark="243130"
	var pane="bcd5de12"
	var n=cabin.root
	n.reparent(root,false)
	cars.append(n)
	cabin.timber(Vector3(.0,-.088,.0),Vector3(2.18,.186,3.604),"232b2e","steel")
	cabin.timber(Vector3(.0,-.063,.0),Vector3(2.285,.093,3.641),"adb9b2","enamel")
	cabin.timber(Vector3(.0,-.024,.0),Vector3(2.187,.047,3.523),"8a663e","oak")
	cabin.timber(Vector3(.0,2.436,.0),Vector3(2.31,.107,3.753),white,"enamel")
	cabin.timber(Vector3(.0,2.505,.0),Vector3(2.072,.069,3.465),"6f817c","enamel")
	for end in [-1.,1.]:
		var z=end*1.76
		cabin.timber(Vector3(.0,.447,z),Vector3(2.223,.904,.107),red,"enamel")
		cabin.timber(Vector3(.0,.724,z+end*.059),Vector3(2.23,.096,.035),white,"enamel")
		cabin.timber(Vector3(.0,.94,z),Vector3(2.22,.105,.141),frame_dark,"mullion")
		cabin.timber(Vector3(.0,2.29,z),Vector3(2.219,.277,.125),red,"enamel")
		cabin.timber(Vector3(.0,1.604,z),Vector3(2.072,1.324,.012),pane,"window")
		cabin.timber(Vector3(.0,.431,end*1.464),Vector3(2.065,.121,.432),"a36e4a","oak")
		cabin.timber(Vector3(.0,.661,end*1.628),Vector3(2.008,.256,.078),"a5723c","oak")
		for row in [-1.,1.]:
			var x=row*1.07
			cabin.timber(Vector3(x,1.182,z),Vector3(.109,2.436,.13),frame_dark,"mullion")
			cabin.timber(Vector3(x,1.549,end*.694),Vector3(.066,1.274,.073),frame_dark,"mullion")
			cabin.timber(Vector3(x,.438,end*1.221),Vector3(.106,.9,1.053),red,"enamel")
			cabin.timber(Vector3(x,.816,end*1.221),Vector3(.156,.125,1.053),white,"enamel")
			cabin.timber(Vector3(x,.955,end*1.221),Vector3(.118,.138,1.092),frame_dark,"mullion")
			cabin.timber(Vector3(x,1.599,end*1.221),Vector3(.013,1.25,1.07),pane,"window")
			cabin.pipe(Vector3(x*.91,.0,.711*end),Vector3(x*.91,2.391,.711*end),.044,"d5b171","bell")
			cabin.pipe(Vector3(row*.738,2.291,-1.65),Vector3(row*.738,2.291,1.65),.038,"c3ab83","bell")
			cabin.timber(Vector3(.911*row,.188,1.451*end),Vector3(.086,.434,.097),"4e4a44","steel")
			cabin.timber(Vector3(.902*row,2.303,1.807*end),Vector3(.115,.097,.062),"f3d698","glow")
		for q in 5:
			cabin.timber(Vector3((q-2)*.33,.314,z+end*.062),Vector3(.249,.013,.026),"763629","enamel")
		cabin.placard("B E R G     ·     0"+str(id+1),Vector3(0.,.522,z+end*.073),.168,"fce0b7",PI if end<0. else .0)
		cabin.timber(Vector3(end*1.073,2.28,.0),Vector3(.145,.276,3.544),red,"enamel")
		cabin.timber(Vector3(end*1.073,2.171,.0),Vector3(.14,.072,3.537),frame_dark,"mullion")
	for x in [-.117,.117]:
		for z in [-.755,.755]:
			cabin.rod(Vector3(x,2.51,z),Vector3(x,GEAR-.166,z*.48),.107,"454b4c","steel")
	cabin.timber(Vector3(.0,GEAR-.163,.0),Vector3(.63,.166,1.224),"534f48","enamel")
	for z in [-.399,.399]:
		k.b(Vector3(0.,GEAR+.021,z),Vector3(.302,.279,.302),"ac8641","bell","round",Vector3(.0,.0,PI*.5))
	cabin.timber(Vector3(-side*1.07,.438,0.),Vector3(.106,.9,1.391),red,"enamel")
	cabin.timber(Vector3(-side*1.07,.816,0.),Vector3(.156,.125,1.391),white,"enamel")
	cabin.timber(Vector3(-side*1.07,.955,0.),Vector3(.118,.138,1.391),frame_dark,"mullion")
	cabin.timber(Vector3(-side*1.07,1.599,0.),Vector3(.013,1.25,1.389),pane,"window")
	_detail(cabin,side)
	cabin.flush(699.)
	var doors=[]
	for d in [-1.,1.]:
		var door=Node3D.new()
		n.add_child(door)
		door.position=Vector3(side*1.155,.0,d*.336)
		k.part(door,Vector3(.0,.402,.0),Vector3(.061,.804,.672),k.uniform(red,.376,.328))
		k.part(door,Vector3(.0,.842,.0),Vector3(.065,.072,.684),k.uniform(white,.229,.439))
		k.part(door,Vector3(.0,1.488,.0),Vector3(.018,1.254,.664),k.uniform("678e9530",.0,.31,.0,true)).cast_shadow=0
		for rail in [-1.,1.]:k.part(door,Vector3(.0,1.09,rail*.311),Vector3(.066,2.188,.048),k.uniform(frame_dark,.232,.427))
		doors.append(door)
	entrances.append(doors)
	var blocker=StaticBody3D.new()
	n.add_child(blocker)
	k.solid(Vector3(.0,1.201,.0),Vector3(2.113,2.408,3.52),blocker)
	park.append(blocker)
	var light=cabin.light(Vector3(.0,2.253,.0),.82,3.66)
	light.omni_attenuation=1.77
	panes.append(light)
	rides.append(cabin)

func evening(dark):
	if not ready:return
	shop.evening(dark)
	for c in rides:c.evening(dark)


func _locate(q,open_fraction):
	for id in 2:
		var t=q if id==0 else 1.-q
		var car=cars[id]
		var y=height(t)
		var lean=sin(t*PI)
		car.position=Vector3(GAUGE*(id*2.-1.),y,-span*t)
		car.rotation=Vector3(.012*sin(t*187.1)*lean,.0,.024*sin(t*75.7)*lean)
		for i in 2:entrances[id][i].position.z=(i*2.-1.)*(.337+.722*open_fraction)

func _park():
	_locate(1. if reversed else .0,1.)
	for c in park:c.collision_layer=1

func _hum():
	if motor!=null or g.testing or not g.audio.has("alp_traction"):return
	motor=AudioStreamPlayer.new()
	motor.stream=g.audio["alp_traction"].duplicate()
	motor.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	motor.stream.loop_begin=0
	motor.stream.loop_end=motor.stream.data.size()/2
	motor.volume_db=-38.
	root.add_child(motor)
	motor.play()

func _quiet():
	if motor:
		motor.stop()
		motor.queue_free()
		motor=null

func _passenger():
	return (origin+int(reversed))%2

func board(id):
	if not ready or riding or station(g.player.global_position)!=id:return false
	origin=id
	time=.0
	previous=.0
	riding=true
	joined=false
	exit_sound=false
	load_point=back*g.player.global_position
	g.player.velocity=Vector3.ZERO
	g.yaw=angle+PI*id
	g.pitch=-.067
	g.rise=.0
	g.ads=false
	g.arms.visible=false
	for c in park:c.collision_layer=0
	g.update_cam()
	owner.sound("chime",-8.,1.118,g.player.global_position)
	return true

func prompt():
	if time<LEAVE:return "车门即将关闭    /    注意脚下"
	if time>=TOTAL-LAND:return "到站开门    /    正在下车"
	var metres=roundi(111.+height(travel))
	return ("上行 · 山口站" if origin==0 else "下行 · 牧谷站")+"    "+str(metres)+" m    /    "+str(ceili(TOTAL-time))+" 秒    E  直达"

func _update():
	var progress=_progress(time)
	var cable_position=1.-progress if origin==1 else progress
	travel=cable_position
	var door=1.-smoothstep(LEAVE-.914,LEAVE-.183,time)+smoothstep(TOTAL-LAND+.088,TOTAL-LAND+.94,time)
	_locate(1.-progress if reversed else progress,door)

func place():
	if not ready or not riding:return
	var id=_passenger()
	var cabin=cars[id]
	var visitor=cabin.transform*Vector3(.0,.037,-.294 if origin==0 else .294)
	var boarding=Vector3(.0,level(origin)+.037,-span*origin)
	var landing=Vector3(.0,level(1-origin)+.037,-span*(1-origin))
	if time<.666:visitor=load_point.lerp(boarding,smoothstep(.0,.666,time))
	elif time<1.531:visitor=boarding.lerp(visitor,smoothstep(.666,1.531,time))
	elif time>TOTAL-.285:visitor=landing
	elif time>TOTAL-LAND+1.036:visitor=visitor.lerp(landing,smoothstep(TOTAL-LAND+1.036,TOTAL-.285,time))
	g.player.global_position=frame*visitor
	g.player.velocity=Vector3.ZERO
	g.update_cam()

func skip():
	if not riding:return
	if time<TOTAL-LAND:
		time=TOTAL-LAND
		previous=1.
		_update()
		place()

func step(dt):
	if not riding:return
	time=minf(time+dt,TOTAL)
	var t=_progress(time)
	var speed=clampf((t-previous)*55.23/maxf(.001,dt),.0,1.)
	_update()
	place()
	if not joined and time>LEAVE-.3:
		joined=true
		owner.sound("roller",-9.,.837,g.player.global_position)
	if speed>.0:_hum()
	if motor:
		motor.pitch_scale=.69+.418*speed
		motor.volume_db=-42.+19.87*speed
	for j in range(1,POSTS.size()-1):
		var crossing=POSTS[j] if origin==0 else 1.-POSTS[j]
		if previous<crossing and t>=crossing:owner.sound("roller",-12.,.91+.047*(j%4),g.player.global_position)
	previous=t
	if not exit_sound and time>=TOTAL-LAND:
		exit_sound=true
		owner.sound("chime",-9.,.84,g.player.global_position)
		_quiet()
	if time>=TOTAL:
		riding=false
		reversed=not reversed
		_park()
		g.notice("到达山口站    /    沿木栈道下站，去山舍旁敲铜铃" if origin==0 else "到达牧谷站    /    沿山路向南可到夏牧场",3.7)

func stop():
	_quiet()
	if riding:
		var id=origin
		if _progress(time)>.5:
			reversed=not reversed
			id=1-origin
		var pose=back*g.player.global_position
		if absf(pose.x)<5.6 and absf(pose.z+travel*span)<8.3:
			g.player.global_position=frame*Vector3(.0,level(id)+.058,-span*id)
			g.player.velocity=Vector3.ZERO
		riding=false
	if ready:_park()

func _detail(c,side):
	# Roof ventilator, rocker covers, door sill, rubber gaskets and marker lamps.
	var k=c.k
	var x=-side*1.147
	for z in [-1.034,1.034]:
		c.timber(Vector3(.0,2.578,z),Vector3(1.174,.158,.579),"657773","enamel")
		for j in 7:
			c.timber(Vector3(.0,2.668,z+(j-3)*.067),Vector3(.965,.018,.044),"24312e","steel")
	for s in [-1.,1.]:
		c.timber(Vector3(s*1.118,.109,.0),Vector3(.069,.072,3.59),"eee9da","enamel")
		c.timber(Vector3(s*1.124,.178,.0),Vector3(.027,.017,3.585),"9f7d42","bell")
		for z in [-1.526,-1.144,-.739,.739,1.144,1.526]:
			c.timber(Vector3(s*1.13,.309,z),Vector3(.024,.102,.026),"833322","mullion")
			for y in [.263,.347,.666]:
				k.b(Vector3(s*1.131,y,z),Vector3(.024,.026,.024),"cac1b0","bell","ball")
		for z in [-1.69,1.69]:
			c.timber(Vector3(s*1.139,.447,z),Vector3(.051,.696,.072),"334541","steel")
			c.timber(Vector3(.837*s,.435,z*1.081),Vector3(.189,.231,.038),"2e3631","steel")
			k.b(Vector3(.837*s,.445,z*1.103),Vector3(.139,.053,.139),"e5a04d","glow","round",Vector3(PI*.5,.0,.0))
			c.timber(Vector3(.918*s,2.54,z*.893),Vector3(.146,.119,.316),"424f46","steel")
		for z in [-1.24,1.24]:
			c.pipe(Vector3(.919*s,.773,z-.261),Vector3(.919*s,.773,z+.261),.038,"bfa272","bell")
			c.pipe(Vector3(.934*s,1.491,z-.459),Vector3(.934*s,1.491,z+.459),.021,"b9a37d","steel")
	# Fine reliefs on the fixed panel, visible when the car passes the other way.
	var m="ece4c8"
	c.rod(Vector3(x,.297,-.611),Vector3(x,.681,-.23),.046,m,"enamel")
	c.rod(Vector3(x,.681,-.23),Vector3(x,.337,.073),.046,m,"enamel")
	c.rod(Vector3(x,.454,-.031),Vector3(x,.602,.162),.042,m,"enamel")
	c.rod(Vector3(x,.602,.162),Vector3(x,.307,.512),.042,m,"enamel")
	c.timber(Vector3(x,.291,-.042),Vector3(.029,.026,1.164),m,"enamel")
	k.b(Vector3(x,.615,.513),Vector3(.132,.031,.132),"e1b45f","bell","round",Vector3(.0,.0,PI*.5))
	c.timber(Vector3(.0,-.168,.0),Vector3(1.741,.137,3.187),"222b2c","steel")
	c.timber(Vector3(side*1.189,.003,.0),Vector3(.21,.061,1.551),"aaad98","steel")
	for i in 9:
		c.timber(Vector3(side*1.208,.044,(i-4)*.158),Vector3(.118,.014,.071),"e6bd49","enamel")
