extends "res://tools/east29_crops_writer.gd"
# Eroded igneous ridges, a natural rock gate and a columnar tide shelf.
# Collision samples the same curved walls, including the gate soffit.
const LOD=Vector3(.097,.273,.631)
var geology=FastNoiseLite.new()

func _initialize():
	rng.seed=485579
	geology.seed=711
	geology.frequency=.213
	geology.fractal_octaves=4
	geology.fractal_lacunarity=2.36
	geology.fractal_gain=.549
	reset()
	arch()
	spire(Vector3(-19.,.0,2.),13.9,5.7,.71,.894,1)
	spire(Vector3(18.4,.0,-1.9),15.71,6.9,2.44,.77,2)
	finish("gate",1)
	reset()
	spire(Vector3.ZERO,26.4,7.82,.38,.77,0)
	spire(Vector3(-5.81,.0,1.14),16.37,4.17,2.59,.76,2)
	spire(Vector3(4.08,.0,-1.54),9.28,3.64,4.53,.95,3)
	finish("needle",1)
	reset()
	spire(Vector3(.0,.0,-1.398),12.87,9.3,.14,.69,3)
	spire(Vector3(-4.93,.0,2.51),8.41,5.13,2.17,.84,0)
	spire(Vector3(7.81,.0,1.41),5.19,4.13,4.33,.67,1)
	finish("crag",1)
	reset()
	organ()
	finish("organ",2)
	reset()
	ledge()
	finish("reef",1)
	print("Sea cliffs ",mass/1048576.," MiB")
	quit()

func finish(tag:String,level:int):
	var faces=PackedVector3Array()
	var row=lods[level]
	for k in range(0,row.size(),3):
		var a=v[row[k]]
		var b=v[row[k+1]]
		var p=v[row[k+2]]
		if maxf(a.y,maxf(b.y,p.y))< -12.:continue
		if (p-a).cross(b-a).length_squared()<.000001:continue
		faces.append(a)
		faces.append(b)
		faces.append(p)
	var hull=ConcavePolygonShape3D.new()
	hull.backface_collision=true
	hull.set_faces(faces)
	var status=ResourceSaver.save(hull,DIR+tag+"_hull.res",ResourceSaver.FLAG_COMPRESS)
	print("  contact ",faces.size()/3," faces ",status)
	save(tag,LOD)

func shell(rings:Array,middle:Array,tone:Color,feature:float):
	var index=v.size()
	var count=rings.size()
	var edges=rings[0].size()
	for k in count:
		var prev=rings[maxi(k-1,0)]
		var next=rings[mini(k+1,count-1)]
		var loop=rings[k]
		for j in edges+1:
			var point=loop[j%edges]
			var side=loop[(j+1)%edges]-loop[(j+edges-1)%edges]
			var forward=next[j%edges]-prev[j%edges]
			var surface=forward.cross(side).normalized()
			var away=point-middle[k]
			if surface.is_zero_approx():surface=Y
			elif surface.dot(away)<0.:surface=-surface
			var fleck=geology.get_noise_3dv(point*1.31+X*13.)
			var fracture=clampf(.91+fleck*.37,.58,1.24)
			# Continue the foot below the nearshore sounding, including
			# scaled-down companions beside the bigger stack.
			if point.y< -5.:point.y+=1.317*(point.y+5.)
			add(point,surface,Vector2(float(j)/edges,float(k)/(count-1)),tone*fracture,feature)
	grid(index,count-1,edges)

func rot(t:float)->Vector3:
	return Vector3(cos(t),sin(t),.0)

func bridge_axis(t:float)->Vector3:
	if t<.25:
		var u=t*4.
		return Vector3(-15.31-1.03*(1.-u),lerpf(-22.,5.1,u),.91*sin(3.13*u))
	if t>.75:
		var u=t*4.-3.
		return Vector3(15.83+1.31*u,lerpf(5.1,-22.,u),-.69*sin(3.13*u))
	var a=(t-.25)*TAU
	var q=Vector3(-15.57*cos(a)+.26,5.1+14.24*sin(a),.0)
	q.y+=.79*sin(2.*a)*sin(a)
	q.z=1.011*sin(3.*a)
	return q

func arch():
	var count=96
	var edges=64
	var rings=[]
	var middle=[]
	for k in count+1:
		var t=float(k)/count
		var center=bridge_axis(t)
		var axis=(bridge_axis(t+.002)-bridge_axis(t-.002)).normalized()
		var across=Z.cross(axis).normalized()
		var out=axis.cross(across).normalized()
		var rise=smoothstep(-1.9,19.21,center.y)
		var wash=1.-smoothstep(.0,2.71,absf(center.y-.21))
		var size=lerpf(7.21,4.41,rise)-.84*wash
		var width=lerpf(8.11,5.74,rise)-.78*wash
		var ring=[]
		for j in edges:
			var a=TAU*j/edges
			var arc=cos(a)
			var b=sin(a)
			var ridge=across*size*signf(arc)*pow(absf(arc),.71)+out*width*signf(b)*pow(absf(b),.83)
			var point=center+ridge
			var fault=geology.get_noise_3dv(point*Vector3(.74,1.31,.74))
			var fine=geology.get_noise_3dv(point*Vector3(2.36,7.13,2.36))
			var shelf=.147*sin(2.41*point.y+.18*point.x)+.11*sin(5.23*point.y-.13*point.z)
			var u=sin(a*7.31+t*17.32)
			point+=ridge.normalized()*(fault*1.23+fine*.47+shelf+.21*u)
			ring.append(point)
		rings.append(ring)
		middle.append(center)
	shell(rings,middle,c("d7bd8a"),.173)

