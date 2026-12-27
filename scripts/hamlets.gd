extends RefCounted
# Workshop tasks are local to each village. Checkpoints contain only the
# last day of service and fully completed jobs. No partial reward on travel.
const Catalog=preload("res://scripts/village_sites.gd")
const Pack=preload("res://scripts/pack.gd")
enum Method { PRESS, STRIKE, WEAVE, WIND, SORT }
const REWARDS={"马具":9,"面坊":0,"观星":7,"渔家":0,"灯火":6,"医馆":4,"船坞":7,"茶屋":1,"石工":8,"木工":8,"铁匠":6,"染坊":4,"蜂场":1}
const CREW=[2,8,4,10,1,6,15,5,3,12,34,7,9,22,13,21,11,17,32,18,24,14,23,31,33]
const INSTRUCTIONS=["按住 E 持续操作，松手可歇一歇","光点落在黄铜刻度时点按 E","依次按 ← 和 →，让线从两边交替穿过","按住 E 转动，到绿区松手","按 ↑ 选上层，按 ↓ 选下层"]
const DESK_RANGE=2.72
var w
var g
var art
var book
var leisure
var fires
var life
var paths
var hands
var supper
var sites
var served={}
var count=0
var active=-1
var guide=-1
var worker
var anim
var talk=0.
var shift=0.
var greeted=false
var busy=false
var method=0
var meter=0.
var progress=0.
var pieces=0
var tick=0.
var started=false
var note=""
var note_life=0.
var working_at=Vector3.ZERO
var selection=0
var misses=0
var status=0.
var first_reward=""
var was_close=false
var hand=0.

func _init(world):
	w=world
	g=w.g
	art=preload("res://scripts/hamlet_art.gd").new(w)
	sites=art.sites
	fires=preload("res://scripts/village_fires.gd").new(art)
	hands=preload("res://scripts/craft29_hands.gd").new(w)
	supper=preload("res://scripts/craft29_supper.gd").new(self)
	book=preload("res://scripts/hamlet_book.gd").new(self)
	leisure=preload("res://scripts/village_rest.gd").new(self)
	life=preload("res://scripts/village_life.gd").new(self)
	paths=preload("res://scripts/village_paths.gd").new(self)
	for i in range(35,51):
		# The new atlas indices intentionally overlap the old letter IDs.
		# Use the relay spatial grid only, never the legacy counter dictionary.
		var p=w.land.SITES[i]
		var radius=w.land.RADII[i]-3.
		shelter(p,radius)
	for i in w.Isles.CENTRES.size():shelter(w.Isles.CENTRES[i],w.Isles.RADII[i]+10.)

func shelter(p,radius):
	for x in range(floori((p.x-radius-44.)/160.),floori((p.x+radius+44.)/160.)+1):
		for z in range(floori((p.y-radius-44.)/160.),floori((p.y+radius+44.)/160.)+1):
			var key=Vector2i(x,z)
			if not w.relay.grid.has(key):w.relay.grid[key]=[]
			w.relay.grid[key].append([p,radius])

func state():
	return {"served":served.duplicate(),"count":count,"leisure":leisure.state(),"supper":supper.state()}

func restore(data):
	stop()
	leisure.restore(data.get("leisure",{}) if data is Dictionary else {})
	served.clear()
	if data is Dictionary and data.get("served") is Dictionary:
		for i in data.served:
			if sites.has(i):served[i]=int(data.served[i])
	count=maxi(served.size(),int(data.get("count",0))) if data is Dictionary else 0
	supper.restore(data.get("supper",{}) if data is Dictionary else {})

func stop():
	supper.stop()
	fires.stop()
	paths.stop()
	life.stop()
	leisure.stand()
	book.active=false
	guide=-1
	release()
	dismiss()
	active=-1
	status=0.

func dismiss():
	if is_instance_valid(worker):worker.queue_free()
	worker=null
	anim=null
	greeted=false
	talk=0.
	shift=0.

