extends "res://tools/craft29_work.gd"

func build():
	match id:
		4,26,52:_dry()
		7:_rig()
		17:_seine()
		42:_caulk()
		48:_sail()
		49:_pearls()
		55:_windlass()
		57:_salt()
		102:_buoys()

func _dry():
	# Trestle and alternating rows of fillets share the larger court mesh.
	# The bamboo bar clips onto both side rails and slides on the frame.
	var bar=Vector3(-.285,.071,0)
	for s in [-1.,1.]:
		var c=Z*.241*s+UP*.041
		wire(c-X*.366,c+X*.358,.0041,BRASS,METAL)
		for side in [-1.,1.]:
			var pin=c+X*.365*side
			bolt(pin,UP,.009,.008)
	if id==52:
		pan(Vector3(.281,0,.263),.061,.031,CERAMIC,TEAL,18)
		floor_pile(Vector3(.281,.017,.263),22,.046,.023,IVORY,ROCK,.009)
	elif id==4:
		var p=Vector3(-.263,.056,-.218)
		knot(p,X,BONE,.0038,.011)
		cord([p,p-UP*.023-X*.152,p+Vector3(-.184,-.037,.042),p+Vector3(-.196,-.042,.177)],.0043,HEMP)
		twine(Vector3(-.453,.011,.019),.05,3,.006,HEMP)
	else:
		var strip=Vector3(-.433,.012,-.113)
		rope_end(strip,-Z*.113)
		twine(strip,.044,4,.0058,"ad844b")
	motion("pass",bar,.568)
	rod(bar-Z*.293,bar+Z*.286,.0123,MAPLE,WOOD,10)
	for s in [-1.,1.]:
		var clip=bar+Z*.242*s
		plate(clip-UP*.016,Vector3(.051,.024,.057),.006,FE,METAL)
		rod(clip-Z*.016,clip+Z*.016,.019,BRASS,METAL,10)
		bolt(clip+UP*.013,UP,.008)
	lathe(bar+Z*.232,Z,[[.021,.013],[.034,.023],[.089,.018],[.099,.027],[.103,0.]],HIDE,WOOD,11)
	if id==52:
		for i in 15:wire(bar+Z*(i-7)*.026,bar+Z*(i-7)*.026-UP*.028,.0034,HEMP,CANVAS)
	result()
	if id==4:
		var pts=[]
		for i in 24:
			var v=i/23.
			pts.append(Vector3(.676*(v-.5),.048+.007*sin(6.*TAU*v),-.139+.013*cos(6.*TAU*v)))
		for segment in 4:
			reveal((segment+.816)/4.)
			var lo=floori(segment*23./4.)
			var hi=floori((segment+1)*23./4.)
			cord(pts.slice(lo,hi+1),.0044,HEMP)
		reveal(1.)
		knot(pts.front(),X,CLOTH,.0046,.012)
		knot(pts[-1],X,HEMP,.0046,.012)
	elif id==52:
		for j in 6:
			reveal((j+.891)/6.)
			for i in 18:
				var c=Vector3((j-2.5)*.133+rng.randf_range(-.027,.027),.045+.004*sin(i*2.391),rng.randf_range(-.083,.094))
				bead(c,.0037+rng.randf_range(0,.003),IVORY,ROCK,5)
	else:
		for i in 6:
			reveal((i+.913)/6.)
			var c=Vector3((i-2.5)*.133,.044,.193*float(1-2*(i%2)))
			rod(c,c+UP*.004,.018,MAPLE,WOOD,9)
			wire(c-X*.031+UP*.003,c+X*.031+UP*.004,.002,BONE)
		ticket(Vector3(.351,.045,-.205),.22)

func _rig():
	var c=Vector3(.177,.024,-.021)
	board()
	cleat(c)
	var pin=Vector3(-.19,.024,-.08)
	lathe(pin,UP,[[0.,.058],[.018,.059],[.023,.022],[.173,.022],[.194,.038],[.216,.029],[.231,.0]],PINE,WOOD,13)
	twine(pin+UP*.021,.033,6,.0071,SCARLET)
	ring(pin+UP*.186,UP,.034,.0063,BRASS,METAL)
	var turn=Vector3(-.136,.059,.132)
	var head=Vector3(.049,.037,.111)
	cord([pin+UP*.054+X*.034,pin+UP*.046+X*.061+Z*.069,turn,head],.0063,SCARLET)
	plate(turn-UP*.017,Vector3(.196,.026,.049),.008,FE,METAL)
	for s in [-1.,1.]:bolt(turn+X*.086*s,UP,.009)
	motion("weave",turn,.079)
	var p=turn+UP*.019
	ring(p,Z,.024,.0056,BRASS,METAL,11,4)
	plate(p-UP*.019,Vector3(.049,.03,.044),.007,BRASS,METAL)
	rod(p-UP*.006+Z*.019,p+UP*.031+Z*.071,.009,OAK,WOOD,9)
	bead(p+UP*.03+Z*.069,.017,PINE,WOOD,9)
	result()
	var pts=[head]
	for j in 42:
		var angle=TAU*j/21.
		pts.append(c+Vector3(.059*cos(angle),.025+.00045*j,.027*sin(2.*angle)))
	for j in 6:
		reveal((j+.769)/6.)
		cord(pts.slice(7*j,7*j+8),.007,SCARLET)
	reveal(.98)
	knot(pts[-1],X,HEMP,.0032,.016)

