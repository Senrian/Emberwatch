extends "res://scripts/south_gables.gd"
# Station forecourts, detached houses, the hill steps, and Kiritsu's sando.
const MACHI=["日  和","有  田","山  川","津  屋","久  住","海  风","北  岛","夕  凪"]
const CLOTH=["3b4656","813527","665034","c6965a","355445","733647"]
const BARK="584637"
const BLOOM=["f6afba","efbebf","e6979e","efb9bc","e9c5c9","daa1a7"]
const LEAF=["7b8039","466441","898337","5f773a"]
var district=0
var floral
var sprig
var petals=[]
var branches=[]
var path_lights=[]
var frames=[]
var mhouse=[]
var wind=.0
var bloom=[]
var cover=[]
var level=.0

func _init(parent,kit,index):
	super(parent,kit)
	district=index
	random.seed=88404+index
	materials.hana=ShaderMaterial.new()
	materials.hana.shader=preload("res://scripts/south_hana.gdshader")
	materials.fall=materials.hana.duplicate()
	materials.fall.set_shader_parameter("drift",1.)
	materials.sticks=materials.timber.duplicate()
	materials.sticks.uv1_scale=Vector3.ONE/1.191
	materials.roof=materials.tile
	floral=_spray(58)
	sprig=_spray(17,true)
	_lane()
	if district==0:_lope()
	elif district==1:_harbor()
	else:_sanctuary()
	_neighbours()
	_hana()
	flush()

func _lane():
	limit=546.
	# Stone inset and a glazed porcelain channel collect water along the lane.
	board(Vector3(.0,-.048,-11.287),Vector3(62.,.152,4.277),"bdb19d","stone")
	board(Vector3(.0,-.068,-7.334),Vector3(33.,.168,4.727),"beb39f","walk")
	board(Vector3(.0,-.076,-3.276),Vector3(31.4,.201,3.917),"897c6b","wall")
	board(Vector3(.0,-.048,7.138),Vector3(63.,.163,4.63),"b2a48d","stone")
	for j in [-1.,1.]:
		var x=j*18.247
		board(Vector3(x,-.039,-12.067),Vector3(4.761,.126,55.),"b7aa94","walk")
		board(Vector3(x,-.112,-.461),Vector3(4.596,.279,13.76),"978873","timber")
		for s in [-1.,1.]:
			var a=Vector3(x+s*1.437,.103,-2.802)
			var b=Vector3(x+s*1.437,.103,2.552)
			board((a+b)*.5,Vector3(.179,.083,5.525),"968773","timber")
		for i in range(-6,7):
			var v=Vector3(0.,.039,1.41*i)
			board(v+EAST*x,Vector3(3.943,.018,.026),"776b5e","wall")
		for z in [-13.179,-9.539,5.013,9.31]:
			board(Vector3(.0,.019,z),Vector3(62.22,.089,.179),"8a877e","wall")
	for x in [-26.,-20.417,-12.742,-4.927,5.638,11.792,20.146,26.378]:
		for z in [-10.678,6.731]:
			board(Vector3(x,.045,z),Vector3(.06,.021,2.856),"aa9780","wall")
	limit=153.
	for x in [-13.237,-4.472,4.367,13.887,25.49]:
		var p=Vector3(x,.014,-9.148)
		pole(p,.049,.38,"595c56","iron")
		pole(p+UP*.033,.021,.319,"655b51","iron")
		for j in range(-2,3):
			board(p+UP*.044+SOUTH*.08*j,Vector3(.461,.012,.022),INK,"iron")
	# Telegraph poles, porcelain insulators, three independent spans of sag.
	for z in [-9.136,4.734]:
		var coords=[-29.8,-15.818,-6.061,7.319,16.054,28.78] if z<0. else [-26.615,-13.71,13.726,28.4]
		var last=null
		var n=0
		for x in coords:
			var p=Vector3(x,.0,z)
			var h=6.689+sin(n*7.2+z)*.191
			if district==2 and absf(x)<10.:h+=.46
			pole(p+UP*h*.484,h*1.069,.101,EARTH,"wall")
			pole(p+UP*.531,1.176,.163,EARTH,"wall")
			collider(p+UP*3.36,Vector3(.246,6.714,.246))
			for y in [.823,1.631,4.68,h-.732,h-.212]:
				pole(p+UP*y,.059,.119,INK,"iron")
			var peg=p+UP*h
			for sz in [-.671,.0,.671]:
				var q=peg+SOUTH*sz
				pole(q,.219,.034,METAL,"iron")
				for y in [.0,.066,.135]:pole(q+UP*y,.038,.063,IVORY,"enamel")
			board(peg-UP*.163,Vector3(.147,.156,1.719),METAL,"iron")
			if last!=null:
				for s in [-.661,.0,.663]:
					var prev=last+SOUTH*s+UP*.174
					for i in range(1,7):
						var t=i/6.
						var next=last.lerp(peg,t)+SOUTH*s+UP*(.174-(.331+.093*s)*sin(t*PI))
						rod(prev,next,.011,INK,"iron")
						prev=next
			last=peg
			n+=1
			if (n%2==1 or z<.0) and district!=2:
				var direction=signf(z)
				rod(p+UP*3.278,p+UP*3.723+SOUTH*.711*direction,.037,INK,"iron")
				rod(p+UP*3.723,p+UP*3.723+SOUTH*.913*direction,.046,INK,"iron")
				var q=p+Vector3(.0,3.593,.918*direction)
				oval(q,Vector3(.332,.171,.578),RICE,"lamp")
				oval(q+UP*.092,Vector3(.368,.136,.63),SLATE,"iron")
				lamp(q-UP*.201,.836,5.412,"ffbf79")
	_crossings()

