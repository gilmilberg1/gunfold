class_name HoldAllies
extends Node3D
## Barrels that come down the bridge with a tank or a gunship on them. Shooting one open costs fire that the demons would
## have got; then it fights at the squad's side for a while. Often two come side by side, and there is time for one.

const WHAT := {"tank": ["res://worlds/storm/prize/tank.png", 2.9, 3.39, 0.46], "heli": ["res://worlds/storm/prize/heli.png", 3.4, 2.48, 0.5],
	"rocket": ["res://worlds/storm/prize/missile_top.png", 0.72, 3.62, 0.47], "flying": ["res://worlds/storm/prize/missile.png", 1.0, 4.79, 0.0]}
const STAY := {"tank": 8.0, "heli": 7.0, "rocket": -3.0}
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
var _next := 8.0
var _last := ""
var met: Array = []
var stock := 0                   # missiles that stand stock and wait for somebody worth it
var _from := 2.2
var _gap := 0.0

func setup(h) -> void:
	hold = h; game = h.game

func warm(on: bool) -> void:
	if _trial: _trial.queue_free(); _trial = null
	if not on: return
	_trial = Node3D.new(); add_child(_trial); _trial.position = Vector3(0, 0, -14)
	for k in WHAT:
		var v := _body(k, _trial, 0.5, 0.0, 1)
		if v.size() > 2: game.clocked.erase(v[2])
	_trial.add_child(game.props._picture(game.world.prize.pictures.barrel, game.props._sheet(0.9, -2)))
	_trial.add_child(_badge("0123456789"))
	var m := ShaderMaterial.new(); m.shader = Steel.shader("over"); m.render_priority = 3
	var q := QuadMesh.new(); q.size = Vector2(3, 3); q.orientation = PlaneMesh.FACE_Y
	var mark := MeshInstance3D.new(); mark.mesh = q; mark.material_override = m; _trial.add_child(mark)

