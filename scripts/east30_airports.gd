extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Three small airports. The collision floor and marker coordinates stay live.
# The terminal, runways and cargo train stream from four reusable mesh packs.
const F=preload("res://scripts/east30_airfield.gd")
const ASSETS="res://assets/east30_air/"
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const RUNS={4:"strip",6:"isle"}
const NAMES={4:"澄  湾  通  航   ·   C H E N G W A N",5:"白 帆 湖    /    水 上 航 站",6:"西 屿 机 场    ·    I B E R A"}
const ARRIVAL={4:"芦湾方向     ↖     离场通道",5:"沿栈桥回岸    ↑    白帆湖北岸",6:"西屿环线    ↑    机场路"}
const SERVICE=101
var w
var k
var desk=[]
var post=[]
var depots=[]
var passenger=[]
var finish=ShaderMaterial.new()
var builds=[]
var requested={}
var ready={}
var winds=[]
var lamps=[]
var timer=.0
var dark=-1.
var wet=-1.
var local=Vector3.INF
var step_time=.0

func _init(world):
	w=world
	k=world.places.k
	finish.shader=preload("res://scripts/east30_air_surface.gdshader")
	for pair in [["asphalt","worn_asphalt_Diffuse"],["relief","worn_asphalt_nor_gl"],["stone","concrete_pavement_02_Diffuse"],["wood","wood_table_001_Diffuse"],["oxide","rusty_metal_02_Diffuse"]]:
		finish.set_shader_parameter(pair[0],load("res://assets/"+pair[1]+".jpg"))
	var old=k.frame
	var area=k.region
	for id in [4,5,6]:
		k.region=31340+id
		var group=Node3D.new()
		group.name=["澄湾通航","白帆浮式航站","西屿机场"][id-4]
		w.root.add_child(group)
		depots.append(group)
		if id==5:_pontoon(group)
		else:_land(id,group)
		_access(id,group)
	k.frame=old
	k.region=area

func _track(group,resource,key,dist,p=Vector3.ZERO,yaw=.0):
	var transform0=k.frame*Transform3D(Basis(UP,yaw),p)
	builds.append({"parent":group,"asset":resource,"piece":key,"dist":dist,"pose":transform0})

func _request(name):
	if requested.has(name) or ready.has(name):return
	var path=ASSETS+name+".res"
	if ResourceLoader.has_cached(path):
		ready[name]=load(path)
		return
	if StreamJobs.request(path)==OK:requested[name]=path

func _show(position,force=false):
	for row in builds:
		if force or position.distance_squared_to(row.pose.origin)<pow(row.dist+612.,2.):_request(row.asset)
	for name in requested.keys():
		var path=requested[name]
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS and not force:continue
		ready[name]=StreamJobs.take(path)
		requested.erase(name)
	for i in range(builds.size()-1,-1,-1):
		var row=builds[i]
		if not ready.has(row.asset):continue
		var n=MeshInstance3D.new()
		n.mesh=ready[row.asset].get_meta(row.piece)
		n.transform=row.pose
		n.material_override=finish
		n.visibility_range_end=row.dist
		n.visibility_range_end_margin=minf(34.,row.dist*.08)
		if row.piece in ["strip","isle","starboard","port"]:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		row.parent.add_child(n)
		builds.remove_at(i)

func _mark(text,location,height,yaw=PI*.5,range_m=48.,tint="fff1cf"):
	var n=k.label3(text,location,height,tint,yaw)
	n.visibility_range_end=range_m
	n.visibility_range_end_margin=minf(6.,range_m*.08)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func _lamp(p):
	var lamp=k.lamp(p,"ffe3af",.0,8.)
	lamps.append(lamp)