func _crossings():
	limit=187.
	for side in [-1.,1.]:
		var x=side*18.318
		for s in [-1.,1.]:
			var p=Vector3(x+2.121*side*s,.0,3.484*s)
			collider(p+UP*1.603,Vector3(.207,3.21,.219))
			pole(p+UP*1.622,3.363,.077,INK,"iron")
			for j in range(8):
				pole(p+UP*(.201+.391*j),.191,.078,"d1a43b","enamel")
			var q=p+UP*2.797
			for tilt in [-.668,.668]:
				var rot=Basis(SOUTH,tilt)
				board(q,Vector3(.171,1.476,.086),"cf9b2d","enamel",rot)
				for j in range(-2,3):
					board(q+rot.y*(j*.297),Vector3(.176,.141,.091),INK,"iron",rot)
			board(p+UP*2.154,Vector3(.899,.429,.109),INK,"iron")
			for d in [-1.,1.]:
				var f=p+UP*2.153+EAST*d*.226
				pole(f,.197,.171,INK,"iron",SOUTH)
				pole(f+SOUTH*.106*s,.033,.137,"b22217","enamel",SOUTH)
				var bulb=fixture(root,f+SOUTH*.127*s,Vector3(.231,.043,.231),k.uniform("ff3014",.0,.261,1.621),.0,.1,"round",Basis(EAST,PI*.5))
				bulb.visible=false
				frames.append([bulb,d,side])
			board(p+UP*.821,Vector3(.387,.419,.229),EARTH,"iron")
			board(p+UP*.821+SOUTH*.122*s,Vector3(.324,.364,.053),"d1b657","enamel")
		# Timber infill between the rails is walkable. Leave a groove at each
		# wheel flange and cant the crossing with the grade's tangent.
		var z=GRADE.axis(GRADE.STATIONS[district].x+x)-GRADE.STATIONS[district].z
		var v=Vector3(x,.191,z)
		for j in range(-7,8):
			if abs(j)==3:continue
			board(v+SOUTH*.193*j,Vector3(3.907,.075,.181),"8a6953","timber")
		collider(v,Vector3(3.889,.073,2.476))
		for sign_z in [-1.,1.]:
			var a=v+Vector3(.0,.036,1.198*sign_z)
			var b=a+Vector3(.0,-.232,1.129*sign_z)
			beam(a-UP*.046,b-UP*.046,3.903,.107,"95806a","timber")
			physical_ramp(a,b,3.906)

