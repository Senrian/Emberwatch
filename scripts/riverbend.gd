extends RefCounted
# The intermediate layer between grazed stream edges and the tall forests.
# Independent randomness preserves every previous collision and fishing spot.
enum { ROCK, ALDER, ASPEN, FIR, FERN, SWARM }
const EXTENT=[153.,156.,156.,184.,58.,24.]
var rng=RandomNumberGenerator.new()
var catalog=[]
var bins={}
var tiles=[]
var brush=[]
var count=PackedInt32Array([0,0,0,0,0,0])
var ground
var bank
var cuts
var quality=false

func _init(b):
	ground=b.land
	bank=b
	cuts=b.spine
	quality=b.cheap
	_catalogue()
	rng.seed=127141
	for side in [-1.,1.]:
		_succession(side)
		_waterline(side)
	_emit()
	bins.clear()
	ground=null
	bank=null
	cuts=null

func _catalogue():
	catalog.append(_granite())
	var kit=bank.w.trees.detail.kit
	for i in [9,10,11,3]:
		var part=kit.meshes[i].duplicate()
		var old=part.surface_get_material(0)
		if i>=9:
			var m=bank._wind(preload("res://scripts/riverbend_scrub.gdshader"))
			m.set_shader_parameter("leaves",old.get_shader_parameter("sprig"))
			m.set_shader_parameter("kind",i-9)
			brush.append(m)
			part.surface_set_material(0,m)
		else:
			# The existing bracken responds to the player and rain.
			part.surface_set_material(0,old)
		catalog.append(part)
	catalog.append(preload("res://scripts/riverbend_darter.gd").new().make(bank))

func _granite():
	# Shoulder and crown match around a low, asymmetric slab. The extra
	# ring under the foot keeps a tumbling rock closed on steep cuts.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector3(-.26,.024,-1.),Vector3(.04,.87,-.73),Vector3(-.04,1.,-.18),Vector3(-.036,.97,.184),Vector3(.092,.75,.74),Vector3(.166,.32,.94),Vector3(.191,.002,1.)]
	var n=13
	for row in profile.size():
		var slice=profile[row]
		for k in n:
			var a=(k+.24*sin(row*1.35))*TAU/n
			var v=Vector3(cos(a),0.,sin(a))
			var r=1.+.088*sin(a*3.2)+.062*cos(a*4.8+row*.8)
			var pos=v*slice.y*r+Vector3(slice.x,slice.z,-slice.x*.36)
			pos.y+=slice.y*(.086*sin(a*3.91+row*.8)+.093*pos.x)
			var tilt=Vector3(v.x*v.x*signf(v.x),pow(absf(slice.z),2.44)*signf(slice.z),v.z*v.z*signf(v.z))
			tilt=tilt.lerp(Vector3.UP*signf(slice.z),pow(absf(slice.z),4.))
			st.set_normal(tilt.normalized())
			st.add_vertex(pos)
			if row==0:continue
			var x=(row-1)*n+k
			var y=(row-1)*n+(k+1)%n
			for index in [x,y,x+n,y,y+n,x+n]:st.add_index(index)
	var m=bank._wind(preload("res://scripts/riverbend_stone.gdshader"),true)
	for pair in [["mica","rock_face_03_Diffuse"],["lode","rock_face_03_nor_gl"],["heath","aerial_grass_rock_Diffuse"]]:
		m.set_shader_parameter(pair[0],load("res://assets/north/"+pair[1]+".jpg"))
	brush.append(m)
	st.set_material(m)
	return st.commit()

func _radius(a:float,b:float)->float:return rng.randf_range(a,b)

func _put(j:int,id:int,base:Vector3,x:Vector3,y:Vector3,z:Vector3,data:Color):
	var tile=Vector2i(j/142,id)
	if not bins.has(tile):bins[tile]=[]
	bins[tile].append([Transform3D(Basis(x,y,z),base),data])
	count[id]+=1

func _place(j:int,id:int,p:Vector3,s:Vector3,surface:Vector3,dye:Color,along:Vector3=Vector3.ZERO):
	var b=Basis(Vector3.UP,_radius(.0,TAU))
	if id==ROCK:
		# Run the long axis with the contour, so eroded layers agree.
		var tangent=surface.cross(Vector3.UP)
		if tangent.length_squared()<.013:tangent=along
		if tangent.length_squared()>.001:
			var x=tangent.normalized().rotated(surface,_radius(-.56,.56))
			x=(x-surface*x.dot(surface)).normalized()
			b=Basis(x,surface,x.cross(surface))
		p-=surface*s.y*.421
	else:
		p.y-=minf(.071,s.y*.061)
	_put(j,id,p,b.x*s.x,b.y*s.y,b.z*s.z,dye)

func _blocked(p:Vector3,point:Vector3,w:float)->bool:
	# Preserve the hidden cave, crossing, ranger stations, signed footpaths
	# and the shoulders of the old dirt roads. Never fill a bridge portal.
	if p.y<.28 or point.x<-.46 or point.z<4.1+w:return true
	if absf(p.x+1084.2)<9.8+w and p.z>359.-w and p.z<404.+w:return true
	if bank._reserve(p,point.z,w) or bank._covered(p,.248):return true
	return false

