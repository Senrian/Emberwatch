extends "res://scripts/alpine_work.gd"

const Gardens=preload("res://scripts/alpine_gardens.gd")
const HOUSES=[Vector3(-8.4,.0,-12.3),Vector3(-6.7,.0,-11.7),Vector3(14.,.0,-3.81)]
const TURNS=[.147,.176,-1.571]
const TITLES=["牧谷乳酪坊","山口旅舍","夏牧场   ·   奶酪房"]
var id
var furnished=false
var home
var doorway
var bakery
var bake_door
var bake_slip=.0
var front=[]
var slips=.0
var shutters=[]
var garden=Gardens.new()
var pointer
var swinging
var rope
var echoed=false
var dairy_shift=false
var simmer
var steam
var flame
var curd
var shell
var pan
var stove
var chimney=[]
var heading=.0
var houses=[]
var clock_faces=[]
var hand_minute=-1
var art_bell
var building_bounds=[]

func _init(system,index):
	id=index
	super(system,system.SITES[id],"Chalets"+str(id),4665+id)
	heading=TURNS[id]
	home=Transform3D(Basis(Vector3.UP,heading),HOUSES[id])
	doorway=origin+home*Vector3(.0,.1,4.81)
	_house(HOUSES[id],heading,12.4,9.61,["eee0c4","f0e2c5","f0ddb7"][id],["3e7362","a9382a","536e54"][id],true)
	match id:
		0:_village()
		1:_pass()
		2:_meadow()
	flush(760.)

func inside(p):
	if id==0:
		var b=bakery.affine_inverse()*(p-origin)
		if absf(b.x)<5.035 and absf(b.z)<4.03 and b.y>-.51 and b.y<3.47:return true
	var q=home.affine_inverse()*(p-origin)
	return absf(q.x)<6.07 and absf(q.z)<4.76 and q.y>-.51 and q.y<3.51

func _path(a,b,width,shade="b8aa9b"):
	var d=b-a
	k.b((a+b)*.5+Vector3.UP*.006,Vector3(width,.033,d.length()+.16),shade,"grit","box",Vector3(.0,atan2(d.x,d.z),.0))

func _plant_box(x,y,z,width,hue):
	timber(Vector3(x,y,z),Vector3(width,.216,.246),"6e452c","plank")
	timber(Vector3(x,y+.103,z),Vector3(width+.074,.035,.302),"ac7851","plank")
	for s in [-1.,1.]:
		timber(Vector3(x+s*width*.324,y-.041,z),Vector3(.048,.243,.271),"325047","steel")
	for j in 4:
		var t=(j-1.5)*width*.231
		garden.add(k.frame,Vector3(x+t,y+.113,z),rng.randf_range(.916,1.313),rng.randf_range(-.359,.323),hue if j%3!=0 else 1)

func _window(x,y,z,span,h,hue,clear=false,garden_box=false,bars=true):
	var p=Vector3(x,y,z)
	if clear:
		k.b(p,Vector3(span,h,.027),"8aaabf54","window")
		k.solid(p,Vector3(span,h,.053))
	else:
		var lamp="litpane" if rng.randf()>.313 else "deep"
		timber(p,Vector3(span,h,.058),"354d52",lamp)
	for s in [-1.,1.]:
		timber(p+Vector3(.0,(h*.5+.057)*s,.064),Vector3(span+.319,.118,.214),"925d36","plank")
		timber(p+Vector3(s*(span*.5+.031),.0,.052),Vector3(.109,h+.164,.127),"85492d","oak")
		if bars:
			var sx=s*(span*.694+.09)
			timber(p+Vector3(sx,.0,.062),Vector3(span*.38,h+.137,.084),hue,"plank")
			for q in [-1.,1.]:
				timber(p+Vector3(sx,h*q*.357,.113),Vector3(span*.372,.071,.031),"cebda7","oak")
				timber(p+Vector3(sx*.832,h*q*.357,.142),Vector3(.077,.12,.023),"5a4e3a","steel")
			rod(p+Vector3(sx-span*.149,-s*h*.293,.121),p+Vector3(sx+span*.149,s*h*.293,.121),.045,"c2a883","plank")
	timber(p+Vector3(.0,.0,.041),Vector3(.053,h,.067),"deb988","plank")
	timber(p+Vector3(.0,.029,.041),Vector3(span,.047,.069),"deb988","plank")
	if garden_box:_plant_box(x,y-h*.5-.164,z+.179,span+.138,0 if rng.randf()<.71 else 3)

func _roof(half,depth,base,peak,stone="74695d",snow=false):
	var over=half+.946
	var ridge=base+peak
	var low=base-peak*.946/half
	var angle=atan2(ridge-low,over)
	var span=sqrt(over*over+(ridge-low)*(ridge-low))
	var z=depth+.915
	for side in [-1.,1.]:
		var c=Vector3(side*over*.5,(low+ridge)*.5,.0)
		var rot=Vector3(.0,.0,-angle*side)
		timber(c,Vector3(span+.081,.254,z*2.),"956643","plank",rot)
		timber(c+Vector3.UP*.146,Vector3(span+.149,.114,z*2.+.121),stone,"slate",rot)
		if snow:timber(c+Vector3.UP*.236,Vector3(span+.096,.139,z*2.+.179),"cad5dc","stucco",rot)
		for row in [-1.,1.]:
			timber(c+Vector3(.0,.0,row*(z+.012)),Vector3(span+.102,.32,.138),"9e724e","oak",rot)
			timber(c+Vector3(.0,-.187,row*(z+.045)),Vector3(span+.129,.061,.092),"c9a477","plank",rot)
			timber(Vector3(side*(half-.11),low-1.572,row*(depth+.102)),Vector3(.107,3.068,.109),"49372c","steel")
		for j in 8:
			var fz=(j-3.5)*(z*2.-.248)/7.
			timber(Vector3(side*(half+.278),base-.278,fz),Vector3(1.166,.148,.146),"ad7851","plank",rot)
		k.b(Vector3(side*over,low+.008,.0),Vector3(.144,z*2.+.22,.144),"4d4034","enamel","pipe",Vector3(PI*.5,.0,.0))
	k.b(Vector3(.0,ridge+.202,.0),Vector3(.319,z*2.+.269,.315),"635b51","slate","pipe",Vector3(PI*.5,.0,.0))
	var stack=Vector3(-half*.461,ridge-.287,-depth*.381)
	timber(stack,Vector3(.862,3.521,.897),"c2b09e","lime")
	timber(stack+Vector3.UP*1.56,Vector3(1.066,.137,1.11),"877567","slate")
	timber(stack+Vector3.UP*1.749,Vector3(.69,.227,.651),"443832","steel")
	if snow or depth>4.59:chimney.append(k.frame*(stack+Vector3.UP*1.891))

