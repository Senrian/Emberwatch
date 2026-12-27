extends "res://tools/east30_marches_verge.gd"
# Iberian paths and road furniture. The striped cairn points to the next
# marker. At exposed sections a weathered handline sags between its eyes.
const Coast=preload("res://scripts/east30_ibera.gd")
const TIMBER=["bd955e","c2a278","a7825e","aa8052","dec096","cea572"]
var eyes={}

func _initialize():
	rng.seed=337192
	map=Coast.new(null)
	town.append(Rect2(-1010.,6466.,32.,84.))
	town.append(Rect2(-1571.,5128.,43.,46.))
	town.append(Rect2(-1015.,6362.,42.,44.))
	_construct(map.DIR+"verges.res")

func _free(p:Vector3)->bool:
	# The western European villages have no access to the alpine
	# stop list. Keep all the transfer bays and both landing aprons open.
	var point=Vector2(p.x,p.z)
	for r in town:
		if r.has_point(point):return false
	return true

func _risk(_farm:bool,bridge:bool,drop:float,bend:float):
	if bridge:return 2
	if bend>.316 or drop>4.46:return 1
	if drop>2.14 and bend>-.14:return 1
	if bend<-.267 and drop>-.16:return 3
	return 0

func _parapet(a,b,begin,end):
	super(a,b,begin,end)
	# Pale lime wash with brick copings and inset hand-set joints.
	_section(a,b,.512,.068,.729,"96533b","brick")
	for j in 3:
		var p=a.lerp(b,(j+.5)/3.)
		k.b(p+Y*.571,Vector3(.498,.193,.178),"cebda8","wall")

func _extras():
	counter["stairs"]=0
	counter["markers"]=0
	counter["posts"]=0
	for name in map.trails:_trail(map.trails[name],name=="peak")
	_station()

func _shore_axis(path,i):
	var a=path[maxi(0,i-1)]
	var b=path[mini(path.size()-1,i+1)]
	return Vector3(b.z-a.z,.0,a.x-b.x).normalized()

func _trail(data,peak:bool):
	var path=PackedVector3Array()
	for row in data:path.append(Vector3(row[0],row[1],row[2]))
	var width=.88 if peak else .807
	var hue="ffc34c" if peak else "54aec9"
	var left=0
	var right=0
	for i in path.size()-1:
		var a=path[i]
		var b=path[i+1]
		var axis=_shore_axis(path,i)
		var other=_shore_axis(path,i+1)
		var s=data[i][4]
		var drop=1. if s>.0 else -1.
		var stair=data[i][3]+data[i+1][3]>.5
		_start(a)
		if stair:
			_flight(a,b,axis,other,width)
			# A side opening at intervals prevents trapping anyone who
			# leaves the marked ridge and returns from a nearby shelf.
			if peak and i%3==0 and i+3<path.size() and data[i+3][3]>.5:
				for side in [-1.,1.]:
					var high=absf(s)>.54 or a.y-_place(a+axis*side*2.).y>1.4
					if high or side==drop:
						var to=path[i+3]+_shore_axis(path,i+3)*(side*width)
						_handrail(a+axis*(side*width),to,i%48!=0)
			elif not peak and i%3==0 and i+3<path.size():
				_handrail(a-axis*width,path[i+3]-_shore_axis(path,i+3)*width,true)
		elif i%7==0 and i+7<path.size() and i>3:
			if absf(s)>.31 and not peak and i<237:
				var start=_place(a+axis*drop*1.371)
				var end=_place(path[i+7]+_shore_axis(path,i+7)*drop*1.371)
				_handrail(start,end,i%28!=0)
		if i==4 or i%43==13 and i>26 and path.size()-i>24:
			var q=_place(a-axis*drop*1.37)
			_marker(q,axis,hue,i==4)

