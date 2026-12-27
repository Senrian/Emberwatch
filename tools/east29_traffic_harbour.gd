extends "res://tools/east29_traffic_forms.gd"
# One repeated twelve-metre sheet-pile section, two frost-protected flights
# and the timber pontoons. All geometry lives in the local wharf frame.
const Wharf=preload("res://scripts/east29_traffic_piers.gd")
const STONE=90
const RUST=91
const SALT=92
const TYPE=93
const NAV=94
const BLINK=95
const INK="1b485a"
const GREY_WALL="aca9a0"
const GRIT="b8b5a7"
const CEMENT="c4c2b9"
const OCHRE="edaa33"
const WHITE="ecebe1"
const GALV="839395"
const TIDE="335882"
const FIRE="c64524"
const TEAL="377675"
const DEEP="17505b"
const OAK="ceac84"
const ASH="b29e85"
const RUSSET="764737"
const SEAR="a7704d"
const ROPELINE="c29464"
const RAIL="d79b32"
const LIGHT="ffe8ac"
const ORANGE="dc6f2e"
const TILE="524c49"
const BASALT="646363"
const WINDOW="2a4751"
const DIRTY="48534f"

func build():
	_wall()
	piece("wall")
	_bollards()
	piece("hardstand")
	_rail()
	piece("fence")
	_fender()
	piece("fender")
	_low_bridge()
	piece("deck")
	_pile()
	piece("pile")
	_pile_lamp()
	piece("light")
	_crossboard()
	piece("landing")
	for id in Wharf.SITES:
		_steps(id,id==232)
		piece("steps_%d"%id)
		_head(id==232)
		piece("panel_%d"%id)
		_frontage(id==232)
		piece("head_%d"%id)
	return data

func _wall():
	# Deck panels with saw cuts, concrete spalling and a demountable curb.
	var face=Vector3(.0,.0,9.787)
	frame(Vector3(.0,-.426,5.0),X,Z,Vector2(11.998,10.001),.706,.019,GREY_WALL,ROCK,1)
	for i in 4:
		for j in 3:
			var p=Vector3((i-1.5)*3.,-.052,j*3.111+1.557)
			var tint=Color("c5c3bc").darkened(.024+.012*sin(2.917*i+5.421*j))
			plate(p,Vector3(2.988,.104,3.097),.023,tint,STONE,1)
	var channel=Vector3(.0,-.167,9.658)
	plate(channel,Vector3(11.996,.307,.675),.018,CEMENT,ROCK,1)
	plate(face+FWD*.026-UP*.015,Vector3(11.998,.032,.483),.013,"726d64",STONE,1)
	for j in 29:
		var p=Vector3((j-14)*.4138,.0037,9.641)
		var body=[p-X*.197-FWD*.188,p+X*.197-FWD*.188]
		var top=[p-X*.103+FWD*.167,p+X*.291+FWD*.167]
		if j==28:top[1].x=5.99
		skin([body,top],OCHRE if j%2==0 else DARK,PAINT,false)
	# Bell-and-spigot steel piling, concrete waler and runoff staining.
	for j in 12:
		var x=float(j)-5.5
		var high=[]
		var low=[]
		for tup in [[-.501,9.732],[-.416,9.728],[-.366,9.767],[-.27,9.952],[-.229,9.978],[.229,9.978],[.27,9.952],[.366,9.767],[.416,9.728],[.501,9.732]]:
			high.append(Vector3(x+tup[0],-.739,tup[1]))
			low.append(Vector3(x+tup[0],-14.13,tup[1]))
		skin([high,low],"696759" if j%3 else "706354",RUST,false)
	for h in [-.646,-5.31,-9.38]:
		var center=Vector3(.0,h,9.86)
		frame(center,X,UP,Vector2(11.995,.321),.407,.012,CEMENT if h> -1. else "56504c",ROCK if h> -1. else RUST,1)
		for i in 6:
			var p=center+X*(i-2.5)*1.99+Z*.211
			rod(p,p+Z*.041,.061,"816955",RUST,7)
	# The dark strip is a slot drain, interrupted by steel cross braces.
	var drain=Vector3(.0,.004,2.313)
	plate(drain-UP*.021,Vector3(11.996,.041,.174),.014,SEAL,DUCT,1)
	for s in [-1.,1.]:
		var at=drain+Z*.083*s
		strut(at-X*5.999,at+X*5.999,.014,STEEL,METAL,5)
	for k in 24:
		var p=drain+X*(k-11.5)*.493
		strut(p-Z*.078,p+Z*.078,.013,STEEL,METAL,5)
	# Markings on the inshore edge.
	for j in 4:
		var at=Vector3((j-1.5)*3.,.0028,4.712)
		plate(at,Vector3(1.362,.004,.073),.009,"ded5b8",PLAIN,1)

