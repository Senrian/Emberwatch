extends "res://tools/craft29_work.gd"
# Hand jigs have a fixed cheek and a pivoting arm. At impact the face meets
# the workpiece, then the spring returns the arm to its rest.
func build():
	match id:
		9,46:_quarry()
		10:_plane()
		16:_breech()
		20:_core()
		24:_rake()
		29:_sheave()
		33:_nozzle()
		36:_anvil()
		38:_amber()
		43:_shoe()
		53:_post()
		56:_axle()
		101:_fog()

func _press(face,small=false,r=.027):
	var len=.153 if small else .182
	var pivot=face-Z*len+UP*.043
	var foot=pivot-UP*(pivot.y-.001)
	plate(foot+UP*.009,Vector3(.169,.019,.088),.009,FE,METAL)
	for s in [-1.,1.]:
		var pin=foot+X*.044*s
		plate(pin+UP*.5*pivot.y,Vector3(.025,pivot.y,.039),.006,LEAD,METAL)
		rod(pin+UP*pivot.y-X*.016,pin+UP*pivot.y+X*.016,.029,BRASS,METAL,11)
		bolt(foot+UP*.018+X*.068*s)
	rod(pivot-X*.071,pivot+X*.071,.011,FE,METAL,11)
	for s in [-1.,1.]:
		bolt(pivot+X*.071*s,X*s,.013)
	helix(pivot-X*.029,X,.02,.053,5,SILVER,.0033)
	_debris(face)
	motion("strike",pivot,.391 if small else .462)
	lathe(pivot,Z,[[-.021,.012],[-.007,.019],[.008,.013],[len*.66,.012],[len*.91,.016],[len+.021,.013],[len+.052,.012],[len+.086,.018],[len+.112,.016],[len+.118,.0]],PINE,WOOD,10)
	lathe(face,UP,[[0.,.0],[0.,r*.874],[.006,r],[.025,r],[.032,r*.826],[.064,r*.826],[.076,r*.952],[.083,r*.914],[.083,0.]],LEAD if not small else COPPER,METAL,10)
	ring(face+UP*.008,UP,r,.0033,SILVER,METAL,11,4)
	ring(face+UP*.063,UP,r*.856,.0037,BRASS,METAL,11,4)
	var axle=pivot+Z*(len+.085)
	rod(axle-X*.022,axle+X*.091,.0118,LEAD,METAL,10)
	rod(axle-X*.018,axle+X*.018,.023,BRASS,METAL,10)
	bolt(axle-X*.02,-X,.013,.004)
	lathe(axle,X,[[.068,.011],[.071,.022],[.078,.023],[.091,.017],[.14,.018],[.186,.019],[.195,.023],[.201,.021],[.207,.0]],HIDE,WOOD,12)
	for j in 4:ring(axle+X*(.094+.024*j),X,.0184,.0021,HEMP,ROPE,11,4)
	result()

func _debris(c):
	var hot=id in [36,53]
	var ice=id==33
	var material=SPARK if hot else (SHARD if ice else FLAKE)
	var shade=Color("f28f39" if hot else ("bde5f1" if ice else "ad9884"))
	for j in 27 if hot else 12:
		var index=positions.size()
		for point in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			positions.append(basis*(c+UP*.002))
			normals.append(UP)
			colors.append(shade)
			tags.append(Vector2(material,float(j)))
			coords.append(point)
		indices.append_array(PackedInt32Array([index,index+1,index+2,index,index+2,index+3]))

func _shavings(c,stages=0):
	for i in 11:
		if stages>0:reveal((.841+floorf(i*stages/11.))/stages)
		var p=c+Vector3(.141*sin(i*2.386),.011,.061*cos(i*1.377))
		push(p,Vector3(.03,i*.739,.088))
		var path=[]
		for j in 17:
			var a=TAU*j/11.
			var r=.013-.006*j/16.
			path.append(Vector3(.012*j/16.,cos(a)*r,sin(a)*r))
		var other=[]
		for q in path:other.append(q+X*.008)
		skin([path,other],MAPLE if i%2 else "dab17c",WOOD,false)
		pop()

