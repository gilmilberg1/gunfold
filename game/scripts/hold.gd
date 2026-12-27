class_name Hold
extends Arcade
## HOLD THE LINE: demons without end, faster and denser, until the line falls. The score is the time (in tenths of a second).
## The hand has three wishes at once: stand in front of whoever is closest, catch the gems that roll down from the fallen,
## and be somewhere else when marked ground is struck. Gems buy choices; a run has room for only five upgrades, and
## certain pairs melt into one fusion, which also frees their second place. The end screen says what the run was short of.

const UPS := {"pierce": 3, "bounce": 3, "split": 2, "fire": 3, "frost": 2, "boom": 3, "bolt": 3, "fan": 3, "men": 99, "fast": 3, "heavy": 3, "drum": 3, "slug": 3, "haunt": 3, "acid": 3, "mine": 3, "saw": 3, "wall": 2, "wind": 2, "laser": 2, "sentry": 2, "shield": 2}      # how often each can be taken
const FUSE := {"inferno": ["fire", "boom"], "shatter": ["frost", "heavy"], "storm": ["bounce", "bolt"], "swarm": ["split", "fan"], "rail": ["pierce", "fast"], "barrage": ["men", "drum"]}
const RISKS := ["pact", "frenzy", "bounty"]
const ROOM := 5
const RANKS := [[1, 1.0, 1.0, 48, 16.0, 38.0], [2, 1.55, 1.25, 46, 23.0, 46.0], [3, 2.2, 1.7, 44, 30.0, 56.0]]       # who, how fast, how hard, how many are drawn, how far (metres), how quick the bullets
var _born: Array = []
const PIERCE := [1.0, 0.35, 0.0]       # what each rank leaves of an ironhide's armour
const AGAINST_BIG := [1.0, 1.3, 1.6]    # better soldiers bring rounds that count for more against giants and the boss
## and for less against a crowd of runners: many small bullets would do more there
static func against_small(r: int) -> float: return [1.0, Siege.mild(Siege.k("small2")), Siege.mild(Siege.k("small3"))][r - 1]
const PART := [1.0, 0.62, 0.5, 0.44]      # what each part of a split shot still carries
const FAST := 1.45              # RAPID: the rate of fire, each time
const HEAVY := 1.75             # HEAVY: the damage, each time
static func _heat(n: int) -> int: return 220 * n                        # FIRE: percent of a bullet's damage every second
static func _chill(n: int) -> float: return 0.0 if n == 0 else 1.0 + 0.8 * n
static func _blast(n: int) -> float: return 0.0 if n == 0 else 2.0 * (0.95 + 0.35 * n)
static func _strikes(n: int) -> int: return 0 if n == 0 else 1 + 2 * n
const REACH := 0.35             # how far beside the squad a gem is still caught
var up := {}
var kept: Array = []            # what stands in the five places: upgrades and fusions, in the order they came
var picks := 0
var rage := 1.0                 # demons' speed after FRENZY
var fury := 1.0                 # own damage after BLOOD PACT
var rich := 1                   # gems count this often
var lost := {}                  # what took how many of the squad
var seen := 0                   # gems that fell, and those that were caught
var caught := 0
var _have := 0.0
var _since := 0.0               # a choice never follows the last one at once
var risked := {}
var _debt := 0.0
var _big := 0.0
var _bolt := 0.0
var _tick := 0.0
var _roll := 0.0
var _rain := 0.0
var _charge := 0.0
var _spit := 0.0
var _shards := 0
var _told := {}
var _drums: Array = []          # {x, z, node, hp}
var _booms: Array = []          # explosions waiting their turn: [x, z, r, damage, delay, who]
var _gems: Array = []           # [x, z, worth, spin]
var _brutes: Array = []         # {x, z, hp, state, t, lane, hit, zone}
var _balls: Array = []          # {from, to, t, life}
var _base := {}
var _gem_mesh: CrowdMesh
var _coin_mesh: CrowdMesh
var _brute_card: CrowdMesh
var _boss_card: CrowdMesh
var view: HoldView
var gauge: HoldGauge
var allies: HoldAllies
var siege: Siege
var extras: Extras
var cinders: Cinders              # only where the creatures burn
var gift := ""                  # the card that opens in this stage: it is handed over before the first wave
var open_: Array = []           # the cards this run may offer
var coins := 0                  # what this run has brought
var spent := 0                  # men paid for things, not lost
var look := 0.0                 # 0 to 1: how far all eyes are on what flies in
const EYE := Vector3(0, 9.0, 9.2)

func setup(g, name: String) -> void:
	super(g, name)
	_born = g.squad.ranks.duplicate()
	eye = EYE
	_use_volley()
	volley.on_shot = _on_shot
	volley.on_jump = _on_jump
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.disable_fog = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_gem_mesh = CrowdMesh.make(self, _crystal(), m, 90) if Extras.polish().is_empty() else CrowdMesh.make(self, QuadMesh.new(), _gem_look(), 90); _coin_mesh = CrowdMesh.make(self, QuadMesh.new(), _coin_look(), 90)
	_brute_card = Cards.make(game, self, game.world.boss.cards, 3, -2)
	_boss_card = Cards.make(game, self, game.world.get("boss_cards", game.world.trial.brute), 1, -1)
	view = HoldView.new(); view.setup(self)
	gauge = HoldGauge.new(); ui.add_child(gauge); ui.move_child(gauge, 0); gauge.setup(self)
	allies = HoldAllies.new(); add_child(allies); allies.setup(self)
	extras = Extras.new(); add_child(extras); extras.setup(self)
	if game.world.has("lava"): cinders = Cinders.new(); add_child(cinders); cinders.setup(self)
	siege = Siege.new(); add_child(siege); siege.setup(self)
	if game.street.skywar: game.street.skywar.struck.connect(_ship_down)

func warm(on: bool) -> void:
	for u in UPS: if not up.has(u): up[u] = 0
	allies.warm(on); view.warm(on); extras.warm(on)
	if cinders: cinders.warm(on)
	if on:
		_bring_brute(); _brutes[0].z = -16.0; _brutes[0].zone.position = Vector3(1.5, 0.05, -9.5); _brutes[0].zone.show()
		_gems.push_back([0.0, -8.0, 1, 0.0, false]); _gems.push_back([0.5, -8.0, 1, 0.0, true])
		for k in 2: volley.shoot(k, 1.3, -6.0, 0.0, -1.0, 1.0, 1, 0, 0, 0.0, 1.0, 1.0)
		for p in _pops: p.l.text = "0123456789"; p.l.position = Vector3(0, 1, -30); p.l.show()

func _coin_look() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/coin.gdshader"); m.set_shader_parameter("picture", load("res://worlds/storm/prize/coin.png"))
	m.set_shader_parameter("fog_color", Color(game.world.fog_color))
	for k in ["fog_max", "fog_from", "fog_reach"]: m.set_shader_parameter(k, float(game.world.get(k, 60.0)))
	return m

func _gem_look() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/gem.gdshader"); m.set_shader_parameter("picture", load("res://worlds/storm/prize/gem.png"))
	var w: Array = Extras.polish().gem; m.set_shader_parameter("wide", Vector3(w[0], w[1], w[2])); m.set_shader_parameter("fog_color", Color(game.world.fog_color))
	for k in ["fog_max", "fog_from", "fog_reach"]: m.set_shader_parameter(k, float(game.world.get(k, 60.0)))
	return m

