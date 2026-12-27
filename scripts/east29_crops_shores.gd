extends RefCounted
# Short-lived 20 m ground-cover tiles. An empty tile is remembered too,
# keeping urban streets, bridges, village floors and the open sea cheap.
const Herb=preload("res://scripts/understory_meshes.gd")
const MODELS=[
	preload("res://assets/east29_fields/foxtail.res"),
	preload("res://assets/east29_fields/aster.res"),
	preload("res://assets/east29_fields/taro.res"),
	preload("res://assets/east29_fields/spiderlily.res"),
	preload("res://assets/east29_fields/morning_glory.res"),
	preload("res://assets/east29_fields/shingle.res")
]
const SIZE=20.
const Plan=preload("res://scripts/east29_plan.gd")
const WIDTH=Plan.COLS
const ROAD=[5.,3.2,5.2,7.]
const SUBMERGED=-8.21
const UNDERWOOD=["tea_seedling","bilberry","fan_seedling","arbutus","fir_seedling","fruitwood","pinefall","broadfall","palmfall"]
const STAND=16
const COVER=preload("res://scripts/east29_crops_cover.gdshader")
var world
var survey
var heights:PackedFloat32Array
var roads:PackedByteArray
var shade=PackedByteArray()
var wood
var model=[]
var copse=[]
var root=Node3D.new()
var closed={}
var verge={}
var tiles={}
var wait=[]
var rising={}
var center=Vector3.INF
var rng=RandomNumberGenerator.new()
var no_ground=false
var count=0
var built=0
var max_time=0

# Walkways and turbine pads share their bounds with the forest bake.
static func service_zones(all_views:bool=true)->Array[Rect2]:
	var zones:Array[Rect2]=[]
	var map=JSON.parse_string(FileAccess.get_file_as_string("res://assets/east29_fields/easements.land"))
	for q in map.boardwalks:
		zones.append(Rect2(q[0],q[1],.0,q[2]-q[1]).grow(q[3]))
	for q in map.windfarm:
		zones.append(Rect2(q[0],q[1],.0,.0).grow(q[2]))
	for site in map.lookouts:
		for a in site.fields:
			zones.append(Rect2(a[0]-a[2],a[1]-a[3],a[2]*2.,a[3]*2.))
		for line in site.paths:
			if not all_views and line[4]!=line[5]:continue
			var a=Vector2(line[0],line[1])
			var b=Vector2(line[2],line[3])
			var count=ceili(a.distance_to(b)/6.)
			for j in count+1:
				var t=j/float(count)
				zones.append(Rect2(a.lerp(b,t),Vector2.ZERO).grow(lerpf(line[4],line[5],t)))
	return zones

func _init(w,g,parent:Node3D,alternate=null):
	world=w
	survey=alternate if alternate else w.land.east
	heights=survey.data
	roads=survey.track
	wood=w.trees
	root.name="CoastalUnderstory"
	parent.add_child(root)
	if alternate:return
	var leaf=ShaderMaterial.new()
	leaf.shader=COVER
	g.climate(leaf,true)
	for source in MODELS:
		var mesh=source.duplicate()
		mesh.surface_set_material(0,leaf)
		model.append(mesh)
	var fern=preload("res://assets/garden29/edge_fern_02.res").duplicate()
	fern.surface_set_material(0,wood.detail.kit.meshes[Herb.FERN].surface_get_material(0))
	model.append(fern)
	model.append_array(g.plants.shells)
	var brush=leaf.duplicate()
	var litter=leaf.duplicate()
	brush.set_shader_parameter("reach",36.)
	litter.set_shader_parameter("reach",23.)
	g.climate(brush,true)
	g.climate(litter,true)
	for i in UNDERWOOD.size():
		var mesh=load("res://assets/east29_fields/copse_"+UNDERWOOD[i]+".res").duplicate()
		mesh.surface_set_material(0,brush if i<5 else litter)
		copse.append(mesh)
	# Road types are shared with the terrain and the bridge survey.
	for row in survey.routes.values():
		var line:PackedVector3Array=row.line
		for index in range(0,line.size(),4):
			var p=line[index]
			var cell=_tile(p)
			for x in range(cell.x-1,cell.x+2):
				for z in range(cell.y-1,cell.y+2):
					var tag=Vector2i(x,z)
					verge[tag]=maxf(verge.get(tag,.0),ROAD[row.kind])
	for pad in survey.pads:
		var d=Vector2(pad[2]+.83,pad[3]+.83)
		_reserve(Rect2(Vector2(pad[0],pad[1])-d,d*2.))
	for area in service_zones(false):_reserve(area.grow(.79))
	for crossing in survey.spans:_reserve(crossing[4].grow(1.3))

