extends SceneTree
# CPU-only trace. No viewport, no game, no save data. Startup includes
# construction of the test double and both independent survey readers.
const Water=preload("res://tools/east29_traffic_water.gd")
const DT=1./60.
var w=Water.Mock.new()
var b
var t=0
var samples=PackedFloat32Array()

func _initialize():run.call_deferred()

func stamp(label):
	var now=Time.get_ticks_usec()
	print(label," setup ",snappedf((now-t)*.001,.001)," ms")
	t=now

func take(start):
	samples.append((Time.get_ticks_usec()-start)*.001)

func report(id):
	samples.sort()
	var n=samples.size()
	var total=.0
	for sample in samples:total+=sample
	print("%s  %d frames CPU ms   median %.3f   p95 %.3f   p99 %.3f   max %.3f   mean %.3f"%[id,n,samples[n/2],samples[floori(n*.95)],samples[floori(n*.99)],samples[n-1],total/n])
	samples.clear()

func step():
	w.clock_s+=DT
	b.step(DT)
	w.fish.step(DT)

func pass_by(name,p,velocity,n):
	w.player.position=p
	t=Time.get_ticks_usec()
	step()
	stamp(name)
	for j in n:
		w.player.position+=velocity*DT
		var start=Time.get_ticks_usec()
		step()
		take(start)
	report(name)

func run():
	root.add_child(w)
	t=Time.get_ticks_usec()
	w.setup()
	b=w.boat
	stamp("isolated mock")
	pass_by("inland",Vector3(623.,9.,200.),Vector3.RIGHT*62.,510)
	pass_by("coast",Vector3(5413.,16.,1610.),Vector3.BACK*55.,1101)
	pass_by("pier",Vector3(5408.,-6.33,2328.),Vector3.ZERO,240)
	t=Time.get_ticks_usec()
	w.fish.start_cast()
	stamp("cast")
	for j in 711:
		if not w.fish.active:break
		if w.fish.stage==3 or (w.fish.stage==4 and w.fish.line_tension<.334):w.buttons=[KEY_SPACE]
		if w.fish.line_tension>.742:w.buttons=[]
		var start=Time.get_ticks_usec()
		step()
		take(start)
	report("fishing")
	w.buttons=[]
	w.fish.stop()
	t=Time.get_ticks_usec()
	b.interact()
	b.key(KEY_V)
	step()
	stamp("first embark")
	t=Time.get_ticks_usec()
	b.key(KEY_2)
	stamp("long voyage planning")
	for j in 1903:
		var start=Time.get_ticks_usec()
		step()
		take(start)
	report("motor pilot")
	b.load_state({"active":true,"port":219,"position":b.Nets.GROUND[1][1]+Vector3.RIGHT*19.})
	b.key(KEY_F)
	for j in 620:
		if not b.fishery.active:break
		if b.fishery.pressure<.312:w.buttons=[KEY_SPACE]
		if b.fishery.pressure>.731:w.buttons=[]
		var start=Time.get_ticks_usec()
		step()
		take(start)
	report("net")
	if b.cutter.awaiting:ResourceLoader.load_threaded_get(b.cutter.CREW)
	w.free()
	b=null
	quit()
