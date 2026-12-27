extends RefCounted
# A berthed cargo ship. All deck drawings are measured up from mean water
# level. The gangway connects pier 17 and the working afterdeck in-world.
const IVORY="e5e6d9"
const TEAL="4e756d"
const SAFETY="e8b84f"
const DARK="26333a"
var k
var ship
var radio=Vector3(4.98,8.1,75.66)
var edge=Vector3(5.02,6.92,77.01)
var controls

func _init(parts,parent):
	k=parts
	ship=parent
	# Low-contrast steel plate, with bloom and darkening below scuppers.
	var mat=k.mats.rust.duplicate()
	mat.uv1_scale=Vector3.ONE/6.9
	mat.roughness=.72
	mat.metallic=.22
	k.mats["plate"]=mat
	k.component(ship,k.freighter(),Vector3.ZERO,2930.,Basis.IDENTITY,mat)
	k.frame=ship.transform
	deck()
	stack()
	bridge()
	for s in [-1.,1.]:
		lifeboat(s)
		markings(s)
	k.finish(1407.)
	k.frame=ship.transform
	gangway()
	radio_station()
	k.finish(441.)
	k.frame=ship.transform

func rail(a,b,spacing=1.85,paint=IVORY):
	var count=ceili(a.distance_to(b)/spacing)
	for j in [0,.5,1.]:
		var off=Vector3.UP*(.22+j*.88)
		k.beam(a+off,b+off,.077 if j==1 else .048,paint,"steel")
	for i in range(count+1):k.b(a.lerp(b,float(i)/count)+Vector3.UP*.56,Vector3(.064,1.12,.064),paint,"steel","pipe")

