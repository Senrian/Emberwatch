extends "res://scripts/lookout_joinery.gd"

# A timber fire tower on four splayed bents above the upper White Hart.
# X is east, Z is south. All heights are local to the natural ground at site 24.
const DECK=13.46
const FRONT=-3.38
const REAR=3.38
const WALL=4.12
const HALF=5.88
const VERANDA=5.38
const A_Z=-10.51
const B_Z=-7.34
const WEST_TURN=-4.686
const FOOT=8.61
const LANDING=9.442
const ENTRY=2.415
const TREAD=2.23
const VERTICAL=Vector3.UP*DECK
const DESK=Vector3(-3.3,DECK,.01)
const RADIO=Vector3(-3.387,DECK,-2.21)
const LEVER=Vector3(-3.63,DECK,1.971)
const STOVE=Vector3(3.438,DECK,2.21)
const BED=Vector3(-1.274,DECK,-2.687)
const PALE="e5d6b4"
const RED="b25635"
const EVERGREEN="285451"
const STEEL="879797"
const GLASS=preload("res://scripts/lookout_glass.gdshader")
const ROOF=preload("res://scripts/lookout_roof.gdshader")
var w
var centre:Vector3
var door:AnimatableBody3D
var door_open=false
var window_open=false
var warm=true
var live=false
var sash:Node3D
var crank:Node3D
var rotor:Node3D
var rudder:Node3D
var bell:Node3D
var shade
var roofing
var stove_light
var fire
var pilot
var warning
var alarm
var fuse
var bearing
var spinner
var needle
var _shut=.0
var _open=.0
var _heat=1.
var _power=.0
var _last_weather=-1.

func _init(world,parent,origin):
	w=world
	centre=origin
	super(parent,w.places.k)
	_surfaces()
	_foundations()
	_gallery()
	_access()
	_exterior()
	_canopy()
	_livelihood()
	_weather_station()
	flush()

func _surfaces():
	shade=ShaderMaterial.new()
	shade.shader=GLASS
	shade.render_priority=-68
	materials.glass=shade
	var am=k.uniform("ffae5f",.07,.32,1.93)
	materials.lens=am
	var iron=k.mats.rust.duplicate()
	iron.roughness=.692
	materials.galvanized=iron
	roofing=ShaderMaterial.new()
	roofing.shader=ROOF
	roofing.set_shader_parameter("corrugation",k.mats.rust.albedo_texture)
	roofing.set_shader_parameter("powder",w.land.ground.get_shader_parameter("snow"))

func ground(x,z):
	return w.height(centre.x+x,centre.z+z)-centre.y

func _base(x,z):
	return Vector3(x,ground(x,z),z)

func _prism(a,b,diameter,tone,collide=true):
	var upright=(b-a).normalized()
	var orientation=frame(upright)
	var size=Vector3(diameter,a.distance_to(b),diameter)
	board((a+b)*.5,size,tone,"timber",orientation)
	if collide:collider((a+b)*.5,size,orientation)

func _pier(p,top,width):
	var radius=width*1.85
	var foot=p+UP*.44
	block(p-UP*.062,Vector3(radius,1.113,radius),"9e998d","block")
	board(foot+UP*.042,Vector3(radius+.052,.154,radius+.052),"b4afa4","block")
	board(foot+UP*.126,Vector3(width+.134,.059,width+.134),METAL,"iron")
	_prism(foot+UP*.112,top,width,WALNUT)
	var orientation=frame(top-foot)
	for s in [-1.,1.]:
		var corner=orientation.x*width*.524*s
		board(foot+UP*.314+corner,Vector3(.036,.385,width+.064),METAL,"galvanized",orientation)
		pole(foot+UP*.38+corner,.146,.042,STEEL,"iron",orientation.x,"pipe")
		for t in [-1.,1.]:
			pole(foot+Vector3(width*.53*s,.157,width*.523*t),.108,.027,STEEL,"iron",UP,"pipe")
	for height in [.716,foot.distance_to(top)-.416]:
		var strap=foot+orientation.y*height
		board(strap,Vector3(width+.044,.108,width+.044),"4d4c44","iron",orientation)
		pole(strap,width+.126,.034,STEEL,"iron",orientation.z,"pipe")
	board(top-UP*.113,Vector3(width+.114,.211,width+.112),OAK,"trim")

func _foundations():
	limit=1100.
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var bottom=_base(sx*4.84,sz*4.43)
			var roof=Vector3(sx*4.14,DECK-.471,sz*3.725)
			_pier(bottom,roof,.431)
			var joint=bottom.lerp(roof,.662)
			_prism(joint,roof+EAST*sx*1.421,.241,OAK)
			_prism(joint+UP*.334,roof+SOUTH*sz*1.278,.237,OAK)
			for level in [.44,.79]:
				var pad=bottom.lerp(roof,level)
				pole(pad,.579,.049,METAL,"iron",EAST,"pipe")
				pole(pad+UP*.124,.574,.047,STEEL,"iron",SOUTH,"pipe")
	# Diagonal braces alternate sides of their join plates.
	for axis_index in 2:
		for s in [-1.,1.]:
			var along=EAST if axis_index==0 else SOUTH
			var depth=SOUTH if axis_index==0 else EAST
			var A=4.84 if axis_index==0 else 4.43
			var B=4.43 if axis_index==0 else 4.84
			var a=depth*B*s-along*A
			var b=depth*B*s+along*A
			var toe_a=_base(a.x,a.z)+UP*.96
			var toe_b=_base(b.x,b.z)+UP*.96
			var u=depth*(B-.702)*s-along*(A-.70)+UP*(DECK-.664)
			var v=depth*(B-.702)*s+along*(A-.70)+UP*(DECK-.664)
			var mid_a=toe_a.lerp(u,.464)
			var mid_b=toe_b.lerp(v,.464)
			strip(mid_a,mid_b,.278,WALNUT)
			strip(u-along*1.523,v+along*1.523,.368,WALNUT)
			for row in [[toe_a,toe_b,mid_a,mid_b],[mid_a,mid_b,u,v]]:
				var n=depth*.147*s
				_prism(row[0]+n,row[3]+n,.226,OAK)
				_prism(row[1]-n,row[2]-n,.226,"835c3a")
				var centre_lap=(row[0]+row[1]+row[2]+row[3])*.25
				pole(centre_lap,.666,.055,METAL,"iron",depth,"pipe")
				board(centre_lap+n*1.79,Vector3(.354,.354,.034) if axis_index==0 else Vector3(.034,.354,.354),METAL,"iron")
	for j in range(-7,8):
		board(Vector3(j*.805,DECK-.356,.0),Vector3(.178,.31,10.78),WALNUT)
	for s in [-1.,1.]:
		board(Vector3(0.,DECK-.41,5.146*s),Vector3(11.76,.262,.229),OAK)
	# The foot is left accessible between the four braced towers.
	limit=104.
	for s in [-1.,1.]:
		var p=_base(s*4.84,-4.43)
		text("24",p+UP*1.53-SOUTH*.201,.221,"efbe74",PI)

func _floor(x0,x1,z0,z1,y,width=.246):
	var size=Vector3(x1-x0,.209,z1-z0)
	var origin=Vector3((x0+x1)*.5,y-.1045,(z0+z1)*.5)
	collider(origin,size)
	var count=maxi(1,roundi(size.z/width))
	var span=size.z/count
	var colors=["bb926f","b99474","a27e60","a88970","ad815b"]
	for j in count:
		var z=z0+(j+.5)*span
		var boards=2 if size.x>7.2 else 1
		var split=x0+size.x*.5+between(-1.338,1.338)
		for m in boards:
			var start=x0 if m==0 else split
			var end=x1 if m==boards-1 else split
			board(Vector3((start+end)*.5,y-.083,z),Vector3(end-start-.008,.166,span-.0075),colors[(j+3*m)%colors.size()],"boards")
	var keep=limit
	limit=37.
	for iside in [x0+.12,x1-.12]:
		for j in range(0,count,2):
			for spacing in [.23,.76]:
				pole(Vector3(iside,y+.0019,z0+(j+spacing)*span),.005,.012,METAL,"iron",UP,"pipe")
	limit=keep

func _post(p,h,side=SOUTH):
	board(p+UP*(h*.5-.036),Vector3(.136,h+.072,.136),WALNUT)
	for y in [.152,h-.153]:
		board(p+UP*y,Vector3(.16,.07,.16),METAL,"iron")
		pole(p+UP*y,.207,.019,STEEL,"iron",side,"pipe")
	board(p+UP*h,Vector3(.193,.067,.193),OAK)
	board(p+UP*(h+.048),Vector3(.185,.03,.185),ICE,"frost")

func _guard(a,b,n,h=1.073,snow=true):
	var dist=a.distance_to(b)
	if dist<.091:return
	var axis=(b-a).normalized()
	var normal=axis.cross(UP).normalized()
	var level=frame(axis,UP)
	var size=Vector3(.151,h+.076,dist+.042)
	var rot=Basis(normal,UP,normal.cross(UP))
	collider((a+b)*.5+UP*h*.49,size,rot)
	for j in range(n+1):
		var p=a.lerp(b,j/float(n))
		_post(p,h+.079,normal)
		if j==n:continue
		var q=a.lerp(b,(j+1.)/n)
		for y in [.202,.588,h-.055]:
			strip(p+UP*y,q+UP*y,.088 if y<h-.17 else .117,PALE if y==.588 else OAK)
		strip(p+UP*(h+.015),q+UP*(h+.015),.064,WALNUT,"trim",.173)
		if snow:
			board((p+q)*.5+UP*(h+.068),Vector3(.142,p.distance_to(q)-.091,.042),ICE,"frost",level)
		if dist/n>1.37:
			strip((p+q)*.5+UP*.12,(p+q)*.5+UP*(h-.067),.067,WALNUT)
	# Steel edging. Its thin highlight survives the long views over the valley.
	rod(a+UP*.277,b+UP*.277,.014,METAL)