func _quarry():
	var wind=id==46
	var c=Vector3(.022,.0,.069)
	var tint="7c6d66" if wind else "878177"
	var key=[]
	for data in [[.0,.693,.793],[.014,.746,.87],[.097,.952,.991],[.119,.966,1.],[.133,.921,.879],[.134,.0,.0]]:
		var row=[]
		for i in 24:
			var a=TAU*i/24.
			var x=signed_root(cos(a))*.172*data[1]
			var z=signed_root(sin(a))*.106*data[2]
			row.append(c+Vector3(x,data[0]+rng.randf_range(-.004,.004),-z))
		key.append(row)
	skin(key,tint,ROCK)
	for s in [-1.,1.]:
		var p=c+X*.171*s
		plate(p+UP*.029,Vector3(.037,.059,.157),.007,OAK,WOOD)
		for e in [-1.,1.]:bolt(p+Z*.051*e+UP*.059,UP,.008)
	floor_pile(Vector3(-.221,.012,.087),22,.069,.021,"9c8b78",ROCK,.0121)
	var tip=c+UP*.132
	lathe(tip,UP,[[0.,.002],[.037,.009],[.093,.011],[.099,.018],[.108,.018],[.109,.0]],FE,METAL,7)
	ring(tip+UP*.069,UP,.011,.0034,BRASS,METAL,9,4)
	for side in [-1.,1.]:
		var p=tip+X*.166*side-UP*.073
		wire(p,tip+UP*.051,.0066,SILVER,METAL,7)
	_press(tip+UP*.109,true,.024)
	if wind:
		for j in 3:
			reveal((j+.852)/3.)
			var path=[]
			for i in 23:
				var u=i/22.
				var p=tip+Vector3((u-.5)*.236,.004,(j-1)*.032+.026*cos(9.*u))
				path.append(p)
			cord(path,.0039,GILT,METAL,6)
	else:
		for s in [-1.,1.]:
			reveal(.296 if s<0. else .618)
			var p=c+X*.138*s+UP*.139
			wire(p-Z*.068,p+Z*.064,.0049,"b29672",ROCK)
			floor_pile(c+X*.181*s+Z*.142+UP*.009,9,.036,.009,tint,ROCK,.008,3)

func signed_root(x):
	return signf(x)*pow(absf(x),.417)

func _plane():
	var bed=Vector3(.0,.031,.0)
	plate(bed,Vector3(.673,.062,.213),.006,"bb8a57",WOOD,2)
	for s in [-1.,1.]:
		var c=bed+X*.298*s
		plate(c+UP*.009,Vector3(.026,.076,.316),.007,OAK,WOOD)
		for e in [-1.,1.]:bolt(c+UP*.047+Z*.131*e)
	_shavings(Vector3(-.112,.0,-.189))
	var p=bed+UP*.032-X*.169
	motion("pass",p,.337)
	plate(p+UP*.016,Vector3(.197,.032,.096),.013,FE,METAL)
	plate(p+UP*.042,Vector3(.187,.046,.078),.011,PINE,WOOD)
	plank(p-UP*.002+X*.027,p+UP*.104-X*.048,.059,.009,LEAD,METAL)
	var h=p+X*.061+UP*.064
	rod(h,h+UP*.024,.014,BRASS,METAL)
	bead(h+UP*.028,.023,OAK,WOOD,11)
	var handle=p+Vector3(-.064,.066,0)
	arc(handle,X*.033,UP*.061,-.017,PI,.011,OAK,WOOD,14,7)
	ring(handle+Z*.029,Z,.012,.0049,GILT,METAL,8,4)
	result()
	_shavings(Vector3(.102,0,.198),11)
	reveal(1.)
	ticket(Vector3(-.186,.065,.016),.069,"d3b687",.101)

