class_name SkyWar
extends MultiMeshInstance3D
## The battle over a city that fights back: the mothership hangs over it on her threads of light, fighters cross the sky, missiles rise from behind the roofs.
## Fighters burst and fall in two behind the houses; the mothership is hit as often as the fight below has got on (`due`), and goes down when it is won.
## Everything is placed in points of the street's picture (1300 x 1600, its middle at 0, 0, up is up) and drawn at once.

signal struck(big: bool)            # a ship was hit just now; big: the mothership

const DEEP := 90.0
const FOCAL := 1280.27
const CAP := 170
enum {MOTHER, HURT, FIGHTER, FORE, AFT, MISSILE, SCRAP, SMOKE = 9, GLOW = 10}
const HOLES := [-0.29, -0.21, -0.11, -0.03, 0.05, 0.14, 0.22, 0.31]          # where on her underside the threads come out, in her own width
const HOME := Vector2(0, 556)
const WIDE := 372.0
var due := 0.0                     # how badly the mothership should be hurt by now, 0 to 1
var harm := 0.0                    # and how badly she is
var down := 0.0                    # seconds since she began to fall
var mother := {}
var ships: Array = []             # {x, y, vx, age, size, tilt, aimed}
var shots_: Array = []            # {x, y, dir, at, age, wake, good}
var bits: Array = []              # [x, y, vx, vy, turn, spin, width, tile, age, life]
var puffs: Array = []             # [x, y, vx, vy, size, grow, age, life, heat, trail]
var pressed := false               # the street is full: the city fires at her threads, too
var _since := 0.0
var _next := 1.0
var _fresh := 0.5
var _r := RandomNumberGenerator.new()
var _buf := PackedFloat32Array()
var _n := 0

func setup(world: Dictionary, eye: Vector3, tilt: float) -> void:
	_r.seed = 7
	transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-tilt)), eye).translated_local(Vector3(0, 0, -DEEP))
	scale = Vector3.ONE * (DEEP / FOCAL)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = QuadMesh.new(); mm.instance_count = CAP; mm.visible_instance_count = 0; multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/skywar.gdshader"); m.render_priority = -9
	m.set_shader_parameter("sheet", load(world.square.sky)); m.set_shader_parameter("picture", load(world.square.picture)); material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-900, -900, -5), Vector3(1800, 1800, 10))
	_buf.resize(CAP * 20); fresh()

## a new fight: she is whole again
func fresh() -> void:
	ships.clear(); shots_.clear(); bits.clear(); puffs.clear(); harm = 0.0; due = 0.0; down = 0.0; _next = 1.0
	mother = {"x": HOME.x, "y": HOME.y, "vx": 0.0, "age": 0.0, "size": WIDE, "tilt": 0.0, "aimed": false, "hole": Vector2.ZERO}
	_ship(); ships[0].x = signf(ships[0].x) * 200.0

func _ship() -> void:
	var from := -1.0 if _r.randf() < 0.5 else 1.0
	if not ships.is_empty(): from = -signf(ships[0].x)
	ships.push_back({"x": from * 450.0, "y": _r.randf_range(478.0, 528.0) if _r.randf() < 0.6 else _r.randf_range(590.0, 625.0), "vx": -from * _r.randf_range(38.0, 62.0), "age": 0.0, "size": _r.randf_range(76.0, 112.0), "tilt": from * _r.randf_range(-0.42, -0.22), "aimed": false})

func _fire() -> void:
	var at := {}; var good := true
	if (harm < due - 0.05 or pressed and _since > 5.5) and down == 0.0 and not mother.aimed: at = mother; mother.aimed = true; mother.hole = Vector2(_r.randf_range(-0.27, 0.27), _r.randf_range(0.02, 0.10))
	else:
		for s in ships: if not s.aimed and absf(s.x) < 270.0 and s.age > 1.2: at = s
		if at.is_empty(): return
		good = _r.randf() < 0.8; at.aimed = good
	var x: float = clampf(at.x + _r.randf_range(-150.0, 150.0), -330.0, 330.0)
	shots_.push_back({"x": x, "y": 395.0, "at": at, "age": 0.0, "wake": 0.0, "dir": Vector2(_r.randf_range(-0.25, 0.25), 1.0).normalized(), "good": good})
	puffs.push_back([x, 402.0, 0.0, 4.0, 26.0, 34.0, 0.0, 1.8, 0.0])

