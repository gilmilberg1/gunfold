class_name Hud
extends CanvasLayer
## Everything drawn over the street, following the approved picture.

signal play_pressed
signal power_pressed
signal pause_pressed(on: bool)

var game
var ui: Dictionary
var bold: Font
var title: Font
var root: Control
var coins: Label
var wave: Label
var bar: Bar
var boss_box: Control
var boss_bar: Bar
var boss_name: Label
var crew: Label
var tag: Panel
var grown: Label
var _gw: Tween
var power: PowerButton
var fps: Label
var note: Label
var cover: Control
var play_only: Control      # everything that makes no sense on the title screen
var hint: Control
var _tw: Tween

class Bar extends Control:
	var value := 0.0: set = _set_value
	var color := Color.WHITE
	var back := Color(0.5, 0.5, 0.6, 0.35)
	func _set_value(v: float) -> void:
		if absf(v - value) > 0.002: value = v; queue_redraw()
	func _draw() -> void:
		_pill(size.x, back)
		if value > 0.01: _pill(maxf(size.y, size.x * clampf(value, 0, 1)), color)
	func _pill(w: float, c: Color) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(int(size.y / 2))
		draw_style_box(s, Rect2(0, 0, w, size.y))
		if c != back: draw_rect(Rect2(size.y * 0.5, size.y * 0.18, maxf(0, w - size.y), size.y * 0.2), Color(1, 1, 1, 0.35))

## the filling of a bar cut from a painted strip, with its rounded ends kept whole
class Strip extends Bar:
	var picture: Texture2D
	func _draw() -> void:
		var w := size.x * clampf(value, 0.0, 1.0)
		if w < 10.0: return
		var s := StyleBoxTexture.new()
		s.texture = picture; s.texture_margin_left = 26; s.texture_margin_right = 26
		var k := size.y / picture.get_height()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		draw_style_box(s, Rect2(0, 0, maxf(w / k, 54.0), picture.get_height()))

class Dots extends Control:
	var level := 1: set = _set_level
	var color := Color.WHITE
	func _set_level(v: int) -> void: level = v; queue_redraw()
	func _draw() -> void:
		for i in 5:
			var s := StyleBoxFlat.new()
			s.bg_color = color if i < level else Color(1, 1, 1, 0.3)
			s.set_corner_radius_all(4)
			draw_style_box(s, Rect2(i * 22, 0, 17, 17))

class CoinIcon extends Control:
	func _draw() -> void:
		var c := size / 2
		draw_circle(c, 19, Color("#ffb52e")); draw_arc(c, 13, 0, TAU, 28, Color("#c97a10"), 3.0, true); draw_circle(c, 7, Color("#ffdb7a"))

class CrewIcon extends Control:
	var ink := Color.WHITE
	func _draw() -> void:
		draw_circle(Vector2(18, 12), 10, ink)
		var s := StyleBoxFlat.new(); s.bg_color = ink; s.corner_radius_top_left = 14; s.corner_radius_top_right = 14; s.corner_radius_bottom_left = 5; s.corner_radius_bottom_right = 5
		draw_style_box(s, Rect2(2, 24, 32, 18))

class PauseIcon extends Control:
	var paused := false
	var ink := Color.WHITE
	func _draw() -> void:
		var c := size / 2
		if paused: draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -15), c + Vector2(16, 0), c + Vector2(-10, 15)]), ink)
		else: draw_rect(Rect2(c.x - 13, c.y - 15, 9, 30), ink); draw_rect(Rect2(c.x + 4, c.y - 15, 9, 30), ink)

