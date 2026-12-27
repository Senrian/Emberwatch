extends "res://tools/east29_traffic_forms.gd"
# Short wheelbase electric commercial chassis for the post office, harbour
# ice works and district maintenance team. Same 2.81 m wheelbase as a saloon.
const FRONT=-1.432
const REAR=1.378
const WHITE="f8faf4"
const WASH="3992ac"
const OCHRE="e19531"
const SLATE="42474c"
const SHIELD=Vector3(.0,1.567,-2.088)
const RISE=Vector3(.0,.376,.158)
const SEAT_CENTRE=Vector3(-.414,.907,-1.181)
const HANDWHEEL=Vector3(-.414,1.199,-1.779)
const ALERT=89

func build():
	for wash in [false,true]:
		var prefix="wash_" if wash else "van_"
		for low in [false,true]:
			_cab(low)
			_chassis(low)
			if wash:_tank(low)
			else:_parcel(low)
			if low:
				_windows(true)
				for s in [-1.,1.]:
					for z in [FRONT,REAR]:
						push(Vector3(s*.853,.341,z),Vector3(.0,PI if s<.0 else .0,.0))
						wheel(.341,.204,0,true)
						pop()
			piece(prefix+("far" if low else "body"))
	_windows(false)
	piece("glass")
	_cabin()
	piece("inside")
	wheel(.341,.204,0)
	piece("wheel")
	_handwheel()
	piece("steer")
	_wiper()
	piece("wiper")
	for low in [false,true]:
		_refrigerator(low)
		piece("cooling_low" if low else "cooling")
	return data

