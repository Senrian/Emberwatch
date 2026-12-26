extends RefCounted

# Animation layers restore the recorded pose before each frame. Reach targets
# are in actor coordinates, which keeps props aligned on slopes and doorsteps.
var sk
var actor
var arms=[]
var previous={}
var chest
var waist
var head
var head_axis

func _init(node,skeleton):
	actor=node
	sk=skeleton
	chest=sk.find_bone("mixamorig_Spine2")
	waist=sk.find_bone("mixamorig_Spine")
	head=sk.find_bone("mixamorig_Head")
	head_axis=sk.get_bone_global_rest(head).basis.orthonormalized().inverse()*Vector3.BACK
	for side in ["Right","Left"]:
		var bones=[]
		for key in ["Arm","ForeArm","Hand","HandMiddle1"]:bones.append(sk.find_bone("mixamorig_"+side+key))
		arms.append(bones)

func restore():
	for bone in previous:sk.set_bone_pose_rotation(bone,previous[bone])
	previous.clear()

func _turn(index,rotation,w):
	var old=sk.get_bone_pose_rotation(index)
	if not previous.has(index):previous[index]=old
	var parent=sk.get_bone_global_pose(sk.get_bone_parent(index)).basis.orthonormalized()
	var q=(parent.inverse()*rotation*parent).get_rotation_quaternion()
	sk.set_bone_pose_rotation(index,old.slerp(q*old,w).normalized())

func lean(pitch,twist,w):
	if w<.002:return
	_turn(waist,Basis.from_euler(Vector3(pitch*.542,twist*.5,.0)),w)
	_turn(chest,Basis.from_euler(Vector3(pitch*.458,twist*.5,.0)),w)

func hand(side):
	var t=sk.get_bone_global_pose(arms[side][2])
	return sk.global_transform*t.origin

func chin():
	return sk.global_transform*sk.get_bone_global_pose(head).origin

func follow(target,w,drift=.0):
	if w<.002:return
	var axis=(sk.get_bone_global_pose(head).basis*head_axis).normalized()
	var local=(sk.global_transform.affine_inverse()*target-sk.get_bone_global_pose(head).origin).normalized()
	var yaw=clampf(angle_difference(atan2(axis.x,axis.z),atan2(local.x,local.z)),-.733,.733)
	var pitch=clampf(asin(clampf(axis.y,-1.,1.))-asin(clampf(local.y,-1.,1.)),-.41,.57)
	_turn(head,Basis.from_euler(Vector3(pitch+drift,yaw,.0)),w)

func reach(side,target,w,fingers=Vector3.ZERO):
	if w<.002:return
	var limb=arms[side]
	var shoulder=sk.get_bone_global_pose(limb[0]).origin
	var elbow=sk.get_bone_global_pose(limb[1]).origin
	var wrist=sk.get_bone_global_pose(limb[2]).origin
	var aim=sk.global_transform.affine_inverse()*target
	var a=elbow.distance_to(shoulder)
	var b=wrist.distance_to(elbow)
	var vector=aim-shoulder
	var length0=clampf(vector.length(),absf(a-b)+.005,a+b-.006)
	var axis=vector.normalized()
	var bend=(a*a-b*b+length0*length0)*.5/length0
	var outward=signf(sk.get_bone_global_rest(limb[0]).origin.x)
	var pole=Vector3(outward*.821,-1.,-.796)
	var lateral=(pole-pole.dot(axis)*axis).normalized()
	var e=axis*bend+lateral*sqrt(maxf(.0,a*a-bend*bend))
	var rotation=Basis(Quaternion((elbow-shoulder).normalized(),e.normalized()))
	_turn(limb[0],rotation,w)
	elbow=sk.get_bone_global_pose(limb[1]).origin
	wrist=sk.get_bone_global_pose(limb[2]).origin
	_turn(limb[1],Basis(Quaternion((wrist-elbow).normalized(),(aim-elbow).normalized())),w)
	if fingers!=Vector3.ZERO and limb[3]>=0:
		var joint=sk.get_bone_global_pose(limb[3]).origin-sk.get_bone_global_pose(limb[2]).origin
		_turn(limb[2],Basis(Quaternion(joint.normalized(),fingers.normalized())),w)
