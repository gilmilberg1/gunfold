extends Arcade
## MERGE: five lanes, a small camp of three rows at the near end. Soldiers keep arriving; drag one onto another of the
## same kind and the two become the next kind. Every lane has its own demons and only its own soldiers shoot there,
## so the act is deciding what to join and where to put it. Three demons through an open lane end the run.

const COLS := 5
const ROWS := 3
const WIDE := 1.34              # metres between lanes
const ROW_Z := [-3.6, -1.3, 1.1]
const TOP := 8
# what each kind is: the figure (1 recruit, 2 trooper, 3 commando), size, shots a second, damage a shot, thickness, through, blast
const KIND := [
	{},
	{"fig": 1, "size": 1.00, "rate": 2.2, "damage": 3.0, "thick": 0.8},
	{"fig": 2, "size": 1.06, "rate": 3.0, "damage": 5.8, "thick": 0.95},
	{"fig": 3, "size": 1.10, "rate": 3.6, "damage": 13.0, "thick": 1.1},
	{"fig": 3, "size": 1.22, "rate": 6.0, "damage": 21.0, "thick": 1.15},
	{"fig": 3, "size": 1.34, "rate": 6.0, "damage": 50.0, "thick": 1.35, "through": 1},
	{"fig": 3, "size": 1.46, "rate": 5.0, "damage": 130.0, "thick": 1.7, "through": 2},
	{"fig": 3, "size": 1.56, "rate": 4.0, "damage": 380.0, "thick": 2.2, "boom": 1.6},
	{"fig": 3, "size": 1.68, "rate": 5.0, "damage": 800.0, "thick": 2.7, "boom": 2.1},
]
var grid := PackedInt32Array()          # kind in every place, 0 for none
var cool := PackedFloat32Array()
var kick := PackedFloat32Array()
var pop_ := PackedFloat32Array()        # just arrived or just joined
var held := -1                          # the place whose soldier the finger is carrying
var _hand := Vector3.ZERO
var lives := 3
var merges := 0
var top_ := 1
var _arrive := 0.0
var _debt := 0.0
var _big := 0.0
var _teach := 0.0
var _tags: Array = []
var _pads: Array = []
var _pad_mat: Array = []
var _hearts: Control
var _dot: MeshInstance3D

class Lives extends Control:
	var n := 3
	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x * 0.5 + (i - 1) * 54, 24)
			var s := PackedVector2Array([c + Vector2(-18, -18), c + Vector2(18, -18), c + Vector2(18, 4), c + Vector2(0, 22), c + Vector2(-18, 4)])
			draw_colored_polygon(s, Color("#4aa3ff") if i < n else Color(0.05, 0.06, 0.07, 0.6))
			if i < n: draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -13), c + Vector2(0, -13), c + Vector2(0, 14), c + Vector2(-12, 2)]), Color(1, 1, 1, 0.35))

func setup(g, name: String) -> void:
	super(g, name)
	eye = Vector3(0, 9.6, 11.6)
	_use_volley()
	for a in [grid, cool, kick, pop_]: a.resize(COLS * ROWS)
	var q := QuadMesh.new(); q.size = Vector2(1.22, 2.0); q.orientation = PlaneMesh.FACE_Y
	for i in COLS * ROWS:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.render_priority = -3
		var p := MeshInstance3D.new(); p.mesh = q; p.material_override = m; p.position = place(i) + Vector3(0, 0.03, 0); add_child(p)
		_pads.push_back(p); _pad_mat.push_back(m)
		var l: Label3D = g.props._label("", 0.62, Vector3.ZERO, "#ffffff"); l.render_priority = 4; l.outline_render_priority = 3; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; add_child(l)
		_tags.push_back(l)
	_hearts = Lives.new(); _hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(_hearts)
	_hearts.anchor_right = 1.0; _hearts.offset_top = 196; _hearts.offset_bottom = 250; _hearts.offset_left = 0; _hearts.offset_right = 0
	var ring := TorusMesh.new(); ring.inner_radius = 0.42; ring.outer_radius = 0.56; ring.rings = 24; ring.ring_segments = 6
	_dot = MeshInstance3D.new(); _dot.mesh = ring
	var dm := StandardMaterial3D.new(); dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dm.albedo_color = Color("#fff1c9"); dm.no_depth_test = true; dm.render_priority = 5; dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dot.material_override = dm; add_child(_dot)

