extends "res://scripts/south_craft.gd"
# A moored wooden fishing lugger. The deck, gunwale and hull share frames,
# so the ropes follow the rise of the bow and the stern stays broad.
const KEEL="483c33"
const LINEN="e8d6ab"
const HEMP="bf9a67"
const TRIM="253a37"
const HULLS=["27625c","a53f29","234366"]
const LETTERING=["海 萤 丸","朝   凪","潮   见"]
const PLANKS=["b5814c","90623b","a87249","a77248"]
var home
var variant=0
var heading=.0
var size=1.
var hull
var cabin
var stick=[]
var cords=[]
var landing=[]
var banner
var raised
var bounds
var mast

func _init(parent,kit,id,shore,anchor,angle,factor):
	super(parent,kit)
	home=anchor
	variant=id
	heading=angle
	size=factor
	random.seed=7838+id
	root.transform=Transform3D(Basis(UP,heading).scaled_local(Vector3.ONE*size),home)
	materials.wood=materials.trim.duplicate()
	materials.wood.uv1_world_triplanar=false
	materials.wood.uv1_scale=Vector3.ONE*.694
	materials.steel=materials.iron
	var skin=ShaderMaterial.new()
	skin.shader=preload("res://scripts/south_hull.gdshader")
	skin.set_shader_parameter("cedar",k.mats.wood.albedo_texture)
	skin.set_shader_parameter("oxidation",k.mats.rust.albedo_texture)
	skin.set_shader_parameter("paint",Color(HULLS[id]))
	skin.set_shader_parameter("belt",Color(LINEN))
	materials.hull=skin
	_keel()
	_trim()
	if id!=2:
		_wheelhouse()
		_gear()
	else:_oars()
	_moor(shore)
	bounds=StaticBody3D.new()
	bounds.name="Mooring"
	shore.add_child(bounds)
	bounds.global_transform=Transform3D(Basis(UP,angle),home)
	k.solid(UP*.348*size,Vector3(2.638,2.507,8.871)*size,bounds)
	k.solid(Vector3(.0,.472,-4.446)*size,Vector3(1.423,2.103,1.821)*size,bounds)
	flush()

func _beam(u):
	var t=clampf(u,.0,1.)
	return .043+1.489*(1.-pow(1.-t,3.366))*(1.-.152*pow(t,3.3))

func _up(u):
	return 1.293+.657*pow(1.-u,5.)+.21*pow(u,7.)

func _hull(u,q,side):
	var width=_beam(u)*(.063+.937*pow(maxf(.0,sin(q*1.431)),.693))
	var keel=-1.029+.717*pow(1.-u,4.)+.481*pow(u,3.)
	return Vector3(width*side,lerpf(keel,_up(u),q),lerpf(-4.786,4.834,u)-.727*pow(1.-u,8.)*q+.319*q*pow(u,8.))

