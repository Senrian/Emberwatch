extends "res://scripts/cedar_check.gd"
var book
var r
var seq=0
func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(23)
	book=w.photo
	r=w.rivers
	h=w.hearth
	g.cheats[2]=true
	w.weather.override_mode=2
	await frames(9)
	if g.mode=="filmshots":
		g.set_physics_process(false)
		await tour()
	else:await tests()
	print("CAMERA_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func tests():
	g.hud_hidden=true
	key(KEY_T)
	await frames(6)
	ok(book.active and not g.arms.visible and not g.hud_hidden,"open camera")
	ok(book.keyname=="place_0","bridge focus "+book.subject)
	ok(book.folder==book.QA_FILES and book.folder!=book.FILES,"isolated test prints")
	var prior=g.cam.fov
	key(KEY_3)
	await frames(8)
	ok(g.cam.fov<prior*.42 and book.lens==148.,"telephoto")
	var before=g.weapon
	var ammo=g.mag.duplicate()
	book.button(MOUSE_BUTTON_WHEEL_DOWN)
	ok(g.weapon==before and g.mag==ammo and book.lens<148.,"lens preserves equipment")
	book.button(MOUSE_BUTTON_RIGHT)
	var locked=book.focus
	g.pitch=1.36
	await frames(8)
	ok(book.locked and absf(book.focus-locked)<.01,"focus lock")
	key(KEY_F)
	key(KEY_G)
	key(KEY_R)
	key(KEY_LEFT)
	await frames(5)
	ok(book.guide and book.depth==1 and book.filter==1 and book.compensation==-1 and not g.torch.visible,"independent camera controls")
	key(KEY_BACKSPACE)
	ok(book.depth==0 and book.lens==32 and book.filter==0 and book.compensation==0 and not book.guide,"restore default lens")
	key(KEY_TAB)
	ok(g.page=="album" and book.active,"local viewer")
	key(KEY_ESCAPE)
	ok(g.page=="" and book.active,"return to camera")
	key(KEY_T)
	ok(not book.active and g.arms.visible and g.hud_hidden and g.cam.attributes==null and g.cam.fov==69.,"restore HUD and lens")
	g.hud_hidden=false
	w.travel(23)
	await frames(6)
	key(KEY_T)
	book.measure()
	var start=g.xp
	book.credit(book.describe())
	ok(g.xp!=start and book.stamps.size()==1,"reward for first view")
	var earned=g.xp
	book.credit(book.describe())
	ok(g.xp==earned and book.stamps.size()==1,"no duplicate credits")
	key(KEY_2)
	key(KEY_G)
	g.save()
	g.reset_game("range_load")
	await frames(4)
	ok(book.stamps.has("place_0") and book.lens==46. and book.guide and not book.active,"load roll and lens prefs without reopening")
	key(KEY_T)
	g.hurt=.31
	await frames(3)
	ok(not book.active and g.arms.visible,"hit interrupts photography")
	g.hurt=0
	key(KEY_T)
	w.travel(19)
	ok(not book.active and w.nearest==19,"travel cleans up")
	var room=h.center+h.HOUSE
	place(room+Vector3(2.51,.21,-1.82))
	g.yaw=-1.34
	g.pitch=.13
	g.update_cam()
	await frames(6)
	key(KEY_E)
	ok(book.active and book.at_frame and g.page=="album","open prints from room")
	key(KEY_TAB)
	ok(not book.active and g.page=="","return directly to room")
	var sample=Image.create(264,196,false,Image.FORMAT_RGB8)
	sample.fill(Color("cbaa70"))
	ok(book.develop(sample,book.describe()),"local test print")
	key(KEY_T)
	key(KEY_TAB)
	book.view(0)
	var title=book.records[0]
	key(KEY_V)
	ok(book.mounted==title and absf(h.picture.mesh.size.aspect()-264./196.)<.002,"mount uncropped print")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	g.reset_game("range_load")
	await frames(12)
	ok(book.mounted==title,"remember framed print")
	book.restore({"mounted":"../../frame"})
	ok(book.mounted=="" and h.picture.material_override.albedo_texture==load("res://assets/canyon/autumn.png"),"fallback local only")
	key(KEY_T)
	w.travel(0)
	ok(not w.enabled and not book.active and g.cam.attributes==null,"restore city optics")

func screenshot(name):
	for j in 4:await RenderingServer.frame_post_draw
	var pic=g.get_viewport().get_texture().get_image()
	pic.save_png(g.screenshot_path.path_join(name+".png"))
	print("SHOT ",name)

func expose(p,target,time,focal,name):
	if g.page!="":g.menu("")
	var eye=Vector3(p.x,w.height(p.x,p.z)+p.y,p.z)
	place(eye-Vector3.UP*1.65)
	g.yaw=atan2(eye.x-target.x,eye.z-target.z)
	g.pitch=asin((target-eye).normalized().y)
	g.update_cam()
	w.hour=time
	w.locate()
	if not book.active:key(KEY_T)
	book.lens=focal
	book.guide=true
	book.compensation=1
	for j in 28:
		w.trees.step(g.player.position,false)
		w.land.light(time,p.x,p.z,eye.y)
		w.weather.tick(.1)
		w.atmosphere.step(.1)
		w.shoreline.step(.1)
		r.step(.1)
		w.avians.step(.1)
		w.lookout.step(.1)
		book.step(.1)
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	book.measure()
	print("FOCUS ",name," ",book.subject," ",book.distance," m")
	await screenshot("finder_"+name)
	var n=DirAccess.get_files_at(book.folder).size() if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(book.folder)) else 0
	key(KEY_SPACE)
	for frame in 6:await RenderingServer.frame_post_draw
	ok(not book.composing and DirAccess.get_files_at(book.folder).size()>=n+3,"original, thumbnail, metadata "+name)
	var tags=DirAccess.get_files_at(book.folder)
	tags.sort()
	var png=Image.load_from_file(book.folder.path_join(tags[-1]))
	ok(png and png.get_size()==Vector2i(g.get_viewport().get_texture().get_size()),"native resolution "+name)
	if png:png.save_png(g.screenshot_path.path_join("print_"+name+".png"))
	if name in ["falls","bridge","upper"]:ok(name!="" and book.keyname.begins_with("place_"),"recognise "+name)
	seq+=1

