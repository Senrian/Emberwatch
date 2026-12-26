extends RefCounted

# Distances in metres. Local +Z faces the entry ramp. All static carpentry
# is grouped by mesh and material; only the hinges and mechanisms articulate.
const Gun=preload("res://scripts/wayhouse_sentry.gd")
const CREAM="c5b58c"
const PINE="72533a"
const GREEN="456252"
const IRON="423e36"
const GOLD="b3884c"
const ZFRONT=1.52
const ZBACK=-2.91
const WIDTH=2.84
const PITCH=.56
var w
var g
var node=Node3D.new()
var k
var snowy=false
var origin:Vector3
var turn:float
var drop:float
var doors={}
var spots=[]
var metal
var green
var beech
var glass
var glow
var mains=[]
var bucket_water
var meter=[]
var lever
var dial
var relay=[]
var drip
var tea
var indoor_pressure=.0
var lanterns=[]
var hearth
var steam
var steam_out
var radio
var sentries=[]
var clock=0.
var close=true

func _init(world,pos,angle,fall,level):
	w=world
	g=w.g
	origin=pos
	turn=angle
	drop=fall
	snowy=pos.z< -1075. or pos.y>143.
	node.name="PineLookout"
	w.root.add_child(node)
	node.transform=Transform3D(Basis(Vector3.UP,angle),pos)
	k=preload("res://scripts/kit.gd").new(node)
	_materials()
	_foundation()
	_underpinning()
	_carcass()
	_cover()
	_veranda()
	_meter()
	_border()
	_portals()
	_furnish()
	_stove()
	_shelter()
	k.flush()
	sentries.append(Gun.new(self,Vector3(3.15,2.58,3.31),true))
	if level>0:install_rear()
	spots.append_array([
		["door",Vector3(0,0,ZFRONT),1.87],["gate",Vector3(0,0,3.41),1.88],
		["window",Vector3(.12,0,-2.73),1.97],["bed",Vector3(2.12,0,-.63),1.78],
		["tea",Vector3(-2.03,0,-2.01),1.83],["bench",Vector3(-1.98,0,1.99),1.64],
		["pack",Vector3(-1.54,-drop,5.69),2.12]])
	for id in doors:
		for leaf in doors[id].leaves:batch(leaf.body)
	for child in node.find_children("*","GeometryInstance3D",true,false):
		if child.visibility_range_end==0.:
			child.visibility_range_end=348. if child is MultiMeshInstance3D else 152.
	step_light()

func _materials():
	for item in [
		["log","north/weathered_brown_planks",2.7],["trim","north/wood_table_001",1.63],
		["beam","bastion/medieval_wood",1.48],["stone","north/old_stone_wall_02",1.25],
		["slate","bastion/roof_slates_03",2.13],["snow","north/snow_02",2.7],
		["rock","north/rock_face_03",1.88]]:
		var m=k.mat(item[0],item[1],item[2])
		var path="res://assets/"+item[1]+"_nor_gl.jpg"
		if ResourceLoader.exists(path):
			m.normal_enabled=true
			m.normal_texture=load(path)
			m.normal_scale=.73 if item[0]=="trim" else 1.04
	var cedar=ShaderMaterial.new()
	cedar.shader=preload("res://scripts/wayhouse_cedar.gdshader")
	cedar.set_shader_parameter("grain",k.mats.trim.albedo_texture)
	cedar.set_shader_parameter("pores",k.mats.trim.normal_texture)
	cedar.set_shader_parameter("bark",load("res://assets/north/dead_tree_trunk_dead_tree_trunk_diff.jpg"))
	k.mats.cedar=cedar
	metal=k.uniform("47453c",.66,.53)
	green=_wood(GREEN)
	beech=_wood("b59061")
	glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color("a8bec21a")
	glass.roughness=.338
	glass.metallic=.09
	glass.metallic_specular=.246
	glass.render_priority=-4
	glow=k.uniform("ffc068",.1,.21,2.42)
	for ceiling in [false,true]:
		var mantle=ShaderMaterial.new()
		mantle.shader=preload("res://scripts/wayhouse_lantern.gdshader")
		mantle.set_shader_parameter("chandelier",ceiling)
		lanterns.append(mantle)

func _wood(tint):
	var m=k.mats.beam.duplicate()
	m.vertex_color_use_as_albedo=false
	m.albedo_color=Color(tint)
	return m

func _box(p,size,tint,material="log",rot=Vector3.ZERO):
	k.b(p,size,tint,material,"box",rot)

func _rod(p,size,tint,material="trim",rot=Vector3.ZERO,kind="round"):
	k.b(p,size,tint,material,kind,rot)

func _beam(a:Vector3,b:Vector3,width:float,tint,material="beam",shape="box",depth=0.):
	var up=(b-a).normalized()
	var side=up.cross(Vector3.FORWARD if absf(up.z)<.92 else Vector3.UP).normalized()
	var frame=Basis(side,up,side.cross(up))
	k.b((a+b)*.5,Vector3(width,a.distance_to(b)+.009,width if depth<=0. else depth),tint,material,shape,frame.get_euler())

func _prop(id,p,yaw=.0,scale=1.,limit=65.):
	var size=Vector3.ONE*scale if typeof(scale)!=TYPE_VECTOR3 else scale
	var item=k.model(id,p,yaw,size,limit)
	if id in ["@wooden_lantern_01","+lantern_chandelier_01"]:
		for obj in item.find_children("*","MeshInstance3D",true,false):
			for i in obj.mesh.get_surface_count():
				var mat=obj.mesh.surface_get_material(i)
				if mat and (mat.resource_name.ends_with("_glass") or i==1):
					obj.set_surface_override_material(i,lanterns[1 if id.begins_with("+") else 0])
	return item

func _light(p,power,radius,tint="ffb061"):
	var lamp=k.lamp(p,tint,power,radius)
	lamp.light_specular=.63
	mains.append([lamp,power])
	return lamp

func _floor(x,z):
	var p=origin+Vector3(x,0,z).rotated(Vector3.UP,turn)
	return w.height(p.x,p.z)-origin.y

