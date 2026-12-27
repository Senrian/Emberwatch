extends "res://tools/craft29_work.gd"

# Storage stays below the joinery or to the sides of the working triangle.
# The 1.75 m ramp approaches from +Z, past the leading leg centres x=±.81.
func store_front(trade):
	match trade:
		"蜂场":
			_skep(Vector3(1.319,.0,.476))
			if id==41:_honeycomb_frame(Vector3(-.418,.016,.527))
			else:_straw_box(Vector3(-.459,.0,.484),false)
		"茶屋","面坊":
			if id in [8,19,44,51]:_tea_caddy(Vector3(1.331,.0,.53))
			else:_straw_box(Vector3(1.342,.0,.531),false)
			_cooking_wood(Vector3(-.403,.0,.511),trade=="茶屋")
		"医馆":
			_aid_stock(Vector3(1.32,.0,.462))
		"染坊":
			_cloth_rolls(Vector3(1.333,.0,.453))
		"船坞","渔家":
			if id in [7,42,48,55]:_sail_bin(Vector3(.438,0,.538))
			else:_lobster_pot(Vector3(.398,0,.518))
			if id==49:_shells()
		"铁匠","木工","石工":
			if id in [10,24,36,43,53,56]:
				_cooking_wood(Vector3(.422,.0,.499),false)
				_leather_drop(id==36 or id==53)
			elif id in [9,20,38,46,57]:
				_straw_box(Vector3(.431,0,.516),true)
			else:_iron_bin(Vector3(.372,0,.508))
		"灯火":
			_glass_case(Vector3(-.403,.0,.536))
		"观星":
			_cases(Vector3(-.393,.0,.467))
		"马具":
			_straps(Vector3(.413,.0,.526))

func _cupboard(c,size,tint=PINE):
	var w=size.x
	var h=size.y
	var d=size.z
	plate(c+UP*.019,Vector3(w,.038,d),.009,OAK,WOOD,1)
	for s in [-1.,1.]:
		var p=c+X*(w*.5-.014)*s
		plate(p+UP*h*.5,Vector3(.028,h,d),.008,tint,WOOD,1)
		for j in 3:
			var y=.037+(j+.5)*(h-.042)/3.
			var q=c+UP*y+Z*(d*.5-.011)*s
			plate(q,Vector3(w-.041,(h-.041)/3.-.011,.023),.004,"aa7b4f" if j%2 else tint,WOOD,1)
		for e in [-1.,1.]:
			var stud=p+Z*(d*.5-.013)*e
			plate(stud+UP*h*.5,Vector3(.041,h+.015,.046),.004,OAK,WOOD,1)
			for t in [.047,h-.044]:
				bead(stud+UP*t+Z*.022*e,.0074,BRASS,METAL,6)

func _skep(c):
	var platform=c+UP*.126
	for j in 3:
		var a=TAU*j/3.
		var p=c+(X*cos(a)+Z*sin(a))*.166
		rod(p,p+UP*.132,.029,PINE,WOOD,8)
	rod(platform-UP*.023,platform,.239,OAK,WOOD,17)
	var bands=[[.0,.211],[.018,.223],[.037,.221]]
	for i in 17:
		var v=i/16.
		var width=.212*sqrt(maxf(.0,1.-pow(v,3.122)))+.008
		bands.append([.045+.448*v,width])
	lathe(platform,UP,bands,HEMP,WICKER,21,.036)
	for j in 16:
		var p=platform+UP*bands[j+2][0]
		ring(p,UP,bands[j+2][1],.0133,MAPLE if j%3 else "a87c43",WICKER,16,4)
	var door=platform+Z*.223+UP*.104
	plate(door,Vector3(.107,.047,.009),.007,"291f19",WOOD)
	plate(door-UP*.023,Vector3(.162,.011,.086),.004,PINE,WOOD,2)
	arc(platform+UP*.471,X*.048,UP*.071,-.156,PI+.177,.0111,"9f7648",ROPE,12)
	for j in 6:
		var p=platform+Vector3(.094*cos(j*2.39),.467,.083*sin(j*2.39))
		petal(p,.036,"ead08b" if j%2==0 else "ebe2b7")

func _honeycomb_frame(c):
	_cupboard(c,Vector3(.473,.218,.346),"86532f")
	for j in 4:
		push(c+Vector3(.019*cos(j*2.29),.226,(j-1.5)*.079),Vector3(-.111-j*.021,0.,.033*sin(j)))
		var w=.33-.026*cos(j*3.1)
		var h=.176+.024*sin(j*2.83)
		skin([[Vector3(-w*.5,-h*.5,0),Vector3(w*.5,-h*.5,0)],[Vector3(-w*.5,h*.5,0),Vector3(w*.5,h*.5,0)]],"c08439",COMB,false)
		for s in [-1.,1.]:
			plate(UP*.5*h*s,Vector3(w+.048,.026,.046),.006,MAPLE,WOOD,1)
			plate(X*.5*w*s,Vector3(.022,h,.037),.005,PINE,WOOD,1)
		pop()

