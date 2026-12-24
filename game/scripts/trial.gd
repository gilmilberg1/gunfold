class_name Trial
extends Node3D
## The rules of the test level (levels/bridge_trial.json). They apply only to a level that carries "trial": true.
##
## - The middle of the squad decides which special target takes the volley: the loading gate or the fuel truck of
##   that side. The shots really converge on it and really stop there, so fire spent on the gate never also hits the
##   truck or the wave. With no special target on that side the guns fire straight ahead, as in every other level.
## - Everything is placed by metres of road, never by the clock: a slow phone slows the whole meeting, not half of it.
## - Losses come only from bodies that meet: a wave that is still alive, or the armoured enemy's charge.

const HOLD := -14.5            # where the armoured enemy stops the march
const LANE := 1.62             # middle of either half of the road

var game
var on := false
var trucks: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var wrecks: Array = []         # burnt trucks, still riding along with the road: [node, z, fire seed]
var parts: Array = []          # pieces in the air: [node, material, position, speed, turn]
var brute := {}
var wall := {}
var holding := false           # the road stands still while the armoured enemy blocks it
var done := false
var stats := {}
var chosen := 0                # half of the road the squad's middle is on: -1 or 1
var target := {}               # what the guns converge on in this frame
var _ids := 0
var _plate := 1.0
var _card: CrowdMesh
var _zone: Shader
var _lane: MeshInstance3D
var _lane_mat: ShaderMaterial

func setup(g) -> void:
	game = g
	_zone = load("res://shaders/zone.gdshader")
	_lane_mat = ShaderMaterial.new(); _lane_mat.shader = _zone; _lane_mat.render_priority = -2
	_lane_mat.set_shader_parameter("kind", 1.0); game.follow_time(_lane_mat)
	_lane = _flat(Vector2(3.1, 19.0), _lane_mat); add_child(_lane); _lane.hide()

func _flat(size: Vector2, m: Material) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size; q.orientation = PlaneMesh.FACE_Y
	var i := MeshInstance3D.new(); i.mesh = q; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

func clear() -> void:
	for t in trucks: t.node.queue_free(); game.clocked.erase(t.ring)
	for w in wrecks: w[0].queue_free()
	for p in parts: p[0].queue_free()
	trucks.clear(); waves.clear(); wrecks.clear(); parts.clear()
	if not wall.is_empty(): wall.node.queue_free()
	wall = {}; brute = {}; holding = false; done = false; target = {}
	_lane.hide()
	if _card: _card.begin(); _card.finish()
	on = bool(game.level.get("trial", false))
	stats = {"gate": 0, "of": 0, "caught": 0, "wave": 0, "lost": 0, "after": 0, "blast_at": -1.0, "cycles": 0, "fight": 0.0}

## A wave has to pass its meeting point when the squad is `meet` metres short of it. Both ends move at known speeds,
## so the moment it enters the scene follows from the road alone. Returns the same entry, moved to that moment.
func planned(e: Dictionary) -> Dictionary:
	if not e.has("wave"): return e
	var w: Dictionary = e.wave
	var ahead: float = game.SEE - 4.0
	var early: float = (ahead - float(w.meet)) / (float(game.level.pace) + float(w.speed))
	var moved := e.duplicate()
	moved["meet_at"] = float(e.at)
	moved["at"] = float(e.at) - float(w.meet) - float(game.level.pace) * early + game.SEE
	return moved

## puts one entry of the level on the road; true when it was one of this script's own kinds
func place(e: Dictionary, z: float) -> bool:
	if e.has("solo"): _gate(e.solo, 0.0, 1.62, z, 0, e)
	elif e.has("pair"):
		for k in 2: _gate(e.pair[k], -LANE if k == 0 else LANE, 1.56, z, -1 if k == 0 else 1, e)
	elif e.has("truck"): _park(e.truck, z)
	elif e.has("wave"): _charge(e, z)
	elif e.has("brute"): _bring(e.brute, z)
	else: return false
	return true

func _gate(g: Dictionary, x: float, w: float, z: float, side: int, e: Dictionary) -> void:
	var most := int(g.get("most", g.get("n", 0)))
	var it: Dictionary = game.gates.gate(int(g.get("n", 0)), 0.0, x, w, z)
	it.most = most; it["side"] = side; it["loads"] = most > int(g.get("n", 0)); it["unit"] = float(g.get("unit", 1.0))
	it["central"] = e.has("central"); it["pair"] = side != 0; it["rule"] = true
	if g.has("gift"): it["gift"] = g.gift
	game.gates.dress(it)

