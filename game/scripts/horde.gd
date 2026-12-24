class_name Horde
extends Node3D
## The advancing crowd. Plain arrays instead of nodes, so hundreds stay cheap.

signal died(x: float, y: float, z: float, kind: int, size: float)
signal touched(i: int)

const CAP := 260
const GW := 9
const GH := 74
const CX := 1.1
const X0 := -4.95
const Z0 := -68.0
const LANE := 3.2
const LOD_Z := -11.0
const FAR_Z := -27.0

var game
var n := 0
var px := PackedFloat32Array()
var pz := PackedFloat32Array()
var home := PackedFloat32Array()
var hp := PackedFloat32Array()
var hit := PackedFloat32Array()
var phase := PackedFloat32Array()
var size := PackedFloat32Array()
var speed := PackedFloat32Array()
var kind := PackedInt32Array()
var head := PackedInt32Array()
var link := PackedInt32Array()
var kinds: Array = []
var kind_id := {}
var near: Array[CrowdMesh] = []
var far: Array[CrowdMesh] = []
var tiny: Array[CrowdMesh] = []      # a third, very light shape for those deep in the haze, where a world has one
var _shape := PackedInt32Array()
var _tile := PackedFloat32Array()
var _step := PackedFloat32Array()

func setup(g, world: Dictionary, mat: Material) -> void:
	game = g
	px.resize(CAP); pz.resize(CAP); home.resize(CAP); hp.resize(CAP); hit.resize(CAP)
	phase.resize(CAP); size.resize(CAP); speed.resize(CAP); kind.resize(CAP); link.resize(CAP)
	head.resize(GW * GH)
	for name in world.monsters:
		kind_id[name] = kinds.size()
		var k: Dictionary = world.monsters[name]
		kinds.push_back(k)
		_shape.push_back(int(k.shape)); _tile.push_back(k.tile); _step.push_back(k.step)
	var shapes := 0
	for s in _shape:
		shapes = maxi(shapes, s + 1)
	if world.has("monster_people"):       # with hide, muscle and a charge of their own (tools/crowdify.py)
		var all := [near, far, tiny]
		for s in shapes:
			for lod in 3:
				var path: String = world.monster_people + "foe_%d_%d.vmesh" % [s, lod]
				all[lod].push_back(CrowdMesh.make(self, VMesh.load_mesh(path).mesh, VMesh.skin(game, path, world.monster_people + "foe_%d.webp" % s, "charger"), [90, CAP, CAP][lod]))
		return
	for s in shapes:
		near.push_back(CrowdMesh.make(self, GMesh.load_mesh(world.monster_mesh % [s, 0]), mat, 90))
		far.push_back(CrowdMesh.make(self, GMesh.load_mesh(world.monster_mesh % [s, 1]), mat, CAP))
		if FileAccess.file_exists(world.monster_mesh % [s, 2]): tiny.push_back(CrowdMesh.make(self, GMesh.load_mesh(world.monster_mesh % [s, 2]), mat, CAP))

func clear() -> void:
	n = 0

func spawn(kind_name: String, x: float, z: float, hp_scale := 1.0) -> void:
	if n >= CAP:
		return
	var k: int = kind_id[kind_name]
	var d: Dictionary = kinds[k]
	var i := n
	n += 1
	px[i] = x; pz[i] = z; home[i] = x
	hp[i] = d.hp * hp_scale; hit[i] = 0.0
	phase[i] = game.rng.randf(); size[i] = d.size * game.rng.randf_range(0.9, 1.12)
	speed[i] = d.speed * game.rng.randf_range(0.9, 1.1); kind[i] = k

func spawn_group(kind_name: String, count: int, rows: int, z := -46.0, half := 3.0, cx := 0.0, hp_scale := 1.0) -> void:
	var per := ceili(float(count) / rows)
	for i in count:
		var r := i / per
		var c := i % per
		var x: float = cx + (-half + 2.0 * half * (c + 0.5) / per) + game.rng.randf_range(-0.25, 0.25)
		spawn(kind_name, clampf(x, -3.25, 3.25), z - r * 1.15 + game.rng.randf_range(-0.35, 0.35), hp_scale)

