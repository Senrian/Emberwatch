extends "res://tools/east29_traffic_forms.gd"
# Near-shore working water. All frames are cut in metres about the loaded
# waterline. The tender, sampan and long-tail boat are moored to their own
# gear instead of following the player's route.
const HEMP="c6a980"
const TAN="957157"
const SUN="b68e60"
const OAK="765540"
const SHELL="d7d5b9"
const SNOW0="f1ebdd"
const GLAZE="2c5054"
const CANOPY="38696b"
const SKY="457091"
const COPPER="c39954"
const FLOAT="e77d33"
const OIL="2e3030"
const SEA="377466"
const LINEN="e1d8bd"

func build():
	_deck()
	_shed()
	piece("raft")
	_oysters()
	piece("oyster")
	_ice()
	piece("ice")
	_cage()
	piece("cage")
	for j in 3:
		_planks(j)
		match j:
			0:_sampan()
			1:_longtail()
			2:_outrigger()
		piece("skiff_"+str(j))
	_gull()
	piece("bird")
	_wing()
	piece("wing")
	_cooler()
	piece("cooler")
	return data

func _deck():
	# Lashed beams, staves and end caps of the blue drum pontoons.
	for j in 8:
		var x=(j-3.5)*2.77
		for s in [-1.,1.]:
			var c=Vector3(x,.047,4.468*s)
			lathe(c,X,[[-.911,.0],[-.911,.331],[-.865,.396],[.863,.396],[.913,.318],[.913,.0]],SKY,PAINT,11)
			for end in [-1.,1.]:
				ring(c+X*.571*end,X,.401,.022,HEMP,ROPE,11,4)
				strut(c+X*.574*end+Z*.413*s,c+X*.574*end+Z*.397*s+UP*.562,.014,HEMP,ROPE)
		slat(Vector3(x,.507,-5.192),Vector3(x,.507,5.192),.153,OAK,WOOD)
	for z in [-5.04,-3.668,-.22,2.977,5.04]:
		slat(Vector3(-10.184,.647,z),Vector3(10.184,.647,z),.179,OAK,WOOD)
	for j in 39:
		var z=(j-19.)*.263
		var cut=sin(j*1.57)*1.47
		var hue=[TAN,OAK,SUN,"886548","9e7a5e"][j%5]
		if absf(z)<3.1:
			plank(Vector3(-2.866,.749,z),Vector3(2.866,.749,z),.242,.082,hue,WOOD)
			continue
		plank(Vector3(-10.104,.749,z),Vector3(cut-.013,.749,z),.242,.082,hue,WOOD)
		plank(Vector3(cut+.011,.749,z),Vector3(10.104,.749,z),.242,.082,[TAN,SUN,OAK][j%3],WOOD)
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			plank(Vector3(s*(6.434+3.41*k),.754,-3.224),Vector3(s*(6.434+3.41*k),.754,3.224),.472,.096,OAK,WOOD)
		for i in 5:
			var x=s*(1.82+i*2.)
			var base=Vector3(x,.612,4.964)
			strut(base,base+UP*1.081,.077,OAK,WOOD,8,true)
			if i<4:
				var line=[]
				for j in 6:line.append(base+Vector3(s*.4*j,1.-.218*sin(PI*j*.2),.0))
				cord(line,.017,HEMP,ROPE,5)
			strut(base+UP*.126,base+UP*.484-Z*.391,.044,STEEL,METAL)
			if i%2==0:
				ring(base+Z*.254-UP*.273,Z,.379,.091,OIL,TYRE,15,6)
				cord([base+UP*.39,base+Z*.331+UP*.03,base+Z*.144-UP*.011,base+UP*.321],.022,HEMP,ROPE,5)
		var p=Vector3(s*10.,.72,-4.94)
		strut(p,p+UP*2.37,.049,SUN,WOOD)
		lathe(p+UP*2.47,UP,[[-.124,.066],[.11,.077],[.167,.018]],"f6b55e",DRL,9)
	for side in [-1.,1.]:
		var step=Vector3(side*1.684,.571,5.437)
		strut(step,step+UP*.838-Z*.531,.053,OAK,WOOD,7)
	for i in 3:
		var step=Vector3(.0,.356+i*.145,5.796-i*.198)
		plank(step-X*1.716,step+X*1.716,.226,.071,SUN,WOOD)

