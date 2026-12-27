extends "res://tools/craft29_work.gd"

func build():
	match id:
		2:_mill()
		8:_tea()
		12:_broth()
		19:_bags()
		21:_mortar()
		28:_cheese()
		30:_cap()
		41:_extract()
		44:_steamer()
		47:_bottle()
		51:_spruce()

func _mill():
	var c=Vector3(-.056,.0,.0)
	pan(c,.205,.058,WOOD,PINE)
	lathe(c,UP,[[.013,.0],[.014,.155],[.018,.16],[.079,.162],[.09,.159],[.09,.0]],"816f5b",ROCK,24,.035)
	var p=c+UP*.092
	burlap(Vector3(.213,.0,-.093),.059,.157,BONE)
	floor_pile(Vector3(.207,.012,.111),41,.063,.027,"c18e46",WAX,.008)
	motion("wind_y",p,1.)
	lathe(p,UP,[[.0,.0],[.0,.16],[.009,.161],[.067,.158],[.077,.152],[.079,.064],[.063,.047],[.014,.041],[.008,.0]],"aa9981",ROCK,28,.021)
	ring(p+UP*.029,UP,.161,.0081,FE,METAL,25,5)
	floor_pile(p+UP*.063,17,.044,.013,HEMP,WAX,.008)
	for j in 9:
		var a=j*TAU/9.
		var u=Vector3(cos(a),0,sin(a))
		var v=u.cross(UP)
		wire(p+u*.071+UP*.079,p+u*.133+v*.036+UP*.079,.0029,"756648",ROCK)
	var grip=p+X*.119+UP*.077
	rod(grip,grip+UP*.063,.013,BRASS,METAL,9)
	lathe(grip+UP*.041,UP,[[.0,.015],[.009,.018],[.074,.023],[.109,.021],[.115,.018],[.121,.0]],PINE,WOOD,11)
	result()
	reveal(.436)
	floor_pile(Vector3(-.037,.028,.169),21,.048,.017,"dcc99d",ROCK,.008)
	reveal(.873)
	burlap(Vector3(.201,0,.099),.067,.144,IVORY)
	reveal(1.)
	ticket(Vector3(.183,.003,.219),.036,BONE,.094)

func _tea():
	var c=Vector3(-.026,.0,.0)
	pan(c,.216,.069,WICKER,HEMP)
	jar(Vector3(.229,.0,-.109),.053,.134,"826847",false)
	motion("wind_y",c,.284)
	ring(c+UP*.043,UP,.171,.0067,PINE,WOOD,22,5)
	for j in 17:
		var x=(j-8)*.021
		var z=sqrt(.171*.171-x*x)
		wire(c+UP*.041+X*x-Z*z,c+UP*.041+X*x+Z*z,.0024,HEMP)
		wire(c+UP*.041+Z*x-X*z,c+UP*.041+Z*x+X*z,.0021,MAPLE)
	floor_pile(c+UP*.044,94,.15,.029,"4e6237",LEAF,.017)
	for i in 7:
		var a=i*2.39
		var p=c+Vector3(.111*sin(a),.061,.118*cos(a))
		sprig(p,Vector3(.058*sin(a*.819),.019,.052*cos(a)),HUE[i%6],3,.024)
	result()
	reveal(.491)
	burlap(Vector3(.231,.0,.128),.054,.118,BONE)
	reveal(1.)
	petal(Vector3(.221,.139,.126),.021,"e0ac4c")

