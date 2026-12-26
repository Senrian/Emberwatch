extends RefCounted
# All coordinates in this file are local to a shop. The entrance is at +Z.
var h
var w
var g
var k
var rooms=[]
var lamps=[]
var vapor=[]
var groups=[]
var glass
var grain
var counter
var t=0.
var cloth
var art
const BASE=.183
const METAL="472f23"
const COLORS=["914020","966034","325962","39485e","426448","873323"]
const WOOD="b18458"

func _init(home):
	h=home
	w=h.w
	g=h.g
	k=h.k
	grain=k.mats.boards.duplicate()
	grain.vertex_color_use_as_albedo=false
	grain.albedo_color=Color("c3966b")
	glass=ShaderMaterial.new()
	glass.shader=preload("res://scripts/rime.gdshader")
	art=k.uniform("ffffff").duplicate()
	art.albedo_texture=w.atlas
	art.roughness=.87
	cloth=ShaderMaterial.new()
	cloth.shader=preload("res://scripts/weave.gdshader")
	for i in 3:
		var group=Node3D.new()
		w.root.add_child(group)
		group.position=h.center
		groups.append(group)

func prop(id,p,yaw=0.,size=1.,parent=null):
	var model=k.model(id,p,yaw,Vector3.ONE*size if size is float or size is int else size,46.,parent)
	if id=="+wine_bottles_01":
		for m in model.find_children("*","MeshInstance3D",true,false):
			for j in m.mesh.get_surface_count():
				var old=m.get_active_material(j)
				if old and old.resource_name.contains("glass"):
					m.set_surface_override_material(j,k.uniform(["40311d","263d2f","452b1f","414433"][j%4],.31,.2))
	return model

func block(p,size):
	k.solid(p,size)

func slab(p,size,c=WOOD,mat="trim"):
	k.b(p,size,c,mat)
	block(p,size)

func lamp(p,col,energy,reach):
	var l=k.lamp(p,col,energy,reach)
	l.light_size=.13
	l.shadow_bias=.038
	l.shadow_normal_bias=.66
	l.distance_fade_begin=21.
	l.distance_fade_length=8.
	return l

func table(x,z,width=2.26,depth=.9):
	# Measured table top is at 0.80 m.
	prop("wooden_table_02",Vector3(x,BASE,z),0.,Vector3(width/1.13,1.,depth/.71))
	block(Vector3(x,.59,z),Vector3(width,.82,depth))
	return Vector3(x,.985,z)

func potted(p,n):
	prop("+planter_pot_clay",p,n*.36,.94)
	prop(["@flower_gazania","@flower_heliophila","@fern_02"][n%3],p+Vector3.UP*.171,n*1.46,.76)

func curtain(p,s,tone):
	# Striped linen gathered to one side. The hem and inner edge undulate independently.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 27:
		for j in 11:
			for a in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
				var u=(i+a.x)/27.
				var v=(j+a.y)/11.
				var f=cos(u*7.*PI+.4*v)
				var span=.51-.3*pow(sin(v*PI),2.)
				var x=s*(.99-span*u+.09*sin(v*PI))
				var q=p+Vector3(x,.79-v*1.72+f*.038*v,.059*f-.056*v)
				st.set_color(Color("e5ce9d") if j==9 or i==25 else Color(tone))
				st.set_uv(Vector2(u,v))
				st.add_vertex(q)
	st.index()
	st.generate_normals()
	var curtain_mesh=MeshInstance3D.new()
	curtain_mesh.mesh=st.commit()
	curtain_mesh.transform=k.frame
	var material=k.mat("linen") if not k.mats.has("linen") else k.mats.linen
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.97
	curtain_mesh.material_override=material
	curtain_mesh.visibility_range_end=38.
	w.root.add_child(curtain_mesh)