func _crystal() -> ArrayMesh:
	var v := PackedVector3Array(); var c := PackedColorArray()
	var ring := [Vector3(0.62, 0, 0), Vector3(0, 0, 0.62), Vector3(-0.62, 0, 0), Vector3(0, 0, -0.62)]
	for k in 4:
		for tip in [Vector3(0, 1, 0), Vector3(0, -1, 0)]:
			for p in [ring[k], ring[(k + 1) % 4], tip]: v.push_back(p)
			var col: Color = [Color("#7fe3ff"), Color("#1ea5ff"), Color("#0b6fd0"), Color("#d8f8ff")][k] if tip.y > 0 else [Color("#1ea5ff"), Color("#0b6fd0"), Color("#084f9c"), Color("#5accff")][k]
			for q in 3: c.push_back(col)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func begin() -> void:
	for d in _drums: d.node.queue_free()
	for b in _brutes: b.zone.queue_free(); game.clocked.erase(b.zone.material_override)
	_drums.clear(); _booms.clear(); _gems.clear(); _brutes.clear(); _balls.clear(); up.clear(); kept.clear(); lost.clear(); _told.clear(); risked.clear(); _since = 0.0; _safe = 0.0
	_filled = 0; picks = 0; rage = 1.0; fury = 1.0; rich = 1; seen = 0; caught = 0; _have = 0.0; _debt = 0.0; _big = 0.0; _bolt = 0.0; _roll = 0.0; _rain = 0.0; _charge = 0.0; _spit = 0.0; _shards = 0
	for u in UPS: up[u] = 0
	super()
	quirk = Stages.quirk(Stages.now()); open_ = Stages.cards(); gift = Stages.gift(); coins = 0; view.clear(); allies.clear(); extras.clear(); _cuts.clear(); if game.street.skywar: game.street.skywar.fresh()
	if cinders: cinders.clear()
	volley.clear()
	_base = game.squad.weapon.duplicate(); _base.rate = 3.4; _base.damage = 0.56; _base.turn = 0.10
	_refit()
	spent = 0; siege.begin(); game.squad.least = 1.7
	game.squad.ranks = RANKS.map(func(r): return _born[r[0] - 1].merged({"rate": r[1], "damage": r[2], "shown": r[3]}, true)); game.squad.promote(1)
	game.hud.hint.show()

func has(f: String) -> bool: return kept.has(f)

## the squad's gun as this run has made it
func _refit() -> void:
	game.horde.hide = PIERCE[game.squad.rank - 1]
	game.horde.big = AGAINST_BIG[game.squad.rank - 1]; game.horde.small = against_small(game.squad.rank)
	volley.far = RANKS[game.squad.rank - 1][4]; volley.pace = RANKS[game.squad.rank - 1][5]
	var w := _base.duplicate()
	w.rate = float(_base.rate) * pow(FAST, up.fast)
	w.damage = float(_base.damage) * pow(HEAVY, up.heavy) * fury * pow(1.35, kept.filter(func(u): return FUSE.has(u)).size())
	w.fan = 1 + 2 * int(up.fan); w.damage *= PART[up.fan]
	_dress(w)
	game.squad.weapon = w
	game._weapon_look()
	volley.rail = has("rail"); volley.seek = has("swarm"); volley.frail = 1.7 if has("shatter") else 1.0
	volley.more_pierce = 40 if has("rail") else int(up.pierce)
	volley.more_jump = up.bounce; volley.more_part = up.split
	volley.burn = 2.6 if up.fire > 0 else 0.0
	volley.cold = _chill(up.frost)
	volley.push = 0.14 * up.heavy

## what was picked can be seen flying: burning, freezing, heavier, longer
func _dress(w: Dictionary) -> void:
	var size_: Array = _base.size.duplicate()
	size_[0] *= 1.0 + 0.32 * up.heavy + (0.5 if has("barrage") else 0.0); size_[1] *= 1.0 + 0.16 * up.heavy + 0.22 * up.pierce + 0.10 * up.fast
	size_[0] *= [1.0, 1.12, 1.3][game.squad.rank - 1]; size_[1] *= [0.85, 1.25, 1.7][game.squad.rank - 1]          # the better the soldier, the longer the tracer
	if up.fan >= 2: size_[0] *= 0.85
	if has("rail"): w.color = "#b48cff"; w.core = "#ffffff"; size_[1] *= 1.7; size_[0] *= 1.25
	elif has("inferno"): w.color = "#ff4a10"; w.core = "#ffe27a"; size_[0] *= 1.45
	elif has("shatter"): w.color = "#46b4ff"; w.core = "#f2fbff"; size_[0] *= 1.35
	elif has("storm"): w.color = "#6fa0ff"; w.core = "#ffffff"; size_[0] *= 1.15
	elif up.fire > 0 and up.frost > 0: w.color = "#c05cff"; w.core = "#fff0d0"; size_[0] *= 1.2
	elif up.fire > 0: w.color = "#ff5a18"; w.core = "#ffe08a"; size_[0] *= 1.15 + 0.1 * up.fire
	elif up.frost > 0: w.color = "#4fc0ff"; w.core = "#f4fdff"; size_[0] *= 1.15 + 0.1 * up.frost
	w.size = size_

var _thin := 1.0
func _hp() -> float: return siege.hp()
func _damage() -> float: return float(game.squad.me.damage) * float(game.squad.weapon.damage)
func need() -> float: return (20.0 + 8.0 * _filled) * (1.0 if siege.stage >= Stages.SHOP_AT else 1.25)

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
	score = int(t * 10.0)
	_tell()
	h.rush = 2.1 * rage * (0.12 if ceasefire else 1.0)
	look = move_toward(look, 1.0 if ceasefire else 0.0, dt * 2.4); eye = EYE + Vector3(0, -0.7, -1.3) * smoothstep(0.0, 1.0, look)
	_thin = 1.0
	siege.step(dt)
	_step_gems(dt); _step_brutes(dt); _step_balls(dt); allies.step(dt); extras.step(dt); _step_cuts(dt)
	if cinders and not ceasefire: cinders.step(dt)
	if over != "": return
	if gift != "" and siege.wave == 0 and siege.t > 0.25: _ask(); return
	if _have >= need() and siege.quiet() and _since > 7.0: _have -= need(); _filled += 1; _ask(); return
	_since += dt
	_tick += dt
	if _tick > 0.25: _tick -= 0.25; _shards = 0; _smoulder()
	for i in h.n: h.burn[i] = maxf(0.0, h.burn[i] - dt); h.cold[i] = maxf(0.0, h.cold[i] - dt)
	if up.bolt > 0 and not ceasefire:
		_bolt += dt
		if _bolt > 2.1 - 0.35 * up.bolt: _bolt = 0.0; _thunder()
	if has("barrage") and not ceasefire:
		_rain += dt
		if _rain > 1.7: _rain = 0.0; _shell_them()
	_roll_drums(dt)
	for i in range(_booms.size() - 1, -1, -1):
		_booms[i][4] -= dt
		if _booms[i][4] <= 0.0:
			var b: Array = _booms[i]
			_booms.remove_at(i)
			game.fx.quad(Vector3(b[0], 0.7, b[1] + 0.3), b[2] * 1.5, 0.4, 6, Color.WHITE)
			game.audio.play("boom", 1.25, -5.0)
			if b[5] in ["barrage", "rocket"]: bang(b[0], b[1], b[2], 0.45, 1.15)
			if has("inferno") and b[5] == "boom":
				for j in h.n: if absf(h.px[j] - b[0]) < b[2] and absf(h.pz[j] - b[1]) < b[2]: h.burn[j] = 2.6
			hurt(b[0], b[1], b[2], b[3], b[5])

