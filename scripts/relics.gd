extends RefCounted

# Two persistent side stories beyond the wall. Local coordinates are relative to each discovery pillar.
const SPOTS=[Vector3(0,130,-1805),Vector3(1700,215,-1460)]
const SITES=["北境裂谷","长夜墓地"]
const SHRINES=[Vector3(13.5,0,-4),Vector3(-13.5,0,-4),Vector3(0,0,-16)]
const WARDS=[Vector3(-14,0,9),Vector3(14,0,9),Vector3(0,0,-14)]
const VAULT=[Vector3(0,0,-28.3),Vector3(0,0,-28.3)]
const ALTAR=["东    /    晨星","西    /    落日","北    /    霜海"]
const RESOURCE="res://assets/bastion/"
const SHARED="res://assets/north/"
const LIGHT=[Color("6edcfa"),Color("e2abff")]
var g
var root
var k
var rng=RandomNumberGenerator.new()
var bank={}
var pillars=[]
var gates=[]
var drawers=[]
var wards=[]
var lamps=[]
var time=0.0
var phase=0
var mask=0
var purified=[false,false]
var prizes=[false,false]
var sector=-1
var local=Vector3.ZERO
var action=""
var text=""
var new_wave=0
var pending=[]
var mists=[]
var cooldown=0.0
var fight=false

func _init(game,parent,kit,winter_tree=null):
	g=game
	rng.seed=419876
	root=Node3D.new()
	root.name="NorthernRuins"
	parent.add_child(root)
	k=preload("res://scripts/kit.gd").new(root)
	k.mats=kit.mats
	k.meshes=kit.meshes
	_crystal_mesh()
	_cliff_material()
	for i in 2:
		k.at(SPOTS[i])
		if i==0:_rift()
		else:_tombs()
		_vault(i)
		_weathering(i,winter_tree)
		var before=root.get_child_count()
		k.flush()
		k.region+=1
		for n in range(before,root.get_child_count()):
			var m=root.get_child(n)
			if m is MultiMeshInstance3D:
				m.visibility_range_end=843
				m.visibility_range_end_margin=23
	_refresh(true)

func _prop(n,p,yaw,scale,limit=135):
	var dir=SHARED if n in ["boulder_01","dead_tree_trunk","large_castle_door","wooden_axe_02"] else RESOURCE
	if not bank.has(n):bank[n]=load(dir+n+".glb")
	var item=bank[n].instantiate()
	root.add_child(item)
	item.transform=k.frame*Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale if scale is Vector3 else Vector3.ONE*scale),p)
	for m in item.find_children("*","MeshInstance3D",true,false):
		m.visibility_range_end=limit
		m.visibility_range_end_margin=6
		if n=="boulder_01":m.material_override=k.mats.ruin_cliff
	return item

func _light(p,col,power,r):
	var light=k.lamp(p,col,power,r)
	light.distance_fade_begin=75
	light.distance_fade_length=25
	lamps.append([light,power,rng.randf()*6.28])
	return light

func _crystal_mesh():
	# Hexagonal quartz with a broken tip and a wedge-shaped basal fracture.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings=[]
	for level in 4:
		var vertices=[]
		for i in 6:
			var q=i*PI/3
			var rad=[.31,.48,.41,.006][level]
			var pos=Vector3(cos(q)*rad,[-.03,.19,.77,1.0][level],sin(q)*rad)
			if level==2:pos.y+=sin(i*2.31)*.067
			if level==3:pos+=Vector3(.059,-.011,-.081)
			vertices.append(pos)
		rings.append(vertices)
	for j in 3:
		for i in 6:
			var a=rings[j][i]
			var b=rings[j][(i+1)%6]
			var c=rings[j+1][i]
			var d=rings[j+1][(i+1)%6]
			var normal=(c-a).cross(b-a).normalized()
			for v in [a,b,c,b,d,c]:
				st.set_normal(normal)
				st.set_uv(Vector2(v.x,v.y))
				st.add_vertex(v)
	k.meshes.geode=st.commit()
	for idx in 2:
		var m=ShaderMaterial.new()
		var shader=Shader.new()
		shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 color: source_color;
