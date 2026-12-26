extends RefCounted
# A quiet encounter at three waypoints. Guide deer are never combat targets.
const WAYPOINTS=[Vector2(1296,-1832),Vector2(1024,-1192),Vector2(-680,-1740)]
const NAMES=["霜华","雾歌","星眠"]
const HOMES=["冰门","雾泉","星台"]
const HUES=[Color("89ddff"),Color("76ffce"),Color("e0aeff")]
const TIPS=[Color("71ffe4"),Color("ffeead"),Color("87f6ff")]
const PICKUP=3.95
const OFFSET=Vector2(16,15)
var animals
var wild:
	get:return animals.get_ref()
var w
var g
var deer
var home=-1
var timer=0.
var clock=0.
var retry=0.
var anchor=Vector3.ZERO
var nod
var glints
var shimmer
var skin
var light
var flock
var chimes={}
var remembered=[]
var last=0
var remaining=0.
var interaction=0.
var approaching=false
var inspecting=false
var arrived=false
var spawn_angle=0.
var distance=999.
var resonance=0.
var wing_mesh
var companions=[]

class Bow extends SkeletonModifier3D:
	var angle=0.
	var neck=-1
	var head=-1
	func _process_modification():
		if angle<=.001:return
		var sk=get_skeleton()
		if not sk:return
		if neck<0:
			neck=sk.find_bone("neck1")
			head=sk.find_bone("head")
		for i in [neck,head]:
			if i<0:continue
			var parent=sk.get_bone_parent(i)
			var base=sk.get_bone_global_pose(parent).basis
			var axis=(base.inverse()*Vector3.RIGHT).normalized()
			var amount=angle*(.71 if i==neck else .29)
			sk.set_bone_pose_rotation(i,(Quaternion(axis,amount)*sk.get_bone_pose_rotation(i)).normalized())

const FUR="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pelage : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal,filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform vec3 tips : source_color;
uniform float delight;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	vec4 skin=texture(pelage,UV);
	if(skin.a<.4) discard;
	float grey=dot(skin.rgb,vec3(.4,.44,.16));
	vec3 fur=mix(vec3(.015,.025,.043),vec3(.85,.92,.98),pow(clamp(grey*1.9,0.,1.),.67));
	fur*=mix(vec3(.55,.7,.85),vec3(1.),smoothstep(.42,1.34,local.y));
	float sheen=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.8);
	float wave=sin(local.z*8.+local.y*4.+TIME*1.75);
	float ripple=smoothstep(.57,.99,wave);
	float antler=smoothstep(1.73,1.94,local.y);
	vec3 glow=mix(tint,tips,smoothstep(1.6,2.6,local.y)+ripple*.15);
	ALBEDO=fur*mix(vec3(.56,.69,.77),tint,.3);
	EMISSION=glow*((.1+.3*ripple)*sheen+antler*(.56+.43*ripple)+delight*.17*ripple);
	NORMAL_MAP=texture(detail,UV).rgb;
	NORMAL_MAP_DEPTH=.77;
	ROUGHNESS=.89;
	SPECULAR=.24;
}
"""
const CROWN="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
uniform vec3 tips : source_color;
uniform float delight;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	float h=smoothstep(1.68,2.82,p.y);
	float wave=.5+.5*sin(p.y*9.7-3.5*TIME+sin(p.x*4.9+p.z*3.1));
	float filament=pow(.5+.5*sin(UV.y*18.85+sin(p.y*32.1)*.35+UV.x*5.),7.);
	float pulse=pow(wave,5.);
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	vec3 glow=mix(tint,tips,smoothstep(.43,.96,h+UV.x*.18));
	ALBEDO=mix(vec3(.033,.069,.081),glow,h*.51+filament*.14);
	EMISSION=glow*(.11+.63*h+edge*.44+filament*.29+pulse*(.67+delight*1.12)+smoothstep(.86,1.,UV.x)*1.26);
	ROUGHNESS=.28;
	METALLIC=.37;
}
"""
const SPARKS="""
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never,blend_add;
uniform vec3 tint : source_color;
uniform vec3 tips : source_color;
uniform float delight;
uniform float clock;
varying vec3 star;
void vertex(){
	float phi=INSTANCE_CUSTOM.x;
	float t=clock*INSTANCE_CUSTOM.y+phi;
	float f=INSTANCE_CUSTOM.z;
	float blink=.17+.83*pow(.5+.5*sin(t*3.2),2.);
	vec3 base=MODEL_MATRIX[3].xyz;
	float r=INSTANCE_CUSTOM.w;
	base+=r*vec3(.24*cos(t*1.72),.19*sin(1.13*t),.29*sin(t));
	vec3 pos=(VIEW_MATRIX*vec4(base,1.)).xyz;
	float fade=smoothstep(.62,1.6,-pos.z);
	float size=(.83+.82*blink+.45*delight)*(.68+f*.47)*fade;
	VERTEX=pos+VERTEX*size;
	MODELVIEW_MATRIX=mat4(1.);
	star=vec3(blink,f,fade);
}
void fragment(){
	vec2 q=abs(UV-.5)*2.;
	float d=length(q);
	float gem=exp(-d*d*276.);
	float crosslight=exp(-min(q.x,q.y)*69.-d*6.6)*.57;
	float halo=exp(-d*5.6)*.54;
	ALBEDO=mix(tint,tips,star.y)*(4.6*gem+crosslight+halo)*(1.+delight*.74);
	ALPHA=star.x*star.z;
}
"""

