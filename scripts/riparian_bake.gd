extends SceneTree
# Original bank flora. Rebuild the packed meshes with Godot's headless
# --script res://scripts/riparian_bake.gd. No graphics or imported art needed.
const DIR="res://assets/understory/"
var rng=RandomNumberGenerator.new()
var positions=PackedVector3Array()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var mid=PackedInt32Array()
var far=PackedInt32Array()
var mesh:ArrayMesh
var twigs=[]
var leaf_count=0
var level=2
var failures=0

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for form in 3:
		begin(15239+form*147)
		willow(form)
		save("willow"+str(form))
	make_banks()
	quit(failures)

func begin(seed_number:int):
	mesh=ArrayMesh.new()
	rng.seed=seed_number
	leaf_count=0
	level=2
	twigs.clear()

func save(name:String):
	var path=DIR+name+".res"
	var status=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
	if status!=OK:
		push_error(error_string(status)+" "+path)
		failures=1
	var count=0
	var faces=0
	for j in mesh.get_surface_count():
		count+=mesh.surface_get_array_len(j)
		faces+=mesh.surface_get_array_index_len(j)/3
	print(name," ",count," vertices ",faces," faces ",mesh.get_aabb().size.snapped(Vector3.ONE*.01)," blades ",leaf_count)
	mesh=null

func seal():
	var fields=[]
	fields.resize(Mesh.ARRAY_MAX)
	fields[Mesh.ARRAY_VERTEX]=positions
	fields[Mesh.ARRAY_NORMAL]=normals
	fields[Mesh.ARRAY_TEX_UV]=uv
	fields[Mesh.ARRAY_COLOR]=colors
	fields[Mesh.ARRAY_INDEX]=indices
	var lods={}
	if mid.size()<indices.size() and mid.size()>9:lods[.029]=mid
	if far.size()<mid.size() and far.size()>9:lods[.063]=far
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields,[],lods)
	positions=PackedVector3Array()
	normals=PackedVector3Array()
	uv=PackedVector2Array()
	colors=PackedColorArray()
	indices=PackedInt32Array()
	mid=PackedInt32Array()
	far=PackedInt32Array()

func roll(a:float,b:float)->float:
	return rng.randf_range(a,b)

func radial(a:float)->Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP,a)

func point(p:Vector3,n:Vector3,col:Color,u:float,v:float):
	positions.append(p)
	normals.append(n)
	colors.append(col)
	uv.append(Vector2(u,v))

func face(a:int,b:int,c:int):
	indices.append(a)
	indices.append(b)
	indices.append(c)
	if level>=1:
		mid.append(a)
		mid.append(b)
		mid.append(c)
	if level>=2:
		far.append(a)
		far.append(b)
		far.append(c)

func quad(a:int,b:int,c:int,d:int):
	face(a,b,c)
	face(a,c,d)

# Continuous frames preserve the ridges in the bark around a crooked limb.
func cane(path:Array,radii:Array,sides:int,hue:float,drooping=false,root=false):
	var width=roll(.71,1.23)
	var arc=roll(.0,1.)
	var axis=Vector3.FORWARD
	var origin=rng.randf()
	var ridge=roll(.0,TAU)
	var first=positions.size()
	var rows=path.size()
	for j in rows:
		var p:Vector3=path[j]
		var tangent=(path[mini(j+1,rows-1)]-path[maxi(j-1,0)]).normalized()
		if absf(axis.dot(tangent))>.96:axis=Vector3.RIGHT if absf(tangent.x)<.92 else Vector3.UP
		var side=tangent.cross(axis).normalized()
		axis=side.cross(tangent).normalized()
		if j>0:arc+=p.distance_to(path[j-1])*width
		var fraction=float(j)/(rows-1)
		var color=Color(hue,clampf(.62+p.y*.11,.32,1.),fraction if drooping else .0,.0)
		for k in sides+1:
			var t=k/float(sides)
			var az=t*TAU
			var n=axis*cos(az)+side*sin(az)
			var w=1.+sin(3.*az+ridge+fraction*.94)*(.139 if root else .063)+sin(5.*az-ridge)*.068
			var size=radii[j]*w
			var here=positions.size()
			point(p+n*size,n,color,origin+t*maxf(.166,radii[0]*3.74),arc*.57)
			if j==0 or k==0:continue
			quad(here-sides-2,here-sides-1,here,here-1)
	for k in range(1,sides-1):
		var end=positions.size()-sides-1
		face(end,end+k,end+k+1)
		if root:face(first,first+k+1,first+k)

