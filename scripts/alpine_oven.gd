extends "res://scripts/alpine_work.gd"

# Kitchen coordinates are relative to the door axis, facing the square.
# One handmade loaf mesh is instanced on the racks, desk and moving peel.
const BENCH=Vector3(2.794,.0,.016)
const BAKER=Vector3(2.901,.103,-.846)
const OVEN=Vector3(-2.445,.0,-2.194)
const TART=Vector3(1.759,1.021,.119)
var bread
var room
var frame3
var mould
var bread_mat
var bread_brown
var shelf=MultiMeshInstance3D.new()
var floor_mat=[]
var paddle
var peel_group
var cloche
var dough
var steam
var fire
var lamp
var hearth
var knead
var pin
var roller
var kneading=.0
var baker_aim=Vector3.ZERO
var rack

func _init(b,town):
	bread=b
	room=town
	frame3=town.bakery
	super(b.a,town.origin+frame3.origin,"OrchardBread",515619)
	k.frame=Transform3D(frame3.basis,Vector3.ZERO)
	var main=Node3D.new()
	main.transform=k.frame
	root.add_child(main)
	rack=main
	_mould()
	_walls()
	_counter()
	_pantry()
	_oven()
	_cover()
	_keepsakes()
	_display()
	flush(104.)
	living(.0,origin)

func _mould():
	bread_brown=ShaderMaterial.new()
	bread_brown.shader=preload("res://scripts/alpine_crust.gdshader")
	bread_mat=bread_brown.duplicate()
	mould=preload("res://scripts/alpine_loaf.gd").loaf()

func _loaf(parent,p,size=1.,mat=null):
	var m=MeshInstance3D.new()
	m.mesh=mould
	m.material_override=mat if mat else bread_brown
	m.position=p
	m.scale=Vector3.ONE*size
	m.visibility_range_end=20.
	parent.add_child(m)
	return m

func _batch(p,yaw=.0,s=1.,roll=.0):
	floor_mat.append(Transform3D(Basis.from_euler(Vector3(.0,yaw,roll)).scaled_local(Vector3.ONE*s),p))

func _display():
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mould
	mm.instance_count=floor_mat.size()
	for i in floor_mat.size():mm.set_instance_transform(i,floor_mat[i])
	shelf.multimesh=mm
	shelf.material_override=bread_brown
	shelf.visibility_range_end=22.
	rack.add_child(shelf)

func _walls():
	for x in [-4.41,-2.441,.0,2.443,4.41]:
		timber(Vector3(x,3.149,.0),Vector3(.177,.199,8.021),"965a31","oak")
	for z in [-3.62,-.361,2.641]:
		timber(Vector3(.0,3.265,z),Vector3(9.819,.205,.23),"865e41","plank")
	for s in [-1.,1.]:
		var x=s*4.879
		if s<.0:timber(Vector3(x,1.336,.0),Vector3(.136,2.586,7.876),"c7a073","plank")
		else:
			timber(Vector3(x,.599,.0),Vector3(.136,1.134,7.876),"c7a073","plank")
		for y in [.242,1.125,2.531]:
			timber(Vector3(x-s*.064,y,.0),Vector3(.076,.133,7.842),"8c5536","oak")
		for i in 8:
			var post_h=1.27 if s<.0 else .518
			timber(Vector3(x-s*.059,.103+post_h,(i-3.5)*1.069),Vector3(.048,post_h*2.,.094),"a26b43","plank")
	for x in [-.956,1.133]:
		timber(Vector3(x,.11,1.446),Vector3(.083,.012,4.574),"be824d","oak")
	timber(Vector3(.067,.108,1.446),Vector3(1.996,.011,4.574),"354441","stucco")
	for s in [-1,1]:
		timber(Vector3(.071+s*.817,.116,1.446),Vector3(.034,.007,4.519),"eca25d","stucco")
		for i in 22:
			timber(Vector3(.074+s*.732,.116,1.431+(i-10.5)*.203),Vector3(.079,.005,.081),"e4bc77","stucco",Vector3(.0,.781,.0))
	var hood=Vector3(2.691,2.218,.0)
	k.b(hood+Vector3.UP*.5,Vector3(.02,1.024,.02),"534535","steel","pipe")
	k.b(hood+Vector3.UP*.08,Vector3(.452,.322,.449),"915b38","bell","cone")
	k.b(hood-Vector3.UP*.083,Vector3(.448,.032,.444),"5d4738","steel","round")
	k.b(hood-Vector3.UP*.101,Vector3(.298,.087,.298),"ffda79","glow","ball")
	light(hood-Vector3.UP*.201,1.334,3.063,"ffcc83",true)
	light(Vector3(3.213,2.53,-2.4),1.617,4.639,"ffdca9",true)
	timber(Vector3(.714,2.581,-3.811),Vector3(3.325,.513,.102),"433023","oak")
	placard("今日出炉    ·    乡村麦包",Vector3(.716,2.591,-3.727),.198,"ffe1a7",.0,true)