func _foundation():
	# The floor datum is the upper surface of the boards. Probe the actual
	# floor below each stone foot so both high and low sides bear some load.
	for i in 29:
		var z=-3.118+(i+.5)*.229
		var tint=["ad8a68","bd956e","b89268","a67b52","bc976a"][i%5]
		_box(Vector3(0,-.056,z),Vector3(6.81,.112,.224),tint,"trim")
		for x in [-3.18,-.69,.69,3.18]:
			_rod(Vector3(x,-.0006,z),Vector3(.019,.004,.019),"5f5341","steel",Vector3.ZERO,"pipe")
	k.solid(Vector3(0,-1.394,.19),Vector3(6.79,2.788,6.596))
	for x in [-3.11,0.,3.11]:
		_box(Vector3(x,-.219,.19),Vector3(.224,.232,6.66),"93643e","beam")
		for z in [-2.87,.03,3.21]:
			var foot=minf(-.288,_floor(x,z)-.13)
			var height=-.13-foot
			_box(Vector3(x,foot+.5*height,z),Vector3(.35,height,.36),"938c7d","stone")
			_box(Vector3(x,-.348,z),Vector3(.424,.099,.43),"766557","rock")
			for side in [-1,1]:
				if absf(x+side*.8)>3.33 or height<.65:continue
				_beam(Vector3(x,foot+.13,z),Vector3(x+side*.72,-.18,z),.12,"876242")
	for s in [-1,1]:
		_box(Vector3(0,-.213,.192+s*3.294),Vector3(6.82,.233,.155),PINE,"beam")
		_box(Vector3(s*3.345,-.214,.19),Vector3(.123,.242,6.68),PINE,"beam")
	# One continuous ramp collider, with visible individual treads and side rails.
	var a=Vector3(0,.017,3.52)
	var b=Vector3(0,-drop,5.86)
	var rot=Vector3(atan2(a.y-b.y,b.z-a.z),0,0)
	var up=Basis.from_euler(rot).y
	var length=a.distance_to(b)
	var segments=ceili(length/.212)
	for i in segments:
		var pt=a.lerp(b,(i+.5)/segments)
		_box(pt-up*.056,Vector3(2.17,.112,length/segments-.006),"be9361" if i%3 else "af8256","log",rot)
		for s in [-1,1]:
			_rod(pt+Vector3(s*.94,0,0)+up*.002,Vector3(.021,.005,.021),IRON,"rust",rot,"pipe")
		if i%2==0:_box(pt+up*.012,Vector3(1.75,.028,.044),"936a46","beam",rot)
	k.solid((a+b)*.5-up*.059,Vector3(2.17,.118,length+.12),null,rot)
	for s in [-1,1]:
		_box((a+b)*.5+Vector3(1.02*s,0,0)-up*.149,Vector3(.135,.212,length+.11),PINE,"beam",rot)
		for end in [a,b]:
			var foot=minf(_floor(s*1.052,end.z)-.09,end.y-.14)
			var h=end.y+.85-foot
			_box(Vector3(s*1.052,foot+.5*h,end.z),Vector3(.11,h,.113),PINE,"beam")
			_box(end+Vector3(s*1.052,.855,0),Vector3(.154,.048,.161),IRON,"rust")
		_beam(a+Vector3(s*1.052,.807,0),b+Vector3(s*1.052,.807,0),.084,"ba9266","trim")
		_beam(a+Vector3(s*1.052,.468,0),b+Vector3(s*1.052,.468,0),.046,"544838","steel","pipe")
		k.solid((a+b)*.5+Vector3(s*1.052,.446,0),Vector3(.109,.896,length+.074),null,rot)
	var sign=Vector3(-1.55,_floor(-1.55,5.68),5.68)
	k.solid(sign+Vector3.UP*.833,Vector3(.139,1.67,.143))
	_box(sign+Vector3.UP*.67,Vector3(.108,1.51,.12),"a58161","beam")
	_box(sign+Vector3.UP*1.24,Vector3(.84,.327,.091),GREEN,"beam")
	_box(sign+Vector3.UP*1.42,Vector3(.91,.048,.132),"977945","trim")
	k.label3("前 哨  ·  回 收",sign+Vector3(0,1.24,.052),.115,"e8d493",0,false)
	for s in [-1,1]:
		_rod(sign+Vector3(s*.384,1.243,.047),Vector3(.034,.038,.033),"ad9c6b","steel",Vector3.ZERO,"ball")
	_rod(sign+Vector3.UP*1.447,Vector3(.277,.031,.277),"876e42","rust")
	_prop("@wooden_lantern_01",sign+Vector3.UP*1.45,.24,.68,86.)
	_light(sign+Vector3(0,1.664,.19),1.537,3.46)

# A log wall broken into actual courses around doors and windows.
func _span(xa:float,xb:float,y:float,z:float,row:int,sidewall=false):
	if xb-xa<.025:return
	var tint=["d2ae83","c6a680","d4ba8f","ba976f"][row%4]
	if sidewall:
		_rod(Vector3(z,y,(xa+xb)*.5),Vector3(.256,xb-xa,.249),tint,"cedar",Vector3(PI*.5,0,0))
	else:
		_rod(Vector3((xa+xb)*.5,y,z),Vector3(.256,xb-xa,.249),tint,"cedar",Vector3(0,0,PI*.5))

func _carcass():
	for i in 12:
		var y=.111+i*.221
		var edge=3.102 if i%2==0 else 3.026
		var window=i>=4 and i<10
		# Front windows and centred door.
		if window:
			for s in [-1,1]:
				var a=2.353*s
				var b=edge*s
				_span(minf(a,b),maxf(a,b),y,ZFRONT,i)
				_span(minf(.681*s,1.04*s),maxf(.681*s,1.04*s),y,ZFRONT,i)
		elif i<10:
			_span(-edge,-.681,y,ZFRONT,i)
			_span(.681,edge,y,ZFRONT,i)
		else:_span(-edge,edge,y,ZFRONT,i)
		if window:
			_span(-edge,-1.17,y,ZBACK,i+1)
			_span(1.17,edge,y,ZBACK,i+1)
		else:_span(-edge,edge,y,ZBACK,i+1)
		for s in [-1,1]:
			var tip=.31 if i%2 else .224
			var x=s*WIDTH
			var mid=-1.04 if s>0 else .294
			if window:
				_span(ZBACK-tip,mid-.716,y,x,i+2,true)
				_span(mid+.716,ZFRONT+tip,y,x,i+2,true)
			else:_span(ZBACK-tip,ZFRONT+tip,y,x,i+2,true)
	for s in [-1,1]:
		for z in [ZFRONT,ZBACK]:
			_box(Vector3(s*2.812,1.368,z),Vector3(.264,2.776,.287),"795639","beam")
			for h in [.26,2.35]:
				_box(Vector3(s*2.812,h,z),Vector3(.275,.093,.293),"665646","rust")
		_fixed_window(Vector3(s*1.697,0,ZFRONT),.0,1.349,true)
		_fixed_window(Vector3(WIDTH*s,0,-1.04 if s>0 else .294),PI*.5*s,1.463,false)
		k.solid(Vector3(s*WIDTH,1.37,-.696),Vector3(.218,2.74,4.61))
		k.solid(Vector3(s*1.769,1.37,ZFRONT),Vector3(2.212,2.74,.227))
	k.solid(Vector3(0,2.487,ZFRONT),Vector3(1.38,.549,.22))
	for s in [-1,1]:k.solid(Vector3(s*2.025,1.33,ZBACK),Vector3(1.723,2.66,.218))
	k.solid(Vector3(0,.461,ZBACK),Vector3(2.4,.922,.223))
	k.solid(Vector3(0,2.482,ZBACK),Vector3(2.41,.594,.225))
	# A pair of exposed timber frames and braces support the roof ridge.
	for z in [ZBACK,-.83,ZFRONT]:
		_box(Vector3(0,2.722,z),Vector3(6.776,.211,.236),"996942","beam")
		for s in [-1,1]:
			_beam(Vector3(2.754*s,2.132,z),Vector3(2.18*s,2.753,z),.121,"a07145")
			_beam(Vector3(2.92*s,2.65,z),Vector3(0,4.565,z),.163,"936944")
	for z in [ZBACK,ZFRONT]:
		var side=signf(z)
		for j in 10:
			var y=2.743+.193*j
			var half=maxf(.14,(4.73-y)/tan(PITCH))
			_box(Vector3(0,y,z),Vector3(half*2.,.196,.168),"a27c52" if j%3 else "966c43","trim")
		_box(Vector3(0,3.563,z+side*.109),Vector3(.145,1.854,.112),PINE,"beam")
		for s in [-1,1]:
			_beam(Vector3(1.299*s,2.78,z+side*.107),Vector3(0,3.713,z+side*.107),.131,"916342")
		_rod(Vector3(0,3.716,z+side*.183),Vector3(.761,.121,.761),CREAM,"trim",Vector3(PI*.5,0,0))
		_rod(Vector3(0,3.716,z+side*.232),Vector3(.616,.071,.616),"181e15","base",Vector3(PI*.5,0,0))
		for j in range(-3,4):
			_box(Vector3(0,3.716+j*.072,z+side*.279),Vector3(.592-j*j*.019,.033,.051),GREEN,"trim",Vector3(.17,0,0))