class PowerButton extends Control:
	var charge := 0.0
	var line := Color.WHITE
	var accent := Color.WHITE
	var panel := Color.BLACK
	var skin: Texture2D
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var c := size / 2
		var full := charge >= 1.0
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		if full: draw_circle(c, 62 + pulse * 7, Color(accent, 0.28))
		if skin:
			var grow := 1.0 + (0.04 * pulse if full else 0.0)
			var s := skin.get_size() * 0.5 * grow
			draw_texture_rect(skin, Rect2(c - Vector2(140.0, 135.5) * 0.5 * grow, s), false, Color.WHITE if full else Color(0.80, 0.80, 0.82))
			draw_arc(c, 45.5 * grow, -PI / 2, -PI / 2 + TAU * clampf(charge, 0.001, 1.0), 48, Color(accent).darkened(0.25), 10.0, true)
			draw_arc(c, 46.5 * grow, -PI / 2, -PI / 2 + TAU * clampf(charge, 0.001, 1.0), 48, Color(accent).lightened(0.25), 5.0, true)
			return
		draw_circle(c, 58, Color(panel, 0.93)); if line.a > 0.0: draw_arc(c, 58, 0, TAU, 48, line, 4.0, true)
		draw_arc(c, 48, -PI / 2, -PI / 2 + TAU * clampf(charge, 0.001, 1.0), 48, accent, 8.0, true)
		var k := 1.0 + (0.1 * pulse if full else 0.0)
		var bolt := PackedVector2Array()
		for p in [Vector2(8, -32), Vector2(-20, 5), Vector2(-3, 5), Vector2(-9, 33), Vector2(21, -7), Vector2(4, -7)]: bolt.push_back(c + p * k)
		draw_colored_polygon(bolt, Color("#ffd23a") if full else Color("#b08f45"))

class Arrows extends Control:
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var c := size / 2
		var t := Time.get_ticks_msec() * 0.001
		for side in [-1, 1]:
			for i in 3:
				var a := 0.25 + 0.65 * maxf(0.0, sin(t * 5.0 - i * 0.9))
				var o := c + Vector2(side * (44 + i * 19), 0)
				draw_polyline(PackedVector2Array([o + Vector2(-side * 7, -14), o + Vector2(side * 6, 0), o + Vector2(-side * 7, 14)]), Color(1, 1, 1, a), 5.0, true)
		draw_circle(c + Vector2(sin(t * 2.4) * 20, 0), 19, Color("#ff3fae")); draw_circle(c + Vector2(sin(t * 2.4) * 20, 0), 13, Color.WHITE)

func _weight(path: String, w: int) -> Font:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.variation_opentype = {"wght": w}
	return v

