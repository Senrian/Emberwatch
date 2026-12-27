extends RefCounted
# White Hart valley. Mesh, physics, sounds and atlas all use the same survey.
const DIR="res://assets/canyon/"
const BRIDGE=Vector3(-1227.,73.79,401.)
const YAW=.3705
const PLUNGE=[Vector3(-1456.,116.3,156.),Vector3(-1115.,37.24,387.)]
const ROW=8
const STRIP=24
var w
var g
var k
var land
var root
var flow
var spine:PackedFloat32Array
var course=PackedVector2Array()
var ripples=PackedVector4Array()
var ripple=0
var last_rain=-1.
var economy=false
var foot=0
var swim_timer=0.
var depth=0.
var voices=[]
var bridge_lamps=[]
var shoals=[]
var swim_clock=0.
var rng=RandomNumberGenerator.new()
var cast_station=-1
var cast_bias=0.

func _init(world):
	w=world
	g=w.g
	land=w.land
	root=w.root
	k=w.places.k
	rng.seed=13609
	spine=FileAccess.get_file_as_bytes(DIR+"whitehart.trail").to_float32_array()
	for index in range(0,spine.size(),ROW*26):
		course.append(Vector2(spine[index],spine[index+1]))
	flow=ShaderMaterial.new()
	flow.shader=load("res://scripts/current.gdshader")
	var turbulence=load("res://assets/shoreline/eddies.res")
	flow.set_shader_parameter("eddies",turbulence)
	land.ground.set_shader_parameter("shoal",turbulence)
	economy=g.fast
	flow.set_shader_parameter("economy",economy)
	for j in 6:ripples.append(Vector4(0.,0.,-1.,0.))
	flow.set_shader_parameter("wakes",ripples)
	for section in range(0,int(spine.size()/ROW)-1,104):
		watercourse(section,mini(section+104,int(spine.size()/ROW)-1))
	span()
	preload("res://scripts/canyon_rocks.gd").new(self)
	make_spray()
	stock_trout()
	soundscape()

func map_line(u,center,scale):
	var line=PackedVector2Array()
	for v in course:line.append(center+v*scale)
	u.draw_polyline(line,Color("0f3942"),4.3,true)
	u.draw_polyline(line,Color("a0e1e6"),1.7,true)

func station(j):
	var idx=clampi(j,0,int(spine.size()/ROW)-1)*ROW
	return Vector3(spine[idx],spine[idx+2],spine[idx+1])

func watercourse(first,last):
	var m=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	m.set_material(flow)
	var n=0
	for j in range(first,last+1):
		var p=station(j)
		var idx=j*ROW
		var speed=spine[idx+7]
		var arc=spine[idx+6]
		var span_m=spine[idx+3]
		var dir=Vector2(spine[idx+4],spine[idx+5])
		var bank=Vector3(-dir.y,0.,dir.x)
		var forward=(station(j+1)-station(j-1)).normalized()
		var normal=bank.cross(forward).normalized()
		var drop=smoothstep(.48,.94,-forward.y)
		for c in range(STRIP+1):
			var width=(c*2./STRIP-1.)*(span_m+2.84)
			m.set_normal(normal)
			m.set_uv(Vector2(width,arc))
			m.set_uv2(Vector2(span_m,speed))
			m.set_color(Color(.5+.5*dir.x,.5+.5*dir.y,drop))
			m.add_vertex(p+bank*width)
			if c>0 and j>first:
				var prev=n-STRIP-1
				m.add_index(prev-1)
				m.add_index(n-1)
				m.add_index(n)
				m.add_index(n)
				m.add_index(prev)
				m.add_index(prev-1)
			n+=1
	var mesh=MeshInstance3D.new()
	mesh.mesh=m.commit()
	mesh.cast_shadow=0
	mesh.extra_cull_margin=.4
	root.add_child(mesh)

