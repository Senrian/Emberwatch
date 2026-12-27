extends RefCounted
# Two-link reaches run on the posed skeleton. The ledge is the origin,
# +z passes through the wall, +x is the climber's left. Distances in m.
const UP=Vector3.UP
const LEFT=Vector3.RIGHT
const AHEAD=Vector3.BACK
const ANCHOR=Vector3(0.,2.333,-.143)
# Time, vertical root offset, travel over the rail, forward pitch.
const BODY=[
	Vector4(.00,.00,-1.326,.0),Vector4(.093,-.149,-.742,.232),
	Vector4(.173,.181,-.547,.092),Vector4(.249,.573,-.481,.033),
	Vector4(.341,.709,-.49,.105),Vector4(.433,.941,-.532,.227),
	Vector4(.532,1.198,-.479,.431),Vector4(.61,1.33,-.30,.674),
	Vector4(.696,1.47,-.015,.829),Vector4(.756,1.582,.253,.65),
	Vector4(.826,1.818,.741,.368),Vector4(.892,1.791,1.243,.179),
	Vector4(.948,1.505,1.673,.219),Vector4(1.,1.64,1.996,.0)]
# Time, lateral stance, ankle height, depth. The leading shoe goes
# over the cap first. The other stays on the outside face for purchase.
const LEADING=[
	Vector4(.0,.143,.139,-1.26),Vector4(.088,.142,.135,-.51),
	Vector4(.17,.168,.32,-.342),Vector4(.258,.201,.91,-.34),
	Vector4(.324,.205,1.066,-.359),Vector4(.429,.203,1.099,-.331),
	Vector4(.507,.28,1.622,-.369),Vector4(.593,.401,2.123,-.361),
	Vector4(.653,.499,2.506,-.16),Vector4(.728,.428,2.53,.084),
	Vector4(.798,.316,2.624,.538),Vector4(.869,.209,2.133,1.103),
	Vector4(.926,.119,1.777,1.607),Vector4(1.,.164,1.798,1.772)]
const TRAILING=[
	Vector4(.0,.157,.143,-1.361),Vector4(.079,.189,.153,-1.3),
	Vector4(.177,.177,.144,-.824),Vector4(.273,.191,.692,-.524),
	Vector4(.353,.219,.859,-.35),Vector4(.469,.247,1.524,-.33),
	Vector4(.557,.244,1.561,-.332),Vector4(.64,.248,1.648,-.358),
	Vector4(.706,.322,1.866,-.423),Vector4(.777,.393,2.527,-.277),
	Vector4(.824,.32,2.49,.011),Vector4(.883,.282,2.374,.646),
	Vector4(.954,.19,1.776,1.995),Vector4(1.,.142,1.808,2.19)]
var root
var model
var sk:Skeleton3D
var player:AnimationPlayer
var clip=""
var ready=false
var bones={}
var legs=[]
var arms=[]
var base={}
var points=PackedVector3Array()
var frame:Transform3D
var inverse:Transform3D
var hands=[Vector3.ZERO,Vector3.ZERO]
var soles=[Vector3.ZERO,Vector3.ZERO]
var markers=[Vector3.ZERO,Vector3.ZERO]
var head
var spine
var hips
var rail=Vector3.ZERO
var land_in=Vector3(0.,1.64,-1.553)
var land_out=Vector3(0.,.0,.913)
var progress=.0
var start_pos
var peak_error=.0
var jump=.0

func _init(foe):
	root=foe.node
	model=foe.mesh
	player=foe.anim
	start_pos=foe.pos
	var rigs=model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty() or not player:return
	sk=rigs[0]
	for i in sk.get_bone_count():
		var name=String(sk.get_bone_name(i)).trim_prefix("mixamorig_").trim_prefix("mixamorig:")
		bones[name]=i
	for side in ["Left","Right"]:
		for suffix in ["UpLeg","Leg","Foot","ToeBase","Arm","ForeArm","Hand","HandMiddle1"]:
			if not bones.has(side+suffix):return
		legs.append([bones[side+"UpLeg"],bones[side+"Leg"],bones[side+"Foot"],bones[side+"ToeBase"]])
		arms.append([bones[side+"Arm"],bones[side+"ForeArm"],bones[side+"Hand"],bones[side+"HandMiddle1"]])
	if not (bones.has("Head") and bones.has("Hips") and bones.has("Spine2")):return
	head=bones.Head
	hips=bones.Hips
	spine=bones.Spine2
	clip=player.assigned_animation
	player.pause()
	# Freeze a reproducible reach. All transforms used below are local to
	# this actor. No resource or animation is shared or edited.
	if player.has_animation("Zombie Reach"):
		player.play("Zombie Reach",0.)
		player.seek(.235,true)
		player.pause()
	for pair in [legs,arms]:
		for chain in pair:
			for j in 3:base[chain[j]]=sk.get_bone_pose_rotation(chain[j])
	base[spine]=sk.get_bone_pose_rotation(spine)
	base[head]=sk.get_bone_pose_rotation(head)
	points.resize(4)
	var arm=arms[1]
	var shoulder=sk.global_transform*position(arm[0])
	var reach=(position(arm[0]).distance_to(position(arm[1]))+position(arm[1]).distance_to(position(arm[2])))*model.scale.y
	jump=clampf(2.004-shoulder.y+root.global_position.y-reach,.0,.43)
	ready=true