func hurt(x: float, z: float, r: float, damage: float, by: String) -> void:
	game.horde.by = by; strike(x, z, r, damage)
	if not siege.boss.is_empty() and absf(siege.boss.x - x) < r + 1.0 and absf(siege.boss.z - z) < r + 0.8: siege.hurt_boss(damage * 0.3, false)
	game.horde.by = "gun"

# ---- what the upgrades do

## whoever burns is hurt, and passes it on
func _smoulder() -> void:
	if up.fire <= 0: return
	var h: Horde = game.horde
	var shown_ := 0
	var hot: float = _damage() * _heat(up.fire) * 0.0025 * (1.8 if has("inferno") else 1.0)
	h.by = "fire"
	for i in h.n:
		if h.burn[i] <= 0.0 or h.hp[i] <= 0.0: continue
		h.damage(i, hot)
		if shown_ < 5 and rng.randf() < 0.35: shown_ += 1; game.fx.quad(Vector3(h.px[i], 1.0, h.pz[i] + 0.4), 1.2, 0.35, 6, Color.WHITE)
		if h.burn[i] > 0.6 and rng.randf() < 0.22 + 0.13 * up.fire:
			var o := volley._next(h, h.px[i], h.pz[i], i, 1.7)
			if o >= 0 and h.burn[o] <= 0.0: h.burn[o] = 2.0
	h.by = "gun"

func _flash_to(from: Vector3, at: Vector3, steps: int) -> void:
	for q in steps: game.fx.quad(from.lerp(at, (q + 1.0) / steps) + Vector3(rng.randf_range(-0.3, 0.3), 0, 0), 0.9, 0.18, 0, Color("#bfe4ff"))
	game.fx.quad(at + Vector3(0, 0, 0.4), 2.2, 0.25, 3, Color("#8fd0ff"))

func _thunder() -> void:
	var h: Horde = game.horde
	var order: Array = range(h.n)
	order.sort_custom(func(a, b): return h.pz[a] > h.pz[b])
	var from := Vector3(game.squad.x, 7.5, game.squad.front - 6.0)
	h.by = "bolt"
	for k in mini(_strikes(up.bolt) * (2 if has("storm") else 1), order.size()):
		var i: int = order[k]
		var at := Vector3(h.px[i], 1.0, h.pz[i])
		if k < 7: _flash_to(from, at, 5)
		from = at + Vector3(0, 0.6, 0)
		h.damage(i, _damage() * (5.0 + 3.0 * up.bolt))
	h.by = "gun"
	game.audio.play("zap", 1.5, -7.0)

var _arc := -9.0
## STORM: every leap of a bullet carries a spark of its own
func _on_jump(x: float, z: float, j: int) -> void:
	if not has("storm"): return
	var h: Horde = game.horde
	h.by = "bolt"; h.damage(j, _damage() * 1.3); h.by = "gun"
	if game.time - _arc > 0.05: _arc = game.time; _flash_to(Vector3(x, 1.0, z), Vector3(h.px[j], 1.0, h.pz[j]), 3)

## BARRAGE: shells on the thickest of the crowd
func _shell_them() -> void:
	var h: Horde = game.horde
	if h.n == 0: return
	for s in 3:
		var at := 0; var most := -1
		for k in 7:
			var i := rng.randi_range(0, h.n - 1)
			if h.pz[i] < -30.0: continue
			var c := 0
			for j in range(0, h.n, 2): if absf(h.px[j] - h.px[i]) < 1.6 and absf(h.pz[j] - h.pz[i]) < 1.6: c += 1
			if c > most: most = c; at = i
		if most < 0: return
		var life := 0.45 + 0.13 * s
		game.fx.quad(Vector3(h.px[at], 0.06, h.pz[at] + 0.8), 1.5, life, 2, Color("#ffd27a"))
		_booms.push_back([h.px[at], h.pz[at] + 0.8, 1.7, _damage() * (7.0 + 3.0 * up.drum), life, "barrage"])
	game.audio.play("throw", 1.3, -4.0)

func _roll_drums(dt: float) -> void:
	if up.drum > 0:
		_roll += dt
		if _roll > 5.2 - 1.2 * up.drum:
			_roll = 0.0
			var node := Node3D.new(); add_child(node)
			var p: MeshInstance3D = HoldAllies.drum(game, game.props._sheet(0.8, -2), 3); p.scale = Vector3.ONE * 0.66; node.add_child(p)
			_drums.push_back({"x": rng.randf_range(-2.6, 2.6), "z": -27.0, "node": node, "hp": 1.0})
	for i in range(_drums.size() - 1, -1, -1):
		var d: Dictionary = _drums[i]
		d.z += dt * 2.6
		d.node.position = Vector3(d.x, 0, d.z)
		game.ground.put(d.x, 0.02, d.z + 0.1, 1.7, 1.0, 0.0, 1.0, 0.0, 0.0, 0.6)
		if d.hp <= 0.0 or d.z > -2.5:
			d.node.queue_free(); _drums.remove_at(i)
			bang(d.x, d.z, 2.6, 0.6, 1.1); allies.burst(d.x, d.z, 0.66)
			hurt(d.x, d.z, 2.6, _damage() * 16.0, "drum")

## a drum or an armoured one in the way of a shot
func _on_shot(x: float, z0: float, z1: float, damage: float) -> bool:
	var a := minf(z0, z1); var b := maxf(z0, z1)
	for d in _drums:
		if d.hp > 0.0 and absf(x - d.x) < 0.65 and a <= d.z + 0.4 and b >= d.z - 0.4 and d.z > -22.0: d.hp = 0.0; return true
	if siege.shot(x, a, b, damage) or allies.shot(x, a, b, damage): return true
	for d in _brutes:
		if d.hp > 0.0 and absf(x - d.x) < 0.95 and a <= d.z + 0.7 and b >= d.z - 0.7:
			d.hp -= damage; react(d, 1.7, x)
			if game.time > d.sound: d.sound = game.time + 0.1; game.audio.play("hit_giant")
			return true
	return false

## the boss or a charger was hit and still stands. The same as Horde._react, for those with a card of their own
func react(b: Dictionary, tall: float, x: float) -> void:
	if b.hp <= 0.0 or game.horde.by in Horde.STEADY: return
	var side := -1.0 if x > b.x else 1.0
	if absf(x - b.x) < 0.25: side = 1.0 if rng.randf() < 0.5 else -1.0
	var p := Vector3(b.x + clampf(x - b.x, -0.9, 0.9), tall * rng.randf_range(0.3, 0.85), b.z + 1.0)
	if tall > 2.0: p.y += 3.2 * float(game.world.get("boss_cards", {}).get("hover", 0.0))
	var t := 0 if b.hp > b.max * 0.66 else (1 if b.hp > b.max * 0.33 else 2)
	if t > b.torn:
		b.torn = t; b.kick = side * 1.5; b.rest = game.time + 0.6
		game.fx.chip(p, tall * 0.62, true); game.fx.struck(p, tall * 1.2)
		if tall > 2.0: b.daze = 0.8; game.fx.shake(0.55); game.audio.play("roar", 1.3, 1.0)
		return
	if game.time < b.rest: return
	b.kick = side * 0.7; b.rest = game.time + 0.26
	game.fx.struck(p, tall * 0.62); game.fx.chip(p, tall * 0.36)

