extends "res://tools/east29_traffic_forms.gd"
# Ten-metre low-entry electric bus. The full-height plug doors have clear
# openings through the wall and a low step. Each leaf slides separately.
const ZF=-5.16
const ZR=5.16
const WHEEL=[-2.782,2.838]
const DOOR=[-3.914,.978]
const STRIPS=[[-4.967,-4.496],[-3.332,.396],[1.56,4.974]]
const DARK_GREEN="135346"
const CHAIR="27766c"
const GRIP="edbe44"
const LINE="a6cf8a"
const FLOOR="5f7477"

func build():
	_sides(false)
	_roof(false)
	_face(false)
	_mirrors()
	piece("body")
	_windows(false)
	piece("glass")
	_doors(false)
	piece("leaf")
	_doors(true)
	piece("leaf_glass")
	_inside()
	_cab()
	piece("inside")
	_pole_grips()
	piece("grips")
	_wiper()
	piece("wiper")
	wheel(.467,.269,0)
	piece("wheel")
	_sides(true)
	_roof(true)
	_face(true)
	_windows(true)
	for side in [-1.,1.]:
		for z in WHEEL:
			push(Vector3(1.142*side,.467,z),Vector3(.0,PI if side<0. else .0,.0))
			wheel(.467,.272,0,true)
			pop()
	piece("far")
	return data

func _wheel_height(z):
	var d=minf(absf(z-WHEEL[0]),absf(z-WHEEL[1]))
	return .273 if d>.542 else .47+sqrt(maxf(.0,.542*.542-d*d))

func _belt(side,a,b,low):
	var count=ceili((b-a)/(.491 if low else .221))
	var zs=PackedFloat32Array()
	for j in count+1:zs.append(lerpf(a,b,j/float(count)))
	for z in WHEEL:
		for sign0 in [-1.,1.]:
			var q=z+.543*sign0
			if q>a and q<b:zs.append(q)
		if not low:
			for i in 21:
				var q=z+.542*cos(PI*i/20.)
				if q>a and q<b:zs.append(q)
	zs.sort()
	var hull=[]
	var top=[]
	var sweep=[]
	var stripe=[]
	for z in zs:
		var h=_wheel_height(z)
		var x=1.25*side
		var t=(z+5.16)/10.32
		var y=1.007+.203*smoothstep(.642,1.,t)-.053*sin(t*8.91)
		var w=maxf(y,h+.018)
		var bottom=minf(w-.017,h)
		var p=Vector3(x,w,z)
		hull.append([Vector3(x*.967,bottom,z),Vector3(x*.988,bottom+.009,z),Vector3(x,bottom+.021,z),p])
		sweep.append([p,p+UP*.049])
		stripe.append([p+UP*.049,p+UP*.068])
		top.append([p+UP*.068,Vector3(x,1.31,z)])
	skin(hull,GREEN,PAINT,false,false,side<0.)
	skin(top,PALE,PAINT,false,false,side<0.)
	skin(sweep,LINE,PAINT,false,false,side<0.)
	skin(stripe,DARK_GREEN,PAINT,false,false,side<0.)
	if low:return
	strut(Vector3(1.247*side,1.277,a),Vector3(1.247*side,1.277,b),.018,SEAL,TYRE,6)
	for z in WHEEL:
		if z<a or z>b:continue
		var lip=[]
		var inner=[]
		for i in 27:
			var t=PI*i/26.
			var p=Vector3(x_side(side),.468+.542*sin(t),z+.542*cos(t))
			lip.append(p)
			inner.append(p-X*side*.345)
		for edge in [0,-1]:
			var end=lip[edge]-UP*.183
			if edge==0:
				lip.push_front(end)
				inner.push_front(end-X*side*.345)
			else:
				lip.append(end)
				inner.append(end-X*side*.345)
		skin([inner,lip],SEAL,TYRE,false)
		cord(lip,.022,DARK_GREEN,TYRE,6)
	for j in 2:
		var v=lerpf(a,b,(j+.5)/2.)
		if _wheel_height(v)>.29:continue
		var c=Vector3(1.252*side,.659,v)
		var w=minf(.381,(b-a)*.161)
		if w<.163:continue
		bezel(c,Z*w,UP*.269,.024,"25594c",GREY,.006)
		plate(c+UP*.18,Vector3(.018,.039,.119),.005,DARK_GREEN,GREY)
		for t in [-1.,1.]:bolt(c+Z*(w-.077)*t+UP*.241,X*side,.011)

