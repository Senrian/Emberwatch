extends "res://tools/east29_crops_writer.gd"
# 7 x 24 polytunnel, 3 x 4 steel utility hut. The near end (+Z) is open.
const CURVE=32
const ARCH=16
const CUTS=Vector3(.024,.081,.214)

func _initialize():
	rng.seed=41923
	greenhouse()
	shed()
	quit()

func hoop(a:float,z:float,delta:float=.0)->Vector3:
	var theta=PI*(a-.5)
	return Vector3((3.469+delta)*sin(theta),1.17+(2.09+delta)*cos(theta),z)

func wire(a:Vector3,b:Vector3,rad:float,tint:String="819298",last:int=3):
	stem(a,b,rad,rad,c(tint),.13,8,last)

func flat(a:Vector3,b:Vector3,d:Vector3,e:Vector3,tint:Color,family:float,last:int=4):
	var index=v.size()
	var normal=(d-a).cross(b-a).normalized()
	var width=a.distance_to(b)
	var high=a.distance_to(d)
	add(a,normal,Vector2.ZERO,tint,family)
	add(b,normal,Vector2(width,.0),tint,family)
	add(d,normal,Vector2(.0,high),tint,family)
	add(e,normal,Vector2(width,high),tint,family)
	for lod in last:panel(lod,index,index+1,index+2,index+3)

func greenhouse():
	reset()
	for k in ARCH+1:
		var z=24.*k/ARCH-12.
		var path=[Vector3(-3.469,-.19,z)]
		var radii=[.027]
		for i in CURVE+1:
			path.append(hoop(float(i)/CURVE,z))
			radii.append(.026)
		path.append(Vector3(3.469,-.19,z))
		radii.append(.027)
		pipe(path,radii,8,c("939f9c"),.13,4 if k%4==0 else 3)
		if k%2==0:wire(Vector3(-2.881,2.248,z),Vector3(2.881,2.248,z),.016,"8b9b9c",3)
	for s in [-1.,1.]:
		for end in [-1.,1.]:
			var x=s*3.447
			wire(Vector3(x,.131,9.*end),Vector3(x,1.157,12.*end),.016)
			wire(Vector3(s*.963,-.12,end*12.),Vector3(s*.963,3.142,end*12.),.037,"8b989e",4)
		wire(Vector3(s*3.466,.16,-12.),Vector3(s*3.466,.16,12.),.029,"a2aca8",4)
		wire(Vector3(s*2.19,.123,-11.61),Vector3(s*2.19,.123,11.61),.022,"223031",3)
		wire(Vector3(s*1.19,.123,-11.61),Vector3(s*1.19,.123,11.61),.022,"223031",3)
		for d in [1.19,2.19]:
			wire(Vector3(s*d,2.241,-12.),Vector3(s*d,2.241,12.),.009,"495957",3)
		wire(Vector3(s*3.501,.51,-12.),Vector3(s*3.501,.51,12.),.052,"8a9eae",3)
		for z in [-10.5,-6.,-1.5,3.,7.5,10.5]:
			wire(Vector3(s*2.19,.103,z),Vector3(s*1.19,.103,z),.015,"202929",2)
	for j in 5:
		var q=hoop(j*.25,-12.,-.019)
		wire(q,q+Z*24.,.029,"929c9f",4 if not j%2 else 3)
	for k in 5:
		var end=Vector3(.0,2.433+k*.055,12.)
		wire(end-X*.969,end+X*.969,.048,"bdcece",3)
	wire(Vector3(-.949,2.343,12.),Vector3(.949,2.343,12.),.041,"737f81",4)
	for sign_dir in [-1.,1.]:
		wire(Vector3(sign_dir*.82,2.751,12.063),Vector3(sign_dir*.82,2.276,12.063),.017,"248d85",2)
	surface(CUTS)
	clear()
	var sheet=c("cbe3df")
	for k in ARCH:
		var start=v.size()
		for j in 7:
			var t=j/6.
			var z=24.*(k+t)/ARCH-12.
			for i in CURVE+1:
				var u=float(i)/CURVE
				var angle=PI*(u-.5)
				var normal=Vector3(sin(angle),cos(angle),.0)
				var sag=.044-.064*sin(t*PI)+.009*sin(z*5.+angle*21.)*sin(t*PI)
				var p=hoop(u,z,sag)
				add(p,normal,Vector2(8.9*u,z),sheet,.93)
		grid(start,6,CURVE)
	for s in [-1.,1.]:
		var y=Vector3(s*3.498,-.151,-12.)
		flat(y,y+Z*24.,y+Y*1.341,y+Y*1.341+Z*24.,sheet*.79,.921)
		for i in CURVE:
			var a=hoop(float(i)/CURVE,s*12.,.03)
			var b=hoop(float(i+1)/CURVE,s*12.,.03)
			var h=2.389 if s>.0 and i>=13 and i<19 else -.173
			var q=a
			var l=b
			q.y=h
			l.y=h
			flat(q,l,a,b,sheet*.937,.893)
	save("greenhouse",CUTS)

