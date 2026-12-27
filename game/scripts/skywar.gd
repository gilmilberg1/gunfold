class_name SkyWar
extends MultiMeshInstance3D
## The battle over a city that fights back: alien ships drift in, missiles rise from behind the roofs, ships burst and fall burning behind the houses.
## Everything is placed in points of the street's picture (1300 x 1600, its middle at 0, 0, up is up) and drawn at once.

signal struck                       # a ship was hit just now

const DEEP := 90.0
const FOCAL := 1280.27
const CAP := 150
var ships: Array = []             # {x, y, vx, age, size, tilt, hp, doom}
var shots_: Array = []            # {x, y, vx, vy, at, age, wake}
var bits: Array = []              # [x, y, vx, vy, turn, spin, size, tile, age, life]
var puffs: Array = []             # [x, y, vx, vy, size, grow, age, life, heat]
var _next := 1.0
var _fresh := 0.5
var _t := 0.0
var _r := RandomNumberGenerator.new()
var _buf := PackedFloat32Array()
var _n := 0
var audio                          # told when one bursts

func setup(world: Dictionary, eye: Vector3, down: float) -> void:
	_r.seed = 7
	transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-down)), eye).translated_local(Vector3(0, 0, -DEEP))
	scale = Vector3.ONE * (DEEP / FOCAL)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = QuadMesh.new(); mm.instance_count = CAP; mm.visible_instance_count = 0; multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/skywar.gdshader"); m.render_priority = -9
	m.set_shader_parameter("sheet", load(world.square.sky)); m.set_shader_parameter("picture", load(world.square.picture)); material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-900, -900, -5), Vector3(1800, 1800, 10))
	_buf.resize(CAP * 20)
	for k in 2: _ship(); ships[k].x = -170.0 + 330.0 * k; ships[k].age = 9.0

func _ship() -> void:
	var from := -1.0 if _r.randf() < 0.5 else 1.0
	if not ships.is_empty(): from = -signf(ships[0].x)
	ships.push_back({"x": from * 470.0, "y": _r.randf_range(495.0, 590.0), "vx": -from * _r.randf_range(13.0, 24.0), "age": 0.0, "size": _r.randf_range(104.0, 150.0), "tilt": from * _r.randf_range(-0.05, 0.22), "aimed": false})

func _fire() -> void:
	var best := {}
	for s in ships: if not s.aimed and absf(s.x) < 290.0 and s.age > 2.5: best = s
	if best.is_empty(): return
	best.aimed = _r.randf() < 0.78
	var x: float = clampf(best.x + _r.randf_range(-130.0, 130.0), -330.0, 330.0)
	shots_.push_back({"x": x, "y": 395.0, "at": best, "age": 0.0, "wake": 0.0, "dir": Vector2(_r.randf_range(-0.25, 0.25), 1.0).normalized(), "good": best.aimed})
	puffs.push_back([x, 402.0, 0.0, 4.0, 26.0, 34.0, 0.0, 1.8, 0.0])

func step(dt: float) -> void:
	_t += dt; _fresh -= dt; _next -= dt
	if _fresh < 0.0 and ships.size() < 3: _ship(); _fresh = _r.randf_range(3.0, 6.0)
	if _next < 0.0: _fire(); _next = _r.randf_range(1.6, 3.8) if _r.randf() > 0.3 else 0.35
	for s in ships: s.age += dt; s.x += s.vx * dt
	ships = ships.filter(func(s): return absf(s.x) < 500.0)
	for i in range(shots_.size() - 1, -1, -1):
		var m: Dictionary = shots_[i]; m.age += dt; m.wake -= dt
		var to: Vector2 = Vector2(m.at.x + m.at.vx * 0.2 + (0.0 if m.good else 60.0), m.at.y) - Vector2(m.x, m.y)
		var v := 70.0 + 190.0 * minf(1.0, m.age / 0.9)
		m.dir = (m.dir as Vector2).lerp(to.normalized(), 1.0 - exp(-dt * (2.6 if m.good else 0.5))).normalized()
		m.x += m.dir.x * v * dt; m.y += m.dir.y * v * dt
		if m.wake <= 0.0: m.wake = 0.042; puffs.push_back([m.x - m.dir.x * 14.0, m.y - m.dir.y * 14.0, _r.randf_range(-3, 3), 2.0, 18.0, 9.0, 0.0, 1.7, 0.35, 1.0])
		if m.good and to.length() < 14.0: _burst(m.at); shots_.remove_at(i)
		elif m.y > 830.0 or absf(m.x) > 500.0 or m.age > 5.0: shots_.remove_at(i)
	for l in [bits, puffs]:
		for i in range(l.size() - 1, -1, -1):
			var p: Array = l[i]; var old := 8 if l == bits else 6
			p[old] += dt; p[0] += p[2] * dt; p[1] += p[3] * dt
			if l == bits:
				p[3] -= 62.0 * dt; p[4] += p[5] * dt
				if _r.randf() < dt * 13.0: puffs.push_back([p[0], p[1], 0.0, 5.0, p[6] * 0.30, 10.0, 0.0, 1.1, 0.8])
			if p[old] > p[old + 1]: l.remove_at(i)