func _desk(p,width,depth,h):
	timber(p+Vector3.UP*(h-.057),Vector3(width,.114,depth),"c99763","oak")
	timber(p+Vector3.UP*(h-.166),Vector3(width-.159,.121,depth-.107),"8e5535","plank")
	timber(p+Vector3.UP*.346,Vector3(width-.188,.088,depth-.163),"ad7a4a","oak")
	for side in [-1.,1.]:
		for back in [-1.,1.]:
			timber(p+Vector3((width*.5-.103)*side,h*.5,(depth*.5-.126)*back),Vector3(.122,h,.135),"8f5939","plank")
	k.solid(p+Vector3.UP*(h*.5),Vector3(width,h,depth))

func _counter():
	_desk(BENCH,3.423,.958,.947)
	timber(BENCH+Vector3(.0,.611,.401),Vector3(3.147,.463,.084),"78422c","plank")
	timber(Vector3(1.731,.962,.06),Vector3(.996,.044,.685),"dfb281","plank")
	placard("温水  ·  和面",Vector3(1.816,.673,.515),.083,"ffdea2",.0,true)
	placard("鲜奶  ·  加料",Vector3(3.955,.673,.515),.083,"ffdea2",.0,true)
	point("bake",0,TART+Vector3(.0,.046,.087),1.94,.341)
	point("bake",2,Vector3(4.033,1.127,.157),1.724,.394)
	prop("+wooden_bowl_01",Vector3(1.365,.992,-.124),.043,1.174,43.)
	k.b(Vector3(1.364,1.051,-.124),Vector3(.242,.076,.245),"efe0bc","base","ball")
	prop("+wooden_spoon",Vector3(1.891,.986,-.199),-1.413,.934,32.)
	prop("+wooden_cutting_board",Vector3(2.914,.949,-.248),.034,1.171,41.)
	prop("+wooden_bucket_02",Vector3(4.167,.949,-.058),.351,.839,47.)
	k.b(Vector3(4.168,1.182,-.059),Vector3(.31,.018,.31),"fcf4d6","base","round")
	prop("+wooden_bowl_01",Vector3(3.762,.949,.226),.184,1.167,32.)
	prop("+wicker_basket_01",Vector3(1.716,.397,-.107),1.61,.783,27.)
	prop("+wicker_basket_01",Vector3(3.917,.387,-.113),1.497,.763,27.)
	for i in 29:
		var angle=TAU*rng.randf()
		var p=Vector3(1.754+.332*sin(angle),.987,.083+.251*cos(angle))
		k.b(p,Vector3(rng.randf_range(.018,.053),.004,rng.randf_range(.021,.047)),"e2cdab","base","ball")
	dough=k.part(rack,TART,Vector3(.436,.148,.343),k.uniform("e6c28c"),"ball")
	cloche=k.part(rack,TART,Vector3(.556,.199,.407),k.uniform("efe1cc"),"ball")
	pin=_rolling(Vector3(1.762,1.039,.211),1.)
	knead=k.part(rack,Vector3(2.913,1.061,-.223),Vector3(.396,.121,.242),k.uniform("eecb88"),"ball")
	roller=_rolling(Vector3(2.913,1.116,-.223),.976)
	_batch(Vector3(3.521,.957,-.059),1.06,.903)

