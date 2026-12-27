extends RefCounted
# Six regional itineraries. Each entry is keyed by its stable settlement id,
# shared by the atlas, scenic arrival and the physical stamp location.
const Sites=preload("res://scripts/east29_sites.gd")
const ROUTE=[
	[201,202,206,203,204,205],
	[207,208,210,209,211,212,213,214,215,216],
	[217,218,219,220,221,222,223],
	[224,225,226,229,228,227,230,231,232],
	[240,237,236,235,234,238,239,233],
	[241,243,244,245,242]]
const LABEL=["澄湾","江南","南海","锦江","湖山","西屿"]
const SERIES=["下班以后","田埂到码头","海峡以南","一件青花的旅程","翻过雪线","灯塔有人"]
const TINT=["994b39","226858","236285","475585","36564a","a54836"]
const SUGGEST=[
	"从南门走进小院。打开门灯，在厨房给下一班夜巡的人留一顿热饭。",
	"在鱼摊看一下当天的收购价。手里有渔获的话，可以按重量卖给摊主。",
	"去室内球场试一次投篮。离篮筐越远，出手时的方向就越重要。",
	"在文化中心找钢琴。先听一遍旋律，再用亮起的琴键跟着弹一段。",
	"乘电梯到高处。试着从栏杆边找出走过的十字路口和亮灯的桥面。",
	"先在诊所补给。沿荷塘的小路走一段，再从树影下回到大街。",
	"去茶垄摘一把嫩叶。雨天别急着摊青，找个能避雨的地方坐坐。",
	"沿水街绕一小圈。从第一座桥下看过去，试着把第二座桥也装进相机。",
	"在田边举起望远镜。带一把米回家，把当天的渔获做成晚饭。",
	"沿栈桥走到船边。上船前在舆图上找好下一处泊位，浅滩会拖慢船速。",
	"沿水杉的倒影寻找水鸟。让枝条挡住半边天空，留出湖面的亮色。",
	"在营地停留两次。第二次可以歇两个小时，等天黑再去看水库的灯。",
	"去果园找一棵成熟的果树。采下的金柑可以先留在包里，回家再吃。",
	"跟着地面标线去找装卸点。路边的木托盘上也许还有今天的货。",
	"沿黄色跳板登上海鸿号。在船尾找到电台，调准信号，记下三个呼号。",
	"走到岬角，试试把转动的叶片和远处的海平线放在同一张照片里。",
	"过长桥以后回头看一眼。停在服务区，再借一辆自行车去找海风。",
	"下午去骑楼檐下找茶座。附近有棋局，离开后可以回到原桌接着下。",
	"从半山的小道走到木码头。日落时再回到坡上，看一盏盏渔灯亮起来。",
	"沿山壁下面的步道去看潮水。等浪退一点，石拱下会露出一道亮边。",
	"走到椰树尽头。登船离岸一小段，回头看沿海公路和白沙滩。",
	"沿着沙洲边缘慢慢走。退潮的时候，留意浅水里露出来的沙脊。",
	"找灯塔入口，沿楼梯去环廊。回望海峡的时候，留意桥上最亮的一段。",
	"去岗亭看看门禁。夜间巡逻前，给守卫留下足够的备用弹药。",
	"从桑树边缘沿塘走一圈。用相机把水里的瓦檐和真正的屋顶连在一起。",
	"到展厅对照瓶身临摹六处轮廓。带上图纸，再去南窑烧一件自己的作品。",
	"到山路两端的岗亭看看。把哨炮留在近防距离，给自己留出观察时间。",
	"入夜再进天文台。转动镜筒，等目标落入视野，再把它记到观测簿上。",
	"去竹林后面的温泉。先把赶路带来的寒气散掉，再决定下一站。",
	"带些零件到龙窑。看准温度再添柴，关小风门也需要时间才能降温。",
	"沿防波堤找巡逻船。接到电台任务后可以从这座码头出发。",
	"试着从海面上回望村子。蚝排之间留有通道，别擦到浮球。",
	"走到红拱桥的引道，抬头看看山口。再找一间铺子买点过山的干粮。",
	"在湖边帮忙称鱼。顺着广场中间的路向南走，尽头就是水上机场。",
	"在草棚试试给牧场备草。沿栅栏绕回花甸，从另一侧找雪山的轮廓。",
	"从木桥走到溪流的外弯。听着水声等一会儿，山风落下时水面最清楚。",
	"先在旅舍补给，把窗外的雪线当作路标。沿路回到街角的热食铺。",
	"到钟楼找垂下的钟绳。听清低、中、高三声钟，跟着敲完一段旋律。",
	"沿葡萄架走到海崖。天黑前回来，到廊架下歇脚，别在林子里过夜。",
	"在口岸的邮局补给。登上西关瞭望台，看看桥的另一端通向哪片树林。",
	"码头和礼堂之间有早市。帮摊主称三份货，再找一张空椅子等船。",
	"往村子西南走，在步道口读交接簿。沿绳索找到海蚀洞里的信号灯。",
	"进酒庄前摘够三串葡萄。出村后沿北面的木阶登顶，两边都能看见海。",
	"沿水渠去磨坊，看看谷物怎样变成面粉。顺路尝尝磨坊的面包。",
	"清早去长堤等日出。回到广场，把今天的渔获和面包带到露台。"]
