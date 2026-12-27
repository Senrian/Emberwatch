extends "res://tools/east29_crops_writer.gd"
# Solid projecting rock strata in metres. A formation is made of several
# intersecting buttresses along a common strike, with smaller fallen slabs
# below the weathered face. The exposed side generally faces local +Z.
const PARTS=9
const DIM=28
const ROWS=24
const ANGLE=TAU/DIM
var macro=FastNoiseLite.new()
var grain=FastNoiseLite.new()
var seams=FastNoiseLite.new()
var worn=.0
var lean=Vector3.ZERO
var dip=.0
var family=0
var side_step=.0
var offsets=[]

func _initialize():
	for j in PARTS:
		rng.seed=193175+j*211
		macro.seed=j*197+17
		macro.frequency=.14
		macro.fractal_octaves=3
		grain.seed=j*337+127
		grain.frequency=.738
		grain.fractal_octaves=3
		seams.seed=j*93+23
		seams.frequency=.136
		seams.noise_type=FastNoiseLite.TYPE_CELLULAR
		seams.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
		seams.fractal_octaves=1
		reset()
		offsets.clear()
		family=j/3
		worn=[.61,.89,.32][family]
		dip=r(-.271,.317)
		side_step=r(1.97,4.67)
		lean=Vector3(r(-.29,.29),.0,r(-.277,-.023))
		make_ridge(j)
		var hull=ConcavePolygonShape3D.new()
		var faces=PackedVector3Array()
		for i in range(0,lods[1].size(),3):
			var a=v[lods[1][i]]
			var b=v[lods[1][i+1]]
			var d=v[lods[1][i+2]]
			if (b-a).cross(d-a).length_squared()<.000001:continue
			faces.append(a)
			faces.append(b)
			faces.append(d)
		hull.backface_collision=true
		hull.set_faces(faces)
		shape.set_meta("hull",hull)
		save("stratum_"+str(j),Vector3(.036,.109,.397))
		print("proxy ",faces.size()/3)
	print("Geology ",mass/1048576.," MiB")
	quit()

func make_ridge(j:int):
	var amount=[4,7,5,3,5,4,6,7,4][j]
	var half=[15.,19.,11.,19.,16.,13.,22.,17.,13.][j]
	var depth=[8.,9.,5.6,12.,10.,8.,10.,11.,6.3][j]
	var rise=[12.,18.,19.,13.,16.,14.,13.,22.,11.][j]
	var a=r(-.467,.469)
	var phase=r(-PI,PI)
	for i in amount:
		var t=(i+.5)/amount*2.-1.
		var x=t*half
		var z=depth*(.217*sin(t*4.216+phase)+.027+r(-.21,.19))
		var fall=maxf(.137,1.-.614*pow(absf(t-a),1.67))
		var width=r(1.18,1.73)*half/amount
		var top=r(.817,1.289)*rise*fall
		var out=r(.627,.917)*depth
		var turn=r(-.344,.269)
		rock(Vector3(x,.0,z),Vector3(width,top,out),turn)
		if rng.randf()<.73:
			var run=Vector3(x+r(-1.81,1.81),-top*.23,z+out*.87)
			rock(run,Vector3(width*.817,top*r(.251,.736),out*.467),turn+r(-.41,.33))
	# A broad foot fills the rear of vertical joints and ties the upper
	# shoulders to the ground even when a formation sits on a convex ridge.
	rock(Vector3(.0,-rise*.236,-depth*.229),Vector3(half*.967,rise*.637,depth*.91),.0)
	for i in offsets:
		normals(i)

func profile(css:float,ss:float,expo:float)->Vector2:
	return Vector2(signf(css)*pow(absf(css),expo),signf(ss)*pow(absf(ss),expo))

func rock(cen:Vector3,size:Vector3,spin:float):
	var idx=v.size()
	offsets.append(idx)
	var shoulder=r(.691,.891)
	var edge=r(.29,.559)+.173*worn
	var chip=r(.53,.79)
	var phase=r(.0,TAU)
	var turn=Basis(Y,spin)
	var falloff=minf(1.,minf(size.z,size.x)*.39)
	var inclination=lean+Vector3(r(-.107,.101),.0,r(-.093,.097))
	var shed=r(-.713,.016)
	for k in ROWS+1:
		var f=float(k)/ROWS
		var neck=1.-smoothstep(shoulder,1.,f)
		# The last rings roll over the upper shoulder. The first rings are
		# deliberately buried below the height field on the downhill side.
		var t=clampf(f/shoulder,.0,1.)
		var height=lerpf(-1.27,.769,1.-pow(1.-t,1.437))
		height+=.231*sqrt(maxf(.0,1.-neck*neck))
		if k==0:height=-1.617
		var radius=pow(neck,.693)*(.973-.163*height-.037*sin(f*5.293))
		var drift=inclination*(size.y*height*.739)
		for i in DIM+1:
			var angle=(i%DIM)*ANGLE
			var q1=profile(cos(angle),sin(angle),edge)
			var point=Vector3(q1.x*size.x*radius,size.y*height,q1.y*size.z*radius)
			var cuts=sin(angle*3.+phase+.514*f)+.286*sin(angle*8.-f*1.2)
			point*=Vector3(1.+.089*cuts,1.,1.+.132*cuts)
			point=turn*point+drift+cen
			point.y+=dip*(point.x-cen.x)*.67+shed*(point.z-cen.z)*.391
			var outward=Vector3(q1.x,.0,q1.y)
			var toward=(turn*outward).normalized()*neck+Y*(1.-neck)
			var large=macro.get_noise_3dv(point*Vector3(1.,.743,1.))
			var tiny=grain.get_noise_3dv(point)
			var seam=1.+seams.get_noise_3dv(point*Vector3(.74,1.47,.74))
			var groove=1.-smoothstep(.0,.137,seam)
			var shelf=(point.y-dip*point.x+point.z*.17+.357*large)/side_step
			var band=absf(fposmod(shelf,.999)-.47)
			var gap=1.-smoothstep(.043,.21,band)
			var loss=(.173+.297*chip)*groove+gap*(1.-.788*worn)*.476
			var relief=(large*.986+tiny*.31-loss)*falloff
			point+=toward*relief
			point.y+=large*.364+tiny*.099
			var shadow=clampf(.861+.173*height-.274*loss+large*.243,.11,1.)
			var tint=Color(shadow,clampf(seam,.0,1.),clampf(.41+.53*large,.0,1.))
			add(point,toward,Vector2(.0,f),tint,float(family)*.36)
	# The last portion of a cliff may overhang very steep ground.
	# Vertical skirts below the strata continue past the lowest sample.
	for i in DIM+1:
		v[idx+i]=v[idx+DIM+1+i]-Y*39.
	grid(idx,ROWS,DIM)

func normals(idx:int):
	var stride=DIM+1
	for k in ROWS+1:
		for i in DIM+1:
			var at=idx+k*stride+i
			if k==ROWS:
				n[at]=Y
				continue
			var row=idx+k*stride
			var across=v[row+(i+1)%DIM]-v[row+(i+DIM-1)%DIM]
			var high=v[at+stride]-v[at-stride if k>0 else at]
			var normal=high.cross(across).normalized()
			if normal.dot(n[at])<0.:normal=-normal
			n[at]=(normal+n[at]*.131).normalized()
