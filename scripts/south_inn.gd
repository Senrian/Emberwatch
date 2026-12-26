extends "res://scripts/south_coast.gd"
# Street-front fishmonger and ramen house. Local +Z is the shop entrance.
const NET=Vector3(-11.307,.0,28.514)
const KITCHEN=Vector3(13.051,.0,28.103)
const DESK=Vector3(.0,1.016,-1.015)
const PAN=Vector3(-.714,1.049,-1.221)
const CLERK=Vector3(1.536,.067,-2.241)
const SHELL_RED="b85137"
const NET_BLUE="264b6a"
const ROPE="cba97b"
const DEPTH=4.142
const WIDTH=5.448
const FLOATS=["eea943","b13521","ebc787","558d78"]
var diner=false
var basket
var order
var vapor
var embers
var burner
var marker
var dial
var panes=[]
var aired=false
var ajar=.0
var stirring=.0
var worklight
var tray_lamp
var flicker=[]
var previous_day=-1.

func _init(parent,kit,is_kitchen):
	super(parent,kit)
	diner=is_kitchen
	root.position=KITCHEN if diner else NET
	root.rotation.y=-PI*.5 if diner else PI*.5
	random.seed=642818 if diner else 93819
	_shell()
	_verandah()
	flush()
	var boundary=root.get_child_count()
	_desk()
	if diner:_eatery()
	else:_tackle()
	flush()
	for i in range(boundary,root.get_child_count()):
		var obj=root.get_child(i)
		if obj is MultiMeshInstance3D and obj.visibility_range_end<=65.:
			obj.visibility_range_end=23.
			obj.visibility_range_end_margin=3.
		elif obj is Label3D:obj.visibility_range_end=21.
		elif obj is OmniLight3D:obj.distance_fade_begin=15.

