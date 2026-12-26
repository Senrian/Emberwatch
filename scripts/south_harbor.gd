extends "res://scripts/south_coast.gd"

# A vermilion footbridge and a long ramp descend from the fishmongers'
# lane to the tidal hamlet. Heights are on the same datum as the ocean.
const Reserve=preload("res://scripts/south_reserve.gd")
const WALK=Reserve.APPROACH
const SEA_LEVEL=-8.
const DECK=-5.688
const Z=2694.
const WINCH=Vector3(82.63,DECK,2697.551)
const LIGHTHOUSE=Vector3(139.036,DECK,2694.)
const PLANK="ab7746"
const TEAK="9e6340"
const WEATHERED="857460"
const OXIDE="893f2c"
const ROPE="c2a47e"
const KNOT="8d7658"
var land
var sea_lights=[]
var spool
var catch_bin
var pot
var rope0
var sensor
var beacon
var post_tip
var cargo
var angle=.0
var last_sun=-1.
var anchors=[]
var trap_height=.0
var path=[]

func _init(parent,kit,world):
	super(parent,kit)
	random.seed=492181
	land=world
	for p in WALK:
		if world.places.has_method("footprint"):world.places.footprint(p,5.)
	_footway()
	_jetty()
	_arc()
	_landing()
	_lift()
	_boathouse()
	flush()
	land=null

func _footway():
	# Round the joins over 2.8 m on each side. The continuous collision
	# surface can be sprinted in either direction without needing a jump.
	path=[WALK[0]]
	for i in range(1,WALK.size()-1):
		var first=WALK[i].move_toward(WALK[i-1],2.821)
		var last=WALK[i].move_toward(WALK[i+1],2.821)
		path.append(first)
		for j in range(1,5):
			var t=float(j)/4.
			path.append(first.lerp(WALK[i],t).lerp(WALK[i].lerp(last,t),t))
	path.append(WALK.back()-SOUTH*3.844)
	limit=317.
	var tick=0.
	var next_post=.012
	var previous=Vector3.ZERO
	for i in path.size()-1:
		var a=path[i]
		var b=path[i+1]
		var v=b-a
		var axis0=v.normalized()
		var side=Vector3(axis0.z,.0,-axis0.x).normalized()
		var slope=axis0.cross(side).normalized()
		var width=3.883
		var length=v.length()
		var steep=absf(axis0.y)>.166
		var overhang=.174 if length<4. else .083
		var start=a-axis0*overhang
		var finish=b+axis0*overhang
		beam(start-UP*.164,finish-UP*.164,width,.267,"896344","timber")
		physical_ramp(start,finish,width-.011)
		var count=ceili(length/(.433 if steep else .321))
		for k0 in count:
			var mid=a.lerp(b,(k0+.5)/count)
			var tint=[WEATHERED,"986946","a37351","9b7856","a58762"][posmod(k0,5)]
			if steep:
				var depth=sqrt(v.x*v.x+v.z*v.z)/count
				var horizontal=Vector3(axis0.x,.0,axis0.z).normalized()
				var orient=Basis(side,UP,horizontal)
				board(mid-UP*.101,Vector3(width+.046,.201,depth+.014),tint,"timber",orient)
				board(mid+horizontal*(depth*.446)-UP*.014,Vector3(width+.053,.041,.052),STONE,"wall",orient)
			else:
				board(mid-slope*.043,Vector3(width,.092,length/count-.009),tint,"timber",Basis(side,slope,axis0))
		# Braced handrails leave a clear three-metre passage. The pier
		# widens near the gangway for passing and loading traps.
		for sign0 in [-1.,1.]:
			var start_pos=start+side*sign0*1.852
			var end_pos=finish+side*sign0*1.852
			for h in [.127,.474,.997]:
				var wood=CEDAR if h<.9 else OAK
				beam(start_pos+UP*h,end_pos+UP*h,.116,.092,wood,"timber")
			if a.z<2669.:
				collider((start_pos+end_pos)*.5+UP*.494,Vector3(.086,(end_pos-start_pos).length(),.989),frame(v,UP))
			if a.z>2669.:
				collider((start_pos+end_pos)*.5+UP*.511,Vector3(.086,(end_pos-start_pos).length(),1.022),frame(v,UP))
		var n=maxi(1,roundi(length/3.214))
		for j in n:
			var point=a.lerp(b,float(j)/n)
			tick+=1.
			var gap=point.distance_to(previous)
			if gap<1.589:continue
			previous=point
			for s in [-1.,1.]:
				var place=point+side*s*1.847
				var ground=land.height(place.x,place.z)
				var low=maxf(ground-.469,SEA_LEVEL-4.4)
				var length_post=maxf(1.309,place.y-low+1.069)
				var head=place+UP*1.073
				if point.z>2665.:
					pole(head-UP*length_post*.5,length_post,.143,BEAM,"timber")
					pole(place-UP*1.322,.376,.156,INK,"iron")
				else:
					board(head-UP*length_post*.5,Vector3(.184,length_post,.186),BEAM,"timber")
				board(head,Vector3(.231,.093,.227),INK,"iron")
				board(place+UP*.172,Vector3(.203,.076,.211),GOLD,"bronze")
				if fposmod(tick,4.)<.99 and (s<.0 or point.z>2663.):
					way_lamp(head,point.z>2663.)
				if length_post>2.73:
					strip(place-UP*1.417,point-UP*.178,.131,CEDAR,"timber")
		if world_has_footprints():
			for j in ceili(length/4.):
				land.places.footprint(a.move_toward(b,j*4.),3.116)
	# Two lean-to shelters frame the sea at the crest.
	path.append(WALK.back())
	var arch=Vector3(115.,11.62,2626.)
	for i in [-1.,1.]:
		var p=arch+Vector3(i*1.639,.0,i*1.217)
		pole(p+UP*1.496,3.643,.108,BEAM,"timber")
		rod(p+UP*3.046,p+UP*3.811,.051,SLATE)
		rod(p+UP*3.648,p+UP*3.648-EAST*.844*i,.039,BEAM,"timber")
		cloth(p+Vector3(-.422*i,2.767,.009),.819,1.702,INDIGO if i>0. else VERMILION)
	arch=Vector3(135.96,9.04,2590.33)
	var plaque=arch+Vector3(2.661,1.224,.0)
	post(arch+EAST*2.66,2.194,.133,BEAM)
	board(plaque,Vector3(1.737,.582,.097),SEA,"trim")
	text("渔 港    /    120 m",plaque-SOUTH*.064,.153,RICE,PI)

