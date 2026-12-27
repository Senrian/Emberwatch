extends "res://tools/east29_traffic_forms.gd"
# Everyday electric step-through scooter with a strapped insulated carrier.
const FRONT=-.6535
const REAR=.6535
const CREAM="f6f0db"
const GOLD="ebac26"
const SLATE="303940"

func build():
	_body(false)
	_box(false)
	piece("body")
	push(Z*-FRONT)
	_steer(false)
	pop()
	piece("bars")
	fork_wheel(.242,.119,true)
	piece("wheel")
	_body(true)
	_box(true)
	_steer(true)
	for z in [FRONT,REAR]:
		push(Vector3(.0,.242,z))
		fork_wheel(.242,.119,true,true)
		pop()
	piece("far")
	_body(false)
	_rack(false)
	piece("light_body")
	_body(true)
	_rack(true)
	_steer(true)
	for z in [FRONT,REAR]:
		push(Vector3(.0,.242,z))
		fork_wheel(.242,.119,true,true)
		pop()
	piece("light_far")
	for low in [true,false]:
		var suffix="_low" if low else ""
		_bag(low)
		piece("grocery"+suffix)
		_blooms(low)
		piece("florist"+suffix)
	return data

func _body(low):
	var motor=Vector3(.0,.242,REAR)
	fork_arch(motor,.284,.096,DARK,GREY,low)
	frame(Vector3(.0,.211,-.113),X,Z,Vector2(.419,.67),.127,.141,SLATE,GREY,4)
	plate(Vector3(.0,.281,-.156),Vector3(.421,.021,.471),.083,SEAL,TYRE,3)
	var pan=[]
	for entry in [[-.074,.294,.033,.025],[.056,.441,.161,.108],[.208,.487,.214,.162],[.407,.534,.24,.181],[.608,.611,.213,.093],[.783,.623,.169,.071],[.902,.623,.046,.029]]:
		var row=[]
		for j in (9 if low else 19):
			var a=TAU*j/(9. if low else 19.)
			row.append(Vector3(cos(a)*entry[2],entry[1]+sin(a)*entry[3],entry[0]))
		pan.append(row)
	skin(pan,CREAM,PAINT)
	var seat=Vector3(.0,.711,.389)
	plate(seat,Vector3(.397,.094,.663),.181,SLATE,LEATHER,5)
	frame(Vector3(.0,.62,.861),X,UP,Vector2(.291,.083),.066,.036,CRIMSON,STOP,4)
	for s in [-1.,1.]:
		var c=motor+X*s*.104
		strut(c,c-Z*.541+UP*.052,.033,ATRIM,METAL,8)
		strut(c,seat+X*.136*s-UP*.044,.026,STEEL,METAL)
		if low:continue
		var top=seat+X*.135*s-UP*.091
		var bottom=c+UP*.065
		var axis=(top-bottom).normalized()
		for j in 9:ring(bottom.lerp(top,j/9.),axis,.028,.0047,CRIMSON,PAINT,9,4)
		rod(c-X*.024*s,c+X*.041*s,.071,STEEL,METAL,11)
		bolt(c+X*.039*s,X*s,.015,DARK)
		var brace=[Vector3(s*.121,.334,.014),Vector3(s*.148,.447,.121),Vector3(s*.161,.592,.318),Vector3(s*.166,.689,.741)]
		cord(brace,.0215,STEEL,METAL,6)
	if low:return
	bezel(seat+UP*.033,X*.186,Z*.318,.151,"7c8582",LEATHER,.003)
	for j in range(-4,5):
		var p=Vector3(.039*j,.293,-.136)
		strut(p-Z*.194,p+Z*.156,.0041,ATRIM,TYRE,5)
	var plate0=Vector3(.0,.498,.839)
	frame(plate0,X,UP,Vector2(.228,.085),.024,.012,"61a46c",PAINT,2)
	for j in 5:
		var p=plate0+X*((j-2)*.029)+Z*.017
		strut(p-UP*.023,p+UP*.023,.005,PALE,PAINT,4)

