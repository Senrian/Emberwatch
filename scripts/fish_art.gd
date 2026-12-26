extends RefCounted
# Length, body height and transverse width in metres. Paired fin attachments
# and operculum positions are measured in fractions of the total length.
const RINGS=27
const SIDES=24
const STATIONS=[0.,.026,.075,.127,.19,.26,.34,.45,.56,.65,.72,.801,.851]
const SIDE=[.066,.31,.57,.74,.893,.989,1.,.89,.763,.57,.406,.198,.12]
const HIGH=[.126,.32,.516,.659,.804,.925,1.,.984,.801,.549,.331,.237,.276]
const LOW=[.11,.28,.51,.71,.911,1.,.921,.847,.621,.463,.321,.21,.243]
const SPECIES=[
	[.337,.141,.074,"434744","adae94","e4dbb9","706345"],
	[.557,.181,.114,"413b23","c89a4f","ecd7a2","c4622c"],
	[.482,.107,.068,"354238","a8ae92","e7e0cf","95765e"],
	[.412,.121,.061,"616049","e6cc7e","f2e3b3","deaa3e"],
	[.531,.164,.095,"364947","a9bcb3","e4ded0","667465"],
	[.372,.082,.067,"16444f","629b9f","d4dcd5","5c777b"]]
var game
var templates=[]
var model=[]
var tint=[]
var width
var height
var length_m
var kind
var builder
var count

func _init(g):
	game=g
	for i in SPECIES.size():
		var desc=SPECIES[i]
		kind=i
		width=desc[2]
		height=desc[1]
		length_m=desc[0]
		builder=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		count=0
		var skin=ShaderMaterial.new()
		skin.shader=preload("res://scripts/fish_skin.gdshader")
		for j in 4:
			skin.set_shader_parameter(["dorsum","flank","belly","fins"][j],Color(desc[3+j]))
		skin.set_shader_parameter("length_m",length_m)
		skin.set_shader_parameter("pattern",i)
		skin.set_shader_parameter("vigor",1.12)
		builder.set_material(skin)
		body()
		appendages()
		builder.generate_normals()
		var mesh=builder.commit()
		var animal=MeshInstance3D.new()
		animal.mesh=mesh
		animal.extra_cull_margin=.24
		model.append(animal)
		eyes(animal)
		tint.append(skin)
		templates.append(mesh)

func select(parent,selected):
	for i in model.size():
		if not model[i].get_parent():parent.add_child(model[i])
		model[i].visible=i==selected
	return model[selected]

func vertex(p,uv,fin=false):
	builder.set_uv(uv)
	builder.set_uv2(Vector2(1. if fin else 0.,0.))
	builder.add_vertex(p)
	count+=1

func quad(a,b,c,d):
	for idx in [a,b,c,a,c,d]:builder.add_index(idx)

func sample(values,x):
	for j in range(1,STATIONS.size()):
		if x>STATIONS[j]:continue
		var a=values[maxi(0,j-2)]
		var b=values[j-1]
		var c=values[j]
		var d=values[mini(j+1,STATIONS.size()-1)]
		var t=inverse_lerp(STATIONS[j-1],STATIONS[j],x)
		return cubic_interpolate(b,c,a,d,t)
	return values[-1]

func profile(x,theta):
	var dy=cos(theta)
	var outline=sample(HIGH if dy>=0. else LOW,x)
	var radius=sample(SIDE,x)
	var h=dy*height*.5*outline
	h+=height*(.014-.055*exp(-pow(x/.13,2.)))
	return Vector3(sin(theta)*width*.5*radius,h,length_m*(x-.5))

func body():
	for j in range(RINGS+1):
		var x=.851*j/RINGS
		for n in SIDES:
			var theta=TAU*n/SIDES
			var p=profile(x,theta)
			vertex(p,Vector2(x,.5+.5*cos(theta)))
			if j==0:continue
			var idx=j*SIDES+n
			var next=j*SIDES+(n+1)%SIDES
			quad(idx-SIDES, next-SIDES,next,idx)
	for j in [0,RINGS]:
		var endcap=count
		vertex(Vector3(0.,(-.043 if j==0 else .012)*height,length_m*((-.003 if j==0 else .857)-.5)),Vector2(.0 if j==0 else .86,.47))
		for i in SIDES:
			builder.add_index(endcap)
			builder.add_index(j*SIDES+(i if j==0 else (i+1)%SIDES))
			builder.add_index(j*SIDES+((i+1)%SIDES if j==0 else i))

func appendages():
	# Forked caudal fin, with a flexible peduncle shared by both lobes.
	var forks=[.109,.119,.086,.139,.103,.168][kind]
	for n in 21:
		var u=n/20.
		var s=2.*u-1.
		var base=Vector3(.0,height*(s*.103+.012),length_m*.298)
		var tip=Vector3(.0,length_m*(s*.131+.004),length_m*(.51-forks*(1.-pow(absf(s),1.38))))
		blade(n,u,base,tip,.0)
	var spine=[.46,.42,.467,.381,.31,.399][kind]
	fan(spine,.615,.551,height*.49,0.)
	fan(.608,.73,.751,-height*.325,0.)
	if kind in [3,4,5]:fan(.602,.757,.741,height*.211,0.)
	if kind==2:fan(.734,.782,.788,height*.114,0.)
	if kind==5:
		for i in 4:
			for sign_y in [-1,1]:fan(.745+i*.024,.765+i*.024,.781+i*.024,height*.064*sign_y,0.)
	for side in [-1,1]:
		fan(.229,.307,.446,-height*.196,side*1.831)
		fan(.405,.46,.557,-height*.172,side*2.68)

func fan(start,end,tip,up,side):
	var polar=side if side!=.0 else (.0 if up>0 else PI)
	for i in 12:
		var u=i/11.
		var base=profile(lerpf(start,end,u),polar)*Vector3(.82,.846,1.)
		var edge=base
		var rise=.266+.72*sin(PI*(.084+.808*u))
		edge.z=length_m*(lerpf(tip-.018,end+.074,u)-.5)
		if tip> .74 and absf(up)<height*.15:edge.z=length_m*(lerpf(tip-.015,tip,u)-.5)
		edge.y+=up*rise
		if side!=.0:
			edge.x+=signf(side)*width*.492*rise
			edge.z=length_m*(lerpf(tip,tip-.087,u)-.5)
		blade(i,u,base,edge,.006*signf(side))

func blade(i,u,base,edge,curve):
	for n in 4:
		var v=n/3.
		var p=base.lerp(edge,v)
		p.x+=curve*sin(PI*v)
		vertex(p,Vector2(u,v),true)
		if i>0 and n>0:
			var j=count-1
			quad(j-5,j-4,j,j-1)

func eyes(node):
	var kit=game.k
	for s in [-1.,1.]:
		var p=profile(.099,s*1.19)
		var size=length_m*.044
		for desc in [[1.1,.0,"261e1a",.46],[.89,.17,"e3b95d",.211],[.611,.281,"10151a",.086]]:
			var at=p+Vector3.RIGHT*(size*s*desc[1])
			var dim=Vector3(.471,1.,1.)*size*desc[0]
			kit.part(node,at,dim,kit.uniform(desc[2],.29,desc[3]),"ball")
		var point=p+Vector3(size*s*.41,size*.155,-size*.086)
		kit.part(node,point,Vector3.ONE*size*.126,kit.uniform("f1ffef",.21,.09,.38),"ball")
