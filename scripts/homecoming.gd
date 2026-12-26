extends RefCounted
# A print belongs to the town once framed. Subsequent darkroom work stays private
# until the player explicitly changes this display.
const Board=preload("res://scripts/lantern_board.gd")
const NAMES=["陆岚","杜伯","阿川"]
const ROLES=["巡路员","木匠","向导"]
const SITES=["南门","篝火"]
const STOPS=[Vector3(-6.47,.015,25.22),Vector3(6.62,.015,16.52)]
const FACING=[1.18,-1.32]
const TIMES=[2.82,1.02,1.17]
const TASKS=["立起松木灯架","装上照片和铜扣","给灯铃上弦"]
const SOUNDS=["mallet","print","winder"]
const INK=Color("101a1af2")
const GOLD=Color("ffcf89")
var w
var g
var people
var board
var phase=0 # 0 introduction, 1 bring a print, 2 build, 3 return, 4 finished
var site=0
var assembly=0
var print_key=""
var wood_given=false
var trail_day=-1
var visits=[0,0,0]
var guiding=true
var talking=-1
var line=""
var responses=[]
var selected=0
var elapsed=0.
var original_fov=69.
var initial_basis
var working=0.
var start_at
var visible_target=-1
var field_hint=""

func _init(world):
	w=world
	g=w.g
	people=w.neighbors
	board=Board.new(w)
	for clip in ["bell","print","mallet","winder","mitt"]:
		g.audio["road_"+clip]=load("res://assets/homecoming/"+clip+".ogg")

func state():
	return {"phase":phase,"site":site,"frame":assembly,"picture":print_key,"gift":wood_given,"maps":trail_day,"visits":visits.duplicate(),"guide":guiding}

func restore(data):
	stop()
	phase=clampi(data.get("phase",0),0,4)
	site=clampi(data.get("site",0),0,1)
	assembly=3 if phase>=3 else (clampi(data.get("frame",0),0,2) if phase==2 else 0)
	print_key=str(data.get("picture",""))
	wood_given=bool(data.get("gift",false))
	trail_day=int(data.get("maps",-1))
	guiding=bool(data.get("guide",true))
	for i in 3:
		visits[i]=maxi(0,data.visits[i]) if data.get("visits",[]).size()>i else 0
	sync_board()

func sync_board():
	board.present(assembly if phase>=2 else -1,position(),FACING[site],print_key)

func position():return w.hearth.center+STOPS[site]
func bonus(id):return phase>=3 and site==id

func stop():
	working=0.
	if talking>=0:finish()
	board.cancel()
	field_hint=""

func finish(close_menu=true):
	if talking<0:return
	people.talk(false,talking)
	talking=-1
	g.cam.fov=original_fov
	g.update_cam()
	responses.clear()
	g.msg_time=0.
	if close_menu and g.page=="neighbor":g.menu("")

func say(words,choices,mood="talk"):
	line=words
	selected=0
	responses=choices.duplicate()
	responses.append(["走了，回头见。" if phase==4 else "回头再聊。","leave"])
	people.reply(mood,clampf(.12*line.length(),1.5,4.2))
	g.hud.active.clear()
	g.hud.queue_redraw()

func begin(id):
	if id<0 or id>=3 or g.page!="" or not people.nearby(id) or w.riding() or w.photo.active:return false
	w.binoculars=false
	g.arms.visible=false
	g.msg_time=0.
	original_fov=g.cam.fov
	initial_basis=g.cam.global_basis.orthonormalized()
	elapsed=0.
	talking=id
	visits[id]+=1
	people.talk(true,id)
	g.menu("neighbor")
	g.sound("road_mitt",-12,randf_range(.86,1.05),people.face(id))
	greet()
	return true