func _broth():
	var c=Vector3(-.101,.0,.0)
	var tint="588887"
	lathe(c,UP,[[.0,.0],[.0,.107],[.013,.121],[.043,.133],[.164,.141],[.169,.143],[.17,.133],[.051,.124],[.022,.098],[.019,.0]],tint,ENAMEL,26,.019)
	ring(c+UP*.168,UP,.139,.0074,IVORY,ENAMEL,26,7)
	for side in [-1.,1.]:
		var p=c+X*.128*side+UP*.123
		arc(p,X*.058*side,Z*.061,-PI*.5,PI*.5,.009,FE,METAL,14,5)
		var bowl=Vector3(.178,.0,.117*side)
		_soup_bowl(bowl)
	var steam=c+UP*.139
	rod(steam-UP*.02,steam,.129,"bf7738",WATER,25)
	for j in 17:
		var p=steam+Vector3(.104*cos(j*2.43),.001,.101*sin(j*2.43))
		ball(p,Vector3(.013,.008,.024),["c06a38","789447","e5b877","798948"][j%4],WAX,7,.123)
	var spoon=steam+X*.071
	motion("serve",spoon)
	pan(spoon-UP*.022,.05,.049,METAL,SILVER,16)
	rod(spoon-UP*.009,spoon+UP*.014,.044,"bf7738",50,16)
	var tail=spoon+Vector3(.069,.103,-.043)
	rod(spoon-Z*.043+UP*.018,tail,.0078,SILVER,METAL,8)
	rod(tail,tail+Vector3(.024,.073,-.042),.015,PINE,WOOD,11)
	ring(tail+(Vector3(.024,.073,-.042)*.848),Vector3(.024,.073,-.042).normalized(),.015,.0027,BRASS,METAL,12,5)
	result()
	for side in [-1.,1.]:
		var q=Vector3(.178,.073,.117*side)
		layer=.5 if side>0. else .0
		reveal(layer+.208)
		var start=positions.size()
		rod(q-UP*.008,q,.079,"c8874a",48,21)
		for n in range(start,positions.size()):
			var local=positions[n]-q
			coords[n]=Vector2(local.x,local.z)
		lathe(q+X*.016,UP,[[-.052,.007],[-.032,.006],[.014,.005],[.042,.0058],[.082,.007],[.103,.008]],"bf783a",49,8,.076)
		reveal(layer+.334)
		layer=.0
		for j in 6:
			var p=q+Vector3(.053*cos(j*2.43),.0,.047*sin(j*2.43))
			leaf(p,Vector3(.016,.003,.015),.013,"597a46",.004)
			bead(p+X*.011,.007,"d39464",WAX)

func _soup_bowl(c):
	lathe(c,UP,[[.0,.0],[.0,.051],[.01,.053],[.018,.067],[.04,.078],[.081,.089],[.084,.089],[.084,.082],[.049,.074],[.021,.055],[.017,.0]],IVORY,ENAMEL,19,.012)
	ring(c+UP*.081,UP,.086,.0031,"4a7795",ENAMEL,18,5)
	ring(c+UP*.012,UP,.052,.0034,"4a7795",ENAMEL,15,5)

func _bags():
	var c=Vector3(-.112,.0,-.031)
	pan(c,.162,.061,WICKER,HEMP)
	floor_pile(c+UP*.026,68,.129,.023,"576d44",LEAF,.0137)
	for j in 9:
		var p=c+Vector3(.088*cos(j*2.91),.048,.087*sin(j*2.91))
		arc(p,X*.027,Z*.021,.09,3.89,.0048,"cf733e",WAX,9,5)
	fabric(Vector3(.162,.013,-.059),Vector3(.178,.011,.143),CLOTH,CANVAS)
	burlap(Vector3(.139,0,.103),.048,.123,BONE)
	var p=Vector3(-.183,.029,.133)
	motion("pass",p,.162)
	plate(p,Vector3(.156,.024,.079),.014,MAPLE,WOOD)
	twine(p+UP*.017-X*.052,.018,9,.0046,BONE,ROPE,X)
	result()
	reveal(.496)
	burlap(Vector3(.233,.0,.079),.044,.094,CLOTH)
	reveal(1.)
	ticket(Vector3(.167,.033,-.081),-.047,BONE,.101)

