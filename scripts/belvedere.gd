extends RefCounted

# All coordinates are local to the snow settlement. This optional building is
# self-contained so loading a different save never leaves a stair collider behind.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const FRONT=-26.27
const STAIR=-27.45
const BACK=-28.63
const NORTH=-32.74
const END=14.28
const FOOT=15.94
const LAND=3.72
const DECK=5.05
const COUNT=30
const MOUNT=Vector3(0,6.455,-31.192)
const CHIME=Vector3(0,1.74,-26.91)
const TEAK="b98b65"
const CEDAR="8c6044"
const DARK="614430"
const PALE="d6b486"
const BRASS="c78d47"
const SNOW="e4eefb"
const TEAL="396065"
const BAND="434140"
const PORTAL="6e3021"
const PATINA="51736c"

var h
var w
var g
var k
var root:Node3D
var collision:StaticBody3D
var built=false
var observing=false
var _time=.0
var _groups={}
var _stock={}
var _rings={}
var _random=RandomNumberGenerator.new()
var _lights=[]
var _lamps=[]
var _lamp_glass
var _glass
var _frost
var _chime:Node3D
var _pendulum:Node3D
var _bell_time=100.
var _hammers=[]
var _clockhand
var _pointer
var _telescope:Node3D
var _turntable:Node3D
var _can_start=false
var _previous=Vector2.ZERO
var _zoom_progress=.0
var _magnify=.0
var _eye=Vector3.ZERO
var _exit_fov=69.

func _init(hearth):
	h=hearth
	w=h.w
	g=h.g
	k=h.k
	root=Node3D.new()
	root.name="NorthBelvedere"
	w.root.add_child(root)
	root.position=h.center
	root.visible=false
	collision=StaticBody3D.new()
	collision.name="NorthDeck"
	collision.collision_layer=0
	collision.collision_mask=0
	root.add_child(collision)
	_random.seed=319705
	_materials()
	_structure()
	_decking()
	for side in [-1.,1.]:
		_stairs(side)
		_pavilion(side)
		_street_sign(side)
	_railing()
	_bell()
	_oration()
	_mount_optics()
	_flush()
	_sounds()
	set_built(false)

func _range(a,b):
	return _random.randf_range(a,b)

func _unit(a):
	return Vector3(cos(a),0,sin(a))

func _basis(dir,ref=Z):
	var up=dir.normalized()
	var side=up.cross(ref if absf(up.dot(ref))<.998 else X).normalized()
	return Basis(side,up,side.cross(up))

func _materials():
	for key in ["block","timber","trim","frost","steel","rust","base"]:
		_stock[key]=k.mats[key]
	for opt in [["gold",.78,.336],["bronze",.64,.433],["paint",.24,.54],["metal",.52,.574]]:
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.metallic=opt[1]
		mat.roughness=opt[2]
		_stock[opt[0]]=mat
	var roof=k.mats.timber.duplicate()
	roof.uv1_scale=Vector3.ONE*.692
	roof.roughness=.82
	_stock.shingles=roof
	var amber=StandardMaterial3D.new()
	amber.vertex_color_use_as_albedo=true
	amber.vertex_color_is_srgb=true
	amber.emission_enabled=true
	amber.emission=Color("ffb85b")
	amber.emission_energy_multiplier=2.14
	amber.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_stock.glow=amber
	_lamp_glass=amber
	_glass=ShaderMaterial.new()
	_glass.shader=preload("res://scripts/belvedere_glass.gdshader")
	_frost=StandardMaterial3D.new()
	_frost.albedo_color=Color("acdaebae")
	_frost.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_frost.metallic=.28
	_frost.roughness=.19
	_frost.rim_enabled=true
	_frost.rim=.75
	_frost.rim_tint=.24
	_stock.ice=_frost

func _emit(mesh,p,basis,tone,tag):
	var key=[mesh,tag]
	if not _groups.has(key):_groups[key]=[]
	_groups[key].append([Transform3D(basis,p),Color(tone)])

func _box(p,size,tone,tag="timber",basis=Basis.IDENTITY):
	_emit(k.meshes.box,p,basis.scaled_local(size),tone,tag)

func _spindle(p,height,radius,tone,tag="bronze",axis=U,mesh="round"):
	_emit(k.meshes[mesh],p,_basis(axis).scaled_local(Vector3(radius*2.,height,radius*2.)),tone,tag)

func _bulb(p,r,tone,tag="glow"):
	_emit(k.meshes.ball,p,Basis.IDENTITY.scaled_local(Vector3.ONE*r*2.),tone,tag)

func _timber(a,b,width,tone,tag="timber",depth=.0):
	var delta=b-a
	if delta.length_squared()<.000001:return
	var ref=X if absf(delta.normalized().z)>.87 else Z
	_box((a+b)*.5,Vector3(width,delta.length()+.012,depth if depth>.0 else width),tone,tag,_basis(delta,ref))

func _pinrod(a,b,r,tone=BRASS,tag="bronze",kind="pipe"):
	var length=a.distance_to(b)
	if length>.0001:_spindle((a+b)*.5,length,r,tone,tag,b-a,kind)

func _hoop(p,r,minor,tone,axis=Z,tag="gold",segments=28):
	var key=[r,minor,segments]
	if not _rings.has(key):
		var torus=TorusMesh.new()
		torus.inner_radius=r-minor
		torus.outer_radius=r+minor
		torus.rings=segments
		torus.ring_segments=7
		_rings[key]=torus
	_emit(_rings[key],p,_basis(axis),tone,tag)

func _flush():
	for pair in _groups:
		var shapes=_groups[pair]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=pair[0]
		mm.instance_count=shapes.size()
		for i in shapes.size():
			mm.set_instance_transform(i,shapes[i][0])
			mm.set_instance_color(i,shapes[i][1])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.material_override=_stock[pair[1]]
		if pair[1] in ["glow","ice"]:inst.cast_shadow=0
		inst.visibility_range_end=318. if pair[1] in ["timber","frost","block","shingles"] else 122.
		inst.visibility_range_end_margin=11.
		root.add_child(inst)
	_groups.clear()

func _collision(p,s,basis=Basis.IDENTITY):
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=s
	shape.transform=Transform3D(basis,p)
	collision.add_child(shape)

func _label(s,p,size,color="ffdfaa",turn=0.):
	var obj=Label3D.new()
	obj.text=s
	obj.font=k.font
	obj.font_size=88
	obj.pixel_size=size/88.
	obj.outline_size=0
	obj.modulate=Color(color)
	obj.double_sided=false
	obj.visibility_range_end=57.
	obj.visibility_range_end_margin=5.
	obj.position=p
	obj.rotation.y=turn
	obj.cast_shadow=0
	root.add_child(obj)
	return obj