# Folded lanceolate blades, with real curvature on either side of the midrib.
func blade(a:Vector3,b:Vector3,width:float,up:Vector3,col:Color,curve=.0):
	var index=positions.size()
	var d=(b-a).normalized()
	var lateral=d.cross(up).normalized()
	if lateral.length_squared()<.01:lateral=d.cross(Vector3.RIGHT).normalized()
	var n=lateral.cross(d).normalized()
	var m=a.lerp(b,.373)+n*curve
	var half=width*.5
	var dark=col
	var bright=col
	dark.a=.0
	bright.a=1.
	point(a,n,dark,.5,0.)
	point(m-lateral*half,(n-lateral*.24).normalized(),col,.0,.38)
	point(m+n*half*.213,n,col,.5,.38)
	point(m+lateral*half,(n+lateral*.24).normalized(),col,1.,.38)
	point(b,(n+d*.16).normalized(),bright,.5,1.)
	face(index,index+1,index+2)
	face(index+1,index+4,index+2)
	face(index,index+2,index+3)
	face(index+2,index+4,index+3)
	leaf_count+=1

func willow(form:int):
	var sign_x=1. if form!=1 else -1.
	var fall=Vector3(.22*sign_x,0.,-.46-.17*form)
	var trunk=[Vector3(0.,-.41,.0),Vector3(.0,-.024,0.),Vector3(.07*sign_x,.296,-.074),Vector3(.163*sign_x,.78,-.135),Vector3(.118*sign_x,1.148,-.234),fall*.88+Vector3.UP*1.45,fall+Vector3.UP*1.75]
	cane(trunk,[.43,.387,.264,.211,.201,.237,.191],15,.53,false,true)
	for j in 9:
		var dir=radial(TAU*(j+roll(.07,.87))/9.)
		var spread=roll(.47,1.25)
		var p=trunk[2]+dir*.097
		var bend=dir.rotated(Vector3.UP,roll(-.62,.62))
		var q=dir*spread*.5+bend*.22
		cane([p,p*.43+dir*.31,q+Vector3.UP*.039,q+bend*.257-Vector3.UP*.126,q+bend*.58-Vector3.UP*.443],[.09,.137,.082,.053,.026],7,roll(.38,.72),false,true)
	for i in 6:
		var phi=TAU*(i+roll(-.41,.32))/6.
		var d=radial(phi)
		var az=radial(phi+roll(-.72,.72))
		var start=trunk[4 if i%2==0 else 5]
		var reach=roll(.87,1.73)
		var high=roll(2.32,3.44)-.48*absf(phi-PI)/PI
		if form==1 and i>=4:high-=.71
		if i==0:high+=.64
		var p=start+d*.39+Vector3.UP*roll(.31,.91)
		var q=start+d*reach+az*.49+Vector3.UP*high*.74
		var end=q+az*.43+Vector3.UP*(high*.26)
		var arm=[]
		for segment in 7:arm.append(start.bezier_interpolate(p,q,end,segment/6.))
		level=2
		cane(arm,[.143,.122,.108,.093,.072,.048,.014],9,roll(.43,.72))
		for limb in 5:
			var u=.23+.156*limb
			var a=start.bezier_interpolate(p,q,end,u)
			var turn=roll(.27,1.29)*(1. if limb%2==0 else -1.)
			var direction=radial(phi+turn)
			var over=roll(.83,1.69)+.15*form
			var rise=roll(.57,1.27)+.4*float(limb==4)
			var b=a+direction*over*.453+Vector3.UP*rise*.72
			var f=a+direction*over+Vector3.UP*rise
			var e=f+radial(phi)*roll(.17,.42)-Vector3.UP*.128
			var line=[]
			for step in 5:line.append(a.bezier_interpolate(b,f,e,step*.25))
			level=1 if limb==3 else 2
			cane(line,[.052,.034,.023,.016,.007],6,roll(.4,.86))
			for twig in 6:
				var phase=roll(.8,1.1)*(twig+1.)/6.
				var node=a.bezier_interpolate(b,f,e,minf(phase,1.))
				var yaw=phi+turn+(1. if twig%2==1 else -1.)*roll(.28,1.66)
				spray(node,yaw,phase,twig,form)
			if limb>0:
				var pick=rng.state
				crown(line,phi+turn)
				rng.state=pick
	seal()
	for spray_data in twigs:
		foliage(spray_data)
	seal()