func greet():
	var night=w.hour>18. or w.hour<6.
	match talking:
		0:
			if phase==4:
				var update=["换上刚洗好的照片。","replace"] if new_photo() else ["说说今天的巡路。","rounds"]
				say("喏，又有人在看你那张照片了。\n回来歇脚的人，总爱指着上面问路。",[update,["灯还亮着吗？","result"]],"yes")
			elif phase==3:
				say("从南门就看见了。那张照片底下，\n你还给我留了一行写名字的地方。",[["名字该让谁写？","thanks"]],"thanks")
			elif phase==2:
				var options=[["怎么装？","method"]]
				if assembly==0:options.append(["想换个地方。","sites"])
				say("我得在这儿等最后一班巡山队。\n灯架装在"+SITES[site]+"，一进镇就能看见。",options)
			elif phase==1 and w.studio.prints>0:
				say("等一下，手套上都是雪。\n让我看看……就用你带来的这张吧。",[["一起挑个地方。","sites"],["我还想再洗一张。","studio"]],"yes")
			elif phase==1:
				say("东街有间照相馆。上回我去的时候，\n暗房里还夹着几张老底片。",[["怎么洗照片？","studio"],["灯牌的木料呢？","wood"]])
			else:
				var ask="南门外，雪一下就看不见路了。\n我想给晚归的人留盏灯，再挂张照片。"
				if visits[0]>1:ask="风雪把路标上的字又糊住了。\n上回说的那块灯牌，还愿意搭把手吗？"
				say(ask,[["我来帮忙。","accept"],["为什么还要照片？","why"]])
		1:
			var first="手伸过来，烤烤火。今儿的松木冻得\n跟石头似的，锯坏了两把锯子。"
			if visits[1]>1:first="别靠太近。上回一粒火星子蹦过来，\n把我这只袖口烧了半拉。"
			var options=[["想学做个结实的灯架。","method"]]
			if phase in [1,2] and assembly==0 and not wood_given:options.push_front(["陆岚要做灯牌，有余料吗？","gift"])
			else:options.append(["伐木工坊在哪儿？","mill"])
			say(first,options)
		2:
			var note="天黑之前我在河滩上看见一只苍鹭。\n它拿一只脚站着，比我可耐冻多了。"
			if not night:note="出南门别急着赶路，看看雪地里\n那些脚印。鹿昨晚上也来听过铃声。"
			if w.weather.level>.48:note="看见墙上那盏灯了吗？风这么大，\n出去没几步，连那盏灯都找不着了。"
			var options=[["能带我认认路吗？","trail"],["说说河谷那段路。","river"]]
			say(note,options)

func new_photo():
	return w.studio.prints>0 and w.studio.print_id()!=print_key

func action(code):
	if g.page!="neighbor" or talking<0 or not code.begins_with("neighbor_"):return
	var i=int(code.trim_prefix("neighbor_"))
	if i>=0 and i<responses.size():choose(i)

func key(code):
	if code==KEY_ESCAPE:
		finish()
	elif code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		selected=posmod(selected+(1 if code in [KEY_DOWN,KEY_S] else -1),responses.size())
	elif code in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:choose(selected)
	elif code>=KEY_1 and code<=KEY_3 and code-KEY_1<responses.size():choose(code-KEY_1)

func choose(i):
	var event=responses[i][1]
	if event=="leave":
		finish()
		return
	g.sound("click",-16,.81)
	match event:
		"accept":
			phase=1
			guiding=true
			if w.studio.prints>0:say("你在照相馆已经洗过一张了？\n太好了，给我看看。",[["用刚洗的这张。","sites"],["我想再去照相馆看看。","studio"]],"thanks")
			else:say("那就劳驾你跑一趟东街。照相馆在\n药草铺隔壁。挑一张你喜欢的，带回来。",[["怎么洗照片？","studio"],["木料去哪儿找？","wood"]],"thanks")
			g.save()
		"why":
			say("弟弟回来的那天，连路牌上的字都\n认不清了。可他一眼就认出了那座桥。",[["那我们就给它装张照片。","accept"]])
		"studio":
			say("左手边的老相机能选底片。到里面的\n操作台曝光、显影、定影，晾好再取。",[],"yes")
		"wood":
			say("找篝火东边的杜伯。他做的榫头，\n比我钉的钉子还牢。",[])
		"sites":
			say("南门的灯能帮墙哨照远些。火边的灯，\n能给走夜路的人留一袋热水。你挑。",[["南门西侧 · 墙哨射程加 6 米","gate"],["篝火东侧 · 每次领 8 分钟保暖","fire"]])
		"gate","fire":
			if assembly>0 or w.studio.prints<1 or phase not in [1,2]:return
			phase=2
			site=0 if event=="gate" else 1
			print_key=w.studio.print_id()
			sync_board()
			guiding=true
			say("地上给你留了两根桩，正好卡住灯架。\n用一份松木构件，先把架子立起来。",[["木料找谁拿？","wood"]],"yes")
			g.save()
		"gift":
			if not wood_given and phase in [1,2] and assembly==0:
				wood_given=true
				w.hearth.trades.boards+=1
				g.sound("road_mitt",-7)
				g.save()
			say("早给你留好了。瞧这道纹，顺着它下钉。\n拿稳了，这块松木可比看上去沉。",[["还有什么要注意的？","method"]],"yes")
		"method":
			say("先把腿固定在木桩上，再扣相片。\n最后拧紧灯铃的发条，听见响就行。",[["木料用完了怎么办？","mill"]])
		"mill":
			say("西北角那家就是。到里头的锯台边上，\n花十个零件就能锯两份构件。",[])
		"trail":
			var pick=23
			for id in [23,24,21,20,22]:
				if id not in w.found:
					pick=id
					break
			w.selected=pick
			w.mail.guide=-1
			if trail_day!=w.night_count:
				trail_day=w.night_count
				w.hearth.trades.wax=480.
				say("我把"+w.NAMES[pick]+"标在舆图上了。\n脚抬起来。给你蹭点蜡，能省八分钟脚力。",[],"yes")
			else:say("给你标好了，去"+w.NAMES[pick]+"。\n鞋蜡明天才有新的，别都磨在雪地里。",[])
			g.save()
		"river":
			say("过桥找红信箱。下游有一条缆渡船，\n要是船不在，拉码头上的绞盘就行。",[])
		"thanks":
			if phase!=3:return
			phase=4
			g.scrap+=36
			g.points(90)
			g.save()
			say("等他们自己回来写。今天，第一个写你。\n这是巡路队凑的，三十六个零件，收好。",[["以后还能换照片吗？","result"]],"thanks")
		"rounds":
			say("南坡有两行新脚印，出去一行，回来\n一行。我巡到那儿，心就放下了。",[])
		"result":
			say(("南门的灯一亮，墙哨能多看六米。" if site==0 else "火旁的灯下备着热水袋，出门前去拿。")+"\n洗了新照片就带来，我帮你换。",[])
		"replace":
			if new_photo() and phase==4:
				print_key=w.studio.print_id()
				sync_board()
				g.sound("road_print",-6)
				g.save()
			say("换好了。你看，同一条回家的路，\n每次走，又有一点不一样。",[],"thanks")

