extends "res://tools/east30_air_mesh.gd"
# Original twin-hull coastal launch. Origin is the waterline amidships.
# Longitudinal stations describe a fine entry, hard chines and a fuller
# transom. Each hull is closed independently below the bridge structure.
const P="ebece3"
const FIBRE="dedfd6"
const TINT="366578"
const AZURE="086471"
const DEEP="123c4c"
const TEAL="208c88"
const HONEYDEW="f3c060"
const OXIDE="952f26"
const SUNSET="e86436"
const STAIN="9b744d"
const IVORY="e6d6b8"
const GLASS0="558592"
const DECK=1.18
const ROOF_Y=3.76
const WATERLINE=102
const LINO=103
const STOVE=104
const NAV=105
const PENNANT=106
const KEEL=[
	[-10.026,.019,1.331,-.19],[-9.955,.067,1.314,-.411],[-9.739,.16,1.267,-.619],
	[-9.357,.278,1.217,-.839],[-8.775,.431,1.147,-.941],[-8.171,.581,1.119,-1.021],
	[-7.39,.712,1.111,-1.072],[-6.25,.831,1.108,-1.129],[-5.06,.892,1.108,-1.154],
	[-3.58,.926,1.108,-1.157],[-1.752,.944,1.108,-1.154],[1.011,.948,1.108,-1.132],
	[3.307,.949,1.108,-1.089],[5.33,.934,1.108,-1.011],[7.35,.911,1.108,-.955],
	[8.39,.87,1.108,-.887],[8.934,.84,1.108,-.843],[9.238,.792,1.108,-.819],
	[9.282,.76,1.108,-.814]]
const PLAN=[
	[-9.322,.084],[-9.25,.963],[-9.142,1.589],[-8.974,2.045],[-8.663,2.498],
	[-8.22,2.734],[-7.43,2.922],[-6.19,3.021],[-4.415,3.061],
	[3.924,3.061],[7.914,3.018],[8.81,2.908],[9.212,2.775],[9.382,2.542],[9.411,2.178]]
var glass_jobs=[]

func hull(s):
	var stations=[]
	var ribbon=[]
	var paint=[]
	var wave=[]
	var footprint=[]
	var sheer=[]
	for i in KEEL.size():
		var t=KEEL[i]
		var at=Vector3(2.083*s,.0,t[0])
		var u=X*t[1]
		var h=t[2]
		var depth=t[3]
		var bow=pow(maxf(.0,(-t[0]-4.)/6.026),1.68)
		var row=[]
		for j in [[.0,h],[.912,h],[.986,h-.016],[1.,h-.052],[1.,.699],[.984,.188],[.946,.063],[.893,-.138],[.699,depth*.499],[.379,depth*.974],[.211,depth],[-.211,depth],[-.379,depth*.974],[-.699,depth*.499],[-.893,-.138],[-.946,.063],[-.984,.188],[-1.,.699],[-1.,h-.052],[-.986,h-.016],[-.912,h]]:
			var rake=bow*1.786*clampf((h-j[1])/(h-depth),.0,1.)
			row.append(at+u*j[0]+UP*j[1]+Z*rake)
		stations.append(row)
		var water=[]
		for j in range(6,16):
			var p=row[j]
			p.x+=signf(p.x-at.x)*.006
			water.append(p-UP*.002)
		footprint.append(water)
		var a=row[3 if s>0 else 18]+X*s*.007
		var b=row[5 if s>0 else 16]+X*s*.008
		var c=row[6 if s>0 else 15]+X*s*.006
		var cut=.19+.32*smoothstep(-9.,-3.3,t[0])-.256*smoothstep(.0,8.,t[0])
		var curve=a.lerp(b,cut)
		paint.append([curve,b,c])
		ribbon.append([curve+UP*.074+X*s*.009,curve+UP*.021+X*s*.009])
		wave.append([a.lerp(b,.074)+X*s*.014,a.lerp(b,.154)+X*s*.014])
		sheer.append(a.lerp(b,.112)+X*s*.03)
	var cap=[]
	for p in stations.front():cap.append(p.lerp(Vector3(2.083*s,.55,-9.67),.999))
	stations.push_front(cap)
	cap=[]
	for p in stations.back():cap.append(p.lerp(Vector3(2.083*s,.13,9.282),.999))
	stations.append(cap)
	skin(stations,P,PAINT)
	skin(footprint,OXIDE,WATERLINE,false)
	skin(paint,AZURE,PAINT,false)
	skin(ribbon,HONEYDEW,PAINT,false)
	skin(wave,DEEP,PAINT,false)
	cord(sheer,.052,SEAL,TYRE,6)
	for index in [5,16]:
		var rail=[]
		for j in range(2,stations.size()-1):rail.append(stations[j][index])
		cord(rail,.024,DEEP,TYRE,5)
	for z in [-3.69,-.743,2.19,6.022,8.31]:
		var q=Vector3(s*(3.025-maxf(.0,z-5.2)*.0265),.635,z)
		ring(q,X,.072,.012,STEEL,METAL,13,5)
		rod(q-X*s*.014,q+X*s*.007,.064,SEAL,TYRE,11)
	var jet=Vector3(2.083*s,-.16,9.205)
	lathe(jet,Z,[[.0,.346],[.21,.37],[.229,.33],[.31,.304],[.46,.271],[.46,.211],[.01,.189]],ATRIM,METAL,15)
	for r in [.095,.287]:ring(jet+Z*r,Z,.356-(r-.095)*.21,.027,STEEL,METAL,16,5)
	plate(jet+UP*.462+Z*.014,Vector3(.73,.084,.276),.034,SEAL,TYRE)