func _shell():
	var wall="ddd0a9" if diner else "d5cbaf"
	var wood="703e28" if diner else "4c3229"
	var tiles="353e42" if diner else "4f5753"
	var loft=5.983 if diner else 4.729
	limit=286.
	block(UP*(-.158),Vector3(10.911,.422,8.345),EARTH,"block")
	board(UP*.028,Vector3(10.779,.052,8.218),SHADOW,"trim")
	for j in 35:
		var p=Vector3(.0,.057,(j-17.)*.236)
		board(p,Vector3(10.741,.015,.231),["b48458","ab7e59","996b47","a26e49"][posmod(j*3,4)],"boards")
	# Ground and the step share a short bevel under the threshold.
	physical_ramp(Vector3(.0,.054,4.11),Vector3(.0,-.012,4.813),2.978)
	beam(Vector3(.0,.012,4.07),Vector3(.0,-.05,4.86),2.968,.097,"897060","stone")
	block(Vector3(.0,loft*.5,-DEPTH),Vector3(10.968,loft,.157),wall,"stucco")
	block(Vector3(.0,3.545,.0),Vector3(10.976,.182,8.413),wood,"timber")
	board(Vector3(.0,(3.387+loft)*.5,DEPTH),Vector3(10.905,loft-3.387,.14),wall,"stucco")
	for s in [-1.,1.]:
		var edge=EAST*s*WIDTH
		block(edge+UP*(loft*.5),Vector3(.169,loft,8.367),wall,"stucco")
		for h in [.421,3.254,loft-.173]:
			board(edge+UP*h,Vector3(.254,.192,8.579),wood,"trim")
			if h>2.:board(UP*h+SOUTH*s*DEPTH,Vector3(11.174,.201,.279),wood,"trim")
			elif s<.0:board(UP*h-SOUTH*DEPTH,Vector3(10.692,.074,.206),wood,"trim")
		for z in [-DEPTH,-2.019,.0,2.157,DEPTH]:
			post(edge+SOUTH*z,loft,.228,wood)
			if s>0.:board(Vector3(.0,3.283,z),Vector3(10.998,.18,.225),wood,"timber")
		for j in 24:
			var a=edge+SOUTH*(j-11.5)*.343
			board(a+UP*.459,Vector3(.217,.814,.336),wood,"trim")
		var mid=EAST*s*3.426+SOUTH*DEPTH
		block(mid+UP*.469,Vector3(3.974,.938,.183),CEDAR,"timber")
		collider(mid+UP*1.974,Vector3(3.938,2.054,.107))
		for i in 13:
			board(mid+EAST*(i-6)*.301+UP*.446+SOUTH*.105,Vector3(.262,.782,.037),wood,"timber")
		for h in [.94,2.653]:
			board(mid+UP*h,Vector3(3.981,.151,.282),wood,"trim")
		for i in [-1.,1.]:
			var sash=mid+EAST*i*.961+UP*1.792
			if i==s:
				shoji(sash+SOUTH*.071,1.911,1.567,7,4,wood,"glass")
			else:
				var node=pivot(sash-SOUTH*.022,"Slide")
				var insert=preload("res://scripts/south_craft.gd").new(node,k)
				insert.limit=132.
				insert.shoji(ZERO,1.912,1.567,7,4,wood,"glass")
				insert.flush()
				panes.append([node,node.position,s])
		for sign_x in [1.419,3.443]:
			var support=Vector3(s*sign_x,.0,DEPTH)
			post(support,loft,.226,wood)
			collider(support+UP*1.667,Vector3(.221,3.334,.221))
		if diner:
			shoji(mid+UP*4.769+SOUTH*.136,3.387,1.53,11,4,wood)
			for x in [-1.62,.0,1.62]:
				board(mid+Vector3(x,4.098,.456),Vector3(.084,.637,.077),wood,"trim")
			for j in range(-10,11):
				board(mid+Vector3(j*.163,4.178,.482),Vector3(.037,.563,.041),wood,"trim")
			board(mid+Vector3(.0,4.479,.471),Vector3(3.482,.072,.099),wood,"trim")
	shutters(Vector3(.0,(3.435+loft)*.5,DEPTH+.124),2.027,loft-3.855)
	board(Vector3(.0,3.029,DEPTH),Vector3(10.92,.672,.149),wood,"timber")
	gable(UP*(loft+.129),12.276,5.098,1.873,tiles,wood)
	porch(Vector3(.0,3.156,4.14),11.692,1.232,tiles,wood)
	limit=57.
	for j in 15:
		board(Vector3(.0,3.393,(j-7)*.572),Vector3(10.829,.1,.119),CEDAR,"timber")
	for s in [-1.,1.]:
		for j in range(-4,5):
			var p=Vector3(s*5.298,.0,j*.818)
			board(p+UP*.434,Vector3(.091,.736,.808),"925732","timber")
		board(Vector3(5.273*s,.924,.0),Vector3(.153,.076,8.198),wood,"timber")
	for j in [-1.,1.]:
		var branch=Vector3(2.738*j,2.993,.683)
		rod(branch+UP*.402,branch-UP*.332,.013,INK)
		lampion(branch-UP*.456,.918,false)
		var bulb=lamp(branch-UP*.716,1.466,5.116,"ffd094")
		bulb.omni_attenuation=1.273
	var rear=Vector3(.0,2.852,-1.413)
	worklight=lamp(rear,1.437,5.971,"ffdbb4")
	worklight.omni_attenuation=1.173
	lamp(Vector3(.0,2.329,1.587),1.716,6.274,"ffd1a4").omni_attenuation=.933
	for side in [-1.,1.]:
		lamp(Vector3(side*3.729,2.716,-1.736),.964,4.78,"ffce91").omni_attenuation=.977
	for z in [1.678,-2.976]:
		for x in [-2.07,1.688]:
			var p=Vector3(x,3.267,z)
			board(p-UP*.071,Vector3(.691,.067,.691),INK,"trim")
			board(p-UP*.163,Vector3(.624,.144,.624),RICE,"lamp")
			for q in [-.308,.308]:
				board(p+Vector3(q,-.163,.0),Vector3(.036,.17,.64),BEAM,"trim")
				board(p+Vector3(.0,-.163,q),Vector3(.64,.17,.036),BEAM,"trim")