func setup(g, world: Dictionary) -> void:
	game = g
	ui = world.ui
	process_mode = Node.PROCESS_MODE_ALWAYS
	bold = _weight("res://fonts/Rubik.ttf", 800)
	title = load("res://fonts/SecularOne.ttf")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(root)
	var screen := root
	play_only = Control.new(); play_only.set_anchors_preset(Control.PRESET_FULL_RECT); play_only.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(play_only)
	root = play_only          # the panels below hang on it
	# top row
	var top := 58.0
	var skin: String = ui.get("skin", "")
	var p := _panel(Rect2(28, top, 158, 72), 0.0) if skin == "" else _plate(skin, "coin", Rect2(16, top + 2, 170, 70), 0.0)
	if skin == "":
		var ci := CoinIcon.new(); ci.position = Vector2(14, 14); ci.size = Vector2(44, 44); p.add_child(ci)
	coins = _text(p, "0", 28 if skin == "" else 31, Rect2(58, 0, 92, 72))
	p = _panel(Rect2(-152, top, 304, 72), 0.5) if skin == "" else _plate(skin, "level", Rect2(-167, top - 12, 335, 103), 0.5)
	wave = _text(p, Words.say("level", 1), 30, Rect2(0, 3, 304, 40) if skin == "" else Rect2(0, 18, 335, 40))
	bar = Bar.new() if skin == "" else Strip.new(); bar.position = Vector2(26, 46); bar.size = Vector2(252, 14); bar.color = Color(ui.line) if Color(ui.line).a > 0.0 else Color(ui.accent); p.add_child(bar)
	if skin != "":
		(bar as Strip).picture = load(skin % "fill"); bar.position = Vector2(39, 57); bar.size = Vector2(256, 15)
		wave.position = Vector2(0, 24); wave.size = Vector2(335, 38)
	p = _panel(Rect2(-102, top, 74, 72), 1.0) if skin == "" else _plate(skin, "pause", Rect2(-106, top - 5, 90, 85), 1.0)
	var pi := PauseIcon.new(); pi.ink = Color(ui.text); pi.size = Vector2(74, 72); pi.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(pi); pi.modulate.a = 1.0 if skin == "" else 0.0
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == 1:
			pi.paused = not pi.paused; pi.queue_redraw(); pause_pressed.emit(pi.paused))
	# boss
	boss_box = Control.new(); boss_box.anchor_left = 0.5; boss_box.anchor_right = 0.5; boss_box.offset_left = -180; boss_box.offset_right = 180; boss_box.offset_top = top + 100; boss_box.offset_bottom = top + 160; boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(boss_box)
	boss_name = _text(boss_box, Words.say(world.words + ".boss"), 28, Rect2(0, 0, 360, 34)); _outline(boss_name, 8)
	boss_bar = Bar.new(); boss_bar.position = Vector2(4, 38); boss_bar.size = Vector2(352, 18); boss_bar.color = Color("#ff3b4e"); boss_bar.back = Color(0, 0, 0, 0.5); boss_box.add_child(boss_bar)
	boss_box.hide()
	# bottom row
	power = PowerButton.new(); power.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); power.position = Vector2(26, -176); power.size = Vector2(134, 134); power.line = Color(ui.line); power.accent = Color(ui.accent); power.panel = Color(ui.panel); root.add_child(power)
	if skin != "": power.skin = load(skin % "power")
	power.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == 1: power_pressed.emit())
	# the number that matters most rides along under the squad
	tag = _panel(Rect2(0, 0, 140, 56), 0.0) if skin == "" else _plate(skin, "crew", Rect2(0, 0, 145, 60), 0.0)
	tag.size = Vector2(140, 56) if skin == "" else Vector2(145, 60)
	crew = _text(tag, "1", 36, Rect2(6, 0, 88, 56))
	var ic := CrewIcon.new(); ic.ink = Color(ui.text); ic.position = Vector2(97, 9); ic.scale = Vector2(0.86, 0.86); tag.add_child(ic)
	if skin != "": ic.hide(); crew.position = Vector2(8, 0); crew.size = Vector2(78, 60)
	grown = _text(root, "", 64, Rect2(0, 0, 360, 80)); grown.add_theme_font_override("font", title); grown.modulate.a = 0.0; _outline(grown, 16); grown.add_theme_color_override("font_color", Color.WHITE)
	hint = Arrows.new(); hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); hint.position = Vector2(-130, -112); hint.size = Vector2(260, 50); hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hint)
	note = _text(root, "", 74, Rect2(0, 0, 10, 10)); note.anchor_left = 0.5; note.anchor_right = 0.5; note.offset_left = -360; note.offset_right = 360; note.offset_top = 178; note.offset_bottom = 288; note.pivot_offset = Vector2(360, 55); note.add_theme_font_override("font", title); _outline(note, 18); note.modulate.a = 0.0; note.add_theme_color_override("font_color", Color.WHITE)
	fps = _text(root, "", 18, Rect2(30, top + 78, 300, 26)); fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; fps.modulate = Color(1, 1, 1, 0.75); _outline(fps, 5)
	root = screen

func _panel(r: Rect2, ax: float, ay := 0.0) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(Color(ui.panel), float(ui.get("solid", 0.9))); s.border_color = Color(ui.line); s.set_border_width_all(int(ui.get("border", 4))); s.set_corner_radius_all(int(ui.get("round", 20))); s.anti_aliasing = true
	p.add_theme_stylebox_override("panel", s)
	p.anchor_left = ax; p.anchor_right = ax; p.anchor_top = ay; p.anchor_bottom = ay
	p.offset_left = r.position.x; p.offset_top = r.position.y; p.offset_right = r.end.x; p.offset_bottom = r.end.y
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	return p

## a painted plate in place of a drawn one; the picture is twice as fine as it is shown
func _plate(skin: String, piece: String, r: Rect2, ax: float) -> Panel:
	var p := Panel.new()
	var s := StyleBoxTexture.new()
	s.texture = load(skin % piece)
	p.add_theme_stylebox_override("panel", s)
	p.anchor_left = ax; p.anchor_right = ax
	p.offset_left = r.position.x; p.offset_top = r.position.y; p.offset_right = r.end.x; p.offset_bottom = r.end.y
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	return p