func release():
	if hands:hands.stop()
	busy=false
	started=false
	tick=0.
	progress=0.
	meter=0.
	pieces=0
	note_life=0.
	misses=0
	hand=0.
	if was_close and w.enabled and not w.riding() and not w.binoculars and not w.relay.visiting and not w.photo.active and w.isles.panel<0:g.arms.visible=true
	was_close=false

func select_site(p):
	var best=-1
	var distance=170.*170.
	for id in sites:
		var site=sites[id]
		var gap=p.distance_squared_to(site.bench)
		if gap<distance:
			distance=gap
			best=id
	return best

func visit(id):
	if id==active:return
	release()
	dismiss()
	status=0.
	active=id
	paths.select(active)
	if active<0:return
	var s=sites[id]
	var clothes=CREW[posmod(id+6,CREW.size())]
	var n=posmod(id,2)
	if s.info[6] in ["雪林","冰湖","冰脊"]:clothes=[11,12,13,14,15,20,21,22,32,33][id%10]
	var actor=w.relay.tailor.CAST[clothes][n]
	var y=s.frame.basis.get_euler().y
	worker=w.places.k.model("~"+w.relay.LEADS[actor],s.frame*Vector3(0,0,-.49),y,Vector3.ONE*(1.+.016*sin(id)),77.,w.root)
	worker.name="Maker_%03d"%id
	w.relay.tailor.uniform(worker,clothes,n)
	anim=worker.find_child("AnimationPlayer",true,false)
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	anim.advance(fposmod(id*.652,1.57))
	shift=3.+id%8

func done():
	return active>=0 and served.get(active,-1)==w.night_count

func available():
	if active<0 or not w.enabled or w.riding() or w.in_battle() or w.hollow.inside_now or w.wayhouse.previewing or w.binoculars or w.photo.active or w.isles.panel>=0 or w.lookout.scanning:return false
	var s=sites[active]
	var offset=s.frame.affine_inverse()*g.player.position
	if offset.z<.74 or offset.z>3. or absf(offset.x)>1.9 or absf(offset.y)>1.3:return false
	if busy:return true
	var delta=s.bench-g.cam.global_position
	if delta.length()>DESK_RANGE or -g.cam.global_basis.z.dot(delta.normalized())<.55:return false
	var hit=g.ray(g.cam.global_position,delta.normalized(),maxf(.05,delta.length()-.3))
	return not hit

func request(id):
	if id in [9,16,22,29,33,36,43,46,53,56,101] or sites[id].info[4]=="铁匠":return Method.STRIKE
	if id in [1,7,14,17,23,25,27,31,39,40,54,102]:return Method.WEAVE
	if id in [2,3,5,8,11,13,15,21,28,34,35,37,41,47,48,50,55,103]:return Method.WIND
	if id in [4,6,18,20,26,30,38,45,49,52,57]:return Method.SORT
	return Method.PRESS

func interact():
	if leisure.interact():return true
	if not available():return life.interact()
	if busy:return true
	if done():
		g.notice(sites[active].info[1]+"   /   今天的活儿干完了。明天再来坐坐。",2.4)
		anim.play("Talk",.18)
		return true
	if g.camp.packs.timer>0. or g.reload_time>0. or g.shot_time>0.:
		g.notice("腾出双手再来帮忙")
		return true
	busy=true
	g.burst=0
	g.ads=false
	g.arms.visible=false
	was_close=true
	started=false
	method=request(active)
	hands.begin(sites[active],method)
	selection=active%2
	working_at=g.player.position
	guide=-1
	talk=3.4
	shift=4.
	anim.play("Talk",.17)
	g.sound("click",-11,.94)
	return true

