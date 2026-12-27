extends RefCounted
# Chengwan's ground plan. Local +Z is the shop front. The school,
# neighbourhood, market, park and public buildings follow Line 1.
const Plan=preload("res://scripts/east29_plan.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const EastParts=preload("res://scripts/east29_parts.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const PATTERN=[
	"LLYPLREEOPLR",
	"YLHHRELPRLRO",
	"LRLJRESTAEMP",
	"HHPEHLOALCOR",
	"YRHLLRPORORR",
	"LRPMLHELOORP",
	"HHMHPOOEOOOR",
	"YRHREEPROEOO",
	"LEOPLHEHTHRP",
	"YLLDLHVHGLHO",
	"LHYLPEHLYREP",
	"YLYRLRHPPYLL"
]
const OVERRIDES={
	Vector2i(-3,-4):"J",Vector2i(-4,-3):"P",Vector2i(0,-4):"S",
	Vector2i(2,-4):"A",Vector2i(3,-3):"C",Vector2i(-4,0):"M",
	Vector2i(-3,3):"D",Vector2i(0,3):"V",Vector2i(2,2):"T",Vector2i(2,3):"G"
}
const AVENUES=["长堤西路","社学街","同兴街","桂苑路","枫桥路","文景巷","澄江大道","和鸣路","科创路","临江路","滨水街","银杏路","沿江大道"]
const ROADS=["北湖路","西苑路","百家巷","学府东路","启明路","朝晖街","江城大道","滨河街","时光里","望湖路","杏林路","橘园街","南堤路"]
const FINISH=Color.RED
const WALK=Color.GREEN
const COURT=Color.BLUE
var w
var props
var fields
var k
var root=Node3D.new()
var owns=false
var rng=RandomNumberGenerator.new()
var tone
var hub
var block=Vector2.ZERO
var site=-1
var district={}
var trees=[]
var benches=[]
var posts=[]
var lights=[]
var lamps=[]
var play=[]
var greenhouses=[]
var zones=[]
var meters=[]
var benches_for_town=[]
var crossings=[]
var signals=[[],[]]
var red=[-1,-1]
var sensors=[]
var arrival=[]
var part=-1
var utilities
var dark=.0
var gate
var gate_height=0.
var gate_open=false
var lockdown=false
var breached=false
var gate_body
var gate_place=Vector3(6728.,2.5,1134.)
var living=[]
var job_ends=[]

func _init(world,properties=null,plants=null):
	w=world
	owns=properties==null
	props=preload("res://scripts/east29_properties.gd").new(w) if owns else properties
	fields=plants
	root.name="澄湾街区"
	w.root.add_child(root)
	k=EastParts.new(root)
	rng.seed=621098
	if owns:
		for i in 4:build(i)
		finish()
		props.finish()
		print("STREETS ",props.lots.size()," lots ",props.stores.size()," stores, conflicts ",props.conflicts.size()," ",props.conflicts.slice(0,12)," kinds ",props.counts)

func build(stage):
	part=stage
	for j in range(stage*3-6,stage*3-3):
		for i in range(-6,6):
			block=Plan.grid(i,j)+Plan.PITCH*.5
			var zone=OVERRIDES.get(Vector2i(i,j),PATTERN[j+6][i+6])
			site=Sites.closest(block)
			district[Vector2i(i,j)]=zone
			var seedno=(i+6)+(j+6)*12
			rng.seed=1163+seedno*354
			k.region=seedno
			k.at(pos(0,0))
			hub=Vector2i(i,j)
			tone=["44635b","344f64","614b42","786954","535950"][seedno%5]
			match zone:
				"J":home()
				"D":hospital()
				"S":school()
				"P":garden(seedno)
				"H":market_lane(seedno)
				"L":lowrise(seedno)
				"Y":courts(seedno)
				"E","R":estate(seedno,zone=="E")
				"O":business(seedno)
				"M":market(seedno)
				"A","C","V","G","T":public_square(zone)
			if fields:fields.emit("Courtyard")
			k.at()
			if i%3==2 or i%3==-1:k.finish(461.)
	k.finish(461.)

func pos(x,z,y=.0):
	return Vector3(block.x+x,Plan.BASE+y,block.y+z)

func put(kind,x,z,turn=.0,name="",variety=-1):
	return props.lot(kind,pos(x,z),turn,name,site,variety)

