extends Node3D
# One instanced flock, one flight of butterflies and a dusk-only bank of fireflies.
# Positions are in world space. Wing motion is on the GPU, independent of the AI tick.
const DIR="res://assets/wildlife/"
const WING_SHADER="""
shader_type spatial;
render_mode cull_disabled;
uniform bool butterfly = false;
varying float bird;
void vertex(){
	float d=abs(VERTEX.x);
	float phase=INSTANCE_CUSTOM.x;
	float rate=INSTANCE_CUSTOM.y;
	float wing=UV.x;
	bird=INSTANCE_CUSTOM.z;
	float gate=smoothstep(.17,.48,sin(TIME*1.27+2.0*phase)+.21*sin(.68*TIME-phase));
	float angle=.16-.32*wing+mix(.08,.72,max(gate,INSTANCE_CUSTOM.w))*sin(TIME*rate+phase-wing*.61);
	float pivot=.037;
	if(butterfly){
		pivot=.001;
		angle=.38+.92*sin(TIME*rate+phase-wing*.14)+.14*sin(phase+TIME*4.9);
	}
	if(wing>.0){
		float side=sign(VERTEX.x);
		float c=cos(angle),s=sin(angle);
		float span=d-pivot;
		VERTEX.x=side*(pivot+span*c);
		VERTEX.y+=span*s;
		NORMAL=normalize(vec3(-side*s,c,.01));
	}
}
void fragment(){
	vec3 tint=COLOR.rgb;
	if(!butterfly) {
		vec3 crow=vec3(.026,.033,.045)+tint*.033;
		tint=mix(crow,tint,bird);
		if(!FRONT_FACING && UV.x>.0) tint=mix(tint,vec3(.81,.84,.85),bird*.35*(1.-smoothstep(.61,.85,UV.x)));
	} else {
		vec3 hue=mix(vec3(1.,.43,.07),vec3(.36,.8,1.0),bird);
		tint*=hue;
		EMISSION=tint*.22;
	}
	ALBEDO=tint;
	ROUGHNESS=.87;
	SPECULAR=.12;
}
"""
const LANTERN_SHADER="""
shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
varying vec2 strength;
void vertex(){
	vec3 p=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
	float pulse=sin(TIME*INSTANCE_CUSTOM.y+INSTANCE_CUSTOM.x);
	float blink=smoothstep(.13,.95,pulse+.31*sin(TIME*.95+INSTANCE_CUSTOM.x));
	strength=vec2((.029+blink)*INSTANCE_CUSTOM.w,INSTANCE_CUSTOM.z);
	p.xy+=VERTEX.xy*mix(.63,1.,blink);
	VERTEX=p;
	MODELVIEW_MATRIX=mat4(1.);
}
void fragment(){
	float d=length(UV-.5)*2.;
	float pin=exp(-d*d*462.);
	float glow=exp(-d*6.);
	vec3 yellow=mix(vec3(.62,1.,.13),vec3(1.,.68,.11),strength.y);
	ALBEDO=yellow*(glow*.74+pin*4.0);
	ALPHA=strength.x;
}
"""
var g
var w
var rng=RandomNumberGenerator.new()
var terrain=FastNoiseLite.new()
var flock
var butterflies
var sparks
var groups=[]
var bugs=[]
var loops={}
var birdsong=[]
var calls=[]
var call_delay=1.34
var last_song=-1
var noise_delay=0.
var elapsed=0.
var refresh=0.
var sample_clock=0.
var sunny=1.
var wooded=.5
var warm=1.
var shore=0.
var sea=0.
var insects=1.
var pause_timer=0.
var at_sea=false
var nearest=Vector3.ZERO

func _init(game,frontier):
	g=game
	w=frontier
	name="Migratory birds"
	rng.seed=91705
	terrain.seed=7134
	terrain.frequency=.0035
	visible=false

func _ready():
	_make_tracks()
	flock=_instances(_gull(),44)
	butterflies=_instances(_butterfly(),14)
	var m=QuadMesh.new()
	m.size=Vector2(.236,.236)
	m.material=_shader(LANTERN_SHADER)
	sparks=_instances(m,36)
	if not g.testing:
		for key in ["breakers","meadows"]:
			var path=DIR+key+".wav"
			if not ResourceLoader.exists(path):continue
			var s=AudioStreamPlayer.new()
			s.stream=load(path)
			s.stream.loop_end=int(s.stream.get_length()*s.stream.mix_rate)-1
			s.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			s.volume_linear=0.
			add_child(s)
			loops[key]=s
		for i in 4:
			var path=DIR+"song"+str(i)+".wav"
			if ResourceLoader.exists(path):birdsong.append(load(path))
		for i in 2:
			var voice=AudioStreamPlayer3D.new()
			voice.unit_size=13.
			voice.max_distance=57.
			add_child(voice)
			calls.append(voice)
	reset()

