class_name Steel
## The STEEL menus: finished pictures of plates and buttons (tools/menus/steel.py) laid on a sheet of 720 x 1600, with the
## changing words written on them. Everything is loaded once, before the first menu shows, and kept: a card screen in the
## middle of a fight must not read a single file.

const DIR := "res://worlds/storm/menu/"
const PICS := "res://worlds/storm/cards/"
const CREAM := Color("#efe7d6")
const AMBER := Color("#ffc34a")
const GREY := Color("#a3a9ad")
const RED := Color("#ff6a52")
const OFFER := "res://worlds/storm/offer/"
static var _kept := {}
static var font: Font

static func boot() -> void:
	font = load("res://fonts/Anton.ttf")
	for d in [DIR, PICS, "res://worlds/storm/prize/", OFFER, "res://worlds/storm/ui/"]:
		for f in ResourceLoader.list_directory(d):
			if f.get_extension() in ["png", "webp"]: _kept[d + f] = load(d + f)
	for s in ["sprite", "rotor", "zone", "card", "shot", "fx_sheet", "flame", "energy", "beam", "blade"]: _kept[s] = load("res://shaders/%s.gdshader" % s)

	var over := Shader.new(); over.code = (_kept.zone as Shader).code.replace("depth_draw_never;", "depth_draw_never, depth_test_disabled;"); _kept["over"] = over      # a mark drawn over the crowd

static func offer(name: String) -> Texture2D: return _kept[OFFER + name + ".png"]
static func shader(name: String) -> Shader: return _kept[name]
static func tex(name: String) -> Texture2D: return _kept[DIR + name + ".png"] if _kept.has(DIR + name + ".png") else _kept[DIR + name + ".webp"]
static func pic(id: String) -> Texture2D: return _kept[PICS + id + ".webp"]

## a sheet of 720 x 1600 in the middle of the screen, as large as fits
static func page(parent: Control) -> Control:
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.size = Vector2(720, 1600); parent.add_child(c)
	var fit := func():
		var s := parent.size
		if s.x < 10.0: return
		var k := minf(s.x / 720.0, s.y / 1600.0)
		c.scale = Vector2(k, k); c.position = Vector2((s.x - 720.0 * k) * 0.5, (s.y - 1600.0 * k) * 0.5)
	parent.resized.connect(fit); fit.call()
	return c

static func lay(p: Control, t: Texture2D, x: float, y: float, w := 0.0, h := 0.0) -> TextureRect:
	var r := TextureRect.new(); r.texture = t; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(r)
	if w > 0.0: r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; r.size = Vector2(w, h)
	r.position = Vector2(x, y)
	return r

## words h pixels tall (capital letters), in the box r; they shrink to fit its width
static func word(p: Control, t: String, h: float, r: Rect2, c := CREAM, al := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new(); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_font_override("font", font)
	l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75)); l.add_theme_constant_override("shadow_offset_x", 1); l.add_theme_constant_override("shadow_offset_y", 3)
	l.set_meta("h", h); l.set_meta("box", r); p.add_child(l)
	write(l, t)
	return l

static func write(l: Label, t: String) -> void:
	var r: Rect2 = l.get_meta("box")
	var px := roundi(float(l.get_meta("h")) * 1.155)
	var wide := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > r.size.x: px = maxi(10, int(px * r.size.x / wide))
	l.add_theme_font_size_override("font_size", px); l.text = t
	l.position = r.position; l.size = r.size

## a finished button; it sinks a little under the finger. Never taken in its first moments, nor as part of a gesture.
static func press(p: Control, name: String, x: float, y: float, game, then: Callable, wait := 450) -> TextureButton:
	var b := TextureButton.new(); b.texture_normal = tex(name); b.position = Vector2(x, y); p.add_child(b)
	b.set_meta("born", Time.get_ticks_msec())
	b.button_down.connect(func(): b.position.y = y + 5; b.modulate = Color(0.78, 0.78, 0.78))
	b.button_up.connect(func(): b.position.y = y; b.modulate = Color.WHITE)
	b.pressed.connect(func():
		var now := Time.get_ticks_msec()
		if now - int(b.get_meta("born")) < wait or now - game.many_fingers < 700: return
		game.audio.play("tap"); then.call())
	return b

## glowing dust that rises through a menu
static func embers(p: Control) -> void:
	var e := CPUParticles2D.new(); e.amount = 26; e.lifetime = 7.0; e.preprocess = 7.0; e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; e.emission_rect_extents = Vector2(380, 60); e.position = Vector2(360, 1500)
	e.direction = Vector2(0.15, -1); e.spread = 14.0; e.gravity = Vector2(0, -8); e.initial_velocity_min = 90.0; e.initial_velocity_max = 230.0; e.scale_amount_min = 1.6; e.scale_amount_max = 4.0
	var g := Gradient.new(); g.set_color(0, Color(1, 0.62, 0.2, 0.0)); g.add_point(0.15, Color(1, 0.6, 0.18, 0.95)); g.set_color(g.get_point_count() - 1, Color(1, 0.25, 0.05, 0.0)); e.color_ramp = g
	p.add_child(e)
