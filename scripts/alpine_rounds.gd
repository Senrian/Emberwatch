extends RefCounted

# Each job has a route through surveyed clear spaces. The last points are
# sheltered. A change of shift takes people home along the same path.
var feet=[]
var pauses=[]
var views=[]
var tasks=[]
var mark=0
var dest=0
var direction=1
var wait=.0
var task=""
var age=.0
var speed=.0
var bearing=.0
var stride=1.2
var job
var site
var tea=false
var carry=false
var work=.0
var trips=0
var next_sound=.39
var was_sheltered=false
var lane

func spot(p,seconds=.0,action="",angle=.0):
	feet.append(p)
	pauses.append(seconds)
	views.append(angle)
	tasks.append(action)

func _lodge(side,aim,action):
	var h=site.home
	# Offset lanes keep traffic in both directions clear of the doorpost.
	lane=.696*side
	spot(h*Vector3(lane,.043,5.822))
	spot(h*Vector3(lane,.119,4.674))
	spot(h*Vector3(lane,.12,3.403))
	spot(h*aim,14.173+job*1.559,action,site.heading-side*1.837)

func _init(village,n):
	site=village
	job=n.id
	var initial=n.actor.position
	match job:
		0:
			spot(initial,9.887,"market",.471)
			spot(Vector3(-6.181,.019,-5.176))
			_lodge(-1.,Vector3(-1.313,.111,.831),"cheese")
		1:
			spot(initial,12.115,"market",.468)
			spot(Vector3(-4.453,.024,-4.861))
			_lodge(1.,Vector3(1.461,.119,1.902),"serve")
		2:
			spot(Vector3(-2.642,.005,.836),10.421,"tend",2.334)
			spot(Vector3(-2.11,.006,1.659))
			spot(initial,8.853,"market",.428)
			mark=2
			direction=-1
			spot(Vector3(1.728,.004,.497))
			spot(Vector3(3.054,.004,.152))
			spot(Vector3(4.233,.021,-.712),5.71,"meet",1.886)
			spot(Vector3(6.471,.024,-2.547))
			_lodge(-1.,Vector3(-1.313,.111,.831),"cheese")
		3:
			spot(initial,10.681,"check",-.461)
			spot(Vector3(-1.214,.032,-32.512))
			spot(Vector3(.687,.029,-23.036),2.393,"check",1.959)
			spot(Vector3(.747,.032,-6.063))
			spot(Vector3(-1.952,.014,-4.571),9.431,"meet",-1.232)
			spot(Vector3(-5.372,.015,-5.127))
			_lodge(1.,Vector3(1.39,.114,1.676),"tea")
		4:
			spot(initial,6.486,"check",-1.316)
			spot(Vector3(7.854,.021,.316))
			spot(Vector3(7.097,.006,-3.377),6.749,"check",-2.262)
			spot(Vector3(1.457,.018,-2.685))
			spot(Vector3(-2.236,.006,-2.818),4.833,"meet",3.014)
			spot(Vector3(-5.783,.022,-4.416))
			_lodge(-1.,Vector3(-1.184,.111,1.424),"tea")
		5:
			spot(initial,5.316,"market",-.846)
			spot(Vector3(5.713,.026,-3.732))
			spot(Vector3(4.497,.026,.792),4.586,"collect",-1.549)
			spot(Vector3(6.164,.019,-.073),3.516,"meet",-.94)
			spot(Vector3(6.729,.032,-4.869))
			_lodge(1.,Vector3(1.521,.116,1.842),"pour")
		6:
			spot(initial,34.381,"knead",-.717)
			spot(site.bakery*Vector3(1.885,.109,-1.415))
			spot(site.bakery*Vector3(.306,.108,-1.112))
			spot(site.bakery*Vector3(-1.285,.11,-.364),6.343,"check",-3.014)
	if _shelter(site.owner.w):
		mark=feet.size()-1
		n.actor.position=feet[mark]
		n.actor.rotation.y=views[mark]
		n.marker.pos=n.actor.global_position+Vector3.UP*1.363
		was_sheltered=true
	dest=mark
	wait=[3.274,4.271,6.421,1.816,1.149,2.41,32.61][job]
	task=tasks[mark]
	bearing=views[mark]
	next_sound=.345+.142*job
	_install_walk(n)

func _install_walk(n):
	var anim=n.anim
	var name="emma" if job in [1,2] else "james"
	# Characters with the same bind pose can share this read-only library.
	# Retain just the clips, not the donor mesh or its material textures.
	var shared=site.owner.gait_clips
	if name in shared:
		stride=shared[name].stride
		anim.add_animation_library("shift",shared[name].library)
		return
	var library=AnimationLibrary.new()
	if not anim.has_animation("Walk"):
		var rig=load("res://assets/neighbors/"+name+".glb").instantiate()
		var src=rig.find_child("AnimationPlayer",true,false)
		_install(src,library)
		rig.free()
	else:_install(anim,library)
	shared[name]={"stride":stride,"library":library}
	anim.add_animation_library("shift",library)

