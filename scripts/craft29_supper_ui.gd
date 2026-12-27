extends RefCounted
# Render on the same 1600 x 900 reference canvas as the hamlet album.
const PANEL=Color("0a1c20fa")
const WELL=Color("11282c")
const ACTIVE=Color("264342")
const CREAM=Color("f3e5c6")
const SEA=Color("86debf")
const DIM=Color("adc0bb")
const TAGS=["面点","热汤","甜品","家常","汤面","茶饮","海味","主食"]
const STAGES=["挑选家常菜","备料","看火候","装盘","做好了"]
const KEYS=["←","→","F"]

func draw(s,u):
	var meal=s.recipe()
	u.box(0,0,1600,900,Color("061011ad"))
	u.box(58,49,1484,802,PANEL)
	u.box(58,49,1484,4,u.AMBER)
	u.txt("随身饭盒",91,117,36,CREAM)
	u.txt("家常菜  %d / 8"%s.known(),293,113,20,SEA)
	u.txt("已装  %d 份"%s.total(),470,113,20,DIM)
	var oven=s.oven if s.oven!="" else "途中   ·   到炉边可以做饭"
	u.txt(oven,1285,112,20,u.AMBER if s.oven!="" else DIM,u.cn,2)
	u.btn("supper_close","合上",1324,75,180,54,false,"Esc",20)
	u.box(91,149,1414,1,u.LINE)
	_list(s,u)
	_scene(s,u,meal)
	_ingredients(s,u,meal)
	u.box(91,778,1414,1,u.LINE)
	var help="↑  ↓  换菜     ·     点右侧的产地去看工坊     ·     空格  吃一份     ·     0  合上"
	if s.stage in [s.PREP,s.HEAT,s.FINISH]:help="E  动手     ·     按退格键收起炊具，装盘前不扣食材"
	if s.stage==s.PLATED:help="已装进饭盒。趁热吃一份，或留到赶路时再吃。"
	u.txt(help,92,823,18,DIM)
	if s.benefit>=0:
		var boost=s.DISHES[s.benefit]
		var kind="脚力" if boost.pace>.0 else "恢复"
		u.txt("%s    ·    %s  %d 秒"%[boost.name,kind,ceili(s.remaining)],1505,823,18,SEA,u.cn,2)
	else:u.txt("走访各地工坊，帮忙可得食材",1505,823,18,CREAM,u.cn,2)

func _list(s,u):
	for j in s.DISHES.size():
		var dish=s.DISHES[j]
		var rect=Rect2(91,174+74*j,302,67)
		var on=j==s.selected
		var hover=rect.has_point(u.mouse) and s.stage==s.LIST
		var color=ACTIVE if on else (u.MUTED if hover else WELL)
		u.draw_rect(rect,color)
		if s.stage==s.LIST:u.active["supper_row_"+str(j)]=rect
		if on:u.box(rect.position.x,rect.position.y,4,67,u.AMBER)
		var y=rect.position.y
		var enough=true
		for i in dish.need:enough=enough and s.stock[i]>0
		var ready=enough or s.g.cheats[2] or (on and s.can_make())
		u.txt(TAGS[j],109,y+41,16,DIM)
		u.txt(dish.name,156,y+42,21,CREAM if on else u.WHITE)
		if s.meals[j]>0:u.txt("×%d"%s.meals[j],376,y+41,19,SEA,u.nums,2)
		elif ready:u.txt("备齐",377,y+40,16,u.AMBER,u.cn,2)
		else:u.txt("缺料",377,y+40,16,DIM,u.cn,2)

