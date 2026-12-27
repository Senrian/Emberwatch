extends Node3D
const DIR=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const N=["北门","东门","南门","西门"]
const GUNS=["突击步枪","泵动霰弹枪","精确步枪","MP5 冲锋枪","SCAR-L","M1911","VSS 微声步枪"]
const CAP=[32,8,12,30,30,8,20]
const RELOAD=[1.65,2.04,1.86,1.36,2.02,1.07,1.94]
const GAP=[.092,.69,.46,.066,.085,.227,.18]
const MAGS=[0,1,2,3,0,3,2]
const FIRE_MODES=["自动","泵动","栓动","自动","三连发","半自动","微声"]
var burst=0
var frontier
func reserve():return ammo[MAGS[weapon]]
const SAVE="user://defense_v1.sav"
var k
var city
var districts
var swarm
var camp
var sanctuary
var city_art
var raid_countdown=-1.0
var reload_shell=false
var fort
var arms
var hud
var gates=[]
var crates=[]
var audio={}
var fireballs=[]
var player:CharacterBody3D
var cam:Camera3D
var torch:SpotLight3D
var clock_s=0.0
var page="home"
var playing=false
var testing=false
var fighting=false
var building=false
var wave=1
var frags=0
var heads=0
var rescued=8
var level=1
var xp=0
var skill_pts=0
const TRAITS=["枪械精通","体能训练","自动工事","城防工业","远行耐力","行囊整理","荒野生存","防护训练","野战急救","护卫电池","雪地适应","材料回收"]
const EFFECTS=["伤害 +19%   换弹速度 +8%","生命 +25   冲刺速度提升","炮塔伤害 +6   射速 +13%","门耐久 +200   步枪补给 +30","冲刺体力消耗 −4%","背包负重上限 +1.5 kg","饥渴累积 −3%","受击伤害 −2.5%","绷带与医疗包疗效 +6%","无人机充电速度 +5%","失温累积速度 −5%","每次守住城门多得 6 零件"]
var skills=[0,0,0,0,0,0,0,0,0,0,0,0]
var cheats=[false,false,false,false,false]
var hud_hidden=false
var health=100.0
var core_hp=1200.0
var gate_hp=[900.0,900.0,900.0,900.0]
var scrap=245
var kits=3
var grenades=4
var weapon=0
var mag=CAP.duplicate()
var ammo=[300,80,85,114]
var reload_time=0.0
var shot_time=0.0
var throw_time=0.0
var hurt=0.0
var hit_timer=0.0
var critical=false
var kill_mark=false
var feedback=""
var msg_time=0.0
var banner=""
var banner_time=0.0
var run=0.0
var stride=0.0
var step_t=0.0
var pitch=0.0
var yaw=0.0
var rise=0.0
var stamina=100.0
var ads=false
var save_clock=0.0
var checkpoint_thread:Thread
var checkpoint_stamp=""
var screenshot_path="user://"
var mode=""
var sens=1.0
var volume=0.72
var fast=false
var display=preload("res://scripts/display_profile.gd").new()
var auto=false
var overview=0
var flash_t=0.0
var flames:ShaderMaterial
var smoke_tex
var red_fx
var reticle=0.0
var simulate_buttons=[]
var actual_save=SAVE
var manual_stamp=""
var auto_stamp=""
var restore_choice=""
var casual=false
var hit_popups=[]
var streak=0
var streak_time=0.0
var shake=0.0
var grenade_pending=[]
var last_shot=false
var air_loop
var loading=false
var in_background=false

# Keep gameplay at the chosen cap. An idle launcher or a paused game
# behind another window does not need to occupy the entire GPU.
func update_frame_limit():
	if testing or not is_node_ready():return
	var limit=display.fps_limit
	if in_background:limit=mini(limit,12)
	elif page in ["home","pause","help","restore","restart","won","lost"]:
		limit=mini(limit,45)
	Engine.max_fps=limit

func _ready():
	Engine.max_fps=display.fps_limit
	var args=OS.get_cmdline_user_args()
	for s in args:
		if s.begins_with("--verify="):mode=s.trim_prefix("--verify=")
		if s.begins_with("--output="):screenshot_path=s.trim_prefix("--output=").path_join("")
	if mode!="":
		testing=true
		actual_save="user://verification.sav"
		AudioServer.set_bus_mute(0,true)
	seed(42191)
	k=preload("res://scripts/kit.gd").new(self)
	setup_fx()
	setup_player()
	city=preload("res://scripts/city.gd").new(self,k)
	districts=preload("res://scripts/districts.gd").new(self)
	fort=preload("res://scripts/fort.gd").new(self)
	swarm=preload("res://scripts/swarm.gd").new(self)
	camp=preload("res://scripts/campaign.gd").new(self)
	sanctuary=preload("res://scripts/sanctuary.gd").new(self)
	city_art=preload("res://scripts/city29_art.gd").new(self)
	arms=preload("res://scripts/arms.gd").new()
	cam.add_child(arms)
	arms.setup(self)
	var layer=CanvasLayer.new()
	add_child(layer)
	hud=preload("res://scripts/hud.gd").new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.init(self)
	frontier=preload("res://scripts/frontier.gd").new(self)
	settings(false)
	get_viewport().size_changed.connect(display.apply.bind(self))
	swarm.patrol()
	menu("home")
	update_frame_limit.call_deferred()
	position_menu()
	randomize()
	if mode!="":verify()

func setup_player():
	player=CharacterBody3D.new()
	add_child(player)
	player.collision_layer=2
	player.collision_mask=1
	player.floor_snap_length=.45
	player.floor_max_angle=deg_to_rad(48)
	var cs=CollisionShape3D.new()
	var sh=CapsuleShape3D.new()
	sh.radius=.31
	sh.height=1.76
	cs.shape=sh
	cs.position.y=.88
	player.add_child(cs)
	cam=Camera3D.new()
	cam.near=.023
	cam.far=410
	cam.fov=70
	player.add_child(cam)
	cam.current=true
	torch=SpotLight3D.new()
	cam.add_child(torch)
	torch.light_color=Color("fff1d1")
	torch.light_energy=6.5
	torch.spot_range=43
	torch.spot_angle=29
	torch.spot_attenuation=1.8
	torch.visible=false

func setup_fx():
	for n in ["air","shot","pump","sniper","boom","step","hit","metal","break","pain","place","click","load","ping","rank","crit","alarm","roar","smg","carbine","pistol","quiet"]:
		audio[n]=load("res://assets/"+n+".wav")
	var loop=AudioStreamPlayer.new()
	air_loop=loop
	loop.stream=audio.air
	loop.stream.loop_end=int(loop.stream.get_length()*loop.stream.mix_rate)-1
	loop.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.volume_db=-14.5
	add_child(loop)
	loop.play()
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0,.36,.82,1])
	grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.64),Color(1,1,1,.12),Color(1,1,1,0)])
	smoke_tex=GradientTexture2D.new()
	smoke_tex.gradient=grad
	smoke_tex.fill=GradientTexture2D.FILL_RADIAL
	smoke_tex.fill_from=Vector2(.5,.5)
	smoke_tex.fill_to=Vector2(1,.5)

func particles(p,flame):
	var fx=GPUParticles3D.new()
	fx.position=p
	fx.amount=13 if flame else 20
	fx.lifetime=.75 if flame else 5.2
	fx.preprocess=2
	fx.visibility_aabb=AABB(Vector3(-6,-2,-6),Vector3(23,25,13))
	var pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(.49,.3,.57)
	pm.direction=Vector3.UP
	pm.spread=24
	pm.gravity=Vector3(.82,.64,0)
	pm.initial_velocity_min=1.86
	pm.initial_velocity_max=3
	pm.scale_min=.55
	pm.scale_max=1.25
	var ramp=GradientTexture1D.new()
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0,.2,.62,1])
	grad.colors=PackedColorArray([Color("fffbd7"),Color("ffb024"),Color("fc4114b1"),Color("d7200000")]) if flame else PackedColorArray([Color("281c1699"),Color("161619cc"),Color("342e2932"),Color("49494700")])
	ramp.gradient=grad
	pm.color_ramp=ramp
	var curve=CurveTexture.new()
	curve.curve=Curve.new()
	curve.curve.add_point(Vector2(0,1.0 if flame else .16))
	curve.curve.add_point(Vector2(1,.07 if flame else 1.0))
	pm.scale_curve=curve
	fx.process_material=pm
	var mesh=QuadMesh.new()
	mesh.size=Vector2(.97,2.05) if flame else Vector2(5.3,6.64)
	var m=StandardMaterial3D.new()
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if flame:m.albedo_color=Color(1.0,.74,.46,.83)
	m.vertex_color_use_as_albedo=true
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture=smoke_tex
	mesh.material=burn_material() if flame else m
	fx.draw_pass_1=mesh
	fx.cast_shadow=0
	add_child(fx)

