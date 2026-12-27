extends "res://tools/east29_traffic_forms.gd"
# Flag stops fit inside the surveyed three-metre planting clearance. The
# roofs, brackets and enamel silhouettes vary with their local craft traditions.
const VARNISH="825a42"
const TILE="41494a"
const WOODEN="976947"
const LINEN="eadcbb"
const COLORS=["357450","a66b2a","305d83","237f82","28758a","5b7196","ac5c39","335f8b","526332","7a486e","92532f","317594","8d5425"]

func build():
	for j in COLORS.size():
		_post(j)
		_seat(j)
		match j:
			0:_tea()
			1:_grain()
			2:_harbor()
			3:_island()
			4:_porcelain()
			5:_ridge()
			6:_oyster()
			7:_alpine()
		piece("stop_%d"%(101+j))
	_post(7)
	_seat(7,true)
	piece("change")
	return data

func _post(j):
	var tint=COLORS[j]
	var pole=Vector3(.0,.0,.0)
	lathe(pole,UP,[[.0,.147],[.051,.149],[.069,.089],[.174,.069],[.204,.053],[2.172,.048],[2.217,.0]],tint,METAL,13)
	var sign0=UP*1.948
	for side in [-1.,1.]:
		var d=Z*side
		rod(sign0,sign0+d*.083,.373,tint,METAL,28)
		rod(sign0+d*.084,sign0+d*.091,.348,"f4eddd",REFLECTOR,28)
		ring(sign0+d*.094,d,.317,.006,tint,PAINT,31,5)
		frame(sign0+d*.102-UP*.135,X,UP,Vector2(.431,.113),.013,.029,tint,PAINT)
	var tag=UP*1.217
	frame(tag,X,UP,Vector2(.801,.672),.133,.076,tint,METAL,4)
	for s in [-1.,1.]:
		var d=Z*s
		frame(tag+d*.068,X,UP,Vector2(.767,.635),.009,.054,"ebece0",GLOW,4)
		frame(tag+d*.078+UP*.173,X,UP,Vector2(.723,.223),.009,.041,tint,PAINT)
		for x in [-1.,1.]:
			var p=tag+d*.073+X*.339*x-UP*.246
			bolt(p,d,.012)
		strut(tag+d*.084-UP*.121-X*.295,tag+d*.084-UP*.121+X*.295,.0037,tint,PAINT,5)
	# Projecting route flag legible when looking along the road.
	var badge=Vector3(.0,2.526,.0)
	frame(badge,Z,UP,Vector2(.641,.291),.112,.088,tint,METAL,4)
	for s in [-1.,1.]:
		bezel(badge+X*.056*s,Z*.296,UP*.123,.061,"e8e6d5",REFLECTOR,.0063)

