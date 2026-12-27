extends "res://tools/craft29_work.gd"

func build():
	match id:
		1:_tack()
		6,45:_trauma()
		11,32:_pannier()
		14:_lifeline()
		23:_paper()
		27,40:_resist()
		31:_post()
		39:_runner()
		54:_hay()

func _tack():
	# Bent leather strip, folded back through a double brass buckle.
	var top=[]
	var bottom=[]
	for j in 8:
		var v=j/7.
		var a=[]
		var b=[]
		for i in 27:
			var u=i/26.
			var end=smoothstep(.75,1.,u)
			var p=Vector3((u-.5)*.571-end*.167,.009+.03*sin(PI*u)+.046*end,(v-.5)*.103)
			a.append(p+UP*.009)
			b.append(p)
		top.append(a)
		bottom.append(b)
	skin(top,HIDE,LEATHER,false,false,true)
	skin(bottom,OAK,LEATHER,false)
	for j in [0,-1]:
		skin([top[j],bottom[j]],"6c3222",LEATHER,false)
		cord(top[j],.0024,OAK,LEATHER)
	for i in 4:
		var p=top[3][2+2*i]+UP*.002
		ring(p,UP,.007,.002,BRASS,METAL,8,4)
		rod(p-UP*.002,p,.005,"281d16",LEATHER,7)
	buckle(Vector3(.183,.067,0),.074,.108)
	twine(Vector3(.232,.021,-.124),.081,3,.015,HIDE,LEATHER,UP,.006,.81)
	var wing=Vector3(-.151,.024,.139)
	plate(Vector3(.01,.013,.139),Vector3(.436,.024,.063),.009,PINE,WOOD)
	for s in [-1.,1.]:bolt(Vector3(.198*s,.024,.139))
	motion("weave",wing,.289)
	_thimble(wing)
	result()
	for j in [1,-2]:
		for i in range(0,26,2):
			reveal((.85+floorf(i*6./26.))/6.)
			wire(top[j][i]+UP*.001,top[j][i+1]+UP*.001,.0017,BONE)
	reveal(1.)
	knot(Vector3(.123,.067,-.036),X,CLOTH,.0027,.007)
	ticket(Vector3(-.16,.002,-.149),.117)

func _thimble(p):
	var shaft=p+UP*.041
	lathe(shaft,UP,[[-.04,.023],[-.036,.03],[-.031,.028],[.013,.026],[.018,.023],[.021,.014],[.022,.0]],BRASS,METAL,13)
	for j in 3:
		ring(p+UP*(.013+j*.012),UP,.028,.0028,OAK,LEATHER,11,5)
	wire(p+UP*.012,p+UP*.034-Z*.109,.0034,SILVER,METAL)

func _trauma():
	var orange=id==45
	var case_tint="b95732" if orange else "8e9c85"
	var c=Vector3(-.042,.032,.0)
	fabric(c,Vector3(.421,.058,.286),case_tint,BURLAP)
	for s in [-1.,1.]:
		var p=c+X*.148*s
		rod(p-Z*.096+UP*.052,p+Z*.097+UP*.052,.043,IVORY,BURLAP,15)
		ring(p+UP*.052+Z*.097,Z,.027,.006,BONE,ROPE,11,5)
		knot(p+UP*.052,Z,CLOTH,.0034,.043)
	for j in 3:
		var p=Vector3(-.123+j*.074,.094,-.044)
		rod(p-Z*.066,p+Z*.072,.026,CLOTH if j%2 else "bfc8b4",CANVAS,13)
		ring(p+Z*.053,Z,.026,.0031,HEMP,ROPE,11,4)
	jar(Vector3(.239,0,-.068),.062,.167,"96552c",true,GLASS)
	lathe(Vector3(.239,.084,-.068),UP,[[-.034,.063],[.033,.063]],IVORY,PAPER,16)
	plate(Vector3(.239,.082,-.003),Vector3(.026,.022,.006),.002,FOREST,CANVAS,2)
	ticket(Vector3(.221,.002,.151),.072,IVORY,.148)
	var cover=c+Z*.135+UP*.018
	motion("raise",cover,.016)
	fabric(c+UP*.126,Vector3(.414,.025,.254),case_tint,CANVAS)
	cord([c+Vector3(-.048,.137,-.128),c+Vector3(-.044,.153,-.17),c+Vector3(.064,.152,-.17),c+Vector3(.069,.134,-.128)],.009,OAK,LEATHER,6)
	result()
	for side in [-1.,1.]:
		reveal(.48 if side<0. else .73)
		band(c+X*.132*side+UP*.151,Vector3(.041,.007,.283),IVORY)
		buckle(c+X*.132*side+UP*.16+Z*.077)
	reveal(1.)
	ticket(c+UP*.167,.036,IVORY,.146,"467760")
	sprig(c+UP*.165-Z*.078,Vector3(.076,.013,-.047),FOREST,3,.019)