func _instances(mesh,count):
	var n=MultiMeshInstance3D.new()
	var list=MultiMesh.new()
	list.transform_format=MultiMesh.TRANSFORM_3D
	list.use_custom_data=true
	list.instance_count=count
	list.visible_instance_count=0
	list.mesh=mesh
	n.multimesh=list
	n.extra_cull_margin=1.
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return list

func _shader(code):
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=code
	return m

func _triangle(s,a,b,c,color,uv=false,span=1.):
	var normal=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.75:return
	for point in [a,b,c]:
		s.set_uv(Vector2(maxf(.001,absf(point.x)/span) if uv else 0.,0.))
		s.set_normal(normal)
		s.set_color(color)
		s.add_vertex(point)

func _hull(s,rows,color,facets=8):
	for j in rows.size()-1:
		for i in facets:
			var pts=[]
			for part in [0,1,3,2]:
				var station=rows[j+part/2]
				var a=TAU*(i+part%2)/facets
				pts.append(Vector3(station[1]*cos(a),station[3]+station[2]*sin(a),station[0]))
			_triangle(s,pts[0],pts[2],pts[1],color)
			_triangle(s,pts[0],pts[3],pts[2],color)

func _gull():
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white=Color(.89,.9,.93)
	var ash=Color(.46,.54,.64)
	var black=Color(.024,.035,.047)
	_hull(s,[[-.205,.009,.012,.018],[-.114,.044,.057,.002],[-.024,.074,.068,.004],[.094,.064,.06,-.004],[.163,.042,.042,.019],[.203,.042,.047,.039],[.235,.025,.023,.035]],white)
	_hull(s,[[.225,.024,.016,.034],[.274,.012,.009,.029],[.292,.001,.002,.021]],Color(.89,.51,.069),6)
	for side in [-1.,1.]:
		var root=Vector3(.035*side,.022,.099)
		var back=Vector3(.03*side,.017,-.108)
		var wrist=Vector3(.408*side,.093,.124)
		var elbow=Vector3(.382*side,.073,-.049)
		var tip=Vector3(.706*side,.08,.011)
		var primary=Vector3(.782*side,.06,-.07)
		_triangle(s,root,wrist,back,ash,true,.78)
		_triangle(s,wrist,elbow,back,ash,true,.78)
		_triangle(s,wrist,tip,elbow,ash,true,.78)
		_triangle(s,elbow,tip,primary,black,true,.78)
		# Individual primaries fan out and sweep aft, the secondaries stay close to the back.
		for i in 16:
			var u=i/16.
			var v=(i+1.)/16.
			var q0=back.lerp(elbow,u*2.) if u<.5 else elbow.lerp(tip,2.*u-1.)
			var q1=back.lerp(elbow,v*2.) if v<.5 else elbow.lerp(tip,2.*v-1.)
			var reach=(.117 if i>7 else .092)*sin(.57+u*2.14)
			var extension=Vector3(side*smoothstep(.42,1.,u)*.115,-.018,-reach)
			var feather=(q0+q1)*.5+extension
			var color=black if i>12 else white.lerp(ash,.67+.2*sin(i*6.))
			var left=q0+extension*.76-Vector3(.009*side,0.,0.)
			var right=q1+extension*.86+Vector3(.002*side,0.,0.)
			_triangle(s,q0,q1,right,color,true,.78)
			_triangle(s,q0,right,left,color,true,.78)
			_triangle(s,left,right,feather,color,true,.78)
		for i in 4:
			var a=Vector3(side*(i*.025),.018,-.301+i*.008)
			var b=Vector3(side*((i+1)*.025),.019,-.3+i*.008)
			_triangle(s,Vector3(0,.005,-.075),a,b,white)
		var eye=Vector3(.038*side,.049,.212)
		_triangle(s,eye+Vector3(0,.006,0),eye+Vector3(0,-.005,.005),eye-Vector3(0,.004,.008),black)
	s.set_material(_shader(WING_SHADER))
	return s.commit()