func paint(x,z,sx,sz,dye=FINISH):
	props.paint(block+Vector2(x,z),Vector2(sx,sz),dye)

func tree(x,z,kind="camphor",scale=1.):
	var p=pos(x,z)
	trees.append([p,kind,scale])
	if not fields:return
	if fields.groups.is_empty():fields.center=pos(0.,0.)
	fields.plants.tree(fields,kind,p,rng.randf_range(-PI,PI),scale*rng.randf_range(.86,1.09),{"autumn":rng.randf_range(.03,.48)})
	for n in 4:
		var q=p+Vector3(sin(1.57*n),0,cos(1.57*n))*.739
		fields.plants.tuft(fields,q,n*.762,.82)

func avenue(x,z,dx,dz,n,kind="camphor",scale=1.):
	for i in n:tree(x+i*dx,z+i*dz,kind,scale)

func seat(x,z,turn=.0):
	var tr=Transform3D(Basis(Vector3.UP,turn),pos(x,z))
	benches.append([tr,site])
	var save=k.frame
	k.frame=tr
	for i in 4:k.b(Vector3(.0,.431,-.225+.137*i),Vector3(1.97,.067,.119),"b37a47","wood")
	for i in 3:k.b(Vector3(.0,.61+i*.127,-.251-i*.017),Vector3(1.97,.111,.054),"965e35","wood")
	for side in [-1,1]:
		k.b(Vector3(.714*side,.207,.0),Vector3(.084,.411,.45),"414e4e","steel")
		k.b(Vector3(.714*side,.557,-.293),Vector3(.064,.761,.068),"3c4c49","steel","box",Vector3(-.136,0,0))
		k.b(Vector3(.841*side,.647,.0),Vector3(.071,.06,.488),"4f5651","steel")
		k.b(Vector3(.841*side,.529,.177),Vector3(.06,.251,.061),"454c49","steel")
	k.solid(Vector3(0,.244,-.043),Vector3(1.946,.486,.48))
	k.frame=save

func wall(a,b,high=1.56):
	var vec=b-a
	var length=vec.length()
	var start=Vector3(a.x,0,a.y)
	var spin=Basis(Vector3.UP,atan2(-vec.y,vec.x))
	var keep=k.frame
	k.frame*=Transform3D(spin,start)
	k.b(Vector3(length*.5,high*.38,0),Vector3(length,high*.76,.267),"b3b1a0","brick")
	k.b(Vector3(length*.5,high*.784,.0),Vector3(length+.1,.087,.354),"747366","wall")
	k.b(Vector3(length*.5,high*.967,.0),Vector3(length,.08,.105),tone,"steel")
	k.solid(Vector3(length*.5,high*.5,.0),Vector3(length,high,.31))
	var pillars=ceili(length/5.)
	for i in range(pillars+1):
		var x=i*length/pillars
		k.b(Vector3(x,high*.5,0),Vector3(.42,high,.42),"c9c4ae","wall")
		k.b(Vector3(x,high+.012,.0),Vector3(.524,.093,.523),"626b63","base")
		if i<pillars:
			for j in range(1,5):k.b(Vector3((i+j*.2)*length/pillars,high*.871,.0),Vector3(.048,high*.217,.048),"475755","steel")
	k.frame=keep

func boundary(size=1.6):
	var x=44.
	var z=29.7
	wall(Vector2(-x,z),Vector2(-9.91,z),size)
	wall(Vector2(9.91,z),Vector2(x,z),size)
	wall(Vector2(-x,-34.),Vector2(x,-34.),size)
	for s in [-1.,1.]:wall(Vector2(x*s,-34.),Vector2(x*s,z),size)

