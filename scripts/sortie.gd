extends RefCounted
const ORIGIN=Vector3(6680,0,0)
const ENTRY=Vector3(0,0,48)
var c
var g
var k
var root
var active=false
var line=0
var kind=0
var initial=0
var alarm=0.0
var clock=0.0
var objectives=[]
var boxes=[]
var grid
var prng=RandomNumberGenerator.new()
var layout=[]
var last_alive=0

func _init(camp):
	c=camp
	g=c.g

func launch(i):
	line=i
	kind=c.objective(i)
	active=true
	alarm=0
	clock=0
	g.swarm.reset()
	prng.seed=9811+i*821+c.d.front[i]*271+c.d.region*3549
	g.building=false
	g.reload_time=0
	g.hurt=0
	g.grenade_pending.map(func(q):q.node.queue_free())
	g.grenade_pending.clear()
	c.districts_clear()
	root=Node3D.new()
	g.add_child(root)
	k=preload("res://scripts/kit.gd").new(root)
	k.front_mats()
	grid=AStarGrid2D.new()
	grid.region=Rect2i(-27,-27,55,55)
	grid.cell_size=Vector2(2,2)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	generate()
	initial=maxi(3,c.danger(i)-c.d.partial[i])
	for j in initial:
		var pos=Vector3(prng.randf_range(-51,51),0,prng.randf_range(-49,19))
		if j%2:pos.x=[-48,-24,0,24,48][prng.randi()%5]
		else:pos.z=[-48,-24,0][prng.randi()%3]
		var id=2 if j%11==8 and c.d.front[i]>0 else (1 if j%6==4 else 0)
		g.swarm.spawn(line,id,110,j)
		var z=g.swarm.live.back()
		z.pos=ORIGIN+pos
		z.node.position=z.pos
		z.node.rotation.y=prng.randf_range(0,TAU)
		z.awake=false
		z.repath=0.0
		z.route=[]
		z.anim.play("Zombie Idle")
		z.anim.advance(randf()*1.6)
	last_alive=initial
	g.player.position=ORIGIN+ENTRY+Vector3.UP*.18
	g.player.velocity=Vector3.ZERO
	g.yaw=0
	g.pitch=-.05
	g.rise=0
	g.update_cam()
	g.menu("")
	g.warning(c.site(i)+"   /   "+c.S.TASKS[kind])
	g.notice("M 战区图    E 交互    I 背包    全部清除后回车队撤离",6.5)

