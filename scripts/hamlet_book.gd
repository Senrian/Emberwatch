extends RefCounted
# One page per region, keyed by permanent site IDs. Order is editorial,
# separate from both the navigation map and the saved stamp collection.
const PAGES=[
	["雪岭与东海", [35,36,37,38,39,40,41,42]],
	["沿边长路", [43,44,45,46,47,48,49,50]],
	["北岸近郊", [1,2,3,4,5,6,7,8,9]],
	["山地哨线", [10,11,12,13,14,15,16,17,18]],
	["雪松与河谷", [19,20,21,22,23,24]],
	["南岸和牧谷", [25,26,27,28,29,30]],
	["四座空港", [31,32,33,34]],
	["沿河邮亭", [51,52,53,54,55,56,57]],
	["离岸三岛", [101,102,103]]
]
const METHOD=["持续按压","听点敲击","左右交织","蓄力转动","分层拣选"]
var w
var g
var h
var active=false
var chapter=0
var index=0

func _init(host):
	h=host
	w=h.w
	g=h.g

func region():
	return PAGES[chapter][1]

func selected():
	return region()[index]

func seen(part):
	var n=0
	for id in part:
		if h.served.has(id):n+=1
	return n

func point_name(id):
	if id>=101:return w.Isles.NAMES[id-101]
	if id>=51:return w.mail.PLACES[id-51]
	return w.NAMES[id]

func open():
	active=true
	var id=w.viewed
	if w.mail.chart_open:id=51+w.mail.current
	elif h.active>0 and h.active>=51:id=h.active
	if not h.sites.has(id):id=41
	for j in PAGES.size():
		var list=PAGES[j][1]
		if list.has(id):
			chapter=j
			index=list.find(id)
			break
	w.mail.chart_open=false
	w.isles.chart=false
	w.rescue.chart=false
	w.logtab=false

func close():
	active=false
	if selected()<51:w.viewed=selected()

func reachable(id):
	if g.cheats[2] or id>=101:return true
	if id>=51:return w.mail.visited(id-51)
	return w.fast_link(id)

func go():
	var id=selected()
	close()
	if not reachable(id):
		w.selected=-1
		w.mail.guide=-1
		if id>=51:
			w.mail.current=id-51
			w.mail.guide=id-51
		else:w.selected=id
		g.menu("")
		g.notice("先实地探访    ·    "+point_name(id)+" 已在罗盘上标出")
		return
	if id>=51 and id<101:
		w.mail.current=id-51
		w.travel(-3)
	else:w.travel(id)
	h.guide=id
	g.notice(point_name(id)+"    ·    沿金色圆环寻找"+h.sites[id].info[1]+"    /    9 收起",3.9)

func key(code):
	match code:
		KEY_ESCAPE,KEY_9:close()
		KEY_M:
			close()
			g.menu("")
		KEY_ENTER,KEY_KP_ENTER:go()
		KEY_UP,KEY_W:index=posmod(index-1,region().size())
		KEY_DOWN,KEY_S:index=posmod(index+1,region().size())
		KEY_LEFT,KEY_A:
			chapter=posmod(chapter-1,PAGES.size())
			index=0
		KEY_RIGHT,KEY_D:
			chapter=posmod(chapter+1,PAGES.size())
			index=0
	return true

func choose(act):
	if act=="wild_book":
		if active:close()
		else:open()
	elif active:
		if act=="wild_book_go":go()
		elif act.begins_with("wild_book_row_"):index=clampi(int(act.get_slice("_",3)),0,region().size()-1)
		elif act.begins_with("wild_book_area_"):
			chapter=clampi(int(act.get_slice("_",3)),0,PAGES.size()-1)
			index=0