func _rolling(p,s):
	var n=Node3D.new()
	n.position=p
	n.scale=Vector3.ONE*s
	rack.add_child(n)
	for row in [[.026,.715,"9b5424"],[.086,.463,"edc391"]]:
		k.part(n,Vector3.ZERO,Vector3(row[0],row[1],row[0]),k.uniform(row[2]),"round",Vector3(.0,.0,PI*.5))
	for sign_x in [-1.,1.]:
		k.part(n,Vector3(.294*sign_x,.0,.0),Vector3(.043,.125,.047),k.uniform("ae774a"),"round",Vector3(.0,.0,PI*.5))
	return n

func _pantry():
	var axis=Vector3(4.471,.0,-1.882)
	for y in [.304,.851,1.34,1.802]:
		timber(axis+Vector3.UP*y,Vector3(.647,.091,2.379),"ab7545","plank")
		for j in 4:
			var p=axis+Vector3(.0,y+.048,(j-1.5)*.529)
			_batch(p+Vector3(-.117,.0,.0),PI*.5+rng.randf_range(-.128,.121),rng.randf_range(.871,1.016))
			_batch(p+Vector3(.115,.0,.0),PI*.5+rng.randf_range(-.121,.321),rng.randf_range(.881,1.021))
			if j%2==0:_batch(p+Vector3(.0,.106,.0),1.325,.925)
	for side in [-1.,1.]:
		timber(axis+Vector3(.0,1.05,side*1.215),Vector3(.642,2.03,.088),"8c5637","oak")
	k.solid(axis+Vector3.UP*1.053,Vector3(.669,2.055,2.438))
	_desk(Vector3(1.634,.0,-3.388),4.152,.837,.977)
	prop("+wooden_bowl_01",Vector3(.119,.98,-3.36),.576,1.163,37.)
	prop("+wicker_basket_01",Vector3(.897,.98,-3.454),.194,.941,41.)
	for i in 3:
		var height=.173+.048*i
		var p=Vector3(2.521+.327*i,.978,-3.246-.073*i)
		k.b(p+Vector3.UP*height*.5,Vector3(.24,height,.239),"86381f" if i!=1 else "a76937","enamel","round")
		k.b(p+Vector3.UP*height,Vector3(.242,.034,.241),"a98652","bell","round")
		k.b(p+Vector3.UP*height*.5,Vector3(.242,.088,.244),"debb7e","stucco","round")
	for i in 3:_batch(Vector3(1.87,.983+i*.112,-3.403),.237*i,1.054)
	var nook=Vector3(-3.491,.0,3.283)
	_desk(nook,2.544,.982,.887)
	prop("+carved_wooden_plate",nook+Vector3(.4,.888,-.062),.532,1.862,42.)
	_batch(nook+Vector3(.387,.908,-.088),-1.031,1.041)
	for s in [-1.,1.]:
		prop("+wooden_stool_01",nook+Vector3(.641*s,.102,-.762),.537*s,1.186,44.)
		prop("+wooden_bowl_01",nook+Vector3(.698*s,.889,.219),.613*s,1.097,26.)
		k.solid(nook+Vector3(.636*s,.346,-.778),Vector3(.397,.632,.398))
	prop("@wooden_lantern_01",nook+Vector3(-1.037,.891,.0),.142,.872,47.)
	light(nook+Vector3(-1.048,1.352,.017),.944,2.822,"ffc680",true)
	var note=nook+Vector3(-.193,.895,-.101)
	timber(note,Vector3(.378,.009,.297),"e2cfac","stucco",Vector3(.0,.284,.0))
	for i in 7:
		var p=note+Vector3(.0,.006,(i-3)*.034).rotated(Vector3.UP,.284)
		timber(p,Vector3(rng.randf_range(.187,.292),.002,.006),"635349","base",Vector3(.0,.284,.0))
	k.b(note+Vector3(.132,.012,.049),Vector3(.051,.009,.051),"93301a","base","round")
	point("bake",3,nook+Vector3(.0,1.02,-.178),1.91,-.06)
	prop("@wooden_barrels_01",Vector3(4.02,.103,2.891),.461,.872,44.)
	k.solid(Vector3(4.021,.582,2.923),Vector3(1.62,.933,1.33))
	prop("+wooden_bucket_02",Vector3(3.007,.107,3.391),1.029,.863,33.)


