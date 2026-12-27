extends RefCounted
# The cistern occupies the space between the eastern classrooms and lake level.
# Battles have a separate shield and a protected return point for persistence.
const BASE=Vector3(15,-9.65,-6)
const NAMES=["望湖医院    /    隔离区回声","东浦机修厂    /    炉心残影","星潮学院    /    地下封印室"]
const INTRO=["巡夜队听到地下病房在敲门。沿回声追进封印室，挡住两轮尸群。","熔炉边只剩下一排焦黑蹄印。提防突袭的妖狼和炉底爬出的巨兽。","钟声唤醒了旧日的守卫。守过三轮，等潮水带走最后的诅咒。"]
const WAVES=[[[0,0,1,0],[1,0,0,1,3]],[[2,0,2],[2,1,4]],[[0,0,0,1],[2,1,0,2,0],[1,3,4,2]]]
const KINDS=["溺亡者","疾行尸","噬光狼妖","铁面尸卫","赤潮熊妖"]
const LIFE=[80,65,122,246,540]
const HEIGHT=[1.74,1.8,1.5,2.77,3.28]
const SPEED=[2.21,4.37,3.67,2.02,2.79]
const RANGE=[1.96,1.85,2.65,2.57,4.87]
const DAMAGE=[12,10,17,24,29]
const BADGE=["a3ccc1","f7d085","88bfff","d5ae84","fa7450"]
const Swarm=preload("res://scripts/swarm.gd")
var l
var a
var w
var g
var room
var world
var staff=Node3D.new()
var decor=Node3D.new()
var monsters=[]
var rings=[]
var braziers=[]
var running=false
var active=false
var mode=2
var round_no=0
var timer=.0
var passed=false
var message=""
var score=0
var origin
var old_yaw
var old_tilt
var old_fov
var old_torch
var old_gun
var old_hud
var health=100.
var capacity=100.
var vials=1
var dash=.0
var roll=.0
var pulse=.0
var hurt=.0
var cast=.0
var hit=.0
var clock=.0
var floaters=[]
var heading=Vector3.ZERO
var held=false
var target
var ragdolls=[]
var paused=false
var intro=false
var horn_mesh
var sets={}
var spent=false

func _init(book):
	l=book
	a=l.a
	w=a.w
	g=a.g
	room=a.halls
	world=a.ORIGIN+BASE
	decor.position=BASE
	room.below.add_child(decor)
	decor.visible=false
	g.cam.add_child(staff)
	staff.visible=false
	var copper=g.k.uniform("dd9f54",.69,.24,.26)
	var oak=g.k.uniform("502f27",.18,.38,.07)
	var ice=g.k.uniform("62edff",.29,.19,2.3)
	g.k.part(staff,Vector3(.0,-.07,0),Vector3(.052,.96,.052),oak,"round")
	for j in 9:
		g.k.part(staff,Vector3(0,.29-j*.063,0),Vector3(.065,.017,.065),copper,"round")
	for j in 5:
		var handle=Node3D.new()
		staff.add_child(handle)
		handle.rotation.y=j*TAU/5.
		g.k.part(handle,Vector3(.05,.394,0),Vector3(.032,.225,.042),copper,"cone",Vector3(0,0,-.366))
		g.k.part(handle,Vector3(.067,.448,0),Vector3.ONE*.024,ice,"ball")
	g.k.part(staff,Vector3(.0,.483,0),Vector3(.103,.17,.103),ice,"ball")
	var gem=hoop(staff,.115,.006,"f1ae4c",.92)
	gem.position.y=.482
	gem.rotation.x=1.11
	for x in [-1,1]:
		for z in [-10.5,-3.5,3.5,10.5]:
			var flame=OmniLight3D.new()
			flame.position=Vector3(x*10.51,2.29,z)
			flame.light_energy=5.
			flame.light_color=Color("ffa057")
			flame.omni_range=11.
			decor.add_child(flame)
			braziers.append(flame)
			for j in 7:
				var fire=g.k.part(decor,Vector3(x*12.78+sin(j*3.1)*.48,1.06,z+cos(j)*.4),Vector3(.18,.7,.14),g.k.uniform("ff8822" if j%2 else "ffd578",0.,.44,2.57),"cone")
				rings.append(fire)
	for z in [-11,0,11]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(0,5.75,z)
		lamp.light_color=Color("8be0f7")
		lamp.light_energy=5.1
		lamp.omni_range=16.
		decor.add_child(lamp)