func _bollard(p):
	lathe(p,UP,[[.0,.262],[.073,.271],[.093,.217],[.11,.122],[.279,.141],[.32,.19],[.336,.238],[.381,.244],[.421,.21],[.424,.0]],OCHRE,SALT,17)
	for i in 6:
		var foot=p+Vector3(cos(i*PI/3.),.086,sin(i*PI/3.))*.216
		bolt(foot+UP*.071,UP,.022,"78766c")
	ring(p+UP*.292,UP,.151,.011,SEAL,TYRE,15,5)

func _bollards():
	var cleat=Vector3(-4.872,.0,8.852)
	_bollard(cleat)
	var cover=Vector3(2.458,.004,6.395)
	lathe(cover,UP,[[-.021,.416],[.013,.391],[.014,.0]],"4d5250",SALT,25)
	for r in [.112,.321,.374]:ring(cover+UP*.016,UP,r,.009,ATRIM,METAL,24,4)
	for i in range(-3,4):
		var p=cover+X*.061*i+UP*.018
		for s in [-1.,1.]:strut(p+Z*s*.146,p+Z*s*(.194+.061*(1.-absf(i)/3.)),.008,DARK,GREY,4)
	var locker=Vector3(4.93,.0,8.391)
	plate(locker+UP*.069,Vector3(.966,.151,.626),.033,CEMENT,ROCK)
	plate(locker+UP*.599,Vector3(.738,.909,.421),.049,"526967",SALT)
	frame(locker+UP*.603-Z*.211,X,UP,Vector2(.635,.765),.026,.027,"879b96",SALT)
	for i in 6:
		var p=locker-Z*.229+UP*(.317+i*.039)
		strut(p-X*.214,p+X*.214,.012,DARK,DUCT)
	for s in [-1.,1.]:
		var cable=locker+X*s*.363
		cord([cable+UP*.666,cable+X*s*.211+UP*.537,cable+X*s*.216+UP*.148,cable+X*s*.247],.027,SEAL,TYRE,7)
	var key=locker+Z*-.231+X*.219+UP*.704
	bolt(key,FWD,.018,STEEL)
	rod(key,key-UP*.101,.01,CHROME,METAL,5)

func _rail():
	var c=Vector3(.0,.0,9.192)
	for i in 6:
		var p=c+X*(i-2.5)*2.
		plate(p+UP*.013,Vector3(.193,.029,.163),.017,SLATE_COLOR,METAL,2)
		rod(p,p+UP*1.062,.038,INK,SALT,8)
		for s in [-1.,1.]:bolt(p+X*s*.062+UP*.031,UP,.012,STEEL)
	for h in [.307,.667,1.04]:
		var p=c+UP*h
		strut(p-X*6.,p+X*6.,.046 if h>1. else .023,RAIL if h>1. else INK,SALT,8)
const SLATE_COLOR="56676a"

