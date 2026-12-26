extends RefCounted

# The dough and oven keep going while the player is travelling. The baker
# removes the batch when the timer expires, so a trip cannot waste it.
const Kitchen=preload("res://scripts/alpine_oven.gd")
const EMPTY=0
const MIX=1
const RISE=2
const LOAD=3
const BAKING=4
const READY=5
const BAKETIME=11.
const PROOF=6.
const MAX_LOAVES=12
var a
var oven
var field
var harvest_day=-1
var grain=false
var grind=.0
var extra=false
var stage=EMPTY
var heat=.0
var timer=.0
var milk=false
var loaves=0
var day=-1
var loads=0
var orders=0
var soup_day=-1
var given=-1
var note=false
var stroke=.0
var sliding=.0
var pocket=.0

func _init(owner):
	a=owner

func build(town):
	if oven==null:oven=Kitchen.new(self,town)
	if field==null:field=preload("res://scripts/alpine_field.gd").new(town,self)

func state():
	return {"harvest":harvest_day,"grain":grain,"grind":grind,"extra":extra,"stage":stage,"heat":heat,"t":timer,"milk":milk,"loaves":loaves,"day":day,
		"loads":loads,"orders":orders,"soup":soup_day,"given":given,"note":note}

func restore(data):
	if not data is Dictionary:data={}
	harvest_day=int(data.get("harvest",-1))
	extra=bool(data.get("extra",false))
	grind=clampf(float(data.get("grind",.0)),.0,4.) if not extra else .0
	grain=bool(data.get("grain",false)) and not extra and grind<=.0
	stage=clampi(int(data.get("stage",0)),EMPTY,READY)
	milk=bool(data.get("milk",false)) and stage!=EMPTY
	heat=clampf(float(data.get("heat",.0)),.0,96.)
	timer=clampf(float(data.get("t",.0)),.0,BAKETIME)
	if stage==BAKING:heat=maxf(heat,timer)
	day=int(data.get("day",-1))
	loads=clampi(int(data.get("loads",0)),0,2)
	loaves=clampi(int(data.get("loaves",0)),0,MAX_LOAVES)
	orders=maxi(0,int(data.get("orders",0)))
	soup_day=int(data.get("soup",-1))
	given=int(data.get("given",-1))
	note=bool(data.get("note",false))
	stroke=.0
	sliding=.0
	pocket=.0

func tick(dt):
	heat=maxf(.0,heat-dt)
	stroke=maxf(.0,stroke-dt)
	sliding=maxf(.0,sliding-dt)
	pocket=maxf(.0,pocket-dt)
	if grind>.0:
		grind=maxf(.0,grind-dt)
		if grind<=.0:
			extra=true
			if field and field.quern.global_position.distance_squared_to(a.g.player.global_position)<10.*10.:
				a.g.notice("新磨麦粉 +1    /    送去约瑟的面包坊，能多烤一炉。",3.7)
				a.sound("chime",-16.,1.192,field.quern.global_position)
	if stage not in [RISE,BAKING]:return
	timer=maxf(.0,timer-dt)
	if timer>.0:return
	if stage==RISE:stage=LOAD
	else:
		stage=READY
		sliding=1.04
	if oven and oven.root.global_position.distance_squared_to(a.g.player.global_position)<18.*18.:
		a.sound("chime",-16.,1.461 if stage==READY else .926,oven.root.global_position)
		if a.inside(a.g.player.global_position):
			a.g.notice("面包烤好了，去炉边取吧。" if stage==READY else "面团发好了，送进石炉就能烤。")

func remaining():
	return (2-loads if day==a.w.night_count else 2)+(1 if extra else 0)

func baker_prompt():
	if stage==EMPTY and remaining()>0:return "E  面包师 · 约瑟    /    领面粉和酵头"
	return "E  面包师 · 约瑟    /    问问手艺"

func batch():
	return 3 if milk else 2

func hint():
	match stage:
		EMPTY:
			if remaining()<=0:
				if harvest_day!=a.w.night_count or grain:return "去东边麦圃割一捆麦，用石磨磨成粉，就能多烤一炉。"
				return "今天面粉用光了，明早再来。"
			return "到长案上取面粉，和水揉成团。"
		MIX:return "有鲜奶就倒一点，接着揉面。"
		RISE:return "等它发 "+str(ceili(timer))+" 秒。趁这时候往炉里添些柴。"
		LOAD:return "左手的石炉已经热了，放进去吧。" if heat>BAKETIME else "往石炉添一把柴，再把面团送进去。"
		BAKING:return "还要烤 "+str(ceili(timer))+" 秒，别急，我看着呢。"
		READY:return "炉边给你留了 "+str(batch())+" 个面包。雪松镇的林乔在南门里等你。"
	return ""