func _oven():
	var c=OVEN
	k.solid(c+Vector3(.0,1.21,-.491),Vector3(2.957,2.531,1.99))
	timber(c+Vector3(.0,.46,-.592),Vector3(3.178,.783,2.031),"955736","brick")
	timber(c+Vector3(.0,.899,-.377),Vector3(3.239,.162,2.528),"a08872","grit")
	timber(c+Vector3(.0,.972,-.335),Vector3(2.97,.083,2.38),"5e4938","slate")
	timber(c+Vector3(.0,1.923,-1.417),Vector3(2.994,1.854,.254),"31231a","brick")
	for s in [-1.,1.]:
		timber(c+Vector3(1.229*s,1.565,-.451),Vector3(.596,1.153,1.749),"945635","brick")
		timber(c+Vector3(.949*s,1.297,-.405),Vector3(.061,.639,1.671),"34261c","brick")
		timber(c+Vector3(1.214*s,1.262,.47),Vector3(.673,.514,.146),"b6825e","lime")
		pipe(c+Vector3(1.384*s,.946,.76),c+Vector3(1.379*s,1.374,.751),.035,"614531")
		pipe(c+Vector3(1.384*s,1.349,.789),c+Vector3(1.378*s,1.371,.469),.033,"614531")
	for i in 19:
		var t=(i-9)*PI/19.
		var axis=Vector3(sin(t),cos(t),.0)
		var p=c+Vector3(.0,1.381,.0)+axis*1.081
		var rot=Vector3(.0,.0,-t)
		timber(p+Vector3(.0,.0,-.457),Vector3(.211,.338,1.866),"79432c","brick",rot)
		timber(p+Vector3(.0,.0,.533),Vector3(.18,.349,.107),["bb7955","a66b4b","bc8159","90553c"][i%4],"lime",rot)
		timber(p-axis*.178+Vector3(.0,.0,-.511),Vector3(.167,.033,1.851),"38271e","brick",rot)
	timber(c+Vector3(.0,2.465,-.551),Vector3(3.167,.288,2.174),"784529","brick")
	timber(c+Vector3(.0,2.651,-.537),Vector3(3.341,.132,2.285),"82583b","plank")
	timber(c+Vector3(.0,2.96,-.527),Vector3(1.167,.672,1.302),"835439","brick")
	placard("果木石炉",c+Vector3(.0,2.621,.661),.113,"ffe0af",.0,true)
	timber(c+Vector3(.0,.526,.432),Vector3(2.783,.56,.118),"31231d","plank")
	for row in 3:
		for i in 14-row:
			var angle=rng.randf_range(-.04,.04)
			var p=c+Vector3((i-6.5+.5*row)*.183,.301+row*.151,.56+rng.randf()*.107)
			k.b(p,Vector3(.177,.379,.163),"73482f","plank","pipe",Vector3(PI*.5,angle,.0))
			k.b(p+Vector3(.0,.0,.193),Vector3(.154,.016,.143),"cb975b","oak","pipe",Vector3(PI*.5,angle,.0))
	var cleft=c+Vector3(-1.783,.108,.177)
	prop("+wooden_bucket_02",cleft,.782,1.211,29.)
	for i in 6:
		pipe(cleft+Vector3.UP*.283,cleft+Vector3(rng.randf_range(-.246,.246),rng.randf_range(.613,1.071),rng.randf_range(-.181,.201)),.076,"9e7651","oak")
	for s in [-1.,1.]:
		for i in 5:
			var p=c+Vector3(s*(.629+.073*float(i%2)),1.103+.094*(i%3),-.739+.273*i)
			pipe(p-Vector3.FORWARD*.228,p+Vector3.FORWARD*.228,.136,"4b3021","plank")
	for i in 37:
		var p=c+Vector3(rng.randf_range(-.825,.825),1.087+rng.randf()*.049,-.507-rng.randf()*.528)
		k.b(p,Vector3(.173,.108,.138),"35231d","lime","pipe",Vector3(.0,i*.347,.0))
	hearth=MultiMeshInstance3D.new()
	hearth.multimesh=MultiMesh.new()
	hearth.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	hearth.multimesh.mesh=k.meshes.pipe
	hearth.multimesh.instance_count=84
	hearth.material_override=k.uniform("ff5809",.0,.731,2.842)
	hearth.visibility_range_end=23.
	rack.add_child(hearth)
	for i in 84:
		var p=c+Vector3(rng.randf_range(-.825,.825),1.124+rng.randf()*.09,-.514-rng.randf()*.413)
		if i%2:p=c+Vector3((.642+rng.randf()*.138)*(-1. if i%3==0 else 1.),1.131+rng.randf()*.182,-.615+rng.randf()*.994)
		hearth.multimesh.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(.417*i,.0,.573*i)).scaled_local(Vector3(.081,.031,.058)),p))
	var noise=ImageTexture3D.new()
	var layers:Array[Image]=[]
	var data=PackedByteArray()
	data.resize(48*48*4)
	for i in 48:
		for j in 48*48:data.encode_u32(j*4,rng.randi())
		layers.append(Image.create_from_data(48,48,false,Image.FORMAT_RGBA8,data))
	noise.create(Image.FORMAT_RGBA8,48,48,48,false,layers)
	var extent=Vector3(.807,1.131,1.753)
	var fx=ShaderMaterial.new()
	fx.shader=preload("res://scripts/logfire_flame.gdshader")
	fx.set_shader_parameter("grain",noise)
	fx.set_shader_parameter("extent",extent)
	fx.set_shader_parameter("outside",false)
	fx.set_shader_parameter("economy",owner.g.get("fast")==true)
	fire=MeshInstance3D.new()
	fire.mesh=BoxMesh.new()
	fire.mesh.size=extent
	fire.position=c+Vector3(.0,1.64,-.72)
	fire.rotation.y=PI*.5
	fire.material_override=fx
	fire.cast_shadow=0
	fire.visibility_range_end=31.
	rack.add_child(fire)
	lamp=k.lamp(c+Vector3(.0,1.591,.312),"ff8129",2.554,4.327)
	lamp.light_specular=.641
	lamp.distance_fade_begin=21.
	lamp.distance_fade_length=5.
	paddle=Node3D.new()
	rack.add_child(paddle)
	paddle.position=c+Vector3(.0,1.083,.62)
	k.part(paddle,Vector3.ZERO,Vector3(1.098,.055,.514),k.uniform("a2673c"))
	k.part(paddle,Vector3(.0,.0,.413),Vector3(.065,.493,.064),k.uniform("764228"),"round",Vector3(PI*.5,.0,.0))
	k.part(paddle,Vector3(.0,.0,.631),Vector3(.074,.073,.075),k.uniform("794530"),"ball")
	peel_group=[]
	for i in 3:peel_group.append(_loaf(paddle,Vector3((i-1.)*.327,.04,.0),.943,bread_mat))
	for n in peel_group:n.rotation.y=PI*.5
	steam=room._vapour(paddle,Vector3(.0,.178,.0),12,1.442,.226,.337)
	point("bake",1,c+Vector3(.0,1.272,.882),2.32,.232)