func _breech():
	var hub=Vector3(-.037,.129,.053)
	board()
	for s in [-1.,1.]:
		plate(hub+X*.121*s-UP*.068,Vector3(.038,.074,.188),.006,FE,METAL)
		plate(hub+X*.111*s-UP*.024,Vector3(.056,.043,.185),.005,"445453",METAL)
	lathe(hub-X*.181,X,[[.0,.0],[.0,.096],[.033,.096],[.043,.074],[.114,.073],[.12,.089],[.249,.089],[.261,.079],[.287,.077],[.289,.096],[.349,.096],[.353,.087],[.353,.047],[.276,.047],[.274,.004]],"946039",METAL,18)
	for j in [.009,.046,.128,.166,.228,.282,.346]:
		ring(hub+X*(j-.181),X,.096 if j<.034 or j>.285 else .086,.0067,BRASS,METAL,17,5)
	for s in [-1.,1.]:
		var p=hub+X*.174*s
		radial(p,X,.078,.068,.0051,11,SILVER,METAL)
	var stamp=hub+UP*.088
	rod(stamp,stamp+UP*.023,.021,BRASS,METAL,8)
	_press(stamp+UP*.023,true)
	reveal(.637)
	ticks(hub+UP*.081,UP,.039,16,.008,GILT)
	reveal(1.)
	ticket(Vector3(.221,.026,.107),.221)

func _core():
	var c=Vector3(-.018,.098,.013)
	for s in [-1.,1.]:
		var p=c+X*.159*s
		plate(p-UP*.076,Vector3(.054,.043,.183),.007,FOREST,METAL)
		arc(p,Z*.069,UP*.069,PI,TAU,.012,SILVER,METAL,16,6)
	lathe(c-X*.25,X,[[.0,.0],[.0,.057],[.019,.066],[.429,.066],[.468,.061],[.503,.053],[.507,.0]],"92bed3",ICE,19,.031)
	for j in 8:
		var p=c+X*(-.203+j*.054)
		ring(p,X,.066,.0028,"b7e0eb",ICE,17,4)
		for i in 4:
			var a=TAU*(.029*i+.07*j)
			bead(p+(Z*cos(a)+UP*sin(a))*.066,.0047,"d7e9ed",ICE)
	rod(c-X*.269,c-X*.237,.081,LEAD,METAL,15)
	var lid=c+X*.309
	motion("pass",lid,-.063)
	rod(lid,lid+X*.024,.084,trim,METAL,15)
	bolt(lid+X*.023,X,.029)
	ring(lid+X*.011,X,.082,.006,SILVER,METAL,16,5)
	result()
	for j in [-1.,1.]:
		reveal(.224 if j<0. else .464)
		ring(c+X*.065*j,X,.067,.0038,BRASS,METAL,17,6)
	reveal(.712)
	lathe(c,X,[[-.053,.067],[.051,.067]],IVORY,STAMP,19)
	reveal(1.)
	ticket(Vector3(.094,.002,.173),.182,CLOTH,.149)

func _rake():
	var c=Vector3(-.034,.021,.073)
	plate(c,Vector3(.513,.041,.043),.008,LEAD,METAL)
	for j in 11:
		var p=c+X*((j-5)*.046)
		rod(p,p+Z*.106,.0124,FE,METAL,6,.0073)
		wire(p+Z*.106,p+Z*.13-UP*.015,.0069,LEAD,METAL)
		bolt(p+UP*.022,UP,.0075)
	lathe(c,-Z,[[.0,.021],[.021,.031],[.087,.026],[.097,.023],[.281,.021],[.293,.016],[.294,.0]],PINE,WOOD,13)
	rod(c-Z*.016,c-Z*.089,.032,COPPER,METAL,11,.026)
	_shavings(Vector3(.061,.0,-.149))
	var collar=c-Z*.114
	motion("slide",collar,-.133)
	lathe(collar,Z,[[-.032,.026],[-.026,.031],[.019,.032],[.034,.026],[.033,.02],[-.032,.02]],HIDE,LEATHER,14,.084,true)
	knot(collar,Z,HEMP,.003,.031)
	result()
	reveal(.643)
	knot(c-Z*.229,Z,BONE,.0031,.022)
	reveal(1.)
	bolt(c-Z*.057+UP*.029)

