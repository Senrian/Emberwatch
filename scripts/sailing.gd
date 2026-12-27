extends RefCounted
const Bounds=preload("res://scripts/range_limits.gd")

# Mistral 17 and the inshore netters. Every voyage starts over
# a navigable sounding with a gangway five metres west of the vessel.
const DIR="res://assets/aviation/"
const WATER=-8.0
const Isles=preload("res://scripts/light_isles.gd")
const Hydro=preload("res://scripts/east29_traffic_hydro.gd")
const Cutter=preload("res://scripts/east29_traffic_cutter.gd")
const Nets=preload("res://scripts/east29_traffic_nets.gd")
var hydro
var watch=preload("res://scripts/east29_traffic_watch.gd").new()
var basin=preload("res://scripts/east29_traffic_basin.gd").new()
var cutter
var fishery
var echo=preload("res://scripts/east29_traffic_echo.gd").new()
var flotilla=preload("res://scripts/east29_traffic_flotilla.gd").new()
var BERTHS={
	4:Vector3(1285,-8,209),
	7:Vector3(-535,-8,1251),
	17:Vector3(1125,-8,620),
	18:Vector3(-1115,-8,1877),
	16:Vector3(1385,-8,1840)}.merged(Isles.BERTHS).merged(Hydro.BERTHS)
const LAKE=[4,17]
const SEA=[7,18,16]
const PEGS=[
	Vector3(1265,-8,243),Vector3(1204,-8,353),Vector3(1258,-8,541),Vector3(1154,-8,654),
	Vector3(-557,-8,1286),Vector3(-830,-8,1517),Vector3(-1091,-8,1911),Vector3(-401,-8,1892),
	Vector3(114,-8,1779),Vector3(739,-8,1946),Vector3(1358,-8,1880)]
const DRAFT=1.27
const GRID=16.
const OPEN_WATER=4.3

var g
var world
var active=false
var pos=BERTHS[4]
var yaw=PI
var port=4
var destination=-1
var speed=0.0
var distance=0.0
var crossings=[]
var deck_view=false
var anchored=true
var reef=0.0
var wind=Vector3.ZERO
var depth=.0
var boost=false
var returning=false
var fleet={}
var _nodes={}
var _marks=[]
var _waves=[]
var _wake_history:Array[Vector3]=[]
var _spray=[]
var _wake_material
var _flag_shader
var _canvas_shader
var _graph={}
var _sounds={}
var _routes:Array[Vector3]=[]
var _bridge:Node3D
var _auto_stop=false
var _reversing=false
var _started=false
var _rudder=0.0
var _heel=0.0
var _wind_speed=0.0
var _wind_factor=0.0
var _crosswind=0.0
var _clock=0.0
var _along=0.0
var _turn=.0
var _lockout=0.0
var _trim=.0
var _cam_yaw=.0
var _head=Vector2.ZERO
var _look=Vector2.ZERO
var _hold=.0
var _warning=""
var _closest=4
var _alert=.0
var _forecast_depth=.0
var _last_pin=-1
var _last_ripple=0.
var _total_journey=0.

func _init(game,frontier):
	g=game
	world=frontier
	_canvas_shader=Shader.new()
	_canvas_shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D weave: source_color, filter_linear_mipmap_anisotropic;
uniform float hoist=0.0;
uniform float crosswind=0.5;
uniform float drive=0.0;
uniform bool jib=false;
void vertex(){
	float height=jib ? 10.28:9.1;
	float h=clamp(VERTEX.y/height,.0,1.0);
	float side=jib ? VERTEX.z-4.055*h : VERTEX.z;
	float chord=jib ? 3.627:5.22;
	float t=clamp(side / max(.12,chord*(1.0-h)),.0,1.0);
	float weight=sin(t*3.14159)*pow(max(.0,1.-h),.72);
	float seam=sin(TIME*5.1+h*24.-t*3.61)*.023+.009*sin(t*12.2+h*51.-TIME*9.);
	float billow=(.19+.425*drive)*weight*crosswind;
	float slack=(.15+.25*(1.-drive))*sin(h*7.-TIME*4.+t*.5);
	float clew=jib? (.68*t*(1.-h)*crosswind) : 0.;
	VERTEX.x+=hoist*(billow+clew+.25*weight*slack+seam*(t+.1));
	VERTEX.y*=max(.017,hoist);
	if (jib) {
		VERTEX.z-=4.055*h*(1.-hoist);
		VERTEX.y+=.064*sin(t*12.+h*34.)*(1.-hoist);
	}
	else {
		VERTEX.x+=.092*sin(h*53.+t*.41)*(1.-hoist);
		VERTEX.y+=.095*(1.-hoist)*(.75+sin(h*61.7+t*3.)*.35);
	}
	float normal_z=-crosswind*(.147+.34*drive)*cos(t*3.14159);
	NORMAL=normalize(vec3(1.,-.16*weight*crosswind,normal_z));
}
void fragment(){
	vec3 cloth=texture(weave,UV).rgb;
	ALBEDO=cloth;
	ROUGHNESS=.879;
	BACKLIGHT=cloth*.46;
	EMISSION=cloth*.081;
}
"""
	_flag_shader=Shader.new()
	_flag_shader.code="""
shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float k=max(0.,VERTEX.z);
	VERTEX.x+=k*(.112*sin(k*8.-5.9*TIME)+.044*sin(k*15.-11.2*TIME));
	VERTEX.y+=k*(.049*sin(k*4.5-TIME*7.)-.05);
}
void fragment(){
	ALBEDO=pow(COLOR.rgb,vec3(.78));
	ROUGHNESS=.82;
	BACKLIGHT=ALBEDO*.37;
}
"""
	hydro=Hydro.new()
	cutter=Cutter.new(world,hydro)
	fishery=Nets.new(world,cutter)
	_assemble()
	_make_wake()
	_make_audio()
	_new_salvage()
	load_state({})

func _assemble():
	var pack=load(DIR+"cutter.glb")
	var buoy
	var pennant=ShaderMaterial.new()
	pennant.shader=_flag_shader
	for n in BERTHS:
		if n in Hydro.BERTHS:
			fleet[n]=cutter.assemble(world.root,n)
			_nodes[n]={}
			continue
		var vessel=pack.instantiate()
		world.root.add_child(vessel)
		vessel.name="Mistral"+str(n)
		fleet[n]=vessel
		var pieces={}
		for mesh in vessel.get_children():
			pieces[mesh.name]=mesh
			if not mesh is MeshInstance3D:continue
			mesh.visibility_range_end=615.
			mesh.visibility_range_end_margin=37.
			for j in mesh.mesh.get_surface_count():
				var paint=mesh.get_active_material(j)
				if paint is StandardMaterial3D:
					if paint.albedo_texture:paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					if paint.emission_enabled:paint.emission_energy_multiplier=1.61
			if mesh.name in ["Jib","Mainsail"]:
				var canvas=ShaderMaterial.new()
				canvas.shader=_canvas_shader
				canvas.set_shader_parameter("weave",mesh.get_active_material(0).albedo_texture)
				canvas.set_shader_parameter("jib",mesh.name=="Jib")
				mesh.material_override=canvas
				mesh.extra_cull_margin=6
			elif mesh.name in ["Pennant","Ensign"]:
				mesh.material_override=pennant
		buoy=pieces.Buoy.mesh
		pieces.Buoy.visible=false
		_nodes[n]=pieces
	for p in PEGS:
		if _depth(p)<1.1:continue
		var mark=MeshInstance3D.new()
		mark.mesh=buoy
		mark.visibility_range_end=373.
		mark.visibility_range_end_margin=34.
		world.root.add_child(mark)
		mark.position=p
		_marks.append(mark)
	_bridge=OmniLight3D.new()
	_bridge.light_color=Color("ffcb7e")
	_bridge.omni_range=5.76
	_bridge.light_energy=1.63
	_bridge.visible=false
	world.root.add_child(_bridge)

func _make_audio():
	for code in ["waves","timber","slip","bell"]:
		var speaker=AudioStreamPlayer.new()
		var wave=load(DIR+code+".wav").duplicate()
		if code!="bell":
			wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wave.loop_end=roundi(wave.get_length()*wave.mix_rate)-1
		speaker.stream=wave
		speaker.volume_db=-52
		world.root.add_child(speaker)
		_sounds[code]=speaker

	for name in ["idle","rev"]:
		var motor_sound=AudioStreamPlayer.new()
		motor_sound.stream=load("res://assets/touring/"+name+".ogg").duplicate()
		motor_sound.stream.loop=true
		motor_sound.volume_db=-52.
		world.root.add_child(motor_sound)
		_sounds[name]=motor_sound

func set_paused(on):
	for source in _sounds.values():source.stream_paused=on

func _sound_bell():
	if g.testing:return
	_sounds.bell.volume_db=-17
	_sounds.bell.pitch_scale=.89+.058*cos(_clock)
	_sounds.bell.play()

func _run_audio(dt):
	if not active or g.testing:return
	var rate=clampf(absf(speed)*.074,.0,1.)
	var strengths={"waves":-29.+rate*13.,"timber":-38.+rate*8.+absf(_rudder)*2.6,"slip":-47.+rate*13.}
	_sounds.waves.pitch_scale=.85+rate*.42
	_sounds.timber.pitch_scale=.93+rate*.14
	_sounds.slip.pitch_scale=.73+rate*.2
	if motor():
		strengths.idle=-31.-rate*11.
		strengths.rev=-43.+rate*20.
		strengths.timber-=8.
		_sounds.idle.pitch_scale=.666+.334*rate
		_sounds.rev.pitch_scale=.573+.477*rate+sin(_clock*3.23)*.021
	for key in strengths:
		var a=_sounds[key]
		if not a.playing:a.play()
		a.volume_db=move_toward(a.volume_db,strengths[key],dt*61.)

func _stop_audio():
	for source in _sounds.values():source.stop()

func _make_wake():
	# Layered frothy bow waves and a broken wake moving aft in local space.
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded;
uniform sampler2D froth: source_color, filter_linear_mipmap, repeat_enable;
uniform float power=0.;
uniform float flow=0.;
uniform float plankton=0.;
float hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,.0)),f.x),
	           mix(hash(i+vec2(.0,1.)),hash(i+vec2(1.)),f.x),f.y);
}
void vertex(){
	VERTEX.y+=.018*sin(VERTEX.z*2.3-TIME*6.3);
}
void fragment(){
	vec2 q=vec2(UV.x,UV.y*14.-flow*.746);
	float a=noise(q*vec2(4.3,2.17)+TIME*.32);
	float b=noise((q+a*.14)*vec2(11.71,6.3)-TIME*.364);
	float c=noise((q+b*.086)*vec2(21.55,12.1)+TIME*.31);
	float lace=texture(froth,q*vec2(1.9,.85)+.42*vec2(a,b)).r;
	float ridge=.38+.23*(a-.5)+.13*(b-.5)+.072*sin(q.y*6.);
	float foam=smoothstep(.34,.723,.17*a+.32*b+.31*c+.24*lace);
	float d=abs(UV.x-ridge);
	float mask=1.-smoothstep(.013,.234+.174*c,d);
	mask*=smoothstep(.0,.134,UV.x)*(1.-smoothstep(.69,.997,UV.x));
	mask*=smoothstep(.0,.052,UV.y)*(1.-smoothstep(.14,1.,UV.y));
	float crest=(1.-smoothstep(.006,.071,d))*.39;
	ALBEDO=mix(vec3(.074,.312,.326),vec3(.67,.844,.82),foam*.78+crest);
	// Soft nocturnal glow only where the hull shears the surface.
	float spark=pow(smoothstep(.44,.9,c),3.)*foam;
	ALBEDO*=mix(vec3(1.),vec3(.12,.68,.98),min(plankton,1.));
	EMISSION=vec3(.006,.73,2.18)*plankton*(.32+spark*3.+crest);
	ALPHA=clamp(mask*(.071+.646*foam+crest+plankton*.28)*power,.0,.79);
}
"""
	_wake_material=ShaderMaterial.new()
	_wake_material.shader=shader
	_wake_material.set_shader_parameter("froth",load("res://assets/north/snow_02_Diffuse.jpg"))
	var wake=MeshInstance3D.new()
	var mesh=ImmediateMesh.new()
	wake.mesh=mesh
	wake.material_override=_wake_material
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.visible=false
	world.root.add_child(wake)
	_waves.append(wake)
	_build_spray()

func _depth(p):
	return WATER-float(world.height(p.x,p.z))

func _forward(angle):
	return Vector3(-sin(angle),0,-cos(angle))

func _gap(p,q):
	return Vector2(p.x-q.x,p.z-q.z).length()

func _nearest(p):
	var n=4
	var best=INF
	for i in BERTHS:
		var d=_gap(p,BERTHS[i])
		if d<best:
			n=i
			best=d
	return n

func motor():
	return port in Hydro.BERTHS

func prompt():
	var office=watch.office(self)
	if office:return watch.prompt(office)
	if _nearest(g.player.position) in Hydro.BERTHS:return "E    驾驶近海渔艇    /    Y    栈桥抛竿"
	return "E    驾驶帆船    /    Y    抛竿钓鱼"

func _pin():
	if motor() and world.get("east") and world.east.get("atlas"):return int(world.east.atlas.destination)
	return int(world.selected)

func nearby():
	if active or not world.enabled:return false
	if watch.office(self):return true
	var p=g.player.position
	var i=_nearest(p)
	return p.distance_to(BERTHS[i]+Vector3.UP*1.27)<6.8

func _yaw_to(p):
	return atan2(pos.x-p.x,pos.z-p.z)

func _entry():
	active=true
	_cam_yaw=yaw
	g.arms.visible=false
	g.torch.visible=false
	g.player.velocity=Vector3.ZERO
	g.reload_time=0
	g.building=false
	g.ads=false
	g.rise=0
	_reset_look()
	depth=_depth(pos)
	_closest=_nearest(pos)
	_wind()
	_alert=0
	_last_pin=_pin()
	_lockout=0
	_auto_stop=false
	_bridge.visible=true
	g.cam.fov=71 if deck_view else 60
	set_paused(false)
	_mark_fleet()
	_sync(0)
	_view(.36)

func _release():
	if active:
		g.cam.fov=69
		g.arms.visible=true
		g.player.velocity=Vector3.ZERO
		g.yaw=yaw
		g.pitch=-.065
		g.update_cam()
	active=false
	_auto_stop=false
	_bridge.visible=false
	_stop_audio()
	_clear_course()
	for wake in _waves:wake.visible=false
	for plume in _spray:plume.emitting=false
	_wake_history.clear()
	_abort_hoist()
	fishery.reset()
	flotilla.reset()
	watch.reset()
	echo.clear()
	cutter.hide_hands()

func _reset_look():
	_head=Vector2.ZERO
	_look=Vector2.ZERO
	_hold=0.

func _begin(n):
	port=n
	pos=BERTHS[port]
	yaw=Hydro.home_yaw(port)
	speed=0
	reef=0
	anchored=true
	_heel=0
	_trim=0
	_rudder=0
	_total_journey=0
	_started=false
	_clear_course()
	_entry()
	_sound_bell()
	if motor():
		g.notice(Cutter.IDENTITY[port][0]+"号    ·    W 出港    /    M 标记码头，Q 巡航    /    F 寻鱼",4.25)
		return
	g.notice("海风 17    ·    W 扬帆出港    /    M 选择水域内另一座码头，Q 自动航行",4.25)

