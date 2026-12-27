extends SceneTree
# A 2.28 m tile of 36 staggered rice hills. Detail keeps the exact
# positions and bending axes of the panicle stems from the field mesh.
const DIR="res://assets/east29_fields/"
const Y=Vector3.UP
const TAU_STEP=2.3999632297
const SIZE=2.28
var rng=RandomNumberGenerator.new()
var v=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var hill_positions=PackedVector2Array()
var hill_root=Vector2.ZERO
var color=PackedColorArray()
var index=[]
var young=false
var micro=false
var green=Color("749344").srgb_to_linear()
var light=Color("cada56").srgb_to_linear()
var straw=Color("bb8734").srgb_to_linear()
var amber=Color("e7b449").srgb_to_linear()
var honey=Color("f1d272").srgb_to_linear()

func _initialize():
	for kind in 3:
		young=kind==1
		micro=kind==2
		rng.seed=73827
		v.clear()
		n.clear()
		uv.clear()
		hill_positions.clear()
		color.clear()
		index=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		for row in 6:
			for col in 6:hill(row,col)
		if not micro:
			cover(1,4)
			cover(2,4)
			cover(3,4)
			cover(4,2)
		save(["jingdao","yangmiao","panicle"][kind])
	quit()

func roll(a:float,b:float)->float:return rng.randf_range(a,b)
func ray(a:float)->Vector3:return Vector3(cos(a),.0,sin(a))

func add(p:Vector3,normal:Vector3,x:float,t:float,c:Color,family:float):
	v.append(p)
	n.append(normal.normalized())
	uv.append(Vector2(x,t))
	hill_positions.append(hill_root)
	color.append(Color(c.r,c.g,c.b,family))

func face(level:int,a:int,b:int,c:int):
	index[level].append(a)
	index[level].append(b)
	index[level].append(c)

func quad(level:int,a:int,b:int,c:int,d:int):
	face(level,a,c,b)
	face(level,c,d,b)

func save(tag:String):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_COLOR]=color
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=hill_positions
	arrays[Mesh.ARRAY_INDEX]=index[0]
	var m=ArrayMesh.new()
	var lod={.0073:index[1]} if micro else {.017:index[1],.039:index[2],.075:index[3],.206:index[4]}
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lod)
	m.resource_name=tag
	var status=ResourceSaver.save(m,DIR+tag+".res",ResourceSaver.FLAG_COMPRESS)
	print(tag," ",status," ",v.size()," vertices, ",index.map(func(k):return k.size()/3)," faces")

func hill(i:int,j:int):
	var q=Vector3((i-2.5)*SIZE/6.+roll(-.023,.023),-.082,(j-2.5)*SIZE/6.+roll(-.033,.033))
	hill_root=Vector2(q.x,q.z)
	var height=roll(.88,1.09)
	var turn=roll(.0,TAU)
	var shade=roll(.813,1.034)
	var count=7 if young else 8
	if young:height*=.319
	for blade in count:
		var heading=turn+TAU_STEP*blade+roll(-.37,.28)
		var dir=ray(heading)
		var h=height*roll(.79,1.097)
		var reach=roll(.113,.321) if not young else roll(.036,.138)
		var rise=roll(.063,.36)*height
		var tone=green.lerp(light if young else straw,roll(.29,.778))
		if micro==(blade>4 and not young):
			leaf(q+dir*.019,dir,h,reach,rise,shade*tone,blade)
	if young:return
	for k in 3:
		var dir=ray(turn+2.0944*k+roll(-.42,.37))
		var knee=q+Y*(height*roll(.816,.978))+dir*roll(.062,.118)
		var tip=knee+dir*roll(.15,.231)-Y*roll(.02,.152)
		var top=knee+dir*.135+Y*roll(.083,.153)
		var paint=amber.lerp(honey,roll(.061,.811))*shade
		if not micro and k<2:
			stalk(q,knee,dir,.009,.005,straw*shade,k==0)
			head(knee,top,tip,dir,paint,k)
		if micro:
			var resume=rng.state
			if k==2:
				stalk(q,knee,dir,.0071,.004,straw*shade,false)
				head(knee,top,tip,dir,paint,k)
			spikes(knee,top,tip,dir,paint,k)
			rng.state=resume