func _neighbours():
	if district==2:
		for side in [-1.,1.]:
			_cottage(Vector3(side*13.042,.0,-16.663),6.811,5.23,false,int(side+2))
		return
	var steep=district==0
	var arrangement=[[-10.167,-17.82,8.532,6.41,true],[10.26,-17.493,8.433,6.332,false],[-25.098,-16.847,7.929,6.032,false],[25.921,-17.629,8.521,6.621,true]]
	for i in arrangement.size():
		var a=arrangement[i]
		var origin=Vector3(a[0],.0,a[1])
		if steep and i==3:origin.y=1.685
		_cottage(origin,a[2],a[3],a[4] if steep else (i==1),i+district*3)
	if steep:
		for i in [-1.,1.]:
			_cottage(Vector3(i*10.319,.0,13.949),8.817,6.649,false,int(i+3),true)
		_cottage(Vector3(.0,.0,15.031),9.286,7.791,true,2,true)
	else:
		_cottage(Vector3(-28.943,.0,15.96),8.902,7.183,false,3,true)
		_cottage(Vector3(29.133,.0,14.64),8.307,6.372,false,4,true)
	# A second lane partly hidden behind shuttered houses.
	for side in [-1.,1.]:
		var p=Vector3(side*8.364,.0,-27.713)
		_cottage(p,9.113,6.863,side>0.,int(side)+4)
		for j in range(7):
			var q=Vector3(side*(.82+j*2.241),.0,-33.963)
			board(q+UP*.741,Vector3(2.261,1.536,.273),"a29c8b","block")
			board(q+UP*1.521,Vector3(2.279,.129,.434),SLATE,"tile")
		collider(Vector3(side*7.579,.761,-33.971),Vector3(15.151,1.532,.309))

