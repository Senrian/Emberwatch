extends RefCounted
# The caller normally takes the completed resource in its next visibility
# window. A teleport or quitting on a bridge can skip that window entirely.
# Track outstanding requests (including multiple clients of the same path)
# so that every load token has a matching get before the engine exits.
static var pending={}

static func request(path:String,hint:String=""):
	var status=ResourceLoader.load_threaded_request(path,hint)
	if status==OK:pending[path]=pending.get(path,0)+1
	return status

static func take(path:String):
	if pending.has(path):
		pending[path]-=1
		if pending[path]<1:pending.erase(path)
	return ResourceLoader.load_threaded_get(path)

static func finish():
	for path in pending.keys():
		for i in pending[path]:
			if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:break
			ResourceLoader.load_threaded_get(path)
	pending.clear()