func recover(b: Dictionary, dt: float) -> void:
	b["sear"] = maxf(0.0, float(b.get("sear", 0.0)) - dt * 0.9)
	b.kick = move_toward(b.kick, 0.0, dt * 3.6); b.daze = maxf(0.0, b.daze - dt)

func killed(x: float, z: float, size: float) -> void:
	var h: Horde = game.horde
	extras.fell(x, z)
	if cinders and quirk == "fire" and not ceasefire: cinders.fell(x, z)
	if up.boom > 0 and _booms.size() < 8: _booms.push_back([x, z, _blast(up.boom) * 0.5 * (1.3 if has("inferno") else 1.0), _damage() * (1.0 + 0.65 * up.boom) * (1.6 if has("inferno") else 1.0), 0.07, "boom"])
	if has("shatter") and h.was_cold and _shards < 5:
		_shards += 1
		game.fx.quad(Vector3(x, 0.8, z + 0.3), 1.7, 0.22, 3, Color("#9adcff"))
		for k in 5:                 # an odd number, thrown at uneven angles: splinters, not a star
			var a := k * TAU / 5.0 + rng.randf_range(-0.45, 0.45)
			if volley.n >= Shots.CAP: break
			volley.shoot(x, 0.95, z, cos(a), sin(a), _damage() * 2.9, 1, 0, 0, 0.0, 6.0, 0.8); volley.who[volley.n - 1] = "shatter"
	if size > 0.99 and size < 1.5 and h.last_hard:
		if not h.wrecks.has("armour"): bang(x, z, 1.5, 0.45, 1.2)
		_drop(x, z, 1, 3)
	elif size > 1.5:
		if not h.wrecks.has("giant"): bang(x, z, 2.4, 0.7)
		hurt(x, z, 2.4, _damage() * 10.0, "boom")
		_drop(x, z, 1, 8)
	elif size > 0.68: _drop(x, z, int(_thin + rng.randf()), 1)
	elif rng.randf() < 0.3: _drop(x, z, int(_thin + rng.randf()), 1)
	if quirk == "puppet" and size > 1.5 and h.by != "thread": _drop_those(-2, h.last_phase)
	if quirk == "shatter" and not ceasefire and size > 0.92 and siege.wave > (3 if siege.stage == 3 else 2): _break_up(x, z, size, h.last_hard)

## a creature of ice breaks into smaller ones, which are quick and frail; a giant into several of common size, and those once more
func _break_up(x: float, z: float, size: float, hard: bool) -> void:
	var h: Horde = game.horde
	var big := size > 1.5
	game.fx.quad(Vector3(x, 0.7, z + 0.3), 1.5 * size, 0.2, 3, Color("#bfe6ff"))
	for k in 2:
		if h.n >= Horde.CAP - 4 or z > -4.0: return
		var i := h.n
		h.spawn("small", clampf(x + (k - 0.5) * 0.9, -3.2, 3.2), z - 0.5 - rng.randf() * 0.4)
		h.home[i] = clampf(x + (k - 0.5) * 1.8, -3.0, 3.0); h.phase[i] = rng.randf()
		h.hp[i] = siege.hp() * (0.6 if big else 0.22)
		if not big: h.size[i] = 0.62 * rng.randf_range(0.92, 1.1); h.speed[i] *= 1.25 if not hard else 1.0

## a thread is gone: exactly those who hung on it (or were held by that puppeteer) go limp and fall, one after another within a moment
var _cuts := []          # [seconds to the next, thread, puppeteer]
func _drop_those(k: int, who: float) -> void: _cuts.push_back([0.10, k, who])
func _step_cuts(dt: float) -> void:
	if game.street.skywar: game.street.skywar.due = 0.85 * float(siege.wave - 1) / maxf(1.0, siege.last - 1.0); game.street.skywar.pressed = game.horde.n > 26
	var h: Horde = game.horde
	for q in range(_cuts.size() - 1, -1, -1):
		var c: Array = _cuts[q]; c[0] -= dt
		if c[0] > 0.0: continue
		c[0] = 0.045; var one := -1
		for i in h.n: if h.hp[i] > 0.0 and h.size[i] <= 1.5 and (h.cord[i] == c[1] if c[1] >= 0 else h.held[i] == c[2]) and (one < 0 or h.pz[i] > h.pz[one]): one = i
		if one < 0: _cuts.remove_at(q); continue
		h.cord[one] = -1; h.held[one] = -1.0; h.drop[one] = 0.0
		var was: String = h.by; h.by = "thread"; h.damage(one, 99999.0 if h.armour[one] <= 0.0 else maxf(h.full[one], h.hp[one]) * 0.4); h.by = was

## an interceptor has hit the mothership: one of her threads is shot through
func _ship_down(big := false) -> void:
	game.audio.play("boom", 0.62, -4.0 if big else -9.0)
	if big: game.fx.shake(0.2)
	if big and quirk == "puppet" and not ceasefire and siege.state in ["fight", "boss"]:
		var k: int = game.horde.strings.snap(0.0); if k >= 0: _drop_those(k, -1.0); game.audio.play("plate_break", 1.5, -4.0)

var quirk := ""                 # what the creatures of this country do

# ---- gems

func _drop(x: float, z: float, worth: int, count: int) -> void:
	for k in count:
		seen += worth
		if _gems.size() >= 80:                      # too many to count: they grow instead
			_gems[rng.randi_range(0, _gems.size() - 1)][2] += worth; continue
		var gold: bool = open_.is_empty() or rng.randf() < 0.12          # without a card to fill, only coins roll down
		if gold and open_.is_empty() and count == 1 and rng.randf() < 0.5: continue
		_gems.push_back([clampf(x + (rng.randf_range(-1.5, 1.5)), -3.0, 3.0), z + (rng.randf_range(-0.8, 0.8) if count > 1 else 0.0), worth, rng.randf() * TAU, gold])

func _step_gems(dt: float) -> void:
	var s: Squad = game.squad
	var r: float = s.half + REACH
	for i in range(_gems.size() - 1, -1, -1):
		var g: Array = _gems[i]
		g[1] += dt * (6.0 if g[1] < -9.0 else 4.4)             # they roll down to the squad, slower near it, so there is time to go and get them
		if g[1] > s.front - 1.0:
			var off: float = s.x - g[0]
			if absf(off) < r + 0.3: g[0] += clampf(off, -1.0, 1.0) * dt * 7.0
			if absf(off) < r and g[1] > s.front - 0.3:
				_gems.remove_at(i); _got(g)
				game.audio.play("tick", 1.2 if g[4] else 1.5 + 0.5 * clampf(_have / need(), 0.0, 1.0), -7.0)
				game.fx.quad(Vector3(g[0], 0.7, s.front), 0.8, 0.2, 3, Color("#ffcf5c") if g[4] else Color("#6ad2ff"))
				continue
			if g[1] > s.back + 1.6: _gems.remove_at(i)

func _got(g: Array) -> void:
	caught += g[2]
	if g[4]: coins += g[2]
	else: _have += g[2] * rich

## one blow on marked ground never takes more than half of the squad, and after one there is a moment to recover
var _safe := 0.0
func _struck(why: String, hit: Array, most: int) -> void:
	if hit.is_empty() or game.clock < _safe or ceasefire: return
	_safe = game.clock + 0.9
	if extras.takes(Vector3(game.squad.ux[hit[0]], 0.0, game.squad.uz[hit[0]])): return
	hit.sort(); hit.reverse()
	for u in hit.slice(0, mini(most, maxi(1, game.squad.n / 2))): _take_from_line(why, u)