func _cottage(p,width,depth,upper,style,reverse=false):
	limit=537.
	var h=5.717 if upper else 3.406
	var side=-1. if reverse else 1.
	var paint=CLOTH[posmod(style,6)]
	var wood=CEDAR if style%3==0 else BEAM
	var z=depth*.5*side
	var face=p+SOUTH*z
	var tile=[SHINGLE,"3a4140","595453","434f58"][style%4]
	block(p+UP*h*.497,Vector3(width,h,depth),["d8c7aa","d8ccaf","b7ad97","e1cab6"][style%4],"stucco")
	board(p+UP*.28,Vector3(width+.157,.673,depth+.161),STONE,"block")
	board(p+UP*1.287,Vector3(width+.112,1.686,depth+.116),wood,"timber")
	for y in [.629,2.131,2.731,h-.263]:
		board(p+UP*y,Vector3(width+.17,.151,depth+.183),wood,"timber")
	gable(p+UP*(h+.216),width+1.564,depth*.5+.769,1.317 if not upper else 1.817,tile,wood)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var q=p+Vector3(sx*width*.496,.0,sz*depth*.495)
			post(q,h,.191,wood)
			pole(q+EAST*sx*.167+UP*h*.497,h,.061,"665549","iron")
	if reverse:
		# Front elevation facing north, visible through the carriage windows.
		for sx in [-1.,1.]:
			var q=face+EAST*width*.261*sx+UP*1.689
			board(q-SOUTH*.12,Vector3(width*.392,1.627,.117),SHADOW,"wood")
			board(q-SOUTH*.184,Vector3(width*.361,1.422,.031),RICE if style%2 else IVORY,"paper")
			for i in range(-5,6):
				board(q-SOUTH*.209+EAST*width*.03*i,Vector3(.047,1.489,.064),wood,"timber")
			for i in range(-2,3):
				board(q-SOUTH*.212+UP*.337*i,Vector3(width*.386,.046,.067),wood,"timber")
		for x in [-.348,.348]:
			var q=face+EAST*width*x-SOUTH*.714+UP*2.286
			rod(q+UP*.326,q+UP*.717,.018,INK)
			lampion(q,.937,style%2==0)
		return
	limit=162.
	porch(face+UP*2.633,width+.29,1.083,tile,wood)
	var a=face+EAST*(style%3-1)*width*.219
	for sx in [-1.,1.]:
		post(face+EAST*(width*.467*sx)+SOUTH*1.016,2.593,.113,wood)
		var q=face+EAST*width*.299*sx+UP*1.511+SOUTH*.086
		if absf(a.x-q.x)>1.693:shutters(q,width*.243,1.745,wood)
		else:shoji(q,width*.239,1.686,8,5,wood)
		var next=face+EAST*width*.391*sx+UP*2.133+SOUTH*.843
		lampion(next,.689,(style+int(sx))%3!=0)
		rod(next+UP*.182,next+UP*.562,.013,INK)
		var eaves=face+EAST*sx*width*.491+SOUTH*.174
		board(eaves+UP*1.329,Vector3(.153,2.677,.114),wood,"timber")
	# Long glass shopfront and vertical mullions.
	shoji(face+UP*1.532+SOUTH*.124,width*.391,1.711,13,5,wood)
	for j in range(-4,5):
		var x=width*j*.116
		board(face+Vector3(x,.493,.179),Vector3(.052,.926,.125),wood,"timber")
	var gate=a+SOUTH*.292
	board(gate+UP*1.261,Vector3(1.791,2.521,.117),wood,"timber")
	shutters(gate+UP*1.298+SOUTH*.069,1.524,2.085,wood)
	for j in range(-1,2):
		cloth(gate+UP*2.069+EAST*.581*j+SOUTH*.278,.554,.741,paint)
	rod(gate+Vector3(-.984,2.478,.273),gate+Vector3(.984,2.478,.273),.029,CEDAR,"trim")
	var sign=gate+Vector3(.0,2.871,.951)
	board(sign,Vector3(2.526,.581,.119),wood,"trim")
	text(MACHI[style%8],sign+SOUTH*.071,.272,RICE,.0,true)
	if upper:
		for sx in [-1.,1.]:
			var q=face+Vector3(width*.235*sx,4.327,.093)
			shoji(q,width*.368,1.624,9,5,wood)
			board(q+UP*.866,Vector3(width*.419,.097,.187),wood,"timber")
		var outer=face+Vector3(.0,3.243,.991)
		board(outer-SOUTH*.439,Vector3(width*.896,.153,1.266),wood,"timber")
		board(outer+UP*.777,Vector3(width*.914,.106,.146),wood,"timber")
		for j in range(-16,17):
			board(outer+Vector3(width*.027*j,.39,.0),Vector3(.069,.819,.079),wood,"timber")
		for j in range(-2,3):
			cloth(outer+Vector3(.636*j,1.063,-.155),.582,1.149-.084*(j%3),[IVORY,"748899","e6ae84"][posmod(j,3)])
		rod(outer+Vector3(-2.,1.62,-.149),outer+Vector3(2.,1.62,-.149),.016,INK)
	# Meter box, electrical conduit and flower pots.
	var box=face+Vector3(width*.431,1.319,.274)
	board(box,Vector3(.381,.601,.281),SLATE,"iron")
	board(box+SOUTH*.145,Vector3(.344,.54,.02),STONE,"iron")
	pole(box+SOUTH*.178+UP*.06,.041,.113,INK,"enamel",SOUTH)
	pole(box+SOUTH*.209+UP*.06,.033,.081,RICE,"enamel",SOUTH)
	rod(box+UP*.236,box+UP*1.436,.028,SLATE)
	for j in range(3):garden_pot(face+EAST*(-width*.422+j*.49)+SOUTH*1.229,j+style)


