extends "res://tools/east30_marches_verge.gd"
# The high winery's outer plots follow the contour of a south-facing
# slope. A strip stops at each rock step; a stony mule path separates
# the vineyard from the cypress rows and the asphalt.
const Coast=preload("res://scripts/east30_ibera.gd")
const Vines=preload("res://scripts/east30_ibera_trellis.gd")
var mask=Image.create(896,704,false,Image.FORMAT_R8)
var markers=[]

func _initialize():
	map=Coast.new(null)
	k=Parts.new(map.root)
	rng.seed=36483
	counter["vines"]=0
	counter["wires"]=0
	counter["fruit"]=0
	mask.fill(Color.BLACK)
	for i in 7:markers.append(Vector2(-1868.+i*6.,5061.+i*.71))
	for i in 7:markers.append(Vector2(-1823.+i*.31,4884.+i*6.))
	for i in 7:markers.append(Vector2(-1823.+i*.24,4963.+i*6.))
	for bounds in [[-2129.,-2052.],[-2044.,-1986.],[-1977.,-1911.],[-1903.,-1841.]]:
		for i in 12:
			var line=PackedVector3Array()
			var n=ceili((bounds[1]-bounds[0])/3.811)
			for j in n+1:
				var x=lerpf(bounds[0],bounds[1],float(j)/n)
				var z=5062.31+i*3.613+sin(.063*x)*1.621+.697*sin(.091*x+float(i)*.196)
				line.append(_place(Vector3(x,.0,z)))
			_strip(line,i==11)
	for bounds in [[4813.,4911.],[4961.,5021.]]:
		for i in 11:
			var line=PackedVector3Array()
			var n=ceili((bounds[1]-bounds[0])/3.831)
			for j in n+1:
				var z=lerpf(bounds[0],bounds[1],float(j)/n)
				var x=-1827.+i*3.71+sin(.042*z+float(i)*.091)*1.661
				line.append(_place(Vector3(x,.0,z)))
			_strip(line,i==10)
	var f=FileAccess.open(map.DIR+"vine_marks.land",FileAccess.WRITE)
	f.store_buffer(mask.get_data().compress(FileAccess.COMPRESSION_ZSTD))
	f.close()
	_finish(map.DIR+"terraces.res")
	map.root.free()
	quit()

func _valid(a:Vector3)->bool:
	if absf(a.x+1984.)<151. and absf(a.z-4936.)<119.:return false
	if map.trail(a.x,a.z)<13.:return false
	for m in markers:
		if m.distance_squared_to(Vector2(a.x,a.z))<8.41:return false
	return true

func _strip(line:PackedVector3Array,wall:bool):
	var use=[]
	for i in line.size()-1:
		var a=line[i]
		var b=line[i+1]
		var center=_place(a.lerp(b,.5))
		var slope=absf(b.y-a.y)
		var safe=_valid(a) and _valid(b) and _valid(center) and slope<1.07 and absf(center.y-(a.y+b.y)*.5)<.179
		use.append(safe)
	for i in line.size()-1:
		if not use[i]:continue
		var beginning=i==0 or not use[i-1]
		var end=i==line.size()-2 or not use[i+1]
		if beginning and end:continue
		var a=line[i]
		var b=line[i+1]
		var dir=(b-a)
		var side=Y.cross(dir).normalized()
		var height=1.817
		_start(a)
		k.b(a+Y*.864,Vector3(.099,height+.151,.091),"cbad84","board")
		if end:k.b(b+Y*.864,Vector3(.112,height+.157,.106),"aa895e","board")
		for up in [.717,1.47]:
			k.beam(a+Y*up,b+Y*up,.011,"826f5b","steel")
			counter.wires+=1
		_crash(a,b,1.31)
		_paint(a,b)
		if wall:
			var step=side*(1.43 if absf(side.x)>.7 else -1.43)
			var p=_place(a+step)
			var q=_place(b+step)
			_section(p,q,.526,.881,.147,"c1a38b","wall")
			_section(p,q,.579,.136,.611,"e1c8a8","walk")
			_crash(p,q,.741)
			counter.stone_m+=roundi(a.distance_to(b))
		for j in 2:
			var plant=_place(a.lerp(b,.25+.5*j))
			var growth=Basis(side*rng.randf_range(.837,1.041),Y*rng.randf_range(.883,1.047),dir*.268)
			var tr=Transform3D(growth,plant)
			var tint=Color(rng.randf(),rng.randf(),.0,1.)
			_write("vine"+str((i+j)%2),tr,tint)
			counter.vines+=1
			if rng.randf()<.249:
				var hook=Vines.HOOK if rng.randf()>.419 else Vines.PAIR
				var size=rng.randf_range(.791,1.034)
				var frame=Transform3D(Basis(Y,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*size),tr*hook)
				_write("bunch",frame,Color(rng.randf(),rng.randf(),.0,1.))
				counter.fruit+=1

func _write(kind:String,tr:Transform3D,tone:Color):
	var key="vine:%s:%d:%d"%[kind,floori(tr.origin.x/47.),floori(tr.origin.z/47.)]
	if not k.batches.has(key):k.batches[key]=[]
	tr.origin-=pivot
	k.batches[key].append([tr,tone])

func _paint(a:Vector3,b:Vector3):
	var origin=Vector2(-2176.,4768.)
	var lo=(Vector2(a.x,a.z)-origin)*2.
	var hi=(Vector2(b.x,b.z)-origin)*2.
	var corner=(lo.min(hi)-Vector2.ONE*5.).floor()
	var finish=(lo.max(hi)+Vector2.ONE*5.).ceil()
	for j in range(int(corner.y),int(finish.y)+1):
		for i in range(int(corner.x),int(finish.x)+1):
			var p=Vector2(i+.5,j+.5)
			var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,lo,hi))
			var shade=(1.-smoothstep(2.16,4.27,d))*(.473+.527*(1.-smoothstep(.0,1.81,d)))
			if shade>mask.get_pixel(i,j).r:mask.set_pixel(i,j,Color(shade,.0,.0,1.))