## Strength is measured against the level's typical squad, and only by its square root: a bigger squad loads and breaks
## things faster, but not so much faster that the choice disappears.
func scaled(amount: float) -> float:
	return amount * sqrt(maxf(0.2, game.squad.power() / float(game.level.typical)))

# ---- fuel trucks and waves

func _park(t: Dictionary, z: float) -> void:
	var node := Node3D.new()
	node.position = Vector3(t.x, 0, z)
	add_child(node)
	var sheet: ShaderMaterial = game.props._sheet(0.9, -2)
	node.add_child(game.props._picture(game.world.trial.truck, sheet))
	var ring := ShaderMaterial.new(); ring.shader = _zone; ring.render_priority = -3; game.follow_time(ring)
	ring.set_shader_parameter("radius", float(t.r))
	var disc := _flat(Vector2(t.r, t.r) * 2.1, ring); disc.position.y = 0.04; node.add_child(disc)
	var gauge := ShaderMaterial.new(); gauge.shader = load("res://shaders/gauge.gdshader"); gauge.render_priority = 3
	var q := QuadMesh.new(); q.size = Vector2(1.9, 0.72)
	var plate := MeshInstance3D.new(); plate.mesh = q; plate.material_override = gauge; plate.position = Vector3(0, 5.0, 0.2); node.add_child(plate)
	trucks.push_back({"node": node, "sheet": sheet, "ring": ring, "gauge": gauge, "plate": plate, "x": float(t.x), "z": z, "r": float(t.r), "side": 0 if absf(float(t.x)) < 1.2 else int(signf(float(t.x))), "need": float(t.hp), "hp": 0.0, "max": 0.0, "flash": 0.0, "central": t.has("central")})

func _charge(e: Dictionary, z: float) -> void:
	var w: Dictionary = e.wave
	_ids += 1
	var late: float = maxf(0.0, z + game.SEE)                      # metres walked past the exact moment, made up here
	var middle: float = -(game.SEE - 4.0) + late * (1.0 + float(w.speed) / float(game.level.pace))
	var h: Horde = game.horde
	var count := int(w.count)
	for i in count:
		var seat := fmod(i * 0.618034, 1.0) * 2.0 - 1.0
		var first := h.n
		h.spawn("small", float(w.x) + seat * float(w.half), middle + (float(i) / count - 0.5) * float(w.long), float(w.hp))
		if h.n == first: break
		h.tag[first] = _ids; h.speed[first] = float(w.speed)
		h.from_x[first] = h.home[first]
		h.to_x[first] = lerpf(float(w.to[0]), float(w.to[1]), fmod(i * 0.754877, 1.0)) if w.has("to") else h.home[first]
	waves.push_back({"id": _ids, "road": float(e.meet_at), "count": count, "central": w.has("central")})
	if w.has("central"): stats.wave = count

func _step_waves() -> void:
	var h: Horde = game.horde
	for w in waves:
		var turn: float = game.walked - w.road          # where the meeting point is now
		for j in h.n:
			if h.tag[j] == w.id:                        # past the truck the pack swings across the road
				h.home[j] = lerpf(h.from_x[j], h.to_x[j], smoothstep(-2.5, 3.0, h.pz[j] - turn))

func _inside(t: Dictionary) -> int:
	var h: Horde = game.horde
	var k := 0
	for j in h.n:
		if h.hp[j] > 0.0 and Vector2(h.px[j] - t.x, h.pz[j] - t.z).length() < t.r: k += 1
	return k

func _explode(t: Dictionary) -> void:
	var h: Horde = game.horde
	var caught := 0
	for j in h.n:
		if h.hp[j] > 0.0 and Vector2(h.px[j] - t.x, h.pz[j] - t.z).length() < t.r:
			caught += 1
			h.damage(j, 1e9)
	_wreck(t)
	if t.central: stats.caught = caught; stats.blast_at = game.walked
	var p := Vector3(t.x, 1.0, t.z)
	for k in 7:
		var a := k * 0.9
		game.fx.quad(p + Vector3(cos(a) * 1.2, 0.5 + 0.35 * (k % 3), sin(a) * 1.0), 2.6, 0.42, 0, Color("#ff9a2e"))
	for k in 6: game.fx.quad(p + Vector3((k - 2.5) * 0.7, 1.0 + 0.4 * (k % 2), 0.4), 3.4, 1.3, 5, Color("#4a4039"))
	for k in 3: game.fx.burst(p + Vector3((k - 1) * 0.8, 0.6, 0.0), 3.0, 0.0, 0.8)
	game.fx.quad(Vector3(t.x, 0.07, t.z), t.r * 1.1, 0.5, 2, Color("#ffb04a"))
	game.fx.shake(0.85)
	game.audio.play("boom", 0.7, 5.0); game.audio.play("splat", 0.55, 0.0)
	game.hush(0.9)                                      # a short breath after the big one
	Input.vibrate_handheld(90)

