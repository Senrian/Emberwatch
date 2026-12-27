extends SceneTree
var total=0
var fail=0

func ok(v,name):
	total+=1
	if not v:
		print("FAIL ",name)
		fail+=1

func count(q,side,depth):
	if depth<=0:return 1
	var sum=0
	var moves=q.all(side)
	if depth==1:return moves.size()
	for m in moves:
		var taken=q.test_move(m.x,m.y)
		sum+=count(q,-side,depth-1)
		q.rewind(m.x,m.y,taken)
	return sum

func _initialize():
	var q=preload("res://scripts/east29_xiangqi.gd").new()
	for j in 3:
		var n=count(q,1,j+1)
		print("Xiangqi moves at depth ",j+1,"  ",n)
		ok(n==[44,1920,79666][j],"opening move count")
	q.board.fill(0)
	q.board[85]=1
	q.board[4]=-1
	ok(q.checked(1) and q.checked(-1),"flying generals")
	q.board[40]=5
	ok(not q.checked(1) and 41 not in q.legal(40) and 31 in q.legal(40),"shield king")
	q.board[40]=-6
	ok(not q.checked(1),"unscreened cannon")
	q.board[58]=7
	ok(q.checked(1),"screened cannon")
	q.board[40]=-1
	q.board[4]=0
	q.board[58]=0
	q.board[66]=-4
	q.board[49]=2
	ok(q.checked(1),"checking horse")
	q.board[75]=7
	ok(not q.checked(1),"horse pinned")
	q.reset()
	var initial=q.board.duplicate()
	q.choose(64)
	q.choose(67)
	ok(q.turn<0 and not q.queue.is_empty(),"central cannon")
	while not q.queue.is_empty():q.run()
	ok(q.turn>0 and q.history.size()==2,"legal reply")
	q.undo()
	ok(q.board==initial and q.history.is_empty(),"restore turn")
	for i in 32:
		if q.result!=0:break
		var side=q.turn
		q.think(false)
		while not q.queue.is_empty():q.run()
		ok(not q.checked(side),"AI self check")
		ok(side==-q.turn,"side alternates")
	var b=preload("res://scripts/east29_weiqi.gd").new()
	for i in [1,9]:b.board[i]=-1
	ok(b.attempt(0,1)==-INF,"suicide")
	b.board[0]=1
	b.board[1]=0
	ok(b.attempt(1,-1,true)==1. and b.board[0]==0,"capture")
	b.reset()
	for i in [1,9,19]:b.board[i]=1
	for i in [10,2,12,20]:b.board[i]=-1
	b.seen[hash(b.board)]=1
	ok(b.attempt(11,1,true)==1.,"single capture into ko")
	ok(b.attempt(10,-1)==-INF,"ko capture forbidden")
	b.reset()
	var opener=b.board.duplicate()
	ok(b.play(40),"opening black")
	while b.waiting:b.run()
	ok(b.history.size()==2 and b.turn==1,"white response")
	b.undo()
	ok(b.board==opener and b.captures==[0,0] and b.history.is_empty(),"rewind board")
	b.play(-1)
	b.waiting=false
	b.play(-1)
	ok(b.result==-1 and b.counts==[0.,5.5],"pass and count")
	b.reset()
	for i in 210:
		if b.result!=0:break
		var old=b.turn
		b.think(false)
		while b.waiting and old==b.turn:b.run()
		ok(old==-b.turn,"weiqi turns")
	ok(b.result!=0,"weiqi conclusion")
	print("BOARD_TESTS_COMPLETE ",total," failures ",fail)
	quit(1 if fail else 0)
