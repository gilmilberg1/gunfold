class_name Squad
extends Node3D
## The squad: formation, dragging, automatic fire. Everyone in it has the same rank, and all of them rise together.

signal fired(x: float, y: float, z: float)

const SHOWN := 72
const PLAIN := [{"scale": 1.0, "rate": 1.0, "damage": 1.0, "room": 1.0, "shown": 72, "shot": 1.0}]
const REAR := 2.3
const MOST_SHOTS := 150.0

var game
var n := 0               # robots on screen
var extra := 0           # beyond what fits on the street; they add damage instead
var x := 0.0
var want_x := 0.0
var hand := 0.0            # real seconds since the last frame, for following the finger
var vel := 0.0
var front := -1.5
var half := 1.0
var spacing := 1.0
var card: CrowdMesh          # when the figures are filmed ones
var cards: Array[CrowdMesh] = []     # one crowd for every rank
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
var late := PackedFloat32Array()     # still on the way to their place
var slots := PackedVector2Array()
var meshes := {}
var muzzle_y := 1.0
var muzzle_x := 0.1
var _cz := 0.0
var back := 0.6
var world_crew := {}
var _puff := 0.0
var _mat: ShaderMaterial
var _mats: Array[ShaderMaterial] = []
var kinds := 1
var men: Array[Dictionary] = []     # the drawings of every rank
var gait := 1.0
var rank := 1
var ranks: Array = PLAIN
var me: Dictionary          # what this rank is like
var arms := {}              # weapons that are separate from the bodies: "rank gun" -> meshes

## a figure for a barrel
static func figure(world: Dictionary, r: int) -> String:
	return world.crew.figure % r if world.crew.has("figure") else world.crew.mesh % ["blaster", 1]
var pop := 0.0             # the whole squad jumps when it grows

func setup(g, world: Dictionary, mat: Material) -> void:
	game = g
	ux.resize(SHOWN); uz.resize(SHOWN); phase.resize(SHOWN); recoil.resize(SHOWN); glow.resize(SHOWN); cool.resize(SHOWN); late.resize(SHOWN)
	for a in [_aims, _marks, _mode, _since, _tx, _tz]: a.resize(SHOWN)
	_flash_setup()
	_mat = mat
	_mats = [mat]
	world_crew = world.crew
	kinds = int(world.crew.get("variants", 1))
	ranks = world.crew.get("ranks", PLAIN)
	if world.crew.has("cards"):
		var all: Array = world.crew.cards if world.crew.cards is Array else [world.crew.cards]
		var put_: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://worlds/storm/crew.json"))          # what tools/crew_upper.py measured
		for c in all:
			var info: Dictionary = c.merged(put_[String(c.sheet).get_file().get_basename()]); men.push_back(info)
			cards.push_back(Cards.men(game, self, info, SHOWN, -1))
			_mats.push_back(cards[-1].material_override)
		card = cards[0]
		promote(1)
		_places_()
		return
	if world.crew.has("people"):
		_dress(world)
		promote(1)
		_places_()
		return
	var split: bool = world.crew.has("body")         # weapons of their own, or drawn together with the body
	for r in ranks.size():
		if split:
			meshes[r + 1] = []
			for lod in 3:             # full, lighter and lightest shape; each in as many body variants as the world has
				for v in kinds: meshes[r + 1].push_back(CrowdMesh.make(self, GMesh.load_mesh(world.crew.body % [r + 1, lod, v]), mat, [8, 24, SHOWN][lod]))
		for id in world.weapons:
			var key := "%d %s" % [r + 1, world.weapons[id].gun]
			if arms.has(key): continue
			arms[key] = []
			for lod in (2 if split else 3):
				arms[key].push_back(CrowdMesh.make(self, GMesh.load_mesh(world.crew.arm % [r + 1, world.weapons[id].gun, lod] if split else world.crew.mesh % [world.weapons[id].gun, lod]), mat, SHOWN))
	promote(1)
	_places_()