func _steer(low):
	var front=Vector3(.0,.242,FRONT)
	var head=Vector3(.0,1.048,-.502)
	fork_arch(front,.277,.094,CREAM,PAINT,low)
	for s in [-1.,1.]:
		var p=front+X*.092*s
		var t=head+X*.074*s-UP*.148
		strut(p,t,.019,CHROME,METAL)
		rod(p-UP*.017,p.lerp(t,.424),.032,ATRIM,METAL,9)
	var apron=[]
	for entry in [[.251,-.322,.143,.079],[.31,-.377,.217,.105],[.418,-.461,.226,.099],[.576,-.502,.21,.091],[.741,-.563,.176,.119],[.844,-.579,.151,.09],[.917,-.536,.084,.044]]:
		var row=[]
		var n=12 if low else 24
		for j in n:
			var a=TAU*j/n
			row.append(Vector3(cos(a)*entry[2],entry[0],entry[1]-sin(a)*entry[3]))
		apron.append(row)
	skin(apron,CREAM,PAINT)
	rod(head-UP*.221,head,.052,SLATE,METAL,11)
	ball(head,Vector3(.154,.098,.107),CREAM,PAINT,13)
	lathe(head,FWD,[[.06,.084],[.108,.088],[.122,.073],[.123,.0]],CHROME,METAL,17)
	lathe(head,FWD,[[.116,.066],[.127,.067],[.141,.041],[.144,.0]],COOL,DRL,17)
	fork_controls(head+UP*.027,.346,low)
	if low:return
	frame(head+UP*.088+Z*.036,X,UP+FWD,Vector2(.173,.084),.019,.031,SLATE,GREY)
	frame(head+UP*.097+Z*.044,X,UP+FWD,Vector2(.143,.064),.009,.023,"31535b",DISPLAY)
	for s in [-1.,1.]:
		layer=s
		ball(Vector3(.157*s,.789,-.623),Vector3(.024,.049,.033),AMBER,FLASH,9)
		layer=.0
		var trim=[]
		for row in apron:trim.append(row[0 if s>0. else 12])
		cord(trim,.009,SLATE,TYRE,6)

func _box(low):
	var c=Vector3(.0,.987,.766)
	plate(c,Vector3(.576,.447,.467),.068,GOLD,CANVAS,4)
	plate(c+UP*.209,Vector3(.591,.049,.481),.073,"f3bc3e",CANVAS,4)
	plate(c-UP*.234,Vector3(.595,.029,.479),.042,SLATE,GREY)
	if low:return
	for y in [-.186,.158,.208]:
		bezel(c+UP*y,X*.288,Z*.235,.063,SEAL,LEATHER,.008,4)
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			var seam=c+X*s*.273+Z*d*.212
			strut(seam-UP*.189,seam+UP*.161,.0072,SEAL,LEATHER)
		var strap=c+X*.166*s
		plate(strap+UP*.241,Vector3(.037,.01,.477),.009,DARK,CANVAS,2)
		frame(strap+Z*.237,X,UP,Vector2(.037,.448),.012,.007,DARK,CANVAS)
		frame(strap+Z*.244+UP*.083,X,UP,Vector2(.057,.067),.019,.014,ATRIM,GREY)
		var patch=c+X*.289*s
		frame(patch,Z,UP,Vector2(.319,.108),.009,.024,"fff1b7",REFLECTOR)
		for i in 3:
			var speed=patch+X*.009*s-Z*.08+UP*(i-1)*.022
			strut(speed,speed+Z*(.08+.028*i),.0067,SLATE,GREY,4)
		ring(patch+X*.009*s+Z*.083,X,.033,.0084,SLATE,GREY,10,4)
		strut(c+X*.142*s-UP*.23,c+X*.129*s-UP*.348+Z*.048,.019,STEEL,METAL)

# Grocery and flower deliveries share a low stainless luggage carrier. The
# liner turns over at the rim. A single mesh holds the load and all ties.
const BASKET=Vector3(.0,.793,.754)
const CANE="ad7941"
const IVORY="f2dec1"

func _rack(low):
	for s in [-1.,1.]:
		strut(BASKET+X*s*.143-Z*.083,Vector3(.121*s,.419,.619),.012,STEEL,METAL,6)
		strut(BASKET+X*s*.143+Z*.196,Vector3(.131*s,.527,.674),.012,STEEL,METAL,6)
	plate(BASKET-UP*.019,Vector3(.383,.02,.467),.046,ATRIM,METAL,2)
	var rows=[]
	for t in [.0,.26]:
		rows.append(outline(BASKET+UP*t,X*(.17+.214*t),Z*(.178+.144*t),.079,3))
	skin(rows,"846245",CANVAS,true)
	cord(rows[1],.013,IVORY,CANVAS,6,true)
	if low:return
	for h in 11:
		var t=h*.023
		var rim=outline(BASKET+UP*t,X*(.172+.214*t),Z*(.181+.144*t),.079,3)
		cord(rim,.0067,CANE if h%3 else "d7b57e",ROPE,4,true)
	for j in rows[0].size():
		strut(BASKET+(rows[0][j]-BASKET)*1.044,BASKET+(rows[1][j]-BASKET)*1.036,.0083,"916139",ROPE,5)
	for s in [-1.,1.]:
		var p=BASKET+Z*.212*s
		cord([p-X*.08+UP*.21,p-X*.072+UP*.308,p-X*.049+UP*.342,p+X*.049+UP*.342,p+X*.072+UP*.308,p+X*.08+UP*.21],.009,"744a31",ROPE,5)

