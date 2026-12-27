extends RefCounted
# Modelling tools for craft29_bake.gd. All profiles and bends are sampled
# offline. A workshop piece is a single indexed surface, including its trim.
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const PLAIN=0
const WOOD=1
const METAL=2
const CERAMIC=3
const CANVAS=4
const LEATHER=5
const ROCK=6
const LEAF=7
const GLOW=8
const GLASS=9
const ROPE=10
const WATER=11
const SNOW=12
const PAPER=13
const BURN=14
const BATIK=15
const SCALE=16
const KELP=17
const NET=18
const FLESH=19
const VELLUM=20
const SCREEN=21
const WEAVE=22
const ROOF=23
const SMOKE=24
const GRIND=25
const ENAMEL=26
const HONEY=27
const SPARK=41
const FLAKE=42
const SHARD=43
const BEE=44

var positions=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var tags=PackedVector2Array()
var coords=PackedVector2Array()
var indices=PackedInt32Array()
var basis=Transform3D.IDENTITY
var layer=0.
var gate=.0
var rng=RandomNumberGenerator.new()
var stack=[]

func _init():
	rng.seed=291432

func push(p=O,r=Vector3.ZERO):
	stack.append(basis)
	basis=basis*Transform3D(r if r is Basis else Basis.from_euler(r),p)

func pop():
	basis=stack.pop_back()

func finish():
	if positions.is_empty():return null
	assert(stack.is_empty(),"Unbalanced craft modelling transforms")
	assert(indices.size()%3==0)
	var mesh=ArrayMesh.new()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=tags
	arrays[Mesh.ARRAY_TEX_UV2]=coords
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	positions=PackedVector3Array()
	normals=PackedVector3Array()
	colors=PackedColorArray()
	tags=PackedVector2Array()
	coords=PackedVector2Array()
	indices=PackedInt32Array()
	layer=0.
	gate=.0
	return mesh

# u is the tangent around a profile and v follows the spine. Godot uses
# clockwise front faces, so face indices are ordered v, u.
func skin(rows,tint,material,loop_u=true,loop_v=false,flip=false):
	var count=rows.size()
	var width=rows[0].size()
	var colour=tint if tint is Color else Color(tint)
	var start=positions.size()
	var tag=Vector2(float(material)+gate,layer)
	for j in count:
		var line=rows[j]
		var back=rows[posmod(j-1,count) if loop_v else maxi(0,j-1)]
		var next=rows[(j+1)%count if loop_v else mini(j+1,count-1)]
		for i in width:
			var l=line[posmod(i-1,width) if loop_u else maxi(i-1,0)]
			var r=line[(i+1)%width if loop_u else mini(i+1,width-1)]
			var tangent=r-l
			var before=line[i]-back[i]
			var after=next[i]-line[i]
			var direction=(before.normalized()+after.normalized()).normalized()
			if direction.length_squared()<.05:direction=after.normalized()
			var n=tangent.cross(direction).normalized()
			if n.length_squared()<.05:n=UP
			positions.append(basis*line[i])
			normals.append((basis.basis*(-n if flip else n)).normalized())
			colors.append(colour)
			tags.append(tag)
			coords.append(Vector2(float(i)/(width if loop_u else width-1),float(j)/(count if loop_v else count-1)))
	for j in count if loop_v else count-1:
		var a=start+j*width
		var b=start+((j+1)%count)*width
		for i in width if loop_u else width-1:
			var h=(i+1)%width
			if flip:
				indices.append_array(PackedInt32Array([a+i,a+h,b+i,a+h,b+h,b+i]))
			else:
				indices.append_array(PackedInt32Array([a+i,b+i,a+h,a+h,b+i,b+h]))

func perpendicular(axis):
	return axis.cross(Z if absf(axis.z)<.85 else UP).normalized()

func lathe(origin,axis,profile,tint,material,n=18,variation=0.,closed=false,aspect=1.):
	axis=axis.normalized()
	var axis_u=perpendicular(axis)
	var axis_v=axis.cross(axis_u)
	var spokes=PackedVector3Array()
	for i in n:
		var a=TAU*i/n
		var swell=1.+variation*(.5*sin(3*a+.47)+.26*sin(7*a+.02)+.22*sin(5*a+.9))
		spokes.append((axis_u*cos(a)*aspect+axis_v*sin(a))*swell)
	var rows=[]
	for j in profile:
		var row=PackedVector3Array()
		var p=origin+axis*j[0]
		for v in spokes:row.append(p+v*maxf(.000012,j[1]))
		rows.append(row)
	skin(rows,tint,material,true,closed)