static func place(i: int) -> Vector3:
	return Vector3((i % COLS - (COLS - 1) * 0.5) * WIDE, 0, ROW_Z[i / COLS])

func line() -> Array: return [0.0, float(ROW_Z[0]) - 0.9, 3.4]

func begin() -> void:
	super()
	volley.clear(); volley.pace = 38.0; game.horde.bite = 9.0
	grid.fill(0); cool.fill(0.0); kick.fill(0.0); pop_.fill(0.0)
	held = -1; lives = 3; merges = 0; top_ = 1; _arrive = 0.0; _debt = 0.0; _big = 0.0; _teach = 0.0
	_hearts.n = 3; _hearts.queue_redraw()
	grid[6] = 1; grid[8] = 1; grid[2] = 1
	for i in 7: _send(i % COLS, "small", 1.0); game.horde.pz[game.horde.n - 1] = -24.0 - 2.6 * i
	_look()

## the colour, thickness and glow of the shots follow the strongest soldier there is
func _look() -> void:
	game.shot_color = Color("#ff9a2a")

func _free() -> Array:
	var o := []
	for i in grid.size(): if grid[i] == 0 and i != held: o.push_back(i)
	return o

func step(dt: float) -> void:
	if game.state != "play": return
	var t: float = game.clock
	# a new soldier every couple of seconds, when there is room
	var room := _free()
	if not room.is_empty(): _arrive += dt / maxf(1.0, 1.6 - t * 0.008)
	if _arrive >= 1.0 and not room.is_empty():
		_arrive = 0.0
		var i: int = room[rng.randi_range(0, room.size() - 1)]
		grid[i] = 2 if t > 45.0 and rng.randf() < 0.35 else 1
		pop_[i] = 1.0
		game.audio.play("throw", 1.5, -4.0)
	elif room.is_empty() and fmod(t, 1.4) < dt: pop(Vector3(0, 2.2, -2.0), Words.say("arcade.full"), 0.7, Color("#ffcf5c"), 1.0)
	# demons, each in a lane of its own
	_debt += dt * (1.7 + 0.062 * t) * (1.0 + 0.5 * sin(t * 0.45))
	while _debt >= 1.0: _debt -= 1.0; _send(rng.randi_range(0, COLS - 1), "small", 1.0)
	_big += dt
	if _big > 7.5: _big = 0.0; _send(rng.randi_range(0, COLS - 1), "big", 8.0 + t * 0.05)
	for i in grid.size():
		pop_[i] = maxf(0.0, pop_[i] - dt * 3.0); kick[i] = maxf(0.0, kick[i] - dt * 9.0)
		if grid[i] == 0 or i == held: continue
		cool[i] -= dt
		if cool[i] <= 0.0 and _someone(i % COLS): _shoot(i)
	game.horde.rush = 1.5 + minf(1.2, t * 0.012)

func _hp() -> float: return 7.0 * pow(1.06, game.clock)

func _send(lane: int, kind: String, tough: float) -> void:
	var h: Horde = game.horde
	var x := (lane - (COLS - 1) * 0.5) * WIDE
	h.spawn(kind, x, -44.0, _hp() * tough / float(h.kinds[h.kind_id[kind]].hp))
	h.tag[h.n - 1] = 1; h.home[h.n - 1] = x
	if kind == "small": h.home[h.n - 1] = x + rng.randf_range(-0.22, 0.22)

