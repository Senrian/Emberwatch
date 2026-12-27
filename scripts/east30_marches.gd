extends "res://scripts/east30_marches_tiles.gd"
# Independent eastern frontier. All road, bridge and sample heights are
# world metres. The south and west edges reuse the adjoining samples.
const GROUNDS=preload("res://scripts/east30_marches_ground.gdshader")

func _init(_land):
	super("res://assets/east30_marches/","alps.land",Vector2(4096.,-4096.),Vector2(10240.,3072.),GROUNDS)
	root.name="AlpineMarches"

func build(land):
	super.build(land)
	for id in ["snow","drifts"]:ground.set_shader_parameter(id,land.ground.get_shader_parameter(id))
	bridge_art=preload("res://scripts/east30_marches_bridges.gd").new(self)
	verges=preload("res://scripts/east30_marches_verge.gd").new(bridge_art.k)
