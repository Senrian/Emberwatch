extends "res://scripts/south_craft.gd"

const FACE=1.084
const VEND=Vector3(-8.791,FACE,-4.791)
const STAMP=Vector3(8.347,FACE,-4.791)
const RAILWAY=preload("res://scripts/south_car.gd")
const LINEN=["bd6741","3b786d","6f4864"]
const SIGNS=["暮坂风铃铺","海萤茶房","雾津铃殿"]
var press
var stamp_marks=[]
var stamp_t=.0
var second
var minute
var hour
var clock
var soda
var soda_t=.0
var ticket
var district=0
var dial
var paper=[]
var labels=[]
var terminal
var route_name=""
var signs=[]
var flap
var flush_once=false

func _init(parent,kit,index):
	super(parent,kit)
	district=index
	_platform()
	_pavilion()
	_signage()
	_furniture()
	_vending()
	_stationery()
	flush()

func _platform():
	limit=519.
	var center=Vector3(.0,0.,-3.814)
	block(center+UP*.438,Vector3(22.24,1.286,4.42),"a89b85","block")
	board(center+UP*.932,Vector3(22.314,.208,4.485),"a7997f","stone")
	board(center+UP*1.039,Vector3(22.387,.088,4.496),"bdab87","wall")
	board(center+UP*.847,Vector3(22.282,.046,4.443),"796b5e","wall")
	board(center+UP*.616,Vector3(22.285,.079,4.427),"6c5343","wall")
	limit=136.
	for j in range(-16,16):
		var x=j*.699+.3495
		board(center+Vector3(x,1.067,.0),Vector3(.693,.036,4.41),["cab899","dcc9a5","cfb590","ddc8a9"][posmod(j,4)],"walk")
		var p=Vector3(x,1.089,-2.193)
		board(p,Vector3(.69,.019,.342),"d6a438","wall")
		board(p+SOUTH*.468,Vector3(.696,.012,.139),RICE,"wall")
		limit=34.
		for i in range(-3,4):
			board(p+EAST*(i*.091),Vector3(.043,.039,.264),"d8ae4f","wall")
		limit=136.
	for sign in [-1.,1.]:
		var a=Vector3(11.126*sign,FACE,-3.78)
		var b=Vector3(15.22*sign,-.022,-3.78)
		_stair_ramp(a,b,3.785,8,sign)
		for j in [2.36,5.33,10.747]:
			var p=Vector3(j*sign,FACE,-5.924)
			pole(p+UP*.517,1.04,.053,METAL,"iron")
			pole(p+UP*.086,.087,.108,INK,"iron")
		var back=Vector3(sign*6.539,FACE,-5.934)
		for y in [.292,.647,1.025]:
			rod(back+UP*y-EAST*4.183,back+UP*y+EAST*4.183,.035 if y<1. else .045,SEA,"iron")
		collider(back+UP*.489,Vector3(8.376,1.025,.111))
		var sign_pos=Vector3(3.95*sign,1.115,-2.748)
		board(sign_pos-UP*.014,Vector3(1.432,.012,.529),SEA,"wall")
		var below=text("乘 车 口",sign_pos,.215,WHITE,PI)
		below.rotation.x=-PI*.5
	_stair_ramp(Vector3(0.,FACE,-6.021),Vector3(.0,-.022,-10.02),4.332,8,0)

func _stair_ramp(a,b,width,count,sign):
	physical_ramp(a,b,width)
	var v=b-a
	var tangent=Vector3(v.x,0.,v.z).normalized()
	var side=tangent.cross(UP)
	for j in count:
		var start=a.lerp(b,float(j)/count)
		var end=a.lerp(b,float(j+1)/count)
		var midpoint=(start+end)*.5
		var h=midpoint.y+.195
		board(midpoint-UP*h*.5,Vector3(width,h,.009+absf(tangent.dot(end-start))),"bea586","stone",Basis(side,UP,-tangent))
		board(midpoint+tangent*(absf(tangent.dot(end-start))*.45),Vector3(width,.025,.056),RICE,"wall",Basis(side,UP,-tangent))
	for hand in [-.5,.5]:
		var x=a+hand*width*side
		var y=b+hand*width*side
		beam(x+UP*.071,y+UP*.071,.141,.206,SLATE,"stone")
		for height in [.424,.928]:
			rod(x+UP*height,y+UP*height,.042,SEA,"iron","round")
		for j in [0.,.5,1.]:
			pole(x.lerp(y,j)+UP*.469,.971,.047,SEA,"iron")
		var d=y-x
		var orientation=frame(d,UP)
		collider((x+y)*.5+UP*.468,Vector3(.116,d.length(),1.006),orientation)