func _fender():
	# Chained truck tyre, folded canvas and two salt-streaked shackles.
	var c=Vector3(.0,-10.281,10.383)
	lathe(c,Z,[[-.182,.307],[-.191,.441],[-.164,.521],[-.11,.568],[.116,.568],[.167,.538],[.192,.423],[.181,.301],[.139,.253],[-.153,.253]],"343332",TYRE,31,.0,true)
	for z in [.018,.099,.177]:
		ring(c+Z*z,Z,.539-.42*z,.013,"25282a",TYRE,31,5)
	for j in 21:
		var d=Vector3(cos(TAU*j/21.),sin(TAU*j/21.),.0)
		var a=c+d*.572
		strut(a-Z*.081,a+Z*.095+d.cross(Z)*.063,.011,DARK,TYRE,5)
	for s in [-1.,1.]:
		var upper=Vector3(.488*s,-8.94,10.106)
		var lower=c+Vector3(.166*s,.256,.153)
		ring(upper,X,.091,.026,"948262",RUST,12,5)
		for j in 11:
			var t=j*.1
			var p=lower.lerp(upper,t)+Z*.04*sin(t*PI)
			ring(p,X if j%2 else Z,.068,.013,STEEL,SALT,9,4,.742)
		cord([lower,lower-Z*.306,lower-UP*.013-Z*.38,lower+UP*.364-Z*.32,lower+UP*.322],.024,"ac8a5b",ROPE,6)

func _post(p,height=.96):
	plate(p+UP*.024,Vector3(.178,.039,.167),.013,"6e726c",SALT,2)
	rod(p,p+UP*height,.031,GALV,SALT,9)
	for s in [-1.,1.]:bolt(p+X*.056*s+UP*.044,UP,.009,STEEL)

func _steps(id,wood):
	var n=Wharf.steps(id)
	var width=Wharf.LENGTH/n
	var drop=Wharf.fall(id)/n
	var direction=Vector3(.0,-Wharf.fall(id),Wharf.LENGTH)
	for k in n:
		var p=direction*((k+.5)/n)
		plate(p-UP*.061,Vector3(4.29,.122,width-.006),.014,OAK if wood else "b4bbba",WOOD if wood else DUCT,2)
		var edge=p-Z*(width*.5-.013)
		strut(edge-X*2.141,edge+X*2.141,.014,OCHRE if k==0 or k==n-1 else ("947459" if wood else STEEL),SALT,5)
		for s in [-1.,1.]:
			var x=p+X*s*1.81
			bolt(x,UP,.023,STEEL)
		if k%3==1:
			var light=Vector3(.0,p.y-.057,p.z-width*.507)
			frame(light,X,UP,Vector2(.526,.039),.012,.012,LIGHT,TYPE,2)
	var length=direction.length()
	for s in [-1.,1.]:
		var start=Vector3(1.986*s,.0,.0)
		var support=start-UP*.229
		slat(support,support+direction,.161,ASH if wood else "355767",WOOD if wood else SALT,.283)
		for j in 4:
			var at=start+direction*(.062+.292*j)
			_post(at,1.074)
		for h in [.14,.47,.76,1.086]:
			var at=start+UP*h
			strut(at,at+direction,.048 if h>1. else .023,OAK if wood and h>1. else (RAIL if h>1. else GALV),WOOD if wood and h>1. else SALT,8)
	var centre=direction*.5-UP*(.171+drop*.29)
	frame(centre,X,direction,Vector2(4.216,length+.016),.173,.026,"595f56" if wood else "556469",METAL,2)

func _crossboard():
	plate(UP*-.106,Vector3(4.247,.19,2.396),.017,"63706e",SALT,2)
	for j in 10:
		var at=Z*(j-4.5)*.24
		plate(at-UP*.047,Vector3(4.257,.094,.233),.019,ASH,WOOD,1)
	for s in [-1.,1.]:
		var p=Vector3(1.986*s,.0,.0)
		_post(p,1.086)
		for h in [.14,.47,.76,1.086]:
			var at=p+UP*h
			strut(at-Z*1.247,at+Z*1.247,.048 if h>1. else .023,RAIL if h>1. else GALV,SALT,8)
		for n in [-1.,1.]:
			var foot=p+Z*.961*n
			rod(foot-UP*17.,foot-UP*.151,.123,"545d56",RUST,8)
			rod(foot-UP*.367,foot-UP*.094,.183,"555f59",SALT,9)
			strut(foot-UP*1.983,foot-X*.83*s-UP*.241,.077,SLATE_COLOR,SALT,7)