uniform sampler2D rock: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain: hint_normal,filter_linear_mipmap,repeat_enable;
varying float seed;
varying vec3 crystal;
void vertex(){
	seed=MODEL_MATRIX[3].x*.81+MODEL_MATRIX[3].z*.47;
	crystal=VERTEX;
}
void fragment(){
	vec2 coords=vec2(crystal.z*.66+crystal.x,crystal.y*1.3+crystal.x*.49)+vec2(seed,-seed)*.13;
	float glaze=pow(1.-abs(dot(NORMAL,VIEW)),2.6);
	float heart=smoothstep(.05,.48,crystal.y)*(1.-smoothstep(.48,.93,crystal.y));
	float facets=.22+.78*abs(NORMAL.x);
	float ridge=texture(rock,coords*.53).r;
	float line=abs(sin(11.*crystal.y+3.7*crystal.x+seed+ridge*6.9));
	float scar=1.-smoothstep(.012,.063,line);
	vec3 frost=texture(grain,coords*1.74).rgb;
	float mantle=smoothstep(.32,.87,crystal.y+ridge-.14);
	float shell=texture(rock,coords*.78+VIEW.xy*.048).g;
	ALBEDO=mix(color*facets*mix(.03,.36,crystal.y),vec3(.27,.46,.54),shell*.57);
	ROUGHNESS=.23+ridge*.24;
	SPECULAR=.74;
	METALLIC=.26;
	NORMAL_MAP=frost;
	NORMAL_MAP_DEPTH=.25;
	float vein=(glaze*.39+heart*.13+scar*.24+shell*.39)*(.82+.18*sin(TIME*2.6+seed));
	EMISSION=color*vein*(.44+mantle);
}
"""
		m.shader=shader
		m.set_shader_parameter("color",Color("39ccf0" if idx==0 else "bc77fb"))
		m.set_shader_parameter("rock",load(SHARED+"rock_face_03_Diffuse.jpg"))
		m.set_shader_parameter("grain",load(SHARED+"snow_02_nor_gl.jpg"))
		k.mats["geode"+str(idx)]=m
	var unlit=k.mats.geode0.duplicate()
	unlit.set_shader_parameter("color",Color("58677b"))
	k.mats.geode2=unlit

func _gems(p,h,idx,count=6,solid=true):
	for i in count:
		var angle=TAU*i/float(count)
		var axis=Vector3(sin(angle),0,cos(angle))
		var radius=0.0 if i==0 else rng.randf_range(.075,.203)*h
		var lean=rng.randf_range(.03,.11) if i==0 else rng.randf_range(.31,.77)
		var y=h if i==0 else h*rng.randf_range(.29,.71)
		var w=y*rng.randf_range(.16,.36)
		k.b(p+axis*radius,Vector3(w,y,w),"ffffff","geode"+str(idx),"geode",Vector3(cos(angle)*lean,angle*.5,-sin(angle)*lean))
	if h>1.7 and solid:k.solid(p+Vector3.UP*.35*h,Vector3(.28*h,.7*h,.28*h))
	if h>=3.9:_light(p+Vector3.UP*h*.48,LIGHT[idx],3.16,6.4)

func _column(p,h,r,idx):
	var stone="b0b3b6" if idx==0 else "8d8383"
	k.b(p+Vector3.UP*h*.5,Vector3(r*1.73,h,r*1.73),stone,"rock","oct")
	k.b(p+Vector3.UP*.38,Vector3(r*2.18,.85,r*2.18),"848689","mortar","oct")
	k.b(p+Vector3.UP*.84,Vector3(r*2.22,.117,r*2.22),"b9c2c7","snow","oct")
	for f in [.19,.79,.95]:
		k.b(p+Vector3.UP*h*f,Vector3(r*1.89,.31,r*1.89),"767b86","mortar","oct")
		k.b(p+Vector3.UP*(h*f+.16),Vector3(r*1.96,.073,r*1.96),"665748","rust","oct")
	k.b(p+Vector3.UP*h,Vector3(r*2.34,.4,r*2.34),"797577","mortar")
	k.b(p+Vector3.UP*(h+.22),Vector3(r*2.41,.097,r*2.41),"d7dee4","snow")
	k.solid(p+Vector3.UP*(h*.5),Vector3(r*1.53,h,r*1.53))

func _arch(p,r,w,depth,color):
	# Individual voussoirs form a true open arch with daylight between the pillars.
	var n=17
	for j in n:
		var a=PI*(j+.5)/n
		var size=w*(1.13 if j==8 else 1.)
		var pos=p+Vector3(cos(a)*r,sin(a)*r,0)
		k.b(pos,Vector3(size,PI*r/n+.065,depth if j!=8 else depth*1.21),color,"rock","box",Vector3(0,0,a))
		if j>1 and j<n-2:
			k.b(pos+Vector3(cos(a),sin(a),0)*(w+.065)*.5,Vector3(.082,PI*(r+.43)/n+.08,depth+.09),"b3c4cf","snow","box",Vector3(0,0,a))
	k.solid(p+Vector3.UP*(r-.26),Vector3(r*1.57,.76,depth))

func _rift():
	for s in [-1,1]:
		for j in 7:
			var p=Vector3((24.5+sin(j*2.31)*3.62)*s,-.61,16.8-j*6.01)
			var h=rng.randf_range(5.73,11.3)
			_prop("boulder_01",p,rng.randf()*TAU,Vector3(5.25,h,4.57),360)
			k.solid(p+Vector3.UP*h*.32,Vector3(3.53,h*.56,3.63))
			_gems(p+Vector3(-1.12*s,.58,.81),h*.79,0,7)
		for j in 6:
			var p=Vector3(s*(6.67+1.37*cos(j)),0,16.2-j*6.4)
			var h=[7.26,3.72,1.92,6.28,3.18,5.74][j]
			_column(p,h,.94,0)
			if j%2==1:_gems(p+Vector3.UP*(h+.11),2.61,0,5,false)
			if j%2==0:_prop("kite_shield",p+Vector3(0,h*.51,.89),.07*s,1.26,98)
		_column(Vector3(7.26*s,0,-20),10.52,1.26,0)
		_prop("horse_statue_01",Vector3(7.26*s,10.79,-20),s*-1.22,15.8,343)
		for j in 4:
			var pos=Vector3(s*(11.4+2.3*j),-.24,14.93-1.2*j)
			_prop("boulder_01",pos,rng.randf()*TAU,Vector3(2.4,2.08,1.96),121)
			_gems(pos+Vector3(.45,.61,0),2.66,0,4)
		for j in 12:
			# Broken stone bridge portions hanging over a frost fissure.
			var p=Vector3(s*(3.31+j*.45),5.93+.07*j,-10.8+rng.randf_range(-.23,.23))
			k.b(p,Vector3(.65,.71,3.6),"7b8389","mortar","box",Vector3(0,.07*j,.22*s))
			k.b(p+Vector3.UP*.4,Vector3(.71,.065,3.64),"cedee8","snow","box",Vector3(0,.07*j,.22*s))
		_column(Vector3(s*6.76,0,-10.81),5.95,1.52,0)
		_gems(Vector3(s*4.5,0,-10.34),3.52,0,5)
		for j in 14:
			var p=Vector3(s*(17.72+sin(j*.43)*2.21),.022,18.4-j*3.16)
			var q=Vector3(s*(17.72+sin((j+1)*.43)*2.21),.018,18.4-(j+1)*3.16)
			_fracture(p,q,3,.19)
			if j%2==0:_gems(p,1.72,0,4,false)
	_arch(Vector3(0,5.61,-20),7.41,1.4,1.91,"98a1ab")
	for i in 3:
		var p=SHRINES[i]
		k.b(p+Vector3.UP*.43,Vector3(2.64,.91,2.64),"7f7b75","mortar","oct")
		k.b(p+Vector3.UP*.97,Vector3(2.1,.21,2.1),"947a56","rust","oct")
		k.solid(p+Vector3.UP*1.07,Vector3(1.47,2.19,1.47))
		var box=Node3D.new()
		root.add_child(box)
		box.position=k.frame*p
		var gem=k.part(box,Vector3(0,1.29,0),Vector3(.79,2.27,.79),k.mats.geode0,"geode")
		var ring=k.part(box,Vector3(0,1.18,0),Vector3(2.06,.081,2.06),k.uniform("71dffa",.47,.23,.7),"oct")
		var glint=_light(p+Vector3.UP*2.21,LIGHT[0],3.8,6.6)
		var r=.81 if i==1 else (-.81 if i==0 else 0.0)
		var face=Vector3(sin(r),0,cos(r))
		k.b(p+face*1.39+Vector3.UP*.8,Vector3(2.36,.47,.14),"213541","steel","box",Vector3(0,r,0))
		k.label3(ALTAR[i],p+face*1.49+Vector3.UP*.8,.244,"c6eff7",r)
		pillars.append([gem,ring,glint,box])
	k.b(Vector3(0,8.68,-19.19),Vector3(9.63,1.25,.26),"453c36","plank")
	k.label3("日 出 于 东     日 落 于 西     潮 归 于 北",Vector3(0,8.71,-19.01),.438,"deeed9")
	for s in [-1,1]:k.b(Vector3(s*3.93,10.16,-19.21),Vector3(.062,3.41,.081),"524238","steel")


func _tombs():
	# An outer cemetery facing a collapsed nave, with the three seals guarding the crypt.
	for s in [-1,1]:
		for j in 5:
			var p=Vector3(s*(22.6+sin(j*1.92)*2.7),-.43,18-j*8.73)
			_prop("boulder_01",p,rng.randf()*TAU,Vector3(4.54,3.71,4.27),263)
			k.solid(p+Vector3.UP*1.37,Vector3(4.15,2.94,3.46))
			if j%2==0:_prop("dead_tree_trunk",p+Vector3(-2.14*s,.5,1.71),j*2.14,1.32,173)
			_gems(p+Vector3(-1.72*s,.35,.12),rng.randf_range(2.78,5.39),1)
		for row in 7:
			for col in 3:
				var p=Vector3((8.95+col*4.12+rng.randf_range(-.67,.64))*s,0,18.41-row*5.57)
				if p.distance_to(WARDS[0])<3.77 or p.distance_to(WARDS[1])<3.77:continue
				_grave(p,row*3+col)
		for j in 4:
			var p=Vector3(s*5.72,0,14.77-j*9)
			var h=[6.29,4.52,2.78,7.96][j]
			_column(p,h,1.04,1)
			if j%3==0:
				_prop("gothic_statue",p+Vector3.UP*(h+.26),-s*.71,1.27,204)
				_light(p+Vector3(0,h+1.07,1.49),Color("f5b370"),1.13,5.3)
			else:
				_gems(p+Vector3.UP*(h+.16),1.95,1,5,false)
		_column(Vector3(s*5.72,0,-20),8.86,1.39,1)
		k.b(Vector3(s*5.72,11.55,-20),Vector3(3.02,5.14,3.02),"4c4a54","slate","steeple")
		k.b(Vector3(s*5.72,13.83,-20),Vector3(.66,1.18,.66),"929496","rust","cap")
		k.b(Vector3(s*5.72,14.51,-20),Vector3(.34,.34,.34),"d3a45c","steel","ball")
		for j in 3:
			var p=Vector3(9.62*s,0,-20-j*4.8)
			_column(p,[3.61,5.12,4.1][j],1.21,1)
			_gems(p+Vector3.UP*[3.61,5.12,4.1][j],3.52,1,5,false)
		_prop("gothic_statue",Vector3(s*3.96,0,-19.32),-s*.41,2.47,192)
		k.solid(Vector3(s*3.96,1.57,-19.32),Vector3(1.8,3.76,2.15))
	_arch(Vector3(0,5.84,14.77),5.73,.95,1.37,"978d83")
	_arch(Vector3(0,6.19,-12.23),5.72,1.13,1.74,"978d83")
	_arch(Vector3(0,6.38,-20),5.74,1.42,2.04,"84776f")
	for i in WARDS.size():
		var p=WARDS[i]
		k.b(p+Vector3.UP*.19,Vector3(2.51,.48,2.51),"64646e","mortar","oct")
		k.solid(p+Vector3.UP*.19,Vector3(1.97,.52,1.97))
		_prop("stone_fire_pit",p+Vector3.UP*.429,0,1.32,126)
		var bound=Node3D.new()
		root.add_child(bound)
		bound.position=k.frame*p
		k.part(bound,Vector3(0,.64,0),Vector3(1.24,1.97,1.21),k.mats.geode1,"geode")
		for j in 7:
			var a=j*TAU/7
			var h=rng.randf_range(.38,.62)
			k.part(bound,Vector3(cos(a)*.66,.54,sin(a)*.66),Vector3(.24,h,.24),k.mats.geode1,"geode",Vector3(.51*sin(a),0,-.51*cos(a)))
		var glow=_light(p+Vector3.UP*1.76,LIGHT[1],6.86,8.1)
		wards.append([bound,glow])
	k.b(Vector3(0,7.85,-19.16),Vector3(6.48,1.11,.26),"4d3834","plank")
	k.label3("三 盏 冥 灯       一 枕 长 夜",Vector3(0,7.91,-18.96),.416,"eed7bf")
	for s in [-1,1]:k.b(Vector3(s*2.63,9.7,-19.19),Vector3(.078,3.26,.075),"5a4841","rust")

func _grave(p,num):
	var tilt=rng.randf_range(-.21,.21)
	var h=rng.randf_range(1.05,1.67)
	var stone=["9c8d8b","838084","999292","aba8a4"][num%4]
	k.b(p+Vector3.UP*.21,Vector3(1.43,.53,2.96),stone,"rock")
	k.b(p+Vector3.UP*.53,Vector3(1.59,.21,3.04),"66646c","mortar")
	k.b(p+Vector3.UP*.661,Vector3(1.59,.097,3.08),"cac9cf","snow")
	k.solid(p+Vector3.UP*.42,Vector3(1.41,.83,2.94))
	var head=p+Vector3(0,.59,-1.13)
	var u=Vector3(-sin(tilt),cos(tilt),0)
	k.b(head+u*.47*h,Vector3(.81,h,.34),"938f8c","mortar","box",Vector3(0,0,tilt))
	k.b(head+u*.97*h,Vector3(.79,.56,.35),"85858b","mortar","oct",Vector3(PI*.5,0,tilt))
	k.b(head+u*.98*h+Vector3.BACK*.286,Vector3(.41,.065,.41),"807267","rust","round",Vector3(PI*.5,0,0))
	k.b(head+u*.31*h+Vector3.BACK*.19,Vector3(.61,.35,.079),"51473f","rust","box",Vector3(0,0,tilt))
	k.solid(head+Vector3.UP*.51*h,Vector3(.71,h,.46))
	if num%6==1:
		_prop("vintage_oil_lamp",p+Vector3(0,.711,.775),num*.15,1.32,66)
		_light(p+Vector3(.2,1.19,.81),Color("f7a34e"),1.63,3.4)
	elif num%5==3:_gems(p+Vector3(.27,.654,.69),.89,1,4,false)

func _vault(idx):
	var c="8d9199" if idx==0 else "847c78"
	for s in [-1,1]:
		for j in 3:
			var p=Vector3(s*5.52,3.37,-22.12-j*4.17)
			k.b(p,Vector3(1.28,7.32,4.29),c,"rock")
			k.solid(p,Vector3(1.27,7.24,4.3))
			_column(p+Vector3(-s*.93,-3.37,-.28),6.81,.92,idx)
		k.b(Vector3(s*3.67,3.54,-20),Vector3(3.76,7.21,1.47),c,"rock")
		k.solid(Vector3(s*3.67,3.54,-20),Vector3(3.77,7.21,1.47))
		k.b(Vector3(s*1.81,2.32,-19.83),Vector3(.36,4.74,1.96),"817971","mortar")
		k.b(Vector3(s*1.62,2.32,-19.79),Vector3(.112,4.72,1.96),"84634f","rust")
		for y in [1,2.3,3.6]:k.b(Vector3(s*1.79,y,-19.81),Vector3(.5,.31,2.0),"725847","rust")
		_light(Vector3(s*2.3,2.71,-18.2),LIGHT[idx],1.81,5.35)
		for j in 3:
			var p=Vector3(s*2.87,0,-23.45-j*3.56)
			_prop("stone_fire_pit",p,1.13*j,1.14,77)
			_gems(p+Vector3.UP*.146,1.53,idx,6,false)
			if j!=1:_light(p+Vector3.UP*1.41,LIGHT[idx],1.94,6.31)
		_prop("gothic_statue",Vector3(1.95*s,.08,-31.14),-s*.37,1.8,103)
		k.solid(Vector3(s*1.95,1.5,-31.23),Vector3(1.24,2.97,1.4))
	for row in 12:
		for col in 5:
			var p=Vector3((col-2)*1.144,.009,-19.2-row*1.063)
			k.b(p,Vector3(1.136,.042,1.059),"b2ab96","pave")
	for j in 6:
		var p=Vector3(0,7.0,-20.52-j*2.24)
		k.b(p,Vector3(12.93,.98,2.29),c,"mortar")
		k.b(p+Vector3.UP*.541,Vector3(13.03,.136,2.31),"c9d6e2","snow")
		k.b(p+Vector3.DOWN*.48,Vector3(9.84,.51,.55),"796450","plank")
		if j%2==0:
			_arch(p+Vector3.DOWN*4.53,4.61,.74,1.17,c)
	k.solid(Vector3(0,7,-26),Vector3(12.93,1.13,13.32))
	k.b(Vector3(0,3.52,-32.68),Vector3(11.72,7.19,1.12),c,"rock")
	k.solid(Vector3(0,3.52,-32.68),Vector3(11.72,7.19,1.12))
	k.b(Vector3(0,5.88,-20.12),Vector3(4.1,2.81,1.32),c,"rock")
	k.solid(Vector3(0,5.88,-20.12),Vector3(4.13,2.85,1.53))
	var door=AnimatableBody3D.new()
	door.sync_to_physics=false
	root.add_child(door)
	door.position=k.frame*Vector3(0,0,-20)
	k.solid(Vector3(0,2.21,0),Vector3(3.36,4.58,.26),door)
	for j in 11:
		var x=(j-5)*.311
		k.part(door,Vector3(x,2.39,0),Vector3(.108,4.61,.14),k.mats.rust,"oct")
		k.part(door,Vector3(x,.18,0),Vector3(.195,.4,.179),k.mats.rust,"fang")
		for y in [.6,2.1,3.53]:
			k.part(door,Vector3(x,y,.139),Vector3(.133,.13,.102),"966b4d","ball")
	for y in [.6,2.1,3.53,4.26]:
		k.part(door,Vector3(0,y,.06),Vector3(3.52,.153,.12),k.mats.plank)
	var marks=[]
	for j in 3:
		var p=Vector3((j-1)*.93,2.21,.27)
		k.part(door,p,Vector3(.65,.114,.65),"7d644f","oct",Vector3(PI*.5,0,0))
		marks.append(k.part(door,p+Vector3.BACK*.091,Vector3(.467,.074,.467),k.mats["geode"+str(idx)],"oct",Vector3(PI*.5,0,0)))
	gates.append([door,marks])
	var p=VAULT[idx]
	k.b(p+Vector3.UP*.23,Vector3(2.74,.54,2.22),c,"mortar")
	k.b(p+Vector3.UP*.51,Vector3(2.85,.13,2.31),"86674c","rust")
	k.solid(p+Vector3.UP*.6,Vector3(2.58,1.36,2.13))
	_prop("treasure_chest",p+Vector3.UP*.582,0,1.59,88)
	_light(p+Vector3(0,3.21,.96),Color("f6b86b"),6.12,8.4)
	var prize=_prop("ornate_medieval_dagger" if idx==0 else "ornate_medieval_mace",p+Vector3.UP*2.02,0,2.45 if idx==0 else 1.58,96)
	var glow=_light(p+Vector3.UP*1.97,LIGHT[idx],2.41,4.6)
	drawers.append([prize,glow])


func _refresh(immediate=false):
	for i in 3:
		var awake=i<phase
		var out=(mask&(1<<i))!=0
		var stone=pillars[i]
		stone[0].material_override=k.mats.geode0 if awake else k.mats.geode2
		stone[1].visible=awake
		stone[2].visible=awake
		wards[i][0].visible=not out
		wards[i][1].visible=not out
		gates[0][1][i].visible=awake
		gates[1][1][i].visible=not out
	for i in 2:
		drawers[i][0].visible=not prizes[i]
		drawers[i][1].visible=not prizes[i]
		if immediate:gates[i][0].position.y=SPOTS[i].y+(4.64 if purified[i] else 0.0)

func save_state():
	return {"order":phase,"seals":mask,"clear":purified.duplicate(),"taken":prizes.duplicate()}

func load_state(data):
	phase=clampi(int(data.get("order",0)),0,3)
	mask=clampi(int(data.get("seals",0)),0,7)
	for i in 2:
		prizes[i]=bool(data.get("taken",[false,false])[i])
		purified[i]=prizes[i] or bool(data.get("clear",[false,false])[i])
	if purified[0]:phase=3
	if purified[1]:mask=7
	_refresh(true)

func reset(b):
	# The seals and vault meshes are persistent scenery. Only the spawned guardians are disposable.
	for z in b.targets.duplicate():
		if z.get("ward",false):
			b.targets.erase(z)
		elif z.get("revenant",false):
			if is_instance_valid(z.node):z.node.queue_free()
			b.targets.erase(z)
	pending.clear()
	for mist in mists:mist.emitting=false
	fight=false
	new_wave=0
	sector=-1
	action=""
	text=""
	_refresh(true)

func _enter(b,which):
	sector=which
	mists[which].emitting=true
	local=g.player.position-SPOTS[sector]
	if purified[sector]:return
	if sector==1:
		for i in 3:
			if mask&(1<<i):continue
			var seal={"ward":true,"node":wards[i][0],"index":i,"pos":SPOTS[1]+WARDS[i]+Vector3.UP*.54,"hp":76.0,"max":76.0,"height":2.16,"type":0,"stage":0}
			b.targets.append(seal)
		if mask==7:_attack(b)
	elif phase==3:_attack(b)

func _attack(b):
	if sector<0:return
	if not fight:g.sound("roar",-5,.69,SPOTS[sector]+Vector3(0,.8,-10))
	fight=true
	if sector==0:
		pending.append_array([1,0,0,1,0,2,0])
		g.warning("三座祭坛已燃    /    霜卫苏醒")
	elif mask==7:
		pending.append_array([1,1,0,2,0])
		g.warning("最后一盏冥灯已灭    /    墓主苏醒")
	else:
		pending.append_array([0,1,0])
		g.notice("冥灯碎裂，有东西从坟墓里爬出来了",3.6)
	cooldown=.48

func _spawn(b,kind):
	g.swarm.spawn(0,kind,93,rng.randf()*TAU)
	var z=g.swarm.live.pop_back()
	var spot=_spawn_pos()
	z.pos=SPOTS[sector]+spot
	z.node.position=z.pos
	z.revenant=true
	z.stage=0
	z.hp=[103.,84.,514.][kind]
	z.max=z.hp
	z.speed=[2.72,4.13,1.86][kind]*rng.randf_range(.94,1.08)
	z.attack=1.24
	z.blocked=0.0
	z.facing=rng.randi_range(0,1)*2-1.0
	z.birth=.74
	if kind==2:
		z.height*=1.24
		z.mesh.scale*=1.24
	b._frost(z)
	b.targets.append(z)
	g.sparks(z.pos+Vector3.UP*.43,"b9eafd" if sector==0 else "c288ec",9)
	new_wave+=1

func _spawn_pos():
	# The burial aisle is kept clear of collision geometry and the travel pillars.
	var slots=[Vector3(-3.1,0,12.6),Vector3(3.4,0,-7),Vector3(3.12,0,3.4),Vector3(-3.11,0,-10.53),Vector3(-3.41,0,6.12),Vector3(.05,0,-6),Vector3(2.74,0,13.53)]
	for i in slots.size():
		var p=slots[(new_wave+i)%slots.size()]
		if p.distance_to(local)>6.5 and p.distance_to(local)<33.6:return p
	return Vector3(2,0,-8)

func _guardian(z,dt,b):
	z.hit=maxf(0,z.hit-dt)
	z.attack=maxf(0,z.attack-dt)
	z.stun=maxf(0,z.stun-dt)
	if z.birth>0:
		z.birth=maxf(0,z.birth-dt)
		z.mesh.position.y=-z.birth*z.height*.81
		z.mesh.rotation.x=-z.birth*.89
		return
	var offset=g.player.position-z.pos
	var face=Vector3(offset.x,0,offset.z).normalized()
	var dist=offset.length()
	var speed=z.speed*dt if not g.cheats[4] and z.stun<=0 else 0.0
	var touching=dist<(2.01 if z.type==2 else 1.57)
	var attack=touching and absf(offset.y)<1.46 and g.ray(z.pos+Vector3.UP*1.12,offset.normalized(),dist).is_empty()
	if attack:
		if z.attack<=0 and speed>0:
			g.wound([11,8,25][z.type])
			z.attack=[1.34,.94,1.76][z.type]
			g.sound("roar",-12,.98 if z.type!=2 else .64,z.pos)
	elif speed>0:
		var aim=face
		var p=z.pos+Vector3.UP*.79
		var drift=Vector3.ZERO
		for other in b.targets:
			if other==z or other.get("ward",false):continue
			var diff=z.pos-other.pos
			if diff.length_squared()<1.33:drift+=diff.normalized()*.47
		aim=(aim+drift).normalized()
		var wall=g.ray(p,aim,speed+.51)
		if wall:
			z.blocked+=dt
			var tangent=aim.slide(wall.normal).normalized()
			if tangent.length_squared()<.12 or tangent.dot(aim)<.16:tangent=wall.normal.cross(Vector3.UP)*z.facing
			aim=(tangent+wall.normal*.13).normalized()
			if not g.ray(p,aim,speed+.39).is_empty():aim=Vector3.ZERO
		else:z.blocked=maxf(0,z.blocked-2*dt)
		if z.blocked>3.21:
			# With no route around the ruined pillars, dissolve into frost and reform in the nave.
			g.sparks(z.pos+Vector3.UP*.89,"96d1f8",6)
			z.pos=SPOTS[sector]+_spawn_pos()
			new_wave+=1
			z.blocked=0
			z.birth=.58
			g.sparks(z.pos+Vector3.UP*.61,"96d1f8",6)
		else:
			var next=z.pos+aim*speed
			if next.distance_to(SPOTS[sector])<37.56:z.pos=next
	if z.anim:
		if z.hitting!=attack:
			z.hitting=attack
			z.anim.play("Zombie Attack" if attack else "Zombie Reach",.14)
		z.anim.speed_scale=[1.55,2.21,1.41][z.type] if speed>0 else 0.0
	z.node.position=z.pos
	z.mesh.rotation.x=-z.hit*1.22
	z.node.rotation.y=lerp_angle(z.node.rotation.y,atan2(face.x,face.z),minf(1,dt*8.6))

func shatter(z,damage,b):
	if sector!=1 or z.hp<=0 or mask&(1<<z.index):return
	z.hp=maxf(0,z.hp-(9999 if g.cheats[3] else damage))
	g.sparks(z.pos+Vector3.UP*1.16,"c48aff",18 if z.hp==0 else 5)
	g.hit_timer=.12
	g.critical=false
	g.kill_mark=false
	if z.hp>0:
		g.sound("metal",-7,1.41,z.pos)
		return
	mask|=1<<z.index
	b.targets.erase(z)
	g.sound("break",-3,1.29,z.pos)
	_refresh()
	_attack(b)
	_prompt()

func _prompt():
	action=""
	text=""
	if sector<0 or prizes[sector]:return
	if purified[sector]:
		if local.distance_to(VAULT[sector])<3.57:
			action="take"
			text="领取霜刃    /    炮队装填提速" if sector==0 else "领取夜锤    /    额外燃油"
	elif sector==0 and phase<3:
		for i in 3:
			if local.distance_to(SHRINES[i])<3.36 and i>=phase:
				action="light"+str(i)
				text="点亮祭坛     "+ALTAR[i]
				break
	elif sector==1 and mask!=7:
		for i in 3:
			if local.distance_to(WARDS[i])<2.89 and not mask&(1<<i):
				action="break"+str(i)
				text="击碎冥灯    /    也可远距离射击"
				break

func interact(b):
	if sector<0:return false
	local=g.player.position-SPOTS[sector]
	_prompt()
	if action=="":return false
	if action=="take":
		_claim(b)
	elif action.begins_with("light"):
		var index=int(action.right(1))
		if index==phase:
			phase+=1
			g.sparks(SPOTS[0]+SHRINES[index]+Vector3.UP*2.13,"97eaff",15)
			g.sound("rank",-5,.69+index*.28)
			if phase==3:_attack(b)
			else:g.notice("第 %d 座祭坛燃起    冰门上亮起一道刻痕"%phase)
		else:
			phase=0
			g.sound("metal",-4,.51)
			g.notice("祭坛熄灭。石门上写着，日出于东，日落于西，潮归于北。",4.8)
	elif action.begins_with("break"):
		var index=int(action.right(1))
		for z in b.targets.duplicate():
			if z.get("ward",false) and z.index==index:
				shatter(z,999,b)
				break
	_refresh()
	_prompt()
	return true

func _claim(b):
	if not purified[sector] or prizes[sector]:return
	prizes[sector]=true
	_refresh()
	g.scrap+=120
	g.skill_pts+=1
	g.kits+=1
	g.ammo[0]+=90
	g.ammo[1]+=20
	g.ammo[2]+=24
	if g.ammo.size()>3:g.ammo[3]+=60
	g.points(135)
	g.sparks(SPOTS[sector]+VAULT[sector]+Vector3.UP*1.47,"ffda81",22)
	g.sound("rank")
	g.warning("霜刃铭文    /    城头火炮装填缩短 2.3 秒" if sector==0 else "夜锤铭文    /    每次守望多一罐燃油")
	g.notice("秘藏入手    +120 零件    +1 技能点    +1 医疗包    弹药补给",5.05)
	if g.has_method("save"):g.save()

func _purge(b):
	fight=false
	if sector==0 and phase==3 or sector==1 and mask==7:
		purified[sector]=true
		b._play("chain",-5,.82)
		g.sparks(SPOTS[sector]+Vector3(0,1.81,-19.43),"ace6ff",21)
		g.notice("守卫被消灭。北侧铁门已升起，进入地宫领取秘藏。",4.65)
		if g.has_method("save"):g.save()
	else:g.notice("这一批已经清除。继续寻找紫色冥灯。",2.8)

func step(dt,b):
	var a=g.player.position.distance_squared_to(SPOTS[0])
	var c=g.player.position.distance_squared_to(SPOTS[1])
	var foot=b._on_foot()
	var here=-1
	if foot and not b.active and g.health>0:
		if a<65*65:here=0
		elif c<65*65:here=1
	if here!=sector:
		if sector>=0:reset(b)
		if here>=0:_enter(b,here)
	if sector<0:return
	local=g.player.position-SPOTS[sector]
	time+=dt
	var door=gates[sector][0]
	door.position.y=move_toward(door.position.y,SPOTS[sector].y+(4.64 if purified[sector] else 0.),dt*2.14)
	for lamp in lamps:
		if lamp[0].visible:lamp[0].light_energy=lamp[1]*(1+.095*sin(time*3.4+lamp[2]))
	for i in 3:
		var node=pillars[i][0] if sector==0 else wards[i][0]
		if not node.visible:continue
		node.rotation.y+=dt*(.49+i*.16)
		node.position.y=(1.26 if sector==0 else SPOTS[1].y)+.063*sin(time*2.67+i)
	if not prizes[sector]:
		var gift=drawers[sector][0]
		gift.rotation.y=time*1.72
		gift.position.y=SPOTS[sector].y+2.17+.161*cos(time*2.47)
	if fight:
		cooldown-=dt
		if cooldown<=0 and not pending.is_empty():
			_spawn(b,pending.pop_front())
			cooldown=.69
		var live=0
		for z in b.targets.duplicate():
			if not z.get("revenant",false):continue
			_guardian(z,dt,b)
			live+=1
		if live==0 and pending.is_empty():_purge(b)
	_prompt()

func draw(ui,b):
	if sector<0:return
	var x=35
	var y=122
	var accent=LIGHT[sector]
	var status=""
	var detail=""
	var count=""
	if prizes[sector]:
		count="已领取"
		status="霜刃    炮队装填缩短 2.3 秒" if sector==0 else "夜锤    每次守望多一罐燃油"
		detail="铭文已永久刻在烬岭长垣"
	elif purified[sector]:
		count="守卫已清除"
		status="穿过北侧铁门，靠近秘藏宝箱"
		detail="宝箱    %.0f 米"%local.distance_to(VAULT[sector])
	elif sector==0:
		count="祭坛   %d / 3"%phase
		status="按碑文顺序点亮三座祭坛"
		detail="日出于东    ·    日落于西    ·    潮归于北"
	else:
		count="冥灯   %d / 3"%int((mask&1)+((mask>>1)&1)+((mask>>2)&1))
		status="击碎散落在墓地的三盏冥灯"
		detail="寻找东西两侧和北门前的紫色晶体"
	if fight:
		var left=pending.size()
		for z in b.targets:
			if z.get("revenant",false):left+=1
		status="消灭苏醒的守卫    × %d"%left
		detail="留意从地面爬起的墓主和奔跑者"
	ui.box(x,y,357,113,Color("07151ee2"))
	ui.box(x,y,3,113,accent)
	ui.txt(SITES[sector],x+17,y+31,21,ui.WHITE)
	ui.txt(count,x+338,y+30,16,accent,ui.cn,2)
	ui.txt(status,x+17,y+65,17,ui.AMBER if fight else ui.WHITE)
	ui.txt(detail,x+17,y+93,16,Color("b7c8cf"))
	if text!="" and not g.ads:
		var title="E     "+text
		var width=ui.cn.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+36
		var h_y=592 if g.reload_time>0 else 537
		ui.box(800-width*.5,h_y,width,36,ui.BG)
		ui.txt(title,800,h_y+24,17,ui.GREEN,ui.cn,1)

func _cliff_material():
	var cliff=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
uniform sampler2D cliff: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D powder: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 axis=pow(abs(n),vec3(6.));
	axis/=max(.001,dot(axis,vec3(1.)));
	vec3 stone=texture(cliff,p.zy*.166).rgb*axis.x+texture(cliff,p.xz*.166).rgb*axis.y+texture(cliff,p.xy*.166).rgb*axis.z;
	vec2 uv=(p.xz+p.y*vec2(.29,.33))*.17;
	vec3 snow=texture(powder,uv).rgb;
	float mask=smoothstep(.09,.67,n.y+snow.r*.32-stone.r*.41);
	float grey=dot(stone,vec3(.24,.6,.16));
	vec3 base=mix(stone,vec3(grey),.59);
	ALBEDO=mix(base*vec3(.27,.45,.57),snow*vec3(.64,.79,.91),mask);
	ROUGHNESS=.88;
	SPECULAR=.16;
	NORMAL_MAP=texture(detail,uv*1.46).rgb;
	NORMAL_MAP_DEPTH=.38;
}
"""
	cliff.shader=shader
	cliff.set_shader_parameter("cliff",load(SHARED+"cliff_side_Diffuse.jpg"))
	cliff.set_shader_parameter("powder",load(SHARED+"snow_02_Diffuse.jpg"))
	cliff.set_shader_parameter("detail",load(SHARED+"snow_02_nor_gl.jpg"))
	k.mats.ruin_cliff=cliff
	var source=load(SHARED+"boulder_01.glb").instantiate()
	var m=source.find_children("*","MeshInstance3D",true,false)[0]
	k.meshes.ruin_rock=m.mesh
	source.free()

