extends RefCounted
# Only the current neighbourhood is occupied at full detail. Surveyed routes
# never share a lane or cross a door sill. A rest at each end follows a
# daily schedule, with long visits under the eaves in rain and after dark.
const Trips=preload("res://scripts/village_routes.gd")
const Families="宋陈苏贺田余林刘江何程姚谢段顾青周杨"
const Names=["晓","安","怀远","小满","清","一舟","星野","阿南","予","川","知夏","嘉","寻","言","佳禾","宁","云","越","秋","平"]
const Warm=[2,3,4,5,6,7,8,9,10,16,17,18,23,31,34,36,37,38,39,40,41,1]
const Cold=[11,12,13,14,15,20,21,22,24,32,33,35]
const BodyKeys=["eyeBlinkLeft","eyeBlinkRight","jawOpen","mouthSmileLeft","mouthSmileRight","browInnerUp"]
var h
var g
var w
var active=-1
var walkers=[]
var spawn_at=0.
var speaker=-1
var chat=0.
var subtitle=""
var outfit_ids=[]
var pool={}
var focused=-1

func _init(host):
	h=host
	w=h.w
	g=h.g

func stop():
	for r in walkers:
		w.threat.safety.remove(r)
		r.anim.active=false
		r.node.visible=false
		r.anim.stop()
		for key in r.keys_used:r.face.set_blend_shape_value(r.keys_used[key],0.)
		# Outfits are keyed by cast rather than location. Reuse the prepared
		# rig, cloth and walking animation on future visits to the region.
		pool[r.suit]=r.node
	walkers.clear()
	outfit_ids.clear()
	active=-1
	speaker=-1
	chat=0.
	spawn_at=.0
	focused=-1

func enter(id):
	stop()
	if not Trips.ROUTES.has(id):return
	active=id
	var s=h.sites[id]
	var chilly=s.info[6] in ["雪林","冰湖","冰脊"] or s.center.y>=146.
	var rack=Cold if chilly else Warm
	var skins=[]
	var maker=h.CREW[posmod(id+6,h.CREW.size())]
	if s.info[6] in ["雪林","冰湖","冰脊"]:maker=[11,12,13,14,15,20,21,22,32,33][id%10]
	skins.append(w.relay.tailor.CAST[maker][id%2])
	for j in Trips.ROUTES[id].size():
		var choice=-1
		for k in rack.size():
			var style=rack[(id*7+j*5+k)%rack.size()]
			if style in outfit_ids:continue
			choice=style
			if not w.relay.tailor.CAST[style][1] in skins:break
		skins.append(w.relay.tailor.CAST[choice][1])
		outfit_ids.append(choice)

func dirt(x,z):
	return Vector3(x,w.height(x,z)+.012,z)

func spawn(j):
	var suit=outfit_ids[j]
	var id=active
	var line=Trips.ROUTES[id][j]
	var near_midday=w.hour>6.8 and w.hour<19.42
	var key=(id*79+j*41)%353
	var a=dirt(line.x,line.y)
	var b=dirt(line.z,line.w)
	var start=fposmod(.25+key*.153,1.)
	if j==0:start=.167 if a.distance_to(h.sites[id].bench)<b.distance_to(h.sites[id].bench) else .842
	if not near_midday and j>0:start=0.
	var pos=a.lerp(b,start)
	var yaw=atan2(b.x-a.x,b.z-a.z)
	if j%2==1 and near_midday:yaw+=PI
	var node
	if pool.has(suit):
		node=pool[suit]
		pool.erase(suit)
		node.position=dirt(pos.x,pos.z)
		node.rotation.y=yaw
		node.visible=true
	else:
		var who=w.relay.tailor.CAST[suit][1]
		var person="~"+w.relay.LEADS[who]
		node=w.places.k.model(person,dirt(pos.x,pos.z),yaw,Vector3.ONE*(.988+.032*sin(suit)),76.,w.root)
		w.relay.tailor.uniform(node,suit,1)
	node.name="Walker_%03d_%d"%[id,j]
	var anim=node.find_child("AnimationPlayer",true,false)
	anim.active=true
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	anim.advance(fposmod(id*.527+j*.63,1.27))
	var face=node.find_child("Body",true,false)
	var use={}
	if face:
		for i in face.get_blend_shape_count():
			var keyname=str(face.mesh.get_blend_shape_name(i))
			if keyname in BodyKeys:use[keyname]=i
	var index=key%Families.length()
	var title=Families[index]+Names[floori(key/float(Families.length()))]
	var r={"node":node,"suit":suit,"anim":anim,"face":face,"keys_used":use,
		"a":a,"b":b,"speed":.866+.372*fposmod(key*.7421,1.),"heading":yaw,
		"phase":key*.718,"to_b":j%2==0 or not near_midday,"wait":.46+fposmod(key*.311,2.1),
		"walking":false,"seen":false,"name":title,"gaze":0.,
		"friction":0.,"routine":0,"from":j}
	w.threat.safety.enroll(r,"village%d_%d"%[active,j],title)
	walkers.append(r)

