class_name HoldView
extends RefCounted
## What HOLD THE LINE shows over the scene: the five places at the side while it is played, and the screen with the three cards.
## The card screen is built once, when the game is chosen; opening it only writes words and swaps pictures that are already there.

var hold                       # the game itself (hold.gd)
var offer: Array = []
var _places_: Array = []        # the five at the side: {pic, frame, pips}
var _whole: Control             # the card screen
var _page: Control
var _cards: Array = []
var _held: Array = []
var _head: TextureRect
var _born := 0
var _shown_at := 0
const ROWS := {1: [646.0], 2: [430.0, 830.0], 3: [262.0, 646.0, 1030.0]}

var _pack: TextureRect
var _dim: TextureRect
var _coming: Dictionary = {}     # the wave that comes next, above the cards
## what was won from a barrel and waits for a crowd worth it
func packed(w: Array, t: float) -> void:
	var on: bool = not w.is_empty() and float(w[0][2]) > 0.6
	if on != _pack.visible:
		_pack.visible = on
		if on: _pack.texture = Steel.pic(w[0][0])
	if on: _pack.scale = Vector2.ONE * (1.0 + 0.06 * sin(t * 6.0))

## the edges of the picture go dark while all eyes are on what flies in
func focus(k: float, allies: HoldAllies) -> void:
	if (k > 0.0) != _dim.visible: _dim.visible = k > 0.0
	if k <= 0.0: return
	_dim.modulate.a = smoothstep(0.0, 1.0, k)

