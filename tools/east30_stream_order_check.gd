extends SceneTree
# Small deterministic checks without loading the open world or a save.
const Loader=preload("res://scripts/east29_stream.gd")
const Orders=preload("res://scripts/east30_weigh.gd")
var n=0
var failed=0
var items={}
var hold=true
var sound_count=0
var trade=false
var e
var w
var g
var activities
var night_count=1

func check(p,title):
	n+=1
	if p:return
	if failed<8:print("FAIL ",title)
	failed+=1

func take(id):
	check(not items.has(id),"unique entry")
	items[id]=true

func prepared(id):return not hold or id%4!=0

func test_stream():
	var s=Loader.new()
	for i in 240:
		var a=Vector2(12.+i*.5,17.)
		s.add(i,a,a,200.)
	var p=Vector2(12.,17.)
	s.focus(p,true)
	for j in 800:
		s.frame=-1
		s.step(take,1000,-1.,prepared)
		check(s.drained<=14 and s.backlog.size()<=480,"bounded backlog")
	check(items.size()==180 and s.completed==180,"ready neighbors proceed")
	s.focus(p+Vector2(490.,.0))
	check(s.backlog.is_empty(),"abandon stale work on warp")
	s.focus(p,true)
	s.step(take,800,13.,prepared)
	check(items.size()==187,"force only the inner ring")
	hold=false
	for j in 30:
		s.frame=-1
		s.step(take,2000,-1.,prepared)
	check(items.size()==240 and s.completed==240,"delayed pieces complete once")

func sound(_id,_db,_rate):
	sound_count+=1

func test_orders():
	w=self
	g=self
	e=self
	activities=self
	var d=Orders.new(self)
	for id in 22:
		d.token="%d:%d:%d"%[233+id%13,id*393-1481,5797-id*103]
		d.kind=id%3
		for day in range(1,37):
			d.day=day
			for j in 3:
				d.served=j
				d.selected=0
				d.load_order()
				var packs=d.bags.duplicate()
				var amount=d.aim
				var mask=d.hint()
				check(mask>0 and d.mass(mask)==amount,"exact mass attainable")
				d.load_order()
				check(packs==d.bags and amount==d.aim,"seed reproduces tray")
				d.ready=false
				d.measured=.0
				d.speed=.0
				d.selected=mask
				for i in 25:d.step(.05)
				check(d.correct and d.ready,"scale settles at 20 fps")
	d.data["last"]=[3,0,false]
	d.day=1
	night_count=2
	d.reset_day()
	check(d.data.is_empty(),"new day's counters are clear")

func _initialize():
	test_stream()
	test_orders()
	print("STREAM_ORDER_TESTS_COMPLETE ",n," failures ",failed)
	quit(1 if failed else 0)