func window(side,i):
	var p=Vector3(side*2.52,1.75,3.13)
	var pane=QuadMesh.new()
	pane.size=Vector2(2.1,1.57)
	pane.material=glass
	var mesh=MeshInstance3D.new()
	mesh.mesh=pane
	mesh.transform=k.frame*Transform3D(Basis.IDENTITY,p)
	mesh.cast_shadow=0
	mesh.visibility_range_end=70.
	w.root.add_child(mesh)
	for dx in [-1.02,-.53,0.,.53,1.02]:
		k.b(p+Vector3(dx,0,0),Vector3(.098 if absf(dx)>1. else .041,1.63,.179),"654629","trim")
	for y in [-.76,-.21,.31,.77]:
		k.b(p+Vector3(0,y,0),Vector3(2.17,.067,.18),"755339","trim")
	k.b(p+Vector3(0,-.804,-.1),Vector3(2.36,.089,.68),"a06e4c","trim")
	k.b(p+Vector3(0,-.72,.256),Vector3(2.19,.079,.228),"edeff9","frost")
	if i in [1,3,4]:
		for s in [-1.,1.]:curtain(p+Vector3(0,0,-.236),s,COLORS[i])
		k.b(p+Vector3(0,.865,-.239),Vector3(.041,2.26,.041),"b8945a","steel","round",Vector3(0,0,PI*.5))
	if side<0:potted(p+Vector3(.36,-.75,-.27),i)
	else:
		prop("@wooden_lantern_01",p+Vector3(-.27,-.75,-.257),.27,1.)
		lamp(p+Vector3(-.27,-.51,-.36),"ffbe6e",.78,2.89)

func entrance(i):
	# A suspended sliding door runs on a real exterior rail, clear of the interior.
	var door=AnimatableBody3D.new()
	door.sync_to_physics=false
	w.root.add_child(door)
	door.transform=k.frame*Transform3D(Basis.IDENTITY,Vector3(0,.146,3.36))
	k.solid(Vector3(0,1.241,0),Vector3(1.71,2.49,.134),door)
	var paint=grain.duplicate()
	paint.albedo_color=Color(COLORS[i]).lightened(.24)
	for j in 8:
		k.part(door,Vector3((j-3.5)*.212,1.235,0),Vector3(.207,2.475,.136),paint)
	for s in [-1,1]:
		for y in [.19,2.28]:
			k.part(door,Vector3(0,y,.09*s),Vector3(1.68,.135,.061),grain)
			for x in [-.71,.71]:
				k.part(door,Vector3(x,y,s*.13),Vector3(.049,.049,.03),k.uniform("b69a64",.72,.31),"ball")
		k.part(door,Vector3(.597,1.21,s*.11),Vector3(.112,.39,.092),k.uniform("473c2f",.48,.45))
		k.part(door,Vector3(.6,1.21,s*.221),Vector3(.04,.295,.04),k.uniform("d5ad73",.7,.32),"round")
		for dh in [-.127,.127]:
			k.part(door,Vector3(.6,1.21+dh,s*.17),Vector3(.04,.036,.11),k.uniform("c59953",.7,.3))
	k.b(Vector3(-.84,2.685,3.461),Vector3(3.65,.09,.087),"493c30","steel")
	for x in [-.64,.64]:
		k.part(door,Vector3(x,2.51,.13),Vector3(.122,.083,.122),k.uniform("735b43",.47,.41),"round",Vector3(PI*.5,0,0))
	for a in 8:
		k.b(Vector3(0,.152-a*.02,3.31+a*.18),Vector3(2.15,.062,.178),"b1987d","timber","box",Vector3(.11,0,0))
	k.solid(Vector3(0,.05,3.95),Vector3(2.18,.12,1.68),null,Vector3(.122,0,0))
	h.lantern(Vector3(1.37,.07,3.86),1.21)
	lamp(Vector3(.06,2.65,4.29),"ffc887",2.76,5.78)
	k.b(Vector3(0,3.53,3.46),Vector3(4.16,.675,.188),COLORS[i],"timber")
	for y in [3.245,3.822]:
		k.b(Vector3(0,y,3.566),Vector3(4.06,.022,.038),"dba768","steel")
	for x in [-1.88,1.88]:
		k.b(Vector3(x,3.53,3.569),Vector3(.16,.16,.031),"dba768","steel","box",Vector3(0,0,PI*.25))
	return door