func fire_at(p):
	particles(p,true)
	particles(p+Vector3.UP*.87,false)
	k.at(k.frame.origin,k.frame.basis.get_euler().y)
	var glow=OmniLight3D.new()
	glow.position=p+Vector3.UP
	glow.light_color=Color("ff7025")
	glow.omni_range=8
	glow.light_energy=3.0
	add_child(glow)
	fireballs.append(glow)

func sound(n,db=0.0,rate=1.0,pos=null):
	if testing:return
	var s
	if pos!=null:
		if pos.distance_squared_to(player.position)>56*56:return
		s=AudioStreamPlayer3D.new()
		s.unit_size=9
		s.max_distance=57
		s.position=pos
	else:s=AudioStreamPlayer.new()
	s.volume_db=db-4.0
	s.pitch_scale=rate
	s.stream=audio[n]
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()

func sparks(p,color,count):
	for i in count:
		var n=k.part(self,p,Vector3.ONE*randf_range(.044,.106),k.uniform(color,0,.86,.23),"ball")
		var tw=create_tween().set_parallel()
		tw.tween_property(n,"position",p+Vector3(randf_range(-.54,.54),randf_range(-.46,.52),randf_range(-.55,.55)),.245)
		tw.tween_property(n,"scale",Vector3.ONE*.001,.245)
		tw.chain().tween_callback(n.queue_free)

func tracer(a,b,c):
	var lenm=a.distance_to(b)
	if lenm<.05:return
	var n=k.part(self,(a+b)*.5,Vector3(.012,.012,lenm),k.uniform(c,0,.55,2.2))
	n.cast_shadow=0
	n.look_at(b,Vector3.UP if abs((b-a).normalized().y)<.999 else Vector3.RIGHT)
	create_tween().tween_interval(.052).finished.connect(n.queue_free)

func blast_plume(p):
	# Fire and dust expand at different speeds. Shards fall back through the plume.
	for layer in 3:
		var fx=GPUParticles3D.new()
		var smoke=layer==1
		var shards=layer==2
		fx.amount=[13,19,39][layer]
		fx.lifetime=[.55,2.56,1.23][layer]
		fx.position=p+Vector3.UP*.38
		fx.visibility_aabb=AABB(Vector3(-16,-4,-16),Vector3(32,24,32))
		fx.one_shot=true
		fx.explosiveness=.94
		fx.randomness=.25
		fx.cast_shadow=0
		var mat=ParticleProcessMaterial.new()
		mat.direction=Vector3.UP
		mat.spread=79.
		mat.initial_velocity_min=[2.,1.5,7.][layer]
		mat.initial_velocity_max=[8.,4.,18.][layer]
		mat.gravity=Vector3(.69,-18. if shards else (-.61 if smoke else 1.5),-.2)
		mat.damping_min=.41
		mat.damping_max=1.6
		mat.scale_min=.39
		mat.scale_max=1.37
		var scale_control=CurveTexture.new()
		scale_control.curve=Curve.new()
		scale_control.curve.add_point(Vector2(0.,1. if shards else .09))
		scale_control.curve.add_point(Vector2(.27,.91 if not smoke else .55))
		scale_control.curve.add_point(Vector2(1.,1. if smoke else .02))
		mat.scale_curve=scale_control
		var ramp=GradientTexture1D.new()
		ramp.gradient=Gradient.new()
		ramp.gradient.offsets=PackedFloat32Array([0,.18,.48,1])
		if smoke:ramp.gradient.colors=PackedColorArray([Color("664431c6"),Color("382d24d3"),Color("65574599"),Color("9d8f8600")])
		else:ramp.gradient.colors=PackedColorArray([Color.WHITE,Color("ffd785"),Color("e75f24c0"),Color("6b341500")])
		mat.color_ramp=ramp
		fx.process_material=mat
		var q=QuadMesh.new()
		q.size=[Vector2(3.21,4.24),Vector2(6.75,6.75),Vector2(.082,.26)][layer]
		var m=StandardMaterial3D.new()
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo=true
		m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture=smoke_tex
		q.material=burn_material() if layer==0 else m
		fx.draw_pass_1=q
		add_child(fx)
		fx.finished.connect(fx.queue_free)
		fx.restart()

func explode(p,r,power):
	if frontier and frontier.enabled:frontier.avians.startle(p)
	if camp:power*=1+.12*camp.gear(5)
	sound("boom",-1,.89,p)
	var fx=OmniLight3D.new()
	fx.position=p+Vector3.UP
	fx.light_color=Color("ff8f32")
	fx.light_energy=12
	fx.omni_range=16
	add_child(fx)
	var tw=create_tween()
	tw.tween_property(fx,"light_energy",0,.36)
	tw.tween_callback(fx.queue_free)
	sparks(p+Vector3.UP,"ff9c29",20)
	blast_plume(p)
	if frontier.enabled:frontier.splash(p,r,power)
	for z in swarm.live.duplicate():
		var d=z.pos.distance_to(p)
		if d<=r:swarm.hit(z,power*(1-.62*d/r),false,true)
	if player.position.distance_to(p)<23:
		rise=.036
		shake=.017

func supply(p,n):
	var node=Node3D.new()
	add_child(node)
	node.position=p
	k.model("ammo_box",Vector3(0,.08,0),PI/2,Vector3.ONE*4.78,0,node)
	k.part(node,Vector3(0,.96,0),Vector3(.43,.029,.12),k.uniform("7fffc8",0,.6,1.17))
	crates.append({"node":node,"type":n,"p":p})

func locate_loot():
	var best=null
	var dist=4.0
	for c in crates:
		if not c.node.visible:continue
		if c.p.distance_to(player.position)<dist:
			dist=c.p.distance_to(player.position)
			best=c
	return best

func nearby():
	if frontier.interact():return
	if camp.field.active:
		camp.field.interact()
		return
	if sanctuary.interact():return
	if districts.interact():return
	var c=locate_loot()
	if c:
		if camp.enabled:
			camp.packs.open("town"+str(crates.find(c)),"街区补给箱")
			return
		c.node.visible=false
		var n=c.type
		scrap+=50 if n==0 else 24
		ammo[0]+=72
		ammo[1]+=16
		ammo[2]+=18
		ammo[3]+=36
		grenades+=2 if n==2 else 1
		kits+=2 if n==1 else 1
		points(36)
		sound("ping")
		notice("搜获补给   +%d 零件    +142 弹药    +%d 医疗包    +%d 手雷"%[50 if n==0 else 24,2 if n==1 else 1,2 if n==2 else 1])
	elif player.position.length()<10.5:
		if core_hp<1200.0:
			if spend(35):
				core_hp=minf(1200,core_hp+420)
				sound("place")
				notice("指挥中心已加固")
		else:
			health=maxhp()
			notice("指挥中心   /   已恢复全部生命")
			sound("ping")
	elif player.position.dot(DIR[closest()])>66:
		repair(closest())
	else:notice("靠近绿色补给箱、城门或指挥中心再按 E")

func spend(n):
	if cheats[2]:return true
	if scrap<n:
		notice("缺少 %d 零件    进城搜补给或击杀感染者"%(n-scrap))
		sound("click",-4,.76)
		return false
	scrap-=n
	return true

func repair(i):
	if gate_hp[i]>=maxgate():
		notice(N[i]+"完整，无需修理")
		return
	if not spend(25):return
	gate_hp[i]=minf(gate_hp[i]+380+skills[2]*70,maxgate())
	update_gate(i)
	sound("place")
	notice(N[i]+"已修复    %d / %d"%[gate_hp[i],maxgate()])

func update_gate(i):
	gates[i].visible=gate_hp[i]>0
	gates[i].get_child(0).set_deferred("disabled",gate_hp[i]<=0)
	if city:city.beacons[i].light_color=Color("77ffdf" if gate_hp[i]>0 else "ff3321")

func maxgate():return 900.0+skills[3]*200+(camp.armor() if camp else 0)
func maxhp():return 100.0+skills[1]*25
func threshold():return 95+level*25

func points(n):
	xp+=n
	while xp>=threshold():
		xp-=threshold()
		level+=1
		skill_pts+=1
		sound("rank",-6)
		notice("晋升至  Lv.%02d     TAB 分配技能点"%level)

func skill_cap(i):return 5 if i<4 else 10
func skill_price(i):return 1 if skills[i]<4 or i<4 else (2 if skills[i]<7 else 3)

func train(i):
	if i<0 or i>=TRAITS.size():return
	var price=skill_price(i)
	if skills[i]>=skill_cap(i):
		notice(TRAITS[i]+"已精通")
		return
	if skill_pts<price:
		notice("本级需 %d 点，还差 %d 点"%[price,price-skill_pts])
		return
	skills[i]+=1
	skill_pts-=price
	if i==1:health+=25
	if i==3:
		for f in 4:
			if gate_hp[f]>0:gate_hp[f]+=200
	sound("rank",-5)
	save()
	notice(TRAITS[i]+"    /    提升至 %d 级"%skills[i])

