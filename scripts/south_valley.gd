extends "res://scripts/south_coast.gd"
# Each section follows a surveyed part of the line. Local axes for the
# houses are level while sleepers, drainage and trestles inherit the grade.
const Rail=preload("res://scripts/south_rail.gd")
const MORTAR="a09a83"
const CHARCOAL="383739"
const FLOORBOARD="886045"
const DEPOTS=["山  崎","若  竹","初  风","南  浦","酒  藏","三  崎","朝  日","浜  田"]
const PALETTE=["435867","86342b","486452","985842","71524a","be9953"]
var jig=Transform3D.IDENTITY
var world
var botany
var center
var active=false
var section=0
var reach=340.

func _init(parent,kit,survey,flora,index):
	super(parent,kit)
	section=index
	world=survey
	botany=flora
	materials.shoots=flora.foliage
	materials.paper.emission_energy_multiplier=.045
	random.seed=56231+913*index
	var a=-500.+index*120.
	var b=minf(712.,a+120.)
	center=Rail.at(.5*(a+b))
	_banks(a,b)
	match section:
		0:
			_row(-491.,-447.,-1.,4,1)
			_row(-489.,-449.,1.,3,2)
			_cutting(-441.,-380.,1.)
			_cutting(-437.,-380.,-1.)
		1:
			_cutting(-380.,-304.,1.)
			_cutting(-380.,-286.,-1.)
			_crossing(-361.)
			_tea(-303.,-262.,1.,4)
		2:
			_rice(-256.,-183.,1.)
			_tea(-254.,-213.,-1.,5)
			_row(-207.,-177.,-1.,2,4)
			_straw(-177.,-146.,1.)
			_straw(-171.,-143.,-1.)
		3:
			_seawall(-139.,-49.,1.)
			_straw(-130.,-101.,-1.)
			_tea(-96.,-36.,-1.,4)
		4:
			_row(-18.,32.,-1.,4,3)
			_row(7.,62.,1.,4,5)
			_straw(-29.,2.,1.)
			_garden(38.,73.,-1.)
		5:
			_row(72.,98.,-1.,2,2)
			_row(71.,97.,1.,2,3)
		6:
			_row(175.,221.,1.,4,3)
			_row(173.,227.,-1.,4,2)
			_garden(228.,259.,1.)
			_rice(234.,267.,-1.)
			_tea(271.,337.,-1.,4)
			_straw(266.,321.,1.)
		7:
			_tea(341.,444.,-1.,5)
			_tea(344.,392.,1.,4)
			_seawall(397.,460.,1.)
		8:
			_seawall(460.,558.,1.)
			_cutting(464.,568.,-1.)
		9:
			_cutting(581.,637.,-1.)
			_procession(568.,655.,1.)
			_garden(645.,692.,-1.)
		10:
			_pagoda(702.,-1.)
			_row(675.,707.,1.,2,1)
			reach=618.
	jig=Transform3D.IDENTITY
	flush()
	for batch in root.get_children():
		if batch is MultiMeshInstance3D and batch.material_override==materials.shoots:
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.visibility_range_end=127.
			batch.visibility_range_end_margin=9.
	root.visible=false
	world=null

func emit(shape,p,basis,tone,surface):
	super.emit(shape,jig*p,jig.basis*basis,tone,surface)

func collider(p,size,rot=Basis.IDENTITY):
	return super.collider(jig*p,size,jig.basis*rot)

func _letter(word,p,size,ink=RICE,lit=false):
	return text(word,jig*p,size,ink,jig.basis.get_euler().y,not lit)

func _plant(tag,p,s=1.,r=.0,tone="ffffff"):
	emit(botany.meshes[tag],p,Basis(UP,r).scaled_local(Vector3.ONE*s),tone,"shoots")

func _mark(x,z):
	var y=world.height(x,z)
	return Vector3(x,y,z)

func _point(x,dist):
	return _mark(x,GRADE.axis(x)+dist)

func _orient(x):
	var a=Rail.tangent(x)
	var v=Vector3(a.x.x,.0,a.x.z).normalized()
	return Basis(v,UP,v.cross(UP))

func _keep(p,r):
	if world.places.has_method("footprint"):world.places.footprint(p,r)

