class_name Extras
extends Node3D
## The newer power-ups. SLUG, HAUNT and ACID change the shots and the dying, MINE, SAW, WALL and WIND are things on the road;
## ACID, MINE and SAW open up as stages are won, the last two wait for the shop. LASER, SENTRY and SHIELD are never on a card: they stand behind the gates and are paid for in men.

const PAID := {"laser": 2, "sentry": 2, "shield": 2}                       # how often each can be bought
const COST := {"laser": 7, "sentry": 6, "shield": 4}
const OPENS := {"acid": 3, "mine": 6, "saw": 9}          # the stage that must be won for each of these cards
const SHOP := ["wall", "wind"]                            # for the shop that opens after stage 10; closed until it exists
const LONG := 30.0
var hold
var game
var own := {}                    # what was paid for, and how far
var _mines: Array = []           # {x, z, node, t}
var _saws: Array = []            # {x, z, vx, vz, node, t, bit}
var _souls: Array = []           # {x, z, tx, tz, t, i}
var _pools: Array = []           # {x, z, t, r}
var _slow := 0.0
var _fires: Array = []           # {z, t, puff}
var _guns: Array = []            # the two sentries: {node, sheet, gun, kick, x}
var _beam: MeshInstance3D
var _shield: MeshInstance3D
var _t := {}
var charges := 0
var _shown := 0.0                # the shield's light
var _on := 0.0                   # seconds the beam still burns
var _best_men := 0

func setup(h) -> void:
	hold = h; game = h.game
	_beam = _flat(Vector2(1.5, LONG), "beam", 4); _beam.hide()
	_shield = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); _shield.mesh = q
	var m := ShaderMaterial.new(); m.shader = Steel.shader("energy"); m.render_priority = 3; game.follow_time(m); m.set_shader_parameter("tint", Color("#2f9dff")); m.set_shader_parameter("lean", 0.34); m.set_shader_parameter("pick", 0.0)
	_shield.material_override = m; _shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_shield); _shield.hide()

func _flat(size: Vector2, shader: String, order: int) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size; q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new(); m.shader = Steel.shader(shader); m.render_priority = order; game.follow_time(m)
	var i := MeshInstance3D.new(); i.mesh = q; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i

func _drop(n: MeshInstance3D) -> void: game.clocked.erase(n.material_override); n.queue_free()

func clear() -> void:
	for m in _mines: m.node.queue_free()
	for s in _saws: _drop(s.node)
	for g in _guns: g.node.queue_free()
	_souls.clear(); _pools.clear(); _slow = 0.0
	_mines.clear(); _saws.clear(); _fires.clear(); _guns.clear(); _t.clear(); own = {"laser": 0, "sentry": 0, "shield": 0}
	charges = 0; _shown = 0.0; _on = 0.0; _best_men = 0; _beam.hide(); _shield.hide()

func warm(on: bool) -> void:
	_beam.visible = on; _shield.visible = on
	if on:
		_beam.position = Vector3(0, 0.5, -16); _shield.position = Vector3(0, 1, -4)
		_lay_mine(Vector3(1, 0, -9)); _throw_saw(); buy("sentry", 1.0)
	else: clear()

# ---- what is open

static func stage() -> int:
	if Pilot.wanted():
		for a in OS.get_cmdline_user_args(): if a.begins_with("--open="): return int(a.trim_prefix("--open="))
		return 1
	return maxi(1, Arcade.saved("stage", "hold"))
static func open(u: String) -> bool:
	if SHOP.has(u): return "--shop" in OS.get_cmdline_user_args()
	return not OPENS.has(u) or stage() > int(OPENS[u])
## the card that winning stage n opens, or ""
static func opens(n: int) -> String:
	for u in OPENS: if int(OPENS[u]) == n: return u
	return ""
static func next_open(n: int) -> int:             # the next stage that opens one, from stage n on, or 0
	for u in OPENS: if int(OPENS[u]) >= n: return OPENS[u]
	return 0

# ---- paid for

