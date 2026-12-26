extends "res://scripts/south_coast.gd"
# A working shopping street between the rail crossing and the beach. The
# street centre, side alleys and both entrances remain flush to grade.
const ROPE="c3a275"
const WASH=["3a5b7b","d4bd8c","cd6341","decdad","547162","ad8481"]
var botany
var clock_hour
var clock_min
var shade=-1.

func _init(parent,kit,grass):
	super(parent,kit)
	botany=grass
	random.seed=178466
	materials.shoots=grass.foliage
	_street()
	_houses()
	_food_cart(Vector3(-5.347,.044,19.509),true)
	_food_cart(Vector3(5.836,.044,38.626),false)
	_drying(Vector3(-11.713,.032,36.841))
	_clock(Vector3(3.731,.027,17.478))
	_cables()
	_stands()
	_green()
	flush()
	for batch in parent.get_children():
		if batch is MultiMeshInstance3D and batch.material_override==materials.shoots:
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _street():
	limit=182.
	# Painted enamel signs mark both level crossings. A continuous strip of
	# stone bridges the gap in the old sea terrace to the market portal.
	for side in [-1.,1.]:
		var post0=Vector3(side*19.786,.0,8.732)
		pole(post0+UP*1.121,2.292,.059,BEAM,"timber")
		pole(post0+UP*2.26,.139,.079,INK,"iron")
		collider(post0+UP*1.123,Vector3(.14,2.246,.143))
		var sign0=post0+UP*1.752-SOUTH*.092
		board(sign0,Vector3(2.133,.77,.088),SEA,"enamel")
		for y in [-.349,.349]:
			board(sign0+UP*y-SOUTH*.048,Vector3(2.111,.023,.019),BRASS,"bronze")
		text(("海萤港  →" if side>0. else "←  海萤港"),sign0+Vector3(.0,.109,-.06),.242,RICE,PI)
		text("漁具店    ·    食堂",sign0+Vector3(.0,-.159,-.06),.117,SUN,PI)
		text("南   岸   线",sign0+SOUTH*.067,.246,RICE)
	for i in range(4):
		for j in range(-1,2):
			var flag=Vector3(1.609*j,.016,10.113+i*1.366)
			board(flag,Vector3(1.596,.047,1.354),["a99981","aa9777","bead94"][posmod(i+j,3)],"walk")
	var center=Vector3(.0,-.087,30.639)
	# Old concrete drainage strips and individually cut flagstones.
	board(center,Vector3(10.942,.209,31.698),"998b7b","walk")
	for i in range(-2,3):
		for j in range(-9,10):
			var p=center+Vector3(i*1.573,.104,j*1.623)
			board(p,Vector3(1.56,.016,1.609),["d0bc9f","c1a986","ccb89a","c9b497","c7b089"][posmod(j*2+i,5)],"stone")
	for s in [-1.,1.]:
		var p=center+EAST*s*4.031
		board(p+UP*.091,Vector3(.232,.193,31.586),INK,"stone")
		board(p+UP*.106,Vector3(.21,.013,31.577),INK,"iron")
		board(p+EAST*.196*s+UP*.093,Vector3(.13,.072,31.582),STONE,"stone")
		for j in range(-12,13):
			var q=p+UP*.119+SOUTH*j*1.244
			for c in range(-6,7):
				board(q+SOUTH*c*.092,Vector3(.191,.023,.048),SLATE,"iron")
			board(q+EAST*.142*s,Vector3(.077,.034,1.22),STONE,"wall")
		board(Vector3(6.497*s,-.021,28.427),Vector3(5.199,.088,12.38),"a5947f","stone")
		for z in [21.635,35.199]:
			board(Vector3(13.227*s,-.018,z),Vector3(15.741,.093,1.631),"a99984","walk")
	for i in range(-3,4):
		var p=center+Vector3(.0,.115,(i*3.846))
		var tint="82796f"
		pole(p,.023,.218,tint,"iron",UP,"pipe")
		hoop(p+UP*.017,.197,.011,"695948",UP,"rust")
		for y in range(-2,3):
			board(p+Vector3(.0,.015,y*.051),Vector3(.257-.042*absf(y),.013,.017),INK,"iron")
	# Narrow lantern portal. Keep the crossing and the cable corridor clear.
	var gate=Vector3(.0,.021,16.731)
	for s in [-1.,1.]:
		post(gate+EAST*s*3.251,4.419,.259,VERMILION)
		collider(gate+EAST*3.251*s+UP*1.978,Vector3(.261,3.956,.261))
		strip(gate+EAST*3.251*s+UP*2.411,gate+EAST*1.956*s+UP*3.731,.113,BEAM,"timber")
		var loc=gate+Vector3(2.508*s,2.785,.0)
		rod(loc,loc+UP*1.101,.023,INK)
		lampion(loc,1.274,true)
		text("港",loc-SOUTH*.319,.293,INK,PI)
	board(gate+UP*3.792,Vector3(7.611,.279,.441),VERMILION,"timber")
	board(gate+UP*4.361,Vector3(7.923,.253,.596),BEAM,"timber")
	board(gate+UP*4.546,Vector3(8.097,.157,.72),SHINGLE,"tile")
	var q=gate+UP*3.893
	board(q,Vector3(4.077,1.262,.597),INDIGO,"timber")
	for s in [-1.,1.]:
		board(q+UP*s*.581,Vector3(4.056,.062,.627),BRASS,"bronze")
	text("海 萤 港 商 店 街",q+Vector3(.0,.151,-.321),.452,RICE,PI)
	text("PORT  UMIHOTARU    ·    160 m",q+Vector3(.0,-.299,-.321),.147,SUN,PI)
	text("南 岸 线   海 萤 站",q+Vector3(.0,.143,.321),.432,RICE)
	text("UMIHOTARU  STATION",q+Vector3(.0,-.308,.321),.157,SUN)
	lamp(gate+Vector3(.0,3.027,-.489),.78,5.924,"ffd088")

