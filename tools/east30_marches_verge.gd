extends SceneTree
# Offline route furniture. Rail, reflector, culvert and stock-fence runs
# are divided at the same 256 m cells as the survey. No building pad,
# turning circle or bus-stop furniture shares their collision footprint.
const Marches=preload("res://scripts/east30_marches.gd")
const Verge=preload("res://scripts/east30_marches_verge.gd")
const Parts=preload("res://scripts/east29_parts.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const STOPS=[
	Vector2(6640,-2222),Vector2(9384,-2142),Vector2(11872,-2038),Vector2(11168,-2038),
	Vector2(6668,-2176),Vector2(9412,-2096),Vector2(11844,-1992),Vector2(11196,-1992),
	Vector2(6640,-2196),Vector2(9384,-2116),Vector2(11872,-2012),Vector2(11168,-2012),
	Vector2(4160,-2320),Vector2(11872,-1088),Vector2(9728,-2096)
]
var map
var k
var cells={}
var records={}
var counter={"rail_m":0,"stone_m":0,"timber_m":0,"reflectors":0,"arrows":0,"parts":0}
var cell
var pivot
var town=[]
var rng=RandomNumberGenerator.new()

func _initialize():
	rng.seed=348572
	map=Marches.new(null)
	_construct(Verge.CACHE)

func _extras():pass

func _construct(output):
	k=Parts.new(map.root)
	for pad in map.pads:
		var r=Vector2(pad[2],pad[3])
		town.append(Rect2(Vector2(pad[0],pad[1])-r,2.*r).grow(18.))
	for id in map.routes:
		var line=map.routes[id].line
		for side in [-1.,1.]:_road(id,line,side)
	_extras()
	_finish(output)
	map.root.free()
	quit()

func _free(p:Vector3)->bool:
	var point=Vector2(p.x,p.z)
	for area in town:
		if area.has_point(point):return false
	for stop in STOPS:
		if point.distance_squared_to(stop)<21.*21.:return false
	if absf(p.x-11872.)<20. and p.z> -1136.:return false
	if absf(p.z+2320.)<20. and p.x<4212.:return false
	return true

func _start(p:Vector3):
	var key=Vector2i(floori(p.x/256.),floori(p.z/256.))
	if not cells.has(key):
		var center=Vector3(256.*key.x+128.,floorf(p.y*.03125)*32.,256.*key.y+128.)
		cells[key]=[center,{},PackedVector3Array()]
	cell=cells[key]
	pivot=cell[0]
	k.batches=cell[1]
	k.at(-pivot)

func _place(p:Vector3):
	return Vector3(p.x,map.height(p.x,p.z),p.z)

func _across(line,i:int)->Vector3:
	var dir=line[mini(line.size()-1,i+1)]-line[maxi(0,i-1)]
	return Vector3(dir.z,0.,-dir.x).normalized()

func _risk(farm:bool,bridge:bool,drop:float,bend:float):
	# Steel on exposed bends, dressed limestone along the lake,
	# timber on the gentler stock pastures.
	if bridge or bend>.519 or drop>5.24:return 2
	if drop>2.846 and bend>-.137:return 1
	if farm and drop>-.857 and bend>-.091:return 3
	return 0

