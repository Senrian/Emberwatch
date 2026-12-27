extends "res://tools/east29_crops_writer.gd"
# Pak choi in rosettes, a row of spring onions, staked cherry tomatoes
# and Thai melon vines. All produce shares the orchard's colour channels.
func _initialize():
	rng.seed=248911
	cabbage()
	spring_onion()
	tomato()
	melon()
	quit()

func cabbage():
	reset()
	for i in 22:
		var t=i/21.
		var out=around(i*SPIN)
		var root=out*r(.009,.017)-Y*.037
		var dir=out*lerpf(.276,.013,pow(t,.74))+Y*(.164+.13*t+r(-.046,.057))
		var side=out.cross(Y)
		var tint=c("47933e").lerp(c("c9e16a"),pow(t,1.91))
		var last=4 if i%3==0 else 2
		var start=v.size()
		var arc=dir*.26
		var back=out*.137*sin(t*PI)*.81
		for j in 8:
			var a=j/7.
			var rib=root+dir*a+back*sin(a*PI)+Y*(.059*sin(a*PI)-.079*a*a*(1.-t))
			var wide=(.013+.109*pow(maxf(.0,sin(a*PI*.84)),1.19))*(1.-.48*t)
			for k in 5:
				var u=k*.5-1.
				var bump=absf(u)*(.016+.009*sin(j*2.37+k*.873))
				var normal=(Y*dir.dot(out)-out*dir.y).normalized()
				var p=rib+side*u*wide+normal*bump*a
				var col=c("dce789").lerp(tint,clampf((absf(u)*2.14+a*.78)*(.33+.83*a),.0,1.))
				add(p,normal-side*u*.29,Vector2(.5+.5*u,a),col,.489)
			if j==3:arc=rib
		for tier in last:
			var stride=1<<tier
			var skip=mini(stride,4)
			for j in range(0,7,stride):
				for k in range(0,4,skip):
					var a=start+j*5+k
					var b=a+mini(stride,7-j)*5
					panel(tier,a,b,a+skip,b+skip)
		stem(root,arc,.019,.008,c("d4dd8d"),.227,5,2)
	save("pakchoi",Vector3(.009,.027,.068))

func spring_onion():
	reset()
	for i in 7:
		var root=Vector3(r(-.118,.12),-.039,r(-.121,.123))
		var heart=root+Y*r(.079,.146)
		stem(root,heart,.015,.009,c("d1df9e"),.267,7,3)
		for k in 5:
			var axis=around(k*SPIN+i)
			var radius=r(.004,.009)
			var t=heart+Y*r(.21,.411)+axis*r(.014,.123)
			var mid=heart.lerp(t,.61)+Y*.041-axis*.017
			pipe([heart,mid,t],[radius,radius*.81,.001],5,c("4a7d48").lerp(c("8dbb55"),r(.0,.93)),.479,4 if k==0 else 2)
	save("scallion",Vector3(.007,.015,.027))

func tomato():
	reset()
	var cane=Vector3(.11,.0,.0)
	stem(cane-Y*.149,cane+Y*1.54,.018,.011,c("aa9259"),.186,7,4)
	var last=-Y*.09
	for i in 13:
		var side=around(i*SPIN)
		var p=Y*(.095+i*.094)+side*.039+X*(i*.007)
		var end=p+side*r(.189,.353)+Y*.053
		stem(last,p,.011,.008,c("55853b"),.218,5,4)
		var color=c("36662b").lerp(c("80aa38"),r(.13,.83))
		stem(p,end,.007,.002,color,.241,4,3)
		for k in 7:
			var root=p.lerp(end,k*.126+.194)
			var out=side.cross(Y)*(1. if k%2 else -1.)
			if k==6:out=side
			var d=out*r(.067,.137)+Y*r(.014,.044)+side*.069
			leaf(root,d,Y,.036,.041,color,.467,4 if k%3==0 else 2)
		if i in [2,5,7,9,11]:
			var bunch=p+side*.18-Y*.037
			stem(p,bunch,.006,.004,c("51862c"),.224,5,3)
			for k in 6:
				var off=around(k*SPIN)*r(.051,.071)
				var fruit=bunch+off-Y*(.041+.019*k)
				stem(bunch,fruit,.003,.002,color,.245,4,2)
				var tone=c("cf391d").lerp(c("f47c28"),r(.0,.87))
				if i>9:tone=c("a9c13c")
				ball(fruit,Vector3(.038,.041,.038),tone,.783,3 if k%2 else 4,8,5,.029)
				for m in 4:
					var tip=fruit+Y*.041
					lamina(tip,tip+around(m*1.57)*.026-Y*.009,around(m*1.57+1.57)*.005,color,.309,1)
		if i in [2,6,10]:
			stem(p,cane+Y*p.y,.007,.007,c("ab5d39"),.253,6,2)
		last=p
	save("tomato",Vector3(.009,.024,.066))

func melon():
	reset()
	var last=-Y*.146
	for i in 16:
		var p=Y*(.08+i*.116)+around(i*2.27)*.027
		var side=around(i*SPIN)
		var end=p+side*r(.093,.157)+Y*r(.01,.063)
		stem(last,p,.008,.007,c("638438"),.228,6,3)
		stem(p,end,.006,.005,c("709039"),.227,5,2)
		var color=c("578c32").lerp(c("869e39"),r(.0,.81))
		for k in [-1,0,1]:
			var d=side.rotated(Y,k*.741)*(.192-absf(k)*.064)
			leaf(end,d+Y*.067,Y,.061,.084,color,.491,3 if k else 4)
		if i%4==0:
			var start=p
			for k in 17:
				var tendril=p+Y*(.006*k)+(X*cos(.87*k)+Z*sin(.87*k))*.019+side*(.004*k)
				stem(start,tendril,.002,.002,color,.211,3,1)
				start=tendril
		if i in [4,10]:
			var fruit=p+side*.119-Y*.228
			stem(p,fruit+Y*.122,.007,.009,c("688535"),.217,7,3)
			ball(fruit,Vector3(.117,.143,.117),c("74a342"),.918,4,16,10,.013)
			for k in 4:
				var path=[]
				var diam=[]
				for j in 15:
					var a=PI*j/14.
					var q=around(k*PI/4.)*cos(a)*.123-Y*(.15*sin(a))
					path.append(fruit+q)
					diam.append(.0026)
				pipe(path,diam,3,c("ccb591"),.309,2)
			for sign_dir in [-1,1]:
				stem(fruit+side*.127*sign_dir,Y*2.12,.003,.002,c("baa678"),.309,3,2)
		last=p
	stem(Y*2.131,Vector3(.0,.019,.0),.004,.004,c("b8bbaa"),.236,4,3)
	save("melon",Vector3(.012,.027,.073))