func _gallery():
	limit=1070.
	_floor(-HALF,HALF,-VERANDA,VERANDA,DECK)
	for s in [-1.,1.]:
		board(Vector3(.0,DECK-.204,VERANDA*s),Vector3(HALF*2+.157,.341,.137),SHELL)
		board(Vector3(HALF*s,DECK-.204,.0),Vector3(.126,.34,VERANDA*2.),SHELL)
		board(Vector3(.0,DECK-.064,(VERANDA+.073)*s),Vector3(HALF*2+.174,.062,.039),PALE,"trim")
		board(Vector3((HALF+.066)*s,DECK-.064,.0),Vector3(.035,.061,VERANDA*2.),PALE,"trim")
	limit=456.
	for s in [-1.,1.]:
		var h=Vector3(HALF-.14,DECK,s*(VERANDA-.114))
		_guard(h,-EAST*h.x+UP*h.y+SOUTH*h.z,6)
	var a=Vector3(-HALF+.14,DECK,-VERANDA+.114)
	_guard(a,a+SOUTH*(2.*VERANDA-.228),6,.981)
	_guard(Vector3(HALF-.14,DECK,-3.116),Vector3(HALF-.14,DECK,VERANDA-.115),5)
	for s in [-1.,1.]:
		for q in range(-5,6,2):
			var p=Vector3(q+.16,DECK+.014,s*(VERANDA-.256))
			board(p,Vector3(between(.51,1.63),.049,between(.216,.476)),ICE,"frost")
			var r=Vector3(s*(HALF-.24),DECK+.016,q*.953)
			if s<.0 or r.z> -3.:board(r,Vector3(.312,.046,between(.387,1.729)),ICE,"frost")


func _access():
	limit=720.
	var foot=_base(FOOT,A_Z)-UP*.14
	var west=Vector3(WEST_TURN,LANDING,A_Z)
	var turn=west+SOUTH*(B_Z-A_Z)
	var east=Vector3(HALF,DECK,B_Z)
	var north=A_Z-TREAD*.5
	var south=B_Z+TREAD*.5
	_floor(-7.57,WEST_TURN,north,south,LANDING)
	_floor(HALF,8.68,B_Z-TREAD*.5,-3.13,DECK)
	_stair(foot,west,30)
	_stair(turn,east,24)
	# Both landings are anchored to bedrock separately. Leave the inside
	# corners open for the return turn, including the 2 m crossing to the gallery.
	for stage in [[-7.19,WEST_TURN-.31,north+.32,south-.32,LANDING],[HALF+.39,8.31,B_Z-.825,-3.42,DECK]]:
		var h=stage[4]-.346
		for x in [stage[0],stage[1]]:
			var first=Vector3(x,h,stage[2])
			var last=Vector3(x,h,stage[3])
			for z in [stage[2],stage[3]]:
				var cap=Vector3(x,h,z)
				_pier(_base(x,z),cap,.307)
			strip(first-SOUTH*.33,last+SOUTH*.33,.337,WALNUT)
			_prism(first-UP*2.53,last,.172,OAK)
			_prism(last-UP*3.118,first,.174,OAK)
		for z in [stage[2],stage[3]]:
			var first=Vector3(stage[0],h,z)
			var last=Vector3(stage[1],h,z)
			strip(first-EAST*.328,last+EAST*.329,.329,WALNUT)
			_prism(first-UP*3.831,last,.174,OAK)
			_prism(last-UP*3.831,first,.174,OAK)
	limit=427.
	var u=Vector3(-7.451,LANDING,north+.105)
	var v=Vector3(-7.451,LANDING,south-.105)
	_guard(u,v,3)
	_guard(u,Vector3(WEST_TURN,LANDING,north+.105),2)
	_guard(v,Vector3(WEST_TURN,LANDING,south-.105),2)
	_guard(west+SOUTH*1.026,turn-SOUTH*1.026,1)
	var t=Vector3(8.56,DECK,B_Z-1.015)
	var s=Vector3(8.56,DECK,-3.237)
	_guard(t,s,3)
	_guard(t,Vector3(HALF,DECK,B_Z-1.015),2)
	_guard(s,Vector3(HALF-.14,DECK,-3.237),2)
	_guard(east+SOUTH*1.016,Vector3(HALF-.14,DECK,-VERANDA+.114),1)
	for p in [u,v,s,t,foot-SOUTH*1.012,foot+SOUTH*1.012]:
		_beacon(p+UP*1.253)
	lamp(t+UP*1.57,.843,4.21)
	lamp(u+UP*1.57,.95,5.2)
	lamp(foot+UP*1.58,1.206,5.76)
	_path_lights(foot,west,3,-1.)
	_path_lights(turn,east,2,1.)
	limit=373.
	for x in [-3.827,3.827]:
		var p=Vector3(x,DECK+1.255,VERANDA-.114)
		_beacon(p)
		lamp(p+UP*.291-SOUTH*.262,1.013,4.971,"ffaf6a")
	# Avoid high lamps across the sightline of the fire finder.
	for z in [-3.507,3.507]:
		var p=Vector3(-HALF+.144,DECK+1.141,z)
		_beacon(p)
	limit=152.
	var sign=_base(10.18,A_Z+1.916)
	block(sign+UP*1.235,Vector3(.203,2.985,.208),WALNUT)
	board(sign+UP*2.211,Vector3(.139,.92,2.117),PINE,"trim")
	for y in [1.751,2.681]:
		board(sign+UP*y,Vector3(.234,.104,2.27),WALNUT)
	board(sign+UP*2.754,Vector3(.276,.058,2.31),ICE,"frost")
	text("林 火 瞭 望 站",sign+UP*2.364+EAST*.116,.245,"efe8d1",PI*.5)
	text("WHITE HART   /   24",sign+UP*2.024+EAST*.116,.134,"efbf84",PI*.5)
	for z in [-.96,.96]:
		for y in [1.879,2.552]:
			pole(sign+UP*y+SOUTH*z+EAST*.111,.038,.023,GOLD,"bronze",EAST,"pipe")
	for pos in [Vector3(-7.364,LANDING+.733,B_Z),Vector3(8.409,DECK+.713,-4.242)]:
		board(pos,Vector3(.094,.44,1.294),RED,"timber")
		text("值 班 室",pos+EAST*(.064 if pos.x<.0 else -.064),.211,WHITE,PI*.5 if pos.x<.0 else -PI*.5)

func _path_lights(a,b,n,side):
	# Along the return stair the lamps sit outside the clear walking width.
	# Their power cable is led below the handrail, slack between posts.
	var dz=side*SOUTH*1.016
	var start=a+dz
	for i in range(1,n+1):
		var p=a.lerp(b,i/float(n+1))+dz
		var shaft=p+UP*1.242
		pole(shaft,.172,.082,METAL,"iron")
		_beacon(shaft+UP*.112)
		lamp(shaft+UP*.383-SOUTH*side*.395,1.283,5.82,"ffb571")
		var last=start+UP*.862
		for j in range(1,10):
			var t=j/9.
			var q=start.lerp(p,t)+UP*(.862-.138*4.*t*(1.-t))
			rod(last,q,.012,"302d26","iron")
			last=q
		start=p

func _stair(a,b,n):
	var rise=b.y-a.y
	var sign_x=signf(b.x-a.x)
	var rot=Basis(SOUTH,sign_x*atan2(rise,absf(b.x-a.x)))
	var unit=(b-a).normalized()
	var middle=(a+b)*.5
	var length=a.distance_to(b)
	var run=absf(b.x-a.x)/n
	# The continuous sloped collider exactly spans both floor seams.
	collider(middle-rot.y*.128-unit*.021,Vector3(length+.043,.256,TREAD),rot)
	for side in [-1.,1.]:
		var margin=SOUTH*side*1.016
		collider(middle+margin+UP*.55,Vector3(length+.039,1.164,.155),rot)
		board(middle+margin-rot.y*.19,Vector3(length,.405,.22),WALNUT,"timber",rot)
		for y in [.184,.564,1.071]:
			board(middle+margin+UP*y,Vector3(length+.098,.093,.103),OAK,"timber",rot)
		board(middle+margin+UP*1.154,Vector3(length+.114,.073,.181),SHELL,"trim",rot)
		board(middle+margin+UP*1.204,Vector3(length+.074,.041,.172),ICE,"frost",rot)
		for i in range(0,n+1,3):
			_post(a.lerp(b,i/float(n))+margin,1.209,SOUTH)
	for f in [.39,.716]:
		var top=a.lerp(b,f)-UP*.217
		if top.y-ground(top.x,top.z)<1.14:continue
		strip(top-SOUTH*1.161,top+SOUTH*1.161,.249,WALNUT)
		for s in [-.837,.837]:
			var cap=top+SOUTH*s
			_pier(_base(cap.x,cap.z),cap,.227)
			if cap.y-ground(cap.x,cap.z)>2.67:
				_prism(cap-UP*1.878,cap+unit*1.912,.148,OAK)
	var keep=limit
	limit=262.
	for i in n:
		var p=a.lerp(b,(i+.5)/n)
		board(p-UP*.044,Vector3(run+.014,.142,TREAD),["b79374","ae8963","9a7658"][i%3],"boards")
		board(p-EAST*sign_x*run*.455+UP*.027,Vector3(.042,.012,TREAD-.05),"957351","galvanized")
		board(p+EAST*sign_x*run*.446-UP*.061,Vector3(.065,rise/n+.153,TREAD-.094),WALNUT)
		for side in [-1.,1.]:
			var sx=p+SOUTH*side*.859
			board(sx+UP*.033,Vector3(run*.92,.032,between(.097,.312)),ICE,"frost")
			pole(sx-SOUTH*side*.211+UP*.025,.013,.016,STEEL,"iron",UP,"pipe")
	limit=keep

