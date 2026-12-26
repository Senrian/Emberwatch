extends "res://scripts/south_gables.gd"
# Each stop has a working timber shop, facing the station on its south side.
const DOOR=Vector3(.0,.1,3.78)
const SASH=Vector3(2.633,.1,3.792)
const WIND=Vector3(-2.385,.1,4.784)
const BENCH=Vector3(.0,.1,-1.519)
const NOREN=["633832","193f56","943322"]
const ACCENT=["39675d","315a67","a22f1f"]
const NAMES=["暮 坂 风 铃 铺","海 萤 茶 房","雾 津 铃 殿"]
const BILL=["风 铃","煎 茶","御 守"]
const HOME=["草木染  /  夏至","焙 茶    ·    团 子","祈 愿    ·    御 签"]
const RING=["暮","潮","雾"]
const STAMPED=["山风","海潮","雾铃"]
const SEAL=Vector3(-.48,1.179,-1.829)
var district=0
var tint=BEAM
var rail=BEAM
var roof=SHINGLE
var open=false
var air=false
var slide=.0
var rest=.0
var window=.0
var gust=.0
var tune=0
var special=.0
var doors=[]
var sash
var roll
var serving
var counter
var teapot
var pour
var steam=[]
var pendant
var light
var shrine_bell
var hanging
var message
var guestbook
var scroll
var fortune
var rack=[]
var wisp
var wind_string=[]
var seed_number=1
var _rain=-1.
var _shade=-1.

static func offset(i):
	return Vector3(.0,1.36,-30.62) if i==2 else Vector3(.0,.0,-18.95)

func _init(parent,kit,index):
	super(parent,kit)
	district=index
	random.seed=17286+index
	rail=ACCENT[index]
	tint=VERMILION if district==2 else BEAM
	roof="455739" if district==2 else SHINGLE
	_shell()
	_front()
	_fittings()
	_counter()
	if index==0:_bells()
	elif index==1:_tea()
	else:_prayer()
	flush()

