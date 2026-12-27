extends RefCounted
# All prices use the same salvage as the workshop. An order reserves
# nothing until handover. Stock is attached to the actual counter.
const Sites=preload("res://scripts/east29_sites.gd")
const Book=preload("res://scripts/craft29_cookbook.gd")
const PRICES={
	"grape":11,"fish_stew":18,"loaf":8,"must":9,"milk_cheese":13,
	"flour":6,"onion":3,"fish":12,"kelp":6,"honey":9,"lotus":8,"egg":5,
	"mushroom":7,"tea":9,"salt":3,"tomato":5,"tofu":6,"rice":6,"greens":4,
	"mandarin":7,"banana":6,"melon":11,"coconut":10,
	"noodles":14,"drink":4,"soup":9,"tea_ice":7,"clinic":18,"kit":24,"round":18,
	"battery":30,"bike":16,"snack":5,"rice_box":13,"oranges":8
}
const INFO={
	"grape":["葡萄","直接吃，也可以凑三串带到西屿酒庄榨汁。"],
	"fish_stew":["番茄炖海鱼","连锅端上桌，配一块浸汤的面包。恢复 33 生命和全部体力。"],
	"loaf":["橄榄小面包","掰开还能闻到烘烤的麦香。恢复 15 生命和 56 体力。"],
	"must":["鲜榨葡萄汁","岛上葡萄园当天压榨。恢复 12 生命和 80 体力。"],
	"milk_cheese":["熟成奶酪拼盘","配面包趁热吃，恢复 28 生命和 76 体力。"],
	"mandarin":["蜜橘","剥开即食，果园和果摊有售。"],
	"banana":["芭蕉","补充体力，留给长途骑行。"],
	"melon":["甜瓜","果蔬棚里出产的甜瓜，清凉解渴。"],
	"coconut":["青椰","南岛鲜椰，果肉和汁水都能吃。"],
	"noodles":["热汤面","现煮一碗，恢复 30 生命和全部体力。"],
	"drink":["矿泉水","即饮，恢复 38 体力。"],
	"soup":["紫菜蛋花汤","暖身，恢复 15 生命和 60 体力。"],
	"tea_ice":["冻柠茶","现做即饮，恢复 8 生命和全部体力。"],
	"snack":["椰丝包","垫垫肚子，恢复 9 生命和 34 体力。"],
	"kit":["随行医疗包","带走 1 包。受伤后可用来包扎。"],
	"clinic":["门诊处理","清理伤口、包扎并回满生命。"],
	"round":["通用补给","为手持武器补充一匣备用弹药。"],
	"battery":["应急物资","一个医疗包和一匣备用弹药。"],
	"bike":["出行包","一份大米、一份鸡蛋和一份海盐。"],
	"rice_box":["卤肉饭","现吃一份，恢复 24 生命和 85 体力。"],
	"oranges":["手榨橙汁","恢复 10 生命和 55 体力。"]
}
const EFFECT={"fish_stew":[33,100],"loaf":[15,56],"must":[12,80],"milk_cheese":[28,76],"noodles":[30,100],"drink":[0,38],"soup":[15,60],"tea_ice":[8,100],"snack":[9,34],"rice_box":[24,85],"oranges":[10,55]}
const SCALES=["fresh_catch","vine_stand","bakers"]
const SHOPS={
	"fresh_catch":["fish","salt","kelp","tomato","fish_stew"],
	"vine_stand":["grape","must","honey","mandarin","tomato"],
	"bakers":["loaf","flour","milk_cheese","egg","snack"],
	"tasca":["fish_stew","fish","salt","loaf","tomato","onion","kelp"],
	"moinho":["loaf","flour","egg","honey","tea","salt","drink"],
	"bodega":["must","grape","loaf","milk_cheese","honey","flour","tomato"],
	"isle_kiosk":["loaf","must","tea","salt","tomato","kit","round","battery"],
	"post":["tea","honey","flour","egg","salt","kit","battery","snack"],
	"cheese":["milk_cheese","egg","honey","mushroom","tea","flour","salt"],
	"pergola":["snack","milk_cheese","oranges","tea_ice","soup","honey","tomato"],
	"mart":["rice","egg","tomato","greens","honey","salt","kit"],
	"shop":["drink","flour","egg","onion","tea","salt","kit"],
	"garage":["round","battery","drink","bike","snack"],
	"noodle":["noodles","soup","rice_box","egg","flour","onion","tofu"],
	"arcade":["tea_ice","oranges","snack","tea","honey","coconut"],
	"clinic":["clinic","kit","drink","honey","greens"],
	"vend":["drink","tea_ice","snack","oranges"],
	"table":[]
}
const BOOTHS=[
	["greens","tomato","onion","lotus","mushroom"],
	["fish","kelp","salt","tofu"],
	["rice_box","soup","egg","salt"],
	["rice","flour","mushroom","salt","tea","honey"],
	["mandarin","banana","coconut","melon","honey"],
	["fish","kelp","lotus","salt"],
	["rice_box","snack","soup","egg"],
	["greens","onion","tomato","tofu","mushroom"]
]
# Ordered by collection site. Village specialities are deliberately
# delivered back towards a different district.
const ERRANDS=[
	[206,"rice",2,"值夜班的护士还没吃饭，替食堂补点米。"],
	[201,"fish",2,"金桂苑说好今晚做鱼宴，留两条活的。"],
	[204,"mandarin",2,"球赛散了，孩子们在展馆等一篮橘子。"],
	[212,"tea",2,"护林员借走了几本书，回礼想送一点茶。"],
	[214,"kit",1,"东浦的钳工划伤了手，车间缺个急救包。"],
	[209,"honey",1,"养蜂人的家在田边，代他带一瓶新蜜回家。"],
	[201,"tea",2,"城里念着第一茬春茶，采好送到金桂苑。"],
	[211,"meal0",1,"小陆要赶早班车，能带份热葱油饼吗？"],
	[202,"rice",3,"让早市的客人尝尝今年的新米。"],
	[206,"lotus",2,"住院部的阿姐想熬汤，带些带泥的藕。"],
	[212,"greens",2,"山上不好种菜，这两天只吃了咸菜。"],
	[207,"mushroom",2,"林场干菇泡开了鲜，送去山上的茶馆。"],
	[205,"mandarin",3,"给值班的保安送一袋果园里刚摘的橘子。"],
	[215,"kit",1,"码头班长在补仓，把医药箱也带一份。"],
	[216,"rice",2,"海风太大，风场几个人在里面困了半天。"],
	[223,"tea",2,"往南过海峡，捎上茶叶陪守塔人熬夜。"],
	[218,"egg",2,"老街新开了蛋挞铺，第一锅缺点料。"],
	[219,"meal2",1,"鱼市摊主惦记着家里的桂花蜜藕。"],
	[218,"fish",2,"夜市的鱼丸汤等着下锅，趁鲜送去。"],
	[221,"banana",2,"海滩的甜品铺来信，想试一试山里的蕉。"],
	[222,"coconut",2,"挖开的青椰里放米，烧起来一股椰香。"],
	[223,"meal6",1,"海上还有人亮着灯，给他们送份小黄鱼。"],
	[201,"kelp",2,"好久没回城了，代我把海带递给老邻居。"],
	[225,"egg",2,"帮桑田的早点铺带盒鸡蛋，明早还要摊饼。"],
	[224,"greens",2,"织布班下了夜工想吃一碗青菜面，替他们捎两把新菜。"],
	[230,"tea",2,"窑边闷热，带点茶给师傅们解渴。"],
	[228,"kit",1,"天文台修电缆扭了手腕，帮忙带个医疗包。"],
	[227,"honey",1,"松岭值夜班的人嗓子哑了，带瓶蜂蜜下山。"],
	[226,"meal0",1,"给今天开馆的讲解员捎一份葱油饼。"],
	[231,"rice",2,"潮汐港今天到了一船人，厨房要多煮两锅饭。"],
	[232,"flour",2,"蚝湾的早点摊要做海蛎饼，替摊主送两袋面粉。"],
	[229,"fish",2,"温泉旁的旅店要做鱼汤，想要两尾新鲜的鱼。"],
	[234,"flour",2,"白帆湖的旅店要烤一炉面包，捎上两份面粉。"],
	[235,"tea",2,"牧场这几天要赶制奶酪，给守夜的牧人带两罐茶。"],
	[236,"egg",3,"木桥边的小店要做一锅热汤，替他们带三枚鸡蛋。"],
	[238,"honey",2,"钟楼收了新一批香料，来信说还缺两瓶蜂蜜。"],
	[240,"kit",1,"山下的巡线员在杉谷等急救包，经过旅舍别忘了带。"],
	[239,"greens",2,"海边果园的采摘工要加餐，请送两捆青菜过去。"],
	[226,"fish",2,"锦江的展馆招待远道而来的客人，想要两尾鱼。"],
	[237,"rice",3,"雪岭旅舍在收留路人。去山口时请带三袋大米。"],
	[242,"salt",3,"西崖刚来了一批小鱼，晾鱼架旁的人还缺三份海盐。"],
	[244,"fish",2,"磨坊的午饭要炖一锅鱼汤，帮我挑两尾鲜鱼送去。"],
	[245,"honey",2,"东港小馆要做甜点。替酒庄送去两瓶蜂蜜，好吗？"],
	[241,"flour",3,"白城的烘焙坊刚接了大单。劳驾，带三袋新面粉去港里。"],
	[243,"tomato",3,"酒庄正准备晚宴，少三颗熟透的番茄。"]
]
const SECTIONS=["选购","换零件","邻里托付"]
var host
var east
var w
var g
var pantry
var place={}
var section=0
var rows=[]
var cursor=0
var note=""
var positive=false
var catches=[]
var spent={}
var completed={}
var order=-1
var earnings=0
var turnover=0
var stock_day=0

