extends Control
const WHITE=Color("f6f4e9")
const ASH=Color("bfccc8")
const AMBER=Color("ffaf4c")
const GREEN=Color("70f2c2")
const RED=Color("ff6a4f")
const BG=Color("0a151bea")
const MUTED=Color("233338e9")
const LINE=Color("b3d8cf3e")
const INK=Color("0b1719")
var g
var cn
var latin
var nums
var active={}
var origin=Vector2.ZERO
var mouse=Vector2.ZERO
var logo=preload("res://mark.svg")
var shade
const FORECAST=[
	["雪松镇    /    南门","木墙挡住风雪，灯下有人等一块刚烤好的面包。"],
	["白鹿河谷    /    双瀑潭","读完桥头的信，沿河去找最后一座邮亭。"],
	["南境    /    海萤渔港","在站台搭上晚班车，下车沿樱花道去海边。"],
	["西境    /    风铃牧谷","在牧场挤一罐牛奶，搭缆车去雪线上喝茶。"],
	["北岸全境    /    远行","按 M 打开舆图。驿站里有热饭、信件和床铺。"],
	["雾笛屿    /    三岛灯航","沿木栈桥向北，在引航台收听第一组灯号。"],
	["澄湾    /    金桂苑","走出院门，坐上第一班环线。值夜时留意南门。"],
	["白帆湖北岸    /    湖山","从烘焙坊出门，沿石板路南行，去水上机场看群山。"],
	["白城港    /    西屿","在钟楼前帮忙称鱼，沿海岸去找落帆崖的守灯人。"]
]
var vignette=-1
var curtain=null
var cover_opacity=.0
var previous_tick=0.
var trail_guide=false
var route_guide=false

func postcard():
	var chosen=-1
	if chosen<0 and mouse.y>=726. and mouse.y<836.:
		var x=0 if mouse.x>=103. and mouse.x<=294. else (1 if mouse.x>=306. and mouse.x<=500. else -1)
		if x>=0 and (mouse.y<779. or mouse.y>=789.):chosen=x+(2 if mouse.y>=789. else 0)
	if chosen<0 and Rect2(103,661,191,55).has_point(mouse):chosen=4
	if Rect2(306,661,194,55).has_point(mouse):chosen=5
	if Rect2(103,398,191,44).has_point(mouse):chosen=6
	if Rect2(1031,666,230,56).has_point(mouse):chosen=7
	if Rect2(1273,666,240,56).has_point(mouse):chosen=8
	var now=float(Time.get_ticks_msec())*.001
	var delta=minf(.083,now-previous_tick)
	previous_tick=now
	if chosen>=0 and chosen!=vignette:
		vignette=chosen
		var photo="res://assets/prints/journey"+str(vignette)+".jpg"
		curtain=load(photo) if ResourceLoader.exists(photo) else null
		cover_opacity=minf(cover_opacity,.59)
	cover_opacity=move_toward(cover_opacity,1. if chosen>=0 else 0.,delta*5.17)
	if cover_opacity<=0. or not curtain:return
	var extent=curtain.get_size()
	extent*=maxf(size.x/extent.x,size.y/extent.y)
	draw_texture_rect(curtain,Rect2((size-extent)*.5-origin,extent),false,Color(1,1,1,cover_opacity))

func init(game):
	g=game
	cn=g.k.font
	latin=SystemFont.new()
	latin.font_names=PackedStringArray(["Bahnschrift","Segoe UI","Arial"])
	latin.font_weight=700
	nums=SystemFont.new()
	nums.font_names=PackedStringArray(["Consolas","Menlo","Courier New"])
	nums.font_weight=600
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0,.25,.55,1])
	grad.colors=PackedColorArray([Color("061016fa"),Color("09141be5"),Color("101f263d"),Color("0b15181a")])
	shade=GradientTexture2D.new()
	shade.gradient=grad
	shade.fill_to=Vector2(1,0)
	shade.width=800

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func border(x,y,w,h,c,t=1.0):
	draw_rect(Rect2(x,y,w,h),c,false,t)

func txt(s,x,y,fs=21,c=WHITE,font=null,align=0,shadow=false):
	if font==null:font=cn
	var pos=Vector2(x,y)
	if align:pos.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x*align*.5
	if shadow:draw_string_outline(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,4,Color("02080a91"))
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func bar(x,y,w,h,f,c):
	box(x,y,w,h,Color("bbc9ce33"))
	box(x,y,w*clampf(f,0,1),h,c)

func stripes(x,y,count,col):
	for i in count:
		var p=Vector2(x+i*11,y)
		draw_colored_polygon(PackedVector2Array([p,p+Vector2(7,0),p+Vector2(1,13),p+Vector2(-6,13)]),col)

func button_at(pt):
	for s in active:
		if active[s].has_point(pt-origin):return s
	return ""