func _sheave():
	var c=Vector3(-.035,.157,.064)
	var foot=c-UP*.157
	plate(foot+UP*.019,Vector3(.351,.038,.224),.012,PINE,WOOD)
	plate(foot+UP*.088-Z*.044,Vector3(.086,.141,.035),.012,FE,METAL)
	lathe(c,Z,[[-.041,.013],[-.04,.113],[-.032,.121],[-.021,.102],[.004,.102],[.015,.119],[.024,.119],[.03,.108],[.031,.091],[.023,.074],[.023,.016]],"876041",METAL,23)
	radial(c+Z*.027,Z,.083,.036,.0067,8,BRASS,METAL)
	ring(c+Z*.032,Z,.088,.0047,BRASS,METAL,24,4)
	rod(c-Z*.069,c+Z*.051,.032,FE,METAL,11)
	bolt(c+Z*.051,Z,.026,.013)
	ring(c-Z*.01,Z,.112,.0088,HEMP,ROPE,22,6)
	for s in [-1.,1.]:wire(c+X*.114*s-Z*.01,c+X*.188*s-UP*.146-Z*.047,.0093,HEMP)
	_press(c+UP*.123,true,.017)
	reveal(.627)
	gauge(Vector3(.17,.04,.147),.037)
	reveal(1.)
	ticket(Vector3(.109,.004,-.133),.088)

func _nozzle():
	var c=Vector3(-.032,.089,.054)
	for s in [-1.,1.]:
		var p=c+X*.111*s
		plate(p-UP*.059,Vector3(.049,.059,.119),.007,FE,METAL)
		ring(p,X,.064,.009,LEAD,METAL,18,5)
	lathe(c-X*.221,X,[[.0,.0],[.0,.056],[.033,.056],[.037,.044],[.128,.044],[.144,.069],[.218,.069],[.227,.052],[.334,.052],[.41,.017],[.421,.017],[.427,.031],[.443,.031],[.443,.018],[.424,.018],[.413,.0]],SILVER,METAL,14)
	helix(c-X*.182,X,.046,.073,7,LEAD,.0037)
	for j in [-.212,-.077,.013,.138]:ring(c+X*j,X,.059,.006,BRASS,METAL,17,4)
	gauge(c+Z*.086+UP*.06,.04)
	_press(c+UP*.069,true,.018)
	floor_pile(Vector3(.133,.006,.184),19,.068,.017,"bed4e1",ICE,.013,3)
	reveal(1.)
	ticket(Vector3(-.134,.003,-.146),-.198)