func _reserve(bounds:Rect2):
	for x in range(floori(bounds.position.x/SIZE),floori(bounds.end.x/SIZE)+1):
		for z in range(floori(bounds.position.y/SIZE),floori(bounds.end.y/SIZE)+1):
			var key=Vector2i(x,z)
			if not closed.has(key):closed[key]=[]
			closed[key].append(bounds)

func _tile(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/SIZE),floori(p.z/SIZE))

func _free(key:Vector2i,x:float,z:float)->bool:
	for box in closed[key]:
		if box.has_point(Vector2(x,z)):return false
	return true

func _paint(group:Dictionary,which:int,p:Vector3,slope:Vector2,angle:float,gain:float,high:float,tone:Color):
	var co=cos(angle)
	var si=sin(angle)
	var ax=Vector3(co,co*slope.x-si*slope.y,-si)*gain
	var az=Vector3(si,si*slope.x+co*slope.y,co)*gain
	var tr=Transform3D(Basis(ax,Vector3.UP*high,az),p)
	if not group.has(which):group[which]=[[],[]]
	group[which][0].append(tr)
	group[which][1].append(tone)

# Fill two niches in a shaded patch, with no new random draws. Seedlings
# grow towards the light under open crowns and decaying branches collect
# in damp pockets. A new species replaces a tuft rather than stacking up.
func _shelter(group:Dictionary,index:int,patch:Vector2i,p:Vector3,slope:Vector2,angle:float,wide:float,rise:float,tone:Color):
	if shade.is_empty() or shade[index]>205:
		_paint(group,0,p,slope,angle,wide,rise,tone)
		return
	var density=.00488*(206.-shade[index])
	var hollow=1.-.00392*shade[index+1]
	var cycle=.5+angle/TAU
	var gap=.021+density*.112
	var thicket=.013+density*(.029+.012*tone.g)
	var seed=tone.r
	var ink=Color(seed,tone.g*(.81-.369*density),tone.b+.419*density,1.)
	if cycle<gap and slope.length_squared()<.456:
		var scale=.549+.459*seed
		if patch.y==5 and (cycle>.017 or hollow<.31):return
		_paint(group,STAND+patch.y,p,slope,angle+seed*TAU,scale,scale,ink)
	elif cycle>1.-thicket and seed<.763 and slope.length_squared()<.679:
		var age=.419+.784*seed+.121*hollow
		_paint(group,STAND+patch.x,p,slope,angle-seed*TAU,age,age*(.73+.171*rise),ink)
	elif seed>.071*density:
		_paint(group,0,p,slope,angle,wide*(1.-.144*density),rise*(1.-.519*density),ink)