func _cover():
	# Wing sign, flour sacks and a narrow fabric shade facing the street.
	var h=Vector3(2.627,2.773,4.272)
	timber(h+Vector3(.0,.0,.743),Vector3(.094,.118,1.633),"55321e","plank")
	rod(h-Vector3.UP*.422,h+Vector3.BACK*.662,.071,"965433","plank")
	for z in [.657,1.434]:
		pipe(h+Vector3(.0,.0,z),h+Vector3(.0,-.42,z),.023,"4c3930")
	timber(h+Vector3(.0,-.581,1.031),Vector3(.132,.72,1.191),"5d3f28","plank")
	for side in [-1.,1.]:
		var p=h+Vector3(.072*side,-.581,1.031)
		timber(p,Vector3(.013,.594,1.072),"812619","enamel")
		placard("面包坊",p+Vector3(.023*side,.0,.0),.206,"ffe5b8",PI*.5*side,true)
	for i in 12:
		var x=-4.785+.263*(i+.5)
		var c="a03e2c" if i%2==0 else "ecd7ab"
		timber(Vector3(x,2.572,4.719),Vector3(.264,.053,1.266),c,"stucco",Vector3(.246,.0,.0))
		timber(Vector3(x,2.331,5.313),Vector3(.264,.179,.044),c,"stucco")
		k.b(Vector3(x,2.249,5.306),Vector3(.262,.053,.217),c,"stucco","round",Vector3(PI*.5,.0,.0))
	for x in [-4.716,-1.681]:
		pipe(Vector3(x,2.416,5.272),Vector3(x,1.988,4.186),.052,"593b2e")
	_desk(Vector3(-3.196,.0,4.684),2.69,.674,.897)
	for i in 5:
		var x=-4.106+i*.481
		for z in [4.539,4.841]:_batch(Vector3(x,.903,z),.073*i,1.061)
		_batch(Vector3(x,.997,4.683),.173*i,.911)
	prop("+wicker_basket_01",Vector3(-4.106,.401,4.736),.0,.713,32.)
	prop("+wicker_basket_01",Vector3(-3.173,.401,4.69),.0,.713,32.)
	k.solid(Vector3(-3.203,.467,4.706),Vector3(2.749,.911,.73))

