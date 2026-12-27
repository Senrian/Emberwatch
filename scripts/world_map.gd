extends RefCounted
# One continuous four-metre chart. The old IDs are retained for saves,
# cabin journals, traffic destinations and the boater's route planner.
const Air=preload("res://scripts/airways.gd")
const AIR_REGION={141:2,142:6,143:7}
const AIR_LOG={
	141:"沿稻田的西侧起飞，过河就能俯瞰澄湾。跑道西侧有调度台和航邮货站。",
	142:"白帆湖西岸的水上航站。走到栈桥尽头，沿水面向东滑跑，远处是雪山。",
	143:"岛南有一条平行海岸的跑道。沿路往北，可在航站楼外换乘西屿环线。"
}
const East=preload("res://scripts/east29_sites.gd")
const Isles=preload("res://scripts/light_isles.gd")
const Land=preload("res://scripts/landscape.gd")
const Edge=preload("res://scripts/range_limits.gd")
const Risk=preload("res://scripts/regional_threat.gd")
const Sun=preload("res://scripts/sun_stops.gd")
const SCOPE=Rect2(-4096,-4096,24576,11264)
const FRAME=Rect2(48,109,1120,684.4444444)
const MAX_ZOOM=48.
const TABS=["全境","北岸","澄湾","江南","南海","锦江","湖山","西屿","日原"]
const KEYS=["0","N","1","2","3","4","5","6","7"]
const BOXES=[SCOPE,Rect2(-4096,-4096,8192,8192),Rect2(6128,740,1760,1430),Rect2(3980,-1024,6080,4512),Rect2(765,3180,9060,3208),Rect2(9470,-1024,4866,7036),Rect2(3950,-4096,10418,3195),Rect2(-4096,3950,4290,3218),Rect2(14336,-4096,6144,11264)]
const PRIORITY=[0,301,307,311,316,201,234,241,12,19,35,37,41,45,47,48,25,28,42,205,209,211,214,218,221,223,224,226,228,230,231,233,237,238,239,242,243,244,245]
const CREAM=Color("f3eedf")
const GREEN=Color("76dec2")
const DARK=Color("101f26")
const PANEL=Color("152a31")
const INK=Color("081519")
const DIM=Color("b5c9c9")
const MUTED=Color("80999c")
const GOLD=Color("ffc069")
const SEA=Color("71c0db")
const LINE=Color("60808477")
const GHOST=Color("11242bbc")
const FONT=16
var dim=Color("07151de8")
var a
var w
var g
var sheet:Texture2D
var exposure:Texture2D
var map=FRAME
var span=SCOPE
var scale=FRAME.size.x/SCOPE.size.x
var zoom=1.
var focus=SCOPE.get_center()
var tab=0
var show_risk=false
var special=-1
var pin=Vector2.INF
var dragging=false
var moved=false
var down=Vector2.ZERO
var start=Vector2.ZERO
var markers={}
var names={}
var ids=[]
var rows=[]
var points={}
var shown=[]
var edge_lines=[]
var row_top=0
var hover=-1
var ready=false
var requested=false
var pending_image:Image
var directory
var folio
var task=-1

const Academy=preload("res://scripts/academy.gd")

func _init(controller):
	a=controller
	w=controller.w
	g=w.g
	directory=preload("res://scripts/east30_directory.gd").new(self)
	folio=preload("res://scripts/east30_folio.gd").new(self)
	for id in Land.SITES.size():add_point(id,Land.SITES[id])
	for i in Isles.CENTRES.size():add_point(i+Isles.FIRST,Isles.CENTRES[i])
	for i in East.TOWNS.size():add_point(i+East.FIRST,East.pos(i+East.FIRST))
	for j in Air.EAST_IDS.size():add_point(Air.EAST_IDS[j],Air.EAST_MAP[j])
	for i in Sun.LIST.size():add_point(Sun.FIRST+i,Sun.point(i))
	add_point(Academy.ID,w.xy(Academy.ORIGIN))
	for x in range(-4060,4057,33):
		edge_lines.append(Vector2(x,preload("res://scripts/ridgewall.gd").line(x)))
	update_view()

func add_point(id,point):
	ids.append(id)
	points[id]=point
	names[id]=w.site_name(id)

func tab_for(id):
	if Sun.valid(id):return 8
	if id in Air.EAST_IDS:return AIR_REGION[id]
	return East.zone(id)+2 if East.valid(id) else 1

func current():
	if a.active:return a.selected+East.FIRST
	return special if special>=0 else clampi(w.viewed,0,Land.SITES.size()-1)

func present():
	folio.active=false
	g.msg_time=.0
	special=-1
	if not a.active and w.isles:
		var i=w.isles.nearby()
		if i>=0:special=i+Isles.FIRST
	dragging=false
	moved=false
	var pc=w.xy(g.player.position)
	for air_id in Air.EAST_IDS:
		var ix=4+Air.EAST_IDS.find(air_id)
		if (w.airways.choice==ix and pin_visible()) or (pc.distance_squared_to(w.xy(Air.park(ix)))<65.*65. and not w.flight.active and target_id()<0):
			special=air_id
			a.active=false
			break
	if w.academy and w.academy.here(g.player.position):
		special=Academy.ID
		a.active=false
	if pc.x>14336. and w.sunroad:
		special=Sun.FIRST+w.sunroad.nearest
		a.active=false
	if tab!=0 and current() not in rows:tab=tab_for(current())
	build_rows()
	if not span.has_point(points[current()]):go(points[current()],zoom)
	if not requested:request()