func world_has_footprints():
	return land.places.has_method("footprint")

func way_lamp(p,marine=false):
	board(p+UP*.183,Vector3(.213,.297,.219),SUN,"lamp")
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			board(p+Vector3(sx*.106,.184,sz*.104),Vector3(.024,.334,.027),INK,"iron")
	board(p+UP*.353,Vector3(.294,.077,.291),INK,"iron")
	pole(p+UP*.407,.053,.047,GOLD,"bronze")
	if marine or posmod(roundi(p.z),3)==0:
		lamp(p+UP*.366,.591,3.892,"ffbb7e")

func _jetty():
	limit=327.
	var p=Vector3(82.,DECK,Z)
	board(p-UP*.241,Vector3(27.231,.471,7.893),BEAM,"timber")
	collider(p-UP*1.191,Vector3(27.213,2.387,7.891))
	collider(Vector3(87.,DECK-1.496,2680.379),Vector3(3.851,2.903,23.411))
	for j in range(-38,39):
		var q=p+EAST*j*.354
		var tint=[PLANK,WEATHERED,"92765b","a68059","895f43"][posmod(j,5)]
		board(q-UP*.047,Vector3(.347,.092,7.917),tint,"timber")
		for z in [-3.537,-1.861,1.873,3.531]:
			pole(q+SOUTH*z,.014,.017,INK,"iron",UP,"pipe")
	for sign0 in [-1.,1.]:
		var edge=p+SOUTH*sign0*3.973
		for j in range(-5,6):
			if sign0<.0 and absf(j*2.581-5.)<2.13:continue
			var q=edge+EAST*j*2.581
			pole(q-UP*2.743,6.826,.184,BEAM,"timber")
			pole(q+UP*.562,.101,.207,INK,"iron")
			pole(q+UP*.613,.033,.214,GOLD,"bronze")
			for y in [.21,.258,.307,.356]:
				hoop(q+UP*y,.187,.024,KNOT)
			if j%3==1:way_lamp(q+UP*.684,true)
			if abs(j)%2==0:
				var tire=q-UP*.473+SOUTH*.187*sign0
				hoop(tire,.317,.113,INK,SOUTH,"cloth")
				rod(q+UP*.297,tire+UP*.311,.024,ROPE,"cloth")
		for j in range(-5,5):
			if sign0<.0 and j in [1,2]:continue
			var u=edge+EAST*j*2.581
			var v=u+EAST*2.581
			if sign0>.0 and j in [-1,0,1]:continue
			if sign0<.0 and j in [-2,-1]:continue
			_cable(u+UP*.343,v+UP*.343,.127,.027)
			collider(u.lerp(v,.5)+UP*.231,Vector3(2.523,.459,.121))
	# Protective rope continues down to the low boarding step.
	var gang=Vector3(78.62,DECK,2687.416)
	block(gang-UP*.928,Vector3(3.667,1.846,5.437),BEAM,"timber")
	for i in 15:
		board(gang+SOUTH*(i*.351-2.457)-UP*.014,Vector3(3.721,.048,.343),OAK if i%3 else PLANK,"timber")
	for s in [-1.,1.]:
		var q=gang+EAST*1.854*s-SOUTH*2.492
		pole(q-UP*2.677,6.821,.129,BEAM,"timber")
		pole(q+UP*.516,.167,.132,INK,"iron")
		hoop(q+UP*.44,.134,.024,ROPE)
	anchors=[gang+EAST*1.864-SOUTH*2.492,gang+EAST*1.864+SOUTH*2.362]

