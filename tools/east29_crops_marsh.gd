extends "res://tools/east29_crops_writer.gd"
# Shallow littoral shelf, colonising plants, iris flowers and a scattering
# of naturally eroded pebbles. Plots on flat rice land retain their levees.
func _initialize():
	rng.seed=809473
	reset()
	shelf()
	save("littoral",Vector3(.031,.067,.159))
	reset()
	iris()
	save("iris",Vector3(.016,.031,.064))
	reset()
	sedge()
	save("sedge",Vector3(.018,.041,.11))
	reset()
	stones()
	save("beach_stones",Vector3(.024,.048,.091))
	reset()
	duckweed()
	save("duckweed",Vector3(.016,.039,.087))
	quit()

func shelf():
	var rows=[[-1.22,-.069],[-.91,.072],[-.654,.124],[-.36,.153],[-.081,.189],[.083,.194],[.236,.167],[.519,.081],[.747,.037],[.966,-.053]]
	for i in 17:
		var x=i/16.
		for j in rows.size():
			var p=Vector3(x-.5,rows[j][1],rows[j][0])
			var a=rows[maxi(0,j-1)]
			var b=rows[mini(rows.size()-1,j+1)]
			var up=Vector3(.0,b[0]-a[0],a[1]-b[1])
			add(p,up,Vector2(x,j/9.),Color.WHITE,.14)
	for tier in 4:
		var step=1<<tier
		for i in range(0,16,step):
			for j in 9:
				var start=i*10+j
				panel(tier,start,start+1,start+10*step,start+1+10*step)

func iris():
	var low=c("365326")
	for i in 12:
		var start=v.size()
		var a=SPIN*i
		var d=around(a)
		var p=d*r(.027,.143)-Y*.031
		var length=r(.553,.936)
		var reach=r(.124,.353)
		var width=r(.018,.034)
		var col=low.lerp(c("91a344"),r(.23,.97))
		for j in 5:
			var t=j*.25
			var center=p+Y*(length*t-.116*t*t)+d*reach*t*t
			var side=d.cross(Y)*width*(1.01-t*t*t)
			for s in [-1.,1.]:
				add(center+side*s,Y*t-d,Vector2(.5+.5*s,t),col*(.491+.511*t),.341)
		for j in 4:panel(0,start+j*2,start+j*2+1,start+j*2+2,start+j*2+3)
		for j in 2:panel(1,start+j*4,start+j*4+1,start+j*4+4,start+j*4+5)
		for tier in [2,3]:triangle(tier,start,start+1,start+8)
	for i in 3:
		var d=around(i*SPIN+.42)
		var p=d*r(.034,.077)-Y*.047
		var head=p+d*.141+Y*r(.611,.987)
		stem(p,head,.008,.004,c("72973a"),.341,4,3)
		for j in 3:
			var dir=around(j*TAU/3.+i*.53)
			var side=dir.cross(Y)
			var col=c("edb525").lerp(c("ffe47b"),r(.13,.67))
			leaf(head,dir*.111+Y*.037,Y,.054,.083,col,.727,3,.021)
			leaf(head,dir*.039+Y*.087,side,.031,.017,col,.722,3,.011)
			lamina(head,head+dir*.061+Y*.019,side*.014,c("ad6c21"),.683,2,.021)
		ball(head,Vector3(.014,.022,.014),c("ffc829"),.66,2,6,4)

func sedge():
	for i in 43:
		var d=around(SPIN*i)
		var p=d*r(.016,.283)-Y*.034
		var angle=i*.119
		var height=r(.199,.541)
		var bend=r(.073,.317)
		var side=around(SPIN*i+PI*.5)
		var col=c("48612c").lerp(c("75983c"),r(.09,.93))
		var root=v.size()
		for j in 4:
			var t=j/3.
			var point=p+Y*(height*t-.47*bend*pow(t,3.))+d*bend*t*(.39+.61*t)
			var width=side*(.015-.014*t*t)
			for k in [-1.,1.]:add(point+width*k,Y*(.19+t)-d,Vector2(.5+.5*k,t),col*(.377+.641*t),.13)
		for j in 3:panel(0,root+2*j,root+2*j+1,root+2*j+2,root+2*j+3)
		panel(1,root,root+1,root+4,root+5)
		triangle(1,root+4,root+5,root+6)
		for tier in [2,3]:
			if tier==2 or i%2:triangle(tier,root,root+1,root+6)
		if i%7==0:
			var tip=p+d*bend+Y*height
			stem(p,tip,.0041,.003,c("89682b"),.314,4,2)
			lamina(tip,tip+Y*.079+d*.107,side*.021,c("bfab63"),.576,3,.024)

func stone(p:Vector3,scale:Vector3,lod:int):
	var start=v.size()
	var col=c("979888").lerp(c("726c61"),r(.1,.9))
	for i in 7:
		var angle=i*PI/6.
		var ring=pow(sin(angle) if i<6 else .0,.65)
		var height=sign(cos(angle))*pow(absf(cos(angle)),.711)
		for j in 9:
			var d=around(j*PI*.25)
			var direction=d*ring
			var q=direction*scale*(.896+.183*sin(j*PI*1.25+i*.31))+Y*height*scale.y
			q.y+=.146*q.x-.07*q.z
			add(p+q,(direction+Y*height)/scale,Vector2(j/8.,i/6.),col*(.761+.384*height),.511)
	grid(start,6,8,lod)

func stones():
	stone(Vector3(-.086,.013,-.039),Vector3(.497,.317,.363),4)
	for j in 8:
		var d=around(j*SPIN)
		var p=d*r(.33,.657)
		var size=r(.053,.231)
		stone(p,Vector3(1.,r(.417,.711),r(.61,1.31))*size,3 if j%2 else 2)

func duckweed():
	for i in 57:
		var u=around(i*SPIN)
		var center=u*sqrt(i)*.047
		center.y=r(.002,.012)
		var radius=r(.012,.057)
		var low=c("35632d").lerp(c("85a445"),r(.06,.84))
		var start=v.size()
		add(center,Y,Vector2(.5,.5),low*.61,.396)
		for j in 6:
			var d=around(j*PI/3.+i)
			var p=center+d*radius+Y*.003
			add(p,Y-d*.164,Vector2(.5+.5*d.x,.5+.5*d.z),low,.416)
		for j in 6:triangle(0,start,start+1+j,start+1+(j+1)%6)
		for tier in [1,2,3]:
			if tier>1 and (i%tier or radius<.021):continue
			triangle(tier,start+1,start+2,start+4)
			triangle(tier,start+1,start+4,start+6)