func build(i,p,a,title):
	w.places.lodge(p,a,(i+int(i>=3))%3,true,true)
	k.at(w.places.ground_point(p),a)
	var frame=k.frame
	var door=entrance(i)
	k.label3(title,Vector3(0,3.52,3.582),.363,"ffe2ae")
	for s in [-1,1]:window(s,i)
	for s in [-1,1]:
		k.b(Vector3(3.78*s,.349,0),Vector3(.16,.338,6.18),"60442f","trim")
		for z in [-2.7,-.85,1.28,2.74]:
			k.b(Vector3(s*3.77,1.76,z),Vector3(.173,3.2,.173),"755339","timber")
			h.strip(Vector3(s*3.69,2.56,z),Vector3(s*2.76,3.36,z),.118,"714f2e","timber")
	k.b(Vector3(0,.32,-2.93),Vector3(7.8,.27,.13),METAL,"trim")
	for x in [-3.57,-1.49,1.47,3.57]:
		k.b(Vector3(x,1.79,-2.93),Vector3(.173,3.2,.173),"785035","timber")
	var runner=cloth.duplicate()
	runner.set_shader_parameter("rug",Color(["99483d","c95840","54758b","486271","3e7e64","a8663d"][i]))
	var mat=k.part(w.root,frame*Vector3(0,.193,.48),Vector3(2.03,.014,3.63),runner)
	mat.rotation.y=a
	mat.visibility_range_end=42.
	# The flue feeds the cast iron stove, with split logs beside it.
	block(Vector3(-2.68,1.64,-1.69),Vector3(.89,3.,.86))
	prop("@barrel_stove",Vector3(-2.68,BASE,-.94),0.,1.27)
	block(Vector3(-2.65,.72,-.93),Vector3(.77,1.1,.78))
	for j in 10:
		var logp=Vector3(-3.38+.174*(j%3),.29+floorf(j/3.)*.162,.04)
		k.b(logp,Vector3(.17,.71,.17),"8a5834","timber","round",Vector3(PI*.5,.044*sin(j),0))
		k.b(logp+Vector3(0,0,.358),Vector3(.149,.021,.149),"daae78","trim","round",Vector3(PI*.5,0,0))
	lamp(Vector3(-2.4,1.15,-.12),"ff943e",1.42,3.43)
	var main=lamp(Vector3(-.1,2.63,.19),"ffcf94" if i!=4 else "ffdfae",3.61,6.24)
	lamps.append(main)
	prop("+lantern_chandelier_01",Vector3(0,3.29,-.295),.3,1.04)
	# A customer side workbench and a separate counter for the keeper.
	var at=table(.31,-1.61,2.64,1.)
	var keeper=Vector3(.97,BASE,-2.51)
	var host=prop("~"+["ethan","mei","noah","carlos","hannah","ryan"][i],keeper,-.27)
	var anim=host.find_child("AnimationPlayer",true,false)
	anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	anim.advance(.21+i*.21)
	anim.speed_scale=.73+i*.036
	var face=host.find_child("Body",true,false)
	block(keeper+Vector3.UP*.79,Vector3(.55,1.56,.55))
	counter=Vector3(.06,1.11,-1.28)
	lamp(Vector3(.63,2.4,-1.45),"ffe1bc",1.36,4.22)
	var secondary=Vector3(2.52,1.,1.45)
	var side_table=table(2.52,1.46,1.8,.84)
	var item=decorate(i,at,side_table)
	merchandise(i)
	rooms.append({"frame":frame,"index":i,"door":door,"open":false,"slide":0.,"host":host,"anim":anim,"face":face,"greeted":false,"keeper":keeper+Vector3.UP*1.53,"station":counter,"side":secondary,"tool":item,"rest":item.transform})
	k.flush()

func steam(p,rate=1.,parent=null):
	var haze=StandardMaterial3D.new()
	haze.albedo_texture=g.smoke_tex
	haze.albedo_color=Color(.84,.85,.82,.155)
	haze.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	haze.billboard_keep_scale=true
	haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad=QuadMesh.new()
	quad.material=haze
	for i in 9:
		var n=MeshInstance3D.new()
		n.mesh=quad
		(parent if parent else w.root).add_child(n)
		n.position=p if parent else k.frame*p
		n.visibility_range_end=31.
		n.cast_shadow=0
		vapor.append([n,n.position,rate,i*.1111])

func chart(p,angle=0.):
	var panel=k.part(w.root,k.frame*p,Vector3(1.21,.008,.825),art)
	panel.basis=k.frame.basis*Basis(Vector3.UP,angle)*panel.basis

