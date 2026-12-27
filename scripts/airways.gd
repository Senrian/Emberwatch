extends RefCounted
# Local -Z always points down the take-off roll. West field lands towards the
# mountain and departs into the valley, as the northern end is a short shelf.
const FIRST=31
const Field=preload("res://scripts/east30_airfield.gd")
const CENTRES=[Vector3(-1112,75,2504),Vector3(-2312,328,-1368),Vector3(-792,132,-1080),Vector3(1824,39,212),Vector3(5630,2.55,1812),Vector3(9866,181,-1844),Vector3(-1112,2.65,6608)]
const HEADINGS=[-PI*.5,PI,PI*.5,PI,.0,-PI*.5,PI*.5]
const TITLES=["潮风机场","云岭机场","雪原机场","东湾机场","澄湾机场","白帆水上机场","西屿机场"]
const COATS=["45776c","995638","617985","416392"]
const NUMBERS=["09","18","27","18"]
var w
var g
var k
var stations=[]
var winds=[]
var clock=0.
var origin=-1
var in_flight=false
var visits=0
const EAST_IDS=Field.EAST_IDS
const EAST_MAP=[Vector2(5630,1812),Vector2(9728,-1932),Vector2(-1112,6608)]
var choice=-1
var ports
var parcels=preload("res://scripts/east30_air_mail.gd").new()

func pick(id:int):
	if id in EAST_IDS:id=4+EAST_IDS.find(id)
	choice=id if id in [4,5,6] else -1

static func entry(i):return i>=FIRST and i<FIRST+4

static func frame(i):
	return Transform3D(Basis(Vector3.UP,HEADINGS[i]),CENTRES[i])

static func park(i):
	if i==4:return Vector3(5630,2.55,1982)
	if i==5:return Field.MOORING
	if i==6:return Field.ISLE_BAY
	return frame(i)*Vector3(0,.05,138.)

static func field(p):
	if p.x>4096. or p.z>4096.:return Field.runway(p)
	for i in 4:
		var delta=p-CENTRES[i]
		if absf(delta.y)>4. or delta.length_squared()>246.*246.:continue
		var a=frame(i).basis.inverse()*delta
		if absf(a.x)<=16.3 and absf(a.z)<241.:return i
	return -1

static func reserved_area(x,z,margin=0.):
	if x>4096. or z>4096.:return Field.reserved(x,z,margin)
	# Inline the two rotations on this path, used by the tree sampler.
	for i in 4:
		var u=absf(x-CENTRES[i].x)
		var v=absf(z-CENTRES[i].z)
		if maxf(u,v)>478.+margin:continue
		var along=u if i%2==0 else v
		var across=v if i%2==0 else u
		if across<61.+margin and along<275.+margin:return true
		if across<39.+margin and along<478.+margin:return true
	return false

func _init(world):
	w=world
	g=w.g
	k=w.places.k
	for i in 4:_build(i)
	ports=preload("res://scripts/east30_airports.gd").new(world)
	stations.append_array(ports.desk)