func _badge(t: String) -> Label3D:
	var l: Label3D = game.props._label(t, 0.95, Vector3(0, 0.95, 1.0), "#ffffff"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 5; l.outline_render_priority = 4
	l.font = Steel.font; return l

func clear() -> void:
	for c in crates: c.node.queue_free()
	for f in friends: _gone(f)
	crates.clear(); friends.clear(); opened = 0; passed = 0; _next = 7.0; _last = ""; met.clear(); stock = 0; _gap = 0.0

func _gone(f: Dictionary) -> void:
	if f.has("rotor"): game.clocked.erase(f.rotor)
	if f.has("mark"): game.clocked.erase(f.mark.material_override); f.mark.queue_free()
	f.node.queue_free()

func _body(kind: String, parent: Node3D, k: float, nudge: float, order: int) -> Array:
	var m: ShaderMaterial = game.props._sheet(nudge, order)
	var p: MeshInstance3D = game.props._picture(WHAT[kind], m); p.scale = Vector3.ONE * k; parent.add_child(p)
	var o := [p, m]
	if kind == "heli":
		var r := ShaderMaterial.new(); r.shader = load("res://shaders/rotor.gdshader"); r.render_priority = order + 1; game.follow_time(r)
		var q := QuadMesh.new(); q.size = Vector2(4.5, 4.5) * k; q.orientation = PlaneMesh.FACE_Y
		var d := MeshInstance3D.new(); d.mesh = q; d.material_override = r; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(d); d.position = Vector3(0, 0.945, -0.326) * float(WHAT.heli[2]) * 0.89 * k + Vector3(0, 0.25, 0.4) * k; d.rotation_degrees.x = 24.0     # tipped towards the eye, as steep as he painted the rest
		o.push_back(r)
	return o

func _roll_in() -> void:
	game.perf.mark("barrel")
	var both: bool = game.clock > 20.0 and hold.rng.randf() < 0.6
	var bag: Array = ["tank", "rocket", "heli"].filter(func(k): return k != _last)
	if _last == "": bag = ["rocket"] if "--rocket" in OS.get_cmdline_user_args() else ["tank", "rocket"]
	var fresh: Array = bag.filter(func(k): return not k in met)       # first those this run has not met yet
	if not fresh.is_empty(): bag = fresh
	var first: String = bag[hold.rng.randi_range(0, bag.size() - 1)]
	_last = first; met.push_back(first)
	var other: Array = ["tank", "rocket", "heli"].filter(func(k): return k != first)
	var side: float = -1.0 if hold.rng.randf() < 0.5 else 1.0
	for i in (2 if both else 1):
		var kind: String = first if i == 0 else String(other[hold.rng.randi_range(0, 1)])
		var node := Node3D.new(); add_child(node)
		var m: ShaderMaterial = game.props._sheet(0.9, -2)
		var b: MeshInstance3D = game.props._picture(game.world.prize.pictures.barrel, m); b.scale = Vector3.ONE * 1.25; node.add_child(b)
		var top := Node3D.new(); node.add_child(top); top.position = Vector3(0, 1.95, 0)
		var v := _body(kind, top, {"tank": 0.68, "heli": 0.72, "rocket": 0.80}[kind], 1.3, -1)
		if kind == "rocket": v[1].set_shader_parameter("spin", 0.13 * side)      # it leans, so that it never stands like a post
		var l := _badge(""); node.add_child(l)
		var hp: float = _strength() * (2.0 + 0.012 * game.clock)
		crates.push_back({"x": side * 1.75 * (1.0 if i == 0 else -1.0), "z": -46.0, "hp": hp, "max": hp, "kind": kind, "node": node, "sheets": [m, v[1]], "rotor": v[2] if v.size() > 2 else null, "label": l, "flash": 0.0, "heat": 0.0, "sound": 0.0})
	game.audio.play("crate_open", 0.8, -4.0)

## one barrel, on the side where the squad does not stand
func roll(kind: String, effort: float) -> void:
	game.perf.mark("barrel"); met.push_back(kind)
	var side: float = -1.0 if game.squad.x > 0.0 else 1.0
	var node := Node3D.new(); add_child(node)
	var m: ShaderMaterial = game.props._sheet(0.9, -2)
	var b: MeshInstance3D = game.props._picture(game.world.prize.pictures.barrel, m); b.scale = Vector3.ONE * 1.25; node.add_child(b)
	var top := Node3D.new(); node.add_child(top); top.position = Vector3(0, 1.95, 0)
	var sheets := [m]; var rotor = null
	if kind == "double":
		for s: float in [-0.45, 0.45, 0.0]:
			var p: MeshInstance3D = game.props._filmed(game.squad.rank); p.scale = Vector3.ONE * (1.0 if s == 0.0 else 0.84); p.position = Vector3(s, 0.55, 0.05 if s == 0.0 else 0.0); top.add_child(p)
	else:
		var v := _body(kind, top, {"tank": 0.68, "heli": 0.72, "rocket": 0.80}[kind], 1.3, -1); sheets.push_back(v[1])
		if kind == "rocket": v[1].set_shader_parameter("spin", 0.13 * side)
		if v.size() > 2: rotor = v[2]
	var l := _badge(""); node.add_child(l)
	var hp: float = _strength() * effort
	crates.push_back({"x": side * 1.75, "z": -46.0, "hp": hp, "max": hp, "kind": kind, "node": node, "sheets": sheets, "rotor": rotor, "label": l, "flash": 0.0, "heat": 0.0, "sound": 0.0})
	game.audio.play("crate_open", 0.8, -4.0)

## what the rifles deal in a second when every shot lands
func _strength() -> float:
	var s: Squad = game.squad
	return s.total() * float(s.me.rate) * float(s.weapon.rate) * hold._damage() * (1.0 + 0.45 * (float(s.weapon.get("fan", 1)) - 1.0))

func shot(x: float, a: float, b: float, damage: float) -> bool:
	for c in crates:
		if c.hp > 0.0 and absf(x - c.x) < 0.95 and a <= c.z + 0.6 and b >= c.z - 0.6 and c.z > -30.0:
			c.hp -= damage; c.flash = 1.0
			if game.time > c.sound: c.sound = game.time + 0.08; game.audio.play("clank", 0.9 + 0.6 * (1.0 - c.hp / c.max), -9.0)
			return true
	return false

func _reach() -> float: return clampf(game.squad.front - hold.volley.far + 1.2, -27.0, -13.0)

func step(dt: float) -> void:
	_salvo(dt)
	var nobody: bool = game.horde.n == 0 and hold.siege.boss.is_empty()
	for i in range(crates.size() - 1, -1, -1):
		var c: Dictionary = crates[i]
		c.z += dt * (19.0 if c.z < _reach() else (9.0 if hold.siege.state != "fight" else 2.1))          # quickly to where the rifles just reach it, then slowly on
		c.flash = maxf(0.0, c.flash - dt * 8.0)
		c.node.position = Vector3(c.x + 0.05 * c.flash * sin(game.time * 90.0), 0.0, c.z)
		c.heat = maxf(0.0, c.heat - dt * 0.55)
		for m in c.sheets: m.set_shader_parameter("flash", c.flash * 0.35); m.set_shader_parameter("heat", c.heat)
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
		if not (nobody and f.kind != "rocket" and f.t > 1.5 and f.t < float(STAY[f.kind]) - 1.0): f.t += dt          # between two waves the clock of a helper stands still
		if f.kind == "tank": _tank(f, dt)
		elif f.kind == "rocket": _rocket(f, dt)
		else: _heli(f, dt)
		if f.t > float(STAY[f.kind]) + 6.0: _gone(f); friends.remove_at(i)

func _open(c: Dictionary) -> void:
	if "--talk" in OS.get_cmdline_user_args(): print("OPEN %.1f %s" % [game.clock, c.kind])
	opened += 1; game.perf.mark("open-" + c.kind)
	hold.bang(c.x, c.z - 0.6, 1.5 if c.z > -9.0 else 2.1, 0.9, 0.9); hold.hurt(c.x, c.z, 2.6, hold._damage() * 14.0, c.kind)
	game._halt = 0.03; game._punch = 0.8
	game.hud.banner(Words.say("arcade.%s" % c.kind), Color("#ffcf5c"), 0.7)
	game.audio.play("weapon", 0.8, 2.0)
	if c.kind == "double":
		var more: int = game.squad.total(); game.gate_passed(more, game.squad.x, signf(c.x)); return
	if c.kind == "rocket": stock += 2; _from = c.x; return
	for f in friends:                    # the same one again: it stays longer
		if f.kind == c.kind and f.t < float(STAY[f.kind]): f.t = minf(f.t, 1.0); return
	var node := Node3D.new(); add_child(node)
	var v := _body(c.kind, node, 0.84 if c.kind == "heli" else 1.0, 0.0, 1 if c.kind == "heli" else -1)
	var f := {"kind": c.kind, "x": c.x, "z": c.z, "y": 0.0, "t": 0.0, "gun": 0.6, "big": 1.2, "node": node, "sheet": v[1], "kick": 0.0, "side": signf(c.x)}
	if v.size() > 2: f["rotor"] = v[2]
	friends.push_back(f)

## paid for with men: it is here at once
func give(kind: String, side: float) -> void:
	game.hud.banner(Words.say("arcade.%s" % kind), Color("#ffcf5c"), 0.7)
	game.audio.play("weapon", 0.8, 2.0); opened += 1
	if kind == "rocket":
		stock += SALVO; _from = side * 2.2
		return
	var node := Node3D.new(); add_child(node)
	var v := _body(kind, node, 0.84 if kind == "heli" else 1.0, 0.0, 1 if kind == "heli" else -1)
	var f := {"kind": kind, "x": side * 2.2, "z": 1.5, "y": 0.0, "t": 0.0, "gun": 0.6, "big": 1.2, "node": node, "sheet": v[1], "kick": 0.0, "side": side}
	if v.size() > 2: f["rotor"] = v[2]
	friends.push_back(f)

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
	if not f.mark.visible and f.t < LOCK: f.mark.show(); game.audio.play("throw", 0.55, 4.0)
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
		if not f.said: f.said = true; game.audio.play("throw", 1.0, 5.0)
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
	for k in 2: game.fx.quad(p + back * (1.85 + 0.75 * k) + cam.global_basis.z * 0.6, 1.7 - 0.4 * k, 0.16, 6, Color.WHITE)
	game.fx.quad(p + back * 2.0 + cam.global_basis.z * 0.7, 2.0, 0.09, 3, Color("#ffc065"))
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
		f.gun = 1.25
		var at := _biggest(-34.0, f.z - 5.0)
		if at.y < 0.0: at = _thick(-34.0, f.z - 5.0, 1.8)
		if not hold.siege.boss.is_empty() and hold.siege.boss.z > -26.0: at = Vector3(hold.siege.boss.x, 0.0, hold.siege.boss.z)
		if at.y < 0.0: return
		f.kick = 1.0
		var from := Vector3(f.x, 3.1, f.z - 0.9)
		game.fx.quad(from, 1.7, 0.22, 6, Color.WHITE); game.fx.quad(from, 2.6, 0.16, 3, Color("#ffb04a"))
		for q in 4: game.fx.quad(from.lerp(at + Vector3(0, 0.8, 0), 0.25 + 0.2 * q), 0.5, 0.12, 0, Color("#ffd27a"))
		hold.bang(at.x, at.z, 2.3, 0.6, 0.85); hold.hurt(at.x, at.z, 1.5, hold.siege.giant_hp() * 0.85, "tank")

func _heli(f: Dictionary, dt: float) -> void:
	var stay: float = STAY.heli
	var h: Horde = game.horde
	if f.t < stay:
		f.x = lerpf(f.x, 1.5 * sin(f.t * 0.95 + (0.0 if f.side > 0 else PI)), 1.0 - exp(-dt * 2.0)); f.z = move_toward(f.z, -1.2, dt * 13.0); f.y = move_toward(f.y, 3.5, dt * 4.0)
	else: f.z -= dt * (6.0 + 14.0 * (f.t - stay)); f.y += dt * 3.0
	f.node.position = Vector3(f.x, f.y + 0.12 * sin(game.time * 2.3), f.z)
	f.sheet.set_shader_parameter("spin", 0.26 * cos(f.t * 0.95 + (0.0 if f.side > 0 else PI)) * -1.0)
	game.ground.put(f.x + 1.6, 0.02, f.z - 1.4, 4.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.38)
	if f.t < 0.9 or f.t > stay: return
	f.gun -= dt; f.big -= dt
	if f.gun <= 0.0:                    # two guns that rake the column below it
		f.gun = 0.085
		for s in [-1.0, 1.0]:
			if hold.volley.n >= Shots.CAP: break
			hold.volley.shoot(f.x + s * 0.75, 2.4, f.z - 1.5, hold.rng.randf_range(-0.06, 0.06) - s * 0.03, -1.0, hold._hp() * 0.9, 1, 0, 0, 0.0, 30.0, 0.9); hold.volley.who[hold.volley.n - 1] = "heli"
		game.fx.muzzle(f.x + 0.75 * (1.0 if hold.rng.randf() < 0.5 else -1.0), f.y - 0.5, f.z - 0.3, game.shot_color)
		game.audio.play("shot_rapid", 0.8, -3.0)
	if f.big <= 0.0:
		f.big = 1.7
		for s in [-1.0, 1.0]:
			var at := _thick(-32.0, -8.0, 1.5)
			if at.y < 0.0: continue
			for q in 5: game.fx.quad(Vector3(f.x + s * 1.1, f.y - 0.4, f.z).lerp(at + Vector3(0, 0.6, 0), 0.12 + 0.19 * q), 0.55, 0.25 + 0.05 * q, 5, Color("#cfc8bd"))
			hold._booms.push_back([at.x, at.z, 1.7, hold._hp() * 4.0, 0.25 + 0.1 * maxf(0.0, s), "heli"])
		game.audio.play("throw", 1.5, -1.0)