func _someone(lane: int) -> bool:
	var x := (lane - (COLS - 1) * 0.5) * WIDE
	var h: Horde = game.horde
	for i in h.n: if absf(h.px[i] - x) < WIDE * 0.5 and h.pz[i] > -38.0: return true
	return false

func _shoot(i: int) -> void:
	var k: Dictionary = KIND[grid[i]]
	var p := place(i)
	cool[i] = 1.0 / float(k.rate) * rng.randf_range(0.92, 1.08)
	kick[i] = 1.0
	var s: float = 1.12 * float(k.size)
	var at := Vector3(p.x + 0.05, 1.4 * s, p.z - 0.1)
	volley.shoot(at.x, at.y, at.z, 0.0, -1.0, k.damage, int(k.get("through", 0)), 0, 0, float(k.get("boom", 0.0)), 40.0, k.thick)
	game.fx.muzzle(at.x, at.y, at.z, Color("#ff9a2a"))
	game.audio.play("shot" if grid[i] < 4 else ("shot_rapid" if grid[i] < 6 else "shot_plasma"), 1.0, -3.0)

# ---- the finger

func _under(at: Vector2) -> int:
	var p := ground(at)
	var best := -1
	var bd := 1.5
	for i in grid.size():
		var c := place(i)
		var d := Vector2((p.x - c.x) / 0.8, (p.z - c.z + 0.55) / 1.5).length()       # people are touched on the body, not at the feet
		if d < bd: bd = d; best = i
	return best

func input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.index == 0:
		if e.pressed:
			var i := _under(e.position)
			if i >= 0 and grid[i] > 0: held = i; _hand = place(i); game.audio.play("tick", 1.4)
		elif held >= 0: _put(_under(e.position))
	elif e is InputEventScreenDrag and e.index == 0 and held >= 0:
		_hand = ground(e.position + Vector2(0, -30)); _hand.x = clampf(_hand.x, -3.3, 3.3); _hand.z = clampf(_hand.z, -6.0, 3.0)

## lets the carried soldier go over place `to`
func _put(to: int) -> void:
	var from := held
	held = -1
	if to < 0 or to == from: return
	acted = true
	if grid[to] == grid[from] and grid[to] < TOP:
		grid[to] += 1; grid[from] = 0; pop_[to] = 1.0; cool[to] = 0.0
		_joined(to)
	else:
		var was := grid[to]
		grid[to] = grid[from]; grid[from] = was
		pop_[to] = 0.4
		game.audio.play("tap")

func _joined(i: int) -> void:
	merges += 1
	var k := grid[i]
	var p := place(i)
	game.audio.play("double", 0.8 + 0.09 * k, 1.0)
	game.fx.quad(p + Vector3(0, 0.06, 0), 2.6 + 0.25 * k, 0.4, 2, Color("#ffd27a"))
	game.fx.quad(p + Vector3(0, 1.0, 0.3), 2.4 + 0.2 * k, 0.3, 3, Color("#ffb14a"))
	Input.vibrate_handheld(20 + 8 * k)
	pop(p + Vector3(0, 2.0, 0), str(k), 0.9 + 0.08 * k, Color("#ffcf5c"), 0.7)
	if k > top_:
		top_ = k
		if k >= 3: game.hud.banner(Words.say("arcade.lvl", k), Color("#ffcf5c"), 0.3); game.fx.shake(0.12 * k); game._halt = 0.05
	if k >= 6: strike(p.x, -8.0, 0.0, 0.0)

# ---- demons at the camp

func touched(i: int) -> void:
	var h: Horde = game.horde
	var lane := clampi(roundi(h.px[i] / WIDE + (COLS - 1) * 0.5), 0, COLS - 1)
	var row := int(h.size[i] > 1.5)
	for r in ROWS:
		var at := lane + COLS * r
		if grid[at] > 0 and at != held:
			if h.pz[i] < float(ROW_Z[r]) - 1.0: return          # not there yet
			_struck(at, 1 + row); _fallen(i); return
	if h.pz[i] > float(ROW_Z[ROWS - 1]) - 0.6: _fallen(i); _through()

