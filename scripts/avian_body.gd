extends RefCounted
# Anatomical units use breast-to-rump length. All species share a rig,
# but their proportions, profiles, bill, wing tips and plumage differ.
enum { EAGLE, HERON, DRAKE, HEN, FISHER }
const UNITS=[.493,.464,.357,.339,.108]
const SPANS=[2.09,1.88,1.22,1.23,1.48]
const RADII=[.252,.225,.266,.265,.292]
const HEAD=[.132,.112,.147,.147,.198]
const BODY=0
const NECK=1
const LINKS=11
const SKULL=12
const MANDIBLE=13
const TAIL=14
const PORT=15
const STARBOARD=19
const LLEG=23
const RLEG=26
const TOTAL=29
const CACHE="res://assets/avian/"
const FILES=["eagle.res","heron.res","drake.res","hen.res","kingfisher.res"]
const BONE_NAMES=["thorax","nape_1","nape_2","nape_3","nape_4","nape_5","nape_6","nape_7","nape_8","nape_9","nape_10","nape_11","skull","mandible","tail","left_shoulder","left_elbow","left_wrist","left_hand","right_shoulder","right_elbow","right_wrist","right_hand","left_thigh","left_ankle","left_foot","right_thigh","right_ankle","right_foot"]
var kind:int
var mesh:ArrayMesh
var skin=Skin.new()
var st:SurfaceTool
var bone=0
var part=0
var bones=[]
var weights=PackedFloat32Array([1.,0.,0.,0.])
var colors={}
var top:Color
var side:Color
var chest:Color
var belly:Color
var cap:Color
var cheek:Color
var throat:Color
var upper:Color
var lower:Color
var leg:Color
var toe:Color
var duck:bool
var radius:float
var span:float
var head:float
var unit:float
var faces=0

func _init(type:int,mat:Material,build=false):
	kind=type
	unit=UNITS[kind]
	radius=RADII[kind]
	span=SPANS[kind]
	head=HEAD[kind]
	duck=kind==DRAKE or kind==HEN
	for i in TOTAL:
		bones.append(PackedInt32Array([i,0,0,0]))
		skin.add_bind(i,Transform3D.IDENTITY)
	var file=CACHE+FILES[kind]
	if not build and ResourceLoader.exists(file):
		mesh=load(file)
		mesh.surface_set_material(0,mat)
		faces=mesh.surface_get_array_index_len(0)/3
		return
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	_palette()
	_torso()
	_mantle()
	_neck()
	_face()
	_tail()
	for s in [-1,1]:
		_wing(s)
		_leg(s)
	st.index()
	mesh=st.commit()
	faces=mesh.surface_get_array_index_len(0)/3
	st=null

func spawn(parent:Node3D)->Skeleton3D:
	var skeleton=Skeleton3D.new()
	for i in TOTAL:
		skeleton.add_bone(BONE_NAMES[i])
		if i!=0:skeleton.set_bone_parent(i,0)
		skeleton.set_bone_rest(i,Transform3D.IDENTITY)
	parent.add_child(skeleton)
	skeleton.scale=Vector3.ONE*unit
	var plumage=MeshInstance3D.new()
	plumage.mesh=mesh
	plumage.skin=skin
	plumage.skeleton=NodePath("..")
	plumage.custom_aabb=AABB(Vector3(-2.5,-1.7,-2.),Vector3(5.,4.,4.))
	skeleton.add_child(plumage)
	return skeleton

func _c(id:String)->Color:
	if not colors.has(id):colors[id]=Color(id).srgb_to_linear()
	return colors[id]

func _palette():
	var swatches=[
		["442e21","593d2a","64412e","39261d","704728","805939","996338","715342","291f1d","cab17c","d69839"],
		["748490","8492a1","e1dfd2","c2c6c5","f7f3df","efeaca","efe9d6","91a0af","29313d","a69251","968049"],
		["736658","9c998d","6f3726","bbc1ba","043828","105640","163c2e","7a7266","504d4e","dc6a25","f57a22"],
		["53412c","987348","ae8655","c09a65","6c4a2c","bca06e","cfad78","786145","523d30","cc6423","e16e21"],
		["099eac","217990","c65f1e","c47a34","0a4a65","dc7b29","fff5d8","096284","153e59","b34524","e44d25"]
	][kind]
	top=_c(swatches[0])
	side=_c(swatches[1])
	chest=_c(swatches[2])
	belly=_c(swatches[3])
	cap=_c(swatches[4])
	cheek=_c(swatches[5])
	throat=_c(swatches[6])
	upper=_c(swatches[7])
	lower=_c(swatches[8])
	leg=_c(swatches[9])
	toe=_c(swatches[10])