func _keel():
	limit=419.
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	var vs=PackedVector3Array()
	var ns=PackedVector3Array()
	var uvs=PackedVector2Array()
	var ids=PackedInt32Array()
	var sections=34
	var rows=10
	for sign0 in [-1.,1.]:
		for i in range(sections+1):
			var u=i/float(sections)
			for j in range(rows+1):
				var q=j/float(rows)
				var p=_hull(u,q,sign0)
				var x=_hull(u+.001,q,sign0)-_hull(u-.001,q,sign0)
				var y=_hull(u,q+.001,sign0)-_hull(u,q-.001,sign0)
				var idx=vs.size()
				vs.append(p)
				ns.append(y.cross(x).normalized()*sign0)
				uvs.append(Vector2(u,q))
				if i>0 and j>0:
					var a=idx-rows-2
					var b=idx-1
					if sign0>0.:ids.append_array(PackedInt32Array([a,b,idx,a,idx,a+1]))
					else:ids.append_array(PackedInt32Array([a,idx,b,a,a+1,idx]))
	data[Mesh.ARRAY_VERTEX]=vs
	data[Mesh.ARRAY_NORMAL]=ns
	data[Mesh.ARRAY_TEX_UV]=uvs
	data[Mesh.ARRAY_INDEX]=ids
	hull=ArrayMesh.new()
	hull.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	emit(hull,ZERO,Basis.IDENTITY,WHITE,"hull")
	for j in rows:
		var v0=_hull(1.,j/float(rows),1.)
		var v1=_hull(1.,(j+1)/float(rows),1.)
		var mid=v0.lerp(v1,.5)
		mid.x=.0
		board(mid,Vector3(v1.x*2.,v1.y-v0.y+.008,.134),HULLS[variant] if j<7 else LINEN,"enamel",Basis(EAST,.134))
	for i in sections:
		var u0=i/float(sections)
		var u1=(i+1)/float(sections)
		var a=_hull(u0,1.,1.)
		var b=_hull(u1,1.,1.)
		for s in [-1.,1.]:
			a.x=absf(a.x)*s
			b.x=absf(b.x)*s
			beam(a,b,.146,.132,KEEL,"wood")
			beam(a+UP*.057,b+UP*.057,.157,.061,OAK,"wood")
			if i%3==1:
				strip(a-_up(u0)*UP*.294,a+UP*.099,.069,BEAM_COLOR(),"wood")
		var length=b.z-a.z
		var width=_beam((u0+u1)*.5)*1.926
		# Flat working deck, except for a short raised foredeck.
		var y=1.043+.286*(1.-smoothstep(.073,.241,u1))
		board(Vector3(.0,y,(a.z+b.z)*.5),Vector3(width,.106,length-.004),PLANKS[i%4],"wood")
	var prow=_hull(.0,.0,.0)
	var stem=_hull(.0,1.,.0)
	beam(prow,stem+UP*.183,.139,.17,KEEL,"wood")
	board(Vector3(.0,1.426,5.11),Vector3(2.642,.11,.178),OAK,"wood")

func BEAM_COLOR():
	return "633d26"

func _trim():
	limit=94.
	for s in [-1.,1.]:
		for z in [-3.071,-1.874,1.089,2.331,3.683]:
			var point=Vector3(_beam((z+4.82)/9.614)*s,1.272,z)
			var tire=point+Vector3(s*.177,-.37,.0)
			hoop(tire,.28,.083,INK,EAST,"cloth")
			hoop(tire,.284,.039,"46413b",EAST,"cloth")
			for j in [-1.,1.]:
				var q=point+SOUTH*j*.147+UP*.177
				rod(q,tire+UP*.189,.017,HEMP,"cloth")
				pole(q,.048,.031,BRASS,"bronze")
		var step=Vector3(1.481*s,.746,.095)
		board(step,Vector3(.074,.369,1.802),HULLS[variant],"enamel")
		text(LETTERING[variant],step+EAST*s*.061,.229,RICE,PI*.5*s,true)
		for j in [-1.,1.]:
			var p=Vector3(1.163*s,1.438,3.776*j)
			pole(p,.236,.072,SLATE0(),"iron")
			pole(p+UP*.119,.043,.136,GOLD,"bronze")
			if j>0:
				for i in range(5):hoop(p+UP*.039*i,.262+i*.019,.024,HEMP,UP,"cloth")

func SLATE0():return "36444b"

