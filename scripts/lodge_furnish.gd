extends RefCounted
const PALETTE=["385650","95503b","384e5b","386566","876245","654036","4f5958"]
const GLOW=["ffc17c","ffd091","a8d3ee","ffb26e","fdce9c","fbb26e","ffe1b4"]
var k
var w
var current
var tint
var kind
var ground=.184

func _init(world):
	w=world
	k=w.places.k

func prop(model,p,facing=.0,scale=1.,distance=42.):
	return k.model(model,p,facing,Vector3.ONE*scale,distance)

func beam(p,q,width,color,material="boards",shape="box"):
	var dir=q-p
	k.b((p+q)*.5,Vector3(width,dir.length(),width),color,material,shape,Quaternion(Vector3.UP,dir.normalized()).get_euler())

func material(color,mat="boards"):
	var m=k.mats[mat].duplicate()
	m.vertex_color_use_as_albedo=false
	m.albedo_color=Color(color)
	return m

func install(room):
	current=room
	kind=room.type
	tint=PALETTE[kind]
	k.region=1450+room.uid
	k.at(room.tr.origin,room.tr.basis.get_euler().y)
	# Two casements have physical bars and a raised counter, with real views.
	for s in [-1.,1.]:
		var x=s*2.52
		k.b(Vector3(x,1.743,3.176),Vector3(2.168,.064,.116),tint,"boards")
		for j in [-.54,0.,.54]:k.b(Vector3(x+j,1.772,3.19),Vector3(.051,1.713,.133),"593c2d","boards")
		k.b(Vector3(x,1.0,3.022),Vector3(2.223,.057,.29),"775643","boards")
		k.b(Vector3(x,2.552,3.187),Vector3(2.1,.182,.224),"4f4033","wood")
		for j in 9:
			var length=.21+.048*cos(j*2.1)
			k.b(Vector3(x+.228*(j-4),2.43-length*.5,3.035),Vector3(.231,length,.052),tint,"base","box",Vector3(-.104,-.155+.12*sin(j),.014))
			k.b(Vector3(x+.228*(j-4),2.456-length,3.017),Vector3(.23,.026,.056),"dfbb80")
		# Weathered slatted shutters are tied back against the facade.
		for j in [-1.,1.]:
			for n in 7:k.b(Vector3(x+1.265*j,1.111+n*.212,3.382),Vector3(.401,.191,.077),tint,"boards","box",Vector3(.186,0,0))
			for h in [1.13,2.346]:k.b(Vector3(x+1.264*j,h,3.45),Vector3(.49,.053,.052),"514736","rust")
		k.b(Vector3(x,.84,3.514),Vector3(1.77,.29,.511),"725335","boards")
		for n in range(-2,3):
			var bunch=Vector3(x+.318*n,.998,3.537)
			if current.site in [11,13]:k.b(bunch-Vector3.UP*.033,Vector3(.37,.124,.486),"d5d7da","frost")
			else:
				for j in 4:
					var length=.077+.092*absf(cos(n+j))
					var p=bunch+Vector3(.125*sin(j*2.-n),length,.103*cos(n*4.+j))
					beam(bunch,p,.022,"616441","base","pipe")
					k.b(p,Vector3(.094,.112,.093),"4d6c46","base","ball")
					if j%2==0:k.b(p+Vector3.UP*.064,Vector3(.053,.057,.056),"eca449" if n%2 else "d28b79","base","ball")
	k.b(Vector3(-1.277,1.89,3.426),Vector3(.531,.841,.097),tint,"boards")
	k.label3(room.title.replace("房","")+"\n客房",Vector3(-1.28,1.898,3.489),.092,"f5ddad")
	_door(room)
	_bedroom(room)
	_worktable(room)
	_entrance(room)
	_postcard(room)
	k.flush()

