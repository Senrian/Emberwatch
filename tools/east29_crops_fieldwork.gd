extends "res://tools/east29_crops_verges.gd"
# Human-scale details for each destination. Proprietary channel values
# below 1 encode paper, hot coals, glass and cloth on a single draw.
const CHART=.979
const EMBER=.737
const LENS=.222
const STREAMER=.591
const GLASS=.233
const FLARE=.767

func props():
	match int(site.id):
		207:
			easel(Vector3(1.326,.0,2.823),.357)
			travel_case(Vector3(-2.16,.0,-.817),-.211)
		209:
			scope(Vector3(-1.839,.0,2.192),-.136,true)
			tally(Vector3(2.56,.0,1.967),.51)
		212:
			field_kitchen(Vector3(-2.96,.0,2.86),.036)
			travel_case(Vector3(-6.91,.0,1.293),-.187)
			line_of_lights(Vector3(-7.63,.0,-3.44),Vector3(-2.396,.0,-3.44))
		216:
			vane(Vector3(5.117,.0,2.52),-.63)
			lens_camera(Vector3(-2.93,.0,2.83),.157)
		220:
			scope(Vector3(-3.591,.0,2.131),.137,false)
			chart_table(Vector3(2.74,.0,2.19),.863)
		223:
			scope(Vector3(2.737,.0,-2.39),PI-.174,false)
			ring_dial(Vector3(-2.357,.0,-2.51),PI-.381)

func sheet(p:Vector3,w:Vector3,h:Vector3,tone:Color,kind:float,last:int=3):
	var start=v.size()
	var normal=h.cross(w).normalized()
	add(p,normal,Vector2(.0,.0),tone,kind)
	add(p+w,normal,Vector2(1.,.0),tone,kind)
	add(p+h,normal,Vector2(.0,1.),tone,kind)
	add(p+w+h,normal,Vector2(1.,1.),tone,kind)
	for j in last:panel(j,start,start+1,start+2,start+3)

func easel(p:Vector3,a:float):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	var h=Y+z*.151
	var color=c("ac7b53")
	for s in [-1.,1.]:
		var foot=p+x*s*.351-z*.111
		timber(foot,p+Y*1.57+z*.127+x*s*.089,.046,.048,color,TIMBER,3)
		metal(foot,foot+Y*.034,.039,dark,2)
	timber(p+z*.614,p+Y*1.526+z*.133,.047,.051,wood,TIMBER,3)
	timber(p+Y*.391,p+Y*1.861+z*.217,.046,.061,color,TIMBER,3)
	var edge=p-z*.086+Y*.886
	timber(edge-x*.449,edge+x*.449,.181,.054,color,TIMBER,3)
	timber(edge+h*.021-x*.436-z*.083,edge+h*.021+x*.436-z*.083,.021,.061,color,TIMBER,3)
	var start=edge-z*.081+h*.044
	var end=start+h*.587
	sheet(start-x*.387,x*.774,h*.587,cream,CHART)
	sheet(start-x*.381+z*.029,x*.762,h*.587,color,TIMBER)
	for s in [-1.,1.]:
		timber(start+x*s*.39,end+x*s*.39,.027,.016,wood,TIMBER,3)
	timber(end-x*.381,end+x*.381,.034,.019,color,TIMBER,3)
	timber(end-x*.063+h*.018,end+x*.063+h*.018,.066,.047,wood,TIMBER,3)
	timber(edge-x*.339-Y*.087,edge+x*.346-Y*.087,.216,.089,oak,TIMBER,2)
	var rim=edge+x*.327-z*.111-Y*.023
	metal(rim,rim+h*.171,.049,rail,2)
	for j in 7:
		var stem=rim+x*r(-.017,.026)
		var point=stem+h*r(.247,.371)+x*r(-.063,.067)-z*.041
		metal(stem,point,.0043,cream if j%2 else dark,1)
		metal(point,point+h*.019,.0058,c("724b29"),1)
	solid(p+z*.174,Vector3(.31,.0,.229),1.594)

func lens(p:Vector3,axis:Vector3,radius:float):
	var color=c("2e4446")
	var brass_ring=c("ac8858")
	metal(p,p+axis*.036,radius*1.13,color,3)
	metal(p+axis*.017,p+axis*.029,radius*1.139,brass_ring,2)
	metal(p+axis*.031,p+axis*.057,radius*1.104,charcoal,3)
	stem(p+axis*.051,p+axis*.054,radius,.0,c("263847"),GLASS,14,3)
	var side=axis.cross(Y).normalized()
	if not side.is_zero_approx():
		ball(p+axis*.059+side*radius*.37+Y*radius*.326,Vector3.ONE*radius*.139,c("96cca7"),GLASS,2,6,4)