func _fracture(a,b,depth,w):
	var v=b-a
	if depth>0:
		var off=Vector3(v.z,0,-v.x).normalized()*rng.randf_range(-.24,.24)*v.length()
		var mid=a.lerp(b,.5)+off
		_fracture(a,mid,depth-1,w*rng.randf_range(.82,1.14))
		_fracture(mid,b,depth-1,w*rng.randf_range(.82,1.14))
		if depth>1 and rng.randf()<.65:_fracture(mid,mid+off*1.74+v*.35,depth-1,w*.46)
	else:
		var center=(a+b)*.5
		var rot=Vector3(0,atan2(v.x,v.z),0)
		k.b(center,Vector3(w,.012,v.length()+w*.38),"25435b","ice","box",rot)
		k.b(center+Vector3.UP*.008,Vector3(w*.11,.008,v.length()+w*.31),"3f8596","lit","box",rot)

func _weathering(idx,winter_tree):
	# Fragments of the processional road remain beneath the accumulated snow.
	for j in 16:
		for m in range(-2,3):
			var p=Vector3(m*.72+rng.randf_range(-.18,.18),-.061,17.7-j*2.3+rng.randf_range(-.17,.17))
			if p.length()<2.57 or p.distance_to(Vector3(0,0,10))<2.53 or rng.randf()<.4:continue
			k.b(p,Vector3(rng.randf_range(.53,.83),.14,rng.randf_range(.86,1.96)),"afa7a1","pave","box",Vector3(.021,.12*sin(j+m),.025))
	for s in [-1,1]:
		for j in 36:
			var p=Vector3(s*rng.randf_range(4.24,22.76),-.064,rng.randf_range(-23.2,24.3))
			var w=rng.randf_range(.18,.68)
			if j%4==1:w*=1.68
			k.b(p,Vector3(w,rng.randf_range(.17,.56)*w,w*.85),"a9adad","ruin_cliff","ruin_rock",Vector3(.08,rng.randf()*TAU,.08))
			if j%5==0:
				k.b(p+Vector3.UP*.11,Vector3(w*.68,w*.46,w*.94),"918989","mortar","box",Vector3(rng.randf_range(-.16,.14),rng.randf()*PI,.22))
		for j in 13:
			var p=Vector3(s*(28.13+rng.randf_range(-1.07,1.08)),rng.randf_range(-.61,-.28),19.3-j*3.22)
			var h=rng.randf_range(6.29,14.35) if idx==0 else rng.randf_range(1.2,4.6)
			k.b(p,Vector3(4.23,h,4.61),"ffffff","ruin_cliff","ruin_rock",Vector3(.09,rng.randf()*TAU,.11*s))
			k.solid(p+Vector3.UP*(h*.35),Vector3(3.6,h*.63,3.81))
		for j in 6:
			var p=Vector3(s*(19.8-j*1.72),-.18,-26.3-rng.randf_range(-2.3,2.68))
			var h=rng.randf_range(2.36,7.5)
			k.b(p,Vector3(4.26,h,4.29),"ffffff","ruin_cliff","ruin_rock",Vector3(.09,rng.randf()*TAU,-.1*s))
			k.solid(p+Vector3.UP*(h*.35),Vector3(3.61,h*.61,3.52))
		if idx==1:
			for j in 5:_broken_fence(Vector3(s*20.37,0,14.-j*6.11),j)
		var p=Vector3(s*10.32,.13,19.41)
		k.b(p,Vector3(1.57,4.29,1.57),"9f9a92","rock","oct",Vector3(1.64,.38*s,.29))
		_prop("dead_tree_trunk",p+Vector3(.41,.21,-.62),s*1.27,1.39,93)
	if winter_tree:
		var patch=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=winter_tree
		mm.instance_count=24 if idx==1 else 11
		for i in mm.instance_count:
			var z=rng.randf_range(-23.88,23.88)
			var x=(30.72 if idx==0 else 26.31)+rng.randf_range(-1.75,1.3)
			var p=Vector3((1 if i%2==0 else -1)*x,-.24,z)
			var scale=rng.randf_range(.43,1.03)
			var b=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(scale,scale*rng.randf_range(.87,1.29),scale))
			mm.set_instance_transform(i,Transform3D(b,p))
			k.solid(p+Vector3.UP*2.93,Vector3(.46,6.17,.46))
		patch.multimesh=mm
		root.add_child(patch)
		patch.position=SPOTS[idx]
		patch.visibility_range_end=465
		patch.visibility_range_end_margin=15
	_mist(idx)

