extends RefCounted
var g
var errors=0
var tests=0

func ok(v,label):
	tests+=1
	if not v:errors+=1
	print("PASS " if v else "FAIL ",label)

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func walk(t,keys):
	g.simulate_buttons=keys
	for i in t:await g.get_tree().physics_frame
	g.simulate_buttons=[]

func run(game):
	g=game
	seed(8)
	g.reset_game("new")
	var s=g.swarm
	var f=g.fort
	await walk(12,[])
	ok(g.gate_hp.min()==900 and g.player.position.y>=4.79 and g.closest()==0,"on wall with intact gates")
	var inside=false
	for z in s.live:inside=inside or z.dist<82
	ok(not inside and not g.fighting,"no zombies in town during prep")
	press(KEY_Q)
	ok(f.items.size()==7 and g.scrap==75,"one-key construction / cost")
	press(KEY_Q)
	ok(g.scrap==75 and f.items.size()==7,"construction idempotent")
	press(KEY_B)
	press(KEY_4)
	g.pitch=-.39
	g.update_cam()
	f.buy()
	ok(f.items.size()==8 and g.scrap==57,"mine placement")
	press(KEY_X)
	ok(f.items.size()==7 and g.scrap==71,"salvage refund")
	press(KEY_B)
	for j in 4:
		press(KEY_F1+j)
		ok(g.closest()==j and -g.cam.global_basis.z.dot(g.DIR[j])>.89,"warp and camera %d"%j)
	press(KEY_M)
	ok(g.page=="map","map open")
	g.action("jump_5")
	ok(g.page=="" and g.player.position.z>-70,"street warp")
	await walk(60,[KEY_W,KEY_SHIFT])
	ok(g.player.position.z>-59,"street walk and sprint %s"%str(g.player.position))
	g.player.position=Vector3(3.36,.1,-66)
	g.yaw=0
	await walk(222,[KEY_W])
	ok(g.player.position.y>4.5 and g.player.position.z<-76,"walk up stairs %s"%str(g.player.position))
	await walk(220,[KEY_S])
	ok(g.player.position.y<.5,"walk down stairs %s"%str(g.player.position))
	g.player.position=g.crates[0].p+Vector3(1,0,0)
	press(KEY_E)
	ok(not g.crates[0].node.visible and g.scrap>90 and g.xp>=36,"supply and experience")
	g.points(140)
	g.action("skill_0")
	ok(g.skills[0]==1 and g.skill_pts==0,"level up and train")
	g.save()
	var old=g.scrap
	g.scrap=-1
	g.reset_game("load")
	ok(g.scrap==old and g.skills[0]==1 and f.items.size()==7 and not g.crates[0].node.visible,"save and load")
	for i in 4:
		g.player.position=g.districts.CENTERS[i]+Vector3(0,0,2)
		press(KEY_E)
	ok(g.districts.active.count(true)==4,"four city stations")
	var before=g.ammo[0]
	g.health=59
	g.districts.tick(16.0)
	ok(g.ammo[0]>before and g.health>60,"arsenal and first aid")
	g.save()
	g.reset_game("load")
	ok(g.districts.active.count(true)==4,"city upgrades persisted")
	g.warp(0)
	g.pitch=-.38
	g.update_cam()
	press(KEY_C)
	ok(g.districts.salvos.size()==7 and g.districts.cooldown==36,"artillery available")
	for i in 24:g.districts.tick(.1)
	ok(g.districts.salvos.size()==0,"all shells landed")
	press(KEY_Z)
	var held=g.grenade_pending.size()
	g.menu("pause")
	await walk(60,[])
	ok(held==1 and g.grenade_pending[0].t==0,"paused grenade timer")
	g.menu("")
	await walk(60,[])
	ok(g.grenade_pending.is_empty() and g.grenades>0,"grenade detonates after resume")
	g.reset_game("new")
	s.reset()
	g.warp(0)
	await walk(18,[])
	for i in 3:
		g.set_weapon(i)
		if i==0:g.warp(0)
		s.reset()
		s.spawn(0,0,6 if i==1 else 18,0)
		var z=s.live[0]
		z.lane=0
		s.locate(z)
		g.cam.look_at(z.pos+Vector3.UP*z.height*.87)
		g.arms.change=0
		g.shot_time=0
		g.shoot()
		ok(z.hp<=0 and g.mag[i]==g.CAP[i]-1,"aim and shoot weapon %d, hp=%s"%[i,z.hp])
	g.reload_gun()
	g.reload_time=.01
	await walk(2,[])
	ok(g.mag[2]==12 and g.ammo[2]==84,"reload")
	s.reset()
	g.warp(0)
	s.spawn(0,0,3.46,0)
	var near=s.live[0]
	near.lane=0
	s.locate(near)
	g.cam.look_at(near.pos+Vector3.UP*1.3)
	g.shot_time=0
	g.shoot()
	ok(near.hp<=0,"line of sight to foot of wall")
	g.reset_game("new")
	press(KEY_G)
	for j in 3000:
		s.step(1.0/60)
		var intrusion=false
		for z in s.live:
			if z.dist<79.5:intrusion=true
		if intrusion:
			ok(g.gate_hp[0]==0 and g.gates[0].visible==false,"breach only after destruction")
			break
	ok(g.gate_hp[0]==0,"unattended gate falls")
	for j in 4000:
		s.step(1.0/60)
		if g.core_hp<=0:break
	await walk(3,[])
	ok(g.core_hp<=0 and g.page=="lost","zombies reach HQ and end game")
	g.action("load")
	ok(not g.fighting and g.gate_hp.min()>0 and g.wave==1,"retry pre-wave checkpoint")
	g.fort.quick(0)
	g.start_wave()
	for j in 1500:
		g.fort.step(.05)
		s.step(.05)
		if not g.fighting:break
	print("AFK one line, remain=",s.live.size()," wave=",g.wave," gate=",g.gate_hp[0]," frags=",g.frags)
	ok(g.frags>0 and g.gate_hp[0]>0,"automatic defenses deal damage and delay")
	var regular_wave=g.wave
	g.save()
	g.reset_game("fun")
	g.spend(100000)
	g.wound(200)
	s.damage_gate(0,15000)
	ok(g.health==100 and g.gate_hp.min()==900 and g.scrap==245,"invulnerable, no cost")
	press(KEY_F8)
	ok(g.page=="cheat","cheat controls")
	g.action("toggle_4")
	press(KEY_F8)
	press(KEY_G)
	var at=s.live[0].pos
	s.step(.5)
	ok(s.live[0].pos==at,"freeze zombies")
	g.action("toggle_4")
	g.action("clear")
	await walk(4,[])
	ok(g.wave==2 and not g.fighting and g.rescued==16,"clear and growth")
	for i in 4:g.fort.quick(i)
	for w in range(2,7):
		g.start_wave()
		var leaked=0
		for j in 1700:
			g.fort.step(.05)
			s.step(.05)
			if not g.fighting:break
		ok(g.wave==w+1 and not g.fighting,"wave %d complete"%w)
	ok(g.page=="won","6-wave win")
	g.menu("")
	g.start_wave()
	ok(g.wave==7 and g.fighting,"endless")
	g.action("resume_new")
	ok(g.wave==regular_wave and not g.cheats.has(true),"standard save independent")
	g.action("resume_fun")
	ok(g.wave==7 and g.cheats[0],"sandbox save independent")
	await standard_campaign()
	await campaign_route()
	print("TESTS_COMPLETE ",tests," failures ",errors)
	g.get_tree().quit(1 if errors else 0)

