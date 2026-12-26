extends RefCounted
const Bounds=preload("res://scripts/range_limits.gd")
# Riding controller shares the player's actual collision body with the on-foot controller.
const STABLE=[Vector3(372,0,85),Vector3(375,0,88)]
const SPRINT=20.5
const CRUISE=10.5
const MOUNT_RANGE=3.37
const CARE_LENGTH=2.4
const CALM_TIME=32.
const CARE_REST=48.
var care_left=0.
var calm_left=0.
var care_wait=0.
var pat=0.
var arm_home=[]
var arm_forward=[]
var arm_down=[]
var provider
var wild:
	get:return provider.get_ref()
var g
var w
var coat=1
var retained_size=1.
var bonded=false
var riding=false
var pov=false
var mount=null
var tethered=[]
var stallion=null
var rider=null
var seat=null
var follow_time=0.
var idle_clock=0.
var energy=100.
var winded=false
var hint_cd=0.
var speed=0.
var step_cycle=0.
var target=null
var steer=0.
var look=0.
var pitch=-.19
var orbit_reset=0.
var last_place=STABLE[0]
var last_facing=-1.3
var rear_view=0.
var reins=[]
var face
var hands=[]
var capsule
var default_body
var default_pos
var whistle

func _init(animals):
	provider=weakref(animals)
	g=animals.g
	w=animals.world

func save_state():
	return {"bonded":bonded,"at":mount.pos if mount else last_place,"yaw":mount.yaw if mount else last_facing,"energy":energy,"pov":pov,"coat":coat,"size":retained_size,"calm":calm_left,"care_wait":care_wait}

func load_state(data):
	reset()
	bonded=data.get("bonded",false)
	coat=data.get("coat",1)
	retained_size=data.get("size",1.)
	last_place=data.get("at",STABLE[0])
	last_facing=data.get("yaw",-1.3)
	energy=clampf(data.get("energy",100.),0.,100.)
	pov=data.get("pov",false)
	winded=energy<2.
	calm_left=clampf(data.get("calm",0.),0.,CALM_TIME) if bonded else 0.
	care_wait=clampf(data.get("care_wait",0.),calm_left,CARE_REST) if bonded else 0.

func reset():
	if riding:_dismount(false)
	care_left=0.
	pat=0.
	for z in tethered:
		if is_instance_valid(z.node):z.node.queue_free()
	tethered.clear()
	if mount!=null:
		last_place=mount.pos
		last_facing=mount.yaw
		if is_instance_valid(mount.node):mount.node.queue_free()
	mount=null
	target=null
	follow_time=0.
	seat=null
	face=null
	hands.clear()
	reins.clear()
	rider=null

func _spawn(pos,angle,own=false):
	pos.y=w.height(pos.x,pos.z)
	var z=wild._new(wild.HORSE,pos,angle,-1,0,false,coat if own else -1,retained_size if own else 0.)
	wild.targets.erase(z)
	if own:
		mount=z
		_equip(z)
	else:tethered.append(z)
	return z

func _park(z,dt):
	z.time-=dt
	if z.time<=0.:
		z.time=wild.rng.randf_range(1.,4.)
		z.facing=wild.rng.randf_range(-.28,.28)
	var aim=z.yaw
	if z!=mount:aim=-1.36+z.facing
	z.yaw=lerp_angle(z.yaw,aim,minf(1.,dt*.55))
	wild._anim(z,"idle",z.cadence)
	wild._pose(z,dt)
	if z==mount:_tension()

func _parked(dt):
	var p=g.player.position
	var near_stable=p.distance_squared_to(STABLE[0])<153.*153.
	if near_stable and tethered.is_empty():
		if not bonded:_spawn(STABLE[0],-1.22)
		_spawn(STABLE[1],-1.48)
	elif not near_stable and not tethered.is_empty():
		for z in tethered:z.node.queue_free()
		tethered.clear()
	for z in tethered:_park(z,dt)
	if not bonded:return
	if mount==null and p.distance_squared_to(last_place)<151.*151.:_spawn(last_place,last_facing,true)
	if mount==null:return
	var dist=mount.pos.distance_to(p)
	if dist>177.:
		last_place=mount.pos
		last_facing=mount.yaw
		mount.node.queue_free()
		mount=null
		return
	if follow_time>0.:
		follow_time=maxf(0.,follow_time-dt)
		if dist>2.54:
			mount.foot_cd-=dt
			wild._move(mount,p-mount.pos,minf(11.,dist*1.6),dt)
			wild._locomotion(mount,mount.speed>3.)
			wild._pose(mount,dt)
			_tension()
			if mount.stuck>.41:follow_time=0.
			return
		follow_time=0.
		mount.speed=0.
	_park(mount,dt)

