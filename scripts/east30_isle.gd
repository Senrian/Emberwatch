extends RefCounted
# The island has a public landing, a fishing hamlet, the higher wine village,
# a mill by the river and an east-facing pier. Each uses a different plan.
const S=preload("res://scripts/east29_sites.gd")
const E=PI*.5
const W=-PI*.5
const N=PI
const SAND=Color.GREEN
const PROMENADE=Color.RED
const MEADOW=Color.BLUE
const NAMES=["PORTO BRANCO","FALÉSIA","QUINTA DA SERRA","MOINHO","BAÍA DO SOL"]
const STORES=[
	[16.,-34.,W,"蓝窗铺子","CASA DO CAIS","345e76"],
	[-21.,-14.,E,"船匠的早市","MERCADO DO MAR","38776e"],
	[-19.,20.,N,"藤院小铺","LOJA DA VINHA","904648"],
	[12.,-19.,.0,"磨坊面包房","PÃO DO RIO","a56939"],
	[30.,-16.,.0,"朝阳杂货","SOL NASCENTE","466477"]]
var v
var e
var w
var k
var base
var id
var squares=PackedVector2Array()
var layers:Array[Image]=[]
var surfaces
var lookup
var textile
var yards=[]

func _init(host):
	v=host
	e=v.e
	k=v.k
	w=v.w
	var land=w.land.ibera
	var map=Image.create_empty(128,96,false,Image.FORMAT_R8)
	map.fill(Color.BLACK)
	for i in land.pads.size():
		v.id=241+i
		id=v.id
		var table=land.pads[i]
		v.seed.seed=9841+id
		k.region=id
		v.table=table
		v.center=Vector2(table[0],table[1])
		base=Vector3(table[0],table[4],table[1])
		v.base=base
		v.anchor[id]=base
		squares.append(v.center)
		var c=Vector2i(((v.center-Vector2(-4096.,4096.))/32.).round())
		map.fill_rect(Rect2i(c-Vector2i(8,8),Vector2i(16,16)),Color((i+1)/255.,0.,0.))
		v.tile=Image.create_empty(512,512,false,Image.FORMAT_RGB8)
		v.tile.fill(Color.BLACK)
		k.at(base)
		layout(i)
		k.at(base)
		shop(i)
		street(i)
		k.finish(611.)
		layers.append(v.tile)
	v.tile=null
	lookup=ImageTexture.create_from_image(map)

func finish_ground():
	var land=w.land.ibera
	for layer in layers:layer.generate_mipmaps()
	surfaces=Texture2DArray.new()
	surfaces.create_from_images(layers)
	layers.clear()
	land.ground.set_shader_parameter("villages",surfaces)
	land.ground.set_shader_parameter("squares",squares)
	land.ground.set_shader_parameter("settlements",lookup)
	land.ground.set_shader_parameter("inhabited",true)

func footpath(x,z,u,t,r=4.,color=PROMENADE):
	v.path(x,z,u,t,r,color)

