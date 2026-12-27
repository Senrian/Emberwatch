extends "res://tools/east29_traffic_harbour.gd"
# A district rescue lookout and the small association sorting platform
# share the same slip, with different gear and roof silhouettes.
const GLINT=96
const REEF="22797b"
const CREAM="eee2cc"
const SHALE="495456"
const HOSE="285b4d"
const GREEN_BLUE="40748b"
const H=Vector3(.0,.0,-1.873)

func build():
	_platform()
	piece("workdeck")
	_cottage(false)
	_dispatch()
	piece("office")
	_cottage(true)
	_sorting()
	piece("shelter")
	_bags()
	piece("pots")
	_nav_tower()
	piece("column")
	_lantern()
	piece("optic")
	_derrick(false)
	piece("derrick")
	_derrick(true)
	piece("derrick_low")
	_bucket()
	piece("bucket")
	for s in [-1.,1.]:rod(Vector3(.087*s,.0,.0),Vector3(.087*s,1.,.0),.019,"5a5a54",METAL,6)
	piece("falls")
	_booth()
	piece("awning")
	_pen(false)
	piece("lines")
	_pen(true)
	piece("lines_low")
	_harvest()
	piece("basket")
	return data

func _platform():
	# Shore-facing bridge lands at local +Z. The open centre bay keeps a
	# clear course for passengers, while gabions enclose the side worktops.
	for i in 48:
		var z=(i-23.5)*.25
		var p=Vector3(.0,-.076,z)
		for j in [-1.,1.]:
			var shift=1.389*sin(i*4.739)
			var width=7.692-j*shift
			var tone=Color(OAK).darkened(.071+.097*sin(i*2.446+j))
			plate(p+X*(j*width*.5+shift),Vector3(width-.012,.152,.24),.013,tone,WOOD,1)
	for x in [-7.49,-3.6,.0,3.6,7.49]:
		var p=Vector3(x,-.339,.0)
		plate(p,Vector3(.211,.426,11.99),.027,"76543d",WOOD,2)
		for z in [-5.719,-1.644,1.637,5.719]:
			var at=p+Z*z
			rod(at-UP*13.11,at+UP*.32,.192,"7d705e",RUST,9)
			rod(at-UP*.722,at-UP*.481,.216,SLATE_COLOR,SALT,10)
			var d=1. if x<.0 else -1.
			strut(at-UP*2.32,at+X*d*1.622,.063,GALV,METAL,8)
	for x in [-7.527,7.527]:
		for j in 7:
			var p=Vector3(x,.0,(j-3)*1.918)
			_post(p,1.016)
		for h in [.139,.52,.982]:
			var p=Vector3(x,h,.0)
			strut(p+Z*5.892,p-Z*5.892,.032,"59807a" if h<.8 else "bf843f",SALT)
	for s in [-1.,1.]:
		for j in 8:
			var x=lerpf(-7.53,7.53,j/7.)
			if s>.0 and absf(x)<1.281:continue
			_post(Vector3(x,.0,s*5.784),1.033)
		for h in [.148,.516,.987]:
			var p=Vector3(.0,h,5.784*s)
			if s<.0:strut(p-X*7.527,p+X*7.527,.036,"7f8c83",SALT,7)
			else:
				for t in [-1.,1.]:strut(p+X*3.214*t,p+X*7.526*t,.036,"7c867e",SALT)
		for z in [-4.141,4.356]:
			var p=Vector3(7.027*s,.0,z)
			_bollard(p)