func scene_step(dt):
	if talking<0:return
	people.scene_step(dt)
	elapsed+=dt
	var f=smoothstep(0.,.48,elapsed)
	var v=people.face(talking)-g.cam.global_position
	if v.length()>.3 and absf(v.normalized().y)<.97:
		var target=Basis.looking_at(v,Vector3.UP)*Basis(Vector3.RIGHT,-.082)
		g.cam.global_basis=initial_basis.slerp(target,f)
		g.cam.fov=lerpf(original_fov,clampf(84./v.length(),33.,68.),f)

func dialogue(u):
	if talking<0:return
	# Preserve the centre of the frame for faces, with the same baseline on
	# ultrawide displays and in the editor's 16:9 viewport.
	var x=224.
	var y=600.
	u.box(x,y,1152,226,INK)
	u.box(x,y,1152,2,Color("c0985f"))
	u.box(x+588,y+30,1,167,Color("fff0cf29"))
	u.txt(NAMES[talking],x+36,y+58,29,GOLD)
	u.txt(ROLES[talking]+"    /    雪松镇",x+142,y+56,17,u.ASH)
	var rows=line.split("\n")
	for j in rows.size():u.txt(rows[j],x+36,y+112+37*j,22,u.WHITE)
	u.txt("↑ ↓  选择      E  回应      ESC  离开",x+36,y+196,16,u.ASH)
	for j in responses.size():
		var tag="neighbor_"+str(j)
		var rect=Rect2(x+620,y+24+62*j,500,55)
		u.active[tag]=rect
		var hot=rect.has_point(u.mouse)
		if hot or j==selected:u.draw_rect(rect,Color("724f31c4") if hot else Color("ba8a5036"))
		u.txt(str(j+1),rect.position.x+15,rect.position.y+36,20,GOLD,u.nums)
		u.txt(responses[j][0],rect.position.x+53,rect.position.y+35,19,GOLD if hot or j==selected else u.WHITE)
		if j==selected:u.box(rect.position.x,rect.position.y,3,55,GOLD)

func work_focus():
	if phase<2 or w.riding():return false
	var p=position()
	var to=p+Vector3.UP*1.32-g.cam.global_position
	return to.length()<2.95 and to.length()>.47 and to.normalized().dot(-g.cam.global_basis.z)>.52 and absf(g.player.position.y-p.y)<1.1

func has_wood():
	return g.cheats[2] or w.hearth.trades.boards>0

func interact():
	if not w.hearth.protected(g.player.position) or w.riding() or w.hearth.tea.seated:return false
	if working>0.:
		cancel_work()
		return true
	if work_focus():
		if assembly==3:
			board.ring=2.
			g.sound("road_bell",-5,1.,position()+Vector3.UP*2.)
			if site==1:
				w.hearth.trades.heat=480.
				w.cold=0.
				g.notice("热水袋收好了    ·    八分钟内免受严寒",3.)
			else:g.notice("南门灯铃    ·    六座墙哨的射程增加了 6 米",3.)
			g.save()
		elif assembly==0 and not has_wood():
			g.notice("需要一份松木构件    ·    "+("去西北角工坊锯制" if wood_given else "问篝火东边的杜伯要一份"),4.)
		elif assembly==0 and not board.safe_to_build(g.player.position):
			g.notice("给支架腾点地方，后退一步")
		else:
			working=TIMES[assembly]
			start_at=g.player.position
			g.sound("road_"+SOUNDS[assembly],-6,1.,position()+Vector3.UP*1.3)
		return true
	return begin(people.closest())