func _banks(a,b):
	limit=136.
	for sign0 in [-1.,1.]:
		for n in range(20):
			var x=lerpf(a,b,(n+.5)/20.)
			if absf(x-136.)<34.:continue
			var east=x>385. and x<660.
			var width=5.951+sin(.319*x)*.618
			var p=_point(x,width*sign0)
			var wild=["bank","bank","rose","lily","iris","copper","rush"][posmod(section+int(sign0)*3,7)]
			var patch=random.randf()
			for j in range(6):
				var off=between(-3.228,3.228)
				var z=between(-.879,2.218)
				var anchor=_point(x+off,(width+z)*sign0)
				var tone=Color.WHITE.lerp(Color("d4c89c"),between(.0,.393))
				_plant("bank",anchor,between(.736,1.367),between(.0,TAU),tone)
				if patch>.526:
					_plant(wild,anchor+Vector3(.273,.0,.13),between(.861,1.123),between(.0,TAU))
			if n%2==1 and absf(x-136.)>51.:
				for j in range(5):
					var plant=_point(x+between(-2.3,2.3),sign0*between(3.912,5.27))
					_plant("rush" if east or j%2 else "copper",plant,between(.69,1.281),between(.0,TAU))
			if n%4==0:
				var base=_point(x,sign0*2.751)
				board(base+UP*.379,Vector3(.167,.841,.159),STONE,"wall")
				board(base+UP*.707,Vector3(.177,.065,.179),SLATE,"iron")
				board(base+UP*.572,Vector3(.181,.116,.163),"d6b448","enamel")
				if sign0<0. and n%8==0:
					board(base+UP*1.056,Vector3(.084,.799,.079),SLATE,"iron")
					board(base+UP*1.466,Vector3(.521,.325,.059),RICE,"enamel")
					text("%03d"%roundi((x+561.)*.111),base+Vector3(.0,1.471,.047),.174,INK)
			if patch<.262 and absf(x-136.)>53.:
				var start=_point(x-2.937,sign0*4.086)
				var finish=_point(x+2.937,sign0*4.086)
				beam(start-UP*.023,finish-UP*.023,.403,.135,"898876","stone")
				for side in [-.18,.18]:
					beam(start+SOUTH*side+UP*.037,finish+SOUTH*side+UP*.037,.051,.127,MORTAR,"stone")
				beam(start+UP*.051,finish+UP*.051,.317,.043,"405e54","enamel")

func _row(a,b,side,count,variant):
	for i in count:
		var span=(b-a)/count
		var x=a+span*(i+.5)
		var width=minf(9.719,span*.826)
		var depth=between(5.631,7.841)
		var offset=between(11.442,13.069)*side
		var p=_point(x,offset)
		var direction=_orient(x)
		if side>0.:direction=direction.rotated(UP,PI)
		var low=p.y
		var high=low
		for dx in [-.5,.5]:
			for dz in [-.5,.5]:
				var corner=p+direction*Vector3(width*dx,.0,depth*dz)
				var h=world.height(corner.x,corner.z)
				low=minf(low,h)
				high=maxf(high,h)
		var elevation=minf(high+.076,p.y+1.067)
		p.y=elevation
		jig=Transform3D(direction,p)
		_cottage(width,depth,maxf(.474,elevation-low+.13),variant+i)
		_keep(p,width*.597)
		jig=Transform3D.IDENTITY
		var q=_point(x,side*5.396)
		if i>0:
			var u=_point(x-span,side*5.396)
			beam(u-UP*.121,q-UP*.121,1.842,.278,"b9aa90","walk")
	limit=162.

