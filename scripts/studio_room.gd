extends "res://scripts/lookout_joinery.gd"

# The axes are local to the shop, with the public lane along the +Z facade.
const DARKWOOD="56311f"
const MAPLE="d2a874"
const BLUE="294c4b"
const PLASTER="dfc8a6"
const COPPER="bc7946"
const LEATHER="40272a"
const EBONY="211e21"
const INK="2c2a29"
const CREAM="efddaf"
const FLOOR=.092
const PAPER=preload("res://scripts/studio_paper.gdshader")
const BATHE=preload("res://scripts/studio_chemistry.gdshader")
const FABRIC=preload("res://scripts/studio_textile.gdshader")
var door:AnimatableBody3D
var shop
var plate
var paper
var sample
var label
var tray
var basins=[]
var drawer
var contact
var lens
var pendant
var main
var soft
var ruby
var ruby_glass
var diffuser
var shutter
var desk_light
var spotlight
var indicator
var album
var front
var back
var blinds=[]
var drying=[]
var scale_pins=[]
var clock=.0
var _cover=.0
var _glass=.0
var _fade=.0
var _flip=.0
var _dial=.0
var _next=.0
var _press=.0
var _warm=.0
var _last=-1
var _appearance=.0
var _slide=.0

func _init(parent,kit,studio):
	super(parent,kit)
	shop=studio
	var glass=ShaderMaterial.new()
	glass.shader=load("res://scripts/lookout_glass.gdshader")
	glass.render_priority=-56
	materials.glass=glass
	var walls=k.mats.stucco.duplicate()
	walls.uv1_scale=Vector3.ONE/4.15
	materials.plaster=walls
	var grain=k.mats.timber.duplicate()
	grain.uv1_scale=Vector3.ONE/1.33
	materials.grain=grain
	materials.cream=k.uniform("ffe5b4",.0,.26,1.673)
	materials.blue_lens=k.uniform("123850",.728,.131)
	materials.polish=k.uniform("b68751",.684,.263)
	materials.cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials.seal=k.uniform("211b1b",.023,.659)
	_building()
	_facade()
	_entrance()
	_ceiling()
	trim()
	drapes()
	light_room()
	camera()
	bench()
	washer()
	enlarger()
	gallery()
	sideboard()
	desk()
	_details()
	flush()

func _building():
	limit=300.
	block(Vector3(.0,-.143,.0),Vector3(6.768,.461,6.836),"787269","block")
	for i in 22:
		var x=(i-10.5)*.302
		var cut=-2.84+fposmod(i*1.854,5.613)
		for span in [[-3.42,cut],[cut,3.42]]:
			board(Vector3(x,.071,(span[0]+span[1])*.5),Vector3(.299,.042,span[1]-span[0]-.004),["c7a379","af855e","d3a776","c8a477"][i%4],"grain")
	for s in [-1.,1.]:
		block(Vector3(3.269*s,1.855,0),Vector3(.225,3.564,6.676),BLUE,"timber")
		board(Vector3(3.139*s,2.253,0),Vector3(.05,2.79,6.50),PLASTER,"plaster")
		for i in 13:
			board(Vector3(3.39*s,.222+i*.273,0),Vector3(.036,.235,6.747),"44605b","timber")
	block(Vector3(0,1.826,-3.281),Vector3(6.59,3.665,.24),BLUE,"timber")
	board(Vector3(0,2.198,-3.136),Vector3(6.31,2.837,.064),"9eb1a2","plaster")
	for s in [-1.,1.]:
		for j in 12:
			board(Vector3(0,3.645+j*.155,s*3.273),Vector3(6.64-j*.55,.163,.209),"9e724c" if s<0 else BLUE,"timber")
		var tilt=Basis(SOUTH,-s*.514)
		var mid=Vector3(1.878*s,4.273,.245)
		block(mid,Vector3(4.42,.176,8.071),"563e36","grain",tilt)
		board(mid+UP*.151,Vector3(4.445,.158,8.114),"eef4fa","frost",tilt)
		for j in 13:
			board(mid+SOUTH*(j*.624-3.737)-UP*.129,Vector3(4.34,.103,.107),DARKWOOD,"trim",tilt)
		board(Vector3(s*3.79,3.142,.245),Vector3(.161,.223,8.134),DARKWOOD,"trim")
		for z in [-3.759,4.264]:
			board(Vector3(1.875*s,4.242,z),Vector3(4.421,.255,.148),"9a7547","grain",tilt)
			board(Vector3(1.862*s,4.163,z+s*.002),Vector3(4.376,.055,.155),MAPLE,"trim",tilt)
	board(Vector3(.0,5.443,.245),Vector3(.22,.179,8.075),"ebf0ea","frost")
	for i in 40:
		var x=between(-3.78,3.78)
		var y=5.426-.562*absf(x)
		var span=between(.047,.273)
		pole(Vector3(x,y-span*.5,4.268),span,between(.013,.029),"c7ddee","enamel",-UP,"cone")
	limit=148.