## figures with cloth, faces and a run of their own (tools/crowdify.py)
func _dress(world: Dictionary) -> void:
	kinds = 1
	var c: Dictionary = world.crew
	for r in ranks.size():
		var who: int = int(ranks[r].get("figure", r + 1))
		var pic: String = c.people + "man_%d.webp" % who
		meshes[r + 1] = []
		for lod in 3: meshes[r + 1].push_back(_runner(c.people + "man_%d_%d.vmesh" % [who, lod], pic, 0.0, [8, 32, SHOWN][lod]))
		for id in world.weapons:
			var key := "%d %s" % [r + 1, world.weapons[id].gun]
			if not arms.has(key): arms[key] = [_runner(c.people + "man_%d_gun_%s.vmesh" % [who, world.weapons[id].gun], pic, 0.05, 32), _runner(c.people + "man_%d_gun_%s_far.vmesh" % [who, world.weapons[id].gun], pic, 0.05, SHOWN)]

func _runner(path: String, pic: String, kick: float, most: int) -> CrowdMesh:
	var m := VMesh.skin(game, path, pic)
	m.set_shader_parameter("kick", kick)
	_mats.push_back(m)
	return CrowdMesh.make(self, VMesh.load_mesh(path).mesh, m, most)

func _places_() -> void:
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
	return Vector2((a.x - 0.5) * 1.05, (a.y - 0.29) * 0.98).length_squared() + a.y * 0.02 + a.x * 0.001

func march(k: float) -> void:
	gait = clampf(k, 0.0, 1.0)
	for m in _mats: m.set_shader_parameter("gait", clampf(k, 0.0, 1.0))

func reset(count: int, weapon_name: String, r := 1) -> void:
	n = 0; promote(r)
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
	return total() * float(me.rate) * float(me.damage) * float(weapon.rate) * float(weapon.damage) * float(weapon.get("fan", 1)) * (1.0 + float(weapon.get("blast", 0.0)))

## everyone rises to this rank at once
func promote(r: int) -> void:
	rank = clampi(r, 1, ranks.size())
	me = ranks[rank - 1]
	if not cards.is_empty():
		for c in cards: c.begin(); c.finish()
		card = cards[mini(rank, cards.size()) - 1]
	if world_crew.has("ranks"):
		muzzle_x = me.muzzle[0]; muzzle_y = me.muzzle[1]
	else:
		muzzle_x = float(world_crew.get("muzzle_x", 0.1)); muzzle_y = float(world_crew.get("muzzle", 1.0))
	while n > int(me.shown): n -= 1; extra += 1
	_measure()

func arm(id: String) -> void:
	weapon_id = id
	weapon = game.world.weapons[id]

## side: newcomers run in from that edge of the road (0: they step out of the squad itself)
func add(count: int, side := 0.0) -> void:
	for i in count:
		if n >= int(me.shown):
			extra += count - i
			break
		var src: int = game.rng.randi_range(0, maxi(0, n - 1))
		ux[n] = ux[src] if n > 0 else x
		uz[n] = uz[src] if n > 0 else 0.5
		late[n] = 0.0
		if side != 0.0: ux[n] = side * (3.3 + 0.25 * i / maxf(1.0, count)); uz[n] = game.rng.randf_range(-2.5, 2.0); late[n] = 1.0
		phase[n] = game.rng.randf(); recoil[n] = 0.0; glow[n] = 1.0; cool[n] = 0.0; _aims[n] = 0.0; _marks[n] = 0.0; _mode[n] = 0
		n += 1
	_measure()

