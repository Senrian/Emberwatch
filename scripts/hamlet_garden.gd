extends RefCounted

# A small mapped grove for each neighbourhood. Keep the landing vista and
# service paths open; the canopy is offset from the sightline to the town.
const Borders=preload("res://scripts/garden29_borders.gd")
const WALK=preload("res://scripts/village_routes.gd").ROUTES
const Sites=preload("res://scripts/village_sites.gd")
const Herbs=preload("res://scripts/understory_meshes.gd")
const COLD=["冰脊","冰湖","雪林"]
const MARSH=["海岬","芦岸"]
const BIRCH=0
const MAPLE=1
const LARCH=2
const PEAR=3
const SPRUCE=4
var w
var k
var coast=preload("res://scripts/garden29_coast.gd").new()
var redwoods:Array[Vector4]=[]
var pearl_point=Vector3.ZERO
var pearl_baskets:Array[Vector3]=[]
var orchard
var fields
var plantation
var edge_models={}
var fen
var frost
var woodfall
var shoals=preload("res://scripts/garden29_shoals.gd").new()
var banks=preload("res://scripts/garden29_banks.gd").new()
var aquatic=[]
var hollows
var wood
var floor_layer
var palette=[]
var rng=RandomNumberGenerator.new()
var groups={}
var reservations=[]
var center:Vector3
var clearance=preload("res://scripts/garden29_clearance.gd").new()
var bearing:Transform3D
var to_local:Transform3D
var stall:Vector3
var id:int
var count_by_site={}
var theme=""

func _init(world):
	w=world
	k=world.places.k
	wood=w.trees
	floor_layer=wood.detail
	var near=wood.detail.kit.meshes
	for item in [
		[wood.meshes[4],preload("res://assets/garden29/edge_boulder_01.res")],
		[wood.meshes[5],preload("res://assets/garden29/edge_rock_moss_set_01.res")],
		[near[Herbs.FERN],preload("res://assets/garden29/edge_fern_02.res")],
		[near[Herbs.LOG],preload("res://assets/garden29/edge_dead_tree_trunk.res")],
		[near[Herbs.SEDGE],preload("res://assets/garden29/edge_sedge.res")]]:
		var mesh=item[1].duplicate()
		mesh.surface_set_material(0,item[0].surface_get_material(0))
		edge_models[item[0]]=mesh
	# Keep the original mesh materials and historic seasonal tints unchanged.
	for row in [[2,"9da659","dda247"],[1,"dc6423","a42c19"],[0,"b1ab5f","df8b2d"],[1,"afbf76","c0ac7f"]]:
		var shape=wood.crowns[row[0]].duplicate()
		for surface in 2:
			var mat=shape.surface_get_material(surface).duplicate()
			mat.set_shader_parameter("fixed_tree",true)
			if surface==1:
				mat.set_shader_parameter("base_tint",Color(row[1]))
				mat.set_shader_parameter("burnished",Color(row[2]))
			shape.surface_set_material(surface,mat)
			wood.climates.append(mat)
		palette.append(shape)
	palette.append(wood.meshes[3])
	fields=preload("res://scripts/garden29_fields.gd").new(self)
	plantation=preload("res://scripts/garden29_plantation.gd").new(self)
	hollows=preload("res://scripts/garden29_hollows.gd").new(self)
	frost=preload("res://scripts/garden29_frost.gd").new(self)
	fen=preload("res://scripts/garden29_fen.gd").new(self)
	woodfall=preload("res://scripts/garden29_woodfall.gd").new(self)
	orchard=preload("res://scripts/garden29_orchard.gd").new(self)

