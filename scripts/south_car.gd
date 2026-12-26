extends "res://scripts/south_craft.gd"
# Restored single-car electric, 1,067 mm gauge. The local X axis always
# points toward Kiritsu, even when the driver changes ends.
const CABIN="dda776"
const BRIGHT="dddbbe"
const LOWER="126258"
const GLAZE="24322f"
const GREEN="12483c"
const RED="843426"
const UNDER="353331"
const BROWN="693a25"
const CARBON="252626"
const BOARD=1.115
const DX=4.01
var badges=[]
var doors=[]
var destinations=[]
var headlamps=[]
var marker=[]
var body
var route=-1
var glass
var lamps=[]
var head
var wheels=[]
var rollers=[]
var handles=[]
var roof
var last_wet=-1.
var last_light=-1.
var wiper=[]
var home
var bell
var lights_power=.0

func _init(parent,kit):
	super(parent,kit)
	body=AnimatableBody3D.new()
	body.sync_to_physics=false
	body.name="TramBounds"
	root.add_child(body)
	k.solid(Vector3(0.,1.943,0.),Vector3(12.192,3.45,2.281),body)
	glass=materials.glass
	materials.upper=materials.enamel.duplicate()
	materials.upper.roughness=.437
	materials.lower=materials.enamel.duplicate()
	materials.lower.roughness=.283
	materials.lower.metallic=.41
	_panelling()
	_cap()
	_passengers()
	for s in [-1.,1.]:
		_bogie(s)
		_face(s)
		_operator(s)
		_door(s,false)
		_door(s,true)
	_pantograph()
	for sign in [-1.,1.]:
		var plate=pivot(Vector3(.0,3.221,sign*.997),"CoastPass")
		fixture(plate,ZERO,Vector3(1.816,.244,.043),SEA,.257,.318)
		var inscription=text("日暮坂    ·    海萤    ·    雾津",plate.position-SOUTH*sign*.038,.117,BRASS,PI if sign>0. else .0)
		inscription.reparent(plate,true)
		badges.append(plate)
		plate.visible=false
	flush()
	show_service(1)
	set_open(1.)