func _cab(low):
	# A single skin through the bumper, folded shoulder and rain gutter.
	var shell=[]
	for h in [[.683,.777,-2.27,-.651,.113],[.733,.847,-2.306,-.612,.109],[.779,.859,-2.333,-.606,.106],[.941,.861,-2.315,-.603,.104],[1.048,.86,-2.306,-.607,.103],[1.093,.854,-2.294,-.61,.116],[1.163,.83,-2.256,-.614,.103],[1.184,.822,-2.238,-.618,.091]]:
		shell.append(outline(Vector3(.0,h[0],(h[2]+h[3])*.5),X*h[1],Z*((h[3]-h[2])*.5),h[4],2 if low else 5))
	skin(shell,WHITE,BODY)
	plate(Vector3(.0,.713,-1.418),Vector3(1.621,.049,1.59),.072,SLATE,METAL,2)
	var top=[]
	for t in [[1.942,.805,-1.936,-.617,.087],[1.969,.838,-1.958,-.601,.118],[2.032,.843,-1.947,-.593,.122],[2.073,.812,-1.923,-.61,.162],[2.119,.698,-1.802,-.71,.183],[2.144,.41,-1.608,-.867,.186],[2.151,.08,-1.34,-1.18,.063]]:
		top.append(outline(Vector3(.0,t[0],(t[2]+t[3])*.5),X*t[1],Z*((t[3]-t[2])*.5),t[4],2 if low else 4))
	skin(top,WHITE,BODY)
	plate(Vector3(.0,2.149,-1.26),Vector3(.166,.004,.166),.061,WHITE,BODY,1)
	frame(Vector3(.0,1.56,-.653),X,UP,Vector2(1.574,.777),.091,.063,WHITE,BODY,2)
	for s in [-1.,1.]:
		var a=Vector3(.784*s,1.174,-2.183)
		var b=Vector3(.776*s,1.968,-1.864)
		slat(a,b,.104,WHITE,BODY,.134)
		frame(Vector3(.786*s,1.561,-.741),Z,UP,Vector2(.218,.844),.088,.047,WHITE,BODY,2)
		var p=Vector3(.618*s,.951,-2.294)
		var tilt=Basis(UP,-s*.114)*Basis(X,.086)
		push(p,tilt)
		for step in [[-.014,.331,.178,.051,"222c36",GREY],[-.029,.316,.153,.047,"bfcccf",METAL],[-.036,.269,.117,.039,"344552",PAINT]]:
			if low and step[5]==METAL:continue
			frame(Z*step[0],X,UP,Vector2(step[1],step[2]),.037,step[3],step[4],step[5],2)
		for j in [-1.,1.]:
			var lamp=X*(j*.058)-Z*.058
			lathe(lamp,FWD,[[.0,.051],[.013,.047],[.02,.031],[.021,.0]],COOL,DRL,7 if low else 16)
			if not low:ring(lamp,FWD,.052,.004,CHROME,METAL,12,4)
		layer=s
		frame(Vector3(.139*s,-.001,-.047),X,UP,Vector2(.029,.118),.02,.012,AMBER,FLASH,2)
		layer=.0
		pop()
		if low:continue
		var door=[]
		for tup in [[1.162,-.936],[1.041,-.917],[.834,-.917],[.759,-.938],[.739,-1.044],[.744,-1.812],[.834,-1.883],[1.047,-2.064],[1.163,-2.126]]:
			var y=tup[0]
			var x=.865-maxf(.0,y-1.042)*.257-maxf(.0,.788-y)*.247
			door.append(Vector3(x*s,y,tup[1]))
		cord(door,.0041,"333b3d",GREY,5)
		var handle=Vector3(.858*s,1.063,-1.134)
		frame(handle,Z,UP,Vector2(.211,.082),.022,.035,SEAL,TYRE,3)
		strut(handle-Z*.079+X*.021*s,handle+Z*.079+X*.021*s,.014,STEEL,METAL,8)
		ring(Vector3(.863*s,.826,-1.195),X,.037,.006,"dee4d7",PAINT,14,5)
		var mirror=Vector3(1.023*s,1.388,-1.967)
		cord([a+UP*.021,mirror-X*.082*s-UP*.179,mirror-UP*.157,mirror+UP*.127],.019,SEAL,TYRE,7)
		frame(mirror,X,UP,Vector2(.194,.267),.089,.046,DARK,GREY,4)
		frame(mirror+Z*.047,X+Z*(.123*s),UP,Vector2(.167,.239),.021,.037,"89999c",METAL,3)
	# Upper brightwork, perforated intake, electric charging flap.
	var mid=Vector3(.0,.929,-2.322)
	frame(mid,X,UP,Vector2(.911,.152),.031,.043,DARK,DUCT,3)
	frame(mid+FWD*.018+UP*.039,X,UP,Vector2(.897,.023),.021,.009,CHROME,METAL,2)
	if low:return
	for j in [-.038,.0]:
		var p=mid+FWD*.019+UP*j
		strut(p-X*.426,p+X*.426,.005,STEEL,METAL,6)
	var logo=mid+FWD*.038
	ring(logo,FWD,.054,.008,CHROME,METAL,17,5,.727)
	cord([logo-X*.068,logo-UP*.027,logo+X*.068],.007,CHROME,METAL,6)
	cord(shell[6],.0051,SEAL,TYRE,6,true)
	cord(top[1],.009,"eeeae4",BODY,5,true)
	bezel(SHIELD,X*.764,RISE,.071,SEAL,TYRE,.019,5)
	bezel(SHIELD,X*.72,RISE*.943,.061,DARK,GREY,.009,5)
	for s in [-1.,1.]:
		var trim=_side_glass(s)
		cord(trim,.024,SEAL,TYRE,6,true)
		cord([trim[4],trim[3]],.013,SEAL,TYRE,6)
		strut(trim[4]+Z*.061,Vector3(.821*s,1.917,-1.738),.021,SLATE,GREY)
		var roof=Vector3(.809*s,1.929,-1.339)
		frame(roof,Z,UP,Vector2(.847,.082),.041,.027,DARK,GREY,3)

func _side_glass(s):
	var x=.814*s
	return [Vector3(x,1.185,-.882),Vector3(x,1.182,-2.112),Vector3(x,1.236,-2.113),Vector3(x,1.894,-1.839),Vector3(x,1.919,-1.783),Vector3(x,1.918,-.912),Vector3(x,1.879,-.872)]

func _windows(low):
	var tone="314253" if low else "728697"
	var material=PAINT if low else GLASS_AUTO
	pane(SHIELD,X*.776,RISE*1.021,.06,tone,material,2 if low else 5)
	for s in [-1.,1.]:
		var trim=_side_glass(s)
		var mid=[]
		for p in trim:mid.append(p.lerp(Vector3(.811*s,1.567,-1.428),.999))
		skin([trim,mid],tone,material)