func _shed():
	# Timber shack with an open serving window, a corrugated metal canopy,
	# rain gutter, handrail, insulated fish counter and hanging bulbs.
	var c=Vector3(.0,2.016,-.928)
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			var p=c+X*2.666*s+Z*2.067*j
			strut(p-UP*1.242,p+UP*1.301,.097,OAK,WOOD,8)
			var e=p+UP*1.179
			strut(e-Z*j*.641,e-UP*.62,.047,TAN,WOOD)
		frame(c+X*2.643*s,Z,UP,Vector2(4.115,2.411),.111,.055,LINEN,WOOD)
		frame(c+X*2.724*s+UP*.33,Z,UP,Vector2(2.878,1.228),.13,.058,GLAZE,GLASS_AUTO)
		for j in range(-2,3):
			var p=c+X*2.793*s+UP*.33+Z*.472*j
			strut(p-UP*.609,p+UP*.609,.033,SNOW0,WOOD)
		frame(c+Z*2.071+X*2.234*s,X,UP,Vector2(.838,2.381),.096,.036,LINEN,WOOD)
	frame(c-Z*2.07,X,UP,Vector2(5.288,2.341),.096,.037,TAN,WOOD)
	frame(c+Z*2.078-UP*.761,X,UP,Vector2(3.733,.812),.104,.024,"f7f5ed",BODY)
	plate(c+Z*2.132-UP*.341,Vector3(4.306,.085,.648),.057,OAK,WOOD)
	plate(c+Z*2.134-UP*.284-X*1.21,Vector3(.621,.064,.455),.016,SUN,WOOD)
	for sign0 in [-1.,1.]:
		var bar=c+Z*sign0*2.062+UP*1.17
		slat(bar-X*2.71,bar+X*2.71,.172,TAN,WOOD)
		var roof=[]
		for j in 3:
			var row=[]
			for i in 109:
				var x=(i-54.)*.061
				var y=1.832-j*.354+.036*cos(float(i)*PI)+.076*pow(absf(x)*.31,4.)
				row.append(c+Vector3(x,y,j*(1.354 if sign0<0 else 1.539)*sign0))
			roof.append(row)
		skin(roof,"f8eee0",BODY,false)
		cord(roof[-1],.048,STEEL,METAL,4)
		for k in range(-3,4):
			var ridge=c+UP*1.796+X*1.022*k
			strut(ridge,ridge+Z*sign0*(2.694 if sign0<0 else 3.084)-UP*.723,.064,OAK,WOOD)
	var face=c+Vector3(.0,.894,2.529)
	frame(face,X,UP,Vector2(3.831,.573),.162,.025,"f3ece1",BODY)
	bezel(face+Z*.082,X*1.823,UP*.235,.045,LINEN,PAINT,.018)
	for s in [-1.,1.]:
		var p=face+X*2.262*s+Z*.163-UP*.461
		strut(p,p+UP*.611,.009,DARK,TYRE)
		lathe(p,UP,[[-.201,.069],[-.166,.115],[-.091,.137],[.114,.136],[.164,.097],[.178,.051]],"dd6423",GLOW,11,.03)
		for y in [.138,-.154]:ring(p+UP*y,UP,.115,.014,COPPER,METAL,11,4)
		strut(p-UP*.165,p-UP*.311,.016,"b34e22",ROPE)
		for j in 3:
			var lamp=p+Z*.173+X*j*2.739*s-UP*.148
			if j>0:
				rod(lamp+UP*.142,lamp+UP*.178,.077,OIL,PLAIN,7)
				ball(lamp+UP*.079,Vector3(.053,.081,.053),"fed681",DRL,7)
			if j<2:
				var span=[]
				for l in 7:span.append(lamp+Vector3(l*.456*s,.171-.209*sin(l*PI/6.),.0))
				cord(span,.008,DARK,TYRE,4)
		var pole=p+Z*.176+X*5.476*s
		strut(pole-UP*2.872,pole+UP*.448,.048,OAK,WOOD)
	for j in 3:
		var platform=Vector3(1.902-j*1.92,.871,-1.123)
		strut(platform,platform+UP*.486,.063,STEEL,METAL)
		rod(platform+UP*.41,platform+UP*.489,.283,TAN,WOOD,12)
	var chimney=c-X*2.31-Z*1.476
	rod(chimney,chimney+UP*2.416,.154,STEEL,METAL,12)
	rod(chimney+UP*2.479,chimney+UP*2.609,.211,OIL,METAL,11,.124)
	var lifering=Vector3(2.21,1.796,1.269)
	ring(lifering,Z,.325,.077,FLOAT,PLAIN,23,7)
	for j in 4:
		var d=X.rotated(Z,j*PI*.5+.423)
		ring(lifering+d*.325,Z.cross(d),.074,.023,LINEN,ROPE,10,5)

