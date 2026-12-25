extends SceneTree
## Pictures of every menu, for looking at: xvfb-run godot -s tests/menus.gd -- OUT_DIR
var game
var out := "/tmp/menus/"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	game = load("res://main.tscn").instantiate(); root.add_child(game); _run.call_deferred()
func _wait(t: float) -> void: await create_timer(t).timeout
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + n + ".png")
func _run() -> void:
	Arcade._keep("best", "hold", 481); Arcade._keep("stage", "hold", 4); Arcade._keep("coins", "hold", 128); Arcade._keep("found", "inferno", 1); Arcade._keep("found", "barrage", 1)
	await _wait(1.0); game.hud.menus.title(); await _wait(1.0); await _snap("main")
	Arcade._keep("coins", "hold", 340); game.hud.menus.tours(); await _wait(0.5); await _snap("stages")
	game.hud.menus._show(game.hud.menus.more, "back"); await _wait(0.5); await _snap("more")
	Arcade._keep("stage", "hold", 10); game.hud.menus.title(); await _wait(0.5); await _snap("main10")
	Arcade._keep("own", "bolt", 1); game.hud.menus.store("main"); game.hud.menus.look("saw"); await _wait(0.5); await _snap("shop")
	game.hud.menus.fusions(); await _wait(0.5); await _snap("fusions"); Arcade._keep("stage", "hold", 4); game.hud.menus.title()
	game.pick(1); await _wait(2.0)
	var h: Hold = game.arcade
	h.up.boom = 2; h.up.heavy = 1; h.up.pierce = 1; h.up.fire = 1; h.kept.assign(["boom", "heavy", "pierce"]); h.up.fire = 0; h.view._places()
	h.view.choose(["fire", "fan", "pact"]); await _wait(1.2); await _snap("cards")
	h.view._whole.hide(); h.busy = false; await _wait(0.4); await _snap("play")
	game.hud.menus.pause(); await _wait(0.6); await _snap("pause")
	game.hud.menus.resume(); await _wait(0.3)
	h.up.fire = 2; h.up.fan = 1; h.kept.assign(["inferno", "heavy", "pierce", "fan"])
	h.view.choose(["storm", "men", "frost"]); await _wait(1.2); await _snap("cards2"); h.view._whole.hide(); h.busy = false
	game.horde.dealt = {"gun": 60.0, "tank": 40.0, "boom": 50.0, "fire": 30.0, "pierce": 14.0}; h.lost = {"ball": 4}; game.clock = 31.5; h.score = 315; h.siege.wave = 4; h.siege.plan = {"what": "iron", "n": 18, "hard": true}; h.end("overrun"); await _wait(2.4); await _snap("end")
	game.pick(1); await _wait(1.5); h = game.arcade; h.siege.wave = 7; game.squad.add(29); game.clock = 204.0; h.won(Vector3(0, 1, -10)); await _wait(4.5); await _snap("won")
	quit()
