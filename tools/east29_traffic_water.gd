extends SceneTree
# Standalone coastal regression. Uses the actual boat controller, fish art,
# creel accounting and both elevation surveys. Does not load a save or game.
const Hydro=preload("res://scripts/east29_traffic_hydro.gd")
const Sailing=preload("res://scripts/sailing.gd")
const Angling=preload("res://scripts/angling.gd")
const Survey=preload("res://tools/east29_traffic_hydro.gd").Survey
const Kit=preload("res://scripts/kit.gd")
const Isles=preload("res://scripts/light_isles.gd")
const UP=Vector3.UP

class Mock:
	extends Node3D
	var g:Node3D=self
	var root:Node3D=self
	var cam=Camera3D.new()
	var player=CharacterBody3D.new()
	var page=""
	var hamlets={}
	var arms=Node3D.new()
	var torch=Node3D.new()
	var clock_s=.0
	var hour=16.
	var day=1
	var night_count=1
	var buttons=[]
	var testing=true
	var camp={"enabled":true,"packs":{"timer":.0},"d":{"food":21}}
	var flight={"active":false}
	var wildlife={"riding":false}
	var rivers=null
	var weather={"wet":.0}
	var land={"night":.0}
	var isles={"cfg":{"mooring_m":14.5,"wake_intensity":.23},"race":{"gate":-1}}
	var display={"fleet_m":484.}
	var east={"atlas":{"destination":-1}}
	var selected=0
	var barrel=[]
	var enabled=true
	var ads=false
	var building=false
	var binoculars=false
	var burst=0
	var reload_time=.0
	var rise=.0
	var yaw=.0
	var pitch=.0
	var sens=.85
	var msg_time=.0
	var notice_text=""
	var scrap=90
	var hurt=.0
	var xp=0
	var kits=1
	var k
	var places
	var survey
	var hidden_bar=Vector3.INF
	var shoal_size=.0
	var floating=Vector3.INF
	var radius=.0
	var boat
	var fish
	func amount(_key):return 0
	func setup():
		hamlets={"supper":self}
		add_child(player)
		add_child(cam)
		add_child(arms)
		add_child(torch)
		k=Kit.new(self)
		survey=Survey.new()
		boat=Sailing.new(self,self)
		fish=Angling.new(self)
		places={"k":k}
		fish.rng.seed=9527
	func update_cam():
		cam.global_position=player.position+Vector3.UP*1.673
		cam.rotation=Vector3(pitch,yaw,.0)
	func ray(a,f,distance):
		if radius<=.0:return {}
		var v=floating+Vector3.UP*1.172-a
		var span=f.dot(v)
		var r2=v.length_squared()-span*span
		if r2>radius*radius or span<.0:return {}
		var entry=maxf(.0,span-sqrt(radius*radius-r2))
		if entry>distance:return {}
		return {"position":a+f*entry,"normal":-f}
	func height(x,z):
		if shoal_size>.0 and Vector2(hidden_bar.x-x,hidden_bar.z-z).length_squared()<shoal_size*shoal_size:return -8.12
		return survey.height(x,z)
	func down(code):return code in buttons
	func warning(_text):pass
	func notice(text,_seconds=2.):notice_text=text
	func sound(_voice,_db=0.,_pitch=1.):pass
	func points(amount):xp+=amount
	func save():pass
	func site_name(i):return str(i)

var w=Mock.new()
var b
var fish
var checks=0
var errors=0
var detail=false
var long=false

func check(t,msg):
	checks+=1
	if t:return
	if errors<13:print("FAIL ",msg)
	errors+=1

func _initialize():
	detail="--detail" in OS.get_cmdline_user_args()
	long="--long" in OS.get_cmdline_user_args()
	run.call_deferred()

func reset(site):
	w.buttons.clear()
	b.load_state({})
	fish.load_state({})
	w.player.position=b.BERTHS[site]+Vector3(-5.,1.67,.0)
	w.east.atlas.destination=-1
	w.selected=0
	b.step(.033)
	check(b.nearby(),"walk to pier "+str(site))
	check(fish.near()==site,"cast point "+str(site))
	check(b.prompt().contains("渔艇")== (site in Hydro.LOOP),"correct berth prompt")

