extends RefCounted
# The score stores keystrokes and their timing. No microphone or system
# input is used. The upright is playable without a network connection.
const KEYS=[KEY_A,KEY_W,KEY_S,KEY_E,KEY_D,KEY_F,KEY_T,KEY_G,KEY_Y,KEY_H,KEY_U,KEY_J,KEY_K]
const NATURAL=[0,2,4,5,7,9,11,12]
const NOTES=["C4","C♯","D","D♯","E","F","F♯","G","G♯","A","A♯","B","C5"]
const KEY_NAMES="AWSEDFTGYHUJK"
const CHROMATIC=[1,3,6,8,10]
const STUDY=[0,4,7,9,7,4,0,2,5,9,7,4,2,0]
const BEAT=[.0,.54,1.06,1.6,2.47,2.99,3.75,4.87,5.39,5.91,6.84,7.42,7.89,8.52]
var g
var recording=false
var playing=false
var track=[]
var live=[]
var score=[]
var held=[]
var voices=[]
var data=[]
var timer=.0
var reached=0
var time_end=.0
var play_index=0
var message=""
var cursor=0
var game=false
var learned=false
var victory=.0

func _init(game_ref):
	g=game_ref
	held.resize(KEYS.size())
	held.fill(.0)

func build():
	if not voices.is_empty() or g.testing:return
	for i in 13:data.append(load("res://assets/east29/upright/%d.wav"%(60+i)))
	for i in 12:
		var voice=AudioStreamPlayer.new()
		voice.volume_db=-13.
		g.add_child(voice)
		voices.append(voice)

func state():
	return {"record":track.duplicate(true),"learned":learned}

func restore(d):
	stop()
	if not d is Dictionary:d={}
	learned=bool(d.get("learned",false))
	track=[]
	var last=-1.
	if d.get("record") is Array:
		for row in d.record:
			if not row is Array or row.size()!=2:continue
			var t=float(row[0])
			var pitch=int(row[1])
			if t<last or not is_finite(t) or t>60. or pitch<0 or pitch>=KEYS.size():continue
			track.append([t,pitch])
			last=t
			if track.size()>=512:break

func open():
	build()
	stop()
	g.burst=0
	held.fill(.0)
	g.menu("upright")
	message="A 到 K 是白键，上排五个键弹半音。"

func stop():
	if recording:finish()
	game=false
	playing=false
	recording=false
	timer=.0
	reached=0
	victory=.0
	for voice in voices:voice.stop()

func finish():
	if not live.is_empty():track=live.duplicate(true)
	recording=false
	live=[]
	message="录好了 %d 个音，按 P 回放。"%track.size() if not track.is_empty() else "还没弹下第一个音。"

func toggle_record():
	if recording:
		finish()
		return
	game=false
	playing=false
	recording=true
	timer=.0
	live=[]
	message="从第一个音开始，最多记一分钟。再按 R 停止。"

func playback(demo=false):
	if recording:finish()
	if playing:
		playing=false
		message="已停止回放。"
		return
	game=false
	score=track.duplicate(true)
	if demo:
		score.clear()
		for j in STUDY.size():score.append([BEAT[j],STUDY[j]])
		message="《灯船靠岸》    小样"
	elif score.is_empty():
		message="先按 R 录下一段旋律。"
		return
	else:message="正在回放自己的旋律。"
	timer=.0
	play_index=0
	playing=true
	time_end=score[-1][0]+1.65

func learn():
	if recording:finish()
	playing=false
	game=true
	reached=0
	timer=.0
	message="跟着亮起的键弹一遍《灯船靠岸》。"

func press(index,human=true):
	if index<0 or index>=13:return
	if not voices.is_empty():
		var v=voices[cursor]
		v.stream=data[index]
		v.play()
		cursor=(cursor+1)%voices.size()
	held[index]=.45
	if not human:return
	if game:
		if STUDY[reached]==index:
			reached+=1
			message="稍慢些也好，听清楚每一个音。"
		else:message="再试一下 "+KEY_NAMES[STUDY[reached]]+" 键。"
		if reached==STUDY.size():
			game=false
			message="最后一个音落下，窗外有了船灯。"
			if not learned:
				g.points(85)
				learned=true
				message+="    +85 经验"
			victory=3.
	if recording:
		if live.is_empty():timer=.0
		live.append([timer,index])
		if live.size()>=512:finish()