func _init(a):
	host=a
	east=host.east
	w=host.w
	g=host.g
	pantry=w.hamlets.supper

func state():
	return {"spent":spent.duplicate(),"completed":completed.duplicate(),"order":order,
		"earnings":earnings,"turnover":turnover,"date":stock_day}

func restore(d):
	if not d is Dictionary:d={}
	order=int(d.get("order",-1))
	if not Sites.valid(order):order=-1
	completed.clear()
	if d.get("completed") is Dictionary:
		for key in d.completed:
			if Sites.valid(int(key)):completed[int(key)]=maxi(1,int(d.completed[key]))
	earnings=clampi(int(d.get("earnings",0)),0,999999999)
	turnover=clampi(int(d.get("turnover",0)),0,999999999)
	spent.clear()
	if d.get("spent") is Dictionary:
		for key in d.spent:spent[str(key)]=clampi(int(d.spent[key]),0,64)
	stock_day=int(d.get("date",0))
	refresh()
	reset()

func refresh():
	if stock_day==w.night_count:return
	spent.clear()
	stock_day=w.night_count

func title(key):
	if key.begins_with("creel/"):
		var d=catches[int(key.get_slice("/",1))]
		return "%s    %.2f kg"%[d.name,d.kg] if d.kg>.0 else d.name
	if INFO.has(key):return INFO[key][0]
	if key.begins_with("meal"):return Book.DISHES[int(key[-1])].name
	var i=Book.ingredient(key)
	return Book.FOODS[i] if i>=0 else key

