class_name Perf
extends Node
## Measures real frame times and lowers the 3D sharpness by itself when the phone can't keep up.

const STEPS := [1.0, 1.0, 0.85, 0.72]     # the first step only thins out smoke and smoothing, before any sharpness goes
var step := 0
var game
var frames := PackedFloat32Array()     # frame lengths of the whole round, ms
var recent := PackedFloat32Array()
var fps_now := 60.0
var worst_now := 16.0
var most_monsters := 0
var auto_quality := true
var recording := false
var slowest: Array = []        # the worst few frames of the round: [ms, what had just happened, monsters, effects in the air]
var _said: Array = []          # what happened since the last frame, in a word each
var _trace := "--trace" in OS.get_cmdline_user_args()
var told := 0                  # goes up whenever the numbers for the corner of the screen are new
var _slow := 0.0
var _clock := 0.0
var _last := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = Time.get_ticks_usec()

## names what a frame is busy with, so that the end screen can say what the slowest one was doing
func mark(what: String) -> void:
	if not _said.has(what): _said.push_back(what)

func start_round() -> void:
	_settle()
	slowest.clear(); frames.clear(); recent.clear(); most_monsters = 0; recording = true; _slow = 0.0

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if ms > 500.0:       # the app was in the background
		return
	recent.push_back(ms)
	if recording:
		frames.push_back(ms)
		if frames.size() > 2 and (slowest.size() < 6 or ms > slowest[-1][0]):
			slowest.push_back([ms, " ".join(_said), game.horde.n, game.fx.busy()]); slowest.sort_custom(func(a, b): return a[0] > b[0])
			if slowest.size() > 6: slowest.pop_back()
	if _trace and recording: print("FRAME %.2f %.1f %d %d %s" % [game.clock, ms, game.horde.n, game.fx.busy(), " ".join(_said)])
	_said.clear()
	_clock += ms
	if _clock >= 500.0:
		_clock = 0.0
		var total := 0.0
		worst_now = 0.0
		for v in recent:
			total += v
			worst_now = maxf(worst_now, v)
		fps_now = 1000.0 * recent.size() / total
		recent.clear(); told += 1
		if auto_quality and recording:
			_slow = _slow + 0.5 if fps_now < 48.0 else 0.0
			if _slow >= 2.0 and step < STEPS.size() - 1:
				_slow = 0.0
				_go(step + 1); mark("sharpness")

func summary() -> Dictionary:
	if frames.is_empty():
		return {"avg": 0.0, "low": 0.0, "sharp": STEPS[step], "monsters": most_monsters, "slow": "", "more": ""}
	var s := frames.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	var worst := s.slice(int(s.size() * 0.99))
	var w := 0.0
	for v in worst:
		w += v
	return {"avg": 1000.0 * s.size() / total, "low": 1000.0 * worst.size() / w, "sharp": STEPS[step], "monsters": most_monsters, "slow": _story(), "more": _phone(s)}

## what was going on in the slowest frames, for the small print of the end screen
func _story() -> String:
	var o: Array = []
	for f in slowest.slice(0, 3): o.push_back("%d ms %s (%d, %d)" % [roundi(f[0]), f[1] if f[1] != "" else "steady", f[2], f[3]])
	return "Slowest: " + ",  ".join(o)

func _hz() -> int:
	var r := DisplayServer.screen_get_refresh_rate()
	return roundi(r) if is_finite(r) and r > 0.0 else 0

func _phone(s: PackedFloat32Array) -> String:
	var over := 0
	for v in s: if v > 25.0: over += 1
	return "%d of %d frames over 25 ms, screen %d Hz, %s" % [over, s.size(), _hz(), RenderingServer.get_video_adapter_name()]

## A change of sharpness is itself a visible stop, so it should not have to be found out anew in the middle of every fight:
## each one begins with what the last one ended with, or one step better when that one ran without trouble.
func _settle() -> void:
	if not auto_quality: return
	if not _known: _known = true; _go(clampi(int(Arcade.saved("set", "step")), 0, STEPS.size() - 1)); return
	var good := 0
	for v in frames: if v < 20.0: good += 1
	if frames.size() > 1500 and good > frames.size() * 0.985 and step > 0 and not _tried: _go(step - 1); _tried = true
	Arcade._keep("set", "step", step)

func _go(to: int) -> void:
	if to == step and (to == 0 or get_viewport().scaling_3d_scale == STEPS[to]): return
	step = to
	if step > 0: get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = STEPS[step]

var _known := false
var _tried := false          # better once a sitting, or it would go up and down for ever
