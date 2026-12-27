extends "res://tools/east29_crops_writer.gd"
# Tree wells, glazed tubs, flowering shrubs, climbing bougainvillea
# and purple crape myrtle. Dimensions here are in metres.
func _initialize():
	rng.seed=124437
	reset()
	well()
	save("tree_curb",Vector3(.013,.047,.129))
	reset()
	pot()
	save("ceramic",Vector3(.009,.027,.073))
	reset()
	hedge()
	save("boxwood",Vector3(.011,.028,.067))
	reset()
	climber()
	save("bougainvillea",Vector3(.017,.048,.103))
	reset()
	myrtle()
	save("myrtle",Vector3(.028,.077,.183))
	print("Street nursery ",mass/1048576.," MiB")
	quit()

func revolve(points:Array,begin:float,end:float,segments:int,hue:Color,kind:float):
	var start=v.size()
	for k in points.size():
		var a=points[k]
		var b=points[mini(k+1,points.size()-1)]-points[maxi(k-1,0)]
		for j in segments+1:
			var t=float(j)/segments
			var angle=lerpf(begin,end,t)
			var out=around(angle)
			var normal=out*b.y-Y*b.x
			add(out*a.x+Y*a.y,normal,Vector2(t,k/float(points.size()-1)),hue,kind)
	for lod in 4:
		var skip=1<<lod
		var reduce=1 if lod<2 else (2 if lod==2 else 3)
		for k in range(0,points.size()-1,reduce):
			var lift=mini(points.size()-1-k,reduce)*(segments+1)
			for i in range(0,segments,skip):
				var a=start+k*(segments+1)+i
				var b=a+mini(segments-i,skip)
				panel(lod,a,b,a+lift,b+lift)

func well():
	# Segmented granite with bevelled arrises and a recessed iron grate.
	var edge=[Vector2(.937,-.15),Vector2(.937,.081),Vector2(.918,.106),Vector2(.761,.106),Vector2(.733,.077),Vector2(.733,.028),Vector2(.717,.01)]
	for i in 14:
		var tone=c("beb8ac")*r(.767,1.131)
		revolve(edge,i*TAU/14.+.003,(i+1)*TAU/14.-.003,5,tone,.063)
	revolve([Vector2(.752,.0),Vector2(.712,.031),Vector2(.04,.025),Vector2(.0,.025)],.0,TAU,28,c("695342"),.289)
	for radius in [.414,.543,.691]:
		var shape=[Vector2(radius+.016,.021),Vector2(radius+.016,.056),Vector2(radius-.016,.056),Vector2(radius-.016,.021)]
		revolve(shape,.0,TAU,32,c("434948"),.145)
	for j in 28:
		var d=around(j*TAU/28.)
		stem(d*.414+Y*.043,d*.687+Y*.043,.012,.018,c("49514d"),.141,5,2)
		if not j%3:ball(d*.672+Y*.059,Vector3(.019,.008,.019),c("916e49"),.149,2,7,3)
	for j in 16:
		var q=around(j*SPIN)*r(.41,.717)+Y*.058
		var side=around(r(-PI,PI))
		lamina(q,q+side*.121,side.cross(Y)*.031,c("aea241")*r(.47,1.13),.723,1,.014)

func pot():
	var lip=[
		Vector2(.257,-.041),Vector2(.267,.06),Vector2(.241,.07),
		Vector2(.253,.11),Vector2(.326,.237),Vector2(.356,.411),
		Vector2(.328,.514),Vector2(.348,.529),Vector2(.352,.571),
		Vector2(.321,.584),Vector2(.295,.564),Vector2(.289,.5)]
	revolve(lip,.0,TAU,36,c("956a46"),.761)
	for item in [Vector2(.337,.247),Vector2(.337,.493),Vector2(.353,.537)]:
		var edge=[item-Vector2(.004,.006),item+Vector2(.002,-.006),item+Vector2(.002,.007),item+Vector2(-.004,.007)]
		revolve(edge,.0,TAU,28,c("d8c49a"),.792)
	revolve([Vector2(.32,.516),Vector2(.221,.541),Vector2(.008,.548)],.0,TAU,24,c("675040"),.281)
	for j in 21:
		var d=around(j*SPIN)
		var root=d*.126+Y*.521
		var stem_tip=root+d*r(.047,.179)+Y*r(.16,.43)
		stem(root,stem_tip,.007,.003,c("49743a"),.337,4,2)
		for k in 5:
			var node=root.lerp(stem_tip,(k+.71)*.186)
			var dir=around(k*SPIN+j)
			var high=r(.026,.093)
			var green=c("567345").lerp(c("8fa644"),r(.0,.89))
			lamina(node,node+dir*.159+Y*high,dir.cross(Y)*.053,green,.431,4 if k%2 else 3,.039)
		if j%2:flower(stem_tip,.047,1)