func lose_at(i: int) -> void:
	if n <= 0:
		return
	if extra > 0:
		extra -= 1
		return
	n -= 1
	ux[i] = ux[n]; uz[i] = uz[n]; phase[i] = phase[n]; recoil[i] = recoil[n]; glow[i] = glow[n]; cool[i] = cool[n]; late[i] = late[n]
	_aims[i] = _aims[n]; _marks[i] = _marks[n]; _mode[i] = _mode[n]; _since[i] = _since[n]; _tx[i] = _tx[n]; _tz[i] = _tz[n]
	_measure()

## a red screen: fewer soldiers, but never none
func shrink(count: int) -> int:
	var gone := mini(count, total() - 1)
	for i in gone: lose_at(n - 1)
	return gone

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
	spacing = lerpf(0.95, 0.45, pow(k, 0.5)) * float(me.room)
	size = lerpf(1.0, 0.62, pow(k, 0.55)) * float(me.scale)
	var mid := Vector2.ZERO
	for i in n: mid += _places[i]
	mid /= maxf(1.0, n)
	for i in n: slots[i] = _places[i] - mid
	half = 0.35
	var top := 0.0
	var bot := 0.0
	for i in n:
		half = maxf(half, absf(slots[i].x) * spacing + 0.32 * float(me.scale) * float(me.scale))
		top = minf(top, slots[i].y * spacing); bot = maxf(bot, slots[i].y * spacing)
	_cz = minf(REAR - bot, 0.35)
	front = _cz + top - 0.75
	back = _cz + bot

var least := 0.55           # how far the middle of even the widest squad can go to a side; its flank squeezes against the railing
func limit() -> float:
	return maxf(least, 3.15 - half)     # shoulder to the railing

func step(dt: float) -> void:
	want_x = clampf(want_x, -limit(), limit())
	pop = maxf(0.0, pop - dt * 3.0)
	var before := x
	x = lerpf(x, want_x, 1.0 - exp(-hand * 75.0))       # glued to the finger
	vel = lerpf(vel, (x - before) / maxf(hand, 0.001), 1.0 - exp(-hand * 12.0))
	var fan := int(weapon.get("fan", 1))
	var rate: float = float(weapon.rate) * float(me.rate)
	var load := n * rate * fan
	var boost := 1.0
	if load > MOST_SHOTS:             # keep the number of shots in the air bounded; each one hits harder instead
		boost = load / MOST_SHOTS
		rate /= boost
	boost *= float(total()) / maxf(1.0, n)
	var follow := 0.88                              # each man goes with the squad at once; only the last bit is his own
	var settle := 1.0 - exp(-maxf(dt, hand) * 14.0)
	var tick := dt * rate              # how much of a turn passes in this frame
	var pace: float = game.shots.quick()
	var damage: float = float(weapon.damage) * float(me.damage) * boost
	var moved := x - before
	var at: Dictionary = game.trial.aim() if firing else {}
	for i in n:
		var s := slots[i]
		late[i] = maxf(0.0, late[i] - dt * 1.7)
		var pull := settle * (1.0 - 0.86 * late[i])
		ux[i] += moved * follow + (clampf(x + s.x * spacing, -3.2, 3.2) - ux[i]) * pull
		uz[i] += (_cz + s.y * spacing - uz[i]) * pull
		recoil[i] = maxf(0.0, recoil[i] - dt * 9.0)
		glow[i] = maxf(0.0, glow[i] - dt * 2.6)
		cool[i] -= dt
		# everyone fires in his own place in the beat, spread evenly over it, at the very moment and not at the next picture:
		# a bullet that left some time ago is already that much further on its way
		var turn_ := _beat + fposmod(i * 0.61803, 1.0)
		if not firing: continue
		for shot_ in range(int(turn_) + 1, int(turn_ + tick) + 1):
			var ago: float = clampf((turn_ + tick - shot_) / maxf(tick, 1e-6), 0.0, 1.0)      # part of this frame since the shot
			recoil[i] = maxf(0.0, 1.0 - ago * dt * 9.0); cool[i] = FLASH - ago * dt; _flare[i] = game.rng.randf()
			var mx := ux[i] + muzzle_x * size
			var my := muzzle_y * size
			var mz := uz[i] - 1.05 * size
			var aside := false
			if card: var b := barrel(i, 0.0); mx = ux[i] + b.x; my = b.y; mz = uz[i] + b.z; aside = at.is_empty() and _mode[i] != 0 and _aims[i] * _mode[i] > 0.5
			mx -= moved * follow * ago
			for f in fan:
				var turn: float = (f - (fan - 1) * 0.5) * float(weapon.get("turn", 0.0)) + weapon.spread * sin(i * 2.4 + shot_) * 0.6 + (ux[i] + 0.1 * size - mx) / 12.0      # the barrel is beside him, but he aims ahead of himself
				if aside: turn += clampf((_tx[i] - mx) / maxf(1.0, mz - _tz[i]), -0.8, 0.8) - (ux[i] + 0.1 * size - mx) / 12.0      # at the one who comes close from the side
				if not at.is_empty():       # the volley closes in on the special target the squad is facing
					var seat := clampf((ux[i] - x) / maxf(0.3, half), -1.0, 1.0) * float(at.w)
					turn = (float(at.x) + seat - mx) / maxf(1.5, mz - float(at.z)) + turn * 0.25
				game.shots.fire(mx, my, mz, turn, damage, (1.0 - ago) * dt * pace)
			fired.emit(mx, my, mz)
	_beat = fposmod(_beat + tick, 1.0)