func board(site):
	reset(site)
	check(b.interact() and b.active,"board "+str(site))
	check(b.port==site and not w.arms.visible,"embark "+str(site))
	check(b.fleet[site].global_position.distance_to(b.BERTHS[site])<.21,"mooring position")
	check(fish.near()==-1,"no fishing during voyage")
	b.key(KEY_V)
	b.step(.03)
	if site in Hydro.LOOP:
		check(b.cutter.pilot.hands.mount.visible and b.echo.panel.visible,"gloved helm and live sonar")
	check(b.deck_view and w.cam.global_position.distance_to(b.pos)<6.,"wheelhouse view")
	b.key(KEY_V)
	b.step(.03)

func move(dt,j):
	if j%59==0:
		b.step(dt)
		check(w.cam.global_position.is_finite() and b.fleet[b.port].global_position.distance_to(b.pos)<.3,"view and hull live")
	else:
		b._clock+=dt
		b._sail(dt)
	check(b.depth>=b.DRAFT,"keel")
	check(b.pos.is_finite() and b.speed<19.,"stable hull")

func voyage(a,z,dt,reload_at):
	board(a)
	if a in Hydro.LOOP and z in Hydro.LOOP:
		w.east.atlas.destination=z
		b.key(KEY_Q)
	elif a in b.LAKE:
		w.selected=z
		b.key(KEY_Q)
	else:b._set_course(z)
	check(b.destination==z,"autopilot %d → %d"%[a,z])
	var before=b.distance
	var initial=b.pos
	var mark=b._gap(initial,b.BERTHS[z])*reload_at
	var reloaded=false
	var seconds=.0
	var shallow=INF
	for j in ceili(780./dt):
		if b.destination<0:break
		if not reloaded and b.distance-before>=mark:
			b.load_state(b.save_state())
			check(b.active and b.destination==z,"reload course %d → %d"%[a,z])
			reloaded=true
		move(dt,j)
		seconds+=dt
		shallow=minf(shallow,b.depth)
		if b._alert>0 or errors>9:break
	if detail:print(a," → ",z," ",snappedf(seconds,.1),"s depth ",snappedf(shallow,.1),"m ",w.notice_text)
	check(b.anchored and b.destination==-1 and b._gap(b.pos,b.BERTHS[z])<6.2,"arrive %d to %d at %s delta %.1f %s %s"%[a,z,b.pos,b._gap(b.pos,b.BERTHS[z]),w.notice_text,b._warning])
	check(reloaded,"save during voyage")
	b.interact()
	check(not b.active and b.port==z and w.arms.visible,"moored in destination")
	check(fish.near()==z,"pier after mooring")

func rod(site,offset):
	reset(site)
	w.player.position+=Hydro.out(site)*offset
	fish.start_cast()
	check(fish.active and fish.stage==1,"rod cast inland")
	check(w.height(fish.cast_here.x,fish.cast_here.z)<-8.7,"aim in water")
	for j in 311:
		fish.step(.033)
		if fish.stage==3:break
	check(fish.stage==3,"bite")
	w.buttons=[KEY_SPACE]
	fish.step(.02)
	check(fish.stage==4,"hook")
	for j in 430:
		if fish.line_tension>.716:w.buttons=[]
		elif fish.line_tension<.329:w.buttons=[KEY_SPACE]
		fish.step(.033)
		if fish.stage!=4:break
	check(fish.stage==5 and fish.creel==1 and fish.landed==1,"rod landing")
	if site in Hydro.LOOP:check(fish.grips.hands.mount.visible,"grip and crank")
	check(fish.art.model[fish.species].visible and fish.fish.position.is_finite(),"fish skin")
	fish.load_state(fish.save_state())
	check(fish.market_rows()[0].name==fish.CATCH[fish.species],"retain species")
	check(absf(fish.market_rows()[0].kg-fish.award)<.001,"retain weight")
	w.buttons=[]

