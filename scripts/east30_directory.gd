extends RefCounted
# Map labels resolve to the visitor side of the same counter, workshop
# or doorway used by the player controller. Only the atlas queries this grid.
const Plan=preload("res://scripts/east29_plan.gd")
const Street=preload("res://scripts/east29_streets.gd")
const Pi=preload("res://scripts/east30_piers.gd")
const GROUP=["附近全部","补给饮食","游玩手艺","住处医疗","交通出行","隐藏细节"]
const COLORS=[Color("ffc267"),Color("f6d492"),Color("82ddd0"),Color("f2aca1"),Color("90ccff")]
const DARK=Color("122730")
const RAIL=Color("11252eeb")
const CREAM=Color("f5efd9")
const PEARL=Color("eee5d1")
const ZONE=Rect2(6318,846,1380,1188)
const STRIDE=192.
const HOMES=["home","inn","chalet","hut"]
const SYMBOLS={"fresh_catch":"鱼","vine_stand":"果","bakers":"麦","clinic":"+","mart":"食","noodle":"面","garage":"修","market":"市","post":"驿","arcade":"茶","cheese":"酪","moinho":"磨","tasca":"餐","bodega":"酿","pergola":"餐"}
const LANE={"xiangqi":"棋","weiqi":"棋","tea":"茶","grill":"烤","produce":"果","locker":"件","freezer":"冰","drying":"晾","fish":"渔","sorting":"鱼","beach":"海","tractor":"田","logger":"木","booth":"旅","forklift":"货","bike":"骑","repair":"修","recycling":"收"}
const SIGNS={"porcelain":"瓷","kiln":"窑","onsen":"汤","observatory":"星","radio":"讯"}
const TIPS={"porcelain":"临摹青花","kiln":"柴烧制瓷","onsen":"泡汤小憩","observatory":"夜观星空","radio":"船载电台"}
const WORKS={"bells":"钟","ascend":"塔","mill":"磨","press":"酿","hay":"草","stew":"汤","fire":"火","sample":"酪"}
const TOUR={"twins":["楼","观景电梯"],"arena":["球","篮球场"],"culture":["艺","展厅与钢琴"]}
const TINT={"clinic":Color("e89588"),"market":Color("e9b879"),"home":Color("74bcaa"),"office":Color("bdd0d4"),"highrise":Color("dae4da"),"porcelain":Color("9bd1f8"),"onsen":Color("c9a4a3"),"twins":Color("a8cbd7"),"arena":Color("c8b397"),"kiln":Color("d7865e")}
var m
var w
var e
var cells={}
var names={}
var static_points=[]
var plots={}
var paths=[]
var signs=[]
var visible_rows=[]
var outlines=[]
var lit=[]
var hint={}
var selected=0
var total=0
var done=false

func _init(overview):
	m=overview
	w=m.w
	e=m.a.east

func cell(p):
	return Vector2i(floori(p.x/STRIDE),floori(p.y/STRIDE))

func add(position,category,icon,title,why,level):
	var p=w.xy(position)
	var row={"p":p,"category":category,"icon":icon,"title":title,"why":why,"level":level,"id":total}
	var key=cell(p)
	if not cells.has(key):cells[key]=[]
	cells[key].append(row)
	total+=1
	if not names.has(p):names[p]=title
	if level<8.:static_points.append(row)