func _build(i):
	k.at(CENTRES[i],HEADINGS[i])
	k.region=367+i
	var ground=k.frame
	var surface=PlaneMesh.new()
	surface.size=Vector2(33,476)
	var tarmac=StandardMaterial3D.new()
	tarmac.albedo_texture=preload("res://assets/aviation/strip.jpg")
	tarmac.normal_enabled=true
	tarmac.normal_texture=preload("res://assets/worn_asphalt_nor_gl.jpg")
	tarmac.normal_scale=.34
	tarmac.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tarmac.roughness=.8
	var apron=MeshInstance3D.new()
	apron.mesh=surface
	apron.material_override=tarmac
	apron.transform=ground*Transform3D(Basis.IDENTITY,Vector3.UP*.047)
	w.root.add_child(apron)
	for side in [-1.,1.]:
		for j in range(-17,18):
			if side<0 and absf(j*13.-138.)<14.:continue
			var p=Vector3(side*16.85,.14,j*13)
			k.b(p,Vector3(.183,.263,.19),"4d5150","rust","pipe")
			k.b(p+Vector3.UP*.159,Vector3(.158,.159,.158),"ffdda2" if abs(j)<14 else "ff8047","glow","ball")
		for j in range(-7,8):
			k.b(Vector3(j*2,.14,side*228.),Vector3(.231,.126,.236),"7fffce" if side>0 else "fe7d59","glow")
		for j in 3:
			for n in [-1.,0.,1.]:k.b(Vector3(n*3.,.24,side*(241.+j*9.)),Vector3(.17,.22,.2),"ffeed4","glow")
	# Taxiway and a modest covered terminal, with a working telephone for
	# calling the single persistent aircraft to a runway reached on foot.
	k.b(Vector3(-37.,.015,138),Vector3(41,.055,34),"aea79b","tar")
	for j in 10:k.b(Vector3(-17.8-2*j,.05,138.),Vector3(1.1,.013,.12),"e3b667")
	for s in [-1.,1.]:
		k.b(Vector3(-26.,.057,138.+s*10.),Vector3(18,.012,.135),"daa34f")
		for j in 4:k.b(Vector3(-17.-5.*j,.136,138.+s*11),Vector3(.145,.21,.145),"439ae3","glow","ball")
	var hub=Vector3(-39.,0,138.)
	for corner in [-1,1]:
		for side in [-1.,1.]:
			var q=hub+Vector3(corner*3.5,1.81,side*6.7)
			k.b(q,Vector3(.172,3.63,.171),"a7a397","rust")
			k.solid(q,Vector3(.194,3.63,.192))
			k.b(q-Vector3.UP*1.31,Vector3(.19,.87,.19),"d5ae4e","steel")
			k.b(q+Vector3(-corner*.61,1.42,0),Vector3(1.68,.127,.126),"725e4c","timber","box",Vector3(0,0,-corner*.78))
		k.b(hub+Vector3(corner*1.93,3.94,0),Vector3(4.21,.19,14.92),COATS[i],"steel","box",Vector3(0,0,-corner*.204))
		if i in [1,2]:k.b(hub+Vector3(corner*1.93,4.061,0),Vector3(4.2,.126,14.94),"e8edf0","frost","box",Vector3(0,0,-corner*.204))
		k.b(hub+Vector3(-3.5,1.44,corner*3.5),Vector3(.22,2.86,6.49),"865538","timber")
		k.solid(hub+Vector3(-3.5,1.44,corner*3.5),Vector3(.22,2.86,6.49))
	k.b(hub+Vector3(3.64,3.02,0),Vector3(.18,1.013,13.97),COATS[i],"steel")
	k.label3(TITLES[i]+"     /     "+NUMBERS[i]+"      ·      海 燕 航 邮",hub+Vector3(3.75,3.01,0),.438,"ffecbb",PI*.5)
	for j in [-1,1]:
		k.lamp(hub+Vector3(.63,2.76,j*3.72),"ffd498",2.4,6.5)
		k.b(hub+Vector3(.63,3.242,j*3.72),Vector3(.23,.057,2.381),"ffedbf","glow")
		k.model("wooden_crate_02",hub+Vector3(-1.23,.057,j*5.816),j*.17,Vector3.ONE*1.35,110)
	k.model("wooden_table_02",hub+Vector3(.86,.053,0),PI*.5,Vector3(1.94,1.,1.31),105)
	k.solid(hub+Vector3(.86,.486,0),Vector3(.83,.87,2.03))
	k.model("vintage_radio_transceiver",hub+Vector3(.905,.887,0),PI*.5,Vector3.ONE*1.22,76)
	k.label3("航 站 调 度",hub+Vector3(1.27,.61,0),.163,"ffe2a9",PI*.5)
	stations.append(ground*(hub+Vector3(1.18,1.13,0)))
	k.model("portable_generator",hub+Vector3(-1.72,0,2.42),.17,Vector3.ONE*1.7,94)
	k.model("wooden_picnic_table",hub+Vector3(-1.39,.05,-3.81),.14,Vector3.ONE,89)
	var pole=Vector3(-27.,0,164.)
	k.b(pole+Vector3.UP*3.,Vector3(.084,6.,.084),"9d9894","steel","round")
	k.solid(pole+Vector3.UP*3.,Vector3(.1,6.,.1))
	k.b(pole+Vector3.UP*6.17,Vector3(.19,.215,.19),"ff6044","glow","ball")
	var mast=Node3D.new()
	w.root.add_child(mast)
	mast.position=ground*(pole+Vector3.UP*5.81)
	for j in 7:
		var sleeve=MeshInstance3D.new()
		sleeve.mesh=CylinderMesh.new()
		sleeve.mesh.top_radius=.4-.034*j
		sleeve.mesh.bottom_radius=.4-.034*(j+1)
		sleeve.mesh.height=.523
		sleeve.mesh.radial_segments=18
		sleeve.mesh.rings=1
		sleeve.mesh.cap_top=false
		sleeve.mesh.cap_bottom=false
		sleeve.material_override=k.uniform("d05c33" if j%2==0 else "f0e7d3")
		sleeve.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		mast.add_child(sleeve)
	winds.append(mast)
	k.flush()

