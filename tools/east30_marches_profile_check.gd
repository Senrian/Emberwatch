extends "res://tools/east30_ibera_check.gd"
# CPU checks for projected terrain triangles and the actual signed level
# cached in every bank mesh. Never loads the player's world.
const ROW=65
const ACROSS=64
const NUM=ROW*ROW
var worst_gap=.0
var shore_jobs=PackedInt32Array()
var near_water=INF
var shore_stones=0
var dry_count=0
var highest_span=.0

func _grid_id(u:Vector3):
	return roundi((u.x+128.)*.25)+ROW*roundi((u.z+128.)*.25)

func _triangle(a:int,b:int,c:int)->int:
	var lo=mini(a,mini(b,c))
	var hi=maxi(a,maxi(b,c))
	return lo*NUM*NUM+(a+b+c-lo-hi)*NUM+hi

func _morph_target(index:int,s:int)->Array:
	var x=index%ROW
	var z=index/ROW
	var edge=mini(mini(x,z),ACROSS-maxi(x,z))
	var dx=x%s
	var dz=z%s
	if edge==0 or (dx==0 and dz==0):return [index]
	if edge<=s:
		return [clampi(x-dx,s,ACROSS-s)+ROW*clampi(z-dz,s,ACROSS-s)]
	return [index+dx-dz*ROW,index-dx+dz*ROW]

func _xy(index:int)->Vector2:
	return Vector2(index%ROW,index/ROW)

func _triangles(large:Mesh,small:Mesh,step:int):
	var a=large.surface_get_arrays(0)
	var b=small.surface_get_arrays(0)
	var vv=a[Mesh.ARRAY_VERTEX]
	var ii=a[Mesh.ARRAY_INDEX]
	var parents={}
	var area=.0
	for k in range(0,ii.size(),3):
		var ids=[]
		for j in 3:ids.append(_grid_id(vv[ii[k+j]]))
		parents[_triangle(ids[0],ids[1],ids[2])]=true
		var signed=(_xy(ids[1])-_xy(ids[0])).cross(_xy(ids[2])-_xy(ids[0]))
		verify(signed>.0,"outward winding")
		area+=signed*.5
	verify(area==4096.,"whole patch retained")
	var target=[]
	var points=PackedVector2Array()
	var dest=PackedVector2Array()
	for p in b[Mesh.ARRAY_VERTEX]:
		var id=_grid_id(p)
		var pair=_morph_target(id,step)
		target.append(pair)
		points.append(_xy(id))
		dest.append((_xy(pair[0])+_xy(pair[-1]))*.5)
		if absf(p.x)>=127.999 or absf(p.z)>=127.999:verify(points[-1]==dest[-1],"border lock")
	var faces=b[Mesh.ARRAY_INDEX]
	var aligned=0
	for j in range(0,faces.size(),3):
		var keys=[]
		var moved=PackedVector2Array()
		for i in 3:
			var index=faces[j+i]
			for key in target[index]:
				if not key in keys:keys.append(key)
			moved.append(dest[index])
		for t in [.25,.5,.75,1.]:
			var p=points[faces[j]].lerp(moved[0],t)
			var q=points[faces[j+1]].lerp(moved[1],t)
			var r=points[faces[j+2]].lerp(moved[2],t)
			var turn=(q-p).cross(r-p)
			verify(turn>=.0,"no inversions")
			if t!=1. or turn<=.0:continue
			verify(keys.size()==3 and parents.has(_triangle(keys[0],keys[1],keys[2])),"coincident parent")
			aligned+=1
	print(4*step," m parent mesh ",ii.size()/3," triangles. ",aligned," children settle onto parents, ",faces.size()/3-aligned," border facets close.")

