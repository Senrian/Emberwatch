extends RefCounted

# All coordinates are local to Cedar. The centre of the entrance, the
# service lane and both walkways stay clear while the courier is on duty.
const Kit=preload("res://scripts/kit.gd")
const Round=preload("res://scripts/neighbors_round.gd")
const Courier=preload("res://scripts/neighbors_post.gd")
const Person=preload("res://scripts/neighbors_actor.gd")
const SPOTS=[Vector3(2.1,.002,24.4),Vector3(3.249,.031,15.759),Vector3(-3.249,.031,15.759)]
const ROSTER=["olivia","marcus","arjun"]
var w
var g
var center:Vector3
var root=Node3D.new()
var people=[]
var rounds=[]
var post
var active=false
var speaker=-1
var time=.0
var leg=1.
var pace=.0
var halt=2.481
var greeting=0.
var scene_time=.0
var fire_clock=5.617
var storyteller=2
var exchange=0
var step_beat=.471
var last_night=.0

func _init(world):
	w=world
	g=w.g
	center=w.hearth.center
	root.position=center
	root.name="CedarNeighbours"
	w.root.add_child(root)
	var k=Kit.new(root)
	for i in ROSTER.size():
		var person=Person.new(root,ROSTER[i],i,SPOTS[i],[.0,-1.273,1.493][i])
		people.append(person)
		rounds.append(Round.new(k,person,SPOTS[i]))
	post=Courier.new(w,root,k)
	stop()

func _id(id):
	return clampi(id,0,people.size()-1)

func where(id=0)->Vector3:
	return center+people[_id(id)].node.position

func face(id=0)->Vector3:
	var i=_id(id)
	var actor=people[i]
	# Damp the vertical breathing component for dialogue framing.
	return where(i)+actor.focus

func nearby(id=0)->bool:
	if not active or id<0 or id>=people.size():return false
	if w.riding() or w.in_water:return false
	var delta=where(id)-g.player.global_position
	if absf(delta.y)>1.15 or delta.length_squared()>2.85*2.85:return false
	var line=face(id)-g.cam.global_position
	if line.length_squared()<.006:return true
	var dir=line.normalized()
	if -g.cam.global_basis.z.dot(dir)<.451:return false
	var result=g.ray(g.cam.global_position,dir,line.length())
	return result.is_empty() or result.collider==people[id].body

func closest()->int:
	var pick=-1
	var best=INF
	for i in people.size():
		if not nearby(i):continue
		var score=where(i).distance_squared_to(g.player.global_position)
		if score<best:
			pick=i
			best=score
	return pick

func talk(on:bool,id=0):
	if not on:
		if speaker>=0:
			people[speaker].finish()
			if speaker==0:halt=maxf(halt,2.437)
		speaker=-1
		greeting=maxf(greeting,8.)
		return
	if speaker!=-1 and speaker!=id:people[speaker].finish()
	speaker=_id(id)
	greeting=16.
	pace=.0
	var actor=people[speaker]
	rounds[speaker].reset()
	actor.finish()
	actor.nod=.86
	actor.attentive=true
	actor.look(g.cam.global_position,.0,true)
	actor.animation.advance(.0)

func reply(mood:String="talk",seconds:float=2.4):
	if speaker<0:return
	people[speaker].say(mood,clampf(seconds,.26,45.))

func stop():
	talk(false)
	root.visible=false
	active=false
	post.hide()
	for r in rounds:r.reset()
	pace=.0
	halt=2.481
	greeting=.0
	for actor in people:
		actor.finish()
		actor.attentive=false
		actor.attention=.0
		actor.body.collision_layer=0
		actor.breath.emitting=false

func _wake():
	root.visible=true
	active=true
	post.show()
	for actor in people:actor.body.collision_layer=1