func _nearby():
	if w.flight.active or w.binoculars:return null
	var p=g.player.position
	var choice=null
	var best=MOUNT_RANGE
	if bonded:
		if mount!=null and mount.pos.distance_to(p)<best and wild._can_reach(p+Vector3.UP*1.55,mount.body_pos):return mount
		return null
	for collection in [tethered,wild.targets]:
		for z in collection:
			if z.kind!=wild.HORSE or z.state=="flee" or z.dead:continue
			var d=p.distance_to(z.pos)
			if d<best and wild._can_reach(p+Vector3.UP*1.55,z.body_pos):
				choice=z
				best=d
	return choice

func step(dt):
	hint_cd-=dt
	calm_left=maxf(0.,calm_left-dt)
	care_wait=maxf(0.,care_wait-dt)
	if riding:return
	energy=minf(100.,energy+dt*8.)
	_parked(dt)
	target=_nearby()

func interact():
	if riding:
		dismount()
		return true
	var z=_nearby()
	if not z:return false
	if g.camp.packs.timer>0.:
		g.notice("处理完手上的物品再上马")
		return true
	if not bonded and g.camp.enabled and not g.cheats[2] and g.camp.d.food<1:
		g.notice("先给马喂一份口粮")
		return true
	if not _room(z.pos):
		g.notice("附近太窄，请在开阔处上马")
		return true
	if not bonded:
		if g.camp.enabled and not g.cheats[2]:g.camp.d.food-=1
		tethered.erase(z)
		wild.targets.erase(z)
		if wild.track==z:wild.track=null
		mount=z
		mount.group=-1
		coat=z.mesh.get_meta("coat_index",1)
		retained_size=z.scale
		bonded=true
		w.journal_animal("野马",false,false)
		_equip(z)
		g.notice("白栎已跟随你    ·    下马后按 P 吹哨召回",3.6)
	_mount()
	return true

func _room(p):
	if maxf(absf(p.x),absf(p.z))<94. or p.y< -7.7:return false
	if g.ray(p+Vector3.UP*.36,Vector3.UP,2.42):return false
	for a in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		if g.ray(p+Vector3.UP*1.27,a,.72):return false
	return true

func _summon():
	if not bonded:
		g.notice("靠近机场东侧马匹按 E 喂食后，即可吹哨召回")
		return
	if w.flight.active:return
	var p=g.player.position
	if maxf(absf(p.x),absf(p.z))<94. or p.y< -7.6 or absf(w.height(p.x,p.z)-p.y)>1.2:
		g.notice("到野外陆地上再吹哨")
		return
	if mount!=null and mount.pos.distance_to(p)<2.7:
		g.notice("白栎就在附近    ·    E 骑乘")
		return
	if mount and mount.pos.distance_to(p)<34. and wild._can_reach(p+Vector3.UP*1.26,mount.body_pos) and mount.stuck<.3:
		follow_time=7.
	else:
		var ahead=wild._flat(-g.cam.global_basis.z).normalized()
		var found=null
		for distance in [12.,7.,3.]:
			for angle in [.69,-.69,1.36,-1.36,2.35,-2.35,0.]:
				var q=p+ahead.rotated(Vector3.UP,angle)*distance
				q.y=w.height(q.x,q.z)
				if not Bounds.contains(q,7.) or absf(q.y-p.y)>.47*distance:continue
				if not _room(q):continue
				if not wild._can_reach(p+Vector3.UP,q+Vector3.UP*1.25):continue
				found=q
				break
			if found!=null:break
		if found==null:
			g.notice("马无法到达这里，请下到开阔的地面")
			return
		if mount:mount.node.queue_free()
		_spawn(found,atan2(p.x-found.x,p.z-found.z),true)
		follow_time=6.
	wild._sound("whistle",p,-6.,1.)
	g.notice("口哨声传出，白栎正在靠近")
	wild.noise(p)

