extends "res://tools/east30_viaduct_form.gd"
const PIN="8d9897"

func _post():
	plate(UP*.187,Vector3(.143,.088,.174),.013,ASH,ZINC,1)
	frame(UP*.716,X,UP,Vector2(.061,1.136),.076,.011,PINE,PAINTED,1)
	for s in [-1.,1.]:
		var p=UP*.23+Z*.055*s
		rod(p,p+UP*.022,.015,SILVER,ZINC,6)
	frame(UP*1.241-X*.042,X,UP,Vector2(.071,.086),.061,.009,OCHRE,MARKER,1)

func _support():
	frame(UP*.449,X,UP,Vector2(.108,.692),.086,.009,ASH,STEELPLATE,1)
	rod(UP*.657-X*.152,UP*.657-X*.011,.02,SOOT,STEELPLATE,6)
	plate(UP*.129,Vector3(.185,.049,.217),.013,WHITE_FOG,LIMESTONE,1)
	frame(UP*.844-X*.067,X,UP,Vector2(.119,.086),.072,.011,DEEP,PAINTED,2)
	frame(UP*.846-X*.068+Z*.039,X,UP,Vector2(.098,.062),.014,.007,OCHRE,MARKER,1)
	frame(UP*.846-X*.068-Z*.039,X,UP,Vector2(.098,.062),.014,.007,BRIGHT,MARKER,1)

func _drain():
	plate(UP*.003,Vector3(.359,.006,.673),.021,"323e45",DRAIN,1)
	for z in range(-4,5):
		var p=UP*.009+Z*.069*z
		strut(p-X*.156,p+X*.156,.013,ASH,STEELPLATE,4)
	for x in [-.164,.164,.0]:
		var p=UP*.011+X*x
		strut(p-Z*.311,p+Z*.311,.011,ASH,STEELPLATE,4)

func _pipe():
	# Downpipe and a strapped elbow beneath the outside fascia.
	var track=[-.021*X-UP*.16,X*.128-UP*.189,X*.179-UP*.266,
		X*.179-UP*.682,X*.11-UP*.796,X*.022-UP*.847,-X*.822-UP*1.011]
	cord(track,.074,"768889",ZINC,8)
	var center=X*.174-UP*.397
	ring(center,UP,.084,.013,SILVER,ZINC,12,4)
	strut(center-X*.193,center,.026,SILVER,ZINC,5)
	rod(center-X*.218,center-X*.126,.051,ASH,STEELPLATE,8)

func _joint():
	var c=UP*.013
	plate(c,Vector3(4.47,.015,.149),.008,SOOT,JOINT,1)
	for s in [-1.,1.]:
		var p=c+Z*.071*s+UP*.006
		strut(p-X*2.233,p+X*2.233,.012,SILVER,ZINC,6)
		for j in range(-5,6):
			var a=p+X*(.414*j)-Z*.021*s
			strut(a,a+UP*.009,.014,SILVER,ZINC,7)

func _lamp():
	lathe(O,UP,[[.036,.124],[.15,.124],[.217,.153],[.437,.139],[.57,.092],[2.7,.067],[6.914,.053],[7.197,.049]],PINE,PAINTED,12)
	for y in [.166,.494,2.191]:
		ring(UP*y,UP,.126 if y<1. else .078,.013,SILVER,ZINC,11,4)
	var points=[]
	for j in 14:
		var a=j*PI/26.
		points.append(Vector3(-.691*(1.-cos(a)),7.154+.701*sin(a),.0))
	points.append(Vector3(-1.973,7.855,.0))
	cord(points,.052,PINE,PAINTED,8)
	var lamp=Vector3(-1.823,7.826,.0)
	frame(lamp,X,Z,Vector2(.912,.332),.115,.061,"465965",PAINTED,3)
	frame(lamp-UP*.068,X,Z,Vector2(.711,.249),.045,.034,"ffe6aa",LED,3)
	for j in range(-3,4):
		var p=lamp+UP*.061+X*.094*j
		strut(p-Z*.121,p+Z*.121,.013,ASH,ZINC,5)
	var arm=UP*4.937-X*.311
	frame(arm,X,UP,Vector2(.534,1.112),.053,.037,FOG,PAINTED)
	for j in range(0,4):
		var p=arm+UP*(.299-j*.16)+Z*.034
		strut(p-X*.142,p+X*.141,.019,WARM,MARKER,6)

func _arrow():
	strut(O,O+UP*1.411,.043,SILVER,ZINC,7)
	var c=UP*1.552
	frame(c,X,UP,Vector2(.713,.597),.051,.064,SILVER,ZINC,3)
	for sign0 in [-1.,1.]:
		frame(c+Z*.027*sign0,X,UP,Vector2(.694,.578),.012,.059,BLUE,PAINTED,2)
		var p=c+Z*.038*sign0
		for d in [-1.,1.]:
			slat(p-X*.158*sign0,p+UP*.189*d+X*.134*sign0,.081,"fff9df",MARKER,.018)

func _gantry():
	for s in [-1.,1.]:
		var p=Vector3(5.427*s,.0,.0)
		lathe(p,UP,[[.095,.243],[.223,.239],[.314,.154],[7.141,.104],[7.394,.097],[7.434,.0]],"889194",ZINC,11)
		for j in range(6):
			var a=p+UP*.226+(X*cos(j*PI/3.)+Z*sin(j*PI/3.))*.177
			rod(a,a+UP*.047,.024,SILVER,STEELPLATE,6)
		var shoulder=p+UP*5.117
		slat(shoulder,p+UP*6.161-X*1.127*s,.096,SILVER,ZINC)
	for y in [6.151,7.131]:
		var p=UP*y
		strut(p-X*5.44,p+X*5.44,.077,SILVER,ZINC,9)
	for j in range(-13,14):
		var a=Vector3(.398*j,6.152 if j%2 else 7.131,.0)
		strut(a,a+Vector3(.398,.979 if j%2 else -.979,.0),.031,SILVER,ZINC,6)
	var board=Vector3(.0,6.739,.148)
	frame(board,X,UP,Vector2(6.533,1.692),.116,.111,SILVER,ZINC,4)
	frame(board+Z*.061,X,UP,Vector2(6.462,1.636),.037,.094,JADE,PAINTED,4)
	bezel(board+Z*.086,X*3.138,UP*.737,.063,"f8f5db",MARKER,.028)
	var disc=Vector3(2.512,6.718,.228)
	rod(disc,disc+Z*.011,.527,"db4f38",MARKER,29)
	rod(disc+Z*.011,disc+Z*.017,.454,BRIGHT,MARKER,29)
	for x in [-2.08,.0,2.08]:
		var p=Vector3(x,7.734,.439)
		strut(p,p-Z*.48-UP*.131,.027,DARK,ZINC,7)
		frame(p,X,UP-Z*.621,Vector2(.544,.136),.172,.031,ASH,STEELPLATE)
		frame(p-Z*.067-UP*.092,X,UP-Z*.621,Vector2(.391,.09),.031,.012,WARM,LED,2)

func build():
	_post()
	piece("post")
	_support()
	piece("support")
	_drain()
	piece("drain")
	_pipe()
	piece("scupper")
	_joint()
	piece("joint")
	_lamp()
	piece("lamp")
	_arrow()
	piece("arrow")
	_gantry()
	piece("gantry")
	return data