func _panelling():
	limit=624.
	board(UP*.865,Vector3(11.728,.376,2.271),UNDER,"iron")
	board(UP*1.046,Vector3(11.663,.137,2.186),CABIN,"woodgrip")
	for s in [-1.,1.]:
		var z=1.108*s
		var wide=6.547
		# Each curb panel extends only to its door aperture. Outer red and
		# bronze pinstripes follow the rounded nose sections.
		for pair in [[0.,wide],[-5.271,1.087],[5.271,1.087]]:
			var x=pair[0]
			var size=pair[1]
			board(Vector3(x,1.344,z),Vector3(size,1.136,.112),LOWER,"lower")
			board(Vector3(x,1.507,z-s*.069),Vector3(size,.796,.029),CABIN,"woodgrip")
			board(Vector3(x,1.954,z),Vector3(size,.139,.114),BRIGHT,"upper")
			for y in [.887,.967,1.82,1.916]:
				board(Vector3(x,y,z+s*.061),Vector3(size,.022,.017),GOLD if y<1.91 else RICE,"bronze")
			board(Vector3(x,2.001,z),Vector3(size,.052,.16),BROWN,"woodgrip")
			for i in (5 if x==.0 else 1):
				board(Vector3(x+(i-2)*1.08 if x==.0 else x,1.384,z+s*.061),Vector3(.027,.795,.012),SEA,"lower")
		board(Vector3(.0,3.27,z),Vector3(11.628,.383,.106),BRIGHT,"upper")
		board(Vector3(.0,3.378,z+s*.053),Vector3(11.644,.043,.051),GREEN,"lower")
		for j in [-5.713,-4.762,-3.213,-2.161,-1.080,.0,1.080,2.161,3.213,4.762,5.713]:
			var is_edge=absf(j)>3.
			board(Vector3(j,2.539,z),Vector3(.157 if is_edge else .138,1.057,.126),BRIGHT,"upper")
			board(Vector3(j,2.539,z-s*.078),Vector3(.167,1.051,.046),CABIN,"woodgrip")
		limit=139.
		for j in [-5.234,-2.7,-1.62,-.54,.54,1.62,2.7,5.234]:
			var span=.823 if absf(j)>3. else .95
			_window(j,z,span)
		for j in [-4.864,-3.155,3.155,4.864]:
			var outer=z+s*.137
			rod(Vector3(j,1.398,outer),Vector3(j,2.354,outer),.022,BRASS,"bronze","round")
			for y in [1.398,2.354]:
				rod(Vector3(j,y,outer),Vector3(j,y,z),.024,BRASS,"bronze")
		for y in [1.332,1.476]:
			for j in [-2.189,2.189]:
				board(Vector3(j,y,z+s*.071),Vector3(.921,.022,.013),GREEN,"lower")
		board(Vector3(0.,1.441,z+s*.077),Vector3(2.623,.458,.037),GREEN,"lower")
		board(Vector3(0.,1.466,z+s*.105),Vector3(2.556,.365,.016),LOWER,"lower")
		var angle=.0 if s>0. else PI
		text("南    岸    电    车",Vector3(.0,1.47,z+s*.128),.212,"e8c893",angle,true)
		for j in [-2.774,2.774]:
			text("26",Vector3(j,1.48,z+s*.081),.229,"e7bf73",angle,true)
		limit=61.
		for i in range(-10,11):
			for y in [.934,1.868]:
				sphere(Vector3(i*.311,y,z+s*.072),.014,"ac975b","bronze")
		limit=624.
	# Sills, inverters, batteries and two suspension reservoirs.
	for j in range(-4,5):
		board(Vector3(.0,1.115,.216*j),Vector3(11.6,.012,.21),["b57945","bd8b5c","b98659"][posmod(j,3)],"woodgrip")
	for j in [-1.825,1.82]:
		board(Vector3(j,.594,.0),Vector3(.773,.457,1.755),UNDER,"iron")
	for s in [-1.,1.]:
		pole(Vector3(.0,.569,s*.707),2.67,.183,UNDER,"iron",EAST)
		for i in range(-4,5,2):
			pole(Vector3(i*.349,.569,s*.707),.058,.191,METAL,"iron",EAST)
		for i in [-1.,1.]:
			board(Vector3(i*DX,.821,s*1.077),Vector3(1.498,.078,.369),UNDER,"iron")
			board(Vector3(i*DX,.859,s*1.21),Vector3(1.493,.032,.055),GOLD,"bronze")

func _window(x,z,w):
	var p=Vector3(x,2.557,z)
	board(p,Vector3(w,1.065,.011),GLASS,"glass")
	for side in [-1.,1.]:
		board(p+EAST*side*w*.477,Vector3(.034,1.069,.063),BROWN,"woodgrip")
	for y in [-.513,.236,.509]:
		board(p+UP*y,Vector3(w,.041,.064),BROWN,"woodgrip")
	for y in [-.492,.211,.482]:
		board(p+UP*y,Vector3(w,.011,.058),INK,"iron")
	board(p+UP*.297,Vector3(.141,.043,.092),BRASS,"bronze")

