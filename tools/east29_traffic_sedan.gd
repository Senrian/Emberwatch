extends "res://tools/east29_traffic_forms.gd"

const ZF=-2.344
const ZR=2.344
const WHEEL=[-1.432,1.378]
const SHOULDER=[[-2.344,.641],[-2.184,.733],[-1.76,.826],[-1.29,.879],[-.82,.895],[.43,.934],[1.35,.997],[1.943,1.027],[2.215,.976],[2.344,.926]]
const WIDTH=[[-2.344,.672],[-2.295,.784],[-2.116,.867],[-1.92,.89],[-1.509,.917],[-1.112,.908],[-.12,.896],[.748,.905],[1.42,.921],[1.96,.908],[2.221,.859],[2.303,.8],[2.344,.692]]
const GREEN_PLATE="78b572"

func build():
	_shell()
	_faces(false)
	_roof(false)
	_sides()
	_mirrors(false)
	piece("body")
	_glass()
	_mirrors(true)
	piece("glass")
	_cabin()
	piece("inside")
	_steering()
	piece("steer")
	_needles()
	piece("needle")
	_wipers()
	piece("wiper")
	_lights()
	piece("beacon")
	wheel(.341,.226)
	piece("wheel")
	_low()
	piece("far")
	for low in [true,false]:
		var suffix="_low" if low else ""
		_trade(true,low)
		piece("student"+suffix)
		_trade(false,low)
		piece("cab"+suffix)
	return data

func _arch(z):
	var d=minf(absf(z-WHEEL[0]),absf(z-WHEEL[1]))
	if d>.391:return .165+.036*maxf(.0,absf(z)-1.76)
	return .342+sqrt(maxf(.0,.391*.391-d*d))

func _shell():
	var zs=[]
	for i in 67:zs.append(lerpf(ZF,ZR,i/66.))
	for mid in WHEEL:
		for side in [-1.,1.]:
			for d in [.388,.3912,.406]:zs.append(mid+d*side)
		for j in 19:zs.append(mid+.389*cos(PI*j/18.))
	zs.sort()
	for side in [-1.,1.]:
		var panels=[]
		var crease=[]
		var seal=[]
		for z in zs:
			var h=profile(SHOULDER,z)
			var w=profile(WIDTH,z)
			var bottom=_arch(z)
			var flare=smoothstep(.0,.22,bottom-.163)
			var edge=clampf((absf(z)-2.09)/.246,.0,1.)
			var row=[]
			for band in [[.0,-.054],[.092,-.036],[.161,-.021],[.228,-.023],[.537,-.012],[.713,.006],[.768,.002],[.818,.008],[.893,.0],[.979,-.035],[1.,-.064]]:
				var u=band[0]
				var x=w+band[1]*(1.-flare*.972)+flare*(.009-.017*u)-.023*edge*u
				if u>.893:x-=flare*(u-.893)*.523
				var y=lerpf(bottom,h,u)
				row.append(Vector3(x*side,y,z))
			panels.append(row)
			crease.append(row[6]+X*side*.0021)
			seal.append(row[-1]+UP*.009)
		skin(panels,"ffffff",BODY,false,false,side<0.)
		cord(crease,.0021,"687078",GREY,4)
		cord(seal,.009,SEAL,TYRE,5)
		for mid in WHEEL:
			var lip=[]
			var tub=[]
			for j in 28:
				var a=PI*j/27.
				var z=mid+.39*cos(a)
				var p=Vector3(side*(profile(WIDTH,z)+.006),.342+.388*sin(a),z)
				lip.append(p)
				tub.append(p-X*side*.26)
			for i in [0,-1]:
				var p=lip[i]-UP*.166
				if i==0:
					lip.push_front(p)
					tub.push_front(p-X*side*.26)
				else:
					lip.append(p)
					tub.append(p-X*side*.26)
			cord(lip,.014,"ebeff3",BODY,6)
			skin([lip,tub],SEAL,TYRE,false)
		var skirt=Vector3(.856*side,.173,-.027)
		plate(skirt,Vector3(.084,.076,1.972),.029,DARK,GREY)
		strut(skirt+Z*.973+X*.04*side,skirt-Z*.97+X*.04*side,.009,STEEL,METAL)
	plate(Vector3(0,.214,0),Vector3(1.46,.114,4.381),.229,SEAL,TYRE,3)
	for front in [false,true]:
		var rows=[]
		for j in 21:
			var z=lerpf(ZF,-1.064,j/20.) if front else lerpf(1.446,ZR,j/20.)
			var h=profile(SHOULDER,z)
			var w=profile(WIDTH,z)-.062
			var row=[]
			for i in 25:
				var u=i/12.-1.
				var rise=.041*(1.-pow(absf(u),2.))
				var rib=.021*exp(-54.*pow(absf(u)-.766,2.))
				row.append(Vector3(w*u,h+rise+rib,z))
			rows.append(row)
		skin(rows,"ffffff",BODY,false,false,true)
		for k in [1,-2]:
			var lip=[]
			for row in rows:lip.append(row[k])
			cord(lip,.005,DARK,TYRE,4)