func sheet_metal(base:Vector3,length:Vector3,rise:Vector3,tint:Color):
	var count=maxi(1,roundi(length.length()/.154))
	var side=rise.cross(length).normalized()
	var index=v.size()
	var shift=[.0,.0,.021,.021,.0]
	var u=[.0,.191,.336,.67,.82]
	for k in 2:
		for i in count*5+1:
			var a=i%5
			var t=(int(i/5)+u[a])/count
			var p=base+rise*k+length*t+side*shift[a]
			var normal=(side+length.normalized()*[.0,-.33,-.24,.24,.33][a]).normalized()
			add(p,normal,Vector2(t*length.length(),k*rise.length()),tint*(.953+.034*cos(float(i))),.37)
	var stride=count*5+1
	for k in 4:
		var skip=[1,5,15,35][k]
		for i in range(0,count*5,skip):
			var a=index+i
			var b=a+mini(skip,count*5-i)
			panel(k,a,b,a+stride,b+stride)

func plank(p:Vector3,along:Vector3,depth:float,tone:Color):
	var rise=Y*depth
	var side=along.normalized().cross(Y)*.124
	flat(p,p+along,p+side,p+side+along,tone,.64,3)
	flat(p,p+along,p-rise,p+along-rise,tone*.76,.64,3)
	flat(p+side,p+side+along,p+side-rise,p+side+along-rise,tone*.76,.64,3)
	flat(p,p+side,p-rise,p+side-rise,tone*.63,.64,2)
	flat(p+along,p+along+side,p+along-rise,p+along+side-rise,tone*.63,.64,2)

func shed():
	reset()
	var white=c("c0c8c7")
	var jade=c("297799")
	for s in [-1.,1.]:
		var corner=Vector3(s*1.47,-.25,-2.)
		for z in [-2.,.0,2.]:
			var pole=Vector3(s*1.47,-.25,z)
			wire(pole,pole+Y*(2.747+z*.073),.053,"57717a",4)
		wire(corner+Y*.41,corner+Y*.41+Z*4.,.044,"666d69")
		wire(corner+Y*2.53,corner+Y*2.819+Z*4.,.053,"63777c",4)
		for j in 4:
			var p=corner+Z*j
			sheet_metal(p,Z,Y*(2.76+.073*(j-1.51)),white)
			for h in [.4,1.863,2.31]:
				var bolt=p+X*s*.042+Y*h
				ball(bolt,Vector3(.013,.018,.018),c("61717a"),.135,2,6,4)
		var outer=Vector3(1.483*s,-.25,2.)
		var post=Vector3(s*.721,-.25,2.)
		wire(post,post+Y*2.829,.051,"325c73",4)
		sheet_metal(post,outer-post,Y*2.869,white)
		wire(post+Y*2.483,outer+Y*2.483,.031,"496a7a",3)
		wire(Vector3(1.681*s,2.342,-2.19),Vector3(1.681*s,2.673,2.34),.055,"2a6584",4)
	sheet_metal(Vector3(-1.47,-.27,-2.),X*2.94,Y*2.593,white*.779)
	sheet_metal(Vector3(-.72,2.211,2.),X*1.44,Y*.394,white)
	wire(Vector3(-1.5,2.21,2.01),Vector3(1.5,2.21,2.01),.056,"315f77",4)
	var rise=Vector3(.0,.331,4.53)
	sheet_metal(Vector3(-1.68,2.342,-2.19),X*3.36,rise,jade)
	for j in 6:
		var p=Vector3(-1.679,2.315,-2.19)+rise*(.2*j)
		wire(p,p+X*3.358,.046,"376685",4)
	pipe([Vector3(1.577,2.267,-2.131),Vector3(1.59,2.191,-2.19),Vector3(1.59,.122,-2.19),Vector3(1.59,.064,-2.359)], [.063,.063,.069,.069],10,c("829997"),.13,3)
	for d in [-1.,1.]:
		for z in [-1.191,-1.76]:
			var foot=Vector3(d*1.099,-.06,z)
			wire(foot,foot+Y*.915,.041,"78664f",3)
	for j in 6:
		plank(Vector3(-1.26,.867,-1.839+j*.131),X*2.52,.068,c("ac8255")*r(.79,1.18))
	for j in 5:
		var p=Vector3(-1.23+j*.266,.87,-1.64)
		var tone=c("a64e32").lerp(c("b77742"),r(.0,.7))
		pipe([p,p+Y*.176,p+Y*.18,p+Y*.21,p+Y*.21,p+Y*.176],[.076,.103,.112,.112,.098,.096],12,tone,.249,2)
		ball(p+Y*.17,Vector3(.096,.022,.096),c("493322"),.238,2,10,4,.087)
	save("shed",CUTS)
