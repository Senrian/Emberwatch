extends RefCounted
const Bounds=preload("res://scripts/range_limits.gd")

# One movable outpost, with receipts separate from the cost of transporting
# it. Building or upgrading under free construction never generates salvage.
const Cabin=preload("res://scripts/wayhouse_cabin.gd")
const Preview=preload("res://scripts/wayhouse_preview.gd")
const COST=75
const MOVE=12
const UPGRADE=35
const HEAT_TIME=8.
const TURN=PI/6.
const AXES=[-3.26,-2.3,-1.18,0.,1.18,2.3,3.26]
const ROWS=[-3.02,-2.,-.93,.18,1.34,2.52,3.49]
var w
var g
var built=false
var origin=Vector3.ZERO
var heading=0.
var drop=.5
var paid=0
var level=0
var charge=1.
var powered=true
var kills=0
var pot=0.
var ready=false
var water=0.
var cabin
var preview
var previewing=false
var turn=0.
var candidate=Vector3.ZERO
var fall=.5
var reason=""
var valid=false
var recheck=0.
var query=PhysicsShapeQueryParameters3D.new()
var bounds=BoxShape3D.new()
var confirm=0.
var focus=""
var previous_view=true
var track_for=0.
var calendar=-1.

func _init(frontier):
	w=frontier
	g=w.g
	query.shape=bounds
	query.collision_mask=1
	query.exclude=[w.land.geo.get_rid()]
	preview=Preview.new(w)

func state()->Dictionary:
	if not built:return {}
	return {"origin":origin,"heading":heading,"drop":drop,"paid":paid,"level":level,
		"charge":charge,"powered":powered,"kills":kills,"pot":pot,"ready":ready,
		"water":water,"doors":cabin.door_state(),"calendar":calendar}

func restore(data):
	stop()
	_clear()
	if not data is Dictionary or typeof(data.get("origin"))!=TYPE_VECTOR3:return
	var point:Vector3=data.origin
	if not point.is_finite() or not Bounds.contains(point,4.):return
	if absf(point.y-w.height(point.x,point.z))>3.6:return
	origin=point
	heading=wrapf(float(data.get("heading",0.)),-PI,PI)
	drop=clampf(float(data.get("drop",.58)),.07,2.24)
	level=clampi(int(data.get("level",0)),0,1)
	paid=clampi(int(data.get("paid",0)),0,COST+level*UPGRADE)
	charge=clampf(float(data.get("charge",1.)),0.,1.)
	powered=bool(data.get("powered",true))
	kills=maxi(0,int(data.get("kills",0)))
	ready=bool(data.get("ready",false))
	pot=0. if ready else clampf(float(data.get("pot",.0)),0.,HEAT_TIME)
	water=clampf(float(data.get("water",0.)),0.,2.)
	calendar=float(data.get("calendar",w.weather.now()))
	_skip_hours(w.weather.now())
	cabin=Cabin.new(w,origin,heading,drop,level)
	cabin.restore_doors(data.get("doors",{}))
	built=true
	_refresh_ground(origin)

func _refresh_ground(p):
	if w.trees and w.trees.has_method("refresh_lodge"):w.trees.refresh_lodge(p)

func _clear():
	var prior=origin
	var raised=built
	if cabin:cabin.destroy()
	built=false
	cabin=null
	origin=Vector3.ZERO
	paid=0
	level=0
	charge=1.
	powered=true
	kills=0
	pot=0.
	ready=false
	water=0.
	calendar=-1.
	focus=""
	track_for=0.
	if raised:_refresh_ground(prior)

func stop():
	cancel()
	if cabin:cabin.stop()
	focus=""

func cancel():
	if previewing:
		previewing=false
		preview.hide()
		if not w.riding() and not w.binoculars:g.arms.visible=previous_view
	confirm=0.
	recheck=0.
	valid=false
	reason=""

func _local(p:Vector3)->Vector3:
	return (p-origin).rotated(Vector3.UP,-heading)

func inside(p:Vector3)->bool:
	if not built:return false
	var q=_local(p)
	return absf(q.x)<2.82 and q.z> -2.89 and q.z<1.51 and q.y>-.24 and q.y<3.18

func on_deck(p:Vector3)->bool:
	if not built:return false
	var q=_local(p)
	if absf(q.x)<3.45 and q.z> -3.17 and q.z<3.58:return q.y>-.19 and q.y<1.63
	if absf(q.x)<1.22 and q.z>=3.58 and q.z<5.88:
		return absf(q.y+drop*(q.z-3.5)/2.34)<.35
	return false