func _door(sign,north):
	var z=-1.097 if north else 1.097
	var anchor=pivot(Vector3(sign*DX,0.,z),"SlidingLeaf")
	if north:doors.append([anchor,sign])
	var trim=k.uniform("dedabd",.24,.365)
	var green=k.uniform(LOWER,.38,.321)
	var orange=k.uniform(GOLD,.659,.27)
	fixture(anchor,UP*1.32,Vector3(1.459,.91,.067),green)
	fixture(anchor,UP*1.938,Vector3(1.457,.294,.068),trim)
	fixture(anchor,UP*3.039,Vector3(1.457,.187,.067),trim)
	for side in [-1.,1.]:
		fixture(anchor,Vector3(side*.61,2.516,.0),Vector3(.234,.877,.066),trim)
		fixture(anchor,Vector3(side*.722,1.98,.0),Vector3(.018,2.22,.078),INK)
		fixture(anchor,Vector3(side*.492,2.513,.0),Vector3(.023,.902,.068),BROWN)
		fixture(anchor,Vector3(side*.614,1.602,.0),Vector3(.031,.481,.117),orange)
	for y in [.938,1.746]:
		fixture(anchor,UP*y,Vector3(1.426,.031,.074),orange)
	for y in [2.071,2.965]:
		fixture(anchor,UP*y,Vector3(1.014,.035,.075),BROWN)
	fixture(anchor,UP*2.518,Vector3(.97,.886,.011),glass).cast_shadow=0
	fixture(anchor,UP*2.783,Vector3(.981,.041,.061),BROWN)
	fixture(anchor,UP*1.377,Vector3(1.119,.444,.082),GREEN)
	for i in range(-2,3):
		fixture(anchor,Vector3(.0,1.383+.061*i,.0),Vector3(1.058,.027,.091),SEA)

func _face(sign):
	limit=612.
	var center=EAST*sign*6.107
	# The radiused corner posts flow from each side into the cab.
	for side in [-1.,1.]:
		var start=Vector3(sign*5.808,0.,side*1.114)
		for j in 6:
			var angle=PI*.5*(j+1)/6.
			var end=Vector3(sign*(5.808+.299*sin(angle)),0.,side*(.821+.293*cos(angle)))
			for part in [[1.335,1.116,.107,LOWER,"lower"],[1.833,.025,.122,GOLD,"bronze"],[2.67,1.575,.11,BRIGHT,"upper"],[3.38,.047,.132,GREEN,"lower"],[.902,.039,.12,BRASS,"bronze"]]:
				beam(start+UP*part[0],end+UP*part[0],part[2],part[1],part[3],part[4])
			start=end
	board(center+UP*1.333,Vector3(.109,1.113,1.656),LOWER,"lower")
	board(center+UP*3.248,Vector3(.109,.432,1.665),BRIGHT,"upper")
	board(center+UP*1.955,Vector3(.116,.145,1.66),BRIGHT,"upper")
	for j in [-.805,-.293,.293,.805]:
		board(center+Vector3(.0,2.523,j),Vector3(.105,1.062,.085),BRIGHT,"upper")
	for j in [-.546,.0,.546]:
		var size=.495 if j==.0 else .449
		var p=center+SOUTH*j+UP*2.519
		board(p,Vector3(.013,1.012,size),GLASS,"glass")
		for t in [-.5,.5]:
			board(p+SOUTH*(t*size),Vector3(.112,1.035,.032),BROWN,"woodgrip")
			board(p+UP*t,Vector3(.112,.035,size),BROWN,"woodgrip")
		var wiper_root=pivot(p+EAST*sign*.081-UP*.445,"Wiper")
		fixture(wiper_root,UP*.301,Vector3(.016,.592,.014),INK)
		fixture(wiper_root,UP*.59,Vector3(.014,.491,.023),INK)
		wiper.append(wiper_root)
	for y in [.913,1.841,3.389]:
		board(center+EAST*sign*.051+UP*y,Vector3(.031,.031,1.655),GOLD if y<2. else GREEN,"bronze")
	# Air hoses, anticlimber and coupler.
	board(center+UP*.741,Vector3(.339,.152,2.164),INK,"iron")
	for y in [.718,.773]:
		board(center+Vector3(sign*.171,y,.0),Vector3(.026,.021,2.151),SLATE,"steel")
	var hitch=center+Vector3(sign*.239,.68,0.)
	board(hitch,Vector3(.448,.124,.164),UNDER,"iron")
	board(hitch+EAST*sign*.207,Vector3(.181,.21,.228),INK,"iron")
	rod(hitch+EAST*sign*.218+SOUTH*.13,hitch+EAST*sign*.218-SOUTH*.13,.069,UNDER,"iron")
	for side in [-1.,1.]:
		var q=center+Vector3(sign*.073,.705,side*.566)
		rod(q,q-UP*.252+EAST*sign*.046,.035,INK,"cloth")
		rod(q-UP*.252+EAST*sign*.046,q-UP*.278+SOUTH*side*.336,.031,INK,"cloth")
		pole(q-UP*.275+SOUTH*side*.324,.104,.056,PAINT,"enamel",SOUTH)
		pole(center+Vector3(sign*.08,1.652,.697*side),.073,.121,BRASS,"bronze",EAST)
		pole(center+Vector3(sign*.126,1.652,.697*side),.043,.089,"bf4523","lamp",EAST)
		# Chrome handholds.
		var a=center+Vector3(sign*.119,1.948,.464*side)
		rod(a-SOUTH*.232,a+SOUTH*.232,.017,"dec58d","bronze")
		for end in [-1.,1.]:
			rod(a+SOUTH*.194*end,a+SOUTH*.194*end-EAST*sign*.091,.018,BRASS,"bronze")
	var nose=center+UP*1.506
	pole(nose,.26,.233,UNDER,"iron",EAST)
	pole(nose+EAST*sign*.116,.047,.218,BRASS,"bronze",EAST)
	pole(nose+EAST*sign*.148,.023,.171,SUN,"light",EAST)
	hoop(nose+EAST*sign*.166,.187,.012,BRASS,EAST)
	var headlight=SpotLight3D.new()
	headlight.position=nose+EAST*sign*.211
	headlight.rotation.y=-sign*PI*.5
	headlight.rotation.x=-.147
	headlight.spot_range=26.
	headlight.spot_angle=28.
	headlight.light_color=Color("ffe2ac")
	headlight.distance_fade_enabled=true
	headlight.distance_fade_begin=83.
	headlight.distance_fade_length=23.
	root.add_child(headlight)
	headlamps.append([headlight,sign])
	var face=sign*PI*.5
	var dest=center+UP*3.254
	board(dest+EAST*sign*.075,Vector3(.156,.337,1.275),GLAZE,"iron")
	board(dest+EAST*sign*.149,Vector3(.025,.276,1.193),RICE,"lamp")
	destinations.append(text(TAB[1],dest+EAST*sign*.174,.212,INK,face))
	text("26",center+EAST*sign*.079+UP*1.089,.195,"f3cd88",face,true)
	for side in [-1.,1.]:
		var crest=center+Vector3(sign*.083,1.289,side*.473)
		for i in 3:
			board(crest+UP*i*.047,Vector3(.032,.021,.43-.074*i),BRASS,"bronze",Basis(EAST,-.077*side))

