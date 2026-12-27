extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Inland high roads leading to the two frontier gates. The survey is resident
# for navigation, plant exclusion and wheel contact. Structural details stream
# by branch, independently of the physics mesh.
const DIR="res://assets/east30_viaduct/"
const SURVEY=DIR+"survey.res"
const CELL=32.
const NONE=Vector2(-1.,INF)
const BELOW=2.85
var routes={}
var spans=[]
var slots={}
var terrain
var frame
var resident={}
var loading={}
var assemblies={}
var finish
var wet=-1.
var dark=-1.
var elapsed=.0
var previous=Vector2.INF
var lamps=[]
var targets=[]
var timer=.0
var builds=[]
var detail
var queue=[]
const DETAILS={"post":208.,"support":141.,"drain":62.,"scupper":171.,"joint":92.,"lamp":466.,"arrow":212.,"gantry":399.}

func _init(land):
	terrain=land
	var survey=load(SURVEY)
	spans=survey.get_meta("roads")
	# The 74 rock samples are on the old east sheet, away from the border
	# seam. The elevation texture and all terrain collision patches are
	# subsequently created from precisely the same reduced heights.
	for p in survey.get_meta("cut"):
		var index=roundi(p.x*.25)+roundi((p.z+1024.)*.25)*land.east.STRIDE
		land.east.data[index]=minf(land.east.data[index],p.y/land.east.SCALE)
	for i in spans.size():
		var road=spans[i]
		routes[road.id]={"line":road.line,"kind":road.kind}
		_index(i,road)

func _index(branch,road):
	for j in road.line.size():
		var p=road.line[j]
		var first=Vector2i(floori((p.x-22.)/CELL),floori((p.z-22.)/CELL))
		var last=Vector2i(floori((p.x+22.)/CELL),floori((p.z+22.)/CELL))
		for x in range(first.x,last.x+1):
			for y in range(first.y,last.y+1):
				var index=Vector2i(x,y)
				if not slots.has(index):slots[index]=Vector3i(branch,j,j)
				else:
					var entry=slots[index]
					entry.z=j
					slots[index]=entry

func _cell(x,z):
	if z< -2360. or z> -222.:return null
	if not ((x>3286. and x<4202.) or (x>11599. and x<11914. and z> -1130.)):return null
	return slots.get(Vector2i(floori(x/CELL),floori(z/CELL)))

func _station(r,cell,x,z):
	# Project onto the locally straight chord to locate a seed sample.
	# One tangent correction handles the changing radius through the bends.
	var a=r.line[cell.y]
	var d=r.line[cell.z]-a
	var length=d.x*d.x+d.z*d.z
	var t=((x-a.x)*d.x+(z-a.z)*d.z)/maxf(.0001,length)
	var index=clampi(roundi(lerpf(cell.y,cell.z,t)),cell.y,cell.z)
	var mid=r.line[index]
	var right=r.right[index]
	var dx=x-mid.x
	var dz=z-mid.z
	var along=dx*right.z-dz*right.x
	var estimate=r.s[index]+along
	var i=clampi(floori(estimate*(r.line.size()-1)/r.s[-1]),0,r.line.size()-2)
	var start=r.line[i]
	var step=r.line[i+1]-start
	var u=((x-start.x)*step.x+(z-start.z)*step.z)/maxf(.001,step.x*step.x+step.z*step.z)
	if (i==0 and u<-.089) or (i==r.line.size()-2 and u>1.091):return NONE
	var side=r.right[i].lerp(r.right[i+1],u)
	var across=(x-start.x-step.x*u)*side.x+(z-start.z-step.z*u)*side.z
	return Vector2(i+clampf(u,.0,.99999),across)

