extends SceneTree
# Read the original shop labels, glazing and fitted equipment at bake time.
# This keeps the baker independent of GPU state or exported project settings.
const Fixture=preload("res://tools/city29_fixture.gd")
func _initialize():
	run.call_deferred()

func run():
	var g=Fixture.new()
	root.add_child(g)
	g.build()
	var blocks=g.layout()
	for b in blocks:
		print("CITY29_BLOCK ",JSON.stringify(b))
	quit(0 if blocks.size()==12 else 1)
