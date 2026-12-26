extends "res://scripts/cedar_check.gd"
# Inputs go through the same handlers as the exported game. Verification has
# its own save namespace and separate album.
var road
var people
var studio

func aim(target):
	g.cam.look_at(target)
	g.pitch=g.cam.rotation.x
	g.yaw=g.cam.rotation.y
	g.update_cam()

func approach(id):
	place(people.where(id)+Vector3(0,.12,1.91))
	aim(people.face(id))
	await frames(7)
	ok(people.closest()==id,"unobstructed speaker "+str(id))
	ok(h.hot=="welcome" and h.description.contains(road.NAMES[id]),"specific prompt "+str(id))
	key(KEY_E)
	ok(g.page=="neighbor" and road.talking==id and people.speaker==id,"addressed "+str(id))

func exit_talk():
	key(KEY_ESCAPE)
	ok(g.page=="" and road.talking==-1 and people.speaker==-1,"dismiss speaker")

func aim_board():
	var q=road.position()
	place(q+Vector3(.0,.15,1.92).rotated(Vector3.UP,road.FACING[road.site]))
	aim(q+Vector3.UP*1.36)
	await frames(6)

func darkroom():
	place(studio.local_point(Vector3(0,.14,-1.38)))
	aim(studio.local_point(Vector3(0,1.22,-2.45)))
	await frames(9)
	ok(studio.inside(g.player.position),"inside studio")
	for j in 3:
		key(KEY_E)
		ok(studio.busy(),"working at tray "+str(j))
		await frames(192)
		ok(studio.stage==2*j+2,"tray phase "+str(j+1))
	key(KEY_E)
	ok(studio.prints==1 and studio.print_texture()!=null,"collected physical print")

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(19)
	h=w.hearth
	road=w.road
	people=w.neighbors
	studio=w.studio
	await frames(8)
	ok(road.phase==0 and not road.board.base.visible and studio.prints==0,"no prior module state is required")
	ok(people.active and people.people.size()==3,"patrol and campfire cast active")
	key(KEY_J)
	ok(not road.guiding,"hide objective")
	key(KEY_J)
	await approach(0)
	var start=g.player.position
	key(KEY_2)
	ok(road.phase==0 and road.line.contains("弟弟"),"ask personal question before committing")
	await frames(41,[KEY_W])
	ok(g.player.position==start and g.cam.fov<64.,"focus the patrol without moving the player")
	key(KEY_ENTER)
	ok(road.phase==1 and road.objective()[1].contains("照相馆"),"commit via keyboard")
	exit_talk()
	aim(people.face(0)+Vector3.BACK*6.)
	ok(not people.nearby(0),"cannot talk through the back of one's head")
	await approach(1)
	g.action("neighbor_0")
	ok(road.wood_given and h.trades.boards==1,"carpenter gives one timber")
	exit_talk()
	await approach(1)
	key(KEY_1)
	ok(h.trades.boards==1,"gift cannot be farmed")
	exit_talk()
	await approach(2)
	key(KEY_1)
	ok(w.selected>=0 and h.trades.wax==480.,"guide sets an actual map pin and waxes boots")
	exit_talk()
	await approach(2)
	h.trades.wax=27.
	key(KEY_1)
	ok(h.trades.wax==27.,"no second wax in a day")
	exit_talk()
	await darkroom()
	g.save(true)
	await approach(0)
	key(KEY_1)
	key(KEY_1)
	ok(road.phase==2 and road.site==0 and road.print_key==studio.print_id(),"choose gate and a specific print")
	exit_talk()
	var before=g.read_snapshot(g.actual_save+".manual")
	ok(before.frontier.modules.road.phase==1,"manual save unaffected by later decisions")
	await aim_board()
	key(KEY_E)
	await frames(13)
	ok(road.working>0.,"start hammering")
	key(KEY_E)
	ok(road.working==0. and road.assembly==0 and h.trades.boards==1,"manual cancellation consumes nothing")
	key(KEY_E)
	await frames(5)
	g.player.position+=Vector3.RIGHT
	await frames(3)
	ok(road.working==0. and h.trades.boards==1,"walk away safely")
	await aim_board()
	key(KEY_E)
	await frames(182)
	ok(road.assembly==1 and h.trades.boards==0 and not road.board.shape.disabled,"solid frame and a single payment")
	g.reset_game("range_load")
	await frames(8)
	ok(road.phase==2 and road.assembly==1 and road.wood_given and studio.prints==1,"resume at the second construction step")
	await aim_board()
	key(KEY_E)
	await frames(76)
	ok(road.assembly==2 and road.board.plate.material_override.albedo_texture!=null,"mounted picture in lamp frame")
	key(KEY_E)
	await frames(83)
	ok(road.phase==3 and road.assembly==3 and road.board.lightbox.visible,"wind up and light the lamp")
	var unit=w.watchwall.units[0]
	unit.acquire([])
	ok(is_equal_approx(unit.limit,43.+w.outpost.tier*2.04),"gate light boosts real wall sight radius")
	await approach(0)
	var old=g.scrap
	key(KEY_1)
	ok(road.phase==4 and g.scrap==old+36,"deliver quest and reward")
	exit_talk()
	w.travel(23)
	await frames(4)
	ok(not people.active and road.phase==4,"village inactive at river")
	w.travel(19)
	await frames(8)
	await approach(0)
	key(KEY_1)
	ok(g.scrap==old+36 and road.phase==4,"revisiting does not duplicate reward")
	exit_talk()
	g.reset_game("manual")
	await frames(7)
	ok(road.phase==1 and road.assembly==0 and road.board.shape.disabled and not road.board.base.visible,"restore earlier slot without lingering lamp")
	await approach(0)
	key(KEY_1)
	key(KEY_2)
	exit_talk()
	ok(road.site==1 and road.phase==2,"choose hearth instead")
	await aim_board()
	for j in 3:
		key(KEY_E)
		await frames(ceili(road.TIMES[j]*60.)+7)
	ok(road.bonus(1) and not road.bonus(0),"alternative route working")
	unit.acquire([])
	ok(is_equal_approx(unit.limit,37.+w.outpost.tier*2.04),"range does not follow another save")
	key(KEY_E)
	ok(h.trades.heat==480. and w.cold==0.,"usable hot water after alternate construction")
	g.save()
	g.reset_game("range_load")
	await frames(5)
	ok(road.board.lightbox.visible and road.site==1 and road.phase==3,"lamp survives session")
	road.restore({})
	ok(road.phase==0 and not road.board.base.visible and road.visits==[0,0,0],"clean legacy slot")
	print("NEIGHBOR_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)