func _disembark(n):
	var trip=port!=n
	var source=port
	var journey=_total_journey
	var freight=flotilla.deliver(self,n)
	_release()
	port=n
	pos=BERTHS[n]
	yaw=Hydro.home_yaw(port)
	anchored=true
	speed=0
	reef=0
	_mark_fleet()
	g.player.position=BERTHS[n]+Vector3(-5,1.741,-.18)
	g.yaw=-PI*.5
	g.pitch=-.135
	g.update_cam()
	var reward=""
	if trip and journey>180:
		var mark=str(mini(source,n))+"-"+str(maxi(source,n))
		if mark not in crossings:
			crossings.append(mark)
			g.points(65)
			g.scrap+=30
			reward="    ·    新航线    零件 +30"
	g.notice("已在"+world.site_name(n)+"系泊"+reward+freight,4.15)
	g.sound("load",-7,.73)
	g.save()

func interact():
	if not active:
		if not nearby():return false
		if g.camp.packs.timer>0:
			g.notice("请先完成当前物品操作")
			return true
		var office=watch.office(self)
		if office:
			watch.visit(self,office)
			return true
		_begin(_nearest(g.player.position))
		return true
	if fishery.active:
		fishery.press(self)
		return true
	if motor() and watch.interact(self):return true
	if motor() and flotilla.hail(self):return true
	if _retrieving>=0:
		_abort_hoist()
		g.notice("收回缆绳，已停止打捞")
		return true
	var cache_id=_nearest_signal()
	if cache_id>=0 and _gap(pos,_drift(cache_id))<=13.2:
		_start_hoist(cache_id)
		return true
	var n=_nearest(pos)
	if _gap(pos,BERTHS[n])>world.isles.cfg.mooring_m:
		g.notice("离码头太远    ·    按 G 返港，或驶向同片水域内的其他栈桥",3.2)
	elif absf(speed)>3.6:
		g.notice("请按住 S 制动，再按 E 系泊下船")
	else:_disembark(n)
	return true

func key(code):
	if not active:return
	if fishery.active:
		if code==KEY_F:fishery.press(self)
		return
	if motor() and watch.active and watch.key(self,code):return
	if motor() and flotilla.key(self,code):return
	if motor() and code==KEY_7 and watch.key(self,code):return
	if _retrieving>=0 and code not in [KEY_V,KEY_R,KEY_B]:return
	match code:
		KEY_1,KEY_2,KEY_3,KEY_5,KEY_6:
			if motor():_set_course(Hydro.KEYS[code-KEY_0])
		KEY_V:
			deck_view=not deck_view
			_reset_look()
			g.notice("驾驶台视角" if deck_view else "随船视角",1.8)
		KEY_R:
			_reset_look()
			_cam_yaw=yaw
		KEY_SPACE:
			_clear_course()
			if anchored:
				anchored=false
				g.notice("已起锚    ·    W 给油" if motor() else "已起锚    ·    W 展帆")
			else:
				_auto_stop=true
				g.notice("减速    /    停稳后抛锚")
		KEY_G:
			if destination==port:
				_clear_course()
				g.notice("已切换手动驾驶")
			else:_set_course(port)
		KEY_F:
			if motor():fishery.press(self)
			elif _seeking>=0:
				_clear_course()
				g.notice("结束搜寻，恢复手动操舵")
			else:_find_signal(_nearest_signal())
		KEY_Q:
			if _assisted():
				_clear_course()
				g.notice("已切换手动驾驶")
			else:
				var n=_pin()
				if motor():
					if n not in Hydro.BERTHS or _gap(pos,BERTHS[n])<11.:n=_other_port()
				elif n not in BERTHS or n==port:n=_other_port()
				_set_course(n)
		KEY_B:_sound_bell()

func mouse(delta:Vector2):
	if not active:return
	_look.x=clampf(_look.x-delta.x*.0034*g.sens,-2.24 if deck_view else -PI,2.24 if deck_view else PI)
	_look.y=clampf(_look.y-delta.y*.0034*g.sens,-.77,.91 if deck_view else .39)
	_hold=3.4

func save_state():
	return {"active":active,"port":port,"position":pos,"yaw":yaw,"speed":speed,"reef":reef,"anchor":anchored,
		"destination":destination,"deck":deck_view,"clock":_clock,"distance":distance,"trip":_total_journey,
		"crossings":crossings.duplicate(),"braking":_auto_stop,"retrieved":retrieved.duplicate(),
		"ice_box":flotilla.state(),"harbour":watch.state(),
		"cache_id":_seeking,"hoist":_retrieving,"progress":_recovery_time,"inshore":fishery.state()}

func load_state(data):
	_release()
	if not data is Dictionary:data={}
	port=int(data.get("port",4))
	if port not in BERTHS:port=4
	pos=BERTHS[port]
	yaw=Hydro.home_yaw(port)
	deck_view=data.get("deck",false)
	_clock=float(data.get("clock",0))
	speed=0.0
	reef=0.0
	_rudder=0
	_heel=0
	_trim=0
	_total_journey=0
	anchored=true
	_started=false
	distance=maxf(0.0,float(data.get("distance",0)))
	crossings=data.get("crossings",[]).duplicate()
	retrieved.clear()
	for entry in data.get("retrieved",[]):
		if int(entry) in range(SIGNALS.size()) and int(entry) not in retrieved:retrieved.append(int(entry))
	_refresh_salvage(0.0)
	if data.get("active",false):
		var p=data.get("position",pos)
		if not p is Vector3 or not p.is_finite() or not Bounds.contains(p,4.) or _depth(p)<DRAFT or (motor() and not hydro.clear_of_piers(p)):
			p=BERTHS[port]
		pos=Vector3(p.x,WATER,p.z)
		yaw=wrapf(float(data.get("yaw",Hydro.home_yaw(port))),-PI,PI)
		speed=clampf(float(data.get("speed",0)),-4.,18.91 if motor() else 18.)
		reef=clampf(float(data.get("reef",0)),.0,1.)
		anchored=data.get("anchor",true)
		_total_journey=float(data.get("trip",0.))
		_entry()
		_auto_stop=data.get("braking",false)
		var n=int(data.get("destination",-1))
		var cache_id=int(data.get("cache_id",-1))
		var hauling=int(data.get("hoist",-1))
		if n in BERTHS:_set_course(n,false)
		elif not motor() and cache_id in range(SIGNALS.size()) and cache_id not in retrieved:_find_signal(cache_id,false)
		elif not motor() and hauling in range(SIGNALS.size()) and hauling not in retrieved and _gap(pos,SIGNALS[hauling])<16.:
			_retrieving=hauling
			_recovery_time=clampf(float(data.get("progress",0)),0.,2.83)
	else:_mark_fleet()
	fishery.restore(self,data.get("inshore",{}))
	flotilla.restore(self,data.get("ice_box",{}))
	watch.restore(self,data.get("harbour",{}))


# --- Navigable channels. The lake and the open sea have independent 16 m charts. ---
func _other_port():
	if motor():
		var n=_nearest(pos)
		if n not in Hydro.BERTHS:n=port
		return Hydro.LOOP[(Hydro.LOOP.find(n)+1)%Hydro.LOOP.size()]
	var n=-1
	var nearest=INF
	for site in (LAKE if port in LAKE else SEA):
		if site==port:continue
		var dist=_gap(pos,BERTHS[site])
		if dist<nearest:
			nearest=dist
			n=site
	return n

func _assisted():
	return _seeking>=0 or destination>=0 or fishery.seeking>=0 or flotilla.seeking>=0 or watch.seeking>=0

func _clear_course():
	_routes.clear()
	fishery.seeking=-1
	flotilla.seeking=-1
	watch.seeking=-1
	_seeking=-1
	destination=-1
	returning=false

func _charted(p):
	if not Bounds.contains(p,10.):return false
	if _depth(p)<2.35:return false
	if (p.x>4056. or p.z>4056.) and not hydro.clear_of_piers(p,not motor()):return false
	for n in BERTHS:
		var v=p-BERTHS[n]
		# Reserve a full chart cell at the exposed island piers. The pilot
		# starts rounding a waypoint before reaching its centre.
		if n in Isles.BERTHS and absf(v.x+5.)<GRID and absf(v.z)<2.*GRID and v.z<GRID:return false
		v.z*=Hydro.out(n).z
		if absf(v.x+5)<6.6 and v.z<7.2 and v.z> -164.:return false
	return true

