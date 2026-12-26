extends "res://scripts/lookout_joinery.gd"
# Each district batches stationary parts by finish. A small set of turned
# profiles is shared across carriages, lamp housings, ceramics and castings.
const INK="2a292a"
const BRASS="e2b872"
const CEDAR="734127"
const INDIGO="233c57"
const RICE="f1e5c6"
const VERMILION="b93420"
const SLATE="3d464b"
const GLASS="a2c6ca"
const BEAM="4b3025"
const SEA="166357"
const SUN="ffdc96"
const GRADE=preload("res://scripts/south_grade.gd")
const TAB=["日暮坂","海萤站","雾津神社"]
const SUB=["HIGUREZAKA","UMIHOTARU","KIRITSU"]
var turned={}
var chimes=[]
var bulbs=[]
var flags=[]

func _init(parent,kit):
	super(parent,kit)
	for key in ["wall","road","walk","stucco","tar","brick","wood","lit"]:
		materials[key]=k.mats.get(key,k.mats.base)
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://scripts/lookout_glass.gdshader")
	glass.render_priority=-54
	materials.glass=glass
	materials.tile=materials.wall.duplicate()
	materials.tile.roughness=.447
	materials.tile.metallic=.132
	materials.tile.uv1_scale=Vector3.ONE/2.5
	materials.stone=materials.walk.duplicate()
	materials.stone.uv1_scale=Vector3.ONE/2.62
	materials.woodgrip=materials.trim.duplicate()
	materials.woodgrip.uv1_world_triplanar=false
	materials.woodgrip.uv1_scale=Vector3.ONE*.71
	materials.enamel.roughness=.324
	materials.cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	for t in [["lamp",.55],["light",1.74],["paper",.119]]:
		var m=materials.enamel.duplicate()
		m.metallic=.018
		m.roughness=.781
		m.emission_enabled=true
		m.emission=Color("ffc382")
		m.emission_energy_multiplier=t[1]
		materials[t[0]]=m

func _mesh(vertices,norms,indices):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_INDEX]=indices
	var src=ArrayMesh.new()
	src.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return src

func turn(p,points,tint,finish="enamel",scale=Vector3.ONE,normal=UP,n=18):
	var key=[n,points]
	if not turned.has(key):
		var vertices=PackedVector3Array()
		var norms=PackedVector3Array()
		var indices=PackedInt32Array()
		for i in points.size():
			var pair=points[i]
			var a=points[maxi(0,i-1)]
			var b=points[mini(points.size()-1,i+1)]
			var d=Vector2(b[0]-a[0],b[1]-a[1]).normalized()
			for j in n:
				var away=axis(TAU*j/n)
				vertices.append(away*pair[0]+UP*pair[1])
				norms.append(away*d.y-UP*d.x)
				if i==0:continue
				var index=i*n+j
				var next=i*n+(j+1)%n
				indices.append_array(PackedInt32Array([index-n,next-n,next,index-n,next,index]))
		turned[key]=_mesh(vertices,norms,indices)
	emit(turned[key],p,frame(normal).scaled_local(scale),tint,finish)

func oval(p,size,tint,finish="enamel",orient=Basis.IDENTITY):
	emit(k.meshes.ball,p,orient.scaled_local(size),tint,finish)

func beam(a,b,width,height,tint,surface,ref=UP):
	var d=b-a
	board((a+b)*.5,Vector3(width,d.length()+.006,height),tint,surface,frame(d,ref))

func slab(a,b,width,height,tint,surface):
	beam(a,b,width,height,tint,surface)
	var v=b-a
	var basis=frame(v,UP)
	var normal=basis.z
	collider((a+b)*.5-normal*height*.502,Vector3(width,v.length(),height),basis)

func physical_ramp(a,b,width):
	var v=b-a
	var basis=frame(v,UP)
	return collider((a+b)*.5-basis.z*.097,Vector3(width,v.length(),.194),basis)

func shoji(p,width,height,horizontal,vertical,tone=BEAM,finish="paper",depth=.046):
	board(p,Vector3(width,height,.023),RICE,finish)
	for j in horizontal+1:
		board(p+EAST*((float(j)/horizontal-.5)*width),Vector3(.04 if j in [0,horizontal] else .021,height,depth),tone,"trim")
	for j in vertical+1:
		board(p+UP*((float(j)/vertical-.5)*height),Vector3(width,.043 if j in [0,vertical] else .022,depth+.006),tone,"trim")