func _v(p:Vector3,n:Vector3,c:Color,uv:Vector2):
	st.set_bones(bones[bone])
	st.set_weights(weights)
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(uv)
	st.set_uv2(Vector2(part,kind))
	st.add_vertex(p)

func _hull(rows:Array,sections:int=12):
	if sections>=16:
		var smooth=[]
		for j in range(rows.size()-1):
			var prev=rows[maxi(j-1,0)]
			var a=rows[j]
			var b=rows[j+1]
			var after=rows[mini(j+2,rows.size()-1)]
			var mid=[lerpf(a[0],b[0],.5)]
			for k in range(1,4):
				var y=(a[k]+b[k])*.5+(a[k]-prev[k]+b[k]-after[k])*.0625
				mid.append(maxf(.001,y) if k>1 else y)
			for k in range(4,7):mid.append(a[k].lerp(b[k],.5))
			smooth.append(a)
			smooth.append(mid)
		smooth.append(rows[-1])
		rows=smooth
	for j in range(rows.size()-1):
		for i in sections:
			for k in [0,1,2,2,1,3]:
				var r=j+k%2
				var row=rows[r]
				var a=(i+int(k>=2))*TAU/sections
				var b=cos(a)
				var x=sin(a)
				var p=Vector3(x*row[2],row[1]+b*row[3],row[0])
				if r==0 or r==rows.size()-1:p=Vector3(0.,row[1],row[0])
				var before=rows[maxi(0,r-1)]
				var after=rows[mini(rows.size()-1,r+1)]
				var dz=after[0]-before[0]
				var slope=(x*x*(after[2]-before[2])+b*(after[1]-before[1])+b*b*(after[3]-before[3]))/maxf(.001,dz)
				var n=Vector3(x,b,-slope).normalized()
				var c=row[5].lerp(row[4] if b>0 else row[6],smoothstep(.03,.91,absf(b)))
				var v=(p.z/head+1.25)/2.41 if part==6 else float(r)/(rows.size()-1)
				_v(p,n,c,Vector2(a/TAU,v))

func _spot(center:Vector3,extent:Vector3,c:Color,slices:int=9):
	for j in 6:
		for i in slices:
			for k in [0,1,2,2,1,3]:
				var a=(i+int(k>=2))*TAU/slices
				var r=j+k%2
				var rad=PI*(r/6.-.5)
				var n=Vector3(sin(a)*cos(rad),cos(a)*cos(rad),sin(rad))
				_v(center+n*extent,n,c,Vector2(a/TAU,r/6.))

func _plume(a:Vector3,b:Vector3,out:Vector3,width:float,base:Color,tip:Color,curve:float=.012):
	var axis=(b-a).normalized()
	var across=axis.cross(out).normalized()
	var n=across.cross(axis).normalized()
	for j in 4:
		for edge in [-1.,1.]:
			for k in [0,1,2,2,1,3]:
				var r=j+k%2
				var t:float=[0.,.32,.75,.94,1.][r]
				var w:float=[.26,1.,.89,.52,.05][r]
				var u=edge if k>=2 else 0.
				var p=a.lerp(b,t)+across*(u*width*.5*w)+n*(curve*sin(t*PI)-absf(u)*width*.061)
				var shade=base.lerp(tip,smoothstep(.19,.96,t))
				_v(p,(n+across*u*.12).normalized(),shade,Vector2(u*.5+.5,t))

func _rod(a:Vector3,b:Vector3,ra:float,rb:float,tint:Color,sides:int=6):
	var axis=(b-a).normalized()
	var tangent=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
	for i in sides:
		for k in [0,1,2,2,1,3]:
			var t=k%2
			var f=(i+int(k>=2))/float(sides)
			var n=tangent.rotated(axis,f*TAU)
			var p=b+n*rb if t==1 else a+n*ra
			_v(p,n,tint,Vector2(f,t))


