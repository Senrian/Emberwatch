extends RefCounted

# Walkable timber galleries follow the inside of three walls. The fourth
# is left to the settlement's independently purchased observatory.
const HIGH=3.544
const TOWER=5.047
const WALK=31.416
const STAIR=23.525
const START=21.857
const FINISH=29.534
const NORTH=-24.908
const SOUTH=24.908
const TOWER_EDGE=28.22
const GATE=5.797
const POST="7c5941"
const BROWN="a7825b"
const PALE="ccaf85"
const SNOW="e3edf1"
const IRON="435057"
const VERDIGRIS="455e58"
const AMBER="d6a86a"
const RED="8a4935"
var root
var k
var lights=[]
var flags=[]
var lantern
var cloth
var dark_cloth
var lamp_mat
var glass
var gate
var g
var hoists=[]
var last_lift=-1.
var signal_nodes=[]
var signal_state=-1
var marker=[]
var rng=RandomNumberGenerator.new()

func _init(owner):
	root=owner.root
	rng.seed=847032
	k=preload("res://scripts/kit.gd").new(root)
	k.mats=owner.w.hearth.k.mats.duplicate()
	k.region=193
	_materials()
	gate=owner.w.hearth.gate
	g=owner.g
	for existing in owner.w.root.get_children():
		if not existing is Node3D:continue
		var q=existing.position-root.position
		if absf(absf(q.x)-3.2)<.012 and absf(q.y-3.02)<.012 and absf(q.z-32.95)<.012:
			_glass(existing)
	_gatehouse()
	_drifts()
	for s in [-1,1]:
		_side(s)
		_south(s)
		_stair(s)
		_corner(s,1)
		_corner(s,-1)
	for loc in owner.POSTS:_perch(loc)
	k.flush()
	for item in root.get_children():
		if item is MultiMeshInstance3D:item.visibility_range_end=246.

func _materials():
	# Weathered planking and the slate material already used in the north.
	for row in [["silver","bastion/medieval_wood",2.192],["slates","bastion/roof_slates_03",2.48]]:
		var mat=k.mat(row[0],row[1],row[2])
		mat.normal_enabled=true
		mat.normal_texture=load("res://assets/"+row[1]+"_nor_gl.jpg")
		mat.normal_scale=.83
	lantern=ShaderMaterial.new()
	lantern.shader=preload("res://scripts/wayhouse_lantern.gdshader")
	lantern.set_shader_parameter("chandelier",false)
	lamp_mat=k.uniform("ffbb61",.055,.19,2.138)
	glass=k.uniform("8abbb22a",.186,.21,0.,true)
	cloth=ShaderMaterial.new()
	cloth.shader=preload("res://scripts/watchwall_banner.gdshader")
	cloth.set_shader_parameter("color",Color("83513e"))
	dark_cloth=cloth.duplicate()
	dark_cloth.set_shader_parameter("color",Color("29535a"))

func _box(p,size,tint,mat="timber",rot=Vector3.ZERO):
	k.b(p,size,tint,mat,"box",rot)

func _round(p,size,tint,mat="steel",rot=Vector3.ZERO,kind="pipe"):
	k.b(p,size,tint,mat,kind,rot)

func _basis(dir:Vector3):
	var f=dir.normalized()
	var r=Vector3.UP.cross(f).normalized()
	return Basis(r,f.cross(r),f)

func _beam(a:Vector3,b:Vector3,width,tint,mat="silver",thick=.0,shape="box"):
	var up=(b-a).normalized()
	var side=up.cross(Vector3.FORWARD if absf(up.z)<.91 else Vector3.UP).normalized()
	var basis=Basis(side,up,side.cross(up))
	k.b((a+b)*.5,Vector3(width,a.distance_to(b)+.01,thick if thick>0. else width),tint,mat,shape,basis.get_euler())

func _model(id,p,rot=.0,s=1.,range_m=58.):
	return k.model(id,p,rot,Vector3.ONE*s if typeof(s)!=TYPE_VECTOR3 else s,range_m)

func lamp(p:Vector3,rot:float,s:float,watts:float,radius=4.7):
	_glass(_model("@wooden_lantern_01",p,rot,s,112.))
	if watts<=0.:return
	var light=k.lamp(p+Vector3.UP*(.194*s),"ffb56d",watts,radius)
	light.light_specular=.41
	light.distance_fade_begin=32.
	light.distance_fade_length=13.
	lights.append([light,watts,lights.size()*1.773])

func _glass(model):
	for child in model.find_children("*","MeshInstance3D",true,false):
		for i in child.mesh.get_surface_count():
			var m=child.mesh.surface_get_material(i)
			if m and (m.resource_name.ends_with("_glass") or i==1):
				child.set_surface_override_material(i,lantern)

func _flag(p:Vector3,yaw:float,size:Vector2,wine:bool):
	var mesh=QuadMesh.new()
	mesh.size=size
	mesh.subdivide_width=12
	mesh.subdivide_depth=22
	mesh.material=cloth if wine else dark_cloth
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.position=p-Vector3.UP*(size.y*.5)
	n.rotation.y=yaw
	n.visibility_range_end=123.
	n.extra_cull_margin=.455
	root.add_child(n)
	flags.append(n)
	var r=Basis(Vector3.UP,yaw).x
	for i in 7:
		var q=p+r*(size.x*(i/6.-.5)*.94)
		_round(q+Vector3.UP*.007,Vector3(.024,.091,.024),"b3a686","steel")
	_beam(p-r*(size.x*.56),p+r*(size.x*.56),.059,"bb9e70","trim",.059,"pipe")
	for s in [-1,1]:
		_round(p+r*s*(size.x*.586),Vector3(.089,.09,.089),AMBER,"steel",Vector3.ZERO,"ball")

