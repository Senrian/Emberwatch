extends "res://tools/east30_air_mesh.gd"
# The kerb-to-terminal walk uses the same surveyed road as the shuttle.
# Only this baker reads the height grids. All scenery is static at runtime.
const F=preload("res://scripts/east30_airfield.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const STONE=["b5b2a3","b2af9f","b0af9e","acac9f","b0aa9a"]
const GRIT="a1a3a4"
const BAY="397565"
const MILK="f3dfb4"
var heights
var origin
var stride

func height(x,z):
	var fx=(x-origin.x)*.25
	var fz=(z-origin.y)*.25
	var i=floori(fx)
	var j=floori(fz)
	heights.seek((j*stride+i)*4)
	var a=heights.get_float()
	var b=heights.get_float()
	heights.seek(((j+1)*stride+i)*4)
	var c=heights.get_float()
	var d=heights.get_float()
	return lerpf(lerpf(a,b,fx-i),lerpf(c,d,fx-i),fz-j)

func ground(p,h=.052):
	return Vector3(p.x,height(p.x,p.z)+h,p.z)

func road_point(p,offset=.0):
	if heights:return ground(p,.032+offset)
	return Vector3(p.x,2.531+offset,p.z)

# A single strip keeps the paint in register on the whole curve, including
# the 5.18 m bus turnarounds. Each row runs across the road left-to-right.
func street(path):
	var surface=[]
	var edge_a=[]
	var edge_b=[]
	var spine=[]
	for i in path.size():
		var row=path[i]
		var left=row[0]
		var right=row[1]
		var dir=left.direction_to(right)
		surface.append([road_point(left),road_point(left.lerp(right,.25)),road_point(left.lerp(right,.5)),road_point(left.lerp(right,.75)),road_point(right)])
		edge_a.append([road_point(left+dir*.193,.012),road_point(left+dir*.319,.012)])
		edge_b.append([road_point(right-dir*.319,.012),road_point(right-dir*.193,.012)])
		spine.append((left+right)*.5)
	skin(surface,GRIT,ASPHALT,false)
	skin(edge_a,OFFWHITE,MARK,false)
	skin(edge_b,OFFWHITE,MARK,false)
	for i in range(2,spine.size()-1):
		if spine[i].distance_to(spine[0])<7.38 or spine[i].distance_to(spine[-1])<7.38:continue
		var mid=spine[i].lerp(spine[i-1],.5)
		var dir=spine[i-1].direction_to(spine[i])
		var size=spine[i-1].distance_to(spine[i])*.272
		panel(road_point(mid,.013),dir.cross(UP)*.061,dir*size,HAZARD,MARK)

func end_loop(p,dir):
	var surface=[]
	var outer=[]
	var edge=[]
	var inner=[]
	var side=dir.cross(UP)
	for j in 33:
		var t=PI*j/32.
		var axis=side*cos(t)+dir*sin(t)
		surface.append([road_point(p+axis*.01),road_point(p+axis*3.8),road_point(p+axis*8.232)])
		outer.append([road_point(p+axis*7.913,.012),road_point(p+axis*8.039,.012)])
		edge.append([road_point(p+axis*8.232,-.21),road_point(p+axis*8.232,.019)])
		inner.append([road_point(p+axis*1.538,.015),road_point(p+axis*1.711,.015)])
	skin(surface,GRIT,ASPHALT,false)
	skin(outer,OFFWHITE,MARK,false)
	skin(edge,CONCRETE,ROCK,false)
	skin(inner,HAZARD,MARK,false)
	for j in range(1,8):
		if dir.z>.0 and absi(j-4)<2:continue
		var axis=side*cos(PI*j/8.)+dir*sin(PI*j/8.)
		var at=road_point(p+axis*8.563)
		reflector(at)

func reflector(at):
	lathe(at,UP,[[-.121,.073],[.11,.074],[.16,.047],[.749,.046],[.783,.039],[.79,.003]],"5a605e",METAL,8)
	rod(at+UP*.567,at+UP*.702,.048,MILK,FABRIC,8)
	rod(at+UP*.448,at+UP*.514,.048,ORANGE,PAINT,8)

func width(distance):
	return lerpf(8.232,4.43,smoothstep(3.1,18.8,distance))

func walk(a,b,w=2.63):
	var f=a.direction_to(b)
	var edge=f.cross(UP).normalized()
	var steps=ceili(a.distance_to(b)/1.251)
	for j in steps:
		var from=a.lerp(b,(j+.005)/steps)
		var to=a.lerp(b,(j+.995)/steps)
		for i in 3:
			var left=from+edge*(i-1.5)*w/3.
			var right=left+edge*(w/3.-.009)
			var span=to-from
			skin([[left,right],[left+span,right+span]],STONE[(2*j+i)%5],ROCK,false)
		for s in [-1.,1.]:
			var p=edge*(w*.5+.059)*s
			metal_bar(from+p-UP*.054,to+p-UP*.054,.119,.136,"b9b8a8",ROCK)

func guide(at,face,width0=2.63):
	var h=UP*2.138
	var side=UP.cross(face)
	for s in [-1.,1.]:
		var bottom=at+side*s*width0*.392
		lathe(bottom,UP,[[-.208,.11],[.126,.11],[.157,.061],[2.528,.056],[2.539,.039]],"596766",METAL,9)
		ring(bottom+UP*.271,UP,.061,.012,MILK,METAL,10,5)
	var center=at+h
	frame(center,side,UP,Vector2(width0,.799),.122,.082,"1a443f",PAINT)
	bezel(center+face*.068,side*(width0*.5-.046),UP*.347,.062,"e3e7d8",METAL,.012,4)
	frame(center+face*.081,side,UP,Vector2(width0*.91,.021),.013,.005,"a5baae",FABRIC)
	lantern(at+UP*2.566,face)

func coast():
	push(-F.BASE)
	var points=Stops.airport_road()
	var p=[]
	for j in range(5,points.size()):
		var a=points[j-1]
		var b=points[mini(j+1,points.size()-1)]
		var dir=Vector3(b.x-a.x,.0,b.y-a.y).normalized()
		var q=Vector3(points[j].x,.0,points[j].y)
		var size=width(minf(points[j].distance_to(points[5]),points[j].distance_to(points[-1])))
		var side=dir.cross(UP)*size
		p.append([q-side,q+side])
	street(p)
	end_loop(Vector3(5492.,.0,2076.),Z)
	end_loop(Vector3(5556.,.0,1976.),-Z)
	# Flared entrance joins the old market road beyond the turning apron.
	var spur=[]
	for j in 9:
		var center=Vector3(5492.,.0,2082.93+1.58*j)
		var side=X*(4.416+maxf(.0,j-5.)*.534)
		spur.append([center+side,center-side])
	push(UP*.007)
	street(spur)
	pop()
	for j in range(6,p.size()-6,5):
		for i in 2:
			var pair=p[j]
			reflector(road_point(pair[i]+pair[1-i].direction_to(pair[i])*.431))
	for x in [5492.,5556.]:
		var z=2058. if x<5500. else 2003.
		for j in range(-4,5):
			panel(Vector3(x+.912*j,2.555,z-6.99),X*.231,Z*1.217,OFFWHITE,MARK)
	walk(Vector3(5563.78,2.562,2002.82),Vector3(5567.,2.566,1982.))
	walk(Vector3(5566.74,2.579,1982.),Vector3(5572.,2.638,1982.))
	guide(Vector3(5564.7,2.5,1982.4),Z,2.87)
	pop()
	piece("curb")

func lane(p,axis):
	var f=axis.normalized()
	var side=f.cross(UP)
	panel(p-f*.382,side*.084,f*.638,MILK,MARK)
	for s in [-1.,1.]:
		var line=f*.702+side*(s*.443)
		var center=p+.923*f-line*.5
		panel(center,line*.582,line.normalized().cross(UP)*.088,MILK,MARK)

func inflator(p):
	push(p)
	plate(UP*.098,Vector3(.693,.196,1.14),.087,CONCRETE,ROCK)
	plate(UP*.771,Vector3(.449,1.184,.797),.114,BAY,PAINT)
	plate(UP*1.238,Vector3(.494,.661,.917),.112,OFFWHITE,PAINT)
	var c=Vector3(.252,1.268,.0)
	frame(c,Z,UP,Vector2(.72,.424),.028,.051,ATRIM,METAL)
	var dial=c+Z*.146+X*.017
	lathe(dial,X,[[.0,.157],[.042,.157],[.053,.144],[.054,.023]],"c3ced2",METAL,24)
	ring(dial+X*.052,X,.143,.005,SEAL,METAL,24,6)
	for j in 19:
		var a=UP.rotated(X,-2.15+j*.239)
		strut(dial+a*.111+X*.058,dial+a*(.088 if j%3==0 else .099)+X*.058,.003,SEAL,PAINT,5)
	rod(dial+X*.059,dial+X*.059+UP*.071+Z*.031,.0054,ROUGE,PAINT,7)
	for j in 3:
		var key=c+Z*(-.177-.071*j)+X*.023-UP*.097
		rod(key,key+X*.023,.028,"e48536" if j==0 else STEEL,METAL,8)
	frame(c-Z*.238+UP*.067+X*.019,Z,UP,Vector2(.19,.075),.009,.015,"aacbc2",FABRIC)
	for j in 5:
		var slit=Vector3(.231,.381+j*.044,.0)
		metal_bar(slit-Z*.223,slit+Z*.223,.026,.019,DARK)
	for j in 4:ring(Vector3(.241+.027*j,.749,.0),X,.252+j*.005,.014,DARK,TYRE,24,6,.795)
	var nozzle=Vector3(.383,.927,-.234)
	cord([nozzle,Vector3(.432,.78,-.343),Vector3(.438,.477,-.361),Vector3(.407,.417,-.246),Vector3(.34,.493,-.084)],.016,SEAL,TYRE,7)
	rod(nozzle,nozzle+UP*.139,.026,STEEL,METAL,7)
	for s in [-1.,1.]:
		var base=Z*.669*s
		for j in 4:
			var a=base+UP*(.172*j)
			rod(a,a+UP*.17,.073,HAZARD if j%2==1 else CARBON,PAINT,10)
		lathe(base,UP,[[.689,.074],[.714,.065],[.727,.042],[.731,.002]],HAZARD,PAINT,10)
	pop()

func parking():
	var point=Vector3(-1014.,2.684,6538.)
	var paint=point+UP*.016
	for z in [-1.49,1.49,4.47]:
		var at=paint+Z*z
		panel(at,X*2.992,Z*.056,OFFWHITE,MARK)
		panel(at+X*2.948,Z*.382,X*.046,OFFWHITE,MARK)
	panel(paint-X*2.942+Z*1.49,Z*2.98,X*.049,OFFWHITE,MARK)
	for j in range(2):
		for s in [-1.,1.]:
			var a=point+Z*(.797*s+j*2.98)-X*2.161
			plate(a+UP*.061,Vector3(.167,.121,.694),.038,CARBON,TYRE,2)
			for k in [-1.,1.]:
				var b=a+Z*k*.169
				plate(b+UP*.069,Vector3(.169,.126,.103),.036,HAZARD,PAINT,2)
			for k in [-1.,0.,1.]:bolt(a+UP*.123+Z*.27*k,UP,.019)
	lane(paint+5.786*X,X)
	lane(paint+X*19.87,-Z)
	inflator(point-X*3.896)
	guide(point-X*4.379,X,2.552)

func island():
	push(-F.COURT)
	heights=FileAccess.open("res://assets/east30_ibera/ibera.land",FileAccess.READ)
	origin=Vector2(-4096.,4096.)
	stride=1025
	var path=[]
	for j in 16:
		var p=Vector3(-994.,.0,6497.5+j*1.5)
		var side=X*width(6520.-p.z)
		path.append([p+side,p-side])
	street(path)
	end_loop(Vector3(-994.,.0,6520.),Z)
	for d in range(1,5):
		var a=Vector3(-994.,.0,6527.3+(d-.5)*1.555)
		panel(road_point(a,-.009),X*3.57,Z*.781,GRIT,ASPHALT)
	# Pedestrians stay outside the swept arc of the luggage coach.
	var previous=ground(Vector3(-986.251,.0,6493.68))
	for i in range(1,22):
		var at=ground(Vector3(-986.25+3.514*smoothstep(1.,10.,i),.0,6493.68+i*1.89))
		walk(previous,at,2.13)
		previous=at
	guide(ground(Vector3(-980.411,.0,6505.42),.0),-Z,2.602)
	heights=null
	parking()
	pop()
	piece("island")

func lake():
	push(-F.PIER)
	heights=FileAccess.open("res://assets/east30_marches/alps.land",FileAccess.READ)
	origin=Vector2(4096.,-4096.)
	stride=2561
	# Match each four-metre DEM interval, including the varying crossfall.
	# A shallow curb and warm bollard lighting lead up and over the crest.
	for j in range(66):
		var z=-2088.+j*2.
		var rows=[]
		for m in range(5):
			var strip=[]
			for s in [-1.,.0,1.]:
				var q=Vector3(9728.+s*1.532,.0,z+.013+m*.494)
				strip.append(ground(q,.061))
			rows.append(strip)
		skin(rows,STONE[j%5],ROCK,false)
		for s in [-1.,1.]:
			var a=Vector3(9728.+s*1.611,.0,z+.009)
			metal_bar(ground(a,.058),ground(a+Z*1.982,.058),.144,.136,BROWN,PLANK)
			if j%9==int(s*2.+3):
				var post=ground(Vector3(9728.+s*1.986,.0,z+.113),.0)
				lathe(post,UP,[[-.277,.141],[.06,.14],[.091,.088],[.667,.079],[.71,.105]],"4e5850",METAL,10)
				lathe(post,UP,[[.71,.092],[.831,.093]],"ffdfa9",LAMP,10)
				lathe(post,UP,[[.835,.125],[.861,.12],[.892,.035]],"4d5956",METAL,10)
	guide(ground(Vector3(9731.269,.0,-2085.),.0),-Z,2.79)
	guide(ground(Vector3(9724.721,.0,-1967.),.0),Z,2.79)
	heights=null
	pop()
	piece("lake")

func build():
	coast()
	island()
	lake()
	return data
