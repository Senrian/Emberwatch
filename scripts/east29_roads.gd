extends RefCounted
# A single line of street furniture is laid out from the actual road edge,
# between intersections. Kerb ramps and bus swept paths stay clear.
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const SLOTS=[
	[Vector3(6748.,2.5,1139.),PI*.5],
	[Vector3(7304.,2.5,1740.),-PI*.5]
]
const DIR="res://assets/east29/"
const RANGE={
	"lamp":[428.,119.,31.],"lantern":[286.,93.,31.],"signals":[409.,126.,42.],
	"cover":[54.],"drain":[63.],"bollard":[105.],"bin":[147.,58.],"planter":[139.],
	"hydration":[176.,74.,17.],"charging":[112.],"bike":[108.,24.],
	"guard":[82.],"fireplug":[76.],"cabinet":[140.],"flowerbed":[83.]
}
const BOXES={
	"hydration":Vector3(1.22,1.91,.82),"cabinet":Vector3(1.6,1.69,.91),
	"charging":Vector3(.53,1.21,.49),"fireplug":Vector3(.31,.723,.31),
	"lamp":Vector3(.237,5.,.238),"lantern":Vector3(.222,4.22,.228),
	"signals":Vector3(.412,5.71,.41),"bin":Vector3(1.18,1.14,.529),
	"flowerbed":Vector3(2.42,.419,.72)
}
var city
var w
var g
var k
var fields
var root
var skin=[]
var count=0
var base={}
var batches={}
var winds=[-1,-1]
var blend=-1.
var storm=-1.
var lamps=[]
var spots={}
var signals=[]
var curb=[]
var vending=[]
var shade=-1.
var blink=.0
var last=Vector3(1.e6,1.e6,1.e6)
var signs=0
var loads={}
var near={}
var slots=0

func _init(urban):
	city=urban
	root=city.root
	w=urban.w
	g=w.g
	k=urban.k
	fields=city.fields
	for j in 3:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scripts/east29_fittings.gdshader")
		mat.set_shader_parameter("metal",k.mats.rust.albedo_texture)
		skin.append(mat)
	for kind in RANGE:
		for i in RANGE[kind].size():
			var name=kind+["_far","_mid","_near"][i]
			base[name]=load(DIR+("bin_near" if name=="bin_mid" else name)+".res")
	if fields:fields.rng.seed=27641
	for j in range(-6,7):
		for i in range(-6,7):
			k.region=200+(i+6)+(j+6)*13
			var p=Plan.node(i,j)
			if Plan.boulevard(i) and Plan.boulevard(j):intersection(p,i,j)
			if i<6:street(p,i,j,true)
			if j<6:street(p,i,j,false)
			if (i+6)%3==2 or i==6:
				if fields:fields.emit("行道树")
				k.finish(286.)
		k.finish(184.)
	parking()
	forecourts()
	k.finish(174.)
	flush()
	for i in 7:
		var light=OmniLight3D.new()
		light.light_color=Color("ffe1b5") if i%3 else Color("e0f2ff")
		light.omni_range=13.6
		light.omni_attenuation=1.39
		light.visible=false
		root.add_child(light)
		lamps.append(light)
	step(.05,.93)

func put(kind:String,tr:Transform3D,sun:int=0,solid:bool=true):
	var p=tr.origin
	var simple=kind in ["lamp","lantern","signals"]
	var span=348. if simple else 214.
	var key=Vector2i(floori(p.x/span),floori(p.z/span))
	var cell=Vector3((key.x+.5)*span,Plan.BASE,(key.y+.5)*span)
	if solid and BOXES.has(kind):
		var box=BOXES[kind]
		var keep=k.frame
		k.frame=tr
		k.solid(Vector3.UP*box.y*.5,box)
		k.frame=keep
	if kind=="lamp" or kind=="lantern":
		var spot=tr*Vector3(.0,8.21 if kind=="lamp" else 5.76,2.46 if kind=="lamp" else 1.38)
		var q=at(spot)
		if not spots.has(q):spots[q]=[]
		spots[q].append(spot)
	var label=kind+str(sun)+"_"+str(key.x)+"_"+str(key.y)
	if not batches.has(label):batches[label]=[kind,sun,cell,[]]
	tr.origin-=cell
	batches[label][3].append(tr)
	count+=1

func flush():
	for label in batches:
		var group=batches[label]
		var kind=group[0]
		var tr=group[3]
		for i in RANGE[kind].size():
			var mesh=base[kind+["_far","_mid","_near"][i]]
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=mesh
			mm.instance_count=tr.size()
			for j in tr.size():mm.set_instance_transform(j,tr[j])
			var batch=MultiMeshInstance3D.new()
			batch.multimesh=mm
			batch.material_override=skin[group[1]]
			batch.visibility_range_end=RANGE[kind][i]
			batch.visibility_range_end_margin=minf(23.,RANGE[kind][i]*.06)
			batch.position=group[2]
			if i>0 or kind in ["cover","drain","planter","bollard"]:batch.cast_shadow=0
			batch.name=label+"_"+str(i)
			root.add_child(batch)
	batches.clear()

