extends "res://scripts/south_craft.gd"
# Gabled timber buildings. A battened soffit sits beneath the curved rows
# of tiles. The end posts are real geometry so the eaves cast broken shadows.
const CHAR="423127"
const SHINGLE="404751"
const IVORY="ddd0ae"
const MOSS="6d7452"
const SAKE="d8c594"
const EARTH="7a6655"
const SHADOW="241b1a"
const STONE="b4ad9d"

func gable(eave,width,reach,rise,tiles=SHINGLE,ends=BEAM,large=false):
	var old_limit=limit
	limit=629.
	var lift=reach*.113
	var ridge=eave+UP*rise
	# The ridge pole and rolled finials run past the gable on either end.
	pole(ridge+UP*.113,width+.247,.138,tiles,"tile",EAST)
	for end in [-1.,1.]:
		var point=ridge+EAST*width*.497*end
		pole(point+UP*.116,.245,.172,tiles,"tile",EAST)
		pole(point+UP*.129+EAST*.133*end,.043,.109,ends,"timber",EAST)
		pole(point+UP*.129+EAST*.16*end,.027,.073,GOLD,"bronze",EAST)
		if large:
			strip(point+UP*.109,point+UP*.421+EAST*.358*end,.113,tiles,"tile")
			hoop(point+UP*.421+EAST*.338*end,.116,.024,GOLD,EAST)
	for side in [-1.,1.]:
		var n=5 if large else 3
		var courses=clampi(roundi(reach/.38),3,18)
		var y=ridge
		for j in n:
			var q=float(j+1)/n
			var next=eave+UP*(rise*(1.-q)-lift*q*(1.-q)*2.)+SOUTH*side*reach*q
			beam(y,next,width,.141,tiles,"tile")
			beam(y-UP*.1,next-UP*.1,width-.067,.133,CEDAR,"timber")
			for end in [-1.,1.]:
				var x=EAST*(width*.5-.063)*end
				beam(y+x-UP*.047,next+x-UP*.047,.147,.325,ends,"timber")
				beam(y+x+UP*.108,next+x+UP*.108,.177,.113,tiles,"tile")
				if large:
					beam(y+x+EAST*.078*end+UP*.038,next+x+EAST*.078*end+UP*.038,.038,.056,GOLD,"bronze")
			y=next
		for j in range(1,courses):
			var q=float(j)/courses
			var p=eave+UP*(rise*(1.-q)-lift*q*(1.-q)*2.+.078)+SOUTH*side*reach*q
			board(p,Vector3(width,.041,.081),tiles,"tile")
		var edge=eave+SOUTH*side*reach
		board(edge-UP*.101,Vector3(width+.007,.249,.112),ends,"timber")
		board(edge+UP*.078,Vector3(width+.086,.109,.119),tiles,"tile")
		limit=133. if large else 52.
		var spacing=roundi(width/(.258 if large else .337))
		for i in spacing:
			var x=EAST*(width/spacing*(i+.5)-width*.5)
			var front=edge+x
			pole(front+UP*.083,.129,.079,tiles,"tile",SOUTH,"pipe")
			pole(front+UP*.079+SOUTH*.064*side,.091,.056,"51585b","tile",SOUTH,"pipe")
			if i%2==0:
				beam(front-UP*.221,front+UP*.193-SOUTH*side*1.168,.104,.119,ends,"timber")
				board(front-UP*.203+SOUTH*side*.038,Vector3(.079,.093,.129),IVORY if large else STONE,"wall")
			if large:
				var location=ridge+x+UP*.092
				for j in n:
					var q=float(j+1)/n
					var next=eave+x+UP*(rise*(1.-q)-lift*q*(1.-q)*2.+.092)+SOUTH*side*reach*q
					rod(location,next,.043,tiles,"tile")
					location=next
		limit=624.
	for end in [-1.,1.]:
		var q=eave+EAST*(width*.5-.71)*end
		var h=clampi(roundi(rise/.098),3,22)
		for i in h:
			var y=rise*(i+.5)/h
			var r=reach*(1.-y/(rise-.138))
			if r>.05:board(q+UP*(y-.101),Vector3(.105,rise/h+.008,r*1.791),IVORY,"stucco")
		board(q+UP*(rise*.401)+EAST*.064*end,Vector3(.176,rise*.954,.176),ends,"timber")
		for sign in [-1.,1.]:
			var p=q+EAST*.132*end
			strip(p+UP*(rise-.132),p+SOUTH*reach*.833*sign,.094,ends,"timber")
	limit=old_limit

func porch(center,width,depth,tint=SHINGLE,trim=BEAM):
	var joint=center+UP*.331-SOUTH*.126
	var front=center+SOUTH*depth
	beam(joint,front,width,.124,tint,"tile")
	board(front,Vector3(width,.159,.116),trim,"trim")
	board(front+UP*.084,Vector3(width+.087,.069,.126),tint,"tile")
	var count=roundi(width/.439)
	var far=limit
	limit=135.
	for i in count:
		var x=EAST*(width*((i+.5)/count-.5))
		beam(joint+x-UP*.113,front+x-UP*.115,.067,.096,trim,"trim")
		beam(joint+x+UP*.065,front+x+UP*.064,.043,.069,tint,"tile")
	limit=far