func _chart(lake):
	if _graph.has(lake):return _graph[lake]
	var chart=AStarGrid2D.new()
	chart.cell_size=Vector2(GRID,GRID)
	chart.region=Rect2i(44,8,53,45) if lake else Rect2i(-126,51,253,76)
	chart.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	chart.update()
	var region=chart.region
	for z in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var p=Vector3(x*GRID,WATER,z*GRID)
			if not _charted(p) or _depth(p)<OPEN_WATER:
				chart.set_point_solid(Vector2i(x,z))
			elif _depth(p)<8.0:chart.set_point_weight_scale(Vector2i(x,z),1.7)
	_graph[lake]=chart
	return chart

func _visible_path(a,b):
	var v=b-a
	var d=v.length()
	if d<.1:return true
	var side=Vector3(-v.z,0,v.x).normalized()*3.65
	var count=ceili(d/4.25)
	for j in range(1,count):
		var u=float(j)/count
		var p=a+v*u
		if not _charted(p):return false
		if j>1 and count-j>1 and (not _charted(p-side) or not _charted(p+side)):return false
	return true

func _cell(chart,point):
	var pos2=Vector2i(roundi(point.x/GRID),roundi(point.z/GRID))
	var best=null
	var value=INF
	for k in [1,2,4,7]:
		for x in range(-k,k+1):
			for z in range(-k,k+1):
				var cell=pos2+Vector2i(x,z)
				if not chart.region.has_point(cell) or chart.is_point_solid(cell):continue
				var p=Vector3(cell.x*GRID,WATER,cell.y*GRID)
				var d=p.distance_squared_to(point)
				if d>=value or not _visible_path(point,p):continue
				value=d
				best=cell
		if best!=null:return best
	return null

func _channel_to(start,where):
	var result:Array[Vector3]=[]
	if motor() or start.x>4056. or start.z>4056. or where.x>4056. or where.z>4056.:
		return hydro.corridor(start,where,self)
	if _visible_path(start,where):
		result.append(where)
		return result
	var chart=_chart(port in LAKE)
	var a=_cell(chart,start)
	var b=_cell(chart,where)
	if a==null or b==null:return result
	var cells=chart.get_id_path(a,b)
	if cells.is_empty():return result
	var path:Array[Vector3]=[]
	for v in cells:path.append(Vector3(v.x*GRID,WATER,v.y*GRID))
	path.append(where)
	# Keep the fewest practical gentle turns while preserving a hull-width safety margin.
	var prev=start
	var i=0
	while i<path.size():
		var stop=i
		var far=mini(i+28,path.size()-1)
		for t in range(far,i,-1):
			if _visible_path(prev,path[t]):
				stop=t
				break
		if _gap(prev,path[stop])>.5:result.append(path[stop])
		prev=path[stop]
		i=stop+1
	return result

func _set_course(n,announce=true):
	if n not in BERTHS or (n in LAKE)!=(port in LAKE):
		g.notice("目标码头不在这片水域    /    "+("静水湖港与湖心岛互通" if port in LAKE else "可前往白帆海角、飞鸟礁和外海遗堡"),4)
		return
	_clear_course()
	var berth=BERTHS[n]
	if _gap(pos,berth)<=10.7:
		_auto_stop=true
		g.notice("已进入泊位    /    停稳按 E 下船")
		return
	var approach=berth+Hydro.out(n)*(39. if n in Hydro.BERTHS else 25.)
	var departure=pos
	var current=_nearest(pos)
	if _gap(pos,BERTHS[current])<12 and n!=current:
		departure=BERTHS[current]+Hydro.out(current)*(39. if current in Hydro.BERTHS else 31.)
	var points=_channel_to(departure,approach)
	if points.is_empty():
		g.notice("前方浅滩阻挡，请手动调转船头驶向深水再试")
		return
	if departure!=pos:points.push_front(departure)
	points.append(berth+Hydro.out(n)*4.3)
	_routes=points
	destination=n
	returning=port==n
	_auto_stop=false
	anchored=false
	_last_pin=_pin()
	if announce:
		_sound_bell()
		g.notice("航向    "+world.site_name(n)+"    ·    自动沿深水航道行驶，按 Q 可切回手动",3.36)

func _piloting(dt):
	if _last_pin!=_pin():
		_last_pin=_pin()
		if _last_pin in BERTHS and _last_pin!=destination:_set_course(_last_pin)
	if _routes.is_empty():return Vector2.ZERO
	var target=_routes.front()
	var gap=_gap(pos,target)
	var arrival=_routes.size()==1
	if not arrival and gap<clampf(4.8+absf(speed)*.52,4.8,11.9):
		_routes.pop_front()
		target=_routes.front()
		gap=_gap(pos,target)
		arrival=_routes.size()==1
	if arrival and gap<1.7:
		var n=destination
		var cache_id=_seeking
		var ground=fishery.seeking
		var pier=flotilla.seeking
		var task=watch.seeking
		_clear_course()
		speed=0
		_auto_stop=true
		anchored=true
		if task>=0:g.notice("抵达"+watch.W.LABELS[task]+"    /    按 E "+watch.KIND[watch.kind(task)],4.)
		elif pier>=0:g.notice("抵达"+flotilla.RAFTS[pier].name+"    /    按 E 打招呼，换补给或接货",4.)
		elif ground>=0:g.notice("抵达"+Nets.GROUND[ground][0]+"    /    已抛锚，按 F 下网",4.)
		elif cache_id>=0:g.notice("已靠近漂流箱    /    按 E 绞收物资",3.5)
		else:g.notice("抵达"+world.site_name(n)+"    /    已抛锚，按 E 上岸",4.4)
		_sound_bell()
		return Vector2.ZERO
	var delta=wrapf(_yaw_to(target)-yaw,-PI,PI)
	var limit=16.83 if motor() else 13.83
	if motor() and boost and echo.proximity>66. and absf(delta)<.213:limit=18.91
	var wish=minf(limit,2.55+gap*.286)
	if arrival and gap<25.0:wish=minf(4.68,maxf(1.47,gap*.41))
	if absf(delta)>.69:wish=minf(wish,1.85)
	if absf(delta)>1.21:wish=0
	return Vector2(clampf((delta-.21*_turn)*2.15,-1,1),wish)

func _hull_clear(p,heading):
	if not Bounds.contains(p,9.):return false
	var f=_forward(heading)
	var right=Vector3(-f.z,0,f.x)
	for q in [p,p+f*4.31,p-f*3.89,p+right*1.34,p-right*1.34]:
		if _depth(q)<DRAFT:return false
		if (q.x>4056. or q.z>4056.) and not hydro.clear_of_piers(q,not motor()):return false
		for n in BERTHS:
			var x=q.x-BERTHS[n].x+5.
			if absf(x)>=2.46:continue
			var z=(q.z-BERTHS[n].z)*Hydro.out(n).z
			if z<=6.36 and z>=-145.:return false
	if absf(speed)>.1:
		var sign_v=1. if speed>0 else -1.
		var hit=g.ray(p+Vector3.UP*1.097,f*sign_v,4.88 if sign_v>0 else 4.07)
		if hit and hit.get("normal",Vector3.ZERO).y<.77:return false
	return true

func _warning_hint(msg):
	_warning=msg
	_alert=1.55

func _wind():
	var bearing=.96+.36*sin(_clock*.117)+.126*cos(_clock*.263)
	_wind_speed=6.7+1.26*sin(_clock*.19)+.92*cos(_clock*.067)
	wind=Vector3(sin(bearing),0,cos(bearing))*_wind_speed
	var forward=_forward(yaw)
	var sideways=Vector3(-forward.z,0,forward.x)
	_along=forward.dot(wind)/_wind_speed
	_crosswind=sideways.dot(wind)/_wind_speed
	# A beam or broad reach is quickest. Auxiliary power keeps a headwind navigable.
	_wind_factor=clampf(.52+.318*_along+.414*(1.-_along*_along),.18,1.)