func deck():
	var rows=[]
	var sides=[[],[]]
	for station in PLAN:
		var base=Vector3(.0,DECK,station[0])
		var w=station[1]
		rows.append([base-X*w,base-X*w*.819,base+X*w*.819,base+X*w])
		for s in [-1.,1.]:
			var side=X*s
			var rail=base+side*w
			sides[0 if s<0. else 1].append([rail,rail-UP*.114,rail-UP*.234-side*.197,base+side*1.83-UP*.312])
	skin(rows,"b0b3ad",LINO,false,false,true)
	for edge in sides:skin(edge,P,PAINT,false)
	for i in range(1,rows.size()):
		var a=rows[i-1]
		var b=rows[i]
		metal_bar(a[0]+UP*.013,b[0]+UP*.013,.082,.06,P,PAINT)
		metal_bar(a[-1]+UP*.013,b[-1]+UP*.013,.082,.06,P,PAINT)
	plate(Vector3(.0,.882,.429),Vector3(3.724,.459,17.78),.196,FIBRE,PAINT)
	panel(Vector3(.0,1.002,9.406),X*2.161,UP*.176,DEEP,PAINT)
	for s in [-1.,1.]:
		var q=X*s
		var point=q*1.871+Z*9.383
		plate(point+UP*.906,Vector3(1.602,.472,.168),.074,P,PAINT)
		metal_bar(point+UP*.93-q*.709+Z*.083,point+UP*.93+q*.697+Z*.083,.079,.138,SEAL,TYRE)
	for z in [-7.923,6.33,8.396]:
		var h=Vector3(.0,DECK+.018,z)
		frame(h,X,Z,Vector2(.797,.616),.034,.079,STEEL,METAL)
		bezel(h+UP*.02,X*.35,Z*.27,.044,CARBON,METAL,.013,4)
		metal_bar(h+UP*.05-X*.088,h+UP*.05+X*.088,.026,.025,CHROME)
	rail_lower()

func rail(path,h=.996,heavy=true):
	var top=[]
	for a in path:
		var foot=a-UP*.013
		var b=a+UP*h
		top.append(b)
		strut(foot,b,.033 if heavy else .024,CHROME,METAL,6)
		if heavy:lathe(foot,UP,[[.0,.067],[.036,.067],[.052,.038]],STEEL,METAL,8)
	cord(top,.041 if heavy else .034,CHROME,METAL,7)
	for h0 in [.312,.64]:
		var trim=[]
		for a in path:trim.append(a+UP*h*h0)
		cord(trim,.017,STEEL,METAL,5)