# ---- those who break the line

func _take_from_line(why: String, u: int) -> void:
	if game.squad.n <= 0 or u < 0: return
	lost[why] = int(lost.get(why, 0)) + 1
	game._lose_robot(u)

func touched(i: int) -> void:
	if ceasefire: return
	var h: Horde = game.horde
	var s: Squad = game.squad
	var u := s.nearest(h.px[i], h.pz[i])
	if u < 0 or absf(s.ux[u] - h.px[i]) + absf(s.uz[u] - h.pz[i]) > 1.25: return
	var big: bool = h.size[i] > 1.5
	h.hp[i] = 0.0; h.dead.push_back([h.px[i], h.pz[i], h.size[i], h.phase[i], 9.0, 0.0])
	for b in (maxi(3, roundi(s.total() * 0.16)) if big else 1): _take_from_line("giant" if big else "crowd", s.nearest(h.px[i], h.pz[i]))
	game.fx.shake(0.12)

func _warn(what: String) -> void:
	if _told.has(what): return
	_told[what] = true
	game.hud.banner(Words.say("arcade.dodge"), Color("#ff8a72"), 0.7)

func _bring_brute() -> void:
	game.perf.mark("brute")
	if _brutes.size() >= 2: return
	var m := ShaderMaterial.new(); m.shader = Steel.shader("zone"); m.render_priority = -2
	m.set_shader_parameter("kind", 1.0); game.follow_time(m)
	var q := QuadMesh.new(); q.size = Vector2(2.1, 21.0); q.orientation = PlaneMesh.FACE_Y
	var zone := MeshInstance3D.new(); zone.mesh = q; zone.material_override = m; zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; zone.hide(); add_child(zone)
	_brutes.push_back({"x": rng.randf_range(-2.2, 2.2), "z": -48.0, "hp": _hp() * 26.0, "max": _hp() * 26.0, "kick": 0.0, "rest": 0.0, "torn": 0, "daze": 0.0, "state": "come", "t": 0.0, "lane": 0.0, "hit": 0.0, "sound": 0.0, "zone": zone, "struck": false})
	game.audio.play("roar", 0.9, -3.0)

func _step_brutes(dt: float) -> void:
	if ceasefire: dt = 0.0
	var s: Squad = game.squad
	for i in range(_brutes.size() - 1, -1, -1):
		var b: Dictionary = _brutes[i]
		b.t += dt; recover(b, dt)
		match b.state:
			"come":
				b.z += dt * 11.0
				if b.z >= -20.0: b.state = "mark"; b.t = 0.0; b.lane = 1.5 * (signf(s.x) if absf(s.x) > 0.15 else (1.0 if rng.randf() < 0.5 else -1.0)); b.zone.position = Vector3(b.lane, 0.05, -9.5); b.zone.show(); game.audio.play("throw", 0.7, 2.0); _warn("brute")
			"mark":
				b.x = move_toward(b.x, b.lane, dt * 5.0)
				b.zone.material_override.set_shader_parameter("fill", clampf(b.t / 1.7, 0.0, 1.0))
				if b.t >= 1.7: b.state = "charge"; game.audio.play("roar", 1.25)
			"charge":
				b.x = b.lane; b.z += dt * 27.0
				if not b.struck and b.z > s.front + 0.3:
					b.struck = true; game.fx.shake(0.5)
					var hit: Array = []
					for u in s.n: if absf(s.ux[u] - b.lane) < 1.0: hit.push_back(u)
					_struck("brute", hit, maxi(3, roundi(s.total() * 0.22)))
					if hit.is_empty() and over == "": pop(Vector3(s.x, 2.4, s.front), Words.say("arcade.dodged"), 0.8, Color("#9adcff"), 0.7)
		if b.hp <= 0.0:
			if not game.horde.wrecks.fall("giant", b.x, b.z, 1.9, 0.2): bang(b.x, b.z, 2.2, 0.8)
			_drop(b.x, b.z, 1, 12)
			pop(Vector3(b.x, 2.0, b.z), Words.say("arcade.brute_down"), 1.0, Color("#ffcf5c"), 0.9)
		if b.hp <= 0.0 or b.z > 6.0: b.zone.queue_free(); game.clocked.erase(b.zone.material_override); _brutes.remove_at(i)

## someone in the crowd hurls fire at the place where the squad stands now
func _throw(at := Vector3.INF, k := 0) -> void:
	game.perf.mark("fireball")
	var h: Horde = game.horde
	var from := -1
	if at != Vector3.INF: _hurl(at, 0.0 if k == 0 else rng.randf_range(-2.6, 2.6) - game.squad.x); return
	for q in 12:
		if h.n == 0: return
		var i := rng.randi_range(0, h.n - 1)
		if h.pz[i] > -32.0 and h.pz[i] < -11.0: from = i; break
	if from < 0: return
	_hurl(Vector3(h.px[from], 1.4, h.pz[from]), game.squad.half * rng.randf_range(0.45, 0.75) * (1.0 if rng.randf() < 0.5 else -1.0))

func _hurl(from: Vector3, off: float) -> void:
	var s: Squad = game.squad
	var to := Vector3(clampf(s.x + off, -2.9, 2.9), 0.0, clampf(s.front + 0.8, -2.0, 0.6))
	_balls.push_back({"from": from, "to": to, "t": 0.0, "life": 1.8, "puff": 0.0})
	game.fx.quad(to + Vector3(0, 0.06, 0), 1.25, 1.8, 4, Color("#ff4a2c"))
	game.audio.play("throw", 1.0, -2.0); _warn("ball")

func _step_balls(dt: float) -> void:
	for i in range(_balls.size() - 1, -1, -1):
		var b: Dictionary = _balls[i]
		b.t += dt; b.puff -= dt
		var k: float = b.t / b.life
		var p: Vector3 = b.from.lerp(b.to, k) + Vector3(0, 5.0 * 4.0 * k * (1.0 - k), 0)
		if b.puff <= 0.0: b.puff = 0.035; game.fx.quad(p, 0.75, 0.22, 6, Color.WHITE)
		if k < 1.0: continue
		_balls.remove_at(i)
		bang(b.to.x, b.to.z, 1.3, 0.5, 1.3)
		var s: Squad = game.squad
		var hit: Array = []
		for u in s.n: if Vector2(s.ux[u] - b.to.x, s.uz[u] - b.to.z).length() < 0.95: hit.push_back(u)
		_struck("ball", hit, maxi(2, roundi(s.total() * 0.09)))

func _exit_tree() -> void:
	super(); game.horde.hide = 1.0; game.squad.ranks = _born; game.squad.least = 0.55

# ---- the waves

## a wave held brings a choice; so does the bar, whenever the gems have filled it, also in the middle of a fight
func after_wave() -> void:
	for g in _gems: _got(g)
	_gems.clear()
	if over != "": return
	coins += 8 + 2 * siege.wave
	if _have >= need(): _have -= need(); _filled += 1
	_ask()
var _filled := 0
func _ask() -> void:
	if open_.is_empty(): return                           # no gifts yet in the first two stages: the men simply come (Siege.followers)
	var o := _offers()
	_since = 0.0
	if o.size() > 1 or (o.size() == 1 and o[0] != "men"): view.choose(o); return
	_join()                                    # nothing left to strengthen: no question then