func _care():
	if care_left>0.:return
	if care_wait>0.:
		g.notice("白栎还在休息    ·    %d 秒后可再次安抚"%ceili(care_wait))
		return
	if absf(speed)>.32 or not g.player.is_on_floor() or g.down(KEY_W) or g.down(KEY_S):
		g.notice("松开方向键，等白栎停稳后再按 H")
		return
	care_left=CARE_LENGTH

func _care_step(dt,moving):
	if care_left<=0.:return
	if moving or absf(speed)>.32 or not g.player.is_on_floor():
		care_left=0.
		return
	care_left=maxf(0.,care_left-dt)
	if care_left<=0.:
		energy=minf(100.,energy+25.)
		winded=false
		calm_left=CALM_TIME
		care_wait=CARE_REST
		g.notice("白栎放松下来    ·    马力恢复，疾驰消耗降低 25%",3.1)

func key(code):
	if riding:
		if code==KEY_H:
			_care()
			return true
		if code in [KEY_SPACE,KEY_E]:
			dismount()
			return true
		if code==KEY_V:
			pov=not pov
			look=0.
			pitch=-.083 if pov else -.19
			_camera(.2)
			return true
	elif code==KEY_P:
		if w.binoculars:g.arms.visible=true
		_summon()
		return true
	return false

func _mount():
	if riding or not mount:return
	target=null
	# Enlarging the player collider makes overhangs and narrow gates stop the mount.
	capsule=g.player.find_children("*","CollisionShape3D",true,false)[0]
	default_body=capsule.shape
	default_pos=capsule.position
	var body=CapsuleShape3D.new()
	body.height=2.5
	body.radius=.56
	capsule.shape=body
	capsule.position=Vector3.UP*1.25
	g.player.position=mount.pos+Vector3.UP*.083
	g.player.velocity=Vector3.ZERO
	g.rise=0.
	g.ads=false
	g.reload_time=0.
	g.arms.visible=false
	g.torch.visible=false
	w.binoculars=false
	mount.impact=0.
	mount.lift=0.
	mount.speed=0.
	mount.stuck=0.
	mount.state="ride"
	g.yaw=wrapf(mount.yaw+PI,-PI,PI)
	g.pitch=-.09
	pitch=-.083 if pov else -.19
	look=0.
	speed=0.
	steer=0.
	orbit_reset=0.
	riding=true
	follow_time=0.
	for item in reins:item.visible=true
	_seated(.016)
	_camera(.2)
	wild._sound("hoof",mount.pos,-6.,.86)

func _exit_point():
	var h=mount.node.global_basis
	var p=mount.pos
	for d in [h.x,-h.x,-h.z,h.z]:
		var q=p+wild._flat(d).normalized()*1.69
		q.y=w.height(q.x,q.z)
		if absf(q.y-p.y)>.86 or q.y< -7.55:continue
		if g.ray(p+Vector3.UP*1.18,d,2.11):continue
		if g.ray(q+Vector3.UP*.16,Vector3.UP,1.68):continue
		return q+Vector3.UP*.1
	return null

func _dismount(manual):
	if not riding:return
	var dest=_exit_point() if manual else null
	if manual and dest==null:
		g.notice("这里无法安全下马，请再往前走几步")
		return
	riding=false
	care_left=0.
	pat=0.
	g.player.velocity=Vector3.ZERO
	capsule.shape=default_body
	capsule.position=default_pos
	if dest!=null:g.player.position=dest
	g.arms.visible=true
	g.pitch=-.08
	g.rise=0.
	g.cam.fov=69.
	g.update_cam()
	speed=0.
	_tension()
	if rider:rider.visible=false
	wild._anim(mount,"idle")
	if manual:g.notice("白栎留在原地    ·    P 吹哨召回")

func dismount():
	_dismount(true)

func mouse(delta):
	if not riding:return
	var factor=.00205*g.sens
	look=wrapf(look-delta.x*factor,-PI,PI)
	if pov:look=clampf(look,-1.28,1.28)
	pitch=clampf(pitch-delta.y*factor,-.83,.32)
	orbit_reset=1.28

