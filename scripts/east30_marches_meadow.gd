extends "res://scripts/east29_crops_shores.gd"
# Local ground cover uses the same draw budget and trampling texture as
# the coast. A deterministic 20 m cell refills without touching save data.
const FLORA=[
	preload("res://assets/east30_marches/fescue.res"),
	preload("res://assets/east30_marches/marguerite.res"),
	preload("res://assets/east30_marches/gentian.res"),
	preload("res://assets/east30_marches/buttercup.res"),
	preload("res://assets/east29_fields/reedbed.res")
]
const ROW=2561
var pools:PackedFloat32Array
var grit:PackedByteArray

func _init(w,g,parent:Node3D,coast):
	super(w,g,parent,w.land.marches)
	root.name="AlpineWildflowers"
	pools=survey.pools
	grit=survey.banks
	for source in FLORA:
		var mesh=source.duplicate()
		mesh.surface_set_material(0,coast.model[0].surface_get_material(0))
		model.append(mesh)
	model.append_array([coast.model[5],coast.model[6]])
	copse=coast.copse
	for pad in survey.pads:
		var half=Vector2(pad[2]+1.04,pad[3]+1.04)
		_reserve(Rect2(Vector2(pad[0],pad[1])-half,half*2.))
	for bridge in survey.spans:_reserve(bridge[4].grow(.84))
	_reserve(Rect2(10009.,-1964.,14.,141.))
	_reserve(Rect2(9712.,-1963.,34.,122.))
	_reserve(Rect2(9726.5,-2104.,3.,156.))
	_reserve(Rect2(9498.,-1868.,804.,48.))
	_reserve(Rect2(11861.,-1093.,22.,71.))
	_reserve(Rect2(4095.,-2331.,71.,22.))

func _make(key:Vector2i):
	var start=Time.get_ticks_usec()
	tiles[key]=[null,0]
	var left=key.x*SIZE
	var top=key.y*SIZE
	var cx=left+SIZE*.5
	var cz=top+SIZE*.5
	var h0=survey.height(cx,cz)
	if h0< -17. or h0>716.:return
	var origin=Vector3(cx,h0,cz)
	var reserved=closed.has(key)
	if reserved:
		var bounds=Rect2(left,top,SIZE,SIZE)
		for area in closed[key]:
			if area.encloses(bounds):return
	var fast=world.g.fast
	var count_side=11 if fast else 16
	var pitch=SIZE/count_side
	var mood=sin(cx*.068+cz*.031)+cos(cx*.021-cz*.127)+.317*cos(cx*.37+cz*.113)
	var cool=h0>311. or mood<-.837
	var flower=2 if cool else (3 if mood>.483 else 1)
	var patch_mix=Vector2i(1 if mood>.26 else 4,5 if mood<-.671 else 6)
	var group={}
	rng.seed=hash([key,193727])
	for n in count_side*count_side:
		var x=left+pitch*(n%count_side+rng.randf_range(.08,.92))
		var z=top+pitch*(n/count_side+rng.randf_range(.08,.92))
		if x<=4096. or z<=-4096. or x>=14335.99 or z>=-1024.01:continue
		if reserved and not _free(key,x,z):continue
		var u=(x-4096.)*.25
		var v=(z+4096.)*.25
		var k=int(v)*ROW+int(u)
		u-=int(u)
		v-=int(v)
		var gap=.25*lerpf(lerpf(roads[k],roads[k+1],u),lerpf(roads[k+ROW],roads[k+ROW+1],u),v)
		if gap<5.78:continue
		var a=heights[k]
		var b=heights[k+1]
		var c=heights[k+ROW]
		var d=heights[k+ROW+1]
		var slope=Vector2(lerpf(b-a,d-c,v),lerpf(c-a,d-b,u))*.25
		if slope.length_squared()>1.09:continue
		var h=lerpf(lerpf(a,b,u),lerpf(c,d,u),v)
		var level=lerpf(lerpf(pools[k],pools[k+1],u),lerpf(pools[k+ROW],pools[k+ROW+1],u),v)
		var beach=h-maxf(-8.,level)
		if beach<-.251:continue
		var kind=0
		var patch=sin(.49*x+.327*z)+.694*cos(.264*x-.421*z)+.571*sin(.93*x-.06*z)
		var seed=rng.randf()
		var near_water=beach<.96 or grit[k]<138
		if near_water:
			kind=4 if seed>.57 and patch>-.717 and h>22. else 5
		elif h>456.+mood*76.:
			if seed<.18+.46*smoothstep(512.,642.,h):continue
			if seed>.789:kind=5
			elif patch>.955:kind=2
		elif seed<.119-.097*patch and gap>9.:continue
		elif patch>.84 and seed>.536:kind=flower
		elif patch>.691 and seed>.257 and gap<9.94:kind=flower
		elif seed>.956 and patch<-.131 and gap>9. and h<431.:kind=6
		elif gap<7.6 and seed<.396:kind=5
		var high=maxf(.327,.864+.277*seed+.173*patch)
		var width=rng.randf_range(.66,1.19)
		if kind==0:
			width*=1.74 if fast else 1.46
			if gap<8.01 or h>433.:high*=.79
		elif kind==4:
			high*=.84
			width*=.976
		elif kind==5:
			width*=.814 if near_water else .616
			high=width
		elif kind==6:
			high=width
		else:
			width*=1.097
			high*=.934
		var age=clampf(.361+.137*patch+.133*mood,.0,.871)
		var tone=Color(seed,age,.484 if near_water else .021,1.)
		var here=Vector3(x,h-.011,z)-origin
		var angle=rng.randf_range(-PI,PI)
		if kind==0 and h>5. and h<494. and gap>9.1 and not near_water:
			var index=(int((x-4096.)*.125)+int((z+4096.)*.125)*(ROW>>1))<<1
			_shelter(group,index,patch_mix,here,slope,angle,width,high,tone)
		else:_paint(group,kind,here,slope,angle,width,high,tone)
	_finish(key,group,origin,fast,start)
