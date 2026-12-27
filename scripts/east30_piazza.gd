extends RefCounted

# Local origin is at ground level. Stall customers stand at local Z=1.66,
# looking towards the market keeper at Z=-.56. The two sides remain open.
const FINISH=preload("res://scripts/east30_piazza_finish.gdshader")
const CANOPY=preload("res://scripts/east30_piazza_canopy.gdshader")
const MODELS="res://assets/east30_piazza/"
const VARIANTS=["fish","grapes","bread"]
const PRICES=[10,9,6]
const POSITIONS=[.122,2.198,4.292]
var space=Node3D.new()
var props=ShaderMaterial.new()
var cloth=ShaderMaterial.new()
var meshes:Dictionary={}
var boxes:Dictionary={}
var installed=false

func _init(parent:Node3D):
	space.name="IslandPiazza"
	parent.add_child(space)

func spec(kind:String)->Dictionary:
	if kind=="table":
		return {"size":Vector2(3.,3.),"height":1.45,"seats":seats()}
	if not VARIANTS.has(kind):return {}
	return {"size":Vector2(4.,3.2),"height":3.51,"entry":Vector3(.0,.0,1.66),
			"visitor":Vector3(.0,.0,1.66),"npc":Vector3(.0,.0,-.56),
			"counter":Vector3(.0,1.09,.683),"price":PRICES[VARIANTS.find(kind)]}

func seats()->Array:
	# Each yaw rotates local +Z towards the centre. Heights are seat
	# surfaces, without a player capsule or animation offset.
	var result=[]
	for angle in POSITIONS:
		result.append([Vector3(.92*sin(angle),.457,.92*cos(angle)),angle+PI])
	return result

func _prepare():
	if installed:return
	props.shader=FINISH
	cloth.shader=CANOPY
	props.set_shader_parameter("walnut",load("res://assets/wood_table_001_Diffuse.jpg"))
	props.set_shader_parameter("oxidised",load("res://assets/rusty_metal_02_Diffuse.jpg"))
	props.set_shader_parameter("chalk_words",ImageTexture.create_from_image(load(MODELS+"cards.res")))
	installed=true

func _part(body:StaticBody3D,key:String,radius:float,close_up:bool):
	if not meshes.has(key):meshes[key]=load(MODELS+key+".res")
	var art=MeshInstance3D.new()
	art.name="Produce" if close_up else "Woodwork"
	art.mesh=meshes[key]
	for k in art.mesh.get_surface_count():
		var finish=cloth if art.mesh.surface_get_name(k)=="awning" else props
		art.set_surface_override_material(k,finish)
	art.visibility_range_end=radius
	art.visibility_range_end_margin=4. if close_up else 13.
	if close_up:
		art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		art.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	body.add_child(art)

func _solid(body:StaticBody3D,p:Vector3,size:Vector3):
	if not boxes.has(size):
		var box=BoxShape3D.new()
		box.size=size
		boxes[size]=box
	var shape=CollisionShape3D.new()
	shape.shape=boxes[size]
	shape.position=p
	body.add_child(shape)

func _body(key:String,p:Vector3,yaw:float)->StaticBody3D:
	_prepare()
	var lot=StaticBody3D.new()
	lot.name="Bistro" if key=="table" else "Market_"+key
	lot.transform=Transform3D(Basis(Vector3.UP,yaw),p)
	space.add_child(lot)
	_part(lot,key,97. if key=="table" else 144.,false)
	_part(lot,key+"_close",29. if key=="table" else 37.,true)
	return lot

func place(p:Vector3,yaw:float,i:int)->StaticBody3D:
	if not is_instance_valid(space) or space.is_queued_for_deletion():return null
	var kind=posmod(i,VARIANTS.size())
	var lot=_body(VARIANTS[kind],p,yaw)
	_solid(lot,Vector3(.0,.497,.582),Vector3(3.221,1.114,.922))
	_solid(lot,Vector3(-1.519,1.233,-.11),Vector3(.18,2.612,.218))
	_solid(lot,Vector3(-1.503,.081,-.116),Vector3(.531,.291,.527))
	_solid(lot,Vector3(1.268,.267,-.263),Vector3(.853,.663,.608))
	return lot

func table(p:Vector3,yaw:float)->StaticBody3D:
	if not is_instance_valid(space) or space.is_queued_for_deletion():return null
	var lot=_body("table",p,yaw)
	# Keep the approach and all three chair centres free for sitting.
	var shape=CollisionShape3D.new()
	var stem=CylinderShape3D.new()
	stem.radius=.508
	stem.height=.818
	shape.shape=stem
	shape.position=Vector3(.0,.354,.0)
	lot.add_child(shape)
	return lot

func unload():
	if is_instance_valid(space) and not space.is_queued_for_deletion():space.queue_free()
	boxes.clear()
	meshes.clear()
	installed=false
	props=null
	cloth=null