func spray(a:Vector3,angle:float,phase:float,twig:int,form:int):
	var az=radial(angle)
	var sideways=radial(angle+PI*.5)
	var highest=roll(.14,.89)
	var width=roll(.36,.9)+phase*.28
	var reach=a+az*width
	var span=roll(.23,.82)
	var lit=clampf(Vector2(reach.x,reach.z+.39).length()*.321,.12,1.)
	var hang=a.y*clampf(span*.67+.22*phase+lit*.27,.21,.98)
	if phase>.48 and reach.z< -2.72 and rng.randf()>.42:hang=a.y+roll(-.21,.47)
	if form==1 and reach.x>1.:hang*=.68
	var radius=roll(.24,.49)
	var start=a
	var bend=a+az*width*.773+Vector3.UP*highest
	var mid=reach-Vector3.UP*(hang*.223)+sideways*roll(-.3,.3)
	var end=reach+az*.151-Vector3.UP*hang
	var path=[]
	var samples=clampi(ceili(hang*1.57)+3,6,12)
	var thickness=[]
	var wave=roll(0.,TAU)
	for j in samples:
		var f=float(j)/(samples-1)
		# More segments around the crown where the shoot changes direction.
		var t=f*.68+f*f*.32
		var p=start.bezier_interpolate(bend,mid,end,t)
		p+=sideways*(.095*sin(6.43*f+wave)*sin(PI*f))
		path.append(p)
		thickness.append(.0087-.0062*f)
	level=2 if twig%3==0 else (1 if twig%3==1 else 0)
	cane(path,thickness,3,.82,true)
	twigs.append([path,lit,roll(.08,.91),angle,radius])

func foliage(item:Array):
	var path=item[0]
	var lit=item[1]
	var tint=item[2]
	var heading=item[3]
	var amplitude=item[4]
	var count=0
	var size=roll(.136,.231)
	var twist=roll(.42,1.73)
	for j in range(1,path.size()):
		var current=path[j-1]
		var next=path[j]
		var steps=clampi(roundi(current.distance_to(next)/roll(.075,.119)),1,11)
		for k in steps:
			var f=(k+roll(.05,.87))/steps
			var p=current.lerp(next,f)
			var u=(j-1+f)/(path.size()-1)
			var angle=heading+count*2.37+.694*sin(u*twist)+roll(-.418,.356)
			var az=radial(angle)
			var last=1.-.46*smoothstep(.89,.997,u)
			var d=(next-current).normalized()
			var dir=(d*.45+az*roll(.42,.95)-Vector3.UP*(.26+.25*u)).normalized()
			var normal=az*roll(.41,.94)+Vector3.UP*roll(.09,.84)+radial(angle+PI*.5)*roll(-.57,.57)
			var width=roll(.031,.061)*last
			var length=roll(.76,1.37)*size*last+amplitude*.083
			var shade=clampf(.19+lit*.42+u*.121+.083*p.y+roll(-.121,.12),.12,1.)
			var col=Color(clampf(tint+roll(-.24,.23),.0,1.),shade,u,.45)
			level=2 if count%2==0 else 1
			if item.size()>5 or (p.y>3.11 and lit<.66):
				blade(p,p+dir*length,width,normal,col,length*roll(.04,.17))
			else:
				spear(p,p+dir*length,width,normal,col,length*roll(.04,.17))
			if rng.randf()<.253:
				var branch=radial(angle+roll(.54,1.67))
				var aim=(d*.24+branch*roll(.54,.97)-Vector3.UP*.43).normalized()
				level=1 if count%3==0 else 0
				blade(p,p+aim*length*.93,width*.94,branch+Vector3.UP*.36,col,length*.16)
			count+=1

