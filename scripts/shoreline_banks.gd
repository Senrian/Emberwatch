extends RefCounted

# March the surveyed coast at y = -8. Occupy the water's edge in groups,
# not a uniform border. No terrain edits or changes to the collision grid.
const DIR="res://assets/north/"
const PLAIN=-8.
const SIDE=2049
const STEP=4.
const TILE=112.
const RUSH=0
const REED=1
const DRY=2
const LILY=3
const SHINGLE=4
const COBBLE=5
const LOG=6
const STONE=7
const RANGE=[101.,151.,122.,78.,83.,191.,171.,266.]
const DOCKS=[Vector2(1280,209),Vector2(1120,620),Vector2(-540,1251),Vector2(-1120,1877),Vector2(1380,1840)]

var land
var site=Node3D.new()
var noise=FastNoiseLite.new()
var rng=RandomNumberGenerator.new()
var plants=ShaderMaterial.new()
var cliff=ShaderMaterial.new()
var spray=ShaderMaterial.new()
var spume:MultiMeshInstance3D
var stones=ShaderMaterial.new()
var meshes=[]
var bins={}
var lod_layers=[]
var fast=false

func _init(survey):
	land=survey
	site.name="Intertidal"
	land.root.add_child(site)
	rng.seed=19273
	noise.seed=43911
	noise.frequency=.061
	noise.fractal_octaves=3
	plants.shader=preload("res://scripts/shoreline_marsh.gdshader")
	plants.set_shader_parameter("pattern",load("res://assets/shoreline/eddies.res"))
	stones.shader=preload("res://scripts/shoreline_shingle.gdshader")
	stones.set_shader_parameter("gravel",load(DIR+"rock_face_03_Diffuse.jpg"))
	stones.set_shader_parameter("seams",load(DIR+"rocky_trail_02_Diffuse.jpg"))
	stones.set_shader_parameter("grit",load(DIR+"rock_face_03_nor_gl.jpg"))
	var form=preload("res://scripts/shoreline_forms.gd").new()
	meshes=[form.sedge(0),form.sedge(1),form.sedge(2),form.lily(),form.stones(false),form.stones(true)]
	for asset in ["dead_tree_trunk","boulder_01"]:
		var scene=load(DIR+asset+".glb").instantiate()
		var mesh=scene.find_children("*","MeshInstance3D",true,false)[0].mesh
		meshes.append(mesh)
		scene.free()
	_survey()
	_flush()
	_headland()
	_spray()
	_detail(land.g.fast)

func _detail(low):
	fast=low
	var detail=.746 if low else 1.
	plants.set_shader_parameter("detail",detail)
	stones.set_shader_parameter("detail",detail)
	for pair in lod_layers:
		var cell=pair[0]
		var kind=pair[2]
		cell.visibility_range_end=pair[1]*detail+TILE*.69
		if kind<=COBBLE:
			cell.multimesh.visible_instance_count=ceili(cell.multimesh.instance_count*.5) if low else -1
			if kind not in [LILY,SHINGLE]:
				cell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func step(clock,wet,storm,low):
	if fast!=low:_detail(low)
	cliff.set_shader_parameter("wave_clock",clock)
	cliff.set_shader_parameter("wetness",wet)
	var d=land.g.cam.global_position.distance_squared_to(Vector3(1575.,-8.,1000.))
	var visible=d<72000. and not low
	if spume.visible!=visible:spume.visible=visible
	if visible:
		spray.set_shader_parameter("wave_clock",clock)
		spray.set_shader_parameter("storm",storm)
		var light=land.g.city.sun.light_color.srgb_to_linear()
		var hue=Vector3(light.r,light.g,light.b)*(.21+.36*land.g.city.sun.light_energy)
		spray.set_shader_parameter("color",hue+Vector3(.044,.079,.116))
	plants.set_shader_parameter("wave_clock",clock)
	plants.set_shader_parameter("rain",wet)
	plants.set_shader_parameter("storm",storm)
	stones.set_shader_parameter("wave_clock",clock)
	stones.set_shader_parameter("rain",wet)