func _init(owner):
	animals=weakref(owner)
	w=owner.world
	g=owner.g

func _mat(code,index):
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=code
	m.set_shader_parameter("tint",HUES[index])
	m.set_shader_parameter("tips",TIPS[index])
	return m

func _branch(st,a,b,c,d,radius,seed):
	var last_ring=[]
	var last_norm=[]
	for k in 15:
		var t=k/14.
		var place=a.bezier_interpolate(b,c,d,t)
		var tangent=a.bezier_derivative(b,c,d,t).normalized()
		var side=tangent.cross(Vector3.BACK).normalized()
		var normal=tangent.cross(side)
		var thick=radius*pow(maxf(.002,1.-t),.76)*(.95+.068*cos(seed+t*17.))
		var ring=[]
		var norms=[]
		for j in 10:
			var phi=j*TAU/10.+seed+t*.34
			var n=side*cos(phi)+normal*sin(phi)
			norms.append(n)
			ring.append(place+n*thick*(1.+.05*sin(phi*3.+seed)))
		if k>0:
			for j in 10:
				for corner in [0,1,3,0,3,2]:
					var m=(j+corner%2)%10
					st.set_normal(last_norm[m] if corner<2 else norms[m])
					st.set_uv(Vector2((k-1.+floori(corner*.5))/14.,(j+corner%2)/10.))
					st.add_vertex(last_ring[m] if corner<2 else ring[m])
		last_ring=ring
		last_norm=norms

func _crown():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fire=[]
	for side in [-1.,1.]:
		var root=Vector3(.105+side*.083,1.623,.708)
		var shoulder=root+Vector3(side*.193,.29,-.083)
		var wrist=root+Vector3(side*1.005,.36,-.535)
		var tip=root+Vector3(side*.89,1.17+.081*side,-.265)
		_branch(st,root,shoulder,wrist,tip,.078,side*.62)
		fire.append(tip)
		for j in 6:
			var t=.18+.124*j
			var base=root.bezier_interpolate(shoulder,wrist,tip,t)
			var lean=side*(-.24 if j%2==0 else .21)
			var length_m=.34+.19*sin(PI*t)+.055*cos(j*3.11+side)
			var a=base+Vector3(side*.11,.118,-.029)
			var b=base+Vector3(lean*.54,length_m*.55,.077)
			var end=base+Vector3(lean,length_m,.15-.28*t)
			_branch(st,base,a,b,end,.043-.003*j,j*.86)
			fire.append(end)
			if j in [1,2,4]:
				var fork=base.bezier_interpolate(a,b,end,.52)
				var peak=fork+Vector3(-lean*.64,.266,.072*side)
				_branch(st,fork,fork+Vector3(-lean*.57,.061,0),peak-Vector3.UP*.097,peak,.021,side*j)
				fire.append(peak)
	st.index()
	var mesh=st.commit()
	var head=wild._attach(deer.sk,"head")
	var n=MeshInstance3D.new()
	n.mesh=mesh
	shimmer=_mat(CROWN,home)
	n.material_override=shimmer
	head.add_child(n)
	for j in 24:
		var a=TAU*j/24.
		fire.append(Vector3(.08+cos(a)*1.08,2.19+.39*sin(a*2.14),.54+.53*sin(a)))
	glints=_lights(head,fire,.263,home,true)
	_moths(glints,home,20,24,4)
	light=OmniLight3D.new()
	light.light_color=HUES[home]
	light.position=Vector3(.1,2.27,.47)
	light.omni_range=4.95
	light.light_energy=.66
	light.shadow_enabled=false
	head.add_child(light)