func face_to(r,dist,near):
	if dist>9.8 or not r.face:return
	var t=g.clock_s+r.phase
	var saying=r.anim.current_animation=="Talk" and speaker==r.from and chat>0.
	for key in r.keys_used:
		var value=.0
		match key:
			"eyeBlinkLeft","eyeBlinkRight":value=1.-smoothstep(.01,.112,absf(fposmod(t,3.81)-.33))
			"jawOpen":value=.158+.1*sin(t*23.)+.072*cos(t*11.) if saying else 0.
			"mouthSmileLeft","mouthSmileRight":value=.34 if near else .06
			"browInnerUp":value=.19 if saying else .02
		r.face.set_blend_shape_value(r.keys_used[key],value)

func halt(r):
	if r.walking:
		r.walking=false
		r.anim.speed_scale=.968
		if r.anim.current_animation=="route/Walk":r.anim.play("Idle",.193)

func tick(r,d,night,wet):
	var pos=r.node.position
	var player=g.player.position
	var gap=player-pos
	var dist=gap.length()
	if dist>78.:
		if r.anim.active:r.anim.active=false
		return
	if not r.anim.active:r.anim.active=true
	if w.threat.safety.tick(r,d):
		if r.from==speaker:chat=.0
		return
	var current=r.from==speaker and chat>0.
	var meet=dist<3.15 and not w.riding() and not h.busy
	var slow=night or wet
	var hidden=night and r.from>1 and r.to_b
	if hidden:r.wait=maxf(r.wait,1.)
	var dt=d
	if dist>27.:
		r.friction+=d
		if r.friction<.05:return
		dt=r.friction
	r.friction=0.
	var anim=r.anim
	if not anim.is_playing():anim.play("Idle",.233)
	r.wait=maxf(.0,r.wait-dt)
	r.gaze=maxf(.0,r.gaze-dt)
	if dist<1.1 or (meet and (focused==r.from or not r.seen)):
		r.gaze=1.61
		if not r.seen:
			r.seen=true
			halt(r)
			if r.from==0 and not current:anim.play("Wave",.168)
	elif dist>8.5:r.seen=false
	face_to(r,dist,meet)
	if current and dist>6.4:chat=.0
	if current or r.gaze>0. or r.wait>0.:
		halt(r)
		var look=atan2(gap.x,gap.z) if current or r.gaze>0. else r.heading+.39*sin(g.clock_s*.46+r.phase)
		r.node.rotation.y=lerp_angle(r.node.rotation.y,look,minf(1.,dt*(3.34 if meet else 1.18)))
		return
	var point=r.b if r.to_b else r.a
	var remaining=point-pos
	remaining.y=.0
	if remaining.length()<.055:
		halt(r)
		r.to_b=not r.to_b
		r.routine+=1
		var stop_at=1.15+4.024*fposmod(r.phase+r.routine*.669,1.)
		r.wait=stop_at*(3.72 if slow and r.to_b else 1.)
		r.heading=r.node.rotation.y+.91*sin(r.routine*1.496+r.phase)
		if (r.routine+r.from)%3==0:anim.play("Think",.24)
		return
	var yaw=atan2(remaining.x,remaining.z)
	r.node.rotation.y=rotate_toward(r.node.rotation.y,yaw,4.23*dt)
	if absf(angle_difference(r.node.rotation.y,yaw))>.441:return
	var speed=r.speed*(1.147 if wet else (.892 if night else 1.))
	if not r.walking:
		r.walking=true
		anim.play("route/Walk",.179)
	anim.speed_scale=speed/r.node.get_meta("stride",1.14)
	pos=pos.move_toward(pos+remaining,dt*speed)
	r.node.position=dirt(pos.x,pos.z)