func meal(p):
	prop("+wooden_bowl_01",p,0.,.84)
	k.b(p+Vector3.UP*.057,Vector3(.202,.014,.204),"9f4d1d","base","round")
	for a in 8:
		k.b(p+Vector3(cos(a*2.1)*.066,.067,sin(a*3.45)*.05),Vector3(.034,.021,.02),"7d8b34" if a%3 else "dea453","base","ball")
	prop("+wooden_spoon",p+Vector3(.18,.024,-.02),-.21,.97)

func apples(p):
	prop("+wicker_basket_01",p,.58,1.29)
	for j in 6:
		prop("+food_apple_01",p+Vector3(.123*sin(j*1.26),.042,.092*cos(j*1.26)) if j<5 else p+Vector3.UP*.099,j*.72,1.16)

func books(p,count):
	var colors=["733834","344840","865744","275263","a8703e"]
	for i in count:
		var tall=.224+.082*absf(sin(i*15.+p.y))
		var q=p+Vector3(.086*i,tall*.5,0)
		k.b(q,Vector3(.08,tall,.196),colors[i%5],"trim")
		for dy in [-.081,.079]:
			k.b(q+Vector3(0,dy,.099),Vector3(.079,.01,.004),"caab70","steel")

func valve(p):
	var body=Node3D.new()
	w.root.add_child(body)
	body.transform=k.frame*Transform3D(Basis.IDENTITY,p)
	var iron=k.uniform("b73624",.55,.33)
	var mesh=TorusMesh.new()
	mesh.outer_radius=.26
	mesh.inner_radius=.212
	mesh.rings=48
	mesh.ring_segments=10
	mesh.material=iron
	var wheel=MeshInstance3D.new()
	body.add_child(wheel)
	wheel.mesh=mesh
	wheel.rotation.x=PI/2
	for i in 3:
		k.part(body,Vector3.ZERO,Vector3(.027,.453,.031),iron,"round",Vector3(0,0,PI*i/3.))
	k.part(body,Vector3.ZERO,Vector3(.094,.122,.094),k.uniform("ac8658",.74,.24),"pipe",Vector3(PI*.5,0,0))
	k.part(body,Vector3(.235,0,.051),Vector3(.041,.142,.041),iron,"round",Vector3(PI*.5,0,0))
	return body

