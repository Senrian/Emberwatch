extends "res://tools/east29_traffic_forms.gd"
# Three-wheel electric produce cart. Pressed-steel dropsides, latch pins,
# laminated rear springs, woven produce sacks and vented fruit crates.
const TEAL="257478"
const FADE="41898a"
const EDGE="24565c"
const LINER="48514e"
const FRONT=-.993
const REAR=.978

func build():
	_frame(false)
	_bed(false)
	piece("body")
	push(Z*-FRONT)
	_steer(false)
	pop()
	piece("bars")
	fork_wheel(.317,.153,false)
	piece("wheel")
	_frame(true)
	_bed(true)
	_steer(true)
	for x in [-.518,.0,.518]:
		push(Vector3(x,.317,FRONT if x==.0 else REAR))
		fork_wheel(.317,.153,false,true)
		pop()
	piece("far")
	for low in [true,false]:
		var suffix="_low" if low else ""
		_load(low)
		piece("citrus"+suffix)
		_tea(low)
		piece("tea"+suffix)
		_fish(low)
		piece("seafood"+suffix)
		_rice(low)
		piece("harvest"+suffix)
	return data

func _frame(low):
	var axle=Vector3(.0,.317,REAR)
	var head=Vector3(.0,1.061,-.852)
	var seat=Vector3(.0,.776,-.28)
	var battery=seat-UP*.23
	rod(axle-X*.56,axle+X*.56,.056,ATRIM,METAL,11)
	lathe(axle,X,[[-.211,.051],[-.178,.123],[-.066,.136],[.123,.123],[.168,.087],[.202,.058]],LINER,METAL,11)
	plate(seat,Vector3(.795,.121,.397),.096,SEAL,LEATHER,4)
	frame(seat+Z*.164+UP*.237,X,UP+Z*.136,Vector2(.718,.338),.109,.084,SEAL,LEATHER,4)
	frame(battery,X,UP,Vector2(.741,.367),.411,.047,TEAL,PAINT)
	plate(Vector3(.0,.317,-.479),Vector3(.899,.058,.649),.079,EDGE,METAL)
	strut(Vector3(.0,.342,-.566),head,.047,EDGE,METAL,8)
	for side in [-1.,1.]:
		var end=axle+X*.343*side
		var start=seat-UP*.329+X*.328*side
		var front=Vector3(.284*side,.351,-.687)
		slat(start,end+UP*.212+Z*.422,.066,LINER,METAL,.118)
		slat(start,front,.059,TEAL,PAINT)
		cord([front+Z*.431,front+Z*.041,front+UP*.094-Z*.04,front+UP*.273-Z*.083,head+X*.097*side],.026,TEAL,PAINT,8)
		fork_arch(axle+X*.518*side,.358,.115,EDGE,PAINT,low)
		if low:continue
		for i in 4:
			var line=[]
			for j in 11:
				var u=j*.2-1.
				line.append(end+Vector3(.0,.063+.013*i+.062*u*u,u*(.394-i*.043)))
			cord(line,.016,ATRIM,METAL,5)
		rod(end,end+Vector3(.0,.321,-.103),.027,STEEL,METAL,9)
		var latch=battery+X*.383*side
		frame(latch,Z,UP,Vector2(.336,.263),.031,.044,EDGE,PAINT)
		for k in 5:
			var q=latch+X*.026*side+UP*((k-2)*.036)
			strut(q-Z*.113,q+Z*.112,.009,SEAL,DUCT,5)
		var foot=front+Z*.101
		plate(foot,Vector3(.248,.022,.27),.036,SEAL,TYRE,2)
		for k in range(-2,3):
			var q=foot+X*k*.035+UP*.012
			strut(q-Z*.112,q+Z*.112,.0043,LINER,TYRE,5)
	if not low:
		bezel(seat+UP*.031,X*.391,Z*.194,.083,STEEL,LEATHER,.0047)
		for j in range(-3,4):
			var q=seat+X*j*.106+UP*.061
			strut(q-Z*.173,q+Z*.161,.003,LINER,LEATHER,4)