func notice(s,t=2.3):
	feedback=s
	msg_time=t

func warning(s):
	banner=s
	banner_time=3.2

func closest():
	var best=0
	for i in range(1,4):
		if player.position.dot(DIR[i])>player.position.dot(DIR[best]):best=i
	return best

func front_names():
	var names=PackedStringArray()
	for i in swarm.fronts:names.append(N[i])
	return "  ·  ".join(names)

func start_wave():
	if fighting or camp.field.active:return
	save()
	fighting=true
	swarm.begin()
	if camp.enabled and (camp.d.victories%2==1 or camp.d.pressure.max()>70):sanctuary.launch_raid()
	sound("alarm",-7)
	hud_hidden=false
	if not sanctuary.alert:warning("第 %02d 波     /     "%wave+front_names()+"  接敌")
	if not sanctuary.alert:notice("击退城外尸群，保护指挥中心",3.2)

func rush():
	if camp.field.active:
		notice("请先从外勤区域撤回")
		return
	menu("")
	var f=closest()
	if not fighting:
		save()
		fighting=true
		swarm.reset()
		swarm.fronts=[f]
	elif f not in swarm.fronts:swarm.fronts.append(f)
	if swarm.left>300:
		notice("当前尸潮已达上限")
		return
	swarm.left+=120
	swarm.total+=120
	for j in mini(54,maxi(0,84-swarm.live.size())):
		var rank=2 if j%17==16 else (1 if j%6==5 else 0)
		swarm.spawn(f,rank,randf_range(15,46),randf()*TAU)
		swarm.left-=1
	swarm.wait=.15
	sound("alarm",-9)
	warning("加急警报   /   "+N[f]+"突现 120 名感染者")
	notice("C  呼叫火力支援     Z  投掷手雷",2.9)

func victory():
	scrap+=6*skills[11]
	fighting=false
	sanctuary.alert=false
	if camp.enabled:
		camp.defense_win()
		return
	var intact=gate_hp.min()>0
	var gain=8 if intact else 4
	rescued+=gain
	var parts=80+rescued*2
	scrap+=parts
	ammo[0]+=160+skills[3]*30
	ammo[1]+=28
	ammo[2]+=32
	ammo[3]+=96
	grenades+=2
	kits+=1
	health=maxhp()
	for i in 4:
		gate_hp[i]=minf(maxgate(),gate_hp[i]+220)
		update_gate(i)
	for c in crates:c.node.visible=true
	points(55)
	warning("第 %02d 波  守住了     /     接纳 %d 名幸存者"%[wave,gain])
	notice("工坊交付 +%d 零件    弹药、手雷及城内补给已补充"%parts,5)
	sound("rank")
	wave+=1
	swarm.patrol()
	save()
	if wave==7:menu("won")

func wound(n):
	if frontier.enabled and (frontier.indoor() or frontier.wayhouse.previewing):return
	if cheats[0] or hurt>.19:return
	if camp.enabled:
		n*=1-.06*camp.gear(2)
		if randf()<.19:camp.d.bleed=true
	health-=n*(1.-.025*skills[7])
	if frontier.enabled:frontier.academy.ward()
	hurt=.64
	sound("pain",0,.81)

func set_weapon(n):
	if camp.packs.timer>0:return
	if building:
		fort.select(n)
		return
	if n==weapon:return
	burst=0
	weapon=posmod(n,GUNS.size())
	reload_time=0.0
	arms.make(weapon)
	sound("load",-9,1.7)

func reload_gun():
	if camp.packs.timer>0:return
	if reload_time>0 or mag[weapon]>=CAP[weapon] or cheats[1]:return
	if ammo[MAGS[weapon]]<=0:
		notice("弹药用尽    切换武器或进城搜补给")
		return
	burst=0
	reload_shell=camp.enabled and weapon==1
	reload_time=(.59 if reload_shell else RELOAD[weapon])/(1+.08*skills[0]+.07*camp.gear(1))
	sound("load",-2,.86)

func ray(p,dir,length_m):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+dir*length_m,1))

func throw_grenade():
	if throw_time>0:return
	if grenades<=0 and not cheats[1]:
		notice("没有手雷了")
		return
	if camp.packs.timer>0:return
	if not cheats[1]:grenades-=1
	throw_time=1.5
	var from=cam.global_position
	var aim_dir=-cam.global_basis.z
	var hit=ray(from,aim_dir,44)
	var end=hit.get("position",from+aim_dir*40)
	end.y=maxf(.2,end.y)
	if not hit:end.y=.2
	if frontier.enabled:end.y=hit.position.y if hit else frontier.height(end.x,end.z)+.2
	var sphere=k.part(self,from,Vector3.ONE*.21,k.uniform("d5974b",.34,.6),"ball")
	grenade_pending.append({"node":sphere,"t":0.0,"a":from,"b":end})
	sound("click",-4,.8)

func shoot():
	if frontier.enabled and (frontier.indoor() or frontier.wayhouse.previewing):return
	if camp.packs.timer>0:return
	if reload_shell and weapon==1 and mag[1]>0:reload_time=0
	if shot_time>0 or reload_time>0 or arms.change>.19:return
	if mag[weapon]<=0 and not cheats[1]:
		reload_gun()
		shot_time=.31
		return
	if not cheats[1]:
		mag[weapon]-=1
		if camp.enabled:camp.d.wear[weapon]=maxf(0,camp.wear()-[.14,.37,.26,.11,.14,.19,.21][weapon])
	if frontier.enabled and weapon!=6:
		frontier.wildlife.noise(player.position)
		frontier.avians.startle(player.position)
	if camp.field.active and weapon!=6:camp.field.alarm=2.2
	if weapon==4:
		if burst<=0:burst=3
		burst-=1
	shot_time=(.28 if weapon==4 and burst==0 else GAP[weapon])*(.69 if cheats[1] else 1.0)
	arms.kick=1.0
	reticle+=.14
	sound(["shot","pump","sniper","smg","carbine","pistol","quiet"][weapon],-8 if weapon==6 else -3,randf_range(.94,1.04))
	var from=cam.global_position
	var precision=[.003,.056,.0012,.0085,.0028,.008,.0019][weapon]
	precision*=1.0+maxf(0,55-camp.wear())*.048
	if ads:precision*=.18 if weapon!=1 else .67
	if cheats[3]:precision=0 if weapon!=1 else .038
	for i in (10 if weapon==1 else 1):
		var dir=(-cam.global_basis.z+cam.global_basis.x*randf_range(-precision,precision)+cam.global_basis.y*randf_range(-precision,precision)).normalized()
		var reach=[176.,74.,490.,116.,234.,93.,315.][weapon]
		var point=ray(from,dir,reach).get("position",from+dir*reach)
		var depth=from.distance_to(point)
		var target
		var head=false
		for z in swarm.live:
			var h=z.height
			var pose=z.get("clutch")
			var center=pose.aim(.65) if pose else z.pos+Vector3.UP*h*.52
			var along=(center-from).dot(dir)
			if along<.06 or along>depth+.32:continue
			var dx=from+dir*along-center
			if dx.length_squared()>h*h*.51:continue
			for n in [0.87,0.63,0.4,0.18]:
				var body=pose.aim(n) if pose else z.pos+Vector3.UP*h*n
				var l=(body-from).dot(dir)
				var rad=h*(.148 if n>.8 else .206)
				if l<0 or l>depth+rad:continue
				if (from+dir*l).distance_squared_to(body)<rad*rad:
					target=z
					depth=l
					head=n>.8
					break
		var target_system=swarm
		if frontier.enabled:
			var impact=frontier.raycast(from,dir,depth)
			if impact:
				target=impact[0]
				depth=impact[1]
				head=impact[2]
				target_system=impact[3]
		if target:
			point=from+dir*depth
			target_system.hit(target,[43,26,147,32,56,75,92][weapon]*(2.62 if head else 1.0)*(1+.19*skills[0])*camp.bonus(),head)
		elif i==0:sparks(point,"efc285",4)
		if i<2 and weapon!=6 and not (ads and weapon==2):
			tracer(arms.tip.global_position,point,"ffce79")
	rise+=([.015,.05,.036,.01,.012,.036,.017][weapon])*(.48 if ads else 1.0)
	if mag[weapon]<=0 and ammo[MAGS[weapon]]>0 and not cheats[1]:reload_gun()

func settings(write):
	var cfg=ConfigFile.new()
	if not write and cfg.load("user://options.cfg")==OK:
		volume=cfg.get_value("input","volume",.72)
		sens=cfg.get_value("input","sensitivity",1.0)
		display.select(cfg.get_value("video","profile",2 if cfg.get_value("input","fast",false) else 0))
	if write and not testing:
		cfg.set_value("input","volume",volume)
		cfg.set_value("input","sensitivity",sens)
		cfg.set_value("video","profile",display.mode)
		cfg.set_value("input","fast",display.mode==display.Mode.FAST)
		cfg.save("user://options.cfg")
	AudioServer.set_bus_volume_db(0,linear_to_db(volume))
	display.apply(self)