func _profiles(q):
	var full=PlaneMesh.new()
	full.size=Vector2.ONE*256.
	full.subdivide_depth=63
	full.subdivide_width=63
	_triangles(q.levels[0],q.levels[1],4)
	_triangles(q.levels[1],full,2)
	for mode in [false,true]:
		var limits=[.0,633.,267.] if mode else [.0,1596.,633.,267.,114.]
		var bands=q.LIGHT if mode else q.HIGH
		for lod in range(1,limits.size()):
			var b=bands[lod]
			verify(b.z<limits[lod]-36.,"end before crossing")
			if lod+1<limits.size():
				verify(b.y>limits[lod+1]+0.,"holds fine terrain")
		var eye=Vector2(-3657.33,6080.)
		for i in 129:
			var at=eye.lerp(Vector2(-3788.,6059.9),i/128.)
			var corner=(at/256.).floor()*256.
			var gap=eye.distance_to(eye.clamp(corner,corner+Vector2.ONE*256.))
			verify(gap<=bands[-1].y,"signal view unmodified")

func _streambanks(q,margin):
	for key in margin.frames:
		var row=margin.frames[key]
		var t=Time.get_ticks_usec()
		margin._activate(key)
		shore_jobs.append(Time.get_ticks_usec()-t)
		verify(margin.active.has(key),"wetland cell available")
		var tile=margin.active[key]
		var slots=row[3].decompress(64*row[2],FileAccess.COMPRESSION_DEFLATE).to_float32_array()
		var offset=0
		var index=0
		for species in row[1].size():
			var n=row[1][species]
			if n==0:continue
			var draw=tile.get_child(index)
			index+=1
			var start=offset*16
			offset+=n
			var roots=PackedVector3Array()
			var lo=Vector3.INF
			var hi=-Vector3.INF
			for a in range(start,offset*16,16):
				var p=tile.position+Vector3(slots[a+3],slots[a+7],slots[a+11])
				lo=lo.min(p)
				hi=hi.max(p)
				roots.append(p)
				if species>1:continue
				var level=maxf(q.SEA,q._sample(q.pools,p.x,p.z))
				var error=absf(p.y+slots[a+14]-level)
				near_water=minf(near_water,q.trail(p.x,p.z))
				worst_gap=maxf(worst_gap,error)
				verify(error<.012,"water line error "+str(error)+" at "+str(p))
				if slots[a+14]<-.15:dry_count+=1
				shore_stones+=1
			var center=(lo+hi)*.5
			for p in roots:
				var span=center.distance_to(p)
				highest_span=maxf(highest_span,span)
				verify(draw.visibility_range_end>span+margin.REACH[species]+3.,"no clipped reeds")
			verify(draw.multimesh.instance_count==roots.size(),"cell census")
		verify(index==tile.get_child_count(),"single draw per species")
		margin.stop()
		if shore_jobs.size()%16==0:await process_frame
	await process_frame

func _terrain(stage,coast:bool):
	root.add_child(stage)
	stage.setup()
	var q=stage.land.ibera if coast else stage.land.marches
	if coast:_profiles(q)
	var fields=Crops.new(stage)
	var woods=Canopy.new(stage,fields)
	await _streambanks(q,woods.estuaries if coast else woods.margins)
	woods.stop()
	q.stop()
	stage.free()
	await process_frame

func probe():
	await _terrain(Cove.new(),true)
	await _terrain(RidgeStage.new(),false)
	shore_jobs.sort()
	print(shore_stones," wet surfaces, ",dry_count," dry stones. Maximum plane error ",worst_gap," m. Nearest road ",near_water," m. Maximum bank extent ",highest_span," m.")
	print("Bank activation ",shore_jobs.size()," jobs. CPU p50/p95/p99/max (us) ",shore_jobs[shore_jobs.size()/2]," / ",shore_jobs[int(.95*shore_jobs.size())]," / ",shore_jobs[int(.99*shore_jobs.size())]," / ",shore_jobs[-1])
	print("Profile checks ",passed," passed, ",failed," failed")
	quit(1 if failed else 0)