func _chassis(low):
	for s in [-1.,1.]:
		var x=.307*s
		var p=Vector3(x,.457,.022)
		frame(p,Z,UP,Vector2(4.347,.171),.084,.019,SLATE,METAL,2)
		var bumper=Vector3(.0,.453,-2.226)
		if s<.0:
			plate(bumper,Vector3(1.677,.31,.196),.077,SLATE,TYRE,3)
			plate(bumper+UP*.183,Vector3(1.697,.157,.19),.051,WHITE,BODY,3)
			frame(bumper+FWD*.098,X,UP,Vector2(1.382,.115),.039,.036,DARK,DUCT,2)
		var front=bumper+X*s*.64
		frame(front+FWD*.109,X,UP,Vector2(.181,.066),.025,.017,PALE,REFLECTOR,2)
		var tail=Vector3(.613*s,.536,2.244)
		frame(tail,X,UP,Vector2(.383,.166),.088,.025,DARK,TYRE,2)
		frame(tail+Z*.049,X,UP,Vector2(.204,.109),.031,.021,CRIMSON,STOP,3)
		layer=s
		frame(tail+Z*.048+X*.142*s,X,UP,Vector2(.063,.109),.034,.021,AMBER,FLASH,2)
		layer=.0
		frame(tail+Z*.048-X*.14*s,X,UP,Vector2(.062,.107),.033,.021,PALE,REFLECTOR,2)
		var tank=Vector3(.52*s,.482,-.084)
		frame(tank,Z,UP,Vector2(1.621,.376),.487,.061,"3a4446",GREY,3)
		for z in [FRONT,REAR]:
			var centre=Vector3(.841*s,.341,z)
			var hoop=[]
			var inner=[]
			for j in (9 if low else 21):
				var a=PI*j/(8. if low else 20.)
				var p0=centre+Vector3(.0,.386*sin(a),.398*cos(a))
				hoop.append(p0+X*s*.104)
				inner.append(p0-X*s*.144)
			skin([hoop,inner],"343535",TYRE,false)
			if low:continue
			cord(hoop,.021,"2c3335",TYRE,5)
			var apron=centre+Z*.401
			frame(apron-UP*.056,X,UP,Vector2(.226,.309),.021,.027,SEAL,TYRE,2)
		if low:continue
		frame(tank+X*.251*s,Z,UP,Vector2(1.326,.217),.041,.012,"6c7373",METAL,2)
		for j in 3:
			var bar=tank+X*.309*s+UP*(j-1)*.106
			strut(bar-Z*.677,bar+Z*.67,.022,STEEL,METAL)
		for z in [-.716,.53]:
			var anchor=Vector3(.819*s,.441,z)
			slat(anchor-UP*.112,anchor+UP*.307,.06,DARK,METAL)
			for y in [-.09,.08]:bolt(anchor+UP*y+X*.032*s,X*s,.013)
	frame(Vector3(.0,.36,2.249),X,UP,Vector2(1.681,.131),.103,.027,STEEL,METAL,2)
	frame(Vector3(.0,.542,2.263),X,UP,Vector2(.752,.182),.108,.019,ATRIM,GREY,2)
	for s in [-1.,1.]:
		var p=Vector3(.0,.441 if s<.0 else .538,2.337*s)
		frame(p,X,UP,Vector2(.487,.149),.049,.012,DARK,TYRE,2)
		frame(p+Z*.026*s,X,UP,Vector2(.462,.132),.01,.011,"7eac71",PAINT,2)
	if low:return
	for z in [FRONT,REAR]:
		var p=Vector3(.0,.341,z)
		strut(p-X*.863,p+X*.863,.058,SLATE,METAL,13)
		lathe(p,X,[[-.228,.051],[-.122,.136],[-.081,.152],[.033,.154],[.128,.133],[.229,.053]],DARK,METAL,13)
		for s in [-1.,1.]:
			var place=p+X*s*.587
			for k in 5:
				var line=[]
				for j in 9:
					var u=j*.25-1.
					line.append(place+Vector3(.0,.067+.061*u*u+.014*k,u*(.468-k*.041)))
				cord(line,.013,SLATE,METAL,5)
			rod(place,place+Vector3(.0,.244,.156),.031,STEEL,METAL,8)

