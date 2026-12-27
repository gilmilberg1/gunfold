class_name HoldAllies
extends Node3D
## Barrels that come down the bridge with a tank or a gunship on them. Shooting one open costs fire that the aliens would have got. What was on it
## then waits until there is a crowd worth it, and has its entrance:
##   the tank      rolls in beside the squad, fires a few shells and drives right through them, while the squad goes on firing
##   the air strike   the squad holds its fire, all eyes are on the gunship, and it leaves nobody standing on the bridge; the boss loses a third
## The missiles of earlier versions are kept, but nothing brings them: MISSILES.

const MISSILES := false          # they may come back in the fifth country
const WHAT := {"tank": ["res://worlds/storm/prize/tank.png", 2.9, 3.39, 0.46], "heli": ["res://worlds/storm/prize/heli.png", 3.4, 3.87, 0.18],
	"rocket": ["res://worlds/storm/prize/missile_top.png", 0.72, 3.62, 0.47], "flying": ["res://worlds/storm/prize/missile.png", 1.0, 4.79, 0.0]}
## the plane and its bomb: everything that hangs on how it looks (tools/plane.py cuts another one in the same way). Three poses side by side, level, leaning left,
## leaning right; where its two exhausts are in each; how large it flies
const PLANE := {"sheet": "res://worlds/storm/prize/plane.png", "bomb": "res://worlds/storm/prize/bomb.png", "wide": 5.1,
	"fire": [[Vector2(0.435, 0.765), Vector2(0.562, 0.765)], [Vector2(0.663, 0.675), Vector2(0.545, 0.732)], [Vector2(0.336, 0.678), Vector2(0.452, 0.736)]]}
const HUB := Vector2(0.501, 0.07)          # where on his picture of the gunship its blades turn, where its pods and its guns are
const PODS := [Vector2(0.056, 0.40), Vector2(0.939, 0.40)]
const GUNS := [Vector2(0.193, 0.44), Vector2(0.807, 0.44)]
const DRUM := ["res://worlds/storm/prize/barrels.png", 2.77, 2.77, 0.457]          # gil's barrel, twelve pictures: six standing, ever more hurt, and six of its bursting
const LID := 2.06
const GOLEM := "res://worlds/prague/golem.png"          # four by two pictures: three of a run, fists up, smash, sweep, standing
const STAY := {"tank": 4.4, "golem": 4.8, "heli": 5.0, "plane": 4.0, "rocket": -3.0}
const AIM_R := 3.9
const LOCK := 1.35               # until then the mark follows, sideways the squad and lengthwise the nearest crowd ahead of it; after that it is on its way
const FALL := 0.45
const SALVO := 4                 # missiles in one purchase, one after the other
var hold
var game
var crates: Array = []          # {x, z, hp, max, kind, node, sheets, label, flash}
var friends: Array = []         # {kind, x, z, y, t, node, gun, state, sheet}
var _trial: Node3D
var opened := 0
var passed := 0
var waiting: Array = []          # opened, and not here yet: [kind, side, seconds]
var stock := 0                   # missiles that stand stock and wait for somebody worth it
var _from := 2.2
var _gap := 0.0

func setup(h) -> void:
	hold = h; game = h.game
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/tracer.gdshader"); m.render_priority = 2
	_rounds = CrowdMesh.make(self, QuadMesh.new(), m, 24)
	if game.street.fires: _pyres = CrowdMesh.make(self, QuadMesh.new(), game.street.fires.material_override, 20)          # the same fire that burns along the bridge