func _anvil():
	# Waisted cast body, stepped heel and tapered round horn.
	var c=Vector3(-.011,.0,.06)
	var shell=[]
	for row in [[0.,.14,.098],[.018,.144,.102],[.026,.14,.102],[.04,.107,.074],[.079,.071,.046],[.119,.073,.049],[.157,.097,.063],[.164,.141,.068],[.18,.148,.069],[.201,.146,.068]]:
		var edge=[]
		for i in 24:
			var a=TAU*i/24.
			edge.append(c+Vector3(signf(cos(a))*pow(absf(cos(a)),.331)*row[1],row[0],-signf(sin(a))*pow(absf(sin(a)),.331)*row[2]))
		shell.append(edge)
	skin(shell,"555355",METAL)
	plate(c+UP*.201,Vector3(.308,.012,.139),.01,"7c8081",GRIND)
	lathe(c+Vector3(-.118,.158,0),-X,[[0.,.053],[.033,.054],[.069,.052],[.113,.038],[.164,.022],[.185,.008],[.186,.0]],"737373",METAL,16,.009,false,.771)
	plate(c+Vector3(.166,.18,0),Vector3(.089,.051,.115),.01,LEAD,METAL)
	rod(c+Vector3(.166,.2,.0),c+Vector3(.166,.207,.0),.021,BLACK,METAL,9)
	for s in [-1.,1.]:
		for e in [-1.,1.]:bolt(c+Vector3(s*.106,.026,e*.072),UP,.013)
	var nail=c+UP*.207
	# The left hand holds the cold end, clear of the hammer's arc.
	rod(nail-X*.057+UP*.009,nail+X*.104+UP*.009,.0095,"e36037",BURN,8,.0064)
	rod(nail,nail+UP*.024,.022,"fd7638",BURN,11)
	for s in [-1.,1.]:
		var p=nail+Vector3(-.051,.009,s*.013)
		var q=nail+Vector3(-.171,.019,0)
		var tail=nail+Vector3(-.317,.009,-s*.028)
		cord([p+X*.031,p,p-X*.029+Z*.008*s,q,tail],.0069,FE,METAL,7)
		rod(tail,tail.lerp(q,.433),.0091,HIDE,LEATHER,9)
	bolt(nail+Vector3(-.171,.021,0),UP,.011)
	var post=Vector3(-.286,.0,.063)
	rod(post,post+UP*.21,.011,FE,METAL)
	wire(post+UP*.21-Z*.049,post+UP*.21+Z*.049,.009,LEAD,METAL)
	_press(nail+UP*.024)
	for j in 3:
		reveal((j+.824)/3.)
		var p=Vector3(-.17+j*.033,.008,.193)
		rod(p,p+Vector3(.032+.012*sin(j),0,.089),.006,LEAD,METAL,6,.0016)
		rod(p,p+UP*.009,.013,FE,METAL,8)
	reveal(1.)
	ticket(Vector3(.203,.003,.226),.27)

func _amber():
	var c=Vector3(-.041,0,.011)
	pan(c,.208,.069,WOOD,PINE)
	rod(c+UP*.018,c+UP*.031,.183,"548485",WATER,24)
	jar(Vector3(.226,0,-.129),.055,.111,"407173",false,GLASS)
	var p=c+UP*.036
	motion("turn",p,.803)
	ring(p,UP,.146,.011,BRASS,METAL,26,6)
	for i in 19:
		var off=(i-9)*.016
		var d=sqrt(maxf(0.,.146*.146-off*off))
		wire(p+X*off-Z*d,p+X*off+Z*d,.0026,LEAD,METAL,4)
		wire(p+Z*off-X*d,p+Z*off+X*d,.0024,LEAD,METAL,4)
	for j in 31:
		var r=.125*sqrt(j/31.)
		var g=p+Vector3(r*cos(j*2.391),.012,r*sin(j*2.391))
		ball(g,Vector3(.018,.011,.014),"ce7222" if j%5 else "914f1a",HONEY,7,.327)
	result()
	reveal(.128)
	pan(Vector3(.24,0,.132),.089,.036,CERAMIC,TEAL,17)
	floor_pile(Vector3(.24,.022,.132),11,.051,.023,"df8925",HONEY,.018,4)

func _shoe():
	var c=Vector3(.0,.043,.051)
	var outline=[]
	for i in 42:
		var a=TAU*i/42.
		var x=.29*cos(a)
		var z=.127*sin(a)*(.923+.275*cos(a))
		var y=.096*pow(maxf(.0,x/.29),5.)
		outline.append(c+Vector3(x,y,z))
	cord(outline,.0149,PINE,WOOD,8,true)
	for i in range(3,20):
		var p=outline[i]
		var q=outline[42-i]
		wire(p,q,.0033,HEMP)
		wire(p,outline[43-i],.0028,BONE)
		if i%4==0:
			knot(p,X,BONE,.0031,.014)
			knot(q,X,BONE,.0031,.014)
	for s in [-1.,1.]:
		var p=c+Z*.121*s
		rod(p-UP*.042,p,.023,OAK,WOOD,8)
	var lintel=c+UP*.011
	plate(lintel,Vector3(.052,.021,.257),.006,MAPLE,WOOD)
	rod(lintel,lintel+UP*.027,.009,BRASS,METAL,7)
	_press(lintel+UP*.027,true,.019)
	_shavings(Vector3(.084,.0,-.139),3)
	reveal(.621)
	arc(c,Z*.073,UP*.081,0.,PI,.012,HIDE,LEATHER,14,6)
	reveal(1.)
	buckle(c+UP*.082)

