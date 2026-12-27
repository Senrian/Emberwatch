extends RefCounted
const MODELS = [preload("res://assets/ragged.glb"),preload("res://assets/rotten_suit.glb"),preload("res://assets/cop.glb"),preload("res://assets/yellow_hoodie.glb"),preload("res://assets/runner.glb"),preload("res://assets/brute.glb")]
const HEIGHTS = [1.70,1.75,1.8,1.65,1.8,1.95]
var g
var live = []
var arrivals = []
var left = 0
var total = 0
var fronts = []
var wait = 0.0
var serial = 0
var growl = 0.0

func _init(game):
	g=game
	for scene in MODELS:
		var node=scene.instantiate()
		var anim = node.find_child("AnimationPlayer",true,false)
		if anim:
			for s in anim.get_animation_list():
				if s.begins_with("Zombie"):anim.get_animation(s).loop_mode = Animation.LOOP_LINEAR
		node.free()

func plan(wave):
	var a = (wave-1)%4
	if wave==1:return [0]
	if wave<=3:return [a,(a+3)%4]
	if wave<=5:return [a,(a+1)%4,(a+2)%4]
	return [0,1,2,3]

func reset():
	for z in live:z.node.queue_free()
	live.clear()
	arrivals.clear()
	left=0
	total=0
	fronts.clear()

func patrol():
	fronts=g.camp.expect() if g.camp and g.camp.enabled else plan(g.wave)
	for f in 4:
		for a in (5 if f in fronts else 2):
			spawn(f,0,22.0+randf()*20.0,a*.7+randf())
			live.back().idle=true

	for n in 13:
		spawn(0,0,randf_range(8,21),n)
		var scout=live.back()
		scout.path=randf_range(-49,-32)
		scout.lane=scout.path
		scout.idle=true
		locate(scout)

func begin():
	reset()
	fronts=g.camp.expect() if g.camp and g.camp.enabled else plan(g.wave)
	total = mini(196,24+g.wave*8+maxi(0,g.wave-3)*6)
	if g.camp.enabled:total=clampi(total-g.camp.d.levels[4]*5,24,165)
	left=total
	wait=0
	serial=0
	for x in mini(left,7+fronts.size()*2):next(true)

func next(first):
	var f=fronts[serial%fronts.size()]
	var type = 0
	if serial%7==4 and g.wave>=1:type=1
	if g.wave>=2 and serial%13==3:type=2
	if g.wave%3==0 and left<=fronts.size():type=2
	spawn(f,type,randf_range(23.5,39.0) if first else randf_range(48.0,61.0),randf()*6.28)
	left-=1
	serial+=1

func spawn(front,type,dist,seed_a):
	var model = randi()%4 if type==0 else type+3
	var root=Node3D.new()
	var mesh=MODELS[model].instantiate()
	root.add_child(mesh)
	g.add_child(root)
	var size = (1.36 if type==2 else 1.035)*randf_range(.97,1.06)
	mesh.scale=Vector3.ONE*size
	var anim=mesh.find_child("AnimationPlayer",true,false)
	if anim:
		anim.play(["Zombie Shamble","Zombie Reach","Zombie Drag"].pick_random() if type==0 else "Zombie Reach")
		anim.advance(randf()*1.5)
		anim.speed_scale = [1.53,2.7,1.58][type]
	var lane=randf_range(-6.7,6.7)
	var hp=[88,65,445][type]*(1+.12*mini(g.wave-1,15))
	var z={"node":root,"mesh":mesh,"anim":anim,"type":type,"gate":front,"dist":dist+80.0,"lane":lane,"path":lane,"phase":seed_a,"pos":Vector3.ZERO,"hp":hp,"max":hp,"height":HEIGHTS[model]*size,"speed":[1.86,4.16,1.56][type]*randf_range(.86,1.14)*min(1.6,1.0+g.wave*.04),"hit":0.0,"attack":0.0,"idle":false,"hitting":false,"stun":0.0}
	live.append(z)
	locate(z)

func locate(z):
	var t = g.DIR[(z.gate+1)%4]
	var f = g.DIR[z.gate]
	z.pos=f*z.dist+t*z.lane
	z.node.position=z.pos
	z.node.rotation.y=-z.gate*PI/2 + (sin(g.clock_s+z.phase)*.81 if z.idle else clampf((z.lane-z.path)*.24,-.23,.23))
	z.mesh.rotation.x=-z.hit*1.38

func damage_gate(f,amount):
	if g.cheats[0]:return
	g.gate_hp[f]=maxf(0.0,g.gate_hp[f]-amount)
	if g.gate_hp[f]<=0:
		g.update_gate(f)
		g.sound("break")
		g.notice(g.N[f]+"失守！   感染者正向指挥中心移动",4.0)