func init_points():
	if done or not e.visits or not e.walks:return
	done=true
	landuse()
	for i in 3:
		var docks=e.passage.docks
		var dest="渡船前往"+Pi.NAMES[1-i] if i<2 else "观海长椅"
		add(docks.terminals[i] if i<2 else docks.quay[i],4,"船" if i<2 else "堤",Pi.NAMES[i]+("渡口" if i<2 else "长堤"),dest,3.4)
	for trail in w.land.ibera.trails.values():
		var p=PackedVector2Array()
		for item in trail:p.append(Vector2(item[0],item[2]))
		paths.append(p)
	add(w.land.ibera.LOOKOUT,2,"峰","葡萄岭峰台","沿木阶登顶",5.2)
	add(w.land.ibera.ENTRANCE,2,"洞","西崖潮洞","沿海岸步道下行",5.2)
	for item in e.visits.modes.lantern.points:
		add(item.at,2,["记","箱","灯"][item.part],item.title,"西崖守望",9.5)
	for id in w.hamlets.sites:
		var place=w.hamlets.sites[id]
		add(place.stand,2,"作",place.info[0],place.info[2],8.2)
	for item in e.visits.items.values():
		add(item.at,2,SIGNS.get(item.kind,"游"),item.title,TIPS.get(item.kind,"现场体验"),7.1)
	for item in e.visits.modes.rural.stalls:
		if WORKS.has(item.kind):
			add(item.visitor,2,WORKS[item.kind],item.title,item.label,9.)
	for lot in e.props.lots:
		footprint(lot)
		if lot.kind in TOUR:add(lot.entry,2,TOUR[lot.kind][0],lot.title,TOUR[lot.kind][1],10.)
		if lot.kind in HOMES and lot.spec.has("bed"):
			add(lot.entry,3,"宿",lot.title,"炉灶与床铺",9.3)
	for lot in e.props.stores:
		var kind=lot.kind
		var group=3 if kind=="clinic" else (4 if kind=="garage" else 1)
		var note="车辆养护" if kind=="garage" else ("医疗补给" if kind=="clinic" else "进店选购")
		if kind in ["fresh_catch","vine_stand","bakers"]:note="早市选购与称重"
		add(lot.visitor,group,SYMBOLS.get(kind,"店"),lot.title,note,10. if kind in ["clinic","market","post","garage","fresh_catch","vine_stand","bakers"] else 15.)
	var bikes={}
	for item in e.lane.items:
		if not LANE.has(item.kind):continue
		if item.kind=="bike":
			if bikes.has(item.town):continue
			bikes[item.town]=true
		var group=4 if item.kind in ["bike","repair"] else (1 if item.kind in ["freezer","tea","grill","produce"] else 2)
		var title=item.get("title","")
		if title=="":title=e.lane.BUSINESS[item.kind]
		add(item.visitor,group,LANE[item.kind],title,e.lane.BUSINESS[item.kind],19.)
	for p in m.a.Stops.POINTS:add(Vector3(p.x,0.,p.y),4,"站","澄湾环线","1 路市区公交车站",11.)
	for line in m.a.services:
		for stop in line.stops:
			if stop.reverse:continue
			add(Vector3(stop.p.x,0.,stop.p.y),4,"站",str(101+m.a.services.find(line))+" 路 · "+stop.name,line.title,11.)

const CITY_RECT=Rect2(6329.,857.,1358.,1166.)
const GRID=Vector2(6240.,800.)
var backdrops=[]
var bushes={}

func parcel(rect,col):
	var r=Rect2i(Vector2i(Vector2(rect.position)*.5),Vector2i((Vector2(rect.size)*.5).ceil()))
	return [r,col]

