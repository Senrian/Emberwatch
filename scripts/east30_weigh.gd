extends RefCounted
# Each of the three orders uses an obtainable subset of the actual tray.
# A service ticket is tied to its counter, day and slot so that reloading
# the game cannot change an order or pay for the same delivery twice.
const KIND=preload("res://scripts/east30_squares.gd").KINDS
const INGREDIENTS=["海鱼","葡萄","全麦面包"]
const ITEM=["fish","grape","flour"]
const TAKE=["鲜鱼","葡萄","面粉"]
const CALLS=[
	["阿远","给客船上的人准备的，分成一份就行。"],
	["玛丽娅","工人们午间休息，厨房正等着开工。"],
	["马丁","要带回村给母亲，她的手艺可好了。"],
	["阿卡","今天是我妹妹的生日，她会在院子里吃晚饭。"],
	["老林","这批装车前送到值班室，好让夜班吃得饱。"],
	["海伦","别包太沉，回去还要走一段石阶。"]]
const MINT=Color("92d5bc")
const CHALK=Color("f3e7ce")
const YELLOW=Color("ffc070")
const INK=Color("172f35")
const BG=Color("0e1f27f7")
const STEEL=Color("62767b")
const LIMIT=18
const PAY=9
var v
var e
var w
var g
var trade
var store
var kind=0
var token=""
var day=-1
var data={}
var tally=0
var bags=PackedInt32Array()
var aim=0
var order=0
var selected=0
var served=0
var ready=false
var correct=false
var measured=.0
var speed=.0
var ticket=""
var note=""
var delay=.0
var shown=0
var changed=false
var helped=false
var shake=.0

func _init(parent):
	v=parent
	e=v.e
	w=v.w
	g=v.g
	trade=e.activities.trade

func reset_day():
	if day==w.night_count:return
	day=w.night_count
	data.clear()

func state():
	return {"date":day,"receipts":data.duplicate(true),"total":tally}

func restore(d):
	if not d is Dictionary:d={}
	data.clear()
	day=int(d.get("date",-1))
	tally=clampi(int(d.get("total",0)),0,999999)
	if day==w.night_count and d.get("receipts") is Dictionary:
		for slot in e.squares.stalls:
			var key=e.activities.business_id(slot)
			var value=d.receipts.get(key)
			if not (value is Array) or value.size()!=3:continue
			data[key]=[clampi(int(value[0]),0,3),clampi(int(value[1]),0,63),bool(value[2])]
	reset_day()

func open():
	reset_day()
	store=v.current
	kind=KIND.find(store.kind)
	token=store.code
	var progress=data.get(token,[0,0,false])
	served=progress[0]
	selected=progress[1]
	helped=progress[2]
	delay=.0
	shake=.0
	measured=.0
	speed=.0
	load_order()
	if store.has("pos"):v.focus(store.pos+Vector3.UP*.19,.259,64.)

func stop():
	remember()
	store=null

func remember():
	if not store or day!=w.night_count:return
	data[token]=[served,selected,helped]

func load_order():
	bags.clear()
	note=""
	shown=0
	ready=false
	correct=false
	changed=true
	if served>=3:
		ticket="这一摊今天的三份订单都交完了。"
		note="可以继续买卖。明天再来，有新客人。"
		return
	var rng=RandomNumberGenerator.new()
	rng.seed=abs(hash(token))*1531+day*1147+served*7937
	order=posmod(rng.randi_range(0,5)+served,CALLS.size())
	for i in 6:
		var grams=0
		while grams==0 or grams in bags:grams=5*rng.randi_range([44,22,17][kind],[105,72,61][kind])
		bags.append(grams)
	var qty=[2,3,3][served]
	var choice=0
	while qty>0:
		var bit=1<<rng.randi_range(0,5)
		if (choice&bit)==0:
			choice|=bit
			qty-=1
	aim=mass(choice)
	ticket=CALLS[order][1]
	note="按 1 至 6 放上或取下，指针稳定后交货。"
	if helped:shown=hint()

func mass(mask):
	var amount=0
	for i in bags.size():
		if mask&(1<<i):amount+=bags[i]
	return amount