func _houses():
	limit=254.
	var lots=[Vector3(-18.612,.0,18.749),Vector3(18.682,.0,18.71),Vector3(-20.941,.0,28.371),Vector3(22.419,.0,28.573),Vector3(-18.637,.0,40.344),Vector3(19.461,.0,40.673),Vector3(-8.976,.0,42.063),Vector3(10.164,.0,42.273)]
	for index in lots.size():
		var p=lots[index]
		var w1=[9.731,9.672,7.115,6.592,8.182,7.739,8.983,7.776][index]
		var h=[5.951,6.478,3.17,5.817,5.929,3.241,3.318,5.471][index]
		var z=[2.882,2.713,4.231,4.233,3.616,3.471,2.981,2.914][index]
		var finish=["d7c497","c1b19b","b88356","dbd1b0","c4ad85","c0b095","9a7255","e7d1a3"][index]
		var tiles=[SHINGLE,"49535c","684037","43464d","44505b"][index%5]
		block(p+UP*(.5*h-.329),Vector3(w1,h+.751,z*2.),finish,"stucco")
		for end in [-1.,1.]:
			var edge=p+EAST*end*w1*.501
			board(edge+UP*.523,Vector3(.143,1.033,z*2.151),CHAR,"timber")
			board(edge+UP*(h-.09),Vector3(.227,.251,z*2.11),BEAM,"timber")
			for i in range(-2,3):
				board(edge+UP*h*.5+SOUTH*i*z*.491,Vector3(.176,h,.144),BEAM,"timber")
			var front=p+SOUTH*end*z
			board(front+UP*.511,Vector3(w1+.046,1.009,.131),BEAM,"timber")
			for y in [1.057,2.924,h-.141]:
				board(front+UP*y,Vector3(w1+.164,.134,.18),CEDAR,"timber")
			for x in [-.492,-.163,.163,.492]:
				board(front+EAST*x*w1+UP*h*.5,Vector3(.179,h,.177),BEAM,"timber")
			for i in range(-1,2):
				var q=front+EAST*.329*i*w1
				if end>0 and i==0:shutters(q+UP*1.136,1.679,2.174)
				else:shoji(q+UP*1.877+SOUTH*.108*end,w1*.227,1.343,6,3,BEAM)
				if h>5.:shoji(q+UP*(h-1.371)+SOUTH*.108*end,w1*.231,1.302,5,3,BEAM)
		gable(p+UP*(h+.131),w1+1.437,z+.618,1.132+index*.042,tiles,BEAM)
		if h>5.:
			var porch0=p+SOUTH*(z+.296)+UP*3.233
			board(porch0,Vector3(w1*.829,.147,.751),BEAM,"timber")
			var line=porch0+UP*.86+SOUTH*.356
			board(line,Vector3(w1*.827,.073,.081),CEDAR,"timber")
			for i in range(-9,10):
				board(line+EAST*i*w1*.043-UP*.45,Vector3(.052,.937,.064),BEAM,"trim")
		limit=72.
		for j in range(-5,6):
			board(p+Vector3(w1*j*.088,.496,z+.103),Vector3(w1*.082,.928,.044),"72492d","boards")
		limit=253.
	# Utility boxes and exhaust lines on the walls along the side lanes.
	limit=73.
	for s in [-1.,1.]:
		for i in range(3):
			var p=Vector3((16.837 if s<0. else 18.539)*s,1.046,25.331+i*2.861)
			board(p,Vector3(.517,.737,1.127),STONE,"enamel")
			pole(p-EAST*.271*s,.057,.283,SLATE,"iron",EAST)
			hoop(p-EAST*.31*s,.293,.021,STONE,EAST,"enamel")
			for j in range(-4,5):
				board(p-EAST*.322*s+UP*.058*j,Vector3(.021,.012,.571),STONE,"iron")
			rod(p+SOUTH*.61,p+SOUTH*.61+UP*1.632,.044,SLATE)
			rod(p+SOUTH*.61+UP*1.632,p+SOUTH*.61+UP*1.632+EAST*.627*s,.044,SLATE)
			collider(p,Vector3(.591,.751,1.156))