func home():
	site=201
	paint(0,0,90,72)
	paint(0,36,88,7)
	paint(0,-1,39,42,Color.BLACK)
	paint(0,18,7,26)
	paint(-29,4,18,22,Color.BLACK)
	put("home",0,-2,0.,"桂花小院")
	put("slab",-22,-24,.0,"金桂苑 1 幢")
	put("slab",22,-24,.0,"金桂苑 2 幢")
	put("highrise",29,1,0.,"金桂苑 3 幢")
	put("estate_gate",0,29.7,.0,"金桂苑")
	put("mart",-31.,21.7,.0,"桂花便利店")
	put("noodle",30.,22.,.0,"阿婆小馄饨")
	boundary(2.34)
	avenue(-38,-12,11.,0.,3,"camphor",.88)
	avenue(-39.,10.,8.6,0,3,"willow",.77)
	avenue(14.,-10.,0,9.,4,"cedar",1.08)
	tree(-16.,-4.,"banyan",.931)
	tree(-15.,17.,"camphor",.94)
	tree(35.,15.,"camphor",.81)
	seat(-16.,6.,PI*.5)
	seat(15.,16.,-PI*.5)
	seat(-18.,21.,PI)
	for side in [-1,1]:
		k.fixture(Vector3(6.6*side,0.,21.),-side,4.7)
		k.fixture(Vector3(side*32.,0.,-12.),-side,4.5)
		k.b(Vector3(side*10.,1.49,29.7),Vector3(.77,2.98,.78),"b7ae98","wall")
		k.b(Vector3(side*10.,3.,29.7),Vector3(.62,.372,.61),"ffdfab","lamp_east","round")
	posts.append([pos(-7.62,34.38),.0,201,"gate"])
	posts.append([pos(4.1,19.8),PI*.5,201,"home"])
	living.append([pos(-30.6,2.2),Vector2(8.,8.)])
	if fields:fields.plot("vegetable",Transform3D(Basis.IDENTITY,pos(-30.5,1.2)),Vector2(11.,11.))
	# The sliding mesh retracts into the masonry on the left. The usable
	# passage extends from the access booth to the pedestrian turnstiles.
	gate=Node3D.new()
	gate.name="桂苑门禁"
	root.add_child(gate)
	gate.position=gate_place
	var pattern=EastParts.new(gate)
	for sx in [-1.,1.]:
		pattern.b(Vector3(sx*2.694,1.057,0),Vector3(.091,2.016,.088),"3c5353","steel")
	for y in [.116,.654,1.684,2.04]:pattern.b(Vector3(0.,y,0.),Vector3(5.47,.086,.085),"435555","steel")
	for n in 32:
		var x=(n-15.5)*.163
		pattern.b(Vector3(x,1.054,0.),Vector3(.034,1.879,.035),"5e716a","steel")
		pattern.b(Vector3(x,2.125,0.),Vector3(.04,.17,.04),"988b72","steel","cone")
	pattern.b(Vector3(.0,1.159,.069),Vector3(1.59,.548,.065),"235c56")
	pattern.row_label("住 户 通 道",Vector3(.0,1.184,.108),.194)
	pattern.finish(278.)
	gate_body=pattern.solid(Vector3(0,1.,0),Vector3(5.46,2.,.141))

func hospital():
	site=206
	paint(0,0,98,81)
	put("clinic",-6,-18,PI,"望湖医院急诊")
	put("slab",-20.,15.,PI,"望湖住院楼")
	put("office",24.,15.,PI,"望湖医学中心")
	put("mart",27.,-25.,PI,"安心便利店")
	put("shop",-35.,-25.,PI,"仁心药房")
	avenue(-39.,-5.,11.,0.,8,"camphor",.8)
	seat(13.,-8.,PI)
	seat(17.,-8.,PI)
	posts.append([pos(-6.,-29.),PI,206,"ward"])

func school():
	site=203
	paint(0.,0.,98,79)
	put("school",-15,-14,0.,"澄湾实验学校")
	put("court",15.,21.,0.,"校园球场")
	paint(15.,21.,42,30,COURT)
	avenue(-41.,6.,0.,8.5,4,"cedar",1.15)
	avenue(40.,-31.,0.,9.,8,"cedar",1.12)
	put("shop",28.,-23.,PI,"一页文具")
	put("noodle",28.,-8.,PI*.5,"午间餐室")
	seat(-31.,17.,PI*.5)
	play.append(pos(15,21))