func _steer(low):
	var axle=Vector3(.0,.317,FRONT)
	var head=Vector3(.0,1.153,-.831)
	fork_arch(axle,.373,.117,TEAL,PAINT,low)
	for side in [-1.,1.]:
		var p=axle+X*.111*side
		var end=head+X*.092*side
		strut(p,end,.022,CHROME,METAL,7)
		rod(p-UP*.026,p.lerp(end,.407),.038,STEEL,METAL,9)
		if not low:
			bolt(p+X*.031*side,X*side,.023,ATRIM)
			var gaiter=p.lerp(end,.592)
			for k in 7:ring(gaiter+(end-p)*(.023*k),(end-p).normalized(),.032,.008,CARBON,TYRE,8,4)
		var lamp=head+X*.193*side+FWD*.122-UP*.137
		strut(lamp,lamp-X*.083*side,.011,STEEL,METAL)
		layer=side
		ball(lamp,Vector3(.051,.041,.037),AMBER,FLASH,9)
		layer=.0
	strut(axle+UP*.421,head,.061,TEAL,METAL,9)
	var lamp=head+FWD*.119-UP*.091
	lathe(lamp,FWD,[[-.133,.041],[-.081,.096],[.037,.113],[.078,.106],[.091,.084]],TEAL,PAINT,19)
	lathe(lamp,FWD,[[.084,.097],[.101,.094],[.108,.082]],CHROME,METAL,17)
	lathe(lamp,FWD,[[.091,.089],[.107,.074],[.116,.044],[.117,.0]],COOL,DRL,17)
	fork_controls(head+UP*.076,.409,low)
	if low:return
	var gauge=head+UP*.086+Z*.069
	lathe(gauge,UP,[[-.088,.051],[-.04,.067],[.0,.068],[.02,.068],[.02,.0]],CARBON,TYRE,13)
	rod(gauge+UP*.021,gauge+UP*.027,.059,COOL,DISPLAY,15)
	ring(gauge+UP*.023,UP,.066,.006,CHROME,METAL,14,5)
	strut(gauge+UP*.028,gauge+UP*.028+X*.048,.0028,CRIMSON,PAINT,5)