# Plank faces and stairs remain separate from the continuous walkable
# ramps. The upper faces match, so the capsule never catches a riser.
func _floor(a:Vector3,b:Vector3,width:float,stairs=false):
	var basis=_basis(b-a)
	var flat=Vector3(b.x-a.x,0.,b.z-a.z)
	var rot=Vector3(0,atan2(flat.x,flat.z),0)
	var length=a.distance_to(b)
	var count=maxi(1,ceili(absf(a.y-b.y)/.151) if stairs else ceili(length/.254))
	var pitch=flat.length()/count
	var middle=(a+b)*.5
	k.solid(middle-basis.y*.096,Vector3(width,.192,length+.048),null,basis.get_euler())
	for j in count:
		var p=a.lerp(b,(j+.5)/count)
		var tint=["be9671","cba580","bc9068","b6845c","c89769"][rng.randi()%5]
		var w=width+rng.randf_range(.0,.027)
		var height=.131 if stairs else .087
		_box(p-Vector3.UP*height*.5,Vector3(w,height,pitch-.006),tint,"timber",rot)
		if stairs:
			var nose=p+flat.normalized()*(-pitch*.431 if a.y<b.y else pitch*.431)
			_box(nose+Vector3.UP*.004,Vector3(width-.094,.017,.038),IRON,"rust",rot)
			_box(p-Vector3.UP*.117,Vector3(width-.048,.175,pitch*.93),"77543d","boards",rot)
		if j%2==0:
			for d in [-1.,1.]:
				var fastener=p+basis.x*(width*.43*d)
				_round(fastener,Vector3(.023,.006,.023),"69594c")
	_snowline(a,b,width,stairs)
	for i in [-1.,0.,1.]:
		var off=basis.x*(width*.418*i)
		_box(middle+off-basis.y*.194,Vector3(.181,.244,length+.028),POST,"silver",basis.get_euler())
		if i!=0.:
			_box(middle+off-basis.y*.148,Vector3(.22,.064,length+.029),AMBER,"trim",basis.get_euler())

func _handrail(a:Vector3,b:Vector3,cross=false):
	var length=a.distance_to(b)
	if length<.08:return
	var frame=_basis(b-a)
	var count=ceili(length/2.413)
	var rot=frame.get_euler()
	var center=(a+b)*.5
	var height=1.152
	k.solid(center+Vector3.UP*.607,Vector3(.156,1.245,length+.133),null,rot)
	for row in [[.201,.082,POST,"silver"],[.635,.057,VERDIGRIS,"steel"],[1.102,.133,BROWN,"trim"]]:
		var width=row[1]
		_box(center+Vector3.UP*row[0],Vector3(width,width,length+.135),row[2],row[3],rot)
	_box(center+Vector3.UP*1.179,Vector3(.127,.056,length+.156),SNOW,"frost",rot)
	for j in range(count+1):
		var p=a.lerp(b,float(j)/count)
		_box(p+Vector3.UP*.56,Vector3(.139,height+.25,.15),POST,"silver",rot*Vector3(0,1,0))
		_box(p+Vector3.UP*1.18,Vector3(.189,.095,.19),VERDIGRIS,"rust",Vector3(0,rot.y,0))
		_box(p+Vector3.UP*1.241,Vector3(.207,.063,.203),SNOW,"frost",Vector3(0,rot.y,0))
		if j==count or not cross:continue
		var next=a.lerp(b,float(j+1)/count)
		for s in [-1.,1.]:
			var h=Vector3.UP*(.408*s)
			_beam(p+Vector3.UP*.653+h+frame.x*(s*.035),next+Vector3.UP*.653-h+frame.x*(s*.035),.064,BROWN,"boards")
		_beam((next+p)*.5+Vector3.UP*.655-frame.x*.091,(next+p)*.5+Vector3.UP*.655+frame.x*.091,.062,AMBER,"rust",.063,"pipe")

func _bent(p:Vector3,along:Vector3,normal:Vector3,span:float,brace=1.):
	# Snow boots and an iron shoe keep the posts above wet ground.
	var foot=Vector3(p.x,0,p.z)
	var h=p.y
	_box(foot+Vector3.UP*.188,Vector3(.437,.416,.438),"a79e87","block")
	_box(foot+Vector3.UP*.453,Vector3(.341,.133,.347),IRON,"rust")
	_box(foot+Vector3.UP*(.196+h*.5),Vector3(.253,h-.373,.247),"845839","silver")
	for y in [.692,h-.622]:_box(foot+Vector3.UP*y,Vector3(.281,.106,.278),VERDIGRIS,"rust")
	for s in [-1,1]:
		_beam(p-Vector3.UP*1.311,p+along*s*brace-Vector3.UP*.242,.144,BROWN)
	_beam(p-Vector3.UP*1.46,p+normal*1.367-Vector3.UP*.297,.168,"876340")
	_beam(p-Vector3.UP*.274,p+normal*span-Vector3.UP*.274,.215,"93613d")
	_box(p-Vector3.UP*.383,Vector3(.341,.302,.359),"b49164","trim")


	k.solid(foot+Vector3.UP*(h-.12)*.5,Vector3(.292,h-.12,.291))

