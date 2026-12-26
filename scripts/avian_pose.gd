extends RefCounted
const Body=preload("res://scripts/avian_body.gd")
const STAND=[.39,1.08,.153,.153,.39]
const HIPS=[.151,.134,.126,.126,.11]

# Each strip in the neck has its own frame. This keeps the throat continuous
# as a heron folds into flight or extends its bill to the water.
static func pose(sk:Skeleton3D,m,clock:float,open:float,phase:float,stroke:float,peck:float,turn:float,walking:float)->Vector3:
	var kind=m.kind
	var heron=kind==Body.HERON
	var kingfisher=kind==Body.FISHER
	var source=Vector3(0.,.016,-.248)
	var end=Vector3(0.,.281,-.482)
	var first=Vector3(0.,.077,-.409)
	var second=Vector3(0.,.197,-.376)
	var tilt=-.051+.041*sin(clock*1.75)
	if heron:
		first=Vector3(0.,.513,-.865)
		second=Vector3(0.,.514,-.124)
		end=Vector3(0.,.978+.035*sin(clock*1.27),-.536)
		first=first.lerp(Vector3(0.,.281,-.928),peck)
		second=second.lerp(Vector3(0.,-.179,-1.11),peck)
		end=end.lerp(Vector3(0.,-.49,-1.315),peck)
		tilt-=.88*peck
		first=first.lerp(Vector3(0.,.071,-.756),open)
		second=second.lerp(Vector3(0.,.464,-.333),open)
		end=end.lerp(Vector3(0.,.309,-.814),open)
	elif m.duck:
		end=Vector3(0.,.376+.023*sin(clock*2.8),-.404)
		end=end.lerp(Vector3(0.,-.083,-.669),peck)
		first=Vector3(0.,.094,-.45)
		second=end.lerp(Vector3(0.,.19,-.38),.5)
		tilt-=.88*peck
		end=end.lerp(Vector3(0.,.112,-.615),open)
	elif kingfisher:
		end=Vector3(0.,.343,-.368)
		tilt-=.59*peck
		end=end.lerp(Vector3(0.,.151,-.494),open)
	else:
		end=end.lerp(Vector3(0.,.101,-.522),open)
		tilt-=peck*.29
	var yaw=turn*(.85-.56*open)
	var pivot=Basis(Vector3.UP,yaw*.58)
	end=source+pivot*(end-source)
	second=source+pivot*(second-source)
	for j in Body.LINKS:
		var t=j/float(Body.LINKS-1)
		var p=source.bezier_interpolate(first,second,end,t)
		var tangent=source.bezier_derivative(first,second,end,t).normalized()
		var z=Vector3.RIGHT.cross(tangent).normalized()
		var x=tangent.cross(z).normalized()
		sk.set_bone_pose(Body.NECK+j,Transform3D(Basis(x,tangent,z),p))
	var skull=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)
	sk.set_bone_pose(Body.SKULL,Transform3D(skull,end))
	sk.set_bone_pose(Body.MANDIBLE,Transform3D(skull*Basis(Vector3.RIGHT,-.054*peck),end))
	var tail=Basis(Vector3.RIGHT,-.036+.032*sin(clock*1.6)-.21*open*stroke*sin(phase-.5))
	tail=tail.scaled_local(Vector3(.75+.44*open,1.,1.))
	sk.set_bone_pose(Body.TAIL,Transform3D(tail,Vector3(0.,.057,.287)))
	for sign_x in [-1,1]:
		_wing(sk,m,sign_x,open,phase,stroke)
		_leg(sk,m,sign_x,clock,walking,open,peck)
	return end*m.unit

static func _wing(sk:Skeleton3D,m,s:int,open:float,phase:float,stroke:float):
	var root=Body.PORT if s<0 else Body.STARBOARD
	var span:float=m.span
	var r:float=m.radius
	var tuck=[Vector3(.61*r,.787*r,-.236),Vector3(.905*r,.56*r,-.131),Vector3(.993*r,.21*r,-.156),Vector3(.986*r,.028*r,.126)]
	var shoulder=Vector3(s*r*.62,.136,-.133)
	var bend=sin(phase)*stroke
	var flap=.12+.92*bend
	var elbow=shoulder+Vector3(s*.182*span*cos(flap),.182*span*sin(flap),.068)
	var wrist_angle=.088+.95*stroke*sin(phase-.38)
	var wrist=elbow+Vector3(s*.226*span*cos(wrist_angle),.226*span*sin(wrist_angle),-.092)
	var tip_angle=.058+stroke*1.13*sin(phase-.78)
	var wrist_tip=wrist+Vector3(s*.18*span*cos(tip_angle),.18*span*sin(tip_angle),.014)
	var points=[shoulder,elbow,wrist,wrist_tip]
	var angles=[flap,.5*(flap+wrist_angle),wrist_angle,tip_angle]
	for j in 4:
		var at=tuck[j]
		at.x*=s
		var p=at.lerp(points[j],open)
		var bank=lerpf(-1.18,angles[j],open)
		var twist=lerpf(-1.38 if j==3 else -.029,-.07,open)
		var rot=Basis(Vector3.BACK,s*bank)*Basis(Vector3.UP,s*twist)
		var closed=Vector3(.68,.73,.27) if j==3 else Vector3(.38,.83,.94)
		var scale=closed.lerp(Vector3.ONE,open)
		sk.set_bone_pose(root+j,Transform3D(rot.scaled_local(scale),p))

static func _segment(sk:Skeleton3D,idx:int,a:Vector3,b:Vector3):
	var d=b-a
	var frame=Basis(Quaternion(Vector3.DOWN,d.normalized())).scaled_local(Vector3(1.,d.length(),1.))
	sk.set_bone_pose(idx,Transform3D(frame,a))

static func _leg(sk:Skeleton3D,m,s:int,clock:float,walking:float,open:float,peck:float):
	var root=Body.LLEG if s<0 else Body.RLEG
	var side=s*HIPS[m.kind]
	var h=STAND[m.kind]
	var hip=Vector3(side,-.109,.062)
	var beat=clock*(4.7 if m.duck else 2.51)+s*PI*.5
	var ankle=Vector3(side,-.51*h,.147+cos(beat)*.042*walking)
	var foot=Vector3(side,-h+.034,-.026+.114*cos(beat)*walking)
	var lifted=maxf(0.,sin(beat))*walking
	foot.y+=lifted*h*.21
	var angle=0.
	if m.kind==Body.HERON:
		ankle.y+=peck*.071
		foot.y+=peck*.113
		ankle=ankle.lerp(Vector3(side*.58,-.188,.471),open)
		foot=foot.lerp(Vector3(side*.52,-.116,1.009),open)
		angle=2.83*open
	elif m.duck:
		ankle=Vector3(side,-.26,.102)
		foot=Vector3(side,-.361+.044*sin(beat),.14+.106*cos(beat))
		angle=1.23+.67*cos(beat)
		ankle=ankle.lerp(Vector3(side,-.119,.197),open)
		foot=foot.lerp(Vector3(side*.78,-.099,.423),open)
		angle=lerpf(angle,2.99,open)
	else:
		ankle=ankle.lerp(Vector3(side*.77,-.124,.213),open)
		foot=foot.lerp(Vector3(side*.67,-.116,.287),open)
		angle=2.79*open
	_segment(sk,root,hip,ankle)
	_segment(sk,root+1,ankle,foot)
	sk.set_bone_pose(root+2,Transform3D(Basis(Vector3.RIGHT,angle),foot))