func sample_track(table,f):
	for i in range(1,table.size()):
		var p=table[i-1]
		var q=table[i]
		if f>q.x:continue
		var a=table[maxi(0,i-2)]
		var b=table[mini(i+1,table.size()-1)]
		var t=clampf((f-p.x)/(q.x-p.x),.0,1.)
		var step=q.x-p.x
		var m=(q-a)*step/(q.x-a.x)
		var n=(b-p)*step/(b.x-p.x)
		var v=p.lerp(q,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*m-t*n)
		return Vector3(v.y,v.z,v.w)
	var last=table[-1]
	return Vector3(last.y,last.z,last.w)

func position(bone):
	return sk.get_bone_global_pose(bone).origin

func align(bone,vector,goal,weight):
	if weight<=.0 or vector.length_squared()<.0000001 or goal.length_squared()<.0000001:return
	var turn=Quaternion(vector.normalized(),goal.normalized())
	if weight<.9999:turn=Quaternion.IDENTITY.slerp(turn,weight)
	var parent=sk.get_bone_parent(bone)
	var q=sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone,(q.inverse()*turn*q*sk.get_bone_pose_rotation(bone)).normalized())

func bend(bone,axis,angle):
	var parent=sk.get_bone_parent(bone)
	var q=sk.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var turn=Quaternion((inverse.basis*axis).normalized(),angle)
	sk.set_bone_pose_rotation(bone,(q.inverse()*turn*q*sk.get_bone_pose_rotation(bone)).normalized())

func solve(chain,point,pole,touch,weight):
	var a=position(chain[0])
	var b=position(chain[1])
	var c=position(chain[2])
	var target=c.lerp(inverse*point,weight)
	var first=a.distance_to(b)
	var second=b.distance_to(c)
	var ray=target-a
	if ray.length_squared()<.000001:return frame*c
	var axis=ray.normalized()
	var d=clampf(ray.length(),absf(first-second)+.0001,first+second-.0003)
	var along=(first*first-second*second+d*d)/(2.*d)
	var h=sqrt(maxf(.0,first*first-along*along))
	var way=(inverse.basis*pole).slide(axis)
	if way.length_squared()<.00001:way=Vector3.UP.slide(axis)
	var mid=a+axis*along+way.normalized()*h
	align(chain[0],b-a,mid-a,1.)
	var joint=position(chain[1])
	align(chain[1],position(chain[2])-joint,a+axis*d-joint,1.)
	var end=position(chain[2])
	align(chain[2],position(chain[3])-end,inverse.basis*touch,weight)
	return frame*end

func capture():
	for i in base:sk.set_bone_pose_rotation(i,base[i])
	frame=sk.global_transform
	inverse=frame.affine_inverse()

func hit_points():
	var hip=frame*position(hips)
	var chest=frame*position(spine)
	var skull=frame*position(head)
	points[0]=skull+(skull-chest).normalized()*.091
	points[1]=chest.lerp(hip,.23)
	points[2]=hip.lerp((frame*position(legs[0][1])+frame*position(legs[1][1]))*.5,.43)
	points[3]=(soles[0]+soles[1])*.5+UP*.13

func aim(height):
	if not ready:return root.position+UP*height*1.78
	return points[0 if height>.8 else (1 if height>.56 else (2 if height>.3 else 3))]

func place(p,angle,lean,roll):
	root.position=p
	root.rotation.y=angle
	# Lean around the hips. Pitching around the floor swings the ankles
	# out of the wall each time the torso moves.
	model.rotation=Vector3(lean,.0,roll)
	var hip=Vector3.UP*.994*model.scale.y
	model.position=hip-model.transform.basis.orthonormalized()*hip
	if ready:capture()

func landing(outside):
	return rail+(land_out if outside else land_in)

