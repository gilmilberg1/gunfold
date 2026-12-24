class_name Boss
extends Node3D
## The big one at the end: walks in, throws, calls for help, and gets angry at half health.

const HOLD := -13.0
var game
var alive := false
var x := 0.0
var z := -44.0
var hp := 1.0
var hp_max := 1.0
var hit := 0.0
var clock := 0.0
var angry := false
var mesh: CrowdMesh
var info: Dictionary
var balls: Array[Dictionary] = []
var _balls_mesh: CrowdMesh
var _calls := 0
var _grow := 1.0

func setup(g, world: Dictionary, mat: ShaderMaterial) -> void:
	game = g
	info = world.boss
	var m: ShaderMaterial = game.follow_time(mat.duplicate())
	m.set_shader_parameter("hop", 0.05)
	m.set_shader_parameter("squash", 0.07)
	m.set_shader_parameter("hit_color", Color(1.0, 0.75, 0.6))
	if info.has("cards"):
		mesh = Cards.make(game, self, info.cards, 1, -2)
	elif world.has("monster_people"):
		var path: String = world.monster_people + "foe_2_0.vmesh"
		mesh = CrowdMesh.make(self, VMesh.load_mesh(path).mesh, VMesh.skin(game, path, world.monster_people + "foe_2.webp", "charger"), 1)
	else:
		mesh = CrowdMesh.make(self, GMesh.load_mesh(info.mesh), m, 1)
	var ball := SphereMesh.new()
	ball.radial_segments = 14; ball.rings = 8; ball.radius = 0.5; ball.height = 1.0
	var bm: ShaderMaterial = game.follow_time(mat.duplicate())
	bm.set_shader_parameter("hop", 0.0)
	_balls_mesh = CrowdMesh.make(self, _tinted(ball), bm, 12)

func _tinted(src: PrimitiveMesh) -> ArrayMesh:
	var a := src.get_mesh_arrays()
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	if game.world.has("baked"):
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in n: v[i] *= 0.92 + 0.16 * sin(v[i].x * 9.0 + 1.0) * cos(v[i].y * 8.0) + 0.1 * sin(v[i].z * 11.0 + v[i].x * 5.0)
		a[Mesh.ARRAY_VERTEX] = v
	var c := PackedColorArray(); c.resize(n); c.fill(Color(1, 1, 1, 1))
	if game.world.has("baked"):          # a rock, with its own light and dark side
		for i in n: c[i] = Color("#8d867c") * (0.45 + 0.6 * maxf(0.0, a[Mesh.ARRAY_NORMAL][i].dot(Vector3(-0.45, 0.72, 0.5).normalized())))
	var u := PackedVector2Array(); u.resize(n); u.fill(Vector2(-1, 0))
	a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func clear() -> void:
	alive = false
	balls.clear()

func enter(health: float) -> void:
	alive = true; x = 0.0; z = -40.0; hp = health; hp_max = health; hit = 0.0; clock = 0.0; angry = false; _calls = 0; _grow = 1.0
	game.audio.play("roar")
	game.fx.shake(0.5)

func shot(sx: float, sz: float, damage: float) -> bool:
	if not alive or absf(sx - x) > 0.62 * info.size or sz > z + 1.2 or sz < z - 1.0:
		return false
	hurt(damage)
	return true

func hurt(damage: float) -> void:
	if not alive: return
	hp -= damage
	hit = minf(1.0, hit + 0.22)
	game.audio.play("squish", game.rng.randf_range(0.6, 0.75), -8.0)
	if not angry and hp < hp_max * 0.5:
		angry = true
		game.audio.play("roar", 1.15)
		game.fx.shake(0.6)
		game.hud.banner(Words.say("angry"), Color(info.color))
	if hp <= 0.0:
		alive = false
		balls.clear()
		game.boss_down(Vector3(x, 1.8, z))

func step(dt: float) -> void:
	if alive:
		hit = maxf(0.0, hit - dt * 5.0)
		if z < HOLD:
			z = minf(HOLD, z + dt * 6.5)
		else:
			z += dt * (0.34 if angry else 0.16)      # never stops coming
			clock += dt
			x = sin(clock * 0.55) * 1.5
			var every := 2.4 if angry else 3.0
			if fmod(clock, every) < dt:
				_calls += 1
				_throw(2 if angry else 1)
				if _calls % 3 == 1:
					game.horde.spawn_group("fast" if angry else "small", 14 if angry else 12, 3, z - 1.0)
		if z > game.squad.front - 1.2:
			game.crew_wiped()
	var i := balls.size() - 1
	while i >= 0:
		var b: Dictionary = balls[i]
		b.t += dt / b.life
		if b.t >= 1.0:
			balls.remove_at(i)
			_land(b)
		i -= 1

func _throw(count: int) -> void:
	game.audio.play("throw")
	for k in count:
		var to := Vector3(clampf(game.squad.x + game.rng.randf_range(-1.0, 1.0), -2.6, 2.6) if k == 0 else game.rng.randf_range(-2.6, 2.6), 0.0, game.rng.randf_range(-0.6, 1.0))
		var life := 1.15 if angry else 1.45
		balls.push_back({"from": Vector3(x + (1.0 if k % 2 == 0 else -1.0) * 2.0, 3.0, z + 1.0), "to": to, "t": 0.0, "life": life})
		game.fx.quad(to + Vector3(0, 0.06, 0), 1.25, life, 4, Color("#ff5a3c"))

func _land(b: Dictionary) -> void:
	var p: Vector3 = b.to
	if info.has("rock"):
		for k in 3: game.fx.quad(p + Vector3((k - 1) * 0.6, 0.5, 0.2), 1.9, 0.7, 5, Color("#a59d92"))
	game.fx.splash(p + Vector3(0, 0.4, 0), 1.7, info.tile, Color(info.throw_color))
	game.fx.quad(p + Vector3(0, 0.05, 0), 1.7, 0.4, 2, Color(info.throw_color))
	game.audio.play("splat")
	game.fx.shake(0.4)
	game.crew_blast(p.x, p.z, 1.15, maxi(2, int(game.squad.n * 0.12)))

func draw() -> void:
	mesh.begin()
	if alive:
		if info.has("cards"): mesh.put(x, 0.02, z, info.size, 1.0, 0.0, 0.0, hit * 0.45, 0.3, 5.6 if angry else 4.0)
		else: mesh.put(x, 0.02, z, info.size, 1.0, -x * 0.04, info.tile, hit * 0.5, 0.0, 4.6 if angry else 3.0)
		game.ground.put(x, 0.02, z + 0.4, info.size * 1.35, 1.0, 0.0, 0.25, 0.05, 0.08, 0.7)
	mesh.finish()
	_balls_mesh.begin()
	for b in balls:
		var k: float = b.t
		var p: Vector3 = b.from.lerp(b.to, k)
		_balls_mesh.put(p.x, p.y + sin(k * PI) * 3.2, p.z, 1.0 + 0.2 * sin(k * 20.0), 1.0, 0.0, info.tile, 0.0, 0.0, 8.0)
	_balls_mesh.finish()
