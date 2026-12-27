extends RefCounted
# Indoor extensions use the same local coordinates as the municipal building kit.
# Only the occupied apartment gets a display, regardless of the number of homes.
const GUIDE=Vector3(2.53,.08,9.7)
const TROPHY=Vector3(-2.49,1.5,-6.74)
const TALKS=["别急着往里走。看看两边的展台，还差几盏灯？","每救下一只异兽，这里就会亮一盏灯。等你回家，架上也会多一件纪念品。","谢谢你把它们带回东岸。"]
var l
var a
var w
var g
var museum=Node3D.new()
var flat=Node3D.new()
var guide
var shelves=[]
var tokens=[]
var globes=[]
var clock=.0
var lit=-1
var line=0
var hub
var body=StaticBody3D.new()
var supports=[]

func _init(book):
	l=book
	a=book.a
	g=a.g
	w=a.w
	hub=w.east.activities.civic.hub
	if not hub:return
	w.root.add_child(museum)
	museum.transform=hub.tr
	museum.name="TideArchive"
	museum.add_child(body)
	w.root.add_child(flat)
	flat.name="CedarCabinet"
	flat.visible=false
	guide=l.FOLK.new(museum,"emma",0,GUIDE,-.56)
	guide.body.collision_layer=1
	guide.finish()
	var black=g.k.uniform("223842",.42,.32)
	var gold=g.k.uniform("d6ae68",.6,.31,.08)
	var timber=a.halls._material("wood")
	var marble=a.halls._material("trim")
	var warm=g.k.uniform("ffd990",.34,.42,1.32)
	var glass=g.k.uniform("78bbc917",.0,.31,.0,true)
	for i in 6:
		var row=l.RECORDS[i]
		var base=Node3D.new()
		museum.add_child(base)
		var side=1. if i%2 else -1.
		base.position=Vector3(5.42*side,.052,5.6-floori(i/2)*4.33)
		base.rotation.y=-side*1.17
		var pos=base.position
		var shape=CollisionShape3D.new()
		shape.shape=CylinderShape3D.new()
		shape.shape.radius=1.114
		shape.shape.height=2.45
		body.add_child(shape)
		shape.position=pos+Vector3.UP*1.22
		supports.append(shape)
		g.k.part(base,Vector3(0,.61,0),Vector3(2.08,1.22,2.08),black,"round")
		for y in [.12,.26,1.06,1.22,2.98]:
			g.k.part(base,Vector3(0,y,0),Vector3(2.18,.046,2.18),gold,"round")
		g.k.part(base,Vector3(0,1.26,0),Vector3(2.1,.067,2.1),marble,"round")
		g.k.part(base,Vector3(0,2.113,0),Vector3(2.04,1.68,2.04),glass,"round")
		g.k.part(base,Vector3(0,3.07,0),Vector3(2.19,.17,2.19),black,"round")
		g.k.part(base,Vector3(0,2.955,0),Vector3(1.72,.045,1.72),warm,"round")
		g.k.part(base,Vector3(0,5.66,0),Vector3(.044,5.09,.044),black,"pipe")
		for k in 16:
			var rot=k*TAU/16.
			g.k.part(base,Vector3(sin(rot)*1.025,.64,cos(rot)*1.025),Vector3(.06,.76,.06),gold,"pipe")
		var label=Label3D.new()
		label.text=row[2]
		label.font=g.k.font
		label.font_size=47
		label.pixel_size=.0051
		label.position=Vector3(0,.68,1.102)
		label.outline_size=12
		label.modulate=Color(row[5])
		base.add_child(label)
		var star=OmniLight3D.new()
		base.add_child(star)
		star.position=Vector3(-.28,2.81,.62)
		star.light_color=Color(row[5])
		star.light_energy=1.42
		star.omni_range=4.54
		star.distance_fade_enabled=true
		star.distance_fade_begin=22.
		star.distance_fade_length=7.
		var figure=load("res://assets/wildlife/"+row[3]+".glb").instantiate()
		base.add_child(figure)
		figure.position=Vector3(0,1.298,0)
		figure.scale=Vector3.ONE*[1.18,.54,.73,1.02,.72,.86][i]
		figure.rotation.y=1.21
		var model=figure.find_children("*","MeshInstance3D",true,false)[0]
		var anim=figure.find_child("AnimationPlayer",true,false)
		anim.play("idle")
		anim.active=false
		shelves.append({"base":base,"figure":figure,"model":model,"anim":anim,"light":star,"label":label,"mat":model.get_active_material(0)})
		# Use the front edge of the existing picture ledge. Leave the books
		# and prints where they are and keep the room's walking space clear.
		var slot=Vector3(-2.169,1.248,-6.03-i*.462)
		g.k.part(flat,slot,Vector3(.294,.045,.294),gold,"round")
		g.k.part(flat,slot+Vector3.UP*.027,Vector3(.262,.019,.262),black,"round")
		var token=Node3D.new()
		flat.add_child(token)
		token.position=slot+Vector3.UP*.044
		var glow=g.k.uniform(row[5],.35,.23,.43)
		g.k.part(token,Vector3.ZERO,Vector3(.225,.016,.225),glow,"round")
		var charm=model.duplicate(0)
		charm.skeleton=NodePath()
		charm.skin=null
		charm.material_override=glow
		charm.transform=Transform3D.IDENTITY
		token.add_child(charm)
		var bounds=charm.mesh.get_aabb()
		var sc=.282/maxf(bounds.size.y,bounds.size.z)
		charm.scale=Vector3.ONE*sc
		charm.position=(-bounds.get_center()+Vector3.UP*.5*bounds.size.y)*sc
		tokens.append(token)
	g.k.part(flat,Vector3(-2.128,1.19,-7.302),Vector3(.325,.086,3.284),timber)
	g.k.part(flat,Vector3(-1.96,1.19,-7.302),Vector3(.024,.027,3.283),gold)
	for side in [-1,1]:
		g.k.part(flat,Vector3(-2.302,1.106,-7.286+side*1.389),Vector3(.58,.08,.066),gold,"box",Vector3(.0,.0,.17))
	a.halls.detail(flat,"settlement/potted_plant_01",Vector3(-2.313,1.045,.987),.67)
	a.halls.detail(flat,"bastion/vintage_oil_lamp",Vector3(-2.33,1.045,.24),.401)
	a.halls.detail(flat,"settlement/wicker_basket_01",Vector3(-6.648,.085,-6.765),.425)
	for p in [Vector3(-2.,1.47,.34),Vector3(-1.78,2.36,-6.96)]:
		var glow=OmniLight3D.new()
		glow.position=p
		flat.add_child(glow)
		glow.light_color=Color("ffcf91")
		glow.light_energy=.73
		glow.omni_range=3.53
	for s in [-1,1]:
		a.halls.detail(museum,"settlement/potted_plant_01",Vector3(3.43*s,.055,14.34),2.15)
		a.halls.detail(museum,"bastion/gothic_statue",Vector3(9.3*s,.055,2.17),2.67)
		for j in 3:
			var ring=Node3D.new()
			museum.add_child(ring)
			ring.position=Vector3(0,5.63,2.07)
			var hoop=l.vault.hoop(ring,1.381+.33*j,.025,"ca995e",.32)
			hoop.rotation.x=j*1.8*s
			g.k.part(hoop,Vector3(1.38+.33*j,0,0),Vector3.ONE*.237,g.k.uniform(l.RECORDS[globes.size()][5],.42,.29,1.48),"ball")
			globes.append(ring)
	g.k.part(museum,Vector3(0,5.64,2.07),Vector3.ONE*1.22,warm,"ball")
	museum.visible=false
	sync()

