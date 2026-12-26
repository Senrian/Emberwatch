extends RefCounted
# Single-player builds read an offline Apollo Config Service response. A launcher
# can atomically refresh this snapshot without shipping service credentials.
const SNAPSHOT = "user://apollo.application.json"
var prefix = "emberwatch.islands."

var values: Dictionary = {}

func _init(path: String = SNAPSHOT):
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("configurations") is Dictionary:
		values = data.configurations

func number(key: String, fallback: float, low: float, high: float) -> float:
	var raw = str(values.get(prefix + key, "")).strip_edges()
	if not raw.is_valid_float(): return fallback
	var n = float(raw)
	return n if is_finite(n) and n >= low and n <= high else fallback

var flash_seconds = 0.0
var pause_seconds = 0.0
var sweep_seconds = 0.0
var reach_m = 0.0
var gate_half_width_m = 0.0
var gold_seconds = 0.0
var lamp_parts = 0
var lamp_xp = 0
var circuit_parts = 0
var guide_m = 0.0
var approach_m = 0.0
var mooring_m = 0.0
var wake_intensity = 0.0

func islands():
	flash_seconds = number("flashSeconds", .65, .25, 3)
	pause_seconds = number("gapSeconds", .27, .1, 2)
	sweep_seconds = number("sweepSeconds", 14, 5, 90)
	reach_m = number("consoleReachMeters", 3.25, 1.65, 5)
	gate_half_width_m = number("gateWidthMeters", 50, 18, 72) * .5
	gold_seconds = number("goldSeconds", 205, 100, 600)
	lamp_parts = int(number("partsPerLamp", 24, 0, 500))
	lamp_xp = int(number("xpPerLamp", 90, 0, 1000))
	circuit_parts = int(number("firstFinishParts", 60, 0, 500))
	approach_m = number("pierFoamMeters",96.,90.,240.)
	mooring_m = number("mooringMeters",14.5,9.,18.)
	guide_m = number("shoreGuideMeters", 120, 100, 190)
	wake_intensity = number("wakeIntensity", 1., 0., 2.)
	return self