func layout(i):
	if i in [1,4]:v.paint(0,0,23,204)
	else:v.paint(0,0,251,22)
	match id:
		241:
			v.paint(1,-25,74,56)
			v.paint(0,-72,18,140)
			v.paint(-11,-97,207,12)
			v.paint(3,43,224,13)
			for x in [-63,65]:v.paint(x,-14,7,175)
			# The entrance faces a harbour walkway running downhill to the north.
			v.lots([
				["tasca",-29,-42,E,"蓝螺餐馆"],["capela",43,-44,W,"航海礼堂"],
				["farol",-74,-91,E,"白城港灯塔"],["casa",-99,-62,.0],["casa",89,-41,.0],
				["casa",89,-72,W],["casa",-112,-22,.0],["tasca",-76,25,N,"渔网小馆"],
				["azulejo",-15,24,N],["azulejo",14,26,N],["azulejo",27,24,N],["azulejo",40,24,N],
				["casa",-98,31,N],["casa",-42,68,N],["casa",-16,70,N],["casa",83,71,N],
				["casa",94,26,N],["azulejo",-43,-74,N],["azulejo",-29,-74,N],["azulejo",-15,-74,N],
				["azulejo",34,-73,N],["azulejo",48,-73,N],["azulejo",85,-23,.0]])
			placard(Vector3(-11.,0,-19.),PI*.28,i)
			span(Vector3(-18.,0,-56.),Vector3(14.,0,-56.),7.1)
			span(Vector3(-18.,0,-89.),Vector3(14.,0,-89.),6.2)
			v.scenery.bench(Vector3(-27.,0,-101.),N)
			v.scenery.bench(Vector3(-22.,0,-101.),N)
			v.scenery.bench(Vector3(38.,0,-101.),N)
		242:
			v.paint(-16,1,53,67)
			v.paint(-60,34,112,11)
			v.paint(55,6,9,166)
			footpath(-7,-53,-115,-29,6.,SAND)
			footpath(-98,55,-148,87,5.,SAND)
			reserve(Vector3(-148.,0,87.),4.)
			footpath(-81,-26,-82,54,4.)
			v.lots([
				["tasca",-51,-21,E,"崖上烤鱼"],["azulejo",-64,14,N],["casa",36,-16,W],
				["casa",-34,66,N],["casa",-67,65,N],["farol",-116,17,E,"崖灯"],
				["azulejo",34,-34,W],["azulejo",34,-49,W],["azulejo",34,-64,W],
				["casa",-73,-69,.16],["casa",-110,-61,.27],["casa",-35,-83,.09],
				["capela",35,53,W,"渔人礼堂"],["casa",75,61,N],["casa",84,25,W],
				["casa",75,-14,W],["casa",80,-65,W],["azulejo",-104,52,N]])
			placard(Vector3(15.,0.,-29.),W+.34,i)
			span(Vector3(-77.,0.,22.),Vector3(-77.,0.,47.),5.8)
			v.scenery.bench(Vector3(-96.,0.,27.),W)
			v.scenery.bench(Vector3(-93.,0.,21.),W)
		243:
			v.paint(2,1,84,54)
			v.paint(-56,-7,5,135,SAND)
			v.paint(25,-61,156,6)
			v.paint(18,56,170,7)
			footpath(-20,-13,-48,-116,5.,SAND)
			reserve(Vector3(-48.,0,-116.),4.)
			v.lots([
				["bodega",-5,-39,.0,"双海酒庄"],["capela",47,33,N,"园丁礼堂"],["tasca",-26,40,N,"橄榄厨房"],
				["casa",35,-35,.0],["azulejo",57,-32,.0],["azulejo",70,-32,.0],
				["casa",17,37,N],["casa",-81,-27,.0],["casa",-75,34,N],["casa",-4,81,N],
				["azulejo",-28,80,N],["casa",33,82,N],["casa",66,78,N]])
			placard(Vector3(45.,0.,-16.),-.57,i)
			span(Vector3(-39.,0,8.8),Vector3(-5.,0,8.8),6.7)
			v.scenery.bench(Vector3(10.,0.,-22.),.0)
			v.scenery.bench(Vector3(5.,0.,-22.),.0)
			yards.append([base,[-124.,-91.,8,62.]])
			yards.append([base,[85.,24.,11,65.]])
			yards.append([base,[87.,-87.,9,59.]])
			for r in yards:
				v.paint(r[1][0]+r[1][2]*1.6,r[1][1]+r[1][3]*.5,r[1][2]*3.3,r[1][3],SAND)
				v.scenery.vineyard(r[1])
		244:
			v.paint(4,7,72,55)
			v.paint(4,63,192,10)
			v.paint(-14,44,7,94)
			v.paint(67,-7,8,163,SAND)
			v.lots([
				["moinho",16,44,N,"柳渠水磨"],["azulejo",-6,-35,.0],
				["azulejo",-19,-35,.0],["azulejo",-32,-35,.0],["casa",43,-39,.0],["casa",81,-31,.0],
				["tasca",-43,35,N,"河岸餐厅"],["casa",-83,31,N],["casa",-74,-39,.23],
				["casa",89,38,N],["casa",79,85,N],["casa",-44,88,N],
				["casa",-81,85,N],["azulejo",46,85,N],["azulejo",31,85,N]])
			placard(Vector3(13.,0.,18.),N-.33,i)
			span(Vector3(-16.,0,25.),Vector3(-16.,0,59.),5.64)
			v.scenery.bench(Vector3(-9.,0.,37.),E)
			v.scenery.bench(Vector3(-9.,0.,41.),E)
		245:
			v.paint(27,6,54,76)
			v.paint(93,0,186,12)
			v.paint(79,-49,106,8)
			v.paint(-48,0,7,151)
			v.paint(124,0,14,151)
			v.lots([
				["farol",138,-68,.0,"朝阳灯塔"],["tasca",81,31,N,"船厂鱼汤"],
				["casa",41,34,W],["azulejo",67,-28,.0],["azulejo",80,-28,.0],["azulejo",93,-28,.0],
				["azulejo",-31,15,E],["azulejo",-31,29,E],["azulejo",-31,43,E],["azulejo",-31,57,E],
				["casa",-26,-51,E],["casa",-78,-12,E],["casa",-74,28,E],
				["casa",-76,65,E],["casa",-66,-61,E],["casa",67,-78,.0],["casa",103,-79,.0],
				["capela",46,-72,W,"东岬钟楼"],["casa",81,72,N],["casa",35,67,W]])
			placard(Vector3(15.,0.,-12.),W+.26,i)
			span(Vector3(54.,0,-17.),Vector3(54.,0,17.),6.27)
			span(Vector3(103.,0,-17.),Vector3(103.,0,19.),6.15)
			v.scenery.bench(Vector3(116.,0.,-27.),E)
			v.scenery.bench(Vector3(116.,0.,-31.),E)

