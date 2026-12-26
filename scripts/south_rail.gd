extends "res://scripts/south_craft.gd"

const GAUGE=.5685
const WIRE=5.445
const RAIL=.247
const START=-556.
const END=768.
const BAY=18.

static func at(x:float)->Vector3:
	return Vector3(x,GRADE.level(x),GRADE.axis(x))

static func tangent(x:float)->Basis:
	var direction=(at(x+1.)-at(x-1.)).normalized()
	var side=direction.cross(Vector3.UP).normalized()
	return Basis(direction,side.cross(direction),side)

func _init(parent,kit,first,last):
	super(parent,kit)
	var index=first
	while index<last:
		var begin=START+BAY*index
		if begin>=END-.001:break
		var finish=minf(END,begin+BAY)
		var divisions=maxi(1,roundi((finish-begin)/3.))
		for j in divisions:
			var a=lerpf(begin,finish,float(j)/divisions)
			var b=lerpf(begin,finish,float(j+1)/divisions)
			_ribbon(a,b)
		_overhead(begin,finish,index)
		index+=1
	flush()

func _ribbon(a,b):
	var r0=tangent(a)
	var r1=tangent(b)
	var p0=at(a)
	var p1=at(b)
	limit=525.
	beam(p0-r0.y*.143-r0.x*.04,p1-r1.y*.143+r1.x*.04,3.31,.454,"a19c94","road")
	for side in [-1.,1.]:
		var z=side*GAUGE
		var p=p0+r0.z*z-r0.x*.012
		var q=p1+r1.z*z+r1.x*.012
		limit=326.
		beam(p+r0.y*.171,q+r1.y*.171,.064,.108,"794936","rust")
		beam(p+r0.y*.23,q+r1.y*.23,.073,.034,"adaea7","steel")
		limit=42.
		beam(p+r0.y*.155,q+r1.y*.155,.123,.018,"613c2c","rust")
	limit=169.
	var n=maxi(2,roundi(p0.distance_to(p1)/.699))
	for j in n:
		var x=lerpf(a,b,(.5+j)/n)
		var orient=tangent(x)
		var base=at(x)+orient.y*.107
		board(base,Vector3(.216,.082,1.936),["633f30","573727","744c32"][j%3],"timber",orient)
		limit=55.
		for side in [-1.,1.]:
			board(base+orient.z*GAUGE*side+orient.y*.048,Vector3(.145,.021,.26),"4e3730","rust",orient)
		limit=169.

func _anchor(x):
	var i=roundi((x-START)/BAY)
	return at(x)+tangent(x).y*WIRE+tangent(x).z*(.106 if i%2 else -.106)

func _overhead(a,b,index):
	var t=tangent(a)
	var base=at(a)
	var p=base+t.z*3.67
	var u=_anchor(a)
	var q=_anchor(b)
	# The messenger sags between support points. Staggering the contact wire
	# spreads the wear across the pantograph collector.
	limit=497.
	var previous=u+UP*.92
	for j in 3:
		var weight=float(j+1)/3.
		var cur=u.lerp(q,weight)
		var next=cur+UP*(.92-.423*sin(weight*PI))
		rod(previous,next,.014,"433d38","iron")
		rod(cur,next,.008,"584f46")
		previous=next
	rod(u,q,.018,"665744","bronze")
	pole(p+UP*3.38,7.38,.129,"84766a","wall",UP,"pipe")
	pole(p+UP*.54,1.32,.212,"74736a","wall",UP,"pipe")
	collider(p+UP*3.41,Vector3(.337,7.13,.337))
	var p2=p+UP*6.48
	strip(p2,base+UP*6.48-t.z*.786,.093,"6f6a63","iron")
	rod(p+UP*5.03,p2-t.z*2.496,.048)
	rod(u,p+UP*5.69,.037)
	rod(u,base-t.z*.61+UP*6.48,.037)
	rod(u+UP*.91,base+UP*6.48,.061)
	limit=168.
	for y in [.62,1.02,5.04,5.64,6.456,6.75]:
		pole(p+UP*y,.073,.151,INK,"iron")
	for j in 5:
		pole(p+UP*(6.698+j*.064),.046,.178,RICE,"enamel")
	if index%2==0:
		board(p+UP*2.06-t.z*.151,Vector3(.282,.436,.044),"e5d9bd","enamel",t)
		board(p+UP*2.136-t.z*.184,Vector3(.244,.12,.021),"9b4322","enamel",t)
	if index in [0,72]:
		_stop_block(START+2. if index==0 else END-2.,1 if index==0 else -1)

func _stop_block(x,direction):
	var p=at(x)
	block(p+UP*.798,Vector3(.271,.364,2.22),"792d24","rust")
	for s in [-1.,1.]:
		var q=p+SOUTH*.712*s
		strip(q+UP*.218,q+UP*.729,.158,"2f2b2b","iron")
		strip(q+UP*.823,q+UP*.19-EAST*direction*.817,.149,"494340","iron")
		pole(q+UP*.771+EAST*.201*direction,.17,.166,INK,"iron",EAST)
	for j in range(-3,4,2):
		board(p+UP*.819+SOUTH*(j*.269),Vector3(.296,.251,.227),WHITE,"enamel",Basis(EAST,.361))
