extends RefCounted
# A lightweight table view reuses the game's canvas and pointer mapping.
const Chess=preload("res://scripts/east29_xiangqi.gd")
const Weiqi=preload("res://scripts/east29_weiqi.gd")
const INK=Color("3f2c23")
const RED=Color("aa3224")
const BOARD=Color("e5b772")
const FRAME=Color("815331")
const PALE=Color("ffedbc")
const JADE=Color("376951")
const WOOD=preload("res://assets/wood_table_001_Diffuse.jpg")
const STEP=76.
const X=321.
var current
var chinese=true
var player
var w
var e
var tag=""
var village=0
var results={}
var finished=false
var delay=.0
var busy=false
var key_focus=-1
var tip=""
var seats={}
var loaded_slot=""
var row_y=106.

func _init(city):
	e=city
	w=e.w
	player=e.g

func state():
	return results.duplicate()

func restore(d):
	for k in ["xiangqi","weiqi"]:
		var value=0
		if d is Dictionary:value=int(d.get(k,0))
		results[k]=maxi(0,value)
	seats.clear()
	loaded_slot=""
	current=null

func open(item):
	if not e.activities.options():return false
	chinese=item.kind=="xiangqi"
	tag=item.kind
	village=item.town
	loaded_slot=item.tag
	if not seats.has(loaded_slot):
		seats[loaded_slot]=Chess.new() if chinese else Weiqi.new()
	current=seats[loaded_slot]
	row_y=106. if chinese else 144.
	player.menu("stone")
	finished=current.result!=0
	busy=false
	delay=.0
	tip=""
	key_focus=-1
	player.sound("place",-9,.79)
	return true

func leave():
	player.menu("")

func restart():
	current.reset()
	delay=.0
	busy=false
	finished=false
	tip=""
	key_focus=-1

func ready():
	return not busy and current.result==0 and current.turn==1

func tap():
	if current.result!=0:return
	delay=.31
	player.sound("place",-9.,1.28)
	busy=thinking()
	conclude()

func thinking():
	return not current.queue.is_empty() if chinese else current.waiting

func action(s):
	if s=="stone_exit":leave()
	elif s=="stone_reset":restart()
	elif s=="stone_back":
		if finished:return
		current.undo()
		busy=false
		delay=.0
		player.sound("click",-7,.82)
	elif s=="stone_tip" and ready():
		current.think(true)
		delay=.08
		busy=true
	elif s=="stone_pass" and ready() and not chinese:
		current.play(-1)
		tap()
		conclude()
	elif s.begins_with("stone_pos_") and ready():
		var i=int(s.trim_prefix("stone_pos_"))
		if i<0 or i>=(90 if chinese else 81):return
		var pieces=current.history.size()
		current.choose(i)
		if current.history.size()!=pieces:
			tap()
			conclude()
		else:player.sound("click",-12,.97)

func key(code):
	match code:
		KEY_E,KEY_ESCAPE:leave()
		KEY_R:restart()
		KEY_Z:action("stone_back")
		KEY_H:action("stone_tip")
		KEY_P:action("stone_pass")
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			if key_focus>=0:action("stone_pos_"+str(key_focus))
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			if key_focus<0:key_focus=58 if chinese else 40
			var v=Vector2i(key_focus%9,key_focus/9)
			v.x+=int(code==KEY_RIGHT)-int(code==KEY_LEFT)
			v.y+=int(code==KEY_DOWN)-int(code==KEY_UP)
			key_focus=clampi(v.x,0,8)+clampi(v.y,0,9 if chinese else 8)*9

func conclude():
	if finished or current.result==0:return
	finished=true
	if current.result==1:
		results[tag]=1+results.get(tag,0)
		var reward=23 if chinese else 18
		player.scrap+=reward
		player.points(48)
		tip="棋友送了你 %d 零件   ·   +48 XP"%reward
		player.sound("rank",-9.,1.06)
	else:
		tip="按 R 再来一盘。"
		player.sound("ping",-13.,.81)
	player.save()

func step(dt):
	if not current or finished:return
	if delay>.0:
		delay-=dt
		return
	if not thinking():return
	busy=true
	var moved=current.run()
	if moved:player.sound("place",-9.,1.04)
	busy=thinking()
	conclude()

func point(x,y):
	return Vector2(X+x*STEP,row_y+y*STEP)

func at(i):
	return point(i%9,i/9)

func grid(u):
	var bottom=9 if chinese else 8
	var rect=Rect2(X-48.,row_y-48.,STEP*8+96.,STEP*bottom+96.)
	u.draw_rect(rect.grow(12.),Color("533526"))
	u.draw_rect(rect.grow(9.),FRAME)
	u.draw_rect(rect.grow(4.),Color("966635"))
	u.draw_rect(rect,BOARD)
	u.draw_texture_rect(WOOD,rect,false,Color(1.,.85,.75,.157))
	u.draw_rect(rect.grow(-9.),Color("9f713bad"),false,1.3)
	u.draw_rect(Rect2(point(0,0)-Vector2.ONE*6.,Vector2(8,bottom)*STEP+Vector2.ONE*12.),INK,false,2.72)
	for y in range(bottom+1):u.draw_line(point(0,y),point(8,y),INK,1.65,true)
	for x in 9:
		if not chinese or x in [0,8]:u.draw_line(point(x,0),point(x,bottom),INK,1.68,true)
		else:
			u.draw_line(point(x,0),point(x,4),INK,1.59,true)
			u.draw_line(point(x,5),point(x,9),INK,1.59,true)
	if chinese:
		for palace in [0,7]:
			u.draw_line(point(3,palace),point(5,palace+2),INK,1.82,true)
			u.draw_line(point(5,palace),point(3,palace+2),INK,1.82,true)
		for y in [2,3,6,7]:
			for x in ([1,7] if y in [2,7] else [0,2,4,6,8]):
				for dx in [-1,1]:
					if x+dx<0 or x+dx>8:continue
					for dy in [-1,1]:
						var p=point(x,y)+Vector2(5*dx,5*dy)
						u.draw_line(p,p+Vector2(10*dx,0),INK,1.88)
						u.draw_line(p,p+Vector2(0,10*dy),INK,1.88)
		u.txt("楚   河",X+1.86*STEP,row_y+STEP*4.5+12,32,INK,u.cn,1)
		u.txt("漢   界",X+6.14*STEP,row_y+STEP*4.5+12,32,INK,u.cn,1)
	else:
		for id in [20,24,40,56,60]:u.draw_circle(at(id),5.7,INK,true,-1.,true)