func quantity(k):
	if k.begins_with("creel/"):return 1
	if k=="kit":return g.kits
	if k.begins_with("meal"):return pantry.meals[int(k[-1])]
	if host.fruit.has(k):return host.fruit[k]
	return pantry.amount(k)

func remove(k):
	if quantity(k)<1:return false
	if k=="kit":g.kits-=1
	elif k.begins_with("meal"):pantry.meals[int(k[-1])]-=1
	elif host.fruit.has(k):host.fruit[k]-=1
	else:return pantry.take(k)
	return true

func receive(k):
	if k in EFFECT:
		host.restore_meal(EFFECT[k][0],EFFECT[k][1])
	elif k=="clinic":
		if g.health>=g.maxhp() and not (g.camp.enabled and g.camp.d.bleed):return false
		g.health=g.maxhp()
		if g.camp.enabled:g.camp.d.bleed=false
	elif k in ["round","battery"]:
		g.ammo[g.MAGS[g.weapon]]+=g.CAP[g.weapon]
		if k=="battery":g.kits+=1
	elif k=="kit":g.kits+=1
	elif k=="bike":
		for item in ["rice","egg","salt"]:
			if pantry.amount(item)>=999999:return false
		for item in ["rice","egg","salt"]:pantry.add(item)
	elif host.fruit.has(k):host.fruit[k]+=1
	else:return pantry.add(k)
	return true