func x_side(side):
	return side*1.256

func _sides(low):
	for side in [-1.,1.]:
		var bands=STRIPS if side>0. and not low else [[-4.967,4.974]]
		for band in bands:_belt(side,band[0],band[1],low)
		# Side lamp rail and white fascia above the windows.
		var cap=[]
		for j in 15:
			var z=lerpf(-4.977,4.98,j/14.)
			var row=[]
			for q in [[1.235,2.465],[1.245,2.477],[1.248,2.599],[1.231,2.728],[1.189,2.806],[1.137,2.849]]:
				row.append(Vector3(q[0]*side,q[1],z))
			cap.append(row)
		skin(cap,PALE,PAINT,false,false,side<0.)
		strut(Vector3(1.232*side,2.589,-4.989),Vector3(1.232*side,2.589,4.976),.024,GREEN,PAINT,6)
		var rear=Vector3(1.244*side,.751,4.213)
		frame(rear,Z,UP,Vector2(1.187,.541),.026,.05,DARK_GREEN,DUCT,2)
		if low:continue
		for i in 12:
			var p=rear+X*side*.02+UP*(i-5.5)*.041
			strut(p-Z*.547,p+Z*.547,.009,GREEN,PAINT,5)
		for z in [-4.817,-2.113,.023,1.844,4.591]:
			var c=Vector3(x_side(side),.492,z)
			frame(c,Z,UP,Vector2(.119,.043),.016,.017,AMBER,REFLECTOR,2)
		for z in [-4.707,4.678]:
			layer=side
			ball(Vector3(1.245*side,2.698,z),Vector3(.023,.027,.074),AMBER,FLASH,9)
			layer=.0
		for j in 9:
			var t=j/8.
			var p=Vector3(1.255*side,.828-.223*t,-1.57+.166*j)
			var d=Vector3(.0,.21+.239*t,.169)
			var base=Vector3(.0,-.039,.037)
			skin([[p,p+base],[p+d,p+d+base]],"c3de8f" if j%2 else "91c99e",PAINT,false)
	for z in DOOR:
		var stop=Vector3(1.201,.318,z)
		if low:continue
		plate(stop,Vector3(.194,.044,1.183),.016,CARBON,TYRE)
		strut(stop+X*.084+UP*.021-Z*.58,stop+X*.084+UP*.021+Z*.58,.013,YELLOW,PAINT)
		for s in [-1.,1.]:
			var p=stop+Z*.602*s
			frame(p+UP*.998,Z,UP,Vector2(.063,2.087),.127,.029,SEAL,TYRE,2)
			strut(p-X*.112+UP*.231,p-X*.112+UP*1.987,.021,GRIP,PAINT,7)

func _roof(low):
	var crown=[]
	for z in [-4.98,-4.516,-2.171,1.865,4.446,4.98]:
		var row=[]
		for i in 16:
			var u=i/7.5-1.
			row.append(Vector3(u*1.138,2.849+.108*(1.-u*u),z))
		crown.append(row)
	skin(crown,"dfdfdb",PAINT,false,false,true)
	var centre=Vector3(.0,3.009,1.456)
	plate(centre,Vector3(1.829,.278,4.748),.219,"c7ccc6",PAINT,4)
	if low:return
	for s in [-1.,1.]:
		var p=centre+X*s*.887
		frame(p,Z,UP,Vector2(3.802,.121),.054,.033,ATRIM,DUCT)
		for z in [-1.48,-.51,.51,1.48]:
			plate(p+Z*z,Vector3(.076,.141,.036),.018,PALE,PAINT,2)
	for j in range(3):
		var p=centre+Z*(j-1)*1.128+UP*.146
		rod(p-UP*.013,p,.493,DARK,DUCT,24,-1.,true)
		ring(p,UP,.477,.027,STEEL,METAL,26,5)
		for s in 11:
			var a=TAU*s/11.
			var d=Vector3(cos(a),.0,sin(a))
			strut(p+UP*.017,p+d*.473+UP*.021,.012,STEEL,METAL,5)
		rod(p,p+UP*.043,.139,ATRIM,METAL,14)
	plate(Vector3(.0,2.968,-3.376),Vector3(1.353,.134,1.374),.173,"cbd2cc",PAINT)
	frame(Vector3(.0,3.028,-3.355),X,Z,Vector2(1.14,1.192),.033,.129,"647175",GREY)

