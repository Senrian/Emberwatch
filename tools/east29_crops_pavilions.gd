extends "res://tools/east29_crops_fieldwork.gd"
const FILE="res://assets/east29_fields/lookouts.res"
func _initialize():
	configure()
	var places=JSON.parse_string(FileAccess.get_file_as_string("res://assets/east29_fields/easements.land"))
	for row in places.lookouts:
		begin(row)
		match int(row.id):
			207:pavilion()
			209:hide()
			212:camp()
			216:windpark()
			220:arch()
			223:bridge()
		props()
		finish()
		plant_trail()
	var object=Resource.new()
	object.set_meta("stations",stations)
	var status=ResourceSaver.save(object,FILE,ResourceSaver.FLAG_COMPRESS)
	print("Viewpoints ",status,". ",stations.size()," locations, ",segments," treads, ",mass/1048576.," MiB.")
	quit(status)

func pavilion():
	walk(Vector3(-4.32,0,0),2.17,1)
	deck(Vector2(8.64,7.6),1,Vector3.ZERO,3.13,-1)
	bench(Vector3(-.63,0,.713),2.17,.0,true)
	bench(Vector3(2.011,0,.0),2.13,-PI*.5)
	var red=c("8d381f")
	var green=c("23635d")
	for i in 4:
		var dir=Basis(Y,i*PI*.5)
		var x=dir.x
		var z=dir.z
		var q=(x+z)*2.526
		metal(q-Y*.17,q+Y*.271,.277,stone,4,STONE)
		metal(q+Y*.223,q+Y*.35,.236,stone,4,STONE)
		stem(q+Y*.31,q+Y*3.15,.163,.146,red,TIMBER,14)
		metal(q+Y*.364,q+Y*.461,.179,brass,3)
		metal(q+Y*2.653,q+Y*2.723,.171,brass,3)
		timber(q+Y*3.027,q-5.052*x+Y*3.027,.246,.269,red)
		timber(q+Y*2.869,q-5.052*x+Y*2.869,.231,.086,green)
		timber(q+Y*2.805,q-5.052*x+Y*2.805,.199,.023,brass,IRON,3)
		for axis in [-x,-z]:
			timber(q+Y*2.374,q+axis*.71+Y*2.947,.124,.149,red)
			for j in 3:
				var d=axis*(.219+j*.17)
				timber(q-d+Y*(3.16+.104*j),q+d+Y*(3.16+.104*j),.182,.11,green if j%2 else red)
		solid(q,Vector3(.157,.0,.157),3.31)
		var light=q+(x+z)*.334
		lantern(light+Y*3.12)
		var length=3.681
		var rows=19
		var cols=34
		for j in cols+1:
			var a=float(j)/cols
			var course=[]
			var radii=[]
			for k in rows+1:
				var t=k/float(rows)
				var crest=hip(x,z,a,t,length)
				course.append(crest)
				radii.append(.063*(.21+.79*t))
				if not k and j%4==0:continue
				if j==0 or k==0:continue
				var b=(j-1.)/cols
				var lower=(k-1.)/rows
				var tint=c("555653").lerp(c("333b3b"),r(.05,.91))
				plate(hip(x,z,b,lower,length),hip(x,z,a,lower,length),hip(x,z,b,t,length),crest,tint,TILE)
			pipe(course,radii,5,c("505251"),TILE,2)
			if j%3==0:
				for pair in [[0,7],[7,14],[14,17],[17,19]]:
					timber(course[pair[0]]-Y*.149,course[pair[1]]-Y*.149,.073,.127,red)
				metal(course[-1]-z*.061,course[-1]+z*.109,.073,c("443e37"),2,TILE)
		var ribs=[]
		var widths=[]
		for j in 22:
			var t=j/21.
			ribs.append(hip(x,z,1.,t,length)+Y*(.093+.349*pow(t,11.)))
			widths.append(.123-.037*t)
		pipe(ribs,widths,8,c("424746"),TILE)
		ball(ribs[-1],Vector3(.116,.17,.11),brass,IRON,3,8)
	metal(Y*5.311,Y*5.851,.104,brass)
	ball(Y*5.69,Vector3(.24,.26,.24),c("6a5c3e"),IRON)
	ball(Y*6.,Vector3(.137,.216,.137),brass,IRON)
	timber(Vector3(-2.724,2.81,-.769),Vector3(-2.724,2.81,.769),.096,.436,c("1e3f3e"))
	nameplates.append(["听雨亭",Vector3(-2.781,2.81,0),-PI*.5,.281])

