extends RefCounted
# Named shoals. One successful set per ground and day. A stopped boat
# can work the shoal from either side of the buoy. The user's winch timing
# controls tension, quality and how many fish remain in the bag.
const GROUND=[
	["芦花汊",Vector3(5626,-8,2610),6,4],
	["海峡口",Vector3(3910,-8,5600),7,3],
	["椰林湾",Vector3(6701,-8,4160),8,5],
	["七里水道",Vector3(4910,-8,3530),4,6],
	["石花暗礁",Vector3(5760,-8,4900),7,8],
	["双屿外滩",Vector3(6308,-8,3250),5,3],
	["金带礁",Vector3(12232,-8,5570),5,8],
	["白鹭浅",Vector3(11148,-8,5244),7,4],
	["深蓝沟",Vector3(9727,-8,5198),3,8]]
const RADIUS=36.
const FLOATS=11
const SET=1.893
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var source=-1
var seeking=-1
var set_timer=.0
var pressure=.0
var brought=.0
var accuracy=.0
var drum=.0
var lifting=false
var day=-1
var taken=[]
var rope
var lines
var floats=[]
var fish=[]
var circling
var whitecap
var shoal=-1
var markers=[]
var active:bool:
	get:return source>=0

func _init(w,cutter):
	for j in GROUND.size():
		var post=cutter.part(w.root,"buoy",GROUND[j][1],289.)
		markers.append(post)
	lines=_net(w.root)
	circling=_trace(w.root)
	_repaint()
	for j in FLOATS:
		var node=cutter.part(w.root,"float",Vector3.ZERO,66.)
		node.visible=false
		floats.append(node)
	for i in 3:
		var specimen=MeshInstance3D.new()
		specimen.extra_cull_margin=.26
		specimen.cast_shadow=0
		specimen.visible=false
		w.root.add_child(specimen)
		fish.append(specimen)

func _net(node):
	var vertices=PackedVector3Array()
	var indices=PackedInt32Array()
	for k in 23:
		for j in 31:
			var idx=vertices.size()
			vertices.append(Vector3(j/3.,k/22.,.0))
			if k>0 and j>0:
				indices.append(idx-32 if (j+k)%2==0 else idx-31)
				indices.append(idx if (j+k)%2==0 else idx-1)
			if k>0 and j in [0,30]:
				indices.append(idx-31)
				indices.append(idx)
			if k==22 and j>0:
				indices.append(idx-1)
				indices.append(idx)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=indices
	var grid=ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	rope=ShaderMaterial.new()
	rope.shader=preload("res://scripts/east29_traffic_meshnet.gdshader")
	var net=MeshInstance3D.new()
	net.mesh=grid
	net.material_override=rope
	net.custom_aabb=AABB(Vector3(-8.,-3.,2.),Vector3(16.,7.,16.))
	net.cast_shadow=0
	net.visible=false
	node.add_child(net)
	return net

func _trace(node):
	var vertices=PackedVector3Array()
	for j in 21:
		for i in 9:
			var a=i*TAU/9.
			vertices.append(Vector3(j,a,.0))
			vertices.append(Vector3(j,a,1.))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	var mesh=MeshInstance3D.new()
	mesh.mesh=ArrayMesh.new()
	mesh.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	mesh.custom_aabb=AABB(Vector3(-18.,-.4,-18.),Vector3(36.,.8,36.))
	whitecap=ShaderMaterial.new()
	whitecap.shader=preload("res://scripts/east29_traffic_ripples.gdshader")
	mesh.material_override=whitecap
	mesh.cast_shadow=0
	mesh.visible=false
	node.add_child(mesh)
	return mesh

func _repaint():
	for j in markers.size():
		var colour=Color("666e6d" if j in taken else "e2a929")
		markers[j].set_instance_shader_parameter("paint",colour.srgb_to_linear())

func reset():
	source=-1
	seeking=-1
	lines.visible=false
	circling.visible=false
	for node in floats:node.visible=false
	for specimen in fish:specimen.visible=false
	set_timer=.0
	pressure=.0
	brought=.0
	accuracy=.0
	drum=.0
	lifting=false

func state():
	return {"day":day,"taken":taken.duplicate(),"seek":seeking,"job":source,"seconds":set_timer,"load":pressure,"retrieved":brought,"score":accuracy}

