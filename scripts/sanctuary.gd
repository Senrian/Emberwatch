extends RefCounted
const CENTER=Vector3(-40,0,-40)
const WALL=35
const HEIGHT=7.1
const ROLES=["电台  ·  老顾","军需  ·  周挺","医务  ·  林医生","工程  ·  赵岚"]
const SERVICE=[Vector3(-4,0,-6),Vector3(5,0,-5),Vector3(-5,0,5),Vector3(5,0,6)]
var g
var k
var people=[]
var doors=[]
var walkers=[]
var shot=0.0
var alarm=0.0
var incidents=0
var alert=false
var inner_enemy=0
var boundary
var light
var loc=Vector3.ZERO
var near=""
var target=-1
var safe=false
var roof=false
var space
var lights=[]
var guards=[]
var wire=0
var fence:Node3D

func _init(game):
	g=game
	space=Node3D.new()
	g.add_child(space)
	k=preload("res://scripts/kit.gd").new(space)
	for i in 4:wall(i)
	plaza()
	patrol()
	outpost()
	life()
	k.flush()

func wall(i):
	var dir=g.DIR[i]
	k.at(CENTER+dir*WALL,-i*PI/2)
	for s in [-1,1]:
		k.b(Vector3(19.25*s,3.55,0),Vector3(32.5,7.1,2.35),"8e9288","wall")
		k.solid(Vector3(19.25*s,3.55,0),Vector3(32.5,7.1,2.35))
		k.b(Vector3(19.25*s,6.84,1.15),Vector3(32.5,.27,.23),"c68b38","rust")
		for j in range(4,35,5):
			k.b(Vector3(j*s,3.45,1.16),Vector3(.6,6.9,.52),"676958","wall")
			k.b(Vector3(j*s,7.54,-1.05),Vector3(.089,1.15,.091),"594e43","steel")
			if j<20:k.model("industrial_wall_lamp",Vector3(j*s,4.67,1.44),0,Vector3.ONE*1.65,65)
			if j==9:k.lamp(Vector3(j*s,4.5,2.04),"ffc078",3.7,9)
		k.b(Vector3(19*s,7.38,-1.02),Vector3(32,.54,.23),"a7a18c","wall")
		k.b(Vector3(19*s,8.05,-1.04),Vector3(32,.069,.073),"8c6d42","rust")
		k.b(Vector3(19*s,7.77,-1.04),Vector3(32,.041,.048),"4b4948","steel")
	k.b(Vector3(0,5.76,0),Vector3(6,2.68,2.62),"848579","wall")
	k.solid(Vector3(0,5.76,0),Vector3(6,2.68,2.62))
	if i in [1,2]:
		var pivot=Node3D.new()
		space.add_child(pivot)
		pivot.transform=k.frame
		var door=AnimatableBody3D.new()
		door.sync_to_physics=false
		pivot.add_child(door)
		k.solid(Vector3(0,2.2,0),Vector3(6,4.42,.34),door)
		k.part(door,Vector3(0,2.2,0),Vector3(5.99,4.4,.24),k.uniform("465453",.7,.53))
		for j in 14:k.part(door,Vector3(0,.14+j*.31,0),Vector3(5.95,.06,.33),k.uniform("2a3939",.63))
		for s in [-1,1]:
			for j in 10:k.part(door,Vector3(j*.58-2.59,.37,s*.183),Vector3(.26,.58,.029),"d5a148","box",Vector3(0,0,-.45))
			k.label3("北 岸 社 区   /   0%d"%i,Vector3(0,5.54,s*1.34),.72,"fff1ce",PI if s<0 else 0.0)
		doors.append({"node":door,"pos":CENTER+dir*WALL,"t":0.0,"lamp":k.lamp(Vector3(0,4.17,1.7),"85efa8",4,7)})
	else:
		k.b(Vector3(0,2.24,0),Vector3(6,4.48,2.35),"8e9288","wall")
		k.solid(Vector3(0,2.24,0),Vector3(6,4.48,2.35))
		k.b(Vector3(0,4.1,1.34),Vector3(8.02,1.42,.18),"203933")
		k.label3("北 岸 联 防   /   生活区",Vector3(0,4.14,1.45),.56)
		if i==0:
			for h in 20:k.b(Vector3(-4.38,.22+h*.36,1.74),Vector3(.77,.06,.13),"ab8956","steel")
			for s in [-1,1]:k.b(Vector3(-4.38+.41*s,3.81,1.74),Vector3(.077,7.62,.11),"d89c36","rust")
			for a in [-1,1]:
				k.model("concrete_road_barrier",Vector3(5.5*a,7.11,-.82),0,Vector3(2,.9,.88),108)
				guards.append(k.model("soldier_tac",Vector3(5.66*a,7.11,0),PI,Vector3.ONE,86))
			light=k.lamp(Vector3(0,7.69,-1.75),"fc6439",1.8,14)
			k.model("portable_generator",Vector3(4.4,0,2.05),.12,Vector3.ONE*1.8)
			k.label3("↑  北墙岗哨",Vector3(-2.02,2.17,1.24),.52,"ffd98f")
	k.flush()