func _butterfly():
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink=Color(.034,.026,.031)
	_hull(s,[[-.021,.0002,.0002,0],[-.004,.0027,.0027,0],[.009,.0031,.0032,0],[.014,.001,.001,0]],ink,5)
	for side in [-1.,1.]:
		var base=Vector3(.001*side,0,0)
		var points=[Vector2(.008,.018),Vector2(.021,.028),Vector2(.04,.033),Vector2(.051,.029),Vector2(.056,.02),Vector2(.053,.008),Vector2(.044,-.004),Vector2(.038,-.008),Vector2(.044,-.011),Vector2(.04,-.018),Vector2(.031,-.027),Vector2(.019,-.029),Vector2(.009,-.023),Vector2(.003,-.011)]
		for j in points.size()-1:
			var a=Vector3(side*points[j].x,0,points[j].y)
			var b=Vector3(side*points[j+1].x,0,points[j+1].y)
			var u=a*.77
			var v=b*.77
			var c=Color(.94,.78,.62).lerp(Color(.57,.39,.18),j/14.)
			_triangle(s,base,u,v.lerp(u,.094),c,true,.056)
			_triangle(s,base,v.lerp(u,.094),v,ink,true,.056)
			_triangle(s,u,a,v,ink,true,.056)
			_triangle(s,a,b,v,ink,true,.056)
			var dot=(a+b)*.44+Vector3(0,.00012,0)
			_triangle(s,dot+Vector3(-.001,0,0),dot+Vector3(.001,0,.001),dot+Vector3(.0005,0,-.002),Color.WHITE,true,.056)
		_triangle(s,Vector3(0,0,.012),Vector3(.001*side,0,.01),Vector3(.009*side,.007,.026),ink)
	var mat=_shader(WING_SHADER)
	mat.set_shader_parameter("butterfly",true)
	s.set_material(mat)
	return s.commit()

func reset():
	visible=false
	set_process(false)
	refresh=0.
	pause_timer=0.
	sample_clock=0.
	noise_delay=0.
	call_delay=1.34
	bugs.clear()
	groups.clear()
	write_index=0
	trail.clear()
	puff_index=0
	for batch in [flock,butterflies,sparks,prints,dust]:
		if batch:batch.visible_instance_count=0
	for s in loops.values():
		s.stop()
		s.volume_linear=0.
	for s in calls:s.stop()

func _process(dt):
	# Menus stop the wilderness simulation. Do not leave looping surf playing over the city.
	pause_timer-=dt
	if pause_timer<=0. or not is_visible_in_tree():
		for s in loops.values():s.stream_paused=true
		for s in calls:s.stream_paused=true
		set_process(false)

func scatter(point):
	if point.distance_squared_to(g.player.position)<4900.:
		noise_delay=rng.randf_range(4.2,7.8)
		for s in calls:
			if s.playing:s.stop()
	for f in groups:
		if f.pos.distance_squared_to(point)<9409.:
			f.spooked=5.
			f.danger=point

func _sample(p):
	sunny=smoothstep(-.18,.23,sin((w.hour-6.)*PI/12.))
	var center=w.height(p.x,p.z)
	at_sea=center< -8.
	nearest=Vector3.ZERO
	var coast=0. if at_sea else 111.
	if not at_sea and center<92.:
		for radius in [8.,19.,36.,65.,103.]:
			var offset=Vector3.ZERO
			for j in 8:
				var d=Vector3(sin(j*PI/4),0,cos(j*PI/4))*radius
				if w.height(p.x+d.x,p.z+d.z)< -8.:offset+=d
			if offset.length_squared()>.03:
				nearest=offset.normalized()
				coast=radius
				break
	shore=1.-smoothstep(1.,88.,coast)
	sea=1.-smoothstep(32.,109.,coast)
	var town=maxf(absf(p.x),absf(p.z))<224.
	var runway=p.x>286. and p.x<368. and p.z> -497. and p.z<217.
	if w.get("land") and w.land.has_method("apron"):runway=runway or w.land.apron(p.x,p.z)
	var density=terrain.get_noise_2d(p.x,p.z)*1.5+.47*terrain.get_noise_2d(p.z*2.31,p.x*2.31)-.05
	wooded=0. if town or runway else smoothstep(-.35,.47,density)
	warm=(1.-smoothstep(770.,1030.,-p.z))*(1.-smoothstep(114.,187.,center))
	if p.x< -1984.:
		var western=(1.-smoothstep(855.,1230.,-p.z))*(1.-smoothstep(181.,281.,center))
		warm=lerpf(warm,western,smoothstep(1984.,2180.,-p.x))
	insects=0. if town or runway or at_sea else warm*(1.-shore*.79)
	if w.flight.active:insects*=1.-smoothstep(3.,17.,w.flight.agl)

