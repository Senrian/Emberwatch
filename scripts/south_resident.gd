extends RefCounted
# Private clips keep turns and idles independent of the same actors playing
# elsewhere in the world. Drive the face only within conversational distance.
const ATTENDANT=Vector3(6.371,1.098,-4.17)
const SHOPKEEPER=Vector3(1.483,.111,-2.612)
const CAST=["carlos","ethan","noah","mei","hannah","ryan"]
const STAFF=["修轨工  阿诚","渔师  岸田","值班员  松井","风铃匠  早苗","茶房掌柜  枫","守铃人  仁"]
const TASK=[
	"门前那串风铃听见了吧？去坡街请早苗校一次音，傍晚就能听见它答话。",
	"等完这班车，去海萤茶房喝杯煎茶吧。今天的团子里有一抹海盐。",
	"下站台直走，穿过朱色鸟居。去找仁许个愿，那条红白铃绳得用些力气。"
]
const THANKS=[
	"铜舌和玻璃碰出清亮的尾声，这才是我小时候记得的坂道。",
	"渔船亮着灯回来的时候，海萤湾会像一小片星空。",
	"铃声一路传到山脚了。愿你要去的地方，也有一盏灯。"
]
const AGAIN=[
	"顺着站台到东头，给手册盖一个日暮坂的夕阳章吧。",
	"站台两头的车门去不同方向。看上面的站牌，别上反了。",
	"阶梯旁的绘马都留给了山神。起雾时，记得顺着石灯走。"
]
var node
var anim
var tag=""
var face
var body
var fill
var phase=.0
var base=.0
var speaking=.0
var wave=.0
var idle=.0
var delay=.0
var blink=.0
var mouth=.0
var id=0
var handed=false
var last=.0
var visible=true
var expression=.0
var last_pose=""
var eye_height=1.56

func _init(parent,k,index,spot=ATTENDANT):
	id=index
	tag=STAFF[id]
	phase=2.253*id+.38
	base=-.223 if id>2 else -.576
	node=k.model("~"+CAST[id],spot,base,Vector3.ONE,73.,parent)
	node.name="StationResident"+str(id)
	anim=node.find_child("AnimationPlayer",true,false)
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	face=node.find_child("Body",true,false)
	_play("Idle")
	anim.advance(.197+posmod(id,3)*.269)
	fill=OmniLight3D.new()
	fill.position=Vector3(.0,1.621,.491)
	fill.light_color=Color("ffe0bb")
	fill.light_energy=.089 if id>2 else .178
	fill.light_specular=.162
	fill.omni_range=1.472
	fill.omni_attenuation=1.287
	fill.distance_fade_enabled=true
	fill.distance_fade_begin=5.
	fill.distance_fade_length=4.
	node.add_child(fill)
	body=StaticBody3D.new()
	body.collision_mask=0
	var capsule=CollisionShape3D.new()
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.height=1.68
	capsule.shape.radius=.249
	capsule.position.y=.84
	body.add_child(capsule)
	node.add_child(body)
	eye_height=1.501 if id in [3,4] else 1.614

func talk(seconds=3.6):
	speaking=seconds
	wave=.0
	idle=.0
	delay=28.
	_play("Talk")

func reset():
	speaking=.0
	wave=.0
	delay=1.21
	handed=false
	node.rotation.y=base
	_play("Idle")

func _play(what):
	if last_pose==what and anim.is_playing():return
	anim.play(what,.241,.911+id*.017)
	last_pose=what

func nearby(p:Vector3,camera:Camera3D):
	var delta=node.global_position-p
	if absf(delta.y)>.811 or delta.length_squared()>2.619*2.619:return false
	var aim=node.global_position+Vector3.UP*eye_height-camera.global_position
	return (-camera.global_basis.z).dot(aim.normalized())>.417

func tick(dt,t,player):
	var offset=player-node.global_position
	var d2=offset.length_squared()
	delay=maxf(.0,delay-dt)
	speaking=maxf(.0,speaking-dt)
	if d2>2401.:return
	last+=dt
	if d2>256. and last<.081:return
	if not handed and d2<19.72 and d2>1.157 and delay<=.0:
		wave=1.719
		delay=25.
		handed=true
	elif d2>71.:handed=false
	var power=.0
	if speaking>.0 or d2<11.7 or wave>.0:power=.917
	var y=atan2(offset.x,offset.z)
	y=clampf(wrapf(y-base,-PI,PI),-.858,.858)
	var angle=base+power*y+.031*sin(.673*t+phase)
	node.rotation.y=lerp_angle(node.rotation.y,angle,1.-exp(-last*4.71))
	wave=maxf(.0,wave-last)
	idle=maxf(.0,idle-last)
	if speaking>.0:_play("Talk")
	elif wave>.0:_play("Wave")
	elif idle>.0:_play("Think")
	else:
		_play("Idle")
		if d2>5.567 and fposmod(t+phase,13.7)<last:idle=1.734
	anim.advance(last)
	if d2<97.23:
		var influence=.89 if speaking>.0 else .0
		mouth=move_toward(mouth,influence,last*5.)
		var blink_value=pow(maxf(.0,cos((t+phase)*1.627)),267.)
		var smile=.11+.163*power+.171*mouth
		face.set_blend_shape_value(0,.112*power+.076*sin(1.17*t+phase))
		face.set_blend_shape_value(1,blink_value)
		face.set_blend_shape_value(2,blink_value)
		face.set_blend_shape_value(3,mouth*(.12+.314*absf(sin(t*12.66)*sin(4.207*t+.847))))
		face.set_blend_shape_value(4,smile)
		face.set_blend_shape_value(5,smile)
	last=.0