func safe(p:Vector3)->bool:
	return inside(p) and cabin.secured()

func _unavailable()->String:
	if w.riding():return "请先下马或离开载具"
	if w.in_battle():return "战斗中不能搭建前哨"
	if g.camp.packs.timer>0.:return "请先完成当前操作"
	if w.in_water or w.rivers.depth>.05:return "请站在干燥陆地上选址"
	if not g.player.is_on_floor():return "先在地面站稳"
	if on_deck(g.player.position):return "请走下前哨的木坡再迁移"
	return ""

func _begin():
	var failed=_unavailable()
	if failed!="":
		g.notice(failed)
		return
	if w.hearth.protected(g.player.position) or w.edge()<224.:
		g.notice("走到城镇外围后再选址")
		return
	previous_view=g.arms.visible or w.binoculars
	w.binoculars=false
	g.ads=false
	g.burst=0
	g.arms.visible=false
	turn=g.yaw
	previewing=true
	confirm=0.
	_site()
	g.sound("click",-7,1.13)

func key(code)->bool:
	if code==KEY_G:
		if previewing:
			cancel()
			g.sound("click",-8,.88)
		else:_begin()
		return true
	if not previewing:return false
	match code:
		KEY_Q:
			turn=wrapf(turn+TURN,-PI,PI)
			_site()
			g.sound("click",-10,1.24)
		KEY_E:_build()
		KEY_B,KEY_N,KEY_V,KEY_Z,KEY_X,KEY_C,KEY_U,KEY_Y:
			g.notice("正在选址    G  收起图纸")
		_:return false
	return true

func _cost()->int:
	return MOVE if built else COST

func _site():
	var along=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var range_m=clampf(10.67+sin(g.pitch)*4.42,8.27,13.66)
	var p=g.player.position+along*range_m
	p.x=snappedf(p.x,.1)
	p.z=snappedf(p.z,.1)
	p.y=w.height(p.x,p.z)+.26
	candidate=p
	fall=.49
	reason=_survey()
	if reason=="" and not g.cheats[2] and g.scrap<_cost():reason="零件不足，还差 %d"%(_cost()-g.scrap)
	valid=reason==""
	preview.pose(candidate,turn,fall,valid)
	recheck=.0333