func _lights(parent,points,size_m,shade,crown):
	var batch=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=points.size()
	var m=QuadMesh.new()
	m.size=Vector2.ONE*size_m
	m.material=_mat(SPARKS,shade)
	mm.mesh=m
	for i in points.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
		var drift=.036 if crown and i<20 else 1.
		mm.set_instance_custom_data(i,Color(i*2.376,.59+.31*cos(i*.75),.5+.5*cos(i),drift))
	batch.multimesh=mm
	batch.extra_cull_margin=3.
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)
	return batch

func _summon(point,id):
	deer=wild._new(wild.STAG,point,-2.33,-7102-id,0,false,1)
	if not deer:return
	wild.targets.erase(deer)
	deer["spirit"]=true
	deer.scale=1.2
	deer.mesh.scale=Vector3.ONE*deer.scale
	deer.state="guide"
	deer.anim.speed_scale=.74
	home=id
	anchor=point
	var mesh=deer.mesh.find_children("*","MeshInstance3D",true,false)[0]
	var original=mesh.get_active_material(0)
	skin=_mat(FUR,id)
	skin.set_shader_parameter("pelage",original.albedo_texture)
	skin.set_shader_parameter("detail",original.normal_texture)
	mesh.set_surface_override_material(0,skin)
	nod=Bow.new()
	deer.sk.add_child(nod)
	_crown()
	spawn_angle=TAU*id/3.
	arrived=false
	timer=3.5
	wild._pose(deer,.03)

func _release():
	if deer and is_instance_valid(deer.node):deer.node.queue_free()
	deer=null
	home=-1
	approaching=false
	inspecting=false
	interaction=0.
	glints=null
	light=null
	nod=null
	skin=null
	shimmer=null

func reset():
	_release()
	_clear_flock()
	retry=0.
	resonance=0.

func save_state():
	return {"remaining":remaining,"last":last,"met":remembered.duplicate()}

func load_state(data):
	reset()
	remembered=[]
	for id in data.get("met",[]):
		if id in [0,1,2] and not id in remembered:remembered.append(id)
	last=clampi(data.get("last",0),0,2)
	remaining=clampf(data.get("remaining",0.),0.,300.) if not remembered.is_empty() else 0.

func _clear_flock():
	if is_instance_valid(flock):flock.queue_free()
	flock=null

func _escort(p,dt):
	if remaining<=0.:
		if flock:_clear_flock()
		return
	if not flock:
		var points=[]
		for i in 11:
			var t=TAU*i/11.
			points.append(Vector3(cos(t)*(2.2+.45*sin(t*2.)),.79+.36*cos(t*3.),sin(t)*2.07))
		flock=_lights(w.root,points,.189,last,false)
		_moths(flock,last,1,10,3)
		flock.global_position=p
	flock.visible=not w.flight.active and not w.binoculars and not wild._protected(p)
	if not flock.visible:return
	var target=p+Vector3.UP*(.57 if wild.riding else .06)
	if flock.global_position.distance_to(target)>7.:flock.global_position=target
	else:flock.global_position=flock.global_position.lerp(target,1.-exp(-dt*3.8))
	flock.rotation.y=clock*.29
	var mat=flock.multimesh.mesh.material
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("delight",resonance)


func _chime(volume):
	if g.testing:return
	if not chimes.has(home):
		var audio=AudioStreamWAV.new()
		audio.mix_rate=16000
		audio.format=AudioStreamWAV.FORMAT_16_BITS
		var data=PackedByteArray()
		data.resize(52800)
		var root_hz=[493.88,440.,392.][home]
		for i in 26400:
			var t=i/16000.
			var y=0.
			for note in 3:
				var a=t-.164*note
				if a<=0.:continue
				var f=root_hz*[1.,1.5,2.][note]*TAU*a
				var harmonics=sin(f)+.31*sin(2.004*f)+.11*sin(3.006*f)+.057*sin(5.15*f)
				y+=harmonics*smoothstep(0.,.036,a)*exp(-a*3.15)
			data.encode_s16(2*i,roundi(y*10244.*smoothstep(0.,.16,1.65-t)))
		audio.data=data
		chimes[home]=audio
	var s=AudioStreamPlayer3D.new()
	s.stream=chimes[home]
	s.volume_db=volume
	s.unit_size=11.
	s.max_distance=62.
	wild.voices.add_child(s)
	s.global_position=deer.head_pos
	s.finished.connect(s.queue_free)
	s.play()