func plaza():
	k.at(CENTER)
	k.b(Vector3(0,.027,0),Vector3(16,.048,16),"acada0","walk")
	for n in 4:
		var p=SERVICE[n]
		var sign_z=1 if n<2 else -1
		var ang=0 if n<2 else PI
		var yaw=-PI/2 if n%2 else PI/2
		k.b(p+Vector3(0,3.1,0),Vector3(5,.13,4.33),"61644a","rust","box",Vector3(.078*sign_z,0,0))
		for s in [-1,1]:
			for a in [-1,1]:
				var q=p+Vector3(s*2.26,1.54,1.89*a)
				k.b(q,Vector3(.095,3.16,.095),"56574c","steel")
				k.solid(q,Vector3(.093,3.12,.09))
		k.b(p+Vector3(0,2.72,sign_z*1.89),Vector3(4.49,.57,.089),"253932")
		k.label3(ROLES[n],p+Vector3(0,2.71,sign_z*1.957),.345,"ffdead",ang)
		k.b(p+Vector3(0,2.4,1.89*sign_z),Vector3(2.39,.041,.085),"ffc675","glow")
		var warm=k.lamp(p+Vector3(0,2.41,1.09*sign_z),"ffc689",4.25,6.6)
		warm.shadow_enabled=true
		warm.shadow_bias=.036
		warm.distance_fade_begin=19
		warm.distance_fade_length=6
		k.model("wooden_table_02",p+Vector3(0,.06,.69*sign_z),ang,Vector3(1.95,1,1.26))
		k.solid(p+Vector3(0,.46,.69*sign_z),Vector3(2.05,.82,.86))
		var top=p+Vector3(0,.867,.69*sign_z)
		if n==0:k.model("vintage_radio_transceiver",top,ang,Vector3.ONE*1.03)
		elif n==1:k.model("ammo_box",top,PI/2,Vector3.ONE*2.91)
		elif n==2:
			k.model("vintage_day_bed",p+Vector3(-1.63,.08,0),PI/2)
			k.b(top+Vector3(0,.144,0),Vector3(.57,.28,.4),"647261","steel")
			k.b(top+Vector3(0,.147,-.201),Vector3(.18,.045,.012),"faecda")
			k.b(top+Vector3(0,.147,-.203),Vector3(.045,.18,.012),"faecda")
		else:k.model("portable_generator",top,ang,Vector3.ONE)
		k.model("steel_frame_shelves_01",p+Vector3(1.49,.06,-sign_z*.91),ang,Vector3.ONE*.104)
		for j in 3:k.model("wooden_crate_02",p+Vector3(1.49,.07+j*.51,sign_z*.36),ang,Vector3.ONE*.97)
		var npc=k.model("~"+["ethan","carlos","hannah","mei"][n],p+Vector3(0,.075,-.38*sign_z),ang,Vector3.ONE*(1.015 if n%2 else .962),68)
		people.append(npc)
		animate(npc,"Idle")
		k.model(["+binder_notebook","+long_life_food","+pot_enamel_01","+cross_pein_hammer"][n],top+Vector3(-.64,.01,0.),ang+.22,Vector3.ONE)
	for n in [-1,1]:
		for j in 4:
			var p=Vector3(n*5.09,.04,j*3.6+11.5)
			if n==1:
				k.model("wooden_picnic_table",p,PI/2)
				k.solid(p+Vector3.UP*.52,Vector3(2.9,1,2.09))
			else:
				k.model("wooden_crate_02",p,.1,Vector3.ONE*1.48)
				k.model("shrub_02",p+Vector3(-.2,.15,.3),1.5,Vector3.ONE*.47)
		k.model("street_lamp_01",Vector3(n*3.4,0,11.23),0,Vector3.ONE*1.3)
		k.lamp(Vector3(n*3.4,4.24,11.23),"ffd7a7",4.5,12)
	k.b(Vector3(5.2,3.3,12),Vector3(4.7,1,.13),"254439")
	k.label3("公 共 食 堂",Vector3(5.2,3.3,11.91),.53,"ffdf9b",PI)
	for j in 2:k.b(Vector3(3.15+j*4.1,1.63,12),Vector3(.084,3.31,.083),"4b514b","steel")
	for a in range(-2,3):
		for j in 13:
			var q=Vector3(j-6,4.92+.021*pow(j-6,2),a*7.38)
			k.b(q,Vector3(1.03,.033,.031),"282a28","steel","box",Vector3(0,0,.042*(j-6)))
			if j%2==1:k.b(q-Vector3.UP*.105,Vector3(.112,.168,.116),"ffdb85","glow","ball")
		for s in [-1,1]:k.b(Vector3(6.33*s,2.94,a*7.38),Vector3(.091,5.86,.091),"353831","steel")

