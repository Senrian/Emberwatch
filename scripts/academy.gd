extends RefCounted
# The lake has its own atlas ID, outside the old linear travel diary.
const ID=110
const ORIGIN=Vector3(860,4,616)
const HOSTS=[Vector3(2.42,.05,18.),Vector3(-26.7,.05,-15.9),Vector3(26.7,.05,-15.9)]
const DESKS=[Vector3(-23.6,0,-16.6),Vector3(23.6,0,-16.6),Vector3(0,0,-26.4),Vector3(0,0,18)]
const TITLES=["回声书库","炼金教室","星轨礼堂","子午庭院","观星塔"]
const TEACHERS=["守钟人  ·  岑远","典藏师  ·  乔砚","药剂师  ·  黎遥"]
const NOTES=["潮","风","星"]
const SEQ=[0,2,1,2]
const BRASS=Color("f2d18e")
const SEA=Color("86e4db")
const INK=Color("081723ed")
const PALE=Color("fff2d6")
const FADED=Color("adc3cc")
var g
var w
var halls
var ride
var lore
var best=0
var seals=0
var visited=false
var spent=-1
var course=-1
var done=false
var feedback=""
var hints=false
var progress=0
var heat=0
var turns=0
var angles=[]
var pulse=.0
var recent=-1
var playback=-1
var beat=.0
var inside_last=false
var voice
var talker
var caption=""

func _init(world):
	w=world
	g=w.g
	halls=preload("res://scripts/academy_halls.gd").new(self)
	ride=preload("res://scripts/academy_flight.gd").new(self)
	lore=preload("res://scripts/academy_fauna.gd").new(self)

func passed(index):
	return seals&(1<<index)!=0

func state():
	return {"lore":lore.state(),"best":best,"seals":seals,"ward":spent,"visited":visited}

func restore(data):
	silence()
	lore.restore(data.get("lore",{}))
	best=clampi(int(data.get("best",0)),0,10)
	seals=int(data.get("seals",0))&7
	if seals&3!=3:seals&=3
	visited=bool(data.get("visited",false))
	spent=int(data.get("ward",-1))
	halls._set_lamps()
	inside_last=false
	course=-1

func ward():
	if seals!=7 or spent==w.night_count or g.health>30 or g.health<=0:return
	spent=w.night_count
	g.health=minf(g.maxhp(),g.health+35.)
	chime(2)
	g.notice("回光护符亮了     +35 生命     ·     午夜重新充能",3.7)

func chime(id):
	w.alpine.sound("chime",-12.,[.75,1.,1.26,1.5][id],null)

func here(at):
	var p=at-ORIGIN
	if p.y< -1.5 or p.y>53.:return false
	return (absf(p.x)<44.7 and p.z>=-45. and p.z<39.65) or (absf(p.x)<4.8 and p.z>=39. and p.z<=140.)

func sheltered(at):
	var p=at-ORIGIN
	if p.y< -1. or p.y>15.:return false
	return (absf(p.x)<35. and p.z<4. and p.z>(-32. if absf(p.x)<11. else -28.)) or (absf(p.x)<6. and absf(p.z-29.)<1.6)

func place(pt,turn,tilt):
	g.player.position=ORIGIN+pt
	g.player.velocity=Vector3.ZERO
	g.yaw=turn
	g.pitch=tilt
	g.rise=0
	g.cam.fov=69.
	w.in_water=false
	w.rivers.depth=.0
	w.cold=.0
	g.arms.visible=false
	g.update_cam()

func arrive():
	w.selected=-1
	w.mail.guide=-1
	w.east.walks.goal=-1
	w.east.atlas.destination=-1
	w.east.atlas.world.clear_pin()
	place(Vector3(1.64,.18,102.),.017,.169)
	visited=true
	g.notice("静水湖    /    K 东岸异闻簿    ·    东翼北墙通往地下封印室",5.)

func step(dt):
	if talker and (g.msg_time<=0. or g.feedback!=caption or talker.node.global_position.distance_squared_to(g.player.position)>81.):silence()
	halls.step(dt)
	lore.tick(dt)
	var inside=not w.riding() and here(g.player.position)
	if inside:
		if not inside_last:
			visited=true
			g.cam.fov=69.
			g.burst=0
			g.building=false
			if w.east.atlas.world.pin==Vector2(ORIGIN.x,ORIGIN.z):w.east.atlas.world.clear_pin()
		w.cold=.0
		if not w.photo.active and not w.binoculars:g.arms.visible=false
	inside_last=inside