func _sail(dt):
	_wind()
	_alert=maxf(.0,_alert-dt)
	_lockout=maxf(.0,_lockout-dt)
	var steering=float(g.down(KEY_A))-float(g.down(KEY_D))
	var raise_sail=g.down(KEY_W)
	var brake=g.down(KEY_S)
	boost=g.down(KEY_SHIFT)
	if motor():echo.step(self,dt)
	var autopilot=_assisted()
	if autopilot and (brake or absf(steering)>.5):
		_clear_course()
		autopilot=false
		g.notice("已恢复手动操舵",1.45)
	if _retrieving>=0 or fishery.active or flotilla.dialog>=0 or watch.active:
		raise_sail=false
		brake=false
		boost=false
		steering=0.0
	if raise_sail or boost:
		_auto_stop=false
		anchored=false
	var target_speed=.0
	_reversing=false
	if autopilot:
		var cue=_piloting(dt)
		steering=cue.x
		target_speed=minf(cue.y,echo.maximum) if motor() else cue.y
		reef=move_toward(reef,clampf(target_speed*.108,.0,1.),dt*.67)
	elif brake or _auto_stop:
		reef=move_toward(reef,0.,dt*1.17)
		if brake and g.down(KEY_CTRL):
			_reversing=true
			anchored=false
			_auto_stop=false
			target_speed=-3.16
		elif absf(speed)<.21:
			anchored=true
			_auto_stop=false
	elif not anchored:
		if raise_sail or boost:reef=move_toward(reef,1.0,dt*.515)
		target_speed=reef*(2.91+_wind_speed*_wind_factor*(1.39 if boost else .962))
		if _along<-.7:target_speed=maxf(target_speed,reef*3.91)
		if motor():target_speed=reef*(18.91 if boost else 12.36)
	if anchored:
		reef=move_toward(reef,0.,dt*.74)
		target_speed=0.0
	if _lockout>0 and not _reversing and target_speed>0:target_speed=0
	_rudder=lerpf(_rudder,steering,1.-exp(-dt*6.1))
	var rate=.743 if autopilot else lerpf(1.08,.462,clampf(absf(speed)/13.,.0,1.))
	if anchored:rate=0.0
	if _reversing:rate=-.72
	_turn=rate*_rudder
	var next_heading=wrapf(yaw+_turn*dt,-PI,PI)
	var acc=(3.81 if motor() else 3.26) if absf(target_speed)>absf(speed) else (5.8 if autopilot or brake or _auto_stop else 2.57)
	speed=move_toward(speed,target_speed,dt*acc)
	var forward=_forward(next_heading)
	var new_pos=pos+forward*speed*dt
	if motor():new_pos+=watch.drift(self,autopilot)*dt
	var moved=pos.distance_to(new_pos)
	if moved>.00001 and not _hull_clear(new_pos,next_heading):
		if absf(speed)>4:g.sound("metal",-9,.52)
		if _assisted():
			_clear_course()
			if motor():anchored=true
		speed=0.
		reef=0.
		_lockout=.77
		if not Bounds.contains(pos,11.):_warning_hint("航区边界    /    调转船头或按 G 返港")
		else:_warning_hint("浅滩或障碍    /    A 或 D 转向    Ctrl + S 倒车")
	else:
		pos=new_pos
		distance+=moved
		_total_journey+=moved
		_started=_total_journey>86.
	yaw=next_heading
	depth=_depth(pos)
	_forecast_depth=_depth(pos+forward*maxf(9.,speed*2.75))
	if _forecast_depth<DRAFT+1.1 and speed>3.35 and not _assisted():_warning_hint("前方水浅    /    S 减速，注意避让岸线")
	var drift=-.027 if motor() else -.142
	_heel=lerpf(_heel,clampf(drift*_crosswind*reef+_turn*speed*.014,-.184,.184),1.-exp(-dt*2.11))
	_trim=lerpf(_trim,signf(_crosswind)*(.23+.46*clampf(_along+.67,.0,1.))*reef,1.-exp(-dt*1.82))
	_closest=_nearest(pos)

func _wave_at(p):
	return .075*sin(_clock*1.34+p.x*.17+p.z*.11)+.039*sin(.83*_clock+p.z*.41-p.x*.14)

func _pose(p,id,occupied):
	var boat=fleet[id]
	var rig=_nodes[id]
	var heel=_heel if occupied else 0.
	var sail=reef if occupied else 0.
	var head=yaw if occupied else Hydro.home_yaw(id)
	var underway=minf(1.,absf(speed)*.095) if occupied else 0.
	var phase=_clock*1.83+p.x*.133+p.z*.074
	var roll=heel+sin(phase*.86)*.019+sin(phase*1.9)*.008
	var pitch=sin(phase*.706)*.014+.009*cos(phase*1.86)+underway*(.015+.019*sin(phase*1.22))
	var centre=p+Vector3.UP*(_wave_at(p)+.037*sin(phase)+.053*underway)
	boat.global_transform=Transform3D(Basis(Vector3.UP,head)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll),centre)
	if id in Hydro.BERTHS:
		cutter.articulate(self,id,occupied)
		return
	rig.Skipper.visible=occupied and not deck_view
	rig.Helm.rotation.z=_rudder*1.63 if occupied else 0.
	rig.Boom.rotation.y=_trim if occupied else 0.
	rig.Mainsail.rotation.y=rig.Boom.rotation.y
	rig.Cover.rotation.y=rig.Boom.rotation.y
	rig.Cover.visible=sail<.112
	rig.Mainsail.visible=sail>.025
	rig.Jib.visible=sail>.039
	if occupied:
		for sheet in [rig.Mainsail,rig.Jib]:
			sheet.material_override.set_shader_parameter("hoist",sail)
			sheet.material_override.set_shader_parameter("crosswind",clampf(_crosswind*1.44,-1.,1.))
			sheet.material_override.set_shader_parameter("drive",clampf(_wind_factor*.7+underway*.3,.0,1.))
	var apparent=wind-_forward(head)*underway*9.4
	var fly=atan2(apparent.x,apparent.z)-head
	rig.Ensign.rotation.y=fly
	rig.Pennant.rotation.y=fly+.063*sin(phase*2.63)

func _mark_fleet():
	for id in BERTHS:
		var current=active and id==port
		var shown=not active or current or _gap(pos,BERTHS[id])>34
		fleet[id].visible=shown
		if shown and (current or _gap(pos,BERTHS[id])<g.display.fleet_m or not active):
			_pose(pos if current else BERTHS[id],id,current)

func _sync(dt):
	_mark_fleet()
	if not active:return
	g.player.position=pos+Vector3.UP*1.14
	g.player.velocity=Vector3.ZERO
	g.yaw=yaw
	g.pitch=0.
	cutter.pilot_view(self,dt)
	var vessel=fleet[port]
	_bridge.global_position=vessel.global_transform*(Vector3(-.581,2.356,1.246) if motor() else Vector3(-.45,2.113,1.97))
	var force=smoothstep(.45,9.75,absf(speed))
	_update_wake(force)
	if force>.01:
		_last_ripple+=absf(speed)*dt*.491
		_wake_material.set_shader_parameter("flow",_last_ripple)
		_wake_material.set_shader_parameter("power",force)
		var glow=0.
		if port not in LAKE and world.isles:
			glow=world.isles.cfg.wake_intensity*smoothstep(5.7,8.3,absf(world.hour-12.))
		_wake_material.set_shader_parameter("plankton",glow)