func deck():
	k.b(Vector3(.0,6.624,.0),Vector3(26.4,.389,144.),"697d73","plate")
	k.b(Vector3(0,6.682,78.8),Vector3(23.72,.281,13.69),TEAL,"plate")
	k.b(Vector3(0,8.55,60.),Vector3(23.3,3.861,29.7),"97aaa6","plate")
	k.b(Vector3(0,10.478,60.),Vector3(24.045,.21,30.25),"50655c","steel")
	k.solid(Vector3(0,6.05,.0),Vector3(27.69,1.54,149.4))
	k.solid(Vector3(0,6.052,79.59),Vector3(23.72,1.54,12.13))
	k.solid(Vector3(0,8.55,60.),Vector3(23.32,3.861,29.71))
	k.solid(Vector3(0,13.98,-9.),Vector3(25.16,14.3,106.9))
	k.solid(Vector3(0,17.17,61.),Vector3(22.42,13.19,15.122))
	rail(Vector3(-11.7,6.84,85.07),Vector3(11.7,6.84,85.07))
	k.solid(Vector3(0,7.38,85.13),Vector3(23.67,1.2,.135))
	rail(Vector3(-11.88,10.62,75.),Vector3(11.88,10.62,75.),1.84,SAFETY)
	k.b(Vector3(0,7.526,74.98),Vector3(23.28,.087,.145),TEAL,"steel")
	for s in [-1.,1.]:
		rail(Vector3(s*11.859,10.61,45.39),Vector3(s*11.859,10.61,75.),2.4,SAFETY)
		rail(Vector3(s*11.73,6.84,74.69),Vector3(s*11.73,6.84,78.85))
		rail(Vector3(s*11.73,6.84,81.72),Vector3(s*11.73,6.84,85.09))
		for z in [76.8,83.4]:
			k.solid(Vector3(s*11.73,7.36,z),Vector3(.124,1.15,3.18))
		if s<0:
			k.solid(Vector3(s*11.73,7.36,80.),Vector3(.124,1.15,3.68))
			rail(Vector3(s*11.73,6.84,78.84),Vector3(s*11.73,6.84,81.78))
		k.solid(Vector3(s*12.46,7.52,74.68),Vector3(1.91,1.48,.22))
		for n in 11:
			var z=46.1+n*2.72
			k.b(Vector3(s*11.74,8.703,z),Vector3(.163,.96,1.55),DARK,"glass")
			k.b(Vector3(s*11.795,9.217,z),Vector3(.29,.086,1.865),IVORY,"steel")
			k.b(Vector3(s*11.744,8.303,z+1.28),Vector3(.16,3.181,.177),TEAL,"steel")
		for i in 3:
			var x=s*(3.44+i*2.38)
			k.b(Vector3(x,8.631,74.905),Vector3(1.39,1.265,.155),"424f53","steel")
			for j in 9:k.b(Vector3(x,8.107+j*.135,75.04),Vector3(1.42,.078,.262),"889082","steel","box",Vector3(.436,0,0))
		winch(Vector3(8.02*s,6.833,82.02))
		k.b(Vector3(s*9.45,7.213,84.),Vector3(.82,.75,.82),DARK,"steel","round")
		k.b(Vector3(s*9.45,7.57,84.),Vector3(1.13,.124,1.13),SAFETY,"steel","round")
		for n in range(4):
			k.b(Vector3(s*9.45,7.146+.09*n,84.),Vector3(.935,.086,.935),"ab9168","wood","round")
		k.b(Vector3(s*10.29,8.472,75.02),Vector3(1.627,3.048,.11),IVORY,"steel")
		k.b(Vector3(s*10.29,8.472,75.138),Vector3(1.423,2.83,.115),TEAL,"steel")
		k.b(Vector3(s*10.29,8.794,75.212),Vector3(.62,.63,.056),DARK,"glass","round",Vector3(.5*PI,0,0))
		k.b(Vector3(s*10.65,7.91,75.274),Vector3(.27,.069,.13),IVORY,"steel")
		k.b(Vector3(s*10.29,10.113,75.34),Vector3(1.916,.083,.913),IVORY,"steel")
		k.b(Vector3(s*10.29,10.038,75.39),Vector3(.664,.08,.262),"ffe6ba","lamp_east")
		k.solid(Vector3(s*10.29,8.472,75.08),Vector3(1.617,3.07,.31))
	k.b(Vector3(.0,8.76,75.),Vector3(4.7,2.17,.221),"244452","plate")
	k.row_label("海  鸿   1 3 0 7",Vector3(.0,9.14,75.127),.462,"fff1ce",0.,149.)
	k.row_label("HAI HONG    /    CHENGWAN",Vector3(.0,8.35,75.124),.186,"e7e9d8",0.,93.)
	k.b(Vector3(0,6.951,83.34),Vector3(1.676,.257,1.76),IVORY,"plate")
	k.b(Vector3(0,13.664,83.34),Vector3(.162,13.36,.162),IVORY,"steel","taper")
	k.beam(Vector3(-2.61,7.,83.3),Vector3(0,15.,83.36),.044,DARK)
	k.beam(Vector3(2.66,7.,83.3),Vector3(0,15.,83.36),.044,DARK)
	k.b(Vector3(.0,20.42,83.34),Vector3(.233,.316,.233),"fb4624","tail_east","round")
	k.solid(Vector3(.0,7.124,83.34),Vector3(1.686,.709,1.76))

func winch(p):
	k.b(p+Vector3.UP*.17,Vector3(3.426,.323,1.952),TEAL,"plate")
	k.solid(p+Vector3.UP*.844,Vector3(3.42,1.69,1.95))
	for s in [-1.,1.]:
		k.b(p+Vector3(s*1.19,.885,.0),Vector3(.42,1.19,1.77),"607469","plate")
		k.b(p+Vector3(s*.93,1.124,.0),Vector3(1.696,.177,1.696),DARK,"steel","round",Vector3(0,0,PI*.5))
		k.b(p+Vector3(s*1.46,1.133,.0),Vector3(.521,.625,.521),SAFETY,"steel","round",Vector3(0,0,PI*.5))
	for i in 13:
		k.b(p+Vector3(-.788+i*.132,1.133,.0),Vector3(1.28,.13,1.28),"c3ab86","wood","round",Vector3(0,0,PI*.5))