func _torso():
	bone=BODY
	part=0
	var r=radius
	var patch=_c("28272a") if kind==DRAKE else top
	var pad=_c("dddacf") if kind==DRAKE else side
	var mantle=top.lerp(side,.31)
	_hull([
		[-.512,.034,.012,.012,chest,chest,chest],
		[-.465,.028,r*.51,r*.56,mantle,chest,chest],
		[-.378,.012,r*.78,r*.85,mantle,chest,chest],
		[-.216,0.,r*.946,r*1.06,top,chest,chest.lerp(belly,.24)],
		[-.142,-.008,r,r*1.06,top,chest,belly],
		[-.108,-.009,r,r*1.047,top,side,belly],
		[.051,.002,r*.99,r,top,side,belly],
		[.223,.006,r*.86,r*.81,top,side,belly],
		[.341,.019,r*.68,r*.61,patch,pad,belly],
		[.453,.048,r*.41,r*.39,patch,patch,pad],
		[.57,.064,.008,.012,patch,patch,patch]
	],26)
	part=1
	for s in [-1.,1.]:
		for j in 7:
			var f=j/6.
			var a=Vector3(s*(.13+f*.47)*r,r*(.97-.23*f),-.31+f*.009)
			var b=Vector3(s*(.19+.46*f)*r,r*(.85-.06*f),.193-.15*f)
			var tone=top.lerp(upper,f*.61)
			_plume(a,b,Vector3(s*.35,1.,0.),r*.47,tone*.82,tone*1.08,.031)
		for j in 9:
			var f=j/8.
			var a=Vector3(s*(.34+.49*f)*r,-r*(.16+.22*f),-.37+.24*f)
			var b=Vector3(s*(.14+.57*f)*r,-r*(1.02-.19*f),-.112+.33*f)
			var col=chest.lerp(side,f*.67)
			if kind==HEN:col=col.lerp(lower,.48)
			if kind==HERON:col=col.lerp(_c("fcf5dc"),.51)
			_plume(a,b,Vector3(s*.57,-1.,-.38),.051,col*.82,col*1.04,.013)
	if kind==FISHER:
		_plume(Vector3(0,.311,-.22),Vector3(0,.119,.47),Vector3.UP,.134,_c("148aa8"),_c("19e3d9"),.058)

func _mantle():
	bone=BODY
	part=1
	for sign_x in [-1.,1.]:
		# Coverts following the curved flanks. Radius follows the body profile
		# so the roots disappear beneath the adjacent row, not above it.
		for band in 3:
			for k in 11:
				var seed=sin(53.43*k+band*3.17+sign_x)
				var theta=.64+k*.182+.044*band+.028*seed
				var radial=Vector3(sign_x*sin(theta),cos(theta),0.)
				var depth=-.26+band*.131+.018*seed
				var start=Vector3(0.,.002,depth)+radial*radius*(.88+.028*band)
				var tip_z=depth+.218+.031*seed
				var end=Vector3(0.,-.009,tip_z)+radial*radius*(.984-.023*band)
				var tint=top.lerp(side,smoothstep(.49,1.46,theta))
				if theta>1.72:tint=tint.lerp(belly,.57)
				if band==0 and theta>1.38:tint=tint.lerp(chest,.74)
				if kind==HEN:tint=tint.lerp(lower,.32+.181*seed)
				if kind==FISHER:tint=upper.lerp(chest,smoothstep(1.34,1.97,theta+.16*(2-band)))
				_plume(start,end,radial,.062+.011*seed,tint*.76,tint*1.11,.024)
		if kind==HERON:
			for k in 8:
				var f=k/7.
				var start=Vector3(sign_x*(.048+.078*f),.124,-.386)
				var end=Vector3(sign_x*(.031+.122*f),-.156+.09*f+.027*sin(f*16.3),-.433+.142*f)
				var ink=_c("252d39") if k==3 or k==6 else _c("eeeade")
				_plume(start,end,Vector3(sign_x*.2,.0,-1.),.046+.013*cos(k),chest,ink,.043)
		# Short, tapered down along the breast silhouette.
		for i in 38:
			var a=.54+.06*i
			var az=Vector3(sign_x*sin(a),cos(a),.0)
			var wobble=sin(4.73*i+sign_x)*.017
			var start=Vector3(.0,.017,-.374+wobble)+az*radius*.704
			var mid=Vector3(.0,.002,-.293+wobble)+az*radius*1.008
			var tip=Vector3(.0,-.007,-.21+wobble)+az*radius*(1.027+.051*cos(i*11.))
			var color=chest.lerp(top,1.-smoothstep(.73,1.41,a))
			_plume(start,tip,(mid-start).normalized(),.006+.004*cos(i*6.13),color*.81,color*1.1,.004)

