extends RefCounted
# Moving weather fronts, in world hours. The forecast and the catch basin use
# the same function as the visible weather, even when the player is far away.
var w
var g
var drops:MultiMeshInstance3D
var mat:ShaderMaterial
var layers=[]
var lowpass:AudioEffectLowPassFilter
var leaf_goal=0.
var leaves=0.
var muffling=0.
var cave=false
var level=0.
var frost=0.
var wet=0.
var filled=0.
var override_mode=0
var roof_timer=0.
var shield=0.
var covered=false
var gust_time=0.
var drift=0.
var pot_water:MeshInstance3D
var last_sky=-1.

func _init(world):
	w=world
	g=w.g

func build():
	var mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=QuadMesh.new()
	mesh.instance_count=5800
	var rng=RandomNumberGenerator.new()
	rng.seed=824
	for i in mesh.instance_count:
		mesh.set_instance_transform(i,Transform3D.IDENTITY)
		mesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	mesh.custom_aabb=AABB(Vector3(-17,-12,-17),Vector3(34,24,34))
	mat=ShaderMaterial.new()
	mat.shader=load("res://scripts/shower.gdshader")
	drops=MultiMeshInstance3D.new()
	drops.multimesh=mesh
	drops.material_override=mat
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.visible=false
	w.root.add_child(drops)
	# The canopy and roof recordings are dry close microphones. Keep the
	# open-air bed continuous and occlude its high end as shelter changes.
	var bus=AudioServer.get_bus_index("RainOutside")
	if bus<0:
		bus=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"RainOutside")
		AudioServer.set_bus_send(bus,"Master")
		AudioServer.add_bus_effect(bus,AudioEffectLowPassFilter.new())
	lowpass=AudioServer.get_bus_effect(bus,0)
	for name in ["field","leaves","timbers"]:
		var loop=AudioStreamPlayer.new()
		loop.stream=load("res://assets/north/rain_"+name+".ogg")
		loop.stream.loop=true
		loop.volume_db=-70.
		if name=="field":loop.bus="RainOutside"
		g.add_child(loop)
		layers.append(loop)

func canopy(p):
	var tile=Vector2i(floori(p.x/24.),floori(p.z/24.))
	var density=0.
	for dx in range(-1,2):
		for dz in range(-1,2):
			for trunk in w.trees.near.get(tile+Vector2i(dx,dz),[]):
				if trunk[2] or absf(p.y-trunk[0].y)>6.:continue
				var distance=Vector2(p.x-trunk[0].x,p.z-trunk[0].z).length()
				density+=1.-smoothstep(1.8,clampf(trunk[1]*5.,4.,9.),distance)
	return clampf(density,0.,1.)

func mix(rain):
	var sway=.95+.043*sin(gust_time*.56)+.029*sin(gust_time*1.32)
	var under=smoothstep(.0,1.,shield)
	var open=1.-under
	var roof=0. if cave or w.flight.active else under
	return Vector3(.51*sway*(1.-muffling*.65)*(1.-.22*leaves),.183*leaves*open,.087*roof)*pow(rain,.78)

func listen(d,rain):
	leaves=move_toward(leaves,leaf_goal,d*1.72)
	muffling=move_toward(muffling,shield,d*2.6)
	var gains=mix(rain)
	lowpass.cutoff_hz=lerpf(17600.,1560.,sqrt(muffling))
	for i in layers.size():
		var layer=layers[i]
		var volume=gains[i]
		if cave:volume*=.18
		if not layer.playing and volume>.002 and not g.testing:
			layer.play(fposmod(gust_time+i*6.7,layer.stream.get_length()))
		layer.volume_db=linear_to_db(maxf(.0002,volume))
		if layer.playing and volume<.0006:layer.stop()

func save_state():
	return {"wet":wet,"water":filled,"sky":override_mode}

