extends Arcade
## BLAST: few shells, a dense horde, fuel in the middle of it. Hold a finger down to aim, let go to fire.
## Barrels and trucks roll slower than the demons walk, so the crowd keeps closing around them and thinning out again:
## the act is choosing the place and the moment. A shell that brings down `need` demons earns another shell.

const SHELL_R := 1.75
const FLIGHT := 0.62
const LINK_WAIT := 0.17         # one explosion lights the next after this long, so that the chain can be watched
const FUEL := {"keg": {"r": 2.1, "speed": 1.75, "size": 0.56}, "barrel": {"r": 2.7, "speed": 1.05, "size": 0.78}, "truck": {"r": 4.3, "speed": 0.8, "size": 1.0}}     # a keg is rolled along by the crowd itself

var shells := 5
var need := 20
var fuel: Array = []            # {kind, x, z, node, mat, lit}
var flying: Array = []          # {from, to, t, node, shell}
var bangs: Array = []           # {t, x, z, r, link, shell}
var _next_z := 0.0              # how far the horde is already laid out
var _laid := 0
var _aim := false
var _at := Vector3(0, 0, -20)
var _wait := 0.0
var _longest := 0
var _most := 0
var _last := {}
var _circle: MeshInstance3D
var _ring: ShaderMaterial
var _dots: CrowdMesh
var _count: Label3D
var _rack: Control
var _hand := 0.0
var _finale := 0.0

class Rack extends Control:
	var n := 0
	var lit := 0.0
	var need := 20
	var got := -1
	func _process(dt: float) -> void: lit = maxf(0.0, lit - dt * 1.6); queue_redraw()
	func _draw() -> void:
		var w := 46.0
		var many := maxi(n, 5)
		for i in many:
			var c := Vector2(size.x * 0.5 + (i - (many - 1) * 0.5) * w, 40)
			var on := i < n
			var grow := 1.0 + (0.5 * lit if i == n - 1 else 0.0)
			var pts := PackedVector2Array()
			for p in [Vector2(-11, 26), Vector2(-11, -6), Vector2(-8, -17), Vector2(0, -27), Vector2(8, -17), Vector2(11, -6), Vector2(11, 26)]: pts.push_back(c + p * grow)
			draw_colored_polygon(pts, Color("#ffb52e") if on else Color(0.05, 0.06, 0.07, 0.55))
			if on:
				draw_rect(Rect2(c + Vector2(-11, 12) * grow, Vector2(22, 7) * grow), Color("#8a4d08"))
				draw_rect(Rect2(c + Vector2(-7, -4) * grow, Vector2(4, 26) * grow), Color(1, 1, 1, 0.45))

func setup(g, name: String) -> void:
	super(g, name)
	eye = Vector3(0, 9.6, 9.6)
	_ring = ShaderMaterial.new(); _ring.shader = load("res://shaders/zone.gdshader"); _ring.render_priority = -2
	_ring.set_shader_parameter("radius", SHELL_R); g.follow_time(_ring)
	var q := QuadMesh.new(); q.size = Vector2(SHELL_R, SHELL_R) * 2.1; q.orientation = PlaneMesh.FACE_Y
	_circle = MeshInstance3D.new(); _circle.mesh = q; _circle.material_override = _ring; add_child(_circle)
	var ball := SphereMesh.new(); ball.radius = 0.5; ball.height = 1.0; ball.radial_segments = 10; ball.rings = 5
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("#fff1c9")
	_dots = CrowdMesh.make(self, ball, m, 40)
	_count = game.props._label("", 1.2, Vector3.ZERO, "#fff1c9"); _count.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _count.no_depth_test = true; add_child(_count)
	_rack = Rack.new(); _rack.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(_rack)
	_rack.anchor_left = 0.0; _rack.anchor_right = 1.0; _rack.anchor_top = 1.0; _rack.anchor_bottom = 1.0; _rack.offset_top = -128; _rack.offset_bottom = -40