func _parcel(low):
	var c=Vector3(.0,1.537,.904)
	plate(c,Vector3(1.783,1.624,2.761),.051,"f5f6ee",BODY,3)
	plate(c+UP*.798,Vector3(1.801,.066,2.789),.034,STEEL,METAL,2)
	plate(c-UP*.77,Vector3(1.814,.111,2.79),.027,"515e5d",METAL,2)
	for s in [-1.,1.]:
		var d=c+X*s*.898
		frame(d-UP*.142,Z,UP,Vector2(2.64,.048),.007,.014,"ffba49",PAINT,2)
		frame(d-UP*.232,Z,UP,Vector2(2.641,.088),.008,.017,"ffe195",PAINT,2)
		for z in [-1.302,1.303]:
			var pillar=d+Z*z
			frame(pillar,Z,UP,Vector2(.083,1.546),.017,.009,"c6c9c3",METAL,2)
			for y in [-.638,.68]:
				frame(pillar+X*.013*s+UP*y,Z,UP,Vector2(.079,.15),.015,.007,"f3d8ab",REFLECTOR,2)
		var door=Vector3(.438*s,1.56,2.291)
		frame(door,X,UP,Vector2(.852,1.507),.024,.013,"f3f5ef",BODY,1)
		var bar=door-X*s*.251+Z*.025
		strut(bar-UP*.707,bar+UP*.701,.019,"d3d5d1",METAL,6)
		if low:continue
		bezel(door+Z*.011,X*.427,UP*.752,.017,SLATE,TYRE,.011)
		for h in [-.697,.071,.682]:
			var latch=bar+UP*h
			frame(latch,X,UP,Vector2(.082,.06),.078,.009,STEEL,METAL,2)
			for x in [-.032,.032]:bolt(latch+Z*.041+X*x,Z,.009)
			var anchor=door+UP*h*.844+X*s*.381+Z*.029
			frame(anchor-X*s*.043,X,UP,Vector2(.187,.082),.021,.01,STEEL,METAL,2)
			strut(anchor-UP*.061,anchor+UP*.061,.016,"bcbaba",METAL,7)
		var catch=bar-UP*.327
		strut(catch,catch+X*s*.252,.018,CHROME,METAL)
		frame(catch+X*s*.161,X,UP,Vector2(.056,.094),.065,.011,STEEL,METAL,2)
		for j in 15:
			var p=d+UP*.637+Z*(j-7)*.162
			frame(p,Z,UP,Vector2(.067,.148),.009,.021,"dee2e4",BODY,2)
		for j in 9:
			var p=d-UP*.671+Z*((j-4)*.285)
			frame(p,Z,UP,Vector2(.219,.053),.011,.006,CRIMSON if j%2 else WHITE,REFLECTOR,1)
			for y in [-.708,.739]:bolt(d+Z*((j-4)*.279)+X*.008*s+UP*y,X*s,.0076)
		# Seagull and letter pictogram on the uninterrupted side panel.
		var badge=d+UP*.232+Z*.872+X*.007*s
		frame(badge,Z,UP,Vector2(.438,.301),.008,.019,"f1e8be",PAINT,3)
		for side in [-1.,1.]:
			var p=badge+X*.008*s
			strut(p-UP*.036,p+Z*side*.213+UP*.123,.009,"318463",PAINT,5)
			strut(p+Z*side*.062+UP*.011,p+Z*side*.209-UP*.113,.007,"318463",PAINT,5)
		for k in 4:
			var p=Vector3(.356*s+.136*s*k,.351,2.309)
			frame(p,X,UP,Vector2(.097,.055),.014,.009,CRIMSON if k%2 else PALE,REFLECTOR,1)

func _refrigerator(low):
	var c=Vector3(.0,2.399,-.697)
	plate(c,Vector3(1.431,.311,.824),.131,"e9e9e5",PAINT,3)
	frame(c+FWD*.398,X,UP,Vector2(1.127,.202),.049,.042,SEAL,DUCT,3)
	for s in [-1.,1.]:
		var side=Vector3(.911*s,1.537,.901)
		frame(side-UP*.179,Z,UP,Vector2(2.598,.214),.012,.024,"3b83a3",PAINT,2)
		frame(side-UP*.31,Z,UP,Vector2(2.61,.027),.011,.009,"568cab",PAINT,2)
		frame(side+UP*.234+Z*.873,Z,UP,Vector2(.49,.376),.013,.037,"4d96ab",PAINT,2)
		if low:continue
		for j in 7:
			var p=side+X*s*.013+Z*.873+UP*.231
			var d=Vector3(.0,cos(j*PI/3.),sin(j*PI/3.))
			var t=d.cross(X)
			strut(p,p+d*.169,.008,WHITE,PAINT,5)
			for i in [-1.,1.]:strut(p+d*.107,p+d*.141+t*.032*i,.006,WHITE,PAINT,5)
		var fan=c+X*s*.351+UP*.161
		rod(fan,fan+UP*.027,.253,DARK,DUCT,17)
		for i in 7:ring(fan+UP*.034,UP,.046+i*.034,.006,STEEL,METAL,19,4)
		for i in 5:
			var d=Vector3(cos(TAU*i/5.),.0,sin(TAU*i/5.))
			strut(fan+UP*.04,fan+UP*.04+d*.26,.007,STEEL,METAL)
	if low:return
	for k in range(-3,4):
		var p=c+UP*.027*k+FWD*.426
		strut(p-X*.524,p+X*.527,.004,STEEL,METAL,5)
	for s in [-1.,1.]:
		cord([c+X*s*.317-UP*.118,Vector3(.392*s,2.189,-.677),Vector3(.431*s,2.101,-.483)],.021,SEAL,TYRE,7)