func _light(p,energy,r,seed_v=.0):
	var lamp=OmniLight3D.new()
	lamp.position=p
	lamp.light_energy=energy
	lamp.light_color=Color("ffbb76")
	lamp.omni_range=r
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=33.
	lamp.distance_fade_length=18.
	lamp.shadow_enabled=false
	root.add_child(lamp)
	_lights.append([lamp,energy,seed_v+_range(.0,2.)])
	return lamp

func _lantern(p,factor=1.,glow=true):
	var housing=k.model("@wooden_lantern_01",p,_range(-.5,.5),Vector3.ONE*factor,84.,root)
	_lamps.append(housing)
	_bulb(p+U*factor*.24,.083*factor,"ffdd9e")
	if glow:_light(p+U*factor*.23,2.065*factor,5.328*sqrt(factor),absf(p.x)*.165)

func _snow(p,size,basis=Basis.IDENTITY):
	_box(p,size,SNOW,"frost",basis)

func _turn_pin(p,side):
	var edge=X*side
	_spindle(p,.082,.079,BAND,"metal",edge)
	_spindle(p+edge*.036,.074,.056,BRASS,"bronze",edge,"pipe")

func _pier(origin,tall,side,feet=.374):
	var base=origin+U*.23
	var top=origin+U*tall
	_box(base,Vector3(feet*1.76,.65,feet*1.76),"97887b","block")
	_box(base+U*.296,Vector3(feet*1.89,.116,feet*1.9),BAND,"metal")
	_box(base+U*.397,Vector3(feet*1.49,.129,feet*1.51),BRASS,"bronze")
	_box(origin+U*tall*.538,Vector3(feet,tall*.93,feet),DARK)
	for dh in [.798,1.046,tall-.883,tall-.717]:
		_box(origin+U*dh,Vector3(feet+.058,.102,feet+.058),BAND,"metal")
		for q in [-1.,1.]:
			_bulb(origin+U*dh+Vector3(feet*q*.284,0.,feet*.5+.027),.031,BRASS,"gold")
	_box(top-U*.19,Vector3(feet*1.62,.294,feet*1.6),TEAK,"trim")
	_box(top-U*.354,Vector3(feet*1.39,.099,feet*1.34),BRASS,"bronze")
	_box(top-U*.031,Vector3(feet*1.95,.174,feet*1.84),DARK)
	_collision(origin+U*tall*.5,Vector3(feet+.13,tall,feet+.13))
	if side!=0:
		var d=X*side
		_timber(top-U*1.466,top+d*1.292-U*.221,.216,CEDAR)
		_timber(top-U*.923,top+d*.723-U*.227,.137,TEAK,"trim")
		_turn_pin(top-U*.851+X*side*feet*.56,side)

func _structure():
	for s in [-1.,1.]:
		for x in [2.986,6.537,9.806,13.698]:
			for z in [-32.255,-29.102]:
				var p=Vector3(s*x,0,z)
				_pier(p,DECK-.303,-s if x>3.1 else s)
		_pier(Vector3(3.067*s,.0,-26.692),DECK-.31,-s,.412)
		for z in [-32.255,-29.102]:
			_timber(Vector3(s*2.72,4.677,z),Vector3(s*END,4.677,z),.41,DARK)
		for j in 3:
			var a=Vector3(s*[2.986,6.537,9.806][j],.771,-32.13)
			var b=Vector3(s*[6.537,9.806,13.698][j],4.271,-32.13)
			_timber(a,b,.251,TEAK)
			_timber(Vector3(a.x,b.y,a.z-.153),Vector3(b.x,a.y,b.z-.153),.21,CEDAR)
	# Angular compression blocks hold a shallow carved span over the chime.
	_box(Vector3(0.,4.592,-26.728),Vector3(7.58,.468,.435),DARK)
	_box(Vector3(0.,4.471,-26.46),Vector3(7.525,.187,.144),TEAK,"trim")
	_box(Vector3(0.,4.83,-26.434),Vector3(7.573,.153,.164),"37291f")
	_box(Vector3(0.,4.521,-26.368),Vector3(7.521,.025,.041),BRASS,"gold")
	for i in range(31):
		var x=(i-15)*.235
		_box(Vector3(x,4.449,-26.368),Vector3(.081,.081,.053),BRASS,"bronze",Basis(Z,PI*.25))
	for z in [-29.102,-32.255]:
		_box(Vector3(0.,4.692,z),Vector3(6.368,.332,.392),CEDAR)
	for j in range(-13,14):
		var z0=-32.686
		var z1=FRONT if absf(j)<4 else BACK
		_box(Vector3(j*1.022,4.783,(z0+z1)*.5),Vector3(.191,.282,z1-z0),DARK)
	# Underfloor crossbars and an engraved entrance sign.
	for s in [-1.,1.]:
		var p=Vector3(s*3.034,3.116,-26.468)
		var last=p
		for j in range(1,11):
			var u=j*PI/20.
			var q=p+Vector3(s*1.38*(cos(u)-1.),1.13*sin(u),0.)
			_timber(last,q,.111,TEAK,"trim",.132)
			_timber(last+Z*.077,q+Z*.077,.022,BRASS,"gold")
			last=q
		_lantern(Vector3(s*2.597,1.157,-26.507),1.223)
		_box(Vector3(s*2.596,1.074,-26.578),Vector3(.742,.161,.44),TEAK)
		_timber(Vector3(s*2.96,.634,-26.623),Vector3(s*2.316,1.02,-26.623),.126,DARK)
	var sign_at=Vector3(0.,3.546,-26.402)
	_box(sign_at,Vector3(3.61,.893,.184),PORTAL,"trim")
	_box(sign_at+Z*.106,Vector3(3.423,.727,.06),"223334","paint")
	for side in [-1.,1.]:
		_box(sign_at+Vector3(0.,.406*side,.114),Vector3(3.65,.058,.044),BRASS,"gold")
		_box(sign_at+Vector3(1.748*side,.0,.119),Vector3(.066,.883,.05),BRASS,"gold")
		_timber(sign_at+X*side*1.202+U*.375,sign_at+X*side*1.202+U*.944,.058,BAND,"metal")
		_pinrod(sign_at+X*side*1.202+U*.423,sign_at+X*side*1.202+U*.951,.041,BRASS)
		_rosette(sign_at+X*side*1.497+Z*.151,.127)
	_label("北 墙 观 星 廊",sign_at+Z*.153,.31,"ffdda2")
	_label("N O R T H    •    6 8 °",sign_at+Vector3(0.,-.252,.152),.088,"d3b68c")
	_light(sign_at+Vector3(0.,.276,.419),.961,3.64)
	_rope(Vector3(-3.16,4.283,-26.172),Vector3(3.16,4.283,-26.172),.292,17)

