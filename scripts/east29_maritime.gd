extends RefCounted
const Kit=preload("res://scripts/east29_marine_mesh.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const WIND=[
	Vector2(9300,3092),Vector2(9470,3090),Vector2(9536,2832),Vector2(9600,3168),Vector2(9256,3296),Vector2(9600,2944),Vector2(9376,2848),
	Vector2(9640,3480),Vector2(9784,3420),Vector2(9960,3352),Vector2(9800,3592),Vector2(9950,3525)
]
const WHITE="e7e7dc"
const GUN="495763"
const FLOOR=-6.33
const BROWN="997556"
const PORTS=[
	[210,5408.,2205.,2328.,1.,"芦 湾 渡 口"],
	[219,3600.,5373.,5550.,1.,"渔 火 码 头"],
	[221,6928.,4728.,4622.,-1.,"椰 影 木 栈 道"]
]
var w
var county
var g
var k
var root=Node3D.new()
var rotors=[]
var beacons=[]
var dock={}
var paths={}
var boxes=[]
var waypoints=[]
var beacon
var beam
var lamp
var raymat
var flicker
var lantern
var tower=Vector3(9085.,15.,4256.)
var balcony
var speed=.0
var dial=.0
var night=-1.
var last=-1.
var panels=[]
var yaw=-PI*.5
var deck
var spinning=true
var lit=true
var ship
var cargo
var age=.0

func _init(world,area):
	w=world
	g=w.g
	county=area
	root.name="水岸设施"
	w.root.add_child(root)
	k=Kit.new(root)
	for i in WIND.size():
		var v=WIND[i]
		generator(i,Vector3(v.x,w.height(v.x,v.y),v.y))
	lighthouse()
	industry()
	for row in PORTS:jetty(row)
	k.lit(1.)

func building(position,angle,title):
	var house=Node3D.new()
	house.transform=Transform3D(Basis(Vector3.UP,angle),position)
	house.name=title
	root.add_child(house)
	return house

func generator(i,p):
	var marine=p.y< -8.
	if not marine:county.reserve(w.xy(p),9.)
	var pos=p
	if marine:pos.y=-5.
	var angle=-1.91+.093*sin(3.3*i)
	var node=building(pos,angle,"海风 "+str(i+1))
	k.region=500+i
	k.frame=node.transform
	if marine:
		var h=pos.y-p.y+4.
		k.b(Vector3(0,-h*.5,.0),Vector3(6.,h,6.),"d0a130","steel","round")
		k.b(Vector3(0,-.8,.0),Vector3(9.,.5,9.),"ddb340","steel","round")
		k.b(Vector3(.0,-3.,.0),Vector3(6.04,1.,6.04),"242b31","base","round")
	else:
		k.b(Vector3(.0,.07,.0),Vector3(14.,.3,14.),"afadaa","wall","round")
		k.b(Vector3(.0,.47,.0),Vector3(8.,.63,8.),"d7d0be","wall","round")
		k.solid(Vector3(.0,1.77,.0),Vector3(5.1,4.5,5.1))
		k.b(Vector3(.0,1.83,2.61),Vector3(1.47,2.58,.13),"718889","steel")
		k.b(Vector3(.0,2.16,2.71),Vector3(.9,.6,.03),"1d383c","glass")
		for t in 4:
			var z=3.76-t*.31
			var h=.19*(t+1)
			k.b(Vector3(.0,h*.5,z),Vector3(1.54,h,.31),"6e7672","steel")
		k.row_label("CW   ·   %02d"%(i+1),Vector3(.0,4.4,2.75),.49,"40515c",.0,128.)
	var pole=k.revolve("pole",[[.38,2.801],[4.7,2.78],[68.,1.726],[70.51,1.716],[70.54,.04]],["dadad0","ebebe5","c4cace","cecfd4"])
	k.component(node,pole,Vector3.ZERO,3430.)
	for y in [1.06,4.17,24.,47.,68.]:
		var d=5.654-(2.117*y/68.)
		k.b(Vector3(.0,y,.0),Vector3(d,.126,d),"b8bdbc","steel","round")
	for ring in 2:
		for j in 44:
			var a=TAU*j/44.
			k.b(Vector3(2.936*cos(a),.791+ring*.137,2.936*sin(a)),Vector3(.091,.13,.091),"636663","steel","pipe")
	var hub=Vector3(.0,72.,3.61)
	var fairing=k.revolve("body",[[-7.53,.01],[-7.33,1.05],[-6.7,1.794],[-5.1,2.],[-1.4,2.15],[2.04,2.12],[2.59,1.69],[2.9,.1]],["718083","607577","d5dde0","e5e7e3","e6e8e4","d8dcde","cdcdc2"])
	k.component(node,fairing,Vector3(0,72,0),2930.,Basis(Vector3.RIGHT,PI*.5))
	k.b(Vector3(0.,74.412,-3.9),Vector3(1.47,.76,2.71),"8c9d9e","steel")
	k.b(Vector3(0.,74.57,-1.39),Vector3(.139,1.47,.139),"617075","steel","pipe")
	k.b(Vector3(0.,75.31,-1.39),Vector3(.47,.456,.451),"ff5349","tail_east","ball")
	var rotor=Node3D.new()
	node.add_child(rotor)
	rotor.position=hub
	var nose=k.revolve("drive",[[-.75,.145],[-.5,1.61],[.27,1.729],[1.36,1.36],[2.41,.926],[2.87,.37],[2.94,.031]],["5b6a69","d7dbd7","eaefef","e5eded","d9e3df","dbe6e7"])
	k.component(rotor,nose,Vector3.ZERO,3100.,Basis(Vector3.RIGHT,PI*.5))
	for n in 3:k.component(rotor,k.blade(),Vector3.ZERO,3840.,Basis(Vector3.BACK,n*TAU/3.),k.stripe)
	rotor.rotation.z=1.37*i
	rotors.append([rotor,rotor.rotation.z,.97+.051*sin(1.583*i)])
	k.finish(807.)