func _cable(a,b,dip,r):
	var last=a
	for i in 7:
		var t=(i+1.)/7.
		var q=a.lerp(b,t)-UP*(4.*t*(1.-t)*dip)
		rod(last,q,r,KNOT,"cloth")
		last=q

func _arc():
	var x0=95.36
	var x1=131.447
	var n=38
	var prev=Vector3(x0,DECK,Z)
	limit=542.
	for i in n:
		var t=(i+1.)/n
		var y=DECK+3.376*4.*t*(1.-t)
		var q=Vector3(lerpf(x0,x1,t),y,Z)
		var mid=prev.lerp(q,.5)
		var d=q-prev
		var length=d.length()
		var end=d.normalized()*.031
		beam(prev-UP*.203-end,q-UP*.203+end,3.731,.393,TEAK,"timber")
		physical_ramp(prev-end,q+end,3.661)
		var bevel=frame(d,UP)
		for j in 4:
			var u=prev.lerp(q,(j+.5)*.25)
			board(u-UP*.026,Vector3(3.733,length*.25-.005,.059),[PLANK,"aa7749",OAK,TEAK][(j+i)%4],"timber",bevel)
		for s in [-1.,1.]:
			var edge=SOUTH*s*1.819
			var a=prev+edge
			var b=q+edge
			for h in [-.827,-.302,.081,.419,.996]:
				var thickness=.178 if h<.0 else .092
				beam(a+UP*h-end,b+UP*h+end,.138,thickness,VERMILION if h!=.996 else "a03120","trim")
			beam(a+UP*1.066-end,b+UP*1.066+end,.133,.053,OAK,"trim")
			board(a+UP*.531,Vector3(.104,1.113,.126),VERMILION,"trim")
			board(a-UP*.549,Vector3(.099,.665,.121),VERMILION,"trim")
			collider(mid+edge+UP*.552,Vector3(.106,length+.067,1.102),bevel)
			if i%5==0 or i==n-1:
				pole(a+UP*.507,1.672,.134,VERMILION,"trim")
				pole(a+UP*1.311,.132,.141,INK,"iron")
				sphere(a+UP*1.428,.093,GOLD)
				if i%10==0:lamp(a+UP*.876,.883,4.74,"ffcd89")
			if i%9==1:
				var support=a-UP*1.172
				var bottom=Vector3(support.x,-12.931,support.z)
				pole(support.lerp(bottom,.5),support.distance_to(bottom),.219,VERMILION,"timber")
				pole(support,.621,.221,GOLD,"bronze")
				for j in [-1.,1.]:
					strip(support-UP*1.416,support+EAST*j*2.366+UP*.606,.216,VERMILION,"timber")
				collider(Vector3(a.x,SEA_LEVEL+.593,a.z),Vector3(.541,3.214,.543))
		prev=q