func _fixed_window(p,angle,width,front):
	var rot=Vector3(0,angle,0)
	var b=Basis.from_euler(rot)
	var pane=k.part(node,p+Vector3.UP*1.545,Vector3(width,1.326,.014),glass,"box",rot)
	pane.cast_shadow=0
	for s in [-1,1]:
		_box(p+b*Vector3(s*width*.5,1.548,0),Vector3(.091,1.466,.314),CREAM,"trim",rot)
		_box(p+b*Vector3(0,1.548+s*.656,0),Vector3(width+.21,.085,.334 if s>0 else .412),CREAM,"trim",rot)
		_box(p+b*Vector3(s*width*.164,1.548,0),Vector3(.033,1.338,.051),GREEN,"beam",rot)
		if not front:
			var x=(width*.5+.307)*s
			for i in 3:
				_box(p+b*Vector3(x+(i-1)*.161,1.546,.149),Vector3(.153,1.362,.064),GREEN,"beam",rot)
			for h in [1.09,2.014]:
				_box(p+b*Vector3(x,h,.193),Vector3(.491,.09,.031),"ac956f","trim",rot)
				_box(p+b*Vector3(x-s*.13,h,.215),Vector3(.289,.034,.02),IRON,"rust",rot)
	_box(p+Vector3.UP*1.59,Vector3(width,.043,.047),GREEN,"beam",rot)

func _cover():
	var roof=3.448/cos(PITCH)
	var elev=4.763-1.724*tan(PITCH)
	for s in [-1,1]:
		var rot=Vector3(0,0,-s*PITCH)
		var b=Basis.from_euler(rot)
		var p=Vector3(s*1.724,elev,-.69)
		_box(p-b.y*.114,Vector3(roof,.183,5.703),"966949","beam",rot)
		k.solid(p-b.y*.054,Vector3(roof,.216,5.68),null,rot)
		for i in 11:
			var pt=p+b.x*(s*(float(i)-5.)*roof/11.)
			_box(pt,Vector3(roof/11.+.038,.1,5.81),"bfb6aa" if i%3 else "afa69b","slate",rot+Vector3(0,0,.067*s))
		if snowy:_box(p+b.y*.107,Vector3(roof+.06,.166,5.853),"e3f1ff","snow",rot)
		for z in [-3.58,2.202]:
			_box(Vector3(p.x,elev-.061,z),Vector3(roof+.12,.206,.123),PINE,"beam",rot)
			_box(Vector3(p.x,elev+.056,z),Vector3(roof+.146,.065,.151),"b6a681","trim",rot)
		for i in 10:
			_box(Vector3(p.x,elev-.272,-3.421+i*.609),Vector3(roof-.026,.167,.122),"8c6540","beam",rot)
		_box(Vector3(s*3.412,2.496,-.69),Vector3(.195,.158,5.84),GREEN,"beam")
		if snowy:
			for i in 27:
				var len=.188+.136*sin(i*5.37)+.088*cos(i*.18)
				_rod(Vector3(s*3.476,2.582-len*.5,-3.54+i*.218),Vector3(.081,len,.076),"c5d3db","glass",Vector3(PI,0,.077*sin(i)),"cone")
	_rod(Vector3(0,4.736,-.687),Vector3(.253,5.94,.253),GREEN,"rust",Vector3(PI*.5,0,0))
	_box(Vector3(0,4.445,-.685),Vector3(.191,.212,5.927),"ab805c","beam")
	var apron=Vector3(.225,0,0)
	var up=Basis.from_euler(apron).y
	var cp=Vector3(0,2.578,2.657)
	_box(cp-up*.085,Vector3(6.57,.146,2.316),"a67d53","beam",apron)
	_box(cp,Vector3(6.66,.101,2.344),"9bafaa","slate",apron)
	k.solid(cp-up*.03,Vector3(6.62,.19,2.34),null,apron)
	if snowy:_box(cp+up*.106,Vector3(6.64,.152,2.352),"e2ecf9","snow",apron)
	for i in range(-5,6):
		_box(cp+Vector3(i*.638,0,0)-up*.208,Vector3(.102,.121,2.436),"98704a","beam",apron)
	_box(Vector3(0,2.246,3.79),Vector3(6.659,.21,.136),GREEN,"beam")
	_box(Vector3(0,2.362,3.792),Vector3(6.7,.052,.154),CREAM,"trim")
	# Tin gutter and downspout, leading to the collecting pail.
	_rod(Vector3(0,2.244,3.896),Vector3(.105,6.806,.107),"929185","steel",Vector3(0,0,PI*.5))
	_beam(Vector3(2.927,2.216,3.88),Vector3(2.927,1.91,3.17),.079,"86857a","steel","pipe")
	_rod(Vector3(2.927,1.31,3.165),Vector3(.078,1.237,.078),"989183","steel")
	_prop("+wooden_bucket_02",Vector3(2.91,.01,3.058),.28,1.1)
	bucket_water=k.part(node,Vector3(2.913,.109,3.059),Vector3(.447,.014,.448),k.uniform("45717c",.49,.134),"round")

