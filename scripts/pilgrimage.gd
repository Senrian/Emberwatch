extends RefCounted

# The three northern landmarks use world terrain height as their only datum.
# The outpost journal owns every reward. Replaying the ceremonies is always free.
const IDS=[20,21,22]
const SITES=["辉晶石门","雾泉谷","群星台"]
const ACTIONS=["敲响辉晶","打开温泉水闸","校准浑天仪"]
const AFTER=["再听一次冰壁回声","掬泉取暖","转动星盘"]
const ARCH=preload("res://scripts/pilgrim_ice.gdshader")
const SPRING=preload("res://scripts/pilgrim_water.gdshader")
const MIST=preload("res://scripts/pilgrim_vapour.gdshader")
const LIGHTS=preload("res://scripts/pilgrim_aurora.gdshader")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ZERO=Vector3.ZERO
const GOLD="ce9651"
const RED="8b4631"
const PATINA="39605a"
const HONEY="ffc070"
const BRASS="a8733b"
const PATHS=[Vector3(.0,.8,-1.36),Vector3(1.38,.9,1.34),Vector3(.0,1.0,-1.47)]
var w
var g
var k
var stonekit
var roots=[]
var centers=[]
var warmth=0.0
var _rng=RandomNumberGenerator.new()
var _site:Node3D
var _body:StaticBody3D
var _surfaces={}
var _multis={}
var _metal={}
var _lamps=[]
var _rings=[]
var _amber=[]
var _cliff:ShaderMaterial
var _ice:ShaderMaterial
var _water:ShaderMaterial
var _steam:ShaderMaterial
var _sky=[]
var _sun
var _solar_flare
var _valve:Node3D
var _vents=[]
var _wheel
var _clock=0.0
var _elapsed=[99.0,99.0,99.0]
var _index=-1
var _open=0.
var _orbital=.0
var _glow=.0
var _phase=0
var _ambient=[]
var _tones=[]
var _ripples=[]
var _particles=[]
var _starlight
var _state=[false,false,false]

func _init(world):
	w=world
	g=w.g
	k=w.places.k
	stonekit=w.bastion.k
	_rng.seed=390278
	_materials()
	for i in 3:
		_site=Node3D.new()
		_site.name=["GlacialPass","MistSprings","StarObservatory"][i]
		w.root.add_child(_site)
		var p=w.point(IDS[i])
		p.y=w.height(p.x,p.z)
		_site.position=p
		roots.append(_site)
		centers.append(p)
		_body=StaticBody3D.new()
		_site.add_child(_body)
		match i:
			0:_glacier()
			1:_garden()
			2:_observatory()
		_flush()
		_music(i)
		_site.visible=false
	_site=null
	_body=null

func _materials():
	_cliff=ShaderMaterial.new()
	_cliff.shader=preload("res://scripts/pilgrim_moraine.gdshader")
	_cliff.set_shader_parameter("cliff",load("res://assets/north/rock_face_03_Diffuse.jpg"))
	_cliff.set_shader_parameter("relief",load("res://assets/north/rock_face_03_nor_gl.jpg"))
	_cliff.set_shader_parameter("snow",load("res://assets/north/snow_02_Diffuse.jpg"))
	_ice=ShaderMaterial.new()
	_ice.shader=ARCH
	_ice.set_shader_parameter("fissure",load("res://assets/north/rock_face_03_nor_gl.jpg"))
	_ice.set_shader_parameter("frost",load("res://assets/north/snow_02_Diffuse.jpg"))
	_water=ShaderMaterial.new()
	_water.shader=SPRING
	_water.set_shader_parameter("ripple",load("res://assets/north/snow_02_nor_gl.jpg"))
	_water.set_shader_parameter("bottom",load("res://assets/north/rock_face_03_Diffuse.jpg"))
	_steam=ShaderMaterial.new()
	_steam.shader=MIST
	_steam.set_shader_parameter("whorls",load("res://assets/north/snow_02_Diffuse.jpg"))
	for col in [GOLD,BRASS,PATINA,RED,"47443a","5e402d","70918a","8e7750","d6b77f"]:
		var m=k.mats.rust.duplicate()
		m.albedo_color=Color(col).lightened(.09)
		m.metallic=.63 if col!=PATINA else .36
		m.roughness=.323 if col!=PATINA else .593
		m.uv1_scale=Vector3.ONE*.43
		_metal[col]=m

func _r(a,b):
	return _rng.randf_range(a,b)

func _unit(a):
	return Vector3(cos(a),0,sin(a))

func _dir(v):
	var normal=v.normalized()
	var side=normal.cross(X if absf(normal.y)>.92 else U).normalized()
	return Basis(side,normal,side.cross(normal))

func _col(code,shine=.0):
	if code is Material:return code
	if _metal.has(code) and shine<=0:return _metal[code]
	return k.uniform(code,.1,.61,shine)

func _surface(mat):
	if not _surfaces.has(mat):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		_surfaces[mat]=st
	return _surfaces[mat]

func _face(mat,a,b,c,d,out,tint=Color.WHITE,uv=Rect2(0,0,1,1)):
	var st=_surface(mat)
	var n=(b-a).cross(c-a).normalized()
	if n.length_squared()<.5:n=(c-a).cross(d-a).normalized()
	var flip=n.dot(out)<0
	if flip:n=-n
	if n.length_squared()<.5:n=out.normalized()
	var tangent=n.cross(U if absf(n.y)<.92 else X).normalized()
	var v=[a,b,c,d]
	var tex=[uv.position,Vector2(uv.end.x,uv.position.y),uv.end,Vector2(uv.position.x,uv.end.y)]
	st.set_color(tint)
	st.set_normal(n)
	st.set_tangent(Plane(tangent,1.0))
	for j in ([0,1,2,0,2,3] if flip else [0,2,1,0,3,2]):
		st.set_uv(tex[j])
		st.add_vertex(v[j])

