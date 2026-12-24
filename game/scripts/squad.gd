class_name Squad
extends Node3D
## The robots: formation, dragging, automatic fire.

signal fired(x: float, y: float, z: float)

const SHOWN := 72
const REAR := 2.3
const MOST_SHOTS := 150.0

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
var muzzle_y := 1.0
var muzzle_x := 0.1
var _cz := 0.0
var back := 0.6
var _mat: ShaderMaterial
var kinds := 1

static func body(world: Dictionary, gun: String, lod: int, v: int) -> String:
	return world.crew.mesh % ([gun, lod, v] if int(world.crew.get("variants", 1)) > 1 else [gun, lod])
var pop := 0.0             # the whole squad jumps when it grows

func setup(g, world: Dictionary, mat: Material) -> void:
	game = g
	ux.resize(SHOWN); uz.resize(SHOWN); phase.resize(SHOWN); recoil.resize(SHOWN); glow.resize(SHOWN); cool.resize(SHOWN)
	_mat = mat
	muzzle_x = float(world.crew.get("muzzle_x", 0.1))
	kinds = int(world.crew.get("variants", 1))
	muzzle_y = float(world.crew.get("muzzle", 1.0))
	for id in world.weapons:
		var gun: String = world.weapons[id].gun
		if meshes.has(gun): continue
		meshes[gun] = []
		for lod in 3:             # full, lighter and lightest shape; each in as many body variants as the world has
			for v in kinds: meshes[gun].push_back(CrowdMesh.make(self, GMesh.load_mesh(body(world, gun, lod, v)), mat, [8, 24, SHOWN][lod]))
	# triangular lattice, nearest places first, a little wider than deep
	var all: Array[Vector2] = []
	for r in range(-8, 9):
		for c in range(-8, 9):
			all.push_back(Vector2(c + (0.5 if r % 2 != 0 else 0.0), r * 0.87))
	all.sort_custom(func(a, b): return _far(a) < _far(b))
	for i in SHOWN:
		slots.push_back(all[i])
	_places = slots.duplicate()

var _places := PackedVector2Array()
## how far a place is from the middle of a small triangle, so that three stand as a triangle and not as a wall
func _far(a: Vector2) -> float:
	return Vector2((a.x - 0.5) * 0.94, (a.y - 0.29) * 1.08).length_squared() + a.y * 0.02 + a.x * 0.001

func march(k: float) -> void:
	_mat.set_shader_parameter("gait", clampf(k, 0.0, 1.0))

func reset(count: int, weapon_name: String) -> void:
	n = 0; extra = 0; x = 0.0; want_x = 0.0; vel = 0.0; firing = true
	arm(weapon_name)
	add(count)
	for i in n:
		glow[i] = 0.0
		ux[i] = slots[i].x * spacing; uz[i] = _cz + slots[i].y * spacing

func total() -> int:
	return n + extra

## damage a second when everything lands
func power() -> float:
	return total() * float(weapon.rate) * float(weapon.damage) * float(weapon.get("fan", 1)) * (1.0 + float(weapon.get("blast", 0.0)))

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
	var k := clampf((n - 3) / 57.0, 0.0, 1.0)
	spacing = lerpf(0.95, 0.56, pow(k, 0.45))
	size = lerpf(1.0, 0.7, pow(k, 0.5))
	var mid := Vector2.ZERO
	for i in n: mid += _places[i]
	mid /= maxf(1.0, n)
	for i in n: slots[i] = _places[i] - mid
	half = 0.35
	var top := 0.0
	var bot := 0.0
	for i in n:
		half = maxf(half, absf(slots[i].x) * spacing + 0.3)
		top = minf(top, slots[i].y * spacing); bot = maxf(bot, slots[i].y * spacing)
	_cz = minf(REAR - bot, 0.35)
	front = _cz + top - 0.75
	back = _cz + bot

func limit() -> float:
	return maxf(0.55, 3.15 - half)     # shoulder to the railing

func step(dt: float) -> void:
	want_x = clampf(want_x, -limit(), limit())
	pop = maxf(0.0, pop - dt * 3.0)
	var before := x
	x = lerpf(x, want_x, 1.0 - exp(-dt * 30.0))       # nearly glued to the finger
	vel = lerpf(vel, (x - before) / maxf(dt, 0.001), 1.0 - exp(-dt * 12.0))
	var fan := int(weapon.get("fan", 1))
	var rate: float = weapon.rate
	var load := n * rate * fan
	var boost := 1.0
	if load > MOST_SHOTS:             # keep the number of shots in the air bounded; each one hits harder instead
		boost = load / MOST_SHOTS
		rate /= boost
	boost *= float(total()) / maxf(1.0, n)
	var follow := 1.0 - exp(-dt * 20.0)
	var settle := 1.0 - exp(-dt * 9.0)
	var every := 1.0 / rate
	var damage: float = weapon.damage * boost
	var moved := x - before
	for i in n:
		var s := slots[i]
		ux[i] += moved * follow + (x + s.x * spacing - ux[i]) * settle
		uz[i] += (_cz + s.y * spacing - uz[i]) * settle
		recoil[i] = maxf(0.0, recoil[i] - dt * 9.0)
		glow[i] = maxf(0.0, glow[i] - dt * 2.6)
		cool[i] -= dt
		if firing and cool[i] <= 0.0:
			cool[i] += every
			if cool[i] < 0.0: cool[i] = every * game.rng.randf()
			recoil[i] = 1.0
			var mx := ux[i] + muzzle_x * size
			var my := muzzle_y * size
			var mz := uz[i] - 1.05 * size
			for f in fan:
				var turn: float = (f - (fan - 1) * 0.5) * float(weapon.get("turn", 0.0)) + game.rng.randf_range(-weapon.spread, weapon.spread) - (muzzle_x - 0.1) * size / 12.0      # the gun sits on the right shoulder but aims ahead of its owner
				game.shots.fire(mx, my, mz, turn, damage)
			fired.emit(mx, my, mz)

func draw() -> void:
	var lean := clampf(vel * 0.13, -1.0, 1.0)
	var sh: CrowdMesh = game.ground
	for gun in meshes:
		for m in meshes[gun]: m.begin()
	var pair: Array = meshes[weapon.gun]
	var first := (0 if n <= 8 else (1 if n <= 24 else 2)) * kinds
	var loose := 0.0 if n < 4 else 0.17 * spacing
	var big := size * (1.0 + 0.12 * pop)
	for i in n:
		var p := phase[i]
		var ox := (fposmod(p * 13.7, 1.0) - 0.5) * loose * 2.0          # nobody stands exactly in line
		var oz := (fposmod(p * 29.3, 1.0) - 0.5) * loose * 2.0
		pair[first + int(p * kinds * 0.999)].put(ux[i] + ox, 0.02 + pop * absf(sin(pop * 9.0 + phase[i])) * 0.35, uz[i] + oz, big, 1.0, -lean * 0.12 + (fposmod(p * 7.9, 1.0) - 0.5) * 0.22, phase[i], recoil[i], lean, glow[i])
		sh.put(ux[i] + ox, 0.03, uz[i] + oz, size * 1.4, 1.0, 0.0, 0.0, 0.0, 0.0, 0.62)
	for gun in meshes:
		for q in meshes[gun]: q.finish()