func _cottage(w,d,foot,style):
	var upper=style%3!=0
	var h=5.713 if upper else 3.237
	var z=d*.5
	var wood=CEDAR if style%3 else BEAM
	var roof=["485254","3b4142","57605b","615851"][style%4]
	var face=SOUTH*z
	var tint=PALETTE[style%PALETTE.size()]
	limit=383.
	block(-UP*foot*.5,Vector3(w+.26,foot+.082,d+.189),MORTAR,"block")
	block(UP*(h*.488),Vector3(w,h,d),[IVORY,"dfcea7","c2af92"][style%3],"stucco")
	board(UP*1.29,Vector3(w+.096,2.46,d+.114),wood,"timber")
	for y in [.36,1.041,2.812,h-.286]:
		board(UP*y,Vector3(w+.158,.147,d+.151),wood,"timber")
	gable(UP*(h+.19),w+1.573,z+.893,1.461,roof,wood)
	for s in [-1.,1.]:
		for f in [-1.,1.]:
			post(Vector3(w*.496*s,.0,z*.99*f),h,.171,wood)
		var g=Vector3(w*.502*s,h-.1,z+.149)
		rod(g,Vector3(g.x,.191,g.z),.063,SLATE)
		if upper:
			var wing=Vector3(w*.501*s,4.13,.0)
			board(wing,Vector3(.114,1.521,d*.44),BEAM,"timber")
			for i in range(-6,7):
				board(wing+SOUTH*i*d*.031,Vector3(.168,1.498,.073),CEDAR,"trim")
	limit=148.
	var entrance=face+UP*1.291+SOUTH*.134
	shutters(entrance,1.456,2.407,wood)
	for side in [-1.,1.]:
		var q=face+EAST*w*.293*side
		shoji(q+UP*1.513+SOUTH*.137,w*.269,1.64,8,4,wood,"wall" if style%3==1 else "paper")
		board(q+Vector3(.0,.664,.164),Vector3(w*.321,.106,.314),OAK,"timber")
		var post0=face+EAST*w*.443*side+SOUTH*.808
		post(post0,2.739,.121,wood)
		for j in range(-3,4):
			board(q+Vector3(j*w*.039,1.181,.242),Vector3(.047,.916,.037),wood,"timber")
		if upper:
			shoji(q+UP*4.264+SOUTH*.094,w*.293,1.531,8,5,wood)
			board(q+Vector3(.0,3.486,.344),Vector3(w*.368,.128,.774),CEDAR,"timber")
			for k0 in range(-7,8):
				board(q+Vector3(w*.023*k0,3.909,.666),Vector3(.052,.751,.061),wood,"trim")
			board(q+Vector3(.0,4.276,.666),Vector3(w*.354,.091,.114),wood,"timber")
			if style%2==1 and side==1:
				for k0 in range(-1,2):
					cloth(q+Vector3(.543*k0,4.559,.309),.502,1.214,[IVORY,INDIGO,tint][k0+1])
				rod(q+Vector3(-1.029,5.174,.283),q+Vector3(1.034,5.174,.283),.016,INK)
	porch(face+UP*2.711,w+.412,1.192,roof,wood)
	var placard=face+Vector3(.0,2.977,1.119)
	board(placard,Vector3(2.638,.576,.13),wood,"trim")
	_letter(DEPOTS[style%8],placard+SOUTH*.083,.249)
	for j in range(-1,2):
		cloth(face+Vector3(j*.649,2.123,.662),.619,.674,tint)
	rod(face+Vector3(-1.037,2.47,.627),face+Vector3(1.047,2.47,.627),.028,CEDAR,"timber")
	for x in [-1.32,1.32]:
		var point=face+Vector3(x,2.094,1.045)
		lampion(point,.849,style%2==0)
		rod(point+UP*.255,point+UP*.592,.013,INK)
	for i in 3:
		board(face+Vector3(.0,-.12-i*.172,.276+.263*i),Vector3(2.087,.232,.298),STONE,"stone")
	if style%2:
		var reel=face+EAST*(w*.348)+SOUTH*.924
		for j in 3:
			var p=reel+Vector3(-.656*j,.048,.341)
			pole(p+UP*.264,.551,.278,FLOORBOARD,"timber")
			for y in [.082,.437,.52]:
				pole(p+UP*y,.041,.284,CHARCOAL,"iron")
	else:
		var box=face-EAST*(w*.381)+SOUTH*.816+UP*.281
		for j in range(3):
			var p=box+EAST*.748*j
			board(p,Vector3(.686,.447,.451),"936035","timber")
			for k0 in range(3):
				oval(p+Vector3(.223*k0-.226,.227,.0),Vector3(.194,.191,.202),MOSS,"cloth")
	limit=153.