func _faces(low):
	# Sculpted bumpers follow the belt line. Drilled lower ducts, a swept
	# strip and a separate projector sit in the recess of each headlamp.
	for sign0 in [-1.,1.]:
		var head=sign0<0.
		var body=[]
		var h=.674 if head else .954
		for j in 8:
			var u=j/7.
			var row=[]
			for i in 21:
				var x=i/10.-1.
				var corner=pow(absf(x),4.)
				var w=.779+.029*sin(PI*u)
				var z=2.342-.078*corner-.029*pow(2.*u-1.,2.)
				row.append(Vector3(x*w,.179+(h-.179)*u+.028*(1.-corner),z*sign0))
			body.append(row)
		skin(body,"ffffff",BODY,false,false,head)
		var face=Z*sign0
		var grille=Vector3(.0,.344 if head else .242,2.341*sign0)
		frame(grille,X,UP,Vector2(1.116,.209 if head else .108),.042,.057,DARK,DUCT,3)
		var centre=Vector3(0,.616 if head else .804,2.337*sign0)
		frame(centre,X,UP,Vector2(1.376,.081),.039,.031,"231f22",GREY)
		frame(centre+face*.021,X,UP,Vector2(1.26,.017),.012,.006,COOL if head else CRIMSON,DRL if head else STOP)
		for side in [-1.,1.]:
			var pivot=Vector3(.478*side,(.582 if head else .82),2.327*sign0)
			var light=[]
			for j in 6:
				var row=[]
				var v=j/5.
				for i in 17:
					var u=i/16.
					var x=.381*u*side
					var y=.101*u+(.088+.046*sin(u*PI))*v
					var z=-sign0*(.295*pow(u,2.)+.027*pow(v-.31,2.)-.016)
					row.append(pivot+Vector3(x,y,z))
				light.append(row)
			skin(light,"22303a" if head else "741924",LENS,false,false,sign0!=side)
			var strip=[]
			for q in light[4]:strip.append(q+face*.006)
			cord(strip,.013,COOL if head else CRIMSON,DRL if head else STOP,6)
			if low:continue
			cord(light[0],.011,CARBON,GREY,5)
			var p=light[2][5]+face*.008
			lathe(p,face,[[-.016,.044],[.004,.044],[.006,.034],[.007,.0]],"8394a1",LENS,13)
			ring(p+face*.005,face,.032,.0059,COOL if head else CRIMSON,DRL if head else STOP,14,5)
			layer=side
			cord(light[2].slice(9,17),.0093,AMBER,FLASH,6)
			layer=0.
			var trim=Vector3(.677*side,.348,2.289*sign0)
			frame(trim,X,UP,Vector2(.159,.178),.043,.038,CARBON,DUCT,3)
			for j in 3:
				var y=(j-1)*.044
				strut(trim+Vector3(-.059,y,.021*sign0),trim+Vector3(.059,y,.021*sign0),.0071,CHROME if j==1 else ATRIM,METAL)
			if not head:
				var exhaust=Vector3(.598*side,.2,2.292)
				lathe(exhaust,Z,[[-.038,.039],[.042,.039],[.042,.032],[.0,.032],[.0,.0]],STEEL,METAL,15,.0,false,1.36)
		var plate0=Vector3(.0,.441 if head else .538,2.362*sign0)
		frame(plate0,X,UP,Vector2(.472,.142),.027,.012,DARK,GREY,2)
		frame(plate0+face*.014,X,UP,Vector2(.456,.133),.008,.011,GREEN_PLATE,PAINT,2)
		if not low:
			for s in [-1.,1.]:bolt(plate0+X*.194*s+UP*.05+face*.017,face,.008)
			arc(centre+UP*.02+face*.034,X*.039,UP*.029,-.923,3.452,.0052,CHROME,METAL,15)
			frame(centre+face*.029+UP*.026,X,UP,Vector2(.101,.011),.007,.003,STEEL,METAL,1)