## what is left of the truck stays on the road, and five pieces of it go up
func _wreck(t: Dictionary) -> void:
	var node := Node3D.new(); node.position = Vector3(t.x, 0, t.z); add_child(node)
	var m: ShaderMaterial = game.props._sheet(0.9, -2)
	node.add_child(game.props._picture(game.world.trial.burnt, m))
	wrecks.push_back([node, t.z, game.rng.randf()])
	for k in 5:
		var pm: ShaderMaterial = game.props._sheet(0.6, 1)
		var p: MeshInstance3D = game.props._picture([game.world.trial.parts, 1.0, 1.0], pm, Rect2(k * 0.2, 0, 0.2, 1))
		p.position = Vector3(t.x, 1.4, t.z); add_child(p)
		parts.push_back([p, pm, p.position, Vector3((k - 2) * 2.1 + game.rng.randf_range(-0.6, 0.6), game.rng.randf_range(6.5, 10.0), game.rng.randf_range(-2.0, 4.0)), game.rng.randf_range(-9.0, 9.0)])

func _step_wrecks(dt: float, moved: float) -> void:
	for i in range(wrecks.size() - 1, -1, -1):
		var w: Array = wrecks[i]
		w[1] += moved; w[0].position.z = w[1]
		# the blast throws the wreck against the railing, so the way through the gate is clear
		w[0].position.x = lerpf(w[0].position.x, -3.5, 1.0 - exp(-dt * 7.0))
		game.ground.put(w[0].position.x + 0.2, 0.025, w[1] - 0.6, 3.4, 1.0, 0.0, 1.0, 0.0, 0.0, 0.7)
		if game.street.fires: game.street.extra.push_back([w[0].position.x - 0.2, w[1] - 0.4, 1.7, w[2]])
		if w[1] > 7.0: w[0].queue_free(); wrecks.remove_at(i)
	for i in range(parts.size() - 1, -1, -1):
		var p: Array = parts[i]
		p[3].y -= 17.0 * dt
		p[2] += p[3] * dt + Vector3(0, 0, moved)
		p[0].position = p[2]; p[1].set_shader_parameter("spin", p[4] * p[2].y)
		if p[2].y < 0.2: game.fx.quad(p[2], 1.2, 0.5, 5, Color("#7a6a5a")); p[0].queue_free(); parts.remove_at(i)

# ---- what the guns do

func aim() -> Dictionary:
	target = {}
	if not on: return target
	chosen = 1 if game.squad.x > 0.0 else -1
	var front: float = game.squad.front
	var best := 1e9
	for t in trucks:
		if (t.side == 0 or t.side == chosen) and t.z > game.shots.reach and t.z < front - 0.6 and front - t.z < best:
			best = front - t.z; target = {"x": t.x, "z": t.z + 0.9, "w": 0.85}
	for g in game.gates.items:
		if g.get("loads", false) and not g.used and (g.side == 0 or g.side == chosen) and g.z > game.shots.reach and g.z < front - 0.6 and front - g.z < best:
			best = front - g.z; target = {"x": g.x, "z": g.z, "w": g.w * 0.8}
	if not brute.is_empty() and brute.hp > 0.0 and absf(game.squad.x - brute.x) < 1.7 and front - brute.z < best and brute.z > game.shots.reach:
		target = {"x": brute.x, "z": brute.z + 0.8, "w": 0.8}
	return target

## a shot moved from z0 to z1 at x; true when something of this level stopped it
func shot(x: float, z0: float, z1: float, damage: float) -> bool:
	for i in range(trucks.size() - 1, -1, -1):
		var t: Dictionary = trucks[i]
		if absf(x - t.x) < 1.05 and z1 <= t.z + 1.0 and z0 >= t.z - 0.6:
			if t.max <= 0.0: t.max = scaled(t.need); t.hp = t.max
			t.hp -= damage; t.flash = 1.0
			game.audio.play("clank", 1.1, -9.0)
			if t.hp <= 0.0:
				trucks.remove_at(i)
				_explode(t)
				game.clocked.erase(t.ring); t.node.queue_free()
			return true
	if not brute.is_empty() and brute.hp > 0.0 and absf(x - brute.x) < 1.15 and z1 <= brute.z + 0.8 and z0 >= brute.z - 1.0:
		if brute.state == "wait": return true             # still far off: the shots only ring on his armour
		var open: bool = brute.state == "stuck"
		var share: float = 1.0 if open else (float(brute.info.cannon) if game.squad.weapon.has("breaks") else float(brute.info.armour))
		brute.hp -= damage * share
		brute.hit = minf(1.0, brute.hit + (0.35 if open else 0.12))
		if game.time > brute.sound: brute.sound = game.time + 0.09; game.audio.play("squish" if open else "clank", 0.7 if open else 1.3, -7.0)
		if brute.hp <= 0.0: _fall()
		return true
	return false

