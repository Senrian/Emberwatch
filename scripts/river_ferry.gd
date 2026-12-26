extends RefCounted
# Flood service punt at the lower falls. Position and cable winding use the
# same chainage, so a saved crossing can resume mid-river at any frame rate.
const X=-1084.20
const Z=390.
const H=37.016
const LENGTH=19.12
const TIME=8.8
const SOUTH=Vector3(X,H,Z)
const NORTH=Vector3(X,H,Z-LENGTH)
var w
var g
var k
var deck=StaticBody3D.new()
var drum=Node3D.new()
var phase=.0
var target=0
var lockout=.0
var traveled=.0
var lamps=[]
var near=false

func _init(world):
	w=world
	g=w.g
	k=preload("res://scripts/kit.gd").new(w.root)
	k.mats.boards=w.places.k.mats.boards
	k.region=1002
	dock(1.)
	dock(-1.)
	# A continuous steel guide each side of the boat.
	k.at((NORTH+SOUTH)*.5)
	for side in [-1.,1.]:
		k.b(Vector3(1.52*side,.732,0.),Vector3(.036,LENGTH+5.84,.036),"998570","steel","pipe",Vector3(PI*.5,0,0))
	k.flush()
	w.root.add_child(deck)
	deck.name="CableFerry"
	k.root=deck
	hull()
	k.flush()
	k.at()
	deck.position=SOUTH
	k.root=drum
	capstan()
	k.flush()

func dock(end):
	var base=(SOUTH if end>0. else NORTH)+Vector3.BACK*end*2.136
	k.at(base,0. if end>0. else PI)
	var length=8.07 if end>0 else 4.87
	var rise=2.83 if end>0 else .165
	var split=1.42
	var span=sqrt(pow(length-split,2)+rise*rise)
	var tilt=Vector3(-atan2(rise,length-split),0.,0.)
	k.solid(Vector3(0.,-.095,split*.5),Vector3(3.14,.19,split))
	k.solid(Vector3(0.,rise*.5-.095,(split+length)*.5),Vector3(3.14,.19,span+.108),null,tilt)
	for segment in 2:
		var n=6 if segment==0 else roundi(span/.225)
		for j in n:
			var t=(j+.5)/n
			var at=Vector3(0.,-.052,t*split) if segment==0 else Vector3(0.,rise*t-.052,split+(length-split)*t)
			var rot=Vector3.ZERO if segment==0 else tilt
			k.b(at,Vector3(3.19+.018*sin(j*37.),.105,(split if segment==0 else span)/n-.008),["886e52","a48467","947459","87684d","836044"][j%5],"boards","box",rot)
			for dir in [-1.,1.]:
				k.b(at+Vector3(1.20*dir,.052,.0),Vector3(.039,.012,.039),"896442","rust","pipe",rot)
	for side in [-1.,1.]:
		var i=1.51*side
		k.b(Vector3(i*.82,rise*.5-.21,(length+split)*.5),Vector3(.21,.26,span+.24),"67442c","boards","box",tilt)
		k.b(Vector3(i*.82,-.198,split*.5),Vector3(.21,.24,split+.15),"563929","boards")
		for d in [.31,split+.2,(length+split)*.5,length-.33]:
			var y=maxf(.0,rise*(d-split)/(length-split))
			var post=Vector3(i,y,d)
			k.b(post+Vector3.DOWN*.446,Vector3(.187,3.08,.187),"705139","boards")
			k.solid(post,Vector3(.183,2.16,.18))
			k.b(post+Vector3.UP*1.06,Vector3(.219,.092,.221),"58402e","rust")
			for v in [.14,.86]:
				k.b(post+Vector3.UP*v,Vector3(.205,.097,.199),"614737","steel")
			if d<.4:
				for j in 6:k.b(post+Vector3(0,.625+j*.04,.0),Vector3(.329,.044,.329),"cead79","wood","round")
				k.model("@wooden_lantern_01",post+Vector3.UP*1.109,.19,Vector3.ONE*.77,71.)
				var light=k.lamp(post+Vector3.UP*1.336,"ffa55a",.83,3.78)
				light.visible=false
				lamps.append(light)
		for v in [.52,.964]:
			k.b(Vector3(i,v+rise*.5,(length+split)*.5),Vector3(.114,.086,span),"755139","boards","box",tilt)
			k.b(Vector3(i,v,split*.5+.152),Vector3(.11,.084,split-.2),"6d4e36","boards")
	var no=Vector3(-1.52,1.,split+.27)
	k.b(no,Vector3(.148,1.79,.138),"855e34","boards")
	k.b(no+Vector3(0,.51,.048),Vector3(1.32,.44,.102),"304642","boards")
	k.label3("水文站 09" if end>0 else "双 瀑 潭",no+Vector3(0,.504,.104),.159,"fff4cf",0.,false).visibility_range_end=50.
	k.b(no+Vector3(0,.134,.05),Vector3(.731,.227,.109),"974926","boards")
	k.label3("缆    渡",no+Vector3(0,.136,.112),.109,"ffe1ae",0.,false).visibility_range_end=35.