func _cottage(open):
	var frame_color="8d6040" if open else "43627b"
	var material=WOOD if open else SALT
	var c=H
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var pillar=c+X*3.316*s+Z*2.392*t
			var foot=pillar+UP*.137
			plate(foot,Vector3(.437,.277,.442),.046,"98958c",ROCK)
			rod(foot,pillar+UP*3.077,.136,frame_color,material,11)
			for y in [.297,.477,2.579]:ring(pillar+UP*y,UP,.149,.014,"626f64",RUST,12,5)
			slat(pillar+UP*2.132,pillar+UP*3.009-X*.788*s,.128,frame_color,material)
			slat(pillar+UP*2.168,pillar+UP*2.996-Z*.717*t,.119,frame_color,material)
		var lintel=c+UP*3.047+Z*2.399*s
		strut(lintel-X*3.778,lintel+X*3.789,.128,frame_color,material,8)
		var edge=lintel+Z*.698*s+UP*.01
		var ridge=c+UP*3.986
		var span=edge-ridge
		var middle=ridge.lerp(edge,.5)
		frame(middle,X,span,Vector2(7.982,span.length()),.117,.041,"574840" if open else "78929e",ROOF if open else SALT,2)
		for i in range(-19,20):
			var x=X*i*.205
			if open:
				strut(ridge+x+UP*.081,edge+x+UP*.081,.067,"92573e" if i%3 else "a3624e",ROOF,7)
				ball(edge+x+UP*.051,Vector3(.074,.079,.069),"a26348",ROOF,6)
			else:
				strut(ridge+x+UP*.078,edge+x+UP*.078,.017,STEEL,METAL,5)
		strut(edge-X*4.097,edge+X*4.097,.089,frame_color,material)
		for i in range(-3,4):
			var x=X*i*1.096
			slat(ridge+x-UP*.142,edge+x-UP*.142,.11,frame_color,material)
		var apex=c+UP*3.971+X*3.511*s
		skin([[apex,apex+X*.001],[apex-Z*3.103-UP*.938,apex+Z*3.103-UP*.938]],GREY_WALL if open else WHITE,STONE,false)
		for t in [-1.,1.]:
			slat(apex,apex+Z*3.116*t-UP*.976,.123,frame_color,material)
		for x in [-2.307,.0,2.307]:
			var lamp=c+UP*2.878+X*x+Z*2.278*s
			if open:
				var canopy=lamp-UP*.141
				lathe(canopy,UP,[[-.248,.069],[-.151,.177],[-.031,.219],[.12,.176],[.186,.057]],"eb8553",GLOW,12)
				ring(canopy-UP*.207,UP,.114,.021,"6b4338",WOOD,13,5)
				strut(canopy-UP*.381,canopy-UP*.211,.022,"bf4222",CANVAS)
			else:
				frame(lamp,X,UP,Vector2(1.306,.12),.149,.038,"b2bfbc",METAL)
				strut(lamp-X*.619-UP*.053,lamp+X*.619-UP*.053,.043,LIGHT,GLOW)
	# Rear weatherboard and brass kick strip.
	for j in 15:
		var plank=c+UP*(.111+.197*j)-Z*2.443
		frame(plank,X,UP+Z*.131,Vector2(6.579,.211),.056,.017,"916c4d" if open else CREAM,material,1)
	var peak=c+UP*4.012
	strut(peak-X*4.126,peak+X*4.126,.123,"91553f" if open else TIDE,material,10)
	var sign0=c+UP*2.621+Z*2.733
	frame(sign0,X,UP,Vector2(3.567,.582),.143,.093,"935136" if open else "163a54",SALT,4)
	bezel(sign0+Z*.077,X*1.726,UP*.249,.072,"ffebbd",METAL,.012)
	for s in [-1.,1.]:
		var anchor=sign0+X*1.396*s
		rod(anchor+UP*.227,anchor+UP*.59,.017,STEEL,METAL,6)
		var bar=c+X*3.316*s+UP*1.164
		frame(bar,Z,UP,Vector2(4.726,2.321 if not open else 1.267),.139,.039,CREAM if not open else "876b50",ROCK if not open else WOOD,2)
		if not open:
			var window=bar+X*.076*s+UP*.591
			frame(window,Z,UP,Vector2(3.751,1.06),.063,.042,TIDE,PAINT)
			frame(window+X*.039*s,Z,UP,Vector2(3.492,.916),.043,.029,WINDOW,GLASS)
			for j in [-1.,.0,1.]:
				var mullion=window+X*.064*s+Z*.871*j
				strut(mullion-UP*.511,mullion+UP*.511,.027,CREAM,PAINT,5)
	var counter=c+Z*2.374
	frame(counter+UP*.468,X,UP,Vector2(6.436,.936),.52,.066,frame_color,material)
	plate(counter+UP*.964,Vector3(6.742,.11,.741),.047,"cfba91",WOOD)
	for j in 25:
		var rib=counter+X*(j-12)*.254+Z*.264
		strut(rib+UP*.061,rib+UP*.889,.019,SEAR if open else "567c94",material,5)