func _survey()->String:
	var err=_unavailable()
	if err!="":return err
	var p=candidate
	if not Bounds.contains(p,7.):return "靠近边界，向内移几步"
	if maxf(absf(p.x),absf(p.z))<228. or w.hearth.protected(p,9.):return "这里已有城镇防线"
	if w.hollow.zone(p,6.):return "地下有水文站，换到山体外选址"
	if w.land.apron(p.x,p.z):return "请给机场跑道和进近灯让位"
	if p.x>267. and p.x<428. and p.z> -508. and p.z<269.:return "保持机场跑道畅通"
	if absf(p.x)<578. and p.z> -1584. and p.z< -1252.:return "长垣驻军区，请另选地点"
	var xy=Vector2(p.x,p.z)
	for i in range(1,w.land.SITES.size()):
		var reserve=w.land.RADII[i] if i>=25 else clampf(float(w.land.RADII[i])*.58,13.,31.)
		if xy.distance_squared_to(w.land.SITES[i])<reserve*reserve:return "给据点和航标留出通道"
	if built and Vector2(p.x-origin.x,p.z-origin.z).length()<10.7:return "离旧址太近，走远些再迁移"
	if w.tent_pos!=null and p.distance_to(w.tent_pos)<9.1:return "与营火保持距离"
	if w.outpost.sentry_at!=null and p.distance_to(w.outpost.sentry_at)<6.6:return "不能盖住已架设的哨机"
	var basis=Basis(Vector3.UP,turn)
	var highest=-INF
	var lowest=INF
	var foot=INF
	var top=-INF
	var threshold=INF
	var profile=[]
	for z in ROWS:
		for x in AXES:
			var q=p+basis*Vector3(x,0,z)
			q.y=w.height(q.x,q.z)
			highest=maxf(highest,q.y)
			lowest=minf(lowest,q.y)
			if w.land.trail(q.x,q.z)<3.85:return "请避开道路和桥面"
			if q.y<=-6.98 or w.rivers.wet_level(q)>q.y-.16:return "地基会浸水"
	for z in [3.885,4.254,4.662,5.059,5.421,5.86]:
		for x in [-1.08,0.,1.08]:
			var q=p+basis*Vector3(x,0,z)
			q.y=w.height(q.x,q.z)
			if w.land.trail(q.x,q.z)<3.39:return "请给道路留出入口"
			if q.y<=-6.98 or w.rivers.wet_level(q)>q.y-.16:return "入口会浸水"
			if x==0.:profile.append(Vector2(z,q.y))
			if z>5.8:
				if x==0.:threshold=q.y
				foot=minf(foot,q.y)
				top=maxf(top,q.y)
			else:highest=maxf(highest,q.y-.06)
	# Reserve a dry shoulder beyond the posts; stream banks have fixed
	# perches and driftwood which don't carry full collision bodies.
	for s in [-1,1]:
		for j in range(-3,4):
			var span=j*1.74
			for delta in [Vector3(s*5.44,0,span+.19),Vector3(span,0,.21+s*5.32)]:
				var edge=p+basis*delta
				edge.y=w.height(edge.x,edge.z)
				if edge.y< -7.84 or w.rivers.wet_level(edge)>edge.y-.065:return "房前屋后给水岸留出两米"
		for x in [1.37,3.08]:
			var edge=p+basis*Vector3(s*x,0,7.85 if x<2. else 5.98)
			edge.y=w.height(edge.x,edge.z)
			if edge.y< -7.84 or w.rivers.wet_level(edge)>edge.y-.065:return "入口请离开水岸两米"
	candidate.y=highest+.276
	var landing=minf(threshold-.044,foot+.027)
	fall=clampf(candidate.y-landing,.1,2.24)
	if highest-lowest>2.32:return "地面高差过大，找一处缓坡"
	if top-foot>.63 or candidate.y-foot>2.025 or top>candidate.y+.12:return "入口坡度太陡，按 Q 换方向"
	for sample in profile:
		var ramp_y=candidate.y+lerpf(.017,-fall,(sample.x-3.52)/2.34)
		if sample.y-ramp_y>(.292 if sample.x>5.78 else .146):return "木坡会被埋住，按 Q 换方向"
	if absf(candidate.y-g.player.position.y)>3.4:return "这里有断崖，靠近后再试"
	if w.rivers.standing_on_bridge(p):return "桥面不能承重"
	# Terrain uses a single separate height-map body. The oriented probes
	# still catch trunks, roofs, rocks, props and the face of the sea cliff.
	if _blocked(Vector3(7.54,7.79,7.844),Vector3(0.,1.095,.0),basis):return "屋架与树木或岩石重叠"
	if _blocked(Vector3(3.79,5.06,2.808),Vector3(-.414,.129,4.743),basis):return "门前有障碍，按 Q 换方向"
	for walker in g.swarm.live:
		if walker.hp>0 and walker.pos.distance_squared_to(candidate)<11.*11.:return "先清理附近感染者"
	for animal in w.wildlife.targets:
		if not animal.dead and animal.pos.distance_squared_to(candidate)<6.31*6.31:return "附近有动物，勿占用它的位置"
	return ""

func _blocked(size:Vector3,center:Vector3,basis:Basis)->bool:
	bounds.size=size
	query.transform=Transform3D(basis,candidate+basis*center)
	return not g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _build():
	_site()
	if not valid:
		g.notice(reason)
		g.sound("click",-7,.73)
		return
	var price=_cost()
	if not g.spend(price):return
	var moved=built
	calendar=w.weather.now()
	if not moved:paid=0 if g.cheats[2] else price
	if cabin:cabin.destroy()
	origin=candidate
	heading=turn
	drop=fall
	cabin=Cabin.new(w,origin,heading,drop,level)
	built=true
	_refresh_ground(origin)
	cancel()
	track_for=16.
	g.sound("place",-3,.88)
	g.notice(("前哨已迁至新址" if moved else "林间前哨已建好")+("    /    双哨机已安装" if level else "    /    门廊工作台可加装后卫哨机"),3.9)
	g.save()

func _refund()->int:
	return floori(paid*.7)

func _pack():
	if confirm<=0.:
		confirm=4.
		g.sound("click",-8,.75)
		return
	if on_deck(g.player.position) or w.in_battle() or g.hurt>0.:
		g.notice("请在安全时走下木坡再回收")
		return
	var take=_refund()
	g.scrap+=take
	_clear()
	cancel()
	g.sound("metal",-7,.62)
	g.notice("前哨已收起    /    回收 %d 零件"%take)
	g.save()

