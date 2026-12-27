extends RefCounted
# A bench-relative camera. Only the camera is moved. Leaving the action
# restores its parent-local transform, even after a map change or a cancel.
const RIG=preload("res://assets/craft29/gloves.res")
const PLAN=preload("res://scripts/craft29_contacts.gd")
const G=PLAN.Grip
var pair=[]
var limbs=[]
var mount
var layer=ShaderMaterial.new()
var w
var g
var site={}
var method=0
var saved=Transform3D.IDENTITY
var source=Transform3D.IDENTITY
var saved_fov=69.
var elapsed=0.
var blend=0.
var wobble=0.
var load_shift=0.
var last_misses=0
var settle=0.
var sight=.0
var finish_pending=false
var closing=false
var depart=.0
var from_eye=Transform3D.IDENTITY
var from_lens=61.
var from_player=Vector3.ZERO
var from_yaw=.0
var from_pitch=.0
var last_damp=-1.
var last_frost=-1.

func _init(world):
	w=world
	g=w.g
	mount=Node3D.new()
	mount.name="CraftSleeves"
	mount.visible=false
	w.root.add_child(mount)
	var fabric=StandardMaterial3D.new()
	fabric.albedo_texture=preload("res://assets/models/soldier_tac_11.png")
	fabric.normal_enabled=true
	fabric.normal_texture=preload("res://assets/models/soldier_tac_13.png")
	fabric.normal_scale=.8579
	fabric.roughness_texture=preload("res://assets/models/soldier_tac_12.png")
	fabric.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	fabric.ao_enabled=true
	fabric.ao_texture=fabric.roughness_texture
	fabric.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	fabric.metallic=.42
	fabric.metallic_texture=fabric.roughness_texture
	fabric.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
	fabric.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	layer.shader=preload("res://scripts/craft29_wear.gdshader")
	layer.set_shader_parameter("suit",fabric.albedo_texture)
	layer.set_shader_parameter("thread_map",preload("res://assets/north/weathered_brown_planks_Rough.jpg"))
	for tag in ["right","left"]:
		var hand=surface(tag+"_hand",fabric)
		var arm=surface(tag+"_arm",fabric)
		var sleeve=surface(tag+"_sleeve",layer)
		var upper=surface(tag+"_upper",layer)
		var cuff=surface(tag+"_cuff",layer)
		hand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		limbs.append({"hand":hand,"arm":arm,"sleeve":sleeve,"upper":upper,"cuff":cuff})

func surface(key,fabric):
	var n=MeshInstance3D.new()
	n.mesh=RIG.get_meta(key)
	n.name=key
	n.material_override=fabric
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin=.14
	mount.add_child(n)
	return n

func active():
	return not site.is_empty()

func begin(s,task):
	restore()
	site=s
	pair=PLAN.plan(s.id)
	sight=clampf((pair[0].anchor.y-.094)*.976,.0,.212) if pair else .0
	if s.id==12:sight=.231
	mount.transform=s.frame
	mount.visible=false
	method=task
	saved=g.cam.transform
	source=g.cam.global_transform
	saved_fov=g.cam.fov
	elapsed=0.
	blend=0.
	wobble=0.
	settle=0.
	last_misses=0
	load_shift=0.
	pose()

func step(dt,job):
	if not active():return
	elapsed+=dt
	if closing:
		if interrupted(job):
			restore()
			return
		depart+=dt
		if depart>=.338:
			restore()
			return
		if "arms" in g:g.arms.visible=false
	blend=smoothstep(.0,.346,elapsed)
	if job.misses>last_misses:wobble=.18
	wobble=maxf(.0,wobble-dt)
	last_misses=job.misses
	load_shift=move_toward(load_shift,job.meter if method==3 else 0.,dt*3.6)
	settle=move_toward(settle,site.props.get("burst",.0),dt*17.)
	pose()
	if pair.size()!=2 or not site.props.has("tool"):return
	mount.visible=elapsed>.117 and depart<.264
	if mount.visible:
		if "hour" in w:layer.set_shader_parameter("hour",w.hour)
		if "weather" in w and w.weather:
			var damp=w.weather.wet
			var frost=w.weather.level*w.weather.frost
			if absf(damp-last_damp)>.007 or absf(frost-last_frost)>.007:
				last_damp=damp
				last_frost=frost
				layer.set_shader_parameter("precipitation",Vector2(damp,frost))
				var fabric=limbs[0].hand.material_override
				fabric.albedo_color=Color.WHITE.lerp(Color(.842,.871,.885,1.),damp)
				fabric.roughness=1.-.354*damp
		for j in 2:reach(limbs[j],pair[j],job)