func _facade():
	for s in [-1.,1.]:
		var x=s*2.096
		block(Vector3(x,.456,3.309),Vector3(2.578,.79,.198),BLUE,"grain")
		block(Vector3(x,3.078,3.309),Vector3(2.578,1.095,.203),BLUE,"grain")
		for dx in [-1.103,1.103]:
			block(Vector3(x+dx*s,1.67,3.31),Vector3(.369,1.796,.224),BLUE,"grain")
		collider(Vector3(x,1.68,3.314),Vector3(1.89,1.71,.118))
		for col in [-1,0,1]:
			for j in 2:
				board(Vector3(x+col*.594,1.29+j*.782,3.306),Vector3(.575,.744,.017),"b6d6ec","glass")
			for z in [3.234,3.413]:
				board(Vector3(x+.298+col*.594,1.702,z),Vector3(.041,1.558,.072),MAPLE,"trim")
		for g in [-1.,1.]:
			board(Vector3(x+g*.94,1.69,3.311),Vector3(.125,1.831,.32),MAPLE,"trim")
		for y in [.849,1.688,2.496]:
			board(Vector3(x,y,3.31),Vector3(1.92,.078,.312),MAPLE,"trim")
		board(Vector3(x,.823,3.313),Vector3(2.167,.111,.534),"806440","grain")
		board(Vector3(x,.921,3.494),Vector3(2.071,.094,.169),"ebf4fa","frost")
		for j in 7:
			board(Vector3(x-1.08+j*.36,.43,3.424),Vector3(.028,.693,.047),"94a493","timber")
		for q in [.85,3.274]:
			board(Vector3(s*q,1.834,3.34),Vector3(.157,3.602,.379),DARKWOOD,"trim")
			for h in [.284,2.703,3.369]:
				board(Vector3(s*q,h,3.341),Vector3(.204,.142,.424),MAPLE,"trim")
	block(Vector3(0,3.095,3.32),Vector3(1.759,1.078,.174),BLUE,"grain")
	board(Vector3(.0,2.616,3.467),Vector3(2.18,.178,.377),DARKWOOD,"trim")
	# A projecting enamel sign with a raised gilt edge and an old aperture iris.
	for depth in [[4.935,.726,3.541,DARKWOOD],[4.793,.598,3.59,GOLD],[4.749,.556,3.609,"173b38"]]:
		board(Vector3(0,3.185,depth[2]),Vector3(depth[0],depth[1],.079),depth[3],"trim" if depth[3]!=GOLD else "bronze")
	text("松 影   ·   照 相 馆",Vector3(0,3.181,3.658),.347,"ffe8b7")
	for s in [-1.,1.]:
		var p=Vector3(s*1.962,3.181,3.658)
		hoop(p,.169,.012,"f0c98f",SOUTH)
		for i in 6:
			var t=i*PI/3.
			rod(p+Vector3(cos(t),sin(t),0)*.148,p+Vector3(cos(t+1.56),sin(t+1.56),0)*.081,.009,"f3ce89","bronze")
	for s in [-1.,1.]:
		strip(Vector3(0,5.006,3.472),Vector3(3.08*s,3.49,3.472),.111,MAPLE,"grain")
		strip(Vector3(1.52*s,4.197,3.455),Vector3(1.52*s,3.524,3.455),.082,MAPLE,"grain")
		for i in 6:
			pole(Vector3(s*(.76+.262*i),3.55,3.461),.123+i*.061,.034,COPPER,"bronze")
	for r in [.704,.62]:
		hoop(Vector3(0,4.29,3.467),r,.031,MAPLE,SOUTH,"trim",42)
	pole(Vector3(0,4.284,3.413),.057,.674,"172d30","enamel",SOUTH)
	for i in 12:
		var a=i*PI/6.
		var u=Vector3(cos(a),sin(a),0)
		strip(Vector3(0,4.29,3.495)+u*.501,Vector3(0,4.29,3.495)+u*.597,.032,CREAM,"bronze")
	var hub=Vector3(0,4.29,3.515)
	rod(hub,hub+Vector3(.278,.234,.0),.023,MAPLE,"bronze")
	rod(hub,hub+Vector3(-.112,.486,.0),.016,CREAM,"bronze")
	sphere(hub,.049,GOLD)
	for s in [-1.,1.]:
		lantern(Vector3(3.164*s,2.366,3.721))
		strip(Vector3(3.178*s,2.97,3.453),Vector3(3.178*s,3.36,4.036),.104,MAPLE)
		for j in 9:
			var p=Vector3((1.522+j*.213)*s,.063,3.647+between(-.138,.16))
			emit(k.meshes.ball,p,Basis(UP,between(-.72,.75)).scaled_local(Vector3(.631,between(.154,.389),.56)),"e8eef7","frost")

func lantern(p):
	pole(p+UP*.18,.24,.092,CREAM,"cream")
	for y in [.034,.326]:pole(p+UP*y,.063,.126,DARKWOOD,"iron")
	pole(p+UP*.414,.151,.144,INK,"iron",UP,"cone")
	for i in 4:
		rod(p+axis(i*PI*.5)*.093+UP*.047,p+axis(i*PI*.5)*.093+UP*.321,.009,GOLD,"iron")
	strip(p+UP*.48,p+UP*.654,.032,METAL,"iron")
	strip(p+UP*.651,p+UP*.651-SOUTH*.332,.038,METAL,"iron")
	lamp(p+UP*.167+SOUTH*.05,.751,2.5,"ffb95e")

func _entrance():
	# A continuous, shallow ramp joins the street and floor. No step assist.
	var r=Basis(EAST,.078)
	block(Vector3(.0,-.051,4.02),Vector3(2.244,.181,1.618),"b09669","grain",r)
	for i in 9:
		var z=3.353+.165*i
		board(Vector3(0,.038-(z-4.02)*.078,z),Vector3(2.223,.015,.158),MAPLE,"trim",r)
	for s in [-1.,1.]:
		board(Vector3(1.114*s,-.026,4.024),Vector3(.05,.237,1.601),DARKWOOD,"trim",r)
	door=AnimatableBody3D.new()
	door.sync_to_physics=false
	root.add_child(door)
	door.name="RailDoor"
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.641,2.401,.104)
	shape.position=Vector3(0,1.31,0)
	door.add_child(shape)
	var wood=k.mats.timber.duplicate()
	wood.albedo_color=Color("634629")
	var dark=k.uniform("3a251a")
	var green=k.uniform("265152",.063,.641)
	fixture(door,Vector3(0,1.31,0),Vector3(1.635,2.39,.104),wood)
	for s in [-1.,1.]:
		for i in 2:
			fixture(door,Vector3((i-.5)*.73,.742,.059*s),Vector3(.631,.94,.048),green)
		for x in [-.774,0.,.774]:
			fixture(door,Vector3(x,1.309,.075*s),Vector3(.107,2.408,.053),dark)
		for h in [.208,1.299,2.443]:
			fixture(door,Vector3(0,h,.078*s),Vector3(1.629,.107,.064),dark)
		fixture(door,Vector3(0,1.857,.067*s),Vector3(1.378,.944,.034),green)
		for i in 4:
			fixture(door,Vector3((i-1.5)*.36,1.833,.098*s),Vector3(.042,.998,.041),wood)
		fixture(door,Vector3(-.654,1.16,.159*s),Vector3(.036,.371,.044),GOLD,.72,.21,"round")
		for h in [.999,1.324]:
			fixture(door,Vector3(-.654,h,.107*s),Vector3(.035,.041,.135),GOLD,.71,.24)
	board(Vector3(.832,2.676,3.751),Vector3(3.66,.072,.077),METAL,"iron")
	for x in [-.925,.787,2.587]:
		board(Vector3(x,2.719,3.587),Vector3(.082,.115,.419),DARKWOOD,"iron")
		pole(Vector3(x,2.719,3.798),.023,.026,GOLD,"bronze",SOUTH)
	for x in [-.616,.616]:
		fixture(door,Vector3(x,2.591,.046),Vector3(.187,.085,.187),METAL,.63,.34,"round",Basis(EAST,PI/2.))
	reset(false,false)