## called as the squad crosses, before the newcomers are added
func passed(it: Dictionary) -> void:
	if it.get("central", false): stats.gate = it.n; stats.of = maxi(int(stats.of), 28); stats.after = game.squad.total() + it.n

# ---- the armoured enemy

func _bring(info: Dictionary, z: float) -> void:
	if not _card: _card = Cards.make(game, self, game.world.trial.brute, 1, -2)
	brute = {"info": info, "x": 0.0, "z": z, "hp": 1.0, "max": 1.0, "hit": 0.0, "state": "wait", "t": 0.0, "lane": 0.0, "sound": 0.0, "told": false, "struck": false}
	var node := Node3D.new(); add_child(node)
	var m: ShaderMaterial = game.props._sheet(0.0, -3)
	node.add_child(game.props._picture(game.world.trial.wall, m)); node.position = Vector3(0, 0, z - 7.0)
	wall = {"node": node, "z": z - 7.0}

func _step_brute(dt: float, moved: float) -> void:
	var b := brute
	wall.z += moved; wall.node.position.z = wall.z
	b.hit = maxf(0.0, b.hit - dt * 5.0)
	if b.hp <= 0.0: return
	b.t += dt
	if holding: stats.fight += dt
	match b.state:
		"wait":
			b.z += moved
			if b.z >= HOLD:
				holding = true; b.state = "back"; b.t = 0.0
				# health in seconds of this squad's plain rifle fire on the weak spot, so that both choices stay winnable
				var plain: float = game.squad.total() * float(game.squad.me.rate) * float(game.squad.me.damage) * 7.0
				b.max = plain * float(b.info.seconds); b.hp = b.max
				game.hud.boss_name.text = Words.say(game.world.words + ".brute"); game.hud.boss_box.show(); game.hud.boss_bar.value = 1.0
				game.audio.play("roar", 1.1); game.fx.shake(0.4)
		"back":              # returns to his post
			b.z = move_toward(b.z, HOLD, dt * 11.0); b.x = move_toward(b.x, 0.0, dt * 3.0)
			if b.t > float(b.info.rest) and is_equal_approx(b.z, HOLD):
				b.state = "mark"; b.t = 0.0; b.lane = LANE * (1.0 if game.squad.x > 0.0 else -1.0); b.struck = false
				game.audio.play("throw", 0.7, 2.0)
				_lane.position = Vector3(b.lane, 0.05, HOLD + 9.0); _lane.show()
		"mark":              # the half of the road he is about to take is lit up
			b.x = move_toward(b.x, b.lane, dt * 4.0)
			_lane_mat.set_shader_parameter("fill", clampf(b.t / float(b.info.mark), 0.0, 1.0))
			if b.t >= float(b.info.mark): b.state = "charge"; b.t = 0.0; stats.cycles += 1; game.audio.play("roar", 1.25)
		"charge":
			b.x = b.lane; b.z += dt * 27.0
			if not b.struck and b.z > game.squad.front + 0.4: b.struck = true; _trample()
			if b.z >= -0.6 + game.squad.front * 0.4:
				b.state = "stuck"; b.t = 0.0; _lane.hide(); game.fx.shake(0.6); game.audio.play("splat", 0.7)
				for k in 3: game.fx.quad(Vector3(b.x + (k - 1) * 0.9, 0.5, b.z + 0.4), 2.4, 0.7, 5, Color("#8d7c6b"))
				if not b.told: b.told = true; game.hud.banner(Words.say(game.world.words + ".weak"), Color("#ffb347"), 0.6)
		"stuck":             # winded, and open to every kind of shot
			b.z = move_toward(b.z, -6.5, dt * 14.0)
			if b.t >= float(b.info.open): b.state = "back"; b.t = 0.0
	game.hud.boss_bar.value = clampf(b.hp / b.max, 0.0, 1.0)