func _verandah():
	limit=132.
	var color="933a24" if diner else NET_BLUE
	var board_name="海　萤　食　堂" if diner else "浦　风　渔　具"
	var p=Vector3(.0,3.692,4.506)
	board(p,Vector3(4.867,.879,.137),CHAR,"timber")
	board(p+SOUTH*.082,Vector3(4.732,.772,.041),color,"trim")
	for y in [-.343,.343]:
		board(p+UP*y+SOUTH*.106,Vector3(4.662,.028,.029),GOLD,"bronze")
	text(board_name,p+SOUTH*.119,.523,RICE)
	for s in [-1.,1.]:
		var q=Vector3(s*4.695,2.426,5.192)
		rod(q,q+UP*.718,.012,INK)
		lampion(q,1.302,diner)
		text("麺" if diner else "網",q+SOUTH*.314,.274,INK)
		var plaque=Vector3(s*1.425,1.517,4.367)
		board(plaque,Vector3(.282,1.227,.102),OAK,"trim")
		text("营\n业\n中" if s>0. else ("海\n鲜\n面" if diner else "补\n渔\n网"),plaque+SOUTH*.072,.222,INK)
		garden_pot(Vector3(4.959*s,.029,4.739),2 if diner else 3)
		collider(Vector3(4.959*s,.229,4.739),Vector3(.492,.462,.504))
		var peg=Vector3(2.811*s,2.83,4.657)
		rod(peg-SOUTH*.385,peg+SOUTH*.233,.03,BEAM)
	rod(Vector3(-3.171,2.834,4.851),Vector3(3.171,2.834,4.851),.037,CEDAR,"trim")
	for i in range(-4,5):
		var q=Vector3(i*.592,2.468,4.861)
		cloth(q,.58,.766 if absi(i)>2 else .629,color)
		for x in [-.173,.173]:board(q+Vector3(x,.347,.0),Vector3(.074,.097,.02),color,"cloth")
		if absi(i)==3:
			hoop(q+SOUTH*.092,.197,.016,RICE,SOUTH,"cloth")
			pole(q+SOUTH*.109,.018,.126,RICE,"cloth",SOUTH)
	furin(Vector3(-3.423,2.981,5.092),1.771,color)
	lamp(Vector3(.0,2.776,4.761),1.371,5.772,"ffbc75").omni_attenuation=1.045
	for side in [-1.,1.]:
		lamp(Vector3(4.578*side,2.117,5.456),1.064,4.17,"ffba7f").omni_attenuation=1.17