func _stamp(mat,shape,p,size,basis=Basis.IDENTITY):
	var key=[mat,shape]
	if not _multis.has(key):_multis[key]=[]
	_multis[key].append(Transform3D(basis.scaled_local(size),p))

func _round(p,r,h,mat,basis=Basis.IDENTITY):
	_stamp(_col(mat),"round",p,Vector3(2*r,h,2*r),basis)

func _rod(a,b,r,mat):
	if (a-b).length_squared()<.00001:return
	_round((a+b)*.5,r,a.distance_to(b),mat,_dir(b-a))

func _ball(p,r,mat):
	_stamp(_col(mat),"ball",p,Vector3.ONE*2.*r)

func _flush():
	for mat in _surfaces:
		var st=_surfaces[mat]
		st.index()
		var obj=MeshInstance3D.new()
		obj.mesh=st.commit()
		obj.visibility_range_end=680.
		obj.visibility_range_end_margin=33.
		if mat==_water:obj.cast_shadow=0
		_site.add_child(obj)
	_surfaces.clear()
	for key in _multis:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=k.meshes[key[1]]
		var ts=_multis[key]
		mm.instance_count=ts.size()
		for j in ts.size():mm.set_instance_transform(j,ts[j])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=key[0]
		node.visibility_range_end=260.
		node.visibility_range_end_margin=17.
		_site.add_child(node)
	_multis.clear()

func _solid(p,r,h):
	var shape=CollisionShape3D.new()
	shape.shape=CylinderShape3D.new()
	shape.shape.radius=r
	shape.shape.height=h
	shape.position=p
	_body.add_child(shape)

func _slab(p,size,ang=0.):
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.position=p
	shape.rotation.y=ang
	_body.add_child(shape)

func _asset(tag,p,sz=1.,yaw=.0,dist=157.):
	return k.model("@"+tag,p,yaw,Vector3.ONE*sz,dist,_site)

func _lamp(p,c,energy,r):
	var obj=OmniLight3D.new()
	obj.light_color=Color(c)
	obj.light_energy=energy
	obj.omni_range=r
	obj.distance_fade_enabled=true
	obj.distance_fade_begin=48.
	obj.distance_fade_length=28.
	obj.position=p
	_site.add_child(obj)
	return obj

func _lantern(p,scale_v=1.):
	_asset("wooden_lantern_01",p,scale_v,_r(-1.1,1.1),115.)
	_amber.append(_lamp(p+U*.286*scale_v,"ffb361",2.16,5.28*scale_v))
	_ball(p+U*.236*scale_v,.049*scale_v,_col("fac584",2.39))

func _motes(id,p,bounds,color,amount,lifetime,upward,sz):
	var node=GPUParticles3D.new()
	node.amount=amount
	node.lifetime=lifetime
	node.randomness=.568
	node.local_coords=true
	node.position=p
	node.visibility_aabb=AABB(-bounds-Vector3.ONE*6.,bounds*2.+Vector3.ONE*12.)
	node.visibility_range_end=77.
	node.draw_pass_1=QuadMesh.new()
	node.draw_pass_1.size=Vector2.ONE*sz
	var img=GradientTexture2D.new()
	img.width=24
	img.height=24
	img.gradient=Gradient.new()
	img.gradient.colors=PackedColorArray([Color(color),Color(color,0.)])
	img.fill=GradientTexture2D.FILL_RADIAL
	img.fill_from=Vector2(.5,.5)
	img.fill_to=Vector2(.5,.98)
	var mat=StandardMaterial3D.new()
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture=img
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	node.draw_pass_1.material=mat
	node.cast_shadow=0
	var proc=ParticleProcessMaterial.new()
	proc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents=bounds
	proc.gravity=Vector3(.014,upward*.11,0.)
	proc.direction=Vector3(.16,upward,.04)
	proc.spread=27.
	proc.initial_velocity_min=.144
	proc.initial_velocity_max=.657
	proc.scale_min=.24
	proc.scale_max=1.12
	node.process_material=proc
	node.emitting=false
	_particles.append([id,node])
	_site.add_child(node)

# Stagger natural fracture faces, exposing only the upper, snow-retaining ledges.
func _crag(p,r,height,aspect,_material,_snow=true,collide=false):
	var phi=_r(.0,TAU)
	var count=3 if height>3.7 else 2
	for j in count:
		var side=_unit(phi+TAU*j/count)
		var base=p+side*r*(.08 if j==0 else .74)-U*(.32 if j==0 else .28)
		var block=_asset("boulder_01",base,1.0,phi+j*2.12,316.)
		var size=1.0 if j==0 else _r(.37,.78)
		block.scale=Vector3(r*1.796*size,(height+.41)*1.14*size,r*1.326*aspect*size)
		block.rotation.z=.179*sin(phi+j*1.362)
		block.rotation.x=.116*cos(phi-2.8*j)
		for chunk in block.find_children("*","MeshInstance3D",true,false):
			chunk.material_override=_cliff
	if collide:_solid(p+U*height*.383,r*minf(.76,aspect*.81),height*.944)

