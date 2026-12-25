class_name Menus
extends Control
## The four STEEL screens and the two that hang behind them. Built once when the app starts; showing one only writes its words.

var game
var hud: Hud
var main: Control
var fin: Control
var stop: Control
var more: Control
var book: Control
var _back: TextureRect
var _dim: ColorRect
var _w := {}                      # the labels and pictures that change
var _born := 0
const BG := Rect2(0, 0, 720, 1600)

func setup(g, h: Hud) -> void:
	game = g; hud = h; process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = TextureRect.new(); _back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _back.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(_back)
	_dim = ColorRect.new(); _dim.color = Color(0.015, 0.018, 0.022, 0.74); _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _dim.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(_dim)
	main = _page(); fin = _page(); stop = _page(); more = _page(); book = _page()
	_build_main(); _build_end(); _build_stop(); _build_more(); _build_book()
	close()

func _page() -> Control:
	var hold_ := Control.new(); hold_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hold_.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hold_)
	var p := Steel.page(hold_); p.set_meta("whole", hold_)
	return p

func close() -> void:
	for p in [main, fin, stop, more, book]: p.get_meta("whole").hide()
	_back.hide(); _dim.hide(); hide()
	game.get_viewport().disable_3d = false

## picture: an opaque painting behind the page, so the bridge itself need not be drawn; else the scene shows through, darker
func _show(p: Control, picture := "") -> void:
	for q in [main, fin, stop, more, book]: q.get_meta("whole").visible = q == p
	show(); _born = Time.get_ticks_msec()
	_back.visible = picture != ""; _dim.visible = picture == ""
	if picture != "": _back.texture = Steel.tex(picture)
	game.get_viewport().disable_3d = picture != "" and game._warm <= 0       # at first everything is drawn once behind the title
	for b in p.find_children("*", "TextureButton", true, false): b.set_meta("born", _born)
	var w: Control = p.get_meta("whole"); w.modulate.a = 0.0; create_tween().tween_property(w, "modulate:a", 1.0, 0.16)

func settle() -> void: game.get_viewport().disable_3d = visible and _back.visible

func _shot(p: Control, id: String, r: Rect2) -> TextureRect: var t := Steel.lay(p, Steel.pic(id), r.position.x, r.position.y, r.size.x, r.size.y); t.clip_contents = true; return t

# ---- the main menu

