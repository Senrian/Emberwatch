extends "res://tools/east29_traffic_forms.gd"
# 8.6 m GRP netter. Positive Z is aft, Y=0 is the design waterline.
# The offsets below are half breadths and sheer heights on frame stations.
const HULL="eadfc5"
const ANTIFOUL="8b3623"
const WHITE="eeebdc"
const RUBBER="343635"
const RUST="91542e"
const DECK="688674"
const OAK="ab7650"
const TARP="24616b"
const ROPE_WHITE="c7ba9a"
const OFFSETS=[[-4.46,.032],[-4.33,.206],[-4.02,.466],[-3.63,.708],[-2.82,1.041],[-1.59,1.354],[-.23,1.527],[1.49,1.546],[3.176,1.494],[4.03,1.424]]
const SHEER=[[-4.46,1.46],[-3.82,1.336],[-2.96,1.214],[-1.72,1.093],[-.31,1.038],[1.57,.977],[3.22,.946],[4.03,.922]]
const HELM=Vector3(.355,1.617,-1.021)
const DRUM=Vector3(.07,1.206,3.026)
const RF=Vector3(0.,3.235,.274)

func build():
	_sides()
	_pilot_house(false)
	_roof()
	_trim()
	_engine()
	piece("shell")
	_pilot_house(true)
	piece("windows")
	_wheelhouse()
	_gear()
	_bins()
	piece("rig")
	_wheel()
	piece("helm")
	_reel()
	piece("drum")
	_scanner()
	piece("scanner")
	_tail()
	piece("motor")
	_signal_buoy()
	piece("buoy")
	_floater()
	piece("float")
	return data

func rim(z,side):
	return Vector3(profile(OFFSETS,z)*side,profile(SHEER,z),z)

func _side_row(z,side):
	var p=rim(z,side)
	var h=p.y
	var w=absf(p.x)
	var bow=1.-smoothstep(-4.46,-2.23,z)
	var line=[]
	for v in [
		Vector3(.0,-.742,1.101),Vector3(.39,-.536,.883),Vector3(.76,-.362,.747),Vector3(.847,-.216,.656),
		Vector3(.874,.016,.483),Vector3(.903,.161,.361),Vector3(.943,h*.41,.246),Vector3(.966,h*.616,.122),
		Vector3(.982,h*.724,.074),Vector3(.987,h*.764,.067),Vector3(.991,h*.796,.059),Vector3(.998,h-.051,.019),
		Vector3(1.,h,.0),Vector3(.96,h+.029,.016),Vector3(.917,h+.02,.029),Vector3(.904,h-.031,.043),
		Vector3(.823,.631,.276),Vector3(.814,.591,.284),Vector3(.782,.566,.31),Vector3(.0,.566,.31)]:
		line.append(Vector3(side*v.x*w,lerpf(v.y,h,(1.-v.x)*bow*.466),z+bow*v.z))
	return line