func _cap():
	limit=451.
	# A continuous barrel-vaulted roof with curved eaves and drip edges.
	for i in range(-10,10):
		var q0=PI*.5*float(i)/10.
		var q1=PI*.5*float(i+1)/10.
		var a=Vector3(.0,3.411+.354*cos(q0),1.201*sin(q0))
		var b=Vector3(.0,3.411+.354*cos(q1),1.201*sin(q1))
		var axis_y=(b-a).normalized()
		var side=axis_y.cross(EAST)
		board((a+b)*.5,Vector3(11.735,a.distance_to(b)+.008,.061),SLATE,"iron",Basis(EAST,axis_y,side))
		for s in [-1.,1.]:
			var end=6.149-.313*pow(absf(sin((q0+q1)*.5)),12)
			var c=(a+b)*.5
			var h=c.y-3.363
			board(Vector3(s*(end+5.81)*.5,3.364+h*.5,c.z),Vector3(end-5.81,h+.018,absf(a.z-b.z)+.006),SLATE,"iron")
	for s in [-1.,1.]:
		board(Vector3(.0,3.461,1.208*s),Vector3(11.646,.141,.066),INK,"iron")
		board(Vector3(.0,3.19,1.079*s),Vector3(11.601,.136,.092),"9b5d32","woodgrip")
		board(Vector3(.0,3.375,.0),Vector3(11.706,.074,2.13),"ecd9aa","woodgrip")
		for i in [2.17,3.28,4.373]:
			var q=Vector3(s*i,3.8,.0)
			board(q,Vector3(.849,.218,1.178),"696c67","iron")
			board(q+UP*.127,Vector3(.871,.047,1.214),SLATE,"iron")
			for j in range(-4,5):
				board(q+EAST*(j*.079)+UP*.166,Vector3(.039,.038,.973),INK,"iron")
	limit=154.
	for i in range(-4,5):
		for z in [-.954,.954]:
			rod(Vector3(i*1.267,3.473,z),Vector3(i*1.267,3.597,z*.94),.034,INK,"iron")
		board(Vector3(i*1.267,3.314,.0),Vector3(.059,.079,2.152),"865534","woodgrip")