func at(p:Vector3):
	return Vector2i(floori(p.x/92.),floori(p.z/92.))

func frame(p:Vector3,angle:float):
	return Transform3D(Basis(Vector3.UP,angle),p)

func intersection(p,i,j):
	# The same transformation handles all four approaches. +Z faces
	# oncoming traffic and the mast is on its right-hand verge.
	for n in 4:
		var yaw=n*PI*.5
		var ns=n%2==0
		var tr=frame(p,yaw)
		tr.origin=tr*Vector3(8.19,0,-8.67)
		put("signals",tr,2 if ns else 1)
		signals.append([tr.origin,ns])
		var road=city.ROADS[j+6] if ns else city.AVENUES[i+6]
		var prefix="西" if ns else "南"
		var suffix="东" if ns else "北"
		if n>=2:
			var temp=prefix
			prefix=suffix
			suffix=temp
		k.frame=tr
		k.b(Vector3(-.37,3.623,.14),Vector3(2.64,.64,.122),"e3e3d4")
		k.b(Vector3(-.37,3.623,.217),Vector3(2.55,.556,.052),"215c99" if ns else "28745f")
		k.row_label(road,Vector3(-.37,3.64,.244),.302,"f5f7f0",.0,64.)
		k.row_label(prefix+"                         "+suffix,Vector3(-.37,3.654,.246),.146,"fffeda",.0,46.)
		signs+=1
		# Lower island studs and pedestrian guard rails stop before the ramp.
		for d in [1.32,3.9,6.47]:
			put("bollard",frame(tr*Vector3(-.43,.0,-d),yaw))
	k.at()

func prohibited(p):
	for spot in Stops.POINTS:
		if absf(p.x-spot.x)<9.16 and absf(p.z-spot.y)<9.16:return true
	for box in SLOTS:
		if absf(p.x-box[0].x)<6.94 and absf(p.z-box[0].z)<6.41:return true
	for gate in [Vector3(6728,0,1134),Vector3(6728,0,1742),Vector3(7288,0,1139),Vector3(7357,0,1200),Vector3(6659,0,1488)]:
		if absf(p.x-gate.x)<5.61 and absf(p.z-gate.z)<11.9:return true
	return false

func street(p,i,j,horizontal):
	var width=Plan.half(j if horizontal else i)
	var major=width>6.
	var seedno=976+(i+6)*171+(j+6)*37+(0 if horizontal else 86)
	var span=112. if horizontal else 96.
	var tangent=Vector3.RIGHT if horizontal else Vector3.BACK
	var side=Vector3.BACK if horizontal else Vector3.RIGHT
	var z0=.0 if horizontal else PI*.5
	var slot=span*.5
	var center=p+tangent*slot
	put("cover",frame(center+tangent*(4.12+seedno%11)+side*(1.59 if major else -1.89),.0))
	for s in [-1.,1.]:
		var angle=z0+(.0 if s<0 else PI)
		var bank=side*s
		var curbline=center+bank*width
		k.frame=frame(curbline,angle)
		var length=slot-13.44
		k.b(Vector3(0,.036,-.112),Vector3(length*2.,.076,.197),"afa999","wall")
		var x=slot-19.
		for sign_x in [-1.,1.]:
			var foot=curbline+tangent*x*sign_x
			var tr=frame(foot-bank*.23,z0)
			put("drain",tr)
			if not prohibited(foot):put("lamp" if major else "lantern",frame(foot+bank*.627,angle))
		var add=curbline+bank*.619+tangent*11.*s
		if not prohibited(add) and major:put("lamp",frame(add,angle))
		# The street tree grate lies between the kerb and tactile strip.
		# Keep a broad gap at all estate gates, vehicular ramps and stops.
		for offs in ([-28.,-15.,15.,28.] if horizontal else [-22.,22.]):
			var tree_at=curbline+bank*2.37+tangent*offs
			if prohibited(tree_at) or city.props.contains(tree_at,2.1):continue
			if not major and (seedno+int(offs)+int(s))%3==0:continue
			put("planter",frame(tree_at,angle),0,false)
			if fields:
				if fields.groups.is_empty():fields.center=tree_at
				var branch="camphor" if major else ("cedar" if seedno%3 else "camphor")
				fields.plants.tree(fields,branch,tree_at,fields.r(.0,TAU),.774 if branch=="camphor" else .864,{"autumn":.18})
				fields.plants.tuft(fields,tree_at+side*.42,1.,.54)
				fields.plants.tuft(fields,tree_at-side*.428,2.,.54)
		var hydrant=curbline+bank*.624+tangent*(slot-24.)*s
		if not prohibited(hydrant):put("fireplug" if seedno%2 else "bin",frame(hydrant,angle))
		if major or seedno%5==0:
			var q=curbline+bank*3.064-tangent*9.*s
			if not prohibited(q) and not city.props.contains(q,2.2):
				put("cabinet" if seedno%2 else "bin",frame(q,angle))
		if major and seedno%3!=0:
			var rack=curbline+bank*3.11+tangent*21.*s
			if not prohibited(rack) and not city.props.contains(rack,3.22):
				bikes(rack,angle,3+seedno%4)
	k.at()

