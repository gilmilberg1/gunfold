class_name Strings
extends Node3D
## What makes puppets of them: from every hole in the mothership's hull one thick thread leads down to a knot over a group, and from there thin ones to
## their wrists and heads. She lowers them on it, limp; they touch the street, are jerked awake and run. A thread that is shot through drops exactly those
## who hang on it. A puppeteer holds a group of his own, and hangs on her himself.

const GROUP := 8                  # as many come down on one thread
const HOLDS := 9                  # and as many one puppeteer holds
const OVER := 1.35                # the knot is this far over their heads
const LIMP := 1.5 / 13.0          # in the drawn fall: hanging; and with the arms torn up
const TUG := 0.5 / 13.0
const JERK := 0.26                # seconds of that
var game
var horde: Horde
var sky: SkyWar:
	get: return game.street.skywar
var thin: CrowdMesh
var thick: CrowdMesh
var cords: Array = []             # one for every hole: {on, load, n, at: the knot, torn: seconds since, x: where they come down, pull}
var _load := -1                   # the one that is taking on a group now
var _limit := 90

func setup(g, h: Horde, world: Dictionary) -> void:
	game = g; horde = h
	thin = CrowdMesh.make(self, _ribbons(3, 2), _paint("thread", world), _limit); thick = CrowdMesh.make(self, _ribbon(14), _paint("cord", world), 40)
	fresh()

func _paint(what: String, world: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % what); s.set_shader_parameter("color", Color(world.threads)); s.render_priority = 1; game.follow_time(s); return s

static func _ribbons(many: int, parts: int) -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ed := PackedVector2Array(); var idx := PackedInt32Array()
	for k in many:
		for s in parts + 1:
			for e: float in [-1.0, 1.0]: v.push_back(Vector3(k, s, e)); uv.push_back(Vector2(k, s / float(parts))); ed.push_back(Vector2(e, 0))
			if s < parts: var i := v.size() - 2; idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	return _mesh(v, uv, ed, idx)
static func _ribbon(parts: int) -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ed := PackedVector2Array(); var idx := PackedInt32Array()
	for s in parts + 1:
		for e: float in [-1.0, 1.0]: v.push_back(Vector3(s, e, 0)); uv.push_back(Vector2(s / float(parts), 0)); ed.push_back(Vector2(e, 0))
		if s < parts: var i := v.size() - 2; idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	return _mesh(v, uv, ed, idx)
static func _mesh(v, uv, ed, idx) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = ed; a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func fresh() -> void:
	cords.clear(); _load = -1
	for i in SkyWar.HOLES.size(): cords.push_back({"on": false, "n": 0, "took": 0, "at": Vector3.ZERO, "torn": -1.0, "x": 0.0, "drop": 0.0, "z": 0.0})

## where hole k of the ship is just now, in the world
func hole(k: int) -> Vector3: return sky.global_transform * sky.hole(k)

## the next group: a free hole, and the part of the street it is meant for. alone: this one isn't shared
func _take(x: float) -> int:
	var best := -1; var bd := 1e9
	for k in cords.size():
		var c: Dictionary = cords[k]
		if c.on or c.torn >= 0.0: continue
		var d: float = absf(SkyWar.HOLES[k] * 8.0 - x) + game.rng.randf()
		if d < bd: bd = d; best = k
	if best < 0:
		for k in cords.size(): if cords[k].torn < 0.0 and cords[k].n < bd: bd = cords[k].n; best = k
		return best
	cords[best].merge({"on": true, "n": 0, "took": 0, "torn": -1.0, "x": x, "at": Vector3(x, 6.0, -31.0)}, true)
	return best