func _rosette(p,r):
	_hoop(p,r,.011,BRASS,Z,"gold",22)
	for j in 8:
		var a=j*PI*.25
		var d=Vector3(cos(a),sin(a),0.)
		var tangent=Vector3(-sin(a),cos(a),0.)
		var tip=p+d*r*1.11
		_pinrod(p+d*r*.21+tangent*r*.124,tip,.011,BRASS,"gold")
		_pinrod(p+d*r*.21-tangent*r*.124,tip,.011,BRASS,"gold")
	_bulb(p,.047,"ffc986","gold")

func _rope(a,b,sag,count):
	var last=a
	for j in range(1,count+1):
		var t=j/float(count)
		var q=a.lerp(b,t)-U*(4.*t*(1.-t)*sag)
		_pinrod(last,q,.014,"271d1a","metal")
		if j<count:
			var bulb_height=.077+.03*sin(j*6.47)
			_spindle(q-U*bulb_height*.47,bulb_height,.034,BAND,"metal",U,"pipe")
			_bulb(q-U*(bulb_height+.043),.048,"ffde9c" if j%3 else "ffa459")
		last=q

func _decking():
	_collision(Vector3(0,DECK-.141,(BACK+NORTH)*.5),Vector3(2.*END,.282,BACK-NORTH))
	_collision(Vector3(0,DECK-.141,(FRONT+BACK)*.5-.012),Vector3(2.*LAND+.034,.282,FRONT-BACK+.024))
	for i in range(82):
		var x=-END+END*2.*(i+.5)/82.
		var z0=BACK if absf(x)>LAND else FRONT
		var color=[TEAK,"b28b6d","a48067","b68e6f","c29368"][i%5]
		_box(Vector3(x,DECK-.077,(z0+NORTH)*.5),Vector3(2.*END/82.-.007,.154,z0-NORTH),color)
		for z in [z0-.158,NORTH+.148]:
			for dx in [-.078,.078]:
				_spindle(Vector3(x+dx,DECK+.003,z),.008,.012,BAND,"metal",U,"pipe")
	for x in [-END,END]:
		_box(Vector3(x,DECK-.165,(BACK+NORTH)*.5),Vector3(.168,.321,BACK-NORTH),CEDAR)
	for z in [BACK,NORTH]:
		_box(Vector3(0.,DECK-.171,z),Vector3(2.*END,.321,.109),DARK)
	_box(Vector3(0.,DECK-.118,FRONT),Vector3(LAND*2.,.212,.096),TEAK,"trim")
	# A compass rose inset flush with the decking keeps the middle open to the sky.
	var p=Vector3(0,DECK+.009,-28.324)
	for r in [.556,.598,1.34,1.385]:
		_hoop(p,r,.014,BRASS,U,"bronze",72)
	for j in 24:
		var d=_unit(j*PI/12.)
		var e=d.cross(U)
		var extent=1.28 if j%6==0 else (.94 if j%3==0 else .726)
		_pinrod(p+d*.57+e*.072,p+d*extent,.011,BRASS,"gold")
		_pinrod(p+d*.57-e*.072,p+d*extent,.011,BRASS,"gold")
	for j in range(5,84,7):
		var x=-END+END*2.*j/84.
		_box(Vector3(x,DECK+.017,NORTH+.286),Vector3(_range(1.07,2.15),.052,_range(.171,.46)),SNOW,"frost")


func _stairs(s):
	# Thirty visible treads use a continuous collision plane. The top face meets the
	# landing exactly; the foot continues a few centimetres beneath the snowy ground.
	var a=Vector3(s*FOOT,0.,STAIR)
	var b=Vector3(s*LAND,DECK,STAIR)
	var up=(b-a).normalized()
	var along=Vector3(-s,0,0)
	var angle=-s*atan2(DECK,FOOT-LAND)
	var orient=Basis(Z,angle)
	var n=orient.y
	var span=a.distance_to(b)
	var rise=DECK/COUNT
	var tread=(FOOT-LAND)/COUNT
	var centre=(a+b)*.5-n*.128-up*.071
	_collision(centre,Vector3(span+.142,.256,2.353),orient)
	_box((a+b)*.5-n*.215,Vector3(span,.242,2.283),DARK,"timber",orient)
	for j in COUNT:
		var pos=a+along*tread*(j+.5)+U*rise*(j+.572)
		_box(pos-U*.082,Vector3(tread+.019,.162,2.374),TEAK if j%3 else "bd9268")
		_box(pos-along*(tread*.5-.008)-U*.036,Vector3(.048,.061,2.371),PALE,"trim")
		_box(pos+along*(tread*.5-.05)+U*.009,Vector3(.042,.015,2.288),DARK,"trim")
		for dz in [-.94,.94]:
			_spindle(pos+Z*dz+U*.006,.01,.015,BAND,"metal",U,"pipe")
			if j%3!=1:
				_snow(pos+Z*dz+U*.017,Vector3(tread*.87,.037,_range(.167,.421)))
	for side in [-1.,1.]:
		var dz=Z*(1.091*side)
		var first=a+dz
		var last=b+dz
		_box((first+last)*.5-n*.052,Vector3(span+.084,.352,.198),CEDAR,"trim",orient)
		_box((first+last)*.5+U*1.111,Vector3(span,.141,.162),DARK,"trim",orient)
		_box((first+last)*.5+U*.289,Vector3(span,.138,.126),TEAK,"timber",orient)
		_box((first+last)*.5+U*1.195,Vector3(span,.054,.181),SNOW,"frost",orient)
		_collision((first+last)*.5+U*.568,Vector3(span+.075,1.155,.164),orient)
		for j in 7:
			var p=first.lerp(last,j/6.)
			_post(p,1.26,.186)
			if j%2==0 and side>0:
				_lantern(p+U*1.297,.84)
			else:
				_snow(p+U*1.339,Vector3(.229,.079,.223))
			if j==6:break
			var next=first.lerp(last,(j+1.)/6.)
			for q in 2:
				var left=p.lerp(next,q*.5)
				var right=p.lerp(next,(q+1)*.5)
				_filigree(left,right,side)
			_pinrod(p+U*.917,next+U*.917,.018,BRASS)
		# Downhill stringer covered by a diagonal cedar rail and snow-cut diamonds.
		if side<0:continue
		var origin=a+Z*1.059
		for j in 12:
			var d=(j+.5)/12.
			var h0=DECK*d-.282
			if h0<.081:continue
			var p=origin+along*(FOOT-LAND)*d
			var width=(FOOT-LAND)/12.
			_box(p+U*h0*.5,Vector3(width-.021,h0,.118),DARK if j%2 else CEDAR)
			if h0>.76:
				_box(p+U*.249,Vector3(width,.375,.318),"8b7760","block")
			if h0>1.42:
				_timber(p+U*.427-along*width*.425+Z*.114,p+U*(h0-.16)+along*width*.424+Z*.114,.094,TEAK,"trim")
				_timber(p+U*.427+along*width*.425+Z*.101,p+U*(h0-.16)-along*width*.424+Z*.101,.094,TEAK,"trim")
			if h0>2.1:
				_rosette(p+U*(h0*.5+.14)+Z*.176,.152)
			_collision(p+U*(h0*.5-.036)-Z*.916,Vector3(width+.011,maxf(.024,h0-.131),2.06))
	for j in range(2,7):
		var p=a.lerp(b,j/6.)
		var ground=Vector3(p.x,.0,FRONT-.04)
		_box(ground+U*(p.y*.5-.034),Vector3(.217,p.y+.12,.231),DARK)
		_box(ground+U*.247,Vector3(.293,.54,.274),"828282","block")
		for dh in [.502,p.y-.286]:
			_box(ground+U*dh,Vector3(.253,.096,.281),BAND,"metal")
			_bulb(ground+U*dh+Z*.144,.031,BRASS,"gold")
		if j in [3,5]:
			_sconce(ground+U*(p.y-.68)+Z*.272)
	# Side guards keep an upper-level pedestrian from falling into the stairwell.
	_rail(Vector3(s*(LAND+.174),DECK,BACK-.167),Vector3(s*13.99,DECK,BACK-.167),5,true)
	for j in 3:
		var p=Vector3((6.34+j*2.753)*s,DECK-.194,BACK)
		_box(p,Vector3(2.756,.333,.188),TEAK,"trim")
		_box(p+U*.17,Vector3(2.756,.052,.202),SNOW,"frost")

