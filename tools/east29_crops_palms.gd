extends "res://tools/east29_crops_writer.gd"
# Sea-facing coconut palms, broad-leaved bananas and moso bamboo.
# Split blades have their own midribs and curled, fraying tips.
func _initialize():
	rng.seed=795319
	for form in 2:
		reset()
		coconut(form)
		save("coconut"+str(form),Vector3(.038,.108,.253))
	reset()
	banana()
	save("banana",Vector3(.022,.071,.164))
	reset()
	bamboo()
	save("bamboo",Vector3(.023,.076,.18))
	print("Tropical meshes ",mass/1048576.," MiB")
	quit()

func coconut(form:int):
	var spine=[]
	var width=[]
	var knot=c("88684a")
	var high=11.17+form*2.32
	for i in 41:
		var t=i/40.
		var p=Vector3((1.81+form*.79)*t*t+.35*t,high*t-.72,.37*sin(t*4.71)*t)
		var ring=.142+.181*exp(-t*18.)+.064*smoothstep(.873,1.,t)
		spine.append(p)
		width.append(ring*(1.+.059*float(i%2)))
	pipe(spine,width,16,knot,.079,4,1.,.103)
	var crown=spine[-1]
	for i in 21:
		var a=i*SPIN+r(-.173,.139)
		var direction=around(a)
		var f=i/20.
		var rachis=crown+Y*(f*.437-.4)
		var span=sin((.343+.637*f)*PI)*r(3.4,4.21)
		var altitude=lerpf(-1.94,3.92,f)
		var end=rachis+direction*span+Y*altitude
		var shoulder=rachis+direction*(span*.44)+Y*(1.931+1.018*f)
		var outer=end+Y*1.537-direction*.56
		frond(rachis,shoulder,outer,end,direction,f)
	for i in 12:
		var d=around(i*SPIN)
		var p=crown-Y*r(.186,.47)+d*r(.157,.42)
		stem(crown,p,.021,.018,c("868438"),.24,5,2)
		ball(p,Vector3(.104,.153,.109),c("629331").lerp(c("967139"),r(.0,1.)),.786,3,10,6,.041)
	for i in 16:
		var d=around(i*SPIN)
		var base=crown-Y*r(.33,.9)
		var point=base+d*r(.17,.379)+Y*r(.11,.31)
		stem(base,point,.136,.084,knot,.076,6,3)

func frond(a:Vector3,b:Vector3,q:Vector3,end:Vector3,dir:Vector3,age:float):
	var tint=c("7c8234").lerp(c("748f31"),age)
	if age<.103:tint=tint.lerp(c("9a7646"),.69)
	var stem_axis=[]
	var widths=[]
	for j in 13:
		var t=j/12.
		stem_axis.append(a.bezier_interpolate(b,q,end,t))
		widths.append(lerpf(.056,.006,t))
	pipe(stem_axis,widths,6,tint*.91,.225,4)
	var side=dir.cross(Y)
	for s in [-1.,1.]:
		for j in 27:
			var t=(j+r(.08,.53))/31.+.091
			var p=a.bezier_interpolate(b,q,end,t)
			var along=(a.bezier_interpolate(b,q,end,t+.013)-p).normalized()
			var spread=pow(maxf(.03,sin(t*PI)),.61)
			var wide=r(.551,.813)*spread
			var length=r(.132,.391)
			var tip=p+side*(s*wide)+along*length-Y*r(.19,.63)*spread
			var tone=tint.lerp(c("abd152"),r(.04,.36))*r(.54,1.09)
			if j%7==0 and age<.48:tip.y-=.38
			var keep=4 if j%3==0 else (3 if j%2 else 2)
			lamina(p,tip,along*r(.061,.117),tone,.518,keep,.097*spread)
			if j%2==0:lamina(p,tip+side*s*.064-Y*.09,along*.034,tone*.86,.525,1,.17*spread)