func _veranda():
	for s in [-1,1]:
		for x in [1.08,2.179,3.293]:
			var edge=x>3.
			var h=2.224 if edge else 1.067
			_box(Vector3(s*x,h*.5,3.411),Vector3(.159,h,.155),PINE,"beam")
			for y in [.138,.939]:
				_box(Vector3(s*x,y,3.411),Vector3(.18,.059,.182),"776653","rust")
			if not edge:
				_box(Vector3(s*x,1.046,3.411),Vector3(.194,.088,.191),"b19469","trim")
				_rod(Vector3(s*x,1.147,3.411),Vector3(.106,.148,.106),GREEN,"beam",Vector3.ZERO,"cone")
			else:
				_beam(Vector3(s*x,1.611,3.41),Vector3(s*2.675,2.19,3.409),.119,"b48a58")
				_beam(Vector3(s*x,1.636,3.432),Vector3(s*3.188,2.31,2.765),.119,"a47a48")
		for y in [.194,.892]:
			_box(Vector3(s*2.195,y,3.417),Vector3(2.27,.105,.105),"a68254","trim")
			_box(Vector3(s*3.307,y,2.49),Vector3(.105,.105,1.931),"a68254","trim")
		for i in 2:
			var x=1.08+i*1.108
			var z=1.52+i*.94
			for d in [-1,1]:
				_beam(Vector3(s*x,.533+d*.354,3.416+d*.033),Vector3(s*(x+1.103),.533-d*.354,3.416+d*.033),.066,"74553e")
				_beam(Vector3(s*3.31+d*.033,.533+d*.354,z),Vector3(s*3.31+d*.033,.533-d*.354,z+.95),.066,"74553e")
		k.solid(Vector3(s*2.203,.52,3.411),Vector3(2.26,1.04,.127))
		k.solid(Vector3(s*3.311,.59,2.47),Vector3(.148,1.18,1.977))
		k.solid(Vector3(s*3.295,1.59,3.411),Vector3(.172,1.18,.194))
	_box(Vector3(0,2.345,1.697),Vector3(1.54,.226,.062),GREEN,"beam")
	k.label3("林    间    前    哨",Vector3(0,2.342,1.734),.13,"ebce8f",0,false)
	_prop("wooden_table_02",Vector3(-1.943,-.006,2.026),0,Vector3(1.34,1.066,1.08))
	k.solid(Vector3(-1.941,.428,2.021),Vector3(1.522,.856,.742))
	_prop("+metal_toolbox",Vector3(-1.984,.85,2.022),-.31,1.19)
	_prop("+bench_vice_01",Vector3(-1.405,.864,2.211),.17,1.13)
	_prop("@wooden_axe_02",Vector3(-2.72,.28,2.153),-.45,1.).rotation.z=-.27
	_prop("@wooden_military_crate",Vector3(-1.929,.014,2.027),.041,.65)
	_prop("@wooden_lantern_01",Vector3(-2.489,.85,2.145),.344,.84)
	_light(Vector3(-2.378,1.082,2.278),1.366,3.384)
	for s in [-1,1]:
		_box(Vector3(1.961+s*.731,.447,2.041),Vector3(.076,.887,.699),PINE,"beam")
		_box(Vector3(1.961,.819,2.041+s*.307),Vector3(1.482,.086,.088),"805e40","trim")
	for j in 5:
		for i in 10-j%2:
			var x=1.345+(i+.5*(j%2))*.136
			var z=2.137+.029*sin(1.32*i+2.3*j)
			var p=Vector3(x,.076+j*.131,z)
			_rod(p,Vector3(.155,.685,.149),"68402b" if (i+j)%3 else "513525","beam",Vector3(PI*.5,0,0),"pipe")
			_rod(p+Vector3.BACK*.344,Vector3(.117,.009,.116),"e0bf8d" if i%3 else "d0a375","trim",Vector3(PI*.5,0,0),"pipe")
	k.solid(Vector3(1.968,.452,2.071),Vector3(1.516,.901,.868))


func _hinge(d,p,side,width,height,base=0.):
	var body=StaticBody3D.new()
	body.position=p+Vector3.UP*base
	node.add_child(body)
	var leaf={"body":body,"side":side,"width":width}
	d.leaves.append(leaf)
	k.solid(Vector3(side*width*.5,height*.5,0),Vector3(width,height,.078),body)
	return body

func _portals():
	for id in ["gate","door","window"]:
		doors[id]={"open":false,"angle":.0,"limit":1.583 if id!="window" else 1.88,"dir":1.,"leaves":[],"alert":.0}
	for s in [-1,1]:
		_box(Vector3(s*.688,1.101,ZFRONT),Vector3(.111,2.206,.288),"bd9367","beam")
		# A flared kick rail guides a running capsule past the narrow jamb,
		# even on headings where the player slides sideways on a closed gate.
		var low=Vector3(s*.681,.168,1.613)
		var high=Vector3(s*1.122,.168,2.371)
		var run=high-low
		_beam(low,high,.113,"af8b60","trim")
		_beam(low-Vector3.UP*.084,high-Vector3.UP*.084,.105,"77553a")
		_box(high+Vector3.UP*.065,Vector3(.089,.462,.094),"997445","beam")
		_rod(high+Vector3.UP*.305,Vector3(.099,.039,.099),"997d59","steel")
		k.solid((low+high)*.5,Vector3(.119,.337,run.length()+.036),null,Vector3(0,atan2(run.x,run.z),0))
	_box(Vector3(0,2.197,ZFRONT),Vector3(1.531,.118,.294),"c09361","beam")
	var leaf=_hinge(doors.door,Vector3(-.639,0,ZFRONT),1,1.279,2.134)
	var auburn=_wood("916644")
	var brass=k.uniform("b99458",.65,.426)
	for i in 7:k.part(leaf,Vector3((i+.5)*.1827,1.066,0),Vector3(.181,2.125,.076),auburn if i%3 else beech)
	for f in [-1.,1.]:
		for x in [.078,1.197]:k.part(leaf,Vector3(x,1.071,f*.047),Vector3(.147,2.126,.033),green)
		for y in [.157,.879,1.986]:k.part(leaf,Vector3(.637,y,f*.05),Vector3(.981,.135,.047),green)
		k.part(leaf,Vector3(.637,1.433,f*.053),Vector3(.083,1.307,.035),green,"box",Vector3(0,0,-.764))
		for y in [.283,1.802]:
			k.part(leaf,Vector3(.186,y,f*.069),Vector3(.389,.058,.026),metal)
			for x in [.048,.34]:k.part(leaf,Vector3(x,y,f*.081),Vector3(.029,.029,.018),brass,"ball")
		k.part(leaf,Vector3(1.198,1.067,f*.074),Vector3(.08,.224,.018),metal)
		k.part(leaf,Vector3(1.203,1.128,f*.114),Vector3(.057,.091,.057),brass,"round",Vector3(PI*.5,0,0))
		k.part(leaf,Vector3(1.138,1.129,f*.162),Vector3(.181,.033,.034),brass)
		k.part(leaf,Vector3(1.204,1.031,f*.082),Vector3(.028,.028,.015),brass,"ball")
	for s in [-1,1]:
		var gate=_hinge(doors.gate,Vector3(-s*1.034,0,3.4),s,1.024,1.041)
		for j in 7:
			var x=s*(j+.5)*1.024/7.
			var h=.933+.107*sin(j*.481)
			k.part(gate,Vector3(x,(h+.09)*.5,0),Vector3(.103,h-.09,.053),beech)
			k.part(gate,Vector3(x,h+.048,0),Vector3(.132,.127,.076),beech,"cone",Vector3(0,PI*.125,0))
		for h in [.211,.803]:
			k.part(gate,Vector3(s*.516,h,.039),Vector3(1.018,.106,.056),green)
			k.part(gate,Vector3(s*.122,h,.081),Vector3(.313,.048,.033),metal)
		k.part(gate,Vector3(s*.508,.509,-.045),Vector3(.096,1.144,.049),green,"box",Vector3(0,0,-s*1.028))
		k.part(gate,Vector3(s*.954,.825,.087),Vector3(.144,.048,.038),brass)
		var win=_hinge(doors.window,Vector3(-s*1.13,0,ZBACK),s,1.128,1.314,.895)
		for x in [.03,1.091,.564]:k.part(win,Vector3(s*x,.662,0),Vector3(.059,1.309,.071),green)
		for y in [.033,.665,1.273]:k.part(win,Vector3(s*.564,y,0),Vector3(1.126,.064,.078),green)
		var pane=k.part(win,Vector3(s*.564,.652,0),Vector3(1.089,1.23,.015),glass)
		pane.cast_shadow=0
		k.part(win,Vector3(s*1.068,.584,.055),Vector3(.027,.181,.048),brass)
		_box(Vector3(s*1.159,1.551,ZBACK),Vector3(.094,1.376,.328),CREAM,"trim")
		_box(Vector3(0,1.551+s*.688,ZBACK),Vector3(2.472,.082,.369),CREAM,"trim")

func opened(id)->bool:
	return doors[id].open

func jammed(id)->bool:
	return doors.has(id) and doors[id].alert>0.

func secured()->bool:
	return (not opened("door") and absf(doors.door.angle)<.12) or (not opened("gate") and absf(doors.gate.angle)<.12)