## monster i has just been made: it comes down with the group that is being lowered. near: how close they land, secs: how slowly
func lower(i: int, alone := false, near := -30.0, secs := 0.95) -> void:
	if _load < 0 or alone or cords[_load].took >= GROUP or not cords[_load].on or cords[_load].torn >= 0.0:
		_load = _take(clampf(game.rng.randf_range(-2.6, 2.6), -2.1, 2.1) if not alone else horde.px[i])
	if _load < 0: return
	var c: Dictionary = cords[_load]; c.took += 1; c.on = true
	if not alone:
		var q := int(c.took) - 1          # two loose rows
		horde.px[i] = clampf(float(c.x) + ((q % 4) - 1.5) * 0.66 + game.rng.randf_range(-0.14, 0.14), -3.1, 3.1); horde.pz[i] = near - (q / 4) * 1.15 - game.rng.randf_range(0.0, 0.35); horde.home[i] = horde.px[i]
	horde.cord[i] = _load; horde.drop[i] = secs + JERK; horde.fallen[i] = secs
	if alone: _load = -1

func step(dt: float) -> void:
	var h := horde; var sum := []; sum.resize(cords.size())
	for k in cords.size(): cords[k].n = 0; sum[k] = Vector3.ZERO
	var hands := {}
	for j in h.n: if h.size[j] > 1.5 and h.hp[j] > 0.0: hands[h.phase[j]] = [h.pz[j], 0]
	for j in h.n: if h.held[j] >= 0.0 and hands.has(h.held[j]): hands[h.held[j]][1] += 1
	for j in h.n:
		if h.size[j] > 1.5 or h.hp[j] <= 0.0: continue
		if h.held[j] >= 0.0 and not hands.has(h.held[j]): h.held[j] = -1.0
		if h.drop[j] <= 0.0 and h.held[j] < 0.0 and h.armour[j] <= 0.0:
			for p in hands: if hands[p][1] < HOLDS and absf(hands[p][0] - h.pz[j]) < 5.0: hands[p][1] += 1; h.held[j] = p; h.cord[j] = -1; break          # he takes it over
		var k := h.cord[j]
		if k < 0 or cords[k].torn >= 0.0: continue
		cords[k].n += 1; sum[k] += place(j) + Vector3(0, 1.5 * h.size[j], 0)
	for k in cords.size():
		var c: Dictionary = cords[k]
		if c.torn >= 0.0:
			c.torn += dt; c.at.y = maxf(0.2, c.at.y - dt * (2.0 + 16.0 * c.torn))
			if c.torn > 2.4: c.torn = -1.0; c.on = false
		elif c.n > 0:
			var to: Vector3 = sum[k] / c.n + Vector3(0, OVER, 0); c.at = to if c.drop <= 0.0 or (c.at as Vector3).distance_to(to) > 6.0 else (c.at as Vector3).lerp(to, 1.0 - exp(-dt * 10.0)); c.drop = 1.0
		elif c.on and k != _load: c.on = false; c.drop = 0.0
		elif c.on and c.took >= GROUP: c.on = false; c.drop = 0.0; _load = -1

## where puppet j is drawn: on its way down it comes out of the distance under the ship, nearer and nearer
func place(j: int) -> Vector3:
	var h := horde; var foot := Vector3(h.px[j], 0.0, h.pz[j]); var left := h.drop[j] - JERK
	if left <= 0.0: return foot
	var q := clampf(left / h.fallen[j], 0.0, 1.0); q = q * q * (0.35 + 0.65 * q)          # quick at first, softly at the end
	var eye: Vector3 = game.cam.global_position; var ray := (hole(maxi(0, h.cord[j])) - eye).normalized()
	var up := eye + ray * 74.0 + Vector3((h.px[j] - float(cords[maxi(0, h.cord[j])].x)) * 0.6, -3.4, 0.0)
	return foot.lerp(up, q)

## a thread is shot through: the group it carried. big: a ship's hit takes the fullest one
func snap(near_x := 0.0) -> int:
	var best := -1; var much := 2.5
	for k in cords.size():
		var c: Dictionary = cords[k]
		if c.torn < 0.0 and c.n > 2 and c.at.z > -29.5 and c.n - absf(c.at.x - near_x) * 0.2 > much: much = c.n - absf(c.at.x - near_x) * 0.2; best = k
	if best >= 0: tear(best)
	return best
