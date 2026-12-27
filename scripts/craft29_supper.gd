extends RefCounted
# Regional dishes travel separately from field rations. Ingredients stay in
# the larder until the final plate reaches the table, then one ready portion
# is saved immediately. Neither the camera nor a half-prepared dish is saved.
const Book=preload("res://scripts/craft29_cookbook.gd")
const MealUI=preload("res://scripts/craft29_supper_ui.gd")
const Table=preload("res://scripts/craft29_supper_table.gd")
const DISHES=Book.DISHES
const FOODS=Book.FOODS
enum { LIST, PREP, HEAT, FINISH, PLATED }
var h
var w
var g
var ui
var table=null
var stock=[]
var meals=[]
var cooked=[]
var given={}
var benefit=-1
var remaining=.0
var selected=0
var stage=LIST
var gathering=false
var oven=""
var elapsed=.0
var phase=.0
var pulse=0.
var meter=0.
var strikes=0
var mistakes=0
var hint=""
var message_time=.0
var routes=[]
var light=.0
var opened=false

func _init(host):
	h=host
	w=h.w
	g=w.g
	stock=counts([],FOODS.size())
	meals=counts([],DISHES.size())
	cooked=counts([],DISHES.size())
	ui=MealUI.new()

func counts(entries,n):
	var result=[]
	result.resize(n)
	result.fill(0)
	if entries is Array:
		for i in mini(n,entries.size()):
			if entries[i] is int or entries[i] is float:result[i]=clampi(int(entries[i]),0,999999)
	return result

func state():
	return {"v":1,"stock":stock.duplicate(),"ready":meals.duplicate(),"cooked":cooked.duplicate(),
		"given":given.duplicate(),"dish":benefit,"time":remaining,"cursor":selected}

func restore(data):
	stop()
	var old=not data is Dictionary or data.is_empty()
	var d={} if old else data
	stock=counts(d.get("stock",[]),FOODS.size())
	meals=counts(d.get("ready",[]),DISHES.size())
	cooked=counts(d.get("cooked",[]),DISHES.size())
	given.clear()
	var ledger=d.get("given",{})
	if ledger is Dictionary:
		for key in ledger:
			if not (key is int or key is float or key is String):continue
			if not (ledger[key] is int or ledger[key] is float):continue
			if Book.produce(int(key))>=0:given[int(key)]=int(ledger[key])
	if old:
		# One ingredient per already stamped workshop for pre-kitchen saves.
		# From here on, a saved (even completely empty) bag is authoritative.
		for id in h.served:
			var kind=Book.produce(id)
			if kind<0:continue
			stock[kind]+=1
			given[id]=int(h.served[id])
	var dish=d.get("dish",-1)
	var secs=d.get("time",.0)
	var cursor=d.get("cursor",0)
	selected=clampi(int(cursor),0,DISHES.size()-1) if cursor is int or cursor is float else 0
	benefit=int(dish) if dish is int or dish is float else -1
	remaining=.0
	if benefit>=0 and benefit<DISHES.size() and (secs is float or secs is int) and is_finite(float(secs)):
		remaining=clampf(float(secs),.0,DISHES[benefit].length)
	if remaining<=.0:benefit=-1

# Optional market/garden bridge. Inventory changes are atomic. The caller
# saves once it has also applied the crop harvest or transaction cost.
func amount(key):
	var i=Book.ingredient(key)
	return stock[i] if i>=0 else 0

func has(key,qty=1):
	return qty is int and qty>0 and amount(key)>=qty

func add(key,qty=1):
	var i=Book.ingredient(key)
	if i<0 or not qty is int or qty<=0 or qty>999999-stock[i]:return false
	stock[i]+=qty
	return true

func take(key,qty=1):
	if not has(key,qty):return false
	stock[Book.ingredient(key)]-=qty
	return true

func award(id):
	var kind=Book.produce(id)
	if kind<0 or given.get(id,-1)==w.night_count:return ""
	if not add(kind):return ""
	given[id]=w.night_count
	return FOODS[kind]+" ×1"

func total():
	var amount=0
	for n in meals:amount+=n
	return amount

func known():
	var count=0
	for n in cooked:
		if n>0:count+=1
	return count