func landuse():
	# The ground painter records each shape once on the CPU. Keep a
	# half-scale raster for the close map, with zero GPU readbacks.
	var base=Image.create_empty(768,640,false,Image.FORMAT_RGB8)
	base.fill(Color("527969"))
	for item in e.props.survey:
		var shape=parcel(item[0],item[1])
		var tint=Color("768982")
		if shape[1]==Color.GREEN:tint=Color("acac8c")
		elif shape[1]==Color.BLUE:tint=Color("93745f")
		elif shape[1]==Color.BLACK:tint=Color("5f8162")
		base.fill_rect(shape[0],tint)
	for key in e.city.district:
		var area=e.city.district[key]
		var p=Plan.grid(key.x,key.y)+Plan.PITCH*.5
		if area=="P":
			for n in [-1.,1.]:
				if n<0 and posmod(key.x+key.y*12,2)==0:continue
				var dims=Vector2(21.,14. if n<0 else 22.)
				var q=p+Vector2(-20.,-15.8 if n<0 else 11.6)
				base.fill_rect(Rect2i(Vector2i((q-GRID-dims*.5)*.5),Vector2i(dims*.5)),Color("437780"))
	for t in e.city.trees:
		var p=w.xy(t[0])
		var key=cell(p)
		if not bushes.has(key):bushes[key]=[]
		bushes[key].append([p,t[1],t[2]])
	base.generate_mipmaps()
	backdrops.append([CITY_RECT,ImageTexture.create_from_image(base),GRID])
	for id in e.villages.cartography:
		base=Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
		base.fill(Color(.0,.0,.0,.0))
		for item in e.villages.cartography[id]:
			var shape=parcel(item[0],item[1])
			var tint=Color("bfba98eb")
			if shape[1]==Color.GREEN:tint=Color("d2b887ed")
			if shape[1]==Color.BLUE:tint=Color("82a472d9")
			base.fill_rect(shape[0],tint)
		base.generate_mipmaps()
		var origin=w.xy(e.villages.anchor[id])-Vector2.ONE*256.
		backdrops.append([Rect2(origin,Vector2(512,512)),ImageTexture.create_from_image(base),origin])

func ground(u):
	if m.zoom<6.8:return
	var alpha=Color(1.,1.,1.,.68 if m.show_risk else 1.)
	for chart in backdrops:
		if not m.span.intersects(chart[0]):continue
		var view=chart[0].intersection(m.span)
		var r=Rect2(m.proj(view.position),view.size*m.scale)
		u.draw_texture_rect_region(chart[1],r,Rect2((view.position-chart[2])*.5,view.size*.5),alpha)

func foliage(u):
	if m.zoom<10. or not m.span.intersects(CITY_RECT):return
	var start=cell(m.span.position)
	var finish=cell(m.span.end)
	for i in range(start.x,finish.x+1):
		for j in range(start.y,finish.y+1):
			for tree in bushes.get(Vector2i(i,j),[]):
				var p=m.proj(tree[0])
				var radius=clampf(tree[2]*m.scale*(1.46 if tree[1]=="cedar" else 2.16),1.,8.)
				if not m.map.grow(-radius-2.).has_point(p):continue
				u.draw_circle(p+Vector2(.57,1.3),radius,Color("344e4a"))
				u.draw_circle(p,radius,Color("50765c") if tree[1]!="willow" else Color("709569"))
				if radius>3.4:u.draw_circle(p-Vector2.ONE*.22*radius,radius*.58,Color("829d69"))

func footprint(lot):
	var origin=w.xy(lot.center)
	var key=cell(origin)
	if not plots.has(key):plots[key]=[]
	var c=TINT.get(lot.kind,Color("e3c397") if lot.kind in SYMBOLS else Color("afbcad"))
	var p=PackedVector2Array()
	for delta in [Vector2(-1,-1),Vector2(1,-1),Vector2.ONE,Vector2(-1,1)]:
		p.append(w.xy(lot.tr*Vector3(delta.x*lot.size.x*.5,.0,delta.y*lot.size.y*.5)))
	plots[key].append([lot.area,c,p,lot.height,w.xy(lot.entry),lot.inside])