func _fallen(i: int) -> void:
	var h: Horde = game.horde
	h.hp[i] = 0.0
	if h.dead.size() < 48: h.dead.push_back([h.px[i], h.pz[i], h.size[i], h.phase[i], 9.0, 0.0])

## a soldier who is reached falls back one kind; the weakest is gone
func _struck(at: int, by: int) -> void:
	grid[at] = maxi(0, grid[at] - by)
	pop_[at] = 0.5
	var p := place(at)
	game.fx.quad(p + Vector3(0, 0.9, 0.2), 1.8, 0.3, 0, Color("#ffd27a")); game.fx.quad(p + Vector3(0, 0.6, 0.3), 1.6, 0.5, 5, Color("#b5aa9c"))
	game.fx.shake(0.25); game.audio.play("crew_down"); game._halt = 0.04
	Input.vibrate_handheld(40)
	if held == at and grid[at] == 0: held = -1

func _through() -> void:
	lives -= 1
	_hearts.n = lives; _hearts.queue_redraw()
	game.fx.shake(0.6); game.audio.play("splat", 0.8); Input.vibrate_handheld(90); game._halt = 0.12
	if lives <= 0: end("broken")

func killed(x: float, z: float, size: float) -> void:
	if size > 1.5: bang(x, z, 1.8, 0.6); gain(10)
	else: gain(1)

# ---- drawing: three sheets of figures, drawn from the back row to the front one

func draw() -> void:
	game.hud.bar.value = clampf(_arrive, 0.0, 1.0)
	var s: Squad = game.squad
	var show: bool = game.state != "title"
	for c in s.cards: c.begin()
	var carried: int = grid[held] if held >= 0 else 0
	var pair := _pair() if not acted and held < 0 and game.state == "play" else []
	_dot.visible = false
	for i in grid.size():
		var k := grid[i]
		var same := carried > 0 and i != held and k == carried
		var col := Color(1, 1, 1, 0.07)
		if same: col = Color(1.0, 0.72, 0.18, 0.40 + 0.2 * sin(game.time * 9.0))
		elif carried > 0 and k == 0: col = Color(1, 1, 1, 0.16)
		elif pair.has(i): col = Color(1.0, 0.72, 0.18, 0.35 + 0.2 * sin(game.time * 7.0))
		_pad_mat[i].albedo_color = col
		_tags[i].visible = show and k > 0
		if k == 0: continue
		var p := place(i) if i != held else _hand
		if not pair.is_empty() and i == pair[0]:       # until the player has done it once, a soldier shows the way to his double
			_teach += 0.016
			var m := smoothstep(0.15, 0.7, fmod(_teach, 1.9) / 1.9)
			_dot.visible = true; _dot.position = place(pair[0]).lerp(place(pair[1]), m) + Vector3(0, 0.6, 0)
		var info: Dictionary = KIND[k]
		var size: float = 1.12 * float(info.size) * (1.0 + 0.28 * pop_[i] + (0.12 if i == held else 0.0) + (0.05 * sin(game.time * 9.0) if same else 0.0))
		var y := 0.35 if i == held else 0.0
		s.cards[int(info.fig) - 1].put(p.x, y, p.z, size, 1.0, 0.0, fposmod(i * 0.37, 1.0), kick[i], 0.0, pop_[i] * 1.2)
		game.ground.put(p.x, 0.03, p.z, size * 1.3, 1.0, 0.0, 0.0, 0.0, 0.0, 0.62)
		_tags[i].text = str(k)
		_tags[i].position = Vector3(p.x + 0.2, y + 0.2, p.z + 0.35)
		_tags[i].modulate = [Color.WHITE, Color("#dfe6ea"), Color("#8fd0ff"), Color("#ffd27a"), Color("#ffb52e"), Color("#ff8a3a"), Color("#ff5a3a"), Color("#ff4a8a"), Color("#e07aff")][k]
	for c in s.cards: c.finish()
	game.ground.finish()