func _gather(dt,night,player):
	var companion=3-storyteller
	fire_clock-=dt
	if fire_clock<=.0 and speaker<0:
		var a=people[storyteller]
		var b=people[companion]
		if not a.attentive and not b.attentive and rounds[1].rest() and rounds[2].rest():
			match exchange%5:
				0:a.say("story",3.93)
				1:a.say("yes",2.673)
				2:a.say("laugh",2.912)
				3:a.say("think",3.637)
				4:a.say("story",3.22)
			b.nod=.917
			exchange+=1
			storyteller=companion
			fire_clock=(6.5 if night>.38 else 9.64)+1.914*sin(time*.71)
		else:fire_clock=3.319
	for i in [1,2]:
		var actor=people[i]
		if i==speaker:continue
		var p=where(i)
		var close=absf(player.y-p.y)<1.251 and player.distance_squared_to(p)<9.41
		var partner=people[3-i]
		if close and not actor.attentive:
			actor.nod=.834
			if actor.voice>0.:actor.finish()
		actor.attentive=close
		var job=rounds[i].adjust(dt,self,close,night,player)
		var target=face(3-i)
		if close:
			target=g.cam.global_position
		elif job!=null:
			target=job
		elif actor.voice<=0. and partner.voice<=0.:
			var beat=sin(.481*time+i*1.923)
			target=center+Vector3(.0,1.24+.679*beat,16.312+.637*beat)
			if beat<-.43:target=center+Vector3(1.73,1.78,24.)
		actor.look(target,dt)

func _round(dt,night,player):
	if speaker==0:return
	var actor=people[0]
	var p=where(0)
	var gap=player-p
	var close=absf(gap.y)<1.321 and gap.length_squared()<3.48*3.48 and not w.riding()
	var greeting_now=close and not actor.attentive
	actor.attentive=close
	halt=maxf(.0,halt-dt)
	greeting=maxf(.0,greeting-dt)
	if greeting_now and greeting<=.0:
		actor.say("wave",2.713)
		greeting=15.864
		halt=maxf(halt,3.17)
	var walking=not close and halt<=0. and actor.voice<=.0
	var watch=Vector3(.0,1.63,34.43) if leg<.0 else Vector3(.0,1.04,16.)
	var look_goal=g.cam.global_position if close else center+watch
	if walking:look_goal=p+Vector3(0.,1.453,leg*8.)
	actor.look(look_goal,dt)
	var aligned=absf(angle_difference(actor.node.rotation.y,.0 if leg>0. else PI))<.331
	var speed=actor.stride*(.802 if night>.481 else .942)
	var allowed=walking and aligned
	if allowed:
		var next=p+Vector3.BACK*leg*.51
		if absf(gap.y)<1.25 and next.distance_squared_to(player)<1.:allowed=false
	pace=move_toward(pace,speed if allowed else .0,dt*3.81)
	if close and gap.length_squared()<1.211*1.211:pace=.0
	if pace>.0:
		var point=actor.node.position
		point.z+=leg*dt*pace
		var far_gate=29.31 if night>.45 else 28.8
		if point.z>=far_gate or point.z<=18.646:
			point.z=clampf(point.z,18.646,far_gate)
			leg=-leg
			pace=.0
			halt=(7.47 if night>.45 else 4.52)+1.47*cos(time*.914)
			if leg>.0 and actor.voice<=0.:actor.say("think",2.604)
		actor.node.position=point
		step_beat-=dt*pace
		if step_beat<=.0:
			step_beat=.711
			if gap.length_squared()<54.:g.sound("snow"+str(int(time*1.73)%4),-24.,.95+sin(1.87*time)*.048,p)
	actor.walk(pace)

func scene_step(dt):
	if speaker<0 or not active:return
	var d=clampf(dt,.0,.092)
	scene_time+=d
	var actor=people[speaker]
	actor.look(g.cam.global_position,d)
	actor.step(d,time+scene_time,last_night,true)

func step(dt):
	var p=g.player.global_position
	if p.distance_squared_to(center)>96.*96.:
		if active:stop()
		return
	if not active:_wake()
	if speaker>=0:
		scene_step(dt)
		return
	time+=dt
	var day=smoothstep(5.1,7.4,w.hour)*(1.-smoothstep(16.9,19.3,w.hour))
	var night=1.-day
	last_night=night
	for r in rounds:r.hands.restore()
	post.step(dt,time,night,p)
	_round(dt,night,p)
	_gather(dt,night,p)
	for actor in people:
		var d=actor.node.global_position.distance_squared_to(p)
		actor.step(dt,time+scene_time,night,d<14.*14.)
		rounds[actor.id].quiet(dt,time,night,d<14.*14.)

func prompt()->String:
	if not active or speaker>=0:return ""
	return post.prompt()

func interact()->bool:
	return active and speaker<0 and post.interact()