# PlaneMesh makes its diagonal between (1,0) and (0,1). Using the exact
# triangle keeps small fragments grounded even on convex banks.
func _bed(x:float,z:float)->float:
	var u=x*.25+1024.
	var v=z*.25+1024.
	var i=int(u)+int(v)*SIDE
	var data:PackedFloat32Array=land.data
	u-=floorf(u)
	v-=floorf(v)
	if u+v<1.:
		return data[i]*(1.-u-v)+data[i+1]*u+data[i+SIDE]*v
	return data[i+SIDE+1]*(u+v-1.)+data[i+1]*(1.-v)+data[i+SIDE]*(1.-u)

func _free(x:float,z:float,extra=0.)->bool:
	for q in DOCKS:
		if absf(x-q.x)<3.85+extra and z>q.y-64. and z<q.y+12.:return false
	return true

func _r(lo:float,hi:float)->float:
	return rng.randf_range(lo,hi)

func _survey():
	var data:PackedFloat32Array=land.data
	for iz in range(497,1552):
		var row=iz*SIDE
		for ix in range(497,1552):
			var i=ix+row
			var h=data[i]
			if h< -22. or h>7.:continue
			var right=data[i+1]
			var bottom=data[i+SIDE]
			if (h<PLAIN)!=(right<PLAIN):
				_grow((ix-1024+(PLAIN-h)/(right-h))*STEP,(iz-1024)*STEP)
			if (h<PLAIN)!=(bottom<PLAIN):
				_grow((ix-1024)*STEP,(iz-1024+(PLAIN-h)/(bottom-h))*STEP)

func _grow(x:float,z:float):
	var norm:Vector3=land.slope(x,z)
	var grade=sqrt(maxf(.0,1.-norm.y*norm.y))/maxf(.01,norm.y)
	if grade<.024 or grade>1.97:return
	var inland=-Vector2(norm.x,norm.z).normalized()
	var along=Vector2(inland.y,-inland.x)
	var lake=z<798. and z> -700.
	var port=absf(x-1280.)<93. and absf(z-188.)<80.
	var headland=absf(x-1580.)<112. and absf(z-1001.)<64.
	var rich=port or headland
	var edge=Vector2(x,z)+along*_r(-.72,.72)
	var cover=clampf(noise.get_noise_2d(x,z)+.413,.0,1.)
	var pebble=clampf(noise.get_noise_2d(z,-x)-cover*.31+.51,.05,1.)
	var width=clampf(2.72/grade,1.37,11.)
	var n=int(pebble*(9. if rich else 6.)+_r(.33,1.65))
	for j in n:
		var u=_r(-.9,width*.89) if rng.randf()<.51 else _r(-.94,.86)
		var pos=edge+along*_r(-2.2,2.2)+inland*u
		var kind=COBBLE if rng.randf()<.34+grade*.144 else SHINGLE
		var span=.98 if kind==COBBLE else 1.18
		_scatter(kind,pos,_r(.49,1.29)*span)
	if rng.randf()<.3*pebble+(.18 if rich else .026):
		var pos=edge+along*_r(-1.6,1.6)+inland*_r(-.26,width*.77)
		_scatter(STONE,pos,_r(.42,1.18 if grade>.72 else .87))
	if grade<.93 and rng.randf()<(.168 if rich else .086):
		_log(edge,inland,along,grade)
	var state=rng.state
	_drift(edge,inland,along,cover,pebble,width,lake,rich,grade)
	rng.state=state
	if grade>1.05 or (not lake and grade>.66):return
	var count=int(cover*14.+_r(.0,1.99)) if lake else int(cover*6.7)
	if port:count+=5
	for j in count:
		var tip=j<float(count)*.45
		var dist=_r(-.37,.97) if tip else _r(.67,width)
		var p=edge+along*_r(-1.94,1.94)+inland*dist
		var kind
		if lake and tip and cover>.23 and rng.randf()<.69:
			kind=REED
		elif not lake or dist>width*.57 or rng.randf()<.23:
			kind=DRY
		else:kind=RUSH
		_scatter(kind,p,_r(.49,1.27)*(1. if lake else .86))
	if lake and grade<.56 and cover>.38 and rng.randf()<.34:
		for j in rng.randi_range(1,3):
			var p=edge+along*_r(-1.28,1.28)-inland*_r(1.14,3.3)
			_scatter(LILY,p,_r(.48,1.13))