func deck(p:Vector3,floor_y:float)->float:
	var cell=_cell(p.x,p.z)
	if cell==null:return floor_y
	var r=spans[cell.x]
	var sample=_station(r,cell,p.x,p.z)
	if sample.x<.0:return floor_y
	var i=mini(int(sample.x),r.line.size()-2)
	var u=sample.x-i
	if absf(sample.y)>lerpf(r.rim[i],r.rim[i+1],u)+.023:return floor_y
	var elevation=lerpf(r.line[i].y,r.line[i+1].y,u)+lerpf(r.right[i].y,r.right[i+1].y,u)*sample.y
	if p.y<elevation-BELOW:return floor_y
	return maxf(elevation,floor_y)

func trail(x:float,z:float)->float:
	var cell=_cell(x,z)
	if cell==null:return INF
	var r=spans[cell.x]
	var sample=_station(r,cell,x,z)
	if sample.x<.0:return INF
	var i=mini(int(sample.x),r.line.size()-1)
	if r.air[i]>29.:return INF
	return maxf(.0,absf(sample.y)-maxf(.0,r.rim[i]-5.06))

func build(land):
	if frame:return
	frame=Node3D.new()
	frame.name="山口高架"
	var collision=StaticBody3D.new()
	collision.collision_layer=1
	collision.collision_mask=0
	frame.add_child(collision)
	for r in spans:
		for pair in r.shapes:
			var piece=CollisionShape3D.new()
			piece.position=pair[0]
			piece.shape=pair[1]
			collision.add_child(piece)
	land.root.add_child(frame)
	finish=ShaderMaterial.new()
	finish.shader=preload("res://scripts/east30_viaduct.gdshader")
	var textures=["worn_asphalt_Diffuse","worn_asphalt_nor_gl","concrete_pavement_02_Diffuse","cracked_concrete_wall_Diffuse","rusty_metal_02_Diffuse"]
	var params=["asphalt","relief","stone","exposed","oxide"]
	for i in textures.size():
		finish.set_shader_parameter(params[i],load("res://assets/"+textures[i]+".jpg"))
	for i in 5:
		var light=OmniLight3D.new()
		light.visible=false
		light.shadow_enabled=false
		light.omni_range=18.44
		light.light_color=Color("ffe2ae")
		frame.add_child(light)
		lamps.append(light)
	if land.g.get("player"):step(.0)

func step(dt):
	if not frame:return
	elapsed+=dt
	var focus=terrain.g.player.position
	var q=Vector2(focus.x,focus.z)
	if queue.size():
		for j in mini(queue.size(),3):
			var chunk=queue.pop_front()
			_assemble(chunk[0],chunk[1],chunk[2])
	if elapsed<.14 and loading.is_empty() and q.distance_squared_to(previous)<38.*38.:return
	var due=elapsed>.136 or q.distance_squared_to(previous)>38.*38.
	if due:
		elapsed=.0
		previous=q
	var near=false
	for part in spans:
		var dist=part.extent
		var delta=q.distance_squared_to(q.clamp(dist.position,dist.end))
		if delta<1517.*1517.:
			if not resident.has("detail"):_request("detail")
			if not resident.has(part.id):_request(part.id)
		if delta>974.*974.:
			if assemblies.has(part.id):assemblies[part.id].visible=false
			continue
		near=true
		if assemblies.has(part.id):
			assemblies[part.id].visible=true
		elif resident.has(part.id) and resident.has("detail"):_queue(part,q)
	if loading.size():_poll()
	if not near:
		for lamp in lamps:
			if lamp.visible:lamp.visible=false
		return
	if due:_light(focus)

func _request(key):
	if loading.has(key):return
	var path=DIR+key+".res"
	if ResourceLoader.has_cached(path):resident[key]=load(path)
	elif StreamJobs.request(path)==OK:loading[key]=path

func _poll():
	for key in loading.keys():
		var path=loading[key]
		var state=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if state==ResourceLoader.THREAD_LOAD_LOADED:resident[key]=StreamJobs.take(path)
		loading.erase(key)