## a flash at every barrel that has just fired; it stays with the man who holds it
func _flash() -> void:
	if not _fire: return
	_fire.begin()
	var big: float = [0.44, 0.52, 0.62][mini(rank, 3) - 1] * lerpf(1.0, size, 0.5)
	for i in n:
		if cool[i] <= 0.0: continue
		if card: var b := barrel(i, recoil[i]); _fire.put(ux[i] + _ox(i) + b.x, b.y, uz[i] + b.z, big, 1.0, 0.0, 1.0 - cool[i] / FLASH, _flare[i], [0.0, -0.65, 0.65][_pose(i)], 0.0)
		else: _fire.put(ux[i] + muzzle_x * size, muzzle_y * size, uz[i] - 0.16, big, 1.0, 0.0, 1.0 - cool[i] / FLASH, _flare[i], 0.0, 0.0)
	_fire.finish()

const FLASH := 0.05
var _beat := 0.0
var _flare := PackedFloat32Array()
var _fire: CrowdMesh
func _flash_setup() -> void:
	_flare.resize(SHOWN)
	if not game.world.has("baked"): return
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/muzzle.gdshader"); m.render_priority = 2
	m.set_shader_parameter("sheet", load("res://worlds/storm/fx.png"))
	_fire = CrowdMesh.make(self, QuadMesh.new(), m, 64)

## which of the drawings he shows: 0 ahead, 1 left, 2 right
func _pose(i: int) -> int:
	return 0 if absf(_aims[i]) < 0.52 else (1 if _aims[i] < 0.0 else 2)

## where his barrel ends, from where he stands; the same sums as in shaders/crew.gdshader
func barrel(i: int, hit: float) -> Vector3:
	var c: Dictionary = men[mini(rank, men.size()) - 1]; var p := phase[i]; var s := size * (0.925 + 0.15 * fposmod(p * 5.77, 1.0))
	var beat := fposmod(game.time * float(c.cadence) * (0.87 + 0.26 * fposmod(p * 3.7, 1.0)) * maxf(gait, 0.001) + p, 1.0); var sw := sin(beat * TAU); var run := lerpf(0.35, 1.0, gait)
	var b: Array = c.belt[int(beat * 20.0) % 20]; var k := _pose(i); var side := absf(_aims[i]); var kick := hit * hit
	var tip: Array = c.upper[3 if k == 2 and hit > 0.35 else k].tip
	var r := (signf(_aims[i]) * (side - 0.8) if side > 0.5 else _aims[i]) * 0.17 + 0.03 * run * sin(beat * TAU + 0.6)
	var x_ := float(tip[0]) + 0.04 * run * sw; var y_ := float(tip[1]) + 0.1 * run * sw * float(tip[0])
	x_ += y_ * r + kick * (-signf(_aims[i]) * 0.055 if side > 0.5 else 0.0) + float(b[0]) - 0.02 * run * sw
	y_ += -float(tip[0]) * r - kick * 0.08 + float(b[1]) + 0.05 * run * (absf(sw) - 0.5)
	var down := deg_to_rad(game.cam_down); var z_ := 0.3 * size
	return Vector3(x_ * s, (y_ * s - z_ * sin(down)) / cos(down), -z_)          # the drawing stands across the camera's view, so its height is not quite the height over the road

