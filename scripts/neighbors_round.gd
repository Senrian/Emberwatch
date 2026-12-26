extends RefCounted

# The two storytellers take turns refilling their mugs at the picnic tables.
# Their walk stops when somebody approaches. Dialogue continues to own all
# eye contact and expressions, including during game pause.
const Hands=preload("res://scripts/neighbors_hands.gd")
const Tea=preload("res://scripts/neighbors_tea.gd")
var person
var hands
var cup
var home
var road=[]
var pick=0
var mark=0
var step=1
var side=1.
var wait=.0
var count=0
var speed=.0
var gait=.0
var drinks=false
var serving=false
var warmth=.0

func _init(kit,actor,start):
	person=actor
	home=start
	hands=Hands.new(person.node,person.skeleton)
	if actor.id==0:return
	side=1. if actor.id==1 else -1.
	cup=Tea.new(kit,actor.node,hands,"743026" if actor.id==1 else "42615e")
	road=[home,Vector3(3.426*side,.033,13.68),Vector3(4.347*side,.033,11.167)]
	wait=10.211 if actor.id==1 else 21.337
	gait=.513+actor.id*.073

func reset():
	hands.restore()
	if cup:cup.lower()
	speed=.0
	serving=false

func rest():
	return pick==0 and mark==0

func walking():
	return pick!=mark

func adjust(dt,host,close,night,player):
	var b=host.post.basket
	if b and not drinks:drinks=true
	if not close and person.voice<=.0:wait=maxf(.0,wait-dt)
	if not walking() and wait<=.0:
		if mark==0:step=1
		if mark==2:step=-1
		pick=mark+step
	var move=walking() and not close and person.voice<=.0
	var goal=road[pick]
	var to=goal-person.node.position
	var view=person.node.global_position+to.normalized()*4.6+Vector3.UP*1.29 if move else null
	var aligned=absf(angle_difference(person.node.rotation.y,atan2(to.x,to.z)))<.327
	speed=move_toward(speed,person.stride*(.795 if night>.4 else .912) if move and aligned else .0,dt*4.139)
	if close:speed=.0
	if speed>.015 and move:
		var here=person.node.position
		var dest=here.move_toward(goal,speed*dt)
		person.node.position=dest
		gait-=here.distance_to(dest)
		if gait<=.0:
			gait=.68
			if player.distance_squared_to(person.node.global_position)<38.:
				host.g.sound("snow"+str(int(host.time*2.69)%4),-27.6,.977+.06*sin(host.time*1.736),person.node.global_position)
		if dest.distance_squared_to(goal)<.0001:
			mark=pick
			if mark==0:
				count+=1
				wait=13.488+8.617*night+absf(4.276*sin(host.time*.371))
				if count%2==0 and not b:drinks=false
			elif mark==2:wait=5.49+.814*person.id
	if mark==2 and pick==2 and not close:
		view=host.center+Vector3(6.381*side,.967,11.008)
		if wait<4.32:drinks=true
	person.walk(speed)
	return view

func quiet(dt,t,night,detail):
	var visitor=person.attentive or person.voice>.0
	if cup:
		var sip=rest() and not visitor and fposmod(t+person.seed_time,12.512)<2.541
		cup.start(dt,t,drinks and not visitor,rest(),sip,detail)
	if not detail:return
	var p=person.node.position
	var waiting=not visitor and person.pace<.021
	var cold=night>.18 or sin(t*.393)>.4
	var ready=waiting and not drinks and cold and (p.z<19.03 if person.id==0 else rest())
	warmth=move_toward(warmth,1. if ready else .0,dt*2.339)
	var w=smoothstep(.0,1.,warmth)
	if w<.001:return
	var cycle=sin(t*7.63+person.seed_time)
	hands.lean(.178,.063*cycle,w)
	for i in 2:
		var s=i*2.-1.
		var hand=Vector3(.087*s,1.188+.028*cycle*s,.342+.032*cycle*s)
		hands.reach(i,person.node.to_global(hand),w,Vector3(-s*.638,.247,.731))
	hands.follow(person.node.to_global(Vector3(.0,.946,1.351)),.536*w)