func _seat(j,open=false):
	open=open or j>7
	var tint=COLORS[j]
	var wood=j<=1 or j==5 or j>=7
	var frame_color=VARNISH if wood else tint
	var frame_mat=WOOD if wood else METAL
	for x in [-2.566,-.691]:
		var at=Vector3(x,.0,1.081)
		plate(at+UP*.061,Vector3(.267,.146,.258),.059,"817e72",ROCK)
		rod(at+UP*.137,at+UP*(.923 if open else 2.258),.063,frame_color,frame_mat,11)
		for y in [.231,.672,.913 if open else 2.087]:rod(at+UP*(y-.02),at+UP*(y+.022),.072,TILE,METAL,9)
		if not open:slat(at+UP*1.681,at+UP*2.134-Z*.773,.068,frame_color,frame_mat)
		var foot=at-Z*.378
		slat(foot+UP*.027,foot+UP*.439,.063,frame_color,frame_mat)
		slat(at+UP*.416,at+UP*.416-Z*.592,.071,frame_color,frame_mat)
		plate(foot+UP*.014,Vector3(.176,.06,.198),.041,STEEL,METAL)
	var seat=Vector3(-1.631,.482,.712)
	for k in 4:
		var p=seat+Z*(k-1.5)*.106
		plate(p,Vector3(2.09,.054,.094),.019,WOODEN if j!=2 else ATRIM,WOOD if j!=2 else METAL)
		for s in [-1.,1.]:bolt(p+UP*.029+X*.939*s,UP,.009,STEEL)
	for k in 3:
		var p=seat+UP*(.192+k*.088)+Z*(.251+.017*k)
		frame(p,X,UP,Vector2(2.033,.079),.043,.018,VARNISH if wood else tint,frame_mat)
	if open:
		for x in [-2.558,-.693]:
			var peg=Vector3(x,.935,1.081)
			ball(peg,Vector3(.067,.031,.067),STEEL,METAL,8)
			for y in [.669,.757,.845]:
				bolt(Vector3(x,y,.941),-Z,.0126,STEEL)
		return
	var placard=Vector3(-1.623,1.511,1.069)
	frame(placard,X,UP,Vector2(1.826,.605),.065,.046,frame_color,frame_mat)
	frame(placard-Z*.037,X,UP,Vector2(1.731,.512),.016,.037,LINEN,GLOW)
	frame(placard-Z*.047+UP*.112,X,UP,Vector2(1.701,.25),.008,.047,tint,PAINT)
	strut(placard-X*.721-UP*.126-Z*.052,placard+X*.721-UP*.126-Z*.052,.0081,tint,PAINT,5)
	for k in 8:
		var c=placard+X*(k-3.5)*.202-UP*.126-Z*.056
		ring(c,Z,.024,.0061,tint,PAINT,9,4)
		rod(c,c-Z*.007,.016,"f4e7cd",PAINT,8)
	var tube=Vector3(-1.621,2.121,.371)
	strut(tube-X*.738,tube+X*.738,.019,"f3e8ba",GLOW,7)

func _tea():
	var c=Vector3(-1.631,2.23,.451)
	for s in [-1.,1.]:
		var side=Z*s
		slat(c+X*1.139+side*.711,c-X*1.139+side*.711,.078,VARNISH,WOOD)
		var rows=[]
		for j in 7:
			var r=[]
			var curve=j/6.
			for k in 21:
				var x=k/10.-1.
				r.append(c+X*(1.191*x)+side*(.851*curve)+UP*(.28*pow(1.-curve,1.8)+.076*pow(absf(x),4.)))
			rows.append(r)
		skin(rows,TILE,ROOF,false)
		for k in 21:
			var line=[]
			for row in rows:line.append(row[k])
			cord(line,.023,"596260",ROCK,6)
			bolt(line[-1],side,.019,TILE)
		for x in [-.922,.922]:
			var edge=c+X*x+side*.74
			slat(edge,edge-side*.716+UP*.283,.058,VARNISH,WOOD)
	rod(c-X*1.237+UP*.296,c+X*1.237+UP*.296,.067,TILE,ROCK,12)
	var lantern=c+X*.863-Z*.651-UP*.146
	lathe(lantern,UP,[[-.118,.019],[-.088,.064],[-.024,.081],[.076,.069],[.106,.039],[.145,.012]],"efca77",GLOW,13)
	for y in [-.109,.091]:rod(lantern+UP*y,lantern+UP*(y+.021),.038,TILE,METAL,9)

func _grain():
	var c=Vector3(-1.63,2.226,.451)
	push(c,Vector3(.087,.0,.0))
	plate(O,Vector3(2.413,.083,1.664),.078,WOODEN,WOOD)
	for j in 27:
		var q=X*((j-13.)*.085)+UP*.057
		strut(q-Z*.851,q+Z*.851,.039,"b79558",WOOD,7)
	for j in [-1.,1.]:
		var p=Z*j*.779
		slat(p-X*1.182,p+X*1.182,.077,VARNISH,WOOD)
	pop()
	for side in [-1.,1.]:
		var p=c+X*side*.947-Z*.298
		for j in range(-2,3):
			var a=p+Z*.103*j-UP*.017
			strut(a,a-UP*(.119+.054*(j%2)),.011,"ceb16b",ROPE,6)
			lathe(a-UP*.217,UP,[[-.089,.0],[-.058,.036],[.041,.029],[.087,.0]],"c89639",FLESH,7,.087)