func request():
	if requested:return
	requested=true
	task=WorkerThreadPool.add_task(decode,false,"World relief")

func decode():
	var value=Image.new()
	if value.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/highroad/world.land"))==OK:
		var island=Image.new()
		if island.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/sunroad/relief.land"))!=OK:return
		island.convert(value.get_format())
		var atlas=Image.create_empty(value.get_width()+island.get_width(),value.get_height(),false,value.get_format())
		atlas.blit_rect(value,Rect2i(Vector2i.ZERO,value.get_size()),Vector2i.ZERO)
		atlas.blit_rect(island,Rect2i(Vector2i.ZERO,island.get_size()),Vector2i(value.get_width(),0))
		atlas.generate_mipmaps()
		pending_image=atlas

func acquire():
	if ready or not requested or not WorkerThreadPool.is_task_completed(task):return
	WorkerThreadPool.wait_for_task_completion(task)
	ready=true
	task=-1
	if pending_image:
		sheet=ImageTexture.create_from_image(pending_image)
		pending_image=null

func free_task():
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
		task=-1

func shown_now():
	return g.page=="atlas" and w.enabled and not (w.logtab or w.hamlets.book.active or w.rescue.chart or w.mail.chart_open or w.isles.chart)

func build_rows(center_on_selection=true):
	var id=current()
	rows.clear()
	for j in ids:
		if tab==0 or tab_for(j)==tab:
			rows.append(j)
	if center_on_selection:row_top=clampi(rows.find(id)-2,0,maxi(0,rows.size()-5))

func update_view():
	var extent=SCOPE.size.x/zoom
	# On an ultrawide survey, preserving the entire vertical extent on
	# the first wheel step would re-centre the cursor's latitude.
	var size=Vector2(extent,minf(SCOPE.size.y/sqrt(zoom),extent*FRAME.size.y/FRAME.size.x))
	map=Rect2(Vector2(FRAME.position.x,FRAME.get_center().y-.5*size.y*FRAME.size.x/extent),Vector2(FRAME.size.x,size.y*FRAME.size.x/extent))
	var half=size*.5
	focus=focus.clamp(SCOPE.position+half,SCOPE.end-half)
	span=Rect2(focus-half,size)
	scale=map.size.x/size.x

func go(p:Vector2,factor:float):
	focus=p
	zoom=clampf(factor,1.,MAX_ZOOM)
	update_view()

func proj(p:Vector2)->Vector2:
	return map.position+(p-span.position)*scale

func invert(p:Vector2)->Vector2:
	return span.position+(p-map.position)/scale

func magnify(at:Vector2,ratio:float):
	var pivot=invert(at)
	var z=clampf(zoom*ratio,1.,MAX_ZOOM)
	go(pivot-(at-map.get_center())/(scale*z/zoom),z)

func clear_pin():
	pin=Vector2.INF
	w.airways.pick(-1)

func mark(p:Vector2):
	w.airways.pick(-1)
	if pin.is_finite() and proj(pin).distance_to(proj(p))<16.:
		pin=Vector2.INF
	else:
		if not Edge.contains(Vector3(p.x,0,p.y)):
			g.notice("这里在通行范围外")
			return
		pin=p
		w.selected=-1
		w.mail.guide=-1
		a.destination=-1
		a.east.walks.goal=-1
	g.save()

func pin_visible():
	return pin.is_finite() and w.selected<0 and w.mail.guide<0 and a.destination<0 and a.east.walks.goal<0

func guide(u,player,heading):
	if not pin_visible():return false
	var d=pin-w.xy(player)
	if d.length()<9.:
		if w.flight.active and w.airways.choice>=4:return false
		clear_pin()
		g.notice("已到达标记位置")
		return false
	var relative=wrapf(rad_to_deg(atan2(d.x,-d.y))-heading,-180.,180.)
	var x=800.+clampf(relative,-50.,50.)*4.7
	diamond(u,Vector2(x,65.),6.,GOLD)
	var label=Air.TITLES[w.airways.choice] if w.airways.choice>=4 else (names[Academy.ID] if pin==points[Academy.ID] else directory.label(pin))
	for i in Sun.LIST.size():
		if pin==Sun.point(i):
			label=Sun.LIST[i][0]
			break
	u.txt(("‹  " if relative< -50. else "")+label+"  %d m"%int(d.length())+("  ›" if relative>50. else ""),x,89,17,GOLD,u.cn,1,true)
	return true

func select(id:int,reveal=true):
	if not points.has(id):return
	special=-1
	if East.valid(id):
		a.active=true
		a.choose(id-East.FIRST)
	else:
		a.active=false
		if Sun.valid(id) or id==Academy.ID or id in Isles.BERTHS or id in Air.EAST_IDS:special=id
		else:w.viewed=id
	if tab!=0 and id not in rows:
		tab=tab_for(id)
		build_rows()
	var index=rows.find(id)
	if index<row_top or index>=row_top+5:row_top=clampi(index-2,0,maxi(0,rows.size()-5))
	if reveal and not map.grow(-36).has_point(proj(points[id])):go(points[id],zoom)

