extends SceneTree
# Face joints for a handful of high ridges, surveyed on the same four
# metre height field as the playable road. These are solid local inserts.
# Their margins are buried, and the steep edge of each joint is walkable
# wherever the player's normal floor-angle test accepts it.
const FILE="res://assets/east29_fields/lips.res"
const W=preload("res://scripts/east29_plan.gd").COLS
const H=preload("res://scripts/east29_plan.gd").ROWS
const UNIT=2.
const PANEL=40.
const BANKS=[
	[6896,5535,216,67,.14],
	[7216,5437,107,109,-.48],
	[2076,5124,144,97,.71],
	[6804,5357,156,84,.29],
	[8864,4512,146,191,-.33],
	[5232,5344,137,106,.67],
	[5468,-713,216,197,.267],
	[6292,-779,234,219,-.164],
	[4852,-683,209,197,.15],
	[8952,-301,264,204,-.437],
	[6788,-486,189,144,.271],
	[7048,-762,281,179,.11],
	[10232,-728,143,102,-.59],
	[11264,-695,128,144,.237],
	[12144,-588,112,131,-.53],
	[13689,-572,97,139,.761],
	[12424,2416,107,118,.193],
	[13317,3057,119,127,.489],
	[12416,3734,101,142,-.214],
	[12818,5290,97,131,-.381]
]
var exposure=FastNoiseLite.new()
var cell=FastNoiseLite.new()
var volume=FastNoiseLite.new()
var trail:PackedByteArray
var heights:PackedFloat32Array
var outlets=[]
var pads=[]
var models=[]
var plates={}
var vertices=0
var faces=0

func _initialize():
	var a=FileAccess.open("res://assets/east29/delta.land",FileAccess.READ)
	a.seek((W-1)*4)
	heights=a.get_buffer(4*W*H).to_float32_array()
	trail=a.get_buffer(W*H)
	a.close()
	var lines=JSON.parse_string(FileAccess.get_file_as_string("res://assets/east29/roads.trail"))
	for pad in lines.pads:pads.append(Rect2(pad[0]-pad[2],pad[1]-pad[3],pad[2]*2.,pad[3]*2.).grow(8.))
	for d in lines.bridges:outlets.append(Rect2(Vector2(d[0],d[1]),Vector2.ZERO).expand(Vector2(d[2],d[3])).grow(d[7]*.5+6.))
	exposure.seed=271
	exposure.fractal_octaves=4
	exposure.frequency=.041
	volume.seed=441
	volume.fractal_octaves=2
	volume.frequency=.174
	cell.seed=224
	cell.noise_type=FastNoiseLite.TYPE_CELLULAR
	cell.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
	cell.fractal_octaves=1
	cell.frequency=.079
	for region in BANKS:build(region)
	var object=Resource.new()
	object.set_meta("fitted",models)
	# Collision panels use the actual visible faces, split independently
	# of art direction to bound BVH construction while crossing a ridge.
	var archive={}
	for key in plates:
		var raw=plates[key].to_byte_array()
		archive[key]=[raw.size(),raw.compress(FileAccess.COMPRESSION_ZSTD)]
	object.set_meta("panels",archive)
	object.set_meta("panel_width",PANEL)
	var status=ResourceSaver.save(object,FILE,ResourceSaver.FLAG_COMPRESS)
	print("Facework ",status,". ",models.size()," formations, ",vertices," vertices, ",faces," faces, ",archive.size()," panels")
	quit(status)

func height(x:float,z:float)->float:
	var u=x*.25
	var v=(z+1024.)*.25
	var i=int(u)+int(v)*W
	u-=int(u)
	v-=int(v)
	return 4.*lerpf(lerpf(heights[i],heights[i+1],u),lerpf(heights[i+W],heights[i+W+1],u),v)

