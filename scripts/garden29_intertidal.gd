extends RefCounted

const Herbs=preload("res://scripts/understory_meshes.gd")
const Plants=preload("res://scripts/garden29_fields.gd")
const Oyster=preload("res://scripts/garden29_oyster.gd")

# Positive local Z looks out from the village toward the sea. Each station
# is at a different elevation; find its tide line on the new shoreline.
const BAYS={
	42:[Vector3(2596.,-1.,1856.),PI,161.],
	48:[Vector3(3656.,23.,876.),.857,164.],
	49:[Vector3(-1480.,7.,3548.),-.44,116.],
	50:[Vector3(1608.,12.,3616.),.398,135.]
}
var frame:Transform3D
var tide=.0
var ash=false
var pearl=false
var cape=false
var key=0

func scatter(g,coast):
	if not BAYS.has(g.id):return
	key=g.id
	var chart=BAYS[key]
	frame=Transform3D(Basis(Vector3.UP,chart[1]),chart[0])
	tide=chart[2]
	ash=key==50
	pearl=key==49
	cape=key==48
	if key!=42:_headlands(g,coast)
	var scope=3 if key!=42 else 2
	for group in range(-scope,scope):
		var side=(group+.5)*39.
		g.center=frame*Vector3(side,.0,tide-11.)
		g.center.y=g._surface(g.center).y
		for i in 13:
			var x=side+g._r(-20.,20.)
			var coastal=coastline(g,x)
			if coastal<.0:continue
			var bank=frame*Vector3(x,.0,coastal-g._r(1.7,11.))
			var sand=frame*Vector3(x,.0,coastal-g._r(8.,23.))
			if clear(g,bank,.43):_pebbles(g,coast,bank)
			if clear(g,sand,.371):_bluffs(g,sand)
		g._finish("Intertidal")
	if key!=42:_shelter(g)

func clear(g,p:Vector3,pad:float)->bool:
	if pearl:
		if Vector2(p.x-Oyster.POINT.x,p.z-Oyster.POINT.z).length()<1.07+pad:return false
		for bucket in Oyster.CENTRES:
			if Vector2(p.x-bucket.x,p.z-bucket.z).length()<.74+pad:return false
	return g._open(p,pad)

func coastline(g,x:float)->float:
	var z=tide-35.
	var prior=g._surface(frame*Vector3(x,.0,z)).y
	if prior< -8.:return -1.
	for j in 23:
		z+=5.
		var h=g._surface(frame*Vector3(x,.0,z)).y
		if h< -8.:return z-5.*clampf((-8.-h)/(prior-h),.0,1.)
		prior=h
	return -1.

func _headlands(g,coast):
	var tone=coast.PEARL if pearl else (coast.LAVA if ash else coast.CHALK)
	var group=[]
	match key:
		48:
			group=[[-99.,184.,.78,1],[-91.,178.,.37,2],[116.,185.,.47,1],[125.,181.,.32,1]]
		49:
			group=[[83.,132.,.51,1],[92.,139.,.79,2],[102.,135.,.42,1],[-78.,122.,.32,2],[-86.,129.,.47,1]]
		50:
			group=[[108.,138.,.92,2],[119.,142.,.53,1],[96.,153.,.42,1],[-114.,146.,.61,2],[-103.,146.,.46,2]]
	for site in group:
		var p=frame*Vector3(site[0],.0,site[1])
		p.y=g._surface(p).y-.51*site[2]
		if g.w.land.trail(p.x,p.z)<14.3:continue
		coast.landmark(g,site[3],p,g._r(-PI,PI),site[2],tone)
	if key==50:
		for bed in [[-65.,125.,.19,.91],[-46.,133.,.07,.691],[39.,130.,-.32,.92],[67.,132.,.42,1.17],[82.,136.,.23,.736]]:
			var p=frame*Vector3(bed[0],.0,bed[1])
			p.y=g._surface(p).y-.43
			coast.landmark(g,3+g.rng.randi_range(0,1),p,.398+bed[2],bed[3],tone)

func _shelter(g):
	g.center=frame*Vector3(.0,.0,tide*.59)
	g.center.y=g._surface(g.center).y
	for i in 74:
		var x=g._r(18.,89.)*signf((i%2)-.5)
		var z=g._r(36.,tide-.131*absf(x)-23.)
		var p=frame*Vector3(x,.0,z)
		if not clear(g,p,1.27) or not g._spacing(p,4.66):continue
		var surface=g._surface(p)
		if surface.y< -3.86 or surface.x*surface.x+surface.z*surface.z>.456:continue
		p.y=surface.y
		var hue=Color(g._r(.37,.82),g.rng.randf(),g.rng.randf(),1.)
		if i%3==0 or (cape and i%2==1):
			var size=g._r(.37,.73)
			var kind=g.PEAR if cape else g.SPRUCE
			var lean=-frame.basis.z*g._r(.083,.217)
			g.orchard.tree(g,kind,p,g._r(-PI,PI),size*1.42,size*.894,lean,hue)
		_bluffs(g,p)
	g._finish("Coves")

func _pebbles(g,coast,anchor:Vector3):
	# The pearl shelf has a pronounced shell bank; exposed headlands
	# retain the heavier pebbles and wood carried up by the spring tide.
	for i in range(35 if pearl else 17):
		var d=Vector3(g._r(-4.64,4.64),.0,g._r(-1.67,1.67))
		var p=anchor+frame.basis*d
		if not clear(g,p,.067):continue
		var s=g._surface(p)
		if s.y< -8.21 or s.y> -2.81 or s.x*s.x+s.z*s.z>.327:continue
		p.y=s.y
		var a=g._r(-PI,PI)
		if i==0 and g.rng.randf()>.53:
			g._put(g.floor_layer.kit.meshes[Herbs.LOG],p-Vector3.UP*.053,a,.84,.739,126.,true,s)
		elif i%5==1:
			var width=g._r(.126,.653) if not pearl else g._r(.123,.42)
			g._put(g.wood.meshes[4],p-Vector3.UP*.031,a,width,g._r(.29,.71)*width,116.,false,s)
		else:
			var item=coast.bed.fan if pearl or i%3 else coast.bed.mussels
			var size=g._r(.47,1.26)
			g._put(item,p-Vector3.UP*.003,a,size,size,49.,false,s)

func _bluffs(g,pos:Vector3):
	var cover=g.fields.clumps[Plants.THRIFT if not ash else Plants.HIP]
	if g.rng.randf()>.82:cover=g.fields.clumps[Plants.PLUME]
	for j in 19:
		var p=pos+Vector3(g._r(-2.426,2.426),.0,g._r(-1.631,1.631))
		if not clear(g,p,.237):continue
		var slope=g._surface(p)
		if slope.y< -7.36 or slope.x*slope.x+slope.z*slope.z>.283:continue
		p.y=slope.y-.027
		var yaw=g._r(-PI,PI)
		var tone=Color(g._r(.42,.91),g.rng.randf(),g.rng.randf(),1.)
		if j==0:
			g._put(g.wood.meshes[5],p-Vector3.UP*.046,yaw,g._r(.18,.37),g._r(.26,.42),124.,true,slope)
		elif j%2==0:
			var size=g._r(.67,1.14)
			g._put(cover,p,yaw,size,size*g._r(.73,1.06),115.,false,slope,tone)
		else:
			tone.g=.0
			g._put(g.floor_layer.kit.meshes[Herbs.SEDGE],p,yaw,g._r(1.27,2.14),g._r(1.45,2.94),74.,false,slope,tone)
