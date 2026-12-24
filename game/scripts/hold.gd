extends Arcade
## HOLD THE LINE: demons without end, faster and denser. Drag the squad, and every few seconds choose one of three
## upgrades. They change what bullets do, and they multiply each other: the act is building this run's gun.
## It always ends in defeat; the score is the time (kept in tenths of a second).

const UPS := {"pierce": 3, "bounce": 3, "split": 2, "fire": 3, "frost": 1, "boom": 3, "bolt": 3, "fan": 2, "men": 4, "fast": 3, "heavy": 3, "drum": 2}      # how often each can be taken
const EVERY := 8.5              # seconds between choices
var up := {}
var picks := 0
var _bar := 0.0
var _debt := 0.0                # demons still to be sent
var _big := 0.0
var _bolt := 0.0
var _tick := 0.0
var _roll := 0.0
var _drums: Array = []          # {x, z, node, hp}
var _booms: Array = []          # explosions waiting their turn: [x, z, r, damage, delay]
var _cards: Control
var _offer: Array = []
var _base := {}

func setup(g, name: String) -> void:
	super(g, name)
	eye = Vector3(0, 9.0, 9.2)
	_use_volley()
	volley.on_shot = _on_shot

func begin() -> void:
	for d in _drums: d.node.queue_free()
	_drums.clear(); _booms.clear(); up.clear(); picks = 0; _bar = 0.45; _debt = 0.0; _big = 0.0; _bolt = 0.0; _roll = 0.0
	for u in UPS: up[u] = 0
	if is_instance_valid(_cards): _cards.queue_free()
	super()
	volley.clear()
	_base = game.squad.weapon.duplicate(); _base.rate = 3.4; _base.damage = 0.56; _base.turn = 0.10
	_refit()
	for i in 14: _send(rng.randf_range(-30.0, -18.0))
	game.hud.hint.show()

## the squad's gun as this run has made it
func _refit() -> void:
	var w := _base.duplicate()
	w.rate = float(_base.rate) * pow(1.38, up.fast)
	w.damage = float(_base.damage) * pow(1.8, up.heavy)
	w.fan = 1 + 2 * int(up.fan)
	game.squad.weapon = w
	volley.more_pierce = up.pierce; volley.more_jump = up.bounce; volley.more_part = up.split
	volley.burn = 2.6 if up.fire > 0 else 0.0
	volley.cold = 1.6 if up.frost > 0 else 0.0
	volley.push = 0.14 * up.heavy

func _hp() -> float:
	return 5.0 * pow(1.045, game.clock)

func _send(z: float, kind := "small", tough := 1.0) -> void:
	game.horde.spawn(kind, rng.randf_range(-3.0, 3.0), z, _hp() * tough / float(game.horde.kinds[game.horde.kind_id[kind]].hp))

func input(e: InputEvent) -> void:
	if busy: return
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & 1 and not DisplayServer.is_touchscreen_available()):
		acted = true; game.hud.hint.hide()
		var s: Squad = game.squad
		s.want_x = clampf(s.want_x + e.relative.x * 0.0115, -s.limit(), s.limit())

func step(dt: float) -> void:
	if game.state != "play" or busy: return
	var t: float = game.clock
	var h: Horde = game.horde
	h.rush = 1.35 + minf(1.6, t * 0.02)
	score = int(t * 10.0)
	if score > best and best > 0 and not fresh: gain(0)
	_tell()
	# the flood: a steady stream that keeps growing, with surges
	_debt += dt * (4.2 + 0.16 * t) * (1.0 + 0.75 * maxf(0.0, sin(t * 0.55)))
	while _debt >= 1.0 and h.n < 150: _debt -= 1.0; _send(rng.randf_range(-46.0, -42.0), "fast" if t > 25.0 and rng.randf() < 0.14 else "small", 0.7 if t > 25.0 and rng.randf() < 0.14 else 1.0)
	_debt = minf(_debt, 12.0)
	_big += dt
	if _big > 14.0: _big = 0.0; _send(-44.0, "big", 14.0); game.audio.play("roar", 1.2, -4.0)
	_bar += dt / EVERY
	if _bar >= 1.0 and over == "": _bar = 0.0; _choose()
	_tick += dt
	if _tick > 0.25: _tick -= 0.25; _smoulder()
	for i in h.n: h.burn[i] = maxf(0.0, h.burn[i] - dt); h.cold[i] = maxf(0.0, h.cold[i] - dt)
	if up.bolt > 0:
		_bolt += dt
		if _bolt > 2.4 - 0.45 * up.bolt: _bolt = 0.0; _thunder()
	_roll_drums(dt)
	for i in range(_booms.size() - 1, -1, -1):
		_booms[i][4] -= dt
		if _booms[i][4] <= 0.0:
			var b: Array = _booms[i]
			_booms.remove_at(i)
			game.fx.quad(Vector3(b[0], 0.7, b[1] + 0.3), b[2] * 1.5, 0.4, 6, Color.WHITE)
			game.audio.play("boom", 1.25, -5.0)
			strike(b[0], b[1], b[2], b[3])