func prompt(id):
	match id:
		0:
			if stage==EMPTY:
				if remaining()>0:return "E  和面    /    今日还可烤 "+str(remaining())+" 炉"
				return "面粉用完了    /    去东边麦圃磨粉" if harvest_day!=a.w.night_count or grain else "面粉用完了    /    明日再来"
			if stage==MIX:return "E  揉面，盖布醒发"+("    /    旁边可加鲜奶" if a.milk>0 and not milk else "")
			if stage==RISE:return "面团正在发酵    /    "+str(ceili(timer))+" 秒"
			if stage==LOAD:return "面团已发好    /    去左侧石炉"
			return "E  查看烘烤进度"
		1:
			if stage==BAKING:return "面包正在上色    /    "+str(ceili(timer))+" 秒"
			if stage==READY:return "E  取出"+("奶香" if milk else "麦香")+"面包 × "+str(batch())
			if heat<=BAKETIME:return "E  往石炉添柴"
			if stage==LOAD:return "E  把面团送进石炉    /    "+str(int(BAKETIME))+" 秒"
			return "石炉已热    /    去长案揉面"
		2:
			if milk:return "面团里已加过鲜奶"
			if stage in [EMPTY,MIX] and a.milk>0:return "E  加鲜奶和面    /    每炉多烤一个"
			return "E  查看奶香面包配方"
		3:
			if loaves>0:return "E  切个面包    /    随身 × "+str(loaves)
			return "E  看值夜人的来信"
		4:
			if grain or grind>.0:return "已收麦    /    去门旁的石磨"
			if extra:return "随身有一袋新磨麦粉    /    可去西面的面包坊"
			if harvest_day==a.w.night_count:return "今日已收麦    /    明日再来"
			return "E  割一捆成熟小麦    /    可推磨换取麦粉"
		5:
			if grind>.0:return "石磨转动中    /    "+str(ceili(grind))+" 秒"
			if extra:return "麦粉已收好    /    回面包坊烤面包"
			return "E  推石磨，磨成麦粉" if grain else "E  看石磨的用法"
	return ""

func _start():
	if remaining()<=0:return false
	if day!=a.w.night_count:
		day=a.w.night_count
		loads=0
	if extra:extra=false
	else:loads+=1
	stage=MIX
	stroke=.789
	milk=false
	return true

func help_bake():
	if stage==EMPTY and _start():
		a.g.notice("约瑟分你一份酵头，已在案上和好面。可以加鲜奶，再揉一次。",4.2)
		return
	a.g.notice("约瑟    “"+hint()+"”",4.1)