func post(p,h,r=.192,wood=BEAM):
	board(p+UP*h*.5,Vector3(r,h,r),wood,"timber")
	board(p+UP*.139,Vector3(r*1.39,.265,r*1.37),STONE,"wall")
	board(p+UP*.301,Vector3(r*1.091,.091,r*1.098),INK,"iron")
	board(p+UP*(h-.081),Vector3(r*2.19,.131,r*1.591),wood,"trim")
	board(p+UP*(h-.204),Vector3(r*1.647,.127,r*1.271),wood,"trim")

func shutters(center,w,h,finish=BEAM):
	board(center,Vector3(w,h,.106),SHADOW,"wood")
	for y in [-.498,.498]:
		board(center+UP*h*y,Vector3(w+.169,.108,.197),finish,"timber")
	for x in [-.498,.498]:
		board(center+EAST*w*x,Vector3(.119,h,.169),finish,"timber")
	var count=roundi(w/.146)
	for i in count:
		board(center+EAST*w*(i/float(count)-.5)+SOUTH*.11,Vector3(.068,h,.08),CEDAR if i%3 else finish,"timber")

func garden_pot(p,style=0):
	var tint=[CEDAR,SEA,IVORY,INDIGO,MOSS][posmod(style,5)]
	turn(p,[[.118,.0],[.132,.022],[.201,.321],[.218,.332],[.224,.363],[.198,.377],[.177,.358]],tint,"enamel")
	pole(p+UP*.304,.064,.191,BEAM,"timber")
	for i in 14:
		var theta=i*2.3963
		var center=p+UP*.361
		var tip=center+axis(theta)*between(.211,.382)+UP*between(.121,.366)
		oval((center+tip)*.5,Vector3(.082,center.distance_to(tip),.039),["345236","807e42","667037"][i%3],"cloth",frame(tip-center))
		if i%4==0:
			rod(center,tip+UP*.104,.005,"777347","cloth")
			sphere(tip+UP*.104,.034,["de9375","f4e2a1","b84838"][i%3],"cloth")

func bowl(p,size=1.,color=RICE):
	turn(p,[[.0,.0],[.034,.0],[.031,.012],[.063,.027],[.075,.081],[.072,.089],[.066,.082],[.054,.034],[.021,.021],[0.,.022]],color,"enamel",Vector3.ONE*size)
	hoop(p+UP*.08*size,.073*size,.004*size,GOLD)

func bottle(p,scale=1.,tone=SEA):
	turn(p,[[.046,.0],[.054,.014],[.054,.192],[.048,.217],[.02,.245],[.018,.32],[.025,.329],[.021,.343],[0.,.343]],tone,"enamel",Vector3.ONE*scale)
	pole(p+UP*.121*scale,.124*scale,.056*scale,RICE,"cloth")
	pole(p+UP*.068*scale,.014*scale,.057*scale,tone,"enamel")
	pole(p+UP*.341*scale,.035*scale,.024*scale,BRASS,"bronze")

func rope_garland(p,span,dip):
	var prev=p-EAST*span*.5
	for i in 30:
		var frac=(i+1)/30.
		var next=p+EAST*(span*(frac-.5))-UP*dip*(1.-pow(frac*2.-1.,2.))
		rod(prev,next,.043,SAKE,"cloth")
		pole(next,.071,.049,EARTH,"cloth",next-prev,"pipe")
		if i%5==2:
			for j in 4:
				var shift=SOUTH*.043*(j%2)+UP*(-.093-j*.084)
				board(next+shift,Vector3(.073,.118,.017),RICE,"paper",Basis(SOUTH,(-.498 if j%2 else .498)))
		prev=next

func torii(p,width,color=VERMILION):
	var h=width*.779
	var eaves=p+UP*h
	var old_limit=limit
	limit=621.
	for s in [-1.,1.]:
		var start=p+EAST*s*width*.347
		var joint=eaves+EAST*width*.309*s
		rod(start,joint,width*.038,color,"trim","round")
		collider((start+joint)*.5,Vector3(width*.077,h,width*.077),frame(joint-start))
		rod(start,start.lerp(joint,.22),width*.041,INK,"enamel","round")
		pole(start+UP*.113,.226,width*.062,STONE,"block")
		pole(joint-UP*.227,.161,width*.052,INK,"iron")
		board(joint-UP*.104,Vector3(width*.136,.188,width*.121),color,"timber")
		for y in [.668,.746]:
			board(start.lerp(joint,y),Vector3(width*.097,.071,width*.107),GOLD,"bronze")
	board(eaves-UP*h*.297,Vector3(width*.874,width*.054,width*.062),color,"timber")
	board(eaves-UP*h*.137,Vector3(width*.066,h*.276,width*.049),color,"timber")
	var left=eaves-EAST*width*.5+UP*.061*width
	for j in 15:
		var x=(j+1.)/15.-.5
		var right=eaves+EAST*width*x+UP*.061*width*pow(x*2.,4)
		beam(left,right,width*.105,width*.062,color,"timber")
		beam(left+UP*width*.043,right+UP*width*.043,width*.126,width*.038,INK,"tile")
		beam(left+UP*width*.063,right+UP*width*.063,width*.128,width*.006,SLATE,"tile")
		left=right
	var panel=eaves-UP*h*.157+SOUTH*.331
	board(panel,Vector3(.551,.973,.148),GOLD,"bronze")
	board(panel+SOUTH*.083,Vector3(.467,.892,.033),BEAM,"timber")
	text("雾\n津",panel+SOUTH*.107,.289,"f4cc79",.0,true)
	rope_garland(eaves-UP*(h*.343),width*.631,h*.056)
	limit=old_limit
