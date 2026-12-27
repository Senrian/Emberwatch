extends RefCounted
# The towns along the delta and island road are authored in metres, about
# the flat village squares in the survey. +Z is down the map. Table, fence,
# field and building footprints share the same ground coordinate system.
const Sites=preload("res://scripts/east29_sites.gd")
const Parts=preload("res://scripts/east29_parts.gd")
const PAD=[0,1,2,3,5,6,10,7,8,9,11,12,13,14,15,16,17,20,21,22,23,24,25,26,27,28]
const PAVED=Color.RED
const SOIL=Color.GREEN
const GREEN=Color.BLUE
const PIER=Color(.64,.11,.0)
const EAST=PI*.5
const WEST=-PI*.5
var w
var props
var fields
var k
var root=Node3D.new()
var ink
var layers:Array[Image]=[]
var centers=PackedVector2Array()
var index_map
var lookup
var maps
var center=Vector2.ZERO
var level=0.
var id=0
var rng=RandomNumberGenerator.new()
var corners=[]
var notes=[]
var stands=[]
var orchard=[]
var households=[]
var rejected=[]
var crop_totals={}
var precinct={}
var shade=[]
var flags=[]
var poles=[]
var shoreline
var lamps=[]
var traces=[]
# Shared with the coach network and atlas for the lifetime of this world.
var routes
var dusk=-1.

func _init(world,landlords,plants):
	w=world
	props=landlords
	fields=plants
	root.name="水乡与岛镇"
	w.root.add_child(root)
	k=Parts.new(root)
	routes=load("res://assets/east29_traffic/corridors.res")
	for n in range(101,114):
		if not routes.has_meta("line_%d"%n):continue
		for s in routes.get_meta("line_%d"%n).stops:reserve(s.p,3.1)
	for turn in routes.get_meta("bays"):reserve(turn.p,8.1)
	for q in preload("res://scripts/east29_traffic_stops.gd").airport_road():reserve(q,5.6)
	reserve(Vector2(5592.,1982.),24.)
	reserve(Vector2(9085.,4256.),14.)
	index_map=Image.create_empty(448,256,false,Image.FORMAT_R8)
	index_map.fill(Color.BLACK)
	for j in PAD.size():
		var row=w.land.east.pads[PAD[j]]
		center=Vector2(row[0],row[1])
		level=row[4]
		id=207+j
		k.region=id
		k.at(point(.0,.0))
		rng.seed=32887+id
		begin(j)
		if id>=224:
			var spot=preload("res://scripts/east29_walks.gd").SPOTS[id]
			reserve(Vector2(spot[1],spot[2]),3.8)
			reserve(Sites.pos(id),3.3)
		match id:
			207:tea()
			208:canal()
			209:paddy()
			210:reed()
			211:lake()
			212:reservoir()
			213:orange()
			214:industrial()
			215:dock()
			216:cape()
			217:span()
			218:arcade()
			219:fishing()
			220:stone()
			221:palm()
			222:coral()
			223:light()
			_:preload("res://scripts/east30_prefecture.gd").new(self).place()
		settle()
		fields.emit("Village")
		k.finish(424.)
		ink.generate_mipmaps()
		layers.append(ink)
	ink=null
	# Use the actual village footprint in the road shader. A small
	# indirection page avoids repeated region tests per fragment.
	lookup=ImageTexture.create_from_image(index_map)
	maps=Texture2DArray.new()
	maps.create_from_images(layers)
	layers.clear()
	w.land.east.ground.set_shader_parameter("settlements",lookup)
	w.land.east.ground.set_shader_parameter("squares",centers)
	w.land.east.ground.set_shader_parameter("villages",maps)
	w.land.east.ground.set_shader_parameter("inhabited",true)
	if ResourceLoader.exists("res://scripts/east29_maritime.gd"):shoreline=load("res://scripts/east29_maritime.gd").new(w,self)
	print("COUNTRY ",crop_totals," blocked lots ",rejected.size()," ",rejected.slice(0,19))

func reserve(p:Vector2,r:float):
	fields.clearance(Vector3(p.x,.0,p.y),r)
	corners.append(Rect2(p-Vector2.ONE*r,Vector2.ONE*(2.*r)))

func begin(j):
	centers.append(center)
	ink=Image.create_empty(512,512,false,Image.FORMAT_RGB8)
	ink.fill(Color.BLACK)
	var cell=Vector2i(((center+Vector2(0,1024))/32.).round())
	index_map.fill_rect(Rect2i(cell-Vector2i(8,8),Vector2i(16,16)),Color((j+1)/255.,0.,0.))