func _mortar():
	var c=Vector3(-.021,0,.0)
	lathe(c,UP,[[.0,.0],[.0,.086],[.011,.091],[.026,.088],[.039,.103],[.096,.133],[.154,.148],[.168,.146],[.176,.134],[.172,.123],[.147,.121],[.121,.113],[.067,.089],[.049,.051],[.045,.0]],"877d66",ROCK,25,.014)
	ring(c+UP*.032,UP,.097,.0049,BRASS,METAL,19,5)
	ring(c+UP*.158,UP,.147,.0047,"b8aa81",ROCK,23,5)
	floor_pile(c+UP*.092,57,.09,.036,"6c814f",LEAF,.014)
	for j in 4:
		sprig(c+X*.024*j+UP*.087,Vector3(.094,.108,-.093+sin(j*2.41)*.091),HUE[(j+3)%6],4,.031)
	var jar0=Vector3(.214,.0,.074)
	jar(jar0,.068,.151,"528573",false)
	var p=c+UP*.096
	motion("wind_y",p,.939)
	var handle=Vector3(.109,.191,.051)
	lathe(p+X*.021,handle,[[-.027,.0],[-.017,.031],[.004,.042],[.023,.038],[.039,.024],[.063,.022],[.198,.026],[.219,.033],[.236,.031],[.247,.0]],"a19474",ROCK,16,.019)
	ring(p+X*.021+handle.normalized()*.19,handle,.027,.0044,HEMP,ROPE,13,5)
	result()
	reveal(.471)
	rod(jar0+UP*.143,jar0+UP*.167,.047,MAPLE,WOOD,13)
	reveal(.952)
	knot(jar0+UP*.133,UP,CLOTH,.0044,.042)
	reveal(1.)
	petal(jar0+UP*.172,.034,"bd8242")

func _cheese():
	var c=Vector3(-.039,.0,.0)
	board(c+UP*.012,.453,.396)
	var hub=c+UP*.167
	for s in [-1.,1.]:
		var d=hub+X*.193*s
		plate(d-UP*.071,Vector3(.038,.144,.092),.006,OAK,WOOD)
		rod(d-X*.021,d+X*.022,.033,BRASS,METAL,11)
		bolt(d+X*.023*s,X*s)
	motion("flip",hub,1.)
	rod(hub-X*.22,hub+X*.23,.011,PINE,WOOD,10)
	lathe(hub,UP,[[-.053,.0],[-.053,.104],[-.048,.122],[-.037,.127],[.032,.126],[.046,.118],[.052,.101],[.053,.0]],"e5b66c",WAX,24,.027)
	ring(hub,UP,.127,.008,"ba623d",WAX,22,5)
	for s in [-1.,1.]:
		var side=hub+UP*.052*s
		for j in 9:
			var theta=2.41*j
			var p=side+Vector3(.081*cos(theta),.0,.078*sin(theta))*.967*sqrt((j+1)/9.)
			rod(p,p+UP*.0017*s,.006+.003*cos(j*3.6),"b98a4f",WAX,9)
		ring(side,UP,.094,.0029,BRASS,WAX,17,4)
	turn_handle(hub+X*.231,X)
	result()
	reveal(.477)
	sprig(Vector3(-.139,.026,.14),Vector3(.106,.019,.017),FOREST,3,.022)
	reveal(1.)
	ticket(Vector3(.201,.002,.169),.176,IVORY,.109)

func _comb(c,w=.307,h=.17):
	var data=[]
	for j in 4:
		var row=[]
		for i in 6:
			var v=Vector3(w*(i/5.-.5),h*(j/3.-.5),.009+.003*sin(i*7.26+j))
			row.append(c+v)
		data.append(row)
	skin(data,"d69431",COMB,false)
	for side in [-1.,1.]:
		plate(c+X*w*.5*side,Vector3(.02,h+.021,.034),.003,PINE,WOOD)
		plate(c+UP*h*.5*side,Vector3(w+.039,.021,.038),.004,MAPLE,WOOD)
		for e in [-1.,1.]:bolt(c+Vector3(side*w*.49,e*h*.5,.019),Z,.004,.003,LEAD)