func _door(room):
	var leaf=AnimatableBody3D.new()
	w.root.add_child(leaf)
	leaf.sync_to_physics=false
	leaf.name="GuestDoor"+str(room.uid)
	var home=Vector3(.0,1.46,2.878)
	leaf.transform=room.tr*Transform3D(Basis.IDENTITY,home)
	room.door=leaf
	room.home=home
	var oak=material("735039")
	var paint=material(tint)
	var metal=k.uniform("b59360",.68,.413)
	k.part(leaf,Vector3.ZERO,Vector3(1.587,2.534,.079),paint)
	for j in [-1.,1.]:
		k.part(leaf,Vector3(j*.705,0,0),Vector3(.17,2.52,.125),oak)
		for n in [-1.,0.,1.]:k.part(leaf,Vector3(.0,n*1.152,j*.034),Vector3(1.4,.138,.087),oak)
		k.part(leaf,Vector3(-.566,-.213,j*.107),Vector3(.058,.263,.071),metal,"pipe")
		for n in [-1.,1.]:k.part(leaf,Vector3(-.566,-.213+n*.106,j*.081),Vector3(.082,.048,.114),metal)
	k.solid(Vector3.ZERO,Vector3(1.59,2.536,.117),leaf)
	k.b(Vector3(.813,2.792,2.854),Vector3(3.436,.114,.14),"4b4944","rust")

func _bedroom(room):
	# Low rafters and a floor rug delineate a dry patch at the entrance.
	for j in 20:
		var col=tint if j%2 else "624732"
		k.b(Vector3(.0,ground+.008,j*.157-1.62),Vector3(1.923,.021,.158),col,"base")
		for s in [-1.,1.]:
			k.b(Vector3(s*.794,ground+.022,j*.157-1.62),Vector3(.088,.009,.126),"ba9967")
			if j%2==0:k.b(Vector3(s*.652,ground+.025,j*.157-1.62),Vector3(.092,.009,.092),"b2a277","base","box",Vector3(0,.785,0))
	k.b(Vector3(.0,3.168,-.34),Vector3(7.918,.095,.232),"513524","boards")
	prop("+lantern_chandelier_01",Vector3(.0,3.161,-.316),.23,.92)
	room.lamp=k.lamp(Vector3(.0,2.54,-.33),GLOW[kind],1.23,5.44)
	room.lamp.light_specular=.46
	var shelf=Vector3(-.745,ground,-2.692)
	var library=kind in [2,5]
	prop("+wooden_bookshelf_worn" if library else ("+drawer_cabinet" if kind in [4,6] else "+vintage_cabinet_01"),shelf,.0,1.019)
	k.solid(shelf+Vector3.UP*.64,Vector3(1.288,1.31,.581))
	if library:
		for h in 4:
			for n in (7 if h%2 else 11):
				var tall=.148+.061*absf(cos(h*1.75+n*3.4))
				var at=shelf+Vector3(-.483+n*.079,.146+h*.328+tall*.5,.094)
				k.b(at,Vector3(.077,tall,.171),["933d2c","4a6351","9b673c","514142",tint][(n+2*h)%5],"boards")
				k.b(at+Vector3(.0,.032,.089),Vector3(.069,.024,.009),"bea06b")
	var corner=Vector3(3.393,ground,-.347)
	prop("+Rockingchair_01" if kind%2==0 else "+ArmChair_01",corner,-1.797,.778)
	k.solid(corner+Vector3.UP*.43,Vector3(.746,.843,.78))
	k.b(Vector3(2.474,2.337,-2.944),Vector3(2.31,.134,.26),"755338","wood")
	for j in 4:
		var x=1.876+.387*j
		k.b(Vector3(x,2.469,-2.866),Vector3(.138,.169,.133),"cba575","base","pipe")
		k.b(Vector3(x,2.56,-2.866),Vector3(.146,.018,.137),tint,"steel","pipe")
	for j in [-1.,1.]:
		for i in 5:
			var x=-3.774
			k.b(Vector3(x,1.02+i*.203,.734*j-.16),Vector3(.036,.194,1.251),"7e5436","boards")
	prop("+throw_pillows_01",Vector3(2.997,.652,-1.607),-.043,.781)
	prop("+wooden_bucket_02",Vector3(-3.321,ground,-.362),-.26,.831)
	prop("+potted_plant_01",Vector3(1.956,1.036,2.937),.23,.801)
	prop("+wicker_basket_01",Vector3(-1.921,ground,2.18),.15,1.19)
	# Mended work clothes and tools hang across from the bed.
	k.b(Vector3(-2.533,2.318,2.913),Vector3(1.871,.094,.122),"6a4b32","boards")
	for j in 4:k.b(Vector3(-3.193+j*.412,2.274,2.862),Vector3(.041,.112,.121),"5a4f3b","rust")
	_stove(room)
	room.heater=k.lamp(Vector3(-2.068,1.132,-.793),"ff8c49",1.78,3.057)
	room.heater.light_specular=.14
	# Thin stamped threshold ramps respect the actual ground under each porch.
	var floor=room.tr.origin.y+.154
	var hi=.0
	for x in [-.606,.0,.606]:
		var step=room.tr*Vector3(x,0.,4.08)
		hi=maxf(hi,floor-w.height(step.x,step.z))
	hi=clampf(hi,.158,.622)
	var slope=Vector3(atan2(hi,.874),0.,0.)
	var depth=Vector2(.883,hi).length()
	k.b(Vector3(0,.115-hi*.5,3.685),Vector3(1.624,.076,depth),"8e7253","boards","box",slope)
	k.solid(Vector3(0,.115-hi*.5,3.685),Vector3(1.624,.079,depth),null,slope)