func _seine():
	var start=Vector3(-.297,.051,-.199)
	for s in [-1.,1.]:
		var side=X*.306*s
		rod(side+UP*.024-Z*.234,side+UP*.024+Z*.234,.024,PINE,WOOD)
		rod(Z*.206*s+UP*.024-X*.337,Z*.206*s+UP*.024+X*.337,.019,MAPLE,WOOD)
		for e in [-1.,1.]:knot(side+Z*.209*e+UP*.024,X,HEMP,.0038,.026)
	for i in 13:
		var x=lerpf(-.293,.288,i/12.)
		var pts=[]
		for j in 9:
			var z=lerpf(-.206,.206,j/8.)
			var dx=.017*float((j+i)%2)
			var c=Vector3(dx+x,.04-.022*sin(PI*j/8.),z)
			pts.append(c)
			if i<12 and not (j==4 and i in [4,5,6,7]):
				wire(c,c+X*(.0485+(.017 if is_zero_approx(dx) else -.017)),.0019,"678574",NET,4)
			if j in [0,8]:bead(c,.0145,BRASS if i%3 else SCARLET,CANVAS,7)
		cord(pts,.0023,"70957d",NET,5)
	var p=Vector3(-.154,.053,0)
	motion("weave",p,.308)
	_shuttle(p,MAPLE,"397564")
	result()
	cord([Vector3(-.099,.023,.0),Vector3(-.036,.017,-.017),Vector3(.067,.02,.016),Vector3(.102,.02,0)],.0034,"b9c7a6",NET)
	for j in 5:
		reveal((j+.778)/6.)
		knot(Vector3((2-j)*.048,.018,0),X,BONE,.0018,.006)

func _shuttle(c,shade,thread):
	var points=[]
	for j in 18:
		var a=TAU*j/18.
		points.append(c+Vector3(.116*cos(a),0,.024*sin(a)))
	cord(points,.007,shade,WOOD,7,true)
	rod(c-X*.088,c+X*.088,.0098,shade,WOOD,9)
	twine(c-X*.049,.013,12,.0043,thread,ROPE,X)

func _caulk():
	# The bent plank seam is filled first. The iron slides in a slotted
	# guide so that the unfinished section is always visible to the player.
	var seam=[]
	for s in [-1.,1.]:
		var top=[]
		for j in 5:
			var v=j/4.
			var row=[]
			for i in 21:
				var u=i/20.
				var h=.056+.029*pow(2.*u-1.,2.)+.013*v
				var p=Vector3(.681*(u-.5),h,(.009+v*.144)*s+.012*sin(4.*u))
				row.append(p)
				if j==0 and s<0.:seam.append(p+Z*.009)
			top.append(row)
		skin(top,MAPLE if s<0 else PINE,WOOD,false,false,s>0.)
		for j in [0,-1]:
			var bottom=[]
			for p in top[j]:bottom.append(Vector3(p.x,.0001,p.z))
			skin([top[j],bottom],OAK,WOOD,false,false,(j==0)==(s<0))
		for i in [2,18]:
			bolt(top[3][i],UP,.008)
			rod(top[2][i],top[2][i]+UP*.039,.012,BRASS,METAL,7)
		wire(top[2][2]+UP*.039,top[2][18]+UP*.039,.0047,BRASS,METAL)
	var c=Vector3(-.262,.092,.001)
	twine(Vector3(.261,.014,.196),.056,4,.0074,HEMP)
	cord([seam[0],seam[1],seam[2],seam[3]],.009,HEMP)
	motion("pass",c,.519)
	plate(c+UP*.023,Vector3(.059,.017,.183),.009,FE,METAL)
	lathe(c,UP,[[-.023,.011],[.028,.014],[.036,.019],[.042,.019],[.096,.012],[.152,.016],[.168,.006],[.171,.0]],OAK,WOOD,12)
	ring(c+UP*.036,UP,.018,.0058,BRASS,METAL,10,5)
	ring(c+UP*.151,UP,.015,.0034,HEMP,ROPE,10,5)
	result()
	for j in 5:
		reveal((j+.826)/5.)
		cord(seam.slice(j*4,j*4+5),.0098,HEMP)
	reveal(1.)
	for j in range(1,20,3):wire(seam[j]-X*.003-Z*.009,seam[j]+X*.003+Z*.009,.0031,BONE)