func goods():
	if place.kind=="stall":return BOOTHS[place.booth]
	var list=SHOPS[place.kind].duplicate()
	if place.kind in ["shop","mart","arcade","noodle","cheese","pergola","post","tasca","moinho","bodega","isle_kiosk"]:
		var e=ERRANDS[place.town-Sites.FIRST][1]
		if not e.begins_with("meal") and not list.has(e):list.push_front(e)
	return list

func token(k):return "%s.%s"%[place.code,k]

func left(k):
	if k in ["drink","clinic"]:return 99
	return maxi(0,(3 if k in ["kit","battery","round"] else (8 if place.kind=="stall" else 5))-spent.get(token(k),0))

func price(k):
	var amount=PRICES.get(k,6)
	if place.kind in SCALES:amount=maxi(2,amount-2)
	if place.kind=="stall":amount=maxi(2,amount-1)
	return amount

func offer(k):
	if k.begins_with("creel/"):return catches[int(k.get_slice("/",1))].price
	var gain=PRICES.get(k,6)
	return maxi(1,floori(gain*.64))+(1 if place.kind=="stall" and gain>6 else 0)

func reset():
	place={}
	note=""
	rows.clear()

func open(counter):
	if g.page!="" or w.riding() or w.in_battle():return false
	var seller=east.life.actors.get(counter.get("id",-1))
	if seller and w.threat.safety.busy(seller):
		g.notice("店主正在避难，等街上安全后再来。")
		return true
	refresh()
	place=counter
	note=""
	positive=false
	section=0
	cursor=0
	if order!=-1 and place.town==ERRANDS[order-Sites.FIRST][0] and place.kind!="vend":section=2
	reload_rows()
	if east.life:east.life.timer=.0
	g.sound("click",-14,.85)
	g.burst=0
	g.menu("eastshop")
	return true

func close():
	g.menu("")

func reload_rows():
	rows=[]
	match section:
		0:
			if place.kind=="table":
				for k in host.fruit:
					if quantity(k)>0:rows.append(k)
				rows.append_array(["cook","music","rest","save"])
			else:rows=goods()
		1:
			if place.kind=="stall" and place.booth in [1,5] or place.kind in ["noodle","mart"]:
				catches=w.fish.market_rows()
				for i in catches.size():rows.append("creel/"+str(i))
			for k in Book.KEYS+host.fruit.keys():
				if quantity(k)>0:rows.append(k)
		2:
			rows=["work"]
			if order!=-1:rows.append("route")
			if order!=-1:rows.append("cancel")
	cursor=clampi(cursor,0,maxi(0,rows.size()-1))

func status(line,good=false):
	note=line
	positive=good
	g.sound("ping" if good else "click",-12,1.09 if good else .66)