func point(x,z,y=.0):
	return Vector3(center.x+x,level+y,center.y+z)

func ground(x,z):
	return Vector3(center.x+x,w.height(center.x+x,center.y+z),center.y+z)

func paint(x,z,sx,sz,color=PAVED):
	var p=Vector2i(roundi(256.+x-sx*.5),roundi(256.+z-sz*.5))
	var rect=Rect2i(p,Vector2i(roundi(sx),roundi(sz))).intersection(Rect2i(0,0,512,512))
	if rect.has_area():ink.fill_rect(rect,color)

func lot(kind,x,z,bearing=0.,title="",variant=-1):
	var p=ground(x,z)
	var kit=props.kit_for(kind)
	if not kit:return {}
	var data=kit.spec(kind)
	if data.is_empty():return {}
	var extent=data.size
	var dims=Vector2(absf(cos(bearing))*extent.x+absf(sin(bearing))*extent.y,absf(cos(bearing))*extent.y+absf(sin(bearing))*extent.x)
	var a=Vector2(p.x,p.z)-dims*.5
	var top=p.y
	var bottom=p.y
	var dist=100.
	var across=ceili(dims.x/4.)
	var down=ceili(dims.y/4.)
	for i in range(across+1):
		for j in range(down+1):
			var q=a+Vector2(i*dims.x/across,j*dims.y/down)
			var y=w.height(q.x,q.y)
			top=maxf(y,top)
			bottom=minf(y,bottom)
			dist=minf(dist,w.land.trail(q.x,q.y))
	if dist<4.2 or top-bottom>1.83:
		rejected.append([id,kind,x,z,"%.1f/%.1f"%[dist,top-bottom]])
		return {}
	p.y=top
	var rect=Rect2(a,dims)
	for neighbor in props.nearby(p):
		if rect.grow(-.15).intersects(neighbor.area):
			rejected.append([id,kind,x,z,"over "+neighbor.title])
			return {}
	var item=props.lot(kind,p,bearing,title,id,variant)
	if item.is_empty():return {}
	if top-bottom>.14:
		var depth=top-bottom+.15
		k.b(Vector3(x,top-level-depth*.5-.031,z),Vector3(dims.x-.56,depth,dims.y-.56),"84817c","wall")
	paint(x,z,dims.x+3.1,dims.y+3.1,PAVED if kind not in ["farm","courtyard"] else SOIL)
	var forward=Vector2(sin(bearing),cos(bearing))
	var entry=Vector2(x,z)+forward*(extent.y*.5+2.3)
	paint(entry.x,entry.y,7.,7.,SOIL if kind in ["farm","courtyard"] else PAVED)
	fields.clearance(item.entry,1.86)
	if kind=="home":households.append(item)
	return item

func garden(kind,x,z,sx,sz,yaw=.0,opts={}):
	var q=ground(x,z)
	var plan=fields.plot(kind,Transform3D(Basis(Vector3.UP,yaw),q),Vector2(sx,sz),opts)
	plan["town"]=id
	crop_totals[kind]=1+crop_totals.get(kind,0)
	if kind in ["tea","rice","seedling","lotus","orchard","vegetable","greenhouse"]:orchard.append(plan)
	return plan

func line(kind,x,z,dx,dz,width=2.6,scale=1.):
	fields.bank(kind,PackedVector3Array([ground(x,z),ground(dx,dz)]),width,{"scale":scale,"road":6.7})

func tree(kind,x,z,scale=1.):
	var q=ground(x,z)
	if w.land.trail(q.x,q.z)<6. or props.contains(q,1.1):return
	if fields.groups.is_empty():fields.center=q
	if fields.plants.tree(fields,kind,q,rng.randf_range(.0,TAU),scale,{"road":.0}):
		for i in 5:fields.plants.tuft(fields,q+Vector3(sin(i*1.26),.0,cos(i*1.26))*.548,i,.66)