func market():
	fish.load_state({"fresh":3,"landed":5,"records":{"黑鲷":2.31}})
	check(fish.market_rows().size()==3 and fish.market_rows()[0].name=="鲜鱼","old fish count")
	check(fish.sell(-1)==0 and fish.sell(3)==0,"invalid sale")
	check(fish.sell(1)==5 and fish.creel==2,"anonymous sale")
	for i in fish.CATCH.size():check(fish.keep(i,fish.WEIGHT[i]),"add named fish")
	fish.creel-=1
	check(fish.market_rows()[0].name=="鲜鱼" and fish.creel==10,"pantry removes one old fish")
	var sale=fish.market_rows()[4]
	var scrap=w.scrap
	check(sale.name=="黄花鱼" and sale.price==fish.sell(4) and w.scrap==scrap,"one priced sale, external settlement")
	check(fish.market_rows()[4].name=="花鲈","sale only removes selected item")
	fish.load_state(JSON.parse_string(JSON.stringify(fish.save_state())))
	check(fish.creel==9 and fish.market_rows()[4].name=="花鲈","JSON roundtrip")
	var food=w.camp.d.food
	check(fish.cook()==18 and w.camp.d.food==food+18 and fish.creel==0,"cook remaining fish")
	fish.load_state({"fresh":2,"haul":[[-42,34],["bad"]]})
	check(fish.creel==2 and fish.sell(0)==5,"missing detail repaired")
	fish.load_state({})
	for j in 12:fish.keep(0,.77)
	check(not fish.keep(1,1.) and fish.creel==12,"capacity")

func vendors():
	var counter=preload("res://scripts/east29_trade.gd").new({"east":w.east,"w":w,"g":w,"fruit":{}})
	w.page="eastshop"
	for row in [{"kind":"mart"},{"kind":"noodle"},{"kind":"stall","booth":1},{"kind":"stall","booth":5}]:
		fish.load_state({})
		fish.keep(8,.994)
		fish.keep(7,1.348)
		fish.keep(6,.739)
		counter.place=row
		counter.choose(1)
		check(counter.rows.size()==3 and counter.rows[1]=="creel/1","all individual catches listed")
		counter.cursor=1
		var pay=fish.market_rows()[1].price
		check(counter.title("creel/1").contains("黑鲷") and counter.offer("creel/1")==pay,"counter quote")
		var scrap=w.scrap
		var old=counter.turnover
		counter.confirm()
		check(fish.creel==2 and fish.market_rows()[1].name=="鲻鱼","retain adjoining catches")
		check(w.scrap==scrap+pay and counter.turnover==old+pay,"settled once")
		counter.confirm()
		counter.confirm()
		check(fish.creel==0 and counter.rows.is_empty(),"empty after final sale")
		old=w.scrap
		counter.confirm()
		check(w.scrap==old,"empty counter cannot pay")
	w.page=""

func nets(site):
	board(site)
	b.key(KEY_F)
	var nets=b.fishery
	var location=nets.seeking
	check(location>=0,"lock nearby school")
	for j in 1109:
		if nets.seeking<0:break
		move(.05,j)
		if j==63:
			b.load_state(b.save_state())
			check(location==nets.seeking,"resume fish finder")
	check(b.anchored and nets.seeking<0,"hold by yellow marker")
	b.key(KEY_F)
	check(nets.active and nets.source==location,"release net")
	for j in 560:
		if not nets.active:break
		if nets.pressure>.679:w.buttons=[]
		elif nets.pressure<.31:w.buttons=[KEY_SPACE]
		b.step(.032)
		if j==127:
			var previous=nets.brought
			var snapshot=b.save_state()
			b.load_state(snapshot)
			check(nets.active and absf(nets.brought-previous)<.0001,"winch survives save")
		if j==216:check(nets.fish[0].visible,"fish visible in hauled net")
		if j==87:check(nets.lines.visible and nets.floats[0].visible,"mesh paid off")
	w.buttons=[]
	check(not nets.fish[0].visible,"stowed catch")
	check(not nets.active and fish.creel>=2 and location in nets.taken,"harvest "+str(site)+" "+w.notice_text)
	var snapshot=b.save_state()
	b.load_state(snapshot)
	check(nets.nearest(b)!=location,"no double harvest")
	w.night_count+=1
	b.step(.03)
	check(nets.nearest(b)==location,"school recovers next day")
	b.key(KEY_G)
	check(b.destination==site,"return to home berth")
	for j in 1109:
		if b.destination<0:break
		move(.05,j)
	check(b.anchored and b._gap(b.pos,b.BERTHS[site])<6.2,"home")