func choose(section_id):
	if section_id not in range(3) or place.kind=="vend":return
	if section_id==1 and place.kind=="table":return
	section=section_id
	cursor=0
	note=""
	reload_rows()

func scale_order():
	if place.get("kind","") not in SCALES:return
	east.visits.launch(place,"weigh")

func key(code):
	match code:
		KEY_Q:scale_order()
		KEY_ESCAPE,KEY_BACKSPACE:close()
		KEY_UP,KEY_W:scroll(-1)
		KEY_DOWN,KEY_S:scroll(1)
		KEY_LEFT,KEY_A:turn(-1)
		KEY_RIGHT,KEY_D,KEY_TAB:turn(1)
		KEY_ENTER,KEY_KP_ENTER,KEY_E:confirm()
	return true

func scroll(i):
	if rows.is_empty():return
	cursor=posmod(cursor+i,rows.size())
	note=""
	g.sound("click",-18,1.06)

func turn(side):
	var dest=posmod(section+side,3)
	if dest==1 and place.kind=="table":dest=posmod(dest+side,3)
	choose(dest)

func action(s):
	var id=s.trim_prefix("east_")
	if id=="exit":close()
	elif id=="scale":scale_order()
	elif id=="confirm":confirm()
	elif id.begins_with("tab"):choose(int(id[-1]))
	elif id.begins_with("row"):
		var i=int(id.substr(3))
		if i<0 or i>=rows.size():return
		if cursor==i:confirm()
		else:
			cursor=i
			note=""

func confirm():
	if place.is_empty() or rows.is_empty() or g.page!="eastshop":return
	refresh()
	var k=rows[cursor]
	if section==2:do_order(k)
	elif section==1:
		if k.begins_with("creel/"):
			var coins=w.fish.sell(int(k.get_slice("/",1)))
			if coins>0:
				g.scrap+=coins
				turnover+=coins
				status("卖出"+title(k)+"，收下 %d 零件。"%coins,true)
			else:status("鱼篓里已经没有这条鱼了。")
		elif remove(k):
			var payment=offer(k)
			g.scrap+=payment
			turnover+=payment
			status("交给摊主一份"+title(k)+"，收下 %d 零件。"%payment,true)
		else:status("行囊里已经没有了。")
	elif place.kind=="table":
		if host.fruit.has(k):
			if remove(k):
				host.restore_meal(14,48)
				status("吃完一份"+title(k)+"，恢复了体力。",true)
		elif k=="cook":
			close()
			pantry.open()
			return
		elif k=="music":
			w.soundtrack=not w.soundtrack
			status("打开收音机。" if w.soundtrack else "关掉了音乐。",true)
		elif k=="rest":
			close()
			host.use_bed()
			return
		elif k=="save":
			close()
			if g.save():g.notice("写好日记，进度已保存。")
			return
	elif left(k)<=0:status("这一档今天已经卖完，明天再来。")
	elif not g.cheats[2] and g.scrap<price(k):status("还缺 %d 个零件。"%(price(k)-g.scrap))
	elif not receive(k):status("暂时无需处理，或背包已经装满。")
	else:
		if not g.cheats[2]:g.scrap-=price(k)
		spent[token(k)]=spent.get(token(k),0)+1
		status("已拿到"+title(k)+"。" if k not in EFFECT and k!="clinic" else "享用完毕。" if k!="clinic" else "伤口已处理。",true)
	reload_rows()

func reward(origin):
	var req=ERRANDS[origin-Sites.FIRST]
	var km=Sites.pos(origin).distance_to(Sites.pos(req[0]))*.001
	return 33+roundi(km*14.)+PRICES.get(req[1],26)*req[2]+(20 if not completed.has(origin) else 0)

func current():
	return order if order!=-1 else place.town