func _camera(dt):
	if not mount:return
	orbit_reset-=dt
	if orbit_reset<=0. and absf(speed)>1.6:look=lerp_angle(look,0.,minf(1.,dt*2.37))
	var ped=g.player.position
	var aim=Quaternion.from_euler(Vector3(pitch-(.21*pat if pov else 0.),g.yaw+look,0.))*Vector3.FORWARD
	var bob=sin(step_cycle)*.047*clampf(absf(speed)/12.,0.,1.)
	if pov:
		g.cam.global_position=ped+Vector3.UP*(2.29+bob)+mount.node.basis.z*.14
		g.cam.look_at(g.cam.global_position+aim)
		rider.visible=false
	else:
		var anchor=ped+Vector3.UP*1.56
		var span=5.32+absf(speed)*.06
		var hit=g.ray(anchor,-aim,span+.22)
		if hit:span=maxf(.29,anchor.distance_to(hit.position)-.26)
		g.cam.global_position=anchor-aim*span
		g.cam.look_at(anchor)
		rider.visible=span>1.04
	g.cam.fov=lerpf(g.cam.fov,63.+9.*absf(speed)/SPRINT,minf(1.,dt*4.42))

func ride_step(dt):
	if not riding:return
	var driver=g.player
	var input=float(g.down(KEY_W))-float(g.down(KEY_S))
	var steer_in=float(g.down(KEY_A))-float(g.down(KEY_D))
	_care_step(dt,input!=0. or steer_in!=0.)
	if energy<1.5:winded=true
	if winded and energy>26.:winded=false
	var sprint=input>0. and g.down(KEY_SHIFT) and not winded
	var pace=SPRINT if sprint else CRUISE
	if input<0.:pace=3.1
	steer=move_toward(steer,steer_in,dt*5.)
	g.yaw=wrapf(g.yaw+dt*steer*lerpf(2.48,.98,absf(speed)/SPRINT),-PI,PI)
	speed=move_toward(speed,input*pace,dt*(12. if input*speed>=0. and input!=0. else 23.))
	var f=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var d=f*signf(speed)
	var p=driver.position
	var test=p+d*maxf(absf(speed)*dt,1.15)
	var h=w.height(test.x,test.z)
	var blocked=""
	if not Bounds.contains(test,8.):blocked="山路尽头    ·    请掉头"
	elif maxf(absf(test.x),absf(test.z))<93.:blocked="城门前按空格下马"
	elif h< -7.36:blocked="水太深    ·    沿岸绕行"
	elif absf(h-w.height(p.x,p.z))>.92:blocked="坡面太陡    ·    请绕行"
	elif absf(speed)>.02 and g.ray(p+Vector3.UP*1.27,d,1.17):blocked="前方有障碍"
	if blocked!="" and absf(speed)>.01:
		speed=0.
		if hint_cd<=0.:
			g.notice(blocked,1.4)
			hint_cd=1.8
	driver.velocity.x=f.x*speed
	driver.velocity.z=f.z*speed
	driver.velocity.y=maxf(-32.,driver.velocity.y-dt*25.)
	driver.move_and_slide()
	var loc=driver.position
	var h2=w.height(loc.x,loc.z)
	if loc.y<h2-.17:
		loc.y=h2+.025
		driver.position=loc
	if absf(speed)>1.88 and wild._flat(loc-p).length()<absf(speed)*dt*.06:speed=0.
	var cost=5.7*(.75 if calm_left>0. else 1.)
	energy=clampf(energy+dt*(-cost if sprint and speed>11. else 4.1),0.,100.)
	if g.cheats[0]:energy=100.
	g.stamina=minf(100.,g.stamina+dt*10.)
	g.run=0.
	mount.pos=loc
	mount.speed=absf(speed)
	mount.yaw=wrapf(g.yaw+PI,-PI,PI)
	step_cycle+=dt*(4.+absf(speed)*.5)
	var cadence=clampf(absf(speed)/11.4,.75,1.52)
	if absf(speed)<.24:wild._anim(mount,"idle")
	elif absf(speed)<3.75:wild._anim(mount,"walk",clampf(absf(speed)/2.2,.42,1.48))
	elif absf(speed)<9.1:wild._anim(mount,"canter",clampf(absf(speed)/6.3,.63,1.3))
	else:wild._anim(mount,"run",cadence)
	mount.foot_cd-=dt
	if absf(speed)>1.4 and mount.foot_cd<=0. and driver.is_on_floor():
		wild._sound("hoof",loc,-8. if calm_left>0. and not sprint else -5.,wild.rng.randf_range(.85,1.08))
		mount.foot_cd=clampf(3.6/absf(speed),.21,.56)
	wild._pose(mount,dt)
	_seated(dt)
	_camera(dt)

