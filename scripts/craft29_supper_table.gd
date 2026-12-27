extends RefCounted
# A small, transient, private viewport. It can be opened beside a wall or
# campfire without moving the player's eye, exposing the room behind it or
# leaving a second 3D view running in the background after the menu closes.
const Hands=preload("res://scripts/craft29_hands.gd")
const Plan=preload("res://scripts/craft29_contacts.gd")
const Grip=Plan.Grip
const ASSET="res://assets/craft29/dishes.res"
const PLANE=Vector3(.0,.853,.46)
const PREP=["roller","knife","knife","knife","knife","scoop","knife","sticks"]
const HOT=["spatula","ladle","scoop","spatula","sticks","scoop","spatula","spatula"]
const RIGHT={
	"roller":Vector3(.162,.026,.0),
	"knife":Vector3(.0,.071,.191),
	"sticks":Vector3(.0,.143,.156),
	"ladle":Vector3(.0,.188,.209),
	"spatula":Vector3(.0,.17,.209),
	"scoop":Vector3(.0,.119,.164)
}
var target
var root
var shapes
var camera
var material=ShaderMaterial.new()
var fire
var place
var content
var tool
var handrig
var work
var steam=[]
var dt_left=.0
var last=""
var last_stage=-1
var last_dish=-1
var current=""
var eye=.0
var lift=.0
var levels=.0
var deep=false

func _init(s):
	shapes=load(ASSET)
	material.shader=preload("res://scripts/craft29_supper_finish.gdshader")
	material.set_shader_parameter("timber",preload("res://assets/north/weathered_brown_planks_Diffuse.jpg"))
	material.set_shader_parameter("grain",preload("res://assets/north/weathered_brown_planks_Rough.jpg"))
	target=SubViewport.new()
	target.name="SupperTable"
	target.size=Vector2i(704,396)
	target.world_3d=World3D.new()
	target.positional_shadow_atlas_size=512
	target.positional_shadow_atlas_16_bits=true
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	target.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	target.gui_disable_input=true
	s.w.root.add_child(target)
	root=Node3D.new()
	target.add_child(root)
	camera=Camera3D.new()
	camera.near=.023
	camera.far=6.
	camera.current=true
	root.add_child(camera)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("2d2721")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d5e2ee")
	env.ambient_light_energy=.76
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	camera.environment=env
	var key=SpotLight3D.new()
	key.spot_range=3.23
	key.spot_angle=51.
	key.light_color=Color("ffe5c1")
	key.light_energy=5.42
	key.shadow_enabled=true
	key.shadow_bias=.024
	key.shadow_normal_bias=.46
	root.add_child(key)
	key.position=PLANE+Vector3(-.663,1.141,.173)
	key.look_at(PLANE)
	var rim=OmniLight3D.new()
	rim.position=PLANE+Vector3(.699,.447,-.481)
	rim.omni_range=1.64
	rim.light_energy=.781
	rim.light_color=Color("ffcb91")
	root.add_child(rim)
	var base=piece("kitchen")
	fire=piece("hob")
	place=piece("plate")
	content=piece("meal_0")
	tool=piece("knife")
	var veil=ShaderMaterial.new()
	veil.shader=preload("res://scripts/craft29_vapour.gdshader")
	var plane=QuadMesh.new()
	plane.size=Vector2.ONE
	plane.center_offset=Vector3.UP*.5
	plane.material=veil
	for i in 2:
		var plume=MeshInstance3D.new()
		plume.mesh=plane
		plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.scale=Vector3(.237,.241,.238)
		root.add_child(plume)
		plume.set_instance_shader_parameter("offset",float(i)*4.382)
		steam.append(plume)
	handrig=Hands.new({"root":root,"g":{"cam":camera}})
	handrig.layer.set_shader_parameter("hour",s.w.hour)
	work={"bed":base,"tool":tool,"origin":PLANE,"step":.0}
	handrig.site={"props":work}
	handrig.method=0
	step(s,.0)

func piece(key):
	var obj=MeshInstance3D.new()
	obj.mesh=shapes.get_meta(key)
	obj.material_override=material
	obj.position=PLANE
	obj.extra_cull_margin=.131
	root.add_child(obj)
	return obj

func texture():
	return target.get_texture()

func stop():
	if not is_instance_valid(target):return
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	handrig.stop()
	target.queue_free()