func make_banks():
	for form in 4:
		begin(27482+form*763)
		marsh(form)
		seal()
		save(["sedge","rush","willowherb","dock"][form])
	begin(36512)
	litter()
	seal()
	save("drift")
	begin(37671)
	spear(Vector3(0.,.0,-.082),Vector3(0.,.0,.093),.047,Vector3.UP,Color(.71,.53,.08),.011)
	seal()
	save("leaf")
	begin(34729)
	shingle()
	seal()
	save("pebbles")
	begin(78366)
	tuft()
	seal()
	save("bankgrass")

func pigment(id:String,amount=1.)->Color:
	var c=Color(id).srgb_to_linear()
	return Color(c.r*amount,c.g*amount,c.b*amount,1.)

func ribbon(stem:Vector3,dir:Vector3,width:float,reach:float,tall:float,arch:float,tint:Color):
	var start=stem
	var end=start+dir*reach+Vector3.UP*tall
	var side=Vector3.UP.cross(dir).normalized()
	var a=start+dir*reach*.055+Vector3.UP*tall*.71
	var b=start+dir*reach*.477+Vector3.UP*(tall+arch)
	var phase=roll(-1.46,1.53)
	var steps=6 if reach>.47 else 5
	var first=positions.size()
	for k in steps:
		var f=float(k)/(steps-1)
		var m=start.bezier_interpolate(a,b,end,f)
		var axis=start.bezier_derivative(a,b,end,f).normalized()
		var across=side.rotated(axis,phase*f)
		var up=axis.cross(across).normalized()
		var half=width*(.44+.18*sin(PI*f))*(1.-.97*pow(f,2.2))
		var c=tint*(.32+.7*smoothstep(.0,.73,f))
		c.a=f
		point(m-across*half,(up-across*.27).normalized(),c,0.,f)
		point(m+up*half*.39,up,c,.5,f)
		point(m+across*half,(up+across*.27).normalized(),c,1.,f)
		if k==0:continue
		var q=first+3*k
		quad(q-3,q,q+1,q-2)
		quad(q-2,q+1,q+2,q-1)
	leaf_count+=1

func spike(a:Vector3,b:Vector3,bottom:float,top:float,col:Color,sides=5):
	var axis=(b-a).normalized()
	var start=axis.cross(Vector3.FORWARD).normalized()
	if start.length_squared()<.01:start=axis.cross(Vector3.RIGHT).normalized()
	var offset=positions.size()
	for j in sides:
		var n=start.rotated(axis,j*TAU/sides)
		point(a+n*bottom,n,col,j/float(sides),0.)
		point(b+n*top,n,col,j/float(sides),1.)
		quad(offset+2*j,offset+2*((j+1)%sides),offset+2*((j+1)%sides)+1,offset+2*j+1)
	for j in range(1,sides-1):face(offset+1,offset+j*2+1,offset+j*2+3)