func change_tab(i):
	tab=clampi(i,0,BOXES.size()-1)
	build_rows()
	var box=BOXES[tab]
	if tab>0 and not rows.is_empty() and current() not in rows:
		var choice=rows[0]
		if tab==1:choice=clampi(w.viewed,0,Land.SITES.size()-1)
		select(choice,false)
	go(box.get_center(),.935*minf(SCOPE.size.x/box.size.x,SCOPE.size.y/box.size.y))

func warp():
	var id=current()
	if East.valid(id) or id in Isles.BERTHS or id==0 or w.fast_link(id) or g.cheats[2]:w.travel(id)
	else:
		g.notice("先到访一次即可传送，也可以在作弊面板打开自由传送")
		track()

func track():
	var id=current()
	var chosen=target_id()==id
	clear_pin()
	w.mail.guide=-1
	a.east.walks.goal=-1
	w.selected=-1
	a.destination=-1
	if not chosen:
		if East.valid(id):a.destination=id
		elif id in Air.EAST_IDS:
			w.airways.pick(id)
			pin=points[id]
		elif Sun.valid(id) or id==Academy.ID or id in Isles.BERTHS:pin=points[id]
		else:w.selected=id
	g.save()
	g.notice("已取消路线" if chosen else "目标   /   "+names[id])

func target_id():
	if a.destination>=0:return a.destination
	if w.selected>=0:return w.selected
	if pin_visible():
		if w.airways.choice in [4,5,6]:return Air.EAST_IDS[w.airways.choice-4]
		if pin==points[Academy.ID]:return Academy.ID
		for i in Sun.LIST.size():
			if pin==Sun.point(i):return Sun.FIRST+i
		for i in Isles.BERTHS:
			if pin==points[i]:return i
	return -1

func center_player():
	var p=w.xy(g.player.position)
	go(p,maxf(zoom,5.))
	tab=0
	build_rows()
	var nearest=ids[0]
	for id in ids:
		if points[id].distance_squared_to(p)<points[nearest].distance_squared_to(p):nearest=id
	select(nearest,false)

func action(s):
	if s=="wild_folio":
		folio.open()
		return true
	if s.begins_with("wild_folio_") and folio.active:return folio.act(s.trim_prefix("wild_folio_"))
	if s.begins_with("wild_unify_"):
		select(int(s.get_slice("_",2)))
	elif s.begins_with("wild_region_"):
		change_tab(int(s.get_slice("_",2)))
	elif s=="wild_detail":directory.cycle()
	elif s=="wild_topo":show_risk=not show_risk
	elif s=="wild_local":center_player()
	elif s=="wild_next_airport":key(KEY_A)
	elif s=="wild_plus":magnify(map.get_center(),1.46)
	elif s=="wild_minus":magnify(map.get_center(),1./1.46)
	elif s=="wild_pin_clear":clear_pin(); g.save()
	elif s=="wild_southbound":change_tab(3 if not a.active else 1)
	elif s=="wild_arrival":warp()
	elif s=="wild_waypoint":track()
	elif s=="wild_nextrow":row_top=mini(rows.size()-5,row_top+4)
	elif s=="wild_prevrow":row_top=maxi(0,row_top-4)
	else:return false
	return true

func key(code):
	if not shown_now():return false
	if folio.active:return folio.key(code)
	match code:
		KEY_7:change_tab(8)
		KEY_Y:
			change_tab(1)
			select(Academy.ID)
			go(points[Academy.ID],14.)
		KEY_K:folio.open()
		KEY_0,KEY_HOME:change_tab(0)
		KEY_L:directory.cycle()
		KEY_B:a.bus_layer=not a.bus_layer
		KEY_C:show_risk=not show_risk
		KEY_E:
			if a.active:change_tab(1)
			else:change_tab(2)
		KEY_F:center_player()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:change_tab(code-KEY_1+2)
		KEY_LEFT,KEY_RIGHT,KEY_TAB:change_tab(posmod(tab+(-1 if code==KEY_LEFT else 1),TABS.size()))
		KEY_UP,KEY_DOWN:
			if not rows.is_empty():select(rows[posmod(rows.find(current())+(-1 if code==KEY_UP else 1),rows.size())])
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:magnify(map.get_center(),1.35)
		KEY_MINUS,KEY_KP_SUBTRACT:magnify(map.get_center(),1./1.35)
		KEY_ENTER,KEY_KP_ENTER:warp()
		KEY_SPACE:track()
		KEY_P:
			if a.active:a.link("wild_stroll_pin")
		KEY_V:
			if a.active:w.travel(current(),true)
		KEY_DELETE:
			clear_pin()
			g.save()
		KEY_A:
			var fields=[31,32,33,34]+Air.EAST_IDS
			var next=fields[posmod(fields.find(current())+1,fields.size())]
			if tab!=0 and tab_for(next)!=tab:change_tab(tab_for(next))
			select(next)
		KEY_N,KEY_W,KEY_S:
			var band={KEY_N:[35,50],KEY_W:[28,30],KEY_A:[31,34],KEY_S:[25,27]}[code]
			var index=current()
			if tab!=1:change_tab(1)
			select(index+1 if index>=band[0] and index<band[1] else band[0])
		_:return false
	return true