func _beacon(p):
	pole(p,.11,.129,PINE,"enamel")
	pole(p+UP*.213,.295,.085,"ffcf7b","lens")
	for s in range(0,4):
		pole(p+axis(PI*.5*s)*.095+UP*.213,.325,.013,METAL,"iron",UP,"pipe")
	pole(p+UP*.379,.057,.147,PINE,"enamel")
	pole(p+UP*.427,.106,.16,PINE,"enamel",UP,"cone")
	sphere(p+UP*.48,.031,GOLD)


func _exterior():
	limit=920.
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var p=Vector3(side*WALL,DECK,end*REAR)
			block(p+UP*1.499,Vector3(.249,3.038,.249),SHELL)
			for y in [.181,.823,2.667]:
				board(p+UP*y,Vector3(.271,.098,.276),PALE)
			for axis_x in [true,false]:
				var v=EAST if axis_x else SOUTH
				var d=side if axis_x else end
				strip(p+UP*2.288,p+v*d*.76+UP*2.947,.145,WALNUT)
	# West has a 3.4 m lifting window. A low sill and guard stay in place.
	_panel(Vector3(-WALL,DECK,0),SOUTH,-EAST,[-3.295,-1.684,1.684,3.295],1)
	_panel(Vector3(WALL,DECK,0),SOUTH,EAST,[-3.295,-1.641,.21,1.724,3.295])
	_panel(Vector3(0,DECK,REAR),EAST,SOUTH,[-4.01,-2.646,-1.143,1.126,2.65,4.01])
	_panel(Vector3(0,DECK,FRONT),EAST,-SOUTH,[-4.01,-2.39,-1.163,.218,ENTRY-.885])
	_panel(Vector3(0,DECK,FRONT),EAST,-SOUTH,[ENTRY+.885,4.01])
	_lift()
	_door()
	limit=145.
	var nameplate=Vector3(-1.346,DECK+1.972,FRONT-.133)
	board(nameplate,Vector3(2.477,.634,.127),PINE,"trim")
	for side in [-1.,1.]:
		board(nameplate+UP*side*.329,Vector3(2.574,.043,.149),GOLD,"bronze")
		for end in [-1.,1.]:
			pole(nameplate+Vector3(side*1.15,end*.246,-.077),.021,.016,GOLD,"bronze",SOUTH)
	text("林 火 瞭 望 站",nameplate+UP*.081-SOUTH*.076,.251,"eee6d4",PI)
	text("WHITE HART    /    24",nameplate-UP*.175-SOUTH*.076,.111,"eeb076",PI)
	for x in [3.69,-3.52]:
		var p=Vector3(x,DECK+1.876,FRONT-.124)
		board(p+UP*.143,Vector3(.214,.52,.087),METAL,"iron")
		rod(p+UP*.089,p+UP*.089-SOUTH*.165,.045,GOLD,"bronze")
		_beacon(p+UP*.082-SOUTH*.156)
	lamp(Vector3(3.691,DECK+2.154,FRONT-.851),1.08,4.927,"ffc775")
	lamp(Vector3(-3.542,DECK+2.217,FRONT-.703),.882,4.015)
	# The window catch and a counterweighted winding drum.
	var base=LEVER+UP*.918-EAST*.245
	board(base,Vector3(.188,.317,.216),OAK)
	pole(base+EAST*.104,.066,.122,METAL,"iron",EAST)
	hoop(base+EAST*.149,.091,.012,GOLD,EAST)
	crank=pivot(base+EAST*.162,"SashWinder")
	fixture(crank,-UP*.104,Vector3(.036,.24,.041),GOLD)
	fixture(crank,-UP*.212+EAST*.066,Vector3(.058,.178,.058),WALNUT,.0,.64,"round",Basis(SOUTH,-PI*.5))
	rod(base+SOUTH*.034,base+UP*1.722+SOUTH*.034,.012)
	rod(base+UP*1.722+SOUTH*.034,base+UP*1.722-SOUTH*.276,.019,GOLD,"bronze")
	pole(base+UP*1.723+SOUTH*.034,.075,.071,METAL,"iron",EAST)
	# Blue enamel marker, from the inside.
	board(LEVER-EAST*.334+UP*.748,Vector3(.04,.118,.394),PINE,"enamel")
	text("观测窗",LEVER-EAST*.311+UP*.748,.078,"f6edda",PI*.5)

func _panel(origin,along,normal,splits,hinged=-1):
	var rot=Basis(along,UP,along.cross(UP))
	var full=splits.back()-splits.front()
	var p=origin+along*(splits.front()+full*.5)
	var board_span=full/ceilf(full/.195)
	# The deep sill is solid below the viewing height. The glass itself is not
	# doubled, so a night view keeps contrast when the interior lamps are on.
	block(p+UP*.447,Vector3(full,.872,.138),SHELL,"boards",rot)
	for j in ceili(full/.195):
		var u=origin+along*(splits.front()+(j+.5)*board_span)+UP*.451
		board(u+normal*.091,Vector3(board_span-.007,.85,.056),["a54b36","803424","934630","863d2e"][j%4],"timber",rot)
		board(u-normal*.083,Vector3(board_span-.006,.826,.039),["ae8966","a5805f","ad8662"][j%3],"boards",rot)
	block(p+UP*2.823,Vector3(full,.337,.199),WALNUT,"timber",rot)
	for y in [.086,.792,.918,2.665,2.917]:
		board(p+UP*y,Vector3(full+.022,.099,.279),PALE if y>.87 and y<2.80 else WALNUT,"timber",rot)
	board(p+UP*.942-normal*.084,Vector3(full+.049,.076,.448),OAK,"trim",rot)
	for i in splits.size():
		var u=origin+along*splits[i]
		board(u+UP*1.519,Vector3(.124,2.91,.259),WALNUT,"timber",rot)
		board(u+UP*1.849+normal*.131,Vector3(.076,1.762,.061),PALE,"trim",rot)
		if i==0:continue
		var width=splits[i]-splits[i-1]
		var c=u-along*width*.5
		# Continuous closed sill collision prevents a jump through a thin pane.
		collider(c+UP*1.806,Vector3(width,1.784,.132),rot)
		if i-1==hinged:continue
		board(c+UP*1.781,Vector3(width-.084,1.753,.009),"ffffff","glass",rot)
		board(c+UP*2.33,Vector3(width,.054,.131),OAK,"trim",rot)
		board(c+UP*2.501,Vector3(.036,.317,.082),OAK,"trim",rot)
		for j in [-1.,1.]:
			board(c+UP*1.797+along*j*(width*.5-.079),Vector3(.043,1.782,.139),LIGHT,"trim",rot)
		pole(c+UP*.979-normal*.155,.044,.027,STEEL,"iron")

func _lift():
	var p=Vector3(-WALL-.034,DECK+2.649,0)
	sash=pivot(p,"WesternTransom")
	var panel=fixture(sash,Vector3(0.,-.843,0.),Vector3(.011,1.63,3.267),shade)
	panel.cast_shadow=0
	for t in [-1.,1.]:
		var q=SOUTH*1.598*t
		fixture(sash,q-UP*.831,Vector3(.092,1.67,.065),"9c673b",.02,.765)
		fixture(sash,q*.835,Vector3(.119,.266,.12),GOLD,.491,.433,"pipe",Basis(EAST,PI*.5))
		pole(p+q*.896,.164,.082,METAL,"iron",SOUTH)
		pole(p+q*.77,.197,.071,METAL,"iron",SOUTH)
		strip(p+q*.896+EAST*.131+UP*.118,p+q*.896,.073,GOLD,"bronze")
	for y in [-.021,-1.623]:
		fixture(sash,UP*y,Vector3(.093,.089,3.264),"a86639",.01,.718)
	fixture(sash,UP*(-1.57)+EAST*.062,Vector3(.054,.127,.216),GOLD)
	for y in [.067,.179]:
		rod(p+EAST*.129+UP*y+SOUTH*1.763,p+EAST*.129+UP*y-SOUTH*1.763,.025,GOLD,"bronze")