func _succession(side:float):
	for j in range(38,2107,7):
		var idx=j*8
		var along=Vector3(cuts[idx+4],0.,cuts[idx+5])
		var terrace=Vector3(-along.z,0.,along.x)*side
		# Wide colonies on the outside of a bend; sparse tongues of
		# parched grass on exposed ridges between the colonies.
		for band in 3:
			var shift=[_radius(.91,4.47),_radius(4.41,12.8),_radius(11.3,28.6)][band]
			var anchor=bank.river.station(j)+terrace*(cuts[idx+3]+shift)
			var patch=ground.noise.get_noise_2d(anchor.x*5.71,anchor.z*5.71)
			var spine_noise=sin(j*.053+side*1.78)
			if patch+.114*spine_noise<_radius(-.54,.118)+band*.052:continue
			var conifer=anchor.y>103. or j<846 or patch>.237
			var choice=FIR if conifer else (ASPEN if patch>.02 else ALDER)
			var length=_radius(1.51,3.26)+band*1.64
			var height=_radius(.8,1.57)*(.97+band*.27)
			var limit=rng.randi_range(3,8) if band>0 else rng.randi_range(2,6)
			var last=Vector3.INF
			for k in limit:
				var f=float(k)/limit
				var p=anchor+along*_radius(-length,length)+terrace*_radius(-.43*length,.63*length)
				p.y=ground.height(p.x,p.z)
				var field=ground.stream_sample(p.x,p.z)
				if field.x<.74 or field.x>38. or p.y<field.y+.137:continue
				if _blocked(p,field,1.14):continue
				var n=ground.slope(p.x,p.z)
				if n.y<.374:continue
				var winter=smoothstep(112.,173.,p.y)
				var color=Color(.51+.34*sin(.19*j+k*.63+side),winter,rng.randf(),rng.randf())
				if n.y<.728 or rng.randf()<.19:
					var radius=_radius(.34,1.23)
					if n.y<.735:radius*=_radius(1.32,2.48)
					var depth=minf(radius*.44,.384) if n.y>.73 else radius*_radius(.27,.6)
					_place(j,ROCK,p,Vector3(radius,depth,radius*_radius(.49,.89)),n,color,along)
					continue
				if p.distance_squared_to(last)<.59:continue
				var size=height*_radius(.49,1.14)*(1.-.51*f)
				var kind=choice if k%4!=3 else ALDER
				if band==0 and k>0 and p.y<118. and n.y>.829 and rng.randf()<.43:kind=FERN
				if kind==FERN:size=minf(.96,size)
				if kind==FIR and k==0:size*=1.35
				var stretch=Vector3(size,size*_radius(.67,1.24),size*_radius(.81,1.15))
				_place(j,kind,p,stretch,n,color)
				last=p

func _waterline(side:float):
	# Small, broken bars of cobbles wash up in slack water. Search through
	# the surveyed cross-section instead of trusting the nominal width.
	for j in range(62,2110,4):
		var idx=j*8
		if cuts[idx+7]>.61:continue
		var flow=Vector3(cuts[idx+4],0.,cuts[idx+5])
		var terrace=Vector3(-flow.z,0.,flow.x)*side
		var center=bank.river.station(j)
		var low=cuts[idx+3]-2.2
		var high=cuts[idx+3]+1.96
		for k in 4:
			var q=center+terrace*(.5*(low+high))
			if ground.height(q.x,q.z)<q.y:low=(low+high)*.5
			else:high=(low+high)*.5
		var p=center+terrace*low
		var density=.47+.31*sin(.069*j+side*1.84)+.23*cos(.142*j+side)
		if j%12==2 and cuts[idx+7]<.32 and center.y<131. and center.y>.71:
			var eye=p-terrace*_radius(.41,1.41)
			var bed=ground.stream_sample(eye.x,eye.z)
			if bed.y-ground.height(eye.x,eye.z)>.064 and not bank._reserve(eye,bed.z,.27):
				eye.y=bed.y+.16
				_put(j,SWARM,eye,flow,Vector3.UP,flow.cross(Vector3.UP),Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
		if rng.randf()>density+.079:continue
		var span=_radius(.61,1.31)
		var dark=rng.randf()
		for k in rng.randi_range(4,9):
			var point=p+flow*_radius(-1.26,1.26)+terrace*_radius(-.53,1.26)
			point.y=ground.height(point.x,point.z)
			var field=ground.stream_sample(point.x,point.z)
			if absf(point.y-field.y)>.58 or _blocked(point,field,.44):continue
			var slope=ground.slope(point.x,point.z)
			if slope.y<.54:continue
			var radius=_radius(.124,.36)*span
			if k==0:radius*=1.58
			var dye=Color(.81*dark+.19*rng.randf(),.0,rng.randf(),rng.randf())
			_place(j,ROCK,point,Vector3(radius,radius*_radius(.37,.72),radius*_radius(.57,.92)),slope,dye,flow)

func _emit():
	for tile in bins:
		var id=tile.y
		var items=bins[tile]
		var center=bank.river.station(tile.x*142+71)
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=catalog[id]
		batch.instance_count=items.size()
		for i in items.size():
			var tr:Transform3D=items[i][0]
			tr.origin-=center
			batch.set_instance_transform(i,tr)
			batch.set_instance_custom_data(i,items[i][1])
		var cluster=MultiMeshInstance3D.new()
		cluster.multimesh=batch
		cluster.position=center
		cluster.extra_cull_margin=1.81 if id==SWARM else .46
		cluster.visibility_range_end=EXTENT[id]+42.
		cluster.visibility_range_end_margin=4.
		cluster.cast_shadow=0
		bank.root.add_child(cluster)
		tiles.append([cluster,id])
	apply_quality(quality)

func apply_quality(value:bool):
	quality=value
	for e in tiles:e[0].visible=not value or e[1] not in [SWARM,FERN]
	for m in brush:m.set_shader_parameter("economy",value)

func clear_lodge(value:Vector4):
	for m in brush:m.set_shader_parameter("clearing",value)