func freight(i,quick=false):
	var flotilla=b.flotilla
	var row=flotilla.RAFTS[i]
	board(row.id)
	b.key(KEY_4)
	check(flotilla.seeking==i,"selected nearest raft")
	for j in 1171:
		if flotilla.seeking<0:break
		move(.045,j)
		if j==63:
			b.load_state(b.save_state())
			check(flotilla.seeking==i,"resume restock")
	check(b.anchored and b._gap(b.pos,row.p)<flotilla.ARRIVE,"moored by raft "+str(i)+" "+str(b.pos))
	check(b.interact() and flotilla.dialog==i,"trader")
	b.step(.03)
	var old=w.camp.d.food
	var scrap=w.scrap
	fish.keep(7,1.433)
	fish.keep(0,.264)
	b.key(KEY_1)
	check(fish.creel==1 and fish.haul[0][0]==7 and w.scrap>scrap and w.camp.d.food==old+2,"cheapest supplies")
	b.key(KEY_2)
	check(flotilla.dialog<0 and flotilla.cargo==i and b.destination==row.bound,"refrigerated freight")
	scrap=w.scrap
	var minimum=INF
	if quick:w.buttons=[KEY_SHIFT]
	for j in 9000:
		if b.destination<0:break
		move(.05,j)
		if j%59!=0:flotilla.step(b,.05)
		minimum=minf(minimum,b.depth)
		if j==759:
			var now=flotilla.left
			b.load_state(b.save_state())
			check(i==flotilla.cargo and absf(flotilla.left-now)<.001,"retain cold chain")
	if detail:print("freight ",row.name," ",b.pos," ",snappedf(minimum,.1)," m, ",snappedf(flotilla.left,.1)," s remaining ratio ",flotilla.left/flotilla.allowance)
	check(b.anchored and b._gap(b.pos,b.BERTHS[row.bound])<6.6,"complete freight "+str(i)+" "+str(b.pos))
	check(flotilla.cargo==i and flotilla.left>.0,"on time")
	b.interact()
	w.buttons=[]
	check(w.scrap-scrap==30+(54 if quick else 35),"freight grade with discovery bonus")
	check(not b.active and flotilla.cargo<0 and i in flotilla.signed and w.scrap>=scrap+35,"ice accepted")
	var snapshot=b.save_state()
	b.load_state(snapshot)
	check(i in flotilla.signed,"one sale per raft per day")
	check(flotilla.best.has(str(i)) and flotilla.best[str(i)]>10.,"record crossing")

func diversion(layer):
	board(210)
	b.key(KEY_3)
	for i in 520:move(.05,i)
	var before=b.pos
	var aim=before+b._forward(b.yaw)*92.
	var successful=b.echo.corrected
	var closest=INF
	var min_keel=INF
	if layer==0:
		w.hidden_bar=aim
		w.shoal_size=8.
	else:
		w.floating=aim
		w.radius=7.21 if layer==1 else 43.
	for i in 560:
		move(.04,i)
		closest=minf(closest,b._gap(aim,b.pos))
		min_keel=minf(min_keel,b.depth)
		if b.anchored:break
	if detail:print("hidden obstacle ",layer," closest ",closest," m, depth ",min_keel," m")
	if layer==2:
		check(b.anchored and not b._assisted() and closest>w.radius+4.34,"brake for blocked passage")
	else:
		check(b.echo.corrected>successful and b.destination==221,"obstacle correction")
		check(closest>=12.28 and b._gap(before,b.pos)>135.,"adequate lateral clearance")
	w.shoal_size=.0
	w.radius=.0

