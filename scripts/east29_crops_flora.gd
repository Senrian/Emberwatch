extends RefCounted
const Herb=preload("res://scripts/understory_meshes.gd")
const TREE={
	"coconut":[preload("res://assets/east29_fields/coconut0.res"),0,527.,.217,4.5],
	"coast_palm":[preload("res://assets/east29_fields/coconut1.res"),0,536.,.199,4.7],
	"banana":[preload("res://assets/east29_fields/banana.res"),1,234.,.191,2.1],
	"bamboo":[preload("res://assets/east29_fields/bamboo.res"),2,286.,.377,5.],
	"banyan":[preload("res://assets/east29_fields/banyan.res"),3,496.,.782,4.4],
	"willow":[preload("res://assets/east29_fields/willow.res"),4,356.,.281,3.2],
	"cedar":[preload("res://assets/east29_fields/dawnredwood.res"),5,597.,.271,5.2],
	"mandarin":[preload("res://assets/east29_fields/mandarin.res"),6,207.,.104,1.63]
}
const SPACE={"willow":7.68,"cedar":5.37,"camphor":8.3,"bamboo":2.47,"banyan":13.6,"coconut":7.71,"banana":3.61,"tropical":7.18,"reef":4.46,"levee":3.44}
const SKYLAYER={"camphor":1,"cedar":4,"willow":5,"bamboo":6,"banyan":7,"coconut":8,"coast_palm":9,"banana":10}
var trees={}
var horizon:Mesh
var canopy=[]
var western={}
var last_tree:Mesh
var grass:Mesh
var verge:Mesh
var shells=[]
var reef:Mesh

