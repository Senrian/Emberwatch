extends RefCounted
const Isles = preload("res://scripts/light_isles.gd")
const Station = preload("res://scripts/light_station.gd")
const Race = preload("res://scripts/channel_race.gd")
var cfg = preload("res://scripts/apollo.gd").new().islands()
var w
var g
var b
var art
var race
var lights = 0
var panel = -1
var answered = 0
var playing = false
var cursor = 0.
var flash = 0
var chart = false
var soundings: ImageTexture

func _init(world):
	w = world
	g = w.g
	b = w.boat
	art = Station.new(w)
	race = Race.new(w,cfg)
	restore({})

func lit(i):
	return (lights & (1<<i))!=0

func state():
	return {"lights": lights, "best": race.best, "splits": race.personal.duplicate()}

func restore(data):
	stop()
	if not data is Dictionary:data = {}
	lights = clampi(int(data.get("lights",0)),0,7)
	race.restore(data)
	for i in Isles.NAMES.size():
		art.rotors[i].visible = lit(i)
		art.light_panel(i,-1 if lit(i) else 0)

func stop():
	close()
	chart = false
	race.stop()

func close():
	if panel>=0:
		art.light_panel(panel,-1 if lit(panel) else 0)
		if not w.riding():g.arms.visible = true
	panel = -1
	answered = 0
	playing = false
	flash = 0

func nearby():
	var p = g.player.position
	for i in Isles.NAMES.size():
		if w.xy(p).distance_squared_to(Isles.CENTRES[i])<cfg.guide_m*cfg.guide_m:return i
	return -1

func at_console(i):
	var v = g.player.position-Isles.shore(i)-Vector3.BACK*8.
	return v.z>0 and v.length()<=cfg.reach_m

func interact():
	var i = nearby()
	if i<0:return false
	if w.in_water and b._gap(g.player.position,Isles.BERTHS[Isles.FIRST+i])<cfg.mooring_m:
		w.go_to_pier(i)
		return true
	if not at_console(i):return false
	panel = i
	g.arms.visible = false
	g.burst = 0
	g.cam.fov = 69
	if not lit(i):replay()
	return true

func replay():
	answered = 0
	cursor = 0.
	flash = 0
	playing = true
	art.light_panel(panel,0)

func tone(n):
	g.sound("ping",-9,[.76,1.,1.29][n-1],Isles.shore(panel)+Vector3(0,1.4,8))

func signal_step(dt):
	var seq = Isles.SIGNALS[panel]
	var beat = cfg.flash_seconds + cfg.pause_seconds
	cursor += dt
	var tick = floori(cursor/beat)
	if tick>=seq.size():
		playing = false
		flash = 0
		art.light_panel(panel,0)
		return
	var n = seq[tick] if fmod(cursor,beat)<cfg.flash_seconds else 0
	if flash==n:return
	flash = n
	if n>0:tone(n)
	art.light_panel(panel,n)

func answer(n):
	if playing or lit(panel):return
	var seq = Isles.SIGNALS[panel]
	if n!=seq[answered]:
		g.sound("click")
		g.notice("灯号不符，重新收听。按 R 可随时重播。")
		replay()
		return
	answered += 1
	tone(n)
	art.light_panel(panel,n)
	if answered<seq.size():return
	lights |= 1<<panel
	art.light_panel(panel,-1)
	art.rotors[panel].visible = true
	g.scrap += cfg.lamp_parts
	g.points(cfg.lamp_xp)
	var reward = "引航灯接通    ·    零件 +%d    ·    经验 +%d"%[cfg.lamp_parts,cfg.lamp_xp]
	if lights==7:
		g.skill_pts += 1
		reward += "    ·    全线亮灯，技能点 +1"
	g.sound("rank")
	g.notice(reward)
	g.save()

func key(code):
	if panel>=0:
		if code==KEY_E:close()
		elif not lit(panel):
			if code==KEY_R:replay()
			elif code>=KEY_1 and code<=KEY_3:answer(1+code-KEY_1)
		return true
	if not b.active or b.port in b.LAKE or b.motor():return false
	if b._retrieving>=0:return false
	if code==KEY_J:
		if not lit(0):g.notice("先去雾笛屿接通引航灯，再回船上按 J")
		else:race.toggle()
		return true
	if race.gate>=0 and code in [KEY_Q,KEY_G,KEY_F,KEY_E,KEY_1,KEY_2,KEY_3]:
		g.notice("试航期间需手动驾驶    ·    按 J 退出试航")
		return true
	if code>=KEY_1 and code<=KEY_3:
		b._set_course(Isles.FIRST+code-KEY_1)
		return true
	return false

