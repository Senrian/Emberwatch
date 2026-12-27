extends "res://tools/craft29_work.gd"

func build():
	match id:
		3:_astrolabe()
		5,15:_flame()
		13:_anemometer()
		18:_bands()
		22:_chart()
		25:_bell()
		34:_windsock()
		35,50,103:_lens()
		37:_ice_lamp()

func _star_disk(c,r):
	rod(c-UP*.031,c-UP*.017,r*1.086,OAK,WOOD,27)
	rod(c-UP*.022,c-UP*.006,r*1.046,BRASS,METAL,29)
	rod(c-UP*.011,c,r,INK,NAVY,32)
	ring(c,UP,r,.0058,GILT,METAL,29,5)
	for rr in [.329,.515,.718,.911]:ring(c+UP*.001,UP,r*rr,.00098,GILT,METAL,27,4)
	ticks(c+UP*.001,UP,r*.984,90,.008)
	for i in 41:
		var t=i*2.39
		var d=Vector3(cos(t),0,sin(t))
		var p=c+d*r*.832*sqrt(i/41.)
		bead(p+UP*.001,.0014+absf(sin(i*3.87))*.0019,IVORY,GLOW,6)
	for j in 12:
		var t=TAU*j/12.
		var d=Vector3(cos(t),0,sin(t))
		wire(c+d*r*.72+UP*.001,c+d*r*.909+UP*.001,.0017,GILT,METAL,4)
		if j%3==0:
			var p=c+d*r*.816+UP*.004
			arc(p,X*.009,Z*.009,.0,PI*1.586,.0013,IVORY,METAL,10,4)

func _dipper(c,scale0=1.,engrave=false):
	var map=[Vector2(-.111,-.034),Vector2(-.071,-.072),Vector2(-.041,-.063),Vector2(-.02,-.033),Vector2(.037,.006),Vector2(.032,.056),Vector2(-.011,.038)]
	var pts=[]
	for d in map:
		if engrave:reveal((.811+floorf(pts.size()*3./7.))/3.)
		var p=c+Vector3(d.x,0,d.y)*scale0
		bead(p,.0043,IVORY,GLOW,7)
		pts.append(p)
	pts.append(pts[3])
	if not engrave:
		cord(pts,.0015,GILT,METAL,5)
	else:
		for j in 7:
			reveal((.83+floorf(mini(j+1,6)*3./7.))/3.)
			wire(pts[j],pts[j+1],.0015,GILT,METAL,5)
		reveal(1.)

func _astrolabe():
	var c=Vector3(-.021,.034,.0)
	_star_disk(c,.202)
	_dipper(c+UP*.002,1.13)
	var arc0=c+UP*.018
	for s in [-1.,1.]:
		var hinge=arc0+X*.167*s
		rod(hinge-UP*.018,hinge+UP*.042,.013,BRASS,METAL,10)
		bolt(hinge+UP*.039)
	arc(arc0,X*.164,UP*.207,0.,PI,.0071,BRASS,METAL,25,7)
	for j in 19:
		var a=PI*j/18.
		var p=arc0+X*.164*cos(a)+UP*.207*sin(a)
		bead(p+Z*.006,.0026,IVORY,METAL)
	motion("wind_y",c,.288)
	var p=c+UP*.023
	ring(p,UP,.124,.005,BRASS,METAL,30,6)
	ring(p,UP,.046,.0043,GILT,METAL,18,5)
	radial(p,UP,.123,.012,.0048,5,BRASS,METAL)
	var axis=Vector3(.794,0,-.608)
	rod(p-axis*.145,p+axis*.143,.0069,GILT,METAL,8)
	for s in [-1.,1.]:
		var q=p+axis*.136*s
		rod(q,q+UP*.029,.0094,BRASS,METAL,9)
		ring(q+UP*.033,axis,.014,.0034,BRASS,METAL,10,5)
	bead(p+UP*.011,.014,GILT,METAL,11)
	result()
	reveal(.486)
	ticket(Vector3(.236,.002,.164),.291,IVORY,.121)
	reveal(1.)
	_dipper(Vector3(.257,.006,.162),.423)