func collect():
	init_points()
	visible_rows.clear()
	outlines.clear()
	signs.clear()
	lit.clear()
	hint={}
	if m.zoom<3.:return
	if m.zoom<8.:
		for row in static_points:
			if (selected==0 or selected==row.category) and m.zoom>=row.level and m.span.has_point(row.p):visible_rows.append(row)
	var start=cell(m.span.position-Vector2(92,92))
	var finish=cell(m.span.end+Vector2(92,92))
	for i in range(start.x,finish.x+1):
		for j in range(start.y,finish.y+1):
			var key=Vector2i(i,j)
			for b in plots.get(key,[]):
				if m.span.intersects(b[0]):outlines.append(b)
			if m.zoom<8. or selected==5:continue
			for row in cells.get(key,[]):
				if m.span.has_point(row.p) and (selected==row.category or (selected==0 and m.zoom>=row.level)):
					visible_rows.append(row)
	if not visible_rows.is_empty():
		visible_rows.sort_custom(func(a,b):return a.level<b.level or (a.level==b.level and a.id<b.id))

func batches(u):
	collect()
	ground(u)
	if m.zoom>=6.8 and m.span.intersects(ZONE):lanes(u)
	foliage(u)
	if m.zoom>=2.4 and m.span.intersects(Rect2(-4100,3460,3700,3070)):
		route(u,e.passage.samples,Color("8bd8eb"),2.38,6.5)
		for i in 3:
			var start=m.proj(w.xy(e.passage.docks.markers[i]))
			var end=m.proj(w.xy(e.passage.docks.quay[i]))
			m.segment(u,start,end,DARK,clampf(4.9*m.scale+3.,3.,22.))
			m.segment(u,start,end,Color("dcc899"),clampf(4.9*m.scale,1.5,18.))
		if m.zoom>=5.:
			for p in paths:route(u,p,Color("f6d79a"),2.1,3.4)
	for b in outlines:roof(u,b)

func route(u,points,tint,width,space):
	var line=PackedVector2Array()
	var prev=m.proj(points[0])
	for i in range(1,points.size()):
		var next=m.proj(points[i])
		if prev.distance_squared_to(next)<16. and i+1<points.size():continue
		if m.map.has_point(prev) and m.map.has_point(next):
			if line.is_empty():line.append(prev)
			line.append(next)
		else:
			if line.size()>1:
				pen(u,line,tint,width,space)
				line.clear()
			if m.map.has_point(prev) or m.map.has_point(next):
				m.segment(u,prev,next,RAIL,width+2.)
				m.segment(u,prev,next,tint,width,space)
		prev=next
	if line.size()>1:pen(u,line,tint,width,space)

func pen(u,points,tint,width,space):
	u.draw_polyline(points,RAIL,width+2.,true)
	var left=space
	var stroke=true
	for i in range(1,points.size()):
		var p=points[i-1]
		var q=points[i]
		var length=p.distance_to(q)
		var along=.0
		while along<length-.0005:
			var step=minf(length-along,left)
			if stroke:u.draw_line(p.lerp(q,along/length),p.lerp(q,(along+step)/length),tint,width,true)
			along+=step
			left-=step
			if left<.0001:
				stroke=not stroke
				left=space

func roof(u,b):
	var rect=b[0]
	var tint=b[1]
	if m.zoom<7.:
		u.draw_rect(Rect2(m.proj(rect.position),rect.size*m.scale).intersection(m.map),tint)
		return
	var points=PackedVector2Array()
	for pt in b[2]:points.append(m.proj(pt))
	if not m.span.encloses(rect):
		var r=m.map
		var clip=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
		var result=Geometry2D.intersect_polygons(points,clip)
		if result.is_empty():return
		points=result[0]
	if points.size()<3 or Geometry2D.triangulate_polygon(points).is_empty():return
	if m.zoom>=12. and m.span.grow(-6.).encloses(rect):
		var shadow=points.duplicate()
		for i in shadow.size():shadow[i]+=Vector2(-.63,.86)*clampf(b[3]*.138*m.scale,1.,5.)
		u.draw_colored_polygon(shadow,Color("07141da3"))
	u.draw_colored_polygon(points,tint)
	points.append(points[0])
	u.draw_polyline(points,Color("233c42ce"),1.15,true)
	if m.zoom>23. and b[5]:
		var p=m.proj(b[4])
		if m.map.grow(-5.).has_point(p):u.draw_circle(p,2.26,CREAM)

