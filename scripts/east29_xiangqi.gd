extends RefCounted
# Red plays toward the top. Positive pieces belong to the player.
const GLYPHS=["","帥","仕","相","馬","車","炮","兵","將","士","象","馬","車","砲","卒"]
const VALUE=[0,14000,225,245,418,885,465,108]
const ORTHO=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]
const DIAG=[Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]
const BACK=[5,4,3,2,1,2,3,4,5]
var board=PackedInt32Array()
var last=Vector2i(-1,-1)
var selected=-1
var choices=[]
var history=[]
var queue=[]
var best=-INF
var best_move=Vector2i(-1,-1)
var check=false
var result=0
var calm=0
var review=false
var analysis_step=0
var turn=1
var note=""
var hint=Vector2i(-1,-1)

func _init():
	reset()

func reset():
	board.resize(90)
	board.fill(0)
	for i in 9:
		board[i]=-BACK[i]
		board[81+i]=BACK[i]
	for i in [1,7]:
		board[18+i]=-6
		board[63+i]=6
	for i in [0,2,4,6,8]:
		board[27+i]=-7
		board[54+i]=7
	turn=1
	calm=0
	last=Vector2i(-1,-1)
	hint=last
	selected=-1
	choices.clear()
	history.clear()
	check=false
	result=0
	note="你执红先走。点一枚棋子，看它能去哪里。"
	queue.clear()
	analysis_step=0
	review=false

func label(v):
	return GLYPHS[absi(v)+(7 if v<0 else 0)]

func point(i):
	return Vector2i(i%9,i/9)

func valid(p):
	return p.x>=0 and p.x<9 and p.y>=0 and p.y<10

func code(p):
	return p.y*9+p.x

func palace(p,side):
	return p.x>=3 and p.x<=5 and (p.y>=7 if side>0 else p.y<=2)

func across(p,side):
	return p.y<5 if side>0 else p.y>=5

func add_if(out,p,side):
	if valid(p) and board[code(p)]*side<=0:out.append(code(p))

func pseudo(i):
	var out=[]
	var p=point(i)
	var side=signi(board[i])
	var k=absi(board[i])
	match k:
		1:
			for dir in ORTHO:
				var q=p+dir
				if palace(q,side):add_if(out,q,side)
			var q=p+Vector2i.UP*side
			while valid(q):
				var v=board[code(q)]
				if v!=0:
					if v==-side:out.append(code(q))
					break
				q+=Vector2i.UP*side
		2:
			for dir in DIAG:
				var q=p+dir
				if palace(q,side):add_if(out,q,side)
		3:
			for dir in DIAG:
				var q=p+dir*2
				if valid(q) and not across(q,side) and board[code(p+dir)]==0:add_if(out,q,side)
		4:
			for dir in ORTHO:
				var q=p+dir
				if not valid(q) or board[code(q)]!=0:continue
				var v=Vector2i(dir.y,dir.x)
				add_if(out,q+dir+v,side)
				add_if(out,q+dir-v,side)
		5,6:
			for dir in ORTHO:
				var q=p+dir
				var over=false
				while valid(q):
					var target=code(q)
					var occupant=board[target]
					if occupant==0:
						if not over:out.append(target)
					elif k==6 and not over:over=true
					else:
						if occupant*side<0:out.append(target)
						break
					q+=dir
		7:
			add_if(out,p+Vector2i.UP*side,side)
			if across(p,side):
				add_if(out,p+Vector2i.LEFT,side)
				add_if(out,p+Vector2i.RIGHT,side)
	return out

func checked(side):
	var king=board.find(side)
	if king<0:return true
	var p=point(king)
	for dir in ORTHO:
		var q=p+dir
		var pass_one=false
		while valid(q):
			var v=board[code(q)]
			if v!=0:
				if pass_one:
					if v==-6*side:return true
					break
				if v==-side*5 or (dir.x==0 and v==-side):return true
				if q==p+dir and v==-7*side and (dir.y==-side or dir.x!=0):return true
				pass_one=true
			q+=dir
	# Horse legs are measured from the attacker's end of the L.
	for step in DIAG:
		var foot=p+step
		if not valid(foot) or board[code(foot)]!=0:continue
		for dir in [Vector2i(step.x,0),Vector2i(0,step.y)]:
			var q=foot+dir
			if valid(q) and board[code(q)]==-4*side:return true
	return false

func test_move(i,j):
	var v=board[j]
	board[j]=board[i]
	board[i]=0
	return v