func _join(n := _more_men()) -> void:
	game.squad.add(n, 1.0 if rng.randf() < 0.5 else -1.0); game.squad.pop = 0.6; game.hud.grow(n); game._show_counts(); game.audio.play("join")

func _more_men() -> int: return siege.joiners()

## Ironhorn has reached the squad
func crushed(count: int) -> void:
	game.fx.shake(0.7); game.audio.play("boom", 0.7, 2.0)
	for k in count: _take_from_line("boss", game.squad.n - 1)

## a run is over, one way or the other: its coins are kept
func end(why: String) -> void:
	if over == "": Stages.earn(coins)
	super(why)

func won(p: Vector3) -> void:
	if game.horde.wrecks.fall("boss", p.x, p.z, 3.2, 0.2): linger = 1.2; game.fx.shake(0.5); game.audio.play("roar", 0.6, 3.0)
	else: for k in 7: bang(p.x + rng.randf_range(-1.8, 1.8), p.z + rng.randf_range(-1.2, 1.2), 2.4, 0.8, 0.7 + 0.1 * k)
	for i in game.horde.n: game.horde.damage(i, 9999.0)
	_booms.clear(); _balls.clear()
	over = "held"; if game.street.skywar: game.street.skywar.fall()
	if game.horde.strings: game.horde.strings.tear_all()
	fresh = score > best; coins += 40 + 10 * siege.stage
	Stages.earn(coins)
	if not Pilot.wanted():
		if fresh and Stages.visit == 0: _keep("best", id, score)
		if Stages.visit == 0: Countries.won(siege.stage)
	game.win()

# ---- choosing

static func partner(u: String) -> Array:             # [the other half, what they become]
	for f in FUSE:
		if FUSE[f].has(u): return [FUSE[f][1 - FUSE[f].find(u)], f]
	return ["", ""]
func held(u: String) -> bool: return up.get(u, 0) > 0
## what taking u changes, as the card shows it: [now, then], or one word
func change(u: String) -> Array:
	var n: int = up.get(u, 0)
	var rate := float(_base.get("rate", 3.4))
	match u:
		"pierce": return ["%d" % (1 + n), "%d DEEP" % (2 + n)]
		"bounce": return ["%d" % n, "%d LEAPS" % (n + 1)] if n > 0 else ["0", "1 LEAP"]
		"split": return ["1", "%d PARTS" % (3 + 2 * n)]
		"fire": return ["%d%%" % _heat(n), "%d%%/s" % _heat(n + 1)]
		"frost": return ["%.1f" % _chill(n), "%.1f SEC" % _chill(n + 1)]
		"boom": return ["%.1f" % _blast(n), "%.1f WIDE" % _blast(n + 1)]
		"bolt": return ["%d" % _strikes(n), "%d BOLTS" % _strikes(n + 1)]
		"fan": return ["%d" % (1 + 2 * n), "%d SHOTS" % (3 + 2 * n)]
		"men": return ["%d" % game.squad.total(), "%d MEN" % (game.squad.total() + _more_men())]
		"fast": return ["%.1f" % (rate * pow(FAST, n)), "%.1f/SEC" % (rate * pow(FAST, n + 1))]
		"heavy": return ["x%.1f" % pow(HEAVY, n), "x%.1f" % pow(HEAVY, n + 1)]
		"drum": return ["%d" % n, "%d DRUMS" % (n + 1)] if n > 0 else ["0", "1 DRUM"]
		"slug": return ["%d" % n, "%.1f SHELLS/S" % (1.0 / (1.35 - 0.3 * (n + 1)))] if n == 0 else ["%.1f" % (1.0 / (1.35 - 0.3 * n)), "%.1f/SEC" % (1.0 / (1.35 - 0.3 * (n + 1)))]
		"haunt": return ["%d%%" % (18 + 12 * n if n > 0 else 0), "%d%% RISE" % (30 + 12 * n)]
		"acid": return ["%d%%" % (10 + 8 * n if n > 0 else 0), "%d%% MELT" % (18 + 8 * n)]
		"mine": return ["%.1f" % (2.6 - 0.6 * n if n > 0 else 0.0), "ONE IN %.1f S" % (2.0 - 0.6 * n)]
		"saw": return ["%d" % n, "ONE IN %.1f S" % (3.6 - 1.0 * n)]
		"wall": return ["%d" % n, "%.1f SEC" % (3.1 + 0.5 * n)]
		"wind": return ["%d" % n, "ONE IN %.1f S" % (8.4 - 2.6 * n)]
		"laser": return ["%.2f" % (0.75 + 0.25 * n) if n > 0 else "0", "%.2f SEC" % (1.0 + 0.25 * n)]
		"sentry": return ["%d" % n, "2 GUNS" if n == 0 else "TWICE AS HARD"]
		"shield": return ["%d" % (2 + 2 * n if n > 0 else 0), "%d HITS" % (4 + 2 * n)]
		"pact": return ["x%.1f" % fury, "x%.1f" % (fury * 1.5)]
		"frenzy": return ["x%d" % rich, "x%d GEMS" % (rich + 1)]
		"bounty": return ["2 GIANTS"]
	return ["FUSION"]

func ripe(f: String) -> bool: return not has(f) and held(FUSE[f][0]) and held(FUSE[f][1])

func _offers() -> Array:
	var o: Array = []
	for f in FUSE: if o.is_empty() and ripe(f): o.push_back(f)
	if gift != "": var g := gift; gift = ""; return [g]
	var pool: Array = []
	for u in UPS:
		if up[u] >= UPS[u] or not (held(u) or kept.size() < ROOM) or not (open_.has(u) or u == "men"): continue
		var other: String = partner(u)[0]
		for k in (3 if held(u) or held(other) else 2): pool.push_back(u)         # a run leans towards what it has begun
	var risky := siege.stage >= Stages.SHOP_AT and picks >= 3 and rng.randf() < 0.33
	if o.is_empty() or not FUSE.has(o[0]): o.push_back("men")          # the question is always the same: more, or stronger?
	pool = pool.filter(func(v): return v != "men" or not o.has("men"))
	while o.size() < (2 if risky else 3) and not pool.is_empty():
		var u: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool = pool.filter(func(v): return v != u)
		o.push_back(u)
	var dare: Array = RISKS.filter(func(r): return int(risked.get(r, 0)) < 2 and (r != "pact" or game.squad.n > 1))
	if (risky or (o.is_empty() and siege.stage >= Stages.SHOP_AT)) and not dare.is_empty(): o.push_back(dare[rng.randi_range(0, dare.size() - 1)])
	return o

func take(u: String) -> void:
	if not busy: return
	picks += 1
	if "--talk" in OS.get_cmdline_user_args(): print("TAKE %.1f %s of %s" % [game.clock, u, view.offer])
	if FUSE.has(u):
		var at := mini(kept.find(FUSE[u][0]), kept.find(FUSE[u][1]))
		for half_ in FUSE[u]: kept.erase(half_)
		kept.insert(at, u); view.found(u); fury *= 1.25
		game._slow = 0.25; game.fx.shake(0.5); game.audio.play("double", 0.8, 3.0)
		for k in 3: game.fx.quad(Vector3(game.squad.x, 0.06 + 0.02 * k, 0.4), 6.0 + 4.0 * k, 0.5 + 0.2 * k, 2, Color("#ffcf5c"))
	if RISKS.has(u): risked[u] = int(risked.get(u, 0)) + 1
	if FUSE.has(u): pass
	elif u == "pact": fury *= 1.5; _take_from_line("pact", game.squad.n - 1)
	elif u == "frenzy": rage *= 1.15; rich += 1
	elif u == "bounty":
		for k in 2: _send(-34.0 - 3.0 * k, "big", 14.0)
		game.audio.play("roar", 1.1)
	else:
		up[u] += 1
		if u == "men": _join()
		if Extras.PAID.has(u): extras.buy(u, signf(game.squad.x))
		var f: String = partner(u)[1]
		if not kept.has(u) and not has(f): kept.push_back(u)
	_refit()
	busy = false; acted = true
	view.close()
	for i in game.squad.n: game.squad.glow[i] = 1.6
	game.squad.pop = 0.6
	game.fx.quad(Vector3(game.squad.x, 0.06, 0.4), 6.0, 0.5, 2, Color("#ffd27a"))
	game.audio.play("weapon")
	game.hud.banner(Words.say("arcade.up.%s.0" % u) + "!", Color("#ffcf5c") if not RISKS.has(u) else Color("#ff8a72"), 0.35 if not FUSE.has(u) else 0.8)