## nobody stands exactly in line, nor keeps his place to the inch
func _ox(i: int) -> float:
	var p := phase[i]; var loose := 0.0 if n < 4 else 0.24 * spacing
	return (fposmod(p * 13.7, 1.0) - 0.5) * loose * 2.0 + 0.05 * size * sin(_own(p))
func _own(p: float) -> float:
	return game.time * (0.5 + 0.4 * fposmod(p * 5.3, 1.0)) + p * 50.0

## where each of them aims. He looks after what comes down the road ahead of him; only when nobody does, or one has come close from the side, he turns to that one
var _lean := 0.0
var _late_lean := 0.0
var _aims := PackedFloat32Array()      # -1 left .. 1 right, as it is drawn
var _marks := PackedFloat32Array()     # and where it is going
var _mode := PackedInt32Array()        # -1, 1: he has turned to that side
var _since := PackedFloat32Array()
var _tx := PackedFloat32Array()
var _tz := PackedFloat32Array()
var _turn_i := 0
func _look(dt: float) -> void:
	var h: Horde = game.horde; var at: Dictionary = game.trial.target if game.trial.on and firing else {}
	var foe: Dictionary = game.arcade.siege.boss if game.arcade and game.arcade.get("siege") else {}
	for k in mini(8, n):          # a few men choose anew in every picture
		_turn_i = (_turn_i + 1) % n; var i := _turn_i; var ahead := 40.0; var turn := 0.0; var near := 40.0; var mode := 0; var tx := 0.0; var tz := 0.0
		if not at.is_empty():
			var q: float = (float(at.x) + clampf((ux[i] - x) / maxf(0.3, half), -1.0, 1.0) * float(at.w) - ux[i]) / maxf(1.5, uz[i] - float(at.z))
			turn = q; mode = 0 if absf(q) < 0.2 else int(signf(q))
		else:
			for j in range(0, h.n, 1 + h.n / 50):
				var dz: float = uz[i] - h.pz[j]
				if dz < 0.6 or dz > 30.0 or h.hp[j] <= 0.0 or h.drop[j] > 0.0: continue
				var dx: float = h.px[j] - ux[i]; var ax := absf(dx)
				if ax < 0.4 + 0.4 * h.size[j]:
					if dz < ahead: ahead = dz; if mode == 0: turn = dx / dz
				elif dz < 9.0 and ax > 0.17 * dz and ax < 0.8 * dz and dz + ax < near: near = dz + ax; tx = h.px[j]; tz = h.pz[j]
			if not foe.is_empty() and absf(foe.x - ux[i]) < 2.0: ahead = minf(ahead, uz[i] - foe.z)
			if near < ahead - 1.5: turn = (tx - ux[i]) / (uz[i] - tz); mode = int(signf(turn))
		if mode != _mode[i] and game.time - _since[i] < 0.35: continue          # he doesn't jump to and fro
		if mode != _mode[i]: _mode[i] = mode; _since[i] = game.time
		_tx[i] = tx; _tz[i] = tz
		_marks[i] = clampf(turn * 1.2, -0.3, 0.3) if mode == 0 else mode * clampf(0.8 + (absf(turn) - 0.35) * 0.6, 0.7, 1.0)
	var k := 1.0 - exp(-dt * 9.0)
	for i in n: _aims[i] = lerpf(_aims[i], _marks[i], k)