func buy(u: String, side: float) -> void:
	own[u] += 1
	if u == "shield": charges = _most(); _shown = 1.0
	if u == "sentry" and _guns.is_empty():
		for s: float in [-1.0, 1.0]:
			var m: ShaderMaterial = game.props._sheet(0.5, -1)
			var p: MeshInstance3D = game.props._picture(["res://worlds/storm/prize/sentry.png", 2.0, 2.0, 0.36], m); add_child(p); p.position = Vector3(s * 3.0, 0.0, -4.6)
			_guns.push_back({"node": p, "sheet": m, "gun": 0.3 + 0.1 * s, "kick": 0.0, "x": s * 3.0, "t": 0.0})
	for g in _guns: if u == "sentry": g.t = 0.0
	_t[u] = 1.0

func _most() -> int: return 2 + 2 * int(own.shield)
## a new wave: the shield is whole again
func new_wave() -> void:
	if own.shield > 0: charges = _most(); _shown = 1.0
	_best_men = game.squad.total()

## marked ground was struck: does the shield take it?
func takes(p: Vector3) -> bool:
	if own.shield <= 0 or charges <= 0: return false
	charges -= 1; _shown = 1.4
	game.fx.quad(Vector3(p.x, 0.9, p.z), 2.6, 0.35, 3, Color("#5ab8ff")); game.audio.play("clank", 1.6, 1.0)
	hold.pop(Vector3(game.squad.x, 2.4, game.squad.front), Words.say("arcade.blocked"), 0.8, Color("#8fd0ff"), 0.7)
	return true

# ---- step by step

func _every(u: String, dt: float, secs: float) -> bool:
	_t[u] = float(_t.get(u, secs * 0.4)) - dt
	if _t[u] > 0.0: return false
	_t[u] = secs; return true

func step(dt: float) -> void:
	var up: Dictionary = hold.up
	var h: Horde = game.horde
	var busy: bool = h.n > 0 or not hold.siege.boss.is_empty()
	if up.mine > 0 and busy and _every("mine", dt, 2.6 - 0.6 * up.mine) and _mines.size() < 9: _lay_mine(Vector3(hold.rng.randf_range(-2.7, 2.7), 0, hold.rng.randf_range(-15.0, -6.5)))
	if up.saw > 0 and busy and _every("saw", dt, 4.6 - 1.0 * up.saw): _throw_saw()
	if up.wall > 0 and busy and _every("wall", dt, 9.0 - 1.7 * up.wall): _fires.push_back({"z": _thick_z(), "t": 0.0, "puff": 0.0}); game.audio.play("throw", 0.7, 3.0)
	if up.wind > 0 and _every("wind", dt, 11.0 - 2.6 * up.wind): _back()
	if up.slug > 0 and busy and _every("slug", dt, 1.35 - 0.3 * up.slug) and hold.volley.n < Shots.CAP:
		hold.volley.shoot(game.squad.x, 1.35, game.squad.front - 0.6, 0.0, -1.0, hold.siege.hp() * (4.0 + 2.5 * up.slug), 26, 0, 0, 0.0, 30.0, 3.4); hold.volley.who[hold.volley.n - 1] = "slug"
		game.fx.quad(Vector3(game.squad.x, 1.3, game.squad.front - 0.7), 1.7, 0.12, 3, Color("#ffb04a")); game.audio.play("shot_scatter", 0.6, -2.0)
	_step_souls(dt); _step_pools(dt)
	_step_mines(dt); _step_saws(dt); _step_fires(dt); _step_laser(dt, busy); _step_guns(dt); _step_shield(dt)

## somebody fell at x, z
func fell(x: float, z: float) -> void:
	var up: Dictionary = hold.up
	if up.acid > 0 and _pools.size() < 9 and hold.rng.randf() < 0.10 + 0.08 * up.acid and z > -28.0:
		var r: float = 0.85 + 0.2 * up.acid
		_pools.push_back({"x": x, "z": z, "t": 0.0, "r": r, "puff": 0.2})
		game.fx.quad(Vector3(x, 0.05, z), r * 1.35, 3.6, 4, Color("#7dff3c"))
	if up.haunt > 0 and _souls.size() < 14 and hold.rng.randf() < 0.18 + 0.12 * up.haunt:
		var j: int = hold.volley._next(game.horde, x, z, -1, 7.5)
		if j >= 0: _souls.push_back({"x": x, "z": z, "tx": game.horde.px[j], "tz": game.horde.pz[j], "t": 0.0, "bend": hold.rng.randf_range(-1.6, 1.6)})