func _house(p,ang,width,length,plaster,hue,open=false,bake=false):
	k.at(p,ang)
	var x=width*.5
	var z=length*.5
	var base=6.371 if open else rng.randf_range(5.858,6.773)
	var peak=width*rng.randf_range(.217,.281)
	var snow=id==1 and p.x<-.5
	houses.append([p,ang,width,length,hue])
	building_bounds.append([k.frame.affine_inverse(),x,z])
	if open:
		block(Vector3(.0,-.093,.0),Vector3(width-.153,.384,length-.116),"cfab7d","oak")
		block(Vector3(.0,3.483,.0),Vector3(width,.184,length),"8e6447","oak")
		for side in [-1.,1.]:
			if bake and side>.0:
				# The east wall has real windows looking onto the grain field.
				k.at(p,ang+PI*.5)
				for section in [[-z,-2.83],[-1.41,1.41],[2.83,z]]:
					block(Vector3((section[0]+section[1])*.5,1.746,x),Vector3(section[1]-section[0],3.551,.334),plaster,"stucco")
				for n in [-1.,1.]:
					var axis=2.12*n
					block(Vector3(axis,.56,x),Vector3(1.429,1.181,.334),plaster,"stucco")
					block(Vector3(axis,3.01,x),Vector3(1.429,1.075,.334),plaster,"stucco")
					_window(axis,1.811,x+.165,1.425,1.344,hue,true,true)
					timber(Vector3(axis,1.075,x-.151),Vector3(1.633,.105,.394),"a97444","oak")
					_window(axis,4.752,x+.163,1.371,1.71,hue,false,true)
					timber(Vector3(axis,5.74,x+.177),Vector3(2.397,.115,.32),"aa7042","plank")
				for u in [-3.909,.0,3.909]:
					timber(Vector3(u,3.231,x+.176),Vector3(.181,5.312,.117),"935732","plank")
				for s in [-1.,1.]:
					rod(Vector3(s*.053,2.439,x+.226),Vector3(s*.918,3.324,x+.226),.126,"9e663b")
				timber(Vector3(.0,4.205,x+.219),Vector3(1.117,.913,.137),"673723","plank")
				for side_ear in [-1.,.0,1.]:
					var tip=Vector3(side_ear*.329,.32-.157*absf(side_ear),.0)
					var bottom=Vector3(.0,3.913,x+.307)
					rod(bottom,bottom+tip+Vector3.UP*.35,.024,"ebc478","bell")
					for i in 4:
						for dx in [-1.,1.]:
							var start=bottom.lerp(bottom+tip+Vector3.UP*.35,.481+.108*i)
							rod(start,start+Vector3(.047*dx+.026*side_ear,.096,.0),.023,"ffc777","bell")
				k.at(p,ang)
			else:block(Vector3(x*side,1.746,.0),Vector3(.334,3.551,length),plaster,"stucco")
			for s in [-1.,1.]:
				var wall_z=z*s
				var start=1.093 if s>0. else .0
				var end=x
				var middle=3.666
				var span=1.729
				var leftside=middle-span*.5
				var rightside=middle+span*.5
				for ext in [[start,leftside],[rightside,end]]:
					block(Vector3((ext[0]+ext[1])*.5*side,1.709,wall_z),Vector3(ext[1]-ext[0],3.395,.312),plaster,"stucco")
				block(Vector3(middle*side,.483,wall_z),Vector3(span+.008,.996,.311),plaster,"stucco")
				block(Vector3(middle*side,2.934,wall_z),Vector3(span+.008,.949,.311),plaster,"stucco")
				if s>0.:_window(middle*side,1.716,z+.163,span,1.46,hue,true,not bake or side>.0)
				else:
					k.at(p,ang+PI)
					_window(-middle*side,1.716,z+.163,span,1.46,hue,true,true)
					k.at(p,ang)
				var start_x=.0 if s<0. else 1.097
				timber(Vector3(side*(x+start_x)*.5,.364,(z+.054)*s),Vector3(x-start_x,.782,.329),"bdaa96","lime")
			timber(Vector3(side*x,.35,.0),Vector3(.37,.759,length+.278),"bdaa96","lime")
			for j in [-1.,1.]:
				timber(Vector3((x-.089)*j,2.009,z*side),Vector3(.261,3.978,.439),"a36c43","oak")
			timber(Vector3(side*1.173,1.521,z+.049),Vector3(.196,2.969,.429),"734126","plank")
			timber(Vector3(3.877*side,1.727,z-.197),Vector3(.046,1.568,.087),"b2936f","plank")
		block(Vector3(.0,2.983,z),Vector3(2.23,.94,.312),"986043","oak")
		block(Vector3(.0,-.029,z+.508),Vector3(2.573,.15,1.371),"cfb79a","grit",Vector3(.089,.0,.0))
		timber(Vector3(.0,2.896,z+.243),Vector3(4.087,.644,.145),"35291f","plank")
		timber(Vector3(.0,2.896,z+.323),Vector3(3.883,.551,.032),hue,"enamel")
		placard("约瑟   ·   果木面包坊" if bake else TITLES[id],Vector3(.0,2.905,z+.352),.325,"ffe7b3",.0,true)
		light(Vector3(.0,2.669,z+1.028),2.23,5.451)
		light(Vector3(.0,2.678,.0),3.217,7.846,"ffdaa3",true)
		light(Vector3(-3.21,2.368,.23),1.688,5.483,"ffbd7c",true)
		_entry(z)
	else:
		block(Vector3(.0,1.652,.0),Vector3(width,3.332,length),plaster,"stucco")
		timber(Vector3(.0,.261,.0),Vector3(width+.221,.614,length+.187),"a99e89","lime")
		timber(Vector3(.0,1.215,z+.059),Vector3(1.537,2.419,.131),"835637","plank")
		timber(Vector3(.0,2.418,z+.113),Vector3(1.767,.186,.269),"bb9b77","oak")
		timber(Vector3(.458,1.091,z+.154),Vector3(.246,.073,.105),"daba77","bell")
		timber(Vector3(.0,.114,z+.288),Vector3(1.915,.235,.587),"b6a285","grit")
		for s in [-1.,1.]:
			_window(x*.592*s,1.723,z+.056,1.466,1.497,hue,false,true)
			k.at(p,ang+PI*.5*s)
			for q in [-1.,1.]:_window(q*z*.471,1.723,x+.056,1.249,1.497,hue)
		k.at(p,ang)
	block(Vector3(.0,(base+3.179)*.5,.0),Vector3(width+.26,base-3.179,length+.279),"9a6a47","oak")
	timber(Vector3(.0,3.305,.0),Vector3(width+.635,.287,length+.572),"764629","plank")
	for row in 9:
		var h=3.633+(base-3.633)*row/9.
		timber(Vector3(.0,h,.0),Vector3(width+.31,.044,length+.323),"563923","oak")
	for j in 14:
		var frac=float(j)/14.
		timber(Vector3(.0,base+peak*frac,.0),Vector3(width*(1.-frac)+.137,peak/14.+.018,length+.237),"995c37" if j%2==0 else "a86036","oak")
	for s in [-1.,1.]:
		timber(Vector3(s*(x-.072),4.65,.0),Vector3(.276,2.828,length+.448),"6e442b","plank")
		var center_x=s*x*.569
		_window(center_x,4.907,z+.156,1.437,1.661,hue)
		timber(Vector3(center_x,5.856,z+.254),Vector3(2.166,.102,.31),"ae774d","plank")
	_window(.0,4.696,z+.161,1.769,2.144,hue,false,false,false)
	timber(Vector3(.0,3.626,z+.75),Vector3(width+.629,.187,1.451),"946340","oak")
	for s in [-1.,1.]:
		timber(Vector3(.0,4.221+s*.487,z+1.362),Vector3(width+.611,.123,.137),"bc885e","plank")
		timber(Vector3((x+.203)*s,4.221,z+.804),Vector3(.113,.971,.13),"ad7a52","oak")
		timber(Vector3((x+.204)*s,4.709,z+.764),Vector3(.134,.11,1.316),"c68f62","plank")
	var rails=roundi(width/.449)
	for j in rails+1:
		var b=-x-.213+j*(width+.426)/rails
		timber(Vector3(b,4.197,z+1.361),Vector3(.147,.904,.088),"9e6542","oak")
		timber(Vector3(b,4.168,z+1.362),Vector3(.233,.257,.121),"be8752","plank")
		if j%5==0:
			rod(Vector3(b,2.686 if absf(b)>1.36 else 3.186,z+.159),Vector3(b,3.54,z+1.275),.134,"9e744d")
			timber(Vector3(b,3.535,z+.773),Vector3(.128,.173,1.538),"a97444","plank")
	for s in [-1.,.0,1.]:_plant_box(s*x*.636,4.425,z+1.526,1.628,0 if s!=.0 else 1)
	timber(Vector3(.0,base+.775,z+.191),Vector3(.858,.849,.081),"563922","plank")
	timber(Vector3(.0,base+.775,z+.24),Vector3(.496,.469,.051),"283339","deep")
	timber(Vector3(.0,base+.775,z+.276),Vector3(.056,.471,.056),"aa783e","plank")
	_roof(x,z,base,peak,"b0563b" if hue=="a9382a" else "77604e",snow)
	k.at()

