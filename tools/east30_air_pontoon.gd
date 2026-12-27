extends "res://tools/east30_air_mesh.gd"
# All local coordinates refer to the dry boarding point 0.708 m above
# the lake. The shore hinge is at z=-94.0 and the gangway extends 14 m.
const DECK=181.708
const STAIN=["997853","ae875e","916d4c","a78058","ae8e6e"]
const EDGE="3c5153"

func timber(center,across,length):
	var count=roundi(length/.214)
	for j in count:
		var a=center+Z*(length*((j+.5)/count-.5))
		var h=rng.randf_range(-.004,.003)
		panel(a+UP*h,X*across*.5,-Z*(.5*length/count-.004),STAIN[rng.randi_range(0,4)],PLANK)
	for s in [-1.,1.]:
		metal_bar(center+X*s*across*.498-Z*length*.5-UP*.142,center+X*s*across*.498+Z*length*.5-UP*.142,.124,.32,EDGE)
		metal_bar(center+Z*s*length*.498-X*across*.5-UP*.12,center+Z*s*length*.498+X*across*.5-UP*.12,.121,.28,WALNUT,PLANK)

func post(a,short=false):
	var h=.186 if short else 1.036
	var b=a+UP*h
	rod(a-UP*1.482,b,.108,EDGE,METAL,11)
	rod(b-UP*.16,b-UP*.048,.11,HAZARD,PAINT,11)
	lathe(b,UP,[[.0,.12],[.056,.123],[.072,.091],[.086,.0]],"cdcbb9",METAL,10)
	ring(a-UP*.471,UP,.113,.024,"946542",ROPE,10,5)

func landing():
	var lane=Vector3(.0,.0,-47.786)
	timber(lane,3.72,92.428)
	for s in [-1.,1.]:
		var side=X*s
		for j in 21:
			var at=side*1.837-Z*(5.761+j*4.308)
			if s<0 and j>=14 and j<=17:continue
			post(at)
			if j<20 and not (s<0 and j==13):
				for h in [.495,.936]:
					var rope=[]
					for t in range(8):
						var u=t/7.
						rope.append(at-Z*u*4.308+UP*(h-.151*sin(PI*u)))
					cord(rope,.024,"967a58" if h<.6 else "baa17e",ROPE,5)
			if j%4==1:beacon(at+UP*1.124,"ffdaa4",.086)
		for j in 15:
			var p=side*1.354-Z*(4.61+j*5.81)-UP*.597
			plate(p,Vector3(.832,.635,4.946),.168,EDGE,TYRE,2)
			for q in [-1.,1.]:
				var band=p+Z*q*1.642
				plate(band,Vector3(.839,.646,.076),.114,STEEL,METAL,2)
		for j in 9:
			var at=side*1.884-Z*(5.761+j*9.81)
			strut(at,at-UP*1.108,.062,SEAL,TYRE)
			ring(at-UP*.551+side*.079,X,.261,.087,SEAL,TYRE,15,6)
	timber(Vector3(.0,.0,-.29),8.24,2.56)
	for s in [-1.,1.]:
		var foot=X*s*3.913+Z*.761
		post(foot,true)
		ring(foot+UP*.328,Z,.129,.023,STEEL,METAL,11,5)
		metal_bar(foot-X*.219*s+UP*.179,foot+X*.219*s+UP*.179,.061,.061,DRY)
		for j in 5:
			var rope_p=foot-X*s*.678
			ring(rope_p+UP*(.017+j*.029),UP,.238-j*.013,.014,"b8986d",ROPE,19,5,.721)
	var gangway=Vector3(.0,.0,-94.)
	var grade=atan2(.898,14.)
	push(gangway,Vector3(grade,.0,.0))
	timber(-Z*7.012,3.71,14.026)
	for s in [-1.,1.]:
		for h in [.461,.942]:
			metal_bar(X*s*1.821+UP*h,X*s*1.821+UP*h-Z*13.976,.043,.045,DRY)
		for j in 6:
			var a=X*s*1.822-Z*2.794*j
			strut(a-UP*.186,a+UP*.945,.041,EDGE,METAL,8)
	for j in 34:
		var base=-Z*(.356+j*.398)+UP*.022
		metal_bar(base-X*1.544,base+X*1.544,.086,.032,"524838",PLANK)
	pop()
	# Taper the boardwalk into the sloping bank. The hidden end lies
	# below the DEM on both sides, avoiding a step at the west railing.
	push(Vector3(.0,.898,-108.),Vector3(-.073,.0,.0))
	timber(-Z*.838,3.71,1.674)
	pop()
	var door=Vector3(.0,.0,-71.)
	timber(door-X*7.275,10.83,15.858)
	for x in [-3.19,-7.59,-12.231]:
		for s in [-1.,1.]:post(door+X*x+Z*s*7.726)
		plate(door+X*x-UP*.51,Vector3(1.818,.689,15.43),.241,EDGE,TYRE,3)
	for s in [-1.,1.]:
		for h in [.441,.993]:
			metal_bar(door-X*12.366+UP*h+Z*s*7.743,door-X*1.814+UP*h+Z*s*7.743,.057,.07,WALNUT,PLANK)
	metal_bar(door-X*12.36+UP*.991-Z*7.725,door-X*12.36+UP*.991+Z*7.725,.057,.07,WALNUT,PLANK)

