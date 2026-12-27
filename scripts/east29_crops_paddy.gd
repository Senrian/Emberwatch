extends RefCounted
# Distant and near geometry share the same crop origins. Only the rice
# panicles close enough for the grains to be resolved use the detail pool.
const GRAIN=[
	preload("res://assets/east29_fields/jingdao.res"),
	preload("res://assets/east29_fields/yangmiao.res"),
	preload("res://assets/east29_fields/panicle.res")
]
const LOTUS=[
	preload("res://assets/garden29/floating_leaf.res"),
	preload("res://assets/garden29/lotus_leaf.res"),
	preload("res://assets/garden29/lotus.res"),
	preload("res://assets/garden29/waterlily.res"),
	preload("res://assets/garden29/bulrush.res")
]
const CHUNK=12
const SLOT=2.28
const MAX_CLOSE=274
var rice=[]
var lily=[]
var sheet=PlaneMesh.new()
var berm
var margins
var water=ShaderMaterial.new()
var clumps={}
var near:MultiMeshInstance3D
var anchor=Vector3.INF
var refresh=.0
var skies=false
var wet=false
var pools={}
var wakes=PackedVector4Array()
var write_cursor=0
var last_wake=-5.
var was_rippling=false
var previous=Vector3.INF
var stride=.0
var left=1.
var plots=0

