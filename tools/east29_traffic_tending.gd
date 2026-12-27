extends "res://tools/east29_traffic_portgear.gd"
# Aid to navigation, separate acrylic optic, small hydraulic net lifter,
# and the three objects in the local shipwrights' log.
const GOLD="bf9253"
const JET="23343b"
const SUN="fb7227"
const BRASS="cea567"
const OXIDE="52746a"
const SILVER="bbc2bd"
const BLANK="f4e8c6"
const TINT="785234"

func build():
	for near in [true,false]:
		_station(near)
		piece("station" if near else "station_far")
	_lamp()
	piece("lens")
	_lift()
	piece("davit")
	for j in 2:
		var x=X*(-.009+.018*j)
		strut(x,x-UP,.013,ROPELINE,ROPE,6)
	piece("tackle")
	_sling()
	piece("sling")
	_compass()
	piece("compass")
	_bell()
	piece("bell")
	_chronometer()
	piece("clock")
	return data

func _station(fine):
	var n=31 if fine else 13
	lathe(O,UP,[[-2.187,.064],[-1.941,.106],[-.791,.208],[-.442,.782],[-.237,.955],[.251,.931],[.386,.852],[.392,.0]],"b6542b",SALT,n)
	lathe(O,UP,[[.16,.944],[.178,.975],[.202,.971],[.224,.94]],"373631",TYRE,n)
	lathe(O,UP,[[.276,.926],[.306,.921],[.314,.923],[.33,.899]],CREAM,TYPE,n)
	lathe(O,UP,[[.383,.517],[.53,.461],[.647,.344],[.713,.337],[.749,.0]],SUN,SALT,n)
	for i in 4:
		var d=X.rotated(UP,i*PI*.5+PI*.25)
		var side=UP.cross(d)
		var boot=d*.467+UP*.45
		var tip=d*.279+UP*2.871
		strut(boot,tip,.046,SUN,SALT,7)
		var next=boot.rotated(UP,PI*.5)
		strut(boot+UP*.042,tip.rotated(UP,PI*.5),.023,"d45d38",SALT,6)
		var buoy=d*.72+UP*.398
		ring(buoy,side,.091,.022,GALV,METAL,11,4)
		if not fine:continue
		strut(tip,tip+UP*.41,.023,STEEL,METAL)
		bolt(boot+side*.087,UP,.031)
		bolt(boot-side*.087,UP,.031)
		for j in 5:
			var h=lerpf(.153,.93,j*.25)
			var a=boot.lerp(tip,h)
			strut(a,a.rotated(UP,PI*.5),.018,SUN,SALT)
		# Sloped panel rails, individual cells and north-facing edge seal.
		if i%2==0:
			var p=(boot+tip)*.5+d*.18+UP*.271
			var v=UP+d*.25
			frame(p,side,v,Vector2(.756,1.071),.048,.044,GALV,METAL)
			frame(p+d*.032,side,v,Vector2(.681,1.012),.023,.013,"234466",GLASS)
			for k in range(-3,4):
				var mid=p+d*.048+v*(k*.121)
				strut(mid-side*.302,mid+side*.302,.004,"6a8ebb",METAL,5)
			for k in range(-2,3):
				var mid=p+d*.048+side*k*.125
				strut(mid-v*.473,mid+v*.473,.005,"6a8ebb",METAL,5)
			for y in [-.423,.414]:
				strut(p+v*y-d*.224,p+v*y,.022,STEEL,METAL)
	lathe(O,UP,[[2.697,.188],[2.793,.399],[2.813,.533],[2.869,.541],[2.922,.486],[2.943,.187]],SUN,SALT,n)
	lathe(O,UP,[[2.929,.291],[3.109,.222],[3.128,.891*.277],[3.169,.224]],CREAM,TYPE,n)
	if fine:
		for j in 12:
			var q=UP*2.925+X.rotated(UP,j*TAU/12.)*.416
			bolt(q,UP,.027,STEEL)
		for h in [.171,.271,.319]:
			var center=UP*h
			ring(center,UP,.945-h*.062,.013,STEEL,METAL,33,5)
		for s in [-1.,1.]:
			var a=Vector3(.198*s,.397,.41)
			var b=Vector3(.198*s,2.881,.272)
			strut(a,b,.024,GALV,METAL,7)
		for j in 9:
			var p=Vector3(.0,.53+j*.267,.426-j*.018)
			strut(p-X*.211,p+X*.211,.019,GALV,METAL,7)
	else:
		for j in [-1.,1.]:
			frame(UP*1.776+Z*j*.471,X,UP,Vector2(.591,.994),.076,.026,"294460",GLASS)
	for h in [.7,2.86,3.282]:
		ring(UP*h,UP,.516 if h<.8 else .446,.022,WHITE if h<.8 else SUN,PAINT,13,4)
	for i in 4:
		var d=X.rotated(UP,i*PI*.5+PI*.25)
		strut(d*.441+UP*2.821,d*.441+UP*3.318,.02,SUN,PAINT,5)