func key(code):
	if not busy:
		if code==KEY_0:return supper.open()
		if code!=KEY_9 or w.riding() or w.in_battle():return false
		if guide>=0:
			guide=-1
			g.notice("已收起邻里指引")
		else:
			var near=select_site(g.player.position)
			if near<0:
				g.notice("靠近聚落后按 9 寻找当地工坊")
			else:
				guide=near
				g.notice(sites[guide].info[0]+"   ·   "+sites[guide].info[2]+"    /    靠近后按 E")
		return true
	if code==KEY_9 or code==KEY_ESCAPE:
		release()
		return true
	if not started:return true
	if code in [KEY_E,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and hand<=0.:
		if method==Method.STRIKE and code==KEY_E:
			if absf(meter-.64)<.165+minf(.13,misses*.04):advance_piece(3,"metal")
			else:retry("再靠近黄铜刻度一点")
		elif method==Method.WEAVE and code in [KEY_LEFT,KEY_RIGHT]:
			if code==(KEY_LEFT if pieces%2==0 else KEY_RIGHT):advance_piece(6,"load")
			else:retry("换另一边，线才不会缠住")
		elif method==Method.SORT and code in [KEY_UP,KEY_DOWN]:
			if code==(KEY_UP if selection==0 else KEY_DOWN):
				selection=posmod(active*3+pieces*7+floori(pieces*.5),2)
				advance_piece(4,"place")
			else:retry("这份放另一层，再试一次")
	return true

func retry(why):
	hand=.16
	misses+=1
	note=why
	note_life=.86
	g.sound("click",-10,.77)

func advance_piece(goal,cue):
	pieces+=1
	progress=float(pieces)/goal
	hand=.115
	note_life=0.
	g.sound(cue,-11,1.+pieces*.04,sites[active].bench)
	if pieces>=goal:complete()

func complete():
	if active<0 or not busy or done():return
	var info=sites[active].info
	var first=not served.has(active)
	served[active]=w.night_count
	count+=1
	var item=REWARDS[info[4]]
	var earned=12
	var extra=""
	if g.camp.enabled and g.camp.packs.weight()+Pack.MASS[item]<=g.camp.packs.limit():
		g.camp.d.pack[item]+=1
		extra="   "+Pack.ITEMS[item]+" ×1"
	elif w.bike.nearby() and w.bike.weight()+Pack.MASS[item]<=w.bike.LIMIT:
		w.bike.cargo[item]+=1
		extra="   "+Pack.ITEMS[item]+"已放进货箱"
	else:earned+=6
	g.scrap+=earned
	g.points(64 if first else 23)
	if first and served.size()%6==0:
		g.skill_pts+=1
		extra+="   技能点 +1"
	w.cold=maxf(0.,w.cold-32.)
	g.stamina=100.
	var gift=supper.award(active)
	if not gift.is_empty():extra+="   "+gift
	first_reward=("新印记   ·   " if first else "")+info[0]+"    零件 +%d"%earned+extra
	g.sound("rank",-10,.92)
	anim.play("Wave",.17)
	shift=4.
	status=4.6
	hands.finish()
	release()
	g.save()

func step(d):
	supper.step(d)
	art.houses.step(d)
	fires.step(d)
	art.scenery.step(w.boat._clock)
	var p=g.player.position
	if w.flight.active and w.flight.agl>46.:
		if active>=0:
			visit(-1)
			life.stop()
		return
	var id=select_site(p)
	if active!=id:visit(id)
	leisure.step(d)
	life.step(d)
	if guide!=-1 and p.distance_squared_to(sites[guide].bench)>240.*240.:guide=-1
	if active<0:return
	var s=sites[active]
	var distance=p.distance_to(worker.position)
	var near=distance<4.6 and not w.riding()
	status=maxf(0.,status-d)
	shift-=d
	talk=maxf(0.,talk-d)
	if near and not greeted:
		greeted=true
		anim.play("Wave",.16)
		shift=4.
	elif distance>12.:greeted=false
	if not anim.is_playing():anim.play("Idle",.21)
	if shift<=0. and distance<45.:
		shift=5.6+fmod(active*.29+g.clock_s,3.)
		anim.play("Think" if not busy else "Talk",.3)
	var facing=s.frame.basis.get_euler().y
	var towards=atan2(p.x-worker.position.x,p.z-worker.position.z)
	var angle=clampf(angle_difference(facing,towards),-.67,.67) if near else sin(g.clock_s*.58+active)*.26
	worker.rotation.y=lerp_angle(worker.rotation.y,facing+angle,minf(1.,4.11*d))
	s.props.turn=meter if busy and method==Method.WIND else 0.
	s.props.hammer=clampf(hand/.115,.0,1.) if busy and method==Method.STRIKE else 0.
	art.trade.animate(s.props,g.clock_s,progress,done())
	if hands.active():hands.step(d,self)
	if not busy:return
	if not available() or g.hurt>.36 or p.distance_to(working_at)>.79:
		release()
		return
	g.arms.visible=false
	g.burst=0
	note_life=maxf(0.,note_life-d)
	hand=maxf(0.,hand-d)
	if not started:
		if not g.down(KEY_E):started=true
		return
	tick+=d
	match method:
		Method.PRESS:
			var old=progress
			if g.down(KEY_E):
				progress=minf(1.,progress+d*.38)
				if int(old*5)!=int(progress*5):g.sound("load",-16,.92+progress*.16,s.bench)
			if progress>=1.:complete()
		Method.STRIKE:meter=pingpong(tick*1.1,1.)
		Method.WIND:
			if g.down(KEY_E):meter=minf(1.,meter+d*.76)
			elif meter>0.:
				if absf(meter-.63)<.155+minf(.195,misses*.052):advance_piece(2,"load")
				else:retry("太早松手了" if meter<.5 else "转过头了，放慢一点")
				meter=0.

func draw(u):
	leisure.draw(u)
	if leisure.active():return
	if active<0 or w.riding() or w.binoculars or w.in_battle() or w.isles.panel>=0:return
	var s=sites[active]
	var info=s.info
	if busy:
		u.box(443,564,714,154,Color("091820ee"))
		u.box(443,564,4,154,u.GREEN)
		u.txt(info[1]+"    /    "+info[2],467,597,21,u.WHITE)
		u.txt("9  收手",1134,597,16,u.ASH,u.cn,2)
		u.txt(info[3],468,631,18,u.ASH)
		var instruction=INSTRUCTIONS[method]
		if method==Method.SORT:instruction="这一份  ·  "+("↑  放上层" if selection==0 else "↓  放下层")
		if method==Method.WEAVE:instruction=("←  向左穿线" if pieces%2==0 else "→  向右穿线")+"     %d / 6"%pieces
		if not started:instruction="松开 E，准备动手"
		u.txt(note if note_life>0. else instruction,469,672,19,u.AMBER if note_life>0. else u.WHITE)
		if method in [Method.WIND,Method.STRIKE]:
			var pad=minf(.155+misses*.04,.285)
			u.box(819,656,313,10,u.MUTED)
			u.box(819+(.632-pad)*313,655,pad*626,12,u.GREEN if method==Method.WIND else u.AMBER)
			u.box(819+meter*313-2,649,4,24,u.WHITE)
		u.bar(469,693,663,6,progress,u.GREEN)
		return
	var offer=available()
	if status<=0. and not offer:life.draw(u)
	if status>0.:
		u.box(455,596,690,56,Color("0b191cef"))
		u.txt(first_reward,800,631,18,u.GREEN,u.cn,1)
	elif offer:
		u.box(542,553,516,49,Color("0b191ceb"))
		u.txt("E    "+info[1]+"   ·   "+("今日已帮忙" if done() else info[2]),800,584,19,u.GREEN if done() else u.WHITE,u.cn,1)
	elif guide==active:
		var delta=s.bench-g.player.position
		var a=wrapf(atan2(delta.x,-delta.z)+g.yaw,-PI,PI)
		u.txt(("‹   " if a<-.3 else "")+info[0]+"   ·   "+info[1]+"    %d m"%roundi(delta.length())+("   ›" if a>.3 else ""),800,185,19,u.AMBER,u.cn,1,true)
		var target=s.bench+Vector3.UP*1.36
		if not g.cam.is_position_behind(target):
			var screen=g.cam.unproject_position(target)-u.origin
			if Rect2(98,112,1404,621).has_point(screen):
				u.draw_arc(screen,8,0,TAU,24,u.AMBER,2.,true)
				u.draw_circle(screen,3.,u.AMBER)
