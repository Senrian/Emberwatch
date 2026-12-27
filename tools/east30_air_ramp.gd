extends "res://tools/east30_air_mesh.gd"
# A piston-aircraft service ramp. Baggage sacks are sewn shut, laid at
# different angles and lashed to a luggage cart beside a small electric tug.
const BAGS=["b7aa87","968365","967559","867f62","aca48b"]
const TUFF="334d59"

func mail(p,index):
	push(p,Vector3(.014*sin(index*8.),index*2.435,.037))
	var color=BAGS[index%BAGS.size()]
	var bag=[]
	for a in [[.0,.196],[.047,.254],[.197,.273],[.291,.251],[.389,.193],[.447,.106],[.489,.081],[.518,.116],[.55,.111]]:
		var row=[]
		for i in 15:
			var t=i*TAU/15.
			var fold=1.+.076*sin(3.*t+index*4.6)+.017*sin(7.*t+index)+.089*a[0]*cos(9.*t)
			row.append(Vector3(cos(t)*a[1]*fold+a[0]*.123,a[0]+.009*sin(t*3.),sin(t)*a[1]*.782*fold))
		bag.append(row)
	skin(bag,color,CANVAS)
	for j in [0,5,11]:
		var seam=[]
		for row in bag:seam.append(row[j])
		cord(seam,.0041,"62534a",ROPE,5)
	ring(Vector3(.06,.474,.0),UP,.091,.011,"9c7144",ROPE,12,5,.846)
	frame(Vector3(.08,.328,.168),X,UP,Vector2(.136,.103),.008,.009,"e4d8b7",PAPER)
	pop()

func luggage():
	for s in [-1.,1.]:
		var side=X*s
		for z in [-.873,.873]:
			var axle=Z*z+UP*.217
			rod(axle,axle+side*.692,.044,DARK,METAL,7)
			cart_wheel(axle+side*.717,side,.217)
		var gate=side*.688
		for j in range(-2,3):
			var at=gate+Z*.532*j
			strut(at+UP*.427,at+UP*1.211,.029,TUFF,METAL,7)
		for h in [.453,.717,.967,1.211]:metal_bar(gate-Z*1.12+UP*h,gate+Z*1.12+UP*h,.052,.074,TUFF)
		var end=Z*1.079*s
		for h in [.494,.731,1.077]:
			metal_bar(end-X*.691+UP*h,end+X*.691+UP*h,.041,.062,TUFF)
		for j in range(-2,3):
			var bar=end+X*.254*j
			strut(bar+UP*.484,bar+UP*1.092,.009,STEEL,METAL,6)
	plate(UP*.424,Vector3(1.517,.119,2.284),.067,"c1bcaa",METAL)
	for j in range(-1,2):
		for k in range(-1,3):
			var i=j*5+k+7
			mail(Vector3(.398*j,.489,.469*k-.256),i)
	for j in range(-1,2):mail(Vector3(.201*j,.916,.579*j),j+12)
	for z in [-.564,.532]:
		cord([Vector3(-.709,.447,z),Vector3(-.421,1.098,z),Vector3(-.191,1.476,z),Vector3(.251,1.417,z),Vector3(.711,.615,z)],.022,HAZARD,CANVAS,5)
	var hook=UP*.329
	for s in [-1.,1.]:strut(hook+X*.492*s-Z*1.08,hook-Z*1.997,.029,TUFF,METAL,7)
	ring(hook-Z*2.064,UP,.074,.021,STEEL,METAL,11,6)

