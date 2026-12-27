extends "res://tools/east29_traffic_forms.gd"
# Bake the already licensed Rocketbox rigs in articulated seated poses.
# No runtime skeletons, physics nodes or per-vehicle animation clips.
# Authoring space follows the source (+Z forward, left hand at +X).
const REVERSE=Basis(Vector3(-1.,.0,.0),Vector3(.0,1.,.0),Vector3(.0,.0,-1.))
const POSES={
	"bus_driver":[.091,Vector3(.223,.222,.56),Vector3(.146,-.503,.502),.0],
	"sedan_driver":[.192,Vector3(.198,.305,.671),Vector3(.143,-.291,.654),.0],
	"rider":[.173,Vector3(.307,.304,.609),Vector3(.172,-.449,.319),-.043],
	"trike":[.118,Vector3(.359,.301,.492),Vector3(.249,-.451,.322),.042],
	"reader":[.133,Vector3(.063,.113,.34),Vector3(.133,-.418,.384),.32],
	"traveller":[-.012,Vector3(.122,.089,.356),Vector3(.107,-.407,.401),-.483]
}
var source
var rest={}
var movement={}
var sk
var origin=Vector3.ZERO
var materials={}
var current
var stance
var posture
var rider_face

func build():
	for actor in ["ethan","mei"]:
		source=load("res://assets/locals/"+actor+".glb").instantiate()
		sk=source.find_children("*","Skeleton3D",true,false)[0]
		for j in sk.get_bone_count():
			var key=key_of(j)
			rest[key]=sk.get_bone_global_rest(j).origin
		origin=rest.Hips
		for role in POSES:
			if (actor=="mei")!=(role=="traveller"):continue
			current=role
			stance=POSES[role]
			_pose()
			data[role]=_mesh()
			if role in ["rider","trike"]:
				_protection(role=="rider")
				piece(role+"_gear")
				if role=="rider":
					_protection(false)
					piece("commuter_gear")
		source.free()
	return data

func key_of(j):
	return String(sk.get_bone_name(j)).trim_prefix("mixamorig_")

func _pivot(key,position,rotation):
	movement[key]=Transform3D(rotation,position-rotation*rest[key])

func _point(key):
	return movement[key]*rest[key]

func _pose():
	movement.clear()
	posture=Basis(X,stance[0])
	var upper=Transform3D(posture,-(posture*origin))
	for j in sk.get_bone_count():movement[key_of(j)]=upper
	var head=upper*rest.Head
	var turn=Basis(UP,stance[3])*Basis(X,(.351 if current=="reader" else .022))
	var skull=Transform3D(turn,head-turn*rest.Head)
	for j in sk.get_bone_count():
		var k=j
		while k!=-1 and k!=13:k=sk.get_bone_parent(k)
		if k==13:movement[key_of(j)]=skull
	rider_face=head
	for side in [-1.,1.]:
		var prefix="Left" if side>0. else "Right"
		var hip=rest[prefix+"UpLeg"]-origin
		var ankle=stance[2]*Vector3(side,1.,1.)
		var ankle_at=solve(prefix+"UpLeg",prefix+"Leg",prefix+"Foot",hip,ankle,Vector3(side*.213,.18,1.))
		var shoe=Basis(UP,.123*side)*Basis(X,-.163 if "driver" in current else .0)
		_pivot(prefix+"Foot",ankle_at,shoe)
		movement[prefix+"ToeBase"]=movement[prefix+"Foot"]
		var shoulder=upper*rest[prefix+"Arm"]
		var target=stance[1]*Vector3(side,1.,1.)
		var lap=current in ["reader","traveller"]
		if lap:target.y+=side*.014
		var direction=Vector3(-.136*side,.351,1.).normalized()
		if lap:direction=Vector3(-.621*side,-.306,1.).normalized()
		elif current in ["rider","trike"]:direction=Vector3(-.191*side,-.113,1.).normalized()
		var wrist=target-direction*.097+UP*.023
		var pole=Vector3(.25*side,-1.,-.481)
		var reached=solve(prefix+"Arm",prefix+"ForeArm",prefix+"Hand",shoulder,wrist,pole)
		var name=prefix+"Hand"
		var middle=rest[name+"Middle1"]-rest[name]
		var lateral=rest[name+"Index1"]-rest[name+"Pinky1"]
		var desired=Vector3(-side,.053,.0) if current in ["rider","trike"] or lap else Vector3(-.184*side,1.,.0)
		var rot=_basis(direction,desired)*_basis(middle,lateral).transposed()
		_pivot(name,reached,rot)
		for suffix in ["Thumb","Index","Middle","Ring","Pinky"]:
			var parent=name
			for j in [1,2,3]:
				var bone=name+suffix+str(j)
				if not rest.has(bone):continue
				var position=movement[parent]*rest[bone]
				var curl=Basis.IDENTITY
				if not lap and suffix!="Thumb":
					var axis=desired.normalized()
					curl=Basis(axis,-side*(.267 if j==1 else .711))
				_pivot(bone,position,curl*movement[parent].basis)
				parent=bone