func rail_lower():
	var front=[]
	for s in [-1.,1.]:
		var half=[]
		for point in [[2.989,3.787],[2.989,2.498],[2.989,1.216],[2.989,-.108],[2.989,-1.491],[2.989,-2.875],[2.979,-4.288],[2.908,-5.844],[2.836,-7.14],[2.63,-8.201],[2.271,-8.697],[1.691,-9.003],[.64,-9.199]]:
			half.append(Vector3(s*point[0],DECK,point[1]))
		if s>.0:half.reverse()
		front.append_array(half)
		var back=[]
		for point in [[2.963,5.446],[2.963,6.641],[2.927,7.824],[2.81,8.688],[2.538,9.129],[1.584,9.289],[.547,9.288]]:
			back.append(Vector3(s*point[0],DECK,point[1]))
		rail(back)
		for z in [3.782,5.446]:
			var q=Vector3(s*2.96,DECK,z)
			rod(q,q+UP*1.132,.062,DEEP,PAINT,9)
			ring(q+UP*1.023,X,.061,.014,STEEL,METAL,11,5)
		var pivot=Vector3(s*2.618,DECK+.018,4.616)
		for i in 9:
			var p=pivot+Z*(i-4)*.179
			panel(p,X*.317,Z*.043,HAZARD,MARK)
	rail(front)
	rail([Vector3(-.544,DECK,9.288),Vector3(.541,DECK,9.288)],.996,false)

func panes(a,b,c,d,gap=.036):
	glass_jobs.append([[a,b],[d,c]])
	for line in [[a,b],[b,c],[c,d],[d,a]]:
		metal_bar(line[0],line[1],gap,gap*1.27,DEEP,PAINT)