func tripod(p:Vector3,a:float,height:float,col:Color):
	for i in 3:
		var d=around(a+TAU*i/3.)
		var foot=p+d*.449
		var top=p+d*.056+Y*height
		var lock=foot.lerp(top,.373)
		metal(foot,lock,.016,rail)
		metal(lock,top,.023,col)
		metal(lock,lock.lerp(top,.074),.029,dark,2)
		metal(foot,foot+Y*.036,.024,dark,2)
		metal(foot.lerp(top,.473),p+Y*height*.351,.012,charcoal,2)
	metal(p+Y*height*.29,p+Y*(height+.117),.029,col)
	metal(p+Y*height*.927,p+Y*height,.073,charcoal)
	solid(p,Vector3(.271,.0,.271),height+.17)

func scope(p:Vector3,a:float,lightweight:bool):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	var dark_green=c("4b624c")
	var white=c("d5d0b7")
	if lightweight:
		tripod(p,a,1.191,rail)
	else:
		metal(p,p+Y*.046,.176,charcoal)
		metal(p+Y*.036,p+Y*.131,.123,brass)
		metal(p+Y*.111,p+Y*1.178,.087,dark_green)
		metal(p+Y*1.161,p+Y*1.279,.127,charcoal)
		for s in [-1.,1.]:
			var q=p+x*.127*s
			metal(q+Y*1.221,q+Y*1.519,.021,white)
		solid(p,Vector3(.111,.0,.111),1.517)
	var center=p+Y*(1.379 if lightweight else 1.479)
	var d=(z-Y*.049).normalized()
	metal(center-x*.159,center+x*.159,.043,brass)
	metal(p+Y*1.211,center,.033,rail)
	if lightweight:
		stem(center-d*.193,center+d*.137,.049,.087,dark_green,IRON,12,3)
		for i in 4:
			var q=center-d*(.127+.007*i)
			metal(q,q+d*.004,.061,charcoal,2)
		lens(center+d*.127,d,.084)
		var back=center-d*.251+Y*.024
		metal(center-d*.144,back,.027,charcoal)
		lens(back,-d+Y*.21,.028)
	else:
		for s in [-1.,1.]:
			var q=center+x*s*.067
			stem(q-d*.114,q+d*.067,.051,.059,white,IRON,12,3)
			lens(q+d*.066,d,.053)
			stem(q-d*.109,q-d*.173,.052,.027,dark_green,IRON,10,3)
			lens(q-d*.171,-d,.031)
		timber(center-d*.019-x*.123,center-d*.019+x*.123,.153,.079,white,IRON,3)

func lens_camera(p:Vector3,a:float):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	tripod(p,a,1.228,charcoal)
	var q=p+Y*1.398
	var d=(z+Y*.209).normalized()
	var black=c("202a2d")
	timber(q-x*.094,q+x*.097,.089,.121,black,IRON,3,d.cross(x))
	timber(q-x*.071+Y*.069,q+x*.017+Y*.069,.067,.049,black,IRON,2)
	for i in 2:
		var r2=q+x*(.063-.152*i)
		metal(r2+Y*.059,r2+Y*.079,.021,brass,2)
	var screen=q-z*.061
	sheet(screen-x*.049-Y*.031,x*.098,Y*.059,c("394c59"),LENS,2)
	metal(q,q+d*.174,.049,rail)
	metal(q+d*.139,q+d*.194,.061,black)
	for j in 8:
		var at2=q+d*(.069+.007*j)
		metal(at2,at2+d*.0039,.053,black,2)
	lens(q+d*.174,d,.058)
	metal(q-z*.021-Y*.067,q-z*.316-Y*.213,.011,charcoal,2)
	metal(q-z*.231-Y*.176,q-z*.316-Y*.213,.021,black,2)

func tally(p:Vector3,a:float):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	var origin=p+Y*.967
	for s in [-1.,1.]:
		var q=p+x*s*.321
		timber(q,q+Y*.864,.053,.059,rail,IRON,3)
		timber(q+Y*.797,q+z*.123+Y*.967,.056,.071,rail,IRON,3)
	var q=origin+z*.061
	timber(q-x*.496,q+x*.496,.116,.593,moss,IRON,4)
	nameplates.append(["稻田访客",q-z*.069+Y*.153,PI+a,.136])
	nameplates.append(["白鹭   /   苍鹭   /   绿头鸭",q-z*.069-Y*.036,PI+a,.061])
	nameplates.append(["保持安静，勿投喂",q-z*.069-Y*.157,PI+a,.064])
	wall(p-x*.476,p+x*.476,1.246)