func begin() -> void:
	for f in fuel: f.node.queue_free(); game.clocked.erase(f.ring)
	for f in flying: f.node.queue_free()
	fuel.clear(); flying.clear(); bangs.clear()
	shells = 5; need = 20; _aim = false; _wait = 0.0; _longest = 0; _most = 0; _last = {}; _hand = 0.0; _finale = 0.0
	super()
	var w: Dictionary = game.squad.weapon.duplicate(); w.rate = 0.55; game.squad.weapon = w      # the three on the line only pick off strays
	_next_z = -19.0; _laid = 0
	while _next_z > -58.0: _lay()

## the next clump of the horde, with fuel in or just ahead of it
func _lay() -> void:
	var cx := rng.randf_range(-1.5, 1.5)
	var count := 17 + mini(_laid, 14) + rng.randi_range(0, 5)
	var deep := rng.randf_range(2.6, 4.4)
	var wide := rng.randf_range(1.5, 2.3)
	var pace := 1.75 * rng.randf_range(0.84, 1.2)          # clumps catch up with each other: waiting can pay
	for i in count:
		var a := i * 2.4
		var r := sqrt((i + 0.5) / count)
		var x := clampf(cx + cos(a) * r * wide + rng.randf_range(-0.2, 0.2), -3.1, 3.1)
		game.horde.spawn("small", x, _next_z + sin(a) * r * deep + rng.randf_range(-0.2, 0.2), 1.0)
		if game.horde.n > 0:
			var h: Horde = game.horde
			h.speed[h.n - 1] = pace * rng.randf_range(0.95, 1.05)
			h.tag[h.n - 1] = 1; h.home[h.n - 1] = x
	var kind := "truck" if _laid % 4 == 2 else "barrel"
	_put(kind, clampf(cx + rng.randf_range(-1.3, 1.3), -2.3, 2.3), _next_z + rng.randf_range(2.0, 5.5))
	if _laid % 3 != 1: _put("barrel", clampf(-cx + rng.randf_range(-1.0, 1.0), -2.8, 2.8), _next_z + rng.randf_range(-4.0, -1.0))
	for i in rng.randi_range(1, 2): _put("keg", clampf(cx + rng.randf_range(-wide, wide), -2.9, 2.9), _next_z + rng.randf_range(-deep, deep))
	_laid += 1
	_next_z -= rng.randf_range(7.0, 9.4)

func _put(kind: String, x: float, z: float) -> void:
	for f in fuel:
		if absf(f.z - z) < 1.3 and absf(f.x - x) < 1.4: x = clampf(x + (1.7 if f.x < x else -1.7), -2.8, 2.8)
	var node := Node3D.new(); add_child(node)
	var m: ShaderMaterial = game.props._sheet(0.8, -2)
	var look: Array = game.world.trial.truck if kind == "truck" else game.world.prize.pictures.barrel
	node.add_child(game.props._picture(look, m))
	node.get_child(0).scale = Vector3.ONE * float(FUEL[kind].size)
	var r: float = FUEL[kind].r
	var ring := ShaderMaterial.new(); ring.shader = load("res://shaders/zone.gdshader"); ring.render_priority = -3; ring.set_shader_parameter("radius", r); ring.set_shader_parameter("seen", 0.0); game.follow_time(ring)
	var q := QuadMesh.new(); q.size = Vector2(r, r) * 2.1; q.orientation = PlaneMesh.FACE_Y
	var disc := MeshInstance3D.new(); disc.mesh = q; disc.material_override = ring; disc.position.y = 0.04; node.add_child(disc)
	fuel.push_back({"kind": kind, "x": x, "z": z, "node": node, "ring": ring, "lit": false, "r": r, "seen": 0.0})

func input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.index == 0:
		if e.pressed: _aim = true; _move(e.position)
		elif _aim: _aim = false; _fire()
	elif e is InputEventScreenDrag and e.index == 0 and _aim: _move(e.position)

## the mark stands well above the finger, so that the hand never covers it
func _move(at: Vector2) -> void:
	var p := ground(Vector2(at.x, at.y - 230.0))
	_at = Vector3(clampf(p.x, -3.3, 3.3), 0, clampf(p.z, -52.0, -4.0))