func _make(key:Vector2i):
	var start=Time.get_ticks_usec()
	var sx=key.x*SIZE
	var sz=key.y*SIZE
	var cx=sx+SIZE*.5
	var cz=sz+SIZE*.5
	var origin=Vector3(cx,survey.height(cx,cz),cz)
	var reserved=closed.has(key)
	var half_width=verge.get(key,5.7)
	var group={}
	tiles[key]=[null,0]
	if origin.y< -21.4:return
	var bounds=Rect2(Vector2(sx,sz),Vector2(SIZE,SIZE))
	if reserved:
		for box in closed[key]:
			if box.encloses(bounds):return
	var tropical=cz>3344.
	var coastal=cz>2043. or cx>9040.
	var fast=world.g.fast
	var span=11 if fast else 15
	var step=SIZE/span
	var mood=sin(.037*cx-.041*cz)+.39*cos(.217*cz-.073*cx)
	var blossoms=mood>.46
	var rushes=mood<-.294
	var upland=origin.y>142. or (cz<311. and origin.y>36.)
	var seedlings=2 if tropical else (4 if upland and not blossoms else 0)
	var duff=5 if rushes else (8 if tropical else (6 if upland else 7))
	var patch_mix=Vector2i(seedlings,duff)
	rng.seed=hash([key,538671])
	for i in span*span:
		var x=sx+step*(i%span+rng.randf_range(.03,.97))
		var z=sz+step*(i/span+rng.randf_range(.03,.97))
		if x<=.0 or x>Plan.EAST-.01 or z<Plan.NORTH or z>Plan.SOUTH-.01 or (x<=4096. and z<=4096.):continue
		if reserved and not _free(key,x,z):continue
		var u=x*.25
		var v=(z+1024.)*.25
		var k=int(u)+WIDTH*int(v)
		u-=int(u)
		v-=int(v)
		var gap=.25*lerpf(lerpf(roads[k],roads[k+1],u),lerpf(roads[k+WIDTH],roads[k+WIDTH+1],u),v)
		if gap<half_width+.653:continue
		var a=heights[k]
		var b=heights[k+1]
		var c=heights[k+WIDTH]
		var d=heights[k+WIDTH+1]
		var h=4.*lerpf(lerpf(a,b,u),lerpf(c,d,u),v)
		if h<SUBMERGED:continue
		var slope=Vector2(lerpf(b-a,d-c,v),lerpf(c-a,d-b,u))
		if slope.length_squared()>1.41:continue
		var patch=sin(.483*x-.173*z)+cos(.319*z-.151*x)+sin(.67*x+.91*z)*.47
		var life=rng.randf()
		var beach=coastal and h< -1.4+.34*patch
		var roadside=gap<half_width+3.6
		var shallow=h< -6.39
		var kind=0
		if beach:
			if life<.467 and mood<.27:continue
			kind=5
			if life>.764 and h< -4.31:kind=7+i%2
			elif not shallow and life>.573 and patch>.077:kind=4
		elif shallow:
			if life<.69:continue
			kind=5
		else:
			if life<.216-.091*patch and not roadside:continue
			if h>248. and life<.44:continue
			var lush=patch>1.43
			if lush and life>.71 and blossoms:kind=3 if tropical else 1
			elif lush and life>.44 and rushes:kind=2 if tropical or h<9. else 6
			elif life>.938 and h>19. and not roadside:kind=6
			elif roadside and life>.748 and patch>-.71:kind=1
			elif roadside and life<.106:kind=5
		var rise=.759+.41*life+.237*patch
		var width=1.166+.461*rng.randf()
		if kind==0:
			if roadside:rise*=.77
			if tropical:rise*=1.13
			if fast:width*=1.18
		elif kind in [1,2,3]:
			width=rng.randf_range(.61,1.19)
			rise=width*rng.randf_range(.661,1.021)
		elif kind==4:
			width=rng.randf_range(.676,1.314)
			rise=width
		elif kind==5:
			width=rng.randf_range(.419,1.041)
			rise=width
		else:
			width=rng.randf_range(.573,1.097)
			rise=width
		var p=Vector3(x,h-.012,z)-origin
		var angle=rng.randf_range(-PI,PI)
		var age=clampf(.423+.271*patch+.21*mood,.0,1.)
		var tone=Color(rng.randf(),age,.826 if shallow else .18,1.)
		if kind==0 and h>2.17 and gap>maxf(8.9,half_width+3.9):
			var index=(int(x*.125)+int((z+1024.)*.125)*(WIDTH>>1))<<1
			_shelter(group,index,patch_mix,p,slope,angle,width,maxf(.21,rise),tone)
			continue
		_paint(group,kind,p,slope,angle,width,maxf(.21,rise),tone)
		if kind==7 or kind==8:
			for j in 3:
				var delta=Vector2(rng.randf_range(-.341,.372),rng.randf_range(-.296,.367))
				var q=p+Vector3(delta.x,slope.dot(delta),delta.y)
				var size=rng.randf_range(.49,1.341)
				_paint(group,7+j%2,q,slope,j*2.4+angle,size,size,tone)
	_finish(key,group,origin,fast,start)