func _pantograph():
	limit=399.
	var base=UP*3.872
	for side in [-1.,1.]:
		board(base+SOUTH*.42*side,Vector3(3.23,.099,.114),INK,"iron")
		for end in [-1.,1.]:
			var pin=base+Vector3(end*1.372,.0,.42*side)
			pole(pin,.386,.079,"a2aaa2","enamel")
			for j in 4:pole(pin+UP*(.054*j-.12),.024,.119,GLAZE,"enamel")
			var foot=base+Vector3(.406*end,.024,.422*side)
			var joint=base+Vector3(1.284*end,.762,.442*side)
			var top=base+Vector3(.137*end,1.459,.444*side)
			rod(foot,joint,.047,"895138","rust")
			rod(joint,top,.041,UNDER,"iron")
			rod(joint-UP*.126-EAST*.161*end,top-UP*.087-EAST*.041*end,.017,UNDER,"iron")
			rod(foot,foot-SOUTH*.844*side,.045,UNDER,"iron")
			rod(joint,joint-SOUTH*.884*side,.042,UNDER,"iron")
			rod(top,top-SOUTH*.888*side,.041,UNDER,"iron")
	for s in [-1.,1.]:
		var center=Vector3(.136*s,5.404,.0)
		board(center,Vector3(.079,.046,1.638),"695544","bronze")
		for end in [-1.,1.]:
			rod(center+SOUTH*.817*end,center+SOUTH*.957*end-UP*.19,.016,METAL)

func _bogie(s):
	limit=297.
	var q=Vector3(3.566*s,.577,.0)
	board(q+UP*.092,Vector3(2.351,.245,1.057),CARBON,"iron")
	for sign in [-1.,1.]:
		var axis_point=q+EAST*sign*.839
		pole(axis_point,1.634,.107,UNDER,"iron",SOUTH)
		for side in [-1.,1.]:
			var hub=axis_point+SOUTH*side*.574
			pole(hub,.154,.328,"5c5c5a","steel",SOUTH)
			pole(hub-SOUTH*.066*side,.045,.354,"6f7472","steel",SOUTH)
			pole(hub+SOUTH*.081*side,.022,.279,CARBON,"iron",SOUTH)
			pole(hub+SOUTH*.102*side,.053,.197,UNDER,"iron",SOUTH)
			var pin=hub+SOUTH*.343*side
			pole(pin,.187,.135,METAL,"iron",SOUTH)
			pole(pin+SOUTH*.117*side,.045,.095,CARBON,"iron",SOUTH)
			rollers.append([pin+SOUTH*.149*side,side])
		var p=q+SOUTH*sign*.905
		board(p,Vector3(2.451,.12,.153),INK,"iron")
		board(p+UP*.178,Vector3(2.352,.11,.164),UNDER,"iron")
		for j in [-.387,.387]:
			pole(p+EAST*j+UP*.091,.34,.128,"302e29","iron")
			for n in 5:pole(p+EAST*j+UP*(n*.056-.028),.027,.144,"6a6053","iron")