func _basis(a,b):
	var x=a.normalized()
	var y=b.slide(x).normalized()
	return Basis(x,y,x.cross(y))

func solve(first,second,third,start,target,pole):
	var a=rest[second]-rest[first]
	var b=rest[third]-rest[second]
	var axis=(target-start).normalized()
	var distance=clampf(target.distance_to(start),absf(a.length()-b.length())+.019,a.length()+b.length()-.004)
	var along=(distance*distance+a.length_squared()-b.length_squared())/(2.*distance)
	var reach=sqrt(maxf(.0,a.length_squared()-along*along))
	var middle=start+axis*along+pole.slide(axis).normalized()*reach
	var end=start+axis*distance
	_pivot(first,start,Basis(Quaternion(a.normalized(),(middle-start).normalized())))
	_pivot(second,middle,Basis(Quaternion(b.normalized(),(end-middle).normalized())))
	return end

func _mesh():
	var mesh=ArrayMesh.new()
	for part in source.find_children("*","MeshInstance3D",true,false):
		if current in ["rider","trike"] and part.name=="Hair":continue
		var binds=[]
		for j in part.skin.get_bind_count():
			var key=String(part.skin.get_bind_name(j)).trim_prefix("mixamorig_")
			binds.append(movement[key])
		var arrays=part.mesh.surface_get_arrays(0)
		var skin=arrays[Mesh.ARRAY_BONES]
		var weights=arrays[Mesh.ARRAY_WEIGHTS]
		var verts=arrays[Mesh.ARRAY_VERTEX]
		var normal=arrays[Mesh.ARRAY_NORMAL]
		var tangent=arrays[Mesh.ARRAY_TANGENT]
		for i in verts.size():
			var v=verts[i]
			var nrm=normal[i]
			var t=Vector3.ZERO
			if tangent!=null:t=Vector3(tangent[i*4],tangent[i*4+1],tangent[i*4+2])
			var p=Vector3.ZERO
			var d=Vector3.ZERO
			var e=Vector3.ZERO
			var strength=.0
			for k in 4:
				var j=i*4+k
				if weights[j]<.000001:continue
				var xf=binds[skin[j]]
				strength+=weights[j]
				p+=(xf*v)*weights[j]
				d+=xf.basis*nrm*weights[j]
				e+=xf.basis*t*weights[j]
			assert(strength>.8)
			verts[i]=REVERSE*(p/strength)
			normal[i]=REVERSE*d.normalized()
			if tangent!=null:
				e=REVERSE*e.normalized()
				tangent[i*4]=e.x
				tangent[i*4+1]=e.y
				tangent[i*4+2]=e.z
		arrays[Mesh.ARRAY_VERTEX]=verts
		arrays[Mesh.ARRAY_NORMAL]=normal
		arrays[Mesh.ARRAY_TANGENT]=tangent
		for slot in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):arrays[slot]=null
		arrays[Mesh.ARRAY_BONES]=null
		arrays[Mesh.ARRAY_WEIGHTS]=null
		var lods={}
		# Riders are visible above the far vehicle shell beyond the reach
		# of cabin occupants. Keep the original face, tangent and UV arrays
		# and add just two conservative distance index sets.
		if current in ["rider","trike"] and arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>1320:
			var gen=ImporterMesh.new()
			gen.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
			gen.generate_lods(40.,25.,[])
			for level in mini(2,gen.get_surface_lod_count(0)):
				var index=gen.get_surface_lod_indices(0,level)
				if index.size()<471:continue
				var valid=true
				for vertex in index:
					if vertex<0 or vertex>=verts.size():valid=false
				var error=gen.get_surface_lod_size(0,level)
				if valid and error<.131:lods[maxf(error*1.31,.044+.057*level)]=index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
		var mat=part.mesh.surface_get_material(0)
		if not materials.has(mat):materials[mat]=mat.duplicate()
		mesh.surface_set_material(mesh.get_surface_count()-1,materials[mat])
	return mesh