func _oysters():
	# Shell clusters along braided droppers. The green slats carry the
	# lifted strings. Rows lower into the water behind the picking trays.
	for s in [-1.,1.]:
		for k in 5:
			var x=(3.722+k*1.342)*s
			var p=Vector3(x,.998,.0)
			strut(p-Z*3.312,p+Z*3.312,.079,SUN,WOOD)
			for j in 6:
				var point=p+Z*(j-2.5)*1.077
				strut(point,point-UP*1.254,.013,HEMP,ROPE,4)
				for a in 4:
					var pos=point-UP*(.312+.133*a)+X*.046*sin(a*3.8+j)
					ball(pos,Vector3(.071,.099,.086),["575148","776c5b","90886f"][a%3],ROCK,6,.193)
		var rack=Vector3(s*6.357,.893,3.343)
		for y in [.0,.626,1.163]:
			var top=rack+UP*y
			strut(top-X*2.322,top+X*2.322,.045,TAN,WOOD)
		for x in [-2.255,2.255]:
			var p=rack+X*x
			strut(p-UP*.144,p+UP*1.356,.057,OAK,WOOD)
		for i in range(-6,7):
			var c=rack+X*(i*.323)
			strut(c,c+UP*1.214,.014,HEMP,ROPE,4)
			for j in 5:
				var q=c+UP*(.137+.183*j)+X*.043*cos(j*3.57+i)
				ball(q,Vector3(.097,.143,.054),["645948","857560","9e8c76"][(i+j+9)%3],ROCK,6,.21)
				ball(q+Z*.036,Vector3(.074,.078,.042),"cebea4",CERAMIC,5,.154)

func _ice():
	for s in [-1.,1.]:
		# Floating mesh tanks and feed buckets, a short block hoist and
		# orange EVA buoys marking the two walkways.
		for k in range(-4,5):
			var x=6.456*s+.732*k
			strut(Vector3(x,.737,-3.014),Vector3(x,.737,3.014),.031,SEA,PLAIN)
			for z in [-2.858,2.887]:
				var p=Vector3(x,.521,z)
				lathe(p,UP,[[-.186,.07],[-.143,.143],[.036,.165],[.139,.088],[.175,.021]],FLOAT,PLAIN,8)
		for i in range(-6,7):
			strut(Vector3(3.16*s,.744,i*.447),Vector3(9.774*s,.744,i*.447),.011,"6d9a8e",ROPE,4)
		var foot=Vector3(s*5.355,.78,3.611)
		strut(foot,foot+UP*2.57,.086,COPPER,METAL)
		strut(foot+UP*2.548,foot+UP*2.76+Z*2.786,.071,COPPER,METAL)
		strut(foot+UP*1.243,foot+UP*2.702+Z*1.694,.063,COPPER,METAL)
		var hook=foot+UP*2.759+Z*2.704
		rod(hook-X*.065,hook+X*.065,.118,STEEL,METAL,10)
		strut(hook-Z*.102,hook-UP*1.677,.012,HEMP,ROPE)
		arc(hook-UP*1.799,X*.096,UP*.132,-PI*.93,PI*.55,.013,STEEL,METAL,13,5)
		for i in 3:
			var p=foot-X*s*.598+UP*.142-Z*.318*i
			lathe(p,UP,[[-.127,.0],[-.125,.141],[.142,.168],[.161,.189],[.175,.183],[.175,.159],[-.092,.138]],SKY,PLAIN,10)
		for i in 5:
			push(Vector3(s*(7.094+i*.55),.876,4.026),Vector3(.0,.216*sin(i*4.),.0))
			plate(UP*.116,Vector3(.492,.409,.733),.069,SNOW0,PLAIN,2)
			plate(UP*.322,Vector3(.508,.082,.769),.048,CANOPY,PLAIN,2)
			bezel(UP*.127,Z*.394,UP*.247,.041,HEMP,ROPE,.013,2)
			pop()

