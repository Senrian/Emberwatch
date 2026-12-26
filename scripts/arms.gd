extends Node3D
var k
var g
var bolt
var magazine
var pump
var base_bolt
var base_mag
var base_pump
var flash
var lamp
var time = 0.0
var bob = 0.0
var sway = Vector2.ZERO
var aim = 0.0
var kick = 0.0
var change = 0.0
var gun
var stow=0.0
var tip

func setup(game):
	g = game
	k = game.k
	scale = Vector3.ONE*.32
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffaf54")
	lamp.omni_range = 6.2
	lamp.light_energy = 4.4
	add_child(lamp)
	make(0)

func make(id):
	if gun:gun.queue_free()
	change=.53
	aim=0
	gun=k.model(["m4a1","shotgun","m24","mp5a5","scarl","m1911","vss"][id],Vector3.ZERO,0,Vector3.ONE,0,self)
	for n in gun.find_children("*","MeshInstance3D",true,false):
		n.cast_shadow=0
	var socket=gun.find_child("MuzzleSocket",true,false)
	magazine=gun.find_child("Magazine",true,false)
	bolt=gun.find_child("ChargingHandle",true,false)
	pump=gun.find_child("Pump",true,false)
	if magazine:base_mag=magazine.position
	if bolt:base_bolt=bolt.position
	if pump:base_pump=pump.position
	flash=Node3D.new()
	gun.add_child(flash)
	flash.position=socket.position if socket else Vector3(0,.1,-.87)
	for a in 4:
		var n=k.part(flash,Vector3(0,0,-.074),Vector3(.091,.29,.023),k.uniform("ffb74a",0,.6,3.84),"cone",Vector3(-PI/2,a*.92,0))
		n.cast_shadow=0
	tip=flash
	flash.visible=false
	lamp.position=flash.position
	lamp.visible=false

func step(d,moving,ads,running):
	time += d
	bob += d*(13 if running else 9)*moving
	change = move_toward(change,0.0,d*2.4)
	aim = move_toward(aim,1.0 if ads else 0.0,d*6.8)
	kick = max(0.0,kick-d*7.3)
	sway = sway.lerp(Vector2.ZERO,min(1.0,d*11))
	var breathing = sin(time*2.6)*.003
	var b = Vector3(sin(bob)*.017,cos(bob*2)*.012,0)*moving
	var offset = Vector3(.198 if g.weapon==5 else .225,(-.305 if g.weapon==5 else -.423)+breathing,-.647 if g.weapon==5 else -.716)+b+Vector3(sway.x,-sway.y,0)
	offset = offset.lerp(Vector3(0,-[.2515,.18,.157,.259,.32,.137,.177][g.weapon],-.616),aim)
	var re = sin(clamp(g.reload_time/g.RELOAD[g.weapon],0,1)*PI)
	var low = re*.23+change*.417+(.089 if running else .0)
	offset += Vector3(-re*.087,-low,kick*.063)
	position = offset*.32
	var stage=clampf(1-g.reload_time/g.RELOAD[g.weapon],0,1)
	if magazine:magazine.position=base_mag+Vector3.DOWN*.43*sin(PI*clampf((stage-.07)/.6,0,1))
	if bolt:bolt.position=base_bolt+Vector3.BACK*.108*maxf(kick,sin(PI*clampf((stage-.73)/.24,0,1)))
	if pump:pump.position=base_pump+Vector3.BACK*.21*sin(PI*clampf((.43-g.shot_time)/.31,0,1))
	rotation = Vector3(kick*.109-low*.67,-.123*(1-aim)+sway.x*1.6+re*.45,-re*.91-sin(bob)*moving*.019*(1-aim))
	visible = not g.building and not (g.weapon in [2,6] and aim>.94) and g.page!="home"
	stow=move_toward(stow,1.0 if g.camp.packs.timer>0 or g.peaceful() else 0.0,d*(3.1 if stow<.5 else 6.2))
	position.y-=.188*stow
	rotation.x-=.48*stow
	flash.visible = kick>.66 and g.weapon!=6
	lamp.visible = kick>.66 and g.weapon!=6