func step(dt: float) -> void:
	_since += dt; _fresh -= dt; _next -= dt; mother.age += dt
	if _fresh < 0.0 and ships.size() < 2 and down == 0.0: _ship(); _fresh = _r.randf_range(3.0, 5.5)
	if _next < 0.0: _fire(); _next = _r.randf_range(1.4, 3.2) if _r.randf() > 0.3 else 0.35
	if down > 0.0:          # she is lost: fire breaks out all along her, and she goes down behind the city
		down += dt; mother.y -= dt * (6.0 + 46.0 * down); mother.tilt = minf(0.30, down * 0.09); mother.x -= dt * 9.0
		if _r.randf() < dt * 7.0: _bang(mother.x + _r.randf_range(-0.42, 0.42) * WIDE, mother.y + _r.randf_range(-6.0, 34.0), _r.randf_range(34.0, 80.0))
	else: mother.x = HOME.x + 16.0 * sin(mother.age * 0.21); mother.y = HOME.y + 4.0 * sin(mother.age * 0.8); mother.tilt = 0.012 * sin(mother.age * 0.5) + 0.05 * harm
	if harm > 0.25 and _r.randf() < dt * (3.0 + 6.0 * harm): puffs.push_back([mother.x - 0.17 * WIDE + _r.randf_range(-22, 22), mother.y + 24.0, -7.0, 15.0, 14.0, 17.0, 0.0, 1.7, 0.75])
	for s in ships: s.age += dt; s.x += s.vx * dt
	ships = ships.filter(func(s): return absf(s.x) < 480.0)
	for i in range(shots_.size() - 1, -1, -1):
		var m: Dictionary = shots_[i]; m.age += dt; m.wake -= dt
		var big: bool = m.at == mother; var to := Vector2(m.at.x + m.at.vx * 0.2 + (0.0 if m.good else 60.0), m.at.y) - Vector2(m.x, m.y)
		if big: to += (mother.hole as Vector2) * WIDE
		var v := 70.0 + 190.0 * minf(1.0, m.age / 0.9)
		m.dir = (m.dir as Vector2).lerp(to.normalized(), 1.0 - exp(-dt * (2.6 if m.good else 0.5))).normalized()
		m.x += m.dir.x * v * dt; m.y += m.dir.y * v * dt
		if m.wake <= 0.0: m.wake = 0.042; puffs.push_back([m.x - m.dir.x * 14.0, m.y - m.dir.y * 14.0, _r.randf_range(-3, 3), 2.0, 18.0, 9.0, 0.0, 1.7, 0.35, 1.0])
		if m.good and to.length() < 14.0:
			if big: _hit_mother(m.x, m.y)
			else: _burst(m.at)
			shots_.remove_at(i)
		elif m.y > 830.0 or absf(m.x) > 500.0 or m.age > 5.0: shots_.remove_at(i); if big: mother.aimed = false
	for l in [bits, puffs]:
		for i in range(l.size() - 1, -1, -1):
			var p: Array = l[i]; var old := 8 if l == bits else 6
			p[old] += dt; p[0] += p[2] * dt; p[1] += p[3] * dt
			if l == bits:
				p[3] -= 62.0 * dt; p[4] += p[5] * dt
				if _r.randf() < dt * 13.0: puffs.push_back([p[0], p[1], 0.0, 5.0, absf(p[6]) * 0.30, 10.0, 0.0, 1.1, 0.8])
			if p[old] > p[old + 1]: l.remove_at(i)

func _bang(x: float, y: float, z: float) -> void:
	puffs.push_back([x, y, 0.0, 0.0, z * 1.5, z * 1.5, 0.0, 0.34, 9.0])
	for k in 7: var a := _r.randf() * TAU; var v := _r.randf_range(8.0, 34.0); puffs.push_back([x + cos(a) * z * 0.10, y + sin(a) * z * 0.07, cos(a) * v, sin(a) * v + 4.0, z * _r.randf_range(0.24, 0.40), 26.0, 0.0, _r.randf_range(0.9, 1.9), 1.0])

func _scraps(x: float, y: float, z: float, many: int) -> void:
	for k in many: var a := _r.randf_range(0.1, 3.0); bits.push_back([x, y, cos(a) * _r.randf_range(30, 90), sin(a) * _r.randf_range(20, 70), _r.randf() * 6.0, _r.randf_range(-7, 7), z * _r.randf_range(0.10, 0.18), SCRAP + k % 3, 0.0, 4.2])

func _burst(s: Dictionary) -> void:
	ships.erase(s); struck.emit(false); _bang(s.x, s.y, s.size); _scraps(s.x, s.y, s.size, 5)
	var way: float = -signf(s.vx)          # his picture flies to the left
	for k in 2: bits.push_back([s.x, s.y, s.vx * 0.8 + (-way if k == 0 else way) * 30.0, 10.0 + 14.0 * k, s.tilt, way * (0.7 if k == 0 else -0.5), s.size * way, FORE + k, 0.0, 4.6])