func hip(x:Vector3,z:Vector3,crossing:float,t:float,length:float):
	var side=crossing*2.-1.
	var flap=.471*pow(absf(side),3.)*pow(t,4.)
	var y=5.641-3.327*t+1.021*t*t+flap
	return (z+x*side)*(.064+length*t)+Y*y

func lantern(top:Vector3):
	var base=top-Y*.54
	metal(top,base,.009,brass,2)
	ball(base,Vector3(.181,.237,.181),crimson,LUMEN,4,14,10,.083)
	for h in [-1.,1.]:
		metal(base+Y*h*.203,base+Y*h*.253,.097,brass)
	metal(base-Y*.25,base-Y*.412,.023,crimson,FABRIC,2)

func hide():
	walk(Vector3(.0,.0,-3.5),2.196,0,true)
	deck(Vector2(7.7,7.),0)
	bench(Vector3(.0,.0,.717),1.93,.0,true)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var q=Vector3(3.21*s,.0,2.34*t)
			timber(q-Y*.071,q+Y*3.31,.136,.139,charcoal,IRON)
			timber(q+Y*2.21,q-X*s*.597+Y*2.971,.087,.087,wood)
			solid(q,Vector3(.071,.0,.071),3.05)
		for j in 7:
			var post=Vector3(3.19*s,.0,(j-3.)*.531)
			timber(post+Y*.389,post+Y*1.384,.13,.091,wood)
			timber(post+Y*2.016,post+Y*3.184,.13,.091,wood)
		timber(Vector3(3.19*s,1.372,-2.366),Vector3(3.19*s,1.372,2.366),.29,.067,oak)
		timber(Vector3(3.19*s,2.017,-2.366),Vector3(3.19*s,2.017,2.366),.143,.096,wood)
		wall(Vector3(3.19*s,.0,-2.366),Vector3(3.19*s,.0,2.366),1.387)
		timber(Vector3(-3.68,3.127,2.344*s),Vector3(3.68,3.127,2.344*s),.129,.2,charcoal,IRON)
	for j in 28:
		var q=Vector3((j-13.5)*.262,3.321,.0)
		timber(q-Z*2.93,q+Z*2.93,.186,.164,wood.lerp(oak,r(.0,.37)))
	for j in 4:
		var post=Vector3(-2.64+1.76*j,.0,2.917)
		timber(post+Y*.11,post+Y*.947,.073,.073,charcoal,IRON)
	timber(Vector3(-2.72,.981,2.91),Vector3(2.72,.981,2.91),.331,.074,oak)

func camp():
	walk(Vector3(.0,.0,-4.6),2.37,2)
	deck(Vector2(16.4,9.2),2,Vector3.ZERO,2.57)
	bench(Vector3(1.1,.0,.21),2.36,.0,true)
	bench(Vector3(3.63,.0,-.317),1.78,-PI*.5)
	bench(Vector3(6.61,.0,1.07),2.12,-.41)
	tent(Vector3(-4.79,.0,-.613))
	lifering(Vector3(7.13,.0,3.927))
	at=Vector3(1.03,.0,2.237)

