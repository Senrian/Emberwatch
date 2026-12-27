extends "res://tools/east29_traffic_forms.gd"
# Typical steel and glass roadside shelter with solar roof, slatted bench and
# translucent destination panels. The front plane faces the road at -Z.
const JADE="197969"
const FRAME="34454b"
const SILVER="afbab7"
const PANEL="dce6df"
const SLAT="a67147"

func build():
	push(Z*.328)
	_post()
	pop()
	push(Z*-.532)
	_shelter()
	_bench()
	_panel()
	pop()
	piece("body")
	push(Z*-.532)
	for j in 2:
		var p=Vector3(-3.371-1.564*j,1.281,1.677)
		pane(p,X*.751,UP*1.042,.037,"97b5b8")
	pop()
	piece("glass")
	return data

func _fasten(p):
	plate(p+UP*.052,Vector3(.365,.092,.37),.051,FRAME,METAL,3)
	for u in [-1.,1.]:
		for v in [-1.,1.]:bolt(p+Vector3(.128*u,.1,.121*v),UP,.021)

func _post():
	_fasten(O)
	lathe(O,UP,[[.079,.117],[.176,.115],[.238,.101],[.262,.076],[.307,.071],[2.167,.066],[2.201,.055]],FRAME,METAL,18)
	for y in [.281,.319,.778,1.036,1.979]:rod(UP*y,UP*(y+.027),.081,SILVER,METAL,14)
	var badge=UP*2.789
	rod(badge-X*.049,badge+X*.049,.235,FRAME,METAL,29)
	for side in [-1.,1.]:
		var d=X*side
		rod(badge+d*.045,badge+d*.057,.219,JADE,PAINT,27)
		ring(badge+d*.058,d,.194,.008,"e4efd7",REFLECTOR,25,5)
	var centre=UP*2.201
	frame(centre,X,UP,Vector2(1.072,.714),.144,.138,FRAME,METAL,6)
	for s in [-1.,1.]:
		frame(centre+Z*.077*s,X,UP,Vector2(1.039,.681),.011,.116,JADE,PAINT,6)
		bezel(centre+Z*.087*s,X*.489,UP*.309,.097,PALE,REFLECTOR,.007,5)
		frame(centre+Z*.089*s+UP*.123,X,UP,Vector2(.844,.311),.007,.043,PANEL,GLOW)
	var plate0=Vector3(.0,1.413,.0)
	frame(plate0,X,UP,Vector2(.732,.763),.112,.064,SILVER,METAL,4)
	for s in [-1.,1.]:
		frame(plate0+Z*.061*s,X,UP,Vector2(.697,.722),.012,.047,PANEL,PAINT,4)
		frame(plate0+Z*.069*s+UP*.253,X,UP,Vector2(.663,.133),.012,.029,FRAME,INTERIOR)
		for j in 3:
			var q=plate0+Z*.067*s-UP*(.011+.112*j)
			strut(q-X*.293,q+X*.292,.0052,"829392",PAINT,4)

func _shelter():
	var head=Vector3(-3.669,2.642,.739)
	for x in [-6.625,-5.749,-4.155,-2.589,-.791]:
		var p=Vector3(x,.0,1.677)
		_fasten(p)
		frame(p+UP*1.333,X,UP,Vector2(.114,2.566),.151,.031,FRAME,METAL,2)
		var bend=p+UP*2.366
		cord([bend-UP*.349,bend-UP*.079,bend-Z*.051,bend-Z*.239+UP*.074,bend-Z*1.644+UP*.112],.068,FRAME,METAL,8)
		for y in [.297,1.421,2.257]:
			for s in [-1.,1.]:
				var q=p+UP*y+X*.067*s
				strut(q-Z*.044,q+Z*.049,.028,SILVER,METAL,6)
				bolt(q-Z*.041,-Z,.014)
	plate(head,Vector3(6.41,.165,2.321),.228,FRAME,METAL,5)
	plate(head+UP*.068,Vector3(6.382,.099,2.313),.198,JADE,PAINT,4)
	for s in [-1.,1.]:
		strut(head+X*3.033+Z*1.102*s,head-X*3.032+Z*1.102*s,.023,PANEL,PAINT,7)
		var tube=head-UP*.107+Z*.681*s
		strut(tube-X*2.921,tube+X*2.935,.031,"fcefc9",GLOW,8)
	for x in [-2.093,.0,2.093]:
		var pod=head+UP*.179+X*x
		push(pod,Vector3(-.072,.0,.0))
		plate(O,Vector3(1.93,.047,1.873),.041,SILVER,METAL)
		plate(UP*.024,Vector3(1.877,.011,1.802),.016,"162b41",LENS)
		for j in 16:
			var q=UP*.032+X*((j-7.5)*.114)
			strut(q-Z*.902,q+Z*.902,.003,"586376",METAL,4)
		for j in 9:
			var q=UP*.033+Z*((j-4.)*.217)
			strut(q-X*.934,q+X*.929,.003,"596877",METAL,4)
		pop()
	for j in 2:
		var p=Vector3(-3.371-1.564*j,1.281,1.659)
		for side in [-1.,1.]:
			strut(p+X*.746+UP*side*1.034,p-X*.746+UP*side*1.034,.018,SILVER,METAL)
		for y in [-.158,-.124,.149]:
			var q=p+UP*y-Z*.007
			strut(q+X*.74,q-X*.74,.008,JADE if y<.0 else PALE,PAINT,5)
		for k in 11:
			var q=p+X*((k-5)*.134)-Z*.011
			arc(q,X*.04,UP*.05,.126,PI-.126,.0042,JADE,PAINT,7,4)
			strut(q-X*.039,q+X*.04,.0042,JADE,PAINT,4)

