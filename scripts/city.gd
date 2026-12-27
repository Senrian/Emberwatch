extends RefCounted

const DIR = [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const TITLES = ["北 门   /   01","东 门   /   02","南 门   /   03","西 门   /   04"]
const STORES = ["东海银行","红星五金","禾川食堂","南湾邮政","惠民超市","港湾旅店","安平诊所","曙光书店","幸福街道","星海商城","万华电器","康宁药房"]
var k
var g
var rng = RandomNumberGenerator.new()
var lamps = []
var beacons = []
var floods = []
var env: Environment
var sun: DirectionalLight3D
var wind
var day = -1.0

func _init(game,kit):
	g = game
	k = kit
	rng.seed = 8615
	k.front_mats()
	wet_road()
	light()
	roads()
	for i in 4:
		outer(i)
		wall(i)
		k.flush()
	for i in [-2,-1,0,1]:
		for j in [-2,-1,0,1]:
			k.region += 1
			block(Vector3(i*40+20,0,j*40+20),i+2+(j+2)*4)
		k.flush()
	square()
	k.flush()
	dust()

func light():
	var world = WorldEnvironment.new()
	env = Environment.new()
	world.environment = env
	g.add_child(world)
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var pano = PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/industrial_sunset_02_puresky.hdr")
	sky.sky_material = pano
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .99
	env.tonemap_white = 5.0
	env.ssao_enabled = RenderingServer.get_current_rendering_method()=="forward_plus"
	env.ssao_radius = 1.7
	env.ssao_intensity = 2.7
	env.ssao_detail = 0.62
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_density = 0.0060
	env.fog_sky_affect = 0.32
	env.fog_sun_scatter = 0.055
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.11
	env.adjustment_saturation = 0.81
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 152
	sun.shadow_normal_bias = 1.25
	sun.light_angular_distance = 1.4
	g.add_child(sun)
	set_time(0.9)

func set_time(t):
	if abs(t-day)<0.002:return
	day=t
	sun.rotation_degrees = Vector3(-12-20*t,-44,0)
	sun.light_color = Color("95bcff").lerp(Color("ffce92"),t)
	sun.light_energy = 0.3+2.6*t
	env.ambient_light_color = Color("94b2e6").lerp(Color("b2c9eb"),t)
	env.ambient_light_energy = 0.55 + 0.31*t
	env.background_energy_multiplier = 0.08+0.59*t
	env.fog_light_color = Color("44546a").lerp(Color("9fb4be"),t)
	env.fog_light_energy = 0.38+0.27*t
	for l in lamps:l.light_energy = 1.7+(1.0-t)*4.5
	for l in floods:l.light_energy=.2+(1.-t)*24.0

func roads():
	k.at()
	k.b(Vector3(0,-0.155,0),Vector3(480,0.3,480),"98a1a5","road")
	k.solid(Vector3(0,-0.505,0),Vector3(500,1,500))
	for r in 2:
		k.at(Vector3.ZERO,r*PI/2)
		for x in [-40,0,40]:
			k.b(Vector3(x,-0.044,0),Vector3(14,0.08,157),"9daaae","tar")
			for s in [-1,1]:
				k.b(Vector3(x+s*0.12,0.003,0),Vector3(0.08,0.009,149),"d5ab5a")
				for j in range(-18,19):
					if abs(j)%10 in [0,1,9]:continue
					k.b(Vector3(x+s*3.5,0.009,j*4),Vector3(0.093,0.011,1.95),"c1bdb0")
			for z in [-40,0,40]:
				for a in 9:
					k.b(Vector3(x+(a-4)*1.36,0.013,z+8),Vector3(0.56,0.01,1.88),"b7b4a4")
	k.flush()

func wall(i):
	var f = DIR[i]
	var y = -i*PI/2
	k.at(f*80,y)
	for s in [-1,1]:
		k.b(Vector3(s*43,2.32,0),Vector3(77,4.64,4.8),"aba998","wall")
		k.solid(Vector3(s*43,2.32,0),Vector3(77,4.64,4.8))
		for j in range(6,81,6):
			k.b(Vector3(s*j,2.48,2.34),Vector3(0.78,4.96,0.64),"62635d","wall")
			if i!=0 or s>0 or j not in [36,42]:k.b(Vector3(s*j,5.12,2.27),Vector3(0.17,1.05,0.17),"363935","steel")
			k.b(Vector3(s*j,5.12,-2.27),Vector3(0.16,1.05,0.16),"363935","steel")
		for j in [-2.27,2.27]:
			# The patrol bridge to the northern refuge uses the opening
			# between the last two vertical posts on the inner rail.
			var runs=[[5.5,80.5]]
			if i==0 and s<0 and j>0.:runs=[[5.5,35.5],[44.5,80.5]]
			for span in runs:
				var mid=s*(span[0]+span[1])*.5
				k.b(Vector3(mid,5.57,j),Vector3(span[1]-span[0],0.1,0.11),"b17a39","steel")
				k.b(Vector3(mid,5.12,j),Vector3(span[1]-span[0],0.06,0.07),"444440","steel")
		k.b(Vector3(s*43,4.92,-2.24),Vector3(77,0.56,0.37),"a69b87","wall")
		k.b(Vector3(s*43,4.12,2.425),Vector3(77,0.28,0.045),"b58432")
		k.b(Vector3(s*5.14,2.32,0),Vector3(1.11,4.64,5.4),"494e50","rust")
		for edge in [-1,1]:k.b(Vector3(s*5.14,5.74,edge*1.79),Vector3(1.11,2.16,1.69),"494e50","rust")
		k.solid(Vector3(s*5.14,2.32,0),Vector3(1.11,4.64,5.4))
		for edge in [-1,1]:k.solid(Vector3(s*5.14,5.74,edge*1.79),Vector3(1.11,2.16,1.69))
		k.b(Vector3(s*5.12,7.02,0),Vector3(1.31,0.2,5.5),"191e20","steel")
		k.b(Vector3(s*5.12,7.18,-1.1),Vector3(0.21,0.45,0.21),"ff6937","glow","round")
		k.b(Vector3(s*5.12,7.0,-1.32),Vector3(1.03,0.19,0.17),"fffad5","glow")
		lamps.append(k.lamp(Vector3(s*4.5,6.52,-3.2),"fff0c2",2.7,14))
		var flood=SpotLight3D.new()
		g.add_child(flood)
		flood.position=k.frame*Vector3(5.1*s,7,-2.7)
		flood.look_at(k.frame*Vector3(-1.3*s,0,-18))
		flood.light_color=Color("ffe0ad")
		flood.light_energy=1.0
		flood.spot_range=38.0
		flood.spot_angle=27
		flood.spot_attenuation=1.68
		flood.spot_angle_attenuation=.9
		flood.distance_fade_enabled=true
		flood.distance_fade_begin=50
		flood.distance_fade_length=20
		floods.append(flood)
		# Two staircases lead from the boulevard to the firing platform.
		for a in 24:
			var h = (a+1)*0.2
			k.b(Vector3(3.36*s,h*0.5,12.04-a*0.4),Vector3(2.12,h,0.41),"bdb9ac","wall")
			k.b(Vector3(3.36*s,h,12.198-a*0.4),Vector3(2.12,0.034,0.084),"db9b43")
		k.solid(Vector3(3.36*s,2.24,7.38),Vector3(2.12,0.35,10.75),null,Vector3(0.463648,0,0))
		k.b(Vector3(s*4.4,3.28,7.4),Vector3(0.08,0.102,10.75),"bd8444","steel","box",Vector3(0.463648,0,0))
		for a in 6:k.b(Vector3(4.4*s,0.89+a*0.8,11.6-a*1.6),Vector3(.065,1.04,.065),"484a46","steel")
		k.b(Vector3(1.91*s,1.35,3.72),Vector3(.23,2.7,.23),"494746","steel")
		k.b(Vector3(1.91*s,2.75,3.72),Vector3(.18,.21,.18),"7cfdee","lit")
		k.b(Vector3(s*8,1.58,2.45),Vector3(2.94,2.34,0.1),"1c393c")
		k.label3("0%d"%(i+1),Vector3(s*8,1.62,2.52),1.82,"ffe5a1")
		k.b(Vector3(s*3.05,5.01,-2.3),Vector3(3,0.42,0.33),"726d60","wall")
		for n in 3:
			k.b(Vector3(s*(2.05+n*.92),5.34,-2.31),Vector3(0.92,0.31,0.46),"807353","base","ball")
	k.b(Vector3(0,4.49,0),Vector3(10,0.62,5.2),"878677","wall")
	k.solid(Vector3(0,4.49,0),Vector3(9.1,0.62,5.2))
	k.b(Vector3(0,3.64,2.5),Vector3(7.94,1.28,0.26),"243737","steel")
	k.label3(TITLES[i],Vector3(0,3.64,2.646),0.85)
	k.label3("↑",Vector3(0,3.66,2.66)+Vector3(3.25,0,0),.68,"ffac45")
	k.b(Vector3(0,4.81,-2.57),Vector3(3.22,0.13,0.13),"c59c45")
	beacons.append(k.lamp(Vector3(0,3.29,3.5),"79dacc",2.7,8))
	var gate = StaticBody3D.new()
	g.add_child(gate)
	gate.transform = k.frame
	k.solid(Vector3(0,1.64,0),Vector3(9.1,3.26,.53),gate)
	var iron = k.uniform("364046",.65)
	k.part(gate,Vector3(0,1.68,0),Vector3(9.12,3.36,.46),iron)
	for x in 23:
		k.part(gate,Vector3(x*.4-4.4,1.63,0),Vector3(.155,3.2,.52),"4d554f")
	for a in [0.23,2.78]:
		k.part(gate,Vector3(0,a,0),Vector3(9,.38,.6),iron)
		for j in 18:
			k.part(gate,Vector3(j*.5-4.24,a,0),Vector3(.27,.37,.61),"d9a338","box",Vector3(0,0,-.36))
	g.gates.append(gate)

func outer(i):
	var f = DIR[i]
	var t = DIR[(i+1)%4]
	var yaw = -i*PI/2
	k.at(f*80,yaw)
	k.b(Vector3(0,-.042,-47),Vector3(23,.08,93),"97a2a7","tar")
	for s in [-1,1]:
		k.b(Vector3(.19*s,.018,-46),Vector3(.115,.015,89),"e0a43a")
		for j in 19:
			k.b(Vector3(4.5*s,.019,-4.3*j-6),Vector3(.128,.019,2.3),"c3bfb3")
		for j in 9:
			var d = j*9+7.5
			k.b(Vector3(11.65*s,0.1,-d),Vector3(.32,.35,8.95),"a09f92","wall")
			if j%2==0:streetlamp(Vector3(11.7*s,0,-d),-s)
			for a in 5:
				var p = Vector3(s*rng.randf_range(8.5,14.6),.07,-d-rng.randf_range(0.0,6.0))
				k.b(p,Vector3(rng.randf_range(.12,.53),rng.randf_range(.12,.37),.46),"786b59","wall","box",Vector3(.15,rng.randf()*3,.22))
		for j in 5:
			var p = Vector3(8.9*s,0,-11-j*14-rng.randf()*5)
			k.model("concrete_road_barrier_02" if j%2==0 else "concrete_road_barrier",p,PI*.5+.1*s,Vector3(1.44,1,1.1),94)
			k.model("weed_plant_02",p+Vector3(.29,0,-1.22),1.2,Vector3.ONE*2.5,43)
			if j%2==0:k.model("trashbag",p+Vector3(.66,0,.45),.85,Vector3.ONE*1.25,58)
		for j in 8:
			var oil=Vector3(s*rng.randf_range(1.8,10.6),-.004,-rng.randf_range(4,44))
			for a in 6:
				var rad=rng.randf_range(.26,1.18)
				var loc=oil+Vector3(rng.randf_range(-.4,.4),0,rng.randf_range(-.7,.7))
				if a<2:k.b(loc+Vector3.UP*(.016+a*.001),Vector3(rad*1.69,.002,rad*2.35),"273234","puddle")
		for j in 22:
			k.b(Vector3(s*rng.randf_range(1,9),.026,-rng.randf_range(3,48)),Vector3(.23,.009,.27),["7c7561","ae9f7b","635344"].pick_random(),"base","box",Vector3(0,rng.randf()*4,0))
		for a in 4:
			k.at(f*(91+(s+1)*3+a*17+rng.randf_range(-2.4,2.4))+t*s*(11.8+rng.randf()),yaw+(-PI if s<0 else 0.0)+s*rng.randf_range(.12,1.34))
			car(["64574a","525857","884a38","898675"][a],a==(1 if s<0 else 0),true)
		for j in 5:
			var p = f*(100+j*20)+t*(23+rng.randf()*5)*s
			k.at(p,yaw-PI/2*s)
			building(18,15,rng.randi_range(2,7),true)
			if j%2==1:tree(Vector3(-5,0,10),true)
		k.at(f*80,yaw)
		for j in 13:
			var x = s*rng.randf_range(56 if i==0 and s==-1 else 41,93)
			var z = -rng.randf_range(18,113)
			var h = rng.randf_range(22,87)
			var floor_count=ceili(h/23.0)
			for j2 in floor_count:
				var high=h/floor_count
				k.b(Vector3(x,(j2+.5)*high,z),Vector3(17,high,17),"b1aea6" if j2>0 else "858488",["front1","front2","front7"][(j+s+3)%3])
				k.b(Vector3(x,j2*high+.23,z),Vector3(17.21,.48,17.21),"7e7568","wall")
			for sx in [-1,1]:
				for sz in [-1,1]:k.b(Vector3(x+8.38*sx,h*.5,z+8.38*sz),Vector3(.61,h,.61),"87817b","wall")
			k.b(Vector3(x,2.58,z),Vector3(17.62,5.15,17.62),"81796f","brick")
			k.solid(Vector3(x,h*.5,z),Vector3(17,h,17))
			k.b(Vector3(x,h+1,z),Vector3(10,2.8,8),"62645f")
		for a in range(1,4):
			k.solid(Vector3(s*(7+a*17),19+a*2,-112),Vector3(16,38+a*4,15))
			k.b(Vector3(s*(7+a*17),19+a*2,-112),Vector3(16,38+a*4,15),"a4a7aa","front"+str([2,1,7,10][a]))
			for u in 5:k.b(Vector3(s*(7+a*17),u*7.6+4,-104.47),Vector3(16.1,.23,.4),"6b6a62","wall")
	# Truss carrying evacuation signage over the abandoned highway.
	k.at(f*80,yaw)
	for s in [-1,1]:
		k.b(Vector3(s*10,3.7,-39),Vector3(.35,7.4,.35),"64594d","rust","round")
	for h in [5.55,7.54]:k.b(Vector3(0,h,-39),Vector3(20.5,.14,.24),"554f46","rust")
	k.b(Vector3(-1.1,6.5,-38.78),Vector3(12,2.53,.19),"244746")
	k.label3("隔 离 区    ▲    禁 止 通 行",Vector3(-1.1,6.87,-38.65),.83,"e2d9b6")
	k.label3("Q U A R A N T I N E      /      S E C T O R   0%d"%(i+1),Vector3(-1.1,5.99,-38.65),.41,"edd8ad")
	k.b(Vector3(6.5,6.46,-38.72),Vector3(2.55,2.55,.13),"913020")
	k.label3("×",Vector3(6.5,6.51,-38.6),2.1,"ffeace")
	k.flush()

func building(w,d,floors,ruin=false):
	var h = 3.45*floors+1.1
	var style = rng.randi_range(0,3)
	var typ = ["brick","tiles","stucco","wall"][style]
	var tint = ["c39176","c8c3af","ded3bb","a9a99e"][style]
	if ruin:tint = ["9a796c","a59f8e","a39b86","8d897c"][style]
	k.b(Vector3(0,h/2,0),Vector3(w,h,d),tint,typ)
	k.solid(Vector3(0,h/2,0),Vector3(w,h,d))
	k.b(Vector3(0,h+.13,0),Vector3(w+.46,.28,d+.46),"494944","wall")
	k.b(Vector3(.6,h+.94,-1.8),Vector3(w*.47,1.83,d*.46),tint,"wall")
	if floors>4:
		k.b(Vector3(1,h+4,0),Vector3(.1,6.45,.12),"453c38","steel")
		k.b(Vector3(1,h+7.25,0),Vector3(.15,.18,.15),"ff4526","glow")
	var old = k.frame
	for a in 4:
		k.frame = old*Transform3D(Basis(Vector3.UP,PI*.5*a),Vector3.ZERO)
		var width = w if a%2==0 else d
		var z = (d if a%2==0 else w)/2
		var count = int(width/3.1)
		if ruin or (style!=0 and style!=2):
			var tile="front"+str([1,2,4,7,10][posmod(floors+style+a,5)])
			k.b(Vector3(0,h*.5+2,z+.028),Vector3(width-.58,h-4.17,.091),"bebbb4" if ruin else "e1e0d9",tile)
			if a%2==0 and floors>=4:
				k.model("modular_fire_escape",Vector3(-width*.2,6.9,z+.88),0,Vector3(.9,1.0,1.0),78)
			for level in range(1,floors):
				k.b(Vector3(0,level*3.45+.5,z+.14),Vector3(width,.14,.27),"817d77","wall")
				if level<4:k.model("exterior_aircon_unit",Vector3(width*.31,level*3.45+1.35,z+.29),0,Vector3.ONE*.78,64)
			k.b(Vector3(-width*.43,h*.5,z+.21),Vector3(.13,h,.13),"625e53","rust","pipe")
		for j in range(1,floors if not ruin and style in [0,2] else 1):
			var y = j*3.45+1.93
			if style in [1,3]:k.b(Vector3(0,y-1.33,z),Vector3(width,.19,.37),"555a59")
			for b in count:
				var x = (b-(count-1)*.5)*(width/count)
				var ww = min(2.61,width/count-.48) if style!=0 else 1.68
				var lit = rng.randf()<.14 and not ruin
				var color = ["192227","28363b","35444a","1e282b"][rng.randi()%4]
				if lit:color = ["92734c","b2925e","c8a776"][rng.randi()%3]
				k.b(Vector3(x,y,z+.034),Vector3(ww+.17,2.09,.17),"413e38","steel")
				k.b(Vector3(x,y,z+.135),Vector3(ww,1.96,.043),color if lit else "aab5bd","lit" if lit else ("front1" if (b+j)%3==0 else "front2"))
				k.b(Vector3(x,y,z+.17),Vector3(.071,1.98,.094),"4b4d49","steel")
				k.b(Vector3(x,y+.36,z+.17),Vector3(ww,.056,.076),"454541","steel")
				k.b(Vector3(x,y-1.01,z+.095),Vector3(ww+.18,.119,.34),"62635b","wall")
				if rng.randf()<.16:
					k.model("exterior_aircon_unit",Vector3(x+.53,y-1.34,z+.24),0,Vector3.ONE*.83,71)
		if not ruin and style in [0,2] and a%2==1 and floors>3:k.model("modular_fire_escape",Vector3(-width*.19,6.95,z+.77),0,Vector3(.93,1,.95),85)
		if a==0 or (ruin and a==1):
			k.model("rollershutter_door",Vector3(-1,0,z+.175),0,Vector3(1.63,1.17,1),65)
		k.b(Vector3(0,1.48,z+.041),Vector3(width-.6,2.96,.11),"5d686a","front7")
		k.b(Vector3(0,.29,z+.162),Vector3(width,.55,.26),"787369","brick")
		k.b(Vector3(0,2.18,z+.152),Vector3(width,.078,.154),"434242","steel")
		k.b(Vector3(-width*.46,h*.5,z+.12),Vector3(.09,h,.09),"6b6056","rust","pipe")
		if a in [1,3]:k.model("power_box_01",Vector3(width*.38,.05,z+.25),0,Vector3.ONE*1.39,58)
		for a2 in count+1:k.b(Vector3((a2-count*.5)*(width-.7)/count,1.5,z+.1),Vector3(.22,3,.24),"504f4b","wall")
		k.b(Vector3(0,3.51,z+.21),Vector3(width+.08,1.25,.56),["24474a","712f25","2d3945","4c4a38"][style])
		k.b(Vector3(0,2.84,z+.4),Vector3(width+.05,.15,1.18),"434440","steel")
		if not ruin and a in [0,2]:
			k.label3(STORES[rng.randi()%STORES.size()],Vector3(0,3.53,z+.51),.79,"ffe2ae")
			k.b(Vector3(0,2.72,z+.79),Vector3(width*.6,.062,.08),"ffca88","glow")
		if ruin:
			for j in 3:k.b(Vector3(-1.2+j*1.4,1.45,z+.28),Vector3(.23,3.82,.13),"927354","wood","box",Vector3(0,0,.47))
	k.frame = old

func block(c,n):
	k.at(c)
	k.b(Vector3(0,.025,0),Vector3(26,.071,26),"cec7b6","walk")
	for s in [-1,1]:
		k.b(Vector3(s*13,.052,0),Vector3(.18,.12,26),"bdbbb1","wall")
		k.b(Vector3(0,.052,s*13),Vector3(26,.12,.18),"bdbbb1","wall")
	streetlamp(Vector3(-12.5,0,11),-1)
	k.model("fire_hydrant",Vector3(-11.86,.07,9.6),0,Vector3.ONE,48)
	k.model("trashbag",Vector3(-11.24,.08,-2.47),1.5,Vector3.ONE*1.32,39)
	k.model("weed_plant_02",Vector3(11.31,.07,2.67),-1.57,Vector3.ONE*2.85,37)
	streetlamp(Vector3(12.5,0,-11),1)
	if n in [5,10,3,12]:
		for p in [Vector3(-6,0,7),Vector3(7,0,7),Vector3(6,0,-5),Vector3(-8,0,-6)]:
			tree(p)
			k.b(p+Vector3(0,.21,0),Vector3(3.5,.46,3.5),"918873","wall")
		for s in [-1,1]:
			k.b(Vector3(s*5,.48,.2),Vector3(3,.12,.8),"ac7b4b","wood")
			k.b(Vector3(s*5,.82,-.17),Vector3(3,.78,.095),"795a3e","wood")
			for j in [-1,1]:k.b(Vector3(s*5+j,.25,.23),Vector3(.19,.5,.51),"23272a")
	else:
		building(rng.randf_range(17,20.4),rng.randf_range(17,20),rng.randi_range(3,8))
		tree(Vector3(-11.8,0,-4))
		tree(Vector3(11.7,0,4))
	k.at(c+Vector3(-14.6,0,rng.randf_range(-8.1,7.9)),rng.randf_range(-.07,.07))
	car(["505b60","72382f","a69f8e","344244"][n%4],false,true)
	k.at(c)
	var p = Vector3(-11*sign(c.x),0,-11*sign(c.z))
	g.supply(c+p,n%4)
	if n in [5,6,9,10]:
		var l = Vector3(11*sign(c.x),0,-11*sign(c.z))
		k.b(l+Vector3(0,1.33,0),Vector3(.18,2.66,.18),"515249","steel")
		k.b(l+Vector3(0,2.91,0),Vector3(4,.87,.15),"193e3f")
		k.label3(["","公 园","商 业 街","住 宅 区","医 疗 站"][[5,6,9,10].find(n)+1],l+Vector3(0,2.91,.086),.48)

func tree(p,dry=false):
	var scale_v=rng.randf_range(.94,1.72)
	k.model("tree_small_02",p,rng.randf()*TAU,Vector3.ONE*scale_v,98.0)
	if not dry:k.solid(p+Vector3(0,2,0),Vector3(.42,4,.42))
	k.model("shrub_02",p+Vector3(-.25,0,.22),rng.randf()*TAU,Vector3.ONE*.46,40.0)

func streetlamp(p,s):
	k.b(p+Vector3(0,3.16,0),Vector3(.145,6.32,.145),"424544","steel","pipe")
	k.b(p+Vector3(.9*s,6.44,0),Vector3(2.03,.092,.12),"4b504c","steel","box",Vector3(0,0,.16*s))
	k.b(p+Vector3(1.94*s,6.61,0),Vector3(1.02,.19,.45),"383c3a","steel")
	k.b(p+Vector3(1.97*s,6.505,0),Vector3(.9,.037,.4),"ffdd99","glow")
	lamps.append(k.lamp(p+Vector3(2*s,6.18,0),"ffc278",2.5,11.5))

func car(_c,burn,collide):
	if burn or not collide:
		k.model("burnt_car",Vector3(-.06,.09,.13),0,Vector3.ONE,105)
		k.model("old_tyre",Vector3(1.32,.25,-1.65),.32,Vector3.ONE,52).rotate_object_local(Vector3.RIGHT,1.18)
	else:
		k.model("covered_car",Vector3.ZERO,0,Vector3.ONE,91)
	if collide:k.solid(Vector3(0,.68,0),Vector3(1.87,1.42,4.32))
	if burn:g.fire_at(k.frame*Vector3(0,.66,1.35))

func square():
	k.at()
	k.b(Vector3(0,.008,0),Vector3(13,.065,13),"827f78","walk")
	k.b(Vector3(0,1.56,0),Vector3(6.2,3.12,6.2),"515c57","rust")
	k.b(Vector3(0,3.22,0),Vector3(7.24,.35,7.24),"363c3e","steel")
	k.solid(Vector3(0,1.62,0),Vector3(6.32,3.24,6.32))
	for i in 4:
		k.at(Vector3.ZERO,-i*PI/2)
		k.b(Vector3(0,2.59,3.12),Vector3(5.86,.79,.16),"203031")
		k.b(Vector3(0,1.11,3.13),Vector3(2.05,2.19,.13),"2e393b","steel")
		k.b(Vector3(0,2.18,3.23),Vector3(2.1,.056,.13),"65ffe1","lit")
		k.label3("指 挥 中 心     +     HQ",Vector3(0,2.6,3.22),.44,"b3ffe1")
		k.lamp(Vector3(0,2.54,3.63),"88ffdb",2.5,6)
		for j in 3:k.b(Vector3(2-j,7.8,1.91),Vector3(.095,12,.095),"41494c","steel")
	k.b(Vector3(0,10,0),Vector3(.34,14,.34),"b5bbb1","steel","round")
	for j in 6:k.b(Vector3(0,5+j*1.8,0),Vector3(4.31,.12,4.31),"743d2d","steel")
	k.b(Vector3(0,17.34,0),Vector3(.33,.74,.33),"ff3820","glow","round")
	k.b(Vector3(0,5.59,0),Vector3(2.21,4.47,2.21),"425253","rust")
	k.b(Vector3(0,7.9,0),Vector3(1.83,.28,1.83),"68ffd3","lit")

func dust():
	wind = GPUParticles3D.new()
	wind.amount = 560
	wind.lifetime = 6.0
	wind.preprocess = 4
	wind.visibility_aabb = AABB(Vector3.ONE*-35,Vector3.ONE*70)
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20,8,20)
	pm.gravity = Vector3(.15,-.24,.1)
	pm.direction = Vector3(1,-.25,0)
	pm.initial_velocity_min = .6
	pm.initial_velocity_max = 1.5
	pm.scale_min = .3
	pm.scale_max = 1
	wind.process_material = pm
	var m = QuadMesh.new()
	m.size = Vector2(.029,.038)
	m.material = k.uniform("f5d69280",0,.65,0,true)
	wind.draw_pass_1 = m
	g.add_child(wind)

func wet_road():
	var mat=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
varying vec2 local;
varying vec2 world;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
void vertex() {
	local=VERTEX.xz;
	world=(MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment() {
	vec3 c=texture(asphalt,world*.19).rgb;
	float v=texture(asphalt,world*.035).r;
	float r=length(local+vec2(.047*sin(world.y*7.4),.039*sin(world.x*10.1)));
	float edge=smoothstep(.25,.476,r+.06*sin(world.x*9.0+world.y*6.7));
	float mask=clamp(.96-edge*1.7-c.r*1.7+v*.21,0.,1.);
	ALBEDO=c*vec3(.11,.105,.09);
	NORMAL_MAP=texture(bump,world*.19).rgb;
	NORMAL_MAP_DEPTH=.33;
	ROUGHNESS=mix(.16,.79,edge);
	SPECULAR=.31;
	ALPHA=mask*.77;
}
"""
	mat.shader=shader
	mat.set_shader_parameter("asphalt",k.mats.tar.albedo_texture)
	mat.set_shader_parameter("bump",k.mats.tar.normal_texture)
	k.mats.puddle=mat