func _sides():
	for s in [-1.,1.]:
		var frames=[]
		for i in 43:frames.append(_side_row(lerpf(-4.46,4.03,i/42.),s))
		for j in 19:
			var a=[]
			var b=[]
			for i in frames:
				a.append(i[j])
				b.append(i[j+1])
			var tint=ANTIFOUL if j<4 else HULL
			if j in [4,8,14]:tint=RUBBER
			if j in [5,9,18]:tint=WHITE
			if j in [6,7,10,11,12,13]:tint="eef1ea"
			if j in [15,16,17]:tint=DECK
			skin([a,b],tint,BODY if j in [6,7,10,11,12,13] else PAINT,false,false,s>0)
		var row=frames[-1]
		var end=[]
		for q in row:end.append(Vector3(.0,q.y,q.z))
		skin([row.slice(0,13),end.slice(0,13)],HULL,PAINT,false)
		skin([row.slice(12,19),end.slice(12,19)],DECK,PAINT,false)
		for a in [-3.93,-2.77,-1.01,.683,2.41,3.931]:
			var p=rim(a,s)
			strut(p-X*s*.084,p-X*s*.191-UP*(p.y-.569),.037,DECK,PAINT)
		var rail=[]
		for i in 33:
			var p=rim(lerpf(-4.38,4.03,i/32.),s)
			rail.append(p+Vector3(.0,-.045,.014))
		cord(rail,.041,RUBBER,TYRE,7)
		var accent=[]
		for q in rail:accent.append(q+UP*.014+X*s*.032)
		cord(accent,.009,ROPE_WHITE,PLAIN,4)
	# Reinforced transom, deck seams and foredeck crash bulkhead.
	frame(Vector3(.0,.836,3.971),X,UP,Vector2(2.789,.235),.123,.036,DECK,PAINT)
	strut(Vector3(-1.401,.937,4.031),Vector3(1.401,.937,4.031),.043,RUBBER,TYRE)
	for i in range(-9,10):
		var x=i*.13
		strut(Vector3(x,.567,.81),Vector3(x,.567,3.927),.0047,"807760",PAINT,4)
	var fore=[]
	for j in 13:
		var z=lerpf(-4.432,-2.133,j/12.)
		var width=profile(OFFSETS,z)*.894
		fore.append([Vector3(-width,1.077,z),Vector3(width,1.077,z)])
	skin(fore,HULL,PAINT,false)
	frame(Vector3(.0,.814,-2.134),X,UP,Vector2(2.085,.523),.069,.034,HULL,PAINT)
	for s in [-1.,1.]:
		var rail=[]
		for i in 21:
			var p=rim(lerpf(-4.427,-1.971,i/20.),s)+UP*.44
			rail.append(p)
			if i%5==0:strut(p,p-UP*.438,.021,CHROME,METAL)
		cord(rail,.022,CHROME,METAL,7)
		var edge=rail.back()
		cord([edge,edge+Z*.174-UP*.03,edge+Z*.269-UP*.234,edge+Z*.283-UP*.462],.022,CHROME,METAL,7)
	var cover=Vector3(.0,1.124,-3.164)
	plate(cover,Vector3(.782,.084,.86),.09,DECK,PAINT)
	bezel(cover+UP*.048,X*.329,Z*.372,.066,STEEL,METAL,.014)
	strut(cover+UP*.069-X*.126,cover+UP*.069+X*.126,.023,CHROME,METAL)
	rod(cover-Z*.701,cover-Z*.701+UP*.188,.082,CHROME,METAL)
	strut(cover-Z*.705+UP*.193-X*.161,cover-Z*.705+UP*.193+X*.161,.032,STEEL,METAL)

func window(c,u,v,bend,glazing):
	if glazing:
		pane(c,u,v,bend,"78949c")
	else:
		bezel(c,u,v,bend,SEAL,TYRE,.027)
		bezel(c,u*1.061,v*1.063,bend+.014,WHITE,PAINT,.031)

func _pilot_house(glazing):
	var rise=Vector3(.0,.453,.112)
	for s in [-1.,1.]:
		var front=Vector3(s*.511,2.113,-1.783)
		window(front,X*.462,rise,.056,glazing)
		for z in [-1.127,.021]:window(Vector3(1.026*s,2.114,z),Z*.525,UP*.446,.064,glazing)
		window(Vector3(.689*s,2.017,.639),X*.252,UP*.421,.051,glazing)
		if glazing:continue
		var coaming=Vector3(s*.981,1.113,-.614)
		frame(coaming,Z,UP,Vector2(2.515,1.096),.117,.054,WHITE,PAINT)
		frame(coaming+X*s*.06+UP*.394,Z,UP,Vector2(2.441,.163),.019,.036,"ffffff",BODY)
		for z in [-1.739,-.561,.56]:
			var c=Vector3(s*.98,2.046,z)
			frame(c,Z,UP,Vector2(.149,1.115),.106,.028,WHITE,PAINT)
		frame(Vector3(s*.697,1.1,.602),X,UP,Vector2(.699,1.091),.095,.046,WHITE,PAINT)
		for x in [.345,.97]:
			var c=Vector3(x*s,1.641,.603)
			frame(c,X,UP,Vector2(.132,2.115),.113,.031,WHITE,PAINT)
		var lower=Vector3(s*.473,1.636,-1.934)
		strut(lower,lower+Vector3(-s*.183,.682,.179),.016,DARK,METAL)
		slat(lower+Vector3(-s*.183,.32,.086),lower+Vector3(-s*.183,.926,.234),.022,SEAL,TYRE)
		var grip=Vector3(1.078*s,1.147,.011)
		cord([grip,grip+X*s*.12,grip+X*s*.12+UP*1.264,grip+UP*1.264],.023,CHROME,METAL)
	if glazing:return
	frame(Vector3(.0,1.113,-1.847),X,UP,Vector2(2.03,1.103),.135,.057,HULL,PAINT)
	for x in [-.969,.0,.969]:
		frame(Vector3(x,2.113,-1.791),X,rise,Vector2(.076,1.142),.101,.023,WHITE,PAINT)
	frame(Vector3(.0,2.495,.62),X,UP,Vector2(2.031,.171),.083,.027,HULL,PAINT)