func _cage():
	# Circular HDPE cage with two concentric flotation rings, safety
	# posts and a net tied to the underside of the maintenance walkway.
	var center=Vector3(16.3,.177,-3.16)
	for r in [4.756,5.44]:
		ring(center,UP,r,.234,"224757",PLAIN,36,8)
		ring(center+UP*1.08,UP,r,.037,"467076",PAINT,36,6)
	for j in 32:
		var a=j*TAU/32.
		var d=X*cos(a)+Z*sin(a)
		var q=Z*cos(a)-X*sin(a)
		var p=center+d*5.083
		plank(p-q*.478+UP*.25,p+q*.478+UP*.25,.697,.102,"587670",PLAIN)
		strut(p-d*.309,p-d*.309+UP*1.096,.043,PALE,PAINT)
		strut(p+d*.309,p+d*.309+UP*1.096,.043,PALE,PAINT)
		strut(p-d*.309,p-d*.309-UP*1.876,.021,DARK,ROPE)
		if j%4==0:rod(p-UP*.236-d*.578,p-UP*.236+d*.626,.223,"e0a423",PLAIN,9)
		var net=[]
		for n in 7:
			var t=n/6.
			net.append(center+d*(4.726*(1.-t))+UP*(1.078-.87*sin(PI*t)+.14*t))
		cord(net,.01,"5e8479",ROPE,4)
	for r in range(1,7):
		var f=r/7.
		ring(center+UP*(1.078-.87*sin(PI*f)+.14*f),UP,(1.-f)*4.756,.014,"648279",ROPE,21,4)
	plank(Vector3(9.844,.766,-3.114),Vector3(11.277,.42,-3.114),1.102,.121,SUN,WOOD)
	for s in [-1.,1.]:
		for k in 4:
			var p=Vector3(s*(3.873+k*1.786),.988,.0)
			strut(p-Z*3.606,p+Z*3.54,.068,"30595d",PLAIN)
			for i in range(-3,4):
				ball(p+Z*i*.833-UP*.631,Vector3(.17,.242,.174),"5c8c92" if i%2==0 else LINEN,PAINT,8)
		var post=Vector3(s*6.873,.807,4.339)
		for i in [-1.,1.]:
			strut(post+X*2.44*i,post+X*2.44*i+UP*1.641,.044,TAN,WOOD)
		strut(post-X*2.44+UP*1.553,post+X*2.44+UP*1.553,.039,SUN,WOOD)
		for i in range(-9,10):
			var rows=[]
			for j in 11:
				var f=j/10.
				var p=post+X*(i*.236+.03*sin(f*11.+i))+UP*(1.574-f*(1.07+.253*sin(i*1.36)))+Z*.106*sin(f*7.+i)
				var r=.105-.057*f
				rows.append([p-X*r,p+Z*.021,p+X*r])
			skin(rows,["355547","496342","3e5c45"][(i+9)%3],LEAF,false)