func _obelisk(base,tip,r,material,tint):
	var axis=(tip-base).normalized()
	var b=_dir(axis)
	var n=6
	var phase=_r(.0,TAU)
	var bend=b.x*r*_r(-.286,.286)
	var prev=[]
	for j in 4:
		var now=[]
		var h=[0.,.183,.775,.999][j]
		var ratio=[.84,1.,.735,.019][j]
		for q in n:
			var d=_unit(q*TAU/n+phase)
			var out=b*d
			var lip=(.047*sin(q*2.376+phase) if j==2 else 0.)
			now.append(base.lerp(tip,h+lip)+out*r*ratio+bend*h*h)
		if j>0:
			for q in n:
				var u=(q+1)%n
				var outward=b*_unit((q+.5)*TAU/n+phase)
				if j==3:outward+=axis*.65
				_face(material,prev[q],prev[u],now[u],now[q],outward,tint)
		prev=now

func _cluster(p,scale_v,count):
	for j in count:
		var h=_r(.77,1.88)*scale_v
		var v=_unit(j*TAU/count+_r(-.11,.23))
		var tip=p+U*h+v*scale_v*_r(.11,.81)
		var start=p+v*_r(.0,.36)*scale_v
		var tint=Color("d4efff") if j%3 else Color("c7fbe4")
		_obelisk(start,tip,_r(.098,.234)*scale_v,_ice,tint)

# The opening is generated as a noncircular barrel vault with a second raised rim.
func _vault(theta,t):
	var z=.41-15.36*t
	var distort=.214*sin(theta*6.17+t*8.4)+.166*cos(t*23.-theta*4.)+.085*cos(t*46.+theta*31.)
	var radius=5.61+distort+.775*cos(t*5.)+.51*sin(t*11.)
	var x=cos(theta)*radius+.71*sin(t*5.4)
	var y=-.206+sin(theta)*(1.57*radius+.46*cos(theta*3.98))+distort
	return Vector3(x,y,z+sin(theta*14.)*.553+sin(theta*5.14+t*6.21)*.48)

func _vault_offset(j,t):
	var theta=j*PI/46.
	var shell=2.54+.433*sin(theta*5.4+t*12.3)+.21*sin(theta*17.67+t*6.2)
	return Vector3(cos(theta)*shell,sin(theta)*(shell*.9),0.)

func _rim(j,t):
	var th=j*PI/46.
	return _vault_offset(j,t)*.57+Z*(.583+sin(th*9.141)*.227)*(1. if t==0.0 else -1.)

func _glacier():
	var shell=[]
	for iz in 32:
		var t=iz/31.
		var row=[]
		for j in 47:
			var theta=j*PI/46.
			row.append(_vault(theta,t))
		if iz>=1:
			for j in 46:
				var theta=(j+.5)*PI/46.
				var outward=Vector3(cos(theta),sin(theta),.0)
				var prev_t=(iz-1)/31.
				var tint=Color(.52,.91,.95,.46+.21*sin(theta*7.))
				_face(_ice,shell[j],shell[j+1],row[j+1],row[j],-outward,tint)
				var cap=k.mats.frost if sin(theta)>.67 else _ice
				_face(cap,shell[j]+_vault_offset(j,prev_t),shell[j+1]+_vault_offset(j+1,prev_t),row[j+1]+_vault_offset(j+1,t),row[j]+_vault_offset(j,t),outward,tint)
		for j in 46:
			if iz not in [0,31]:break
			var theta=(j+.5)*PI/46.
			var outward=Vector3(cos(theta),sin(theta),0.)
			var shift=Z if iz==0 else -Z
			var c=Color(.482,.81,.96,.711)
			var m0=row[j]+_rim(j,t)
			var m1=row[j+1]+_rim(j+1,t)
			_face(_ice,row[j],row[j+1],m1,m0,shift,c)
			_face(_ice,m0,m1,row[j+1]+_vault_offset(j+1,t),row[j]+_vault_offset(j,t),shift,c)
		shell=row
	for q in 178:
		var t=_r(.003,.995)
		if q<54:t=_r(.0,.067)
		var theta=_r(.31,2.832)
		var p=_vault(theta,t)+U*.41
		var h=minf(maxf(.39,p.y-2.92),_r(.77,3.89))
		var radius=_r(.032,.164)*(.78+.21*h)
		_obelisk(p,p+Vector3(_r(-.24,.24),-h,_r(-.19,.19)),radius,_ice,Color("beeeff"))
	for side in [-1,1]:
		for j in 7:
			var t=j/6.
			var p=_vault(0. if side>0 else PI,t)
			_crag(p+Vector3(2.5*side,-.09,0),_r(2.4,3.57),_r(4.59,11.33),1.12,k.mats.slate,true,true)
			_cluster(p+Vector3(-.67*side,-.175,0),_r(.86,1.848),6)
		for j in 9:
			var a=_r(.1,2.69)
			var p=Vector3(side*_r(12.4,16.1),0.,_r(-12.,2.1))
			_crag(p,_r(1.4,3.1),_r(2.,8.),_r(.72,1.29),k.mats.slate,true,true)
		for j in 13:
			var p=Vector3(side*_r(3.38,6.05),-.15,_r(-12.,7.95))
			_asset("boulder_01",p,_r(.56,1.52),j*.62)
		for j in 5:
			var p=Vector3(side*3.41,.26,-j*3.64)
			var light=_lamp(p,"62cfff" if j%2 else "70f8da",2.16,5.3)
			_lamps.append([light,j*3.64])
		_ice_pier(Vector3(3.4*side,0,3.4))
		_ice_pier(Vector3(3.18*side,0,-10.38))
		_cluster(Vector3(side*5.2,-.09,5.32),1.35,8)
	# Crystal resonator and protective bronze caps.
	var stone=Vector3(0,.0,-1.36)
	_round(stone+U*.16,.86,.32,stonekit.mats.rock)
	_round(stone+U*.372,.746,.117,PATINA)
	_round(stone+U*.465,.64,.106,GOLD)
	_solid(stone+U*.498,.737,1.3)
	_cluster(stone+U*.466,.99,11)
	_obelisk(stone+U*.49,stone+U*2.616,.328,_ice,Color("e6fffa"))
	for j in 9:
		var d=_unit(j*TAU/9.)
		_rod(stone+d*.567+U*.38,stone+d*.428+U*1.117,.036,BRASS)
		_ball(stone+d*.428+U*1.117,.064,_col("f7da9c",1.35))
	_lamps.append([_lamp(stone+U*1.68,"70fafd",2.7,4.81),.0])
	_motes(0,Vector3(0,4.2,-6.3),Vector3(4.25,3.92,8.84),"beeefa",405,7.3,-.73,.063)

