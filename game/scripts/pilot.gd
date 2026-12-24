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
	game.perf.auto_quality = false
	get_tree().create_timer(1.2).timeout.connect(func(): game.start())

func _process(dt: float) -> void:
	if game.time >= _next and shots_dir != "":
		_next = game.time + every
		_grab.call_deferred()
	if game.state != "play": return
	_think -= dt
	if _think <= 0.0:
		_think = 0.18 / skill
		_target = _choose()
	var s: Squad = game.squad
	s.want_x = move_toward(s.want_x, clampf(_target, -s.limit(), s.limit()), dt * 6.0 * skill)
	if game.charge >= 1.0 and (game.horde.n > 45 or game.boss.alive): game.zap()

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
	if danger > -8.0: return at
	for it in game.props.items:
		if it.z > -26.0: return it.x
	if game.boss.alive: return game.boss.x
	return at if danger > -60.0 else 0.0

func _grab() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/f_%03d_%s_%04.1f.png" % [shots_dir, _i, game.state, game.clock])
	_i += 1

func round_over() -> void:
	rounds -= 1
	if rounds <= 0:
		await get_tree().create_timer(1.6).timeout
		get_tree().quit()
	else:
		game.start()
