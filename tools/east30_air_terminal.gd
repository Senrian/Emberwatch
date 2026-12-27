extends "res://tools/east30_air_mesh.gd"
# Cabin and postal depot span 28 m. The central aisle connects the apron
# and the landside approach. The west wall is partly glazed, but the public
# desks and waiting area are entirely open on the runway side.
var island=false
var finish0=MOSS
var trim=ORANGE

func roof_point(t,z):
	if island:return Vector3(-3.11+7.22*t,4.384-1.181*t+.642*pow(t,2.)+.201*cos(z*.32),z)
	return Vector3(-3.11+7.22*t,5.451-1.344*t*t+.242*t+.219*pow(absf(z)/15.,2.),z)

func hangar():
	var roof=[]
	for j in range(-12,13):
		var row=[]
		for k in range(-15,16):row.append(roof_point(k/15.,j*1.246))
		roof.append(row)
	skin(roof,finish0,ROOF,false)
	for i in roof.size():
		var row=roof[i]
		cord(row,.047,DRY if island else CHROME,METAL,7)
		if i%4:continue
		var beam=[]
		for v in row:beam.append(v-UP*.312)
		cord(beam,.079,OFFWHITE,METAL,7)
		for j in range(0,row.size()-1,2):
			var p=beam[j] if j%4==0 else row[j]
			strut(p,(row[j+2] if j%4==0 else beam[j+2]),.034,DRY,METAL)
	for s in [-1.,1.]:
		var eave=[]
		var gutter=[]
		for row in roof:
			var q=row[0 if s<0 else -1]
			eave.append([q,q-UP*.383])
			gutter.append(q+X*.114*s-UP*.209)
		skin(eave,OFFWHITE,PAINT,false)
		cord(gutter,.105,finish0,METAL,8)
		for j in [2,-3]:
			var top=gutter[j]
			var pipe=top+X*(-1.85*s)-UP*.76
			var foot=Vector3(pipe.x,.166,pipe.z)
			cord([top,top-UP*.261,pipe,foot,foot+Z*signf(pipe.z)*.31],.059,"717c73",METAL,8)
			for h in [.621,1.42,2.363]:ring(Vector3(pipe.x,h,pipe.z),UP,.065,.014,CHROME,METAL,9,5)
		for z in [-13.88,-8.496,-2.68,2.68,8.496,13.88]:
			var root=Vector3(-3.11+5.428*s,.0,z)
			var head=roof_point(.752*s,z)-UP*.322
			plate(root+UP*.111,Vector3(.452,.222,.474),.048,CONCRETE,ROCK)
			rod(root+UP*.192,head,.113,OFFWHITE,METAL,9)
			var y=head-root
			for v in [-.211,.211]:rod(head-UP*.886,roof_point(.752*s+v,z)-UP*.113,.066,OFFWHITE,METAL,7)
			for t in [.216,.399,1.167]:
				rod(root+UP*t,root+UP*(t+.081),.118,trim if t>1. else finish0,PAINT,10)
			for dz in [-1.,1.]:
				for dx in [-1.,1.]:bolt(root+UP*.222+Z*.131*dz+X*.141*dx,UP,.021,STEEL)
			if s>0:lantern(Vector3(root.x,2.847,z),X)
		for i in [1,8,15,22]:
			var a=roof[i][6 if s<0. else 25]-UP*.264
			strut(a,a+Z*1.748,.043,"ffe8bc",GLOW,7)

func lobby():
	for s in [-1.,1.]:
		var side=Z*s
		var middle=side*8.03-X*7.115
		var ceiling=UP*4.267
		var face=middle+X*2.445
		panel(middle-X*2.445+UP*1.939,X*.0+Z*5.986,UP*1.939,"bdc6bd",FACADE)
		for wall in [-1.,1.]:
			panel(middle+side*5.986*wall+UP*1.959,X*2.462,UP*1.959,"d6c7ab",FACADE)
			for j in range(-4,5):metal_bar(middle+side*5.987*wall+X*.551*j,middle+side*5.987*wall+X*.551*j+UP*3.86,.038,.066,DRY,PAINT)
		plate(face+UP*.384,Vector3(.167,.771,11.96),.021,"b1a18b",ROCK)
		panel(face+UP*1.761,Z*5.978,UP*.998,"718b90",GLASS)
		panel(face+UP*3.319,Z*5.978,UP*.667,finish0,FACADE)
		for i in range(-6,7):
			var a=face+Z*(i*.989)
			metal_bar(a,a+UP*3.896,.071,.081,OFFWHITE)
		for h in [.784,1.984,2.677,2.84,3.691]:
			metal_bar(face+UP*h-Z*6.02,face+UP*h+Z*6.02,.087,.062,OFFWHITE)
		for i in range(-12,13):
			var p=face+X*.079+UP*2.463+Z*(.479*i)
			metal_bar(p,p+Z*.217,.012,.043,trim,PAINT)
		# Solid narrow passage lining and a warm directional pelmet.
		var edge=Vector3(-4.62,1.972,s*2.038)
		metal_bar(edge-UP*1.97,edge+UP*1.97,.167,.15,finish0)
		strut(edge+X*.287+UP*1.04,edge+UP*1.04+X*2.11,.021,"ffeac3",GLOW)
		var station=Vector3(.86,.0,4.871*s)
		plate(station+UP*.456,Vector3(1.476,.912,3.6),.097,finish0,PAINT)
		plate(station+UP*.936,Vector3(1.671,.084,3.716),.069,"b48c61",PLANK)
		var tag=station+X*.754+UP*.497
		frame(tag,Z,UP,Vector2(2.82,.426),.044,.064,NAVY,PAINT)
		for i in range(-8,9):
			var slat0=station+X*.736+Z*(.201*i)
			metal_bar(slat0+UP*.11,slat0+UP*.836,.034,.016,"ced0bb",WOOD)
		var banner=station+X*.866+UP*2.477
		frame(banner,Z,UP,Vector2(3.224,.604),.086,.045,finish0,PAINT)
		for j in [-1.,1.]:
			strut(banner+Z*j*1.218,Vector3(banner.x,roof_point(.662,banner.z).y,banner.z+j*1.218),.012,STEEL,METAL)
		var seats=Vector3(-.241,.0,10.789*s)
		for step in range(-2,3):
			var seat=seats+side*step*.693
			var base=seat+UP*.497
			plate(base,Vector3(.581,.063,.591),.083,trim if step==-2 else finish0,PAINT)
			frame(base-X*.224+UP*.29,Z,Vector3(-.21,1.,.0),Vector2(.561,.552),.076,.081,finish0,PAINT)
			for k in [-1.,1.]:
				var arm=base+Z*.297*k
				cord([arm-UP*.109,arm+UP*.199,arm+UP*.211+X*.196],.0189,STEEL,METAL,6)
		strut(seats-Z*1.799+UP*.383,seats+Z*1.799+UP*.383,.076,STEEL,METAL)
		for k in [-1.,1.]:
			var leg=seats+Z*.946*k
			strut(leg,leg+UP*.399,.054,STEEL,METAL)
			plate(leg+UP*.024,Vector3(.489,.039,.149),.026,DARK,TYRE)
	var title=Vector3(3.844,3.332,.0)
	frame(title,Z,UP,Vector2(18.727,.875),.217,.062,finish0,PAINT)
	for z in [-8.681,-2.639,2.639,8.681]:
		strut(title+Z*z,roof_point(.956,z),.044,CHROME,METAL)