func _side(s):
	var p=Vector3(s*WALK,HIGH,NORTH)
	var end=Vector3(s*WALK,HIGH,SOUTH)
	_floor(p,end,3.761)
	_handrail(Vector3(29.591*s,HIGH,NORTH),Vector3(29.591*s,HIGH,22.315),true)
	_handrail(Vector3(33.218*s,HIGH,NORTH),Vector3(33.218*s,HIGH,SOUTH))
	for j in 13:
		var z=lerpf(NORTH,SOUTH,j/12.)
		var support=Vector3(s*29.813,HIGH,z)
		_bent(support,Vector3.BACK,Vector3.RIGHT*s,3.471,.842 if j in [0,12] else 1.198)
		if j in [2,5,8,10]:
			var post=support-Vector3.RIGHT*s*.037
			_box(post+Vector3.UP*1.414,Vector3(.18,.259,.18),IRON,"rust")
			_box(post+Vector3.UP*1.58,Vector3(.337,.092,.337),PALE,"trim")
			lamp(post+Vector3.UP*1.627,s*.42,1.085,1.72,5.1)
			_box(post+Vector3.UP*.659,Vector3(.171,1.382,.164),BROWN,"silver")
	for d in [-1,1]:
		var ramp=Vector3(30.881*s,HIGH,d*SOUTH)
		var top=Vector3(ramp.x,TOWER,d*TOWER_EDGE)
		_floor(ramp,top,2.685,true)
		for edge in [29.591,32.18]:
			_handrail(Vector3(edge*s,HIGH,ramp.z),Vector3(edge*s,TOWER,top.z))
		_handrail(Vector3(s*32.18,HIGH,ramp.z),Vector3(33.218*s,HIGH,ramp.z))
		# Loads are carried by a second diagonal strut into the tower.
		_beam(Vector3(30.88*s,1.873,d*27.988),Vector3(30.88*s,3.329,d*24.921),.234,BROWN)
		_box(Vector3(31.341*s,2.727,d*25.61),Vector3(3.157,.191,.226),POST,"silver")
	# Narrow flags decorate the outside of every fortified face.
	for z in [-14.23,14.23]:
		_flag(Vector3(34.613*s,4.21,z),PI*.5*s,Vector2(1.012,2.182),s*signf(z)>0.)
	# One sheltered writing desk on each wall, clear of the patrol lane.
	var shelf=Vector3(s*30.027,HIGH,-1.392*s)
	_model("wooden_table_02",shelf,s*PI*.5,Vector3(1.339,1.,.941))
	k.solid(shelf+Vector3.UP*.401,Vector3(.684,.802,1.524))
	_model("+binder_notebook",shelf+Vector3(0,.807,.097*s),s*1.37,.73)
	_model("+seadogs_compass",shelf+Vector3(-.086*s,.807,.51*s),s*1.923,1.11)
	_model("+pot_enamel_01",shelf+Vector3(-.016*s,.806,-.505*s),s*1.24,.874)
	_model("+wooden_stool_01",shelf+Vector3(.572*s,-.007,.117),s*.54,1.035)
	k.solid(shelf+Vector3(.572*s,.229,.117),Vector3(.419,.458,.422))

func _south(s):
	var mid=Vector3(s*GATE,HIGH,WALK)
	var out=Vector3(s*SOUTH,HIGH,WALK)
	_floor(mid,out,3.763)
	_handrail(Vector3(s*GATE,HIGH,29.593),Vector3(s*SOUTH,HIGH,29.593),true)
	_handrail(Vector3(s*GATE,HIGH,33.218),Vector3(s*SOUTH,HIGH,33.218))
	_handrail(Vector3(s*GATE,HIGH,29.593),Vector3(s*GATE,HIGH,33.218))
	_handrail(Vector3(s*SOUTH,HIGH,32.18),Vector3(s*SOUTH,HIGH,33.218))
	var a=Vector3(s*SOUTH,HIGH,30.881)
	var b=Vector3(s*TOWER_EDGE,TOWER,30.881)
	_floor(a,b,2.687,true)
	for z in [29.593,32.18]:_handrail(Vector3(a.x,HIGH,z),Vector3(b.x,TOWER,z))
	for j in 6:
		var p=Vector3(s*lerpf(GATE+.028,SOUTH-.029,j/5.),HIGH,29.803)
		_bent(p,Vector3.RIGHT*s,Vector3.BACK,3.34,1.019)
		if j==0 or j==3:
			_box(p+Vector3.UP*.663,Vector3(.177,1.337,.17),BROWN,"silver")
			_box(p+Vector3.UP*1.368,Vector3(.331,.069,.317),AMBER,"trim")
			lamp(p+Vector3.UP*1.403,.087*s,1.076,1.992,5.)
	var brace=Vector3(7.713*s,HIGH+.023,30.112)
	_model("@wooden_military_crate",brace,-.03*s,.976)
	_model("@wooden_military_crate",brace+Vector3(.069,.449,0),.044*s,.838)
	_model("+metal_toolbox",brace+Vector3(.173*s,.839,.045),.19*s,1.08)
	k.solid(brace+Vector3.UP*.5,Vector3(1.174,1.013,.523))
	_flag(Vector3(s*13.32,4.23,34.601),.0,Vector2(1.115,2.405),true)
	_flag(Vector3(s*23.96,4.196,34.598),.0,Vector2(.934,1.889),false)