func pointer(ev:InputEvent):
	if folio.active:return false
	if not shown_now():
		dragging=false
		return false
	if ev is InputEventMouseMotion:
		if not dragging:return false
		var d=ev.position-g.hud.origin-down
		if d.length_squared()>16.:moved=true
		if moved:go(start-d/scale,zoom)
		return true
	if not ev is InputEventMouseButton:return false
	var p=ev.position-g.hud.origin
	if not ev.pressed and dragging and ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
		dragging=false
		if not moved and map.has_point(p) and ev.button_index==MOUSE_BUTTON_LEFT:pick(p)
		return true
	if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and ev.pressed:
		var sign_dir=1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else -1
		if Rect2(1185,468,367,254).has_point(p):
			row_top=clampi(row_top-sign_dir,0,maxi(0,rows.size()-5))
			return true
		if map.has_point(p):
			magnify(p,pow(1.232,sign_dir*clampf(ev.factor,.25,3.)))
			return true
	if not map.has_point(p) or not ev.pressed:return false
	var button=g.hud.button_at(ev.position)
	if button.begins_with("wild_"):return false
	if ev.button_index==MOUSE_BUTTON_RIGHT:
		mark(invert(p))
	elif ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
		if ev.double_click:
			dragging=false
			magnify(p,1.89)
			return true
		dragging=true
		moved=false
		down=p
		start=focus
	return true

func under(p):
	for id in markers:
		if markers[id].has_point(p):return id
	var best=15.*15.
	var found=-1
	for id in shown:
		var d=p.distance_squared_to(proj(points[id]))
		if d<best:
			best=d
			found=id
	return found

func pick(p):
	var q=invert(p)
	if w.boat.active and w.boat.motor() and w.boat.has_method("chart_pick"):
		if w.boat.chart_pick(q,12./scale):
			g.menu("")
			return
	if directory.choose(p):return
	var id=under(p)
	if id>=0:
		select(id)
		g.sound("click",-12.)
	elif zoom<MAX_ZOOM:go(q,zoom*1.62)

func diamond(u,pos,r,tint):
	u.draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-r),pos+Vector2(r,0),pos+Vector2(0,r),pos-Vector2(r,0)]),tint)

func segment(u,p,q,tint,width=1.,dash=.0):
	# Clip line endpoints before drawing. At street scale one route may
	# span both edges of the screen with neither endpoint inside it.
	var lo=.0
	var hi=1.
	for axis in 2:
		var delta=q[axis]-p[axis]
		var l=map.position[axis]+1.-p[axis]
		var h=map.end[axis]-1.-p[axis]
		if absf(delta)<.0001:
			if l>.0 or h<.0:return
			continue
		var lower=l/delta
		var upper=h/delta
		lo=maxf(lo,minf(lower,upper))
		hi=minf(hi,maxf(lower,upper))
		if lo>=hi:return
	var x=p.lerp(q,lo)
	var y=p.lerp(q,hi)
	if dash>.0:u.draw_dashed_line(x,y,tint,width,dash)
	else:u.draw_line(x,y,tint,width,true)

func overlay(u):
	if not exposure:
		var im=Image.create_empty(384,176,false,Image.FORMAT_RGBA8)
		for y in 176:
			for x in 384:
				var p=SCOPE.position+Vector2(x+.5,y+.5)*64.
				if not Edge.contains(Vector3(p.x,0.,p.y)) or w.height(p.x,p.y)< -7.9:continue
				var level=Risk.base(p)
				if Risk.refuge(p):level=0
				var value=Color(Risk.PAINT[level],.42 if level in [3,4] else .3)
				im.set_pixel(x,y,value)
		exposure=ImageTexture.create_from_image(im)
	u.draw_texture_rect_region(exposure,map,Rect2((span.position-SCOPE.position)/64.,span.size/64.))

func topography(u):
	u.draw_rect(map,DARK)
	acquire()
	if sheet:
		var source=Rect2((span.position-SCOPE.position)/4.,span.size/4.)
		u.draw_texture_rect_region(sheet,map,source,Color("e2e8df"))
	else:u.txt("正在展开地形图",map.get_center().x,449,19,DIM,u.cn,1)
	if show_risk:overlay(u)
	var gap=2000. if zoom<1.79 else (1000. if zoom<3.8 else (500. if zoom<7.5 else (200. if zoom<17.4 else 100.)))
	var a0=ceili(span.position.x/gap)
	var b0=ceili(span.position.y/gap)
	var grid=Color("e8f1d91a")
	for x in range(a0,ceili(span.end.x/gap)):
		var px=proj(Vector2(x*gap,.0)).x
		u.box(px,map.position.y,1,map.size.y,grid)
		u.box(px,map.position.y,1,5,DIM)
		u.box(px,map.end.y-5,1,5,DIM)
	for z in range(b0,ceili(span.end.y/gap)):
		var py=proj(Vector2(.0,z*gap)).y
		u.box(map.position.x,py,map.size.x,1,grid)
		u.box(map.position.x,py,5,1,DIM)
		u.box(map.end.x-5,py,5,1,DIM)
	for i in range(1,edge_lines.size()):
		var left=proj(edge_lines[i-1])
		var right=proj(edge_lines[i])
		segment(u,left,right,Color("29272a"),4.)
		segment(u,left,right,Color("e5a25e"),1.95)
	for i in Isles.CENTRES.size():
		var loc=proj(Isles.CENTRES[i])
		var r=Isles.RADII[i]*scale
		if map.grow(-r).has_point(loc):u.draw_circle(loc,r,Color("71967c"))
	var campus=points[Academy.ID]
	if zoom>3.:
		var land=Rect2(proj(campus-Vector2(44,43)),Vector2(88.,82.)*scale).intersection(map)
		if land.has_area():
			u.draw_rect(land,Color("958d64"))
			u.draw_rect(land,Color("ead2a6"),false,1.)
			if zoom>10.:
				for hall in [-1,0,1]:
					var front=proj(campus+Vector2(24*hall,3))
					var back=proj(campus+Vector2(24*hall,-32))
					segment(u,back,front,Color("514b42"),16*scale)
		segment(u,proj(campus+Vector2(0,39)),proj(campus+Vector2(0,140)),Color("e1c695"),maxf(1.55,scale*8.))
	directory.batches(u)
	if zoom>10.:parking(u)
	if a.bus_layer:transit(u)
	if w.boat.active and w.boat.motor():w.boat.draw_chart(u,self)