func _ice_pier(p):
	_round(p+U*.308,.478,.615,k.mats.block)
	_round(p+U*.63,.53,.096,BRASS)
	_lantern(p+U*.695,1.36)
	_solid(p+U*.45,.393,1.01)


# Thermal pools. Draw the sinter lip and the water from the same polar curve.
func _shore(center,r,ang):
	var q=_unit(ang)
	var scale_v=1.+.062*sin(ang*4.3)+.039*cos(ang*7.+.4)+.027*cos(ang*12.+1.)
	return center+Vector3(q.x*r.x,0.,q.z*r.y)*scale_v

func _basin(center,r,steps,rocks):
	var lip=stonekit.mats.trail
	for j in steps:
		var a=j*TAU/steps
		var b=(j+1)*TAU/steps
		var u=_shore(center,r,a)
		var v=_shore(center,r,b)
		for q in range(6):
			var lo=q/6.
			var hi=(q+1)/6.
			_face(_water,center.lerp(u,lo),center.lerp(v,lo),center.lerp(v,hi),center.lerp(u,hi),U,Color.BLACK,Rect2(j/float(steps),lo,1./steps,hi-lo))
		var up=_unit(a)
		var vp=_unit(b)
		var height=.098+.046*sin(a*7.)
		var next_h=.098+.046*sin(b*7.)
		var mid=u+up*.132+U*height
		var end=v+vp*.132+U*next_h
		var hue=Color("bea788") if j%3 else Color("d6c0a3")
		_face(lip,u-U*.052,v-U*.052,end,mid,U-up,hue)
		_face(lip,mid,end,end+vp*.354,mid+up*.354,U,hue)
		_face(k.mats.slate,mid+up*.354,end+vp*.354,v+vp*.676-U*(center.y+.184),u+up*.676-U*(center.y+.184),U+up)
		if rocks and j%2==0:
			if absf(u.x)<1.8 and u.z>-.4:continue
			var pos=u+up*_r(.12,.57)
			_asset("boulder_01",pos-U*.235,_r(.47,1.025),a)
		if rocks and j%4==0:
			if absf(u.x)<2.7 and u.z>-.4:continue
			_asset("sedge",u+up*.73-U*.18,_r(2.1,4.71),_r(-PI,PI),84.)
	for j in range(11 if rocks else 6):
		var base=center+Vector3(_r(-.74,.74)*r.x,.0,_r(-.62,.62)*r.y)
		var spray=QuadMesh.new()
		var h=_r(1.74,4.24)
		spray.size=Vector2(_r(2.52,6.13),h)
		var obj=MeshInstance3D.new()
		obj.mesh=spray
		obj.material_override=_steam
		obj.cast_shadow=0
		obj.visibility_range_end=159.
		obj.extra_cull_margin=3.4
		obj.position=base+U*(h*.442)
		_site.add_child(obj)

func _spout(p,width,h,z):
	for j in 11:
		var side=(j-5)*width/10.
		var a=p+X*side
		var b=p+X*(side+width*.119)
		for q in range(12):
			var u=q/12.
			var v=(q+1)/12.
			var x=Vector3(.022*sin(j*3.73),-h*u*u,z*u)
			var y=Vector3(.022*sin(j*3.73),-h*v*v,z*v)
			_face(_water,a+x,b+x,b+y,a+y,Z+U,Color.RED,Rect2(0,u*.74,.86,.064))
	_motes(1,p+Vector3(.0,-h*.96,z),Vector3(width*.49,.041,.16),"cffbea",65,.83,.72,.078)