func _stair(s):
	var a=Vector3(START*s,-.047,STAIR)
	var b=Vector3(FINISH*s,HIGH,STAIR)
	_floor(a,b,2.345,true)
	for edge in [-1.,1.]:
		var shift=Vector3.BACK*(edge*1.107)
		_handrail(a+shift,b+shift)
		for j in [1,2,3]:
			var p=a.lerp(b,j*.25)+shift
			_box(Vector3(p.x,p.y*.5,p.z),Vector3(.174,p.y,.177),POST,"silver")
			_box(Vector3(p.x,.167,p.z),Vector3(.297,.341,.294),"b6ada1","block")
			k.solid(Vector3(p.x,p.y*.5,p.z),Vector3(.19,p.y,.196))
		var head=a+shift+Vector3.UP*1.343
		_box(head-Vector3.UP*.091,Vector3(.15,.232,.15),POST,"silver")
		_box(head+Vector3.UP*.044,Vector3(.275,.081,.269),AMBER,"trim")
		lamp(head+Vector3.UP*.083,.155*s,1.041,1.623 if edge>0. else .0,4.51)
	# Cross-bracing under the lower flight; the sides are closed, the rear
	# is tall enough for a person to shelter beneath the landing.
	for j in 2:
		var off=Vector3.BACK*1.121*(2*j-1)
		for d in [1,2]:
			var foot=a.lerp(b,d*.25)+off
			var last=a.lerp(b,(d+1)*.25)+off
			_beam(Vector3(foot.x,.241,foot.z),last-Vector3.UP*.166,.123,BROWN)
		var brace=a.lerp(b,.73)+off
		_box(Vector3(brace.x,.574,brace.z),Vector3(4.163,.183,.142),BROWN,"trim")
	var sign=a+Vector3(1.036*s,1.654,-1.162)
	_box(sign,Vector3(1.43,.325,.091),VERDIGRIS,"silver")
	_box(sign+Vector3.UP*.188,Vector3(1.541,.092,.123),SNOW,"frost")
	k.label3("东  墙  巡  廊" if s==1 else "西  墙  巡  廊",sign+Vector3.FORWARD*.049,.158,"fde4ab",PI,false)
	for d in [-1.,1.]:
		_rod_cap(sign+Vector3(.654*d,.0,-.052))

func _rod_cap(at):
	_round(at,Vector3(.027,.039,.027),AMBER,"steel",Vector3(PI*.5,0,0))

func _corner(s,d):
	var c=Vector3(s*30.4,TOWER,d*30.4)
	_box(c-Vector3.UP*.032,Vector3(4.411,.064,4.409),"bd956b","boards")
	# The original tower cap is solid at 5 m. Keep the angled route round
	# the watchman clear and give the open platform a waist-high rail.
	k.solid(c-Vector3.UP*.041,Vector3(4.394,.082,4.394))
	_handrail(Vector3(s*32.486,TOWER,d*28.267),Vector3(s*32.486,TOWER,d*32.466),true)
	_handrail(Vector3(s*28.27,TOWER,d*32.486),Vector3(s*32.483,TOWER,d*32.486),true)
	_handrail(Vector3(s*28.294,TOWER,d*28.269),Vector3(s*29.571,TOWER,d*28.269))
	if d<0:
		_handrail(Vector3(s*28.281,TOWER,d*28.269),Vector3(s*28.281,TOWER,d*32.482),true)
		_flag(Vector3(s*23.172,4.219,-34.619),PI,Vector2(.932,1.852),false)
	else:
		_handrail(Vector3(s*28.273,TOWER,28.313),Vector3(s*28.273,TOWER,29.589))
	for x in [-1.,1.]:
		var start=c+Vector3(2.062*x,1.618,-2.08)
		for j in 2:
			var p=start+Vector3(0,0,j*4.153)
			_box(p+Vector3.UP*.229,Vector3(.298,.093,.296),IRON,"rust")
			_beam(p+Vector3.UP*.033,p+Vector3(-x*.643,.789,0),.131,PALE)
			_beam(p,p+Vector3(0,.783,.612*(1-j*2)),.137,BROWN)
		_box(c+Vector3(x*2.077,2.351,0),Vector3(.182,.201,4.861),POST,"silver")
	# Numbered boards, relief supplies and an oil lamp on the parapet.
	var plaque=c+Vector3(.0,.658,2.163*d)
	_box(plaque,Vector3(1.153,.439,.077),VERDIGRIS,"timber")
	var name=("东" if s==1 else "西")+("南" if d==1 else "北")+" 哨"
	k.label3(name,plaque+Vector3(0,0,d*.045),.197,"ffdf98",0. if d==1 else PI,false)
	var storage=c+Vector3(.955*s,.021,1.572*d)
	_model("@wooden_military_crate",storage,.012*s,.838)
	_model("@wooden_military_crate",storage+Vector3(.042,.386,0),-.048*s,.773)
	k.solid(storage+Vector3.UP*.42,Vector3(1.098,.82,.523))
	_model("+wicker_basket_01",storage+Vector3(-.156*s,.747,0),.126,.987)
	lamp(storage+Vector3(.312*s,.747,0),1.053,.834,.0)