func _windlass():
	board()
	var hub=UP*.135
	for s in [-1.,1.]:
		var c=X*.158*s+UP*.083
		plate(c,Vector3(.035,.122,.115),.011,PINE,WOOD)
		rod(c+UP*.052-X*.021,c+UP*.052+X*.021,.044,FE,METAL)
		for edge in [-1.,1.]:
			bolt(c+X*.021*s+Z*.036*edge,X*s,.009)
	var ring0=Vector3(.013,.071,.181)
	ring(ring0,Z,.03,.007,BRASS,METAL,12,5)
	plate(ring0-UP*.039,Vector3(.117,.014,.043),.005,BRASS,METAL)
	cord([ring0+Z*.073,ring0,ring0-Z*.084+UP*.031,hub+UP*.044+Z*.051],.0097,HEMP)
	motion("wind_x",hub,1.)
	rod(hub-X*.181,hub+X*.188,.027,OAK,WOOD,15)
	for s in [-1.,1.]:
		var p=hub+X*.102*s
		rod(p-X*.009,p+X*.009,.092,PINE,WOOD,21)
		ring(p,X,.093,.0066,FE,METAL,20,5)
	twine(hub-X*.092,.043,10,.0109,HEMP,ROPE,X)
	twine(hub-X*.091,.066,10,.0102,BONE,ROPE,X)
	turn_handle(hub+X*.193,X)
	result()
	reveal(.49)
	twine(Vector3(-.227,.036,.111),.064,6,.0082,HEMP)
	reveal(1.)
	knot(Vector3(-.169,.08,.132),UP,CLOTH,.0036,.025)

func _salt():
	var h=Vector3(-.212,.063,0)
	board()
	for s in [-1.,1.]:
		plate(Vector3(.286*s,.038,.0),Vector3(.021,.031,.401),.006,OAK,WOOD)
		plate(Vector3(0,.038,.191*s),Vector3(.566,.031,.018),.006,MAPLE,WOOD)
	var salt=[]
	for j in 15:
		var row=[]
		for i in 23:
			var h0=.037+.014*absf(sin(i*1.97))+.007*cos(j*.788+sin(i*2.372))
			row.append(Vector3((i-11)*.025,h0,(j-7)*.026))
		salt.append(row)
	skin(salt,"edead9",SNOW,false,false,true)
	for i in 81:
		var p=salt[rng.randi_range(1,13)][rng.randi_range(1,21)]
		ball(p,Vector3(.012,.009,.011),"e8e7d7",ROCK,5,.184)
	motion("pass",h,.437)
	plate(h,Vector3(.026,.046,.286),.006,MAPLE,WOOD)
	rod(h,h+Vector3(-.072,.097,.146),.011,OAK,WOOD,9,.016)
	knot(h+Vector3(-.01,.013,.021),Vector3(-.072,.097,.146),HEMP,.0029,.013)
	result()
	reveal(.72)
	burlap(Vector3(.312,0,.152),.061,.127,CLOTH)
	reveal(1.)
	ticket(Vector3(.111,.065,.114),-.132)

func _buoys():
	var c=Vector3(-.133,.086,0)
	for s in [-1.,1.]:
		var p=c*Vector3(s,1.,1.)
		var tint="39846e" if s<0 else SCARLET
		ball(p,Vector3(.089,.085,.119),tint,CANVAS,16,.018)
		ring(p,UP,.091,.009,IVORY,NET,17,6,1.296)
		for edge in [-1.,1.]:
			var end=p+Z*.119*edge
			rod(end-Z*.018,end+Z*.018,.022,OAK,WOOD,10)
			ring(end+Z*edge*.033,X,.024,.005,BRASS,METAL,10,4)
		for j in 3:
			var a=PI*j/3.
			ring(p,Vector3(cos(a),sin(a),0),.117,.0033,HEMP,ROPE,21,4,.774)
	var p=Vector3(-.124,.041,.181)
	motion("weave",p,.248)
	_shuttle(p,OAK,HEMP)
	result()
	var center=Vector3(0,.043,-.165)
	reveal(.5)
	cord([Vector3(.133,.086,-.156),center,Vector3(-.133,.086,-.156)],.0098,HEMP)
	reveal(1.)
	knot(center,X,SCARLET,.0039,.014)