func _damage() -> float: return float(game.squad.me.damage) * float(game.squad.weapon.damage)

## whoever burns is hurt, and passes it on
func _smoulder() -> void:
	if up.fire <= 0: return
	var h: Horde = game.horde
	var lit := 0
	for i in h.n:
		if h.burn[i] <= 0.0 or h.hp[i] <= 0.0: continue
		h.damage(i, _damage() * 0.32 * up.fire)
		if lit < 5 and rng.randf() < 0.35: lit += 1; game.fx.quad(Vector3(h.px[i], 1.0, h.pz[i] + 0.4), 1.2, 0.35, 6, Color.WHITE)
		if h.burn[i] > 0.6 and rng.randf() < 0.22 + 0.13 * up.fire:
			var o := volley._next(h, h.px[i], h.pz[i], i, 1.7)
			if o >= 0 and h.burn[o] <= 0.0: h.burn[o] = 2.0

func _thunder() -> void:
	var h: Horde = game.horde
	var order: Array = range(h.n)
	order.sort_custom(func(a, b): return h.pz[a] > h.pz[b])
	var from := Vector3(game.squad.x, 7.5, game.squad.front - 6.0)
	for k in mini(1 + 2 * int(up.bolt), order.size()):
		var i: int = order[k]
		var at := Vector3(h.px[i], 1.0, h.pz[i])
		for q in 5: game.fx.quad(from.lerp(at, (q + 1) / 5.0) + Vector3(rng.randf_range(-0.3, 0.3), 0, 0), 0.9, 0.18, 0, Color("#bfe4ff"))
		game.fx.quad(at + Vector3(0, 0, 0.4), 2.2, 0.25, 3, Color("#8fd0ff"))
		from = at + Vector3(0, 0.6, 0)
		h.damage(i, _damage() * (3.0 + 2.5 * up.bolt))
	game.audio.play("zap", 1.5, -7.0)

# ---- fuel drums

func _roll_drums(dt: float) -> void:
	if up.drum > 0:
		_roll += dt
		if _roll > 5.2 - 1.6 * up.drum:
			_roll = 0.0
			var node := Node3D.new(); add_child(node)
			var p: MeshInstance3D = game.props._picture(game.world.prize.pictures.barrel, game.props._sheet(0.8, -2)); p.scale = Vector3.ONE * 0.62; node.add_child(p)
			_drums.push_back({"x": rng.randf_range(-2.6, 2.6), "z": -27.0, "node": node, "hp": 1.0})
	for i in range(_drums.size() - 1, -1, -1):
		var d: Dictionary = _drums[i]
		d.z += dt * 2.6
		d.node.position = Vector3(d.x, 0, d.z)
		game.ground.put(d.x, 0.02, d.z + 0.1, 1.7, 1.0, 0.0, 1.0, 0.0, 0.0, 0.6)
		if d.hp <= 0.0 or d.z > -2.5:
			d.node.queue_free(); _drums.remove_at(i)
			bang(d.x, d.z, 2.6, 0.6, 1.1)
			strike(d.x, d.z, 2.6, _damage() * 16.0)

func _on_shot(x: float, z0: float, z1: float, _damage_: float) -> bool:
	for d in _drums:
		if d.hp > 0.0 and absf(x - d.x) < 0.65 and minf(z0, z1) <= d.z + 0.4 and maxf(z0, z1) >= d.z - 0.4 and d.z > -22.0: d.hp = 0.0; return true
	return false

func killed(x: float, z: float, size: float) -> void:
	if up.boom > 0 and _booms.size() < 6: _booms.push_back([x, z, 0.95 + 0.3 * up.boom, _damage() * (0.8 + 0.7 * up.boom), 0.07])
	if size > 1.5:                 # a big one down: a choice on the spot
		bang(x, z, 2.4, 0.7); strike(x, z, 2.4, _damage() * 10.0)
		_bar = maxf(_bar, 0.94)

func touched(i: int) -> void:
	var h: Horde = game.horde
	var s: Squad = game.squad
	var u := s.nearest(h.px[i], h.pz[i])
	if u < 0 or absf(s.ux[u] - h.px[i]) + absf(s.uz[u] - h.pz[i]) > 1.25: return
	var bites := 1
	if h.size[i] > 1.5: bites = 3
	h.hp[i] = 0.0; h.dead.push_back([h.px[i], h.pz[i], h.size[i], h.phase[i], 9.0, 0.0])
	for b in bites:
		if s.n > 0: game._lose_robot(s.nearest(h.px[i], h.pz[i]))
	game._halt = 0.05

