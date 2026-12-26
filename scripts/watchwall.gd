extends RefCounted

# Autonomous defence for Cedar. The ramparts and patrols are permanent,
# independent of the optional north-wall overlook. No player input is taken.
const Works=preload("res://scripts/watchwall_works.gd")
const Beacon=preload("res://scripts/watchwall_beacon.gd")
const Relief=preload("res://scripts/watchwall_relief.gd")
const POSTS=[
	[Vector3(34.751,4.629,0),PI*.5,"东  墙  ·  一  哨"],
	[Vector3(-34.751,4.629,0),-PI*.5,"西  墙  ·  二  哨"],
	[Vector3(8.842,4.629,34.769),.0,"南  门  ·  东  岗"],
	[Vector3(-8.842,4.629,34.769),.0,"南  门  ·  西  岗"],
	[Vector3(30.406,5.194,-34.731),PI,"东 北"],
	[Vector3(-30.406,5.194,-34.731),PI,"西 北"]]
var w
var g
var center:Vector3
var root=Node3D.new()
var works
var units=[]
var mechanisms=[]
var relief
var clock=.0
var refresh=.0
var active=false
var alerts=0
var shots=0

func _init(world):
	w=world
	g=w.g
	center=w.hearth.center
	root.name="CedarWatch"
	root.position=center
	w.root.add_child(root)
	works=Works.new(self)
	for i in POSTS.size():units.append(Beacon.new(self,i))
	relief=Relief.new(self)
	stop()

func on_walk(p:Vector3)->bool:
	var q=p-center
	var x=absf(q.x)
	if x>33.85 or absf(q.z)>33.85 or q.y>7.29:return false
	if q.y>3.342 and (x>28.065 or (q.z>29.419 and x>5.624)):return true
	if x>21.613 and x<29.832 and absf(q.z-Works.STAIR)<1.248:
		var y=lerpf(-.047,Works.HIGH,(x-Works.START)/(Works.FINISH-Works.START))
		return q.y>y-.163 and q.y<y+1.158
	return false

func _intruders():
	var list=[]
	if w.in_battle() or g.cheats[4]:return list
	for animal in [false,true]:
		var roster=w.wildlife.targets if animal else g.swarm.live
		for z in roster:
			if z.get("hp",0.)<=0. or z.get("raid",false) or z.get("spirit",false):continue
			if animal:
				if z.dead or not z.mutant or not z.state in ["coil","pounce","hunt","maul","signal","recover"]:continue
			elif not z.get("alert",false):continue
			var q=z.pos-center
			if maxf(absf(q.x),absf(q.z))<34. or q.length_squared()>97.*97.:continue
			list.append({"z":z,"beast":animal,"taken":0})
	return list

func _scan():
	var threats=_intruders()
	alerts=threats.size()
	for unit in units:unit.acquire(threats)
	relief.respond(threats)

func stop():
	active=false
	refresh=.0
	alerts=0
	for unit in units:unit.stop()
	relief.stop()
	for item in works.lights:item[0].visible=false

func step(dt):
	var p=g.player.global_position
	var dist=p.distance_to(center)
	if dist>142.:
		if active:stop()
		return
	if not active:
		active=true
		for item in works.lights:item[0].visible=true
		relief.wake()
	clock+=dt
	refresh-=dt
	if refresh<=0.:
		refresh=.193 if dist<89. else .327
		_scan()
	var daylight=smoothstep(5.18,7.32,w.hour)*(1.-smoothstep(16.93,19.18,w.hour))
	var wind=clampf(w.weather.level,.0,1.)
	works.light_step(daylight,clock,wind)
	var dark=maxf(1.-daylight,wind*.31)
	for unit in units:
		if unit.step(dt,clock,dark,wind,dist):shots+=1
	relief.step(dt,clock,dist,dark)