# Standard survival without console modifications. Drive aiming and key actions, and let the
# normal health, ammo, spawn, progression and construction rules determine the outcome.
func standard_campaign():
	g.reset_game("new")
	seed(927)
	var s=g.swarm
	for wave in range(1,7):
		for i in s.plan(wave):
			g.warp(i)
			g.fort.quick(i)
			if g.gate_hp[i]<600:g.repair(i)
		for j in 3:
			while g.skill_pts>0 and g.skills[[2,0,3][j]]<5:g.train([2,0,3][j])
		g.start_wave()
		var before=g.frags
		for step in 2000:
			var enemy=null
			for z in s.live:
				if enemy==null or z.dist<enemy.dist:enemy=z
			if enemy and step%5==0:
				if g.closest()!=enemy.gate:g.warp(enemy.gate)
				g.cam.look_at(enemy.pos+Vector3.UP*enemy.height*.84)
				if g.reserve()<=0 and g.mag[g.weapon]<=0:g.set_weapon(g.weapon+1)
				g.shoot()
			g.move_player(.05)
			g.feedback_step(.05)
			g.fort.step(.05)
			g.districts.tick(.05)
			s.step(.05)
			if step%90==0:await g.get_tree().process_frame
			if g.core_hp<=0 or not g.fighting:break
		print("STANDARD ",wave," kills ",g.frags-before," remaining parts ",g.scrap," core ",g.core_hp," gates ",g.gate_hp)
		ok(not g.cheats.has(true) and g.wave==wave+1 and g.core_hp>0 and g.health>0,"standard wave %d"%wave)
		if g.core_hp<=0 or g.fighting:return
	ok(g.page=="won","standard campaign win")