func _shell():
	limit=537.
	var base=Vector3(.0,-.251,.0)
	board(base,Vector3(8.968,.634,7.983),"938876","block")
	collider(Vector3(.0,-.269,.0),Vector3(8.91,.738,7.961))
	board(UP*3.379,Vector3(8.574,.124,7.763),OAK,"timber")
	collider(UP*3.437,Vector3(8.781,.202,7.863))
	for s in [-1.,1.]:
		var side=EAST*4.256*s
		block(side+UP*1.684,Vector3(.192,3.411,7.664),IVORY,"stucco")
		board(side+UP*.497,Vector3(.284,.955,7.753),tint,"timber")
		board(side+UP*.952,Vector3(.334,.096,7.855),tint,"trim")
		board(side+UP*2.581,Vector3(.287,.146,7.724),tint,"trim")
		for j in range(-3,4):
			board(side+SOUTH*(1.059*j)+UP*1.792,Vector3(.252,3.306,.094),tint,"timber")
		board(side+UP*3.227,Vector3(.308,.242,7.979),tint,"timber")
		for z in [-3.802,3.802]:
			post(side+SOUTH*z,3.43,.236,tint)
		for row in range(3):
			var height=.253+.224*row
			board(side+UP*height+EAST*s*.147,Vector3(.037,.031,7.611),CEDAR,"trim")
		var p=Vector3(s*3.662,1.703,-3.794)
		block(p,Vector3(1.125,3.293,.207),IVORY,"stucco")
		board(p+SOUTH*.113,Vector3(1.215,.218,.124),tint,"timber")
		block(Vector3(s*2.639,.513,3.794),Vector3(3.312,1.047,.225),tint,"timber")
		board(Vector3(s*2.638,1.079,3.794),Vector3(3.511,.121,.456),OAK,"trim")
		for i in 17:
			board(Vector3(s*(1.103+.187*i),.565,3.939),Vector3(.073,.842,.062),CEDAR,"timber")
	block(Vector3(.0,1.692,-3.793),Vector3(6.228,3.312,.172),tint,"timber")
	for i in range(-10,11):
		board(Vector3(i*.286,1.659,-3.683),Vector3(.036,3.041,.049),BEAM,"timber")
	block(Vector3(.0,2.974,3.806),Vector3(8.532,.76,.202),IVORY,"stucco")
	board(Vector3(.0,3.262,3.78),Vector3(8.757,.214,.386),tint,"timber")
	board(Vector3(.0,2.563,3.794),Vector3(8.901,.176,.306),tint,"timber")
	for i in range(-4,5):
		board(Vector3(.956*i,2.933,3.807),Vector3(.071,.599,.287),tint,"timber")
	for s in [-1.,1.]:
		var p=Vector3(.989*s,.0,3.773)
		post(p,3.39,.154,tint)
		collider(p+UP*1.681,Vector3(.177,3.37,.214))
		shoji(Vector3(2.658*s,2.911,3.799),3.117,.51,14,2,tint)
		# Spring/late-evening security lattice. The lower leaf can still
		# slide into its neighbour without opening a full-height doorway.
		var pane=Vector3(2.628*s,1.827,3.793)
		collider(pane,Vector3(3.149,1.524,.101))
		if s<0.:
			shoji(pane,3.076,1.374,9,4,tint,"glass")
		else:
			shoji(pane+EAST*.771,1.541,1.367,4,4,tint,"glass")
			sash=pivot(pane-EAST*.771+SOUTH*.081,"SlidingWindow")
			fixture(sash,ZERO,Vector3(1.532,1.356,.018),materials.glass).cast_shadow=0
			for i in range(-2,3):
				fixture(sash,UP*(i*.339),Vector3(1.536,.043 if abs(i)==2 else .029,.062),CEDAR,.0,.688)
				fixture(sash,EAST*(i*.383),Vector3(.04 if abs(i)==2 else .024,1.377,.058),CEDAR,.0,.688)
			fixture(sash,Vector3(-.689,-.06,.0),Vector3(.062,.166,.092),GOLD,.57,.464)
		for x in [1.154,4.104]:
			board(Vector3(x*s,1.835,3.791),Vector3(.081,1.559,.197),tint,"timber")
	gable(UP*3.636,10.536,4.962,2.419 if district==2 else 1.896,roof,tint,true)
	if district==2:
		for side in [-1.,1.]:
			for z in [-3.032,3.032]:
				var p=Vector3(4.112*side,3.743,z)
				pole(p,.137,.215,GOLD,"bronze")
			strip(Vector3(.0,5.947,.0),Vector3(.0,6.872,.691*side),.114,GOLD,"bronze")
		for x in range(-4,5):
			pole(Vector3(.808*x,6.291,.0),.983,.112,INK,"iron",SOUTH)
			for side in [-1.,1.]:pole(Vector3(.808*x,6.291,.482*side),.131,.114,GOLD,"bronze",SOUTH)
	limit=145.
	for j in range(-12,13):
		var shade=["bc8d61","b78657","c38f58","b97e53"][posmod(j,4)]
		board(Vector3(.0,.069,.308*j),Vector3(8.571,.067,.302),shade,"trim")
	for j in range(-3,4):
		board(Vector3(j*1.269,3.251,.0),Vector3(.138,.151,7.778),tint,"timber")
		for z in [-3.712,.0,3.712]:
			board(Vector3(j*1.269,3.231,z),Vector3(.226,.201,.271),tint,"trim")
	for j in [-2.632,.0,2.632]:
		board(Vector3(.0,3.154,j),Vector3(8.64,.177,.191),BEAM,"timber")
	if district!=2:
		# A low sill with a continuous bevel instead of a vertical step.
		board(Vector3(.0,.011,4.319),Vector3(8.73,.129,.701),"ac7249","timber")
		physical_ramp(Vector3(.0,.103,3.771),Vector3(.0,-.011,4.748),8.722)
		for j in [-3,-2,-1,0,1,2,3]:
			board(Vector3(j*1.171,.056,4.319),Vector3(.024,.045,.698),BEAM,"timber")
	else:
		block(Vector3(.0,-.551,4.603),Vector3(9.702,1.319,1.321),"a25533","timber")
		for j in range(-4,5):
			board(Vector3(j*1.045,.102,4.611),Vector3(1.039,.034,1.29),OAK,"trim")
		for side in [-1.,1.]:
			block(Vector3(side*4.611,-.574,.0),Vector3(.792,1.344,8.241),OAK,"timber")
		_porch_steps()

