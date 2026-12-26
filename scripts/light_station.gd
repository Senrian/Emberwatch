extends RefCounted
const Isles = preload("res://scripts/light_isles.gd")
const INK = "314348"
const BONE = "fff0ce"
const PINE = "a47b52"
const BULBS = ["ff8744", "5cebd4", "acbcff"]

var w
var k
var rotors = []
var panels = []
var rng = RandomNumberGenerator.new()

func _init(world):
	w = world
	k = w.places.k
	rng.seed = 171113
	for i in Isles.CENTRES.size():
		var origin = Isles.shore(i)
		k.region = Isles.FIRST+i
		w.places.dock(origin, Isles.BERTHS[Isles.FIRST+i].z-origin.z)
		k.at(origin)
		tower(i)
		k.at(origin+Vector3(0,0,8))
		station(i)
		k.at(origin)
		coast(i)
		var first_batch = w.root.get_child_count()
		k.flush()
		for n in range(first_batch,w.root.get_child_count()):
			var batch = w.root.get_child(n)
			batch.visibility_range_end = w.g.display.far_m
			batch.visibility_range_end_margin = Isles.RADII[i]

func rod(a,b,d,col=INK,mat="steel"):
	var axis = b-a
	var rotation = Quaternion(Vector3.UP,axis.normalized()).get_euler()
	k.b((a+b)*.5,Vector3(d,axis.length(),d),col,mat,"pipe",rotation)

func tower(i):
	var stripe = Isles.COLOURS[i]
	var h = [19.,25.,32.][i]
	var lamp = Vector3.UP*(h+2.25)
	# Tapered stone keep, or a four-legged steel daymark on the middle island.
	if i==1:
		for j in 4:
			var a = Vector3(3,0,3).rotated(Vector3.UP,j*PI*.5)
			var b = a.rotated(Vector3.UP,PI*.5)
			k.b(a,Vector3(1.5,1.8,1.5),"a2947b","block")
			rod(a,a*.54+Vector3.UP*h,.48,stripe)
			for level in 5:
				var y = level*h/5.
				var base = 1.-level*.092
				var x0 = a*base+Vector3.UP*y
				var x1 = b*base+Vector3.UP*y
				var x2 = a*(base-.092)+Vector3.UP*(y+h/5.)
				var x3 = b*(base-.092)+Vector3.UP*(y+h/5.)
				rod(x0,x3,.17,stripe)
				rod(x1,x2,.17,stripe)
				rod(x2,x3,.22,BONE)
		for side in [-1,1]:rod(Vector3(.34*side,0,0),Vector3(.34*side,h,0),.09)
		for step in 63: rod(Vector3(-.38,step*.4,0),Vector3(.38,step*.4,0),.066)
	else:
		for j in int(h):
			var r = lerpf(3.58,2.,j/h)
			var paint = stripe if j%9 in [3,4,5] else BONE
			k.b(Vector3.UP*(j+.48),Vector3(2*r,1.06,2*r),paint if j>2 else "ada999","stucco" if j>2 else "block","round")
			if j%4==2 and j>4:
				var ang = j*.54
				var face = Vector3(0,j+.4,r).rotated(Vector3.UP,ang)
				k.b(face,Vector3(.85,1.47,.18),INK,"steel","box",Vector3(0,ang,0))
				k.b(face+Vector3(0,0,.096).rotated(Vector3.UP,ang),Vector3(.59,1.22,.035),"ffcb77","glow","box",Vector3(0,ang,0))
		k.model("@large_castle_door",Vector3(0,0,3.52),0,Vector3.ONE*.94)
	for j in 6:
		k.solid(Vector3.UP*h*.5,Vector3(2.1,h,6.8),null,Vector3(0,PI*j/6.,0))
	# Alternating bands of galvanized steel below the watch gallery.
	for ring in [h-.62,h+.3]:
		k.b(Vector3.UP*ring,Vector3(5.64,.17,5.64),"896744","rust","round")
	k.b(Vector3.UP*h,Vector3(7.5,.51,7.5),INK,"steel","round")
	k.b(lamp+Vector3.UP*2.,Vector3(5,.38,5),INK,"steel","round")
	k.b(lamp+Vector3.UP*3.1,Vector3(4.8,2.1,4.8),stripe,"rust","cone")
	rod(lamp+Vector3.UP*4.,lamp+Vector3.UP*6.,.108)
	k.b(lamp+Vector3.UP*5.,Vector3(1.8,.09,.09),BONE,"steel")
	for j in 24:
		var v = Vector3.BACK.rotated(Vector3.UP,TAU*j/24.)
		var next = v.rotated(Vector3.UP,TAU/24.)
		rod(v*3.46+Vector3.UP*h,v*3.46+Vector3.UP*(h+1.34),.081)
		for y in [h+.7,h+1.34]:rod(v*3.46+Vector3.UP*y,next*3.46+Vector3.UP*y,.079)
		if j%2==0: rod(v*2.+Vector3.UP*h,v*2.+Vector3.UP*(h+4.3),.159)
		if j%3==0: rod(v*1.96+Vector3.UP*(h-1.5),v*3.41+Vector3.UP*h,.21)
	var pivot = Node3D.new()
	w.root.add_child(pivot)
	pivot.position = k.frame*lamp
	for j in range(-5,6):
		var diameter = 2.34-.016*j*j
		k.part(pivot,Vector3.UP*j*.25,Vector3(diameter,.22,diameter),k.uniform("fff4c5",0,.3,3.),"round")
	var spotlight = SpotLight3D.new()
	pivot.add_child(spotlight)
	spotlight.spot_angle = 8.
	spotlight.spot_range = 218.
	spotlight.light_color = Color("ffe7b1")
	spotlight.light_energy = 13
	spotlight.rotation.x = -.16
	var shaft = CylinderMesh.new()
	shaft.top_radius = .84
	shaft.bottom_radius = 15.
	shaft.height = 175.
	var beam = MeshInstance3D.new()
	beam.mesh = shaft
	beam.cast_shadow = 0
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never;
void fragment(){
	float rim=abs(dot(NORMAL,VIEW));
	ALBEDO=vec3(1.,.81,.52);
	ALPHA=.17*pow(1.-UV.y,2.)*smoothstep(.0,.48,rim);
}"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	beam.material_override = mat
	spotlight.add_child(beam)
	beam.rotation.x = PI*.5
	beam.position.z = -shaft.height*.5
	rotors.append(pivot)