func restore(b,data):
	reset()
	taken.clear()
	day=-1
	if not data is Dictionary:data={}
	day=int(data.get("day",-1))
	if data.get("taken") is Array:
		for item in data.taken:
			if int(item)>=0 and int(item)<GROUND.size() and int(item) not in taken:taken.append(int(item))
	_repaint()
	if not b.active or not b.motor() or b.destination>=0:return
	var j=int(data.get("job",-1))
	var lock=int(data.get("seek",-1))
	if j>=0 and j<GROUND.size() and j not in taken and b._gap(b.pos,GROUND[j][1])<RADIUS:
		source=j
		b.anchored=true
		b.speed=.0
		set_timer=clampf(float(data.get("seconds",.0)),.0,30.)
		brought=clampf(float(data.get("retrieved",.0)),.0,.999)
		pressure=clampf(float(data.get("load",.0)),.0,.98)
		accuracy=clampf(float(data.get("score",.0)),.0,1.)
	elif lock>=0 and lock<GROUND.size() and lock not in taken:_route(b,lock,false)

func refresh(b):
	if day!=b.world.night_count:
		taken.clear()
		day=b.world.night_count
		_repaint()

func nearest(b):
	var gap=INF
	var selected=-1
	for j in GROUND.size():
		if j in taken:continue
		var d=b._gap(b.pos,GROUND[j][1])
		if d<gap:
			gap=d
			selected=j
	return selected

func press(b):
	refresh(b)
	if active:
		reset()
		b.g.notice("已收回空网    /    F 再次下网")
		return
	if seeking>=0:
		b._clear_course()
		b.g.notice("已结束寻鱼，恢复手动驾驶")
		return
	if b.world.fish.creel>=12:
		b.g.notice("鱼篓已满，去鱼市换零件或按 0 做饭")
		return
	var j=nearest(b)
	if j<0:
		b.g.notice("今天的鱼群都已散开，明天再来一趟")
		return
	var d=b._gap(b.pos,GROUND[j][1])
	if d>=RADIUS:
		_route(b,j,true)
		return
	if absf(b.speed)>2.71:
		b.g.notice("按 S 降速，停稳后按 F 下网")
		return
	reset()
	b._clear_course()
	b.speed=.0
	b.reef=.0
	b.anchored=true
	b.deck_view=false
	b._reset_look()
	b._auto_stop=false
	source=j
	b.g.sound("metal",-12,.66)
	b.g.notice(GROUND[j][0]+"    /    正在放网，准备按住空格收绞",2.)

func _route(b,j,announce):
	b._clear_course()
	var from=b.pos
	var berth=b._nearest(b.pos)
	if b._gap(b.pos,b.BERTHS[berth])<12.:
		from=b.BERTHS[berth]+b.Hydro.out(berth)*39.
	var buoy=GROUND[j][1]
	var stop=buoy+buoy.direction_to(from)*17.
	var path=b.hydro.corridor(from,stop,b)
	if path.is_empty():
		b.g.notice("浅滩阻挡，驶向深水后再寻鱼")
		return
	if from!=b.pos:path.push_front(from)
	b._routes=path
	seeking=j
	b._auto_stop=false
	b.anchored=false
	b._last_pin=b._pin()
	if announce:b.g.notice("前往"+GROUND[j][0]+"    /    靠近黄浮标后按 F 放网",3.1)

func _shoal(b):
	shoal=nearest(b)
	var nearest_visible=shoal>=0 and b._gap(b.pos,GROUND[shoal][1])<89. and not active
	circling.visible=nearest_visible
	for j in markers.size():
		var node=markers[j]
		if node.position.distance_squared_to(b.pos)>319.*319.:continue
		node.position.y=-7.944+b._wave_at(node.position)
		node.rotation.x=.051*cos(1.83*b._clock+j)
		node.rotation.z=.085*sin(1.51*b._clock+node.position.x)
	if not nearest_visible:return
	if circling.position!=GROUND[shoal][1]:circling.position=GROUND[shoal][1]
	whitecap.set_shader_parameter("clock",b._clock)

