extends RefCounted
const WHITE=Color("f7f2e7")
const GREY=Color("b0c4bf")
const Y=Color("ffb35a")
const MINT=Color("74e3c1")
const RED=Color("ff745b")
const DARK=Color("0e1a20ed")
const CARD=Color("213238e9")
const LINE=Color("405256")
var c
var g
var u
var d
var p

func _init(camp):
	c=camp
	g=c.g
	p=c.packs

func t(s,x,y,fs=20,col=WHITE,align=0):
	u.txt(str(s),x,y,fs,col,u.cn,align)
func b(id,s,x,y,w=155,h=47,hi=false,fs=19):
	u.btn("war_"+id,s,x,y,w,h,hi,"",fs)
func band(x,y,w,h):
	u.box(x,y,w,h,CARD)

func draw(ui):
	u=ui
	d=c.d
	u.box(116,54,1368,797,DARK)
	u.border(116,54,1368,797,LINE)
	u.box(116,54,7,78,Y)
	if g.page=="pack":
		bag()
		return
	if g.page=="fieldmap":
		fieldmap()
		return
	t("北岸纪事",156,113,37)
	t("第 %03d 天   /   %s   /   %s"%[d.day,c.SEASONS[c.season()],c.region_name()],380,108,22,Y)
	t("居民 %d     食物 %d     药品 %d     零件 %d"%[d.pop,d.food,d.med,g.scrap],950,108,19,GREY)
	for i in 5:b("tab_"+str(i),["01    电台纪事","02    人员后勤","03    社区建设","04    装备工坊","05    收复战区"][i],156+i*258,149,246,56,i==c.tab,21)
	match c.tab:
		0:news()
		1:staff()
		2:industry(false)
		3:industry(true)
		4:fronts()
	u.box(157,724,1282,1,LINE)
	var due=d.day>=d.next
	t("尸潮已抵达城外" if due else "预计 %d 天后出现大规模进攻"%(d.next-d.day),157,766,20,RED if due else MINT)
	t("威胁方向    "+g.front_names(),157,803,17,GREY)
	b("community","回社区  F5",554,757,171,54)
	b("inventory","背包   I",739,757,148,54)
	b("rest","休整一天",901,757,149,54)
	b("hold","前线守城",1064,757,168,54,due)
	u.btn("resume","返回现场",1246,757,191,54,not due,"ESC",19)

func news():
	var r=c.current()
	var open=not r.is_empty()
	var haslog=d.journal.size()>0
	band(156,233,842,457)
	band(1018,233,420,457)
	var title="北岸联合守备队"
	var l1="天亮了。社区灯火还在，下一班巡逻队已经从广场出发。"
	var l2="前往收复战区选择一处目标，或回社区搜集物资。"
	var tail="T 键随时返回指挥台"
	if open:
		title=r[1]
		l1=r[2]
		l2=r[3]
	elif haslog:
		var rec=d.journal[maxi(0,c.log_index)]
		title=rec[1]
		l1=rec[2]
		l2=rec[3]
		tail="第 %d 天的决定    /    "%rec[0]+rec[4]
	t("●   新来电    /    FM  97.4" if open else "录音档案    /    FM  97.4",186,278,17,Y)
	t(title,185,339,35)
	paragraph(l1,187,390,775)
	paragraph(l2,187,465,775)
	if open:
		for i in 2:
			var x=186+i*395
			b("vote_"+str(i),r[4+i*2],x,553,377,55,i==0,20)
			var effect=r[5+i*2]
			var entries=PackedStringArray()
			for j in effect.size():
				if effect[j]!=0:entries.append(["粮","药","零件","人口","民心"][j]+"%+d"%effect[j])
			t("  ".join(entries),x+2,645,16,GREY)
	else:
		t(tail,187,580,20,MINT)
		if haslog:
			b("prev","早期记录",187,608,169)
			b("newer","近期记录",373,608,169)
	t("守备简报",1045,281,24)
	t("外线   %02d / 36  地段"%c.progress(),1045,329,20,MINT)
	u.bar(1045,348,364,7,c.progress()/36.0,MINT)
	t("常住  %d     民心  %d%%"%[d.pop,d.spirit],1045,399)
	t("累计守城   %d 次"%d.victories,1045,441,18,GREY)
	if d.order>=0:t(c.BUILD[d.order]+"施工中",1045,483,18,Y)
	paragraph(d.history[0] if d.history else "备战期可自由行动。逛社区、搜物资，按 T 回来安排工作。",1045,526,360,17)
	b("tab_4","查看战区  →",1045,611,360,50,true)