func _flame():
	var watch=id==15
	var c=Vector3(-.047,.0,.0)
	var tint=HIDE if watch else COPPER
	lathe(c,UP,[[.0,.0],[.0,.117],[.009,.128],[.019,.131],[.029,.111],[.037,.103],[.079,.096],[.089,.079],[.097,.058],[.097,.0]],tint,METAL,22,.018)
	for h in [.022,.061,.083]:ring(c+UP*h,UP,.127-h*.406,.0049,BRASS,METAL,18,5)
	if watch:
		rod(c+UP*.089,c+UP*.237,.054,"f4d39b",WAX,19)
		for i in 6:
			var a=TAU*i/6.
			var p=c+Vector3(cos(a)*.053,.237,sin(a)*.053)
			rod(p,p-UP*(.038+.013*cos(i)),.0065,"ead4aa",WAX,7,.0037)
		wire(c+UP*.237,c+UP*.257,.0041,FE,ROPE)
		ball(c+UP*.268,Vector3(.013,.032,.013),"ffb652",LIGHT,10,.071)
	else:
		lathe(c,UP,[[.091,.061],[.113,.064],[.147,.072],[.211,.061],[.249,.043],[.283,.042],[.297,.051],[.299,.046],[.281,.038],[.151,.051],[.101,.044]],"ebbe7c",LIGHT,17,.018)
		for s in [-1.,1.]:
			cord([c+Vector3(.081*s,.052,0),c+Vector3(.106*s,.109,0),c+Vector3(.093*s,.257,0),c+Vector3(.047*s,.296,0)],.0086,tint,METAL,7)
		lathe(c,UP,[[.286,.069],[.297,.076],[.314,.043],[.334,.041],[.337,.0]],tint,METAL,16)
		ring(c+UP*.091,UP,.085,.0079,BRASS,METAL,17,5)
		arc(c+UP*.252,X*.102,UP*.147,.263,PI-.263,.0042,BRASS,METAL,17,5)
	var turn=c+Z*.139+UP*.071
	rod(turn-Z*.056,turn,.012,BRASS,METAL,9)
	jar(Vector3(.229,0,-.046),.069,.158,"59817c",true,GLASS)
	twine(Vector3(.231,.009,.126),.059,3,.0068,CLOTH)
	motion("wind_z",turn,.726)
	wheel(turn,Z,.048,BRASS,5)
	result()
	reveal(.486)
	ticket(Vector3(.073,.003,.197),.217,BONE)
	reveal(1.)
	ring(c+UP*.092,UP,.069,.0056,BLUSH,GLOW,17,5)

func _anemometer():
	var c=Vector3(-.033,0,.0)
	lathe(c,UP,[[.0,.0],[.001,.129],[.016,.134],[.029,.11],[.037,.068],[.051,.053],[.072,.026],[.219,.024],[.237,.019]],FE,METAL,16)
	for j in 3:
		var a=TAU*j/3.
		var p=c+Vector3(.111*cos(a),.024,.111*sin(a))
		bolt(p,UP,.014,.013)
	for h in [.048,.071,.208]:ring(c+UP*h,UP,.035,.006,BRASS,METAL,12,4)
	var gauge0=c+Vector3(.168,.081,.127)
	plate(gauge0-UP*.043,Vector3(.098,.074,.067),.008,TEAL,METAL)
	gauge(gauge0+Z*.031,.056)
	cord([gauge0-Z*.019,gauge0-UP*.055-Z*.098,c+X*.053+UP*.041],.006,BLACK,LEATHER)
	var pivot=c+UP*.243
	motion("breeze",pivot,.759)
	for i in 3:
		var a=TAU*i/3.
		var axis=Vector3(cos(a),0,sin(a))
		var v=axis.cross(UP)
		var p=pivot+axis*.193
		rod(pivot,p,.0057,LEAD,METAL,8)
		lathe(p,v,[[-.032,.0],[-.029,.021],[-.016,.042],[.0,.057],[.019,.064],[.025,.064],[.026,.059],[.0,.052],[-.022,.028],[-.026,.0]],"a7583a" if i==0 else SILVER,METAL,14)
		ring(p+v*.024,v,.062,.003,IVORY,METAL,12,4)
	rod(pivot-UP*.024,pivot+UP*.026,.032,BRASS,METAL,12)
	bolt(pivot+UP*.027)
	result()
	reveal(.486)
	ticket(Vector3(-.188,.003,.123),.242,CLOTH,.13)
	reveal(1.)
	gauge(gauge0+Z*.0312,.055,"72906f")

