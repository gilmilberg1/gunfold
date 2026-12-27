class_name Globe
extends Control
## The planet: turned with a finger, with some swing in it. A tap on a continent brings it near; a tap on a country shows its ten stages.

const MID := Vector2(360, 548)
const FAR := 322.0
const NEAR := 1230.0
var game
var menus: Menus
var page: Control
var _ball: ColorRect
var _m: ShaderMaterial
var _pins: Array = []            # {all, id, at, land, there, name}
var _lon := 0.2
var _lat := 0.6
var _near := 0.0                 # 0 the whole planet, 1 a continent; _to is where it is going
var _to := 0.0
var _aim := Vector2.INF          # a place it is turning to by itself
var _spin := Vector2.ZERO        # what the finger left it with
var _down := false
var _from := Vector2.ZERO
var _since := 0
var _way := 0.0
var land := {}                   # the country (or continent) that is shown below
var stage := 0                   # and the stage of it that would be played
var _w := {}

func setup(m: Menus, p: Control) -> void:
	menus = m; game = m.game; page = p
	var whole: Control = p.get_meta("whole")
	_ball = ColorRect.new(); _ball.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ball.mouse_filter = Control.MOUSE_FILTER_STOP; whole.add_child(_ball); whole.move_child(_ball, 0)
	_m = ShaderMaterial.new(); _m.shader = load("res://shaders/globe.gdshader"); _ball.material = _m
	for t in [["earth", "earth.webp"], ["europe", "europe.webp"], ["lands", "lands.png"], ["clouds", "clouds.png"]]: _m.set_shader_parameter(t[0], load("res://worlds/globe/" + t[1]))
	_ball.gui_input.connect(_touch)
	p.add_child(self); mouse_filter = Control.MOUSE_FILTER_IGNORE; size = Vector2(720, 1600)
	for c in Countries.continents():
		_pin(c, true)
		for l in c.countries: _pin(l, false)
	_w.head = Steel.word(self, "", 58, Rect2(60, 44, 600, 84), Steel.CREAM)
	_w.sub = Steel.word(self, "", 24, Rect2(60, 126, 600, 38), Steel.GREY)
	Steel.lay(self, Steel.tex("panel_land"), 14, 984)
	_w.name = Steel.word(self, "", 44, Rect2(84, 1036, 400, 58), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	_w.place = Steel.word(self, "", 24, Rect2(84, 1092, 400, 34), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_w.held = Steel.word(self, "", 36, Rect2(490, 1040, 146, 54), Steel.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	_w.held_t = Steel.word(self, "HELD", 20, Rect2(490, 1094, 146, 30), Steel.GREY, HORIZONTAL_ALIGNMENT_RIGHT)
	_w.nums = []
	for i in Countries.STAGES:
		var x := 82.0 + 112.0 * (i % 5); var y := 1138.0 + 72.0 * (i / 5)
		var b := Steel.press(self, "num_shut", x, y, game, func(): _choose(i + 1), 250)
		_w.nums.push_back([b, Steel.word(self, str(i + 1), 28, Rect2(x + 10, y + 8, 96, 62))])
	_w.fight = Steel.press(self, "btn_fight", 80, 1272, game, func(): fight(), 350)
	_w.fetch = Steel.press(self, "btn_get", 80, 1272, game, func(): _fetch(), 350)
	_w.retry = Steel.press(self, "btn_try", 80, 1272, game, func(): _fetch(), 350)
	_w.bar = menus.bar(self, Rect2(110, 1372, 500, 22))
	Packs.node.changed.connect(_moved)
	_w.no = Steel.word(self, "", 30, Rect2(90, 1296, 540, 120), Steel.GREY)
	Steel.press(self, "btn_menu_s", 78, 1466, game, func(): menus.title(), 300)
	_w.out = Steel.press(self, "btn_globe", 374, 1466, game, func(): away(), 300)
	hide_soon()

func hide_soon() -> void: set_process(false)

func _pin(l: Dictionary, whole: bool) -> void:
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c)
	var pic := Steel.lay(c, Steel.tex("pin_shut"), -60, -65)
	Steel.lay(c, Steel.tex("tag"), -132, 38)
	var n := Steel.word(c, l.name, 22, Rect2(-110, 50, 220, 38), Steel.CREAM)
	_pins.push_back({"all": c, "id": l.id, "land": l, "whole": whole, "at": Vector2(deg_to_rad(l.at[1]), deg_to_rad(l.at[0])), "pic": pic, "name": n, "n": Steel.word(c, "", 26, Rect2(-34, -34, 68, 58), Steel.AMBER)})

## opened from the main menu: it swings round to where the fight goes on
func open() -> void:
	var l := Countries.of(Stages.now())
	_lon = deg_to_rad(l.at[1]) - 2.3; _lat = 0.15; _near = 0.0; _to = 1.0; _spin = Vector2.ZERO; _down = false
	_aim = _nice(l); show_land(l); _paint(); set_process(true)

func away() -> void: _to = 0.0; _aim = Vector2(_lon, clampf(_lat, 0.1, 0.5)); _show_continent(_pins[0].land)
## the middle of the view for a country: a little towards the middle of its continent, so that its neighbours stay in sight
func _nice(l: Dictionary) -> Vector2:
	for c in Countries.continents(): if c.countries.has(l): return Vector2(deg_to_rad(lerpf(l.at[1], c.at[1], 0.62)), deg_to_rad(lerpf(l.at[0], c.at[0] - 1.0, 0.62)))
	return Vector2(deg_to_rad(l.at[1]), deg_to_rad(l.at[0]))

func show_land(l: Dictionary) -> void:
	land = l; var id: String = l.id
	var h := Countries.held(id) if l.has("world") else 0
	var open_: bool = l.has("world") and Countries.unlocked(id)
	stage = mini(h + 1, Countries.STAGES)
	Steel.write(_w.name, l.name); Steel.write(_w.place, l.place); Steel.write(_w.held, "%d / %d" % [h, Countries.STAGES]); _w.held.show(); _w.held_t.show()
	for i in Countries.STAGES: _w.nums[i][0].show(); _w.nums[i][1].show()
	_w.fight.visible = open_ and Packs.here(str(l.get("world", ""))); Steel.write(_w.no, ""); _coming()
	if not open_:
		var before := ""
		for q in Countries.open():
			if q.id == id: break
			before = q.name
		Steel.write(_w.no, "HOLD %s FIRST" % before if l.has("world") else "THE WAY THERE IS STILL CLOSED")
	_marks(); _colours()
	Steel.write(_w.head, "EUROPE"); var sum := 0
	for q in _pins[0].land.countries: sum += Countries.held(q.id) if q.has("world") else 0
	Steel.write(_w.sub, "%d OF %d STAGES HELD" % [sum, 50])

## a country that isn't on the phone yet: the button that brings it, or how far it is
func _coming() -> void:
	var w: String = str(land.get("world", "")); var lacks: bool = w != "" and not Packs.here(w) and Countries.unlocked(land.id)
	var on: bool = lacks and Packs.node.coming(w); var bad: bool = lacks and Packs.node.failed(w)
	_w.fetch.visible = lacks and not on and not bad; _w.retry.visible = bad
	for q in _w.bar: q.visible = on
	if not lacks: return
	Steel.write(_w.place, "%s, %d MB TO DOWNLOAD ONCE" % [land.place, Packs.mb(w)] if not bad else Packs.node.say(w))
	if on: Steel.write(_w.no, Packs.node.say(w)); menus.fill(_w.bar, Packs.node.part(w))
func _fetch() -> void: Packs.node.retry(str(land.world)); show_land(land)
func _moved(w: String) -> void: if is_visible_in_tree() and str(land.get("world", "")) == w: show_land(land)

func _show_continent(c: Dictionary) -> void:
	for q in [_w.fetch, _w.retry] + _w.bar: q.hide()
	land = c
	Steel.write(_w.name, c.name)
	var has: bool = not c.countries.is_empty()
	Steel.write(_w.place, "5 COUNTRIES, 50 STAGES" if has else "LOCKED"); _w.held.hide(); _w.held_t.hide()
	for n in _w.nums: n[0].hide(); n[1].hide()
	_w.fight.hide(); Steel.write(_w.no, "TAP IT TO COME NEARER" if has else "OPENS ONCE EUROPE IS HELD")
	Steel.write(_w.head, "WHERE NEXT?"); Steel.write(_w.sub, "TURN THE PLANET WITH YOUR FINGER"); _colours()

func _choose(i: int) -> void:
	if not _w.fight.visible or i > Countries.held(land.id) + 1: return
	stage = i; _marks()

func _marks() -> void:
	var h := Countries.held(land.id) if land.has("world") else 0
	var open_: bool = _w.fight.visible
	for i in Countries.STAGES:
		var can: bool = open_ and i <= h
		_w.nums[i][0].texture_normal = Steel.tex("num_on" if can and i + 1 == stage else ("num_done" if can else "num_shut"))
		_w.nums[i][1].add_theme_color_override("font_color", Steel.CREAM if can else Color("#5d656b"))

func _colours() -> void:
	var s := []
	for id in ["britain", "france", "italy", "czechia", "greece"]:
		var l: Array = Countries.open().filter(func(q): return q.id == id)
		s.push_back(0.0 if l.is_empty() or not Countries.unlocked(id) else (2.0 if land.get("id", "") == id else (3.0 if Countries.held(id) >= Countries.STAGES else 1.0)))
	_m.set_shader_parameter("state", Vector4(s[0], s[1], s[2], s[3])); _m.set_shader_parameter("state_south", s[4])
	for p in _pins:
		var can: bool = (p.whole and not p.land.countries.is_empty()) or (p.land.has("world") and Countries.unlocked(p.id))
		p.pic.texture = Steel.tex("pin_open" if can else "pin_shut")
		Steel.write(p.n, "" if not can else (str(Countries.held(p.id)) if not p.whole else "5"))
		p.name.add_theme_color_override("font_color", Steel.AMBER if land.get("id", "") == p.id else (Steel.CREAM if can else Steel.GREY))

func fight() -> void:
	Countries.go(land.id); var n := Countries.first(land.id) + stage - 1
	Countries.chosen = n if stage <= Countries.held(land.id) else 0
	set_process(false); game.pick(1)

# ---- turning it

func _radius() -> float: return lerpf(FAR, NEAR, _near * _near * (3.0 - 2.0 * _near))
func _touch(e: InputEvent) -> void:
	var here := Vector2.ZERO
	if e is InputEventMouse: here = page.get_global_transform().affine_inverse() * (_ball.get_global_transform() * e.position)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _down = true; _from = here; _since = Time.get_ticks_msec(); _way = 0.0; _spin = Vector2.ZERO; _aim = Vector2.INF
		elif _down:
			_down = false
			if _way < 16.0 and Time.get_ticks_msec() - _since < 450: _spin = Vector2.ZERO; _tap(here)
	elif e is InputEventMouseMotion and _down:
		var k: float = 1.0 / _radius() / page.get_global_transform().get_scale().x
		var by := Vector2(-e.relative.x, e.relative.y) * k
		_lon += by.x / maxf(0.45, cos(_lat)); _lat = clampf(_lat + by.y, -1.15, 1.25); _way += e.relative.length()
		_spin = _spin.lerp(by * 60.0, 0.4)

func _tap(p: Vector2) -> void:
	var best := {}; var off := 84.0
	for q in _pins:
		if not q.all.visible or q.all.modulate.a < 0.4: continue
		var d: float = minf(q.all.position.distance_to(p), (q.all.position + Vector2(0, 66) * q.all.scale).distance_to(p))
		if d < off: off = d; best = q
	if best.is_empty(): return
	game.audio.play("tap")
	if best.whole:
		_show_continent(best.land); _aim = best.at
		if not best.land.countries.is_empty():
			var l := Countries.of(Stages.now())
			_to = 1.0; show_land(l); _aim = _nice(l)
	else: show_land(best.land); _aim = _nice(best.land)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): set_process(false); return
	dt = minf(dt, 0.05)
	if _w.bar[0].visible and Engine.get_process_frames() % 12 == 0: _coming()
	_near = move_toward(_near, _to, dt * (0.9 if _to > _near else 1.4))
	if _aim != Vector2.INF:
		var off := wrapf(_aim.x - _lon, -PI, PI); var k := 1.0 - exp(-dt * 4.2)
		_lon += off * k; _lat = lerpf(_lat, _aim.y, k)
		if absf(off) < 0.002 and absf(_aim.y - _lat) < 0.002: _aim = Vector2.INF
	elif not _down:
		_lon += _spin.x * dt; _lat = clampf(_lat + _spin.y * dt, -1.15, 1.25); _spin *= exp(-dt * 2.1)
	_paint()

func _paint() -> void:
	var t: Transform2D = _ball.get_global_transform().affine_inverse() * page.get_global_transform()
	var r := _radius()
	_m.set_shader_parameter("size", _ball.size); _m.set_shader_parameter("mid", t * MID); _m.set_shader_parameter("ball", r * t.get_scale().x)
	_m.set_shader_parameter("at", Vector2(_lon, _lat)); _m.set_shader_parameter("near", _near); _m.set_shader_parameter("clock", fmod(Time.get_ticks_msec() * 0.001, 900.0))
	for p in _pins:
		var a: float = p.at.x - _lon; var y := sin(p.at.y); var c := cos(p.at.y)
		var v := Vector3(c * sin(a), y * cos(_lat) - c * cos(a) * sin(_lat), y * sin(_lat) + c * cos(a) * cos(_lat))
		var show_: float = (1.0 - _near * 1.6 if p.whole else _near * 2.2 - 1.2) * smoothstep(0.18, 0.42, v.z)
		var at_ := MID + Vector2(v.x, -v.y) * r
		p.all.visible = show_ > 0.02 and at_.y < 960.0 and at_.y > 150.0
		p.all.position = at_; p.all.modulate.a = clampf(show_, 0.0, 1.0); p.all.scale = Vector2.ONE * (0.72 if p.whole else 0.78)
	_w.out.visible = _to > 0.5