func _ceiling():
	for i in 5:
		var z=-2.94+1.479*i
		board(Vector3(0,3.483,z),Vector3(6.461,.213,.199),"895f3c","grain")
		board(Vector3(0,4.376,z),Vector3(.127,1.76,.122),"896745","grain")
		for s in [-1.,1.]:
			strip(Vector3(0,5.218,z),Vector3(3.21*s,3.394,z),.178,"915e37","grain")
			strip(Vector3(s*1.54,3.47,z),Vector3(0,4.779,z),.105,MAPLE,"trim")
			strip(Vector3(s*2.50,3.422,z),Vector3(s*3.081,2.754,z),.119,"8c603e","grain")
			board(Vector3(s*3.038,1.804,z),Vector3(.149,3.401,.198),"986948","grain")

func trim():
	for s in [-1.,1.]:
		for y in [.196,.831,1.031,3.112]:
			board(Vector3(3.076*s,y,0),Vector3(.128,.095,6.438),"956947","grain")
			board(Vector3(0,y,-3.059),Vector3(6.149,.097,.122),"ae8150","grain")
		for i in 34:
			board(Vector3(3.11*s,.565,-2.979+i*.181),Vector3(.064,.914,.176),"906338" if i%3 else "a47145","grain")
		for z in [-2.22,-.734,.74,2.218]:
			board(Vector3(s*3.083,2.086,z),Vector3(.045,1.906,.041),"927243","trim")
	# The old carpet has woven borders, cut fringe and a smaller lamp mat.
	var rug=ShaderMaterial.new()
	rug.shader=FABRIC
	rug.set_shader_parameter("carpet",true)
	var carpet=fixture(root,Vector3(.0,.098,.487),Vector3(2.788,.016,3.718),rug)
	carpet.cast_shadow=0
	for i in 76:
		for s in [-1.,1.]:
			board(Vector3(-1.377+i*.0367,.101,.485+s*1.913),Vector3(.021,.009,between(.094,.128)),MAPLE,"cloth",Basis(UP,between(-.05,.05)))

func _drape(p,width,height,full,angle=.0):
	var cloth=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 56:
		for j in 12:
			for v in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(1,1),Vector2(0,1),Vector2(0,0)]:
				var x=(i+v.x)/56.
				var y=(j+v.y)/12.
				var wave=sin(x*31.4159+.248*y)+.26*sin(x*62.83-.373*y)
				var wide=width*(1.-.41*sin(y*2.647)) if not full else width
				var side=x*wide if not full else (x-.5)*wide
				var down=y*(height+.021*wave+.011*sin(x*15.73))
				cloth.set_uv(Vector2(x,y))
				cloth.add_vertex(Vector3(side,-down,wave*(.046+.03*y)))
	cloth.index()
	cloth.generate_normals()
	var mesh=MeshInstance3D.new()
	mesh.mesh=cloth.commit()
	root.add_child(mesh)
	mesh.transform=Transform3D(Basis(UP,angle),p)
	var velvet=ShaderMaterial.new()
	velvet.shader=FABRIC
	mesh.material_override=velvet
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mesh.visibility_range_end=53.
	return mesh

func drapes():
	for s in [-1.,1.]:
		var x=2.037*s
		rod(Vector3(x-1.102,2.817,2.986),Vector3(x+1.094,2.817,2.986),.021,GOLD,"bronze")
		for side in [-1.,1.]:
			var edge=Vector3(x+side*1.002,2.777,2.936)
			var drop=_drape(edge,.514,2.06,false)
			drop.scale.x=-side
			for i in 5:hoop(edge+Vector3(-side*i*.116,.039,.054),.045,.008,GOLD,EAST)
			rod(edge+Vector3(.047*side,-1.242,.061),edge+Vector3(-.353*side,-1.226,.077),.019,GOLD,"bronze")
		var shade=fixture(root,Vector3(x,2.78,3.127),Vector3(1.991,.014,.036),k.uniform("281e20"))
		blinds.append(shade)
	_drape(Vector3(-2.922,3.083,.293),2.646,2.932,true,PI*.5)

