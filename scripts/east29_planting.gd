extends RefCounted
# Street trees, planting along residential walls, service-yard margins and
# the transition from each graded village square into the natural woodland.
const Sites=preload("res://scripts/east29_sites.gd")
const Y=Vector3.UP
const CELL=16.
const WIDTH=[5.,3.2,5.2,7.]
const CURB=0
const POT=1
const HEDGE=2
const VINE=3
const MYRTLE=4
const BLOOM=5
const MESH=[
	preload("res://assets/east29_fields/tree_curb.res"),
	preload("res://assets/east29_fields/ceramic.res"),
	preload("res://assets/east29_fields/boxwood.res"),
	preload("res://assets/east29_fields/bougainvillea.res"),
	preload("res://assets/east29_fields/myrtle.res"),
	preload("res://assets/east29_fields/hostas.res")
]
const DIST=[113.,86.,126.,113.,219.,117.]
# Front shade, avenue habit, fringe species, blossom colour and planting interval.
const PALETTE={
	207:["camphor","myrtle","bamboo",.09,12.7],
	208:["willow","camphor","willow",.426,11.5],
	209:["camphor","cedar","willow",.124,14.6],
	210:["willow","myrtle","bamboo",.893,12.3],
	211:["camphor","willow","cedar",.221,11.5],
	212:["cedar","camphor","cedar",.719,12.9],
	213:["myrtle","camphor","bamboo",.617,11.9],
	214:["camphor","cedar","cedar",.17,12.],
	215:["camphor","camphor","cedar",.067,14.6],
	216:["coconut","camphor","bamboo",.471,13.6],
	217:["banyan","coconut","banyan",.24,11.4],
	218:["coconut","coconut","banyan",.53,12.4],
	219:["coconut","camphor","coconut",.814,13.1],
	220:["banyan","myrtle","bamboo",.391,12.2],
	221:["coconut","coconut","banana",.116,10.8],
	222:["myrtle","coconut","banyan",.694,12.4],
	223:["coconut","myrtle","coconut",.296,13.7],
	224:["camphor","camphor","bamboo",0.37,12.8],
	225:["willow","camphor","willow",0.65,12.1],
	226:["myrtle","camphor","cedar",0.16,11.6],
	227:["cedar","cedar","bamboo",0.03,10.6],
	228:["cedar","myrtle","cedar",0.68,13.9],
	229:["myrtle","willow","bamboo",0.82,9.8],
	230:["camphor","myrtle","bamboo",0.75,13.7],
	231:["coconut","banyan","coconut",0.32,12.4],
	232:["banyan","coconut","banana",0.43,12.9],
	233:["cedar","myrtle","cedar",.04,15.5],
	234:["myrtle","willow","cedar",.27,13.1],
	235:["myrtle","myrtle","cedar",.47,17.3],
	236:["cedar","myrtle","willow",.53,16.1],
	237:["cedar","cedar","myrtle",.9,13.9],
	238:["myrtle","cedar","cedar",.77,16.5],
	239:["myrtle","myrtle","cedar",.24,16.8],
	240:["cedar","myrtle","cedar",.11,17.5],
	241:["phoenix","olive","stonepine",.63,16.9],
	242:["olive","cypress","corkoak",.95,18.3],
	243:["cypress","olive","corkoak",.23,17.5],
	244:["willow","olive","stonepine",.14,16.6],
	245:["phoenix","phoenix","olive",.56,15.1]
}
# Positions use metres to the right and forward from each arrival.
# The front edge of each gate and the first pedestrian crossing stay clear.
# A last value of 2 marks a raised, flowering bed with its own collision.
const COURT={
	207:[[-7.1,5.81,"camphor",.91,1],[5.6,5.92,"myrtle",1.,2],[9.67,3.3,"bamboo",.71,0]],
	208:[[-7.,4.9,"willow",.83,0],[5.61,5.86,"myrtle",.87,2],[9.2,8.3,"willow",.91,0]],
	209:[[-6.7,5.6,"cedar",.78,0],[-8.1,10.9,"cedar",.93,0],[6.78,6.6,"camphor",.83,1]],
	210:[[-6.6,6.2,"willow",.92,1],[6.87,8.7,"willow",1.,1],[5.07,4.5,"myrtle",.61,2]],
	211:[[-7.61,6.1,"camphor",.87,1],[5.3,5.5,"myrtle",.96,2],[9.41,6.1,"willow",.89,0]],
	212:[[-5.96,6.9,"cedar",.761,0],[7.26,5.7,"cedar",.92,0],[10.,8.71,"cedar",1.17,0]],
	213:[[-5.31,6.17,"myrtle",.79,2],[6.41,6.11,"myrtle",1.11,1],[10.,5.47,"camphor",1.,0]],
	214:[[-6.37,6.4,"myrtle",1.,2],[6.37,6.4,"myrtle",1.,2],[-10.1,6.41,"cedar",.97,1],[10.1,6.41,"cedar",.97,1]],
	215:[[-7.12,6.41,"camphor",.91,1],[6.1,5.83,"cedar",.72,1]],
	216:[[-6.1,6.3,"coconut",1.,2],[-9.,9.7,"coconut",.89,1],[5.81,6.9,"myrtle",.75,2]],
	217:[[-7.9,7.2,"banyan",.83,0],[5.9,7.34,"coconut",.89,2],[8.7,9.64,"coconut",1.,1]],
	218:[[-5.,3.,"coconut",.93,2],[5.,6.,"banyan",.91,1],[5.3,-3.2,"coconut",.97,0]],
	219:[[-6.71,6.7,"coconut",.93,1],[6.7,7.9,"coconut",.79,0],[10.6,7.01,"coconut",1.06,0]],
	220:[[-7.61,7.01,"banyan",.81,0],[5.1,5.8,"myrtle",.81,2],[8.31,7.6,"bamboo",.71,0]],
	221:[[-5.1,5.81,"coconut",.71,2],[5.1,5.81,"coconut",1.,2],[-7.7,10.6,"coconut",1.03,0],[7.67,10.6,"coconut",.89,0]],
	222:[[-5.71,5.8,"myrtle",1.,1],[8.,6.7,"banyan",.91,0],[5.6,8.1,"myrtle",.81,2]],
	223:[[-5.7,6.1,"myrtle",1.,2],[6.,5.5,"coconut",.79,1],[9.3,7.6,"coconut",1.09,0]],
	224:[[-6.06,6.2,"camphor",0.89,1],[7.8,5.5,"camphor",1,2],[-8.13,12.43,"camphor",0.87,0]],
	225:[[-6.19,6.2,"willow",0.89,1],[7.8,5.69,"camphor",1,2],[-8.13,12.43,"willow",0.87,0]],
	226:[[-6.32,6.2,"myrtle",0.89,1],[7.8,5.88,"camphor",1,2],[-8.13,12.43,"myrtle",0.87,0]],
	227:[[-6.45,6.2,"cedar",0.89,1],[7.8,6.07,"cedar",1,2],[-8.13,12.43,"cedar",0.87,0]],
	228:[[-6.58,6.2,"cedar",0.89,1],[7.8,6.26,"myrtle",1,2],[-8.13,12.43,"cedar",0.87,0]],
	229:[[-6.71,6.2,"myrtle",0.89,1],[7.8,6.45,"willow",1,2],[-8.13,12.43,"myrtle",0.87,0]],
	230:[[-6.84,6.2,"camphor",0.89,1],[7.8,6.64,"myrtle",1,2],[-8.13,12.43,"camphor",0.87,0]],
	231:[[-6.97,6.2,"coconut",0.89,1],[7.8,6.83,"banyan",1,2],[-8.13,12.43,"coconut",0.87,0]],
	232:[[-7.1,6.2,"banyan",0.89,1],[7.8,7.02,"coconut",1,2],[-8.13,12.43,"banyan",0.87,0]]
}
const TURNAROUND=[
	Vector2(7008.,844.),Vector2(5084.,1152.),Vector2(6320.,1440.),
	Vector2(5473.,2096.),Vector2(7695.,1440.),Vector2(7022.,249.),
	Vector2(9360.,2982.),Vector2(9347.,3012.),Vector2(2144.,4740.)
]
const SHADE_SIZE={"stonepine":.79,"phoenix":.89,"olive":.91,"cypress":.82,"corkoak":.76,"camphor":.741,"cedar":.832,"bamboo":.657,"banyan":.614,"willow":.769,"coconut":.876,"myrtle":.916,"banana":.914}
var w
var town
var props
var fields
var rng=RandomNumberGenerator.new()
var models=[]
var obstacles={}
var roads={}
var avenues=[]
var jobs={}
var entries=[]
var audit=false
var counts={}
var near={}
var center:Vector2
var limits:Vector2
var entrance:Vector2
var view:Vector2
var id=0
var style=[]
var trees=0
var ornaments=0
var published=0