func _harbor():
	var c=Vector3(-1.631,2.215,.491)
	push(c,Vector3(-.061,.0,.0))
	plate(O,Vector3(2.458,.121,1.748),.071,COLORS[2],PAINT,3)
	for j in 19:
		var p=X*((j-9.)*.123)+UP*.067
		slat(p-Z*.842,p+Z*.842,.041,STEEL,METAL)
	slat(Vector3(-1.171,.0,-.864),Vector3(1.171,.0,-.864),.031,YELLOW,REFLECTOR)
	pop()
	for s in [-1.,1.]:
		var top=c+X*(.918*s)+Z*.594
		cord([top-Z*1.243,top+UP*.391,top],.017,STEEL,METAL,7)
		ball(top+UP*.396,Vector3(.043,.04,.043),YELLOW,REFLECTOR,8)

func _island():
	var panel=Vector3(-1.648,2.197,.431)
	var ribs=[]
	for j in 9:
		var row=[]
		for i in 17:
			var t=i/16.
			var u=j/8.-.5
			row.append(panel+Vector3(u*2.387,.291*sin(t*PI)+.281*u*u,(t-.5)*1.729))
		ribs.append(row)
	for k in 8:skin([ribs[k],ribs[k+1]],"e1e0cc" if k%2 else "549997",CANVAS,false)
	for j in [0,2,4,6,8]:cord(ribs[j],.019,STEEL,METAL,7)
	for k in [0,-1]:
		var edge=[]
		for row in ribs:edge.append(row[k])
		cord(edge,.0187,COLORS[3],METAL,6)
	var buoy=panel+Vector3(.863,-.238,-.693)
	ring(buoy,Z,.131,.031,"d16a32",PAINT,23,6)
	strut(buoy+UP*.152,buoy+UP*.293,.008,"c0ae83",ROPE,5)
	for i in 4:
		var a=TAU*i/4.
		var axis=Vector3(cos(a),sin(a),.0)
		ring(buoy+axis*.131,Z.cross(axis),.033,.007,"e8e0c4",ROPE,11,4)


func _porcelain():
	# White glazed eaves with cobalt flower medallions, each assembled out
	# of six curved brush strokes on the ceramic gutter caps.
	var c=Vector3(-1.631,2.223,.456)
	for s in [-1.,1.]:
		var gutter=c+Z*.738*s
		strut(gutter-X*1.182,gutter+X*1.182,.044,"265988",PAINT)
		var panel=[]
		for t in 8:
			var v=t/7.
			var line=[]
			for j in 21:
				var x=(j*.1-1.)*1.187
				var h=.314*pow(1.-v,1.634)+.051*pow(absf(x),4.)*v*v
				line.append(c+Vector3(x,h,s*.817*v))
			panel.append(line)
		skin(panel,"d9e2de",PAINT,false)
		for j in 21:
			var seam=[]
			for row in panel:seam.append(row[j])
			cord(seam,.027,"376384" if j%4==2 else "e6e9e2",PAINT,6)
			var cap=seam[-1]
			var normal=Z*s
			rod(cap-normal*.039,cap+normal*.041,.051,"dde4df",PAINT,11)
			ring(cap+normal*.042,normal,.044,.005,"22517e",PAINT,11,4)
			if j%2:
				rod(cap+normal*.043,cap+normal*.047,.018,"1c537c",PAINT,7)
				continue
			for k in 6:
				var d=X.rotated(normal,k*PI/3.)
				var p=cap+normal*.047
				strut(p+d*.009,p+d*.031,.0047,"24537f",PAINT,4)
		for x in [-.919,.919]:
			var foot=c+X*x+Z*s*.631
			strut(foot,foot+UP*.272-Z*s*.613,.039,"235580",PAINT,7)
		cord(panel[-1],.027,"154374",PAINT,7)
	var crest=c+UP*.339
	rod(crest-X*1.178,crest+X*1.178,.063,"37679c",PAINT,13)
	for s in [-1.,1.]:
		var end=crest+X*s*1.153
		lathe(end,UP,[[-.064,.057],[.012,.071],[.061,.043],[.092,.061],[.137,.031],[.156,.0]],"d4dbd4",PAINT,13)
		ring(end+UP*.067,UP,.048,.007,"195881",PAINT,12,4)
		var at=Vector3(-1.631+.93*s,.886,1.081)
		for j in 3:
			var h=at+UP*j*.061
			lathe(h,UP,[[-.031,.068],[-.028,.076],[.027,.076],[.031,.068]],"efeeeb",PAINT,12)
			ring(h,UP,.077,.008,"385e98",PAINT,13,4)