func _protection(delivery):
	var tint="f0b32c" if delivery else "ae402a"
	var head=rider_face+UP*.133-Z*.004
	push(REVERSE*head,REVERSE)
	var helmet=[]
	for entry in [[-.058,.123,.139],[-.021,.136,.151],[.032,.136,.155],[.081,.122,.142],[.112,.086,.103],[.129,.041,.053],[.133,.001,.001]]:
		var row=[]
		for j in 24:
			var a=TAU*j/24.
			var lip=smoothstep(.213,1.,sin(a))
			var y=entry[0]+lip*maxf(.0,.046-entry[0])*.853
			row.append(Vector3(entry[1]*cos(a),y,entry[2]*sin(a)))
		helmet.append(row)
	skin(helmet,tint,PAINT)
	cord(helmet[0],.0069,DARK,TYRE,5,true)
	cord(helmet[2],.0078,"f7d47b" if delivery else "eedcbd",REFLECTOR,5,true)
	var visor=[]
	for j in 3:
		var row=[]
		for i in 13:
			var a=.89*(i/6.-1.)
			row.append(Vector3(.143*sin(a),.019-.002*j-.014*absf(a),(.153+.017*j)*cos(a)))
		visor.append(row)
	skin(visor,DARK,TYRE,false)
	for side in [-1.,1.]:
		var strap=[Vector3(.118*side,-.038,.023),Vector3(.109*side,-.115,.041),Vector3(.066*side,-.211,.053),Vector3(.0,-.229,.069)]
		cord(strap,.008,DARK,CANVAS,6)
		bolt(strap[0]+X*side*.007,X*side,.013,STEEL)
	pop()
	if not delivery:return
	push(O,REVERSE*posture)
	var vest=[]
	for e in [[.036,.179,.151],[.061,.18,.15],[.144,.181,.153],[.228,.184,.147],[.307,.192,.152],[.36,.203,.155],[.429,.216,.159],[.486,.193,.128],[.541,.161,.083],[.551,.086,.071]]:
		var row=[]
		for j in 24:
			var a=j*TAU/24.
			var puff=1.+.032*sin(a*7.+e[0]*6.)
			row.append(Vector3(cos(a)*e[1]*puff,e[0],sin(a)*e[2]*puff-.012))
		vest.append(row)
	skin(vest,"e9ab2e",CANVAS)
	for band in [2,3]:
		var ring0=vest[band].duplicate()
		var ring1=vest[band].duplicate()
		for j in ring0.size():
			ring0[j]=ring0[j]*Vector3(1.011,1.,1.017)
			ring1[j]=ring0[j]+UP*.023
		skin([ring0,ring1],"d4d7ba",REFLECTOR)
	for j in [0,9]:cord(vest[j],.006,SEAL,CANVAS,4,true)
	for j in [3,9,15,21]:
		var line=[]
		for row in vest:line.append(row[j]*Vector3(1.014,1.,1.021))
		cord(line,.009,SEAL,CANVAS,6)
	pop()