func _garden():
	_basin(Vector3(0,.182,-3.71),Vector2(5.89,5.44),78,true)
	_basin(Vector3(-4.26,1.13,-10.41),Vector2(3.24,2.67),46,false)
	_basin(Vector3(5.052,.802,-9.85),Vector2(2.71,2.43),42,false)
	_solid(Vector3(-4.26,.488,-10.41),2.79,.991)
	_solid(Vector3(5.052,.35,-9.85),2.33,.744)
	_spout(Vector3(-3.76,1.164,-7.93),1.38,1.016,1.36)
	_spout(Vector3(4.57,.837,-7.69),.78,.712,1.1)
	# Pale mineral ridges sit above the moss, with spring vents breaking through.
	for j in 18:
		var t=j/17.
		var p=Vector3(-12.2+t*24.4,0,-10.7-4.66*sin(t*PI)+_r(-.832,.832))
		_crag(p,_r(1.66,3.39),_r(2.55,7.269),_r(.9,1.62),k.mats.slate,true,true)
	for side in [-1,1]:
		for j in 9:
			var p=Vector3(side*_r(8.8,12.4),-.056,_r(-9.5,4.4))
			_crag(p,_r(.78,2.72),_r(.9,4.85),_r(.6,1.38),k.mats.moss,true,true)
		for j in range(7):
			var p=Vector3(side*_r(5.92,8.421),-.056,_r(-9.22,2.8))
			_asset("fern_02",p,_r(.61,1.76),_r(-PI,PI),81.)
		for j in 5:
			var p=Vector3(side*_r(3.946,6.74),-.012,_r(.34,4.44))
			_asset("flower_heliophila",p,_r(.41,.82),_r(-PI,PI),86.)
		var side_x=side*4.66
		_asset("rock_moss_set_01",Vector3(side_x*1.63,.0,.48),.67,side*.54)
		_asset("dead_tree_trunk",Vector3(side_x,.124,3.97),1.162,side*.161)
		_lantern(Vector3(3.244*side,.09,2.83),1.28)
		_lantern(Vector3(side_x,1.184,-11.431),1.28)
		_lamp(Vector3(2.62*side,.72,-3.27),"56ded1",1.83,6.726)
	# Landing above the shallows. Narrow planks, wet rails and copper fasteners.
	for j in range(19):
		var z=5.762-.338*j
		var y=clampf((5.89-z)*.104,.008,.229)
		var p=Vector3(.0,y,z)
		_stamp(k.mats.boards,"box",p,Vector3(_r(2.672,2.82),.114,.32),Basis(Vector3.UP,_r(-.009,.009)))
		for side in [-1,1]:
			_round(p+Vector3(1.164*side,.063,.018),.024,.012,"47443a")
	_slab(Vector3(.0,.079,2.663),Vector3(2.735,.212,6.274))
	for side in [-1,1]:
		for j in [0,1,2]:
			var p=Vector3(side*1.277,.0,4.95-2.477*j)
			_round(p+U*.407,.1,1.02,k.mats.boards)
			_round(p+U*.881,.115,.078,PATINA)
			if j==0:_lantern(p+U*.95,1.013)
			if j<2 and side==-1:
				_rod(p+U*.752,p+Vector3(0,.752,-2.477),.048,k.mats.boards)
	var p=Vector3(1.66,.0,1.4)
	_round(p+U*.56,.136,1.42,k.mats.boards)
	_round(p+U*1.064,.164,.217,PATINA)
	_rod(p+Vector3(.0,1.1,.0),p+Vector3(.0,1.1,-1.083),.082,BRASS)
	_rod(p+Vector3(.0,1.113,-1.009),p+Vector3(.0,.876,-1.009),.077,GOLD)
	_rod(p+Vector3(.0,1.124,.0),p+Vector3(-.44,1.124,.0),.061,BRASS)
	_valve=Node3D.new()
	_site.add_child(_valve)
	_valve.position=p+Vector3(-.428,1.125,0)
	_hoop(_valve,ZERO,.273,.027,RED,X)
	for j in range(6):
		var v=Vector3(0,cos(j*PI/3.),sin(j*PI/3.))
		_dowel(_valve,ZERO,v*.271,.014,GOLD)
	_dowel(_valve,-X*.059,X*.051,.078,BRASS)
	# A flow controlled by the valve.
	var temp=_surfaces
	_surfaces={}
	_spout(Vector3(1.639,.925,.397),.073,.781,-.36)
	for mat in _surfaces:
		var stream=MeshInstance3D.new()
		stream.mesh=_surfaces[mat].commit()
		stream.cast_shadow=0
		stream.visible=false
		_site.add_child(stream)
		_vents.append(stream)
	_surfaces=temp
	_solid(p+U*.491,.214,1.213)
	_motes(1,Vector3(.0,.473,-3.57),Vector3(4.74,.245,3.93),"ace7e8",102,3.24,.487,.061)
	_lamp(Vector3(1.,1.46,1.1),"ffc479",2.07,4.4)

func _dowel(parent,a,b,r,m):
	var node=k.part(parent,(a+b)*.5,Vector3.ONE,_col(m),"round")
	node.basis=_dir(b-a).scaled_local(Vector3(2*r,a.distance_to(b),2*r))
	node.visibility_range_end=161.
	return node

func _hoop(parent,p,r,t,mat,normal):
	var obj=MeshInstance3D.new()
	var mesh=TorusMesh.new()
	mesh.inner_radius=r-t
	mesh.outer_radius=r+t
	mesh.ring_segments=10
	mesh.rings=76
	obj.mesh=mesh
	obj.material_override=_col(mat)
	obj.position=p
	obj.basis=_dir(normal)
	obj.visibility_range_end=253.
	parent.add_child(obj)
	return obj

func _wall_segment(origin,r1,r2,a,b,y,h,material):
	var v0=origin+_unit(a)*r1+U*y
	var v1=origin+_unit(b)*r1+U*y
	var v2=origin+_unit(b)*r2+U*y
	var v3=origin+_unit(a)*r2+U*y
	var v=[v0,v1,v2,v3]
	var u=U*h
	var face=(v0+v1+v2+v3)*.25
	for j in 4:
		var q=(j+1)%4
		_face(material,v[j],v[q],v[q]+u,v[j]+u,(v[j]+v[q])*.5-face)
	_face(material,v0+u,v1+u,v2+u,v3+u,U)

func _obelisk_column(p,h):
	_round(p+U*.236,.793,.47,k.mats.block)
	_round(p+U*.491,.696,.087,BRASS)
	_round(p+U*.663,.61,.247,stonekit.mats.rock)
	_round(p+U*(h*.5),.437,h-.56,k.mats.block)
	for j in 12:
		var d=_unit(j*TAU/12.)
		_rod(p+d*.407+U*.887,p+d*.407+U*(h-.37),.063,stonekit.mats.rock)
	for q in [.812,.956,h-.344,h-.25]:
		_round(p+U*q,.498,.052,GOLD)
	_round(p+U*h,.63,.35,k.mats.block)
	_round(p+U*(h+.21),.698,.095,PATINA)
	_round(p+U*(h+.276),.689,.061,k.mats.frost)
	_solid(p+U*h*.5,.556,h+.58)
	_rod(p+U*(h+.31),p+U*(h+1.32),.053,BRASS)
	_ball(p+U*(h+1.39),.121,_col("f2c68d",1.16))