func _init(g):
	for key in TREE:
		var spec=TREE[key]
		var mesh=spec[0].duplicate()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/east29_crops_grove.gdshader")
		mat.set_shader_parameter("bark",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
		mat.set_shader_parameter("seams",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
		mat.set_shader_parameter("moss",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
		var east=g.w.land.get("east")
		if east and east.get("texture"):
			mat.set_shader_parameter("fitted",true)
			mat.set_shader_parameter("elevation",east.texture)
		mat.set_shader_parameter("habit",spec[1])
		mat.set_shader_parameter("reach",spec[2])
		g.climate(mat)
		mesh.surface_set_material(0,mat)
		trees[key]=mesh
	if g.wood.get("crowns") and g.wood.crowns.size()>1:
		var camphor=g.wood.crowns[1].duplicate()
		for j in 2:
			var mat=camphor.surface_get_material(j).duplicate()
			mat.set_shader_parameter("fixed_tree",true)
			if j==1:
				mat.set_shader_parameter("base_tint",Color("648344"))
				mat.set_shader_parameter("burnished",Color("8d9f53"))
			g.climate(mat)
			camphor.surface_set_material(j,mat)
		trees.camphor=camphor
	if g.wood.detail.kit.get("meshes") and g.wood.detail.kit.meshes.size()>Herb.SEDGE:
		grass=preload("res://assets/garden29/edge_sedge.res").duplicate()
		grass.surface_set_material(0,g.wood.detail.kit.meshes[Herb.SEDGE].surface_get_material(0))
	var edges=ShaderMaterial.new()
	edges.shader=preload("res://scripts/east29_crops_cover.gdshader")
	edges.set_shader_parameter("reach",69.)
	g.climate(edges,true)
	verge=preload("res://assets/east29_fields/foxtail.res").duplicate()
	verge.surface_set_material(0,edges)
	var wet=ShaderMaterial.new()
	wet.shader=preload("res://scripts/east29_crops_reef.gdshader")
	wet.set_shader_parameter("beach",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	wet.set_shader_parameter("relief",preload("res://assets/shoreline/low_tide_rocks_nor_gl.jpg"))
	wet.set_shader_parameter("coral",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	g.climate(wet)
	reef=preload("res://assets/garden29/shoal0.res").duplicate()
	reef.surface_set_material(0,wet)
	var nacre=ShaderMaterial.new()
	nacre.shader=preload("res://scripts/garden29_nacre.gdshader")
	for source in [preload("res://assets/garden29/scallop.res"),preload("res://assets/garden29/mussels.res")]:
		var shell=source.duplicate()
		shell.surface_set_material(0,nacre)
		shells.append(shell)

func tuft(g,foot:Vector3,yaw:float,size:float,ground:bool=false):
	if not g.free_at(foot,.09):return
	if ground:foot.y=g.w.height(foot.x,foot.z)
	foot.y-=.018
	var tint=Color(g.rng.randf(),.0,g.rng.randf(),1.)
	if tint.r<.633:
		g.place(verge,foot,yaw,Vector3(1.36,g.r(.69,1.31),1.36)*size,82.,false,Color(tint.r,tint.b,.11,1.))
	elif grass:
		g.place(grass,foot,yaw,Vector3(2.21,g.r(1.86,3.77),2.21)*size,93.,false,tint)
	else:
		g.place(g.water.lily[4],foot,yaw,Vector3.ONE*.19*size,73.,false,tint)

func tree(g,key:String,p:Vector3,angle:float,scale:float,opt:Dictionary)->bool:
	if western.has(key) and p.x<.0 and p.z>=4096.:
		return _coast_tree(g,western[key],p,angle,scale,opt)
	if not trees.has(key):key="banyan" if key=="camphor" else "cedar"
	if key=="coconut" and g.rng.randf()<.41:key="coast_palm"
	var info=TREE[key] if key!="camphor" else [null,0,409.,.264,4.47]
	var pad=scale*(info[3]+.69)
	if not g.free_at(p,pad,opt.get("road",.0)):return false
	var t=g.surface(p)
	if t.y< -7.63 or t.x*t.x+t.z*t.z>.584:return false
	p.y=t.y
	var age=g.r(.16,.87)
	var autumn=opt.get("autumn",g.r(.07,.611))
	var hue=Color(age,autumn,g.rng.randf(),1.)
	var rise=scale*g.r(.91,1.086)
	var size=Vector3(scale,rise,scale)
	if key=="camphor":
		size.y*=.612
		size.x*=1.25
		size.z*=1.25
	var root=p-Vector3.UP*(.134 if key=="camphor" else .032)
	if key in ["willow","cedar"]:g.reflected_tree(root,size,key)
	if horizon and SKYLAYER.has(key):
		var index=SKYLAYER[key]
		var reach=maxf(514.,info[2]*1.33)
		var layer=index+16 if p.x<.0 and index<5 else index
		var distant=Color(float(layer),age,fposmod(angle/TAU,1.),reach/2204.)
		last_tree=canopy[index]
		g.place(last_tree,root,angle,size,149.,true,hue)
		g.place(horizon,root,angle,size,reach+39.,false,distant)
	else:
		last_tree=trees[key]
		g.place(last_tree,root,angle,size,info[2]+37.,true,hue)
	if opt.get("solid",true):
		g.trunk(p,info[3]*scale,info[4]*rise)
	return true

func _coast_tree(g,spec:Array,p:Vector3,angle:float,scale:float,opt:Dictionary)->bool:
	if not horizon or not g.free_at(p,scale*(spec[2]+.67),opt.get("road",.0)):return false
	var slope=g.surface(p)
	if slope.y< -7.61 or slope.x*slope.x+slope.z*slope.z>.563:return false
	p.y=slope.y
	var base=p-Vector3.UP*.072
	var seed=g.r(.137,.917)
	var size=Vector3(scale,scale*g.r(.919,1.091),scale)
	last_tree=spec[0]
	g.place(last_tree,base,angle,size,148.,true,Color(seed,g.r(.0,.681),g.r(.0,.97),1.))
	g.place(horizon,base,angle,size,819.,false,Color(float(spec[1]),seed,fposmod(angle/TAU,1.),.353))
	if opt.get("solid",true):g.trunk(p,spec[2]*scale,spec[3]*size.y)
	return true

func plot(g,plan):
	var key=plan.kind
	var opt=plan.opt
	var s:Vector2=plan.size
	var gap=maxf(.81,opt.get("spacing",SPACE.get(key,6.)))
	var dx=maxi(1,roundi(s.x/gap))
	var dz=maxi(1,roundi(s.y/gap))
	var stride=s/Vector2(dx,dz)
	var angle=opt.get("yaw",g.r(-PI,PI))
	for i in dx:
		for j in dz:
			var x=(i+.5-dx*.5+g.r(-.28,.28))*stride.x
			var z=(j+.5-dz*.5+g.r(-.28,.28))*stride.y
			if dx<=1:x=.0
			if dz<=1:z=.0
			var p=plan.frame*Vector3(x,.0,z)
			var scale=opt.get("scale",1.)*g.r(.771,1.136)
			var kind=key
			if key=="tropical":kind=["coconut","banana","coconut","banyan"][(2*i+j)%4]
			if tree(g,kind,p,angle+g.r(-1.17,1.19),scale,opt):
				p.y=g.w.height(p.x,p.z)
				if key in ["coconut","banana"]:
					var point=g.point(plan,p,kind)
					g.bind_crop(plan,point,last_tree)
				else:plan.points.append(p)
				for k in 3:tuft(g,p+Vector3.RIGHT.rotated(Vector3.UP,k*2.4)*g.r(.51,1.24),angle,.87,true)

func bank(g,kind:String,path:PackedVector3Array,width:float,opt:Dictionary):
	var step=maxf(.83,opt.get("spacing",SPACE.get(kind,5.77)))
	var distance=.0
	var target=step*.5
	var batch=.0
	var j=0
	g.center=path[0]
	g.center.y=g.w.height(g.center.x,g.center.z)
	for i in range(path.size()-1):
		var a=path[i]
		var b=path[i+1]
		a.y=.0
		b.y=.0
		var length=a.distance_to(b)
		if length<.013:continue
		var along=(b-a)/length
		var side=along.cross(Vector3.UP)
		var yaw=atan2(-along.z,along.x)
		var count=maxi(1,ceili(length/3.84))
		var start=a
		if kind=="levee":
			for k in count:
				var end=a.lerp(b,(k+1.)/count)
				levee(g,start,end,width,yaw,opt)
				start=end
				if start.distance_squared_to(Vector3(g.center.x,.0,g.center.z))>5184.:
					g.emit("Levee")
					g.center=end
					g.center.y=g.w.height(end.x,end.z)
		while target<distance+length:
			var p=a+along*(target-distance)
			p.y=g.w.height(p.x,p.z)
			if target-batch>72. and kind!="levee":
				g.emit("Bank_"+kind)
				g.center=p
				batch=target
			if kind=="reef":
				beach(g,p,yaw,width,along,side,opt)
			elif kind!="levee":
				var key=kind
				if kind=="tropical":key=["coconut","coconut","banana","coconut","banyan","banana"][j%6]
				var scale=opt.get("scale",1.)*g.r(.839,1.107)
				var spin=yaw+g.r(-PI,PI)
				if key=="coconut":spin=yaw+opt.get("lean",PI*.5)+g.r(-.457,.67)
				tree(g,key,p+side*g.r(-.18,.18)*width,spin,scale,opt)
			if kind!="levee":
				var clumps=6 if kind!="reef" else 3
				for k in clumps:
					var q=p+along*g.r(-.438,.438)*step+side*g.r(-.41,.41)*width
					q.y=g.w.height(q.x,q.z)
					if q.y< -8.16:continue
					if kind=="willow" and q.y< -6. and k%2:
						g.place(g.water.lily[4],q,yaw,Vector3.ONE*g.r(.47,.916),103.,true,Color(.59,g.rng.randf(),.79,1.))
					else:tuft(g,q,g.r(-PI,PI),g.r(.62,1.143))
			target+=step
			j+=1
		distance+=length

func levee(g,a:Vector3,b:Vector3,width:float,yaw:float,opt:Dictionary):
	var p=a.lerp(b,.5)
	p.y=g.w.height(p.x,p.z)
	var len_m=a.distance_to(b)
	var delta=g.w.height(b.x,b.z)-g.w.height(a.x,a.z)
	var grade=(b-a)*delta/(len_m*len_m)
	if not g.free_at(p,.517):return
	var rise=clampf(opt.get("height",.18),.068,.253)
	var color=Color(g.r(.24,.71),g.rng.randf(),.0,1.)
	g.place(g.water.berm,p,yaw,Vector3(len_m+.056,rise,width),426.,true,color,grade)
	for side in [-1.,1.]:
		for k in 3:
			var q=p+Vector3(g.r(-.439,.431)*len_m,.0,g.r(.34,.47)*width*side).rotated(Vector3.UP,yaw)
			tuft(g,q,yaw+g.r(-.37,.29),g.r(.71,1.03),true)

func beach(g,p:Vector3,yaw:float,width:float,along:Vector3,side:Vector3,opt:Dictionary):
	if not g.free_at(p,.91) or p.y< -8.52 or p.y>2.4:return
	var scale=clampf(width*.284,.38,1.13)*g.r(.546,1.081)
	var h=minf(.53,scale*g.r(.61,.93))
	var dye=Color(g.r(.17,.81),g.rng.randf(),g.rng.randf(),1.)
	var t=g.surface(p)
	if t.x*t.x+t.z*t.z<.81:
		g.place(reef,p-Vector3.UP*(h*.39),yaw,Vector3(scale,h,scale),281.,true,dye,t)
	for j in 13:
		var q=p+along*g.r(-2.57,2.71)+side*width*g.r(-.56,.53)
		var s=g.surface(q)
		if s.y< -8.36 or s.y>-.51:continue
		q.y=s.y-.007
		g.place(shells[j%2],q,g.r(-PI,PI),Vector3.ONE*g.r(.43,1.23),54.,false,Color.WHITE,s)
