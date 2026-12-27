extends "res://tools/east29_crops_writer.gd"
# Rural grass verges, fallow fields, damp gullies and sandy shore.
# A tuft is one small clump with wavy, narrowing ribbons. Side shoots
# and seed heads have separate colours and paired detail levels.
func _initialize():
	rng.seed=411905
	grass()
	daisy()
	taro()
	hymenocallis()
	morning_glory()
	pebbles()
	print("Understory ",mass/1048576.," MiB")
	quit()

func blade(root:Vector3,axis:Vector3,high:float,reach:float,fall:float,width:float,tone:Color,last:int=3,kind:float=.127):
	var side=axis.cross(Y)
	var first=v.size()
	var twist=r(-1.057,.694)
	var sweep=r(-.187,.21)
	var tip=root
	for j in 5:
		var f=j*.25
		var center=root+Y*(high*f-fall*f*f*f)+axis*reach*f*f+side*sweep*f*reach
		var edge=side.rotated(axis,twist*f*.711)*width*(1.-pow(f,4.2)*.964)
		var norm=(Y*(.11+.861*f)-axis).rotated(axis,twist*f*.54)
		var tint=tone*(.447+.621*f)
		add(center-edge,norm,Vector2(.0,f),tint*.92,kind)
		add(center+edge,norm+side*.23,Vector2(1.,f),tint,kind)
		tip=center
	for j in 4:
		var a=first+2*j
		panel(0,a,a+1,a+2,a+3)
	if last>=2:
		panel(1,first,first+1,first+4,first+5)
		triangle(1,first+4,first+5,first+8)
	if last>=3:
		triangle(2,first,first+1,first+8)
		triangle(2,first+1,first+9,first+8)
	if last>=4:triangle(3,first,first+1,first+8)
	return tip

func grass():
	reset()
	for j in 39:
		var p=around(j*SPIN)*r(.031,.417)-Y*.037
		var axis=around(j*4.137)
		var height=r(.176,.427)
		var green=c("617d33").lerp(c("b5be52"),r(.01,.937))
		var last=4 if j%3==0 else (3 if j%2 else 2)
		blade(p,axis,height,r(.073,.291),height*r(.17,.57),r(.007,.015),green,last)
		if j%8:continue
		var top=blade(p,axis,height+.294,.11,.076,.003,c("90a052"),3,.21)
		var shade=c("c5b166").lerp(c("eecc89"),r(.14,.77))
		var point=top+axis*r(.037,.084)+Y*.096
		lamina(top,point,axis.cross(Y)*.012,shade,.536,3,.019)
		lamina(top,point,axis*.014,shade,.536,2,.011)
		for i in 7:
			var origin=top.lerp(point,i*.133)
			var d=around(i*SPIN)
			lamina(origin,origin+d*.01+Y*.021,d.cross(Y)*.003,shade*r(.84,1.13),.537,1)
	save("foxtail",Vector3(.006,.014,.033))

func daisy():
	reset()
	for j in 8:
		var p=around(j*SPIN)*r(.07,.217)-Y*.046
		var out=around(j*SPIN+.417)
		var axis=out.cross(Y)
		var high=r(.23,.51)
		var top=p+out*r(.06,.18)+Y*high
		var green=c("517b39").lerp(c("8da436"),r(.0,.83))
		lamina(p,top,axis*.006,green,.212,4,.019)
		lamina(p,top,out*.004,green,.212,3,.019)
		for i in 8:
			var side=around(i*SPIN+j)
			var root=p.lerp(top,.156+.081*i)
			var tip=root+side*r(.051,.119)+Y*r(.031,.117)
			lamina(root,tip,side.cross(Y)*.023,green,.354,4 if i%2 else 2,.015)
		var petals=11 if j%3 else 9
		var yellow=c("f2ba39")
		var tint=c("fff1d4") if j%3 else yellow
		ball(top,Vector3(.016,.011,.016),yellow,.615,2,7,4,.061)
		for i in petals:
			var side=around(TAU*i/petals)
			var end=top+side*r(.028,.053)+Y*r(-.013,.018)
			lamina(top,end,side.cross(Y)*.011,tint*r(.817,1.183),.71,4 if i%3==0 else 2,.008)
	save("aster",Vector3(.009,.021,.049))