func _roof():
	var roof=Vector3(.0,2.617,-.557)
	plate(roof,Vector3(2.381,.133,2.853),.167,WHITE,PAINT)
	bezel(roof,X*1.191,Z*1.423,.157,"f8f9fb",BODY,.028)
	for side in [-1.,1.]:
		var edge=roof+X*1.034*side
		var lamp=edge+UP*.078-Z*1.113
		lathe(lamp,UP,[[.0,.091],[.039,.088],[.146,.083],[.167,.062],[.177,.0]],"ff3917" if side<.0 else "25e38b",DRL,11)
		rod(lamp+UP*.162,lamp+UP*.183,.071,STEEL,METAL)
		# Antenna stays and folded radar arch.
		cord([edge-Z*.584,edge+UP*.155-Z*.584,edge+UP*.155+Z*.759,edge+Z*.759],.019,CHROME,METAL)
		var deck=RF+X*.261*side
		strut(edge+Z*.815,deck-UP*.168,.029,WHITE,PAINT)
		strut(deck-UP*.168,RF-UP*.186,.027,CHROME,METAL)
		var light=edge+Z*1.37
		frame(light,X,UP,Vector2(.306,.142),.128,.037,DARK,PLAIN)
		frame(light+Z*.068,X,UP,Vector2(.266,.101),.017,.018,"ffebac",DRL)
	rod(RF-UP*.57,RF-UP*.081,.071,WHITE,PAINT,11)
	rod(RF-UP*.124,RF-UP*.087,.161,STEEL,METAL)
	var radio=roof+X*.836+Z*.628
	rod(radio,radio+UP*.241,.046,CHROME,METAL)
	rod(radio+UP*.175,radio+UP*1.871,.018,HULL,PAINT,7,.006)
	rod(radio+UP*1.872,radio+UP*1.923,.021,AMBER,DRL,8)
	# Rubberised canvas valise and emergency ring on roof.
	var kit=roof+Vector3(-.186,.148,-.55)
	plate(kit,Vector3(.832,.182,.769),.143,"914025",CANVAS)
	for x in [-.313,.285]:
		bezel(kit+X*x,Z*.394,UP*.11,.069,ROPE_WHITE,ROPE,.017)
	_lifering(kit+UP*.158,UP,.313)
	var spotlight=roof+Vector3(.0,.162,-1.224)
	rod(spotlight+Z*.143,spotlight-Z*.196,.094,STEEL,METAL,12,.164)
	rod(spotlight-Z*.192,spotlight-Z*.203,.147,COOL,DRL,14)

func _lifering(c,n,r):
	var h=perpendicular(n)
	var v=h.cross(n)
	ring(c,n,r,.063,"ec5a24",PLAIN,26,8)
	var lashing=[]
	for j in 4:
		var a=PI*.5*j+.426
		var radial=h*cos(a)+v*sin(a)
		var tangent=v*cos(a)-h*sin(a)
		for s in range(-2,3):ring(c+radial*r+tangent*.019*s,tangent,.061,.011,"f1e0c0",ROPE,11,4)
		for k in 5:
			var b=a+k*PI*.1
			var d=r+.075+.031*sin(PI*k/5.)
			lashing.append(c+h*d*cos(b)+v*d*sin(b))
	cord(lashing,.009,ROPE_WHITE,ROPE,5,true)