func slab(u,p,extent,tint):
	var r=Rect2(p-extent*.5,extent).intersection(m.map)
	if r.has_area():u.draw_rect(r,tint)

func lanes(u):
	var scale=m.scale
	var line=Color("637675")
	var rim=Color("cfccad")
	var centre=Color("edd38ea4")
	for layer in 2:
		for axis in 2:
			for i in range(-6,7):
				var a=m.proj(Plan.grid(i,-6) if axis==0 else Plan.grid(-6,i))
				var b=m.proj(Plan.grid(i,6) if axis==0 else Plan.grid(6,i))
				var half=Plan.half(i)*scale+(2.34*scale if layer==0 else .0)
				if a[axis]+half<m.map.position[axis] or a[axis]-half>m.map.end[axis]:continue
				var size=(b-a).abs()+Vector2.ONE*half*2.
				slab(u,(a+b)*.5,size,rim if layer==0 else line)
	if m.zoom<12.:return
	var start=((m.span.position-Plan.CENTRE)/Plan.PITCH).floor().clamp(-Vector2.ONE*6.,Vector2.ONE*6.)
	var finish=((m.span.end-Plan.CENTRE)/Plan.PITCH).ceil().clamp(-Vector2.ONE*6.,Vector2.ONE*6.)
	for i in range(int(start.x),int(finish.x)+1):
		for j in range(int(start.y),int(finish.y)+1):
			var p=m.proj(Plan.grid(i,j))
			for axis in 2:
				var road=i if axis==0 else j
				var cross=j if axis==0 else i
				if cross==6:continue
				var dir=Vector2.DOWN if axis==0 else Vector2.RIGHT
				var perp=Vector2.RIGHT if axis==0 else Vector2.DOWN
				var q=p+dir*Plan.PITCH[1-axis]*scale
				var length=Plan.half(road)
				var offset=dir*12.*scale
				m.segment(u,p+offset,q-offset,centre,1.4 if length>5. else 1.,0. if length>5. else 4.7)
				if m.zoom<21.:continue
				for end in [p+dir*10.16*scale,q-dir*10.16*scale]:
					if not m.map.grow(16.).has_point(end):continue
					m.segment(u,end-perp*(length-.58)*scale,end+perp*(length-.58)*scale,Color("fdf7ddbd"),clampf(2.6*scale,2.1,6.9),maxf(1.1,.77*scale))
				if (cross%2!=0 and m.zoom<30.) or length<6. and m.zoom<26.:continue
				var mid=(p+q)*.5
				var text=Street.AVENUES[road+6] if axis==0 else Street.ROADS[road+6]
				var dim=Vector2(17.,15.*text.length()+4.) if axis==0 else Vector2(14.*text.length()+6.,18.)
				var rect=Rect2(mid-dim*.5,dim)
				if m.map.grow(-7.).encloses(rect):signs.append([rect,text,axis])

func clear(rect,taken):
	if not m.map.grow(-3.).encloses(rect):return false
	for box in taken:
		if rect.intersects(box):return false
	return true