func door_state()->Dictionary:
	var dict={}
	for id in doors:
		var d=doors[id]
		dict[id]={"open":d.open,"dir":d.dir,"angle":d.angle}
	return dict

func restore_doors(data):
	if not data is Dictionary:return
	for id in doors:
		var spec=data.get(id,{})
		var d=doors[id]
		d.open=bool(spec.get("open",false))
		d.dir=-1. if float(spec.get("dir",1.))<0. and id=="door" else 1.
		d.angle=clampf(float(spec.get("angle",d.dir*d.limit if d.open else .0)),-d.limit,d.limit)
		for leaf in d.leaves:leaf.body.rotation.y=leaf.side*d.angle

func toggle(id,q):
	var d=doors[id]
	var opening=not d.open
	if opening and absf(d.angle)<.1:
		d.dir=-1. if id=="door" and q.z<ZFRONT else 1.
	d.open=opening
	d.alert=0.
	var pos=d.leaves.front().body.global_position
	g.sound("oak1",-10.,1.18 if id=="window" else .86,pos)
	if id!="window":g.sound("click",-14.,1.08 if opening else .93,pos)

func _swing(dt):
	var walk=(g.player.position-origin).rotated(Vector3.UP,-turn)
	for id in doors:
		var d=doors[id]
		var goal=d.limit*d.dir if d.open else .0
		if is_equal_approx(goal,d.angle):continue
		var next=move_toward(d.angle,goal,minf(.105,dt*4.43))
		var blocked=false
		if id!="window" and walk.y<2.16 and walk.y> -1.64:
			for leaf in d.leaves:
				var start:Vector3=leaf.body.position
				var end=start+Vector3(leaf.side*leaf.width,0,0).rotated(Vector3.UP,leaf.side*next)
				var pt=Geometry3D.get_closest_point_to_segment(Vector3(walk.x,start.y,walk.z),start,end)
				var dist=Vector2(pt.x-walk.x,pt.z-walk.z).length_squared()
				if dist<.365*.365:
					var now=start+Vector3(leaf.side*leaf.width,0,0).rotated(Vector3.UP,leaf.side*d.angle)
					var here=Geometry3D.get_closest_point_to_segment(Vector3(walk.x,start.y,walk.z),start,now)
					if dist<Vector2(here.x-walk.x,here.z-walk.z).length_squared()-.000001:
						blocked=true
						break
		if blocked:
			if d.alert==0.:g.notice("给门扇让出一点位置",1.75)
			d.alert+=dt
			continue
		d.alert=.0
		d.angle=next
		for leaf in d.leaves:leaf.body.rotation.y=leaf.side*next
		if is_equal_approx(next,goal) and not d.open:
			g.sound("metal",-17.,.74,d.leaves.front().body.global_position)


# A draped textile follows the cushion, folds over the rail, then hangs
# freely. UVs are measured along the cloth and continue round the fold.
func _quilt():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/wayhouse_loom.gdshader")
	st.set_material(mat)
	const COLS=43
	const ROWS=55
	for j in ROWS:
		for i in COLS:
			var v=float(j)/(ROWS-1)
			var u=float(i)/(COLS-1)
			var a=sin(19.3*v+.3+u*3.37+sin(15.42*v+u*2.38))
			var b=cos(47.*v+.67+u*7.76+1.55*sin(v*7.27)+.93*cos(11.*u))
			var c=.019*a+.017*b+.015*sin(v*26.+u*13.41)+.021*cos(v*9.61-u*7.1)
			var x=1.644+maxf(.0,u-.211)*.956
			var y=.619+.013*sin(u*15.+4.7*v)+.037*exp(-pow((v-.923)*27.,2.))
			if u<.28:
				x+=c*.74*(1.-.7*u/.28)+.028*exp(-u*27.)+.061*pow(u/.28,6.)
				y=.256+1.27*u+.061*sin(v*5.91+1.18)*(1.-u/.28)+.012*b
			else:y+=c*.59+.018*cos(u*9.)
			var z=-1.566+v*.984+.022*sin(10.55*u+2.5*v)-.031*u
			st.set_uv(Vector2(u,v))
			st.add_vertex(Vector3(x,y,z))
	for j in ROWS-1:
		for i in COLS-1:
			var k0=j*COLS+i
			for n in [k0,k0+1,k0+COLS,k0+COLS,k0+1,k0+COLS+1]:st.add_index(n)
	st.generate_normals()
	var cloth=MeshInstance3D.new()
	cloth.mesh=st.commit()
	cloth.visibility_range_end=32.
	node.add_child(cloth)

func _mug(p,filled=false):
	_rod(p+Vector3.UP*.063,Vector3(.118,.124,.118),"879d93","base")
	_rod(p+Vector3.UP*.129,Vector3(.124,.009,.124),"263c4a","steel")
	if filled:
		tea=k.part(node,p+Vector3.UP*.136,Vector3(.108,.004,.108),k.uniform("8d5731",.257,.12),"round")
		tea.visible=false
	_rod(p+Vector3.UP*.134,Vector3(.108,.003,.108),"242b2c","base")
	_rod(p+Vector3.UP*.011,Vector3(.116,.021,.116),"28434c","base")
	for i in 9:
		var a=PI*i/9.
		var b=PI*(i+1)/9.
		_beam(p+Vector3(.051+.047*sin(a),.068+.044*cos(a),0),p+Vector3(.051+.047*sin(b),.068+.044*cos(b),0),.012,"cddac8","base","pipe")