func light_room():
	# Warm pendants in the public room, ruby light only for the wet process.
	model("+lantern_chandelier_01",Vector3(0,3.433,.121),.33,.974)
	main=lamp(Vector3(.0,2.49,.076),4.78,6.82,"ffdfac")
	soft=lamp(Vector3(-1.719,2.088,-1.833),2.24,3.81,"ffc683")
	desk_light=lamp(Vector3(2.136,1.842,.369),1.15,2.41,"ffb169")
	ruby=lamp(Vector3(.043,2.27,-2.016),.0,4.847,"ff5941")
	for s in [-1.,1.]:
		var x=s*1.557
		rod(Vector3(x,3.42,-1.49),Vector3(x,2.746,-1.49),.012,LEATHER)
		pole(Vector3(x,2.751,-1.49),.106,.081,INK)
		pole(Vector3(x,2.643,-1.49),.143,.224,BLUE,"enamel",UP,"cone")
		pole(Vector3(x,2.57,-1.49),.013,.213,MAPLE,"bronze")
		var shade=fixture(root,Vector3(x,2.548,-1.49),Vector3(.196,.13,.196),materials.cream,.0,.29,"ball")
		scale_pins.append(shade)
	var p=Vector3(1.841,2.817,-2.239)
	pole(p+UP*.352,.715,.013,INK)
	pole(p+UP*.114,.094,.151,INK)
	pole(p-UP*.118,.058,.131,GOLD,"bronze")
	ruby_glass=fixture(root,p,Vector3(.217,.235,.217),k.uniform("ab3b28"),.0,.4,"round")
	for j in 6:
		var a=axis(j*PI/3.)*.122
		rod(p+a-UP*.12,p+a+UP*.125,.007,INK,"iron")
	var switch=Vector3(2.821,1.52,1.42)
	board(Vector3(3.044,2.792,1.42),Vector3(.157,.234,.185),DARKWOOD,"trim")
	rod(Vector3(3.04,2.837,1.42),Vector3(2.821,2.837,1.42),.014,COPPER)
	rod(switch,Vector3(2.821,2.837,1.42),.007,"b8a979","cloth")
	pole(switch,.109,.039,MAPLE,"trim",UP,"cone")
	hoop(switch-UP*.084,.051,.008,GOLD,SOUTH)
	text("灯 绳",Vector3(2.991,1.556,1.425),.091,DARKWOOD,-PI*.5,true)

func _bellows(p,depth,width,height,angle):
	var skin=SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cross_section=[Vector2(-1.,-.85),Vector2(-.85,-1.),Vector2(.85,-1.),Vector2(1.,-.85),Vector2(1.,.85),Vector2(.85,1.),Vector2(-.85,1.),Vector2(-1.,.85)]
	for j in 28:
		for i in 8:
			for v in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(1,1),Vector2i(0,1),Vector2i(0,0)]:
				var t=(j+v.y)/28.
				var dim=Vector2(width,height)*(.5-.169*t)-Vector2.ONE*.026*((j+v.y)%2)
				var point=cross_section[(i+v.x)%8]*dim
				skin.set_color(Color("6f3325") if (j+v.y)%2==0 else Color("21131b"))
				skin.add_vertex(Vector3(point.x,point.y,depth*(t-.5)))
	skin.generate_normals()
	var folded=MeshInstance3D.new()
	folded.mesh=skin.commit()
	folded.material_override=materials.cloth
	folded.position=p
	folded.basis=angle
	folded.visibility_range_end=53.
	root.add_child(folded)

func camera():
	# Mahogany field camera with a compressed leather bellows, toothed brass
	# focusing rack, nested lens cells and a cable release.
	var p=shop.LENS+UP*1.526
	var b=Basis(UP,.633)
	collider(Vector3(p.x,.833,p.z),Vector3(1.007,1.47,.986))
	for j in 3:
		var side=axis(.613+TAU*j/3.)
		var tip=Vector3(p.x,.118,p.z)+side*.619
		var base=p-UP*.374+side*.101
		strip(base,tip,.066,MAPLE,"grain",.088)
		for sign in [-1.,1.]:
			var v=UP.cross(side)*sign*.044
			strip(base+v,base.lerp(tip,.66)+v,.038,"945a30","grain")
		for t in [.07,.534,.77,.961]:
			var hand=base.lerp(tip,t)
			pole(hand,.044,.067,GOLD,"bronze",tip-base)
		rod(base.lerp(tip,.509),p-UP*.892,.007,GOLD,"bronze")
	for i in 3:pole(p-UP*(.378-i*.049),.055,.142-i*.022,GOLD if i==1 else DARKWOOD,"bronze" if i==1 else "trim")
	board(p+b*Vector3(0,-.239,.036),Vector3(.449,.076,.762),"995430","grain",b)
	for s in [-1.,1.]:
		board(p+b*Vector3(.145*s,-.194,.037),Vector3(.027,.035,.733),GOLD,"bronze",b)
		for i in 17:
			board(p+b*Vector3(.144*s,-.171,-.122+i*.026),Vector3(.035,.007,.014),"c29458","bronze",b)
	for end in [[-.284,.579,.495],[.24,.408,.382]]:
		var q=p+b*SOUTH*end[0]
		board(q,Vector3(end[1],end[2],.066),"a65531","grain",b)
		for x in [-1.,1.]:
			for y in [-1.,1.]:
				var c=q+b*Vector3(x*(end[1]*.5-.024),y*(end[2]*.5-.021),.0)
				board(c,Vector3(.062,.051,.078),GOLD,"bronze",b)
				pole(c+b*SOUTH*.041,.018,.011,MAPLE,"bronze",b*SOUTH)
	_bellows(p,.497,.478,.384,b)
	for t in [[.282,.145,.038],[.317,.129,.024],[.365,.113,.097],[.424,.131,.036],[.451,.118,.017]]:
		pole(p+b*SOUTH*t[0],t[2],t[1],GOLD if t[0]!=.365 else INK,"bronze",b*SOUTH)
	pole(p+b*SOUTH*.462,.017,.103,"141d26","blue_lens",b*SOUTH)
	hoop(p+b*SOUTH*.476,.091,.004,"d4ae69",b*SOUTH)
	pole(p+b*Vector3(-.269,.012,.237),.093,.031,GOLD,"bronze",b*EAST)
	lens=pivot(p+b*Vector3(.236,.131,.252),"ShutterDial")
	lens.basis=b
	fixture(lens,ZERO,Vector3(.068,.053,.068),GOLD,.75,.26,"round",Basis(EAST,PI*.5))
	fixture(lens,Vector3(0,.054,.013),Vector3(.009,.091,.033),CREAM)
	var last=p+b*Vector3(.151,-.115,.275)
	for j in 18:
		var u=(j+1)/18.
		var next=p+b*Vector3(.151+sin(u*PI)*.215,-.115-.422*sin(u*2.181),.275-.517*u)
		rod(last,next,.006,LEATHER)
		last=next
	pole(last,.094,.026,GOLD,"bronze")


