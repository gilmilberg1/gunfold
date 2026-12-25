extends SceneTree
## pictures of the planet screen: godot -s tests/globe.gd
var game
func _init() -> void: _run()
func _wait(s: float) -> void: await create_timer(s, true, false, true).timeout
func _snap(n: String) -> void: await process_frame; root.get_texture().get_image().save_png("/tmp/menus/%s.png" % n)
func _run() -> void:
	await process_frame
	Arcade._keep("stage", "hold", 1); Countries.put(4)
	game = load("res://main.tscn").instantiate(); root.add_child(game); current_scene = game
	await _wait(2.5); var m = game.hud.menus; await _snap("g_main")
	m._show(m.world, "back"); m.globe.open(); await _wait(0.25); await _snap("g_far"); await _wait(3.5); await _snap("g_near")
	m.globe._tap(m.globe._pins[2].all.position); await _wait(1.5); await _snap("g_france")
	m.globe.away(); await _wait(1.8); await _snap("g_whole"); m.globe._spin = Vector2(2.0, 0.0); m.globe._aim = Vector2.INF; await _wait(1.2); await _snap("g_spin")
	Countries.put(11); m._show(m.world, "back"); m.globe.open(); await _wait(4.0); await _snap("g_eleven")
	quit()