func hull():
	k.solid(Vector3(0.,-.134,0.),Vector3(3.18,.268,4.2),deck)
	for j in 21:
		var z=(j-10)*.20
		k.b(Vector3(.012*sin(j*1.7),-.053,z),Vector3(3.21,.107,.19),["8f785b","957751","815e3c","a38563","ac8a66","916b4a"][j%6],"boards")
		for side in [-1.,1.]:
			k.b(Vector3(1.288*side,.0,z),Vector3(.039,.014,.039),"70675f","steel","pipe")
	for dir in [-1.,1.]:
		var x=dir*1.493
		k.solid(Vector3(x,.46,.0),Vector3(.127,1.,3.91),deck)
		k.b(Vector3(x*.68,-.544,.0),Vector3(.865,3.19,.865),"3d4f50","rust","round",Vector3(PI*.5,0.,0.))
		k.b(Vector3(x,-.171,.0),Vector3(.153,.255,4.19),"59432d","boards")
		for z in [-1.582,1.582]:
			k.b(Vector3(x*.68,-.544,z),Vector3(.86,.86,.919),"3d4f50","rust","ball")
			for m in range(3):
				k.b(Vector3(x*.68,-.54,z*(1.-m*.376)),Vector3(.891,.082,.891),"72442b","rust","round",Vector3(PI*.5,0.,0.))
		for z in [-1.85,-.74,.74,1.85]:
			k.b(Vector3(x,.481,z),Vector3(.103,1.01,.103),"866144","boards")
			k.b(Vector3(x,.748,z),Vector3(.169,.186,.145),"36332b","rust")
			k.b(Vector3(x,.751,z),Vector3(.115,.224,.115),"98774c","steel","round",Vector3(0,0,PI*.5))
			k.b(Vector3(x,.119,z),Vector3(.153,.214,.149),"353631","steel")
		for y in [.406,.968]:
			k.b(Vector3(x,y,.0),Vector3(.145,.085,3.91),"875a37","boards")
		# Painted corner bands and rubber bumpers.
		for z in [-1.76,1.76]:
			k.b(Vector3(x,.969,z),Vector3(.151,.093,.31),"e2ac45","base")
			k.b(Vector3(x,-.129,z*1.153),Vector3(.201,.241,.142),"2e2828","base")
	# Folded boarding ladder on the upstream side.
	for z in [-.32,.32]:
		k.b(Vector3(-1.65,.054,z),Vector3(.061,1.95,.061),"958f7a","steel","round")
	for i in 6:
		k.b(Vector3(-1.65,.878-i*.325,.0),Vector3(.057,.667,.057),"ae9567","steel","round",Vector3(PI*.5,0.,0.))
	deck.add_child(drum)
	drum.position=Vector3(1.23,.635,.0)
	k.solid(Vector3(1.312,.466,.0),Vector3(.58,1.,.862),deck)
	k.b(Vector3(1.38,.061,.0),Vector3(.451,.127,.972),"4a3926","rust")
	k.b(Vector3(1.437,.358,.0),Vector3(.148,.717,.617),"756343","rust")

func capstan():
	var rot=Vector3(.0,0.,PI*.5)
	k.b(Vector3.ZERO,Vector3(.399,.471,.399),"3a2e23","steel","round",rot)
	for j in 10:
		k.b(Vector3(-.158+.035*j,0,0),Vector3(.43,.037,.43),"bea674","wood","round",rot)
	for x in [-.202,.202]:
		k.b(Vector3(x,0.,0.),Vector3(.634,.05,.634),"7e3323","rust","round",rot)
		for i in 6:
			var pt=Vector3(x+signf(x)*.032,sin(i*PI/3.)*.255,cos(i*PI/3.)*.255)
			k.b(pt,Vector3(.054,.036,.054),"ce9d54","steel","pipe",rot)
	k.b(Vector3(-.261,.0,.0),Vector3(.137,.096,.137),"c49347","steel","pipe",rot)
	k.b(Vector3(-.328,.122,0.),Vector3(.058,.338,.044),"39271f","steel")
	k.b(Vector3(-.4,.248,0.),Vector3(.061,.219,.061),"846043","wood","round",rot)