func _low_bridge():
	# The board ends land on a double stringer. Two rows of square washers
	# and dark recessed screws hold each plank. Narrow gaps stay visible.
	for i in 34:
		var at=Z*(i-16.5)*(Wharf.PART/34.)
		var tint=Color(OAK).darkened(.04+.062*cos(i*3.713)+.025*sin(i*1.7183))
		plate(at-UP*.058,Vector3(4.337,.116,Wharf.PART/34.-.009),.011,tint,WOOD,1)
		for s in [-1.,1.]:
			var screw=at+X*s*1.792
			bolt(screw,UP,.022,"655341")
		if i%8==0:
			var ring_at=at+X*.562
			ring(ring_at,UP,.047,.004,"715c48",WOOD,12,4,.481)
			ball(ring_at,Vector3(.015,.005,.037),"584634",WOOD,7,.137)
	for s in [-1.,1.]:
		plate(X*2.065*s+UP*.043,Vector3(.148,.089,Wharf.PART-.004),.017,SEAR,WOOD,1)
		plate(X*1.799*s-UP*.253,Vector3(.239,.314,Wharf.PART),.031,"705748",WOOD,1)
		plate(X*1.048*s-UP*.357,Vector3(.37,.491,Wharf.PART-.117),.074,"424a48",GREY,2)
		for j in range(-2,3):
			var p=Vector3(s*1.063,-.346,float(j)*1.451)
			frame(p,X,UP,Vector2(.518,.607),.145,.041,"53686a",SALT,2)
			var at=Vector3(s*2.178,-.276,float(j)*1.451)
			var pin=at-X*.313*s
			strut(at,pin,.037,GALV,METAL)
			ring(at,X,.061,.011,"715a47",RUST,11,5)
	for j in [-1.,1.]:
		var p=Z*2.221*j-UP*.389
		slat(p-X*2.123,p+X*2.123,.177,"6e5349",WOOD,.13)

func _pile():
	lathe(O,UP,[[-13.,.154],[-.496,.167],[.221,.181],[.868,.173],[.991,.167],[1.013,.144],[1.016,.0]],"927158",WOOD,13,.044)
	lathe(O,UP,[[-.093,.192],[.061,.192],[.072,.169]],"5e615c",RUST,13)
	lathe(O,UP,[[.848,.184],[.958,.191],[.976,.183]],GALV,SALT,13)
	for i in 5:ring(UP*(.558+.032*i),UP,.184,.018,"b59769",ROPE,15,5)
	var fender=Vector3(.179,-1.202,.0)
	lathe(fender,X,[[-.138,.207],[-.132,.361],[-.059,.409],[.091,.407],[.134,.356],[.14,.206]],"352f2b",TYRE,24,.0,true)
	for t in [-.056,.076]:ring(fender+X*t,X,.408,.007,"292a2c",TYRE,22,5)
	for s in [-1.,1.]:
		var hoop=Vector3(.21,.578,.12*s)
		cord([hoop-X*.082,hoop,hoop-X*.016-UP*.42,fender+Vector3(.166,.196,s*.078),fender+Vector3(-.128,.221,s*.112)],.021,"988465",ROPE,6)
	bolt(UP*.282+X*.173,X,.031,STEEL)

func _pile_lamp():
	var at=UP*1.019
	lathe(at,UP,[[-.031,.16],[.013,.173],[.063,.16],[.101,.094],[.128,.058],[1.171,.048],[1.224,.119],[1.256,.162]],"456064",SALT,14)
	at+=UP*1.282
	lathe(at,UP,[[-.051,.134],[.011,.142],[.043,.123],[.318,.132],[.376,.119],[.403,.057]],LIGHT,GLOW,17)
	lathe(at,UP,[[.357,.161],[.362,.219],[.399,.233],[.481,.162],[.517,.114],[.531,.043],[.609,.026],[.622,.0]],"315458",SALT,16)
	for i in 6:
		var p=at+Vector3(cos(i*PI/3.),.0,sin(i*PI/3.))*.142
		strut(p,p+UP*.359,.009,STEEL,METAL,6)
	ring(at+UP*.087,UP,.144,.009,GALV,METAL,14,4)
	ring(at+UP*.276,UP,.144,.009,GALV,METAL,14,4)