func reserve(q,r=1.):
	e.county.reserve(Vector2(base.x+q.x,base.z+q.z),r)

func placard(q,angle,i):
	var tint=STORES[i][5]
	k.at(base+q,angle)
	reserve(q,1.88)
	for s in [-1.,1.]:
		k.b(Vector3(1.63*s,1.663,0),Vector3(.152,3.389,.152),tint,"steel","round")
		k.b(Vector3(1.63*s,.32,0),Vector3(.373,.682,.37),"efe3d2","wall","taper")
		k.b(Vector3(1.63*s,3.406,0),Vector3(.281,.261,.292),"c3954b","steel","ball")
		k.solid(Vector3(1.63*s,1.66,0),Vector3(.226,3.361,.226))
	k.b(Vector3(0,2.21,0),Vector3(3.24,1.449,.111),tint,"steel")
	k.b(Vector3(0,2.21,.06),Vector3(3.09,1.278,.087),"ffffed","stucco")
	k.b(Vector3(0,2.21,.11),Vector3(3.03,1.21,.035),tint)
	k.row_label(S.name_of(id),Vector3(0,2.402,.14),.386,"fff1cf",0.,81.)
	k.row_label(NAMES[i],Vector3(0,1.941,.14),.191,"f3eac8",0.,74.)
	k.at(base)

# A catenary line of pennants. Fabric triangles have their own vertex
# wind phase so both ends stay attached to the sloping suspension cord.
func span(a,b,h):
	var palettes=["3f9299","e59556","e55d4a","e6d19f","5c8ead","dfba56","f3ecd7"]
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng=v.seed
	var along=a.direction_to(b)
	var crosswind=along.cross(Vector3.UP)
	var n=maxi(8,roundi(a.distance_to(b)/.716))
	for p in [a,b]:
		reserve(p,.49)
		k.b(p+Vector3.UP*h*.5,Vector3(.134,h+.35,.134),"47595d","steel","taper")
		k.b(p+Vector3.UP*.351,Vector3(.36,.774,.36),"d7c7ae","wall","round")
		k.solid(p+Vector3.UP*h*.5,Vector3(.166,h,.166))
	var prev=a+Vector3.UP*h
	for j in n:
		var t=float(j+1)/n
		var tip=a.lerp(b,t)+Vector3.UP*(h-1.17*4.*t*(1.-t))
		k.beam(prev,tip,.018,"51463a")
		var centre=(prev+tip)*.5
		var c=Color(palettes[rng.randi_range(0,6)])
		var fall=centre+Vector3.DOWN*rng.randf_range(.472,.662)+crosswind*rng.randf_range(-.118,.13)
		for tri in [[prev.lerp(tip,.114),prev.lerp(tip,.89),fall]]:
			for u in 3:
				mesh.set_uv(Vector2(float(u)*.5,1. if u==2 else 0.))
				mesh.set_color(c)
				mesh.add_vertex(tri[u])
		if j%4==0:
			k.b(tip+Vector3.DOWN*.073,Vector3(.094,.136,.094),"6d5a41","steel","round")
			k.b(tip+Vector3.DOWN*.209,Vector3(.149,.176,.149),"ffdfab","lamp_east","ball")
		prev=tip
	mesh.generate_normals()
	if not textile:
		textile=ShaderMaterial.new()
		textile.shader=preload("res://scripts/east30_pennants.gdshader")
	var cloth_node=MeshInstance3D.new()
	cloth_node.material_override=textile
	cloth_node.mesh=mesh.commit()
	cloth_node.visibility_range_end=193.
	cloth_node.visibility_range_end_margin=12.
	v.root.add_child(cloth_node)
	cloth_node.position=base