func _pavilion():
	limit=611.
	# Porched steel truss shelter with a narrow clerestory and timber underside.
	for front in [-1.,1.]:
		var a=Vector3(.0,4.926,-3.87)
		var b=Vector3(.0,4.483,-3.87+2.546*front)
		beam(a,b,21.648,.131,"43534e","tile")
		beam(a-UP*.112,b-UP*.112,21.537,.121,"916243","timber")
		board(b-UP*.103,Vector3(21.683,.191,.148),BEAM,"trim")
		board(b+UP*.026,Vector3(21.692,.067,.158),"485e5d","iron")
		limit=134.
		for j in range(-23,24):
			var offset=UP*.071+EAST*(j*.466)
			beam(a+offset,b+offset,.027,.037,"5f7772","iron")
		for j in range(-17,18):
			var offset=EAST*(j*.618)-UP*.216
			beam(a+offset,b+offset,.058,.077,"794725","timber")
		limit=611.
	board(Vector3(.0,4.961,-3.87),Vector3(21.752,.119,.198),"3c5151","iron")
	for x in [-9.987,-5.621,-2.353,2.353,5.621,9.987]:
		var p=Vector3(x,FACE,-4.584)
		block(p+UP*1.707,Vector3(.203,3.421,.208),BEAM,"timber")
		board(p+UP*.166,Vector3(.296,.394,.314),SLATE,"wall")
		board(p+UP*1.097,Vector3(.211,.27,.216),"cfad64","enamel")
		board(p+UP*3.006,Vector3(.331,.179,.334),CEDAR,"timber")
		board(p+Vector3(.0,3.049,.701),Vector3(.226,.182,4.65),BEAM,"timber")
		for side in [-1.,1.]:
			var top=Vector3(x,4.621,-3.87)
			strip(top,top+Vector3(.0,-.425,side*2.437),.141,BEAM,"timber")
			strip(p+UP*2.129,p+UP*3.012+SOUTH*side*1.236,.116,BEAM,"timber")
			strip(p+UP*2.421,p+UP*3.133+EAST*side*.77,.099,CEDAR,"timber")
		board(p+Vector3(.0,3.244,.721),Vector3(.151,.764,.121),BEAM,"timber")
		for y in [.353,1.261,2.452,3.062]:
			board(p+UP*y,Vector3(.228,.065,.239),INK,"iron")
	limit=123.
	for z in [-5.177,-3.841,-1.97]:
		board(Vector3(.0,4.061,z),Vector3(21.13,.128,.109),CEDAR,"timber")
	for x in [-7.74,.0,7.74]:
		var p=Vector3(x,3.955,-3.741)
		board(p,Vector3(2.21,.101,.242),SEA,"iron")
		for z in [-.059,.059]:
			pole(p+Vector3(0.,-.069,z),2.084,.028,RICE,"lamp",EAST)
			for u in [-1.,1.]:
				board(p+Vector3(1.015*u,-.071,z),Vector3(.046,.079,.093),WHITE,"enamel")
		lamp(p-UP*.194,.679,5.798,"ffdaa5")
	for x in [-9.921,-5.983,5.983,9.921]:
		var p=Vector3(x,3.911,-1.659)
		rod(p,p+UP*.413,.014,INK)
		furin(p,x,LINEN[district])