func tent(p:Vector3):
	var fabric=c("d79847")
	var band=c("627057")
	var radius=2.09
	var step=32
	for j in step:
		var a=TAU*(j+.5)/step
		var u=Vector3(sin(a),.0,cos(a))
		var b=TAU*(j+1.5)/step
		var v2=Vector3(sin(b),.0,cos(b))
		var rib=j%4==0
		var poles=[]
		var gauges=[]
		for k in 11:
			var t=k*.1
			var s=(k+1.)*.1
			var low=p+u*(1.-t*.957)*radius+Y*(.053+2.61*t*t*.517+1.261*t)
			var high=p+u*(1.-s*.957)*radius+Y*(.053+2.61*s*s*.517+1.261*s)
			var low2=p+v2*(1.-t*.957)*radius+Y*(.053+2.61*t*t*.517+1.261*t)
			var high2=p+v2*(1.-s*.957)*radius+Y*(.053+2.61*s*s*.517+1.261*s)
			poles.append(low+u*.013)
			gauges.append(.013)
			if k==10:continue
			if cos(a)>.817 and k<8:continue
			var tint=band if k<2 or k==9 else fabric
			plate(low,low2,high,high2,tint*r(.957,1.063),FABRIC)
		if rib:
			pipe(poles,gauges,5,rail,IRON,3)
			if cos(a)<.377:
				var peg=p+u*2.691
				metal(peg,peg+Y*.091,.016,rail,2)
				metal(peg+Y*.081,poles[7],.009,cream,2,FABRIC)
		if cos(a)<.817:wall(p+u*radius,p+v2*radius,.89)
		plate(p,p+u*radius+Y*.037,p+v2*radius+Y*.037,p+v2*radius+Y*.037,dark,FABRIC)
	ball(p+Y*2.627,Vector3(.184,.086,.184),band,FABRIC)
	metal(p,p+Y*2.61,.041,oak,3,TIMBER)
	for i in [-1.,1.]:
		var k=p+X*.537*i+Y*.099
		ball(k,Vector3(.397,.084,1.41),c("4f674e") if i<0. else c("696967"),FABRIC,3,14,9)
		ball(k-Z*1.13+Y*.093,Vector3(.35,.11,.22),cream,FABRIC)
	var hook=p+Z*2.316+X*1.49
	timber(hook,hook+Y*1.774,.046,.046,rail,IRON)
	metal(hook+Y*1.757,hook-X*.41+Y*1.757,.024,rail,3)
	lantern(hook-X*.311+Y*1.757)

func lifering(p:Vector3):
	timber(p,p+Y*1.729,.087,.087,charcoal,IRON)
	var q=p+Y*1.316-Z*.073
	for k in 32:
		var a=TAU*k/32.
		var b=TAU*(k+1.)/32.
		var r0=X*cos(a)+Y*sin(a)
		var r1=X*cos(b)+Y*sin(b)
		metal(q+r0*.314,q+r1*.314,.064,cream if k%8<2 else terracotta,3,FABRIC)

func windpark():
	for z in range(14):
		for x in range(42):
			var a=Vector3(x-21.,.0,z-17.57)
			var b=a+X
			var d=a+Z
			var e=d+X
			a.y=parking_y(a)
			b.y=parking_y(b)
			d.y=parking_y(d)
			e.y=parking_y(e)
			plate(a,b,d,e,c("646464"),TAR)
			hit(a,b,d,e)
			if z==13:retainer(d,e)
			if x==0:retainer(a,d)
			if x==41:retainer(e,b)
	for x in range(-6,7):
		var q=Vector3(x*2.827,.019,-5.29)
		if x==0:continue
		timber(q,q-Z*4.74,.107,.018,cream,PAINT,3)
		if x==-1 or x==-6:continue
		var stop=q-X*1.414-Z*.841
		timber(stop-X*.697,stop+X*.697,.186,.151,charcoal,IRON)
		for direction in [-1.,1.]:
			var band=stop+X*direction*.416
			timber(band-X*.073,band+X*.073,.191,.154,brass,PAINT,3)
	for ix in [-1.,1.]:
		timber(Vector3(21.*ix,.012,-4.74),Vector3(2.816*ix,.012,-4.74),.127,.02,cream,PAINT)
		var start=Vector3(6.11*ix,.0,-4.86)
		var end=Vector3(20.11*ix,.0,-4.86)
		timber(start+Y*.411,end+Y*.411,.061,.143,rail,IRON)
		wall(start,end,.619)
		for j in 9:
			var q=Vector3((3.42+j*2.047)*ix,.0,-4.86)
			metal(q-Y*.3,q+Y*.689,.071,rail)
			metal(q+Y*.48,q+Y*.552,.073,brass,2,PAINT)
			wall(q-X*.063,q+X*.063,.673)
	var p=Vector3(-15.07,0,-5.717)
	metal(p-Y*.2,p+Y*2.617,.041,rail)
	timber(p-X*.386+Y*2.273,p+X*.386+Y*2.273,.07,.803,c("1862ab"),PAINT)
	nameplates.append(["P",p+Y*2.273-Z*.041,PI,.576])
	wall(p-X*.046,p+X*.046,2.531)
	approach=Vector3(.0,.0,-12.3)
	path.append(root_p+axes*approach)
	path.append(root_p-axes.z*4.58)
	min_clearance=-ground(approach)
	deck(Vector2(11.6,9.18),2,Vector3.ZERO,5.077)
	bench(Vector3(-1.277,0,.063),2.17,.0,true)
	bench(Vector3(1.61,0,.063),2.17)
	notice(Vector3(-4.47,.0,-3.315),PI,site.name,"风场公路  /  观景停车带")
	shade(Vector3(.0,.0,-1.133),4.16,2.497,c("e6d8b1"))