func settle():
	# Keep the arrival point and door steps clear before the fields are sown.
	var a=Sites.arrival(w,id)
	fields.clearance(a,3.5)
	var n=Sites.TOWNS[id-Sites.FIRST]
	var face=Basis(Vector3.UP,deg_to_rad(n[3]))
	var view=a+face.x*4.16-face.z*1.75
	view.y=w.height(view.x,view.z)
	if w.land.trail(view.x,view.z)>6. and not props.contains(view,1.):
		marker(view,face,n)
		reserve(w.xy(view),1.8)
	for item in props.by_site.get(id,[]):
		if item.kind not in ["farm","home","courtyard","arcade","noodle","mart","garage","clinic"]:continue
		var q=item.entry+item.front*1.542
		if w.land.trail(q.x,q.z)<6.:continue
		reserve(w.xy(q),.79)
		stands.append([q,item.tr.basis.get_euler().y,id,item.kind])
		if item.kind in ["farm","home","courtyard"]:continue
		var location=item.entry+item.front*2.35-item.tr.basis.x*(item.size.x*.5-1.04)
		if w.land.trail(location.x,location.z)<6.1:continue
		fields.clearance(location,1.38)
		var keep=k.frame
		k.frame=Transform3D(item.tr.basis,location)
		k.fixture(Vector3.ZERO,1.,4.73)
		lamps.append(location+Vector3.UP*4.)
		k.frame=keep

func marker(q,basis,row):
	var keep=k.frame
	k.frame=Transform3D(basis,q)
	for s in [-1.,1.]:
		k.b(Vector3(.961*s,1.297,0),Vector3(.092,2.575,.103),"586353","steel")
		k.b(Vector3(.961*s,.166,0),Vector3(.21,.349,.218),"898d85","wall")
	k.b(Vector3(.0,1.827,0.),Vector3(2.36,1.19,.105),"dedbc9")
	k.b(Vector3(.0,1.827,.062),Vector3(2.27,1.111,.046),"206461" if id<217 else "2b607a")
	k.b(Vector3(.0,2.52,0.),Vector3(2.48,.095,.344),"475259","steel")
	k.b(Vector3(.0,1.622,.088),Vector3(2.18,.019,.013),"c3cfb3")
	k.row_label(row[0],Vector3(0,1.978,.097),minf(.347,1.89/row[0].length()),"fffbeb",0.,67.)
	k.row_label("东岸  "+str(id-200).pad_zeros(2)+"   /   "+row[4],Vector3(0,1.462,.096),.143,"e1eddc",0.,51.)
	k.solid(Vector3(0.,1.351,0.),Vector3(2.114,2.68,.138))
	k.frame=keep
	fields.clearance(q,1.97)
	notes.append([q,basis,id])

func step(dt):
	var day=1.-w.land.night
	if absf(day-dusk)>.012:
		k.lit(day)
		dusk=day
	if shoreline:shoreline.step(dt,day)

func stop():
	if shoreline:shoreline.stop()

func tea():
	paint(5.,0.,67.,165.,SOIL)
	paint(-1.,0.,91.,11.)
	lot("arcade",32.,-3.,WEST,"山岚茶社")
	lot("home",39.,20.,WEST,"野桂小筑")
	lot("shop",33.,-22.,WEST,"云梢茶行")
	lot("courtyard",-35.,0.,EAST,"听雨堂")
	lot("farm",-32.,-24.,EAST)
	lot("farm",-32.,24.,EAST)
	lot("farm",28.,52.,WEST)
	lot("farm",-28.,53.,EAST)
	for x in [-113.,-78.,77.,112.]:
		for j in range(5):
			var z=-88.+j*43.
			garden("tea",x,z,29.,39.,.088*sin(x+z),{"bend":1.52})
	for x in [-36.,34.]:
		garden("tea",x,86.,25.,29.)
		garden("tea",x,-75.,25.,43.)
	line("bamboo",-58.,-108.,-58.,108.,3.78,.77)
	line("bamboo",57.,-104.,57.,101.,3.8,.81)
	line("cedar",-134.,-104.,-134.,108.)
	for dx in [-1.,1.]:
		tree("camphor",dx*16.,26.,.81)
		tree("cedar",dx*18.,-37.,1.3)