func build(region:Array):
	var center=Vector3(region[0],.0,region[1])
	var rx=region[2]
	var rz=region[3]
	var north=region[1]<0.
	var spin=region[4]
	var shore=Vector2(cos(spin),sin(spin))
	var nx=ceili(rx/UNIT)
	var nz=ceili(rz/UNIT)
	var stride=nx*2+1
	var total=stride*(nz*2+1)
	var alt=PackedFloat32Array()
	var paint=PackedColorArray()
	var points=PackedVector3Array()
	var normals=PackedVector3Array()
	var lookup=PackedInt32Array()
	var use=PackedByteArray()
	alt.resize(total)
	paint.resize(total)
	points.resize(total)
	normals.resize(total)
	lookup.resize(total)
	use.resize(total)
	lookup.fill(-1)
	for j in range(-nz,nz+1):
		for i in range(-nx,nx+1):
			var index=(i+nx)+(j+nz)*stride
			var q=Vector2(i*UNIT,j*UNIT)
			# A small jitter breaks the rectangular grid across the shelf.
			q+=Vector2(sin(i*.731+j*1.74),cos(j*.671+i*1.836))*.297
			var x=center.x+q.x
			var z=center.z+q.y
			var h=height(x,z)
			var terrain=Vector3(x,h,z)
			points[index]=terrain-center-Vector3.UP*1.19
			paint[index]=Color(.486,.53,.26,.02)
			var edge=(q/Vector2(rx,rz)).length_squared()
			if edge>1. or h<8.53:continue
			var road=trail[roundi(x*.25)+W*roundi((z+1024.)*.25)]*.25
			if road<16.4:continue
			var allowed=true
			for site in pads:
				if site.has_point(Vector2(x,z)):allowed=false
			for mouth in outlets:
				if mouth.has_point(Vector2(x,z)):allowed=false
			if not allowed:continue
			var grad=Vector2(height(x+3.,z)-height(x-3.,z),height(x,z+3.)-height(x,z-3.))/6.
			var steep=smoothstep(.619,1.03,grad.length())
			if steep<.021:continue
			var reach=steep*(1.-smoothstep(.633,1.,edge))*smoothstep(16.4,27.,road)
			reach*=smoothstep(8.57,23.41,h)
			var horizontal=q.dot(shore)
			var blot=exposure.get_noise_3dv(terrain*Vector3(.87,1.13,.87))
			var tiny=volume.get_noise_3dv(terrain)
			var crack=1.+cell.get_noise_3dv(terrain*Vector3(1.,.581,1.))
			var rift=1.-smoothstep(.011,.219,crack)
			var band=(h+horizontal*spin+.917*blot+.361*tiny)*(.119 if north else .147)
			var step=fposmod(band,1.)
			var lip=smoothstep(.13,.32,step)*(1.-smoothstep(.539,.917,step))
			var loss=1.-smoothstep(.041,.163,absf(step-.117))
			var joint=1.-smoothstep(.0,.137,absf(sin(horizontal*.269+.0341*h+.131*tiny+blot*.227)))
			var relief=2.01+.27*steep+1.263*lip+blot*1.796
			relief+=tiny*.663-rift*1.497-joint*.969-loss*.847
			var delta=relief*reach+(reach-1.)*1.19
			alt[index]=clampf(delta,-1.19,5.19)
			points[index].y=h+alt[index]
			paint[index]=Color(clampf(.762+.234*reach+.13*tiny-.317*rift-.263*joint-.174*loss,.0,1.),
				clampf(crack,.0,1.),.5+.4*blot,.061 if north else .41)
			if delta>-.41:
				use[index]=1
	for j in range(1,nz*2):
		for i in range(1,nx*2):
			var at=i+j*stride
			var a=points[at+1]-points[at-1]
			var b=points[at+stride]-points[at-stride]
			normals[at]=b.cross(a).normalized()
	var idx=PackedInt32Array()
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var c=PackedColorArray()
	for j in range(1,nz*2-1):
		for i in range(1,nx*2-1):
			var a=j*stride+i
			var b=a+1
			var d=a+stride
			var e=d+1
			if not(use[a] or use[b] or use[d] or use[e]):continue
			var diagonal=absf(points[a].y-points[e].y)<absf(points[b].y-points[d].y)
			for at in ([a,b,e,a,e,d] if diagonal else [a,b,d,d,b,e]):
				if lookup[at]<0:
					lookup[at]=v.size()
					v.append(points[at])
					n.append(normals[at])
					c.append(paint[at])
				idx.append(lookup[at])
	if idx.size()<9:return
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_COLOR]=c
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	models.append([center,mesh])
	for k in range(0,idx.size(),3):
		var a=center+v[idx[k]]
		var b=center+v[idx[k+1]]
		var d=center+v[idx[k+2]]
		var q=(a+b+d)/3.
		var key=Vector2i(floori(q.x/PANEL),floori(q.z/PANEL))
		var origin=Vector3(key.x*PANEL,.0,key.y*PANEL)
		if not plates.has(key):plates[key]=PackedVector3Array()
		plates[key].append(a-origin)
		plates[key].append(b-origin)
		plates[key].append(d-origin)
	vertices+=v.size()
	faces+=idx.size()/3
	print("  ",center," ",v.size()," ",idx.size()/3)