func station(i):
	var paint = Isles.COLOURS[i]
	# Open weather shed with battens, a drip edge and a bench under the eaves.
	for j in 26:
		k.b(Vector3((j-12.5)*.24,1.59,-1.12),Vector3(.232,3.25,.14),PINE,"boards")
	k.solid(Vector3(0,1.6,-1.12),Vector3(6.3,3.25,.18))
	for s in [-1.,1.]:
		for z in [-1.,1.89]:
			k.b(Vector3(3*s,1.58,z),Vector3(.21,3.3,.21),INK,"boards")
			k.solid(Vector3(3*s,1.58,z),Vector3(.21,3.3,.21))
			rod(Vector3(3*s,2.2,z),Vector3(2*s,3.22,z),.16,PINE,"boards")
		var tilt = Vector3(-s*.39,0,0)
		k.b(Vector3(0,3.64,.45+s*1.12),Vector3(7.45,.17,2.48),paint,"rust","box",tilt)
		for j in range(-11,12):
			k.b(Vector3(j*.32,3.74,.45+s*1.12),Vector3(.052,.07,2.48),INK,"steel","box",tilt)
		k.b(Vector3(0,3.23,.45+s*2.26),Vector3(7.5,.19,.15),INK,"boards")
	k.b(Vector3(0,4.13,.45),Vector3(.19,7.54,.19),INK,"rust","pipe",Vector3(0,0,PI*.5))
	k.b(Vector3(0,2.91,1.98),Vector3(4.91,.68,.13),INK,"boards")
	k.label3("0%d    /    %s    ·    引航台"%[i+1,Isles.NAMES[i]],Vector3(0,2.91,2.062),.32)
	k.b(Vector3(0,.89,0),Vector3(5.1,.15,1.41),PINE,"boards")
	for x in [-2.28,-.83,.83,2.28]:
		k.b(Vector3(x,.45,0),Vector3(.13,.9,1.18),INK,"boards")
	k.solid(Vector3(0,.47,0),Vector3(5.13,1.,1.42))
	k.model("vintage_radio_transceiver",Vector3(-1.78,.97,-.17),.19,Vector3.ONE*1.21)
	k.model("+metal_toolbox",Vector3(1.93,.97,-.12),-.23,Vector3.ONE*.93)
	k.model("+binder_notebook",Vector3(1.26,.97,.28),.14,Vector3.ONE*.93)
	k.model("@wooden_military_crate",Vector3(-2.19,.01,1.45),-.14)
	k.model("+wooden_stool_01",Vector3(1.89,0,1.31),.31)
	k.b(Vector3(0,1.385,-.02),Vector3(2.12,.86,.64),INK,"steel")
	k.b(Vector3(0,1.38,.31),Vector3(2.,.74,.05),"bc9764","rust")
	# Recessed screws, vent slots and overlapping brass bezels.
	for sign_x in [-1.,1.]:
		for sign_y in [-1.,1.]:
			var screw = Vector3(.954*sign_x,1.38+.316*sign_y,.344)
			k.b(screw,Vector3(.041,.017,.041),"e5c399","steel","round",Vector3(PI*.5,0,0))
			k.b(screw+Vector3.BACK*.01,Vector3(.028,.006,.005),INK,"steel","box",Vector3(0,0,.55*sign_x*sign_y))
		for j in 9:
			k.b(Vector3(.311*sign_x,1.32+.04*j,.34),Vector3(.078,.018,.018),"171e20","steel")
		k.b(Vector3(sign_x*.91,1.376,.343),Vector3(.022,.51,.016),"947454","steel")
	var bulbs = []
	for j in 3:
		var p = Vector3((j-1)*.622,1.435,.37)
		k.b(p,Vector3(.486,.101,.486),INK,"steel","round",Vector3(PI*.5,0,0))
		k.b(p+Vector3.BACK*.053,Vector3(.445,.035,.445),"e0b170","steel","round",Vector3(PI*.5,0,0))
		k.b(p+Vector3.BACK*.075,Vector3(.378,.025,.378),"322920","steel","round",Vector3(PI*.5,0,0))
		var lens = k.part(w.root,k.frame*(p+Vector3.BACK*.104),Vector3(.341,.341,.186),INK,"ball")
		bulbs.append(lens)
		k.label3(str(j+1),p+Vector3(0,-.294,.042),.105)
		k.b(p+Vector3(0,.49,-.36),Vector3(.086,.31,.086),"d6b46f","steel","round")
	k.lamp(Vector3(0,2.46,1.62),"ffda94",3.8,5.4)
	k.b(Vector3(0,2.56,1.7),Vector3(1.18,.08,.16),"ffde99","glow")
	panels.append(bulbs)