func generate():
	k.at(ORIGIN)
	k.b(Vector3(0,-.18,0),Vector3(210,.35,210),"acb1b2","road")
	k.solid(Vector3(0,-.26,0),Vector3(152,.5,152))
	for a in 2:
		k.at(ORIGIN,PI*.5*a)
		for n in [-48,-24,0,24,48]:
			k.b(Vector3(n,-.035,0),Vector3(9,.067,116),"aaafb1","tar")
			for j in range(-13,14):k.b(Vector3(n,.019,j*4),Vector3(.12,.009,1.8),"d7bf74")
		for s in [-1,1]:
			for j in range(-7,8):
				var h=prng.randf_range(14,54)
				k.b(Vector3(j*10,h*.5,66*s),Vector3(9.8,h,13),"a69b89","front"+str([1,2,7][prng.randi()%3]))
			for j in range(-14,15):k.model("concrete_road_barrier",Vector3(j*4,0,s*56),0,Vector3(2.63,1.4,1),76)
	k.flush()
	layout.clear()
	var old=g.city.k
	var saved=g.city.rng.state
	g.city.k=k
	g.city.rng.seed=prng.randi()
	for x in [-36,-12,12,36]:
		for z in [-36,-12,12,36]:
			var p=Vector3(x,0,z)
			k.at(ORIGIN+p)
			var style=prng.randi()%5
			var rad=prng.randi_range(5,7) if style!=4 else 4
			if style==4:
				k.b(Vector3(0,.14,0),Vector3(8,.31,8),"b1aa92","wall")
				k.solid(Vector3(0,.4,0),Vector3(8,.85,8))
				for j in 3:k.model("tree_small_02",Vector3(j*2-2,.26,j*2-2),j,Vector3.ONE*1.57,87)
			else:g.city.building(rad*2,rad*2,prng.randi_range(2,7),false)
			layout.append([p,rad])
			for u in range(-rad-1,rad+2):
				for v in range(-rad-1,rad+2):
					grid.set_point_solid(cell(p+Vector3(u,0,v)+ORIGIN))
			var t=1 if x>0 else -1
			k.model("weed_plant_02",Vector3(-4,0,rad+1),0,Vector3.ONE*4.6,46)
			k.model("trashbag",Vector3(0,0,rad+1.1),.66,Vector3.ONE*1.44,43)
			if prng.randf()<.6:
				k.model("burnt_car",Vector3((rad+1.4)*t,.085,1.3),.1,Vector3.ONE,80)
				k.solid(Vector3((rad+1.4)*t,.6,1.3),Vector3(2,1.27,4.1))
				for j in range(-2,6,2):grid.set_point_solid(cell(ORIGIN+p+Vector3((rad+1.4)*t,0,j)))
			k.model("street_lamp_01",Vector3(-8.4,0,-8.4),0,Vector3.ONE*1.46,90)
			k.lamp(Vector3(-8,5,-8),"ffce93",3.8,12)
			if style in [0,1,2]:
				var loc=Vector3(8.6,0,6)
				k.model("wooden_crate_02",loc,0,Vector3.ONE,60)
				boxes.append(ORIGIN+p+loc)
	g.city.k=old
	g.city.rng.state=saved
	k.flush()
	k.at(ORIGIN)
	k.model("covered_car",ENTRY+Vector3(3,0,1),-.4,Vector3.ONE,108)
	k.model("portable_generator",ENTRY+Vector3(-3,0,0),.67,Vector3.ONE*1.4,82)
	k.b(ENTRY+Vector3(0,3.4,4),Vector3(8,1,.2),"1a413b")
	k.label3("撤 离 区     /     EVAC",ENTRY+Vector3(0,3.45,3.88),.57,"9fffce",PI)
	k.lamp(ENTRY+Vector3(0,2,2.26),"67ffba",2.1,7)
	for s in [-1,1]:
		k.b(ENTRY+Vector3(3.8*s,1.86,4),Vector3(.1,3.72,.1),"485650","steel")
	for side in [-1,1]:
		for n in range(-6,7):
			k.model("weed_plant_02",Vector3(side*(3.41+.5*cos(n)),0,n*7),.7*n,Vector3.ONE*(1.8+cos(n)),57)
			if n%3==0:k.model("old_tyre",Vector3(side*3.07,.18,n*7-.6),.58*n,Vector3.ONE,52)
			if n%2==1:k.model("trashbag",Vector3(side*3.54,0,n*7+.47),.15*n,Vector3.ONE,47)
		for n in 60:
			var angle=n*1.59
			k.b(Vector3((2.61+1.8*sin(angle))*side,.014,43-1.44*n),Vector3(.18,.005,.24),["817e64","aa9c79","655650"][n%3],"base","box",Vector3(0,angle,0))
	if kind!=0:
		for j in 2:
			var p=Vector3(-24 if j==0 else 24,0,[0,-24,-48][prng.randi()%3])
			var mark=k.lamp(p+Vector3.UP*1.77,"ff9744",2.3,7)
			var objective={"p":p+ORIGIN,"done":false,"light":mark,"squad":[],"cargo":[]}
			objectives.append(objective)
			if kind==1:
				k.model("concrete_road_barrier_02",p+Vector3(0,0,-1.68),.17,Vector3.ONE*1.08,92)
				for n in 3:
					var pos=p+Vector3((n-1)*.95,0,-.77*abs(n-1))
					var npc=k.model("soldier",pos,0,Vector3.ONE*(.88+.036*n),104)
					g.sanctuary.uniforms(npc,2*j+n)
					g.sanctuary.animate(npc,"crouch_idle" if n!=1 else "idle")
					objective.squad.append({"body":npc,"wait":n*.49,"path":[],"safe":false})
			elif kind==2:
				k.model("portable_generator",p,0,Vector3.ONE*1.87,99)
				k.model("wooden_table_02",p+Vector3(1.7,0,0),0,Vector3.ONE,99)
				k.model("vintage_radio_transceiver",p+Vector3(1.7,.8,0),0,Vector3.ONE*1.3,99)
				k.b(p+Vector3(-.55,2.69,-.5),Vector3(.075,5.38,.075),"645649","steel","pipe")
				for n in 4:k.b(p+Vector3(-.55,4.46+.25*n,-.5),Vector3(1.34-.17*n,.035,.037),"909392","steel")
			else:
				for a in 3:objective.cargo.append(k.model("wooden_crate_02",p+Vector3((a-1)*.88,0,0),.05*a,Vector3.ONE*1.54,99))
				k.model("covered_car",p+Vector3(2.86,0,-1.8),.32,Vector3.ONE,106)
	k.flush()