func stack():
	# A raked casing around four exhaust uptakes. Separate open, soot-
	# blackened collars keep the silhouettes readable against the bridge.
	var base=Vector3(.0,10.53,71.9)
	var rise=13.15
	var soot=k.revolve("uptake",[[.0,.487],[1.97,.481],[2.,.547],[2.16,.547],[2.16,.386],[1.14,.384]],["2d363b","455153","273339","162027","101c22"],16)
	var rings=[]
	for row in [[0.,3.14,2.91],[1.56,3.088,2.82],[1.63,3.18,2.905],[1.8,3.16,2.90],[1.87,3.,2.78],[8.93,2.71,2.216],[9.68,2.69,2.231],[12.92,2.48,1.942],[13.,2.549,1.993],[rise,2.58,1.998],[rise,.1,.1]]:
		var ring=PackedVector3Array()
		for j in 28:
			var t=TAU*j/28.
			ring.append(Vector3(cos(t)*row[1],row[0],sin(t)*row[2]+row[0]*.109))
		rings.append(ring)
	var casing=k.surface(rings,28,["616e6d","c4c5b4","dfd1a7","91342a","bf4733","f6d491","27323b","464d4b","283334","152124"],false)
	k.component(ship,casing,base,1534.,Basis.IDENTITY,k.stripe)
	for s in [-1.,1.]:
		for d in [-1.,1.]:k.component(ship,soot,base+Vector3(s*.981,rise-.018,1.46+d*.731),990.)
		k.b(base+Vector3(s*2.214,6.04,2.3),Vector3(.073,10.75,.073),IVORY,"steel","pipe",Vector3(.044,0,0))
		for j in 18:
			k.b(base+Vector3(s*.422,.44+j*.768,3.12+j*.027),Vector3(.079,.763,.079),IVORY,"steel","pipe",Vector3(.041,0,0))
		k.b(base+Vector3(s*2.908,4.4,-.114),Vector3(.508,6.58,.53),IVORY,"steel","pipe")
		k.b(base+Vector3(s*2.906,7.795,-.115),Vector3(.758,.288,.758),DARK,"steel","pipe")
	for j in 40:
		k.b(base+Vector3(0.,.35+j*.344,3.12+j*.012),Vector3(.87,.056,.067),IVORY,"steel")
	k.b(base+Vector3(0.,.777,2.854),Vector3(4.383,.949,.24),"444e48","plate")
	for i in 4:k.b(base+Vector3(.0,.453+i*.206,3.006),Vector3(4.16,.11,.269),"9eaca7","steel","box",Vector3(.35,0,0))

func bridge():
	for j in 5:
		var y=11.77+j*2.609
		var top=j==4
		var width=25.96 if top else 22.42
		k.b(Vector3(.0,y,61.),Vector3(width,2.608,15.122),IVORY,"stucco")
		k.b(Vector3(.0,y+1.246,61.),Vector3(width+.673,.192,15.79),"cbd3c8","steel")
		k.b(Vector3(.0,y+1.34,61.),Vector3(width+.74,.086,15.84),TEAL,"steel")
		for s in [-1.,1.]:
			var panes=8 if top else 6
			for i in panes:
				var z=61.+(i-(panes-1)*.5)*(13.27/panes)
				var x=s*(width*.5+.032)
				var l=1.434 if top else .858
				var h=1.161 if top else .845
				k.b(Vector3(x,y+.125,z),Vector3(.104,h+.21,l+.201),TEAL,"steel")
				k.b(Vector3(x+s*.084,y+.125,z),Vector3(.08,h,l),"ffdf95" if (i+3*j)%7==0 else "274652","lamp_east" if (i+3*j)%7==0 else "glass")
				k.b(Vector3(x+s*.151,y+.706,z),Vector3(.447,.087,l+.335),IVORY,"steel")
			for i in range(-6,7):
				var x=i*(1.885 if top else 1.556)
				if not top and (i==0 or absi(i)==5):continue
				var size=Vector3(1.64,1.171,.083) if top else Vector3(.867,.884,.075)
				var p=Vector3(x,y+.119,61.+s*7.615)
				k.b(p,size+Vector3(.177,.169,.046),TEAL,"steel")
				k.b(p+Vector3.BACK*(s*.081),size,"294650","glass")
				k.b(p+Vector3(.0,size.y*.5+.149,s*.113),Vector3(size.x+.26,.071,.367),IVORY,"steel")
			var h=y+1.441
			if top:
				rail(Vector3(s*12.885,h,53.3),Vector3(s*12.885,h,68.75))
				rail(Vector3(-12.872,h,61.+s*7.741),Vector3(12.872,h,61.+s*7.741))
				for m in 2:
					var p=Vector3(s*(10.81-m*3.3),h,60.41+3.81*m)
					k.b(p+Vector3.UP*.712,Vector3(.16,1.486,.16),IVORY,"steel","pipe")
					k.b(p+Vector3.UP*1.84,Vector3(1.268,1.288,1.268),IVORY,"base","ball")
					k.b(p+Vector3.UP*1.747,Vector3(1.306,.084,1.306),TEAL,"steel","round")
			else:
				k.b(Vector3(10.55*s,y,68.79),Vector3(.122,2.56,.137),TEAL,"steel")
				k.b(Vector3(10.55*s,y-1.01,68.791),Vector3(.18,.135,.19),IVORY,"steel")
				k.b(Vector3(11.45*s,y,54.322),Vector3(.107,2.612,.108),TEAL,"steel")
	rail(Vector3(-11.43,10.59,45.17),Vector3(11.43,10.59,45.17))
	for s in [-1.,1.]:
		k.beam(Vector3(s*6.41,23.806,62.),Vector3(0,30.261,59.),.047,DARK)
		k.b(Vector3(s*9.64,26.218,54.94),Vector3(.114,5.293,.112),IVORY,"steel","taper")

