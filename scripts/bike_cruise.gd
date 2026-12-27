extends RefCounted
# Pursue a point ahead along the selected road. The bike still uses its
# actual tyre contact, surface grip, steering stops and collision queries.
var b
var world
var route=-1
var index=-1
var direction=1
var gap=0.
var rest=0.
var speed=0.
var turn=0.
var label=""
var limited=false
var routes
var planned=PackedVector2Array()
var destination=-1
var to_go=.0

func caption():
	if destination<0:return label
	return label+("   %.1f km"%(to_go*.001) if to_go>=1000 else "   %d m"%ceili(to_go))

func path():return planned if destination>=0 else routes.lines[route]
func looping():return destination<0 and routes.line_closed[route]

func _init(vehicle):
	b=vehicle
	world=b.w

func stop(reason=""):
	if route<0:return
	route=-1
	destination=-1
	planned=PackedVector2Array()
	b.look=.0
	if not reason.is_empty():b.g.notice(reason,1.9)

func start():
	if route>=0:
		stop("巡航关闭")
		return
	routes=world.sunroad
	var pos=world.xy(b.pos)
	var forward=world.xy(Vector3.FORWARD.rotated(Vector3.UP,b.yaw))
	var goal=world.east.atlas.world.target_id()
	if routes.Stops.valid(goal) and pos.distance_to(routes.Stops.point(goal-301))>10.:
		var line=routes.navigation.plan(pos,goal)
		if line.size()>=2:
			var start=line[0]
			var v=pos.direction_to(line[1])
			if pos.distance_to(start)>11.:
				b.g.notice("回到日原土路上，再按 H 沿标记骑行",2.4)
				return
			var delta=absf(forward.angle_to(v))
			if delta>1.32 and absf(b.speed)>2.1:
				b.g.notice("目标在身后，先停车调头，再按 H",2.4)
				return
			if absf(b.speed)<2.1:b.yaw=atan2(-v.x,-v.y)
			index=0
			route=routes.lines.size()
			planned=line
			direction=1
			to_go=routes.navigation.length
			destination=goal
			label="导航至"+routes.Stops.LIST[goal-301][0]
			limited=false
			b.look=.0
			b.glance=.0
			b.g.notice(label+"   /   %.2f 公里    路口自动转弯，到站刹停"%(.001*to_go),3.6)
			return
	var choice=INF
	var center=Vector2i((pos/routes.GRID).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for candidate in routes.chunks.get(center+Vector2i(x,y),[]):
				var pts=routes.lines[candidate.x]
				var a=pts[candidate.y]
				var c=pts[candidate.y+1]
				var nearest=Geometry2D.get_closest_point_to_segment(pos,a,c)
				var distance=nearest.distance_to(pos)
				var dot=forward.dot(a.direction_to(c))
				if distance>8.9 or absf(dot)<.42:continue
				var score=distance+9.2*(1.-absf(dot))
				if not routes.line_closed[candidate.x]:
					var at_end=pts[pts.size()-1] if dot>0. else pts[0]
					score+=12.*(1.-smoothstep(.0,7.5,pos.distance_to(at_end)))
				if score>=choice:continue
				choice=score
				route=candidate.x
				index=candidate.y
				direction=1 if dot>=0. else -1
	if route<0:
		b.g.notice("把车停在日原土路、跨海桥或郊外公路，车头对准行进方向。",2.8)
		return
	label="环岛外线" if route==0 else ("南窑海桥" if route==7 else ("日原山道" if route<7 else routes.names[route]))
	b.look=.0
	b.glance=.0
	limited=false
	b.g.notice("沿路巡航   /   鼠标看风景    Shift 加速    A、D、S 或空格接管",3.4)

func ahead(dist):
	var pts=path()
	var closed=looping()
	var n=pts.size()-1
	var j=index
	var q=Geometry2D.get_closest_point_to_segment(world.xy(b.pos),pts[j],pts[j+1])
	for step in 58:
		var target=pts[j+1] if direction==1 else pts[j]
		var size=target.distance_to(q)
		if size>=dist and size>.01:return q.lerp(target,dist/size)
		dist-=size
		q=target
		j+=direction
		if closed:j=posmod(j,n)
		elif j<0 or j>=n:
			rest=minf(rest,world.xy(b.pos).distance_to(q))
			break
	return q

func guide(_dt,boost):
	if route<0:return
	var pos=world.xy(b.pos)
	var pts=path()
	var nearest=INF
	var best=index
	for offset in range(-3,4):
		var j=index+offset
		if looping():j=posmod(j,pts.size()-1)
		if j<0 or j>=pts.size()-1:continue
		var d=pos.distance_squared_to(Geometry2D.get_closest_point_to_segment(pos,pts[j],pts[j+1]))
		if d<nearest:
			best=j
			nearest=d
	if destination>=0:
		if best>index:
			for k in range(index,best):to_go=maxf(.0,to_go-pts[k].distance_to(pts[k+1]))
		if to_go<90.:to_go=pos.distance_to(pts[pts.size()-1])
	index=best
	gap=sqrt(nearest)
	if gap>10.4:
		stop("车辆偏离土路，已退出巡航")
		return
	rest=INF
	var goal=ahead(6.4+absf(b.speed)*.41)
	var far=ahead(22.+absf(b.speed)*.89)
	var vector=pos.direction_to(goal)
	var curve=absf(vector.angle_to(goal.direction_to(far)))
	turn=angle_difference(b.yaw,atan2(-vector.x,-vector.y))
	speed=43. if boost else 23.6
	var limit=clampf(45.-curve*53.-absf(turn)*24.,10.,44.)
	limited=limit<speed-1.
	speed=minf(speed,limit)
	if rest<44.:
		speed=minf(speed,sqrt(maxf(.0,2.*15.*(rest-2.6))))
		if rest<3.1 and absf(b.speed)<1.:
			b.speed=0.
			if destination>=0:
				var atlas=world.east.atlas.world
				if atlas.target_id()==destination:atlas.clear_pin()
				b.g.sound("ping",-10.,1.05)
				stop("到达"+routes.Stops.LIST[destination-301][0]+"    /    按 E 下车")
			else:stop("到达这段路的尽头    /    车头转向下一条路，再按 H")