func _bands():
	var c=Vector3(-.037,.014,.014)
	board(c,.542,.323,OAK)
	var colors=[SCARLET,GILT,"71966c",AQUA]
	for j in 4:
		var p=c+Vector3(-.184+j*.085,.015,-.071)
		rod(p,p+UP*.131,.013,PINE,WOOD,9)
		for i in 5-j:
			lathe(p+UP*(.012+.023*i),UP,[[-.011,.015],[-.011,.024],[.011,.024],[.011,.015]],colors[j],METAL,11,.0,true)
			for s in [-1.,1.]:
				var tick=p+Vector3(.006*s,.012+.023*i,.024)
				wire(tick-UP*.006,tick+UP*.005,.0016,BONE,PAPER,4)
		rod(p+UP*.121,p+UP*.142,.017,BRASS,METAL,9)
	buckle(c+Vector3(.169,.022,-.066))
	var ruler=c+Vector3(-.124,.038,.067)
	plate(Vector3(-.059,.039,.084),Vector3(.424,.024,.051),.006,LEAD,METAL)
	for j in 27:
		var p=Vector3(-.246+j*.014,.052,.09)
		wire(p,p+Z*(.012 if j%5 else .021),.0011,GILT,METAL,4)
	motion("pass",ruler,.232)
	plate(ruler+UP*.018,Vector3(.048,.031,.068),.006,BRASS,METAL)
	rod(ruler,ruler+UP*.119,.011,FE,METAL,8)
	lathe(ruler+UP*.078,UP,[[.0,.011],[.022,.024],[.046,.021],[.086,.017],[.089,.0]],HIDE,WOOD,11)
	result()
	reveal(.132)
	ticket(Vector3(.083,.003,.216),.241,IVORY,.159)
	reveal(1.)
	for j in 4:
		reveal((j+.866)/4.)
		ring(Vector3(.028+.0363*j,.012,.206),UP,.016,.004,colors[j],METAL,11,6)

func _chart():
	var c=Vector3(-.023,.0,.029)
	panel(c,.517,.339,.03,OAK)
	plate(c+UP*.036,Vector3(.465,.009,.282),.007,"b7a16e",PAPER)
	var face=c+UP*.076
	_star_disk(face,.132)
	var stamp=face+UP*.012
	rod(stamp,stamp+UP*.046,.0084,SILVER,METAL,7)
	var p=stamp+UP*.07-Z*.201
	for side in [-1.,1.]:
		var a=p+X*.043*side
		plate(a-UP*.079,Vector3(.025,.158,.046),.007,BRASS,METAL)
		rod(a-X*.02,a+X*.02,.023,OAK,WOOD,10)
	rod(p-X*.078,p+X*.078,.011,LEAD,METAL,8)
	motion("strike",p,.461)
	rod(p-Z*.012,p+Z*.282,.013,PINE,WOOD,10)
	lathe(stamp+UP*.046,UP,[[0.,0.],[0.,.012],[.017,.017],[.051,.017],[.059,.0]],BRASS,METAL,9)
	result()
	_dipper(face+UP*.002,.829,true)
	ticket(c+X*.18+UP*.044,.026,BONE,.081)