func _bed(low):
	var c=Vector3(.0,.668,.757)
	plate(c,Vector3(1.272,.073,1.488),.044,EDGE,PAINT,2)
	for side in [-1.,1.]:
		var face=c+X*.612*side+UP*.239
		frame(face,Z,UP,Vector2(1.468,.452),.043,.028,TEAL,PAINT,2)
		var tail=c+Z*.721*side+UP*.243
		frame(tail,X,UP,Vector2(1.219,.464),.047,.023,TEAL,PAINT,2)
		strut(face+UP*.229-Z*.723,face+UP*.229+Z*.719,.021,FADE,PAINT,6)
		strut(tail+UP*.228-X*.607,tail+UP*.228+X*.607,.021,FADE,PAINT,6)
		var lamp=c+X*side*.464+Z*.734-UP*.059
		frame(lamp,X,UP,Vector2(.251,.112),.062,.021,DARK,GREY)
		frame(lamp+Z*.034,X,UP,Vector2(.163,.076),.019,.018,CRIMSON,STOP)
		layer=side
		frame(lamp+Z*.034+X*.089*side,X,UP,Vector2(.038,.074),.018,.009,AMBER,FLASH,2)
		layer=.0
		if low:continue
		for j in [-1.,1.]:
			var p=face+X*side*.017+UP*j*.069
			frame(p,Z,UP,Vector2(1.368,.076),.039,.028,FADE,PAINT,3)
			frame(p+X*.019*side,Z,UP,Vector2(1.31,.044),.006,.018,TEAL,PAINT,2)
			var q=tail+Z*.021*side+UP*j*.069
			frame(q,X,UP,Vector2(1.097,.081),.038,.028,FADE,PAINT,3)
			frame(q+Z*.019*side,X,UP,Vector2(1.061,.047),.009,.018,TEAL,PAINT,2)
		for j in [-1.,.0,1.]:
			var brace=face+X*.034*side+Z*.65*j
			slat(brace-UP*.216,brace+UP*.218,.043,EDGE,PAINT)
			for s in [-1.,1.]:bolt(brace+UP*.161*s+X*.017*side,X*side,.011)
			var hinge=face+X*.029*side+Z*.436*j-UP*.218
			rod(hinge-Z*.061,hinge+Z*.061,.019,STEEL,METAL,8)
		var corner=face+Z*.712
		rod(corner-UP*.129,corner+UP*.195,.021,STEEL,METAL,7)
		slat(corner+Z*.036+UP*.114,corner+Z*.047+UP*.114-X*.114*side,.029,STEEL,METAL)
		for i in 3:
			var p=tail+Z*side*.032+UP*.167+X*.34*(i-1)
			frame(p,X,UP,Vector2(.196,.047),.011,.006,CRIMSON if i!=1 else PALE,REFLECTOR,2)
	frame(c+Z*.762-UP*.072,X,UP,Vector2(.337,.137),.021,.015,YELLOW,PAINT,2)
	var rack=c-Z*.743+UP*.714
	cord([rack-X*.561-UP*.593,rack-X*.562-UP*.041,rack-X*.531,rack+X*.531,rack+X*.562-UP*.041,rack+X*.561-UP*.592],.023,FADE,METAL,6)
	for i in range(-3,4):
		var p=rack+X*i*.146
		strut(p,p-UP*.259,.0097,STEEL,METAL,6)

func _load(low):
	for s in [-1.,1.]:
		var c=Vector3(.274*s,1.076,.458)
		plate(c-UP*.181,Vector3(.513,.378,.719),.041,"527346",CANVAS,3)
		for j in [-1.,1.]:
			var p=c+X*.247*j
			frame(p,Z,UP,Vector2(.723,.267),.031,.034,"376648",PAINT,2)
			var q=c+Z*.338*j
			frame(q,X,UP,Vector2(.491,.267),.033,.031,"376648",PAINT,2)
			if not low:
				for k in [-1.,1.]:
					strut(q+UP*.073*k-X*.197+Z*.017*j,q+UP*.073*k+X*.197+Z*.017*j,.0092,"1b3426",PAINT,5)
		bezel(c+UP*.139,X*.265,Z*.361,.037,"86a253",PAINT,.017)
		if low:
			ball(c+UP*.106,Vector3(.245,.089,.339),"d7882b" if s<.0 else "a4b565",FLESH,7,.13)
		for i in (0 if low else 4):
			for j in 5:
				var p=c+Vector3((i-1.5)*.116,.091+rng.randf_range(.0,.067),(j-2)*.125)
				ball(p,Vector3(.063,.056,.061),"ec9229" if s<.0 else "b4c865",FLESH,6 if low else 10,.052)
				if not low and (i+j)%2:
					ball(p+UP*.05+X*.011,Vector3(.031,.008,.017),"527d38",LEAF,6)
		var sack=Vector3(.268*s,1.064,1.124)
		lathe(sack,UP,[[-.327,.161],[-.268,.217],[-.157,.245],[.0,.227],[.081,.149],[.137,.053],[.161,.036],[.231,.113],[.252,.067],[.228,.0]],"c7af7c",CANVAS,9 if low else 17,.112)
		ring(sack+UP*.157,UP,.049,.015,"82683a",ROPE,11,5)
		if not low:
			for h in [-.177,-.136]:
				ring(sack+UP*h,UP,.243,.009,"967548",CANVAS,17,5)