func save_path(fun):
	if testing:return "user://verification_fun.sav" if fun else "user://verification.sav"
	return "user://sandbox_v1.sav" if fun else SAVE

func story_path():return "user://test_story.sav" if testing else "user://beian_story_v1.sav"

func slot_label():
	if actual_save==story_path():return "北岸纪事"
	if actual_save==frontier.slot():return "开放世界"
	return "爽局模式" if casual else "标准生存"

func slot_exists(path):
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

func have_save(slot=-1):
	return slot_exists(actual_save if slot<0 else save_path(slot==1))

func read_snapshot(path):
	finish_checkpoint()
	return checked_snapshot(path,crates.size())

static func checked_snapshot(path,crate_count):
	if not FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<12 or f.get_length()>16777216:return {}
	var payload=f.get_var(false)
	f.close()
	if not payload is Dictionary or payload.get("v")!=1:return {}
	for id in ["at","wave","frags","heads","rescued","level","xp","skill_pts","skills","cheats","health","core_hp","gate_hp","scrap","kits","grenades","mag","ammo","yaw","pitch","weapon","built","boxes"]:
		if not payload.has(id):return {}
	if not payload.at is Vector3 or not payload.at.is_finite() or not payload.weapon is int:return {}
	if payload.weapon<0 or payload.weapon>=GUNS.size():return {}
	for item in [["skills",4],["cheats",5],["gate_hp",4],["mag",3],["ammo",3],["boxes",crate_count],["built",0]]:
		var value=payload[item[0]]
		if not value is Array or value.size()<int(item[1]):return {}
	return payload

func file_stamp(path):
	for src in [path,path+".bak"]:
		var info=read_snapshot(src)
		if not info.is_empty():return info.get("saved_at","旧版存档") + ("   备份" if src!=path else "")
	return ""

func refresh_stamps():
	auto_stamp=file_stamp(actual_save)
	manual_stamp=file_stamp(actual_save+".manual")

func save_allowed():
	return playing and not fighting and not camp.field.active and not frontier.in_battle() and health>0 and core_hp>0

func snapshot_bytes():
	var built=[]
	for obj in fort.items.values():built.append([obj.key,obj.type,obj.hp])
	var boxes=[]
	for c in crates:boxes.append(c.node.visible)
	var data={"v":1,"wire":sanctuary.wire,"sites":districts.active,"built":built,"boxes":boxes,"at":player.position,"yaw":yaw,"pitch":pitch,"weapon":weapon}
	for key in ["wave","frags","heads","rescued","level","xp","skill_pts","skills","cheats","health","core_hp","gate_hp","scrap","kits","grenades","mag","ammo"]:
		data[key]=get(key)
	if camp.enabled:data["story"]=camp.d
	data["frontier"]=frontier.state()
	if frontier.enabled and frontier.academy.lore.vault.active:
		var vault=frontier.academy.lore.vault
		data.at=vault.origin
		data.yaw=vault.old_yaw
		data.pitch=vault.old_tilt
	data["saved_at"]=Time.get_datetime_string_from_system(false,true)
	checkpoint_stamp=data.saved_at
	return var_to_bytes(data)

# The worker only sees serialized bytes and scalar values. Never hand it
# a reference to the mutable inventory, live scene, or player node.
static func write_snapshot(target_path,bytes:PackedByteArray,crate_count)->String:
	var file=FileAccess.open(target_path+".tmp",FileAccess.WRITE)
	if not file:return "无法写入存档"
	# Preserve FileAccess.store_var's length-prefixed format for older saves.
	file.store_32(bytes.size())
	file.store_buffer(bytes)
	file.flush()
	file.close()
	if checked_snapshot(target_path+".tmp",crate_count).is_empty():
		return "存档校验失败，原文件已保留"
	if not checked_snapshot(target_path,crate_count).is_empty():
		if DirAccess.copy_absolute(target_path,target_path+".bak")!=OK:
			return "备份写入失败，原存档已保留"
	if DirAccess.rename_absolute(target_path+".tmp",target_path)!=OK:
		return "无法替换存档文件"
	return ""

func finish_checkpoint():
	if not checkpoint_thread:return
	var message=checkpoint_thread.wait_to_finish()
	checkpoint_thread=null
	if message=="":
		auto_stamp=checkpoint_stamp
	elif is_inside_tree():
		notice(message if message is String else "自动保存失败")

func periodic_checkpoint():
	if checkpoint_thread or not save_allowed():return
	var path=ProjectSettings.globalize_path(actual_save)
	var bytes=snapshot_bytes()
	save_clock=0.
	checkpoint_thread=Thread.new()
	if checkpoint_thread.start(write_snapshot.bind(path,bytes,crates.size()),Thread.PRIORITY_LOW)!=OK:
		checkpoint_thread=null
		var message=write_snapshot(path,bytes,crates.size())
		if message=="":auto_stamp=checkpoint_stamp
		else:notice(message)

func save(manual=false):
	finish_checkpoint()
	if not save_allowed():
		if manual:notice("守城、外勤或遗迹战斗中保留战前进度，结束后可手动保存")
		return false
	var target_path=ProjectSettings.globalize_path(actual_save+(".manual" if manual else ""))
	var message=write_snapshot(target_path,snapshot_bytes(),crates.size())
	if message!="":
		notice(message)
		return false
	if manual:
		manual_stamp=checkpoint_stamp
		notice("已手动保存    /    "+slot_label()+"    "+manual_stamp,3.2)
		sound("ping",-5)
	else:
		auto_stamp=checkpoint_stamp
		save_clock=0
	return true

func reset_game(kind):
	finish_checkpoint()
	var manual=kind=="manual"
	if manual:kind="load"
	var recovered=false
	var data={}
	if kind in ["range","range_load"]:
		actual_save=frontier.slot()
		casual=false
		if kind=="range_load":kind="load"
	elif kind in ["story","story_load"]:
		actual_save=story_path()
		casual=false
		if kind=="story_load":kind="load"
	elif kind!="load":
		casual=kind in ["fun","resume_fun"]
		actual_save=save_path(casual)
	if kind in ["resume_fun","resume_new"]:kind="load"
	if kind=="load":
		var src=actual_save+(".manual" if manual else "")
		data=read_snapshot(src)
		if data.is_empty():
			data=read_snapshot(src+".bak")
			recovered=not data.is_empty()
		if data.is_empty():
			notice("未找到可用的本地存档")
			if page=="journey":menu("home")
			return
		if not testing and not frontier.root and data.get("frontier",{}).get("enabled",false) and page!="journey":await preparing()
	frontier.clear()
	camp.field.end_scene()
	hud_hidden=false
	sanctuary.alert=false
	sanctuary.wire=data.get("wire",0)
	sanctuary.fence.visible=sanctuary.wire>0
	for gate in sanctuary.doors:
		gate.t=0
		gate.node.position.y=0
	camp.enabled=false
	raid_countdown=-1.0
	for a in fort.items.values():a.node.queue_free()
	fort.items.clear()
	swarm.reset()
	wave=1
	frags=0
	heads=0
	rescued=8
	level=1
	xp=0
	skill_pts=0
	skills=[0,0,0,0,0,0,0,0,0,0,0,0]
	core_hp=1200.0
	gate_hp=[900.0,900.0,900.0,900.0]
	health=100.0
	scrap=245
	kits=3
	grenades=4
	weapon=0
	burst=0
	mag=CAP.duplicate()
	ammo=[300,80,85,114]
	cheats=[false,false,false,false,false]
	if kind=="fun":cheats=[true,true,true,true,false]
	hit_popups.clear()
	streak=0
	streak_time=0.0
	for pending in grenade_pending:pending.node.queue_free()
	grenade_pending.clear()
	building=false
	fighting=false
	playing=true
	city.set_time(.92)
	reload_time=0
	hurt=0
	rise=0
	shot_time=0
	throw_time=0
	stamina=100
	torch.visible=false
	warp(0)
	for c in crates:c.node.visible=true
	if not data.is_empty():
		for key in ["wave","frags","heads","rescued","level","xp","skill_pts","skills","cheats","health","core_hp","gate_hp","scrap","kits","grenades","mag","ammo","yaw","pitch","weapon"]:
			set(key,data[key])
		# V2.5 kept four ranks. Existing values and unspent points carry over.
		while skills.size()<TRAITS.size():skills.append(0)
		for obj in data.built:fort.install(obj[0],obj[1],obj[2])
		for i in crates.size():crates[i].node.visible=data.boxes[i]
		player.position=data.at
	# Existing saves predate the four additional weapon slots.
	while mag.size()<CAP.size():mag.append(CAP[mag.size()])
	while ammo.size()<4:ammo.append(114)
	districts.reset(data.get("sites",[false,false,false,false]))
	for i in 4:update_gate(i)
	arms.make(weapon)
	swarm.patrol()
	update_cam()
	menu("")
	notice("Q  一键布防     ·     G  拉响警报     ·     M  查看全城",6.0)
	warning("北岸守备队    /    自由备战" if kind!="fun" else "爽局已开启   /   F8 自定义规则")
	if actual_save==story_path() and data.is_empty():sanctuary.home()
	camp.initialize(actual_save in [story_path(),frontier.slot()],data.get("story",{}))
	if camp.enabled:
		banner_time=0
		msg_time=0
		if data.is_empty():save()
	frontier.restore(data.get("frontier",{}))
	if manual or recovered:notice(("已从备份恢复" if recovered else "已读取手动存档")+"    /    "+data.get("saved_at","旧版存档"),4.)