func _door():
	var p=Vector3(ENTRY,DECK,FRONT)
	block(p+UP*2.633,Vector3(1.83,.751,.217),SHELL,"boards")
	board(p+UP*2.325,Vector3(2.118,.153,.32),PALE)
	board(p+UP*2.653-SOUTH*.126,Vector3(1.694,.429,.061),EVERGREEN,"enamel")
	text("第   24   号",p+UP*2.65-SOUTH*.168,.199,WHITE,PI)
	for sign_x in [-1.,1.]:
		board(p+EAST*sign_x*.896+UP*1.14,Vector3(.16,2.287,.294),PALE)
		board(p+EAST*sign_x*.896+UP*1.116-SOUTH*.156,Vector3(.078,2.22,.051),WALNUT)
	var rail=p-EAST*.872+UP*2.381-SOUTH*.235
	board(rail,Vector3(3.773,.087,.098),METAL,"iron")
	for x in [-1.81,-.309,.884,1.805]:
		board(rail+EAST*x+SOUTH*.113,Vector3(.071,.124,.256),METAL,"iron")
		pole(rail+EAST*x,.173,.028,STEEL,"iron",SOUTH)
	door=AnimatableBody3D.new()
	door.name="SlidingDoor"
	door.sync_to_physics=false
	door.position=p-SOUTH*.235
	root.add_child(door)
	k.solid(UP*1.123,Vector3(1.733,2.241,.122),door)
	fixture(door,UP*.519,Vector3(1.73,1.037,.084),"3f5952",.05,.81)
	for s in [-1.,1.]:
		var upright=EAST*.799*s
		fixture(door,upright+UP*1.127,Vector3(.127,2.219,.119),PINE,.1,.74)
		fixture(door,upright*.819+UP*2.198-SOUTH*.089,Vector3(.085,.43,.063),METAL)
		fixture(door,upright*.819+UP*2.409-SOUTH*.089,Vector3(.149,.113,.149),METAL,.55,.32,"round",Basis(EAST,PI*.5))
		fixture(door,upright*.819+UP*2.41-SOUTH*.151,Vector3(.06,.03,.06),GOLD,.6,.31,"pipe",Basis(EAST,PI*.5))
		fixture(door,EAST*.693+UP*1.082+SOUTH*.112*s,Vector3(.046,.281,.043),GOLD)
		for y in [1.224,.941]:
			fixture(door,EAST*.693+UP*y+SOUTH*.088*s,Vector3(.062,.038,.134),GOLD)
	for y in [.076,.996,2.154]:
		fixture(door,UP*y,Vector3(1.734,.132,.124),PINE,.12,.69)
	for i in range(-3,4):
		fixture(door,EAST*i*.201+UP*.546,Vector3(.196,.784,.099),"627269",.05,.71)
	var window=fixture(door,UP*1.579,Vector3(1.531,1.09,.012),shade)
	window.cast_shadow=0
	fixture(door,UP*1.579,Vector3(1.537,.044,.087),PINE)
	fixture(door,UP*1.579,Vector3(.044,1.102,.086),PINE)


func _canopy():
	limit=1080.
	var sheet=SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point=VERTICAL+UP*3.145
	var eave=point-UP*.112
	var rise=2.077
	var crest=point+UP*rise
	var x=5.986
	var z=5.174
	var ridge=x-z
	var tiles=PackedVector3Array()
	for sign_side in [-1.,1.]:
		var outer=point+SOUTH*z*sign_side
		var gable=point+EAST*x*sign_side
		var ta=outer-EAST*x
		var tb=outer+EAST*x
		var a=crest-EAST*ridge
		var b=crest+EAST*ridge
		var c=crest+EAST*ridge*sign_side
		var u=gable-SOUTH*z
		var v=gable+SOUTH*z
		for triplet in [[ta,a,b],[ta,b,tb],[u,c,v]]:
			var normal=(triplet[2]-triplet[0]).cross(triplet[1]-triplet[0]).normalized()
			if normal.y<.0:
				triplet.reverse()
				normal=-normal
			for p in triplet:
				sheet.set_normal(normal)
				sheet.set_uv(Vector2(p.x,p.z))
				sheet.add_vertex(p)
				tiles.append(p)
		for pair in [[ta,a],[tb,b]]:
			strip(pair[0],pair[1],.154,PINE,"galvanized")
			strip(pair[0]+UP*.073,pair[1]+UP*.073,.074,ICE,"frost")
		board(gable-UP*.122,Vector3(.179,.259,z*2.+.199),SHELL)
		board(outer-UP*.122,Vector3(x*2.+.121,.26,.189),SHELL)
		board(gable-UP*.189,Vector3(.228,.083,z*2.+.204),PALE)
		board(outer-UP*.189,Vector3(x*2.+.19,.084,.219),PALE)
		board(gable+UP*.017,Vector3(.203,.077,z*2.+.227),PINE,"enamel")
		board(outer+UP*.017,Vector3(x*2.+.197,.079,.233),PINE,"enamel")
		board(gable+UP*.073,Vector3(.172,.051,z*2.+.107),ICE,"frost")
		board(outer+UP*.073,Vector3(x*2.+.148,.062,.181),ICE,"frost")
		board(gable-EAST*.561*sign_side-UP*.208,Vector3(.191,.196,z*2.-.719),WALNUT)
		board(outer-SOUTH*.566*sign_side-UP*.198,Vector3(x*2.-.747,.206,.193),WALNUT)
	var roofing_node=MeshInstance3D.new()
	roofing_node.mesh=sheet.commit()
	roofing_node.material_override=roofing
	roofing_node.visibility_range_end=limit
	root.add_child(roofing_node)
	var tile_collision=CollisionShape3D.new()
	tile_collision.shape=ConcavePolygonShape3D.new()
	tile_collision.shape.backface_collision=true
	tile_collision.shape.set_faces(tiles)
	solid.add_child(tile_collision)
	board(crest,Vector3(ridge*2.+.182,.189,.194),PINE,"enamel")
	board(crest+UP*.113,Vector3(ridge*2.+.208,.056,.204),ICE,"frost")
	# Soffit and the rafters remain visible from the stairs and from the bed.
	block(eave,Vector3(11.76,.123,10.294),"835837","boards")
	limit=339.
	for j in range(-6,7):
		var p=eave+EAST*.892*j
		board(p-UP*.138,Vector3(.119,.177,z*2-.173),OAK)
		if j%3==0:board(p-UP*.199,Vector3(.164,.197,6.765),WALNUT)
		for side in [-1.,1.]:
			var start=eave+SOUTH*.773*j+EAST*4.061*side
			strip(start-UP*.148,start-UP*.148+EAST*1.767*side,.118,OAK)
	for side in [-1.,1.]:
		var gable=point+EAST*x*side
		var outer=point+SOUTH*z*side
		rod(gable-EAST*.23*side-SOUTH*z,gable-EAST*.23*side+SOUTH*z,.069,METAL,"galvanized")
		rod(outer-SOUTH*.234*side-EAST*x,outer-SOUTH*.234*side+EAST*x,.072,METAL,"galvanized")
		for i in range(-13,14):
			var dx=i*.442
			var dz=i*.378
			var tilt=1.-maxf(.0,absf(dx)-ridge)/z
			var tilt_z=1.-absf(dz)/z
			strip(outer+EAST*dx,outer+EAST*dx+UP*rise*tilt-SOUTH*z*side*tilt,.035,PINE,"galvanized")
			strip(gable+SOUTH*dz,gable+SOUTH*dz+UP*rise*tilt_z-EAST*z*side*tilt_z,.035,PINE,"galvanized")
	limit=92.
	for side in [-1.,1.]:
		for i in 49:
			var d=between(-5.7,5.7)
			var p=point+SOUTH*(z+.117)*side+EAST*d-UP*.165
			if i%2==0:p=point+EAST*(x+.109)*side+SOUTH*d*.89-UP*.153
			var extent=between(.076,.377)
			pole(p-UP*extent*.5,extent,between(.011,.034),ICE,"enamel",-UP,"cone")


func _livelihood():
	limit=119.
	model("vintage_day_bed",BED,.0,1.057)
	collider(BED+UP*.301,Vector3(2.086,.612,.937))
	model("wooden_table_02",RADIO,PI*.5,1.397)
	collider(RADIO+UP*.526,Vector3(.961,1.058,1.55))
	model("vintage_radio_transceiver",RADIO+UP*1.11,PI*.5,1.225)
	var base=STOVE+UP*.073
	board(STOVE+UP*.033,Vector3(1.06,.063,1.171),METAL,"iron")
	model("@barrel_stove",base,-1.86,1.35)
	collider(STOVE+UP*.631,Vector3(.94,1.267,.969))
	model("@wooden_military_crate",VERTICAL+Vector3(3.528,0.,-1.059),1.516,1.098)
	collider(VERTICAL+Vector3(3.528,.247,-1.059),Vector3(.671,.521,1.343))
	model("@wooden_lantern_01",VERTICAL+Vector3(3.543,.527,-1.149),.87,1.06)
	model("wooden_table_02",DESK,PI*.5,1.61)
	collider(DESK+UP*.625,Vector3(1.1,1.252,1.832))
	lamp(VERTICAL+Vector3(.3,2.18,.4),1.703,7.72,"ffd898")
	lamp(VERTICAL+Vector3(-2.21,1.792,-1.649),.852,4.812,"ffbc76")
	stove_light=lamp(STOVE+Vector3(-.515,.735,-.371),1.311,3.94,"ff853f")
	_surveyor()
	_radio()
	_bedroom()
	_hearth()
	_kitchen()
	_relics()

const TURRET=DESK+Vector3(-.029,1.698,0.)
const WEAVE=preload("res://scripts/lookout_weave.gdshader")
const CHART=preload("res://scripts/lookout_chart.gdshader")
var status_glass
var kettle
var wind_meter
var weather_tick:Node3D
var _time=.0

func _ceramic(p,normal,r,c,handle):
	pole(p+UP*.061,.121,r,c,"enamel")
	pole(p+UP*.127,.006,r*.902,"3b2217","enamel")
	hoop(p+UP*.132,r*.961,.0044,"e5deca",UP,"enamel",19)
	hoop(p+UP*.063+handle*r*.937,r*.66,.008,c,normal,"enamel",19)
	hoop(p+UP*.01,r*.963,.005,STEEL,UP,"iron",19)

func _chart(origin,width,depth,turn):
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(width,depth)
	var mat=ShaderMaterial.new()
	mat.shader=CHART
	mat.set_shader_parameter("elevation",w.land.ht_tex)
	mat.set_shader_parameter("basin",w.land.basin_tex)
	var map=MeshInstance3D.new()
	map.mesh=mesh
	map.material_override=mat
	map.position=origin
	map.rotation.y=turn
	map.visibility_range_end=28.
	map.cast_shadow=0
	root.add_child(map)