func decorate(i,at,b):
	var item
	var spot=at+Vector3(-.31,0,.095)
	var left=Vector3(-2.61,BASE,1.69)
	var cabinet=Vector3(2.59,BASE,-2.49)
	var lit=Vector3(-.85,.985,-1.51)
	prop("@wooden_lantern_01",lit,.225,.92)
	lamp(lit+Vector3(.01,.29,.084),"ffb866",1.3,2.55)
	k.b(Vector3(.0,2.438,-2.85),Vector3(2.72,.58,.08),"4b3324","timber")
	k.label3(["白 桦  ·  木 作","今日炖菜    /    姜与苹果","长 途 雪 橇    07:00","北 境 巡 夜 队","雪 线 草 本","三 号 锅 炉"][i],Vector3(0,2.45,-2.794),.162,"f9d2a0",0.,false)
	match i:
		0:
			for j in 3:
				k.b(spot+Vector3(0,.037+j*.06,0),Vector3(1.29,.051,.226),"dcc196","timber","box",Vector3(0,.043*j,0))
			item=prop("+handsaw_wood",spot+Vector3(-.085,.263,0),1.43,1.32)
			prop("+bench_vice_01",at+Vector3(.91,.142,.31),0.,1.18)
			prop("+metal_toolbox",b+Vector3(.41,0,-.08),-.3,1.41)
			prop("+binder_notebook",b+Vector3(-.33,0,.1),-.1,1.37)
			prop("+cross_pein_hammer",b+Vector3(-.36,.034,-.17),.36,1.32).rotate_object_local(Vector3.RIGHT,PI/2)
			for j in 5:
				slab(left+Vector3(0,.094+j*.17,0),Vector3(1.78,.15,.67),"b18155","timber")
			prop("@wooden_axe_02",left+Vector3(.18,1.27,.11),.35,1.57).rotate_object_local(Vector3.RIGHT,.47)
			prop("steel_frame_shelves_01",cabinet,0.,.112)
			for j in 7:
				var pile=Vector3(3.29+(j%2)*.21,.31+floorf(j*.5)*.202,-.32)
				k.b(pile,Vector3(.207,1.94,.207),"8b603d","timber","round",Vector3(1.57,0.,0.))
			block(Vector3(3.38,.64,-.32),Vector3(.69,1.,1.93))
		1:
			prop("+wooden_cutting_board",at+Vector3(.63,0,-.205),-.21,1.36)
			for j in 3:prop("+food_apple_01",at+Vector3(.47+j*.142,.051,-.178+.049*sin(j*4.)),.3*j,1.13)
			prop("+pot_enamel_01",spot,0.,1.96)
			item=prop("+wooden_spoon",spot+Vector3(.398,.028,.084),.42,1.31)
			steam(spot+Vector3.UP*.37)
			meal(b+Vector3(-.28,0,.12))
			apples(b+Vector3(.435,0,-.045))
			meal(spot+Vector3(.573,0,.152))
			prop("+vintage_cabinet_01",cabinet,0.,.99)
			var dining=table(left.x,left.z,1.81,.94)
			for side in [-1,1]:
				meal(dining+Vector3(side*.45,0,.04*side))
				var chair=left+Vector3(side*.48,0,-.84)
				prop("+dining_chair_02",chair,.17*side,1.1)
				block(chair+Vector3.UP*.42,Vector3(.48,.81,.46))
			prop("+vintage_electric_kettle",dining+Vector3(0,0,-.21),.4,.95)
			steam(dining+Vector3(0,.3,-.21),.55)
		2:
			prop("+wooden_cutting_board",spot,0.,1.78)
			item=prop("+metal_toolbox",spot+Vector3(0,.072,0),.19,.9)
			prop("+long_life_food",at+Vector3(.61,0,-.13),-.22,1.22)
			prop("+binder_notebook",b,.2,1.38)
			prop("+wooden_bucket_02",left,0.,.98)
			prop("@wooden_military_crate",left+Vector3(-.52,0,.56),.19,.97)
			block(left+Vector3(-.27,.31,.26),Vector3(1.47,.62,1.14))
			prop("+drawer_cabinet",cabinet,0.,1.18)
			# Waxed runners, curved bow, and the slats of a two-person sledge.
			for side in [-1,1]:
				var p=Vector3(2.95+side*.381,BASE+.094,-.37)
				k.b(p,Vector3(.08,.108,2.15),"946440","trim")
				h.strip(p+Vector3(0,0,1.03),p+Vector3(0,.267,1.27),.082,"bc8b56","trim")
				for z in [-.7,.56]:k.b(p+Vector3(0,.176,z),Vector3(.08,.35,.08),"8b5634","trim")
			for j in 11:k.b(Vector3(2.95,.61,-1.16+j*.159),Vector3(.962,.062,.143),"ac7943","trim")
			block(Vector3(2.95,.42,-.43),Vector3(.98,.55,2.21))
		3:
			chart(spot+Vector3(0,.011,0),.02)
			item=prop("+seadogs_compass",spot+Vector3(0,.025,0),.21,2.15)
			prop("vintage_radio_transceiver",at+Vector3(.82,0,.03),-.07,1.01)
			chart(b+Vector3(0,.011,0))
			prop("+binder_notebook",b+Vector3(.43,.02,.22),-.1,.81)
			prop("+wooden_bookshelf_worn",cabinet,0.,1.19)
			prop("+ArmChair_01",left+Vector3(-.317,0,0),2.45,1.14)
			block(left+Vector3(-.31,.42,0),Vector3(.92,.82,.88))
			prop("+wooden_stool_01",left+Vector3(.67,0,-.4),.11,1.15)
			prop("@wooden_lantern_01",left+Vector3(.67,.51,-.4),-.28,.84)
			prop("vintage_day_bed",Vector3(3.19,BASE,-.5),-1.571,1.06)
			block(Vector3(3.19,.52,-.5),Vector3(.94,.77,2.07))
		4:
			prop("+wooden_bowl_01",spot,0.,1.24)
			item=prop("+wooden_spoon",spot+Vector3(0,.12,.013),-.21,1.2)
			prop("+wooden_cutting_board",at+Vector3(.494,0,.023),.2,1.05)
			prop("+food_ginger_01",at+Vector3(.423,.1,0),1.32,.654).rotate_object_local(Vector3.RIGHT,PI*.5)
			prop("+wine_bottles_01",at+Vector3(.864,0,-.15),-.15,.89)
			prop("+wicker_basket_01",b+Vector3(.37,0,-.035),-.18,1.23)
			for j in 3:potted(b+Vector3(-.68+.287*j,0,.05*sin(j*2.)),j)
			prop("+vintage_cabinet_01",cabinet,0.,1.04)
			for j in 3:
				k.b(left+Vector3(0,.281+j*.336,0),Vector3(1.94,.097,1.02),"7c583f","boards")
				for col in 4:potted(left+Vector3(-.667+.45*col,.335+j*.336,(1-j)*.28),col+j)
			block(left+Vector3.UP*.49,Vector3(1.9,1.07,.92))
			prop("+potted_plant_01",Vector3(3.2,BASE,-.43),.7,1.26)
		5:
			var tank=spot+Vector3(0,.34,-.14)
			k.b(tank,Vector3(.66,.69,.66),"97482a","rust","round")
			for y in [-.27,.29]:k.b(tank+Vector3(0,y,0),Vector3(.72,.058,.72),"e1b874","steel","round")
			item=valve(spot+Vector3(0,.33,.27))
			prop("+vintage_electric_kettle",b,.08,1.26)
			steam(b+Vector3(0,.4,0))
			prop("portable_generator",left,-.264,1.49)
			block(left+Vector3.UP*.5,Vector3(1.24,.92,.86))
			for x in [2.16,3.16]:
				var tankp=Vector3(x,1.34,-2.14)
				k.b(tankp,Vector3(.92,2.32,.92),"966043","rust","round")
				for y in [-1.1,-.57,.57,1.1]:
					k.b(tankp+Vector3(0,y,0),Vector3(.984,.066,.984),"bc976e","steel","round")
				k.b(tankp+Vector3(0,1.41,0),Vector3(.126,1.11,.126),"b68956","steel","round")
			steam(Vector3(2.12,2.43,-2.17),1.6)
			prop("+metal_toolbox",at+Vector3(.716,0,.018),.35,1.35)
	block(cabinet+Vector3.UP*.907,Vector3(1.76,1.8,.72))
	if i in [1,3,4]:
		k.b(Vector3(-3.477,2.03,.476),Vector3(.625,.09,1.56),"6c4a33","timber")
		potted(Vector3(-3.45,2.09,.59),i)
	if i in [0,2,5]:
		prop("+wooden_stool_01",Vector3(1.96,.183,.69),.28,1.07)
		block(Vector3(1.96,.42,.69),Vector3(.382,.5,.38))
	return item

