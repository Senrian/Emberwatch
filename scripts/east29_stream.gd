extends RefCounted
# Keep a sparse index of the loads that can be initiated from each
# 192 m square. Loads are ordered by distance to their footprint, not
# the centre of a town, so a player at a river bend sees the bank first.
const CELL=192.
const SHIFT=34.*34.
var pages={}
var backlog=[]
var current=Vector2.INF
var cursor=0
var frame=-1
var accepted=0
var drained=0
var last_usec=0
var peak_usec=0
var completed=0
var deferred=0

func add(contents,minimum:Vector2,maximum:Vector2,reach:float):
	var key={"row":contents,"min":minimum,"max":maximum,"reach":reach*reach,"queued":.0,"done":false,"id":accepted}
	accepted+=1
	var p=Vector2i(((minimum-Vector2.ONE*reach)/CELL).floor())
	var q=Vector2i(((maximum+Vector2.ONE*reach)/CELL).floor())
	for i in range(p.x,q.x+1):
		for j in range(p.y,q.y+1):
			var at=Vector2i(i,j)
			if not pages.has(at):pages[at]=[]
			pages[at].append(key)
	return key

func closer(a,b):
	if a.queued==b.queued:return a.id<b.id
	return a.queued<b.queued

func focus(p:Vector2,force=false)->bool:
	if not force and current.distance_squared_to(p)<SHIFT:return false
	current=p
	backlog.clear()
	cursor=0
	var page=Vector2i((p/CELL).floor())
	for job in pages.get(page,[]):
		if job.done:continue
		var d=p.distance_squared_to(p.clamp(job.min,job.max))
		if d>job.reach:continue
		job.queued=d
		backlog.append(job)
	backlog.sort_custom(closer)
	return true

func step(callback:Callable,budget:int,force_radius:float=-1.,ready:Callable=Callable()):
	# Physics catch-up may take several steps before a single display
	# frame. Do not spend the streaming budget more than once per frame.
	if cursor>=backlog.size():return
	var immediate=force_radius>=.0
	var now=Engine.get_process_frames()
	if not immediate and frame==now:return
	frame=now
	var begin=Time.get_ticks_usec()
	var count=0
	var polled=0
	var tail=backlog.size()
	while cursor<tail:
		var job=backlog[cursor]
		if immediate and job.queued>force_radius*force_radius:break
		if polled and not immediate and (Time.get_ticks_usec()-begin>=budget or count>=14 or polled>=28):break
		cursor+=1
		if job.done:continue
		polled+=1
		# A queued facade can still be on disk. Put it behind any ready
		# neighbors without polling it twice or growing the queue forever.
		# A fresh arrival may force only the inner radius before control.
		if not immediate and ready.is_valid() and not ready.call(job.row):
			backlog.append(job)
			deferred+=1
			continue
		callback.call(job.row)
		job.done=true
		count+=1
		completed+=1
	if cursor>=64 and cursor*2>=backlog.size():
		backlog=backlog.slice(cursor)
		cursor=0
	drained=count
	last_usec=Time.get_ticks_usec()-begin
	if not immediate:peak_usec=maxi(peak_usec,last_usec)

func clear():
	backlog.clear()
	cursor=0
	current=Vector2.INF
