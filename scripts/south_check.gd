extends RefCounted
# Used with an isolated scene or with a --verify game instance. Commands are
# simulated entirely in memory and never target a real player's save.
const Z=preload("res://scripts/south_grade.gd")
var g
var t
var ok_count=0
var errors=0
var main=false
func expect(label,result):
	ok_count+=1
	if not result:
		errors+=1
		var idx=t._nearest(g.player.position,1700.)
		print("FAIL ",label," station ",idx," local ",g.player.position-Z.STATIONS[maxi(0,idx)]," prompt ",t.prompt()," phase ",t.phase)

func aim(p):
	g.cam.look_at(p,Vector3.UP)
	g.yaw=g.cam.rotation.y
	g.pitch=g.cam.rotation.x
	g.update_cam()

func move(pos,angle=.0):
	g.player.position=pos
	g.player.velocity=Vector3.ZERO
	g.yaw=angle
	g.pitch=.0
	g.update_cam()
	t.step(.0)

func action():
	if main:
		var e=InputEventKey.new()
		e.keycode=KEY_E
		e.pressed=true
		g._input(e)
	else:
		t.interact()

func step(seconds,mode=0):
	var n=roundi(seconds*60.)
	if main:
		g.simulate_buttons=[] if mode==0 else [KEY_W if mode>0 else KEY_S]
		for j in n:await g.get_tree().physics_frame
		g.simulate_buttons=[]
	else:
		for j in n:
			await g.get_tree().physics_frame
			if not t.active:
				var intent=Vector3(.0,.0,-float(mode)).rotated(Vector3.UP,g.yaw)
				var velocity=g.player.velocity
				velocity.y=maxf(-23.,velocity.y-.318)
				velocity.x=move_toward(velocity.x,intent.x*5.56,.917)
				velocity.z=move_toward(velocity.z,intent.z*5.56,.917)
				g.player.velocity=velocity
				g.player.move_and_slide()
			t.step(1./60.)

func visit(i):
	var ward=t.wards[i]
	var datum=Z.STATIONS[i]
	var shop=ward.shop
	var store=shop.root.global_position
	move(t.arrival(i+25).pos,PI)
	await step(.12)
	expect("arrived",g.player.is_on_floor() and t.prompt().contains("乘电车") and t.on_track(g.player.position))
	move(datum+Vector3(8.362,1.163,-3.812))
	expect("stamp prompt",t.prompt().contains("旅行印"))
	action()
	expect("stamp record",(t.ticket&(1<<i))!=0)
	move(datum+Vector3(-8.677,1.154,-3.272))
	expect("drink prompt",t.prompt().contains("汽水"))
	action()
	expect("drink cooldown",t.drinks[i]>.01)
	move(datum+Vector3(6.349,1.167,-2.646))
	aim(ward.staff.node.global_position+Vector3.UP*1.521)
	expect("staff prompt",t.prompt().contains("交谈"))
	action()
	expect("local task",(t.spoken&(1<<i))!=0 and ward.staff.speaking>.0)
	move(datum+Vector3(.0,1.156,-3.311))
	await step(.119)
	var z=shop.root.position.z+4.471
	var total_frames=roundi(absf(z+3.31)*60./5.56)+2
	await step(total_frames/60.,1)
	await step(.127)
	print("STAT walk-in ",i," ",g.player.position-store," prompt ",t.prompt())
	expect("approach store",g.player.position.distance_to(store+Vector3(.0,.113,4.471))<1.541 and t.prompt().contains("格子门"))
	if not shop.open:action()
	await step(.646)
	expect("open both doors",shop.open and shop.slide>.98)
	await step(.871,1)
	await step(.161)
	print("STAT counter ",i," ",g.player.position-store," prompt ",t.prompt())
	expect("threshold",t.inside(g.player.position) and g.player.is_on_floor() and t._focus(i)=="service")
	action()
	expect("shop action",t.visited&(1<<i) and shop.special>.0)
	move(store+Vector3(-2.071,.16,-.56))
	action()
	expect("guestbook",t.chapter&(1<<i))
	move(store+Vector3(1.397,.16,-.581))
	aim(ward.keeper.node.global_position+Vector3.UP*1.47)
	expect("shopkeeper",t._focus(i)=="host" and t.prompt().contains("交谈"))
	action()
	expect("shop conversation",ward.keeper.speaking>.0)
	move(store+Vector3(2.152,.168,2.956),PI)
	expect("window",t._focus(i)=="window")
	action()
	expect("opens",shop.air)
	move(store+Vector3(.0,.161,1.808),PI)
	await step(.783,1)
	await step(.092)
	expect("exit",not t.inside(g.player.position) and g.player.position.z>store.z+4.69)
	move(store+Vector3(-2.44,.161,5.227))
	action()
	expect("furin",shop.gust>.0)
	move(datum+Vector3(.0,.184,-11.07),PI)
	await step(1.376,1)
	await step(.123)
	expect("ramp up",g.player.is_on_floor() and absf(g.player.position.y-datum.y-1.087)<.17)
	move(datum+Vector3(6.349,1.167,-2.646))
	aim(ward.staff.node.global_position+Vector3.UP*1.521)
	action()
	expect("turn in",(t.helped&(1<<i))!=0)