func _desk():
	limit=131.
	var timber=CEDAR if diner else WALNUT
	block(DESK-UP*.488,Vector3(6.832,.908,.792),timber,"timber")
	board(DESK,Vector3(7.136,.102,.993),OAK,"boards")
	for x in [-1.,1.]:
		block(DESK+Vector3(x*3.74,-.458,-1.36),Vector3(.82,.959,3.412),timber,"timber")
		board(DESK+Vector3(x*3.74,.0,-1.36),Vector3(.907,.105,3.43),OAK,"boards")
	for i in range(-13,14):
		board(DESK+Vector3(i*.264,-.511,.414),Vector3(.259,.834,.048),["8b5130","9e5833","794128"][posmod(i,3)],"trim")
	for y in [-.825,-.173]:
		board(DESK+Vector3(.0,y,.447),Vector3(6.971,.068,.081),BEAM,"trim")
	var back=Vector3(.0,.052,-3.663)
	block(back+UP*.467,Vector3(6.986,.973,.788),"714f36","timber")
	for j in range(-4,5):
		var q=back+EAST*j*.771
		board(q+Vector3(.0,.497,.394),Vector3(.766,.871,.047),WALNUT,"trim")
		rod(q+Vector3(-.128,.819,.456),q+Vector3(.128,.819,.456),.015,INK)
	for x in [-3.232,-1.074,1.074,3.232]:
		board(back+EAST*x+UP*1.751,Vector3(.098,2.791,.612),BEAM,"timber")
	for h in [1.,1.534,2.189,2.934]:
		board(back+UP*h,Vector3(6.767,.071,.754),OAK,"timber")
	limit=44.
	for i in range(-3,4):
		for j in range(3):
			var x=i*.928+between(-.074,.063)
			var y=[1.093,1.635,2.282][j]
			var p=back+Vector3(x,y-.049,.121)
			if (j+i)%3==0:
				for q in [-.129,.129]:
					bottle(p+EAST*q,between(.863,1.23),[SEA,INDIGO,CEDAR][posmod(j+i*2,3)])
			elif diner:
				for n in range(3):
					bowl(p+UP*.034*n,.869,IVORY)
			else:
				pole(p+UP*.143,.277,.162,ROPE,"cloth")
				for r in range(3):hoop(p+UP*(.041+.101*r),.159,.022,BEAM,UP,"cloth")
	# Hanging menu slats on the lintel.
	for i in range(-7,8):
		var x=i*.483
		var q=Vector3(x,2.476+cos(i*2.646)*.018,-1.03)
		rod(q+UP*.262,q+UP*.726,.009,INK)
		board(q,Vector3(.393,.91,.038),"c79961" if i%3 else "ae7146","trim")
		if i%2==0:
			var names=["鳗\n鱼","鯛\n茶","盐\n焼","海\n鲜","海\n苔","煮\n物","刺\n身"] if diner else ["浮\n标","海\n钓","鱼\n线","补\n网","虾\n笼","租\n具","鱼\n竿"]
			text(names[(i+6)>>1],q+SOUTH*.059,.183,RICE)
			text("◦",q+Vector3(.0,-.326,.059),.104,SUN)