func _lope():
	limit=347.
	# The axis is canted through the pass. East of the level crossing a stone
	# retaining wall lifts the uphill block; the middle third is a staircase.
	var low=Vector3(20.834,.01,-11.389)
	var high=Vector3(26.894,1.708,-11.389)
	physical_ramp(low,high,3.656)
	for j in range(12):
		var midpoint=low.lerp(high,(j+.5)/12.)
		var h=.139+midpoint.y
		board(midpoint-UP*h*.5,Vector3(.515,h,3.713),"a08b74","stone")
		board(midpoint-EAST*.213,Vector3(.062,.012,3.753),"d2b999","stone")
	block(Vector3(29.64,.689,-11.387),Vector3(5.531,2.032,3.718),"927e6a","block")
	block(Vector3(26.532,.739,-17.962),Vector3(11.488,1.857,9.476),"a79681","block")
	for s in [-1.,1.]:
		var p=low+SOUTH*1.913*s
		var q=high+SOUTH*1.913*s
		var a=p+UP*.713
		var b=q+UP*.713
		rod(a,b,.036,BEAM,"trim")
		for f in [0.,.25,.5,.75,1.]:
			pole(p.lerp(q,f)+UP*.344,.766,.047,BEAM,"trim")
		collider((p+q)*.5+UP*.337,Vector3(.096,p.distance_to(q),.757),frame(q-p,UP))
		for i in [0,1]:
			var post_point=p.lerp(q,i)
			pole(post_point+UP*1.908,3.812,.079,CEDAR,"timber")
			lampion(post_point+UP*2.792,.941)
			rod(post_point+UP*3.031,post_point+UP*3.637,.018,INK)
	# A pair of narrow streets, red lanterns strung over the station outlet.
	_chain(Vector3(-15.84,4.93,-9.13),Vector3(16.06,4.959,-9.143),17)
	for i in [0,1]:
		_bicycle(Vector3((1 if i==0 else -1)*10.789,.043,-7.718))
	_fire(Vector3(-22.163,.0,-8.184))

func _harbor():
	limit=294.
	for side in [-1.,1.]:
		# The central sight line is open to the sea. Worn benches, drying
		# racks and a low wall make an open terrace on each side of the lane.
		var p=Vector3(side*11.347,.0,12.44)
		board(p,Vector3(16.629,.113,4.871),"a5947c","timber")
		for j in range(-6,7):
			board(p+EAST*1.171*j,Vector3(.037,.151,4.772),"695642","timber")
		var a=p+SOUTH*2.448
		block(a+UP*.451,Vector3(16.732,.94,.273),STONE,"block")
		board(a+UP*.946,Vector3(16.981,.091,.341),OAK,"timber")
		for x in [-7.779,-3.998,.0,3.998,7.779]:
			var q=a+EAST*x
			pole(q+UP*.553,1.222,.151,BEAM,"timber")
			hoop(q+UP*1.067,.151,.028,SAKE)
		for j in [-1.,1.]:
			var anchor=p+EAST*j*4.172
			board(anchor+UP*.511,Vector3(3.113,.127,.534),CEDAR,"timber")
			for end in [-1.,1.]:
				board(anchor+UP*.273+EAST*1.236*end,Vector3(.164,.517,.419),CEDAR,"timber")
			collider(anchor+UP*.263,Vector3(2.996,.544,.538))
		var dry=Vector3(10.631*side,.0,-8.143)
		for end in [-1.,1.]:
			pole(dry+EAST*1.862*end+UP*1.032,2.095,.067,BEAM,"timber")
		rod(dry-EAST*1.903+UP*1.836,dry+EAST*1.902+UP*1.836,.028,CEDAR,"timber")
		collider(dry+UP*.937,Vector3(3.78,1.839,.126))
		for j in range(-6,7):
			var q=dry+EAST*(j*.261)+UP*1.792
			rod(q+UP*.091,q-UP*.132,.008,INK)
			oval(q-UP*.244,Vector3(.129,.313,.063),"b79057","cloth")
			board(q-UP*.411,Vector3(.153,.072,.037),"b97b51","cloth",Basis(SOUTH,.104*j))
		for j in range(3):
			var crate=dry+Vector3(j*.822-1.113,.23,.461)
			board(crate,Vector3(.761,.366,.401),SEA if j%2 else INDIGO,"enamel")
			for h in [-.174,.181]:
				board(crate+UP*h,Vector3(.793,.062,.426),RICE,"enamel")
			for k0 in range(-4,5):
				board(crate+EAST*(k0*.079),Vector3(.027,.326,.41),GLASS,"enamel")
	_bicycle(Vector3(3.584,.0,-7.742))
	_fire(Vector3(-21.898,.0,-8.316))
	for x in [-16.481,15.289]:
		var fish=Vector3(x,.0,11.962)
		pole(fish+UP*2.362,4.804,.047,SLATE)
		rod(fish+UP*4.552,fish+UP*4.552+EAST*1.457,.031,METAL)
		cloth(fish+Vector3(.704,4.159,.0),1.396,.777,INDIGO)

