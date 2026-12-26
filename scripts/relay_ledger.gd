extends RefCounted
# Kept per settlement, alongside daily aid and signed courier receipts.
const Pack=preload("res://scripts/pack.gd")
const ADVICE={
	1:"鞍子底下记得垫一块干毡。山下野马多，慢慢靠近，先别跑。",
	2:"金麦屋有张备餐台。睡一觉前把明天的罐头装好，正赶得上头班电车。",
	3:"极光阁也收得到这条频率。去客房拨一下听报机，能找到没走过的地方。",
	4:"清晨去栈桥按 Y 下钩。别把鱼都换掉，渔灶上还有半锅汤。",
	5:"上次灯灭了整整三天。后来才知道，一艘渔船把我们当成了星星。",
	6:"止血绷带只能应急。带伤走远路前，记得先到南湾宿舍换一次药。",
	7:"船回来的时候先看风。滩上那片亮沙越窄，越得小心靠岸。",
	8:"茶室里生姜和水都备好了。喝一壶再去雪地，暖气能撑过一段山路。",
	9:"石泉阁的木工桌还能用。带上从那儿拆下的铜件，能给村里接上电。",
	10:"杉木工坊里那张旧桌子有我刻的名字。拿去拆旧料吧，还能用。",
	11:"骑车走雪道记得提前刹车。回程看不到路，就认我们屋顶的烟囱。",
	12:"东边和西边各有一道关。靠近会自动抬闸，记得等它完全升起。",
	13:"别急着按快门。极光刚露头时，把取景器的曝光降一格试试。",
	14:"裂谷里听到冰裂声就往回走。炉火就在窗边，守到天亮也没关系。",
	15:"有时候等到的不是人，是封写了三个月的信。谢谢你肯跑这一趟。",
	16:"海边的旧炮早就不响了。听见身后的连发声，那是哨机替你清路。",
	17:"栈桥边有一处深水。趁晚霞还在，带两尾鱼回屋里煮吧。",
	18:"把望远镜放稳。水鸟落到芦苇边的时候，脚环会亮那么一下。",
	20:"山里看起来很近的两个点，经常隔着整面冰壁。先去山口看看。",
	21:"这里的水雾一年四季不散。雨小一点，能听见泉眼底下的水声。",
	22:"观星台的灯尽量别朝天上打。等雾散开，能看清北面远处的雪脊。",
	23:"沿河找七只邮箱。从任一封信开始读，都能把下一封标到地图上。",
	24:"楼上靠窗那只杯子是给值夜人留的。坐会儿，换班时我叫你。",
	31:"南边的海沿线有三座车站。在站台按 E 搭车，过桥那段别睡着。",
	32:"从牧谷坐上缆车，可以一直进到山口。返程替我带一块新面包吧。",
	33:"雪松镇南门有人等牧谷来的面包。趁热送到，摊主会留一碗汤。",
	34:"沿岸的风向袋比报纸准。起飞后在地图选机场，按 G 引导着陆。",
	35:"上游风硬，伞面得拉两层。有时候手里的伞会先听见瀑布。",
	36:"别把新鲜鱼全给我。前面那些浅滩，水獭一家也在等晚饭。",
	37:"山谷下雨，上游的水会先变颜色。桥面潮，车子过桥别贴栏杆。",
	38:"路边有蘑菇的地方，留意草根下的黑白花纹。走轻点，獾会跑。",
	39:"桥钉松一颗就得重敲一排。看桥面中间那道亮痕，全是过路的车。",
	40:"渡船停稳再上去。要是掉进河里，游到甲板旁边就能爬回来。",
	41:"过了这片盐田，河就要汇进海里。你是第几个走完这条路的人呢？"
}
var r
var w
var g
var power={}
var visits={}
var fittings={}
var line=""
var anchor=-1
var extra
var bulbs=[]
var mark=-1

func _init(network):
	r=network
	w=r.w
	g=w.g
	extra=w.outpost.battery(r.actor_root,Vector3.ZERO,Vector3.FORWARD,6)
	extra.node.visible=false

func state():return {"power":power.duplicate(),"visits":visits.duplicate()}

func restore(data):
	power=data.get("power",{}).duplicate()
	visits=data.get("visits",{}).duplicate()
	anchor=-1
	mark=-1
	for i in fittings:fittings[i].visible=lamps(i)
	site(-1)

func lamps(id):return bool(int(power.get(id,0))&1)
func armed(id):return bool(int(power.get(id,0))&2)

func site(id):
	extra.node.visible=false
	bulbs.clear()
	if not r.desks.has(id):return
	if lamps(id):install(id)
	if armed(id):
		var postal=id>=35
		var h=2.721 if postal else (2.307 if id>=31 else 3.06)
		var x=1.626 if postal else (1.794 if id>=31 else 2.593)
		var pos=r.desks[id]*Vector3(x,h,1.059)
		extra.node.position=pos
		extra.node.visible=true
		extra.node.scale=Vector3.ONE*.794
		extra.range=r.R[id]+51.
		extra.delay=.26
		extra.flash.visible=false