func cabin():
	# Timber-clad dispatch room with an open bank of public counters.
	var c=Vector3(-8.,.0,-71.)
	for s in [-1.,1.]:
		var g=Z*6.16*s
		var side=X*s
		var flank=c+g-X*.513
		panel(flank+UP*1.581,X*2.763,UP*1.581,"9c7043",PLANK)
		for j in 19:
			var p=flank+X*(j-9.)*.299
			metal_bar(p,p+UP*3.19,.051,.058,WALNUT,PLANK)
		var roof_center=c+UP*4.21-X*.063
		var eave=c+side*4.227+UP*2.994
		panel((roof_center+eave)*.5,(roof_center-eave)*.5,Z*6.914,"56696d",ROOF)
		for j in range(-18,19):
			var z=Z*j*.381
			strut(roof_center+z,eave+z,.029,"8c9890",METAL,6)
		strut(eave-Z*6.906,eave+Z*6.906,.084,"878677",METAL,9)
		for j in [-1.,1.]:
			var offset=Z*j*6.893-UP*.06
			metal_bar(roof_center+offset,eave+offset,.12,.249,"eee3cc",PLANK)
			metal_bar(c+offset+side*3.892,c+offset+side*3.892+UP*3.071,.168,.168,BROWN,PLANK)
		for z in [4.508,6.136]:
			var a=c+X*3.217+Z*z*s
			metal_bar(a,a+UP*3.231,.154,.149,"83573c",PLANK)
			lantern(a+UP*2.046,X)
		var counter=c+X*1.714+Z*s*2.681
		plate(counter+UP*.461,Vector3(1.186,.923,3.319),.092,"916744",PLANK)
		plate(counter+UP*.964,Vector3(1.309,.085,3.521),.043,"af8851",PLANK)
		frame(counter+X*.603+UP*.555,Z,UP,Vector2(2.766,.467),.084,.037,NAVY,PAINT)
		for v in [-1.,1.]:
			var z=v*1.501
			strut(counter+Z*z+X*.543+UP*.974,counter+Z*z+X*.543+UP*2.519,.033,"897962",METAL)
		frame(counter+X*.586+UP*2.504,Z,UP,Vector2(3.233,.507),.112,.029,MOSS,PAINT)
	cord([c+UP*4.226-Z*6.977,c+UP*4.226+Z*6.977],.094,"777e72",METAL)
	panel(c-X*3.269+UP*1.674,Z*6.166,UP*1.674,BROWN,PLANK)
	panel(c-X*1.824+UP*1.771,Z*6.16,UP*1.128,"758a8a",GLASS)
	for h in [.648,1.961,2.839]:
		metal_bar(c-X*1.815+UP*h-Z*6.151,c-X*1.815+UP*h+Z*6.151,.085,.081,OFFWHITE)
	for j in range(-6,7):metal_bar(c-X*1.815+Z*j,c-X*1.815+Z*j+UP*3.533,.127,.127,BROWN,PLANK)
	frame(c+X*4.151+UP*2.682,Z,UP,Vector2(7.451,.601),.126,.066,"624031",PLANK)
	lifebelt(c+X*3.437+UP*1.132+Z*6.091,X)
	lifebelt(Vector3(1.933,.967,-29.),X)
	lifebelt(Vector3(-1.944,.967,-14.382),X)

func build():
	landing()
	cabin()
	piece("pier")
	for color in ["ed6535","62b889"]:
		lathe(O,UP,[[-.221,.089],[-.146,.294],[.0,.352],[.168,.316],[.293,.118],[.399,.069]],color,PAINT,15)
		ring(UP*.136,UP,.321,.018,OFFWHITE,PAINT,13,6)
		rod(UP*.314,UP*.786,.047,"ceccc0",METAL,9)
		beacon(UP*.713,color,.157)
		piece("port" if color=="ed6535" else "starboard")
	return data