func _furnish():
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/weave.gdshader")
	var rug=k.part(node,Vector3(.08,.012,-.437),Vector3(2.736,.014,2.17),mat)
	rug.cast_shadow=0
	for s in [-1,1]:
		for i in 72:
			_box(Vector3(-1.253+i*.0376,.012,-.437+1.107*s),Vector3(.019,.01,.048+.009*sin(i*2.7)),"af956a","base",Vector3(0,.106*sin(i),0))
	_prop("vintage_day_bed",Vector3(2.151,.004,-.65),-PI*.5,Vector3(1.119,1.,1.161))
	_prop("+throw_pillows_01",Vector3(2.402,.679,-.18),-1.626,.727)
	k.solid(Vector3(2.178,.452,-.659),Vector3(1.022,.904,2.23))
	_quilt()
	_prop("+wooden_stool_01",Vector3(2.149,.002,-2.202),-.323,1.17)
	_prop("@wooden_lantern_01",Vector3(2.172,.518,-2.19),.516,.839)
	_light(Vector3(2.132,.716,-2.148),.698,2.77)
	k.solid(Vector3(2.143,.441,-2.206),Vector3(.413,.882,.417))
	_prop("+drawer_cabinet",Vector3(2.188,.003,1.075),PI,.761)
	k.solid(Vector3(2.191,.716,1.089),Vector3(.874,1.432,.39))
	_prop("+wicker_basket_01",Vector3(2.181,1.445,1.047),-.12)
	_prop("wooden_table_02",Vector3(.066,-.005,-2.387),PI,Vector3(1.523,1.071,1.056))
	k.solid(Vector3(.068,.428,-2.392),Vector3(1.731,.856,.741))
	_prop("+binder_notebook",Vector3(.025,.855,-2.273),-.127,.847)
	_prop("+seadogs_compass",Vector3(-.19,.856,-2.547),-.516,1.261)
	_prop("+carved_wooden_plate",Vector3(-.539,.856,-2.29),.12,1.516)
	for i in 3:
		_prop("+food_apple_01",Vector3(-.522+.075*sin(i*2.094),.885,-2.291+.075*cos(i*2.094)),i*1.014,1.103)
	_mug(Vector3(.579,.856,-2.255))
	_prop("+pot_enamel_01",Vector3(.702,.855,-2.54),.33,.923)
	_prop("+wooden_stool_01",Vector3(-.412,.008,-1.757),.429,1.189)
	k.solid(Vector3(-.412,.253,-1.757),Vector3(.429,.509,.441))
	_prop("+Rockingchair_01",Vector3(-2.079,-.089,-.444),1.935,.939)
	k.solid(Vector3(-2.082,.424,-.437),Vector3(.699,.848,.843))
	_prop("+throw_pillows_01",Vector3(-2.273,.431,-.379),1.789,.567)
	_prop("+wooden_stool_01",Vector3(-2.16,.009,.628),.17,1.24)
	_prop("+wooden_bowl_01",Vector3(-2.191,.558,.607),.27,1.08)
	_prop("+wooden_spoon",Vector3(-2.031,.655,.638),1.866,1.)
	k.solid(Vector3(-2.165,.327,.633),Vector3(.495,.652,.513))
	# Wall hooks with hand tools and an extra shelf over the bed.
	for y in [1.266,1.87]:
		_box(Vector3(-2.649,y,-1.122),Vector3(.156,.092,1.189),"be976a","trim")
		for i in 4:
			_rod(Vector3(-2.547,y,-1.592+i*.31),Vector3(.021,.168,.022),"bea16e","steel",Vector3(0,0,PI*.5))
	_prop("+handsaw_wood",Vector3(-2.529,1.809,-1.421),0,1.142).rotation.x=1.416
	_prop("+cross_pein_hammer",Vector3(-2.499,1.728,-.974),1.333,1.357)
	_box(Vector3(2.564,1.717,-2.258),Vector3(.389,.068,.859),CREAM,"trim")
	for s in [-1,1]:
		_beam(Vector3(2.709,1.433,-2.258+s*.283),Vector3(2.407,1.693,-2.258+s*.283),.066,"9a7550")
	for i in 7:
		var h=.203+.062*sin(i*2.71)
		var p=Vector3(2.536,1.758+h*.5,-2.418+.047*i)
		_box(p,Vector3(.218,h,.043),["5b2d1a","987654","724832","415549"][i%4],"base")
		for y in [-.313,.301]:_box(p+Vector3(-.11,h*y,0),Vector3(.007,.012,.038),GOLD,"steel")


func _stove():
	# Fireproof masonry, then riveted steel with a real opening to the firebox.
	var p=Vector3(-2.03,0,-2.237)
	_box(p+Vector3.UP*.062,Vector3(1.253,.124,1.169),"b8ae9f","rock")
	_box(p+Vector3(0,1.097,-.446),Vector3(1.183,2.046,.191),"b19d84","stone")
	_box(p+Vector3(0,2.149,-.43),Vector3(1.222,.098,.331),"bdb3a2","rock")
	var iron="524e49"
	for s in [-1,1]:
		for d in [-1,1]:
			_rod(p+Vector3(s*.312,.204,d*.255),Vector3(.088,.182,.088),iron,"rust")
		_box(p+Vector3(s*.409,.629,0),Vector3(.116,.796,.727),iron,"rust")
		_box(p+Vector3(s*.391,.64,.378),Vector3(.107,.739,.064),"484c47","steel")
		_box(p+Vector3(s*.392,.645,.414),Vector3(.043,.705,.026),GOLD,"rust")
		for j in 5:_rod(p+Vector3(s*.39,.34+j*.146,.428),Vector3(.031,.029,.016),"af8e6a","steel",Vector3.ZERO,"ball")
	_box(p+Vector3(0,.645,-.302),Vector3(.872,.778,.115),"342d25","rust")
	_box(p+Vector3(0,.369,0),Vector3(.93,.237,.754),"5c564c","rust")
	_box(p+Vector3(0,.351,.395),Vector3(.58,.147,.06),"262620","steel")
	_box(p+Vector3(0,.359,.427),Vector3(.561,.121,.035),"736b55","rust")
	_rod(p+Vector3(0,.343,.471),Vector3(.031,.192,.031),"e1be85","steel",Vector3(0,0,PI*.5))
	_box(p+Vector3(0,.963,.012),Vector3(.919,.168,.773),"4e5150","steel")
	_box(p+Vector3.UP*1.043,Vector3(1.016,.078,.837),iron,"rust")
	for y in [.233,.461,.882,1.054]:_box(p+Vector3(0,y,.418),Vector3(.952,.032,.039),"b9854c","steel")
	_box(p+Vector3(0,.493,.093),Vector3(.718,.023,.47),"a33d18","glow")
	for i in 9:
		_rod(p+Vector3((i-4)*.079,.559,.387),Vector3(.022,.164,.022),"2e2e2c","steel",Vector3.ZERO,"pipe")
		for j in 4:
			var q=p+Vector3((i-4)*.081,.518+.013*sin(j*1.74+i),.053+j*.081)
			_rod(q,Vector3(.128,.088,.092),"501d0b" if (i+j)%4==0 else "532a19","rust",Vector3.ZERO,"ball")
			if (i+j)%3==0:_rod(q+Vector3(.021,.034,.026),Vector3(.052,.023,.043),"df6429","glow",Vector3.ZERO,"ball")
	_rod(p+Vector3(0,.615,.386),Vector3(.029,.721,.029),"3a3835","steel",Vector3(0,0,PI*.5))
	var fire=MeshInstance3D.new()
	fire.mesh=BoxMesh.new()
	var extent=Vector3(.916,.522,.506)
	fire.mesh.size=extent
	fire.position=p+Vector3(0,.734,.157)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/logfire_flame.gdshader")
	mat.set_shader_parameter("grain",w.hearth.logfire.grain)
	mat.set_shader_parameter("extent",extent)
	mat.set_shader_parameter("outside",false)
	mat.set_shader_parameter("economy",g.fast)
	fire.material_override=mat
	fire.cast_shadow=0
	fire.visibility_range_end=27.
	node.add_child(fire)
	k.solid(p+Vector3.UP*.548,Vector3(1.086,1.096,.962))
	hearth=_light(p+Vector3(0,.763,.638),2.37,3.43,"ff7736")
	var shaft=p+Vector3(-.22,0,-.18)
	_rod(shaft+Vector3.UP*3.023,Vector3(.203,3.89,.203),iron,"steel")
	for y in [1.14,2.12,3.07,3.69,4.826]:
		_rod(shaft+Vector3.UP*y,Vector3(.223,.078,.223),"92755a","rust")
	_rod(shaft+Vector3.UP*3.408,Vector3(.347,.857,.347),"695b4f","rust")
	_rod(shaft+Vector3.UP*4.967,Vector3(.376,.149,.376),"6e5844","rust",Vector3.ZERO,"cone")
	for s in [-1,1]:_rod(shaft+Vector3(s*.117,5.066,0),Vector3(.016,.224,.016),IRON,"steel")
	_rod(shaft+Vector3.UP*5.178,Vector3(.453,.167,.453),"675340","rust",Vector3.ZERO,"cone")
	_rod(p+Vector3(.153,1.091,.068),Vector3(.393,.027,.393),"262626","steel")
	# Kettle, warm mug and a folded towel.
	_prop("+vintage_electric_kettle",p+Vector3(.167,1.104,.077),2.272,1.06)
	_mug(p+Vector3(-.227,1.084,.186),true)
	steam=w.hearth.logfire._smoke(node)
	steam.amount=19
	steam.lifetime=1.14
	steam.draw_pass_1.size=Vector2(.13,.193)
	steam.position=p+Vector3(.174,1.363,.079)
	steam.visibility_range_end=17.
	steam.emitting=false
	var m=steam.process_material
	m.emission_box_extents=Vector3(.015,.016,.015)
	m.initial_velocity_min=.21
	m.initial_velocity_max=.407
	m.gravity=Vector3(.054,.106,-.038)
	m.color_ramp.gradient.colors=PackedColorArray([Color(.84,.825,.716,.07),Color(.93,.871,.743,.333),Color(.92,.91,.82,.227),Color(.91,.91,.91,0)])
	steam_out=w.hearth.logfire._smoke(node)
	steam_out.position=shaft+Vector3.UP*5.118
	steam_out.preprocess=2.13
	steam_out.visibility_range_end=126.
	steam_out.draw_pass_1.size=Vector2(1.07,1.13)
	steam_out.process_material.emission_box_extents=Vector3(.116,.09,.117)
	steam_out.process_material.gravity=Vector3(.735,.19,-.213)
	steam_out.process_material.color_ramp.gradient.colors=PackedColorArray([Color(.51,.52,.53,.021),Color(.443,.431,.418,.286),Color(.549,.521,.489,.198),Color(.619,.597,.569,.0)])