func rod(a,b,r,tint,material=METAL,n=10,end=-1.,bevel=true):
	var d=b-a
	var len=d.length()
	if len<.000025:return
	if end<0:end=r
	var e=minf(minf(r,end)*.134,len*.26)
	var pr=[[0.,0.],[0.,r-e],[e,r],[len-e,end],[len,end-e],[len,0.]] if bevel else [[0.,r],[len,end]]
	lathe(a,d/len,pr,tint,material,n)

func ball(c,size,tint,material=PLAIN,n=10,variation=0.):
	var rows=[]
	var height=maxi(4,n/2)
	for j in range(height+1):
		var v=PI*(j/float(height)-.5)
		var row=PackedVector3Array()
		for i in n:
			var a=TAU*i/n
			var bump=1.+variation*(.42*cos(3*a+v*2)+.19*sin(7*a-v*5)+.38*sin(4*v+a))
			row.append(c+Vector3(cos(a)*maxf(.001,cos(v)),sin(v),-sin(a)*maxf(.001,cos(v)))*size*bump)
		rows.append(row)
	skin(rows,tint,material)

func ring(c,axis,r,gauge,tint,material=METAL,n=20,cross_steps=6,aspect=1.):
	var profile=[]
	for i in cross_steps:
		var t=TAU*i/cross_steps
		profile.append([gauge*sin(t),r+gauge*cos(t)])
	lathe(c,axis,profile,tint,material,n,0.,true,aspect)

# Parallel transport instead of aligning each ring independently. This keeps
# handles, cable coils and netting smooth when their tangent crosses vertical.
func cord(points,r,tint,material=ROPE,n=6,closed=false,end_radius=-1.):
	var rows=[]
	var axis_u=Vector3.ZERO
	var count=points.size()
	for j in count:
		var before=points[posmod(j-1,count) if closed else maxi(j-1,0)]
		var after=points[(j+1)%count if closed else mini(j+1,count-1)]
		var axis=(after-before).normalized()
		assert(not axis.is_zero_approx())
		axis_u=(axis_u-axis*axis_u.dot(axis)).normalized()
		if axis_u.length_squared()<.05:axis_u=perpendicular(axis)
		var axis_v=axis.cross(axis_u)
		var row=PackedVector3Array()
		var radius=lerpf(r,end_radius,j/float(count-1)) if end_radius>=0. else r
		for i in n:
			var a=TAU*i/n
			row.append(points[j]+(axis_u*cos(a)+axis_v*sin(a))*radius)
		rows.append(row)
	skin(rows,tint,material,true,closed)

func arc(c,u,v,start,end,radius,tint,material=METAL,n=20,sections=6):
	var points=PackedVector3Array()
	for i in n+1:
		var a=lerpf(start,end,float(i)/n)
		points.append(c+cos(a)*u+sin(a)*v)
	cord(points,radius,tint,material,sections)

# Eased corners and chamfered end grain for timber, chisel blocks and leather.
func plate(c,dimensions,rounding,tint,material=WOOD,facets=3):
	var h=dimensions*.5
	rounding=minf(rounding,minf(h.x,h.z)*.78)
	var e=minf(rounding*.44,h.y*.32)
	var rows=[]
	for f in [[-h.y,e,.001],[-h.y,e,.96],[-h.y,e,1.],[-h.y+e,0.,1.],[h.y-e,0.,1.],[h.y,e,1.],[h.y,e,.96],[h.y,e,.001]]:
		var row=PackedVector3Array()
		for s in 4:
			var x=1. if s==0 or s==3 else -1.
			var z=-1. if s<2 else 1.
			for j in facets+1:
				var a=PI*.5*(s+float(j)/facets)
				var dx=x*(h.x-rounding)+(rounding-f[1])*cos(a)
				var dz=z*(h.z-rounding)-(rounding-f[1])*sin(a)
				row.append(c+Vector3(dx*f[2],f[0],dz*f[2]))
		rows.append(row)
	skin(rows,tint,material)

func plank(a,b,width,depth,tint,material=WOOD):
	var axis=b-a
	var tr=Basis(Quaternion(X,axis.normalized()))
	push((a+b)*.5,tr)
	plate(O,Vector3(axis.length(),depth,width),minf(.006,minf(width,depth)*.22),tint,material,1)
	pop()