func draw(ui):
	if riding:
		ui.box(507,548,586,71,ui.BG)
		var status="H  停稳后安抚"
		if calm_left>0.:status="沉着  %d 秒"%ceili(calm_left)
		elif care_wait>0.:status="休息中  %d 秒"%ceili(care_wait)
		ui.txt("白栎    %02d km/h"%roundi(absf(speed)*3.6),526,576,18,ui.WHITE)
		if care_left>0.:
			ui.txt("轻拍马颈",712,576,17,ui.GREEN)
			ui.bar(807,565,262,6,1.-care_left/CARE_LENGTH,ui.GREEN)
			ui.txt("保持静止，轻拍后恢复马力    /    移动可中断",800,606,16,ui.ASH,ui.cn,1)
		else:
			ui.txt(status,686,576,17,ui.GREEN if calm_left>0. else ui.ASH)
			ui.txt("马力",848,576,17,ui.ASH)
			ui.bar(896,565,173,6,energy*.01,ui.GREEN if energy>20. else ui.AMBER)
			ui.txt("W / S   控速     A / D   转向     Shift   疾驰     V   视角     空格   下马",800,606,16,ui.ASH,ui.cn,1)
		return true
	if target and not w.flight.active and not w.binoculars:
		var txt="E    骑上白栎" if bonded else ("E    喂食并骑乘    /    口粮 ×1" if g.camp.enabled and not g.cheats[2] else "E    驯服野马并骑乘")
		ui.box(616,552,368,43,ui.BG)
		ui.txt(txt,800,581,18,ui.GREEN,ui.cn,1)
		return true
	return false