func _loop(key,gain,dt):
	if not loops.has(key):return
	var s=loops[key]
	if gain>.001 and not s.playing:s.play(rng.randf()*s.stream.get_length())
	if not s.playing:return
	s.volume_linear=lerpf(s.volume_linear,gain,1.-exp(-dt*1.48))
	if s.volume_linear<.0005 and gain<.0005:s.stop()

func _ambience(dt,p):
	if g.testing:return
	var low=1.-smoothstep(8.,69.,w.flight.agl) if w.flight.active else 1.
	var canopy=wooded*warm
	var summer=insects*(.49+.51*wooded)
	var dusk=1.-smoothstep(.02,.8,sunny)
	var hush=1.-smoothstep(1.2,4.,noise_delay)
	_loop("breakers",.203*shore*low,dt)
	_loop("meadows",.075*summer*dusk*hush*low,dt)
	call_delay-=dt
	if call_delay>0. or birdsong.is_empty() or noise_delay>0.:return
	var light=sunny*(1.-shore*.65)*low
	if canopy*light<.16:
		call_delay=.51
		return
	var i=rng.randi_range(0,birdsong.size()-1)
	if i==last_song:i=(i+1)%birdsong.size()
	last_song=i
	var s=calls[0] if not calls[0].playing else calls[1]
	var radius=rng.randf_range(9.,23.)
	var pos=p+Vector3(sin(elapsed*5.2),0,cos(elapsed*5.2))*radius
	pos.y=w.height(pos.x,pos.z)+rng.randf_range(4.5,9.8)
	s.global_position=pos
	s.stream=birdsong[i]
	s.pitch_scale=rng.randf_range(.85,1.17)
	s.volume_db=rng.randf_range(-22.,-15.)+linear_to_db(maxf(.15,canopy*light))
	s.play()
	call_delay=rng.randf_range(3.1,8.74)/(.64+.48*canopy)
	if rng.randf()<.15:call_delay=rng.randf_range(.7,1.4)

func _spawn_birds(p,index,initial):
	var high=w.flight.active and w.flight.agl>31.
	var dir=-g.cam.global_basis.z
	dir.y=0.
	if dir.length_squared()<.01:dir=Vector3.FORWARD
	dir=dir.normalized()
	var distance=[52.,89.,128.,172.][index] if not high else [81.,132.,178.,228.][index]
	var side=1. if rng.randf()>.5 else -1.
	var turn=rng.randf_range(.16,.49)*side if index==0 else rng.randf_range(-1.8,1.8)
	if high:turn*=.48
	var pos=p+dir.rotated(Vector3.UP,turn)*distance
	if sea>.25 and nearest.length_squared()>.1 and index==1:pos=p+nearest*distance
	var over_water=w.height(pos.x,pos.z)< -8.
	var white=over_water or sea>.12 or (p.z>1100. and index>1)
	var height_m=rng.randf_range(6.,17.) if white else rng.randf_range(17.,38.)
	if index>1:height_m+=13.*index
	if high:height_m=maxf(height_m,clampf(w.flight.agl+rng.randf_range(-43.,27.),38.,420.))
	var ground=maxf(-8.,w.height(pos.x,pos.z))
	pos.y=ground+height_m
	if not high:pos.y=maxf(pos.y,p.y+height_m*.64)
	var yaw=atan2(dir.x,dir.z)-side*rng.randf_range(.84,1.7)
	var count=rng.randi_range(5,10)
	var list=[]
	for j in count:
		var slot=(j+1)/2
		var x=slot*(1. if j%2 else -1.)*rng.randf_range(2.25,3.71)
		var z=-slot*rng.randf_range(1.1,3.4)
		var off=Vector3(x,rng.randf_range(-1.2,1.2),z)
		var size=rng.randf_range(.89,1.12) if white else rng.randf_range(.62,.84)
		list.append({"off":off,"size":size,"phase":rng.randf()*TAU,"rate":rng.randf_range(15.,19.) if white else rng.randf_range(21.,25.)})
	return {"pos":pos,"yaw":yaw,"white":white,"agl":height_m,"speed":rng.randf_range(7.8,12.7),
		"arc":rng.randf_range(.103,.248)*side,"age":2.2 if initial else 0.,"spooked":0.,
		"phase":rng.randf()*TAU,"danger":Vector3.ZERO,"list":list,"lifetime":rng.randf_range(31.,64.)}