func damage(i: int, amount: float) -> bool:
	if hp[i] <= 0.0:
		return false
	hp[i] -= amount
	hit[i] = 1.0
	if hp[i] <= 0.0:
		died.emit(px[i], 0.5 * size[i], pz[i], kind[i], size[i])
		return true
	return false

## a stretch of crowd filling one lane, `per_m` monsters for every metre of road
func fill(kind_name: String, z_near: float, z_far: float, per_m: float, cx: float, half: float, hp_scale: float) -> void:
	var count := int((z_near - z_far) * per_m)
	for i in count:
		var z: float = z_near - (i + game.rng.randf()) / per_m
		var seat := fmod(i * 0.618034, 1.0) * 2.0 - 1.0          # spreads neighbours apart instead of clumping
		spawn(kind_name, clampf(cx + seat * half + game.rng.randf_range(-0.12, 0.12), -LANE, LANE), z, hp_scale)

func step(dt: float, moved: float, crew_x: float, crew_front: float, crew_half: float) -> void:
	# drop the dead, move the rest, and file everyone by place for the shots
	var i := 0
	while i < n:
		if hp[i] <= 0.0 or pz[i] > 4.5:
			n -= 1
			px[i] = px[n]; pz[i] = pz[n]; home[i] = home[n]; hp[i] = hp[n]; hit[i] = hit[n]
			phase[i] = phase[n]; size[i] = size[n]; speed[i] = speed[n]; kind[i] = kind[n]
			continue
		i += 1
	head.fill(-1)
	var fade := dt * 7.0
	for j in n:
		var h := hit[j]
		var z := pz[j] + (moved + speed[j] * dt) * (1.0 - 0.72 * h)
		var x := px[j]
		var want := home[j]
		if z > -9.0:            # close enough to go for the squad wherever it stands
			var pull := clampf((z + 9.0) / 6.0, 0.0, 1.0)
			want = lerpf(want, crew_x + (home[j] - crew_x) * 0.3, pull)
		x += clampf(want - x, -1.0, 1.0) * dt * 3.0
		var c := int((x - X0) / CX) + GW * int(z - Z0)
		if c >= 0 and c < GW * GH:
			var o := head[c]
			if o >= 0:       # step away from whoever already stands here
				var dx := x - px[o]
				if absf(dx) < 0.6 and absf(z - pz[o]) < 0.7:
					x += (0.9 if dx >= 0.0 else -0.9) * dt
					z -= dt * 0.7
			link[j] = o
			head[c] = j
		x = clampf(x, -3.2, 3.2)
		px[j] = x; pz[j] = z
		hit[j] = maxf(0.0, h - fade)
		if z > crew_front and z < crew_front + 2.6 and absf(x - crew_x) < crew_half + 0.45:
			touched.emit(j)

func draw() -> void:
	for m in near: m.begin()
	for m in tiny: m.begin()
	for m in far: m.begin()
	var sh: CrowdMesh = game.ground
	var light: bool = game.perf.step > 0
	var near_to := LOD_Z if n < 60 and not light else (-5.0 if n < 90 and not light else -1.0)          # the bigger the crowd, the fewer get the finest shape
	var far_to := FAR_Z if n < 60 and not light else (-18.0 if n < 90 and not light else -12.0)
	for j in n:
		var k := kind[j]
		var z := pz[j]
		var x := px[j]
		var s := size[j]
		var yaw := x * 0.05
		if z > near_to:
			near[_shape[k]].put(x, 0.02, z, s, 1.0, -yaw, _tile[k], hit[j], phase[j], _step[k])
			sh.put(x, 0.025, z, s * 1.35, 1.0, 0.0, 0.0, 0.0, 0.0, 0.6)
		elif z < far_to and not tiny.is_empty():
			tiny[_shape[k]].put(x, 0.02, z, s, 1.0, -yaw, _tile[k], hit[j], phase[j], _step[k])
		else:
			far[_shape[k]].put(x, 0.02, z, s, 1.0, -yaw, _tile[k], hit[j], phase[j], _step[k])
	for m in near: m.finish()
	for m in tiny: m.finish()
	for m in far: m.finish()