func _photo(id,p,width,angle=Basis.IDENTITY,curl=.0):
	var node=MeshInstance3D.new()
	var sheet=QuadMesh.new()
	sheet.size=Vector2(width,width*.606)
	if curl>.0:
		sheet.subdivide_width=9
		sheet.subdivide_depth=4
	node.mesh=sheet
	var silver=ShaderMaterial.new()
	silver.shader=PAPER
	if id!="":silver.set_shader_parameter("negative",shop.get_texture(id))
	silver.set_shader_parameter("curl",curl)
	node.material_override=silver
	root.add_child(node)
	node.transform=Transform3D(angle,p)
	node.visibility_range_end=53.
	node.cast_shadow=0
	return node

func _moulding(p,width,roll=Basis.IDENTITY,thick=.056):
	var h=width*.606
	board(p-SOUTH*.018,Vector3(width+.054,h+.056,.075),DARKWOOD,"trim",roll)
	for s in [-1.,1.]:
		board(p+roll*Vector3(.0,s*h*.5,.023),Vector3(width+.04,thick,.05),MAPLE,"trim",roll)
		board(p+roll*Vector3(s*width*.5,.0,.023),Vector3(thick,h,.053),MAPLE,"trim",roll)
		board(p+roll*Vector3(.0,s*h*.5,.052),Vector3(width+.044,.009,.006),GOLD,"bronze",roll)

func bench():
	limit=142.
	var mid=Vector3(.397,1.023,-2.507)
	board(mid,Vector3(4.782,.127,1.159),MAPLE,"grain")
	collider(Vector3(.38,.55,-2.496),Vector3(4.729,.946,1.132))
	for z in [-2.017,-2.936]:
		for x in [-1.856,-.81,.83,2.666]:
			board(Vector3(x,.571,z),Vector3(.126,.94,.135),DARKWOOD,"trim")
			board(Vector3(x,.199,z),Vector3(.16,.141,.152),COPPER,"bronze")
	for i in 7:
		var p=Vector3(-1.611+i*.667,.849,-2.048)
		board(p,Vector3(.648,.199,.168),"995c37","trim")
		board(p+SOUTH*.091,Vector3(.597,.142,.024),MAPLE,"trim")
		rod(p+SOUTH*.103,p+SOUTH*.149,.018,GOLD,"bronze")
		sphere(p+SOUTH*.146,.03,COPPER)
		for j in 4:
			var axis=Vector3(.17,.0,.0)
			board(p+Vector3(.0,.0,-.07)-UP*(.55-.078*j),Vector3(.536,.075,.262),["2f4f4d","9a4737","dec499","614b3d"][(i+j)%4],"enamel",Basis(UP,between(-.05,.05)))
			board(p+Vector3(.0,.0,.063)-UP*(.55-.078*j),Vector3(.224,.039,.006),CREAM,"cloth")
	board(Vector3(.38,.239,-2.314),Vector3(4.737,.09,.667),DARKWOOD,"grain")
	for i in 5:
		var p=Vector3(-1.31+i*.826,1.127,-1.997)
		board(p,Vector3(.73,.018,.122),"311e1c","trim")
		var tag=text(["04  水 洗","03  定 影","02  显 影","01  曝 光","量 杯"][i],p+UP*.013,.059,"ffe9bc")
		tag.rotation.x=-PI*.5
	for x in [-1.68,2.37]:
		for i in 3:
			_flask(Vector3(x+.186*i,1.09,-2.842),.218+.047*i,i)
	for i in 3:
		var a=Vector3(.59+i*.184,1.105,-2.861)
		pole(a+UP*.049,.124,.057,"647677","enamel")
		hoop(a+UP*.118,.057,.004,CREAM)

func _flask(p,h,i):
	var tone=["63341b","193839","412d20","b1beb1"][i%4]
	pole(p+UP*h*.323,h*.631,h*.22,tone,"enamel")
	pole(p+UP*h*.624,h*.239,h*.227,tone,"enamel",UP,"cone")
	pole(p+UP*h*.748,h*.271,h*.109,tone,"enamel")
	pole(p+UP*h*.91,h*.14,h*.128,GOLD,"bronze")
	pole(p+UP*h*.343,h*.289,h*.224,CREAM,"cloth")
	for n in 3:board(p+Vector3(0,h*(.27+.069*n),h*.23),Vector3(h*.19,.006,.004),DARKWOOD,"cloth")

func washer():
	for i in 3:
		var origin=Vector3(.342-.826*i,1.096,-2.399)
		var tray_node=pivot(origin,"SilverBath"+str(i))
		if i==0:tray=tray_node
		var enamel=k.uniform(["c2baa6","809b9a","9ea6a5"][i],.126,.262)
		fixture(tray_node,ZERO,Vector3(.748,.018,.552),enamel)
		for s in [-1.,1.]:
			fixture(tray_node,Vector3(s*.37,.055,0),Vector3(.021,.121,.548),enamel)
			fixture(tray_node,Vector3(0,.055,s*.276),Vector3(.766,.121,.022),enamel)
		for n in 15:
			fixture(tray_node,Vector3(-.326+.0466*n,.014,0),Vector3(.011,.016,.412),enamel)
		var fluid=ShaderMaterial.new()
		fluid.shader=BATHE
		fluid.set_shader_parameter("wash",Color(["ceae73","85b1c1","82a9bd"][i]))
		fluid.render_priority=-43
		var surface=MeshInstance3D.new()
		surface.mesh=PlaneMesh.new()
		surface.mesh.size=Vector2(.729,.534)
		surface.position=UP*.076
		surface.material_override=fluid
		surface.cast_shadow=0
		tray_node.add_child(surface)
		basins.append(fluid)
	var corner=Vector3(-1.312,1.102,-2.789)
	var a=corner
	for j in 15:
		var t=j/14.
		var b=corner+Vector3(.0,.287+.129*sin(PI*t),.138*(1.-cos(PI*t)))
		rod(a,b,.017,COPPER,"bronze","round")
		sphere(b,.018,COPPER)
		a=b
	pole(a-UP*.027,.054,.023,INK,"iron")
	for s in [-1.,1.]:
		var p=corner+EAST*.145*s
		pole(p+UP*.054,.114,.023,GOLD,"bronze")
		hoop(p+UP*.117,.051,.012,"da6742" if s<.0 else "397593")
		rod(p+UP*.117+EAST*.041,p+UP*.117-EAST*.041,.011,GOLD,"bronze")
	paper=_photo("",Vector3(.0,1.16,-2.38),.607,Basis(EAST,-PI*.5),.22)
	paper.visible=false