func cell(p):
	var q=p-ORIGIN
	return Vector2i(clampi(roundi(q.x*.5),-27,27),clampi(roundi(q.z*.5),-27,27))

func step(dt):
	clock+=dt
	if kind==1:evacuation(dt)
	alarm=maxf(0,alarm-dt)
	var target=g.player.position
	target.y=0
	g.swarm.growl-=dt
	var taken={}
	for z in g.swarm.live:
		z.hit=maxf(0,z.hit-dt)
		z.mesh.rotation.x=-z.hit*1.28
		var distance=z.pos.distance_to(target)
		if not z.awake and (distance<21 or (alarm>0 and distance<47) or z.hp<z.max or clock>45):
			z.awake=true
			z.anim.play("Zombie Reach",.26)
		if not z.awake:continue
		z.attack-=dt
		z.repath-=dt
		var dir=target-z.pos
		if distance<1.59:
			if not z.hitting:z.anim.play("Zombie Attack",.14)
			z.hitting=true
			if z.attack<=0 and not g.ray(z.pos+Vector3.UP,dir.normalized(),distance):
				g.wound([7,5,15][z.type])
				z.attack=1.2
				g.sound("pain",-8,.8,z.pos)
		elif not g.cheats[4]:
			if z.hitting:z.anim.play("Zombie Reach",.12)
			z.hitting=false
			if z.repath<=0:
				z.repath=randf_range(.43,.89)
				z.route=[]
				if g.ray(z.pos+Vector3.UP*.75,dir.normalized(),distance):
					var from=cell(z.pos)
					var to=cell(target)
					var path=grid.get_id_path(from,to,true)
					for index in range(1,path.size()):
						z.route.append(ORIGIN+Vector3(path[index].x*2,0,path[index].y*2))
			while z.route.size()>0 and z.route[0].distance_to(z.pos)<.38:z.route.pop_front()
			if z.route:dir=z.route[0]-z.pos
			var shift=dir.normalized()
			var h=cell(z.pos)
			if taken.has(h) and taken[h].distance_to(z.pos)<.81:shift=(shift+(z.pos-taken[h]).normalized()*.86).normalized()
			var advance=shift*dt*z.speed*.86
			if not g.ray(z.pos+Vector3.UP*.69,shift,.34):
				z.pos+=advance
			else:z.repath=0
			taken[h]=z.pos
		if distance<21 and g.swarm.growl<=0:
			g.sound("roar",0,randf_range(.76,1.17),z.pos)
			g.swarm.growl=1.6
		z.node.position=z.pos
		z.node.rotation.y=atan2(dir.x,dir.z)
	if last_alive>0 and g.swarm.live.is_empty():
		g.warning("街面已清空    /    "+("返回撤离区" if complete() else "完成剩余任务"))
	last_alive=g.swarm.live.size()