func hoop(parent,r,width,col,light):
	var obj=MeshInstance3D.new()
	var shape=TorusMesh.new()
	shape.inner_radius=r-width
	shape.outer_radius=r+width
	shape.rings=60
	shape.ring_segments=6
	obj.mesh=shape
	obj.material_override=g.k.uniform(col,.24,.33,light)
	obj.cast_shadow=0
	parent.add_child(obj)
	return obj

func prompt(which):
	mode=which
	intro=true
	paused=false
	passed=false
	g.menu("seal")

# The two echoes borrow the same stone hall, with equipment by its
# outer columns. Keep every prop beyond the playable combat floor.
func arrange_echo():
	for which in sets:sets[which].space.visible=mode==which
	spent=false
	if mode==2:return
	if not sets.has(mode):
		var clinic=mode==0
		var wing=-1. if clinic else 1.
		var space=Node3D.new()
		decor.add_child(space)
		space.position=Vector3(wing*11.53,.036,3.5)
		space.rotation.y=-wing*PI*.5
		if clinic:
			room.detail(space,"models/vintage_day_bed",Vector3(-.86,0,-.117),.94,.04)
			room.detail(space,"models/plastic_monobloc_chair_01",Vector3(1.93,0,.037),.89,-.71)
			room.detail(space,"models/wooden_crate_02",Vector3(.74,0,-.08),.77,.0)
			room.detail(space,"models/vintage_radio_transceiver",Vector3(.74,.774,-.08),.347,.14)
		else:
			room.detail(space,"models/portable_generator",Vector3(0,0,.0),1.06,.0)
			room.detail(space,"models/old_military_compressor",Vector3(-1.74,0,-.09),1.35,.36)
			room.detail(space,"settlement/metal_toolbox",Vector3(1.71,.0,.14),.48,-.23)
			room.detail(space,"settlement/cross_pein_hammer",Vector3(1.42,.0,.66),.117,-.19)
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(.0,2.05,.49)
		lamp.light_color=Color("7affcb" if clinic else "f6b84c")
		lamp.omni_range=7.
		space.add_child(lamp)
		var mark=Label3D.new()
		mark.font=g.k.font
		mark.font_size=54
		mark.pixel_size=.0053
		mark.outline_size=13
		mark.position=Vector3(0,2.25,.57)
		mark.modulate=lamp.light_color
		space.add_child(mark)
		var circle=hoop(space,1.58,.023,"67ffbe" if clinic else "ffb641",1.82)
		circle.position=Vector3(0,.042,1.79)
		sets[mode]={"space":space,"mark":mark,"circle":circle,"lamp":lamp}
	var site=sets[mode]
	site.mark.text="望湖医院   /   急救物资" if mode==0 else "东浦机修厂   /   应急发电机"
	site.circle.visible=true
	site.lamp.light_energy=4.16

func at_station():
	if mode==2 or spent:return false
	return sets[mode].circle.global_position.distance_squared_to(g.player.position)<1.81*1.81

func use_station():
	if not at_station():return
	var site=sets[mode]
	if mode==0:
		if health>=capacity:return
		health=capacity
		expand(site.circle.global_position-world,4.4,"7affcb")
		g.sound("ping",-6.,1.22)
	else:
		if monsters.is_empty():return
		expand(site.circle.global_position-world,24.,"ffb641")
		for z in monsters.duplicate():
			z.stun=3.25
			z.wind=.0
			z.lunge=.0
			z.v=Vector3.ZERO
			z.warning.visible=false
			g.tracer(site.lamp.global_position,z.node.global_position+Vector3.UP,"ffcb86")
			hit_enemy(z,48.)
		g.sound("boom",-8.,1.15)
	spent=true
	site.circle.visible=false
	site.lamp.light_energy=.69
	site.mark.text="已取用" if mode==0 else "电力耗尽"

func station_note(u):
	var site=sets[mode]
	var near=at_station()
	var message_text="走进左侧绿圈   ·   E  恢复全部护盾" if mode==0 else "走进右侧金圈   ·   E  放电震晕全场敌人"
	if near and mode==0 and health>=capacity:message_text="护盾已满   ·   受伤后再来"
	if near and mode==1 and monsters.is_empty():message_text="等妖兽现身后再启动"
	if near or clock<5.:
		u.box(562,655,476,47,a.INK)
		u.txt(message_text,800,686,19,site.mark.modulate,u.cn,1)