## a barrel as he painted it; `how` tells which of the twelve pictures is shown
static func drum(g, m: ShaderMaterial, how := 0) -> MeshInstance3D: return g.props._picture(DRUM, m, _drum_part(how))
static func _drum_part(how: int) -> Rect2: return Rect2((how % 4) / 4.0, (how / 4) / 3.0, 0.25, 1.0 / 3.0)
static func show_drum(m: ShaderMaterial, how: int) -> void: var r := _drum_part(how); m.set_shader_parameter("part", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
## how hurt it looks with this much of it left
static func worn(left: float) -> int: return clampi(int((1.0 - left) * 6.0), 0, 5)

var _wrecks: Array = []          # barrels that are bursting: [node, sheet, seconds, x, z]
func burst(x: float, z: float, size: float) -> void:
	var node := Node3D.new(); add_child(node); node.position = Vector3(x, 0, z)
	var m: ShaderMaterial = game.props._sheet(0.5, -3); var p := drum(game, m, 6); p.scale = Vector3.ONE * size; node.add_child(p)
	_wrecks.push_back([node, m, 0.0, x, z])
	game.fx.quad(Vector3(x, 1.2 * size, z + 0.5), 2.4 * size, 0.16, 3, Color("#ffb45a"))

func _step_wrecks(dt: float) -> void:
	for i in range(_wrecks.size() - 1, -1, -1):
		var w: Array = _wrecks[i]; var was: float = w[2]; w[2] += dt
		show_drum(w[1], mini(11, 6 + int(w[2] / 0.065)))
		if was < 0.13 and w[2] >= 0.13:
			game.fx.quad(Vector3(w[3], 0.07, w[4]), 2.3, 0.4, 2, Color("#ffd27a")); game.fx.quad(Vector3(w[3], 0.9, w[4] - 0.3), 1.5, 0.5, 6, Color.WHITE)
			for q in 3: game.fx.quad(Vector3(w[3] + (q - 1) * 0.9, 0.62, w[4] + 0.7), 0.9, 0.7, 5, Color("#a39a8c"))
		w[1].set_shader_parameter("fade", clampf((w[2] - 1.0) * 2.5, 0.0, 1.0))
		if w[2] > 1.4: w[0].queue_free(); _wrecks.remove_at(i)

var _rounds: CrowdMesh           # what the gunship's guns fire

func warm(on: bool) -> void:
	if _trial: _trial.queue_free(); _trial = null
	if not on: return
	_trial = Node3D.new(); add_child(_trial); _trial.position = Vector3(0, 0, -14)
	for k in WHAT.keys() + ["plane", "bomb"]:
		var v := _body(k, _trial, 0.5, 0.0, 1)
		if v.size() > 2: game.clocked.erase(v[2])
	_trial.add_child(drum(game, game.props._sheet(0.9, -2)))
	_rounds.begin(); _rounds.put(0, -20, 0, 0.01, 1, 0, 0, 0, 0, 0); _rounds.finish()
	_trial.add_child(_badge("0123456789"))
	var m := ShaderMaterial.new(); m.shader = Steel.shader("over"); m.render_priority = 3
	var q := QuadMesh.new(); q.size = Vector2(3, 3); q.orientation = PlaneMesh.FACE_Y
	var mark := MeshInstance3D.new(); mark.mesh = q; mark.material_override = m; _trial.add_child(mark)

func _badge(t: String) -> Label3D:
	var l: Label3D = game.props._label(t, 0.72, Vector3(0, -0.12, 1.0), "#ffffff"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 5; l.outline_render_priority = 4
	l.font = Steel.font; return l

func clear() -> void:
	for c in crates: c.node.queue_free()
	for f in friends: _gone(f)
	for w in _wrecks: w[0].queue_free()
	_wrecks.clear(); _rockets_away(); _fires.clear()
	if _pyres: _pyres.begin(); _pyres.finish()
	crates.clear(); friends.clear(); opened = 0; passed = 0; waiting.clear(); hold.ceasefire = false; hold.look = 0.0; stock = 0; _gap = 0.0

func _gone(f: Dictionary) -> void:
	if f.has("rotor"): game.clocked.erase(f.rotor)
	if f.has("mark"): game.clocked.erase(f.mark.material_override); f.mark.queue_free()
	f.node.queue_free()

func _body(kind: String, parent: Node3D, k: float, nudge: float, order: int) -> Array:
	var m: ShaderMaterial = game.props._sheet(nudge, order)
	if kind == "plane" or kind == "bomb":
		var w: float = float(PLANE.wide) if kind == "plane" else 2.0
		var b: MeshInstance3D = game.props._picture([PLANE.sheet if kind == "plane" else PLANE.bomb, w, w], m, _pose(0) if kind == "plane" else Rect2(0, 0, 1, 1)); m.set_shader_parameter("fog_max", 0.35 * float(game.world.fog_max)); b.scale = Vector3.ONE * k; parent.add_child(b)
		return [b, m]
	if kind == "golem":
		var c: Dictionary = game.world.creatures.golem
		var o_: MeshInstance3D = game.props._picture([GOLEM, c.extent[0], c.extent[1], float(c.foot) - 0.5], m, Rect2(0.5, 0.5, 0.25, 0.5)); o_.scale = Vector3.ONE * k; parent.add_child(o_); return [o_, m]
	var p: MeshInstance3D = game.props._picture(WHAT[kind], m); p.scale = Vector3.ONE * k; parent.add_child(p)
	var o := [p, m]
	if kind == "heli":
		var r := ShaderMaterial.new(); r.shader = load("res://shaders/rotor.gdshader"); r.render_priority = order + 1; game.follow_time(r)
		var q := QuadMesh.new(); q.size = Vector2(3.9, 3.9) * k; q.orientation = PlaneMesh.FACE_Y
		var d := MeshInstance3D.new(); d.mesh = q; d.material_override = r; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(d); d.position = on_heli(HUB, k) + Vector3(0, 0.12, 0.35) * k; d.rotation_degrees.x = 24.0     # tipped towards the eye, as steep as he painted the rest
		o.push_back(r)
	return o

static func _pose(i: int) -> Rect2: return Rect2(i / 3.0, 0, 1.0 / 3.0, 1)

## a point of the gunship's picture, as seen from where it hangs; `lean` as it is banked, `from` the place that hangs at nought
static func on_heli(at: Vector2, k: float, lean := 0.0, from := -1.0) -> Vector3:
	var p := Vector2((at.x - 0.5) * float(WHAT.heli[1]), ((float(WHAT.heli[3]) if from < 0.0 else from) + 0.5 - at.y) * float(WHAT.heli[2])).rotated(lean) * k
	return Vector3(p.x, 0, 0) + Vector3(0, 0.945, -0.326) * p.y

## who flies in this stage
static func striker(stage: int) -> String: return "plane" if stage > 10 and (stage % 4 == 3 or stage % 4 == 0) else "heli"          # from Paris on they take turns

## one barrel, on the side where the squad does not stand
func roll(kind: String, effort: float) -> void:
	game.perf.mark("barrel")
	var side: float = -1.0 if game.squad.x > 0.0 else 1.0
	var node := Node3D.new(); add_child(node)
	var m: ShaderMaterial = game.props._sheet(0.9, -2)
	node.add_child(drum(game, m))
	var top := Node3D.new(); node.add_child(top); top.position = Vector3(0, LID + {"heli": 0.75, "plane": 0.95}.get(kind, 0.0), 0)
	var sheets := [m]; var rotor = null
	var v := _body(kind, top, {"tank": 0.60, "golem": 0.70, "heli": 0.62, "plane": 0.50, "rocket": 0.80}[kind], 1.3, -1); sheets.push_back(v[1])
	if v.size() > 2: rotor = v[2]
	var l := _badge(""); node.add_child(l)
	var hp: float = _strength() * effort
	crates.push_back({"x": side * 1.75, "z": FROM, "hp": hp, "max": hp, "kind": kind, "node": node, "sheets": sheets, "rotor": rotor, "label": l, "flash": 0.0, "heat": 0.0, "sound": 0.0})
	game.audio.play("crate_open", 0.8, -4.0)

## what the rifles deal in a second when every shot lands
func _strength() -> float:
	var s: Squad = game.squad
	return s.total() * float(s.me.rate) * float(s.weapon.rate) * hold._damage() * (1.0 + 0.45 * (float(s.weapon.get("fan", 1)) - 1.0))

func shot(x: float, a: float, b: float, damage: float) -> bool:
	for c in crates:
		if c.hp > 0.0 and absf(x - c.x) < 0.95 and a <= c.z + 0.6 and b >= c.z - 0.6 and c.z > -30.0:
			c.hp -= damage; c.flash = 1.0
			if game.time > c.sound: c.sound = game.time + 0.08; game.audio.play("tin%d" % mini(2, worn(c.hp / c.max) / 2))
			return true
	return false

const ROLL := 3.0           # metres a second
const FROM := -34.0

func step(dt: float) -> void:
	if MISSILES: _salvo(dt)
	_come(dt); _step_wrecks(dt); _step_rockets(dt); _step_rounds(dt); _step_bombs(dt)
	var nobody: bool = game.horde.n == 0 and hold.siege.boss.is_empty()
	for i in range(crates.size() - 1, -1, -1):
		var c: Dictionary = crates[i]
		c.z += dt * ROLL          # one steady pace from first to last, whatever hits it
		c.node.scale = Vector3.ONE * minf(1.0, 0.25 + (c.z - FROM) * 0.7)
		c.flash = maxf(0.0, c.flash - dt * 8.0)
		c.node.position = Vector3(c.x + 0.05 * c.flash * sin(game.time * 90.0), 0.0, c.z)
		c.heat = maxf(0.0, c.heat - dt * 0.55)
		for m in c.sheets: m.set_shader_parameter("flash", c.flash * 0.35); m.set_shader_parameter("heat", c.heat)
		var how := worn(c.hp / c.max)
		if how != int(c.get("how", 0)):          # a piece gives way: one sees how far it is
			c["how"] = how; show_drum(c.sheets[0], how); game.fx.chip(Vector3(c.x, 1.3, c.z + 0.8), 0.5, true); game.fx.struck(Vector3(c.x, 1.3, c.z + 0.9), 1.3); game.audio.play("tear")
		c.label.text = str(ceili(100.0 * maxf(0.0, c.hp) / c.max)) if c.z > -34.0 else ""
		game.ground.put(c.x, 0.02, c.z + 0.1, 2.9, 1.0, 0.0, 1.0, 0.0, 0.0, 0.65)
		if c.hp <= 0.0: _open(c)
		if c.hp <= 0.0 or c.z > 3.5:
			if c.hp > 0.0: passed += 1
			if c.hp > 0.0 and "--talk" in OS.get_cmdline_user_args(): print("PASSED %.1f %s %.0f%% left, squad x %.1f barrel %.1f men %d" % [game.clock, c.kind, 100.0 * c.hp / c.max, game.squad.x, c.x, game.squad.total()])
			if c.rotor: game.clocked.erase(c.rotor)
			c.node.queue_free(); crates.remove_at(i)
	for i in range(friends.size() - 1, -1, -1):
		var f: Dictionary = friends[i]
		if not (nobody and f.kind in ["tank", "golem"] and f.t > 1.5 and f.t < float(STAY[f.kind]) - 1.0): f.t += dt          # between two waves the clock of a helper stands still
		if f.kind == "tank": _tank(f, dt)
		elif f.kind == "golem": _golem(f, dt)
		elif f.kind == "rocket": _rocket(f, dt)
		elif f.kind == "plane": _plane(f, dt)
		else: _heli(f, dt)
		if f.t > float(STAY[f.kind]) + 6.0: _gone(f); friends.remove_at(i)

func _open(c: Dictionary) -> void:
	if "--talk" in OS.get_cmdline_user_args(): print("OPEN %.1f %s" % [game.clock, c.kind])
	opened += 1; game.perf.mark("open-" + c.kind)
	burst(c.x, c.z, 1.0); game.fx.shake(0.3); game.audio.play("burst"); hold.hurt(c.x, c.z, 2.6, hold._damage() * 14.0, c.kind)
	game._halt = 0.03; game._punch = 0.8
	game.hud.banner(Words.say("arcade.%s" % c.kind), Color("#ffcf5c"), 0.9)
	game.audio.play("weapon", 0.8, 2.0)
	call_in(c.kind, signf(c.x))

func call_in(kind: String, side: float) -> void: waiting.push_back([kind, side, 0.0])

## is it worth its while? a crowd, somebody big, or the last of a wave
func _crowded(kind: String) -> bool:
	if not hold.siege.state in ["fight", "boss"]: return false
	if not hold.siege.boss.is_empty(): return hold.siege.boss.z > -21.0
	var h: Horde = game.horde
	var o := 0
	for i in h.n: if h.hp[i] > 0.0 and h.pz[i] > -31.0: o += 6 if h.size[i] > 1.5 else (3 if h.armour[i] > 0.0 else 1)
	var want: float = 10.0 if kind in ["tank", "golem"] else (clampf(0.42 * hold.siege.plan.get("n", 40), 20.0, 80.0) if float(waiting[0][2]) < 7.0 else 20.0)
	return o >= want or (hold.siege._queue.is_empty() and o >= 5)

func _come(dt: float) -> void:
	if waiting.is_empty() or hold.over != "": return
	var w: Array = waiting[0]; w[2] += dt
	if w[2] < 0.35 or not _crowded(w[0]) or not friends.is_empty(): return
	waiting.pop_front(); game.perf.mark("enter-" + w[0])
	var node := Node3D.new(); add_child(node)
	var v := _body(w[0], node, BIG if w[0] == "heli" else 1.0, 0.0, -1 if w[0] in ["tank", "golem"] else 1)
	var f := {"kind": w[0], "x": w[1] * 2.2, "z": 5.0, "y": 0.0, "t": 0.0, "gun": 0.75, "big": 0.0, "node": node, "sheet": v[1], "kick": 0.0, "side": w[1], "line": 0.0}
	if v.size() > 2: f["rotor"] = v[2]
	node.position = Vector3(f.x, 0, 9.0); friends.push_back(f)
	Input.vibrate_handheld(60)
	if w[0] in ["tank", "golem"]:
		game._slow = 0.3; game._punch = 1.0; game.fx.shake(0.3)
		if w[0] == "golem": game.audio.play("roar", 0.72, 0.0)
		return
	hold.ceasefire = true; game._slow = 0.35; game.fx.calm(); game.hud.hush()          # nothing red to dodge now, and nobody is told to
	if w[0] == "plane": node.hide(); game.audio.play("jet")
	for b in hold._balls: game.fx.quad(b.from.lerp(b.to, clampf(b.t / b.life, 0.0, 1.0)) + Vector3(0, 1.5, 0), 1.2, 0.3, 6, Color.WHITE)
	hold._balls.clear()

const NEAR := -6.0
const DEEP := -24.0
## is there somebody on the road for whom a missile is not too good?
func _worth() -> bool:
	var h: Horde = game.horde
	if not hold.siege.boss.is_empty(): return hold.siege.boss.z > DEEP
	var few := 0; var strong := 0
	for i in h.n:
		if h.pz[i] < DEEP or h.pz[i] > NEAR or h.hp[i] <= 0.0: continue
		if h.size[i] > 1.5: return true
		if h.armour[i] > 0.0: strong += 1
		few += 1
	return few >= 14 or strong >= 3

## who would be under it
func _under(p: Vector3) -> int:
	var h: Horde = game.horde
	var o := 0
	if not hold.siege.boss.is_empty() and Vector2(hold.siege.boss.x - p.x, hold.siege.boss.z - p.z).length() < AIM_R + 1.0: o += 20
	for i in h.n: if h.hp[i] > 0.0 and Vector2(h.px[i] - p.x, h.pz[i] - p.z).length() < AIM_R: o += 8 if h.size[i] > 1.5 else (3 if h.armour[i] > 0.0 else 1)
	return o

## they go up one after the other, and only while it is worth it; the rest wait, also into the next wave
func _salvo(dt: float) -> void:
	_gap = maxf(0.0, _gap - dt)
	if stock <= 0 or _gap > 0.0 or hold.over != "" or not hold.siege.state in ["fight", "boss"] or not _worth(): return
	stock -= 1; _gap = 1.9
	_launch({"x": _from, "z": game.squad.front - 1.0})

## up out of the picture, a mark on the road that follows the squad, and down on whoever stands there
func _launch(c: Dictionary) -> void:
	var node := Node3D.new(); add_child(node)
	var v := _body("flying", node, 0.78, 1.0, 2)
	var m := ShaderMaterial.new(); m.shader = Steel.shader("over"); m.render_priority = 3
	m.set_shader_parameter("ours", 1.0); m.set_shader_parameter("radius", AIM_R); m.set_shader_parameter("seen", 0.0); game.follow_time(m)
	var q := QuadMesh.new(); q.size = Vector2.ONE * AIM_R * 2.1; q.orientation = PlaneMesh.FACE_Y
	var mark := MeshInstance3D.new(); mark.mesh = q; mark.material_override = m; mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mark)
	mark.position = Vector3(game.squad.x, 0.05, _front(game.squad.x))
	friends.push_back({"kind": "rocket", "x": c.x, "z": c.z, "t": 0.0, "node": node, "sheet": v[1], "mark": mark, "to": Vector3(game.squad.x, 0.4, _front(game.squad.x)), "said": false, "was": Vector3(c.x, 3.0, c.z)})
	node.hide(); mark.hide()

## where the crowd in front of x begins in earnest
func _front(x: float) -> float:
	var h: Horde = game.horde
	var z := PackedFloat32Array()
	for i in h.n: if absf(h.px[i] - x) < AIM_R * 0.7 and h.pz[i] < -4.0: z.push_back(h.pz[i])
	var b: Dictionary = hold.siege.boss
	if not b.is_empty(): return clampf(b.z, -22.0, -7.0)
	var g := _biggest(DEEP, NEAR)
	if g.y >= 0.0: return clampf(g.z - 0.5, -22.0, -7.5)
	if z.is_empty():
		for i in h.n: if h.pz[i] < -4.0: z.push_back(h.pz[i])
	if z.is_empty(): return -13.0
	z.sort()
	if z.size() < 4: return clampf(z[z.size() - 1] - 0.5, -22.0, -7.5)
	return clampf(z[int(z.size() * 0.8)] - 2.0, -22.0, -8.5)

func _rocket(f: Dictionary, _dt: float) -> void:
	if not f.mark.visible and f.t < LOCK: f.mark.show(); game.audio.play("flyby")
	var m: ShaderMaterial = f.mark.material_override
	var p: Vector3
	if f.t < LOCK:
		var u: float = f.t
		p = Vector3(f.x * (1.0 - 0.25 * minf(u, 1.0)), 3.2 + 3.0 * u + 22.0 * u * u, f.z - 1.0 - 3.0 * u)
		f.to.x = lerpf(f.to.x, clampf(game.squad.x, -2.4, 2.4), 1.0 - exp(-_dt * 14.0)); f.to.z = lerpf(f.to.z, _front(f.to.x), 1.0 - exp(-_dt * 4.0))
		m.set_shader_parameter("seen", clampf((f.t - 0.35) * 4.0, 0.0, 1.0)); m.set_shader_parameter("heat", 0.0)
	else:
		if not f.said and _under(f.to) < 3:          # they have fallen meanwhile: it turns to the next, or comes back and waits
			if _worth(): f.to.z = _front(f.to.x); f.t = LOCK - 0.35
			else: stock += 1; f.t = 99.0; f.node.hide(); f.mark.hide(); return
		if not f.said: f.said = true; game.audio.play("flyby", 0.8, 2.0)
		var u: float = clampf((f.t - LOCK) / FALL, 0.0, 1.0)
		var side: float = -1.0 if f.to.x > 0.0 else 1.0
		p = f.to + Vector3(side * 3.4, 13.0, -5.0) * (1.0 - u)
		m.set_shader_parameter("heat", 1.0)
		if u >= 1.0: _land(f); return
	f.mark.position = Vector3(f.to.x, 0.05, f.to.z)
	f.node.position = p; f.node.visible = f.t < 1.3 or f.t >= LOCK
	if not f.node.visible: f.was = f.to + Vector3(-3.4 if f.to.x > 0.0 else 3.4, 15.0, -5.6); return
	# the nose points where it goes, as the player sees it
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	var way: Vector3 = p - f.was
	var a := cam.global_basis.x.dot(way); var b := cam.global_basis.y.dot(way)
	if absf(a) + absf(b) > 0.001: f.sheet.set_shader_parameter("spin", atan2(-a, b))
	var back: Vector3 = (cam.global_basis.x * -a + cam.global_basis.y * -b).normalized()
	f.was = p
	game.fx.flame(p + back * 1.75 + cam.global_basis.z * 0.6, 2.7, atan2(-a, b))
	game.fx.quad(p + back * 2.0 + cam.global_basis.z * 0.7, 1.6, 0.09, 3, Color("#ffc065"))
	game.fx.quad(p + back * 3.4, 1.5, 0.6, 5, Color("#cfc8bd"))

func _land(f: Dictionary) -> void:
	game.perf.mark("missile")
	var x: float = f.to.x
	var z: float = f.to.z
	if "--talk" in OS.get_cmdline_user_args(): print("LAND %.1f on %d of %d %s" % [game.clock, _under(f.to), game.horde.n, hold.siege.state])
	hold.bang(x, z, 4.0, 1.0, 0.62)
	for k in 5: hold._booms.push_back([x + 2.1 * cos(k * 1.257 + 0.4), z + 1.9 * sin(k * 1.257 + 0.4), 1.2, 0.0, 0.05 + 0.05 * k, "rocket"])
	hold.hurt(x, z, AIM_R, hold.siege.hp() * 14.0, "rocket")
	var h: Horde = game.horde
	h.by = "rocket"
	for i in h.n: if h.size[i] > 1.5 and h.hp[i] > 0.0 and Vector2(h.px[i] - x, h.pz[i] - z).length() < AIM_R: h.damage(i, hold.siege.giant_hp() * 0.3)
	if not hold.siege.boss.is_empty() and absf(hold.siege.boss.z - z) < AIM_R + 1.0: hold.siege.hurt_boss(hold.siege.boss.max * 0.05, false)
	h.by = "gun"
	for i in h.n:                      # and whoever is left round about is blown back
		var d := Vector2(h.px[i] - x, h.pz[i] - z).length()
		if d < 11.0 and h.hp[i] > 0.0: h.pz[i] = maxf(h.pz[i] - 7.0 * (1.0 - d / 11.0) / maxf(1.0, h.size[i] * 0.6), -50.0)
	for b in hold._brutes: if absf(b.z - z) < AIM_R + 1.0 and absf(b.x - x) < AIM_R: b.hp = 0.0
	game._halt = 0.04; game._punch = 1.0
	f.t = 99.0; f.node.hide(); f.mark.hide()

## for the pilot: how good it is to stand at x while a missile looks for its mark
func worth(x: float) -> float:
	var o := 0.0
	var h: Horde = game.horde
	for f in friends:
		if f.kind != "rocket" or f.t > LOCK: continue
		for i in h.n:
			if absf(h.pz[i] - f.to.z) < AIM_R and absf(h.px[i] - x) < AIM_R * 0.8: o += 0.35
	return o

## the place in the crowd where a shell does most
func _thick(z0: float, z1: float, r: float) -> Vector3:
	var h: Horde = game.horde
	var top := -1
	var o := Vector3(0, -1, 0)
	for k in 10:
		if h.n == 0: break
		var i: int = hold.rng.randi_range(0, h.n - 1)
		if h.pz[i] < z0 or h.pz[i] > z1: continue
		var c := 0
		for j in range(0, h.n, 2): if absf(h.px[j] - h.px[i]) < r and absf(h.pz[j] - h.pz[i]) < r: c += 1
		if c > top: top = c; o = Vector3(h.px[i], 0, h.pz[i])
	return o

## a gun like that is meant for the giants
func _biggest(z0: float, z1: float) -> Vector3:
	var h: Horde = game.horde
	var o := Vector3(0, -1, 0)
	for i in h.n: if h.size[i] > 1.5 and h.hp[i] > 0.0 and h.pz[i] > z0 and h.pz[i] < z1 and (o.y < 0.0 or h.pz[i] > o.z): o = Vector3(h.px[i], 0, h.pz[i])
	return o

func _tank(f: Dictionary, dt: float) -> void:
	var stay: float = STAY.tank
	f.kick = maxf(0.0, f.kick - dt * 5.0)
	if f.t < stay: f.z = move_toward(f.z, -6.5, dt * 9.0); f.x = move_toward(f.x, f.side * 1.75, dt * 3.0)
	else: f.z -= dt * minf(17.0, 5.0 + 9.0 * (f.t - stay))           # the last thing it does is drive right through them
	f.node.position = Vector3(f.x, 0.02 * sin(game.time * 40.0), f.z + 0.35 * f.kick)
	for k in 2: game.ground.put(f.x + 0.25, 0.02, f.z - 0.6 - 1.2 * k, 4.2, 1.0, 0.0, 1.0, 0.0, 0.0, 0.6)
	var h: Horde = game.horde
	h.by = "tank"
	for i in h.n:                      # nobody gets past it on its side
		if absf(h.px[i] - f.x) < 1.35 and h.pz[i] > f.z - 2.6 and h.pz[i] < f.z + 0.8 and h.hp[i] > 0.0: h.damage(i, 1e5 if f.t > stay else hold.siege.giant_hp() * 0.7 * dt); h.pz[i] = minf(h.pz[i], f.z - 1.9)
	h.by = "gun"
	for b in hold._brutes:
		if b.hp > 0.0 and absf(b.x - f.x) < 1.7 and b.z > f.z - 3.0 and b.z < f.z + 1.0: b.hp = 0.0
	f.gun -= dt
	if f.gun <= 0.0 and f.t < stay + 1.0:
		f.gun = 0.72
		var at := _biggest(-34.0, f.z - 5.0)
		if at.y < 0.0: at = _thick(-34.0, f.z - 5.0, 1.8)
		if not hold.siege.boss.is_empty() and hold.siege.boss.z > -26.0: at = Vector3(hold.siege.boss.x, 0.0, hold.siege.boss.z)
		if at.y < 0.0: return
		f.kick = 1.0; game.audio.play("tank_shot")
		var from := Vector3(f.x, 3.1, f.z - 0.9)
		game.fx.quad(from, 1.7, 0.22, 6, Color.WHITE); game.fx.quad(from, 2.6, 0.16, 3, Color("#ffb04a"))
		for q in 4: game.fx.quad(from.lerp(at + Vector3(0, 0.8, 0), 0.25 + 0.2 * q), 0.5, 0.12, 0, Color("#ffd27a"))
		hold.bang(at.x, at.z, 2.3, 0.6, 0.85); hold.hurt(at.x, at.z, 1.7, hold.siege.giant_hp() * 0.7, "tank")

## the Golem: he runs up beside the squad, meets the crowd and beats it down with his fists, smash and sweep by turns, and in the end runs right through it.
## Only three pictures of his run are drawn; for the other foot the same three are turned over, so his shoulders swing with every step
const REACH := 3.0
func _golem(f: Dictionary, dt: float) -> void:
	var stay: float = STAY.golem; var h: Horde = game.horde; var boss: Dictionary = hold.siege.boss; var was: float = f.z
	if not f.has("blow"): f.merge({"blow": -1.0, "next": 0.75, "turn": 0, "run": 0.0, "foot": 0, "hit": true})
	var front := -20.0          # where the nearest of them is
	var zs := PackedFloat32Array(); for i in h.n: if h.hp[i] > 0.0: zs.push_back(h.pz[i])
	if not zs.is_empty(): zs.sort(); front = maxf(front, zs[zs.size() - mini(zs.size(), 7)])          # where they are thick, not the first who has run ahead
	if not boss.is_empty(): front = maxf(front, boss.z + 1.2)
	var going: bool = f.t >= stay
	if going: f.z -= dt * minf(15.0, 5.0 + 9.0 * (f.t - stay))
	elif f.blow < 0.0: f.z = move_toward(f.z, clampf(front + 1.9, -19.0, -5.0), dt * (9.5 if f.t < 1.0 else 6.0)); f.x = move_toward(f.x, clampf(_heart(f.z).x if f.t > 0.8 else float(f.side) * 1.7, -2.2, 2.2), dt * 2.6)
	for i in h.n:                      # nobody gets past him on his side
		if absf(h.px[i] - f.x) < 1.2 and h.pz[i] > f.z - 1.6 and h.pz[i] < f.z + 0.8 and h.hp[i] > 0.0:
			h.by = "golem"; h.damage(i, 1e5 if going else hold.siege.giant_hp() * 0.7 * dt); h.by = "gun"; h.pz[i] = minf(h.pz[i], f.z - 1.3)
	for b in hold._brutes:
		if b.hp > 0.0 and absf(b.x - f.x) < 1.7 and b.z > f.z - 3.0 and b.z < f.z + 1.0: b.hp = 0.0
	var part := 6; var over := false; var up := 0.0
	if f.blow < 0.0:
		f.next -= dt
		var pace: float = absf(f.z - was) / maxf(dt, 0.001)
		if pace > 0.6:
			f.run += dt * clampf(pace * 0.21, 1.1, 2.2)
			var step := fposmod(f.run, 1.0) * 6.0; part = int(step) % 3; over = step >= 3.0; up = 0.17 * absf(sin(step / 3.0 * PI))
			if int(step) / 3 != f.foot:          # a foot comes down
				f.foot = int(step) / 3; game.audio.play("stomp", 0.85, 1.0); game.fx.shake(0.13)
				for s: float in [-0.5, 0.2]: game.fx.quad(Vector3(f.x + (0.35 if over else -0.35) + s, 0.15, f.z + 0.5), 1.1, 0.34, 5, Color("#8d7a66"))
		if f.next <= 0.0 and not going and front > f.z - REACH - 1.2: f.blow = 0.0; f.hit = false
	if f.blow >= 0.0:
		f.blow += dt
		var smash: bool = f.turn % 2 == 0; var at: float = 0.30 if smash else 0.14
		over = f.turn % 4 >= 2
		part = (3 if f.blow < at else 4) if smash else (1 if f.blow < at else 5)
		if smash and f.blow < at: up = 0.55 * sin(f.blow / at * PI * 0.5)
		if not f.hit and f.blow >= at:
			f.hit = true; h.by = "golem"
			var power: float = hold.siege.giant_hp() * (1.15 if smash else 0.75)
			if smash:
				var p := Vector3(f.x, 0.0, f.z - 1.7)
				hold.hurt(p.x, p.z, 2.7, power, "golem"); game.audio.play("boom", 0.8, 0.0); game.audio.play("stomp", 0.7, 3.0); game.fx.shake(0.5); game._punch = maxf(game._punch, 0.55); game._halt = 0.035; Input.vibrate_handheld(30)
				game.fx.quad(p + Vector3(0, 0.12, 0), 2.9, 0.30, 4, Color("#ffc861")); game.fx.quad(p + Vector3(0, 0.4, -0.6), 1.7, 0.12, 3, Color("#ffb95a"))
				for k in 7: var a := k * TAU / 7.0 + 0.3; game.fx.quad(p + Vector3(cos(a) * 1.5, 0.35, sin(a) * 0.9), 1.7, 0.5, 5, Color("#9a8670"))
				for k in 3: game.fx.chip(p + Vector3(k - 1.0, 0.5, 0.2), 0.7, true)
			else:
				for i in h.n:
					if h.hp[i] > 0.0 and absf(h.px[i] - f.x) < 3.2 and h.pz[i] < f.z + 0.4 and h.pz[i] > f.z - 3.2: h.damage(i, power); h.kick[i] = 1.6 * (-1.0 if over else 1.0)
				game.audio.play("throw", 0.75, 3.0); game.audio.play("hit_giant", 0.8, 4.0); game.fx.shake(0.3); game.fx.quad(Vector3(f.x + (-1.3 if over else 1.3), 1.3, f.z - 0.9), 2.8, 0.16, 3, Color("#ffdf9a"))
			h.by = "gun"
			if not boss.is_empty() and boss.z > f.z - 5.0: h.by = "golem"; hold.siege.hurt_boss(minf(power, maxf(0.0, boss.hp - boss.max * 0.04)), false); boss.kick = 0.8 * (-1.0 if over else 1.0); h.by = "gun"
		if f.blow > at + (0.34 if smash else 0.26): f.blow = -1.0; f.turn += 1; f.next = 0.10
	if part != f.get("was", -1) or over != f.get("over", false):
		f["was"] = part; f["over"] = over
		var u := (part % 4) * 0.25; var v := (part / 4) * 0.5
		f.sheet.set_shader_parameter("part", Vector4(u + 0.25 if over else u, v, -0.25 if over else 0.25, 0.5))
	f.node.position = Vector3(f.x, up, f.z)
	game.ground.put(f.x, 0.02, f.z, 2.9 - up, 1.0, 0.0, 0.0, 0.0, 0.0, 0.72)

## the middle of whoever is within his arms' reach, or straight ahead
func _heart(z: float) -> Vector3:
	var h: Horde = game.horde; var sum := 0.0; var n := 0
	if not hold.siege.boss.is_empty() and hold.siege.boss.z > z - 7.0: return Vector3(hold.siege.boss.x, 0, 0)
	for i in h.n: if h.hp[i] > 0.0 and h.pz[i] > z - 6.0: sum += h.px[i]; n += 1
	return Vector3(sum / maxi(n, 1), 0, 0)

const BIG := 1.05                # how large the gunship is when it has the bridge to itself
const IN := 1.0                  # seconds until it opens fire
const RAKE := 3.3                # and that long it works its way from the squad to the far end
const FAR := -34.0
func _heli(f: Dictionary, dt: float) -> void:
	var h: Horde = game.horde
	var was: float = f.t - dt
	var k: float = clampf((f.t - IN) / RAKE, 0.0, 1.0)
	var boss: Dictionary = hold.siege.boss
	var sway: float = sin((f.t - IN) * 1.9 + (0.0 if f.side > 0 else PI)) * minf(1.0, f.t)
	if f.t < IN:                        # over the heads of the squad, out of the back of the picture
		var u: float = 1.0 - pow(1.0 - f.t / IN, 2.2)
		f.x = lerpf(f.side * 2.4, 0.0, u); f.y = lerpf(5.2, 3.1, u); f.z = lerpf(6.5, 0.2, u)
	elif f.t < IN + RAKE: f.x = 1.55 * sway; f.y = 3.1 + 0.3 * k; f.z = 0.2 - 1.8 * k
	else: var u: float = f.t - IN - RAKE; f.z -= dt * (5.0 + 26.0 * u); f.y += dt * (1.0 + 6.0 * u); f.x += dt * 1.5 * f.side
	game.audio.hum("rotor", 2.0 * clampf(1.0 - maxf(0.0, -f.z - 6.0) / 24.0, 0.0, 1.0))
	var lean: float = -0.24 * cos((f.t - IN) * 1.9 + (0.0 if f.side > 0 else PI)) * minf(1.0, f.t)
	f.sheet.set_shader_parameter("spin", lean)
	f.kick = maxf(0.0, f.kick - dt * 4.0)
	f.node.position = Vector3(f.x, f.y + 0.10 * sin(game.time * 2.3), f.z) + Vector3(0, 0.12, 0.30) * f.kick          # every rocket pushes it back a little
	game.ground.put(f.x + 1.6, 0.02, f.z - 1.4, 5.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.42)
	if was < IN + RAKE and f.t >= IN + RAKE: hold.ceasefire = false; _sweep(FAR, 99)
	if f.t < IN or f.t > IN + RAKE: return
	if not f.has("near"): f["near"] = _nearest() + 1.0
	f.line = lerpf(f.near, FAR, pow(k, 0.9))
	if boss.is_empty(): _sweep(f.line + 1.5, 5)
	else: _sweep(FAR, 5); boss.daze = maxf(boss.daze, 0.2); h.by = "heli"; hold.siege.hurt_boss(minf(boss.max * Siege.k("third") * dt / RAKE, maxf(0.0, boss.hp - boss.max * 0.04)), false); h.by = "gun"
	f.gun = minf(f.gun, 0.05) - dt; f.big -= dt
	if f.gun <= 0.0:                    # two guns, two lines of fire that go ahead of it up the bridge
		f.gun = 0.05; f["left"] = not f.get("left", false)
		var s: int = 0 if f.left else 1
		var from: Vector3 = f.node.position + on_heli(GUNS[s], BIG, lean)
		var to := _aim(f.line, s)
		_shots.push_back([from, to, 0.0, maxf(0.05, from.distance_to(to) / 62.0)])
		game.fx.blaze(from + Vector3(0, 0.05, 0.3), 0.85)
		game.audio.play("heligun")
	if f.big <= 0.0 and k < 0.9:        # and salvos of four, out of the pods by turns
		f.big = 0.62
		for q in 4:
			var to := Vector3([-2.3, 2.1, -0.7, 0.9][q], 0.5, clampf(f.line - 2.5 - [0.0, 1.6, 2.6, 0.8][q], FAR, -4.0))
			if not boss.is_empty(): to = Vector3(boss.x + [-0.9, 0.8, -0.2, 0.4][q], 1.4, boss.z + 0.5)
			_darts.push_back({"f": f, "pod": q % 2, "wait": 0.08 * q, "t": 0.0, "lean": lean, "to": to})

func _who() -> String: return friends[-1].kind if not friends.is_empty() and friends[-1].kind == "plane" else "heli"

func _nearest() -> float:
	var z := -24.0
	for i in game.horde.n: if game.horde.hp[i] > 0.0: z = maxf(z, game.horde.pz[i])
	return minf(z, game.squad.front)

const OVER := 0.75               # seconds until it is over their heads
const BOMBS := 6
const AWAY := 1.25               # and from there until it turns off the bridge, with nothing left under its wings
const LOOSE := 0.12              # the first bomb leaves it, and then one after the other
const DROP := 0.20
const FIRST := 1.72              # the first one bursts, just ahead of the squad, and then the fire walks up the bridge
const WALK := 0.29
## one low pass, from behind the squad to the middle of the bridge; six bombs one sees fall, and a wall of fire from the squad to the far end
func _plane(f: Dictionary, dt: float) -> void:
	var u: float = f.t - OVER
	if u >= -0.4 and not f.node.visible and not f.has("off"): f.node.show(); game.fx.shake(0.55); Input.vibrate_handheld(120)
	var lean: float          # 1: hard over to the left
	if u < AWAY:
		var k: float = (u + 0.4) / (AWAY + 0.4)
		f.z = lerpf(4.2, -17.0, k); f.y = 3.7 + 1.5 * pow(1.0 - minf(1.0, k), 3.0)
		f.x = f.side * 0.62 * (1.0 - smoothstep(0.1, 0.8, k)) + 0.18 * sin(u * 5.0)
		lean = f.side * (0.85 * smoothstep(0.02, 0.22, k) * (1.0 - smoothstep(0.38, 0.62, k)) - 1.0 * smoothstep(0.90, 1.0, k))
	else:                    # it pulls up and turns off to the side
		var v: float = u - AWAY
		f.z = -17.0 - 12.8 * v - 7.0 * v * v; f.y = 3.7 + 1.0 * v + 7.0 * v * v; f.x = 0.18 * sin(u * 5.0) + f.side * (1.0 * v + 17.0 * v * v)
		lean = -f.side
	f.kick = maxf(0.0, f.kick - dt * 5.0)
	# he drew it level and leaning to either side: on the way from one to the other it is turned, so that one picture runs into the next
	var pose: int = 0 if absf(lean) < 0.5 else (1 if lean > 0.0 else 2)
	var turn: float = lean * 0.44 if pose == 0 else (lean - signf(lean)) * 0.46
	if pose != int(f.get("pose", 0)):
		f["pose"] = pose; var a := Extras._four(_pose(pose)); f.sheet.set_shader_parameter("before", f.get("was", Extras._four(_pose(0)))); f["was"] = a; f.sheet.set_shader_parameter("part", a); f["still"] = 1.0
	f["still"] = maxf(0.0, float(f.get("still", 0.0)) - dt * 14.0); f.sheet.set_shader_parameter("still", f.still); f.sheet.set_shader_parameter("spin", turn)
	f.node.position = Vector3(f.x, f.y + 0.22 * f.kick, f.z)
	if f.node.visible and (absf(f.x) > 26.0 or f.z < -60.0): f.node.hide(); f["off"] = true
	if f.node.visible:
		var high: float = clampf((f.y - 3.0) / 9.0, 0.0, 1.0)
		if absf(f.x) < 5.0: game.ground.put(f.x + 0.9, 0.02, f.z - 1.0, 5.6 + 2.0 * high, 1.0, 0.0, 1.0, 0.0, 0.0, 0.62 * (1.0 - high))
		var cam: Camera3D = game.get_viewport().get_camera_3d()
		for e: Vector2 in PLANE.fire[pose]:
			var o := Vector2(e.x - 0.5, 0.5 - e.y).rotated(turn) * float(PLANE.wide)
			game.fx.flame(f.node.position + cam.global_basis.x * o.x + cam.global_basis.y * o.y, 0.62 if u < AWAY - 0.2 else 1.0, turn + 0.46 * (0.0 if pose == 0 else (1.0 if pose == 1 else -1.0)), 0.02)
	if u < 0.0: return
	var boss: Dictionary = hold.siege.boss
	if not f.has("near"):
		f["near"] = minf(game.squad.front - 4.2, maxf(_nearest() + 1.5, -11.0)); f["sent"] = 0; f["down"] = 0; f["line"] = f.near + 6.0; f["to"] = f.line
	if not boss.is_empty(): boss.daze = maxf(boss.daze, 0.2)
	while f.sent < BOMBS and u >= LOOSE + f.sent * DROP:
		var i: int = f.sent; f.sent += 1; f.kick = 1.0
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var end: float = FAR + 2.0 if boss.is_empty() else boss.z + 0.6
		var to := Vector3(side * 1.25 if i < BOMBS - 1 else (0.0 if boss.is_empty() else boss.x), 0.3, lerpf(f.near, end, i / (BOMBS - 1.0)))
		var n := Node3D.new(); add_child(n); var v := _body("bomb", n, 1.0, 0.4, 0 if i % 2 == 0 else 1); game.audio.play("whistle")
		_bombs.push_back({"f": f, "i": i, "node": n, "sheet": v[1], "from": Vector3(f.x + side * 1.15, f.y - 0.5, f.z), "to": to, "t": 0.0, "life": FIRST + i * WALK - u})
	if f.down > 0:           # who stands where the fire has come to is thrown by it, and nobody ahead of it
		f.line = move_toward(f.line, f.to, dt * 34.0)
		if boss.is_empty(): _sweep(f.line, 7)
	if f.down >= BOMBS:
		f["rest"] = float(f.get("rest", 0.0)) + dt
		if f.rest > 0.45 and hold.ceasefire: hold.ceasefire = false; _sweep(FAR, 99)

var _bombs: Array = []
var _pyres: CrowdMesh
var _fires: Array = []           # what goes on burning across the road for a moment: [x, z, size, seconds, how long, seed]
func _step_bombs(dt: float) -> void:
	if _pyres and (not _fires.is_empty() or _pyres.used > 0):
		_pyres.begin()
		for i in range(_fires.size() - 1, -1, -1):
			var o: Array = _fires[i]; o[3] += dt
			if o[3] >= o[4]: _fires.remove_at(i); continue
			var up: float = clampf(o[3] * 5.0, 0.0, 1.0) * clampf((o[4] - o[3]) * 1.8, 0.0, 1.0)
			_pyres.put(o[0], 0.02, o[1], o[2] * (0.35 + 0.65 * up), 1.0, 0.0, o[5], 0.0, minf(1.0, up * 1.6), 0.0)
		_pyres.finish()
	for i in range(_bombs.size() - 1, -1, -1):
		var b: Dictionary = _bombs[i]; b.t += dt / b.life
		var k: float = minf(1.0, b.t)
		var p: Vector3 = (b.from as Vector3).lerp(b.to, k); p.y = lerpf(b.from.y, b.to.y, pow(k, 2.1))
		b.node.position = p; b.node.scale = Vector3.ONE * lerpf(0.50, 1.0, smoothstep(0.0, 0.8, k)); b.sheet.set_shader_parameter("spin", lerpf(-0.25, 0.72, smoothstep(0.0, 0.9, k)))
		game.ground.put(p.x, 0.03, p.z, lerpf(3.6, 2.3, k), 1.0, 0.0, 1.0, 0.0, 0.0, lerpf(0.25, 0.95, k))          # its shadow draws together under it
		if k < 1.0: continue
		b.node.queue_free(); _bombs.remove_at(i); b.f.down += 1; _wall(b, p)

## a whole row of the bridge goes up
func _wall(b: Dictionary, p: Vector3) -> void:
	var last: bool = b.i == BOMBS - 1
	var r: float = lerpf(2.0, 2.7, b.i / (BOMBS - 1.0)) * (1.35 if last else 1.0)
	var fx: Fx = game.fx
	game.perf.mark("blast")
	fx.quad(Vector3(p.x, 1.0, p.z + 0.6), r * 1.9, 0.13, 3, Color(1.0, 0.93, 0.75))
	for x: float in [-2.35, 2.35, 0.0]:
		fx.quad(Vector3(x, r * 0.62, p.z + (0.4 if x == 0.0 else 0.1)), r * hold.rng.randf_range(0.80, 0.95) * (1.3 if x == 0.0 else 1.0), hold.rng.randf_range(0.62, 0.78), 6, Color.WHITE)
		_fires.push_back([clampf(x * 1.05 + hold.rng.randf_range(-0.8, 0.8), -2.8, 2.8), p.z + hold.rng.randf_range(-1.6, 0.8), hold.rng.randf_range(1.2, 2.0), -0.12, 1.75, hold.rng.randf()])
	fx.quad(Vector3(p.x, 0.07, p.z), r * 1.5, 0.45, 2, Color("#ffd27a"))
	fx.burst(Vector3(p.x, 0.4, p.z), r * 0.8, float(game.world.prize.tile), 0.6)
	fx.shake(0.85 if last else 0.34 + 0.05 * b.i); Input.vibrate_handheld(160 if last else 45)
	game.audio.play("bomb", 0.8 if last else 1.0, 2.0 if last else 0.0)
	if last: game.audio.play("boom", 0.7, 1.0)
	var h: Horde = game.horde
	b.f.to = p.z - 2.6; _hit(p.x, p.z, 1.9)
	if hold.siege.boss.is_empty(): return
	_sweep(p.z - 2.6, 12); h.by = "plane"          # most of what the boss gets comes from the last, which falls right on it
	hold.siege.hurt_boss(minf(hold.siege.boss.max * Siege.k("third") * (0.5 if last else 0.1), maxf(0.0, hold.siege.boss.hp - hold.siege.boss.max * 0.04)), false); h.by = "gun"

## somebody just ahead of where its fire has come to, or the road there
func _aim(line: float, s: int) -> Vector3:
	var h: Horde = game.horde
	var boss: Dictionary = hold.siege.boss
	if not boss.is_empty(): return Vector3(boss.x + (s - 0.5) * 1.1, hold.rng.randf_range(0.6, 2.2), boss.z + 0.5)
	for q in 9:
		if h.n == 0: break
		var i: int = hold.rng.randi_range(0, h.n - 1)
		if h.hp[i] > 0.0 and h.pz[i] < line + 2.0 and h.pz[i] > line - 5.0: return Vector3(h.px[i], 0.4, h.pz[i])
	return Vector3(clampf((s - 0.5) * 3.0 + hold.rng.randf_range(-1.0, 1.0), -3.0, 3.0), 0.0, clampf(line - hold.rng.randf_range(0.0, 3.0), FAR, 0.0))

## nobody is left standing on this side of the line; a few in every picture, so that it goes through them like a scythe
func _sweep(line: float, most: int) -> void:
	var h: Horde = game.horde
	for i in h.n:
		if most <= 0: break
		if h.hp[i] > 0.0 and h.pz[i] > line: h.by = _who(); h.damage(i, 1e6); most -= 1
	h.by = "gun"
	for b in hold._brutes: if b.z > line: b.hp = 0.0

var _shots: Array = []           # [from, to, seconds, how long it flies]
func _step_rounds(dt: float) -> void:
	_rounds.begin()
	for i in range(_shots.size() - 1, -1, -1):
		var s: Array = _shots[i]; s[2] += dt
		var u: float = s[2] / s[3]
		var d: Vector3 = (s[1] - s[0]).normalized()
		if u >= 1.0:
			_shots.remove_at(i)
			var p: Vector3 = s[1]
			var there: int = _hit(p.x, p.z, 0.75)
			if there == 0: game.fx.quad(p + Vector3(0, 0.12, 0.1), 0.55, 0.3, 5, Color("#b8ad9c"))          # it tears up the road
			game.fx.quad(p + Vector3(0, 0.25 if there == 0 else 0.8, 0.3), 0.5 if there == 0 else 0.75, 0.13, 0, Color("#ffcf7a"))
			continue
		var at: Vector3 = (s[0] as Vector3).lerp(s[1], u)
		var long: float = minf(3.4, (s[0] as Vector3).distance_to(at) + 0.5)
		_rounds.aim(at - d * long * 0.5, d * long, 0.17, 1.25)
	_rounds.finish()

func _hit(x: float, z: float, r: float) -> int:
	var h: Horde = game.horde
	var o := 0
	for i in h.n: if h.hp[i] > 0.0 and absf(h.px[i] - x) < r + 0.15 * h.size[i] and absf(h.pz[i] - z) < r + 0.3: h.by = _who(); h.damage(i, 1e6); o += 1
	h.by = "gun"
	if not hold.siege.boss.is_empty() and absf(hold.siege.boss.x - x) < 1.6 and absf(hold.siege.boss.z - z) < 1.8: o += 1
	return o

var _darts: Array = []           # the gunship's rockets: {f, pod, wait, t, to, from, node, sheet, was, puff}
const DART := 0.46
func _rockets_away() -> void:
	for d in _darts: if d.has("node"): d.node.queue_free()
	for b in _bombs: b.node.queue_free()
	_darts.clear(); _shots.clear(); _bombs.clear()

func _step_rockets(dt: float) -> void:
	for i in range(_darts.size() - 1, -1, -1):
		var d: Dictionary = _darts[i]
		if d.wait > 0.0: d.wait -= dt; continue
		if not d.has("node"):
			var n := Node3D.new(); add_child(n)
			d["from"] = d.f.node.position + on_heli(PODS[d.pod], BIG, d.lean); d["was"] = d.from; d["node"] = n; d["puff"] = 0.0
			d["sheet"] = _body("flying", n, 0.28, 0.6, 2)[1]; d.f.kick = 1.0
			game.fx.blaze(d.from + Vector3(0, 0.1, 0.4), 0.95); game.fx.quad(d.from + Vector3(0, -0.1, 0.5), 0.9, 0.6, 5, Color("#cfcac2")); game.audio.play("launch")
		d.t += dt
		var u: float = clampf(d.t / DART, 0.0, 1.0)
		var p: Vector3 = (d.from as Vector3).lerp(d.to, pow(u, 1.3)) + Vector3(0, -0.10 * sin(minf(1.0, u * 2.2) * PI), 0)
		if u >= 1.0:
			d.node.queue_free(); _darts.remove_at(i)
			hold.bang(d.to.x, d.to.z, 1.7, 0.45, 1.0); _hit(d.to.x, d.to.z, 1.6); continue
		var cam: Camera3D = game.get_viewport().get_camera_3d()
		var way: Vector3 = p - d.was if p.distance_to(d.was) > 0.01 else Vector3(0, 0.2, -1)
		var a := cam.global_basis.x.dot(way); var b := cam.global_basis.y.dot(way)
		var turn := atan2(-a, b); d.sheet.set_shader_parameter("spin", turn); d.node.position = p
		var back: Vector3 = (cam.global_basis.x * -a + cam.global_basis.y * -b).normalized()
		game.fx.flame(p + back * 0.42 + cam.global_basis.z * 0.4, 0.75, turn)
		d.puff -= dt
		if d.puff <= 0.0: d.puff = 0.03; game.fx.quad(p + back * 0.9, 0.42, 0.55, 5, Color("#c9c4bb"))
		d.was = p