func lightbeam():
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
uniform float glow=.0;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float x=clamp((local.y+104.)/208.,.0,1.);
	float a=1.-abs(dot(NORMAL,VIEW));
	float mist=.65+.3*sin(x*43.-TIME*.27)*sin(x*61.+TIME*.32);
	ALBEDO=vec3(1.,.896,.718);
	ALPHA=glow*mist*pow(1.-x,1.62)*(1.-pow(a,3.))*.56;
}
"""
	raymat=ShaderMaterial.new()
	raymat.shader=shader
	var cone=CylinderMesh.new()
	cone.top_radius=10.6
	cone.bottom_radius=.542
	cone.height=208.
	cone.radial_segments=28
	beam=k.component(beacon,cone,Vector3(0,0,104.),2780.,Basis(Vector3.RIGHT,PI*.5),raymat)
	beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp=SpotLight3D.new()
	lamp.spot_angle=7.7
	lamp.spot_range=173.
	lamp.light_color=Color("fff1ce")
	lamp.spot_attenuation=.35
	lamp.light_energy=82.
	lamp.rotation.y=PI
	lamp.shadow_enabled=false
	beacon.add_child(lamp)
	lamp.position=Vector3(0,0,1.8)

func lighthouse():
	tower.y=w.height(tower.x,tower.z)
	var tower_node=building(tower,yaw,"白帆灯塔")
	k.region=561
	k.frame=tower_node.transform
	var marks=[[.0,8.13],[.58,7.93],[1.,7.57],[1.3,6.03],[1.46,5.56],[9.8,5.11],[15.,4.85],[23.4,4.361],[30.7,3.94],[38.9,3.5],[39.94,3.487],[40.67,3.86],[41.44,4.251],[41.66,5.156],[42.1,5.16],[42.14,.01]]
	var tower_skin=k.revolve("station",marks,["837f77","c4bbb0","b3aca0","eee7da","f1e8d9","bf4641","edece2","b53830","efece1","e8e4d9","d2cdc4","c9c2b6","85878c","556067","9e9b90"],52)
	k.component(tower_node,tower_skin,Vector3.ZERO,3400.,Basis.IDENTITY,k.stripe)
	for i in 14:
		var a=i*TAU/14.
		var dir=Vector3(sin(a),0,cos(a))
		var lateral=Vector3(cos(a),0,-sin(a))
		k.solid(dir*4.84+Vector3.UP*12.27,Vector3(2.64,25.,1.36),null,Vector3(.0,a,.0))
		for level in [8.,20.,33.]:
			if i%3!=0:continue
			var win=dir*(5.674-.0545*level)+Vector3.UP*level
			k.b(win,Vector3(.91,1.95,.193),"deded4","wall","box",Vector3(.0,a,.0))
			k.b(win+dir*.105,Vector3(.735,1.77,.092),"364551","glass","box",Vector3(.0,a,.0))
			for side in [-1,1]:k.b(win+dir*.168+lateral*side*.36,Vector3(.088,1.872,.097),"c8c3bb","base","box",Vector3(.0,a,.0))
			k.b(win+dir*.19,Vector3(.761,.071,.148),"f4eddf","base","box",Vector3(.0,a,.0))
		k.b(dir*4.979+Vector3.UP*42.73,Vector3(.094,1.318,.094),"4d6267","steel","pipe")
		k.solid(dir*4.968+Vector3.UP*42.71,Vector3(2.26,1.26,.11),null,Vector3(.0,a,.0))
		k.solid(dir*2.5+Vector3.UP*43.5,Vector3(1.24,2.86,.241),null,Vector3(.0,a,.0))
	for h in [42.44,42.91,43.27]:
		k.component(tower_node,k.torus("balcony",4.98,.108),Vector3.UP*h,1338.)
	for j in range(8):
		var high=.161*(j+1)
		k.b(Vector3(.0,high*.5,9.97-.514*j),Vector3(3.297,high,.54),"c8bbab","wall")
	k.solid(Vector3(0,.467,8.201),Vector3(3.31,.34,4.537),null,Vector3(.308,0,0))
	k.solid(Vector3(.0,2.88,5.785),Vector3(2.91,3.61,1.43))
	k.b(Vector3(.0,2.88,5.785),Vector3(2.91,3.61,1.39),"e7dfd1","wall")
	k.b(Vector3(.0,2.79,6.51),Vector3(2.39,3.,.158),"284d56","steel")
	k.b(Vector3(.0,3.26,6.637),Vector3(1.42,.86,.134),"173043","glass")
	k.b(Vector3(-.74,2.57,6.73),Vector3(.093,.52,.153),"c29c6e","steel")
	k.b(Vector3(.0,4.91,5.991),Vector3(4.12,.48,2.31),"596267","wall")
	k.b(Vector3(.0,5.721,5.45),Vector3(3.58,.89,.156),"164451")
	k.row_label("白 帆 灯 塔",Vector3(.0,5.717,5.536),.427,"fff0cb",.0,151.)
	k.b(Vector3(.0,4.62,6.77),Vector3(.74,.12,.32),"ffe1a4","lamp_east")
	for i in range(11):
		var a=(i+.5)*TAU/11.
		var spot=Vector3(sin(a),0.,cos(a))*2.47
		k.b(spot+Vector3.UP*45.18,Vector3(.127,3.91,.13),"2b3940","steel","pipe")
	for y in [42.82,43.43,46.99]:
		k.component(tower_node,k.torus("lights",2.47,.128),Vector3.UP*y,1753.)
	var shell=k.revolve("lantern",[[42.08,2.61],[43.46,2.53],[43.58,2.571]],["32454c","203037"])
	k.component(tower_node,shell,Vector3.ZERO,2287.)
	var roof=k.revolve("hood",[[46.97,2.441],[47.,3.119],[47.22,3.04],[48.01,2.61],[48.68,2.],[49.21,1.23],[49.6,.21],[49.9,.025]],["32383c","9c3224","b74432","c44935","c44935","ad362d","6e3d36"])
	k.component(tower_node,roof,Vector3.ZERO,2783.)
	k.b(Vector3(0.,51.,.0),Vector3(.157,3.074,.157),"434e56","steel","pipe")
	k.b(Vector3(0.,52.56,.0),Vector3(.42,.431,.42),"ff5348","tail_east","ball")
	k.b(Vector3(0.,42.,2.688),Vector3(1.43,1.86,.33),"254859","steel")
	k.row_label("下  楼",Vector3(0.,42.761,2.89),.241,"ffebce",.0,16.)
	for j in 12:
		var a=j*TAU/12.
		k.solid(Vector3(sin(a)*3.624,42.,cos(a)*3.624),Vector3(2.67,.274,2.333),null,Vector3(.0,a,.0))
	beacon=Node3D.new()
	tower_node.add_child(beacon)
	beacon.position.y=45.27
	lantern=k.frame*Vector3.UP*45.27
	balcony=k.frame*Vector3(0.,42.137,3.73)
	panels.append([k.frame*Vector3(.0,2.92,6.597),balcony+Vector3.UP*.069,PI+yaw,"登上灯塔"])
	panels.append([k.frame*Vector3(.0,42.754,2.91),k.frame*Vector3(.0,.938,7.7),PI+yaw,"返回塔下"])
	flicker=k.lamp(Vector3(.0,45.27,.0),"ffecbe",8.,19.)
	flicker.distance_fade_begin=411.
	flicker.distance_fade_length=185.
	k.b(Vector3(.0,45.34,.0),Vector3(2.138,2.32,2.138),"fff6df","lamp_east","round")
	for i in range(12):k.component(tower_node,k.torus("fresnel",.73,.13,24),Vector3.UP*(44.21+i*.176),289.)
	k.finish(1460.)
	lightbeam()

func industry():
	# The reinforced quay is tangent to the four-metre terrain cut. A
	# recessed rubber fender directly beneath each bollard takes the hull.
	k.at(Vector3(8875.,2.5,2368.))
	k.region=570
	k.b(Vector3(-1.6,-6.55,.0),Vector3(6.13,13.,383.8),"787d7a","wall")
	k.b(Vector3(-1.543,-.23,.0),Vector3(6.48,.52,384.),"b8b3a6","walk")
	k.solid(Vector3(-1.543,-6.48,.0),Vector3(6.48,13.,384.))
	for j in range(-23,24):
		var z=j*8.2
		k.b(Vector3(-4.603,-6.9,z),Vector3(.503,13.6,1.117),"3d555d","rust")
		k.b(Vector3(-4.774,-.7,z),Vector3(.082,.82,7.97),"75786e","rust")
		k.b(Vector3(-4.778,-9.86,z),Vector3(.124,2.14,8.291),"495447","wall")
		for side in [-2.,2.]:
			k.b(Vector3(-4.376,.22,z+side),Vector3(.62,.44,3.882),"e4b451" if side<0 else "353535")
		if j%2==0:
			k.b(Vector3(-5.173,-6.717,z),Vector3(.862,5.94,2.03),"192122","base")
			k.b(Vector3(-5.61,-6.717,z),Vector3(.147,5.616,1.61),"373736","base")
			k.b(Vector3(-3.113,.113,z),Vector3(1.327,.131,1.72),"bc973c","steel")
			k.b(Vector3(-3.113,.501,z),Vector3(.61,.95,.61),"dab249","steel","round")
			k.b(Vector3(-3.113,.938,z),Vector3(.874,.261,.874),"dcc164","steel","round")
			k.row_label("泊位   %02d"%(j/2+13),Vector3(-1.774,.056,z+1.212),.344,"292820",PI*.5)
	k.solid(Vector3(-4.35,.267,.0),Vector3(.62,.448,384.))
	k.finish(920.)
	ship=building(Vector3(8850.,-8.,2356.),.0,"海鸿 1307")
	cargo=preload("res://scripts/east30_freighter.gd").new(k,ship)
	k.b(Vector3(0.,26.9,59.),Vector3(.381,8.419,.381),WHITE,"steel","pipe")
	for n in 4:k.b(Vector3(.0,25.+n*1.193,59.),Vector3(10.-n*2.44,.22,.434),WHITE,"steel")
	k.b(Vector3(0.,31.29,59.),Vector3(.41,.556,.385),"ffdef0","tail_east","ball")
	k.b(Vector3(.0,12.66,-75.),Vector3(.314,10.883,.314),"aeafad","steel","pipe")
	for s in [-1.,1.]:
		k.b(Vector3(s*10.51,8.12,-62.),Vector3(.89,2.89,.89),"a7b3ac","steel","round")
		k.beam(Vector3(s*10.51,9.343,-62.),Vector3(.0,15.47,-75.),.117,"63656a")
	var rng=RandomNumberGenerator.new()
	rng.seed=13246
	var tints=["9f3733","675c4d","904333","bed0c8","2d5364","154d62","506d62","994a32","ae9b71","2c5f66"]
	for col in range(-4,5):
		for j in range(8):
			var z=-52.79+j*12.51
			var count=rng.randi_range(2,5)
			for h in count:
				var center=Vector3(col*2.847,8.18+h*2.716,z)
				var shade=tints[rng.randi()%tints.size()]
				k.b(center,Vector3(2.736,2.61,12.26),shade)
				if absi(col)==4:
					var v=Vector3(sign(col)*1.37,.0,.0)
					for kx in 24:k.b(center+v+Vector3(.0,.0,kx*.48-5.62),Vector3(.055,2.46,.133),Color(shade).lightened(.047))
					for y in [-1.23,1.23]:k.b(center+v+Vector3(.0,y,0.),Vector3(.098,.12,12.22),Color(shade).darkened(.2))
					if (j+h)%3==0:k.b(center+v*1.039,Vector3(.027,.42,4.13),"d9d3bc")
				if j in [0,7]:
					for x in [-1.21,-.35,.35,1.21]:
						k.b(center+Vector3(x,.0,6.165*(-1. if j==0 else 1.)),Vector3(.073,2.54,.056),"97aaa8","steel")
	k.finish(2140.)
	k.at()
	for j in [0,1,2,3]:
		var z=[2286.,2292.,2428.,2432.][j]
		k.beam(Vector3(8862.,-1.27,z),Vector3(8871.89,3.43,2368.+16.4*(j-2)+(-66. if j<2 else 49.)),.13,"5e5043","rust")
	k.finish(383.)

func jetty(row):
	var index=row[0]
	var x=row[1]
	var start=row[2]
	var end=row[3]
	var d=row[4]
	var z=end-31.*d
	var q=Vector3(x,FLOOR,end)
	k.region=index+800
	dock[index]=q
	var j=roundi(absf(start-z)/3.66)
	var points=PackedVector3Array()
	for i in range(j+1):
		var a=lerpf(start,z,float(i)/j)
		var y=w.height(x,a)
		if i>0:
			y=maxf(y,maxf(w.height(x-1.99,a),w.height(x+1.99,a)))
			y+=.39+smoothstep(.0,15.,i*3.5)*.321
		else:y+=.058
		points.append(Vector3(x,maxf(y,FLOOR),a))
	points[j].y=FLOOR
	# Smoothing takes the deck over sharp DEM crests on either edge.
	# A second pass raises just the lower neighbours, limiting every grade.
	for pass_index in 2:
		for i in range(1,j):
			points[i].y=maxf(points[i].y,minf(points[i-1].y,points[i+1].y)-.047+(points[i-1].y-points[i+1].y)*.04)
		for i in range(j-1,1,-1):points[i].y=maxf(points[i].y,points[i+1].y-absf(points[i+1].z-points[i].z)*.53)
		for i in range(2,j+1):points[i].y=maxf(points[i].y,points[i-1].y-absf(points[i-1].z-points[i].z)*.53)
	points.append(Vector3(x,FLOOR,end+5.*d))
	paths[index]=points
	for i in range(1,points.size()):
		var a=points[i-1]
		var b=points[i]
		var v=b-a
		var board=v.length()
		var middle=a.lerp(b,.5)
		var angle=-atan2(v.y,absf(v.z))*d
		k.frame=Transform3D(Basis(Vector3.RIGHT,angle),middle)
		k.solid(Vector3(.0,-.145,.0),Vector3(4.23,.29,board+.021))
		var boards=ceili(board/.251)
		for n in boards:
			var pos=(n+.5)*board/boards-board*.5
			k.b(Vector3(.0,-.055,pos),Vector3(4.286,.107,board/boards-.012),Color("ffe4c1").darkened(.055+.05*sin(17.39*n+2.4*i)),"board")
		for sx in [-1.,1.]:
			k.b(Vector3(sx*1.76,-.228,.0),Vector3(.19,.33,board+.1),"795e49","wood")
			k.b(Vector3(sx*2.045,.028,.0),Vector3(.197,.122,board+.04),"82644b","wood")
			if i<=j:
				k.solid(Vector3(sx*2.028,.47,.0),Vector3(.148,.983,board))
				for pos in [.12,.48,.75,1.046]:
					k.b(Vector3(sx*2.027,pos,.0),Vector3(.096 if pos>1. else .049,.088 if pos>1. else .048,board+.153),"806243" if pos>1. else "a29c88","wood")
		k.at()
		var npost=9 if i>j else 1
		for along in npost:
			var p=a.lerp(b,along/float(npost))
			var base=w.height(p.x,p.z)
			for side in [-1.,1.]:
				var top=.811 if i>j else 1.1
				var length=maxf(.88,p.y-base+top+1.)
				var foot=p+Vector3(side*2.024,top,.0)
				k.b(foot-Vector3.UP*length*.5,Vector3(.216,length,.216),"806043","wood","pipe")
				k.b(foot,Vector3(.231,.125,.231),"635043","steel","pipe")
				if i>j:
					k.b(foot-Vector3.UP*.326,Vector3(.31,.214,.31),"b7a277","wood","round")
					if side>0.:k.component(root,k.torus("wheel",.437,.23,21),foot+Vector3(.189,-1.584,.0),296.,Basis(Vector3.FORWARD,PI*.5))
			if i%4==0 and along==0:
				var base_point=p+Vector3(-2.029,1.04,0.)
				k.b(base_point+Vector3.UP*.597,Vector3(.112,1.32,.112),"55493b","steel","pipe")
				k.b(base_point+Vector3.UP*1.33,Vector3(.276,.431,.266),"ffdf9e","lamp_east","pipe")
				k.b(base_point+Vector3.UP*1.576,Vector3(.417,.188,.417),"645c4e","steel","cone")
	var entrance=points[0]+Vector3(3.651,.0,1.136*d)
	k.at(entrance,.0 if d<.0 else PI)
	for side in [-1.,1.]:k.b(Vector3(side*1.198,.988,.0),Vector3(.148,2.36,.148),"72533b","wood")
	k.b(Vector3(.0,1.71,.0),Vector3(2.86,.774,.127),"315557")
	k.row_label(row[5],Vector3(.0,1.819,.074),.274,"fff6d8")
	k.row_label("登船    /    钓鱼",Vector3(.0,1.518,.074),.135,"e6c977")
	k.at(q,0. if d<0. else PI)
	k.b(Vector3(1.565,.21,8.64),Vector3(.826,.409,1.489),"13615e")
	k.b(Vector3(1.565,.45,8.64),Vector3(.876,.096,1.53),"c7cfba")
	k.b(Vector3(1.565,.248,10.4),Vector3(.748,.48,.817),"ba8257","wood")
	k.b(Vector3(1.565,.548,10.4),Vector3(.809,.141,.835),"765b42","wood")
	k.finish(753.)
	k.at()

func stop():
	lamp.visible=false
	flicker.visible=false

func step(dt,day):
	age+=dt
	var p=g.player.position
	if absf(day-night)>.012:
		k.lit(day)
		night=day
	var wind=1.014+.13*sin(.121*age)+.017*cos(2.74*age)
	speed=move_toward(speed,(.82*wind if spinning else .0),.174*dt)
	dial+=speed*dt
	if p.distance_squared_to(Vector3(9376.,90.,3127.))<13.e6:
		for pair in rotors:pair[0].rotation.z=pair[1]+dial*pair[2]
	var state=(1.-smoothstep(.16,.62,day)) if lit else .0
	var visible=p.distance_squared_to(lantern)<9.9e6 and state>.014
	if beacon.visible!=visible:beacon.visible=visible
	flicker.visible=visible and p.distance_squared_to(lantern)<596.*596.
	lamp.visible=visible and p.distance_squared_to(lantern)<590.*590.
	if not visible:return
	beacon.rotation.y=-age*.834
	raymat.set_shader_parameter("glow",state)