func parking(u):
	for object in a.east.traffic.cars:
		var p=proj(w.xy(object.pos))
		if map.grow(-8.).has_point(p):
			u.draw_circle(p,7.,Color("244363"))
			u.txt("P",p.x,p.y+4.,11,CREAM,u.nums,1)

func transit(u):
	for i in a.services.size():
		var service=a.services[i]
		var hue=a.SERVICES[i]
		var prev=proj(service.points[0])
		var batch=PackedVector2Array()
		for waypoint in service.points:
			var here=proj(waypoint)
			if prev.distance_squared_to(here)<4.:continue
			if map.has_point(here) and map.has_point(prev):
				if batch.is_empty():batch.append(prev)
				batch.append(here)
			else:
				if batch.size()>1:
					u.draw_polyline(batch,dim,4.1,true)
					u.draw_polyline(batch,hue,2.1,true)
					batch.clear()
				if map.has_point(here) or map.has_point(prev):segment(u,prev,here,hue,2.)
			prev=here
		if batch.size()>1:
			u.draw_polyline(batch,dim,4.1,true)
			u.draw_polyline(batch,hue,2.1,true)
		for stop in service.stops:
			if stop.reverse:continue
			var p=proj(stop.p)
			if not map.grow(-5).has_point(p):continue
			u.draw_circle(p,4.5,INK)
			u.draw_circle(p,2.8,hue)
	if zoom>4.:
		for point in a.Stops.POINTS:
			var p=proj(point)
			if not map.grow(-5.).has_point(p):continue
			u.draw_circle(p,4.35,INK)
			u.draw_circle(p,2.7,SEA)

func mint(id):
	if Sun.valid(id):return w.sunroad and w.sunroad.seen.has(id)
	if id==Academy.ID:return w.academy and w.academy.visited
	if id in Air.EAST_IDS:return (w.airways.visits&(1<<(4+Air.EAST_IDS.find(id))))!=0
	if East.valid(id):return a.east.visited.has(id)
	if id in Isles.BERTHS:return w.isles.lit(id-Isles.FIRST)
	return id==0 or id in w.found