func warp(i):
	if camp.field.active:return
	if i==4:
		player.position=Vector3(0,.21,7.8)
		yaw=0
		pitch=-.025
		notice("指挥中心    /    E 治疗或修复")
	elif i==5:
		player.position=Vector3(0,.17,-65.5)
		yaw=PI
		pitch=-.049
		notice("城内大道    /    绿色箱子可搜集")
	else:
		player.position=DIR[i]*82.23+Vector3.UP*4.82
		yaw=-i*PI/2
		pitch=-.276
		notice(N[i]+"岗楼    /    Q 快速布防    E 修复")
	player.velocity=Vector3.ZERO
	rise=0
	update_cam()

func menu(name):
	if name!="" and frontier and frontier.academy:frontier.academy.silence()
	if page=="skyride" and name!=page:frontier.academy.ride.stop()
	if page=="visit" and name!=page:frontier.east.visits.stop(name=="")
	if page=="cookfire" and name!=page:frontier.east.stands.cook.clear()
	if page=="upright" and name!=page:frontier.east.activities.civic.piano.stop()
	if page=="eastshop" and name!="eastshop" and frontier and frontier.east:frontier.east.activities.trade.reset()
	if page=="supper" and name!="supper" and frontier and frontier.hamlets:frontier.hamlets.supper.stop()
	if frontier and frontier.enabled and frontier.road:
		if page=="neighbor" and name!="neighbor":frontier.road.finish(false)
		if name!="":frontier.road.cancel_work()
	if name!="" and frontier and frontier.enabled and frontier.wayhouse:
		frontier.wayhouse.cancel()
	if frontier and frontier.enabled and frontier.photo and frontier.photo.active and name not in ["","album"]:
		frontier.photo.stop()
	page=name
	update_frame_limit()
	if frontier and frontier.enabled and frontier.flight and frontier.boat:
		frontier.flight.set_paused(name!="")
		frontier.boat.set_paused(name!="")
		if frontier.bike:frontier.bike.set_paused(name!="")
		if frontier.southtown:frontier.southtown.set_paused(name!="")
		if frontier.east and frontier.east.traffic:frontier.east.traffic.set_paused(name!="")
		if frontier.east and frontier.east.passage:frontier.east.passage.pause(name!="")
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if page not in ["","delve"] or testing else Input.MOUSE_MODE_CAPTURED
	if hud:
		hud.active.clear()
		hud.queue_redraw()
	if name=="pause":refresh_stamps()
	if name=="map":overview=closest()
	if name=="home":
		camp.field.end_scene()
		camp.enabled=false
		sanctuary.alert=false
		playing=false
		arms.visible=false
		torch.visible=false
	if name!="":
		ads=false
		if frontier and frontier.enabled and frontier.rescue:
			frontier.rescue.squeeze=false
			if frontier.hamlets and frontier.hamlets.busy:frontier.hamlets.release()
			frontier.threat.searching=null
	last_shot=false

func position_menu():
	city.set_time(.36)
	swarm.reset()
	for j in 18:
		swarm.spawn(0,2 if j==0 else (1 if j==1 else 0),10,0.0)
		var z=swarm.live.back()
		z.dist=[92.17,93.15,94.73][j] if j<3 else 96+randf()*15
		z.lane=[3.4,1.24,5.48][j] if j<3 else randf_range(-6,8)
		z.path=z.lane
		swarm.locate(z)
		z.node.rotation.y=-.21 if j==0 else .08
		if z.anim:
			z.anim.play("Zombie Idle")
			z.anim.advance(randf()*3)
			z.anim.speed_scale=.74
	player.position=Vector3(2.1,0,-89)
	cam.position=Vector3(0,1.27,0)
	cam.look_at(Vector3(2,3.3,-108))
	cam.fov=58

func preparing():
	if testing or frontier.root or loading:return
	loading=true
	msg_time=0
	menu("journey")
	await frontier.present()
	loading=false

func action(s):
	if loading:return
	if page=="seal":
		frontier.academy.lore.vault.action(s)
		return
	if page=="familiar":
		frontier.academy.lore.action(s)
		return
	if page=="lesson":
		frontier.academy.action(s)
		return
	if page=="upright":
		frontier.east.activities.civic.piano.action(s)
		return
	if page=="letters":
		if s=="letters_exit":menu("")
		else:frontier.east.activities.civic.read_letter(-1 if s=="letters_before" else 1)
		return
	if page=="cookfire":
		frontier.east.stands.cook.action(s)
		return
	if page=="stone":
		frontier.east.board.action(s)
		return
	if page=="jingui":
		frontier.east.watch.action(s)
		return
	if page=="visit":
		frontier.east.visits.action(s)
		return
	if page=="checkpoint":
		frontier.east.guard.action(s)
		return
	if s.begins_with("east_") and page=="eastshop":
		frontier.east.activities.trade.action(s)
		return
	if s.begins_with("supper_"):
		if frontier.enabled:frontier.hamlets.supper.action(s)
		return
	if s.begins_with("neighbor_"):
		if frontier.enabled:frontier.road.action(s)
		return
	if s.begins_with("ledger_"):
		if frontier.enabled:frontier.relay.ledger.choose(int(s[-1]))
		return
	if s.begins_with("inn_"):
		if frontier.enabled:frontier.stays.action(s)
		return
	if s.begins_with("well_"):
		if frontier.enabled:frontier.hollow.action(s)
		return
	if s.begins_with("film_"):
		if frontier.enabled:frontier.photo.action(s)
		return
	if s.begins_with("expand_"):
		if frontier.enabled and frontier.hearth.protected(player.position):
			if s=="expand_plans":frontier.hearth.trades.plans()
			else:frontier.hearth.trades.construct(int(s[-1]))
		return
	if s.begins_with("post_"):
		frontier.outpost.action(s)
		return
	if not testing and not frontier.root and s in ["wild_start","wild_plane","wild_wall","wild_warp","wild_gate","wild_cabin","wild_river","wild_south","wild_west","wild_islands","wild_highroad","wild_east","wild_lake","wild_port","wild_academy","wild_sun"]:
		await preparing()
		if s=="wild_gate":
			menu("")
			nearby()
			return
	if s.begins_with("wild_"):
		frontier.action(s)
		return
	if frontier.enabled and frontier.override_action(s):return
	if s.begins_with("war_"):
		camp.action(s)
		return
	sound("click",-5)
	match s:
		"new","fun","load","resume_fun","resume_new","story","story_load":reset_game(s)
		"exit":
			save()
			get_tree().quit()
		"save_now":save(true)
		"load_manual","load_auto":
			restore_choice="manual" if s=="load_manual" else "load"
			if (manual_stamp if restore_choice=="manual" else auto_stamp)=="":
				notice("该档位还没有记录")
			else:menu("restore")
		"load_ok":reset_game(restore_choice)
		"restart":menu("restart")
		"cancel_restart":menu("home")
		"resume":menu("")
		"shelter":
			sanctuary.home()
			menu("")
		"home":
			save()
			frontier.clear()
			swarm.reset()
			swarm.patrol()
			menu("home")
			position_menu()
		"map":menu("fieldmap" if camp.field.active else "map")
		"pause","skills","cheat":menu(s)
		"help":
			hud.route_guide=page=="home" or (frontier.enabled and frontier.east.here())
			hud.trail_guide=frontier.enabled and not hud.route_guide
			menu(s)
		"help_change":
			if hud.route_guide:
				hud.route_guide=false
				hud.trail_guide=true
			elif hud.trail_guide:hud.trail_guide=false
			else:hud.route_guide=true
		"back":menu("pause" if playing else "home")
		"next":
			menu("")
			start_wave()
		"fixall":
			for i in 4:
				gate_hp[i]=maxgate()
				update_gate(i)
			core_hp=1200
			health=maxhp()
			notice("全城修复完成")
		"rich":
			scrap+=2000
			grenades+=30
			kits+=30
			skill_pts+=8
			notice("已获得 2000 零件、30 手雷、30 医疗包与 8 技能点")
		"rush":rush()
		"clear":
			menu("")
			swarm.left=0
			swarm.arrivals.clear()
			for z in swarm.live.duplicate():swarm.hit(z,99999,true,true)
		"speed":
			display.select((display.mode+1)%display.LABELS.size())
			settings(true)
		"full":fullscreen()
		"sound":
			volume=0.0 if volume>.91 else minf(1,volume+.2)
			settings(true)
		"sen":
			sens=.55 if sens>1.82 else sens+.2
			settings(true)
		_:
			if s.begins_with("skill_"):train(int(s.trim_prefix("skill_")))
			if s.begins_with("toggle_"):
				var i=int(s[-1])
				cheats[i]=not cheats[i]
				if i==1 and cheats[i]:
					mag=CAP.duplicate()
					reload_time=0
			if s.begins_with("jump_"):
				warp(int(s[-1]))
				menu("")
			if s.begins_with("line_"):fort.quick(int(s[-1]))
			if s.begins_with("fix_"):repair(int(s[-1]))