func _lamp():
	lathe(O,UP,[[.0,.186],[.041,.213],[.318,.211],[.399,.169],[.416,.072],[.418,.0]],"ffab49",GLINT,21)
	for j in 7:
		ring(UP*(.061+.042*j),UP,.218,.021,"fffbd9",GLINT,19,5)
	for i in 4:
		var p=X.rotated(UP,PI*.5*i)*.26
		strut(p,p*.671+UP*.38,.012,GALV,METAL,5)
	lathe(O,UP,[[.377,.247],[.429,.224],[.468,.147],[.493,.0]],STEEL,METAL,21)

func _lift():
	# Origin is the working deck abeam the starboard handline drum.
	var foot=Vector3(1.171,.568,2.827)
	var elbow=Vector3(1.36,2.426,2.793)
	var end=Vector3(2.493,2.877,2.791)
	lathe(foot,UP,[[.0,.133],[.112,.133],[.176,.076],[.617,.072],[.721,.063]],STEEL,METAL,11)
	strut(foot+UP*.33,elbow,.066,TEAL,SALT)
	strut(foot+UP*.643,foot-X*.406,.046,GALV,SALT)
	for s in [-1.,1.]:
		var pivot=elbow+Z*s*.053
		slat(pivot,end+Z*s*.059,.083,YELLOW,SALT,.107)
		bolt(pivot+Z*s*.058,Z*s,.041)
		var cyl=foot+UP*.793+X*.079+Z*.041*s
		var rod_end=elbow.lerp(end,.599)+Z*.047*s
		strut(cyl,cyl.lerp(rod_end,.639),.038,TEAL,SALT)
		strut(cyl.lerp(rod_end,.589),rod_end,.026,CHROME,METAL)
		bolt(end+Z*s*.091,Z*s,.049)
		ring(end+Z*s*.039,Z,.109,.015,STEEL,METAL,19,5)
	rod(end-Z*.047,end+Z*.047,.091,SEAL,TYRE,19)
	var spool=Vector3(1.262,1.707,2.79)
	rod(spool-Z*.109,spool+Z*.109,.119,GALV,METAL,17)
	for i in range(-4,5):
		var p=spool+Z*i*.021
		ring(p,Z,.129+sin(float(i)*1.826)*.004,.013,ROPELINE,ROPE,17,5)
	for i in [-1.,1.]:
		var p=spool+Z*.127*i
		rod(p-Z*.021,p+Z*.021,.174,YELLOW,SALT,19)
	cord([spool-X*.125,elbow-X*.042+UP*.073,elbow+UP*.093,end+UP*.109,end+X*.099+UP*.038,end+X*.101],.016,ROPELINE,ROPE,7)

func _sling():
	# Catenary strap and hook. All recovered objects reference the eye.
	var hook=UP*.624
	ring(hook,Z,.073,.013,GOLD,METAL,17,6)
	strut(hook+UP*.048,hook+UP*.15,.014,STEEL,METAL)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var toe=Vector3(.293*s,.056,.248*t)
			cord([hook,hook+Vector3(.038*s,-.072,.027*t),toe+UP*.171,toe],.012,"b3824f",ROPE,6)
		var a=Vector3(.293*s,.046,-.256)
		slat(a,a+Z*.51,.069,"9b6231",LEATHER,.027)
	plate(UP*.053,Vector3(.727,.056,.597),.031,SEAR,WOOD)