func marsh(form:int):
	var hue=["758036","5d7329","627436","4f7032"][form]
	var count=[27,33,16,9][form]
	var size=[.41,.93,.47,.37][form]
	for j in count:
		var t=j/float(count)
		var side=radial(j*2.47+roll(-.61,.48))
		var p=side*roll(.006,.153)-Vector3.UP*.056
		var tint=pigment(hue,roll(.53,1.25))
		var worn=rng.randf()<.24
		if worn:tint=pigment("b49353",roll(.42,.91))
		level=2 if j%3==0 else (1 if j%3==1 else 0)
		if form==3:
			var mid=p+side*roll(.09,.299)+Vector3.UP*roll(.162,.44)
			spike(p,mid,.004,.007,tint)
			var tip=mid+side*roll(.23,.44)+Vector3.UP*roll(-.19,.13)
			spear(mid.lerp(p,.32),tip,roll(.097,.162),side*.6+Vector3.UP,tint,.058)
			continue
		var reach=roll(.03,.23)+t*roll(.19,.47)
		var h=size*roll(.69,1.24)*(1.-.73*t*t)
		var breadth=.046 if form==1 else .022
		ribbon(p,side,roll(.46,1.21)*breadth,reach,h,roll(.04,.32),tint)
	if form==1:
		for j in 3:
			level=2 if j==0 else 1
			var stem=radial(j*2.15)*roll(.07,.22)
			var end=stem+Vector3.UP*roll(.873,1.37)+radial(j*.97)*roll(.07,.26)
			var axis=(end-stem).normalized()
			spike(stem-Vector3.UP*.086,end+axis*.206,.007,.004,pigment("958642"),5)
			spike(end,end+axis*.173,.013,.017,pigment("703e26",roll(.47,1.23)),8)
			spike(end+axis*.173,end+axis*.182,.017,.008,pigment("946448"),8)
	elif form==2:
		for j in 3:
			var a=radial(j*2.54)*roll(.03,.233)
			var z=a+Vector3.UP*roll(.67,1.04)+radial(j*2.13)*roll(.11,.28)
			level=2
			spike(a-Vector3.UP*.055,z,.005,.003,pigment("675d28"))
			for t in 12:
				var p=a.lerp(z,.16+.053*t)
				var s=radial(t*1.81)
				blade(p,p+s*roll(.041,.157)+Vector3.UP*roll(.01,.069),roll(.018,.033),s+Vector3.UP,pigment("5b7e39"),.018)
			for k in 17:
				var origin=z.lerp(a,k*.012)
				var d=radial(k*2.4+j)
				var r=roll(.015,.029)*(.63+.38*k/16.)
				var flower=origin+d*r*.55
				var color=pigment(["8b405b","b4658e","b14978","c58ca9"][rng.randi()%4])
				level=2 if k%2==0 else 1
				for i in 4:
					var up=Vector3.UP.rotated(d,i*PI*.5)
					var tip=flower+up*r+d*r*.62
					blade(origin,tip,r*.91,d,color,.007)
				level=0
				spike(flower,flower+d*.017,.002,.001,pigment("e6c673"),3)

func litter():
	for leaf in 23:
		var outward=radial(leaf*2.391)
		var a=outward*pow(roll(.0,1.),1.5)*.53+Vector3.UP*roll(.001,.011)
		var dir=radial(roll(.0,TAU))
		var b=a+dir*roll(.081,.236)+Vector3.UP*roll(-.006,.012)
		var tone=pigment(["ad7730","714723","b89a49","8a7034","a05227","654524","95843d","7e713e"][rng.randi()%8],roll(.51,1.02))
		level=2 if leaf%2==0 else (1 if leaf%4==1 else 0)
		spear(a,b,roll(.025,.068),Vector3.UP+outward*roll(-.41,.36),tone,roll(.006,.022))
		if leaf%3==0:spike(a-dir*.037,a,.00117,.0019,tone,3)


# Nine vertices at arm's length preserve tip curl, the raised midrib and the
# taper at both ends. Both distance meshes are cut from the same rim.
func spear(a:Vector3,b:Vector3,width:float,up:Vector3,col:Color,curve:float):
	var first=positions.size()
	var d=(b-a).normalized()
	var across=d.cross(up).normalized()
	if across.length_squared()<.01:across=d.cross(Vector3.FORWARD).normalized()
	var n=across.cross(d).normalized()
	var half=width*.5
	var skew=across*((col.r-.5)*width*.36)
	for i in 8:
		var row=mini(i,8-i)
		var f:float=[0.,.21,.492,.782,1.][row]
		var w:float=[0.,.741,1.,.681,.0][row]
		var side=0. if w<.01 else (-1. if i<4 else 1.)
		var arc=4.*f*(1.-f)
		var point_at=a.lerp(b,f)+(n*curve+skew)*arc+across*(side*half*w)
		var normal=(n+across*(side*.247)+d*((f-.43)*.41)).normalized()
		var ink=col
		ink.a=f
		point(point_at,normal,ink,.5+.5*side,f)
	point(a.lerp(b,.463)+n*(curve+half*.276)+skew,n,col,.5,.463)
	for i in 8:
		indices.append(first+8)
		indices.append(first+i)
		indices.append(first+(i+1)%8)
	if level>=1:
		for j in [0,2,8,2,4,8,4,6,8,6,0,8]:mid.append(first+j)
	if level>=2:
		for j in [0,2,4,4,6,0]:far.append(first+j)
	leaf_count+=1