func _upgrade():
	if level==1:
		powered=not powered
		g.sound("click",-7,1.15 if powered else .74)
		g.notice("前后哨机已启用" if powered else "哨机已待命，蓄电池继续充电")
	elif g.spend(UPGRADE):
		if not g.cheats[2]:paid+=UPGRADE
		level=1
		powered=true
		cabin.install_rear()
		g.sound("place",-5,1.1)
		g.notice("后卫哨机就位    /    工作台可切换警戒")
	else:return
	g.save()

func _ingredient()->int:
	if g.cheats[2] or not g.camp.enabled:return -1
	if water>=1.:return 0
	if g.camp.d.pack[2]>=1:return 2
	if g.camp.d.pack[1]>=1:return 1
	return -2

func _stove():
	if ready:
		ready=false
		w.cold=0.
		if g.camp.enabled:g.camp.d.thirst=minf(100.,g.camp.d.thirst+55.)
		g.stamina=100.
		g.sound("ping",-9,.92)
		g.notice("喝下热茶    /    驱散寒意，恢复体力")
		g.save()
		return
	if pot>0.:
		g.notice("壶里的水还在加热")
		return
	var kind=_ingredient()
	if kind==-2:
		g.notice("壶里没有水，带一瓶水回来，或等屋檐攒满雨水")
		return
	if kind==0:water-=1.
	elif kind>0:g.camp.d.pack[kind]-=1
	pot=HEAT_TIME
	g.sound("metal",-10,1.13)
	g.save()

func _look()->String:
	if not built or previewing or w.riding() or w.in_battle():return ""
	var p=g.player.position
	if p.distance_squared_to(origin)>10.*10.:return ""
	var q=_local(p)
	var dir=Vector3.FORWARD.rotated(Vector3.UP,g.yaw-heading)
	var best=INF
	var action=""
	for place in cabin.spots:
		var act=place[0]
		if act=="pack" and (q.z<5.23 or on_deck(p)):continue
		if act in ["tea","bed","window"] and not inside(p):continue
		if act=="bench" and (q.z<1.58 or q.z>3.62):continue
		var delta:Vector3=place[1]-q
		if absf(delta.y)>1.52:continue
		delta.y=0.
		var d=delta.length()
		if d>place[2]:continue
		var dot=dir.dot(delta/maxf(d,.001))
		if d>.88 and dot<.09:continue
		var score=d-.93*dot
		if score<best:
			best=score
			action=act
	return action

func interact()->bool:
	if previewing:
		_build()
		return true
	focus=_look()
	if focus=="":return false
	if g.camp.packs.timer>0.:
		g.notice("请先完成当前操作")
		return true
	match focus:
		"gate","door","window":
			cabin.toggle(focus,_local(g.player.position))
		"bed":
			w.rest()
			_skip_hours(w.weather.now())
		"tea":_stove()
		"bench":_upgrade()
		"pack":_pack()
		_:return false
	return true

func prompt()->String:
	if previewing:return "E    确认选址     Q    旋转     G    取消"
	if not built or focus=="":return ""
	if cabin.jammed(focus):return "门扇被挡住了    /    让开后继续"
	match focus:
		"door":return "E    关上屋门" if cabin.opened("door") else "E    推开屋门"
		"gate":return "E    合上栅门" if cabin.opened("gate") else "E    打开栅门"
		"window":return "E    关窗挡风" if cabin.opened("window") else "E    打开观景窗"
		"pack":return ("再按 E 回收 %d 零件    /    %d 秒"%[_refund(),ceili(confirm)]) if confirm>0. else "E    收起前哨    /    回收 %d 零件"%_refund()
		"bed":return "E    睡 6 小时    /    "+("冷却 %d 秒"%ceili(w.rest_cd) if w.rest_cd>0. else ("1 份口粮" if g.camp.enabled and not g.cheats[2] else "休整"))
		"bench":
			if level==0:return "E    加装后卫哨机    /    "+("免费" if g.cheats[2] else "%d 零件"%UPGRADE)
			return "E    暂停自动防卫" if powered else "E    启用自动防卫"
		"tea":
			if ready:return "E    喝热茶    /    补水、回暖"
			if pot>0.:return "炉火加热中    /    还需 %d 秒"%ceili(pot)
			match _ingredient():
				-1:return "E    烧水沏茶"
				0:return "E    烧水沏茶    /    1 份雨水"
				1:return "E    烧水沏茶    /    1 瓶饮用水"
				2:return "E    烧水沏茶    /    1 瓶生水"
				_:return "壶里没水    /    U 在溪边装水"
	return ""