# ---- choosing

class Sign extends Control:            # a small drawing for every upgrade, readable without words
	var id := ""
	func _draw() -> void:
		var c := size / 2
		var hot := Color("#ffb52e")
		var pale := Color("#fff1c9")
		var red := Color("#e2412c")
		match id:
			"pierce": for x in [-26, 6]: draw_circle(c + Vector2(x + 8, 0), 15, red)
			"bounce": for p in [Vector2(-30, 10), Vector2(2, -22), Vector2(32, 12)]: draw_circle(c + p, 12, red)
			"split": draw_circle(c + Vector2(0, 8), 13, red)
			"boom": draw_circle(c, 34, Color(red, 0.55)); draw_circle(c, 24, hot); draw_circle(c, 12, pale)
			"men": for x in [-20, 20]: _man(c + Vector2(x, 0), pale)
			"drum": draw_rect(Rect2(c + Vector2(-20, -26), Vector2(40, 52)), Color("#6b5a3a")); draw_rect(Rect2(c + Vector2(-20, -12), Vector2(40, 9)), hot); draw_rect(Rect2(c + Vector2(-20, 8), Vector2(40, 9)), hot)
			"fire": draw_colored_polygon(_flame(c, 1.0), red); draw_colored_polygon(_flame(c + Vector2(0, 10), 0.62), hot)
			"frost": for r in 3: _spike(c + Vector2((r - 1) * 20, 8 - 16 * (r % 2)), Color("#9adcff"))
			"bolt": draw_colored_polygon(PackedVector2Array([c + Vector2(10, -36), c + Vector2(-22, 6), c + Vector2(-3, 6), c + Vector2(-10, 37), c + Vector2(23, -8), c + Vector2(4, -8)]), Color("#ffe27a"))
			"heavy": draw_colored_polygon(PackedVector2Array([c + Vector2(-17, 34), c + Vector2(-17, -8), c + Vector2(-11, -24), c + Vector2(0, -36), c + Vector2(11, -24), c + Vector2(17, -8), c + Vector2(17, 34)]), hot)
		match id:
			"pierce": _arrow(c + Vector2(-42, 0), c + Vector2(40, 0), hot)
			"bounce": draw_polyline(PackedVector2Array([c + Vector2(-42, 34), c + Vector2(-30, 10), c + Vector2(2, -22)]), hot, 7.0, true); _arrow(c + Vector2(2, -22), c + Vector2(30, 10), hot)
			"split": draw_line(c + Vector2(0, 40), c + Vector2(0, 8), hot, 7.0, true); _arrow(c + Vector2(0, 8), c + Vector2(-30, -26), hot); _arrow(c + Vector2(0, 8), c + Vector2(30, -26), hot)
			"fan": for a in [-0.55, 0.0, 0.55]: _arrow(c + Vector2(0, 34), c + Vector2(0, 34) + Vector2(sin(a), -cos(a)) * 66.0, hot)
			"fast": for y in 3: _arrow(c + Vector2((y - 1) * 22, 32 - 8 * (y % 2)), c + Vector2((y - 1) * 22, -26 - 8 * (y % 2)), hot)
	func _arrow(a: Vector2, b: Vector2, col: Color) -> void:
		var d := (b - a).normalized()
		var s := Vector2(-d.y, d.x)
		draw_line(a, b - d * 8.0, col, 7.0, true)
		draw_colored_polygon(PackedVector2Array([b + d * 6.0, b - d * 12.0 + s * 12.0, b - d * 12.0 - s * 12.0]), col)
	func _man(p: Vector2, col: Color) -> void:
		draw_circle(p + Vector2(0, -20), 11, col)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-17, 30), p + Vector2(-14, -4), p + Vector2(0, -8), p + Vector2(14, -4), p + Vector2(17, 30)]), col)
	func _flame(p: Vector2, k: float) -> PackedVector2Array:
		var o := PackedVector2Array()
		for q in [Vector2(0, -38), Vector2(12, -16), Vector2(24, -8), Vector2(26, 12), Vector2(14, 30), Vector2(-14, 30), Vector2(-26, 12), Vector2(-20, -8), Vector2(-9, -12)]: o.push_back(p + q * k)
		return o
	func _spike(p: Vector2, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -28), p + Vector2(10, -4), p + Vector2(0, 28), p + Vector2(-10, -4)]), col)