func hint():
	# Prefer an exact match with as little rearrangement as possible.
	var best=-1
	var effort=9999
	for mask in range(1,64):
		var difference=absi(mass(mask)-aim)
		if difference>LIMIT:continue
		var score=difference*10
		for i in 6:
			if (mask^selected)&(1<<i):score+=1
		if score<effort:
			best=mask
			effort=score
	return best

func step(dt):
	shake=maxf(.0,shake-dt)
	if delay>.0:
		delay=maxf(.0,delay-dt)
		if delay<=.0:load_order()
		return
	if served>=3:return
	var target=mass(selected)
	# Integrate the scale in small steps so the pointer is damped even
	# on a slow frame. Decimal grams only affect the visible needle.
	var n=maxi(1,ceili(dt/.0125))
	var step=dt/n
	for j in n:
		speed+=((target-measured)*181.-speed*17.66)*step
		measured+=speed*step
	ready=absf(target-measured)<2. and absf(speed)<9.
	correct=ready and absi(target-aim)<=LIMIT
	if ready and changed:
		changed=false
		if selected!=0 and correct:
			note="重量合适，按空格交给客人。"
			g.sound("click",-15.,1.25)
		elif selected!=0:
			note=("还差 %d 克。"%int(aim-target)) if target<aim else ("多了 %d 克，换一件轻些的。"%int(target-aim))

func key(code):
	if code in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:action("sc_sale")
	if code in [KEY_H,KEY_Q]:action("sc_hint")
	if code==KEY_R:action("sc_reset")
	if code==KEY_B:action("sc_back")
	if code>=KEY_1 and code<=KEY_6:action("sc_bag_"+str(code-KEY_1))

func action(id):
	if id=="sc_back":
		var was=store
		g.menu("")
		trade.open(was)
		return
	if day!=w.night_count:
		open()
		return
	if served>=3 or delay>.0:return
	if id=="sc_sale":
		if not ready:
			note="指针还在晃，先等一下。"
			return
		if not correct or absi(mass(selected)-aim)>LIMIT:
			shake=.31
			note="重量差得有点多，请重新称一遍。"
			g.sound("click",-10.,.58)
			return
		var exact=aim==mass(selected)
		var payment=PAY+(4 if exact and not helped else 0)
		served+=1
		tally+=1
		selected=0
		shown=0
		helped=false
		correct=false
		ready=false
		delay=1.226
		remember()
		g.scrap+=payment
		g.points(6 if served<3 else 25)
		note=("一克不差。  " if exact else "交货。  ")+"零件 +%d"%payment
		if served==3:
			if kind==1:e.activities.fruit.grape+=1
			else:e.activities.pantry.add(ITEM[kind],1)
			note+="    收摊分到"+TAKE[kind]+"一份。"
		g.sound("ping",-13.,.89+.057*served)
		g.save()
		return
	if id=="sc_hint":
		helped=true
		shown=hint()
		note="试试只把金色标记的几份放上去。"
	elif id=="sc_reset":
		selected=0
		note="秤盘已清空。"
	elif id.begins_with("sc_bag_"):
		var i=int(id.trim_prefix("sc_bag_"))
		if i<0 or i>5:return
		selected^=1<<i
		note="正在称重…"
	else:return
	changed=true
	correct=false
	ready=false
	g.sound("place",-16.,.82 if id=="sc_reset" else 1.04)
	remember()

func gauge(u,p,weight,goal):
	u.draw_circle(p,109.,STEEL)
	u.draw_circle(p,103.,Color("152630"))
	u.draw_circle(p,99.,CHALK)
	u.draw_arc(p,93.,-3.77,.628,91,Color("b99c74"),2.,true)
	var max_g=2500. if kind==0 else 2000.
	for i in 51:
		var dir=Vector2.RIGHT.rotated(lerpf(-3.77,.628,i/50.))
		u.draw_line(p+dir*92.,p+dir*(83. if i%5==0 else 89.),INK,1.5 if i%5==0 else 1.,true)
		if i%10==0:u.txt(str(roundi(max_g*i/50.)),p.x+dir.x*68.,p.y+dir.y*68.+4.,13,INK,u.nums,1)
	var target=lerpf(-3.77,.628,float(goal)/max_g)
	u.draw_arc(p,96.,target-.041,target+.041,9,Color("387e63"),7.,true)
	u.txt("公平秤",p.x,p.y+48.,15,INK,u.cn,1)
	u.txt("g",p.x,p.y+69.,15,STEEL,u.nums,1)
	var needle=lerpf(-3.77,.628,clampf(weight/max_g,.0,1.))
	var axis=Vector2.RIGHT.rotated(needle)
	u.draw_line(p-axis*16.,p+axis*84.,Color("ae412c"),3.,true)
	u.draw_circle(p,7.,INK)
	u.draw_circle(p,3.,Color("c28243"))

