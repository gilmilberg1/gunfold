extends SceneTree
## Plays the game with real touches, through the same path as a finger on a phone. Run:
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
	await _tap(Vector2(360, 1250)); _check("PLAY opens HOLD", game.arcade != null and game.arcade.id == "hold")
	await _wait(0.4)
	var x: float = game.squad.want_x
	_touch(Vector2(300, 1300), true); for i in 8: _drag(Vector2(300 + 12 * i, 1300)); await _wait(0.02)
	_touch(Vector2(384, 1300), false); _check("the squad follows the finger", game.squad.want_x > x + 0.3)
	await _tap(Vector2(664, 98)); await _wait(0.8); _check("pause", paused and game.hud.menus.stop.is_visible_in_tree()); var t: float = game.clock
	await _tap(Vector2(550, 1140)); await _wait(0.2); _check("shake off", game.fx.shaky == false); await _tap(Vector2(550, 1140)); await _wait(0.2); _check("time stands still", game.clock == t)
	await _tap(Vector2(360, 704)); await _wait(0.3); _check("resume", not paused and game.clock > t)
	var g: Siege = game.arcade.siege
	_check("the run starts with five recruits and wave one", game.squad.total() == 5 and game.squad.rank == 1 and g.wave == 1)
	g._queue.clear(); game.horde.n = 0; game.arcade._balls.clear(); await _until(func(): return g.state == "fork"); _check("two waves are offered", g.sides.size() == 2 and g.view._plates[0].all.visible)
	game.squad.x = 1.6; game.squad.want_x = 1.6; var more: int = 5 + int(g.sides[1].men); await _until(func(): return g.state == "market")
	_check("the right side brings its men and its wave", game.squad.total() == more and g.plan == g.sides[1])
	game.squad.x = 2.6; game.squad.want_x = 2.6; await _until(func(): return g.state == "fight")
	_check("standing at the railing buys, and is paid in men", g.bought == 1 and game.squad.total() == more - int(g.wares[1].price))
	g._queue.clear(); game.horde.n = 0; game.arcade._balls.clear(); game.arcade._have = 999.0
	await _until(func(): return game.arcade.busy); _check("a card comes after the wave", game.arcade.busy)
	await _wait(0.7); await _tap(Vector2(360, 818)); _check("a card is taken", game.arcade.picks == 1 and not game.arcade.busy)
	for u in ["fire", "boom"]: game.arcade.up[u] = 2; if not game.arcade.kept.has(u): game.arcade.kept.push_back(u)
	game.arcade.view.choose(game.arcade._offers()); await _wait(0.8); await _tap(Vector2(360, 434)); _check("the first card is the fusion, and takes one place", game.arcade.has("inferno") and not game.arcade.kept.has("fire"))
	game.arcade.allies._roll_in(); for c in game.arcade.allies.crates: c.z = -12.0; c.hp = 0.1
	await _wait(0.7); _check("an opened barrel sends its vehicle", game.arcade.allies.opened > 0 or game.arcade.allies.friends.size() > 0 or absf(game.squad.x - game.arcade.allies.crates[0].x) > 1.0)
	var before: int = Arcade.record("hold").runs
	game.arcade.lost = {"ball": 3}; game.arcade.end("overrun"); await _wait(1.0)
	await _tap(Vector2(360, 1250)); _check("a tap in the first moment does nothing", game.state == "lost")
	await _wait(0.9); _touch(Vector2(300, 1250), true, 1); _touch(Vector2(300, 1250), false, 1)
	await _tap(Vector2(360, 1250)); _check("a gesture with several fingers does nothing", game.state == "lost")
	await _wait(0.9); await _tap(Vector2(360, 1250)); _check("the run was counted", Arcade.record("hold").runs == before + 1); _check("RUN AGAIN after a hold run", game.state == "play" and game.arcade.kept.is_empty())
	game.arcade.siege.wave = 7; game.arcade.won(Vector3(0, 1, -10)); await _wait(4.0); _check("Ironhorn's fall ends the run as a win", game.state == "won")
	await _tap(Vector2(360, 1250)); await _wait(0.4); _check("NEXT STAGE", game.state == "play" and game.arcade.siege.wave <= 1)
	game.menu(); await _wait(0.8); await _other(0); _check("the test level still opens", game.arcade == null and game.trial.on and game.state == "play")
	game.menu(); await _wait(0.8); await _other(1); _check("level one still opens", game.arcade == null and not game.trial.on and game.state == "play")
	print("TOUCH ", "all good" if bad == 0 else "%d wrong" % bad)
	quit(bad)

const AGAIN_MENU := Vector2(360, 1272)
## one of the earlier tries, behind MORE
func _other(i: int) -> void: await _tap(Vector2(620, 1436)); await _wait(0.7); await _tap(Vector2(360, 530 + 160 * i))

func _check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  WRONG ", what)
	if not ok: bad += 1
func _until(f: Callable) -> void:
	for i in 200:
		if f.call(): return
		await _wait(0.05)
func _wait(s: float) -> void: await create_timer(s, true).timeout
func _touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; e.index = finger; Input.parse_input_event(e); Input.flush_buffered_events()
var _was := Vector2.ZERO
func _drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.position = at; e.relative = at - _was if _was != Vector2.ZERO else Vector2.ZERO; e.index = 0; _was = at; Input.parse_input_event(e); Input.flush_buffered_events()
func _tap(at: Vector2) -> void: _touch(at, true); await _wait(0.06); _touch(at, false); _was = Vector2.ZERO; await _wait(0.06)