func _signage():
	limit=134.
	for x in [-7.692,7.692]:
		var p=Vector3(x,3.313,-5.408)
		for i in [-1.,1.]:
			rod(p+Vector3(1.024*i,.196,.0),p+Vector3(1.024*i,1.039,.0),.022,INK)
		board(p,Vector3(3.692,.959,.148),GREEN_TINT(),"iron")
		for sign in [-1.,1.]:
			var face=.0 if sign>0. else PI
			board(p+SOUTH*.082*sign,Vector3(3.584,.848,.043),RICE,"paper")
			board(p+Vector3(.0,-.186,.112*sign),Vector3(3.583,.095,.013),LINEN[district],"enamel")
			var offset=SOUTH*.133*sign
			text(TAB[district],p+offset+UP*.17,.29,INK,face)
			text(SUB[district],p+offset-UP*.296,.118,INK,face)
			text("S 0"+str(district+1),p+offset-EAST*1.367*sign+UP*.144,.114,LINEN[district],face)
			text("南 岸 线",p+offset+EAST*1.299*sign+UP*.142,.134,INK,face)
			if district!=0:text(TAB[district-1],p+offset-EAST*1.169-UP*.297,.127,INK,face)
			if district!=2:text(TAB[district+1],p+offset+EAST*1.169-UP*.297,.127,INK,face)
	clock=Vector3(.0,3.494,-5.431)
	rod(clock,clock+UP*.927,.033,SEA)
	pole(clock,.175,.417,SEA,"iron",SOUTH)
	pole(clock+SOUTH*.099,.055,.376,"f5e6bb","paper",SOUTH)
	hoop(clock+SOUTH*.113,.395,.036,GOLD,SOUTH)
	for j in 60:
		var v=Vector3(sin(TAU*j/60.),cos(TAU*j/60.),.0)
		strip(clock+v*.338+SOUTH*.137,clock+v*(.301 if j%5 else .271)+SOUTH*.137,.011 if j%5 else .021,INK,"enamel")
	hour=_hand(.19,.036,.143,INK)
	minute=_hand(.282,.022,.166,INK)
	second=_hand(.316,.011,.178,VERMILION)
	pole(clock+SOUTH*.171,.054,.034,BRASS,"bronze",SOUTH)
	var turn_back=Vector3(.0,3.423,-5.67)
	board(turn_back,Vector3(2.633,.528,.101),SEA,"enamel")
	text("站   台     ·     01",turn_back-SOUTH*.059,.231,RICE,PI)
	for sign in [-1.,1.]:
		var p=Vector3(sign*3.994,3.503,-1.741)
		var destination=clampi(district+int(sign),0,2)
		if district!=1:destination=1
		board(p,Vector3(2.34,.487,.117),SLATE,"iron")
		board(p-SOUTH*.062,Vector3(2.231,.39,.021),GREEN_TINT(),"enamel")
		text(TAB[destination]+"    方向",p-SOUTH*.081,.187,"ffe0a1",PI)
		for j in [-.8,.8]:
			rod(p+EAST*j,p+EAST*j+UP*.639,.017,INK)

func GREEN_TINT():
	return "20473e"

func _hand(h,width,z,tone):
	var node=pivot(clock+SOUTH*z,"ClockHand")
	fixture(node,UP*h*.418,Vector3(width,h,.011),tone,.197,.496)
	return node

