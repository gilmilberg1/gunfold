class_name Cinders
extends Node3D
## What the demons of Italy do when they fall: now and then the embers of one of them roll down the road, to the side where the squad stands,
## and burn there for a while. Whoever keeps standing in the fire loses men, one after the other.
## The place is marked while the embers are still rolling; there is never more than one fire; and it always lies on one half of the road, so the
## other half stays free. Nothing of the kind while something else is about to strike.

const ROLL := 1.7                 # seconds from the fall to the fire: that long the place is marked
const BURN := 3.0                 # and that long it burns
const R := 1.05                   # how wide, to each side
const GRACE := 0.35               # a foot in the fire for a moment costs nothing
const EACH := 0.55                # then one man for every so many seconds
var hold
var game
var it := {}                      # {x, z, from, t, in_, puff}
var _wait := 0.0
var _pool: MeshInstance3D
var _look: ShaderMaterial

func setup(h) -> void:
	hold = h; game = h.game
	var q := QuadMesh.new(); q.size = Vector2(R * 2.3, R * 2.3); q.orientation = PlaneMesh.FACE_Y
	_look = ShaderMaterial.new(); _look.shader = load("res://shaders/embers.gdshader"); _look.render_priority = -4; game.follow_time(_look)
	_look.set_shader_parameter("lava", load("res://worlds/rome/lava.png"))
	_pool = MeshInstance3D.new(); _pool.mesh = q; _pool.material_override = _look; _pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_pool); _pool.hide()

func clear() -> void: it = {}; _wait = 1.5; _pool.hide()
func warm(on: bool) -> void:
	_pool.visible = on; _pool.position = Vector3(0, 0.03, -8); _look.set_shader_parameter("life", 0.7)
	if not on: clear()

## is there fire, or will there be?
func burning() -> bool: return not it.is_empty()
## does it lie where a squad standing at x would stand in it? 
func at(x: float) -> bool: return not it.is_empty() and absf(it.x - x) < game.squad.half + R * 0.95

func fell(x: float, z: float) -> void:
	if burning() or _wait > 0.0 or z > -5.0 or z < -26.0 or hold.siege.state != "fight" or hold.siege.wave < 2: return
	if not hold._balls.is_empty() or hold._brutes.any(func(b): return b.state != "come") or (hold.siege._queue.is_empty() and game.horde.n < 6): return
	var s: Squad = game.squad
	var side: float = signf(s.x) if absf(s.x) > 0.25 else (1.0 if hold.rng.randf() < 0.5 else -1.0)
	it = {"x": side * clampf(absf(s.x) + 0.3, 1.45, 2.3), "z": clampf(s.front + 0.9, -2.0, 0.8), "from": Vector3(x, 0.4, z), "t": 0.0, "in_": 0.0, "puff": 0.0}
	_look.set_shader_parameter("seed", hold.rng.randf()); _look.set_shader_parameter("life", 0.0); _look.set_shader_parameter("fill", 0.0)
	_pool.position = Vector3(it.x, 0.035, it.z); _pool.show()
	game.audio.play("throw", 0.8, -1.0); hold._warn("cinder")

func step(dt: float) -> void:
	if it.is_empty(): _wait -= dt; return
	it.t += dt; it.puff -= dt
	var k: float = it.t / ROLL
	if k < 1.0:
		_look.set_shader_parameter("fill", k)
		var p: Vector3 = it.from.lerp(Vector3(it.x, 0.35, it.z), k * (0.55 + 0.45 * k)) + Vector3(0, 0.5 * absf(sin(k * 11.0)) * (1.0 - k), 0)
		if it.puff <= 0.0: it.puff = 0.04; game.fx.quad(p, 0.8, 0.26, 6, Color.WHITE)
		return
	if it.puff < 1.0 and not it.has("lit"): it["lit"] = true; game.fx.quad(Vector3(it.x, 0.9, it.z), 2.6, 0.4, 6, Color.WHITE); game.audio.play("boom", 1.5, -8.0)
	var left: float = 1.0 - (it.t - ROLL) / BURN
	if left <= 0.0: it = {}; _wait = lerpf(4.2, 2.4, clampf((hold.siege.wave - 2) / 4.0, 0.0, 1.0)); _pool.hide(); return
	_look.set_shader_parameter("life", left)
	var tall := smoothstep(0.0, 0.25, left) * smoothstep(1.0, 0.92, left)
	if tall > 0.05: for f in [[-0.42, -0.35, 0.80, 0.31], [0.40, -0.12, 0.95, 0.77], [-0.12, 0.42, 0.62, 0.13]]: game.street.extra.push_back([it.x + f[0], it.z + f[1], f[2] * tall, f[3]])
	if left < 0.12: return
	var s: Squad = game.squad
	var in_: Array = []
	for u in s.n: if Vector2(s.ux[u] - it.x, s.uz[u] - it.z).length() < R * 0.88: in_.push_back(u)
	if in_.is_empty(): it.in_ = maxf(0.0, it.in_ - dt); return
	it.in_ += dt
	if it.in_ < GRACE + EACH: return
	it.in_ -= EACH
	if s.total() <= 1 or hold.extras.takes(Vector3(it.x, 0.0, it.z)): return
	in_.sort(); in_.reverse()
	for u in in_.slice(0, maxi(1, roundi(s.total() * 0.05))): if s.total() > 1: hold._take_from_line("cinder", u)
