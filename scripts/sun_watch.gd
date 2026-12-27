extends RefCounted
# Sight the pair from the gallery. Physical position, not an 'on tower'
# flag, governs descent and resuming a save on the upper deck.
const FOOT=Vector3(0,.12,7.82)
const DECK=Vector3(0,32.68,5.09)
var tower
var whales=[]
var beam
var glass
var phase=.0
var studied=false
var focused=.0

func build(road,base):
	tower=base
	var halls=road.halls
	var g=road.g
	var adult=Node3D.new()
	tower.add_child(adult)
	halls._read(road.DIR+"leviathan.land",adult)
	for piece in adult.get_children():
		if piece is MeshInstance3D:
			piece.extra_cull_margin=5.1
			piece.visibility_range_end=1110.
	whales.append(adult)
	var calf=adult.duplicate()
	calf.scale=Vector3.ONE*.52
	tower.add_child(calf)
	whales.append(calf)
	beam=Node3D.new()
	tower.add_child(beam)
	beam.position.y=34.28
	var lamp=SpotLight3D.new()
	lamp.position=Vector3(0,0,-3.55)
	lamp.rotation.x=-.18
	lamp.spot_range=195.
	lamp.light_color=Color("ffdda3")
	lamp.light_energy=19.
	lamp.spot_angle=12.
	lamp.spot_attenuation=2.
	lamp.spot_angle_attenuation=.85
	beam.add_child(lamp)
	glass=OmniLight3D.new()
	tower.add_child(glass)
	glass.position=Vector3(0,34.19,2.1)
	glass.light_color=Color("ffb964")
	glass.light_energy=4.3
	glass.omni_range=10.
	# Light in the coastal haze. Taper alpha at the distant end.
	for j in 4:
		var ray=MeshInstance3D.new()
		var cone=CylinderMesh.new()
		cone.height=111.+j*9.
		cone.top_radius=1.01
		cone.bottom_radius=3.13+j*2.
		cone.cap_bottom=false
		cone.cap_top=false
		cone.radial_segments=28
		ray.mesh=cone
		ray.rotation.x=PI*.5-.13
		ray.position=Vector3(0,-.064*cone.height,-.497*cone.height)
		ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fog=StandardMaterial3D.new()
		fog.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		fog.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		fog.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		fog.albedo_color=Color(1.,.76,.4,.042-j*.007)
		ray.material_override=fog
		beam.add_child(ray)
	road.label(tower,"灯 塔    /    观 鲸 台",Vector3(0,2.58,6.69),.0033)
	move_pair()

func move_pair():
	for i in whales.size():
		var t=phase-i*.439
		var theta=t*2.63+i*.74
		var whale=whales[i]
		var radius=62.+i*13.
		whale.position=Vector3(sin(t)*radius,48.3+7.1*sin(theta)-i*10.,cos(t)*radius)
		whale.rotation=Vector3(.08*sin(theta),t,.14*cos(theta))

func step(road,dt):
	if not tower or not tower.is_visible_in_tree():return
	var g=road.g
	var here=tower.to_local(g.player.position)
	beam.rotation.y+=dt*.71
	beam.visible=road.w.land.night>.14 or road.w.hour>17.2
	glass.visible=beam.visible
	phase=fposmod(phase+dt*.094,TAU)
	move_pair()
	if here.y<30. or here.length()>39. or road.w.riding() or studied:
		focused=.0
		return
	var v=g.cam.global_position.direction_to(whales[0].global_position)
	var looking=v.dot(-g.cam.global_basis.z)>.939 and here.z>1.9
	focused=clampf(focused+dt*(1. if looking else -1.5),.0,2.)
	if focused<2.:return
	studied=true
	g.points(115)
	g.skill_pts+=1
	g.notice("云鲸母子    /    幼鲸紧跟在尾波里。观测完成，技能点 +1",4.8)
	road.w.alpine.sound("chime",-9.,.74,null)
	g.save()

func on_deck(local):
	return local.y>30. and local.y<36. and Vector2(local.x,local.z).length()<7.2

func use(road):
	if not tower:return false
	var g=road.g
	var p=tower.to_local(g.player.position)
	var up=p.distance_to(FOOT)<2.61
	if not up and not on_deck(p):return false
	g.player.position=tower.to_global(DECK if up else FOOT)
	g.player.velocity=Vector3.ZERO
	g.rise=.0
	g.yaw=tower.global_rotation.y+PI if up else tower.global_rotation.y+PI*.68
	g.pitch=.194 if up else -.056
	g.update_cam()
	if up:
		phase=-.236
		move_pair()
		g.notice("云鲸灯塔    /    面朝外海，注视成年云鲸两秒",3.2)
	else:g.notice("回到塔下")
	g.sound("metal",-14.,.68)
	return true

func hint(road):
	if not tower:return ""
	var here=tower.to_local(road.g.player.position)
	if on_deck(here):
		return "观测已记录    ·    E 下塔" if studied else "观测 %d%%    ·    E 下塔"%roundi(focused*50.)
	var d=here.distance_to(FOOT)
	if d<2.61:return "E    登上观鲸台"
	if d<31.:return "外梯    %d m"%ceili(d)
	return ""