func start():
	if not active:
		origin=g.player.position
		old_yaw=g.yaw
		old_tilt=g.pitch
		old_fov=g.cam.fov
		old_torch=g.torch.visible
		old_gun=g.arms.visible
		old_hud=g.hud_hidden
	g.torch.visible=false
	g.hud_hidden=false
	active=true
	intro=false
	paused=false
	passed=false
	running=true
	held=false
	clean()
	score=0
	round_no=0
	capacity=100.+(10 if l.known(0) else 0)
	health=capacity
	vials=1+int(l.tonic&1)+int((l.tonic>>1)&1)
	pulse=.0
	clock=.0
	dash=.0
	roll=.0
	cast=.0
	hurt=.0
	hit=.0
	target=null
	room.space.visible=false
	room.below.visible=true
	decor.visible=true
	arrange_echo()
	staff.visible=true
	staff.position=Vector3(.316,-.63,-.653)
	a.place(BASE+Vector3(0,.11,11.32),0.,-.063)
	g.menu("delve")
	g.msg_time=0.
	w.weather.tick(.3)
	timer=1.15
	g.sound("metal",-11.,.49)

func clean():
	for z in monsters:
		z.node.queue_free()
		z.warning.queue_free()
	for n in ragdolls:
		if is_instance_valid(n):n.queue_free()
	monsters.clear()
	ragdolls.clear()
	floaters.clear()
	target=null

func leave():
	if active:
		clean()
		running=false
		active=false
		staff.visible=false
		decor.visible=false
		room.below.visible=false
		room.space.visible=true
		held=false
		a.place(origin-a.ORIGIN,old_yaw,old_tilt)
		g.arms.visible=old_gun
		g.torch.visible=old_torch
		g.cam.fov=old_fov
		g.hud_hidden=old_hud
		w.weather.tick(.3)
	g.menu("")
	if passed:g.notice(message,4.2)

func key(code):
	if g.page=="seal":
		if code in [KEY_ESCAPE,KEY_E]:leave()
		elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if paused:
				paused=false
				g.menu("delve")
			else:start()
		return
	if code==KEY_ESCAPE:
		held=false
		paused=true
		g.menu("seal")
	if code==KEY_SPACE and dash<=0.:
		heading=motion()
		if heading==Vector3.ZERO:heading=Vector3.BACK.rotated(Vector3.UP,g.yaw)
		dash=2.35
		roll=.21
		g.sound("quiet",-13.,.76)
	if code==KEY_R and vials>0 and health<capacity:
		health=minf(capacity,health+38.+(12 if l.known(3) else 0))
		vials-=1
		w.alpine.sound("pour",-10.,1.4,null)
	if code==KEY_E:use_station()
	if code==KEY_Q:shock()
	if code==KEY_F7:g.hud_hidden=not g.hud_hidden

func input(event):
	if event is InputEventMouseMotion and not g.testing:
		g.yaw=wrapf(g.yaw-event.relative.x*.00205*g.sens,-PI,PI)
		g.pitch=clampf(g.pitch-event.relative.y*.00205*g.sens,-1.35,1.27)
		g.update_cam()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			held=event.pressed
			if held:fire()
		if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:shock()
	elif event is InputEventKey and event.pressed and not event.echo:key(event.keycode)

func action(s):
	if s=="cistern_back":leave()
	elif s=="cistern_start":key(KEY_ENTER)

# Tapered ridges follow a swept curve in the bear's head bind pose.
func horns():
	if horn_mesh:return horn_mesh
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var amber=StandardMaterial3D.new()
	amber.vertex_color_use_as_albedo=true
	amber.cull_mode=BaseMaterial3D.CULL_DISABLED
	amber.roughness=.49
	amber.metallic=.13
	tool.set_material(amber)
	var index=0
	for side in [-1.,1.]:
		for j in 37:
			var t=j/36.
			var arc=t*2.08
			var center=Vector3(side*(.155+.265*sin(arc)),1.18+.493*t-.076*sin(arc),.93+.072*sin(arc)-.422*t*t)
			var axis=Vector3(side*.5512*cos(arc),.493-.15808*cos(arc),.14976*cos(arc)-.844*t).normalized()
			var u=axis.cross(Vector3.RIGHT).normalized()
			var v=u.cross(axis)
			var flute=.5+.5*cos(t*PI*23.)
			var radius=.117*pow(1.-t,1.1)*(.91+.09*flute)+.001
			for k in 14:
				var angle=TAU*k/14.
				var normal=(cos(angle)*u+sin(angle)*v).normalized()
				var ivory=Color("341b14").lerp(Color("f2ce8f"),.07+.81*pow(t,.84))
				tool.set_color(ivory*(.79+.16*flute+.05*sin(angle*4.+t*5.6)))
				tool.set_normal(normal)
				tool.add_vertex(center+normal*radius*(1.+.063*sin(angle*5.+t*3.)))
				if j>0:
					var next=index-k+(k+1)%14
					for i in [index-14,next-14,index,index,next-14,next]:tool.add_index(i)
				index+=1
	horn_mesh=tool.commit()
	return horn_mesh