func _food_cart(p,fish):
	limit=89.
	var color=INDIGO if fish else "963529"
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var base=p+Vector3(.776*x,.0,1.406*z)
			pole(base+UP*1.373,2.741,.052,BEAM,"timber")
			hoop(base+UP*.307,.073,.013,GOLD)
			hoop(base+UP*.39,.073,.011,GOLD)
			var tyre=base-EAST*x*.017-SOUTH*.312*z+UP*.229
			hoop(tyre,.206,.042,INK,EAST,"cloth")
			pole(tyre,.104,.081,BRASS,"iron",EAST)
			for j in 7:
				rod(tyre,tyre+Vector3(.0,sin(TAU*j/7.),cos(TAU*j/7.))*.211,.008,SLATE)
	block(p+UP*.647,Vector3(1.613,.612,2.867),CEDAR,"boards")
	board(p+UP*.971,Vector3(1.791,.097,3.019),OAK,"trim")
	for j in range(-2,3):
		var q=p+SOUTH*.581*j
		for s in [-1.,1.]:
			beam(q+UP*2.831,q+UP*2.491+EAST*s*1.237,.568,.081,color if j%2 else RICE,"cloth")
			board(q+Vector3(s*1.197,2.382,.0),Vector3(.045,.206,.587),color if j%2 else RICE,"cloth")
	for s in [-1.,1.]:
		var front=p+SOUTH*1.433*s
		board(front+UP*2.213,Vector3(1.748,.439,.071),color,"cloth")
		text("鲜　鱼" if fish else "蜜　柑",front+UP*2.229+SOUTH*.044*s,.253,RICE,.0 if s>0. else PI)
		lampion(front+Vector3(.726*(-1. if fish else 1.),1.95,.0),.811,not fish)
	limit=47.
	for i in range(-1,2):
		var q=p+SOUTH*.932*i+UP*1.026
		board(q,Vector3(1.438,.081,.871),EARTH,"timber")
		for s in [-1.,1.]:
			board(q+UP*.094+EAST*.697*s,Vector3(.051,.148,.906),OAK,"timber")
			board(q+UP*.094+SOUTH*.419*s,Vector3(1.437,.148,.05),OAK,"timber")
		if fish:
			for j in range(6):
				var b=q+Vector3((j-2.5)*.217,.139,.0)
				var color0=["547378","a87565","648490"][i+1]
				oval(b,Vector3(.156,.119,.533),color0)
				oval(b+UP*.045,Vector3(.087,.043,.414),"a2ab9f")
				oval(b+SOUTH*.251,Vector3(.108,.072,.114),color0)
				for s in [-1.,1.]:
					oval(b+Vector3(s*.031,.039,-.261),Vector3(.057,.071,.191),color0,"enamel",Basis(UP,s*.424))
					sphere(b+Vector3(s*.036,.04,.241),.015,INK,"enamel")
				rod(b+SOUTH*.288-EAST*.028,b+SOUTH*.288+EAST*.028,.004,INK)
		else:
			for j in range(18):
				var b=q+Vector3((j%6-2.5)*.219,.139,(floorf(j/6.)-1.)*.204)
				oval(b,Vector3(.207,.171,.199),["e99939","f3b732","db8631","bf7235"][posmod(j+7*i,4)],"cloth")
				pole(b+UP*.09,.027,.013,BEAM,"trim")
				oval(b+Vector3(.021,.091,.016),Vector3(.044,.013,.082),MOSS,"cloth",Basis(UP,1.14+j))
	lamp(p+UP*2.189,1.291,4.193,"ffbe83").omni_attenuation=1.013