func restore(data):
	stop()
	wet=clampf(data.get("wet",0.),0.,1.)
	filled=clampf(data.get("water",0.),0.,3.)
	override_mode=clampi(data.get("sky",0),0,2)
	level=0.
	frost=0.
	shield=0.
	covered=false
	roof_timer=0.
	last_sky=-1.

func stop():
	for layer in layers:layer.stop()
	leaves=0.
	leaf_goal=0.
	muffling=0.
	cave=false
	roof_timer=0.
	if is_instance_valid(drops):drops.visible=false

func now():
	return (w.night_count-1)*24.+w.hour

func front(p,t):
	if g.cheats[2] and override_mode>0:return 1. if override_mode==1 else 0.
	# About one hour to cross the coast from west to east.
	var h=t-.00028*p.x+.000094*p.z
	var sector=floori((h-14.)/7.8)
	var clock=fposmod(h-14.,7.8)
	var start=1.96+.95*sin(sector*17.37)
	var span=1.96+.45*sin(sector*9.3)
	return smoothstep(start,start+.43,clock)*(1.-smoothstep(start+span-.47,start+span,clock))

func snow(p):
	if p.x>=14336. or p.z>4096.:return .0
	if p.x>4096.:return smoothstep(665.,774.,p.y)
	var ridge=1.-smoothstep(280.,530.,Vector2(p.x,p.z+1312.).length())
	return maxf(ridge,maxf(smoothstep(2890.,3320.,-p.z),smoothstep(390.,535.,p.y)))

func description(p,at):
	var amount=front(p,at)
	var white=snow(p)>.5
	if amount>.65:return "降雪" if white else "阵雨"
	if amount>.015:return "小雪" if white else "小雨"
	if fposmod(at,24.)>18.7 or fposmod(at,24.)<5.6:return "晴夜"
	return "晴朗"

func forecast(p):
	var h=now()
	return "此刻 "+description(p,h)+"     ·     1 小时后 "+description(p,h+1.)+"     ·     3 小时后 "+description(p,h+3.)

func cycle():
	if not g.cheats[2]:return
	override_mode=(override_mode+1)%3
	g.sound("click",-8)
	g.save()

func tick(d):
	var p=g.cam.global_position
	var dest=front(p,now())
	if w.bastion.active:dest=0. # The siege has its own snow system.
	level=move_toward(level,dest,d*.45)
	frost=move_toward(frost,snow(p),d*.65)
	wet=move_toward(wet,level*(1.-frost),d*(.093 if level>wet else .013))
	var rain=level*(1.-frost)
	if w.tent_pos!=null and g.camp.enabled:
		collect(now(),d)
		show_water()
	w.land.ground.set_shader_parameter("wetness",wet)
	w.land.east.ground.set_shader_parameter("wetness",wet)
	w.land.ocean.set_shader_parameter("rain",rain)
	if absf(last_sky-level)>.015 or level==0. and last_sky!=0.:
		w.land.cloud.set_shader_parameter("overcast",level)
		last_sky=level
	drops.visible=level>.01
	if level<.001:
		if layers[0].playing or leaves>0. or muffling>0.:stop()
		return
	roof_timer-=d
	if roof_timer<0.:
		roof_timer=.22
		cave=w.hollow.inside_now
		covered=cave or (w.academy and w.academy.sheltered(p)) or w.stays.inside or w.hearth.inside(p) or w.wayhouse.inside(p) or not g.ray(p,Vector3.UP,13.).is_empty()
		leaf_goal=0. if covered or w.flight.active else canopy(p)
		if w.tent_pos!=null:
			var off=p-w.tent_pos
			if absf(off.x+2.)<1.08 and absf(off.z+.46)<1.6 and off.y<2.:covered=true
	shield=move_toward(shield,1. if covered or w.flight.active else 0.,d*4.)
	gust_time+=d
	drift+=d*(1.32+.38*sin(gust_time*.084))
	drops.position=p
	drops.multimesh.visible_instance_count=2800 if g.fast else 5800
	mat.set_shader_parameter("density",level)
	mat.set_shader_parameter("cabin",w.hearth.center+Vector3(0,0,-12))
	mat.set_shader_parameter("daylight",1.-w.land.night)
	mat.set_shader_parameter("flake",frost)
	mat.set_shader_parameter("shield",shield)
	mat.set_shader_parameter("clock",gust_time)
	mat.set_shader_parameter("drift",drift)
	var haze=level*(.00099+.00078*frost)
	var env=g.city.env
	env.fog_density+=haze
	env.fog_light_color=env.fog_light_color.lerp(Color("8b9fac"),.53*level*(1.-w.land.night))
	env.fog_sky_affect+=level*.27
	g.city.sun.light_energy*=1.-level*.63
	env.ambient_light_color=env.ambient_light_color.lerp(Color("95abbb"),level*.44)
	listen(d,rain)