func _landing():
	limit=471.
	var p=LIGHTHOUSE
	board(p-UP*.237,Vector3(15.26,.476,9.326),STONE,"block")
	collider(p-UP*1.536,Vector3(15.339,3.063,9.343))
	for j in range(-10,11):
		board(p+EAST*.723*j-UP*.042,Vector3(.716,.089,9.282),"a69279","stone")
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var point=p+Vector3(sx*6.797,.0,sz*4.449)
			pole(point-UP*3.467,7.774,.237,BEAM,"timber")
			pole(point+UP*.179,.196,.264,GOLD,"bronze")
			lantern_stone(point-UP*.037,1.16)
		for j in range(-2,3):
			var q=p+Vector3(3.311*j,.0,4.575*sx)
			pole(q-UP*3.711,8.326,.189,BEAM,"timber")
			if j<2:
				var end=q+EAST*3.311
				_cable(q+UP*.327,end+UP*.327,.16,.023)
	var focus=p+Vector3(2.117,.0,-.971)
	# Open-sided viewing pavilion. The brass signal lamp is operable.
	gable(focus+UP*3.438,7.871,3.202,1.338,SHINGLE,VERMILION,true)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var q=focus+Vector3(sx*2.881,.0,sz*2.491)
			post(q,3.217,.257,VERMILION)
			collider(q+UP*1.637,Vector3(.261,3.276,.263))
			strip(q+UP*2.389,q+UP*3.146-EAST*.766*sx,.129,VERMILION,"trim")
			strip(q+UP*2.394,q+UP*3.124-SOUTH*.743*sz,.146,VERMILION,"trim")
			lampion(q+Vector3(-.633*sx,2.617,-.319*sz),.822)
		var rail=focus+EAST*2.843*sx
		board(rail+UP*3.133,Vector3(.211,.202,6.052),VERMILION,"timber")
		board(focus+SOUTH*2.413*sx+UP*3.133,Vector3(7.526,.201,.228),VERMILION,"timber")
		if sx>0.:
			block(rail+UP*.466,Vector3(.716,.133,3.743),PLANK,"timber")
			for sz in [-1.,1.]:board(rail+UP*.244+SOUTH*1.611*sz,Vector3(.538,.426,.114),BEAM,"timber")
	board(focus+UP*3.197,Vector3(6.171,.131,5.264),PLANK,"timber")
	lamp(focus+UP*2.733,1.027,5.936,"ffc98a")
	var post0=p+Vector3(-.273,.0,1.144)
	post_tip=post0
	pole(post0+UP*.7,1.414,.118,BEAM,"timber")
	collider(post0+UP*.891,Vector3(.361,1.782,.361))
	pole(post0+UP*1.271,.204,.326,BRASS,"bronze")
	pole(post0+UP*1.39,.055,.287,INK,"iron")
	var dome=post0+UP*1.646
	for j in 6:
		var v=axis(j*PI/3.)*.227
		rod(dome+v-UP*.293,dome+v+UP*.241,.019,BRASS,"bronze")
	pole(dome+UP*.294,.123,.297,GOLD,"bronze")
	turn(dome,[[.287,.271],[.253,.358],[.077,.456],[.036,.463],[.0,.481]],SLATE,"iron")
	sphere(dome+UP*.504,.041,GOLD)
	sensor=fixture(root,dome,Vector3(.393,.466,.392),k.uniform("fbc864",.11,.422,1.873),.0,.59,"round")
	beacon=lamp(dome+UP*.151,1.956,6.207,"ffad42")
	sea_lights.append(beacon)
	var sea_gate=Vector3(149.943,-8.376,2706.347)
	torii(sea_gate,10.153)
	for sign0 in [-1.,1.]:
		pole(sea_gate+EAST*3.521*sign0-UP*2.137,5.837,.623,INK,"iron")
		pole(sea_gate+EAST*3.521*sign0+UP*.621,.347,.653,"906339","bronze")