func _eatery():
	limit=45.
	for i in [-3,-2,2,3]:
		var p=Vector3(i*.937,.055,.189)
		pole(p+UP*.404,.078,.228,SHELL_RED,"enamel")
		pole(p+UP*.462,.043,.216,"5c352d","cloth")
		pole(p+UP*.211,.393,.046,INK,"iron")
		pole(p+UP*.031,.052,.206,INK,"iron")
		hoop(p+UP*.17,.178,.017,BRASS)
		collider(p+UP*.237,Vector3(.391,.477,.39))
		var q=DESK+Vector3(.937*i,.057,.277)
		board(q,Vector3(.582,.007,.353),"a65736","cloth")
		board(q+UP*.004,Vector3(.531,.004,.315),"e9d9b7","cloth")
		for n in [-1.,1.]:
			rod(q+Vector3(-.121,.017,n*.012+.119),q+Vector3(.121,.017,n*.012+.119),.006,INK,"trim")
		bowl(q+Vector3(.164,.007,-.05),.62,NET_BLUE)
		bowl(q+Vector3(-.093,.006,-.05),1.184,RICE)
	for s in [-1.,1.]:
		for z in [.667,2.589]:
			var p=Vector3(s*4.371,.076,z)
			block(p+UP*.346,Vector3(1.511,.692,.897),CHAR,"timber")
			board(p+UP*.731,Vector3(1.637,.069,.966),OAK,"boards")
			for i in [-1.,1.]:
				var q=p+EAST*.41*i
				board(q+UP*.775,Vector3(.543,.009,.366),NET_BLUE,"cloth")
				bowl(q+UP*.781,1.059)
			var q=p+Vector3(.0,.764,-.172)
			bottle(q,.761,CEDAR)
		for z in [-.062,1.618,3.34]:
			var seat=Vector3(s*4.382,.247,z)
			block(seat,Vector3(1.573,.395,.551),CEDAR,"timber")
			board(seat+UP*.217,Vector3(1.542,.061,.539),PINE,"cloth")
			board(seat+UP*.473,Vector3(1.576,.532,.113),BEAM,"timber")
		for j in range(-3,4):
			var q=Vector3(5.268*s,1.621,1.477+j*.549)
			board(q,Vector3(.076,1.14,.429),"e0cba4" if j%3 else NET_BLUE,"trim")
			var names=["鯖\n煮","米\n酒","団\n子","豚\n骨","刺\n身","昆\n布","焼\n魚"]
			text(names[j+3],q-EAST*.085*s,.243,RICE,-s*PI*.5)
	for x in [-2.662,-1.611,2.075]:
		var pot=DESK+Vector3(x,.087,-.133)
		bottle(pot,.794,SEA)
		bottle(pot+EAST*.172,.616,CEDAR)
		pole(pot-EAST*.2+UP*.076,.169,.067,SHELL_RED,"enamel")
		for j in 11:
			var d=axis(2.388*j)
			rod(pot-EAST*.2+UP*.056,pot-EAST*.2+UP*between(.248,.329)+d*between(.009,.074),.006,SAKE,"timber")
	var p=PAN
	pole(p+UP*.085,.111,.31,INK,"iron")
	hoop(p+UP*.137,.293,.014,BRASS)
	var color=k.uniform("d8541a",.01,.77).duplicate()
	color.emission_enabled=true
	color.emission=Color("ff7136")
	color.emission_energy_multiplier=1.34
	embers=pivot(p+UP*.145,"RingBurner")
	for index in range(14):
		var delta=axis(TAU*index/14.)*.195
		var tip=fixture(embers,delta+UP*.035,Vector3(.052,.096,.049),color,.0,.561,"cone",Basis(delta.normalized().cross(UP),.116))
		tip.cast_shadow=0
		flicker.append(tip)
	rod(p+Vector3(.0,.077,.227),p+Vector3(.0,.077,.313),.048,INK,"iron")
	for i in 3:
		var q=p+axis(TAU*i/3.)*.229+UP*.171
		board(q,Vector3(.077,.073,.067),INK,"iron")
	turn(p,[[.0,.197],[.211,.197],[.227,.202],[.232,.465],[.235,.479],[.226,.489],[.216,.476],[.211,.224],[.0,.221]],"a29c8a","steel")
	for height in [.257,.43]:hoop(p+UP*height,.236,.013,INK,UP,"iron")
	for s in [-1.,1.]:
		hoop(p+Vector3(.275*s,.425,.0),.073,.018,INK,SOUTH,"iron")
	var soup=p+UP*.418
	pole(soup,.014,.213,"9f6439","enamel")
	for i in range(9):
		var q=soup+axis(i*2.399)*(.088+.085*absf(sin(i)))
		oval(q+UP*.011,Vector3(.067,.026,.064),[MOSS,RICE,"b45737"][i%3])
	dial=pivot(p+UP*.448,"Ladle")
	fixture(dial,Vector3(.0,.104,-.079),Vector3(.018,.463,.021),OAK,.1,.74,"round",Basis(EAST,-.568))
	fixture(dial,Vector3(.0,.0,.0),Vector3(.153,.068,.102),SLATE,.537,.391,"ball")
	vapor=ShaderMaterial.new()
	vapor.shader=preload("res://scripts/south_broth.gdshader")
	for i in range(3):
		var q=soup+UP*(.34+i*.034)+axis(i*TAU/3.)*.09
		var plume=fixture(root,q,Vector3(.493,.689,.319),vapor,.0,.8,"ball")
		plume.cast_shadow=0
	burner=lamp(p+SOUTH*.161+UP*.243,.161,1.562,"ff7824")
	order=pivot(DESK+Vector3(.349,.054,.239),"HotRamen")
	var dish=preload("res://scripts/south_gables.gd").new(order,k)
	dish.limit=46.
	dish.board(ZERO,Vector3(.561,.018,.387),"741f16","enamel")
	for s in [-1.,1.]:
		dish.board(Vector3(s*.277,.009,.0),Vector3(.012,.019,.389),GOLD,"bronze")
		dish.board(Vector3(.0,.009,s*.19),Vector3(.561,.019,.011),GOLD,"bronze")
		dish.board(Vector3(-.18,.031,s*.103),Vector3(.052,.044,.027),WHITE,"enamel")
	dish.bowl(UP*.016,1.973,NET_BLUE)
	var bowl_top=UP*.147
	dish.pole(bowl_top,.011,.125,"b27740","enamel")
	for i in range(19):
		var p0=bowl_top+axis(2.398*i)*(.041+.053*absf(cos(i)))
		dish.hoop(p0+UP*.008,.02,.003,"eec37d",UP,"enamel")
		dish.oval(p0+UP*.014,Vector3(.023,.013,.014),[PINE,MOSS,"b97345"][i%3])
	dish.oval(bowl_top+Vector3(.03,.027,.037),Vector3(.061,.031,.071),WHITE)
	dish.oval(bowl_top+Vector3(.03,.041,.037),Vector3(.039,.014,.043),"f6a63a")
	for i in [-1.,1.]:
		dish.rod(Vector3(-.192,.059,-.141+i*.011),Vector3(-.185,.06,.143+i*.011),.006,OAK,"timber")
		dish.oval(Vector3(-.161,.035,.029*i),Vector3(.031,.013,.047),"e69b7f")
	dish.flush()
	var puff=fixture(order,bowl_top+UP*.283,Vector3(.32,.491,.269),vapor,.0,.8,"ball")
	puff.cast_shadow=0
	tray_lamp=lamp(DESK+Vector3(.349,.817,.369),.157,1.657,"fff4d2")
	order.visible=false
	model("+wooden_cutting_board",DESK+Vector3(3.71,.053,-1.303),1.673,1.274,27.)
	model("+vintage_electric_kettle",DESK+Vector3(-3.691,.053,-1.161),1.763,.953,27.)

