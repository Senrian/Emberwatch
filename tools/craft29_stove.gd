extends "res://tools/craft29_dishes.gd"
# Props for the small tabletop viewport. The player only sees one of
# board, burner or serving place at a time. No world collisions or physics.
const PIECES=["kitchen","board","hob","wok","pot","plate","bowl","cup","knife","roller","ladle","spatula","sticks","scoop"]

func utensil(key):
	rng.seed=491362+PIECES.find(key)*1701
	match key:
		"kitchen":_table()
		"board":_block()
		"hob":_hob()
		"wok":_pan(false)
		"pot":_pan(true)
		"plate":_china(false)
		"bowl":_china(true)
		"cup":_cup()
		"knife":_knife()
		"roller":_roller()
		"ladle":_spatula(true)
		"spatula":_spatula(false)
		"sticks":_chopsticks()
		"scoop":_scoop()
	return finish()

func _table():
	for i in 10:
		var tint=["986443","9a684b","a16f49","8f6341","aa7451"][i%5]
		plate(Vector3(0,-.027,(i-4.5)*.164),Vector3(2.64,.054,.163),.0034,tint,WOOD,2)
	# A linen placemat, a folded kitchen towel and a set of blue-and-
	# white bowls. Coordinates stay behind the reaching forearms.
	var linen=[]
	for j in 21:
		var line=[]
		for i in 32:
			var u=i/31.
			var v=j/20.
			var height=.003+.001*sin(u*12.+v*37.)+.0012*cos(v*33.-u*26.)
			line.append(Vector3((u-.5)*.776+.01*sin(6.*v),height,(v-.5)*.635+.01*sin(9.*u)))
		linen.append(line)
	skin(linen,"c1ae89",CANVAS,false,false,true)
	for i in [0,-1]:
		cord(linen[i],.00176,HEMP,ROPE,4)
		for j in 32:
			var p=linen[i][j]
			var dz=-.023 if i==0 else .023
			rod(p,p+Vector3(.005*sin(j*2.654),-.002,dz+.005*cos(j)),.00174,BONE,ROPE,4)
	push(Vector3(-.483,.011,.112),Vector3(0.,.246,.0))
	for k in 3:fabric(UP*(.013*k),Vector3(.174,.014,.267),"5d7885" if k%2 else "a8baba",BURLAP,.014)
	pop()
	for j in 3:
		var p=Vector3(.409+.141*j,.002,-.225+.05*sin(j))
		jar(p,.063,.146+j*.033,["27555b","86412b","9a612f"][j],true,ENAMEL)
		ring(p+UP*(.146+j*.033)*.744,UP,.057,.0034,BRASS,METAL,16,5)
	var bowl=Vector3(-.437,.001,-.226)
	pan(bowl,.129,.058,CHINA,PORCELAIN,23)
	for j in 3:
		var p=bowl+_radial(j,.052)+UP*.053
		ball(p,Vector3(.049,.042,.047),"b6341e",FRUIT,14,.076)
		for k in 5:leaf(p+UP*.042,_radial(k,.027),.009,LEAVES[k],.009)
	for j in 6:
		var p=Vector3(.427+.017*j,.007,.159+.01*cos(j))
		var d=Vector3(.089,.01,-.191-.031*sin(j))
		wire(p,p+d*.383,.0064,"c3cca1",SILK)
		rod(p+d*.28,p+d,.0054,SCALLION[j%5],LEAF,8,.0024)
	var c=Vector3(.307,.001,.027)
	plate(c+UP*.013,Vector3(.074,.026,.028),.007,COBALT,CHINA)
	for j in [1.,-1.]:
		var p=c+UP*.032+X*.011*j
		rod(p-Z*.164,p+Z*.166,.0031,OAK,WOOD,8,.0052)
		for i in 3:ring(p+Z*(.123+.008*i),Z,.0052,.0011,GILT,METAL,8,4)
	for j in 4:
		var p=Vector3(-.087-j*.053,.006,-.364-.006*j)
		var d=Vector3(.186,.013,.054)
		rod(p,p+d*.177,.0054,FOREST,LEAF,6)
		cord([p+d*.171,p+d*.67+UP*.006,p+d],.0091,"ac2211",FRUIT,9,false,.002)