func _fire() -> void:
	if shells <= 0 or _wait > 0.0 or over != "": return
	acted = true
	shells -= 1
	_wait = 0.45
	var ball := MeshInstance3D.new(); ball.mesh = _dots.multimesh.mesh; ball.material_override = _dots.material_override; add_child(ball)
	var from := Vector3(game.squad.x, 1.7, game.squad.front)
	flying.push_back({"from": from, "to": _at, "t": 0.0, "node": ball, "shell": {"kills": 0, "links": 0, "points": 0, "open": 1, "z": _at.z, "x": _at.x}})
	for i in game.squad.n: game.squad.recoil[i] = 1.0
	game.fx.quad(from, 1.6, 0.16, 0, Color("#ffd27a")); game.fx.shake(0.2)
	game.audio.play("shot_plasma", 0.6, 8.0); game.audio.play("throw", 1.2)
	Input.vibrate_handheld(25)

static func arc(from: Vector3, to: Vector3, k: float) -> Vector3:
	return from.lerp(to, k) + Vector3(0, sin(k * PI) * (2.0 + from.distance_to(to) * 0.14), 0)

func step(dt: float) -> void:
	var playing: bool = game.state == "play"
	_wait -= dt
	var h: Horde = game.horde
	h.rush = (1.0 + minf(1.1, game.clock * 0.011)) * (0.6 if _aim and playing else 1.0)
	if not playing: h.rush = 1.0
	_next_z += dt * h.rush * 1.75
	if playing and _next_z > -56.0: _lay()
	for i in range(fuel.size() - 1, -1, -1):
		var f: Dictionary = fuel[i]
		f.z += dt * h.rush * float(FUEL[f.kind].speed)
		f.node.position = Vector3(f.x, 0, f.z)
		var near_: bool = _aim and not f.lit and Vector2(f.x - _at.x, f.z - _at.z).length() < SHELL_R + 0.45
		f.seen = move_toward(f.seen, 1.0 if near_ or f.lit else 0.0, dt * 9.0)
		f.ring.set_shader_parameter("seen", f.seen); f.ring.set_shader_parameter("heat", 1.0 if f.lit else 0.35)
		if f.kind == "truck": for k in 3: game.ground.put(f.x + 0.3, 0.025, f.z - 0.2 - k * 1.1, 3.3, 1.0, 0.0, 1.0, 0.0, 0.0, 0.5)
		else: game.ground.put(f.x, 0.02, f.z + 0.1, 2.7 * float(FUEL[f.kind].size), 1.0, 0.0, 1.0, 0.0, 0.0, 0.6)
		if f.z > 3.0: _drop(i)
	for i in range(flying.size() - 1, -1, -1):
		var s: Dictionary = flying[i]
		s.t += dt / FLIGHT
		s.node.position = arc(s.from, s.to, minf(1.0, s.t)); s.node.scale = Vector3.ONE * 0.42
		if game.time - float(s.get("puff", 0.0)) > 0.035: s.puff = game.time; game.fx.quad(s.node.position, 0.8, 0.5, 5, Color("#cbbca8"))
		if s.t >= 1.0:
			s.node.queue_free(); flying.remove_at(i)
			bangs.push_back({"t": 0.0, "x": s.to.x, "z": s.to.z, "r": SHELL_R, "link": 1, "shell": s.shell})
	var i := 0
	while i < bangs.size():
		bangs[i].t -= dt
		if bangs[i].t <= 0.0:
			var b: Dictionary = bangs[i]
			bangs.remove_at(i); _burst(b)
			continue
		i += 1
	_stand_guard(dt)
	_mark()
	if playing and shells <= 0 and flying.is_empty() and bangs.is_empty():
		_finale += dt
		if _finale > 0.7: end("empty")

func _drop(i: int) -> void:
	game.clocked.erase(fuel[i].ring); fuel[i].node.queue_free(); fuel.remove_at(i)