func sync():
	if not hub:return
	lit=l.seen
	for i in 6:
		var item=shelves[i]
		var live=l.known(i)
		item.model.set_surface_override_material(0,item.mat if live else g.k.uniform("8a653e",.56,.53,.024))
		item.label.modulate=Color(l.RECORDS[i][5] if live else "dac8ab")
		item.light.light_energy=1.96 if live else .52
		tokens[i].visible=live
		item.anim.active=live and museum.visible

func visit():
	if not hub:return
	g.menu("")
	w.travel(204)
	g.player.position=museum.to_global(Vector3(0,.18,13.27))
	g.yaw=museum.rotation.y
	g.pitch=.035
	g.update_cam()
	g.notice("滨江文化中心    /    东岸异兽展    ·    E 查看展台、与向导交谈",3.2)
	g.save()

func tick(dt):
	if not hub:return
	clock+=dt
	var player=g.player.position
	var close=player.distance_squared_to(museum.global_position)<72.*72.
	if close!=museum.visible:
		museum.visible=close
		sync()
	if lit!=l.seen:sync()
	if close:
		var dist=player.distance_squared_to(guide.node.global_position)
		if dist<27.*27.:
			guide.attentive=dist<16.
			guide.look(g.cam.global_position,dt)
			guide.step(dt,clock,w.land.night,dist<49.)
		for j in 6:
			globes[j].rotation=Vector3(.84*j,clock*.28+1.1*j,.41*j)
			shelves[j].figure.rotation.y=sin(clock*.38+j)*.92+.82
	var current=w.east.activities.room
	flat.visible=not current.is_empty() and current.has("tr") and current.get("kind","")=="home" and g.player.position.distance_to(current.center)<20.
	if flat.visible:
		flat.transform=current.tr
		for j in 6:tokens[j].rotation.y=.81+.47*sin(clock*.61+j*1.41)

func proximity():
	if not hub:return -1
	var q=g.player.position
	if flat.visible and flat.to_local(q).distance_to(TROPHY)<2.18:return 7
	if not museum.visible:return -1
	if q.distance_to(guide.node.global_position)<2.73:return 6
	var closest=-1
	var distance=2.61*2.61
	for i in 6:
		var d=q.distance_squared_to(shelves[i].base.global_position)
		if d<distance:
			distance=d
			closest=i
	return closest

func touch():
	var i=proximity()
	if i<0:return false
	if i==7:
		g.notice("家里的星石架    /    已点亮 %d 颗星石。每帮助一只东岸异兽，架子上就会多一颗。"%l.amount(),4.)
		a.chime(2)
	elif i==6:
		var j=2 if l.seen==63 else line%2
		line+=1
		a.talk(guide,"沈青",TALKS[j],"hello" if j==0 else "thanks","shen_"+str(j))
	else:
		l.selected=i
		l.journal()
	return true

func hud(u):
	var i=proximity()
	if i<0:return
	var text="查看收藏" if i==7 else ("与向导沈青交谈" if i==6 else "查看"+l.RECORDS[i][2]+"的踪迹")
	u.box(598,592,404,44,a.INK)
	u.txt("E    "+text,800,621,19,a.BRASS,u.cn,1)