const INK=Color("203438")
const SUB=Color("576560")
const PAGE=Color("efe6d1")
const HAIR=Color("c7bca5")
var map
var w
var g
var book
var active=false
var region=0
var selected=201

func _init(m):
	map=m
	w=m.w
	g=m.g

func open():
	book=map.a.east.walks
	map.dragging=false
	active=true
	var town=map.current()
	if Sites.valid(town):
		selected=town
		region=Sites.zone(town)
	else:
		region=0
		first_unseen()

func first_unseen():
	selected=ROUTE[region][0]
	for id in ROUTE[region]:
		if book.stamped.has(id):continue
		selected=id
		break

func flip(index):
	region=posmod(index,6)
	first_unseen()

func step(direction):
	var list=ROUTE[region]
	selected=list[posmod(list.find(selected)+direction,list.size())]

func key(code):
	match code:
		KEY_K,KEY_ESCAPE,KEY_M,KEY_BACKSPACE:active=false
		KEY_LEFT:flip(region-1)
		KEY_TAB,KEY_RIGHT:flip(region+1)
		KEY_UP:step(-1)
		KEY_DOWN:step(1)
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:flip(code-KEY_1)
		KEY_SPACE,KEY_P:act("mark")
		KEY_ENTER,KEY_KP_ENTER:act("map")
		KEY_V:act("travel")
	return true

func act(command):
	if command=="close":active=false
	elif command.begins_with("zone_"):flip(int(command.get_slice("_",1)))
	elif command.begins_with("line_"):
		var id=int(command.get_slice("_",1))
		if id in ROUTE[region]:selected=id
	elif command in ["map","mark","travel"]:
		active=false
		map.change_tab(region+2)
		map.select(selected)
		var place=w.xy(book.locations[selected].at)
		var center=map.points[selected]
		var spread=(center-place).abs()+Vector2(153.,107.)
		map.go(center.lerp(place,.5),clampf(.81*minf(map.SCOPE.size.x/spread.x,map.SCOPE.size.y/spread.y),1.,39.))
		if command=="travel":w.travel(selected,true)
		elif command=="mark":
			map.a.link("wild_stroll_pin")
			g.notice("已标记    /    "+book.locations[selected].name if book.goal==selected else "已取消景点标记",2.4)
	return true

func count(i):
	var n=0
	for id in ROUTE[i]:
		if book.stamped.has(id):n+=1
	return n