func _shelter():
	_rod(Vector3(0,3.629,-.806),Vector3(.024,1.373,.024),"513b25","rust")
	_prop("+lantern_chandelier_01",Vector3(0,3.034,-.806),.531,.902)
	_light(Vector3(0,2.46,-.797),2.819,5.08,"ffd492")
	_rod(Vector3(0,2.429,-.802),Vector3(.122,.202,.127),"fbc882","glow",Vector3.ZERO,"ball")
	_prop("@wooden_lantern_01",Vector3(.853,1.616,1.88),.078,.779)
	_box(Vector3(.864,1.601,1.818),Vector3(.283,.045,.355),"ad8751","trim")
	_beam(Vector3(.86,1.343,1.639),Vector3(.86,1.568,1.973),.058,"88694a")
	_light(Vector3(.891,1.841,2.013),1.988,4.14)
	if not g.testing:
		radio=AudioStreamPlayer3D.new()
		radio.stream=load("res://assets/cedar/embers.ogg").duplicate()
		radio.stream.loop=true
		radio.position=Vector3(-2.041,.83,-1.848)
		radio.volume_db=-15.
		radio.unit_size=3.1
		radio.max_distance=13.
		radio.pitch_scale=1.083
		node.add_child(radio)

func step_light():
	var night=1.-smoothstep(5.4,8.7,w.hour)+smoothstep(16.,18.91,w.hour)
	for pair in mains:
		pair[0].light_energy=pair[1]*(.757+.294*night)
	hearth.light_energy=(1.596+.262*night)*(1.+.067*sin(clock*12.74)+.102*cos(clock*6.74)+.032*sin(clock*22.11))

func install_rear():
	if sentries.size()==1:sentries.append(Gun.new(self,Vector3(0,4.894,-3.12),false))

func step(dt,host,distance):
	clock+=dt
	_swing(dt)
	var near=distance<157.
	if not near:
		if close:stop()
		return
	if not close:
		close=true
		steam_out.emitting=true
		for lamp in mains:lamp[0].visible=true
	if radio:
		if distance<12. and not radio.playing:radio.play()
		elif distance>=13. and radio.playing:radio.stop()
	if distance<76.:step_light()
	bucket_water.position.y=.089+.116*host.water
	bucket_water.visible=host.water>.037
	_update_tools(dt,host,distance)
	steam.emitting=(host.pot>0. or host.ready) and distance<16.
	for gun in sentries:gun.step(dt,host,distance)

func stop():
	if radio:radio.stop()
	steam.emitting=false
	drip.visible=false
	steam_out.emitting=false
	for lamp in mains:lamp[0].visible=false
	for gun in sentries:gun.sleep()
	close=false

func destroy():
	stop()
	if is_instance_valid(node):node.queue_free()

func _underpinning():
	# A stepped dry-stone skirt closes the space below the deck. Each bay
	# follows three local height samples; a slatted vent stays above grade.
	for face in 4:
		var basis=Basis(Vector3.UP,face*PI*.5)
		var front=Vector3(0,0,.171)+basis*Vector3(0,0,3.015)
		for side in [-1,1]:
			for i in 3:
				var x=side*(.522+i*1.036)
				var center=front+basis*Vector3(x,0,0)
				var at_a=center-basis.x*.528
				var at_b=center+basis.x*.528
				var depth=-minf(_floor(center.x,center.z),minf(_floor(at_a.x,at_a.z),_floor(at_b.x,at_b.z)))
				if depth<.193:continue
				var h=depth-.097
				var p=center-Vector3.UP*(.239+h*.5)
				_box(p,Vector3(1.053,h,.257),"a69882" if i==1 else "968774","stone",basis.get_euler())
				_box(center+Vector3.DOWN*.336,Vector3(1.072,.147,.332),"a49882","rock",basis.get_euler())
				if depth>1.195:
					for slab in range(1,ceili((depth-.49)/.351)):
						var y=-.384-slab*.347
						if y< -depth+.067:break
						var pad=center+basis*Vector3(.047*sin(3.54*slab+i),y,.133)
						_box(pad,Vector3(.969,.267,.069),"b7a68b" if (slab+i)%2 else "a2927b","rock",basis.get_euler())
				if h<.818 or i!=1:continue
				var vent=center+basis*Vector3(0,-.616,.179)
				_box(vent,Vector3(.577,.391,.031),"3b352e","base",basis.get_euler())
				for s in [-1,1]:
					_box(vent+basis*Vector3(s*.323,0,.013),Vector3(.091,.488,.081),PINE,"beam",basis.get_euler())
					_box(vent+basis*Vector3(0,s*.195,.033),Vector3(.721,.071,.062),"b39270","trim",basis.get_euler())
				for j in range(-2,3):
					_box(vent+basis*Vector3(0,j*.057,.039),Vector3(.57,.04,.047),GREEN,"beam",(basis*Basis(Vector3.RIGHT,-.342)).get_euler())