func install(id):
	if not fittings.has(id):
		var k=r.k
		var tr=r.desks[id]
		var rig=Node3D.new()
		w.root.add_child(rig)
		rig.transform=tr
		fittings[id]=rig
		var width=1.627 if id>=35 else (1.933 if id>=31 else 2.644)
		var ht=2.289 if id>=31 else 2.654
		var z=1.36 if id>=31 else 1.864
		var wire=k.uniform("302d26",.15,.74)
		var light=k.uniform("ffdc8e",.02,.28,3.38)
		var house=k.uniform("305657",.27,.64)
		var q=Vector3(-width,ht+.154,z)
		for s in [-1.,1.]:
			k.part(rig,Vector3(width*s,ht*.51,z),Vector3(.058,ht+.49,.058),wire,"pipe")
		for n in 14:
			var t=(n+1.)/14.
			var p=Vector3(width*(2.*t-1.),ht+.157-.145*sin(PI*t),z)
			k.part(rig,q.lerp(p,.5),Vector3(.016,p.distance_to(q),.016),wire,"pipe",Quaternion(Vector3.UP,p.direction_to(q)).get_euler())
			if n<13:
				k.part(rig,p-Vector3.UP*.038,Vector3(.046,.084,.05),wire,"pipe")
				k.part(rig,p-Vector3.UP*.112,Vector3(.081,.105,.081),light,"ball")
			q=p
		var box=Vector3(width,.957,z+.135)
		k.part(rig,box,Vector3(.263,.484,.22),house)
		for j in 3:k.part(rig,box+Vector3(0,.13-.124*j,.114),Vector3(.137,.037,.031),light)
		if armed(id):_brace(id,rig)
		var spot=OmniLight3D.new()
		spot.name="Street"
		rig.add_child(spot)
		spot.position=Vector3(.0,ht-.366,z+.219)
		spot.light_color=Color("ffcd7c")
		spot.omni_range=7.23
		spot.light_energy=.98
		spot.distance_fade_enabled=true
		spot.distance_fade_begin=32.
		spot.distance_fade_length=46.
		for node in rig.get_children():
			if node is GeometryInstance3D:
				node.cast_shadow=0
				node.visibility_range_end=88.
	var kit=fittings[id]
	kit.visible=true
	if armed(id) and not kit.has_node("Brace"):_brace(id,kit)
	if kit.has_node("Brace"):kit.get_node("Brace").visible=armed(id)
	bulbs.append(kit.get_node("Street"))

func _brace(id,rig):
	var pos=Vector3(1.626,2.721,1.059) if id>=35 else (Vector3(1.794,2.307,1.059) if id>=31 else Vector3(2.593,3.06,1.059))
	var post=r.k.part(rig,Vector3(pos.x,pos.y*.5,pos.z),Vector3(.134,pos.y,.137),r.k.uniform("524738",.63,.6),"pipe")
	post.name="Brace"

func step(d):
	if extra.node.visible and not w.flight.active:w.outpost.scan(extra,d,4,true)
	for lamp in bulbs:lamp.light_energy=.831+w.land.night*1.194
	if mark>=0 and (w.riding() or not w.stays.rooms.has(mark) or w.stays.rooms[mark].tr.origin.distance_to(g.player.position)>167. or w.stays.inside):mark=-1

func offer():
	if not r.visiting or not r.desks.has(r.scene) or not r.safe(g.player.position) or w.stays.inside:return false
	anchor=r.scene
	w.rescue.pending=-1
	line=""
	g.menu("ledger")
	return true

func key(code):
	if code in [KEY_ESCAPE,KEY_J,KEY_E]:g.menu("")
	if code in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:choose(code-KEY_1)

func choose(index):
	if g.page!="ledger" or r.scene!=anchor or not r.visiting:return
	var id=anchor
	if index==4:
		w.rescue.choose(id)
		return
	w.rescue.pending=-1
	var info=r.LOCAL[id]
	var have=lamps(id)
	if index==0:
		if armed(id):
			line="两座哨机均已就位。"
			return
		var cost=68 if have else 29
		if not g.spend(cost):
			line="还缺 %d 个零件。接一封信试试，送到就有报酬。"%(cost-g.scrap)
			return
		power[id]=3 if have else 1
		site(id)
		g.points(34 if have else 17)
		g.sound("place")
		line="岗哨与柜台两边交叉掩护。" if have else "摊前的灯串亮了。每天可以多领一份当地物资。"
	elif index==1:
		if visits.get(id,-1)==w.night_count:
			line="今天的物资已经收齐了。"
			return
		var needed=r.LOCAL[info[4]][3]
		if needed==info[3]:needed=(needed+4)%8
		var src=g.camp.d.pack if g.camp.enabled and g.camp.d.pack[needed]>0 else w.bike.cargo
		if src[needed]<1:
			line="没找到"+Pack.ITEMS[needed]+"。可以从各地的驿站领取，放在背包或摩托货箱里。"
			return
		src[needed]-=1
		visits[id]=w.night_count
		g.points(29)
		g.scrap+=19
		line=info[0]+"收下了"+Pack.ITEMS[needed]+"。    零件 +19    经验 +29"
		g.sound("ping")
	elif index==2:
		var best=INF
		mark=-1
		for room in w.stays.rooms.values():
			if room.site!=id:continue
			var gap=room.tr.origin.distance_squared_to(g.player.position)
			if gap<best:
				best=gap
				mark=room.uid
		if mark<0:
			line="附近没有可登记的客房。"
			return
		g.menu("")
		r.voice_t=0.
		g.notice("看罗盘下方的金色标记。到门前按 E 进屋。",4.)
	elif index==3:
		if r.parcel<0:
			line="找"+info[1]+"按 E 接信。每处驿站每天只寄出一封。"
			return
		w.selected=r.parcel
		w.mail.guide=-1
		g.menu("")
		w.open_map()
	else:return
	g.save()