func _passengers():
	limit=143.
	var felt=ShaderMaterial.new()
	felt.shader=preload("res://scripts/south_seat.gdshader")
	materials.felt=felt
	for side in [-1.,1.]:
		var z=.784*side
		board(Vector3(.0,1.298,z),Vector3(6.156,.321,.446),BROWN,"woodgrip")
		board(Vector3(.0,1.452,z),Vector3(6.283,.061,.517),CABIN,"woodgrip")
		for j in range(-5,5):
			var x=(j+.5)*.619
			var shade="7d3828" if j%3 else "87392d"
			board(Vector3(x,1.533,z),Vector3(.614,.112,.415),shade,"felt")
			pole(Vector3(x,1.534,z-.209*side),.614,.056,shade,"felt",EAST)
			board(Vector3(x,1.722,z+.161*side),Vector3(.615,.373,.107),shade,"felt",Basis(EAST,.111*side))
			pole(Vector3(x,1.9,z+.18*side),.616,.058,shade,"felt",EAST)
			for y in [1.501,1.565]:
				rod(Vector3(x-.293,y,z-.261*side),Vector3(x+.293,y,z-.261*side),.0055,"cb8a52","cloth")
			for y in [1.673,1.819]:
				pole(Vector3(x,y,z+.109*side),.024,.019,"683a2e","enamel",SOUTH)
		for j in range(-11,12):
			board(Vector3(j*.261,1.319,z-.224*side),Vector3(.189,.176,.018),"7c4a2c","woodgrip")
		# Grab rails, overhead mesh parcels rack and leather loops.
		for end in [-1.,1.]:
			var p=Vector3(end*3.146,1.523,z-side*.253)
			rod(p,p+UP*1.78,.027,BRASS,"bronze","round")
			rod(p+UP*.269,p+UP*.269+SOUTH*.474*side,.028,BRASS,"bronze")
			for y in [-.17,.269,.36,1.443,1.707]:
				pole(p+UP*y,.077,.04,BRASS,"bronze")
			board(Vector3(3.117*end,1.524,z),Vector3(.039,.463,.458),BROWN,"woodgrip")
		var cord=Vector3(.0,3.026,side*.533)
		rod(cord-EAST*4.831,cord+EAST*4.831,.021,BRASS,"bronze","round")
		for j in range(-4,5):
			var x=j*1.081
			rod(Vector3(x,3.033,.534*side),Vector3(x,3.351,.534*side),.022,BRASS,"bronze")
		for j in range(-2,3):
			rod(Vector3(j*1.082,3.087,.547*side),Vector3(j*1.082,3.087,1.04*side),.026,BRASS,"bronze")
		for j in 7:
			rod(Vector3(-3.177,3.087,(.62+j*.058)*side),Vector3(3.177,3.087,(.62+j*.058)*side),.009,GOLD,"bronze")
		for j in range(-6,7):
			var att=cord+EAST*j*.718
			board(att-UP*.083,Vector3(.041,.191,.023),BROWN,"woodgrip")
			pole(att,.049,.044,BROWN,"woodgrip",EAST)
			pole(att-UP*.124,.039,.012,GOLD,"bronze",SOUTH)
			hoop(att-UP*.247,.084,.012,RICE,SOUTH,"enamel")
		# Parcel left wrapped in a patterned cloth, tied with waxed cord.
		var box=Vector3(1.125*side,3.204,.842*side)
		board(box,Vector3(.486,.207,.317),INDIGO if side>0. else RED,"felt")
		for j in [-.138,.138]:
			board(box+EAST*j,Vector3(.013,.213,.326),BRIGHT,"cloth")
		board(box,Vector3(.495,.211,.011),BRIGHT,"cloth")
		for i in [-1.,1.]:
			var p=Vector3(i*4.011,3.204,1.009*side)
			board(p,Vector3(1.437,.216,.028),RICE,"paper")
			var turn_angle=.0 if side<0. else PI
			text("日暮坂    ·    海萤    ·    雾津神社",p-SOUTH*.022*side,.082,INK,turn_angle)
	for i in range(-2,3):
		var p=Vector3(i*2.312,3.249,.0)
		pole(p,.094,.174,GOLD,"bronze")
		oval(p-UP*.073,Vector3(.352,.181,.352),"ffe8b7","light")
		hoop(p-UP*.084,.17,.012,BRASS)
		if i%2==0:lamps.append(lamp(p-UP*.207,.46,3.23,"ffd28e"))
	# A folded evening edition left on the opposite seat.
	var anchor=Vector3(-1.414,1.606,.757)
	var rot=Basis(UP,.211)
	board(anchor,Vector3(.351,.019,.299),RICE,"cloth",rot)
	board(anchor+rot*Vector3(.0,.014,-.101),Vector3(.311,.009,.031),INK,"cloth",rot)
	for j in 9:
		board(anchor+rot*Vector3(.067,.013,-.059+.021*j),Vector3(.162,.009,.007),"6e6655","cloth",rot)
	board(anchor+rot*Vector3(-.101,.013,.021),Vector3(.107,.009,.151),SEA,"cloth",rot)

