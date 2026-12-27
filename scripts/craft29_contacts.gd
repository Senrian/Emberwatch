extends RefCounted
# Contact coordinates are in the bench assembly's authored rest pose.
# Transform with the actual moving mesh, including its eccentric pivot.
# The two points correspond to the working hand and the steadying hand.
enum Grip { REST, BRACE, POWER, PINCH, PRESS, SHAFT, HANDLE, PIN }
const JOINTS={
	# Saddle stitching, grist mill, planisphere and drying rack.
	1:[Grip.PINCH,Vector3(-.151,.074,.139),Vector3(-.264,.029,-.025)],
	2:[Grip.SHAFT,Vector3(.063,.262,0),Vector3(-.241,.055,.048)],
	3:[Grip.PINCH,Vector3(.087,.088,-.083),Vector3(-.257,.004,.128)],
	4:[Grip.HANDLE,Vector3(-.285,.074,.099),Vector3(-.383,.043,-.089)],
	5:[Grip.PINCH,Vector3(-.095,.071,.194),Vector3(-.152,.041,-.009)],
	6:[Grip.BRACE,Vector3(.074,.183,.052),Vector3(-.167,.166,-.071)],
	7:[Grip.PINCH,Vector3(-.136,.108,.201),Vector3(-.226,.036,-.027)],
	8:[Grip.PINCH,Vector3(.091,.074,.023),Vector3(-.242,.064,.049)],
	9:[Grip.HANDLE,Vector3(.022,.284,.154),Vector3(-.16,.067,.095)],
	10:[Grip.POWER,Vector3(-.108,.155,0),Vector3(-.282,.079,.036)],
	11:[Grip.POWER,Vector3(.067,.251,-.012),Vector3(-.194,.184,.088)],
	12:[Grip.SHAFT,Vector3(.052,.281,-.066),Vector3(-.278,.132,.017)],
	13:[Grip.PRESS,Vector3(.168,.084,.163),Vector3(-.152,.026,.023)],
	14:[Grip.PINCH,Vector3(-.203,.049,.162),Vector3(-.211,.151,-.046)],
	15:[Grip.PINCH,Vector3(-.095,.071,.194),Vector3(-.161,.052,.019)],
	16:[Grip.HANDLE,Vector3(-.037,.283,.138),Vector3(-.226,.122,.021)],
	17:[Grip.PINCH,Vector3(-.113,.065,0),Vector3(-.298,.053,.017)],
	18:[Grip.SHAFT,Vector3(-.161,.19,.081),Vector3(-.245,.043,.036)],
	19:[Grip.PINCH,Vector3(-.183,.069,.133),Vector3(-.251,.059,-.058)],
	20:[Grip.POWER,Vector3(.293,.149,.013),Vector3(-.264,.167,.038)],
	21:[Grip.SHAFT,Vector3(.095,.269,.045),Vector3(-.143,.177,.035)],
	22:[Grip.HANDLE,Vector3(-.023,.158,.071),Vector3(-.21,.043,.035)],
	23:[Grip.POWER,Vector3(.239,.062,.062),Vector3(-.24,.062,.043)],
	24:[Grip.PINCH,Vector3(-.034,.048,-.041),Vector3(-.228,.049,.119)],
	25:[Grip.PINCH,Vector3(.044,.133,.024),Vector3(-.119,.032,.012)],
	26:[Grip.HANDLE,Vector3(-.285,.074,.099),Vector3(-.384,.041,-.096)],
	27:[Grip.POWER,Vector3(.099,.216,.019),Vector3(-.183,.216,.019)],
	28:[Grip.POWER,Vector3(.252,.08,0),Vector3(-.221,.102,.024)],
	29:[Grip.HANDLE,Vector3(-.035,.323,.149),Vector3(-.21,.041,.074)],
	30:[Grip.HANDLE,Vector3(-.193,.248,.09),Vector3(-.221,.134,-.023)],
	31:[Grip.PINCH,Vector3(-.177,.067,.179),Vector3(-.21,.116,-.033)],
	32:[Grip.PINCH,Vector3(-.127,.192,.017),Vector3(-.215,.184,.035)],
	33:[Grip.HANDLE,Vector3(-.032,.201,.139),Vector3(-.231,.143,.047)],
	34:[Grip.PINCH,Vector3(-.02,.117,.164),Vector3(-.254,.028,.067)],
	35:[Grip.SHAFT,Vector3(.092,.183,.021),Vector3(-.221,.11,-.026)],
	36:[Grip.HANDLE,Vector3(-.011,.274,.145),Vector3(-.312,.216,.062)],
	37:[Grip.PIN,Vector3(.059,.226,.034),Vector3(-.203,.049,.017)],
	38:[Grip.PINCH,Vector3(.093,.047,.032),Vector3(-.251,.01,-.047)],
	39:[Grip.POWER,Vector3(-.3,.086,-.044),Vector3(-.247,.003,.171)],
	40:[Grip.POWER,Vector3(.099,.216,.019),Vector3(-.183,.216,.019)],
	41:[Grip.SHAFT,Vector3(.02,.333,-.032),Vector3(-.201,.224,-.032)],
	42:[Grip.SHAFT,Vector3(-.262,.211,.001),Vector3(-.317,.093,.133)],
	43:[Grip.HANDLE,Vector3(0,.124,.136),Vector3(-.246,.057,.041)],
	44:[Grip.POWER,Vector3(-.077,.277,0),Vector3(-.267,.092,.012)],
	45:[Grip.BRACE,Vector3(.074,.183,.052),Vector3(-.177,.17,-.065)],
	46:[Grip.HANDLE,Vector3(.022,.284,.154),Vector3(-.163,.059,.102)],
	47:[Grip.PINCH,Vector3(.141,.188,.084),Vector3(-.229,.206,.014)],
	48:[Grip.POWER,Vector3(.239,.036,-.054),Vector3(-.223,.128,-.029)],
	49:[Grip.PINCH,Vector3(-.1295,.07,.0037),Vector3(-.262,.057,.027)],
	50:[Grip.SHAFT,Vector3(.092,.183,.021),Vector3(-.222,.119,-.031)],
	51:[Grip.PINCH,Vector3(-.194,.1,.0),Vector3(-.274,.036,.044)],
	52:[Grip.HANDLE,Vector3(-.285,.074,.093),Vector3(-.384,.044,-.101)],
	53:[Grip.HANDLE,Vector3(.0,.17,.142),Vector3(-.206,.113,.056)],
	54:[Grip.PINCH,Vector3(-.159,.156,.102),Vector3(-.234,.159,-.027)],
	55:[Grip.POWER,Vector3(.242,.048,.0),Vector3(-.186,.126,.018)],
	56:[Grip.HANDLE,Vector3(.0,.226,.142),Vector3(-.199,.163,.049)],
	57:[Grip.POWER,Vector3(-.277,.154,.141),Vector3(-.281,.059,-.044)],
	101:[Grip.HANDLE,Vector3(-.034,.253,.146),Vector3(-.236,.174,.039)],
	102:[Grip.PINCH,Vector3(-.092,.055,.181),Vector3(-.17,.171,-.013)],
	103:[Grip.PIN,Vector3(.061,.246,.021),Vector3(-.216,.119,.022)]
}
const CONTACT={
	Grip.REST:Vector3(0,-.039,-.111),
	Grip.BRACE:Vector3(-.011,-.031,-.179),
	Grip.POWER:Vector3(.0,-.031,-.101),
	Grip.PINCH:Vector3(-.022,-.066,-.119),
	Grip.PRESS:Vector3(-.024,-.019,-.186),
	Grip.SHAFT:Vector3(.0,-.034,-.097),
	Grip.HANDLE:Vector3(.0,-.035,-.096),
	Grip.PIN:Vector3(-.021,-.066,-.117)
}