func _tank(low):
	var c=Vector3(.0,1.346,.664)
	plate(Vector3(.0,.777,.907),Vector3(1.702,.099,2.792),.073,WASH,PAINT,2)
	lathe(c,Z,[[-1.192,.0],[-1.174,.229],[-1.134,.434],[-1.066,.526],[-.968,.566],[.957,.566],[1.074,.534],[1.133,.423],[1.179,.239],[1.196,.0]],WHITE,PAINT,14 if low else 37,.0,false,1.431)
	for s in [-1.,1.]:
		var anchor=c+Z*.769*s
		lathe(anchor,Z,[[-.044,.567],[-.036,.576],[.036,.576],[.044,.567]],WASH,PAINT,13 if low else 33,.0,false,1.437)
		var side=c+X*.826*s
		frame(side,Z,UP,Vector2(1.297,.321),.039,.037,WASH,PAINT,2)
		var nozzle=Vector3(.748*s,.592,2.358)
		strut(nozzle-Z*.287,nozzle,.043,STEEL,METAL,8)
		var face=Vector3(.41*s,-.231,.873).normalized()
		lathe(nozzle,face,[[-.051,.062],[.027,.069],[.046,.033],[.058,.029],[.061,.0]],"c49546",METAL,11)
		var light=Vector3(.519*s,2.113,-.972)
		rod(light,light+UP*.049,.094,SLATE,TYRE,10)
		lathe(light,UP,[[.037,.083],[.102,.084],[.134,.079],[.173,.061],[.182,.0]],"ffc142",ALERT,11)
		var rail=Vector3(.831*s,1.126,2.034)
		cord([rail-Z*.186-UP*.312,rail-Z*.181,rail-Z*.147+UP*.133,rail+Z*.176+UP*.133,rail+Z*.21+UP*.086,rail+Z*.21-UP*.329],.021,STEEL,METAL,6)
		if low:continue
		for z in [-.423,.478]:
			var foot=anchor+X*.684*signf(z)-UP*.363
			frame(foot,Z,UP,Vector2(.149,.334),.068,.018,WASH,PAINT)
			bolt(foot+X*.039*signf(z),X*signf(z),.024,STEEL)
		for i in range(-4,5):
			var p=Vector3(.86*s,.772,.897+i*.292)
			frame(p,Z,UP,Vector2(.239,.051),.009,.008,CRIMSON if i%2 else WHITE,REFLECTOR,2)
		for i in 3:
			var p=nozzle-Vector3(.04*s,.0,.143)
			ring(p+Z*(i*.029),Z,.071,.012,"8f613a",METAL,12,5)
		var p=c+Z*.828+X*.568*s
		cord([p+UP*.356,p+UP*.449,p+Z*.407+UP*.457,p+Z*.601+UP*.321,p+Z*.607-UP*.519],.025,STEEL,METAL,8)
		for i in 5:ring(light+UP*(.049+.021*i),UP,.084,.004,"ffb849",ALERT,12,4)
	# Manway, coiled garden hose and centrifugal pump.
	var hatch=c+UP*.549
	lathe(hatch,UP,[[-.068,.177],[.051,.179],[.056,.217],[.082,.229],[.114,.217],[.114,.0]],WASH,PAINT,11 if low else 24)
	var drum=Vector3(-.233,1.18,2.029)
	rod(drum-X*.296,drum+X*.296,.246,"284249",GREY,13)
	if low:return
	for j in 13:
		ring(drum+X*(j-6)*.041,X,.239,.021,"3f7563",TYRE,22,5)
	for s in [-1.,1.]:
		ring(drum+X*.293*s,X,.274,.014,"537a90",METAL,22,5)
		for j in 5:
			var d=Vector3(.0,cos(TAU*j/5.),sin(TAU*j/5.))
			var p=drum+X*.293*s
			strut(p,p+d*.274,.011,STEEL,METAL,6)
	for j in 11:
		var p=hatch+UP*.118+Vector3(cos(j*TAU/11.),.0,sin(j*TAU/11.))*.19
		bolt(p,UP,.012)
	cord([hatch+X*.071+UP*.118,hatch+X*.071+UP*.16,hatch-X*.071+UP*.16,hatch-X*.071+UP*.111],.009,STEEL,METAL,6)
	var pump=Vector3(.334,.993,2.123)
	lathe(pump,Z,[[-.219,.105],[-.173,.118],[-.044,.136],[.097,.128],[.131,.084],[.142,.0]],"467770",METAL,16)
	var p=pump+UP*.231
	rod(pump,p,.023,"c99c63",METAL,8)
	ring(p,UP,.079,.013,"cb4b28",METAL,13)
	strut(p-X*.079,p+X*.079,.011,"bc4d2a",PAINT)
	cord([drum+Z*.254,pump+X*.056+Z*.132,pump+X*.071+Z*.056,pump+X*.145-UP*.053,pump+X*.171-UP*.164],.027,"384734",TYRE,9)