func _sanctuary():
	limit=295.
	board(Vector3(.0,-.079,-16.368),Vector3(6.817,.217,11.128),"af9985","stone")
	for j in range(11):
		for x in [-1.,.0,1.]:
			board(Vector3(1.994*x,.039,-11.721-j*.961),Vector3(1.982,.027,.924),"b6a48e","wall")
	torii(Vector3(.0,.0,-13.456),8.664)
	for side in [-1.,1.]:
		for z in [-11.441,-16.616,-19.819,-23.947,-27.381]:
			var q=Vector3(side*(3.744 if z>-20. else 5.991),.0,z)
			lantern_stone(q,1.177)
			if z in [-16.616,-23.947]:
				lamp(q+UP*1.337,.721,3.924,"ffa24e")
		var ema=Vector3(6.842*side,.0,-18.574)
		for end in [-1.,1.]:
			post(ema+EAST*1.691*end,2.223,.131,CEDAR)
			collider(ema+EAST*1.691*end+UP*1.086,Vector3(.19,2.21,.214))
		gable(ema+UP*2.241,4.22,.579,.413,SHINGLE,VERMILION)
		for row in 4:
			var a=ema+UP*(.753+.396*row)
			rod(a-EAST*1.651,a+EAST*1.643,.019,CEDAR,"trim")
			for j in range(-4,5):
				if random.randf()<.213:continue
				var q=a+EAST*j*.347-UP*.192
				rod(q+UP*.062,q+UP*.204,.007,VERMILION,"cloth")
				var turn0=Basis(SOUTH,between(-.193,.193))
				board(q,Vector3(.301,.213,.021),[OAK,SAKE,LIGHT][posmod(row+j,3)],"trim",turn0)
				board(q+turn0.y*.061+SOUTH*.014,Vector3(.238,.018,.009),VERMILION,"enamel",turn0)
				for i in range(-2,3):
					board(q+turn0.x*i*.037+SOUTH*.014,Vector3(.013,between(.038,.09),.008),BEAM,"cloth",turn0)
		collider(ema+UP*1.099,Vector3(3.371,1.963,.161))
		for i in range(6):
			var p=Vector3(side*13.72,.0,-22.131-i*2.485)
			block(p+UP*.774,Vector3(.247,1.583,2.491),STONE,"block")
			board(p+UP*1.611,Vector3(.416,.084,2.504),SHINGLE,"tile")
			board(p+UP*1.891,Vector3(.127,.109,2.502),VERMILION,"timber")
			post(p+SOUTH*1.203,2.161,.162,VERMILION)
	_bicycle(Vector3(4.613,.0,-7.329))
	_fire(Vector3(-9.314,.0,-8.381))

func _chain(a,b,count):
	var previous=a
	for j in count:
		var t=(j+1.)/count
		var p=a.lerp(b,t)-UP*(sin(t*PI)*.813)
		rod(previous,p,.014,INK)
		if j<count-1:
			rod(p,p-UP*.291,.011,INK)
			lampion(p-UP*.604,.816,j%4!=0)
		previous=p