func _init(world,county,property,agriculture,record:bool=false):
	audit=record
	w=world
	town=county
	props=property
	fields=agriculture
	if not town:return
	var previous=fields.rng.state
	_materials()
	_access()
	for j in Sites.TOWNS.size()-6:
		id=207+j
		if not PALETTE.has(id):continue
		style=PALETTE[id]
		var p=w.land.ibera.pads[id-241] if id>=241 else (w.land.marches.pads[id-233] if id>=233 else w.land.east.pads[town.PAD[j]])
		center=Vector2(p[0],p[1])
		limits=Vector2(p[2],p[3])
		entrance=Sites.pos(id)
		var bearing=deg_to_rad(Sites.TOWNS[id-Sites.FIRST][3])
		view=Vector2(-sin(bearing),-cos(bearing))
		rng.seed=413317+id
		counts[id]={"trees":0,"pots":0,"vines":0,"hedges":0,"wells":0,"arrival":0}
		if id in COURT:_forecourt()
		else:
			var right=Vector2(-view.y,view.x)
			for side in [-1.,1.]:
				for step in [4.,9.,17.]:
					var q=entrance+right*(side*(5.8+step*.13))+view*step
					if _shade(q,style[0] if side<0. else style[1],true,1.01,INF,side>0.):counts[id].arrival+=1
		_frontage()
		_roadside()
		_walls()
		_fringe()
		_publish()
	fields.rng.state=previous
	obstacles.clear()
	roads.clear()
	avenues.clear()
	near.clear()
	print("NURSERY ",trees," shade trees, ",ornaments," garden details, ",published," batches")