func step(dt):
	if remaining<=0. or benefit<0 or not w.enabled or dt<=.0:return
	var recipe=DISHES[benefit]
	var tick=minf(dt,remaining)
	remaining=maxf(.0,remaining-tick)
	if remaining<=.0:benefit=-1
	if recipe.pace>.0:
		g.stamina=minf(100.,g.stamina+recipe.pace*tick)
	elif g.hurt<=.0 and g.health>.0 and (not g.camp.enabled or not g.camp.d.bleed):
		g.health=minf(g.maxhp(),g.health+recipe.heal*tick)

func kitchen():
	if w.get("east"):
		var local=w.east.kitchen()
		if local!="":return local
	if w.near_fire():return "野外营火"
	if w.hearth.hot=="fire":return "雪松镇炉火"
	if w.stays.inside and w.stays._focus()=="fire":return w.stays.nearest.title
	if w.wayhouse.built and w.wayhouse._look()=="tea":return "驿屋炉台"
	if h.active>=0 and h.sites.has(h.active):
		var s=h.sites[h.active]
		if s.info[4] in ["茶屋","面坊"] and h.available():return s.info[0]
	return ""

func alternate(i):
	if i==Book.FISH:return w.fish.creel
	return 0

func choice():
	for i in recipe().need:
		if i==Book.FISH and alternate(i)>0:return i
	return -1

func available(i):
	if gathering and i==choice():return alternate(i)
	return stock[i]

func recipe():
	return DISHES[selected]

func can_make():
	if g.cheats[2]:return true
	for i in recipe().need:
		if available(i)<1:return false
	return true

func open():
	if opened:return true
	if not w.enabled or g.page!="" or h.busy or h.leisure.active() or w.riding() or w.in_battle():return true
	if w.photo.active or w.binoculars or w.hearth.tea.seated or w.isles.panel>=0 or w.lookout.scanning or w.wayhouse.previewing:
		g.notice("先放下手里的东西，再打开饭盒")
		return true
	if g.camp.packs.timer>.0 or g.reload_time>.0 or g.shot_time>.0 or g.hurt>.0:
		g.notice("腾出双手后再打开饭盒")
		return true
	if h.hands.active():h.hands.stop()
	oven=kitchen()
	opened=true
	elapsed=.0
	gathering=false
	hint=""
	message_time=.0
	light=.0
	show(LIST)
	locate()
	g.burst=0
	g.menu("supper")
	g.sound("click",-13,.819)
	if DisplayServer.get_name()!="headless":table=Table.new(self)
	return true

func stop():
	opened=false
	if table:
		table.stop()
		table=null
	show(LIST)
	gathering=false
	oven=""
	routes.clear()

func close():
	stop()
	if g.page=="supper":g.menu("")

func locate():
	routes.clear()
	for pool in Book.PLACES:
		var target=-1
		var distance=INF
		for id in pool:
			if not h.sites.has(id):continue
			var cost=g.player.position.distance_to(h.sites[id].bench)
			if not h.book.reachable(id):cost+=4800.
			if h.served.get(id,-1)==w.night_count:cost+=24000.
			if cost<distance:
				target=id
				distance=cost
		routes.append(target)

func find(i):
	if not opened or stage!=LIST or i<0 or i>=routes.size() or not recipe().need.has(i):return
	var id=routes[i]
	if id<0:return
	for chapter in h.book.PAGES.size():
		var index=h.book.PAGES[chapter][1].find(id)
		if index<0:continue
		stop()
		w.open_map()
		h.book.open()
		h.book.chapter=chapter
		h.book.index=index
		return

func say(text):
	hint=text
	message_time=2.81

func show(next):
	stage=next
	phase=.0
	pulse=.0
	meter=.0
	mistakes=0
	strikes=0
	message_time=.0

func select(i):
	if stage!=LIST or i<0 or i>=DISHES.size():return
	selected=i
	gathering=false
	show(LIST)
	g.sound("click",-16,.956)

func tolerance():
	return .129+minf(.142,mistakes*.048)

func fire():
	if oven.is_empty():
		say("去营火、客房炉边，或向面坊和茶屋借炉。")
		return
	if not can_make():
		var alt=choice()
		if alt>=0 and not gathering and stock[alt]==0:say("按 R 确认改用随身鲜货。")
		else:say("点食材产地，查看能帮忙的工坊。")
		return
	show(PREP)
	g.sound("place",-14,.789)

