extends "res://scripts/east29_crops_shores.gd"
# A narrow band around the observer. Rain-darkened brome changes into
# poppies above the winery and white sea daffodils in the dunes.
const HERBS=["brome","rockrose","poppy","rosemary","agave","barbaryfig","sandlily"]
const ROW=1025
var pools:PackedFloat32Array
var grit:PackedByteArray
var tide={}
const BEACH=["shale","kelp","drift","mussels"]

func _init(w,g,parent:Node3D,coast):
	super(w,g,parent,w.land.ibera)
	root.name="ClifftopGardens"
	pools=survey.pools
	grit=survey.banks
	for name in HERBS:
		var mesh=load(survey.DIR+name+".res").duplicate()
		mesh.surface_set_material(0,coast.model[0].surface_get_material(0))
		model.append(mesh)
	model.append_array([coast.model[5],coast.model[7],coast.model[8],coast.model[6]])
	copse=coast.copse
	var shore=ShaderMaterial.new()
	shore.shader=preload("res://scripts/east30_ibera_wrack.gdshader")
	shore.set_shader_parameter("chalk",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	shore.set_shader_parameter("pores",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
	shore.set_shader_parameter("cedar",preload("res://assets/models/tree_small_02_tree_small_02_branch_diff.jpg"))
	g.climate(shore)
	for tag in BEACH:
		var mesh=load(survey.DIR+tag+".res").duplicate()
		mesh.surface_set_material(0,shore)
		model.append(mesh)
	var debris=survey.wrack
	for row in range(0,debris.size(),10):
		var key=Vector2i(floori(debris[row+1]/SIZE),floori(debris[row+3]/SIZE))
		if not tide.has(key):tide[key]=PackedInt32Array()
		tide[key].append(row)
	for pad in survey.pads:
		var half=Vector2(pad[2]+1.11,pad[3]+1.11)
		_reserve(Rect2(Vector2(pad[0],pad[1])-half,half*2.))
	for bridge in survey.spans:
		if absf(bridge[2].x*bridge[2].y)<.01:_reserve(bridge[4].grow(.51))
	_reserve(Rect2(-1357.,6569.,493.,79.))
	_reserve(Rect2(-1042.,6506.,101.,91.))
	_reserve(Rect2(-2954.,4687.,36.,146.))
	_reserve(Rect2(-636.,6107.,161.,42.))
	_reserve(Rect2(-2112.,4538.,16.,12.))
	_reserve(Rect2(-3657.,6071.,38.,18.))
	_reserve(Rect2(-1545.,5156.,4.,4.))

func _make(key:Vector2i):
	var start=Time.get_ticks_usec()
	tiles[key]=[null,0]
	var left=key.x*SIZE
	var top=key.y*SIZE
	var cx=left+SIZE*.5
	var cz=top+SIZE*.5
	if cx>10. or cz<4086.:return
	var h0=survey.height(cx,cz)
	if h0< -19.4:return
	var origin=Vector3(cx,h0,cz)
	var reserved=closed.has(key)
	if reserved:
		var bounds=Rect2(left,top,SIZE,SIZE)
		for area in closed[key]:
			if area.encloses(bounds):return
	var fast=world.g.fast
	var side=11 if fast else 15
	var pitch=SIZE/side
	var mood=sin(.0361*cx+.017*cz)+cos(.056*cz-.013*cx)+.371*sin(.172*cx+.236*cz)
	var orchard=absf(cx+1992.)<221. and absf(cz-4936.)<211.
	var shrub=4 if mood>-.47 or h0>66. else 5
	var patch_mix=Vector2i(2 if h0<23. and mood<-.36 else 3,5 if mood<-.941 else (6 if h0>94. else 7))
	var wild=absf(cx+1984.)>249. or absf(cz-4936.)>231.
	var flower=2 if orchard or mood>.913 else (1 if mood>-.41 else 3)
	var west=absf(cx+3648.)<89. and absf(cz-6080.)<41.
	var path=absf(cx+3541.)<149. and absf(cz-6056.)<84.
	path=path or (absf(cx+2011.)<129. and absf(cz-4643.)<226.)
	var group={}
	rng.seed=hash([key,611193])
	for j in side*side:
		var x=left+pitch*(j%side+rng.randf_range(.071,.921))
		var z=top+pitch*(j/side+rng.randf_range(.071,.921))
		if x<=-4095.99 or x>=-.01 or z<=4096.01 or z>=7167.99:continue
		if reserved and not _free(key,x,z):continue
		if path and not survey.trail_room(Vector2(x,z),1.18):continue
		var u=(x+4096.)*.25
		var v=(z-4096.)*.25
		var k=int(v)*ROW+int(u)
		u-=int(u)
		v-=int(v)
		var gap=.25*lerpf(lerpf(roads[k],roads[k+1],u),lerpf(roads[k+ROW],roads[k+ROW+1],u),v)
		if gap<5.79:continue
		var a=heights[k]
		var b=heights[k+1]
		var c=heights[k+ROW]
		var d=heights[k+ROW+1]
		var slope=Vector2(lerpf(b-a,d-c,v),lerpf(c-a,d-b,u))*.25
		var steep=slope.length_squared()
		if steep>1.07:continue
		var h=lerpf(lerpf(a,b,u),lerpf(c,d,u),v)
		var water=lerpf(lerpf(pools[k],pools[k+1],u),lerpf(pools[k+ROW],pools[k+ROW+1],u),v)
		var wet=h-maxf(-8.,water)
		if wet<-.243:continue
		var kind=0
		var volume=sin(.311*x+.139*z)+.817*cos(.136*x-.37*z)+.319*sin(.653*z-.791*x)
		var life=rng.randf()
		var seed=rng.randf()
		if west and h< -1.73 or wet<.51:
			if life<.39:continue
			kind=7
			if h< -3.:
				kind=8+j%2 if seed>.717 else 7
		elif h<2.46:
			if life<.37-.18*volume:continue
			kind=7 if life<.61 else 0
			if volume>.21 and life>.69:kind=6
		elif grit[k]<149 and seed<.311:kind=10
		elif steep>.637:
			if life<.577:continue
			kind=7 if life>.937 else (3 if volume>1.11 else 0)
		elif volume>.469 and seed>.693:
			kind=flower
			if seed>.941 and gap>10.6 and not orchard:kind=shrub
		elif gap<9. and life<.417:kind=7 if seed<.219 else flower
		elif life<.27-.171*volume:continue
		var high=maxf(.439,.834+.279*seed+.119*volume)
		var wide=rng.randf_range(.634,1.21)
		if kind==0:
			wide*=1.86 if fast else 1.516
			high*=.763 if orchard else .941
		elif kind in [4,5]:
			wide*=.794
			high=wide
		elif kind==7:
			wide*=.81 if west else .576
			high=wide
		elif kind>7:high=wide
		else:
			wide*=1.174
			high*=.931
		var age=clampf(.572+.127*volume-.114*mood,.0,.926)
		var tint=Color(seed,age,.316 if wet<1.3 else .039,1.)
		var p=Vector3(x,h-.014,z)-origin
		var angle=rng.randf_range(-PI,PI)
		if kind==0 and h>3.71 and gap>9.2 and wet>1.21 and wild and not path:
			var index=(int((x+4096.)*.125)+int((z-4096.)*.125)*(ROW>>1))<<1
			_shelter(group,index,patch_mix,p,slope,angle,wide,high,tint)
		else:_paint(group,kind,p,slope,angle,wide,high,tint)
	if tide.has(key):
		var items=survey.wrack
		for j in tide[key]:
			if fast and j%30==10:continue
			var kind=int(items[j])
			var p=Vector3(items[j+1],items[j+2]-.009,items[j+3])-origin
			var slope=Vector2(items[j+4],items[j+5])
			var tint=Color(items[j+8],.419,items[j+9],1.)
			_paint(group,kind,p,slope,items[j+6],items[j+7],items[j+7],tint)
	_finish(key,group,origin,fast,start)