func _scene(s,u,dish):
	var image=Rect2(418,174,704,396)
	u.draw_rect(image,Color("3b3024"))
	if s.table:u.draw_texture_rect(s.table.texture(),image,false)
	var tag=STAGES[s.stage]
	if s.stage in [s.PREP,s.HEAT,s.FINISH]:tag="%d / 3    "%s.stage+tag
	u.box(438,194,164,40,Color("09191bda"))
	u.txt(tag,520,221,18,CREAM,u.cn,1)
	u.txt(dish.name,420,619,29,CREAM)
	if s.stage==s.LIST or s.stage==s.PLATED:
		u.txt(s.Book.effect(dish),1122,615,17,SEA,u.cn,2)
		u.txt(s.hint if s.message_time>.0 else dish.hint,420,656,18,u.AMBER if s.message_time>.0 else DIM)
		if s.stage==s.PLATED:
			u.btn("supper_do","留着赶路吃",418,690,361,65,true,"E",22)
		elif s.oven=="":
			u.box(418,690,361,65,WELL)
			u.txt("靠近炉火后开灶",440,731,20,DIM)
		else:
			u.btn("supper_do","开火做一份" if s.can_make() else "查看缺少的原料",418,690,361,65,s.can_make(),"E",21)
		if s.meals[s.selected]>0:
			var label="喝一杯" if s.selected==5 else "吃一份"
			u.btn("supper_eat",label+"   ×%d"%s.meals[s.selected],794,690,328,65,false,"Space",21)
		else:
			u.box(794,690,328,65,WELL)
			u.txt("饭盒中暂无这道菜",816,731,19,DIM)
		return
	var step=dish.prep if s.stage==s.PREP else (dish.fire if s.stage==s.HEAT else dish.plate)
	if s.stage==s.PREP:
		u.txt("%s    %d / %d"%[step,s.strikes,dish.cuts],1122,615,20,SEA,u.cn,2)
		u.bar(418,645,704,8,float(s.strikes)/dish.cuts,u.AMBER)
	elif s.stage==s.HEAT:
		u.txt(s.hint if s.message_time>.0 else "指针进入绿区时按 E",1122,615,19,u.AMBER if s.message_time>.0 else SEA,u.cn,2)
		u.box(418,638,704,14,u.MUTED)
		var pad=s.tolerance()
		u.box(418+704*(dish.target-pad),638,1408*pad,14,SEA)
		u.box(416+704*s.meter,630,5,30,u.WHITE)
	else:
		u.txt("收火后上桌",1122,615,20,SEA,u.cn,2)
		u.bar(418,645,704,8,1.,SEA)
	u.btn("supper_do",step,418,690,398,65,true,"E",22)
	u.btn("supper_back","先不做了",830,690,292,65,false,"Back",21)

func _ingredients(s,u,dish):
	u.box(1147,174,358,585,WELL)
	u.txt("这份菜用到",1170,217,22,CREAM)
	if s.g.cheats[2]:u.txt("无限物资",1483,216,17,SEA,u.cn,2)
	else:u.txt("每样一份",1483,216,17,DIM,u.cn,2)
	for j in dish.need.size():
		var key=dish.need[j]
		var place=s.routes[key]
		var from_creel=s.gathering and key==s.Book.FISH
		var title=s.FOODS[key] if not from_creel else "鱼篓鲜鱼"
		var qty=s.available(key)
		var y=237+85*j
		var rect=Rect2(1161,y,331,78)
		if s.stage==s.LIST:
			u.active["supper_find_"+str(key)]=rect
			u.draw_rect(rect,u.MUTED if rect.has_point(u.mouse) else Color("193335"))
		u.txt(title,1171,y+31,21,u.WHITE)
		u.txt("×"+str(qty),1474,y+30,19,SEA if qty>0 else u.AMBER,u.nums,2)
		if place>=0:
			var where=s.h.book.point_name(place)
			var done=s.h.served.get(place,-1)==s.w.night_count
			var suffix="    明日再来" if done else "    "+s.h.sites[place].info[1]
			u.txt(where+suffix,1171,y+60,16,DIM)
			if s.stage==s.LIST:u.txt(KEYS[j],1475,y+60,16,SEA,u.cn,2)
	if s.choice()>=0 and s.stage==s.LIST and not s.g.cheats[2]:
		u.btn("supper_alt","改用赠礼" if s.gathering else "改用鱼篓鲜鱼   ×%d"%s.w.fish.creel,1161,416,331,55,false,"R",18)
	u.box(1171,505,310,1,u.LINE)
	u.txt("吃完这份",1171,548,22,CREAM)
	u.txt("体力  +%d"%dish.energy,1171,588,18,SEA)
	if s.g.camp.enabled:
		u.txt("饱腹  +%d     水分  +%d"%[dish.full,dish.water],1171,623,18,DIM)
	elif dish.warm>0:u.txt("驱散寒意",1171,623,18,DIM)
	else:u.txt("适合随身带着赶路",1171,623,18,DIM)
	var pace="体力每秒多恢复 %.1f"%dish.pace
	if dish.heal>.0:pace="脱离伤害后缓慢恢复生命"
	u.txt(pace,1171,670,17,CREAM)
	u.txt("同一时间只享用一份餐食效果",1171,710,16,DIM)