func _flight(a,b,axis,other,width):
	var steps=3
	var front=a-axis*width
	var back=a+axis*width
	var left=b-other*width
	var right=b+other*width
	cell[2].append_array(PackedVector3Array([front-pivot,back-pivot,left-pivot,left-pivot,back-pivot,right-pivot]))
	for j in steps:
		var t=(j+.5)/steps
		var p=a.lerp(b,t)
		var w=axis.lerp(other,t).normalized()
		var yaw=atan2(-w.z,w.x)
		var length=Vector2(a.x-b.x,a.z-b.z).length()/steps
		var arc=absf(axis.signed_angle_to(other,Y))/steps
		var rise=maxf(.098,absf(b.y-a.y)/steps+.033)
		var tint=TIMBER[rng.randi_range(0,TIMBER.size()-1)]
		k.b(p-Y*(.5*rise+.008),Vector3(2.*width+.134,rise,length+.749*arc+.006),tint,"board","box",Vector3(.0,yaw,.0))
		if j==1:
			for side in [-1.,1.]:
				k.b(p+w*(width-.184)*side-Y*.001,Vector3(.033,.012,.033),"554338","steel","pipe")
		counter.stairs+=1
	for side in [-1.,1.]:
		var p=a+axis*(width-.166)*side-Y*.197
		var q=b+other*(width-.166)*side-Y*.197
		_section(p,q,.139,.247,.0,"775639","board")
		if int(counter.stairs/steps)%3==0:
			var foot=_place(p)-Y*.313
			if p.y>foot.y+.131:
				k.beam(foot,p+Y*.044,.128,"704a32","board","box")
				k.b(foot+Y*.206,Vector3(.248,.416,.248),"cebda2","wall")

func _eye(a):
	var index=a.snapped(Vector3.ONE*.031)
	if eyes.has(index):return
	eyes[index]=true
	counter.posts+=1
	var foot=_place(a)-Y*.241
	k.beam(foot,a+Y*1.05,.126,"946948","board")
	k.b(a+Y*.991,Vector3(.131,.07,.131),"5e5648","steel","pipe")
	k.b(a+Y*.849,Vector3(.166,.131,.166),"b89669","board","pipe")

func _handrail(a,b,link):
	_eye(a)
	if not link:return
	_eye(b)
	for up in [.447,.877]:
		var center=a.lerp(b,.5)+Y*(up-.023*a.distance_to(b))
		k.beam(a+Y*up,center,.043,"c0a776","base")
		k.beam(center,b+Y*up,.043,"bfa570","base")
	_crash(a,b,.874)

func _marker(base:Vector3,axis:Vector3,stripe:String,major:bool):
	counter.markers+=1
	k.at(base-pivot,atan2(-axis.z,axis.x))
	var reach=1.47 if major else .98
	k.b(Y*(.5*reach-.147),Vector3(.134,reach+.288,.139),"aa835c","board")
	for dir in [-1.,1.]:
		k.b(Y*(reach-.19)+Z*.073*dir,Vector3(.108,.063,.012),"fffaeb","base")
		k.b(Y*(reach-.288)+Z*.073*dir,Vector3(.108,.063,.012),stripe,"base")
	k.b(Y*reach,Vector3(.151,.059,.154),"5f5547","steel")
	if major:
		k.b(Y*1.323,Vector3(.641,.224,.111),"976938","board")
		for face in [-1.,1.]:
			for side in [-1.,1.]:
				k.b(Vector3(side*.063,1.317,.064*face),Vector3(.199,.041,.01),stripe,"base","box",Vector3(.0,.0,-.731*side))
			k.b(Vector3(.0,1.304,.067*face),Vector3(.041,.127,.016),stripe,"base")
	k.at(-pivot)

func _station():
	# A short triangulation pillar with the survey point cast into the
	# bronze disk, overlooking the northeast headland.
	var base=_place(Vector3(-2110.,.0,4541.))
	_start(base)
	k.at(base-pivot)
	k.b(Y*.071,Vector3(1.57,.296,1.57),"dacbb4","walk","round")
	k.b(Y*.559,Vector3(.844,.929,.844),"f0eadc","stucco","taper")
	k.b(Y*.873,Vector3(.731,.224,.731),"b18b4f","steel","round")
	k.b(Y*.984,Vector3(.781,.041,.781),"c6a365","steel","round")
	k.b(Y*1.009,Vector3(.663,.019,.663),"45655f","steel","round")
	for j in 32:
		var axis=Basis(Y,TAU*j/32.)*Z
		var reach=.091 if j%4==0 else .037
		k.b(Y*1.024+axis*(.318-.5*reach),Vector3(.008,.009,reach),"f1d695","base","box",Vector3(.0,TAU*j/32.,.0))
	k.b(Y*1.025,Vector3(.419,.009,.011),"c79655","base")
	k.b(Y*1.025,Vector3(.011,.009,.419),"c79655","base")
	k.b(Y*1.046,Vector3(.061,.044,.061),"dcba76","steel","pipe")
	k.at(-pivot)
	for j in 12:
		var axis=Basis(Y,TAU*j/12.)*Z
		var next=Basis(Y,TAU*(j+1.)/12.)*Z
		_crash(base+axis*.36,base+next*.36,1.02)