func _worktable(room):
	var p=Vector3(2.163,1.096,1.42)
	# The old cabin table is 114% of a 0.8 m tall workbench.
	match kind:
		0:
			prop("+metal_toolbox",p,-.11,.91)
			prop("+cross_pein_hammer",p+Vector3(.175,.01,.275),.442,.97)
		1:
			prop("+wooden_cutting_board",p,0,.851)
			prop("+wooden_bowl_01",p+Vector3(-.202,.011,.142),.1,1.04)
			for j in 3:prop("+food_apple_01",p+Vector3(.133*j,.022,.077*cos(2.31*j)),j*.31,1.07)
		2:
			prop("vintage_radio_transceiver",p,-.11,.874)
			prop("+seadogs_compass",p+Vector3(.342,0,.25),.3,1.23)
		3:
			prop("+pot_enamel_01",p,.13,1.369)
			prop("+wooden_spoon",p+Vector3(.234,.023,.185),.5,1.23)
		4:
			prop("+handsaw_wood",p,-.112,1.17)
			prop("+cross_pein_hammer",p+Vector3(.283,.0,.152),.16,.73)
		5:
			prop("+binder_notebook",p,.118,1.33)
			prop("+long_life_food",p+Vector3(.379,.0,.165),.1,1.)
		6:
			prop("+vintage_electric_kettle",p,.128,1.212)
			prop("+food_ginger_01",p+Vector3(.325,.0,.156),-.57,1.33)
	var service=Vector3(-3.274,ground,.659)
	if kind in [2,3,4]:
		prop("wooden_crate_02",service,.14,1.02)
		prop("ammo_box",service+Vector3.UP*.511,.01,1.384)
	else:
		prop("+wooden_stool_01",service,.316,1.)

func _entrance(room):
	var c=room.tr.origin
	var yard=room.tr*Vector3(-1.841,.0,4.112)
	var y=w.height(yard.x,yard.z)-c.y
	k.b(Vector3(-1.841,y+.715,4.112),Vector3(.105,1.648,.105),"775135","boards")
	k.b(Vector3(-1.841,y+1.29,4.112),Vector3(.466,.483,.157),tint,"boards")
	k.label3(room.title,Vector3(-1.841,y+1.29,4.201),.081,"f5e8bf")
	if kind in [1,5,6]:
		prop("+planter_pot_clay",Vector3(-1.501,y,4.116),.1,.88)
	elif kind in [0,4]:
		prop("@wooden_axe_02",Vector3(-1.605,y,4.223),.124,1.086)
	else:prop("@wooden_lantern_01",Vector3(-1.501,y,4.092),.31,.91)