func draw() -> void:
	_flash()
	var lean := clampf(vel * 0.13, -1.0, 1.0)
	var sh: CrowdMesh = game.ground
	if card:
		card.begin()
		var dt := minf(get_process_delta_time(), 0.05)
		_lean = lerpf(_lean, lean, 1.0 - exp(-dt * 11.0)); _late_lean = lerpf(_late_lean, _lean, 1.0 - exp(-dt * 6.0)); _look(dt)
		for i in Cards.far_first(uz, n):
			var p := phase[i]
			var ox := _ox(i)
			var hop := pop * absf(sin(pop * 9.0 + p)) * 0.35
			var own := _own(p)
			card.put(ux[i] + ox, hop, uz[i] + 0.09 * size * sin(own * 0.83 + 2.0), size * (1.0 + 0.12 * pop), 1.0, 0.0, p, recoil[i], lerpf(_lean, _late_lean, fposmod(p * 3.9, 1.0)), glow[i])
			card.maim(0.5 - 0.5 * clampf(_aims[i], -1.0, 1.0))          # it lands in the colour's alpha, turned round
			sh.put(ux[i] + ox, 0.03, uz[i], size * 1.4, 1.0, 0.0, 0.0, 0.0, 0.0, 0.62)
		card.finish()
		_smoke()
		return
	for all in [meshes, arms]:
		for key in all:
			for m in all[key]: m.begin()
	var many: int = 12 if game.perf.step > 0 else 32            # a phone that falls behind gets the lighter shapes sooner
	var lod := 0 if n <= 8 else (1 if n <= many else 2)
	var guns: Array = arms["%d %s" % [rank, weapon.gun]]
	var held: CrowdMesh = guns[mini(lod, guns.size() - 1)] if guns.size() == 3 else guns[0 if n <= many else 1]
	var bodies: Array = meshes.get(rank, [])
	var first := lod * kinds
	var loose := 0.0 if n < 4 else 0.17 * spacing
	var big := size * (1.0 + 0.12 * pop)
	for i in n:
		var p := phase[i]
		var ox := (fposmod(p * 13.7, 1.0) - 0.5) * loose * 2.0          # nobody stands exactly in line
		var oz := (fposmod(p * 29.3, 1.0) - 0.5) * loose * 2.0
		var hop := 0.02 + pop * absf(sin(pop * 9.0 + p)) * 0.35
		var yaw := -lean * 0.12 + (fposmod(p * 7.9, 1.0) - 0.5) * 0.22
		if not bodies.is_empty(): bodies[first + int(p * kinds * 0.999)].put(ux[i] + ox, hop, uz[i] + oz, big, 1.0, yaw, p, recoil[i], lean, glow[i])
		held.put(ux[i] + ox, hop, uz[i] + oz, big, 1.0, yaw, p, recoil[i], lean, glow[i])
		sh.put(ux[i] + ox, 0.03, uz[i] + oz, size * 1.4, 1.0, 0.0, 0.0, 0.0, 0.0, 0.62)
	_smoke()
	for all in [meshes, arms]:
		for key in all:
			for q in all[key]: q.finish()

func _smoke() -> void:
	if me.has("smoke") and n > 0 and game.time > _puff:            # someone always has a cigar going
		_puff = game.time + 0.09
		var i: int = game.rng.randi_range(0, n - 1)
		game.fx.quad(Vector3(ux[i] + me.smoke[0] * size, me.smoke[1] * size, uz[i] + me.smoke[2] * size), 0.42 * size, 0.8, 5, Color("#dcdcdc"))