func _entry(z):
	var parent=Node3D.new()
	parent.transform=k.frame
	root.add_child(parent)
	for side in [-1.,1.]:
		var n=AnimatableBody3D.new()
		n.sync_to_physics=false
		n.position=Vector3(side*.552,.107,z-.289)
		parent.add_child(n)
		k.part(n,Vector3(.0,1.215,.0),Vector3(1.102,2.446,.096),k.mats.oak)
		k.solid(Vector3(.0,1.215,.0),Vector3(1.102,2.432,.109),n)
		var bar=k.uniform("40362b",.597,.681)
		for y in [.19,1.113,2.235]:
			k.part(n,Vector3(.0,y,.061),Vector3(1.02,.089,.044),bar)
		k.part(n,Vector3(-.364*side,.98,.101),Vector3(.046,.289,.08),k.uniform("b79555",.766,.342))
		shutters.append(n)


func _village():
	bakery=Transform3D(Basis(Vector3.UP,-.717),Vector3(12.031,.0,-14.677))
	bake_door=origin+bakery*Vector3(.0,.1,4.06)
	_house(bakery.origin,-.717,10.168,8.12,"ecd7b9","a9382a",true,true)
	_path(Vector3(.37,.002,-1.671),bakery*Vector3(.0,.0,4.66),2.374)
	chimney.append(bakery*Vector3(-2.344,9.23,-1.548))
	_path(Vector3(17.432,.002,-13.032),Vector3(28.641,.003,-14.553),1.646,"bfa48b")
	_house(Vector3(15.36,.0,13.762),-1.943,9.73,7.95,"d9c09b","3b7361")
	_house(Vector3(-20.652,.0,12.083),1.764,11.333,8.776,"f0d3a5","a9382a")
	_house(Vector3(-29.743,.0,-24.676),.98,9.671,7.469,"e8cfac","547369")
	_house(Vector3(9.768,.0,-37.441),-.414,8.962,7.214,"dcb589","843e34")
	_house(Vector3(-34.18,.0,32.47),2.604,9.22,8.034,"ddceb1","46604c")
	_church(Vector3(-28.58,.0,-4.319),1.33)
	_path(Vector3(.0,.0,35.),Vector3(.0,.0,-31.8),4.794)
	_path(Vector3(-40.,-.007,.0),Vector3(33.,-.007,.0),4.177)
	_path(Vector3(.0,.003,-30.),Vector3(-7.67,.003,-39.3),3.531)
	_path(Vector3(-7.609,.001,.0),Vector3(-7.609,.001,-7.06),2.637)
	for n in [-1.,1.]:
		fence(Vector3(4.463*n,.0,7.057),Vector3(4.463*n,.0,21.687),6,.831)
		for z in [7.081,21.698]:_lantern(Vector3(4.949*n,.0,z))
		for z in [8.66,11.26,15.447,18.768]:
			_planter(Vector3(4.818*n,.0,z),PI*.5,.989)
	for x in [-10.93,-3.175,4.58,11.66]:_lantern(Vector3(x,.0,-2.719))
	for z in [-17.,-27.]:_lantern(Vector3(-3.28,.0,z))
	_milestone(Vector3(-3.83,.0,4.291),.18,[["山口缆车   45 m",-.197],["奶酪房",.673],["夏牧场   770 m",-1.983]])
	_fountain(Vector3(-10.273,.0,7.263))
	for i in 9:
		var angle=TAU*i/9.
		_planter(Vector3(-10.273,.0,7.263)+Vector3(2.813,.0,.0).rotated(Vector3.UP,angle),angle-PI*.5,.852)