func do_order(choice):
	var origin=current()
	var req=ERRANDS[origin-Sites.FIRST]
	if choice=="route":
		east.atlas.destination=req[0]
		status("已在舆图标出目的地，驾车可看导航。",true)
		return
	if choice=="cancel":
		if east.atlas.destination==req[0]:east.atlas.destination=-1
		order=-1
		cursor=0
		status("托付已退回，物品仍在身上。")
		return
	if order<0:
		if completed.get(origin,-1)==w.night_count:
			status("今天这批已经送完，明早再来。")
			return
		order=origin
		east.atlas.destination=req[0]
		status("已接单，物品随身保管，送到再扣。",true)
		return
	if place.town!=req[0]:
		status("前往"+Sites.name_of(req[0])+"，任意店铺柜台都能签收。")
		return
	if quantity(req[1])<req[2]:
		status("还少 %d 份%s。"%[req[2]-quantity(req[1]),title(req[1])])
		return
	var amount=reward(origin)
	for j in req[2]:remove(req[1])
	completed[origin]=w.night_count
	g.scrap+=amount
	g.points(65)
	earnings+=1
	if east.atlas.destination==req[0]:east.atlas.destination=-1
	order=-1
	cursor=0
	status("已签收，收到 %d 零件和 65 经验。"%amount,true)

func label(k):
	if section==2:
		if k=="route":return "重新标出送达地点"
		if k=="cancel":return "退回托付"
		if order==-1:return "接下这份托付"
		return "交付货品" if place.town==ERRANDS[order-Sites.FIRST][0] else "查看交货方式"
	if k=="cook":return "打开饭盒"
	if k=="music":return "关掉收音机" if w.soundtrack else "打开收音机"
	if k=="rest":return "睡到六小时后"
	if k=="save":return "写日记，保存进度"
	return title(k)

func caption(k):
	if section==2:return "此行可以自由探索，送到后才收取货物。"
	if k.begins_with("creel/"):return "整尾出售，按实重、品种结算。"
	if section==1:return "交出一份"+title(k)+"，换得 %d 个零件。"%offer(k)
	if k in INFO:return INFO[k][1]
	match k:
		"cook":return "检查食材和成品，想下厨时走到灶台边。"
		"music":return "切换旅途背景音乐。"
		"rest":return "附近安全时可入睡，醒来自动保存。"
		"save":return "记录当前位置、随身物品与托付。"
	return "带回灶台，用 0 打开饭盒做菜。"