func _perch(site):
	var p:Vector3=site[0]
	var angle:float=site[1]
	var frame=Basis(Vector3.UP,angle)
	var rot=frame.get_euler()
	var corner=absf(angle)>PI*.895
	# Cantilevered bases place the optical axis outboard of the stone and
	# timber wall, so the barrel cannot end up aiming through the parapet.
	_box(p+frame*Vector3(0,-.17,-.175),Vector3(2.258,.231,2.726),POST,"silver",rot)
	_box(p+frame*Vector3(0,-.041,-.187),Vector3(2.328,.084,2.782),"878e83","rust",rot)
	_box(p+frame*Vector3(0,-.196,1.176),Vector3(2.378,.251,.102),VERDIGRIS,"rust",rot)
	_box(p+frame*Vector3(0,-.066,1.203),Vector3(2.412,.064,.137),SNOW,"frost",rot)
	for s in [-1.,1.]:
		_beam(p+frame*Vector3(s*.767,-1.89,-.26),p+frame*Vector3(s*.767,-.227,.929),.161,POST)
		_box(p+frame*Vector3(s*.767,-1.079,-.222),Vector3(.239,2.036,.238),BROWN,"silver",rot)
		for y in [-1.78,-1.56,-.639]:
			_box(p+frame*Vector3(s*.767,y,-.217),Vector3(.269,.101,.254),IRON,"rust",rot)
		_box(p+frame*Vector3(s*.842,.012,-.03),Vector3(.234,.083,2.429),SNOW,"frost",rot)
	for j in 12:
		var a=j*PI/6.
		var offset=Vector3(.477*cos(a),.063,.477*sin(a))
		_round(p+offset,Vector3(.058,.112,.058),AMBER,"steel")
	_round(p+Vector3.UP*.055,Vector3(1.142,.111,1.143),"484e51","rust",Vector3.ZERO,"round")
	_round(p+Vector3.UP*.17,Vector3(.615,.213,.615),"797c71","steel",Vector3.ZERO,"round")
	_round(p+Vector3.UP*.267,Vector3(.71,.044,.71),VERDIGRIS,"rust",Vector3.ZERO,"round")
	if corner:
		# Roofed towers already shelter the two northern operators.
		for s in [-1.,1.]:
			_beam(p+frame*Vector3(s*.933,-.048,-.884),p+frame*Vector3(s*.933,-.094,-2.192),.15,POST)
		return
	# Sloping hood, exposed joists and a brass-framed enamel number plate.
	var center=p+frame*Vector3(0,1.962,-3.416)
	var pitch=frame*Basis(Vector3.RIGHT,.116)
	_box(center,Vector3(5.029,.222,4.952),"9b7959","silver",pitch.get_euler())
	k.solid(center,Vector3(5.044,.243,4.96),null,pitch.get_euler())
	_box(center+pitch.y*.142,Vector3(5.131,.131,5.027),"919491","slates",pitch.get_euler())
	_box(center+pitch.y*.27,Vector3(5.143,.152,5.069),SNOW,"frost",pitch.get_euler())
	for i in range(-3,4):
		var q=center+pitch.x*(i*.769)-pitch.y*.163
		_box(q,Vector3(.153,.154,5.137),"98724c","trim",pitch.get_euler())
	for s in [-1.,1.]:
		var a=p+frame*Vector3(s*2.223,HIGH-p.y,-4.826)
		var b=p+frame*Vector3(s*2.223,HIGH-p.y,-1.419)
		for pos in [a,b]:
			var h=3.249 if pos==a else 2.843
			_box(pos+Vector3.UP*(h*.5),Vector3(.175,h,.169),POST,"silver",rot)
			k.solid(pos+Vector3.UP*(h*.5),Vector3(.183,h,.182),null,rot)
			for y in [.19,1.018,h-.343]:
				_box(pos+Vector3.UP*y,Vector3(.206,.085,.199),VERDIGRIS,"rust",rot)
			_beam(pos+Vector3.UP*(h-.703),pos+Vector3.UP*(h-.093)-frame.x*s*.635,.134,BROWN)
			_beam(pos+Vector3.UP*(h-.828),pos+Vector3.UP*(h-.135)+frame.z*(.683 if pos==a else -.683),.109,BROWN)
		_box(center+pitch.x*(s*2.49)-pitch.y*.056,Vector3(.189,.214,5.122),VERDIGRIS,"silver",pitch.get_euler())
	_box(p+frame*Vector3(0,2.197,-5.905),Vector3(5.12,.193,.145),BROWN,"silver",rot)
	var label=p+frame*Vector3(0,2.086,-5.994)
	_box(label,Vector3(1.794,.309,.082),VERDIGRIS,"silver",rot)
	k.label3(site[2],label-frame.z*.047,.161,"ebdcab",angle+PI,false)
	# Pinned frost and hanging icicles below the lee edge.
	for j in 13:
		var len=rng.randf_range(.092,.334)
		_round(p+frame*Vector3(j*.372-2.199,1.718-len*.5,-.887),Vector3(.052,len,.044),"d5e7ed","glass",Vector3(PI,0,0),"cone")
	var lamp_at=p+frame*Vector3(1.641,1.284,-4.947)
	_beam(lamp_at+Vector3.UP*.428,lamp_at+Vector3.UP*.832,.022,IRON,"steel",.022,"pipe")
	lamp(lamp_at,angle+.459,.911,1.829,5.99)
	_box(lamp_at-Vector3.UP*.032,Vector3(.247,.038,.23),BROWN,"trim",rot)
	_beam(lamp_at-Vector3.UP*.037,lamp_at-Vector3.UP*.037+frame.x*.656,.052,IRON,"steel")

func light_step(daylight:float,clock:float,wind:float):
	_signal()
	for rec in lights:
		rec[0].light_energy=rec[1]*(.237+.816*(1.-daylight))*(1.+.041*sin(rec[2]+clock*8.944))
	for mat in [cloth,dark_cloth]:mat.set_shader_parameter("wind",.44+.57*wind)