func garden(index:int,scenic:Vector3,frame:Transform3D,offset:Vector2,info:Array,base:Transform3D):
	id=index
	theme=info[6]
	center=scenic
	bearing=frame
	to_local=frame.inverse()
	clearance.visit(index)
	stall=base.origin
	rng.seed=892303+id*7159
	groups.clear()
	reservations.clear()
	for area in w.places.no_grass:
		if area[0].distance_squared_to(Vector2(scenic.x,scenic.z))<14400.:reservations.append(area)
	if id==44:reservations.append([Vector2(-3660.,1037.),169.])
	if id==41:reservations.append([Vector2(2510.,621.),12.25])
	if id>=35 and id<=50:
		var plan=Sites.layout(id,w.land)
		var inn=frame*Vector3(-signf(plan[1].x)*12.,0.,9.)
		reservations.append([Vector2(inn.x,inn.z),41.])
		for side in [-1.,1.]:
			var pt=frame*Vector3(side*(22.+3*(id%3)),0.,-35. if id in [36,38,40,42] else 12.)
			reservations.append([Vector2(pt.x,pt.z),25.])
	if id in [23,51,52,53,54,55,56,57]:
		# The chart points to the open channel at these water stops.
		# Plant the opposite bank, leaving ferries and towpaths untouched.
		var bank=frame*Vector3(offset.x,0.,-40. if id!=54 else -48.)
		if id==23:bank=frame*Vector3(27.,0.,-14.)
		bank.y=_surface(bank).y
		scenic=bank
		center=scenic
	var cold=theme in COLD or id in [9,29,38]
	var shore=theme in MARSH
	var species=SPRUCE if cold or shore or theme=="云杉" else BIRCH
	if theme=="秋林":species=MAPLE
	if theme=="花篱" or id==48:species=PEAR
	if id in [9,33,36,39]:species=LARCH
	var angle=frame.basis.get_euler().y+offset.angle()*.25
	_woodland(scenic,angle,species)
	_garden_bed(scenic,angle,cold,shore,6)
	for side in [-1,1]:
		var foot=base*Vector3(side*2.52,0,.2)
		_garden_bed(foot,base.basis.get_euler().y+1.57,cold,shore,1)
	Borders.frame_beds(self,cold,shore)
	hollows.scatter(self)
	_finish("Landscape%03d"%id)
	fields.scatter(self)
	center=scenic
	orchard.scatter(self)
	coast.scatter(self)
	fen.scatter(self)
	banks.scatter(self)
	shoals.site(self)
	frost.scatter(self)
	plantation.scatter(self)
	if id==37:_ice_lake()
	if id==44:preload("res://scripts/garden29_spring.gd").new().make(self)
	if id==47:preload("res://scripts/garden29_giants.gd").new().make(self)
	center=scenic

func _finish(label:String):
	if not count_by_site.has(id):count_by_site[id]=0
	for mesh in groups:
		var row=groups[mesh]
		var node=wood.draw_field(edge_models.get(mesh,mesh),row[0],center,0,row[2],row[3],w.root,row[1])
		node.extra_cull_margin=4.9
		node.name=label+"_"+str(count_by_site[id])
		node.visibility_range_end_margin=clampf(row[2]*.1,1.,22.)
		count_by_site[id]+=row[0].size()
	groups.clear()

func _r(a:float,b:float)->float:
	return rng.randf_range(a,b)

func _surface(p:Vector3)->Vector3:
	return floor_layer._surface(p.x,p.z)