func tower():
	var c=Vector3(-6.73,.0,-10.72)
	lathe(c,UP,[[.0,2.17],[5.254,1.71],[9.263,1.52],[9.754,2.136],[10.17,2.328]],"b9bdb4",FACADE,12)
	for i in 8:
		var dir=X.rotated(UP,(i+.5)*PI*.25)
		var foot=c+dir*1.725+UP*4.956
		metal_bar(foot,c+dir*1.649+UP*9.62,.17,.122,OFFWHITE)
	for pair in [[9.846,2.64],[10.324,2.433],[12.469,2.775]]:
		rod(c+UP*pair[0],c+UP*(pair[0]+.169),pair[1],finish0,PAINT,12)
	lathe(c,UP,[[10.42,2.036],[12.419,2.487]],"6b878c",GLASS,12)
	for i in 12:
		var side=X.rotated(UP,i*TAU/12.)
		strut(c+UP*10.374+side*2.062,c+UP*12.468+side*2.514,.066,OFFWHITE,METAL,7)
		strut(c+UP*9.968+side*2.613,c+UP*10.796+side*2.613,.028,DRY,METAL,6)
	for h in [10.416,10.802]:ring(c+UP*h,UP,2.61,.03,DRY,METAL,12,6)
	for z in [-1.,1.]:
		var mast=c+Z*z*1.46+UP*12.457
		rod(mast,mast+UP*3.261,.042,STEEL,METAL,8,.021)
		for j in range(7):
			var a=mast+UP*(.29*j+1.)
			strut(a-X*(.31-.033*j),a+X*(.31-.033*j),.012,HAZARD,METAL,5)
	var top=c+UP*12.6
	lathe(top,UP,[[.0,2.598],[.081,2.618],[.491,1.224],[.547,.761],[.61,.012]],OFFWHITE,METAL,12)
	beacon(top+UP*.481,WARNING,.546)

func coast():
	var c=Vector3(-5.796,.0,-10.718)
	for j in 6:
		var h=1.386*j
		lathe(c,UP,[[h,1.701-h*.083],[h+1.383,1.701-(h+1.383)*.083]],OFFWHITE if j%2==0 else "b94637",FACADE,21)
	rod(c+UP*8.261,c+UP*8.576,1.679,OFFWHITE,ROCK,19)
	for i in 15:
		var side=X.rotated(UP,i*TAU/15.)
		strut(c+UP*8.568+side*1.581,c+UP*9.47+side*1.581,.031,OFFWHITE,METAL,6)
	for h in [8.958,9.47]:ring(c+UP*h,UP,1.58,.031,OFFWHITE,METAL,20,6)
	lathe(c,UP,[[8.574,.991],[8.972,.946],[9.046,.878]],"ac4931",PAINT,18)
	lathe(c,UP,[[9.014,.813],[10.231,.813]],"ffeab1",GLOW,15)
	lathe(c,UP,[[10.23,1.129],[10.316,1.129],[10.818,.521],[11.012,.081]],finish0,METAL,18)
	for i in 9:
		var side=X.rotated(UP,i*TAU/9.)
		strut(c+UP*8.955+side*.841,c+UP*10.332+side*.841,.043,DARK,METAL)
	beacon(c+UP*10.994,WARNING,.428)
	lifebelt(Vector3(2.484,1.377,8.48),X)

func build():
	for s in [false,true]:
		island=s
		finish0="2f5a79" if s else "316856"
		trim="e85a31" if s else "dda044"
		hangar()
		lobby()
		if s:coast()
		else:tower()
		piece("coast" if s else "gate")
	return data
