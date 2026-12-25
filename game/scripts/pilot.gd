class_name Pilot
extends Node
## Plays by itself, for checks: godot --path game -- --auto [--shots=DIR] [--every=2.0] [--rounds=1] [--skill=1.0]

var game
var shots_dir := ""
var every := 2.0
var rounds := 1
var skill := 1.0
var _next := 0.0
var _think := 0.0
var _target := 0.0
var _i := 0
var _log := []
var _deep := -99.0
var from := 0.0
var to := 9999.0
var plan := ""             # test level: "left", "right" or "both" at the central meeting
var swap := 13.0           # "both": crosses to the truck when it is this many metres away
var gun := false           # takes the cannon instead of the soldiers
var react := 0.28          # seconds before it answers what it sees
var _seen_at := -1.0
var _seen := ""
var _saw := 0

## --seed=n: which of the endless runs to play
static func seed_() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="): return int(a.trim_prefix("--seed="))
	return 5

static func wanted() -> bool:
	return "--auto" in OS.get_cmdline_user_args()

func setup(g) -> void:
	game = g
	process_priority = -10
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots_dir = a.trim_prefix("--shots=")
		if a.begins_with("--every="): every = float(a.trim_prefix("--every="))
		if a.begins_with("--rounds="): rounds = int(a.trim_prefix("--rounds="))
		if a.begins_with("--skill="): skill = float(a.trim_prefix("--skill="))
		if a.begins_with("--plan="): plan = a.trim_prefix("--plan=")
		if a.begins_with("--swap="): swap = float(a.trim_prefix("--swap="))
		if a.begins_with("--react="): react = float(a.trim_prefix("--react="))
		if a == "--gun": gun = true
		if a.begins_with("--bench="): bench = float(a.trim_prefix("--bench="))
		if a.begins_with("--from="): from = float(a.trim_prefix("--from="))
		if a.begins_with("--to="): to = float(a.trim_prefix("--to="))
	game.perf.auto_quality = false
	if every <= 0.0: game.hud.fps.hide()       # numbers from a recording mean nothing
	if "--title" in OS.get_cmdline_user_args(): return
	_begin.call_deferred()
	(func(): game.audio._frame = 0; game.audio.log_it = "--sounds" in OS.get_cmdline_user_args()).call_deferred()
	if "--lose" in OS.get_cmdline_user_args():     # the end screen of a small game
		get_tree().create_timer(0.5).timeout.connect(func(): game.arcade.best = 520; game.arcade.score = 500; game.arcade.end("overrun"))
	if "--end" in OS.get_cmdline_user_args():      # straight to an end screen
		(func(): game.boss_down(Vector3(0, 1, -10)) if skill > 0.5 else game.crew_wiped()).call_deferred()

## the run starts as it does for a player: once everything has been drawn a first time behind the title
func _begin() -> void:
	while game._warm > 0: await get_tree().process_frame
	game.start()

## --bench=S: plays to second S, freezes, and times the drawing with each shader's things hidden in turn
var bench := -1.0
func _bench() -> void:
	var by := {}
	for n in game.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var m = n.material_override
		if m == null and n is MeshInstance3D and n.mesh: m = n.mesh.surface_get_material(0)
		if m == null and n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh: m = n.multimesh.mesh.surface_get_material(0)
		var key: String = n.get_class() if m == null or not (m is ShaderMaterial) else m.shader.resource_path.get_file()
		if not by.has(key): by[key] = []
		by[key].push_back(n)
	var full := await _time(14)
	print("BENCH all %.1f ms" % full)
	for key in by:
		for n in by[key]: n.visible = false
		print("BENCH %-24s %3d things  costs %.1f ms" % [key, by[key].size(), full - await _time(10)])
		for n in by[key]: n.visible = true
	game.hud.visible = false
	print("BENCH hud costs %.1f ms" % (full - await _time(10)))
	get_tree().quit()

func _time(k: int) -> float:
	for i in 3: await RenderingServer.frame_post_draw
	var a := []
	for i in k:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		a.push_back((Time.get_ticks_usec() - t) / 1000.0)
	a.sort()
	return a[k / 2]

func _process(dt: float) -> void:
	if bench > 0.0:
		RenderingServer.render_loop_enabled = game.clock >= bench
		if game.clock >= bench and not get_tree().paused: get_tree().paused = true; process_mode = PROCESS_MODE_ALWAYS; _bench()
		if not get_tree().paused: _steer(dt)
		return
	if shots_dir != "":            # skip the drawing, not the play, outside the part we want to see
		var show_it: bool = game.clock >= from or (from <= 0.0)
		if RenderingServer.render_loop_enabled != show_it: RenderingServer.render_loop_enabled = show_it
		if game.clock > to: get_tree().quit()
		if not show_it: _steer(dt); return
	if game.time >= _next and shots_dir != "":
		_next = game.time + every
		_grab.call_deferred()
	_steer(dt)