func _cutting(a,b,side):
	limit=247.
	var n=roundi((b-a)/5.12)
	var start=_point(a,side*8.693)
	for j in n:
		var x=lerpf(a,b,(j+1.)/n)
		var next=_point(x,side*8.693)
		var mid=(start+next)*.5
		var back=_point(mid.x,side*25.427)
		var h=clampf((back.y-mid.y)*.552,1.327,5.146)
		var rise=Vector3(.0,h,.147*h*side)
		var v=next-start
		var align=frame(v,UP)
		var span=v.length()
		var bulk=Vector3(.79,span+.156,h+.376)
		board(mid+UP*(h*.5-.189),bulk,MORTAR,"block",align)
		collider(mid+UP*h*.486,Vector3(.721,span,h+.136),align)
		var crown=mid+UP*h
		beam(start+UP*h,next+UP*h,.96,.169,STONE,"wall")
		board(next+UP*(h*.463),Vector3(.411,h*1.04,1.153),"8b8370","wall",_orient(x))
		if j%4==0:
			for k0 in range(4):
				var x0=start.lerp(next,k0*.322)
				_plant("vine",x0+Vector3(.0,h,-.563*side),between(.69,1.653),PI if side>0. else .0)
		if j%3==0:
			for k0 in range(7):
				var t=start.lerp(next,(k0+.42)/7.)
				_plant("bank",t+SOUTH*.707*(-side),between(.673,1.608),between(.0,TAU))
		var q=mid+UP*.589-SOUTH*.524*side
		pole(q,.117,.113,SLATE,"iron",SOUTH)
		pole(q-SOUTH*.058*side,.031,.081,INK,"iron",SOUTH)
		var u=_point(mid.x,side*12.412)
		var above=maxf(u.y,crown.y)
		for k0 in range(4):
			var loc=Vector3(u.x+between(-1.914,1.706),above-.11,u.z+between(-1.96,1.63))
			var end=loc+UP*between(2.821,6.317)+axis(k0*1.871)*.739
			rod(loc-UP*(above-u.y+1.146),end,.061,"7a8141","timber")
			for fr in [.465,.772,.95]:
				var tip=loc.lerp(end,fr)
				_plant("bamboo",tip,between(.959,1.672),k0*1.249)
		start=next

func _crossing(x):
	# An old pedestrian overpass joins the orchard paths above the wire.
	var a=_point(x,-25.4)
	var b=_point(x,25.71)
	var y=GRADE.level(x)+9.38
	var pos=Vector3(x,y,GRADE.axis(x))
	var front=pos-SOUTH*17.86
	var end=pos+SOUTH*17.86
	limit=483.
	block(pos-UP*.232,Vector3(3.319,.46,35.821),CEDAR,"timber")
	for sx in [-1.,1.]:
		var leg=EAST*1.531*sx
		for z in [-15.334,-8.83,8.937,15.84]:
			var q=pos+leg+SOUTH*z
			var h=q.y-world.height(q.x,q.z)
			if h<.0:continue
			board(q-UP*(h*.5+.42),Vector3(.324,h+.919,.337),BEAM,"timber")
			board(q-UP*h,Vector3(.534,1.337,.57),STONE,"block")
			for s in [-1.,1.]:
				strip(q-UP*minf(h*.79,3.501),q+SOUTH*s*2.977-UP*.261,.176,CEDAR,"timber")
		for h in [-.602,.38,1.057]:
			board(pos+leg+UP*h,Vector3(.14,.123,35.69),VERMILION,"timber")
		collider(pos+leg+UP*.547,Vector3(.105,1.096,35.574))
		for j in range(-12,13):
			var q=pos+leg+SOUTH*j*1.461
			board(q+UP*.513,Vector3(.131,1.272,.131),VERMILION,"timber")
			board(q+UP*1.17,Vector3(.177,.117,.177),INK,"iron")
			if j%4==0:
				pole(q+UP*1.412,.391,.159,RICE,"lamp")
				pole(q+UP*1.637,.083,.186,INK,"iron")
		strip(pos+leg-UP*1.49+SOUTH*8.98,pos+leg-UP*.58,.167,CEDAR,"timber")
		strip(pos+leg-UP*1.49-SOUTH*8.98,pos+leg-UP*.58,.167,CEDAR,"timber")
	for pair in [[a,front],[end,b]]:
		var u=pair[0]
		var v=pair[1]
		beam(u-UP*.17,v-UP*.17,3.311,.341,MORTAR,"block")
		physical_ramp(u,v,3.21)

