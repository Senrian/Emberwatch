extends "res://tools/east29_traffic_water.gd"
# Exercises user input, persisted tasks and reward accounting without a
# world scene, disk save, GPU, keyboard hook, or dependency on frame rate.
const W=preload("res://scripts/east29_traffic_piers.gd")
var watch
var pantry=Pantry.new()
var board_ui=Board.new()

class Pantry:
	var kelp=0
	func add(key,n):
		if key!="kelp":return false
		kelp+=n
		return true
	func amount(key):return kelp if key=="kelp" else 0

class Board:
	var lines=0
	var text=[]
	var nums=null
	var cn=null
	var origin=Vector2.ZERO
	var mouse=Vector2(643.,327.)
	var AMBER=Color.ORANGE
	var GREEN=Color.GREEN
	var ASH=Color.GRAY
	var WHITE=Color.WHITE
	var dim=Color.BLACK
	var span=Rect2(9900.,4500.,3900.,1700.)
	var map=Rect2(25.,53.,1400.,640.)
	func proj(p):return map.position+(p-span.position)/span.size*map.size
	func draw_line(_a,_b,_c,_width=1.,_aa=false):lines+=1
	func draw_arc(_a,_r,_start,_end,_t,_col,_width=1.,_aa=false):lines+=1
	func draw_polyline(_pts,_c,_width=1.,_aa=false):lines+=1
	func draw_circle(_at,_r,_c,_filled=true,_width=1.,_aa=false):lines+=1
	func draw_rect(_r,_c,_fill=true,_w=1,_aa=false):lines+=1
	func draw_texture_rect_region(_t,_p,_rect):lines+=1
	func txt(s,_x,_y,_size,_c,_font=null,_alignment=0,_shaded=false):text.append(s)
	func box(_x,_y,_width,_height,_tone):lines+=1
	func bar(_x,_y,_w,_h,_amount,_tone):lines+=1

func ui_check():
	board_ui.lines=0
	board_ui.text.clear()
	b.draw(board_ui)
	check(board_ui.lines>0 and not board_ui.text.is_empty(),"operation HUD")
	b.draw_chart(board_ui,board_ui)
	check(board_ui.lines>10,"sea chart")

func ashore(id):
	w.player.position=W.work(id)+Vector3.RIGHT*2.2
	b.step(.025)
	check(b.nearby() and b.prompt()==watch.prompt(id),"find office "+str(id))
	b.interact()
	check(not b.active,"register work ashore")

func embark(id):
	w.player.position=W.pier(id)
	b.step(.04)
	check(b.nearby() and b.interact() and b.active and b.port==id,"board after dispatch")

func run_to(j,dt):
	if not b._assisted() and b.pos.distance_to(W.POSTS[j])<watch.RADIUS:return
	check(watch.seeking==j,"assigned "+str(j)+" got "+str(watch.seeking)+" "+w.notice_text)
	var init=b.pos
	var clock=.0
	var restored=false
	for k in ceili(239./dt):
		if watch.seeking<0:break
		move(dt,k)
		clock+=dt
		if k==23 and b._assisted():
			b.load_state(b.save_state())
			restored=watch.seeking==j
			check(restored,"resume waypoint "+str(j))
		if errors>12:break
	b.step(.024)
	check(b.anchored and b.pos.distance_to(W.POSTS[j])<watch.RADIUS,"route to "+str(j)+" "+str(b.pos)+" "+b._warning+" "+w.notice_text)
	if detail:print("  ",init," -> ",j," ",snappedf(clock,.1),"s remaining ",snappedf(b.pos.distance_to(W.POSTS[j]),.1),"m")

func reload_tool(j):
	var snapshot=b.save_state()
	var pct=watch.progress
	var tiller=watch.dial
	var at=watch.cursor
	b.load_state(snapshot)
	check(watch.active and watch.op==j,"reload live action")
	check(is_equal_approx(watch.progress,pct) and is_equal_approx(watch.dial,tiller),"tool position")
	check(at.distance_to(watch.cursor)<.0001,"echo targeting")

func play(j,dt):
	check(watch.available(j),"valid work "+str(j))
	check(b.interact() and watch.active and watch.op==j,"work prompt "+str(j))
	b.step(dt)
	if not watch.active:return
	ui_check()
	check(not b.chart_pick(b.hydro.xy(W.POSTS[j]),5.),"no helm over tool")
	if j in [0,3,6]:
		b.interact()
		check(not watch.active and watch.available(j),"cancel without loot")
		b.interact()
		check(watch.active,"retry without penalty")
	var at=b.pos
	var old=w.scrap
	var stage=watch.mode
	var load_seen=false
	var state_saved=false
	var saved_haul=false
	var t=.0
	for step_i in ceili(17./dt):
		if not watch.active:break
		w.buttons=[]
		if watch.progress<1.:
			var difference=watch.ideal-watch.dial
			match stage:
				0:
					if absf(difference)>.026:w.buttons=[KEY_D if difference>.0 else KEY_A]
				1:
					if absf(difference)>.036:w.buttons=[KEY_S if difference>.0 else KEY_W]
					if absf(difference)<.116:w.buttons.append(KEY_SPACE)
				2:
					var delta=watch.aim-watch.cursor
					if delta.length()<.088:b.key(KEY_SPACE)
					else:
						if absf(delta.x)>.04:w.buttons.append(KEY_D if delta.x>.0 else KEY_A)
						if absf(delta.y)>.04:w.buttons.append(KEY_S if delta.y>.0 else KEY_W)
		t+=dt
		if not state_saved and t>.47:
			reload_tool(j)
			state_saved=true
		if not saved_haul and watch.landing>.46:
			reload_tool(j)
			saved_haul=true
		b.step(dt)
		if not watch.active:break
		check(b.pos.distance_to(at)<.01 and b.speed==.0,"controls isolated")
		check(w.cam.global_position.is_finite(),"valid camera")
		if stage==0:
			load_seen=watch.art.columns.size()==3 and watch.art.columns[j].visible
		elif watch.landing>1.67:
			load_seen=watch.art.stage==j and watch.art.hanging.position.y>1.
			var tracker=watch.art.line.transform*Vector3.DOWN
			var anchor=watch.art.hanging.transform*(UP*(.647 if stage==1 else .774))
			check(anchor.distance_to(tracker)<.006,"winch rope fixed to hook "+str(anchor)+" / "+str(tracker)+" / "+str(watch.art.line.transform))
			ui_check()
	w.buttons=[]
	if detail:print(W.LABELS[j]," action ",snappedf(t,.1)," s ",w.notice_text)
	check(load_seen,"visible recovered object "+str(j))
	check(state_saved and saved_haul and not watch.active and not watch.available(j),"completed "+str(j))
	check(w.scrap-old==[18,0,76][stage],"reward once")
	b.load_state(b.save_state())
	check(not watch.available(j),"no duplicated pickup")
	ui_check()

