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
var shop: Control
var tour: Control
var lands: Control              # which countries are on the phone
var world: Control              # the planet, on which the next fight is chosen
var globe: Globe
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
	for k in ["main", "fin", "stop", "more", "book", "shop", "tour", "lands", "world"]: set(k, _page())
	_build_main(); _build_end(); _build_stop(); _build_more(); _build_book(); _build_shop(); _build_tour(); _build_lands()
	var t := Timer.new(); t.wait_time = 0.25; t.autostart = true; add_child(t); t.timeout.connect(_tick)
	globe = Globe.new(); globe.setup(self, world)
	close()

func _page() -> Control:
	var hold_ := Control.new(); hold_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hold_.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hold_)
	var p := Steel.page(hold_); p.set_meta("whole", hold_)
	return p

func close() -> void:
	for p in [main, fin, stop, more, book, shop, tour, lands, world]: p.get_meta("whole").hide()
	if _w.has("way_page"): _w.way_page.get_meta("whole").hide()
	_back.hide(); _dim.hide(); hide()
	game.get_viewport().disable_3d = false

## picture: an opaque painting behind the page, so the bridge itself need not be drawn; else the scene shows through, darker
func _show(p: Control, picture := "") -> void:
	for q in [main, fin, stop, more, book, shop, tour, lands, world]: q.get_meta("whole").visible = q == p
	show(); _born = Time.get_ticks_msec()
	_back.visible = picture != ""; _dim.visible = picture == ""
	if picture != "": _back.texture = painting(picture)
	game.get_viewport().disable_3d = picture != "" and game._warm <= 0       # at first everything is drawn once behind the title
	for b in p.find_children("*", "TextureButton", true, false): b.set_meta("born", _born)
	var w: Control = p.get_meta("whole"); w.modulate.a = 0.0; create_tween().tween_property(w, "modulate:a", 1.0, 0.16)

## the painting of the city that is fought for (tools/menus/cities.py); London's is the common one
func painting(name: String, id := "") -> Texture2D:
	if id == "": id = str(game.world.get("id", ""))
	var own := "res://worlds/%s/%s.webp" % [id, name]
	if not _painted.has(own): _painted[own] = load(own) if ResourceLoader.exists(own) else Steel.tex(name)
	return _painted[own]
var _painted := {}

func settle() -> void: game.get_viewport().disable_3d = visible and _back.visible

func _shot(p: Control, id: String, r: Rect2) -> TextureRect: var t := Steel.lay(p, Steel.pic(id), r.position.x, r.position.y, r.size.x, r.size.y); t.clip_contents = true; return t

# ---- the main menu

