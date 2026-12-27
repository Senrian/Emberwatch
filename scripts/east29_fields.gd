extends RefCounted

# Build in world metres. Plot frames identify the centre, with rows along
# local Z. A bank follows the supplied centre line of a planted strip.
const Paddy=preload("res://scripts/east29_crops_paddy.gd")
const Farms=preload("res://scripts/east29_crops_farms.gd")
const Flora=preload("res://scripts/east29_crops_flora.gd")
const Waders=preload("res://scripts/east29_crops_waders.gd")
const HASH_CELL=24.
const ROAD_CLEARANCE=0.
var w
var wood
var root:Node3D
var fast=false
var rng=RandomNumberGenerator.new()
var water
var farms
var plants
var birds
var flights
var requests=[]
var plots=[]
var groups={}
var center=Vector3.ZERO
var margins={}
var blockers={}
var live={}
var shapes={}
var index=0
signal planted(plan:Dictionary)
var stream=preload("res://scripts/east29_stream.gd").new()
var records
var visits=0
var tiles=0
var instances=0
var observed_distance=.0
var active_cell=Vector2i(912127,-991387)
var elapsed=.0

func _init(world):
	w=world
	wood=w.trees
	fast=w.g.fast
	root=Node3D.new()
	root.name="EastFields"
	w.root.add_child(root)
	water=Paddy.new(self)
	plants=Flora.new(self)
	farms=Farms.new(self)
	birds=Waders.new()

func plot(kind:String,tr:Transform3D,size:Vector2,opt:Dictionary={})->Dictionary:
	if not tr.is_finite() or not size.is_finite() or size.x<.3 or size.y<.3:return {}
	var origin=tr.origin
	origin.y=w.height(origin.x,origin.z)
	var rotation=Basis(Vector3.UP,atan2(tr.basis.z.x,tr.basis.z.z))
	var plan={"kind":kind,"frame":Transform3D(rotation,origin),"size":size,"opt":opt.duplicate(),"points":[],"center":origin,"id":plots.size()}
	requests.append([false,plan])
	plots.append(plan)
	return plan

func bank(kind:String,path:PackedVector3Array,width:float=3.,opt:Dictionary={}):
	if path.size()<2:return
	requests.append([true,kind,path,maxf(.34,width),opt.duplicate()])

func clearance(p:Vector3,radius:float):
	if not p.is_finite() or radius<=.0:return
	var a=cell(p-Vector3(radius+2.,.0,radius+2.))
	var b=cell(p+Vector3(radius+2.,.0,radius+2.))
	var mark=Vector3(p.x,radius,p.z)
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var key=Vector2i(x,z)
			if not margins.has(key):margins[key]=[]
			margins[key].append(mark)

func free_at(p:Vector3,pad:float=.0,road:float=ROAD_CLEARANCE)->bool:
	if not p.is_finite():return false
	if road>.0 and w.land.trail(p.x,p.z)<road+pad:return false
	var key=cell(p)
	if not margins.has(key):return true
	for spot in margins[key]:
		var dx=p.x-spot.x
		var dz=p.z-spot.z
		if dx*dx+dz*dz<(spot.y+pad)*(spot.y+pad):return false
	return true

func schedule():
	# Plot IDs are assigned by the planner and remain stable even if
	# the player flies over a completely different route on the next load.
	records=preload("res://scripts/east29_crops_index.gd").new()
	records.open(self)
	for row in requests:
		if row[0]:
			var path:PackedVector3Array=row[2]
			var a=Vector2(path[0].x,path[0].z)
			var b=a
			for p in path:
				var v=Vector2(p.x,p.z)
				a=a.min(v)
				b=b.max(v)
			stream.add(row,a,b,675.+row[3])
		else:
			var plan=row[1]
			var offset=Vector2(plan.center.x,plan.center.z)
			var extent=(plan.frame.basis.x.abs()*plan.size.x+plan.frame.basis.z.abs()*plan.size.y)*.5
			var half=Vector2(extent.x,extent.z)
			var distance=893. if plan.kind in ["water","rice","seedling","lotus"] else 541.
			stream.add(row,offset-half,offset+half,distance)
	requests.clear()
	water.seal(self)

func load_near(p:Vector3,immediate:float=-1.):
	stream.focus(Vector2(p.x,p.z),immediate>=.0)
	var last=visits
	stream.step(sow,981,immediate)
	if records:records.decorate(self,p,immediate)
	if visits!=last:
		water.seal(self)
		contact(p)

