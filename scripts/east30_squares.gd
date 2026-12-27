extends RefCounted
# Tables, traders and pedestrians all use the same public square. These
# offsets allow for approaching from the front, staying outside the bus lane.
const Sites=preload("res://scripts/east29_sites.gd")
const Piazza=preload("res://scripts/east30_piazza.gd")
const KINDS=["fresh_catch","vine_stand","bakers"]
const SPEC=[
	[[2,-19.,-11.,"关外炉饼"],[3,-20.,-18.]],
	[[0,31.,19.,"白帆湖鲜"],[2,24.,22.,"码头餐包"],[3,15.,19.],[3,18.,24.]],
	[[2,43.,-19.,"牧场厨房"],[3,35.,-17.]],
	[[2,-36.,-19.,"石桥烘焙"],[3,-29.,-16.]],
	[[2,-48.,-19.,"登山茶点"],[3,-41.,-19.]],
	[[2,-22.,16.,"礼拜日面包"],[1,-22.,9.,"峡谷鲜果"],[3,-26.,0.],[3,-21.,-5.]],
	[[1,36.,16.,"葡园小车"],[3,29.,15.]],
	[[2,-11.,16.,"林工点心"],[3,-4.,16.]],
	[[0,27.,-19.,"归帆水产"],[2,32.,-25.,"钟声面包"],[1,32.,-31.,"朝市鲜果"],[3,23.,-26.],[3,19.,-21.],[3,26.,-34.]],
	[[0,-22.,-24.,"风干小鱼"],[2,-23.,-31.,"白屋面包"],[3,-28.,-16.],[3,-29.,-23.]],
	[[1,-31.,17.,"双海葡萄"],[2,-25.,21.,"橄榄面包"],[3,-18.,22.],[3,-11.,17.],[3,-18.,17.]],
	[[2,31.,-20.,"柳渠面包"],[1,25.,-22.,"绿洲果酱"],[3,15.,-19.],[3,20.,-20.]],
	[[0,30.,16.,"晴港船鲜"],[1,23.,19.,"暖流葡萄"],[2,17.,24.,"日出烘焙"],[3,16.,16.],[3,23.,27.]]
]
const VERTICAL=[233,238,242,245]
var e
var w
var g
var art
var stalls=[]
var chairs=[]
var routes={}
var blocked=[]
var rng=RandomNumberGenerator.new()
var people=0

func _init(region):
	e=region
	w=e.w
	g=e.g
	art=Piazza.new(e.villages.root)
	for i in SPEC.size():
		var site=233+i
		var origin=w.xy(e.villages.anchor[site])
		rng.seed=48051+i*1147
		var no=0
		for plan in SPEC[i]:
			var q=Vector2(plan[1],plan[2])
			var table=plan[0]==3
			var point=choose(origin+q,site,table)
			if not point.is_finite():
				blocked.append([site,q])
				continue
			var vec=(point-origin)
			var bearing=signf(-vec.x)*PI*.5 if site in VERTICAL else (.0 if vec.y<0 else PI)
			var yaw=bearing+rng.randf_range(-.133,.133)
			var p=Vector3(point.x,w.height(point.x,point.y),point.y)
			var r=2.044 if table else 2.543
			var rect=Rect2(point-Vector2.ONE*r,Vector2.ONE*(r*2.))
			e.lane.keep(rect)
			e.county.corners.append(rect)
			var tr=Transform3D(Basis(Vector3.UP,yaw),p)
			pave(site,point-origin,r+1.01)
			if table:
				art.table(p,yaw)
				for seat in art.seats():
					var frame=tr*Transform3D(Basis(Vector3.UP,seat[1]),seat[0]-Vector3.UP*.51)
					e.city.benches.append([frame,site])
					chairs.append([frame,site])
			else:
				art.place(p,yaw,plan[0])
				var station={"town":site,"title":plan[3],"kind":KINDS[plan[0]],"center":p,"area":rect,"tr":tr,"front":tr.basis.z,
					"counter":tr*Vector3(.0,1.09,.683),"visitor":tr*Vector3(.0,.055,1.66),"npc":tr*Vector3(.0,.024,-.56),
					"booth":plan[0],"number":no}
				e.props.stores.append(station)
				stalls.append(station)
				no+=1
		paths(site,origin)
	print("SQUARES ",stalls.size()," stalls, ",chairs.size()," seats, ",people," walks; omitted ",blocked)