func spire(base:Vector3,high:float,scale:float,angle:float,ratio:float,variant:int):
	var rings=[]
	var middle=[]
	var count=48
	var edges=48
	var x=around(angle)
	var z=x.cross(Y)
	var tilt=x*r(-.146,.173)+z*r(-.137,.081)
	for k in count+1:
		var t=k/float(count)
		var y=lerpf(-24.,.0,t*4.) if t<.25 else high*(t-.25)/.75
		var height=y/high
		var dry=maxf(.0,height)
		var center=base+Y*y+tilt*maxf(y,-3.)+z*(.33*sin(6.*height))
		var sink=1.-smoothstep(-.11,3.7,absf(y-.21))
		var taper=[.53,.31,.67,.24][variant]
		var radius=scale*(1.-taper*dry-.18*sink+.043*sin(13.*height+.716))
		var lid=smoothstep(.891,1.,t)
		radius*=1.-.973*lid
		if k==count:radius=.003
		var ring=[]
		for j in edges:
			var a=TAU*j/edges
			var axis=x*cos(a)+z*sin(a)*ratio
			var ribs=.071*sin(7.*a+.83*height)+.177*cos(3.*a-.391*height)+.054*cos(13.*a+.27*height)
			var joint=.173*pow(.5+.5*sin(8.*a-.09*y),7.)
			var point=center+axis*radius*(1.+ribs-joint)
			var remnant=geology.get_noise_3dv(point*Vector3(.81,1.417,.81))
			var fine=geology.get_noise_3dv(point*Vector3(3.14,7.17,3.14))
			var weather=.171*sin(point.y*2.71+point.x*.283)+.107*cos(point.y*7.37+point.z*.32)
			point+=axis*(remnant*1.28+fine*.53+weather)*(1.-lid)
			point.y+=.417*remnant+.343*fine+dry*(point.x*.15-point.z*.113)
			ring.append(point)
		rings.append(ring)
		middle.append(center)
	shell(rings,middle,c("bfab8b"),.28+variant*.071)

func organ():
	for i in range(-6,7):
		for j in range(-5,6):
			var flat=Vector3(i*1.524,.0,j*1.779+.894*float(i&1))
			var radial=Vector2(flat.x*.84,flat.z).length()
			if radial>7.93+r(-1.49,.71):continue
			var core=clampf(1.-radial*.119,.0,1.)
			var high=maxf(.81,1.28+core*(9.2+flat.x*.86)+1.62*sin(.539*flat.x+.71*flat.z)+r(-.74,1.23))
			column(flat,high,r(.847,1.039),Vector3(.108,.0,-.081)+Z*r(-.024,.046))

func column(base:Vector3,high:float,radius:float,tilt:Vector3):
	var edges=24
	var cuts=[-23.,-9.,-2.,-.34,.0,.194,.416,.659,.79,.863,.91,.976,1.]
	var irregular=[]
	for j in 6:irregular.append(r(.947,1.081))
	var rings=[]
	var middle=[]
	var peak=Vector3(r(-.26,.26),.0,r(-.19,.19))
	for k in cuts.size():
		var y=cuts[k] if k<4 else cuts[k]*high
		var center=base+Y*y+tilt*maxf(-3.,y)
		var ring=[]
		for j in edges:
			var a=int(j/4)
			var b=(a+1)%6
			var edge=around(a*TAU/6.)*irregular[a]
			var end=around(b*TAU/6.)*irregular[b]
			var dir=edge.lerp(end,[.027,.21,.79,.967][j%4])
			var rim=1.-.043*float(k in [4,9])-.047*float(k==10)-.184*float(k==11)
			if k==12:rim=.002
			var point=center+dir*radius*rim*(1.+r(-.014,.039))
			point.y+=peak.dot(dir)*rim+r(-.038,.037)*rim
			ring.append(point)
		rings.append(ring)
		middle.append(center)
	shell(rings,middle,c("64636c")*r(.716,1.073),.673)

func ledge():
	for j in 12:
		var drift=around(j*SPIN)
		var base=drift*r(.41,9.74)
		var h=r(1.91,4.69)
		var radial=r(1.83,4.21)
		var rings=[]
		var middle=[]
		for k in 33:
			var t=k/32.
			var y=lerpf(-17.,.0,t*4.) if t<.25 else (t-.25)*h/.75
			var broad=1.+.083*sin(4.61*y)-.161*exp(-y*y*.61)
			var crown=smoothstep(.81,.99,t)
			var center=base+Y*y
			var ring=[]
			for i in 40:
				var a=i*TAU/40.
				var shift=around(a)
				var reach=radial*broad*(.884+.113*sin(4.*a)+.038*cos(11.*a))
				var point=center+shift*reach*(1.-crown*.999)
				point+=shift*geology.get_noise_3dv(point*1.87)*.463*(1.-crown)
				point.y+=.286*geology.get_noise_3dv(point*2.03)
				ring.append(point)
			rings.append(ring)
			middle.append(center)
		shell(rings,middle,c("d9bc91")*r(.827,1.137),.815)