func _road(id,line,side:float):
	var n=line.size()
	var points=PackedVector3Array()
	var gaps=[]
	var modes=[]
	var turns=[]
	var farm=(id in ["west","pastures"])
	for i in n:
		var axis=_across(line,i)*side
		var foot=_place(line[i]+axis*5.72)
		points.append(foot)
		gaps.append(not _free(foot))
		var side_early=_across(line,maxi(0,i-6))
		var side_late=_across(line,mini(n-1,i+6))
		var bend=(side_late.z*side_early.x-side_late.x*side_early.z)*side
		turns.append(bend)
		var drop=foot.y-_place(line[i]+axis*18.7).y
		var bridge=false
		for s in map.spans:
			if s[4].grow(17.).has_point(Vector2(foot.x,foot.z)):bridge=true
		var pasture=farm and sin(foot.x*.018+foot.z*.007+side*1.709)>.373
		var mode=_risk(pasture,bridge,drop,bend)
		if id=="lake" and side<.0 and mode==2:mode=1
		modes.append(mode)
	# Remove isolated posts and blend guardrails across short drains.
	var course=modes.duplicate()
	for i in n:
		var total=[0,0,0,0]
		for j in range(maxi(0,i-3),mini(n,i+4)):
			total[modes[j]]+=1
		course[i]=total.find(total.max())
		if modes[i]==2 and total[2]>=2:course[i]=2
		if gaps[i]:course[i]=0
	for i in range(n-1):
		if gaps[i] or gaps[i+1]:continue
		var a=points[i]
		var b=points[i+1]
		var axis=_across(line,i)*side
		var l=a.distance_to(b)
		if l<.61 or l>8.1:continue
		_start(a)
		var mode=course[i]
		var begin=i==0 or course[i-1]==0 or gaps[i-1]
		var end=i+2>=n or course[i+1]!=mode or gaps[i+2]
		if mode==1:_parapet(a,b,begin,end)
		elif mode==2:_guard(a,b,axis,begin,end,i)
		elif mode==3:_fence(a,b,axis,begin,end)
		if turns[i]>.281 and i%4==1:
			_arrow(_place(a+axis*.39),axis,side)
		elif i%10==0 and mode==0:
			_post(a,axis,side)

func _crash(a:Vector3,b:Vector3,height:float):
	var from=a-pivot-Y*.23
	var to=b-pivot-Y*.23
	var up=Y*(height+.23)
	cell[2].append_array(PackedVector3Array([from,to,to+up,from,to+up,from+up]))

func _section(a,b,width,height,base,shade,material):
	var delta=b-a
	var rot=Basis(Y,atan2(delta.x,delta.z))*Basis(X,-atan2(delta.y,Vector2(delta.x,delta.z).length()))
	k.frame=Transform3D(rot,(a+b)*.5-pivot)
	k.b(Y*base,Vector3(width,height,delta.length()+.033),shade,material)
	k.at(-pivot)

func _parapet(a,b,begin,end):
	counter.stone_m+=roundi(a.distance_to(b))
	var tint=["c9bda8","c6b8a2","c9c0ad"][rng.randi_range(0,2)]
	_section(a,b,.46,1.07,.257,tint,"wall")
	_section(a,b,.547,.127,.832,"e2d4bd","walk")
	_section(a,b,.467,.029,.746,"766c61","base")
	if begin:k.b(a+Y*.491,Vector3(.54,1.203,.54),"c5b6a3","wall")
	if end:k.b(b+Y*.491,Vector3(.54,1.203,.54),"c5b6a3","wall")
	_crash(a,b,.896)

func _guard(a,b,axis,begin,end,i):
	counter.rail_m+=roundi(a.distance_to(b))
	# Galvanized W-profile with bolt heads, returns and reflectors.
	_section(a,b,.063,.261,.641,"9daba9","steel")
	for rise in [.531,.751]:
		var away=axis*.045
		_section(a-away,b-away,.131,.071,rise,"b9c5c5","steel")
	k.b(a+axis*.079+Y*.331,Vector3(.129,.951,.128),"747c7b","steel")
	k.b(a-axis*.071+Y*.636,Vector3(.051,.059,.051),"797f7f","base","pipe")
	if i%3==1:
		k.b(a+Y*.852,Vector3(.136,.151,.146),"3c4444","base")
		k.b(a+Y*.845,Vector3(.149,.083,.154),"ffad54","lamp_east")
	if begin:k.b(a+Y*.552,Vector3(.328,.476,.337),"c3c8bf","steel","pipe")
	if end:k.b(b+Y*.509,Vector3(.352,.574,.357),"c0c4b9","steel","pipe")
	_crash(a,b,.789)