func _dispatch():
	var screen=H+UP*1.828+Z*2.338
	frame(screen,X,UP,Vector2(6.262,1.536),.091,.027,STEEL,METAL)
	for x in [-2.297,-.769,.769,2.297]:
		var p=screen+X*x+Z*.046
		frame(p,X,UP,Vector2(1.428,1.406),.047,.021,TIDE,PAINT)
		frame(p+Z*.026,X,UP,Vector2(1.348,1.297),.022,.016,WINDOW,GLASS)
		plate(p+Z*.073+UP*.039,Vector3(1.406,.056,.046),.014,CREAM,PAINT)
	for s in [-1.,1.]:
		var radio=H+UP*1.209+X*1.471*s+Z*2.53
		frame(radio,X,UP,Vector2(.443,.351),.281,.023,DARK,GREY)
		frame(radio+Z*.144+UP*.076,X,UP,Vector2(.316,.086),.021,.013,"54aea0",DISPLAY)
		for k in range(-2,3):
			var p=radio+Z*.14+X*.061*k-UP*.051
			rod(p,p+Z*.042,.019,STEEL,METAL,7)
		var antenna=radio+X*s*.173
		rod(antenna,antenna+UP*.541,.011,SEAL,TYRE,8,.004)
		var box=Vector3(s*2.6,.466,1.432)
		plate(box,Vector3(.848,.922,.673),.059,ORANGE,SALT,3)
		frame(box+Z*.341,X,UP,Vector2(.729,.797),.018,.018,"e3dcca",PAINT)
		bezel(box+Z*.349,X*.392,UP*.418,.028,SEAL,TYRE,.009)
		ring(box+Z*.392,Z,.213,.061,FIRE,PAINT,23,7)
		for i in 4:
			var d=X.rotated(Z,i*PI*.5)
			strut(box+Z*.399+d*.146,box+Z*.399+d*.282,.016,WHITE,PAINT,6)
	var pole=H+X*2.433+UP*3.214
	strut(pole,pole+UP*3.812,.045,STEEL,METAL,10)
	for k in 4:
		var p=pole+UP*(k*.218+2.473)
		strut(p-X*(.788-k*.101),p+X*(.788-k*.101),.013,STEEL,METAL)
	ball(pole+UP*3.817,Vector3.ONE*.074,"ff412b",BLINK,9)

func _sorting():
	for s in [-1.,1.]:
		var truss=H+X*s*1.827+Z*.168+UP*2.271
		strut(truss-X*1.243,truss+X*1.243,.047,OAK,WOOD)
		for j in 9:
			var c=truss+X*(j-4)*.278
			var weight=.961+.271*cos(j*1.581)
			cord([c+UP*.571,c,c-UP*weight],.011,ROPELINE,ROPE,5)
			for k in 8:
				var p=c-UP*(.051+weight*.116*k)+X*.033*sin(6.713*k)
				ball(p,Vector3(.077,.062,.037),["a49d7c","a29a87","786a53"][k%3],ROCK,6,.387)
	for j in 6:
		var c=Vector3((j-2.5)*1.044,1.046,.471)
		plate(c+UP*.027,Vector3(.883,.051,.586),.041,STEEL,METAL)
		bezel(c+UP*.101,X*.441,Z*.288,.057,STEEL,METAL,.038)
		for i in 29:
			var a=i*2.3999
			var p=c+Vector3(cos(a)*.067*sqrt(i),.116+.052*sin(i*1.937),sin(a)*.038*sqrt(i))
			ball(p,Vector3(.078,.034,.054),["bdb399","948e7d","6b6151"][i%3],ROCK,7,.29)
			ball(p+UP*.023,Vector3(.071,.016,.051),"ded8b9",CERAMIC,6,.18)
	# Knotted screen and net shuttle suspended across the rear bay.
	var mid=H+UP*1.59-FWD*-1.637
	for j in 21:
		var path=[]
		for i in 9:
			var t=i*.125
			path.append(mid+Vector3((j-10)*.241+.127*(i%2),1.136-t*2.016-.166*cos(j*.216),.217*sin(j*.614+t)))
		cord(path,.009,"63856a",ROPE,4)
	for i in 9:
		var path=[]
		for j in 21:
			var t=i*.125
			path.append(mid+Vector3((j-10)*.241+.127*(i%2),1.136-t*2.016-.166*cos(j*.216),.217*sin(j*.614+t)))
		cord(path,.009,"63856a",ROPE,4)