func living(dt,p):
	if p.distance_squared_to(origin)>35.*35.:return
	var st=bread.stage
	var t=owner.clock
	var warmth=smoothstep(.0,5.,bread.heat)
	fire.visible=warmth>.03
	hearth.visible=warmth>.03
	lamp.light_energy=warmth*(2.613+.196*sin(t*25.181)+.083*sin(t*17.93))
	steam.emitting=st==bread.READY and bread.sliding>.033
	var move=smoothstep(.0,1.,bread.sliding/1.04)
	paddle.position.z=OVEN.z+lerpf(.044,.648,move if st==bread.BAKING else 1.-move)
	paddle.visible=st>=bread.BAKING
	for i in 3:peel_group[i].visible=i<bread.batch()
	if st>=bread.BAKING:
		bread_mat.set_shader_parameter("bake",smoothstep(.0,.986,1.-bread.timer/bread.BAKETIME))
	dough.visible=st in [bread.MIX,bread.RISE,bread.LOAD]
	var press=sin(PI*bread.stroke/.834)
	var proof=1. if st==bread.LOAD else ((1.-bread.timer/bread.PROOF) if st==bread.RISE else .0)
	dough.scale=Vector3(.376+.091*press+.096*proof,.137-.046*press+.104*proof,.263+.041*press+.118*proof)
	dough.position.y=.982+dough.scale.y*.439
	cloche.visible=st==bread.RISE and bread.stroke<=.0
	cloche.position.y=.982+dough.scale.y*.469
	cloche.scale=Vector3(.494,dough.scale.y*1.139,.391+.061*proof)
	pin.position=Vector3(1.751,1.038+.091*press,.322-.239*press)
	pin.rotation.x=press*5.22
	var cycle=sin(t*4.137)+.09*cos(t*7.318)
	var crush=kneading*(.52+.47*cycle)
	knead.scale=Vector3(.313+.072*crush,.129-.059*crush,.193+.072*crush)
	knead.position.y=.991+knead.scale.y*.41
	roller.position=Vector3(2.901,1.025+(.106-.045*crush)*kneading,-.06-.213*kneading+.108*crush)
	roller.rotation.x=crush*3.264
	baker_aim=roller.position+Vector3(.0,.044,-.064)