func _text(parent: Control, t: String, px: int, r: Rect2) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", bold)
	l.add_theme_font_size_override("font_size", px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = r.position; l.size = r.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", Color(ui.text))
	parent.add_child(l)
	return l

func _outline(l: Label, w: int) -> void:
	l.add_theme_constant_override("outline_size", w)
	l.add_theme_color_override("font_outline_color", Color(ui.get("ink", "#150a33")))

func banner(t: String, c: Color, hold := 0.7) -> void:
	note.text = t
	note.offset_top = 178 + (75 if boss_box.visible else 0); note.offset_bottom = note.offset_top + 110
	note.modulate = Color(c.lightened(0.35), 1.0)
	note.scale = Vector2(0.4, 0.4)
	if _tw: _tw.kill()
	_tw = create_tween()
	_tw.tween_property(note, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(hold)
	_tw.tween_property(note, "modulate:a", 0.0, 0.3)

func follow(p: Vector2) -> void:
	tag.position = Vector2(clampf(p.x - 70, 16, 720 - 156), minf(p.y + 14, 1600 - 260))

## "6 MORE" jumps out of the squad when it grows
func grow(n: int) -> void:
	grown.text = Gates.say(n).replace("\n", " ")
	var at := tag.position + Vector2(70 - 180, -300)
	at.x = clampf(at.x, 0, 360)
	grown.position = at + Vector2(0, 60); grown.pivot_offset = Vector2(180, 40); grown.scale = Vector2(0.3, 0.3)
	grown.modulate = Color(Color(game.gates.look.good).lightened(0.45) if n > 0 else Color(game.gates.look.bad).lightened(0.25), 1.0)
	if _gw: _gw.kill()
	_gw = create_tween()
	_gw.set_parallel()
	_gw.tween_property(grown, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_gw.tween_property(grown, "position", at, 0.5).set_ease(Tween.EASE_OUT)
	_gw.tween_property(grown, "modulate:a", 0.0, 0.25).set_delay(0.5)
	bump(tag)

func bump(c: Control) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2(1.45, 1.45)
	create_tween().tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close_cover() -> void:
	play_only.show()
	if is_instance_valid(cover):
		var c: Control = cover
		cover = null
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween()
		tw.tween_property(c, "modulate:a", 0.0, 0.25)
		tw.tween_callback(c.queue_free)

func _cover(shade: Color) -> Control:
	close_cover()
	var r := ColorRect.new()
	r.color = shade
	cover = r
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(cover)
	cover.modulate.a = 0.0
	create_tween().tween_property(cover, "modulate:a", 1.0, 0.3)
	return cover

func _mid(parent: Control, t: String, px: int, y: float, c: Color, f: Font = null) -> Label:
	var l := _text(parent, t, px, Rect2(0, 0, 0, 0))
	if f: l.add_theme_font_override("font", f)
	l.anchor_left = 0.0; l.anchor_right = 1.0; l.anchor_top = y; l.anchor_bottom = y
	l.offset_left = 0; l.offset_right = 0; l.offset_top = -px; l.offset_bottom = px
	l.modulate = c
	l.add_theme_color_override("font_color", Color.WHITE)
	_outline(l, maxi(6, px / 6))
	return l

func _button(parent: Control, t: String, y: float, then := Callable(), quiet := false, wide := 380, dx := 0) -> void:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", title)
	b.add_theme_font_size_override("font_size", 50 if wide > 300 else 34)
	b.add_theme_color_override("font_color", Color.WHITE)
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(ui.accent) if st != "pressed" else Color(ui.accent).darkened(0.25)
		s.set_corner_radius_all(44); s.border_width_bottom = 10; s.border_color = Color(ui.accent).darkened(0.4)
		if ui.has("skin"): s.set_corner_radius_all(20); s.corner_detail = 1; s.bg_color = (Color("#39434a") if quiet else Color("#f0a024")).darkened(0.2 if st == "pressed" else 0.0); s.border_color = Color("#1c2226") if quiet else Color("#7d4c08")
		b.add_theme_stylebox_override(st, s)
	b.anchor_left = 0.5; b.anchor_right = 0.5; b.anchor_top = y; b.anchor_bottom = y
	b.offset_left = dx - wide / 2; b.offset_right = dx + wide / 2; b.offset_top = -56; b.offset_bottom = 56
	parent.add_child(b)
	var born := Time.get_ticks_msec()
	b.pressed.connect(func():
		# not in the first moment (the finger may still be playing), and never as part of a gesture with several fingers
		var now := Time.get_ticks_msec()
		if now - born < 550 or now - game.many_fingers < 700: return
		game.audio.play("tap")
		if then.is_valid(): then.call()
		else: play_pressed.emit())

## the small games need less on the screen: their number, the best one, and what they bring themselves
func for_arcade(on: bool) -> void:
	coins.get_parent().visible = not on; power.visible = not on; tag.visible = not on
	if on: boss_box.hide()

## after a run of a small game: the number, the best number, how close it was, and straight back in
func _end_arcade(s: Dictionary) -> void:
	var a: Arcade = game.arcade
	var c := _cover(Color(0.03, 0.04, 0.05, 0.62))
	play_only.hide()
	_mid(c, Words.say("arcade." + a.over), 62, 0.15, Color("#ff8a72"), title)
	var big := _mid(c, a.shown(a.score), 170, 0.265, Color("#ffcf5c") if a.fresh else Color.WHITE, title)
	big.pivot_offset = Vector2(360, 170); big.scale = Vector2(0.5, 0.5)
	create_tween().tween_property(big, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mid(c, Words.say("arcade.new_best") if a.fresh else Words.say("arcade.best", a.shown(a.best)), 44, 0.355, Color("#ffcf5c") if a.fresh else Color("#ffdfa0"))
	var near := a.near()
	if near != "": _mid(c, near, 32, 0.41, Color("#dfe6ea"))
	if a.has_method("last_word"): a.last_word(c); return
	var story := a.rows()
	var y: float = 0.46 * maxf(1280.0, root.size.y)
	var box := _metal(c, Rect2(80, y, 560, 24 + 66 * story.size()))
	for i in story.size():
		var l := _text(box, Words.say(story[i][0]), 27, Rect2(30, 12 + 66 * i, 390, 66)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_theme_color_override("font_color", Color("#c3ccd1"))
		var n := _text(box, story[i][1], 38, Rect2(400, 12 + 66 * i, 130, 66)); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_button(c, Words.say("run_again"), 0.70)
	_button(c, Words.say("menu"), 0.795, func(): game.menu(), true)
	_perf_lines(c, s)

func _perf_lines(c: Control, s: Dictionary) -> void:
	_mid(c, Words.say("perf_fps", [roundi(s.perf.avg), roundi(s.perf.low)]), 24, 0.885, Color("#d5dbde"))
	_mid(c, Words.say("perf_more", [s.perf.monsters, roundi(s.perf.sharp * 100), ProjectSettings.get_setting("application/config/version")]), 21, 0.910, Color("#aeb8be"))
	_mid(c, Words.say("arcade.runs_all", Arcade.NAMES.map(func(n): return Arcade.record(n).runs)), 21, 0.935, Color("#aeb8be"))

func show_title() -> void:
	var c := _cover(Color(0.04, 0.02, 0.13, 0.0))
	play_only.hide()
	_mid(c, Words.say("title"), 124, 0.13, Color(ui.get("title", "#8ff2ff")), title)
	if not ui.has("skin"):
		_mid(c, Words.say("how"), 34, 0.2, Color.WHITE)
		_button(c, Words.say("play"), 0.9)
		return
	var r := Arcade.record("hold")            # the game itself; what was tried before it waits underneath
	var known := HoldView.known()
	for i in 6:
		var f: String = Hold.FUSE.keys()[i]
		var b := HoldView.badge(c, f if known.has(f) else "", Vector2.ZERO, 84, Color("#ffb52e") if known.has(f) else Color("#59656d"))
		b.anchor_left = 0.5; b.anchor_right = 0.5; b.anchor_top = 0.605; b.anchor_bottom = 0.605; b.offset_left = (i - 2.5) * 98 - 42; b.offset_right = b.offset_left + 84; b.offset_top = -42; b.offset_bottom = 42
	_mid(c, Words.say("arcade.fusions", known.size()), 25, 0.652, Color("#ffdfa0"))
	_button(c, Words.say("hold"), 0.725, func(): game.pick(1), false, 560)
	var note_ := "" if r.runs == 0 else (Words.say("arcade.one_run") if r.runs == 1 else Words.say("arcade.runs", r.runs)) + ("  ·  " + Words.say("arcade.best", Arcade.written("hold", r.best)) if r.best > 0 else "")
	if note_ != "": _mid(c, note_, 26, 0.783, Color("#ffdfa0"))
	var small := [["blast", 0], ["merge", 2], ["trial", 3], ["level_1", 4]]
	for i in 4: _button(c, Words.say(small[i][0]), 0.855 + 0.078 * (i / 2), func(): game.pick(small[i][1]), true, 270, -145 if i % 2 == 0 else 145)

## a plate of dark metal with its corners cut
func _metal(parent: Control, r: Rect2, bg := "#15191df0", line := "#565d62", cut := 18, w := 3) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg); s.border_color = Color(line); s.set_border_width_all(w); s.set_corner_radius_all(cut); s.corner_detail = 1
	p.add_theme_stylebox_override("panel", s)
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.0; p.anchor_bottom = 0.0
	p.offset_left = r.position.x - 360.0; p.offset_right = r.end.x - 360.0; p.offset_top = r.position.y; p.offset_bottom = r.end.y
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _coin() -> Texture2D:
	return load(String(ui.skin) % "coin_only")

func show_end(won: bool, s: Dictionary) -> void:
	if game.arcade: _end_arcade(s); return
	if ui.has("skin"):
		_end_storm(won, s)
		return
	var c := _cover(Color(0.04, 0.02, 0.13, 0.6))
	play_only.hide()
	var card := Panel.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(Color(ui.panel), 0.72); st.set_corner_radius_all(28); card.add_theme_stylebox_override("panel", st)
	card.anchor_left = 0.05; card.anchor_right = 0.95; card.anchor_top = 0.18; card.anchor_bottom = 0.8; card.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(card)
	_mid(c, Words.say("won" if won else "lost"), 100, 0.24, Color("#7dffb0") if won else Color("#ff8ac8"), title)
	_mid(c, Words.say("kills", s.kills), 36, 0.35, Color.WHITE)
	_mid(c, Words.say("coins", s.coins), 36, 0.39, Color("#ffd27a"))
	_mid(c, Words.say("best", s.best), 36, 0.43, Color("#8ff2ff"))
	_button(c, Words.say("again" if won else "retry"), 0.56)
	_mid(c, Words.say("perf"), 26, 0.70, Color("#c9b8ff"))
	_mid(c, Words.say("perf_fps", [roundi(s.perf.avg), roundi(s.perf.low)]), 28, 0.735, Color.WHITE)
	_mid(c, Words.say("perf_more", [s.perf.monsters, roundi(s.perf.sharp * 100), ProjectSettings.get_setting("application/config/version")]), 23, 0.768, Color.WHITE)

func _end_storm(won: bool, s: Dictionary) -> void:
	var c := _cover(Color(0.03, 0.04, 0.05, 0.55))
	play_only.hide()
	var tall: float = maxf(1280.0, root.size.y)
	_mid(c, Words.say("won" if won else "lost"), 104, 0.17, Color("#ffcf5c") if won else Color("#ff8a72"), title)
	var story: Array = s.get("story", [])            # what this run did, in the level's own terms
	if story.is_empty(): story = [["best_", str(s.best)], ["kills_", str(s.kills)], ["coins_", str(s.coins)]]
	var box := _metal(c, Rect2(60, 0.25 * tall, 600, 40 + 92 * story.size()))
	for i in story.size():
		var l := _text(box, Words.say(story[i][0]), 30, Rect2(34, 20 + 92 * i, 330, 92)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_theme_color_override("font_color", Color("#c3ccd1"))
		var n := _text(box, story[i][1], 54 if i == 0 else 42, Rect2(340, 20 + 92 * i, 226, 92)); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if i == 0: n.add_theme_color_override("font_color", Color("#ffcf5c"))
	_button(c, Words.say("run_again"), 0.70)
	_button(c, Words.say("menu"), 0.795, func(): game.menu(), true)
	_perf_lines(c, s)

## coins fly from the fallen to the counter, a few at a time
var _flown := 0.0
func coin_from(at: Vector3, worth: int) -> void:
	if not ui.has("skin"): return
	var now := Time.get_ticks_msec() * 0.001
	if now - _flown < (0.09 if worth < 3 else 0.0) or game.cam.is_position_behind(at): return
	_flown = now
	var t := TextureRect.new()
	t.texture = _coin(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var k := 26.0 if worth < 3 else 44.0
	t.size = Vector2(k, k); t.position = game.cam.unproject_position(at) - Vector2(k, k) * 0.5; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_only.add_child(t)
	var tw := t.create_tween()
	tw.tween_property(t, "position", t.position + Vector2(randf_range(-30, 30), -46), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "position", Vector2(42, 80), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(t, "scale", Vector2(0.8, 0.8), 0.42)
	tw.tween_callback(func(): t.queue_free(); coins.pivot_offset = coins.size / 2; coins.scale = Vector2(1.25, 1.25); coins.create_tween().tween_property(coins, "scale", Vector2.ONE, 0.18))