func _sconce(p):
	# Cage lamps on the lower braces illuminate the path at the foot of the stair.
	_box(p-Z*.149,Vector3(.165,.523,.088),BAND,"metal")
	_pinrod(p-Z*.145+U*.159,p+U*.159,.033,BRASS)
	for s in [-1.,1.]:
		_spindle(p+U*.154*s,.035,.114,BAND,"metal",U,"pipe")
		_spindle(p+U*.174*s,.016,.093,BRASS,"gold",U,"pipe")
	_spindle(p,.289,.078,"ffcc86","glow",U,"pipe")
	for j in range(6):
		_spindle(p+_unit(j*PI/3)*.094,.292,.009,BRASS,"bronze",U,"pipe")
	_spindle(p+U*.218,.096,.142,TEAL,"paint",U,"cone")
	_bulb(p+U*.277,.024,BRASS,"gold")
	_light(p+Z*.224,1.284,4.363)

func _post(p,height,diam):
	_box(p+U*height*.5,Vector3(diam,height,diam),CEDAR)
	for y in [.22,height-.177]:
		_box(p+U*y,Vector3(diam+.038,.081,diam+.038),BAND,"metal")
		_bulb(p+U*y+Z*(diam*.5+.019),.025,BRASS,"gold")
	_box(p+U*(height-.054),Vector3(diam+.065,.112,diam+.067),DARK)
	_box(p+U*(height+.019),Vector3(diam+.042,.037,diam+.044),BRASS,"bronze")

func _filigree(a,b,side):
	var c=a.lerp(b,.5)
	var m=c+U*.617
	var l=a+U*.624
	var r=b+U*.624
	for y in [.314,.928]:
		_timber(l,c+U*y,.064,TEAK,"trim",.058)
		_timber(r,c+U*y,.064,TEAK,"trim",.058)
	_timber(c+U*.318,c+U*.932,.037,BRASS,"bronze")
	var normal=(b-a).cross(U).normalized()*side
	var outward=normal if normal.z>=0 else -normal
	_hoop(m+outward*.014,.133,.018,PATINA if side<0 else BRASS,outward,"bronze",18)
	_bulb(m+outward*.036,.044,BRASS,"gold")

func _rail(a,b,count,adorn=false):
	var horizontal=b-a
	var length=horizontal.length()
	var basis=_basis(horizontal,U)
	_collision((a+b)*.5+U*.561,Vector3(.152,length+.068,1.14),basis)
	_timber(a+U*.188,b+U*.188,.162,DARK)
	_timber(a+U*.314,b+U*.314,.096,TEAK)
	_timber(a+U*.927,b+U*.927,.089,TEAK)
	_timber(a+U*1.054,b+U*1.054,.149,DARK)
	_pinrod(a+U*.983,b+U*.983,.016,BRASS)
	for j in count+1:
		var p=a.lerp(b,j/float(count))
		_post(p,1.141,.145)
		_snow(p+U*1.216,Vector3(.194,.082,.198))
		if j==count:continue
		var q=a.lerp(b,(j+1.)/count)
		var mid=p.lerp(q,.5)
		_timber(mid+U*.309,mid+U*.939,.079,CEDAR)
		_filigree(p,mid,1)
		_filigree(mid,q,-1)
		var width=p.distance_to(q)
		var span=Vector3(width-.143,.068,.172) if absf(horizontal.x)>absf(horizontal.z) else Vector3(.172,.068,width-.143)
		_snow(mid+U*1.155,span)
		if adorn and j%2==0:
			_pendant(mid-U*.342,.243)

func _railing():
	var y=DECK
	var left=Vector3(-14.01,y,NORTH+.188)
	var right=Vector3(14.01,y,NORTH+.188)
	_rail(left,right,14)
	_rail(Vector3(-LAND+ .084,y,FRONT-.085),Vector3(LAND-.084,y,FRONT-.085),4)
	for s in [-1.,1.]:
		var x=s*14.028
		_rail(Vector3(x,y,NORTH+.235),Vector3(x,y,BACK-.151),2)
		_rope(Vector3(3.812*s,DECK+.161,BACK+.06),Vector3(12.94*s,DECK+.161,BACK+.06),.403,25)
		_lantern(Vector3(2.90*s,DECK+1.18,NORTH+.19),1.16)
		_box(Vector3(2.90*s,DECK+1.14,NORTH+.19),Vector3(.47,.085,.371),DARK)
		_lantern(Vector3(s*1.817,DECK+1.22,FRONT-.094),.949)
	# Brass bearing notches on the north handrail, at the eye below the glass.
	for j in range(-16,17):
		var p=Vector3(.107*j,DECK+1.135,NORTH+.335)
		_box(p,Vector3(.021,.071,.073 if j%4==0 else .041),BRASS,"gold")
	_label("北",Vector3(0.,DECK+.645,NORTH+.317),.231,"ffe9b7")
	_box(Vector3(.0,DECK+.63,NORTH+.262),Vector3(.347,.358,.087),TEAL,"paint")