func collect(at,seconds):
	if w.tent_pos==null or not g.camp.enabled:return
	var rate=front(w.tent_pos,at)*(1.-snow(w.tent_pos))
	filled=minf(3.,filled+rate*seconds/32.)

func rest(hours):
	if w.tent_pos==null or not g.camp.enabled:return
	# Integrate the skipped weather in five-minute intervals.
	var count=ceili(hours*12.)
	for j in count:collect(now()+(j+.5)/12.,62./12.)
	show_water()

func draw_water():
	if not w.near_fire() or not g.camp.enabled:return false
	if filled<1.:
		g.notice("集水桶   /   已收集 %d%%，等一场雨再来"%floori(filled*100.))
		return true
	var packs=g.camp.packs
	if packs.weight()+packs.MASS[2]>packs.limit():
		g.notice("背包太重，请腾出 0.7 kg 再装水")
		return true
	filled-=1.
	g.camp.d.pack[2]+=1
	show_water()
	g.sound("metal",-9,1.2)
	g.notice("生水 +1     /    按 I 打开背包，使用滤芯净化",4.)
	g.save()
	return true

func show_water():
	if not is_instance_valid(pot_water):return
	pot_water.visible=filled>.015
	pot_water.position.y=.026+.257*filled/3.
	var width=.244+.031*filled/3.
	pot_water.scale=Vector3(width,.006,width)

func basin():
	if not g.camp.enabled or not is_instance_valid(w.tent):return
	var k=w.places.k
	var pot=Node3D.new()
	w.tent.add_child(pot)
	pot.position=Vector3(-.68,.01,1.05)
	var shell=CylinderMesh.new()
	shell.top_radius=.143
	shell.bottom_radius=.125
	shell.height=.309
	shell.cap_top=false
	shell.radial_segments=36
	var m=k.mats.rust.duplicate()
	m.vertex_color_use_as_albedo=false
	m.albedo_color=Color("c3ced0")
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.metallic=.66
	shell.material=m
	var side=MeshInstance3D.new()
	side.mesh=shell
	side.position.y=.156
	pot.add_child(side)
	var steel=k.uniform("acb5b9",.8,.33)
	for rim in [.016,.043,.278,.31]:
		var ring=TorusMesh.new()
		ring.inner_radius=.118+rim*.059
		ring.outer_radius=ring.inner_radius+.011
		ring.rings=40
		ring.ring_segments=6
		var band=MeshInstance3D.new()
		band.mesh=ring
		band.material_override=steel
		band.position.y=rim
		pot.add_child(band)
	for i in 18:
		var a=(i+.5)*PI/18.
		k.part(pot,Vector3(cos(a)*.149,.277+sin(a)*.112,sin(a)*.102),Vector3(.006,.027,.006),steel,"pipe",Vector3(.739,0.,a))
	k.part(pot,Vector3(0,.39,.102),Vector3(.019,.097,.019),k.uniform("714331"),"round",Vector3(0,0,PI/2.))
	pot_water=k.part(pot,Vector3.ZERO,Vector3(.26,.006,.26),k.uniform("42717c",.45,.16),"round")
	show_water()
