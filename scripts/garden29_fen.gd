extends RefCounted

# Broad water lilies at Silverfish Wharf and a small pink lotus fen at
# the sheltered lake. Flower and leaf stems stand in surveyed shallows.
const PLANTS=[
	preload("res://assets/garden29/waterlily.res"),
	preload("res://assets/garden29/lotus.res"),
	preload("res://assets/garden29/floating_leaf.res"),
	preload("res://assets/garden29/lotus_leaf.res"),
	preload("res://assets/garden29/bulrush.res")
]
const LAKE=-8.
var patches=[]
var landing:Vector3
var pink=false

func _init(g):
	var material=ShaderMaterial.new()
	material.shader=preload("res://scripts/garden29_lily.gdshader")
	material.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
	var reed=material.duplicate()
	reed.set_shader_parameter("reed",true)
	g.aquatic.append(material)
	g.wood.climates.append(material)
	g.wood.climates.append(reed)
	for j in 5:
		var m=PLANTS[j].duplicate()
		m.surface_set_material(0,reed if j==4 else material)
		patches.append(m)

func scatter(g):
	if not g.id in [4,17]:return
	pink=g.id==17
	landing=Vector3(1120.,LAKE,620.) if pink else Vector3(1280.,LAKE,209.)
	g.center=landing
	for sign_dir in [-1.,1.]:
		var root=landing-Vector3.BACK*(62. if pink else 54.)
		var sectors=3 if pink else 2
		var spread=(1.84 if pink else .939)-.134
		for sector in sectors:
			var count=10 if pink else 14
			for i in count:
				var angle=sign_dir*(.134+spread*(sector+g.rng.randf())/sectors)
				var ray=Vector3.BACK.rotated(Vector3.UP,angle)
				var bank=crossing(g,root,ray)
				if bank==Vector3.INF:continue
				if blocked(g,bank):continue
				var skew=ray.cross(Vector3.UP)
				if i%3==1 and sin(angle*13.76+.637)>.023:reed_bed(g,bank,ray,skew)
				else:pads(g,bank,ray,skew,i)
			g._finish("WaterGarden%03d"%g.id)

func crossing(g,p:Vector3,direction:Vector3)->Vector3:
	var previous=g._surface(p).y
	if previous<=LAKE:return Vector3.INF
	for i in 42:
		p+=direction*2.24
		var h=g._surface(p).y
		if h<LAKE:return p-direction*(2.24*(LAKE-h)/(previous-h))
		previous=h
	return Vector3.INF

func blocked(g,p:Vector3)->bool:
	if absf(p.x-landing.x)<6.21:return true
	return g.clearance.blocked(Vector2(p.x,p.z),.48)

func pads(g,bank:Vector3,along:Vector3,across:Vector3,index:int):
	var flower=1 if pink else 0
	var pick=bank+along*g._r(.51,1.78)+across*g._r(-1.,1.)
	var age=g._r(.28,.86)
	for j in 19:
		var theta=j*2.39996
		var p=pick+along*(sin(theta)*g._r(.37,1.36))+across*(cos(theta)*g._r(.41,2.47))
		if blocked(g,p):continue
		var depth=LAKE-g._surface(p).y
		if depth<.13 or depth>2.78:continue
		var item=flower if j%6==0 else (3 if pink and (index+j)%3 else 2)
		p.y=LAKE+g._r(.009,.024)
		var s=g._r(.79,1.33)
		var hue=Color(age,g._r(.36,1.),g.rng.randf(),depth+.082)
		g._put(patches[item],p,g._r(-PI,PI),s,s*g._r(.79,1.24),112.,false,Vector3.ZERO,hue)

func reed_bed(g,bank:Vector3,along:Vector3,across:Vector3):
	for j in 18:
		var p=bank+along*g._r(-1.23,.52)+across*g._r(-2.116,2.37)
		if blocked(g,p):continue
		var soil=g._surface(p)
		if soil.y<LAKE-.56 or soil.y>LAKE+.64:continue
		p.y=soil.y-.043
		var size=g._r(.61,1.17)
		var hue=Color(g.rng.randf(),g.rng.randf(),g.rng.randf(),1.)
		g._put(patches[4],p,g._r(-PI,PI),size,size*g._r(.68,1.03),112.,true,soil,hue)