func _street_sign(s):
	var p=Vector3(s*16.852,.0,-28.552)
	_box(p+U*1.057,Vector3(.18,2.22,.191),DARK)
	_collision(p+U*1.057,Vector3(.188,2.22,.225))
	_box(p+U*.203,Vector3(.322,.486,.32),"89847a","block")
	_box(p+U*2.215,Vector3(.432,.113,.352),TEAK,"trim")
	_box(p+U*1.561,Vector3(1.699,.615,.181),TEAK,"timber")
	_box(p+U*1.561+Z*.108,Vector3(1.603,.523,.076),TEAL,"paint")
	_snow(p+U*1.909,Vector3(1.706,.085,.208))
	for side in [-1.,1.]:
		_spindle(p+U*1.566+X*.746*side+Z*.149,.029,.024,BRASS,"gold",Z,"pipe")
	_label("观 星 廊",p+U*1.59+X*.14*s+Z*.153,.204,"ffe3ae")
	var arrow=p+U*1.563-X*s*.496+Z*.164
	_pinrod(arrow-X*.147,arrow+X*.147,.019,"ffd882","glow")
	for y in [-1.,1.]:_pinrod(arrow-X*.138*s,arrow+U*y*.106,.021,"ffd295","glow")
	_lantern(p+U*2.272,1.337)
	# A marker inlaid at the bottom of the flight, away from the walking line.
	var t=Vector3(s*16.948,.04,-26.52)
	for j in 4:
		var q=t+Vector3(s*_range(-.43,.41),-.12,_range(-.196,.09))
		_emit(k.meshes.ball,q,Basis.IDENTITY.scaled_local(Vector3(.684,.27,.531)),SNOW,"frost")

func _pendant(p,q):
	_spindle(p-U*q*.5,q,.042,"becbd7","ice",Vector3.DOWN,"cone")

func _pavilion(s):
	var x=10.733*s
	var core=Vector3(x,DECK,-30.684)
	for dx in [-1.,1.]:
		for dz in [-1.,1.]:
			var p=core+Vector3(dx*2.884,0,dz*1.67)
			_box(p+U*1.424,Vector3(.253,2.848,.247),DARK)
			_collision(p+U*1.424,Vector3(.271,2.844,.262))
			_box(p+U*.22,Vector3(.36,.44,.362),TEAK,"trim")
			for dh in [.527,.66,1.932,2.417,2.536]:
				_box(p+U*dh,Vector3(.31,.061,.312),BRASS,"bronze")
			for j in range(5):
				_box(p+U*(.769+.201*j)+Z*.125,Vector3(.113,.113,.046),TEAK,"trim",Basis(Z,.25*PI))
			_timber(p+U*1.913,p+U*2.784-X*dx*.948,.142,CEDAR)
			_timber(p+U*2.001,p+U*2.784-Z*dz*.793,.113,CEDAR)
			_box(p+U*2.749,Vector3(.488,.161,.452),TEAK,"trim")
			if dz>0:
				_rosette(p+U*2.165+Z*.145,.119)
	# Exposed pitched rafters, lapped wood shingles, an irregular snow load, and fascia trim.
	var pitch=.478
	for dir in [-1.,1.]:
		var ridge=core+U*4.653
		var edge=core+Vector3(dir*3.58,2.791,0.)
		var width=ridge.distance_to(edge)
		var basis=Basis(Z,-pitch*dir)
		var up=basis.y
		var mid=ridge.lerp(edge,.5)
		_box(mid,Vector3(width+.033,.173,4.301),"70493b","shingles",basis)
		_snow(mid+up*.169,Vector3(width+.034,.187,4.33),basis)
		for j in range(10):
			var p=ridge.lerp(edge,(j+.5)/10.)
			_box(p+up*.043,Vector3(width*.094,.133,4.31),TEAK if j%3 else CEDAR,"shingles",basis)
			var cap=p+up*_range(.231,.282)
			_box(cap,Vector3(width*.13,_range(.082,.142),4.238),SNOW,"frost",basis)
		for z in [-2.066,-1.41,-.701,0.,.701,1.411,2.066]:
			_timber(ridge+Z*z-U*.146,edge+Z*z-U*.146,.234,DARK)
		for z in [-2.157,2.157]:
			var delta=Z*z
			_timber(ridge+delta,edge+delta,.223,TEAK,"trim",.1)
			_timber(ridge+delta+up*.146,edge+delta+up*.146,.063,BRASS,"gold")
			_timber(ridge+delta-up*.067,edge+delta-up*.067,.036,BRASS,"bronze")
			for j in range(14):
				var p=ridge.lerp(edge,(j+.34)/14.)+delta
				_spindle(p+Z*signf(z)*.05,.029,.047,BAND,"metal",Z,"pipe")
				if z>0 and j%3:
					_pendant(p-U*.12+Z*.058,_range(.139,.403))
		for j in range(21):
			var q=edge+Z*_range(-2.02,2.03)+X*dir*.051
			_pendant(q-U*.05,_range(.19,.756))
		_timber(edge-Z*2.113,edge+Z*2.113,.279,DARK)
		_box(core+Vector3(dir*2.884,2.946,.0),Vector3(.27,.239,4.246),TEAK,"trim")
	# Carved sunburst brackets and a bronze star occupy the open gables.
	for side in [-1.,1.]:
		var p=core+Vector3(0.,2.809,side*1.764)
		_timber(p-X*3.18,p+X*3.18,.211,CEDAR)
		_timber(p+U*.114-X*3.194,p+U*.114+X*3.194,.089,TEAK,"trim")
		for j in range(-5,6):
			var top=p+Vector3(j*.468,1.568-absf(j)*.242,0.)
			_timber(p+Vector3(j*.266,.147,.0),top,.095 if j else .163,TEAK,"trim")
		var center=p+Z*side*.246+U*.529
		_rosette(center,.412)
		_hoop(center,.481,.045,CEDAR,Z,"trim",36)
		_bulb(center+Z*.087,.091,"ffda89")
		_pinrod(p+U*1.614,p-U*.011,.031,BRASS)
		if side>0:
			_pinrod(p-U*.1,p-U*.223,.018,BRASS)
			_rope(p-X*2.867-U*.046,p+X*2.867-U*.046,.351,13)
	# Two covered seats, deliberately clear of the main gallery route.
	var seat=core+Vector3(0.,.0,-1.215)
	for dx in [-1.,1.]:
		_box(seat+X*dx*1.424+U*.278,Vector3(.166,.548,.624),DARK)
		_box(seat+X*dx*1.424+U*.65-Z*.258,Vector3(.152,1.287,.126),DARK)
	for j in range(4):
		_box(seat+U*.488+Z*(j*.161-.163),Vector3(3.724,.114,.153),TEAK,"trim")
		_box(seat+Vector3(0.,.629+.146*j,-.284),Vector3(3.37,.125,.081),CEDAR)
	_collision(seat+U*.39,Vector3(3.71,.78,.686))
	_light(core+Vector3(0.,2.336,.659),3.83,6.58)
	_pinrod(core+U*3.984,core+U*2.758,.066,BRASS)
	_lantern(core+U*2.231,1.175,false)
	_box(core+U*2.179,Vector3(.547,.088,.442),BAND,"metal")
	# Tapered copper ridge ornaments.
	for d in [-1.,1.]:
		var p=core+Vector3(0.,4.897,d*1.868)
		_spindle(p+U*.306,.669,.043,BRASS)
		_spindle(p+U*.044,.156,.144,PATINA)
		_bulb(p+U*.697,.096,BRASS,"gold")
		_spindle(p+U*.824,.184,.047,BRASS,"gold",U,"cone")

