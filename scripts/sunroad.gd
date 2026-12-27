extends RefCounted
# The relief, terrain shader, lane guidance and stamp book all use the
# same metre coordinates. Destination IDs are separate from town numbers.
const Stops=preload("res://scripts/sun_stops.gd")
const DIR="res://assets/sunroad/"
var w
var g
var halls
var angles
var seen={}
var stamps={}
var groups={}
var motion={}
var nearest=0
var distance=INF
var clock=.0
var crossing
var next_scan=.0
var signs=[]
var anchors=[]
var approach=[]
var lines=[]
var chunks={}
var line_closed=[]
var names={}
var keys={}
var navigation
var post=preload("res://scripts/sun_post.gd").new()
var watch=preload("res://scripts/sun_watch.gd").new()
const GRID=88.

func _init(world):
	w=world
	g=w.g
	halls=w.academy.halls
	angles=JSON.parse_string(FileAccess.get_file_as_string(DIR+"angles.trail"))
	for i in Stops.LIST.size():
		var p=Stops.LIST[i][1]
		var axis=Vector3(sin(angles[i]),0,cos(angles[i]))
		signs.append(p+axis*17.6)
		anchors.append(p+axis*53.)
		w.hamlets.shelter(Stops.point(i),94.)
		approach.append(Vector3.ZERO)
	for k in 7:
		var points=w.land.sun.routes[str(k)].line
		var line=PackedVector2Array()
		for p in points:line.append(w.xy(p))
		add_line(line,k==0)
	var link=PackedVector2Array()
	for i in 157:link.append(Vector2(13572+10*i,3200))
	link.append(Vector2(15144,3200))
	add_line(link,false)
	old_roads()
	navigation=preload("res://scripts/sun_navigator.gd").new(lines)
	for i in Stops.LIST.size():
		var target=Stops.point(i)
		for route in lines:
			var n=route.find(target)
			if n>=0 and n+1<route.size():
				var dir=target.direction_to(route[n+1])
				approach[i]=Vector3(dir.x,0,dir.y)
				break

func old_roads():
	# Every entry reuses a surveyed centreline. Do not run cruise through
	# arbitrary city blocks or the station forecourts between paved segments.
	for entry in [[w.land.east,"东岸"],[w.land.marches,"山湖"],[w.land.ibera,"西屿"],[w.land.viaduct,"高架"]]:
		var sheet=entry[0]
		for key in sheet.routes:
			var points=sheet.routes[key].line
			if points.size()<60:continue
			var line=PackedVector2Array()
			for v in points:line.append(w.xy(v))
			if key=="kiln":
				# Shared junction with the western abutment.
				var j=0
				var nearest_distance=INF
				for k in line.size():
					var d=line[k].distance_to(lines[7][0])
					if d<nearest_distance:
						nearest_distance=d
						j=k
				if nearest_distance<3.:line[j]=lines[7][0]
			names[lines.size()]=entry[1]+"公路"
			keys[lines.size()]=entry[1]+"/"+key
			add_line(line,false)

func add_line(line,loop):
	var id=lines.size()
	for j in line.size()-1:
		var key=Vector2i((line[j]/GRID).floor())
		if not chunks.has(key):chunks[key]=[]
		chunks[key].append(Vector2i(id,j))
	lines.append(line)
	line_closed.append(loop)

func state():
	return {"seen":seen.duplicate(),"stamps":stamps.duplicate(),"whales":watch.studied,"post":post.state()}

func restore(data):
	seen=data.get("seen",{}).duplicate()
	stamps=data.get("stamps",{}).duplicate()
	post.restore(data.get("post",{}))
	watch.studied=bool(data.get("whales",false))
	watch.focused=.0
	next_scan=.0

func area_name():
	return Stops.LIST[nearest][0] if distance<155. else ("日原    /    流金沙海" if g.player.position.z< -1550 else "日原    /    环岛古道")

