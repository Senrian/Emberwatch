extends RefCounted
# Relief, sole lugs, displaced snow and powder are generated here. The terrain
# remains the source of contact normals and the only permitted receiver.
const SOLE=preload("res://scripts/snowprint.gdshader")
const POWDER=preload("res://scripts/snowgrit.gdshader")
const DRIFT=preload("res://scripts/snowdrift.gdshader")
const SWEEPS=14
const COUNT=104
const SPRAYS=12
const PER_FOOT=13
const TEX_W=100
const TEX_H=200
const TEXEL=.0019
var h
var w
var g
var soles
var powder
var marks
var grains
var material
var flakes
var index=0
var spray=0
var side=1.
var snow_age=0.
var time=0.
var written=-250.
var kicked=-250.
var last
var forward=Vector3.FORWARD
var walked=0.
var no_contact=0.
var ray_count=0
var seed_rng=RandomNumberGenerator.new()
var strength=0.
var gusts
var mist
var next_gust=0.
var wind_index=0
var last_gust=-250.

func _init(hearth):
	h=hearth
	w=h.w
	g=h.g
	seed_rng.seed=721351
	material=ShaderMaterial.new()
	material.shader=SOLE
	material.set_shader_parameter("sole",_imprint())
	material.set_shader_parameter("snowpack",w.land.ground.get_shader_parameter("snow"))
	var pad=PlaneMesh.new()
	pad.size=Vector2(TEX_W,TEX_H)*TEXEL
	pad.material=material
	soles=_batch(pad,COUNT,"Boot marks")
	marks=soles.multimesh
	flakes=ShaderMaterial.new()
	flakes.shader=POWDER
	var particle=QuadMesh.new()
	particle.size=Vector2.ONE
	particle.material=flakes
	powder=_batch(particle,SPRAYS*PER_FOOT,"Snow crystals")
	grains=powder.multimesh
	mist=ShaderMaterial.new()
	mist.shader=DRIFT
	var veil=QuadMesh.new()
	veil.size=Vector2.ONE
	veil.material=mist
	gusts=_batch(veil,SWEEPS,"Spindrift")
	gusts.extra_cull_margin=4.5
	reset()

func _batch(mesh,limit,title):
	var batch=MultiMeshInstance3D.new()
	batch.name=title
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=limit
	mm.visible_instance_count=0
	mm.mesh=mesh
	batch.multimesh=mm
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.extra_cull_margin=1.75
	w.root.add_child(batch)
	return batch

func reset():
	last=null
	index=0
	spray=0
	no_contact=0.
	ray_count=0
	side=1.
	walked=0.
	snow_age=0.
	time=0.
	written=-250.
	kicked=-250.
	seed_rng.seed=721351
	marks.visible_instance_count=0
	grains.visible_instance_count=0
	soles.visible=false
	powder.visible=false
	wind_index=0
	next_gust=0.
	last_gust=-250.
	gusts.multimesh.visible_instance_count=0
	gusts.visible=false

# In metres, looking down at the right boot, heel towards negative z.
# The forefoot is broader, and the medial arch curves upwards between the pads.
func _rounded(x:float,z:float,width:float,length_m:float,corner:float)->float:
	var a:=absf(x)-width+corner
	var b:=absf(z)-length_m+corner
	return minf(maxf(a,b),0.)+Vector2(maxf(0.,a),maxf(0.,b)).length()-corner

func _union(a:float,b:float,k:float)->float:
	var t:=clampf(.5+.5*(b-a)/k,0.,1.)
	return lerpf(b,a,t)-k*t*(1.-t)