func token(u,p,v):
	u.draw_circle(p+Vector2(2.8,4.),31.,Color("29180953"),true,-1.,true)
	if chinese:
		var ink=RED if v>0 else Color("203438")
		u.draw_circle(p+Vector2(0.,2.),30.,FRAME,true,-1.,true)
		u.draw_circle(p,29.,PALE if v>0 else Color("f9d799"),true,-1.,true)
		u.draw_arc(p,24.,.0,TAU,48,ink,1.84,true)
		u.draw_arc(p,26.6,.0,TAU,48,ink,.74,true)
		u.txt(current.label(v),p.x,p.y+12.,33,ink,u.cn,1)
	else:
		var base=Color("101a21") if v>0 else Color("afa699")
		var shade=Color("475056") if v>0 else Color("fffefb")
		for j in 14:
			var t=j/13.
			u.draw_circle(p-Vector2(7.,11.)*t,31.-18.*t,base.lerp(shade,smoothstep(0.,1.,t)),true,-1.,true)
		u.draw_arc(p-Vector2(0,5),19.,3.68,4.7,22,Color("ffffff31"),4.,true)

func context(u):
	var x=1035.
	u.txt(e.Sites.name_of(village)+"    /    街边棋摊",x,156,20,u.AMBER)
	u.txt("中国象棋" if chinese else "九路围棋",x,228,45,u.WHITE)
	u.txt(("执红" if chinese else "执黑") +"    ·    第 %d 手    ·    胜 %d 局"%[current.history.size()+1,results.get(tag,0)],x,269,18,u.ASH)
	u.box(x,297,458,1,u.LINE)
	var lines=["选红棋，再点绿圈落子。","先将死对方或困住对方即胜。","车走直线，马走日，炮隔子吃。","三次重复或连续 120 手无吃子算和。"] if chinese else [
		"点交叉点落子，黑先白后。","提光没有气的棋子，禁止重复局面。","死子须提净。双方停手或 208 手终局。","数子数空，白贴 5.5 目。"]
	for i in lines.size():u.txt(lines[i],x,340+35*i,18,u.ASH)
	if not chinese:u.txt("提子    黑  %d     白  %d"%current.captures,x,483,18,u.WHITE)
	u.txt(current.note,x,527,17,u.GREEN if current.result>0 else u.WHITE)
	if tip!="":u.txt(tip,x,568,18,u.AMBER)
	elif chinese and current.check:u.txt("将军",x,568,18,u.AMBER)
	u.btn("stone_tip","提示",x,599,218,55,false,"H",20)
	u.btn("stone_back","悔棋",x+232,599,218,55,false,"Z",20)
	u.btn("stone_reset","重新摆棋",x,669,218,55,false,"R",20)
	if not chinese:u.btn("stone_pass","停一手",x+232,669,218,55,false,"P",20)
	u.btn("stone_exit","离桌",x,740,450,62,true,"ESC",21)
	u.txt("本次游戏中，回到原桌可接着下。",x,840,16,u.ASH)

func draw(u):
	if not current:return
	u.box(0,0,1600,900,Color("071412df"))
	u.box(999,99,519,769,Color("0f2526f7"))
	grid(u)
	for i in current.board.size():
		var pos=at(i)
		var value=current.board[i]
		var target=Rect2(pos-Vector2.ONE*36.,Vector2.ONE*72.)
		u.active["stone_pos_"+str(i)]=target
		if value!=0:token(u,pos,value)
		if key_focus==i or target.has_point(u.mouse):u.draw_arc(pos,34.,.0,TAU,44,Color("ebfffba1"),2.5,true)
		if chinese:
			if current.selected==i:u.draw_arc(pos,33.,.0,TAU,48,JADE,4.,true)
			if i in current.choices:
				if value!=0:u.draw_arc(pos,32.,.0,TAU,44,JADE,4.,true)
				else:u.draw_circle(pos,10.,JADE,true,-1.,true)
			if i==current.last.y or i==current.last.x:u.draw_arc(pos,31.5,.0,TAU,44,Color("c8751b"),2.7,true)
			if i==current.hint.y:u.draw_arc(pos,23.,.0,TAU,48,Color("1479ad"),5.,true)
		else:
			if i==current.last:u.draw_circle(pos,6.,RED,true,-1.,true)
			if i==current.hint:u.draw_arc(pos,21.,.0,TAU,40,Color("1479ad"),4.,true)
	context(u)