func step(d):
	growl-=d
	if g.fighting and left>0:
		wait-=d
		if wait<=0 and live.size()<84:
			wait=maxf(.18,.63-.045*g.wave)
			next(false)
	var nearest=null
	var close_d=32.0
	var occupied={}
	for z in live.duplicate():
		if z.hp<=0:continue
		if z.has("raid"):
			g.sanctuary.climber(z,d)
			continue
		z.hit=maxf(0.0,z.hit-d)
		z.stun=maxf(0.0,z.stun-d)
		var f=z.gate
		var dist=z.dist
		var i=z.type
		var sp=z.speed
		var strike=false
		var near_player=g.player.position.distance_to(z.pos)
		if near_player<close_d:
			nearest=z
			close_d=near_player
		if z.idle:
			z.lane=z.path+sin(g.clock_s*.19+z.phase)*1.3
			z.dist+=cos(g.clock_s*.24+z.phase)*d*.43
			locate(z)
			continue
		z.attack=maxf(0.0,z.attack-d)
		var dmg=[15,10,57][i]*(1+.1*mini(g.wave,20))
		var block=null
		if dist>82.0 and dist<106.0:
			var lane=clampi(roundi(z.lane/3.0),-2,2)
			for r in range(6,-1,-1):
				var key=Vector3i(f,lane,r)
				var obj=g.fort.items.get(key)
				if not obj:continue
				var gap=dist-(85+r*3)
				if obj.type in [0,2] and gap>=-.42 and gap<1.48:
					block=obj
					break
				if abs(gap)<1.52:
					if obj.type==1:
						sp*=.52
						hit(z,d*(13+4*g.skills[2]),false,true,true)
					elif obj.type==3:
						g.fort.remove(key)
						g.explode(obj.p,6.7,360)
		if z.hp<=0:continue
		var guard=dist<=83.51 and dist>79.4 and g.gate_hp[f]>0
		var chase=near_player<1.87 and dist<78 and g.player.position.y<1.0
		if block or guard or chase or dist<4.36:
			strike=true
			if z.attack<=0:
				z.attack=randf_range(.84,1.25)
				if block:
					if not g.cheats[0]:block.hp-=dmg
					if block.hp<=0:
						g.fort.remove(block.key)
						g.sound("break",-7,1,z.pos)
				elif guard:damage_gate(f,dmg)
				elif chase:g.wound([9,7,22][i])
				elif not g.cheats[0]:g.core_hp=maxf(0,g.core_hp-dmg)
				if near_player<23:g.sound("metal",-11,randf_range(.7,1),z.pos)
		elif not g.cheats[4] and z.stun<=0.0:
			var width=clampf((dist-84)*.25+2.85,2.85,6.6)
			var desire=clampf(z.path*.68+sin(z.phase+g.clock_s*1.72)*.46,-width,width)
			if dist<78:desire=clampf(z.path*.46,-1.5,1.5)
			z.lane=move_toward(z.lane,desire,d*1.68)
			z.dist-=sp*d
		if strike!=z.hitting:
			z.hitting=strike
			if z.anim:z.anim.play("Zombie Attack" if strike else "Zombie Reach",.16)
		var cell=Vector3i(f,roundi(z.lane/.73),roundi(z.dist/.62))
		if occupied.has(cell):
			z.lane=clampf(z.lane+signf(z.lane-occupied[cell])*d*1.14,-3.72 if dist<85 else -6.9,3.72 if dist<85 else 6.9)
			z.dist+=d*.45
		occupied[cell]=z.lane
		locate(z)
	if nearest and growl<=0:
		growl=randf_range(.95,2.64)
		g.sound("roar",0,randf_range(.66,1.18),nearest.pos)
	if g.fighting and left==0 and live.is_empty():g.victory()

func hit(z,damage,head,auto=false,dot=false):
	if z.hp<=0:return
	if z.has("field"):
		if not auto:
			z.bait=false
			z.alert=true
			z.focus_time=3.6
			if head:
				z.stun=maxf(z.stun,.63)
				z.wind=0.
		if z.type==2 and not head and z.stun<=0.:damage*=.63
	if g.cheats[3] and not dot:damage=maxf(damage,9999)
	z.hp-=damage
	if not dot:z.hit=.135
	if not auto:
		g.show_hit(z,roundi(damage),head)
		g.hit_timer=.16
		g.critical=head
		g.kill_mark=z.hp<=0
		if head:g.sound("crit",-12,randf_range(.86,1.06))
		else:g.sound("hit",-6,randf_range(.82,1.0))
		var point=z.clutch.aim(.88 if head else .61) if z.has("clutch") else z.pos+Vector3.UP*z.height*(.88 if head else .61)
		g.sparks(point,"992820",6 if head else 3)
	if z.hp>0:return
	live.erase(z)
	if g.playing:
		g.frags+=1
		g.scrap+=[3,5,16][z.type]
		g.points([10,15,45][z.type]+(6 if head else 0))
		if head:g.heads+=1
	if z.anim:z.anim.pause()
	var node=z.node
	var fall=z.has("clutch")
	var outside=fall and z.clutch.progress<.686
	var from=z.pos
	if fall:
		# A runner killed while hanging falls on the correct side, so a
		# dropped pack can be reached from pavement or deck.
		z.pos=z.clutch.landing(outside)
		z.clutch.release()
		z.erase("clutch")
		if z.anim:z.anim.pause()
	var tw=g.create_tween().set_parallel()
	tw.tween_property(z.mesh,"rotation:x",-1.46,.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if fall:
		tw.tween_property(node,"position:z",z.pos.z,.371).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(node,"position:y",z.pos.y+.21,clampf(sqrt(2.*absf(from.y-z.pos.y)/9.8),.21,.55)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:tw.tween_property(node,"position:y",z.pos.y+.21,.4)
	if z.has("field") and not auto and g.frontier.enabled:
		g.frontier.threat.fallen(z,head)
		return
	tw.tween_property(node,"position:y",z.pos.y-.8,1.12).set_delay(3.4)
	tw.chain().tween_callback(node.queue_free)