func _furniture():
	limit=117.
	for x in [-4.064,4.064]:
		var p=Vector3(x,FACE,-5.136)
		collider(p+UP*.422,Vector3(2.788,.849,.63))
		for j in range(-2,3):
			board(p+Vector3(.0,.476,.108*j),Vector3(2.812,.052,.098),"b7743a","trim")
			board(p+Vector3(.0,.745+j*.095,-.279-.011*j),Vector3(2.816,.055,.077),"a56235","trim",Basis(EAST,1.438))
		for sign in [-1.,1.]:
			var leg=p+EAST*1.115*sign
			strip(leg+SOUTH*.204,leg+UP*.432+SOUTH*.123,.054,SEA,"iron")
			strip(leg-SOUTH*.139,leg+UP*.941-SOUTH*.338,.054,SEA,"iron")
			strip(leg+UP*.417-SOUTH*.285,leg+UP*.417+SOUTH*.285,.061,SEA,"iron")
			rod(leg+SOUTH*.183+UP*.434,leg+SOUTH*.184+UP*.633,.032,SEA,"iron")
			rod(leg-SOUTH*.242+UP*.639,leg+SOUTH*.184+UP*.639,.032,SEA,"iron")
	# Strap-bound leather suitcase, brass corner guards and luggage label.
	var p=Vector3(-4.628,FACE+.717,-5.143)
	board(p,Vector3(.671,.413,.252),"7f4628","trim")
	for side in [-1.,1.]:
		board(p+EAST*.207*side,Vector3(.046,.422,.265),BEAM,"trim")
		board(p+EAST*.207*side+SOUTH*.135,Vector3(.068,.045,.016),BRASS,"bronze")
		for y in [-.182,.182]:
			board(p+EAST*.313*side+UP*y,Vector3(.06,.059,.257),"b08b48","bronze")
		pole(p+EAST*.099*side+UP*.232,.073,.016,BRASS,"bronze")
	rod(p+UP*.269-EAST*.109,p+UP*.269+EAST*.109,.024,INK)
	board(p+Vector3(.085,.071,.142),Vector3(.138,.084,.004),RICE,"cloth",Basis(SOUTH,-.331))
	# Sign above the street exit, route names hand-set on both faces.
	p=Vector3(.0,3.127,-6.357)
	board(p,Vector3(3.762,.417,.127),LINEN[district],"enamel")
	text("出 口    /    "+SIGNS[district],p+SOUTH*.076,.209,RICE)
	text("南 岸 电 车    ·    "+TAB[district],p-SOUTH*.076,.207,RICE,PI)
	for j in [-1.227,1.227]:rod(p+EAST*j,p+UP*1.334+EAST*j,.031,INK)

func _vending():
	limit=118.
	var p=VEND
	block(p+UP*.946,Vector3(1.222,1.887,.656),"a6291d","enamel")
	board(p+UP*.149,Vector3(1.251,.127,.678),SLATE,"iron")
	board(p+UP*1.874,Vector3(1.25,.059,.696),INK,"iron")
	board(p+Vector3(-.016,1.382,.342),Vector3(1.118,.801,.065),RICE,"lamp")
	for i in 3:
		var row=p+UP*(1.101+i*.254)+SOUTH*.398
		board(row,Vector3(1.152,.039,.149),INK,"enamel")
		for j in range(-4,5):
			var q=row+EAST*j*.116+UP*.106
			var tone=[INDIGO,"e1ad39",SEA,RICE,VERMILION,"98643e"][posmod(j*i+j+district+i,6)]
			pole(q,.137,.04,tone,"enamel")
			pole(q+UP*.067,.011,.04,"d2d2c9","steel")
			pole(q-UP*.024,.05,.041,"d9c589" if tone==RICE else RICE,"enamel")
			pole(q-UP*.068,.011,.041,"dbd6ca","steel")
			pole(q-UP*.146+SOUTH*.042,.028,.021,"d4b667","glow",SOUTH)
	board(p+Vector3(.0,1.389,.484),Vector3(1.156,.807,.009),GLASS,"glass")
	for j in [-.562,.562]:
		board(p+Vector3(j,1.388,.408),Vector3(.054,.801,.192),RICE,"enamel")
	board(p+Vector3(.0,1.784,.413),Vector3(1.151,.052,.186),RICE,"enamel")
	text("海  萤  水  产",p+Vector3(-.147,.733,.351),.112,RICE)
	board(p+Vector3(.396,.761,.386),Vector3(.231,.299,.124),SLATE,"iron")
	board(p+Vector3(.391,.828,.452),Vector3(.151,.087,.027),SEA,"lamp")
	pole(p+Vector3(.391,.689,.466),.043,.044,GOLD,"bronze",SOUTH)
	board(p+Vector3(.0,.395,.35),Vector3(.961,.219,.049),INK,"iron")
	board(p+Vector3(.0,.282,.413),Vector3(.974,.053,.149),SLATE,"iron")
	soda=pivot(p+Vector3(.0,.377,.44),"Ramune")
	fixture(soda,Vector3.ZERO,Vector3(.129,.236,.129),SEA,.23,.34,"round",Basis(SOUTH,PI*.5))
	fixture(soda,Vector3.ZERO,Vector3(.131,.103,.131),RICE,.23,.34,"round",Basis(SOUTH,PI*.5))
	soda.visible=false