func enlarger():
	var p=Vector3(1.168,1.119,-2.399)
	board(p,Vector3(.7,.057,.572),DARKWOOD,"trim")
	board(p+UP*.034,Vector3(.674,.017,.469),INK,"enamel")
	for i in 37:
		board(p+Vector3(.008,.178+i*.022,-.414),Vector3(.059,.008,.021),GOLD,"bronze")
	var stem=p-SOUTH*.426
	pole(stem+UP*.513,1.103,.041,INK,"enamel")
	hoop(stem+UP*.99,.053,.012,COPPER)
	for s in [-1.,1.]:
		rod(stem+EAST*.027*s+UP*.763,p+UP*.763+EAST*.061*s,.021,GOLD,"bronze")
		rod(stem+UP*.269,stem+UP*.237+EAST*s*.1,.025,INK)
	pole(p+UP*.859,.301,.151,INK,"enamel")
	pole(p+UP*1.056,.12,.147,"23493e","enamel",UP,"cone")
	pole(p+UP*1.123,.093,.064,GOLD,"bronze")
	for i in 9:pole(p+UP*(.619+i*.016),.012,.097+i*.005,LEATHER,"iron")
	pole(p+UP*.598,.048,.089,GOLD,"bronze")
	pole(p+UP*.564,.034,.067,"151e27","blue_lens")
	diffuser=fixture(root,p+UP*.541,Vector3(.126,.018,.126),materials.cream,.0,.3,"round")
	spotlight=SpotLight3D.new()
	spotlight.position=p+UP*.513
	spotlight.rotation.x=-PI*.5
	spotlight.spot_range=.736
	spotlight.spot_angle=38.
	spotlight.spot_attenuation=.38
	spotlight.light_color=Color("ffe7ba")
	root.add_child(spotlight)
	for s in [-1.,1.]:
		rod(p+Vector3(-.27,.796,.0),p+Vector3(.27,.796,.0),.021,COPPER)
		pole(p+Vector3(.244*s,.796,.0),.066,.041,GOLD,"bronze",EAST)
	var gauge=Vector3(1.72,1.215,-2.289)
	pole(gauge,.139,.126,METAL,"enamel",SOUTH)
	pole(gauge+SOUTH*.078,.016,.113,CREAM,"cloth",SOUTH)
	hoop(gauge+SOUTH*.092,.112,.012,GOLD,SOUTH)
	for i in 12:
		var t=i*TAU/12.
		rod(gauge+SOUTH*.084+Vector3(cos(t),sin(t),0)*.074,gauge+SOUTH*.084+Vector3(cos(t),sin(t),0)*.098,.004,INK)
	indicator=pivot(gauge+SOUTH*.095,"ExposureTimer")
	fixture(indicator,UP*.04,Vector3(.008,.089,.007),"9b3221")

func gallery():
	var header=Vector3(.0,2.921,-2.997)
	board(header,Vector3(2.963,.32,.073),BLUE,"grain")
	text("松 影    /    手 工 银 盐 冲 印",header+SOUTH*.042,.143,"ffe1a0")
	for row in 2:
		var a=Vector3(-2.74,2.646-row*.538,-2.771+row*.321)
		var b=Vector3(2.763 if row==0 else .89,a.y,a.z)
		for q in [a,b]:
			rod(q,q-SOUTH*(3.111+q.z),.016,INK,"iron")
			sphere(q,.026,GOLD)
		var old=a
		for j in 18:
			var t=(j+1)/18.
			var pos=a.lerp(b,t)-UP*.39*t*(1.-t)
			rod(old,pos,.0065,"a9936e","cloth")
			old=pos
		var count=7 if row==0 else 5
		for j in count:
			var t=(j+.5)/count
			var p=a.lerp(b,t)-UP*.39*t*(1.-t)
			peg(p)
			if row==1 and j==4:
				front=p-UP*.181
				continue
			var size=.577+between(-.025,.04)
			var q=p-UP*(size*.29)
			var turn=between(-.116,.126)
			var shot=_photo("plate"+str((j+row*4+3)%8),q,size,Basis(SOUTH,turn),between(.83,1.31))
			drying.append([shot,j+row*4,turn])
	var c=Vector3(-2.43,1.783,-2.926)
	_moulding(c,1.009)
	_photo("plate1",c+SOUTH*.055,.962)
	for s in [-1.,1.]:
		var mount=Vector3(2.969,2.22,s*.582+.171)
		_moulding(mount,1.021,Basis(UP,-PI*.5))
		_photo("plate"+str(1 if s<0 else 6),mount-EAST*.065,.965,Basis(UP,-PI*.5))

func peg(p):
	for side in [-1.,1.]:
		board(p+Vector3(0,-.009,.018*side),Vector3(.027,.133,.017),MAPLE,"trim",Basis(EAST,side*.077))
	pole(p,.043,.013,INK,"bronze",EAST)