func _lift():
	limit=131.
	var p=WINCH
	var pivot0=p+UP*.737
	block(p+UP*.119,Vector3(1.723,.236,.791),SLATE,"iron")
	for s in [-1.,1.]:
		var foot=p+EAST*.461*s
		board(foot+UP*.484,Vector3(.107,.746,.492),OXIDE,"rust")
		pole(foot+UP*.719,.148,.151,BRASS,"bronze",EAST)
		for z in [-.267,.267]:
			pole(foot+UP*.243+SOUTH*z,.056,.051,BRASS,"bronze",UP,"pipe")
	spool=pivot(pivot0,"HaulingDrum")
	for j in range(-6,7):
		fixture(spool,EAST*j*.058,Vector3(.461,.057,.461),KNOT,.0,.614,"round",Basis(SOUTH,PI*.5))
	for s in [-1.,1.]:
		fixture(spool,EAST*.408*s,Vector3(.594,.059,.594),OXIDE,.295,.557,"round",Basis(SOUTH,PI*.5))
		fixture(spool,EAST*.534*s,Vector3(.106,.244,.106),INK,.461,.352,"round",Basis(SOUTH,PI*.5))
	fixture(spool,Vector3(.67,.164,.0),Vector3(.044,.371,.061),SLATE)
	fixture(spool,Vector3(.773,.327,.0),Vector3(.234,.051,.058),GOLD)
	fixture(spool,Vector3(.866,.329,.0),Vector3(.069,.191,.069),BEAM,.213,.629,"round",Basis(SOUTH,PI*.5))
	collider(p+UP*.531,Vector3(1.376,1.011,.551))
	var end=p+Vector3(.0,2.037,1.486)
	for s in [-1.,1.]:
		var anchor=p+EAST*.719*s+SOUTH*.119
		rod(anchor,end+EAST*.089*s,.074,OXIDE,"rust")
		rod(anchor,p+UP*1.761+EAST*.637*s,.069,OXIDE,"rust")
		rod(p+UP*1.761+EAST*.637*s,end+EAST*.089*s,.063,OXIDE,"rust")
	pole(end,.261,.161,SLATE,"iron",EAST)
	pole(end,.309,.084,BRASS,"bronze",EAST)
	rod(pivot0+UP*.196,end+UP*.161,.019,KNOT,"cloth")
	rope0=fixture(root,end,Vector3(.037,1.,.037),KNOT,.0,.719,"pipe")
	anchor_point=end+SOUTH*.137
	trap_height=SEA_LEVEL-.869
	# Slatted lobster pot. The catch is visible as soon as the drum lifts
	# the basket past the waterline, before it reaches the player's hands.
	catch_bin=pivot(ZERO,"TidePot")
	var mesh=preload("res://scripts/south_craft.gd").new(catch_bin,k)
	for side in [-1.,1.]:
		mesh.hoop(EAST*.551*side,.417,.028,KNOT,EAST,"cloth")
		for i in range(8):
			var dir=Vector3(.0,sin(i*PI/4.),cos(i*PI/4.))
			mesh.rod(EAST*.55*side+dir*.42,EAST*.55*side+dir*.047,.009,BEAM,"cloth")
	for i in range(17):
		var v=Vector3(.0,sin(i*TAU/17.),cos(i*TAU/17.))
		mesh.rod(v*.417-EAST*.55,v*.417+EAST*.55,.017,TEAK,"trim")
	for i in range(-3,4):
		mesh.hoop(EAST*.137*i,.419,.013,INK,EAST,"cloth")
	for sign0 in [-1.,1.]:
		mesh.rod(EAST*.471*sign0+UP*.418,UP*.754,.016,KNOT,"cloth")
		mesh.sphere(EAST*.42*sign0+Vector3(.0,.09,.397),.081,"bf5628","enamel")
	mesh.flush()
	cargo=pivot(ZERO,"LandedCatch")
	for j in range(4):
		var point=Vector3(.08*signf(j-1.5),-.164+.04*j,.096*j-.143)
		fixture(cargo,point,Vector3(.686,.124,.164),"8caeaf",.336,.341,"ball",Basis(UP,-.176+.073*j))
		fixture(cargo,point+EAST*.347,Vector3(.119,.129,.035),SLATE,.199,.431,"cone",Basis(SOUTH,PI*.5))

var anchor_point