func _pass():
	_house(Vector3(11.778,.0,-17.612),-.37,9.97,8.529,"d7c8ae","5d7564")
	_house(Vector3(-22.891,.0,3.3),1.821,9.673,7.452,"f4dca6","a9382a")
	_path(Vector3(-23.31,.0,1.97),Vector3(24.481,.0,1.97),3.863)
	_path(Vector3(13.64,.002,6.87),Vector3(14.918,.002,2.1),2.395)
	_path(Vector3(-6.17,.001,2.039),Vector3(-6.17,.001,-6.287),2.742)
	for x in [-16.,-9.,-1.64,10.28,19.17]:_lantern(Vector3(x,.0,-.987))
	_summit_bell(Vector3(5.613,.0,-4.739),-.275)
	_milestone(Vector3(-.515,.0,5.169),.019,[["山口铜铃",-.38],["山口旅舍",.76],["下行缆车",-1.95]])
	for x in [-11.,-3.]:fence(Vector3(x,.0,9.617),Vector3(x,.0,23.1),6,1.096)
	_path(Vector3(-7.,.003,2.218),Vector3(-7.,.003,27.887),3.097)
	k.at(Vector3(-7.,.0,27.83),PI)
	fence(Vector3(-5.61,.0,-2.629),Vector3(5.61,.0,-2.629),5,1.15)
	for s in [-1.,1.]:
		fence(Vector3(s*5.61,.0,-2.629),Vector3(s*5.61,.0,2.629),2,1.15)
		_lantern(Vector3(s*5.61,.0,-2.629))
	k.at()

func _meadow():
	_house(Vector3(-5.94,.0,-19.231),.107,13.321,9.469,"f0e5c4","924139")
	_house(Vector3(18.491,.0,17.183),-1.713,9.234,7.508,"eecc9c","883d35")
	_path(Vector3(5.91,.0,-23.),Vector3(5.91,.0,24.),3.416)
	_path(Vector3(5.91,.001,-3.778),Vector3(9.094,.001,-3.778),2.399)
	_path(Vector3(-15.74,.001,6.417),Vector3(6.217,.001,6.417),2.851)
	_lantern(Vector3(3.61,.0,10.387))
	_lantern(Vector3(3.61,.0,-10.74))
	_lantern(Vector3(-12.844,.0,8.449))
	_milestone(Vector3(3.717,.0,3.724),.717,[["牛舍   ·   苜蓿",.306],["奶酪房",-1.643],["牧谷   770 m",-.5]])
	fence(Vector3(-16.29,.0,-12.286),Vector3(-16.29,.0,4.577),6)
	fence(Vector3(-16.29,.0,-12.286),Vector3(2.81,.0,-12.286),7)
	fence(Vector3(2.81,.0,-12.286),Vector3(2.81,.0,-3.756),3)
	fence(Vector3(2.81,.0,1.603),Vector3(2.81,.0,4.577),1)
	fence(Vector3(-16.29,.0,4.577),Vector3(-9.72,.0,4.577),3)
	for i in 6:
		_planter(Vector3(8.252,.0,3.688+i*2.791),PI*.5,1.17)
	for i in 4:
		var v=Vector3(-16.675,.0,2.157-i*4.63)
		_planter(v,PI*.5,1.338)