func travel_case(p:Vector3,a:float):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	timber(p+Y*.211-x*.314,p+Y*.211+x*.314,.416,.412,c("4e6658"),PAINT,3)
	timber(p+Y*.453-x*.327,p+Y*.453+x*.327,.437,.066,cream,PAINT,3)
	for s in [-1.,1.]:
		var q=p+x*.189*s
		timber(q+Y*.218-z*.209,q+Y*.432-z*.209,.036,.029,rail,IRON,2)
		timber(q+Y*.397-z*.237,q+Y*.441-z*.237,.056,.026,brass,IRON,2)
		timber(q+Y*.491-z*.191,q+Y*.491+z*.191,.034,.016,charcoal,IRON,2)
	metal(p+Y*.497-x*.089,p+Y*.497+x*.089,.017,charcoal,2)
	solid(p,Vector3(.311,.0,.211),.49)

func cup(p:Vector3,tint:Color):
	stem(p,p+Y*.096,.037,.044,tint,PAINT,10,3)
	stem(p+Y*.093,p+Y*.097,.037,.0,c("4c2f1a"),FABRIC,9,2)
	metal(p+Y*.096,p+Y*.103,.045,charcoal,2)
	var path=[]
	var radii=[]
	for j in 9:
		var a=j*PI/8.
		path.append(p+X*(.037+.029*sin(a))+Y*(.053+.033*cos(a)))
		radii.append(.005)
	pipe(path,radii,5,tint,PAINT,2)

func camp_lamp(p:Vector3):
	var casing=c("4e6a57")
	metal(p,p+Y*.087,.079,casing,3)
	metal(p+Y*.079,p+Y*.107,.054,charcoal,2)
	stem(p+Y*.103,p+Y*.224,.064,.054,c("ffe7ad"),LUMEN,11,3)
	stem(p+Y*.219,p+Y*.26,.087,.054,casing,IRON,12,3)
	stem(p+Y*.258,p+Y*.283,.054,.046,charcoal,IRON,10,2)
	var loop=[]
	var radii=[]
	for j in 9:
		var a=j*PI/8.
		loop.append(p+X*.079*cos(a)+Y*(.229+.16*sin(a)))
		radii.append(.0037)
	pipe(loop,radii,4,charcoal,IRON,2)
	for s in [-1.,1.]:
		metal(p+X*.071*s+Y*.059,p+X*.064*s+Y*.219,.007,rail,2)

func field_kitchen(p:Vector3,a:float):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	var platform=p+Y*.526
	var dark_green=c("53634c")
	for i in 9:
		var q=platform+z*(i-4.)*.083
		timber(q-x*.791,q+x*.791,.078,.043,oak*r(.91,1.11),TIMBER,3)
	for s in [-1.,1.]:
		var edge=p+x*.604*s
		for k in [-1.,1.]:
			metal(edge-z*.311*k,edge+z*.299*k+Y*.521,.022,rail,3)
		metal(edge-x*.041+Y*.267,edge+x*.041+Y*.267,.039,brass,2)
	solid(p,Vector3(.789,.0,.353),.548)
	var table=platform+Y*.022
	camp_lamp(table-x*.551+z*.149)
	cup(table+x*.464-z*.171,cream)
	cup(table+x*.261-z*.149,c("2f6448"))
	var grill=table-x*.148
	stem(grill,grill+Y*.093,.149,.131,dark_green,IRON,16,3)
	stem(grill+Y*.091,grill+Y*.117,.111,.116,charcoal,IRON,16,3)
	stem(grill+Y*.114,grill+Y*.167,.076,.036,c("dd6024"),EMBER,14,2)
	for j in 7:
		var d=around(TAU*j/7.)
		var coal=grill+d*.063+Y*.14
		ball(coal,Vector3(.023,.031,.019),c("da6d35"),EMBER,2,5,4)
	for j in 4:
		var d=around(j*PI*.5)
		metal(grill+d*.109+Y*.062,grill+d*.109+Y*.206,.009,rail,2)
		metal(grill+d*.109+Y*.206,grill+d*.037+Y*.206,.009,rail,2)
	var pot=grill+Y*.211
	pipe([pot,pot+Y*.047,pot+Y*.134,pot+Y*.179],[.091,.147,.137,.084],16,c("a38755"),IRON,3)
	stem(pot+Y*.179,pot+Y*.197,.089,.0,rail,IRON,14,3)
	metal(pot+Y*.191,pot+Y*.222,.021,dark,2)
	stem(pot+Y*.071+x*.096,pot+Y*.183+x*.214,.041,.027,c("a38755"),IRON,11,3)
	var loop=[]
	var gauge=[]
	for j in 11:
		var q=j*PI/10.
		loop.append(pot+Y*(.101+.226*sin(q))+z*.134*cos(q))
		gauge.append(.0073 if j<3 or j>7 else .0141)
	pipe(loop,gauge,6,dark,IRON,3)
	var chair=p-x*1.377-z*.041
	for i in 5:
		var q=chair+Y*.339+x*.078*(i-2.)
		timber(q-z*.253,q+z*.253,.071,.041,wood,TIMBER,3)
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			var q=chair+z*.183*s
			metal(q+x*.164*k,q-x*.149*k+Y*.329,.018,brass,3)
	solid(chair,Vector3(.179,.0,.227),.359)