# Sleeping advances the world clock in one call. Replay the same five-minute
# rain samples as the camp collector, including when loading an overnight save.
func _skip_hours(now:float):
	var gap=clampf(now-calendar,.0,24.)
	calendar=now
	if gap<.1:return
	var seconds=gap*62.
	var count=ceili(gap*12.)
	var factor=(1.-w.weather.snow(origin))*.032*seconds/count
	if factor>0.:
		for i in count:
			if water>=2.:break
			var at=now-gap+(i+.5)*gap/count
			water=minf(2.,water+factor*w.weather.front(origin,at))
	charge=minf(1.,charge+seconds*(.062 if w.outpost.built[1] else .036))
	if pot>0.:
		pot=maxf(0.,pot-seconds)
		if pot==0.:ready=true

func step(dt):
	if previewing:
		if w.riding() or w.in_battle() or g.page!="":
			cancel()
		else:
			recheck-=dt
			if recheck<=0.:_site()
			preview.step(dt)
	if not built:return
	confirm=maxf(.0,confirm-dt)
	track_for=maxf(.0,track_for-dt)
	focus=_look()
	if focus!="pack":confirm=.0
	var p=g.player.position
	var distance=origin.distance_to(p)
	_skip_hours(w.weather.now())
	if pot>0.:
		pot=maxf(.0,pot-dt)
		if pot==0.:
			ready=true
			if distance<15.:
				g.sound("ping",-12,1.23)
				g.notice("茶烧好了，靠近炉台取用")
	var rain=w.weather.front(origin,w.weather.now())*(1.-w.weather.snow(origin))
	water=minf(2.,water+dt*rain*.032)
	var improved=w.outpost.built[1]
	charge=minf(1.,charge+dt*(.062 if improved else .036)*(1.35 if w.hollow.reported else 1.))
	cabin.step(dt,self,distance)

func draw(u):
	if w.riding() or w.binoculars:return
	if previewing:
		var tint=u.GREEN if valid else u.RED
		var free=g.cheats[2]
		var f="免材料" if free else "%d 零件"%_cost()
		u.box(35,125,342,121,Color("0a171cdd"))
		u.box(35,125,3,121,tint)
		u.txt("迁移前哨" if built else "林间前哨",54,159,22,u.WHITE)
		u.txt(f,358,159,19,u.AMBER,u.cn,2)
		u.txt("地基稳固，可以进场" if valid else reason,54,192,18,tint)
		u.txt("前后移动选址    Q    旋转 30°",54,225,16,u.ASH)
		return
	if not built:return
	var p=g.player.position
	var distance=p.distance_to(origin)
	if distance<14. and not w.in_battle():
		var live=powered and charge>=.075
		var label="双哨" if level else "单哨"
		if not powered:label="待命"
		elif not live:label="充电"
		u.box(35,124,330,87,Color("0a171cdb"))
		u.box(35,124,3,87,u.GREEN if live else u.AMBER)
		u.txt("林间前哨",54,157,21,u.WHITE)
		u.txt("%s    %d%%"%[label,int(100.*charge)],346,156,17,u.GREEN if live else u.AMBER,u.cn,2)
		var tag="热茶已备好" if ready else ("烧水 %d 秒"%ceili(pot) if pot>0. else "雨水 %d / 2"%floori(water))
		var status="屋内暖和" if inside(p) else ("栅门敞开" if cabin.opened("gate") else "栅门已关")
		u.txt(status+"    ·    "+tag+"    ·    击退 %d"%kills,54,190,16,u.ASH)
	elif track_for>0. and distance<68.:
		var marker=origin+Vector3.UP*5.6
		if not g.cam.is_position_behind(marker):
			var screen=g.cam.unproject_position(marker)-u.origin
			if screen.x>154 and screen.x<1400 and screen.y>120 and screen.y<554:
				u.txt("林间前哨    %d m"%int(distance),screen.x,screen.y,17,u.GREEN,u.cn,1,true)

func arrival()->Dictionary:
	return {"pos":origin+Vector3(.14,.082,-.4).rotated(Vector3.UP,heading),"yaw":heading,"pitch":-.084}