func _view(dt):
	if watch.active:
		watch.art.look(watch,self,dt)
		return
	if flotilla.dialog>=0:
		flotilla.look(self,dt)
		return
	_hold-=dt
	if _hold<=0:_look=_look.lerp(Vector2.ZERO,1.-exp(-dt*2.7))
	_head=_head.lerp(_look,1.-exp(-dt*13.5))
	_cam_yaw=lerp_angle(_cam_yaw,yaw,1.-exp(-dt*4.61))
	var vessel=fleet[port]
	var fov=62.
	if deck_view:
		var angles=Basis(Vector3.UP,_head.x)*Basis(Vector3.RIGHT,-.105+_head.y)
		var eye_local=Cutter.EYE if motor() else Vector3(.074,2.673,3.521)
		g.cam.global_transform=Transform3D(vessel.global_basis*angles,vessel.global_transform*eye_local)
		fov=74.0
	else:
		var orient=Basis(Vector3.UP,_cam_yaw+_head.x)
		var arm=Basis(Vector3.RIGHT,_head.y)*Vector3(6.95,8.22,15.2+absf(speed)*.157)
		var target=pos+Vector3.UP*3.978+_forward(yaw)*2.82
		if motor():
			arm=Basis(Vector3.RIGHT,_head.y)*Vector3(4.57,5.673,11.93+absf(speed)*.127)
			target=pos+Vector3.UP*1.98+_forward(yaw)*2.617
		if fishery.active:
			var transition=smoothstep(.0,.84,fishery.set_timer)
			arm=arm.lerp(Vector3(7.36,6.331,9.617),transition)
			target=target.lerp(pos+Vector3.UP*.361-_forward(yaw)*6.82,transition)
		var eye=pos+orient*arm
		var offset=eye-target
		var hit=g.ray(target,offset.normalized(),offset.length())
		if hit and hit.position.distance_to(target)>2.5:eye=hit.position-offset.normalized()*.44
		eye.y=maxf(maxf(WATER+.86,world.height(eye.x,eye.z)+.73),eye.y)
		g.cam.global_position=eye
		g.cam.look_at(target)
		g.cam.rotate_object_local(Vector3.BACK,_heel*.146)
		fov=lerpf(58.,63.,smoothstep(1,14,absf(speed)))
	g.cam.fov=lerpf(g.cam.fov,fov,1.-exp(-dt*11.2))

func step(dt):
	if not world.enabled:return
	_clock+=dt
	cutter.environmental(self)
	basin.step(self,dt)
	watch.step(self,dt)
	flotilla.step(self,dt)
	if active and motor():fishery.step(self,dt)
	_refresh_salvage(dt)
	for mark in _marks:
		var p=mark.position
		if p.distance_squared_to(g.player.position)>448.*448.:continue
		mark.position.y=WATER+_wave_at(p)
		mark.rotation.z=.074*sin(_clock*1.464+p.x)
		mark.rotation.x=.039*cos(_clock*1.871+p.z)
	if active:
		_sail(dt)
		_sync(dt)
		_view(dt)
		_run_audio(dt)
	else:
		_wind()
		for n in BERTHS:
			if g.player.position.distance_squared_to(BERTHS[n])<413.*413.:_pose(BERTHS[n],n,false)


# --- Sailing instruments ---
func _direction_dial(ui):
	var c=Vector2(112,772)
	ui.draw_circle(c,65.,Color("071721e2"),true,-1,true)
	ui.draw_arc(c,52.,0.,TAU,56,Color("84b8b390"),1.75,true)
	for i in range(24):
		var angle=i*TAU/24.
		var f=Vector2(sin(angle),-cos(angle))
		ui.draw_line(c+f*52,c+f*(43 if i%3==0 else 48),ui.ASH,1.26,true)
	var v=Vector2(_crosswind,-_along).normalized()
	var line=v*31.
	ui.draw_line(c-line,c+line,ui.GREEN,2.66,true)
	for s in [-1.,1.]:
		ui.draw_line(c+line,c+line*.53+v.orthogonal()*s*7.,ui.GREEN,2.36,true)
	ui.draw_circle(c,4.6,ui.WHITE)
	ui.txt("风向",112,855,16,ui.WHITE,ui.cn,1,true)

# World-map input arrives in metres, independent of the atlas zoom.
func chart_pick(p:Vector2,radius:float)->bool:
	if not active or not motor() or not p.is_finite() or radius<=.0:return false
	if fishery.active or flotilla.dialog>=0 or _retrieving>=0 or watch.active:return false
	var chosen=-1
	var category=-1
	var nearest=radius*radius
	for id in Hydro.BERTHS:
		var d=hydro.xy(BERTHS[id]).distance_squared_to(p)
		if d<nearest:
			nearest=d
			category=0
			chosen=id
	for j in flotilla.RAFTS.size():
		var d=hydro.xy(flotilla.RAFTS[j].p).distance_squared_to(p)
		if d<nearest:
			nearest=d
			category=1
			chosen=j
	for j in Nets.GROUND.size():
		var d=hydro.xy(Nets.GROUND[j][1]).distance_squared_to(p)
		if d<nearest:
			nearest=d
			category=2
			chosen=j
	if watch.chart_pick(self,p,sqrt(nearest)):return true
	match category:
		0:_set_course(chosen)
		1:flotilla.route(self,chosen)
		2:
			fishery.refresh(self)
			if chosen in fishery.taken:g.notice("这片鱼群今天已收过网，明天再来。")
			elif _gap(pos,Nets.GROUND[chosen][1])<Nets.RADIUS:
				_clear_course()
				_auto_stop=true
				g.notice("已到鱼场    /    停稳后按 F 放网")
			else:fishery._route(self,chosen,true)
		_:return false
	return true

func draw_chart(ui,atlas):
	if active and motor():
		hydro.draw_chart(self,ui,atlas)
		watch.ui.chart(watch,self,ui,atlas)

