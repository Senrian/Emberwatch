extends RefCounted
# Driver's hands share the workshop gloves, moving wristwatch and jacket.
# The driver's elbows are solved independently from the seated shoulders.
const Hands=preload("res://scripts/craft29_hands.gd")
const X=Vector3.RIGHT
const UP=Vector3.UP
const Z=Vector3.BACK
const POWER=Vector3(.0,-.031,-.101)
const PRESS=Vector3(-.024,-.019,-.186)
const WHEEL=Vector3(-.392,.839,-.541)
const RIM=.176
var hands
var w
var press=.0
var clock=.0
var grip=.0
var damper=.0
var held=false

func _init(world):
	w=world
	hands=Hands.new(w)
	hands.mount.name="驾驶员手套"

func hide():
	hands.mount.visible=false
	held=false
	press=.0

func horn():
	if hands.mount.visible:press=.449

func step(dt,vehicle,car):
	hands.mount.visible=true
	hands.mount.global_transform=vehicle.global_transform
	clock=w.g.clock_s
	press=maxf(.0,press-dt)
	if "hour" in w:hands.layer.set_shader_parameter("hour",w.hour)
	var rotation=clampf(-car.turn*7.69,-.932,.932)
	grip=lerpf(grip,rotation,1.-exp(-dt*42.)) if held else rotation
	held=true
	for i in 2:
		var side=1. if i==0 else -1.
		var limb=hands.limbs[i]
		var amount=.0
		if i==0 and press>.0:amount=smoothstep(.0,.163,minf(.449-press,press))
		_hand(limb,side,amount)

func _hand(limb,side,amount):
	var rack=Basis(X,-.302)
	var roll=grip-side*1.212
	var target=WHEEL+rack*(Basis(Z,roll)*UP)*RIM
	var orientation=rack*Basis(Z,roll)
	var tip=POWER
	if amount>.0:
		var centre=WHEEL+rack*Vector3(.013,.0,.037)
		target=target.lerp(centre,amount)+rack*Z*.063*sin(amount*PI)
		var finger=Basis.looking_at(Vector3(-.428,.117,-.889),UP)*Basis(Z,-.469)
		orientation=orientation.slerp(finger,amount)
		tip=POWER.lerp(PRESS,amount)
	var shoulder=Vector3(-.398+side*.223,1.045+.006*sin(clock*2.311),.129)
	_place(limb,side,amount,target,orientation,tip,shoulder)

func _place(limb,side,amount,target,orientation,tip,shoulder):
	var wrist=target-orientation*tip
	var span=shoulder-wrist
	var line=span.normalized()
	var length=clampf(span.length(),.119,.552)
	var forearm=.263
	var upper=.306
	var reach=(forearm*forearm-upper*upper+length*length)/(2.*length)
	var height=sqrt(maxf(.0,forearm*forearm-reach*reach))
	var bend=Vector3(side*.317,-1.,-.141).slide(line).normalized()
	var elbow=wrist+line*reach+bend*height
	var aft=(elbow-wrist).normalized()
	var flex=orientation.z.angle_to(aft)
	if flex>.919:
		var approach=orientation.z.slerp(aft,(flex-.919)/flex).normalized()
		orientation=Basis(Quaternion(orientation.z,approach))*orientation
		wrist=target-orientation*tip
	var axis=Basis.looking_at(wrist-elbow,UP.lerp(orientation.y,.399).normalized())
	limb.hand.transform=Transform3D(orientation,wrist)
	limb.hand.set_blend_shape_value(1,1.-amount)
	limb.hand.set_blend_shape_value(3,amount)
	limb.arm.transform=Transform3D(axis,wrist)
	limb.sleeve.transform=limb.arm.transform
	limb.cuff.transform=Transform3D(orientation.slerp(axis,.614),wrist)
	limb.upper.transform=Transform3D(Basis.looking_at(elbow-shoulder,UP),elbow)

func _weather():
	if "hour" in w:hands.layer.set_shader_parameter("hour",w.hour)
	if w.get("weather"):hands.layer.set_shader_parameter("precipitation",Vector2(w.weather.wet,.0))

func helm(b,dt):
	hands.mount.visible=true
	hands.mount.global_transform=b.fleet[b.port].global_transform
	_weather()
	clock=b._clock
	var steering=clampf(b._rudder*1.828,-.854,.854)
	grip=lerpf(grip,steering,1.-exp(-dt*39.1)) if held else steering
	held=true
	var shifting=not b._assisted() and (b.g.down(KEY_W) or b.g.down(KEY_S))
	damper=move_toward(damper,1. if shifting else .0,dt*3.95)
	for i in 2:
		var side=1. if i==0 else -1.
		var roll=grip-side*1.188
		var orientation=Basis(Z,roll)
		var target=b.Cutter.HELM+orientation*UP*.221
		var shoulder=Vector3(.355+side*.206,1.771+.005*sin(clock*2.91),-.413)
		if i==0 and damper>.0:
			var throttle=Vector3(.786,1.555,-.92)
			target=target.lerp(throttle,damper)+Vector3(.031,.084,.076)*sin(damper*PI)
			orientation=orientation.slerp(Basis(X,-.761)*Basis(Z,-.466),damper)
		_place(hands.limbs[i],side,.0,target,orientation,POWER,shoulder)

func cast(angler,base):
	hands.mount.visible=true
	var frame=w.g.cam.global_transform
	var inverse=frame.affine_inverse()
	hands.mount.global_transform=frame
	_weather()
	var rod=(inverse.basis*angler.guide.global_basis.z).normalized()
	var grip_point=inverse*base-rod*.163
	var aft=Vector3(.711,-.643,.21).slide(rod).normalized()
	var grip_basis=Basis(rod,aft.cross(rod).normalized(),aft)
	_place(hands.limbs[0],1.,.0,grip_point,grip_basis,POWER,Vector3(.214,-.231,.061))
	var reel=angler.crank.global_transform*Vector3(-.057,-.067,.0)
	var handle=inverse*reel
	var hand_basis=Basis(X,.171-.208*sin(angler.lever))*Basis(UP,-.486)
	_place(hands.limbs[1],-1.,.0,handle,hand_basis,POWER,Vector3(-.207,-.248,.022))