func _ridge():
	var c=Vector3(-1.631,2.22,.423)
	for s in [-1.,1.]:
		var root=c+X*.944*s
		cord([root+Z*.647,root+UP*.414,root-Z*.736],.047,VARNISH,WOOD,7)
		strut(root-Z*.62,root+Z*.671,.043,VARNISH,WOOD,8)
		for a in [-1.,1.]:
			strut(root+UP*.374,root+Z*.236*a,.021,WOODEN,WOOD,6)
	# Edges rolled upward on the standing seams. Two parallel snow guards
	# run above each eave. The barrel vent is capped at the ridge.
	for s in [-1.,1.]:
		var centre=c+UP*.249+Z*s*.401
		var span=Z*s*.821-UP*.433
		var d=UP*.821+Z*s*.433
		frame(centre,X,span,Vector2(2.421,.953),.061,.021,"475764",METAL,2)
		for j in range(-8,9):
			var p=centre+X*j*.146+d*.042
			strut(p-span*.509,p+span*.509,.009,"8b9797",METAL,5)
			if j%4:continue
			var q=p+span*.359
			slat(q,q+d*.132,.018,STEEL,METAL)
		for t in [.071,.124]:
			var bar=centre+span*.359+d*(t+.044)
			strut(bar-X*1.183,bar+X*1.183,.014,"95a6b3",METAL,7)
		var gutter=centre+span*.497
		strut(gutter-X*1.231,gutter+X*1.231,.037,STEEL,METAL,9)
	var ridge=c+UP*.463
	rod(ridge-X*1.217,ridge+X*1.217,.052,"5b6773",METAL,11)
	var cup=c+Vector3(-.764,.47,.0)
	lathe(cup,UP,[[-.08,.114],[.037,.121],[.064,.073],[.127,.059],[.143,.151],[.157,.142],[.223,.0]],"a4adb4",METAL,14)
	for s in [-1.,1.]:
		var base=Vector3(-1.631+.938*s,1.272,1.082)
		for h in [-.387,.622]:
			var p=base+UP*h
			lathe(p,UP,[[-.039,.081],[.039,.081]],"475156",METAL,12)
			bolt(p-Z*.082,FWD,.018,"a0875f")
		strut(base+UP*.596,base+UP*.937-X*.391*s,.041,WOODEN,WOOD,7)
	var weather=Vector3(-2.684,1.493,.977)
	frame(weather,X,UP,Vector2(.127,.623),.046,.027,LINEN,PAINT)
	strut(weather+Z*-.031-UP*.246,weather+Z*-.031+UP*.224,.011,"b94527",PAINT,7)
	ball(weather+Z*-.03-UP*.252,Vector3(.026,.026,.017),"bd4934",PAINT,8)
	for k in range(-6,7):
		var p=weather+UP*k*.031-Z*.029
		strut(p-X*.046,p-X*(.018 if k%2 else .003),.003,DARK,PAINT,4)