func _neck():
	part=7
	var shape=[
		[.173,.161,.146,.142,.138,.129,.119],
		[.136,.111,.075,.061,.058,.058,.061],
		[.158,.132,.119,.113,.102,.104,.119],
		[.158,.132,.119,.113,.102,.104,.119],
		[.213,.208,.194,.184,.177,.169,.158]
	][kind]
	for row in range(LINKS-1):
		for side_id in 14:
			for k in [0,1,2,2,1,3]:
				var idx=row+k%2
				bone=NECK+idx
				var t=idx/float(LINKS-1)
				var u=(side_id+int(k>=2))/14.
				var a=u*TAU
				var n=Vector3(sin(a),0,cos(a))
				var j=mini(5,floori(t*6.))
				var rad=lerpf(shape[j],shape[j+1],t*6.-j)
				var skin_color=chest.lerp(throat,t)
				if kind==HERON:
					skin_color=_c("ddd9c6").lerp(_c("9a9d9f"),smoothstep(.12,.93,n.z))
					if n.z<-.58 and absf(n.x)>.22 and idx<8:skin_color=skin_color.lerp(_c("242838"),.22)
				elif kind==DRAKE:
					skin_color=chest if idx<=1 else (_c("e9e3d6") if idx==2 else cheek)
				elif kind==FISHER:skin_color=cap if n.z>.0 else throat
				_v(n*rad,n,skin_color,Vector2(u,t))