func _sock(p):
	k.solid(p+UP*2.65,Vector3(.118,5.31,.118))
	var mount=Node3D.new()
	mount.transform=k.frame*Transform3D(Basis.IDENTITY,p+UP*5.061)
	w.root.add_child(mount)
	var pole=CylinderMesh.new()
	pole.top_radius=.041
	pole.bottom_radius=.066
	pole.height=5.37
	var shaft=MeshInstance3D.new()
	shaft.mesh=pole
	shaft.material_override=k.uniform("a3a59c",.6,.49)
	shaft.transform=k.frame*Transform3D(Basis.IDENTITY,p+UP*2.629)
	shaft.visibility_range_end=503.
	w.root.add_child(shaft)
	for i in 8:
		var sleeve=CylinderMesh.new()
		sleeve.top_radius=.335-.029*i
		sleeve.bottom_radius=sleeve.top_radius-.029
		sleeve.height=.416
		sleeve.cap_top=false
		sleeve.cap_bottom=false
		sleeve.radial_segments=14
		sleeve.rings=1
		var cloth=MeshInstance3D.new()
		cloth.mesh=sleeve
		cloth.material_override=k.uniform("ee6838" if i%2==0 else "f0ead4")
		cloth.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		cloth.visibility_range_end=414.
		mount.add_child(cloth)
	winds.append(mount)

func _counter(_id,point,at_lake):
	var sign0=-1. if at_lake else 1.
	var scale0=.89 if at_lake else 1.
	var surface=point+UP*(1.006 if at_lake else .981)
	var radio=surface+Z*.746*sign0-X*.15
	k.model("vintage_radio_transceiver",radio,PI*.5,Vector3.ONE*1.25,62.)
	k.model("wooden_crate_02",point-Z*2.235*sign0-X*.618,.13,Vector3.ONE*.721,51.)
	var tip=surface+X*(.579*scale0)
	desk.append(k.frame*tip)
	var face=.653 if at_lake else .79
	_mark("E   调 度 通 话",point+X*face+UP*(.552 if at_lake else .499),.177)
	_mark("01      飞  行  调  度",point+X*(.659 if at_lake else .942)+UP*(2.505 if at_lake else 2.475),.186)
	_lamp(point+X*.54+UP*2.096)

func _cargo(group,point,at_lake):
	var surface=point+UP*(1.005 if at_lake else .984)
	var tip=surface+X*(.483 if at_lake else .597)
	post.append(k.frame*tip)
	_track(group,"ramp","mail",91.,surface+Z*.079-X*.13,PI)
	var face=.653 if at_lake else .796
	_mark("E   取 件  /  交 寄",point+X*face+UP*(.552 if at_lake else .499),.171)
	_mark("02     航  邮  货  运",point+X*(.659 if at_lake else .943)+UP*(2.506 if at_lake else 2.475),.188)
	_lamp(point+X*.54+UP*2.101)

