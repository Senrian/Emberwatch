extends RefCounted
# Render resolution applies only to the 3D viewport. The HUD stays at native
# resolution. Sustained averages avoid switching modes on a loading hitch.
enum Mode { AUTO, QUALITY, FAST }
const LABELS = ["自动","高清","流畅"]
var mode = Mode.AUTO
var economy = false
var sample_seconds = 0.
var frames = 0
var good_seconds = 0.
var settings = preload("res://scripts/apollo.gd").new()
var fps_limit = 0
var window_s = 0.
var recover_s = 0.
var slow_fps = 0.
var stable_fps = 0.
var max_pixels = 0.
var fast_scale = 0.
var fast_lod = 0.
var shadow_m = 0.
var far_m = 0.
var fleet_m = 0.
var shore_rocks_m = 0.
var shore_grass_m = 0.

func _init():
	var cfg = settings
	cfg.prefix = "emberwatch.display."
	fps_limit = int(cfg.number("frameLimitFps",120,30,240))
	window_s = cfg.number("sampleSeconds",4.,1.,30.)
	recover_s = cfg.number("recoverySeconds",maxf(window_s,24.),window_s,120.)
	slow_fps = minf(fps_limit*.8,cfg.number("reduceBelowFps",43.,20.,100.))
	stable_fps = maxf(slow_fps+1.,minf(fps_limit*.95,cfg.number("recoverAboveFps",58.,24.,144.)))
	max_pixels = cfg.number("automaticMegapixels",2.1,.7,12.)*1e6
	fast_scale = cfg.number("fastRenderScale",.72,.5,1.)
	fast_lod = cfg.number("fastLodPixels",2.4,1.,6.)
	shadow_m = cfg.number("fastFieldShadowMeters",112.,45.,220.)
	fleet_m = cfg.number("dockedShipsMeters",615.,250.,1000.)
	shore_rocks_m = cfg.number("rockDrawMeters",223.,120.,400.)
	shore_grass_m = cfg.number("beachGrassMeters",109.,50.,180.)
	far_m = cfg.number("stationDrawMeters",720.,400.,1400.)

func select(value):
	mode = clampi(int(value),Mode.AUTO,Mode.FAST)
	economy = mode==Mode.FAST
	sample_seconds = 0.
	frames = 0
	good_seconds = 0.

func scale_for(pixels):
	if mode==Mode.QUALITY:return 1.
	var base = fast_scale if economy else 1.
	return clampf(minf(base,sqrt(max_pixels/maxf(1.,pixels))),.5,1.)

func sample(dt):
	if mode!=Mode.AUTO or dt<=0.:return false
	sample_seconds += dt
	frames += 1
	if sample_seconds<window_s:return false
	var fps = frames/sample_seconds
	good_seconds = good_seconds+sample_seconds if fps>=stable_fps else 0.
	sample_seconds = 0.
	frames = 0
	if not economy and fps<slow_fps:
		economy = true
		return true
	if economy and good_seconds>=recover_s:
		economy = false
		good_seconds = 0.
		return true
	return false

func apply(g):
	g.fast = economy
	var viewport = g.get_viewport()
	viewport.scaling_3d_scale = scale_for(g.get_window().size.x*g.get_window().size.y)
	viewport.mesh_lod_threshold = fast_lod if economy else 1.
	g.city.env.ssao_enabled = not economy and RenderingServer.get_current_rendering_method()=="forward_plus"
	if not g.frontier.enabled:
		g.city.sun.directional_shadow_max_distance = 73 if economy else 151