func _porch_steps():
	var a=Vector3(.0,.121,5.211)
	var b=Vector3(.0,-1.362,10.58)
	physical_ramp(a,b,5.332)
	for j in 11:
		var center=a.lerp(b,(j+.5)/11.)
		var height=1.626+center.y
		board(center-UP*height*.5,Vector3(5.452,height,.49),STONE,"stone")
		board(center+SOUTH*.211,Vector3(5.462,.021,.062),IVORY,"wall")
	for s in [-1.,1.]:
		var u=a+EAST*2.617*s
		var v=b+EAST*2.617*s
		for h in [.332,.798,.929]:
			beam(u+UP*h,v+UP*h,.103,.103,VERMILION,"trim")
		for h in [.0,.333,.666,1.]:
			var p=u.lerp(v,h)
			post(p,1.061,.143,VERMILION)
			sphere(p+UP*1.112,.081,GOLD)
		var d=v-u
		collider((u+v)*.5+UP*.477,Vector3(.173,d.length(),.958),frame(d,UP))
		board(a+Vector3(3.644*s,.697,-.183),Vector3(2.135,.11,.138),VERMILION,"timber")
		collider(a+Vector3(3.644*s,.341,-.183),Vector3(2.135,.683,.163))
		for j in range(6):
			post(a+Vector3((2.851+j*.352)*s,.0,-.183),.71,.098,VERMILION)

func _front():
	limit=222.
	for s in [-1.,1.]:
		var leaf=AnimatableBody3D.new()
		root.add_child(leaf)
		leaf.name="Shutter"
		leaf.sync_to_physics=false
		leaf.position=DOOR+Vector3(.467*s,-.097,-.091)
		k.solid(UP*1.251,Vector3(.923,2.495,.089),leaf)
		doors.append([leaf,s])
		fixture(leaf,UP*.371,Vector3(.941,.621,.089),CEDAR,.0,.663)
		fixture(leaf,UP*1.528,Vector3(.909,1.732,.017),materials.glass).cast_shadow=0
		for j in range(-2,3):
			fixture(leaf,Vector3(j*.225,1.266,.0),Vector3(.054 if abs(j)==2 else .024,2.376,.065),tint,.01,.699)
		for y in [.168,.673,1.059,1.503,1.947,2.401]:
			fixture(leaf,UP*y,Vector3(.944,.071 if y<.76 or y>2.29 else .029,.068),BEAM,.0,.684)
		fixture(leaf,Vector3(-s*.372,1.194,.0),Vector3(.061,.232,.113),GOLD,.721,.368)
		fixture(leaf,Vector3(-s*.372,1.195,.0),Vector3(.037,.183,.118),SHADOW,.274,.492)
		for j in [-1,0,1]:
			fixture(leaf,Vector3(.256*j,.39,.0),Vector3(.219,.371,.103),BEAM,.05,.64)
	for y in [.087,2.464]:
		board(Vector3(.0,y,3.688),Vector3(2.342,.044,.141),CEDAR,"timber")
		for z in [3.65,3.726]:
			board(Vector3(.0,y+.011,z),Vector3(2.15,.047,.014),GOLD,"bronze")
	porch(Vector3(.0,2.819,4.011),9.393,1.312,roof,tint)
	for side in [-1.,1.]:
		var p=Vector3(4.312*side,.0,5.126)
		post(p,2.761,.169,tint)
		collider(p+UP*1.396,Vector3(.166,2.766,.181))
		strip(p+UP*1.817,p+UP*2.664-EAST*.723*side,.089,tint,"timber")
		strip(p+UP*1.921,p+UP*2.787-SOUTH*.773,.089,tint,"timber")
		var q=Vector3(3.398*side,2.281,4.951)
		lampion(q,1.011,district!=1)
		rod(q+UP*.291,q+UP*.499,.018,INK)
		text(RING[district],q+SOUTH*.259,.216,INK)
		# Hand-lettered door plates.
		var sign=Vector3(1.159*side,1.881,4.002)
		board(sign,Vector3(.223,1.035,.091),BEAM,"timber")
		text("营\n业\n中" if side<0 else BILL[district].replace(" ","\n"),sign+SOUTH*.061,.143,RICE)
	var bar=Vector3(.0,2.61,4.37)
	rod(bar-EAST*1.522,bar+EAST*1.522,.029,CEDAR,"trim","round")
	for i in range(-2,3):
		var pt=bar+EAST*i*.531
		cloth(pt-UP*.302,.517,.633,NOREN[district])
		for shift in [-.169,.169]:
			board(pt+EAST*shift+UP*.015,Vector3(.064,.12,.071),NOREN[district],"cloth")
	for i in [-1.,1.]:rod(bar+EAST*i*1.221,bar+EAST*i*1.221+UP*.421,.013,INK)
	var signboard=Vector3(.0,3.521,4.968)
	board(signboard,Vector3(3.577,.741,.112),BEAM,"timber")
	board(signboard+SOUTH*.071,Vector3(3.438,.626,.043),rail,"enamel")
	for x in [-1.391,1.391]:
		board(signboard+EAST*x-SOUTH*.274,Vector3(.121,1.006,.143),BEAM,"timber")
		for y in [-.238,.238]:sphere(signboard+Vector3(x,y,.107),.026,GOLD)
	text(NAMES[district],signboard+SOUTH*.119,.313,RICE)
	furin(Vector3(WIND.x,2.691,WIND.z),.411,INDIGO)
	furin(Vector3(2.64,2.714,4.849),2.713,rail)
	light=lamp(Vector3(-2.124,2.39,4.623),.987,4.84,"ffa059")
	pendant=lamp(Vector3(2.47,2.073,4.578),.778,4.49,"ffd48e")
	if district==2:rope_garland(Vector3(.0,2.811,5.393),6.03,.154)
	else:
		for i in range(4):garden_pot(Vector3(-3.758+.521*i,.029,5.372),district+i)
		box_sign(Vector3(2.291,.012,5.857))
		model("+potted_plant_01",Vector3(3.463,.09,4.354),1.29,.866,39.)