func _trim():
	for s in [-1.,1.]:
		for z in [-2.116,-.028,1.637,3.417]:
			var p=rim(z,s)
			var fender=p+Vector3(.154*s,-.473,.036)
			cord([p-X*s*.096,p+UP*.051,p+X*s*.104-UP*.033,fender+UP*.231],.014,ROPE_WHITE,ROPE)
			lathe(fender,UP,[[-.289,.022],[-.253,.086],[-.197,.119],[.137,.122],[.182,.116],[.227,.083],[.261,.037]],WHITE if z<.0 or z>2. else "29779a",PAINT,10)
			lathe(fender,UP,[[.179,.118],[.19,.12],[.234,.096],[.265,.066],[.292,.031],[.297,.0]],"203f56",PAINT,10)
		var b=rim(3.733,s)
		plate(b,Vector3(.126,.044,.249),.026,CHROME,METAL)
		for z in [-.084,.084]:rod(b+Z*z,b+Z*z+UP*.078,.026,STEEL,METAL)
		strut(b+UP*.094-Z*.148,b+UP*.094+Z*.148,.029,CHROME,METAL)
		# Side number boards flush to the tumblehome.
		frame(Vector3(1.515*s,.668,.807),Z,Vector3(.211*s,1.,.0),Vector2(1.232,.298),.032,.039,"f5eee1",PAINT)
		var hoop=[]
		for j in 7:
			var p=rim(1.156+j*.431,s)
			if j%2==0:strut(p,p+UP*.188,.023,STEEL,METAL)
			hoop.append(p+UP*.188)
		cord(hoop,.022,CHROME,METAL)
	_lifering(Vector3(-.699,1.486,.743),Z,.279)

func _engine():
	for s in [-1.,1.]:
		var p=Vector3(s*.563,.652,4.072)
		frame(p,X,UP,Vector2(.411,.651),.156,.064,STEEL,METAL)
		strut(p,p+Z*.279,.082,STEEL,METAL)
		var hose=p-X*s*.142
		cord([hose-UP*.117,hose+UP*.412-Z*.17,hose+UP*.532-Z*.095,hose+UP*.401+Z*.133,hose+UP*.185+Z*.297],.028,DARK,TYRE)

func _tail():
	lathe(O,UP,[[-.483,.0],[-.421,.123],[-.292,.148],[-.203,.191],[.18,.203],[.25,.196],[.32,.148],[.343,.047],[.343,.0]],"273943",METAL,17,.0,false,1.388)
	ring(O-UP*.191,UP,.191,.014,"a7adae",METAL,18,6,1.388)
	for s in [-1.,1.]:
		strut(Vector3(s*.201,.042,.122),Vector3(s*.201,.124,-.103),.016,"f1e7c1",REFLECTOR)
		strut(Vector3(s*.197,.008,.122),Vector3(s*.197,.09,-.103),.012,"db3121",PAINT)
	lathe(O,UP,[[-.923,.076],[-.817,.091],[-.421,.071],[-.347,.121]],ATRIM,METAL,11,.0,false,1.711)
	var c=UP*-.899
	rod(c-Z*.158,c+Z*.153,.069,STEEL,METAL,8)
	for n in 3:
		var f=X*cos(n*TAU/3.)+UP*sin(n*TAU/3.)
		frame(c+f*.121+Z*.141,f,Z.cross(f)+Z*.61,Vector2(.131,.101),.014,.047,STEEL,METAL)

func _wheelhouse():
	var dash=Vector3(.0,1.342,-1.331)
	frame(dash,X,UP,Vector2(1.863,.498),.441,.068,"447374",PAINT)
	frame(dash+Z*.213,X,UP,Vector2(1.623,.381),.073,.051,DARK,METAL)
	for x in [-.642,-.394,-.2,.011,.694,.814]:
		var c=dash+Vector3(x,.086,.267)
		var size=.074 if x<.671 else .044
		rod(c,c+Z*.019,size,CHROME,METAL,18)
		rod(c+Z*.02,c+Z*.025,size*.877,DARK,PLAIN,17)
		var angle=x*1.431
		strut(c+Z*.026,c+Z*.028+Vector3(sin(angle),cos(angle),.0)*size*.786,.004,"d95717",DRL)
		for i in 7:
			var a=i*PI/6.
			var d=X*cos(a)+UP*sin(a)
			strut(c+Z*.029+d*size*.73,c+Z*.029+d*size*.856,.003,"f6ece0",GLOW,4)
		rod(c-UP*.195,c-UP*.195+Z*.031,.027,"da8737" if x<.0 else "387b52",PLAIN,9)
	var display=Vector3(-.331,1.692,-1.311)
	var normal=Vector3(.0,1.,-.261)
	frame(display,X,normal,Vector2(.63,.347),.084,.031,SEAL,PLAIN)
	frame(display+Z*.047,X,normal,Vector2(.558,.29),.012,.011,"123441",GLOW)
	for i in 4:
		var p=display+Vector3(.0,-.116+.063*i,.057+.261*(.116-.063*i))
		strut(p-X*.268,p+X*.268,.002,"497680",GLOW,4)
	var path=[]
	for i in 21:
		var p=-.057+.017*cos(i*.78)+.026*sin(i*.33)
		path.append(display+Vector3((i-10.)*.026,p,.061-p*.261))
	cord(path,.0041,"e4b535",GLOW,5)
	strut(HELM,HELM-Z*.221,.036,STEEL,METAL)
	var seat=Vector3(.355,1.256,-.442)
	rod(seat-UP*.673,seat,.061,STEEL,METAL)
	plate(seat,Vector3(.557,.137,.482),.086,"304e59",LEATHER)
	frame(seat+Vector3(.0,.268,.249),X,Vector3(.0,1.,.165),Vector2(.516,.513),.111,.077,"304e59",LEATHER)
	var lever=Vector3(.786,1.282,-.826)
	frame(lever,X,UP,Vector2(.166,.188),.31,.044,CHROME,METAL)
	rod(lever,lever+UP*.277-Z*.094,.018,STEEL,METAL)
	ball(lever+UP*.273-Z*.094,Vector3(.042,.044,.057),"a22f1b",LEATHER,9)
	for j in 3:
		var x=-.76+j*.187
		strut(Vector3(x,.842,-1.663),Vector3(x,.753,-1.284),.017,STEEL,METAL)