func spawn(kind,p,index):
	var node=Node3D.new()
	decor.add_child(node)
	node.position=p
	var model=[index%4,4,-1,5,-1][kind]
	var mob=Swarm.MODELS[model].instantiate() if model>=0 else w.wildlife._model(3 if kind==2 else 4,1)
	node.add_child(mob)
	mob.scale=Vector3.ONE*[1.06,1.,1.27,1.42,2.08][kind]
	var animation=mob.find_child("AnimationPlayer",true,false)
	var z={"node":node,"mob":mob,"anim":animation,"kind":kind,"hp":float(LIFE[kind]),"max":float(LIFE[kind]),"cd":.5,"wind":.0,"stun":.0,"lunge":.0,"toward":Vector3.ZERO,"hit":.0,"phase":index*2.18,"warning":hoop(decor,1.,.016,"fe4c27",1.85),"clip":"","v":Vector3.ZERO}
	z.warning.visible=false
	if model<0:
		z.sk=mob.find_children("*","Skeleton3D",true,false)[0]
		var mutant={"sk":z.sk,"kind":3 if kind==2 else 4}
		if kind==4:
			mutant.plates=w.wildlife.gem_mat.duplicate()
			mutant.plates.set_shader_parameter("vein_color",Vector3(2.6,.34,.038))
			mutant.plates.set_shader_parameter("rock_color",Vector3(.38,.089,.032))
			mutant.iris=w.wildlife.iris_mat.duplicate()
			mutant.iris.set_shader_parameter("iris",Vector3(2.8,.69,.075))
		w.wildlife._mutate(mutant)
		var m=mob.find_children("*","MeshInstance3D",true,false)[0]
		var fur=m.get_active_material(0).duplicate()
		fur.albedo_color=Color("88aabd" if kind==2 else "fff1df")
		fur.emission_enabled=true
		fur.emission=Color("137dba" if kind==2 else "d42519")
		fur.emission_energy_multiplier=.014 if kind==2 else .005
		m.set_surface_override_material(0,fur)
		if kind==4:
			var bone=w.wildlife._attach(z.sk,"head")
			var crown=MeshInstance3D.new()
			crown.mesh=horns()
			bone.add_child(crown)
	else:
		for part in mob.find_children("*","MeshInstance3D",true,false):
			if kind==3:
				var mat=part.get_active_material(0)
				if mat is StandardMaterial3D:
					mat=mat.duplicate()
					mat.emission_enabled=true
					mat.emission=Color("b93620")
					mat.emission_energy_multiplier=.029
					part.set_surface_override_material(0,mat)
	monsters.append(z)
	animate(z,false)
	animation.advance(index*.39)
	g.sparks(node.global_position+Vector3.UP,"57c6e7",5)

func animate(z,attack):
	var clip="Zombie Attack" if attack else "Zombie Reach"
	if z.kind==2:clip="howl" if attack else "run"
	if z.kind==4:clip="roar" if attack else "run"
	if z.clip==clip:return
	z.clip=clip
	z.anim.play(clip,.13)
	z.anim.speed_scale=1.34 if attack else [1.55,2.58,.76,1.63,.5][z.kind]

func wave():
	var order=WAVES[mode][round_no]
	for i in order.size():
		var x=[.0,-5.6,6.,-8.,8.32][i]
		var z=[-2.3,-4.6,-6.3,-8.5,-8.5][i]
		var here=g.player.position-world
		if here.z<.0:z=-z
		var point=Vector3(x,0,z)
		if point.distance_to(here)<7.:point.z=12. if here.z<.0 else -12.
		spawn(order[i],point,i)
	round_no+=1
	g.sound("roar",-9.,.7)