func lampion(p,size=1.,red=true):
	var tone="ed5336" if red else "ffe2a5"
	turn(p,[[0,-.31],[.131,-.305],[.201,-.237],[.224,-.124],[.235,.0],[.224,.124],[.201,.237],[.131,.305],[.0,.31]],tone,"lamp",Vector3.ONE*size)
	for sign in [-1.,1.]:
		pole(p+UP*(sign*.31*size),.077*size,.141*size,INK,"enamel")
		pole(p+UP*(sign*.337*size),.015*size,.15*size,GOLD,"bronze")
	var far=limit
	limit=49.
	for i in range(-5,6):
		var y=i*.046
		var r=.237-.59*y*y
		hoop(p+UP*y*size,r*size,.0062*size,"bb3622" if red else "b97739",UP,"cloth")
	limit=far
	hoop(p+UP*.371*size,.074*size,.008*size,INK,SOUTH,"iron")

func furin(p,phase=0.,tint=INDIGO):
	rod(p,p-UP*.172,.0057,INK)
	var bell=p-UP*.218
	turn(bell,[[.087,-.072],[.096,-.031],[.097,.017],[.081,.055],[.058,.069],[.021,.083],[0,.084]],"c1dce3","glass")
	hoop(bell-UP*.071,.088,.005,BRASS)
	for i in 6:
		oval(bell+axis(i*PI/3.)*.095,Vector3(.018,.036,.017),tint)
	var pivot_node=pivot(bell,"Furin")
	fixture(pivot_node,-UP*.117,Vector3(.004,.272,.004),INK)
	fixture(pivot_node,-UP*.082,Vector3(.028,.031,.028),GOLD,.49,.44,"ball")
	fixture(pivot_node,-UP*.337,Vector3(.079,.25,.003),RICE,.0,.88)
	for i in 5:
		fixture(pivot_node,-UP*(.259+.034*i),Vector3(.033,.009,.004),tint,.0,.81,"box",Basis(SOUTH,.22+sin(i)*.75))
	chimes.append([pivot_node,phase,p])

func cloth(p,w,height,tint):
	if not materials.has("silk"):
		var silk=ShaderMaterial.new()
		silk.shader=preload("res://scripts/south_silk.gdshader")
		materials.silk=silk
	var key=Vector2(w,height)
	if not turned.has(key):
		var panel=PlaneMesh.new()
		panel.orientation=PlaneMesh.FACE_Z
		panel.size=key
		panel.subdivide_width=13
		panel.subdivide_depth=6
		turned[key]=panel
	emit(turned[key],p,Basis.IDENTITY,tint,"silk")

func lantern_stone(p,amount=1.):
	var q=amount
	for part in [[.0,.16,.62],[.16,.27,.49],[.85,.951,.529],[.951,1.02,.643],[1.393,1.47,.698]]:
		board(p+UP*((part[0]+part[1])*.5*q),Vector3(part[2],part[1]-part[0],part[2])*q,"a8a696","wall")
	turn(p,[[.181,.25],[.144,.31],[.105,.41],[.095,.659],[.145,.784],[.204,.851]],"979586","wall",Vector3.ONE*q,UP,8)
	board(p+UP*1.202*q,Vector3(.362,.371,.362)*q,SUN,"lamp")
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			board(p+Vector3(sx*.202,1.201,sz*.202)*q,Vector3(.081,.401,.081)*q,"7d8075","wall")
	turn(p,[[.533,1.466],[.407,1.518],[.192,1.64],[.14,1.714],[.065,1.746],[.0,1.76]],"777967","wall",Vector3.ONE*q,UP,8)
	sphere(p+UP*1.81*q,.088*q,"8e9286","wall")
	collider(p+UP*.845*q,Vector3(.449,1.69,.449)*q)

func idle(t):
	for item in chimes:
		var u=t+item[1]
		var amplitude=.07+.254*pow(.5+.5*sin(.763*u),2.)
		item[0].rotation=Vector3(.074*cos(4.11*u),.38*sin(3.314*u),amplitude*sin(5.311*u)+.13)