func _bags():
	for k in [-1.,1.]:
		var c=Vector3(.399*k,.31,.0)
		lathe(c,UP,[[-.3,.211],[-.169,.298],[.0,.332],[.191,.299],[.23,.177],[.387,.147],[.399,.0]],"769376",CANVAS,14,.116)
		for i in 7:
			var radius=.319-.144*pow(absf(i-3)/3.,2.)
			ring(c+UP*(i-3)*.082,UP,radius,.012,"425a3f",ROPE,12,4)
		for i in 9:
			var d=X.rotated(UP,i*TAU/9.)
			cord([c+d*.208-UP*.267,c+d*.282-UP*.217,c+d*.341,c+d*.307+UP*.176,c+d*.173+UP*.261,c+d*.151+UP*.38],.013,OAK,ROPE,4)
		ring(c+UP*.406,X,.081,.014,"b0915d",ROPE,9,4)

func _nav_tower():
	# White/red sector post. A service ladder, two raised balconies and
	# a winding cable are visible from the landing.
	lathe(O,UP,[[.0,2.121],[.183,2.131],[.536,1.711],[.577,1.442],[.837,1.357]],"a39e8c",ROCK,27)
	var profile0=[[.827,1.367],[1.152,1.17],[3.062,1.071],[4.819,.981],[6.967,.867],[8.124,.785],[9.329,.763],[10.304,.714]]
	for i in profile0.size()-1:
		lathe(O,UP,[profile0[i],profile0[i+1]],"b84025" if i in [2,4,6] else "f7f5e9",STONE,31)
	for h in [6.966,10.188]:
		var w=1.433 if h<8. else 1.659
		lathe(UP*h,UP,[[-.281,.78],[-.144,w],[.0,w],[.0,.061]],"e8e2d4",SALT,24)
		for j in 15:
			var p=UP*h+X.rotated(UP,TAU*j/15.)*(w-.073)
			strut(p,p+UP*1.116,.031,GALV,SALT)
		for y in [.379,.748,1.113]:ring(UP*(h+y),UP,w-.073,.029,WHITE,PAINT,25,5)
		for j in 7:
			var d=X.rotated(UP,j*TAU/7.)
			strut(UP*(h-.937)+d*.816,UP*(h-.151)+d*w*.908,.064,GALV,METAL)
	var hut=UP*10.202
	lathe(hut,UP,[[.0,.831],[.662,.78],[.693,.671]],"f0f1e8",PAINT,18)
	lathe(hut,UP,[[1.79,.897],[1.828,.947],[1.904,.937],[2.361,.173],[2.414,.074]],FIRE,PAINT,19)
	for j in 9:
		var p=hut+X.rotated(UP,j*TAU/9.)*.737
		strut(p+UP*.446,p+UP*1.806,.041,"517a82",METAL,6)
	var base=Vector3(.0,.0,-1.21)
	frame(base+UP*1.744,X,UP+Z*.046,Vector2(.844,1.739),.11,.086,TEAL,SALT,4)
	for s in [-1.,1.]:
		strut(Vector3(1.276,.912,.291*s),Vector3(.961,10.28,.291*s),.036,STEEL,METAL)
	for i in 30:
		var p=Vector3(1.271-i*.010517,1.113+i*.303,.0)
		strut(p-Z*.309,p+Z*.309,.021,STEEL,SALT,6)
	var p=Vector3(-.987,8.23,.0)
	frame(p,X,UP,Vector2(.421,.721),.141,.066,TEAL,SALT)
	for h in [3.714,8.442]:
		var r=1.027 if h<6. else .803
		for s in [-1.,1.]:
			var p0=Vector3(.0,h,r*s)
			ring(p0,Z,.153,.028,CREAM,SALT,16,5)
			rod(p0,p0+Z*s*.011,.13,WINDOW,GLASS,15)
	rod(UP*12.612,UP*13.664,.027,STEEL,METAL,9)
	ball(UP*13.677,Vector3.ONE*.093,FIRE,BLINK,9)

func _lantern():
	lathe(O,UP,[[-.344,.127],[-.314,.328],[-.231,.391],[.213,.397],[.338,.223],[.346,.0]],"f6e6ae",NAV,28)
	for i in range(-4,5):ring(UP*(i*.061),UP,.391,.028,"ffe8b2",NAV,29,5)
	lathe(O,Z,[[-.477,.191],[-.371,.357],[-.087,.424],[.0,.403]],STEEL,METAL,13)
	rod(Z*-.511,Z*-.371,.158,INK,PAINT,13)