func _cabin():
	var dash=Vector3(.0,1.063,-2.031)
	plate(dash,Vector3(1.629,.246,.397),.061,"303941",GREY,4)
	for s in [-1.,1.]:
		var c=Vector3(.414*s,.773,-1.167)
		plate(c,Vector3(.598,.149,.591),.111,SLATE,SEAT,4)
		var rest=c+Z*.219+UP*.372
		frame(rest,X,UP+Z*.104,Vector2(.531,.671),.143,.11,"4a545d",SEAT,4)
		plate(rest+UP*.406,Vector3(.278,.181,.117),.066,SEAL,LEATHER)
		var panel=Vector3(.778*s,1.032,-1.418)
		frame(panel,Z,UP,Vector2(1.056,.257),.081,.036,SLATE,INTERIOR)
		strut(panel-Z*.177-X*.062*s,panel+Z*.148-X*.062*s,.02,SEAL,TYRE,8)
	var console=Vector3(-.419,1.191,-1.961)
	frame(console,X,UP,Vector2(.411,.189),.136,.047,DARK,GREY,3)
	frame(console+Z*.069,X,UP,Vector2(.364,.114),.011,.019,"699893",DISPLAY,2)
	rod(HANDWHEEL+Vector3(.0,-.102,-.173),HANDWHEEL,.048,DARK,GREY,11)
	for j in range(-5,6):
		var p=Vector3(.071*j,1.147,-1.81)
		frame(p,X,UP,Vector2(.032,.035),.076,.009,DARK,DUCT,2)
	var mirror=SHIELD+RISE*.811+Z*.12
	rod(mirror,mirror+UP*.092,.013,SEAL,TYRE,8)
	frame(mirror,X,UP,Vector2(.246,.084),.033,.021,SEAL,TYRE,3)
	frame(mirror+Z*.019,X,UP,Vector2(.232,.069),.011,.017,"7f979a",METAL,3)

func _handwheel():
	ring(O,Z,.192,.017,DARK,TYRE,29,7)
	ring(O,Z,.181,.005,STEEL,METAL,23,5)
	plate(O,Vector3(.19,.111,.072),.043,"394047",LEATHER,4)
	for d in [X,-X,-UP]:
		slat(O,d*.181,.04,"353940",TYRE)

func _wiper():
	lathe(O,Z,[[.0,.019],[.018,.021],[.022,.009],[.023,.0]],SEAL,88,11)
	cord([Z*.014,-X*.157+Z*.021,-X*.336+Z*.031,-X*.429+UP*.014+Z*.022],.006,SEAL,88,6)
	strut(Vector3(-.127,.014,.007),Vector3(-.722,.014,.007),.008,SEAL,88,6)
	cord([Vector3(-.144,.013,.009),Vector3(-.419,.016,.021),Vector3(-.707,.014,.01)],.005,ATRIM,88,6)