func setup(h) -> void:
	hold = h
	var g := Gradient.new(); g.set_color(0, Color(0.01, 0.015, 0.03, 0.0)); g.set_color(1, Color(0.01, 0.015, 0.03, 0.82)); g.set_offset(0, 0.42); g.set_offset(1, 1.0)
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.52); gt.fill_to = Vector2(1.08, 0.86); gt.width = 64; gt.height = 128
	_dim = TextureRect.new(); _dim.texture = gt; _dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _dim.stretch_mode = TextureRect.STRETCH_SCALE; _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.ui.add_child(_dim); h.ui.move_child(_dim, 0); _dim.hide()
	for i in 5:
		var at := Vector2(12, 398 + 72 * i)
		var pic_ := Steel.lay(h.ui, Steel.pic("fire"), at.x + 4, at.y + 4, 56, 56)
		var frame := Steel.lay(h.ui, Steel.tex("mini_gun"), at.x, at.y); frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; frame.size = Vector2(64, 64)
		var pips := []
		for k in 3: var p := Steel.lay(h.ui, Steel.tex("pip_on"), at.x + 9 + k * 16, at.y + 48, 15, 7); pips.push_back(p)
		_places_.push_back({"pic": pic_, "frame": frame, "pips": pips})
	_pack = Steel.lay(h.ui, Steel.pic("heli"), 0, 0, 76, 76); _pack.anchor_left = 1.0; _pack.anchor_right = 1.0; _pack.offset_left = -92; _pack.offset_right = -16; _pack.offset_top = 402; _pack.offset_bottom = 478; _pack.pivot_offset = Vector2(38, 38)          # the tank or the gunship, waiting
	var rim := Steel.lay(_pack, Steel.tex("mini_gold"), -5, -5); rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; rim.size = Vector2(86, 86)
	_pack.hide()
	_whole = Control.new(); _whole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _whole.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.ui.add_child(_whole)
	var dim := ColorRect.new(); dim.color = Color(0.015, 0.018, 0.022, 0.78); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_STOP; _whole.add_child(dim)
	_page = Steel.page(_whole)
	_head = Steel.lay(_page, Steel.tex("head_choose"), 90, 100)
	_coming.word = Steel.word(_page, Words.say("arcade.next"), 24, Rect2(150, 26, 150, 60), Steel.GREY, HORIZONTAL_ALIGNMENT_RIGHT)
	_coming.pic = Steel.lay(_page, Steel.pic("foe_swarm"), 314, 18, 76, 76)
	_coming.n = Steel.word(_page, "", 34, Rect2(404, 26, 290, 60), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3: _cards.push_back(_make(i))
	Steel.lay(_page, Steel.tex("panel_held"), 12, 1396)
	for i in 5: var p := Steel.lay(_page, Steel.pic("fire"), 203 + i * 96, 1439, 66, 66); _held.push_back(p)
	_whole.hide()

## the three cards once behind the title
func warm(on: bool) -> void:
	_whole.visible = on
	if not on: return
	for i in 3: _fill(_cards[i], ["fire", "storm", "pact"][i]); _cards[i].all.position.y = ROWS[3][i] - 14.0

static func say(u: String, k: int) -> String: return Words.say("arcade.up.%s.%d" % [u, k])

func clear() -> void:
	_whole.hide(); _places()

func _places() -> void:
	for i in 5:
		var id: String = hold.kept[i] if i < hold.kept.size() else ""
		var o: Dictionary = _places_[i]
		o.pic.visible = id != ""; o.frame.modulate = Color.WHITE if id != "" else Color(1, 1, 1, 0.45)
		o.frame.texture = Steel.tex("mini_gold" if hold.FUSE.has(id) else ("mini_steel" if id != "" else "mini_gun"))
		if id != "": o.pic.texture = Steel.pic(id)
		for k in 3: o.pips[k].visible = hold.UPS.has(id) and k < int(hold.up[id])

# ---- choosing

func _make(i: int) -> Dictionary:
	var c := Control.new(); c.size = Vector2(692, 376); c.pivot_offset = Vector2(346, 188); c.position = Vector2(14, 248); _page.add_child(c)
	var o := {"all": c}
	o.pic = Steel.lay(c, Steel.pic("fire"), 42, 40, 292, 292)
	var b := TextureButton.new(); b.texture_normal = Steel.tex("card_steel"); c.add_child(b); o.plate = b
	b.button_down.connect(func(): c.modulate = Color(0.75, 0.75, 0.75)); b.button_up.connect(func(): c.modulate = Color.WHITE)
	b.pressed.connect(func(): if Time.get_ticks_msec() - _born > 380: hold.take(offer[i]))
	o.name = Steel.word(c, "", 49, Rect2(358, 36, 286, 70), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	o.what = Steel.word(c, "", 22, Rect2(358, 104, 290, 46), Color("#c2c8cb"), HORIZONTAL_ALIGNMENT_LEFT)
	o.a = Steel.word(c, "", 36, Rect2(364, 168, 84, 74), Steel.GREY); o.arrow = Steel.lay(c, Steel.tex("arrow"), 448, 188); o.b = Steel.word(c, "", 42, Rect2(482, 168, 152, 74), Steel.AMBER)
	o.pips = []
	for k in 5: o.pips.push_back(Steel.lay(c, Steel.tex("pip_on"), 356 + k * 50, 258))
	o.mate = Steel.lay(c, Steel.pic("fire"), 361, 289, 44, 44); o.mate_f = Steel.lay(c, Steel.tex("mini_gun"), 353, 281)
	o.makes = Steel.word(c, "MAKES", 18, Rect2(416, 288, 68, 46), Steel.GREY); o.into = Steel.lay(c, Steel.pic("fire"), 495, 289, 44, 44); o.into_f = Steel.lay(c, Steel.tex("mini_gold"), 487, 281)
	o.ribbon = Steel.lay(c, Steel.tex("ribbon"), 432, -14)
	return o

func choose(o: Array) -> void:
	hold.game.perf.mark("cards")
	offer = o; hold.busy = true
	hold.game.audio.play("ready", 1.0, 2.0)
	_head.texture = Steel.tex("head_fusion" if hold.FUSE.has(o[0]) else ("head_new" if o.size() == 1 else "head_choose"))
	var w: Dictionary = hold.siege.coming()
	_coming.pic.texture = hold.siege.view._foe(w.what); Steel.write(_coming.n, ("%d " % w.n if w.what != "boss" else "") + Words.say(hold.game.world.words + ".foe." + w.what))
	for i in 3:
		var c: Dictionary = _cards[i]
		c.all.visible = i < o.size()
		if i < o.size(): c.all.position.y = ROWS[o.size()][i] - 14.0; _fill(c, o[i])
	for i in 5:
		var id: String = hold.kept[i] if i < hold.kept.size() else ""
		_held[i].visible = id != ""
		if id != "": _held[i].texture = Steel.pic(id)
	_born = Time.get_ticks_msec(); _whole.show(); _whole.modulate.a = 0.0
	var tw := _whole.create_tween(); tw.tween_property(_whole, "modulate:a", 1.0, 0.10)
	for i in o.size():
		var c: Control = _cards[i].all
		c.scale = Vector2(0.86, 0.86); c.modulate = Color.WHITE
		var t := c.create_tween(); t.tween_interval(0.04 * i); t.tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _fill(c: Dictionary, u: String) -> void:
	var fuse: bool = hold.FUSE.has(u)
	var risk: bool = hold.RISKS.has(u)
	var p: Array = hold.partner(u)
	var hot: bool = not fuse and not risk and p[0] != "" and not hold.has(p[1]) and hold.held(p[0])        # its other half is already here
	var done: bool = hot and int(hold.up[u]) + 1 + int(hold.up[p[0]]) >= 3
	c.plate.texture_normal = Steel.tex("card_red" if risk else ("card_gold" if fuse or done else "card_steel"))
	c.pic.texture = Steel.pic(u)
	Steel.write(c.name, say(u, 0)); c.name.add_theme_color_override("font_color", Steel.AMBER if fuse else (Steel.RED if risk else Steel.CREAM))
	Steel.write(c.what, say(u, 1))
	var v: Array = hold.change(u)
	c.arrow.visible = v.size() == 2
	if v.size() == 2: Steel.write(c.a, v[0]); c.b.set_meta("box", Rect2(482, 168, 152, 74)); Steel.write(c.b, v[1])
	else: Steel.write(c.a, ""); c.b.set_meta("box", Rect2(370, 168, 256, 74)); Steel.write(c.b, v[0])
	var of: int = hold.UPS.get(u, 0)
	for k in 5: c.pips[k].visible = k < of; c.pips[k].texture = Steel.tex("pip_on" if k <= int(hold.up.get(u, 0)) else "pip_off")
	c.ribbon.visible = done
	var pair: bool = fuse or (not risk and p[0] != "" and not hold.has(p[1]))
	for k in ["mate", "mate_f", "makes", "into", "into_f"]: c[k].visible = pair
	if not pair: return
	c.mate.texture = Steel.pic(hold.FUSE[u][0] if fuse else p[0]); c.into.texture = Steel.pic(hold.FUSE[u][1] if fuse else p[1])
	Steel.write(c.makes, "AND" if fuse else "MAKES")
	var dull := Color.WHITE if fuse or hot else Color(0.55, 0.57, 0.6)
	for k in ["mate", "mate_f", "into", "into_f"]: c[k].modulate = dull

func close() -> void:
	hold.game.perf.mark("close")
	_whole.hide()
	_places()

# ---- the coins of this run, under the pause button

var _purse: Label
var _shown := -1
func coins(n: int) -> void:
	if not _purse:
		var p := Steel.page(hold.ui)
		Steel.lay(p, Steel.tex("coin_small"), 652, 152, 44, 44)
		_purse = Steel.word(p, "", 28, Rect2(546, 152, 98, 44), Steel.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	if n == _shown: return
	_shown = n; Steel.write(_purse, str(n))

# ---- after the run

func found(f: String) -> void:
	if Pilot.wanted(): return
	Arcade._keep("found", f, 1)

static func known() -> Array:
	var c := ConfigFile.new(); c.load(Arcade.SAVE)
	return Array(c.get_section_keys("found")) if c.has_section("found") else []