func _log(edge:Vector2,inland:Vector2,along:Vector2,grade:float):
	var mid=edge+inland*_r(.07,minf(2.4,1.6/grade))
	if not _free(mid.x,mid.y,2.):return
	var dir=along.rotated(_r(-.31,.31))
	var scale=_r(.48,1.31)
	var half=dir*1.47*scale
	var a=mid-half
	var b=mid+half
	var h0=_bed(a.x,a.y)
	var h1=_bed(b.x,b.y)
	var center=_bed(mid.x,mid.y)
	if minf(h1,h0)< -8.21 or maxf(h0,h1)> -4.62 or absf(center-(h1+h0)*.5)>.091:return
	var axis=Vector3(half.x*2.,h1-h0,half.y*2.).normalized()
	if rng.randf()<.5:axis=-axis
	var side=axis.cross(Vector3.UP).normalized()
	var base=Basis(axis,side.cross(axis),side).rotated(axis,_r(-.47,.47))
	var p=Vector3(mid.x,minf((h1+h0)*.5,center)-.052*scale,mid.y)
	var width=_r(.61,1.14)
	_record(LOG,p,base.scaled_local(Vector3(scale,width,width)))

func _scatter(kind:int,offset:Vector2,scale:float):
	var x=offset.x
	var z=offset.y
	var y=_bed(x,z)
	if y> -4.49 or not _free(x,z):return
	if kind==LILY:
		if y> -8.42 or y< -9.5:return
		_record(kind,Vector3(x,PLAIN,z),Basis(Vector3.UP,_r(.0,TAU)).scaled_local(Vector3.ONE*scale))
		return
	if kind<SHINGLE:
		if y< -8.32 or (kind==DRY and y< -7.86):return
		var size=Vector3(_r(.78,1.44),1.,_r(.76,1.14))*scale
		_record(kind,Vector3(x,y-.086*scale,z),Basis(Vector3.UP,_r(.0,TAU)).scaled_local(size))
		return
	if y<(-8.43 if kind==STONE else -9.16):return
	var n:Vector3=land.slope(x,z)
	var right=Vector3.UP.cross(n).normalized()
	if right.length_squared()<.5:return
	var basis=Basis(right,n,right.cross(n)).rotated(n,_r(-.77,.77))
	if rng.randf()<.5:basis=basis.rotated(n,PI)
	var size=Vector3(_r(.83,1.41),_r(.68,1.),_r(.74,1.14))*scale
	var sink=(.229 if kind==STONE else (.066 if kind==COBBLE else .016))
	_record(kind,Vector3(x,y-sink*scale,z),basis.scaled_local(size))

func _record(kind:int,p:Vector3,basis:Basis):
	var key=Vector3i(floori(p.x/TILE),kind,floori(p.z/TILE))
	var origin=Vector3((key.x+.5)*TILE,PLAIN,(key.z+.5)*TILE)
	if not bins.has(key):bins[key]=[]
	bins[key].append(Transform3D(basis,p-origin))

func _flush():
	for key in bins:
		var kind=key.y
		var group=bins[key]
		var mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_custom_data=true
		mesh.mesh=meshes[kind]
		mesh.instance_count=group.size()
		var half=ceili(group.size()*.5)
		for i in group.size():
			# Retain alternating stems when density drops, avoiding a hard line across a tile.
			var slot=i/2+half*(i%2)
			mesh.set_instance_transform(slot,group[i])
			mesh.set_instance_custom_data(slot,Color(rng.randf(),rng.randf(),rng.randf(),RANGE[kind]/256.))
		var cell=MultiMeshInstance3D.new()
		cell.position=Vector3((key.x+.5)*TILE,PLAIN,(key.z+.5)*TILE)
		cell.multimesh=mesh
		cell.extra_cull_margin=.61
		if kind<SHINGLE:cell.material_override=plants
		elif kind<=COBBLE:cell.material_override=stones
		if kind in [LILY,SHINGLE]:cell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lod_layers.append([cell,RANGE[kind],kind])
		site.add_child(cell)
	bins.clear()