func _surveyor():
	limit=59.
	var p=DESK+UP*1.289
	var a=TURRET-UP*.408
	board(a,Vector3(.733,.043,.727),PINE,"trim",Basis(UP,.071))
	pole(a+UP*.029,.049,.328,METAL,"iron")
	pole(a+UP*.056,.025,.303,GOLD,"bronze")
	pole(a+UP*.074,.016,.277,PALE,"enamel")
	hoop(a+UP*.083,.231,.009,METAL,UP,"iron",56)
	for i in 72:
		var angle=i*PI/36.
		var along=axis(angle)
		var label=i%18==0
		var notch=.059 if label else (.033 if i%3==0 else .016)
		board(a+UP*.086+along*(.279-notch*.5),Vector3(notch,.006,.008),METAL if i%18 else RED,"iron",Basis(UP,-angle))
	for i in 8:
		var along=axis(i*PI*.25)
		pole(a+along*.306+UP*.069,.037,.013,STEEL,"iron",UP,"pipe")
		var f=a+along*.211+UP*.087
		var tone=RED if i==6 else METAL
		strip(a+along*.131+UP*.087,f,.011,tone,"iron")
	pole(a+UP*.104,.049,.159,PINE,"enamel")
	pole(a+UP*.143,.049,.126,GOLD,"bronze")
	pole(a+UP*.184,.028,.104,METAL,"iron")
	bearing=pivot(a+UP*.2,"AzimuthRing")
	fixture(bearing,ZERO,Vector3(.214,.048,.214),PINE,.285,.446,"round")
	fixture(bearing,Vector3(.0,-.089,-.212),Vector3(.024,.021,.198),PAINT,.447,.461)
	limit=73.
	for side in [-1.,1.]:
		var fork=EAST*side*.116
		fixture(bearing,fork+UP*.111,Vector3(.038,.273,.092),"7d613a",.694,.413)
		fixture(bearing,fork+UP*.208,Vector3(.11,.084,.11),GOLD,.673,.414,"round",Basis(SOUTH,PI*.5))
		fixture(bearing,fork*1.375+UP*.208,Vector3(.079,.066,.079),METAL,.613,.316,"pipe",Basis(SOUTH,PI*.5))
	spinner=Node3D.new()
	spinner.name="ElevationYoke"
	spinner.position=UP*.208
	bearing.add_child(spinner)
	var rot=Basis(EAST,PI*.5)
	for row in [
		[.0,.164,.753,"345753"],[-.523,.146,.321,"6b6352"],[-.578,.152,.163,"384b45"],
		[-.763,.218,.244,"28453f"],[-.873,.224,.042,GOLD],[-.899,.198,.032,METAL],
		[-.63,.213,.034,"8f7344"],[-.365,.187,.052,GOLD],[.131,.183,.059,"ac8b52"],
		[.356,.177,.068,GOLD],[.418,.121,.117,"655034"],[.491,.118,.061,METAL],
		[.543,.088,.066,"846540"],[.587,.11,.047,"29292c"],[.614,.092,.012,"151b20"]
	]:
		fixture(spinner,SOUTH*row[0],Vector3(row[1],row[2],row[1]),row[3],.57,.323,"round",rot)
	for q in [[.621,.062],[-.918,.169]]:
		fixture(spinner,SOUTH*q[0],Vector3(q[1],.007,q[1]),"254959",.718,.108,"round",rot)
	fixture(spinner,Vector3(.0,.098,-.13),Vector3(.024,.037,.188),METAL)
	fixture(spinner,Vector3(.0,.139,-.129),Vector3(.052,.367,.052),GOLD,.429,.462,"pipe",rot)
	bearing.rotation.y=1.684
	spinner.rotation.x=.058
	# A folded chart, brass dividers, a posted search card and an enamel mug.
	_chart(p+Vector3(.013,.007,.612),.764,.481,-.058)
	for ang in [.287,.582]:
		var pt=p+Vector3(.281,.027,.621)
		rod(pt,pt-axis(ang)*.248,.009,GOLD,"bronze")
		rod(pt-axis(ang)*.251,pt-axis(ang)*.281,.004,STEEL)
		sphere(pt,.019,GOLD)
	var mug=p+Vector3(.318,.003,-.676)
	_ceramic(mug,EAST,.065,"c7be98",SOUTH)
	_book(p+Vector3(-.141,.0,-.68),.24,.322,.044,PINE,.147)
	_book(p+Vector3(-.132,.049,-.687),.186,.31,.046,"75382a",-.079)
	rod(p+Vector3(.141,.021,-.796),p+Vector3(.077,.015,-.494),.013,"de8d41","enamel")
	var plaque=DESK+Vector3(.565,1.061,.0)
	board(plaque,Vector3(.031,.113,.639),PINE,"enamel")
	text("测向仪   /   24",plaque+EAST*.019,.066,"efddaa",PI*.5)
	for s in [-1.,1.]:
		pole(plaque+SOUTH*s*.29,.071,.007,GOLD,"bronze",EAST)

func _book(p,width,depth,thickness,leather,turn):
	var rot=Basis(UP,turn)
	board(p+UP*thickness*.55,Vector3(width-.008,thickness-.005,depth-.009),PALE,"cloth",rot)
	for y in [.002,thickness+.002]:
		board(p+UP*y,Vector3(width,.005,depth),leather,"cloth",rot)
	board(p+UP*thickness*.5-rot.x*width*.5,Vector3(.014,thickness+.007,depth),leather,"cloth",rot)
	for s in [-1.,1.]:
		board(p+UP*(thickness+.005)+rot.z*s*depth*.327,Vector3(width*.685,.003,.007),GOLD,"bronze",rot)

func _radio():
	limit=49.
	var p=RADIO+UP*1.121
	var cabinet=p+Vector3(.06,.154,.488)
	board(cabinet,Vector3(.341,.318,.202),"425456","enamel")
	board(cabinet+EAST*.174,Vector3(.015,.297,.181),METAL,"iron")
	for y in [.063,.088,.106]:
		board(cabinet+EAST*.184+UP*y,Vector3(.012,.011,.131),STEEL,"iron")
	for side in [-1.,1.]:
		pole(cabinet+EAST*.19+SOUTH*side*.045-UP*.091,.024,.023,GOLD,"bronze",EAST)
	pilot=k.uniform("b9e48b",.136,.287,.182).duplicate()
	status_glass=fixture(root,cabinet+EAST*.184+UP*.002,Vector3(.034,.049,.101),pilot)
	fuse=pivot(cabinet+EAST*.218-UP*.084,"FuseLink")
	fixture(fuse,ZERO,Vector3(.031,.119,.031),PALE,.135,.421,"round",Basis(EAST,PI*.5))
	for side in [-1.,1.]:
		fixture(fuse,SOUTH*side*.044,Vector3(.036,.021,.036),GOLD,.682,.362,"round",Basis(EAST,PI*.5))
	# Coiled microphone cable returns into the receiver socket.
	var cable=p+Vector3(.278,.112,.214)
	for i in 54:
		var v=i*.904
		var q=p+Vector3(.291+.014*cos(v),.117+.016*sin(v)-.074*sin(i*.059),.216+i*.0053)
		rod(cable,q,.0057,"201d1c","enamel")
		cable=q
	var tag=p+Vector3(.494,-.246,.01)
	board(tag,Vector3(.036,.168,.771),PINE,"enamel")
	text("山 林 电 台   /   24",tag+EAST*.023,.063,WHITE,PI*.5)
	# Cipher log and handset.
	_book(p+Vector3(-.149,.0,-.523),.317,.258,.053,"64614c",.189)
	for s in [-1.,1.]:
		var point=p+SOUTH*(-.515+s*.108)+EAST*.242+UP*.058
		pole(point,.091,.052,"242621","enamel",UP)
		hoop(point+UP*.038,.047,.006,"a58145")
	rod(p+Vector3(.235,.081,-.635),p+Vector3(.235,.081,-.405),.034,"232825","enamel")
	var wire=p-UP*.107-EAST*.31
	rod(wire,wire+UP*1.584,.011)
	rod(wire+UP*1.584,wire+UP*1.893-SOUTH*.352,.014)
	for s in [-1.,1.]:
		board(wire+UP*(1.197+s*.23),Vector3(.181,.039,.015),METAL,"iron")


func _fabric(loomed=false):
	var cloth=ShaderMaterial.new()
	cloth.shader=WEAVE
	if loomed:
		cloth.set_shader_parameter("loomed",true)
		cloth.set_shader_parameter("repeats",4.88)
		cloth.set_shader_parameter("warp",Color("803d31"))
		cloth.set_shader_parameter("stripe",Color("242e30"))
		cloth.set_shader_parameter("piping",Color("e2b977"))
	return cloth

func _material_mesh(mesh,mat,distance):
	var instance=MeshInstance3D.new()
	instance.mesh=mesh
	instance.material_override=mat
	instance.visibility_range_end=distance
	instance.visibility_range_end_margin=minf(distance*.17,6.)
	root.add_child(instance)
	return instance