func state():return {"marks":visits,"origin":origin,"airborne":in_flight,"choice":choice,"mail":parcels.state()}

func restore(data):
	pick(int(data.get("choice",-1)))
	parcels.restore(self,data.get("mail",{}))
	visits=clampi(data.get("marks",0),0,127)
	origin=clampi(data.get("origin",-1),-1,7)
	if origin==4 and not data.has("choice"):origin=7
	in_flight=bool(data.get("airborne",false)) and w.flight.active and not w.flight.grounded

func stop():
	parcels.reset_trip()
	origin=-1
	in_flight=false

func dispatch(i):
	stop()
	pick(i if i>=4 else -1)
	if parcels.stage==1 and parcels.start==i:pick(parcels.end)
	w.flight.recall(park(i),HEADINGS[i])
	g.sound("ping",-11,.84)
	g.notice(TITLES[i]+"    /    E 登机   ·   W 起飞   ·   M 选机场后 G 自动着陆",5.)

func arrival(i):
	if i in EAST_IDS:i=4+EAST_IDS.find(i)
	dispatch(i)
	if i>=4:
		if i==6:return {"pos":park(i)+Vector3(.42,.25,-4.12),"yaw":PI,"pitch":-.084}
		return {"pos":park(i)+Vector3(-4.12,.25,.42) if i==4 else Vector3(9728,181.91,-1848.),"yaw":-1.48 if i==4 else PI,"pitch":-.084}
	var tr=frame(i)
	return {"pos":tr*Vector3(-4.12,.25,138.42),"yaw":HEADINGS[i]-[.53,2.482,.45,2.331][i],"pitch":.018}

func desk():
	var p=g.player.position
	if p.x>4096. or p.z>4096.:return ports.select(p)
	for i in 4:
		if g.player.position.distance_squared_to(stations[i])<8.78:return i
	return -1

func prompt():
	var id=desk()
	if id>=ports.SERVICE:return parcels.prompt(self,id-ports.SERVICE+4)
	if id==5:return "呼叫水上飞机    ·    沿栈桥到尽头登机"
	return "呼叫海燕 709 到跑道    ·    在跑道中线登机" if id>=0 else ""

func interact():
	var i=desk()
	if i<0:return false
	if i>=ports.SERVICE:return parcels.interact(self,i-ports.SERVICE+4)
	dispatch(i)
	g.save()
	return true

func step(dt):
	clock+=dt
	ports.step(dt,clock)
	parcels.step(self,dt)
	var p=g.player.position
	for i in 4:
		var mast=winds[i]
		var shown=p.distance_squared_to(mast.position)<480.*480.
		mast.visible=shown
		if not shown:continue
		mast.rotation.y=.97+sin(clock*.58)*.29+.105*sin(clock*.95)
		var start=Vector3.ZERO
		for j in 7:
			var link=mast.get_child(j)
			var tilt=1.31+.18*w.weather.level-.036*j+.11*sin(clock*4.3-j*.97)
			link.rotation.z=tilt
			var delta=link.basis.y*-.464
			link.position=start+delta*.5
			start+=delta
	var f=w.flight
	if not f.active:return
	if not f.grounded:
		in_flight=true
		return
	var strip=field(f.pos)
	if strip<0 and absf(f.pos.x-330.)<=16. and absf(f.pos.z)<192.:strip=7
	if in_flight and strip>=0 and origin>=0 and strip!=origin and strip<7:
		if (visits&(1<<strip))==0:
			visits|=1<<strip
			g.scrap+=28
			g.points(80)
			g.warning(("首次通航" if strip>=4 else "航邮妥投")+"    /    "+TITLES[strip]+"    ·    零件 +28   经验 +80")
			g.save()
	in_flight=false
	origin=strip