func _wheelhouse():
	limit=207.
	var q=Vector3(.0,1.096,-1.846)
	var color=HULLS[variant]
	board(q+UP*.413,Vector3(2.033,.78,2.163),LINEN,"enamel")
	board(q+UP*.116,Vector3(2.088,.239,2.211),color,"enamel")
	board(q+UP*.811,Vector3(2.174,.106,2.296),TRIM,"wood")
	board(q+UP*1.721,Vector3(2.363,.186,2.541),LINEN,"enamel")
	board(q+UP*1.817,Vector3(2.413,.058,2.572),color,"enamel")
	for sign0 in [-1.,1.]:
		var p=q+UP*1.261+EAST*sign0*.951
		board(p,Vector3(.027,.786,2.023),GLASS,"glass")
		board(q+UP*1.261+SOUTH*sign0*1.026,Vector3(1.899,.786,.039),GLASS,"glass")
		for offset in [-1.,-.337,.337,1.]:
			board(p+SOUTH*offset,Vector3(.086,.817,.079),TRIM,"wood")
			board(q+Vector3(offset*.942,1.261,sign0*1.026),Vector3(.081,.826,.09),TRIM,"wood")
		var anchor=q+EAST*1.141*sign0+UP*1.931
		pole(anchor,.144,.099,INK,"iron")
		pole(anchor+UP*.098,.107,.073,"b94834" if sign0<0. else "3e935f","lamp")
		for z in [-.94,-.537]:
			var side=q+SOUTH*z+EAST*sign0*1.049+UP*.517
			pole(side,.051,.133,TRIM,"enamel",EAST)
			hoop(side+EAST*.039*sign0,.126,.024,BRASS,EAST)
		board(q+UP*.388+SOUTH*1.102+EAST*.571*sign0,Vector3(.591,.537,.067),color,"wood")
		for z in [-2.981,-1.457,.0,1.817,3.064]:
			var p0=Vector3(sign0*_beam((z+4.817)/9.616),1.612,z)
			pole(p0,.546,.023,LINEN,"iron")
		for i in range(5):
			var u=i/5.
			var v=(i+1)/5.
			var a=-2.981+6.045*u
			var b=-2.981+6.045*v
			var pa=Vector3(sign0*_beam((a+4.817)/9.616),1.874,a)
			var pb=Vector3(sign0*_beam((b+4.817)/9.616),1.874,b)
			rod(pa,pb,.024,LINEN,"iron")
	hoop(q+Vector3(.373,1.027,-.379),.26,.026,BEAM_COLOR(),SOUTH,"wood")
	rod(q+Vector3(.373,1.027,-.379),q+Vector3(.373,.777,-.784),.049,SLATE0())
	for i in range(5):
		var a=Vector3(cos(TAU*i/5.),sin(TAU*i/5.),.0)*.264
		rod(q+Vector3(.373,1.027,-.379),q+Vector3(.373,1.027,-.379)+a,.016,GOLD,"bronze")
	cabin=lamp(q+UP*1.46,.872,3.497,"ffab57")
	var radar=q+Vector3(.032,1.934,-.162)
	pole(radar,.19,.263,LINEN,"enamel")
	pole(radar+UP*.117,.085,.329,TRIM,"iron")
	banner=pivot(radar+UP*.197,"Antenna")
	fixture(banner,ZERO,Vector3(.893,.086,.121),LINEN,.13,.422)
	fixture(banner,EAST*.347,Vector3(.051,.096,.137),color,.26,.394)