func canal():
	paint(-5.,0.,401.,22.)
	paint(-71.,38.,108.,9.)
	paint(-65.,-38.,94.,7.)
	for n in range(5):
		var x=-31.-n*21.
		lot(["noodle","shop","mart","arcade","shop"][n],x,22.,PI,["桥头小面","水巷酱坊","柳溪供销社","双桥茶坊","溪石五金"][n],n)
		lot("courtyard" if n%2==0 else "farm",x,-23.)
		lot("farm",x,-54.)
	for s in [-1.,1.]:
		for j in 5:
			var x=39.+j*23.6
			lot("courtyard" if j%2==0 else "farm",x,25.*s,PI if s>0 else 0.)
			if j%2==0:garden("vegetable",x,53.*s,12.,17.)
		line("willow",46.,s*73.,151.,s*73.,2.4)
		line("cedar",-193.,s*138.,-15.,s*138.,2.1)
	lot("home",-144.,-21.,.0,"留白小院")
	lot("clinic",-145.,26.,PI,"柳溪乡村卫生室")
	garden("water",-75.,59.,94.,23.)
	garden("lotus",-151.,59.,48.,23.)
	line("willow",-174.,43.,-29.,43.,2.1)
	line("willow",-174.,75.,-29.,75.,3.7)
	for i in 6:
		lot("courtyard",-159.+i*25.,93.,PI)
		lot("farm",-160.+i*25.,-94.)
	paint(-90.,80.,192.,7.)
	footbridge(-94.,59.,26.)
	footbridge(-49.,59.,26.)
	for i in 4:
		garden("orchard",-153.+i*39.,170.,31.,49.)
		garden("rice",-166.+i*43.,-180.,39.,56.)
		garden("greenhouse",190.,106.+i*32.,8.,24.)
	line("bamboo",-189.,-117.,-188.,171.,4.)
	lot("garage",160.,20.,PI,"稻田农机修理")
	tree("banyan",-191.,19.)
	tree("banyan",-94.,-79.)
	tree("willow",15.,-59.)

func paddy():
	# Rectangular levees share their origin with the floodplain, with a
	# 3.3 m towpath between adjacent fields. Water mirrors the skyline.
	paint(-5.,0.,351.,18.)
	paint(-50.,20.,81.,38.)
	paint(-32.,-37.,56.,58.,SOIL)
	lot("shop",-24.,25.,PI,"禾香粮行")
	lot("farm",-45.,23.,PI,"农机班")
	lot("farm",-68.,25.,PI,"田间站")
	lot("home",-27.,-28.,.0,"白鹭人家")
	lot("mart",-53.,-25.,.0,"千顷小店")
	lot("farm",-25.,-58.)
	lot("farm",31.,-25.)
	lot("garage",33.,28.,PI,"插秧机维修")
	lot("farm",26.,56.,PI)
	garden("vegetable",59.,-22.,13.,21.)
	garden("greenhouse",71.,-22.,7.,24.)
	tree("banyan",-47.,-57.,1.08)
	tree("willow",59.,23.,.83)
	tree("banyan",-82.,-23.,.96)
	for s in [-1.,1.]:
		for c in range(5):
			var x=s*(46.+59.*c)
			for a in range(17):
				var z=-569.+68.4*a
				if absf(z+288.)<45. or absf(z)<47.:continue
				if absf(z)<116. and c<2:continue
				if z>435. and s>0:continue
				if c==4 and a in [0,16]:continue
				var seedno=abs(int(s*23)+c*57+a*13)
				var kind="water" if seedno%11==0 else ("seedling" if seedno%5 in [0,2] else "rice")
				if s>0 and a in [3,6,10,12,13]:kind="rice"
				garden(kind,x,z,55.8,65.2,.0,{"age":rng.randf_range(.36,.97),"birds":absf(z)<233. and seedno%7==1,"egrets":2})
		for i in range(3):
			var x=s*(164.+i*59.)
			garden("rice",x,-34.,55.8,37.)
			garden("rice",x,46.,55.8,56.)
	for z in [-494.,-227.,228.,384.]:
		line("willow",-13.,z,-13.,z+91.,1.7,.84)
	line("cedar",-282.,10.,-111.,10.,2.25,.925)
	line("willow",85.,10.,282.,10.,2.4,.97)
	line("willow",97.,-301.,246.,-301.,2.31,.86)
	garden("water",-84.,70.,43.,32.)
	garden("lotus",-38.,69.,36.,31.)
	garden("shed",-78.,-55.,3.4,4.)
	garden("vegetable",62.,58.,16.,23.)