func _church(p,a):
	k.at(p,a)
	block(Vector3(.0,3.417,.0),Vector3(7.109,6.87,12.831),"f5dec1","stucco")
	_roof(3.565,6.418,6.877,3.479,"546565")
	for wall in [-1.,1.]:
		k.at(p,a+wall*PI*.5)
		for j in [-4.,.0,4.]:
			_window(j,3.811,3.58,1.135,3.17,"723632",false,false,false)
	k.at(p,a)
	var tower=Vector3(-1.768,.0,6.254)
	block(tower+Vector3.UP*6.856,Vector3(3.967,13.749,3.952),"e7dfc4","stucco")
	for y in [.41,9.229,10.147,13.614]:
		timber(tower+Vector3.UP*y,Vector3(4.24,.371,4.264),"93694d","plank")
	for j in 4:
		k.at(p+tower.rotated(Vector3.UP,a),a+PI*j*.5)
		for s in [-1.,1.]:
			timber(Vector3(.693*s,11.839,2.031),Vector3(.921,2.435,.129),"513a2e","oak")
			for q in 11:timber(Vector3(.693*s,10.788+.203*q,2.143),Vector3(.99,.098,.12),"8c6146","plank",Vector3(-.273,.0,.0))
		k.b(Vector3(.0,7.092,1.997),Vector3(2.741,.134,2.741),"463d30","steel","round",Vector3(PI*.5,.0,.0))
		k.b(Vector3(.0,7.092,2.078),Vector3(2.537,.084,2.537),"d8bf93","stucco","round",Vector3(PI*.5,.0,.0))
		for notch in 12:
			var t=notch*PI/6.
			timber(Vector3(sin(t)*1.075,7.092+cos(t)*1.075,2.137),Vector3(.064,.189,.037),"3d3226","steel",Vector3(.0,.0,-t))
		var axis=k.frame*Transform3D(Basis(),Vector3(.0,7.092,2.162))
		for hand in 2:
			var joint=Node3D.new()
			joint.transform=axis
			root.add_child(joint)
			var length_m=.981 if hand else .705
			var node=k.part(joint,Vector3(.0,length_m*.381,hand*.035),Vector3(.057 if hand else .091,length_m,.047),k.uniform("372921",.256,.581))
			node.visibility_range_end=157.
			clock_faces.append([joint,axis.basis,hand])
		k.b(Vector3(.0,7.092,2.219),Vector3(.177,.114,.177),"996128","bell","round",Vector3(PI*.5,.0,.0))
		timber(Vector3(.0,4.199,2.071),Vector3(.37,1.648,.197),"8c6942","plank")
		timber(Vector3(.0,4.386,2.089),Vector3(1.182,.274,.171),"805c41","plank")
		if j==0:
			timber(Vector3(.0,1.262,2.059),Vector3(1.866,2.542,.212),"725137","plank")
			for s in [-1.,1.]:
				timber(Vector3(.981*s,1.453,2.067),Vector3(.186,2.912,.281),"aa9676","lime")
				timber(Vector3(.09*s,1.067,2.192),Vector3(.046,.369,.073),"b99361","bell")
			for t in [.294,2.153]:timber(Vector3(.0,t,2.18),Vector3(1.782,.127,.052),"493526","steel")
			timber(Vector3(.0,2.706,2.107),Vector3(2.489,.274,.739),"745838","oak")
	k.at(p,a)
	var top=CylinderMesh.new()
	top.radial_segments=4
	top.rings=1
	top.height=1.
	top.bottom_radius=.5
	top.top_radius=.0
	k.meshes["spire"]=top
	k.b(tower+Vector3.UP*17.74,Vector3(6.469,8.15,6.469),"356056","enamel","spire",Vector3(.0,PI*.25,.0))
	k.b(tower+Vector3.UP*21.842,Vector3(.477,.55,.477),"d6ae51","bell","ball")
	pipe(tower+Vector3.UP*21.94,tower+Vector3.UP*23.14,.071,"b6954d","bell")
	pipe(tower+Vector3(-.384,22.799,.0),tower+Vector3(.384,22.799,.0),.065,"bd9b51","bell")
	k.at()

func _fountain(p):
	k.at(p)
	k.b(Vector3(.0,.182,.0),Vector3(3.124,.471,3.124),"b1aaa1","lime","round")
	k.b(Vector3(.0,.417,.0),Vector3(2.771,.077,2.771),"52827d","glass","round")
	k.solid(Vector3(.0,.259,.0),Vector3(2.32,.53,2.313))
	for j in 16:
		var a=TAU*j/16.
		timber(Vector3(sin(a)*1.51,.483,cos(a)*1.51),Vector3(.626,.238,.26),"c7b091","lime",Vector3(.0,a,.0))
	k.b(Vector3(.0,1.37,.0),Vector3(.61,2.028,.61),"ae9c80","lime","round")
	k.b(Vector3(.0,2.45,.0),Vector3(.731,.614,.731),"c5af89","lime","ball")
	k.solid(Vector3(.0,1.504,.0),Vector3(.59,2.462,.59))
	for s in [-1.,1.]:
		pipe(Vector3(.0,1.382,.0),Vector3(.59*s,1.382,.0),.11,"9d803f","bell")
		pipe(Vector3(.59*s,1.382,.0),Vector3(.59*s,1.281,.0),.11,"9d803f","bell")
		pipe(Vector3(.59*s,1.281,.0),Vector3(.59*s,.465,.0),.057,"d4f1ed9a","window")
	k.at()

func _summit_bell(p,ori):
	k.at(p,ori)
	for s in [-1.,1.]:
		block(Vector3(1.534*s,1.829,.0),Vector3(.321,3.738,.331),"754f34","oak")
		timber(Vector3(1.534*s,.357,.0),Vector3(.537,.742,.551),"bab1a5","lime")
		rod(Vector3(1.534*s,2.531,.0),Vector3(.734*s,3.568,.0),.193,"c39c6b")
		timber(Vector3(s*1.087,4.01,.0),Vector3(2.383,.184,1.49),"69554b","slate",Vector3(0.,0.,-s*.38))
	timber(Vector3(.0,3.369,.0),Vector3(3.971,.247,.332),"92593c","plank")
	timber(Vector3(.0,3.603,.143),Vector3(2.747,.467,.153),"254338","enamel")
	placard("山 口   ·   巡 山 钟",Vector3(.0,3.624,.228),.264,"f9db9e",.0,true)
	var joint=Node3D.new()
	joint.transform=k.frame
	root.add_child(joint)
	swinging=bell(joint,Vector3(.0,3.172,.0),3.613,"b08a4b")
	k.part(swinging,Vector3(.0,-.423,.0),Vector3(.01,.398,.01),k.uniform("b59b62"),"pipe")
	k.part(swinging,Vector3(.0,-.613,.0),Vector3(.034,.073,.034),k.uniform("905124"),"ball")
	point("bell",id,Vector3(.0,1.453,.0),2.743)
	light(Vector3(.0,2.709,.287),1.91,4.45)
	k.at()