func box_sign(p):
	var angle=Basis(EAST,.239)
	board(p+UP*.55,Vector3(.775,.99,.078),CEDAR,"timber",angle)
	board(p+Vector3(.0,.557,.041),Vector3(.701,.881,.035),SEA,"enamel",angle)
	for s in [-1.,1.]:
		strip(p+Vector3(.329*s,.0,.132),p+Vector3(.329*s,1.102,-.124),.046,CEDAR,"timber")
		strip(p+Vector3(.329*s,.0,-.536),p+Vector3(.329*s,1.035,-.124),.046,CEDAR,"timber")
	collider(p+UP*.533,Vector3(.747,1.066,.361))
	var face=text(BILL[district]+"\n\n"+("玻璃  /  铜" if district==0 else "冷   ·   热"),p+UP*.624+SOUTH*.122,.124,RICE)
	face.rotation.x=.239


func _fittings():
	limit=72.
	# Alcove lanterns and their woven shades light the counter independently
	# of the exterior sun. Nothing on the pass-through has an invisible base.
	for x in [-2.307,.0,2.307]:
		var q=Vector3(x,2.635,-.891)
		rod(q+UP*.258,q+UP*.669,.016,INK)
		lampion(q,.836,district==2)
		lamp(q-UP*.288,1.306,4.92,"ffd192")
	lamp(Vector3(.0,2.367,2.147),1.31,5.71,"ffe6c6")
	lamp(Vector3(.0,.846,-.388),.509,4.481,"ffba7a")
	for side in [-1.,1.]:
		var anchor=Vector3(side*3.911,1.997,-.872)
		var wall=Basis(UP,PI*.5)
		board(anchor,Vector3(1.179,1.671,.034),BEAM,"timber",wall)
		board(anchor-EAST*.027*side,Vector3(1.029,1.556,.033),IVORY,"paper",wall)
		for z in range(-3,4):
			board(anchor-EAST*.047*side+SOUTH*.145*z,Vector3(.023,1.532,.074),CEDAR,"timber",wall)
		for j in range(-2,3):
			board(anchor-EAST*.056*side+UP*.256*j,Vector3(1.066,.024,.094),CEDAR,"timber",wall)
		board(Vector3(3.922*side,2.725,-.17),Vector3(.237,.148,6.706),CEDAR,"trim")
	# Signed hanging scroll with stylus-painted mountain silhouette.
	var panel=Vector3(.0,2.029,-3.59)
	board(panel,Vector3(1.104,1.88,.042),rail,"cloth")
	board(panel+SOUTH*.057,Vector3(.862,1.512,.036),RICE,"cloth")
	for sign in [-1.,1.]:
		pole(panel+UP*.938*sign,1.241,.043,BRASS,"bronze",EAST)
	var art=ShaderMaterial.new()
	art.shader=preload("res://scripts/south_print.gdshader")
	art.set_shader_parameter("scene",float(district))
	materials.portrait=art
	board(panel+SOUTH*.092,Vector3(.858,1.505,.021),RICE,"portrait")
	text(RING[district],panel+Vector3(-.184,.332,.121),.313,BEAM,.0,true)
	for x in [-2.471,2.471]:
		var back=Vector3(x,.14,-3.302)
		block(back+UP*.456,Vector3(2.231,.866,.686),"814b31","timber")
		for j in range(-2,3):
			for i in range(3):
				var drawer=back+Vector3(j*.429,.176+.248*i,.348)
				board(drawer,Vector3(.411,.237,.044),"a45d36","trim")
				pole(drawer+SOUTH*.036,.059,.037,BRASS,"bronze",SOUTH)
		for y in [1.022,1.522,2.091]:
			board(back+UP*y,Vector3(2.281,.068,.714),CEDAR,"trim")
			board(back+UP*(y-.051)+SOUTH*.334,Vector3(2.319,.074,.034),BEAM,"trim")
		for sign in [-1.,1.]:
			board(back+UP*1.499+EAST*1.077*sign,Vector3(.079,1.514,.647),BEAM,"timber")
		for row in 2:
			for j in range(7):
				var p=back+Vector3(j*.268-.794,1.056+.5*row,-.007)
				if district==0:
					var ink=[INDIGO,SEA,VERMILION,STONE,BRASS][(j+3*row)%5]
					turn(p,[[.083,.0],[.101,.034],[.113,.187],[.086,.253],[.06,.266],[.054,.311],[.061,.319],[.041,.323],[0.,.326]],ink,"enamel",Vector3.ONE*between(.76,1.095))
					hoop(p+UP*.107,.112,.007,RICE)
				elif district==1:
					bottle(p,between(.736,1.161),[SEA,CEDAR,INDIGO,RICE][(j+row)%4])
				else:
					var ink=[RICE,VERMILION,"a67a4b","d7b850"][j%4]
					board(p+UP*.184,Vector3(.201,.365,.223),ink,"cloth")
					board(p+UP*.181,Vector3(.047,.369,.228),RICE,"cloth")
					board(p+UP*.251,Vector3(.205,.031,.23),GOLD,"cloth")
				if j%3==1:
					board(p+Vector3(.0,-.053,.376),Vector3(.163,.064,.009),RICE,"cloth")
					board(p+Vector3(.0,-.055,.384),Vector3(.122,.009,.009),INK,"cloth")
		for j in range(4):
			var q=back+Vector3(.471*j-.724,2.129,.0)
			if district==2:
				turn(q,[[.077,.0],[.131,.111],[.114,.318],[.062,.349],[.061,.413],[.091,.444]],RICE,"enamel")
			else:
				bowl(q,1.677,MOSS if j%2 else RICE)
				bowl(q+UP*.047,1.676,CEDAR)
	# Raised tatami seating area with loose cushions and a half-read book.
	if district!=2:
		var base=Vector3(-3.078,.198,1.491)
		block(base,Vector3(1.957,.234,3.262),BEAM,"timber")
		for sign in [-1.,1.]:
			var q=base+SOUTH*.807*sign+UP*.141
			board(q,Vector3(1.839,.075,1.559),"d0bb79","trim")
			for k0 in [-1.,1.]:
				board(q+EAST*.881*k0,Vector3(.074,.078,1.559),SEA,"cloth")
			var pillow=q+UP*.102+SOUTH*.191*sign
			oval(pillow,Vector3(.732,.137,.712),NOREN[district],"cloth")
			board(pillow,Vector3(.563,.107,.588),NOREN[district],"cloth")
			for s in [-1.,1.]:
				rod(pillow+Vector3(.288*s,.008,-.299),pillow+Vector3(.288*s,.008,.299),.008,GOLD,"cloth")
		var q=base+UP*.548
		board(q,Vector3(1.377,.101,.711),CEDAR,"trim")
		collider(q-UP*.142,Vector3(1.377,.391,.711))
		for sx in [-.552,.552]:
			for sz in [-.263,.263]:
				board(q+Vector3(sx,-.201,sz),Vector3(.081,.411,.084),BEAM,"timber")
		model("+binder_notebook",q+Vector3(-.21,.064,.07),.314,.885,27.)
		bowl(q+Vector3(.466,.052,-.061),1.044,SEA)
		model("+potted_plant_01",Vector3(3.53,.111,2.885),-1.461,.97,33.)
		model("+wooden_bucket_02",Vector3(3.491,.114,-2.157),.21,1.08,37.)
		var table=Vector3(3.287,.532,1.024)
		block(table,Vector3(1.143,.821,1.899),BEAM,"timber")
		board(table+UP*.426,Vector3(1.212,.086,2.053),OAK,"trim")
		for j in range(6):
			var front=table-SOUTH*.796+SOUTH*(j*.314)-EAST*.579
			board(front,Vector3(.026,.652,.286),CEDAR,"timber")
			pole(front+UP*.184-EAST*.027,.046,.021,GOLD,"bronze",EAST)
		model("+wicker_basket_01",table+Vector3(.114,.474,.584),-.094,1.336,28.)
		model("+wooden_cutting_board",table+Vector3(-.168,.475,-.311),1.121,1.217,25.)
		model("+wooden_bowl_01",table+Vector3(.274,.471,-.47),.103,1.129,23.)
		for i in 6:
			var p=table+Vector3((i%3)*.116-.008,.527+.011*(i%2),.559+(.047 if i>2 else -.049))
			model("+food_apple_01",p,1.341*i,1.063,19.)
		model("+wooden_stool_01",Vector3(2.377,.113,-.161),.531,1.107,27.)
		collider(Vector3(2.386,.336,-.167),Vector3(.431,.463,.439))