func tug():
	push(-Z*3.51)
	plate(UP*.411,Vector3(1.713,.347,2.662),.097,HAZARD,PAINT)
	plate(UP*.723+Z*.926,Vector3(1.641,.515,.813),.071,"c99228",PAINT)
	plate(UP*.682-Z*.994,Vector3(1.621,.467,.606),.072,HAZARD,PAINT)
	for s in [-1.,1.]:
		var side=X*s
		plate(side*.751+UP*.641-Z*.388,Vector3(.116,.12,1.057),.047,SEAL,TYRE)
		for z in [-.912,.882]:
			cart_wheel(side*.829+Z*z+UP*.253,side,.253)
			rod(side*.725+UP*.884+Z*z*.811,side*.725+UP*1.978+Z*z*.811,.029,TUFF,METAL)
		var cap=side*.514+UP*.721-Z*1.321
		rod(cap,cap-Z*.073,.104,STEEL,METAL,14)
		rod(cap-Z*.072,cap-Z*.082,.086,"e2dba9",REFLECTOR,14)
		var center=side*.391+UP*.796+Z*.099
		rod(center-UP*.218,center,.073,STEEL,METAL,9)
		plate(center,Vector3(.58,.126,.486),.086,DARK,TYRE)
		frame(center+UP*.291+Z*.174,X,UP,Vector2(.493,.438),.088,.067,CARBON,TYRE)
		var step=side*.825+UP*.394
		for k in 5:
			var mark=step+side*.039+Z*(k*.126-.288)
			metal_bar(mark-UP*.11,mark+UP*.11+Z*.061,.067,.008,SEAL,PAINT)
	for i in 7:
		strut(Vector3(-.241,.586+.044*i,-1.324),Vector3(.241,.586+.044*i,-1.324),.011,DARK,METAL,5)
	plate(Vector3(.0,1.967,.0),Vector3(1.783,.079,1.619),.095,OFFWHITE,PAINT)
	frame(Vector3(.0,1.499,-.739),X,UP,Vector2(1.481,.827),.017,.027,"627b84",GLASS)
	var shaft=Vector3(-.361,1.092,-.342)
	var axis=Vector3(.0,.761,.622).normalized()
	rod(shaft-axis*.594,shaft,.027,STEEL,METAL,7)
	ring(shaft,axis,.166,.014,SEAL,TYRE,19,5)
	for angle in [0.,2.181,-2.181]:strut(shaft,shaft+X.rotated(axis,angle)*.164,.011,DARK,METAL)
	beacon(Vector3(.489,1.991,.406),HAZARD,.121)
	plate(Vector3(.0,.371,1.351),Vector3(1.342,.124,.123),.046,SEAL,TYRE)
	pop()

func drum(center,color):
	var profile0=[[.0,.298],[.036,.32],[.056,.295],[.307,.295],[.319,.314],[.334,.295],[.584,.295],[.607,.312],[.622,.295],[.866,.295],[.879,.318],[.895,.315],[.895,.001]]
	lathe(center,UP,profile0,color,PAINT,21)
	rod(center+UP*.345,center+UP*.571,.297,OFFWHITE,PAINT,21)
	rod(center+X*.169+UP*.89,center+X*.169+UP*.936,.047,STEEL,METAL,11)

func fuel():
	plate(UP*.088,Vector3(2.431,.176,1.843),.068,"8f8d7f",ROCK)
	for s in [-1.,1.]:
		var side=Z*s
		drum(side*.381+UP*.177-X*.661,ORANGE)
		rod(side*.792+UP*.161-X*.995,side*.792+UP*2.249-X*.995,.044,HAZARD,METAL,8)
		var post=side*.481+UP*.179+X*.836
		lathe(post,UP,[[.0,.108],[.067,.119],[.533,.117],[.619,.043],[.656,.037]],CRIMSON,PAINT,13)
		ring(post+UP*.657,X,.04,.011,STEEL,METAL,11,5)
		cord([post+UP*.644,post+UP*.679+X*.118,post+UP*.537+X*.161,post+UP*.346+X*.144],.013,SEAL,TYRE,7)
	var pump=Vector3(.066,.0,.0)
	plate(pump+UP*.934,Vector3(.611,1.536,1.113),.116,OFFWHITE,PAINT)
	frame(pump+X*.318+UP*1.211,Z,UP,Vector2(.873,.474),.027,.023,TUFF,GLASS)
	for j in 3:
		var switch0=pump+X*.321+UP*.778+Z*(j-1)*.212
		rod(switch0,switch0+X*.066,.048,CRIMSON if j==0 else MOSS,PAINT,9)
	cord([pump+UP*1.543+Z*.527,pump+UP*1.321+Z*.734,pump+UP*.476+Z*.837,pump+UP*.324+Z*.631,pump+UP*.465+Z*.493,pump+UP*1.281+Z*.573],.024,DARK,TYRE,7)
	plate(Vector3(-.213,2.243,.0),Vector3(2.471,.088,1.926),.071,ORANGE,PAINT)

func build():
	luggage()
	tug()
	piece("train")
	fuel()
	piece("fuel")
	for j in 4:
		mail(Vector3(.0,.0,j*.494),j)
	piece("mail")
	return data