func pin(u,p):
	if mark<0 or not w.stays.rooms.has(mark) or w.riding() or w.stays.inside:return
	var room=w.stays.rooms[mark]
	var dest=room.tr*Vector3(0.,1.46,3.49)
	var d=dest-p
	var offset=wrapf(atan2(d.x,-d.z)+g.yaw,-PI,PI)
	var x=800.+clampf(offset,-.98,.98)*287.
	var title=room.title+"    %d m"%roundi(d.length())
	if absf(offset)>.97:title=("<  " if offset<0. else "")+title+("  >" if offset>0. else "")
	u.txt(title,x,115,18,u.AMBER,u.cn,1,true)
	if not g.cam.is_position_behind(dest):
		var q=g.cam.unproject_position(dest)-u.origin
		if q.x>41 and q.x<1556 and q.y>153 and q.y<755:u.draw_circle(q,5,u.AMBER)

func panel(u):
	if not r.LOCAL.has(anchor):return
	var id=anchor
	var info=r.LOCAL[id]
	var name=w.NAMES[id] if id<35 else w.mail.PLACES[id-35]
	var letter=r.parcel>=0
	var needed=r.LOCAL[info[4]][3]
	if needed==info[3]:needed=(needed+4)%8
	var amount=w.bike.cargo[needed]+(g.camp.d.pack[needed] if g.camp.enabled else 0)
	var home=w.stays.NAMES.has(id)
	var complete=visits.get(id,-1)==w.night_count
	u.box(217,84,1166,729,Color("07161bf9"))
	u.box(217,84,1166,4,u.AMBER)
	u.txt(info[2],273,153,33,u.WHITE)
	u.txt("驻 站 簿    /    "+name+"    ·    零件 "+("∞" if g.cheats[2] else str(g.scrap)),274,192,18,u.AMBER)
	u.btn("resume","合上",1172,117,151,51,false,"J")
	u.txt(info[0]+"     “"+ADVICE[id]+"”",275,248,20,u.WHITE)
	for i in 5:
		var y=264+94*i
		u.box(271,y,1053,86,u.MUTED)
		var heading=""
		var body=""
		var action=""
		var ready=true
		match i:
			0:
				heading="两座哨机值守" if armed(id) else ("在柜台加装哨机" if lamps(id) else "接通夜灯")
				body="已完成全部建设" if armed(id) else ("让第二座哨机自动掩护柜台周围。" if lamps(id) else "摊前亮起灯串，之后每天领双份当地补给。")
				action="已完成" if armed(id) else ("建造   68 零件" if lamps(id) else "建造   29 零件")
				ready=not armed(id)
			1:
				heading="今天需要    "+Pack.ITEMS[needed]+"  ×1"
				body="背包和货箱中共有 %d 件    ·    酬谢 19 零件、29 经验"%amount
				action="今日已交" if complete else "交给"+info[0]
				ready=not complete and amount>0
			2:
				heading="附近的客房"
				body="客房里可以休息、工作、登记落脚点。" if home else "本站没有旅舍。可到磨坊、旧镇或雪线驿站休息。"
				action="带我去" if home else "这里没有"
				ready=home
			3:
				heading=("在途    /    "+w.NAMES[r.parcel]+"    ·    "+r.LOCAL[r.parcel][0]) if letter else "驿站信使"
				body=("已送 %d 封    ·    每五封可获技能点"%r.delivered) if letter else ("找"+info[1]+"按 E 接信，每次送达得 37 零件和 70 经验。")
				action="打开舆图" if letter else "尚未接信"
				ready=letter
			4:
				var task=w.rescue.row(id)
				heading=task[0]
				body=task[1]
				action=task[2]
				ready=task[3]
		u.txt(heading,297,y+33,21,u.WHITE if ready else u.ASH)
		u.txt(body,297,y+66,17,u.ASH)
		u.btn("ledger_"+str(i),action,1066,y+15,230,56,ready,str(i+1),18)
	u.txt(line if line!="" else ("外勤完成 %d 单，每三单获技能点    ·    驿站灯火 %d / %d    ·    哨机击退 %d 人"%[w.rescue.completed,power.size(),r.desks.size(),r.kills]),274,765,19,u.GREEN)