func _railing(centre,r,a,b,pin):
	var prev=null
	for q in range(15):
		var d=_unit(lerpf(a,b,q/14.))
		var p=centre+d*r
		for j in [0,1]:
			var y=1.061+j*.24
			if prev!=null:_rod(prev+U*y,p+U*y,.038 if j==0 else .063,BRASS)
		if q%2==0:
			_round(p+U*.744,.067,1.1,PATINA)
			_ball(p+U*1.317,.097,GOLD)
		prev=p
	if pin:_lantern(prev+U*1.385,1.42)


func _observatory():
	var foot=Vector3(.0,.0,-4.38)
	# A segmented stone court, brass compass rose and a ruled orbital calendar.
	var outer=stonekit.mats.pave
	_round(foot+U*.052,6.33,.104,outer)
	_solid(foot+U*.051,6.31,.106)
	for i in 48:
		var a=i*TAU/48.
		var b=(i+1)*TAU/48.
		_wall_segment(foot,5.837,6.78,a+.002,b-.002,-.12,.228,k.mats.block)
		_wall_segment(foot,5.758,5.828,a,b,.097,.035,_col(GOLD))
		_wall_segment(foot,2.65,2.718,a,b,.094,.038,_col(BRASS))
		if i%3==0:
			var p=foot+_unit(a)*5.67+U*.137
			var v=foot+_unit(a-.126)*3.36+U*.137
			var q=foot+_unit(a+.126)*3.36+U*.137
			var c=foot+_unit(a)*2.732+U*.137
			_face(_col(GOLD),p,v,c,p,U)
			_face(_col(PATINA),p,c,q,p,U)
			_ball(p,.054,_col("f7d490",.594))
		var p=foot+_unit(a)*6.69+U*.14
		_rod(p,p-_unit(a)*(.784 if i%3==0 else .357),.017,BRASS)
	for j in range(7):
		var d=_unit(PI*(1.046+j*.152))
		var p=foot+d*8.59
		_obelisk_column(p,4.317-.46*j if j<4 else 1.562+.61*(j-3))
		_asset("boulder_01",p+d*1.81-U*.07,_r(1.13,1.794),j*.527)
	for side in [-1,1]:
		for j in range(8):
			var p=foot+Vector3(side*_r(9.163,14.8),-.14,_r(-9.4,7.5))
			_crag(p,_r(.87,2.34),_r(1.3,4.67),_r(.88,1.66),k.mats.slate,true,true)
		_railing(foot,6.418,PI*.08 if side>0 else PI*.92,PI*.337 if side>0 else PI*.663,true)
		_lantern(foot+Vector3(3.048*side,.158,3.315),1.717)
	# The gimbals have different axes and their trunnions turn with the graduations.
	for spec in [[2.096,.22,.6,k.mats.block],[1.976,.594,.163,GOLD],[1.766,.827,.316,stonekit.mats.rock],[1.457,1.073,.178,PATINA],[1.266,1.217,.137,BRASS]]:
		_round(foot+U*spec[1],spec[0],spec[2],spec[3])
	_solid(foot+U*.635,1.91,1.294)
	var centre=foot+U*4.326
	for j in range(16):
		var d=_unit(j*TAU/16.)
		_rod(foot+U*.23+d*2.086,foot+U*.584+d*1.898,.039,BRASS)
		_ball(foot+U*.773+d*1.758,.089,GOLD)
	for s in [-1,1]:
		var anchor=foot+X*s*1.24+U*.953
		var axle=centre+X*s*3.15
		var handle=anchor.lerp(axle,.314)+Vector3(s*.815,.0,.0)
		_rod(anchor,handle,.192,PATINA)
		_rod(handle,axle,.142,BRASS)
		_ball(handle,.226,GOLD)
		_rod(axle-X*.228,axle+X*.231,.26,GOLD)
		_ball(axle+X*s*.245,.139,PATINA)
		_solid(foot+X*s*2.36+U*1.413,.239,1.527)
		_lamp(foot+Vector3(s*2.19,1.461,1.813),"ffb562",2.49,5.638)
	_hoop(_site,centre,3.06,.138,PATINA,Z)
	_hoop(_site,centre,3.186,.034,GOLD,Z)
	_hoop(_site,centre,2.945,.031,BRASS,Z)
	_rod(centre-U*3.6,centre+U*3.594,.075,BRASS)
	_ball(centre+U*3.659,.115,GOLD)
	for i in range(120):
		var d=Vector3(sin(i*PI/60.),cos(i*PI/60.),0)
		var p=centre+Z*.138+d*3.163
		_rod(p,p-d*(.233 if i%5==0 else .108),.013 if i%5 else .023,GOLD)
		if i%10==0:
			_ball(p-d*.173+Z*.035,.056,_col("f0c589",.802))
	for j in range(4):
		var hoop=Node3D.new()
		hoop.position=centre
		_site.add_child(hoop)
		var r=[2.789,2.41,1.92,1.27][j]
		var axis=[U,X,Z,U][j]
		_hoop(hoop,ZERO,r,.069 if j>0 else .098,GOLD if j%2==0 else BRASS,axis)
		_hoop(hoop,ZERO,r+.108,.023,PATINA,axis)
		_hoop(hoop,ZERO,r-.108,.022,GOLD,axis)
		var plane=_dir(axis)
		for i in range(12):
			var dir=plane*_unit(TAU*i/12.)
			_dowel(hoop,dir*(r-.117),dir*(r+.119),.025,PATINA)
			if i%3==0:
				k.part(hoop,dir*r,Vector3.ONE*.223,_col("9dc0b2" if j%2 else GOLD),"ball")
		var bearing=plane*_unit(.71+j*1.693)
		var gem=Vector3.ONE*[.54,.416,.316,.241][j]
		k.part(hoop,bearing*r,gem,_col(["698c86","b4562b","edcf9f","73a7cc"][j]),"ball")
		_hoop(hoop,bearing*r,gem.x*.716,.014,GOLD,plane*U)
		_rings.append(hoop)
	var solar=k.uniform("ffb961",.32,.31,1.21).duplicate()
	_sun=k.part(_site,centre,Vector3.ONE*1.186,solar,"ball")
	_solar_flare=_lamp(centre,"ffbb65",3.66,9.83)
	for q in 31:
		var d=Vector3(sin(q*TAU/31.),cos(q*TAU/31.),0.)
		_rod(centre+d*.423,centre+d*(.888 if q%2 else .753),.022,BRASS)
	_hoop(_site,centre,.726,.029,BRASS,Z)
	_hoop(_site,centre,.696,.011,_col("f2b95f",2.37),Z)
	var clockwork=foot+Vector3(0.,.878,2.4)
	_round(clockwork-U*.394,.206,.77,BRASS)
	_round(clockwork,.493,.117,PATINA)
	_hoop(_site,clockwork+U*.057,.433,.031,GOLD,U)
	for i in range(24):
		var d=_unit(i*TAU/24.)
		_rod(clockwork+U*.069+d*.403,clockwork+U*.069+d*(.232 if i%3==0 else .334),.011,GOLD)
	_wheel=Node3D.new()
	_site.add_child(_wheel)
	_wheel.position=clockwork+U*.087
	_dowel(_wheel,Z*.3,-Z*.333,.031,_col("ffc45e",.614))
	_solid(clockwork-U*.32,.348,.831)
	_motes(2,centre,Vector3(4.15,3.147,3.715),"ffd692",241,6.2,.3,.067)
	_aurora()