func draw(ui):
	if not active:return
	var dark=Color("071a23e0")
	if motor():
		if watch.active:
			watch.ui.action(watch,ui)
			return
		flotilla.draw(self,ui)
		if flotilla.dialog>=0:return
		ui.box(1203,31,362,109,dark)
		ui.txt("M   海图      F   寻鱼      4   渔排补给",1221,61,17,ui.AMBER)
		ui.txt("1 芦湾渡    2 渔火埠    3 椰影海岸",1221,93,17,ui.WHITE)
		ui.txt("5 潮汐港    6 蚝湾村    7 海上作业",1221,124,17,ui.WHITE)
		watch.ui.tracking(watch,self,ui)
	if motor():echo.dial(self,ui)
	else:_direction_dial(ui)
	ui.box(191,716,210,131,dark)
	ui.txt(Cutter.IDENTITY[port][0]+"号" if motor() else "海风   /   17",207,747,19,ui.WHITE)
	ui.txt("%03d°"%posmod(roundi(-rad_to_deg(yaw)),360),382,746,18,ui.ASH,ui.nums,2)
	ui.txt("%04.1f"%absf(speed*1.94384),207,791,35,ui.WHITE,ui.nums)
	ui.txt("节",296,791,18,ui.GREEN)
	ui.txt("水深   %.1f m"%maxf(0.,depth),207,830,17,ui.AMBER if depth<4 else ui.ASH)
	ui.box(1234,716,320,131,dark)
	var condition="宽风航行"
	if _along<-.7:condition="顶风   /   辅机助航"
	elif absf(_along)<.3:condition="横风航行"
	elif _along<.0:condition="迎风航行"
	elif _along>.83:condition="顺风航行"
	if anchored:condition="已抛锚"
	elif _reversing:condition="辅机倒车"
	elif _auto_stop or g.down(KEY_S):condition="收帆减速"
	elif reef<.065:condition="收帆"
	if motor():
		condition="双机巡航"
		if anchored:condition="已抛锚"
		elif _reversing:condition="倒车"
		elif _auto_stop or g.down(KEY_S):condition="减速制动"
		elif _assisted():condition="自动驾驶"
		elif boost:condition="全速航行"
	ui.txt(condition,1255,748,19,ui.WHITE)
	ui.txt("风速  %.1f m/s"%_wind_speed,1534,747,16,ui.ASH,ui.cn,2)
	ui.txt(("油门  %d%%" if motor() else "主帆  %d%%")%roundi(reef*100.),1255,789,17,ui.GREEN)
	ui.txt("%.2f km"%(distance*.001),1534,789,17,ui.WHITE,ui.nums,2)
	ui.bar(1255,815,280,6,reef,ui.GREEN)
	var controls="W 扬帆   S 收帆   A / D 转舵   Shift 加速   空格抛锚   V 视角   M 舆图   Q 巡航   G 返港"
	if motor():controls="W 给油   S 减速   A / D 转舵   空格抛锚   V 视角   M 海图   Q 巡航   F 寻鱼   G 返港"
	if _assisted():controls="Q 恢复手动    ·    S 立即制动    ·    V 切换视角    ·    鼠标观察    ·    G 返港"
	if fishery.active:controls="空格   收绞     /     松开卸力，维持绿色负荷可多获鱼     /     F   收回空网"
	if motor() and _assisted():controls="Q  手动驾驶     ·     Shift  加速     ·     S  制动     ·     V  视角     ·     G  返港"
	if _retrieving>=0:controls="E 中断打捞      ·      V 切换视角      ·      鼠标观察"
	if world.isles.race.gate>=0:controls="W 展帆    ·    A / D 转舵    ·    Shift 加速    ·    S 减速    ·    V 视角    ·    J 退出试航"
	ui.box(420,799,789,47,dark)
	ui.txt(controls,815,829,17,ui.WHITE,ui.cn,1)
	var tip=""
	var color=ui.GREEN
	var cache_id=_nearest_signal()
	if fishery.active:fishery.draw(self,ui)
	elif _retrieving>=0:
		tip="绞盘收缆    /    物资回收  %d%%"%roundi(_recovery_time/HAUL*100.)
		ui.bar(570,757,490,5,_recovery_time/HAUL,ui.GREEN)
	elif _alert>0:
		tip=_warning
		color=ui.AMBER
	elif g.msg_time>0:pass
	elif cache_id>=0 and _gap(pos,_drift(cache_id))<=13.2:
		tip="E 打捞漂流箱" if absf(speed)<2.86 else "S 收帆减速    /    停稳按 E 打捞漂流箱"
	elif _seeking>=0:
		tip="追踪信标    /    漂流箱 %d m"%roundi(_gap(pos,_drift(_seeking)))
	elif motor() and watch.hint(self)!="":tip=watch.hint(self)
	elif motor() and flotilla.hint(self)!="":tip=flotilla.hint(self)
	elif fishery.seeking>=0:
		var ground=Nets.GROUND[fishery.seeking]
		tip="寻鱼    /    "+ground[0]+"    ·    黄浮标 %d m"%roundi(_gap(pos,ground[1]))
	elif destination>=0:
		tip=("返港" if returning else "巡航")+"    /    "+world.site_name(destination)+"    %d m"%roundi(_gap(pos,BERTHS[destination]))
	elif motor():
		if _gap(pos,BERTHS[_closest])<=world.isles.cfg.mooring_m:
			tip="靠近泊位    ·    按 S 减速" if absf(speed)>3.6 else "W  出港    /    E  下船    /    F  前往最近鱼群"
		elif fishery.shoal>=0 and _gap(pos,Nets.GROUND[fishery.shoal][1])<Nets.RADIUS:
			tip="按 S 减速，停稳后按 F 下网" if absf(speed)>2.71 else "黄浮标    /    F 放网    ·    空格绞收"
		elif anchored:tip="W 起锚    ·    F 寻鱼    ·    G 返港"
		elif reef<.15:tip="W 给油    ·    Ctrl + S 倒车    ·    Shift 全速"
		elif _forecast_depth<9.:tip="前方水深    %.1f m    /    S 减速"%maxf(.0,_forecast_depth)
	elif _gap(pos,BERTHS[_closest])<=world.isles.cfg.mooring_m:
		tip="靠近泊位    ·    按 S 收帆减速" if absf(speed)>3.6 else "W  扬帆起航     /     E  靠港下船"
	elif anchored:tip="按 W 起锚扬帆    /    B 鸣钟    /    G 返港"
	elif reef<.14:tip="W 展帆    ·    Ctrl + S  倒车    ·    Q 自动前往另一座港口"
	elif not _started:tip="松开 W 保持航速    ·    按住 S 可收帆停船    ·    B 鸣钟"
	if tip!="":
		ui.box(505,705,620,43,dark)
		ui.txt(tip,815,733,18,color,ui.cn,1)
	if motor():
		ui.box(1234,656,320,47,dark)
		ui.txt("鱼篓  %d / 12"%world.fish.creel,1255,686,17,ui.WHITE)
		ui.txt("今日收网  %d / %d"%[fishery.taken.size(),Nets.GROUND.size()],1534,686,17,ui.GREEN,ui.cn,2)
	elif world.isles.race.gate<0:_signal_ui(ui,cache_id)
	if _assisted() and not _routes.is_empty() and not deck_view and (_seeking<0 or _routes.size()>1):
		var p=_routes.front()+Vector3.UP*.69
		if g.cam.is_position_behind(p):return
		var mark=g.cam.unproject_position(p)-ui.origin
		if mark.x>168 and mark.x<1432 and mark.y>162 and mark.y<654:
			ui.draw_arc(mark,10.0,.0,TAU,28,Color("0e2424d9"),4.45,true)
			ui.draw_arc(mark,10.0,.0,TAU,28,ui.AMBER,1.97,true)
			ui.draw_circle(mark,2.81,ui.WHITE)
			ui.txt("航道",mark.x+16,mark.y+6,16,ui.WHITE,ui.cn,0,true)

func _build_spray():
	var drop=QuadMesh.new()
	drop.size=Vector2(.093,.113)
	var pixels=GradientTexture2D.new()
	pixels.width=24
	pixels.height=24
	pixels.fill=GradientTexture2D.FILL_RADIAL
	pixels.fill_from=Vector2(.5,.5)
	pixels.fill_to=Vector2(1.,.5)
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color("d8fffbba"),Color("b2d9f100")])
	pixels.gradient=gradient
	var material=StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture=pixels
	drop.material=material
	for side in [-1.,1.]:
		var spray=GPUParticles3D.new()
		spray.emitting=false
		spray.amount=116
		spray.lifetime=.57
		spray.randomness=.43
		spray.visibility_aabb=AABB(Vector3(-9,-4,-14),Vector3(18,8,28))
		spray.draw_pass_1=drop
		spray.local_coords=false
		spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var process=ParticleProcessMaterial.new()
		process.direction=Vector3(side,.95,.84)
		process.spread=28.
		process.gravity=Vector3(0,-10.2,0)
		process.initial_velocity_min=.97
		process.initial_velocity_max=3.54
		process.scale_min=.26
		process.scale_max=1.34
		process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents=Vector3(.077,.041,.52)
		spray.process_material=process
		world.root.add_child(spray)
		_spray.append(spray)

func _update_wake(force):
	if DisplayServer.get_name()=="headless":return
	var yaw_basis=Basis(Vector3.UP,yaw)
	for i in 2:
		var plume=_spray[i]
		plume.global_transform=Transform3D(yaw_basis,pos+yaw_basis*Vector3((i*2-1)*1.035,.116,-2.26))
		plume.amount_ratio=force*.87
		plume.emitting=force>.145
	var wake=_waves[0]
	wake.visible=force>.006
	if not wake.visible:
		_wake_history.clear()
		return
	if _wake_history.is_empty() or _wake_history.front().distance_squared_to(pos)>.49:
		_wake_history.push_front(pos)
		if _wake_history.size()>38:_wake_history.pop_back()
	var mesh=wake.mesh
	mesh.clear_surfaces()
	# Sample the actual track at the stern, so the white water bends around turns.
	var forwards=_forward(yaw)
	var path=PackedVector3Array()
	for j in range(38):
		var p=pos+forwards*((7-j)*.704)
		var k=j-7
		if k>=0 and k<_wake_history.size():p=_wake_history[k]
		elif k>=_wake_history.size():p=path[j-1]+(path[j-1]-path[j-2])
		path.append(p)
	for s in [-1.,1.]:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in path.size():
			var t=j/37.
			var wide=.131+.331*j
			var r=minf(.236*j,1.17)+.886*t+3.21*t*t
			var dir=path[maxi(0,j-1)]-path[mini(37,j+1)]
			var side=Vector3(-dir.z,0,dir.x).normalized()
			for v in [0.,1.]:
				var p=path[j]+side*s*(r+(v-.368)*wide)
				mesh.surface_set_uv(Vector2(v,t))
				mesh.surface_add_vertex(p+Vector3.UP*.108)
		mesh.surface_end()