func leaf(root:Vector3,dir:Vector3,height:float,reach:float,dip:float,c:Color,order:int):
	var side=dir.cross(Y)
	var start=v.size()
	for k in 5:
		var t=k*.25
		var center=root+Y*(height*t-dip*t*t*t)+dir*reach*t*t
		var normal=(dir+Y*(.11+.87*t)).normalized()
		var half=(.0129 if young else .0187)*(1.-pow(t,3.67)*.978)
		var right=side.rotated(dir,t*.71)*half
		var ink=c*(.39+.61*smoothstep(.0,.83,t))
		add(center-right,normal,.0,t,ink,.147)
		add(center+right,normal,1.,t,ink,.147)
	for k in 4:
		var a=start+2*k
		quad(0,a,a+1,a+2,a+3)
	if micro:return
	if order<4:
		quad(1,start,start+1,start+4,start+5)
		face(1,start+4,start+5,start+8)
	if order==1 or order==3:
		face(2,start,start+1,start+8)
	if order==1 and not young:
		face(3,start,start+1,start+8)

func stalk(q:Vector3,top:Vector3,dir:Vector3,low:float,high:float,c:Color,keep:bool):
	var start=v.size()
	for d in [dir,dir.cross(Y)]:
		var normal=(Y*.26+d.cross(Y)).normalized()
		add(q-d*low,normal,.0,.0,c*.39,.348)
		add(q+d*low,normal,1.,.0,c*.43,.348)
		add(top-d*high,normal,.0,1.,c,.348)
		add(top+d*high,normal,1.,1.,c,.348)
		var a=v.size()-4
		quad(0,a,a+1,a+2,a+3)
	if keep:
		quad(1,start,start+1,start+2,start+3)
		face(2,start,start+1,start+3)

func arc(p:Vector3,q:Vector3,r:Vector3,t:float)->Vector3:
	return p.lerp(q,t).lerp(q.lerp(r,t),t)

func head(start:Vector3,high:Vector3,end:Vector3,axis:Vector3,ink:Color,order:int):
	var side=axis.cross(Y)
	var first=v.size()
	for k in 5:
		var t=k*.25
		var p=arc(start,high,end,t)
		var width=[.004,.017,.018,.014,.001][k]
		var normal=(Y+axis*t).normalized()
		var c=ink*(.7+.31*t)
		add(p-side*width,normal,.0,t,c,.541)
		add(p+side*width,normal,1.,t,c,.541)
	for j in 4:
		var a=first+j*2
		quad(0,a,a+1,a+2,a+3)
	for lod in [1,2]:
		if micro and lod==2:continue
		if order==1 and lod==2:continue
		quad(lod,first,first+1,first+4,first+5)
		face(lod,first+4,first+5,first+8)

func spikes(start:Vector3,top:Vector3,end:Vector3,axis:Vector3,ink:Color,order:int):
	var side=axis.cross(Y)
	for j in 7:
		var t=(j+roll(.21,.81))/8.
		var root=arc(start,top,end,t)
		var s=-1. if j%2 else 1.
		var offset=side*s*roll(.013,.034)+axis*.023-Y*roll(.021,.061)
		for k in 3:
			var center=root+offset*(k*.36+.3)
			var tip=center+axis*roll(.004,.019)-Y*roll(.005,.017)
			var normal=(Y*.71+side*s+axis*.41).normalized()
			var width=normal.cross(tip-center).normalized()*.0067
			var c=ink*roll(.66,1.11)
			var a=v.size()
			var peak=center.lerp(tip,.42)+normal*.003
			add(center-offset*.24,normal,.5,.0,c*.73,.55)
			add(peak-width,normal,.0,.43,c,.59)
			add(peak+width,normal,1.,.43,c,.59)
			add(tip,normal,.5,1.,c,.55)
			face(0,a,a+1,a+2)
			face(0,a+1,a+2,a+3)
			if k==0 or (order==2 and k==2):
				face(1,a,a+1,a+2)
				face(1,a+1,a+2,a+3)

func cover(level:int,side:int):
	var mark=v.size()
	for j in side+1:
		for i in side+1:
			var u=float(i)/side
			var t=float(j)/side
			var s=sin(PI*u)*sin(PI*t)
			var height=.748+.058*sin(TAU*t)+.079*s
			var c=amber.lerp(green,.239)
			if young:
				height=.192+.043*s
				c=green
			add(Vector3((u-.5)*SIZE,height,(t-.5)*SIZE),Y,u,t,c,.965)
	for j in side:
		for i in side:
			var a=mark+(side+1)*j+i
			quad(level,a,a+1,a+side+1,a+side+2)