func _hit_mother(x: float, y: float) -> void:
	if harm < due - 0.05: harm = minf(1.0, harm + 0.25)
	_since = 0.0; mother.aimed = false; struck.emit(true); _bang(x, y, 120.0); _scraps(x, y, 120.0, 7)

## where hole i in her hull is, in points of the picture
func hole(i: int) -> Vector3: var p := Vector2(HOLES[i] * WIDE, -0.045 * WIDE).rotated(mother.tilt); return Vector3(mother.x + p.x, mother.y + p.y, 0.0)

## the fight is won
func fall() -> void: if down == 0.0: down = 0.001; harm = 1.0

func _put(x: float, y: float, w: float, h: float, turn: float, tile: int, solid: float, light: float, c: Color) -> void:
	if _n >= CAP: return
	var k := _n * 20; _n += 1; var co := cos(turn); var si := sin(turn)
	_buf[k] = co * w; _buf[k + 1] = -si * h; _buf[k + 2] = 0.0; _buf[k + 3] = x
	_buf[k + 4] = si * w; _buf[k + 5] = co * h; _buf[k + 6] = 0.0; _buf[k + 7] = y
	_buf[k + 8] = 0.0; _buf[k + 9] = 0.0; _buf[k + 10] = 1.0; _buf[k + 11] = 0.0
	_buf[k + 12] = c.r; _buf[k + 13] = c.g; _buf[k + 14] = c.b; _buf[k + 15] = 1.0
	_buf[k + 16] = tile; _buf[k + 17] = solid; _buf[k + 18] = light; _buf[k + 19] = 0.0

const DUSK := Color(0.95, 0.92, 0.90)
func draw() -> void:
	_n = 0
	var m := mother; var tall := WIDE * 0.625; var mid: float = m.y - 0.17 * WIDE          # her picture reaches further down than her hull
	if harm < 0.95: _put(m.x, mid, WIDE, tall, m.tilt, MOTHER, 1.0, 0.0, DUSK)
	if harm > 0.0: _put(m.x, mid, WIDE, tall, m.tilt, HURT, minf(1.0, harm * 1.35), 0.0, DUSK)
	if down < 1.0:          # where the threads come out
		for i in HOLES.size(): var e := hole(i); _put(e.x, e.y, 20.0, 20.0, 0.0, GLOW, 0.75 + 0.25 * sin(m.age * 6.0 + i * 1.7), 1.0, Color(1.0, 0.30, 0.22))
	for p in puffs:
		var q: float = p[6] / p[7]; var w: float = p[4] + p[5] * p[6]
		if p[8] > 5.0: _put(p[0], p[1], w * 1.3, w * 1.3, 0.0, GLOW, 1.0 - q, 1.0, Color(1.0, 0.78, 0.42)); continue
		var hot: float = p[8] * maxf(0.0, 1.0 - q * 2.2); var trail: bool = p.size() > 9
		_put(p[0], p[1], w, w, p[0] * 0.7, SMOKE, (0.85 if trail else 0.62) * minf(1.0, (1.0 - q) * 1.6), hot * 0.75, (Color(0.92, 0.85, 0.82) if trail else Color(0.50, 0.46, 0.48)).lerp(Color(1.0, 0.60, 0.20), minf(1.0, hot * 1.5)))
	for s in ships: var way: float = -signf(s.vx); _put(s.x, s.y + sin(s.age * 1.9) * 3.0, s.size * way, s.size * 0.625, s.tilt, FIGHTER, 1.0, 0.0, DUSK)
	for b in bits:
		var half: bool = b[7] < SCRAP
		_put(b[0], b[1], b[6], absf(b[6]) * (0.625 if half else 1.0), b[4], b[7], 1.0, 0.0, Color.WHITE)
		if not half: _put(b[0], b[1], absf(b[6]) * 1.7, absf(b[6]) * 1.7, 0.0, GLOW, 0.8, 1.0, Color(1.0, 0.50, 0.14))
	for o in shots_:
		_put(o.x, o.y, 13.0, 19.0, atan2(-o.dir.x, o.dir.y), MISSILE, 1.0, 0.0, Color.WHITE); _put(o.x - o.dir.x * 9.0, o.y - o.dir.y * 9.0, 30.0, 30.0, 0.0, GLOW, 1.0, 1.0, Color(1.0, 0.72, 0.36))
	if _n > 0: multimesh.buffer = _buf
	multimesh.visible_instance_count = _n