func focus():
	if h.busy or w.riding() or w.in_battle() or w.binoculars or w.photo.active or w.lookout.scanning or h.leisure.active() or w.hollow.inside_now or g.ads:return -1
	var best=-1
	var score=.926
	for r in walkers:
		if w.threat.safety.busy(r):continue
		var delta=r.node.position+Vector3.UP*1.426-g.cam.global_position
		var length=delta.length()
		if length>3.32 or length<.32:continue
		var cosine=-g.cam.global_basis.z.dot(delta/length)
		if cosine<=score or g.ray(g.cam.global_position,delta/length,length-.16):continue
		score=cosine
		best=r.from
	return best

func step(d):
	if h.active!=active:enter(h.active)
	if active<0:return
	var distance=g.player.position.distance_to(h.sites[active].bench)
	if distance>105.:
		focused=-1
		for r in walkers:r.anim.active=false
		return
	chat=maxf(.0,chat-d)
	spawn_at-=d
	if walkers.size()<outfit_ids.size() and spawn_at<=0.:
		spawn(walkers.size())
		spawn_at=.128
	var night=w.hour<6.25 or w.hour>=20.92
	var wet=w.weather.wet>.44
	focused=focus()
	for r in walkers:tick(r,d,night,wet)

func speak(index,text):
	var r=walkers[index]
	speaker=index
	chat=clampf(2.61+text.length()*.094,4.42,7.8)
	subtitle=text
	halt(r)
	r.anim.play("Talk",.15)
	r.gaze=chat

func interact():
	if active<0:return false
	var i=focus()
	if i<0:return false
	var clue=h.sites[active].info
	var text=preload("res://scripts/village_words.gd").LINES[active]
	if i==1:
		text=clue[1]+"在等你，今天要"+clue[2]+"。按 9 能找到工坊。"
		if h.done():text="谢谢你去帮忙。"+clue[1]+"说，明天的活儿也给你留一份。"
	if i==2:text="下雨了，到檐下躲躲吧，湿衣服可不好过夜。" if w.weather.wet>.34 else "天冷了，手里有柴就按 B 生火。守到夜里，星星特别近。"
	if i==3:text="走累了就到客房歇歇。修好门窗，炉火才能暖得久。"
	speak(i,text)
	return true

func draw(u):
	if active<0 or h.busy or w.riding() or w.in_battle() or g.ads:return
	if chat>0. and speaker>=0:
		var name=walkers[speaker].name
		var width=clampf(u.cn.get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+74.,532.,1112.)
		u.box(800.-width*.5,601,width,86,Color("09181eee"))
		u.box(800.-width*.5,601,3,86,u.AMBER)
		u.txt(name+"    /    "+h.sites[active].info[0],800,631,16,u.AMBER,u.cn,1)
		u.txt(subtitle,800,665,19,u.WHITE,u.cn,1)
	elif focused>=0:
		u.box(622,544,356,47,Color("0b191cee"))
		u.txt("E    和"+walkers[focused].name+"聊聊",800,574,19,u.WHITE,u.cn,1)