func _drying(p):
	limit=91.
	for s in [-1.,1.]:
		var end=p+EAST*s*4.116
		pole(end+UP*1.457,3.123,.082,BEAM,"timber")
		collider(end+UP*1.469,Vector3(.161,2.971,.161))
		for side in [-1.,1.]:
			var foot=end+SOUTH*.827*side
			rod(foot,end+UP*1.837,.046,CEDAR,"timber")
	rod(p+UP*2.736-EAST*4.277,p+UP*2.736+EAST*4.277,.038,BEAM,"timber")
	for j in range(-5,6):
		var q=p+EAST*j*.733+UP*2.73
		var h=between(.83,1.37)
		# Folded tea towels on the high line, pegged under the bamboo.
		cloth(q-UP*h*.5,.692,h,WASH[posmod(j*5,6)])
		for a in [-1.,1.]:
			board(q+EAST*.223*a,Vector3(.059,.143,.079),OAK,"trim",Basis(SOUTH,a*.153))
	for i in 5:
		var q=p+EAST*(i-2)*1.506-SOUTH*.632
		board(q+UP*.796,Vector3(1.32,.082,1.213),OAK,"timber")
		collider(q+UP*.411,Vector3(1.279,.831,1.217))
		for s in [-1.,1.]:
			for a in [-1.,1.]:
				board(q+Vector3(a*.604,.393,s*.533),Vector3(.066,.787,.067),BEAM,"timber")
		for j in range(8):
			var item=q+Vector3((j%4-1.5)*.316,.874,.27*(1. if j<4 else -1.))
			oval(item,Vector3(.196,.059,.416),"a5714b","cloth")
			rod(item+UP*.026+SOUTH*.166,item+UP*.026-SOUTH*.166,.007,RICE,"cloth")

func _clock(p):
	limit=83.
	pole(p+UP*1.889,3.732,.091,INK,"iron")
	for h in [.073,.258,2.497,2.672,3.921]:pole(p+UP*h,.156,.152,SLATE,"iron")
	collider(p+UP*1.658,Vector3(.249,3.316,.252))
	var top=p+UP*3.426+EAST*.721
	rod(p+UP*3.543,top+UP*.181,.061,INK)
	pole(top,.186,.593,INK,"iron",SOUTH)
	pole(top,.228,.526,"f3ddbc","paper",SOUTH)
	for a in [-1.,1.]:
		var center=top+SOUTH*.119*a
		for j in 12:
			var angle0=TAU*j/12.
			var dir=Vector3(sin(angle0),cos(angle0),.0)
			board(center+dir*.431,Vector3(.031,.118,.02),INK,"iron",Basis(SOUTH,-angle0))
		if a>0.:
			text("海萤",center,.201,INDIGO)
		else:
			clock_hour=pivot(center-SOUTH*.017,"Hours")
			clock_min=pivot(center-SOUTH*.054,"Minutes")
			fixture(clock_hour,UP*.144,Vector3(.051,.322,.033),INK)
			fixture(clock_min,UP*.176,Vector3(.029,.382,.028),INK)
			pole(center-SOUTH*.071,.117,.056,VERMILION,"enamel",SOUTH)

func _cables():
	limit=168.
	for s in [-1.,1.]:
		var prev=null
		for z in [18.732,34.42,44.611]:
			var p=Vector3(s*4.377,.0,z)
			if s<0. and z<21.:p.x=-3.81
			pole(p+UP*3.672,7.773,.109,BEAM,"timber")
			for y in [.692,.813,2.135,5.464]:pole(p+UP*y,.094,.12,SLATE,"iron")
			for j in 2:
				var top=p+UP*(6.922+j*.448)
				board(top,Vector3(1.189,.126,.107),BEAM,"timber")
				for i in range(-1,2):pole(top+EAST*i*.46+UP*.133,.207,.044,IVORY,"enamel")
			collider(p+UP*2.938,Vector3(.211,5.876,.223))
			if prev!=null:
				for i in range(-1,2):
					var delta=Vector3(i*.467,7.489,.0)
					_wire(prev+delta,p+delta,.482-i*.065,false)
			if s>0. and z>20.:
				var start=p+UP*5.478
				_wire(start,start-EAST*8.754,.694,true)
				lamp(start-EAST*4.373-UP*1.417,1.497,7.683,"ffbd79").omni_attenuation=1.186
			prev=p