func _choose() -> void:
	var left: Array = UPS.keys().filter(func(u): return up[u] < UPS[u])
	if left.size() < 3: return
	busy = true
	_offer.clear()
	while _offer.size() < 3:
		var u: String = left[rng.randi_range(0, left.size() - 1)]
		if not _offer.has(u): _offer.push_back(u)
	game.audio.play("ready", 1.0, 2.0)
	var hud: Hud = game.hud
	_cards = ColorRect.new(); _cards.color = Color(0.03, 0.04, 0.05, 0.55); ui.add_child(_cards)
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _cards.mouse_filter = Control.MOUSE_FILTER_STOP
	hud._mid(_cards, Words.say("arcade.pick"), 58, 0.25, Color("#ffdfa0"), hud.title)
	var born := Time.get_ticks_msec()
	for i in 3:
		var u: String = _offer[i]
		var lvl: int = up[u] + 1
		var b := Button.new(); _cards.add_child(b)
		for st in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new(); s.bg_color = Color("#222a30") if st != "pressed" else Color("#3a454d"); s.border_color = Color("#ffb52e") if lvl > 1 else Color("#6d7880"); s.set_border_width_all(4); s.set_corner_radius_all(18); s.corner_detail = 1
			b.add_theme_stylebox_override(st, s)
		b.anchor_left = 0.5; b.anchor_right = 0.5; b.anchor_top = 0.32 + 0.125 * i; b.anchor_bottom = b.anchor_top
		b.offset_left = -310; b.offset_right = 310; b.offset_top = 0; b.offset_bottom = 180
		var sign_ := Sign.new(); sign_.id = u; b.add_child(sign_); sign_.position = Vector2(20, 30); sign_.size = Vector2(120, 120); sign_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var a: Label = hud._text(b, Words.say("arcade.up.%s.0" % u), 42, Rect2(160, 22, 330, 60)); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; a.add_theme_font_override("font", hud.title)
		var d: Label = hud._text(b, Words.say("arcade.up.%s.1" % u), 25, Rect2(160, 82, 440, 80)); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; d.vertical_alignment = VERTICAL_ALIGNMENT_TOP; d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.add_theme_color_override("font_color", Color("#c3ccd1"))
		var l: Label = hud._text(b, Words.say("arcade.lvl", lvl) if lvl > 1 else Words.say("arcade.new"), 22, Rect2(480, 24, 118, 40)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.add_theme_color_override("font_color", Color("#ffb52e"))
		b.pivot_offset = Vector2(310, 90); b.scale = Vector2(0.7, 0.7)
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.22 + 0.06 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		b.pressed.connect(func():
			if Time.get_ticks_msec() - born > 330: _take(u))

func _take(u: String) -> void:
	if not busy: return
	up[u] += 1; picks += 1
	if u == "men": game.squad.add(2)
	_refit()
	busy = false; acted = true
	if is_instance_valid(_cards): _cards.queue_free()
	for i in game.squad.n: game.squad.glow[i] = 1.6
	game.squad.pop = 0.6
	game.fx.quad(Vector3(game.squad.x, 0.06, 0.4), 6.0, 0.5, 2, Color("#ffd27a"))
	game.audio.play("weapon")
	game.hud.banner(Words.say("arcade.up.%s.0" % u) + "!", Color("#ffcf5c"), 0.35)

func draw() -> void: game.hud.bar.value = _bar

func near() -> String: return Words.say("arcade.held", shown(best - score)) if best > score and best - score < 150 else ""
func rows() -> Array: return [["arcade.kills", str(game.kills)], ["arcade.picked", str(picks)]]

# ---- the test pilot: faces whoever is closest, chooses at random
var _think := 0.0
var _pickt := 0.0
func auto(dt: float) -> void:
	if busy:
		_pickt += 0.05
		if _pickt > (0.4 if game.pilot.shots_dir == "" else 1.2): _pickt = 0.0; _take(_offer[rng.randi_range(0, 2)])
		return
	if game.pilot.shots_dir == "" and "--talk" in OS.get_cmdline_user_args() and game.clock > _said + 10.0: _said = game.clock; print("HOLD %.0f men %d there %d front %.0f debt %.0f %s" % [game.clock, game.squad.total(), game.horde.n, _deepest(), _debt, up])
	_think -= dt
	var h: Horde = game.horde
	var s: Squad = game.squad
	if _think <= 0.0:
		_think = 0.25 / game.pilot.skill
		var top := -99.0
		for i in h.n:
			var v: float = h.pz[i] - absf(h.px[i] - s.x) * 1.2 / game.pilot.skill
			if v > top: top = v; _goal = h.px[i]
	s.want_x = move_toward(s.want_x, clampf(_goal, -s.limit(), s.limit()), dt * 7.0 * game.pilot.skill)
var _goal := 0.0
var _said := 0.0
func _deepest() -> float:
	var z := -99.0
	for i in game.horde.n: z = maxf(z, game.horde.pz[i])
	return z
