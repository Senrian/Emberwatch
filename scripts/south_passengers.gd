extends "res://scripts/south_craft.gd"
# The town's two commuter rigs sit on different benches. The poses are
# computed in each skeleton's own rest space so hands, ankles and fingers
# meet the page, knees and deck without scaling the bones.
var riders=[]
var previous=-2.
var lean=.0
const SEATS=[Vector3(.917,1.681,.698),Vector3(-.297,1.673,-.7)]

func _init(parent,kit):
	super(parent,kit)
	limit=34.
	var gazette=ShaderMaterial.new()
	gazette.shader=preload("res://scripts/south_gazette.gdshader")
	materials.gazette=gazette
	_traveller("arjun",0)
	_traveller("olivia",1)
	_satchel(Vector3(-.237,1.589,.743),.031,"964728")
	_ring_case(Vector3(-1.803,3.098,.794))
	_ring_case(Vector3(1.839,3.098,-.812))
	_book_stack(Vector3(2.431,1.593,.729))
	flush()

func _traveller(asset,index):
	var male=index==0
	var node=load("res://assets/neighbors/"+asset+".glb").instantiate()
	root.add_child(node)
	node.name="ReadingPassenger" if male else "WindowPassenger"
	var anim=node.find_child("AnimationPlayer",true,false)
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.stop()
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=33.
		mesh.visibility_range_end_margin=4.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rig=node.find_children("*","Skeleton3D",true,false)[0]
	rig.reset_bone_poses()
	var hips=_rest(rig,"Hips").origin
	node.rotation.y=PI if male else .0
	node.position=SEATS[index]-node.basis*hips
	var face=node.find_child("Body",true,false)
	var eyebrows={}
	for channel in face.get_blend_shape_count():eyebrows[face.mesh.get_blend_shape_name(channel)]=channel
	var chest=.102 if male else .122
	for i in range(3):
		_pose(rig,["Spine","Spine1","Spine2"][i],Basis(EAST,chest*(i+1)/3.))
	for sign0 in [-1.,1.]:
		var side="Left" if sign0>0. else "Right"
		# A little outward knee spread. Keep the shin and foot almost
		# vertical so the shoe sole lies along the carriage floor.
		var thigh="UpLeg"
		var hip=_origin(rig,side+thigh)
		var shin_length=_rest(rig,side+"Leg").origin.distance_to(_rest(rig,side+"Foot").origin)
		var ankle=1.239
		var h=ankle+shin_length-.005-SEATS[index].y
		var target=hip+Vector3(sign0*(.043 if male else .012),h,.409)
		_aim(rig,side+"UpLeg",side+"Leg",target)
		var knee=_origin(rig,side+"Leg")
		_aim(rig,side+"Leg",side+"Foot",knee+Vector3(sign0*.009,-shin_length,.047 if male else .013))
		_pose(rig,side+"Foot",Basis(UP,sign0*.084))
		# Relax the elbows beside the torso and turn the palms inward.
		var shoulder=_origin(rig,side+"Arm")
		var arm_angle=Vector3(.041*sign0,-.246,.132 if male else .119)
		_aim(rig,side+"Arm",side+"ForeArm",shoulder+arm_angle)
		var wrist=hips+Vector3(.163*sign0,.242,.351) if male else hips+Vector3(.129*sign0,.206,.223)
		_aim(rig,side+"ForeArm",side+"Hand",wrist)
		var hand=_origin(rig,side+"Hand")
		var finger=Vector3(-.023*sign0,.073,.131) if male else Vector3(-.044*sign0,-.014,.131)
		_aim(rig,side+"Hand",side+"HandMiddle1",hand+finger)
	var reader={"node":node,"rig":rig,"face":face,"smile":eyebrows,"id":index,"hips":hips}
	riders.append(reader)
	_breathe(reader,.0)
	if male:
		var left=_origin(rig,"LeftHand")
		var right=_origin(rig,"RightHand")
		var center=left.lerp(right,.5)+Vector3(.0,.095,.125)
		_paper(node,center)
	else:
		var loc=node.position+Vector3(.0,hips.y+.122,.239)
		_journal(loc)
		_wrap(SEATS[index])
	var glow=OmniLight3D.new()
	glow.light_color=Color("ffedda")
	glow.position=hips+Vector3(.0,.667,.462)
	glow.light_energy=.128
	glow.omni_range=1.066
	glow.light_specular=.081
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=6.
	glow.distance_fade_length=3.
	node.add_child(glow)