func _tea(a,b,side,rows):
	limit=149.
	for j in range(rows):
		var offset=side*(6.541+j*1.685)
		var n=ceili((b-a)/1.89)
		var p=_point(a,offset)
		for i in range(n):
			var x=lerpf(a,b,(i+1.)/n)
			var q=_point(x,offset)
			var mid=(p+q)*.5
			if i%11!=2:
				beam(p-UP*.18,q-UP*.18,1.879,.565,EARTH,"wall")
				_plant("tea",mid+UP*.194,between(.941,1.163),_orient(x).get_euler().y)
			p=q
		var u=_point(a,offset)
		for t in 4:
			var v=_point(lerpf(a,b,(t+1.)/4.),offset)
			beam(u-UP*.037+SOUTH*.811*side,v-UP*.037+SOUTH*.811*side,.226,.321,MORTAR,"block")
			u=v

func _rice(a,b,side):
	limit=168.
	var n=ceili((b-a)/7.)
	for i in n:
		var x=lerpf(a,b,(i+.5)/n)
		var delta=(b-a)/n
		var q=_point(x,side*10.567)
		var orient=_orient(x)
		var length=delta/maxf(.767,orient.x.x)
		jig=Transform3D(orient,q+UP*.266)
		board(-UP*.417,Vector3(length+.136,.822,8.192),"726645","wall")
		board(Vector3.ZERO,Vector3(length,.056,7.922),"637564","enamel")
		for z in [-3.936,3.936]:
			board(SOUTH*z,Vector3(length+.173,.273,.228),"746d45","wall")
		board(EAST*length*.481,Vector3(.237,.297,8.162),"8a8459","wall")
		for row in 6:
			for j in 7:
				var pt=Vector3((j-3.)*length*.128,.032,(row-2.5)*1.241)
				_plant("rice",pt,between(.72,1.23),i*1.823+row*.216)
		if i%4==0:
			var p=SOUTH*3.847*side
			pole(p+UP*.934,2.122,.038,CEDAR,"trim")
			strip(p+UP*1.301-EAST*.719,p+UP*1.301+EAST*.719,.059,CEDAR,"timber")
			oval(p+UP*1.613,Vector3(.281,.353,.281),RICE,"cloth")
			pole(p+UP*1.759,.086,.308,FLOORBOARD,"timber")
			pole(p+UP*1.838,.141,.163,SAKE,"cloth")
			board(p+UP*1.134,Vector3(.488,.489,.234),INDIGO,"cloth")
			for j in [-1.,1.]:
				board(p+Vector3(j*.427,1.241,.0),Vector3(.406,.284,.222),INDIGO,"cloth",Basis(SOUTH,-j*.19))
			cloth(p+Vector3(.0,.793,.079),.526,.455,INDIGO)
		jig=Transform3D.IDENTITY


func _straw(a,b,side):
	limit=156.
	var count=ceili((b-a)/3.712)
	for j in range(count):
		var x=lerpf(a,b,(j+.5)/count)
		var q=_point(x,10.715*side)
		jig=Transform3D(_orient(x),q)
		for z in [-2.367,.0,2.367]:
			var start=SOUTH*z
			if posmod(j+int(z),3):
				var frame0=start+UP*.713
				var arm=Vector3(1.651,.0,.0)
				rod(frame0-arm,frame0+arm,.046,"85723d","timber")
				for sx in [-1.,1.]:
					var pin=frame0+EAST*1.406*sx
					for sz in [-1.,1.]:rod(pin+UP*.171,pin-UP*1.331+SOUTH*.473*sz,.033,"9a7d48","timber")
				for i in range(-3,4):
					var p=start+UP*.461+EAST*i*.406
					oval(p,Vector3(.399,.911,.619),"c3a454","timber")
					for s in [-1.,1.]:
						board(p+SOUTH*.298*s,Vector3(.284,.089,.079),EARTH,"cloth")
				board(start+UP*.889,Vector3(2.939,.118,.493),"d8b87a","timber")
			else:
				var axis0=Basis(SOUTH,PI*.5)
				pole(start+UP*.558,1.247,.603,"cca962","timber",EAST)
				for sx in [-.512,.512]:
					pole(start+UP*.558+EAST*sx,.062,.61,EARTH,"timber",EAST)
		jig=Transform3D.IDENTITY