func _boathouse():
	limit=133.
	var p=Vector3(71.926,DECK,Z)
	var roof=p+UP*3.681
	gable(roof,8.616,4.137,1.56,SHINGLE,BEAM)
	for sign0 in [-1.,1.]:
		for d in [-1.,1.]:
			var q=p+Vector3(sign0*3.134,.0,d*3.411)
			post(q,3.486,.241,BEAM)
			collider(q+UP*1.717,Vector3(.244,3.461,.244))
		board(p+Vector3(3.116*sign0,3.271,.0),Vector3(.191,.229,7.26),BEAM,"timber")
		board(p+Vector3(.0,3.271,3.397*sign0),Vector3(7.915,.229,.212),BEAM,"timber")
		block(p+Vector3(.0,.531,3.397*sign0),Vector3(6.469,1.009,.212),CEDAR,"timber")
		board(p+Vector3(.0,1.082,3.397*sign0),Vector3(6.669,.136,.266),OAK,"trim")
		shoji(p+Vector3(.0,2.176,3.397*sign0),6.203,2.119,11,4,BEAM,"glass")
		collider(p+Vector3(.0,2.176,3.397*sign0),Vector3(6.207,2.111,.075))
		var q=p+Vector3(2.631,2.554,2.779*sign0)
		rod(q,q+UP*.963,.013,INK)
		lampion(q,1.137,true)
		text("潮",q+EAST*.282,.22,INK,PI*.5)
	block(p+Vector3(-3.229,1.639,.0),Vector3(.166,3.339,6.895),BEAM,"timber")
	board(p+Vector3(-3.134,1.543,.0),Vector3(.061,2.889,6.581),OAK,"timber")
	for y in range(4):
		board(p+Vector3(-3.019,.397+y*.76,.0),Vector3(.19,.117,6.583),CEDAR,"timber")
	for sign0 in [-1.,1.]:
		var cot=p+Vector3(-1.379,.427,2.341*sign0)
		block(cot,Vector3(2.421,.141,1.137),CEDAR,"timber")
		board(cot+UP*.124,Vector3(2.361,.173,1.069),SAKE,"cloth")
		oval(cot+Vector3(-.838,.283,.0),Vector3(.599,.226,.881),RICE,"cloth")
		for sx in [-1.,1.]:
			for sz in [-1.,1.]:
				board(cot+Vector3(sx*1.038,-.176,.476*sz),Vector3(.116,.437,.147),BEAM,"trim")
		board(cot+Vector3(.239,.217,.0),Vector3(1.762,.084,1.127),INDIGO,"cloth")
		for x in [-.413,-.357,.619,.681]:
			board(cot+Vector3(x,.267,.0),Vector3(.026,.009,1.075),RICE,"cloth")
	var desk=p+Vector3(-2.357,.826,.0)
	block(desk,Vector3(1.214,.073,2.311),OAK,"timber")
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			board(desk+Vector3(.497*sx,-.487,.975*sz),Vector3(.119,.923,.116),BEAM,"timber")
	model("+binder_notebook",desk+UP*.046,-PI*.5,1.68,31.)
	lampion(desk+Vector3(-.229,.341,.77),.814,false)
	lamp(desk+UP*.651,1.336,3.789,"ffd48d")
	lamp(p+UP*2.669,2.591,6.181,"ffc682")
	for i in 3:
		var base=p+Vector3(2.119,.0,1.514+i*.553)
		pole(base+UP*.41,.863,.268,CEDAR,"timber")
		for y in [.091,.433,.768]:hoop(base+UP*y,.273,.021,INK)
		for j in 4:
			hoop(base+UP*(.861+.038*j),.228,.024,ROPE,UP,"cloth")
		collider(base+UP*.444,Vector3(.541,.891,.546))

func set_signal(on):
	sensor.visible=on
	beacon.visible=on

func tick(amount,carrying,t,night):
	var blend=smoothstep(.0,1.,amount)
	trap_height=lerpf(SEA_LEVEL-.879,DECK+1.013,blend)+.087*sin(t*1.712)*(1.-blend)
	angle=amount*18.922
	spool.rotation.x=angle
	catch_bin.position=Vector3(anchor_point.x,trap_height,anchor_point.z+.074*sin(t*1.171)*(1.-blend))
	catch_bin.rotation=Vector3(.037*sin(t*1.818),.071*sin(t*1.317),.081*sin(t*1.783)*(1.-blend))
	cargo.transform=catch_bin.transform
	cargo.visible=carrying
	var anchor=catch_bin.position+UP*.748
	var d=anchor_point-anchor
	rope0.position=anchor.lerp(anchor_point,.5)
	rope0.basis=frame(d).scaled_local(Vector3(.038,d.length(),.038))
	if absf(last_sun-night)>.015:
		for item in lights:
			item[0].light_energy=item[1]*(.942+1.357*night)
		last_sun=night