func finish(limit:int=0)->bool:
	# Used by the survey tools for a complete census without travelling.
	var end=requests.size() if limit<=0 else mini(index+limit,requests.size())
	while index<end:
		sow(requests[index])
		index+=1
	if index<requests.size():return false
	requests.clear()
	index=0
	water.seal(self)
	active_cell=Vector2i(912127,-991387)
	return true

func sow(row):
	if records and records.load_plot(self,row):
		if not row[0]:
			row[1]["sown"]=true
			planted.emit(row[1])
	elif row[0]:
		rng.seed=row[4].get("seed",hash([row[1],row[2][0],row[2][-1]]))
		plants.bank(self,row[1],row[2],row[3],row[4])
		emit("Bank_"+row[1])
	else:
		var plan=row[1]
		var kind=plan.kind
		center=plan.center
		rng.seed=plan.opt.get("seed",hash([kind,plan.center.x,plan.center.z]))
		match kind:
			"rice","seedling","water","lotus":
				water.plot(self,plan)
			"vegetable","tea","orchard","shed","greenhouse":
				farms.plot(self,plan)
			_:
				plants.plot(self,plan)
		emit("Plot_"+kind)
		plan["sown"]=true
		planted.emit(plan)
	visits+=1

func reflected_tree(p:Vector3,size:Vector3,kind:String):
	water.margins.register_root(p,size,kind)

func tea_rows(plan,items,pigments):
	var node=wood.draw_field(farms.distant_tea,items,plan.center,33.,567.,false,root,pigments)
	if node:
		node.name="TeaRows_%d"%plan.id
		tiles+=1
		instances+=items.size()

func r(a:float,b:float)->float:return rng.randf_range(a,b)
func cell(p:Vector3)->Vector2i:return Vector2i(floori(p.x/HASH_CELL),floori(p.z/HASH_CELL))

func surface(p:Vector3,step:float=.43)->Vector3:
	var height=w.height(p.x,p.z)
	return Vector3((w.height(p.x+step,p.z)-height)/step,height,(w.height(p.x,p.z+step)-height)/step)

func climate(mat:ShaderMaterial,contact:bool=false):
	mat.set_shader_parameter("tree_range",63. if fast else 93.)
	wood.climates.append(mat)
	if contact:
		mat.set_shader_parameter("passage_field",wood.detail.passage.texture)
		wood.detail.kit.soft.append(mat)

func place(mesh:Mesh,p:Vector3,yaw:float,size:Vector3,reach:float,shadow:bool,ink:Color=Color.WHITE,slope:Vector3=Vector3.ZERO,lean:Vector3=Vector3.ZERO):
	var c=cos(yaw)
	var s=sin(yaw)
	var frame=Basis(Vector3(c,c*slope.x-s*slope.z,-s)*size.x,(Vector3.UP+lean)*size.y,Vector3(s,s*slope.x+c*slope.z,c)*size.z)
	submit(mesh,Transform3D(frame,p),reach,shadow,ink)

func submit(mesh:Mesh,tr:Transform3D,reach:float,shadow:bool,ink:Color=Color.WHITE):
	if not groups.has(mesh):groups[mesh]=[[],[],reach,shadow,[]]
	var row=groups[mesh]
	tr.origin-=center
	row[0].append(tr)
	row[1].append(ink)

func point(plan:Dictionary,p:Vector3,kind:String)->int:
	if not plan.has("produce"):plan["produce"]=[]
	var slot=plan.points.size()
	plan.points.append(p)
	plan.produce.append(kind)
	return slot

func bind_crop(plan:Dictionary,slot:int,mesh:Mesh,detail=null):
	# A link identifies one instance in the batch most recently submitted.
	# Remember its original dye so restoring a day never randomises a field.
	if slot<0 or not groups.has(mesh):return
	var batch=groups[mesh]
	var i=batch[0].size()-1
	if i<0:return
	if not plan.has("targets"):
		plan["targets"]={}
		plan["picked"]={}
	if not plan.targets.has(slot):plan.targets[slot]=[]
	var link=[null,i,batch[1][i],detail]
	batch[4].append(link)
	plan.targets[slot].append(link)

func harvested(plan:Dictionary,slot:int)->bool:
	return plan.has("picked") and plan.picked.has(slot)