func house():
	# Twin dark bands below and above the glazed saloon. The wraparound
	# windscreen is raked, with two chamfered quarter lights.
	for s in [-1.,1.]:
		var axis=X*s
		var side=[]
		for z in [-4.79,-4.51,-1.84,1.26,1.907]:
			var start=axis*2.216+Z*z
			var row=[]
			for q in [[-.053,DECK],[.0,1.296],[.0,1.734],[-.047,1.948],[-.117,1.989],[-.215,1.947],[-.198,1.272]]:
				row.append(start+axis*q[0]+UP*q[1])
			side.append(row)
		skin(side,P,PAINT)
		var span=Vector3(.0,.0,-1.439)
		panel(span+axis*2.225+UP*1.504,Z*3.348,UP*.177,AZURE,PAINT)
		panel(span+axis*2.236+UP*1.703,Z*3.343,UP*.029,HONEYDEW,PAINT)
		var chips=[]
		for i in 25:
			var t=i/24.
			var x=axis*2.242+Z*(-4.682+t*1.876)+UP*(1.488+.099*cos(TAU*t*.814))
			chips.append([x,x+UP*(sin(PI*t)*.075+.006)])
		skin(chips,IVORY,FABRIC,false)
		var near=axis*2.156+UP*1.941
		var far=axis*1.964+UP*3.397
		var base=near+Z*3.245
		var top=far+Z*3.245
		# Sliding doors on both sides open into the boarding aisle.
		var jamb=near+Z*1.907-UP*.745
		metal_bar(jamb,jamb+UP*2.1,.087,.072,STEEL,METAL)
		metal_bar(jamb,jamb+Z*1.316,.212,.056,HAZARD,PAINT)
		for j in range(1,6):
			var z=3.245-1.338*j
			var a=near+Z*z
			var b=near+Z*(z-1.338)
			var c=far+Z*(z-1.338+( .526 if j==5 else .0))
			var d=far+Z*z
			panes(a,b,c,d,.047)
			metal_bar(a,d,.097,.094,P,PAINT)
			metal_bar(a,b,.041,.09,P,PAINT)
			if j==5:metal_bar(b,c,.093,.092,P,PAINT)
		# Edge posts turn onto the transom bulkhead around the entry.
		var end=base+Z*.097
		var eave=top+Z*.097
		metal_bar(end-UP*.755,eave,.173,.174,DEEP,PAINT)
		var corner=Vector3(1.918*s,1.893,3.569)
		var transom=Vector3(1.814*s,3.394,3.569)
		panes(base,corner,transom,top)
		panes(corner,Vector3(.694*s,1.893,3.569),Vector3(.694*s,3.394,3.569),transom)
		metal_bar(Vector3(.691*s,DECK,3.569),Vector3(.691*s,3.389,3.569),.129,.121,STEEL,METAL)
		panel(Vector3(1.291*s,1.536,3.57),X*.664,UP*.356,P,PAINT)
		var a=near-Z*4.783
		var b=far-Z*4.257
		var q=Vector3(s*1.606,1.924,-5.393)
		var r=Vector3(s*1.474,3.397,-4.761)
		panes(a,q,r,b,.056)
		metal_bar(q,r,.103,.089,P,PAINT)
		skin([[a-UP*.731,q-UP*.735],[a,q]],P,PAINT,false)
		skin([[base-UP*.734,corner-UP*.696],[base,corner]],P,PAINT,false)
		for p in [q,r]:bolt(p,-Z,.029,STEEL)
	for k in range(-1,2):
		var delta=Vector3(1.071*k,.0,.0)
		var upper=Vector3(.983*k,.0,.0)
		panes(Vector3(-.535,1.924,-5.393)+delta,Vector3(.535,1.924,-5.393)+delta,Vector3(.491,3.397,-4.761)+upper,Vector3(-.491,3.397,-4.761)+upper,.035)
		var hub=delta+Vector3(.246,1.982,-5.433)
		var knee=hub+Vector3(-.227,.434,.184)
		metal_bar(hub,knee,.026,.034,SEAL)
		metal_bar(knee-X*.349,knee+X*.348,.046,.034,SEAL)
		ring(hub,Z,.051,.021,STEEL,METAL,9,5)
	frame(Vector3(.0,1.552,-5.374),X,UP,Vector2(3.216,.744),.119,.041,FIBRE,PAINT)
	panel(Vector3(.0,1.58,-5.439),X*1.56,UP*.19,DEEP,PAINT)
	frame(Vector3(.0,3.41,-4.874),X,UP,Vector2(3.176,.312),.179,.032,AZURE,PAINT)
	# Graduated eaves shelter both window belts and carry the promenade.
	for row in [[3.379,4.323,8.604,-.738,.241,DEEP],[3.522,4.819,9.166,-.793,.148,P],[3.628,4.882,9.267,-.791,.077,AZURE],[3.703,4.736,9.127,-.791,.114,FIBRE]]:
		plate(Vector3(.0,row[0],row[3]),Vector3(row[1],row[4],row[2]),.296,row[5],PAINT,4)
	panel(Vector3(.0,ROOF_Y+.003,-.8),X*2.214,-Z*4.408,"9c805e",LINO)
	for side in [-1.,1.]:
		var line=[]
		for j in range(-4,4):
			line.append(Vector3(2.172*side,ROOF_Y,j*1.073))
		rail(line,.991)
		rail([line[0],Vector3(2.128*side,ROOF_Y,-4.962),Vector3(1.945*side,ROOF_Y,-5.116),Vector3(.692*side,ROOF_Y,-5.116)],.991)
		rail([line.back(),Vector3(2.096*side,ROOF_Y,3.509),Vector3(.726*side,ROOF_Y,3.509)],.991)
	rail([Vector3(-.685,ROOF_Y,-5.116),Vector3(.687,ROOF_Y,-5.116)],.991,false)
	# Access to the upper promenade open across the stern.
	for j in 13:
		var center=Vector3(.0,ROOF_Y-(j+1)*.1843,3.91+j*.242)
		plate(center-UP*.034,Vector3(1.399,.07,.294),.024,STAIN,PLANK,1)
		metal_bar(center-X*.679+Z*.116,center+X*.679+Z*.116,.032,.014,"c8bc8e",METAL)
	for s in [-1.,1.]:
		var a=Vector3(s*.701,ROOF_Y,3.473)
		var b=Vector3(s*.701,DECK,7.102)
		metal_bar(a-UP*.068,b-UP*.068,.112,.238,P,PAINT)
		var path=[]
		for j in 5:path.append(a.lerp(b,j*.25))
		rail(path,.991)