func paragraph(s,x,y,width,fs=20):
	var line=""
	for ch in s:
		if u.cn.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:
			t(line,x,y,fs,GREY)
			line=""
			y+=fs+9
		line+=ch
	t(line,x,y,fs,GREY)

func staff():
	band(156,231,777,462)
	t("可调动 %d / %d 队     每五名居民编为一队"%[c.idle(),c.teams()],185,279,22,Y)
	for j in 4:
		var y=318+85*j
		t(c.JOBS[j],189,y+31,22)
		t(["+3 粮食 / 天","+1 药品 / 天","+6 零件 / 天","+1 施工进度 / 天"][j],328,y+30,19,GREY)
		b("remove_"+str(j),"−",575,y,69)
		t("%02d"%d.jobs[j],705,y+33,24,MINT,1)
		b("assign_"+str(j),"+",762,y,69)
	band(952,231,486,462)
	t("日结预估",982,280,24)
	var net=c.income()
	t("食物 %+d    药品 %+d    零件 %+d"%[net[0]-2,net[1],net[2]],982,331,20,MINT)
	t("居民  %d   /   床位  %d"%[d.pop,c.beds()],982,391)
	t("民心   %d%%     离城   %d 人"%[d.spirit,d.losses],982,436)
	u.bar(982,459,409,8,d.spirit*.01,MINT)
	paragraph("每五人每日消耗一份粮，守备队另需两份。每四十人消耗一份药。过度拥挤会降低民心，缺粮缺药会有人离开。寒冬农产减少。",982,511,412,18)
	t("每次休整、守城或出勤推进一天。",982,652,18,Y)

func industry(gear):
	var names=c.GEAR if gear else c.BUILD
	var values=d.gear if gear else d.levels
	for i in 6:
		var x=156+(i%2)*646
		var y=228+int(i/2)*130
		band(x,y,634,115)
		t(names[i],x+21,y+43,23)
		t("Lv.%02d"%values[i],x+173,y+42,19,Y)
		t(c.MODS[i] if gear else c.BENEFIT[i],x+22,y+86,17,GREY)
		var price=45+values[i]*36 if gear else c.building_cost(i)
		var label=("改装  " if gear else "扩建  ")+str(price)
		if values[i]>=8:label="已满级"
		elif not gear and d.order==i:label="施工中"
		b(("gear_" if gear else "build_")+str(i),label,x+451,y+29,161,54,false,18)
	if gear:
		t("当前  "+g.GUNS[g.weapon]+"    状态 %d%%     工厂等级决定改装上限，目前最高 %d 级"%[c.wear(),mini(8,2+d.levels[2])],160,665,20,GREY)
		b("equip","整备  42 零件",1226,628,208,54,true)
	elif d.order>=0:
		t(c.BUILD[d.order]+"   ·   还需 %d 天"%ceili(d.work/float(c.rate())),160,666,21,Y)
		u.bar(504,653,913,12,1.0-float(d.work)/d.cost,MINT)
	else:t("选择一项工程，按天推进。为施工队分配更多人手可以缩短工期。",161,665,21,GREY)

func fronts():
	t("联防第 %02d 区   /   已收复 %02d 处"%( [d.region+1,c.progress()] ),158,259,21,Y)
	t("连续收复相邻地段，压力达到 100 可能丢失最外一站",771,258,18,GREY)
	for f in 4:
		var y=287+78*f
		band(157,y,1281,68)
		b("pick_"+str(f),g.N[f]+"线",172,y+10,119,47,c.selected==f)
		for j in 9:
			var xx=321+j*61
			var col=MINT if j<d.front[f] else (Y if j==d.front[f] else LINE)
			u.box(xx,y+16,49,36,col)
			t("%02d"%(j+1),xx+25,y+42,17,u.INK if col!=LINE else GREY,1)
		t(c.site(f) if d.front[f]<9 else "已贯通",890,y+44,20,WHITE)
		t("压力  %02d"%d.pressure[f],1120,y+42,18,RED if d.pressure[f]>=70 else Y)
		u.bar(1240,y+32,167,6,d.pressure[f]*.01,RED)
	var n=c.selected
	t(c.site(n)+"    /    "+c.S.TASKS[c.objective(n)],161,642,23)
	t(c.S.TAGS[c.objective(n)]+"    ·    预计 %d 名感染者   ·   出勤 1 天"%maxi(3,c.danger(n)-d.partial[n]),162,679,18,GREY)
	if c.progress()>=36:b("advance","进入下一联防区",1111,623,324,63,true)
	else:b("out","整装出城   →",1111,623,324,63,true,22)