## one link of the chain
func _burst(b: Dictionary) -> void:
	var s: Dictionary = b.shell
	s.links = maxi(s.links, b.link)
	var r: float = b.r * (1.0 + 0.09 * mini(b.link - 1, 8))      # every link is bigger than the one before
	bang(b.x, b.z, r, 0.8 + 0.12 * b.link, 1.15 - 0.05 * mini(b.link, 9))
	game._halt = 0.035 + 0.012 * mini(b.link, 6)
	Input.vibrate_handheld(30 + 8 * mini(b.link, 8))
	for i in range(fuel.size() - 1, -1, -1):
		var f: Dictionary = fuel[i]
		if not f.lit and Vector2(f.x - b.x, f.z - b.z).length() < r + (0.9 if f.kind == "truck" else 0.45):
			f.lit = true; s.open += 1
			bangs.push_back({"t": LINK_WAIT, "x": f.x, "z": f.z, "r": f.r, "link": b.link + 1, "shell": s, "fuel": f})
	if b.has("fuel"):
		var at := fuel.find(b.fuel)
		if at >= 0: _drop(at)
	var down := strike(b.x, b.z, r, 9999.0)
	s.kills += down
	var points: int = down * 10 * int(b.link)
	s.points += points
	if points > 0: gain(points)
	if points > 0 and b.link >= int(s.get("said", 0)):
		s.said = b.link
		s.slot = pop(Vector3(b.x, 1.6, b.z), str(points) if b.link == 1 else Words.say("arcade.link", b.link), 0.85 + 0.09 * mini(b.link, 7), Color.WHITE if b.link == 1 else Color("#ffcf5c").lerp(Color("#ff6a3a"), minf(1.0, (b.link - 2) / 5.0)), 0.9, int(s.get("slot", -1)) if b.link > 1 else -1)
	if b.link >= 3: game._slow = maxf(game._slow, 0.10)
	s.open -= 1
	if s.open <= 0: _settle(s)

## the chain has burnt out: was it enough for another shell?
func _settle(s: Dictionary) -> void:
	_last = s
	if "--talk" in OS.get_cmdline_user_args(): print("SHELL %.1f links %d kills %d" % [game.clock, s.links, s.kills])
	_longest = maxi(_longest, s.links); _most = maxi(_most, s.kills)
	if s.kills >= need:
		shells += 1; need += 2; _rack.lit = 1.0
		game.hud.banner(Words.say("arcade.free_shell"), Color("#ffcf5c"), 0.45)
		game.audio.play("double", 1.0 + 0.03 * s.links, 2.0)
	elif s.kills >= need - 5:
		pop(Vector3(s.x, 3.2, s.z), Words.say("arcade.of", [s.kills, need]), 1.1, Color("#c9d3da"), 1.2)
		game.audio.play("tick", 0.6, 4.0)

## the three on the line turn to whoever comes nearest
func _stand_guard(dt: float) -> void:
	var h: Horde = game.horde
	var z := -17.0
	var x := 0.0
	for i in h.n:
		if h.pz[i] > z: z = h.pz[i]; x = h.px[i]
	for i in h.n:
		if h.pz[i] > -7.0: h.tag[i] = 0          # close enough to go for them
	var s: Squad = game.squad
	s.firing = z > -16.0 and game.state == "play"
	s.want_x = move_toward(s.want_x, clampf(x, -s.limit(), s.limit()), dt * 5.0)

## where the shell would come down, how it would fly, and how many stand there now
func _mark() -> void:
	var on: bool = _aim and game.state == "play" and shells > 0
	var teach: bool = not acted and game.state == "play" and not _aim
	_dots.begin(); _circle.visible = on or teach; _count.visible = on
	if teach:                      # a mark that shows itself once: it is dragged into the crowd and let go
		_hand += 0.016
		var k := clampf(fmod(_hand, 2.2) / 1.2, 0.0, 1.0)
		_show(Vector3(lerpf(0.0, 0.5, k), 0, lerpf(-8.0, -20.0, smoothstep(0.0, 1.0, k))))
	elif on: _show(_at)
	_dots.finish()