func animate(node,clip):
	var a=node.find_child("AnimationPlayer",true,false)
	if a and a.has_animation(clip):
		a.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
		a.play(clip)
		a.advance(randf())

func patrol():
	k.at(CENTER)
	for i in 9:
		var npc=k.model("soldier",Vector3.ZERO,0,Vector3.ONE*randf_range(.88,.99),82)
		animate(npc,"walk")
		var anim=npc.find_child("AnimationPlayer",true,false)
		if anim:anim.speed_scale=.76+i*.018
		uniforms(npc,i)
		walkers.append(npc)
	for j in 3:
		k.model("burnt_car",Vector3(-8+j*9,.07,-55-j*3),.78+j,Vector3.ONE,80)
		k.model("concrete_road_barrier",Vector3(j*6-6,.07,-49),.1,Vector3.ONE*1.3,90)

func home():
	g.player.position=CENTER+Vector3(0,.11,9.2)
	g.yaw=0
	g.pitch=-.026
	g.rise=0
	g.player.velocity=Vector3.ZERO
	g.building=false
	g.update_cam()
	g.notice("北岸社区    靠近柜台按 E 交互     F6 前往北墙",4.5)

func tower():
	g.player.position=CENTER+Vector3(0,7.11,-34.98)
	g.player.velocity=Vector3.ZERO
	g.yaw=0
	g.pitch=-.43
	g.rise=0
	g.building=false
	g.update_cam()
	g.notice("社区北墙     ·     F5 返回广场")