func _broken_fence(p,no):
	k.b(p+Vector3.UP*.28,Vector3(.81,.84,5.74),"807e7c","rock")
	k.b(p+Vector3.UP*.716,Vector3(.85,.082,5.81),"d5d3d4","snow")
	k.solid(p+Vector3.UP*.34,Vector3(.57,.74,5.74))
	for j in 23:
		var h=rng.randf_range(.71,1.39)
		var point=p+Vector3(0,0,j*.24-2.72)
		k.b(point+Vector3.UP*(.74+h*.5),Vector3(.046,h,.046),"554c4c","rust","oct")
		if j%4==1:k.b(point+Vector3.UP*(.74+h),Vector3(.136,.27,.136),"5f5145","rust","cone")
	k.b(p+Vector3.UP*1.28,Vector3(.076,.083,5.48),"574744","rust")
	if no%2==1:_column(p+Vector3.BACK*2.42,2.36,.72,1)

func _mist(idx):
	var mist=GPUParticles3D.new()
	mist.amount=48
	mist.lifetime=7.14
	mist.preprocess=5.
	mist.visibility_aabb=AABB(Vector3(-41,-5,-38),Vector3(82,16,80))
	mist.cast_shadow=0
	mist.local_coords=true
	var proc=ParticleProcessMaterial.new()
	proc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents=Vector3(18,.28,18)
	proc.direction=Vector3(.94,.03,.22)
	proc.spread=8
	proc.gravity=Vector3(.07,.001,0)
	proc.initial_velocity_min=.74
	proc.initial_velocity_max=1.58
	proc.scale_min=.84
	proc.scale_max=2.31
	var fade=Gradient.new()
	fade.set_color(0,Color(1,1,1,0))
	fade.set_color(1,Color(1,1,1,0))
	fade.add_point(.47,Color.WHITE)
	var ramp=GradientTexture1D.new()
	ramp.gradient=fade
	proc.color_ramp=ramp
	mist.process_material=proc
	var quad=QuadMesh.new()
	quad.size=Vector2(5.18,.93)
	var low=k.uniform("bbe9fb32" if idx==0 else "ddc6ff2a",0,.95,0,true)
	low.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
	low.vertex_color_use_as_albedo=true
	low.albedo_texture=g.smoke_tex
	quad.material=low
	mist.draw_pass_1=quad
	root.add_child(mist)
	mist.position=SPOTS[idx]+Vector3(-4,.35,.1)
	mist.emitting=false
	mists.append(mist)