func sideboard():
	# The contact print on its sloping stand is changed by the field camera.
	var c=Vector3(-1.935,1.556,-1.077)
	var tilt=Basis(UP,.487)*Basis(EAST,-.136)
	_moulding(c,1.197,tilt)
	plate=_photo("",c+tilt*SOUTH*.065,1.142,tilt)
	var low=c-UP*.514
	board(low,Vector3(1.164,.146,.062),BLUE,"grain",Basis(UP,.487))
	label=text("样张",low+Basis(UP,.487)*SOUTH*.037,.084,"fce4aa",.487)
	for x in [-1.,1.]:
		strip(c+tilt*Vector3(x*.326,.441,-.066),Vector3(c.x+.421*x,.086,c.z-.171*x),.059,MAPLE,"trim")
	strip(c+tilt*Vector3(0,.341,-.05),Vector3(c.x-.208,.09,c.z-.477),.062,DARKWOOD)
	collider(Vector3(c.x,.894,c.z),Vector3(1.055,1.628,.368),Basis(UP,.487))
	model("+ArmChair_01",Vector3(-2.094,FLOOR,2.192),2.401,1.03)
	collider(Vector3(-2.096,.561,2.209),Vector3(.851,1.06,.789),Basis(UP,2.401))
	model("+potted_plant_01",Vector3(-2.721,FLOOR,1.62),.487,.875)
	model("+wooden_stool_01",Vector3(-1.363,FLOOR,2.71),.31,1.09)
	collider(Vector3(-1.363,.346,2.71),Vector3(.416,.47,.389))
	model("+binder_notebook",Vector3(-1.446,.588,2.711),-.3,.683)
	model("+drawer_cabinet",Vector3(-2.612,.092,-2.05),PI*.5,.896)
	collider(Vector3(-2.596,.939,-2.05),Vector3(.452,1.66,1.031))
	model("@wooden_lantern_01",Vector3(-2.582,1.786,-2.047),.26,.903)
	lantern(Vector3(-2.704,2.27,-2.708))

func desk():
	var c=Vector3(2.535,.938,-.147)
	board(c,Vector3(.959,.091,2.225),MAPLE,"grain")
	collider(Vector3(c.x,.522,c.z),Vector3(.929,.835,2.161))
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			board(c+Vector3(x*.383,-.433,z*.979),Vector3(.092,.829,.092),DARKWOOD,"grain")
		board(c+Vector3(x*.378,-.121,.0),Vector3(.093,.194,2.064),DARKWOOD,"grain")
	model("+wooden_stool_01",Vector3(1.911,.091,.814),.1,1.273)
	collider(Vector3(1.91,.348,.81),Vector3(.421,.567,.423))
	model("+vintage_electric_kettle",c+Vector3(.0,.054,-.841),-.37,1.07)
	var mug=c+Vector3(-.142,.05,-.521)
	pole(mug+UP*.069,.134,.075,CREAM,"enamel")
	hoop(mug+UP*.134,.072,.006,BLUE)
	pole(mug+UP*.136,.004,.068,"5c2f15","enamel")
	hoop(mug+UP*.069+SOUTH*.078,.043,.009,CREAM,EAST)
	var book=c+Vector3(-.054,.087,.048)
	var open_book=Basis(UP,-PI*.5)
	board(book,Vector3(.811,.047,.399),LEATHER,"trim",open_book)
	for s in [-1.,1.]:
		board(book+SOUTH*.195*s+UP*.033,Vector3(.38,.031,.37),CREAM,"cloth")
	sample=_photo("",book+UP*.058+SOUTH*.192,.325,open_book*Basis(EAST,-PI*.5))
	_photo("plate5",book+UP*.058-SOUTH*.192,.325,open_book*Basis(EAST,-PI*.5))
	album=_photo("plate1",book+UP*.066+SOUTH*.192,.324,open_book*Basis(EAST,-PI*.5),.39)
	album.visible=false
	for i in 6:
		rod(c+Vector3(-.041,.067,.611+i*.023),c+Vector3(-.31,.067,.631+i*.019),.007,["814632","914a3a","cab056"][i%3],"trim")
	model("+potted_plant_01",Vector3(2.536,.989,.743),1.399,.639)
	model("+wooden_bookshelf_worn",Vector3(2.654,FLOOR,2.222),-PI*.5,.924)
	collider(Vector3(2.663,1.043,2.221),Vector3(.494,1.891,1.261))
	for level in 4:
		for i in 9:
			var h=between(.182,.27)
			var q=Vector3(2.47,.251+.438*level+h*.5,1.764+.102*i)
			board(q,Vector3(.224,h,.094),["743d2b","853626","dfbb85","183c40","334950"][i%5],"trim")
			for sign in [-1.,1.]:
				board(q+Vector3(-.116,h*.39*sign,0),Vector3(.007,.012,.092),MAPLE,"bronze")

func _details():
	limit=62.
	for i in 19:
		var p=Vector3(2.657,.689+int(i/5)*.393,-1.832+(i%5)*.166)
		if i%5==0:
			board(p+Vector3(0,-.033,.327),Vector3(.664,.061,.899),"986c41","trim")
		_flask(p,between(.192,.289),i)
	collider(Vector3(2.713,.996,-1.449),Vector3(.566,1.792,.764))
	for i in 3:
		var head=Vector3(2.342,1.127+i*.075,-2.497)
		board(head,Vector3(.472,.073,.334),["795535","813b3b","5d6565"][i],"trim")
	for z in [-1.893,-1.052]:
		for x in [2.31,2.977]:
			board(Vector3(x,1.014,z),Vector3(.053,1.968,.058),DARKWOOD,"trim")
			for j in 4:
				pole(Vector3(x-.026,.656+j*.393,z),.011,.017,GOLD,"bronze",EAST)
	for j in 3:
		var p=Vector3(2.288,.654+j*.398,-1.47)
		board(p,Vector3(.018,.092,.272),CREAM,"cloth")
		text(["苏打","显影粉","定影盐"][j],p-EAST*.018,.047,"39261c",-PI*.5,true)
	# Two offset arms and joined pads of the wooden print tongs.
	var center=Vector3(-.584,1.229,-2.06)
	for s in [-1.,1.]:
		var a=center+Vector3(-.187,.0,s*.003)
		var b=center+Vector3(.148,.0,s*.018)
		strip(a,b,.012,MAPLE,"trim",.019)
		strip(b,b+Vector3(.046,-.016,-s*.008),.016,INK,"enamel")
	pole(center-EAST*.154,.018,.019,COPPER,"bronze")
	for x in [-1.8,-1.621]:
		for i in 10:
			board(Vector3(x,1.126+i*.016,-2.347),Vector3(.031 if i%3 else .046,.004,.009),DARKWOOD,"cloth")
		pole(Vector3(x,1.208,-2.399),.23,.055,"b5c9c0","enamel")
		hoop(Vector3(x,1.324,-2.399),.057,.006,CREAM)
	for j in 8:
		var phi=j*PI/4.
		var point=Vector3(0,3.93,3.414)+Vector3(.774*cos(phi),.222*sin(phi),.0)
		pole(point,.069,.022,MAPLE,"bronze",SOUTH)