func _roof(low):
	var shell=[]
	var n=7 if low else 22
	for j in n+1:
		var u=j/float(n)
		var centre=lerpf(-.566,.784,u)
		var w=.678+.021*sin(PI*u)
		var h=1.422+.06*sin(u*PI)
		var row=[]
		for k in n+1:
			var side=k*2./n-1.
			var t=1.-side*side
			row.append(Vector3(side*w,h+.066*t,centre+(.069*u-.056)*t))
		shell.append(row)
	skin(shell,"ffffff",BODY,false,false,true)
	if low:return
	for side in [0,-1]:
		var edge=[]
		for row in shell:edge.append(row[side])
		cord(edge,.023,"eaedf0",BODY,6)
	var mast=Vector3(.0,1.511,.699)
	ball(mast,Vector3(.034,.048,.083),"d7dcdf",BODY,9)
	var lip=[]
	for j in 27:
		var u=j/13.-1.
		lip.append(Vector3(.753*u,1.032-.027*u*u,2.207-.079*u*u))
	cord(lip,.017,"c7d0d7",BODY,6)
	cord(lip.slice(8,19),.009,CRIMSON,STOP,5)

func _windows(side):
	var arch=[]
	var lower=[]
	for i in 26:
		var z=lerpf(-1.282,1.628,i/25.)
		var x=(profile(WIDTH,z)-.052)*side
		lower.append(Vector3(x,profile(SHOULDER,z)+.01,z))
		var upper=profile([[-1.282,.9],[-.824,1.259],[-.566,1.417],[-.112,1.466],[.739,1.427],[1.21,1.222],[1.628,1.03]],z)
		var inset=clampf((upper-.957)*.373,.0,.18)
		arch.append(Vector3(x-inset*side,upper,z))
	return [lower,arch]

func _sides():
	for side in [-1.,1.]:
		var panel=_windows(side)
		cord(panel[0],.018,ATRIM,GREY)
		cord(panel[1],.028,"e9eaeb",BODY,7)
		for j in [9,10,12,22]:
			strut(panel[0][j],panel[1][j],.037 if j!=12 else .018,SEAL,GREY)
		var b=Vector3(.798*side,.92,-.168)
		var top=Vector3(.681*side,1.462,-.168)
		strut(b,top,.057,SEAL,INTERIOR)
		for u in [0,1]:
			var z=.161 if u==0 else 1.134
			var h=profile(SHOULDER,z)-.103
			var c=Vector3((profile(WIDTH,z)+.012)*side,h,z)
			plate(c,Vector3(.018,.038,.164),.009,CARBON,TYRE)
			cord([c-Z*.079,c+X*side*.017-Z*.054,c+X*side*.017+Z*.053,c+Z*.079],.012,CHROME,METAL,7)
		for z in [-1.017,.221,1.216]:
			var y=profile(SHOULDER,z)
			var q=[]
			for j in 11:
				var t=j/10.
				var h=lerpf(y,.19,t)
				var x=profile(WIDTH,z)-.02+.029*sin(t*PI)
				var dz=.012*sin(t*4.3)-(.267*smoothstep(.18,.78,t) if z>1. else .0)
				if h<_arch(z+dz):break
				q.append(Vector3(side*x,h,z+dz))
			if q.size()>1:cord(q,.0041,DARK,GREY,4)
	var roof_a=Vector3(.677,1.418,-.574)
	var roof_b=Vector3(.676,1.419,.784)
	for s in [-1.,1.]:
		var flip=Vector3(s,1,1)
		var pillar=[Vector3(.832,.901,-1.273),Vector3(.757,1.175,-.93),roof_a]
		var rear=[roof_b,Vector3(.751,1.218,1.211),Vector3(.844,1.019,1.634)]
		var cheek=[]
		for p in rear:cheek.append(p*flip)
		var edge=[]
		for p in pillar:edge.append(p*flip)
		cord(edge,.039,"eae8eb",BODY,8)
		cord(cheek,.067,"eae8eb",BODY,8)
	for s in [-1.,1.]:
		var base=Vector3(.242*s,.941,-1.265)
		strut(base,base+Vector3(-.217,.026,.033),.009,SEAL,METAL)
		strut(base+Vector3(-.452,.041,.052),base+Vector3(.103,.038,.044),.007,SEAL,TYRE)