const TACK_SHADER="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 seat_point;
void vertex() {seat_point=VERTEX;}
float grain(vec3 x){
	vec3 a=fract(x*vec3(.1131,.1077,.1213));
	a+=dot(a,a.zxy+33.87);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	float pores=grain(floor(seat_point*915.));
	float mottling=grain(floor(seat_point*240.));
	float wear=pores*.12+.11*mottling+.08*sin(188.*seat_point.z+seat_point.x*16.2);
	float textile=step(.25,UV.y)*(1.-step(.75,UV.y));
	float thread=sin(1321.*(seat_point.x+seat_point.y))*sin(1193.*seat_point.z);
	ALBEDO=COLOR.rgb*(.86+wear+textile*thread*.1);
	ROUGHNESS=.54+textile*.33+.12*wear;
	METALLIC=step(.75,UV.y)*.73;
	SPECULAR=.24+.43*METALLIC;
}
"""
const LEATHER="3d281d"
const TRIM="644432"
const BRASS="ceab72"
const DARK="31241e"
var tack_shader
var rig
var spine_home
var spine_axis
var bend=0.
var cache={}

func _patch(s,pts,color,kind=0.,outward=null):
	var normal=(pts[3]-pts[0]).cross(pts[1]-pts[0]).normalized()
	if outward!=null and normal.dot(outward)<0:normal=-normal
	if normal.length_squared()<.5:normal=Vector3.UP
	if not cache.has(color):cache[color]=Color(color).srgb_to_linear()
	for k in [0,1,2,0,2,3]:
		s.set_normal(normal)
		s.set_uv(Vector2(0,kind))
		s.set_color(cache[color])
		s.add_vertex(pts[k])

func _cord(s,guide,width,height,color,kind=0.,along=Vector3.BACK,steps=6):
	# Elliptical cross-sections create round piping and flat straps with the same profile.
	var previous=[]
	for i in guide.size():
		var tangent=(guide[min(i+1,guide.size()-1)]-guide[max(i-1,0)]).normalized()
		var axis=tangent.cross(along).normalized()
		if axis.length_squared()<.5:axis=tangent.cross(Vector3.UP).normalized()
		var across=axis.cross(tangent).normalized()
		var section=[]
		for j in steps:
			var phi=j*TAU/steps
			section.append(guide[i]+width*cos(phi)*across+height*sin(phi)*axis)
		if i>0:
			for j in steps:
				var k=(j+1)%steps
				var pts=[previous[j],previous[k],section[k],section[j]]
				_patch(s,pts,color,kind,(section[j]+section[k])*.5-guide[i])
		previous=section

func _ellipse(s,pivot,across,up,wide,deep,color,kind,begin=0.,end=TAU):
	var path=[]
	for i in 29:
		var angle=lerpf(begin,end,i/28.)
		path.append(pivot+across*sin(angle)+up*cos(angle))
	_cord(s,path,wide,deep,color,kind,across.cross(up).normalized())

func _pad(u,v,leather):
	var span=1.-.097*smoothstep(.76,1.,absf(v))
	var angle=u*span*(1.16 if leather else 1.63)
	var front=maxf(v,0.)
	var back=maxf(-v,0.)
	var fold=.004*cos(19.*v)*pow(absf(u),4)
	var rise=(.117*pow(back,4)+.101*pow(front,3)) if leather else (.056*pow(back,3)+.044*pow(front,5))
	var x=sin(angle)*((.323 if leather else .294)+fold)
	var y=1.13+cos(angle)*((.39 if leather else .333)+rise)+.021*pow(u,2.)
	var z=-.122+v*(.26 if leather else .387)*(1.-.146*smoothstep(.78,1.,absf(u)))
	z+=.067*pow(u,2.)
	return Vector3(x,y,z)

func _blanket(s,leather):
	var grid=20
	for j in grid:
		for i in grid:
			var pts=[]
			for corner in [0,1,3,2]:
				pts.append(_pad((i+corner%2)*2./grid-1.,(j+corner/2)*2./grid-1.,leather))
			var hem=mini(mini(i,j),mini(grid-i-1,grid-j-1))
			var col=(DARK if hem==0 else LEATHER) if leather else ["222623","695b42","4e382f","394640"][mini(hem,3)]
			_patch(s,pts,col,0. if leather else .5,Vector3(pts[0].x,pts[0].y-1.13,0))
	for side in [-1.,1.]:
		var edge=[]
		var border=[]
		for i in grid+1:
			edge.append(_pad(side,i*2./grid-1.,leather))
			border.append(_pad(i*2./grid-1.,side,leather))
		_cord(s,edge,.009,.009,TRIM if leather else DARK,0.,Vector3.UP)
		_cord(s,border,.013 if leather else .008,.013 if leather else .008,TRIM if leather else DARK)
		if leather:
			for i in range(2,grid-1):
				var p=_pad(side*.94,i*2./grid-1.,true)+Vector3(.004*side,.004,0)
				_cord(s,[p,p+Vector3.BACK*.012],.00172,.00172,"c69c62",.5,Vector3.UP,4)

func _travel_gear(s):
	_blanket(s,false)
	_blanket(s,true)
	_ellipse(s,Vector3(0,1.143,.001),Vector3(.28,0,0),Vector3(0,.324,0),.045,.008,DARK,.0,1.12,TAU-1.12)
	# Rolled wool sleeping kit behind the cantle, two retaining straps and brass buckles.
	var roll=Vector3(0,1.517,-.482)
	var axis=Vector3.RIGHT
	_cord(s,[roll-axis*.256,roll-axis*.19,roll+axis*.19,roll+axis*.256],.091,.087,"485447",.5,Vector3.BACK,20)
	for side in [-1.,1.]:
		var end=roll+Vector3.RIGHT*.256*side
		for i in 16:
			var u=i*TAU/16.
			var v=(i+1)*TAU/16.
			var l=Vector3(0,sin(u),cos(u))*.09
			var r=Vector3(0,sin(v),cos(v))*.09
			_patch(s,[end,end+l,end+(l+r)*.5,end+r],"465241",.5,Vector3.RIGHT*side)
		_ellipse(s,end,Vector3.UP*.065,Vector3.BACK*.065,.004,.004,"333d34",.5)
		_ellipse(s,end,Vector3.UP*.037,Vector3.BACK*.037,.004,.004,"303c33",.5)
		_ellipse(s,roll+axis*.163*side,Vector3.BACK*.091,Vector3.UP*.089,.019,.006,LEATHER,.0)
		_ellipse(s,roll+Vector3(.163*side,.017,-.094),Vector3.RIGHT*.021,Vector3.UP*.026,.003,.003,BRASS,1.)
		# Stirrup irons and saddle billet.
		var anchor=Vector3(.361*side,.851,.052)
		var hoop=[Vector3(0,.096,0),Vector3(-.046,.071,0),Vector3(-.078,.005,0),Vector3(-.082,-.066,0),Vector3(-.066,-.085,0),Vector3(.068,-.085,0),Vector3(.084,-.065,0),Vector3(.077,.009,0),Vector3(.05,.071,0),Vector3(0,.096,0)]
		for i in hoop.size():hoop[i]+=anchor
		_cord(s,hoop,.009,.007,"b6a385",1.)
		_cord(s,[anchor+Vector3(-.077,-.083,0),anchor+Vector3(.077,-.083,0)],.026,.008,"a29b82",1.)
		_cord(s,[Vector3(.224*side,1.419,-.023),Vector3(.306*side,1.297,-.012),Vector3(.33*side,1.15,.031),anchor+Vector3.UP*.092],.023,.007,LEATHER)
		_ellipse(s,Vector3(.327*side,1.192,.017),Vector3.BACK*.022,Vector3.UP*.027,.005,.005,BRASS,1.)

func _bridle(s):
	var mouth=Vector3(0.,1.653,1.079)
	var poll=Vector3(0.,1.8,.893)
	_ellipse(s,mouth,Vector3.RIGHT*.082,Vector3(0,.117,-.071),.013,.005,DARK,0.)
	_ellipse(s,poll,Vector3.RIGHT*.128,Vector3(0,.155,-.08),.014,.006,LEATHER,0.)
	for side in [-1.,1.]:
		var ring=mouth+Vector3(.087*side,-.017,-.006)
		var cheek=poll+Vector3(.128*side,.013,-.008)
		_cord(s,[ring,Vector3(.123*side,1.739,.978),cheek],.014,.004,LEATHER,0.,Vector3(0,.81,.52))
		_cord(s,[cheek,Vector3(.118*side,1.877,.93),Vector3(.098*side,1.913,.935),Vector3(.083*side,1.946,.897),Vector3(.064*side,1.964,.852)],.018,.005,DARK)
		_ellipse(s,ring,Vector3.BACK*.032,Vector3.UP*.032,.005,.005,BRASS,1.)
		_ellipse(s,cheek,Vector3.BACK*.021,Vector3.UP*.021,.003,.003,BRASS,1.)

func _fit(parent,bridle):
	var key="bridle" if bridle else "saddle"
	if not cache.has(key):
		if tack_shader==null:
			tack_shader=ShaderMaterial.new()
			tack_shader.shader=Shader.new()
			tack_shader.shader.code=TACK_SHADER
		var s=SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		if bridle:_bridle(s)
		else:_travel_gear(s)
		s.set_material(tack_shader)
		s.index()
		cache[key]=s.commit()
	var n=MeshInstance3D.new()
	n.mesh=cache[key]
	n.visibility_range_end=62.
	parent.add_child(n)


func _turn(sk,id,child,direction):
	var start=sk.get_bone_global_pose(id).origin
	var end=sk.get_bone_global_pose(child).origin
	var parent=sk.get_bone_parent(id)
	var basis=sk.global_basis*sk.get_bone_global_pose(parent).basis
	var a=(basis.inverse()*(sk.global_basis*(end-start))).normalized()
	var b=(basis.inverse()*(rider.global_basis*direction)).normalized()
	sk.set_bone_pose_rotation(id,(Quaternion(a,b)*sk.get_bone_pose_rotation(id)).normalized())

func _pose_rider():
	var sk=rider.find_children("*","Skeleton3D",true,false)[0]
	rig=sk
	spine_home=sk.get_bone_pose_rotation(2)
	var base=sk.global_basis*sk.get_bone_global_pose(1).basis
	spine_axis=(base.inverse()*(rider.global_basis*Vector3.RIGHT)).normalized()
	bend=0.
	for side in [-1.,1.]:
		var leg=58 if side<0 else 64
		var arm=9 if side<0 else 34
		_turn(sk,leg,leg+1,Vector3(.247*side,-.235,.22))
		_turn(sk,leg+1,leg+2,Vector3(.009*side,-.42,-.142))
		_turn(sk,leg+2,leg+3,Vector3(.013*side,-.052,.18))
		_turn(sk,arm,arm+1,Vector3(.05*side,-.26,.145))
		_turn(sk,arm+1,arm+2,Vector3(-.106*side,-.089,.256))
		var hand=BoneAttachment3D.new()
		hand.bone_idx=arm+2
		sk.add_child(hand)
		hands.append(hand)
	# Cache two arm poses for a gentle downward stroke along the neck.
	arm_home=[sk.get_bone_pose_rotation(9),sk.get_bone_pose_rotation(10)]
	_turn(sk,9,10,Vector3(-.031,-.13,.245))
	_turn(sk,10,11,Vector3(.116,-.077,.274))
	arm_forward=[sk.get_bone_pose_rotation(9),sk.get_bone_pose_rotation(10)]
	_turn(sk,9,10,Vector3(-.042,-.157,.22))
	_turn(sk,10,11,Vector3(.131,-.126,.253))
	arm_down=[sk.get_bone_pose_rotation(9),sk.get_bone_pose_rotation(10)]
	for i in 2:sk.set_bone_pose_rotation(9+i,arm_home[i])

func _equip(z):
	hands.clear()
	reins.clear()
	seat=wild._attach(z.sk,"spine_03")
	face=wild._attach(z.sk,"head")
	_fit(seat,false)
	_fit(face,true)
	rider=load("res://assets/models/soldier_tac.glb").instantiate()
	seat.add_child(rider)
	for m in rider.find_children("*","MeshInstance3D",true,false):
		for j in m.mesh.get_surface_count():
			var original=m.get_active_material(j)
			if original and original.resource_name in ["HeadphonesT","GreenCap"]:m.visible=false
	rider.position=Vector3(-.176,.56,-.091)
	_pose_rider()
	rider.visible=false
	# A flexible rein follows each hand and the bit. Sag keeps the leather outside the mane.
	var path=SurfaceTool.new()
	path.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		for j in 6:
			for corner in [0,1,3,0,3,2]:
				var t=(i+corner%2)/24.
				var angle=TAU*(j+corner/2)/6.
				path.set_uv(Vector2(t,angle))
				path.add_vertex(Vector3(sin(angle)*.01,cos(angle)*.01,t))
	var mesh=path.commit()
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 start;
uniform vec3 bit_position;
uniform float side;
uniform float slack;
void vertex(){
	float t=UV.x;
	vec3 line=bit_position-start;
	vec3 offset=vec3(side*.096,-slack,0.);
	vec3 tangent=normalize(line+4.*(1.-2.*t)*offset);
	vec3 normal=normalize(cross(tangent,vec3(0.,1.,0.)));
	vec3 up=cross(normal,tangent);
	NORMAL=normal*sin(UV.y)+up*cos(UV.y);
	VERTEX=start+t*line+offset*(4.*t*(1.-t))+normal*sin(UV.y)*.004+up*cos(UV.y)*.009;
}
void fragment(){
	ALBEDO=vec3(.069,.032,.016);
	ROUGHNESS=.61;
}
"""
	for i in 2:
		var line=MeshInstance3D.new()
		var m=ShaderMaterial.new()
		m.shader=shader
		m.set_shader_parameter("side",1. if i else -1.)
		line.mesh=mesh
		line.material_override=m
		line.extra_cull_margin=3.6
		line.visibility_range_end=31.
		seat.add_child(line)
		reins.append(line)
	_tension()