func interact():
	if near=="":return false
	if near=="wire":
		if wire>0:g.notice("拦阻网尚能拦截 %d 名攀爬者"%wire)
		elif g.spend(45):
			wire=3
			fence.visible=true
			g.sound("place")
			g.notice("拦阻网架设完成   ·   可阻挡三次翻越")
			g.save()
	elif near=="gate":
		doors[target].t=5
		g.sound("metal",0,.55)
		g.notice("门禁开启   ·   通过后自动落锁")
	elif near=="ladder":tower()
	elif near=="table":
		if g.camp.enabled:
			g.camp.packs.open("store","社区物资库")
		else:g.notice("公共食堂    ·   剧情模式中开放后勤经营")
	elif near=="person":
		var anim=people[target].find_child("AnimationPlayer",true,false)
		anim.play("Talk",.24)
		anim.queue("Idle")
		if g.camp.enabled:
			match target:
				0:g.camp.open(0)
				1:g.camp.packs.open("store","军需库")
				2:
					if g.camp.d.med>=1:
						g.camp.d.med-=1
						g.health=g.maxhp()
						g.camp.d.bleed=false
						g.camp.d.injury=0
						g.notice("社区诊疗完成    药品 −1")
					else:g.notice("社区缺少药品")
				3:g.camp.open(3)
		else:g.notice(ROLES[target]+"    /    "+["守住北门，我帮你盯着电台。","旧街的物资箱里还有弹药。","受伤了就用 H 包扎，别硬撑。","靠近破损的城门按 E，我帮你搭把手。"][target])
	return true

func launch_raid():
	if alert:return
	alert=true
	alarm=15.0
	g.sound("alarm",-7,1.16)
	g.warning("北岸社区北墙发现攀爬者    /    F6 紧急增援")
	g.notice("守军正在掩护    ·    到社区北墙按 E 加固铁丝网",4.8)
	incidents+=1
	g.swarm.total+=6+mini(12,g.camp.d.victories*2)
	for i in 6+mini(12,g.camp.d.victories*2):
		g.swarm.spawn(0,1 if i%3==0 else 0,19,0)
		var z=g.swarm.live.back()
		z.raid=true
		z.age=-i*1.06
		z.side=(-3.6+1.2*((i*3+incidents)%7))+randf_range(-.12,.12)
		z.pos=CENTER+Vector3(z.side,0,-54)
		z.node.position=z.pos
		z.dist=900.0
		z.attack=0.0

func release_hold(z):
	if z.has("clutch"):
		z.clutch.release()
		z.erase("clutch")

func brace(z,start):
	if not z.has("clutch"):
		z.clutch=preload("res://scripts/east30_clamber.gd").new(z)
		z.clutch.start_pos=start
	return z.clutch

func climber(z,dt):
	if g.cheats[4]:return
	if wire>0 and z.age<14.78 and z.age+dt>=14.78:
		wire-=1
		fence.visible=wire>0
		g.sound("metal",-5,.88,z.pos)
		g.swarm.hit(z,9999,false,true)
		g.notice("拦阻网损毁    E  重新架设" if wire==0 else "拦阻网拦下攀爬者    剩余 %d 次"%wire,2)
		return
	z.age+=dt
	var t=z.age
	var x=z.side
	var p=Vector3(x,0,-54)
	var near_x=clampf(x,-2.73,2.73)
	if t<=6.:
		release_hold(z)
		p.z+=clampf(t/6.,0.,1.)*10.473
	elif t<10.71:
		var a=(t-6.)/4.71
		var rig=brace(z,CENTER+p)
		rig.scale_wall(z,CENTER+Vector3(x,.0,-42.718),a*3.117,smoothstep(.0,.083,a))
		p=z.pos-CENTER
	elif t<12.7:
		var a=(t-10.71)/1.99
		var origin=CENTER+Vector3(x,3.265,-42.27)
		var rig=brace(z,origin)
		rig.start_pos=origin+Vector3(.0,-.148,-.972)
		rig.ledge(z,origin,a,.0,-.265)
		if a<.686:rig.land_out.y=-3.265
		p=z.pos-CENTER
	elif t<13.798:
		release_hold(z)
		var a=(t-12.7)/1.098
		p=Vector3(lerpf(x,near_x,smoothstep(.0,1.,a)),4.64,lerpf(-40.274,-37.587,a))
		z.mesh.rotation.x=.035
	elif t<15.46:
		var a=(t-13.798)/1.662
		var origin=CENTER+Vector3(near_x,4.767,-36.261)
		var rig=brace(z,origin)
		rig.start_pos=origin+Vector3(.0,-.127,-1.326)
		rig.ledge(z,origin,a,.0,.693)
		p=z.pos-CENTER
	elif t<=18.:
		release_hold(z)
		var a=(t-15.46)/2.54
		p=Vector3(near_x,7.1,lerpf(-34.265,-33.65,a))
		z.mesh.rotation.x=.0
	elif t<=19.:
		release_hold(z)
		p=Vector3(near_x,7.1*(1.-pow(t-18.,2.)),-33.65+1.8*(t-18.))
	else:
		release_hold(z)
		p=Vector3(near_x*clampf(1.-(t-19.)/6.,0.,1.),0,minf(-2.6,-31.85+(t-19.)*z.speed))
		if p.z>=-2.61:
			if z.attack<=0:
				g.camp.d.spirit=maxi(0,g.camp.d.spirit-1)
				if not g.cheats[0]:g.core_hp=maxf(0,g.core_hp-15)
				z.attack=1.6
				if z.anim:z.anim.play("Zombie Attack")
		else:z.mesh.rotation.x=0.0
	z.attack-=dt
	z.pos=CENTER+p
	z.node.position=z.pos
	if z.pos.distance_to(g.player.position)<1.68 and z.attack<=0:
		g.wound(8)
		z.attack=1.0

