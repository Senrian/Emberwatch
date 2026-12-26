extends RefCounted
# A tarn above sea level. The elevation map and the polygon for the atlas
# are produced together by tools/west.py.
const CENTER=Vector3(-2724.,72.,1056.)
const DIMENSIONS=Vector2(390.,636.)
const HILLS=preload("res://scripts/westalpine_lake.gdshader")
const ROW=4
const PLAYER_RINGS=4
const WAKE_COUNT=6
var world
var root=Node3D.new()
var water=ShaderMaterial.new()
var wakes=PackedVector4Array()
var cursor=0
var pool_cursor=PLAYER_RINGS
var cooldown=.0
var last=Vector3.INF
var current=Vector4.INF
var clock=.0
var quality=false

static func seed_hills(woodland):
	var stock=FileAccess.get_file_as_bytes("res://assets/west/forest.land").to_float32_array()
	for i in range(0,stock.size(),ROW):
		var x=stock[i]
		var z=stock[i+1]
		if woodland.env.trail(x,z)<6.54:continue
		woodland.add(int(stock[i+3]),Vector3(x,.0,z),stock[i+2],true)

static func water_bounds(x:float,z:float)->bool:
	return absf(x-CENTER.x)<DIMENSIONS.x*.5 and absf(z-CENTER.z)<DIMENSIONS.y*.5

static func meadow(x:float,z:float)->bool:
	if z< -700. and z> -821.:return Vector2(x+2692.,z+760.).length_squared()<56.*56.
	if z>165. and z<339.:return Vector2(x+2456.,z-252.).length_squared()<82.*82.
	if z>951. and z<1089.:return Vector2(x+2500.,z-1020.).length_squared()<65.*65.
	return false

func _init(w):
	world=w
	root.name="HighMeadows"
	world.root.add_child(root)
	water.shader=HILLS
	water.set_shader_parameter("elevation",w.land.ht_tex)
	water.set_shader_parameter("swell",load("res://assets/shoreline/eddies.res"))
	for j in WAKE_COUNT:wakes.append(Vector4(.0,.0,-1.,.0))
	water.set_shader_parameter("wakes",wakes)
	var sheet=PlaneMesh.new()
	sheet.size=DIMENSIONS
	sheet.subdivide_width=122
	sheet.subdivide_depth=198
	sheet.material=water
	var pool=MeshInstance3D.new()
	pool.mesh=sheet
	pool.position=CENTER
	pool.cast_shadow=0
	pool.extra_cull_margin=.34
	pool.visibility_range_end=3390.
	root.add_child(pool)
	quality=w.g.fast
	water.set_shader_parameter("economy",quality)

func wet_level(p:Vector3)->float:
	if not water_bounds(p.x,p.z):return -8.
	return CENTER.y if world.land.height(p.x,p.z)<CENTER.y+.96 else -8.

func stop():
	root.visible=false
	last=Vector3.INF
	cursor=0
	pool_cursor=PLAYER_RINGS
	cooldown=.0
	current=Vector4.INF
	for j in WAKE_COUNT:wakes[j].z=-1.
	water.set_shader_parameter("wakes",wakes)

# Two short ripples are reserved for swimming animals. The player's
# strokes keep their own slots, even if the swimmer is beside the bank.
func wake(at:Vector3,amplitude:float=.58):
	if not water_bounds(at.x,at.z):return
	if at.distance_squared_to(world.g.player.position)>1296.:return
	wakes[pool_cursor]=Vector4(at.x,at.z,.0,clampf(amplitude,.07,.91))
	pool_cursor+=1
	if pool_cursor==WAKE_COUNT:pool_cursor=PLAYER_RINGS

func step(dt:float):
	if not root.visible:root.visible=true
	clock+=dt
	if clock>.113:
		clock=.0
		var stage=world.weather
		var color=world.g.city.env.fog_light_color.srgb_to_linear()
		var phase=Vector4(color.r,color.g,color.b,stage.level)
		if current.distance_squared_to(phase)>.00001:
			current=phase
			water.set_shader_parameter("cloud",phase)
		if quality!=world.g.fast:
			quality=world.g.fast
			water.set_shader_parameter("economy",quality)
	var p=world.g.player.position
	var dirty=false
	# A swimmer's feet move about one metre below the surface. Measure
	# horizontal movement only, ignoring breathing and swim bob at rest.
	if water_bounds(p.x,p.z) and p.y>CENTER.y-1.18 and p.y<CENTER.y+.59:
		cooldown-=dt
		if cooldown<=0. and last.is_finite():
			var stride=Vector2(p.x-last.x,p.z-last.z)
			var speed=stride.length()/maxf(.001,dt)
			if speed>.16 and stride.length_squared()<9. and world.land.height(p.x,p.z)<CENTER.y-.024:
				var draft=smoothstep(.0,.91,CENTER.y-p.y)
				var trail=Vector2(p.x,p.z)-stride.normalized()*(.07+.21*draft)
				var weight=clampf(.19+.31*draft+speed*.129,.23,1.)
				wakes[cursor]=Vector4(trail.x,trail.y,.0,weight)
				cursor=(cursor+1)%PLAYER_RINGS
				cooldown=lerpf(.446,.264,smoothstep(.17,2.8,speed))
		last=p
	else:last=Vector3.INF
	for j in WAKE_COUNT:
		if wakes[j].z<.0:continue
		dirty=true
		wakes[j].z+=dt
		if wakes[j].z>1.18:wakes[j].z=-1.
	if dirty:water.set_shader_parameter("wakes",wakes)