func _gear():
	limit=181.
	mast=Vector3(.0,4.816,.073)
	var foot=Vector3(.0,1.144,.071)
	rod(foot,mast,.073,CEDAR_COLOR(),"wood")
	rod(mast,mast+UP*1.319,.031,INK)
	for sx in [-1.,1.]:
		var q=Vector3(sx*1.16,1.398,3.611)
		rod(mast,q,.014,HEMP,"cloth")
		rod(mast,Vector3(sx*1.126,1.541,-3.314),.013,HEMP,"cloth")
		rod(mast-UP*.227,mast+EAST*.841*sx-UP*.227,.031,METAL)
		var top=mast+EAST*.829*sx-UP*.324
		pole(top,.158,.119,INK,"iron")
		oval(top-UP*.126,Vector3(.213,.17,.209),SUN,"lamp")
		markers.append(top)
	var davit=Vector3(.72,3.711,3.114)
	rod(foot+UP*.21,davit,.071,SLATE0())
	rod(mast+UP*.058,davit,.023,KNOT_COLOR(),"cloth")
	rod(davit,davit-UP*1.136,.019,HEMP,"cloth")
	hoop(davit-UP*1.243,.093,.021,INK,SOUTH,"iron")
	cloth(mast+Vector3(.464,.441,.0),.937,.622,HULLS[variant])
	rod(mast+UP*.774,mast+UP*.774+EAST*.96,.021,METAL)
	for j in range(4):
		var box=Vector3(-.71+(j%2)*1.118,1.33,1.048+floorf(j*.5)*1.443)
		board(box,Vector3(.957,.451,.989),SEA if j%2 else INDIGO,"enamel")
		for h in [-.149,.227]:
			board(box+UP*h,Vector3(.986,.048,1.031),LINEN,"enamel")
		for i in range(-2,3):
			board(box+SOUTH*i*.187,Vector3(.991,.347,.048),TRIM,"enamel")
		if j==0:
			for i in range(9):
				hoop(box+UP*(.274+i*.039),.332+.041*sin(i),.021,HEMP,UP,"cloth")
		else:
			for i in range(11):
				var buoy=box+Vector3(between(-.372,.374),between(.236,.379),between(-.374,.363))
				sphere(buoy,.107,"dd6428" if i%3 else LINEN,"enamel")
	for i in range(7):
		var p=Vector3(-.421+.142*i,1.267,4.139)
		hoop(p,.157,.027,HEMP,EAST,"cloth")

var markers=[]
func CEDAR_COLOR():return "755130"
func KNOT_COLOR():return "6d543b"

func _oars():
	limit=117.
	for z in [-3.192,-1.354,.674,2.629]:
		var width=2.*_beam((z+4.81)/9.616)
		board(Vector3(.0,1.147,z),Vector3(width,.086,.423),OAK,"wood")
	for s in [-1.,1.]:
		var p=Vector3(s*.877,1.317,1.139)
		rod(p-SOUTH*2.719,p+SOUTH*2.539,.047,OAK,"wood")
		oval(p+SOUTH*2.179,Vector3(.328,.084,1.12),FLOORBOARD_COLOR(),"wood")

func FLOORBOARD_COLOR():return "895639"

func _moor(shore):
	if variant==0:
		landing=[Vector3(80.474,-5.362,2684.954),Vector3(85.157,-5.386,2676.826)]
		stick=[Vector3(-1.234,1.546,3.783),Vector3(1.177,1.543,-3.783)]
	elif variant==1:
		landing=[Vector3(91.22,-5.347,2690.039),Vector3(85.196,-5.302,2680.061)]
		stick=[Vector3(.997,1.449,-3.741),Vector3(-1.06,1.439,3.712)]
	else:
		landing=[Vector3(74.31,-5.561,2697.997),Vector3(79.463,-5.389,2697.946)]
		stick=[Vector3(-1.178,1.454,3.718),Vector3(1.094,1.486,-3.819)]
	for i in 2:
		var line=[]
		for j in 6:line.append(fixture(shore,ZERO,Vector3.ONE,KNOT_COLOR(),.0,.806,"pipe"))
		cords.append(line)

func tick(t,night):
	var air=t*.873+variant*2.894
	var height=.117*sin(air)+.036*cos(t*1.793+variant)
	var turn0=Vector3(.021*cos(air*.743),heading+.016*sin(.623*air),.043*sin(air))
	root.transform=Transform3D(Basis.from_euler(turn0).scaled_local(Vector3.ONE*size),home+UP*height)
	if banner:banner.rotation.y=t*.932
	if cabin:cabin.light_energy=.177+night*.994
	for i in 2:
		var a=root.transform*stick[i]
		var b=landing[i]
		var prev=a
		for j in 6:
			var u=(j+1.)/6.
			var point=a.lerp(b,u)-UP*.237*sin(PI*u)
			var segment=cords[i][j]
			var d=point-prev
			segment.position=(prev+point)*.5
			segment.basis=frame(d).scaled_local(Vector3(.043,d.length()+.009,.043))
			prev=point