func draw(u):
	if place.is_empty():return
	var x=924.
	var y=51.
	var tea=place.kind=="table"
	if place.kind in SCALES:
		u.box(x-254.,y+653.,238.,145.,Color("0d1d21f9"))
		u.txt("替摊主分货",x-235.,y+692.,21,u.WHITE)
		u.txt("按重量配齐三份订单",x-235.,y+722.,16,u.ASH)
		u.btn("east_scale","接班",x-237.,y+739.,204.,46,true,"Q",18)
	var length=621.
	var t=Color("efca83")
	var light=Color("9cb8b2")
	var bg=Color("0d1d21f9")
	u.box(0,0,1600,900,Color("04141c48"))
	u.box(x,y,length,798,bg)
	u.box(x+32.,y+30,4,49,t)
	u.txt(Sites.name_of(place.town)+"    /    "+w.time_text(),x+54,y+46,16,light)
	u.txt(place.title,x+53,y+84,29,u.WHITE)
	u.txt("零件    "+("∞" if g.cheats[2] else str(g.scrap)),x+length-36,y+81,21,t,u.cn,2)
	for j in 3:
		if place.kind=="vend" and j>0:continue
		if tea and j==1:continue
		var tx=x+32+186*j
		var r=Rect2(tx,y+106,181.,48.)
		u.active["east_tab"+str(j)]=r
		u.box(tx,y+106,181.,48.,Color("2d4448") if section==j or r.has_point(u.mouse) else Color("172b30"))
		if section==j:u.box(tx,y+151,181.,3.,t)
		u.txt("家里" if j==0 and tea else SECTIONS[j],tx+90,y+137,19,t if section==j else u.ASH,u.cn,1)
	if section==2:
		var origin=current()
		var req=ERRANDS[origin-Sites.FIRST]
		u.txt("在途委托" if order!=-1 else "街坊来信",x+36,y+201,19,u.GREEN)
		u.txt("已送 %d 次    /    %d 个街区"%[earnings,completed.size()],x+length-35,y+201,16,light,u.cn,2)
		u.txt(Sites.name_of(origin)+"   →   "+Sites.name_of(req[0]),x+36,y+250,26,u.WHITE)
		u.txt(req[3],x+36,y+288,18,u.ASH)
		u.box(x+36,y+314,548.,72.,Color("192f32"))
		u.txt(title(req[1])+"   × %d"%req[2],x+53,y+359,20,u.WHITE)
		u.txt("随身 %d"%quantity(req[1]),x+260,y+358,18,u.GREEN if quantity(req[1])>=req[2] else t)
		u.txt("报酬  %d 零件"%reward(origin),x+567,y+359,19,t,u.cn,2)
	else:
		var line="价钱    /    零件"
		if section==1:line="可换零件"
		elif tea:line="在家休息"
		u.txt("行囊里的食材" if section==1 else ("餐桌" if tea else "今日供应"),x+37,y+193,17,light)
		if not tea:u.txt("持有",x+336,y+193,17,light,u.cn,1)
		u.txt(line,x+579,y+193,17,light,u.cn,2)
	var start=clampi(cursor-4,0,maxi(0,rows.size()-8))
	for i in range(start,mini(start+8,rows.size())):
		var k=rows[i]
		var top=y+(406. if section==2 else 211.)+50.*(i-start)
		var row=Rect2(x+33,top,554.,47.)
		var sel=cursor==i
		u.active["east_row"+str(i)]=row
		if sel or row.has_point(u.mouse):u.box(row.position.x,top,554.,47.,Color("2e484b") if sel else Color("25383b"))
		if sel:u.box(row.position.x,top,3.,47.,t)
		u.txt(label(k),x+49,top+31,20,t if sel else u.WHITE)
		if section==2:continue
		if tea:
			if host.fruit.has(k):u.txt("吃一份   /   剩 %d"%quantity(k),x+569,top+30,17,u.ASH,u.cn,2)
			continue
		if k in Book.KEYS or k in host.fruit or k=="kit":
			u.txt(str(quantity(k)),x+336,top+31,18,u.ASH,u.nums,1)
		if section==1:u.txt("+%d"%offer(k),x+569,top+31,20,u.GREEN,u.nums,2)
		else:
			if left(k)>0:
				if left(k)<99:u.txt("余 %d"%left(k),x+424,top+31,16,light)
				u.txt("%d"%price(k),x+569,top+31,20,t,u.nums,2)
			else:u.txt("售完",x+569,top+31,17,light,u.cn,2)
	if rows.is_empty():u.txt("行囊里暂时没有能交换的食材。",x+39,y+280,19,u.ASH)
	if rows.size()>8:
		u.box(x+594,y+211,3,399,Color("244042"))
		u.box(x+594,y+211+399.*start/rows.size(),3,399.*8./rows.size(),t)
	if not rows.is_empty():u.txt(caption(rows[cursor]),x+39,y+641,17,u.ASH)
	if note!="":u.txt(note,x+39,y+676,18,u.GREEN if positive else t)
	else:u.txt("↑ ↓  选择       ← →  切换       E  确认",x+39,y+676,16,light)
	u.btn("east_exit","离开",x+34,y+705,182,57,false,"ESC",20)
	if not rows.is_empty():
		var text="确认购买"
		if section==1:text="换零件"
		elif section==2 or tea:text=label(rows[cursor])
		u.btn("east_confirm",text,x+230,y+705,356.,57,true,"E",20)