func _bedroom():
	limit=45.
	# Each vertex of the wool throw follows the mattress, bends over the foot rail
	# and falls by a different length. A doubled edge makes a loose folded hem.
	var fabric=SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along=46
	var across=37
	for i in range(along+1):
		for j in range(across+1):
			var u=i/float(along)
			var v=j/float(across)
			var x=-.94+u*1.171+.029*sin(v*11.2)*u
			var z=-.291+v*.994
			var t=smoothstep(.299,.536,z)
			var e=smoothstep(.32,.586,z)
			var wave=sin(x*17.53+z*3.342)+.471*cos(x*22.671-z*7.53)+.23*sin(x*52.074+z*9.117)
			var y=.592+.052*smoothstep(.108,.36,-z)+.022*sin(u*PI)
			y+=.016*wave+.062*smoothstep(.79,.982,u)
			y-=t*.118+e*maxf(.0,z-.456)*.993
			y+=.028*e*cos(u*14.548)
			z=lerpf(z,.451+.042*wave,e)
			y-=.088*(1.-smoothstep(.0,.028,u))+.092*smoothstep(.978,1.,u)
			fabric.set_uv(Vector2(u*1.196,v))
			fabric.add_vertex(BED+Vector3(x,y,z))
			if i>0 and j>0:
				var k0=i*(across+1)+j
				for k1 in [k0-across-2,k0-1,k0,k0-across-2,k0,k0-across-1]:
					fabric.add_index(k1)
	fabric.generate_normals()
	_material_mesh(fabric.commit(),_fabric(),41.)
	for j in range(1,along,2):
		var f=j/float(along)
		var x=-.94+f*1.171+.029*sin(11.2)*f
		var wave=sin(x*17.53+.703*3.342)+.471*cos(x*22.671-.703*7.53)+.23*sin(x*52.074+.703*9.117)
		var y=.592+.022*sin(f*PI)+.016*wave+.062*smoothstep(.79,.982,f)-.118-.247*.993+.028*cos(f*14.548)
		var q=BED+Vector3(x,y+.013,.451+.042*wave)
		rod(q,q+Vector3(between(-.013,.019),between(-.104,-.059),between(-.009,.018)),.005,"ba8358","cloth")
	# A flat-woven rug, intentionally thin so it does not change the floor collider.
	var location=VERTICAL+Vector3(-.184,.009,.362)
	var rug=SurfaceTool.new()
	rug.begin(Mesh.PRIMITIVE_TRIANGLES)
	for raw in [[-1,-1],[1,-1],[1,1],[-1,-1],[1,1],[-1,1]]:
		var u=raw[0]*1.27
		var v=raw[1]*1.021
		rug.set_uv(Vector2(u,v))
		rug.set_normal(UP)
		rug.add_vertex(location+EAST*u+SOUTH*v)
	_material_mesh(rug.commit(),_fabric(true),48.).cast_shadow=0
	for side in [-1.,1.]:
		for j in range(47):
			var p=location+SOUTH*(j*.0434-.99)+EAST*1.265*side
			rod(p,p+Vector3(between(.059,.112)*side,-.002,between(-.013,.013)),.007,"c3a57e","cloth")
	var chest=BED+EAST*1.516
	block(chest+UP*.326,Vector3(.65,.652,.669),WALNUT)
	board(chest+UP*.664,Vector3(.721,.051,.71),OAK,"trim")
	for h in [.132,.337,.538]:
		board(chest+UP*h+SOUTH*.346,Vector3(.586,.182,.029),OAK)
		rod(chest+UP*h+SOUTH*.358,chest+UP*h+SOUTH*.409,.022,GOLD,"bronze")
		sphere(chest+UP*h+SOUTH*.413,.03,GOLD)
	var stack=chest+UP*.694+SOUTH*.113-EAST*.107
	_book(stack,.237,.263,.069,"8a5631",-.12)
	_book(stack+UP*.074,.19,.244,.055,"365555",.017)
	_book(stack+UP*.137,.211,.235,.029,"884733",.134)
	var clock=chest+Vector3(.171,.824,.038)
	pole(clock,.092,.124,PINE,"enamel",SOUTH)
	pole(clock+SOUTH*.046,.01,.11,PALE,"cloth",SOUTH)
	hoop(clock+SOUTH*.053,.106,.008,GOLD,SOUTH)
	for i in 12:
		var r=Basis(SOUTH,i*PI/6.)
		board(clock+SOUTH*.054+r.y*.084,Vector3(.006,.019,.007),METAL,"iron",r)
	for s in [-1.,1.]:
		var u=Vector3(.577*s,.82,.0)
		pole(clock+u*.139,.067,.052,GOLD,"bronze",u)
		rod(clock-u*.079,clock-u*.166,.012)
	weather_tick=pivot(clock+SOUTH*.063,"HourHand")
	fixture(weather_tick,UP*.027,Vector3(.009,.061,.005),METAL)
	needle=pivot(clock+SOUTH*.068,"MinuteHand")
	fixture(needle,UP*.038,Vector3(.006,.078,.005),RED)
	sphere(clock+SOUTH*.073,.012,METAL)
	var p=BED+Vector3(.034,1.596,-.506)
	for j in [-1.,1.]:
		rod(p+EAST*.526*j+UP*.156,p+EAST*.526*j+UP*1.275,.012,GOLD,"bronze")
		hoop(p+EAST*.526*j+UP*.169,.027,.008,GOLD,SOUTH)
	board(p,Vector3(1.226,.348,.042),WALNUT)
	board(p+SOUTH*.026,Vector3(1.173,.282,.017),PINE,"enamel")
	text("白鹿河    /    24 号站",p+SOUTH*.041+UP*.051,.081,"f3ddb5")
	text("海 拔   180   米",p+SOUTH*.041-UP*.063,.057,"e0ac74")
	for j in [-1.,1.]:
		for t in [-1.,1.]:
			pole(p+SOUTH*.044+EAST*.549*j+UP*.112*t,.023,.011,GOLD,"bronze",SOUTH)

const PLUME=preload("res://scripts/lookout_plume.gdshader")
const FLAME=preload("res://scripts/lookout_flame.gdshader")
var chimney
var firebox
var stove_handle
var flue

func plume(size,small):
	var m=ShaderMaterial.new()
	m.shader=PLUME
	m.set_shader_parameter("turbulence",w.land.cloud.get_shader_parameter("jetstream"))
	m.set_shader_parameter("bounds",size)
	m.set_shader_parameter("flue",small)
	m.render_priority=-72
	var box=BoxMesh.new()
	box.size=size
	var node=_material_mesh(box,m,273. if small else 989.)
	node.cast_shadow=0
	return node

func _hearth():
	limit=168.
	var p=STOVE
	# Weathered stove, a real pipe through the ceiling and a rain cap outside.
	var pipe=p+Vector3(.127,1.195,.139)
	rod(pipe,pipe+UP*4.051,.127,"32302d","galvanized","round")
	for y in [.066,.866,1.549,1.696,2.563,3.416,3.883]:
		pole(pipe+UP*y,.071,.149,METAL,"iron")
	pole(pipe+UP*1.751,.132,.267,METAL,"iron")
	pole(pipe+UP*2.799,.618,.33,METAL,"galvanized",UP,"cone")
	pole(pipe+UP*4.067,.041,.245,PINE,"enamel")
	pole(pipe+UP*4.139,.135,.254,PINE,"enamel",UP,"cone")
	pole(pipe+UP*4.166,.083,.156,ICE,"frost",UP,"cone")
	chimney=plume(Vector3(8.,8.87,7.1),true)
	chimney.position=pipe+UP*(4.411+4.05)
	flue=chimney.material_override
	limit=75.
	var vent=p+UP*.716
	var outward=Vector3(-.813,0,-.582).normalized()
	var side=UP.cross(outward)
	var r=Basis(side,UP,outward)
	var panel=vent+outward*.371
	board(panel,Vector3(.536,.559,.101),"24262a","galvanized",r)
	board(panel+outward*.064,Vector3(.491,.515,.068),"4b4036","iron",r)
	board(panel+outward*.111,Vector3(.401,.352,.031),"1c1613","iron",r)
	for s in [-1.,1.]:
		board(panel+side*.217*s+outward*.122,Vector3(.032,.391,.061),"857451","bronze",r)
		board(panel+UP*.182*s+outward*.122,Vector3(.404,.039,.049),"a68654","bronze",r)
		pole(panel+side*.236+UP*.165*s+outward*.13,.104,.024,GOLD,"bronze",UP)
		for t in [-1.,1.]:
			pole(panel+side*.209*s+UP*.215*t+outward*.099,.033,.017,STEEL,"iron",outward,"pipe")
	fire=ShaderMaterial.new()
	fire.shader=FLAME
	fire.set_shader_parameter("turbulence",w.land.cloud.get_shader_parameter("jetstream"))
	firebox=fixture(root,panel+outward*.134,Vector3(.383,.327,.003),fire,.0,.0,"box",r)
	for i in range(-2,3):
		board(panel+outward*.146+side*i*.067,Vector3(.012,.388,.012),"242323","iron",r)
	rod(panel+outward*.154-side*.231,panel+outward*.254-side*.231,.024,GOLD,"bronze")
	stove_handle=pivot(panel+outward*.223-side*.231,"StoveLatch")
	fixture(stove_handle,-UP*.066,Vector3(.035,.178,.035),WALNUT,.2,.59,"round")
	for h in [.134,.396,.967,1.175]:
		hoop(p+UP*h,.394,.017,METAL,UP,"iron",36)
	pole(p+UP*1.223,.061,.415,"272829","iron")
	# A black enamel kettle and the loop of the lid.
	kettle=p+Vector3(-.136,1.253,-.076)
	pole(kettle+UP*.089,.171,.136,"394749","enamel")
	hoop(kettle+UP*.173,.132,.011,"151c1d",UP,"enamel")
	pole(kettle+UP*.191,.037,.11,METAL,"iron")
	pole(kettle+UP*.222,.032,.028,GOLD,"bronze")
	hoop(kettle+UP*.224,.118,.013,METAL,EAST,"iron",24)
	rod(kettle+EAST*.091+UP*.053,kettle+EAST*.189+UP*.207,.037,METAL,"enamel","round")
	rod(kettle+EAST*.19+UP*.207,kettle+EAST*.223+UP*.21,.025,GOLD,"bronze","round")
	# A bent wood rack and cut logs with visible end grain.
	var rack=VERTICAL+Vector3(2.025,.0,2.822)
	collider(rack+UP*.393,Vector3(1.259,.796,.777))
	board(rack+UP*.106,Vector3(1.282,.137,.791),WALNUT)
	for x in [-.59,.59]:
		for z in [-.34,.34]:
			board(rack+UP*.447+EAST*x+SOUTH*z,Vector3(.087,.889,.089),METAL,"iron")
		board(rack+UP*.819+EAST*x,Vector3(.088,.096,.749),METAL,"iron")
	for i in 4:
		for j in 5:
			if i==3 and j in [0,3]:continue
			var q=rack+Vector3(-.4+.194*j+between(-.016,.024),.263+.177*i,between(-.041,.042))
			var radius=between(.078,.099)
			var axis_vector=Vector3(between(-.057,.065),between(-.052,.028),1.).normalized()
			pole(q,.716,radius,["493323","62432c","6c4c38"][(i+j)%3],"timber",axis_vector,"pipe")
			pole(q,.72,radius*.864,LIGHT,"trim",axis_vector,"pipe")
			pole(q-axis_vector*.361,.009,radius*.342,OAK,"trim",axis_vector,"pipe")
	var axe=model("@wooden_axe_02",rack+Vector3(-.408,.942,.086),1.328,1.139)
	axe.rotate_x(.144)