func reed():
	paint(0.,0.,93.,94.,SOIL)
	paint(.0,-16.,142.,8.)
	lot("arcade",2.,-37.,.0,"芦湾小馆")
	lot("noodle",22.,-37.,.0,"荷塘小灶")
	lot("shop",-18.,-38.,.0,"苇编铺")
	lot("courtyard",-42.,-47.)
	lot("farm",-78.,-79.)
	lot("farm",-20.,34.,EAST)
	lot("home",22.,36.,WEST,"藕花小院")
	lot("farm",24.,65.,WEST)
	lot("farm",-22.,63.,EAST)
	garden("lotus",75.,56.,62.,37.)
	garden("water",74.,88.,62.,23.)
	garden("lotus",-73.,48.,53.,38.)
	garden("water",-73.,93.,53.,46.)
	line("willow",39.,20.,39.,122.,3.1,1.124)
	line("willow",-42.,23.,-42.,117.,3.1,1.076)
	line("bamboo",-119.,17.,-119.,130.,4.3,.925)
	paint(0.,83.,6.,146.,PAVED)
	line("levee",-61.,124.,46.,124.,4.)
	footbridge(76.,56.,40.)
	lot("garage",61.,-24.,0.,"芦湾船机铺")

func lake():
	paint(-46.,12.,174.,15.)
	lot("clinic",-66.,28.,PI,"南湖驿站")
	lot("noodle",-32.,32.,PI,"站前面馆")
	lot("shop",-110.,34.,PI,"知晓书社")
	lot("mart",-45.,-31.,0.,"南湖生活超市")
	lot("slab",-104.,-34.)
	lot("slab",-46.,-59.)
	lot("slab",-105.,-62.)
	lot("school",73.,52.,PI,"南湖小学")
	lot("court",-79.,-90.,0.,"南湖球场")
	lot("farm",111.,74.,WEST)
	lot("farm",111.,105.,WEST)
	lot("courtyard",142.,106.,0.)
	paint(-75.,-48.,104.,9.)
	line("cedar",-154.,-120.,-154.,128.,4.13,1.32)
	line("cedar",-179.,-113.,-179.,128.,3.68,1.24)
	line("willow",-194.,-105.,-194.,108.,2.42,1.038)
	line("willow",-126.,63.,-37.,63.,2.5,1.077)
	garden("lotus",-82.,92.,68.,34.)
	garden("water",-82.,119.,68.,18.)
	tree("banyan",-19.,-53.)
	tree("banyan",81.,95.)
	paint(-166.,29.,5.,196.,SOIL)

func reservoir():
	paint(.0,-22.,116.,31.,SOIL)
	lot("garage",0.,-39.,.0,"林场维修班")
	lot("shop",-23.,-38.,.0,"碧潭护林站")
	lot("home",31.,-42.,.0,"山林小筑")
	lot("farm",-49.,-41.)
	lot("farm",-77.,-38.)
	lot("farm",64.,31.,PI)
	lot("farm",36.,33.,PI)
	lot("courtyard",-26.,39.,PI)
	paint(.0,-59.,6.,72.)
	line("cedar",-112.,-61.,-110.,61.,3.74,1.42)
	line("cedar",88.,-66.,88.,71.,5.7,1.34)
	line("bamboo",-92.,-69.,-12.,-69.,3.7,1.02)
	garden("vegetable",-58.,36.,13.,16.)
	tree("cedar",9.,-25.,1.223)
	tree("banyan",15.,47.,.96)

func orange():
	paint(-35.,13.,91.,18.)
	lot("arcade",-41.,15.,EAST,"金柑凉茶")
	lot("shop",-22.,-34.,EAST,"果农合作社")
	lot("home",-40.,42.,EAST,"橘溪小院")
	lot("farm",-42.,72.,EAST)
	lot("farm",21.,-34.,WEST)
	lot("farm",41.,-32.,WEST)
	lot("garage",41.,-59.,WEST,"东岭农机")
	for j in 6:
		for col in range(3):
			garden("orchard",-151.+col*33.,-108.+j*42.,29.,38.,.0,{"row":5.08})
	for j in 3:
		garden("orchard",97.+j*32.,-83.,28.,46.)
		garden("orchard",94.+j*32.,-28.,28.,46.)
	for j in 3:
		garden("greenhouse",-62.,-59.-j*29.,7.,22.)
	line("bamboo",-173.,-128.,-173.,139.,4.)
	line("camphor",-65.,-23.,-64.,113.,2.4,.92)
	garden("vegetable",-61.,43.,11.,17.)

