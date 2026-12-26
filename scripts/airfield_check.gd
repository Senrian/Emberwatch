extends "res://scripts/cedar_check.gd"
const Air=preload("res://scripts/airways.gd")

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	var f
	for i in 4:
		w.travel(i+31)
		f=w.flight
		await frames(4)
		ok(f.grounded and f.nearby() and w.nearest==31+i,"arrival at "+Air.TITLES[i])
		ok(absf(w.height(f.pos.x,f.pos.z)-Air.CENTRES[i].y)<.072,"runway height "+str(i))
		key(KEY_E)
		ok(f.active,"board "+str(i))
		g.simulate_buttons=[KEY_W]
		for j in 522:
			f.step(1./60.)
			w.airways.step(1./60.)
		g.simulate_buttons=[]
		ok(f.active and not f.grounded and f.agl>4.,"takeoff "+str(i))
		w.selected=31+i
		key(KEY_G)
		ok(f.autopilot and f.landing_field==i,"approach selector "+str(i))
		for j in 6900:
			f.step(1./40.)
			w.airways.step(1./40.)
			if j%400==0:print("APPROACH ",i," ",j," ",f._final_stage," ",f.pos," ",f.yaw," ",f.agl," ",f._hint)
			if not f.active or not f.autopilot:break
		print("LANDING ",i," ",f.pos," ",f.speed," ",g.feedback)
		ok(f.active and f.grounded and f.speed<.3 and Air.field(f.pos)==i,"stopped on departure strip "+str(i))
		if f.active and f.grounded and f.speed<.3:
			key(KEY_E)
			ok(not f.active and f.nearby(),"leave aircraft "+str(i))
	place(w.airways.stations[2]+Vector3(1.,-.89,1.))
	await frames(2)
	key(KEY_E)
	ok(Air.field(f.pos)==2,"air desk dispatch")
	w.travel(31)
	await frames(3)
	key(KEY_E)
	g.simulate_buttons=[KEY_W]
	for n in 501:
		f.step(1./60.)
		w.airways.step(1./60.)
	g.simulate_buttons=[]
	w.selected=32
	key(KEY_G)
	for n in 12000:
		f.step(.025)
		w.airways.step(.025)
		if n%1000==0:print("POST ",n," ",f.pos," ",f.speed," ",f._final_stage," ",f.agl)
		if not f.autopilot:break
	print("MAIL ARRIVE ",f.pos," ",g.feedback)
	ok(f.active and f.grounded and Air.field(f.pos)==1 and (w.airways.visits&2)!=0,"cross-continent air mail to West")
	print("AIRFIELD_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)