# Windswept ridges of powder gather against the rail, fading towards
# footsteps in the middle. Both edges are packed into a single mesh.
func _snowline(a:Vector3,b:Vector3,width:float,stairs:bool):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(k.mats.frost)
	var basis=_basis(b-a)
	var count=maxi(5,ceili(a.distance_to(b)/.257))
	var span=.144 if stairs else .209
	var index=0
	for s in [-1.,1.]:
		var drift=rng.randf()*TAU
		for j in range(count+1):
			var p=a.lerp(b,float(j)/count)
			var mix_a=.556+.231*sin(drift+j*.29)+.142*cos(.645*j)+.07*rng.randf()
			var dep=.016+.088*mix_a
			for v in [0.,.41,.677,1.]:
				var spread=(.6+mix_a)*span*v
				var rise=dep*(1.-smoothstep(.24,1.,v))-.006
				var pt=p+basis.x*s*(width*.5-spread)+Vector3.UP*rise
				surface.set_color(Color("dce5f0").lerp(Color("a7b6c6"),v*.45))
				surface.set_normal((basis.y-s*basis.x*v*.29).normalized())
				surface.set_uv(Vector2(j*.167,v))
				surface.add_vertex(pt)
			if j>0:
				for h in 3:
					var i=index-4+h
					var keys=[i,i+4,i+1,i+1,i+4,i+5] if s>0. else [i,i+1,i+4,i+1,i+5,i+4]
					for n in keys:surface.add_index(n)
			index+=4
	var mesh=MeshInstance3D.new()
	mesh.mesh=surface.commit()
	mesh.visibility_range_end=71.
	root.add_child(mesh)