func _milestone(p,angle,labels):
	k.at(p,angle)
	block(Vector3(0.,1.448,0.),Vector3(.159,2.912,.159),"83552e","plank")
	k.b(Vector3(.0,2.946,.0),Vector3(.259,.212,.256),"95734e","enamel","cone")
	var i=0
	for row in labels:
		var a=angle+row[1]*.486
		k.at(p,a)
		var y=2.549-.397*i
		var tint=["245245","90442d","4c5945"][i%3]
		timber(Vector3(.0,y,.146),Vector3(2.176,.329,.118),tint,"enamel")
		placard(row[0],Vector3(.0,y,.209),.201,"ffebc3",.0,true)
		timber(Vector3(.0,y-.147,.211),Vector3(2.159,.02,.026),"d6b868","bell")
		i+=1
	k.at()

func _lantern(p):
	var shade="423527"
	timber(p+Vector3.UP*1.451,Vector3(.168,2.932,.168),"886243","plank")
	k.solid(p+Vector3.UP*1.524,Vector3(.17,3.12,.17))
	timber(p+Vector3.UP*2.831,Vector3(.394,.102,.399),shade,"enamel")
	timber(p+Vector3.UP*3.123,Vector3(.323,.516,.324),"ffc378","glow")
	for s in [-1.,1.]:
		for b in [-1.,1.]:
			timber(p+Vector3(.164*s,3.089,.164*b),Vector3(.037,.536,.037),shade,"steel")
	k.b(p+Vector3.UP*3.468,Vector3(.726,.281,.726),"454437","enamel","cone")
	light(p+Vector3.UP*3.033,2.748,7.33)

func _planter(p,angle,scale):
	var old=k.frame
	k.at(p,angle)
	timber(Vector3(.0,.157,.0),Vector3(scale*1.662,.397,.592),"835734","plank")
	timber(Vector3(.0,.354,.0),Vector3(scale*1.71,.081,.641),"a97953","oak")
	k.solid(Vector3(.0,.229,.0),Vector3(scale*1.604,.495,.571))
	for j in 5:
		garden.add(k.frame,Vector3((j-2)*.318*scale,.391,.037),rng.randf_range(1.335,1.699),rng.randf_range(-.773,.71),rng.randi()%4)
	k.frame=old


func furnish():
	if furnished:return
	furnished=true
	garden.build(root)
	k.frame=home
	for x in [-5.417,-3.184,.0,3.184,5.417]:
		timber(Vector3(x,3.249,.0),Vector3(.207,.276,9.331),"80502e","plank")
	for z in [-3.193,.0,3.171]:
		timber(Vector3(.0,3.134,z),Vector3(12.2,.193,.172),"885537","oak")
	for s in [-1.,1.]:
		timber(Vector3(6.013*s,1.134,.0),Vector3(.129,2.179,9.5),"a06641","plank")
		timber(Vector3(5.946*s,2.117,.0),Vector3(.087,.182,9.507),"795134","plank")
		for j in 9:
			timber(Vector3(5.913*s,1.119,(j-4)*1.064),Vector3(.068,2.076,.056),"80512e","oak")
	if id==1:
		_guestroom()
	else:
		_dairy()
	_table()
	_inside_details()
	for x in [-2.194,2.194]:
		k.b(Vector3(x,2.397,.936),Vector3(.081,1.716,.081),"41362b","steel","pipe")
		k.b(Vector3(x,2.13,.936),Vector3(.686,.317,.686),"ac7544","bell","cone")
		k.b(Vector3(x,1.984,.936),Vector3(.362,.207,.362),"ffd9a4","glow","ball")
	k.at()
	for row in houses:
		k.at(row[0],row[1])
		var end=row[3]*.5+.707
		var x=row[2]*.5+1.14
		var count=5 if row[2]>11. else 3
		for h in count:
			for i in range(5-h):
				var p=Vector3(x,.146+h*.249,1.816+(i+h*.5)*.306)
				k.b(p,Vector3(.307,.926,.287),"624934" if i%2 else "704e37","plank","pipe",Vector3(.0,.0,PI*.5))
				k.b(p+Vector3(.467,.0,.0),Vector3(.236,.025,.221),"ceab79","oak","pipe",Vector3(.0,.0,PI*.5))
		k.solid(Vector3(x,.433,2.451),Vector3(.912,.793,1.537))
		for s in [-1.,1.]:
			timber(Vector3(s*1.229,2.313,end-.428),Vector3(.192,.212,.232),"a67549","enamel")
			timber(Vector3(s*1.229,2.127,end-.428),Vector3(.154,.187,.194),"ffe1ae","glow")
		k.at()
	if id==0:
		for x in [-5.691,7.894]:
			prop("wooden_picnic_table",Vector3(x,.0,12.132),.212,1.146)
			k.solid(Vector3(x,.491,12.132),Vector3(1.619,.981,1.264),null,Vector3(.0,.212,.0))
	if id==1:
		for x in [-4.152,-9.816]:prop("wooden_picnic_table",Vector3(x,.0,25.346),-.24,1.142)
	for p in chimney:_smoke(p)
	flush(161.)
	evening(maxf(.0,owner.night))

