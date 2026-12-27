extends RefCounted
# Fine cover follows the rendered 4 m triangles. The local streams are
# re-created from cell coordinates and never advance the world generator.
const Kit=preload("res://scripts/understory_meshes.gd")
const Alpine=preload("res://scripts/westalpine.gd")
const SIZE=24
const WIDTH=2049
var land
var kit
var roots_mesh:int
var mountain_species:int
var passage
var airfields=false
var grid:PackedFloat32Array
var roads:PackedByteArray
var fine:PackedFloat32Array
var sector:Rect2
var columns=0
var noise:FastNoiseLite
var river:bool
var rng=RandomNumberGenerator.new()
var exclusions=[]
var fast:bool
var traveler=Vector3.INF
var lodge=Vector3.INF
var lodge_heading=0.
var groups={}
var origin:Vector3

func _init(survey,sources):
	land=survey
	grid=land.data
	roads=land.roads
	noise=land.noise
	river=land.has_method("stream_at")
	airfields=land.has_method("apron")
	if land.has_method("stream_sample"):
		fine=land.detail
		sector=land.sector
		columns=land.cells.x
	fast=land.g.fast
	kit=Kit.new(sources,fast)
	roots_mesh=preload("res://scripts/riverbend_floor.gd").new().make(kit)
	mountain_species=preload("res://scripts/westalpine_flowers.gd").new().make(kit,fast)
	passage=preload("res://scripts/understory_passage.gd").new(kit)

func walk(p:Vector3):
	passage.sample(p,land,fast)
	if traveler.distance_squared_to(p)<.0004:return
	traveler=p
	for m in kit.soft:m.set_shader_parameter("traveler",p)

func _clearings(center:Vector2,radius:float):
	exclusions.clear()
	var sites=land.world.get("places")
	if sites:
		for r in sites.no_grass:
			if r[0].distance_to(center)<radius+sqrt(r[1]):
				exclusions.append(r)

func _reserved(x:float,z:float)->bool:
	if absf(z+2832.)<140. and Vector2((x-632.)/1.84,z+2832.).length()<138.:return true
	if absf(x)>4094. or absf(z)>4094.:return true
	if airfields and land.apron(x,z):return true
	if absf(x)<232. and absf(z)<232.:return true
	if x>303. and x<357. and absf(z)<220.:return true
	if absf(x)<585. and z< -1245. and z> -1582.:return true
	if absf(x-648.)<42. and absf(z+1560.)<42.:return true
	if river and land.stream_at(x,z):return true
	for area in exclusions:
		if area[0].distance_squared_to(Vector2(x,z))<area[1]:return true
	return false

func _outside(x:float,z:float)->bool:
	if _reserved(x,z) or land.trail(x,z)<7.3:return false
	if x>274 and x<421 and z> -490 and z<252:return false
	for j in range(1,land.SITES.size()):
		if Vector2(x,z).distance_squared_to(land.SITES[j])<land.RADII[j]*land.RADII[j]*.65:return false
	return true

func _surface(x:float,z:float)->Vector3:
	if absf(x)>4094. or absf(z)>4094.:return Vector3(.0,-98.,.0)
	# (dh/dx, y, dh/dz) for the matching triangle, including the 1 m river survey.
	if sector.has_point(Vector2(x,z)):
		return _triangle(fine,columns,x-sector.position.x,z-sector.position.y,1.)
	return _triangle(grid,WIDTH,x*.25+1024.,z*.25+1024.,.25)

func _triangle(samples:PackedFloat32Array,stride:int,a:float,b:float,unit:float)->Vector3:
	var i=int(b)*stride+int(a)
	a-=floorf(a)
	b-=floorf(b)
	var u=samples[i+1]
	var v=samples[i+stride]
	if a+b<1.:
		var p=samples[i]
		return Vector3((u-p)*unit,p+(u-p)*a+(v-p)*b,(v-p)*unit)
	var q=samples[i+stride+1]
	return Vector3((q-v)*unit,q+(v-q)*(1.-a)+(u-q)*(1.-b),(q-u)*unit)

func _snow(h:float,z:float,x:float)->float:
	if x>=14336. or z>4096.:return .0
	if x>4096.:return smoothstep(665.,774.,h)
	var ridge=1.-smoothstep(280.,530.,Vector2(x,z+1312.).length())
	return maxf(ridge,maxf(smoothstep(2890.,3320.,-z),smoothstep(390.,535.,h)))