func _leaf(c,u,v,tone):
	var sections=[]
	for j in 6:
		var t=.2*j
		var p=c+u*t+UP*.039*sin(t*PI)
		var width=v*(.01+pow(sin(minf(PI*t,PI-.00001)),.63))
		sections.append([p-width,p+UP*.007,p+width])
	skin(sections,tone,LEAF,false)

func _bag(low):
	var c=BASKET+Vector3(-.058,.237,.023)
	ball(c,Vector3(.153,.154,.133),"87a664",LEAF,7 if low else 13,.22)
	if not low:
		for j in 15:
			var d=Vector3(cos(j*2.4),.0,sin(j*2.4))
			_leaf(c+d*.079-UP*.052,UP*(.264-.008*j)+d*.074,d.cross(UP)*.075,"b4c15e" if j%3 else "89a445")
	for k in 3:
		var p=BASKET+Vector3(.112,.25,(k-1)*.107)
		ball(p,Vector3(.061,.06,.057),"cc4631",FLESH,7 if low else 11,.071)
		if not low:ball(p+UP*.058,Vector3(.021,.005,.019),"396637",LEAF,7,.332)
	for i in 7:
		var d=Vector3(.071+.049*sin(i*3.467),.32+.119*cos(i*1.712),-.146-.051*sin(i*3.718))
		var p=BASKET+Vector3(.053+.028*sin(i*7.542),.207,-.119+.031*cos(i*2.44))
		strut(p,p+d*.572,.009,"c1d297",LEAF,5)
		if low:continue
		for s in [-1.,1.]:
			cord([p+d*.563,p+d*.674+X*.017*s,p+d*.863+X*.027*s,p+d+FWD*.032+X*.059*s],.009,"43703b",LEAF,5,false,.0018)
	if low:return
	var flask=BASKET+Vector3(-.083,.182,-.119)
	lathe(flask,UP,[[-.128,.038],[.148,.038],[.171,.034],[.189,.026],[.19,.0]],"6196a8",PAINT,12)
	lathe(flask,UP,[[.168,.033],[.171,.037],[.208,.037],[.217,.031],[.217,.0]],IVORY,PAINT,12)

func _blooms(low):
	var c=BASKET+UP*.221
	var paper=[]
	for j in 5:
		var row=[]
		var t=j*.25
		for i in 17:
			var a=TAU*i/17.
			var r=.08+.161*t+.018*sin(a*8.+2.)
			var p=c+Vector3(cos(a)*r,.253*t+.054*sin(a*3.+.6)*t,sin(a)*r)
			row.append(p)
		paper.append(row)
	skin(paper,"e9ceac",CANVAS)
	if not low:
		cord(paper.back(),.004,IVORY,CANVAS,4,true)
		ring(c+UP*.079,UP,.146,.011,"98414e",CANVAS,21,4)
		var p=c+UP*.081+Z*.142
		for s in [-1.,1.]:
			cord([p,p+X*.074*s+UP*.044,p+X*.084*s+UP*.011,p],.009,"87344d",CANVAS,5)
			cord([p,p+X*.03*s+Z*.015-UP*.034,p+X*.064*s+Z*.018-UP*.123],.009,"87344d",CANVAS,5)
	for k in 17:
		var r=sqrt(float(k))*.061
		var radial=Vector3(cos(2.3999*k),.0,sin(2.3999*k))
		var hub=c+radial*r+UP*(.442-r*.451+.027*sin(k*8.21))
		var axis=(hub-c).normalized()
		var side=axis.cross(radial)
		var rgb=["be375c","ed9874","fff5df","ffc343"][k%4]
		if low:
			ball(hub,Vector3(.069,.058,.06),rgb,FLESH,5)
			continue
		strut(c,hub,.004,"517142",LEAF,5)
		_leaf(c+axis*.118,radial*.216+axis*.14,side*.073,"52734a")
		ball(hub+axis*.017,Vector3(.023,.024,.022),"d49423",FLESH,7)
		for i in 8:
			var d=side.rotated(axis,i*PI*.25)
			var edge=d.cross(axis)
			var strip=[]
			for j in 4:
				var t=j/3.
				var p=hub+d*(.008+.06*t)+axis*(.029*t*t)
				var v=edge*(.009+.011*sin(PI*t))
				strip.append([p-v,p+axis*.008,p+v])
			skin(strip,rgb,FLESH,false)