func _queue(part,q):
	var book=resident[part.id]
	var root=Node3D.new()
	root.name="杉谷特大桥" if part.id=="cedar" else "雾岭大桥"
	frame.add_child(root)
	assemblies[part.id]=root
	targets.append_array(book.get_meta("lights"))
	# Survey triangles carry the road. The footings remain separate from
	# it, so driving under a span can never jump a car onto the deck.
	var structure=StaticBody3D.new()
	structure.collision_layer=1
	structure.collision_mask=0
	root.add_child(structure)
	var deck=[]
	for row in book.get_meta("parts"):
		var anchor=row[1]
		var distance=q.distance_squared_to(Vector2(anchor.x,anchor.z))
		deck.append([distance,row])
	deck.sort_custom(func(a,b):return a[0]<b[0])
	var batches=[]
	for i in range(0,deck.size(),9):
		batches.append(["mesh",root,deck.slice(i,mini(i+9,deck.size()))])
	var shapes=book.get_meta("supports")
	for i in range(0,shapes.size(),27):
		batches.append(["footings",structure,shapes.slice(i,mini(i+27,shapes.size()))])
	var packed=book.get_meta("multi")
	for key in packed:batches.append([key,root,packed[key]])
	batches.append(["labels",root,book.get_meta("labels")])
	queue=batches+queue

func _finish(node,reach,shadow):
	node.material_override=finish
	node.visibility_range_end=reach
	node.visibility_range_end_margin=minf(24.,reach*.11)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _assemble(key,root,items):
	if key=="mesh":
		for entry in items:
			var row=entry[1]
			var view=MeshInstance3D.new()
			view.mesh=row[2]
			view.name=row[0]
			view.position=row[1]
			_finish(view,row[3],row[4])
			root.add_child(view)
	elif key=="footings":
		for row in items:
			var hit=CollisionShape3D.new()
			var box=BoxShape3D.new()
			box.size=row[1]
			hit.shape=box
			hit.transform=row[0]
			root.add_child(hit)
	elif key=="labels":
		var kit=terrain.g.get("k")
		for row in items:
			var label=Label3D.new()
			if kit:label.font=kit.font
			label.text=row[1]
			label.transform=row[0]
			label.pixel_size=row[2]/74.
			label.font_size=74
			label.outline_size=0
			label.double_sided=false
			label.shaded=false
			label.modulate=Color(row[3])
			label.visibility_range_end=row[4]
			label.cast_shadow=0
			root.add_child(label)
	else:
		var mesh=resident.detail.get_meta(key)
		var amount=48 if key in ["post","support"] else 27
		for k in range(0,items.size(),amount):
			var count=mini(items.size()-k,amount)
			var multi=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.mesh=mesh
			multi.instance_count=count
			var middle=items[k+count/2].origin
			for j in count:
				var tf=items[k+j]
				tf.origin-=middle
				multi.set_instance_transform(j,tf)
			var visible=MultiMeshInstance3D.new()
			visible.name=key
			visible.multimesh=multi
			visible.position=middle
			_finish(visible,DETAILS[key],key in ["lamp","arrow","gantry"])
			root.add_child(visible)

func _light(p):
	var weather=terrain.world.get("weather")
	var rain=weather.wet if weather else .0
	if absf(rain-wet)>.004:
		wet=rain
		finish.set_shader_parameter("wet",wet)
	if absf(terrain.night-dark)>.004:
		dark=terrain.night
		finish.set_shader_parameter("dark",dark)
	if terrain.ground and terrain.ground.shader:
		for name in ["atmosphere_clouds","atmosphere_drift","atmosphere_light"]:
			var param=terrain.ground.get_shader_parameter(name)
			if param!=null:finish.set_shader_parameter(name,param)
	if dark<.064:
		for light in lamps:
			if light.visible:light.visible=false
		return
	var near=[]
	for target in targets:
		var dist=p.distance_squared_to(target)
		if dist<78.*78.:near.append([dist,target])
	if near.size()>lamps.size():near.sort_custom(func(a,b):return a[0]<b[0])
	for i in lamps.size():
		var lamp=lamps[i]
		lamp.visible=i<near.size()
		if i>=near.size():continue
		lamp.position=near[i][1]
		lamp.light_energy=dark*5.419*(1.-smoothstep(28.*28.,78.*78.,near[i][0]))