func _bench():
	var c=Vector3(-4.157,.471,1.137)
	for j in range(-2,3):
		var q=c+Vector3(.0,.0027*j*j,.099*j)
		plate(q,Vector3(2.829,.057,.087),.023,SLAT,WOOD,3)
		for s in [-1.,1.]:bolt(q+UP*.028+X*1.258*s,UP,.0086,STEEL)
	for j in 3:
		var q=c+Vector3(.0,.244+.083*j,.229+.013*j)
		frame(q,X,UP,Vector2(2.827,.073),.051,.021,SLAT,WOOD,2)
		for s in [-1.,1.]:bolt(q-Z*.028+X*1.258*s,-Z,.0086,STEEL)
	for x in [-1.258,-.426,.426,1.258]:
		var p=c+X*x
		var foot=Vector3(p.x,.0,p.z)
		slat(p-UP*.049-Z*.205,p-UP*.049+Z*.197,.073,FRAME,METAL)
		slat(p-UP*.049,foot,.101,FRAME,METAL)
		plate(foot+UP*.023,Vector3(.26,.046,.27),.027,FRAME,METAL)
		var rest=p+Z*.244
		cord([p-UP*.041-Z*.219,p+UP*.128-Z*.216,p+UP*.194-Z*.149,p+UP*.204+Z*.221,rest+UP*.285,rest+UP*.484+Z*.058],.021,SILVER,METAL,9)

func _panel():
	for x in [-1.69,-6.162]:
		var wide=x> -3.
		var size=Vector2(1.714 if wide else .788,2.186)
		var at=Vector3(x,1.296,1.677)
		frame(at,X,UP,size,.141,.067,FRAME,METAL,4)
		frame(at-Z*.072,X,UP,size-Vector2(.071,.071),.012,.041,PANEL,GLOW,4)
		frame(at+UP*.841-Z*.081,X,UP,Vector2(size.x-.11,.362),.015,.038,JADE,PAINT)
		for i in range(-1,2):
			var p=at+UP*i*.725-X*(size.x*.5-.038)
			rod(p-UP*.034,p+UP*.034,.022,SILVER,METAL,8)
		if wide:
			var c=at-X*.626+UP*.493-Z*.093
			strut(c,c-UP*1.219,.012,JADE,PAINT,6)
			for i in 12:
				var q=c-UP*(i*.111)
				ring(q,-Z,.022,.008,JADE,PAINT,11,5)
				rod(q+Z*.014,q-Z*.007,.017,PALE,PAINT,10)
			strut(at-Z*.093+UP*.541,at-Z*.093-UP*.865,.0051,"6e9994",PAINT,5)
		else:
			var panel=at-Z*.091-UP*.193
			for j in 4:
				var row=[]
				for i in 19:
					row.append(panel+X*(i/18.-.5)*.651+UP*(.101*sin(i*.71+j)-.353+.109*j))
				cord(row,.014,JADE if j<2 else "78aa91",PAINT,6)
			rod(panel-Z*.012+UP*.077,panel+UP*.077,.136,YELLOW,PAINT,23)
