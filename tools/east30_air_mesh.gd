extends "res://tools/east29_traffic_forms.gd"
# Shared airport construction details. Plates are reserved for physical
# solids. Marking paint, sheeting and glass are laid on the surveyed plane.
const ASPHALT=90
const MARK=91
const LAMP=92
const PLANK=93
const FACADE=94
const FABRIC=95
const OFFWHITE="eeeadd"
const DRY="b9b9a8"
const HAZARD="f2b635"
const CONCRETE="999e95"
const MOSS="3e6358"
const NAVY="173b4e"
const BROWN="684835"
const WALNUT="8a6145"
const NEW="4d8aa1"
const ORANGE="d6582b"
const ROUGE="aa3427"
const WARNING="ff633a"
const BLUE="6adaff"

func panel(c,u,v,color,mat):
	skin([[c-u-v,c+u-v],[c-u+v,c+u+v]],color,mat,false)

func metal_bar(a,b,w,h,color,mat=METAL):
	var axis=a.direction_to(b)
	var u=(UP.cross(axis) if absf(axis.y)<.995 else X.cross(axis)).normalized()*w*.5
	var v=u.normalized().cross(axis)*h*.5
	var ring0=[u-v,u+v,-u+v,-u-v]
	var start=[]
	var end=[]
	for d in ring0:
		start.append(a+d)
		end.append(b+d)
	skin([start,end],color,mat)
	panel(a,u,v,color,mat)
	panel(b,u,-v,color,mat)

func beacon(at:Vector3,col:String,height=.188):
	var lamp=at+UP*height
	lathe(at,UP,[[.0,.121],[.023,.123],[.037,.054],[height*.78,.041],[height,.089]],"695e48",METAL,8)
	lathe(lamp,UP,[[.0,.074],[.037,.063],[.058,.044],[.058,.002]],col,LAMP,10)
	strut(lamp-UP*.01,lamp,.088,HAZARD,METAL,10)

func lantern(at:Vector3,axis:Vector3):
	var seat=at+axis*.219
	strut(at,seat,.049,DARK,METAL)
	lathe(seat,UP,[[.0,.024],[.079,.143],[.086,.143],[.123,.11],[.189,.034]],NAVY,METAL,12)
	lathe(seat,UP,[[-.122,.022],[-.096,.061],[.016,.064],[.043,.043]],"ffe5a6",LAMP,10)
	for i in 5:
		var dir=X.rotated(UP,i*TAU/5.)
		strut(seat+dir*.091+UP*.038,seat+dir*.073-UP*.105,.005,DARK,METAL,5)
	ring(seat-UP*.105,UP,.072,.008,DARK,METAL,9,5)

func lifebelt(p,normal):
	var u=UP.cross(normal)
	ring(p,normal,.308,.076,"e74f29",PAINT,31,8)
	var line=[]
	for j in 4:
		var dir=(u+UP).normalized().rotated(normal,PI*.5*j)
		for m in range(-3,4):ring(p+dir.rotated(normal,.038*m)*.308,normal.cross(dir),.077,.009,OFFWHITE,ROPE,9,5)
		line.append(p+dir*.369)
		line.append(p+dir.rotated(normal,.784)*.451)
	cord(line,.011,"bea577",ROPE,6,true)

func cart_wheel(p,d,r):
	var o=p-d*.064
	lathe(o,d,[[-.035,.31*r],[-.035,.784*r],[-.013,.971*r],[.018,r],[.105,r],[.136,.958*r],[.146,.747*r],[.146,.421*r]],SEAL,TYRE,18)
	for m in [.034,.076]:ring(o+d*m,d,r,.005,"353c39",TYRE,18,4)
	lathe(o,d,[[.085,.671*r],[.143,.686*r],[.166,.639*r],[.16,.481*r],[.137,.349*r],[.157,.201*r],[.157,.0]],STEEL,METAL,15)
	for i in 5:bolt(o+d*.155+UP.rotated(d,TAU*i/5.)*r*.381,d,.012,DARK)