func _tackle():
	limit=54.
	for s in [-1.,1.]:
		var edge=Vector3(s*5.061,.051,.0)
		board(edge+UP*1.034,Vector3(.356,2.135,7.168),BEAM,"trim")
		collider(edge+UP*1.114,Vector3(.629,2.247,7.318))
		for h in [.412,1.073,1.631,2.21]:
			board(edge+UP*h,Vector3(.967,.102,7.167),OAK,"boards")
			for j in range(-4,5):
				var q=edge+Vector3(-.283*s,h+.242,j*.764)
				if j%2==0:
					hoop(q,.215,.063,ROPE,EAST,"cloth")
					hoop(q-EAST*.069*s,.202,.051,"a58f68",EAST,"cloth")
					rod(q-UP*.24,q+UP*.151,.011,INK)
				else:
					for z in [-.17,.0,.17]:
						var b=q+SOUTH*z
						rod(b+UP*.193,b-UP*.18,.008,INK)
						oval(b,Vector3(.135,.284,.134),FLOATS[posmod(int((h+.427*j)*8.+s*z*11.),4)])
						hoop(b,.069,.014,RICE)
	for i in [-1.,1.]:
		var rack=Vector3(i*3.871,.061,2.211)
		block(rack+UP*.351,Vector3(.527,.756,2.117),CEDAR,"timber")
		for j in range(-3,4):
			var p=rack+SOUTH*.298*j
			var tip=p+UP*between(2.774,3.006)+EAST*between(-.221,.251)
			var shade=NET_BLUE if j%2 else CEDAR
			rod(p+UP*.617,tip,.019,shade,"enamel")
			rod(p+UP*.692,p.lerp(tip,.396),.029,ROPE,"cloth")
			for h in [.411,.732,.871,.961]:
				var q=p.lerp(tip,h)
				hoop(q+EAST*.041,.027,.006,INK,UP,"iron")
				pole(q,.038,.025,BRASS,"bronze")
			var reel=p.lerp(tip,.389)
			pole(reel+EAST*.075,.081,.069,INK,"iron",EAST)
			hoop(reel+EAST*.116,.067,.008,BRASS,EAST)
	for s in [-1.,1.]:
		var q=DESK+Vector3(s*2.286,.15,.044)
		for j in range(-2,3):
			var center=q+EAST*j*.233
			var tone=FLOATS[posmod(j,4)]
			pole(center,.193,.073,tone,"cloth")
			for t in [-1.,1.]:
				pole(center+UP*.091*t,.012,.089,CHAR,"timber")
				hoop(center+UP*.07*t,.072,.011,GOLD)
	var box=DESK+Vector3(-.623,.154,-.034)
	board(box,Vector3(1.417,.198,.677),WALNUT,"timber")
	for s in [-1.,1.]:
		board(box+EAST*.694*s+UP*.126,Vector3(.028,.128,.702),OAK,"trim")
		board(box+SOUTH*.332*s+UP*.126,Vector3(1.419,.128,.028),OAK,"trim")
	for j in range(18):
		var q=box+Vector3((j%6-2.5)*.219,.153,(floorf(j/6.)-1.)*.211)
		var color=FLOATS[j%4]
		oval(q,Vector3(.111,.126,.177),color)
		hoop(q,.061,.008,INK,SOUTH,"enamel")
		pole(q,.22,.01,OAK,"trim",SOUTH)
	basket=pivot(DESK+Vector3(.723,.056,.094),"Basket")
	var creel=preload("res://scripts/south_craft.gd").new(basket,k)
	creel.limit=43.
	for s in [-1.,1.]:
		var end=EAST*.334*s
		creel.hoop(end+UP*.211,.209,.012,BRASS,EAST)
		creel.hoop(end*.67+UP*.211,.209,.012,BRASS,EAST)
		for i in 16:
			var pos0=Vector3(.0,cos(i*PI/8.),sin(i*PI/8.))*.202
			creel.rod(end+UP*.211+pos0,UP*.211+pos0*.427,.008,ROPE,"cloth")
	for i in 3:
		creel.rod(EAST*.334+UP*(.213+i*.053),-EAST*.334+UP*(.213+i*.053),.011,CEDAR,"timber")
	creel.flush()
	marker=lamp(DESK+Vector3(.591,.916,.025),.231,1.71,"fff2c7")
	model("+binder_notebook",DESK+Vector3(1.461,.054,.131),-.151,.992,27.)
	model("+wicker_basket_01",DESK+Vector3(3.682,.058,-1.465),.947,1.502,39.)