func rewind(i,j,v):
	board[i]=board[j]
	board[j]=v

func legal(i):
	var moves=[]
	var side=signi(board[i])
	for j in pseudo(i):
		var taken=test_move(i,j)
		if not checked(side):moves.append(j)
		rewind(i,j,taken)
	return moves

func all(side):
	var out=[]
	for i in 90:
		if board[i]*side>0:
			for j in legal(i):out.append(Vector2i(i,j))
	return out

func can_move(side):
	for i in 90:
		if board[i]*side>0 and not legal(i).is_empty():return true
	return false

func choose(i):
	if result!=0 or turn<0 or not queue.is_empty():return
	if board[i]>0:
		if selected==i:
			selected=-1
			choices.clear()
			return
		selected=i
		choices=legal(i)
		if choices.is_empty():note="这枚棋子现在不能动。"
		else:note="红方    /    "+label(board[i])+"    ·    可选 %d 个落点"%choices.size()
		return
	if i in choices:
		commit(Vector2i(selected,i))
		if result==0:think(false)
	else:note="红方被将，先解将。" if check else "不能落在这里。换一枚棋试试。"

func commit(m):
	var taken=test_move(m.x,m.y)
	history.append([m,taken,calm,last,hash(board)])
	last=m
	selected=-1
	choices.clear()
	hint=Vector2i(-1,-1)
	calm=0 if taken!=0 else calm+1
	turn=-turn
	check=checked(turn)
	if not can_move(turn):result=-turn
	elif calm>=120:result=2
	else:
		var repeat=0
		for row in history:
			if row[4]==history.back()[4]:repeat+=1
		if repeat>=3:result=2
	note="轮到你了。" if turn==1 else "对方在想下一步。"
	if check:note="将军！    "+note
	if result!=0:note="你赢了这局。" if result==1 else ("双方握手言和。" if result==2 else "这盘对方胜。")

func undo():
	queue.clear()
	selected=-1
	choices.clear()
	result=0
	hint=Vector2i(-1,-1)
	if history.is_empty():return
	for j in (2 if turn==1 else 1):
		if history.is_empty():break
		var row=history.pop_back()
		rewind(row[0].x,row[0].y,row[1])
		calm=row[2]
		last=row[3]
		turn=-turn
	check=checked(turn)
	note="回到你上一次落子前。"

func think(tip):
	if result!=0 or not queue.is_empty():return
	review=tip
	queue=all(turn)
	analysis_step=0
	best=-INF
	best_move=Vector2i(-1,-1)
	note="看看哪一步更稳。" if tip else "对方在想下一步。"

func benefit(i,j,side):
	var gain=float(VALUE[absi(board[j])])
	var from=point(i)
	var to=point(j)
	if absi(board[i])==7:
		if not across(from,side) and across(to,side):gain+=64.
		gain+=side*(from.y-to.y)*11.5
	if absi(board[i]) in [4,5,6,7]:
		gain+=(absf(from.x-4.)-absf(to.x-4.))*5.3
		gain+=side*(from.y-to.y)*1.87
	return gain

func evaluate(m):
	var score=benefit(m.x,m.y,turn)
	var taken=test_move(m.x,m.y)
	var threat=checked(-turn)
	if threat:score+=42.
	var rival=0.
	var reply=false
	for i in 90:
		if board[i]*turn>=0:continue
		for j in pseudo(i):
			if board[j]==0 and reply:continue
			var n=benefit(i,j,-turn)
			var v=test_move(i,j)
			if not checked(-turn):
				reply=true
				if checked(turn):n+=24.
				rival=maxf(rival,n)
			rewind(i,j,v)
	rewind(m.x,m.y,taken)
	if not reply:return 1.e5
	if history.size()>1 and m==Vector2i(history[-2][0].y,history[-2][0].x):score-=45.
	return score-rival*.91+sin(m.x*11.1+m.y*1.88+history.size())*2.3

func run():
	if queue.is_empty():return false
	# Yield after a small slice even on very large capture trees.
	var limit=Time.get_ticks_usec()+2100
	while analysis_step<queue.size():
		var m=queue[analysis_step]
		var value=evaluate(m)
		if value>best:
			best=value
			best_move=m
		analysis_step+=1
		if Time.get_ticks_usec()>limit:return false
	queue.clear()
	if review:
		selected=best_move.x
		choices=legal(selected)
		hint=best_move
		note="蓝圈是建议的落点，也可以自己走。"
		return false
	commit(best_move)
	return true