func complete():
	if not g.swarm.live.is_empty():return false
	for o in objectives:
		if not o.done:return false
	return true

func interact():
	for o in objectives:
		if not o.done and o.p.distance_to(g.player.position)<4:
			o.done=true
			o.light.light_color=Color("5cffc0")
			g.sound("ping")
			if kind==1:
				for unit in o.squad:
					var route=grid.get_id_path(cell(unit.body.position),cell(ORIGIN+ENTRY),true)
					for id in route:unit.path.append(ORIGIN+Vector3(id.x*2,0,id.y*2))
					unit.path.append(ORIGIN+ENTRY+Vector3(1.67,0,unit.wait*3.2))
			elif kind==2:g.sound("metal",-6,.74,o.p)
			elif kind==3:
				for crate in o.cargo:
					crate.position=ORIGIN+ENTRY+Vector3(-3.2+o.cargo.find(crate)*.91,0,1.43+objectives.find(o)*.94)
			g.notice(["","已接应三人，正沿街撤向车队","中继器已上线","物资已装车"][kind])
			return
	for i in boxes.size():
		if boxes[i].distance_to(g.player.position)<3.7:
			c.packs.open("field"+str(i),"现场物资")
			return
	if g.player.position.distance_to(ORIGIN+ENTRY)<6:
		if complete():finish(true)
		else:g.notice("仍有任务未完成，按 M 可请求提前撤回")
		return
	g.notice("接近黄色目标、补给或撤离点，按 M 查看战区")

func end_scene():
	if is_instance_valid(root):root.queue_free()
	root=null
	active=false
	objectives.clear()
	boxes.clear()
	layout.clear()
	k=null

func finish(win,down=false):
	var title=c.site(line)
	var d=c.d
	var result="撤回，保留清剿进度"
	if win:
		d.front[line]+=1
		d.partial[line]=0
		d.pressure[line]=maxi(0,d.pressure[line]-25)
		d.peaks=maxi(c.progress(),d.peaks)
		d.pop+=6 if kind==1 else 2
		d.food+=22 if kind==3 else 9
		d.med+=4
		d.spirit=mini(100,d.spirit+5)
		d.clears+=1
		g.scrap+=82
		g.grenades+=2
		g.points(115)
		result="收复"+title
	else:
		d.partial[line]=mini(c.danger(line)-3,d.partial[line]+initial-g.swarm.live.size())
		d.spirit=maxi(0,d.spirit-3)
		if down:
			d.injury=3
			d.bleed=false
			g.health=35
			d.med=maxi(0,d.med-4)
			result="负伤送回，休养三天"
	end_scene()
	c.districts_clear()
	g.swarm.reset()
	g.swarm.patrol()
	g.sanctuary.home()
	c.day(result)

func evacuation(dt):
	for point in objectives:
		if not point.done:continue
		for unit in point.squad:
			if unit.safe:continue
			var npc=unit.body
			if unit.wait>=0:
				unit.wait-=dt
				if unit.wait>=0:continue
				g.sanctuary.animate(npc,"run")
			while not unit.path.is_empty() and npc.position.distance_to(unit.path[0])<.18:unit.path.pop_front()
			if unit.path.is_empty():
				unit.safe=true
				npc.rotation.y=PI
				g.sanctuary.animate(npc,"idle")
				continue
			var dir=unit.path[0]-npc.position
			npc.rotation.y=lerp_angle(npc.rotation.y,atan2(dir.x,dir.z),minf(1,dt*10))
			npc.position=npc.position.move_toward(unit.path[0],dt*4.26)