func _tension():
	for i in 2:
		var a=seat.to_local(hands[i].global_position)+Vector3(0,-.012,.038) if riding else Vector3(.131 if i else -.131,1.539,.097)
		var b=seat.to_local(face.to_global(Vector3(.093 if i else -.093,1.636,1.073)))
		var m=reins[i].material_override
		m.set_shader_parameter("start",a)
		m.set_shader_parameter("bit_position",b)
		m.set_shader_parameter("slack",.058+.017*cos(step_cycle) if riding else .158)


func _seated(dt):
	var bob=clampf(absf(speed)/SPRINT,0.,1.)
	var along=1.-care_left/CARE_LENGTH
	var phase=(1.-cos(along*TAU*3.))*.5
	var reach=smoothstep(0.,.21,along)*smoothstep(0.,.19,1.-along)
	pat=move_toward(pat,reach,dt*4.7)
	for i in 2:
		var arm_pose=arm_forward[i].slerp(arm_down[i],phase)
		rig.set_bone_pose_rotation(9+i,arm_home[i].slerp(arm_pose,pat))
	bend=lerpf(bend,.293*bob+sin(step_cycle)*.047*bob+pat*(.29+.049*phase),minf(dt*8.,1.))
	rig.set_bone_pose_rotation(2,Quaternion(spine_axis,bend)*spine_home)
	rider.rotation.x=.087
	rider.rotation.z=lerpf(rider.rotation.z,.037*steer*bob,minf(dt*8.,1.))
	rider.position=Vector3(0,1.598+absf(sin(step_cycle))*.029*bob,-.134)-rider.basis*Vector3(.176,1.056,-.042)
	_tension()