func _pair() -> Array:
	for a in grid.size():
		if grid[a] == 0: continue
		for b in range(a + 1, grid.size()):
			if grid[b] == grid[a]: return [b, a]
	return []

func near() -> String:
	return Words.say("arcade.held", str(best - score)) if best > score and best - score <= maxi(20, best / 6) else ""
func rows() -> Array: return [["arcade.tier", str(top_)], ["arcade.merges", str(merges)]]

# ---- the test pilot: joins what it sees, and keeps the strong ones in the lanes that need them
var _think := 0.0
func auto(dt: float) -> void:
	if "--talk" in OS.get_cmdline_user_args() and game.clock > _said + 10.0: _said = game.clock; print("MERGE %.0f there %d lives %d score %d %s" % [game.clock, game.horde.n, lives, score, grid])
	if held >= 0:                 # for a film the soldier is seen on his way
		_way += dt / 0.38
		_hand = place(held).lerp(place(_goal), smoothstep(0.0, 1.0, _way))
		if _way >= 1.0: _put(_goal)
		return
	_think -= dt
	if _think > 0.0: return
	_think = 0.9 / game.pilot.skill
	var threat := []
	threat.resize(COLS); threat.fill(0.0)
	var h: Horde = game.horde
	for i in h.n:
		var l := clampi(roundi(h.px[i] / WIDE + 2.0), 0, 4)
		threat[l] += h.hp[i] * (45.0 + h.pz[i]) / 45.0
	if game.pilot.skill > 1.5: _clever(threat); return
	var force := []
	force.resize(COLS); force.fill(0.0)
	for i in grid.size(): if grid[i] > 0: force[i % COLS] += float(KIND[grid[i]].rate) * float(KIND[grid[i]].damage)
	# an open lane with demons in it comes first
	for l in COLS:
		if force[l] == 0.0 and threat[l] > 0.0:
			for i in grid.size():
				if grid[i] > 0 and force[i % COLS] > float(KIND[grid[i]].rate) * float(KIND[grid[i]].damage) * 1.01: _carry(i, l + COLS); return
	for k in range(1, TOP):
		var at := []
		for i in grid.size(): if grid[i] == k: at.push_back(i)
		if at.size() >= 2:
			var a: int = at[0]
			var b: int = at[1]
			if threat[a % COLS] / (force[a % COLS] + 1.0) > threat[b % COLS] / (force[b % COLS] + 1.0): _carry(b, a)
			else: _carry(a, b)
			return
var _said := 0.0

## tries every single move and keeps the one after which the lanes are best matched to what comes down them
func _clever(threat: Array) -> void:
	var best_ := _worth(grid, threat) + 0.02
	var move := []
	for a in grid.size():
		if grid[a] == 0: continue
		for b in grid.size():
			if a == b: continue
			var g := grid.duplicate()
			if g[a] == g[b] and g[a] < TOP: g[b] += 1; g[a] = 0
			else: var w := g[a]; g[a] = g[b]; g[b] = w
			var v := _worth(g, threat)
			if v > best_: best_ = v; move = [a, b]
	if not move.is_empty(): _carry(move[0], move[1])

func _worth(g: PackedInt32Array, threat: Array) -> float:
	var f := [0.0, 0.0, 0.0, 0.0, 0.0]
	var all := 0.0
	for i in g.size(): if g[i] > 0: f[i % COLS] += float(KIND[g[i]].rate) * float(KIND[g[i]].damage)
	var v := 0.0
	for l in COLS: all += f[l]; v += minf(1.0, f[l] * 5.0 / (threat[l] + _hp() * 2.5))
	return v + all * 0.0016 / maxf(1.0, _hp() / 7.0)
var _goal := 0
var _way := 0.0
func _carry(from: int, to: int) -> void:
	held = from; _goal = to; _way = 0.0; _hand = place(from)
	if game.pilot.shots_dir == "": _put(to)
