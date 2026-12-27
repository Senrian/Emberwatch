extends SceneTree
# Authoring build only. The player's first approach to downtown should
# never re-sample every road corner or search for all signal projections.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
func _initialize():
	var source=Flow.new(false)
	var data=Resource.new()
	for j in source.paths.size():data.set_meta("path_%d"%j,source.paths[j].record())
	if ResourceSaver.save(data,Flow.SURVEY,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var start=Time.get_ticks_usec()
	var live=Flow.new(true)
	print("Fast rebuild ",Time.get_ticks_usec()-start," us")
	var checks=0
	for j in live.paths.size():
		var a=source.paths[j]
		var b=live.paths[j]
		if not a.signals.size()==b.signals.size() or a.platforms.size()!=b.platforms.size():
			quit(1)
			return
		for k in range(0,a.points.size(),7):
			var s=a.distances[k]
			checks+=1
			if a.sample(s).distance_to(b.sample(s))>.003:
				quit(1)
				return
	print("Verified ",checks," positions and turns across ",live.paths.size()," streets")
	quit()