func reach(limb,guide,job):
	var side=guide.side
	var s=site.props
	var to_surface=s.bed.position
	var target=to_surface+guide.anchor
	if guide.moving:
		target=s.tool.transform*(target-s.origin)
	var finish=smoothstep(.117,.462 if side==1 else .397,elapsed)
	var touch=smoothstep(.271,.464,elapsed)
	if closing:
		finish*=1.-smoothstep(.017,.299,depart)
		touch*=1.-smoothstep(.032,.209,depart)
	var bob=sin(elapsed*3.71+side*.42)
	var impulse=clampf(job.hand/.115,.0,1.)
	var choice=.0
	if method==4 and side==1 and guide.kind==G.PINCH:
		choice=(-1. if job.selection==0 else 1.)*.011
		target.z+=choice*(1.-impulse)
		target.y+=.011*(1.-impulse)
	if method==2:
		target.y+=.011*(.5-.5*cos(s.step*TAU*3.))
	var pull=(1.-finish)
	target+=Vector3(side*.108*pull,.092*sin(finish*PI)+.006*wobble,.46*pull)
	var yaw=clampf(guide.yaw+(.123-side*guide.anchor.x)*.815,.036,1.239)
	if guide.kind==G.BRACE:target.y=maxf(target.y,to_surface.y+.009)
	var pitch=guide.pitch+pull*.16+impulse*.044+.016*bob+.021*settle
	var roll=guide.roll+pull*.122+.041*bob-.029*settle
	var forward=Vector3(-side*sin(yaw)*cos(pitch),-sin(pitch),-cos(yaw)*cos(pitch))
	var angle=Basis.looking_at(forward,Vector3.UP)*Basis(Vector3.BACK,-side*roll)
	var wrist=target-angle*guide.tip
	var elbow=elbow_at(wrist,side,bob)
	var backwards=(elbow-wrist).normalized()
	var flex=backwards.angle_to(angle.z)
	if flex>.726:
		var adjusted=angle.z.slerp(backwards,(flex-.726)/flex).normalized()
		angle=Basis(Quaternion(angle.z,adjusted))*angle
		wrist=target-angle*guide.tip
	wrist.y=maxf(wrist.y,to_surface.y+.079)
	var palm=limb.hand
	for j in 4:palm.set_blend_shape_value(j,touch if j==guide.pose else .0)
	palm.transform=Transform3D(angle,wrist)
	arm_pose(limb,angle,wrist,side,bob)

# Solve a fixed-length forearm toward a relaxed, outward elbow. It is the
# shoulder that follows a reach across the bench. The jacket's weave and
# the original glove texture never stretch along the length of an arm.
func elbow_at(wrist,side,bob):
	var shoulder=Vector3(side*(.234+.009*bob),1.247+.017*load_shift,1.126)
	var delta=shoulder-wrist
	var axis=delta.normalized()
	var d=clampf(delta.length(),.277,.558)
	var upper=.327
	var forearm=.257
	var along=(d*d+forearm*forearm-upper*upper)/(2.*d)
	var bend=sqrt(maxf(.0,forearm*forearm-along*along))
	var pole=Vector3(side*.819,-.627,.218)
	var away=pole.slide(axis).normalized()
	return wrist+axis*along+away*bend

func arm_pose(limb,angle,wrist,side,bob):
	var elbow=elbow_at(wrist,side,bob)
	var up=Vector3.UP.lerp(angle.y,.43).normalized()
	var cuff_axis=Basis.looking_at(wrist-elbow,up)
	limb.arm.transform=Transform3D(cuff_axis,wrist)
	limb.sleeve.transform=limb.arm.transform
	limb.cuff.transform=Transform3D(angle.slerp(cuff_axis,.659),wrist)
	var coat=Vector3(side*.243,1.188,maxf(1.169,elbow.z+.184))
	limb.upper.transform=Transform3D(Basis.looking_at(elbow-coat,up),elbow)

func pose():
	if not active():return
	if closing:
		var amount=smoothstep(.023,.338,depart)
		g.cam.transform=from_eye.interpolate_with(saved,amount)
		g.cam.fov=lerpf(from_lens,saved_fov,amount)
		return
	var breath=sin(elapsed*2.134)
	var eye=Vector3(.013+load_shift*.017,1.516+.0041*breath+.008*settle,1.018-.015*load_shift)
	var aim=Vector3(.0,.833+sight+.003*breath-.008*settle,.552+.012*wobble*sin(elapsed*47.))
	var destination=site.frame*Transform3D(Basis.looking_at(aim-eye,Vector3.UP),eye)
	g.cam.global_transform=source.interpolate_with(destination,blend)
	g.cam.fov=lerpf(saved_fov,61.,blend)

# Only a successful craft gets a release animation. The first release
# consumes this flag. Any later release, travel, damage or input immediately
# gives the standard controller its local camera transform back.
func finish():
	if active() and not closing:finish_pending=true

func interrupted(job):
	if "active" in job and job.active!=site.id:return true
	if "busy" in job and job.busy:return true
	if "player" in g and g.player.global_position.distance_to(from_player)>.084:return true
	if "yaw" in g and (absf(angle_difference(g.yaw,from_yaw))>.017 or absf(g.pitch-from_pitch)>.017):return true
	if "hurt" in g and (g.hurt>.36 or g.ads or g.shot_time>0. or g.page!=""):return true
	if "enabled" in w and (not w.enabled or w.riding() or w.in_battle() or w.binoculars or w.photo.active or w.wayhouse.previewing):return true
	return false

func stop():
	if finish_pending and active() and not closing:
		finish_pending=false
		closing=true
		depart=.0
		from_eye=g.cam.transform
		from_lens=g.cam.fov
		if "player" in g:from_player=g.player.global_position
		if "yaw" in g:
			from_yaw=g.yaw
			from_pitch=g.pitch
		return
	restore()

func restore():
	finish_pending=false
	closing=false
	depart=.0
	if not active():return
	site={}
	pair=[]
	if is_instance_valid(mount):mount.visible=false
	if is_instance_valid(g.cam):
		g.cam.transform=saved
		g.cam.fov=saved_fov