func parking_y(q:Vector3):
	var y=ground(q)+.044
	return lerpf(y,.0,smoothstep(-17.61,-13.57,q.z))

func retainer(a:Vector3,b:Vector3):
	var foot=a-Y*maxf(.246,a.y-ground(a)+.451)
	var end=b-Y*maxf(.246,b.y-ground(b)+.451)
	plate(a,b,foot,end,stone,STONE)
	hit(a,b,foot,end)

func shade(p:Vector3,x:float,z:float,tint:Color):
	var corners=[p+Vector3(x,3.37,z),p+Vector3(-x,3.871,z),p+Vector3(-x,3.31,-z),p+Vector3(x,4.126,-z)]
	var center=p+Y*2.894
	for i in 4:
		var a=corners[i]
		var b=corners[(i+1)%4]
		var base=Vector3(a.x,p.y,a.z)
		metal(base-Y*.061,a+Y*.161,.072,rail)
		metal(base-Y*.031,base+Y*.097,.116,rail)
		metal(a-Y*.061,a+Y*.017,.084,brass)
		solid(base,Vector3(.081,.0,.081),a.y-p.y)
		for j in 12:
			var c0=j/12.
			var c1=(j+1.)/12.
			var u=a.lerp(b,c0)
			var v2=a.lerp(b,c1)
			var left=u.lerp(center,.067+.197*sin(c0*PI))
			var right=v2.lerp(center,.067+.197*sin(c1*PI))
			metal(left,right,.017,cream,3,FABRIC)
			if j==0:metal(a,left,.019,rail)
			for m in 9:
				var t=m/9.
				var s=(m+1.)/9.
				var l=left.lerp(center,t)-Y*.194*sin(t*PI)
				var r2=right.lerp(center,t)-Y*.194*sin(t*PI)
				var l2=left.lerp(center,s)-Y*.194*sin(s*PI)
				var r3=right.lerp(center,s)-Y*.194*sin(s*PI)
				plate(l,r2,l2,r3,tint,FABRIC)

func arch():
	walk(Vector3(.0,.0,-3.55),2.09,2)
	deck(Vector2(9.36,7.1),2)
	bench(Vector3(-2.787,.0,-.381),2.01,.274,true)
	bench(Vector3(2.817,.0,-.381),2.01,-.274)
	lifering(Vector3(4.11,.0,2.896))
	for dir in [-1.,1.]:
		var q=Vector3(dir*3.897,.0,-2.963)
		timber(q,q+Y*2.239,.089,.087,rail)
		metal(q+Y*2.173,q+Y*2.347,.119,cream,3,LUMEN)
		metal(q+Y*2.34,q+Y*2.386,.177,charcoal,3)
		solid(q,Vector3(.06,.0,.06),2.427)

func bridge():
	walk(Vector3(4.93,.0,.0),2.019,2)
	deck(Vector2(9.86,7.62),2,Vector3.ZERO,2.621,1)
	bench(Vector3(-.477,.0,.337),2.41,PI-.254,true)
	bench(Vector3(-2.811,.0,.062),2.011,PI-.581)
	shade(Vector3(-.387,.0,.163),3.818,2.611,c("c8dae1"))
	at=Vector3(.171,.0,-1.912)