func _pannier():
	var medical=id==32
	var c=Vector3(-.026,0,-.012)
	var h=.174
	plate(c+UP*.078,Vector3(.426,.156,.302),.021,PINE,WOOD)
	plate(c+UP*.168,Vector3(.436,.023,.314),.014,OAK,WOOD)
	for j in 5:
		var p=c+X*(j-2)*.081+UP*.181
		plate(p,Vector3(.079,.009,.281),.004,PINE if j%2 else MAPLE,WOOD,1)
	for s in [-1.,1.]:
		for e in [-1.,1.]:
			var p=c+X*.202*s+Z*.146*e
			plate(p+UP*.084,Vector3(.036,.173,.039),.007,FE,METAL)
			for y in [.017,.149]:bolt(p+Z*.02*e+UP*y,Z*e,.007,.003,BRASS)
		var p=c+X*.215*s+UP*.099
		ring(p,X,.051,.0053,BRASS,METAL,12,5,.871)
		bolt(p+UP*.041,X*s,.012)
	plate(c+Z*.16+UP*.128,Vector3(.054,.066,.011),.003,BRASS,METAL)
	ring(c+Z*.169+UP*.105,Z,.019,.0042,FE,METAL,10,5)
	if medical:
		ticket(c+UP*.187,.223,IVORY,.097)
		motion("pass",c,.17)
		band(c-X*.101+UP*.192,Vector3(.043,.009,.31),SCARLET)
		result()
		reveal(.437)
		band(c-X*.151+UP*.192,Vector3(.043,.009,.31),SCARLET)
		for x in [.069,-.151]:
			reveal(.693 if x<0. else 1.)
			buckle(c+X*x+UP*.204+Z*.067)
			plate(c+Vector3(x,.093,.159),Vector3(.043,.186,.006),.003,SCARLET,CANVAS)
	else:
		pan(Vector3(.268,.0,.078),.062,.027,CERAMIC,TEAL)
		rod(Vector3(.268,.019,.078),Vector3(.268,.031,.078),.049,BLUSH,WAX,15)
		var p=c+UP*.185
		motion("wind_y",p,.412)
		var pad=p+X*.093
		lathe(pad,UP,[[0.,.0],[0.,.058],[.021,.063],[.029,.057],[.032,.026],[.065,.019],[.083,.032],[.097,.029],[.104,.0]],HIDE,LEATHER,14,.041)
		ring(pad+UP*.013,UP,.061,.0051,HEMP,ROPE,13,5)
		result()
		for s in [-1.,1.]:
			reveal(.477 if s<0. else .94)
			wire(c+Vector3(-.194,.189,.134*s),c+Vector3(.194,.189,.134*s),.0038,BLUSH,WAX,5)
		reveal(1.)
		ticket(c-X*.14+UP*.187,.121)

func _lifeline():
	var c=Vector3(-.046,.021,-.046)
	twine(c,.137,6,.016,"c76035",ROPE,UP,.0034,1.382)
	twine(c+UP*.014,.096,4,.015,IVORY,ROPE,UP,.012,1.38)
	for s in [-1.,1.]:
		var p=c+X*.223*s
		knot(p+UP*.059,UP,IVORY,.0078,.041)
	for j in 2:
		push(Vector3(.231,.01,-.094+.126*j),Vector3(0,-.41,0))
		var loop=[Vector3(-.038,0,-.05),Vector3(-.021,0,-.089),Vector3(.029,0,-.091),Vector3(.044,0,-.061),Vector3(.033,0,.063),Vector3(.006,0,.086),Vector3(-.024,0,.081),Vector3(-.039,0,.049)]
		cord(loop,.009,SILVER,METAL,8,true)
		rod(loop[0],loop[-1],.014,SCARLET if j==1 else BRASS,METAL,10)
		pop()
	var p=Vector3(-.203,.028,.162)
	rod(Vector3(-.281,.019,.162),Vector3(.216,.019,.162),.019,"ce7046",ROPE,11)
	motion("weave",p,.33)
	knot(p,X,BONE,.0041,.021)
	result()
	for i in 5:
		reveal((i+.85)/6.)
		ring(Vector3(.139-.016*i,.02,.162),X,.019,.0049,IVORY if i%2 else HEMP,ROPE,11,4)
	reveal(1.)
	knot(Vector3(.158,.024,.162),X,SCARLET,.0041,.021)
	ticket(Vector3(.121,.147,-.089),.233)