func _gatehouse():
	# The sliding portcullis rises to 9.26 metres. A real machinery house
	# conceals the lifted gate while leaving the original inscription clear.
	var c=Vector3(0.,0.,34.)
	var ink="394b49"
	var pine="ae8054"
	var raw="886044"
	var brass="b48b55"
	_box(c+Vector3.UP*7.443,Vector3(7.517,3.908,3.376),raw,"timber")
	for side in [-1.,1.]:
		k.solid(c+Vector3(0,7.443,1.566*side),Vector3(7.523,3.876,.211))
		k.solid(c+Vector3(3.462*side,7.443,.0),Vector3(.536,3.876,2.861))
	_box(c+Vector3.UP*5.659,Vector3(8.241,.308,3.834),POST,"silver")
	_box(c+Vector3.UP*5.811,Vector3(8.424,.097,3.918),SNOW,"frost")
	_box(c+Vector3.UP*9.34,Vector3(8.449,.285,3.937),ink,"silver")
	_box(c+Vector3.UP*10.423,Vector3(8.997,.138,.307),POST,"trim")
	_round(c+Vector3.UP*10.563,Vector3(.217,9.094,.241),SNOW,"frost",Vector3(0,0,PI*.5),"round")
	for s in [-1.,1.]:
		var post=c+Vector3(s*3.268,0,0)
		_box(post+Vector3.UP*2.442,Vector3(.759,4.784,1.836),raw,"silver")
		_box(post+Vector3(.241*s,.393,.0),Vector3(1.126,.831,2.133),"aea696","block")
		_box(post+Vector3(.235*s,.814,0.),Vector3(1.224,.179,2.233),ink,"rust")
		for y in [1.187,3.627,4.229]:
			_box(post+Vector3.UP*y,Vector3(.871,.142,1.983),ink,"rust")
		for face in [-1.,1.]:
			_box(post+Vector3(0,2.51,.977*face),Vector3(.228,3.231,.155),pine,"trim")
			var pier=post+Vector3(0,0,1.148*face)
			_beam(pier+Vector3.UP*3.866,pier+Vector3(-.747*s,5.566,.672*face),.222,BROWN)
			_beam(pier+Vector3.UP*3.836,pier+Vector3(.582*s,5.597,.672*face),.207,raw)
			# The original inward lanterns already sit at y=3.02.
			var foot=2.748 if face>0. else 3.02
			_box(pier+Vector3.UP*(foot-.068),Vector3(.51,.128,.504),raw,"silver")
			if face>0.:lamp(pier+Vector3.UP*foot,.078*s,1.3,2.251,5.67)
			_box(pier+Vector3.UP*(foot+.731),Vector3(.539,.108,.569),ink,"rust")
			_box(pier+Vector3.UP*(foot+.812),Vector3(.573,.073,.591),SNOW,"frost")
			# Gate state is shown to arrivals on both sides.
			var panel=pier+Vector3(0,2.223,face*.067)
			_box(panel,Vector3(.339,.381,.169),ink,"rust")
			_round(panel+Vector3(0,0,.093*face),Vector3(.286,.041,.286),brass,"steel",Vector3(PI*.5,0,0),"round")
			var disc=k.part(root,panel+Vector3(0,0,.119*face),Vector3(.201,.046,.201),lamp_mat,"round",Vector3(PI*.5,0,0))
			disc.cast_shadow=0
			signal_nodes.append(disc)
			for bolt in [-1.,1.]:
				_round(pier+Vector3(.28*bolt,1.193,face*.018),Vector3(.049,.051,.053),brass,"steel",Vector3(PI*.5,0,0))
		_hoist(s)
		# Diagonal reinforcements ride the existing moving gate.
		var green=k.uniform("4a5146",.468,.691)
		var copper=k.uniform("926837",.43,.44)
		for d in [-1.,1.]:
			for j in 2:
				var y=1.245+1.854*j
				k.part(gate,Vector3(1.387*s,y,.175*d),Vector3(.163,3.226,.058),green,"box",Vector3(0,0,(.989 if j==0 else -.989)*s))
			k.part(gate,Vector3(2.481*s,2.224,.192*d),Vector3(.136,4.374,.062),green)
			for h in [.319,2.277,4.144]:
				k.part(gate,Vector3(2.483*s,h,.246*d),Vector3(.119,.056,.119),copper,"pipe",Vector3(PI*.5,0,0))
		var roof=c+Vector3(0,9.835,1.266*s)
		var pitch=Basis(Vector3.RIGHT,.472*s)
		_box(roof,Vector3(8.899,.226,2.828),BROWN,"silver",pitch.get_euler())
		_box(roof+pitch.y*.138,Vector3(9.039,.147,2.866),"9b9687","slates",pitch.get_euler())
		_box(roof+pitch.y*.259,Vector3(9.093,.159,2.915),SNOW,"frost",pitch.get_euler())
		_box(c+Vector3(0,9.158,2.535*s),Vector3(9.102,.281,.149),ink,"silver")
		_box(c+Vector3(0,9.269,2.612*s),Vector3(9.155,.074,.123),brass,"trim")
		for j in range(-7,8):
			_box(roof+Vector3(j*.612,-.208,0),Vector3(.142,.203,2.896),BROWN,"silver",pitch.get_euler())
			var fall=rng.randf_range(.128,.456)
			_round(c+Vector3(j*.58,9.118-fall*.5,2.629*s),Vector3(.077,fall,.069),"c4d5dd","glass",Vector3(PI,0,0),"cone")
		# Broad cheeks and a weatherproof timber gable.
		for j in 5:
			var h=9.523+j*.181
			var depth=maxf(.213,(10.475-h)*3.761)
			_box(c+Vector3(3.618*s,h,0),Vector3(.222,.185,depth),pine,"timber")
		for side in [-1,1]:
			_box(c+Vector3(3.746*s,7.566,1.477*side),Vector3(.233,3.475,.213),POST,"silver")
			_beam(c+Vector3(3.776*s,6.145,1.448*side),c+Vector3(3.776*s,7.633,0),.157,BROWN)
		_box(c+Vector3(3.765*s,7.611,0),Vector3(.17,3.412,.191),raw,"trim")
	# An amber slit gallery, timber muntins and transfer-wheel shutters.
	for face in [-1.,1.]:
		var ref=c+Vector3(0,0,face*1.728)
		for y in [6.061,7.097,8.706]:
			_box(ref+Vector3.UP*y,Vector3(7.621,.157,.214),POST,"silver")
			_box(ref+Vector3(0,y+.096,face*.141),Vector3(7.763,.067,.112),SNOW,"frost")
		for j in range(-2,3):
			var p=ref+Vector3(j*1.384,7.924,.032*face)
			_box(p,Vector3(1.156,1.337,.13),ink,"trim")
			for q in [-1.,1.]:
				for z in [-1.,1.]:
					_box(p+Vector3(.211*q,.246*z,face*.078),Vector3(.372,.431,.047),"efa259" if j%2==0 else "dc8842","glow")
				_box(p+Vector3(q*.532,0,.067*face),Vector3(.131,1.431,.117),pine,"silver")
				_box(p+Vector3(0,.55*q,.11*face),Vector3(1.093,.082,.115),PALE,"trim")
			if abs(j)==2:continue
			var beam=ref+Vector3(1.384*j,6.54,.114*face)
			for side in [-1.,1.]:
				_beam(beam+Vector3(-.642,-.372*side,0),beam+Vector3(.642,.372*side,0),.116,BROWN)
		for j in range(-2,4):
			_box(ref+Vector3((j-.5)*1.384,7.542,.031*face),Vector3(.124,3.452,.199),ink,"silver")
		# Original plaque remains readable at its original depth.
		for h in [4.517,5.354]:
			_box(c+Vector3(0,h,.919*face),Vector3(5.596,.072,.122),brass,"trim")
		for s in [-1.,1.]:
			_box(c+Vector3(1.977*s,4.933,.946*face),Vector3(.329,.329,.071),AMBER,"steel",Vector3(0,0,PI*.25))
			_box(c+Vector3(1.977*s,4.933,.986*face),Vector3(.194,.195,.027),ink,"rust",Vector3(0,0,PI*.25))
	marker=[k.uniform("eab354",.17,.23,1.679),k.uniform("85e8be",.18,.217,1.88),k.uniform("ffce91",.15,.23,3.1)]
	_signal()

func _signal():
	var height=gate.position.y-root.position.y
	if absf(last_lift-height)<.00025:return
	last_lift=height
	var lift=clampf(height,.0,4.81)*.5
	for assembly in hoists:
		assembly.wheel.rotation.z=-assembly.side*lift/.239
		assembly.weight.position.y=3.645-lift
		var length=.328+lift
		assembly.cable.position.y=4.298-length*.5
		assembly.cable.scale.y=length
	var state=1 if height>4.776 else (2 if height>.041 else 0)
	if state==signal_state:return
	if signal_state==2 and g.player.position.distance_squared_to(gate.position)<124.:
		g.sound("metal",-23.,.725 if state==1 else .618,gate.global_position)
	signal_state=state
	for bulb in signal_nodes:bulb.material_override=marker[state]

