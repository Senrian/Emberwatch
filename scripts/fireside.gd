extends RefCounted
# Rest at the tea table. The player's collision capsule stays at the spot
# they stood, so saving, standing or leaving never embeds it in the bench.
const LEVELS=[.0,.396,1.76]
const NAMES=["熄灯","小火","明亮"]
var h
var w
var g
var k
var home
var seated=false
var seat_eye
var start
var start_yaw
var start_pitch
var count=.0
var time_hint=.0
var wick=1
var glow=LEVELS[1]
var light
var flame
var steam=[]
var clock=.0
var fast=false

func _init(hearth,table):
	h=hearth
	g=h.g
	w=h.w
	k=h.k
	home=h.center+h.HOUSE
	seat_eye=home+Vector3(1.757,1.503,.619)
	var oil=table+Vector3(.07,.72,-.096)
	h.prop("@wooden_lantern_01",oil,.0,.66)
	light=k.lamp(oil+Vector3(.093,.202,.0),"ffb361",.8,4.45)
	light.visible=false
	flame=k.part(w.root,k.frame*(oil+Vector3(.006,.121,.0)),Vector3(.101,.118,.099),k.uniform("ffcf74",.0,.63,4.5),"ball")
	flame.cast_shadow=0
	flame.visibility_range_end=16.
	for i in 2:
		var cup=table+Vector3(.014,.72,-.56+i*.93)
		enamel(cup,1. if i==0 else -1.)
		steam.append(vapour(k.frame*(cup+Vector3.UP*.131),i))
	k.model("+wooden_bowl_01",table+Vector3(-.24,.72,.069),-.42,Vector3.ONE*.79,21.)

func enamel(p,side):
	var porcelain="e4d8bd" if side>0. else "627473"
	var edge="214350" if side>0. else "d8ceb5"
	k.b(p+Vector3.UP*.061,Vector3(.119,.119,.119),porcelain,"base","round")
	k.b(p+Vector3.UP*.124,Vector3(.124,.008,.124),edge,"steel","round")
	k.b(p+Vector3.UP*.129,Vector3(.11,.003,.11),"743918","glass","round")
	k.b(p+Vector3.UP*.007,Vector3(.12,.01,.12),edge,"base","round")
	for i in 12:
		var a=PI*(i+.5)/12.
		var off=Vector3(.0,.064+cos(a)*.047,(.053+.045*sin(a))*side)
		k.b(p+off,Vector3(.012,.016,.012),porcelain,"base","pipe",Vector3(a*side-PI*.5*side,0.,0.))

func vapour(pos,i):
	var smoke=GPUParticles3D.new()
	smoke.position=pos
	smoke.cast_shadow=0
	smoke.amount=19
	smoke.lifetime=1.94
	smoke.preprocess=1.82
	smoke.emitting=false
	smoke.visibility_aabb=AABB(Vector3(-.2,-.05,-.2),Vector3(.4,.54,.4))
	var mat=ParticleProcessMaterial.new()
	mat.direction=Vector3(.09,.991,(-.13 if i else .126))
	mat.spread=13.
	mat.gravity=Vector3(.001,.033,.001)
	mat.initial_velocity_min=.065
	mat.initial_velocity_max=.113
	mat.scale_min=.68
	mat.scale_max=1.21
	mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius=.029
	var fade=Gradient.new()
	fade.offsets=PackedFloat32Array([.0,.16,.43,1.])
	fade.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,.105),Color(1,1,1,.046),Color(1,1,1,0)])
	var ramp=GradientTexture1D.new()
	ramp.gradient=fade
	mat.color_ramp=ramp
	smoke.process_material=mat
	var cloth=QuadMesh.new()
	cloth.size=Vector2(.093,.12)
	var paper=StandardMaterial3D.new()
	paper.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paper.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.vertex_color_use_as_albedo=true
	var mist=GradientTexture2D.new()
	mist.fill=GradientTexture2D.FILL_RADIAL
	mist.fill_from=Vector2(.5,.5)
	mist.fill_to=Vector2(1.,.5)
	mist.gradient=Gradient.new()
	mist.gradient.colors=PackedColorArray([Color("ffebca"),Color(1.,1.,1.,0.)])
	paper.albedo_texture=mist
	cloth.material=paper
	smoke.draw_pass_1=cloth
	w.root.add_child(smoke)
	return smoke