func _land(id,group):
	var island=id==F.ISLAND
	var center=F.ISLE if island else F.BASE
	var length=213. if island else F.RUN.y
	var width=16. if island else F.RUN.x
	var side=1. if island else -1.
	var park=118. if island else 170.
	var court=F.COURT if island else F.HOUSE
	k.at(center,PI*.5 if island else .0)
	_track(group,"runway",RUNS[id],1734.)
	k.solid(-UP*.088,Vector3(2.*width,.176,2.*length))
	var deck_width=23. if island else 20.
	var span=40. if island else 20.
	var diff=court.y-center.y
	var distance=52. if island else 38.
	k.solid(Vector3(side*distance,diff-.173,park),Vector3(deck_width*2.,.346,span*2.))
	var runway_end=distance-deck_width
	k.solid(Vector3(side*(width+runway_end)*.5,-.095,park),Vector3(runway_end-width+.016,.192,17.786))
	for s in [-1.,1.]:
		var sign0=Vector3(s*(width+.79),.418,park-23.9)
		for face in [-1.,1.]:
			_mark("A1   "+("27" if island else "36"),sign0+Z*face*.081,.243,.0 if face>0 else PI,106.,"ffdd77")
	k.at(court,-PI*.5 if island else .0)
	_track(group,"terminal","coast" if island else "gate",861.)
	_track(group,"ramp","train",201.,Vector3(8.18,.024,12.684),-.32)
	_track(group,"ramp","fuel",156.,Vector3(6.854,.0,-11.17))
	k.solid(Vector3(8.766,.553,11.058),Vector3(1.913,1.106,6.349),null,Vector3(.0,-.32,.0))
	k.solid(Vector3(6.854,.962,-11.17),Vector3(2.462,1.924,1.872))
	_mark("100 LL",Vector3(7.273,1.197,-11.17),.146,PI*.5,26.)
	for sign0 in [-1.,1.]:
		k.solid(Vector3(-7.11,1.881,8.042*sign0),Vector3(4.976,3.774,11.99))
		k.solid(Vector3(.86,.489,4.871*sign0),Vector3(1.67,.978,3.711))
		k.solid(Vector3(-.241,.461,10.789*sign0),Vector3(.683,.918,3.441))
		for z in [2.68,8.496,13.88]:
			k.solid(Vector3(2.318,1.792,z*sign0),Vector3(.281,3.59,.281))
			k.solid(Vector3(-8.538,1.792,z*sign0),Vector3(.281,3.59,.281))
		_lamp(Vector3(-1.84,3.22,10.77*sign0))
	k.solid(Vector3(-3.11,4.17,.0),Vector3(14.22,.443,29.83))
	k.solid(Vector3(-6.32,7.462,-10.72),Vector3(3.52,8.14,3.49))
	_counter(id,Vector3(.86,.0,4.871),false)
	_cargo(group,Vector3(.86,.0,-4.871),false)
	_mark(NAMES[id],Vector3(3.976,3.342,.0),.548,PI*.5,196.)
	_mark(ARRIVAL[id],Vector3(3.716,3.343,.0),.293,-PI*.5,72.)
	_sock(Vector3(10.31,.0,-15.42))
	k.model("portable_generator",Vector3(4.919,.0,-12.42),-.34,Vector3.ONE*1.26,81.)
	k.model("wooden_crate_02",Vector3(.372,.0,-7.245),-.46,Vector3.ONE*.961,69.)
	passenger.append(k.frame*Vector3(4.17,.0,.0))

func _pontoon(group):
	k.at(F.PIER)
	_track(group,"pontoon","pier",851.)
	k.solid(Vector3(.0,-.153,-47.786),Vector3(3.72,.306,92.45))
	k.solid(Vector3(.0,-.153,-.29),Vector3(8.24,.306,2.59))
	k.solid(Vector3(-7.275,-.153,-71.),Vector3(10.872,.306,15.856))
	var slope=atan2(.898,14.)
	k.solid(Vector3(.0,.293,-101.01),Vector3(3.71,.312,14.078),null,Vector3(slope,.0,.0))
	k.solid(Vector3(.0,.697,-108.809),Vector3(3.71,.282,1.708),null,Vector3(-.073,.0,.0))
	for s in [-1.,1.]:
		if s>0:k.solid(Vector3(1.821*s,.429,-49.887),Vector3(.125,.891,88.35))
		else:_left_rail()
		k.solid(Vector3(1.821*s,.884,-101.),Vector3(.125,.873,14.09),null,Vector3(slope,.0,.0))
		k.solid(Vector3(-7.11,.454,-71.+7.744*s),Vector3(10.561,.908,.081))
		k.solid(Vector3(-8.511,1.577,-71.+6.16*s),Vector3(5.621,3.154,.111))
		k.solid(Vector3(-6.286,.501,-71.+2.681*s),Vector3(1.31,1.003,3.491))
		for z in [4.508,6.136]:k.solid(Vector3(-4.783,1.611,-71.+s*z),Vector3(.177,3.221,.177))
		for z in [16.73,42.18,84.51]:_lamp(Vector3(1.388*s,1.52,-z))
	k.solid(Vector3(-10.535,1.622,-71.),Vector3(1.614,3.259,12.34))
	k.solid(Vector3(-12.36,.497,-71.),Vector3(.127,.994,15.521))
	k.solid(Vector3(-8.008,3.328,-71.),Vector3(8.47,.471,13.641))
	_counter(5,Vector3(-6.286,.0,-68.319),true)
	_cargo(group,Vector3(-6.286,.0,-73.681),true)
	_mark(NAMES[5],Vector3(-3.774,2.679,-71.),.342,PI*.5,113.)
	_sock(Vector3(-11.822,.0,-77.763))
	passenger.append(k.frame*Vector3(.0,.0,-71.))
	# Colour pairs at the two thresholds, then every 72 m down the run.
	for j in 13:
		var x=-322.+j*72.
		for s in [-1.,1.]:
			var at=Vector3(x,-.708,4.+s*18.34)
			_track(group,"pontoon","port" if s<.0 else "starboard",334.,at)

