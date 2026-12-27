extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# A regular city lot may carry one additional close-up pass. Its geometry
# stays under the streamed Near item; detaching an interior removes both.
const EFFECT=preload("res://scripts/east29_structures_patina.gdshader")
const ROOT="res://assets/east29_buildings/patina_"
const FIRST=["arcade","office"]
const RANGE={
	"mart":41.,"shop":39.,"noodle":39.,"arcade":41.,"garage":41.,"clinic":47.,
	"slab":45.,"highrise":45.,"office":47.,"school":54.,"estate_gate":39.,"garage_ramp":35.
}
var material=ShaderMaterial.new()
var library:Dictionary={}
var loading:Dictionary={}
var pending:Dictionary={}
var streamed:=false
var ready:=false

static func resolve(mesh_id:String)->String:
	var prefix=mesh_id.trim_suffix("_near")
	var kind=prefix.get_slice("_v",0)
	if not RANGE.has(kind):return ""
	return kind if kind in FIRST else prefix

func _init(surface:ShaderMaterial,daylight_loss:float,background:bool=false):
	material.shader=EFFECT
	material.set_shader_parameter("metal_age",surface.get_shader_parameter("steel"))
	material.set_shader_parameter("timber",surface.get_shader_parameter("wood"))
	streamed=background
	if not streamed:
		_bind_mask(load(ROOT+"ink.res"))
	update(daylight_loss)

func _bind_mask(image:Image):
	if image:
		material.set_shader_parameter("lettering",ImageTexture.create_from_image(image))
		ready=true

func _request(key:String,type:String):
	if loading.has(key):return
	var path=ROOT+key+".res"
	if StreamJobs.request(path,type)==OK:
		loading[key]=path
	else:
		push_warning("Unable to request optional detail "+path)

func _fetch(key:String):
	var path=loading[key]
	if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return null
	loading.erase(key)
	return StreamJobs.take(path)

func mount(parent:MeshInstance3D,prefix:String):
	# Streaming catalogues prepare the shader during area setup. All bytes
	# of their lettering and mesh resources are still loaded on demand.
	if streamed and not ready:_request("ink","Image")
	if not library.has(prefix):
		if streamed:
			_request(prefix,"Mesh")
		else:
			library[prefix]=load(ROOT+prefix+".res")
	var piece=MeshInstance3D.new()
	piece.name="StreetDetail"
	if ready and library.has(prefix):
		piece.mesh=library[prefix]
	else:
		if not pending.has(prefix):pending[prefix]=[]
		pending[prefix].append(piece)
	piece.material_override=material
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.visibility_range_end=RANGE[prefix.get_slice("_v",0)]
	piece.visibility_range_end_margin=4.5
	piece.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(piece)

# Only optional pieces wait for threaded reads. Existing doorways, signs,
# geometry, physics and merchant interactions stay independent of the queue.
func pump():
	if loading.is_empty():return
	if loading.has("ink"):
		var image=_fetch("ink")
		if image:_bind_mask(image)
		# One upload per frame at first arrival, even after teleporting.
		if ready or loading.has("ink"):return
	for prefix in loading.keys():
		if ResourceLoader.load_threaded_get_status(loading[prefix])==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var geometry=_fetch(prefix)
		if geometry and ready:
			library[prefix]=geometry
			for piece in pending.get(prefix,[]):
				if is_instance_valid(piece) and not piece.is_queued_for_deletion():piece.mesh=geometry
		pending.erase(prefix)
		break

func close():
	# Release every threaded request, including one initiated in the last
	# game frame. A teleport only frees nodes and never waits for a request.
	for path in loading.values():
		StreamJobs.take(path)
	loading.clear()
	pending.clear()
	library.clear()

func update(amount:float):
	material.set_shader_parameter("darkness",clampf(amount,.0,1.))