func choose(p,site,table):
	var radius=2.16 if table else 2.69
	for i in 220:
		var a=i*2.39996
		var q=p+Vector2(cos(a),sin(a))*sqrt(float(i))*1.057
		if q.distance_to(Sites.pos(site))<radius+3.65:continue
		if w.land.trail(q.x,q.y)<radius+7.77:continue
		var test=Rect2(q-Vector2.ONE*radius,Vector2.ONE*(2.*radius))
		if not e.lane.open(test):continue
		var valid=true
		var y=w.height(q.x,q.y)
		for corner in [test.position,test.end,test.position+Vector2(test.size.x,0.),test.position+Vector2(.0,test.size.y)]:
			if absf(w.height(corner.x,corner.y)-y)>.055:valid=false
		if valid:return q
	return Vector2.INF

func pave(site,q,r):
	# The kiosk occupies the flat paved apron assigned by the settlement.
	# Do not repaint the height or road masks while the player is there.
	var square=Rect2i(Vector2i((q+Vector2(256,256)-Vector2.ONE*r).round()),Vector2i.ONE*roundi(r*2.))
	var plate=e.villages.isle.layers[site-241] if site>=241 else e.villages.layers[site-233]
	plate.fill_rect(square,Color.RED)
	e.villages.cartography[site].append([square,Color.RED])

func clear(p):
	return e.lane.open(Rect2(p-Vector2(.47,.47),Vector2(.94,.94))) and w.land.trail(p.x,p.y)>=6.48

func paths(site,c):
	# People use both verges, with gaps at the tables, gates and farm plots.
	var main=Vector2.DOWN if site in VERTICAL else Vector2.RIGHT
	var cross=Vector2(main.y,main.x)
	var list=[]
	for x in [-1.,1.]:
		for rail in [9.36,14.91,21.94]:
			var start=Vector2.INF
			var last
			var last_h=.0
			for j in range(-45,46):
				var spot=c+cross*x*rail+main*j*1.47
				var y=w.height(spot.x,spot.y)
				var valid=clear(spot)
				if valid and start.is_finite():
					valid=absf(y-last_h)<.205 and clear(last.lerp(spot,.5))
				if valid and not start.is_finite():start=spot
				if valid:
					last=spot
					last_h=y
				if not start.is_finite():continue
				if not valid or last.distance_to(start)>rng.randf_range(18.,33.) or j==45:
					if start.distance_to(last)>8.88:
						var a=Vector3(start.x,w.height(start.x,start.y)+.018,start.y)
						var b=Vector3(last.x,last_h+.018,last.y)
						list.append([a,b])
						e.county.corners.append(Rect2(start,last-start).abs().grow(.48))
						people+=1
					start=Vector2.INF
	routes[site]=list

func populate(life):
	for town in routes:
		var index=0
		for path in routes[town]:
			life.mark(path[0],.0,"lane",town,path[1])
			var actor=life.grid[life.key(path[0])][-1]
			actor["social"]=index%4
			actor["name"]=given(town,index)
			index+=1

func given(town,index):
	if town<241:return ["安娜","克劳斯","阿黛尔","约翰","马蒂亚","露西","维拉","雷奥","弗兰茨","妮可","约瑟","索菲","莫妮卡","费利克斯","约翰娜","卡尔","丽莎"][posmod(index*5+town,17)]
	return ["伊内丝","努诺","米格尔","特蕾莎","若昂","萨拉","马丁","贝拉","帕洛玛","罗莎","路易斯","伊娃","科斯塔","玛丽娅","恩里克","卢西亚","阿尔瓦"][posmod(index*5+town,17)]