func _bicycle(p):
	limit=69.
	# Touring bicycle with fenders, brake levers, basket, chain and spokes.
	var rear=p+Vector3(-.594,.346,.0)
	var front=p+Vector3(.594,.346,.0)
	for hub in [rear,front]:
		hoop(hub,.331,.029,INK,SOUTH,"cloth",36)
		hoop(hub,.298,.014,"aab2ae",SOUTH,"iron",36)
		pole(hub,.156,.041,SLATE,"iron",SOUTH)
		for i in 18:
			var r=TAU*i/18.
			rod(hub+SOUTH*.037*(1. if i%2 else -1.),hub+Vector3(sin(r),cos(r),.0)*.296,.003,"b6b7af","steel")
	var crank=p+Vector3(.0,.324,.0)
	var seat=p+Vector3(-.199,.927,.0)
	var fork=p+Vector3(.418,.837,.0)
	for points in [[rear,crank],[crank,fork],[fork,front],[seat,rear],[seat,crank],[seat,fork]]:
		rod(points[0],points[1],.022,SEA,"enamel")
	for s in [-1.,1.]:
		rod(rear+SOUTH*s*.054,seat,.011,SLATE)
		rod(front+SOUTH*s*.059,fork,.017,SLATE)
		rod(fork+Vector3(.0,.231,.0),fork+Vector3(-.102,.272,.274*s),.013,SLATE)
		rod(fork+Vector3(-.102,.272,.274*s),fork+Vector3(-.102,.272,.42*s),.021,BEAM,"trim")
	rod(fork,fork+UP*.236,.021,SLATE)
	oval(seat,Vector3(.282,.084,.196),BEAM,"trim")
	hoop(crank+SOUTH*.119,.113,.014,METAL,SOUTH)
	for j in [-1.,1.]:
		rod(crank+SOUTH*.119+UP*.102*j,rear+SOUTH*.111+UP*.061*j,.009,INK)
	rod(crank,crank+SOUTH*.131+EAST*.119,.013,METAL)
	board(crank+SOUTH*.181+EAST*.126,Vector3(.079,.029,.112),INK,"iron")
	var basket=front+Vector3(.058,.578,.0)
	for j in range(-2,3):
		hoop(basket+UP*.062*j,.171+.008*j,.011,SLATE)
	for i in 10:
		rod(basket-UP*.127+axis(i*PI*.2)*.151,basket+UP*.122+axis(i*PI*.2)*.186,.009,METAL)
	collider(p+UP*.486,Vector3(1.832,.971,.272))

func _fire(p):
	limit=131.
	# A street hydrant, fire buckets and a tall red postbox.
	var q=p+EAST*.742
	pole(q+UP*.448,.814,.192,VERMILION,"enamel")
	pole(q+UP*.166,.211,.237,SLATE,"iron")
	pole(q+UP*.744,.067,.221,INK,"iron")
	pole(q+UP*.567,.688,.106,VERMILION,"enamel",EAST)
	for i in [-1.,1.]:pole(q+UP*.567+EAST*.344*i,.071,.127,"858888","iron",EAST)
	oval(q+UP*.889,Vector3(.411,.239,.411),VERMILION)
	pole(p+UP*.697,1.378,.314,VERMILION,"enamel")
	pole(p+UP*1.398,.141,.371,"a72c1f","enamel")
	oval(p+UP*1.413,Vector3(.698,.309,.698),VERMILION)
	board(p+SOUTH*.298+UP*1.199,Vector3(.402,.127,.092),INK,"iron")
	board(p+SOUTH*.321+UP*1.282,Vector3(.47,.041,.144),VERMILION,"enamel")
	text("邮",p+SOUTH*.336+UP*.911,.213,RICE)
	collider(p+UP*.681,Vector3(.62,1.478,.634))
	collider(q+UP*.494,Vector3(.681,.991,.371))