func _straw_box(c,rocks):
	_cupboard(c,Vector3(.477,.242,.381),"986945")
	if rocks:
		for j in 17:
			var tint="86bbd4" if id==20 else ("978572" if j%3 else "655f53")
			var p=c+Vector3(.143*cos(j*2.41),.216+.053*float(j%3),.093*sin(j*2.373))
			ball(p,Vector3(.071,.056,.078),tint,ICE if id==20 else ROCK,7,.341)
	else:
		for j in 4:
			var p=c+Vector3(.098*(j-1.5),.057,.06*sin(j*3.71))
			burlap(p,.064,.293+.084*sin(j*2.41),BONE if j%2 else HEMP)

func _tea_caddy(c):
	var p=c+UP*.026
	lathe(p,UP,[[-.026,.0],[-.026,.143],[.0,.161],[.041,.163],[.153,.208],[.247,.211],[.349,.186],[.394,.151],[.428,.142],[.44,.154],[.449,.146],[.447,.125],[.398,.121],[.354,.129],[.322,.0]],"557363" if id!=44 else "517675",ENAMEL,22,.02)
	for h in [.026,.411,.439]:
		ring(p+UP*h,UP,.155,.0074,BONE,ENAMEL,20,4)
	for side in [-1.,1.]:
		var neck=p+X*.178*side+UP*.343
		arc(neck,X*.069*side,UP*.089,-1.413,1.823,.0143,"765032",CERAMIC,11)
	for j in 6:
		var start=p+Vector3(.064*cos(j*2.39),.369,.063*sin(j*2.39))
		var stem=Vector3(.143*sin(j*2.13),.327+.149*cos(j*2.432),.104*cos(j*2.495))
		sprig(start,stem,HUE[j],4,.068)
		if j%2==1:petal(start+stem,.048,"f4e9ce" if id!=8 else "f4b465")

func _cooking_wood(c,small):
	var d=.339 if small else .434
	var w=.404 if small else .481
	plate(c+UP*.021,Vector3(w,.039,d),.008,OAK,WOOD)
	for s in [-1.,1.]:
		var p=c+X*(w*.5-.036)*s
		for t in [-1.,1.]:
			rod(p+Z*d*.389*t,p+Z*d*.389*t+UP*.371,.0165,FE,METAL,7)
		rod(p+UP*.356-Z*.43*d,p+UP*.356+Z*.43*d,.023,FE,METAL,7)
	var tones=["a97950","8b654b","b18d64","9e6c48"]
	var ratio=w/.481
	for j in 4:
		for i in 4-j%2:
			var x=(i-1.5+.517*(j%2))*.099*ratio
			var h=.079+.084*ratio*j
			var p=c+Vector3(x,h,d*.476+.026*sin(i*2.431+j*6.2))
			var r=.053*ratio
			var axis=(Vector3(.062*cos(i+j),.048*sin(j+i*2.8),-1.)).normalized()
			lathe(p,axis,[[.0,r],[d,r*.912]],"654032" if i%2 else "684732",WOOD,9,.202)
			lathe(p,axis,[[.0,.0],[.0,r*.88],[.002,r],[.005,r]],tones[(j*3+i)%4],WOOD,8,.142)
			ring(p-axis*.001,axis,r*.61,.0021,OAK,WOOD,8,4,.896)
			if i%2:wire(p,p+X*.026+UP*.021,.0019,OAK,WOOD)

func _aid_stock(c):
	_cupboard(c,Vector3(.462,.353,.357),"84654a")
	for j in 3:
		var p=c+Vector3(.119*(j-1),.316,.012*sin(j*2.12))
		fabric(p,Vector3(.117,.094,.24),trim if j==1 else "6b765f",BURLAP)
		band(p+UP*.071,Vector3(.033,.007,.22),BONE,CANVAS)
		buckle(p+UP*.079+Z*.07)
	for s in [-1.,1.]:
		var p=c+X*.094*s+UP*.383
		rod(p-Z*.073,p+Z*.147,.057,CLOTH,WICKER,13)
		ring(p+Z*.151,Z,.029,.008,BONE,ROPE,14,5)
		knot(p,Z,trim,.006,.057)