func state():
	return {"progress":phase,"dest":target}

func restore(data):
	phase=clampf(float(data.get("progress",0)),0.,1.)
	target=clampi(int(data.get("dest",0)),0,1)
	traveled=0.
	lockout=.0
	sync_deck()

func sync_deck():
	var track=smoothstep(.0,1.,phase)
	deck.position=SOUTH.lerp(NORTH,track)
	drum.rotation.x=track*LENGTH/.215

func aboard(p):
	var local=p-deck.position
	return absf(local.x)<1.52 and absf(local.z)<2.09 and local.y>=-.115 and local.y<.34

func timber(p):
	if absf(p.x-X)>1.63:return false
	if p.z>363.81 and p.z<368.83:return absf(p.y-H)<.27
	if p.z>392.06 and p.z<400.22:return absf(p.y-H-maxf(.0,p.z-393.556)*.4256)<.22
	return aboard(p)

func focus():
	var p=g.player.position
	if absf(p.x-X)>2.92 or p.z<363. or p.z>401. or w.riding():return ""
	if aboard(p):return "go"
	if w.in_water and absf(p.z-deck.position.z)<2.86 and absf(p.x-X)<2.61:return "board"
	if not timber(p):return ""
	return "north" if p.z<Z-LENGTH else "south"

func prompt():
	var action=focus()
	if action=="":return ""
	if action=="board":return "E    抓住船梯，爬上甲板"
	if phase!=float(target):
		var remain=ceili(absf(phase-target)*TIME)
		return "缆渡    /    正驶向%s      %d 秒"%[("北岸水文站" if target==1 else "南岸邮亭"),remain]
	if action=="go":return "E    放开绞盘   ·   前往"+("北岸水文站" if target==0 else "南岸邮亭")
	if (action=="south")==(target==0):return "双瀑潭    /    走上甲板，按 E 启动缆渡"
	return "E    拉动岸绳   ·   召回渡船"

func interact():
	var action=focus()
	if action=="":return false
	if action=="board":
		g.player.position=deck.position+Vector3(-.44,.08,.0)
		g.player.velocity=Vector3.ZERO
		w.in_water=false
		w.rivers.depth=.0
		g.sound("oak1",-7,.74)
		return true
	if phase!=float(target) or lockout>0.:return true
	if action=="go" or (action=="south")!=(target==0):
		target=1-target
		lockout=.59
		g.sound("click",-6,.68)
		g.sound("oak0",-11,.73)
	else:g.notice("直接走上渡船，在甲板上按 E")
	return true

func step(dt):
	var p=g.player.position
	var proximity=absf(p.x-X)<57. and absf(p.z-380.)<66.
	if proximity!=near:
		near=proximity
		for lamp in lamps:lamp.visible=near
	lockout-=dt
	if phase==float(target):return
	var previous=deck.position
	var carry=aboard(p) and not w.riding()
	phase=move_toward(phase,float(target),dt/TIME)
	sync_deck()
	# Move the feet with the rigid deck before the ordinary walking sweep.
	# This preserves strafe, camera, and a walk-off at either open end.
	var change=deck.position-previous
	if carry:g.player.position+=change
	if not near:return
	traveled+=absf(change.z)
	if traveled>.895:
		traveled-=.895
		var front=deck.position+Vector3.BACK*signf(change.z)*1.69
		front.y=w.rivers.wet_level(front)
		w.rivers.wake(front,1.91)
		g.sound("click",-23,randf_range(.62,.79),drum.global_position)
		if carry:g.sound("creek"+str(floori(deck.position.z)%4),-18,.74)
	if phase==float(target):
		g.sound("oak2",-7,.72,deck.position)
		if carry:g.notice("缆渡已靠岸    /    "+("北岸   ·   左前方洞口有一盏提灯" if target==1 else "南岸   ·   双瀑潭邮亭"))