# --- A bronze bell with a curved skirt and a separate clapper. ---
func _round_part(parent,p,r,length_m,color,axis=U,material=null):
	var mat=material if material!=null else k.uniform(color,.69,.337)
	var node=k.part(parent,p,Vector3.ONE,mat,"round")
	node.basis=_basis(axis).scaled_local(Vector3(2.*r,length_m,2.*r))
	node.visibility_range_end=116.
	return node

func _sphere(parent,p,size,color):
	var node=k.part(parent,p,size,k.uniform(color,.56,.361),"ball")
	node.visibility_range_end=113.
	return node

func _round_band(parent,p,r,wire,color,normal=U):
	var mesh=TorusMesh.new()
	mesh.inner_radius=r-wire
	mesh.outer_radius=r+wire
	mesh.rings=42
	mesh.ring_segments=7
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.material_override=k.uniform(color,.692,.351)
	obj.visibility_range_end=99.
	parent.add_child(obj)
	obj.transform=Transform3D(_basis(normal),p)
	return obj

func _bell():
	var origin=Vector3(.0,3.06,-27.063)
	_box(origin+U*.171,Vector3(1.878,.214,.423),DARK)
	for side in [-1.,1.]:
		_box(origin+X*side*.766+U*.822,Vector3(.149,1.442,.158),TEAK,"trim")
		_box(origin+X*side*.766+U*.382,Vector3(.194,.078,.226),BAND,"metal")
		_pinrod(origin+X*side*.763+U*.34,origin+X*side*.308+U*.123,.029,BRASS)
	_pinrod(origin-X*.469,origin+X*.469,.046,BAND)
	_chime=Node3D.new()
	root.add_child(_chime)
	_chime.position=origin
	_round_part(_chime,-U*.147,.074,.292,BRASS)
	_round_part(_chime,-U*.193,.206,.118,PATINA)
	var profile=[
		Vector2(.01,-.192),Vector2(.158,-.219),Vector2(.248,-.286),Vector2(.279,-.353),
		Vector2(.283,-.434),Vector2(.272,-.476),Vector2(.296,-.695),Vector2(.326,-.817),
		Vector2(.377,-.919),Vector2(.452,-.964),Vector2(.449,-1.016),
		Vector2(.395,-1.027),Vector2(.316,-.932),Vector2(.279,-.763),
		Vector2(.233,-.554),Vector2(.219,-.383),Vector2(.17,-.303),Vector2(.011,-.275)]
	var foundry=ImmediateMesh.new()
	var copper=k.uniform("a97643",.703,.336).duplicate()
	copper.cull_mode=BaseMaterial3D.CULL_DISABLED
	for j in profile.size()-1:
		var a=profile[j]
		var b=profile[j+1]
		var t=(b-a).normalized()
		foundry.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,copper)
		for q in 45:
			var d=_unit(q*TAU/44.)
			for station in [a,b]:
				foundry.surface_set_normal(-d*t.y+U*t.x)
				foundry.surface_add_vertex(d*station.x+U*station.y)
		foundry.surface_end()
	var skirt=MeshInstance3D.new()
	skirt.mesh=foundry
	skirt.visibility_range_end=81.
	_chime.add_child(skirt)
	for row in [[.286,.383],[.291,.423],[.302,.696],[.31,.745],[.4,.952],[.446,1.007]]:
		_round_band(_chime,-U*row[1],row[0],.014,"dcad69")
	for j in 14:
		var d=_unit(j*TAU/14.)
		_round_part(_chime,d*.282-U*.569,.036,.029,PATINA,d)
		_sphere(_chime,d*.295-U*.569,Vector3.ONE*.042,"ebbe71")
	_pendulum=Node3D.new()
	_chime.add_child(_pendulum)
	_pendulum.position=-U*.357
	_round_part(_pendulum,-U*.395,.019,.79,BAND)
	_sphere(_pendulum,-U*.813,Vector3(.143,.204,.143),BAND)
	_round_part(_pendulum,-U*1.183,.023,.695,"b58a52")
	for j in 6:_round_band(_pendulum,-U*(1.291+.024*j),.027,.007,PORTAL)
	_round_band(_pendulum,-U*1.634,.123,.019,"9c5c39",Z)
	_collision(Vector3(0.,2.316,-27.072),Vector3(.736,1.256,.621))
	# Inscribed plinth, low enough to keep the sign visible from the road.
	_box(Vector3(0.,.233,-27.064),Vector3(1.777,.473,.71),"968171","block")
	_box(Vector3(0.,.476,-27.064),Vector3(1.923,.107,.814),DARK)
	_box(Vector3(0.,.276,-26.697),Vector3(1.57,.298,.041),TEAL,"paint")
	_label("听 风 星 铃",Vector3(0.,.269,-26.669),.166,"f4cea4")
	_collision(Vector3(0.,.765,-27.064),Vector3(1.768,1.53,.691))