func _plant(id:int,x:float,z:float,t:Vector3,span:float,rise:float,tint:Color,sink:float=.012):
	# Keep trunks upright but incline the feet of clumps, logs and rubble.
	var angle=rng.randf()*TAU
	var c=cos(angle)*span
	var s=sin(angle)*span
	var b=Basis(Vector3(c,c*t.x+s*t.z,s),Vector3.UP*rise,Vector3(-s,c*t.z-s*t.x,c))
	# Consume the same placement samples on both sides of a move or
	# demolition, then mask the cabin, front steps and overhanging sprays.
	if absf(x-lodge.x)<11. and absf(z-lodge.z)<11.:
		var q=Vector3(x-lodge.x,0.,z-lodge.z).rotated(Vector3.UP,-lodge_heading)
		var pad=span*.64
		if id==Kit.LOG or id==roots_mesh:pad=1.61*span
		elif id in [Kit.OAK,Kit.BIRCH,Kit.PINE]:pad=1.51*span
		elif id==Kit.RUBBLE:pad=4.4*span
		elif id==Kit.FERN:pad=1.47*span
		elif id==Kit.SEDGE:pad=.14*span
		if absf(q.x)<3.82+pad and q.z> -3.53-pad and q.z<3.93+pad:return
		if absf(q.x)<1.44+pad and q.z>3.51-pad and q.z<6.27+pad:return
	var tr=Transform3D(b,Vector3(x,t.y-sink,z)-origin)
	if not groups.has(id):groups[id]=[[],[]]
	var layer=groups[id]
	layer[0].append(tr)
	layer[1].append(tint)

func _root_collars(tile:Vector2i,roots:Array):
	# This stream is consumed separately so the litter, grass, and
	# collision positions are identical when the quality preset changes.
	if fast:return
	rng.seed=903663+tile.x*71963+tile.y*3739
	for root in roots:
		if root[2]:continue
		var p:Vector3=root[0]
		if _reserved(p.x,p.z) or land.trail(p.x,p.z)<5.8:continue
		var t=_surface(p.x,p.z)
		if t.x*t.x+t.z*t.z>.67:continue
		var size=clampf(root[1],.43,1.36)
		var winter=_snow(p.y,p.z,p.x)
		var rain=land.noise.get_noise_2d(p.x*6.84,p.z*6.84)
		var bloom=1. if rng.randf()<.23+rain*.47 and winter<.27 else .0
		var dye=Color(rng.randf(),winter,bloom,rng.randf_range(.24,.94))
		_plant(roots_mesh,p.x,p.z,t,size,size,dye,.008+.053*winter)

func _debris(tile:Vector2i,roots:Array):
	_root_collars(tile,roots)
	rng.seed=1384101+tile.x*27839+tile.y*713579
	for root in roots:
		var p:Vector3=root[0]
		var rock:bool=root[2]
		var winter=_snow(p.y,p.z,p.x)
		var spruce=p.z< -581. or p.y>96.
		var leaves=Kit.NEEDLES if spruce else Kit.LEAVES
		var radius=clampf(root[1],.6,1.34)
		var count=5 if rock else (10 if fast else 18)
		for j in count:
			var mid=p+Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.43,3.84)*radius
			var t=_surface(mid.x,mid.z)
			if t.y< -4.4 or t.x*t.x+t.z*t.z>.32:continue
			if _reserved(mid.x,mid.z) or land.trail(mid.x,mid.z)<5.:continue
			var c=Color(.66,winter,rng.randf(),1.)
			var span=rng.randf_range(.62,1.37)
			if rock or j==1:
				if rng.randf()<.38:
					_plant(Kit.RUBBLE,mid.x,mid.z,t,.19*span,.22*span,c,.043)
				else:
					_plant(Kit.STONE,mid.x,mid.z,t,.29*span,.23*span,c,.058)
			elif j==2 and rng.randf()<.58 and _outside(mid.x,mid.z):
				# A broken limb, below the height of a walkable step.
				_plant(Kit.LOG,mid.x,mid.z,t,span,.84*span,c,.045+.043*winter)
			elif j<=4 and winter<.24:
				_plant(Kit.FERN,mid.x,mid.z,t,span*.84,span*1.21,c)
			elif winter<.25 or rng.randf()<.22:
				_plant(leaves,mid.x,mid.z,t,span,1.,c,0.)