func _paper():
	plate(UP*.026,Vector3(.536,.052,.381),.013,OAK,WOOD)
	plate(UP*.053,Vector3(.507,.007,.351),.008,"bec1ae",WATER)
	var edge=UP*.057
	for s in [-1.,1.]:
		plate(edge+X*.268*s,Vector3(.019,.068,.385),.006,MAPLE,WOOD)
		plate(edge+Z*.19*s,Vector3(.537,.068,.019),.006,PINE,WOOD)
	motion("dip",edge,.096)
	for s in [-1.,1.]:
		plate(edge+X*.241*s,Vector3(.024,.021,.324),.005,MAPLE,WOOD)
		plate(edge+Z*.162*s,Vector3(.478,.023,.023),.005,MAPLE,WOOD)
		for e in [-1.,1.]:bolt(edge+Vector3(.233*s,.013,.156*e),UP,.005)
	for i in 31:
		var p=edge+X*((i-15)*.0156)
		wire(p-Z*.157,p+Z*.157,.0018,HEMP,ROPE,4)
	for j in 13:
		var p=edge+Z*((j-6)*.026)
		wire(p-X*.24,p+X*.24,.0023,MAPLE,WOOD,4)
	var sheet=[]
	for j in 10:
		var row=[]
		for i in 15:
			row.append(edge+Vector3((i-7)*.032,.005+.0013*cos(i*2.41+j),.032*(j-4.5)))
		sheet.append(row)
	skin(sheet,"e6dfc4",PAPER,false,false,true)
	result()
	reveal(.952)
	ticket(Vector3(.0,.075,.01),.042,"ede6c8",.26,"976838")
	reveal(1.)
	petal(Vector3(-.117,.079,.058),.027,"b14a3a")

func _resist():
	# Indigo and madder vats: the resist cloth folds into the liquid from
	# a balanced drying rod, visible through the centre of the frame.
	var red=id==27
	var color="9a3428" if red else "8e2f36"
	var vat=Vector3(-.042,0,.019)
	pail(vat,.188,.153,"6c4730","832e19" if red else "572135")
	for s in [-1.,1.]:
		var foot=vat+X*.222*s
		plate(foot+UP*.011,Vector3(.083,.022,.237),.01,OAK,WOOD)
		rod(foot,foot+UP*.354,.015,BRASS,METAL,9)
		rod(foot+UP*.348,foot+UP*.366,.024,FE,METAL,9)
		for e in [-1.,1.]:bolt(foot+Z*.092*e+UP*.022,UP,.008)
	var p=vat+UP*.216
	var stack0=Vector3(.254,.019,-.072)
	fabric(stack0,Vector3(.117,.022,.198),INK,TIE)
	fabric(stack0+UP*.038,Vector3(.132,.026,.179),"912d34" if red else "27568b",TIE)
	motion("dip",p,.107)
	loom(p,.514,0.,.013,MAPLE)
	for s in [-1.,1.]:
		rod(p+X*.221*s-UP*.022,p+X*.221*s+UP*.021,.026,FE,METAL,11)
		ring(p+X*.169*s,X,.014,.0048,BONE,ROPE,12,5)
	var folded=[]
	for j in 19:
		var v=j/18.
		var row=[]
		for i in 19:
			var u=i/18.
			var wave=cos(23.*u+v*1.634)+.43*sin(37.*u+1.3*v)
			var x=(u-.5)*.249
			var z=.021+(.016*wave+.024*v)*sin(v*2.216)
			var y=.008-.19*v+.006*v*sin(8.*u)
			row.append(p+Vector3(x,y,z))
		folded.append(row)
	layer=12.+float(id%7)
	skin(folded,color,TIE,false,false,true)
	layer=0.
	cord(folded[0],.0047,IVORY,THREAD,5)
	for i in [1,9,16]:
		ring(folded[0][i]-Vector3(.0,.005,.016),X,.019,.0034,HEMP,ROPE,9,5)
	result()
	reveal(.805)
	layer=4.
	fabric(stack0+UP*.074,Vector3(.137,.024,.189),color,TIE)
	layer=0.
	reveal(.923)
	band(stack0+UP*.097,Vector3(.02,.005,.195),HEMP)
	reveal(1.)
	ticket(stack0+UP*.107,.166,IVORY,.079)