func _face(low):
	for s in [-1.,1.]:
		var front=s<0.
		var d=Z*s
		var c=d*4.985
		var rows=[]
		for entry in [[.261,1.102,.057],[.312,1.186,.127],[.423,1.222,.163],[.627,1.243,.175],[.888,1.236,.158],[1.159,1.198,.136]]:
			var row=[]
			for i in 27:
				var u=i/13.-1.
				var x=u*entry[1]
				var depth=entry[2]*pow(maxf(.0,1.-pow(absf(u),4.)),.521)
				row.append(c+X*x+UP*entry[0]+d*depth)
			rows.append(row)
		skin(rows,GREEN,PAINT,false,false,front)
		var bumper=[]
		for p in rows[2]:bumper.append(p+d*.016)
		cord(bumper,.039,DARK_GREEN,GREY,6)
		var strip=rows[4]
		cord(strip,.037,LINE,PAINT,6)
		frame(c+d*.111+UP*2.609,X,UP,Vector2(2.31,.501),.143,.159,SEAL,GREY)
		frame(c+d*.107+UP*2.836,X,UP,Vector2(2.167,.188),.135,.073,PALE,PAINT)
		var code=c+d*.178+UP*2.576
		frame(code,X,UP,Vector2(1.943,.244),.032,.017,"112326",INTERIOR)
		if not front:
			frame(c+UP*.816+d*.15,X,UP,Vector2(1.43,.598),.047,.083,DARK_GREEN,DUCT)
			if not low:
				for i in 9:
					var v=c+UP*(.594+.052*i)+d*.179
					strut(v-X*.69,v+X*.69,.014,GREEN,PAINT,6)
		for side in [-1.,1.]:
			var a=c+X*1.169*side
			var foot=a+UP*1.034
			var head=a+UP*2.756
			strut(foot,head,.088,SEAL,GREY,9)
			strut(a+UP*.299,foot,.074,GREEN,PAINT,9)
			var lamp=c+X*.939*side+d*.137+UP*.692
			var bank=Vector3(.0,.976,.103*s)
			frame(lamp,X,bank,Vector2(.424,.355),.082,.085,"1a262a",GREY,3)
			var tone=DRL if front else STOP
			var col=COOL if front else CRIMSON
			cord([lamp+X*.178*side+d*.051-UP*.107,lamp+X*.178*side+d*.051+UP*.132,lamp-X*.18*side+d*.051+UP*.119],.016,col,tone,6)
			if low:continue
			for j in [0,1]:
				var h=lamp+X*(j-.5)*.156+d*.041+UP*.009
				lathe(h,d,[[-.021,.067],[.018,.066],[.022,.055],[.032,.0]],"8197a2" if front else "9e2628",LENS,15)
				ring(h+d*.017,d,.056,.0096,col,tone,15,5)
			layer=side
			var mark=lamp+d*.056-UP*.119
			strut(mark-X*.137,mark+X*.137,.0181,AMBER,FLASH,6)
			ball(code+X*side*1.031+UP*.133,Vector3(.072,.023,.028),AMBER,FLASH,11)
			layer=.0
			ball(c+X*.974*side+UP*.337+d*.143,Vector3(.071,.035,.036),col,tone,11)
		var plate0=c+UP*.403+d*.193
		frame(plate0,X,UP,Vector2(.52,.157),.031,.017,DARK,GREY)
		frame(plate0+d*.018,X,UP,Vector2(.497,.139),.011,.018,"aed567",PAINT)
		if front:
			var badge=c+UP*.738+d*.179
			ring(badge,d,.073,.012,CHROME,METAL,23,6,1.173)
			strut(badge-X*.125,badge+X*.122,.013,CHROME,METAL,6)
			if not low:
				frame(c+UP*.528+d*.174,X,UP,Vector2(1.288,.092),.026,.037,DARK,DUCT,3)
				for j in range(-8,9):
					var p=c+UP*.529+d*.194+X*.072*j
					strut(p-UP*.029,p+UP*.032,.006,STEEL,METAL,5)