# Use the new sheet's own triangulation. A short-distance patch takes
# three frames to grow and is deterministic on the ride back.
func _sun_meadow(tile:Vector2i,band:int):
	var sheet=land.sun
	var route=land.world.get("sunroad")
	if not sheet or not route:return
	var stop=-1
	for i in route.anchors.size():
		var q=route.anchors[i]-origin
		if q.x*q.x+q.z*q.z<90.*90.:
			stop=i
			break
	rng.seed=posmod(tile.x*68767+tile.y*79147,17831983)+band*84617
	var grid_size=16 if fast else 24
	var stride=24./grid_size
	var sand=smoothstep(1250.,2850.,-origin.z)*smoothstep(15100.,16500.,origin.x)
	for k in range(band,grid_size*grid_size,3):
		var x=origin.x-12.+(k%grid_size+rng.randf())*stride
		var z=origin.z-12.+(floori(float(k)/grid_size)+rng.randf())*stride
		if x<=14336. or x>=20479. or z<=-4096. or z>=7167.:continue
		if x<15076. and absf(z-3200.)<9.:continue
		if stop>=0:
			var center=route.anchors[stop]
			var local=Vector2(x-center.x,z-center.z).rotated(route.angles[stop]+PI)
			if absf(local.x)<22. and absf(local.y)<22.:continue
			if absf(local.x)<3.4 and local.y>0. and local.y<38.:continue
		var a=(x-14336.)*.25
		var b=(z+4096.)*.25
		var i=floori(b)*sheet.STRIDE+floori(a)
		var roads_here=sheet.track
		var gap=.25*lerpf(lerpf(roads_here[i],roads_here[i+1],a-floorf(a)),lerpf(roads_here[i+sheet.STRIDE],roads_here[i+sheet.STRIDE+1],a-floorf(a)),b-floorf(b))
		if gap<4.94:continue
		var t=_triangle(sheet.data,sheet.STRIDE,a,b,.25)
		if t.y< -4.5 or t.x*t.x+t.z*t.z>.56:continue
		var patch=noise.get_noise_2d(x*12.48,z*12.48)
		if rng.randf()>(.84+patch*.66)*(1.-sand*.89):continue
		var size=clampf(.97+patch*.98,.34,1.44)
		var tone=Color(clampf(.25+sand*.68+patch*.47,.0,1.),.0,rng.randf(),.94)
		var sp=rng.randf()
		if sp<.054 or sand>.67:_plant(Kit.RUBBLE,x,z,t,.134*size,.117*size,tone,.023)
		elif sp<.19 and patch>.03:_plant(Kit.DAISY if x>17150. else Kit.STAR,x,z,t,1.21,size*1.18,tone)
		elif sp<.212 and patch<-.12:_plant(Kit.FERN,x,z,t,.77,size*1.34,tone)
		else:_plant(Kit.GRASS,x,z,t,1.31,size,tone,.007)