func ledge(foe,origin,t,yaw=PI,offset=.0):
	rail=origin
	progress=t
	var frame_dir=Basis(Vector3.UP,yaw)
	land_in=frame_dir*Vector3(.0,1.64+offset,1.553)
	land_out=frame_dir*Vector3(.0,.0,-.913)
	var along=sample_track(BODY,t)
	along.x+=jump*smoothstep(.066,.25,t)*(1.-smoothstep(.261,.493,t))
	var sway=sin(PI*t)*sin(t*TAU*2.04)
	var p=origin+frame_dir*Vector3(-sway*.075,along.x+offset*smoothstep(.68,.96,t),along.y)
	p+=(start_pos-(origin-frame_dir.z*1.326))*(1.-smoothstep(.0,.129,t))
	foe.pos=p
	place(p,yaw,along.z,.096*sway)
	if not ready:return
	var weight=smoothstep(.0,.132,t)*(1.-smoothstep(.924,1.,t))
	var basis=root.basis
	var f=basis.z
	var r=basis.x
	bend(spine,r,-.105*weight+.161*sin(PI*smoothstep(.41,.92,t)))
	bend(head,r,-.25*weight+.21*sin(PI*smoothstep(.56,.83,t)))
	for i in 2:
		var s=1. if i==0 else -1.
		var foot=sample_track(LEADING if i==0 else TRAILING,t)
		var vector=origin+basis*Vector3(s*foot.x,foot.y+offset*smoothstep(.18,1.1,foot.z),foot.z)
		var brace=smoothstep(.14,.315,t)*(1.-smoothstep(.52+i*.136,.653+i*.136,t))
		var knee=r*s*(.21+.817*brace)+f*(1.-brace*1.32)+UP*(.29+.32*brace)
		soles[i]=solve(legs[i],vector,knee,f+UP*lerpf(-.673,.066,brace)+r*s*.22,weight)
		var start=.25+.023*i
		var end=.611+.041*i
		var contact=smoothstep(.046,start,t)*(1.-smoothstep(end,end+.161,t))
		var grip=origin+basis*(ANCHOR+Vector3(s*(.281 if i==0 else .321),.039,.0))
		markers[i]=grip
		var flex=smoothstep(.239,.63,t)
		var bend_dir=r*(s*(.54+.41*flex))-f*.74-UP*(.369-.44*flex)
		var relaxed=(frame*position(arms[i][0]))+r*s*.202+f*(.358+.17*i)-UP*.312
		var rest=relaxed.lerp(grip,contact)
		hands[i]=solve(arms[i],rest,bend_dir,f-UP*(.34+.179*flex),weight)
		if t>start and t<end:peak_error=maxf(peak_error,hands[i].distance_to(grip))
	hit_points()

func rung(t):
	# Alternate holds. Each hand or boot is planted for half a cycle
	# while the opposite one clears the rung below.
	var f=fposmod(t,2.)
	return Vector2(2.*floorf(t*.5)+2.*smoothstep(.831,2.,f),sin(PI*smoothstep(.831,2.,f)))

func scale_wall(foe,origin,lift,weight):
	rail=origin
	land_out=Vector3(0.,.0,-1.115)
	progress=.0
	var beat=lift/.33
	var sway=sin(PI*beat)*weight
	var p=origin+Vector3(-.066*sway,lift,-.531-.056*weight*sin(TAU*beat))
	p.z-=.279*(1.-smoothstep(.0,.45,lift))
	foe.pos=p
	place(p,.0,.052*weight,sway*.093)
	if not ready:return
	bend(spine,AHEAD,.07*sway)
	bend(head,LEFT,-.215*weight)
	for i in 2:
		var side=1. if i==0 else -1.
		var hand=rung(beat+i+.56)
		var foot=rung(beat+(1-i)+.35)
		var wrist=origin+Vector3(.259*side,1.681+(hand.x-i)*.33,-.099-.141*hand.y)
		wrist.y=minf(wrist.y,origin.y+4.401)
		var shoe=origin+Vector3(.158*side,.138+(foot.x-(1-i))*.33,-.303-.13*foot.y)
		shoe.y=maxf(shoe.y,origin.y+.134)
		hands[i]=solve(arms[i],wrist,Vector3(side*.68,-.54,-.47),AHEAD+UP*.28,weight)
		soles[i]=solve(legs[i],shoe,Vector3(.987*side,.453,.123),AHEAD-UP*.075,weight)
	hit_points()

func release():
	model.position=Vector3.ZERO
	model.rotation=Vector3.ZERO
	if not ready:return
	for i in base:sk.set_bone_pose_rotation(i,base[i])
	if player and clip!="":player.play(clip,.15)