func step(dt):
	var time=g.clock_s
	loc=g.player.position-CENTER
	safe=maxf(abs(loc.x),abs(loc.z))<34 and not g.camp.field.active
	roof=loc.y>=6.9 and abs(loc.x)<33 and loc.z< -33 and loc.z> -37
	near=""
	for i in doors.size():
		var e=doors[i]
		var distance=e.pos.distance_to(g.player.position)
		if distance<4:
			near="gate"
			target=i
		e.t=maxf(e.t-dt,0)
		if distance<1.7:e.t=maxf(e.t,1.2)
		e.node.position.y=move_toward(e.node.position.y,3.72 if e.t>0 else 0.0,dt*2.58)
	for i in 4:
		if SERVICE[i].distance_to(loc)<3.55:
			near="person"
			target=i
	if loc.distance_to(Vector3(-4,0,-32))<3.8:near="ladder"
	if loc.distance_to(Vector3(5,0,13))<4.5:near="table"
	if roof and abs(loc.x)<7:near="wire"
	for j in walkers.size():
		var t=fposmod(time*(1.02+.065*j)+j*8.27,92.0)
		var lane=1.54 if j%2 else -.97
		var p=Vector3(lane,.06,-23+t if t<46 else 69-t)
		var a=0.0 if t<46 else PI
		if j%3==0:
			p=p.rotated(Vector3.UP,PI/2)
			a+=PI/2
		walkers[j].position=CENTER+p
		walkers[j].rotation.y=a
	if not alert:return
	shot-=dt
	alarm=maxf(0,alarm-dt)
	light.light_energy=6+sin(time*9)*5
	var zbest
	inner_enemy=0
	for z in g.swarm.live:
		if not z.has("raid"):continue
		inner_enemy+=1
		if not zbest or z.age>zbest.age:zbest=z
	if not zbest:
		alert=false
		light.light_energy=1.2
		g.notice("攀爬者清除完毕   北岸社区恢复警戒")
	elif shot<=0 and zbest.age>=1:
		shot=.91/(1+.093*g.camp.d.levels[4])
		var guard=guards[incidents%2]
		incidents+=1
		var from=guard.global_position+Vector3.UP*1.44
		g.sound("shot",-14,1.12,from)
		g.tracer(from,zbest.pos+Vector3.UP*1.23,"ffc787")
		g.swarm.hit(zbest,15+g.camp.d.levels[4]*3,false,true)