func _derrick(low):
	# Travelling workshop crane with counterweight, wire pulley and ladders.
	lathe(O,UP,[[.0,1.044],[.162,1.084],[.239,.894],[.543,.649],[2.941,.552],[3.177,.748],[3.492,.772],[3.612,.432]],"34516c",SALT,14 if low else 21)
	var hinge=UP*3.553
	var knee=hinge+Z*3.278+UP*4.084
	var end=knee+Z*4.166+UP*1.112
	for s in [-1.,1.]:
		var q=hinge+X*.431*s
		slat(q,knee+X*.313*s,.282,ORANGE,SALT,.386)
		slat(knee+X*.313*s,end+X*.261*s,.229,ORANGE,SALT,.231)
		var cylinder=q+UP*1.222-Z*.066
		rod(cylinder,knee+X*s*.372-Z*.618,.119,"915c39",SALT,10)
		rod(knee+X*s*.372-Z*.631,knee+X*s*.351,.084,CHROME,METAL,8)
		var counter=q-Z*1.234
		frame(counter,Z,UP,Vector2(1.361,.831),.372,.113,"df7428",SALT,3)
		cord([counter+UP*.529,knee+X*.211*s+UP*.286,end+UP*.179+X*.179*s],.027,SEAL,METAL,6)
		for p in [hinge,knee,end]:bolt(p+X*s*.429,X*s,.148,STEEL)
	for p in [hinge,knee,end]:strut(p-X*.532,p+X*.532,.171,"986932",SALT,9)
	var roof=Vector3(-1.091,4.931,.187)
	plate(roof,Vector3(1.26,.136,1.176),.08,WHITE,PAINT)
	plate(roof-UP*1.303,Vector3(1.257,.436,1.201),.071,OCHRE,SALT)
	frame(roof-UP*.606,X,UP,Vector2(1.117,1.179),1.013,.053,WINDOW,GLASS)
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var p=roof+Vector3(.561*x,.0,.511*z)
			strut(p,p-UP*1.247,.033,STEEL,METAL,5)
	if low:return
	for y in [.442,2.914,3.436]:ring(UP*y,UP,.738,.048,STEEL,METAL,17,5)
	for j in 14:
		var p=X.rotated(UP,j*TAU/14.)*.971
		bolt(p+UP*.195,UP,.057)
	for i in 9:
		var p=hinge.lerp(knee,i/9.)
		var q=hinge.lerp(knee,(i+1)/9.)
		var side=1. if i%2 else -1.
		strut(p+X*.337*side,q-X*.337*side,.047,GALV,METAL,6)
		var t=knee.lerp(end,i/9.)
		var v=knee.lerp(end,(i+1)/9.)
		strut(t+X*.241*side,v-X*.241*side,.034,GALV,METAL,6)
	var height=roof-.612*UP
	for k in 8:
		var p=Vector3(-.551,k*.379+.481,.0)
		strut(p-Z*.281,p+Z*.281,.019,STEEL,METAL)
	for s in [-1.,1.]:
		strut(Vector3(-.577,.072,s*.277),Vector3(-.691,3.268,s*.277),.026,STEEL,METAL,7)
	var lamp=roof+UP*.114
	lathe(lamp,UP,[[-.061,.096],[.111,.097],[.127,.063],[.13,.0]],"ef9937",BLINK,11)

func _bucket():
	var c=O
	lathe(c,UP,[[-.831,.021],[-.764,.311],[-.603,.713],[-.404,.942],[-.012,.913],[.046,.852]],"9a683d",SALT,16,.0,false,.851)
	for i in 7:
		var q=Vector3((i-3)*.218,-.154,.0)
		strut(q+Z*.761,q-Z*.761,.047,OCHRE,SALT)
	ring(c,X,.207,.037,STEEL,METAL,12,5)
	for s in [-1.,1.]:
		strut(Vector3(.0,.152,.0),Vector3(.0,-.174,.759*s),.029,STEEL,METAL,6)