func _kitchen():
	limit=58.
	# Low sideboard below the south lights. It never blocks the seated view.
	var side=VERTICAL+Vector3(.018,.0,2.742)
	collider(side+UP*.397,Vector3(1.652,.799,.671))
	for x in [-.749,.749]:
		for z in [-.247,.247]:
			board(side+Vector3(x,.397,z),Vector3(.103,.792,.111),WALNUT)
	for y in [.137,.767]:
		board(side+UP*y,Vector3(1.699,.091,.699),OAK,"trim")
	for j in 4:
		var box=side+Vector3(.598-.4*j,.423,.01)
		board(box,Vector3(.383,.551,.531),["7b5636","896748"][j%2])
		board(box-SOUTH*.273,Vector3(.32,.476,.037),PINE,"timber")
		pole(box-SOUTH*.304+UP*.074,.069,.027,GOLD,"bronze",SOUTH)
	var counter=side+UP*.813
	_book(counter+EAST*.079,.212,.29,.029,WALNUT,-.061)
	_book(counter+EAST*.099+UP*.034,.205,.294,.047,"3c5655",.162)
	for i in 3:
		var p=counter+Vector3(-.304-.18*i,.0,.141)
		var h=[.241,.212,.178][i]
		pole(p+UP*h*.5,h,.08,["536e59","894b36","a2a693"][i],"enamel")
		pole(p+UP*(h+.023),.036,.092,STEEL,"iron")
		pole(p+UP*h*.57,.062,.081,"d5c4a2","cloth")
		text(["盐","茶","糖"][i],p+UP*h*.573-SOUTH*.084,.044,"592e1f",PI,true)
	var bottle=counter+Vector3(.617,.0,.12)
	pole(bottle+UP*.149,.286,.084,"526965","enamel")
	pole(bottle+UP*.271,.119,.065,"635544","bronze")
	sphere(bottle+UP*.216,.082,"535947","enamel")
	pole(bottle+UP*.332,.031,.061,METAL,"iron")
	_ceramic(counter+Vector3(.463,.0,-.14),EAST,.064,"c4c7b7",-SOUTH)
	var tray=counter+Vector3(-.489,.0,-.159)
	pole(tray+UP*.015,.033,.149,"a69e85","enamel")
	hoop(tray+UP*.041,.142,.011,"cdc4a7",UP,"enamel")
	for i in 3:
		var p=tray+axis(i*TAU/3.)*.063+UP*.088
		sphere(p,.056,["8a3020","a34322","be6932"][i],"cloth")
		rod(p+UP*.047,p+UP*.077+.008*EAST,.005,WALNUT,"timber")
	# Short folding stool by the worktop and two spare waxed boots at the entrance.
	var seat=VERTICAL+Vector3(-1.416,.0,2.457)
	collider(seat+UP*.257,Vector3(.598,.514,.499))
	for x in [-.214,.214]:
		for z in [-.218,.218]:
			var leg=seat+EAST*x+SOUTH*z
			strip(leg,leg+UP*.474-SOUTH*1.67*z,.064,WALNUT)
		pole(seat+EAST*x+UP*.232,.115,.021,GOLD,"bronze",EAST)
	board(seat+UP*.483,Vector3(.589,.079,.49),OAK,"trim")
	for i in 6:
		board(seat+UP*.533+EAST*(i-2.5)*.084,Vector3(.075,.033,.477),["b47751","954b36"][i%2],"timber")
	for j in 2:
		var foot=VERTICAL+Vector3(1.09+.187*j,.077,-2.642+j*.036)
		var r=Basis(UP,.281-j*.268)
		var shape=r.scaled_local(Vector3(.13,.139,.321))
		emit(k.meshes.ball,foot+UP*.023,shape,"553d2c","cloth")
		emit(k.meshes.ball,foot-UP*.032,r.scaled_local(Vector3(.141,.082,.343)),"23231d","cloth")
		pole(foot-r.z*.071+UP*.143,.299,.076,"45362a","cloth")
		pole(foot-r.z*.071+UP*.299,.014,.076,"211a17","cloth")
		hoop(foot-r.z*.071+UP*.307,.075,.012,"66472f",UP,"cloth")
		for i in 4:
			rod(foot+UP*(.109+i*.028)+r.z*.012-r.x*.029,foot+UP*(.127+i*.028)+r.z*.012+r.x*.029,.004,PALE,"cloth")
	var tank=VERTICAL+Vector3(3.564,.0,.521)
	collider(tank+UP*.441,Vector3(.647,.854,.647))
	pole(tank+UP*.421,.796,.303,PINE,"enamel")
	for y in [.069,.803,.409]:hoop(tank+UP*y,.303,.021,METAL,UP,"iron")
	pole(tank+UP*.829,.046,.313,STEEL,"iron")
	pole(tank+UP*.876,.054,.073,GOLD,"bronze")
	rod(tank+UP*.301-EAST*.294,tank+UP*.301-EAST*.412,.024,GOLD,"bronze")
	rod(tank+UP*.295-EAST*.412,tank+UP*.216-EAST*.412,.023,GOLD,"bronze")
	text("饮用水",tank+UP*.614-EAST*.31,.086,PALE,PI*.5)

func _relics():
	limit=69.
	# Two suspended shades and a wire cage for the oil lantern.
	for point in [VERTICAL+Vector3(.28,2.324,.371),VERTICAL+Vector3(-2.36,2.265,-1.692)]:
		rod(point+UP*.14,Vector3(point.x,DECK+3.,point.z),.012,METAL)
		pole(point+UP*.151,.131,.067,GOLD,"bronze")
		pole(point+UP*.083,.167,.297,PINE,"enamel",UP,"cone")
		hoop(point,.296,.014,GOLD)
		pole(point-UP*.007,.049,.248,"e2d1a4","enamel")
		emit(k.meshes.ball,point-UP*.081,Basis.IDENTITY.scaled_local(Vector3(.133,.189,.133)),"ffd798","lens")
		for j in 5:
			var v=axis(j*TAU/5.)
			rod(point+v*.104,point+v*.103-UP*.169,.006)
		hoop(point-UP*.172,.104,.007,METAL,UP,"iron")
	var p=VERTICAL+Vector3(3.544,.749,-1.149)
	pole(p,.164,.052,"ffb051","lens")
	lamp(p-EAST*.214,.542,2.937,"ffb360")
	# A coil of hemp, a spare mallet, and the satchel on the crate.
	var coil=VERTICAL+Vector3(3.532,.514,-.652)
	for i in 7:
		hoop(coil+UP*(.014+.02*i),.17+.013*sin(i*2.051),.014,"ad8055",UP,"cloth",23)
	rod(coil-SOUTH*.092-EAST*.169,coil+UP*.012-SOUTH*.18-EAST*.281,.014,OAK,"cloth")
	for s in [-1.,1.]:
		rod(coil+UP*.016+SOUTH*.151*s,coil+UP*.171+SOUTH*.151*s,.013,"664329","cloth")
	var baggage=VERTICAL+Vector3(3.526,.701,-1.58)
	emit(k.meshes.ball,baggage,Basis.IDENTITY.scaled_local(Vector3(.502,.397,.376)),"4e5545","cloth")
	for z in [-.074,.071]:
		hoop(baggage+SOUTH*z,.199,.017,WALNUT,SOUTH,"cloth",19)
	board(baggage-EAST*.212,Vector3(.051,.161,.182),"725237","cloth")
	pole(baggage-EAST*.241,.017,.023,GOLD,"bronze",EAST)
	var hat=VERTICAL+Vector3(3.938,1.691,-2.49)
	strip(hat+EAST*.13,hat-EAST*.11,.042,WALNUT)
	var n=Vector3(-1.,.146,-.173).normalized()
	pole(hat+n*.102,.022,.213,"80613a","cloth",n)
	pole(hat+n*.15,.111,.129,"96754e","cloth",n)
	pole(hat+n*.125,.033,.135,"422d1f","cloth",n)
	hoop(hat+n*.103,.206,.009,WALNUT,n,"cloth")

var _tubes=[]
var _liaisons=[]
var _notes=[]
var _period=3.4
var _gaps=0.
var _pulse=2.
var direction=.0
var speed=3.73

