extends RefCounted
# Village duck ponds have colonised banks; the working seedling beds
# keep narrow straight levees. All clearance is measured on the survey.
const UP=Vector3.UP
const SOURCES=[
	preload("res://assets/east29_fields/littoral.res"),
	preload("res://assets/east29_fields/beach_stones.res"),
	preload("res://assets/east29_fields/iris.res"),
	preload("res://assets/east29_fields/sedge.res"),
	preload("res://assets/east29_fields/duckweed.res"),
	preload("res://assets/east29_fields/reedbed.res"),
	preload("res://assets/east29_fields/aster.res"),
	preload("res://assets/east29_fields/foxtail.res")
]
enum { EARTH, STONE, IRIS, SEDGE, LENTIL, REED, DAISY, GRASS }
const REACH=[353.,137.,91.,77.,58.,131.,67.,69.]
const SHADE=[false,true,false,false,false,false,false,false]
const KEY={208:2,210:3,211:4}
const CLEAR=[Vector2(4998.,1232.),Vector2(5486.,2129.),Vector2(6926.,322.),Vector2(6888.,1871.)]
var mesh=[]
var rng=RandomNumberGenerator.new()
var active=false
var totals=PackedInt32Array()
var ponds=0

func _init(g):
	var mud=ShaderMaterial.new()
	mud.shader=preload("res://scripts/east29_crops_bank.gdshader")
	mud.set_shader_parameter("earth",preload("res://assets/north/rocky_trail_02_Diffuse.jpg"))
	mud.set_shader_parameter("lawn",preload("res://assets/north/aerial_grass_rock_Diffuse.jpg"))
	mud.set_shader_parameter("furrow",preload("res://assets/north/rocky_trail_02_nor_gl.jpg"))
	mud.set_shader_parameter("granite",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	mud.set_shader_parameter("fissure",preload("res://assets/shoreline/low_tide_rocks_nor_gl.jpg"))
	g.climate(mud)
	var rock=mud.duplicate()
	rock.set_shader_parameter("rocks",true)
	g.climate(rock)
	var stems=ShaderMaterial.new()
	stems.shader=preload("res://scripts/east29_crops_cover.gdshader")
	stems.set_shader_parameter("reach",93.)
	g.climate(stems,true)
	var floating=ShaderMaterial.new()
	floating.shader=preload("res://scripts/east29_crops_lotus.gdshader")
	g.climate(floating)
	for j in SOURCES.size():
		var model=SOURCES[j].duplicate()
		model.surface_set_material(0,[mud,rock,stems,stems,floating,stems,stems,stems][j])
		mesh.append(model)
	totals.resize(mesh.size())

func profile(plan:Dictionary)->int:
	if plan.kind not in ["water","lotus"]:return 0
	var id=plan.get("town",-1)
	if id==209 and plan.size.x>51.:return 0
	if plan.size.x<5. or plan.size.y<5.:return 0
	return KEY.get(id,5)

func reflections(g,material):
	if changed:
		if texture:texture.update(traces)
		else:texture=ImageTexture.create_from_image(traces)
		material.set_shader_parameter("bank_roots",texture)
		changed=false
	if active or ponds<=0 or not texture or not g.plants.horizon:return
	var atlas=g.plants.horizon.material
	if not atlas or not atlas.get_shader_parameter("stand"):return
	material.set_shader_parameter("tree_atlas",atlas.get_shader_parameter("stand"))
	material.set_shader_parameter("willow_span",atlas.get_shader_parameter("spans")[5])
	material.set_shader_parameter("cedar_span",atlas.get_shader_parameter("spans")[4])
	material.set_shader_parameter("near_bank",true)
	active=true

func r(a:float,b:float)->float:return rng.randf_range(a,b)

func clear(g,p:Vector3,radius:float)->bool:
	if not g.free_at(p,radius):return false
	var origin=Vector2(p.x,p.z)
	for spot in CLEAR:
		if origin.distance_squared_to(spot)<(1.836+radius)*(1.836+radius):return false
	return true

func framed(p:Vector3,id:int)->bool:
	if id==2:
		return (p.z>1210. and absf(p.x-5000.87)<3.1) or absf(p.x-5047.)<3.51
	if id==3:return p.x>5479. and p.x<5494. and p.z<2141.
	if id==4:return absf(p.x-6923.)<4.146 and p.z<332.
	return false

func plant(g,kind:int,at:Vector3,yaw:float,size:Vector3,hue:Color):
	g.place(mesh[kind],at,yaw,size,REACH[kind],SHADE[kind],hue)
	totals[kind]+=1

func border(g,plan,id:int,tr:Transform3D,dims:Vector2,base:float):
	ponds+=1
	rng.seed=hash([32273,tr.origin,dims])
	var plant_town=id in [2,3,4]
	var exposed=plan.kind=="water"
	var urban=not plan.has("town")
	for j in 2:
		var length=dims[j]
		var pieces=maxi(2,ceili(length/3.36))
		var span=length/pieces
		var axis=tr.basis.x if j==0 else tr.basis.z
		var crossline=tr.basis.z if j==0 else tr.basis.x
		for sign_dir in [-1.,1.]:
			var outward=crossline*sign_dir
			var along=outward.cross(UP)*-1.
			var yaw=atan2(outward.x,outward.z)
			var center=tr.origin+outward*dims[1-j]*.5
			center.y=base
			var start=center-along*(length*.5)
			var narrow=urban or minf(dims.x,dims.y)<11.
			var factor=.79 if narrow else 1.
			for k in pieces:
				var p=start+along*(k+.5)*span
				var tint=Color(rng.randf(),rng.randf(),.125,1.)
				var scale=Vector3(span+.103,1.,factor)
				if not g.free_at(p,.0):scale.y=.719
				plant(g,EARTH,p,yaw,scale,tint)
			var phase=r(.0,TAU)
			var s=r(.0,.216)
			while s<length:
				var p=start+along*s
				var season=.421+.277*sin(s*.216+phase)
				var mood=sin(.413*s+phase)+.47*cos(1.221*s)+.286*cos(4.117*s+phase)
				var small=framed(p,id)
				var shade=clampf(.821+.171*mood,.57,1.19)
				if clear(g,p,.217):
					var clump=1+rng.randi_range(0,2) if plant_town else 1
					for k in clump:
						var q=p+along*r(-.237,.32)+outward*r(-.189,.417)*factor
						var width=r(.51,1.363)*factor
						var rise=r(.39,1.23)*shade
						q.y=base+r(.036,.119)
						if small:rise*=.413
						var tint=Color(rng.randf(),season,.391,1.)
						var kind=SEDGE if mood>-.196 else GRASS
						if k==0 and mood>.699 and not urban:kind=DAISY
						plant(g,kind,q,r(-PI,PI),Vector3(width,rise,width),tint)
				if (mood<-.671 or s<.511 or s>length-.73) and clear(g,p,.419):
					var amount=1 if s>1.7 and s<length-2.47 else 2
					for k in amount:
						var q=p+outward*r(-.713,.071)*factor+along*r(-.281,.316)
						var height=r(.427,1.09)
						var width=r(.479,1.429)
						q.y=base+.073
						if small:height*=.781
						if narrow:height*=.694
						var size=Vector3(width,height,width*r(.563,.997))
						plant(g,STONE,q,yaw+r(-.79,.713),size,Color(rng.randf(),season,.052,1.))
				var deep=mood>.633 and not small
				var yellow=mood<-.124 and mood>-.49
				if (deep or yellow) and clear(g,p,.437):
					var q=p+outward*r(-1.24,-.266)*factor
					var height=r(.591,1.39)*factor
					var width=r(.44,.94)*factor
					q.y=base+r(-.013,.071)
					if id==4:height*=.914
					var tall=REED if deep else IRIS
					if deep and id==3:height*=1.13
					if urban:height*=.761
					if not exposed and near_pick(q,tr,dims):height*=.31
					plant(g,tall,q,r(-PI,PI),Vector3(width,height,width),Color(rng.randf(),season,.63,1.))
				if mood>-.71 and r(.0,1.)<(.69 if exposed else .45):
					var q=p-outward*r(.646,2.171)*factor
					if clear(g,q,.431):
						q.y=base+.132
						var size=r(.581,1.426)
						plant(g,LENTIL,q,r(-PI,PI),Vector3(size,.99,size),Color(rng.randf(),season,rng.randf(),.0))
				s+=r(.31,.991) if plant_town else r(.61,1.473)

func near_pick(p:Vector3,tr:Transform3D,dims:Vector2)->bool:
	var q=tr.affine_inverse()*p
	if absf(q.x)<1.01 and absf(q.z)>dims.y*.5-2.47:return true
	if absf(q.z)<1.01 and absf(q.x)>dims.x*.5-2.47:return true
	return false

# Each texel looks up the actual willow or cedar nearest a metre of bank.
# The surface shader projects the reflected view onto that tree. Flat
# water never needs to redraw a second camera or copy a screen texture.
const ROWS=[
	[1,1195.,4916.],[1,1227.,4916.],
	[0,5447.,2108.],[0,5366.,2108.],
	[1,315.,6878.],[0,6829.,132.]
]
var traces=Image.create(256,6,false,Image.FORMAT_RGBAF)
var changed=false
var texture:ImageTexture
func register_root(p:Vector3,scale:Vector3,kind:String):
	if p.x<4911. or p.x>6981. or p.z<127. or p.z>2229.:return
	var land=Vector2(p.x,p.z)
	for j in ROWS.size():
		if (j==5)!=(kind=="cedar"):continue
		var axis=ROWS[j][0]
		if absf(land[axis]-ROWS[j][1])>1.31:continue
		var along=land[1-axis]-ROWS[j][2]
		if along<.0 or along>=256.:continue
		var span=3.9 if j==5 else 5.3
		for k in range(maxi(0,floori(along-span)),mini(256,ceili(along+span))):
			var old=traces.get_pixel(k,j)
			var prior=Vector2(old.r,old.g)
			var here=ROWS[j][2]+k+.5
			if old.a>.0 and absf(prior[1-axis]-here)<absf(land[1-axis]-here):continue
			traces.set_pixel(k,j,Color(land.x,land.y,scale.x,scale.y))
			changed=true
