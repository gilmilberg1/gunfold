class_name Squad
extends Node3D
## The robots: formation, dragging, automatic fire.

signal fired(x: float, y: float, z: float)

const SHOWN := 48
const REAR := 1.75

var game
var n := 0               # robots on screen
var extra := 0           # beyond what fits on the street; they add damage instead
var x := 0.0
var want_x := 0.0
var vel := 0.0
var front := -1.5
var half := 1.0
var spacing := 1.0
var size := 1.0
var weapon: Dictionary
var weapon_id := ""
var firing := true
var ux := PackedFloat32Array()
var uz := PackedFloat32Array()
var phase := PackedFloat32Array()
var recoil := PackedFloat32Array()
var glow := PackedFloat32Array()
var cool := PackedFloat32Array()
var slots := PackedVector2Array()
var meshes := {}
var _cz := 0.0

func setup(g, world: Dictionary, mat: Material) -> void:
	game = g
	ux.resize(SHOWN); uz.resize(SHOWN); phase.resize(SHOWN); recoil.resize(SHOWN); glow.resize(SHOWN); cool.resize(SHOWN)
	for id in world.weapons:
		var gun: String = world.weapons[id].gun
		meshes[gun] = [
			CrowdMesh.make(self, GMesh.load_mesh(world.crew.mesh % [gun, 0]), mat, 14),
			CrowdMesh.make(self, GMesh.load_mesh(world.crew.mesh % [gun, 1]), mat, SHOWN)]
	# triangular lattice, nearest places first, a little wider than deep
	var all: Array[Vector2] = []
	for r in range(-6, 7):
		for c in range(-6, 7):
			all.push_back(Vector2(c + (0.5 if r % 2 != 0 else 0.0), r * 0.87))
	all.sort_custom(func(a, b): return Vector2(a.x * 0.92, a.y * 1.12).length_squared() + a.y * 0.02 + a.x * 0.001 < Vector2(b.x * 0.92, b.y * 1.12).length_squared() + b.y * 0.02 + b.x * 0.001)
	for i in SHOWN:
		slots.push_back(all[i])

func reset(count: int, weapon_name: String) -> void:
	n = 0; extra = 0; x = 0.0; want_x = 0.0; vel = 0.0; firing = true
	arm(weapon_name)
	add(count)
	for i in n:
		glow[i] = 0.0
		ux[i] = slots[i].x * spacing; uz[i] = _cz + slots[i].y * spacing

func total() -> int:
	return n + extra

func arm(id: String) -> void:
	weapon_id = id
	weapon = game.world.weapons[id]

func add(count: int) -> void:
	for i in count:
		if n >= SHOWN:
			extra += count - i
			break
		var src: int = game.rng.randi_range(0, maxi(0, n - 1))
		ux[n] = ux[src] if n > 0 else x
		uz[n] = uz[src] if n > 0 else 0.5
		phase[n] = game.rng.randf(); recoil[n] = 0.0; glow[n] = 1.0; cool[n] = game.rng.randf() * 0.4
		n += 1
	_measure()

func lose_at(i: int) -> void:
	if n <= 0:
		return
	if extra > 0:
		extra -= 1
		return
	n -= 1
	ux[i] = ux[n]; uz[i] = uz[n]; phase[i] = phase[n]; recoil[i] = recoil[n]; glow[i] = glow[n]; cool[i] = cool[n]
	_measure()

func nearest(px: float, pz: float) -> int:
	var best := -1
	var bd := 1e9
	for i in n:
		var d := (ux[i] - px) * (ux[i] - px) + (uz[i] - pz) * (uz[i] - pz)
		if d < bd:
			bd = d; best = i
	return best

func _measure() -> void:
	var k := clampf((n - 8) / 32.0, 0.0, 1.0)
	spacing = lerpf(1.04, 0.66, sqrt(k))
	size = lerpf(1.0, 0.76, sqrt(k))
	half = 0.35
	var top := 0.0
	var bot := 0.0
	for i in n:
		half = maxf(half, absf(slots[i].x) * spacing + 0.3)
		top = minf(top, slots[i].y * spacing); bot = maxf(bot, slots[i].y * spacing)
	_cz = minf(REAR - bot, 0.35)
	front = _cz + top - 0.75

func limit() -> float:
	return maxf(0.5, 2.8 - half * 0.8)     # what the narrow end of the screen shows

func step(dt: float) -> void:
	want_x = clampf(want_x, -limit(), limit())
	var before := x
	x = lerpf(x, want_x, 1.0 - exp(-dt * 16.0))
	vel = lerpf(vel, (x - before) / maxf(dt, 0.001), 1.0 - exp(-dt * 12.0))
	var rate: float = weapon.rate
	var load := n * rate
	var boost := 1.0
	if load > 78.0:             # keep the number of shots in the air bounded
		boost = load / 78.0
		rate /= boost
	boost *= float(total()) / maxf(1.0, n)
	var follow := 1.0 - exp(-dt * 11.0)
	var every := 1.0 / rate
	var damage: float = weapon.damage * boost
	for i in n:
		var s := slots[i]
		ux[i] += (x + s.x * spacing - ux[i]) * follow
		uz[i] += (_cz + s.y * spacing - uz[i]) * follow
		recoil[i] = maxf(0.0, recoil[i] - dt * 9.0)
		glow[i] = maxf(0.0, glow[i] - dt * 2.6)
		cool[i] -= dt
		if firing and cool[i] <= 0.0:
			cool[i] += every
			if cool[i] < 0.0: cool[i] = every * game.rng.randf()
			recoil[i] = 1.0
			var mx := ux[i] + 0.1 * size
			var mz := uz[i] - 1.05 * size
			game.shots.fire(mx, 1.0 * size, mz, game.rng.randf_range(-weapon.spread, weapon.spread), damage)
			fired.emit(mx, 1.0 * size, mz)

func draw() -> void:
	var lean := clampf(vel * 0.13, -1.0, 1.0)
	var sh: CrowdMesh = game.ground
	for gun in meshes:
		for m in meshes[gun]: m.begin()
	var pair: Array = meshes[weapon.gun]
	var m: CrowdMesh = pair[0] if n <= 13 else pair[1]
	for i in n:
		m.put(ux[i], 0.02, uz[i], size, 1.0, -lean * 0.12, phase[i], recoil[i], lean, glow[i])
		sh.put(ux[i], 0.03, uz[i], size * 1.55, 1.0, 0.0, 0.0, 0.16, 0.24, 0.6)
	for gun in meshes:
		for q in meshes[gun]: q.finish()