func _windows(low):
	var mat=GREY if low else GLASS_AUTO
	var pane_tint="2e4750" if low else "66878a"
	for s in [-1.,1.]:
		var bands=STRIPS if s>0. and not low else [[-4.975,4.986]]
		for band in bands:
			var top=[]
			var bottom=[]
			var n=maxi(1,roundi((band[1]-band[0])/1.474))
			for j in n+1:
				var z=lerpf(band[0],band[1],j/float(n))
				top.append(Vector3(s*1.234,2.491,z))
				bottom.append(Vector3(s*1.244,1.262,z))
			skin([bottom,top],pane_tint,mat,false,false,s>0.)
		var glass=[]
		for h in [1.021,1.201,1.877,2.386]:
			var row=[]
			for i in 29:
				var u=i/14.-1.
				var depth=.143*(1.-pow(absf(u),3.341))-.036*(h-1.)
				row.append(Vector3(u*1.196,h,(4.996+depth)*s))
			glass.append(row)
		skin(glass,pane_tint,mat,false,false,s<0.)

func _mirrors():
	for s in [-1.,1.]:
		var bands=STRIPS if s>0. else [[-4.971,4.984]]
		for band in bands:
			var n=maxi(1,roundi((band[1]-band[0])/1.474))
			for j in n+1:
				var z=lerpf(band[0],band[1],j/float(n))
				var c=Vector3(1.228*s,1.885,z)
				frame(c,Z,UP,Vector2(.071,1.238),.071,.011,SEAL,TYRE,2)
				if j==0:continue
				var p=c-Z*(band[1]-band[0])*.5/n
				var w=(band[1]-band[0])*.5/n
				bezel(p,Z*(w-.037),UP*.591,.069,DARK,GREY,.024)
				strut(p+UP*.271-Z*w,p+UP*.271+Z*w,.019,SEAL,TYRE)
				if w>.33:
					strut(p+UP*.271,p+UP*.594,.018,SEAL,TYRE)
					strut(p+UP*.297+Z*.181,p+UP*.297+Z*.306,.011,CHROME,METAL)
			strut(Vector3(1.22*s,2.474,band[0]),Vector3(1.22*s,2.474,band[1]),.041,CARBON,GREY)
		var root0=Vector3(1.186*s,2.598,-4.837)
		var head=Vector3(1.439*s,2.083,-5.316)
		cord([root0,root0+Vector3(.139*s,.067,-.183),Vector3(1.434*s,2.641,-5.236),head+UP*.299,head],.031,DARK,METAL,8)
		var axis=Vector3(.983,0,.182*s)
		frame(head,axis,UP,Vector2(.201,.456),.118,.075,DARK,GREY,4)
		frame(head+Z*.061,axis,UP,Vector2(.179,.308),.009,.039,"839299",LENS,3)
		frame(head+Z*.056-UP*.187,axis,UP,Vector2(.173,.056),.014,.017,"708087",LENS,2)
		var rail=[]
		for i in 29:
			var u=i/14.-1.
			rail.append(Vector3(1.193*u,1.082,(5.009+.137*(1.-pow(absf(u),3.341)))*s))
		cord(rail,.047,CARBON,GREY,7)

func _doors(glass):
	if glass:
		pane(UP*1.67,Z*.232,UP*.657,.048,"709297")
		pane(UP*.65,Z*.232,UP*.211,.042,"6f8b8e")
		return
	var centre=UP*1.393
	bezel(centre,Z*.276,UP*1.034,.045,DARK,GREY,.037)
	for y in [.65,1.67]:
		var p=UP*y
		bezel(p,Z*.236,UP*(.65 if y>1. else .219),.047,SEAL,TYRE,.024)
	frame(UP*.927,Z,UP,Vector2(.553,.124),.054,.016,DARK,GREY)
	frame(UP*.385,Z,UP,Vector2(.553,.094),.058,.013,GREEN,PAINT)
	frame(UP*2.383,Z,UP,Vector2(.547,.106),.061,.016,DARK,GREY)
	var hand=Vector3(-.103,1.231,.17)
	strut(hand-UP*.469,hand+UP*.518,.0181,GRIP,PAINT,7,true)
	for y in [-.437,.496]:
		var p=hand+UP*y
		strut(p,p+X*.097,.022,ATRIM,METAL)
		bolt(p,-X,.019)
	var plate0=Vector3(.033,.922,.0)
	frame(plate0,Z,UP,Vector2(.47,.035),.006,.008,YELLOW,REFLECTOR,2)