func banana():
	for i in 3:
		var dir=around(SPIN*i)
		var foot=dir*(.0 if i==0 else .397)-Y*.29
		var h=[2.69,1.83,1.29][i]
		var stalk=foot+Y*h+dir*.16
		pipe([foot,foot+Y*.269,foot.lerp(stalk,.61),stalk],[.173,.217,.168,.104],10,c("77914a"),.252,4,1.,.086)
		for j in 10:
			var f=j/9.
			var a=SPIN*j+i*1.71
			var d=around(a)
			var start=stalk-Y*r(.04,.39)
			var extent=(.87+.16*h)*r(1.02,1.77)
			var root=start+d*.36+Y*.27
			var end=root+d*(extent*(1.-.267*f))+Y*extent*(f-.516)*1.54
			var q=root+d*extent*.53+Y*extent*(.581+f*.27)
			stem(start,root,.044,.03,c("79933f"),.231,6,3)
			banana_leaf(root,q,end,d,r(.224,.378),f)
	for i in 8:
		var a=i*SPIN
		var d=around(a)
		var bend=d*.31
		var tip=bend+Y*r(.37,.78)
		leaf(tip,(d+Y*.38)*.93,Y,.16,.74,c("955b2c"),.446,2)
	var stalk=Vector3(.223,2.21,.0)
	var p=stalk+Vector3(.61,-.27,.027)
	pipe([stalk,stalk+Vector3(.43,.26,.0),p,p-Y*.86],[.038,.034,.028,.017],6,c("607931"),.23,2)
	for j in 5:
		for i in 8:
			var dir=around(TAU*i/8.+j*.317)
			var a=p-Y*(.107*j)+dir*.031
			var middle=a+dir*.129+Y*.039
			var b=a+dir*.199+Y*.21
			pipe([a,middle,middle.lerp(b,.59)+dir*.031,b,b+Y*.027],[.021,.041,.037,.029,.008],6,c("939c23"),.748,2)
	ball(p-Y*.84,Vector3(.096,.231,.087),c("923342"),.742,3,10,8,.061)

func banana_leaf(root:Vector3,q:Vector3,end:Vector3,d:Vector3,width:float,age:float):
	var shoulder=root.lerp(q,.41)
	var elbow=q.lerp(end,.43)+Y*.36
	var edge=d.cross(Y)
	var axis=[]
	var widths=[]
	for k in 9:
		axis.append(root.bezier_interpolate(shoulder,elbow,end,k/8.))
		widths.append(lerpf(.029,.004,k/8.))
	pipe(axis,widths,6,c("89a53f"),.243,2)
	var tone=c("3a7c33").lerp(c("87aa43"),age)
	for side in [-1.,1.]:
		for i in 12:
			var cut=(i+r(.0,.139))/12.
			if i==0:cut=.0
			var t1=(i+1.)/12.
			var first=v.size()
			for t in [cut,t1]:
				var core=root.bezier_interpolate(shoulder,elbow,end,t)
				var tangent=(elbow.lerp(end,t)-shoulder.lerp(elbow,t)).normalized()
				var w=width*pow(maxf(.0,sin(t*PI)),.511)*r(.84,1.06)
				var q1=core+edge*side*w+d*w*.27-Y*w*r(.186,.586)
				var normal=(Y-d*.11+side*edge*.36).normalized()
				add(core,normal,Vector2(.5,t),tone*1.23,.451)
				add(q1,normal,Vector2(.5+.5*side,t),tone,.452)
			for lod in 3:panel(lod,first,first+1,first+2,first+3)
		var coarse=v.size()
		for t in [.0,.31,.68,1.]:
			var core=root.bezier_interpolate(shoulder,elbow,end,t)
			add(core,Y,Vector2(.5,t),tone,.452)
			add(core+edge*side*width*maxf(.1,sin(t*PI)),Y,Vector2(.5+side*.5,t),tone,.452)
		for k in 3:
			var a=coarse+k*2
			panel(3,a,a+1,a+2,a+3)

func bamboo():
	for i in 5:
		var dir=around(SPIN*i)
		var p=dir*(.071 if i==0 else r(.21,.43))-Y*.372
		var h=r(6.27,9.57)
		var lean=dir*r(.41,1.31)
		var moss=c("566435").lerp(c("9eaf57"),r(.071,.74))
		var points=[]
		var sizes=[]
		for k in 21:
			var t=k/20.
			var a=p+Y*h*t+lean*t*t
			var thickness=lerpf(.064,.019,t)
			for j in 3:
				points.append(a+Y*.02*j)
				sizes.append(thickness*(1.22 if j==1 else 1.))
			if k<8 or k%2:continue
			var branch=around(k*SPIN+i*2.473)
			var end=a+branch*r(.387,1.296)+Y*r(.079,.67)
			var elbow=a.lerp(end,.423)+Y*.178
			pipe([a,elbow,end],[.017,.013,.003],4,moss,.23,3)
			for j in 5:
				var b=elbow.lerp(end,j*.237)
				var shoot=branch.rotated(Y,r(-.78,1.08))
				var tip=b+shoot*r(.171,.737)+Y*r(-.31,.143)
				stem(b,tip,.008,.002,moss,.223,4,2)
				for m in 5:
					var run=shoot.rotated(Y,r(-1.184,.723))
					var stem_base=b.lerp(tip,.16+.21*m)
					var leaf_tip=stem_base+run*r(.24,.444)-Y*r(.047,.286)
					var color=moss.lerp(c("619a3b"),r(.26,.91))
					var last=4 if m%2==0 else 2
					lamina(stem_base,leaf_tip,run.cross(Y)*.047,color,.53,last,.043)
		pipe(points,sizes,8,moss,.179,4)