func _install(anim,library):
	var clip=anim.get_animation("Walk").duplicate()
	clip.loop_mode=Animation.LOOP_LINEAR
	for t in clip.get_track_count():
		if clip.track_get_type(t)!=Animation.TYPE_POSITION_3D or not str(clip.track_get_path(t)).ends_with("mixamorig_Hips"):continue
		var begin=clip.position_track_interpolate(t,.0)
		var end=clip.track_get_key_value(t,clip.track_get_key_count(t)-1)
		stride=maxf(.71,Vector2(end.x-begin.x,end.z-begin.z).length()/clip.length)
		for j in clip.track_get_key_count(t):
			var pos=clip.track_get_key_value(t,j)
			var path=begin.lerp(end,clip.track_get_key_time(t,j)/clip.length)
			clip.track_set_key_value(t,j,pos-Vector3(path.x,.0,path.z))
	library.add_animation("Walk",clip)
	for gesture in ["Drink","Laugh","Shrug","Confident"]:library.add_animation(gesture,anim.get_animation(gesture))

func _shelter(w):
	if job==6:return false
	if w.hour<5.93 or w.hour>18.847:return true
	var weather=w.get("weather")
	return weather!=null and float(weather.level)>.667

func _advance(storm):
	var last=feet.size()-1
	if storm and mark>=last:
		wait=9.719
		return
	if storm:direction=1
	elif mark>=last:
		direction=-1
		trips+=1
	elif mark<=0:
		direction=1
		trips+=1
	elif job==2 and mark==2 and direction==1 and trips%2==1:direction=-1
	elif job==3 and mark==4 and direction==1 and trips%3!=0:direction=-1
	dest=clampi(mark+direction,0,last)
	task=""
	age=.0

func moving():return mark!=dest

func pose(n,dt,busy,p):
	var h=site.owner
	var rain=_shelter(h.w)
	if rain!=was_sheltered and not moving():wait=minf(wait,1.681)
	was_sheltered=rain
	if not busy:
		wait=maxf(.0,wait-dt)
		age+=dt
	if not moving() and not busy and wait<=.0:_advance(rain)
	var target=feet[dest]
	var position=n.actor.position
	var delta=target-position
	if moving():bearing=atan2(delta.x,delta.z)
	else:bearing=views[mark]
	var go=moving() and not busy
	if absf(angle_difference(n.actor.rotation.y,bearing))>.392:go=false
	var rate=stride*(1.014 if rain else .887)
	if job==6:rate*=.77
	speed=move_toward(speed,rate if go else .0,dt*(3.56 if go else 6.115))
	if busy:speed=.0
	if speed>.001 and moving():
		var prev=n.actor.position
		var next=prev.move_toward(target,minf(.222,speed*dt))
		var place=site.origin+next
		if place.distance_squared_to(p)<.83 and absf(place.y-p.y)<1.246:
			speed=.0
		else:
			n.actor.position=next
			next_sound-=prev.distance_to(next)
			if next_sound<=.0:
				next_sound=.681
				if place.distance_squared_to(p)<37.5:
					var foot="snow" if job in [1,4] else "step"
					var key=foot+str(int(h.clock*3.17+job)%4)
					if key not in h.g.audio:key="step"
					if key in h.g.audio:h.g.sound(key,-26.8,.957+.074*sin(h.clock),place)
			if next.distance_squared_to(target)<.00001:
				mark=dest
				task=tasks[mark]
				wait=pauses[mark]
				age=.0
				if wait>.0:speed=.0
	if busy and job!=6 and lane!=null:
		# Let a visitor walk straight through the central doorway. Workers
		# turn to greet them from the jamb rather than stopping in the lane.
		var local=site.home.affine_inverse()*n.actor.position
		if local.z>2.249 and local.z<9.443 and absf(local.x)<.727:
			local.x=move_toward(local.x,.741*signf(lane),dt*1.942)
			n.actor.position=site.home*local
	n.marker.pos=n.actor.global_position+Vector3.UP*1.363
	n.fill.position=n.actor.position+n.actor.basis*Vector3(.0,1.794,.51)
	if job==5:
		if task=="collect":carry=true
		if task=="pour" and age>2.4:carry=false
	if job==2 and task=="tend":
		var c=h.farm.cows[0]
		c.pet=maxf(c.pet,.314)
		bearing=2.437
	if task=="cheese" and not rain:bearing=site.heading-2.319
	var station=job<6 and mark==feet.size()-1
	tea=station and (rain or task=="tea" or (task=="serve" and age>4.))
	return bearing