## only those who stand in his way when he comes through
func _trample() -> void:
	var s: Squad = game.squad
	var under := 0
	for i in s.n:
		if absf(s.ux[i] - brute.x) < 1.25: under += 1
	var down := mini(roundi(float(under) / maxf(1.0, s.n) * s.total() * 0.6), s.total())
	for k in down:
		if game.state != "play": break
		game._lose_robot(clampi(game.rng.randi_range(0, s.n - 1), 0, maxi(0, s.n - 1)))

func _fall() -> void:
	var p := Vector3(brute.x, 1.6, brute.z)
	brute.hp = 0.0; holding = false; done = true
	_lane.hide(); game.hud.boss_box.hide()
	for k in 7: game.fx.quad(p + Vector3((k - 3) * 0.5, 0.3 * (k % 3), 0.6), 3.2, 1.1, 5, Color("#8b7a6a"))
	for k in 4: game.fx.burst(p + Vector3((k - 1.5) * 0.7, 0.0, 0.3), 2.8, 0.0, 0.8)
	game.fx.quad(p, 3.4, 0.4, 0, Color("#ffb04a"))
	for k in 6: game.fx.quad(Vector3((k - 2.5) * 1.2, 0.8, wall.z + 0.6), 3.0, 1.2, 5, Color("#7e7467"))
	for k in 4: game.fx.burst(Vector3((k - 1.5) * 1.5, 0.8, wall.z + 0.5), 3.0, 0.0, 0.8)
	wall.node.hide()
	game.audio.play("boom", 0.8, 3.0); game.audio.play("clank", 0.6, 2.0)
	game.fx.shake(1.0); game.hush(0.8)
	game.end_after(14.0)
	brute = {}

# ---- every frame

func step(dt: float, moved: float) -> void:
	if not on: return
	_step_waves()
	_step_wrecks(dt, moved)
	for i in range(trucks.size() - 1, -1, -1):
		var t: Dictionary = trucks[i]
		t.z += moved; t.node.position.z = t.z
		t.flash = maxf(0.0, t.flash - dt * 9.0)
		t.sheet.set_shader_parameter("flash", t.flash * 0.4)
		for k in 3: game.ground.put(t.x + 0.3, 0.025, t.z - 0.2 - k * 1.1, 3.3, 1.0, 0.0, 1.0, 0.0, 0.0, 0.5)
		t.gauge.set_shader_parameter("left", 3.0 if t.max <= 0.0 else ceilf(3.0 * t.hp / t.max))
		var seen := clampf((t.z + 52.0) / 5.0, 0.0, 1.0)
		t.gauge.set_shader_parameter("seen", seen)
		t.ring.set_shader_parameter("heat", clampf(_inside(t) / 14.0, 0.0, 1.0)); t.ring.set_shader_parameter("seen", seen)
		if t.z > 7.0:
			trucks.remove_at(i); game.clocked.erase(t.ring); t.node.queue_free()
	if not brute.is_empty() and not wall.is_empty(): _step_brute(dt, moved)
	elif not wall.is_empty(): wall.z += moved

func draw() -> void:
	if not _card: return
	_card.begin()
	var plate := 0.0 if brute.is_empty() or brute.state == "stuck" else 1.0
	_plate = move_toward(_plate, plate, 0.12)
	_card.material_override.set_shader_parameter("core", lerpf(1.6 + 0.5 * sin(game.time * 16.0), 0.35, _plate))
	if on and not brute.is_empty() and brute.hp > 0.0:
		var b := brute
		var size: float = b.info.size
		_card.put(b.x, 0.0, b.z, size, 1.0, 0.0, 0.0, b.hit * 0.4, 0.2, {"charge": 11.0, "mark": 1.5, "wait": 0.6, "stuck": 1.2}.get(b.state, 4.0))
		game.ground.put(b.x, 0.03, b.z, size * 1.35, 1.0, 0.0, 0.0, 0.0, 0.0, 0.7)
		if b.state == "stuck" and fmod(game.time, 0.1) < 0.034: game.fx.quad(Vector3(b.x, size * 0.90, b.z + 1.0), 2.4, 0.22, 3, Color("#ff9a2a"))
	_card.finish()

## the lines for the end screen: what this run did, so that the next one has something to beat
func story() -> Array:
	var o := [["survivors", str(game.squad.total())]]
	if stats.after > 0:
		o.push_back(["gate_taken", Words.say("of", [stats.gate, stats.of])])
	if stats.wave > 0 and (stats.after > 0 or stats.blast_at >= 0.0):
		o.push_back(["caught", Words.say("of", [stats.caught, stats.wave])])
	o.push_back(["lost_men", str(stats.lost)])
	return o