func _imprint()->ImageTexture:
	var image=Image.create(TEX_W,TEX_H,false,Image.FORMAT_RGBA8)
	image.fill(Color(.5,.5,.68,0.))
	var heights=PackedFloat32Array()
	heights.resize(TEX_W*TEX_H)
	var alpha=heights.duplicate()
	for j in range(8,TEX_H-8):
		var z:float=(j+.5-TEX_H*.5)*TEXEL
		var waist:=smoothstep(-.079,-.017,z)*(1.-smoothstep(-.022,.05,z))
		var taper:=smoothstep(.057,.147,z)
		for i in range(7,TEX_W-7):
			var x:float=(i+.5-TEX_W*.5)*TEXEL
			var id:int=j*TEX_W+i
			var a:=absf(x)
			var r:float=seed_rng.randf()-.5
			var heel:=_rounded(x-.002,z+.093,.047,.049,.028) if z<.0 else .2
			var mid:=_rounded(x-.009*waist,z+.028,.039-.007*waist,.065,.015) if absf(z+.028)<.113 else .2
			var toe:=_rounded(x+.005*taper,z-.070,.056-.009*taper,.078,.039) if z>-.05 else .2
			var d:=_union(_union(heel,mid,.016),toe,.026)
			d+=.0022*sin(399.*z+sin(184.*x))+.006*r
			if d>.023:continue
			# Rounded shoulder blocks, broken chevrons and a separate heel brake.
			var spacing=.021 if z<-.043 else .018
			var zig=absf(fposmod(z+absf(x)*.51+.009,spacing)-spacing*.5)
			var lug=(1.-smoothstep(.0046,.0067,zig))*smoothstep(.001,.005,a)
			var edge_zone=smoothstep(.026,.034,a)
			var lug_edge=1.-smoothstep(.006,.008,absf(fposmod(z-a*.41,.024)-.012))
			lug=lerpf(lug,lug_edge,edge_zone)
			lug*=1.-smoothstep(-.007,-.002,d)
			lug*=1.-smoothstep(.130,.146,z)
			lug*=1.-.95*smoothstep(-.067,-.045,z)*(1.-smoothstep(-.013,.013,z))
			# Heel, outside mid-foot and forefoot support different loads.
			var press=1.-waist*.56*(1.-smoothstep(-.023,.024,x))
			var footprint=1.-smoothstep(-.008,.005,d)
			var rim:float=exp(-pow((d-.004)/.006,2.))
			var scuff:float=exp(-pow((d-.009)/.008,2.))
			var grain=(r*.003+.001*sin(z*219.+x*106.))*scuff
			var height:float=(.0058+.002*sin(133.*x+95.*z))*rim+grain
			height-=(.0105+.0052*lug+r*.0015)*press*footprint
			heights[id]=height
			alpha[id]=clampf(footprint*.97+(1.-footprint)*(.74*rim+.48*scuff*(r+.55)),0.,1.)
	for j in range(1,TEX_H-1):
		for i in range(1,TEX_W-1):
			var id:int=j*TEX_W+i
			if alpha[id]<=.01:continue
			var dx:float=(heights[id-1]-heights[id+1])/(2.*TEXEL)
			var dz:float=(heights[id-TEX_W]-heights[id+TEX_W])/(2.*TEXEL)
			var n:=Vector3(dx*.65,1.,dz*.65).normalized()
			image.set_pixel(i,j,Color(.5+.5*n.x,.5+.5*n.z,.68+heights[id]*36.,alpha[id]))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _town_clear(p):
	if h.inside(p):return false
	var q=p-h.center
	if maxf(absf(q.x),absf(q.z))>36.:return true
	var x=absf(q.x)
	if x<5.73 and absf(q.z+12.)<4.65:return false
	if absf(x-4.)<1.42 and q.z>1.27 and q.z<27.77:return false
	if absf(x-22.)<3.59 and (absf(q.z+19.)<4.67 or absf(q.z+1.)<4.67 or absf(q.z-17.)<4.67):return false
	if x<1.57 and absf(q.z-16.)<1.58:return false
	if h.extras.size()>0 and h.extras[0].visible and absf(q.x+10.7)<2.24 and absf(q.z+12.6)<3.16:return false
	return true

func _snow(p):
	if p.y< -7.22 or not _town_clear(p):return false
	if p.z> -1155. and p.y<160.:return false
	if w.land.trail(p.x,p.z)<3.45:return false
	if absf(p.y-w.height(p.x,p.z))>.235:return false
	return true

func _contact(p):
	if not _snow(p):return null
	ray_count+=1
	var hit=g.ray(p+Vector3.UP*.33,Vector3.DOWN,.76)
	if not hit or hit.collider!=w.land.geo or hit.normal.y<.788:return null
	if absf(hit.position.y-p.y)>.179:return null
	if not _town_clear(hit.position):return null
	return hit

func _spray(point,orientation,force):
	var slot=(spray%SPRAYS)*PER_FOOT
	for j in PER_FOOT:
		var n=seed_rng.randf()
		var k=seed_rng.randf()-.5
		var source=point+orientation*(Vector3(k*.115,.017,n*.13-.074))
		grains.set_instance_transform(slot+j,Transform3D(orientation,source))
		grains.set_instance_custom_data(slot+j,Color(n,time,k,force if j>1 else -force))
	spray+=1
	grains.visible_instance_count=mini(SPRAYS,spray)*PER_FOOT
	powder.visible=true
	kicked=time