func _sail():
	# A cloth panel pinned across the battens of a miniature sail winch.
	var hub=Vector3(-.046,.114,-.054)
	for s in [-1.,1.]:
		var p=hub+X*.193*s
		plate(p-UP*.057,Vector3(.032,.114,.093),.007,OAK,WOOD)
		rod(p-X*.023,p+X*.023,.044,FE,METAL)
		knot(p-UP*.062,UP,HEMP,.0032,.039)
	var sail=[]
	for j in 12:
		var v=j/11.
		var row=[]
		for i in 21:
			var u=i/20.
			var x=.312*(u-.5)
			var y=.054*pow(1.-v,2.)+.006+.004*cos(27.*u+v)
			row.append(Vector3(hub.x+x,y,hub.z+.031+.249*v))
		sail.append(row)
	skin(sail,CLOTH,CANVAS,false,false,true)
	for j in [2,9,10]:cord(sail[j],.0041,SCARLET,THREAD,5)
	for s in [0,-1]:ring(sail[-1][s]+UP*.004,UP,.014,.004,BRASS,METAL,10,5)
	motion("wind_x",hub,1.)
	rod(hub-X*.269,hub+X*.229,.024,PINE,WOOD)
	lathe(hub-X*.164,X,[[0.,.024],[0.,.076],[.021,.078],[.064,.067],[.142,.071],[.272,.067],[.304,.073],[.331,.069],[.331,.024]],IVORY,BURLAP,18,.046)
	for s in [-1.,1.]:
		ring(hub+X*.119*s,X,.074,.006,SCARLET,THREAD,18,5)
	turn_handle(hub+X*.232,X)
	result()
	reveal(.476)
	twine(Vector3(.222,.013,.151),.058,6,.009,HEMP)
	reveal(1.)
	ticket(Vector3(.181,.005,-.181),.123)

func _oyster(c,r):
	push(c,Vector3(.0,r*13.,0))
	var outside=[]
	var lining=[]
	for j in 11:
		var v=j/10.
		var d=r*sqrt(maxf(.001,1.-pow(2.*v-1.,2.)))*(.691+.37*v)
		var row=[]
		var inner=[]
		for i in 17:
			var u=i/8.-1.
			var x=d*u
			var wave=(.017*cos(u*31.773)+.029*sin(u*17.3))*d
			var y=-.46*d*(1.-u*u)+wave
			row.append(Vector3(x,y,(v-.5)*r*2.778))
			inner.append(Vector3(.91*x,y+.096*r,(v-.5)*r*2.69))
		outside.append(row)
		lining.append(inner)
	skin(outside,"6a746b",ROCK,false,false,true)
	skin(lining,"e2dbd3",PRISM,false,false,true)
	for i in [0,-1]:
		var p=[]
		for r0 in outside:p.append(r0[i])
		cord(p,.0029,"e3cfac",CERAMIC,4)
	pop()

func _pearls():
	pan(Vector3(-.061,0,-.012),.206,.054,WICKER,HEMP)
	var c=Vector3(-.065,.034,.006)
	var pick=[4,5,0,1]
	var sources=[]
	for i in 6:
		var a=i*TAU/6.
		var shell=c+Vector3(cos(a)*.129,0,sin(a)*.117)
		_oyster(shell,.052)
		if i in pick:
			layer=float(pick.find(i))
			bead(shell-UP*.006,.011,"f2dfbe",47,13)
			layer=0.
	fabric(Vector3(.241,.016,.028),Vector3(.167,.02,.286),TEAL,CANVAS)
	for j in pick:
		var a=j*TAU/6.
		sources.append(c+Vector3(cos(a)*.129,.004,sin(a)*.117))
	var p=sources[0]
	motion("pearl",p)
	asset.sources=sources
	for s in [-1.,1.]:
		var h=p+Z*.099+UP*.032
		cord([h,p+Vector3(.015*s,.018,.052),p+X*.009*s-UP*.007],.0037,BRASS,METAL,7)
	bead(p+Z*.099+UP*.032,.009,BRASS)
	bead(p-UP*.008,.011,"e8decf",46,13)
	result()
	var thread=[]
	for j in 20:
		var t=TAU*j/20.
		var at=Vector3(.243+.052*cos(t),.039+.005*sin(t),.028+.092*sin(t))
		reveal((floorf(j/5.)+.537)/4.)
		bead(at,.0094,"fff1d2" if j%3 else "d4b8ce",PRISM,10)
		thread.append(at)
	reveal(.46)
	cord(thread,.0016,BONE,ROPE,4,true)
	reveal(1.)
	knot(thread[0],Z,BONE,.0011,.007)