func _operator(side):
	limit=98.
	var base=Vector3(side*5.723,.0,.0)
	var normal=EAST*side
	board(base+UP*1.489,Vector3(.501,.782,1.639),"5e4935","woodgrip")
	board(base+UP*1.924,Vector3(.564,.091,1.824),CABIN,"woodgrip")
	board(base+UP*1.871-normal*.267,Vector3(.041,.044,1.717),GOLD,"bronze")
	for i in [-.569,.0,.569]:
		var p=base+UP*2.102+SOUTH*i
		if i==.0:
			board(p,Vector3(.256,.239,.477),GLAZE,"enamel")
			for j in [-1.,1.]:
				var dial=p+SOUTH*.115*j-normal*.143
				pole(dial,.076,.101,CARBON,"iron",EAST)
				pole(dial-normal*.036,.034,.091,RICE,"enamel",EAST)
				hoop(dial-normal*.047,.094,.011,GOLD,EAST)
				for n in range(-5,6):
					var heading=n*.42
					var v=UP*cos(heading)+SOUTH*sin(heading)
					rod(dial-normal*.059+v*.066,dial-normal*.059+v*.079,.003,INK,"iron")
				rod(dial-normal*.061,dial-normal*.061+SOUTH*.034*j+UP*.049,.005,RED,"enamel")
		else:
			pole(p-UP*.042,.202,.125,INK,"iron")
			pole(p+UP*.055,.032,.133,BRASS,"bronze")
			pole(p+UP*.101,.084,.054,INK,"iron")
			var tip=p+UP*.141-normal*.154+SOUTH*.053*side
			rod(p+UP*.141,tip,.026,GOLD,"bronze")
			pole(tip+UP*.062,.139,.031,"502b1d","woodgrip")
			sphere(tip+UP*.133,.036,BROWN,"woodgrip")
	# Conductor's folding perch and guard rail.
	pole(Vector3(5.067*side,1.339,-.424*side),.432,.08,UNDER,"iron")
	pole(Vector3(5.067*side,1.566,-.424*side),.094,.212,RED,"felt")
	rod(Vector3(4.842*side,1.141,.0),Vector3(4.842*side,2.759,.0),.022,BRASS,"bronze")
	rod(Vector3(4.842*side,2.759,.0),Vector3(4.842*side,2.759,-1.024*side),.022,BRASS,"bronze")
	rod(Vector3(4.842*side,2.01,.0),Vector3(4.842*side,2.01,-1.024*side),.022,BRASS,"bronze")

func show_service(index):
	if route==index:return
	route=index
	for label in destinations:label.text=TAB[index]

func set_open(amount):
	var shift=smoothstep(.0,1.,amount)
	for leaf in doors:
		leaf[0].position.x=leaf[1]*(DX-1.493*shift)
		leaf[0].position.z=-1.097+.139*smoothstep(.0,.174,amount)

func animate(clock,night,wet,direction):
	if absf(wet-last_wet)>.016:
		glass.set_shader_parameter("wet",wet)
		last_wet=wet
	if wet>.06 or absf(wiper.front().rotation.x+.377)>.001:
		for arm in wiper:arm.rotation.x=-.377+(.5+.5*sin(clock*4.83))*.744*smoothstep(.072,.371,wet)
	if absf(last_light-night)>.017:
		for bulb in lamps:bulb.light_energy=lerpf(.37,1.26,night)
		last_light=night
	for end in headlamps:
		end[0].light_energy=(.42+4.7*night) if end[1]==direction else .0