func mast():
	var base=Vector3(.0,ROOF_Y,2.86)
	for s in [-1.,1.]:
		var low=base+X*(1.818*s)
		var high=base+X*(1.281*s)+UP*2.669+Z*.176
		metal_bar(low,high,.176,.271,P,PAINT)
		metal_bar(low+Z*.481,high+Z*.105,.114,.114,STEEL,METAL)
		var lamp=high+X*.25*s-UP*.414
		metal_bar(lamp-X*.437*s,lamp+X*.176*s,.122,.061,DEEP,PAINT)
		lathe(lamp,UP,[[.03,.11],[.063,.114],[.224,.091],[.253,.035]],"f33728" if s<.0 else "1dff91",NAV,12)
		lathe(high,UP,[[.0,.089],[.396,.062],[.407,.021],[1.694 if s<0 else 1.204,.014]],STEEL,METAL,9)
		var horn=high-UP*.060-Z*.141
		lathe(horn,-Z,[[.0,.074],[.166,.061],[.288,.137],[.316,.149],[.316,.118],[.18,.046]],P,PAINT,13)
		rod(horn-.18*Z,horn-.195*Z,.068,SEAL,PAINT,11)
	plate(base+UP*2.694+Z*.195,Vector3(3.066,.262,.527),.081,FIBRE,PAINT)
	var tower=base+Z*.193+UP*2.82
	lathe(tower,UP,[[.0,.384],[.107,.332],[.183,.289],[.33,.218],[.41,.097],[.728,.097]],P,PAINT,16)
	lathe(tower+X*.942-Z*.237,UP,[[.0,.106],[.13,.129],[.197,.218],[.289,.218],[.394,.157],[.461,.069],[.469,.0]],FIBRE,PAINT,16)
	rod(tower-X*.828,tower-X*.828+UP*.49,.091,STEEL,METAL,9)
	lathe(tower-X*.828,UP,[[.412,.081],[.623,.081],[.651,.049]],"fff8d8",NAV,11)

func chock(point,f):
	var side=UP.cross(f)
	metal_bar(point-f*.312,point+f*.312,.205,.058,ATRIM)
	for s in [-1.,1.]:
		var move=point+f*s*.146
		lathe(move,UP,[[.021,.073],[.052,.057],[.163,.057],[.177,.053]],"b5c1be",METAL,10)
		for edge in [-1.,1.]:bolt(move+side*.073*edge+UP*.026,UP,.015)
	metal_bar(point+UP*.159-f*.373,point+UP*.159+f*.373,.079,.057,STEEL)

func rope_coil(at):
	var path=[]
	for j in 101:
		var phase=j*.279
		var radius=.168+j*.00198
		path.append(at+(Z*cos(phase)+X*sin(phase)*1.35)*radius+UP*.004*sin(phase*2.16))
	cord(path,.015,"b99965",ROPE,5)

func fender(at,s):
	var side=X*s
	var center=at+side*.071-UP*.543
	lathe(center,UP,[[-.53,.037],[-.49,.084],[-.451,.147],[-.394,.176],[.32,.183],[.399,.143],[.451,.071],[.47,.034]],IVORY,PAINT,12)
	for q in [-1.,1.]:
		lathe(center+UP*q*.468,UP,[[-.052,.128],[.006,.096],[.039,.056]],DEEP,TYRE,10)
		ring(center+UP*q*.551,Z,.037,.019,DEEP,TYRE,10,5)
	for x in [-1.,1.]:
		var pin=at+UP*.605+Z*x*.17-side*.101
		cord([center+UP*.531,at+Z*.059*x,pin-Z*x*.026,pin+UP*.061,pin+UP*.054-side*.09,pin-UP*.089-side*.086],.014,"ad9266",ROPE,6)
		ring(pin+UP*.019-side*.037,Z,.048,.013,"ccb580",ROPE,9,5)