# --- Drifting emergency supplies ---
const SIGNALS=[
	Vector3(1275,-8,301),Vector3(933,-8,566),Vector3(1140,-8,683),
	Vector3(-512,-8,1381),Vector3(-1154,-8,1984),Vector3(529,-8,1650),Vector3(1311,-8,1907),Vector3(831,-8,1228)]
const HAUL=2.85
var retrieved:Array[int]=[]
var _floaters=[]
var _line:MeshInstance3D
var _retrieving=-1
var _recovery_time=.0
var _seeking=-1

func _new_salvage():
	var pack=load(DIR+"relief.glb")
	var cable=CylinderMesh.new()
	cable.top_radius=.017
	cable.bottom_radius=.017
	cable.height=1.
	cable.radial_segments=6
	var hemp=StandardMaterial3D.new()
	hemp.albedo_color=Color("c9ae71")
	_line=MeshInstance3D.new()
	_line.mesh=cable
	_line.material_override=hemp
	_line.visible=false
	world.root.add_child(_line)
	var band=StandardMaterial3D.new()
	band.albedo_color=Color("e06323")
	band.roughness=.56
	var lamp=StandardMaterial3D.new()
	lamp.emission_enabled=true
	lamp.emission=Color("ff5a0e")
	lamp.emission_energy_multiplier=5.74
	var ring=TorusMesh.new()
	ring.inner_radius=.684
	ring.outer_radius=.948
	ring.rings=22
	ring.ring_segments=8
	var beacon=SphereMesh.new()
	beacon.radius=.09
	beacon.height=.189
	beacon.radial_segments=9
	beacon.rings=6
	for n in SIGNALS.size():
		var item=pack.instantiate()
		world.root.add_child(item)
		var canopy=item.find_child("Canopy",true,false)
		canopy.visible=false
		canopy.queue_free()
		var mark=MeshInstance3D.new()
		mark.mesh=ring
		mark.position=Vector3(0,.26,0)
		mark.material_override=band
		item.add_child(mark)
		var light=MeshInstance3D.new()
		light.mesh=beacon
		light.material_override=lamp
		light.position=Vector3(.391,.944,.31)
		item.add_child(light)
		_floaters.append({"mesh":item,"light":light})

func _drift(n):
	var a=n*2.179+_clock*.218
	var p=SIGNALS[n]+Vector3(1.27*cos(a),0,.97*sin(a*.81))
	p.y+=_wave_at(p)-.234
	if active and _gap(pos,p)<5.65:
		var f=_forward(yaw)
		var s=Vector3(-f.z,0,f.x)
		var crossing=(p-pos).dot(s)
		var length_along=absf((p-pos).dot(f))
		var clearance=2.48*(1.-smoothstep(3.18,5.57,length_along))
		if absf(crossing)<clearance:p+=s*(clearance-absf(crossing))*(1 if crossing>=0. else -1)
	return p

func _nearest_signal():
	if motor():return -1
	var best=-1
	var gap=INF
	for i in SIGNALS.size():
		if (i<3)!=(port in LAKE) or i in retrieved:continue
		var d=_gap(pos,SIGNALS[i])
		if d<gap:
			best=i
			gap=d
	return best

func _find_signal(n,announce=true):
	if n<0 or n>=SIGNALS.size():
		g.notice("这片水域的漂流物资已全部回收")
		return
	_clear_course()
	if _gap(pos,_drift(n))<11.:
		_auto_stop=true
		g.notice("已接近漂流箱    /    停稳按 E 回收物资")
		return
	var start=pos
	if _gap(pos,BERTHS[port])<12.:start=BERTHS[port]+Vector3.BACK*31.
	var stop=SIGNALS[n]+(start-SIGNALS[n]).normalized()*6.74
	var path=_channel_to(start,stop)
	if path.is_empty():
		g.notice("未能识别安全航道，请先驶离浅水区")
		return
	if start!=pos:path.push_front(start)
	_routes=path
	_seeking=n
	_auto_stop=false
	anchored=false
	_last_pin=_pin()
	if announce:
		_sound_bell()
		g.notice("已锁定漂流箱的求救信标    /    自动靠近，按 F 取消",3.38)

func _start_hoist(n):
	if absf(speed)>2.86:
		g.notice("请先减速，按住 S 停船后再打捞")
		return
	_clear_course()
	speed=0.
	anchored=true
	_retrieving=n
	_recovery_time=.0
	g.sound("metal",-9,.64)

func _abort_hoist():
	_retrieving=-1
	_recovery_time=0.
	_line.visible=false

func _finish_hoist(n):
	_abort_hoist()
	retrieved.append(n)
	_floaters[n].mesh.visible=false
	g.scrap+=18
	g.kits+=1
	g.points(45)
	g.sound("load",-3,1.08)
	g.notice("漂流箱    %d / %d    ·    急救包 +1    零件 +18"%[retrieved.size(),SIGNALS.size()],3.7)
	if retrieved.size()==SIGNALS.size():
		g.points(120)
		g.warning("海风 17    /    全部遇险物资已回收")
	g.save()

func _refresh_salvage(dt):
	for j in _floaters.size():
		var item=_floaters[j]
		var obj=item.mesh
		obj.visible=j not in retrieved and _gap(g.player.position,SIGNALS[j])<251.
		if not obj.visible:continue
		var t=_clock+j*4.29
		item.light.visible=fposmod(t,1.23)<.21
		var p=_drift(j)
		var r=Vector3(.093*sin(t*1.692),j*.79+.089*sin(t*.79),.14*cos(t*2.059))
		if j==_retrieving:
			_recovery_time+=dt
			var amount=clampf(_recovery_time/HAUL,.0,1.)
			var base=fleet[port].global_transform
			var side=1. if (p-pos).dot(base.basis.x)>0 else -1.
			var davit=base*Vector3(0,3.183,1.915)
			var target=base*Vector3(side*.62,1.437,2.28)
			var edge=base*Vector3(side*2.28,.19,2.28)
			p=p.lerp(edge,smoothstep(0,.51,amount))
			p=p.lerp(target,smoothstep(.52,.982,amount))
			p.y+=.824*sin(smoothstep(.4,.988,amount)*PI)
			r=r.lerp(Vector3(0,yaw,0),smoothstep(.16,.94,amount))
			var end=p+Vector3.UP*1.047
			var dy=(davit-end).normalized()
			var dx=dy.cross(Vector3.FORWARD if abs(dy.z)<.91 else Vector3.RIGHT).normalized()
			_line.global_transform=Transform3D(Basis(dx,dy*end.distance_to(davit),dx.cross(dy).normalized()),(end+davit)*.5)
			_line.visible=true
			if amount>=1.0:_finish_hoist(j)
		obj.global_position=p
		obj.rotation=r

func _signal_ui(ui,cache_id):
	var x=1546
	ui.box(x-265,127,265,50,Color("071a23d1"))
	ui.txt("漂流箱   %d / 8"%retrieved.size(),x-249,159,17,ui.WHITE)
	var cue="F 搜寻" if _seeking<0 else "F 取消"
	if cache_id<0:cue="水域清空"
	if _retrieving>=0:cue="打捞中"
	ui.txt(cue,x-16,159,17,ui.GREEN,ui.cn,2)
	if cache_id<0 or _retrieving>=0:return
	var p=_drift(cache_id)+Vector3.UP*1.63
	if g.cam.is_position_behind(p):return
	var dist=_gap(pos,p)
	if dist>176.:return
	var screen=g.cam.unproject_position(p)-ui.origin
	if screen.x<124 or screen.x>1462 or screen.y<196 or screen.y>654:return
	var amber=ui.GREEN if dist<13.2 else ui.AMBER
	ui.draw_circle(screen,5.,Color("11242bd0"))
	ui.draw_circle(screen,3.,amber)
	ui.txt("信标   %d m"%roundi(dist),screen.x,screen.y-15,16,amber,ui.cn,1,true)