func _bell():
	var c=Vector3(-.031,0,.011)
	lathe(c,UP,[[.0,.0],[.0,.101],[.016,.102],[.029,.078],[.038,.016],[.041,.0]],OAK,WOOD,16)
	var p=c-X*.089+UP*.347
	cord([c+UP*.022-X*.076,p-UP*.046,p,p+X*.048+UP*.026,p+X*.197+UP*.026],.0077,BRASS,METAL,7)
	var drop=p+X*.164+UP*.026
	var bell=drop-UP*.068
	wire(drop,bell,.0043,HEMP)
	lathe(bell,-UP,[[-.014,.0],[-.011,.017],[.006,.044],[.044,.064],[.088,.068],[.091,.062],[.052,.059],[.011,.034],[.0,.0]],"699ea6",GLASS,18,.04)
	ring(bell-UP*.089,UP,.067,.004,BRASS,METAL,17,5)
	wire(bell,bell-UP*.128,.0036,BONE)
	bead(bell-UP*.109,.012,SCARLET,WAX)
	petal(Vector3(-.199,.008,.048),.088,"ecd1dc",6)
	var q=bell-UP*.131
	motion("dip",q,-.026)
	var linen=[]
	for j in 13:
		var v=j/12.
		var s=q-UP*.119*v+Vector3(.011*v*sin(v*4.88),0,.014*v*sin(v*8.219))
		linen.append([s-X*.024,s+X*.024])
	skin(linen,"e2c89f",MESSAGE,false,false,true)
	knot(q,UP,SCARLET,.0017,.005)
	result()
	reveal(.486)
	ticket(Vector3(.199,.003,.088),.228,"e8c5b9",.141)
	reveal(1.)
	petal(Vector3(.179,.009,.059),.026,SCARLET)

func _windsock():
	var pivot=Vector3(-.103,.117,.054)
	panel(Vector3(-.031,.0,0),.544,.362,.022,PINE)
	for side in [-1.,1.]:
		var c=pivot+Z*.067*side
		plate(c-UP*.044,Vector3(.069,.104,.026),.008,FE,METAL)
		rod(c-Z*.014,c+Z*.014,.043,LEAD,METAL,10)
		bolt(c+Z*.016*side,Z*side,.013)
	var pin=Vector3(.188,.024,-.069)
	rod(pin,pin+UP*.234,.0128,LEAD,METAL,9)
	ring(pin+UP*.214,Z,.033,.0058,BRASS,METAL,10,5)
	cord([pin+UP*.217+Z*.014,pin-X*.012+Z*.031+UP*.228,pivot+Vector3(.091,.051,.01),pivot+UP*.041],.0047,SILVER,METAL,6)
	gauge(pin+UP*.069+Z*.046,.048)
	motion("wind_z",pivot,1.)
	rod(pivot-Z*.091,pivot+Z*.096,.028,PINE,WOOD,11)
	for side in [-1.,1.]:
		var p=pivot+Z*.045*side
		rod(p-Z*.008,p+Z*.008,.069,BRASS,METAL,13)
	twine(pivot-Z*.037,.047,9,.0051,SILVER,METAL,Z)
	wheel(pivot+Z*.109,Z,.083,SCARLET,6)
	result()
	reveal(.486)
	ticket(Vector3(.139,.027,.113),.175,CLOTH,.147)
	reveal(1.)
	knot(pin+UP*.207,UP,HEMP,.0037,.014)