func safety():
	for s in [-1.,1.]:
		for point in [[2.788,-6.678],[2.949,-2.376],[2.948,3.061],[2.902,6.239],[2.812,8.229]]:
			fender(Vector3(s*point[0],DECK,point[1]),s)
		for point in [[1.792,-8.112],[2.606,3.32],[2.561,5.884],[2.238,8.77]]:
			chock(Vector3(s*point[0],DECK+.033,point[1]),Z)
		rope_coil(Vector3(1.711*s,DECK+.025,7.95))
		rope_coil(Vector3(1.607*s,DECK+.025,-7.274))
		lifebelt(Vector3(s*2.934,1.807,-5.896),X*s)
		lifebelt(Vector3(s*2.197,4.319,1.497),X*s)
		var point=Vector3(s*1.831,DECK,6.772)
		# Inflatable life rafts in split capsules with tie-down straps.
		for z in [-.43,.43]:
			var q=point+Z*z
			metal_bar(q+UP*.122-X*.434,q+UP*.122+X*.434,.081,.169,STEEL,METAL)
		var body=point+UP*.533
		lathe(body,Z,[[-.833,.046],[-.811,.189],[-.732,.301],[-.631,.357],[-.554,.366],[.554,.366],[.631,.357],[.732,.301],[.811,.189],[.833,.046]],P,PAINT,16)
		for z in [-.477,.477]:
			for v in [-.089,.0,.089]:
				ring(body+Z*(z+v),Z,.36,.018,ORANGE if v==.0 else STEEL,PAINT,15,5)
		metal_bar(body+X*.371*s-Z*.677,body+X*.371*s+Z*.676,.021,.047,SUNSET,PAINT)
		# Shoreline navigation lanterns at the break of the bow.
		var light=Vector3(2.482*s,2.244,-8.432)
		rod(light-UP*.049,light+UP*.012,.14,SEAL,PAINT,10)
		lathe(light,UP,[[.0,.103],[.119,.103],[.135,.092]],"ff3e2d" if s<.0 else "1dea8c",NAV,10)
		ring(light+UP*.136,UP,.084,.012,SEAL,TYRE,11,5)
	frame(Vector3(.0,1.913,9.331),X,UP,Vector2(1.664,.383),.074,.041,DEEP,PAINT)
	bezel(Vector3(.0,1.913,9.376),X*.784,UP*.156,.032,STEEL,METAL,.015)
	for s in [-1.,1.]:
		var winch=Vector3(s*.868,DECK,-8.547)
		plate(winch+UP*.046,Vector3(.539,.093,.641),.1,STEEL,METAL,2)
		lathe(winch,UP,[[.092,.201],[.231,.219],[.239,.264],[.284,.257],[.306,.167],[.384,.154],[.456,.19],[.474,.12],[.483,.02]],STEEL,METAL,15)
		for i in 3:ring(winch+UP*(.322+.03*i),UP,.169,.021,STAIN,ROPE,14,6)