func industrial():
	paint(0.,0.,487.,275.)
	paint(0.,146.,487.,48.,SOIL)
	for n in 4:
		var x=-208.+n*54.
		lot("warehouse",x,-50.,.0,["东浦车辆维修","精密机床车间","远帆电机厂","海工配套中心"][n])
		lot("warehouse",x,-109.,.0,"机械装配 "+str(n+1)+" 库")
	for x in [64.,116.,168.,220.]:
		for z in [-113.,-69.,62.,109.]:lot("containers",x,z)
		lot("warehouse",x,-29.,0.,"产业园 "+str(roundi(x/52.))+" 号仓")
	lot("garage",-33.,31.,PI,"东浦机修厂")
	lot("noodle",-53.,30.,PI,"车间食堂")
	lot("shop",-70.,30.,PI,"金工五金")
	lot("office",-119.,51.,PI,"东浦重工")
	lot("garage",26.,31.,PI,"救援二队")
	lot("mart",46.,31.,PI,"便民超市")
	for i in 5:
		lot("slab",-219.+i*42.,109.,PI)
		lot("slab",-222.+i*42.,82.,PI)
	lot("court",-189.,43.,PI,"工友球场")
	line("cedar",-238.,126.,-19.,126.,2.53,1.14)
	line("cedar",-245.,-155.,230.,-155.,3.64,1.18)
	line("camphor",-132.,19.,-216.,19.,3.1,.925)
	line("camphor",33.,149.,209.,149.,4.,.98)

func dock():
	paint(-4.,-6.,505.,388.)
	paint(-251.,.0,24.,374.)
	# The cabs face inland. Booms face west over the unloading lane.
	for i in 5:
		var z=-148.+i*70.
		lot("crane",-235.,z,EAST,"集港码头 "+str(i+1))
		lot("warehouse",-146.,z,EAST,"海沧 "+str(5-i)+" 号库")
		lot("containers",-91.,z,EAST)
	for i in 4:
		lot("containers",81.+i*51.,-130.)
		lot("containers",81.+i*51.,-90.)
		lot("containers",81.+i*51.,-44.)
		lot("warehouse",81.+i*51.,34.,PI,"海铁联运 "+str(i+1)+" 库")
	lot("shop",-37.,0.,EAST,"海沧调度室")
	lot("noodle",-38.,23.,EAST,"夜班食堂")
	lot("garage",-39.,52.,EAST,"港口机修")
	lot("office",42.,-14.,WEST,"海沧集港")
	lot("clinic",-46.,-31.,EAST,"港务急救站")
	lot("slab",-41.,119.,PI)
	lot("slab",-41.,152.,PI)
	line("camphor",-15.,65.,-15.,166.,2.4,.96)
	line("camphor",-66.,-169.,-67.,146.,2.46,.93)
	# Repeated freight lane markers and weathered concrete jersey curbs.
	for j in range(-9,10):
		for s in [-182.,-114.,-64.]:
			k.b(Vector3(s,.018,j*18.),Vector3(.17,.032,9.42),"e4bc4c")
	for j in range(42):
		k.b(Vector3(-259.,.188,-180.+j*8.6),Vector3(.84,.38,8.37),"514f48" if j%2 else "d6a947")

func cape():
	paint(14.,3.,74.,133.)
	lot("shop",35.,.0,WEST,"听风气象站")
	lot("mart",34.,-18.,WEST,"海角补给")
	lot("garage",37.,-52.,WEST,"风场维护班")
	lot("slab",79.,-28.,WEST,"员工宿舍")
	lot("farm",74.,21.,WEST)
	lot("farm",78.,47.,WEST)
	lot("farm",-54.,-27.,EAST)
	garden("bamboo",52.,37.,13.,13.)
	line("cedar",96.,-83.,96.,91.,2.81,1.12)
	line("coconut",21.,21.,24.,88.,3.1)
	line("camphor",17.,-81.,21.,-25.,2.34,.87)

func span():
	paint(.0,0.,126.,126.)
	lot("garage",36.,2.,WEST,"南岛公路养护站")
	lot("mart",34.,-26.,WEST,"海峡补给")
	lot("noodle",35.,-49.,WEST,"骑手面档")
	lot("farm",75.,-29.,WEST)
	lot("farm",75.,3.,WEST)
	lot("arcade",-36.,-24.,EAST,"浪花茶室")
	lot("shop",-42.,3.,EAST,"渡海纪念品")
	lot("home",-84.,-18.,EAST,"归帆客舍")
	lot("farm",-86.,14.,EAST)
	line("coconut",-16.,-89.,-16.,-29.,2.2,1.13)
	line("banyan",-99.,-74.,-92.,59.,7.)
	line("coconut",57.,-98.,62.,16.,3.12,1.16)
	garden("banana",108.,-12.,26.,74.)