func _flight(dt,p):
	var visible_birds=0
	var day=smoothstep(.07,.51,sunny)*smoothstep(205.,253.,maxf(absf(p.x),absf(p.z)))
	if day<.01:
		groups.clear()
		flock.visible_instance_count=0
		return
	for idx in 4:
		if groups.size()<=idx:groups.append(_spawn_birds(p,idx,true))
		var f=groups[idx]
		var d=f.pos.distance_to(p)
		if d>307. or f.age>=f.lifetime:
			f=_spawn_birds(p,idx,false)
			groups[idx]=f
			d=f.pos.distance_to(p)
		var visibility=(1.-smoothstep(233.,299.,d))*day
		visibility*=minf(smoothstep(0.,1.9,f.age),smoothstep(0.,2.7,f.lifetime-f.age))
		f.age+=dt
		f.spooked=maxf(f.spooked-dt,0.)
		var spook=smoothstep(.1,3.,f.spooked)
		var drift=f.phase+f.age*.261
		var bank=f.arc*(.48+sin(drift)*.66)
		f.yaw+=dt*bank
		if spook>.01:
			f.yaw=lerp_angle(f.yaw,atan2(f.pos.x-f.danger.x,f.pos.z-f.danger.z),minf(dt*.64*spook,1.))
		var dir=Vector3(sin(f.yaw),0,cos(f.yaw))
		f.pos+=dir*(f.speed+spook*4.34)*dt
		var ahead=f.pos+dir*17.
		var ground=maxf(-8.,maxf(w.height(ahead.x,ahead.z),w.height(f.pos.x,f.pos.z)))
		var above=ground+f.agl+spook*15.2+3.*sin(drift)
		f.pos.y=move_toward(f.pos.y,above,dt*(7.6 if f.pos.y<above else 2.1))
		f.pos.y=maxf(f.pos.y,ground+5.2)
		visibility*=smoothstep(207.,259.,maxf(absf(f.pos.x),absf(f.pos.z)))
		if visibility<.015:continue
		var yaw=Basis(Vector3.UP,f.yaw)
		for item in f.list:
			var phase=f.age*.812+item.phase
			var off=item.off*(1.+.71*spook)
			off+=Vector3(cos(phase)*1.2,sin(phase*.79)*.74,sin(phase*1.3)*1.53)
			var pos=f.pos+yaw*off
			var body=Basis.from_euler(Vector3(-spook*.37+cos(phase*.79)*.052,f.yaw-.12*sin(phase),bank*1.22+sin(phase*.9)*.092))
			var scale_m=item.size*visibility
			flock.set_instance_transform(visible_birds,Transform3D(body.scaled_local(Vector3.ONE*scale_m),pos))
			flock.set_instance_custom_data(visible_birds,Color(item.phase,item.rate,1. if f.white else 0.,spook))
			visible_birds+=1
	flock.visible_instance_count=visible_birds

func _insect_floor(p):
	var floor_y=w.height(p.x,p.z)
	if p.x< -2487. and floor_y<72. and w.get("westalpine"):
		if w.westalpine.water_bounds(p.x,p.z):return 72.
	if p.x< -750. and p.x> -1805. and p.z> -265. and p.z<520. and w.get("rivers"):
		return maxf(floor_y,w.rivers.wet_level(p))
	return floor_y

func _seed_insect(p,i):
	var angle=rng.randf()*TAU
	var radius=rng.randf_range(1.86,7.6) if i<8 else rng.randf_range(3.2,16.2)
	var c=p+Vector3(sin(angle),0,cos(angle))*radius
	c.y=_insect_floor(c)
	return {"center":c,"age":0.,"phase":rng.randf()*TAU,"size":rng.randf_range(.74,1.14),
		"drift":rng.randf_range(.63,1.42),"hue":rng.randf(),"height":rng.randf_range(.52,1.65)}