func _cloth_rolls(c):
	_cupboard(c,Vector3(.493,.224,.411),"8c6649")
	var dyes=[INK,trim,"326691",IVORY,"b8774b","375372",trim]
	for j in 7:
		var p=c+Vector3(.149*cos(j*2.39),.061,.108*sin(j*2.39))
		var axis=Vector3(.186*cos(j*2.39),1.,.147*sin(j*2.39)).normalized()
		var len=.544+.183*cos(j*3.63)
		rod(p,p+axis*(len+.049),.027,PINE,WOOD,9)
		var material=VELLUM if id==23 else (BURLAP if id==31 else TIE)
		var tint=IVORY if id==23 else dyes[j]
		layer=float(j)
		lathe(p,axis,[[.0,.054],[len-.021,.061],[len,.059],[len+.001,.026]],tint,material,14,.045)
		layer=0.
		for u in [.431,.919]:
			ring(p+axis*(len*u),axis,.062,.0074,BONE,ROPE,12,5)
		ring(p+axis*len,axis,.046,.0031,HEMP,ROPE,12,4)

func _sail_bin(c):
	_cupboard(c,Vector3(.483,.231,.364),OAK)
	for i in 3:
		var p=c+UP*(.219+.071*i)
		fabric(p,Vector3(.39,.061,.276),IVORY if i%2==0 else trim,BURLAP)
	for s in [-1.,1.]:
		var x=s*.131
		var q=c+Vector3(x,.358,.0)
		cord([q+Vector3(0,-.297,-.182),q+Vector3(0,.011,-.178),q+Vector3(0,.044,-.062),q+Vector3(0,.046,.06),q+Vector3(0,.011,.187),q+Vector3(0,-.297,.182)],.0094,HEMP)
		knot(q+Z*.181,UP,CLOTH,.0041,.012)

func _lobster_pot(c):
	var center=c+UP*.141
	var r=.133
	var d=.427
	for i in 6:
		ring(center+X*(i/5.-.5)*d,X,r,.009,PINE,WOOD,14,5,1.151)
	for i in 16:
		var a=TAU*i/16.
		var p=center+Vector3(0,r*.873*cos(a),r*1.132*sin(a))
		rod(p-X*d*.511,p+X*d*.511,.0057,MAPLE,WOOD,5,-1.,false)
		for s in [-1.,1.]:
			var q=center+X*d*.381*s+Vector3(.0,.056*cos(a),.063*sin(a))
			wire(q,p+X*d*.499*s,.0041,PINE,WOOD,4)
	for s in [-1.,1.]:ring(center+X*d*.381*s,X,.067,.007,OAK,WOOD,12,5)
	for j in 3:
		var p=center+X*(j-1)*.107+UP*.17
		ball(p,Vector3(.047,.039,.053),trim if j%2 else "b96f36",CANVAS,8)
		ring(p,UP,.048,.006,BONE,CANVAS,10,4)

func _shells():
	var first=Vector3(1.687,2.31,-.532)
	for j in 5:
		var start=first+Vector3(-.078*sin(j),-.019*j,.287*j)
		var tail=start-UP*(.762+.133*cos(j*3.53))
		wire(start,tail,.0037,CLOTH,THREAD)
		wire(start,Vector3(1.717,start.y+.037,start.z),.006,HEMP)
		for i in 9:
			var p=start.lerp(tail,(i+1)/9.)
			bead(p,.0119,"f3dbb4",PRISM,7)
			if i%2==1:
				push(p,Vector3(.111,sin(j*4.19+i)*.731,.1*cos(j*3.7)))
				var rows=[]
				for k in 5:
					var v=.12+.221*k
					var row=[]
					for m in 11:
						var a=(m*.1-.5)*1.934
						var r=v*(.067+.008*(m%2))
						row.append(Vector3(r*sin(a),-r*cos(a),.011*sin(v*PI)+.006*(m%2)))
					rows.append(row)
				skin(rows,"ecdac8" if j%2 else "dab299",CERAMIC,false,false,true)
				pop()

func _iron_bin(c):
	_cupboard(c,Vector3(.471,.217,.334),"674a37")
	for j in 5:
		var p=c+Vector3(.141*cos(j*2.46),.222,.076*sin(j*2.46))
		var normal=Vector3(.064*cos(j),1.,.084*sin(j*1.7)).normalized()
		var height=.189+.084*sin(j*2.456)
		lathe(p,normal,[[.0,.041],[height,.047],[height+.003,.045],[height+.003,.032],[.037,.032],[.023,.0]],COPPER if j%2 else LEAD,METAL,11,.024)
		ring(p+normal*(height-.026),normal,.047,.0063,BRASS,METAL,11,4)