func _head(oyster):
	var tint=TEAL if oyster else TIDE
	var panel=Vector3(.0,2.041,.0)
	for s in [-1.,1.]:
		var post=Vector3(s*1.341,.0,.0)
		lathe(post,UP,[[.0,.122],[.116,.144],[.251,.116],[.264,.073],[2.482,.073],[2.546,.097],[2.653,.038],[2.688,.0]],"855537" if oyster else "5a7277",WOOD if oyster else SALT,13)
		for y in [.461,1.236,2.431]:ring(post+UP*y,UP,.071,.0087,"c7c1a2",SALT,11,5)
		var lamp=post+UP*2.551
		if not oyster:
			frame(lamp,X,UP,Vector2(.203,.17),.183,.046,LIGHT,GLOW)
		else:
			ball(lamp+UP*.123,Vector3(.144,.161,.146),"f9c56a",GLOW,11)
			rod(lamp+UP*.244,lamp+UP*.291,.153,"714936",WOOD,11)
	frame(panel,X,UP,Vector2(2.673,.955),.133,.081,INK if not oyster else "604334",SALT if not oyster else WOOD,4)
	for s in [-1.,1.]:
		frame(panel+Z*.073*s,X,UP,Vector2(2.549,.839),.019,.068,tint,PAINT,4)
		bezel(panel+Z*.087*s,X*1.223,UP*.374,.064,"eadaba",SALT,.008)
		frame(panel+Z*.089*s-UP*.212,X,UP,Vector2(2.437,.311),.008,.041,LINEN_KEY,TYPE,3)
		for x in [-1.,1.]:
			for y in [-.321,.325]:bolt(panel+Z*.102*s+X*1.164*x+UP*y,Z*s,.015)
	if oyster:
		for s in [-1.,1.]:
			var eave=panel+UP*.609+Z*s*.187
			frame(eave,X,Z*s-UP*.451,Vector2(3.014,.461),.073,.017,"764032",ROOF,2)
			for i in range(-11,12):
				var p=eave+X*.128*i+UP*.053
				strut(p-Z*.207*s+UP*.094,p+Z*.207*s-UP*.094,.027,"98624a",ROOF,6)
	else:
		plate(panel+UP*.522,Vector3(2.816,.103,.611),.092,WHITE,PAINT)
		for s in [-1.,1.]:
			var tube=panel+UP*.453+Z*.207*s
			strut(tube-X*1.221,tube+X*1.221,.023,LIGHT,GLOW)

const LINEN_KEY="f3e6c5"
func _frontage(oyster):
	var tone=RUSSET if oyster else INK
	for s in [-1.,1.]:
		for x in [2.031,3.92,5.786]:
			var p=Vector3(x*s,.0,9.331)
			_post(p,1.069)
		for h in [.147,.537,1.069]:
			var q=UP*h+Z*9.331
			strut(q+X*2.032*s,q+X*6.03*s,.048 if h>1. else .026,tone if h<1. else RAIL,SALT)
		var p=Vector3(2.011*s,.0,9.078)
		for y in [.43,.731,1.086]:
			var guide=p+UP*y
			cord([guide-Z*.531+UP*.063,guide-Z*.399+UP*.006,guide,guide+Z*.808,guide+Z*.961-UP*.043],.035,tone,SALT,7)
		_post(p-Z*.432,1.092)
		var cage=Vector3(s*2.816,.717,9.146)
		ring(cage,Z,.335,.071,"de612a",PAINT,25,8)
		ring(cage,Z,.427,.011,ROPELINE,ROPE,27,5)
		for j in range(4):
			var p0=cage+Vector3(cos(j*PI*.5),sin(j*PI*.5),.0)*.338
			var axis=Vector3(sin(j*PI*.5),-cos(j*PI*.5),.0)
			rod(p0-axis*.084,p0+axis*.084,.081,WHITE,REFLECTOR,9)
			strut(p0,p0+(p0-cage)*.311,.009,ROPELINE,ROPE,5)
		var post=p+X*.307*s
		var tray=Vector3(1.731*s,.019,8.811)
		for j in 6:
			for k in 3:
				var at=tray-X*s*(j*.069)-Z*(k*.068)
				rod(at-UP*.017,at,.021,OCHRE,SALT,7)