func _table():
	var a=Vector3(3.784,.092,1.789)
	k.model("wooden_table_02",a,.0,Vector3(1.715,1.073,1.265),64.)
	k.solid(a+Vector3.UP*.417,Vector3(2.071,.846,.832))
	for t in [-1.,1.]:
		prop("+wooden_stool_01",a+Vector3(.533*t,.0,.784),t*.496,1.049)
		prop("+carved_wooden_plate",a+Vector3(.534*t,.86,.134),.122,1.481)
		prop("+wooden_bowl_01",a+Vector3(.643*t,.863,-.213),.183,1.067)
		var p=a+Vector3(.537*t,.945,.121)
		k.b(p,Vector3(.217,.107,.21),"e3963d","base","round")
		k.b(p+Vector3.UP*.048,Vector3(.215,.017,.207),"eec568","base","round")
	prop("+wine_bottles_01",a+Vector3(.0,.863,-.076),.376,.773)
	point("supper",id,a+Vector3(.0,1.029,.0),2.137,.174)
	placard("山 舍   ·   餐 桌",a+Vector3(.0,.667,.485),.114,"f5d4a1",.0,true)

func _guestroom():
	for x in [-3.619,3.682]:
		var p=Vector3(x,.093,-3.224)
		prop("vintage_day_bed",p,.0,1.291)
		k.solid(p+Vector3.UP*.274,Vector3(2.339,.531,1.195))
		point("bed",id,p+Vector3.UP*.761,2.217,.0)
		prop("+wooden_stool_01",p+Vector3(-1.52,.0,.415),.235,1.123)
		prop("@wooden_lantern_01",p+Vector3(-1.519,.531,.413),.3,1.046)
		light(p+Vector3(-1.523,.896,.458),1.17,3.823,"ffba72",true)
		placard("山 口   ·   客 房",p+Vector3(.0,2.604,-1.392),.154,"e2bb81",.0,true)
	prop("+Rockingchair_01",Vector3(-3.21,.0,.663),1.8,.937)
	k.solid(Vector3(-3.21,.561,.663),Vector3(.716,1.032,.818),null,Vector3(.0,1.8,.0))

func _inside_details():
	for s in [-1.,1.]:
		var axis=s*5.336
		var z=-.49 if s>0. else 2.782
		for layer in 4:
			var y=.361+layer*.516
			timber(Vector3(axis,y,z),Vector3(.536,.096,2.134),"ac7345","plank")
			for q in [-1.,1.]:
				var mat=["ae6025","e89131","bc6932","bc7d38"][(layer+int(q)+4)%4]
				var scale=rng.randf_range(.274,.436)
				for i in 2:
					var p=Vector3(axis,y+.124+i*.165,z+q*(.213+i*.426))
					k.b(p,Vector3(scale,.172,scale),mat,"base","round")
					k.b(p+Vector3.UP*.086,Vector3(scale*.984,.019,scale*.984),"eeba55","base","round")
		for side in [-1.,1.]:
			timber(Vector3(axis,1.032,z+side*1.079),Vector3(.536,2.047,.12),"966845","oak")
		k.solid(Vector3(axis,1.087,z),Vector3(.542,1.977,2.199))
	prop("@wooden_barrels_01",Vector3(4.931,.098,-3.113),.234,.951)
	prop("+wooden_bucket_02",Vector3(2.253,.099,-3.472),.613,.977)
	k.solid(Vector3(4.793,.481,-3.166),Vector3(1.361,.873,1.27))
	var rug=Vector3(-.161,.114,1.381)
	timber(rug,Vector3(2.353,.019,4.991),"733b31","stucco")
	for q in [-1.,1.]:
		for stripe in 3:
			timber(rug+Vector3(q*(.884+.092*stripe),.012,.0),Vector3(.044,.005,4.939),"dda669","stucco")
		for i in 14:
			var d=Vector3((i-6.5)*.124,.014,2.126*q)
			timber(rug+d,Vector3(.088,.008,.091),"d8b073","stucco",Vector3(0.,PI*.25,.0))

func _dairy():
	var a=Vector3(-2.488,.099,.031)
	stove=Node3D.new()
	stove.transform=home*Transform3D(Basis(),a)
	root.add_child(stove)
	k.solid(a+Vector3.UP*.478,Vector3(1.183,.957,1.202))
	k.b(a+Vector3.UP*.188,Vector3(1.398,.363,1.382),"575654","lime","round")
	k.b(a+Vector3.UP*.413,Vector3(1.142,.203,1.126),"492e1d","steel","round")
	for j in 11:
		var t=TAU*j/11.
		k.b(a+Vector3(sin(t)*.614,.467,cos(t)*.614),Vector3(.093,.279,.086),"433227","steel","pipe")
	k.b(a+Vector3.UP*.571,Vector3(1.34,.074,1.34),"6f4832","steel","round")
	var pot=CylinderMesh.new()
	pot.top_radius=.629
	pot.bottom_radius=.426
	pot.height=.491
	pot.radial_segments=36
	pot.rings=1
	span_material(pot,k.uniform("ab6334",.742,.309),Vector3.UP*.839)
	for layer in [.771,1.04]:
		arc(stove,Vector3.UP*layer,.5+(layer-.771)*.453,.036,k.uniform("cd874a",.883,.244),36)
	for s in [-1.,1.]:
		var handle=arc(stove,Vector3(.659*s,.914,.0),.128,.022,k.uniform("67503a",.729,.361))
		handle.rotation.z=1.077*s
	var lid=k.part(stove,Vector3.UP*1.091,Vector3(1.196,.017,1.196),k.uniform("693816",.72,.371),"round")
	curd=k.part(stove,Vector3.UP*1.107,Vector3(1.166,.022,1.166),k.uniform("fff1bf",.0,.34),"round")
	shell=Node3D.new()
	stove.add_child(shell)
	for t in 12:
		var twist=TAU*t/12.
		k.part(shell,Vector3(sin(twist)*.411,1.124,cos(twist)*.418),Vector3(.173,.041,.158),k.uniform("e9c85e",.0,.625),"ball")
	pan=k.part(stove,Vector3(.0,1.397,.073),Vector3(.055,.711,.039),k.uniform("94653b"),"pipe",Vector3(.138,.0,.613))
	flame=k.part(stove,Vector3.UP*.463,Vector3(1.183,.172,1.181),k.uniform("ff992d",.0,.457,1.68),"round")
	simmer=OmniLight3D.new()
	simmer.light_color=Color("ffad69")
	simmer.omni_range=3.58
	simmer.position=Vector3(.0,.565,.57)
	stove.add_child(simmer)
	steam=_vapour(stove,Vector3.UP*1.187,12,1.331,.311,.681)
	point("kettle",id,a+Vector3.UP*1.188,2.327,.073)
	var rack=a+Vector3(.0,.0,-2.551)
	for q in [-1.,1.]:
		timber(rack+Vector3(q*1.374,1.37,.0),Vector3(.154,2.739,.177),"a57245","plank")
	timber(rack+Vector3(.0,2.215,.0),Vector3(3.247,.601,.145),"5a3724","plank")
	placard("铜 锅   ·   手 工 奶 酪",rack+Vector3(.0,2.217,.089),.221,"ffe1ae",.0,true)
	k.solid(rack+Vector3.UP*.684,Vector3(3.157,1.392,.432))
	prop("wooden_table_02",rack,.0,1.142)
	prop("+wooden_bowl_01",rack+Vector3(.46,.917,.019),.473,1.491)