func _weather_station():
	limit=892.
	var mast=VERTICAL+UP*5.083
	pole(mast+UP*1.832,4.603,.059,"2f3939","galvanized")
	pole(mast+UP*.189,.762,.174,METAL,"iron",UP,"cone")
	for h in [.151,.36,1.238,2.22,3.123,3.424,4.103]:
		pole(mast+UP*h,.074,.092,GOLD,"bronze")
	for sign_x in [-1.,1.]:
		for sign_z in [-1.,1.]:
			var p=mast+Vector3(4.32*sign_x,-1.418,3.66*sign_z)
			var top=mast+UP*1.812
			rod(p,top,.012,"697572","iron")
			rod(p,p.lerp(top,.088),.028,METAL,"iron")
			pole(p,.336,.067,GOLD,"bronze")
	# Distinctive top light and a horizontal aerial. Operates when the fuse is in.
	alarm=k.uniform("fa3e21",.245,.29,1.12).duplicate()
	warning=fixture(root,mast+UP*4.238,Vector3(.168,.226,.168),alarm,.0,.0,"round")
	pole(mast+UP*4.377,.057,.116,METAL,"iron")
	rod(mast+UP*4.414,mast+UP*5.134,.019,GOLD,"bronze")
	rod(mast+UP*1.34-EAST*1.372,mast+UP*1.34+EAST*1.372,.033,METAL,"iron")
	for i in range(-3,4):
		if i==0:continue
		var p=mast+UP*1.34+EAST*.427*i
		var length=.853-absf(i)*.106
		rod(p-SOUTH*length,p+SOUTH*length,.019,STEEL,"iron")
	# Cardinal dials, a trailing vane and a three-cup anemometer.
	limit=270.
	hoop(mast+UP*2.263,.614,.026,GOLD,UP,"bronze",27)
	for i in 4:
		var v=axis(i*PI*.5)
		var p=mast+UP*2.264+v*.782
		rod(mast+UP*2.264,p,.022,GOLD,"bronze")
		text(["E","S","W","N"][i],p+UP*.111,.206,PALE,-PI*.5-i*PI*.5,true).double_sided=true
	rudder=pivot(mast+UP*2.824,"WindVane")
	fixture(rudder,ZERO,Vector3(2.32,.082,.084),GOLD,.714,.417)
	fixture(rudder,EAST*.933,Vector3(.471,.412,.04),RED,.343,.57)
	for side in [-1.,1.]:
		fixture(rudder,-EAST*1.01+UP*.116*side,Vector3(.415,.061,.063),GOLD,.575,.477,"box",Basis(SOUTH,side*.649))
	fixture(rudder,ZERO,Vector3(.157,.388,.157),PINE,.364,.542,"round")
	rotor=pivot(mast+UP*3.674,"Anemometer")
	fixture(rotor,ZERO,Vector3(.184,.356,.184),PINE,.443,.417,"round")
	for j in 3:
		var rot=Basis(UP,j*TAU/3.)
		fixture(rotor,rot.x*.384,Vector3(.806,.039,.04),GOLD,.617,.352,"box",rot)
		fixture(rotor,rot.x*.763,Vector3(.33,.315,.278),"966b38",.614,.426,"ball",rot)
		fixture(rotor,rot.x*.763+rot.z*.089,Vector3(.306,.039,.307),"252320",.472,.614,"round",rot*Basis(EAST,PI*.5))
	limit=83.
	# Hollow brass tubes around a wooden clapper, suspended by individual lines.
	var anchor=Vector3(3.865,DECK+2.895,FRONT-.798)
	rod(anchor,anchor-UP*.247,.009,GOLD,"bronze")
	var p=anchor-UP*.23
	pole(p,.042,.167,WALNUT,"trim")
	hoop(p,.165,.014,GOLD)
	bell=pivot(p,"CedarClapper")
	fixture(bell,-UP*.429,Vector3(.009,.884,.009),GOLD,.6,.416,"pipe")
	fixture(bell,-UP*.51,Vector3(.129,.079,.129),WALNUT,.141,.614,"ball")
	fixture(bell,-UP*.887,Vector3(.093,.219,.021),PAINT,.247,.542)
	for i in 6:
		var start=p+axis(i*TAU/6.)*.125
		var tube=pivot(start,"Resonator%d"%i)
		var span=.28+.053*i
		fixture(tube,-UP*.14,Vector3(.007,.277,.007),"69452b",.143,.651,"pipe")
		fixture(tube,-UP*(.249+span*.5),Vector3(.035,span,.035),GOLD,.713,.335,"pipe")
		fixture(tube,-UP*(.252+span),Vector3(.028,.012,.028),METAL,.547,.482,"pipe")
		_tubes.append(tube)
		if i>=4:continue
		var source=AudioStreamPlayer3D.new()
		source.stream=load("res://assets/aviation/bell.wav")
		source.position=p-UP*.419
		source.unit_size=6.61
		source.max_distance=38.
		source.volume_db=-22.2-i*.67
		source.pitch_scale=[1.311,1.632,1.95,2.47][i]
		root.add_child(source)
		_notes.append(source)
	# Roof-fed lead down to an analogue wind speed dial behind the receiver.
	var meter=RADIO+Vector3(-.483,2.067,.285)
	pole(meter,.141,.16,PINE,"enamel",EAST)
	pole(meter+EAST*.087,.027,.144,PALE,"cloth",EAST)
	hoop(meter+EAST*.114,.138,.008,GOLD,EAST)
	for j in range(-6,7):
		var r=Basis(EAST,j*.361)
		board(meter+EAST*.111+r.y*.106,Vector3(.009,.023,.005),METAL,"iron",r)
	wind_meter=pivot(meter+EAST*.112,"WindDial")
	fixture(wind_meter,UP*.054,Vector3(.013,.116,.009),RED)
	rod(meter+UP*.156,meter+UP*.836,.018,GOLD,"bronze")
	text("m/s",meter+EAST*.114-UP*.058,.034,METAL,PI*.5,true)

func _chime(dt):
	_pulse+=dt
	_period-=dt
	if _period<.0:
		_period=between(9.23,20.91)-speed*.324
		_pulse=.0
		_gaps=0.
		_liaisons=[random.randi_range(0,1),random.randi_range(2,3),random.randi_range(0,2)] if speed>3.76 else [random.randi_range(1,3)]
	_gaps-=dt
	if _gaps<=.0 and not _liaisons.is_empty():
		var i=_liaisons.pop_front()
		_gaps=between(.136,.392)
		if not w.g.testing:_notes[i].play()
	var swing=.022*sin(_time*2.31)+.146*exp(-_pulse*1.613)*sin(_pulse*11.867)
	bell.rotation.z=swing
	bell.rotation.x=-.376*swing+.053*sin(_time*1.617)
	for j in _tubes.size():
		var t=_tubes[j]
		t.rotation.z=-swing*.312+.018*sin(_time*3.281+j*.629)

func settle():
	_open=1. if window_open else .0
	_shut=1. if door_open else .0
	_power=1. if live else .0
	_heat=1. if warm else .0
	step(.0)

func silence():
	for source in _notes:source.stop()
	_liaisons.clear()
	_period=between(3.,7.)
	_pulse=30.

func step(dt):
	_time+=dt
	_shut=move_toward(_shut,1. if door_open else .0,dt*1.223)
	_open=move_toward(_open,1. if window_open else .0,dt*.825)
	_power=move_toward(_power,1. if live else .0,dt*1.93)
	_heat=move_toward(_heat,1. if warm else .0,dt*.738)
	door.position.x=ENTRY-1.826*smoothstep(.0,1.,_shut)
	sash.rotation.z=-1.374*smoothstep(.0,1.,_open)
	crank.rotation.x=-_open*TAU*1.611
	var wet=w.weather.level
	var night=w.land.night
	var dist=w.g.player.position.distance_squared_to(centre+VERTICAL)
	var t=w.g.clock_s
	speed=3.51+wet*3.894+1.058*sin(t*.73)+.721*sin(t*.411)+.561*sin(t*.12+1.48)
	direction=.304+.17*sin(t*.316)+.053*cos(t*.725)
	rotor.rotation.y=wrapf(rotor.rotation.y+dt*speed*.753,-PI,PI)
	rudder.rotation.y=direction
	alarm.emission_energy_multiplier=.182+_power*(.57+night*3.55)*pow(maxf(.0,sin(_time*2.6)),6.)
	chimney.visible=_heat>.004 and dist<278.*278.
	if chimney.visible:
		flue.set_shader_parameter("power",_heat)
		flue.set_shader_parameter("night",night)
		flue.set_shader_parameter("clock",t)
		flue.set_shader_parameter("breeze",Vector2(cos(direction),-sin(direction)))
	if dist>141.*141. and dt>0.:return
	if absf(_last_weather-wet)>.015:
		_last_weather=wet
		shade.set_shader_parameter("wet",wet*.83)
	wind_meter.rotation.x=lerpf(2.041,-2.041,speed/12.)
	weather_tick.rotation.z=-w.hour*PI/6.
	needle.rotation.z=-fposmod(w.hour,1.)*TAU
	stove_handle.rotation.z=.075+(1.-_heat)*1.414
	fuse.visible=live
	pilot.albedo_color=Color("4b2421").lerp(Color("a8f5aa"),_power)
	pilot.emission=pilot.albedo_color
	pilot.emission_energy_multiplier=.363+_power*(1.932+.072*sin(t*7.621))
	fire.set_shader_parameter("power",_heat)
	if dist<42.*42.:_chime(dt)
	var day=.798+.847*night
	for row in lights:
		var bulb=row[0]
		var phase=t*5.613+row[2]
		var pulse=.036*sin(phase)+.024*sin(phase*2.136)
		if bulb==stove_light:
			bulb.light_energy=row[1]*_heat*(.768+pulse*2.6)
		else:
			var light_scale=day if absf(bulb.position.z)>3.38 else (.814+.381*night)
			bulb.light_energy=row[1]*(light_scale+pulse)
