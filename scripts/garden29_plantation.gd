extends RefCounted
const MESH=[
	preload("res://assets/garden29/camellia.res"),
	preload("res://assets/garden29/hydrangea.res"),
	preload("res://assets/garden29/sunflower.res")
]
enum { TEA, MOPHEAD, SUN }
# The southern tram bends away from these hedges. Keep the doors and
# walking space by the stops free. Cooler petals mark the harbour.
const HEDGES={
	6:[[-26.,-9.,-.18,9,.727],[16.,-27.,1.21,8,.881],[-19.,22.,.62,11,.56]],
	25:[[-22.,-17.,-.17,14,.824],[17.,-18.,-.53,12,.554],[-17.,19.,.51,7,.679],[31.,12.,1.44,10,.784]],
	26:[[-24.,-17.,-.43,11,.191],[22.,-16.,.44,17,.087],[16.,24.,-.17,12,.24],[-24.,21.,.18,14,.139]],
	27:[[-23.,-21.,.16,14,.416],[21.,-15.,1.16,14,.562],[12.,21.,.73,11,.672]],
	44:[[-25.,-19.,1.03,5,.43]]
}
var variants=[]

func _init(g):
	for j in MESH.size():
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/garden29_perennial.gdshader")
		mat.set_shader_parameter("kind",j)
		mat.set_shader_parameter("tree_range",63. if g.w.g.fast else 93.)
		mat.set_shader_parameter("passage_field",g.floor_layer.passage.texture)
		g.wood.climates.append(mat)
		g.floor_layer.kit.soft.append(mat)
		var plant=MESH[j].duplicate()
		plant.surface_set_material(0,mat)
		variants.append(plant)

func scatter(g):
	if HEDGES.has(g.id):
		g.center=g.bearing.origin
		g.center.y=g._surface(g.center).y
		for lane in HEDGES[g.id]:hedge(g,lane)
		g._finish("Mopheads%02d"%g.id)
	match g.id:
		8:
			grove(g,Vector2(-28.,23.),7,21,2.07,-.093)
			grove(g,Vector2(-32.,49.),9,23,2.07,-.217)
			grove(g,Vector2(-34.,-16.),6,16,1.91,.08)
		30:
			suns(g,Vector2(19.,25.),7,19,.094)
			suns(g,Vector2(-19.,31.),8,24,-.06)
			suns(g,Vector2(38.,23.),5,13,-.381)
		1:
			suns(g,Vector2(-41.,-56.),3,21,-.71)
		6:
			suns(g,Vector2(31.,36.),4,16,.52)
		34:
			suns(g,Vector2(13.,53.),4,13,.073)

func mark(g,p:Vector3,kind:int,yaw:float,width:float,high:float,dye:Color):
	if not g._open(p,.724):return
	var grade=g._surface(p)
	if grade.y< -5.89 or grade.x*grade.x+grade.z*grade.z>.291:return
	if not g._spacing(p,.71):return
	p.y=grade.y-.027
	g._put(variants[kind],p,yaw,width,high,181. if kind==TEA else 151.,true,Vector3.ZERO,dye)

func hedge(g,data:Array):
	var root=g.bearing*Vector3(data[0],.0,data[1])
	var a=g.bearing.basis.get_euler().y+data[2]
	var axis=Vector3.RIGHT.rotated(Vector3.UP,a)
	var side=axis.cross(Vector3.UP)
	for j in data[3]:
		var f=j-.5*data[3]
		var p=root+axis*(f*.864)+side*(.72*sin(f*.396)+g._r(-.137,.17))
		if g.id in [25,26,27] and absf((g.to_local*p).z)<10.:continue
		var depth=clampf(data[4]+g._r(-.153,.127),.03,.98)
		var age=g._r(.21,.83)
		var tone=Color(age,depth,g.rng.randf(),1.)
		mark(g,p,MOPHEAD,g._r(.0,TAU),g._r(.88,1.31),g._r(.634,1.064),tone)
		if j%3!=0:continue
		mark(g,p+side*.63,MOPHEAD,g._r(.0,TAU),.77,g._r(.49,.77),tone)

func grove(g,offset:Vector2,count:int,length:int,distance:float,yaw:float):
	var root=g.bearing*Vector3(offset.x,.0,offset.y)
	var axis=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var span=axis.cross(Vector3.UP)
	g.center=root
	g.center.y=g._surface(root).y
	for row in count:
		var age=g._r(.24,.76)
		var height=g._r(.91,1.03)
		var turn=(float(row)-.5*count)*distance
		for j in range(g.rng.randi_range(0,2),length-g.rng.randi_range(0,2)):
			var run=float(j)-.5*length
			var cross=turn+.77*sin(run*.187+offset.y*.07)+.072*sin(run*.67+row)+g._r(-.033,.042)
			var point=root+g.bearing.basis*(axis*cross+span*run*.879)
			var dye=Color(age+.154*sin(.3*run)+g._r(-.056,.083),.0,g.rng.randf(),1.)
			mark(g,point,TEA,g._r(.0,TAU),g._r(1.09,1.284),height*g._r(.936,1.061),dye)
	g._finish("TeaGarden")

func suns(g,offset:Vector2,count:int,length:int,yaw:float):
	var root=g.bearing*Vector3(offset.x,.0,offset.y)
	var axis=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var span=axis.cross(Vector3.UP)
	g.center=root
	g.center.y=g._surface(root).y
	var east=.96 if g.id!=30 else -.821
	for row in count:
		var shade=g._r(.29,.87)
		for j in length:
			var x=(j-.5*length)*.709+g._r(-.061,.113)
			var z=(row-.5*count)*1.09+g._r(-.127,.132)
			var p=root+g.bearing.basis*(axis*x+span*z)
			var size=g._r(.74,1.163)
			var tone=Color(shade,g.rng.randf(),g.rng.randf(),1.)
			mark(g,p,SUN,east+g._r(-.41,.43),size,size*g._r(.94,1.07),tone)
	g._finish("Sunflower%02d"%g.id)