func _understory(dt,p):
	var day=smoothstep(.35,.74,sunny)
	var night=1.-smoothstep(.07,.46,sunny)
	var sun_count=0
	var dusk_count=0
	var max_bugs=36 if night>.01 else 14
	if insects<.06:max_bugs=0
	for i in max_bugs:
		if bugs.size()<=i:bugs.append(_seed_insect(p,i))
		var b=bugs[i]
		var distance=b.center.distance_to(p)
		if distance>18.6:
			b=_seed_insect(p,i)
			bugs[i]=b
			distance=b.center.distance_to(p)
		b.age+=dt
		if b.center.y< -7.3 or maxf(absf(b.center.x),absf(b.center.z))<207.:continue
		var alpha=minf(smoothstep(0.,.86,b.age),1.-smoothstep(12.7,18.,distance))*insects
		if alpha<=.006:continue
		var t=elapsed*b.drift+b.phase
		var anchor=b.center+Vector3(cos(t),0,sin(t*.83))*1.26
		var floor_y=_insect_floor(anchor)
		anchor.y=floor_y+b.height+sin(t*1.92)*.23
		if floor_y< -7.31:continue
		if i<14 and day>.01:
			var angle=atan2(-sin(t),.83*cos(t*.83))
			var size_m=b.size*day*alpha
			var transform_basis=Basis.from_euler(Vector3(-.23*cos(t*1.92),angle,.48*sin(t*3.71)))
			anchor.y+=.058*sin(t*8.4)
			butterflies.set_instance_transform(sun_count,Transform3D(transform_basis.scaled_local(Vector3.ONE*size_m),anchor))
			butterflies.set_instance_custom_data(sun_count,Color(b.phase,62.+b.drift*11.,1. if b.hue>.62 else 0.,0.))
			sun_count+=1
		if night>.01:
			sparks.set_instance_transform(dusk_count,Transform3D(Basis.IDENTITY,anchor))
			sparks.set_instance_custom_data(dusk_count,Color(b.phase,1.3+b.drift,b.hue,alpha*night))
			dusk_count+=1
	butterflies.visible_instance_count=sun_count
	sparks.visible_instance_count=dusk_count

func step(dt):
	if not is_node_ready():return
	if not visible:visible=true
	if not is_processing():
		for s in loops.values():s.stream_paused=false
		for s in calls:s.stream_paused=false
		set_process(true)
	pause_timer=.25
	elapsed+=dt
	refresh+=dt
	if refresh<.033:return
	var delta=minf(.2,refresh)
	refresh=0.
	noise_delay-=delta
	sample_clock-=delta
	var p=g.player.position
	if sample_clock<=0.:
		sample_clock=.31 if w.flight.active else .59
		_sample(p)
	_advance_tracks()
	_flight(delta,p)
	_understory(delta,p)
	_ambience(delta,p)