func _init(g):
	margins=preload("res://scripts/east29_crops_wetlands.gd").new(g)
	for j in GRAIN.size():
		var plant=GRAIN[j].duplicate()
		var material=ShaderMaterial.new()
		material.shader=preload("res://scripts/east29_crops_grain.gdshader")
		material.set_shader_parameter("young",j==1)
		material.set_shader_parameter("micro",j==2)
		g.climate(material,true)
		plant.surface_set_material(0,material)
		rice.append(plant)
	var wetland=ShaderMaterial.new()
	wetland.shader=preload("res://scripts/east29_crops_lotus.gdshader")
	g.climate(wetland)
	for j in LOTUS.size():
		var plant=LOTUS[j].duplicate()
		plant.surface_set_material(0,wetland)
		lily.append(plant)
	berm=preload("res://assets/east29_fields/embankment.res").duplicate()
	var soil=ShaderMaterial.new()
	soil.shader=preload("res://scripts/east29_crops_berm.gdshader")
	soil.set_shader_parameter("dirt",preload("res://assets/north/rocky_trail_02_Diffuse.jpg"))
	soil.set_shader_parameter("grass",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	soil.set_shader_parameter("seam",preload("res://assets/north/rocky_trail_02_nor_gl.jpg"))
	g.climate(soil)
	berm.surface_set_material(0,soil)
	water.shader=preload("res://scripts/east29_crops_water.gdshader")
	water.set_shader_parameter("silt",preload("res://assets/north/rocky_trail_02_Diffuse.jpg"))
	water.set_shader_parameter("bank",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	water.set_shader_parameter("ripple",preload("res://assets/north/snow_02_nor_gl.jpg"))
	g.wood.climates.append(water)
	sheet.size=Vector2.ONE
	sheet.material=water
	wakes.resize(6)

func register_surface(g,plan):
	var s:Vector2=plan.size
	var tr:Transform3D=plan.frame
	var p:Vector3=tr.origin
	var level=plan.opt.get("level",p.y+.125)
	plan["level"]=level
	wet=true
	var bounds=tr.basis.x.abs()*(s.x*.5)+tr.basis.z.abs()*(s.y*.5)
	var first=g.cell(p-bounds)
	var last=g.cell(p+bounds)
	var sample=[tr.affine_inverse(),s*.5,level,plan.id]
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var key=Vector2i(x,z)
			if not pools.has(key):pools[key]=[]
			pools[key].append(sample)

func register_birds(g,plan):
	if plan.opt.get("birds",plan.kind in ["water","lotus"]):
		g.birds.pool(plan.frame,plan.size,plan.level,plan.opt)
	plots+=1

func plot(g,plan):
	register_surface(g,plan)
	var s:Vector2=plan.size
	var tr:Transform3D=plan.frame
	var p:Vector3=tr.origin
	var level=plan.level
	var area=Vector3(p.x,level,p.z)
	var yaw=atan2(tr.basis.z.x,tr.basis.z.z)
	var intensity=.87 if plan.kind=="rice" else (.54 if plan.kind=="seedling" else .0)
	var profile=margins.profile(plan) if plan.opt.get("bund",true) else 0
	var dye=Color(g.rng.randf(),intensity,g.rng.randf(),profile)
	g.center=p
	g.place(sheet,area,yaw,Vector3(s.x,1.,s.y),773.,false,dye)
	if profile>0:margins.border(g,plan,profile,tr,s,level-.125)
	elif plan.opt.get("bund",true):perimeter(g,tr,s,level-.125)
	g.emit("Paddy")
	if plan.kind in ["rice","seedling"]:
		sow(g,plan,level,yaw)
	elif plan.kind=="lotus":
		lotuses(g,plan,tr,s,level)
	else:g.point(plan,tr*Vector3(.0,.0,s.y*.5),"water")
	register_birds(g,plan)

func perimeter(g,tr:Transform3D,s:Vector2,top:float):
	var half=s*.5
	for edge in 2:
		var length=s[edge]
		var pieces=maxi(1,ceili(length/3.43))
		var width=length/pieces
		var axis=tr.basis.x if not edge else tr.basis.z
		var outside=tr.basis.z if not edge else tr.basis.x
		var yaw=atan2(-axis.z,axis.x)
		for sign_dir in [-1.,1.]:
			var root=tr.origin+outside*sign_dir*half[1-edge]
			root.y=top-.026
			for i in pieces:
				var p=root+axis*((i+.5)*width-.5*length)
				var ink=Color(g.rng.randf(),g.rng.randf(),.17,1.)
				g.place(berm,p,yaw,Vector3(width+.071,.264,.886),512.,true,ink)
				if i%3!=0:
					for k in 3:
						var q=p+outside*sign_dir*g.r(.293,.457)+axis*g.r(-.48,.452)*width
						g.plants.tuft(g,q,yaw+g.r(-.81,.73),g.r(.49,.91))

func sow(g,plan,level:float,yaw:float):
	var s:Vector2=plan.size
	var tr:Transform3D=plan.frame
	var young=plan.kind=="seedling"
	var nx=maxi(1,roundi((s.x-.86)/SLOT))
	var nz=maxi(1,roundi((s.y-.86)/SLOT))
	var dx=maxf(.13,(s.x-.86)/nx)
	var dz=maxf(.13,(s.y-.86)/nz)
	var age=clampf(plan.opt.get("age",g.r(.24,.91)),.0,1.)
	var growth=clampf(plan.opt.get("height",1.),.74,1.36)
	var shape=rice[1 if young else 0]
	var label="Seedlings" if young else "GoldRice"
	var sites={}
	for cell in [Vector2i(nx/2,nz-1),Vector2i(0,nz/2),Vector2i(nx-1,nz/2),Vector2i(nx/2,0),Vector2i(nx/2,nz/2)]:
		if sites.has(cell):continue
		var site=tr*Vector3((cell.x+.5-nx*.5)*dx,.0,(cell.y+.5-nz*.5)*dz)
		site.y=level-.027
		if not g.free_at(site,.86):continue
		sites[cell]=g.point(plan,site,plan.kind)
	for u in range(0,nx,CHUNK):
		for v in range(0,nz,CHUNK):
			var x_end=mini(u+CHUNK,nx)
			var z_end=mini(v+CHUNK,nz)
			g.center=tr*Vector3((u+x_end-nx)*dx*.5,.0,(v+z_end-nz)*dz*.5)
			for i in range(u,x_end):
				for j in range(v,z_end):
					var p=tr*Vector3((i+.5-nx*.5)*dx,.0,(j+.5-nz*.5)*dz)
					p.y=level-.027
					if not g.free_at(p,.86):continue
					var turn=yaw+PI*((i+j)%2)
					var scale=Vector3(dx/SLOT,growth,dz/SLOT)
					var basis=Basis(Vector3.UP,turn).scaled_local(scale)
					var patch=Transform3D(basis,p)
					var maturity=sin(.146*p.x+.173*p.z)+sin(.319*p.z-.431*p.x)
					var tint=Color(g.rng.randf(),clampf(age+.086*maturity,.0,1.),.47+.147*maturity,g.r(.16,.78))
					var spin=(i+j)%2
					if i==0:tint.a+=1<<spin
					if i==nx-1:tint.a+=2>>spin
					if j==0:tint.a+=4<<spin
					if j==nz-1:tint.a+=8>>spin
					g.submit(shape,patch,698.,false,tint)
					var site=sites.get(Vector2i(i,j),-1)
					var extra=null
					if not young:
						var key=g.cell(p)
						if not clumps.has(key):clumps[key]=[[],[]]
						var bunch=clumps[key]
						bunch[0].append(patch)
						bunch[1].append(tint)
						if site>=0:extra=[bunch[1],bunch[1].size()-1]
					if site>=0:g.bind_crop(plan,site,shape,extra)
			g.emit(label)

func lotuses(g,plan,tr:Transform3D,s:Vector2,level:float):
	# Reserve a few genuine blossoms in shallow water within arm's reach
	# of the banks. The scatter pass leaves room for those stems.
	var points=[]
	for outside in [Vector2(.0,1.),Vector2(-1.,.0),Vector2(1.,.0),Vector2(.0,-1.)]:
		var delta=(s*.5-Vector2.ONE*.951)*outside
		var p=tr*Vector3(delta.x,.0,delta.y)
		p.y=level+.007
		if not g.free_at(p,.29):continue
		var clear=true
		for old in points:
			if p.distance_squared_to(old)<1.69:clear=false
		if not clear:continue
		points.append(p)
		var index=g.point(plan,p,"lotus")
		for k in 3:
			var offset=Vector3.RIGHT.rotated(Vector3.UP,2.4*k)*.183
			var hue=Color(g.rng.randf(),g.rng.randf(),g.rng.randf(),.0)
			g.place(lily[2],p+offset,k*1.63,Vector3.ONE*g.r(.84,1.26),137.,false,hue)
			g.bind_crop(plan,index,lily[2])
	g.emit("PickLotus")
	var cells=Vector2i(maxi(1,ceili(s.x/12.)),maxi(1,ceili(s.y/12.)))
	var extent=Vector2(s.x/cells.x,s.y/cells.y)
	for x in cells.x:
		for z in cells.y:
			var a=Vector2((x+.5)*extent.x-s.x*.5,(z+.5)*extent.y-s.y*.5)
			g.center=tr*Vector3(a.x,.0,a.y)
			for j in int(extent.x*extent.y*1.53):
				var local=a+extent*Vector2(g.r(-.5,.5),g.r(-.5,.5))
				var d=s*.5-local.abs()
				var side=minf(d.x,d.y)
				if side<.41:continue
				var p=tr*Vector3(local.x,.0,local.y)
				if not g.free_at(p,.26):continue
				var crowd=sin(.56*p.x+.136*p.z)*cos(.78*p.z-.076*p.x)
				if crowd<g.r(-.69,.08):continue
				var choice=1 if j%3 else 0
				if j%11==0:choice=2
				elif j%13==1:choice=3
				if side<1.3 and j%3:choice=4
				var open=true
				for stem in points:
					if stem.distance_squared_to(p)<.33:open=false
				if not open:continue
				var gain=g.r(.74,1.21)
				var dye=Color(g.rng.randf(),g.rng.randf(),g.rng.randf(),.83 if choice==4 else .0)
				p.y=level+g.r(.007,.019) if choice!=4 else level-.144
				g.place(lily[choice],p,g.r(-PI,PI),Vector3(gain,gain*g.r(.61,1.29),gain),137.,choice==4,dye)
			g.emit("Lotus")

func seal(g):
	margins.reflections(g,water)
	if clumps.is_empty() or near:return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=rice[2]
	mm.instance_count=MAX_CLOSE
	mm.visible_instance_count=0
	mm.custom_aabb=AABB(Vector3(-22.,-17.,-22.),Vector3(44.,34.,44.))
	near=MultiMeshInstance3D.new()
	near.name="Panicles"
	near.multimesh=mm
	near.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near.visibility_range_end=41.
	g.root.add_child(near)

func surface_at(g,p:Vector3)->int:
	var key=g.cell(p)
	if not pools.has(key):return -1
	for sample in pools[key]:
		var q=sample[0]*p
		if absf(q.x)<sample[1].x and absf(q.z)<sample[1].y:return sample[3]
	return -1

func ripple(g,p:Vector3,amplitude:float):
	wakes[write_cursor]=Vector4(p.x,p.z,g.elapsed,amplitude)
	write_cursor=(write_cursor+1)%wakes.size()
	water.set_shader_parameter("wakes",wakes)
	last_wake=g.elapsed

func _footsteps(g,p:Vector3):
	var delta=p-previous
	delta.y=.0
	previous=p
	if delta.length_squared()>16. or delta.length_squared()<.000003:
		stride=.0
		return
	stride+=delta.length()
	if stride<.663:return
	var index=surface_at(g,p)
	if index>=0 and absf(g.plots[index].level-p.y)<.53:
		var shift=delta.normalized().cross(Vector3.UP)*left*.133
		ripple(g,p+shift,clampf(.761+delta.length()*1.39,.71,1.47))
		left=-left
	stride=.0

func stop():
	anchor=Vector3.INF
	previous=Vector3.INF
	stride=.0
	last_wake=-5.
	wakes.fill(Vector4.ZERO)
	water.set_shader_parameter("rippling",false)
	was_rippling=false
	if near:near.multimesh.visible_instance_count=0

func step(g,p:Vector3,dt:float):
	if not wet:return
	refresh-=dt
	if refresh<=.0:
		refresh=.276
		var ocean=g.w.land.get("ocean")
		if ocean and ocean is ShaderMaterial:
			if not skies and ocean.get_shader_parameter("noon"):
				for key in ["noon","dusk","stars"]:
					water.set_shader_parameter(key,ocean.get_shader_parameter(key))
				skies=true
				water.set_shader_parameter("skies",true)
			for key in ["sky_tint","phases","cloud","solar","sky_power","rain"]:
				var value=ocean.get_shader_parameter(key)
				if value!=null:water.set_shader_parameter(key,value)
	_footsteps(g,p)
	var active=g.elapsed-last_wake<2.43
	if active:water.set_shader_parameter("wave_clock",g.elapsed)
	if active!=was_rippling:
		was_rippling=active
		water.set_shader_parameter("rippling",active)
	if not near or anchor.distance_squared_to(p)<1.96:return
	anchor=p
	var mm=near.multimesh
	near.position=p
	var key=g.cell(p)
	var reach=14.1 if g.fast else 17.7
	var shown=0
	for x in range(key.x-1,key.x+2):
		for z in range(key.y-1,key.y+2):
			var k=Vector2i(x,z)
			if not clumps.has(k):continue
			var tile=clumps[k]
			for j in tile[0].size():
				var tr:Transform3D=tile[0][j]
				if p.distance_squared_to(tr.origin)>reach*reach:continue
				if shown>=MAX_CLOSE:break
				tr.origin-=p
				mm.set_instance_transform(shown,tr)
				mm.set_instance_custom_data(shown,tile[1][j])
				shown+=1
	mm.visible_instance_count=shown