func tour():
	w.wildlife.reset()
	g.hud_hidden=false
	await screenshot("before")
	await expose(Vector3(-1085,2.24,397),r.PLUNGE[1]+Vector3(-5.,10.,1.7),10.77,17.5,"falls")
	await expose(Vector3(-1195,2.,395),r.BRIDGE-Vector3.UP*.4,7.13,21.,"bridge")
	await expose(Vector3(-1448,1.86,198),r.PLUNGE[0]+Vector3(-3.,7.,-4.),9.48,25.,"upper")
	book.depth=2
	await expose(Vector3(581.,1.62,125.),Vector3(571.,w.height(571,125)-.408,125.),13.,20.,"flowers")
	book.depth=0
	await expose(Vector3(-985.07,1.71,288.84),Vector3(-1018,w.height(-1018,301)+1.9,301.),16.95,21.,"leaves")
	await expose(Vector3(-1236.,1.65,378.),r.BRIDGE+Vector3.UP*1.,18.36,23.,"night")
	key(KEY_TAB)
	ok(g.page=="album" and book.records.size()>=6,"browse all prints")
	await screenshot("album")
	book.view(1)
	ok(book.original!=null,"open original")
	await screenshot("enlarge")
	book.view(5)
	key(KEY_V)
	ok(book.mounted==book.records[5],"mount in-game waterfall")
	key(KEY_ESCAPE)
	book.action("film_places")
	await screenshot("subjects")
	key(KEY_TAB)
	key(KEY_T)
	ok(not book.active and g.arms.visible,"back to game")
	w.travel(19)
	var room=h.center+h.HOUSE
	w.atmosphere.step(.4)
	await picture("home",room+Vector3(.1,1.85,-1.97),room+Vector3(4.14,1.58,-2.44),20.14,51.)
	await picture("framed",room+Vector3(2.53,1.84,-1.51),room+h.FRAME,20.18,44.)
	await picture("wide",room+Vector3(-3.1,1.85,2.97),room+Vector3(2.63,1.54,-1.13),20.22,68.)
	g.hud_hidden=false
	w.travel(23)
	key(KEY_M)
	w.viewed=23
	await screenshot("allmap")
	w.viewed=24
	await screenshot("postmap")
	key(KEY_R)
	await screenshot("chart")
	key(KEY_M)
	var tour=w.mail
	w.hour=17.72
	for id in [4,2,5]:
		var sign=tour.houses[id]
		var eye=sign.pos+Vector3(1.43,1.48,3.27).rotated(Vector3.UP,sign.angle)
		w.mail.step(.2)
		for j in 6:
			w.trees.step(eye,false)
			w.atmosphere.step(.08)
		await picture("mail"+str(id),eye,sign.pos+Vector3.UP*1.17,18.04 if id==4 else 12.35,51.)
	place(tour.home(4))
	g.yaw=tour.houses[4].angle+PI
	g.pitch=-.19
	g.hud_hidden=false
	g.update_cam()
	tour.step(.1)
	key(KEY_E)
	for j in 43:
		tour.step(.0167)
		if j==24:await screenshot("take")
		await RenderingServer.frame_post_draw
	ok(tour.visited(4),"read at post")
	await screenshot("letter")
	key(KEY_M)