func _build_main() -> void:
	Steel.embers(main)
	Steel.lay(main, Steel.tex("title"), 0, 100)
	_w.best = Steel.lay(main, Steel.tex("best"), 150, 1020)
	_w.stage = Steel.word(_w.best, "", 36, Rect2(58, 0, 170, 122), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	Steel.lay(_w.best, Steel.tex("coin_small"), 318, 39, 44, 44)
	_w.coins = Steel.word(_w.best, "", 34, Rect2(212, 0, 98, 122), Steel.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	var b := Steel.press(main, "btn_play", 28, 1130, game, func(): _show(world, "back"); globe.open())
	_w.play = b
	_w.road = Steel.lay(main, Steel.tex("panel_road"), 30, 1360)
	_w.road_t = Steel.word(_w.road, "", 21, Rect2(38, 26, 370, 34), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_w.steps = []
	for i in 4:
		var at := Rect2(38 + i * 96, 70, 76, 58)
		var pic := _shot(_w.road, Stages.FIRST.values()[i], at) if i < 3 else Steel.lay(_w.road, Steel.tex("coin_small"), at.position.x + 3, at.position.y + 12, 34, 34)
		_w.steps.push_back([pic, Steel.word(_w.road, "", 26 if i < 3 else 24, at if i < 3 else Rect2(at.position.x + 36, at.position.y, 38, 58), Color("#8b9297") if i < 3 else Steel.AMBER)])
	_w.store = Steel.lay(main, Steel.tex("panel_shop"), 30, 1360)
	_w.store_t = Steel.word(_w.store, "", 24, Rect2(160, 96, 200, 34), Steel.AMBER)
	var open := Button.new(); open.flat = true; open.position = Vector2(48, 1376); open.size = Vector2(404, 150); open.focus_mode = Control.FOCUS_NONE; main.add_child(open)
	open.pressed.connect(func(): if Stages.shop() and Time.get_ticks_msec() - _born > 350: game.audio.play("tap"); store("main"))
	_w.knobs = Steel.lay(main, Steel.tex("panel_knobs"), 450, 1360)
	for k in 2:
		var o := Button.new(); o.flat = true; o.position = Vector2(470 + 100 * k, 1378); o.size = Vector2(100, 146); o.focus_mode = Control.FOCUS_NONE; main.add_child(o)
		o.pressed.connect((func(): var to: bool = not (game.audio.on or game.audio.tune); sound(to); music(to)) if k == 0 else (func(): if Time.get_ticks_msec() - _born > 350: game.audio.play("tap"); _show(more, "back")))

## on the way to another country: its name, while its bridge is loaded
func leave(l: Dictionary) -> void:
	if not _w.has("way"):
		var p := _page(); _w.way_page = p; _w.way = Steel.word(p, "", 92, Rect2(40, 700, 640, 130), Steel.CREAM); _w.way_at = Steel.word(p, "", 40, Rect2(40, 830, 640, 60), Steel.AMBER)
	Steel.write(_w.way, l.name); Steel.write(_w.way_at, l.place)
	_show(_w.way_page, "back"); _back.texture = painting("back", str(l.get("world", ""))); _w.way_page.get_meta("whole").modulate.a = 1.0; _w.way_page.get_meta("whole").show()

## the fight goes on in a country that isn't on the phone
func wanting() -> void: _show(world, "back"); globe.open()

func title() -> void:
	if not Countries.travels: Stages.home()
	Packs.node.ahead()
	var n := Stages.now()
	Steel.write(_w.stage, Words.say("arcade.stage", n)); Steel.write(_w.coins, str(Stages.coins()))
	_w.road.visible = not Stages.shop(); _w.store.visible = Stages.shop()
	Steel.write(_w.store_t, "%d COINS" % Stages.coins())
	var next := Stages.next_gift()
	Steel.write(_w.road_t, ("THE SHOP OPENS AT STAGE %d" if next == Stages.SHOP_AT else "NEXT POWER-UP AT STAGE %d") % next)
	for i in 4:
		var at: int = Stages.FIRST.keys()[i] if i < 3 else Stages.SHOP_AT
		var on := n >= at
		if i < 3: _w.steps[i][0].visible = on; Steel.write(_w.steps[i][1], "" if on else str(at))
		else: Steel.write(_w.steps[i][1], str(at))
	_knob()
	_show(main, "back")

func sound(on: bool) -> void:
	game.audio.set_on(on); game.audio.play("tap"); _knob()
func music(on: bool) -> void:
	game.audio.set_tune(on); game.audio.play("tap"); _knob()

## the main menu's button is for both at once; the pause and MORE have a switch for each
func _knob() -> void:
	_w.knobs.texture = Steel.tex("panel_knobs" if game.audio.on or game.audio.tune else "panel_knobs_off")
	for t in _switches: t[0].texture_normal = Steel.tex("toggle_on" if {"music": game.audio.tune, "sound": game.audio.on, "shake": game.fx.shaky}[t[1]] else "toggle_off")
var _switches: Array = []
func _switch(p: Control, what: String, x: float, y: float) -> void:
	Steel.word(p, what.to_upper(), 24, Rect2(x, y + 4, 106, 58), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	var t := TextureButton.new(); t.position = Vector2(x + 104, y); p.add_child(t); _switches.push_back([t, what])
	t.pressed.connect(_flip.bind(what))

func _flip(what: String) -> void:
	if what == "music": music(not game.audio.tune)
	elif what == "sound": sound(not game.audio.on)
	else: game.fx.shaky = not game.fx.shaky; Arcade._keep("set", "still", 0 if game.fx.shaky else 1); game.audio.play("tap"); _knob()

# ---- after a run

func _build_end() -> void:
	_w.over = Steel.lay(fin, Steel.tex("head_overrun"), 50, 104)
	_w.over_t = Steel.word(fin, "", 62, Rect2(90, 110, 540, 116), Steel.RED)
	Steel.lay(fin, Steel.tex("counter"), 28, 250)
	_w.time = Steel.word(fin, "", 134, Rect2(96, 282, 440, 196), Steel.AMBER)
	_w.sec = Steel.lay(fin, Steel.tex("back"), 0, 0, 1, 1); _w.sec.hide()
	_w.which = Steel.word(fin, "", 27, Rect2(520, 316, 122, 40), Steel.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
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
	_w.got = Steel.lay(fin, Steel.tex("plate_coins"), 356, 1354)
	_w.to_shop = Steel.press(fin, "btn_shop", 356, 1354, game, func(): store("end"), 550)
	_w.gain = Steel.word(fin, "", 34, Rect2(458, 1376, 196, 54), Steel.AMBER); _w.sum = Steel.word(fin, "", 19, Rect2(458, 1426, 196, 32), Steel.CREAM)
	_w.p1 = Steel.word(fin, "", 16, Rect2(40, 1504, 640, 24), Steel.GREY); _w.p2 = Steel.word(fin, "", 14, Rect2(40, 1530, 640, 22), Color("#8b9297")); _w.p3 = Steel.word(fin, "", 14, Rect2(40, 1554, 640, 22), Color("#8b9297"))

func ending() -> void:
	var a: Hold = game.arcade
	var held: bool = a.over == "held"
	Steel.write(_w.over_t, ""); _w.over.show(); _w.over.texture = Steel.tex(("head_held_square" if game.world.has("square") else "head_held") if held else "head_overrun"); _w.again.texture_normal = Steel.tex("btn_next" if held else "btn_again")
	Steel.write(_w.which, Words.say("arcade.stage", a.siege.stage))
	Steel.write(_w.was, Words.say("arcade.standing", game.squad.total()) if held else (Words.say("arcade.fell", [a.siege.wave, a.siege.last]) if a.siege.wave <= a.siege.last else Words.say("arcade.fell_boss", Words.say(game.world.words + ".boss"))))
	_w.was.add_theme_color_override("font_color", Steel.CREAM)
	Steel.write(_w.gain, "%d COINS" % a.coins)
	Steel.write(_w.sum, ("SHOP  %d" if Stages.shop() else "TOTAL  %d") % Stages.coins())
	_w.got.visible = not Stages.shop(); _w.to_shop.visible = Stages.shop()
	var why := a.lesson()
	_w.why.add_theme_color_override("font_color", Steel.AMBER if held else Steel.RED)
	Steel.write(_w.why, String(why[0]).to_upper()); Steel.write(_w.try, why[1])
	var s := a.shares(true)
	var all: Array = a.kept.duplicate()
	for v in ["tank", "golem", "heli", "plane", "rocket", "laser", "sentry", "gun"]: if float(s.get(v, 0.0)) > 0.005 and not v in all: all.push_back(v)
	all = all.filter(func(u): return not u in ["frost", "men", "wind", "fast", "heavy", "fan"])
	all.sort_custom(func(p, q): return float(s.get(p, 0.0)) > float(s.get(q, 0.0)))
	var top := maxf(0.01, float(s.get(all[0], 0.0))) if not all.is_empty() else 1.0
	for i in 5:
		var r: Dictionary = _w.rows[i]
		var on := i < all.size()
		for k in ["pic", "name", "bar", "n"]: r[k].visible = on
		if not on: continue
		var part := float(s.get(all[i], 0.0))
		r.pic.texture = Steel.pic(all[i] if all[i] != "gun" else "men")
		Steel.write(r.name, Words.say("arcade.names." + all[i]) if all[i] in ["tank", "golem", "heli", "plane", "rocket", "gun"] else HoldView.say(all[i], 0))
		Steel.write(r.n, "%d%%" % roundi(part * 100.0))
		r.bar.size.x = 0.0
		var tw := create_tween(); tw.tween_interval(0.25 + 0.07 * i); tw.tween_property(r.bar, "size:x", maxf(20.0, 318.0 * part / top), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var p: Dictionary = game.perf.summary()
	Steel.write(_w.p1, Words.say("perf_fps", [roundi(p.avg), roundi(p.low)]) + "   " + Words.say("perf_more", [p.monsters, roundi(p.sharp * 100), ProjectSettings.get_setting("application/config/version")]))
	Steel.write(_w.p2, p.slow); Steel.write(_w.p3, p.more)
	Packs.node.ahead(); _show(fin, "back_end")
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
	_switch(stop, "music", 108, 1076); _switch(stop, "sound", 384, 1076); _switch(stop, "shake", 246, 1150)

func pause() -> void:
	game.get_tree().paused = true
	Steel.write(_w.now, game.arcade.shown(game.arcade.score) if game.arcade else "")
	var h: Hold = game.arcade if game.arcade is Hold else null
	for i in 5:
		var id: String = h.kept[i] if h and i < h.kept.size() else ""
		_w.held[i].visible = id != ""
		if id != "": _w.held[i].texture = Steel.pic(id)
		for k in 3: _w.pips[i][k].visible = id != "" and Hold.UPS.has(id) and k < int(h.up[id])
	_knob()
	_show(stop)

func resume() -> void:
	close(); game.get_tree().paused = false

# ---- what waits behind the main menu

func _build_more() -> void:
	Steel.lay(more, Steel.tex("sheet_more"), 40, 240)
	Steel.press(more, "btn_lands", 84, 590, game, func(): _sure = ""; _lands(); _show(lands, "back"))
	Steel.word(more, "FOR TESTING", 20, Rect2(200, 786, 320, 40), Steel.GREY)
	Steel.press(more, "btn_stages", 84, 830, game, func(): tours())
	Steel.press(more, "btn_back", 84, 1070, game, func(): title())
	_switch(more, "music", 108, 420); _switch(more, "sound", 384, 420); _switch(more, "shake", 246, 498)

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
	_w.back = Steel.press(book, "btn_back", 84, 1112, game, func(): store(_from))

func fusions() -> void:
	var known := HoldView.known()
	for i in 6:
		var f: String = Hold.FUSE.keys()[i]
		var g: Dictionary = _w.pages[i]
		var on := known.has(f)
		g.pic.visible = on; g.q.visible = not on
		Steel.write(g.name, HoldView.say(f, 0) if on else "NOT FOUND YET"); g.name.add_theme_color_override("font_color", Steel.AMBER if on else Color("#7b8389"))
		Steel.write(g.what, HoldView.say(f, 1) if on else "%s with %s" % [HoldView.say(Hold.FUSE[f][0], 0), HoldView.say(Hold.FUSE[f][1], 0)])
		for h_ in g.halves: h_.modulate = Color.WHITE if on else Color(0.62, 0.62, 0.66)
	_show(book, "back_end" if _from == "end" else "back")

# ---- any stage, only to look at it

var _tours: Array = []            # {world, all: what is there when it is on the phone, get, words, bar}
func _build_tour() -> void:
	Steel.lay(tour, Steel.tex("sheet_stages"), 40, 240)
	Steel.word(tour, "ONLY A LOOK: NOTHING HERE IS SAVED", 20, Rect2(130, 396, 460, 34), Steel.GREY)
	var all := Countries.open()
	for l in all.size():
		var tall := 650.0 / maxi(2, all.size()); var row := minf(112.0, (tall - 44.0) * 0.5)
		var top := 434.0 + tall * l; var w: String = all[l].world
		Steel.word(tour, all[l].name, 30, Rect2(110, top, 500, 44), Steel.AMBER)
		var t := {"world": w, "all": []}
		for i in Countries.STAGES:
			var n: int = l * Countries.STAGES + i + 1
			var x := 78.0 + 114.0 * (i % 5); var y := top + 42.0 + row * (i / 5)
			var b := Steel.press(tour, "btn_num", x, y, game, func():
				Stages.jump(n)
				if n >= Stages.SHOP_AT: store("tour")
				else: game.pick(1))
			var k := minf(0.68, row / 136.0)
			b.scale = Vector2(0.42, k)
			t.all.append_array([b, Steel.word(tour, str(n), 34, Rect2(x + 4, y + 8 * k / 0.68, 104, 129.0 * k))])
		t.get = Steel.press(tour, "btn_get", 220, top + 38, game, func(): Packs.node.retry(w); _tours_()); t.get.scale = Vector2(0.5, 0.45)
		t.words = Steel.word(tour, "", 22, Rect2(110, top + 122, 500, 32), Steel.CREAM); t.bar = bar(tour, Rect2(160, top + 84, 400, 20)); _tours.push_back(t)
	Steel.press(tour, "btn_back", 84, 1112, game, func(): title())

func tours() -> void: _tours_(); _show(tour, "back")
func _tours_() -> void:
	for t in _tours:
		var have := Packs.here(t.world); var on: bool = Packs.node.coming(t.world)
		for q in t.all: q.visible = have
		t.get.visible = not have and not on; t.words.visible = not have
		for q in t.bar: q.visible = on
		if have: continue
		Steel.write(t.words, Packs.node.say(t.world)); fill(t.bar, Packs.node.part(t.world))

## a bar that fills: its bed and what is in it
func bar(p: Control, r: Rect2) -> Array:
	var bed := ColorRect.new(); bed.color = Color(0.03, 0.035, 0.04, 0.9); bed.position = r.position; bed.size = r.size; bed.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(bed)
	var f := NinePatchRect.new(); f.texture = Steel.tex("fill_hot"); f.patch_margin_left = 9; f.patch_margin_right = 9; f.position = r.position; f.size = r.size; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.set_meta("wide", r.size.x); p.add_child(f)
	return [bed, f]
func fill(b: Array, k: float) -> void: b[1].size.x = maxf(20.0, float(b[1].get_meta("wide")) * k)

# ---- the countries on the phone

var _rows: Array = []
var _sure := ""                  # the one whose DELETE was pressed once
func _build_lands() -> void:
	Steel.lay(lands, Steel.tex("sheet_lands"), 40, 240)
	Steel.word(lands, "DELETE ONE TO FREE SPACE. YOUR STAGES AND COINS STAY.", 20, Rect2(104, 396, 512, 34), Steel.GREY)
	var all := Countries.open()
	for i in all.size():
		var y := 446.0 + 124.0 * i; var w: String = all[i].world
		Steel.word(lands, all[i].name, 34, Rect2(104, y + 8, 300, 50), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
		var say := Steel.word(lands, "", 21, Rect2(104, y + 56, 320, 36), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		var b := Steel.press(lands, "btn_num", 424, y, game, func(): _land(w)); b.scale = Vector2(0.72, 0.72)
		_rows.push_back([w, say, b, Steel.word(lands, "", 24, Rect2(434, y + 10, 174, 82))])
	Steel.press(lands, "btn_back", 84, 1112, game, func(): _show(more, "back"))

func _lands() -> void:
	for r in _rows:
		var own := Packs.apart(r[0]); r[2].visible = own; r[3].visible = own; Steel.write(r[1], Packs.node.say(r[0]))
		if own: Steel.write(r[3], "STOP" if Packs.node.coming(r[0]) else (("SURE?" if _sure == r[0] else "DELETE") if Packs.here(r[0]) else "DOWNLOAD")); r[3].add_theme_color_override("font_color", Steel.RED if _sure == r[0] else Steel.CREAM)

func _land(w: String) -> void:
	if Packs.node.coming(w): Packs.node.delete(w)
	elif not Packs.here(w): Packs.node.retry(w)
	elif _sure != w: _sure = w; _lands(); return
	else:
		Packs.node.delete(w)
		if str(game.world.id) == w: _back.texture = Steel.tex("back"); Countries.travels = false; _sure = ""; game.get_tree().reload_current_scene(); return          # its own pictures were on the screen
	_sure = ""; _lands()

func _tick() -> void:
	if tour.is_visible_in_tree(): _tours_()
	if lands.is_visible_in_tree(): _lands()

# ---- the shop

var _from := "main"              # the screen the shop was opened from: main, end or tour
var _look := ""                  # the card that is looked at

func _build_shop() -> void:
	Steel.lay(shop, Steel.tex("sheet_shop"), 10, 52)
	_w.purse = Steel.word(shop, "", 28, Rect2(290, 198, 180, 46), Steel.AMBER)
	_w.mark = Steel.lay(shop, Steel.tex("cell_on"), 0, 0)
	_w.goods = {}
	for i in Stages.PRICES.size():
		var u: String = Stages.PRICES.keys()[i]
		var at := Vector2(98 + (i % 4) * 133, 274 + (i / 4) * 168)
		var pic := _shot(shop, u, Rect2(at.x + 9, at.y + 9, 106, 106))
		var l := Steel.word(shop, "", 19, Rect2(at.x - 4, at.y + 119, 132, 32))
		var b := Button.new(); b.flat = true; b.position = at; b.size = Vector2(124, 152); b.focus_mode = Control.FOCUS_NONE; shop.add_child(b)
		b.pressed.connect(func(): if Time.get_ticks_msec() - _born > 300: game.audio.play("tap"); look(u))
		_w.goods[u] = [pic, l, at]
	_w.good = Steel.word(shop, "", 36, Rect2(108, 972, 504, 56), Steel.CREAM)
	_w.good_w = Steel.word(shop, "", 22, Rect2(108, 1026, 504, 40), Steel.CREAM)
	_w.good_m = Steel.word(shop, "", 19, Rect2(108, 1070, 504, 36), Steel.GREY)
	_w.buy = Steel.press(shop, "btn_buy", 80, 1138, game, func(): _purchase(), 300)
	_w.no = Steel.word(shop, "", 26, Rect2(100, 1158, 520, 140), Steel.GREY)
	var out := Steel.press(shop, "btn_menu", 62, 1356, game, func(): title(), 300)
	_w.books = Steel.press(shop, "btn_fusions", 358, 1356, game, func(): fusions(), 300)
	_w.go = Steel.press(shop, "btn_go", 358, 1356, game, func(): game.pick(1), 300)
	for b in [out, _w.books, _w.go]: b.scale = Vector2(0.9, 0.9)

func store(from: String) -> void:
	_from = from
	if _look == "": _look = Stages.PRICES.keys()[0]
	_w.books.visible = from != "tour"; _w.go.visible = from == "tour"
	look(_look)
	_show(shop, "back_end" if from == "end" else "back")

func look(u: String) -> void:
	_look = u
	var mine := Stages.owned()
	Steel.write(_w.purse, str(Stages.coins()))
	for v in _w.goods:
		var g: Array = _w.goods[v]
		var have := mine.has(v)
		g[0].modulate = Color.WHITE if have or Stages.coins() >= Stages.PRICES[v] else Color(0.5, 0.5, 0.53)
		Steel.write(g[1], "OWNED" if have else str(Stages.PRICES[v]))
		g[1].add_theme_color_override("font_color", Steel.CREAM if have else (Steel.AMBER if Stages.coins() >= Stages.PRICES[v] else Color("#8b9297")))
	_w.mark.position = _w.goods[u][2] - Vector2(22, 22)
	Steel.write(_w.good, HoldView.say(u, 0)); Steel.write(_w.good_w, HoldView.say(u, 1))
	var p := Hold.partner(u)
	Steel.write(_w.good_m, "WITH %s IT BECOMES %s" % [HoldView.say(p[0], 0), HoldView.say(p[1], 0)] if p[0] != "" else "")
	var short: int = int(Stages.PRICES[u]) - Stages.coins()
	_w.buy.visible = not mine.has(u) and short <= 0
	Steel.write(_w.no, "" if _w.buy.visible else ("YOURS: IT NOW COMES UP AMONG THE CHOICES" if mine.has(u) else "%d MORE COINS" % short))

func _purchase() -> void:
	if not Stages.buy(_look): return
	game.audio.play("double", 1.1); look(_look)