func _find(p):
	if w.flight.active and w.flight.agl>82.:return
	for id in WAYPOINTS.size():
		var center=WAYPOINTS[id]+OFFSET
		if center.distance_squared_to(Vector2(p.x,p.z))>141.*141.:continue
		for n in 14:
			var q=center+Vector2.RIGHT.rotated(n*2.41)*sqrt(n)*.66
			# The tame guide is welcome in the new protected courtyards. Check
			# terrain and overhead clearance, not the hostile habitat mask.
			var point=Vector3(q.x,w.height(q.x,q.y),q.y)
			if w.land.slope(q.x,q.y).y<.88:continue
			if g.ray(point+Vector3.UP*4.75,Vector3.DOWN,4.51):continue
			var blocked=false
			for axis in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				if g.ray(point+Vector3.UP*1.29,axis,1.35):
					blocked=true
					break
			if blocked:continue
			_summon(point,id)
			return

func _close():
	if not deer or w.flight.active or wild.riding or w.binoculars:return false
	var p=g.player.position
	return p.distance_to(deer.pos)<=PICKUP and absf(p.y-deer.pos.y)<1.9 and wild._can_reach(p+Vector3.UP*1.56,deer.body_pos)

func _greeting():
	interaction=3.3
	resonance=1.
	_chime(-8.)

func interact():
	if not _close():return false
	if interaction>0.:return true
	if home in remembered and remaining>0.:
		_greeting()
		g.notice(NAMES[home]+"低头蹭了蹭你的手掌",2.5)
		return true
	if g.camp.packs.timer>0.:
		g.notice("腾出双手再喂食")
		return true
	if g.camp.enabled and not g.cheats[2]:
		if g.camp.d.food<1:
			g.notice("极光灵鹿在等待一份口粮")
			return true
		g.camp.d.food-=1
	var first=not home in remembered
	if first:
		remembered.append(home)
		g.points(45)
	last=home
	var complete=remembered.size()==3
	remaining=300. if complete else 180.
	if first and complete:g.points(120)
	_clear_flock()
	_greeting()
	if first and complete:
		g.notice("三灵共鸣    ·    祝福延长至五分钟    +165 XP",4.4)
	else:
		var bonus="    +45 XP" if first else ""
		g.notice(NAMES[home]+"回应了你    ·    鹿灵同行，抵御严寒"+bonus,3.9)
	return true

func _walk(dt,p):
	timer-=dt
	if distance<10.5 or interaction>0.:
		deer.speed=0.
		var change=atan2(p.x-deer.pos.x,p.z-deer.pos.z)
		if distance>1.6:
			var turn=clampf(angle_difference(deer.yaw,change),-dt*1.25,dt*1.25)
			deer.yaw+=turn
		wild._anim(deer,"idle",.71)
		timer=1.4
		return
	if timer<=0.:
		spawn_angle+=2.37
		deer.goal=anchor+Vector3(sin(spawn_angle),0,cos(spawn_angle))*1.57
		timer=6.3
	if timer>2.3 and wild._flat(deer.goal-deer.pos).length()>.36:
		deer.foot_cd-=dt
		if wild._move(deer,deer.goal-deer.pos,.91,dt):
			wild._anim(deer,"walk",.61)
			return
		timer=1.91
	deer.speed=0.
	wild._anim(deer,"look-around" if timer<1.91 else "idle",.76)

func step(dt):
	clock+=dt
	for lights in companions.duplicate():
		if not is_instance_valid(lights):companions.erase(lights)
		else:lights.material_override.set_shader_parameter("clock",clock)
	retry-=dt
	remaining=maxf(0.,remaining-dt)
	resonance=maxf(0.,resonance-dt*.32)
	var p=g.player.position
	_escort(p,dt)
	if not deer and retry<=0.:
		retry=.79
		_find(p)
	if not deer:return
	distance=p.distance_to(deer.pos)
	if distance>159. or (w.flight.active and w.flight.agl>116.):
		_release()
		return
	interaction=maxf(0.,interaction-dt)
	_walk(dt,p)
	wild._pose(deer,dt)
	approaching=_close()
	inspecting=false
	if w.binoculars and not w.flight.active:
		var dir=deer.body_pos-g.cam.global_position
		inspecting=dir.normalized().dot(-g.cam.global_basis.z)>.979 and wild._can_reach(g.cam.global_position,deer.body_pos)
	if distance<36. and not arrived and not w.flight.active:
		arrived=true
		_chime(-13.)
	var calm=smoothstep(0.,.76,interaction)*smoothstep(0.,.63,3.3-interaction)
	var nodding=.17 if distance<5. and not w.flight.active else 0.
	nod.angle=lerpf(nod.angle,nodding+calm*(.58+.06*sin(clock*6.1)),minf(1.,dt*7.5))
	shimmer.set_shader_parameter("delight",resonance)
	skin.set_shader_parameter("delight",resonance)
	glints.multimesh.mesh.material.set_shader_parameter("clock",clock)
	glints.multimesh.mesh.material.set_shader_parameter("delight",resonance)
	light.light_energy=.59+.12*sin(clock*2.14)+resonance*1.87