func shop(i):
	var d=STORES[i]
	var p=Vector3(d[0],.0,d[1])
	var col=d[5]
	v.paint(p.x,p.z,11.,11.)
	k.at(base+p,d[2])
	var tr=k.frame
	var box=Rect2(w.xy(base+p)-Vector2.ONE*3.55,Vector2(7.1,7.1))
	var market={"title":d[3],"tr":tr,"town":id,"visitor":tr*Vector3(0.,.035,2.428),
		"npc":tr*Vector3(0.,.067,.24),"kind":"isle_kiosk","center":base+p,"front":tr.basis.z,
		"counter":tr*Vector3(0,1.164,1.265),"area":box}
	e.county.corners.append(box)
	e.props.stores.append(market)
	v.market.append(market)
	k.b(Vector3(0,.067,0),Vector3(5.514,.135,3.477),"ded2bd","wall")
	k.b(Vector3(0,1.73,-1.44),Vector3(5.211,3.456,.281),"e8d6b8","stucco")
	k.solid(Vector3(0,1.67,-1.44),Vector3(5.226,3.54,.282))
	k.b(Vector3(0,.561,1.24),Vector3(5.334,1.122,.662),"e6d4b9","wall")
	k.solid(Vector3(0,.571,1.24),Vector3(5.394,1.175,.704))
	k.b(Vector3(0,1.127,1.24),Vector3(5.57,.109,.898),"a37d56","board")
	for i0 in 21:
		var x=(i0-10)*.241
		for j in 4:
			var color=col if (j+i0)%2 else "eaeae2"
			k.b(Vector3(x,.174+j*.242,1.583),Vector3(.23,.231,.024),color)
	for s in [-1.,1.]:
		k.b(Vector3(s*2.58,1.738,0),Vector3(.261,3.512,3.199),"efdbbb","stucco")
		k.solid(Vector3(s*2.58,1.738,0),Vector3(.272,3.512,3.199))
		k.b(Vector3(s*2.58,1.739,1.671),Vector3(.353,3.521,.274),col,"board")
		k.b(Vector3(s*2.58,2.77,1.78),Vector3(.573,.261,.364),"c9b195","stucco")
		k.b(Vector3(s*2.58,.311,1.779),Vector3(.488,.672,.428),"decaad","wall")
		k.b(Vector3(s*2.58,2.32,1.991),Vector3(.169,.298,.162),"fbe2a7","lamp_east","round")
		k.b(Vector3(s*2.58,2.521,1.991),Vector3(.292,.081,.289),col,"steel","taper")
		k.b(Vector3(s*1.41,1.251,1.273),Vector3(1.419,.182,.587),"cf9b62","board")
		for j in 13:
			var b=Vector3(s*(.877+float(j%5)*.27),1.431+.19*int(j/10),1.205+.227*(int(j/5)%2))
			if i in [0,2,4]:
				k.b(b+Vector3.UP*.094,Vector3(.184,.322,.185),"5d764b" if j%2 else "713e2d","glass","pipe")
				k.b(b+Vector3.UP*.29,Vector3(.063,.153,.063),"486039","glass","pipe")
				k.b(b+Vector3.UP*.046,Vector3(.188,.146,.188),"fbdfa4","base","pipe")
			else:k.b(b,Vector3(.236,.186,.33),"e2a555" if i==3 else "b64328","base","ball",Vector3(.05,.19,.024))
	k.b(Vector3(0.,3.44,0),Vector3(5.75,.289,3.873),"e2c3a6","wall")
	k.solid(Vector3(0.,3.44,0),Vector3(5.75,.289,3.873))
	for j in 39:
		var x=(j-19)*.153
		k.b(Vector3(x,3.635,-.024),Vector3(.207,3.958,.207),"ae5533" if j%4 else "d97e4b","wall","round",Vector3(PI*.5,0,0))
	for j in 17:
		var x=(j-8)*.316
		var tint="eee0c3" if j%2 else col
		k.b(Vector3(x,2.91,2.124),Vector3(.319,.075,1.724),tint,"base","box",Vector3(.301,0,0))
		k.b(Vector3(x,2.558,2.93),Vector3(.318,.212,.043),tint)
		k.b(Vector3(x,2.444,2.93),Vector3(.317,.184,.042),tint,"base","ball")
	k.b(Vector3(.0,3.264,2.03),Vector3(4.83,.552,.11),col,"board")
	k.row_label(d[3],Vector3(0.,3.273,2.11),.3,"fff6db",0.,54.)
	k.b(Vector3(0.,2.086,-1.252),Vector3(4.372,1.354,.135),col,"board")
	k.row_label(d[4],Vector3(0.,2.154,-1.172),.278,"fff3dc",0.,32.)
	k.at(base)

func street(i):
	for n in range(-3,4):
		var s=1. if n%2==0 else -1.
		var p=Vector3(27.*n+5.,.0,10.62*s)
		if i in [1,4]:p=Vector3(p.z,.0,p.x)
		var world_p=base+p
		if w.land.trail(world_p.x,world_p.z)<8.24 or w.xy(world_p).distance_to(S.pos(id))<3.86:continue
		if e.props.contains(world_p,2.) or absf(w.height(world_p.x,world_p.z)-base.y)>.12:continue
		if i in [0,4] and n==0:continue
		reserve(p,.7)
		v.scenery.lamp(p,true)