func use(id,p):
	var g=a.g
	match id:
		0:
			if stage==EMPTY and _start():
				g.notice("温水和面，折叠揉匀。手边有鲜奶，可先加一罐再揉。",3.9)
				a.sound("pour",-14.,1.137,p)
			elif stage==MIX:
				stage=RISE
				timer=PROOF
				stroke=.834
				g.notice("面团揉匀了，醒发 6 秒。去左边给石炉添柴。")
				a.sound("roller",-18.,1.363,p)
			else:g.notice(hint())
		1:
			if stage==READY:
				if batch()+loaves>MAX_LOAVES:
					g.notice("面包袋装不下了，先去窗前餐桌吃一些。")
					return
				loaves+=batch()
				stage=EMPTY
				a.sound("roller",-15.,1.21,p)
				g.notice(("奶香" if milk else "麦香")+"面包 +"+str(batch())+"    /    可在餐桌吃，或送给雪松镇南门的林乔",4.35)
				milk=false
			elif stage==BAKING:g.notice(hint())
			elif heat<=BAKETIME:
				heat=96.
				g.notice("果木已经烧旺。"+("把面团送进炉子吧。" if stage==LOAD else "到长案上准备面团吧。"))
				a.sound("roller",-14.,.804,p)
			elif stage==LOAD:
				stage=BAKING
				timer=BAKETIME
				sliding=1.04
				g.notice("炉膛有了麦香。11 秒后出炉，约瑟会帮你照看。",3.81)
				a.sound("roller",-14.,1.024,p)
			else:g.notice(hint())
		2:
			if not milk and a.milk>0 and (stage==MIX or (stage==EMPTY and _start())):
				milk=true
				a.milk-=1
				stroke=.71
				a.sound("pour",-7.,1.139,p)
				g.notice("鲜奶 −1    /    回长案揉面，这一炉能烤出 3 个奶香面包。")
			else:g.notice("夏牧场的鲜奶能让面包松软。面团发酵前加一罐，每炉多烤一个。",4.3)
		3:
			if loaves>0:eat(p)
			else:
				note=true
				g.notice("“给南门的弟兄捎个面包吧。下雪了，今夜我值班。”    —— 雪松镇，林乔",4.53)

		4:
			if not grain and not extra and grind<=.0 and harvest_day!=a.w.night_count:
				harvest_day=a.w.night_count
				grain=true
				a.sound("roller",-19.,1.561,p)
				g.notice("小麦 +1 捆    /    带去田门北边的手摇石磨。",3.6)
			else:g.notice(prompt(4))
		5:
			if grain:
				grain=false
				grind=4.
				a.sound("roller",-11.,.74,p)
				g.notice("把脱粒的小麦倒进磨眼，转动磨盘。")
			elif grind>.0 or extra:g.notice(prompt(5))
			else:g.notice("田门旁能割一捆成熟的麦穗，放进石磨磨粉，就能多烤一炉。",4.2)

func eat(p):
	if loaves<=0:return
	loaves-=1
	a.g.health=minf(100.,a.g.health+21.)
	a.g.stamina=100.
	a.w.cold=maxf(.0,a.w.cold-31.)
	if a.g.camp.enabled:a.g.camp.d.hunger=minf(100.,a.g.camp.d.hunger+42.)
	a.sound("roller",-23.,1.784,p)
	a.g.notice("面包 −1    /    回满体力，恢复生命，随身还剩 "+str(loaves)+" 个")

func courier_prompt():
	if given==a.w.night_count:return "E  林乔    /    聊聊今晚的值守"
	if loaves>0:return "E  林乔    /    捎给守夜人一个面包"
	return "E  信差 · 林乔    /    "+("问面包坊的位置" if note else "接下守夜人的委托")

func delivery(p):
	if pocket>.0:return
	pocket=1.23
	if given==a.w.night_count:
		a.g.notice("林乔    “热汤配上刚烤的面包，今晚能撑过去了。明天见！”",4.16)
	elif loaves<=0:
		note=true
		a.g.notice("林乔    “去西境牧谷东北边的红瓦面包坊，帮值夜的弟兄捎个面包吧。”",4.76)
	else:
		given=a.w.night_count
		note=false
		orders+=1
		loaves-=1
		a.g.kits+=1
		a.g.scrap+=16
		a.g.points(105)
		a.sound("chime",-18.,1.241,p)
		a.g.notice("林乔收下面包，邀你去汤摊喝一碗。    医疗包 +1    废料 +16",4.03)

func supper_prompt():
	if given==a.w.night_count:
		if soup_day==a.w.night_count:return "E  热汤摊    /    翻看守夜人的留言"
		return "E  热汤摊    /    盛一碗土豆炖汤"
	if loaves>0:return "E  热汤摊    /    查看林乔的送餐路线"
	return "E  热汤摊    /    阅读守夜人的来信"

func supper(p):
	if given!=a.w.night_count:
		if loaves>0:a.g.notice("林乔在热汤摊和南门之间巡回送餐。把面包捎给她吧。",3.916)
		else:use(3,p)
		return
	if soup_day==a.w.night_count:
		a.g.notice("“这碗汤算我请的。等长夜过去，欢迎回家。”    —— 值夜班",3.943)
		return
	soup_day=a.w.night_count
	a.w.cold=.0
	a.g.health=minf(100.,a.g.health+24.)
	a.g.stamina=100.
	if a.g.camp.enabled:
		a.g.camp.d.hunger=minf(100.,a.g.camp.d.hunger+34.)
		a.g.camp.d.thirst=minf(100.,a.g.camp.d.thirst+25.)
	a.sound("pour",-13.,.912,p)
	a.g.notice("土豆炖汤配烤面包    /    体力回满，恢复生命，寒意散尽。",3.344)