func _garden(a,b,side):
	limit=168.
	for j in 5:
		var z=side*(6.853+j*1.63)
		var n=ceili((b-a)/2.124)
		var p=_point(a,z)
		for i in range(n):
			var x=lerpf(a,b,(i+1.)/n)
			var q=_point(x,z)
			var center0=(p+q)*.5
			beam(p-UP*.024,q-UP*.024,1.371,.329,EARTH,"wall")
			var tag=["lily","rose","iris","lily","iris"][j]
			for t in 4:
				_plant(tag,p.lerp(q,(t+.5)*.25)+UP*.128+SOUTH*(.273 if t%2 else -.186),between(1.079,1.334),between(.0,TAU))
			if j==0 and i%2==0:
				pole(center0+UP*.617,1.393,.048,BEAM,"timber")
				var u=_point(x+1.021,z-.509*side)
				var v=_point(x-3.102,z-.509*side)
				for h in [.388,.808]:
					strip(u+UP*h,v+UP*h,.039,CEDAR,"timber")
			p=q

func _seawall(a,b,side):
	# The narrow walkway is cantilevered over the real falling ground; there
	# is no invisible water surface below it. End ramps return to the ridge.
	var n=ceili((b-a)/5.829)
	limit=310.
	for j in n:
		var x0=lerpf(a,b,j/float(n))
		var x1=lerpf(a,b,(j+1.)/n)
		var p=Rail.at(x0)+SOUTH*(side*12.591)+UP*.404
		var q=Rail.at(x1)+SOUTH*(side*12.591)+UP*.404
		var d=q-p
		var align=frame(d,UP)
		var edge=align.x*1.445*side
		var mid=(p+q)*.5
		beam(p-UP*.171,q-UP*.171,3.161,.341,FLOORBOARD,"timber")
		physical_ramp(p,q,3.076)
		for sign0 in [-1.,1.]:
			var start=p+edge*sign0
			var last=q+edge*sign0
			var foot=world.height(start.x,start.z)
			var h=maxf(.33,start.y-foot+.251)
			beam(start-UP*.411,last-UP*.411,.217,.373,BEAM,"timber")
			for i in [0.,.5]:
				var leg=start.lerp(last,i)
				var base=Vector3(leg.x,world.height(leg.x,leg.z)-.211,leg.z)
				if leg.y>base.y:
					pole((leg+base)*.5,leg.distance_to(base),.145,BEAM,"timber")
					pole(base+UP*.227,.447,.216,MORTAR,"wall")
				if j==0 and i==.0:continue
				if j==n-1 and i>=.5:continue
				board(leg+UP*.492,Vector3(.123,1.177,.134),CEDAR,"timber")
				if j%3==0 and i==.5:
					pole(leg+UP*1.178,.249,.084,SUN,"lamp")
					pole(leg+UP*1.321,.055,.114,SLATE,"iron")
			if j>0 and j<n-1:
				collider((start+last)*.5+UP*.506,Vector3(.114,d.length()+.087,1.013),align)
				for y in [.379,.947]:
					beam(start+UP*y,last+UP*y,.117,.091,CEDAR,"timber")
				if h>.91:
					strip(start-UP*minf(1.817,h),start.lerp(last,.5)-UP*.286,.137,BEAM,"timber")
					strip(last-UP*minf(1.817,h),start.lerp(last,.5)-UP*.248,.139,BEAM,"timber")
		for k0 in range(9):
			var center0=p.lerp(q,(k0+.5)/9.)
			beam(center0+d*.054,center0-d*.054,3.036,.027,"957251" if k0%3 else OAK,"timber")
		if j==0 or j==n-1:
			var exit0=mid-edge*.748
			var bank=_point(mid.x,side*6.931)
			beam(exit0-UP*.149,bank-UP*.149,2.89,.296,FLOORBOARD,"timber")
			physical_ramp(exit0,bank,2.89)

func _procession(a,b,side):
	limit=215.
	for i in range(15):
		var x=lerpf(a,b,(i+.48)/15.)
		var p=_point(x,side*9.557)
		var look=_orient(x).rotated(UP,PI)
		jig=Transform3D(look,p)
		if i%4==0:
			lantern_stone(ZERO,1.354)
		else:
			pole(UP*1.876,4.226,.047,BEAM,"timber")
			rod(Vector3(.0,3.83,.0),Vector3(1.221,3.83,.0),.037,CEDAR,"trim")
			cloth(Vector3(.571,2.516,.0),1.046,2.551,VERMILION if i%2 else INDIGO)
			pole(UP*.103,.317,.154,STONE,"wall")
			collider(UP*1.923,Vector3(.117,3.846,.141))
		jig=Transform3D.IDENTITY
		for j in range(5):
			var q=_point(x+between(-2.643,2.642),side*12.139)
			var top=q+UP*between(3.226,6.137)+axis(between(.0,TAU))*.451
			rod(q-UP*.113,top,.057,"90904a","timber")
			for fr in [.441,.773,.984]:_plant("bamboo",q.lerp(top,fr),between(.848,1.471),j*2.39)