func badges(u):
	var id=current()
	var player=proj(w.xy(g.player.position))
	var chosen=proj(points[id])
	var route=target_id()
	var endpoint=Vector2.INF
	if points.has(route):endpoint=proj(points[route])
	elif pin_visible():endpoint=proj(pin)
	elif East.valid(a.east.walks.goal):endpoint=proj(w.xy(a.east.walks.locations[a.east.walks.goal].at))
	if endpoint.is_finite():
		var path=w.sunroad.navigation.plan(w.xy(g.player.position),route) if Sun.valid(route) else PackedVector2Array()
		if path.size()>1:
			var prev=player
			for k in path.size():
				var here=proj(path[k])
				if k<path.size()-1 and here.distance_squared_to(prev)<11.:continue
				segment(u,prev,here,INK,5.6)
				segment(u,prev,here,GOLD,2.74)
				prev=here
		else:
			segment(u,player,endpoint,INK,4.65)
			segment(u,player,endpoint,GOLD,2.35,7.)
		if map.grow(-12.).has_point(endpoint):
			diamond(u,endpoint,10.,INK)
			diamond(u,endpoint,7.,GOLD)
	elif id!=0 and player.distance_to(chosen)>60.:
		segment(u,player,chosen,Color("13272a9a"),3.4)
		segment(u,player,chosen,Color("f4ecd287"),1.2,7.)
	var previous=under(u.mouse) if map.has_point(u.mouse) and not dragging else -1
	markers.clear()
	shown.clear()
	var taken=[Rect2(58,119,59,110),Rect2(57,728,199,55),Rect2(1004,737,155,53)]
	var priority=[id]
	if previous>=0 and previous!=id:priority.append(previous)
	if route>=0 and not route in priority:priority.append(route)
	for index in [Academy.ID]+PRIORITY:
		if index not in priority:priority.append(index)
	for j in ids:
		var p=proj(points[j])
		if not map.grow(-5).has_point(p):continue
		shown.append(j)
		var col=GREEN if mint(j) else CREAM
		if show_risk:col=Color(Risk.PAINT[Risk.outer(points[j],w.land.night>.36)])
		if j==id or j==previous or j==route:col=GOLD
		u.draw_circle(p,5.6 if j in PRIORITY else 4.7,INK)
		u.draw_circle(p,3.6 if j in PRIORITY else 2.75,col)
		if j not in priority:priority.append(j)
	var packed=0
	for j in priority:
		if j not in shown:continue
		var highlight=j==id or j==route or j==previous
		if not highlight and ((zoom<1.4 and j not in PRIORITY) or packed>20+zoom*8.):continue
		var p=proj(points[j])
		var width=16.*names[j].length()+14.
		var h=25.
		var found=false
		var best=Rect2()
		var half=width*.5+12.
		for shift in [Vector2(.0,-25.),Vector2(.0,25.),Vector2(half,0.),Vector2(-half,0.),Vector2(half,-21.),Vector2(-half,21.),Vector2(half,21.),Vector2(-half,-21.)]:
			var rect=Rect2(p+shift-Vector2(width*.5,h*.5),Vector2(width,h))
			if not map.grow(-4.).encloses(rect):continue
			var clear=true
			for area in taken:
				if rect.grow(2.).intersects(area):
					clear=false
					break
			if not clear:continue
			if not highlight:
				for other in shown:
					if other!=j and rect.grow(5.).has_point(proj(points[other])):
						clear=false
						break
			if not clear:continue
			best=rect
			found=true
			break
		if not found:continue
		var c=best.get_center()
		taken.append(best)
		markers[j]=best
		packed+=1
		u.draw_line(p,c,INK,3.,true)
		u.draw_line(p,c,GOLD if highlight else Color("e4e3d6"),1.,true)
		u.draw_rect(best,GOLD if highlight else Color("0d2229de"))
		u.txt(names[j],c.x,c.y+5.6,16,INK if highlight else (GREEN if mint(j) else CREAM),u.cn,1)
		if highlight and map.grow(-12).has_point(p):
			u.draw_arc(p,9.,.0,TAU,28,INK,4.,true)
			u.draw_arc(p,9.,.0,TAU,28,GOLD,2.,true)
	if East.valid(id):
		var spot=a.east.walks.locations[id]
		var p=proj(w.xy(spot.at))
		if map.grow(-9.).has_point(p) and (p.distance_to(chosen)>14. or a.east.walks.goal==id):
			diamond(u,p,7.,INK)
			diamond(u,p,4.8,GREEN)
	directory.draw_labels(u,taken,player)
	if map.grow(-10).has_point(player):
		u.draw_circle(player,10.,INK)
		u.tri(player,-g.yaw,Color("fbf6e8"),8.)
		u.draw_circle(player,2.1,Color("327873"))
	hover=previous

func tab_button(u,code,label,r,lit=false,note=""):
	u.active[code]=r
	var hot=r.has_point(u.mouse)
	var tint=GOLD if lit else (Color("34535b") if hot else Color("1b333c"))
	u.draw_rect(r,tint)
	if not lit:u.draw_rect(r,Color("6f969c77"),false,1.)
	var x=r.position.x
	var y=r.get_center().y
	if note!="":
		u.txt(label,x+13.,y+6.,17,INK if lit else CREAM)
		u.txt(note,r.end.x-11.,y+5.,15,INK if lit else DIM,u.nums,2)
	else:u.txt(label,r.get_center().x,y+6.,17,INK if lit else CREAM,u.cn,1)