func flower(p:Vector3,size:float,last:int=3):
	var tilt=around(r(.0,TAU))
	var tone=c("ed5f75")*r(.71,1.137)
	for i in 5:
		var side=around(i*1.257)
		var end=p+size*(side+Y*(.38+.51*side.dot(tilt)))
		lamina(p,end,side.cross(Y)*size*.479,tone,.613,last,-.016)
	if last>1:
		var heart=p+Y*.009
		lamina(heart-X*size*.23,heart+X*size*.23,Z*size*.229,c("ffe497"),.672,2,.006)

func spray(q:Vector3,size:float,count:int,shade:Color,keep:int=4):
	for j in count:
		var t=(j+.33)/count
		var d=around(j*SPIN)
		var axis=d*sqrt(maxf(.0,1.-pow(t*1.731-.967,2.)))+Y*(.91-t*1.77)
		var gain=size*r(.53,1.271)
		var middle=q+axis*gain*.56
		var tip=q+axis*gain+Y*size*.17
		lamina(middle-axis*.041,tip,d.cross(Y)*gain*.416,shade*r(.61,1.117),.441,keep if j%3==0 else (2 if j%2 else 3),.031*size)

func hedge():
	for i in 7:
		var root=X*(i-3)*.204-Y*.071
		var stem_tip=root+Y*r(.54,.812)
		stem(root,stem_tip,.031,.009,c("79623b"),.237,5,2)
		for j in 9:
			var d=around(j*SPIN+i)
			var p=root.lerp(stem_tip,r(.26,.84))
			var q=stem_tip+Z*r(-.234,.239)+d*r(.044,.147)-Y*(j%3)*.174
			var tint=c("2a5c32").lerp(c("689036"),clampf(q.y,.0,1.))
			stem(p,q,.009,.003,c("5b7339"),.326,4,1)
			spray(q,.217,17,tint)
			if j%3==0:flower(q+d*.081+Y*.139,r(.031,.063),2)

func climber():
	# Narrow supports sit just in front of the wall. The shoots follow
	# the trellis, then spill over the top of a white rendered garden wall.
	var wood=c("957b58")
	for x in [-.911,.0,.911]:
		stem(Vector3(x,-.131,.0),Vector3(x,2.283,.0),.019,.016,wood,.219,6,3)
	for j in 6:
		var y=Y*(.41+j*.347)
		stem(y-X*.937,y+X*.937,.011,.011,c("6b705c"),.14,5,2)
	for i in 8:
		var origin=X*(i-3.5)*.111-Y*.146
		var path=[]
		var widths=[]
		var reach=r(1.47,2.69)
		var tip=X*(i-3.5)*.336+Y*reach+Z*.119
		for j in 14:
			var t=j/13.
			var p=origin.lerp(tip,t)+X*(.141*sin(.79*j+i)) + Z*.047*sin(1.36*j)
			path.append(p)
			widths.append(.018*(1.-t)+.004)
			if j<2:continue
			var d=X*(1. if j%2 else -1.)
			var b=p+d*r(.136,.341)+Y*r(.036,.216)+Z*.071
			stem(p,b,.004,.002,c("68833d"),.312,3,2)
			spray(b,.171,13,c("448043").lerp(c("77ac4e"),t*.71))
			if j%3==0 or (t>.58 and i%2):
				for k in 4:
					var peak=b+around(k*SPIN)*.074+Y*r(-.137,.153)+Z*.074
					flower(peak,r(.039,.073),3)
		pipe(path,widths,5,wood,.234,4)

func myrtle():
	var bark=c("a27a58")
	for i in 5:
		var axis=around(i*SPIN)
		var root=axis*.147-Y*.319
		var crest=axis*r(.737,1.39)+Y*r(2.73,3.53)
		var shoulder=Y*1.781+axis*.427
		var join=axis*.191+Y*.846
		pipe([root,join,shoulder,crest],[.131,.084,.069,.036],9,bark,.227,4,1.,.181)
		for j in 7:
			var d=axis.rotated(Y,(j-3.)*.57)
			var knot=shoulder.lerp(crest,j/6.)
			var elbow=knot+d*.451+Y*r(.41,.77)
			var tip=elbow+d*.392+Y*r(.24,.57)
			pipe([knot,elbow,tip],[.042,.031,.014],6,bark,.218,3)
			for l in 4:
				var p=elbow.lerp(tip,r(.11,1.091))
				var b=p+around(l*SPIN)*r(.169,.367)+Y*r(.14,.526)
				stem(p,b,.014,.007,bark,.23,4,2)
				var tint=c("49773d").lerp(c("96ad57"),r(.11,.7))
				spray(b,.376,23,tint)
				if l%2:
					for m in 12:
						var bud=b+around(m*SPIN)*r(.061,.263)+Y*r(.041,.381)
						flower(bud,.107,3 if m%3==0 else 2)