func _counter():
	limit=91.
	var q=Vector3(.0,.581,-1.846)
	block(q,Vector3(5.461,.96,.903),CEDAR,"timber")
	board(q+UP*.52,Vector3(5.738,.131,1.018),OAK,"trim")
	board(q+SOUTH*.463,Vector3(5.461,.763,.046),BEAM,"timber")
	for j in range(-20,21):
		board(q+Vector3(j*.129,.0,.493),Vector3(.046,.732,.045),"ac683c","timber")
	for j in range(-2,3):
		var x=j*1.053
		board(q+Vector3(x,-.047,.532),Vector3(.101,.927,.115),CEDAR,"trim")
		for y in [-.326,.316]:
			pole(q+Vector3(x,y,.591),.043,.021,GOLD,"bronze",SOUTH)
	for y in [.311,-.238]:
		board(q+Vector3(.0,y,.53),Vector3(5.441,.106,.086),CEDAR,"trim")
	var base=q+UP*.592
	counter=base
	var notice=base+EAST*1.927+SOUTH*.186
	board(notice+UP*.161,Vector3(.831,.321,.044),BEAM,"timber",Basis(EAST,-.154))
	board(notice+UP*.16+SOUTH*.023,Vector3(.782,.266,.029),RICE,"cloth",Basis(EAST,-.154))
	var badge=text(HOME[district],notice+UP*.164+SOUTH*.057,.102,INK,.0,true)
	badge.rotation.x=-.154
	board(base+Vector3(.0,.012,.057),Vector3(2.742,.031,.618),NOREN[district],"cloth")
	for z in [-.211,.327]:
		board(base+Vector3(.0,.03,z),Vector3(2.721,.005,.009),SAKE,"cloth")
	for sign in [-1.,1.]:
		var menu=Vector3(sign*.949,2.333,-3.466)
		board(menu,Vector3(.287,1.033,.049),OAK,"trim")
		text(["朝\n市","茶\n香","福\n铃"][district] if sign<0 else ["夕\n风","海\n风","平\n安"][district],menu+SOUTH*.031,.172,INK,.0,true)
	# A slate and chalk shelf further right.
	var page=Vector3(3.183,2.182,-2.89)
	if district!=2:
		for j in range(-2,3):
			var n=Vector3(-2.162+j*.366,2.438,-1.941)
			rod(n+UP*.299,n+UP*.841,.009,INK)
			board(n,Vector3(.311,.701,.051),OAK,"trim",Basis(SOUTH,sin(j)*.033))
			var word=["抹\n茶","煎\n茶","团\n子","梅\n酒","焙\n茶"][j+2] if district==1 else ["风\n铃","铃\n舌","绢\n纸","蓝\n染","铜\n钵"][j+2]
			text(word,n+SOUTH*.037,.17,INK,.0,true)
	var ledge=base+Vector3(-2.186,.0,.084)
	model("+binder_notebook",ledge,.079,1.318,37.)
	pole(ledge+Vector3(-.228,.039,-.11),.281,.009,CEDAR,"trim",EAST)
	pole(ledge+Vector3(-.377,.039,-.11),.048,.012,GOLD,"bronze",EAST)
	for j in [-1.,1.]:
		var lightstand=base+Vector3(j*2.586,.0,-.217)
		pole(lightstand+UP*.037,.078,.091,BEAM,"trim")
		pole(lightstand+UP*.111,.141,.038,BRASS,"bronze")
		lampion(lightstand+UP*.349,.554,false)
		lamp(lightstand+UP*.348,.36,1.714,"ffb376")
	guestbook=base+Vector3(-1.886,.146,.281)