func _block():
	plate(UP*.026,Vector3(.614,.052,.436),.034,"bb8751",WOOD,5)
	for z in [-1.,1.]:
		wire(Vector3(-.249,.052,.197*z),Vector3(.249,.052,.197*z),.002,"795436",WOOD)
	for x in [-1.,1.]:
		wire(Vector3(.27*x,.052,-.175),Vector3(.27*x,.052,.175),.002,"795436",WOOD)
		arc(Vector3(.306*x,.029,.0),X*x*.041,Z*.087,-PI*.5,PI*.5,.0079,LEAD,METAL,13)
	for j in 42:
		var p=Vector3(rng.randf_range(-.202,.2),.052,-.08+rng.randf_range(-.061,.13))
		wire(p,p+Vector3(.02*sin(j),.0,.068+.051*cos(j)),.0004,"8b5938",WOOD,4)

func _hob():
	lathe(O,UP,[[0.,0.],[0.,.212],[.008,.219],[.073,.22],[.082,.213],[.082,.18],[.039,.163],[.028,.0]],"304744",ENAMEL,36)
	for y in [.026,.073]:ring(UP*y,UP,.218,.0043,"72634c",METAL,34,6)
	for i in 26:
		var a=TAU*i/26.
		push(Vector3(.217*sin(a),.05,.217*cos(a)),Vector3(.0,a,.0))
		plate(O,Vector3(.021,.019,.009),.005,"181817",METAL,2)
		pop()
	for i in 6:
		var a=TAU*i/6.
		push(O,Vector3(.0,a,.0))
		plate(Vector3(.0,.098,.171),Vector3(.021,.044,.103),.004,"262423",METAL)
		pop()
	var dial=Vector3(0,.048,.221)
	lathe(dial,Z,[[0.,.041],[.007,.041],[.009,.031],[.036,.026],[.038,.024],[.038,.0]],"282622",METAL,16)
	ticks(dial+Z*.009,Z,.039,13,.003,BONE)
	plate(dial+Z*.04,Vector3(.012,.042,.019),.006,"4e3531",LEATHER)
	for i in 31:
		var p=_radial(i,.138)
		lathe(p+UP*.037,UP,[[.0,.023],[.021,.016],[.056,.009],[.082,.001]],"fd8c31",COAL,7,.106)
		lathe(p+UP*.048,UP,[[.0,.021],[.018,.013],[.033,.0]],"458ae6",COAL,7)

func _pan(deep):
	var h=.156 if deep else .09
	lathe(O,UP,[[0.,0.],[.0,.166],[.006,.182],[h*.46,.192],[h*.867,.211],[h,.223],[h+.005,.223],[h+.01,.216],[h+.002,.211],[h*.473,.181],[.013,.161],[.011,.0]],"547577" if deep else "363439",ENAMEL if deep else METAL,42,.005)
	ring(UP*h,UP,.217,.0062,"867668",METAL,37,7)
	for j in [-1.,1.]:
		var p=X*j*.208+UP*h*.787
		arc(p,X*j*.094,Z*.074,-PI*.5,PI*.5,.011,"53412a",METAL,14)
		arc(p,X*j*.094,Z*.074,-PI*.19,PI*.19,.0174,HIDE,WOOD,13)
		for s in [1.,-1.]:
			var q=p+Z*s*.058
			rod(q-X*j*.016,q+X*j*.012,.014,LEAD,METAL,9)
			bolt(q+X*j*.009,X*j,.007)

func _china(bowl):
	var h=.097 if bowl else .052
	var rr=.194 if bowl else .23
	lathe(O,UP,[[.0,.0],[.0,.102],[.006,.109],[.011,.107],[.018,.144],[h*.651,rr*.944],[h*.982,rr],[h,rr],[h+.002,rr-.006],[h*.73,rr-.033],[.023,.124],[.022,.0]],PORCELAIN,CHINA,52,.006)
	for y in [.0,.006]:ring(UP*(h-y),UP,rr-.004-y*.67,.0019,COBALT,CHINA,49,5)
	ring(UP*.009,UP,.107,.0022,COBALT,CHINA,38,5)

