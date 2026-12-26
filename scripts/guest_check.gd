extends "res://scripts/cedar_check.gd"

func aim(p):
	g.cam.look_at(p,Vector3.UP)
	g.pitch=g.cam.rotation.x
	g.yaw=g.cam.rotation.y
	g.update_cam()

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(2)
	var hq=w.stays
	await frames(5)
	ok(hq.rooms.size()>=26,"rooms inventoried")
	for uid in hq.rooms:
		var r=hq.rooms[uid]
		var outside=r.tr*Vector3(.0,.0,4.94)
		outside.y=w.height(outside.x,outside.z)+.21
		place(outside)
		g.yaw=r.tr.basis.get_euler().y
		g.update_cam()
		w.trees.step(outside,false)
		hq.cool=0.
		hq.step(.016)
		var title=" "+str(uid)+" "+r.title
		key(KEY_E)
		ok(r.open,"open"+title)
		for j in 39:hq.step(.01667)
		await frames(2)
		g.simulate_buttons=[KEY_W]
		for j in 37:
			g.move_player(.016667)
			hq.step(.016667)
		g.simulate_buttons=[]
		var p=r.tr.affine_inverse()*g.player.position
		ok(hq.inside and p.z<2.7 and p.z>-.7 and absf(p.y-.181)<.43,"enter"+title+" "+str(p))
		if not hq.inside:continue
		hq.cool=0.
		aim(r.tr*hq.BENCH)
		if r.type==3:w.fish.creel=2
		key(KEY_E)
		ok(hq.remaining(r)==0,"use "+hq.TOOL[r.type]+title+" "+hq.prompt())
		aim(r.tr*hq.DOOR)
		hq.cool=0.
		if r.open:key(KEY_E)
		for j in 39:hq.step(.01667)
		ok(not r.open and r.slide==0.,"close door"+title)
		key(KEY_J)
		ok(g.page=="lodging","building menu"+title)
		key(KEY_ESCAPE)
		if uid==200:
			g.scrap=210
			key(KEY_J)
			key(KEY_1)
			key(KEY_2)
			key(KEY_3)
			key(KEY_3)
			ok(g.scrap==62 and hq.valid_home() and hq.lodged==200 and hq.remaining(r)==1,"building costs and upgrade benefits")
			key(KEY_ESCAPE)
		hq.cool=0.
		key(KEY_E)
		for j in 39:hq.step(.01667)
		await frames(2)
		g.simulate_buttons=[KEY_W]
		g.yaw=r.tr.basis.get_euler().y+PI
		for j in 36:g.move_player(.016667)
		g.simulate_buttons=[]
		p=r.tr.affine_inverse()*g.player.position
		ok(p.z>3.482,"step outside"+title+" "+str(p))
	w.travel(28)
	w.travel(25)
	g.save()
	g.reset_game("range_load")
	await frames(5)
	key(KEY_M)
	key(KEY_H)
	await frames(4)
	ok(hq.inside and hq.lodged==200 and hq.nearest.uid==200 and hq.upgrades[200]==7,"teleport to registered home after save")
	var home=hq.rooms[200]
	aim(home.tr*hq.REST)
	await frames(12,[KEY_W])
	aim(home.tr*hq.REST)
	ok(hq._focus()=="bed","bedside reachable")
	hq.cool=0.
	g.camp.d.hunger=21.
	g.camp.d.thirst=22.
	w.rest_cd=-1.
	key(KEY_E)
	ok(w.rest_cd>0. and g.camp.d.hunger==100.,"heated breakfast after six hours")
	hq.cool=0.
	aim(home.tr*hq.CABINET)
	await frames(25,[KEY_W])
	aim(home.tr*hq.CABINET)
	ok(hq._focus()=="box","walk from bed to shared storage")
	key(KEY_E)
	ok(g.page=="pack" and g.camp.packs.source=="store","open locker")
	key(KEY_ESCAPE)
	g.player.position=home.tr*Vector3(1.12,.221,-.832)
	aim(home.tr*hq.art.FRAME)
	hq.step(.1)
	hq.cool=0.
	ok(hq._focus()=="print","view bedside picture")
	var album=w.photo
	var folder=ProjectSettings.globalize_path(album.folder)
	DirAccess.make_dir_recursive_absolute(folder)
	var tag="EW_QA_" + str(Time.get_ticks_usec())
	var path=album.folder.path_join(tag+".png")
	var test_print=Image.create(168,144,false,Image.FORMAT_RGB8)
	test_print.fill(Color(.58,.73,.42))
	ok(test_print.save_png(path)==OK,"sample picture in test album")
	key(KEY_E)
	ok(g.page=="album" and album.guest==home.uid,"browse guest album")
	if tag in album.records:
		album.view(album.records.find(tag))
		key(KEY_V)
	ok(hq.prints.get(200,"")==tag and not album.active and g.page=="" and album.mounted!=tag,"frame photo without changing cedar cottage")
	var state=hq.state()
	hq.restore(state)
	ok(hq.prints.get(200,"")==tag and home.canvas.mesh.size.x<1.,"reload portrait with correct aspect")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	hq.restore(state)
	ok(hq.prints.is_empty(),"missing guest photo falls back to landscape")
	print("GUEST_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)
