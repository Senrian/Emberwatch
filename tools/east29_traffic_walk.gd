extends "res://tools/east30_air_mesh.gd"
# Slim pedestrian repeater, mounted outboard of the tactile crossing ramp.
const MAN=108
const TIMER=109
const SIGNAL="272f34"
const PLATE_COLOR="3a474d"

func housing():
	lathe(O,UP,[[-.027,.153],[.063,.151],[.088,.133],[.094,.088],[.297,.076],[.374,.057],[2.741,.051],[2.798,.049],[2.83,.022]],"707b7c",METAL,12)
	for j in 5:bolt(X.rotated(UP,j*TAU/5.)*.12+UP*.088,UP,.016)
	for y in [.484,.59,.731]:
		lathe(O,UP,[[y,.059],[y+.052,.059]],"e99d31" if y==.59 else OFFWHITE,PAINT,11)
	var at=Vector3(.0,2.391,.146)
	frame(at,X,UP,Vector2(.434,.821),.179,.053,SIGNAL,PAINT)
	for y in [2.148,2.578]:
		var point=Vector3(.0,y,.0)
		ring(point,UP,.066,.012,CHROME,METAL,10,5)
		strut(point,point+Z*.116,.048,STEEL,METAL,7)
		metal_bar(point-X*.158+Z*.057,point+X*.158+Z*.057,.051,.058,ATRIM)
	var person=at+UP*.141+Z*.096
	var seconds=at-UP*.214+Z*.096
	for center in [person,seconds]:
		var face=center==person
		var height=.17 if face else .113
		frame(center,X,UP,Vector2(.362,2.*height+.022),.024,.012,"101419",GREY)
		panel(center+Z*.013,X*.174,UP*height,"101920",MAN if face else TIMER)
		var brow=center+UP*(height+.024)
		var cover=brow+Z*.104-UP*.021
		panel((brow+cover)*.5,X*.194,(cover-brow)*.5,PLATE_COLOR,PAINT)
		for s in [-1.,1.]:
			var side=X*s*.192
			skin([[brow+side,cover+side],[brow+side-UP*.172,cover+side-UP*.021]],PLATE_COLOR,PAINT,false)
	var q=at-UP*.051+Z*.089
	for j in range(-6,7):strut(q+X*.021*j,q+X*.021*j+UP*.039,.0034,CARBON,PAINT,5)
	for x in [-.193,.193]:
		for y in [-.369,.369]:bolt(at+X*x+UP*y+Z*.093,Z,.0081,STEEL)
	var chime=UP*1.224+Z*.064
	frame(chime,X,UP,Vector2(.134,.192),.067,.014,ATRIM,PAINT)
	for j in range(-2,3):
		var p=chime+Z*.038+UP*.026*j
		strut(p-X*.041,p+X*.041,.0048,CARBON,GREY,6)
	piece("walk")

func display():
	var c=Vector3(-4.168,2.233,.261)
	for s in [-1.,1.]:
		var q=c+X*1.189*s
		metal_bar(q,q+UP*.362,.031,.049,STEEL)
		for z in [-.051,.051]:bolt(q+UP*.342+Z*z,-UP,.018)
	frame(c,X,UP,Vector2(2.977,.336),.137,.053,SIGNAL,PAINT)
	frame(c-Z*.074,X,UP,Vector2(2.907,.275),.017,.026,"181e1d",GREY)
	bezel(c-Z*.085,X*1.444,UP*.13,.024,"565d5e",METAL,.009)
	for x in [-1.414,1.414]:
		for y in [-.131,.131]:bolt(c-Z*.076+X*x+UP*y,-Z,.009)
	metal_bar(c+UP*.156-X*1.426-Z*.104,c+UP*.156+X*1.426-Z*.104,.134,.021,ATRIM)
	piece("led")

func build():
	housing()
	display()
	return data