func _compass():
	plate(UP*.129,Vector3(.654,.101,.563),.027,"71462b",WOOD)
	plate(UP*.212,Vector3(.606,.114,.51),.016,TINT,WOOD)
	var c=UP*.253
	lathe(c,UP,[[.0,.211],[.139,.237],[.178,.232],[.192,.211],[.192,.196],[.128,.18],[.121,.0]],GOLD,METAL,34,.0,true)
	rod(c+UP*.115,c+UP*.132,.201,BLANK,PAPER,29)
	for j in 32:
		var d=X.rotated(UP,j*TAU/32.)
		var p=c+d*.186+UP*.134
		strut(p,p-d*(.026 if j%4==0 else .012),.004,INK,PAINT,4)
		if j%4==0:
			var f=c+UP*.133
			var tip=f+d*(.146 if j%8==0 else .093)
			var side=UP.cross(d)*.026
			skin([[f-side,f,f+side],[tip-side*.07,tip+UP*.001,tip+side*.07]],INK if j else FIRE,PAINT,false)
	var pin=c+UP*.144
	strut(pin-Z*.148,pin,.011,FIRE,PAINT)
	strut(pin,pin+Z*.148,.011,JET,PAINT)
	bolt(pin,UP,.021,GOLD)
	for s in [-1.,1.]:
		var arm=c+X*.283*s
		rod(arm,arm+UP*.136,.021,BRASS,METAL,9)
		strut(arm+UP*.093,arm+UP*.093-X*.062*s,.024,OXIDE,METAL)
		for t in [-1.,1.]:bolt(arm+UP*.018+Z*t*.221,UP,.015)

func _bell():
	var p=UP*.092
	lathe(p,UP,[[.0,.256],[.017,.259],[.028,.251],[.071,.214],[.169,.169],[.296,.139],[.326,.124],[.372,.067],[.386,.0]],GOLD,METAL,32)
	for band in [[.034,.249],[.117,.186],[.286,.144],[.312,.141]]:
		ring(p+UP*band[0],UP,band[1],.009,OXIDE if band[0]<.1 else BRASS,METAL,29,6)
	var eye=p+UP*.419
	ring(eye,Z,.061,.021,BRASS,METAL,19,6)
	for s in [-1.,1.]:
		frame(p+Vector3(.0,.201,.157*s),X,UP- Z*.272*s,Vector2(.184,.067),.013,.009,"94704a",METAL)
		for i in 4:bolt(p+Vector3((i-1.5)*.044,.201,.168*s),Z*s,.008,OXIDE)

func _chronometer():
	var p=UP*.322
	lathe(p,Z,[[-.13,.171],[-.082,.216],[.112,.214],[.141,.211],[.169,.222],[.191,.216],[.191,.183]],OXIDE,METAL,28)
	ring(p+Z*.173,Z,.213,.017,GOLD,METAL,28,6)
	rod(p+Z*.138,p+Z*.154,.19,BLANK,PAPER,29)
	var dial=p+Z*.161
	for i in 12:
		var d=UP.rotated(Z,float(i)*TAU/12.)
		strut(dial+d*.137,dial+d*.175,.009,"3a4042",PAINT,5)
	strut(dial,dial+X*.072+UP*.034,.013,DARK,METAL)
	strut(dial,dial-X*.108+UP*.051,.008,TEAL,METAL)
	strut(dial,dial+X*.006-UP*.13,.004,FIRE,PAINT)
	bolt(dial+Z*.007,Z,.016,GOLD)
	for s in [-1.,1.]:
		var a=p+X*s*.151-UP*.201
		plate(a,Vector3(.136,.062,.281),.021,TINT,WOOD)
		strut(a,a+UP*.187+X*s*.083,.026,BRASS,METAL)
