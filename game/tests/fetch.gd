extends SceneTree
## The countries that are fetched, against a stand-in for the release (a server whose way of behaving a file sets). Run on the game without its countries:
##   HOME=DIR godot --main-pack OUT/base.zip -s tests/fetch.gd -- --packs=http://127.0.0.1:8099/ CASE     (tools/packs.py makes OUT)
var game
var bad := 0
var shots := ""

func _initialize() -> void:
	root.size = Vector2i(720, 1600); _start(); run.call_deferred()
func _start() -> void: game = load("res://main.tscn").instantiate(); root.add_child(game); set_deferred("current_scene", game)

func run() -> void:
	await _wait(1.2); var what: String = OS.get_cmdline_user_args()[-1]; shots = "/tmp/look/fetch_%s" % what; print("CASE ", what); var m: Menus = game.hud.menus; var P := Packs.node
	match what:
		"first":          # just installed: London is there, the others are fetched when asked for
			_check("the game opens in London", game.world.id == "london" and m.main.is_visible_in_tree()); _check("nothing is fetched yet", P.state.is_empty())
			m.tours(); await _wait(0.8); _shot("tour"); _check("France waits for its download", m._tours[1].get.visible and not m._tours[1].all[0].visible and m._tours[0].all[0].visible)
			await _tap(Vector2(360, 700)); await _wait(0.5); _check("it is coming", P.coming("paris")); await _wait(0.6); _shot("tour_coming")
			await _until(func(): return Packs.here("paris")); await _wait(0.6); _check("and is here", Packs.here("paris") and m._tours[1].all[0].visible); _shot("tour_here")
			Stages.jump(12); game.pick(1); await _wait(3.0); game = current_scene; _check("stage 12 is played in Paris", game.world.id == "paris" and game.state == "play" and game.arcade.siege.stage == 12); await _wait(1.0); _shot("paris")
		"update", "offline", "midway", "damaged", "full":          # he comes from an older version, in Italy
			_check("stage, coins and countries are as they were", Stages.now() == 25 and Stages.coins() == 777 and Countries.held("france") == 10 and Stages.owned() == ["frost"])
			if what == "update": await _until(func(): return Packs.here("rome"), 600); _check("Italy came by itself", Packs.here("rome")); _check("not the ones behind him", not Packs.here("paris"))
			await _tap(Vector2(360, 1250)); await _wait(2.4); _shot("globe"); _check("PLAY opens the planet at Italy", m.world.is_visible_in_tree() and m.globe.land.id == "italy")
			if what != "update":
				await _until(func(): return P.failed("rome"), 900); await _wait(0.5); _shot("failed"); print("    says: ", P.say("rome")); _check("it says why, and offers to try again", m.globe._w.retry.visible and not m.globe._w.fight.visible)
				if what != "damaged": _check("what has come is kept", what != "midway" or FileAccess.open(Packs.DIR + str(Packs.list.rome.file) + ".gz.part", FileAccess.READ).get_length() > 2000000)
				m.title(); await _wait(0.4); m.globe.open(); m._show(m.world, "back"); await _wait(2.0)
				m.globe.show_land(Countries.open()[0]); await _wait(0.4); _check("London can be played meanwhile", m.globe._w.fight.visible)
				if what == "full": _end(); return
				_mode("slow"); m.globe.show_land(Countries.open()[2]); await _wait(0.5); await _tap(Vector2(360, 1360)); await _wait(1.2); _shot("again"); _check("TRY AGAIN brings it", P.coming("rome") or Packs.here("rome")); await _until(func(): return Packs.here("rome"), 900); await _wait(0.6); _check("it is here", Packs.here("rome"))
			_shot("ready"); _check("FIGHT is offered", m.globe._w.fight.visible)
			await _tap(Vector2(360, 1360)); await _wait(4.0); game = current_scene; _check("stage 25 is played in Rome", game.world.id == "rome" and game.state == "play" and game.arcade.siege.stage == 25); _check("the coins are as they were", Stages.coins() == 777); _shot("rome")
			if what == "update":          # and now he deletes it
				game.menu(); await _wait(0.8); m = game.hud.menus; m.globe._w.fight.get_parent(); m._show(m.more, "back"); await _wait(0.5); _shot("more"); await _tap(Vector2(360, 868)); await _wait(0.6); _shot("lands"); _check("COUNTRIES opens", m.lands.is_visible_in_tree())
				await _tap(Vector2(520, 750)); await _wait(0.5); _check("one tap only asks", Packs.here("rome")); await _tap(Vector2(520, 750)); await _wait(2.5); game = current_scene; m = game.hud.menus
				_check("it is gone, and stage and coins are not", not Packs.here("rome") and Stages.now() == 25 and Stages.coins() == 777); _check("the game goes on without it", game.world.id == "london" and m.main.is_visible_in_tree()); await _wait(1.5); _check("it doesn't come back by itself", not P.coming("rome") and not Packs.here("rome"))
				await _tap(Vector2(360, 1250)); await _wait(2.4); _shot("deleted"); _check("DOWNLOAD is offered", m.globe._w.fetch.visible); await _tap(Vector2(360, 1360)); await _until(func(): return Packs.here("rome"), 600); await _wait(0.5); await _tap(Vector2(360, 1360)); await _wait(4.0); game = current_scene; _check("and once more in Rome", game.world.id == "rome" and game.state == "play")
		"again":          # opened later, without any connection
			_check("Rome opens from the phone", game.world.id == "rome" and Stages.now() == 25); Stages.home(); game.hud.menus._show(m.world, "back"); m.globe.open(); await _wait(2.0); await _tap(Vector2(360, 1360)); await _wait(1.5); _check("and is played", game.state == "play" and game.world.id == "rome")
		"ahead":          # the next country, a few stages before it is reached
			_check("France comes while Britain is still fought for", P.coming("paris") or Packs.here("paris")); await _until(func(): return Packs.here("paris"), 600)
			Countries.put(10); m.title(); await _wait(0.3); m._show(m.world, "back"); m.globe.open(); await _wait(2.0); await _tap(Vector2(360, 1360)); await _wait(1.0); game.arcade.won(Vector3(0, 1, -10)); await _wait(4.5); await _tap(Vector2(360, 1250)); await _wait(3.5); game = current_scene; _check("NEXT STAGE goes on to Paris without a wait", game.world.id == "paris" and game.state == "play")
	_end()
func _end() -> void: print("FETCH all good" if bad == 0 else "FETCH %d wrong" % bad); quit()
func _mode(s: String) -> void: var f := FileAccess.open("/tmp/srv/mode", FileAccess.WRITE); f.store_string(s); f.close()
func _shot(n: String) -> void: DirAccess.make_dir_recursive_absolute(shots); root.get_texture().get_image().save_png("%s/%s.png" % [shots, n])
func _check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  WRONG ", what)
	if not ok: bad += 1
func _until(f: Callable, times := 400) -> void:
	for i in times:
		if f.call(): return
		await _wait(0.05)
func _wait(s: float) -> void: await create_timer(s, true).timeout
func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; e.index = 0; Input.parse_input_event(e); Input.flush_buffered_events()
func _tap(at: Vector2) -> void: _touch(at, true); await _wait(0.06); _touch(at, false); await _wait(0.06)