func _oration():
	# Weather vane over the eastern gable, hand-cut meridian and equatorial hoops.
	var crown=Vector3(10.733,DECK+4.773,-30.684)
	_spindle(crown+U*.479,1.095,.045,BRASS)
	_spindle(crown+U*.202,.163,.16,TEAL)
	_bulb(crown+U*.547,.122,BRASS,"gold")
	_pointer=Node3D.new()
	_pointer.position=crown+U*.839
	root.add_child(_pointer)
	_round_part(_pointer,O,.026,1.937,BRASS,X)
	_round_band(_pointer,X*.694,.152,.025,PATINA,Z)
	_round_band(_pointer,X*.694,.093,.015,"efcd88",Z)
	for q in [-1.,1.]:
		_round_part(_pointer,Vector3(-.767,q*.091,0),.023,.43,BRASS,Vector3(.4,q*.182,0.))
		for j in 4:_round_part(_pointer,Vector3(.701+j*.066,q*.097,0),.019,.234,BRASS,Vector3(.07,q*.17,0.))
	_sphere(_pointer,O,Vector3.ONE*.167,BRASS)
	for side in [-1.,1.]:
		# A brass chart in a lacquered case attached to the end rails.
		var p=Vector3(13.418*side,DECK+1.094,-30.572)
		_box(p,Vector3(.486,.1,1.353),DARK)
		_box(p+U*.062,Vector3(.443,.035,1.268),TEAL,"paint")
		_spindle(p-U*.503,1.132,.081,BRASS)
		for j in 3:
			var q=p+U*.088+Z*(j-1)*.388
			_hoop(q,.168,.011,BRASS,U)
			_hoop(q,.068,.009,TEAK,U,"trim")
			for v in 8:
				var t=_unit(v*PI*.25)
				_pinrod(q+t*.088,q+t*.149,.008,BRASS,"gold")
			_bulb(q,.026,"ffdca1")
		_collision(p-U*.504,Vector3(.49,1.128,1.36))
	# Dial below the western peak.
	var at=Vector3(-10.733,DECK+3.296,-28.538)
	_spindle(at,.086,.473,"242925","metal",Z)
	_hoop(at+Z*.052,.459,.027,BRASS,Z,"gold",48)
	for q in 24:
		var radius=Vector3(sin(q*PI/12.),cos(q*PI/12.),0.)
		_pinrod(at+Z*.055+radius*.421,at+Z*.055+radius*(.308 if q%3==0 else .386),.009,"e8c88b","gold")
	_clockhand=Node3D.new()
	_clockhand.position=at+Z*.079
	root.add_child(_clockhand)
	_round_part(_clockhand,U*.129,.024,.377,"e1a756")
	_sphere(_clockhand,O,Vector3.ONE*.088,BRASS)

func _mount_optics():
	var base=Vector3(MOUNT.x,DECK,MOUNT.z)
	# Three bolted feet, a leveling screw, an azimuth scale and a brass weather seal.
	for layer in [[.044,.608,.093,DARK,"trim"],[.127,.536,.078,BAND,"metal"],
			[.203,.436,.093,TEAL,"paint"],[.264,.38,.069,BRASS,"bronze"],
			[.573,.176,.61,TEAL,"paint"],[.875,.212,.096,BRASS,"gold"],
			[.958,.319,.08,BAND,"metal"],[1.029,.341,.074,BRASS,"bronze"]]:
		_spindle(base+U*layer[0],layer[2],layer[1],layer[3],layer[4])
	for j in 12:
		var radial=_unit(TAU*j/12.)
		_spindle(base+U*.172+radial*.489,.054,.026,BRASS,"gold",U,"pipe")
		if j%4==0:
			_pinrod(base+U*.228+radial*.397,base+U*.846+radial*.158,.046,BRASS)
			_bulb(base+U*.236+radial*.401,.066,BAND,"metal")
	for j in 48:
		var d=_unit(j*PI/24.)
		_pinrod(base+U*1.067+d*.329,base+U*1.067+d*(.209 if j%4==0 else .271),.008,TEAL,"metal")
	_collision(base+U*.71,Vector3(.862,1.419,.862))
	_turntable=Node3D.new()
	_turntable.position=MOUNT
	root.add_child(_turntable)
	_round_part(_turntable,-U*.325,.196,.102,BRASS)
	for s in [-1.,1.]:
		var edge=X*s
		_round_part(_turntable,edge*.188-U*.172,.044,.391,PATINA)
		_round_part(_turntable,edge*.186,.132,.11,BRASS,X)
		_round_part(_turntable,edge*.246,.096,.072,BAND,X)
		_round_part(_turntable,edge*.299,.054,.038,BRASS,X)
		_round_band(_turntable,edge*.276,.141,.012,"d5a964",X)
		for j in 11:
			var a=j*TAU/11.
			var p=edge*.281+Vector3(0.,cos(a),sin(a))*.118
			_sphere(_turntable,p,Vector3.ONE*.016,"fee0ae")
	_telescope=Node3D.new()
	_turntable.add_child(_telescope)
	for layer in [[-.611,.663,.13,"b68449"],[-.117,.452,.112,"88613e"],[.218,.364,.087,"ad834c"],
			[.472,.164,.066,"93764b"],[.571,.082,.056,BAND],[.629,.068,.057,"66422d"],
			[.688,.044,.068,"1a2023"],[-.887,.184,.149,"31494a"],[-.99,.047,.162,BRASS],[-.565,.102,.14,TEAL]]:
		_round_part(_telescope,Z*layer[0],layer[2],layer[1],layer[3],Z)
	for pair in [[-.979,.168],[-.871,.154],[-.831,.152],[-.792,.151],[-.469,.135],[-.39,.134],
			[-.315,.132],[-.235,.124],[-.041,.121],[.053,.119],[.123,.094],[.344,.092],[.456,.071],[.561,.064]]:
		_round_band(_telescope,Z*pair[0],pair[1],.009,"e3bb7c",Z)
	# Iridescent objective and eyepiece. The finder has its own mounting rings.
	var lens=k.part(_telescope,-Z*1.016,Vector3(.299,.299,.041),_glass,"ball")
	lens.cast_shadow=0
	k.part(_telescope,Z*.712,Vector3(.097,.097,.014),_glass,"ball").cast_shadow=0
	_round_part(_telescope,U*.202-Z*.076,.031,.671,PATINA,Z)
	for z in [-.326,.132]:
		_round_part(_telescope,U*.202+Z*z,.043,.037,BRASS,Z)
		_round_part(_telescope,U*.148+Z*z,.018,.101,BRASS,U)
	_round_part(_telescope,U*.202-Z*.422,.046,.06,BRASS,Z)
	for s in [-1.,1.]:
		_round_part(_telescope,Vector3(s*.104,.0,.314),.042,.08,BRASS,X)
		_round_part(_telescope,Vector3(s*.152,.0,.314),.067,.041,PATINA,X)
		for q in 14:
			var t=q*PI/7.
			_round_part(_telescope,Vector3(s*.155,.062*cos(t),.314+.062*sin(t)),.008,.046,BRASS,X)
	_telescope.rotation.x=.306
	_turntable.rotation.y=-.161
	_light(base+Vector3(.57,.536,.733),.712,2.478)

