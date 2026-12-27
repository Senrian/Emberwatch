extends "res://scripts/east30_marches_tiles.gd"
func _init():
	super("res://assets/sunroad/","sun.land",Vector2(14336,-4096),Vector2(6144,11264),preload("res://scripts/sun_ground.gdshader"))
	root.name="Sunroad"
func build(land):
	super.build(land)
	land.ocean.set_shader_parameter("sunroad",texture)
func step(dt):
	refresh-=dt
	if refresh>0.:return
	refresh=.2
	var land=terrain.get_ref()
	if land:
		var wet=land.east.ground.get_shader_parameter("wetness")
		if wet!=null:ground.set_shader_parameter("wetness",wet)