func taro():
	reset()
	for j in 9:
		var axis=around(j*SPIN)
		var foot=axis*.037-Y*.107
		var high=r(.48,1.19)
		var scale=r(.27,.53)
		var top=foot+axis*r(.18,.72)+Y*high
		var mid=foot.lerp(top,.61)-axis*.071
		var tone=c("476d37").lerp(c("799039"),r(.0,.81))
		pipe([foot,mid,top],[.029,.019,.01],6,c("779149"),.237,3)
		var origin=v.size()
		var turn=r(-.419,.261)
		for k in 9:
			var f=k/8.
			var span=pow(maxf(.0,sin(PI*f)),.657)*scale*.651
			var center=top+axis*((f-.24)*scale*1.91)+Y*(scale*(.057+.157*sin(PI*f)-f*f*.61))
			for i in 7:
				var t=i/3.-1.
				var edge=axis.cross(Y)*t
				var dip=absf(t)*(.099*sin(PI*f)+turn*t*(1.-f))
				var p=center+edge*span+Y*(scale*dip+.017*sin(2.31*k+1.618*i))
				p-=axis*scale*.316*absf(t)*exp(-11.*absf(f-.182))
				var normal=Y+axis*(f*.91-.31)-edge*.36
				var tint=c("9fba5b") if i==3 else tone
				add(p,normal,Vector2(.5+t*.5,f),tint,.419)
		for level in 4:
			var stride=1<<level
			var gap=mini(stride,3)
			for k in range(0,8,stride):
				for i in range(0,6,gap):
					var a=origin+k*7+i
					var b=a+stride*7
					panel(level,a,b,a+gap,b+gap)
	save("taro",Vector3(.011,.029,.067))

func hymenocallis():
	reset()
	for j in 30:
		var d=around(j*SPIN)
		var p=d*r(.021,.183)-Y*.073
		var tone=c("275939").lerp(c("63863b"),r(.014,.879))
		blade(p,d,r(.57,.97),r(.42,.76),r(.31,.481),r(.023,.039),tone,4 if j%2 else 3,.171)
	for j in 3:
		var d=around(j*SPIN)
		var base=d*.091-Y*.079
		var end=base+d*.147+Y*r(.784,1.16)
		stem(base,end,.016,.009,c("7a9f52"),.242,7,2)
		for i in 7:
			var axis=around(i*SPIN)
			var root=end+axis*.061+Y*.052
			stem(end,root,.006,.003,c("aac569"),.244,3,2)
			for k in 6:
				var tip=root+around(k*PI/3.)*.091+Y*r(-.013,.061)
				leaf(root,tip-root,Y,.009,.021,c("fff4de"),.723,3,.027)
			for k in 3:
				var out=around(2.*PI*k/3.)
				lamina(root,root+out*.031+Y*.07,out.cross(Y)*.002,c("d9cb56"),.614,2,.009)
	save("spiderlily",Vector3(.013,.029,.051))

func morning_glory():
	reset()
	var green=c("447339")
	for i in 4:
		var dir=around(i*SPIN)
		var side=dir.cross(Y)
		var path=[]
		var diam=[]
		for j in 15:
			var p=dir*(j*.079)+Y*.027+side*(sin(.747*j)*.101)
			path.append(p)
			diam.append(.0037)
			if not j%2:continue
			var axis=around(j*SPIN)
			var tip=p+axis*.163+Y*.053
			leaf(p,tip-p,Y,.076,.026,green*r(.71,1.27),.388,3,.013)
			if j%3:continue
			var flower=p+side*.059+Y*.113
			stem(p,flower,.005,.003,c("38652a"),.24,4,2)
			var start=v.size()
			for k in 4:
				var f=k/3.
				var middle=flower+Y*(f*.081)
				var span=.009+.037*f*f
				var hue=c("65125a").lerp(c("f495b7"),f)
				for m in 11:
					var out=around(TAU*m/10.)
					var q=middle+out*span+Y*(cos(m*PI)*.006*f)
					add(q,Y-out*.37,Vector2(.1*m,f),hue,.791)
			grid(start,3,10,3)
		pipe(path,diam,4,c("76493a"),.226,2)
	save("morning_glory",Vector3(.007,.014,.034))

func pebbles():
	reset()
	for j in 43:
		var t=r(.011,.093)
		var axis=around(j*SPIN)
		var center=axis*r(.031,.84)+Y*t*.037
		var hue=c("82705b").lerp(c("cec1a1"),r(.0,1.))
		var radii=Vector3(t*r(.67,1.41),t*r(.31,.71),t)
		ball(center,radii,hue,.926,3 if t>.063 else 2,6,4,.17)
	save("shingle",Vector3(.008,.017,.031))