func garden(seedno):
	var pond=(seedno%2==1)
	var x=13. if pond else -16.
	paint(0,0,6,84)
	paint(0,-5,105,5)
	for s in [-1.,1.]:
		paint(s*38.,0,4,65)
		paint(0,s*32.,79,4)
		avenue(-33.,s*27.,9.4,0.,8,"cedar" if pond else "camphor",1.12)
		avenue(s*33.,-20.,0.,10.,5,"willow",.85)
		seat(5.24,s*14.,-PI*.5)
		seat(-5.24,s*14.,PI*.5)
		k.fixture(Vector3(3.6*s,.0,-8.),-s,5.)
	if fields:
		for sign_z in [-1,1]:
			var center=pos(-20.,-15.8 if sign_z<0 else 11.6)
			var kind="lotus" if sign_z>0 else ("lotus" if pond else "bamboo")
			fields.plot(kind,Transform3D(Basis.IDENTITY,center),Vector2(21.,14. if sign_z<0 else 22.),{"egrets":1})
		fields.plot("bamboo",Transform3D(Basis.IDENTITY,pos(23,-15)),Vector2(11.,8.))
	tree(18.,9.,"banyan",1.33)
	tree(24.,17.,"willow")
	seat(17.,5.,PI)
	paint(19.,9.,15.,15.,WALK)
	posts.append([pos(x,-4.8),.0,site,"park"])

func market_lane(seedno):
	var side=1. if seedno%2==0 else -1.
	var angle=.0 if side>0 else PI
	paint(.0,.0,94,75)
	paint(.0,32.*side,101,15.)
	put("slab",-24.,-22.*side,angle)
	put("slab",21.,-22.*side,angle)
	var kinds=["mart","noodle","shop","garage","noodle"]
	var signpost=seedno%5
	for n in 5:
		var kind=kinds[(n+signpost)%5]
		put(kind,-34.+17.*n,21.*side,angle)
	paint(0.,.0,74.,17.,Color.BLACK)
	avenue(-34.,.0,8.8,0.,9,"camphor",1.05)
	seat(-11.,7.3*side,angle)
	seat(9.,7.3*side,angle)

func lowrise(seedno):
	paint(0,0,9,81)
	for m in range(-1,2):
		var z=m*26.
		paint(0,z+10.,98.,4.4)
		for s in [-1.,1.]:
			put("slab",s*23.,z,.0)
			tree(s*42.7,z+9.3,"camphor",.81)
		if m<1:
			tree(-7.,z+14.,"willow",.79)
			tree(31.,z+14.,"camphor",.8)
	seat(-2.92,-8.,PI*.5)
	if seedno%2==0:seat(3.64,15.,-PI*.5)

func courts(seedno):
	paint(0,.0,6.,82.)
	paint(.0,-2.,98.,6.)
	for side in [-1.,1.]:
		for n in 4:
			var kind="farm" if (seedno+n)%3 else "courtyard"
			put(kind,-32.+n*21.6,side*19.1,PI if side>0 else .0)
		avenue(-39.,side*33.,11.,.0,8,"camphor",.89)
		for j in range(3):tree(-21.6+j*21.6,side*6.8,"cedar",.73)
	seat(-10.,-5.2)
	paint(.0,2.,91.,7.)

func estate(seedno,dense):
	paint(0.,0.,92.,72.)
	paint(.0,34.,21.,12.)
	put("estate_gate",.0,29.7)
	boundary(1.526)
	for s in [-1.,1.]:
		put("highrise",s*26.,-19.)
		if dense:put("highrise",s*26.,14.,PI*.5*(-s))
		else:put("slab",s*23.,15.)
		avenue(s*39.68,-4.,0.,9.8,4,"cedar",.83)
	if dense:
		paint(0.,-9.,21.,30.,Color.BLACK)
		if fields:fields.plot("bamboo",Transform3D(Basis.IDENTITY,pos(0.,-12.)),Vector2(10.,13.))
		seat(-7.,6.8)
		seat(7.,6.8)
	else:
		put("garage_ramp",0.,-21.)
		seat(-1.,.0)
	for n in [-1.,1.]:
		tree(10.*n,-5.47,"camphor",.76)
		tree(32.*n,-3.48,"camphor",.85)

func business(seedno):
	paint(.0,.0,102.,84.)
	var angle=0. if floori(seedno/12.)%2==0 else PI
	var side=1. if angle==.0 else -1.
	if seedno%3==0:
		for s in [-1.,1.]:put("office",s*25.,.0,PI*.5*(-s))
		put("garage_ramp",0.,-24.*side,angle)
		tree(.0,.0,"banyan",1.091)
		seat(-4.,5.1,angle)
		seat(4.,5.1,angle)
	else:
		put("office",-26.,-14.*side,angle)
		put("office",22.,-19.*side,angle)
		put("office",22.,17.*side,angle)
		put("mart" if seedno%2==0 else "noodle",-29.,22.*side,angle)
		put("shop",-10.,22.*side,angle)
		avenue(-41.,6.*side,9.,0.,5,"camphor",.76)
		avenue(3.,-29.,0.,9.4,7,"cedar",1.08)