func station():
	var p=g.player.position-ORIGIN
	if p.y>41. and p.z< -30.:return 4
	var best=3.65
	var found=-1
	for i in DESKS.size():
		var d=p.distance_to(DESKS[i])
		if d<best:
			best=d
			found=i
	for i in 3:
		var d=p.distance_to(HOSTS[i])
		if d<minf(best,2.88):
			best=d
			found=i+5
	return found

func key_field(code):
	if w.riding() or w.photo.active or w.binoculars:return false
	if lore.field_key(code):return true
	var p=g.player.position-ORIGIN
	if code==KEY_J and w.in_water and absf(p.x)<59 and p.z> -64 and p.z<151:
		arrive()
		return true
	if not here(g.player.position):return false
	if code==KEY_Q and station()==4 and seals==7:
		ride.start()
		return true
	if code==KEY_E:return interact()
	if code==KEY_J:
		if p.z>39:place(Vector3(1.8,.16,23.5),.08,.21)
		else:place(Vector3(1.8,.16,33.5),.07,.15)
		g.notice("穿过雾门     ·     回到学院门楼")
		chime(0)
		return true
	if code in [KEY_8,KEY_G,KEY_X,KEY_V,KEY_Z,KEY_B,KEY_Y,KEY_L]:
		g.notice("校内步行    ·    按 J 回到门楼，M 打开舆图")
		return true
	return false

# One conversation at a time, even when two people are within reach.
# The subtitle and gesture still work in a build without a recorded line.
func talk(actor,speaker,words,mood,clip=""):
	if voice and voice.playing and actor==talker and caption==speaker+"    /    "+words:return
	silence()
	talker=actor
	caption=speaker+"    /    "+words
	var length=clampf(words.length()*.195,3.3,7.4)
	if not clip.is_empty():
		var path="res://assets/academy/voices/"+clip+".ogg"
		if ResourceLoader.exists(path):
			var audio=load(path)
			if not voice:
				voice=AudioStreamPlayer3D.new()
				voice.max_distance=10.
				voice.unit_size=3.4
				voice.volume_db=-1.8
				voice.panning_strength=.63
				w.root.add_child(voice)
			length=audio.get_length()
			voice.stream=audio
			voice.global_position=actor.node.global_position+Vector3.UP*1.53
			voice.play()
	actor.say(mood,length)
	g.notice(caption,length+.67)

func silence():
	if voice and voice.playing:voice.stop()
	if talker and talker.voice>0.:talker.finish()
	if g.feedback==caption:g.msg_time=.0
	talker=null
	caption=""

func speak(i):
	var lines=[
		"末班渡船走后，书库里的书就醒了。先去西翼听一听。",
		"听见了么？潮起，星落，风过，星又亮了。",
		"三粒暖砂，一片霜叶。等星火浮到液面，就可以收炉了。"]
	if passed(0):lines[1]="旧书里记着星仪的转法。先动外环，再动中环，最后转内环。"
	if passed(1):lines[2]="药炉的余温能点亮礼堂北端的星盘。"
	if seals&3==3:lines[0]="礼堂尽头的星仪通往塔顶。云散之前，去看看湖面吧。"
	if seals==7:lines[0]="你带着整个湖的星光。记住，护符每天只能救你一次。"
	var clip=("liyao_1" if passed(1) else "liyao_0") if i==2 else ""
	talk(halls.hosts[i],TEACHERS[i],lines[i],"hello",clip)

func interact():
	if not here(g.player.position):return false
	var index=station()
	var extra=lore.nearby()
	if extra>=0 and index<0:return lore.touch(extra)
	if index>=5:
		speak(index-5)
	elif index==4:
		place(Vector3(0,.16,-23.65),PI,.09)
		chime(1)
	elif index==3:
		var next=17.34 if w.hour>=7. and w.hour<17. else (21.42 if w.hour>=17. and w.hour<20. else 8.4)
		w.advance(fposmod(next-w.hour,24.))
		w.land.light(w.hour,g.player.position.x,g.player.position.z,g.player.position.y)
		chime(2)
		g.notice("日晷将天色拨至    "+w.time_text()+"     ·     E 再次转动")
	elif index==2 and seals&3!=3:
		g.notice("星仪还在沉睡    /    先收集"+("回声印  " if not passed(0) else "")+("炉火印" if not passed(1) else ""),3.5)
	elif index==2 and passed(2):
		ascend()
	elif index>=0:open(index)
	else:g.notice(instruction(),3.)
	return true

func ascend():
	place(Vector3(0,43.23,-34.15),0.,.32)
	chime(3)
	g.notice("观星塔    /    按 Q 开始飞行课，穿过七环可领取奖励    ·    E 返回礼堂",4.6)

