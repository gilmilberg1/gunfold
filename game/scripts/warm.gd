class_name Warm
extends RefCounted
## Everything a run may ever show, drawn once behind the title, a little in every frame: on a phone the first use of a picture, of a
## kind of surface or of a letter in a new size costs a visible stop, and then it would come in the middle of a fight. tests/first.gd finds what is missing.

const CAPS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:;!?%/'-·×xs"
const SMALL := "abcdefghijklmnopqrstuvwxyz"
const EDGED := [[74, 18], [26, 8], [18, 5], [64, 16]]          # banners and numbers with an edge: size, edge
const BOARD := [[150, 40, "PAY MEN0123456789,.!%"], [150, 36, "0123456789"], [110, 34, CAPS], [96, 26, "BLOCKEDGRN!0123456789"]]          # what stands on the road
const WARES := ["laser", "shield", "sentry", "rank2", "rank3"]
var game
var _page: Control
var _put: Array = []
var _sizes: Array = []
var _road: Node3D
var _pics: Array = []

func setup(g) -> void:
	game = g
	_page = Control.new(); _page.mouse_filter = Control.MOUSE_FILTER_IGNORE; game.hud.add_child(_page); game.hud.move_child(_page, 0)
	_road = Node3D.new(); game.add_child(_road); _road.position = Vector3(0, 1, -24)
	for px in range(17, 60): _sizes.push_back([px, 0])
	_sizes.append_array(EDGED)
	for k in Steel._kept: if Steel._kept[k] is Texture2D: _pics.push_back(Steel._kept[k])
	for w in ["iron", "giant", "swarm", "boss"]: if game.arcade is Hold: _pics.push_back(game.arcade.siege.view._foe(w))

## one frame's share; `left` frames remain
func step(left: int) -> void:
	for k in mini(_sizes.size(), ceili(_sizes.size() / maxf(1.0, left - 1.0))):
		var s: Array = _sizes.pop_front()
		var l := Label.new(); l.add_theme_font_override("font", Steel.font); l.add_theme_font_size_override("font_size", s[0]); l.add_theme_constant_override("outline_size", s[1])
		l.text = CAPS + (SMALL if s[0] <= 26 else ""); l.modulate.a = 0.02; _page.add_child(l)
	for k in mini(_pics.size(), ceili(_pics.size() / maxf(1.0, left - 1.0))):
		var t := TextureRect.new(); t.texture = _pics.pop_front(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.size = Vector2(6, 6); t.modulate.a = 0.02; _page.add_child(t)
	if left == 8:
		for b in BOARD:
			var l := Label3D.new(); l.font = Steel.font; l.font_size = b[0]; l.outline_size = b[1]; l.text = b[2]; l.pixel_size = 0.001; l.no_depth_test = true; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if b[0] == 96 else BaseMaterial3D.BILLBOARD_DISABLED; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _road.add_child(l)
	if left == 6 and game.arcade is Hold:
		for w in WARES:
			var it: Dictionary = game.gates.gate(0, 0.0, 0.0, 1.05, -22.0)
			it["siege"] = "market"; game.arcade.siege.view.dress(it, {"what": w, "price": 6})
	# one of everything that comes in numbers
	for c in game.find_children("*", "MultiMeshInstance3D", true, false):
		if c is CrowdMesh and c.used == 0:
			c.begin(); c.put(0.0, 0.3, -18.0, 0.5, 1.0, 0.0, 0.0, 0.0, 0.3, 1.0); c.finish()
			if not _put.has(c): _put.push_back(c)
			c.used = 0
	for k in [5, 6, 7, 8]: game.fx.quad(Vector3(0, 0.6, -20), 0.3, 0.1, k, Color.WHITE)
	game.fx.chip(Vector3(0, 0.6, -20), 0.3, true)

func done() -> void:
	for c in _put: if is_instance_valid(c): c.begin(); c.finish()
	_page.queue_free(); _road.queue_free()