func fullscreen():
	var w=get_window()
	w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _input(e):
	if not hud or loading:return
	if page=="delve":
		frontier.academy.lore.vault.input(e)
		return
	if page=="visit" and (e is InputEventMouseMotion or e is InputEventMouseButton):
		if frontier.east.visits.pointer(e):return
	if page=="atlas" and frontier and frontier.enabled and (e is InputEventMouseMotion or e is InputEventMouseButton):
		if frontier.east.atlas.world.pointer(e):return
	if page=="" and frontier and frontier.enabled and frontier.east.activities.civic.sports.active:
		if e is InputEventMouseButton:return
		if e is InputEventKey and e.pressed and not e.echo and frontier.east.activities.civic.sports.event(e.keycode):return
	if frontier and frontier.enabled and frontier.photo and frontier.photo.active:
		var camera=frontier.photo
		if page=="" and e is InputEventMouseMotion:
			if not testing and not camera.composing:camera.pan(e.relative)
			return
		if e is InputEventMouseButton and e.pressed and camera.button(e.button_index):return
		if e is InputEventKey and e.pressed and not e.echo and camera.key(e.keycode):return
	if e is InputEventMouseMotion and page=="" and not testing:
		var rel=e.relative
		if frontier.enabled and (frontier.hamlets.busy or frontier.motion(rel)):return
		if frontier.binoculars:rel*=.18
		var factor=.00205*sens*(.35 if ads and weapon==2 else (.65 if ads else 1.0))
		yaw=wrapf(yaw-rel.x*factor,-PI,PI)
		pitch=clampf(pitch-rel.y*factor,-1.49,1.46)
		arms.sway=(arms.sway+rel*.00013).limit_length(.034)
		update_cam()
	if e is InputEventMouseButton and e.pressed:
		if page!="":
			if page=="dial" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				frontier.hollow.tune(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
				return
			if e.button_index==MOUSE_BUTTON_LEFT:
				var act=hud.button_at(e.position)
				if act!="":action(act)
			return
		if frontier.enabled and (frontier.riding() or not frontier.east.activities.sit.is_empty() or frontier.wayhouse.previewing or frontier.isles.panel>=0 or frontier.hamlets.busy or frontier.hamlets.leisure.active()):return
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			set_weapon((fort.slot if building else weapon)+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
		if building:
			if e.button_index==MOUSE_BUTTON_LEFT:fort.buy()
			if e.button_index==MOUSE_BUTTON_RIGHT:building=false
	if not e is InputEventKey or not e.pressed or e.echo:return
	var key=e.keycode
	if key==KEY_F12 and page in ["","pause","war","atlas","map","watch"]:
		save(true)
		return
	if key==KEY_F11:
		fullscreen()
		return
	if page=="ledger" and frontier.enabled:
		frontier.relay.ledger.key(key)
		return
	if page=="lodging" and frontier.enabled:
		frontier.stays.key(key)
		return
	if page=="seal":
		frontier.academy.lore.vault.key(key)
		return
	if page=="familiar":
		frontier.academy.lore.key(key)
		return
	if page=="skyride":
		frontier.academy.ride.key(key)
		return
	if page=="lesson":
		frontier.academy.key(key)
		return
	if page=="upright":
		frontier.east.activities.civic.piano.key(key)
		return
	if page=="letters":
		frontier.east.activities.civic.letters_key(key)
		return
	if page=="cookfire":
		frontier.east.stands.cook.key(key)
		return
	if page=="stone":
		frontier.east.board.key(key)
		return
	if page=="jingui":
		frontier.east.watch.key(key)
		return
	if page=="visit":
		frontier.east.visits.key(key)
		return
	if page=="checkpoint":
		frontier.east.guard.key(key)
		return
	if page=="eastshop" and frontier.enabled:
		frontier.east.activities.trade.key(key)
		return
	if page=="supper" and frontier.enabled:
		frontier.hamlets.supper.key(key)
		return
	if page=="neighbor" and frontier.enabled:
		frontier.road.key(key)
		return
	if page=="dial" and frontier.enabled:
		frontier.hollow.key(key)
		return
	if page=="atlas" and frontier.enabled and frontier.east.atlas.world.folio.active:
		frontier.east.atlas.world.folio.key(key)
		return
	if page=="atlas" and frontier.enabled and frontier.hamlets.book.active:
		frontier.hamlets.book.key(key)
		return
	if page=="" and frontier.enabled and frontier.hamlets.leisure.active():
		frontier.hamlets.leisure.key(key)
		return
	if page=="" and frontier.enabled and frontier.hamlets.busy:
		frontier.hamlets.key(key)
		return
	if key==KEY_ESCAPE:
		if frontier.enabled and frontier.wayhouse.previewing:
			frontier.wayhouse.cancel()
			return
		if page=="home":return
		if page=="restore":menu("pause")
		elif page=="restart":menu("home")
		elif page=="lost":action("home")
		elif page=="help":action("back")
		elif page!="":menu("")
		elif building:building=false
		else:menu("pause")
		return
	if page=="home":
		if key in [KEY_SLASH,KEY_QUESTION]:action("help")
		if key==KEY_O:action("wild_cabin")
		if key==KEY_D:action("wild_islands")
		if key==KEY_N:action("wild_highroad")
		if key==KEY_E:action("wild_east")
		if key==KEY_L:action("wild_lake")
		if key==KEY_P:action("wild_port")
		if key==KEY_Y:action("wild_academy")
		if key==KEY_U:action("wild_sun")
		if key==KEY_W:action("wild_west")
		if key==KEY_S:action("wild_south")
		if key==KEY_R:action("wild_river")
		if key==KEY_F9:action("wild_start")
		if key==KEY_ENTER:action("story_load" if slot_exists(story_path()) else "story")
		if key==KEY_F8:action("fun")
		return
	if page=="help" and key==KEY_TAB:action("help_change")
	if page in ["lost","won","help","restart","restore"]:return
	if key==KEY_O and page in ["","war","pause","map","atlas","watch","carpentry"] and not camp.field.active:
		menu("" if page=="watch" else "watch")
		return
	if page=="" and key==KEY_F7:
		hud_hidden=not hud_hidden
		return
	if frontier.key(key):return
	if camp.enabled and key==KEY_T and not camp.field.active and not fighting:
		if page=="war":menu("")
		else:camp.open(0)
		return
	if camp.enabled and key==KEY_I:
		if page=="pack":menu("")
		else:camp.action("war_inventory")
		return
	if page in ["war","map"] and key in [KEY_F5,KEY_F6,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_G]:menu("")
	if key in [KEY_M,KEY_TAB,KEY_F8]:
		var target={KEY_M:("fieldmap" if camp.field.active else "map"),KEY_TAB:"skills",KEY_F8:"cheat"}[key]
		menu("" if page==target else target)
		return
	if page!="":return
	if camp.field.active and key in [KEY_B,KEY_Q,KEY_G,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6]:
		notice("外勤中    M 查看战区和撤回")
		return
	if key==KEY_F5:sanctuary.home()
	if key==KEY_F6:sanctuary.tower()
	if key>=KEY_F1 and key<=KEY_F4:warp(key-KEY_F1)
	if key>=KEY_1 and key<=(KEY_4 if building else KEY_7):set_weapon(key-KEY_1)
	match key:
		KEY_G:start_wave()
		KEY_B:
			building=not building
			if building and (player.position.y<4 or player.position.distance_to(DIR[closest()]*80)>12 or -cam.global_basis.z.dot(DIR[closest()])<.2):
				warp(closest())
				pitch=-.55
			sound("click")
		KEY_Q:fort.quick(closest())
		KEY_X:
			if building:fort.remove(fort.focus,true)
		KEY_E:
			if not testing and not frontier.root and frontier.at_gate() and gate_hp[closest()]>=maxgate():action("wild_gate")
			else:nearby()
		KEY_R:reload_gun()
		KEY_F:torch.visible=not torch.visible
		KEY_Z:throw_grenade()
		KEY_C:districts.fire()
		KEY_H:
			if camp.enabled:
				camp.packs.begin(-1)
				return
			if health<maxhp() and (kits>0 or cheats[1]):
				health=minf(maxhp(),health+65)
				if not cheats[1]:kits-=1
				sound("ping")
			else:notice("生命已满或医疗包不足")
		KEY_SPACE:
			if player.is_on_floor():player.velocity.y=5.66

func down(key):
	return key in simulate_buttons if testing else Input.is_physical_key_pressed(key)

func update_cam():
	if frontier and frontier.enabled and frontier.east and frontier.east.activities and not frontier.east.activities.sit.is_empty():
		frontier.east.activities.pose()
		return
	if frontier and frontier.enabled and frontier.hamlets and frontier.hamlets.hands.active():
		frontier.hamlets.hands.pose()
		return
	if frontier and frontier.enabled and frontier.hamlets and frontier.hamlets.leisure.active():
		frontier.hamlets.leisure.pose()
		return
	if frontier and frontier.enabled and frontier.hearth and frontier.hearth.tea and frontier.hearth.tea.seated:
		frontier.hearth.tea.pose()
		return
	cam.position=Vector3(0,1.65+cos(stride*2)*.029*run,0)
	cam.rotation=Vector3(clampf(pitch+rise,-1.5,1.5),yaw,.003*sin(stride)*run)
	if shake>0:cam.rotation+=Vector3(randf_range(-shake,shake),randf_range(-shake,shake),0)

func peaceful():
	return sanctuary.safe and not fighting and not camp.field.active and not ads and not building and reload_time<=0 and shot_time<=0 and hurt<=0

func move_player(d):
	var move=Vector3(float(down(KEY_D))-float(down(KEY_A)),0,float(down(KEY_S))-float(down(KEY_W))).normalized().rotated(Vector3.UP,yaw)
	var photographing=frontier.enabled and frontier.photo.active
	var drafting=frontier.enabled and frontier.wayhouse.previewing
	var signalling=frontier.enabled and (frontier.academy.here(player.position) or frontier.isles.panel>=0 or frontier.hamlets.busy or frontier.east.activities.civic.sports.active)
	ads=not signalling and not photographing and not drafting and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not building and reload_time<=0 and not testing
	var sneaking=frontier.enabled and down(KEY_CTRL) and not drafting
	var sprint=not sneaking and not photographing and down(KEY_SHIFT) and not ads and move.length()>.1 and stamina>1
	var speed=(8.9+skills[1]*.34 if sprint else (3.48 if ads else 5.56))
	if camp.enabled:
		if camp.packs.weight()>camp.packs.limit():speed*=.62
		if camp.d.injury>0:speed*=.89
		if minf(camp.d.hunger,camp.d.thirst)<20:speed*=.72
		if camp.packs.timer>0:speed*=.43
	if sneaking:speed*=.48
	if photographing:speed*=.41
	if frontier.enabled and frontier.rivers.depth>.04:
		speed*=lerpf(1.,.49,smoothstep(.04,1.07,frontier.rivers.depth))
	var drain=6.5 if frontier.enabled and frontier.hearth.trades.wax>0. else 13.
	stamina=clampf(stamina+d*(-drain*(1.-.04*skills[4]) if sprint else 16.0),0,100)
	player.velocity.x=move_toward(player.velocity.x,move.x*speed,d*55)
	player.velocity.z=move_toward(player.velocity.z,move.z*speed,d*55)
	player.velocity.y=maxf(-27,player.velocity.y-d*19)
	player.move_and_slide()
	if camp.field.active:
		player.position.x=clampf(player.position.x,camp.field.ORIGIN.x-54,camp.field.ORIGIN.x+54)
		player.position.z=clampf(player.position.z,-54,54)
	elif frontier.enabled:frontier.constrain()
	else:
		player.position.x=clampf(player.position.x,-82.36,82.36)
		player.position.z=clampf(player.position.z,-82.36,82.36)
	run=move_toward(run,move.length() if player.is_on_floor() else 0.0,6*d)
	stride+=d*speed*run*1.56
	step_t-=d
	if run>.75 and step_t<=0:
		step_t=.67 if sneaking else (.29 if sprint else .42)
		if not frontier.enabled or not (frontier.rivers.footstep() or frontier.hearth.footstep()):sound("step",-21 if sneaking else -12,randf_range(.84,1.16))
	rise=move_toward(rise,0,d*.26)
	if photographing or drafting or signalling:
		arms.visible=false
		update_cam()
		shot_time-=d
		throw_time-=d
		return
	cam.fov=lerpf(cam.fov,([48.0,58.0,23.0,48.,43.,52.,31.][weapon] if ads else (76.0 if sprint else 69.0)),minf(1,d*15))
	update_cam()
	arms.step(d,run,ads,sprint)
	if reload_time>0:
		reload_time-=d
		if reload_time<=0:
			var n=mini(CAP[weapon]-mag[weapon],ammo[MAGS[weapon]])
			if reload_shell:n=mini(n,1)
			mag[weapon]+=n
			ammo[MAGS[weapon]]-=n
			if reload_shell and mag[weapon]<CAP[weapon] and ammo[MAGS[weapon]]>0:reload_gun()
	shot_time-=d
	throw_time-=d
	if frontier.binoculars:
		arms.visible=false
		cam.fov=13.0
		return
	if burst>0 and not building and weapon==4 and reload_time<=0:shoot()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not building and not testing:
		if last_shot:
			shoot()
			if weapon in [5,6]:last_shot=false
	else:last_shot=true

func _physics_process(d):
	if page=="delve":
		frontier.academy.lore.vault.step(d)
		return
	if page!="":return
	clock_s+=d
	feedback_step(d)
	save_clock+=d
	if save_clock>=24 and not fighting:
		if testing:save()
		else:periodic_checkpoint()
	hurt=maxf(0,hurt-d)
	hit_timer-=d
	reticle=maxf(0,reticle-d*1.45)
	banner_time-=d
	if frontier.enabled:
		frontier.step(d)
		return
	move_player(d)
	fort.preview()
	if cheats[0]:health=maxhp()
	districts.tick(d)
	if camp.enabled:camp.packs.step(d)
	if camp.field.active:
		sanctuary.safe=false
		sanctuary.near=""
		camp.field.step(d)
		if health<=0:camp.field.finish(false,true)
		return
	sanctuary.step(d)
	city_art.step(d)
	frontier.outpost.city_step(d)
	fort.step(d)
	swarm.step(d)
	if camp.enabled and not fighting and camp.d.day>=camp.d.next:
		if raid_countdown<0:
			raid_countdown=100.0
			warning("斥候发现大批感染者    100 秒后冲击外城")
		raid_countdown-=d
		if raid_countdown<=0:start_wave()
	else:raid_countdown=-1
	if health<=0 or core_hp<=0:
		sound("alarm",-6,.75)
		menu("lost")

func _process(d):
	if not hud:return
	if checkpoint_thread and not checkpoint_thread.is_alive():finish_checkpoint()
	frontier.score.step(d)
	if not testing and page=="" and display.sample(d):display.apply(self)
	msg_time-=d
	if page=="cookfire":frontier.east.stands.cook.step(d)
	if page=="visit":frontier.east.visits.step(d)
	if page=="stone":frontier.east.board.step(d)
	if page=="skyride":frontier.academy.ride.step(d)
	if page=="lesson":frontier.academy.tick(d)
	if page=="upright":frontier.east.activities.civic.piano.step(d)
	if page=="supper" and frontier.enabled:frontier.hamlets.supper.scene_step(d)
	if page=="neighbor" and frontier.enabled:frontier.road.scene_step(d)
	if page=="home":
		cam.look_at(Vector3(1.05+sin(Time.get_ticks_msec()*.00022)*.45,1.75,-109))
	elif not frontier.enabled:
		var target=([.96,.68,.32,.15,.55,.22][(wave-1)%6] if fighting else .92)
		if camp.enabled and not fighting:target=[.74,.98,.84,.53,.31,.64][(camp.d.day-1)%6]
		city.set_time(move_toward(city.day,target,d*.072))
	for f in fireballs:f.light_energy=randf_range(2.34,4.44)
	city.wind.position=player.position
	fort.ghost.visible=building and page==""
	hud.queue_redraw()

func _exit_tree():
	finish_checkpoint()
	preload("res://scripts/stream_jobs.gd").finish()
	if is_instance_valid(air_loop):air_loop.stop()
	if frontier:
		if frontier.east and frontier.east.atlas and frontier.east.atlas.world:frontier.east.atlas.world.free_task()
		for channel in frontier.music:
			if is_instance_valid(channel):channel.stop()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and playing:save()
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_OUT] and not testing:
		in_background=what==NOTIFICATION_APPLICATION_FOCUS_OUT
		if in_background and page=="" and is_node_ready():menu("pause")
		update_frame_limit()


func verify():
	await get_tree().create_timer(.4).timeout
	if mode in ["sun","sunshots","journeys","paved"]:
		await preload("res://scripts/sun_check.gd").new().run(self)
		return
	if mode in ["academy","academyshots","lore","loreshots"]:
		await preload("res://scripts/academy_check.gd").new().run(self)
		return
	if mode in ["filmshots","ftests"]:
		await preload("res://scripts/camera_check.gd").new().run(self)
		return
	if mode in ["islands","islandshots"]:
		await preload("res://scripts/island_check.gd").new().run(self)
		return
	if mode=="estuary":
		await preload("res://scripts/east29_check.gd").new().run(self)
		return
	if mode=="villages":
		await preload("res://scripts/hamlet_check.gd").new().run(self)
		return
	if mode=="dispatch":
		await preload("res://scripts/recovery_check.gd").new().run(self)
		return
	if mode=="trtests":
		await preload("res://scripts/south_check.gd").new().run(self)
		return
	if mode=="ltests":
		await preload("res://scripts/guest_check.gd").new().run(self)
		return
	if mode=="stests":
		await preload("res://scripts/relay_check.gd").new().run(self)
		return
	if mode=="btests":
		await preload("res://scripts/bike_check.gd").new().run(self)
		return
	if mode=="atests":
		await preload("res://scripts/airfield_check.gd").new().run(self)
		return
	if mode=="ntests":
		await preload("res://scripts/neighborhood_check.gd").new().run(self)
		return
	if mode=="htests":
		await preload("res://scripts/shelter_check.gd").new().run(self)
		return
	if mode=="rtests":
		await preload("res://scripts/river_check.gd").new().run(self)
		return
	if mode in ["trades","ttests"]:
		await preload("res://scripts/trade_check.gd").new().run(self)
		return
	if mode in ["cedar","ctests"]:
		await preload("res://scripts/cedar_check.gd").new().run(self)
		return
	if mode in ["north","wtests","guns","weather"]:
		await preload("res://scripts/north_check.gd").new().run(self)
		return
	if mode=="tests":
		await preload("res://scripts/check.gd").new().run(self)
		return
	if mode=="sights":
		reset_game("new")
		fort.quick(0)
		start_wave()
		banner_time=0
		msg_time=0
		set_physics_process(false)
		for index in 3:
			set_weapon(index)
			ads=true
			arms.step(.65,0,true,false)
			cam.fov=[48,58,23][index]
			await snapshot(["sight","pump","scope"][index])
		print("SIGHTS_DONE")
		get_tree().quit()
		return
	if mode=="campaign":
		reset_game("story")
		await snapshot("radio")
		action("war_vote_0")
		for v in [1,2,3,4]:
			action("war_tab_"+str(v))
			await snapshot("board"+str(v))
		action("war_community")
		await snapshot("village")
		player.position=Vector3(-43.3,.08,-42.82)
		msg_time=0
		yaw=.17
		await snapshot("npc")
		action("war_inventory")
		await snapshot("bag")
		action("war_wall")
		await snapshot("top")
		yaw=PI
		pitch=-.24
		hud_hidden=true
		await snapshot("lookout")
		hud_hidden=false
		yaw=0
		pitch=-.43
		camp.d.victories=1
		start_wave()
		for z in swarm.live:
			if z.has("raid"):
				z.age=15.61-randf()*1.42
				sanctuary.climber(z,0)
		sanctuary.alarm=0.0
		sanctuary.inner_enemy=8
		banner_time=0
		msg_time=0
		player.position.z=-74.24
		update_cam()
		set_physics_process(false)
		await snapshot("climb")
		set_physics_process(true)
		reset_game("story")
		camp.sortie(1)
		await snapshot("expedition")
		menu("fieldmap")
		await snapshot("area")
		menu("")
		player.position=camp.field.objectives[0].p+Vector3(.25,.1,4.25)
		pitch=-.14
		yaw=0
		msg_time=0
		banner_time=0
		await snapshot("rescue")
		camp.field.finish(false)
		await snapshot("returned")
		print("CAMPAIGN_RENDER_DONE")
		get_tree().quit()
		return
	if mode=="rush":
		reset_game("fun")
		fort.quick(0)
		action("rush")
		pitch=-.355
		await get_tree().create_timer(3.1).timeout
		await snapshot("rush")
		print("RUSH FPS ",Engine.get_frames_per_second()," live ",swarm.live.size())
		districts.fire()
		throw_grenade()
		for i in 18:
			shoot()
			await get_tree().create_timer(.097).timeout
		await snapshot("rush_end")
		print("RUSH_DONE frags ",frags)
		get_tree().quit()
		return
	if mode=="boot":
		print("BOOT_OK")
		get_tree().quit()
		return
	await snapshot("title")
	reset_game("new")
	await snapshot("wall")
	menu("skills")
	await snapshot("skills")
	menu("help")
	await snapshot("help")
	menu("")
	fort.quick(0)
	start_wave()
	for z in swarm.live:z.dist-=9
	pitch=-.356
	await snapshot("battle")
	building=true
	await snapshot("build")
	building=false
	warp(5)
	await snapshot("street")
	player.position=Vector3(-19.5,.12,-28.7)
	pitch=.016
	await snapshot("workshop")
	warp(0)
	city.set_time(.14)
	pitch=-.48
	await snapshot("night")
	menu("map")
	await snapshot("map")
	menu("cheat")
	await snapshot("cheat")
	menu("pause")
	await snapshot("pause")
	warp(0)
	arms.step(.5,0,true,false)
	cam.fov=48
	ads=true
	page=""
	set_physics_process(false)
	await snapshot("aim")
	print("RENDER_OK fps=",Engine.get_frames_per_second())
	get_tree().quit()

func snapshot(n):
	await get_tree().create_timer(.45).timeout
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	img.save_png(screenshot_path.path_join(n+".png"))
	print("SNAP ",n)

func feedback_step(d):
	shake=maxf(0,shake-d*.071)
	streak_time=maxf(0,streak_time-d)
	if streak_time<=0:streak=0
	for hit in hit_popups.duplicate():
		hit.time-=d
		if hit.time<=0:hit_popups.erase(hit)
	for pending in grenade_pending.duplicate():
		pending.t=minf(1.0,pending.t+d/.84)
		pending.node.position=pending.a.lerp(pending.b,pending.t)+Vector3.UP*4*sin(PI*pending.t)
		if pending.t>=1.0:
			pending.node.queue_free()
			grenade_pending.erase(pending)
			explode(pending.b,7.8,465)

func show_hit(z,value,head):
	var record=null
	for h in hit_popups:
		if h.id==z.node.get_instance_id():
			record=h
			break
	if not record:
		record={"id":z.node.get_instance_id(),"amount":0,"pos":z.pos+Vector3.UP*z.height,"time":.65,"head":false}
		hit_popups.append(record)
	record.amount+=mini(value,999)
	record.head=record.head or head
	record.time=.65
	if z.hp<=0:
		streak+=1
		streak_time=3.0
		if streak%5==0:
			grenades+=1
			sound("rank",-10,1.25)
			notice("%d 连杀    ·    补给手雷 +1"%streak,1.2)

# Wind-blown fire layers on the vehicle wrecks.
func burn_material():
	if flames:return flames
	flames=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float phase;
float hash2(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(0.1217,0.1031,0.0969));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 i=floor(p), u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),u.x),
			   mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),u.x),u.y);
}
void vertex() {
	phase=(float(INSTANCE_ID)+MODEL_MATRIX[3].x*0.18)*1.23;
	mat4 m=MODELVIEW_MATRIX;
	m[0]=vec4(length(m[0].xyz),0.0,0.0,0.0);
	m[1]=vec4(0.0,length(m[1].xyz),0.0,0.0);
	m[2]=vec4(0.0,0.0,length(m[2].xyz),0.0);
	MODELVIEW_MATRIX=m;
}
void fragment() {
	float y=1.0-UV.y;
	vec2 p=vec2(UV.x*4.2+phase,UV.y*4.6+TIME*3.3);
	float n=field(p)*.58+field(p*2.27)*.29+field(p*5.2)*.13;
	float x=abs(UV.x-.5+.29*y*(n-.5)+.09*y*sin(phase+TIME*5.));
	float heat=(.68-y*.71-x*1.49)+(n-.45)*.92;
	float alpha=smoothstep(.01,.18,heat)*smoothstep(.0,.19,y)*(1.-smoothstep(.77,1.,y))*(1.-smoothstep(.35,.495,abs(UV.x-.5)));
	ALBEDO=mix(vec3(1.72,.11,.009), vec3(3.7,1.55,.25),smoothstep(.1,.61,heat));
	ALPHA=alpha*COLOR.a*.87;
}
"""
	flames.shader=shader
	return flames
