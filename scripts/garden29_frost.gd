extends RefCounted

# Deposits along the winter roads. The gaps belong to the radio mast,
# chapel, remedy pool, stars, north gate siege and deer encounter.
const WINTER={
	11:[[-31.,-9.],[28.,-26.],[24.,21.]],
	12:[[19.,27.],[-32.,28.]],
	13:[[-28.,-26.],[14.,-31.],[-24.,21.],[25.,7.]],
	14:[[-22.,-17.],[-18.,16.],[17.,24.],[29.,24.]],
	15:[[-31.,-21.],[-17.,-19.],[22.,11.],[17.,25.]],
	19:[[-18.,-8.],[21.,-12.],[-28.,11.],[31.,23.]],
	20:[[-27.,-11.],[21.,-22.],[26.,14.]],
	21:[[-21.,-18.],[17.,-27.],[-16.,12.],[14.,19.]],
	22:[[-24.,-19.],[26.,-25.],[-27.,24.],[32.,18.]],
	29:[[-34.,-12.],[27.,-25.],[32.,14.]],
	32:[[-8.,52.],[23.,46.]],
	33:[[-30.,42.],[28.,42.]],
	35:[[-28.,-35.],[11.,-39.],[28.,19.]],
	36:[[-31.,-32.],[31.,-17.],[24.,21.]],
	37:[[-19.,-36.],[27.,-22.]],
	38:[[-31.,-25.],[27.,-31.],[9.,19.]],
	39:[[-34.,-24.],[29.,-28.]],
	43:[[-26.,-17.],[32.,-37.]],
	45:[[-34.,-38.],[31.,-37.],[39.,14.]],
	46:[[-29.,-33.],[27.,-27.],[32.,17.]]
}
const Fruit=[11,15,19,21,22,36,39,43,46]
const Ridge=[13,14,20,29,35,37,45]
const MORAINES={
	13:[[-42.,-23.,1.81],[29.,-43.,1.58]],
	20:[[-39.,-21.,2.57],[-21.,-48.,1.97],[23.,-46.,2.43]],
	29:[[-38.,-34.,1.53]],
	45:[[-37.,-48.,2.47],[37.,-46.,2.61],[38.,19.,1.88]]
}

var banks=[]
func _init(g):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/garden29_frost.gdshader")
	mat.set_shader_parameter("snow",preload("res://assets/north/snow_02_Diffuse.jpg"))
	mat.set_shader_parameter("grains",preload("res://assets/north/snow_02_nor_gl.jpg"))
	mat.set_shader_parameter("drifts",preload("res://assets/north/snow_field_aerial_Diffuse.jpg"))
	mat.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
	var bark=mat.duplicate()
	bark.set_shader_parameter("berry",true)
	g.wood.climates.append(mat)
	g.wood.climates.append(bark)
	for original in [preload("res://assets/garden29/sastrugi0.res"),preload("res://assets/garden29/sastrugi1.res"),preload("res://assets/garden29/winterberry.res")]:
		var mesh=original.duplicate()
		mesh.surface_set_material(0,bark if banks.size()==2 else mat)
		banks.append(mesh)

func scatter(g):
	if not WINTER.has(g.id):return
	g.center=g.bearing.origin
	g.center.y=g._surface(g.center).y
	for offset in WINTER[g.id]:
		var point=g.bearing*Vector3(offset[0],.0,offset[1])
		if g.id in [20,21,22] and too_close(g,point):continue
		hummock(g,point)
	if MORAINES.has(g.id):
		g.shoals.masks.clear()
		for site in MORAINES[g.id]:
			var pivot=g.bearing*Vector3(site[0],.0,site[1])
			for i in 6:
				var p=pivot+Vector3.RIGHT.rotated(Vector3.UP,2.39996*i)*g._r(1.21,8.13)
				var t=g._surface(p)
				var scale=site[2]*g._r(.53,1.01)
				if not g._open(p,scale*3.51) or t.x*t.x+t.z*t.z>.88:continue
				if too_close(g,p):continue
				g.shoals.outcrop(g,p,scale,2 if i%3 else 1,g.coast.SNOW)
		g.shoals.add_contact(g)
	g._finish("NorthDrift%02d"%g.id)
	if g.id==12:wall(g)

func too_close(g,p:Vector3)->bool:
	var at=Vector2(p.x,p.z)
	return at.distance_squared_to(g.w.land.SITES[g.id])<361.

func drift(g,p:Vector3,angle:float,span:float,amount:float,index:int):
	var t=g._surface(p)
	if t.x*t.x+t.z*t.z>.394:return
	var shape=banks[index%2]
	var dir=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var radius=span*1.39
	for corner in [-radius,radius]:
		var q=p+dir*corner
		var h=g._surface(q).y
		if absf(h-t.y-t.x*(q.x-p.x)-t.z*(q.z-p.z))>.153:return
	p.y=t.y-.036
	g._put(shape,p,angle,span,amount,164.,false,t,Color(g._r(.13,.78),.0,g.rng.randf(),1.))

func hummock(g,pivot:Vector3):
	var wind=.19+g._r(-.27,.27)
	var fruit=g.id in Fruit
	var alpine=g.id in Ridge
	for i in 27:
		var t=i*2.39996
		var p=pivot+Vector3.RIGHT.rotated(Vector3.UP,t)*g._r(.08,10.24)
		if not g._open(p,1.09):continue
		if g.id in [20,21,22] and too_close(g,p):continue
		var ground=g._surface(p)
		if ground.x*ground.x+ground.z*ground.z>.53:continue
		var yaw=wind+g._r(-.27,.27)
		var scale=g._r(.56,1.34)
		p.y=ground.y
		if i%5==0 and fruit:
			var color=Color(g._r(.23,.812),g._r(.36,.87),g.rng.randf(),1.)
			g._put(banks[2],p,g._r(-PI,PI),scale,g._r(.42,.87),98.,true,Vector3.ZERO,color)
			drift(g,p,yaw,scale,.74,i)
		elif i%8==1 and fruit and g.id!=19:
			g.woodfall.place(g,p,yaw+PI*float(i%3),g._r(.56,.91),true,Color(.28,.883,.17,1.))
		elif i%4==2:
			var paint=Color(g._r(.07,.26),g._r(.68,.991),g.rng.randf(),1.)
			var size=g._r(.27,.63) if alpine else g._r(.14,.43)
			g._put(g.hollows.stone,p-Vector3.UP*(size*.26),yaw,size,size*.76,131.,true,ground,paint)
			drift(g,p+Vector3.RIGHT*size*.83,yaw,.73,.51,i)
		else:
			drift(g,p,yaw,scale,g._r(.47,1.061),i)

# Snow beyond the ramparts stays outside the full 68 m wave spawn area,
# oil trench and artillery lines. It has no physics or tree registrations.
func wall(g):
	g.center=Vector3(.0,84.,-1489.)
	for side in [-1.,1.]:
		for j in 55:
			var p=Vector3(side*g._r(39.,71.),.0,g._r(-1529.,-1459.))
			if not g._open(p,1.17):continue
			var yaw=g._r(-.32,.13)
			drift(g,p,yaw,g._r(.91,2.21),g._r(.59,1.02),j)
	g._finish("RampartBanks")