func cancel_work():
	if working<=0.:return
	working=0.
	board.cancel()
	g.notice("先收起工具，已装好的部分留在原地")

func build_step(dt):
	if working<=0.:return
	if not work_focus() or g.player.position.distance_to(start_at)>.58 or w.photo.active or w.binoculars:
		cancel_work()
		return
	working=maxf(0.,working-dt)
	board.progress(assembly,1.-working/TIMES[assembly])
	if working>0.:return
	if assembly==0:
		if not has_wood() or not board.safe_to_build(g.player.position):
			board.cancel()
			return
		if not g.cheats[2]:w.hearth.trades.boards-=1
	assembly+=1
	if assembly==3:
		phase=3
		g.sound("road_bell",-4,1.,position()+Vector3.UP*2.)
		g.notice("灯亮了    ·    去找南门巡路的陆岚",4.)
	sync_board()
	g.save()

func toggle():
	guiding=not guiding
	g.notice("打开归途灯牌引导" if guiding else "收起归途灯牌引导")
	g.save()

func step(dt):
	build_step(dt)
	board.step(dt)
	field_hint=""
	visible_target=-1
	if w.riding() or w.photo.active or not w.hearth.protected(g.player.position):return
	visible_target=people.closest()
	if working>0.:field_hint=TASKS[assembly]+"    ·    再按 E 暂停"
	elif work_focus():
		if assembly<3:
			field_hint=TASKS[assembly]+("    ·    松木构件 × 1" if assembly==0 else "")
		else:field_hint="取一袋热水    ·    保暖八分钟" if site==1 else "摇铃    ·    南门灯牌"
	elif visible_target>=0:field_hint="和"+NAMES[visible_target]+"说话    ·    "+ROLES[visible_target]
	else:field_hint=w.studio.prompt()
	if field_hint!="":
		w.hearth.hot="welcome"
		w.hearth.description=field_hint

func objective():
	if phase==1 and w.studio.prints==0:
		if w.studio.inside(g.player.position):
			return [w.studio.local_point(Vector3(0,.1,-1.38)),"在里间的操作台洗一张照片"]
		return [w.hearth.center+Vector3(16.3,0,-10),"东街照相馆  ·  洗一张照片"]
	if phase==2:
		if assembly==0 and not has_wood():
			if wood_given:return [w.hearth.center+Vector3(-17,0,-19),"伐木工坊  ·  补一份构件"]
			return [people.where(1),"找杜伯要一份构件"]
		return [position(),SITES[site]+"  ·  "+TASKS[assembly]]
	return [people.where(),["和巡路员陆岚见面","把照片拿给陆岚","", "告诉陆岚，灯亮了"][phase]]

func draw(u):
	if working>0.:
		u.bar(676,597,248,4,1.-working/TIMES[assembly],GOLD)
	if not guiding or phase>=4 or w.hearth.inside(g.player.position) or w.hearth.trades.room>=0:return
	if phase==0 and w.studio.inside(g.player.position):return
	var obj=objective()
	var dest=obj[0]
	var v=dest-g.player.position
	var delta=wrapf(atan2(v.x,-v.z)+g.yaw,-PI,PI)
	var angle=clampf(delta,-1.12,1.12)
	var dist=roundi(Vector2(v.x,v.z).length())
	var row=115 if w.mail.guide!=-1 or w.selected!=-1 else 90
	var x=800+angle*210.
	u.txt(("‹  " if delta< -1.1 else "")+obj[1]+("  ›" if delta>1.1 else "")+"    "+str(dist)+" m",x,row,16,GOLD,u.cn,1,true)
	if dist<3 or dist>35 or absf(delta)>.83:return
	var pin=dest+Vector3.UP*(2.1+.043*sin(g.clock_s*2.8))
	if g.cam.is_position_behind(pin):return
	var at=g.cam.unproject_position(pin)-u.origin
	if Rect2(135,177,1330,526).has_point(at):
		u.draw_circle(at,8.,Color("15232bb7"))
		u.draw_arc(at,7.,0.,TAU,18,GOLD,1.6,true)
		u.draw_circle(at,2.8,GOLD)