func _bone(rig,label):
	return rig.find_bone("mixamorig_"+label)
func _rest(rig,label):
	return rig.get_bone_global_rest(_bone(rig,label))
func _origin(rig,label):
	return rig.get_bone_global_pose(_bone(rig,label)).origin
func _pose(rig,label,world_rotation):
	var j=_bone(rig,label)
	var parent=rig.get_bone_parent(j)
	var goal=world_rotation*_rest(rig,label).basis
	if parent>=0:goal=rig.get_bone_global_pose(parent).basis.inverse()*goal
	rig.set_bone_pose_rotation(j,goal.orthonormalized().get_rotation_quaternion())
func _aim(rig,label,child,end):
	var original=(_rest(rig,child).origin-_rest(rig,label).origin).normalized()
	var goal=(end-_origin(rig,label)).normalized()
	_pose(rig,label,Basis(Quaternion(original,goal)))

func _breathe(person,t):
	var reader=person.id==0
	var clock=t+person.id*1.73
	var breath=sin(clock*1.463)*.009
	var gaze=sin(clock*.673)*.027
	var yaw=sin(clock*.631)*.019
	var pitch=.638 if reader else .097
	if not reader:
		var turn=smoothstep(.191,.826,cos(clock*.519))
		yaw=turn*.527-.173+gaze*.391
		pitch=.064+.18*turn+.084*cos(clock*.344)
	elif cos(clock*.349+2.41)>.47:
		var glance=smoothstep(.47,.914,cos(clock*.349+2.41))
		yaw+=glance*-.357
		pitch-=.563*glance
	var rig=person.rig
	_pose(rig,"Neck",Basis(UP,yaw*.282)*Basis(EAST,.114+pitch*.327+breath))
	_pose(rig,"Head",Basis(UP,yaw+gaze)*Basis(EAST,pitch+breath)*Basis(SOUTH,lean+.018*sin(clock*1.226)))
	if person.face.get_blend_shape_count()>5:
		var blink=pow(maxf(.0,cos(clock*1.513)),248.)
		person.face.set_blend_shape_value(1,blink)
		person.face.set_blend_shape_value(2,blink)
		person.face.set_blend_shape_value(4,.084)
		person.face.set_blend_shape_value(5,.084)

func tick(clock,eye):
	var dist=root.global_position.distance_squared_to(eye)
	if dist>38.*38.:return
	if dist>11.*11. and clock-previous<.072 and clock>previous:return
	if absf(clock-previous)<.012:return
	previous=clock
	lean=.017*cos(clock*1.482)
	for passenger in riders:_breathe(passenger,clock)

func _paper(node,p):
	var center=node.position+node.basis*p
	var angle=node.basis*Basis(EAST,.663)
	var page=PlaneMesh.new()
	page.orientation=PlaneMesh.FACE_Z
	page.size=Vector2(.209,.296)
	page.subdivide_width=8
	page.subdivide_depth=6
	for s in [-1.,1.]:
		var rot=angle*Basis(UP,s*.169)
		var q=center+rot.x*(.104*s)
		emit(page,q,rot,"f7ebce" if s<0. else "286144","gazette")
		var title=text("南 岸 新 闻" if s>0. else "海 萤 晚 报",q+rot*Vector3(.0,.119,.014),.021,"fff2d1")
		title.basis=rot
		title.visibility_range_end=9.
		title.visibility_range_end_margin=1.
		var date=text("第  26  期       ·       夕 刊",q+rot*Vector3(.0,-.139,.014),.006,INK)
		date.basis=rot
		date.visibility_range_end=6.
		date.visibility_range_end_margin=.5