func uniforms(npc,index):
	for m in npc.find_children("*","MeshInstance3D",true,false):
		for j in m.mesh.get_surface_count():
			var mat=m.get_active_material(j)
			if not mat:continue
			if mat.resource_name in ["HeadphonesT","GreenCap"]:
				m.visible=false
				continue
			mat=mat.duplicate()
			if mat.resource_name in ["Soldier_Clothes","Soldier_Fabric","Soldier_Iron","Soldier_Armor","Soldier_Metal"]:
				mat.albedo_texture=load("res://assets/plastered_wall_03_Diffuse.jpg")
				mat.albedo_color=Color(["5c6361","9d8764","738269","867365","435468"][index%5])
				mat.metallic=.13
				mat.roughness=.83
				mat.uv1_scale=Vector3.ONE*4.3
			elif index in [3,4,5] and mat.resource_name.contains("Mil_Suit") and "Head" not in mat.resource_name:
				mat.albedo_color=Color(["b39a7b","b7c6d9","a2a783"][index-3])
			m.set_surface_override_material(j,mat)

func outpost():
	k.at(CENTER)
	# Inspection rungs are welded onto the north side of the city wall.
	# Their pitch matches the hand and foot targets in scale_wall.
	for j in 14:
		var y=.011+j*.33
		for end in [-1.,1.]:
			k.b(Vector3(2.067*end,y+.056,-42.746),Vector3(4.139,.044,.098),"66655a","rust")
			k.b(Vector3(2.067*end,y+.081,-42.788),Vector3(4.139,.013,.024),"bea977","steel")
	for j in 8:
		var x=(j-3.5)*1.171
		k.b(Vector3(x,2.198,-42.639),Vector3(.087,4.509,.112),"766c51","rust")
		for h in [.325,1.666,2.952,4.23]:
			k.b(Vector3(x,h,-42.479),Vector3(.135,.077,.349),"616259","rust")
	# A narrow service deck spans the gap from the outer parapet.
	k.b(Vector3(0,4.55,-37),Vector3(9,.18,2.3),"765d46","rust")
	k.solid(Vector3(0,4.55,-37),Vector3(9,.18,2.3))
	for x in [-4.24,-2,0,2,4.24]:
		k.b(Vector3(x,4.26,-37),Vector3(.19,.46,2.36),"565358","steel")
	for j in 15:
		k.b(Vector3(j*.56-3.92,4.65,-37),Vector3(.535,.056,2.27),"907057","wood")
	for s in [-1,1]:
		k.model("street_lamp_01",Vector3(6.62*s,.05,-49),.18*s,Vector3.ONE*1.5,110)
		k.lamp(Vector3(6.44*s,4.2,-49),"ffbe78",4.8,14)
		k.model("tree_small_02",Vector3(6.83*s,0,-57),.7*s,Vector3.ONE*2.37,125)
		k.model("concrete_road_barrier_02",Vector3(5.64*s,0,-71),.25*s,Vector3.ONE*1.47,120)
		k.model("burnt_car",Vector3(3.41*s,.07,-63),-.87*s,Vector3.ONE,110)
		for j in 6:
			k.model("shrub_02" if j%3==0 else "weed_plant_02",Vector3(s*(5.6+sin(j*2)),.04,-47-j*2.23),j,Vector3.ONE*(.61 if j%3==0 else 2.36),83)
		for j in 3:
			k.model("old_tyre",Vector3(s*(3.27+.53*j),.15,-50-j*1.7),j,Vector3.ONE,82)
			k.model("trashbag",Vector3(s*(6.21-.53*j),.01,-48-j*4.12),.2*j,Vector3.ONE*1.48,90)
		k.b(Vector3(.15*s,.017,-62),Vector3(.084,.02,35),"af9155")
		for j in 13:
			k.b(Vector3(4.14*s,.011,-46-j*3.11),Vector3(.124,.02,1.7),"c6c6ac")
	k.model("covered_car",Vector3(0,.05,-75),.3,Vector3.ONE,128)
	fence=Node3D.new()
	space.add_child(fence)
	fence.position=CENTER+Vector3(0,7.5,-36.25)
	fence.visible=false
	var metal=k.uniform("a8a9a1",.76,.43)
	for j in 25:
		var x=(j-12)*.357
		for s in [-1,1]:
			k.part(fence,Vector3(x,.05,0),Vector3(.028,.87,.028),metal,"pipe",Vector3(.34,0,.65*s))
			k.part(fence,Vector3(x,.236,.04),Vector3(.017,.158,.022),metal,"pipe",Vector3(1.03*s,0,.67))
	for y in [-.19,.03,.26]:k.part(fence,Vector3(0,y,0),Vector3(9,.031,.023),metal)
	for j in range(-4,5,2):k.part(fence,Vector3(j,-.06,0),Vector3(.091,1.1,.07),k.mats.rust,"box",Vector3(-.24,0,0))