func lifeboat(s):
	# Enclosed freeboard, rubber strake, windowed cabin and falls.
	var p=Vector3(s*12.86,14.47,67.54)
	var rings=[]
	for row in [[-4.09,.1,.375],[-3.48,.678,.806],[-2.29,.95,1.],[1.523,1.,1.],[3.21,.828,.88],[3.852,.06,.71]]:
		var ring=PackedVector3Array()
		for pt in [Vector2(-.61,-.777),Vector2(-1.16,-.24),Vector2(-1.22,.0),Vector2(-1.1,.39),Vector2(-.69,.98),Vector2(.0,1.134),Vector2(.69,.98),Vector2(1.1,.39),Vector2(1.22,.0),Vector2(1.16,-.24),Vector2(.61,-.777),Vector2(.0,-.84)]:
			ring.append(Vector3(pt.x*row[1],pt.y*row[2],row[0]))
		rings.append(ring)
	k.component(ship,k.surface(rings,12,["e25822","f07020","fb8328","e56a18","c85015"]),p,621.,Basis.IDENTITY,k.stripe)
	for side in [-1.,1.]:
		var d=Vector3(side,0,0)
		for j in range(5):
			var v=Vector3(d.x*.898,.629,-1.446+j*.693)
			k.b(p+v,Vector3(.125,.32,.451),"303d40","glass","box",Vector3(0,0,.572*side))
		k.b(p+d*1.21,Vector3(.079,.161,4.626),DARK,"steel")
		for z in [-2.13,2.29]:
			var at=Vector3(s*11.48,10.64,p.z+z)
			var arm=Vector3(s*12.87,17.007,p.z+z)
			k.beam(at,at+Vector3.UP*6.,.17,IVORY,"steel","box")
			k.beam(at+Vector3.UP*5.906,arm,.21,IVORY,"steel","box")
			k.beam(at+Vector3.UP*4.506,arm,.13,TEAL,"steel")
			k.beam(arm,Vector3(p.x+d.x*.97,p.y+.14,p.z+z),.057,DARK)
			k.b(p+Vector3(.0,-.619,z),Vector3(1.864,.14,.139),DARK,"steel")
	k.b(p+Vector3(0,1.203,.868),Vector3(.94,.234,1.06),IVORY,"steel")

func markings(s):
	rail(Vector3(s*13.61,6.765,-56.),Vector3(s*13.61,6.765,57.42),3.52)
	for n in 4:
		var p=Vector3(s*13.988,5.26,51.+n*1.984)
		k.b(p,Vector3(.183,.489,1.282),DARK,"steel")
		k.b(p+Vector3.UP*.255,Vector3(.259,.09,1.424),IVORY,"steel")
	for i in 13:
		var z=-50.+i*8.71
		var b=Vector3(s*(14.-.005*maxf(.0,z-22.)),5.82,z)
		k.b(b,Vector3(.134,.481,.78),"2a3331","plate")
		k.b(b+Vector3.DOWN*.48,Vector3(.074,.741,.336),"644a3c","plate")
	k.row_label("海 鸿   1 3 0 7",Vector3(14.106*s,4.118,52.),.781,"e6dec1",PI*.5*s,197.)
	k.row_label("HAI HONG 1307",Vector3(14.108*s,3.36,52.),.323,"e6dec1",PI*.5*s,132.)

