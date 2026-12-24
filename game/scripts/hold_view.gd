class_name HoldView
extends RefCounted
## What HOLD THE LINE shows over the scene: the three cards, the five places, the last word of a run, the fusions found so far.

const DIR := "res://worlds/storm/"
var hold                       # the game itself (hold.gd)
var offer: Array = []
var _veil: Control
var _slots: Array = []
var _pics := {}

func setup(h) -> void:
	hold = h
	for i in 5:
		var p := Control.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.ui.add_child(p); p.position = Vector2(14, 216 + 76 * i); p.size = Vector2(68, 68)
		_slots.push_back(p)

static func pic(id: String) -> Texture2D: return load(DIR + "cards/%s.webp" % id)
static func say(u: String, k: int) -> String: return Words.say("arcade.up.%s.%d" % [u, k])
static func _image(parent: Control, id: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new(); t.texture = pic(id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t); t.position = r.position; t.size = r.size
	return t
## a small picture in a thin metal edge
static func badge(parent: Control, id: String, at: Vector2, px: float, edge := Color("#6d7880")) -> Panel:
	var p := Panel.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var s := StyleBoxFlat.new(); s.bg_color = Color("#10151a"); s.set_corner_radius_all(int(px * 0.16)); s.corner_detail = 1; p.add_theme_stylebox_override("panel", s)
	parent.add_child(p); p.position = at; p.size = Vector2(px, px)
	if id != "": _image(p, id, Rect2(0, 0, px, px))
	var e := Panel.new(); e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := StyleBoxFlat.new(); b.draw_center = false; b.border_color = edge; b.set_border_width_all(maxi(2, int(px * 0.05))); b.set_corner_radius_all(int(px * 0.16)); b.corner_detail = 1; e.add_theme_stylebox_override("panel", b)
	p.add_child(e); e.size = Vector2(px, px)
	return p

## text over several lines; it is given its words last, or their length would widen it
static func _para(hud: Hud, parent: Control, t: String, px: int, r: Rect2) -> Label:
	var l := hud._text(parent, "", px, r); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.text = t; l.size = r.size
	return l

func clear() -> void:
	close(); _places()

func _places() -> void:
	for i in 5:
		for c in _slots[i].get_children(): c.queue_free()
		var id: String = hold.kept[i] if i < hold.kept.size() else ""
		var fused: bool = hold.FUSE.has(id)
		var p := badge(_slots[i], id, Vector2.ZERO, 68, Color("#ffb52e") if fused else Color("#7d8890"))
		if id == "": p.modulate = Color(1, 1, 1, 0.38)
		elif not fused: _pips(_slots[i], Vector2(9, 57), int(hold.up[id]), int(hold.UPS[id]), 8)

func _pips(parent: Control, at: Vector2, n: int, of: int, px: float) -> void:
	for k in of:
		var r := ColorRect.new(); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.color = Color("#ffb52e") if k < n else Color(0, 0, 0, 0.55); r.position = at + Vector2(k * (px + 3), 0); r.size = Vector2(px, px * 0.75); parent.add_child(r)

# ---- choosing

func choose(o: Array) -> void:
	offer = o; hold.busy = true
	var hud: Hud = hold.game.hud
	hold.game.audio.play("ready", 1.0, 2.0)
	_veil = ColorRect.new(); _veil.color = Color(0.02, 0.03, 0.04, 0.62); hold.ui.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var gold: bool = hold.FUSE.has(o[0])
	hud._mid(_veil, Words.say("arcade.fusion_ready" if gold else "arcade.pick"), 58, 0.235, Color("#ffcf5c") if gold else Color("#ffdfa0"), hud.title)
	var born := Time.get_ticks_msec()
	for i in o.size(): _card(o[i], i, o.size(), born)

func _card(u: String, i: int, of: int, born: int) -> void:
	var hud: Hud = hold.game.hud
	var fuse: bool = hold.FUSE.has(u)
	var risk: bool = hold.RISKS.has(u)
	var b := Button.new(); _veil.add_child(b)
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxTexture.new(); s.texture = load(DIR + "ui/card%s.png" % ("_gold" if fuse else ("_red" if risk else ""))); s.modulate_color = Color(0.7, 0.7, 0.7) if st == "pressed" else Color.WHITE
		b.add_theme_stylebox_override(st, s)
	b.anchor_left = 0.5; b.anchor_right = 0.5; b.anchor_top = 0.29; b.anchor_bottom = 0.29
	var mid := (i - (of - 1) * 0.5) * 233.0
	b.offset_left = mid - 114; b.offset_right = mid + 114; b.offset_top = 0; b.offset_bottom = 438
	_image(b, u, Rect2(26, 27, 176, 176))
	var line := ColorRect.new(); line.mouse_filter = Control.MOUSE_FILTER_IGNORE; line.color = Color("#ffb52e") if fuse else (Color("#ff5a40") if risk else Color("#596670")); line.position = Vector2(26, 203); line.size = Vector2(176, 3); b.add_child(line)
	var name_: Label = hud._text(b, say(u, 0), 31 if say(u, 0).length() < 9 else 25, Rect2(22, 208, 184, 44)); name_.add_theme_font_override("font", hud.title); name_.add_theme_color_override("font_color", Color("#ffd874") if fuse else (Color("#ff9a86") if risk else Color.WHITE))
	var d := _para(hud, b, say(u, 1), 20, Rect2(26, 252, 176, 82)); d.vertical_alignment = VERTICAL_ALIGNMENT_TOP; d.add_theme_color_override("font_color", Color("#cdd6db"))
	if not fuse and not risk:
		var lvl: int = hold.up[u]
		_pips(b, Vector2(114 - (hold.UPS[u] * 19 - 3) * 0.5, 336), lvl + 1, hold.UPS[u], 16)
		var p: Array = hold.partner(u)
		if p[0] != "" and not hold.has(p[1]):          # what it could become, and with whom
			var on: bool = hold.held(p[0])
			var a := badge(b, p[0], Vector2(28, 358), 48, Color("#ffb52e") if on else Color("#596670"))
			var z := badge(b, p[1], Vector2(152, 358), 48, Color("#ffb52e") if on else Color("#596670"))
			if not on: a.modulate = Color(0.6, 0.62, 0.65); z.modulate = Color(0.42, 0.44, 0.47)
			var t: Label = hud._text(b, Words.say("arcade.makes"), 17, Rect2(76, 358, 76, 48)); t.add_theme_color_override("font_color", Color("#ffcf5c") if on else Color("#8b979e"))
	elif fuse:
		for k in 2: badge(b, hold.FUSE[u][k], Vector2(50 + 74 * k, 350), 56, Color("#ffb52e"))
	b.pivot_offset = Vector2(114, 219); b.scale = Vector2(0.6, 0.6); b.modulate.a = 0.0
	var tw := b.create_tween(); tw.tween_interval(0.05 * i); tw.tween_property(b, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(b, "modulate:a", 1.0, 0.12)
	b.pressed.connect(func():
		if Time.get_ticks_msec() - born > 380: hold.take(u))

func close() -> void:
	if is_instance_valid(_veil): _veil.queue_free()
	_places()

# ---- after the run

func found(f: String) -> void:
	if Pilot.wanted(): return
	Arcade._keep("found", f, 1)

static func known() -> Array:
	var c := ConfigFile.new(); c.load(Arcade.SAVE)
	return Array(c.get_section_keys("found")) if c.has_section("found") else []

func last_word(c: Control, y: float) -> void:
	var hud: Hud = hold.game.hud
	var why: Array = hold.lesson()
	var box := hud._metal(c, Rect2(50, y, 620, 164), "#1c1413f2", "#c9543c")
	var a := _para(hud, box, why[0], 27, Rect2(24, 14, 572, 60)); a.add_theme_color_override("font_color", Color("#ffb3a2"))
	var b := _para(hud, box, why[1], 30, Rect2(24, 74, 572, 80)); b.add_theme_color_override("font_color", Color("#ffe3a6"))
	# what this run was built of, and how much each part did
	var s: Dictionary = hold.shares()
	var all: Array = hold.kept.duplicate()
	for v in ["tank", "heli", "rocket"]: if float(s.get(v, 0.0)) > 0.03: all.push_back(v)
	var n := all.size()
	if n == 0: return
	var step := minf(118.0, 590.0 / n)
	var set_ := hud._metal(c, Rect2(50, y + 182, 620, 172))
	for i in n:
		var u: String = all[i]
		var x := 310.0 + (i - (n - 1) * 0.5) * step
		var px := minf(94.0, step - 8.0)
		badge(set_, u, Vector2(x - px * 0.5, 16 + (94.0 - px) * 0.5), px, Color("#ffb52e") if hold.FUSE.has(u) else Color("#7d8890"))
		var part := roundi(100.0 * float(s.get(u, 0.0)))
		hud._text(set_, "%d%%" % part if u != "frost" else "-", 28, Rect2(x - 58, 114, 116, 34)).add_theme_color_override("font_color", Color.WHITE if part >= 10 else Color("#97a3aa"))
	hud._text(set_, Words.say("arcade.share"), 17, Rect2(0, 146, 620, 22)).add_theme_color_override("font_color", Color("#97a3aa"))