func _cap():
	var center=Vector3(-.053,.158,-.02)
	_comb(center,.339,.201)
	for s in [-1.,1.]:
		var p=Vector3(-.053+.174*s,.025,-.024)
		plate(p,Vector3(.039,.05,.226),.009,OAK,WOOD)
	var tray=Vector3(-.026,.0,.119)
	plate(tray+UP*.016,Vector3(.298,.031,.129),.008,TEAL,ENAMEL)
	jar(Vector3(.228,.0,-.096),.062,.152,"b5722f",false,HONEY)
	var p=center-X*.14+Z*.024
	motion("pass",p,.283)
	plate(p,Vector3(.014,.193,.009),.003,SILVER,METAL)
	rod(p+UP*.089,p+UP*.091+Z*.056,.008,BRASS,METAL)
	rod(p+UP*.09+Z*.031,p+UP*.09+Z*.119,.018,OAK,WOOD)
	result()
	for j in 3:
		reveal((j+.918)/4.)
		var q=tray+X*.078*(j-1)+UP*.049
		plate(q,Vector3(.071,.036,.083),.005,"e4a949",HONEY)
		for i in 6:bead(q+Vector3(.019*cos(i*2.46),.022,.016*sin(i*2.46)),.008,"ecbe68",WAX)
	reveal(1.)
	rod(Vector3(.228,.14,-.096),Vector3(.228,.16,-.096),.041,OAK,WOOD,16)

func _extract():
	var c=Vector3(-.067,0,-.032)
	# Open hand extractor with a suspended rotor in a rolled steel tub.
	lathe(c,UP,[[.0,.0],[.0,.129],[.011,.143],[.198,.144],[.207,.148],[.208,.139],[.019,.135],[.019,.0]],"9c8871",METAL,26,.017)
	for h in [.013,.081,.207]:ring(c+UP*h,UP,.144,.0067,BRASS,METAL,25,5)
	var cross0=c+UP*.219
	plate(cross0,Vector3(.337,.021,.036),.006,LEAD,METAL)
	for edge in [-1.,1.]:bolt(cross0+X*.147*edge+UP*.013)
	var tap=c+X*.138+UP*.047
	rod(tap,tap+X*.106,.019,BRASS,METAL,12)
	rod(tap+X*.068,tap+X*.068+UP*.037,.012,BRASS,METAL,10)
	plate(tap+Vector3(.068,.04,.0),Vector3(.016,.012,.059),.004,SCARLET,METAL)
	var vessel=Vector3(.212,.0,.102)
	jar(vessel,.067,.142,"cb8a2b",false,HONEY)
	motion("wind_y",c,1.)
	rod(c+UP*.019,c+UP*.268,.0115,BRASS,METAL,10)
	for s in [-1.,1.]:
		_comb(c+UP*.119+Z*.067*s,.148,.142)
		wire(c+UP*.029,c+UP*.03+Z*.076*s,.006,FE,METAL)
	turn_handle(c+UP*.266)
	result()
	reveal(.923)
	rod(vessel+UP*.137,vessel+UP*.153,.051,BRASS,METAL,16)
	reveal(.484)
	knot(vessel+UP*.121,UP,BONE,.0034,.041)
	reveal(1.)
	ticket(Vector3(.174,.002,-.152),-.067,IVORY,.141)

