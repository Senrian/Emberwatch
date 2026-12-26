extends MultiMeshInstance3D
# Short bursts shed by the otter at the actual water line. The node has no
# automatic processing, so pausing and camera mode freeze the drops, too.
const COUNT=19
var origins=PackedVector3Array()
var velocities=PackedVector3Array()
var radii=PackedFloat32Array()
var rng=RandomNumberGenerator.new()
var clock=.0
var floor_y=.0

func _init():
	top_level=true
	visible=false
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end=17.2
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.81,.887,.91,.68)
	glass.roughness=.105
	glass.metallic=.085
	glass.metallic_specular=.831
	var bead=SphereMesh.new()
	bead.radius=.5
	bead.height=1.
	bead.radial_segments=6
	bead.rings=3
	bead.material=glass
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=bead
	multimesh.instance_count=COUNT
	multimesh.visible_instance_count=0
	multimesh.custom_aabb=AABB(Vector3(-1.8,-.9,-1.8),Vector3(3.6,1.9,3.6))
	rng.seed=7184301
	origins.resize(COUNT)
	velocities.resize(COUNT)
	radii.resize(COUNT)

func shed(at:Vector3,direction:Vector3,surface:float,pace:float,shake:bool,span:float):
	global_position=at
	floor_y=surface-at.y
	clock=.0
	var left=direction.cross(Vector3.UP)
	for i in COUNT:
		var ray=left*(-1. if i%2 else 1.)
		var along=rng.randf_range(-.201,.353)
		var spread=rng.randf_range(.051,.145)
		var offset=Vector3.UP*rng.randf_range(.0,.053)
		origins[i]=(offset+direction*along+ray*spread)*span
		var across=rng.randf_range(.48,1.62)*(1.48 if shake else 1.)
		var up=rng.randf_range(-.46,1.25) if shake else rng.randf_range(.74,1.88)
		var push=.053 if shake else pace*rng.randf_range(.13,.67)
		velocities[i]=(ray*across+Vector3.UP*up+direction*push)*sqrt(span)
		radii[i]=rng.randf_range(.0039,.0117)*span*(.77 if shake else 1.)
	visible=true
	tick(.016)

func tick(dt:float):
	if not visible:return
	clock+=dt
	var n=0
	for i in COUNT:
		var t=clock-.011*(i%6)
		if t<.0:continue
		var point=origins[i]+velocities[i]*t-Vector3.UP*4.905*t*t
		if point.y<floor_y:continue
		var dir=velocities[i]-Vector3.UP*(9.81*t)
		var size=radii[i]*(1.-smoothstep(.328,.476,t))
		if size<.0012:continue
		var linear=Basis(Quaternion(Vector3.UP,dir.normalized())).scaled_local(Vector3(size,size*(1.+dir.length()*.42),size))
		multimesh.set_instance_transform(n,Transform3D(linear,point))
		n+=1
	multimesh.visible_instance_count=n
	visible=n>0 or clock<.076