func step(dt):
	for i in art.rotors.size():
		if lit(i):art.rotors[i].rotation.y = TAU*(b._clock/cfg.sweep_seconds + i/3.)
	if panel>=0:
		if w.riding() or not at_console(panel):close()
		elif playing:signal_step(dt)
	race.step(dt)

func draw_panel(u):
	var done = lit(panel)
	u.box(445,611,710,177,u.BG)
	u.box(445,611,710,3,u.GREEN if done else u.AMBER)
	u.txt("引航台   /   "+Isles.NAMES[panel],469,649,21,u.WHITE)
	if done:
		u.txt("灯已接通    ·    值班簿",1130,649,17,u.GREEN,u.cn,2)
		u.txt(Isles.LOGS[panel],469,703,18,u.WHITE)
		u.txt("E 合上    ·    回船按 1 / 2 / 3 巡航    ·    雾笛屿泊位 J 试航",469,759,17,u.AMBER)
		return
	var seq = Isles.SIGNALS[panel]
	var count = int(cursor/(cfg.flash_seconds+cfg.pause_seconds))+1 if playing else answered
	u.txt(("接收中" if playing else "回传")+"   %d / %d"%[count,seq.size()],1130,649,18,u.GREEN,u.cn,2)
	for j in 3:
		var x = 470+j*105
		var active = flash==j+1
		var col = Color(Station.BULBS[j])
		u.box(x,670,94,49,col if active else u.MUTED)
		u.txt(str(j+1),x+47,703,24,u.INK if active else col,u.nums,1)
	for j in seq.size():
		var x = 869+j*54
		u.draw_circle(Vector2(x,695),15.,Color(Station.BULBS[seq[j]-1]) if answered>j else u.MUTED)
		if answered>j:u.txt(str(seq[j]),x,701,17,u.INK,u.nums,1)
	u.txt(("记住亮起的数字，等闪烁结束" if playing else "按刚才的顺序输入 1 / 2 / 3")+"    ·    R 重播    ·    E 离开",469,762,18,u.WHITE)

func draw(u):
	if panel>=0:
		draw_panel(u)
		return
	if race.gate>=0:
		race.draw(u)
		return
	if b.active and b.port not in b.LAKE and not b.motor():
		var hint = "1 雾笛屿    2 千帆洲    3 鲸落岬"
		if race.at_start() and lit(0):hint = "J 穿岛试航    ·    2 / 3 继续巡航"
		u.box(1203,31,362,79,u.BG)
		u.txt("灯 岛 航 路    /    M  D 海图",1221,61,17,u.AMBER)
		u.txt(hint,1221,93,17,u.WHITE)
		return
	if w.riding() or g.ads or w.binoculars:return
	var i = nearby()
	if i<0:return
	var target = Isles.shore(i)+Vector3(0,1.5,8)
	var d = w.xy(target).distance_to(w.xy(g.player.position))
	var tip = "引航台    %d m"%roundi(d)
	if at_console(i):tip = "E 读值班簿" if lit(i) else "E 接收灯号"
	elif w.in_water:tip = "靠近帆船按 E 爬上码头"
	elif b.nearby() and lit(i):tip = "E 上船    ·    1 / 2 / 3 选择灯岛"
	elif lit(i):tip = "已点灯    ·    向南回船    ·    M D 海图"
	u.box(35,120,391,46,u.BG)
	u.txt(Isles.NAMES[i]+"   /   "+tip,53,150,16,u.GREEN)
	if d>cfg.reach_m and not lit(i) and not g.cam.is_position_behind(target):
		var pt = g.cam.unproject_position(target)-u.origin
		if Rect2(80,180,1440,430).has_point(pt):
			u.draw_arc(pt,10.,0,TAU,28,u.AMBER,2.4,true)
			u.txt("引航台",pt.x+17,pt.y+5,16,u.WHITE,u.cn,0,true)

func map_point(p):
	return Vector2(800,321)+(p-Vector2(0,1550))*.41