func tear(k: int) -> void:
	var c: Dictionary = cords[k]; if c.torn >= 0.0 or not c.on: return
	c.torn = 0.0; if _load == k: _load = -1
	game.fx.quad(c.at + Vector3(0, 0.1, 0.2), 2.6, 0.22, 3, Color("#ff6a50")); game.fx.quad(c.at + Vector3(0, 0.1, 0.25), 1.3, 0.14, 3, Color("#fff0d8"))
func tear_all() -> void: for k in cords.size(): tear(k)

func draw() -> void:
	thin.begin(); thick.begin(); var h := horde
	for k in cords.size():
		var c: Dictionary = cords[k]
		if not c.on or (c.torn >= 0.0 and c.torn > 0.75): continue
		if c.n == 0 and c.torn < 0.0: continue
		var top := hole(k)
		if c.torn >= 0.0:
			var q: float = c.torn / 0.75; thick.line(top, c.at.lerp(top, q * 0.55), Vector3(3.6, 3.2, 0.0), Vector3(maxf(0.01, q), k * 1.7, 1.0 - 0.6 * q * q))
		else: thick.line(top, c.at, Vector3(3.5, 2.5, 0.012), Vector3(0.0, k * 1.7, 1.0))
	for j in h.n:
		if h.size[j] > 1.5 and h.hp[j] > 0.0:
			var to := Vector3(h.px[j], h.size[j] * 1.22 * 1.62, h.pz[j]); var k := roundi(clampf(h.home[j] / 3.0, -1.0, 1.0) * 3.2 + 3.5); thick.line(hole(k), to, Vector3(3.2, 2.2, 0.01), Vector3(0.0, k * 1.3 + 0.6, 0.85))
	var b: Dictionary = game.arcade.siege.boss if game.arcade and game.arcade.get("siege") else {}
	if not b.is_empty() and sky.down == 0.0: for e in 3: thick.line(hole([1, 6, 3][e]), Vector3(b.x + [-1.5, 1.5, 0.0][e], [3.3, 3.3, 3.7][e], b.z), Vector3(3.8, 3.0, 0.01), Vector3(0.0, e * 2.1, 1.0))
	var many: int = [_limit, 60, 40, 28][mini(game.perf.step, 3)]; var crowd := clampf((h.n - 14) / 40.0, 0.0, 1.0); var pale := lerpf(1.0, 0.5, crowd); var share := lerpf(1.0, 0.5, crowd)          # in a crowd only every second one shows his, and paler, or the screen would be red
	for j in h.n:
		if thin.used >= many: break
		if h.size[j] > 1.5 or h.pz[j] > 1.0 or h.hp[j] <= 0.0 or fposmod(h.phase[j] * 7.31, 1.0) > share: continue
		var at := place(j)
		if h.held[j] >= 0.0:
			for i in h.n:
				if h.size[i] > 1.5 and h.phase[i] == h.held[j]:
					var up := Vector3(h.px[i], h.size[i] * 1.22 * 1.30, h.pz[i]) - at; thin.put(at.x, at.y, at.z, h.size[j], 1.0, 0.0, up.x, up.y, up.z, h.phase[j]); thin.dye(Color(0.55, 0.0, pale)); break
		elif h.cord[j] >= 0:
			var c: Dictionary = cords[h.cord[j]]; if c.torn > 0.3: continue
			var up: Vector3 = c.at - at; thin.put(at.x, at.y, at.z, h.size[j], 1.0, 0.0, up.x, up.y, up.z, h.phase[j]); thin.dye(Color(0.03, 1.0 if h.drop[j] > JERK else 0.0, pale * (1.0 if c.torn < 0.0 else 1.0 - c.torn / 0.3)))
	thin.finish(); thick.finish()