func _inside():
	plate(Vector3(.0,.312,-.072),Vector3(2.418,.079,9.707),.174,FLOOR,INTERIOR,2)
	plate(Vector3(.0,2.722,.0),Vector3(2.346,.114,9.918),.141,"c4ccbd",INTERIOR,2)
	for z in WHEEL:
		for s in [-1.,1.]:
			var side=Vector3(.971*s,.631,z)
			frame(side,Z,UP,Vector2(1.177,.733),.499,.226,"505c5c",INTERIOR,4)
	# Two changes in floor height over the rear drive unit.
	for j in 2:
		var p=Vector3(.0,.42+.177*j,2.822+.243*j)
		plate(p,Vector3(2.317,.177,4.092-.486*j),.033,FLOOR,INTERIOR)
		strut(p-Z*(2.034-.243*j)+UP*.087-X*1.094,p-Z*(2.034-.243*j)+UP*.087+X*1.094,.017,GRIP,PAINT)
	for s in [-1.,1.]:
		var rail=Vector3(.927*s,2.533,.373)
		frame(rail,X,UP,Vector2(.438,.231),8.815,.052,"b5bdb7",INTERIOR,3)
		strut(rail-UP*.123-Z*4.279,rail-UP*.123+Z*4.271,.024,COOL,DRL,7)
		# Accessibility spaces next to the middle doors.
		for j in 3:
			var at=Vector3(.923*s,.887+.169*j,2.286+.684*j)
			_chair(at,CHAIR if j!=2 else "3b665e")
		_chair(Vector3(.918*s,.979,-2.626),"b87c38")
		_chair(Vector3(.916*s,.733,-1.63),CHAIR)
		_chair(Vector3(.914*s,.733,-.887),CHAIR)
		if s<.0:_chair(Vector3(.919*s,.745,-.117),CHAIR)
		_chair(Vector3(.442*s,1.079,4.412),CHAIR)
		_chair(Vector3(.917*s,1.079,4.412),CHAIR)
	_chair(Vector3(.0,1.079,4.412),CHAIR)
	var ticket=Vector3(.484,.956,-3.127)
	strut(ticket-UP*.606,ticket+UP*.633,.024,CHROME,METAL)
	frame(ticket+UP*.231,Vector3(.464,.0,.886),UP,Vector2(.258,.365),.151,.049,"344441",INTERIOR)
	frame(ticket+UP*.274+Vector3(.072,.0,-.04),Vector3(.464,.0,.886),UP,Vector2(.196,.156),.017,.016,"446b60",DISPLAY)
	for j in [1.,2.,3.]:
		var p=ticket+UP*.139+Vector3(.07,.0,-.04)+Vector3(.464,.0,.886)*.044*(j-2.)
		bead_sign(p)

func bead_sign(c):
	ball(c,Vector3.ONE*.013,"78d589",DRL,7)

func _chair(p,tone,driver=false):
	# Moulded polypropylene back with an oval handhold and contrasting
	# centre insert. Seat origin is just below the contact surface.
	var base=p-UP*.046
	var shell="455658" if not driver else "334049"
	strut(base-UP*.346,base,.037,STEEL,METAL)
	var outer=[]
	for row in [[-.243,-.016,.185],[-.223,.036,.212],[-.142,.049,.229],[.093,.029,.227],[.176,.041,.225],[.218,.1,.217],[.239,.34,.209],[.29,.521,.198],[.293,.553,.174]]:
		var line=[]
		for j in 7:
			var u=j/3.-1.
			line.append(base+Vector3(u*row[2],row[1]+.014*u*u,row[0]-.027*u*u))
		outer.append(line)
	skin(outer,shell,INTERIOR,false,false,true)
	for edge in [0,-1]:
		var side=[]
		for line in outer:side.append(line[edge])
		cord(side,.0171,shell,INTERIOR,6)
	plate(p+UP*.009-Z*.013,Vector3(.394,.064,.376),.071,tone,SEAT,3)
	var rake=Vector3(.0,.984,.162)
	frame(p+Vector3(.0,.261,.205),X,rake,Vector2(.376,.473),.066,.054,tone,SEAT)
	arc(p+UP*.484+Z*.216,X*.141,UP*.126,-.089,PI+.089,.017,GRIP if not driver else ATRIM,PAINT,13)
	if driver:frame(p+UP*.639+Z*.257,X,rake,Vector2(.286,.224),.123,.083,ATRIM,SEAT)

