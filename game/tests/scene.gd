extends SceneTree
## Pictures of one thing on the road, up close and in steps. Run:
##   xvfb-run -a -s "-screen 0 720x1600x24" godot --path game --resolution 720x1600 --fixed-fps 30 --disable-vsync -s tests/scene.gd -- --level=hold --stage=7 --scene=breaks --out=/tmp/look/x
var game
var _out := ""
var _n := 0
var _what := ""

func _initialize() -> void:
	root.size = Vector2i(720, 1600)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
		if a.begins_with("--scene="): _what = a.trim_prefix("--scene=")
	game = load("res://main.tscn").instantiate(); root.add_child(game); set_deferred("current_scene", game)
	run.call_deferred()

func run() -> void:
	for i in 40: await process_frame
	game.squad.add(20 if _what != "none" else 0)
	await call("_" + _what)
	quit()

func _frames(count: int, every: int, act := Callable()) -> void:
	for i in count:
		if act.is_valid(): act.call(i)
		await process_frame
		if i % every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%04d.png" % [_out, _n]); _n += 1

func _quiet() -> void:
	var s: Siege = game.arcade.siege
	s._queue.clear(); game.horde.n = 0; game.squad.firing = false; s.state = "idle"
	for c in game.arcade.allies.crates: c.z = 9.0

## one in armour, a giant and the boss: whole, hurt, nearly done for, falling
func _breaks() -> void:
	var h: Horde = game.horde
	_quiet()
	var put := func():
		h.n = 0
		h.spawn("iron" if h.kind_id.has("iron") else "small", -1.9, -5.0); h.armour[0] = 5.0; h.spawn("big", 0.6, -11.0)
		for i in 2: h.hp[i] = 1e6; h.full[i] = 1e6; h.speed[i] = 0.0; h.phase[i] = 0.3
	put.call()
	var boss := {"x": 0.3, "z": -19.0, "hp": 1e9, "max": 1e9, "hit": 0.0, "angry": false, "throw": 0.0, "call": 0.0, "stomp": 0.0, "sound": 0.0, "kick": 0.0, "rest": 0.0, "torn": 0, "daze": 0.0}
	game.arcade.siege.boss = boss
	for t in 3:
		var keep := func(_i):
			_quiet_keep()
			for i in 2: h.torn[i] = t; h.px[i] = [-1.9, 0.6][i]; h.pz[i] = [-5.0, -11.0][i]
			boss.torn = t
		await _frames(18, 3, keep)
	h.damage(0, 1e9); h.damage(1, 1e9); game.arcade.siege.boss = {}; h.wrecks.fall("boss", 0.3, -19.0, 3.2, 0.2)
	await _frames(56, 2, func(_i): _quiet_keep())

func _quiet_keep() -> void:
	var s: Siege = game.arcade.siege; s._queue.clear(); s.state = "idle"

func _crowd(n: int, z0 := -12.0, z1 := -26.0) -> void:
	var h: Horde = game.horde
	for i in n: h.spawn("small", game.rng.randf_range(-3.0, 3.0), game.rng.randf_range(z0, z1)); h.hp[h.n - 1] = game.arcade._hp() * 2.0

## the gunship over a crowd
func _heli() -> void:
	_quiet(); _crowd(60); game.arcade.allies.give("heli", 1.0)
	var top := func(_i): _quiet_keep(); if game.horde.n < 40: _crowd(3, -24.0, -30.0)
	await _frames(40, 50, top); await _frames(100, 2, top)

## the two guns, and somebody who walks from one side to the other
func _sentry() -> void:
	_quiet(); game.arcade.extras.buy("sentry", 1.0); _crowd(1)
	var h: Horde = game.horde
	var walk := func(i):
		_quiet_keep(); if h.n == 0: _crowd(1)
		h.hp[0] = 1e6; h.px[0] = -3.0 + 6.0 * absf(fmod(i / 90.0, 2.0) - 1.0); h.pz[0] = -13.0; h.home[0] = h.px[0]
	await _frames(20, 50, walk); await _frames(100, 3, walk)

## a barrel shot open
func _barrel() -> void:
	_quiet(); _crowd(30, -20.0, -30.0)
	var al: HoldAllies = game.arcade.allies
	for c in al.crates: c.node.queue_free()
	al.crates.clear(); al.roll("tank", 1.0); al.crates[-1].x = -1.7; al.roll("heli", 1.0); al.crates[-1].x = 1.7
	for c in al.crates: c.z = -9.0; c.max = 100.0
	var hurt := func(i): _quiet_keep(); for c in al.crates: c.z = -9.0; c.hp = 100.0 - i * 1.7
	await _frames(59, 7, hurt); await _frames(40, 2, func(_i): _quiet_keep())

## every window there is, two by two
func _offers() -> void:
	var s: Siege = game.arcade.siege
	for two in [["laser", "sentry"], ["shield", "heli"], ["tank", "rocket"], ["rank2", "rank3"]]:
		_quiet(); s._screens.clear()
		s.wares = [{"what": two[0], "price": 6, "side": -1}, {"what": two[1], "price": 9, "side": 1}]; s._gate = 0
		for k in 2:
			var it: Dictionary = game.gates.gate(0, 0.0, 2.15 * s.wares[k].side, 1.05, -18.0)
			it["siege"] = "market"; it["k"] = k; it["ware"] = s.wares[k]; s.view.dress(it, s.wares[k]); s._screens.push_back(it)
		await _frames(16, 8)
		for m in s._screens: m.z = 9.0

## the last blow against the boss, as it is played
func _last() -> void:
	_quiet(); game.arcade.siege._boss_comes()
	var b: Dictionary = game.arcade.siege.boss
	b.z = -16.0
	await _frames(20, 50); b.hp = 0.0; await _frames(64, 4)