func _finish(key:Vector2i,group:Dictionary,origin:Vector3,fast:bool,start:int):
	if group.is_empty():return
	var layer=Node3D.new()
	layer.position=origin
	root.add_child(layer)
	var units=0
	var envelope=Vector2(origin.x-center.x,origin.z-center.z).length_squared()
	var approach=envelope>27.*27. and envelope<61.*61.
	var reveals=[]
	for kind in group:
		var batch=group[kind]
		var source=copse[kind-STAND] if kind>=STAND else model[kind]
		var mat=source.surface_get_material(0)
		var is_cover=mat is ShaderMaterial and mat.shader==COVER
		var span=54.
		if is_cover:
			var reach=44. if kind<STAND else (36. if kind<STAND+5 else 23.)
			span=reach+17.
		var node=wood.draw_field(source,batch[0],Vector3.ZERO,.0,span,false,layer,batch[1])
		if node:
			node.lod_bias=(.227 if fast else .337) if kind>=STAND else (.369 if fast else .49)
			node.extra_cull_margin=.71
			if approach and is_cover:
				node.set_instance_shader_parameter(&"reveal",.38)
				reveals.append(node)
			units+=batch[0].size()
	if not reveals.is_empty():rising[key]=[.0,reveals]
	tiles[key]=[layer,units]
	count+=units
	built+=1
	max_time=maxi(max_time,Time.get_ticks_usec()-start)

func _forget(key:Vector2i):
	var item=tiles[key]
	rising.erase(key)
	if item[0]:item[0].queue_free()
	count-=item[1]
	tiles.erase(key)

func _scan(p:Vector3):
	wait.clear()
	var range_m=47. if world.g.fast else 62.
	var home=_tile(p)
	for key in tiles.keys():
		var d=Vector2((key.x+.5)*SIZE-p.x,(key.y+.5)*SIZE-p.z)
		if d.length_squared()>pow(range_m+12.,2.):_forget(key)
	for x in range(home.x-3,home.x+4):
		for z in range(home.y-3,home.y+4):
			var key=Vector2i(x,z)
			if tiles.has(key):continue
			var d=Vector2((x+.5)*SIZE-p.x,(z+.5)*SIZE-p.z)
			if d.length_squared()>range_m*range_m:continue
			wait.append([key,d.length_squared()])
	wait.sort_custom(func(a,b):return a[1]>b[1])

func step(p:Vector3,dt:float=1./60.):
	# When a vehicle gets ahead of a job, expand the new tile's draw
	# radius for a few frames. Near stems never vanish under the player.
	if not rising.is_empty():
		for key in rising.keys():
			var job=rising[key]
			job[0]=minf(1.,job[0]+minf(.25,dt*8.37))
			var k=.38+.62*smoothstep(.0,1.,job[0])
			for node in job[1]:node.set_instance_shader_parameter(&"reveal",k)
			if job[0]>=1.:rising.erase(key)
	var shift=center.distance_squared_to(p)
	if shift>32.:
		center=p
		no_ground=p.y>survey.height(p.x,p.z)+34. or p.y< -22.
		if no_ground:
			if not tiles.is_empty():stop()
			return
		_scan(p)
	if wait.is_empty() or no_ground:return
	var limit=3 if shift>8100. else 1
	for j in limit:
		if wait.is_empty():break
		_make(wait.pop_back()[0])

func stop():
	for key in tiles.keys():_forget(key)
	center=Vector3.INF
	wait.clear()