func _border():
	# Flowers in window troughs in the valleys; a cap of frost at altitude.
	for s in [-1,1]:
		var pivot=Vector3(s*3.082,.784,-1.04 if s>0 else .294)
		var yaw=s*PI*.5
		var frame=Basis(Vector3.UP,yaw)
		var rot=frame.get_euler()
		for end in [-1,1]:
			_box(pivot+frame*Vector3(end*.698,-.031,.061),Vector3(.059,.238,.33),"b08965","trim",rot)
			_box(pivot+frame*Vector3(0,-.031,.058+.144*end),Vector3(1.41,.238,.051),"a17f57","trim",rot)
			_beam(pivot+frame*Vector3(end*.509,-.383,-.134),pivot+frame*Vector3(end*.509,-.051,.202),.066,"825838")
			_box(pivot+frame*Vector3(end*.509,-.035,.233),Vector3(.087,.245,.027),"536053","rust",rot)
		_box(pivot+frame*Vector3(0,-.049,.062),Vector3(1.391,.149,.271),"392a20","base",rot)
		if snowy:
			_box(pivot+frame*Vector3(0,.086,.061),Vector3(1.418,.067,.33),"efeeee","snow",rot)
			_box(pivot+frame*Vector3(0,1.465,-.184),Vector3(1.68,.08,.371),"e7f1f7","snow",rot)
			continue
		for i in 6:
			var x=(i-2.5)*.211
			_prop("@sedge",pivot+frame*Vector3(x,.013,.073+.053*sin(i*1.421)),yaw+i*1.535,Vector3(.971,1.118+.351*sin(i*1.44),.924),23.)
		_prop("@flower_heliophila",pivot+frame*Vector3(0,.033,.11),yaw,Vector3(.525,.869,.237),33.)
		_prop("@flower_gazania",pivot+frame*Vector3(-.084,.043,.124),yaw,Vector3(.726,1.16,.292),29.)
	# A second hooded lamp signals the window on the far side.
	_box(Vector3(1.604,1.489,-3.154),Vector3(.314,.067,.335),"bd8c51","trim")
	_beam(Vector3(1.604,1.253,-3.006),Vector3(1.604,1.478,-3.241),.062,PINE)
	_prop("@wooden_lantern_01",Vector3(1.606,1.529,-3.164),.114,.832)
	_light(Vector3(1.617,1.673,-3.37),1.181,3.567)

# Pivoting leaves and gun mounts can have dozens of identical fasteners.
# Merge only pieces sharing a rigid local transform and a material.
func batch(parent,skip=[]):
	var buckets={}
	for piece in parent.get_children():
		if not piece is MeshInstance3D or piece in skip:continue
		var id=str(piece.mesh.get_instance_id(),"_",piece.material_override.get_instance_id())
		if not buckets.has(id):buckets[id]=[]
		buckets[id].append(piece)
	for items in buckets.values():
		if items.size()<2:continue
		var first=items[0]
		var result=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=first.mesh
		mm.instance_count=items.size()
		result.multimesh=mm
		result.material_override=first.material_override
		result.visibility_range_end=first.visibility_range_end
		result.cast_shadow=first.cast_shadow
		parent.add_child(result)
		for i in items.size():
			mm.set_instance_transform(i,items[i].transform)
			items[i].free()

func _meter():
	# Glazed analogue charge meter, Bakelite switch and insulated feeder cable.
	var p=Vector3(-2.174,.662,2.469)
	_box(p,Vector3(.695,.257,.211),"536259","rust")
	_box(p+Vector3(0,0,.113),Vector3(.653,.208,.027),"222d2b","steel")
	_box(p+Vector3(0,.14,0),Vector3(.723,.039,.243),"726a4e","steel")
	_box(p+Vector3(0,-.14,0),Vector3(.723,.039,.243),"726a4e","steel")
	for s in [-1,1]:
		_box(p+Vector3(.267*s,.117,-.128),Vector3(.052,.056,.22),"574e3f","steel")
		_beam(p+Vector3(.267*s,-.137,-.083),p+Vector3(.267*s,.099,-.327),.045,"65543d","rust")
	var center=p+Vector3(-.197,0,.137)
	_rod(center,Vector3(.184,.021,.184),"9b8961","steel",Vector3(PI*.5,0,0))
	_rod(center+Vector3.BACK*.011,Vector3(.147,.014,.147),"d0c7a4","base",Vector3(PI*.5,0,0))
	for i in range(-4,5):
		var angle=i*.295
		var unit=Vector3(sin(angle),cos(angle),0)
		_box(center+Vector3(0,-.013,.021)+unit*.074,Vector3(.0028,.012,.003), "8a2721" if i< -2 else "443728","base",Vector3(0,0,-angle))
	dial=Node3D.new()
	dial.position=center+Vector3(0,-.029,.024)
	node.add_child(dial)
	k.part(dial,Vector3(0,.039,0),Vector3(.004,.077,.004),k.uniform("6b1510"))
	_rod(center+Vector3(0,-.028,.028),Vector3(.014,.009,.014),IRON,"steel",Vector3(PI*.5,0,0))
	k.label3("哨 戒",p+Vector3(.011,.032,.129),.048,"bdc3af",0,false)
	relay=[k.uniform("253230"),k.uniform("a4e7b3",.11,.21,1.83),k.uniform("ffbb63",.21,.31,1.72)]
	for i in 6:
		meter.append(k.part(node,p+Vector3(-.078+.036*i,-.044,.129),Vector3(.024,.022,.009),relay[0]))
	_rod(p+Vector3(.213,.0,.131),Vector3(.113,.044,.113),"837961","steel",Vector3(PI*.5,0,0))
	lever=Node3D.new()
	node.add_child(lever)
	lever.position=p+Vector3(.213,.0,.145)
	k.part(lever,Vector3(0,0,.036),Vector3(.021,.086,.021),metal,"pipe",Vector3(PI*.5,0,0))
	k.part(lever,Vector3(0,0,.087),Vector3(.038,.041,.055),k.uniform("953823",.433,.33),"ball")
	var battery=Vector3(-1.687,.418,2.143)
	_box(battery,Vector3(.474,.207,.29),"333a41","rust")
	_box(battery+Vector3.UP*.103,Vector3(.493,.038,.303),"313337","steel")
	for s in [-1,1]:
		_rod(battery+Vector3(s*.127,.131,.057),Vector3(.033,.048,.033),"a36438" if s<0 else "73746c","steel")
		_beam(battery+Vector3(s*.127,.147,.057),battery+Vector3(0,.125,.067),.015,"312a28","base","pipe")
	for i in 10:
		var a=i*.1
		var b=(i+1)*.1
		_beam(p+Vector3(.122+.368*a,-.119-.294*sin(a*PI),.036-.294*a),p+Vector3(.122+.368*b,-.119-.294*sin(b*PI),.036-.294*b),.018,"383837","base","pipe")
	for h in [.224,.535,1.198,1.445,2.161]:
		_box(Vector3(-2.64,h,1.759),Vector3(.086,.052,.07),"b89e68","rust")
	_rod(Vector3(-2.64,1.216,1.752),Vector3(.039,2.362,.039),"4a4c42","steel")
	drip=k.part(node,Vector3(2.927,.507,3.163),Vector3(.014,.396,.014),k.uniform("7aa5af",.417,.161),"round")
	drip.cast_shadow=0
	drip.visible=false

func _update_tools(dt,host,distance):
	if distance>27.:
		drip.visible=false
		return
	indoor_pressure=move_toward(indoor_pressure,host.charge,dt*2.356)
	dial.rotation.z=1.099-indoor_pressure*2.198
	lever.rotation.x=move_toward(lever.rotation.x,-.674 if host.powered else .674,dt*6.)
	var lit=relay[1] if host.powered and host.charge>.217 else relay[2]
	for i in meter.size():
		var mat=lit if i<ceili(indoor_pressure*6.) else relay[0]
		if meter[i].material_override!=mat:meter[i].material_override=mat
	tea.visible=host.ready
	steam.position=Vector3(-2.257,1.242,-2.051) if host.ready else Vector3(-1.856,1.363,-2.158)
	var weather=w.weather.front(origin,w.weather.now())*(1.-w.weather.snow(origin))
	drip.visible=weather>.26
	if drip.visible:
		var h=.697-bucket_water.position.y
		drip.position.y=.695-h*.5
		drip.scale.y=h
		drip.scale.x=(.015+.003*sin(clock*31.))*weather
		drip.scale.z=drip.scale.x