func arrive(i):
	nearest=i
	distance=0.
	var p=Stops.LIST[i][1]
	g.player.position=p+Vector3.UP*.23
	var v=p.direction_to(anchors[i])
	g.yaw=atan2(-v.x,-v.z)
	g.pitch=.042
	w.cold=0.
	w.land.sun.contact(w.land,w.xy(p),true)
	stream(p)
	var hint="到路牌旁按 E 盖章"
	if post.LIST.has(i):hint="柜台 G 接岛邮"
	if i==7:hint="塔下按 E 登塔"
	g.notice(Stops.LIST[i][0]+"    /    8 召回摩托    E 上车    H 巡航    ·    "+hint,5.)

func label(parent,text,at,size):
	var plaque=Label3D.new()
	plaque.font=g.k.font
	plaque.font_size=58
	plaque.text=text
	plaque.pixel_size=size
	plaque.modulate=Color("fff1c3")
	plaque.outline_size=9
	plaque.position=at
	plaque.visibility_range_end=114.
	parent.add_child(plaque)
	return plaque

func site(i):
	var node=Node3D.new()
	node.name="RoadStop"+str(i+1)
	w.root.add_child(node)
	node.position=anchors[i]
	node.rotation.y=angles[i]+PI
	groups[i]=node
	halls._read(DIR+"site%02d.land"%i,node)
	var sign=Node3D.new()
	node.add_child(sign)
	sign.position=Vector3(0,0,35.4)
	var wood=halls._material("wood").duplicate()
	wood.albedo_color=Color("834f34")
	var brass=g.k.uniform("efbc61",.56,.38)
	for s in [-1,1]:
		g.k.part(sign,Vector3(1.86*s,1.44,0),Vector3(.187,2.88,.217),wood)
		g.k.part(sign,Vector3(1.86*s,2.85,0),Vector3(.242,.16,.284),brass)
	g.k.part(sign,Vector3(0,1.89,0),Vector3(3.83,1.45,.18),wood)
	g.k.part(sign,Vector3(0,2.69,0),Vector3(4.57,.18,.823),wood)
	g.k.part(sign,Vector3(0,.92,.28),Vector3(2.57,.139,.85),wood)
	label(sign,Stops.LIST[i][0],Vector3(0,2.116,.105),.0074)
	label(sign,"日 原    /    %02d    ·    17"%(i+1),Vector3(0,1.514,.11),.0038)
	halls.detail(sign,"settlement/wine_bottles_01",Vector3(-.76,.996,.33),.35)
	halls.detail(sign,"bastion/vintage_oil_lamp",Vector3(.84,.995,.33),.499)
	var glow=OmniLight3D.new()
	glow.position=Vector3(.75,1.65,.82)
	glow.light_color=Color("ffca7a")
	glow.light_energy=2.12
	glow.omni_range=7.34
	sign.add_child(glow)
	post.build(self,i,node)
	if i==7:watch.build(self,node)
	if i==4:
		for s in [-1,0,1]:
			var hub=Node3D.new()
			node.add_child(hub)
			hub.position=Vector3(s*16,13.7,-abs(s)*11+3.73)
			motion[hub]=.245+.04*s
			for n in 4:
				var sail=Node3D.new()
				hub.add_child(sail)
				sail.rotation.z=n*PI*.5
				g.k.part(sail,Vector3(.0,5.7,.0),Vector3(.198,11.5,.186),wood)
				g.k.part(sail,Vector3(.82,7.23,.0),Vector3(1.66,8.13,.067),g.k.uniform("dfc58e",.0,.87))
				for t in 10:g.k.part(sail,Vector3(.8,3.3+t*.876,.112),Vector3(1.73,.081,.083),wood)
	if i in [6,13]:
		for j in 4:
			var wheel=w.academy.lore.vault.hoop(node,7.78-j*.75,.106,"f5bc63" if j%2 else "4ffedf",.66)
			wheel.position.y=11. if i==6 else 17.98
			wheel.rotation.x=PI*j*.23+.34
			motion[wheel]=.16+.082*j
			for n in 12:
				var t=TAU*n/12.
				g.k.part(wheel,Vector3(sin(t),0,cos(t))*(7.78-j*.75),Vector3(.39,.284,.39),brass,"ball")
		g.k.part(node,Vector3(0,11 if i==6 else 17.98,0),Vector3.ONE*3.25,g.k.uniform("ffcb84",.16,.24,1.44),"ball")
	if i==9:
		for j in 7:
			var t=j*2.4
			var tree=MeshInstance3D.new()
			node.add_child(tree)
			tree.position=Vector3(sin(t)*4.,-.38,cos(t)*4.)
			tree.scale=Vector3.ONE*(3.+.19*j)
			tree.mesh=w.trees.meshes[1]
			tree.rotation.y=t
			tree.visibility_range_end=784.
			for n in range(1,8):
				g.k.part(node,Vector3(sin(t+n*.35)*8.3,n*1.6,cos(t+n*.35)*8.3),Vector3(.16,.36,.16),g.k.uniform("ffc468",.1,.25,1.94),"ball")