func _mirrors(glass):
	for s in [-1.,1.]:
		var p=Vector3(.85*s,.954,-1.01)
		var housing=p+Vector3(.145*s,.092,.031)
		if glass:
			ball(housing+Z*.048,Vector3(.102,.054,.009),"a3afb5",LENS,12)
		else:
			rod(p,housing,.027,DARK,GREY,8,.035)
			ball(housing,Vector3(.124,.073,.069),"e0e4e8",BODY,15)
			layer=s
			arc(housing,X*.114*s,Z*.065,-1.34,.31,.008,AMBER,FLASH,11)
			layer=.0

func _glass(far=false):
	for s in [-1.,1.]:
		var panel=_windows(s)
		skin(panel,"33444e",GREY if far else GLASS_AUTO,false,false,s>0.)
	for front in [true,false]:
		var glass=[]
		for j in 6:
			var t=j/5.
			var line=[]
			for i in 17:
				var u=i/8.-1.
				var h=(.89 if front else .993)+.037*(1.-u*u)
				var x=lerpf(.829,.681,t)*u
				var y=lerpf(h,1.423+.066*(1.-u*u),t)
				var z=lerpf(-1.278,-.561,t) if front else lerpf(1.627,.78,t)
				z+=(1.-u*u)*(-.075 if front else .048)
				line.append(Vector3(x,y,z))
			glass.append(line)
		skin(glass,"435562",GREY if far else GLASS_AUTO,false,false,front)

func _cabin():
	frame(Vector3(0,.295,.073),X,Z,Vector2(1.614,3.156),.075,.085,CARBON,INTERIOR,2)
	plate(Vector3(.0,.547,.0),Vector3(.271,.184,1.117),.082,ATRIM,INTERIOR)
	for s in [-1.,1.]:
		seat(Vector3(.399*s,.369,-.041),VELVET)
		seat(Vector3(.414*s,.419,.995),VELVET,false)
		var door=Vector3(.812*s,.628,-.42)
		frame(door,Z,UP,Vector2(1.234,.548),.087,.117,CARBON,INTERIOR)
		plate(door-X*s*.075,Vector3(.149,.059,.463),.043,ATRIM,LEATHER)
		strut(door-X*s*.107-Z*.27+UP*.067,door-X*s*.107-Z*.186+UP*.127,.011,CHROME,METAL)
		frame(Vector3(.803*s,.629,.697),Z,UP,Vector2(1.09,.543),.081,.114,CARBON,INTERIOR)
	frame(Vector3(.0,.716,-.953),X,UP,Vector2(1.592,.312),.462,.139,"252932",INTERIOR,5)
	var dash=Vector3(.0,.83,-.702)
	var rake=Vector3(.0,.949,-.316)
	frame(dash,X,rake,Vector2(.377,.232),.044,.017,DARK,GREY)
	frame(dash+Z*.025,X,rake,Vector2(.349,.206),.009,.008,"164455",DISPLAY,2)
	for j in 3:
		var p=dash+X*(j-1)*.059-UP*.162
		rod(p-Z*.071,p+Z*.008,.022,STEEL,METAL,14)
		rod(p+Z*.008,p+Z*.016,.019,ATRIM,INTERIOR,13)
		strut(p+Z*.016,p+Z*.016+UP*.014,.0013,COOL,DRL,4)
	for s in [-1.,1.]:
		var vent=Vector3(.664*s,.793,-.712)
		frame(vent,X,UP,Vector2(.16,.07),.032,.018,CHROME,METAL,2)
		frame(vent+Z*.019,X,UP,Vector2(.151,.057),.007,.012,SEAL,DUCT)
		var gauge=Vector3(-.397+.092*s,.884,-.772)
		lathe(gauge,Z,[[-.144,.093],[.014,.088],[.017,.082],[.019,.0]],SEAL,INTERIOR,21)
		ring(gauge+Z*.017,Z,.084,.0043,STEEL,METAL,23,4)
		for k in 27:
			var a=lerpf(-2.304,2.304,k/26.)
			var d=Vector3(sin(a),cos(a),0.)
			strut(gauge+Z*.02+d*.071,gauge+Z*.02+d*(.061 if k%3 else .055),.0015,COOL,DRL,4)
	var base=Vector3(-.39,.752,-.782)
	strut(base,Vector3(-.392,.839,-.541),.056,"242a31",INTERIOR,12)
	rod(Vector3(.0,.596,-.219),Vector3(.0,.777,-.19),.026,ATRIM,LEATHER)
	ball(Vector3(.0,.778,-.19),Vector3(.042,.039,.039),CARBON,LEATHER)
	for j in 2:
		var p=Vector3(.0,.644,.073+j*.129)
		rod(p-UP*.016,p,.049,SEAL,TYRE)
		ring(p,UP,.049,.0043,STEEL,METAL,13,5)
	var mirror=Vector3(.0,1.321,-.721)
	strut(mirror,mirror+UP*.121-Z*.043,.013,SEAL,METAL)
	frame(mirror,X,UP,Vector2(.239,.074),.027,.014,SEAL,INTERIOR)
	frame(mirror+Z*.015,X,UP,Vector2(.231,.066),.006,.011,"4b5966",LENS)

