extends RefCounted
# A short bilateral vine spans half a bay. Geometry uses the same two
# attachment sockets as the field hand's interaction and save restoration.
const SHEET="res://assets/east30_ibera/"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const STEP=3.211
const HOOK=Vector3(.286,1.171,.177)
const PAIR=Vector3(-.261,1.092,-.356)
var models=[]
var links=[]
var cells={}
var rng=RandomNumberGenerator.new()
var material=ShaderMaterial.new()

func _init(wood):
	material.shader=preload("res://scripts/east30_ibera_vine.gdshader")
	material.set_shader_parameter("cane",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
	material.set_shader_parameter("grain",preload("res://assets/models/tree_small_02_tree_small_02_branch_nor_gl.jpg"))
	material.set_shader_parameter("leaf",preload("res://assets/east30_ibera/vinifera.res"))
	if wood and wood.get("climates")!=null:wood.climates.append(material)
	for key in ["vine0","vine1","bunch"]:
		var model=load(SHEET+key+".res").duplicate()
		model.surface_set_material(0,material)
		models.append(model)

func _pack(kind:int,frame:Transform3D,color:Color,pick:bool=false):
	var key=Vector2i(floori(frame.origin.x/41.),floori(frame.origin.z/41.))
	if not cells.has(key):cells[key]=[frame.origin,{}]
	var data=cells[key]
	var groups=data[1]
	if not groups.has(kind):groups[kind]=[PackedFloat32Array(),[]]
	var slot=groups[kind]
	frame.origin-=data[0]
	var p=frame.origin
	var b=frame.basis
	if pick:
		slot[1].append([links.size(),slot[0].size()/16,color])
		links.append(null)
	var bytes=PackedFloat32Array([b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,
		b.x.z,b.y.z,b.z.z,p.z,color.r,color.g,color.b,color.a])
	slot[0].append_array(bytes)

func _flush(parent:Node3D):
	for data in cells.values():
		for kind in data[1]:
			var slot=data[1][kind]
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_custom_data=true
			mm.mesh=models[kind]
			mm.instance_count=slot[0].size()/16
			mm.buffer=slot[0]
			var node=MultiMeshInstance3D.new()
			node.position=data[0]
			node.multimesh=mm
			node.visibility_range_end=81. if kind==2 else 288.
			node.visibility_range_end_margin=6.
			node.lod_bias=.326 if kind==2 else .49
			node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			if kind==2:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
			for fruit in slot[1]:links[fruit[0]]=[mm,fruit[1],fruit[2]]
	cells.clear()

func _cluster(v,picks:Array,base:Transform3D,hook:Vector3,pick:bool,gold:float):
	var p=base*hook
	var scale=1.14 if pick else rng.randf_range(.769,1.09)
	var frame=Transform3D(Basis(Y,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*scale),p)
	_pack(2,frame,Color(rng.randf(),rng.randf(),gold,1.),pick)
	if pick:
		var stance=p+X*1.026*signf(hook.x)
		stance.y=v.w.height(stance.x,stance.z)
		picks.append([stance,p-Y*.149*scale,v.id])

func town(v,field:Array,picks:Array):
	var origin=v.base+Vector3(field[0],.0,field[1])
	var columns=int(field[2])
	var depth=float(field[3])
	var area=Rect2(Vector2(origin.x-1.,origin.z-.8),Vector2((columns-1)*STEP+2.,depth+1.6))
	v.e.county.corners.append(area)
	rng.seed=hash([origin,columns,v.id])
	var count=ceili(depth/3.85)
	var span=depth/count
	var stretch=span*.5/1.87
	var total=mini(8,columns)
	var k=v.k
	k.at(v.base)
	for i in columns:
		var root=origin+X*(i*STEP)
		var target=floori(lerpf(1.,float(count-1),fposmod(i*.381966+field[0]*.0713,1.)))
		var harvest=i<total
		var sun=1. if v.id==239 and i%5!=1 else .0
		for j in count+1:
			var a=root+Z*(j*span)
			a.y=v.w.height(a.x,a.z)
			var q=a-v.base
			var end=j==0 or j==count
			var tilt=(.103 if j==0 else -.103) if end else .013*sin(i*3.17+j*2.97)
			var thick=.119 if end else .077
			var paint="c29f72" if (i+j)%3 else "a38864"
			k.b(q+Y*.867,Vector3(thick,2.091,thick),paint,"board","box",Vector3(tilt,.0,.0))
			if end:
				k.b(q+Y*1.927+Z*(tilt*1.032),Vector3(.129,.067,.129),"657269","steel")
				var toe=q+Z*(.581 if j==0 else -.581)
				k.beam(toe,q+Y*1.58+Z*tilt*.69,.057,"988261","board","box")
			if j==count:continue
			var b=a+Z*span
			b.y=v.w.height(b.x,b.z)
			for rise in [.719,1.239,1.762]:
				k.beam(q+Y*rise+Z*(tilt*(rise-.867)),b-v.base+Y*rise,.013,"606a62","steel")
			for sub in 2:
				var location=a.lerp(b,.25+.5*sub)
				var height=rng.randf_range(.968,1.044)
				var stem=Transform3D(Basis.from_scale(Vector3(rng.randf_range(.872,1.129),height,stretch)),location)
				var tint=Color(rng.randf(),rng.randf(),.0,1.)
				_pack((j+sub*3+i)%2,stem,tint)
				var is_target=harvest and j==target and sub==(i%2)
				var socket=PAIR if (i+j+sub)%2 else HOOK
				if is_target:socket=PAIR if i==columns-1 or (i>0 and i%2==1) else HOOK
				if is_target or rng.randf()<.617:_cluster(v,picks,stem,socket,is_target,sun)
				if not is_target and rng.randf()<.117:_cluster(v,picks,stem,PAIR if socket==HOOK else HOOK,false,sun)
		k.solid(root-v.base+Vector3(.0,.741,depth*.5),Vector3(.477,1.563,depth))
	_flush(k.root)

func pluck(index:int,picked:bool=true)->bool:
	if index<0 or index>=links.size() or not links[index]:return false
	var row=links[index]
	var tint:Color=row[2]
	if picked:tint.a=.0
	row[0].set_instance_custom_data(row[1],tint)
	return true