func finish():
	# Optional scenes have their own parent, so upgrades can be restored across slots.
	var nook=groups[0]
	var c=h.HOUSE
	prop("+Rockingchair_01",c+Vector3(-3.38,.032,2.92),2.58,1.19,nook)
	prop("+ArmChair_01",c+Vector3(3.39,.14,3.21),-2.48,1.05,nook)
	prop("+throw_pillows_01",c+Vector3(3.49,.664,-2.846),.02,1.07,nook)
	prop("+potted_plant_01",c+Vector3(-4.66,.139,3.34),.76,1.12,nook)
	prop("+wooden_stool_01",c+Vector3(-2.47,.14,3.11),.06,1.14,nook)
	prop("+binder_notebook",c+Vector3(-2.47,.65,3.11),.22,.864,nook)
	var ling=OmniLight3D.new()
	nook.add_child(ling)
	ling.position=c+Vector3(-3.6,1.51,2.46)
	ling.omni_range=3.51
	ling.light_color=Color("ffc687")
	ling.light_energy=1.72
	var beds=groups[1]
	for r in rooms:
		for s in [-1,1]:
			var p=r.frame*Vector3(s*2.41,.819,3.61)-h.center
			var base=Node3D.new()
			beds.add_child(base)
			base.transform=Transform3D(r.frame.basis,p)
			k.part(base,Vector3.ZERO,Vector3(1.73,.252,.394),grain)
			for j in 6:
				prop(["@flower_gazania","@flower_heliophila","@fern_02"][(r.index+j)%3],Vector3(-.68+j*.28,.117,0),j*1.26,.73,base)
			for x in [-.65,.65]:
				k.part(base,Vector3(x,-.016,.0),Vector3(.05,.269,.417),k.uniform("6e5545",.76,.37))
	var shade=groups[2]
	# Steam pipes under the hanging herb racks at the east end of town.
	var rack=Node3D.new()
	shade.add_child(rack)
	rack.transform=rooms[4].frame
	rack.position-=h.center
	for i in 3:
		var p=Vector3(3.43,1.22+i*.518,-.6)
		k.part(rack,p,Vector3(.52,.081,1.66),grain)
		for z in [-.48,.0,.48]:
			prop("@fern_02",p+Vector3(0,.059,z),i+z,.71,rack)
	for z in [-1.34,.11]:
		k.part(rack,Vector3(3.61,1.38,z),Vector3(.071,2.49,.076),k.uniform("91623e",.45),"round")
	steam(Vector3(3.4,2.46,-.6),.51,rack)
	# Fixed details in the original home.
	k.at(h.center+h.HOUSE)
	prop("+wine_bottles_01",Vector3(4.7,1.69,1.94),-1.59,1.11)
	prop("+carved_wooden_plate",Vector3(.42,.727,.955),-.22,.86)
	prop("+food_apple_01",Vector3(.42,.755,.955),.9,.91)
	prop("+throw_pillows_01",Vector3(1.962,.812,.237),-PI*.5,.801)
	prop("+vintage_electric_kettle",Vector3(-3.89,2.673,.33),-.352,1.07)
	steam(Vector3(-3.86,2.981,.36),.42)
	k.flush()