func upgrade_mesh(room,index):
	var build=Node3D.new()
	w.root.add_child(build)
	build.transform=room.tr
	match index:
		0:
			k.model("+vintage_electric_kettle",Vector3(-2.926,.659,1.657),.19,1.09*Vector3.ONE,71,build)
			for i in 6:
				k.part(build,Vector3(-2.129,.245+.108*floori(i/2.),-1.631+.133*(i%2)),Vector3(.571,.124,.131),material("815932"),"pipe",Vector3(.06,.13,.5*PI))
		1:
			k.model("portable_generator",Vector3(-2.24,.18,1.009),-.32,Vector3.ONE*.843,67,build)
			k.model("vintage_radio_transceiver",Vector3(-2.463,1.975,2.887),PI,Vector3.ONE*.87,64,build)
			k.part(build,Vector3(-2.473,1.952,2.847),Vector3(1.792,.081,.599),material("694a2c"))
			for x in [-1.,1.]:k.part(build,Vector3(-2.47+x*.517,1.811,2.875),Vector3(.044,.25,.051),material("71624e","rust"))
		2:
			var dark=k.uniform("333a36",.47,.57)
			k.part(build,Vector3(1.9,6.225,.21),Vector3(.102,4.98,.102),dark,"round")
			for j in 3:k.part(build,Vector3(1.9,7.62+j*.31,.21),Vector3(2.08-j*.35,.048,.054),dark)
			k.part(build,Vector3(1.9,8.87,.21),Vector3(.175,.265,.171),k.uniform("a3ffd1",.24,.36,2.36),"round")
	return build

const FRAME=Vector3(2.186,1.733,-2.872)

func hang(r,tex=null):
	if not tex:tex=load("res://assets/prints/print"+str((r.type*3+r.site+r.uid)%7)+".jpg")
	var aspect=tex.get_size().aspect()
	r.canvas.mesh.size=Vector2(minf(1.421,.798*aspect),minf(.798,1.421/aspect))
	r.canvas.material_override.albedo_texture=tex

func _postcard(r):
	var p=FRAME
	k.b(p,Vector3(1.614,.972,.069),"eedcbb")
	for s in [-1.,1.]:
		k.b(p+Vector3(.827*s,0,.011),Vector3(.069,1.041,.099),"694129","boards")
		k.b(p+Vector3(0,.489*s,.011),Vector3(1.612,.063,.099),"704632","boards")
		k.b(p+Vector3(.794*s,0,.045),Vector3(.013,.949,.034),"c29555","rust")
		k.b(p+Vector3(0,.454*s,.045),Vector3(1.585,.012,.032),"bc9458","rust")
	r.canvas=MeshInstance3D.new()
	r.canvas.mesh=QuadMesh.new()
	r.canvas.cast_shadow=0
	r.canvas.visibility_range_end=37.
	var emulsion=StandardMaterial3D.new()
	emulsion.roughness=.81
	r.canvas.material_override=emulsion
	w.root.add_child(r.canvas)
	r.canvas.transform=r.tr*Transform3D(Basis.IDENTITY,p+Vector3(0,0,.038))
	hang(r)
	# Dog-eared postcards held in a wire clip, a chest of linen and a half-read book.
	for j in 3:
		var center=Vector3(-3.711,1.416+.033*j,.77+(j-1)*.329)
		k.b(center,Vector3(.019,.281,.232),"d7c29c","base","box",Vector3(.114*cos(j*1.79),0,0))
		k.b(center+Vector3(.015,.122,.0),Vector3(.023,.028,.027),tint,"steel","ball")
		for line in 5:
			var width=.124+.041*cos(line+j*2.4)
			k.b(center+Vector3(.011,.06-.025*line,.083-width*.5),Vector3(.004,.003,width),"68513a")
	var side=Vector3(3.673,1.71,.865)
	for h in [-.291,.291]:
		k.b(side+Vector3(.0,h,.0),Vector3(.372,.049,1.866),"7a5635","boards")
		for ed in [-1.,1.]:beam(side+Vector3(.16,h-.321,ed*.782),side+Vector3(-.129,h-.033,ed*.782),.039,"63483a")
	for j in 12:
		var ht=.188+.068*absf(sin(j*5.11))
		var at=side+Vector3(0,ht*.5-.265,.107*j-.704)
		k.b(at,Vector3(.188,ht,.104),[tint,"725842","753f36","496151"][j%4],"boards")
		for sign_dir in [-1.,1.]:k.b(at+Vector3(-.096,ht*.361*sign_dir,0),Vector3(.003,.009,.085),"e7c89d")
	prop("+wicker_basket_01",side+Vector3(.03,.315,.449),-.13,.793)
	prop("+potted_plant_01",side+Vector3(-.01,.315,-.394),.06,.825)
	for j in 6:
		var x=.371+(j%3)*.228
		var at=Vector3(x,.225+.081*floori(j/3.),-2.71)
		k.b(at,Vector3(.213,.074,.372),"876950" if j%2 else tint,"base","box",Vector3(.0,.12*sin(j),.0))
		k.b(at+Vector3(0,.0,.161),Vector3(.184,.012,.068),"ecce87")
	# Hang drying herbs from the hooks. Leave the counter clear for upgrades.
	for j in 3:
		var top=Vector3(-3.192+j*.412,2.255,2.857)
		if j==2:continue
		for branch in 6:
			var tip=top+Vector3(.11*cos(branch*3.87),-.269+.089*sin(branch*2.),-.093*absf(cos(branch)))
			beam(top,tip,.009,"b6945c","base","pipe")
			k.b(tip,Vector3(.05,.115,.047),"86793e" if j==0 else "547343","base","ball",Vector3(0,0,.32*sin(branch)))
			k.b(tip-Vector3.UP*.057,Vector3(.049,.052,.042),"b9442c" if j==0 else "c99b56","base","ball")