func arcade():
	paint(-12.,-16.,365.,97.)
	paint(0.,52.,306.,88.,SOIL)
	var titles=["街角咖啡","晚来茶","悦康药房","冰果室","荣记糖水","佳华日用","椰香冰室","同德茶行","侨乡百货","水记饼铺","老榕港","利兴茶餐厅","南洋点心","码头书店","西堤茶座","肥叔冰铺","美华士多","汕记粉馆","潮声电器"]
	for i in range(19):
		var x=(i-9)*12.4
		# Leave a break in the covered walkway for the island road.
		if i not in [9,10]:lot("arcade",x,27.+maxf(.0,x)*.106,PI,titles[i],i%3)
		if absf(x)>22.:
			lot("arcade",x,-28.+maxf(.0,x)*.079,.0,"",posmod(i+1,3))
	for side in [-1.,1.]:
		for n in 4:
			lot("courtyard",(36.+n*28.)*side,-64.)
			lot("farm",(36.+n*28.)*side,76.,PI)
		line("banyan",32.*side,-93.,169.*side,-93.,4.6,.9)
		lot("noodle",143.*side,39.,PI,"鱼丸汤" if side>0 else "阿椰小馆")
		lot("mart",146.*side,-24.)
	paint(0.,-83.,8.,154.)
	paint(.0,15.,252.,13.)
	lot("market",-162.,-66.,.0,"百年埠头")
	lot("home",164.,70.,WEST,"蕉叶公馆")
	lot("clinic",147.,-61.)
	garden("banana",-47.,118.,100.,46.)
	garden("banyan",68.,123.,123.,38.,.0,{"spacing":15.7})
	line("coconut",-179.,-131.,190.,-131.,4.3,1.11)
	tree("banyan",-5.,44.,1.38)
	tree("coconut",-19.,43.,.84)
	tree("coconut",21.,48.,.918)
	for j in range(-8,9):
		if abs(j)>1:
			k.fixture(Vector3(j*12.38,0.,-14.+maxf(.0,j)*.91),-1.,5.46)

func fishing():
	paint(.0,7.,269.,151.)
	lot("market",.0,42.,PI,"渔火海鲜市场")
	lot("arcade",-41.,25.,PI,"陈记鱼饭")
	lot("arcade",-56.,25.,PI,"海味干货店",1)
	lot("noodle",49.,36.,PI,"今晚鱼粥")
	lot("shop",67.,47.,PI,"渔需行")
	lot("garage",-87.,25.,PI,"东埠船行")
	lot("home",14.,-34.,.0,"清湾渔舍")
	lot("farm",-19.,-31.,.0)
	lot("farm",-50.,-34.,.0)
	lot("farm",73.,-23.,.0)
	lot("warehouse",111.,-29.,.0,"南岛冷库")
	lot("containers",-101.,-61.)
	line("coconut",-133.,-82.,101.,-81.,5.6,1.14)
	line("tropical",-105.,77.,27.,88.,5.6,.86)
	line("coconut",48.,91.,135.,91.,2.2,1.06)
	tree("banyan",-61.,51.,1.02)

func stone():
	paint(.0,16.,142.,71.,SOIL)
	lot("shop",0.,36.,PI,"石花山货铺")
	lot("noodle",21.,34.,PI,"山里人家")
	lot("farm",-26.,41.,PI)
	lot("home",-58.,41.,PI,"南风院")
	lot("farm",-87.,48.,PI)
	lot("farm",47.,28.,PI)
	lot("farm",-24.,-30.,.0)
	lot("courtyard",-66.,-22.,.0)
	garden("banana",-48.,83.,69.,26.)
	for s in [-1.,1.]:
		garden("orchard",114.*s,67.,37.,62.,.0,{"spacing":4.96})
		garden("greenhouse",86.*s,78.,7.,23.)
	line("bamboo",-131.,-82.,-7.,-82.,5.6,.97)
	tree("banyan",-14.,19.,.84)
	tree("willow",-101.,11.,1.114)
	garden("vegetable",-45.,-45.,12.,18.)
	garden("vegetable",11.,-65.,14.,23.)