func cobble(p:Vector3,size:Vector3,angle:float,tone:float,sides:int):
	var base=positions.size()
	var scale=Vector3(1./size.x,1./size.y,1./size.z)
	var rock=Color(tone,roll(.07,.93),roll(.17,.81),.0)
	var bias=roll(.0,6.28)
	var incline=radial(roll(-PI,PI))*roll(.0,.31)
	for j in 3:
		var y:float=[-.53,.21,.85][j]
		var wide:float=[.97,1.,.71][j]
		rock.a=[.03,.61,.96][j]
		for k in sides:
			var f=k*TAU/sides
			var az=radial(f)
			var irregular=1.+.17*sin(f*3.+bias)+.087*cos(f*4.2-bias*.78)
			var h=y+az.dot(incline)*.37+roll(-.073,.071)
			var at=(az*(wide*irregular)+Vector3.UP*h+incline*y)*size
			var normal=((az*wide+Vector3.UP*y)*scale).normalized()
			point(p+at.rotated(Vector3.UP,angle),normal.rotated(Vector3.UP,angle),rock,.5,.5)
			if j>0:
				var prev=base+(j-1)*sides+k
				var next=base+(j-1)*sides+(k+1)%sides
				quad(prev,next,next+sides,prev+sides)
	rock.a=1.
	var last=positions.size()
	point(p+Vector3.UP*size.y,Vector3.UP,rock,.5,.5)
	for j in sides:face(last,base+2*sides+j,base+2*sides+(j+1)%sides)

func shingle():
	var occupied=[]
	for j in 37:
		var fraction=float(j)/37.
		var q=radial(roll(-PI,PI))*pow(roll(.01,1.),.67)*.756
		q.z*=.741
		var radius=.018+pow(1.-fraction,4.)*.104+roll(.0,.042)
		if j==0:radius=.233
		for other in occupied:
			if other[0].distance_to(q)<(other[1]+radius)*.91:
				radius*=.72
		if radius<.018:continue
		occupied.append([q,radius])
		level=2 if j<6 else (1 if j<17 else 0)
		var size=Vector3(radius,roll(.43,.88)*radius,roll(.64,1.19)*radius)
		cobble(q,size,roll(-PI,PI),roll(.0,1.),10 if j<7 else 7)

# Short shoots arise from lateral buds along the crown, before the longer
# whips reach their drooping arc. Some stay green beneath the yellow tips.
func crown(line:Array,angle:float):
	for k in 3:
		var normal=radial(angle+roll(.45,1.57)*(1. if k%2==0 else -1.))
		var p=line[k+1]
		var d=roll(.39,.92)
		var up=roll(.34,1.06)
		var start=p+normal*d*.29+Vector3.UP*up*.47
		var mid=p+normal*d*.56+Vector3.UP*up*.61
		var late=p+normal*d+Vector3.UP*up*.53
		var end=late+normal*.134-Vector3.UP*roll(.38,1.13)
		var path=[p,start,mid,late,end]
		level=1 if k==2 else 0
		cane(path,[.016,.013,.009,.006,.003],3,roll(.61,.84),true)
		twigs.append([path,.72,roll(.0,.68),angle,.32,true])

func tuft():
	var green=["65722c","798633","809346","757835","928145","977744","495531"]
	for group in 14:
		var center=radial(group*2.39)*roll(.01,.491)
		center.y=-.049
		var tone=pigment(green[rng.randi()%green.size()],roll(.66,1.04))
		var high=roll(.19,.464)
		for j in rng.randi_range(7,14):
			var dir=radial(roll(-PI,PI))
			var a=center+dir*roll(.0,.071)
			var end=a+dir*roll(.044,.307)+Vector3.UP*high*roll(.43,1.21)
			var normal=Vector3.UP-dir*roll(.41,1.27)
			var variation=roll(.74,1.27)
			level=2 if j%3==0 else (1 if j%3==1 else 0)
			blade(a,end,roll(.011,.028),normal,tone*variation,roll(.021,.071))
		if group%3==0:
			var axis=(radial(group*1.94)*.24+Vector3.UP).normalized()
			var p=center+axis*high*roll(1.23,1.57)
			level=1
			spike(center,p,.0038,.0018,tone,3)
			for j in 7:
				var d=radial(j*2.37)
				var seed=p.lerp(center,j*.021)
				blade(seed,seed+axis*.037+d*.022,.006,d,pigment("bca463"),.006)
