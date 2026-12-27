extends "res://tools/east29_crops_writer.gd"
# Trees from the embankments and the humid coast, in world metres.
func _initialize():
	rng.seed=489546
	reset()
	dawn()
	save("dawnredwood",Vector3(.031,.076,.157))
	reset()
	fig()
	save("banyan",Vector3(.053,.116,.268))
	reset()
	willow()
	save("willow",Vector3(.037,.091,.174))
	reset()
	mandarin()
	save("mandarin",Vector3(.016,.053,.102))
	print("Silviculture ",mass/1048576.," MiB")
	quit()

func dawn():
	var bark=c("945836")
	var green=c("486a41")
	var line=[]
	var sizes=[]
	for j in 25:
		var t=j/24.
		line.append(Vector3(.124*sin(t*4.79),18.71*t-.36,.054*cos(9.23*t)))
		sizes.append(.296*(1.-t)+.191*exp(-t*24.83)+.037)
	pipe(line,sizes,16,bark,.079,4,1.,.163)
	for j in 8:
		var d=around(j*SPIN)
		var foot=line[1]
		pipe([foot,d*.346+Y*.17,d*.734-Y*.052,d*1.3-Y*.243],[.179,.151,.071,.031],8,bark,.079,3)
	for j in 89:
		var t=.127+.866*(j+r(.17,.68))/89.
		var a=j*SPIN
		var axis=around(a)
		var side=axis.cross(Y)
		var p=line[floori(t*24.)].lerp(line[ceili(t*24.)],fposmod(t*24.,1.))
		var reach=(1.-t)*r(2.837,4.79)+.196
		var up=lerpf(-.238,1.197,t)
		var elbow=p+(axis*.557+Y*(up*.284-.16))*reach
		var tip=p+(axis+Y*(up*.61))*reach
		var thickness=.079*(1.-t)+.029
		pipe([p,elbow,tip],[thickness,thickness*.618,.012],5,bark,.079,4)
		var hue=green.lerp(c("64934f"),t)*r(.717,1.13)
		for k in 13:
			var f=(k+.637)/13.
			var q=p.lerp(elbow,2.*f) if f<.5 else elbow.lerp(tip,(f-.5)*2.)
			var s=1. if k%2 else -1.
			var width=lerpf(.726,.162,f)*r(.8,1.174)
			var shoot=(side*width*s+axis*r(.273,.637)+Y*r(-.217,.48))
			var end=q+shoot
			lamina(q,end,axis*.243,hue,.421,4,.113)
			for m in 3:
				var sprig=shoot.rotated(Y,(m-1)*.617)
				var bud=q+shoot*.37
				var finish=bud+sprig*.67+Y*r(.08,.29)
				var across=sprig.normalized().cross(Y)
				lamina(bud,finish,across*.167,hue*r(.74,1.083),.481,3 if m!=0 else 4,.087)

func roots(base:Vector3,radius:float,count:int):
	for j in count:
		var outward=around(j*SPIN)
		var axis=outward.rotated(Y,r(-.69,.43))
		var end=axis*radius*r(1.19,2.71)
		var path=[base,outward*radius*.916+Y*.491,outward*radius*1.24+Y*.21,end-Y*.174,end+axis*.38-Y*.463]
		pipe(path,[radius*.54,radius*.47,radius*.341,radius*.237,.038],8,c("72553a"),.046,4,1.,.193)

func broad(q:Vector3,axis:Vector3,scale:float,hue:Color,leaf_count:int):
	var normal=axis.normalized()
	for j in leaf_count:
		var u=(j+.33)/leaf_count
		var value=1.-1.86*u
		var d=around(j*SPIN)*sqrt(maxf(.0,1.-value*value))+Y*value
		var span=(.26+.41*r(.3,1.))*scale
		var root=q+d*span*.37
		var reach=d*span+normal*.187*scale
		var side=reach.normalized().cross(Y)
		lamina(root,root+reach,side*r(.114,.209)*scale,hue*r(.591,1.082),.461,4 if j%3==0 else (3 if j%2==1 else 2),.134*scale)
		var stem_root=root+reach*.36
		lamina(stem_root,root+reach*.84-Y*.21*scale,side*.113*scale,hue*r(.673,1.169),.458,1,.037*scale)