func _pagoda(x,side):
	var p=_point(x,13.146*side)
	_keep(p,8.)
	jig=Transform3D(Basis(UP,PI*.125),p)
	limit=576.
	block(-UP*.123,Vector3(10.88,1.221,10.88),MORTAR,"block")
	for i in 3:
		var r=3.741-i*.632
		var rise=3.482-i*.277
		var y=[.416,4.483,8.117][i]
		var base=UP*y
		block(base+UP*(rise*.5),Vector3(r*2.,rise,r*2.),VERMILION,"timber")
		for sign0 in [-1.,1.]:
			var q=base+UP*rise*.549+SOUTH*sign0*r
			for turn_axis in [SOUTH,EAST]:
				var right=turn_axis.cross(UP)
				var origin=base+turn_axis*sign0*r
				var transform=Basis(UP,.0 if turn_axis==SOUTH else PI*.5)
				board(origin+UP*rise*.535,Vector3(r*1.723,rise*.661,.116),BEAM,"timber",transform)
				for j in range(-4,5):
					var panel=origin+UP*rise*.546+right*j*r*.169+turn_axis*sign0*.083
					board(panel,Vector3(r*.131,rise*.543,.04),RICE,"paper",transform)
					for h in [-.17,-.039,.149]:
						board(panel+UP*rise*h,Vector3(r*.162,.046,.064),CEDAR,"trim",transform)
				for j in [-1.,1.]:
					post(origin+right*r*j,rise,.297,VERMILION)
				var balcony=origin+turn_axis*.441*sign0
				board(balcony,Vector3(r*2.+2.173,.186,1.322),BEAM,"timber",transform)
				board(balcony+UP*.788+turn_axis*.418*sign0,Vector3(r*2.+2.027,.107,.113),VERMILION,"trim",transform)
				for j in range(-7,8):
					board(balcony+UP*.397+turn_axis*.431*sign0+right*j*(r+.883)/7.,Vector3(.076,.789,.072),VERMILION,"trim")
			for dx in [-1.,1.]:
				var q0=q+EAST*dx*r*.842+SOUTH*.294*sign0+UP*.336
				lampion(q0,.831)
				rod(q0,q0+UP*.916,.013,INK)
		_hip(base+UP*rise,r+1.27,1.514 if i<2 else 2.252)
	var tip=UP*13.273
	pole(tip+UP*1.849,3.921,.099,SLATE,"iron")
	for i in 7:
		pole(tip+UP*(.482+i*.313),.096,.521-.044*i,GOLD,"bronze")
	sphere(tip+UP*3.696,.162,GOLD)
	jig=Transform3D.IDENTITY

func _hip(p,r,h):
	# Tapered courses and four rolled ridges form the hipped roof.
	var n=16
	for i in n:
		var weight=float(i)/n
		var radius=r*(1.-weight*.846)
		var y=h*pow(weight,1.442)
		var next_h=h*pow((i+1.)/n,1.442)
		board(p+UP*y,Vector3(radius*2.,next_h-y+.088,radius*2.),SHINGLE,"tile")
		if i%2==0:
			for sign0 in [-1.,1.]:
				for v in [SOUTH,EAST]:
					var orient=Basis(UP,.0 if v==SOUTH else PI*.5)
					board(p+UP*y+v*radius*sign0,Vector3(radius*2.,.068,.101),SLATE,"tile",orient)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var corner=p+Vector3(sx*r,.0,sz*r)
			rod(corner+UP*.193,p+UP*h,.089,"5b5951","tile")
			sphere(corner+UP*.191,.139,GOLD)

func cull(at:Vector3,fast:bool):
	var radius=reach*(.814 if fast else 1.)
	var near=center.distance_squared_to(at)<radius*radius
	if near!=active:
		active=near
		root.visible=active
