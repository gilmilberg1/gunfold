class_name Perf
extends Node
## Measures real frame times and lowers the 3D sharpness by itself when the phone can't keep up.

const STEPS := [1.0, 1.0, 0.85, 0.72]     # the first step only thins out smoke and smoothing, before any sharpness goes
var step := 0
var frames := PackedFloat32Array()     # frame lengths of the whole round, ms
var recent := PackedFloat32Array()
var fps_now := 60.0
var worst_now := 16.0
var most_monsters := 0
var auto_quality := true
var recording := false
var _slow := 0.0
var _clock := 0.0
var _last := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = Time.get_ticks_usec()

func start_round() -> void:
	frames.clear(); recent.clear(); most_monsters = 0; recording = true; _slow = 0.0

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if ms > 500.0:       # the app was in the background
		return
	recent.push_back(ms)
	if recording:
		frames.push_back(ms)
	_clock += ms
	if _clock >= 500.0:
		_clock = 0.0
		var total := 0.0
		worst_now = 0.0
		for v in recent:
			total += v
			worst_now = maxf(worst_now, v)
		fps_now = 1000.0 * recent.size() / total
		recent.clear()
		if auto_quality and recording:
			_slow = _slow + 0.5 if fps_now < 48.0 else 0.0
			if _slow >= 2.0 and step < STEPS.size() - 1:
				step += 1
				_slow = 0.0
				get_viewport().msaa_3d = Viewport.MSAA_DISABLED
				get_viewport().scaling_3d_scale = STEPS[step]

func summary() -> Dictionary:
	if frames.is_empty():
		return {"avg": 0.0, "low": 0.0, "sharp": STEPS[step], "monsters": most_monsters}
	var s := frames.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	var worst := s.slice(int(s.size() * 0.99))
	var w := 0.0
	for v in worst:
		w += v
	return {"avg": 1000.0 * s.size() / total, "low": 1000.0 * worst.size() / w, "sharp": STEPS[step], "monsters": most_monsters}