func fig():
	var bark=c("775e43")
	var green=c("45633a")
	var bole=[-Y*.81,Y*.71,Y*1.61-X*.197,Y*2.27+Z*.139,Y*3.26+X*.198,Y*4.93]
	pipe(bole,[1.18,.851,.661,.594,.489,.123],16,bark,.047,4,1.,.24)
	roots(Y*1.63,1.24,13)
	for limb in 10:
		var axis=around(limb*SPIN)
		var secondary=axis.rotated(Y,r(-.68,.53))
		var start=bole[2+limb%3]
		var arch=Y*r(3.21,4.29)+axis*r(1.31,1.87)
		var reach=arch+secondary*r(1.86,3.47)+Y*r(.31,1.77)
		var tip=reach+Y*r(.72,1.91)+axis*r(.91,2.11)
		pipe([start,arch,reach,tip],[.329,.224,.169,.047],10,bark,.051,4,.841,.108)
		for fork in 6:
			var t=(fork+.034)/6.
			var root=arch.lerp(reach,t*2.) if t<.5 else reach.lerp(tip,(t-.5)*2.)
			var d=axis.rotated(Y,r(-1.797,1.724))
			var elbow=root+d*r(.42,.981)+Y*r(.21,1.061)
			var end=elbow+Y*r(.26,1.83)+axis*r(.19,.84)
			pipe([root,elbow,end],[.103,.076,.026],6,bark,.061,3)
			var color=green.lerp(c("829b4e"),r(.0,.69))
			broad(end,d,1.431,color,41)
			broad(elbow,d,1.16,color*.82,27)
			if fork%2:continue
			var hanging=arch.lerp(reach,.21+.18*fork)
			for rope in 4:
				var top=hanging+Vector3(r(-.073,.071),.0,r(-.074,.072))
				var drop=top.y+.673 if rope==0 and fork<4 else r(.67,3.72)
				var bottom=top-Y*drop
				var middle=top.lerp(bottom,.53)+Vector3(r(-.107,.14),.0,r(-.163,.14))
				var width=.091 if rope==0 and fork<4 else .017
				pipe([top,middle,bottom],[width,width*.71,width*.413],5,bark,.048,3 if rope==0 else 2)

func willow():
	var wood=c("684f31")
	var leaf=c("8fab49")
	var trunk=[-Y*.57,Y*.31,Y*1.16+.1*X,Y*1.91+X*.37,Y*2.64+X*.294]
	pipe(trunk,[.476,.321,.234,.216,.087],14,wood,.061,4,1.,.171)
	roots(Y*.73,.47,8)
	for j in 8:
		var d=around(SPIN*j)
		var q=trunk[2+j%2]
		var fork=q+d*r(.61,1.21)+Y*1.43
		var shoulder=fork+d*r(.48,1.21)+Y*r(1.12,2.46)
		var end=shoulder+Y*.41+d*.679
		pipe([q,fork,shoulder,end],[.151,.109,.069,.017],8,wood,.061,4)
		for k in 5:
			var root=fork.lerp(shoulder,k*.22+.081)
			var local=d.rotated(Y,r(-1.331,1.372))
			var b=root+local*r(.56,1.321)+Y*r(.38,1.431)
			var e=b+local*r(.531,1.224)-Y*.087
			pipe([root,b,e],[.044,.023,.009],5,wood,.063,3)
			var canopy_tip=e+local*.166-Y*.21
			for spray in 5:
				var branch=local.rotated(Y,(spray-2)*.731)
				var origin=root.lerp(e,.2*spray)
				var leaf_tone=leaf*r(.39,.86)
				lamina(origin,origin+branch*.69+Y*.37,branch.cross(Y)*.18,leaf_tone,.521,4,.04)
				lamina(e,canopy_tip+branch*.71,branch.cross(Y)*.14,leaf_tone,.511,4,.06)
			for tip in 4:
				var node=b.lerp(e,(tip+r(.1,.81))/4.)
				var arch=local.rotated(Y,r(-1.47,1.54))
				var length=r(.893,minf(4.56,node.y-.23))
				var turn=node+arch*r(.41,.936)-Y*.216
				var anchor=turn-Y*(length*.43)+arch*.18
				var tail=node+arch*.932-Y*length
				var line=[]
				var sizes=[]
				for i in 9:
					line.append(node.bezier_interpolate(turn,anchor,tail,i/8.))
					sizes.append(.011-i*.001)
				pipe(line,sizes,4,c("6f6e35"),.273,2)
				for i in 17:
					var f=(i+r(.21,.69))/17.
					var p=node.bezier_interpolate(turn,anchor,tail,f)
					var stem=arch.rotated(Y,i*SPIN)
					var blade=p+stem*r(.107,.184)-Y*r(.163,.47)
					var tone=leaf*r(.57,1.057)
					var detail=4 if i%2==0 else 3
					lamina(p,blade,stem.cross(Y)*.071,tone,.549,detail,.024)

func mandarin():
	var wood=c("6c4e31")
	var green=c("386330")
	var knot=Y*.456
	stem(-Y*.24,knot,.116,.073,wood,.076,8,4)
	for i in 9:
		var axis=around(i*SPIN)
		var elbow=knot+axis*.367+Y*r(.24,.53)
		var tip=elbow+axis*r(.22,.61)+Y*r(.46,1.267)
		pipe([knot,elbow,tip],[.071,.041,.017],6,wood,.039,4)
		for j in 4:
			var start=elbow.lerp(tip,j*.317)
			var d=axis.rotated(Y,r(-1.79,1.31))
			var branch=start+d*r(.21,.46)+Y*r(.21,.37)
			stem(start,branch,.019,.007,wood,.078,4,3)
			broad(branch,d,.58,green.lerp(c("809644"),r(.03,.5)),18)
			if j==0 or i%3:
				var p=branch-Y*.116
				var hue=c("ed850e").lerp(c("ffc343"),r(.0,.69))
				stem(branch,p,.009,.004,green,.24,4,2)
				ball(p,Vector3(.069,.059,.068),hue,.752,3,8,4)