func wet_level(p):
	if p.x<.0 and p.z>4096.:return land.ibera.water_at(p.x,p.z)
	if p.x>4096. and p.z< -1024.:return land.marches.water_at(p.x,p.z)
	if not land.sector.has_point(Vector2(p.x,p.z)):return -8.
	var fields=land.stream_sample(p.x,p.z)
	if fields.x>.38 or fields.y< -8.:return -8.
	# At a vertical drop the sheet detaches from the bed. A walker on the
	# rocks behind it must not be teleported back to the crest.
	if fields.y-p.y>2.76:
		for base in PLUNGE:
			if Vector2(p.x-base.x,p.z-base.z).length()<17.:return base.y
	return fields.y

func standing_on_bridge(p):
	var q=(p-BRIDGE).rotated(Vector3.UP,-YAW)
	return absf(q.x)<2.94 and absf(q.z)<20.8 and absf(q.y)<.39

func wake(at,amplitude=1.):
	ripples[ripple]=Vector4(at.x,at.z,0.,amplitude)
	ripple=(ripple+1)%6

func footstep():
	var p=g.player.position
	if not g.player.is_on_floor():return false
	foot=(foot+rng.randi_range(1,3))%4
	if depth>.07:
		wake(p)
		g.sound("creek"+str(foot),-8,rng.randf_range(.78,.98))
		return true
	if standing_on_bridge(p) or w.ferry.timber(p):
		g.sound("oak"+str(foot),-11,rng.randf_range(.88,.99))
		return true
	if w.hearth.protected(p) or p.y>=144. or p.z<=-1070. or absf(land.height(p.x,p.z)-p.y)>.29:return false
	var ground=land.stream_sample(p.x,p.z)
	if ground.x<3.7 or ground.z<1.86 or land.trail(p.x,p.z)<3.7 or land.slope(p.x,p.z).y<.858:
		g.sound("shale"+str(foot),-9,rng.randf_range(.83,1.058))
	elif p.y>1.:
		g.sound("litter"+str(foot),-11,rng.randf_range(.83,1.07))
	else:return false
	return true

func fishing_pool(p):
	if not land.sector.has_point(Vector2(p.x,p.z)):return -1
	var info=land.stream_sample(p.x,p.z)
	if info.x< -2.35 or info.x>3.77 or p.y-info.y< -.66 or p.y-info.y>2.1:return -1
	var best=-1
	var ds=19.*19.
	for j in range(44,2078,8):
		var center=station(j)
		var d=p.distance_squared_to(center)
		if d>=ds or absf(p.y-center.y)>2.29:continue
		if spine[j*8+7]>.38 or spine[j*8+3]<7.1 or absf(center.y-station(j+21).y)>1.17:continue
		if center.distance_squared_to(BRIDGE)<19.*19.:continue
		ds=d
		best=j
	return best

func cast_to(p):
	cast_station=fishing_pool(p)
	cast_bias=rng.randf_range(-1.26,1.26)
	return float_at(0.)

func float_at(elapsed):
	var position_f=cast_station+minf(elapsed*1.15,11.)
	var index=floori(position_f)
	var pos=station(index).lerp(station(index+1),position_f-index)
	var normal=Vector3(-spine[index*8+5],0.,spine[index*8+4])
	return pos+normal*(cast_bias+sin(elapsed*.89)*.19)

func collect():
	if not g.camp.enabled or w.riding():return false
	var p=g.player.position
	var water=wet_level(p)
	if water< -7.99 or absf(water-p.y)>1.03:return false
	var pack=g.camp.packs
	if pack.weight()+pack.MASS[2]>pack.limit():
		g.notice("背包太重，腾出 0.7 kg 再来装水")
		return true
	g.camp.d.pack[2]+=1
	g.sound("metal",-11,1.16)
	wake(p)
	g.notice("溪水装瓶    /    生水 +1    ·    I 打开背包，用滤芯净化",4.)
	g.save()
	return true