func motion():
	return Vector3(float(g.down(KEY_D))-float(g.down(KEY_A)),0,float(g.down(KEY_S))-float(g.down(KEY_W))).normalized().rotated(Vector3.UP,g.yaw)

func bounded(p,extra=.0):
	return Vector3(clampf(p.x,-10.39+extra,10.39-extra),0.,clampf(p.z,-15.02+extra,15.02-extra))

func pick():
	var best=35.
	var found=null
	var front=-g.cam.global_basis.z
	for z in monsters:
		var h=HEIGHT[z.kind]
		var r=[.53,.52,.79,.84,1.64][z.kind]
		var delta=z.node.global_position+Vector3.UP*h*.56-g.cam.global_position
		var dist=delta.dot(front)
		if dist<.0 or dist>best:continue
		var error=delta-dist*front
		error.y*=.65
		if error.length()<=r+dist*.011:
			best=dist
			found=z
	return found

func fire():
	if cast>0 or not running or paused:return
	cast=.231
	var victim=pick()
	var to=g.cam.global_position-g.cam.global_basis.z*31.
	var head=false
	if victim!=null:
		var h=HEIGHT[victim.kind]
		var at=victim.node.global_position
		var pos=g.cam.global_position-g.cam.global_basis.z*at.distance_to(g.cam.global_position)
		head=pos.y>at.y+h*.766 and victim.kind not in [2,4]
		to=at+Vector3.UP*h*(.87 if head else .58)
	else:
		var wall=g.ray(g.cam.global_position,-g.cam.global_basis.z,31.)
		if not wall.is_empty():to=wall.position
	var src=staff.to_global(Vector3(.0,.479,.0))
	g.tracer(src,to,"7bffff")
	g.sound("quiet",-9.,1.46)
	if victim!=null:
		var power=36.+(8 if l.known(4) else 0)
		hit_enemy(victim,(power*1.84 if head else power)*(3. if g.cheats[1] else 1.))
		hit=.13
	else:g.sparks(to,"75c9d7",2)

func hit_enemy(z,value):
	z.hp-=value
	z.hit=.13
	var center=z.node.global_position+Vector3.UP*HEIGHT[z.kind]*.61
	floaters.append([center,int(value),.56])
	g.sparks(center,"68dcfc" if z.kind==2 else "ff985e",3)
	if z.hp>0:return
	monsters.erase(z)
	z.warning.queue_free()
	score+=1
	animate(z,false)
	z.anim.pause()
	ragdolls.append(z.node)
	var fall=g.create_tween().set_parallel()
	fall.tween_property(z.mob,"rotation:x",-1.43,.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(z.node,"position:y",-.96,.79).set_delay(.35)
	fall.chain().tween_callback(z.node.queue_free)
	g.sound("crit",-11.,.84)
	if monsters.is_empty():timer=1.62

func expand(center,r,col):
	var halo=hoop(decor,1.,.018,col,2.2)
	halo.position=center+Vector3.UP*.154
	halo.scale=Vector3.ONE*.06
	var tween=g.create_tween()
	tween.tween_property(halo,"scale",Vector3.ONE*r,.35)
	tween.tween_callback(halo.queue_free)

func shock():
	if pulse>0 or not running or paused:return
	pulse=4.3 if l.known(1) else 6.
	var here=g.player.position-world
	expand(here,7.5,"68e6fa")
	for z in monsters.duplicate():
		var diff=z.node.position-here
		if diff.length()>7.5:continue
		z.stun=1.38 if z.kind!=4 else .77
		z.wind=.0
		z.warning.visible=false
		z.lunge=.0
		z.v=diff.normalized()*(5. if z.kind==4 else 19.)
		hit_enemy(z,62.)
	g.sound("boom",-13.,1.42)

func bite(dmg):
	if hurt>.06 or roll>0. or g.cheats[0]:return
	health=maxf(.0,health-dmg)
	hurt=.61
	g.sound("pain",-4.,.95)

func chase(z,dt,hero):
	var k=z.kind
	var p=z.node.position
	var delta=hero-p
	delta.y=0
	var dist=delta.length()
	var dir=delta.normalized()
	z.hit=maxf(.0,z.hit-dt)
	z.mob.rotation.x=-z.hit*1.82
	z.stun-=dt
	z.cd-=dt
	if z.stun>0:
		z.node.position=bounded(p+z.v*dt)
		z.v=z.v.move_toward(Vector3.ZERO,dt*61.)
		return
	if z.lunge>0:
		z.lunge-=dt
		z.node.position=bounded(p+z.toward*dt*14.,.3)
		if dist<2.05:
			bite(DAMAGE[k])
			z.lunge=.0
		return
	if z.wind>0:
		z.wind-=dt
		z.warning.visible=true
		z.warning.position=p+Vector3.UP*.11
		z.warning.scale=Vector3.ONE*(RANGE[k]*(1.-.22*z.wind))
		if z.wind<=0:
			z.warning.visible=false
			if k==2:z.lunge=.38
			elif k==4:
				expand(p,RANGE[k],"ff5528")
				g.sound("boom",-11.,.57,p+world)
				if dist<RANGE[k]:bite(DAMAGE[k])
			elif dist<RANGE[k] and dir.dot(z.toward)>.22:bite(DAMAGE[k])
			z.cd=1.26 if k<2 else 2.1
		return
	z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(dir.x,dir.z),minf(dt*7.5,1.))
	if dist<=(6.33 if k==2 else RANGE[k]*.85) and z.cd<=0:
		z.wind=[.53,.41,.69,.77,1.09][k]
		z.toward=dir
		animate(z,true)
		g.sound("roar",-10.,1.27 if k==2 else .71,z.node.global_position)
		return
	animate(z,false)
	var velocity=dir*SPEED[k]*minf(1.,maxf(.0,dist-1.05)*1.6)
	if dist>3. and k in [1,2]:velocity+=dir.cross(Vector3.UP)*sin(clock*1.73+z.phase)*2.31
	if dist<1.12:velocity-=dir*2.53
	for other in monsters:
		if other==z:continue
		var repel=p-other.node.position
		var radius=2.23 if k==4 or other.kind==4 else 1.04
		if repel.length_squared()<radius*radius:velocity+=repel.normalized()*(radius-repel.length())*4.62
	z.node.position=bounded(p+velocity*dt,.55 if k==4 else .0)