func arrange(s):
	var index=s.selected
	last_stage=s.stage
	last_dish=index
	var prepping=s.stage==s.PREP
	var cooking=s.stage in [s.HEAT,s.FINISH]
	var working=prepping or cooking
	deep=index in [1,4,5]
	fire.visible=cooking
	tool.visible=working
	handrig.mount.visible=working
	var support="cup" if index==5 else ("bowl" if deep else "plate")
	var plinth={"cup":.152,"bowl":.077,"plate":.024}
	var id=support
	lift=.006
	levels=plinth[support]+lift
	var size=1.
	if cooking:
		id="pot" if deep else "wok"
		lift=.118
		levels=lift+(.114 if deep else .016)
		size=.531 if index==5 else 1.
	elif prepping:
		id="board"
		levels=.059
	place.mesh=shapes.get_meta(id)
	place.position=PLANE+Vector3.UP*lift
	place.scale=Vector3(size,1.,size)
	content.mesh=shapes.get_meta(("raw_" if prepping else "meal_")+str(index))
	content.position=PLANE+Vector3.UP*levels
	content.rotation=Vector3.ZERO
	content.scale=Vector3.ONE
	if working:
		current=PREP[index] if prepping else HOT[index]
		tool.mesh=shapes.get_meta(current)
		var r=Grip.HANDLE if current=="knife" else Grip.POWER
		if current=="sticks" or current=="scoop":r=Grip.PINCH
		var left=Vector3(-.255,.061,.041)
		var l=Grip.BRACE
		if current=="roller":
			left=Vector3(-.162,.026,.0)
			l=Grip.POWER
		elif cooking:
			left=Vector3(-.30*size,lift+(.123 if deep else .071),.0)
			l=Grip.POWER
		handrig.pair=[Plan.hand(1,r,RIGHT[current],true),Plan.hand(-1,l,left,current=="roller")]

func step(s,dt):
	dt_left-=dt
	if last_stage==s.stage and last_dish==s.selected and dt_left>0.:return
	if last_stage!=s.stage or last_dish!=s.selected:arrange(s)
	var moving=tool.visible
	dt_left=1./(36. if moving else 17.)
	var elapsed=s.elapsed
	var view=.117 if fire.visible else (.067 if deep else .008)
	eye=lerpf(eye,view,clampf(dt*8.+.2,.0,1.))
	var slide=.049*sin(.383*elapsed)
	camera.position=PLANE+Vector3(slide,.637+eye,.462)
	camera.fov=47. if moving else 42.
	camera.look_at(PLANE+Vector3(.0,.043+eye,.018))
	material.set_shader_parameter("flame",s.light)
	var heat=.389+.611*clampf(s.phase/s.recipe().heat,.0,1.) if s.stage==s.HEAT else 1.
	content.set_instance_shader_parameter("browning",heat)
	if moving:
		if fire.visible:_cook(s)
		else:_prep(s)
		handrig.elapsed=.65+s.elapsed
		var job={"hand":minf(.115,s.pulse),"selection":0}
		for j in 2:handrig.reach(handrig.limbs[j],handrig.pair[j],job)
	elif s.stage==s.PLATED:
		var t=smoothstep(.0,.331,s.phase)
		content.position.y=PLANE.y+levels+.041*(1.-t)
	for j in 2:
		var plume=steam[j]
		plume.visible=s.stage!=s.PREP and (j==0 or deep) and (deep or s.stage!=s.LIST)
		if plume.visible:
			plume.position=PLANE+Vector3(-.049+.101*j,levels+.008,-.006)
			plume.set_instance_shader_parameter("warmth",s.light)
	target.render_target_update_mode=SubViewport.UPDATE_ONCE

func _prep(s):
	var phase=1.-s.pulse/.282
	var pulse=sin(PI*phase)
	var progress=clampf((s.strikes-1.+smoothstep(.5,.996,phase))/maxf(1.,s.recipe().cuts-1.),.0,1.)
	var offset=Vector3(.136-.216*progress,.141-.082*pulse,.0)
	var euler=Vector3(.067*(1.-pulse),.137,.0)
	if current=="roller":
		offset=Vector3(.0,.085,.117*cos(PI*(s.strikes-1.+phase)))
		euler=Vector3(offset.z/.026,.0,.0)
		offset.y+=.026*(1.-cos(euler.x))
		offset.z-=.026*sin(euler.x)
	elif current in ["scoop","sticks"]:
		var turn=TAU*(s.strikes-1.+phase)
		offset=Vector3(.073*cos(turn),.103+.009*sin(turn),.061*sin(turn))
		euler=Vector3(-.126,.41,.0)
	tool.position=PLANE+offset
	tool.rotation=euler

func _cook(s):
	var t=s.elapsed
	var finish=s.stage==s.FINISH
	var toss=sin(PI*clampf(s.phase/.406,.0,1.)) if finish else .0
	var serve=sin(PI*clampf(s.pulse/.378,.0,1.)) if finish and s.strikes==1 else .0
	var angle=t*1.831
	var orbit=.029 if s.selected==5 else .061
	var y=levels+.034+.016*sin(angle*2.2)+.106*toss+.09*serve
	tool.position=PLANE+Vector3(.019+orbit*cos(angle),y,-.031+orbit*sin(angle))
	tool.rotation=Vector3(-.216-.471*toss,.587+.236*cos(angle),-.219*sin(t*1.42))
	content.position.y=PLANE.y+levels+toss*(.008 if deep else .068)
	content.rotation.z=toss*(.039 if deep else .164)
	if not deep:content.rotation.y=.026*sin(t*1.924)+.29*smoothstep(.0,.411,s.phase)*float(finish)