func _glass_case(c):
	_cupboard(c,Vector3(.548,.224,.338),"875d3f")
	for j in 3:
		var p=c+Vector3((j-1)*.153,.221,.013*cos(j*2.39))
		var h=.193+.063*cos(j*2.611+id)
		if id==37:
			layer=1.
			lathe(p,UP,[[.0,.0],[.0,.066],[.044,.079],[h,.071],[h+.012,.053],[h*.911,.044],[h*.614,.0]],"86bde4",ICE,12,.104)
			layer=0.
			ball(p+UP*h,Vector3(.013,.039,.014),"ffc67a",GLOW,9,.163)
			ring(p+UP*.022,UP,.076,.0062,BRASS,METAL,12,4)
		else:
			lathe(p,UP,[[.0,.0],[.0,.069],[.011,.076],[.019,.054],[h,.054],[h+.014,.038],[h+.049,.0]],"b2683d",METAL,14)
			lathe(p,UP,[[.03,.059],[.088,.067],[h,.058]],"f1a96a" if j!=2 else "d28158",GLOW if id==15 else GLASS,12)
			for i in 4:
				var a=TAU*i/4.
				var d=Vector3(.064*cos(a),.0,.064*sin(a))
				wire(p+d+UP*.009,p+d+UP*h,.004,BRASS,METAL)
			arc(p+UP*h,X*.067,UP*.111,0.,PI,.0047,OAK,LEATHER,11,5)

func _cases(c):
	for j in 2:
		var p=c+UP*(.096+j*.198)
		push(p,Vector3(.0,.046*sin(j*2.41),.0))
		plate(O,Vector3(.501,.184,.331),.031,"744432" if j==1 else "856a49",LEATHER)
		plate(UP*.039,Vector3(.507,.018,.336),.029,OAK,LEATHER)
		for s in [-1.,1.]:
			var x=.143*s
			plate(X*x+UP*.093,Vector3(.037,.004,.317),.003,"583528",LEATHER)
			plate(X*x+Z*.166,Vector3(.037,.177,.006),.003,"603d29",LEATHER)
			plate(X*x+Z*.171+UP*.039,Vector3(.046,.036,.014),.005,BRASS,METAL)
			bolt(X*x+Z*.178+UP*.039,Z,.006)
		arc(Z*.174,X*.078,UP*.032,PI,TAU,.0074,BRASS,METAL,11,5)
		pop()

func _straps(c):
	_cupboard(c,Vector3(.503,.231,.363),"9b704f")
	for j in 4:
		var p=c+Vector3((j-1.5)*.101,.257,.02*cos(j*2.43))
		lathe(p,X,[[-.048,.036],[-.048,.121],[.048,.121],[.048,.034]],HIDE if j%2 else "603b2b",LEATHER,16,.036,true)
		ring(p,X,.123,.0064,HEMP,ROPE,14,5)
		buckle(p+UP*.121)

func _leather_drop(smith):
	var cloth=[]
	for j in 14:
		var v=j/13.
		var row=[]
		for i in 21:
			var u=i/20.
			var x=(u-.5)*.566-.061+.014*sin(4.*v)
			var y=.793-.434*v+.024*v*pow(2.*u-1.,2.)+.013*v*sin(7.*u)
			var z=.851+.043*sin(v*3.)+.019*v*cos(17.*u)
			row.append(Vector3(x,y,z))
		cloth.append(row)
	var tint="684333" if smith else "967547"
	skin(cloth,tint,LEATHER,false,false,true)
	cord(cloth[-1],.0048,HEMP,THREAD,6)
	for j in [2,11]:
		for i in range(1,19,2):wire(cloth[j][i]+Z*.001,cloth[j][i+1]+Z*.002,.0017,BONE,THREAD,5)
	for i in [1,19]:
		var q=cloth[0][i]
		rod(q-Z*.048,q+Z*.01,.0093,BRASS,METAL,7)
		bolt(q+Z*.011,Z,.013)
		var clip=cloth[3][i]
		wire(q,clip,.0093,OAK,LEATHER)
		ring(clip,Z,.025,.0047,BRASS,METAL,10,5)
	for j in 4:
		var p=cloth[7][4+j*4]
		var q=p+Z*.022
		var h=.104+.046*cos(j*2.391)
		lathe(q,UP,[[-.021,.006],[.041,.011],[.054,.014],[h,.015],[h+.011,.0]],PINE if j%2 else "63452f",WOOD,8)
		rod(q-UP*.097,q+UP*.012,.009,LEAD,METAL,7)
		arc(p+Z*.005,X*.023,Z*.033,.0,PI,.0054,tint,LEATHER,9,5)
		rod(p-X*.073+Z*.011,p+X*.073+Z*.011,.012,HIDE,LEATHER,7)