func set_plate(texture,title):
	plate.material_override.set_shader_parameter("negative",texture)
	paper.material_override.set_shader_parameter("negative",texture)
	plate.material_override.set_shader_parameter("lit",.386)
	label.text="底片    ·    "+title

func set_keepsake(texture):
	sample.material_override.set_shader_parameter("negative",texture if texture else shop.get_texture("plate2"))

func rotate_dial():
	_next+=TAU*.25
	_press=1.

func flip_book():
	_flip=1.
	album.visible=true

func reset(entry,shade):
	_slide=1. if entry else .0
	_cover=1. if shade else .0
	_flip=.0
	_press=.0
	if door:door.position=Vector3(1.739*_slide,0,3.711)
	if album:album.visible=false

func process(stage,fraction,dt,entry,shade):
	clock+=dt
	_slide=move_toward(_slide,1. if entry else .0,dt*1.66)
	door.position=Vector3(1.739*smoothstep(.0,1.,_slide),0,3.711)
	var dark=shade or stage in [1,2,3,4] or stage==5 and fraction<.56
	_cover=move_toward(_cover,1. if dark else .0,dt*2.29)
	var dim=smoothstep(.0,1.,_cover)
	var red=dim*(.96+.036*cos(clock*2.91))
	var lamp_level=1.-dim
	for blind in blinds:
		blind.scale.y=.018+1.979*dim
		blind.position.y=2.751-blind.scale.y*.5
	main.light_energy=3.964*lamp_level
	soft.light_energy=1.862*lamp_level
	ruby.light_energy=4.37*red
	desk_light.light_energy=1.236*lamp_level
	if dim>.57 and _last!=1:
		_last=1
		ruby_glass.material_override=k.uniform("ff4831",.04,.252,3.13)
		for pane in scale_pins:pane.material_override=k.uniform("63432d")
	if dim<=.57 and _last!=0:
		_last=0
		ruby_glass.material_override=k.uniform("893125",.1,.354)
		for pane in scale_pins:pane.material_override=materials.cream
	_press=move_toward(_press,.0,dt*2.1)
	_dial=lerpf(_dial,_next,1.-exp(-dt*7.16))
	lens.rotation.z=-_dial
	plate.rotation.z=.024*sin(_press*TAU)
	if _flip>.0:
		_flip=move_toward(_flip,.0,dt*1.33)
		var angle=PI*smoothstep(.0,1.,1.-_flip)
		var bend=Basis(EAST,-angle)
		album.position=Vector3(2.481,1.091,-.099)+bend*SOUTH*.192
		album.basis=bend*Basis(UP,-PI*.5)*Basis(EAST,-PI*.5)
		album.visible=_flip>.0
	# A small, damp oscillation on the prints, each attached at the clothes pin.
	for row in drying:
		row[0].rotation.x=.026*sin(clock*1.47+row[1])
		row[0].rotation.z=row[2]+.014*cos(clock*1.246+row[1])
	var expose=smoothstep(.23,.36,fraction)*(1.-smoothstep(.646,.707,fraction)) if stage==1 else .0
	spotlight.visible=expose>.01
	spotlight.light_energy=3.26*expose
	diffuser.visible=spotlight.visible
	indicator.rotation.z=-TAU*fraction if stage==1 else .0
	paper.visible=stage!=0
	var rocking=sin(fraction*PI*6.)*sin(fraction*PI) if stage==3 else .0
	tray.rotation.z=.045*rocking
	for i in 3:
		var move=absf(rocking) if i==0 else (.87 if stage==5 else .0)
		basins[i].set_shader_parameter("pulse",move)
		basins[i].set_shader_parameter("seconds",clock)
	if stage==0:return
	# Emulsion faces the condenser lens, sinks into the chemical baths and
	# pitches upright as the finished print is lifted to the line.
	var pos=Vector3(.342,1.139,-2.399)
	var lift=.0
	var silver=.0
	var gloss=.83
	if stage==1:
		var progress=smoothstep(.71,1.,fraction)
		pos=Vector3(1.168,1.169,-2.399).lerp(pos,progress)
		pos.y+=sin(progress*PI)*.187
		gloss=progress
	elif stage==3:
		pos.y+=absf(rocking)*.011
		silver=fraction
	elif stage>=4:silver=1.
	if stage==5:
		var fix=smoothstep(.0,.238,fraction)
		var rinse=smoothstep(.337,.594,fraction)
		lift=smoothstep(.682,1.,fraction)
		pos.x-=.826*(fix+rinse)
		pos.y+=.17*(sin(PI*fix)+sin(PI*rinse))
		pos=pos.lerp(front,lift)
		pos.z+=sin(PI*lift)*.277
		gloss=1.-lift*.65
	if stage==6:
		pos=front
		lift=1.
		gloss=.21
	paper.position=pos
	paper.basis=Basis(SOUTH,rocking*.042)*Basis(EAST,lerpf(-PI*.5,.019+sin(clock*1.1)*.03,lift))
	var emulsion=paper.material_override
	emulsion.set_shader_parameter("bath",silver)
	emulsion.set_shader_parameter("gloss",gloss)
	emulsion.set_shader_parameter("curl",.096+lift*.922)
	emulsion.set_shader_parameter("lit",.199+.192*lift)