func _stove(r):
	var p=Vector3(-2.627,.768,-.96)
	k.b(p+Vector3(0,-.533,0),Vector3(1.04,.081,1.129),"806e59","block")
	for x in [-.311,.311]:
		for z in [-.231,.231]:
			k.b(p+Vector3(x,-.377,z),Vector3(.094,.226,.092),"343533","rust")
			k.b(p+Vector3(x,-.464,z),Vector3(.137,.047,.135),"766151","steel")
	k.b(p,Vector3(.755,.597,.583),"483d37","steel")
	for h in [-.294,.323]:
		k.b(p+Vector3(0,h,0),Vector3(.914,.053,.744),"4c443d","rust")
		k.b(p+Vector3(0,h+.03,0),Vector3(.947,.024,.744),"655641","steel")
	k.b(p+Vector3(0,.041,.313),Vector3(.628,.425,.067),"211e1a","rust")
	for x in [-.314,.314]:
		k.b(p+Vector3(x,.03,.353),Vector3(.048,.416,.076),"605747","steel")
		for h in [-.11,.152]:k.b(p+Vector3(x,h,.391),Vector3(.048,.045,.032),"ab8346","steel","ball")
	k.b(p+Vector3(.24,.021,.452),Vector3(.031,.194,.042),"b39f7b","steel","pipe")
	for h in [-.061,.102]:k.b(p+Vector3(.24,h,.399),Vector3(.039,.032,.11),"76604a","steel")
	var door=MeshInstance3D.new()
	door.mesh=QuadMesh.new()
	door.mesh.size=Vector2(.526,.315)
	door.cast_shadow=0
	door.visibility_range_end=44.
	door.material_override=ShaderMaterial.new()
	door.material_override.shader=preload("res://scripts/cast_iron.gdshader")
	w.root.add_child(door)
	door.transform=r.tr*Transform3D(Basis.IDENTITY,p+Vector3(0,.044,.352))
	for i in 5:
		k.b(p+Vector3(-.216+.108*i,-.027,.373),Vector3(.017,.181,.015),"34353a","rust","round")
		k.b(p+Vector3(-.216+.108*i,-.232,.303),Vector3(.073,.028,.033),"191d1b","steel")
	k.b(p+Vector3(0,-.21,.412),Vector3(.797,.033,.249),"473b34","rust")
	k.b(p+Vector3(.0,.723,-.192),Vector3(.148,.72,.148),"453f39","rust","round")
	for h in [.412,.82,1.072]:k.b(p+Vector3(0,h,-.192),Vector3(.178,.071,.178),"50463d","steel","round")
	k.b(p+Vector3(.0,1.063,-.332),Vector3(.147,.327,.146),"493b34","rust","round",Vector3(PI*.5,0,0))
	prop("+pot_enamel_01",p+Vector3(.097,.367,.092),.26,1.172)