func draw(u):
	var x=784.+(sin(shake*92.)*shake*16. if shake>.0 else .0)
	var y=46.
	u.box(x,y,749.,806.,BG)
	u.box(x,y,749.,3.,YELLOW)
	u.txt(store.title+"   /   帮忙分货",x+35,y+52,26,u.WHITE)
	u.txt("当日    %d / 3"%served,x+708,y+49,18,MINT,u.cn,2)
	var done=served>=3 and delay<=.0
	if done:
		u.box(x+37,y+105,676.,354.,CHALK)
		u.txt("今日收据",x+374,y+184,34,INK,u.cn,1)
		u.draw_dashed_line(Vector2(x+86.,y+236.),Vector2(x+663.,y+236.),STEEL,1.6,7.)
		u.txt("完成   3  份        /        额外收获    "+TAKE[kind]+"  ×  1",x+374.,y+295,22,INK,u.cn,1)
		u.txt("累计分货    %d  份"%tally,x+374,y+362.,18,INK,u.cn,1)
		u.txt(note,x+374.,y+514.,21,MINT,u.cn,1)
	else:
		u.box(x+35,y+87,676,87,CHALK)
		u.txt(CALLS[order][0]+"     /     "+INGREDIENTS[kind]+"    %d 克"%aim,x+52.,y+122.,22,INK)
		u.txt(ticket,x+52.,y+154.,18,INK)
		gauge(u,Vector2(x+175.,y+301.),measured,aim)
		u.txt("秤上    /    克",x+335.,y+229.,18,u.ASH)
		u.txt(str(maxi(0,roundi(measured))),x+332.,y+303.,64,MINT if correct else u.WHITE,u.nums)
		u.txt("允许相差 %d 克"%LIMIT,x+334.,y+343.,18,u.ASH)
		u.txt("自己称准另加 4 零件" if not helped else "已请摊主帮忙",x+334.,y+377.,18,YELLOW)
		for i in bags.size():
			var on=bool(selected&(1<<i))
			var hint_bit=bool(shown&(1<<i))
			var b=Rect2(x+36.+i%3*228.,y+424.+floori(i/3.)*69.,218.,59.)
			u.active["sc_bag_"+str(i)]=b
			u.draw_rect(b,MINT if on else (Color("35505a") if b.has_point(u.mouse) else Color("243a44")))
			if hint_bit:u.draw_rect(b.grow(-2.),YELLOW,false,3.)
			u.txt(str(i+1),b.position.x+20.,b.position.y+36.,17,INK if on else u.ASH,u.nums)
			u.txt("%d g"%bags[i],b.get_center().x,b.position.y+37.,22,INK if on else u.WHITE,u.nums,1)
			if on:u.draw_circle(b.end-Vector2(21.,29.),4.,INK)
		u.txt(note,x+37.,y+597.,19,MINT if correct or delay>.0 else u.ASH)
		u.btn("sc_hint","摊主帮忙",x+36.,y+624.,198,58,false,"H",19)
		u.btn("sc_reset","清空",x+246.,y+624.,151,58,false,"R",19)
		u.btn("sc_sale","交货",x+408.,y+624.,302,58,correct,"空格",19)
	u.box(x+36,y+707,674.,1.,Color("37515b"))
	u.btn("sc_back","继续逛摊",x+36.,y+726.,326,53,false,"B",18)
	u.btn("visit_back","离开",x+375.,y+726.,335,53,false,"ESC",18)
