extends SceneTree
## Real touches on the real buttons: start, drag, lightning, pause, restart.
## godot --headless --path game -s tests/input_test.gd

var game
var bad := 0

func check(what: String, ok: bool) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1

func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p; e.pressed = down; e.index = 0
	Input.parse_input_event(e)

func tap(p: Vector2) -> void:
	touch(p, true); await frames(3); touch(p, false); await frames(3)

func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	root.size = Vector2i(720, 1600)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func run() -> void:
	await frames(12)
	print(root.get_visible_rect(), root.size, " touch=", DisplayServer.is_touchscreen_available())
	check("title first", game.state == "title")
	await create_timer(0.5).timeout
	await tap(Vector2(360, 1440))
	check("the button starts the round", game.state == "play")
	await create_timer(0.5).timeout
	var x0: float = game.squad.x
	touch(Vector2(300, 1000), true); await frames(2)
	for i in 10:
		var d := InputEventScreenDrag.new()
		d.position = Vector2(300 + i * 14, 1000); d.relative = Vector2(14, 0); d.index = 0
		Input.parse_input_event(d); await frames(2)
	touch(Vector2(440, 1000), false); await frames(20)
	check("dragging right moves the squad right (%.2f)" % (game.squad.x - x0), game.squad.x - x0 > 0.8)
	game.charge = 1.0
	await tap(Vector2(93, 1491))
	check("lightning goes off when it is full", game.charge < 0.5)
	await tap(Vector2(655, 94))
	check("pause", paused)
	var c: float = game.clock
	await frames(10)
	check("nothing moves while paused", game.clock == c)
	await tap(Vector2(655, 94))
	check("resume", not paused)
	game.crew_wiped()
	check("no robots left means losing", game.state == "lost")
	await create_timer(2.2).timeout
	await tap(Vector2(360, 896))
	check("try again starts over with 1 fighter", game.state == "play" and game.squad.total() == 1)
	print("INPUT TEST ", "PASSED" if bad == 0 else "FAILED")
	quit(bad)