func action(id):
	var op=id.trim_prefix("upright_")
	match op:
		"leave":g.menu("")
		"listen":playback(true)
		"learn":learn()
		"replay":playback()
		"record":toggle_record()
		_:press(int(op))

func key(code):
	if code in KEYS:press(KEYS.find(code))
	elif code==KEY_ESCAPE:g.menu("")
	elif code==KEY_P:playback()
	elif code==KEY_R:toggle_record()
	elif code==KEY_L:learn()
	elif code==KEY_SPACE:playback(true)
	elif code==KEY_BACKSPACE:
		playing=false
		game=false
		recording=false
		live=[]
		message="自由演奏"

func step(dt):
	for i in held.size():held[i]=maxf(.0,held[i]-dt)
	victory=maxf(.0,victory-dt)
	timer+=dt
	if playing:
		while play_index<score.size() and timer>=score[play_index][0]:
			press(score[play_index][1],false)
			play_index+=1
		if timer>time_end:
			playing=false
			message="曲子已经放完，可以再弹一遍。"
	if recording and not live.is_empty() and timer>=60.:finish()

func draw_key(u,i,x,y,width,height,dark):
	var r=Rect2(x,y,width,height)
	u.active["upright_"+str(i)]=r
	var hover=r.has_point(u.mouse)
	var wanted=game and STUDY[reached]==i
	var press_color=Color("ffd090") if not dark else Color("df9752")
	var orig=Color("24272b") if dark else Color("eee6d5")
	var ink=u.WHITE if dark else u.INK
	if wanted:
		orig=Color("68c6bc")
		ink=u.INK
	var c=orig.lerp(press_color,clampf(held[i]*4.,0.,1.))
	u.box(x,y,width,height,c.lightened(.1) if hover else c)
	u.box(x,y+height-7,width,7,c.darkened(.21))
	u.box(x+2,y,2,height-7,c.lightened(.19))
	u.txt(KEY_NAMES[i],x+width*.5,y+height-44,24,ink,u.latin,1)
	u.txt(NOTES[i],x+width*.5,y+height-18,14,ink,u.nums,1)

func draw(u):
	u.box(0,0,1600,900,Color("08191f70"))
	u.box(170,345,1260,491,Color("142627fc"))
	u.box(170,345,1260,3,u.AMBER)
	u.txt("旧琴房",209,403,29,u.WHITE)
	u.txt("滨江文化中心    /    澄湾",326,401,17,u.ASH)
	u.btn("upright_leave","起身",1249,367,145,45,false,"ESC",18)
	if recording:u.txt("●  录制中    %04.1f s"%(timer if not live.is_empty() else .0),1228,401,17,u.RED,u.cn,2)
	elif game:u.txt("练习   %d / %d"%[reached,STUDY.size()],1228,401,18,u.GREEN,u.cn,2)
	elif not track.is_empty():u.txt("已录    %d 个音"%track.size(),1228,401,17,u.AMBER,u.cn,2)
	u.txt(message,209,449,19,u.GREEN if victory>.0 else u.WHITE)
	var keys={}
	var x=211.
	var width=147.6
	u.box(x-6,474,1190.,242,Color("18120e"))
	for j in CHROMATIC.size():
		var i=CHROMATIC[j]
		var px=x+[1,2,4,5,6][j]*width-41.
		keys[i]=px
		u.active["upright_"+str(i)]=Rect2(px,479,82,138)
	for j in NATURAL.size():draw_key(u,NATURAL[j],x+j*width,479,width-2.4,230,false)
	for i in CHROMATIC:draw_key(u,i,keys[i],479.,82,138,true)
	u.btn("upright_listen","听一遍",211,751,280,53,false,"Space",19)
	u.btn("upright_learn","跟着弹",504,751,280,53,game,"L",19)
	u.btn("upright_record","结束录制" if recording else "开始录制",797,751,290,53,recording,"R",19)
	u.btn("upright_replay","停止回放" if playing else "回放旋律",1100,751,290,53,playing,"P",19)