func saloon():
	# Lightweight hanging lockers and emergency strobes. The windows are
	# individually glazed so the eye inside never intersects an opaque shell.
	for s in [-1.,1.]:
		var side=X*s
		var c=side*1.672+UP*3.086
		plate(c,Vector3(.461,.076,6.069),.083,FIBRE,PAINT,2)
		strut(c-side*.211-Z*3.,c-side*.211+Z*3.,.037,STEEL,METAL,7)
		for j in range(-2,3):
			var q=c+Z*j*1.41
			metal_bar(q-UP*.053-Z*.398,q-UP*.053+Z*.398,.091,.031,"f9e1ae",GLOW)
			metal_bar(q-side*.171,q-side*.171+UP*.316,.019,.035,STEEL,METAL)
			var case0=q+UP*.137
			plate(case0,Vector3(.322,.19,.659),.079,[SUNSET,HAZARD,"4f7476","be7b45",NAVY][j+2],CANVAS,2)
			for z in [-.202,.202]:metal_bar(case0+UP*.102-X*.171+Z*z,case0+UP*.102+X*.171+Z*z,.034,.013,VELVET,CANVAS)
		for j in 6:
			var at=Vector3(1.314*s,DECK,-2.649+j*.881)
			if j==0 and s<.0:continue
			if j==5:continue
			for k in [-1.,1.]:
				var p=at+X*.294*k
				var tone="376673" if ((j+int(k)+1)%3)!=0 else "568182"
				seat(p,tone,false)
				seat(p+UP*(ROOF_Y-DECK),AZURE if j%2 else TEAL,true)
		for q in [Vector3(s*1.647,1.548,3.475),Vector3(s*1.291,1.548,-3.747)]:
			frame(q,X,UP,Vector2(.731,.419),.116,.047,TEAL,PAINT)
			panel(q+Z*.067,X*.226,UP*.039,OFFWHITE,FABRIC)
	# Wheelhouse and instrument binnacle, offset to starboard.
	var console=Vector3(.876,DECK,-4.061)
	plate(console+UP*.401,Vector3(1.491,.785,.814),.133,DEEP,PAINT)
	var top=console+UP*.834
	plate(top,Vector3(1.648,.109,.971),.113,VELVET,PAINT)
	var row=top+UP*.193-Z*.081
	push(row,Vector3(-.372,.0,.0))
	frame(O,X,UP,Vector2(1.414,.343),.082,.037,CARBON,METAL)
	for j in [-1.,1.]:
		var screen=X*.448*j+Z*.049
		frame(screen,X,UP,Vector2(.427,.271),.016,.022,"34666a",GLOW)
		for i in 4:panel(screen+Z*.015-X*.071+UP*(.067-i*.032),X*(.034+i*.012),UP*.006,IVORY,FABRIC)
		for i in 4:panel(screen+Z*.015+X*(.054+i*.031)-UP*(.079-i*.018),X*.011,UP*(.012+.018*i),BLUE,FABRIC)
	for j in [-1.,1.]:
		var c=X*.112*j+Z*.055
		rod(c,c+Z*.016,.082,"fbf2cd",PAINT,16)
		ring(c+Z*.029,Z,.089,.008,STEEL,METAL,14,5)
		metal_bar(c+Z*.036,c+Z*.036+X*.026*j+UP*.061,.007,.008,ROUGE,PAINT)
	pop()
	var wheel=console+UP*.961+Z*.509
	var d=(Z+UP*.476).normalized()
	strut(wheel-d*.309,wheel,.055,STEEL,METAL,9)
	ring(wheel,d,.187,.02,SEAL,TYRE,21,6)
	for j in 5:
		strut(wheel,wheel+X.rotated(d,j*TAU/5.)*.176,.012,CHROME,METAL,6)
	lathe(wheel,d,[[-.061,.051],[.016,.052],[.033,.026]],CHROME,METAL,12)
	for j in range(2):
		var lever=top+X*(.472+.083*j)+Z*.294
		strut(lever,lever+UP*.278-Z*.047,.012,CHROME,METAL,8)
		ball(lever+UP*.278-Z*.047,Vector3(.026,.051,.046),SUNSET if j==0 else SEAL,PAINT,9)
	seat(console+Z*1.131,SEAL,false)
	seat(Vector3(-.269,DECK,-2.552),TEAL,false)
	for j in range(-3,3):
		var q=Vector3(.0,3.247,.842*j-.681)
		frame(q,X,Z,Vector2(.147,.658),.047,.028,"ffefcb",GLOW)
	for s in [-1.,1.]:
		var rail=Vector3(.832*s,3.109,-.324)
		strut(rail-Z*3.271,rail+Z*3.291,.022,STEEL,METAL,7)
		for j in range(-3,4,2):strut(rail+Z*j,rail+Z*j+UP*.207,.017,STEEL,METAL,6)

func seat(p,tone,exterior):
	metal_bar(p,p+UP*.423,.131,.109,STEEL)
	var base=p+UP*.436
	var mat=PAINT if exterior else LEATHER
	plate(base,Vector3(.526,.108,.518),.091,tone,mat,2)
	var a=base+Z*.189
	var b=a+UP*(.491 if exterior else .755)+Z*.12
	var t=b-a
	frame((a+b)*.5,X,t,Vector2(.529,t.length()),.108,.083,tone,mat,2)
	var across=b+UP*.027
	strut(across-X*.192,across+X*.192,.019,CHROME,METAL,6)
	for s in [-1.,1.]:
		var j=X*.189*s
		strut(b+j-UP*.053,across+j,.017,STEEL,METAL,6)
	if not exterior:
		var q=a+t*.719-Z*.063
		frame(q,X,t,Vector2(.457,.178),.021,.024,"cfbd92",CANVAS,2)
		var pack=a+t*.267+Z*.062
		frame(pack,X,t,Vector2(.394,.201),.046,.027,"bd5d2a",CANVAS,2)

func rotator():
	lathe(O,UP,[[-.062,.163],[.066,.164],[.139,.123]],STEEL,METAL,12)
	plate(UP*.16,Vector3(1.806,.114,.192),.071,P,PAINT,3)
	for s in [-1.,1.]:
		frame(UP*.167+Z*.098*s,X,UP,Vector2(1.768,.084),.009,.013,AZURE,PAINT)
	piece("radar")

func build():
	hull(-1.)
	hull(1.)
	deck()
	house()
	mast()
	piece("hull")
	for panes0 in glass_jobs:skin(panes0,GLASS0,GLASS,false)
	piece("windows")
	safety()
	piece("gear")
	saloon()
	piece("saloon")
	rotator()
	return data