func safeguards():
	board(210)
	for group in [b.hydro.gates[3],b.hydro.gates[4],b.hydro.gates[5],b.hydro.gates[6]]:
		var side=Vector2(-group.f.y,group.f.x)
		var post=group.a+group.f*group.gap+side*group.edge
		check(not b.hydro.clear_of_piers(Vector3(post.x,-8.,post.y)),"pier footprint")
	var guide=b.hydro.Soundings
	for row in guide.RAFTS:
		check(not b._hull_clear(row.p,.0),"avoid floating pens")
		check(b._hull_clear(guide.buoy(row),.0),"clear approach")
	for post in guide.TOWERS:check(not b.hydro.clear_of_piers(Vector3(post.x,-8.,post.y)),"turbine")
	for ship in guide.MOORINGS:check(not b.hydro.clear_of_piers(Vector3(ship.x,-8.,ship.y)),"moored ship")
	check(not b.hydro.clear_of_piers(Vector3(8850.,-8.,2356.)),"freighter footprint")
	check(not b.hydro.clear_of_piers(Vector3(8870.,-8.,2521.)),"concrete quay")
	for i in Hydro.LOOP.size():
		board(Hydro.LOOP[i])
		b.key(KEY_Q)
		check(b.destination==Hydro.LOOP[(i+1)%Hydro.LOOP.size()],"default navigation")
		b.key(KEY_Q)
		check(not b._assisted(),"manual steering")
		w.east.atlas.destination=Hydro.LOOP[(i+2)%Hydro.LOOP.size()]
		b.key(KEY_Q)
		check(b.destination==w.east.atlas.destination,"map course")
		w.east.atlas.destination=Hydro.LOOP[(i+1)%Hydro.LOOP.size()]
		b.step(.022)
		check(b.destination==w.east.atlas.destination,"reroute")
		w.buttons=[KEY_S]
		b.step(.048)
		check(not b._assisted(),"manual abort")
		w.buttons=[]
	board(210)
	b.key(KEY_2)
	check(b.destination==219,"direct port key")
	b.key(KEY_3)
	check(b.destination==221,"direct port swap")
	for hotkey in Hydro.KEYS:
		var target=Hydro.KEYS[hotkey]
		if target==210:continue
		b.key(KEY_0+hotkey)
		check(b.destination==target,"hotkey "+str(hotkey))
	for n in Hydro.W.SITES:
		check(b.chart_pick(b.hydro.xy(b.BERTHS[n]),5.) and b.destination==n,"clicked quay")
		for rect in Hydro.W.area(n):
			check(not b.hydro.moorings.clear(rect.get_center()),"block under deck")
	for p in Hydro.W.PENS:check(not b._hull_clear(p,.0),"oyster longlines")
	check(not b.chart_pick(Vector2(2.,3.),3.),"unmarked map water")
	check(b.chart_pick(b.hydro.xy(b.flotilla.RAFTS[0].p),3.) and b.flotilla.seeking==0,"click ice")
	check(b.chart_pick(b.hydro.xy(b.Nets.GROUND[0][1]),3.) and b.fishery.seeking==0,"click fishing ground")
	b.load_state({"port":4,"active":true,"position":b.BERTHS[4],"destination":17})
	check(b.active and b.destination==17 and not b.motor(),"legacy pilot can load without seasonal flags")
	b.load_state({"port":219,"active":true,"position":Vector3.INF})
	check(b.pos==b.BERTHS[219],"invalid position reset")

func run():
	root.add_child(w)
	w.setup()
	b=w.boat
	fish=w.fish
	check(b.fleet.size()==8+Hydro.LOOP.size() and fish.art.model.size()==9,"full coast setup")
	market()
	vendors()
	safeguards()
	for layer in 3:diversion(layer)
	for i in b.flotilla.RAFTS.size():freight(i,i==2)
	if long:
		for i in b.flotilla.RAFTS.size():freight(i,true)
	for i in Hydro.LOOP:
		for d in [-30.,-15.,.0,4.77]:rod(i,d)
		nets(i)
	for i in [4,7,16,17,18,101,102,103]:rod(i,.0)
	voyage(4,17,.05,.33)
	voyage(7,102,.05,.42)
	for dt in ([.016,.033,.05,.094] if long else [.05]):
		for a in Hydro.LOOP:
			for z in Hydro.LOOP:
				if a!=z:voyage(a,z,dt,.481)
	if long:
		var ports=b.SEA+Isles.BERTHS.keys()
		for a in ports:
			for z in ports:
				if a!=z:voyage(a,z,.05,.38)
	print("Coastal regression ",checks," checks, ",errors," errors")
	w.free()
	b=null
	fish=null
	quit(1 if errors else 0)