func finish(win):
	running=false
	passed=win
	held=false
	if win:
		var fresh=(l.tier&(1<<mode))==0
		l.tier|=1<<mode
		l.clears+=1
		l.tonic=0
		var bonus=([45,60,115][mode] if fresh else 17)
		g.scrap+=bonus
		g.frags+=score
		g.points(65+score*5)
		if fresh and mode==2:g.skill_pts+=1
		message="镇压 %d 只    /    +%d 废料"%[score,bonus]+("    ·    +1 技能点" if fresh and mode==2 else "")
		a.chime(3)
	else:
		message="护盾破裂，药材保留。等红圈快合拢时按空格闪开。"
		g.sound("break",-9.,.66)
	g.menu("seal")
	if win:g.save()

func step(dt):
	if not running or paused:return
	clock+=dt
	g.clock_s+=dt
	var dir=motion()
	roll-=dt
	cast=maxf(0.,cast-dt)
	dash=maxf(0.,dash-dt)
	pulse=maxf(0.,pulse-dt)
	hurt=maxf(0.,hurt-dt)
	hit=maxf(0.,hit-dt)
	var v=heading*17. if roll>0 else dir*(7.24 if g.down(KEY_SHIFT) else 5.47)
	g.player.velocity=Vector3(v.x,maxf(-16.,g.player.velocity.y-24.*dt),v.z)
	g.player.move_and_slide()
	var local=g.player.position-world
	var here=bounded(local)
	g.player.position=world+here+Vector3.UP*clampf(local.y,0.,.34)
	g.run=dir.length()
	g.stride+=dt*g.run*7.6
	g.update_cam()
	g.cam.fov=lerpf(g.cam.fov,78. if roll>0 else 69.,dt*9.)
	staff.position=Vector3(.42+sin(clock*1.77)*.012,-.702+.014*sin(clock*2.5),-.811+cast*.36)
	staff.rotation=Vector3(-.46+cast*.93,.03,.19)
	for i in braziers.size():braziers[i].light_energy=4.96+sin(clock*5.3+i)*.47
	for i in rings.size():rings[i].scale.y=.76+.43*sin(clock*6.+i)
	for f in floaters.duplicate():
		f[2]-=dt
		f[0].y+=dt*1.46
		if f[2]<=0.:floaters.erase(f)
	if held:fire()
	if monsters.is_empty():
		timer-=dt
		if timer<=0:
			if round_no>=WAVES[mode].size():
				finish(true)
				return
			wave()
	for z in monsters:
		if not g.cheats[4]:chase(z,dt,here)
	target=pick()
	if health<=0:finish(false)