# One ring buffer of tracks for all nearby mammals. Each track has a natural lifespan.
# The local forward direction points towards the toes, along the animal's actual gait.
const TRACK_LIMIT=164
const DUST_LIMIT=42
const TRACK_SHADER="""
shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform float clock;
varying vec2 paw;
varying vec3 stamp;
float print_shape(vec2 p,float kind){
	if(kind<.5 || abs(kind-2.)<.5){
		p.x=abs(p.x);
		float toe=length(vec2((p.x-.251+.138*p.y)*1.92,p.y-.038))-.388;
		float spur=length((p-vec2(.28,-.52))*vec2(1.23,.96))-.099;
		return min(spur,toe);
	}
	if(kind<1.5){
		float shoe=length(vec2(p.x*1.07,p.y-.11))-.537;
		float fork=max(abs(p.x)-.1+.41*p.y,p.y-.177);
		return max(shoe,-fork);
	}
	float front=abs(p.x);
	float pad=length((p+vec2(0.,.185))*vec2(.84,1.07))-.316;
	if(kind>5.5) {
		// Otters leave a partial web between rounded toes. A badger leaves
		// much longer nail impressions ahead of its broad forefoot.
		float claws=step(6.5,kind);
		pad=length((p+vec2(.0,.12))*vec2(.71,1.12))-.341;
		for(int i=0;i<5;i++){
			float x=float(i-2)*.202;
			vec2 r=p-vec2(x,.416-.87*x*x+.05*float(i)/4.);
			pad=min(pad,length(r*vec2(1.18,.91))-.118);
			if(claws>.5)pad=min(pad,length((r-vec2(.0,.234))*vec2(2.37,.74))-.064);
			else pad=min(pad,length((r+vec2(x*.161,.163))*vec2(.96,.57))-.099);
		}
	} else if(abs(kind-4.)<.5){
		pad=length((p+vec2(.0,.12))*vec2(.75,1.14))-.41;
		for(int i=0;i<5;i++){
			float x=float(i-2)*.241;
			vec2 v=p-vec2(x,.47-.54*x*x);
			pad=min(pad,length(v*vec2(1.17,.85))-.127);
			pad=min(pad,length((v-vec2(0.,.238))*vec2(1.26,.6))-.047);
		}
	} else {
		float inner=length((vec2(front,p.y)-vec2(.153,.38))*vec2(1.04,.84))-.149;
		float outer=length((vec2(front,p.y)-vec2(.453,.185))*vec2(1.18,.89))-.143;
		pad=min(pad,min(inner,outer));
		if(kind<4.) {
			float claw=length((vec2(front,p.y)-vec2(.159,.613))*vec2(1.42,.72))-.047;
			pad=min(pad,claw);
		}
	}
	return pad;
}
void vertex(){
	float age=clock-INSTANCE_CUSTOM.y;
	float fade=(1.-smoothstep(16.,31.,age))*(1.-smoothstep(19.,35.,distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz)));
	paw=VERTEX.xz*2.;
	stamp=vec3(INSTANCE_CUSTOM.x,INSTANCE_CUSTOM.z,fade*INSTANCE_CUSTOM.w);
	if(fade<.01) VERTEX=vec3(0.);
}
void fragment(){
	vec2 cell=floor(paw*26.);
	float rough=fract(sin(dot(cell,vec2(12.82,78.32)))*3469.);
	vec2 offset=.028*vec2(sin(paw.y*13.4),cos(paw.x*18.3));
	float d=print_shape(paw+offset,stamp.x)+.078*(rough-.53);
	float inside=1.-smoothstep(-.08,.047,d);
	float rim=(1.-smoothstep(.01,.12,d))*(1.-inside);
	float ice=stamp.y;
	float bowl=.64+.41*smoothstep(-.1,.02,d)+.21*rough;
	ALBEDO=mix(vec3(.023,.013,.008),vec3(.052,.085,.132),ice)*bowl+vec3(rim*ice*.33);
	ROUGHNESS=.87;
	SPECULAR=.15;
	ALPHA=(inside*(.58-.18*rough)+rim*.094)*stamp.z;
}
"""
const DUST_SHADER="""
shader_type spatial;
render_mode cull_disabled,depth_draw_never,shadows_disabled;
uniform float clock;
varying vec3 sizes;
float jitter(vec2 p){
	vec3 q=fract(p.xyx*vec3(.103,.107,.113));
	q+=dot(q,q.yzx+33.12);
	return fract((q.x+q.y)*q.z);
}
float pattern(vec2 p){
	vec2 a=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(jitter(a),jitter(a+vec2(1,0)),u.x),mix(jitter(a+vec2(0,1)),jitter(a+1.),u.x),u.y);
}
void vertex(){
	float seed=INSTANCE_CUSTOM.x;
	float age=clock-INSTANCE_CUSTOM.y;
	float t=clamp(age/(.53+.32*seed),0.,1.);
	float pace=INSTANCE_CUSTOM.w;
	float dim=pace*(.23+sqrt(t)*.81);
	float alpha=(1.-t)*(1.-t)*smoothstep(.0,.085,t);
	vec3 p=MODEL_MATRIX[3].xyz+vec3(.37*(seed-.5),.04+.29*t,-.11)*t;
	p.y+=dim*.19;
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz+VERTEX*dim*(1.-step(1.,t));
	MODELVIEW_MATRIX=mat4(1.);
	NORMAL=mat3(VIEW_MATRIX)*vec3(.12,.97,.21);
	sizes=vec3(seed,INSTANCE_CUSTOM.z,alpha);
}
void fragment(){
	float d=length(UV-vec2(.5))*2.;
	float edge=pattern(UV*5.6+sizes.x*34.)*.25+pattern(UV*17.3+sizes.x*52.)*.102;
	float opacity=1.-smoothstep(.05,.95,d+edge-.1);
	ALBEDO=mix(vec3(.32,.225,.143),vec3(.71,.82,.89),sizes.y);
	ROUGHNESS=.94;
	ALPHA=.40*sizes.z*opacity;
}
"""
var trail=[]
var prints
var dust
var write_index=0
var puff_index=0
var last_mark=-999.
var last_puff=-999.