func _oyster():
	var c=Vector3(-1.63,2.267,.445)
	# A striped shopfront awning pulled over four arched stainless ribs.
	for j in range(-6,7):
		var x=.195*j
		var rib=[]
		for k in 13:
			var t=k/6.-1.
			rib.append(c+Vector3(x,.137*(1.-t*t)+.034*t,t*.805))
		if j%3==0:cord(rib,.021,CHROME,METAL,7)
		if j==6:continue
		var fabric=[]
		var tint="efe1ca" if j%2 else "b95d3e"
		for p in rib:
			var row=[]
			for k in 5:
				row.append(p+X*(k*.04875)+UP*(.027-.018*sin(k*PI*.25)))
			fabric.append(row)
		skin(fabric,tint,CANVAS,false)
		var end=fabric.front()
		var lower=[]
		for k in end.size():lower.append(end[k]-UP*(.066+.077*sin(k*PI*.25)))
		skin([end,lower],tint,CANVAS,false)
		cord(lower,.005,"785841",ROPE,4)
	for side in [-1.,1.]:
		var edge=c+Z*.804*side
		strut(edge-X*1.193,edge+X*1.193,.032,STEEL,METAL)
		var anchor=c+X*.998*side
		cord([anchor-Z*.722-UP*.085,anchor+Z*.644-UP*.041,anchor+Z*.644-UP*.593],.019,STEEL,METAL,8)
		var rope=[]
		for k in 13:
			var t=k/6.-1.
			var point=anchor+Vector3(.097*side,-.073-.167*(1.-t*t),.687*t)
			rope.append(point)
			if k%3!=0:continue
			lathe(point,Z,[[-.073,.011],[-.039,.041],[.033,.041],[.071,.012]],"e88832" if k%2 else "e9d6a8",CANVAS,8)
		cord(rope,.008,"7a6551",ROPE,5)
		var reel=Vector3(-1.631+.928*side,.929,1.081)
		for j in 9:ring(reel+UP*(.017*j),UP,.072,.011,"96784c",ROPE,11,5)

func _alpine():
	# Steep folded zinc roof with snow guards, timber gable and drip chain.
	var root=Vector3(-1.631,2.246,.452)
	var ridge=root+UP*.514
	for s in [-1.,1.]:
		var edge=root+Z*.846*s
		var panel=edge-ridge
		var c=(edge+ridge)*.5
		frame(c,X,panel,Vector2(2.583,panel.length()),.085,.037,"425968",METAL,3)
		for j in range(-9,10):
			var shift=X*j*.136+UP*.043
			strut(ridge+shift,edge+shift,.012,STEEL,METAL,6)
		for j in [-1.,1.]:
			var p=edge+X*j*.991
			slat(p,p-panel,.093,"935642",WOOD,.119)
			slat(p,p-Z*.936*s,.084,VARNISH,WOOD)
			strut(p+UP*.071,p+UP*.169,.016,STEEL,METAL,7)
		strut(edge+UP*.171-X*1.224,edge+UP*.171+X*1.224,.022,"bb8058",METAL,7)
		var runoff=edge+Z*.054*s
		strut(runoff-X*1.291,runoff+X*1.291,.037,"976145",METAL,8)
		var frame0=root+X*s*1.188
		skin([[frame0-Z*.798,frame0+Z*.798],[frame0+UP*.451,frame0+UP*.452+Z*.001]],WOODEN,WOOD,false)
		for k in range(-4,5):
			var at=frame0+Z*k*.157+X*.009*s
			strut(at,at+UP*(.433-absf(k)*.081),.022,VARNISH,WOOD,6)
		var badge=frame0+X*s*.031+UP*.19
		rod(badge,badge+X*s*.038,.102,"224d69",PAINT,17)
		for k in 3:
			var d=UP.rotated(X,float(k)*PI/3.)
			strut(badge+X*s*.048+d*.064,badge+X*s*.048-d*.064,.007,"eee9ce",REFLECTOR,6)
	rod(ridge-X*1.311,ridge+X*1.311,.068,"a87a55",METAL,11)
	var corner=Vector3(-2.781,2.24,1.353)
	for i in 32:
		var p=corner-UP*(i*.068)
		ring(p,Z if i%2 else X,.036,.006,"a78157",METAL,8,4,.75)