func _planks(j):
	var accent=[OAK,SKY,CANOPY][j]
	for s in [-1.,1.]:
		var chine=[]
		for m in 5:chine.append([])
		for k in 27:
			var t=k/26.
			var u=2.*t-1.
			var z=u*(3.816 if j==1 else 3.027)
			var w=.136+.861*(1.-pow(absf(u),2.23))
			if j==1:w+=.49*t*t*t
			var h=.472+.33*u*u+(1.-smoothstep(.0,.32,t))*.276
			chine[0].append(Vector3(.0,-.328+h*.183,z))
			chine[1].append(Vector3(s*w*.673,-.132,z))
			chine[2].append(Vector3(s*w*.881,h*.37,z))
			chine[3].append(Vector3(s*w*.938,h*.636,z))
			chine[4].append(Vector3(s*w,h,z))
		for i in 4:skin([chine[i],chine[i+1]],["673729",accent,SHELL,accent][i],WOOD,false)
		cord(chine[-1],.039,TAN,WOOD,6)
		for i in range(4,24,3):
			var line=[]
			for k in 5:line.append(chine[k][i]*Vector3(.951,.94,1.))
			cord(line,.021,SUN,WOOD,5)
		for index in [0,-1]:
			var a=[]
			var middle=[]
			for k in 5:
				var t=chine[k][index]
				a.append(t)
				middle.append(Vector3(.0,t.y,t.z))
			skin([a,middle],accent,WOOD,false)
		for i in [8,15,21]:
			var p=chine[-1][i]
			ring(p+X*s*.103-UP*.213,X,.191,.052,OIL,TYRE,13,5)
			cord([p,p+X*s*.113-UP*.01,p+X*s*.121-UP*.104],.013,HEMP,ROPE,4)
	for k in [-2.,-1.,.0,1.,2.]:
		var w=.861-.084*k*k
		plank(X*-w+UP*.403+Z*k,X*w+UP*.403+Z*k,.293,.074,TAN,WOOD)
	# Forward painter, tied off to a small work float.
	var line=[]
	for l in 8:
		var t=l/7.
		line.append(Vector3(.12+.311*t,.93-.738*t-.32*sin(PI*t),(-3.83 if j==1 else -3.02)-t*1.921))
	cord(line,.015,HEMP,ROPE,5)
	ball(line[-1],Vector3(.181,.18,.182),FLOAT,PLAIN,9)

func _sampan():
	var hoops=[]
	for j in 18:
		var z=lerpf(-.587,1.642,j/17.)
		var row=[]
		for i in 21:
			var a=PI*i/20.
			row.append(Vector3((.933-.092*z*z)*cos(a),.504+1.061*sin(a)+.008*cos(j*PI),z))
		hoops.append(row)
		if j%4==0:cord(row,.029,SUN,WOOD,5)
	skin(hoops,OIL,CANVAS,false)
	for s in [-1.,1.]:
		var p=Vector3(s*.858,.644,-.894)
		var d=Vector3(-.146*s,-.046,.993)
		strut(p-d*1.641,p+d*1.827,.027,TAN,WOOD)
		frame(p+d*1.613,d,X,Vector2(.617,.181),.038,.069,SUN,WOOD)
	for j in 4:
		ring(Vector3(.0,.474+j*.032,-2.121),UP,.223+j*.016,.018,HEMP,ROPE,17,4)

func _longtail():
	var c=Vector3(.0,.701,3.22)
	plate(c,Vector3(.606,.409,.83),.074,"b54628",METAL)
	rod(c-X*.359,c+X*.366,.192,OIL,METAL,11)
	for y in [.114,.216]:strut(c+X*.207+UP*y,c+X*.207+UP*y+Z*.742,.037,STEEL,METAL)
	strut(c,c+Vector3(.523,-.862,2.121),.041,STEEL,METAL)
	for side in [-1.,1.]:
		var p=Vector3(.969*side,.446,-.224)
		for z in [-1.327,1.307]:
			strut(p+Z*z,p+Z*z+UP*1.645,.032,STEEL,METAL)
			strut(p+Z*z+UP*1.411,p+Z*z*.71+UP*1.646,.023,STEEL,METAL)
	var roof=[]
	for j in 8:
		var row=[]
		for i in 19:
			var u=i/9.-1.
			row.append(Vector3(u*1.086,2.214-.17*u*u+.015*cos(j*4.5),-.224+.449*(j-3.5)))
		roof.append(row)
	skin(roof,"386c9c",CANVAS,false)
	cord(roof[0],.021,STEEL,METAL,5)
	cord(roof[-1],.023,STEEL,METAL,5)
	var mast=Vector3(.91,.463,1.341)
	strut(mast,mast+UP*2.771,.024,TAN,WOOD)
	for k in [1.94,2.313]:
		var p=mast+UP*k
		skin([[p,p+UP*.297],[p+Z*.604-UP*.011,p+Z*.618+UP*.265]],"f5b22b" if k<2. else "cb4436",CANVAS,false)
	rod(mast+UP*2.749,mast+UP*2.829,.053,COOL,DRL)
	for x in [-.477,.13]:
		plate(Vector3(x,.635,-2.177),Vector3(.564,.437,.77),.081,LINEN,PLAIN)