func restore(data):
	stop()
	wick=clampi(int(data.get("wick",1)),0,2)
	glow=LEVELS[wick]

func available():
	var q=g.player.position-home
	return absf(q.x-1.07)<2.007 and absf(q.z-.12)<2.672 and q.y<.65 and not w.riding() and not w.in_battle() and not w.wayhouse.previewing

func sit():
	if not available() or g.hurt>.01:return
	start=g.cam.global_position
	start_pitch=g.pitch
	start_yaw=g.yaw
	count=.0
	time_hint=7.2
	seated=true
	w.binoculars=false
	g.reload_time=.0
	g.run=.0
	g.ads=false
	g.rise=.0
	g.player.velocity=Vector3.ZERO
	g.sound("oak2",-12,.72)

func stop():
	light.visible=false
	for puff in steam:puff.emitting=false
	if not seated:return
	seated=false
	count=.0
	fast=false
	g.update_cam()
	g.cam.fov=69.

func key(code):
	if not seated:
		if code==KEY_P and available():
			sit()
			return true
		return false
	if code==KEY_E:
		wick=(wick+1)%3
		time_hint=5.
		g.sound("click",-12,.757+wick*.213)
		g.save()
	elif code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_P,KEY_SPACE]:
		stop()
		g.sound("oak3",-13,.8)
	elif code==KEY_T:
		if count>.72:w.photo.open()
	elif code==KEY_R:time_hint=3.5
	else:time_hint=5.
	return true

func pose():
	if not seated:return
	var t=smoothstep(.0,.716,count)
	if t<1.:
		g.yaw=lerp_angle(start_yaw,1.45,t)
		g.pitch=lerpf(start_pitch,-.216,t)
	g.cam.global_position=start.lerp(seat_eye,t)+Vector3.UP*(.266*sin(t*PI))
	g.cam.rotation=Vector3(g.pitch,g.yaw,.0)

func step(dt,near):
	var close=near and home.distance_squared_to(g.player.position)<81.
	light.visible=close and (glow>.004 or wick>0)
	for puff in steam:
		if puff.emitting!=close:puff.emitting=close
	if not close:
		if seated:stop()
		return
	clock+=dt
	glow=move_toward(glow,LEVELS[wick],dt*3.7)
	var ripple=1.+sin(clock*16.32)*.061+cos(clock*8.11)*.053
	light.light_energy=glow*ripple
	flame.visible=glow>.033
	flame.scale=Vector3(.105,.091+.033*glow,.101)*ripple*clampf(glow*2.68,.005,1.)
	if not seated:return
	count+=dt
	time_hint-=dt
	pose()
	fast=g.down(KEY_R) and not w.photo.active
	if fast:
		var hrs=.264*dt
		w.weather.rest(hrs)
		w.advance(hrs)
		time_hint=2.4
	if not w.photo.active:g.cam.fov=lerpf(g.cam.fov,61.,minf(1.,dt*3.4))
	g.arms.visible=false
	g.stamina=minf(100.,g.stamina+dt*9.)

func draw(u):
	if time_hint<=.0:return
	var tips="E   调灯  ·  "+NAMES[wick]+"      按住 R   等候      T   相机      空格   起身"
	u.box(404,784,792,65,Color("0e1719c9"))
	u.txt(w.time_text(),432,827,25,u.AMBER,u.nums)
	u.txt(tips,552,825,18,u.WHITE,u.cn)
