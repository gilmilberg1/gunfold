extends SceneTree
## Plays the game with real touches, through the same path as a finger on a phone. Run:
##   xvfb-run -a -s "-screen 0 720x1600x24" godot --path game --resolution 720x1600 -s tests/touch.gd
var game
var bad := 0

func _initialize() -> void:
	root.size = Vector2i(720, 1600)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Arcade.SAVE))
	game = load("res://main.tscn").instantiate(); root.add_child(game); set_deferred("current_scene", game)
	RenderingServer.render_loop_enabled = false          # only the game matters here, not its picture
	run.call_deferred()

func run() -> void:
	await _wait(1.0)
	var m: Menus = game.hud.menus
	_check("the title draws no bridge behind its painting", root.disable_3d)
	await _tap(Vector2(250, 1450)); await _wait(0.6); _check("no shop before stage 10", m.main.is_visible_in_tree())
	await _tap(Vector2(520, 1436)); await _wait(0.2); _check("sound off", not game.audio.on and not game.audio.tune); await _tap(Vector2(520, 1436)); await _wait(0.2); _check("sound on", game.audio.on)
	await _tap(PLAY); await _wait(0.9); _check("PLAY opens the planet", m.world.is_visible_in_tree() and m.globe.land.id == "britain")
	var lon: float = m.globe._lon; _touch(Vector2(300, 700), true); for i in 8: _drag(Vector2(300 + 20 * i, 700)); await _wait(0.02)
	_touch(Vector2(440, 700), false); await _wait(0.1); _check("it turns with the finger", m.globe._lon < lon - 0.02); await _wait(1.0)
	await _tap(Vector2(140, 1240)); _check("a stage further on stays closed", m.globe.stage == 1)
	await _tap(Vector2(490, 1532)); await _wait(1.4); _check("GLOBE shows the whole planet", m.globe._near < 0.1 and not m.globe._w.fight.visible)
	await _tap(_pin("europe")); await _wait(2.4); _check("a tap on Europe comes near again", m.globe._near > 0.9 and m.globe._w.fight.visible)
	await _tap(_pin("france")); await _wait(1.5); _check("France is closed until Britain is held", m.globe.land.id == "france" and not m.globe._w.fight.visible)
	await _tap(_pin("britain")); await _wait(1.5)
	await _tap(FIGHT); _check("FIGHT opens stage 1", game.arcade != null and game.arcade.id == "hold" and game.arcade.siege.stage == 1)
	await _wait(0.4)
	var x: float = game.squad.want_x
	_touch(Vector2(300, 1300), true); for i in 8: _drag(Vector2(300 + 12 * i, 1300)); await _wait(0.02)
	_touch(Vector2(384, 1300), false); _check("the squad follows the finger", game.squad.want_x > x + 0.3)
	await _tap(Vector2(664, 98)); await _wait(0.8); _check("pause", paused and m.stop.is_visible_in_tree()); var t: float = game.clock
	await _tap(Vector2(409, 1184)); await _wait(0.2); _check("shake off", game.fx.shaky == false); await _tap(Vector2(409, 1184)); await _wait(0.2)
	await _tap(Vector2(271, 1110)); await _wait(0.2); _check("music alone off", not game.audio.tune and game.audio.on); await _tap(Vector2(271, 1110)); await _wait(0.2)
	await _tap(Vector2(547, 1110)); await _wait(0.2); _check("sound alone off", game.audio.tune and not game.audio.on); await _tap(Vector2(547, 1110)); await _wait(0.2); _check("both on again", game.audio.tune and game.audio.on); _check("time stands still", game.clock == t)
	await _tap(Vector2(360, 704)); await _wait(0.3); _check("resume", not paused and game.clock > t)
	var g: Siege = game.arcade.siege
	_check("the run starts with five recruits and wave one of four", game.squad.total() == 5 and game.squad.rank == 1 and g.wave == 1 and g.last == 4)
	game.arcade._have = 999.0; _skip(); await _until(func(): return g.state == "market"); _check("stage 1 has no cards; men follow, and the next wave is shown", game.arcade.picks == 0 and game.squad.total() == 14 and g.plan == g.waves[1] and g.view._next.all.visible)
	var more: int = game.squad.total(); _check("a gate to a better rank comes, and the tank's barrel with it", g.wares.size() == 1 and g.wares[0].what == "rank2" and g.rolls() == "tank")
	_stand(-1.5 * g.wares[0].side); await _until(func(): return g.state == "fight"); _check("a gate can be walked round", g.bought == 0 and game.squad.total() == more)
	_skip(); await _until(func(): return g.state == "calm"); await _until(func(): return g.state == "fight"); _check("no gate before the third wave", g.wave == 3 and g.wares.is_empty()); _skip(); await _until(func(): return g.state == "market"); more = game.squad.total()
	_stand(2.6 * g.wares[0].side); await _until(func(): return g.state == "fight"); print("  market ", g.bought, " ", more, " ", game.squad.total(), " ", g.wares, " ", game.squad.x); _check("standing at its railing buys, and is paid in men", g.bought == 1 and game.squad.rank == 2 and game.squad.total() == more - int(g.wares[0].price))
	game.arcade.allies.crates.clear(); game.arcade.allies.roll("heli", 1.0); for c in game.arcade.allies.crates: c.z = -12.0; c.hp = 0.1; _stand(c.x)
	await _until(func(): return game.arcade.allies.opened > 0); _check("a barrel is shot open", game.arcade.allies.opened > 0)
	for q in 60: g._bring("small")
	for q in game.horde.n: game.horde.pz[q] = -10.0 - 0.2 * q
	await _until(func(): return game.arcade.ceasefire); await _wait(0.5); _check("the air strike comes, and the squad holds its fire", not game.squad.firing); await _until(func(): return not game.arcade.ceasefire); _check("nobody is left on the bridge", game.horde.n == 0 or game.horde.hp[0] <= 0.0)
	game.arcade.coins = 70; game.arcade.won(Vector3(0, 1, -10)); await _wait(4.0); _check("Ironhorn's fall ends the run as a win", game.state == "won")
	_check("coins and the stage are kept", Stages.coins() == 120 and Stages.reached() == 2)
	await _tap(PLAY); await _wait(0.4); _check("NEXT STAGE is stage 2", game.state == "play" and game.arcade.siege.stage == 2)
	game.menu(); await _wait(0.8); Countries.put(3); await _tap(PLAY); await _wait(1.0); await _tap(FIGHT); await _until(func(): return game.arcade.busy)
	_check("stage 3 begins with its new card, alone", game.arcade.view.offer == ["fan"]); await _wait(0.9); await _tap(Vector2(360, 818)); _check("it is taken", game.arcade.up.fan == 1 and not game.arcade.busy)
	g = game.arcade.siege; await _until(func(): return g.state == "fight" and g.t > 2.2); game.arcade._have = 999.0; game.arcade._since = 9.0; await _until(func(): return game.arcade.busy)
	_check("the full bar stops the fight for a choice", game.arcade.view.offer.size() == 2 and game.arcade.view.offer.has("fan") and game.arcade.view.offer.has("men")); await _wait(0.9); await _tap(Vector2(360, 600)); _check("one is taken", game.arcade.picks == 2)
	for u in ["fire", "boom"]: game.arcade.up[u] = 2; if not game.arcade.kept.has(u): game.arcade.kept.push_back(u)
	game.arcade.view.choose(game.arcade._offers()); await _wait(0.8); await _tap(Vector2(360, 434)); _check("the first card is the fusion, and takes one place", game.arcade.has("inferno") and not game.arcade.kept.has("fire"))
	var before: int = Arcade.record("hold").runs
	game.arcade.lost = {"ball": 3}; game.arcade.end("overrun"); await _wait(1.0)
	await _tap(PLAY); _check("a tap in the first moment does nothing", game.state == "lost")
	await _wait(0.9); _touch(Vector2(300, 1250), true, 1); _touch(Vector2(300, 1250), false, 1)
	await _tap(PLAY); _check("a gesture with several fingers does nothing", game.state == "lost")
	await _wait(0.9); await _tap(PLAY); _check("RUN AGAIN after a lost run, and it is counted", game.state == "play" and game.arcade.kept.is_empty() and Arcade.record("hold").runs == before + 1)
	game.menu(); await _wait(0.8); var had := Stages.coins()
	await _tap(Vector2(620, 1436)); await _wait(0.7); await _tap(Vector2(360, 717)); await _wait(0.7); _check("any stage can be tried", m.tour.is_visible_in_tree())
	await _tap(Vector2(586, 610)); await _wait(0.7); _check("stage 10 opens the shop, with play money", m.shop.is_visible_in_tree() and Stages.coins() == 3000)
	await _tap(Vector2(290, 830)); await _wait(0.2); await _tap(Vector2(360, 1228)); await _wait(0.2); _check("the saw is bought", Stages.owned() == ["saw"] and Stages.coins() == 2500)
	await _tap(Vector2(505, 1420)); await _wait(0.5); _check("and stage 10 played with it", game.arcade.siege.stage == 10 and game.arcade.open_.has("saw"))
	game.arcade.coins = 50; game.arcade.end("overrun"); await _wait(1.9); game.menu(); await _wait(0.8); _check("nothing of that visit is kept", Stages.coins() == had and Stages.reached() == 3 and Stages.now() == 3 and Stages.owned().is_empty())
	Countries.put(10); Arcade._keep("coins", "hold", 600); game.menu(); await _wait(0.8); await _tap(Vector2(250, 1450)); await _wait(0.7); _check("the real shop opens at stage 10", m.shop.is_visible_in_tree())
	await _tap(Vector2(160, 340)); await _wait(0.2); await _tap(Vector2(360, 1228)); await _wait(0.2); _check("a card is bought for good", Stages.owned() == ["fire"] and Stages.coins() == 350)
	await _tap(Vector2(505, 1420)); await _wait(0.7); _check("the fusion book opens", m.book.is_visible_in_tree()); await _tap(Vector2(360, 1186)); await _wait(0.7); _check("and closes", m.shop.is_visible_in_tree())
	await _tap(Vector2(200, 1420)); await _wait(0.7); _check("back to the menu", m.main.is_visible_in_tree())
	await _tap(PLAY); await _wait(1.0); await _tap(Vector2(140, 1177)); _check("an earlier stage can be chosen", m.globe.stage == 1); await _tap(FIGHT); await _wait(0.4)
	_check("and is played once more", game.arcade.siege.stage == 1); await _until(func(): return game.arcade.siege.state == "fight"); game.arcade.won(Vector3(0, 1, -10)); await _wait(4.0)
	_check("winning it takes nothing away and goes on to the second", Countries.held("britain") == 9 and Stages.now() == 2); game.menu(); await _wait(0.8); _check("the menu stands where the fight goes on", Stages.now() == 10)
	await _tap(PLAY); await _wait(1.0); await _tap(FIGHT); await _wait(0.4); _check("stage 10", game.arcade.siege.stage == 10 and game.world.id == "london")
	await _until(func(): return game.arcade.siege.state == "fight"); game.arcade.won(Vector3(0, 1, -10)); await _wait(4.0); _check("Britain is held, the way to France is open", Countries.held("britain") == 10 and Countries.here() == "france")
	await _tap(PLAY); await _wait(3.0); game = current_scene; m = game.hud.menus; _check("NEXT STAGE travels to Paris", game.world.id == "paris" and game.state == "play" and game.arcade.siege.stage == 11 and game.arcade.open_.has("fire"))
	game.menu(); await _wait(0.8); await _tap(PLAY); await _wait(1.6); await _tap(_pin("britain")); await _wait(1.0); await _tap(FIGHT); await _wait(3.0); game = current_scene; m = game.hud.menus; _check("and back to London, for a stage already held", game.world.id == "london" and game.state == "play" and game.arcade.siege.stage == 10)
	Countries.put(20); game.menu(); await _wait(0.8); await _tap(PLAY); await _wait(1.6); await _tap(_pin("italy")); await _wait(1.0); _check("Italy is closed until France is held", m.globe.land.id == "italy" and not m.globe._w.fight.visible)
	Countries.go("france"); game.menu(); await _wait(0.8); await _tap(PLAY); await _wait(1.6); await _tap(_pin("france")); await _wait(1.0); await _tap(FIGHT); await _wait(3.0); game = current_scene; m = game.hud.menus; _check("stage 20", game.world.id == "paris" and game.arcade.siege.stage == 20)
	await _until(func(): return game.arcade.siege.state == "fight"); game.arcade.won(Vector3(0, 1, -10)); await _wait(4.0); _check("France is held, the way to Italy is open", Countries.held("france") == 10 and Countries.here() == "italy")
	Countries.put(21); game.menu(); await _wait(0.8); await _tap(PLAY); await _wait(1.6); await _tap(_pin("italy")); await _wait(1.0); await _tap(FIGHT); await _wait(3.0); game = current_scene; m = game.hud.menus
	_check("then the fight goes on in Rome, where the fallen burn", game.world.id == "rome" and game.state == "play" and game.arcade.siege.stage == 21 and game.arcade.cinders != null and game.arcade.quirk == "fire")
	await _until(func(): return game.arcade.siege.state == "fight"); var ash: Cinders = game.arcade.cinders; game.squad.add(12); game.arcade.siege.wave = 3; ash._wait = 0.0; for i in 9: game.arcade.siege._bring("small")
	ash.fell(1.0, -12.0); _check("embers mark one half of the road", ash.burning() and absf(ash.it.x) >= 1.4); var men: int = game.squad.total()
	await _until(func(): ash.it["x"] = game.squad.x; return ash.it.is_empty() or ash.it.t > Cinders.ROLL + 1.6); _check("who stands in the fire loses men, not all of them", game.squad.total() < men and game.squad.total() > men - 6)
	var c := ConfigFile.new(); c.load(Arcade.SAVE); c.erase_section("land"); c.set_value("stage", "hold", 7); c.save(Arcade.SAVE); Countries.chosen = 0; _check("progress of an earlier version is kept", Stages.reached() == 7 and Countries.held("britain") == 6 and Stages.owned() == ["fire"])
	game.menu(); await _wait(0.8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Arcade.SAVE))
	print("TOUCH ", "all good" if bad == 0 else "%d wrong" % bad)
	quit(bad)

const PLAY := Vector2(360, 1250)
const FIGHT := Vector2(360, 1362)
func _pin(id: String) -> Vector2:
	for p in game.hud.menus.globe._pins: if p.id == id: return p.all.position
	return Vector2.ZERO
func _stand(at: float) -> void: game.squad.x = at; game.squad.want_x = at
func _skip() -> void: game.arcade.siege._queue.clear(); game.horde.n = 0; game.arcade._balls.clear()
## one of the earlier tries, behind MORE
func _other(i: int) -> void: await _tap(Vector2(620, 1436)); await _wait(0.7); await _tap(Vector2(360, 775 + 150 * i))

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