func bag():
	t("随身物资",155,113,36)
	t("载重   %.1f / %.1f kg"%[p.weight(),p.limit()],411,108,22,Y)
	t("饱腹 %d     水分 %d     生命 %d"%[d.hunger,d.thirst,g.health],874,108,21,MINT)
	u.btn("resume","返回",1273,78,167,50,false,"ESC")
	var other=p.other()
	var depot=p.source!=""
	t("物品",182,183,18,GREY)
	t("背包",453,183,18,MINT)
	t(p.title if depot else "单件重量",597,183,18,GREY)
	for i in p.ITEMS.size():
		var y=202+i*43
		var id="war_item_"+str(i)
		var r=Rect2(156,y,617,42)
		u.active[id]=r
		u.box(156,y,617,42,Color("465c5a") if r.has_point(u.mouse) else (Color("55412e") if p.selected==i else CARD))
		if p.selected==i:u.box(156,y,4,42,Y)
		t(p.ITEMS[i],181,y+29,18,Y if p.selected==i else WHITE)
		t("× %02d"%d.pack[i],454,y+29,17,MINT if d.pack[i] else GREY)
		t(("× %02d"%other[i]) if depot else ("%.2f kg"%p.MASS[i]),605,y+29,17,WHITE)
	var j=p.selected
	band(803,172,635,361)
	t(p.ITEMS[j],831,228,32)
	t("单件  %.2f kg     ·     操作耗时 %.1f 秒"%[p.MASS[j],p.TIMES[j]],831,274,18,GREY)
	t(p.USE[j],831,328,20,WHITE)
	if depot:
		b("take","取一件",830,366,270,53,true)
		b("leave","存一件",1120,366,275,53)
	b("use","使用物品",830,443,270,54,not depot)
	if j in [0,5] and not c.field.active:b("give","上交社区",1121,443,274,54)
	elif p.source=="store":b("stow","寄存多余弹药",1121,443,274,54)
	band(803,554,635,240)
	t(("雨燕货箱     %.1f / 180 kg"%g.frontier.bike.weight()) if p.source=="bike" else "身体状态",830,600,22)
	t(("流血，尽快包扎" if d.bleed else "无出血")+"    ·    "+("负伤 %d 天"%d.injury if d.injury>0 else "行动正常"),830,646,20,RED if d.bleed else MINT)
	t(g.GUNS[g.weapon]+"    状态 %d%%"%c.wear(),830,691,20)
	if p.source=="bike":
		b("unload","尽量取出这类物品",830,717,270,48)
		b("load","整组存入",1121,717,274,48)
	elif p.source=="store":
		b("draw_0","取医疗包  ×%d"%d.armory[0],830,717,270,48)
		b("draw_1","取手雷  ×%d"%d.armory[1],1121,717,274,48)
	else:paragraph("超重会降低移速。使用物品时无法射击，被击中会中断。重返社区可把不常用的物资存进军需库。",830,734,569,17)

func fieldmap():
	var a=c.field
	t("外勤地图",156,115,35)
	t(c.site(a.line)+"      /      "+c.S.TASKS[a.kind],420,108,24,Y)
	u.btn("resume","返回",1274,80,159,46,false,"ESC")
	band(160,164,655,647)
	var origin=Vector2(487,490)
	var z=5.5
	for data in a.layout:
		var pt=origin+Vector2(data[0].x,data[0].z)*z
		var r=data[1]*z
		u.box(pt.x-r,pt.y-r,2*r,2*r,u.INK)
	for unit in g.swarm.live:
		var point=unit.pos-a.ORIGIN
		u.draw_circle(origin+Vector2(point.x,point.z)*z,4,RED)
	for crate in a.boxes:
		var q=crate-a.ORIGIN
		u.draw_circle(origin+Vector2(q.x,q.z)*z,4,MINT)
	for obj in a.objectives:
		var q=obj.p-a.ORIGIN
		u.draw_circle(origin+Vector2(q.x,q.z)*z,10,MINT if obj.done else Y)
	var point=g.player.position-a.ORIGIN
	u.tri(origin+Vector2(point.x,point.z)*z,-g.yaw,WHITE,11)
	t("车队",487,789,18,MINT,1)
	t("清除感染者   %d / %d"%[a.initial-g.swarm.live.size(),a.initial],863,246,29)
	t(c.S.TAGS[a.kind],863,312,20,Y)
	t("红色感染者     绿色补给     橙色任务点",863,382,18,GREY)
	paragraph("清理全区并完成任务，在南侧车队附近按 E 撤离。也可以呼叫车队接应。提前撤回会消耗一天，保留部分清剿进度。",863,446,499,20)
	b("withdraw","呼叫车队撤离" if a.complete() else "提前撤回社区",864,659,510,67,true,22)

