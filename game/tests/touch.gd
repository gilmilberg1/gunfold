extends SceneTree
## Plays the three small games with real touches, through the same path as a finger on a phone. Run:
##   xvfb-run -a -s "-screen 0 720x1600x24" godot --path game --resolution 720x1600 -s tests/touch.gd
var game
var bad := 0

func _initialize() -> void:
	root.size = Vector2i(720, 1600)
	game = load("res://main.tscn").instantiate(); root.add_child(game)
	RenderingServer.render_loop_enabled = false          # only the game matters here, not its picture
	run.call_deferred()

func run() -> void:
	await _wait(1.0)
	_check("the title draws no bridge behind its painting", root.disable_3d)
	await _tap(Vector2(300, 1440)); await _wait(0.7); _check("the fusion book opens", game.hud.menus.book.is_visible_in_tree()); await _tap(Vector2(360, 1186)); await _wait(0.7); _check("and closes", game.hud.menus.main.is_visible_in_tree())
	await _tap(Vector2(520, 1436)); await _wait(0.2); _check("sound off", not game.audio.on); await _tap(Vector2(520, 1436)); await _wait(0.2); _check("sound on", game.audio.on)
	await _other(0); _check("menu opens BLAST", game.arcade != null and game.arcade.id == "blast" and game.state == "play")
	await _wait(0.6)
	_touch(Vector2(360, 1200), true)
	for i in 10: _drag(Vector2(360 + i * 4, 1200 - i * 30)); await _wait(0.03)
	_check("aiming", game.arcade._aim)
	_touch(Vector2(396, 930), false); await _wait(0.05)
	_check("a shell is fired where the finger points", game.arcade.shells == 4 and game.arcade.flying.size() == 1)
	print("  lands at ", game.arcade._at)
	await _wait(1.5); _check("something was hit", game.arcade.score > 0)
	var before: int = Arcade.record("blast").runs
	game.arcade.end("empty"); await _wait(1.3)
	await _tap(Vector2(360, 1120)); _check("a tap in the first moment does nothing", game.state == "lost")
	await _wait(0.8)
	_touch(Vector2(300, 1120), true, 1); _touch(Vector2(300, 1120), false, 1)
	await _tap(Vector2(360, 1120)); _check("a gesture with several fingers does nothing", game.state == "lost")
	await _wait(0.9)
	await _tap(Vector2(360, 1120)); _check("RUN AGAIN starts at once", game.state == "play" and game.arcade.score == 0)
	_check("both runs were counted", Arcade.record("blast").runs == before + 1)
	game.arcade.end("empty"); await _wait(2.0); await _tap(AGAIN_MENU); _check("MENU", game.state == "title")
	await _wait(0.8)
	await _tap(Vector2(360, 1250)); _check("PLAY opens HOLD", game.arcade != null and game.arcade.id == "hold")
	await _wait(0.4)
	var x: float = game.squad.want_x
	_touch(Vector2(300, 1300), true); for i in 8: _drag(Vector2(300 + 12 * i, 1300)); await _wait(0.02)
	_touch(Vector2(384, 1300), false); _check("the squad follows the finger", game.squad.want_x > x + 0.3)
	await _tap(Vector2(664, 98)); await _wait(0.8); _check("pause", paused and game.hud.menus.stop.is_visible_in_tree()); var t: float = game.clock
	await _tap(Vector2(550, 1140)); await _wait(0.2); _check("shake off", game.fx.shaky == false); await _tap(Vector2(550, 1140)); await _wait(0.2); _check("time stands still", game.clock == t)
	await _tap(Vector2(360, 704)); await _wait(0.3); _check("resume", not paused and game.clock > t)
	while not game.arcade.busy and game.state == "play": game.arcade._have += 1.0; await _wait(0.1)
	await _wait(0.7); await _tap(Vector2(360, 818)); _check("a card is taken", game.arcade.picks == 1 and not game.arcade.busy)
	for u in ["fire", "boom"]: game.arcade.up[u] = 2; if not game.arcade.kept.has(u): game.arcade.kept.push_back(u)
	game.arcade.view.choose(game.arcade._offers()); await _wait(0.8); await _tap(Vector2(360, 434)); _check("the first card is the fusion, and takes one place", game.arcade.has("inferno") and not game.arcade.kept.has("fire"))
	game.arcade.allies._roll_in(); for c in game.arcade.allies.crates: c.z = -12.0; c.hp = 0.1
	await _wait(0.7); _check("an opened barrel sends its vehicle", game.arcade.allies.opened > 0 or game.arcade.allies.friends.size() > 0 or absf(game.squad.x - game.arcade.allies.crates[0].x) > 1.0)
	game.arcade.lost = {"ball": 3}; game.arcade.end("overrun"); await _wait(2.0); await _tap(Vector2(360, 1250)); _check("RUN AGAIN after a hold run", game.state == "play" and game.arcade.kept.is_empty())
	game.menu(); await _wait(0.8)
	await _other(1); _check("menu opens MERGE", game.arcade != null and game.arcade.id == "merge")
	await _wait(0.3)
	var g: Arcade = game.arcade
	var a: Vector2 = game.cam.unproject_position(g.place(6) + Vector3(0, 0.8, 0))
	var b: Vector2 = game.cam.unproject_position(g.place(8) + Vector3(0, 0.8, 0))
	_touch(a, true); for i in 8: _drag(a.lerp(b, (i + 1) / 8.0)); await _wait(0.02)
	_check("a soldier is carried", g.held == 6)
	_touch(b, false); _check("two become one stronger", g.grid[8] == 2 and g.grid[6] == 0 and g.merges == 1)
	game.menu(); await _wait(0.8); await _other(2); _check("the test level still opens", game.arcade == null and game.trial.on and game.state == "play")
	game.menu(); await _wait(0.8); await _other(3); _check("level one still opens", game.arcade == null and not game.trial.on and game.state == "play")
	print("TOUCH ", "all good" if bad == 0 else "%d wrong" % bad)
	quit(bad)

const AGAIN_MENU := Vector2(360, 1272)
## one of the earlier tries, behind MORE
func _other(i: int) -> void: await _tap(Vector2(620, 1436)); await _wait(0.7); await _tap(Vector2(360, 478 + 137 * i))

func _check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  WRONG ", what)
	if not ok: bad += 1
func _wait(s: float) -> void: await create_timer(s, true).timeout
func _touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; e.index = finger; Input.parse_input_event(e); Input.flush_buffered_events()
var _was := Vector2.ZERO
func _drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.position = at; e.relative = at - _was if _was != Vector2.ZERO else Vector2.ZERO; e.index = 0; _was = at; Input.parse_input_event(e); Input.flush_buffered_events()
func _tap(at: Vector2) -> void: _touch(at, true); await _wait(0.06); _touch(at, false); _was = Vector2.ZERO; await _wait(0.06)