func _wrap(p):
	# A folded cotton shawl follows the two knees and hangs over the skirt.
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=PackedVector3Array()
	var tex=PackedVector2Array()
	var cloth=[[.074,.086,.169],[.149,.102,.202],[.249,.094,.219],[.371,.062,.232],[.442,.031,.23],[.506,.003,.223],[.539,-.071,.216],[.543,-.129,.221],[.562,-.243,.227],[.58,-.321,.238]]
	for j in cloth.size():
		var section=cloth[j]
		for i in range(19):
			var u=i/18.
			var x=u*2.-1.
			var v=j/float(cloth.size()-1)
			var fold=.011*sin(x*11.23+v*6.11)+.006*cos(x*16.34-v*3.03)
			var side=pow(absf(x),5.)
			var height=section[1]-.135*side-.021*absf(x)+fold+.058*clampf(1.-pow(maxf(.0,absf(v-.338)-.141)*5.,2.),.0,1.)
			var reach=section[0]-.047*side-.026*cos(x*7.)*v
			var offset=Vector3(x*section[2]+.02*v,height,reach)
			rows.append(p+offset)
			tex.append(Vector2(u,v))
	for j in range(cloth.size()-1):
		for i in range(18):
			var id=j*19+i
			for index in [id,id+1,id+19,id+1,id+20,id+19]:
				mesh.set_uv(tex[index])
				mesh.add_vertex(rows[index])
	mesh.index()
	mesh.generate_normals()
	var drape=MeshInstance3D.new()
	drape.mesh=mesh.commit()
	var weave=ShaderMaterial.new()
	weave.shader=preload("res://scripts/south_blanket.gdshader")
	drape.material_override=weave
	drape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drape.visibility_range_end=22.
	drape.visibility_range_end_margin=3.
	root.add_child(drape)
	for i in range(1,18):
		var q=rows[rows.size()-19+i]
		rod(q,q+Vector3(.006*sin(i),-.028+.016*cos(i),.008),.004,IVORY_ALT,"cloth")

const CHARCOAL="574c40"

func _journal(p):
	var rot=Basis(EAST,.093)
	board(p,Vector3(.331,.043,.248),INDIGO,"cloth",rot)
	board(p+UP*.012,Vector3(.319,.024,.235),IVORY_ALT,"cloth",rot)
	board(p+UP*.028,Vector3(.326,.011,.242),PINE,"cloth",rot)
	board(p+UP*.035,Vector3(.141,.004,.077),GOLD,"bronze",rot)

const IVORY_ALT="e4d7b7"

func _satchel(p,yaw,tint):
	var r=Basis(UP,yaw)
	var q=p+UP*.143
	board(q,Vector3(.398,.27,.217),tint,"cloth",r)
	oval(q+UP*.122,Vector3(.397,.111,.231),tint,"cloth",r)
	for s in [-1.,1.]:
		var b=q+r.x*.139*s
		oval(b,Vector3(.071,.28,.232),tint,"cloth",r)
		board(b,Vector3(.026,.281,.242),BEAM,"trim",r)
		board(b+UP*.149,Vector3(.026,.029,.212),BEAM,"trim",r)
		var catch0=b-r.z*.123
		board(catch0,Vector3(.048,.033,.014),GOLD,"bronze",r)
		board(catch0-r.z*.009,Vector3(.026,.017,.012),CHARCOAL,"cloth",r)
		rod(q+UP*.152+r.x*.073*s,q+UP*.233+r.x*.066*s,.012,BEAM,"cloth")
	rod(q+UP*.233+r.x*.071,q+UP*.233-r.x*.071,.017,BEAM,"cloth")
	var flap=q-r.z*.124+UP*.094
	board(flap,Vector3(.373,.122,.023),"955731","cloth",r)
	board(flap-r.z*.014,Vector3(.094,.044,.014),BRASS,"bronze",r)

func _ring_case(p):
	var q=p+UP*.123
	var shade="52413a" if p.z<.0 else "604331"
	board(q,Vector3(.68,.227,.286),shade,"cloth")
	for s in [-1.,1.]:
		board(q+EAST*.233*s,Vector3(.031,.239,.297),GOLD,"cloth")
		for d in [-1.,1.]:
			var b=q+EAST*.322*s+UP*.104*d
			board(b,Vector3(.051,.039,.293),BRASS,"bronze")
			board(q+Vector3(.236*s,.0,.151*d),Vector3(.037,.031,.017),GOLD,"bronze")

func _book_stack(p):
	for i in range(3):
		var basis=Basis(UP,.097*i-.139)
		var q=p+UP*(.026+.048*i)
		board(q,Vector3(.323,.042,.207),[INDIGO,SEA,"903320"][i],"cloth",basis)
		board(q+SOUTH*.003,Vector3(.315,.031,.207),RICE,"cloth",basis)
	board(p+UP*.16,Vector3(.274,.014,.199),BEAM,"trim")
	for j in [-1.,1.]:
		board(p+UP*.093+EAST*.107*j,Vector3(.012,.194,.236),SAKE_ALT,"cloth")
const SAKE_ALT="d5bd92"