func _bells():
	var rack_base=counter+Vector3(.0,.086,-.123)
	for side in [-1.,1.]:
		var p=rack_base+EAST*side*1.129
		board(p,Vector3(.199,.101,.383),CEDAR,"trim")
		pole(p+UP*.457,.954,.034,BRASS,"bronze")
		sphere(p+UP*.947,.063,BRASS)
	rod(rack_base+UP*.87-EAST*1.31,rack_base+UP*.87+EAST*1.31,.024,CEDAR,"trim")
	for i in range(-2,3):
		var q=rack_base+EAST*i*.422+UP*.859
		furin(q,.521*i,ACCENT[(i+2)%3])
		rack.append(chimes.back()[0])
	for i in range(3):
		var p=counter+Vector3(.724*i-.794,.047,.237)
		pole(p+UP*.024,.044,.098,BEAM,"timber")
		turn(p+UP*.057,[[.0,.0],[.056,.0],[.079,.053],[.084,.113],[.073,.157],[.032,.187],[0.,.191]],ACCENT[i],"enamel")
		hoop(p+UP*.144,.079,.008,GOLD)
		pole(p+UP*.257,.057,.013,GOLD,"bronze")
	for i in range(6):
		var p=Vector3(-3.648,2.817,1.943-.37*i)
		furin(p,i*1.63,INDIGO if i%2 else SEA)
		rod(p,p+UP*.541,.008,INK)