func _pole_grips():
	for s in [-1.,1.]:
		var x=.647*s
		strut(Vector3(x,2.205,-3.293),Vector3(x,2.205,4.11),.023,CHROME,METAL,8)
		for z in [-3.154,-1.882,-.461,1.759,2.893,3.98]:
			var p=Vector3(x,.352 if z<1.756 else .641,z)
			var t=Vector3(x,2.606,z)
			strut(p,t,.021,GRIP,PAINT,8)
			for y in [p.y+.042,1.047,2.204]:rod(Vector3(x,y-.038,z),Vector3(x,y+.04,z),.026,STEEL,METAL,7)
			if s>0. and z in [-3.154,1.759]:
				var button=p+UP*.918
				ball(button,Vector3(.032,.076,.046),YELLOW,PAINT,10)
				rod(button-Z*.061,button-Z*.032,.024,CRIMSON,PAINT,10)
		for j in 12:
			var p=Vector3(x,2.197,-2.976+j*.543)
			plate(p-UP*.081,Vector3(.021,.179,.037),.009,DARK,TYRE,1)
			ring(p,Z,.026,.007,DARK,TYRE,9,4)
			var q=p-UP*.216
			cord([q+UP*.073,q+Vector3(-.064,-.047,.0),q+Vector3(-.051,-.067,.0),q+Vector3(.051,-.067,.0),q+Vector3(.064,-.047,.0)],.013,GRIP,PAINT,7,true)

func _cab():
	var p=Vector3(-.648,.853,-3.788)
	_chair(p,"394c58",true)
	var nose=Vector3(.0,.716,-4.768)
	plate(nose,Vector3(2.229,.659,.414),.184,FLOOR,INTERIOR)
	frame(nose+UP*.398,X,Vector3(.0,.826,-.564),Vector2(2.211,.263),.494,.136,"343e42",INTERIOR)
	var wheel=p+Vector3(.0,.349,-.519)
	var axis=Vector3(.0,.728,.686)
	ring(wheel,axis,.231,.022,DARK,TYRE,31,7)
	strut(wheel-axis*.081,wheel-axis*.71,.078,ATRIM,INTERIOR,12)
	for j in 3:
		var d=X.rotated(axis.normalized(),TAU*j/3.)
		strut(wheel,wheel+d*.229,.024,ATRIM,INTERIOR,8)
	rod(wheel-axis*.053,wheel+axis*.038,.087,SEAL,TYRE,14)
	var mirror=Vector3(.0,2.257,-4.72)
	strut(mirror,mirror+UP*.414+Z*.118,.016,SEAL,METAL)
	frame(mirror,X,UP,Vector2(.399,.114),.048,.024,SEAL,GREY)
	frame(mirror+Z*.028,X,UP,Vector2(.369,.093),.007,.014,STEEL,LENS)
	var screen=Vector3(.0,2.322,-3.401)
	frame(screen,X,UP,Vector2(1.226,.288),.056,.026,DARK,GREY,3)
	frame(screen+Z*.033,X,UP,Vector2(1.167,.243),.007,.017,"17252c",INTERIOR)
	for s in [-1.,1.]:strut(screen+X*.483*s,screen+X*.483*s+UP*.374,.026,STEEL,METAL,6)

func _wiper():
	strut(O,UP*.799,.014,SEAL,87,6)
	strut(UP*.364-Z*.019,UP*1.182-Z*.019,.017,DARK,87,7)
	rod(Z*.029,-Z*.027,.047,ATRIM,87,10)
	for y in [.423,.63,.813,1.08]:
		strut(UP*y,UP*y-Z*.032,.0092,CARBON,87,6)
	strut(UP*.364,UP*1.182,.006,DARK,87,5)