func _step_souls(dt: float) -> void:
	for i in range(_souls.size() - 1, -1, -1):
		var s: Dictionary = _souls[i]
		s.t += dt / 0.42
		var k: float = minf(s.t, 1.0)
		var at := Vector3(lerpf(s.x, s.tx, k) + s.bend * sin(k * PI), 0.9 + 1.5 * sin(k * PI), lerpf(s.z, s.tz, k))
		game.fx.quad(at, 0.62, 0.16, 3, Color("#9ad8ff"))
		if s.t < 1.0: continue
		_souls.remove_at(i)
		game.fx.quad(at, 1.5, 0.2, 3, Color("#6fc4ff"))
		game.horde.by = "haunt"; hold.strike(s.tx, s.tz, 0.75, hold.siege.hp() * (0.9 + 0.7 * hold.up.haunt)); game.horde.by = "gun"

func _step_pools(dt: float) -> void:
	_slow += dt
	if _slow < 0.2: return
	_slow -= 0.2
	for i in range(_pools.size() - 1, -1, -1):
		var p: Dictionary = _pools[i]
		p.t += 0.2
		game.horde.by = "acid"; var down: int = hold.strike(p.x, p.z, p.r, hold.siege.hp() * (0.22 + 0.14 * hold.up.acid)); game.horde.by = "gun"
		if hold.rng.randf() < 0.35: game.fx.quad(Vector3(p.x + hold.rng.randf_range(-0.6, 0.6), 0.4, p.z), 0.7, 0.4, 5, Color("#8dff52"))
		if p.t >= 3.5: _pools.remove_at(i)

func _lay_mine(p: Vector3) -> void:
	var m: ShaderMaterial = game.props._sheet(0.25, -2)
	var n: MeshInstance3D = game.props._picture(["res://worlds/storm/prize/mine.png", 1.15, 0.82, 0.2], m); add_child(n); n.position = p
	_mines.push_back({"x": p.x, "z": p.z, "node": n, "sheet": m, "t": 0.0})
	game.audio.play("tap", 0.8, -4.0)

func _step_mines(dt: float) -> void:
	var h: Horde = game.horde
	for i in range(_mines.size() - 1, -1, -1):
		var m: Dictionary = _mines[i]
		m.t += dt
		var s: float = minf(1.0, m.t * 5.0); m.node.scale = Vector3.ONE * (s * (1.0 + 0.5 * (1.0 - s)))
		m.sheet.set_shader_parameter("flash", 0.45 if fmod(m.t + m.x, 0.9) < 0.12 else 0.0)
		game.ground.put(m.x, 0.02, m.z + 0.05, 1.5, 1.0, 0.0, 1.0, 0.0, 0.0, 0.5)
		if m.t < 0.35: continue
		var hit := false
		for j in h.n: if absf(h.pz[j] - m.z) < 0.55 and absf(h.px[j] - m.x) < 0.7 and h.hp[j] > 0.0: hit = true; break
		if not hit: continue
		m.node.queue_free(); _mines.remove_at(i)
		hold.bang(m.x, m.z, 1.9, 0.5, 1.2); hold.hurt(m.x, m.z, 1.9, hold.siege.hp() * (5.0 + 3.0 * hold.up.mine), "mine")

func _throw_saw() -> void:
	var n := _flat(Vector2(1.7, 1.7), "blade", 1); n.material_override.set_shader_parameter("picture", Steel._kept["res://worlds/storm/prize/saw.png"])
	var way: float = (1.0 if hold.rng.randf() < 0.5 else -1.0) * hold.rng.randf_range(5.0, 8.0)
	_saws.push_back({"x": clampf(game.squad.x, -2.6, 2.6), "z": game.squad.front - 1.0, "vx": way, "vz": -11.5, "node": n, "bit": 0.0, "sound": 0.0})
	game.audio.play("shot_plasma", 0.6, 0.0)