func _stationery():
	limit=96.
	var p=STAMP
	block(p+UP*.477,Vector3(1.648,.949,.635),"764330","timber")
	board(p+UP*.972,Vector3(1.798,.099,.761),CABIN_TINT(),"trim")
	board(p+Vector3(.0,1.337,-.341),Vector3(1.612,.725,.072),BEAM,"timber")
	board(p+Vector3(.0,1.364,-.298),Vector3(1.533,.559,.034),"e3cd98","paper")
	text("南 岸 线    ·    旅 行 印",p+Vector3(.0,1.507,-.271),.092,INK,.0,true)
	board(p+Vector3(.0,1.298,-.27),Vector3(1.228,.032,.022),LINEN[district],"enamel")
	for i in 3:
		var q=p+Vector3((i-1)*.474,1.293,-.244)
		pole(q,.043,.059,INK,"enamel",SOUTH)
		text(TAB[i],q-UP*.106,.078,INK,.0,true)
		hoop(q,.073,.009,BRASS,SOUTH)
		var approved=fixture(root,q+SOUTH*.026,Vector3(.09,.011,.09),VERMILION,.0,.717,"round",Basis(EAST,PI*.5))
		stamp_marks.append(approved)
	var center=p+Vector3(.0,1.041,.064)
	for x in [-.158,.158]:
		board(center+EAST*x,Vector3(.311,.052,.431),RICE,"cloth")
		for i in 7:board(center+EAST*x+UP*.027+SOUTH*(i*.036-.112),Vector3(.229,.004,.004),BEAM,"cloth")
	var pad=center+EAST*.535
	pole(pad,.096,.123,INK,"enamel")
	pole(pad+UP*.054,.018,.113,VERMILION,"cloth")
	hoop(pad+UP*.058,.118,.009,GOLD)
	press=pivot(center-EAST*.537+UP*.029,"Stamp")
	fixture(press,ZERO,Vector3(.144,.066,.144),CEDAR,.13,.41,"round")
	fixture(press,UP*.055,Vector3(.118,.061,.118),GOLD,.693,.277,"round")
	fixture(press,UP*.124,Vector3(.065,.114,.065),BEAM,.16,.314,"round")
	fixture(press,UP*.199,Vector3(.104,.107,.104),CEDAR,.16,.319,"ball")
	fixture(press,-UP*.032,Vector3(.125,.016,.125),VERMILION,.04,.91,"round")
	ticket=fixture(root,center+Vector3(-.113,.029,.117),Vector3(.143,.006,.143),VERMILION,.0,.769,"round")

func CABIN_TINT():
	return "b9764c"

func update_stamps(records):
	for i in 3:stamp_marks[i].visible=(records&(1<<i))!=0
	ticket.visible=(records&(1<<district))!=0

func tick(dt,t,day,night):
	idle(t)
	second.rotation.z=-TAU*fposmod(day*60.,1.)
	minute.rotation.z=-TAU*fposmod(day,1.)
	hour.rotation.z=-TAU*fposmod(day/12.,1.)
	for l in lights:l[0].light_energy=l[1]*(.931+2.76*night)
	if soda_t>.0:
		soda_t=maxf(.0,soda_t-dt)
		soda.visible=soda_t>.0
		soda.position.y=VEND.y+.381+.076*absf(sin(12.*soda_t))*(soda_t/1.66)
		soda.position.x=VEND.x+.081*sin(3.*soda_t)
	if stamp_t>.0:
		stamp_t=maxf(.0,stamp_t-dt)
		var progress=1.-stamp_t
		var head=smoothstep(.0,.321,progress)*(1.-smoothstep(.673,1.,progress))
		var lift=sin(PI*head)
		if progress>.319:ticket.visible=true
		press.position=STAMP+Vector3(-.537+.424*head,1.071+.29*lift+.034*head,.064+.117*head)
		press.rotation.z=-lift*.326