static func plan(id):
	var pair=JOINTS.get(id)
	if pair==null:return []
	var both=id in [6,23,27,40,45]
	var left=Grip.POWER if id in [23,27,36,40] else Grip.BRACE
	if id in [12,13,17,25,30,34,35,42,50,54]:left=Grip.PRESS
	var lever=id in [9,16,29,33,36,43,46,53,56,101]
	var hold=Grip.POWER if lever else pair[0]
	var point=pair[1]+Vector3.RIGHT*.138 if lever else pair[1]
	return [
		hand(1,hold,point,id!=13),
		hand(-1,left,pair[2],both)
	]

static func hand(side,kind,anchor,moving):
	var pose=kind
	var roll=.0
	var pitch=.302
	var yaw=.397
	match kind:
		Grip.HANDLE:
			pose=Grip.POWER
			yaw=.881
			pitch=.383
		Grip.SHAFT:
			pose=Grip.POWER
			roll=1.194
			pitch=.484
		Grip.PIN:
			pose=Grip.PINCH
			pitch=.64
		Grip.PINCH:pitch=.405
		Grip.PRESS:pitch=.522
		Grip.BRACE:pitch=.278
	var tip=CONTACT[kind]*Vector3(side,1,1)
	return {"side":side,"anchor":anchor,"moving":moving,"pose":pose-1,"kind":kind,"tip":tip,"yaw":yaw,"pitch":pitch,"roll":roll}