func button(u,label,rect,command,chosen=false,bright=false):
	var over=rect.has_point(u.mouse)
	u.active["wild_folio_"+command]=rect
	var tone=Color(TINT[region])
	u.draw_rect(rect,tone.lightened(.11) if over else (tone if chosen else Color("d8d1bd")))
	u.txt(label,rect.get_center().x,rect.get_center().y+7.,19,PAGE if over or chosen else INK,u.cn,1)
	if bright:u.draw_rect(rect.grow(-4.),Color(PAGE,.54),false,1.)

func path(u,off,points,tone,width=2.):
	var p=PackedVector2Array()
	for pair in points:p.append(off+Vector2(pair[0],pair[1]))
	u.draw_polyline(p,tone,width,true)

func seal(u,c,tone):
	# Small engraved vignettes are independent of screen resolution.
	for r in [59.,55.,47.]:u.draw_arc(c,r,.0,TAU,86,tone,1.6 if r<59. else 3.,true)
	for j in 47:
		var d=Vector2.RIGHT.rotated(j*TAU/47.)
		u.draw_line(c+d*49.,c+d*53.,tone,1.,true)
	for k in 2:
		var y=12.+k*4.
		path(u,c,[[-33,y],[-22,y],[-16,y-2],[-6,y],[0,y-2],[11,y],[25,y-1],[33,y]],tone,1.35)
	match region:
		0:
			path(u,c,[[-34,8],[-34,-2],[-25,-2],[-25,-16],[-16,-16],[-16,8],[-9,8],[-9,-27],[2,-32],[2,8],[11,8],[11,-15],[20,-15],[20,-4],[31,-4],[31,8]],tone)
			for h in 4:path(u,c,[[-7,-19+h*6],[-1,-20+h*6]],tone,1.6)
		1:
			path(u,c,[[-34,8],[-27,4],[-16,-6],[16,-6],[27,4],[34,8]],tone)
			u.draw_arc(c+Vector2(0,16),17.,PI+.36,TAU-.36,20,tone,2.,true)
			for side in [-17,17]:path(u,c,[[side,-5],[side,-13]],tone)
			path(u,c,[[-29,-15],[-21,-14],[-7,-21],[0,-27],[7,-21],[21,-14],[29,-15],[19,-10],[-19,-10],[-29,-15]],tone)
		2:
			path(u,c,[[-34,2],[32,2],[26,9],[-22,9],[-34,2]],tone)
			path(u,c,[[-4,1],[-4,-35],[21,-3],[-4,-3],[-4,-25],[-24,-3],[-4,-3]],tone)
		3:
			path(u,c,[[-10,-28],[10,-28],[6,-21],[6,-15],[14,-9],[16,-4],[11,8],[-11,8],[-16,-4],[-14,-9],[-6,-15],[-6,-21],[-10,-28]],tone)
			path(u,c,[[-12,1],[-8,-4],[-3,1],[3,-4],[8,1],[12,-4]],tone)
			path(u,c,[[-6,-16],[6,-16]],tone)
		4:
			path(u,c,[[-37,7],[-15,-22],[-8,-12],[2,-28],[17,-5],[24,-12],[37,7]],tone)
			path(u,c,[[-21,7],[-8,-12],[1,-6],[6,-14],[22,7]],tone)
		5:
			path(u,c,[[-10,9],[-7,-12],[7,-12],[10,9],[-10,9]],tone)
			path(u,c,[[-11,-15],[11,-15],[8,-16],[8,-23],[13,-23],[0,-32],[-13,-23],[-8,-23],[-8,-16],[-11,-15]],tone)
			for side in [-1,1]:
				path(u,c,[[side*12,-19],[side*31,-22]],tone,1.4)
				path(u,c,[[side*12,-17],[side*37,-8]],tone,1.4)
	u.txt("%02d"%int(selected-200),c.x,c.y+37,19,tone,u.nums,1)