func line_of_lights(a:Vector3,b:Vector3):
	var h=Y*2.864
	for foot in [a,b]:
		metal(foot,foot+h,.033,rail)
		metal(foot,foot+Y*.11,.081,charcoal)
		solid(foot,Vector3(.041,.0,.041),2.86)
	var prev=a+h
	for i in 16:
		var t=(i+1.)/16.
		var q=a.lerp(b,t)+h-Y*(.377*sin(t*PI))
		metal(prev,q,.006,charcoal,2)
		if i%2==0:
			metal(q,q-Y*.079,.017,charcoal,2)
			ball(q-Y*.101,Vector3(.034,.057,.034),c("ffe3ae"),LUMEN,3,8,5)
		prev=q

func vane(p:Vector3,a:float):
	var axis=Basis(Y,a)
	var q=p+Y*3.746
	metal(p,p+Y*.089,.139,charcoal,3)
	metal(p,q,.046,cream,4,PAINT)
	for i in 4:
		var w=p+Y*(i*.44+1.91)
		metal(w,w+Y*.221,.049,terracotta,3,PAINT)
	solid(p,Vector3(.077,.0,.077),3.81)
	ball(q,Vector3.ONE*.087,rail,IRON,3,8,6)
	var base=q+axis.z*.517
	for i in 4:
		var d=axis.x*cos(i*PI*.5)+Y*sin(i*PI*.5)
		metal(q,base+d*.223,.007,rail,3)
	var first=v.size()
	for j in 19:
		var t=j/18.
		var center=base+axis.z*t*1.63+axis.x*.19*sin(t*PI)-Y*(t*.36+t*t*.132)
		for k in 15:
			var phi=TAU*k/14.
			var d=axis.x*cos(phi)+Y*sin(phi)
			var force=.231-.107*t+.007*sin(t*26.7)
			add(center+d*force,d,Vector2(k/14.,t),cream,STREAMER)
	grid(first,18,14,4)

func chart_table(p:Vector3,a:float):
	var x=Basis(Y,a).x
	var z=Basis(Y,a).z
	for s in [-1.,1.]:
		var q=p+x*s*.519
		metal(q,q+Y*.889,.061,rail)
		metal(q,q+Y*.047,.115,charcoal,2)
	var center=p+Y*.923
	var u=(z+Y*.299).normalized()
	var n=u.cross(x).normalized()
	timber(center-x*.711,center+x*.711,.591,.093,oak,TIMBER,4,n)
	var origin=center-x*.664+n*.051-u*.257
	sheet(origin,x*1.328,u*.514,cream,CHART)
	for k in 12:
		var along=origin+x*(.064+.107*k)
		metal(along+n*.006,along+n*.006+u*.046,.004,brass,2)
	wall(p-x*.693,p+x*.693,1.076)

func ring_dial(p:Vector3,a:float):
	var z=Basis(Y,a).z
	var x=Basis(Y,a).x
	metal(p,p+Y*.061,.241,rail)
	stem(p+Y*.05,p+Y*.83,.169,.111,stone,STONE,16,4)
	stem(p+Y*.84,p+Y*.937,.203,.347,brass,IRON,24,3)
	var center=p+Y*.937
	stem(center,center+Y*.016,.334,.0,c("26504f"),PAINT,32,4)
	for j in 32:
		var d=x*sin(TAU*j/32.)+z*cos(TAU*j/32.)
		metal(center+d*.316+Y*.01,center+d*(.194 if j%4==0 else .281)+Y*.012,.005,cream,3)
	metal(center+Y*.023,center+Y*.023+z*.184,.009,terracotta,3)
	metal(center+Y*.023,center+Y*.023-z*.184,.009,cream,3)
	ball(center+Y*.023,Vector3.ONE*.024,brass,IRON,3)
	solid(p,Vector3(.267,.0,.267),.981)