# Render the bathymetry only on first opening. An atlas pixel represents
# two screen units. Its colours and contours sample the real navigation grid.
func sea_chart():
	if soundings:return soundings
	var img = Image.create(656,191,false,Image.FORMAT_RGB8)
	for row in img.get_height():
		var z = roundi((1550.+(156.+2.*row-321.)/.41)*.25)+1024
		for col in img.get_width():
			var x = roundi(((144.+2.*col-800.)/.41)*.25)+1024
			var cell = z*w.land.SIDE+x
			var h = w.land.data[cell]-Isles.WATER
			var colour: Color
			if h>0.:
				var slope = w.land.data[cell-1]-w.land.data[cell+1]
				colour = Color("99a783").lerp(Color("3a574b"),smoothstep(.0,13.,h))
				colour *= clampf(1.+slope*.054,.7,1.2)
			else:
				colour = Color("287276").lerp(Color("102d3d"),smoothstep(0.,35.,-h))
				if h> -1.:colour=Color("c8b480")
				elif fposmod(-h,10.)<.45:colour=colour.lightened(.079)
			img.set_pixel(col,row,colour)
	soundings = ImageTexture.create_from_image(img)
	return soundings

func draw_chart(u):
	u.box(108,42,1384,818,Color("09181dfc"))
	u.box(108,42,1384,3,u.AMBER)
	u.txt("三 岛 灯 航     /     南岸海图",144,99,27,u.WHITE)
	u.txt("上北下南    ·    虚线为试航赛道",144,136,17,u.ASH)
	u.btn("wild_lights","返回全境",1225,73,226,53,false,"D",19)
	u.draw_texture_rect(sea_chart(),Rect2(144,156,1312,382),false)
	for j in 15:u.box(185+82*j,156,1,382,Color("8fcdd425"))
	for j in 5:u.box(144,157+82*j,1312,1,Color("8fcdd425"))
	var route = map_point(w.xy(Isles.BERTHS[Isles.FIRST]))
	for gate in Race.LINE:
		var pt = map_point(gate)
		u.draw_dashed_line(route,pt,u.AMBER,1.65,5.)
		u.draw_circle(pt,3.,u.AMBER)
		route = pt
	for id in b.SEA:
		var port = map_point(w.xy(b.BERTHS[id]))
		u.draw_circle(port,6.,u.WHITE)
		u.txt(w.site_name(id),port.x,port.y-16,16,u.WHITE,u.cn,1)
	for i in Isles.NAMES.size():
		var pt = map_point(Isles.CENTRES[i])
		var colour = u.GREEN if lit(i) else u.AMBER
		u.draw_circle(pt,15.,u.INK)
		u.draw_arc(pt,Isles.RADII[i]*.41,0,TAU,40,colour,1.5,true)
		u.txt(str(i+1),pt.x,pt.y+7,20,colour,u.nums,1)
		u.txt(Isles.NAMES[i],pt.x,pt.y-40,18,u.WHITE,u.cn,1)
		var x = 144+442*i
		var sail = b.active and b.port not in b.LAKE and not b.motor()
		var label = ("巡航至" if sail else "前往")+Isles.NAMES[i]+("    ·    已点亮" if lit(i) else "    ·    待修复")
		u.btn("wild_light_"+str(i),label,x,557,427,62,false,str(i+1),19)
	u.box(166,471,159,48,u.BG)
	u.box(177,495,82,2,u.ASH)
	for x in [177,259]:u.box(x,492,2,8,u.ASH)
	u.txt("200 m",271,501,14,u.WHITE)
	var here = map_point(w.xy(g.player.position))
	if Rect2(155,168,1290,358).has_point(here):
		u.draw_circle(here,11,u.INK)
		u.tri(here,-g.yaw,u.GREEN,8.)
	u.txt("靠泊后沿木栈道向北，在引航台按 E。记住亮起的数字，等闪烁结束后按原顺序回传。",145,673,20,u.WHITE)
	u.txt("雾笛屿点灯后，在西端起点登船按 J，手动穿过 14 道红绿浮标。",145,717,19,u.ASH)
	u.txt("金帆   "+race.stamp(cfg.gold_seconds)+"     /     个人最佳   "+(race.stamp(race.best) if race.best>0 else "尚未完航"),145,791,20,u.AMBER)
	u.btn("resume","继续游戏",1224,749,226,58,false,"M",19)

func choose(i):
	if i<0 or i>=Isles.NAMES.size():return
	if race.gate>=0 or b._retrieving>=0:
		g.notice("请先结束试航或打捞")
		return
	if b.active and b.port not in b.LAKE and not b.motor():
		g.menu("")
		b._set_course(Isles.FIRST+i)
	else:w.travel(Isles.FIRST+i)