func _wire(a,b,dip,light):
	var prev=a
	var n=18 if light else 13
	for i in range(1,n+1):
		var u=float(i)/n
		var q=a.lerp(b,u)-UP*(4.*u*(1.-u)*dip)
		rod(prev,q,.023 if light else .013,INK,"iron")
		if light and i%3==1:
			rod(q,q-UP*.382,.009,INK)
			lampion(q-UP*.469,.839,i%2==0)
		prev=q

func _stands():
	limit=58.
	for i in 2:
		var p=Vector3(-4.809,.023,33.223) if i==0 else Vector3(5.884,.028,23.386)
		var color=NET_BLUE_ALT if i==0 else VERMILION
		var tag="浦风渔具" if i==0 else "海萤食堂"
		var service="借鱼篓" if i==0 else "鲜鱼汤面"
		for sign0 in [-1.,1.]:
			var post0=p+EAST*.579*sign0
			strip(post0-SOUTH*.376,post0+UP*1.436,.093,CEDAR,"trim")
			strip(post0+SOUTH*.39,post0+UP*1.436,.093,CEDAR,"trim")
			var plaque=p+Vector3(.0,.811,.152*sign0)
			board(plaque,Vector3(1.111,1.138,.061),color,"trim")
			var turn0=.0 if sign0>0. else PI
			text(tag,plaque+Vector3(.0,.273,.041*sign0),.198,WHITE,turn0)
			text(service,plaque+Vector3(.0,-.046,.041*sign0),.137,WHITE,turn0)
			text("←" if (sign0>0.)==(i==0) else "→",plaque+Vector3(.0,-.317,.042*sign0),.206,SUN,turn0)
		collider(p+UP*.643,Vector3(1.197,1.286,.449))
		var q=Vector3(5.733,.019,32.281) if i else Vector3(-5.217,.019,24.286)
		var r=.367
		for j in 2:
			var barrel=q+SOUTH*j*.79
			turn(barrel,[[.303,.0],[.337,.102],[r,.38],[r,.512],[.336,.844],[.309,.891],[.0,.894]],"875136","timber")
			for height in [.132,.334,.611,.807]:
				hoop(barrel+UP*height,.377 if height>.157 and height<.793 else .342,.021,SLATE,UP,"iron")
			for k1 in range(4):
				hoop(barrel+UP*(.913+k1*.047),.27,.024,ROPE,UP,"cloth")
			collider(barrel+UP*.47,Vector3(.727,.963,.721))

const NET_BLUE_ALT="224561"

func _green():
	limit=83.
	for s in [-1.,1.]:
		for j in 4:
			var p=Vector3(s*(5.019 if j>1 else 6.926),.027,[16.484,21.994,35.543,43.387][j])
			block(p+UP*.134,Vector3(1.821,.286,.709),WALNUT,"timber")
			board(p+UP*.294,Vector3(1.753,.032,.627),CHAR,"timber")
			for i in 18:
				var q=p+Vector3(between(-.782,.782),.303,between(-.231,.231))
				var species=["iris","rose","lily","bank"][posmod(j+i,4)]
				emit(botany.meshes[species],q,Basis(UP,between(.0,TAU)).scaled_local(Vector3.ONE*between(.77,1.137)),"ffffff","shoots")
		for i in range(69):
			var p=Vector3(s*between(4.831,21.291),.011,between(46.818,50.129))
			var species=["bamboo","tea","tea","iris","bank"][posmod(i,5)]
			emit(botany.meshes[species],p,Basis(UP,between(.0,TAU)).scaled_local(Vector3.ONE*between(.681,1.258)),"ffffff","shoots")

func tick(t,night,hour):
	var angle=TAU*hour/12.
	# The dial faces the arriving traveller (-Z).
	clock_hour.rotation.z=angle
	clock_min.rotation.z=angle*12.
	if absf(shade-night)<=.017:return
	shade=night
	var dusk=smoothstep(.0,.573,night)
	for light in lights:light[0].light_energy=light[1]*(.509+2.326*dusk)