func draw(ui):
	if w.binoculars:
		if not deer or not inspecting:return false
		ui.box(918,319,349,89,ui.BG)
		ui.box(918,319,4,89,HUES[home])
		ui.txt("极光灵鹿   ·   "+NAMES[home],938,353,22,HUES[home])
		ui.txt("%d m"%distance,1245,353,18,ui.WHITE,ui.cn,2)
		ui.txt(HOMES[home]+"    /    "+("已结缘" if home in remembered else "靠近后可喂食"),938,386,17,ui.ASH)
		return true
	if remaining>0. and not w.flight.active and not wild._protected(g.player.position) and Vector2(g.player.position.x,g.player.position.z+1420.).length()>163.:
		ui.box(35,119,281,37,ui.BG)
		ui.box(35,119,3,37,HUES[last])
		ui.txt("鹿灵同行    %02d:%02d"%[int(remaining/60.),int(remaining)%60],53,144,17,HUES[last])
		ui.txt("%d / 3"%remembered.size(),298,144,16,ui.WHITE,ui.cn,2)
	if not deer or not approaching or wild.riding:return false
	var text="E   喂食"
	if g.camp.enabled and not g.cheats[2]:text+="    口粮 ×1"
	if home in remembered and remaining>0.:text="E    轻抚"
	if interaction>0.:text="灵光回应"
	ui.box(550,550,500,45,ui.BG)
	ui.txt("极光灵鹿   ·   "+NAMES[home],570,580,19,HUES[home])
	ui.txt(text,1027,580,17,ui.WHITE,ui.cn,2)
	return true

const MOTHS="""
shader_type spatial;
render_mode cull_disabled,unshaded;
uniform vec3 tint : source_color;
uniform vec3 tips : source_color;
uniform float clock;
varying float glow;
void vertex(){
	float phi=INSTANCE_CUSTOM.x;
	float t=clock*INSTANCE_CUSTOM.y+phi;
	vec3 base=MODEL_MATRIX[3].xyz;
	float r=INSTANCE_CUSTOM.w;
	base+=r*vec3(.24*cos(t*1.72),.19*sin(1.13*t),.29*sin(t));
	float phase=.42+.97*sin(45.*clock+phi-UV.x*.16);
	if(UV.x>.0){
		VERTEX.y+=abs(VERTEX.x)*sin(phase);
		VERTEX.x*=cos(phase);
	}
	float yaw=atan(-.41*sin(1.72*t),.29*cos(t));
	mat2 turn=mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)));
	VERTEX.xz=turn*VERTEX.xz;
	float fade=smoothstep(.73,1.66,distance(base,CAMERA_POSITION_WORLD));
	VERTEX=(VIEW_MATRIX*vec4(base+VERTEX*fade*1.29,1.)).xyz;
	MODELVIEW_MATRIX=mat4(1.);
	glow=.48+.31*sin(t*3.2);
}
void fragment(){
	float wing=smoothstep(.1,.87,COLOR.r);
	vec3 color=mix(tint,tips,UV.x);
	ALBEDO=mix(color*.134,color*(1.15+glow),wing);
}
"""
func _moths(lights,index,begin,end,spacing):
	if not wing_mesh:wing_mesh=wild.ecology._butterfly()
	var butterflies=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var ids=range(begin,begin+end,spacing)
	mm.instance_count=ids.size()
	mm.mesh=wing_mesh
	for j in ids.size():
		var source=ids[j]
		mm.set_instance_transform(j,lights.multimesh.get_instance_transform(source))
		mm.set_instance_custom_data(j,lights.multimesh.get_instance_custom_data(source))
	butterflies.multimesh=mm
	butterflies.material_override=_mat(MOTHS,index)
	butterflies.extra_cull_margin=1.
	butterflies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.add_child(butterflies)
	companions.append(butterflies)