func _booth():
	for j in range(-4,5):
		var p=X*j*.482+UP*2.16
		var ribs=[]
		for v in 13:
			var t=v/6.-1.
			var h=.449*(1.-t*t)
			var q=p+UP*h+Z*t*1.43
			ribs.append([q-X*.241,q-UP*.039,q+X*.241])
		skin(ribs,"c95339" if j%2 else "dfd8ba",CANVAS,false)
		for s in [-1.,1.]:
			var line=ribs[0 if s<.0 else -1]
			skin([line,[line[0]-UP*.163,line[1]-UP*.224,line[2]-UP*.162]],"c95339" if j%2 else "dfd8ba",CANVAS,false)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var p=Vector3(1.967*s,.0,1.22*t)
			rod(p,p+UP*2.237,.051,"8a6153",WOOD,10)
			strut(p+UP*2.159,p+UP*1.749-X*.33*s,.043,VARNISH_KEY,WOOD)
		strut(Vector3(-2.127,2.175,1.391*s),Vector3(2.127,2.175,1.391*s),.044,"8e6348",WOOD)
	plate(UP*.866,Vector3(3.827,.115,2.156),.047,OAK,WOOD)
	for x in [-1.321,1.321]:
		for z in [-.742,.742]:strut(Vector3(x,.0,z),Vector3(x,.831,z),.062,RUSSET,WOOD)
	for i in range(-2,3):
		var p=X*i*.656+UP*.939
		lathe(p,UP,[[.0,.23],[.144,.311],[.192,.291],[.171,.262]],"b58352",CANVAS,14,.03)
		for k in 10:
			var q=p+X.rotated(UP,k*TAU/10.)*.197
			ball(q+UP*.169,Vector3(.071,.056,.083),"81906e" if i%2 else "917661",FLESH,7,.27)
const VARNISH_KEY="96634a"

func _pen(low):
	# Oyster long-lines tied between pairs of orange buoy drums.
	for side in [-1.,1.]:
		var a=X*5.34*side
		strut(a-Z*7.75,a+Z*7.75,.079,"2a575d",ROPE,7)
		for j in range(-3,4):
			var p=a+Z*j*2.39
			lathe(p,Z,[[-.591,.132],[-.497,.317],[-.391,.344],[.389,.352],[.513,.31],[.59,.141]],"d17335" if j%2 else "466f74",PAINT,9 if low else 13,.0,false,.921)
			if low:continue
			for s in [-1.,1.]:
				ring(p+Z*s*.288,Z,.36,.031,"b9a075",ROPE,13,5)
			var pin=p+X*.02
			cord([pin+X*.332,pin+UP*.411,pin-X*.351,pin-UP*.311,pin+X*.332],.021,"ac815c",ROPE,5)
		for j in [-1.,1.]:
			var post=a+Z*7.548*j
			rod(post-UP*2.747,post+UP*1.977,.071,OAK,WOOD,9)
			strut(post+UP*1.669,post+UP*1.878,.084,ORANGE,BLINK,8)
	for k in range(-4,5):
		var p=Z*1.725*k
		strut(p-X*5.53,p+X*5.53,.025,"debe87",ROPE,6)
		if low:continue
		for j in range(-3,4):
			var q=p+X*j*1.271
			ball(q,Vector3(.131,.181,.144),"d4c9a5" if j%2 else "434c43",PAINT,6)
			strut(q,q-UP*1.521,.021,ROPELINE,ROPE,5)
			if j%2:
				for i in range(1,5):
					ball(q-UP*i*.307,Vector3(.131,.196,.107),SHALE,ROCK,5,.29)

func _harvest():
	var c=UP*.084
	lathe(c,UP,[[-.047,.238],[-.015,.321],[.106,.357],[.23,.412],[.256,.391],[.211,.361]],"4c7d75",CANVAS,17,.022)
	ring(c+UP*.232,UP,.396,.016,STEEL,METAL,16,5)
	for i in 25:
		var v=Vector3(cos(2.4*i),.0,sin(2.4*i))
		var p=c+UP*(.172+sin(i*4.702)*.052)+v*sqrt(i)*.062
		ball(p,Vector3(.079,.053,.084),["bdb996","a69a7d","927962"][i%3],ROCK,7,.34)
		ball(p+UP*.032,Vector3(.071,.034,.073),CREAM,CERAMIC,7,.24)
	for j in [-1.,1.]:
		var p=c+Z*.33*j
		cord([p,p+UP*.218,c+UP*.556],.02,ROPELINE,ROPE,5)
