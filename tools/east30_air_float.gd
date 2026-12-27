extends "res://tools/east29_traffic_forms.gd"
# Step-bottom aluminium floats. Keel breaks, spray rails and a steering
# water rudder aft of each transom are built in airframe coordinates.
const ORANGE="d95c33"
const INOX="ced2c9"
const BLUISH="405f72"
const SHAPES=[
	[-2.846,.018,.011,.204],[-2.791,.083,.062,.19],[-2.67,.153,.134,.158],
	[-2.452,.215,.209,.097],[-2.074,.264,.263,.044],[-1.442,.288,.293,.0],
	[-.51,.307,.303,-.02],[.153,.306,.314,-.046],[.189,.301,.316,-.047],
	[.204,.301,.239,.031],[.417,.298,.238,.032],[.933,.282,.222,.047],
	[1.61,.246,.203,.068],[2.088,.216,.185,.084],[2.449,.184,.163,.097],
	[2.763,.118,.127,.109],[2.779,.116,.124,.111]]

func hull(s):
	var pivot=Vector3(s*1.099,-1.645,.0)
	var stations=[]
	var stripe=[]
	for a in SHAPES:
		var p=pivot+Z*a[0]+UP*a[3]
		var u=X*a[1]
		var v=UP*a[2]
		var row=[]
		for q in [
			[.0,1.],[.72,.975],[.919,.884],[1.,.543],[1.,-.355],[.93,-.436],
			[.363,-.839],[.019,-1.],[-.019,-1.],[-.363,-.839],[-.93,-.436],
			[-1.,-.355],[-1.,.543],[-.919,.884],[-.72,.975]]:
			row.append(p+u*q[0]+v*q[1])
		stations.append(row)
		var band=p+(u+.003*X)*s
		stripe.append([band+v*.443,band+v*.141,band-v*.031])
	var cap=[]
	for p in stations.front():cap.append(p.lerp(pivot+Z*SHAPES[0][0]+UP*.204,.994))
	stations.push_front(cap)
	cap=[]
	for p in stations.back():cap.append(p.lerp(pivot+Z*SHAPES[-1][0]+UP*.111,.994))
	stations.append(cap)
	skin(stations,INOX,PAINT)
	skin(stripe,ORANGE,PAINT,false)
	for column in [4,11,7]:
		var path=[]
		for row in stations:path.append(row[column])
		cord(path,.018 if column!=7 else .013,BLUISH,METAL,6)
	for j in [4,6,10,13,15]:
		var loop=stations[j]
		cord(loop,.006,STEEL,METAL,5,true)
		for k in [2,3,12,13]:bolt(loop[k],X*signf(loop[k].x-pivot.x),.007,BLUISH)
	for z in [-1.342,-.334,.56,1.916]:
		var cover=pivot+Z*z+UP*.306
		rod(cover-UP*.023,cover+UP*.016,.103,BLUISH,METAL,15)
		ring(cover+UP*.023,UP,.082,.0095,CHROME,METAL,15,5)
	for z in [-1.081,.967]:
		var foot=pivot+Z*z+UP*.309
		var at=Vector3(.471*s,-.467,z*.56)
		rod(foot,at,.051,BLUISH,METAL,9)
		rod(foot,at-X*.943*s,.016,STEEL,METAL,6)
		rod(foot,at+Z*(.563*signf(-z)),.023,INOX,METAL,8)
		rod(foot,foot-X*1.097*s,.04,BLUISH,METAL,8)
		plate(foot,Vector3(.241,.045,.271),.028,STEEL,METAL)
		for v in [-1.,1.]:bolt(foot+Z*v*.084+UP*.024+X*.083*s,UP,.013,BLUISH)
	var aft=pivot+Z*2.786+UP*.076
	rod(aft-UP*.051,aft+UP*.206,.027,STEEL,METAL,8)
	frame(aft+Z*.081-UP*.104,Z,UP,Vector2(.185,.347),.026,.036,ORANGE,PAINT)
	strut(aft+UP*.201,aft-Z*.941+UP*.258,.0091,STEEL,METAL)
	for z in [-.571,-.32,-.07,.18,.43,.68]:
		var step=pivot+Z*z+UP*.307
		slat(step-X*.199,step+X*.199,.108,"62675d",TYRE,.024)

func build():
	for s in [-1.,1.]:hull(s)
	piece("pontoons")
	return data