func roundtrip(id):
	b._set_course(id)
	for i in 9600:
		if b.destination<0:break
		move(.06,i)
	b.interact()
	check(not b.active and b.port==id,"disembark after servicing "+str(id))

func drift():
	board(231)
	var sample=Vector3(11910.,-8.,5840.)
	var flow=watch.tide(sample,28.)
	check(flow.length()>.13 and flow.length()<1.5,"open creek")
	check((flow+watch.tide(sample,28.+watch.PERIOD*.5)).length()<.001,"tidal reversal")
	b.pos=sample
	b.speed=7.6
	b.reef=.7
	b.yaw=PI
	b.anchored=false
	b._clock=28.
	b._sail(.1)
	check(absf(b.pos.x-sample.x)>.008,"manual hull set")
	check(watch.drift(b,true)==Vector3.ZERO,"course compensation")
	check(watch.tide(b.BERTHS[210],9.)==Vector3.ZERO,"old fishing lane")
	b.speed=.0
	b.anchored=true
	var saved=b.pos
	b.step(.081)
	check(b.pos==saved,"anchor holds")

func complete(dt):
	reset(231)
	ashore(231)
	b.load_state(b.save_state())
	check(watch.preferred==0 and watch.assignment==0,"patrol board")
	embark(231)
	check(not b.chart_pick(b.hydro.xy(W.POSTS[7]),8.),"unrevealed contacts hidden")
	for j in 3:
		b.key(KEY_7)
		run_to(j,dt)
		play(j,dt)
		check(j in watch.bearings and watch.available(j+6),"fix unlocks recovery")
	for j in [6,7,8]:
		check(b.chart_pick(b.hydro.xy(W.POSTS[j]),6.),"chart selection")
		run_to(j,dt)
		play(j,dt)
	check(watch.archive.size()==3,"collection complete")
	roundtrip(232)
	ashore(232)
	embark(232)
	var previous=pantry.kelp
	for j in [3,4,5]:
		b.key(KEY_7)
		run_to(j,dt)
		play(j,dt)
	b.key(KEY_7)
	check(b.destination==232,"full shift leads home")
	roundtrip(232)
	check(watch.baskets==3 and watch.value>=86 and watch.value<=105,"basket quality")
	var payout=watch.value
	var before=w.scrap
	ashore(232)
	check(watch.baskets==0 and watch.value==0 and w.scrap==before+payout and pantry.kelp==previous+3,"exchange for parts and ingredients")
	b.load_state(b.save_state())
	ashore(232)
	check(w.scrap==before+payout and pantry.kelp==previous+3,"no duplicate settlement")
	w.night_count+=1
	b.step(.013)
	check(watch.available(0) and watch.available(5) and not watch.available(7),"day reset keeps archives")
	b.load_state({"harbour":{"archive":[-3,99,7,7,"x"],"op":55,"seeking":222,"baskets":999,"value":9999}})
	check(not watch.active and watch.baskets==watch.CAP and watch.archive==[7],"bad data contained")

func run():
	root.add_child(w)
	w.setup()
	w.hamlets.supper=pantry
	b=w.boat
	fish=w.fish
	watch=b.watch
	for path in b.basin.SECTIONS:b.basin.books[path]=load(path)
	watch.art.parts=load(watch.art.SOURCE)
	b.cutter.backdrop=load(b.cutter.CREW)
	b.flotilla.bundle=load(b.flotilla.SOURCE)
	for p in W.PENS:
		for x in [-6.,6.]:
			for z in [-8.,8.]:check(b._depth(p+Vector3(x,.0,z))>4.,"oyster lines afloat")
	for j in W.POSTS.size():
		var p=W.POSTS[j]
		check(b.hydro.safe(p) and b._depth(p)>4.1,"service point safe "+str(j))
		for yaw in 16:check(b._hull_clear(p,TAU*yaw/16.),"turning room")
	drift()
	for dt in ([.016,.033,.063,.094] if long else [.05]):
		complete(dt)
		if errors>12:break
	print("Cooperative regression ",checks," checks, ",errors," errors")
	w.free()
	b=null
	fish=null
	watch=null
	quit(1 if errors else 0)