func draw(u):
	var spot=book.locations[selected]
	var visited=book.stamped.has(selected)
	var tone=Color(TINT[region])
	var list=ROUTE[region]
	var count_done=book.stamped.size()
	u.box(18,21,1564,860,Color("09171cfe"))
	u.txt("山 海 邮 册",76,83,34,u.WHITE)
	u.txt("第 %02d 天     "%w.night_count+w.time_text(),302,81,17,u.ASH)
	u.txt("旅行纪念章   %02d / 45"%count_done,1304,81,21,u.AMBER,u.cn,2)
	u.btn("wild_folio_close","返回舆图",1330,46,195,50,false,"K",19)
	u.box(70,121,1460,684,PAGE)
	u.box(70,121,1460,7,tone)
	u.box(70,127,536,678,Color("e6dfca"))
	u.box(605,127,2,678,HAIR)
	for j in 17:
		var y=162+j*38
		u.draw_circle(Vector2(593,y),4,INK)
		u.draw_circle(Vector2(619,y),4,INK)
		u.draw_line(Vector2(592,y),Vector2(620,y-1),Color("8a8068"),3.,true)
	for j in 6:
		var rect=Rect2(99+j*79,155,73,45)
		button(u,LABEL[j],rect,"zone_"+str(j),region==j)
	u.txt(SERIES[region],101,251,27,INK)
	u.txt("%d / %d"%[count(region),list.size()],555,249,22,tone,u.nums,2)
	var y=274.
	for j in list.size():
		var id=list[j]
		var found=book.stamped.has(id)
		var rect=Rect2(99,y,468,46)
		var here=id==selected
		u.active["wild_folio_line_"+str(id)]=rect
		if here or rect.has_point(u.mouse):u.draw_rect(rect,tone if here else Color("d5cdb5"))
		u.txt("%02d."%(j+1),112,y+30,17,PAGE if here else SUB,u.nums)
		u.txt(Sites.name_of(id),166,y+30,20,PAGE if here else INK)
		u.txt("已盖章" if found else ("已标记" if book.goal==id else "未收集"),546,y+29,17,PAGE if here else (tone if found else SUB),u.cn,2)
		u.box(99,y+47,468,1,HAIR)
		y+=49.
	var date=book.dates.get(selected,[])
	u.txt("%s   /   %s"%[LABEL[region],Sites.name_of(selected)],670,196,21,tone)
	u.txt(spot.name,666,258,41,INK)
	var dist=g.player.position.distance_to(spot.at)
	u.txt(("距离    %.1f km"%(dist/1000.) if dist>=1000. else "距离    %d m"%roundi(dist))+"      海拔    %d m"%int(spot.at.y+8.),670,303,17,SUB)
	seal(u,Vector2(1391,233),tone if visited else Color("a39f90"))
	u.box(670,329,788,2,HAIR)
	u.txt("沿 途",670,381,18,tone)
	map.paragraph(u,SUGGEST[selected-201],670,428,775.,22,INK,3)
	u.txt("明 信 片",670,533,18,tone)
	if visited:
		if date.size()==3:u.txt("第 %d 天    %02d:%02d    %s"%[date[0],floori(date[1]/60.),date[1]%60,date[2]],1450,533,17,tone,u.cn,2)
		map.paragraph(u,spot.line,670,577,770.,21,SUB,3)
	else:
		u.txt("在取景点按 E，停留片刻就能盖章。",670,577,21,SUB)
		u.txt("标记后跟随罗盘步行，也可以直接前往。",670,613,19,SUB)
	u.box(670,675,788,1,HAIR)
	button(u,"地图查看   ↵",Rect2(669,705,228,61),"map")
	button(u,"取消标记   P" if book.goal==selected else "标记景点   P",Rect2(910,705,241,61),"mark")
	button(u,"前往景点    V",Rect2(1164,705,294,61),"travel",true,true)
	u.txt("← →   换区        ↑ ↓   选站       1 – 6   选择路线",78,851,18,u.ASH)
	var next=0
	for n in book.MILESTONES:
		if n>count_done:
			next=n
			break
	u.txt("再收集 %d 枚可得 1 技能点"%(next-count_done) if next>0 else "山海四十五景已集齐",1518,851,18,u.AMBER,u.cn,2)