func life():
	k.at(CENTER)
	# Work yard, communal kitchen and planted borders leave the two crossing streets open.
	for s in [-1,1]:
		for a in [-1,1]:
			var p=Vector3(6.92*s,.052,8.84*a)
			k.model("wooden_crate_02",p,.17*s,Vector3.ONE*1.12)
			k.model("shrub_02",p+Vector3(.13,.25,.08),.1*a,Vector3.ONE*.51)
			k.model("weed_plant_02",p+Vector3(-.42*s,.04,.38*a),a,Vector3.ONE*2.75)
			k.model("plastic_monobloc_chair_01",Vector3(3.22*s,.08,a*7.08),.81*s,Vector3.ONE)
			var bush=Vector3(s*5.16,.1,a*10.04)
			k.model("tree_small_02",bush,1.9*a,Vector3.ONE*1.47,73)
			k.model("shrub_02",bush,.3,Vector3.ONE*.64,66)
			k.solid(bush+Vector3.UP*1.2,Vector3(.38,2.5,.38))
			k.model("cement_bag",Vector3(5.93*s,.06,a*8.13),.8*a,Vector3.ONE*1.3)
		for j in 4:
			var p=Vector3(s*(4.48+.41*sin(j)),.07,-12.8-3.44*j)
			k.model("wooden_crate_02",p,.13*j,Vector3.ONE*1.46)
			k.model("shrub_02",p+Vector3(-.16,.35,.13),j,Vector3.ONE*.69)
			k.model("weed_plant_02",p+Vector3(.43,.48,.11),j,Vector3.ONE*2.44)
		k.model("street_lamp_01",Vector3(6.37*s,.02,-23.7),s,Vector3.ONE*1.6)
		k.lamp(Vector3(6.37*s,3.87,-23.7),"ffcc84",3.42,11)
		k.model("power_box_01",Vector3(5.46*s,.05,-31.45),.32*s,Vector3.ONE*1.4)
		k.model("wooden_picnic_table",Vector3(13.2*s,.017,-4.72),-.44*s)
		for a in [-1,1]:
			for j in 3:
				var x=(3.73+j*.57)*s
				k.b(Vector3(x,2.16,a*8.31),Vector3(.48,.69,.023),["816656","cebca6","576c77"][posmod(j+a,3)],"stucco","box",Vector3(.13*a,0,.08*sin(j)))
			k.b(Vector3(4.73*s,2.56,a*8.31),Vector3(3.13,.025,.034),"403e37","steel")
			for x in [3.18,6.25]:k.b(Vector3(x*s,1.4,a*8.31),Vector3(.052,2.8,.049),"5a5753","steel")
	for j in 3:
		k.model("ammo_box",Vector3(6.04,.11+j*.282,-3.24),.04*j,Vector3.ONE*1.96)
	k.model("old_military_compressor",Vector3(3.3,.07,6.16),.12,Vector3.ONE)
	k.model("covered_car",Vector3(-4.94,.02,-26.87),.29,Vector3.ONE)
	k.model("wooden_table_02",Vector3(-4.09,.05,14.24),.17)
	k.model("vintage_radio_transceiver",Vector3(-4.09,.86,14.24),.31)