func _tea():
	serving=counter+Vector3(.0,.04,.061)
	var q=serving
	model("+vintage_electric_kettle",q+Vector3(-1.079,.0,-.152),-.473,.938,29.)
	model("+wooden_bowl_01",q+Vector3(.89,.0,-.161),.117,1.228,29.)
	bottle(q+Vector3(.556,.0,-.187),1.139,"6b4832")
	var p=q+Vector3(.0,.013,.197)
	pole(p,.033,.147,BEAM,"trim")
	bowl(p+UP*.014,1.452,"cfd7be")
	pole(p+UP*.109,.016,.095,"a98b47","enamel")
	# Lacquered kyusu with a movable handle, lid and pouring spout.
	teapot=pivot(q+Vector3(-.372,.011,.035),"Kyusu")
	fixture(teapot,UP*.111,Vector3(.291,.204,.284),SEA,.22,.324,"ball")
	fixture(teapot,UP*.202,Vector3(.198,.042,.198),BRASS,.67,.321,"round")
	fixture(teapot,UP*.239,Vector3(.051,.052,.051),SEA,.24,.3,"ball")
	fixture(teapot,Vector3(-.195,.123,.029),Vector3(.041,.238,.047),BEAM,.03,.644,"round",Basis(SOUTH,-1.387))
	fixture(teapot,Vector3(.146,.131,.0),Vector3(.097,.207,.092),SEA,.17,.359,"cone",Basis(SOUTH,-.952))
	fixture(teapot,Vector3(.224,.188,.0),Vector3(.035,.034,.047),BRASS,.44,.351,"round",Basis(SOUTH,-.951))
	pour=fixture(root,p+UP*.161,Vector3(.008,.264,.008),k.uniform("d19857cb",.0,.33,.0,true),.0,.45,"round")
	pour.visible=false
	for i in 4:
		var origin=q+Vector3(.637+.106*i,.053,.144)
		var rot=Basis(UP,.721-.127*i)
		var direction=rot.z
		rod(origin-direction*.253,origin+direction*.155,.005,CEDAR,"trim")
		for j in range(-1,2):
			var color=["93a366","ede1c9","df8878"][j+1]
			sphere(origin+direction*.089*j,.045,color,"cloth")
	board(q+Vector3(.779,.011,.172),Vector3(.521,.021,.313),"b38e6b","trim")
	var vapor=ShaderMaterial.new()
	vapor.shader=preload("res://scripts/south_steam.gdshader")
	wisp=fixture(root,p+UP*.301,Vector3(.237,.389,.177),vapor,.0,.78,"ball")
	wisp.cast_shadow=0