func perform():
	if pulse>.0:return
	match stage:
		LIST:fire()
		PREP:
			strikes+=1
			pulse=.282
			g.sound("load",-14,.813+.076*strikes)
		HEAT:
			if absf(meter-recipe().target)>tolerance():
				mistakes+=1
				say("锅还没热透，再等等。" if meter<recipe().target else "火旺了，等指针回到绿区。")
				pulse=.174
				g.sound("click",-14,.717)
				return
			show(FINISH)
			pulse=.414
			g.sound("metal",-16,.914)
		FINISH:
			if strikes>0:return
			strikes=1
			pulse=.378
			g.sound("place",-13,.978)
		PLATED:show(LIST)

func commit():
	if stage!=FINISH or strikes!=1 or pulse>.0:return
	if oven.is_empty() or not can_make():
		show(LIST)
		say("原料不足，已收起炊具。")
		return
	if not g.cheats[2]:
		var special=choice() if gathering else -1
		for i in recipe().need:
			if i==special and i==Book.FISH:w.fish.creel-=1
			else:stock[i]-=1
	meals[selected]+=1
	cooked[selected]+=1
	gathering=false
	show(PLATED)
	pulse=.289
	g.sound("ping",-11,1.21)
	g.save()

func eat():
	if stage not in [LIST,PLATED] or pulse>.0:return
	if meals[selected]<1:
		say("饭盒里还没有这道菜。")
		return
	var dish=recipe()
	meals[selected]-=1
	benefit=selected
	remaining=float(dish.length)
	if g.camp.enabled:
		g.camp.d.hunger=minf(100.,g.camp.d.hunger+dish.full)
		g.camp.d.thirst=minf(100.,g.camp.d.thirst+dish.water)
	g.stamina=minf(100.,g.stamina+dish.energy)
	if dish.warm>0:
		w.cold=.0
		w.hearth.trades.heat=maxf(float(dish.warm),w.hearth.trades.heat)
	g.sound("ping",-12,.82)
	g.save()
	close()
	g.notice(dish.name+"    /    "+Book.effect(dish),3.21)

func toggle():
	if stage!=LIST or g.cheats[2] or choice()<0:return
	gathering=not gathering
	message_time=.0
	g.sound("click",-16,.934)

func scene_step(dt):
	if not opened:return
	if not w.enabled or g.page!="supper":
		stop()
		return
	var d=clampf(dt,.0,.123)
	elapsed+=d
	phase+=d
	pulse=maxf(.0,pulse-d)
	message_time=maxf(.0,message_time-d)
	light=move_toward(light,1. if stage in [HEAT,FINISH] else .0,d*2.61)
	if stage==PREP and strikes>=recipe().cuts and pulse<=.0:
		show(HEAT)
		g.sound("load",-16,.612)
	if stage==HEAT:meter=pingpong(phase/recipe().heat,1.)
	if stage==FINISH and strikes==1 and pulse<=.0:commit()
	if table:table.step(self,d)

func action(s):
	if not opened or not s.begins_with("supper_"):return false
	match s:
		"supper_close":close()
		"supper_do":perform()
		"supper_eat":eat()
		"supper_alt":toggle()
		"supper_back":show(LIST)
		_:
			if s.begins_with("supper_row_"):select(int(s.get_slice("_",2)))
			elif s.begins_with("supper_find_"):find(int(s.get_slice("_",2)))
	return true

func key(code):
	if not opened:return false
	match code:
		KEY_ESCAPE,KEY_0:close()
		KEY_ENTER,KEY_KP_ENTER,KEY_E:perform()
		KEY_UP,KEY_W:select(posmod(selected-1,DISHES.size()))
		KEY_DOWN,KEY_S:select(posmod(selected+1,DISHES.size()))
		KEY_LEFT:find(recipe().need[0])
		KEY_RIGHT:find(recipe().need[1])
		KEY_F:
			if recipe().need.size()>2:find(recipe().need[2])
		KEY_R:toggle()
		KEY_BACKSPACE:show(LIST)
		KEY_SPACE:eat()
	return true

func draw(u):
	if opened:ui.draw(self,u)