# Loads keep their natural colouring for each corridor. All bindings follow
# the bed and are compiled into the cargo mesh, including the crushed ice.
func _lashing(h,wide=false):
	for s in [-1.,1.]:
		var z=.739+s*.397
		var c=Vector3(.0,h,z)
		var stretch=.063 if wide else .0
		var path=[Vector3(-.637,.964,z),Vector3(-.619,1.156,z),c-X*(.472+stretch),c+UP*.021,c+X*(.472+stretch),Vector3(.617,1.16,z),Vector3(.638,1.012,z)]
		cord(path,.014,"a67c46",ROPE,6)
		for a in [-1.,1.]:
			var p=Vector3(.642*a,1.012,z)
			ring(p,X,.024,.007,"af8d54",ROPE,9,4)
			cord([p,p+Vector3(.008*a,-.061,.011),p+Vector3(.006*a,-.14,-.028)],.008,"9e7c54",ROPE,5)

func _tea(low):
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			var c=Vector3(.291*s,1.183,.756+.332*j)
			lathe(c,UP,[[-.481,.172],[-.439,.198],[-.126,.262],[.056,.276],[.067,.263],[.028,.247]],"be9853",CANVAS,9 if low else 21,.031)
			ring(c+UP*.065,UP,.267,.017,"715739",ROPE,12 if low else 20,4)
			ball(c+UP*.035,Vector3(.264,.111,.258),"678345",LEAF,8 if low else 16,.081)
			if low:continue
			for k in 5:
				ring(c+UP*(.043-.037*k),UP,.273-.003*k,.006,"deba69" if k%2 else "9b6e40",ROPE,17,4)
			for k in 12:
				var d=Vector3(cos(TAU*k/12.),.0,sin(TAU*k/12.))
				strut(c+d*.248-UP*.209,c+d*.278+UP*.056,.008,"a37844",ROPE,5)
			for k in 71:
				var angle=2.399963*k
				var r=.225*sqrt(k/71.)
				var p=c+Vector3(cos(angle)*r,.141-r*r*1.023+rng.randf_range(-.018,.024),sin(angle)*r)
				var axis=Vector3(cos(k*3.712),rng.randf_range(.031,.681),sin(k*3.712))
				for a in [1.,-1.]:
					var width=axis.cross(UP)*.018
					var tip=p+axis*.057*a+UP*.028
					var center=p.lerp(tip,.59)+UP*.015
					var strip=[[p,p,p],[center-width,center+UP*.008,center+width],[tip,tip,tip]]
					skin(strip,["638643","7c9a46","95af51","4b6c37"][k%4],LEAF,false)
	if not low:_lashing(1.361)