func campaign_route():
	var c=g.camp
	var a=c.field
	var p=c.packs
	g.reset_game("story")
	ok(c.enabled and g.page=="war" and c.current().size()>0,"broadcast arrives at opening")
	g.action("war_vote_0")
	ok(c.d.pop==36 and c.d.journal.size()==1,"broadcast choice has consequences")
	g.action("war_community")
	await walk(9,[])
	ok(g.sanctuary.safe and g.swarm.live.all(func(z):return z.dist>82),"enclosed community peaceful at start")
	press(KEY_I)
	ok(g.page=="pack" and p.source=="store","community stash")
	var total=c.d.pack[0]+c.d.stash[0]
	g.action("war_take")
	ok(c.d.pack[0]==4 and total==c.d.pack[0]+c.d.stash[0],"physical item transfer")
	g.action("war_item_2")
	g.action("war_use")
	ok(p.timer>0,"water filter begins timed use")
	p.step(4.5)
	ok(c.d.pack[2]==1 and c.d.pack[3]==1 and c.d.pack[1]==3,"one filter and one raw water consumed")
	c.d.bleed=true
	g.health=50
	p.begin(4)
	p.step(3.5)
	ok(g.health>70 and not c.d.bleed and c.d.pack[4]==0,"bandage heals injury")
	g.action("war_assign_3")
	g.action("war_build_0")
	var initial=g.scrap
	c.upgrade(1)
	ok(c.d.gear[1]==1 and g.scrap==initial-45,"equipment costs real parts")
	c.rest()
	ok(c.d.day==2 and c.d.order==0 and c.d.work==2,"construction takes days")
	c.rest()
	ok(c.d.day==3 and c.d.levels[0]==1 and c.d.order==-1,"completed construction")
	g.save()
	g.reset_game("story_load")
	ok(c.d.day==3 and c.d.pack[1]==3 and c.d.gear[1]==1 and c.d.levels[0]==1,"campaign reload, gear, materials and calendar")
	g.action("war_pick_1")
	g.action("war_out")
	await walk(5,[])
	ok(a.active and g.player.position.x>620 and not g.sanctuary.safe and a.objectives.size()==2,"sortie reaches another playable district")
	press(KEY_M)
	ok(g.page=="fieldmap","local mission map")
	press(KEY_M)
	for o in a.objectives:
		g.player.position=o.p+Vector3.RIGHT*1.2
		press(KEY_E)
	ok(a.objectives.all(func(o):return o.done),"interact with both mission targets")
	for j in 400:a.evacuation(.1)
	ok(a.objectives.all(func(o):return o.squad.size()==3 and o.squad.all(func(u):return u.safe and u.body.position.distance_to(a.ENTRY+a.ORIGIN)<5)),"six survivors reach convoy via street network")
	if a.boxes:
		g.player.position=a.boxes[0]+Vector3.UP*.1
		press(KEY_E)
		ok(p.source=="field0" and p.other()[10]>=1,"search field container")
		press(KEY_ESCAPE)
	g.action("clear")
	g.player.position=a.ORIGIN+a.ENTRY
	press(KEY_E)
	await walk(3,[])
	ok(not a.active and c.d.front[1]==1 and c.d.day==4 and c.progress()==1,"extraction and lasting district control")
	c.rest()
	ok(c.d.day==4,"cannot skip an assault")
	g.action("war_community")
	await walk(5,[])
	ok(g.raid_countdown>98,"scheduled attack countdown")
	g.start_wave()
	ok(g.fighting and g.swarm.fronts==c.expect(),"defense follows pressure")
	g.action("clear")
	await walk(4,[])
	ok(c.d.victories==1 and c.d.day==5,"defense moves settlement forward")
	g.action("war_hold")
	await walk(3,[])
	ok(g.sanctuary.alert and g.swarm.live.any(func(z):return z.has("raid")),"climbers join coordinated siege")
	press(KEY_F6)
	await walk(3,[])
	ok(g.sanctuary.roof,"north watch post")
	var price=g.scrap
	press(KEY_E)
	ok(g.sanctuary.wire==3 and g.sanctuary.fence.visible and g.scrap==price-45,"place three-charge wire on north wall")
	var trapped=g.swarm.live.filter(func(z):return z.has("raid"))[1]
	trapped.age=14.75
	g.sanctuary.climber(trapped,.1)
	ok(g.sanctuary.wire==2 and not trapped in g.swarm.live,"climber caught on wire")
	var climber=g.swarm.live.filter(func(z):return z.has("raid"))[0]
	climber.age=15.5
	g.sanctuary.climber(climber,.1)
	ok(climber.pos.y>7,"climber crosses parapet")
	climber.age=20.0
	g.sanctuary.climber(climber,.1)
	ok(climber.pos.z>-74 and climber.pos.y<=.2,"uncaught climber penetrates")
	g.action("clear")
	await walk(6,[])
	ok(c.d.victories==2 and not g.sanctuary.alert,"community secured")
	g.action("war_out")
	g.health=0
	await walk(3,[])
	ok(c.d.injury>0 and not a.active and g.health>0,"casualty evacuation")
	g.action("war_community")
	g.player.position=Vector3(-40,.1,-7.9)
	await walk(3,[])
	press(KEY_E)
	await walk(96,[])
	ok(g.sanctuary.doors[1].node.position.y>3.5,"community blast door opens")
	g.yaw=0
	await walk(112,[KEY_S])
	ok(g.player.position.z>-4.5,"player can walk through raised door")
	g.sanctuary.home()
	await walk(340,[])
	ok(g.sanctuary.doors[1].node.position.y<.1,"blast door locks automatically")
	g.action("war_tab_0")
	c.d.front=[9,9,9,9]
	c.d.peaks=36
	c.d.food=900
	c.d.med=500
	c.d.task=-1
	for i in 14:
		c.broadcast()
		c.decide(0)
	ok(c.d.event==15 and c.d.journal.size()>=15,"entire radio chronicle")
	c.next_region()
	ok(c.d.region==1 and c.progress()==0 and c.d.levels[0]>0 and c.d.gear[1]>0,"second theater keeps city and upgrades")
	g.reset_game("story")
	g.action("war_community")
	await walk(3,[])
	press(KEY_F7)
	ok(g.hud_hidden,"immersive view")
	press(KEY_F7)
	for i in [2,3]:
		c.sortie(i)
		await walk(3,[])
		for o in a.objectives:
			g.player.position=o.p+Vector3.RIGHT*1.11
			press(KEY_E)
		ok(a.kind==i and a.objectives.size()==2 and a.objectives.all(func(o):return o.done),"field interact - objective %d"%i)
		g.action("clear")
		g.action("war_withdraw")
		ok(not a.active and c.d.front[i]==1,"end mission %d from map"%i)
	g.reset_game("story")
	c.sortie(0)
	await walk(3,[])
	var kills=g.frags
	var original=a.initial
	for j in 2300:
		var enemy=null
		var nearest=100.0
		for z in g.swarm.live:
			var pz=z.pos+Vector3.UP*z.height*.865
			var dir=pz-g.cam.global_position
			if dir.length()<nearest and not g.ray(g.cam.global_position,dir.normalized(),dir.length()):
				nearest=dir.length()
				enemy=pz
		if enemy!=null:
			g.cam.look_at(enemy)
			g.shoot()
		g.move_player(.05)
		g.feedback_step(.05)
		g.hurt=maxf(0,g.hurt-.05)
		a.step(.05)
		if g.health<=0 or a.complete():break
		if j%76==0:await g.get_tree().process_frame
	if not a.complete():
		for z in g.swarm.live:print("UNREACHED ",z.pos-a.ORIGIN,z.awake," ",a.cell(z.pos)," ",z.route.size())
	ok(not g.cheats.has(true) and g.frags-kills==original and a.complete() and g.health>0,"live-fire field clear with normal ammo and line of sight")
	if a.complete():
		press(KEY_E)
		ok(not a.active and c.d.front[0]==1,"return from normal clearance")
	g.action("home")
	g.action("restart")
	press(KEY_ESCAPE)
	ok(g.page=="home" and g.have_save(),"cancel new campaign safely")
	g.reset_game("new")
	ok(not c.enabled and not a.active and g.maxgate()==900,"clean mode change")