static func crop_links(plan:Dictionary,slot:int):
	var links=plan.targets[slot]
	# Most growing beds will never be picked. Their slot-to-instance map
	# stays compact until first use, including a pick restored from a save.
	if links is PackedInt32Array:
		var resolved=[]
		for code in links:
			var group=code>>16
			var index=code&65535
			resolved.append([plan.crops[group],index,plan.dye[group][index],null])
		plan.targets[slot]=resolved
		return resolved
	return links

func harvest(plan:Dictionary,slot:int,removed:bool=true)->bool:
	if not plan.has("targets") or not plan.targets.has(slot):return false
	var list=crop_links(plan,slot)
	for link in list:
		if not link[0] or link[1]>=link[0].instance_count:return false
	if removed==harvested(plan,slot):return true
	if removed:plan.picked[slot]=true
	else:plan.picked.erase(slot)
	for link in list:
		var ink:Color=link[2]
		if removed:ink.r+=2.
		link[0].set_instance_custom_data(link[1],ink)
		if link[3]!=null:
			link[3][0][link[3][1]]=ink
			water.anchor=Vector3.INF
	return true

func restore_harvest():
	for plan in plots:
		if not plan.has("picked"):continue
		for slot in plan.picked.keys():harvest(plan,slot,false)

func emit(label:String):
	for mesh in groups:
		var row=groups[mesh]
		var node=wood.draw_field(mesh,row[0],center,.0,row[2],row[3],root,row[1])
		if not node:continue
		for link in row[4]:link[0]=node.multimesh
		node.name="%s_%d"%[label,tiles]
		node.extra_cull_margin=2.63
		node.visibility_range_end_margin=clampf(row[2]*.089,1.8,27.)
		node.lod_bias=.49 if fast else .81
		tiles+=1
		instances+=row[0].size()
	groups.clear()

func trunk(foot:Vector3,radius:float,height:float):
	# Outside the original landscape we own the small, local collision
	# window. Sleeping cells hold only four scalars per trunk.
	var key=cell(foot)
	if not blockers.has(key):blockers[key]=[]
	blockers[key].append([foot,radius,height])
	if absi(active_cell.x-key.x)<=2 and absi(active_cell.y-key.y)<=2:
		active_cell=Vector2i(912127,-991387)
	if live.has(key):
		live[key].queue_free()
		live.erase(key)

func contact(p:Vector3):
	var key=cell(p)
	if key==active_cell:return
	active_cell=key
	for old in live.keys():
		if absi(old.x-key.x)>2 or absi(old.y-key.y)>2:
			live[old].queue_free()
			live.erase(old)
	for x in range(key.x-2,key.x+3):
		for z in range(key.y-2,key.y+3):
			var k=Vector2i(x,z)
			if live.has(k) or not blockers.has(k):continue
			var body=StaticBody3D.new()
			body.name="FarmStems_%d_%d"%[x,z]
			body.position=Vector3(x*HASH_CELL,.0,z*HASH_CELL)
			for item in blockers[k]:
				var id=Vector2(snappedf(item[1],.026),snappedf(item[2],.5))
				if not shapes.has(id):
					var tube=CylinderShape3D.new()
					tube.radius=maxf(.052,id.x)
					tube.height=maxf(.5,id.y)
					shapes[id]=tube
				var collider=CollisionShape3D.new()
				collider.shape=shapes[id]
				collider.position=item[0]-body.position+Vector3.UP*(id.y*.5-.1)
				body.add_child(collider)
			root.add_child(body)
			live[k]=body

func step(dt:float):
	fast=w.g.fast
	load_near(w.g.player.position)
	var p=w.g.player.position
	elapsed+=dt
	contact(p)
	water.step(self,p,dt)
	birds.step(self,p,dt)

func pool_at(p:Vector3)->Dictionary:
	var id=water.surface_at(self,p)
	return plots[id] if id>=0 else {}

func observed(camera:Camera3D)->String:
	var name=birds.observed(self,camera)
	observed_distance=birds.observed_distance
	if name.is_empty() and flights:
		name=flights.observed(self,camera)
		observed_distance=flights.measured
	return name

func stop():
	stream.clear()
	if records:records.details.clear()
	for body in live.values():body.queue_free()
	live.clear()
	active_cell=Vector2i(912127,-991387)
	birds.clear()
	water.stop()