func gangway():
	# A padded shoe spans the raised curb. At each approach the mesh
	# and walkable plane share the same endpoints and gradient.
	var at=Vector3(11.38,6.816,80.264)
	var top=Vector3(20.455,11.095,80.264)
	var flat=Vector3(21.21,11.095,80.264)
	var shore=Vector3(22.76,10.526,80.264)
	var path=[at,top,flat,shore]
	for i in 3:
		var a=path[i]
		var b=path[i+1]
		var v=b-a
		var angle=atan2(v.y,v.x)
		var mid=(a+b)*.5
		var rot=Vector3(0,0,angle)
		k.b(mid-Vector3.UP*.087,Vector3(v.length()+.024,.177,2.274),TEAL,"plate","box",rot)
		k.solid(mid-Vector3.UP*.089,Vector3(v.length()+.06,.175,2.274),null,rot)
		var steps=ceili(v.length()/.33)
		for j in steps:
			var q=a.lerp(b,(.5+j)/steps)
			k.b(q,Vector3(.057,.028,2.177),"d4c6a0","steel","box",rot)
		for side in [-1.,1.]:
			var offset=Vector3.BACK*side*1.068
			rail(a+offset,b+offset,1.32,SAFETY)
			k.solid(mid+offset+Vector3.UP*.521,Vector3(v.length(),1.037,.107),null,rot)
			k.beam(a+offset,b+offset,.226,IVORY,"steel","box")
	var q=Vector3(21.5,10.64,78.615)
	k.b(q+Vector3.UP*.977,Vector3(.115,2.36,.115),TEAL,"steel","pipe")
	k.b(q+Vector3.UP*1.81,Vector3(.128,.719,2.376),"1c4748","steel")
	k.row_label("海鸿 1307  登船口",q+Vector3(.072,1.82,0),.207,"fff6e2",PI*.5,48.)
	k.solid(q+Vector3.UP*.91,Vector3(.18,2.16,.18))
	k.b(q+Vector3(.0,2.26,.0),Vector3(.225,.193,.225),"ffc75c","lamp_east","round")

func radio_station():
	var p=radio
	k.b(p+Vector3.DOWN*.286,Vector3(2.322,.175,1.316),TEAL,"plate")
	k.b(p+Vector3.UP*.035,Vector3(1.98,.561,.76),"4e5657","steel")
	k.b(p+Vector3(.33,.115,.394),Vector3(.746,.266,.077),"0c3335","glass")
	k.row_label("海岸电台   /   16",p+Vector3(.33,.131,.437),.071,"98eacb",0.,24.)
	for i in 4:k.b(p+Vector3(-.788+.172*i,.155,.393),Vector3(.127,.074,.127),IVORY,"steel","round",Vector3(PI*.5,0,0))
	for i in 9:k.b(p+Vector3(-.816+i*.186,-.074,.393),Vector3(.13,.095,.086),"ddc298" if i<7 else "955543","steel")
	for s in [-1.,1.]:
		k.b(p+Vector3(.954*s,-.83,0),Vector3(.232,.927,1.018),DARK,"steel")
	k.solid(p+Vector3(0,-.419,.0),Vector3(2.28,1.64,1.292))
	k.b(p+Vector3(-1.046,1.024,-.247),Vector3(.042,2.629,.042),DARK,"steel","taper")
	k.b(p+Vector3(.0,1.504,-.468),Vector3(2.89,.541,.113),DARK,"steel")
	k.row_label("E    港 口 无 线 电",p+Vector3(.0,1.506,-.389),.223,"ffe9c5",.0,43.)
	k.b(p+Vector3(.0,1.94,.14),Vector3(3.27,.092,1.967),TEAL,"plate","box",Vector3(.062,0,0))
	k.b(p+Vector3(.0,1.85,.877),Vector3(.89,.08,.147),"fff6ca","lamp_east")