func make_spray():
	for idx in 2:
		var base=PLUNGE[idx]
		var direction=Vector3(5,0,8).normalized() if idx==0 else Vector3(8,0,-3).normalized()
		for drops in [false,true]:
			var shader=ShaderMaterial.new()
			shader.shader=load("res://scripts/mist.gdshader")
			shader.set_shader_parameter("grime",load("res://assets/shoreline/eddies.res"))
			shader.set_shader_parameter("outflow",direction)
			shader.set_shader_parameter("bank",direction.cross(Vector3.UP))
			shader.set_shader_parameter("span",14. if idx==0 else 16.)
			shader.set_shader_parameter("drops",drops)
			shader.render_priority=2
			var quad=QuadMesh.new()
			quad.material=shader
			var batch=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.use_custom_data=true
			batch.mesh=quad
			batch.instance_count=(580 if g.fast else 1280) if drops else (36 if g.fast else 77)
			for j in batch.instance_count:
				batch.set_instance_transform(j,Transform3D.IDENTITY)
				batch.set_instance_custom_data(j,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
			batch.custom_aabb=AABB(Vector3(-18,-6,-18),Vector3(36,21,36))
			var node=MultiMeshInstance3D.new()
			node.multimesh=batch
			node.position=base
			node.visibility_range_end=72. if drops else 320.
			node.cast_shadow=0
			root.add_child(node)

# The feeding lanes bend with the river. Schools stay between riverbed
# and water surface, flee from wading feet and nose back into the flow.
func stock_trout():
	var template=w.fish.art.templates[2]
	for station_id in [73,322,602,902,1197,1284,1565,1658,1713,1899]:
		var middle=station(station_id)
		var group={"center":middle,"base":station_id,"alarm":0.,"fish":[]}
		for j in rng.randi_range(4,8):
			var mesh=MeshInstance3D.new()
			mesh.mesh=template
			var skin=w.fish.art.tint[2].duplicate()
			skin.set_shader_parameter("phase",rng.randf()*TAU)
			skin.set_shader_parameter("vigor",rng.randf_range(.32,.59))
			mesh.material_override=skin
			mesh.visible=false
			mesh.cast_shadow=0
			mesh.visibility_range_end=48.
			mesh.extra_cull_margin=.4
			root.add_child(mesh)
			var shift=rng.randf_range(-4.8,4.8)
			var seed=rng.randf_range(0.,TAU)
			var size=rng.randf_range(.54,1.02)
			mesh.scale=Vector3.ONE*size
			group.fish.append({"node":mesh,"shift":shift,"phase":seed,"depth":rng.randf_range(.18,.46),"size":size})
		shoals.append(group)

func schools(dt,eye):
	swim_clock+=dt
	for lane in shoals:
		var d=eye.distance_squared_to(lane.center)
		if d>53.*53.:
			if lane.fish[0].node.visible:
				for item in lane.fish:item.node.visible=false
			continue
		var panic=depth>.14 and d<9.*9.
		lane.alarm=move_toward(lane.alarm,1. if panic else 0.,dt*(2.5 if panic else .24))
		for fish in lane.fish:
			var phase=swim_clock*.374+fish.phase
			var index=lane.base+fish.shift*2.+sin(phase)*3.11-7.35*lane.alarm
			var j=floori(index)
			var mid=station(j).lerp(station(j+1),index-j)
			var side=Vector3(-spine[j*8+5],0.,spine[j*8+4])
			var across=fish.shift*.62+.91*sin(phase*.63)+sin(swim_clock*.114)*1.47
			var position=mid+side*across
			var bed=land.height(position.x,position.z)
			var high=mid.y-fish.depth-.064*sin(phase*2.71)-.29*lane.alarm
			position.y=maxf(high,bed+.115)
			fish.node.visible=position.y<mid.y-.069
			fish.node.position=position
			fish.node.rotation=Vector3(.059*cos(phase),atan2(spine[j*8+4],spine[j*8+5])+.16*sin(phase*.63)+.064*sin(phase*7.71),.12*sin(phase*2.64))
			fish.node.material_override.set_shader_parameter("vigor",.36+.15*sin(phase)+.692*lane.alarm)

func soundscape():
	for id in ["bird_duck","bird_eagle","bird_heron","bird_king","bird_wing"]:
		g.audio[id]=load(DIR+id+".ogg")
	for surface in ["creek","litter","shale"]:
		for j in 4:
			var id=surface+str(j)
			g.audio[id]=load(DIR+id+".ogg")
	for id in ["rill","falls","falls","canopy"]:
		var player=AudioStreamPlayer.new() if id=="canopy" else AudioStreamPlayer3D.new()
		player.stream=load(DIR+id+".ogg")
		player.stream.loop=true
		player.volume_db=-60.
		if id!="canopy":
			player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
			player.panning_strength=.56 if id=="rill" else .84
			player.unit_size=10.
		g.add_child(player)
		voices.append(player)

func mix_ambience(dt,cam):
	if g.testing:return
	var rill=Vector3.ZERO
	var dist=INF
	if land.sector.grow(64.).has_point(Vector2(cam.x,cam.z)):
		var best=0
		for idx in range(0,int(spine.size()/ROW),24):
			var d=station(idx).distance_squared_to(cam)
			if d<dist:
				best=idx
				dist=d
		for idx in range(best-24,best+25,2):
			var pos=station(idx)
			var d=pos.distance_squared_to(cam)
			if d<=dist:
				rill=pos
				dist=d
		voices[0].position=voices[0].position.lerp(rill,minf(1.,dt*5.)) if voices[0].position.distance_to(rill)<16. else rill
	var levels=[(1.-smoothstep(4.,43.,sqrt(dist)))*.92]
	for j in 2:
		voices[j+1].position=PLUNGE[j]+Vector3.UP*3.
		levels.append(.91*pow(1.-smoothstep(14.,138.,cam.distance_to(PLUNGE[j])),2.))
	var air=1.-smoothstep(5.,42.,cam.y-land.height(cam.x,cam.z))
	var mild=(1.-w.land.night)*(1.-w.weather.frost)*(1.-w.weather.level*.88)
	levels.append(.285*mild*air*smoothstep(-6.,5.,cam.y)*(1.-smoothstep(750.,920.,-cam.z)))
	for i in voices.size():
		var s=voices[i]
		var amount=levels[i]*(1.-w.hollow.blend*.958)*(1.-w.hearth.inside_mix*.91)*(.22 if w.flight.active else 1.)
		if amount>.016 and not s.playing:s.play(rng.randf()*s.stream.get_length())
		s.volume_db=move_toward(s.volume_db,linear_to_db(maxf(.001,amount)),dt*28.)
		if amount<=.016 and s.playing and s.volume_db< -48.:s.stop()

func stop():
	for s in voices:s.stop()
	depth=0.
	for i in ripples.size():ripples[i].z=-1.
	flow.set_shader_parameter("wakes",ripples)

func step(dt):
	var cam=g.cam.global_position
	if economy!=g.fast:
		economy=g.fast
		flow.set_shader_parameter("economy",economy)
	var rain=w.weather.level*(1.-w.weather.frost)
	if absf(last_rain-rain)>.015:
		flow.set_shader_parameter("weather",rain)
		last_rain=rain
	swim_timer-=dt
	if w.in_water and not w.riding() and g.player.velocity.length_squared()>.45 and swim_timer<=0.:
		swim_timer=.66
		wake(g.player.position,1.41)
		g.sound("creek"+str(rng.randi()%4),-12,rng.randf_range(.58,.76))
	var changed=false
	for i in ripples.size():
		if ripples[i].z>=0.:
			ripples[i].z+=dt
			if ripples[i].z>1.55:ripples[i].z=-1.
			changed=true
	if changed:flow.set_shader_parameter("wakes",ripples)
	for lamp in bridge_lamps:lamp.light_energy=.15+w.land.night*2.9
	schools(dt,cam)
	mix_ambience(dt,cam)

# North-south trestle. One collision surface across all 160 hand-laid
# planks prevents wheels or the player's capsule catching on board edges.
func span():
	k.region=23
	k.at(BRIDGE,YAW)
	k.solid(Vector3(0,-.171,0),Vector3(5.81,.342,40.))
	var palette=["bd9f84","c7b192","cdb08d","b69a7b","c3ad95","cba483"]
	for j in 160:
		var z=(j-79.5)*.25
		var length=rng.randf_range(5.77,5.89)
		var height=rng.randf_range(.155,.17)
		k.b(Vector3(0,-height*.5,z),Vector3(length,height,.243),palette[rng.randi()%palette.size()],"boards","box",Vector3(.005*sin(z*17.),0,0))
		for s in [-1,1]:
			for x in [1.32,2.14]:
				k.b(Vector3(s*x,.002,z),Vector3(.034,.009,.034),"573b24","rust","pipe")
	for j in range(-3,4):
		k.b(Vector3(j*.84,-.358,0),Vector3(.24,.43,39.9),"735439","boards")
	for s in [-1,1]:
		# Sink the outside edge of each approach into the road.
		var angle=s*.252
		k.b(Vector3(0,-.421,s*21.),Vector3(5.96,.34,2.29),"b89c79","block","box",Vector3(angle,0,0))
		k.solid(Vector3(0,-.422,s*21.),Vector3(5.9,.34,2.29),null,Vector3(angle,0,0))
		k.b(Vector3(0,-1.92,s*16.66),Vector3(6.43,3.08,1.56),"9a8777","moss")
		k.solid(Vector3(0,-1.92,s*16.66),Vector3(6.41,3.08,1.55))
		k.b(Vector3(2.698*s,.077,0),Vector3(.245,.16,40.),"694632","boards")
		k.solid(Vector3(2.686*s,.601,0),Vector3(.267,1.204,39.94))
		for y in [.58,1.102]:
			k.b(Vector3(2.62*s,y,0),Vector3(.149,.123,39.98),"b39976" if y>1 else "83624a","boards")
		for j in range(-8,9):
			var z=j*2.45
			var x=s*2.735
			var post=1.48 if j%4==0 else 1.21
			k.b(Vector3(x,post*.5-.21,z),Vector3(.195,post+.42,.195),"a58161","boards")
			k.b(Vector3(x,post+.012,z),Vector3(.249,.043,.249),"554337","rust")
			for y in [.31,1.075]:
				k.b(Vector3(x,y,z),Vector3(.229,.087,.227),"936445","rust")
				k.b(Vector3(x-.14*s,y,z),Vector3(.045,.14,.045),"7f6b52","steel","pipe",Vector3(0,0,PI/2))
			if j%4==0 and j!=0:
				k.model("@wooden_lantern_01",Vector3(x,post+.033,z),.17,Vector3.ONE*1.16,137.)
				k.b(Vector3(x,post+.27,z),Vector3(.141,.245,.141),"ffb964","glow","round")
				bridge_lamps.append(k.lamp(Vector3(x-s*.42,post+.3,z),"ffbc69",5.,6.2))
			if j%2==0:k.b(Vector3(0,-.547,z),Vector3(6.16,.252,.41),"594235","boards")
		for j in range(-4,4):
			var z=j*4.9
			w.places.beam(Vector3(s*2.73,.156,z),Vector3(s*2.73,1.009,z+2.45),.084,"876441")
			w.places.beam(Vector3(s*2.73,1.009,z+2.45),Vector3(s*2.73,.156,z+4.9),.084,"876441")
		for h in [-1,1]:
			var x=s*2.39
			var z=h*7.35
			k.b(Vector3(x,-3.89,z),Vector3(.61,7.68,.61),"694633","boards","round")
			k.solid(Vector3(x,-3.89,z),Vector3(.52,7.68,.52))
			for y in [-1.,-3.84,-5.5]:k.b(Vector3(x,y,z),Vector3(.65,.174,.65),"393537","steel","round")
			for sign_z in [-1,1]:
				w.places.beam(Vector3(x,-4.42,z),Vector3(x,-.527,z+sign_z*5.5),.34,"624630")
			w.places.beam(Vector3(x,-5.17,z+.28*s),Vector3(-x,-.61,z+.28*s),.227,"896044")
		var x=3.09*s
		var z=s*20.88
		k.b(Vector3(x,.93,z),Vector3(.168,2.95,.185),"896749","boards")
		k.solid(Vector3(x,1.02,z),Vector3(.2,2.1,.2))
		for row in 2:
			var y=2.18-.398*row
			k.b(Vector3(x,y,z+s*.137),Vector3(2.35,.381,.078),"775338" if row else "355456","boards")
			var label="白 鹿 桥    07" if row==0 else ("← 双瀑潭    鹿鸣滩 →" if s<0 else "← 鹿鸣滩    双瀑潭 →")
			k.label3(label,Vector3(x,y-.023,z+s*.182),.172 if row else .215,"f1dbab",PI if s<0 else 0,false)
	k.flush()