func _step_saws(dt: float) -> void:
	var h: Horde = game.horde
	for i in range(_saws.size() - 1, -1, -1):
		var s: Dictionary = _saws[i]
		s.x += s.vx * dt; s.z += s.vz * dt; s.bit -= dt; s.sound -= dt
		if absf(s.x) > 2.75 and signf(s.x) == signf(s.vx): s.vx = -s.vx; game.fx.quad(Vector3(s.x, 0.4, s.z), 0.9, 0.2, 0, Color("#ffd27a")); game.audio.play("clank", 1.8, -7.0)
		if s.z < -31.0: s.vz = 11.5
		s.node.position = Vector3(s.x, 0.42, s.z)
		game.ground.put(s.x, 0.02, s.z + 0.15, 2.3, 1.0, 0.0, 1.0, 0.0, 0.0, 0.55)
		if s.bit <= 0.0:
			s.bit = 0.055; var cut := 0
			h.by = "saw"
			for j in h.n:
				if h.hp[j] > 0.0 and absf(h.pz[j] - s.z) < 1.0 and absf(h.px[j] - s.x) < 1.0: h.damage(j, hold.siege.hp() * (0.75 + 0.35 * hold.up.saw)); cut += 1
			h.by = "gun"
			if not hold.siege.boss.is_empty() and absf(hold.siege.boss.z - s.z) < 1.4 and absf(hold.siege.boss.x - s.x) < 1.6: hold.siege.hurt_boss(hold.siege.hp() * 1.2, false); cut += 1
			if cut > 0: game.fx.spark(s.x + hold.rng.randf_range(-0.6, 0.6), 0.7, s.z, Color("#ffb04a"))
			if cut > 0 and s.sound <= 0.0: s.sound = 0.16; game.audio.play("zap", 0.7, -9.0)
		if s.z > game.squad.front - 0.6 and s.vz > 0.0: _drop(s.node); _saws.remove_at(i)

func _thick_z() -> float:
	var h: Horde = game.horde
	var z := PackedFloat32Array()
	for i in h.n: if h.pz[i] > -27.0 and h.pz[i] < -7.0: z.push_back(h.pz[i])
	if z.size() < 3: return -13.0
	z.sort(); return clampf(z[int(z.size() * 0.7)] + 1.0, -20.0, -8.0)

func _step_fires(dt: float) -> void:
	var h: Horde = game.horde
	for i in range(_fires.size() - 1, -1, -1):
		var f: Dictionary = _fires[i]
		f.t += dt; f.puff -= dt
		var wide: float = minf(1.0, f.t * 3.0)
		if f.puff <= 0.0:
			f.puff = 0.075
			for k in 2: game.fx.quad(Vector3(hold.rng.randf_range(-3.1, 3.1) * wide, 0.75, f.z + hold.rng.randf_range(-0.25, 0.25)), 1.55, 0.5, 6, Color.WHITE)
		h.by = "wall"
		for j in h.n:
			if absf(h.pz[j] - f.z) < 0.85 and absf(h.px[j]) < 3.3 * wide and h.hp[j] > 0.0: h.damage(j, hold.siege.hp() * (2.2 + 1.0 * hold.up.wall) * dt); h.pz[j] -= dt * 1.3; h.burn[j] = maxf(h.burn[j], 0.5)
		h.by = "gun"
		if f.t > 2.6 + 0.5 * hold.up.wall: _fires.remove_at(i)

## a fallen man gets up again, as long as there are fewer than when the wave began
func _back() -> void:
	if game.squad.total() >= _best_men or hold.over != "": return
	game.squad.add(1); game.fx.quad(Vector3(game.squad.x, 0.9, game.squad.front + 1.2), 2.4, 0.5, 3, Color("#8fd0ff")); game.audio.play("weapon", 1.3, -3.0)
	hold.pop(Vector3(game.squad.x, 2.4, game.squad.front), Words.say("arcade.up_again"), 0.7, Color("#bfe4ff"), 0.7)