func panel(u):
	u.box(281,176,1038,548,a.INK)
	u.border(291,186,1018,528,Color("a4835d"),1.2)
	u.txt(NAMES[mode],800,247,24,a.BRASS,u.cn,1)
	var title="进入夜巡" if intro else "暂时休整" if paused else "封印稳固" if passed else "被结界送回"
	u.txt(title,800,319,41,a.PALE,u.cn,1)
	u.txt(INTRO[mode] if intro or paused else message,800,376,20,a.SEA,u.cn,1)
	u.txt("W A S D 移动     ·     鼠标瞄准     ·     按住左键发射星矢     ·     右键或 Q 击退近敌",800,435,19,a.PALE,u.cn,1)
	u.txt("空格闪避    ·    R 饮药    ·    Esc 暂停或撤离    ·    夜巡护盾独立，受伤不影响本体",800,478,18,a.FADED,u.cn,1)
	u.txt("已结契 %d / 6    ·    携带药剂 %d    ·    共 %d 轮    ·    %s"%[l.amount(),1+int(l.tonic&1)+int((l.tonic>>1)&1),WAVES[mode].size(),"已完成" if l.tier&(1<<mode)!=0 else "尚未完成"],800,533,19,a.BRASS,u.cn,1)
	u.btn("cistern_start","继续" if paused else ("开始夜巡" if intro else "再战一次"),409,595,379,64,true,"ENTER")
	u.btn("cistern_back","返回原地",813,595,379,64,false,"ESC")

func draw(u):
	if g.hud_hidden:return
	if mode!=2 and not spent:station_note(u)
	if hurt>.15:u.border(3,3,1594,894,Color(1.,.16,.03,hurt*.62),18.)
	u.box(43,38,404,108,a.INK)
	u.txt(NAMES[mode],65,78,23,a.BRASS)
	u.txt("第 %d / %d 轮     ·     剩余 %d     ·     已击退 %d"%[maxi(1,round_no),WAVES[mode].size(),monsters.size(),score],65,120,18,a.PALE)
	if monsters.is_empty():u.txt("封印正在震动…",800,188,24,a.BRASS,u.cn,1,true)
	for z in monsters:
		var at=z.node.global_position+Vector3.UP*(HEIGHT[z.kind]+.33)
		if g.cam.is_position_behind(at):continue
		var screen=g.cam.unproject_position(at)-u.origin
		if screen.x<65 or screen.x>1535 or screen.y<95 or screen.y>710:continue
		var color=Color("ff815d") if z.wind>0 else Color(BADGE[z.kind])
		u.txt(("蓄势   " if z.wind>0 else "")+KINDS[z.kind],screen.x,screen.y-9,17,color,u.cn,1,true)
		u.box(screen.x-49,screen.y-2,98,9,a.INK)
		u.bar(screen.x-46,screen.y,92,5,z.hp/z.max,color)
	for f in floaters:
		if g.cam.is_position_behind(f[0]):continue
		var pos=g.cam.unproject_position(f[0])-u.origin
		u.txt(str(f[1]),pos.x+28,pos.y,21,a.BRASS,u.cn,1,true)
	u.draw_circle(Vector2(800,450),2.4,a.PALE)
	u.draw_arc(Vector2(800,450),12 if hit==0 else 19,0,TAU,32,Color("ff8459") if target!=null else a.SEA,1.5,true)
	u.box(45,760,436,92,a.INK)
	u.txt("护盾   %d / %d     ·     R  药剂   %d"%[health,capacity,vials],71,800,21,a.PALE)
	u.bar(71,820,380,9,health/capacity,a.SEA)
	u.box(515,780,1040,72,a.INK)
	u.txt("左键  星矢       右键  震荡波  "+("就绪" if pulse<=0 else "%.1f 秒"%pulse)+"       空格  闪避  "+("就绪" if dash<=0 else "%.1f 秒"%dash)+"       Esc  休整或撤离",1035,824,20,a.PALE,u.cn,1)
