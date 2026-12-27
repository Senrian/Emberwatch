extends SceneTree
# Re-run after terrain, airfields, river masks, species or seeds change.
# godot --headless --script res://tools/bake_groves.gd -- --verify=groves
const Woods=preload("res://scripts/woodland.gd")
class Driver extends "res://scripts/game.gd":
	func verify():pass

func _initialize():
	bake.call_deferred()

func bake():
	if not "--verify=groves" in OS.get_cmdline_user_args():
		quit(2)
		return
	var game=Driver.new()
	root.add_child(game)
	game.frontier._build_section(0)
	var source=Woods.new(game.frontier.land,true)
	source.survey_groves()
	var raw=var_to_bytes(source.survey_data())
	if "--check" not in OS.get_cmdline_user_args():
		var out=FileAccess.open(Woods.SURVEY_PATH,FileAccess.WRITE)
		if not out:
			quit(3)
			return
		out.store_32(raw.size())
		out.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
		out.close()
	var replay=Woods.new(game.frontier.land,true)
	var ok=replay.read_survey() and var_to_bytes(replay.survey_data())==raw
	print("GROVES identical=",ok," items=",source.visited," collision cells=",source.near.size())
	quit(0 if ok else 1)