func _headland():
	# Fracture beds follow the same survey beneath the lighthouse at site 5.
	cliff.shader=preload("res://scripts/shoreline_cape.gdshader")
	cliff.set_shader_parameter("beds",load(DIR+"cliff_side_Diffuse.jpg"))
	cliff.set_shader_parameter("face",load(DIR+"rock_face_03_Diffuse.jpg"))
	cliff.set_shader_parameter("scree",load(DIR+"aerial_rocks_02_Diffuse.jpg"))
	cliff.set_shader_parameter("bed_normal",load(DIR+"cliff_side_nor_gl.jpg"))
	cliff.set_shader_parameter("face_normal",load(DIR+"rock_face_03_nor_gl.jpg"))
	var slope=MeshInstance3D.new()
	slope.mesh=load("res://assets/shoreline/cape.res")
	slope.material_override=cliff
	slope.visibility_range_end=1870.
	site.add_child(slope)

	var body=StaticBody3D.new()
	var collider=CollisionShape3D.new()
	collider.shape=load("res://assets/shoreline/cape_shape.res")
	body.add_child(collider)
	site.add_child(body)

# Low, dense islands in the lee of the shore, separated by open landing places.
# Tighter scatter at the lake ports keeps the stems out of the working decks.
func _drift(edge:Vector2,inland:Vector2,along:Vector2,cover:float,pebble:float,width:float,lake:bool,rich:bool,grade:float):
	if pebble>.28 and grade<1.2 and (rich or rng.randf()<.57):
		var patch=edge+inland*_r(-.42,width*.47)
		for i in rng.randi_range(3,9):
			var pos=patch+along*_r(-2.,2.)+inland*_r(-.62,.69)
			_scatter(SHINGLE,pos,_r(.43,1.44))
	if grade>.927 or not lake:return
	if cover<.345 and (not rich or cover<.19):return
	var count=rng.randi_range(11,22) if rich else rng.randi_range(5,13)
	var center=edge+along*_r(-.58,.58)+inland*_r(.17,width*.63)
	for i in count:
		var offset=along*rng.randfn(.0,1.45)+inland*rng.randfn(.0,width*.24)
		var pos=center+offset
		var kind=RUSH
		if i%5==0:kind=DRY
		if i%6==1 and (pos-edge).dot(inland)<1.17:kind=REED
		_scatter(kind,pos,_r(.58,1.38))
	if cover>.48:
		for i in (8 if rich else 4):
			var pos=edge+inland*_r(-.53,.42)+along*_r(-1.93,1.82)
			_scatter(REED if i%3 else RUSH,pos,_r(.69,1.27))

func _spray():
	# One draw call across the entire bluff. Each crest governs both its
	# foam and the ballistic mist plume where it meets the rock.
	spray.shader=preload("res://scripts/shoreline_spray.gdshader")
	spray.render_priority=-46
	spray.set_shader_parameter("flecks",load("res://assets/shoreline/eddies.res"))
	var mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=QuadMesh.new()
	mesh.instance_count=27*74
	var origin=Vector3(1574.,-8.,1004.)
	for i in 27:
		var x=1519.+4.2*i+_r(-1.05,1.05)
		var z=978.
		while z<1046. and _bed(x,z)>-8.21:z+=.16
		var p=Vector3(x,-7.93,z+.23)
		for j in 74:
			mesh.set_instance_transform(i*74+j,Transform3D(Basis.IDENTITY,p-origin))
			mesh.set_instance_custom_data(i*74+j,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	mesh.custom_aabb=AABB(Vector3(-64,-1,-36),Vector3(134,9,94))
	spume=MultiMeshInstance3D.new()
	spume.position=origin
	spume.multimesh=mesh
	spume.material_override=spray
	spume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(spume)