func inside(p):
	var q=root.to_local(p)
	return absf(q.x)<5.398 and absf(q.z)<4.171 and q.y>-.329 and q.y<3.456

func spot(p):
	var q=root.to_local(p)
	if q.y<-.419 or q.y>1.243:return ""
	if absf(q.x)>1.648 and absf(q.x)<4.361 and absf(q.z-DEPTH)<1.561:return "sash"
	if q.z>-.731 and q.z<1.239 and absf(q.x)<2.745:return "desk"
	return ""

func tick(dt,t,darkness,here,status,heat,force=false):
	if not force and here.distance_squared_to(root.global_position)>88.*88.:return
	idle(t)
	if absf(previous_day-darkness)>.019:
		previous_day=darkness
		var level=clampf(.92+darkness*.452,.0,1.367)
		for l in lights:l[0].light_energy=l[1]*level
	var goal=1. if aired else .0
	var prev=ajar
	ajar=move_toward(ajar,goal,dt*1.579)
	if force:
		ajar=goal
		stirring=.0
	if force or prev!=ajar:
		for pane in panes:
			pane[0].position=pane[1]+EAST*pane[2]*1.816*smoothstep(.0,1.,ajar)
	if diner:
		var active=heat>.0
		embers.visible=active
		burner.light_energy=(.197+.047*cos(23.642*t)) if active else .013
		if active:
			for i in flicker.size():flicker[i].scale.y=.083+.026*sin(t*18.327+i*15.173)
		vapor.set_shader_parameter("strength",1.294 if active else (.891 if status==4 else .273))
		order.visible=status==4
		tray_lamp.visible=order.visible
		stirring=move_toward(stirring,1. if active and heat<3.1 else .0,dt*5.1)
		dial.rotation.z=.192+stirring*.423*sin(6.427*t)
		dial.rotation.y=-.128+stirring*.529*sin(5.126*t)
		dial.position.y=PAN.y+.411+stirring*.029*sin(8.731*t)
	else:
		basket.visible=status==0
		marker.light_energy=.257 if basket.visible else .081