func _wheel():
	ring(O,Z,.221,.022,"624638",LEATHER,29,7)
	for j in 5:
		var a=j*TAU/5.
		var ray=X*sin(a)+UP*cos(a)
		strut(O,ray*.216,.013,CHROME,METAL)
	rod(-Z*.033,Z*.033,.048,CHROME,METAL,13)
	rod(Z*.033,Z*.039,.04,"184747",METAL,11)

func _gear():
	# Stern net hauler, davit rollers and the yellow safety guard.
	for s in [-1.,1.]:
		var end=DRUM+X*.858*s
		for z in [-.261,.282]:
			slat(end-Z*z-UP*.621,end+UP*.087,.082,"578084",PAINT)
		rod(end-X*.047,end+X*.046,.152,STEEL,METAL,11)
		var arm=Vector3(s*1.081,.589,3.364)
		slat(arm,arm+UP*1.013+Z*.213,.077,STEEL,METAL)
		slat(arm+UP*.633+Z*.156,arm-Z*.53,.059,STEEL,METAL)
		frame(arm+UP*.883+Z*.209,Z,UP,Vector2(.213,.304),.047,.018,YELLOW,PAINT)
		var q=arm+UP*.921+Z*.209
		rod(q+X*.032,q-X*.032,.074,STEEL,METAL)
	var cross=Vector3(.0,1.51,3.573)
	rod(cross-X*1.073,cross+X*1.073,.056,STEEL,METAL,9)
	for x in range(-5,6):
		var p=cross+X*x*.172
		rod(p-X*.081,p+X*.08,.069,"91452c" if x%2==0 else "c27843",PLAIN,9)
	# Two handline spools along the after rail, with real layers of line.
	for s in [-1.,1.]:
		var spool=Vector3(1.123*s,1.173,2.211)
		rod(spool-UP*.596,spool+UP*.144,.061,STEEL,METAL)
		for i in [-1.,1.]:rod(spool+UP*.092*i,spool+UP*.113*i,.154,"b87d37",METAL,11)
		for i in range(-3,4):ring(spool+UP*i*.026,UP,.104+.006*cos(float(i)),.015,ROPE_WHITE,ROPE,13,5)
		var a=spool+UP*.154
		strut(a,a-X*.187*s,.013,CHROME,METAL)
		rod(a-X*.184*s,a-X*.184*s+UP*.079,.022,DARK,PLAIN)