func _post():
	var c=Vector3(.0,.057,.057)
	lathe(c-X*.29,X,[[.0,.0],[.0,.058],[.421,.058],[.516,.051],[.631,.001]],PINE,WOOD,15,.076)
	rod(c-X*.307,c-X*.286,.063,FE,METAL,13)
	for dx in [-.221,-.114,.0,.087]:
		var p=c+X*dx
		rod(p-X*.018,p+X*.019,.061,LEAD,METAL,15)
		for j in 5:
			var t=TAU*j/5.
			var d=UP*cos(t)+Z*sin(t)
			bolt(p+d*.061,d,.009,.006)
	for s in [-1.,1.]:
		plate(c+X*.164*s-UP*.047,Vector3(.043,.022,.172),.008,OAK,WOOD)
	var target=c+UP*.131*.533
	_press(target)
	floor_pile(Vector3(-.18,.013,.171),9,.05,.017,LEAD,METAL,.012,3)
	reveal(1.)
	ticket(Vector3(.136,.003,-.094),.17)

func _axle():
	var c=Vector3(.0,.107,.057)
	for s in [-1.,1.]:
		var p=c+X*.207*s
		plate(p-UP*.061,Vector3(.054,.094,.133),.008,OAK,WOOD)
		rod(p-X*.031,p+X*.031,.049,FE,METAL,14)
		ring(p+X*.029*s,X,.044,.007,BRASS,METAL,15,5)
	lathe(c-X*.279,X,[[.0,.0],[.001,.032],[.142,.032],[.149,.053],[.175,.057],[.197,.064],[.344,.064],[.371,.049],[.403,.046],[.41,.031],[.563,.031],[.57,.0]],PINE,WOOD,16,.013)
	for x in [-.071,-.04,.05,.07]:ring(c+X*x,X,.065,.0034,HEMP,ROPE,13,4)
	plate(c+UP*.069,Vector3(.094,.012,.083),.006,HIDE,LEATHER)
	_press(c+UP*.076,true,.024)
	_shavings(Vector3(.023,.006,.181),3)

func _fog():
	var c=Vector3(-.034,.119,.061)
	var tint="975a2a"
	lathe(c-X*.231,X,[[.0,.0],[.0,.089],[.024,.09],[.031,.054],[.142,.053],[.17,.068],[.209,.078],[.254,.077],[.326,.059],[.436,.051],[.44,.084],[.464,.084],[.464,.033],[.386,.034]],tint,METAL,17,.013)
	for s in [-1.,1.]:
		var p=c+X*.202*s
		plate(p-UP*.099,Vector3(.061,.041,.159),.009,FE,METAL)
		ring(p,X,.083,.0086,BRASS,METAL,15,5)
		for j in 8:
			var d=Z*cos(TAU*j/8.)+UP*sin(TAU*j/8.)
			bolt(p+X*.029*s+d*.071,X*s,.008,.008,FE)
		gauge(p+Z*.103,.037)
	lathe(c,Z,[[0.,.044],[.091,.043],[.096,.023],[.127,.023]],BRASS,METAL,14)
	wheel(c+Z*.123,Z,.076,SCARLET,5)
	rod(c+UP*.062,c+UP*.091,.029,LEAD,METAL,8)
	_press(c+UP*.091,true)
	reveal(.537)
	ring(Vector3(.218,.008,-.129),UP,.043,.0069,COPPER,METAL,16)
	reveal(1.)
	ticket(Vector3(.033,.004,-.188),-.147)