func _show(at: Vector3) -> void:
	_circle.position = Vector3(at.x, 0.06, at.z)
	var n := 0
	var h: Horde = game.horde
	for i in h.n:
		if Vector2(h.px[i] - at.x, h.pz[i] + h.speed[i] * h.rush * FLIGHT - at.z).length() < SHELL_R + 0.25: n += 1
	_ring.set_shader_parameter("heat", clampf(n / 14.0, 0.0, 1.0))
	_count.text = str(n) if n > 0 else ""
	_count.position = at + Vector3(0, 3.0, 0)
	_count.scale = Vector3.ONE * clampf((12.0 - at.z) / 22.0, 0.7, 2.2)
	var from := Vector3(game.squad.x, 1.7, game.squad.front)
	for i in 26:
		var k := fposmod(i / 26.0 + game.time * 0.4, 1.0)
		var p := arc(from, at, k)
		_dots.put(p.x, p.y, p.z, 0.15 + 0.17 * k, 1.0, 0.0, 0, 0, 0, 0)

func draw() -> void:
	_rack.n = shells; _rack.need = need
	game.hud.bar.value = 0.0 if _last.is_empty() else clampf(float(_last.kills) / need, 0.0, 1.0)

func near() -> String:
	if over == "empty" and not _last.is_empty() and _last.kills < need: return Words.say("arcade.short", need - _last.kills)
	return Words.say("arcade.last_stand", shells) if shells > 0 else ""

func rows() -> Array: return [["arcade.chain", str(_longest)], ["arcade.one_shell", str(_most)]]

## whoever gets past the shells takes one of the three with him
func touched(i: int) -> void:
	var h: Horde = game.horde
	var u: int = game.squad.nearest(h.px[i], h.pz[i])
	if u < 0 or absf(game.squad.ux[u] - h.px[i]) + absf(game.squad.uz[u] - h.pz[i]) > 1.25: return
	h.hp[i] = 0.0
	if h.dead.size() < 48: h.dead.push_back([h.px[i], h.pz[i], h.size[i], h.phase[i], 9.0, 0.0])
	game._lose_robot(u); game._halt = 0.08

# ---- the test pilot: looks at a number of places, takes the best one it saw, with an unsteady hand
var _think := 0.0
func auto(dt: float) -> void:
	if "--talk" in OS.get_cmdline_user_args() and game.clock > _said + 5.0: _said = game.clock; print("BLAST %.0f there %d men %d fuel %d" % [game.clock, game.horde.n, game.squad.n, fuel.size()])
	if _aim: _at = _at.lerp(_want, 1.0 - exp(-dt * 9.0))
	_think -= dt
	if _think > 0.0: return
	var sk: float = game.pilot.skill
	if _aim: _aim = false; _at = _want + Vector3(rng.randfn(0, 0.45) / sk, 0, rng.randfn(0, 0.8) / sk); _fire(); _think = 1.2; return
	var h: Horde = game.horde
	var top := 0.0
	var closest := -99.0
	for i in h.n: closest = maxf(closest, h.pz[i])
	for t in int(26 * sk):
		var p := Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-40, -6))
		if t < fuel.size(): p = Vector3(fuel[t].x, 0, fuel[t].z)
		var v := _worth(p)
		if v > top: top = v; _want = p
	if top >= need * (0.95 if sk < 1.0 else 1.25) or (closest > -7.5 and top > 5.0): _aim = true; _think = 0.55
	else: _think = 0.25

func _worth(p: Vector3) -> float:
	var v := 0.0
	var spots := [[p.x, p.z, SHELL_R, 0.0]]
	var seen := {}
	var hitset := {}
	while not spots.is_empty():
		var s: Array = spots.pop_front()
		for k in fuel.size():
			if not seen.has(k) and Vector2(fuel[k].x - s[0], fuel[k].z - s[1]).length() < s[2] + 0.4: seen[k] = true; spots.push_back([fuel[k].x, fuel[k].z, fuel[k].r * (1.0 + 0.09 * seen.size()), 0.0])
		for i in game.horde.n:
			if Vector2(game.horde.px[i] - s[0], game.horde.pz[i] + 1.0 - s[1]).length() < s[2] and not hitset.has(i): hitset[i] = true; v += 0.85
	return v
var _said := 0.0
var _want := Vector3(0, 0, -20)