func _materials():
	for j in MESH.size():
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/east29_crops_plaza.gdshader")
		mat.set_shader_parameter("granite",preload("res://assets/concrete_pavement_02_Diffuse.jpg"))
		mat.set_shader_parameter("grain",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
		mat.set_shader_parameter("soil",preload("res://assets/north/rocky_trail_02_Diffuse.jpg"))
		mat.set_shader_parameter("reach",DIST[j])
		fields.climate(mat)
		var mesh=MESH[j].duplicate()
		mesh.surface_set_material(0,mat)
		models.append(mesh)

func _flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func _xyz(q:Vector2)->Vector3:return Vector3(q.x,w.height(q.x,q.y),q.y)
func _cell(p:Vector2)->Vector2i:return Vector2i(floori(p.x/CELL),floori(p.y/CELL))
func _square(c:Vector2,rad:float)->Rect2:return Rect2(c-Vector2.ONE*rad,Vector2.ONE*(2.*rad))

func _stamp(grid:Dictionary,box:Rect2,data):
	var a=_cell(box.position)
	var b=_cell(box.end)
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var key=Vector2i(x,z)
			if not grid.has(key):grid[key]=[]
			grid[key].append(data)

func _block(box:Rect2):
	_stamp(obstacles,box.grow(3.27),box)

func _access():
	for area in preload("res://scripts/east29_crops_shores.gd").service_zones():_block(area.grow(1.47))
	for box in town.corners:
		if box is Rect2:_block(box)
	for p in TURNAROUND:_block(_square(p,5.31))
	_block(_square(Vector2(9085.,4256.),14.31))
	for note in town.notes:_block(_square(_flat(note[0]),1.71))
	for p in town.lamps:_block(_square(_flat(p),.83))
	for entry in town.stands:_block(_square(_flat(entry[0]),1.671))
	for group in fields.blockers.values():
		for plant in group:
			var at=_flat(plant[0])
			if (at.x>4096. or at.y>4096.) and not (absf(at.x-7008.)<668. and absf(at.y-1440.)<565.):
				_block(_square(at,2.51))
	for plan in fields.plots:
		var frame:Basis=plan.frame.basis
		var half=(_flat(frame.x).abs()*plan.size.x+_flat(frame.z).abs()*plan.size.y)*.5
		_block(Rect2(_flat(plan.center)-half,half*2.).grow(.673))
	for job in fields.requests:
		if not job[0]:continue
		var line=job[2]
		for j in range(1,line.size()):
			var a=_flat(line[j-1])
			var b=_flat(line[j])
			var rim=job[3]*.5+(.63 if job[1]=="levee" else 1.42)
			_block(Rect2(a,Vector2.ZERO).expand(b).grow(rim))
	for sector in PALETTE:
		for item in props.by_site.get(sector,[]):
			var front=_flat(item.front)
			var gate=_flat(item.entry)
			var forecourt=9.61 if item.kind in ["garage","warehouse"] else 6.367
			var width=3.671 if item.kind in ["garage","warehouse"] else 1.893
			_block(Rect2(gate,Vector2.ZERO).expand(gate+front*forecourt).grow(width))
	for spot in preload("res://scripts/east29_walks.gd").SPOTS.values():
		var eye=Vector2(spot[1],spot[2])
		var yaw=deg_to_rad(spot[3])
		var front=Vector2(-sin(yaw),-cos(yaw))
		for i in 4:_block(_square(eye+front*(i*4.42),2.5+i*.66))
	for road in w.land.east.routes.values()+w.land.marches.routes.values()+w.land.ibera.routes.values():
		var path:PackedVector3Array=road.line
		var width=WIDTH[road.kind]
		var length=.0
		for j in range(0,path.size()-1,3):
			var a=_flat(path[j])
			var b=_flat(path[mini(path.size()-1,j+3)])
			var len_m=a.distance_to(b)
			if len_m<.02:continue
			var box=Rect2(a,Vector2.ZERO).expand(b).grow(width+7.3)
			_stamp(roads,box,[a,b,width])
			avenues.append([a,(b-a)/len_m,len_m,width,length])
			length+=len_m

func _road_clear(p:Vector2,pad:float)->bool:
	var key=_cell(p)
	if not roads.has(key):return true
	for row in roads[key]:
		var q=Geometry2D.get_closest_point_to_segment(p,row[0],row[1])
		if q.distance_squared_to(p)<pow(row[2]+pad,2.):return false
	return true

func _room(q:Vector2,pad:float,gap:float,tree:bool=false)->bool:
	if id in [224,227] and town.precinct.has(id):
		var design=town.precinct[id]
		var rect=design[0]
		var local=q-center
		var clearance=pad+3.8
		if rect.grow(clearance).has_point(local) and not rect.grow(-clearance).has_point(local):return false
		if absf(local.x-design[1])<19.+pad and absf(local.y-rect.position.y)<15.+pad:return false
		if design.size()>3 and absf(local.x-design[3])<19.+pad and absf(local.y-rect.end.y)<15.+pad:return false
	var border=limits-(q-center).abs()
	if minf(border.x,border.y)<pad+.97:return false
	var relative=q-entrance
	var along=relative.dot(view)
	if along> -2.3 and along<15. and absf(relative.cross(view))<2.31+.089*along+pad:return false
	var key=_cell(q)
	if obstacles.has(key):
		for box in obstacles[key]:
			if box.grow(pad).has_point(q):return false
	if near.has(key):
		for slot in near[key]:
			var span=slot.y+gap
			if (slot.x-q.x)*(slot.x-q.x)+(slot.z-q.y)*(slot.z-q.y)<span*span:return false
	if id>=233:
		if id==242 and q.x< -3420. and q.y>5975.:return false
		if id==243 and q.y<4840. and absf(q.x+2032.)<10.:return false
		if id==241 and absf(q.x+2936.)<9. and q.y<4936.:return false
		if id==245 and absf(q.y-6128.)<9. and q.x> -768.:return false
		if id==234 and absf(q.x-10016.)<7. and q.y> -2096.:return false
		if id==244 and absf(q.x+1174.)<7. and q.y>5277.:return false
		if w.land.apron(q.x,q.y):return false
	if not _road_clear(q,pad+.731):return false
	var p=_xyz(q)
	if p.y< -4.19:return false
	if not fields.free_at(p,pad):return false
	if props.contains(p,pad):return false
	if tree:
		var slope=fields.surface(p)
		if slope.x*slope.x+slope.z*slope.z>.179:return false
	return true

func _reserve(p:Vector2,gap:float):
	_stamp(near,_square(p,gap+3.19),Vector3(p.x,gap,p.y))

func _queue(q:Vector2,kind,spin:float,size:Vector3,shade:Color):
	var key=Vector2i(floori(q.x/91.),floori(q.y/91.))
	if not jobs.has(key):jobs[key]=[]
	jobs[key].append([_xyz(q),kind,spin,size,shade])
	if audit:entries.append([id,kind,q])

func _tone()->Color:
	return Color(rng.randf_range(.13,.91),clampf(style[3]+rng.randf_range(-.113,.116),.01,.99),rng.randf(),1.)

func _shade(q:Vector2,kind:String,well:bool=false,scale:float=1.,yaw:float=INF,bloom:bool=false)->bool:
	var gap=1.963 if kind!="myrtle" else 1.391
	var pad=.991 if well else .69
	if kind in ["camphor","banyan","stonepine","corkoak"]:
		pad=1.937
		gap=2.826
	elif kind in ["willow","coconut","phoenix","olive"]:pad=1.38
	if bloom:pad=maxf(1.33,pad)
	if not _room(q,pad,gap,true):return false
	_reserve(q,gap)
	if not is_finite(yaw):yaw=rng.randf_range(-PI,PI)
	var rise=SHADE_SIZE[kind]*scale*rng.randf_range(.917,1.087)
	var hue=_tone()
	_queue(q,MYRTLE if kind=="myrtle" else kind,yaw,Vector3.ONE*rise,hue)
	if well:
		var size=1.14 if kind in ["banyan","corkoak","stonepine"] else rng.randf_range(.821,1.)
		if bloom:size=rng.randf_range(.921,1.117)
		_queue(q,BLOOM if bloom else CURB,rng.randf_range(-PI,PI),Vector3(size,1. if bloom else .83,size),hue)
		counts[id].wells+=1
		ornaments+=1
	trees+=1
	counts[id].trees+=1
	return true

func _garden(q:Vector2,kind:int,yaw:float,size:Vector3)->bool:
	var pad=.46 if kind==POT else (.37 if kind==HEDGE else .168)
	var gap=.451 if kind==POT else (.562 if kind==HEDGE else .88)
	if not _room(q,pad,gap):return false
	if kind==VINE:
		var tangent=Vector2(cos(yaw),-sin(yaw))
		for side in [-1.,1.]:
			if not _room(q+tangent*side*size.x*1.21,pad,.17):return false
	_reserve(q,gap)
	_queue(q,kind,yaw,size,_tone())
	ornaments+=1
	if kind==POT:counts[id].pots+=1
	elif kind==HEDGE:counts[id].hedges+=1
	else:counts[id].vines+=1
	return true

func _publish():
	fields.rng.seed=id*4191
	var before=fields.tiles
	for key in jobs:
		var anchor=(Vector2(key)+Vector2.ONE*.5)*91.
		fields.center=_xyz(anchor)
		for row in jobs[key]:
			var p=row[0]
			var which=row[1]
			var yaw=row[2]
			var size=row[3]
			var tint=row[4]
			if which is String:
				fields.plants.tree(fields,which,p,yaw,size.x,{"autumn":.13+.34*tint.b})
			else:
				fields.place(models[which],p,yaw,size,DIST[which]+29.,which!=CURB,tint)
				if which==POT:fields.trunk(p,.289*size.x,.629*size.y)
				if which==MYRTLE:fields.trunk(p,.193*size.x,2.193*size.y)
				if which==BLOOM:fields.trunk(p,1.123*size.x,.336)
		fields.emit("Planting_%d"%id)
	jobs.clear()
	published+=fields.tiles-before

func _forecourt():
	var lateral=Vector2(-view.y,view.x)
	for slot in COURT[id]:
		var side=signf(slot[0])
		var opening=atan2(-lateral.y*side,lateral.x*side)
		for shift in [Vector2.ZERO,Vector2(1.6,-.3),Vector2(2.37,2.11),Vector2(4.7,-1.61)]:
			var q=entrance+lateral*(slot[0]+side*shift.x)+view*(slot[1]+shift.y)
			if _shade(q,slot[2],slot[4]>0,slot[3],opening,slot[4]==2):
				counts[id].arrival+=1
				break

func _frontage():
	for lot in props.by_site.get(id,[]):
		if lot.kind in ["containers","warehouse","tank","crane","highrise","office","tower","turbine","shed"]:continue
		var x=_flat(lot.tr.basis.x)
		var z=_flat(lot.front)
		var place=_flat(lot.center)
		var row=place+z*(lot.size.y*.5+1.13)
		var garden=lot.kind in ["casa","azulejo","capela","bodega","moinho","tasca","chalet","hut","inn","cheese","home","courtyard","farm","arcade","noodle","mart","shop","clinic"]
		for side in [-1.,1.]:
			var corner=row+x*side*maxf(2.61,lot.size.x*.5-1.12)
			if garden and rng.randf()<.719:
				_garden(corner,POT,rng.randf_range(.0,TAU),Vector3.ONE*rng.randf_range(.831,1.193))
			if rng.randf()<.43 and not lot.kind in ["garage","containers","warehouse"]:
				var shade=corner+z*3.917
				var kind=style[0] if rng.randf()<.469 else style[1]
				_shade(shade,kind,true,.889,atan2(-z.y,z.x))

func _roadside():
	var interval=style[4]
	for entry in avenues:
		var q0:Vector2=entry[0]
		var delta=(q0-center).abs()-limits
		if maxf(delta.x,delta.y)>26.:continue
		var along:Vector2=entry[1]
		var side=Vector2(-along.y,along.x)
		var lane=entry[3]
		var chain=entry[4]
		var distance=fposmod(interval*.43-chain,interval)
		while distance<entry[2]:
			var p=q0+along*distance
			var index=roundi((distance+chain)/interval)
			for sign_dir in [-1.,1.]:
				var shoulder=lane+3.237+rng.randf_range(-.14,.27)
				var q=p+side*sign_dir*shoulder+along*(.39*sign_dir)
				var kind=style[1]
				if index%5==1 and id not in [214,218,221]:kind=style[0]
				var row=(q-entrance).length()<92. or id in [214,215,218]
				var lean=atan2(-side.y*sign_dir,side.x*sign_dir)
				_shade(q,kind,row,1.,lean+rng.randf_range(-.316,.293))
				if not row or index%3==1:continue
				var yaw=atan2(-along.y,along.x)
				for j in 3:
					var hedge=q+along*(interval*.493+(j-1)*1.377)
					_garden(hedge,HEDGE,yaw,Vector3(.889,rng.randf_range(.527,.793),.759))
			distance+=interval

func _walls():
	for lot in props.by_site.get(id,[]):
		if lot.kind not in ["casa","azulejo","tasca","bodega","moinho","chalet","hut","inn","cheese","home","courtyard","farm","arcade","slab","shop","mart","noodle","clinic","office"]:continue
		var household=lot.kind in ["casa","azulejo","chalet","hut","home","courtyard","farm"]
		var x=_flat(lot.tr.basis.x)
		var z=_flat(lot.front)
		var base=_flat(lot.center)
		var yaw=atan2(z.x,z.y)
		if household or lot.kind in ["slab","office"]:
			var width=minf(27.,lot.size.x)
			var n=maxi(1,floori(width/1.489))
			var row=base-z*(lot.size.y*.5+1.157)
			for j in n:
				if absf(j+.5-n*.5)<1.03:continue
				var q=row+x*(j+.5-n*.5)*1.462
				_garden(q,HEDGE,yaw,Vector3(.939,rng.randf_range(.697,1.137),.89))
		for side in [-1.,1.]:
			var tangent=x*side
			var spin=yaw+side*PI*.5
			if household and lot.kind not in ["chalet","hut"]:
				for angle in [-.284,.249]:
					var wall=base+tangent*(lot.size.x*.5+.291)+z*(lot.size.y*angle)
					_garden(wall,VINE,spin,Vector3(1.,.796 if lot.kind!="farm" else .994,.891))
			var grove=base+tangent*(lot.size.x*.5+3.439)+z*lot.size.y*.071
			if rng.randf()<.573:_shade(grove,style[0] if household else "myrtle",false,.816)
			if not household and rng.randf()<.53:
				for j in 4:
					var plant=base+tangent*(lot.size.x*.5+1.153)+z*((j-1.5)*1.413)
					_garden(plant,HEDGE,spin,Vector3(.93,rng.randf_range(.51,.779),.761))

func _fringe():
	var gap=13.71 if id not in [209,214,215] else 17.44
	var nx=ceili(limits.x*2./gap)
	var nz=ceili(limits.y*2./gap)
	for i in nx:
		for j in nz:
			var local=Vector2(i+.5-nx*.5+rng.randf_range(-.37,.37),j+.5-nz*.5+rng.randf_range(-.37,.37))*gap
			var q=center+local
			var band=limits-local.abs()
			var outer=minf(band.x,band.y)<31.
			if id>=233 and not outer and rng.randf()<.69:continue
			if local.length()<41. or (q-entrance).length()<28.:continue
			if id in [214,215] and not outer:continue
			if id in [216,223] and local.x>38.:continue
			if id==219 and local.y>51.:continue
			if id==221 and absf(local.x)<27. and local.y<.0:continue
			var swath=.5+.29*sin(local.x*.063+local.y*.079)+.21*cos(local.x*.136-local.y*.041)
			if rng.randf()>(.266 if outer else .097)+swath*(.741 if outer else .469):continue
			var kind=style[2] if rng.randf()<.659 else style[0]
			var height=rng.randf_range(.781,1.197)
			if not _shade(q,kind,false,height):continue
			if rng.randf()<.613 and kind in ["bamboo","willow","cedar","coconut","banana"]:
				var angle=rng.randf_range(-PI,PI)
				for k in 2:
					var shift=Vector2.from_angle(angle+k*2.47)*rng.randf_range(4.3,6.21)
					_shade(q+shift,kind,false,height*rng.randf_range(.69,.97))