func _keepsakes():
	# The flour slate is readable from the doorway, even after the last
	# loaves leave the peel. Everything else sits beyond the clear walkway.
	var p=Vector3(-4.743,1.916,.047)
	timber(p,Vector3(.072,1.291,1.947),"674028","oak")
	timber(p+Vector3(.044,.0,.0),Vector3(.035,1.134,1.758),"394038","base")
	for j in 4:
		var words=["约 瑟 的 配 方","麦 粉   +   温 水","鲜 奶 多 做 一 个","东 边 麦 圃 可 磨 粉"][j]
		var shade=["f1ce89","f7ebc9","f6eacc","f9c681"][j]
		placard(words,p+Vector3(.075,.379-.249*j,.0),.131 if j==0 else .105,shade,PI*.5,true)
	for i in 3:
		var a=p+Vector3(.082,.25-.235*i,.0)
		timber(a,Vector3(.006,.008,1.411),"b19569","base")
	for side in [-1.,1.]:
		var x=Vector3(-4.682,2.251,side*1.451)
		pipe(x,x+Vector3(.0,.384,.0),.017,"473526")
		pipe(x+Vector3.UP*.361,x+Vector3(.107,.361,.0),.031,"403123")
		for j in 13:
			var turn=TAU*j/13.
			var bend=Vector3(.043+.027*sin(turn),-.314+.062*cos(turn*2.1),.093*cos(turn))
			var stem=x+Vector3.UP*.153
			var tip=x+bend
			var base=stem.lerp(tip,.562)
			pipe(stem,tip,.008,"937546","base")
			k.b(base.lerp(tip,.641),Vector3(.015,.117,.023),"c99342" if j%2==0 else "ac7e3e","stucco","pipe",Quaternion(Vector3.UP,bend.normalized()).get_euler())
			for i in 3:
				var ray=base.lerp(tip,i*.232)
				rod(ray,ray+bend*.186+Vector3(.01*side,.0,.013*cos(turn)),.011,"917753","stucco",.026)
		pipe(x+Vector3(.0,.111,.0),x+Vector3(.0,.087,.0),.069,"943128","stucco")
	for i in 3:
		var q=Vector3(-4.369+i*.276,.369,3.297+sin(i*4.47)*.149)
		prop("+food_apple_01",q+Vector3.UP*.027,.461*i,1.37,31.)
	var line=Vector3(-3.179,.907,2.935)
	timber(line,Vector3(1.375,.016,.129),"873531","stucco")
	for i in 16:
		timber(line+Vector3(-.642+i*.084,.013,.0),Vector3(.038,.003,.129),"dac499","stucco")
	# Seasoned handles and a brass pot beside the kiln.
	for s in [-1.,1.]:
		var base=OVEN+Vector3(s*1.431,1.637,.547)
		pipe(base,base+Vector3(.0,.0,.158),.024,"493424")
		pipe(base+Vector3(.0,.0,.158),base+Vector3(.0,-.319,.158),.028,"dec095","oak")
		k.b(base+Vector3(.0,-.369,.158),Vector3(.097,.134,.018),"705336","bell","ball")
	# A paper invitation on the counter points travellers to the town gate.
	var tray=Vector3(3.361,.953,.312)
	timber(tray,Vector3(.313,.012,.273),"d6bc90","stucco",Vector3(.0,-.138,.0))
	for i in 5:
		var offset=Vector3(.0,.008,(i-2)*.033).rotated(Vector3.UP,-.138)
		timber(tray+offset,Vector3(.176+.023*sin(i*1.355),.003,.005),"5d4937","base",Vector3(.0,-.138,.0))