func span_material(mesh,material,pos):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=material
	n.position=pos
	stove.add_child(n)

func _vapour(parent,offset,count,duration,width,speed):
	var n=GPUParticles3D.new()
	parent.add_child(n)
	n.amount=count
	n.lifetime=duration
	n.position=offset
	n.cast_shadow=0
	n.visibility_range_end=113.
	n.visibility_aabb=AABB(Vector3(-3.,-.5,-3.),Vector3(6.,duration*speed+4.,6.))
	n.draw_pass_1=QuadMesh.new()
	n.draw_pass_1.size=Vector2(width,width)
	var mist=ShaderMaterial.new()
	mist.shader=preload("res://scripts/alpine_mist.gdshader")
	n.draw_pass_1.material=mist
	var part=ParticleProcessMaterial.new()
	part.direction=Vector3(.026,.97,.127)
	part.spread=16.3
	part.initial_velocity_min=speed*.756
	part.initial_velocity_max=speed*1.123
	part.gravity=Vector3(.18,.134,-.017)
	part.scale_min=.756
	part.scale_max=1.318
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([.0,.138,.484,1.])
	grad.colors=PackedColorArray([Color(1.,1.,1.,.0),Color(.91,.94,.97,.182),Color(.841,.871,.883,.104),Color(.78,.79,.81,.0)])
	var tex=GradientTexture1D.new()
	tex.gradient=grad
	part.color_ramp=tex
	n.process_material=part
	return n

func _smoke(p):
	_vapour(root,p,18,4.539,1.34,.746)

func living(dt,player):
	if not clock_faces.is_empty() and hand_minute!=int(owner.w.hour*60.):
		hand_minute=int(owner.w.hour*60.)
		for hand in clock_faces:
			var rate=TAU if hand[2] else TAU/12.
			hand[0].basis=hand[1]*Basis(Vector3.BACK,-owner.w.hour*rate)
	var delta=player-doorway
	var open=absf(delta.y)<2.33 and delta.length_squared()<13.07
	var guests=owner.residents[id]
	if guests and not open:open=guests.using_door(doorway)
	if id==0:
		var near=bake_door.distance_squared_to(player)<12.74 or (guests and guests.using_door(bake_door))
		var before_bake=bake_slip
		bake_slip=move_toward(bake_slip,1. if near else .0,dt*(2.524 if near else 1.472))
		if before_bake!=bake_slip:
			for i in 2:shutters[i+2].position.x=(i*2.-1.)*(.552+smoothstep(.0,1.,bake_slip)*1.019)
			if before_bake==.0:owner.sound("roller",-18.,1.38,bake_door)
	var before=slips
	slips=move_toward(slips,1. if open else .0,dt*(2.417 if open else 1.529))
	if before!=slips:
		for i in 2:shutters[i].position.x=(i*2.-1.)*(.552+smoothstep(.0,1.,slips)*1.019)
		if before==.0:owner.sound("roller",-18.,1.794,doorway)
	if swinging:
		if owner.ring>0.:
			var t=3.16-owner.ring
			swinging.rotation.z=sin(t*6.474)*.524*exp(-.973*t)
			if not echoed and t>.853:
				owner.sound("bronze",-15.,.649,swinging.global_position-Vector3(7.,-1.27,9.))
				echoed=true
		else:
			echoed=false
			swinging.rotation.z=.0
	if not stove:return
	var warming=dairy_shift and owner.kettles[id]<.0
	var heating=owner.kettles[id]>.0 or warming
	pan.visible=not warming
	steam.emitting=heating
	curd.visible=owner.kettles[id]>=.0 or warming
	shell.visible=owner.kettles[id]==.0
	flame.visible=heating
	simmer.light_energy=(1.864+.252*sin(owner.clock*23.51)) if heating else .0
	if heating:
		pan.rotation.z=.552
		pan.rotation.y=fmod(owner.clock*1.783,TAU)
		pan.position=Vector3(.0,1.384,.0)+Vector3(.169,.0,.16).rotated(Vector3.UP,pan.rotation.y)
	else:
		pan.position=Vector3(.0,1.14,.0)
		pan.rotation=Vector3(.0,.0,PI*.5)