func _face():
	bone=SKULL
	part=6
	var r=head
	_hull([
		[-r*1.25,-r*.162,r*.41,r*.39,cap,cheek,throat],
		[-r*1.04,-.009,r*.71,r*.72,cap,cheek,throat],
		[-r*.7,.0,r*.91,r*.91,cap,cheek,throat],
		[-r*.16,.006,r,r*1.02,cap,cheek,throat],
		[r*.41,.005,r*.96,r*.94,cap,cheek,throat],
		[r*.87,-r*.09,r*.72,r*.76,cap,cheek,throat],
		[r*1.08,-r*.26,r*.28,r*.31,cap,cheek,throat],
		[r*1.16,-r*.31,.003,.002,cap,cheek,throat]
	],26)
	var iris=_c(["bf8732","dca52f","553725","56342b","182e3d"][kind])
	var gold=_c("d6a14c")
	for s in [-1.,1.]:
		part=1
		if kind==HERON:
			var accent=_c("192433")
			for j in 3:
				_plume(Vector3(s*.074,.056,.04),Vector3(s*(.064-j*.013),.002-j*.016,.304+j*.037),Vector3(s,.64,0.),.027,accent,accent*.52,.026)
		elif kind==EAGLE:
			for j in 4:
				_plume(Vector3(s*(.062+j*.008),.081-j*.012,.025),Vector3(s*.09,-.035-j*.025,.195),Vector3(s,1.,.32),.044,_c("996130"),_c("cf9650"),.034)
			_plume(Vector3(s*r*.73,.049,-.134),Vector3(s*r*.98,.041,.036),Vector3(s,.46,0.),.042,_c("9d672c"),_c("79532e"),.021)
		var eye=Vector3(s*r*.92,.114*r,-r*.53)
		part=3
		var er=r*(.162 if kind!=FISHER else .19)
		_spot(eye,Vector3(.55,.99,1.)*er,iris)
		var pupil=eye+Vector3(s*.39,.02,-.11)*er
		_spot(pupil,Vector3(.44,.73,.74)*er,_c("0a0a0b"))
		part=5
		_spot(pupil+Vector3(s*.33,.33,-.36)*er,Vector3.ONE*er*.153,_c("edeacd"),6)
	var bill=_c(["d59827","e99120","d5a82b","a95e24","1b2432"][kind])
	var end=_c(["211f21","e4b046","312d23","392921","12151d"][kind])
	var length:float=[.255,.47,.33,.339,.606][kind]
	var width:float=[.063,.041,.074,.074,.062][kind]
	var y=-r*.193
	var droop=.069 if kind==EAGLE else (.014 if duck else .002)
	part=2
	for side_id in 2:
		var low=side_id==1
		bone=MANDIBLE if low else SKULL
		var base_y=y+(-.014 if low else .009)
		var h=.014 if low else (.026 if duck else .039)
		var broad=.83 if duck else .27
		var finish=length-(.041 if low and kind==EAGLE else .0)
		var terminal=y-droop+(-.002 if low else .002)
		if kind==EAGLE and low:terminal=y-.032
		var mid=gold if kind==HERON else bill
		if kind==HERON or kind==FISHER:
			var top_h=.021 if low else .032
			_hull([
				[-finish,terminal,.0005,.001,end,end,end],
				[-finish*.949,lerpf(terminal,base_y,.14),width*.084,top_h*.131,end,mid,bill],
				[-finish*.755,lerpf(terminal,base_y,.53),width*.292,top_h*.426,mid,mid,bill],
				[-finish*.493,base_y,width*.661,top_h*.753,mid,bill,bill],
				[-r*1.23,base_y,width*.91,top_h*.947,mid,bill,bill],
				[-r*.829,base_y,width,top_h,mid,bill,bill],
				[-r*.659,base_y,width,top_h,bill,bill,bill]
			],14)
			continue
		_hull([
			[-finish,terminal,.002,.002,end,end,end],
			[-finish*.954,lerpf(terminal,base_y,.41),width*broad*.71,h*.41,end,end,end],
			[-finish*.829,lerpf(terminal,base_y,.86),width*broad,h*.67,mid,mid,bill],
			[-finish*.658,base_y+.003,width*(.59 if not duck else 1.),h*.88,mid,bill,bill],
			[-r*.85,base_y,width,h,bill,bill,bill]
		],10)
	bone=SKULL
	for s in [-1.,1.]:
		if kind==HERON or kind==FISHER:
			_spot(Vector3(s*width*.69,y+.019,-r*1.39),Vector3(.006,.004,.017),_c("413124"),7)
		elif duck:
			_spot(Vector3(s*width*.55,y+.024,-r*1.47),Vector3(.008,.005,.016),_c("57432c"),7)

func _tail():
	bone=TAIL
	part=1
	var length:float=[.528,.318,.32,.319,.19][kind]
	for i in range(-5,6):
		var t=i/5.
		var p=Vector3(.038*t,.006,0.)
		var q=Vector3(.17*t,.031-.064*t*t,length-.041*t*t)
		var tip=lower if kind!=DRAKE else _c("272625")
		_plume(p,q,Vector3.UP,.098,top,tip,.023)
	if kind==DRAKE:
		for s in [-1.,1.]:
			_plume(Vector3(.017*s,.066,.09),Vector3(.018*s,.169,.168),Vector3.UP,.053,_c("272322"),_c("141a1c"),.038)