func _sounds():
	for index in 4:
		var source=AudioStreamPlayer3D.new()
		source.stream=load("res://assets/aviation/bell.wav")
		source.position=CHIME+Vector3((index-1.5)*.67,1.+index*.462,-.47)
		source.unit_size=7.
		source.max_distance=42.
		source.volume_db=-14.-index*2.5
		source.pitch_scale=[.72,1.09,1.44,2.16][index]
		root.add_child(source)
		_hammers.append(source)

func build_safe():
	var p=g.player.position-h.center
	if p.y>10.91 or p.y< -2.1:return true
	# Include a capsule's clearance around railings and construction timbers.
	return absf(p.x)>18.31 or p.z< -33.31 or p.z> -25.44

func set_built(on):
	built=bool(on)
	if not built:stop()
	root.visible=built
	collision.collision_layer=1 if built else 0
	collision.collision_mask=0
	for shape in collision.get_children():shape.disabled=not built
	for item in _lights:item[0].visible=built

func _at_scope():
	if not built or not w.enabled or w.riding():return false
	var p=g.player.position-h.center
	return absf(p.y-DECK)<.69 and Vector2(p.x-MOUNT.x,p.z-MOUNT.z).length()<2.44

func _at_bell():
	if not built or not w.enabled or w.riding():return false
	var p=g.player.position-h.center
	return absf(p.y)<.82 and Vector2(p.x-CHIME.x,p.z-CHIME.z).length()<2.47

func focus():
	if not built:return ""
	if observing:return "放下观星镜"
	if _at_scope():return "转动天文镜    /    观测北天"
	if _at_bell():return "敲响听风星铃"
	return ""

func _begin_view():
	_previous=Vector2(g.yaw,g.pitch)
	_exit_fov=g.cam.fov
	_eye=g.player.position
	_zoom_progress=.0
	_magnify=.0
	observing=true
	_can_start=true
	g.arms.visible=false
	g.yaw=0.
	g.pitch=.29
	g.burst=0
	g.ads=false
	g.sound("click",-7,.795)
	g.notice("移动鼠标    ·    按住右键放大    ·    E 或 N 退出",3.25)
	_sight(.0)
	if not RenderingServer.frame_pre_draw.is_connected(_before_render):
		RenderingServer.frame_pre_draw.connect(_before_render)

func _before_render():
	# Mouse events also update the handheld camera on frames between physics ticks.
	# Re-center on the glass each render so that the near handrail never flickers.
	if observing and w.enabled and is_instance_valid(g.cam) and g.page=="":
		_sight(.0)

func _sight(dt):
	_zoom_progress=minf(1.,_zoom_progress+dt*3.43)
	g.yaw=wrapf(g.yaw,-PI,PI)
	g.pitch=clampf(g.pitch,-.064,1.481)
	_turntable.rotation.y=g.yaw
	_telescope.rotation.x=g.pitch
	g.arms.visible=false
	var aim=Basis(U,g.yaw)*Basis(X,g.pitch)
	var lens=h.center+MOUNT+aim*Vector3(0.,.0,-1.113)
	g.cam.global_transform=Transform3D(aim,lens)
	_magnify=move_toward(_magnify,1. if g.ads else .0,dt*4.13)
	var target=lerpf(23.4,8.6,smoothstep(.0,1.,_magnify))
	g.cam.fov=lerpf(42.,target,smoothstep(.0,1.,_zoom_progress))

func _end_view():
	if not observing:return
	observing=false
	if RenderingServer.frame_pre_draw.is_connected(_before_render):
		RenderingServer.frame_pre_draw.disconnect(_before_render)
	_can_start=false
	w.binoculars=false
	if not w.riding():
		g.arms.visible=true
		g.yaw=_previous.x
		g.pitch=_previous.y
		g.cam.fov=clampf(_exit_fov,58.,76.)
		g.update_cam()

func stop():
	_end_view()
	_bell_time=100.
	for voice in _hammers:voice.stop()
	_chime.rotation.z=0.
	_pendulum.rotation.z=0.

func interact():
	if not built:return false
	if observing:
		_end_view()
		g.sound("click",-8,1.1)
		return true
	if _at_scope():
		_begin_view()
		return true
	if _at_bell():
		if _bell_time>.93:
			_bell_time=0.
			if not g.testing:_hammers[0].play()
			g.notice("星铃声起    ·    从两侧木梯登上北墙",3.2)
		return true
	return false

func step(dt):
	if not built or not w.enabled:return
	_time+=dt
	if observing:
		if _can_start:
			w.binoculars=true
			_can_start=false
		var leaving=not w.binoculars or not _at_scope() or _eye.distance_to(g.player.position)>.268
		if leaving:_end_view()
		else:_sight(dt)
	var dist2=g.player.position.distance_squared_to(h.center+Vector3(0.,DECK,-29.))
	if dist2>145.*145.:
		_bell_time=100.
		return
	var before=_bell_time
	_bell_time+=dt
	if _bell_time<5.3:
		for j in range(1,4):
			var t=[.0,.213,.527,.947][j]
			if before<t and _bell_time>=t and not g.testing:_hammers[j].play()
		var ring=exp(-_bell_time*1.113)
		_chime.rotation.z=.27*ring*sin(_bell_time*7.68)
		_pendulum.rotation.z=-.425*ring*sin(_bell_time*9.08+.14)
	else:
		_chime.rotation.z=.0
		_pendulum.rotation.z=.037*sin(_time*1.6)
	if not observing:
		_turntable.rotation.y=lerp_angle(_turntable.rotation.y,-.161,1.-exp(-dt*1.91))
		_telescope.rotation.x=lerpf(_telescope.rotation.x,.306,1.-exp(-dt*1.91))
	_clockhand.rotation.z=-w.hour*TAU/24.
	_pointer.rotation.y=.832+.196*sin(_time*.437)+.068*sin(_time*1.52)
	var night=1.-smoothstep(.0,.46,sin((w.hour-6.)*PI/12.))
	var halo=exp(-.86*_bell_time)
	_lamp_glass.emission_energy_multiplier=1.19+night*1.646+halo*1.414
	for row in _lights:
		var lamp=row[0]
		var spread=absf(lamp.position.x)*.083
		var pulse=exp(-absf(_bell_time-spread)*3.7)
		var flicker=1.+.031*sin(_time*5.8+row[2])+.029*cos(_time*9.82-row[2])
		lamp.light_energy=row[1]*(.455+1.19*night+1.65*pulse)*flicker