func _aurora():
	# Two folded curtains, and a field of fixed individual stars above the northern rim.
	for j in range(2):
		var mat=ShaderMaterial.new()
		mat.shader=LIGHTS
		mat.set_shader_parameter("phase",j*3.74)
		_sky.append(mat)
		var sheet=SurfaceTool.new()
		sheet.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		sheet.set_material(mat)
		for kx in range(201):
			var t=kx/200.
			var a=lerpf(PI*1.118,PI*1.878,t)
			var d=_unit(a)
			var floor_pt=d*(52.+15.*j+6.2*sin(t*24.+j*2.11))+U*(13.68+4.61*j+sin(t*18.)*1.61)
			for y in [0.,1.]:
				sheet.set_uv(Vector2(t,y))
				sheet.add_vertex(floor_pt+(U*24.2+X*3.+d*5.76)*y)
		var obj=MeshInstance3D.new()
		obj.mesh=sheet.commit()
		obj.cast_shadow=0
		obj.extra_cull_margin=12.
		_site.add_child(obj)
	var mat=k.uniform("e4efff",.1,.53,1.13).duplicate()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	_starlight=mat
	for j in range(184):
		var a=_r(PI*1.087,PI*1.916)
		var p=_unit(a)*_r(46.,56.)+U*_r(13.84,42.11)
		_ball(p,_r(.012,.054),mat)

# Ambient layers are 3D, only the closest place plays. Reuse local field recordings,
# and a short transposed bell phrase for the resonance of the ice and brass.
func _audio_node(i,file,loop,p,volume,rate):
	var source=AudioStreamPlayer3D.new()
	var wav=load(file).duplicate()
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=roundi(wav.get_length()*wav.mix_rate)-1
	source.stream=wav
	source.volume_db=volume
	source.pitch_scale=rate
	source.unit_size=11.7
	source.max_distance=51.
	source.position=p
	roots[i].add_child(source)
	return source

func _music(i):
	var field=["res://assets/bastion/icewind.wav","res://assets/aviation/waves.wav","res://assets/aviation/timber.wav"][i]
	_ambient.append(_audio_node(i,field,true,PATHS[i],[-24.,-17.,-26.][i],[.78,1.11,.7][i]))
	var clip=["res://assets/aviation/bell.wav","res://assets/aviation/waves.wav","res://assets/bastion/chain.wav"][i]
	_tones.append(_audio_node(i,clip,false,PATHS[i],-15.,[1.18,1.316,.813][i]))
	_ripples.append(_audio_node(i,"res://assets/aviation/bell.wav",false,PATHS[i],-21.,[1.74,1.09,.69][i]))

func _near_site():
	var here=g.player.position
	for j in 3:
		if here.distance_squared_to(centers[j])<40.*40.:return j
	return -1

func _distance(i):
	return g.player.position.distance_to(centers[i]+PATHS[i])

func warm():
	return warmth>0. or g.player.position.distance_squared_to(centers[1]+Vector3(0.,.32,-3.72))<36.

func _can_use(i):
	if i<0 or w.riding() or w.in_battle():return false
	return _distance(i)<4.43