func _burst(s: Dictionary) -> void:
	ships.erase(s); struck.emit()
	var z: float = s.size
	puffs.push_back([s.x, s.y, 0.0, 0.0, z * 1.5, z * 1.5, 0.0, 0.34, 9.0])
	for k in 9: var a := _r.randf() * TAU; var v := _r.randf_range(8.0, 34.0); puffs.push_back([s.x + cos(a) * z * 0.10, s.y + sin(a) * z * 0.07, cos(a) * v, sin(a) * v + 4.0, z * _r.randf_range(0.22, 0.36), 26.0, 0.0, _r.randf_range(0.9, 1.9), 1.0])
	for side: float in [-1.0, 1.0]: bits.push_back([s.x - side * z * 0.08, s.y, s.vx * 0.7 - side * 34.0, 16.0, s.tilt if side > 0.0 else s.tilt + 0.001, side * _r.randf_range(0.35, 0.8), z * side, 1, 0.0, 4.6])
	for k in 5: var a := _r.randf_range(0.1, 3.0); bits.push_back([s.x, s.y, cos(a) * _r.randf_range(30, 90), sin(a) * _r.randf_range(20, 70), _r.randf() * 6.0, _r.randf_range(-7, 7), z * _r.randf_range(0.10, 0.17), 3 + k % 3, 0.0, 4.2])

func _put(x: float, y: float, w: float, h: float, turn: float, tile: int, solid: float, light: float, c: Color) -> void:
	if _n >= CAP: return
	var k := _n * 20; _n += 1; var co := cos(turn); var si := sin(turn)
	_buf[k] = co * w; _buf[k + 1] = -si * h; _buf[k + 2] = 0.0; _buf[k + 3] = x
	_buf[k + 4] = si * w; _buf[k + 5] = co * h; _buf[k + 6] = 0.0; _buf[k + 7] = y
	_buf[k + 8] = 0.0; _buf[k + 9] = 0.0; _buf[k + 10] = 1.0; _buf[k + 11] = 0.0
	_buf[k + 12] = c.r; _buf[k + 13] = c.g; _buf[k + 14] = c.b; _buf[k + 15] = 1.0
	_buf[k + 16] = tile; _buf[k + 17] = solid; _buf[k + 18] = light; _buf[k + 19] = 0.0

func draw() -> void:
	_n = 0
	for p in puffs:
		var q: float = p[6] / p[7]; var w: float = p[4] + p[5] * p[6]
		if p[8] > 5.0: _put(p[0], p[1], w * 1.3, w * 1.3, 0.0, 7, (1.0 - q) * 1.0, 1.0, Color(1.0, 0.78, 0.42)); continue
		var hot: float = p[8] * maxf(0.0, 1.0 - q * 2.2)
		_put(p[0], p[1], w, w, p[0] * 0.7, 6, (0.85 if p.size() > 9 else 0.62) * minf(1.0, (1.0 - q) * 1.6), hot * 0.75, (Color(0.92, 0.85, 0.82) if p.size() > 9 else Color(0.50, 0.46, 0.48)).lerp(Color(1.0, 0.60, 0.20), minf(1.0, hot * 1.5)))
	for s in ships:
		var y: float = s.y + sin(s.age * 0.9) * 3.0
		_put(s.x, y, s.size, s.size * 0.5, s.tilt, 0, 1.0, 0.0, Color(1.0, 0.94, 0.94)); _put(s.x, y, s.size * 0.42, s.size * 0.30, 0.0, 7, 0.34 + 0.16 * sin(s.age * 3.1), 1.0, Color(1.0, 0.16, 0.10))
	for b in bits:
		if b[7] == 1: _put(b[0], b[1], b[6], absf(b[6]) * 0.5, b[4], 1, 1.0, 0.0, Color.WHITE)
		else: _put(b[0], b[1], b[6], b[6], b[4], b[7], 1.0, 0.0, Color.WHITE)
		_put(b[0], b[1], absf(b[6]) * (0.5 if b[7] == 1 else 1.7), absf(b[6]) * (0.5 if b[7] == 1 else 1.7), 0.0, 7, 0.8, 1.0, Color(1.0, 0.50, 0.14))
	for m in shots_:
		var turn := atan2(-m.dir.x, m.dir.y)
		_put(m.x, m.y, 13.0, 19.0, turn, 2, 1.0, 0.0, Color.WHITE); _put(m.x - m.dir.x * 9.0, m.y - m.dir.y * 9.0, 30.0, 30.0, 0.0, 7, 1.0, 1.0, Color(1.0, 0.72, 0.36))
	if _n > 0: multimesh.buffer = _buf
	multimesh.visible_instance_count = _n