func seat(p,tint,front=true):
	var w=.479 if front else .594
	var bottom=p+UP*.092
	plate(bottom,Vector3(w,.133,.471),.095,tint,SEAT,4)
	for s in [-1.,1.]:
		var bolster=bottom+X*s*w*.401
		ball(bolster+UP*.057,Vector3(.061,.059,.216),ATRIM,SEAT,10)
		var rail=bolster-X*s*.053
		strut(rail-Z*.117+UP*.064,rail+Z*.16+UP*.064,.0034,"989c98",SEAT,5)
		var support=bottom+Vector3(.094*s,.59,.318)
		strut(support,support+UP*.157,.011,STEEL,METAL,6)
	var back=p+Vector3(.0,.412,.261)
	var upright=Vector3(.0,.986,.167)
	frame(back,X,upright,Vector2(w*.931,.637),.151,.092,tint,SEAT)
	for s in [-1.,1.]:
		ball(back+Vector3(s*.177,.0,-.063),Vector3(.059,.236,.067),ATRIM,SEAT,12)
	frame(back+UP*.416+Z*.053,X,upright,Vector2(.279,.195),.141,.072,ATRIM,SEAT)
	for j in 5:
		var c=back+upright*(j-2)*.068+Vector3(.0,.0,-.079)
		strut(c-X*.133,c+X*.133,.0039,"373f4a",SEAT,5)

func _steering():
	ring(O,Z,.176,.019,"292c32",LEATHER,37,8)
	ring(Z*.007,Z,.158,.0037,STEEL,METAL,34,5)
	for a in [-1.52,1.52,PI]:
		var d=X*sin(a)+UP*cos(a)
		slat(d*.026,d*.17,.039,CARBON,INTERIOR,.038)
		strut(d*.071+Z*.014,d*.143+Z*.014,.0052,STEEL,METAL)
	frame(O,X,UP,Vector2(.194,.117),.054,.041,ATRIM,LEATHER,4)
	arc(Z*.03,X*.027,UP*.018,-.948,3.52,.0037,STEEL,METAL,16,5)
	for s in [-1.,1.]:
		for j in [0,1,2]:
			var p=Vector3(s*(.098+j*.015),.006,.024)
			frame(p,X,UP,Vector2(.013,.017),.007,.0026,DARK,INTERIOR,1)

func _needles():
	strut(-UP*.013,UP*.064,.00232,"ff4e38",GLOW,6)
	rod(-Z*.004,Z*.004,.008,ATRIM,METAL,11)
	rod(Z*.004,Z*.007,.004,COOL,GLOW,8)

func _wipers():
	# The shader bends the rubber edge to follow the curved windscreen.
	# Author in sweep coordinates (blade length, offset, normal height).
	lathe(O,Z,[[.0,.021],[.019,.019],[.021,.012],[.022,.0]],DARK,86,11)
	cord([Z*.018,-X*.103+Z*.019,-X*.334+UP*.01+Z*.029,-X*.428+UP*.018+Z*.029],.006,SEAL,86,6)
	var blade=[]
	var rubber=[]
	for j in 17:
		var u=j/16.
		var p=Vector3(-.159-.521*u,.018,.006)
		blade.append(p+Z*.015*sin(u*PI))
		rubber.append(p)
	cord(blade,.007,DARK,86,6)
	cord(rubber,.0041,SEAL,86,5)
	for j in [3,8,13]:strut(blade[j],rubber[j],.005,DARK,86,5)