func _steer(dt: float) -> void:
	if game.state != "play": return
	if game.arcade: game.arcade.auto(dt); return
	var close := -99.0
	for i in game.horde.n: close = maxf(close, game.horde.pz[i])
	_deep = maxf(_deep, close)
	if game.clock >= _log.size() * 2.0 + 2.0:       # robots left, how close the crowd got, crowd size
		_log.push_back("%d/%d/%d" % [game.squad.total(), roundi(_deep), game.horde.n]); _deep = -99.0
	_think -= dt
	if _think <= 0.0:
		_think = 0.18 / skill if not game.trial.on else 0.0
		_target = _follow_plan() if game.trial.on else _choose()
	var s: Squad = game.squad
	s.want_x = move_toward(s.want_x, clampf(_target, -s.limit(), s.limit()), dt * 9.0 * skill)
	if not "--nozap" in OS.get_cmdline_user_args() and game.charge >= 1.0 and (game.horde.n > 45 or game.boss.alive): game.zap()

## the test level, played by one fixed plan so that runs can be compared
func _follow_plan() -> float:
	var t: Trial = game.trial
	var now := ""
	var want := 0.0
	var pair: Dictionary = {}
	for g in game.gates.items:
		if not g.used and g.get("pair", false): pair = g; break
	if not t.brute.is_empty() and t.holding:
		now = t.brute.state
		want = {"mark": -t.brute.lane, "charge": -t.brute.lane}.get(now, t.brute.x)
	elif not pair.is_empty() and pair.central:
		var truck: Dictionary = t.trucks[0] if not t.trucks.is_empty() and t.trucks[0].central else {}
		now = "right"; want = Trial.LANE
		if plan == "left" or (plan == "both" and not truck.is_empty() and truck.z > -swap): now = "left"; want = -Trial.LANE
	elif not pair.is_empty(): now = "pick"; want = Trial.LANE if gun else -Trial.LANE
	elif not t.trucks.is_empty(): now = "truck"; want = t.trucks[0].x
	if now != _seen: _seen = now; _seen_at = game.clock
	return want if game.clock - _seen_at >= react or game.clock < 1.0 else _target

func _choose() -> float:
	var s: Squad = game.squad
	for b in game.boss.balls:                      # get out of the marked circles
		if b.t > 0.2 and absf(b.to.x - s.x) < s.half + 1.0:
			return s.x + (2.0 if b.to.x < s.x else -2.0)
	var h: Horde = game.horde
	var danger := -99.0
	var at := 0.0
	for i in h.n:
		if h.pz[i] > danger: danger = h.pz[i]; at = h.px[i]
	var near := -99.0
	var prize := 0.0
	for it in game.props.items:                      # the nearest one; between two side by side, the one already begun
		if it.z > -26.0 and it.z < s.front - 1.0 and (it.z > near + 0.5 or (absf(it.z - near) < 0.5 and absf(it.x - s.x) < absf(prize - s.x))): near = it.z; prize = it.x
	if near < -90.0 or near < -14.0:
		var most := -9999
		var where := 0.0
		for it in game.gates.items:
			if it.used or it.z < -20.0: continue
			var worth: int = it.n + (game.rng.randi_range(-12, 12) if skill < 0.7 else 0)
			if worth > most: most = worth; where = it.x
		if most > -9999 and danger < s.front - 3.0:
			if most < 0 and game.gates.items.size() == 1: return -where
			return where
	# monsters that get close come first; otherwise the prize
	if near > -90.0 and danger < s.front - lerpf(4.5, 7.0, skill): return prize
	if game.boss.alive and danger < -12.0: return game.boss.x
	return at if danger > -45.0 else 0.0

func _grab() -> void:
	var at: int = game.audio._frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if every <= 0.0: img.save_jpg("%s/f_%05d.jpg" % [shots_dir, at], 0.94)
	else: img.save_png("%s/f_%05d_%s_%04.1f.png" % [shots_dir, at, game.state, game.clock])
	_i += 1

func round_over() -> void:
	print("EVERY2S ", " ".join(_log))
	print("COST ", costs())
	print("TRIANGLES most %d, average %d; draws most %d" % [_tri.max(), _tri.reduce(func(a, b): return a + b) / _tri.size(), _calls.max()])
	_log.clear()
	rounds -= 1
	if rounds <= 0:
		await get_tree().create_timer(1.6).timeout
		get_tree().quit()
	else:
		game.start()

## how long each part of a frame took: average and slowest hundredth, in microseconds
var _tri := [0]
var _calls := [0]
var _cost := [[], [], [], []]
func note(us: Array) -> void:
	for i in 4: _cost[i].push_back(us[i])
	_tri.push_back(tris()); _calls.push_back(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

## what the graphics chip has to draw for the crowds; counted here so that it also works without a screen
func tris() -> int:
	var t := 0
	for c in game.find_children("*", "MultiMeshInstance3D", true, false):
		if c is CrowdMesh and c.used > 0:
			if not _size.has(c): _size[c] = c.multimesh.mesh.get_faces().size() / 3
			t += c.used * _size[c]
	return t
var _size := {}

func costs() -> String:
	var o := ""
	for i in 4:
		var a: Array = _cost[i]
		a.sort()
		var sum := 0
		for v in a: sum += v
		o += "%s %d/%d  " % [["squad", "horde", "shots", "draw"][i], sum / maxi(1, a.size()), a[int(a.size() * 0.99)]]
	return o