func _fish(low):
	for s in [-1.,1.]:
		var c=Vector3(.0,1.173,.737+s*.332)
		plate(c-UP*.287,Vector3(1.112,.362,.544),.023,"cacfc7",PAINT,2)
		for y in [-.311,-.139]:
			plate(c+UP*y,Vector3(1.124,.039,.551),.019,"e4e8e1",CANVAS,2)
		for side in [-1.,1.]:
			var edge=c+Z*.273*side
			frame(edge,X,UP,Vector2(1.104,.229),.047,.013,"e1e2d9",PAINT,2)
			var end=c+X*.533*side
			frame(end,Z,UP,Vector2(.537,.228),.041,.007,"ebede8",PAINT,2)
			if low:continue
			frame(end+X*.023*side,Z,UP,Vector2(.153,.051),.012,.021,LINER,GREY,3)
			bezel(end+X*.026*side,Z*.097,UP*.041,.022,"bcc2ba",PAINT,.009)
		plate(c+UP*.022,Vector3(1.017,.111,.473),.016,"c0d6d9",PLAIN,2)
		if s<.0:
			plate(c+UP*.131,Vector3(1.122,.044,.599),.031,"f6f3ea",PAINT,2)
			for x in [-.376,.376]:
				var p=c+X*x
				frame(p+UP*.156,Z,X,Vector2(.572,.039),.003,.001,"268792",PAINT,1)
				frame(p+Z*.299-UP*.074,X,UP,Vector2(.039,.463),.003,.001,"297483",PAINT,1)
		elif not low:
			for j in 8:
				var p=c+Vector3((j-3.5)*.121,.087+.014*sin(5.77*j),.0)
				push(p,Vector3(.091*cos(4.71*j),PI*(j%2)+.036*sin(j*4.95),.647))
				lathe(O,Z,[[-.204,.006],[-.174,.041],[-.089,.06],[-.036,.061],[.055,.047],[.102,.031],[.143,.016],[.151,.019]],"96adb0",METAL,10,.019,false,.698)
				var tail=[[Vector3(-.018,.0,.146),Vector3(.018,.0,.146)],[Vector3(-.049,.0,.207),Vector3(.0,.0,.171),Vector3(.049,.0,.207)]]
				tail[0].insert(1,Vector3(.0,.0,.14))
				skin(tail,"566b6e",PAINT,false)
				cord([Vector3(-.031,.014,-.151),Vector3(-.048,.022,-.077),Vector3(-.041,.022,.023),Vector3(-.019,.011,.102)],.006,"264b54",PAINT,5)
				for side in [-1.,1.]:ball(Vector3(-.013,.027*side,-.156),Vector3(.009,.008,.009),SEAL,GREY,7)
				pop()
			for j in 68:
				var p=c+Vector3(rng.randf_range(-.491,.491),rng.randf_range(.083,.135),rng.randf_range(-.226,.226))
				ball(p,Vector3(.023,.017,.027),"eff7fc" if j%2 else "b8d9e3",METAL,5,.377)
	if not low:_lashing(1.345,true)

func _rice(low):
	for j in 3:
		for k in 2:
			var c=Vector3((k-.5)*.51,.946,.724+(j-1)*.421)
			push(c,Vector3(.0,.054*sin(4.7*j),.036*cos(k*4.11)))
			lathe(O,UP,[[-.241,.071],[-.212,.206],[-.167,.245],[.014,.259],[.163,.237],[.246,.199],[.294,.154],[.331,.073],[.362,.049],[.418,.128],[.432,.04],[.433,.0]],"c4ac7d",CANVAS,8 if low else 17,.068,false,.793)
			ring(UP*.354,UP,.061,.014,"805635",ROPE,9,4,.798)
			if not low:
				for y in [.083,.139]:ring(UP*y,UP,.247,.008,"965332",CANVAS,18,4,.817)
				for t in 8:
					var d=Vector3(cos(t*PI*.25),.0,sin(t*PI*.25)*.81)
					cord([d*.181+UP*.268,d*.093+UP*.306,d*.063+UP*.352,d*.126+UP*.424],.006,"ad8759",CANVAS,5)
			pop()
	var c=Vector3(.0,1.413,.72)
	lathe(c,Z,[[-.628,.169],[-.421,.143],[.103,.131],[.432,.146],[.602,.183]],"b88236",CANVAS,10,.113,false,.631)
	for z in [-.39,.417]:ring(c+Z*z,Z,.167,.013,"967141",ROPE,11,5,.694)
	if low:return
	for j in 48:
		var d=Vector3(cos(j*TAU/48.),sin(j*TAU/48.)*.68,.0)
		var p=c+d*.194
		var tip=p-Z*rng.randf_range(.574,.693)
		var cut=p+Z*rng.randf_range(.589,.717)
		cord([tip,c+d*.154-Z*.398,c+d*.152+Z*.414,cut],.009,"d8b659" if j%3 else "b5823a",LEAF,5)
		if j%2:ball(tip,Vector3(.019,.014,.078),"cda052",LEAF,6,.16)
	_lashing(1.568)
