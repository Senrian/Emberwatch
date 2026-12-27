extends SceneTree
# Isolated menu, inventory, culinary timing and transfer replay. No save,
# game world or GPU. The mock world only implements the dependencies used
# by this feature. Run as --headless --script res://tools/craft29_supper_test.gd
const Kitchen=preload("res://scripts/craft29_supper.gd")
const Food=preload("res://scripts/craft29_cookbook.gd")
const Sites=preload("res://scripts/village_sites.gd")
const Atlas=preload("res://scripts/hamlet_book.gd")
var w
var g
var h
var book
var supper
var enabled=true
var busy=false
var active=-1
var night_count=0
var sites={}
var player={"position":Vector3.ZERO}
var served={}
var cheats=[false,false,false]
var hour=16.123
var cold=73.
var health=49.
var stamina=3.
var hurt=.0
var burst=.0
var page=""
var photo={"active":false}
var binoculars=false
var hearth={"tea":{"seated":false},"trades":{"heat":0.},"hot":""}
var isles={"panel":-1,"chart":false}
var lookout={"scanning":false}
var wayhouse={"previewing":false,"built":false}
var stays={"inside":false}
var camp={"enabled":true,"d":{"hunger":.0,"thirst":.0,"bleed":false},"packs":{"timer":.0}}
var fish={"creel":3}
var reload_time=.0
var shot_time=.0
var hands
var leisure
var saves=0
var tests=0
var errors=0
var at_fire=true
var mail=Mail.new()
var rescue={"chart":false}
var viewed=1
var logtab=false

class Mail:
	var chart_open=false
	var current=0
	func visited(_i):return true

class Idle:
	func active():return false

func riding():return false
func in_battle():return false
func near_fire():return at_fire
func maxhp():return 100.
func save():saves+=1
func sound(_name,_vol,_pitch):pass
func notice(_text,_time=1.):pass
func menu(p):page=p
func fast_link(_i):return true
func open_map():page="atlas"

func test(value,note):
	tests+=1
	if value:return
	errors+=1
	if errors<=15:print("FAIL  ",note)

func _initialize():
	w=self
	g=self
	h=self
	hands=Idle.new()
	leisure=Idle.new()
	book=Atlas.new(self)
	supper=Kitchen.new(self)
	run.call_deferred()

func run():
	for id in Sites.DIRECTORY:
		sites[id]={"bench":Vector3(id,.0,.0),"info":Sites.DIRECTORY[id]}
		served[id]=night_count
		test(Food.produce(id)>=0,"source "+str(id))
	var pool=[]
	for ids in Food.PLACES:pool.append_array(ids)
	test(pool.size()==sites.size(),"single source per site")
	supper.restore({})
	var sum=0
	for i in Food.KEYS.size():
		var code=Food.KEYS[i]
		sum+=supper.amount(code)
		test(supper.amount(code)==Food.PLACES[i].size(),"migration "+code)
		test(supper.amount(code)==supper.amount(Food.FOODS[i]),"ingredient aliases "+code)
		test(supper.add(code,2) and supper.has(code,3) and supper.take(i,2),"market "+code)
		test(not supper.add(i,-1) and not supper.take(i,9999),"invalid transfer "+code)
	test(sum==sites.size(),"migrate once")
	test(not supper.add("fuel",1) and not supper.take(101,1),"unknown produce")
	test(supper.award(1).is_empty(),"same day")
	night_count+=1
	test(not supper.award(1).is_empty(),"new day")
	test(supper.award(1).is_empty(),"double collect")
	var stored=supper.state()
	supper.restore(stored)
	test(supper.state()==stored,"no repeated migration")
	at_fire=false
	supper.open()
	supper.perform()
	test(supper.stage==supper.LIST,"no stove")
	supper.close()
	at_fire=true
	supper.open()
	supper.action("supper_find_0")
	test(page=="atlas" and book.active and book.selected() in Food.PLACES[0],"route link")
	menu("")
	book.active=false
	supper.open()
	supper.table=Kitchen.Table.new(supper)
	for i in Food.DISHES.size():
		supper.action("supper_row_"+str(i))
		test(supper.selected==i,"choose "+str(i))
		var pantry=supper.stock.duplicate()
		var oldfish=fish.creel
		if i==6:supper.key(KEY_R)
		supper.key(KEY_E)
		test(supper.stage==supper.PREP,"prepare "+str(i))
		for j in 4:supper.scene_step(.033)
		supper.key(KEY_BACKSPACE)
		test(supper.stock==pantry and fish.creel==oldfish,"cancel "+str(i))
		supper.perform()
		for j in supper.recipe().cuts:
			supper.key(KEY_E)
			for k in 10:supper.scene_step(.03)
		test(supper.stage==supper.HEAT,"heat "+str(i))
		supper.key(KEY_E)
		test(supper.mistakes==1 and supper.stage==supper.HEAT,"retry "+str(i))
		for j in 104:
			supper.scene_step(.026)
			if absf(supper.meter-supper.recipe().target)<.02:break
		supper.key(KEY_ENTER)
		for k in 16:supper.scene_step(.03)
		test(supper.stage==supper.FINISH,"finish "+str(i))
		supper.action("supper_do")
		for k in 27:supper.scene_step(.03)
		test(supper.stage==supper.PLATED and supper.meals[i]==1,"plate "+str(i))
		supper.commit()
		test(supper.meals[i]==1,"no double plate "+str(i))
		for n in supper.recipe().need:
			if i==6 and n==Food.FISH:
				test(supper.stock[n]==pantry[n] and fish.creel==oldfish-1,"single creel")
			else:test(supper.stock[n]==pantry[n]-1,"consume "+str(n))
		supper.perform()
		test(supper.stage==supper.LIST,"keep "+str(i))
	supper.key(KEY_ESCAPE)
	test(supper.total()==8 and supper.known()==8 and page=="" and not supper.table,"stow")
	var final=supper.state()
	supper.restore(final)
	test(final==supper.state(),"packed persistence")
	at_fire=false
	for i in Food.DISHES.size():
		stamina=0.
		health=30.
		supper.open()
		supper.select(i)
		supper.key(KEY_SPACE)
		test(supper.benefit==i and supper.meals[i]==0 and supper.remaining>.0,"portable "+str(i))
		var before=stamina
		supper.step(2.)
		test(stamina>before or health>30.,"timed effect "+str(i))
		supper.step(300.)
		test(supper.remaining==.0 and supper.benefit<0,"expiry "+str(i))
	test(supper.total()==0 and supper.known()==8 and saves==16,"finished ledger")
	supper.restore({"v":1})
	test(supper.stock[0]==0,"empty is authoritative")
	test(not supper.can_make(),"missing ingredients")
	cheats[2]=true
	test(supper.can_make(),"unlimited mode")
	supper.restore({"v":1,"stock":[-1,0,null,"x",11],"dish":99,"time":INF})
	test(supper.stock[0]==0 and supper.stock[4]==11 and supper.remaining==.0,"malformed save")
	print("SUPPER ",tests," tests, ",errors," failures. ",saves," mock saves. ",pool.size()," sources, ",Food.DISHES.size()," meals.")
	quit(1 if errors else 0)