func _lights():
	plate(O,Vector3(1.054,.053,.207),.051,DARK,INTERIOR,3)
	for s in [-1.,1.]:
		layer=s
		plate(Vector3(.272*s,.067,.0),Vector3(.491,.098,.193),.061,"c84131" if s<0 else "165baa",SIREN,3)
	layer=.0
	plate(Vector3(.0,.071,.0),Vector3(.133,.13,.216),.023,PALE,PAINT,2)
	for s in [-1.,1.]:plate(Vector3(.389*s,-.041,.0),Vector3(.074,.054,.122),.026,DARK,TYRE,1)

func _low():
	var rows=[]
	for j in 23:
		var z=lerpf(ZF,ZR,j/22.)
		var w=profile(WIDTH,z)
		var h=profile(SHOULDER,z)
		rows.append([Vector3(-w,.21,z),Vector3(-w,h,z),Vector3(0,h+.037,z),Vector3(w,h,z),Vector3(w,.21,z)])
	skin(rows,"fafafa",BODY,false)
	_roof(true)
	_glass(true)
	_faces(true)
	for s in [-1.,1.]:
		for wheel_z in WHEEL:
			push(Vector3(.853*s,.341,wheel_z),Vector3(.0,PI if s<0. else .0,.0))
			wheel(.341,.226,1,true)
			pop()

# Follow the actual outer stamping of both doors. The checkerboard is
# independent of paint colour and never crosses a wheel aperture.
func _transfer(z,band,s,low):
	var x=profile(WIDTH,z)
	var y=lerpf(.165,profile(SHOULDER,z),band)
	if not low:x+=profile([[.228,-.023],[.537,-.012],[.713,.006],[.768,.002],[.818,.008]],band)
	return Vector3((x+(.011 if low else .006))*s,y,z)

func _trade(school,low):
	var roof=Vector3(.0,1.556,-.019 if school else -.243)
	var width=.672 if school else .543
	var h=.239 if school else .186
	var warm="edb13b" if school else "f1f0d8"
	plate(roof,Vector3(width+.033,.036,.29),.051,DARK,TYRE,2)
	var rows=[]
	for tup in [[.0,1.,.28],[.141,.968,.271],[.911,.832,.143],[1.,.762,.095]]:
		rows.append(outline(roof+UP*h*tup[0],X*width*.5*tup[1],Z*.5*tup[2],.037,3))
	skin(rows,warm,REFLECTOR if school else DISPLAY)
	plate(roof+UP*h,Vector3(width*.757,.009,.099),.036,warm,PAINT,2)
	for side in [-1.,1.]:
		var path=[]
		var n=5 if low else 26
		for i in n+1:
			var z=lerpf(-1.029,.944,float(i)/n)
			var rise=.015*sin(z*PI)
			var strip=[]
			for band in ([.252,.315,.437,.557,.656,.741] if not low else [.252,.743]):
				strip.append(_transfer(z,band+rise,side,low))
			path.append(strip)
		skin(path,"f2c240" if school else "f3ecdb",PAINT,false)
		if low:continue
		for j in [0,-1]:
			var line=[]
			for row in path:line.append(row[j]+X*.001*side)
			cord(line,.014 if school else .008,"263747" if school else "b29346",PAINT,4)
		if not school:
			for j in 24:
				var a=lerpf(-1.019,.939,j/24.)
				var b=a+.0783
				var bit=[]
				for z in [a,b]:
					var u=.263+(j%2)*.106+.015*sin(z*PI)
					bit.append([_transfer(z,u,side,false)+X*.002*side,_transfer(z,u+.105,side,false)+X*.002*side])
				skin(bit,"2e6d64",PAINT,false)
			if side>0.:
				var led=Vector3(.589,1.014,-1.103)
				frame(led,X,UP,Vector2(.214,.092),.032,.016,"175649",DISPLAY)
		else:
			var z=-1.114
			for j in 3:
				z+=.114
				var stripe=[]
				for a in [z,z+.059]:
					stripe.append([_transfer(a,.28,side,false)+X*.002*side,_transfer(a+.129,.721,side,false)+X*.002*side])
				skin(stripe,"23394e",PAINT,false)
			var p=Vector3(.0,.441 if side<.0 else .538,2.381*side)
			frame(p,X,UP,Vector2(.451,.131),.003,.009,"eeba42",REFLECTOR,2)
		for s in [-1.,1.]:
			var foot=roof+X*width*.411*side+Z*.079*s
			rod(foot-UP*(.057 if not school else .028),foot,.024,SEAL,TYRE,8)
			bolt(foot,UP,.009)