func paragraph(u,value,x,y,width,font,ink,count):
	var line=""
	for letter in value:
		if letter=="\n" or u.cn.get_string_size(line+letter,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x>width:
			u.txt(line,x,y,font,ink)
			count-=1
			if count==0:return
			line=""
			y+=24
		if letter!="\n":line+=letter
	if not line.is_empty():u.txt(line,x,y,font,ink)

func label_for(id):
	if Sun.valid(id):return "日原环线   /   %02d"%(1+id-Sun.FIRST)
	if id==Academy.ID:return "湖上学院"
	if East.valid(id):return East.TOWNS[id-East.FIRST][4]
	if id in Isles.BERTHS:return "三岛航标"
	if id in [1,31,32,33,34] or id in Air.EAST_IDS:return "通航机场"
	if id in [12,13,14,15,19,20,21,22,35,36,37,38,39,43,45,46]:return "北境雪线"
	if id in [23,24]:return "白鹿河谷"
	if id in [25,26,27,42,48,49,50]:return "南湾海岸"
	if id in [28,29,30,44]:return "西岭牧场"
	return "北岸"

func caption(id):
	if Sun.valid(id):return Sun.LIST[id-Sun.FIRST][2]
	if id==Academy.ID:return "静水湖的旧书院。钟声从书页间升起，浮烛照着通往塔顶的星盘。"
	if id in Air.EAST_IDS:return AIR_LOG[id]
	if East.valid(id):return East.TOWNS[id-East.FIRST][5]
	if id in Isles.BERTHS:return Isles.LOGS[id-Isles.FIRST]
	return w.LORE[id].replace("\n","")

func readable_distance(p):
	var d=w.xy(g.player.position).distance_to(p)
	return "%d m"%roundi(d) if d<1000. else "%.2f km"%(d*.001)

func info(u):
	var id=current()
	var x=1187.
	var left=1207.
	var right=1534.
	u.box(x,109,365,684.5,PANEL)
	var night=w.land.night>.36
	var risk=Risk.outer(points[id],night)
	u.txt(label_for(id),left,143,16,GREEN)
	var status="已到访" if mint(id) else "未到访"
	if id in Air.EAST_IDS:status="已通航" if mint(id) else "未通航"
	u.txt(status,right,143,15,GREEN if mint(id) else DIM,u.cn,2)
	u.txt(names[id],left,185,29,CREAM)
	u.txt(readable_distance(points[id]),right,183,17,GOLD,u.nums,2)
	paragraph(u,caption(id),left,218,325.,16,DIM,3)
	u.box(left,277,325,1.,LINE)
	u.txt("驻地",left,304,15,DIM)
	u.txt("城防" if id in [12,201,224,227] else "庇护",left+46.,304,16,GREEN)
	u.txt("周边"+("夜间" if night else "白天"),left+144.,304,15,DIM)
	var tint=Color(Risk.PAINT[risk])
	for j in 4:u.box(left+220.+13*j,295.-j*2,9.,9.+j*2,tint if j<risk else Color("496066"))
	u.txt(Risk.NAME[risk],right,304,16,tint,u.cn,2)
	var airport=id in Air.EAST_IDS or Air.entry(id) or id==1
	paragraph(u,"按空格标记航线，升空后按 G 自动降落。可从其他机场飞来投递航邮。" if airport else ("空格标记驿站，骑车按 H 沿金线导航。路口自动转向，到站自动停车。" if Sun.valid(id) else Risk.describe(id)),left,333,324.,15,DIM,2)
	var okay=id==0 or id in Isles.BERTHS or East.valid(id) or w.fast_link(id) or g.cheats[2]
	tab_button(u,"wild_arrival","传送" if okay else "循迹前往",Rect2(left,377,159,44),true,"Enter")
	tab_button(u,"wild_waypoint","取消标记" if target_id()==id else ("标记航线" if airport else "标记"),Rect2(left+168,377,159,44),false,"Space")
	if East.valid(id):
		var place=a.east.walks.locations[id]
		tab_button(u,"wild_stroll",("✓ " if a.east.walks.stamped.has(id) else "")+place.name,Rect2(left,428,191,40),false,"V")
		tab_button(u,"wild_stroll_pin","取消" if a.east.walks.goal==id else "标景点",Rect2(left+199,428,128,40),false,"P")
	elif airport:tab_button(u,"wild_next_airport","切换机场",Rect2(left,428,327,40),false,"A")
	elif id in Isles.BERTHS:tab_button(u,"wild_lights","查看航标航线",Rect2(left,428,327,40),false,"D")
	elif id in [23,24]:tab_button(u,"wild_chart","打开白鹿河邮路",Rect2(left,428,327,40),false,"R")
	elif Sun.valid(id):
		var km=w.sunroad.navigation.length if target_id()==id else .0
		var count=w.sunroad.stamps.size()
		var road="沿路 %.2f km"%(.001*km) if km>0. else "8 召车   E 上车   H 巡航"
		u.txt(road+"   ·   盖章 %d / 17"%count,left,453,16,GOLD)
	elif id==Academy.ID:u.txt("Y   定位学院    ·    入校后 J 回门楼",left,453,16,GOLD)
	elif id>=35:tab_button(u,"wild_book","打开邻里手艺簿",Rect2(left,428,327,40),false,"9")
	else:tab_button(u,"wild_log","打开旅行手册",Rect2(left,428,327,40))
	u.txt(TABS[tab]+"目的地",left,506,17,CREAM)
	u.txt("%d / %d"%[rows.find(id)+1,rows.size()],left+229.,506,15,DIM,u.nums,2)
	tab_button(u,"wild_prevrow","↑",Rect2(left+246.,481.,38.,31.))
	tab_button(u,"wild_nextrow","↓",Rect2(left+290.,481.,37.,31.))
	for i in mini(5,rows.size()-row_top):
		var here=rows[row_top+i]
		var b=Rect2(left,522.+i*40.,327,38.)
		u.active["wild_unify_"+str(here)]=b
		if here==id or b.has_point(u.mouse):u.draw_rect(b,Color("315054"))
		var y=b.position.y+25.
		u.draw_circle(Vector2(left+13.,y-6.),4.,GOLD if here==id else (GREEN if mint(here) else MUTED))
		u.txt(names[here],left+28.,y,16,GOLD if here==id else CREAM)
		u.txt(readable_distance(points[here]),right-9.,y,15,GOLD if here==id else DIM,u.nums,2)
	u.box(left,730,327,1,LINE)
	if a.by_site.has(id):
		var lines=[]
		for route in a.by_site[id]:
			var offset=route[1]-points[id]
			var direction=["东","东南","南","西南","西","西北","北","东北"][posmod(roundi(offset.angle()/(PI*.25)),8)]
			lines.append("%d 路  %s %d m"%[route[0],direction,roundi(offset.length())])
		paragraph(u,"   ·   ".join(lines),left,754,323.,15,SEA,2)
	elif East.valid(id) and id<=206:u.txt("1 路环线   /   城区十二站",left,762,16,SEA)
	else:u.txt("↑ ↓  选择     /     ← →  换区",left,762,15,DIM)

func cartouche(u):
	var x=map.position.x+16.
	var y=map.position.y+14.
	u.box(x,y,45.,107.,dim)
	for i in 2:
		var b=Rect2(x+2.,y+2.+i*49.,41.,48.)
		u.active["wild_plus" if i==0 else "wild_minus"]=b
		if b.has_point(u.mouse):u.draw_rect(b,PANEL)
		u.txt("+" if i==0 else "–",b.get_center().x,b.get_center().y+9.,28,CREAM,u.latin,1)
	u.box(x+9.,y+52.,27.,1.,LINE)
	if zoom>=3.:tab_button(u,"wild_detail",directory.GROUP[directory.selected],Rect2(64,238,137,38),directory.selected!=0,"L")
	var length=2000. if zoom<1.5 else (1000. if zoom<3.1 else (500. if zoom<6. else (200. if zoom<14. else (100. if zoom<28. else 50.))))
	var wide=length*scale
	u.box(62,739,wide+37,42,dim)
	u.txt("%d m"%length if length<1000. else "%d km"%int(length*.001),78,760,15,CREAM,u.nums)
	u.box(78,769,wide,2.,CREAM)
	for n in 3:u.box(78+wide*.5*n,765.,2.,6.,CREAM)
	u.box(1037,743,117,38,dim)
	u.txt("%.1f×"%zoom,1053,767,16,CREAM,u.nums)
	u.tri(Vector2(1123,761),0,GOLD,7.7)
	u.txt("N",1142,767,16,CREAM,u.nums,1)
	if map.has_point(u.mouse):
		var pt=invert(u.mouse)
		var label="X %d    Z %d"%[roundi(pt.x),roundi(pt.y)]
		if Edge.contains(Vector3(pt.x,0,pt.y)):
			var y0=w.height(pt.x,pt.y)
			var surface=w.land.marches.water_at(pt.x,pt.y) if pt.x>4096. and pt.y< -1024. else -8.
			if pt.x<.0 and pt.y>4096.:surface=w.land.ibera.water_at(pt.x,pt.y)
			if y0<surface:label+="     水深 %.0f m"%(surface-y0)
			else:
				var level=Risk.level(w,Vector3(pt.x,y0,pt.y))
				label+="     %.0f m    ·    "%y0+Risk.NAME[level]
		else:label+="     界外"
		if not (w.rescue.host>=0 and w.stays.valid_home() and w.wayhouse.built and pin_visible()):u.txt(label,798,850,15,DIM,u.cn,2)
	u.border(map.position.x,map.position.y,map.size.x,map.size.y,Color("c3ddcf72"))
	if a.bus_layer and not show_risk:
		var width=0.
		var x0=maxf(204.,105.+wide)
		var y0=767.
		for j in a.services.size():
			var line=a.services[j]
			var name=str(j+101)
			u.box(x0+width-3,y0-19,55.,29.,dim)
			u.box(x0+width+4,y0-8,12,3,a.SERVICES[j])
			u.txt(name,x0+width+21.,y0+1.,15,a.SERVICES[j],u.nums)
			width+=57.
	if show_risk:
		u.box(295,742,666,37,dim)
		u.txt("白天野外风险",313,766,15,DIM)
		for i in 5:
			var b=444.+i*99.
			var hue=Color(Risk.PAINT[i])
			u.box(b,755,10,10,hue)
			u.txt(Risk.NAME[i],b+21.,766,15,hue)

func draw(u):
	if folio.active:
		folio.draw(u)
		return
	u.box(18,21,1564,860,Color("09171cfa"))
	u.box(48,33,62,3,GOLD)
	u.txt("世 界 舆 图",48,77,28,CREAM)
	u.txt("第 %02d 天    "%w.night_count+w.time_text(),219,75,17,DIM)
	for i in TABS.size():
		tab_button(u,"wild_region_"+str(i),TABS[i],Rect2(351.+i*77.,46.,73.,44.),tab==i,KEYS[i])
	tab_button(u,"wild_local","定位",Rect2(1050.,46.,118.,44.),false,"F")
	tab_button(u,"wild_service","班车",Rect2(1187.,46.,113.,44.),a.bus_layer,"B")
	tab_button(u,"wild_topo","风险",Rect2(1309.,46.,113.,44.),show_risk,"C")
	tab_button(u,"resume","返回",Rect2(1431.,46.,121.,44.),false,"M")
	topography(u)
	badges(u)
	cartouche(u)
	info(u)
	u.txt("7  日原环线  ·  Y  学院  ·  滚轮缩放  ·  左键选址  ·  右键标点" if zoom>=3. else "7  日原环线  ·  Y  学院  ·  拖动平移  ·  右键标点  ·  双击放大",48.,850.,16,DIM)
	var extra=[]
	if w.rescue.host>=0:extra.append(["wild_job","救援","J"])
	if w.stays.valid_home():extra.append(["wild_guest","住处","H"])
	if w.wayhouse.built:extra.append(["wild_house","前哨",""])
	if pin_visible():extra.append(["wild_pin_clear","清标","Del"])
	var buttons=extra+[["wild_folio","邮册","K"],["wild_book","手艺簿","9"],["wild_log","图鉴",""],["wild_music","音乐  ·  "+w.score.title() if w.soundtrack else "音乐已关",""]]
	var start_x=1552.-buttons.size()*104.-86.
	for j in buttons.size():
		var b=buttons[j]
		tab_button(u,b[0],b[1],Rect2(start_x+104.*j,818.,184. if b[0]=="wild_music" else 98.,44.),false,b[2])