func _spray(count,green=false):
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var ix=PackedInt32Array()
	var uv=PackedVector2Array()
	for i in count:
		var theta=random.randf()*TAU
		var dir=axis(theta)
		var leaf=dir*between(.17,.723)+UP*between(-.352,.246)
		var normal=(dir*between(.161,1.36)+UP*between(.407,1.41)).normalized()
		var across=normal.cross(dir+UP*.023).normalized()*between(.118,.193)
		var along=normal.cross(across.normalized()).normalized()*between(.151,.211)
		if green:
			across*=.694
			along*=2.092
		var first=v.size()
		for pt in [-along,across+normal*.054,along,-across+normal*.042]:
			v.append(leaf+pt)
			n.append((normal+pt*1.37).normalized())
		ix.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
		uv.append_array(PackedVector2Array([Vector2(.0,.0),Vector2(1.,.0),Vector2(1.,1.),Vector2(.0,1.)]))
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=ix
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func _hana():
	limit=173.
	var trees=[]
	if district==0:trees=[[-6.248,-13.362,.91],[6.13,-12.543,.88],[-21.214,-10.113,1.259],[12.118,5.191,.873],[-5.676,7.553,.941],[-24.337,4.437,1.436],[-5.649,-29.233,1.127]]
	elif district==1:trees=[[-6.062,-13.041,.943],[6.578,-13.621,.826],[-14.241,5.96,1.116],[14.266,5.999,.92],[22.291,-7.86,1.149],[-24.72,-7.687,1.164]]
	else:trees=[[-6.71,-12.437,1.139],[6.619,-12.133,1.171],[-7.157,-23.381,1.367],[7.391,-22.326,1.251],[-8.228,-28.361,1.017],[8.837,-27.58,.921],[14.133,6.772,1.12],[-16.341,7.813,1.128]]
	for item in trees:
		var p=Vector3(item[0],.0,item[1])
		_cherry(p,item[2])
		for j in 6:
			var offset=axis(j*2.131)*between(.394,.769)
			oval(p+offset,Vector3(.471,.28,.412),STONE if j%3 else MOSS,"block")
		for i in 42:
			var pt=p+axis(i*.817)*between(.33,3.39)+UP*between(.057,.099)
			board(pt,Vector3(.031,.009,.021),BLOOM[i%6],"cloth",Basis(UP,between(-PI,PI)))
	for side in [-1.,1.]:
		for i in 4:
			var p=Vector3(side*(13.62+between(1.,2.947)),.0,-22.442-i*3.877)
			for j in 6:
				var start=p+axis(j*1.787)*between(.12,.896)
				var size=between(4.214,8.711)
				var tip=start+UP*size+axis(j*2.372)*1.011
				rod(start,tip,.074,"777c39","timber")
				for node in 7:
					var q=start.lerp(tip,node*.143+.14)
					pole(q,.061,.091,"959255","timber",tip-start,"pipe")
					if node>2:emit(sprig,q,Basis(UP,between(.0,TAU)),LEAF[j%4],"hana")

func _cherry(p,factor):
	var oak=p+UP*1.33*factor+axis(between(.0,PI))*.181
	var fork=p+UP*2.491*factor+axis(between(.0,PI))*.26
	rod(p-UP*.076,oak,.211*factor,BARK,"sticks","round")
	rod(oak,fork,.186*factor,BARK,"sticks","round")
	sphere(oak,.216*factor,BARK,"sticks")
	collider(p+UP*1.281*factor,Vector3(.459,2.471,.451)*factor)
	for i in range(8):
		var theta=2.399*i+between(-.292,.291)
		var branch=axis(theta)
		var joint=fork+branch*between(.576,1.309)*factor+UP*between(.221,1.181)*factor
		var apex=joint+branch*between(.384,1.491)*factor+UP*between(.372,1.618)*factor
		rod(fork,joint,.114*factor,BARK,"sticks")
		rod(joint,apex,.073*factor,BARK,"sticks")
		rod(p+UP*.636*factor,p+axis(theta)*.671*factor,.092*factor,BARK,"sticks")
		for j in 4:
			var start=joint.lerp(apex,j/3.)
			var end=start+axis(theta+between(-1.47,1.47))*factor*between(.201,.994)+UP*factor*between(.192,1.249)
			rod(start,end,.032*factor,BARK,"sticks")
			for q in 3:
				var point=end+axis(1.66*q+theta)*between(.129,.547)*factor+UP*between(-.13,.161)
				var sc=between(.697,1.137)*factor
				var tilt=Basis(UP,theta*3.+q)*Basis(EAST,between(-.537,.537))
				var tint=BLOOM[random.randi_range(0,5)]
				emit(floral,point,tilt.scaled_local(Vector3.ONE*sc),tint,"hana")
				if q==0:emit(sprig,point-UP*.271,tilt.scaled_local(Vector3.ONE*sc),LEAF[i%4],"hana")
	# Each petal has its own clock and tumbles in three dimensions.
	limit=47.
	for i in 63:
		var at=p+axis(2.371*i)*between(.33,3.187)+UP*.104
		var rot=Basis(UP,between(.0,TAU))*Basis(SOUTH,between(-.331,.331))
		emit(k.meshes.box,at,rot.scaled_local(Vector3(.046,.336,.033)),BLOOM[i%6],"fall")
	limit=173.

func tick(t,night,delta):
	for item in frames:
		var dist=absf(delta-18.318*item[2])
		item[0].visible=dist<17.31 and signf(sin(t*7.712))==item[1]
	for entry in lights:
		entry[0].light_energy=entry[1]*(.042+1.837*night)