func _cup():
	lathe(O,UP,[[0.,0.],[.0,.099],[.017,.142],[.021,.159],[.022,.158],[.014,.084],[.011,.0]],PORCELAIN,CHINA,34)
	ring(UP*.022,UP,.155,.0029,COBALT,CHINA,28,5)
	var c=UP*.012
	lathe(c,UP,[[.0,.0],[.0,.066],[.013,.071],[.041,.086],[.128,.106],[.148,.108],[.149,.107],[.147,.102],[.13,.1],[.036,.069],[.022,.0]],PORCELAIN,CHINA,39)
	for y in [.142,.147]:ring(c+UP*y,UP,.107,.0012,COBALT,CHINA,34,5)
	arc(c+X*.092+UP*.083,X*.062,UP*.047,-1.768,1.597,.0083,PORCELAIN,CHINA,21,7)

func _knife():
	# The cutting edge is the local origin, handle towards the player.
	var profile=[Vector3(.0,.088,-.111),Vector3(.0,.029,-.107),Vector3(.0,.011,-.096),Vector3(.0,.002,-.023),Vector3(.0,.001,.094),Vector3(.0,.026,.096),Vector3(.0,.089,.094)]
	for s in [-1.,1.]:
		var side=[]
		var top=[]
		for p in profile:
			side.append(p+X*s*(.0007+.0022*smoothstep(.0,.017,p.y)))
			top.append(Vector3(.003*s,.089,p.z))
		skin([side,top],SILVER,METAL,false,false,s<0.)
	ring(Vector3(.0,.069,-.077),X,.0069,.0014,FE,METAL,10,5)
	rod(Vector3(-.003,.069,-.077),Vector3(.003,.069,-.077),.0068,BLACK,METAL)
	var p=Vector3(.0,.071,.089)
	lathe(p,Z,[[.0,.017],[.014,.018],[.018,.014],[.154,.018],[.161,.021],[.168,.018],[.169,.0]],OAK,WOOD,15)
	for z in [.011,.148]:ring(p+Z*z,Z,.017,.0032,BRASS,METAL,12,5)

func _roller():
	loom(UP*.026,.47,.0,.026,MAPLE)

func _spatula(round):
	if round:pan(UP*.001,.062,.045,METAL,SILVER,23)
	else:
		var blade=[]
		for i in 7:
			var z=(i/6.-.5)*.113
			var row=[]
			for j in 8:
				var x=j/7.-.5
				row.append(Vector3(x*(.113-.336*z),.005+.016*(x*x+smoothstep(.0,.056,z)),z))
			blade.append(row)
		skin(blade,SILVER,METAL,false,false,true)
		cord(blade[0],.0014,FE,METAL,6)
	var p=Vector3(.0,.039 if round else .021,.053)
	var d=Vector3(.0,.692,.721)
	lathe(p,d,[[.0,.008],[.141,.0061],[.172,.009],[.19,.012]],LEAD,METAL,11)
	lathe(p+d*.155,d,[[.0,.012],[.008,.016],[.026,.014],[.124,.017],[.133,.016],[.139,.0]],PINE,WOOD,14)
	for u in [.17,.277]:ring(p+d*u,d,.016,.0021,BRASS,METAL,12,5)

func _chopsticks():
	for j in [-1.,1.]:
		var p=X*.017*j
		var d=Vector3(-j*.044,.675,.738).normalized()
		rod(p,p+d*.276,.0024,OAK,WOOD,9,.0061)
		for k in 4:ring(p+d*(.236+k*.006),d,.0063,.0011,BRASS,METAL,8,4)

func _scoop():
	var p=UP*.014
	lathe(p,Z,[[-.053,.0],[-.039,.027],[.0,.038],[.036,.023],[.044,.012],[.059,.009]],PINE,WOOD,13,.031,false,.23)
	var d=Vector3(.0,.636,.77)
	rod(p+Z*.036,p+Z*.036+d*.224,.0088,OAK,WOOD,10,.011)