func _fence(a,b,axis,begin,end):
	counter.timber_m+=roundi(a.distance_to(b))
	var hue=["937352","825b3b","785439","97734a"][rng.randi_range(0,3)]
	var mid=_place((a+b)*.5)
	var top=rng.randf_range(.991,1.174)
	for q in [a,mid]:
		k.b(q+Y*(top*.449),Vector3(.147,top+.227,.147),hue,"board","taper")
	if end:k.b(b+Y*.439,Vector3(.146,1.31,.146),hue,"board","taper")
	for rise in [.411,.874]:
		var shift=Y*rise-axis*.076
		k.beam(a+shift,mid+shift,.109,"be976d","board","box")
		k.beam(mid+shift,b+shift,.109,"b38d5f","board","box")
	if begin:k.beam(a+Y*.87,mid+Y*.121,.081,hue,"board")
	if end:k.beam(mid+Y*.121,b+Y*.879,.081,hue,"board")
	_crash(a,b,.916)

func _post(p,axis,side):
	counter.reflectors+=1
	k.at(p-pivot,atan2(-axis.z,axis.x))
	k.b(Y*.341,Vector3(.139,.914,.113),"eaeade","base")
	k.b(Y*.873,Vector3(.141,.214,.115),"292e32","base")
	k.b(Y*1.01,Vector3(.14,.086,.114),"f3eee1","base","box",Vector3(0.,0.,.184*side))
	for face in [-1.,1.]:
		k.b(Y*.869+Z*face*.063,Vector3(.073,.123,.014),"f74f31" if face<.0 else "fff0b8","tail_east" if face<.0 else "lamp_east")
	k.at(-pivot)

func _arrow(p,axis,side):
	counter.arrows+=1
	k.at(p-pivot,atan2(-axis.z,axis.x)+.21*side)
	k.b(Y*.886,Vector3(.084,1.956,.084),"828c91","steel","pipe")
	k.b(Y*1.704,Vector3(.963,.871,.057),"696d69","steel")
	for face in [-1.,1.]:
		k.b(Y*1.704+Z*face*.031,Vector3(.921,.826,.017),"e9e7db","base")
		for i in [-1.,1.]:
			k.b(Y*(1.704+.168*i)+Z*face*.048,Vector3(.751,.168,.019),"b43424","base","box",Vector3(.0,.0,.581*i))
	k.at(-pivot)

func _finish(output):
	for key in cells:
		var row=cells[key]
		var sections=[]
		for kind in row[1]:
			var info=kind.split(":")
			var parts=row[1][kind]
			var buffer=PackedFloat32Array()
			buffer.resize(parts.size()*16)
			for j in parts.size():
				var transform=parts[j][0]
				var b=transform.basis
				var p=transform.origin
				var tint:Color=parts[j][1]
				var slot=j<<4
				for i in 3:
					buffer[slot]=b.x[i]
					buffer[slot+1]=b.y[i]
					buffer[slot+2]=b.z[i]
					buffer[slot+3]=p[i]
					slot+=4
				for i in 4:buffer[slot+i]=tint[i]
			counter.parts+=parts.size()
			var reach=487. if info[0] in ["board","wall","steel","walk"] else 317.
			if info[0]=="vine":reach=77. if info[1]=="bunch" else 287.
			sections.append([info[0],info[1],buffer,reach])
		records[key]=[row[0],sections,row[2]]
	var archive=Resource.new()
	archive.set_meta("verges",records)
	archive.set_meta("counts",counter)
	var target=output.replace(".res","_staging.res") if "staging" in OS.get_cmdline_user_args() else output
	var code=ResourceSaver.save(archive,target,ResourceSaver.FLAG_COMPRESS)
	print(records.size()," cells ",counter," exported ",code)