func open(index):
	course=index
	g.menu("lesson")
	reset()

func reset():
	heat=0
	progress=0
	turns=0
	angles=[3,2,2]
	done=false
	hints=false
	recent=-1
	feedback=""
	pulse=.0
	playback=0 if course==0 else -1
	beat=.12

func tick(dt):
	pulse=maxf(0.,pulse-dt)
	if playback>=0:
		beat-=dt
		if beat<=0.:
			if playback==4:playback=-1
			else:
				recent=SEQ[playback]
				chime(recent)
				playback+=1
				beat=.57
				pulse=.44
	halls.step(dt)

func close():
	var go=course==2 and done
	course=-1
	playback=-1
	g.menu("")
	if go:ascend()

func key(code):
	if code==KEY_ESCAPE:close()
	elif done:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:close()
	elif code in [KEY_1,KEY_2,KEY_3]:play(code-KEY_1)
	elif code in [KEY_KP_1,KEY_KP_2,KEY_KP_3]:play(code-KEY_KP_1)
	elif code==KEY_R:reset()
	elif code==KEY_H:hints=not hints

func action(s):
	match s:
		"sch_exit":close()
		"sch_reset":reset()
		"sch_hint":hints=not hints
		"sch_0","sch_1","sch_2":play(int(s.right(1)))

func play(i):
	if done:return
	playback=-1
	pulse=.41
	recent=i
	turns+=1
	feedback=""
	match course:
		0:
			chime(i)
			if i==SEQ[progress]:
				progress+=1
				if progress==4:complete()
			else:
				progress=1 if i==SEQ[0] else 0
				feedback="回声散了，听一遍再试。按 R 重放。"
		1:
			var level=heat+[3,5,-2][i]
			if level<0 or level>10:
				feedback="药液不能超出 0 到 10 格，换一味试试。"
				chime(0)
				return
			heat=level
			w.alpine.sound("pour",-12.,.86+heat*.05,null)
			if heat==7:complete()
		2:
			chime(i)
			for j in range(i,mini(i+2,3)):angles[j]=(angles[j]+1)%4
			if angles==[0,0,0]:complete()

func complete():
	done=true
	hints=false
	var first=not passed(course)
	seals|=1<<course
	feedback="已点亮"+["回声印","炉火印","星轨印"][course] if first else "温习完成"
	if first and course==2:
		g.skill_pts+=1
		feedback="获得 1 技能点与回光护符    ·    生命降至 30 时回复 35，每天一次"
	halls._set_lamps()
	chime(3)
	if first:g.save()

func instruction():
	var p=g.player.position-ORIGIN
	if p.y>40:return "Q 飞行课    ·    最佳穿环   %d / 10"%best
	if p.z>29:return "沿桥穿过双塔    ·    J 直达庭院"
	if not passed(0):return "西翼回声书库    /    找到飞舞的书页"
	if not passed(1):return "东翼炼金教室    /    调制星火药剂"
	if not passed(2):return "回到礼堂尽头    /    让三星同向"
	return "礼堂星仪通往塔顶   /   护符"+("充能中" if spent==w.night_count else "已就绪")

func draw(u):
	var p=g.player.position-ORIGIN
	var spot=station()
	var extra=lore.nearby()
	var loc="星潮学院"
	if p.z>39:loc="引星长桥"
	elif p.y>40:loc=TITLES[4]
	elif p.z<4. and absf(p.x)<35:loc=TITLES[0 if p.x< -11 else 1 if p.x>11 else 2]
	u.box(46,42,382,116,Color("081723d3"))
	u.box(46,42,3,116,BRASS)
	u.txt(loc,66,80,26,PALE)
	u.txt(w.time_text(),402,78,20,BRASS,u.nums,2)
	u.txt(instruction(),67,111,17,FADED)
	for i in 3:
		u.draw_circle(Vector2(75+i*115,135),5.,SEA if passed(i) else Color("617478"))
		u.txt(["回声印","炉火印","星轨印"][i],90+i*115,141,16,SEA if passed(i) else FADED)
	if extra>=0 and spot<0:
		u.box(565,732,470,54,INK)
		u.txt("E     "+lore.label(extra),800,768,21,BRASS,u.cn,1)
	elif spot>=0:
		var label=TEACHERS[spot-5]+"    交谈" if spot>=5 else ["聆听书页","调配星火药剂","登上观星塔" if passed(2) else "校准星仪","转动日晷","返回礼堂        Q  飞行课"][spot]
		u.box(596,732,408,54,INK)
		u.txt("E     "+label,800,768,22,BRASS,u.cn,1)
	elif p.y<40 and p.z<30:
		var k=0 if not passed(0) else 1 if not passed(1) else 2
		var d=DESKS[k]-p
		var heading=wrapf(atan2(d.x,-d.z)+g.yaw,-PI,PI)
		var dx=800.+clampf(heading,-1.,1.)*282.
		u.txt(("‹  " if heading< -.92 else "")+TITLES[k]+"    %d m"%int(d.length())+("  ›" if heading>.92 else ""),dx,79,17,BRASS,u.cn,1,true)
	u.txt("K  东岸异闻簿      J  "+("直达庭院" if p.z>39 else "回门楼")+"      M  舆图      T  相机      F7  隐藏界面",1544,852,17,PALE,u.cn,2,true)
	u.draw_circle(Vector2(800,450),2,PALE)