func cover(tile:Vector2i,roots:Array,band:int,partial:Dictionary):
	var hamlets=land.world.get("hamlets")
	var paths=hamlets.paths if hamlets else null
	origin=Vector3(tile.x*SIZE+12.,0.,tile.y*SIZE+12.)
	groups=partial
	if origin.x>14322.:
		_sun_meadow(tile,band)
		return groups
	if maxf(absf(origin.x),absf(origin.z))>4112.:return groups
	if absf(origin.x)<220 and absf(origin.z)<220:return groups
	if absf(origin.x-648.)<=30. and absf(origin.z+1560.)<=30.:return groups
	if absf(origin.x)<572. and origin.z< -1257. and origin.z> -1570.:return groups
	_clearings(Vector2(origin.x,origin.z),25.)
	if band==0 and not roots.is_empty():_debris(tile,roots)
	rng.seed=posmod(tile.x*71381+tile.y*37479,8932093)+band*462917
	var ice=_snow(land.height(origin.x,origin.z),origin.z,origin.x)
	var row=21 if fast else 30
	if origin.x< -2052. and not fast and ice<.29:row=33
	if ice>=1.:row=16 if fast else 22
	var stride=24./row
	for i in range(band,row*row,3):
		var x=origin.x-12.+((i%row)+rng.randf())*stride
		var z=origin.z-12.+(floori(float(i)/row)+rng.randf())*stride
		if _reserved(x,z):continue
		var t=_surface(x,z)
		if t.y< -4.4 or t.y>(396. if x< -1984. else 271.):continue
		if x< -2528. and Alpine.water_bounds(x,z) and t.y<72.023:continue
		var gradient=t.x*t.x+t.z*t.z
		if gradient>.52:continue
		var ix=x*.25+1024.
		var iz=z*.25+1024.
		var j=int(iz)*WIDTH+int(ix)
		var a=ix-floorf(ix)
		var b=iz-floorf(iz)
		var trail=.25*lerpf(lerpf(roads[j],roads[j+1],a),lerpf(roads[j+WIDTH],roads[j+WIDTH+1],a),b)
		if trail<4.2 or roads[roundi(iz)*WIDTH+roundi(ix)]<16:continue
		if paths and paths.worn(x,z):continue
		var patch=noise.get_noise_2d(x*14.1,z*14.1)
		var winter=_snow(t.y+patch*7.,z,x)
		var density=smoothstep(-.64,-.15,patch)*(1.-smoothstep(.06,.53,gradient))
		density*=smoothstep(3.6,6.3,trail)*smoothstep(-4.4,-.72,t.y)
		density*=1.-smoothstep(.13,.88,winter)*(.99-.25*smoothstep(.0,.43,patch))
		if rng.randf()>density:continue
		var rough=noise.get_noise_2d(z*4.9,x*4.9)
		var shade=clampf(.28+noise.get_noise_2d(x,z)*1.4,0.,1.)
		var dry=clampf(.14+.61*smoothstep(221.,662.,-x)+rough*.72-.27*shade+winter,.0,1.)
		if x< -1984.:
			dry=lerpf(dry,clampf(.18+rough*.71+.52*winter,.0,1.),smoothstep(1984.,2179.,-x))
		var vigor=clampf(.91+.84*patch,.36,1.39)
		var h=rng.randf_range(.74,1.39)*vigor*(1.-.24*shade)*(1.-.36*winter)
		var width=rng.randf_range(.86,1.37)
		var tone=Color(dry,winter,rng.randf(),1.-.14*shade)
		var choice=rng.randf()
		if x< -1984. and Alpine.meadow(x,z):
			_plant(Kit.GRASS,x,z,t,width,.133,tone,.009)
			continue
		if x>357. and x<394. and z>57. and z<111.:
			h*=.52
			choice=1.
		# The white avens and blue trumpets form neighbouring drifts on
		# grazed slopes. Taller racemes favour the moister lower meadow.
		if x< -2048. and winter<.28 and patch>-.211 and t.y>52. and t.y<278.:
			var pollen=noise.get_noise_2d(x*9.28+687.,z*9.28)
			var buds=.052+.17*smoothstep(-.133,.425,pollen)
			if choice<buds:
				var kind=0
				if rough+tone.b*.196>.183:kind=1
				elif rough<-.087 and shade<.63:kind=2
				if tone.b<.137:kind=0
				var scale=clampf(.76+.41*h,.76,1.41)
				_plant(mountain_species+kind,x,z,t,width*.94,scale,tone,.01)
				continue
		if winter>.35:
			if choice<.044:
				_plant(Kit.STONE,x,z,t,width*.22,h*.14,tone,.06)
			else:
				_plant(Kit.GRASS,x,z,t,width*.58,h*.92,tone,.04)
		elif choice<.045 and shade>.33 and patch>-.045 and winter<.21:
			_plant(Kit.FERN,x,z,t,width*.79,h*1.45,tone)
		elif choice<.101 and patch>-.05 and absf(rough)>.137 and winter<.21:
			if rough>0.:
				_plant(Kit.DAISY,x,z,t,width*1.03,h*1.26,tone)
			else:
				_plant(Kit.STAR,x,z,t,width*.95,h*1.03,tone)
		elif choice<.137 and patch>-.074:
			_plant(Kit.SEDGE,x,z,t,width*2.38,h*2.6,tone)
		elif choice<.141 and patch<.01:
			_plant(Kit.RUBBLE,x,z,t,width*.124,h*.149,tone,.021)
		else:
			_plant(Kit.GRASS,x,z,t,width,h,tone,.004)
	return groups

func fringe(cell:Vector2i,center:Vector3,stems:Array):
	# Young trees gather in broken groups a few metres from a parent tree.
	# Their positions are independent from the shorter-lived grass patches.
	origin=center
	groups={}
	_clearings(Vector2(origin.x,origin.z),64.)
	rng.seed=7399285+cell.x*89263+cell.y*267013
	for id in 4:
		for tr in stems[id]:
			var p=tr.origin+origin
			var winter=_snow(p.y,p.z,p.x)
			if rng.randf()<.21+.28*winter:continue
			var q=p+Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(1.4,6.5)
			var count=rng.randi_range(2,5)
			for j in count:
				var x=q.x+rng.randf_range(-3.1,3.1)
				var z=q.z+rng.randf_range(-3.1,3.1)
				var t=_surface(x,z)
				if t.y< -4.4 or t.x*t.x+t.z*t.z>.47 or not _outside(x,z):continue
				if x< -1984. and (Alpine.meadow(x,z) or (Alpine.water_bounds(x,z) and t.y<72.46)):continue
				var species=Kit.PINE if id in [0,3] else (Kit.BIRCH if id==2 else Kit.OAK)
				var spread=rng.randf_range(.36,1.1)
				var rise=spread*rng.randf_range(.72,1.35)
				if j==0:
					rise*=1.83
					spread*=1.36
				var tint=Color(rng.randf(),winter,rng.randf(),1.)
				_plant(species,x,z,t,spread,rise,tint,.059)
	return groups