func _wing(s:int):
	var root=PORT if s<0 else STARBOARD
	var lengths=[.452,.439,.392,.34,.262,.171,.016]
	var pigment=upper
	part=0
	# The airfoil is a continuous skin between shoulder, elbow, wrist and hand.
	for j in 6:
		for i in 10:
			for k in [0,1,2,2,1,3]:
				var slot=j+k%2
				bone=root+mini(slot,3)
				var f=(i+int(k>=2))*.1
				var a=f*TAU
				var z=lengths[slot]*(.29+sin(a)*.51)-maxf(slot-3,0)*.016
				var p=Vector3(s*maxf(slot-3,0)*span*.067,cos(a)*(.062-.009*slot),z)
				var n=Vector3(0,cos(a),sin(a)*.32).normalized()
				var color=pigment.lerp(lower,smoothstep(-.2,.93,sin(a)))
				if cos(a)<0.:color=color.lerp(belly,.42)
				_v(p,n,color,Vector2(f,slot/6.))
	part=1
	# Secondary flight feathers overlap, with a smaller row of coverts.
	for j in 3:
		bone=root+j
		var blue=_c("254772")
		var dark=lower
		for i in 5:
			var x=s*(i-1)*.046*span
			var a=Vector3(x,.019,-.034)
			var b=Vector3(x+s*.089,-.021,[.527,.427,.493][j]+.021*cos(i*1.7+j))
			_plume(a,b,Vector3.UP,.099*span,pigment,dark,.026)
			if duck and j>0 and i+j<6:
				_plume(a+Vector3.UP*.018,b+Vector3(.0,.014,-.042),Vector3.UP,.084*span,_c("a3a3a0"),_c("ece5d6"),.044)
				_plume(a+Vector3.UP*.026,b+Vector3(.0,.031,-.081),Vector3.UP,.086*span,_c("273748"),blue,.041)
			var tint=pigment
			if kind==HEN:tint=_c("b39368")
			_plume(a+Vector3.UP*.034,b+Vector3(.0,.047,-.158+.019*sin(i)),Vector3.UP,.076*span,pigment*.58,tint,.018)
		for row in 2:
			for k in 5:
				var t=(k+.32*row)*.044
				var q=Vector3(s*(t-.093)*span,.039,-.061+.072*row+.011*sin(k*7.13+j))
				var tip=q+Vector3(s*.069,.012,.146+.034*sin(17.31*k+j+row))
				var ink=pigment.lerp(side,.13+.13*sin(5.*k+row))
				if kind==HEN:ink=ink.lerp(_c("b9906c"),.31)
				_plume(q,tip,Vector3.UP,.061*span,ink*.713,ink*1.21,.021+.005*row)
	bone=root+3
	var count=11
	for i in count:
		var t=i/float(count-1)
		var base=Vector3(s*.024*t,.016,-.069+t*.28)
		var length=span*(.235+.126*sin(.49+2.1*t)-.155*t*t)
		var spread=lerpf(-.109,.366,t)
		if kind==EAGLE:spread=-.267+t*.774
		var end=Vector3(s*length,-.006+.018*(1.-t),spread)
		var r=span*(.049+.051*t)
		if kind==EAGLE and i<=5:r=span*(.031+.023*t)
		var ink=lower*(.48+.27*sin(t*PI))
		_plume(base,end,Vector3.UP,r,pigment,ink,.021)
		_plume(base+Vector3.UP*.028,base.lerp(end,.63)+Vector3.UP*.026,Vector3.UP,r*.85,pigment,pigment.lerp(ink,.62),.019)

func _leg(s:int):
	var start=LLEG if s<0 else RLEG
	part=4
	var r=.014 if kind==HERON else .021
	bone=start
	_rod(Vector3.ZERO,Vector3.DOWN,r*1.48,r,leg,8)
	bone=start+1
	_spot(Vector3.ZERO,Vector3.ONE*r*1.26,leg*.88,6)
	_rod(Vector3.ZERO,Vector3.DOWN,r*1.08,r*.79,leg,8)
	bone=start+2
	_spot(Vector3.ZERO,Vector3(r*1.07,r*.83,r*1.69),toe,6)
	var forward:float=[.131,.232,.181,.184,.119][kind]
	var ends=[]
	for i in range(-1,2):
		var b=Vector3(i*.1,-.027,-forward*(1.-.2*absf(i)))
		var tip=b+Vector3(0,-.011,-.028)
		_rod(Vector3.ZERO,b,.012,.005,toe)
		_rod(b,tip,.006,.001,_c("3d2e27"))
		ends.append(b)
	_rod(Vector3.ZERO,Vector3(.0,-.024,.073),.012,.004,toe)
	if duck:
		for i in 2:
			var a=ends[i]
			var b=ends[i+1]
			var middle=(a+b)*.44
			for p in [Vector3.ZERO,a,middle,Vector3.ZERO,middle,b]:
				_v(p,Vector3.UP,toe,Vector2(.5,.5))