func coast(i):
	var center = Isles.shore(i)
	var r = Isles.RADII[i]
	# Reuse the forest mesh library. Each species costs one batch per island.
	# The original shore scan is a 49 m patch, unsuitable for these narrow banks.
	var fields = {0:[], 2:[], 4:[], 5:[], 7:[], 8:[], 10:[]}
	for j in int(r*12.):
		var a = rng.randf_range(0.,TAU)
		var p = Vector3.BACK.rotated(Vector3.UP,a)*r*sqrt(rng.randf_range(.024,1.22))
		if (absf(p.x)<5. and p.z>0) or p.length()<7.:continue
		p.y = w.height(center.x+p.x,center.z+p.z)-center.y
		if p.y< -2.75:continue
		var scale = rng.randf_range(.68,1.51)
		var id = 10
		if p.y<-.5 or j%7==0:
			id = 4
			scale *= 1.46 if p.y<-.5 else .61
			p.y -= scale*.21
		elif j%13==0 and p.length()>13.:
			id = 0 if j%3 else 2
			if p.z>0 and absf(p.x)<11.:id = 10
			scale *= .49 if id!=10 else 2.8
			p.y -= .39 if id!=10 else .04
		elif j%11==0:
			id = 5
			scale *= .42
			p.y -= .23
		else:
			id = [10,10,7,8][j%4]
			if id==10:scale *= 2.5
			p.y -= .045
		fields[id].append(Transform3D(Basis(Vector3.UP,a*4.31).scaled(Vector3.ONE*scale),p))
	# Clumps at the sheltered edges of the approach, clear of the gangway.
	for side in [-1.,1.]:
		for j in 75:
			var p = Vector3(side*rng.randf_range(3.,9.),0,rng.randf_range(10.,r*.65))
			var a = rng.randf_range(0.,TAU)
			for stem in 4:
				var v = p+Vector3(.29*stem,0,0).rotated(Vector3.UP,a)
				v.y = w.height(center.x+v.x,center.z+v.z)-center.y-.043
				var scale = rng.randf_range(1.12,3.17)
				fields[10].append(Transform3D(Basis(Vector3.UP,a+.8*stem).scaled(Vector3.ONE*scale),v))
	for id in fields:
		var profile = w.g.display
		var limit = profile.far_m if id<3 else (profile.shore_rocks_m if id<=5 else profile.shore_grass_m)
		w.trees.draw_field(w.trees.meshes[id],fields[id],center,0,limit,id<7)
	for side in [-1.,1.]:
		for j in range(14,int(r*.62),6):
			var p = Vector3(2.44*side,0,j)
			k.b(p+Vector3.UP*.44,Vector3(.16,.89,.16),PINE,"boards","pipe")
			k.b(p+Vector3.UP*.85,Vector3(.18,.12,.18),"ffd786","glow","round")
			if j>14:rod(p+Vector3.UP*.7,p+Vector3.UP*.7+Vector3.FORWARD*6.,.044,"b39975","boards")

func light_panel(i, index):
	for j in 3:
		var lit = index==j+1 or index==-1
		var paint = "ffe597" if index==-1 else BULBS[j]
		panels[i][j].material_override = k.uniform(paint if lit else "283f49",.16,.24,3. if lit else 0.)