func overlay(ui,quiet=false):
	u=ui
	d=c.d
	var a=c.field
	if a.active:
		u.box(34,32,332,260,Color("192b31"))
		t(c.site(a.line),54,76,26,Y)
		t(c.S.TASKS[a.kind],54,122,21)
		t("感染者剩余    %d"%g.swarm.live.size(),54,164,20,RED)
		t("M 区域图      I 背包",54,212,19)
		t("南侧车队撤离   /   E",54,264,19,MINT)
		for o in a.objectives:
			if not o.done:marker(o.p,c.S.TASKS[a.kind],Y)
		for crate in a.boxes:
			if crate.distance_to(g.player.position)<10:marker(crate,"E 物资箱",MINT)
		if a.complete() or (a.ORIGIN+a.ENTRY).distance_to(g.player.position)<8:marker(a.ORIGIN+a.ENTRY,"车队撤离",MINT)
		u.box(1341,32,226,245,Color("192b31"))
		u.tri(Vector2(1454,154),-g.yaw,WHITE,9)
		for z in g.swarm.live:
			var offset=z.pos-g.player.position
			if offset.length()<36:u.draw_circle(Vector2(1454,154)+Vector2(offset.x,offset.z)*2.65,3,RED)
		t("周围 36 米",1454,250,16,GREY,1)
	elif quiet:
		if d.day>=d.next:
			u.box(597,51,406,44,DARK)
			t("外城警报    %d 秒    G 立即迎战"%ceili(maxf(0,g.raid_countdown)),800,81,20,RED,1)
	else:
		var y=337 if g.cheats.has(true) else 294
		u.box(35,y,325,63,DARK)
		t("第 %03d 天   /   %s    T 指挥台"%[d.day,c.SEASONS[c.season()]],51,y+25,17,Y)
		t("人口 %d    民心 %d%%    I 背包"%[d.pop,d.spirit],51,y+50,16,GREY)
		if g.sanctuary.alert:
			u.box(553,169,494,46,DARK)
			var on_wall=g.sanctuary.roof
			var secs=ceili(g.sanctuary.alarm)
			var label=("预计 %d 秒后翻墙"%secs if secs>0 else "拦截翻墙者") if on_wall else "F6 增援"
			t("北墙   ×%d    /    "%g.sanctuary.inner_enemy+label,800,201,21,RED,1)
		elif d.day>=d.next and not g.fighting:
			t("尸潮临近  %d 秒    G  立即迎战"%ceili(maxf(0,g.raid_countdown)),800,188,20,RED,1)
	if d.bleed or d.thirst<20 or d.hunger<20:
		u.box(35,657,330,40,DARK)
		t("流血   H 处理伤口" if d.bleed else "补给不足   I 补充饮食",55,684,18,RED)
	if p.timer>0:
		u.box(653,537,294,49,DARK)
		t(("使用"+p.ITEMS[p.active] if p.active>=0 else "处理伤口")+"   %.1f s"%p.timer,800,569,19,WHITE,1)
		u.bar(653,586,294,6,1-p.timer/p.length_s,MINT)
	if c.wear()<36:
		u.box(1262,705,303,40,DARK)
		t("武器状态 %d%%   需要保养"%c.wear(),1283,733,17,Y)

func marker(pos,label,col):
	if g.cam.is_position_behind(pos):return
	var pt=g.cam.unproject_position(pos+Vector3.UP*1.7)-u.origin
	if pt.x<136 or pt.x>1460 or pt.y<172 or pt.y>744:return
	u.txt(label+"   %dm"%g.player.position.distance_to(pos),pt.x,pt.y,17,col,u.cn,1,true)