func interact():
	var j=_near_site()
	if not _can_use(j):return false
	if _elapsed[j]<1.56:return true
	_elapsed[j]=0.
	_phase=1
	if not g.testing:_tones[j].play()
	if j==1:
		w.cold=.0
		warmth=120.
	if IDS[j] not in w.outpost.visited:
		w.outpost.discover(IDS[j])
	else:
		g.notice(["冰壁深处传来一声回响","暖意渐浓    ·    120 秒内不再受寒","极光再度照亮了北方的天空"][j],3.5)
	_state[j]=true
	return true

func save_state():
	return {"warmth":warmth,"orbit":_orbital}

func load_state(data):
	var state=data if data is Dictionary else {}
	warmth=clampf(float(state.get("warmth",0)),0.,120.)
	_orbital=float(state.get("orbit",0.))
	_phase=0
	_elapsed=[99.,99.,99.]
	for j in 3:
		_state[j]=IDS[j] in w.outpost.visited
		_tones[j].stop()
		_ripples[j].stop()
		_ambient[j].stop()
	_open=1. if _state[1] else .0
	_glow=1. if _state[2] else .0

func step(dt):
	if not w.enabled:return
	_clock+=dt
	warmth=maxf(.0,warmth-dt)
	if warm():w.cold=maxf(.0,w.cold-23.*dt)
	var player=g.player.position
	_index=_near_site()
	for j in 3:
		_elapsed[j]+=dt
		var gap=player.distance_squared_to(centers[j])
		roots[j].visible=gap<631.*631.
		if j==_index and not g.testing:
			if not _ambient[j].playing:_ambient[j].play()
			if _phase==1 and _elapsed[j]>.62 and _elapsed[j]<1.3:
				_phase=0
				_ripples[j].play()
		elif _ambient[j].playing:_ambient[j].stop()
		if IDS[j] in w.outpost.visited:_state[j]=true
	for entry in _particles:
		var show=entry[0]==_index
		if entry[1].emitting!=show:entry[1].emitting=show
	var night=1.-smoothstep(.06,.41,sin((w.hour-6.)*PI/12.))
	for j in _amber.size():
		var lamp=_amber[j]
		lamp.light_energy=(1.27+1.93*night)*(.972+.051*sin(j+.0+_clock*3.31)+.037*cos(_clock*11.73+j))
	if roots[0].visible:
		var t=_elapsed[0]
		_ice.set_shader_parameter("resonance",t*5.71 if t<4.5 else -12.)
		_ice.set_shader_parameter("awakened",1. if _state[0] else .0)
		for item in _lamps:
			item[0].light_energy=(2.61 if _state[0] else 1.434)+.28*sin(_clock*1.211+item[1])+5.7*exp(-absf(t*5.71-item[1]))
	if roots[1].visible:
		_open=move_toward(_open,1. if _state[1] else 0.,dt*1.14)
		var t=_elapsed[1]
		_valve.rotation.x=_open*PI*1.52+sin(minf(1.,t*.733)*PI)*1.58
		for stream in _vents:stream.visible=_open>.67
		_steam.set_shader_parameter("vigour",_open)
		_steam.set_shader_parameter("night",night)
		_water.set_shader_parameter("flow",_open)
		_water.set_shader_parameter("wave_age",t if t<5.2 else -18.)
	if roots[2].visible:
		_glow=move_toward(_glow,1. if _state[2] else .0,dt*.74)
		var t=_elapsed[2]
		_orbital=fposmod(_orbital+dt*(.075+.104*_glow+2.718*exp(-t*.916)),TAU*12.)
		_wheel.rotation.y=_orbital*1.5
		for j in _rings.size():
			_rings[j].rotation=Vector3(.41+j*.263,_orbital*(1.+.5*j)+j*1.17,.244*sin(_orbital+j))
		_solar_flare.light_energy=1.8+2.56*_glow+2.39*exp(-t*1.44)
		_sun.material_override.emission_energy_multiplier=.83+_glow*1.53+.19*sin(_clock)
		var visible=1.-smoothstep(39.,116.,player.distance_to(centers[2]))
		_starlight.albedo_color=Color(.73,.86,1.,visible*_glow*(.316+night*.566))
		for ribbon in _sky:ribbon.set_shader_parameter("strength",visible*_glow*(.91+.33*night+.4*exp(-t*.37)))

func draw(u):
	if w.riding() or g.ads or w.in_battle():return
	if warmth>0:
		u.box(35,122,241,41,Color("132026d9"))
		u.txt("温泉余暖     %d 秒"%ceili(warmth),53,150,17,Color("ffcc91"))
	if _index<0:return
	var i=_index
	var point=centers[i]+PATHS[i]
	var d=_distance(i)
	if d>32.:return
	if _can_use(i):
		if _elapsed[i]<3.71:
			u.box(564,623,472,42,Color("0a151dd9"))
			u.txt(["水晶的回声沿着冰穹传向远方","泉水涌出    ·    暂时抵御失温","星轨已对齐    ·    抬头看向北方"][i],800,651,18,u.GREEN,u.cn,1)
		elif g.msg_time<=0.:
			u.box(602,695,396,46,Color("0a151de0"))
			u.box(602,695,3,46,u.AMBER)
			u.txt("E    "+(AFTER[i] if _state[i] else ACTIONS[i]),800,725,20,u.WHITE,u.cn,1)
	elif not g.cam.is_position_behind(point):
		var screen=g.cam.unproject_position(point+U*.81)-u.origin
		if screen.x>253 and screen.x<1320 and screen.y>164 and screen.y<651:
			u.txt(ACTIONS[i]+"   %d m"%roundi(d),screen.x,screen.y-16,17,u.AMBER,u.cn,1,true)
			u.draw_arc(screen,6.2,0.,TAU,22,u.AMBER,1.82,true)