func market(seedno):
	paint(0,0,98,79)
	var direction=PI*.5 if hub==Vector2i(-4,0) else .0
	put("market",21.,0.,direction,"同兴早市" if hub==Vector2i(-4,0) else "邻里果蔬")
	put("mart",-29.,-24.,PI,"阿桂生鲜")
	put("noodle",-10.,-24.,PI,"阿庆生煎")
	put("shop",-28.,-2.,PI*.5,"杂粮铺")
	put("garage",-28.,22.)
	put("shop",-9.,22.)
	avenue(11.,28.,9.3,.0,4,"camphor",.85)
	avenue(14.,-28.,9.2,.0,4,"camphor",.88)
	seat(-16.,8.,PI*.5)
	if seedno%2==1:seat(38.,24.,PI)

func public_square(zone):
	paint(0.,0.,102.,84.)
	match zone:
		"T":put("twins",0.,0.,.0,"澄湾双子塔")
		"C":
			put("culture",0.,0.,-PI*.5,"滨江文化中心")
			avenue(34.,-29.,0.,8.4,8,"cedar",1.18)
		"A":put("arena",0.,0.,.0,"东泰体育中心")
		"V":
			put("office",-24.,8.,PI,"澄湾市民中心")
			put("office",24.,8.,PI,"行政服务大厅")
			avenue(-38.,-18.,9.5,0.,9,"cedar",.98)
			seat(2.,-10.,PI)
		"G":
			# Keep the taxi forecourt clear to the north.
			put("arcade",-33.,16.,PI,"云端咖啡",1)
			put("noodle",-19.,16.,PI,"南风小馆")
			put("mart",29.,16.,PI,"悦江超市")
			avenue(-40.,-15.,.0,9.,3,"banyan",.72)
			avenue(39.,-15.,.0,8.8,3,"banyan",.74)
			for s in [-1.,1.]:
				seat(12.*s,-13.,PI)
				k.fixture(Vector3(18.*s,0,-9.),-s,6.1)
			k.b(Vector3(0,.17,0),Vector3(14.,.34,14.),"b3b3ac","wall","round")
			k.b(Vector3(0,.35,0),Vector3(13.27,.07,13.27),"78b7c4","glass","round")
			for s in [-1.,1.]:
				for j in 14:
					var a=j*.141
					var b=a+.141
					var p=Vector3(s*2.4*sin(a),.3+2.76*j*.23,s*2.1*cos(a))
					var q=Vector3(s*2.4*sin(b),.3+2.76*(j+1)*.23,s*2.1*cos(b))
					k.beam(p,q,1.41-j*.078,"d46235" if s>0 else "2a737a","steel","round")
		_:pass

func finish():
	# Traffic is simulated independently, using the same unpaused clock.
	if ResourceLoader.exists("res://scripts/east29_roads.gd"):
		utilities=load("res://scripts/east29_roads.gd").new(self)
	k.finish(516.)
	if owns and fields:fields.finish()

func update_gate(dt,p):
	if not gate:return
	var q=p-gate_place
	var want=breached or (not lockdown and absf(q.x)<5.8 and absf(q.z)<8.8)
	if absf(q.z)<1.1 and absf(q.x)<3.9:want=true
	if gate_open!=want:
		gate_open=want
		if w.g.has_method("sound") and q.length()<16.:w.g.sound("metal",-13.,.913 if want else .769)
	var amount=move_toward(gate_height,1. if want else 0.,dt*.918)
	if gate_height!=amount:
		gate_height=amount
		gate.position=gate_place-Vector3.RIGHT*5.65*smoothstep(.0,1.,amount)
		gate_body.disabled=amount>.96

func step(dt):
	var p=w.g.player.position
	var day=1.-w.land.night
	update_gate(dt,p)
	if absf(day-dark)>.014:
		dark=day
		k.lit(day)
	if utilities:utilities.step(dt,day)
	if owns:props.step(dt,day)