func draw() -> void:
	view.packed(allies.waiting, game.time); view.focus(look, allies); gauge.step()
	game.hud.bar.value = clampf(_have / need(), 0.0, 1.0) if not open_.is_empty() else (clampf((siege.wave - 1.0) / siege.last, 0.0, 1.0) if siege.wave > 0 else 0.0)      # no cards yet: how far the stage has come
	_gem_mesh.begin(); _coin_mesh.begin()
	for g in _gems:
		var a: float = game.time * 3.0 + g[3]
		var size: float = 0.26 + 0.05 * minf(4.0, g[2] - 1)
		if g[4]: _coin_mesh.put(g[0], 0.5 + 0.08 * sin(a * 1.7), g[1], size, 1.0, 0.0, a * 0.27, 0.0, 0.0, 0.0)
		else: _gem_mesh.put(g[0], 0.5 + 0.08 * sin(a * 1.7), g[1], size, cos(a), sin(a), a / TAU, 0.0, 0.0, 0.0)
		game.ground.put(g[0], 0.03, g[1], size * 1.6, 1.0, 0.0, 1.0, 0.0, 0.0, 0.5)
	_gem_mesh.finish(); _coin_mesh.finish()
	_brute_card.begin()
	var w: Wrecks = game.horde.wrecks
	for b in _brutes:
		game.ground.put(b.x, 0.03, b.z, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.7)
		var pace: float = {"charge": 11.0, "mark": 1.5}.get(b.state, 6.0)
		if b.torn > 0 and w.has("giant"): w.hurt("giant", b.x, b.z, 1.9, b.kick, 0.2, pace, b.torn, Horde.glowing(b.get("sear", 0.0))); continue
		_brute_card.put(b.x, 0.0, b.z, 1.9, 1.0, 0.0, 0.0, b.kick, 0.2, pace); _brute_card.maim(0.5 * b.torn); _brute_card.dye(Horde.glowing(b.get("sear", 0.0)))
	_brute_card.finish()
	_boss_card.begin()
	if not siege.boss.is_empty():
		var b: Dictionary = siege.boss
		var tall := 3.2 if game.world.has("creatures") else 2.75
		var pace := 1.4 if b.daze > 0.0 else (5.0 if b.angry else 3.6)
		if b.torn > 0 and w.has("boss"): w.hurt("boss", b.x, b.z, tall, b.kick, 0.2, pace, b.torn, Horde.glowing(b.get("sear", 0.0)))
		else: _boss_card.put(b.x, 0.0, b.z, tall, 1.0, 0.0, 0.0, b.kick, 0.2, pace); _boss_card.maim(0.5 * b.torn); _boss_card.dye(Horde.glowing(b.get("sear", 0.0)))
		var under: Array = game.world.get("boss_cards", {}).get("under", [0.3, 4.4])          # its shadow: how far before it, how large
		game.ground.put(b.x, 0.03, b.z + under[0], under[1], 1.0, 0.0, 0.0, 0.0, 0.0, 0.75)
	_boss_card.finish(); w.finish()

# ---- what the run was made of, and what it was short of

## the share of all damage each upgrade brought; those that only strengthen the rifles share what they added to them
## `whole`: faster, heavier and wider fire counted as what it is, the rifles; else each with what it adds to them
func shares(whole_ := false) -> Dictionary:
	var d: Dictionary = game.horde.dealt.duplicate()
	var all := 0.0
	for k in d: all += d[k]
	if all <= 0.0: return {}
	var by := {"fast": pow(FAST, up.fast), "heavy": pow(HEAVY, up.heavy), "fan": (1.0 + 2.0 * up.fan) * PART[up.fan], "men": 1.0 + 0.5 * up.men}
	var whole := 1.0
	for k in by: whole *= by[k]
	var gun: float = d.get("gun", 0.0)
	if whole > 1.0 and not whole_:
		d.gun = gun / whole
		for k in by: d[k] = float(d.get(k, 0.0)) + gun * (1.0 - 1.0 / whole) * log(by[k]) / log(whole)
	for k in d: d[k] /= all
	for f in FUSE:                 # a fusion stands for its two halves
		if has(f): d[f] = float(d.get(f, 0.0)) + float(d.get(FUSE[f][0], 0.0)) + float(d.get(FUSE[f][1], 0.0)); d.erase(FUSE[f][0]); d.erase(FUSE[f][1])
	return d

func _boss_name() -> String: return Words.say(game.world.words + ".boss").capitalize()

## what the next stage brings
func _next() -> String:
	var n: int = siege.stage + 1
	if Stages.FIRST.has(n): return Words.say("arcade.why.won_card", HoldView.say(Stages.FIRST[n], 0))
	if n == Stages.SHOP_AT: return Words.say("arcade.why.won_shop")
	if n > Countries.last(): return Words.say("arcade.why.won_all")
	return Words.say("arcade.why.won_land", Countries.of(n).name) if Countries.local(n) == 1 else Words.say("arcade.why.won_try", n)

## [what happened, what to try]: the one thing that would have helped most
func lesson() -> Array:
	if over == "held": return [Words.say("arcade.why.won", [_boss_name(), siege.stage]), _next()]
	var last: Dictionary = {}
	for e in siege.log_: if e.has("buy"): last = e
	if not last.is_empty() and last.wave == siege.wave and siege.plan.what == "swarm" and last.men - last.price < 10: return [Words.say("arcade.why.poor", last.men - last.price), Words.say("arcade.why.poor_try")]
	if siege.wave > siege.last and game.squad.rank == 1: return [Words.say("arcade.why.boss", _boss_name()), Words.say("arcade.why.boss_try")]
	var all := 0
	for k in lost: all += lost[k]
	var marked := int(lost.get("brute", 0)) + int(lost.get("ball", 0)) + int(lost.get("cinder", 0))
	if marked >= 2 and marked * 2 >= all: return [Words.say("arcade.why.marked", [marked, all]), Words.say("arcade.why.marked_try")]
	var missed := seen - caught - _gems.size()
	if not open_.is_empty() and missed > 0.4 * seen and missed > 20: return [Words.say("arcade.why.gems", missed), Words.say("arcade.why.gems_try", maxi(1, roundi(missed / (need() * 0.75))))]
	var fused := kept.filter(func(u): return FUSE.has(u)).size()
	if fused == 0 and siege.stage >= Stages.SHOP_AT:
		var near_ := ""
		for u in kept:
			if FUSE.has(partner(u)[1]) and (open_.has(partner(u)[0]) or partner(u)[0] == "men") and (near_ == "" or held(partner(u)[0])): near_ = u
		if near_ != "":
			var p := partner(near_)
			if held(p[0]): return [Words.say("arcade.why.almost", _n(p[1])), Words.say("arcade.why.almost_try", [_n(near_), _n(p[0])])]
			return [Words.say("arcade.why.none"), Words.say("arcade.why.none_try", [_n(near_), _n(p[0]), _n(p[1])])]
	if allies.passed > allies.opened: return [Words.say("arcade.why.crate"), Words.say("arcade.why.crate_try")]
	if game.squad.rank == 1: return [Words.say("arcade.why.crowd"), Words.say("arcade.why.rank_try")]
	if open_.size() < 3: return [Words.say("arcade.why.slow"), Words.say("arcade.why.men_try")]
	if open_.has("frost") and up.frost == 0 and up.men == 0: return [Words.say("arcade.why.slow"), Words.say("arcade.why.slow_try")]
	return [Words.say("arcade.why.crowd"), Words.say("arcade.why.crowd_try", _n(_weakest()))]