func _bins():
	for box in [[Vector3(-.776,.721,1.393),"39699b",.063],[Vector3(-.76,.721,2.056),"56887a",-.053],[Vector3(.782,.722,1.39),"c86932",-.182]]:
		push(box[0],Vector3(.0,box[2],.0))
		var tint=box[1]
		plate(-UP*.134,Vector3(.811,.039,.556),.063,tint,PLAIN)
		for y in [-.112,.066,.141]:
			bezel(UP*y,X*.398,Z*.266,.054,tint,PLAIN,.023)
		for s in [-1.,1.]:
			for j in range(-6,7):
				var x=.058*j
				slat(Vector3(x,-.104,s*.266),Vector3(x,.138,s*.266),.024,tint,PLAIN)
			for j in range(-3,4):
				var z=.057*j
				slat(Vector3(s*.389,-.114,z),Vector3(s*.389,.139,z),.028,tint,PLAIN)
		if box[1]=="39699b":
			for j in 5:
				var at=Vector3(-.227+j*.108,.084+.023*sin(j*1.45),.016*cos(j*.71))
				ball(at,Vector3(.069,.073,.193),"90a0a1",METAL,9)
				frame(at+Z*.169,X,UP,Vector2(.102,.047),.063,.019,"687372",PLAIN)
				ball(at+UP*.046-Z*.122,Vector3.ONE*.014,"152125",PLAIN,7)
		else:
			for j in 3:
				var center=Vector3(-.188+j*.182,.137-.023*j,.09*sin(j*2.793))
				ball(center,Vector3(.11,.106,.117),"eb6c24" if j%2==0 else "d6c4a6",PLAIN,10,.078)
				ring(center,UP,.108,.008,ROPE_WHITE,ROPE,12,4)
		pop()
	var p=Vector3(-.944,.6,-.137)
	for i in 5:
		ring(p+UP*.036*i,UP,.233+.013*cos(i*1.23),.021,ROPE_WHITE,ROPE,20,4)
	cord([p+UP*.156+X*.197,p+X*.321,p+X*.478+Z*.378,p+X*.261+Z*.633,p+X*.667+Z*.732],.016,ROPE_WHITE,ROPE,5)

func _reel():
	rod(-X*.91,X*.91,.087,STEEL,METAL,12)
	for s in [-1.,1.]:
		rod(X*.733*s,X*.782*s,.34,"368c88",PAINT,19)
		ring(X*.786*s,X,.312,.019,STEEL,METAL,23,6)
		for j in 6:
			var a=j*TAU/6.
			var p=X*.789*s
			slat(p,p+(UP*cos(a)+Z*sin(a))*.312,.026,"739591",METAL)
	rod(-X*.723,X*.723,.236,"386659",CANVAS,23)
	for j in range(-14,15):
		var q=X*(j*.0491)
		ring(q,X,.249+.007*sin(j*1.17),.016,"689d7d",ROPE,16,4)
		if j%3==0:
			var a=j*1.38
			var radial=UP*cos(a)+Z*sin(a)
			ball(q+radial*.27,Vector3(.053,.044,.052),"de8f33",PLAIN,8,.034)
	for j in 17:
		var marks=[]
		for i in 13:
			var a=j*TAU/17.+i*.093
			marks.append(X*(i-6.)*.117+(UP*cos(a)+Z*sin(a))*.259)
		cord(marks,.0061,"94aa7f",ROPE,4)

func _scanner():
	lathe(O,UP,[[-.082,.071],[-.065,.171],[.031,.192],[.055,.143],[.066,.0]],WHITE,PAINT,15)
	plate(UP*.103,Vector3(.991,.117,.155),.067,HULL,PAINT)
	for s in [-1.,1.]:
		frame(UP*.114+Z*.077*s,X,UP,Vector2(.369,.069),.014,.014,"357784",PAINT)

func _signal_buoy():
	lathe(O,UP,[[-.373,.091],[-.153,.275],[.016,.291],[.129,.273],[.294,.181],[.346,.053]],"f4f1ea",BODY,13,.03)
	ring(UP*.112,UP,.271,.017,"f6e4b1",REFLECTOR,14)
	rod(UP*.291,UP*1.684,.023,STEEL,METAL,7)
	for i in 4:
		var y=.353+i*.221
		rod(UP*y,UP*(y+.175),.037,"f5e6bc" if i%2==0 else "214950",REFLECTOR,8)
	var flags=[]
	for i in 8:
		var u=i/7.
		var p=Vector3(u*.571,1.537-u*.131,.071*sin(u*6.51))
		flags.append([p-UP*(.294-u*.147),p])
	skin(flags,"eef1ec",BODY,false)
	lathe(UP*1.73,UP,[[-.084,.034],[.0,.076],[.079,.073],[.109,.019],[.112,.0]],"ffee95",DRL,10)

func _floater():
	lathe(O,X,[[-.11,.023],[-.086,.064],[-.061,.082],[.061,.082],[.086,.064],[.11,.023]],"f16c28",PLAIN,10)
	ring(O,X,.081,.009,"faf0d7",REFLECTOR,10,4)