func _prayer():
	for side in [-1.,1.]:
		var x=3.304*side
		var altar=Vector3(x,.537,1.401)
		block(altar,Vector3(1.067,.853,2.573),BEAM,"timber")
		board(altar+UP*.476,Vector3(1.222,.104,2.709),VERMILION,"timber")
		for j in range(-3,4):
			var p=altar+UP*.553+SOUTH*j*.344
			pole(p,.095,.135,CEDAR,"trim")
			pole(p+UP*.071,.031,.176,BRASS,"bronze")
			var h=between(.208,.419)
			pole(p+UP*(h*.5+.083),h,.049,RICE,"cloth")
			oval(p+UP*(h+.132),Vector3(.036,.101,.042),"ffe2a1","light")
		lamp(altar+UP*1.101,.911,2.708,"ffb059")
		for j in range(-2,3):
			var q=Vector3(x,2.499,1.344+j*.441)
			rod(q,q+UP*.794,.016,INK)
			lampion(q,.658,true)
		var cloth_pos=Vector3(3.939*side,1.848,1.324)
		board(cloth_pos,Vector3(.075,2.098,2.332),VERMILION,"cloth")
		for z in [-.873,.0,.883]:
			pole(cloth_pos+SOUTH*z-EAST*.063*side,.047,.23,GOLD,"bronze",EAST)
			pole(cloth_pos+SOUTH*z-EAST*.087*side,.047,.176,VERMILION,"enamel",EAST)
		sphere(Vector3(side*.911,1.436,-2.046),.197,"dbcc91","enamel")
	rope_garland(Vector3(.0,2.969,-1.482),5.589,.282)
	shrine_bell=pivot(Vector3(.0,2.977,-1.043),"Suzu")
	rod(Vector3(.0,2.953,-1.043),Vector3(.0,3.357,-1.043),.034,GOLD,"bronze")
	fixture(shrine_bell,-UP*.322,Vector3(.544,.481,.544),BRASS,.72,.291,"ball")
	fixture(shrine_bell,-UP*.396,Vector3(.572,.061,.572),GOLD,.76,.255,"round")
	fixture(shrine_bell,-UP*.502,Vector3(.399,.087,.398),BEAM,.426,.346,"round")
	fixture(shrine_bell,-UP*1.108,Vector3(.079,1.14,.079),RICE,.0,.717,"round")
	for j in 15:
		var shift=axis(.797*j)*.023
		fixture(shrine_bell,-UP*(.576+j*.076)+shift,Vector3(.083,.091,.083),VERMILION if j%2==0 else GOLD,.031,.614,"round",Basis(SOUTH,.289))
	fixture(shrine_bell,-UP*1.766,Vector3(.278,.232,.274),RICE,.0,.734,"cone")
	var altar=counter+UP*.071
	board(altar,Vector3(1.247,.131,.603),BEAM,"trim")
	for j in range(-6,7):
		board(altar+UP*.091+EAST*j*.091,Vector3(.046,.058,.631),OAK,"trim")
	for s in [-1.,1.]:
		var p=counter+EAST*1.184*s
		turn(p,[[.114,.0],[.133,.044],[.144,.231],[.044,.286],[.046,.447],[.073,.458],[.061,.493],[.041,.491],[.035,.411]],RICE,"enamel")
		for j in range(6):
			var start=p+UP*.431
			var tip=start+axis(j*1.453)*between(.093,.248)+UP*between(.147,.541)
			rod(start,tip,.008,SEA,"cloth")
			oval(tip,Vector3(.074,.201,.029),MOSS,"cloth",frame(tip-start))

func tick(dt,t,night,rain,here):
	gust=maxf(.0,gust-dt)
	special=maxf(.0,special-dt)
	var blocked=absf(here.x)<1.287 and absf(here.z-3.688)<.378 and here.y<2.42 and here.y>-.47
	if blocked:open=true
	slide=move_toward(slide,1. if open else .0,dt*1.763)
	for pair in doors:
		var new_x=pair[1]*(.467+.947*smoothstep(.0,1.,slide))
		if absf(pair[0].position.x-new_x)>.00002:pair[0].position.x=new_x
	window=move_toward(window,1. if air else .0,dt*1.627)
	sash.position.x=1.857+smoothstep(.0,1.,window)*1.46
	idle(t)
	if gust>.0:chimes[0][0].rotation.z+=sin(9.637*gust)*.78*(gust/2.437)
	if district==0 and special>.0:
		for i in rack.size():rack[i].rotation.z+=sin(10.*special+i*1.163)*.79*special/2.74
	if district==1:
		var progress=clampf(1.-special/2.91,.0,1.)
		var lean=smoothstep(.0,.311,progress)*(1.-smoothstep(.661,1.,progress))
		teapot.position=serving+Vector3(-.372+.113*lean,.011+.382*lean,.035+.166*lean)
		teapot.rotation.z=lean*-.841
		pour.visible=lean>.893
		wisp.material_override.set_shader_parameter("strength",.51+.341*lean)
	if district==2:
		shrine_bell.rotation.z=.472*sin(8.291*special)*(special/3.47)
		shrine_bell.rotation.x=.221*sin(5.367*special)*(special/3.47)
	if absf(_rain-rain)>.016:
		materials.glass.set_shader_parameter("wet",rain)
		_rain=rain
	if absf(_shade-night)>.021:
		for entry in lights:
			var exterior=entry[0]==light or entry[0]==pendant
			entry[0].light_energy=entry[1]*(.476+1.196*night if exterior else .917+.193*night)
		_shade=night