# A two-to-one reduction raises the timber portcullis. Its cast weights
# travel outside the passage. Only the last link and cable length move.
func _hoist(side):
	var s=float(side)
	var p=Vector3(4.181*s,0.,35.057)
	var axle=p+Vector3(-.239*s,4.298,.0)
	var ink="434844"
	var bronze="ab8653"
	var iron=k.uniform("4c5653",.624,.552)
	var copper=k.uniform("956e3d",.631,.461)
	_box(p+Vector3(0,2.34,-.333),Vector3(.731,3.919,.391),"805841","silver")
	_box(p+Vector3(0,.365,-.069),Vector3(.847,.746,.834),"ab9984","block")
	_box(p+Vector3(0,.794,-.047),Vector3(.878,.128,.911),ink,"rust")
	k.solid(p+Vector3(0,2.15,-.065),Vector3(.812,4.301,.651))
	for wing in [-1.,1.]:
		_box(p+Vector3(.211*wing,2.443,.013),Vector3(.055,3.316,.143),ink,"rust")
		_round(p+Vector3(.164*wing,2.417,.011),Vector3(.028,3.252,.028),bronze)
	for j in 7:
		var y=1.077+.472*j
		_box(p+Vector3(0,y,-.122),Vector3(.563,.111,.135),"63482f","trim")
		for d in [-1.,1.]:
			_round(p+Vector3(.263*d,y,-.048),Vector3(.059,.049,.059),bronze,"steel",Vector3(PI*.5,0.,0.))
	_box(axle+Vector3(.18*s,.041,-.196),Vector3(1.031,.587,.456),"6e4e35","silver")
	_box(axle+Vector3(.129*s,.331,-.051),Vector3(1.101,.103,.686),ink,"rust")
	_box(axle+Vector3(.126*s,.407,-.051),Vector3(1.146,.084,.742),SNOW,"frost")
	_round(axle+Vector3(0,0,.047),Vector3(.519,.129,.519),ink,"rust",Vector3(PI*.5,0.,0.),"round")
	_round(axle+Vector3(.0,.0,.19),Vector3(.126,.123,.126),bronze,"steel",Vector3(PI*.5,.0,.0),"round")
	_round(axle+Vector3(.0,.0,.273),Vector3(.069,.053,.069),ink,"steel",Vector3(PI*.5,.0,.0))
	var wheel=Node3D.new()
	wheel.position=axle+Vector3(.0,.0,.157)
	root.add_child(wheel)
	var rim=MeshInstance3D.new()
	var hoop=TorusMesh.new()
	hoop.inner_radius=.192
	hoop.outer_radius=.241
	hoop.rings=24
	hoop.ring_segments=8
	rim.mesh=hoop
	rim.material_override=copper
	rim.rotation.x=PI*.5
	wheel.add_child(rim)
	for j in 3:k.part(wheel,Vector3.ZERO,Vector3(.416,.041,.034),iron,"box",Vector3(.0,.0,j*PI/3.))
	k.part(wheel,Vector3(.0,.217,.014),Vector3(.059,.038,.057),k.uniform("d09e58",.3,.451),"pipe",Vector3(PI*.5,0.,0.))
	var block=Node3D.new()
	root.add_child(block)
	block.position=p
	k.part(block,Vector3.ZERO,Vector3(.314,.566,.293),k.mats.rust)
	for j in [-1.,1.]:k.part(block,Vector3.UP*j*.196,Vector3(.362,.059,.353),iron)
	k.part(block,Vector3(.0,.0,.164),Vector3(.119,.119,.037),copper,"box",Vector3(.0,.0,PI*.25))
	k.part(block,Vector3.UP*.296,Vector3(.116,.068,.116),copper,"pipe")
	var cable=k.part(root,p,Vector3(.032,.341,.032),iron,"pipe")
	for child in [block,wheel]:
		for part in child.get_children():part.visibility_range_end=53.
	cable.visibility_range_end=53.
	hoists.append({"wheel":wheel,"weight":block,"cable":cable,"side":s})


# A shallow ridge of wind-packed snow follows the outer masonry. Leave
# the threshold and both cable guides free of snow and visual obstacles.
func _drifts():
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(k.mats.frost)
	var cursor=0
	for i in 4:
		var face=Basis(Vector3.UP,i*PI*.5)
		for s in [-1,1]:
			var start=4.44 if i==0 else .0
			var segments=127
			for j in segments+1:
				var x=lerpf(start,34.249,float(j)/segments)
				var phase=i*4.817+s*x
				var falloff=smoothstep(start,start+1.331,x)*(1.-smoothstep(32.,34.221,x))
				var pile=clampf(.533+.247*sin(phase*.745)+.147*cos(phase*3.29)+.083*sin(phase*6.731),.0,1.)
				var rise=falloff*(.091+.142*pile)
				var extent=.291+falloff*(.062+.822*pile)
				for v in [.0,.231,.478,.72,1.]:
					var a=.179+.92*(1.-smoothstep(.06,.984,v))
					var p=Vector3(s*x,rise*a-.048,34.327+v*extent)
					var normal=(Vector3.UP+Vector3.BACK*rise*sin(v*PI)*1.441/extent).normalized()
					surface.set_color(Color("abbcce").lerp(Color("eef3fa"),smoothstep(.0,.55,v)))
					surface.set_uv(Vector2(s*x*.377,v*.48))
					surface.set_normal(face*normal)
					surface.add_vertex(face*p)
				if j>0:
					for q in 4:
						var h=cursor-5+q
						var ids=[h,h+5,h+1,h+1,h+5,h+6] if s>0 else [h,h+1,h+5,h+1,h+6,h+5]
						for id in ids:surface.add_index(id)
				cursor+=5
	var snow=MeshInstance3D.new()
	snow.mesh=surface.commit()
	snow.visibility_range_end=101.
	root.add_child(snow)