func stream(p):
	if crossing==null and p.x>11990. and p.distance_to(Vector3(14350,31,3200))<2760.:
		crossing=Node3D.new()
		w.root.add_child(crossing)
		halls._read(DIR+"crossing.land",crossing)
	if crossing:crossing.visible=p.distance_squared_to(Vector3(14350,31,3200))<3136.*3136.
	distance=INF
	for i in Stops.LIST.size():
		var d=p.distance_to(Stops.LIST[i][1])
		if d<distance:
			nearest=i
			distance=d
		if d<1492. and not groups.has(i):site(i)
		if groups.has(i):groups[i].visible=d<1570.

func step(d):
	var p=g.player.position
	next_scan-=d
	if next_scan<=0.:
		next_scan=.37
		if p.x>11830. or distance<1800.:stream(p)
	if p.x<14336.:return
	clock+=d
	watch.step(self,d)
	post.step(self,d)
	for item in motion:
		if not item.is_visible_in_tree():continue
		if item is MeshInstance3D:item.rotation.y+=motion[item]*d
		else:item.rotation.z+=motion[item]*d
	distance=p.distance_to(Stops.LIST[nearest][1])
	var id=Stops.FIRST+nearest
	if distance<86. and not seen.has(id):
		seen[id]=true
		g.points(25)
		g.sound("ping",-10.,1.14)
		if not w.riding() and w.east.atlas.world.pin==Stops.point(nearest):w.east.atlas.world.clear_pin()

func key(code):
	if g.player.position.x<14336. or w.riding():return false
	if post.use(self,code):return true
	if code!=KEY_E:return false
	if nearest==7 and watch.use(self):return true
	if g.player.position.distance_to(signs[nearest])>3.4:return false
	var id=Stops.FIRST+nearest
	if not stamps.has(id):
		stamps[id]=true
		g.scrap+=14
		g.stamina=100.
		g.sound("metal",-12.,1.42)
		if stamps.size()==Stops.LIST.size():g.skill_pts+=2
		g.notice(Stops.LIST[nearest][0]+"    /    已盖章 %d / 17    ·    +14 零件"%stamps.size()+("    +2 技能点" if stamps.size()==17 else ""),3.8)
		g.save()
	else:g.notice(Stops.LIST[nearest][2],4.)
	return true

func hud(u):
	if g.player.position.x>=14336.:post.hud(self,u)
	if g.player.position.x<14336. or distance>108. or w.riding():return
	var p=signs[nearest]
	var d=p.distance_to(g.player.position)
	var msg="E    "+("重读驿站留言" if stamps.has(nearest+Stops.FIRST) else "盖旅行章，补满体力") if d<3.4 else "旅行印台    %d m"%ceili(d)
	if post.tip(self)!="":
		msg=post.tip(self)
		p=post.hosts[nearest].node.global_position
	if nearest==7 and watch.hint(self)!="":
		msg=watch.hint(self)
		p=groups[7].to_global(watch.FOOT)
	u.box(542,591,516,45,Color("071621df"))
	u.txt(Stops.LIST[nearest][0]+"   /   "+msg,800,621,19,u.AMBER,u.cn,1)
	if not g.cam.is_position_behind(p):
		var pt=g.cam.unproject_position(p+Vector3.UP*3.57)-u.origin
		if pt.x>144 and pt.x<1456 and pt.y>129 and pt.y<591:u.txt("◆",pt.x,pt.y,21,u.AMBER,u.cn,1,true)