func accelerated(step_max=4180):
	var last=t.phase
	var ticks=0
	for j in step_max:
		t._drive(1./60.)
		ticks+=1
		if t.phase!=last:
			if t.phase==t.STOPPED or t.phase==t.DWELL:break
			last=t.phase
	print("STAT arrived ",t.parked," passenger ",t.active," in ",ticks/60.," seconds")

func travel():
	t._park(0)
	move(t.arrival(25).pos,PI)
	await step(.11)
	action()
	expect("board",t.active and not g.arms.visible)
	expect("ride controls",t.prompt().contains("下车"))
	var rotation=g.cam.global_basis
	expect("head movement",t.mouse(Vector2(142.44,-28.33)) and rotation!=g.cam.global_basis)
	t.set_paused(true)
	var timer=t.timer
	t.step(1.)
	expect("pause",is_equal_approx(t.timer,timer))
	t.set_paused(false)
	for i in 193:t._drive(1./60.)
	expect("running",t.phase==t.MOVING and t.speed>.1)
	action()
	expect("reservation",t.requested)
	accelerated()
	for i in 64:t._drive(1./60.)
	expect("left at center",not t.active and t.parked==1 and t.trips==1 and g.arms.visible)
	move(t.arrival(26).pos,PI)
	await step(.479)
	action()
	expect("east side",t.target==2 and t.active)
	for i in 758:t._drive(1./60.)
	var snapshot=t.state()
	expect("midpoint",snapshot.passenger)
	var seat_pos=g.player.position
	t.restore(snapshot)
	expect("safe resume",not t.active and g.player.position.distance_to(Z.STATIONS[1])<11. and not seat_pos.is_equal_approx(g.player.position))
	expect("stamp restored",t.reward and t.ticket==7 and t.car.badges[0].visible)
	expect("conversations restored",t.visited==7 and t.spoken==7 and t.helped==7 and t.chapter==7)
	expect("store config",t.wards[0].shop.air and t.wards[1].shop.open)
	move(t.arrival(26).pos,PI)
	await step(.474)
	action()
	accelerated()
	expect("east end",t.parked==2 and t.active and t.phase==t.DWELL)
	action()
	expect("user exit",not t.active and t.parked==2)
	move(t.arrival(26).pos-Vector3.RIGHT*7.99,PI)
	t._park(2)
	await step(.444)
	action()
	expect("request tram",t.phase==t.ARRIVING and not t.active)
	accelerated(913)
	expect("called",t.parked==1)
	await step(.239)
	action()
	expect("west side",t.target==0 and t.active)
	t.stop()
	expect("safe stop",not t.active and g.arms.visible)
	t.restore({})
	expect("clear",t.ticket==0 and t.visited==0 and t.spoken==0 and not t.reward)

func run(game):
	g=game
	assert(g.testing)
	main=g.has_method("reset_game")
	if main:
		g.reset_game("range")
		g.frontier.travel(25)
		t=g.frontier.southtown
	else:t=g.southtown
	t.restore({})
	move(Vector3(0.,.0,.0))
	for i in 3:await visit(i)
	expect("complete",t.reward and t.car.badges[1].visible)
	await travel()
	print("SOUTH_TESTS_COMPLETE ",ok_count," failures ",errors)
	if main:g.get_tree().quit(1 if errors else 0)
	return errors