func _open(p:Vector3,padding:float)->bool:
	var flat=Vector2(p.x,p.z)
	if maxf(absf(p.x),absf(p.z))>4043.:return false
	for patch in reservations:
		if flat.distance_squared_to(patch[0])<patch[1]+padding*(2.*sqrt(patch[1])+padding):return false
	if flat.distance_squared_to(Vector2(stall.x,stall.z))<pow(1.97+padding,2.):return false
	if clearance.blocked(flat,padding):return false
	if padding>=.71:
		for route in WALK.get(id,[]):
			var a=Vector2(route.x,route.y)
			var b=Vector2(route.z,route.w)
			var along=Geometry2D.get_closest_point_to_segment(flat,a,b)
			if flat.distance_squared_to(along)<pow(1.22+padding*.59,2.):return false
		if id in [20,21,22] and flat.distance_squared_to(w.land.SITES[id]+Vector2(16.,15.))<pow(4.9+padding,2.):return false
		if id in [14,15] and flat.distance_squared_to(w.land.SITES[id])<pow(31.5+padding,2.):return false
	var local=to_local*p
	if absf(local.x)<2.45+padding and absf(local.z)<16.+padding:return false
	if w.land.trail(p.x,p.z)<3.85+padding:return false
	if p.z< -1170. and w.ridge.zone(p.x,p.z,1.+padding):return false
	if w.land.stream_at(p.x,p.z):return false
	if id>=101 and absf(local.x)<5.+padding:return false
	if id==1 and p.x<369.+padding:return false
	if id>=31 and id<=34:
		if local.z<31.+padding or Borders._apron(id,p):return false
	return true

# Local Y follows a surveyed triangle at the foot of each tuft. Woody
# stems stay vertical, regardless of the slope beneath them.
func _put(mesh:Mesh,p:Vector3,angle:float,wide:float,rise:float,limit:float,shadow:bool,gradient=Vector3.ZERO,tint=Color.WHITE,lean=Vector3.ZERO):
	var c=cos(angle)*wide
	var s=sin(angle)*wide
	var basis=Basis(Vector3(c,c*gradient.x-s*gradient.z,-s),(Vector3.UP+lean)*rise,Vector3(s,s*gradient.x+c*gradient.z,c))
	if not groups.has(mesh):groups[mesh]=[[],[],limit,shadow]
	var row=groups[mesh]
	row[0].append(Transform3D(basis,p-center))
	row[1].append(tint)

func _woodland(p:Vector3,angle:float,species:int):
	var placed=[]
	var count=7 if theme in ["白桦","云杉","秋林","雪林"] else 3
	if id==12:return
	var spacing=3.6 if id>=51 else 5.4
	for j in count*5:
		if placed.size()>=count:break
		var a=angle+j*2.39996
		var q=p+Vector3.RIGHT.rotated(Vector3.UP,a)*(sqrt(j)*spacing*.55)
		if not _open(q,1.36) or not _spacing(q,2.51):continue
		var t=_surface(q)
		if t.y< -6.88 or t.x*t.x+t.z*t.z>.55:continue
		q.y=t.y
		var near=false
		for pos in placed:
			if pos.distance_squared_to(q)<spacing*spacing:near=true
		if near:continue
		placed.append(q)
		var scale=_r(.48,.91) if id<51 else _r(.31,.61)
		if species==PEAR or id in [19,25,26,27]:scale*=.7
		var kind=species if j%4!=3 else (BIRCH if species==MAPLE else SPRUCE)
		orchard.tree(self,kind,q,_r(0.,TAU),scale,_r(.87,1.09)*scale,Vector3.ZERO,Color(_r(.13,.88),.46,rng.randf(),1.))
		for i in 3:
			var seed=q+Vector3.RIGHT.rotated(Vector3.UP,_r(0.,TAU))*_r(.6,1.82)
			var land=_surface(seed)
			if not _open(seed,.05) or absf(land.y-q.y)>1.:continue
			seed.y=land.y-.035
			var brush=Herbs.PINE if kind in [SPRUCE,LARCH] else Herbs.BIRCH
			_put(floor_layer.kit.meshes[brush],seed,_r(0.,TAU),_r(.43,.89),_r(.5,1.36),100.,true,land,Color(rng.randf(),0.,rng.randf(),1.))