func bikes(p,angle,num):
	var tr=frame(p,angle)
	for j in num:
		var offset=(j-num*.5)*.652
		var q=tr*Vector3(offset,0,sin(86.*j)*.149)
		var turn=angle+1.31+sin(214.*j)*.054
		put("bike",frame(q,turn),0,false)
	var save=k.frame
	k.frame=tr
	k.solid(Vector3(-.263,.381,.0),Vector3(num*.632,.776,1.29))
	for s in [-1.,1.]:put("guard",frame(tr*Vector3((num+.78)*.324*s-.316,0.,.0),angle+PI*.5))
	k.frame=save

func parking():
	for i in SLOTS.size():
		var tr=frame(SLOTS[i][0],0.)
		var s=1. if i==0 else -1.
		k.frame=tr
		for a in [-1.,1.]:
			k.b(Vector3(0.,.023,a*1.535),Vector3(6.15,.016,.089),"ececdf")
			k.b(Vector3(a*3.021,.023,0.),Vector3(.103,.016,3.06),"ececdf")
			k.b(Vector3(a*1.902,.092,-1.551*s),Vector3(.73,.174,.172),"4b5258")
			k.b(Vector3(a*1.902,.112,-1.551*s),Vector3(.32,.179,.176),"dbb14e")
		put("charging",frame(tr*Vector3(.0,0.,-2.085*s),0. if i==0 else PI))
		k.b(Vector3(-3.42,1.,-1.98*s),Vector3(.063,2.,.063),"898f99","steel","pipe")
		k.b(Vector3(-3.42,2.11,-1.98*s),Vector3(.705,.711,.074),"2371a7")
		k.row_label("P",Vector3(-3.42,2.119,-1.931*s),.49,"f7fafb",0. if i==0 else PI,74.)
		city.props.paint(Vector2(tr.origin.x,tr.origin.z),Vector2(12.,8.))
		k.at()
		k.finish(158.)
		slots+=1

func forecourts():
	for a in city.props.stores:
		if not Plan.blocks(Vector2(a.center.x,a.center.z),9.):continue
		var side=1. if a.index%2==0 else -1.
		var tr=a.tr
		var depth=a.size.y*.5
		if a.kind in ["mart","clinic","arcade"]:
			var point=tr*Vector3(side*(a.size.x*.5-1.27),0.,depth+.59)
			if prohibited(point) or city.props.contains(point,.21):
				point=tr*Vector3(-side*(a.size.x*.5-1.27),0.,depth+.75)
			if prohibited(point) or city.props.contains(point,.21):continue
			put("hydration",Transform3D(tr.basis,point))
			vending.append({"pos":point,"front":a.front,"tr":Transform3D(tr.basis,point),"town":a.town})
		elif a.kind=="shop" or a.kind=="noodle":
			var point=tr*Vector3(side*(a.size.x*.5-1.67),.0,depth+.56)
			if prohibited(point) or city.props.contains(point,.22):continue
			put("flowerbed" if (a.index%5<3) else "bin",Transform3D(tr.basis,point))
	k.at()

func lighting(p,night):
	var center=at(p)
	var active=[]
	for i in range(-1,2):
		for j in range(-1,2):
			var key=center+Vector2i(i,j)
			if not spots.has(key):continue
			for lamp in spots[key]:
				var d=lamp.distance_squared_to(p)
				if d>56.*56.:continue
				active.append([d,lamp])
	active.sort_custom(func(a,b):return a[0]<b[0])
	for i in lamps.size():
		var light=lamps[i]
		if i>=active.size() or night<.055:
			light.visible=false
			continue
		light.position=active[i][1]
		light.visible=true
		light.light_energy=2.31*night*(1.-smoothstep(14.,44.,sqrt(active[i][0])))

func step(dt,day):
	var wet=w.weather.wet
	var night=1.-smoothstep(.018,.648,day)
	var p=g.player.position
	for i in 2:
		var state=Plan.lamp_state(g.clock_s,i==1)
		if winds[i]!=state:
			skin[i+1].set_shader_parameter("lamp_state",state)
			winds[i]=state
	if absf(night-blend)>.016 or absf(wet-storm)>.016:
		for m in skin:
			m.set_shader_parameter("wet",wet)
			m.set_shader_parameter("night",night)
		blend=night
		storm=wet
	blink-=dt
	if blink<=.0 or last.distance_squared_to(p)>81. or absf(shade-night)>.1:
		last=p
		shade=night
		blink=.127 if night>.01 else 1.1
		lighting(p,night)