func draw_labels(u,taken,player):
	if m.zoom<3.:return
	taken.append(Rect2(57,224,154,43))
	taken.append(Rect2(player-Vector2.ONE*14.,Vector2.ONE*28.))
	if m.a.bus_layer or m.show_risk:taken.append(Rect2(114,731,922,49))
	for id in m.shown:taken.append(Rect2(m.proj(m.points[id])-Vector2.ONE*10.,Vector2.ONE*20.))
	for row in visible_rows:
		if lit.size()>125:break
		var p=m.proj(row.p)
		var halo=Rect2(p-Vector2(13,13),Vector2(26,26))
		if not clear(halo,taken):continue
		taken.append(halo)
		lit.append({"row":row,"box":halo,"tag":Rect2(),"p":p})
	var budget=clampi(int(m.zoom*.92),7,32)
	for item in lit:
		var row=item.row
		if budget<=0 or (m.zoom<20. and row.level>10. and selected==0):continue
		var width=15.*mini(row.title.length(),9)+13.
		var size=Vector2(width,22.)
		for v in [Vector2(15.,-11.),Vector2(-15.-width,-11.),Vector2(-width*.5,15.),Vector2(-width*.5,-37.)]:
			var rect=Rect2(item.p+v,size)
			if not clear(rect.grow(1.),taken):continue
			item.tag=rect
			taken.append(rect)
			budget-=1
			break
	for sign in signs:
		var rect=sign[0]
		if not clear(rect,taken):continue
		var p=rect.get_center()
		var line=sign[1]
		if sign[2]==0:
			for i in line.length():u.txt(line[i],p.x,rect.position.y+14.+i*15.,14,PEARL,u.cn,1,true)
		else:u.txt(line,p.x,p.y+5.,14,PEARL,u.cn,1,true)
		taken.append(rect)
	if not m.dragging:hint=find(u.mouse)
	for item in lit:
		var row=item.row
		var p=item.p
		var hot=not hint.is_empty() and hint.id==row.id
		var tint=m.GOLD if m.pin==row.p else COLORS[row.category]
		if not item.tag.has_area() and m.zoom<8. and not hot:
			u.draw_circle(p,5.8,DARK)
			u.draw_circle(p,3.7,tint)
			continue
		u.draw_circle(p,12.2,DARK)
		u.draw_circle(p,10.45,CREAM if hot else tint)
		u.txt(row.icon,p.x,p.y+5.15,15,DARK,u.cn,1)
		if item.tag.has_area():
			var at=item.tag.get_center()
			u.draw_rect(item.tag,CREAM if hot else RAIL)
			u.txt(row.title.left(8)+"…" if row.title.length()>9 else row.title,at.x,at.y+5.,15,DARK if hot else tint,u.cn,1)
	if not hint.is_empty():tooltip(u,hint)

func tooltip(u,row):
	var p=m.proj(row.p)
	var tint=COLORS[row.category]
	var size=Vector2(298.,84.)
	var corner=(p+Vector2(24.,-102.)).clamp(m.map.position+Vector2.ONE*9.,m.map.end-size-Vector2.ONE*9.)
	if Rect2(corner,size).grow(11.).has_point(p):corner.y=p.y+25.
	u.draw_rect(Rect2(corner,size),Color("0a1c24fb"))
	u.draw_rect(Rect2(corner,Vector2(3.,size.y)),tint)
	var x=corner.x+14.
	var y=corner.y+23.
	var distance=w.xy(w.g.player.position).distance_to(row.p)
	u.txt(row.title.left(10),x,y,18,tint)
	u.txt("%d m"%int(distance),corner.x+282.,y,15,CREAM,u.nums,2)
	u.txt(row.why.left(16),x,y+24.,16,CREAM)
	u.txt("点击取消路线" if row.p==m.pin else "点击标记入口",x,y+47.,14,m.DIM)
	u.txt(GROUP[row.category],corner.x+282.,y+47.,14,m.DIM,u.cn,2)

func find(p):
	if m.zoom<3.:return {}
	for item in lit:
		if item.box.has_point(p) or item.tag.has_point(p):return item.row
	return {}

func choose(p):
	var row=find(p)
	if row.is_empty():return false
	if not m.pin.is_equal_approx(row.p):m.clear_pin()
	m.mark(row.p)
	w.g.sound("click",-13.)
	w.g.notice("已标记  "+row.title if m.pin_visible() else "已取消路线")
	return true

func cycle():
	selected=posmod(selected+1,GROUP.size())
	if m.zoom<8.:m.go(m.focus,14.)
	w.g.sound("click",-14.)

func label(point):
	init_points()
	return names.get(point,"自定")