func ambience(dt,room,task,progress):
	t+=dt
	for r in rooms:
		var local=r.frame.affine_inverse()*g.player.position
		var near=local.length_squared()<55.
		if not near and r.slide==0. and not r.open:
			r.anim.active=false
			r.greeted=false
			continue
		r.anim.active=true
		if r.slide>0. and absf(local.x)<1.15 and absf(local.z-3.36)<.65 and local.y<2.65:r.open=true
		elif local.z<.9 or local.z>6.42 or absf(local.x)>2.87:r.open=false
		r.slide=move_toward(r.slide,1. if r.open else 0.,dt*1.93)
		r.door.position=r.frame*Vector3(-1.719*smoothstep(0.,1.,r.slide),.146,3.36)
		var want=0.
		if room==r.index:
			want=clampf(atan2(local.x-.97,maxf(.01,local.z+2.51)),-.95,.95)
		r.host.rotation.y=lerp_angle(r.host.rotation.y,r.frame.basis.get_euler().y+want,dt*3.8)
		animate(r,room==r.index,dt)
		if task==r.index:
			var v=sin(progress*PI)
			r.tool.transform=r.rest
			if task==0:r.tool.position+=r.frame.basis*Vector3(.19*sin(progress*31.41)*v,0,0)
			elif task==5:r.tool.rotate_object_local(Vector3.BACK,progress*TAU)
			elif task==1:
				# Lift the spoon from the counter, taste the bowl and set it down.
				r.tool.position+=r.frame.basis*Vector3(.176*v,.223*v,.14*v)
				r.tool.rotate_object_local(Vector3.RIGHT,v*.41)
			else:
				r.tool.position+=r.frame.basis*Vector3(.065*sin(progress*13.),.093,.056*cos(progress*13.))*v
				r.tool.rotate_object_local(Vector3.UP,v*.32*sin(progress*13.))
	for i in lamps.size():
		lamps[i].shadow_enabled=i==room and not g.fast
	for puff in vapor:
		var node=puff[0]
		if node.global_position.distance_squared_to(g.player.position)>30.*30.:continue
		var u=fposmod(t*.518+puff[3],1.)
		node.position=puff[1]+Vector3(.064*sin(u*8.+t),u*.893,.064*cos(t*1.571+u*4.21))*puff[2]
		node.transparency=1.-sin(u*PI)
		node.scale=Vector3.ONE*(.152+.442*u)*puff[2]