func _outrigger():
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var p=Vector3(.24*s,.543,1.482*t)
			cord([p,p+X*1.21*s+UP*.196,p+X*1.813*s+UP*.16,p+X*2.14*s-UP*.164],.051,SUN,WOOD,7)
		var center=X*2.387*s+UP*.192
		lathe(center,Z,[[-2.67,.009],[-2.329,.125],[-1.87,.204],[1.845,.222],[2.257,.14],[2.558,.031]],"568181",PAINT,10)
		for z in [-1.6,1.6]:ring(center+Z*z,Z,.216,.023,HEMP,ROPE,11,4)
		var boom=Vector3(s*.69,.596,.974)
		strut(boom,boom+Vector3(.536*s,.622,-3.8),.021,OIL,METAL)
	for i in range(-2,3):
		var p=Vector3(i*.311,.711,.0)
		ring(p,X,.306,.019,SEA,ROPE,14,4)
	for j in 17:
		var d=UP.rotated(X,j*TAU/17.)
		strut(Vector3(-.62,.711,.0)+d*.306,Vector3(.62,.711,.0)+d*.306,.008,LINEN,ROPE,4)

func _gull():
	# A gliding tern-like gull. Both wings pivot at the scapulae.
	lathe(O,Z,[[-.176,.014],[-.113,.057],[-.056,.087],[.033,.091],[.132,.067],[.211,.034],[.236,.021]],SNOW0,PLAIN,11,.021,false,.771)
	ball(Vector3(.0,.057,-.136),Vector3(.057,.058,.069),SNOW0,PLAIN,10)
	var beak=Vector3(.0,.048,-.174)
	lathe(beak,-Z,[[.0,.016],[.039,.018],[.077,.011],[.083,.0]],"da9e44",PLAIN,7)
	for s in [-1.,1.]:
		ball(Vector3(.049*s,.071,-.163),Vector3(.009,.009,.009),"202227",PLAIN,7)
		var foot=Vector3(.021*s,-.044,.139)
		strut(foot,foot+Z*.093,.004,"cb8553",PLAIN,5)
		for n in range(-1,2):strut(foot+Z*.092,foot+Vector3(.011*n,.0,.134),.003,"be7846",PLAIN,4)
	for j in range(-4,5):
		var p=Vector3(.011*j,.006,.153)
		var q=Vector3(.026*j,.013,.322-.012*absf(j))
		skin([[p-X*.026,p+X*.026],[q-X*.015,q+X*.013]],SNOW0,PLAIN,false)

func _wing():
	var rows=[]
	for j in 18:
		var s=j/17.
		var row=[]
		for k in 7:
			var t=k/6.
			var z=lerpf(-.074+.031*s-.078*sin(PI*s),.084+.062*sin(PI*s),t)
			var y=.074*sin(3.64*s)+.02*sin(t*PI)
			row.append(Vector3(s*.491,y,z))
		rows.append(row)
	skin(rows,"b6bdbe",PLAIN,false)
	for j in 21:
		var u=j/20.
		var base=rows[mini(17,j)][4]
		var end=Vector3(.636*u+.071*u*u,.061*sin(u*4.)-.012,.236-.146*u+.064*sin(PI*u))
		var step=X*.033+Z*.011
		skin([[base-step,base+step],[end-step*.79,end+step*.79],[end+Z*.021-step*.34,end+Z*.021+step*.34]],"444c55" if j>15 else SNOW0,PLAIN,false)
	for j in range(1,5):
		var p=rows[17][j]
		var end=Vector3(.689-j*.016,-.037,-.041+j*.028)
		skin([[p-Z*.026,p+Z*.026],[end-Z*.018,end+Z*.018]],"393e46",PLAIN,false)

func _cooler():
	plate(UP*.212,Vector3(.823,.424,.641),.066,SNOW0,PLAIN)
	plate(UP*.423,Vector3(.858,.069,.674),.047,SKY,PLAIN)
	for s in [-1.,1.]:
		bezel(UP*.234+X*.249*s,Z*.342,UP*.241,.041,"c1873a",ROPE,.016)
		frame(UP*.21+Z*.326*s,X,UP,Vector2(.363,.197),.018,.014,CANOPY,PAINT)
		for turn in [0.,PI/3.,-PI/3.]:
			var d=X.rotated(Z,turn)*.078
			strut(UP*.21+Z*.341*s-d,UP*.21+Z*.341*s+d,.008,COOL,REFLECTOR,5)