func palm():
	paint(.0,.0,342.,92.,PAVED)
	paint(.0,-71.,11.,155.,SOIL)
	garden("coconut",146.,-63.,58.,22.,.0,{"spacing":9.2})
	garden("coconut",-146.,-61.,58.,21.,.0,{"spacing":8.4})
	for side in [-1.,1.]:
		for n in 4:
			lot("farm",(54.+n*28.)*side,66.,PI)
			lot("farm",(53.+n*28.)*side,-83.,.0)
		line("coconut",22.*side,-108.,218.*side,-108.,5.,1.17)
		line("tropical",24.*side,-141.,218.*side,-144.,12.,1.14)
		line("coconut",13.*side,-102.,13.*side,-161.,2.2,.93)
		line("coconut",22.*side,93.,208.*side,94.,4.78,.83)
		for i in range(5):
			var x=(24.+16.*i)*side
			lot("arcade",x,-30.,0.,"",i%3)
	lot("mart",.0,26.,PI,"大椰树便利")
	lot("noodle",24.,28.,PI,"椰子鸡饭")
	lot("garage",65.,26.,PI,"露营车维修")
	lot("shop",-31.,34.,PI,"日落沙滩店")
	lot("home",-122.,-37.,.0,"听潮别墅")
	lot("home",118.,-33.,.0,"椰影小筑")
	lot("court",154.,-34.,PI,"海边篮球场")
	garden("banana",49.,128.,73.,44.)
	garden("lotus",-109.,118.,37.,27.)
	for x in range(-6,7):tree("coconut",x*22.,16.,.922)

func coral():
	paint(-36.,8.,231.,103.,SOIL)
	lot("arcade",-13.,39.,PI,"珊洲小馆")
	lot("shop",17.,29.,PI,"织网人家")
	lot("clinic",-51.,40.,PI,"珊洲诊所")
	lot("home",-24.,-39.,0.,"白榕宅")
	for n in range(4):
		lot("farm",-59.-n*24.,-43.)
		lot("farm",-56.-n*24.,87.,PI)
	garden("orchard",-91.,-84.,29.,36.)
	garden("banana",65.,43.,27.,46.)
	line("coconut",-136.,109.,92.,109.,5.7,1.02)
	line("tropical",112.,-8.,126.,116.,6.4,1.13)
	tree("banyan",36.,37.,1.233)
	tree("coconut",-78.,36.,.874)
	tree("coconut",11.,17.,.764)

func light():
	paint(.0,5.,99.,107.,SOIL)
	lot("shop",37.,-7.,WEST,"白帆灯务室")
	lot("farm",41.,28.,WEST,"守塔人宿舍")
	lot("garage",-32.,-31.,EAST,"渡海车队")
	lot("arcade",-41.,14.,EAST,"航标咖啡",1)
	lot("farm",-77.,12.,EAST)
	lot("home",14.,66.,0.,"白帆小院")
	line("banyan",-84.,-71.,-31.,-71.,5.,.92)
	line("tropical",-83.,43.,-29.,72.,3.61,.96)
	line("coconut",29.,-72.,79.,-73.,3.38,1.19)
	tree("banyan",-36.,39.,.93)
	paint(49.,1.,59.,7.)

func footbridge(x,z,length):
	var save=k.frame
	var n=12
	var depth=length/n
	var prior=.0
	for j in n:
		var t=(j+1.)/n
		var elevation=.23+4.*t*(1.-t)*1.24 if j<n-1 else .0
		var angle=-atan2(elevation-prior,depth)
		var entire=Vector2(depth,elevation-prior).length()
		k.frame=save*Transform3D(Basis(Vector3.RIGHT,angle),Vector3(x,(elevation+prior)*.5,z-length*.5+(j+.5)*depth))
		var size=Vector3(2.87,.177,entire+.023)
		k.b(Vector3(0,-.078,0),size,"ffe1bc","board")
		k.solid(Vector3(0,-.078,0),size)
		for s in [-1.,1.]:
			k.solid(Vector3(s*1.33,.481,0.),Vector3(.12,.96,entire))
			for y in [.35,.93]:k.b(Vector3(s*1.36,y,0),Vector3(.092,.118,entire+.074),"f1c692","board")
			k.b(Vector3(s*1.36,.379,.0),Vector3(.125,1.37,.125),"ccad93","board")
		prior=elevation
	k.frame=save
	for s in [-1.,1.]:
		var count=ceili(length/1.72)
		for i in range(count+1):fields.clearance(point(x+1.3*s,z+(i/float(count)-.5)*length),2.45)