func _lens():
	var c=Vector3(-.027,.0,.021)
	var blue=id==35
	var light=id==103
	var tint="6391ad" if blue else ("73a59b" if light else "ca966a")
	lathe(c,UP,[[.0,.0],[.0,.164],[.011,.173],[.032,.169],[.042,.112],[.054,.109],[.059,.142],[.061,0.]],FE,METAL,27,.014)
	ticks(c+UP*.036,UP,.148,55,.013)
	ring(c+UP*.056,UP,.126,.0093,BRASS,METAL,21,6)
	var bearing=c+UP*.064
	var r=.123 if not light else .097
	for side in [-1.,1.]:
		var p=c+X*.194*side
		plate(p+UP*.049,Vector3(.037,.097,.083),.007,PINE,WOOD)
		rod(p+UP*.087,p+UP*.137,.011,FE,METAL,9)
		rod(p+UP*.131,p+UP*.131-X*.056*side,.014,BRASS,METAL,9)
		bead(p+UP*.133-X*.058*side,.015,SILVER,METAL,9)
	pan(Vector3(.201,.0,.14),.076,.038,CERAMIC,"4b7d7e",17)
	floor_pile(Vector3(.201,.022,.14),24,.048,.013,"b8afa5",ROCK,.009)
	motion("wind_y",bearing,1.)
	rod(bearing,bearing+UP*.024,.143,BRASS,METAL,23)
	layer=1. if light else .0
	if light:
		var profile=[[.024,.0],[.024,.074]]
		for j in 13:
			var t=j/13.
			profile.append([.024+t*.157,.093+.027*sin(PI*t)])
			profile.append([.035+t*.157,.084+.027*sin(PI*t)])
		profile.append([.184,.079])
		profile.append([.184,.038])
		profile.append([.162,.0])
		lathe(bearing,UP,profile,tint,PRISM,23)
		ring(bearing+UP*.181,UP,.09,.009,BRASS,METAL,19,5)
	else:
		lathe(bearing,UP,[[.026,.0],[.026,r],[.049,r],[.055,r*.951],[.076,r*.682],[.083,r*.429],[.086,.0]],tint,PRISM,25,.013)
		for j in 5:
			var t=TAU*j/5.
			var p=bearing+Vector3(.126*cos(t),.048,.126*sin(t))
			bolt(p,UP,.008,.007,BRASS)
		var lever=bearing+X*.119+UP*.063
		rod(lever-UP*.022,lever+UP*.051,.011,OAK,WOOD,9)
		bead(lever+UP*.056,.021,HIDE,WOOD,11)
	layer=0.
	result()
	reveal(.486)
	ticket(Vector3(-.19,.002,.136),-.212,IVORY,.129)
	reveal(1.)
	rod(Vector3(-.203,.006,.126),Vector3(-.203,.011,.126),.036,tint,PRISM,19)
	ring(Vector3(-.203,.012,.126),UP,.036,.0036,BRASS,METAL,14,5)

func _ice_lamp():
	var c=Vector3(-.045,.0,.0)
	lathe(c,UP,[[.0,.0],[.0,.167],[.014,.177],[.027,.173],[.034,.155],[.034,.0]],PINE,WOOD,24,.034)
	for j in 8:
		var p=c+Vector3(.153*cos(j*TAU/8.),.034,.153*sin(j*TAU/8.))
		bolt(p,UP,.008)
	jar(Vector3(.219,.0,.081),.057,.137,"457883")
	floor_pile(Vector3(.159,.016,-.129),24,.066,.026,"9bcee2",ICE,.014)
	var p=c+UP*.036
	motion("wind_y",p,.72)
	layer=1.
	lathe(p,UP,[[.0,.0],[.0,.12],[.018,.132],[.037,.131],[.138,.121],[.17,.113],[.186,.129],[.197,.096],[.194,.074],[.159,.077],[.046,.088],[.031,.0]],"89c4de",ICE,17,.066)
	layer=0.
	ring(p+UP*.014,UP,.132,.008,SILVER,METAL,16,5)
	ring(p+UP*.188,UP,.119,.0085,"d8f0f6",ICE,17,5)
	for j in 8:
		var a=TAU*j/8.
		var dir=Vector3(cos(a),0,sin(a))
		var q=p+dir*.126+UP*.102
		ring(q,dir,.03,.0048,"bee7f6",ICE,11,4)
		for i in 5:
			var t=i*TAU/5.
			var branch=dir.cross(UP)*cos(t)+UP*sin(t)
			wire(q,q+branch*.034,.0028,IVORY,ICE)
	rod(p+UP*.033,p+UP*.184,.041,IVORY,WAX,14)
	ball(p+UP*.198,Vector3(.014,.031,.014),"ffbb71",LIGHT,10,.207)
	result()
	for j in 4:
		reveal(.455 if j%2==0 else .967)
		var a=TAU*j/4.
		bead(p+Vector3(.143*cos(a),.027,.143*sin(a)),.008,"ffeeab",GLOW)
	reveal(1.)
	ticket(Vector3(-.207,.002,.171),.125)