func _build_main() -> void:
	Steel.embers(main)
	Steel.lay(main, Steel.tex("title"), 0, 100)
	_w.best = Steel.lay(main, Steel.tex("best"), 150, 1020)
	Steel.word(_w.best, "BEST", 32, Rect2(62, 0, 120, 122), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	_w.best_n = Steel.word(_w.best, "", 40, Rect2(170, 0, 188, 122), Steel.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	var b := Steel.press(main, "btn_play", 28, 1130, game, func(): game.pick(1))
	_w.play = b
	Steel.lay(main, Steel.tex("panel_fusions"), 30, 1360)
	Steel.word(main, "FUSIONS FOUND", 20, Rect2(70, 1392, 200, 32), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_w.found = Steel.word(main, "", 20, Rect2(300, 1392, 130, 32), Steel.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	_w.icons = []
	for i in 6: _w.icons.push_back(_shot(main, Hold.FUSE.keys()[i], Rect2(70 + i * 62, 1438, 50, 66)))
	var open := Button.new(); open.flat = true; open.position = Vector2(48, 1376); open.size = Vector2(404, 150); open.focus_mode = Control.FOCUS_NONE; main.add_child(open); open.pressed.connect(func(): if Time.get_ticks_msec() - _born > 350: game.audio.play("tap"); fusions())
	_w.knobs = Steel.lay(main, Steel.tex("panel_knobs"), 450, 1360)
	for k in 2:
		var o := Button.new(); o.flat = true; o.position = Vector2(470 + 100 * k, 1378); o.size = Vector2(100, 146); o.focus_mode = Control.FOCUS_NONE; main.add_child(o)
		o.pressed.connect((func(): sound(not game.audio.on)) if k == 0 else (func(): if Time.get_ticks_msec() - _born > 350: game.audio.play("tap"); _show(more, "back")))

func title() -> void:
	var r := Arcade.record("hold")
	_w.best.visible = r.best > 0
	Steel.write(_w.best_n, Arcade.written("hold", r.best))
	var known := HoldView.known()
	Steel.write(_w.found, "%d / 6" % known.size())
	for i in 6: _w.icons[i].visible = known.has(Hold.FUSE.keys()[i])
	_w.knobs.texture = Steel.tex("panel_knobs" if game.audio.on else "panel_knobs_off")
	_show(main, "back")

func sound(on: bool) -> void:
	game.audio.set_on(on); game.audio.play("tap")
	_w.knobs.texture = Steel.tex("panel_knobs" if on else "panel_knobs_off")
	_w.t_sound.texture_normal = Steel.tex("toggle_on" if on else "toggle_off")

# ---- after a run

func _build_end() -> void:
	_w.over = Steel.lay(fin, Steel.tex("head_overrun"), 50, 104)
	_w.over_t = Steel.word(fin, "", 62, Rect2(90, 110, 540, 116), Steel.RED)
	Steel.lay(fin, Steel.tex("counter"), 28, 250)
	_w.time = Steel.word(fin, "", 134, Rect2(96, 282, 440, 196), Steel.AMBER)
	_w.sec = Steel.lay(fin, Steel.tex("back"), 0, 0, 1, 1); _w.sec.hide()
	_w.was = Steel.word(fin, "", 25, Rect2(230, 498, 260, 50))
	Steel.lay(fin, Steel.tex("panel_why"), 30, 558)
	_w.why = Steel.word(fin, "", 28, Rect2(94, 588, 556, 56), Steel.RED, HORIZONTAL_ALIGNMENT_LEFT)
	_w.try = Steel.word(fin, "", 24, Rect2(94, 642, 556, 56), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	Steel.lay(fin, Steel.tex("panel_damage"), 30, 732)
	_w.rows = []
	for i in 5:
		var y := 816.0 + i * 58.0
		var row := {}
		row.pic = _shot(fin, "fire", Rect2(79, y + 3, 44, 44))
		row.name = Steel.word(fin, "", 23, Rect2(144, y, 114, 50), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		row.bar = NinePatchRect.new(); row.bar.texture = Steel.tex("fill_hot" if i == 0 else "fill"); row.bar.patch_margin_left = 9; row.bar.patch_margin_right = 9; row.bar.position = Vector2(263, y + 13); row.bar.size = Vector2(318, 22); row.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; fin.add_child(row.bar)
		row.n = Steel.word(fin, "", 23, Rect2(586, y, 66, 50), Steel.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
		_w.rows.push_back(row)
	_w.again = Steel.press(fin, "btn_again", 28, 1136, game, func(): hud.play_pressed.emit(), 550)
	Steel.press(fin, "btn_menu", 32, 1354, game, func(): game.menu(), 550)
	Steel.press(fin, "btn_fusions", 356, 1354, game, func(): fusions(true), 550)
	_w.p1 = Steel.word(fin, "", 16, Rect2(40, 1504, 640, 24), Steel.GREY); _w.p2 = Steel.word(fin, "", 14, Rect2(40, 1530, 640, 22), Color("#8b9297")); _w.p3 = Steel.word(fin, "", 14, Rect2(40, 1554, 640, 22), Color("#8b9297"))

func ending() -> void:
	var a: Hold = game.arcade
	var held: bool = a.over == "held"
	Steel.write(_w.over_t, ""); _w.over.show(); _w.over.texture = Steel.tex("head_held" if held else "head_overrun"); _w.again.texture_normal = Steel.tex("btn_next" if held else "btn_again")
	Steel.write(_w.was, (Words.say("arcade.standing", game.squad.total()) if held else Words.say("arcade.fell", a.siege.wave)) if not a.fresh or held else Words.say("arcade.new_best"))
	_w.was.add_theme_color_override("font_color", Steel.AMBER if a.fresh else Steel.CREAM)
	var why := a.lesson()
	_w.why.add_theme_color_override("font_color", Steel.AMBER if held else Steel.RED)
	Steel.write(_w.why, String(why[0]).to_upper()); Steel.write(_w.try, why[1])
	var s := a.shares()
	var all: Array = a.kept.duplicate()
	for v in ["tank", "heli", "rocket"]: if float(s.get(v, 0.0)) > 0.005: all.push_back(v)
	all = all.filter(func(u): return u != "frost")
	all.sort_custom(func(p, q): return float(s.get(p, 0.0)) > float(s.get(q, 0.0)))
	var top := maxf(0.01, float(s.get(all[0], 0.0))) if not all.is_empty() else 1.0
	for i in 5:
		var r: Dictionary = _w.rows[i]
		var on := i < all.size()
		for k in ["pic", "name", "bar", "n"]: r[k].visible = on
		if not on: continue
		var part := float(s.get(all[i], 0.0))
		r.pic.texture = Steel.pic(all[i])
		Steel.write(r.name, Words.say("arcade.names." + all[i]) if all[i] in ["tank", "heli", "rocket"] else HoldView.say(all[i], 0))
		Steel.write(r.n, "%d%%" % roundi(part * 100.0))
		r.bar.size.x = 0.0
		var tw := create_tween(); tw.tween_interval(0.25 + 0.07 * i); tw.tween_property(r.bar, "size:x", maxf(20.0, 318.0 * part / top), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var p: Dictionary = game.perf.summary()
	Steel.write(_w.p1, Words.say("perf_fps", [roundi(p.avg), roundi(p.low)]) + "   " + Words.say("perf_more", [p.monsters, roundi(p.sharp * 100), ProjectSettings.get_setting("application/config/version")]))
	Steel.write(_w.p2, p.slow); Steel.write(_w.p3, p.more)
	_show(fin, "back_end")
	var end_ := a.score / 10.0
	Steel.write(_w.time, "%.1f" % end_)
	_w.time.pivot_offset = _w.time.size * 0.5; _w.time.scale = Vector2(0.6, 0.6); create_tween().tween_property(_w.time, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---- the pause

func _build_stop() -> void:
	Steel.lay(stop, Steel.tex("sheet_pause"), 40, 240)
	_w.now = Steel.word(stop, "", 44, Rect2(200, 384, 320, 70), Steel.AMBER)
	_w.held = []; _w.pips = []
	for i in 5:
		_w.held.push_back(_shot(stop, "fire", Rect2(123 + i * 100, 477, 74, 74)))
		var row := []
		for k in 3: row.push_back(Steel.lay(stop, Steel.tex("pip_on"), 126 + i * 100 + k * 23, 568, 20, 8))
		_w.pips.push_back(row)
	Steel.press(stop, "btn_resume", 80, 600, game, func(): resume(), 150)
	Steel.press(stop, "btn_over", 84, 796, game, func(): hud.play_pressed.emit())
	Steel.press(stop, "btn_menu_wide", 84, 932, game, func(): game.get_tree().paused = false; game.menu())
	Steel.word(stop, "SOUND", 24, Rect2(108, 1112, 110, 58), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT); Steel.word(stop, "SHAKE", 24, Rect2(384, 1112, 110, 58), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_w.t_sound = TextureButton.new(); _w.t_sound.position = Vector2(216, 1108); stop.add_child(_w.t_sound); _w.t_sound.pressed.connect(func(): sound(not game.audio.on))
	_w.t_shake = TextureButton.new(); _w.t_shake.position = Vector2(492, 1108); stop.add_child(_w.t_shake); _w.t_shake.pressed.connect(func():
		game.fx.shaky = not game.fx.shaky; Arcade._keep("set", "still", 0 if game.fx.shaky else 1); game.audio.play("tap"); _w.t_shake.texture_normal = Steel.tex("toggle_on" if game.fx.shaky else "toggle_off"))

func pause() -> void:
	game.get_tree().paused = true
	Steel.write(_w.now, game.arcade.shown(game.arcade.score) if game.arcade else "")
	var h: Hold = game.arcade if game.arcade is Hold else null
	for i in 5:
		var id: String = h.kept[i] if h and i < h.kept.size() else ""
		_w.held[i].visible = id != ""
		if id != "": _w.held[i].texture = Steel.pic(id)
		for k in 3: _w.pips[i][k].visible = id != "" and Hold.UPS.has(id) and k < int(h.up[id])
	_w.t_sound.texture_normal = Steel.tex("toggle_on" if game.audio.on else "toggle_off"); _w.t_shake.texture_normal = Steel.tex("toggle_on" if game.fx.shaky else "toggle_off")
	_show(stop)

func resume() -> void:
	close(); game.get_tree().paused = false

# ---- what waits behind the main menu

func _build_more() -> void:
	Steel.lay(more, Steel.tex("sheet_more"), 40, 240)
	var all := [["btn_trial", 3], ["btn_level_1", 4]]
	for i in 2: Steel.press(more, all[i][0], 84, 470 + 160 * i, game, func(): game.pick(all[i][1]))
	Steel.press(more, "btn_back", 84, 1070, game, func(): title())
	Steel.word(more, "EARLIER TRIES", 20, Rect2(200, 408, 320, 40), Steel.GREY)

func _build_book() -> void:
	Steel.lay(book, Steel.tex("sheet_fusions"), 40, 240)
	_w.pages = []
	for i in 6:
		var f: String = Hold.FUSE.keys()[i]
		var y := 398.0 + i * 118.0
		var g := {}
		g.pic = _shot(book, f, Rect2(112, y + 10, 84, 84)); g.q = Steel.word(book, "?", 50, Rect2(112, y + 10, 84, 84), Color("#4a5056"))
		g.name = Steel.word(book, "", 32, Rect2(214, y + 8, 250, 46), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT); g.what = Steel.word(book, "", 18, Rect2(214, y + 54, 270, 38), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		g.halves = [_shot(book, Hold.FUSE[f][0], Rect2(496, y + 24, 54, 54)), _shot(book, Hold.FUSE[f][1], Rect2(556, y + 24, 54, 54))]
		_w.pages.push_back(g)
	_w.back = Steel.press(book, "btn_back", 84, 1112, game, func(): (_show(fin, "back_end") if _from_end else title()))

var _from_end := false
func fusions(from_end := false) -> void:
	_from_end = from_end
	var known := HoldView.known()
	for i in 6:
		var f: String = Hold.FUSE.keys()[i]
		var g: Dictionary = _w.pages[i]
		var on := known.has(f)
		g.pic.visible = on; g.q.visible = not on
		Steel.write(g.name, HoldView.say(f, 0) if on else "NOT FOUND YET"); g.name.add_theme_color_override("font_color", Steel.AMBER if on else Color("#7b8389"))
		Steel.write(g.what, HoldView.say(f, 1) if on else "%s with %s" % [HoldView.say(Hold.FUSE[f][0], 0), HoldView.say(Hold.FUSE[f][1], 0)])
		for h_ in g.halves: h_.modulate = Color.WHITE if on else Color(0.62, 0.62, 0.66)
	_show(book, "back_end" if from_end else "back")
