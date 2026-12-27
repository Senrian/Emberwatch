extends RefCounted
# A guided first flight. Only the camera leaves the tower, so reloading a
# checkpoint or closing the game cannot strand a character in midair.
const PATH=[
	Vector3(0,44.8,-42.25),Vector3(-.4,51.,-54),Vector3(-12,54,-84),
	Vector3(-56,39,-97),Vector3(-95,24,-64),Vector3(-90,13,2),
	Vector3(-82,22,54),Vector3(-47,27,99),Vector3(-8,15,124),
	Vector3(27,6,122),Vector3(62,14,87),Vector3(88,25,42),
	Vector3(91,29,-17),Vector3(83,40,-72),Vector3(36,65,-94),
	Vector3(2,75,-72),Vector3(-8,69,-21),Vector3(-5,55,35),
	Vector3(0,34,82)]
const SLOTS=[0,-1,1,0,-1,0,1,-1,1,0]
const GAP=7.5
var a
var g
var gates=Node3D.new()
var staff=Node3D.new()
var marks=[]
var course=Curve3D.new()
var length=.0
var distance=.0
var sidestep=.0
var speed=.0
var score=0
var index=0
var seconds=.0
var note=.0
var text=""
var hidden=false
var paused=false
var swivel=Vector2.ZERO
var view_basis=Basis.IDENTITY
var finished=false
var old_fov=69.

func _init(school):
	a=school
	g=a.g
	gates.visible=false
	staff.visible=false
	school.halls.space.add_child(gates)
	g.cam.add_child(staff)
	course.bake_interval=.36
	for j in PATH.size():
		var v=(PATH[mini(j+1,PATH.size()-1)]-PATH[maxi(j-1,0)])/6.
		course.add_point(PATH[j],-v,v)
	length=course.get_baked_length()
	var gold=g.k.uniform("f7ae45",.73,.24,.47)
	var blue=g.k.uniform("7bfeff",.21,.14,2.1)
	for j in SLOTS.size():
		var t=target(j)
		var gate=Node3D.new()
		gates.add_child(gate)
		gate.position=point(t)+right(t)*SLOTS[j]*GAP
		gate.look_at(gate.global_position+forward(t),Vector3.UP)
		hoop(gate,3.49,.116,gold)
		hoop(gate,3.23,.034,blue)
		for k in 12:
			var pos=Vector3(cos(k*PI/6),sin(k*PI/6),0)*3.51
			g.k.part(gate,pos,Vector3.ONE*(.47 if k%3==0 else .24),blue,"ball")
		marks.append(gate)
	g.k.part(staff,Vector3(0,0,-.58),Vector3(.051,1.34,.051),g.k.uniform("623a22",.0,.38),"round",Vector3(PI/2,0,0))
	for j in 7:
		g.k.part(staff,Vector3(0,0,-.54-.098*j),Vector3(.057,.032,.057),gold,"round",Vector3(PI/2,0,0))
	for k in [-1,1]:
		g.k.part(staff,Vector3(k*.073,.028,-1.17),Vector3(.025,.34,.025),gold,"cone",Vector3(-1.31,0,-.41*k))
	g.k.part(staff,Vector3(0,.03,-1.3),Vector3(.088,.088,.14),blue,"ball")
	var dial=Node3D.new()
	staff.add_child(dial)
	dial.position=Vector3(0,.03,-1.3)
	hoop(dial,.124,.009,gold)

func hoop(base,r,w,material):
	var mesh=TorusMesh.new()
	mesh.inner_radius=r-w
	mesh.outer_radius=r+w
	mesh.rings=64
	mesh.ring_segments=8
	var ring=MeshInstance3D.new()
	ring.mesh=mesh
	ring.material_override=material
	ring.rotation.x=PI/2.
	base.add_child(ring)

func point(d):
	return course.sample_baked(clampf(d,0.,length),true)

func forward(d):
	return (point(d+1.)-point(d-1.)).normalized()

func right(d):
	return forward(d).cross(Vector3.UP).normalized()

func target(j):
	return length*(j+1.)/(SLOTS.size()+1.)

func start():
	g.msg_time=0.
	g.menu("skyride")
	gates.visible=true
	staff.visible=true
	for gate in marks:gate.visible=true
	old_fov=g.cam.fov
	speed=13.
	seconds=0.
	distance=0.
	sidestep=0.
	score=0
	index=0
	note=0.
	hidden=false
	paused=false
	finished=false
	a.chime(2)
	step(0.)