func _plant(p,dir,pace,pressure=1.):
	var right=Vector3(-dir.z,0,dir.x)
	var spread=lerpf(.105,.061,clampf(pace/8.9,0.,1.))
	var q=p+side*right*(spread+seed_rng.randf_range(-.009,.009))
	var foot=side
	side=-side
	var hit=_contact(q)
	if not hit:return
	var up=hit.normal
	var front=(dir-up*up.dot(dir)).normalized()
	var outward=seed_rng.randf_range(.068,.146)*foot
	front=front.rotated(up,-outward)
	var basis=Basis(up.cross(front).normalized(),up,front)
	var stamp=index%COUNT
	var force=clampf((.73+pace*.036)*pressure,.61,1.27)
	var pos=hit.position+up*(.004+float(index%4)*.00019)
	marks.set_instance_transform(stamp,Transform3D(basis,pos))
	marks.set_instance_custom_data(stamp,Color(foot,snow_age,force,seed_rng.randf()))
	index+=1
	marks.visible_instance_count=mini(index,COUNT)
	soles.visible=true
	written=snow_age
	_spray(pos,basis,force)

func _climate(dt):
	var weather=w.get("weather")
	strength=weather.level*weather.frost if weather else 0.
	time+=dt
	snow_age+=dt*(1.+3.45*strength)
	if soles.visible and snow_age-written>58.:
		soles.visible=false
		marks.visible_instance_count=0
		index=0
	if powder.visible and time-kicked>1.13:
		powder.visible=false
		grains.visible_instance_count=0
		spray=0
	if powder.visible:
		flakes.set_shader_parameter("clock",time)
		flakes.set_shader_parameter("wind",strength)
	if soles.visible:
		material.set_shader_parameter("clock",snow_age)
		material.set_shader_parameter("wind",strength)

func step(dt):
	_climate(dt)
	var body=g.player
	var p=body.position
	_drift(p,dt)
	if last==null or dt>.24 or p.distance_squared_to(last)>pow(maxf(.72,dt*16.),2.):
		last=p
		walked=0.
		no_contact=0.
		return
	var delta=p-last
	var base=last
	last=p
	delta.y=0.
	var moved=delta.length()
	if not body.is_on_floor():
		no_contact+=dt
		walked=0.
		return
	if no_contact>.21 and _snow(p):
		_plant(p,forward,4.,1.26)
		_plant(p-forward*.082,forward,4.,1.15)
	no_contact=0.
	if moved<.0011:return
	var dir=delta/moved
	var pace=clampf(moved/maxf(dt,.001),0.,12.)
	var stride=clampf(.442+.119*pace,.47,1.58)
	if dir.dot(forward)<.65:walked=minf(walked+.18,stride*.9)
	forward=dir
	walked+=moved
	if walked<stride:return
	var extra=minf(moved,walked-stride)
	var point=p-dir*extra
	point.y=lerpf(base.y,p.y,1.-extra/moved)
	_plant(point,dir,pace)
	walked=extra

# A few independent gusts roll low across open terrain. Do not cross boardwalks
# or start behind an obstruction. The particles disperse without any CPU updates.
func _drift(p,dt):
	if gusts.visible:
		if time-last_gust>2.64:
			gusts.visible=false
			gusts.multimesh.visible_instance_count=0
			wind_index=0
		else:
			mist.set_shader_parameter("clock",time)
			mist.set_shader_parameter("wind",strength)
	next_gust-=dt
	if strength<.11 or next_gust>0.:return
	next_gust=lerpf(.91,.145,strength)*seed_rng.randf_range(.72,1.21)
	if h.inside(p) or (p.z> -1155. and p.y<160.):return
	var view=-g.cam.global_basis.z
	view.y=0.
	if view.length_squared()<.01:view=Vector3.FORWARD
	var center=p+view.normalized().rotated(Vector3.UP,seed_rng.randf_range(-.98,.98))*seed_rng.randf_range(2.2,12.5)
	center.y=w.height(center.x,center.z)
	var hit=_contact(center)
	if not hit or hit.normal.y<.97:return
	var up=hit.normal
	var drift=Vector3(1.,0.,-.32+.2*sin(time*.63)).slide(up).normalized()
	for sign_dir in [-1.,1.]:
		var end=hit.position+drift*(sign_dir*2.3)
		if not _snow(end) or absf(end.y-w.height(end.x,end.z))>.12:return
		if g.ray(hit.position+up*.14,drift*sign_dir,2.45):return
	var frame=Basis(up.cross(drift).normalized(),up,drift)
	var slot=wind_index%SWEEPS
	gusts.multimesh.set_instance_transform(slot,Transform3D(frame,hit.position))
	gusts.multimesh.set_instance_custom_data(slot,Color(seed_rng.randf(),time,seed_rng.randf(),seed_rng.randf()))
	wind_index+=1
	gusts.multimesh.visible_instance_count=mini(SWEEPS,wind_index)
	gusts.visible=true
	last_gust=time
	mist.set_shader_parameter("clock",time)
	mist.set_shader_parameter("wind",strength)