func _sheet(b):
	var run=clampf(set_timer/SET,.0,1.)
	var amount=smoothstep(.0,1.,run)*(1.-smoothstep(.0,1.,brought))
	var frame=b.fleet[b.port].global_transform
	var aft=frame.basis.z.normalized()
	var right=frame.basis.x.normalized()
	var centre=frame*Vector3(.0,1.566,3.571)
	var top=[]
	var t=b._clock
	for j in FLOATS:
		var u=(j-5.)*.2
		var q=centre+right*((1.+5.2*amount)*u)+aft*((11.75-4.35*u*u)*amount)
		q.y=lerpf(centre.y,-7.899+b._wave_at(q),smoothstep(.0,.153,amount))
		q.y+=1.061*sin(run*PI)
		q+=right*(.254*amount*sin(t*1.513+u*3.84))
		var node=floats[j]
		node.visible=amount>.061 or j%2==0
		node.global_transform=Transform3D(frame.basis*Basis(UP,.57*u)*Basis(Z,.083*sin(t*4.147+j)),q)
		top.append(q)
	# Catch bodies rise with the bag while the actual corkline shortens.
	var survivors=3 if accuracy>.821 else (2 if accuracy>.467 else 1)
	for i in fish.size():
		var specimen=fish[i]
		specimen.visible=brought>.262+i*.136 and (i<survivors or brought<.744)
		if not specimen.visible:continue
		var kind=GROUND[source][2+i%2]
		specimen.mesh=b.world.fish.art.templates[kind]
		var u=.64+.077*sin(t*4.17+i*2.3)
		var p=centre.lerp(top[3+i*2],u)+right*((i-1.)*.417)
		p.y+=.113+.073*sin(t*8.997+i*3.)-.183*amount
		var turn=Basis(UP,1.471+i*1.836+sin(t*5.23+i)*.368)
		specimen.global_transform=Transform3D(frame.basis*turn*Basis(Z,1.104+.51*sin(t*12.91+i)),p)
	lines.visible=true
	lines.global_transform=frame
	var relative=PackedVector3Array()
	var inverse=frame.affine_inverse()
	for point in top:relative.append(inverse*point)
	rope.set_shader_parameter("corks",relative)
	rope.set_shader_parameter("stretch",amount)

func step(b,dt):
	refresh(b)
	_shoal(b)
	if not active:return
	set_timer+=dt
	if set_timer<SET:
		drum-=dt*11.785*(1.-set_timer/SET)
		_sheet(b)
		return
	var old=lifting
	lifting=b.g.down(KEY_SPACE)
	if old!=lifting:b.g.sound("metal",-20,1.28 if lifting else .773)
	var pull=.5+.5*sin(set_timer*3.14+source*2.817+1.02*sin(set_timer*1.446))
	pressure=clampf(pressure+dt*((.364+.359*pull) if lifting else -.581),.0,1.)
	if lifting:
		var step=dt*(.249-.047*pull)
		brought+=step
		if pressure>.256 and pressure<.794:accuracy+=step
		drum+=dt*9.02
	_sheet(b)
	if pressure>.998 or set_timer>32.:
		reset()
		b.g.sound("click",-6,.72)
		b.g.notice("网口松脱了    /    F 再放一网，进入红区就松开空格",3.)
	elif brought>=1.:_land(b)

func _land(b):
	var spot=GROUND[source]
	var fish=b.world.fish
	var wanted=3 if accuracy>.821 else (2 if accuracy>.467 else 1)
	var payload=[]
	for i in mini(wanted,12-fish.creel):
		var kind=spot[2+i%2]
		var kg=fish.WEIGHT[kind]*fish.rng.randf_range(.57+.263*accuracy,1.05+.571*accuracy)
		if fish.keep(kind,kg):payload.append("%s %.2f kg"%[fish.CATCH[kind],kg])
	taken.append(source)
	_repaint()
	reset()
	b._sound_bell()
	b.g.notice("收网    /    "+"    ".join(payload)+"    ·    鱼篓 %d / 12"%fish.creel,4.8)
	b.g.save()

func draw(b,u):
	if not active:return
	u.box(512,654,578,132,Color("071a23ed"))
	u.txt(GROUND[source][0]+"    /    "+("正在放网" if set_timer<SET else "按住空格收网，进入红区前松开"),536,685,20,u.WHITE)
	u.txt("负荷",536,724,17,u.ASH)
	u.box(601,711,464,10,Color("415357"))
	u.box(601+464*.256,711,464*(.794-.256),10,Color("277652"))
	u.box(601+464*.794,711,464*.206,10,Color("ad5033"))
	u.box(601+464*pressure-3,706,6,20,u.WHITE)
	u.txt("收绞",536,759,17,u.ASH)
	u.bar(601,746,464,10,brought,u.GREEN)