func key(code):
	if code==KEY_ESCAPE or code==KEY_E:
		g.menu("")
	elif code==KEY_SPACE:
		paused=not paused
		hidden=false
		swivel=Vector2.ZERO
		if paused:view_basis=g.cam.global_basis
		staff.visible=not paused
	elif code==KEY_F7:hidden=not hidden
	elif finished and code in [KEY_ENTER,KEY_R,KEY_KP_ENTER]:
		stop()
		start()

func stop():
	gates.visible=false
	staff.visible=false
	g.cam.fov=old_fov
	g.update_cam()

func step(dt):
	if finished:return
	if paused:
		swivel.x+=dt*(float(g.down(KEY_A))-float(g.down(KEY_D)))*1.36
		swivel.y=clampf(swivel.y+dt*(float(g.down(KEY_W))-float(g.down(KEY_S))),-1.2,1.2)
		g.cam.global_basis=Basis(Vector3.UP,swivel.x)*view_basis*Basis(Vector3.RIGHT,swivel.y)
		return
	dt=minf(.067,dt)
	seconds+=dt
	note-=dt
	var side=float(g.down(KEY_D) or g.down(KEY_RIGHT))-float(g.down(KEY_A) or g.down(KEY_LEFT))
	var accel=1. if g.down(KEY_W) else (-1. if g.down(KEY_S) else 0.)
	speed=move_toward(speed,15.+accel*8.,dt*12.)
	distance=minf(distance+dt*speed,length)
	var limit=minf(1.,distance/39.)*10.5
	sidestep=clampf(sidestep+side*dt*10.5,-limit,limit)
	var at=point(distance)+right(distance)*sidestep
	var gaze=(point(distance+15.)-point(distance-1.)).normalized()
	if index<marks.size():
		var left=target(index)-distance
		var gate=marks[index]
		gate.rotate_object_local(Vector3.BACK,dt*.41)
		if left<=0.:
			var diff=absf(sidestep-GAP*SLOTS[index])
			if diff<3.24:
				score+=1
				a.chime(1+score%3)
				text="穿环    + 1"
			else:text="错过星环"
			note=1.12
			gate.visible=false
			index+=1
	g.cam.global_position=a.ORIGIN+at
	g.cam.look_at(g.cam.global_position+gaze,Vector3.UP)
	g.cam.rotate_object_local(Vector3.BACK,-side*.067+clampf(forward(distance).cross(gaze).y,-.19,.19)*.55)
	g.cam.fov=72.+(speed-12.)*.55
	staff.position=Vector3(.14+sin(seconds*2.)*.014,-.392+.013*sin(seconds*3.),0)
	staff.rotation=Vector3(-.022,.074,-.08*side)
	a.w.weather.tick(dt)
	if distance>=length:
		finished=true
		hidden=false
		if score>=7 and a.best<7:
			g.scrap+=80
			text="首次穿过七环    ·    获得 80 废料"
		else:text="再练一次，试试连穿全部十环。" if score<10 else "所有星环都亮了。"
		a.best=maxi(a.best,score)
		a.chime(3)
		g.save()

func draw(u):
	if hidden:return
	if finished or paused:
		u.box(480,265,640,343,a.INK)
		u.border(489,274,622,325,a.BRASS,1.)
		u.txt("飞行课    ·    "+("结课" if finished else "悬停"),800,340,24,a.BRASS,u.cn,1)
		u.txt("穿环    %d / 10"%score,800,414,37,a.PALE,u.cn,1)
		u.txt(text if finished else "W A S D 环视    ·    F7 隐藏界面    ·    空格继续飞行",800,477,20,a.SEA,u.cn,1)
		u.txt(("R  重飞       " if finished else "")+"E  返回观星塔",800,552,19,a.FADED,u.cn,1)
		return
	u.box(45,38,303,100,a.INK)
	u.txt("飞行课    /    逐星",64,75,23,a.BRASS)
	u.txt("穿环  %02d / 10      最佳  %02d"%[score,a.best],64,110,17,a.PALE)
	u.bar(46,133,301,4,distance/length,a.SEA)
	if index<SLOTS.size():
		u.box(628,60,344,74,a.INK)
		u.txt("下一环    %d m"%ceili(target(index)-distance),800,88,18,a.PALE,u.cn,1)
		u.box(674,111,252,2,a.FADED)
		u.box(800+SLOTS[index]*90-38,106,76,12,Color("508780"))
		u.draw_circle(Vector2(800+sidestep*12,112),6.,a.BRASS)
	if note>0.:u.txt(text,800,215,26,a.BRASS,u.cn,1,true)
	u.txt("A / D  左右移动金点穿环      W / S  加减速      空格  悬停      F7  纯净视野      E  返塔",800,844,19,a.PALE,u.cn,1,true)