func _step_laser(dt: float, busy: bool) -> void:
	if own.laser <= 0: return
	if _on <= 0.0:
		_beam.hide()
		if busy and _every("laser", dt, 4.4 - 0.9 * own.laser): _on = 0.75 + 0.25 * own.laser; game.audio.play("zap", 0.55, 3.0); game.fx.shake(0.12)
		return
	_on -= dt
	var x: float = game.squad.x
	var z0: float = game.squad.front - 0.4
	_beam.show(); _beam.position = Vector3(x, 1.0, z0 - LONG * 0.5); _beam.scale = Vector3(1.0 + 0.25 * own.laser, 1, 1)
	_beam.material_override.set_shader_parameter("power", minf(1.0, _on * 6.0))
	var h: Horde = game.horde
	h.by = "laser"
	for j in h.n:
		if absf(h.px[j] - x) < 0.62 + 0.12 * own.laser and h.pz[j] < z0 and h.pz[j] > z0 - LONG and h.hp[j] > 0.0:
			h.damage(j, hold.siege.hp() * 15.0 * own.laser * dt)
			if hold.rng.randf() < 0.05: game.fx.quad(Vector3(h.px[j], 1.0, h.pz[j] + 0.4), 1.3, 0.2, 3, Color("#7fe0ff"))
	h.by = "gun"
	if not hold.siege.boss.is_empty() and absf(hold.siege.boss.x - x) < 1.5: hold.siege.hurt_boss(hold.siege.hp() * 13.0 * own.laser * dt, false)
	game.fx.quad(Vector3(x, 1.0, z0), 1.1, 0.06, 3, Color("#8fe8ff"))

func _step_guns(dt: float) -> void:
	var h: Horde = game.horde
	for g in _guns:
		g.t += dt; g.kick = maxf(0.0, g.kick - dt * 9.0); g.gun -= dt
		g.node.position = Vector3(g.x, 0.0, -4.6 + 0.12 * g.kick); g.node.scale = Vector3.ONE * minf(1.0, g.t * 4.0)
		game.ground.put(g.x, 0.02, -4.4, 2.2, 1.0, 0.0, 1.0, 0.0, 0.0, 0.6)
		if g.gun > 0.0: continue
		var to := Vector2.ZERO
		var near := 99.0
		for i in h.n:
			if h.hp[i] <= 0.0 or h.pz[i] > -5.0: continue
			var d: float = -4.6 - h.pz[i] + absf(h.px[i] - g.x) * 0.8
			if d < near: near = d; to = Vector2(h.px[i], h.pz[i])
		if near > 22.0:
			if hold.siege.boss.is_empty() or hold.siege.boss.z < -26.0: continue
			to = Vector2(hold.siege.boss.x, hold.siege.boss.z)
		g.gun = 0.15; g.kick = 1.0
		g.sheet.set_shader_parameter("spin", clampf(-(to.x - g.x) * 0.035, -0.22, 0.22))
		if hold.volley.n < Shots.CAP: hold.volley.shoot(g.x * 0.97, 1.1, -5.4, to.x - g.x, to.y + 5.4, hold.siege.hp() * (0.35 + 0.25 * own.sentry), 1, 0, 0, 0.0, 26.0, 1.0); hold.volley.who[hold.volley.n - 1] = "sentry"
		game.fx.muzzle(g.x * 0.97, 1.45, -5.6, game.shot_color); game.audio.play("shot_rapid", 1.15, -9.0)

func _step_shield(dt: float) -> void:
	if own.shield <= 0 or charges <= 0 and _shown <= 0.0: _shield.hide(); return
	_shown = maxf(0.0, _shown - dt * 1.6)
	var w: float = maxf(2.4, game.squad.half * 2.0 + 1.3)
	_shield.show(); _shield.scale = Vector3(w, 1.5, 1.0); _shield.position = Vector3(game.squad.x, 0.75, game.squad.front - 1.0)
	var m: ShaderMaterial = _shield.material_override
	m.set_shader_parameter("span", Vector2(w, 1.5)); m.set_shader_parameter("fade", clampf(0.16 + 0.04 * charges + 0.6 * _shown, 0.0, 0.95)); m.set_shader_parameter("hit", clampf(_shown, 0.0, 1.0))