func _gate(x,z,angle,main,under,width0=2.79,level=null):
	var point=Vector3(x,w.height(x,z) if level==null else level,z)
	var face=Z.rotated(UP,angle)
	for s in [-1.,1.]:
		k.solid(point+UP*1.261+UP.cross(face)*width0*.392*s,Vector3(.121,2.534,.121))
	k.solid(point+UP*2.138,Vector3(width0,.8,.136),null,Vector3(.0,angle,.0))
	_mark(main,point+UP*2.307+face*.078,.211,angle,47.)
	_mark(under,point+UP*1.977+face*.078,.145,angle,39.,"e6ecc6")

func _access(id,group):
	k.at()
	match id:
		F.LAND:
			_track(group,"access","curb",614.,F.BASE)
			_gate(5564.7,1982.4,.0,"航站楼   →","调度   /   航邮   /   登机",2.87,2.5)
			k.solid(Vector3(5569.48,2.473,1982.),Vector3(5.209,.256,2.74),null,Vector3(.0,.0,.014))
		F.WATER:
			_track(group,"access","lake",508.,F.PIER)
			_gate(9731.269,-2085.,PI,"白帆水上航站","前行 166 米   /   登机栈桥")
			_gate(9724.721,-1967.,.0,"林间步道","前行 120 米   /   108 路")
		F.ISLAND:
			_track(group,"access","island",479.,F.COURT)
			_gate(-980.411,6505.42,PI,"西屿机场","航邮   /   调度   /   停车",2.602)
			_gate(-1018.379,6538.,PI*.5,"自助整备","R   轮胎   /   玻璃水",2.552,2.684)
			k.solid(Vector3(-1017.896,3.442,6538.),Vector3(.476,1.514,1.308))

func _left_rail():
	k.solid(Vector3(-1.821,.429,-34.376),Vector3(.125,.891,57.282))
	k.solid(Vector3(-1.821,.429,-86.524),Vector3(.125,.891,14.976))

func select(p):
	for j in desk.size():
		if p.distance_squared_to(desk[j])<7.326:return j+4
		if p.distance_squared_to(post[j])<7.326:return j+SERVICE
	return -1

func step(dt,clock):
	var p=w.g.player.position
	timer-=dt
	if timer<=.0 or local.distance_squared_to(p)>82.*82.:
		timer=.236
		local=p
		if not builds.is_empty():_show(p)
		if absf(dark-w.land.night)>.024:
			dark=w.land.night
			finish.set_shader_parameter("night",dark)
			for lamp in lamps:
				lamp.visible=dark>.073
				lamp.light_energy=2.38*dark
		if absf(wet-w.weather.wet)>.058:
			wet=w.weather.wet
			finish.set_shader_parameter("wet",wet)
	step_time-=dt
	if step_time>.0:return
	step_time=.043
	for mast in winds:
		mast.visible=p.distance_squared_to(mast.position)<452.*452.
		if not mast.visible:continue
		mast.rotation.y=.97+sin(clock*.58)*.29+.105*sin(clock*.95)
		var a=Vector3.ZERO
		var j=0.
		for piece in mast.get_children():
			var b=1.324-.31*smoothstep(.0,1.,j/8.)+.14*w.weather.level
			piece.rotation.z=b+.136*sin(clock*4.376-j*.856)
			var delta=piece.basis.y*(-.392)
			piece.position=a+delta*.5
			a+=delta
			j+=1.