func _garden_bed(origin:Vector3,angle:float,cold:bool,shore:bool,beds:int):
	for j in beds:
		var q=origin
		if beds>1:q+=Vector3.RIGHT.rotated(Vector3.UP,_r(0.,TAU))*_r(1.8,7.)
		for i in 22:
			var p=q+Vector3(_r(-1.31,1.31),0.,_r(-.35,.35)).rotated(Vector3.UP,angle)
			if beds>1:
				if not _open(p,.01):continue
			elif Vector2(p.x-stall.x,p.z-stall.z).length()<2.13:continue
			if id>=31 and id<=34 and Borders._apron(id,p):continue
			var surface=_surface(p)
			if surface.y< -7.35 or surface.x*surface.x+surface.z*surface.z>.69:continue
			p.y=surface.y-.013
			if i==0:
				var s=_r(.23,.58)
				_put(wood.meshes[4],p-Vector3.UP*.12,_r(0.,TAU),s,s*.69,107.,true,surface)
				continue
			var type=Herbs.SEDGE
			var wide=_r(1.1,2.)
			var rise=_r(1.46,2.66)
			if not cold and not shore and i%5>0:
				type=[Herbs.STAR,Herbs.DAISY,floor_layer.mountain_species+2][(id+j)%3]
				wide=_r(.53,.98)
				rise=_r(.74,1.27)
			elif cold and i%4==1:
				type=Herbs.PINE
				wide=_r(.26,.58)
				rise=_r(.42,.63)
			elif cold and i%2:continue
			elif shore and i%3==1:
				type=Herbs.FERN
				wide=_r(.35,.69)
				rise=_r(.88,1.19)
			var tint=Color(rng.randf(),.82 if cold else 0.,rng.randf(),1.)
			_put(floor_layer.kit.meshes[type],p,_r(0.,TAU),wide,rise,68.,false,surface,tint)


# The same terrain remains the walking and vehicle collision surface.
# Ice and the pressure ridges sit only on the surveyed flat part.
func _ice_lake():
	var bay=MeshInstance3D.new()
	bay.name="MirrorBay"
	bay.mesh=preload("res://assets/garden29/mirror_bay.res")
	bay.position=Vector3(632.,219.838,-2832.)
	bay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay.visibility_range_end=1100.
	bay.visibility_range_end_margin=53.
	for j in 3:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/garden29_fracture.gdshader") if j==1 else preload("res://scripts/garden29_lake.gdshader")
		mat.set_shader_parameter("snow",preload("res://assets/north/snow_02_Diffuse.jpg"))
		mat.set_shader_parameter("marks",preload("res://assets/north/snow_02_nor_gl.jpg"))
		if j!=1:
			mat.set_shader_parameter("drifts",preload("res://assets/north/snow_field_aerial_Diffuse.jpg"))
			mat.set_shader_parameter("pack_ice",j==2)
			mat.set_shader_parameter("tree_range",63. if w.g.fast else 93.)
			wood.climates.append(mat)
		bay.set_surface_override_material(j,mat)
	w.root.add_child(bay)


# Register only the trunk or embedded stone core with the existing 24 m
# woodland collision stream. Nothing in the garden updates on the CPU.
func _collider(p:Vector3,scale:float,stone:bool):
	var key=Vector2i(floori(p.x/24.),floori(p.z/24.))
	if not wood.near.has(key):wood.near[key]=[]
	wood.near[key].append([p,scale,stone])

func _spacing(p:Vector3,radius:float)->bool:
	var tile=Vector2i(floori(p.x/24.),floori(p.z/24.))
	for i in range(-1,2):
		for j in range(-1,2):
			for item in wood.near.get(tile+Vector2i(i,j),[]):
				var q=item[0]
				if Vector2(p.x-q.x,p.z-q.z).length_squared()<radius*radius:return false
	return true

func pearl_state(opening:float,present:bool,stored:int=0):
	coast.harvest(opening,present,stored)

func step(wave_clock:float):
	if aquatic.is_empty():return
	var p=w.g.player.position
	if p.y>48. or p.z>837. or p.z< -653. or p.x<847. or p.x>1482.:return
	for mat in aquatic:mat.set_shader_parameter("wave_clock",wave_clock)