func animate(r,indoors,dt):
	var anim=r.anim
	if not indoors:r.greeted=false
	elif not r.greeted:
		r.greeted=true
		anim.play("Wave",.31)
	if not anim.is_playing():anim.play("Idle",.34)
	# Each resident blinks independently. Lip and brow movement follows their reply.
	var phase=t+r.index*1.734
	var speaking=anim.current_animation=="Talk"
	var replying=speaking or anim.current_animation=="Wave"
	var blink=1.-smoothstep(.02,.113,absf(fposmod(phase,3.646+.17*r.index)-1.41))
	var jaw=(.21+.103*sin(phase*20.)+.062*cos(phase*13.21)) if speaking else 0.
	for j in r.face.get_blend_shape_count():
		var val=0.
		match r.face.mesh.get_blend_shape_name(j):
			"browInnerUp":val=.23 if replying else .04
			"eyeBlinkLeft","eyeBlinkRight":val=blink
			"mouthSmileLeft","mouthSmileRight":val=.46 if replying else .081
			"jawOpen":val=jaw
		r.face.set_blend_shape_value(j,move_toward(r.face.get_blend_shape_value(j),val,dt*15.))

func merchandise(i):
	# Thin castings, hooks, stock and pins at eye height break up the broad walls.
	for dy in [.32,.9]:
		k.b(Vector3(0,dy,-1.255),Vector3(2.43,.065,.087),"875934","timber")
	for j in 13:
		k.b(Vector3(-.861+j*.196,.613,-1.246),Vector3(.187,.54,.064),"b18b64" if j%3 else "9f7754","timber")
	for j in 2:
		var y=1.74+j*.481
		k.b(Vector3(3.48,y,1.487),Vector3(.58,.064,1.926),"97603e","timber")
		for z in [.73,2.25]:
			h.strip(Vector3(3.28,y-.043,z),Vector3(3.72,y-.364,z),.068,"755338","wood")
		for z in 5:
			var p=Vector3(3.456,y+.035,.86+z*.32)
			if (i+j+z)%4==0:potted(p,i+j)
			else:
				k.b(p+Vector3.UP*.132,Vector3(.193,.263,.193),["a7764d","867362","43636b","7b433d"][(i+j+z)%4],"base","round")
				k.b(p+Vector3.UP*.264,Vector3(.212,.055,.212),"b7906e","trim","round")
				k.b(p+Vector3.UP*.13,Vector3(.197,.087,.197),"dbcba3","base","round")
	if i in [0,1,2,3,4]:
		for j in 2:
			k.b(Vector3(-1.934,1.37+.661*j,-2.634),Vector3(1.162,.078,.513),"815436","boards")
			for off in [-.412,.412]:
				k.b(Vector3(-1.934+off,1.238+.661*j,-2.705),Vector3(.054,.33,.073),"5a4837","rust")
		var base=Vector3(-1.934,1.412,-2.634)
		match i:
			0:
				prop("+metal_toolbox",base,0.,1.29)
				prop("+wooden_bucket_02",base+Vector3(0,.665,0),.31,.812)
				for j in 3:prop("wooden_crate_02",Vector3(2.62,.223+j*.684,-2.516),PI/2.,.77)
			1:
				apples(base)
				prop("+wine_bottles_01",base+Vector3(0,.66,0),.015,1.12)
				prop("+long_life_food",Vector3(2.55,1.051,-2.349),0.,1.39)
			2:
				prop("+long_life_food",base,0.,1.32)
				prop("+metal_toolbox",base+Vector3(0,.661,0),.12,1.24)
			3:
				books(base+Vector3(-.337,0,0),9)
				potted(base+Vector3(0,.665,0),2)
				for j in 4:books(Vector3(1.995,.372+.463*j,-2.263),12-j)
			4:
				potted(base,1)
				potted(base+Vector3(.35,.661,0),2)
				potted(base+Vector3(-.32,.661,0),0)
				prop("+wine_bottles_01",Vector3(2.632,1.109,-2.337),.0,1.52)
	else:
		for j in 3:
			k.b(Vector3(-1.84+j*.214,1.677,-2.55),Vector3(.13,2.91,.13),"a78361","steel","round")
			for y in [1.36,2.61]:k.b(Vector3(-1.84+j*.214,y,-2.55),Vector3(.195,.067,.195),"845b45","steel","round")