func _steamer():
	var c=Vector3(-.077,.0,.0)
	lathe(c,UP,[[.0,.0],[.0,.116],[.018,.119],[.04,.138],[.067,.159],[.087,.163],[.089,.153],[.071,.134],[.059,.0]],"56666b",ENAMEL,24)
	ring(c+UP*.086,UP,.162,.0073,IVORY,ENAMEL,21,5)
	for s in [-1.,1.]:
		var p=c+X*.151*s+UP*.076
		arc(p,X*.061*s,Z*.064,-PI*.5,PI*.5,.0085,FE,METAL,13,6)
	lathe(c,UP,[[.079,.146],[.09,.148],[.191,.143],[.198,.133],[.173,.129],[.087,.123],[.086,.0]],MAPLE,WICKER,24,.031)
	for h in [.096,.106,.177,.189]:ring(c+UP*h,UP,.144,.0048,OAK,ROPE,23,5)
	floor_pile(c+UP*.158,71,.103,.027,"637445",LEAF,.013)
	for i in 5:
		var p=c+Vector3(.061*cos(i*2.39),.19,.071*sin(i*2.39))
		petal(p,.027,"f6da9a")
	for side in [-1.,1.]:_soup_bowl(Vector3(.194,.0,.103*side))
	var lid=c+UP*.201
	motion("raise",lid,.107)
	lathe(lid,UP,[[.0,.139],[.021,.147],[.029,.13],[.041,.094],[.046,.0]],MAPLE,WICKER,21,.037)
	ring(lid+UP*.021,UP,.145,.0048,HEMP,ROPE,18,5)
	arc(lid+UP*.042,X*.047,UP*.036,.0,PI,.0078,OAK,WOOD,12,5)
	result()
	for side in [-1.,1.]:
		reveal(.436 if side<0. else .874)
		var q=Vector3(.194,.067,.103*side)
		rod(q-UP*.013,q,.077,"937532",WATER,18)
		reveal(.501 if side<0. else 1.)
		leaf(q,Vector3(.031,.006,.022),.016,FOREST,.006)

func _bottle():
	var c=Vector3(-.139,.0,-.046)
	lathe(c,UP,[[.0,.0],[.0,.124],[.022,.138],[.097,.126],[.173,.128],[.194,.141],[.203,.129],[.197,.121],[.094,.113],[.036,.0]],"a95e27",HONEY,21,.018)
	ring(c+UP*.034,UP,.134,.0078,BRASS,METAL,18,5)
	rod(c+UP*.129,c+UP*.154,.118,"d78929",HONEY,22)
	jar(Vector3(.151,.0,-.114),.073,.168,"b86c24",true,HONEY)
	var vessel=Vector3(.097,.0,.084)
	jar(vessel,.072,.166,"c47d2f",false,HONEY)
	lathe(vessel+UP*.073,UP,[[-.031,.073],[.031,.073]],"f0dfb5",PAPER,16)
	petal(Vector3(.101,.061,.158),.028,"e2b254")
	var p=vessel+UP*.164
	motion("wind_y",p,1.)
	rod(p,p+UP*.023,.057,BRASS,METAL,18)
	radial(p+UP*.011,UP,.058,.052,.0028,22,FE,METAL)
	ball(p+UP*.028,Vector3(.021,.014,.021),OAK,WOOD,11)
	result()
	reveal(.488)
	knot(vessel+UP*.147,UP,BONE,.0033,.046)
	reveal(1.)
	ticket(Vector3(.231,.002,.149),.167)

func _spruce():
	var c=Vector3(-.013,.045,.0)
	board(UP*.011,.582,.341)
	for j in 8:
		var stem=c+Vector3(-.217+.034*sin(j*2.934),.019+.011*cos(j*2.1),.017*(j-3.5))
		var d=Vector3(.419+.079*sin(j*2.47),.027+.011*sin(j*2.82),.04*cos(j*4.21))
		wire(stem,stem+d,.0042,OAK,WOOD)
		for i in 15:
			var q=stem+d*(.36+.611*i/15.)
			var t=i*2.39
			var v=Vector3(.041+.022*cos(i*2.1),.033*cos(t),.051*sin(t))
			for k in [-1.,1.]:
				var dir=v+Vector3(.013,.017*k,.022*k*sin(i*2.111))
				leaf(q,dir,.009,HUE[(j+i)%6],.005)
	twine(Vector3(-.173,.012,.197),.047,4,.0063,HEMP)
	var p=c-X*.181+UP*.008
	motion("pass",p,.177)
	for i in 4:ring(p+X*.0073*i,X,.078,.0043,CLOTH,ROPE,15,5,.522)
	result()
	reveal(.874)
	knot(c+Z*.076+UP*.023,X,HEMP,.0031,.012)
	reveal(1.)
	ticket(Vector3(.073,.002,.222),.214,IVORY,.106)