func btn(id,s,x,y,w,h=54,primary=false,note="",sz=21):
	var r=Rect2(x,y,w,h)
	active[id]=r
	var hover=r.has_point(mouse)
	var bg=AMBER if primary else MUTED
	if hover:bg=Color("ffd393") if primary else Color("3d5358")
	var fg=INK if primary else WHITE
	box(x,y,w,h,bg)
	if not primary:border(x,y,w,h,AMBER if hover else LINE,1.4)
	if hover:box(x,y,4,h,WHITE if primary else AMBER)
	txt(s,x+18,y+h*.5+sz*.36,sz,fg)
	if note!="":txt(note,x+w-16,y+h*.5+6,16,INK if primary else ASH,nums,2)

func _draw():
	if not g:return
	active.clear()
	origin=(size-Vector2(1600,900))*.5
	mouse=get_local_mouse_position()-origin
	draw_set_transform(origin)
	if g.page=="" and g.hud_hidden:return
	if g.frontier and g.frontier.enabled and g.frontier.photo and g.frontier.photo.active:
		if g.page=="album":
			g.frontier.photo.draw_album(self)
			return
		if g.page=="":
			g.frontier.photo.draw(self)
			return
	if g.page=="" and g.frontier and g.frontier.enabled and g.frontier.hearth.tea.seated:
		g.frontier.hearth.tea.draw(self)
		return
	if g.page=="delve":
		g.frontier.academy.lore.vault.draw(self)
		return
	if g.page=="seal":
		g.frontier.academy.lore.vault.panel(self)
		return
	if g.page=="familiar":
		g.frontier.academy.lore.panel(self)
		return
	if g.page=="skyride":
		g.frontier.academy.ride.draw(self)
		return
	if g.page=="lesson":
		g.frontier.academy.panel(self)
		return
	if g.page=="upright":
		g.frontier.east.activities.civic.piano.draw(self)
		return
	if g.page=="letters":
		g.frontier.east.activities.civic.letters_draw(self)
		return
	if g.page=="cookfire":
		g.frontier.east.stands.cook.draw(self)
		return
	if g.page=="stone":
		g.frontier.east.board.draw(self)
		return
	if g.page=="jingui":
		g.frontier.east.watch.draw(self)
		return
	if g.page=="visit":
		g.frontier.east.visits.draw(self)
		return
	if g.page=="checkpoint":
		g.frontier.east.guard.draw(self)
		return
	if g.page=="eastshop":
		g.frontier.east.activities.trade.draw(self)
		return
	if g.page=="supper":
		g.frontier.hamlets.supper.draw(self)
		return
	if g.page=="neighbor":
		g.frontier.road.dialogue(self)
		return
	if g.page=="home":home()
	elif g.page=="journey":
		box(-origin.x,-origin.y,size.x,size.y,Color("0a191f"))
		draw_texture_rect(g.frontier.atlas,Rect2(711,0,900,900),false)
		draw_texture_rect(shade,Rect2(676,0,956,900),false)
		draw_texture_rect(logo,Rect2(120,298,76,76),false)
		txt("北 岸  联 合 守 备 队    /    远 行",222,347,20,AMBER)
		txt("正在展开世界舆图",117,462,52,WHITE)
		txt("沿江去澄湾，翻过雪岭，在白城港等一班渡船。",121,522,21,ASH)
		var next=g.frontier.section
		var steps=g.frontier.LOAD_STEPS
		bar(121,583,492,4,float(next)/steps.size(),AMBER)
		var task=steps[next] if next<steps.size() else "各站就绪，准备出发"
		txt(task,121,630,19,WHITE)
		txt("%02d  /  %02d"%[next,steps.size()],613,630,18,AMBER,nums,2)
		txt("首次进入要装载地形与聚落，稍后可直接切换地区。",121,681,17,ASH)
	elif g.page=="restart":
		box(-origin.x,-origin.y,size.x,size.y,Color("041016c8"))
		box(490,312,620,276,BG)
		box(490,312,620,4,AMBER)
		txt("重新开始北岸纪事？",532,376,31)
		txt("新剧情将覆盖当前剧情存档。生存和爽局进度会保留。",532,429,19,ASH)
		btn("cancel_restart","保留进度",532,493,250,57,true,"Esc")
		btn("story","确认新建",815,493,250,57)
	elif g.page=="":ingame()
	else:
		box(-origin.x,-origin.y,size.x,size.y,Color("041016ac"))
		match g.page:
			"war","pack","fieldmap":g.camp.room.draw(self)
			"map":map_panel()
			"atlas":g.frontier.map_panel(self)
			"lodging":g.frontier.stays.panel(self)
			"ledger":g.frontier.relay.ledger.panel(self)
			"dial":g.frontier.hollow.draw_radio(self)
			"watch":g.frontier.outpost.draw(self)
			"carpentry":g.frontier.hearth.trades.panel(self)
			"sleep":g.frontier.hearth.bed_menu(self)
			"skills":talents()
			"cheat":cheats()
			"pause":pause_panel()
			"restore":
				box(473,301,654,299,BG)
				box(473,301,654,4,AMBER)
				var manual=g.restore_choice=="manual"
				txt("读取"+("手动" if manual else "自动")+"存档？",507,366,32)
				txt(g.slot_label()+"    /    "+(g.manual_stamp if manual else g.auto_stamp),508,416,20,GREEN)
				txt("当前未保存的进度将丢失。",508,459,18,ASH)
				btn("pause","返回",508,502,275,57,false,"Esc")
				btn("load_ok","确认读档",802,502,289,57,true)
			"help":help_panel()
			"lost","won":result()
	if g.msg_time>0 and g.page!="home":
		var y=655 if g.page=="" else (668 if g.page=="atlas" else 835)
		var w=cn.get_string_size(g.feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+56
		box(800-w*.5,y,w,39,Color("09151bdb"))
		box(800-w*.5,y,3,39,AMBER)
		txt(g.feedback,800,y+27,19,WHITE,cn,1)

func home():
	postcard()
	draw_texture_rect(shade,Rect2(-origin,size),false)
	box(0,0,1600,4,Color("ffaf4cb5"))
	draw_texture_rect(logo,Rect2(95,84,54,54),false)
	txt("NORTH COAST   /   CIVIL DEFENSE",169,107,18,AMBER,latin)
	txt("北 岸  联 合 守 备 队",169,135,16,ASH)
	txt("余烬防线",88,278,103,WHITE)
	txt("E  M  B  E  R  W  A  T  C  H",101,326,27,AMBER,latin)
	stripes(484,307,6,AMBER)
	txt("城门还在，城里就有明天。",102,385,23,WHITE)
	btn("wild_east","澄湾东岸",103,398,191,44,false,"E",19)
	btn("wild_highroad","花汐台地",306,398,194,44,false,"N",19)
	var has=g.slot_exists(g.story_path())
	btn("story_load" if has else "story","继续北岸纪事" if has else "长期剧情  ·  北岸纪事",103,455,277 if has else 397,64,true,"ENTER",22)
	if has:btn("restart","新剧情",391,455,109,64,false,"",19)
	for i in 2:
		var y=531+i*65
		btn("new" if i==0 else "fun","标准生存" if i==0 else "爽局模式",103,y,241 if g.have_save(i) else 397,55,false,"NEW" if i==0 else "F8",21)
		if g.have_save(i):btn("resume_new" if i==0 else "resume_fun","继续",355,y,145,55,false,">",20)
	btn("wild_start","继续远行" if g.slot_exists(g.frontier.slot()) else "开放世界",103,661,191,55,false,"F9",19)
	btn("wild_islands","三岛灯航",306,661,194,55,false,"D",19)
	btn("wild_cabin","雪松镇归途",103,726,191,53,false,"O",19)
	btn("wild_river","白鹿河谷",306,726,194,53,false,"R",19)
	btn("wild_south","南境电车",103,789,191,47,false,"S",19)
	btn("wild_west","西境牧谷",306,789,194,47,false,"W",19)
	btn("help","操作指南",103,845,191,41,false,"?",18)
	btn("exit","退出游戏",306,845,194,41,false,"×",18)
	btn("wild_sun","日原    ·    摩托环岛与云鲸灯塔",1031,535,482,54,true,"U",21)
	btn("wild_academy","星潮学院    ·    东翼夜巡",1031,601,482,54,false,"Y",21)
	btn("wild_lake","白帆湖北岸",1031,666,230,56,false,"L",20)
	btn("wild_port","西屿白城港",1273,666,240,56,false,"P",20)
	if vignette>=0 and cover_opacity>.62:
		var desc=FORECAST[vignette]
		box(907,745,606,108,Color("06141bcf"))
		box(1509,745,4,108,AMBER)
		txt(desc[0],1481,789,23,WHITE,cn,2)
		txt(desc[1],1481,826,18,ASH,cn,2)
	else:
		txt("守备区   01    /    北门",1492,809,21,WHITE,cn,2,true)
		txt("山 海 相 连     ·     V"+str(ProjectSettings.get_setting("application/config/version")),1492,842,16,AMBER,cn,2,true)

func settlement():
	box(36,38,332,76,BG)
	box(36,38,4,76,GREEN)
	txt("北岸社区",56,74,24)
	txt("●   安全",346,72,17,GREEN,cn,2)
	if g.camp.enabled:
		var d=g.camp.d
		txt("第 %d 天    ·    %s     %d 人    民心 %d%%"%[d.day,g.camp.SEASONS[g.camp.season()],d.pop,d.spirit],56,100,16,ASH)
		g.camp.room.overlay(self,true)
	else:txt("下一波    /    "+g.front_names(),56,99,17,ASH)
	if g.health<g.maxhp() or g.stamina<96:
		box(36,783,230,64,BG)
		txt("生命    %d    /    %d"%[g.health,g.maxhp()],54,813,18)
		bar(54,827,191,5,g.stamina/100,GREEN)
	if g.cheats.has(true):txt("F8    自定义规则已开启",56,144,16,GREEN,cn,0,true)
	interaction()
	if g.sanctuary.near=="":draw_circle(Vector2(800,450),1.75,Color("ffffff98"))
	box(409,815,782,47,Color("0b161bbf"))
	var lead="T   指挥台     I   背包" if g.camp.enabled else "M   城防图     Q   布防"
	txt(lead+"     E   互动     F6   北墙     G   迎战     F9   机场     F10   长垣",800,846,18,WHITE,cn,1)

func ingame():
	if g.frontier.enabled:
		if not g.frontier.riding() and not g.frontier.binoculars and g.frontier.academy.here(g.player.position):
			g.frontier.academy.draw(self)
			return
		if g.frontier.east.activities.civic.sports.active:
			g.frontier.east.activities.civic.sports.hud(self)
			return
		var community=g.frontier.hamlets
		if community.busy or community.hands.active() or community.leisure.active():
			community.draw(self)
			return
	if g.peaceful():
		settlement()
		return
	if g.hurt>0:
		border(-origin.x,-origin.y,size.x,size.y,Color(1,.12,.05,g.hurt*.54),100)
	if g.weapon in [2,6] and g.arms.aim>.94 and not g.building:
		draw_arc(Vector2(800,450),969,0,TAU,144,Color("05080afc"),1260)
		draw_arc(Vector2(800,450),340,0,TAU,100,Color("334045"),5)
		for i in [-1,1]:
			draw_line(Vector2(800+8*i,450),Vector2(800+342*i,450),INK,1.5)
			draw_line(Vector2(800,450+8*i),Vector2(800,450+342*i),INK,1.5)
			for j in 6:box(794,450+(j+1)*29*i,12,2,INK)
	if g.frontier.enabled:
		g.frontier.draw(self)
		if g.frontier.hearth.protected(g.player.position) and not g.frontier.riding():return
		if g.frontier.riding() or g.frontier.binoculars or g.frontier.isles.panel>=0:return
	else:city_overview()
	if not g.building:
		var aim=Vector2(800,450)
		if not g.ads:
			for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				var d=6+g.reticle*60+(10 if g.weapon==1 else 0)+g.run*4
				draw_line(aim+v*d,aim+v*(d+8),Color("0c0c0ce3"),4)
				draw_line(aim+v*d,aim+v*(d+8),WHITE,2)
		draw_circle(aim,3.45,Color("080d18c0"))
		draw_circle(aim,2.35,RED if g.ads else WHITE)
		if g.hit_timer>0:
			for j in 4:
				var v=Vector2.RIGHT.rotated(PI*.25+PI*.5*j)
				draw_line(aim+v*9,aim+v*19,RED if g.kill_mark else (AMBER if g.critical else WHITE),3)
			if g.critical:txt("爆头",835,430,19,AMBER,cn,0,true)
		if g.reload_time>0:
			box(731,539,138,33,BG)
			txt("装填中",800,564,18,WHITE,cn,1)
			bar(731,574,138,4,1-g.reload_time/g.RELOAD[g.weapon],AMBER)
	for h in g.hit_popups:
		if g.cam.is_position_behind(h.pos):continue
		var pt=g.cam.unproject_position(h.pos)-origin
		if pt.distance_to(Vector2(800,450))>560:continue
		txt(str(h.amount),pt.x+27,pt.y-18-(.65-h.time)*73,24 if h.head else 20,AMBER if h.head else WHITE,nums,1,true)
	if g.streak>=2:
		txt("× %02d  连杀"%g.streak,1194,421,24,AMBER,cn,2,true)
		bar(1082,430,109,3,g.streak_time/3.0,AMBER)
	if not g.frontier.enabled:
		loot_labels()
		g.districts.hint(self)
	# Equipment and vitals
	box(35,751,330,116,BG)
	box(55,781,26,7,GREEN)
	box(65,771,7,27,GREEN)
	txt("%03d"%maxi(0,g.health),94,800,40,WHITE,latin)
	txt("LV.%02d"%g.level,344,796,22,AMBER,latin,2)
	bar(56,813,288,9,g.health/g.maxhp(),GREEN if g.health>35 else RED)
	bar(56,828,288,4,g.stamina/100,ASH)
	txt("H  医疗包 × %d"%g.kits,56,855,16)
	txt("Z  手雷 × %d"%g.grenades,344,855,16,WHITE,cn,2)
	box(35,707,330,37,Color("111e22db"))
	txt("TAB   成长      %d / %d XP"%[g.xp,g.threshold()],54,732,17,ASH)
	if g.skill_pts:txt("+%d"%g.skill_pts,342,733,19,AMBER,nums,2)
	interaction()
	if g.camp.enabled and not g.frontier.enabled:g.camp.room.overlay(self)
	if g.building:build_hud()
	else:
		box(1262,752,303,115,BG)
		txt("0%d"%[g.weapon+1],1282,786,21,AMBER,nums)
		txt(g.GUNS[g.weapon],1323,786,20)
		txt(g.FIRE_MODES[g.weapon],1543,785,16,ASH,cn,2)
		txt("∞" if g.cheats[1] else "%02d"%g.mag[g.weapon],1280,850,56,WHITE if g.mag[g.weapon]>3 else RED,cn if g.cheats[1] else latin)
		txt("/   %03d"%g.reserve(),1372,847,24,ASH,nums)
		txt("R 装填",1545,846,16,ASH,cn,2)
		box(465,818,670,48,Color("0b161bd9"))
		var hints="Q  一键布防     B  建造    E  互动    F1 – F4  调防    F5  社区    F8  爽局"
		if g.camp.enabled:hints="T  指挥台     I  背包     E  互动     Q  布防     F5  社区     F6  北墙     F8  作弊"
		if g.camp.field.active:hints="M  战区图 / 撤回     I  背包     E  互动     F  手电     Z  手雷"
		if g.frontier.enabled:hints="M 舆图    E 互动    N 望远镜    B 营火    Q 护卫    X 架炮    O 守备"
		txt(hints,800,849,18,WHITE,cn,1)

func interaction():
	if g.frontier.enabled:return
	if g.frontier.at_gate():
		var gate_ok=g.gate_hp[g.closest()]>=g.maxgate()
		box(640,482,320,46,BG)
		txt("E    升起闸门，离开北岸" if gate_ok else "E    修复闸门",800,513,19,GREEN,cn,1)
		return
	if g.sanctuary.near=="" or g.camp.field.active:return
	var s=g.sanctuary
	if s.near=="wire":
		var label="拦阻网耐久   %d / 3"%s.wire if s.wire else "E   架设拦阻网   /   45 零件"
		box(666,740,268,40,BG)
		txt(label,800,767,17,GREEN,cn,1)
		return
	var hint={"person":"与居民交谈","gate":"操作隔离门","ladder":"登上社区北墙","table":"物资库"}[s.near]
	if s.near=="person":hint=s.ROLES[s.target]
	box(657,486,286,45,BG)
	txt("E    "+hint,800,517,19,GREEN,cn,1)

func loot_labels():
	for c in g.crates:
		if not c.node.visible:continue
		var p=c.p+Vector3.UP*1.88
		var d=p.distance_to(g.player.position)
		if d>35 or g.cam.is_position_behind(p):continue
		var pt=g.cam.unproject_position(p)-origin
		if pt.x<118 or pt.x>1482 or pt.y<192 or pt.y>729:continue
		var t="E   搜集补给" if d<4 else "◇  %d m"%roundi(d)
		txt(t,pt.x,pt.y,18,GREEN,cn,1,true)

func build_hud():
	var f=g.fort
	var s=f.slot
	var line=f.TIPS[s]
	if f.target:
		var a=f.target
		line="已有 "+f.NAMES[a.type]+"    X 回收"
		if a.type in [0,2]:line+="    耐久 %d / %d    左键修复 6"%[a.hp,f.LIFE[a.type]]
	draw_circle(Vector2(800,450),4,GREEN if f.legal else AMBER)
	box(428,714,744,150,BG)
	txt("建造  /  "+g.N[f.focus.x],449,746,20,AMBER)
	txt("左键部署    滚轮切换    右键退出",1148,745,18,ASH,cn,2)
	for i in 4:
		var x=448+i*177
		box(x,760,168,47,AMBER if i==s else MUTED)
		txt("%d  %s  %d"%[i+1,f.NAMES[i],f.COST[i]],x+84,791,18,INK if i==s else WHITE,cn,1)
	txt(line,800,843,18,WHITE,cn,1)

func tri(c,a,color,r):
	var points=PackedVector2Array()
	for v in [Vector2(0,-1.3),Vector2(.92,1),Vector2(0,.62),Vector2(-.92,1)]:points.append(c+v.rotated(a)*r)
	draw_colored_polygon(points,color)

func radar(c,z,big):
	var r=z*80
	box(c.x-r,c.y-r,2*r,2*r,Color("344447"))
	for i in 4:
		for j in 4:
			var corner=c+Vector2(-73+i*40,-73+j*40)*z
			var park=i+4*j in [5,10,3,12]
			box(corner.x,corner.y,26*z,26*z,Color("41625b" if park else "182a30"))
			if big and not park:border(corner.x+4,corner.y+4,26*z-8,26*z-8,LINE)
	border(c.x-r,c.y-r,2*r,2*r,ASH,3 if big else 1)
	border(c.x-75*z,c.y-75*z,70*z,70*z,GREEN,2 if big else 1)
	if big:txt("北岸社区",c.x-42*z,c.y-41*z,16,GREEN,cn,1,true)
	for i in 4:
		var d=g.DIR[i]
		var p=c+Vector2(d.x,d.z)*r
		var color=RED if g.gate_hp[i]<=0 else (AMBER if i in g.swarm.fronts else GREEN)
		var dim=Vector2(14,3)*z if i%2==0 else Vector2(3,14)*z
		draw_rect(Rect2(p-dim*.5,dim),color)
		if big:
			var t=p+Vector2(d.x,d.z)*49
			txt(g.N[i],t.x,t.y+7,18,color,cn,1,true)
	draw_circle(c,z*6,AMBER)
	if big:
		g.districts.markers(self,c,z)
		for obj in g.fort.items.values():
			var p=c+Vector2(obj.p.x,obj.p.z)*z
			box(p.x-2,p.y-2,4,4,GREEN)
	for box_item in g.crates:
		if box_item.node.visible:
			var p=c+Vector2(box_item.p.x,box_item.p.z)*z
			var side=6 if big else 2.55
			box(p.x-side*.5,p.y-side*.5,side,side,GREEN)
	for enemy in g.swarm.live:
		draw_circle(c+Vector2(enemy.pos.x,enemy.pos.z)*z,3.4 if big else 2.05,RED)
	var here=c+Vector2(g.player.position.x,g.player.position.z)*z
	tri(here,-g.yaw,INK,12 if big else 8)
	tri(here,-g.yaw,WHITE,10 if big else 6)

func panel(title,sub):
	box(197,85,1206,723,BG)
	border(197,85,1206,723,LINE)
	box(197,85,7,87,AMBER)
	txt(title,239,147,39)
	txt(sub,534,144,19,ASH)
	btn("resume" if g.playing else "home","返回",1228,112,132,48,false,"ESC",18)
	box(238,183,1122,1,LINE)

func map_panel():
	panel("战术调度","进城按 E 恢复设施   %d / 4     ·     西南炮兵营解锁火力支援"%g.districts.active.count(true))
	var p=Vector2(508,476)
	box(236,209,538,528,Color("14242a"))
	for j in 13:
		box(249+42*j,211,1,523,Color("9ab9b213"))
		box(237,217+42*j,532,1,Color("9ab9b213"))
	radar(p,1.81,true)
	txt("▲ 自身",243,775,17,WHITE)
	txt("■ 补给 / 设施",367,775,17,GREEN)
	txt("● 感染者",542,775,17,RED)
	txt("● 指挥中心",667,775,17,AMBER)
	txt("远程工程",811,236,24)
	txt("可用零件    "+("∞" if g.cheats[2] else str(g.scrap)),1356,236,19,AMBER,cn,2)
	for i in 4:
		var y=257+i*87
		box(807,y,554,76,Color("233338a0"))
		txt(g.N[i]+"   %d"%g.gate_hp[i],823,y+33,19,RED if g.gate_hp[i]==0 else WHITE)
		bar(825,y+51,98,5,g.gate_hp[i]/g.maxgate(),GREEN)
		btn("jump_"+str(i),"驻守",942,y+13,121,50,false,"F%d"%(i+1),18)
		btn("fix_"+str(i),"修门",1073,y+13,119,50,false,"25",18)
		btn("line_"+str(i),"布防",1202,y+13,144,50,false,"≤170",18)
	btn("shelter","北岸社区",807,624,270,53,false,"F5")
	btn("jump_5","城内街区",1092,624,269,53,false,"CITY")
	if g.fighting:btn("resume","继续防守",807,694,554,60,true,"ESC")
	else:
		btn("next","迎战   /   第 %02d 波"%g.wave,807,694,268,60,true,"G")
		btn("wild_open","北岸全境",1092,694,269,60,false,"F9 飞行")

func talents():
	panel("守军成长","Lv.%02d     /     技能点   %d     /     经验  %d / %d"%[g.level,g.skill_pts,g.xp,g.threshold()])
	var total=0
	for i in g.TRAITS.size():
		var col=i%3
		var x=235+381*col
		var y=201+124*floori(i/3.)
		var cap=g.skill_cap(i)
		var rank=g.skills[i]
		var pts=g.skill_price(i)
		total+=rank
		var tone=GREEN if rank==cap else AMBER
		box(x,y,365,113,MUTED)
		txt(g.TRAITS[i],x+17,y+34,22,WHITE)
		txt("%d / %d"%[rank,cap],x+213,y+32,17,tone,nums,2)
		txt(g.EFFECTS[i],x+17,y+67,16,ASH)
		for j in cap:
			var span=331./cap
			box(x+17+span*j,y+89,span-4,6,tone if j<rank else LINE)
		btn("skill_"+str(i),"已精通" if rank==cap else "升级   %d 点"%pts,x+232,y+14,119,45,g.skill_pts>=pts and rank<cap,"",16)
	txt("专长进度   %d / 100     ·     上方为每级效果。后八项专长升至第 5 级起每次花 2 点，第 8 级起花 3 点。"%total,239,725,17,GREEN)
	txt("探索、航邮、完成委托和防守都能积累经验。每次晋升获得 1 个技能点。",239,768,17,ASH)

func cheats():
	panel("爽局控制台","F8    /    随时切换，可单独开启")
	for i in 5:
		var y=216+i*88
		var on=g.cheats[i]
		box(239,y,1119,75,MUTED)
		txt(["全城无敌","无限弹药","自由建造","一击必杀","定身"][i],262,y+46,22,GREEN if on else WHITE)
		txt(["保护自己、城门、工事和指挥中心","免装填、射速提高，手雷和医疗包无限使用","建造和维修不消耗零件","枪械和哨戒炮命中即可击杀","让尸群原地停步，近身敌人仍会攻击"][i],467,y+46,19,ASH)
		btn("toggle_"+str(i),"已开启" if on else "已关闭",1140,y+11,195,52,on,"ON" if on else "OFF",19)
	btn("rich","补给与技能点",240,692,264,61,false,"+2000",19)
	btn("fixall","全城修复",523,692,264,61,false,"100%",19)
	btn("clear","清除尸群",806,692,261,61,false,"CLEAR",19)
	btn("rush","召来尸潮",1087,692,271,61,true,"≤22" if g.frontier.enabled else "+120")

func pause_panel():
	panel("暂停值守",g.slot_label()+"    /    "+("本地存档    ·    手动记录独立保留" if g.save_allowed() else "交战中保留最近的战前进度"))
	for i in 6:
		btn(["resume","map","skills","cheat","help","home"][i],["继续游戏","北岸全境" if g.frontier.enabled else "战术调度","守军成长","爽局控制台","操作指南","返回主菜单"][i],242,219+i*89,508,71,i==0,["ESC","M","TAB","F8","?","MENU"][i],22)
	txt("本机存档",818,243,22,AMBER)
	btn("save_now","手动保存" if g.save_allowed() else "战斗中暂缓保存",817,264,538,54,false,"F12")
	btn("load_manual","读取手动存档",817,328,538,54,false,g.manual_stamp if g.manual_stamp else "暂无",19)
	btn("load_auto","读取自动存档",817,392,538,54,false,g.auto_stamp if g.auto_stamp else "暂无",19)
	txt("本机设置",818,487,22,AMBER)
	btn("sound","音量  %d%%"%roundi(g.volume*100),817,508,260,54,false,"+20%",19)
	btn("sen","灵敏度  %.2f"%g.sens,1094,508,261,54,false,"+0.2",19)
	btn("speed","画质   "+g.display.LABELS[g.display.mode],817,576,260,54,false,"GPU",19)
	btn("full","全屏 / 窗口",1094,576,261,54,false,"F11",19)
	btn("exit","保存并退出" if g.save_allowed() else "退出，保留上次存档",817,666,538,68,false,"EXIT")
	if not g.camp.field.active:btn("post_open","北境家园与自动守备",242,754,1113,48,false,"O",20)

func help_panel():
	panel("山海旅行" if route_guide else ("远行指南" if trail_guide else "守城指南"),"F12 手动保存    ·    F11 全屏    ·    F7 隐藏界面")
	btn("help_change","看远行" if route_guide else ("看守城" if trail_guide else "看山海"),1034,112,176,48,true,"Tab",18)
	var rows=[
		["WASD  /  Shift  /  空格","移动、冲刺和跳跃，沿楼梯下城","M  /  F1 – F4","打开全城地图或直达北东南西门"],
		["左键  /  右键","射击、瞄准，爆头造成额外伤害","Q","当前城门一键铺设整套防线，最多 170 零件"],
		["1 – 7  /  滚轮  /  R","切枪、换弹","B  /  1 – 4  /  X","进入城头建造、选设施、回收瞄准的工事"],
		["Z  /  H  /  F  /  C","手雷、医疗包、手电筒、炮兵营火力支援","建造时左键  /  右键","瞄准门外部署或修理设施，右键退出"],
		["E","启用城区设施、修门、搜补给、维修或治疗","TAB  /  F8","技能升级与作弊开关"],
		["G","开战！每次开战前自动存档","Esc  /  F11","暂停和设置、切换全屏"]]
	if trail_guide:
		rows=[
			["主菜单   D / W / S / O / R","灯岛、牧谷、电车、雪松镇、白鹿河谷。","主菜单   F9 / F8","继续上次远行，或单开一个爽局。"],
			["舆图   M → S / W / A","切换南境、西境和机场，选好按回车前往。","舆图   M → D / R / H","三岛海图、白鹿河邮路、登记过的客房。"],
			["8  召回摩托     E  骑行     I  货箱","鼠标转向，按住右键环顾。Shift 加速，空格刹车。","骑行   F / V / 8","车灯、实时后视镜、视线回正。遇水自动浮渡。"],
			["驿站   E / J","驻站簿按 5 接外勤，M 再按 J 看外勤舆图。","客房   E / J","对着床休息，工作台有当地手艺。架天线登记住处。"],
			["T  相机     Tab  相册     V  挂相片","按左键拍照。对着客房的相框按 E，再选照片。","N  望远镜     Y  甩竿     P  唤马","留意林下的欧獾和湖边的水獭，慢慢靠近。"],
			["Q  护卫     X  架炮     O  自动守备","Ctrl 轻步，L 响饵，V 背袭或打断扑击。","G  林间前哨     B  营火     U  接水","空地上建前哨，故事或远行模式可扎营集水。"]]
	if route_guide:
		rows=[
			["标题    E / L / P","澄湾金桂苑、白帆湖、白城港，均沿用远行进度。","标题    F9    ·    F12  存档","F9 继续上次远行。战斗前会保存一份安全进度。"],
			["M  舆图    0 / N / 1 – 6","全境、北岸、澄湾、江南、南海、锦江、湖山、西屿。","舆图    F / B / C / L","定位、班车、风险、街区分类。放大后能看商铺。"],
			["舆图    拖动 / 滚轮 / 右键","平移、缩放、标记任意位置。左键选站，回车前往。","舆图    K  山海邮册","上下选站，P 标记景点，V 前往。到场按 E 盖章。"],
			["车站    E 上车    Shift + E 招手","A / D 选站，R 快进。出租车可在路边招停。","自驾    E 上下车    空格刹车","鼠标或 A / D 转向，右键环顾。车停稳后再下车。"],
			["早市    E 交易    Q 分货","用 1 至 6 增减秤上的货，指针停稳后按空格交货。","渡口    E 登船    空格换位","月牙珠湾与白城港间有渡船。F 鸣笛，R 到港。"],
			["金桂苑    J  接防    回车开始","守住大门和电箱。瞄头能打断翻墙，J 后按 1 交班。","松岭岗亭    J → 6  接应巡山队","上台掩护两人回家。E 催促冲刺，J 后按 6 交班。"]]
	for i in rows.size():
		for j in 2:
			var x=240+j*568
			var y=211+i*81
			txt(rows[i][2*j],x,y+23,20,AMBER)
			txt(rows[i][2*j+1],x,y+53,18,WHITE)
			box(x,y+69,530,1,LINE)
	if route_guide:
		txt("想先找个家，在金桂苑转一圈。想避开战斗，去白城港坐船，或在白帆湖边逛早市。",241,749,20,GREEN)
		return
	txt("飞行   F9 到松风机场，E 登机，W 起飞。用 M 标记机场，升空后按 G 自动降落。" if trail_guide else "北岸纪事     T  指挥台     I  背包     F5  社区     F6  北墙     E  架设拦阻网",241,749,20,GREEN)

func result():
	var won=g.page=="won"
	box(360,221,880,466,BG)
	box(360,221,880,5,GREEN if won else RED)
	txt("六波守成" if won else ("守军阵亡" if g.health<=0 else "指挥中心失守"),800,346,56,WHITE,cn,1)
	txt("北岸仍在，守备队可继续无尽防守。" if won else "重新部署防线，回到上一场战斗前。",800,411,23,ASH,cn,1)
	txt("击杀  %d      爆头  %d      幸存者  %d      等级  %d"%[g.frags,g.heads,g.rescued,g.level],800,479,22,AMBER,cn,1)
	btn("resume" if won else "load","继续守城" if won else "重试本波",442,553,343,68,true)
	btn("home","返回主菜单",815,553,343,68)

func city_overview():
	# Wave status
	var accent=RED if g.fighting else GREEN
	box(35,32,325,129,BG)
	box(35,32,4,129,accent)
	txt("第 %02d 波"%g.wave,56,72,28)
	txt("交 战 中" if g.fighting else "自由备战",337,69,19,accent,cn,2)
	txt(("来袭   " if g.fighting else "预警   ")+g.front_names(),57,109,18,ASH)
	if g.fighting:
		var count=g.swarm.left+g.swarm.live.size()
		txt("剩余  %d / %d"%[count,g.swarm.total],57,142,18,WHITE)
		bar(194,135,142,6,1.0-float(count)/g.swarm.total,RED)
	else:txt("G   拉响警报，开始防守",57,143,18,AMBER)
	box(35,170,325,53,BG)
	txt("指挥中心",55,204,18,WHITE)
	bar(143,193,134,7,g.core_hp/1200,GREEN)
	txt("%d%%"%ceili(g.core_hp/12),340,205,18,WHITE,nums,2)
	for i in 4:
		var rate=g.gate_hp[i]/g.maxgate()
		var x=35+i*83
		box(x,231,76,52,BG)
		var c=GREEN if rate>.5 else (AMBER if rate>.23 else RED)
		txt(g.N[i],x+38,259,17,AMBER if i in g.swarm.fronts else WHITE,cn,1)
		bar(x+9,268,58,5,rate,c)
	if g.cheats.has(true):
		box(35,294,157,32,Color("24312be0"))
		txt("F8   作弊已启用",51,317,17,GREEN)
	# Heading indicator
	var deg=fposmod(-rad_to_deg(g.yaw),360)
	for j in range(-5,6):
		var a=floori(deg/10.0)+j
		var xx=800+(a*10.0-deg)*4.4
		if a%9==0:txt(["北","东","南","西"][posmod(a/9,4)],xx,56,19,AMBER,cn,1,true)
		elif a%3==0:txt(str(posmod(a*10,360)),xx,54,16,WHITE,nums,1,true)
		else:box(xx,43,1.5,8,WHITE)
	tri(Vector2(800,66),0,AMBER,6)
	box(1342,32,223,245,BG)
	txt("M   城防图",1358,63,18)
	txt("N",1543,62,17,AMBER,latin,2)
	radar(Vector2(1453,167),.71,false)
	box(1342,284,223,43,BG)
	txt("零件",1358,312,17,ASH)
	txt("∞" if g.cheats[2] else "%d"%g.scrap,1545,314,23,AMBER,cn,2)
	if g.banner_time>0:
		box(503,99,594,54,Color("0a171ded"))
		box(501,99,4,54,accent)
		txt(g.banner,800,135,23,WHITE,cn,1)