func _make_tracks():
	var plate=PlaneMesh.new()
	plate.size=Vector2.ONE
	plate.material=_shader(TRACK_SHADER)
	prints=_instances(plate,TRACK_LIMIT)
	var plume=QuadMesh.new()
	plume.size=Vector2.ONE
	plume.material=_shader(DUST_SHADER)
	dust=_instances(plume,DUST_LIMIT)

func _advance_tracks():
	if prints.visible_instance_count>0:
		if elapsed-last_mark>31.:
			prints.visible_instance_count=0
			trail.clear()
			write_index=0
		else:prints.mesh.material.set_shader_parameter("clock",elapsed)
	if dust.visible_instance_count>0:
		if elapsed-last_puff>1.:
			dust.visible_instance_count=0
			puff_index=0
		else:dust.mesh.material.set_shader_parameter("clock",elapsed)

func footfall(z):
	if prints==null or z.raid or absf(z.lift)>.07 or z.pos.distance_squared_to(g.player.position)>900. or w.flight.active:return
	if z.speed<.4 or z.pos.y< -7.94:return
	var gap=clampf(.39+z.speed*.116,.41,1.76)
	if z.kind>=6:gap=clampf((.166+z.speed*.078)*z.scale,.134,.51)
	if z.pos.distance_squared_to(z.last_step)<gap*gap:return
	z.last_step=z.pos
	z.print_side=-z.print_side
	var front=Vector3(sin(z.yaw),0,cos(z.yaw))
	var lateral=Vector3(front.z,0,-front.x)
	var p=z.pos+z.print_side*lateral*z.radius*.47-front*z.radius*.96
	var q=g.ray(p+Vector3.UP*.79,Vector3.DOWN,1.46)
	var up=Vector3.UP
	if q:
		up=q.normal
		p=q.position
	else:p.y=w.height(p.x,p.z)
	if up.y<.74 or absf(p.y-z.pos.y)>.39:return
	var x=up.cross(front).normalized()
	var forward=x.cross(up).normalized()
	var size_m=[.175,.253,.169,.231,.39,.241,.123,.128][z.kind]*z.scale
	var orient=Basis(x,up,forward).scaled_local(Vector3(size_m,1.,size_m*1.17))
	var ice=maxf(smoothstep(885.,1310.,-p.z),smoothstep(88.,155.,p.y))
	if p.x< -1984.:
		var western=maxf(smoothstep(1263.,1644.,-p.z),smoothstep(278.,366.,p.y))
		ice=lerpf(ice,western,smoothstep(1984.,2179.,-p.x)*(1.-smoothstep(1760.,1992.,p.z)))
	var power=lerpf(.58,1.,ice)*rng.randf_range(.74,1.)
	if z.kind>=6:power*=1.62
	var slot=write_index%TRACK_LIMIT
	var footprint={"position":p+up*.031,"kind":z.kind,"time":elapsed,"forward":front}
	if slot<trail.size():trail[slot]=footprint
	else:trail.append(footprint)
	write_index+=1
	prints.set_instance_transform(slot,Transform3D(orient,p+up*.014))
	prints.set_instance_custom_data(slot,Color(z.kind,elapsed,ice,power))
	prints.visible_instance_count=mini(write_index,TRACK_LIMIT)
	last_mark=elapsed
	if z.speed>3.9 and p.distance_squared_to(g.player.position)<361.:
		var intensity=clampf(.22+.035*z.speed+.55*z.radius,.42,1.)
		slot=puff_index%DUST_LIMIT
		puff_index+=1
		dust.set_instance_transform(slot,Transform3D(Basis.IDENTITY,p+up*.082))
		dust.set_instance_custom_data(slot,Color(rng.randf(),elapsed,ice,intensity))
		dust.visible_instance_count=mini(puff_index,DUST_LIMIT)
		last_puff=elapsed

# Read the imprint itself. Surviving animals and their current position are never revealed.
func read_sign(eye,direction):
	if direction.y>-.019 or trail.is_empty():return null
	var best=1.
	var mark=null
	for stamp in trail:
		if elapsed-stamp.time>28.:continue
		var d=stamp.position-eye
		var depth=d.dot(direction)
		if depth<.55 or depth>21.:continue
		var radius=.14+.026*depth
		var score=(d-direction*depth).length_squared()/(radius*radius)
		if score>=best:continue
		mark=stamp
		best=score
	if mark:
		var d=mark.position-eye
		if g.ray(eye,d.normalized(),d.length()-.075):return null
	return mark