func _tell() -> void:
	game.hud.wave.text = Words.say("arcade.stage", siege.stage if siege else 1); _line.text = ""
	if siege and siege.wave > 0 and siege.wave <= siege.last and siege.boss.is_empty(): _line.text = Words.say("arcade.wave", [siege.wave, siege.last])
	if view: view.coins(coins)
static func _n(u: String) -> String: return Words.say("arcade.up.%s.0" % u)

func _weakest() -> String:
	var s := shares()
	var low := ""
	for u in kept:
		if u in ["frost", "men"]: continue
		if low == "" or float(s.get(u, 0.0)) < float(s.get(low, 0.0)): low = u
	return low if low != "" else "fire"

func near() -> String: return Words.say("arcade.held", shown(best - score)) if best > score and best - score < 150 else ""
func rows() -> Array: return [["arcade.kills", str(game.kills)], ["arcade.picked", str(picks)]]
func story() -> Dictionary:
	var s := shares()
	for k in s: s[k] = snappedf(s[k], 0.01)
	return {"kept": kept, "lost": lost, "seen": seen, "caught": caught, "shares": s, "why": lesson()[0], "picks": picks, "spent": spent, "wave": siege.wave, "bought": siege.bought, "coins": coins, "stage": siege.stage, "opened": allies.opened, "passed": allies.passed, "log": siege.log_, "rank": game.squad.rank, "men": game.squad.total()}

# ---- the test pilot. --pick= random | fuse | wide | a,b,c (what it wants, in this order)
var _think := 0.0
var _pickt := 0.0
var _goal := 0.0
var _said := 0.0
var _wish: PackedStringArray = []
func auto(dt: float) -> void:
	if busy:
		_pickt += 0.05
		if _pickt > (0.4 if game.pilot.shots_dir == "" else 1.4): _pickt = 0.0; take(_pick(view.offer))
		return
	if "--talk" in OS.get_cmdline_user_args() and game.clock > _said + 10.0: _said = game.clock; print("HOLD %.0f men %d there %d gems %d/%d kept %s lost %s" % [game.clock, game.squad.total(), game.horde.n, caught, seen, kept, lost])
	var h: Horde = game.horde
	var s: Squad = game.squad
	var k: float = game.pilot.skill
	_think -= dt
	if _think <= 0.0:
		_think = 0.16 / k
		var top := -1e9
		for c in 13:
			var x: float = lerpf(-s.limit(), s.limit(), c / 12.0)
			var v := -0.25 * absf(x - s.x) + rng.randf_range(0.0, 1.2 / k)
			for i in h.n:
				if h.pz[i] > -24.0 and absf(h.px[i] - x) < s.half + 0.25: v += exp((h.pz[i] + 6.0) / 4.0) * (3.0 if h.size[i] > 1.5 else 1.0)
			for g in _gems: if g[1] > -7.0 and absf(g[0] - x) < s.half + REACH: v += 0.6 * minf(k * k, 1.2) * g[2] * exp((g[1]) / 5.0)
			for b in _brutes:
				if k < 1.0 and fmod(b.z * 7.3 + b.hp, 1.0) > k and b.state == "come": b["blind"] = true
				if b.has("blind"): continue
				if b.state == "charge" or (b.state == "mark" and b.t > 0.35 / k):
					if absf(b.lane - x) < s.half + 0.9: v -= 260.0 * minf(1.0, k * k)
				elif absf(b.x - x) < 1.0: v += 2.0
			v += k * allies.worth(x)
			for a in allies.crates: if a.z > -29.0 and absf(a.x - x) < 0.5 + s.half * 0.4: v += _greed(a, h) * (1.0 + 1.2 * (1.0 - a.hp / a.max))
			if cinders and cinders.burning() and cinders.it.t > 0.4 / k and cinders.at(x) and fmod(absf(cinders.it.x) * 53.3, 1.0) < k: v -= 120.0 * minf(1.0, k * k)
			for b in _balls:
				if fmod(absf(b.to.x) * 37.7, 1.0) > k: continue         # a weak hand misses some of them altogether
				if b.t > 0.35 / k and absf(b.to.x - x) < s.half + 0.85: v -= 200.0 * minf(1.0, k * k)
			if v > top: top = v; _goal = x
	var w := siege.wish()
	if w < 90.0: _goal = w
	s.want_x = move_toward(s.want_x, _goal, dt * 8.0 * maxf(k, 0.5))

## --barrel=always | never | smart: how much a barrel is worth to the pilot
func _greed(a: Dictionary, h: Horde) -> float:
	var how := siege._word("barrel", "smart")
	if how == "always": return 40.0
	if how == "never": return 0.0
	var close := 0
	for i in h.n: if h.pz[i] > -9.0: close += (4 if h.size[i] > 1.5 else 1)
	return clampf(9.0 - 1.1 * close, 0.0, 9.0) * (1.0 if a.kind in ["tank", "golem"] else 1.5)

func _pick(o: Array) -> String:
	if _wish.is_empty():
		_wish = ["random"]
		for a in OS.get_cmdline_user_args(): if a.begins_with("--pick="): _wish = a.trim_prefix("--pick=").split(",")
	if _wish[0] == "wave":               # by the wave that comes next, as it stands above the cards
		var good := o.duplicate(); good.sort_custom(func(a, b): return siege.likes(a) > siege.likes(b)); return good[0]
	if _wish[0] == "men" or _wish[0] == "strong":
		var some := o.filter(func(u): return (u == "men") == (_wish[0] == "men")); return some[rng.randi_range(0, some.size() - 1)] if not some.is_empty() else o[0]
	if _wish[0] == "random": return o[rng.randi_range(0, o.size() - 1)]
	var top := -99.0
	var it: String = o[0]
	for u in o:
		var v := rng.randf()
		if _wish[0] == "fuse":
			var p := partner(u)
			v += 10.0 if FUSE.has(u) else (6.0 if held(p[0]) and not has(p[1]) else (3.0 if held(u) else (2.0 if u in ["men", "heavy", "fast"] else 0.0)))
			if RISKS.has(u): v = 2.5 if u != "pact" or game.squad.n > 3 else -1.0
		elif _wish[0] == "wide": v += 0.0 if held(u) or FUSE.has(u) else 5.0
		else: v += 20.0 - _wish.find(u) if _wish.has(u) else (15.0 if FUSE.has(u) else 0.0)
		if v > top: top = v; it = u
	return it