func _post():
	var c=Vector3(-.026,.042,-.049)
	fabric(c,Vector3(.467,.064,.311),FOREST,BURLAP)
	fabric(c+Z*.043+UP*.049,Vector3(.435,.029,.184),"627865",BURLAP)
	for side in [-1.,1.]:
		var p=c+X*.139*side
		band(p+UP*.073,Vector3(.042,.007,.297),HIDE,LEATHER)
		buckle(p+UP*.082+Z*.099)
	var p=Vector3(-.177,.017,.179)
	plate(Vector3(0,.008,.179),Vector3(.443,.016,.062),.008,PINE,WOOD)
	ticket(Vector3(.275,.002,.014),-.317)
	motion("weave",p,.352)
	_thimble(p)
	result()
	for i in 18:
		reveal((.883+floorf(i/3.))/6.)
		var seam=c+Vector3(.192-i*.022,.059+.017*sin(i*PI/17.),.119)
		wire(seam,seam-X*.014+Z*.006,.0018,IVORY)
	reveal(.977)
	ticket(c+UP*.077,.025,IVORY,.18)
	reveal(1.)
	knot(c+X*.226+UP*.013+Z*.039,Z,HEMP,.0037,.013)

func _runner():
	var plank0=Vector3(-.032,0,-.036)
	var top=[]
	for j in 8:
		var row=[]
		for i in 24:
			var v=i/23.
			var u=j/7.
			var curl=maxf(.0,(v-.699)/.301)
			row.append(plank0+Vector3((v-.5)*.648-.063*pow(curl,3.),.029+.189*curl*curl,.121*(u-.5)))
		top.append(row)
	skin(top,PINE,WOOD,false,false,true)
	for j in [0,-1]:
		var bottom=[]
		var tread=[]
		for p in top[j]:
			bottom.append(p-UP*.026+X*.009)
			tread.append(p-UP*.028+X*.009)
		skin([top[j],bottom],MAPLE,WOOD,false,false,j==0)
		cord(tread,.0057,FE,METAL,6)
		cord(top[j],.0047,HEMP,ROPE,5)
	for i in [1,7,14,20]:bolt(top[3][i],UP,.009)
	var p=top[3][2]+UP*.006
	motion("weave",p,.366)
	plate(p+UP*.011,Vector3(.096,.022,.123),.006,OAK,WOOD)
	rod(p+UP*.021,p+UP*.046,.02,BRASS,METAL)
	ball(p+UP*.051,Vector3(.034,.022,.026),PINE,WOOD,10)
	result()
	for i in range(9,17,2):
		reveal((i-5.37)/12.)
		rod(top[0][i],top[-1][i+1],.0047,HEMP,ROPE,6)
	reveal(1.)
	var c=Vector3(-.166,.017,.136)
	twine(c,.064,4,.009,HEMP)

func _hay():
	var c=Vector3(-.026,0,-.027)
	var hues=["938a5c","b9af5c","ad984d","95904f","cab363"]
	lathe(c,UP,[[.0,.0],[.002,.137],[.024,.165],[.154,.181],[.156,.172],[.037,.146],[.026,.0]],HEMP,WICKER,26,.024,false,1.32)
	for j in 8:ring(c+UP*(.026+j*.018),UP,.166+j*.002,.0062,PINE if j%2 else MAPLE,ROPE,24,5,1.322)
	for j in 18:
		var a=TAU*j/18.
		var d=Vector3(1.323*cos(a),0,sin(a))
		wire(c+d*.156,c+d*.182+UP*.169,.0053,BONE)
	for i in 91:
		var a=i*2.372
		var r=.146*sqrt(i/91.)
		var q=c+Vector3(1.284*r*cos(a),.183-.037*(r/.146),r*sin(a))
		var d=Vector3(.058*sin(i*2.688),.057+.027*sin(i*1.433),.066*cos(i*5.411))
		leaf(q-d*.32,d,.017,hues[i%5],.009)
	var p=Vector3(-.159,.147,.102)
	motion("weave",p,.283)
	rod(p-X*.053,p+X*.079,.0083,MAPLE,WOOD)
	twine(p-X*.026,.012,7,.0044,BONE,ROPE,X)
	result()
	for n in [-1.,1.]:
		reveal(.312 if n<0. else .625)
		var a=c+X*.021*n
		cord([a+Z*.16+UP*.128,a+Z*.096+UP*.198,a+UP*.213,a-Z*.117+UP*.187,a-Z*.166+UP*.122],.008,HEMP)
	reveal(1.)
	knot(c+UP*.209,UP,CLOTH,.0064,.036)
