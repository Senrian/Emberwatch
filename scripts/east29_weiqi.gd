extends RefCounted
# Nine-line area game, 5.5 white compensation. Play out any dead groups
# before both players pass. Positions may not be repeated by placing a stone.
const STEPS=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]
var board=PackedInt32Array()
var adjacent=[]
var seen={}
var turn=1
var captures=[0,0]
var result=0
var history=[]
var passes=0
var hint=-1
var last=-1
var note=""
var counts=[0.,5.5]
var inspecting=false
var cursor=-1
var best=-1
var best_weight=.0
var waiting=false

func _init():
	for j in 81:
		var list=[]
		var origin=Vector2i(j%9,j/9)
		for dir in STEPS:
			var p=origin+dir
			if p.x>=0 and p.x<9 and p.y>=0 and p.y<9:list.append(p.x+9*p.y)
		adjacent.append(list)
	reset()

func reset():
	board.resize(81)
	board.fill(0)
	captures=[0,0]
	history.clear()
	seen.clear()
	seen[hash(board)]=1
	turn=1
	last=-1
	hint=-1
	result=0
	passes=0
	waiting=false
	note="执黑先行。点击交叉点落子，围住对方即可提子。"

func group(i):
	var color=board[i]
	var stones=[i]
	var air=[]
	var j=0
	while j<stones.size():
		var k=stones[j]
		for friend in adjacent[k]:
			if board[friend]==0:
				if friend not in air:air.append(friend)
			elif board[friend]==color:
				if friend not in stones:stones.append(friend)
		j+=1
	return [stones,air]

func attempt(i,side,real=false):
	if board[i]!=0:return -INF
	var before=board.duplicate()
	var own=0
	var enemy=0
	var rescue=0.
	var danger=0.
	var kill=0
	var visited=[]
	for j in adjacent[i]:
		if board[j]==side:
			own+=1
			if j not in visited:
				var friendly=group(j)
				visited.append_array(friendly[0])
				if friendly[1].size()==1:rescue+=friendly[0].size()*9.
		elif board[j]==-side:enemy+=1
	board[i]=side
	for j in adjacent[i]:
		if board[j]!=-side or j in visited:continue
		var other=group(j)
		visited.append_array(other[0])
		if other[1].is_empty():
			kill+=other[0].size()
			for gone in other[0]:board[gone]=0
		elif other[1].size()==1:danger+=minf(6.,other[0].size()*1.35)
	var coalition=group(i)
	var breath=coalition[1].size()
	if breath==0 or seen.has(hash(board)):
		board=before
		return -INF
	if real:
		history.append([before,captures.duplicate(),last,passes])
		last=i
		captures[0 if side>0 else 1]+=kill
		seen[hash(board)]=history.size()
		passes=0
		return float(kill)
	board=before
	var x=i%9
	var y=i/9
	var edge=mini(mini(x,8-x),mini(y,8-y))
	var attraction=(.36 if own>0 else .0)+(.77 if enemy>0 else .0)
	if history.size()<9 and x in [2,6] and y in [2,6]:attraction+=2.
	if edge==0:attraction-=1.35
	if edge==2:attraction+=.81
	if own==adjacent[i].size():return -80.
	if breath==1 and kill==0:return -70.-coalition[0].size()
	return attraction+sin(float(i*5+history.size())*1.42)*.56+kill*14.+rescue+danger+minf(6.,breath)*.396

func play(i):
	if result!=0 or waiting:return false
	hint=-1
	if i<0:
		history.append([board.duplicate(),captures.duplicate(),last,passes])
		passes+=1
		last=-1
		note="黑方停一手。" if turn==1 else "白方停一手。"
	else:
		var taken=attempt(i,turn,true)
		if taken<.0:
			note="此处已有棋子。" if board[i]!=0 else "禁入点或重复局面，请另选一处。"
			return false
		note=("黑" if turn>0 else "白")+"方提 %d 子。"%roundi(taken) if taken>0 else ("对方在思考。" if turn>0 else "轮到黑方落子。")
	turn=-turn
	if passes>=2 or history.size()>=208:
		counts=score()
		result=1 if counts[0]>counts[1] else -1
		note=("黑胜" if result>0 else "白胜")+"    黑 %.0f   ·   白 %.1f"%counts
	elif turn<0:think(false)
	return true

func choose(i):
	if turn==1:play(i)

func score():
	var points=[0.,5.5]
	var checked={}
	for i in 81:
		if board[i]!=0:
			points[0 if board[i]>0 else 1]+=1.
			continue
		if checked.has(i):continue
		var empty=[i]
		var contact={}
		checked[i]=true
		var j=0
		while j<empty.size():
			for n in adjacent[empty[j]]:
				if board[n]!=0:contact[board[n]]=true
				elif not checked.has(n):
					checked[n]=true
					empty.append(n)
			j+=1
		if contact.size()==1:points[0 if contact.has(1) else 1]+=empty.size()
	return points

func undo():
	waiting=false
	hint=-1
	result=0
	for j in (2 if turn>0 else 1):
		if history.is_empty():break
		if last>=0:seen.erase(hash(board))
		var row=history.pop_back()
		board=row[0]
		captures=row[1]
		last=row[2]
		passes=row[3]
		turn=-turn
	note="回到你上一次落子前。"

func think(tip):
	if waiting or result!=0:return
	cursor=0
	inspecting=tip
	waiting=true
	best=-1
	best_weight=-INF
	note="正在看棋形。" if tip else "白方在考虑落点。"

func run():
	if not waiting:return false
	var end=Time.get_ticks_usec()+1630
	while cursor<81:
		var weight=attempt(cursor,turn)
		if weight>best_weight:
			best_weight=weight
			best=cursor
		cursor+=1
		if Time.get_ticks_usec()>end:return false
	waiting=false
	if inspecting:
		hint=best
		note="蓝圈是建议落点。" if hint>=0 and best_weight>=0. else "可以考虑停一手。"
		return false
	var finish=best_weight<.0 or (passes>=1 and history.size()>=40 and best_weight<4.5)
	return play(-1 if finish else best)