func panel(u):
	u.box(-u.origin.x,-u.origin.y,u.size.x,u.size.y,Color("0209108f"))
	u.box(333,104,934,692,INK)
	u.border(343,114,914,672,Color("b597638f"),1.4)
	for x in [343,1257]:
		for y in [114,786]:
			u.draw_circle(Vector2(x,y),4.,BRASS)
	u.txt("星  潮  学  院     /     "+TITLES[course],800,170,19,BRASS,u.cn,1)
	u.txt(["听见书页的回声","一盏不熄的星火","让三颗星指向北方"][course],800,229,36,PALE,u.cn,1)
	u.txt(["聆听四声钟鸣，按相同顺序敲响下方的钟。","将炉温调到 7 格，始终维持在 0 到 10 格之间。","每次顺时针转动一格。外环会带动中环，中环会带动内环。"][course],800,274,20,FADED,u.cn,1)
	match course:
		0:
			for i in 4:
				var pos=Vector2(587+i*142,394)
				var glow=progress>i or (playback==i+1 and pulse>0.)
				u.draw_circle(pos,52.,Color("194447") if glow else Color("122937"))
				u.draw_arc(pos,52.,0,TAU,72,SEA if glow else BRASS,2.,true)
				u.txt(NOTES[SEQ[i]],pos.x,pos.y+13,34,SEA if glow else PALE,u.cn,1)
			u.txt("钟声响起 …" if playback>=0 else "已经奏响   %d / 4"%progress,800,493,19,FADED,u.cn,1)
		1:
			u.txt("炉温    %02d    /    10"%heat,800,352,25,SEA,u.cn,1)
			for i in 10:
				u.box(516+57*i,382,52,58,Color("af6130") if heat>i else Color("203340"))
				if i==6:u.border(516+57*i,382,52,58,BRASS,3.)
				u.txt(str(i+1),542+57*i,420,19,PALE,u.nums,1)
			u.txt("药方目标    7 格",800,488,19,BRASS,u.cn,1)
		2:
			var c=Vector2(800,414)
			u.txt("北",800,311,17,BRASS,u.cn,1)
			for i in 4:u.draw_line(c,c+Vector2.UP.rotated(i*PI/2)*98.,Color("395564"),1.2)
			for i in 3:
				var r=90-i*29
				var color=[BRASS,SEA,Color("c6b6ff")][i]
				u.draw_arc(c,r,0,TAU,96,color,1.65,true)
				var pos=c+Vector2.UP.rotated(angles[i]*PI/2)*r
				u.draw_circle(pos,10.,INK)
				u.draw_circle(pos,7.,color)
				u.txt(["外环","中环","内环"][i]+"    "+["北","东","南","西"][angles[i]],998,370+i*48,18,color)
	if done:
		u.txt(feedback,800,562,22,SEA,u.cn,1)
		u.btn("sch_exit",["收下回声印","收下炉火印","登上观星塔"][course],646,622,308,64,true,"ENTER",22)
		return
	var labels=[["潮","风","星"],["暖砂   +3","焰粉   +5","霜叶   −2"],["外环 + 中环","中环 + 内环","内环"]][course]
	for i in 3:u.btn("sch_"+str(i),labels[i],455+i*235,590,220,61,pulse>0. and recent==i,str(i+1),20)
	var clue=["1   ·   3   ·   2   ·   3","暖砂、暖砂、暖砂，最后加霜叶。","先转外环，接着转中环，最后转内环。"][course]
	u.txt("重置后试试    "+clue if hints else feedback,800,550,19,BRASS,u.cn,1)
	u.btn("sch_hint","收起提示" if hints else "提示",455,696,220,48,false,"H",18)
	u.btn("sch_reset","重听" if course==0 else "重置",690,696,220,48,false,"R",18)
	u.btn("sch_exit","离开",925,696,220,48,false,"ESC",18)