func draw(u):
	var id=selected()
	var site=h.sites[id]
	var data=site.info
	var gold=u.AMBER
	var ink=Color("07171cfa")
	var soft=Color("2a4447")
	var paper=Color("e7dec5")
	u.box(90,44,1420,811,ink)
	u.box(90,44,1420,4,gold)
	u.txt("邻里手艺簿",128,111,36,paper)
	u.txt("印记    %02d / %d"%[h.served.size(),h.sites.size()],395,107,21,u.GREEN)
	u.txt("已帮忙  %d 次"%h.count,599,107,18,u.ASH)
	u.txt("首次完成六处，获得一点技能",884,107,17,u.ASH)
	u.btn("wild_book","返回舆图",1251,71,217,52,false,"9",19)
	u.box(127,144,1340,1,u.LINE)
	for i in PAGES.size():
		var part=PAGES[i]
		var y=168+65*i
		var r=Rect2(126,y,273,56)
		u.active["wild_book_area_"+str(i)]=r
		u.draw_rect(r,soft if i==chapter else (u.MUTED if r.has_point(u.mouse) else Color("0f232b")))
		if i==chapter:u.box(126,y,4,56,gold)
		u.txt(part[0],150,y+36,20,gold if chapter==i else u.WHITE)
		u.txt("%d / %d"%[seen(part[1]),part[1].size()],376,y+36,16,u.ASH,u.nums,2)
	for j in region().size():
		var entry=region()[j]
		var place=h.sites[entry]
		var y=168+65*j
		var row=Rect2(420,y,459,56)
		u.active["wild_book_row_"+str(j)]=row
		u.draw_rect(row,Color("345154") if index==j else (u.MUTED if row.has_point(u.mouse) else Color("10252a")))
		var stamped=h.served.has(entry)
		var done=h.served.get(entry,-1)==w.night_count
		var tone=u.GREEN if stamped else u.ASH
		u.draw_arc(Vector2(449,y+28),9.,0,TAU,20,tone,1.8,true)
		if stamped:u.draw_circle(Vector2(449,y+28),4.3,tone)
		u.txt(point_name(entry),475,y+35,19,u.WHITE)
		u.txt(place.info[4],686,y+35,17,u.ASH)
		u.txt("已帮忙" if done else ("可探访" if reachable(entry) else "未勘测"),855,y+35,16,tone if done else gold,u.cn,2)
	u.box(905,169,562,573,Color("13292f"))
	var atlas_center=(Vector2(site.center.x,site.center.z)-w.Bounds.ATLAS_ORIGIN)*.25
	var area=Rect2((atlas_center-Vector2(228,85)).clamp(Vector2.ZERO,Vector2(1592,1878)),Vector2(456,170))
	u.draw_texture_rect_region(w.atlas,Rect2(905,169,562,210),area)
	var pin=Vector2(905,169)+(atlas_center-area.position)*Vector2(562./456.,210./170.)
	u.draw_circle(pin,12.,u.INK)
	u.draw_circle(pin,6.,gold)
	u.draw_arc(pin,19,0,TAU,40,gold,2.,true)
	u.txt(data[0],935,431,30,paper)
	u.txt(data[1],1431,430,22,u.GREEN,u.cn,2)
	u.txt(data[2]+"     /     "+METHOD[h.request(id)],936,480,19,gold)
	var quote=data[3]
	var cut=quote.find("，")+1
	if cut<2:cut=mini(21,quote.length())
	u.txt(quote.left(cut),936,532,18,paper)
	u.txt(quote.substr(cut),936,562,18,paper)
	u.box(936,590,494,1,u.LINE)
	var stamped=h.served.has(id)
	var status="今天已帮忙，明天再来" if h.served.get(id,-1)==w.night_count else ("印记已收录，今天可以再来" if stamped else "第一次帮忙可以盖上新印记")
	u.txt(status,936,632,17,u.GREEN if stamped else u.ASH)
	u.btn("wild_book_go","前往并指引工坊" if reachable(id) else "标记探索路线",934,661,501,59,true,"Enter",21)
	u.box(127,771,1340,1,u.LINE)
	u.txt("←  →  选择地区       ↑  ↓  选择聚落       回车  前往       9  返回",128,820,18,u.ASH)
	u.txt("抵达后按 9 找人，面向工作台按 E。",1464,820,18,paper,u.cn,2)
